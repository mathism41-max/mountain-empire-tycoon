--!strict
-- UiController : branche les écrans de la phase 3 de l'ui-ux (UI/GroomerScreen, UI/PaletteScreen, UI/StoryJournal, UI/HeritagePrompt) et l'interface de la refonte (UI/Refonte) sur les contrôleurs, lie les actions Customize, ToggleStationPanel, ToggleJournal, HeritageAction, Interact et ToggleRewards, et charge sous protection tout module d'interface (StationPanel, BuildCatalog et StoryHud sont montés par HudController). Propriétaire : lead-luau-developer.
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
-- - Refonte des 10 premières minutes (étape B4 : branchement de l'interface B3, docs/ui/REFONTE_UI.md §15.2) :
--   - UI/Refonte.Init({ send = Net.FireServer, results, progress, … }) : `results` et `progress` relaient les Remotes
--     ActionResult et ProgressEvent (copie de la table reçue). Monté -> signal RefonteMounted (HudController cache
--     l'ancien solde, la carte d'objectif, la ligne du guide, l'aide d'exploration et l'engrenage).
--   - Contexte Interact (Sink) actif seulement quand Refonte propose une invite (InteractTargetChanged), hors fenêtre
--     et hors cinématique. Interact (Carré / E) -> Refonte.Interact (encaisser > bouton au sol > améliorer).
--   - Skis d'Émile (scène du chapitre 2, SkiController) : l'invite « Chausser » active aussi le contexte Interact
--     (SkiController.PromptChanged) et passe AVANT la refonte : Interact -> SkiController.Wear tant qu'elle est proposée.
--   - ToggleMap (R3 / M, 2026-12-10) -> Refonte.ToggleMap (Carte), refermée par la même touche.
--   - ToggleRewards (croix droite / R) -> Refonte.ToggleRewards ; ToggleStationPanel (croix haut / N) ->
--     Refonte.ToggleStation (« Ma station ») quand Refonte est monté, sinon l'ancien StationPanel.Toggle. Onglet
--     « Tableau » de Ma station -> l'ancien panneau de la station (BoardChanged, affiché par HudController).
--   - Fenêtre de la refonte ouverte (WindowChanged ou relu après chaque touche) : construction, caméra et personnage
--     gelés (BuildController.SetPaused("Refonte")), croix bas sans Paramètres ; les touches de la croix venant de la
--     MANETTE n'ouvrent rien d'autre (la fenêtre navigue avec elles, GuiService) ; levée du gel une fois les touches
--     relâchées, comme le journal. Clavier : R / N restent des bascules.
--   - Phase « Awakening » (attribut Phase) : construction bloquée (BuildController.SetBlocked("Awakening")) ; le
--     serveur refuse déjà la pose (« Phase », DEC-048) : Triangle n'ouvre plus un mode où tout serait refusé.
--     Invite des vestiges cachée (HeritagePrompt deps.suppressed) : retour du Studio Director, 2026-12-07.
-- - B6, partie 4 (menu « Construire » encadré) : Refonte reçoit onBuild = GuidedBuildController.Toggle (tuile du HUD),
--   guided = GuidedBuildController (Opened éteint la pastille) et onColors = UiController.OpenColors (ligne « Couleurs »
--   de la fenêtre d'amélioration). Nuancier ouvert depuis le monde (`paletteFromWorld`) : pas fermé par la sortie du
--   mode construction (on n'y est pas), mais par une cinématique ; croix bas sans Paramètres tant qu'il est ouvert.
--
-- API :
--   UiController.Load(name, contract?): any?   -- module UI/<name> chargé une fois, nil si absent ou en erreur
--   UiController.Customize()                   -- repli du bouton tactile « Couleurs » (BindUIButton refusé)
--   UiController.OpenColors(id, kind): boolean -- B6, partie 4 : nuancier depuis la fenêtre d'amélioration (exploration)
--   UiController.ToggleStationPanel()
--   UiController.ToggleJournal()               -- repli (tactile : la ligne de mission ouvre le journal elle-même)
--   UiController.IsRefonteMounted(): boolean   -- UI/Refonte monté (HUD à icônes)
--   UiController.RefonteMounted : Signal<()>
--   UiController.IsBoardShown(): boolean       -- ancien panneau de la station demandé par l'onglet « Tableau »
--   UiController.BoardChanged : Signal<(boolean)>
--   UiController.ResyncWindows()               -- relit tout de suite l'état « fenêtre ouverte » (gel « Refonte »)
--
-- Filets du test PS5 du 2026-12-14 (blocage après le coffre de Marcel, point noir à l'écran) :
-- - Le gel « Refonte » n'était relu qu'aux FRONTS (WindowChanged, qui ne suit que les fenêtres RefonteKit, ou après
--   une touche). Refonte.IsWindowOpen compte AUSSI la scène d'un coffre (UI/ChestOpening, UI/RarityReveal) : une
--   relecture pendant la scène (Carré pressé, fenêtre fermée) posait le gel, et plus rien ne le relisait à la fin ;
--   comme la croix refuse tout pendant un gel (crossAllowed) et que le contexte Interact est coupé, le joueur restait
--   figé sans aucun bouton. L'état est maintenant relu RESYNC_SECONDS (niveau, plus seulement les fronts).
-- - Sélection manette laissée sur un objet invisible (écran éteint, objet caché) : retirée (le stick pilotait une
--   interface invisible au lieu du personnage). Jamais pendant une cinématique ni un masquage (UiHider).
-- - Curseur virtuel de la manette (rond sombre de Roblox, GamepadService) : le jeu ne l'allume jamais ; éteint dès
--   qu'il s'allume (hors menu de Roblox), et plus seulement quand aucune fenêtre n'est ouverte (UI/Refonte).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local HandsOnCameraController = require(script.Parent:WaitForChild("HandsOnCameraController"))
local HandsOnPcController = require(script.Parent:WaitForChild("HandsOnPcController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local HeritageController = require(script.Parent:WaitForChild("HeritageController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local SkiController = require(script.Parent:WaitForChild("SkiController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local StoryController = require(script.Parent:WaitForChild("StoryController"))
local SummitController = require(script.Parent:WaitForChild("SummitController"))

-- `any` : modules de l'ui-ux chargés dynamiquement ; chaque fonction est contrôlée avant usage (contrat).
type UiModule = any

local PAUSE_REASON = "Palette"
local JOURNAL_REASON = "Journal"
local REFONTE_REASON = "Refonte" -- fenêtre de la refonte ouverte (gel)
local PHASE_REASON = "Awakening" -- construction bloquée pendant le Réveil (boutons au sol)
local REFONTE_CONTRACT = { "Init", "Interact", "ToggleRewards", "ToggleStation", "IsWindowOpen", "GetInteractTarget" }
local RELEASE_TIMEOUT = 1.5 -- s : levée du gel forcée même si une touche reste tenue
local RESYNC_SECONDS = 0.25 -- s : relecture de l'état « fenêtre ouverte », de la sélection et du curseur virtuel
local RELEASE_KEYS_GAMEPAD = {
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.ButtonX,
	Enum.KeyCode.ButtonR3,
	Enum.KeyCode.ButtonSelect, -- ToggleMap (pavé tactile, DEC-179)
	Enum.KeyCode.DPadLeft, -- ToggleJournal
	Enum.KeyCode.DPadRight, -- ToggleRewards
	Enum.KeyCode.DPadUp, -- ToggleStationPanel (Ma station)
}
local RELEASE_KEYS_KEYBOARD = {
	Enum.KeyCode.Return,
	Enum.KeyCode.KeypadEnter,
	Enum.KeyCode.Backspace,
	Enum.KeyCode.C,
	Enum.KeyCode.X,
	Enum.KeyCode.Delete,
	Enum.KeyCode.J, -- ToggleJournal
	Enum.KeyCode.R, -- ToggleRewards
	Enum.KeyCode.N, -- ToggleStationPanel (Ma station)
	Enum.KeyCode.E, -- Interact
	Enum.KeyCode.M, -- ToggleMap (QWERTY)
	Enum.KeyCode.Semicolon, -- ToggleMap (touche M de l'AZERTY)
}

-- Textes de repli si une clé manque dans Strings.Palette.
local PALETTE_FALLBACK: { [string]: string } = table.freeze({
	NoTarget = "Vise ta location, ton café, ton téléski, ton garage, un banc ou un lampadaire.",
	NotRecolorable = "Cet objet ne se recolore pas.",
})

local UiController = {}

UiController.RefonteMounted = Signal.new() :: Signal.Signal<()>
UiController.BoardChanged = Signal.new() :: Signal.Signal<boolean>

local player = Players.LocalPlayer
local cache: { [string]: UiModule | false } = {}
local palette: UiModule? = nil
local journal: UiModule? = nil
local heritagePrompt: UiModule? = nil
local refonte: UiModule? = nil
local refonteWindow = false -- dernier état vu d'une fenêtre de la refonte (gel posé)
local boardShown = false
local phaseBlocked = false
local releaseTokens: { [string]: number } = {}
local paletteFromWorld = false -- nuancier ouvert depuis la fenêtre d'amélioration (hors mode construction)
local syncInteractContextLater: () -> () = function() end -- = syncInteractContext (défini plus bas)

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
	local fromWorld = paletteFromWorld
	paletteFromWorld = false
	releaseWhenKeysUp(PAUSE_REASON, paletteOpen, function()
		BuildController.SetPaused(PAUSE_REASON, false)
		if fromWorld then
			MenuController.SetGamepadSuppressed(PAUSE_REASON, false)
			syncInteractContextLater()
		end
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
	-- DEC-166 : couleurs des bâtiments désactivées (Config/Features.BuildingColors) : R3 / C ne fait rien (aucun message).
	if not CustomizeRules.ColorsEnabled() then
		return
	end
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

-- B6, partie 4 : nuancier d'un objet posé, ouvert par la ligne « Couleurs » de la fenêtre d'amélioration (exploration).
-- Faux (et message d'erreur) si l'objet n'est pas recolorable ou si le nuancier ne peut pas s'ouvrir.
function UiController.OpenColors(id: number, kind: string): boolean
	local screen = palette
	if screen == nil or paletteOpen() or CinematicController.IsPlaying() then
		return false
	end
	if not CustomizeRules.CanRecolor(if kind == "Lift" then "TBar" else kind) then
		BuildController.Message:Fire(paletteText("NotRecolorable"), "error")
		return false
	end
	paletteFromWorld = true
	local ok, opened, reason = safeCall("PaletteScreen", screen, "Open", { id = id, kind = kind })
	if not ok or opened ~= true then
		paletteFromWorld = false
		BuildController.Message:Fire(
			if typeof(reason) == "string" then reason else paletteText("NotRecolorable"),
			"error"
		)
		return false
	end
	MenuController.SetGamepadSuppressed(PAUSE_REASON, true)
	-- Carré / E servent au nuancier : plus d'invite « Améliorer » (elle rouvrirait la fenêtre d'amélioration).
	InputController.SetContext("Interact", false)
	return true
end

-- ===== Panneau de la station =====

-- Refonte montée : « Ma station » (voir plus bas, toggleStation) ; sinon l'ancien panneau replié <-> complet.
local toggleStation: () -> ()

function UiController.ToggleStationPanel()
	if refonte then
		toggleStation()
		return
	end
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

-- Boucle du début : écran du PC ouvert ou attente au comptoir. Rond y sert à sortir : aucune fenêtre ne s'ouvre par-dessus.
local function handsOnView(): boolean
	return HandsOnPcController.IsOpen() or HandsOnCameraController.IsWaiting()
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
	if
		BuildController.IsPaused()
		or GroomerController.IsDriving()
		or CinematicController.IsPlaying()
		or handsOnView()
	then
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

-- ===== Refonte (HUD à icônes, invites, fenêtres) =====

local function refonteCall(field: string, ...: any): (boolean, ...any)
	local module = refonte
	if module == nil then
		return false
	end
	return safeCall("Refonte", module, field, ...)
end

local function refonteWindowOpen(): boolean
	local ok, value = refonteCall("IsWindowOpen")
	return ok and value == true
end

-- Contexte Interact (Sink sur Carré / E) seulement quand une invite de la refonte existe, hors fenêtre et cinématique.
local function syncInteractContext()
	local ok, target = refonteCall("GetInteractTarget")
	local active = (SkiController.HasPrompt() or (ok and typeof(target) == "string"))
		and not refonteWindow
		and not paletteFromWorld
		and not CinematicController.IsPlaying()
	InputController.SetContext("Interact", active)
end
syncInteractContextLater = syncInteractContext

-- Fenêtre de la refonte ouverte : gel (construction, caméra, personnage) et croix bas sans Paramètres ; levée une
-- fois les touches relâchées (au plus RELEASE_TIMEOUT s), comme le journal. Idempotent : relu après chaque touche
-- et sur WindowChanged (Refonte le relit 5 fois par seconde).
local function syncRefonteWindow()
	local open = refonteWindowOpen()
	if open == refonteWindow then
		return
	end
	refonteWindow = open
	if open then
		bumpToken(REFONTE_REASON)
		BuildController.SetPaused(REFONTE_REASON, true)
		MenuController.SetGamepadSuppressed(REFONTE_REASON, true)
	else
		releaseWhenKeysUp(REFONTE_REASON, refonteWindowOpen, function()
			BuildController.SetPaused(REFONTE_REASON, false)
			MenuController.SetGamepadSuppressed(REFONTE_REASON, false)
		end)
	end
	syncInteractContext()
end

-- Touches de la croix (ToggleRewards, Ma station) : fenêtre de la refonte ouverte -> la MANETTE navigue avec la croix
-- (rien d'autre ne s'ouvre), le clavier (R / N) bascule ; sinon en exploration seulement, hors gel et conduite.
local function crossAllowed(): boolean
	if refonteWindowOpen() then
		return InputController.GetDevice() ~= "Gamepad"
	end
	if
		BuildController.IsPaused()
		or GroomerController.IsDriving()
		or CinematicController.IsPlaying()
		or handsOnView()
	then
		return false
	end
	return BuildController.GetStatus().mode == "Explore"
end

local function interact()
	if SkiController.HasPrompt() and SkiController.Wear() then
		return -- skis d'Émile chaussés (scène du chapitre 2) : la pression ne sert à rien d'autre
	end
	refonteCall("Interact")
	syncRefonteWindow() -- Carré devant un bâtiment ouvre le panneau des améliorations
end

local function toggleRewards()
	if refonte == nil or not crossAllowed() then
		return
	end
	refonteCall("ToggleRewards")
	syncRefonteWindow()
end

-- Carte (R3 / M, 4e essai du créateur, 2026-12-10) : la même touche la ferme ; l'ouvrir suit la règle de la croix
-- (exploration, hors gel et conduite ; manette : rien d'autre ne s'ouvre pendant une fenêtre).
local function toggleMap()
	if refonte == nil then
		return
	end
	local ok, open = refonteCall("IsMapOpen")
	if not (ok and open == true) and not crossAllowed() then
		return
	end
	refonteCall("ToggleMap")
	syncRefonteWindow()
end

toggleStation = function()
	if not crossAllowed() then
		return
	end
	refonteCall("ToggleStation")
	syncRefonteWindow()
end

-- Onglet « Tableau » de Ma station : l'ancien panneau de la station, affiché (vue complète) ou de nouveau caché.
-- Appelé alors que la fenêtre se ferme (gel encore posé) : pas de garde IsPaused ici.
local function toggleBoard()
	boardShown = not boardShown
	local panel = UiController.Load("StationPanel", { "Toggle" })
	if panel and boardShown then
		safeCall("StationPanel", panel, "SetExpanded", true)
	end
	UiController.BoardChanged:Fire(boardShown)
	if panel then
		safeCall("StationPanel", panel, "Refresh")
	end
end

-- Réveil (boutons au sol) : pas de construction libre ; le serveur refuse déjà la pose (« Phase »).
local function syncPhase()
	local awakening = player:GetAttribute(ClientContract.PlayerAttributes.Phase) == "Awakening"
	if awakening ~= phaseBlocked then
		phaseBlocked = awakening
		BuildController.SetBlocked(PHASE_REASON, awakening)
	end
end

-- Relais d'une Remote serveur -> client vers un signal local (une copie de la table par message).
local function relay(name: string, target: Signal.Signal<any>)
	local ok, err = pcall(Net.OnClientEvent, name, function(payload: unknown)
		if typeof(payload) == "table" then
			target:Fire(table.clone(payload :: any))
		end
	end)
	if not ok then
		warn(`[Ui] Remote {name} non suivie : {err}`)
	end
end

local function mountRefonte()
	local module = UiController.Load("Refonte", REFONTE_CONTRACT)
	if module == nil then
		return
	end
	local results = Signal.new() :: Signal.Signal<any>
	local progress = Signal.new() :: Signal.Signal<any>
	local ok = safeCall("Refonte", module, "Init", {
		-- Intentions seulement : le nom vient du code de l'interface, Net refuse une Remote hors catalogue.
		send = function(name: string, ...: any): boolean
			Net.FireServer(name, ...)
			return true
		end,
		results = results,
		progress = progress,
		input = InputController,
		build = BuildController,
		cinematic = CinematicController,
		groomer = GroomerController,
		menu = MenuController,
		onJournal = UiController.ToggleJournal,
		onSettings = MenuController.Toggle,
		onBoard = toggleBoard,
		onBuild = GuidedBuildController.Toggle,
		guided = GuidedBuildController,
		summit = SummitController,
		-- 2026-12-10 : GetBoltSpot() (pied de la gare aval pendant l'attente du dernier boulon) pour le guidage au sol.
		bolt = HeritageBoltController,
		onColors = UiController.OpenColors,
		getUiScalePreference = MenuController.GetUiScale,
		uiScaleChanged = MenuController.UiScaleChanged,
	})
	if not ok then
		return
	end
	refonte = module
	relay(Network.Names.ActionResult, results)
	relay(Network.Names.ProgressEvent, progress)
	connectSignal("Refonte", module, "InteractTargetChanged", syncInteractContext)
	connectSignal("Refonte", module, "WindowChanged", syncRefonteWindow)
	syncInteractContext()
	UiController.RefonteMounted:Fire()
end

function UiController.IsRefonteMounted(): boolean
	return refonte ~= nil
end

function UiController.ResyncWindows()
	if refonte ~= nil then
		syncRefonteWindow()
	end
end

-- ===== Filets (test PS5 du 2026-12-14) =====

-- Objet réellement à l'écran : visible jusqu'à son écran, et l'écran allumé.
local function shownOnScreen(object: Instance): boolean
	local node: Instance? = object
	while node ~= nil do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		if node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local hiderModule: any = false -- false : pas encore cherché ; nil : introuvable

local function hiding(): boolean
	if hiderModule == false then
		hiderModule = nil
		local client = script.Parent.Parent
		local cinematic = client:FindFirstChild("Cinematic")
		local heritage = if cinematic then cinematic:FindFirstChild("Heritage") else nil
		local module = if heritage then heritage:FindFirstChild("UiHider") else nil
		if module and module:IsA("ModuleScript") then
			local ok, value = pcall(require, module)
			hiderModule = if ok then value else nil
		end
	end
	local module = hiderModule
	if module == nil then
		return false
	end
	local ok, depth = pcall(module.Depth)
	return ok and typeof(depth) == "number" and depth > 0
end

-- Sélection manette sur un objet invisible : retirée (sinon le stick et la Croix pilotent une interface cachée).
-- Seulement quand AUCUN écran du jeu n'est ouvert (fenêtre, scène de coffre, menu, nuancier, journal), et si l'objet
-- est resté caché sur deux relectures de suite (jamais pendant l'ouverture animée d'un écran).
local hiddenSelection: Instance? = nil
local hiddenSelectionWarnings = 0
local function clearHiddenSelection()
	local selected = GuiService.SelectedObject
	local busy = selected == nil
		or CinematicController.IsPlaying()
		or hiding()
		or refonteWindowOpen()
		or MenuController.IsOpen()
		or paletteOpen()
		or journalOpen()
	if busy or shownOnScreen(selected :: GuiObject) then
		hiddenSelection = nil
		return
	end
	if hiddenSelection ~= selected then
		hiddenSelection = selected -- 1re relecture : on attend la suivante
		return
	end
	hiddenSelection = nil
	GuiService.SelectedObject = nil
	if hiddenSelectionWarnings < 5 then
		hiddenSelectionWarnings += 1
		warn(`[Ui] sélection manette sur un objet caché retirée : {(selected :: GuiObject):GetFullName()}`)
	end
end

-- Curseur virtuel de la manette : éteint dès qu'il est allumé (hors menu de Roblox, qui garde sa propre navigation).
local function releaseGamepadCursor()
	local service = (game :: any):GetService("GamepadService")
	if service.GamepadCursorEnabled ~= true or GuiService.MenuIsOpen then
		return
	end
	service:DisableGamepadCursor()
end

local function watchSafetyNets()
	local okService, service = pcall(function(): any
		return (game :: any):GetService("GamepadService")
	end)
	if okService and service then
		pcall(function()
			service:GetPropertyChangedSignal("GamepadCursorEnabled"):Connect(function()
				task.defer(function()
					pcall(releaseGamepadCursor)
				end)
			end)
		end)
	end
	task.spawn(function()
		local warned = false
		while true do
			task.wait(RESYNC_SECONDS)
			for _, net in { UiController.ResyncWindows, clearHiddenSelection, releaseGamepadCursor } do
				local ok, err = pcall(net)
				if not ok and not warned then
					warned = true
					warn(`[Ui] filets de l'interface : {err}`)
				end
			end
		end
	end)
end

function UiController.IsBoardShown(): boolean
	return boardShown
end

-- ===== Cycle de vie =====

local function bindAction(
	name: "Customize" | "ToggleStationPanel" | "ToggleJournal" | "HeritageAction" | "Interact" | "ToggleRewards" | "ToggleMap",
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
		if paletteOpen() and not paletteFromWorld and BuildController.GetStatus().mode ~= "Build" then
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
			-- Refonte montée et phase Réveil : aucune invite de vestige (les boutons au sol guident ; Carré / E
			-- appartiennent à l'invite de la refonte). Relu à chaque passage de l'invite (4 fois par seconde).
			suppressed = function(): boolean
				return refonte ~= nil and phaseBlocked
			end,
			getUiScalePreference = MenuController.GetUiScale,
			uiScaleChanged = MenuController.UiScaleChanged,
		})
		if ok then
			heritagePrompt = prompt
			connectSignal("HeritagePrompt", prompt, "TargetChanged", syncHeritageContext)
			syncHeritageContext(heritageTarget())
		end
	end

	-- Refonte (étape B4) : HUD à icônes, invites, fenêtres ; en dernier (l'ancien HUD reste si elle échoue).
	mountRefonte()
	watchSafetyNets() -- test PS5 du 2026-12-14 : gel « Refonte » relu en continu, sélection cachée, curseur virtuel
	-- Invite « Chausser » des skis d'Émile : contexte Interact (Carré / E) tant qu'elle est proposée.
	SkiController.PromptChanged:Connect(function(_on: boolean)
		syncInteractContext()
	end)
	player:GetAttributeChangedSignal(ClientContract.PlayerAttributes.Phase):Connect(syncPhase)
	syncPhase()

	CinematicController.Started:Connect(function()
		closePalette()
		closeJournal()
		InputController.SetContext("Heritage", false)
		InputController.SetContext("Interact", false)
	end)
	CinematicController.Ended:Connect(function()
		syncHeritageContext(heritageTarget())
		syncInteractContext()
	end)

	bindAction("Customize", UiController.Customize)
	bindAction("ToggleStationPanel", UiController.ToggleStationPanel)
	bindAction("ToggleJournal", UiController.ToggleJournal)
	bindAction("HeritageAction", activateHeritage)
	bindAction("Interact", interact)
	bindAction("ToggleRewards", toggleRewards)
	-- DEC-179 (2026-12-14) : R3 = vue 1re / 3e personne. Le pavé tactile (ButtonSelect) ouvre la Carte : la navigation
	-- automatique de Roblox par Select est coupée (sinon l'appui lance aussi le mode de sélection d'interface).
	GuiService.AutoSelectGuiEnabled = false
	local viewAction = InputController.GetAction("ViewToggle")
	if viewAction then
		viewAction.Pressed:Connect(function()
			local player = Players.LocalPlayer
			if player.CameraMode == Enum.CameraMode.LockFirstPerson then
				player.CameraMode = Enum.CameraMode.Classic
				player.CameraMinZoomDistance = 0.5
			else
				player.CameraMode = Enum.CameraMode.LockFirstPerson
			end
		end)
	else
		warn("[Ui] Action ViewToggle absente (Config/InputActions)")
	end
	-- 2026-12-10 (créateur) : pour le compte admin, R3 maintenu 1 s ouvre le menu admin (AdminController) ; la Carte
	-- s'ouvre alors au relâchement d'un appui court. Les autres joueurs : ouverture à l'appui, comme avant.
	local mapAction = InputController.GetAction("ToggleMap")
	if mapAction then
		local pressedAt: number? = nil
		mapAction.Pressed:Connect(function()
			if Players.LocalPlayer:GetAttribute("IsAdmin") == true then
				pressedAt = os.clock()
			else
				toggleMap()
			end
		end)
		mapAction.Released:Connect(function()
			local at = pressedAt
			pressedAt = nil
			if at ~= nil and os.clock() - at < 1 then
				toggleMap()
			end
		end)
	else
		warn("[Ui] Action ToggleMap absente (Config/InputActions)")
	end
end

return UiController
