--!strict
-- AlphaGateService : branche les Remotes client -> serveur de l'alpha et de la refonte (DEC-040 à DEC-046) qui n'ont pas encore leur service, et les refuse proprement ("Unavailable"). Propriétaire : lead-luau-developer.
--
-- Garanties (spec phase 4 §9 R3 ; docs/TechnicalArchitecture.md §4 et §8 quindecies) :
-- - Chaque intention passe par la chaîne normale de Net : débit (seau par joueur et par Remote, Types/Network), puis
--   validation du schéma (Utilities/AlphaRequests ou Utilities/RefonteRequests, nombre exact d'arguments, Guard),
--   rejet silencieux compté.
-- - Une intention valide reçoit ActionResult { action, ok = false, error = "Unavailable" } : rien n'est lu ni écrit
--   dans le profil, aucun argent ne bouge, aucune Instance n'est créée.
-- - Lot G1 (DEC-089) : les 5 intentions des coffres achetés, de la boutique, de l'album, des quêtes et des courses
--   (Utilities/LiveRequests) sont refusées ici aussi, tant que les lots G3 à G7 ne les ont pas branchées.
-- - Quand un lot branche sa fonctionnalité, il RETIRE le nom de GATED ci-dessous et enregistre son propre gestionnaire
--   (Net n'en garde qu'un par Remote : un second gestionnaire est signalé par un warn).
--
-- API publique (serveur) :
--   AlphaGateService.GetRefusals(): { [string]: number }   -- intentions refusées "Unavailable", par Remote (diagnostic)
--   AlphaGateService.IsGated(name): boolean

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local LiveRequests = require(Shared.Utilities.LiveRequests)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)

local RegionPolicyService = require(script.Parent.RegionPolicyService)

-- Remotes encore sans service : schéma de chacune. Chaque lot (alpha) ou l'étape B2 (refonte) retire ici ce qu'il
-- branche.
local VALIDATORS: { [string]: (...unknown) -> boolean } = {}
for _, name in AlphaRequests.Names do
	VALIDATORS[name] = AlphaRequests.Validators[name]
end
-- Lot G1 : ChestBuy, ChestOpenKind, ShopBuy, AlbumCollect, QuestCollect, RaceCancel (aucun service avant G3 à G7).
for _, name in LiveRequests.Names do
	VALIDATORS[name] = LiveRequests.Validators[name]
end
-- Refonte (étape B2) : les 10 intentions sont branchées (PadService, UpgradeService, CrewService, CounterService,
-- ProgressService, BoostService, DailyGiftService) : plus aucune n'est refusée ici. Garde : une Remote de la refonte
-- sans service serait signalée par Net (aucun gestionnaire), pas refusée en silence.
local REFONTE_WIRED = #RefonteRequests.Names
-- Branchées ailleurs (le service propriétaire enregistre son gestionnaire) : SpawnChoose -> SummitService (grand
-- chalet, DEC-059 : "Base" et "Summit" ; "Chalet" refusé "Unavailable" tant que la cabane n'est pas branchée).
-- DecorStore, DecorRestore -> TreehouseService (coffre de la cabane, lot V1-3 bis) ; SoloPlay, PublicJoin -> SoloService (V1-5).
-- ChestOpenKind -> ChestService (collection v6 ; "Unavailable" tant que Features.Chests est éteint pour le joueur).
-- QuestCollect -> QuestService (lot G5 ; "Unavailable" sans lire ni écrire le profil tant que les quêtes sont éteintes).
local WIRED_ELSEWHERE: { [string]: boolean } = table.freeze({
	SpawnChoose = true,
	DecorStore = true,
	DecorRestore = true,
	SoloPlay = true,
	PublicJoin = true,
	ChestOpenKind = true,
	QuestCollect = true,
})
local GATED: { [string]: boolean } = {}
for name in VALIDATORS do
	if not WIRED_ELSEWHERE[name] then
		GATED[name] = true
	end
end

local AlphaGateService = {}

AlphaGateService.RefonteWired = REFONTE_WIRED

local refusals: { [string]: number } = {}

function AlphaGateService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function AlphaGateService.IsGated(name: string): boolean
	return GATED[name] == true
end

function AlphaGateService.Init() end

function AlphaGateService.Start()
	for name, validator in VALIDATORS do
		if GATED[name] and Network.Remotes[name] ~= nil then
			Net.OnServerEvent(name, validator, function(player: Player)
				refusals[name] = (refusals[name] or 0) + 1
				local reply = AlphaRequests.GatedReply(name)
				-- DEC-107 E : un achat de coffre en € est refusé "RegionRestricted" (PolicyService) AVANT toute autre
				-- raison. Le service qui branchera ChestBuy (ChestService, G3) DOIT garder ce contrôle avant le débit.
				if name == Network.Names.ChestBuy then
					local allowed, refusal = RegionPolicyService.CheckPaidChest(player)
					if not allowed then
						reply.error = refusal :: any
					end
				end
				Net.FireClient(Network.Names.ActionResult, player, reply)
			end)
		elseif not GATED[name] then
			continue
		elseif Network.Remotes[name] == nil then
			warn(`[AlphaGate] {name} absente du catalogue Types/Network`)
		end
	end
end

return AlphaGateService
