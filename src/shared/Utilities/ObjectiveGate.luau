--!strict
-- ObjectiveGate : objectifs « en attente » parce que l'achat qu'ils demandent est encore caché. Propriétaire : lead-luau-developer.
--
-- Règle (test du soir du 14/12, bug bloquant n° 1) : une quête ne demande JAMAIS un achat caché. Avec les achats
-- multiplicatifs (Features.MultiplicativeBuys, DEC-179), un achat d'un palier pas encore ouvert est refusé par le serveur
-- et caché par le client ; l'objectif qui le demande est alors mis en attente :
-- - il n'est pas l'objectif affiché (EconomyRules.CurrentObjective le saute) ;
-- - il ne bloque pas une mission qui a d'autres étapes (StoryRules.ConditionsMet) ; une mission faite seulement
--   d'objectifs en attente attend.
-- Il revient tout seul dès que son palier s'ouvre (ObjectiveService republie sur EconomyService.MultTierChanged) et
-- sa prime reste gagnable une fois. Drapeau éteint : MultRules.Sellable rend vrai, rien n'est en attente.
--
-- API (pure, serveur et tests) :
--   ObjectiveGate.KeyFor(objectiveId): string?            -- clé d'achat demandée, nil si l'objectif ne s'achète pas ainsi
--   ObjectiveGate.Deferred(data): { [string]: boolean }   -- objectifs en attente pour ce profil

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MultRules = require(Shared.Utilities.MultRules)

-- Objectif -> achat qui le valide (LiftService : niveau 2 du téléski ; V1Service : dernière étape de l'école, du bar
-- d'altitude et de l'hôtel). Clés de Config/EconomyMult.
local GATES: { [string]: string } = table.freeze({
	UpgradeLift = "LVL:TBar#2",
	OpenSkiSchool = "V1:School3",
	OpenAltBar = "V1:AltBar2",
	OpenHotel = "V1:Hotel3",
})

local ObjectiveGate = {}

function ObjectiveGate.KeyFor(objectiveId: string): string?
	return GATES[objectiveId]
end

function ObjectiveGate.Deferred(data: any): { [string]: boolean }
	local deferred: { [string]: boolean } = {}
	if data == nil then
		return deferred
	end
	for id, key in GATES do
		if not MultRules.Sellable(data, key) then
			deferred[id] = true
		end
	end
	return deferred
end

return table.freeze(ObjectiveGate)
