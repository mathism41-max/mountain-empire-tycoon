--!strict
-- ObjectivesBookController : branche le carnet « Objectifs | Ma station » (UI/ObjectivesBookView) et la ligne
-- « Objectif : … » sous l'argent (UI/ObjectiveHudLine) sur les attributs du joueur, la Remote ChapterCollect et les quêtes
-- du jour (Controllers/QuestController). Maquettes validées par le créateur le 2026-12-17. Propriétaire : ui-ux (écrit à
-- la demande du Studio Director ; relecture lead-luau-developer).
--
-- INERTE tant que l'attribut Player ObjectivesBook n'est pas vrai (Config/Features.ObjectivesBook éteint, dérogation
-- Studio « ObjectivesBook true ») : rien n'est créé, aucun écouteur d'attribut, l'ancien carnet (UI/StoryJournal,
-- UI/DailyQuestsBook) et l'ancien HUD restent exactement comme avant. Allumé : le raccourci Quêtes (croix gauche / J,
-- médaillon « Quêtes ») ouvre ce carnet sur Objectifs (délégation dans UI/StoryJournal : Open, OpenDaily, Close,
-- IsOpen ; signaux Opened / Closed relayés, donc le gel de UiController reste le même).
--
-- Règles :
-- - Intentions seulement : ChapterCollect envoie UN entier (numéro du chapitre), jamais un montant ; QuestController.Claim
--   pour les quêtes du jour. Montants et coffres affichés : ceux de la réponse du serveur.
-- - « Nouveau ! » : en mémoire pour la SESSION seulement (la liste des guides vus, Utilities/GuideSeenRules.Ids, est
--   fermée et partagée : y ajouter des identifiants est au Lead Luau). La ligne en cours au chargement et les chiffres
--   déjà révélés au chargement ne sont pas « nouveaux ».
-- - « Y aller » : après Config/ObjectivesBook.NudgeAfterSeconds sans objectif réussi (horloge os.clock, depuis
--   l'allumage ou le dernier objectif réussi). Le carnet se ferme, puis repère sur la plaque au sol visée
--   (UI/PadGuide.Pin, mêmes empreintes que la Carte) ; aucune plaque guidable : la Carte s'ouvre (UI/Refonte.ToggleMap).
-- - Pas de boucle par image : signaux d'attributs ; un seul task.delay pour l'apparition de « Y aller ».
--
-- API (UI/StoryJournal, sans require au chargement) :
--   ObjectivesBookController.IsActive(): boolean
--   ObjectivesBookController.Open(tab?: "Objectives" | "Station")
--   ObjectivesBookController.RequestClose()     -- raccourci Journal / code ; ignoré juste après une touche de la croix
--   ObjectivesBookController.Close()            -- toujours (cinématique)
--   ObjectivesBookController.IsOpen(): boolean
--   ObjectivesBookController.Opened / Closed : Signal<()>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local EconomyRules = require(Utilities:WaitForChild("EconomyRules"))
local Format = require(Utilities:WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local ObjectivesBook = require(Shared:WaitForChild("Config"):WaitForChild("ObjectivesBook"))
local ObjectivesBookRules = require(Utilities:WaitForChild("ObjectivesBookRules"))
local Signal = require(Utilities:WaitForChild("Signal"))
local StartGoalsRules = require(Utilities:WaitForChild("StartGoalsRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local Notices = require(UI:WaitForChild("Notices"))
local ObjectiveHudLine = require(UI:WaitForChild("ObjectiveHudLine"))
local ObjectivesBookUiRules = require(UI:WaitForChild("ObjectivesBookUiRules"))
local ObjectivesBookView = require(UI:WaitForChild("ObjectivesBookView"))

local ATTR = ClientContract.PlayerAttributes
local FLAG_ATTR = ATTR.ObjectivesBook
local LOOP_INCOME = "HandsOnIncomePerMinute" -- ce que Léa encaisse seule (Services/HandsOnService)
local GO_DELAY = 0.2 -- s : « Y aller » agit après la fermeture du carnet (gel des fenêtres relu par UiController)
local HOOK_TRIES = 15 -- recherche de l'écran du HUD (monté plus tard par UI/Refonte), toutes les 2 s

type Tab = ObjectivesBookUiRules.Tab

local player = Players.LocalPlayer

local ObjectivesBookController = {}
ObjectivesBookController.Opened = Signal.new() :: Signal.Signal<()>
ObjectivesBookController.Closed = Signal.new() :: Signal.Signal<()>

local active = false
local viewReady = false
local connections: { any } = {} -- RBXScriptConnection et connexions de Utilities/Signal (Disconnect)

local function keep(connection: any)
	table.insert(connections, connection)
end
local resultConnection: RBXScriptConnection? = nil

-- Contrôleurs et écrans retrouvés tard (aucun require croisé au chargement).
local input: any = nil
local menu: any = nil
local quests: any = nil
local cinematic: any = nil

-- « Nouveau ! » (session) et « Y aller ».
local loaded = false
local lastNowId: string? = nil
local lastSkiers: any = nil
local unseenObjectives: { [string]: boolean } = {}
local unseenStats: { [string]: boolean } = {}
local viewedTabs: { [string]: boolean } = {}
local lastProgressAt = os.clock()
local lastDoneCount = 0
local nudgeToken = 0

local function findModule(folderName: string, name: string): any?
	local client = script.Parent.Parent :: Instance
	local folder: Instance? = if folderName == "Controllers"
		then script.Parent :: Instance
		else client:FindFirstChild(folderName)
	local module = if folder then folder:FindFirstChild(name) else nil
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok then
		warn(`[ObjectivesBook] {name} : {result}`)
		return nil
	end
	return result
end

local function questController(): any?
	if quests == nil then
		quests = findModule("Controllers", "QuestController")
	end
	return quests
end

-- ===== Données =====

local function doneSet(): { [string]: boolean }
	local done = EconomyRules.ParseCompletedList(player:GetAttribute(ATTR.ObjectivesDone))
	for id in StartGoalsRules.Parse(player:GetAttribute(StartGoalsRules.LoopAttribute)) do
		done[id] = true
	end
	return done
end

local function inLoop(): boolean
	return player:GetAttribute("HandsOn") == true
end

local function nudgeVisible(): boolean
	return ObjectivesBookRules.NudgeVisible(os.clock(), lastProgressAt)
end

local function chapterView(): ObjectivesBookUiRules.ChapterView
	local claimed = ObjectivesBookRules.ParseClaimed(player:GetAttribute(ATTR.ChaptersClaimed))
	if inLoop() and claimed[1] then
		return ObjectivesBookUiRules.Soon()
	end
	local view =
		ObjectivesBookUiRules.Chapter(claimed, doneSet(), { nudge = nudgeVisible(), unseen = unseenObjectives })
	if inLoop() then
		view.teaser = nil -- le chapitre 2 n'existe pas encore dans cette partie : rien n'est promis
	end
	return view
end

local function statValues(): ObjectivesBookUiRules.StatValues
	return {
		skiersWelcomed = player:GetAttribute(ATTR.SkiersWelcomed),
		incomePerMinute = player:GetAttribute(if inLoop() then LOOP_INCOME else ATTR.IncomePerMinute),
		multFactor = if inLoop() then nil else player:GetAttribute(ATTR.MultFactor),
		loop = inLoop(),
		arrivalsPerMinute = player:GetAttribute(ATTR.ArrivalsPerMinute),
	}
end

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

local function refreshChapter()
	if not active then
		return
	end
	local view = chapterView()
	-- « Nouveau ! » : l'objectif en cours a changé pendant la partie (après le chargement).
	local nowId = ObjectivesBookUiRules.NowId(view)
	if nowId ~= lastNowId then
		unseenObjectives = ObjectivesBookUiRules.Arrived(unseenObjectives, lastNowId, nowId, loaded)
		if nowId and unseenObjectives[nowId] then
			view = chapterView()
		end
		lastNowId = nowId
	end
	ObjectiveHudLine.SetText(ObjectivesBookUiRules.HudText(view))
	ObjectivesBookView.SetChapter(view)
end

local function scheduleNudge()
	nudgeToken += 1
	local mine = nudgeToken
	local wait = math.max(0, ObjectivesBook.NudgeAfterSeconds - (os.clock() - lastProgressAt)) + 0.1
	task.delay(wait, function()
		if mine == nudgeToken and active and ObjectivesBookView.IsOpen() then
			refreshChapter()
		end
	end)
end

local function onObjectivesDone()
	local count = 0
	for _ in doneSet() do
		count += 1
	end
	if count > lastDoneCount then
		lastProgressAt = os.clock() -- progrès : « Y aller » attend de nouveau
		scheduleNudge()
	end
	lastDoneCount = count
	refreshChapter()
end

local function refreshDaily()
	if not active then
		return
	end
	ObjectivesBookView.SetDaily(
		ObjectivesBookUiRules.Daily(Components.call(questController(), "GetViewModel"), inLoop())
	)
end

local function refreshStats()
	if not active then
		return
	end
	local skiers = player:GetAttribute(ATTR.SkiersWelcomed)
	if loaded then
		unseenStats = ObjectivesBookUiRules.StatsArrived(lastSkiers, skiers, unseenStats)
		lastSkiers = skiers
	end
	ObjectivesBookView.SetStats(ObjectivesBookUiRules.Stats(statValues(), unseenStats))
end

local function refreshStation()
	if not active then
		return
	end
	local level = player:GetAttribute(ATTR.Level)
	ObjectivesBookView.SetStation({
		level = if typeof(level) == "number" and level >= 1 then math.floor(level) else nil,
		xp = number(ATTR.Xp),
		xpNeeded = number(ATTR.XpNeeded),
		levelShown = player:GetAttribute(ATTR.LevelVisible) == true,
	})
end

local function refreshMoney()
	if active then
		ObjectivesBookView.SetMoney(Format.Money(number(ATTR.Cents)))
	end
end

local function refreshAll()
	refreshChapter()
	refreshDaily()
	refreshStats()
	refreshStation()
	refreshMoney()
end

-- Profil chargé : point de départ du « Nouveau ! » (rien de ce qui existe déjà n'est nouveau).
local function onDataState()
	if loaded or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return
	end
	loaded = true
	lastNowId = ObjectivesBookUiRules.NowId(chapterView())
	lastSkiers = player:GetAttribute(ATTR.SkiersWelcomed)
	lastDoneCount = 0
	for _ in doneSet() do
		lastDoneCount += 1
	end
	lastProgressAt = os.clock()
	refreshAll()
end

-- ===== Intentions =====

local function onClaimChapter(index: number)
	-- UN entier : le serveur revérifie tout (drapeau, chapitre en cours, objectifs réussis, pas déjà réclamé).
	Net.FireServer(Network.Names.ChapterCollect, index)
end

local function onClaimDaily(id: string)
	if Components.call(questController(), "Claim", id) ~= true then
		ObjectivesBookView.DailyDone(id) -- rien envoyé (pas finie ou déjà réclamée) : bouton rendu
		refreshDaily()
	end
end

-- « Y aller » : repère sur la plaque au sol visée ; sinon la Carte.
local function goTo(objectiveId: string)
	ObjectivesBookController.Close()
	task.delay(GO_DELAY, function()
		local padGuide = findModule("UI", "PadGuide")
		local list = Components.call(padGuide, "List")
		if typeof(list) == "table" then
			for _, padId in ObjectivesBookUiRules.GoPads(objectiveId) do
				for _, entry in list do
					if typeof(entry) == "table" and entry.id == padId then
						if Components.call(padGuide, "Pin", padId) == true then
							return
						end
					end
				end
			end
		end
		local refonte = findModule("UI", "Refonte")
		if refonte and typeof(refonte.ToggleMap) == "function" then
			Components.call(refonte, "ToggleMap")
		else
			Feedback.Play("Refuse")
		end
	end)
end

local function onResult(raw: unknown)
	if typeof(raw) ~= "table" or (raw :: any).action ~= "ChapterCollect" then
		return
	end
	local result = raw :: any
	local message, kind = ObjectivesBookUiRules.ClaimMessage(result)
	local wasOpen = ObjectivesBookView.IsOpen()
	ObjectivesBookView.ClaimDone(result.ok == true, message)
	if not wasOpen then
		-- Carnet fermé avant la réponse : message à l'écran (file UI/Notices).
		Notices.Toast(message, {
			key = "ChapterCollect",
			priority = Notices.Priority.Objective,
			maxWait = 30,
			kind = kind,
		})
	end
	refreshChapter()
end

local function onQuestCollected(result: any)
	if typeof(result) ~= "table" then
		return
	end
	ObjectivesBookView.DailyDone(if typeof(result.quest) == "string" and result.ok == true then result.quest else nil)
	refreshDaily()
end

-- ===== Ligne du HUD =====

local function hudCall(name: string): any
	return Components.call(findModule("UI", "RefonteHud"), name)
end

local function blocked(): boolean
	if ObjectivesBookView.IsOpen() then
		return true
	end
	local refonte = findModule("UI", "Refonte")
	if Components.call(refonte, "IsWindowOpen") == true then
		return true
	end
	if Components.call(menu, "IsOpen") == true then
		return true
	end
	local journal = findModule("UI", "StoryJournal")
	return Components.call(journal, "IsOpen") == true
end

local function hookHud()
	local tries = 0
	local function attempt()
		if not active then
			return
		end
		tries += 1
		local balance: any = hudCall("BalanceGui")
		local gui: ScreenGui? = if typeof(balance) == "Instance"
			then (balance :: Instance):FindFirstAncestorOfClass("ScreenGui") :: ScreenGui?
			else nil
		if gui then
			keep(gui:GetPropertyChangedSignal("Enabled"):Connect(ObjectiveHudLine.Refresh))
			ObjectiveHudLine.Refresh()
			return
		end
		if tries < HOOK_TRIES then
			task.delay(2, attempt)
		end
	end
	attempt()
	local refonte = findModule("UI", "Refonte")
	if refonte and refonte.WindowChanged then
		keep(refonte.WindowChanged:Connect(function()
			ObjectiveHudLine.Refresh()
		end))
	end
end

-- ===== Allumer / éteindre =====

local function watch(name: string, callback: () -> ())
	keep(player:GetAttributeChangedSignal(name):Connect(callback))
end

local function activate()
	if active then
		return
	end
	active = true
	if not viewReady then
		viewReady = true
		ObjectivesBookView.Init({
			input = input,
			getUiScalePreference = if menu then menu.GetUiScale else nil,
			uiScaleChanged = if menu then menu.UiScaleChanged else nil,
		})
	end
	ObjectiveHudLine.Mount({
		getUiScalePreference = if menu then menu.GetUiScale else nil,
		uiScaleChanged = if menu then menu.UiScaleChanged else nil,
		bandBottom = function(): number?
			local value = hudCall("TopBandBottom")
			return if typeof(value) == "number" then value else nil
		end,
		hudHidden = function(): boolean
			return hudCall("IsHidden") == true
		end,
		blocked = blocked,
		covers = function(minPoint: Vector2, maxPoint: Vector2): boolean
			return Components.call(findModule("UI", "RefonteHud"), "Covers", minPoint, maxPoint, 2) == true
		end,
	})
	watch(ATTR.ObjectivesDone, onObjectivesDone)
	watch(StartGoalsRules.LoopAttribute, onObjectivesDone)
	watch("HandsOn", refreshAll)
	watch(LOOP_INCOME, refreshStats)
	watch(ATTR.ChaptersClaimed, refreshChapter)
	watch(ATTR.DataState, onDataState)
	for _, name in { ATTR.SkiersWelcomed, ATTR.IncomePerMinute, ATTR.MultFactor, ATTR.ArrivalsPerMinute } do
		watch(name, refreshStats)
	end
	for _, name in { ATTR.Level, ATTR.Xp, ATTR.XpNeeded, ATTR.LevelVisible } do
		watch(name, refreshStation)
	end
	watch(ATTR.Cents, refreshMoney)
	local questCtrl = questController()
	if questCtrl then
		keep(questCtrl.Changed:Connect(refreshDaily))
		keep(questCtrl.Collected:Connect(onQuestCollected))
	end
	if cinematic then
		keep(cinematic.Started:Connect(ObjectivesBookController.Close))
		keep(cinematic.Ended:Connect(ObjectiveHudLine.Refresh))
	end
	resultConnection = Net.OnClientEvent(Network.Names.ActionResult, onResult)
	lastProgressAt = os.clock()
	hookHud()
	onDataState()
	refreshAll()
end

local function deactivate()
	if not active then
		return
	end
	ObjectivesBookController.Close()
	active = false
	nudgeToken += 1
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if resultConnection then
		resultConnection:Disconnect()
		resultConnection = nil
	end
	ObjectiveHudLine.Destroy()
end

local function syncFlag()
	if ObjectivesBookUiRules.Active(player:GetAttribute(FLAG_ATTR)) then
		activate()
	else
		deactivate()
	end
end

-- ===== API =====

function ObjectivesBookController.IsActive(): boolean
	return active
end

function ObjectivesBookController.IsOpen(): boolean
	return active and ObjectivesBookView.IsOpen()
end

local function onViewClosed()
	-- Vu une fois : les « Nouveau ! » des onglets regardés s'éteignent.
	if viewedTabs.Objectives then
		table.clear(unseenObjectives)
	end
	if viewedTabs.Station then
		table.clear(unseenStats)
	end
	table.clear(viewedTabs)
	refreshChapter()
	refreshStats()
	ObjectiveHudLine.Refresh()
	ObjectivesBookController.Closed:Fire()
end

function ObjectivesBookController.Open(tab: Tab?)
	if not active or ObjectivesBookView.IsOpen() or ObjectivesBookUiRules.Waiting(player) then
		return
	end
	local target: Tab = tab or "Objectives"
	refreshAll()
	table.clear(viewedTabs)
	viewedTabs[target] = true
	ObjectivesBookView.Show(target, {
		onClose = onViewClosed,
		onClaimChapter = onClaimChapter,
		onClaimDaily = onClaimDaily,
		onGo = goTo,
		onTab = function(current: Tab)
			viewedTabs[current] = true
		end,
	})
	scheduleNudge()
	ObjectiveHudLine.Refresh()
	ObjectivesBookController.Opened:Fire()
end

function ObjectivesBookController.Close()
	if ObjectivesBookView.IsOpen() then
		ObjectivesBookView.Hide()
		onViewClosed()
	end
end

-- Fermeture demandée par le raccourci Journal (croix gauche / J) : à la manette, la croix gauche qui vient de déplacer
-- la sélection dans le carnet ne le ferme pas (Rond ferme).
function ObjectivesBookController.RequestClose()
	if ObjectivesBookView.JustNavigated() then
		return
	end
	ObjectivesBookController.Close()
end

function ObjectivesBookController.Init() end

function ObjectivesBookController.Start()
	input = findModule("Controllers", "InputController")
	menu = findModule("Controllers", "MenuController")
	cinematic = findModule("Controllers", "CinematicController")
	player:GetAttributeChangedSignal(FLAG_ATTR):Connect(syncFlag)
	syncFlag()
end

return ObjectivesBookController
