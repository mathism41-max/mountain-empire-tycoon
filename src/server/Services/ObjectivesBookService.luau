--!strict
-- ObjectivesBookService : menu Objectifs en chapitres (maquettes validées par le créateur le 2026-12-17) : Remote
-- ChapterCollect, calcul de la récompense d'un chapitre (argent en minutes de recette en direct, coffre de la station) et
-- dérogation Studio « ObjectivesBook ». Derrière Features.ObjectivesBook (parties neuves). Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review) :
-- - Le client n'envoie que le NUMÉRO du chapitre (entier 1..ObjectivesBookRules.MaxChapters, nombre exact d'arguments,
--   débit bas : Types/Network). Tout le reste est décidé ici et dans ObjectiveService.ClaimChapter : drapeau, chapitre
--   en cours, objectifs réussis (sauvegarde), pas déjà réclamé, montant, coffres.
-- - Argent : payeur RÉSERVÉ d'ObjectiveService (raison "Objective"), montant = Config/ObjectivesBook.rewardMinutes ×
--   recette en direct (attributs IncomePerMinute × MultFactor posés par le serveur, ou la référence du hors ligne si
--   elle est plus grande, comme le prix des coffres), arrondi à 10 € et rogné par le plafond des primes (StoryRules.BonusCap, 35 %).
-- - Coffres : ChestService.GrantEarned (coffre de la station, EconomyShop.SingleChest.Kind), réserve vérifiée AVANT.
-- - Drapeau éteint : ChapterCollect répond "Unavailable" sans rien lire ni écrire.
--
-- API publique (serveur) :
--   ObjectivesBookService.Register(commands, resolvePlayer, noPlayer) / ObjectivesBookService.Help   -- MET_Debug

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EconomyShop = require(Shared.Config.EconomyShop)
local Guard = require(Shared.Utilities.Guard)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local ObjectivesBook = require(Shared.Config.ObjectivesBook)
local ObjectivesBookRules = require(Shared.Utilities.ObjectivesBookRules)
local RenownRules = require(Shared.Utilities.RenownRules)
local StartGoalsRules = require(Shared.Utilities.StartGoalsRules)
local StoryRules = require(Shared.Utilities.StoryRules)

local ChestService = require(script.Parent.ChestService)
local FeatureGate = require(script.Parent.FeatureGate)
local ObjectiveService = require(script.Parent.ObjectiveService)
local StartGoalsService = require(script.Parent.StartGoalsService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local ATTR = ClientContract.PlayerAttributes
local FEATURE: FeatureGate.Feature = "ObjectivesBook"

local ObjectivesBookService = {}

ObjectivesBookService.Help = table.freeze({
	"ObjectivesBook [true|false] [cible]  (Studio + store de test : menu Objectifs en chapitres, pour ce joueur et cette session)",
	"ObjectivesBookFinish [cible]  (Studio + store de test : réussit tous les objectifs du chapitre en cours, primes comprises, pour tester la réclamation)",
})

local function reply(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function validate(...: unknown): boolean
	return select("#", ...) == 1 and Guard.Integer((...), 1, ObjectivesBookRules.MaxChapters)
end

local hooks: ObjectiveService.ChapterHooks = {
	cents = function(player: Player, data: any, index: number): number
		local away = if typeof(data) == "table" and typeof(data.away) == "table" then data.away.refCents else nil
		-- Boucle du début : ce que Léa encaisse seule (attribut posé par Services/HandsOnService), sans multiplicateur.
		local customerEarned = RenownRules.EarnedCents(data, "customerEarned")
		local bonusEarned = RenownRules.EarnedCents(data, "bonusEarned")
		local spec = ObjectivesBookRules.Chapter(index)
		if spec ~= nil and StartGoalsService.InLoop(player) then
			return StartGoalsRules.ChapterCents(
				spec.rewardMinutes,
				ObjectivesBookRules.LiveIncome(player:GetAttribute("HandsOnIncomePerMinute"), nil),
				StoryRules.BonusCap(customerEarned, bonusEarned)
			)
		end
		local live = ObjectivesBookRules.LiveIncome(
			player:GetAttribute(ATTR.IncomePerMinute),
			player:GetAttribute(ATTR.MultFactor)
		)
		local cents = ObjectivesBookRules.ChapterCents(index, live, away, customerEarned, bonusEarned)
		return cents
	end,
	hasRoom = function(player: Player, count: number): boolean
		-- Coffres éteints pour ce joueur : rien à garder de place, le chapitre se réclame (argent seul).
		if not FeatureGate.IsOn("Chests", player) then
			return true
		end
		return ChestService.HasRoom(player, EconomyShop.SingleChest.Kind, count)
	end,
	grantChests = function(player: Player, count: number): number
		local added = ChestService.GrantEarned(player, EconomyShop.SingleChest.Kind, count, 0)
		return added
	end,
	extraDone = StartGoalsService.Done,
}

local function onChapterCollect(player: Player, indexArg: unknown)
	local index = indexArg :: number -- schéma vérifié par Net (validate)
	local ok, refusal, cents, chests = ObjectiveService.ClaimChapter(player, index, hooks)
	if not ok then
		reply(player, { action = "ChapterCollect", ok = false, error = refusal, chapter = index })
		return
	end
	reply(player, {
		action = "ChapterCollect",
		ok = true,
		chapter = index,
		cents = if cents > 0 then cents else nil,
		chest = if chests > 0 then EconomyShop.SingleChest.Kind else nil,
		chests = if chests > 0 then chests else nil,
	})
end

function ObjectivesBookService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.ObjectivesBook = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = true
		if on ~= nil then
			done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		end
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
			provisional = ObjectivesBook.Provisional,
			claimed = player:GetAttribute(ATTR.ChaptersClaimed),
		}
	end
	-- Vérif studio du 17/12 : la réclamation unique n'était pas testable en jeu sans finir le chapitre à la main. Passe
	-- par ObjectiveService.Complete (mêmes garanties, primes versées une fois) ; n'y touche pas au repère du chapitre.
	commands.ObjectivesBookFinish = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local completed = ObjectiveService.GetCompleted(player)
		if completed == nil then
			return { ok = false, error = "NotLoaded" }
		end
		local index = ObjectivesBookRules.Current(completed)
		local spec = ObjectivesBookRules.Chapter(index)
		if index == nil or spec == nil then
			return { ok = false, error = "Tous les chapitres sont réclamés" }
		end
		local results: { [string]: string } = {}
		for _, id in spec.objectives do
			local ok, refusal = ObjectiveService.Complete(player, id)
			results[id] = if ok then "OK" else tostring(refusal)
		end
		return { ok = true, chapter = index, objectives = results }
	end
end

function ObjectivesBookService.Init() end

function ObjectivesBookService.Start()
	Net.OnServerEvent(Network.Names.ChapterCollect, validate, onChapterCollect)
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == FEATURE and player.Parent == Players then
			ObjectiveService.Republish(player)
		end
	end)
end

return ObjectivesBookService
