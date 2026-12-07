--!strict
-- StationMenu : fenêtre « Ma station » (croix haut / N) avec les onglets Arbre · Équipe · Tableau (L1 / R1). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §10 et §10 bis ; ARBRE_COMPETENCES_XP.md §2.5.
-- - Arbre : UI/SkillTreeView (L2 / R2 = sapin voisin, Triangle = prochain achat).
-- - Équipe : UI/CrewView.
-- - Tableau : l'ancien panneau de la station (UI/StationPanel), ouvert par le rappel `onBoard` (la fenêtre se ferme).
-- Affichage et intentions seulement ; le serveur décide de chaque achat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local Components = require(script.Parent:WaitForChild("Components"))
local CrewView = require(script.Parent:WaitForChild("CrewView"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SkillTreeView = require(script.Parent:WaitForChild("SkillTreeView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local T = Strings.Refonte.Tree
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 12
local TABS = { "Tree", "Crew", "Board" }

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
	onBoard: (() -> ())?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local player = Players.LocalPlayer

local StationMenu = {}

local deps: Deps
local window: RefonteKit.Window? = nil
local tab = 1
local tabLabels: { TextLabel } = {}
local pages: { [string]: Frame } = {}
local l1: RefonteKit.KeyBadge
local r1: RefonteKit.KeyBadge

local function showTab(index: number, select: boolean)
	tab = math.clamp(index, 1, #TABS)
	local name = TABS[tab]
	if name == "Board" then
		local board = deps.onBoard
		StationMenu.Close()
		if board then
			board()
		end
		tab = 1
		return
	end
	for position, label in tabLabels do
		local active = position == tab
		label.BackgroundColor3 = if active then C.Lantern else C.NightDeep
		label.TextColor3 = if active then C.NightDeep else C.Snow
	end
	for key, page in pages do
		page.Visible = key == name
	end
	if name == "Tree" then
		SkillTreeView.Refresh()
	else
		CrewView.Refresh()
	end
	if select and window then
		window.select(if name == "Tree" then SkillTreeView.FirstSelectable() else CrewView.FirstSelectable())
	end
end

local function refreshKeys()
	local device = RefonteKit.Device(deps.input)
	l1.set(device)
	r1.set(device)
end

local function build(playerGui: Instance)
	local screen = Components.scaledScreen(
		playerGui,
		"MET_RefonteStation",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen.gui.Enabled = true
	local win = RefonteKit.Window(screen.root, "Station", Vector2.new(1120, 600), {
		onTab = function(direction: number)
			Feedback.Play("UiTab")
			showTab(tab + direction, true)
		end,
		onShift = function(direction: number)
			if TABS[tab] == "Tree" then
				SkillTreeView.Shift(direction)
			end
		end,
		onAlt = function()
			if TABS[tab] == "Tree" then
				SkillTreeView.Next()
			end
		end,
	})
	window = win
	win.title.Text = Strings.Refonte.Hud.Station
	local body = win.body
	-- Onglets : [L1] Arbre · Équipe · Tableau [R1].
	l1 = RefonteKit.KeyBadge(body, Enum.KeyCode.ButtonL1, nil, {
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 23,
	})
	for index, key in TABS do
		local label = Components.label(body, {
			Name = "Tab" .. key,
			Position = UDim2.fromOffset(44 + (index - 1) * 170, 8),
			Size = UDim2.fromOffset(160, 40),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0,
			FontFace = Theme.Fonts.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = (T.Tabs :: any)[key],
			ZIndex = 23,
		}, 24)
		Components.corner(label, 0.3)
		local hit = make("TextButton", {
			Name = "Hit",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = "",
			Selectable = false,
			ZIndex = 24,
		}, label) :: TextButton
		hit.Activated:Connect(function()
			Feedback.Play("UiTab")
			showTab(index, true)
		end)
		tabLabels[index] = label
	end
	r1 = RefonteKit.KeyBadge(body, Enum.KeyCode.ButtonR1, nil, {
		Position = UDim2.fromOffset(44 + #TABS * 170, 10),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 23,
	})
	for _, key in { "Tree", "Crew" } do
		pages[key] = make("Frame", {
			Name = key,
			Position = UDim2.fromOffset(0, 60),
			Size = UDim2.new(1, 0, 1, -60),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 21,
		}, body) :: Frame
	end
	SkillTreeView.Build(pages.Tree, { send = deps.send, hud = deps.hud, input = deps.input })
	CrewView.Build(pages.Crew, { send = deps.send, hud = deps.hud, input = deps.input })
end

-- ===== API =====

function StationMenu.Init(dependencies: Deps)
	if window then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	for _, name in { ATTR.Level, ATTR.SkillPoints, ATTR.Skills, ATTR.Mastery, ATTR.Crew, ATTR.Cents } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if window and window.isOpen() then
				StationMenu.Refresh()
			end
		end)
	end
	Components.connect(deps.input, "DeviceChanged", refreshKeys)
	refreshKeys()
end

function StationMenu.Open(tabName: string?)
	local win = window
	if win == nil then
		return
	end
	local index = if tabName then table.find(TABS, tabName) or tab else tab
	win.open(nil)
	showTab(index, true)
end

function StationMenu.Close()
	if window then
		window.close()
	end
end

function StationMenu.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

function StationMenu.Refresh()
	if window == nil or not window.isOpen() then
		return
	end
	if TABS[tab] == "Tree" then
		SkillTreeView.Refresh()
	else
		CrewView.Refresh()
	end
end

-- Réponses : PostHire, PostTrain (Équipe) ; SkillUnlock, SkillRespec, MasteryBuy (Arbre).
function StationMenu.OnResult(result: any)
	if result.action == "PostHire" or result.action == "PostTrain" then
		CrewView.OnResult(result)
	else
		SkillTreeView.OnResult(result)
	end
end

return StationMenu
