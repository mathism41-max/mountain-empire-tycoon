--!strict
-- UiController : branche les écrans de la phase 3 de l'ui-ux (UI/GroomerScreen, UI/PaletteScreen, UI/StoryJournal, UI/HeritagePrompt) sur les contrôleurs, lie les actions Customize, ToggleStationPanel, ToggleJournal et HeritageAction, et charge sous protection tout module d'interface (StationPanel, BuildCatalog et StoryHud sont montés par HudController). Propriétaire : lead-luau-developer.
--
-- Référence : docs/ui/PHASE3_UI.md §6 (points 3, 5, 6, 8) ; GDD v1.3 §10.2 à §10.4 ; D6 (Input Action System).
-- - Chargement PROTÉGÉ (comme SettingsScreen dans MenuController) : module absent, require en erreur, contrat
--   incomplet ou Init en erreur -> UN avertissement, l'écran concerné ne s'affiche pas, le reste du jeu tourne.
-- - Intentions seulement : l'interface passe par BuildController (RequestPaint, SelectKind) et GroomerController
--   (RequestStart, RequestExit, SetThrottle). Aucune Remote ici.
-- - Customize (Build : R3 / C ; tactile : bouton « Couleurs » du HUD) : nuancier de l'objet VISÉ (status.hoverId,
--   status.hoverKind ; téléski "Lift" -> genre recolorable "TBar", vérifié par PaletteScreen.Open). Refus -> message
--   d'erreur du HUD (BuildController.Message, ton « error »).
-- - Nuancier ouvert : construction gelée (BuildController.SetPaused("Palette")), comme le menu : la Croix, le Carré et
--   le Rond servent au nuancier seulement. À la fermeture, le gel n'est levé qu'une fois les touches du nuancier
--   relâchées (au plus RELEASE_TIMEOUT s) : le Carré qui applique ou le Rond qui ferme ne doivent pas déclencher
--   aussi Démolir ou Quitter la construction. Lecture de l'état des touches (UserInputService) : garde seulement,
--   aucune action de jeu n'y est liée (D6).
-- - ToggleStationPanel (Explore : croix haut / N) : StationPanel.Toggle, en exploration seulement, hors gel (menu,
--   nuancier, cinématique) et hors conduite de la dameuse.
-- - Histoire et vestiges (docs/ui/PHASE3_UI_HISTOIRE.md §7 points 2 et 3) :
--   - ToggleJournal (Explore : croix gauche / J) : StoryJournal.Toggle ; ouverture en exploration seulement, hors gel,
--     hors cinématique et hors conduite ; fermeture toujours permise. Journal ouvert : construction, caméra et
--     personnage gelés (BuildController.SetPaused("Journal")) et croix bas de la manette sans Paramètres
--     (MenuController.SetGamepadSuppressed("Journal")) ; à la fermeture, levée une fois Rond (ou la touche
--     d'ouverture) relâché, comme le nuancier. Une cinématique ferme le journal.
--   - Contexte Heritage (Sink) actif seulement quand HeritagePrompt propose un vestige actionnable (TargetChanged) ;
--     coupé au début d'une cinématique, resynchronisé à la fin. HeritageAction (Carré / E) -> HeritagePrompt.Activate.
--   - Taille de l'interface suivie en direct : uiScaleChanged = MenuController.UiScaleChanged passé aux 4 écrans.
--
-- API :
--   UiController.Load(name, contract?): any?   -- module UI/<name> chargé une fois, nil si absent ou en erreur
--   UiController.Customize()                   -- repli du bouton tactile « Couleurs » (BindUIButton refusé)
--   UiController.ToggleStationPanel()
--   UiController.ToggleJournal()               -- repli (tactile : la ligne de mission ouvre le journal elle-même)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local HeritageController = require(script.Parent:WaitForChild("HeritageController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local StoryController = require(script.Parent:WaitForChild("StoryController"))

-- `any` : modules de l'ui-ux chargés dynamiquement ; chaque fonction est contrôlée avant usage (contrat).
type UiModule = any

local PAUSE_REASON = "Palette"
local JOURNAL_REASON = "Journal"
local RELEASE_TIMEOUT = 1.5 -- s : levée du gel forcée même si une touche reste tenue
local RELEASE_KEYS_GAMEPAD = {
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.ButtonX,
	Enum.KeyCode.ButtonR3,
	Enum.KeyCode.DPadLeft, -- ToggleJournal
}
local RELEASE_KEYS_KEYBOARD = {
	Enum.KeyCode.Return,
	Enum.KeyCode.KeypadEnter,
	Enum.KeyCode.Backspace,
	Enum.KeyCode.C,
	Enum.KeyCode.X,
	Enum.KeyCode.Delete,
	Enum.KeyCode.J, -- ToggleJournal
}

-- Textes de repli si une clé manque dans Strings.Palette.
local PALETTE_FALLBACK: { [string]: string } = table.freeze({
	NoTarget = "Vise ta location, ton café, ton téléski, ton garage, un banc ou un lampadaire.",
	NotRecolorable = "Cet objet ne se recolore pas.",
})

local UiController = {}

local cache: { [string]: UiModule | false } = {}
local palette: UiModule? = nil
local journal: UiModule? = nil
local heritagePrompt: UiModule? = nil
local releaseTokens: { [string]: number } = {}

local function paletteText(key: string): string
	local source = (Strings :: any).Palette
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else PALETTE_FALLBACK[key]
end

-- Module UI/<name> (ModuleScript frère du dossier Controllers), chargé une seule fois. `contract` : fonctions
-- exigées. Absent, en erreur ou incomplet -> un avertissement, nil (et nil ensuite, sans nouvel avertissement).
-- Ne yield pas : le dossier UI est copié avec les scripts du joueur (FindFirstChild suffit).
function UiController.Load(name: string, contract: { string }?): UiModule?
	local cached = cache[name]
	if cached ~= nil then
		return if cached == false then nil else cached
	end
	local folder = script.Parent.Parent:FindFirstChild("UI")
	local moduleScript = if folder then folder:FindFirstChild(name) else nil
	if moduleScript == nil or not moduleScript:IsA("ModuleScript") then
		warn(`[Ui] UI/{name} absent : écran non branché, le reste du jeu continue`)
		cache[name] = false
		return nil
	end
	local ok, result = pcall(require, moduleScript)
	if not ok then
		warn(`[Ui] UI/{name} : échec du require ({result})`)
		cache[name] = false
		return nil
	end
	if typeof(result) ~= "table" then
		warn(`[Ui] UI/{name} ne renvoie pas une table`)
		cache[name] = false
		return nil
	end
	for _, field in contract or {} do
		if typeof((result :: any)[field]) ~= "function" then
			warn(`[Ui] UI/{name} : contrat incomplet ({field} attendu)`)
			cache[name] = false
			return nil
		end
	end
	cache[name] = result
	return result
end

-- Appel protégé d'une fonction d'un module UI ; (true, résultats…) ou (false, erreur) avec avertissement.
local function safeCall(moduleName: string, target: UiModule, field: string, ...: any): (boolean, ...any)
	local fn = if typeof(target) == "table" then target[field] else nil
	if typeof(fn) ~= "function" then
		return false
	end
	local results = table.pack(pcall(fn, ...))
	if not results[1] then
		warn(`[Ui] {moduleName}.{field} : {results[2]}`)
		return false
	end
	return table.unpack(results, 1, results.n)
end

local function connectSignal(moduleName: string, target: UiModule, field: string, callback: (...any) -> ())
	local event = if typeof(target) == "table" then target[field] else nil
	if typeof(event) ~= "table" and typeof(event) ~= "RBXScriptSignal" then
		warn(`[Ui] {moduleName}.{field} absent`)
		return
	end
	local ok, err = pcall(function()
		event:Connect(callback)
	end)
	if not ok then
		warn(`[Ui] {moduleName}.{field} : connexion impossible ({err})`)
	end
end

-- ===== Nuancier =====

local function paletteOpen(): boolean
	local screen = palette
	if screen == nil then
		return false
	end
	local ok, value = safeCall("PaletteScreen", screen, "IsOpen")
	return ok and value == true
end

-- Une touche du nuancier (ou le clic) est-elle encore tenue ?
local function releaseKeyHeld(): boolean
	for _, gamepad in UserInputService:GetConnectedGamepads() do
		for _, key in RELEASE_KEYS_GAMEPAD do
			if UserInputService:IsGamepadButtonDown(gamepad, key) then
				return true
			end
		end
	end
	for _, key in RELEASE_KEYS_KEYBOARD do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

-- Nouveau jeton pour une raison de gel : invalide une levée en attente (réouverture pendant l'attente).
local function bumpToken(reason: string): number
	local token = (releaseTokens[reason] or 0) + 1
	releaseTokens[reason] = token
	return token
end

-- Lève le gel `reason` une fois les touches relâchées (au plus RELEASE_TIMEOUT s), si l'écran est resté fermé.
local function releaseWhenKeysUp(reason: string, stillOpen: () -> boolean, onRelease: () -> ())
	local token = bumpToken(reason)
	task.spawn(function()
		local deadline = os.clock() + RELEASE_TIMEOUT
		while releaseTokens[reason] == token and os.clock() < deadline do
			local ok, held = pcall(releaseKeyHeld)
			if not ok or not held then
				break
			end
			task.wait()
		end
		if releaseTokens[reason] == token and not stillOpen() then
			onRelease()
		end
	end)
end

local function onPaletteOpened()
	bumpToken(PAUSE_REASON)
	BuildController.SetPaused(PAUSE_REASON, true)
end

local function onPaletteClosed()
	releaseWhenKeysUp(PAUSE_REASON, paletteOpen, function()
		BuildController.SetPaused(PAUSE_REASON, false)
	end)
end

local function closePalette()
	local screen = palette
	if screen and paletteOpen() then
		safeCall("PaletteScreen", screen, "Close")
	end
end

-- Customize : nuancier de l'objet visé (mode construction, hors gel).
function UiController.Customize()
	local screen = palette
	if screen == nil or paletteOpen() or BuildController.IsPaused() then
		return
	end
	local status = BuildController.GetStatus()
	if not status.ready or status.mode ~= "Build" then
		return
	end
	local id, kind = status.hoverId, status.hoverKind
	if id == nil or kind == nil then
		BuildController.Message:Fire(paletteText("NoTarget"), "error")
		return
	end
	if not CustomizeRules.CanRecolor(if kind == "Lift" then "TBar" else kind) then
		BuildController.Message:Fire(paletteText("NotRecolorable"), "error")
		return
	end
	local ok, opened, reason = safeCall("PaletteScreen", screen, "Open", { id = id, kind = kind })
	if ok and opened ~= true then
		BuildController.Message:Fire(
			if typeof(reason) == "string" then reason else paletteText("NotRecolorable"),
			"error"
		)
	end
end

-- ===== Panneau de la station =====

function UiController.ToggleStationPanel()
	local panel = UiController.Load("StationPanel", { "Toggle" })
	if panel == nil or BuildController.IsPaused() or GroomerController.IsDriving() then
		return
	end
	if BuildController.GetStatus().mode ~= "Explore" then
		return
	end
	safeCall("StationPanel", panel, "Toggle")
end

-- ===== Journal de l'histoire =====

local function journalOpen(): boolean
	local screen = journal
	if screen == nil then
		return false
	end
	local ok, value = safeCall("StoryJournal", screen, "IsOpen")
	return ok and value == true
end

local function onJournalOpened()
	bumpToken(JOURNAL_REASON)
	BuildController.SetPaused(JOURNAL_REASON, true)
	MenuController.SetGamepadSuppressed(JOURNAL_REASON, true)
end

local function onJournalClosed()
	releaseWhenKeysUp(JOURNAL_REASON, journalOpen, function()
		BuildController.SetPaused(JOURNAL_REASON, false)
		MenuController.SetGamepadSuppressed(JOURNAL_REASON, false)
	end)
end

local function closeJournal()
	local screen = journal
	if screen and journalOpen() then
		safeCall("StoryJournal", screen, "Close")
	end
end

-- ToggleJournal : fermer est toujours permis ; ouvrir en exploration seulement, hors gel (menu, nuancier,
-- cinématique), hors cinématique et hors conduite de la dameuse.
function UiController.ToggleJournal()
	local screen = journal
	if screen == nil then
		return
	end
	if journalOpen() then
		safeCall("StoryJournal", screen, "Close")
		return
	end
	if BuildController.IsPaused() or GroomerController.IsDriving() or CinematicController.IsPlaying() then
		return
	end
	if BuildController.GetStatus().mode ~= "Explore" then
		return
	end
	safeCall("StoryJournal", screen, "Open")
end

-- ===== Vestiges =====

-- Contexte Heritage actif seulement si l'invite propose un vestige actionnable (jamais pendant une cinématique).
local function syncHeritageContext(target: unknown)
	local active = typeof(target) == "string" and not CinematicController.IsPlaying()
	InputController.SetContext("Heritage", active)
end

local function heritageTarget(): string?
	local prompt = heritagePrompt
	if prompt == nil then
		return nil
	end
	local ok, value = safeCall("HeritagePrompt", prompt, "GetTarget")
	return if ok and typeof(value) == "string" then value else nil
end

local function activateHeritage()
	local prompt = heritagePrompt
	if prompt then
		safeCall("HeritagePrompt", prompt, "Activate")
	end
end

-- ===== Cycle de vie =====

local function bindAction(
	name: "Customize" | "ToggleStationPanel" | "ToggleJournal" | "HeritageAction",
	callback: () -> ()
)
	local action = InputController.GetAction(name)
	if action == nil then
		warn(`[Ui] Action {name} absente (Config/InputActions)`)
		return
	end
	action.Pressed:Connect(callback)
end

function UiController.Init() end

function UiController.Start()
	-- Dameuse : bouton « Damer la piste », écran de conduite, fondus, retours (GroomDone remplace le repli Place).
	local groomerScreen = UiController.Load("GroomerScreen", { "Init" })
	if groomerScreen then
		local ok = safeCall("GroomerScreen", groomerScreen, "Init", {
			groomer = GroomerController,
			input = InputController,
			build = BuildController,
			getUiScalePreference = MenuController.GetUiScale,
			uiScaleChanged = MenuController.UiScaleChanged,
		})
		GroomerController.SetScreenAttached(ok)
	end

	-- Nuancier : gel de la construction tant qu'il est ouvert.
	local paletteScreen = UiController.Load("PaletteScreen", { "Init", "Open", "Close", "IsOpen" })
	if paletteScreen then
		local ok = safeCall("PaletteScreen", paletteScreen, "Init", {
			build = BuildController,
			input = InputController,
			getUiScalePreference = MenuController.GetUiScale,
			uiScaleChanged = MenuController.UiScaleChanged,
		})
		if ok then
			palette = paletteScreen
			connectSignal("PaletteScreen", paletteScreen, "Opened", onPaletteOpened)
			connectSignal("PaletteScreen", paletteScreen, "Closed", onPaletteClosed)
		end
	end
	-- Sortie du mode construction (blocage, réapparition…) ou cinématique : le nuancier se ferme sans appliquer.
	BuildController.StateChanged:Connect(function()
		if paletteOpen() and BuildController.GetStatus().mode ~= "Build" then
			closePalette()
		end
	end)
	-- Journal de l'histoire (PHASE3_UI_HISTOIRE §7 point 3) : lecture seule, gel pendant qu'il est ouvert.
	local storyJournal = UiController.Load("StoryJournal", { "Init", "Open", "Close", "Toggle", "IsOpen" })
	if storyJournal then
		local ok = safeCall("StoryJournal", storyJournal, "Init", {
			story = StoryController,
			heritage = HeritageController,
			input = InputController,
			getUiScalePreference = MenuController.GetUiScale,
			uiScaleChanged = MenuController.UiScaleChanged,
		})
		if ok then
			journal = storyJournal
			connectSignal("StoryJournal", storyJournal, "Opened", onJournalOpened)
			connectSignal("StoryJournal", storyJournal, "Closed", onJournalClosed)
		end
	end

	-- Invite des vestiges (§7 point 2) : contexte Heritage suivi sur TargetChanged.
	local prompt = UiController.Load("HeritagePrompt", { "Init", "Activate", "GetTarget" })
	if prompt then
		local ok = safeCall("HeritagePrompt", prompt, "Init", {
			heritage = HeritageController,
			build = BuildController,
			input = InputController,
			story = StoryController,
			groomer = GroomerController,
			cinematic = CinematicController,
			getUiScalePreference = MenuController.GetUiScale,
			uiScaleChanged = MenuController.UiScaleChanged,
		})
		if ok then
			heritagePrompt = prompt
			connectSignal("HeritagePrompt", prompt, "TargetChanged", syncHeritageContext)
			syncHeritageContext(heritageTarget())
		end
	end

	CinematicController.Started:Connect(function()
		closePalette()
		closeJournal()
		InputController.SetContext("Heritage", false)
	end)
	CinematicController.Ended:Connect(function()
		syncHeritageContext(heritageTarget())
	end)

	bindAction("Customize", UiController.Customize)
	bindAction("ToggleStationPanel", UiController.ToggleStationPanel)
	bindAction("ToggleJournal", UiController.ToggleJournal)
	bindAction("HeritageAction", activateHeritage)
end

return UiController
