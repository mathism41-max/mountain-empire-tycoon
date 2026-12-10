--!strict
-- QuestController : vue-modèle des quêtes du jour et de la semaine pour l'interface (lot G5), lue dans les attributs posés par le serveur (Services/QuestService), et intention de récupération (Remote QuestCollect). Ne décide rien. Propriétaire : lead-luau-developer.
--
-- ===== CONTRAT POUR L'INTERFACE (ui-ux) =====
-- L'écran (tableau de Léa pour le jour, carnet de Marcel pour la semaine) appartient à ui-ux ; ce module ne crée aucune
-- interface. Tant que le serveur n'a pas ouvert le tableau (drapeau Features.Quests éteint, chapitre 1 pas fini, moins de
-- Config/Quests.OpenAfterSeconds de station ouverte), `open` est faux et les listes sont vides.
--
--   local vm = QuestController.GetViewModel()
--   vm.open            : boolean                 -- tableau ouvert par le serveur
--   vm.daily           : { QuestRow }            -- 0 à 3 quêtes du jour (ordre Facile, Moyenne, Difficile)
--   vm.weekly          : { QuestRow }            -- 0 à 3 quêtes de la semaine
--   vm.resetsAt        : number?                 -- secondes UNIX SERVEUR du prochain tirage du jour (minuit UTC)
--   vm.weeklyResetsAt  : number?                 -- secondes UNIX SERVEUR du prochain tirage de la semaine (lundi 00:00 UTC)
--   vm.onChanged       : Signal<(ViewModel)>     -- après chaque changement (progression, tirage, récupération)
--   Compte à rebours : vm.resetsAt - workspace:GetServerTimeNow() (jamais l'horloge locale).
--
--   QuestRow = {
--     id: string,            -- "QJ01".."QH15" (Config/Quests)
--     slot: number,          -- 1..3 jour, 4..6 semaine (argument de Claim, transmis tel quel au serveur)
--     cadence: "Daily" | "Weekly",
--     difficulty: "Easy" | "Medium" | "Hard",
--     titleKey: string,      -- "Quests.<id>" : texte dans UI/Strings.Quests[id], « {n} » = goal (ui-ux, narrative)
--     progress: number,      -- progression comptée par le serveur (CENTIMES pour les quêtes d'argent QJ20, QH08, QH11)
--     goal: number,          -- objectif fixé au tirage (mêmes unités)
--     isMoney: boolean,      -- progress / goal en centimes (à afficher en euros, Utilities/Format)
--     done: boolean,         -- progress >= goal
--     claimed: boolean,      -- récompense déjà récupérée (à la main ou automatiquement au changement de période)
--     rewardText: string?,   -- toujours nil ici : le texte est composé par ui-ux à partir de `reward`
--     reward: {              -- ce que la quête donne (Config) ; le montant exact en euros est décidé à la récupération
--       minutes: number,     -- minutes de revenu (quêtes de la semaine ; 0 pour le jour, DEC-090), rognées par le
--                            -- plafond des primes côté serveur
--       xpShare: number,     -- part du niveau en cours (0,10 = 10 %)
--       shards: number,      -- éclats (coffres allumés)
--       chest: string?,      -- coffre ajouté à la réserve (coffres allumés) : "Pine" | "Alpine" | "Summit" | "Glow"
--       boost: string?,      -- repli quand les coffres sont éteints : "Party" | "Speed"
--       boostCount: number,
--     },
--   }
--
--   QuestController.Claim(id: string): boolean
--     Récupération À LA MAIN (elle existe : Remote QuestCollect). Envoie seulement l'indice de la quête ; faux (rien
--     n'est envoyé) si la quête est inconnue, pas finie ou déjà récupérée. Le résultat arrive par :
--   QuestController.Collected : Signal<(ActionResult)>  -- réponse du serveur (ok, quest, cents?, xp, chest?, chests?,
--                                                       -- shards?, boost?, boosts? ; refus : error "Cap" | "NotReady"…)
--   QuestController.Finished  : Signal<(id: string, slot: number)>  -- une quête vient d'être finie (son, bulle)
--   QuestController.AutoCollected : Signal<(count: number, cents: number, chests: number, chestsLost: number)>
--     -- carte « Quêtes récupérées pour toi » : les quêtes finies et oubliées ont été versées au changement de période ;
--     -- chestsLost (QA m-B, 0 le plus souvent) : coffres NON donnés car la réserve du genre était pleine
--   QuestController.ChestsRefused : Signal<(Types/Quest.ChestsRefused)>  -- QA m-B : coffres de quête non reçus,
--     -- réserve pleine. { reason = "Full", quest, chest, count = 1 } : récupération à la main refusée, rien donné,
--     -- quête toujours récupérable ; { reason = "Lost", count } : récupération automatique, coffres perdus. Message
--     -- (« Ouvre tes coffres », nombre perdu) : ui-ux, UI/Strings. Émis EN PLUS de Collected / AutoCollected.
-- Règle DEC-103 / « réduire les mouvements » : les effets (bulle, pièces, confettis) sont à la charge de ui-ux.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Features = require(Config:WaitForChild("Features"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Quest = require(Types:WaitForChild("Quest"))
local QuestRules = require(Utilities:WaitForChild("QuestRules"))
local Signal = require(Utilities:WaitForChild("Signal"))

local PATTR = ClientContract.PlayerAttributes

export type QuestReward = {
	minutes: number,
	xpShare: number,
	shards: number,
	chest: string?,
	boost: string?,
	boostCount: number,
}

export type QuestRow = {
	id: string,
	slot: number,
	cadence: string,
	difficulty: string,
	titleKey: string,
	progress: number,
	goal: number,
	isMoney: boolean,
	done: boolean,
	claimed: boolean,
	rewardText: string?,
	reward: QuestReward,
}

export type ViewModel = {
	open: boolean,
	daily: { QuestRow },
	weekly: { QuestRow },
	resetsAt: number?,
	weeklyResetsAt: number?,
	onChanged: Signal.Signal<ViewModel>,
}

local QuestController = {}

QuestController.Changed = Signal.new() :: Signal.Signal<ViewModel>
-- any : ActionResult reçu du réseau, transmis tel quel à l'interface (champs optionnels lus par ui-ux).
QuestController.Collected = Signal.new() :: Signal.Signal<any>
QuestController.Finished = Signal.new() :: Signal.Signal<string, number>
QuestController.AutoCollected = Signal.new() :: Signal.Signal<number, number, number, number>
QuestController.ChestsRefused = Signal.new() :: Signal.Signal<Quest.ChestsRefused>

local player = Players.LocalPlayer
local current: ViewModel = {
	open = false,
	daily = {},
	weekly = {},
	resetsAt = nil,
	weeklyResetsAt = nil,
	onChanged = QuestController.Changed,
}

local function rowOf(
	entry: { id: string, target: number, progress: number, collected: boolean },
	slot: number
): QuestRow?
	local def = QuestRules.Def(entry.id)
	if def == nil then
		return nil
	end
	local reward = QuestRules.RewardFor(def.cadence, def.difficulty, Features.Chests == true)
	return {
		id = entry.id,
		slot = slot,
		cadence = def.cadence,
		difficulty = def.difficulty,
		titleKey = `Quests.{entry.id}`,
		progress = entry.progress,
		goal = entry.target,
		isMoney = def.event == "CustomerCents",
		done = entry.target >= 1 and entry.progress >= entry.target,
		claimed = entry.collected,
		rewardText = nil,
		reward = {
			minutes = reward.refMinutes,
			xpShare = reward.xpShare,
			shards = reward.shards,
			chest = reward.chest,
			boost = reward.boost,
			boostCount = reward.boostCount,
		},
	}
end

local function rebuild()
	local text = player:GetAttribute(PATTR.Quests)
	local daily: { QuestRow } = {}
	local weekly: { QuestRow } = {}
	for _, entry in QuestRules.ParseAttribute(text) do
		local def = QuestRules.Def(entry.id)
		if def then
			local list = if def.cadence == "Daily" then daily else weekly
			local row = rowOf(entry, QuestRules.SlotFor(def.cadence, #list + 1))
			if row then
				table.insert(list, row)
			end
		end
	end
	local resetsAt = player:GetAttribute(PATTR.QuestsResetAt)
	local weeklyResetsAt = player:GetAttribute(PATTR.QuestsWeekResetAt)
	current = {
		open = typeof(text) == "string",
		daily = daily,
		weekly = weekly,
		resetsAt = if typeof(resetsAt) == "number" then resetsAt else nil,
		weeklyResetsAt = if typeof(weeklyResetsAt) == "number" then weeklyResetsAt else nil,
		onChanged = QuestController.Changed,
	}
	QuestController.Changed:Fire(current)
end

function QuestController.GetViewModel(): ViewModel
	return current
end

function QuestController.Claim(id: string): boolean
	for _, list in { current.daily, current.weekly } do
		for _, row in list do
			if row.id == id then
				if not row.done or row.claimed then
					return false
				end
				Net.FireServer(Network.Names.QuestCollect, row.slot)
				return true
			end
		end
	end
	return false
end

function QuestController.Init() end

function QuestController.Start()
	for _, name in { PATTR.Quests, PATTR.QuestsResetAt, PATTR.QuestsWeekResetAt } do
		player:GetAttributeChangedSignal(name):Connect(rebuild)
	end
	-- Les `:: any` ci-dessous : tables venues du réseau, champs vérifiés un à un (typeof) avant usage.
	Net.OnClientEvent(Network.Names.ActionResult, function(result: unknown)
		if typeof(result) == "table" and (result :: any).action == "QuestCollect" then
			QuestController.Collected:Fire(result)
			local refused = QuestRules.ChestsRefusedFrom(result)
			if refused then
				QuestController.ChestsRefused:Fire(refused)
			end
		end
	end)
	Net.OnClientEvent(Network.Names.ProgressEvent, function(event: unknown)
		local e = if typeof(event) == "table" then event :: any else nil
		if e and e.kind == "QuestDone" and typeof(e.quest) == "string" and typeof(e.count) == "number" then
			QuestController.Finished:Fire(e.quest, e.count)
		end
	end)
	Net.OnClientEvent(Network.Names.Notice, function(notice: unknown)
		local n = if typeof(notice) == "table" then notice :: any else nil
		if n and n.kind == "QuestsCollected" then
			QuestController.AutoCollected:Fire(
				if typeof(n.count) == "number" then n.count else 0,
				if typeof(n.cents) == "number" then n.cents else 0,
				if typeof(n.chests) == "number" then n.chests else 0,
				if typeof(n.chestsLost) == "number" then n.chestsLost else 0
			)
			local refused = QuestRules.ChestsRefusedFrom(n)
			if refused then
				QuestController.ChestsRefused:Fire(refused)
			end
		end
	end)
	rebuild()
end

return QuestController
