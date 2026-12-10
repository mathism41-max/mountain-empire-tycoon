--!strict
-- ChestHistory : historique des 20 dernières ouvertures de coffres (DEC-097 point 28.2), en lecture seule, pour la confiance dans les chances : objet, rareté (mot + losanges, jamais la couleur seule), givré ou diamant, coffre, il y a combien de temps. Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §11 et §12 point 9 (contrat du serveur). Règles pures :
-- UI/ChestOpeningRules.History / HistoryWhen (testées par tests/unit/ChestOpening.spec).
-- Règles :
-- - Affichage seulement : la liste vient du serveur (champ de profil `chestHistory`, envoyé par le Lead avec
--   ChestHistory.SetData au chargement et après chaque ouverture). Rien n'est calculé ni envoyé ici.
-- - Ouvert depuis le menu des coffres (UI/ChestPicker : Triangle, clic, toucher), qu'il remplace à l'écran ; Rond ou
--   Retour arrière y revient. Plus tard : depuis la Collection (même appel ChestHistory.Open()).
-- - Manette : les lignes sont sélectionnables pour faire défiler la liste (aucune action) ; la 1re est choisie à
--   l'ouverture ; sélection enfermée dans la fenêtre (RefonteKit.Window).
--
-- API :
--   ChestHistory.Init(deps)
--   ChestHistory.SetData(entries)      -- { ChestOpeningRules.HistoryEntry } (20 au plus, l'ordre importe peu)
--   ChestHistory.Open(onBack?)         -- onBack : rappelé à la fermeture (retour au menu des coffres)
--   ChestHistory.Close() / IsOpen()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local C = Strings.Chest
local R = Strings.Rarity
local make = Components.make

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local DISPLAY_ORDER = 18 -- même rang que le menu des coffres (jamais ouverts ensemble)
local WINDOW_SIZE = Vector2.new(720, 540)
local ROW_H = 70

local ChestHistory = {}

local deps: Deps = {}
local built = false
local entries: { ChestOpeningRules.HistoryEntry } = {}
local gui: ScreenGui
local window: RefonteKit.Window
local countLabel: TextLabel
local list: ScrollingFrame
local empty: TextLabel
local hint: TextLabel
local rows: { GuiObject } = {}
local back: (() -> ())? = nil

local function whenText(at: number): string
	local key, n = ChestOpeningRules.HistoryWhen(Workspace:GetServerTimeNow() - at)
	return Strings.Fill((C.HistoryWhen :: any)[key] or "", { n = n })
end

local function variantMark(entry: ChestOpeningRules.HistoryEntry): string
	local variant = RarityRevealRules.Variant(entry.rarity, entry.variant)
	if variant == "DiamondFrost" then
		return "◆ "
	elseif variant == "Frost" then
		return "❄ "
	end
	return ""
end

local function buildRow(entry: ChestOpeningRules.HistoryEntry, order: number): Frame
	local row = make("Frame", {
		Name = `Entry{order}`,
		Size = UDim2.new(1, -12, 0, ROW_H),
		LayoutOrder = order,
		ZIndex = 24,
	}, list) :: Frame
	CarnetKit.Paper(row, 8)
	Components.stroke(row, RarityRevealRules.Color(entry.rarity), 2, "RarityEdge")
	RefonteKit.MakeSelectable(row)
	local icon = make("Frame", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(50, 50),
		BackgroundTransparency = 1,
		ZIndex = 25,
	}, row) :: Frame
	if entry.secret == true then
		Components.label(icon, {
			Size = UDim2.fromScale(1, 1),
			FontFace = F.Hand,
			Text = "?",
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 26,
		}, 36)
	else
		Icons.Make(icon, if Icons.Has(entry.icon) then entry.icon else "Gift", { ZIndex = 26 })
	end
	local name = Components.label(row, {
		Name = "ItemName",
		Position = UDim2.fromOffset(72, 6),
		Size = UDim2.new(1, -220, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = entry.name,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 25,
	}, 26)
	name.AutoLocalize = false -- nom d'objet venu du serveur
	local rarity =
		`{variantMark(entry)}{RarityRevealRules.Name(entry.rarity, R)} {RarityRevealRules.Pips(entry.rarity)}`
	local kind = (C.Kinds :: any)[entry.kind] or entry.kind
	Components.label(row, {
		Name = "Detail",
		Position = UDim2.fromOffset(72, 38),
		Size = UDim2.new(1, -220, 0, 24),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		Text = `{rarity} · {kind}`,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 25,
	}, 20)
	Components.label(row, {
		Name = "When",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(136, 28),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = whenText(entry.at),
		ZIndex = 25,
	}, 20)
	return row
end

local function fill()
	for _, row in rows do
		row:Destroy()
	end
	table.clear(rows)
	for order, entry in entries do
		table.insert(rows, buildRow(entry, order))
	end
	empty.Visible = #entries == 0
	countLabel.Text = if #entries > 0 then Strings.Fill(C.HistoryCount, { n = #entries }) else ""
	list.CanvasPosition = Vector2.zero
	for index, row in rows do
		row.NextSelectionUp = rows[index - 1]
		row.NextSelectionDown = rows[index + 1]
	end
end

local function build(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_ChestHistory")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestHistory",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	gui = screen.gui
	window = RefonteKit.Window(screen.root, "ChestHistory", WINDOW_SIZE, {
		onClose = function()
			gui.Enabled = false
			local callback = back
			back = nil
			if callback then
				task.defer(callback)
			end
		end,
	})
	CarnetKit.DressWindow(window)
	window.title.Text = C.History
	local body = window.body :: Frame
	countLabel = Components.label(body, {
		Name = "Count",
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 20)
	list = make("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(0, 46),
		Size = UDim2.new(1, 0, 1, -86),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = K.Leather,
		Selectable = false,
		ZIndex = 23,
	}, body) :: ScrollingFrame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, list)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, list)
	empty = Components.label(body, {
		Name = "Empty",
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, 0, 0, 60),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = C.HistoryEmpty,
		Visible = false,
		ZIndex = 23,
	}, 24)
	RefonteKit.MakeSelectable(empty) -- liste vide : la manette a quand même quelque chose de choisi
	hint = Components.label(body, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 20)
	built = true
end

function ChestHistory.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return
	end
	build(player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui"))
end

function ChestHistory.SetData(value: any)
	entries = ChestOpeningRules.History(value)
	if built and window.isOpen() then
		fill()
	end
end

function ChestHistory.Open(onBack: (() -> ())?)
	if not built then
		ChestHistory.Init(deps)
	end
	if not built then
		return
	end
	back = onBack
	fill()
	hint.Text = (C.HistoryHint :: any)[RefonteKit.Device(deps.input)] or ""
	gui.Enabled = true
	window.open(rows[1] or empty)
end

-- Fermeture demandée par un AUTRE écran (UI/Refonte : autre fenêtre, cinématique ; QA D2 du 2026-12-10) : sans retour
-- au menu des coffres (sinon il se rouvrirait par-dessus). Rond / Retour arrière gardent le retour (onClose).
function ChestHistory.Close()
	back = nil
	if built and window.isOpen() then
		window.close()
	end
end

function ChestHistory.IsOpen(): boolean
	return built and window.isOpen()
end

return ChestHistory
