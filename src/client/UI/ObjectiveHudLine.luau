--!strict
-- ObjectiveHudLine : UN petit texte discret sous l'argent, « Objectif : <objectif en cours> », dans une pilule crème à
-- bord beige et texte brun en Fredoka One (planche « UI Style Sheet » validée par le créateur le 2026-12-17, même
-- famille que la pastille d'argent). Caché dès qu'un menu est ouvert. Propriétaire : ui-ux.
-- Monté par Controllers/ObjectivesBookController SEULEMENT quand l'attribut Player ObjectivesBook est vrai : sinon rien
-- n'est créé (le HUD reste exactement comme avant). Texte : UI/ObjectivesBookUiRules.HudText.
--
-- Règles :
-- - Affichage seulement ; rien de sélectionnable, aucune entrée captée.
-- - Place : sous la bande du haut du HUD (UI/RefonteHud.TopBandBottom : argent, gains par seconde, planche du Réveil),
--   centré. Caché quand le HUD l'est (cinématique, fenêtre : RefonteHud.IsHidden), quand un écran du jeu est ouvert
--   (`deps.blocked`), dans la boucle du début avant le chapitre 1 (vers 3 min), et sans texte.
-- - Pas de boucle par image : relu sur les signaux (texte, fenêtres, HUD, taille de l'écran) et, tant qu'il est
--   voulu, une fois par seconde (la planche du Réveil ou un message peut apparaître sous l'argent sans signal).
-- - Jamais par-dessus un élément fixe du HUD (ligne d'objectif long, message : RefonteHud.Covers) : caché le temps
--   qu'il est là.
-- - Nouveau texte : petit fondu + montée de 6 px (0,25 s, Quint Out) ; « Réduire les mouvements » : fondu seul.
--
-- API :
--   ObjectiveHudLine.Mount(deps)       -- { getUiScalePreference?, uiScaleChanged?, bandBottom: () -> number?,
--                                      --   hudHidden: () -> boolean, blocked: () -> boolean, covers? }
--   ObjectiveHudLine.SetText(text?)
--   ObjectiveHudLine.Refresh()         -- relit place et visibilité (fenêtre ouverte / fermée)
--   ObjectiveHudLine.Destroy()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Components = require(script.Parent:WaitForChild("Components"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local ObjectivesBookParts = require(script.Parent:WaitForChild("ObjectivesBookParts"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))

local P = ObjectivesBookParts.Colors
local make = Components.make

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	bandBottom: () -> number?,
	hudHidden: () -> boolean,
	blocked: () -> boolean,
	-- UI/RefonteHud.Covers : un élément fixe du HUD (ligne d'objectif long, message, plaques) est déjà là. La ligne se
	-- cache plutôt que de passer dessus (une seule consigne à l'écran).
	covers: ((minPoint: Vector2, maxPoint: Vector2) -> boolean)?,
}

local DISPLAY_ORDER = 7 -- comme le HUD, sous les fenêtres (12+)
local GAP = 6 -- px de référence sous la bande du haut
local TICK = 1
local ENTER = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local ObjectiveHudLine = {}

local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local holder: Frame? = nil
local chip: Frame? = nil
local label: TextLabel? = nil
local currentText: string? = nil
local ticking = false
local connections: { RBXScriptConnection } = {}

local function handsOnLoop(): boolean
	local player = Players.LocalPlayer
	return player ~= nil and ObjectivesBookUiRules.Waiting(player) -- le chapitre 1 s'ouvre vers 3 min
end

local function wanted(): boolean
	local d = deps
	if d == nil or currentText == nil or handsOnLoop() then
		return false
	end
	local okHidden, hidden = pcall(d.hudHidden)
	local okBlocked, blocked = pcall(d.blocked)
	return not (okHidden and hidden == true) and not (okBlocked and blocked == true)
end

local function place(): boolean
	local d = deps
	local scaled = screen
	local box = holder
	if d == nil or scaled == nil or box == nil then
		return false
	end
	local ok, bottom = pcall(d.bandBottom)
	if not ok or typeof(bottom) ~= "number" then
		return false
	end
	local factor = math.max(scaled.scale.Scale, 0.01)
	local origin = scaled.root.AbsolutePosition
	box.Position = UDim2.new(0.5, 0, 0, (bottom - origin.Y) / factor + GAP)
	local covers = d.covers
	if covers then
		-- Rectangle calculé (pas lu : l'écran peut être éteint) : largeur du texte + marges, centré.
		local text = label
		local width = (if text then text.TextBounds.X else 300) + 28 * factor
		local centerX = scaled.gui.AbsolutePosition.X + scaled.gui.AbsoluteSize.X / 2
		local top = bottom + GAP * factor
		local okCover, covered =
			pcall(covers, Vector2.new(centerX - width / 2, top), Vector2.new(centerX + width / 2, top + 34 * factor))
		if okCover and covered == true then
			return false
		end
	end
	return true
end

local function startTicker()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while screen ~= nil and wanted() do
			task.wait(TICK)
			pcall(ObjectiveHudLine.Refresh)
		end
		ticking = false
	end)
end

function ObjectiveHudLine.Refresh()
	local scaled = screen
	if scaled == nil then
		return
	end
	local want = wanted()
	local show = want and place()
	scaled.gui.Enabled = show
	if want then
		startTicker() -- relu une fois par seconde tant qu'il est voulu (même caché par un message du HUD)
	end
end

function ObjectiveHudLine.SetText(value: string?)
	local box = chip
	local text = label
	if box == nil or text == nil then
		currentText = value
		return
	end
	local changed = value ~= currentText
	currentText = value
	text.Text = value or ""
	ObjectiveHudLine.Refresh()
	if changed and value ~= nil and (screen :: Components.ScaledScreen).gui.Enabled then
		-- Nouveau texte : fondu (+ petite montée hors « Réduire les mouvements »).
		text.TextTransparency = 1
		TweenService:Create(text, ENTER, { TextTransparency = 0 }):Play()
		if not Components.reducedMotion() then
			box.Position = UDim2.fromOffset(0, 6)
			TweenService:Create(box, ENTER, { Position = UDim2.fromOffset(0, 0) }):Play()
		end
	end
end

function ObjectiveHudLine.Mount(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local player = Players.LocalPlayer
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_ObjectiveLine",
		DISPLAY_ORDER,
		dependencies.getUiScalePreference or function(): number
			return 1
		end,
		dependencies.uiScaleChanged
	)
	screen = scaled
	local box = make("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		BackgroundTransparency = 1,
	}, scaled.root) :: Frame
	holder = box
	local inner = make("Frame", {
		Name = "Chip",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		BackgroundColor3 = P.CreamLight,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
	}, box) :: Frame
	chip = inner
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, inner)
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, inner)
	Components.stroke(inner, P.CreamEdge, 2, "Edge")
	local text = MenuKit.Text(inner, {
		Name = "Text",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		FontFace = ObjectivesBookParts.Fonts.Title,
		TextSize = 22, -- 33 px à 1080p : lisible à 2-3 m sans prendre la place de l'argent
		TextColor3 = P.Brown,
		Text = currentText or "",
	})
	make("UISizeConstraint", { MaxSize = Vector2.new(620, 34) }, text)
	text.TextTruncate = Enum.TextTruncate.AtEnd
	label = text
	table.insert(connections, scaled.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ObjectiveHudLine.Refresh))
	table.insert(connections, player:GetAttributeChangedSignal("HandsOn"):Connect(ObjectiveHudLine.Refresh))
	ObjectiveHudLine.Refresh()
end

function ObjectiveHudLine.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	local scaled = screen
	screen, holder, chip, label, deps = nil, nil, nil, nil, nil
	if scaled then
		scaled.gui:Destroy()
	end
end

return ObjectiveHudLine
