--!strict
-- ChestArenaSkip : bouton « Passer » et touches qui passent la scène de l'arène 3D des coffres (DEC-133, DEC-160 point 5) : Rond seulement à la manette (la Croix ne passe plus rien ici), Espace, Entrée (clavier), bouton en bas à droite (souris, toucher). Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §14. Règles pures : UI/ChestOpeningRules (ArenaSkipKey, ArenaSkipGuard,
-- ArenaSkipGap ; testées par tests/unit/ChestOpening.spec).
-- Règles :
-- - Affichage et entrées seulement : l'appel « passer » va à UI/ChestOpening, qui le transmet à l'arène (Skip()).
-- - Écran « MET_ChestArenaSkip » au rang 30 : au-dessus de l'écran noir de l'arène (29), jamais en même temps que la
--   révélation (30, 31) : ChestOpening le cache dès que la révélation commence (ses touches à elle prennent le relais).
-- - L'appui qui a ouvert le coffre ne passe rien (ArenaSkipGuard) ; storyboard du 2026-12-11 : « Passer » n'est
--   possible qu'après `availableAfter` s (1,5 s, Config.ChestArena.Skip.availableAt, donné par ChestOpening) ; le
--   bouton apparaît à ce moment-là, et les touches (Rond, Espace, Entrée) ne font rien avant. Deux « passer »
--   rapprochés n'en font qu'un (ArenaSkipGap). Aucun objet sélectionné à la manette pendant la scène : Rond
--   passent par la touche, pas par la sélection (pas de double appel).
-- - Lot de coffres (DEC-160 point 5) : le bouton reste pendant tout le lot ; « Passer » saute le tourbillon, puis passe au
--   coffre suivant ; au dernier coffre il devient « Continuer » (SetDone) et mène au résumé.
-- - Texte selon l'appareil (Strings.Chest.SkipHint : « ◯ Passer », « Espace : passer », « Passer »), relu quand le
--   joueur change d'appareil.
--
-- API :
--   ChestArenaSkip.Init(deps)            -- deps : { input?, getUiScalePreference?, uiScaleChanged? }
--   ChestArenaSkip.Show(onSkip, availableAfter?) -- bouton et touches actifs après availableAfter s (au moins la
--                                        --   garde d'ouverture) ; onSkip appelé à chaque « passer » retenu
--   ChestArenaSkip.SetDone(done)         -- dernier coffre du lot montré : le bouton dit « Continuer »
--   ChestArenaSkip.Hide()
--   ChestArenaSkip.IsShown(): boolean

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local C = Strings.Chest
local K = CarnetTheme.Colors
local SZ = CarnetTheme.Sizes

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local GUI_NAME = "MET_ChestArenaSkip" -- aussi dans ChestOpeningRules.ArenaKeep (gardé allumé par UiHider)
local DISPLAY_ORDER = 30

local ChestArenaSkip = {}

local deps: Deps = {}
local gui: ScreenGui? = nil
local button: TextButton? = nil
local onSkipFn: (() -> ())? = nil
local shownAt = 0
local lastSkipAt = -math.huge
local connections: { RBXScriptConnection } = {}
local showToken = 0
local done = false -- le dernier coffre du lot est montré : « Continuer »
local guard = ChestOpeningRules.ArenaSkipGuard -- s après Show avant le premier « passer » (et le bouton)

local function build(): boolean
	if gui ~= nil and (gui :: ScreenGui).Parent ~= nil then
		return true
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return false
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return false
	end
	local old = playerGui:FindFirstChild(GUI_NAME)
	if old then
		old:Destroy()
	end
	local screen =
		Components.scaledScreen(playerGui, GUI_NAME, DISPLAY_ORDER, deps.getUiScalePreference or function(): number
			return 1
		end, deps.uiScaleChanged)
	local skip = RefonteKit.Button(screen.root, C.SkipHint.Gamepad, K.PaperLight, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -SZ.SafeX, 1, -SZ.SafeY),
		Size = UDim2.fromOffset(190, 50),
		Selectable = false, -- Rond passe par la touche (aucune sélection pendant la scène)
		Visible = false,
		ZIndex = 10,
	})
	CarnetKit.DressButton(skip)
	skip.Activated:Connect(function()
		ChestArenaSkip.Trigger()
	end)
	gui = screen.gui
	button = skip
	return true
end

local function refreshText()
	local skip = button
	if skip then
		local device = RefonteKit.Device(deps.input)
		local hints: any = if done then C.ContinueHint else C.SkipHint
		skip.Text = hints[device] or C.Skip
	end
end

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

function ChestArenaSkip.Init(dependencies: Deps)
	deps = dependencies or {}
end

-- Un « passer » (bouton, touche) : ignoré pendant la garde d'ouverture et s'il suit de trop près le précédent.
function ChestArenaSkip.Trigger()
	local fn = onSkipFn
	if fn == nil then
		return
	end
	local now = os.clock()
	if now - shownAt < guard or now - lastSkipAt < ChestOpeningRules.ArenaSkipGap then
		return
	end
	lastSkipAt = now
	local ok, err = pcall(fn)
	if not ok then
		warn(`[ChestArenaSkip] {err}`)
	end
end

function ChestArenaSkip.Show(onSkip: () -> (), availableAfter: number?)
	ChestArenaSkip.Hide()
	if not build() then
		return
	end
	local after = if typeof(availableAfter) == "number" and availableAfter == availableAfter then availableAfter else 0
	guard = math.max(ChestOpeningRules.ArenaSkipGuard, math.min(after, 5))
	onSkipFn = onSkip
	done = false
	shownAt = os.clock()
	lastSkipAt = -math.huge
	showToken += 1
	local token = showToken
	refreshText()
	local selected = GuiService.SelectedObject
	if selected ~= nil then
		GuiService.SelectedObject = nil -- rien de sélectionné derrière la scène (HUD caché)
	end
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if ChestOpeningRules.ArenaSkipKey(input.KeyCode, processed) then
				ChestArenaSkip.Trigger()
			end
		end)
	)
	table.insert(connections, UserInputService.LastInputTypeChanged:Connect(refreshText))
	local screen = gui :: ScreenGui
	screen.Enabled = true
	-- Le bouton apparaît quand passer devient possible (fin de la garde).
	task.delay(guard, function()
		local skip = button
		if token == showToken and onSkipFn ~= nil and skip then
			skip.Visible = true
		end
	end)
end

-- Dernier coffre du lot montré (ou retour au « Passer ») : le texte est relu tout de suite.
function ChestArenaSkip.SetDone(value: boolean)
	done = value == true
	refreshText()
end

function ChestArenaSkip.Hide()
	showToken += 1
	done = false
	onSkipFn = nil
	disconnectAll()
	local skip = button
	if skip then
		skip.Visible = false
		if GuiService.SelectedObject == skip then
			GuiService.SelectedObject = nil
		end
	end
	local screen = gui
	if screen then
		screen.Enabled = false
	end
end

function ChestArenaSkip.IsShown(): boolean
	return onSkipFn ~= nil
end

return ChestArenaSkip
