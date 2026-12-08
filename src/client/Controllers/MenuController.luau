--!strict
-- MenuController : branche l'écran Paramètres (UI/SettingsScreen, ui-ux) sur l'action OpenSettings, le bouton engrenage du HUD et le gel de la construction, de la caméra et du personnage pendant qu'il est ouvert. Propriétaire : lead-luau-developer.
--
-- Contrat attendu de UI/SettingsScreen (écrit par l'ui-ux, docs/ui/SETTINGS_SPEC.md ; ce module ne le crée pas) :
--   SettingsScreen.Init(controller)   -- controller = SettingsController (Get, Set, IsLoaded, Changed)
--   SettingsScreen.Open() / Close() / Toggle()
--   SettingsScreen.IsOpen(): boolean
--   SettingsScreen.Opened, SettingsScreen.Closed : signaux (Connect)
--   SettingsScreen.GetUiScalePreference(): number  -- facteur du réglage « Taille de l'interface » (1 = 100 %), signal UiScaleChanged
-- Chargement PROTÉGÉ : module absent (pas encore livré), require en erreur ou contrat incomplet -> un seul
-- avertissement, OpenSettings ne fait rien, aucun autre contrôleur n'est touché.
--
-- Ouvert : BuildController.SetMenuOpen(true) (construction, caméra et personnage figés) ; fermé : false. L'état
-- est relu aussi après chaque Toggle (au cas où un signal manquerait).
-- Manette (croix bas) : OpenSettings venant de la manette est IGNORÉ en construction (la croix bas y est
-- ToggleAdvanced) et quand l'écran est ouvert (la croix y sert à naviguer ; fermeture par Rond ou Fermer, gérés
-- par l'écran). Clavier (P) et engrenage restent des bascules partout, sauf pendant une cinématique (aucune ouverture).
-- Ordre : SettingsScreen.Init(SettingsController) APRÈS le Start de SettingsController (Lifecycle lance les Start
-- dans l'ordre alphabétique, MenuController avant SettingsController) : loadScreen attend une image d'abord.
-- Signaux de l'écran suivis : Opened, Closed (gel / dégel) et UiScaleChanged (échelle du HUD).
--
-- API publique (client) :
--   MenuController.Toggle()                 -- repli du bouton engrenage si InputBinding.UIButton est refusé
--   MenuController.IsOpen(): boolean
--   MenuController.IsAvailable(): boolean   -- l'écran Paramètres est chargé
--   MenuController.GetUiScale(): number     -- échelle du HUD : 1 à 100 % et tant que l'écran n'est pas chargé ; borné 0,5..2
--   MenuController.UiScaleChanged : Signal<(number)>
--   MenuController.SetGamepadSuppressed(reason, on)  -- OpenSettings venant de la MANETTE ignoré tant qu'une raison reste
--                                                     (ex. "Journal" : la croix bas y fait défiler ; UiController)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

-- Forme minimale vérifiée à l'exécution (le module de l'ui-ux est typé de son côté). `any` : module externe
-- chargé dynamiquement, chaque champ est contrôlé avant usage (hasContract).
type Screen = any

local SCREEN_NAME = "SettingsScreen"
local SCREEN_WAIT = 10 -- secondes : le dossier UI est copié avec les scripts, l'attente ne sert qu'en cas de lenteur
local UI_SCALE_MIN, UI_SCALE_MAX = 0.5, 2

local MenuController = {}

MenuController.UiScaleChanged = Signal.new() :: Signal.Signal<number>

local screen: Screen? = nil
local open = false
local lastScale = 1
local gamepadSuppressed: { [string]: true } = {}

local function hasContract(candidate: any): boolean
	if typeof(candidate) ~= "table" then
		return false
	end
	for _, name in { "Init", "Open", "Close", "Toggle", "IsOpen" } do
		if typeof(candidate[name]) ~= "function" then
			return false
		end
	end
	return true
end

-- Échelle du HUD = SEUL facteur du réglage « Taille de l'interface » (GetUiScalePreference : 1 à 100 %). Le HUD
-- est en tailles relatives et s'adapte déjà à l'écran : GetUiScale (qui contient aussi l'ajustement à 1280 x 720,
-- 0,85 sur un écran de 1734 x 612) le rétrécissait et faisait se chevaucher ses lignes (constat du 2026-12-06).
-- Écran sans GetUiScalePreference : 1 (HUD inchangé).
local function readScale(): number
	local current = screen
	if current == nil or typeof(current.GetUiScalePreference) ~= "function" then
		return 1
	end
	local ok, value = pcall(current.GetUiScalePreference)
	if not ok or typeof(value) ~= "number" or value ~= value then
		return 1
	end
	return math.clamp(value, UI_SCALE_MIN, UI_SCALE_MAX)
end

local function refreshScale()
	local scale = readScale()
	if math.abs(scale - lastScale) > 1e-3 then
		lastScale = scale
		MenuController.UiScaleChanged:Fire(scale)
	end
end

-- Aligne l'état « menu ouvert » sur l'écran (source de vérité : IsOpen de l'écran).
local function sync()
	local current = screen
	local isOpen = false
	if current then
		local ok, value = pcall(current.IsOpen)
		isOpen = ok and value == true
	end
	if isOpen ~= open then
		open = isOpen
		BuildController.SetMenuOpen(isOpen)
	end
	refreshScale()
end

function MenuController.Toggle()
	local current = screen
	-- Phase 3 : pas d'écran Paramètres par-dessus une cinématique (D12 ; elle se passe d'une touche).
	if current == nil or (CinematicController.IsPlaying() and not open) then
		return
	end
	local ok, err = pcall(current.Toggle)
	if not ok then
		warn(`[Menu] SettingsScreen.Toggle : {err}`)
	end
	sync()
end

function MenuController.IsOpen(): boolean
	return open
end

function MenuController.IsAvailable(): boolean
	return screen ~= nil
end

function MenuController.GetUiScale(): number
	return lastScale
end

-- PHASE3_UI_HISTOIRE §7 point 4 : un autre écran utilise la croix bas (journal ouvert). Clavier (P) et engrenage
-- restent actifs. Les raisons se cumulent (comme BuildController.SetPaused).
function MenuController.SetGamepadSuppressed(reason: string, suppressed: boolean)
	if suppressed then
		gamepadSuppressed[reason] = true
	else
		gamepadSuppressed[reason] = nil
	end
end

local function connectSignal(candidate: any, name: string)
	local event = candidate[name]
	if typeof(event) ~= "table" and typeof(event) ~= "RBXScriptSignal" then
		return
	end
	local ok, err = pcall(function()
		event:Connect(function()
			sync()
		end)
	end)
	if not ok then
		warn(`[Menu] SettingsScreen.{name} : connexion impossible ({err})`)
	end
end

-- Charge l'écran de l'ui-ux s'il existe ; nil sinon (rien ne casse).
local function loadScreen(): Screen?
	-- Laisse SettingsController.Start (lancé après ce Start, ordre alphabétique) se terminer avant Init.
	task.wait()
	local uiFolder = script.Parent.Parent:WaitForChild("UI", SCREEN_WAIT)
	local moduleScript = if uiFolder then uiFolder:WaitForChild(SCREEN_NAME, SCREEN_WAIT) else nil
	if moduleScript == nil or not moduleScript:IsA("ModuleScript") then
		warn(`[Menu] UI/{SCREEN_NAME} absent : l'écran Paramètres n'est pas encore livré (OpenSettings sans effet)`)
		return nil
	end
	local ok, result = pcall(require, moduleScript)
	if not ok then
		warn(`[Menu] UI/{SCREEN_NAME} : échec du require ({result})`)
		return nil
	end
	if not hasContract(result) then
		warn(`[Menu] UI/{SCREEN_NAME} : contrat incomplet (Init, Open, Close, Toggle, IsOpen attendus)`)
		return nil
	end
	local candidate: any = result
	local initOk, initErr = pcall(candidate.Init, SettingsController)
	if not initOk then
		warn(`[Menu] SettingsScreen.Init : {initErr}`)
		return nil
	end
	connectSignal(candidate, "Opened")
	connectSignal(candidate, "Closed")
	connectSignal(candidate, "UiScaleChanged")
	-- 2026-12-08 : bouton « Revoir la cinématique d'arrivée » (onglet Cinématiques) : lecture locale, rien d'envoyé.
	if typeof(candidate.SetReplayOpening) == "function" then
		local okReplay, errReplay = pcall(candidate.SetReplayOpening, function(): boolean
			return CinematicController.ReplayOpening()
		end)
		if not okReplay then
			warn(`[Menu] SettingsScreen.SetReplayOpening : {errReplay}`)
		end
	end
	return candidate
end

function MenuController.Init() end

function MenuController.Start()
	local action = InputController.GetAction("OpenSettings")
	if action then
		action.Pressed:Connect(function()
			-- Manette : jamais en construction (croix bas = ToggleAdvanced), ni écran ouvert (navigation ; fermeture
			-- par Rond ou le bouton Fermer, gérés par l'écran).
			-- Journal ouvert (SetGamepadSuppressed) : la croix bas y fait défiler.
			local suppressed = next(gamepadSuppressed) ~= nil
			if
				InputController.GetDevice() == "Gamepad"
				and (open or suppressed or BuildController.GetStatus().mode == "Build")
			then
				return
			end
			MenuController.Toggle()
		end)
	else
		warn("[Menu] Action OpenSettings absente (Config/InputActions)")
	end
	screen = loadScreen()
	SettingsController.Changed:Connect(refreshScale)
	sync()
end

return MenuController
