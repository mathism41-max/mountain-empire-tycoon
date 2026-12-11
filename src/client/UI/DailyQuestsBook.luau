--!strict
-- DailyQuestsBook : branche la page « Du jour » (UI/DailyQuestsView) sur Controllers/QuestController (contrat GetViewModel, Claim, Changed, Collected, Finished, AutoCollected) et l'ouvre depuis l'intercalaire « Du jour » du journal (UI/StoryJournal). Propriétaire : ui-ux.
-- Carte des 6 heures (2026-12-11, Features.Quests allumé ; astuce de chargement T12) : avant ce module, la page n'était
-- branchée que dans UI/LaunchUiDemo, le joueur ne voyait jamais ses quêtes. Règles pures : UI/DailyQuestsRules
-- (FromViewModel, RewardText, JournalTab, BackTab ; tests/unit/QuestBook.spec).
--
-- Règles :
-- - Affichage et intentions seulement : la réclamation passe par QuestController.Claim (Remote QuestCollect) ; le
--   serveur décide (« Réclamer » n'existe que si `done`). Refus : UI/Refonte affiche le message ; ici, le bouton
--   redevient actif (DailyQuestsView.ClearPending).
-- - Quêtes du JOUR seulement (la semaine : carnet de Marcel, écran à venir).
-- - L'intercalaire existe dès que Features.Quests est allumé, même avant l'ouverture du tableau par le serveur (chapitre
--   1 fini et station ouverte un moment) : la page dit alors quand les quêtes arrivent (DEC-018 : jamais muet).
-- - Pastille du médaillon « Quêtes » du HUD = nombre de quêtes à réclamer (RefonteHud.SetDot("Journal", n)).
-- - Quête finie (QuestController.Finished) : message « Quête réussie : … · Réclame-la dans Quêtes, onglet Du jour » ;
--   récupération automatique au changement de jour (AutoCollected) : « N quêtes finies récupérées pour toi ».
--
-- API (UI/StoryJournal) :
--   DailyQuestsBook.Init(deps)               -- { input?, getUiScalePreference?, uiScaleChanged? } ; une seule fois
--   DailyQuestsBook.Enabled(): boolean       -- intercalaire « Du jour » à montrer
--   DailyQuestsBook.ReadyCount(): number     -- quêtes du jour faites et pas encore réclamées
--   DailyQuestsBook.Open(onBack, onClose): boolean
--       onBack(direction?) : le joueur revient au journal (L1 = -1, R1 / « Histoire » = +1) ;
--       onClose() : le joueur ferme la page (Rond, Retour arrière, Fermer)
--   DailyQuestsBook.Hide()                   -- fermeture par le code (n'appelle ni onBack ni onClose)
--   DailyQuestsBook.IsOpen(): boolean
--   DailyQuestsBook.Changed : Signal<()>     -- quêtes changées (intercalaire et compte du journal)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Features = require(Shared:WaitForChild("Config"):WaitForChild("Features"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local Components = require(script.Parent:WaitForChild("Components"))
local DailyQuestsRules = require(script.Parent:WaitForChild("DailyQuestsRules"))
local DailyQuestsView = require(script.Parent:WaitForChild("DailyQuestsView"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local QB = Strings.QuestBook

export type Deps = { input: any?, getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local DailyQuestsBook = {}
DailyQuestsBook.Changed = Signal.new() :: Signal.Signal<()>

local started = false
local quests: any = nil -- Controllers/QuestController (retrouvé tard : aucun require croisé)
local onBack: ((number?) -> ())? = nil
local onClose: (() -> ())? = nil
local hud: any = nil -- UI/RefonteHud (pastille du médaillon « Quêtes »), retrouvé tard

local function findModule(folderName: string, name: string): any?
	local client = script.Parent.Parent
	local folder = if folderName == "UI" then script.Parent elseif client then client:FindFirstChild(folderName) else nil
	local module = if folder then folder:FindFirstChild(name) else nil
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok then
		warn(`[DailyQuestsBook] {name} : {result}`)
		return nil
	end
	return result
end

local function controller(): any?
	if quests == nil then
		quests = findModule("Controllers", "QuestController")
	end
	return quests
end

local function viewModel(): any
	return Components.call(controller(), "GetViewModel")
end

local function model(): DailyQuestsRules.BookModel
	return DailyQuestsRules.FromViewModel(viewModel(), QB.Rewards :: any, Strings.Chest.Kinds :: any, QB.Locked)
end

function DailyQuestsBook.Enabled(): boolean
	return Features.Quests == true
end

function DailyQuestsBook.ReadyCount(): number
	if not DailyQuestsBook.Enabled() then
		return 0
	end
	return DailyQuestsRules.ReadyCount(model().daily)
end

local function refreshDot()
	if hud == nil then
		hud = findModule("UI", "RefonteHud")
	end
	Components.call(hud, "SetDot", "Journal", DailyQuestsBook.ReadyCount())
end

local function onChanged()
	if DailyQuestsView.IsOpen() then
		DailyQuestsView.Update(model() :: any)
	end
	refreshDot()
	DailyQuestsBook.Changed:Fire()
end

-- Titre d'une quête du jour par son id (message « Quête réussie »).
local function titleOf(id: string): string?
	local vm = viewModel()
	if typeof(vm) ~= "table" or typeof(vm.daily) ~= "table" then
		return nil
	end
	for _, row in vm.daily do
		if typeof(row) == "table" and row.id == id then
			local goal = if typeof(row.goal) == "number" then row.goal else 0
			local amount = if row.isMoney == true then Format.Money(goal) else DailyQuestsRules.Group(goal)
			return Strings.QuestTitle(DailyQuestsRules.TitleKey(row.titleKey, id), amount)
		end
	end
	return nil -- quête de la semaine : pas de message ici (son écran est à venir)
end

local function onFinished(id: unknown)
	if typeof(id) ~= "string" then
		return
	end
	local title = titleOf(id)
	if title == nil then
		return
	end
	Notices.Toast(Strings.Fill(QB.Done, { quest = title }), {
		key = `QuestDone:{id}`,
		priority = Notices.Priority.Objective,
		maxWait = 60,
		kind = "Success",
		title = QB.DoneTitle,
		icon = "Journal",
	})
end

local function onAutoCollected(count: unknown)
	if typeof(count) ~= "number" or count ~= count or count < 1 then
		return
	end
	local n = math.floor(count)
	local text = if n == 1 then QB.AutoOne else Strings.Fill(QB.AutoMany, { n = n })
	Notices.Toast(text, { key = "QuestsAuto", priority = Notices.Priority.Progress, maxWait = 60, kind = "Success" })
end

local function onCollected(result: any)
	if typeof(result) == "table" and result.ok == false then
		DailyQuestsView.ClearPending(nil) -- le message du refus vient d'UI/Refonte
	end
end

function DailyQuestsBook.Init(dependencies: Deps?)
	if started then
		return
	end
	started = true
	local d = dependencies or {}
	DailyQuestsView.Init({
		input = d.input,
		getUiScalePreference = d.getUiScalePreference,
		uiScaleChanged = d.uiScaleChanged,
	})
	local ctrl = controller()
	if ctrl == nil then
		warn("[DailyQuestsBook] QuestController introuvable : page « Du jour » vide")
		return
	end
	Components.connect(ctrl, "Changed", onChanged)
	Components.connect(ctrl, "Collected", onCollected)
	Components.connect(ctrl, "Finished", onFinished)
	Components.connect(ctrl, "AutoCollected", onAutoCollected)
	-- Le HUD est monté après le journal (UI/Refonte) : la pastille est reposée un peu plus tard.
	task.delay(5, refreshDot)
	refreshDot()
end

function DailyQuestsBook.Open(back: (number?) -> (), close: () -> ()): boolean
	if not DailyQuestsBook.Enabled() then
		return false
	end
	onBack = back
	onClose = close
	DailyQuestsView.Show(model() :: any, {
		onClaim = function(id: string)
			if Components.call(controller(), "Claim", id) ~= true then
				-- Rien envoyé (quête pas finie ou déjà réclamée d'après le contrôleur) : bouton rendu, page relue.
				DailyQuestsView.ClearPending(id)
				DailyQuestsView.Update(model() :: any)
			end
		end,
		onClose = function()
			local callback = onClose
			onBack, onClose = nil, nil
			if callback then
				callback()
			end
		end,
		onOpenStory = function(direction: number?)
			local callback = onBack
			onBack, onClose = nil, nil
			if callback then
				callback(direction)
			end
		end,
	})
	return DailyQuestsView.IsOpen()
end

function DailyQuestsBook.Hide()
	onBack, onClose = nil, nil
	DailyQuestsView.Hide()
end

function DailyQuestsBook.IsOpen(): boolean
	return DailyQuestsView.IsOpen()
end

return DailyQuestsBook
