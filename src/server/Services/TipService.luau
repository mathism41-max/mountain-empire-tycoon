--!strict
-- TipService : pourboire d'un visiteur de SA station touché par une boule de neige (COFFRES_V7 §8 ; soirs : SOIREES §4.3), payeur RÉSERVÉ "Tip". ÉTEINT tant que Config/Features.ItemsV7 = false. Propriétaire : lead-luau-developer.
--
-- - Entrée : TipService.OnVisitorHit(joueur, propriétaireDuVisiteur, cléDuVisiteur), appelée par le SERVEUR seul quand
--   il a décidé qu'une boule a touché un visiteur (Services/VisitorHitService : positions recalculées par le serveur,
--   sonde de SnowballService). Aucune Remote ici : le client n'envoie jamais
--   ni visiteur, ni montant.
-- - Règles : Utilities/TipRules (montant : 4 s de R_ref × soir, arrondi à 0,10 €, 0,10 € au moins ; 1 par visiteur
--   toutes les 5 min ; 6 par minute ; 12 par fenêtre de 60 min SAUVEGARDÉE dans collection.tip, `tp`).
-- - Jamais : visiteur d'une autre station, course, cinématique (état déclaré, SnowballService.IsInCinematic), plafond des primes atteint (StoryRules.BonusCap, 35 %). La
--   réplique du visiteur est toujours renvoyée (clé de texte PROVISOIRE, narrative-designer / ui-ux).
-- - Ordre sûr : calculer sur des copies -> créditer -> en cas de succès seulement, écrire la fenêtre et la session.
--
-- API :
--   TipService.OnVisitorHit(player, ownerUserId, visitorKey): (number, string)  -- (centimes payés, clé de réplique)
--   TipService.ReplyKeys                                                        -- clés provisoires des répliques

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EveningRules = require(Shared.Utilities.EveningRules)
local RenownRules = require(Shared.Utilities.RenownRules)
local StoryRules = require(Shared.Utilities.StoryRules)
local TipRules = require(Shared.Utilities.TipRules)

local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local EveningService = require(script.Parent.EveningService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local RaceService = require(script.Parent.RaceService)
local SnowballService = require(script.Parent.SnowballService)

local TipService = {}

-- Clés de texte PROVISOIRES (Strings de ui-ux, textes de narrative-designer) : réplique du visiteur touché.
TipService.ReplyKeys = table.freeze({
	Tip = "Tip.Reply.Tip", -- « Bien visé ! Tenez, pour la peine. » (pourboire versé)
	NoTip = "Tip.Reply.NoTip", -- « Hé ! Ça pique, cette neige ! » (pas de pourboire : plafond, autre station, délai)
	Evening = "Tip.Reply.Evening", -- « Quel soir magnifique… Tenez ! » (pourboire du soir)
})

local payTip: ((Player, number) -> boolean)? = nil
local sessions: { [Player]: TipRules.TipSession } = {}
local refusals: { [string]: number } = {}

local function count(reason: string)
	refusals[reason] = (refusals[reason] or 0) + 1
end

-- R_ref (centimes / min) du joueur : référence de la garde (courbe B : × facteur de recette) × facteur permanent (radio).
local function refPerMinute(player: Player): number
	local level = ProgressService.GetLevel(player) or 1
	local renownFactor = EconomyService.GetRenownFactor(player)
	local base = if renownFactor
		then EconomyRules.RenownReferenceCents(level, renownFactor)
		else Economy.Guards.EarnRate.PerLevelCents * level
	return base * CustomerSpend.Permanent(player)
end

function TipService.OnVisitorHit(player: Player, ownerUserId: number, visitorKey: string): (number, string)
	if not FeatureGate.IsOn("ItemsV7", player) then
		count("Disabled")
		return 0, TipService.ReplyKeys.NoTip
	end
	if ownerUserId ~= player.UserId then
		count("OtherStation")
		return 0, TipService.ReplyKeys.NoTip
	end
	if RaceService.IsRacing(player) then
		count("Racing")
		return 0, TipService.ReplyKeys.NoTip
	end
	-- QA CV7-03 (COFFRES_V7 §8 : « jamais pendant une course, une cinématique ») : état déclaré par le client, qui ne
	-- peut que restreindre (Services/SnowballService.IsInCinematic).
	if SnowballService.IsInCinematic(player) then
		count("Cinematic")
		return 0, TipService.ReplyKeys.NoTip
	end
	local profile = PlayerDataService.GetProfile(player)
	local data = if profile then profile.Data :: any else nil
	local collection = if data then data.collection else nil
	if typeof(collection) ~= "table" or payTip == nil then
		count("NotLoaded")
		return 0, TipService.ReplyKeys.NoTip
	end
	local now = os.time()
	local session = sessions[player] or TipRules.NewSession()
	local window = if typeof(collection.tip) == "table" then collection.tip else { start = 0, count = 0 }
	local nextWindow, nextSession, refusal = TipRules.Check(session, window, visitorKey, now)
	if nextWindow == nil or nextSession == nil then
		count(refusal or "Refused")
		return 0, TipService.ReplyKeys.NoTip
	end
	local evening = EveningService.KindFor(player)
	local cents = TipRules.Amount(refPerMinute(player), EveningRules.TipMult(evening))
	-- Cumuls en centimes (courbe B : euros + restes, RenownRules.EarnedCents), comme StoryService.
	local cap = StoryRules.BonusCap(
		RenownRules.EarnedCents(data, "customerEarned"),
		RenownRules.EarnedCents(data, "bonusEarned")
	)
	if cents > cap then
		count("BonusCap")
		return 0, TipService.ReplyKeys.NoTip
	end
	if not payTip(player, cents) then
		count("CreditRefused")
		return 0, TipService.ReplyKeys.NoTip
	end
	collection.tip = nextWindow
	sessions[player] = nextSession
	PlayerDataService.MarkDirty(player)
	return cents, if evening then TipService.ReplyKeys.Evening else TipService.ReplyKeys.Tip
end

function TipService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function TipService.Init()
	payTip = EconomyService.IssueTipPayer()
end

function TipService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
end

return TipService
