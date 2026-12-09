--!strict
-- PolicyRules : lecture PRUDENTE de la réponse de PolicyService:GetPolicyInfoForPlayerAsync pour les coffres payants (DEC-107 E), calcul PUR. Propriétaire : lead-luau-developer.
-- Règle (DEC-107 E, docs/reports/point-boutique-robux-lancement-2026-12-09.md §5 C) : un joueur est traité comme
-- RESTREINT (aucun coffre acheté en €) sauf si la réponse est arrivée, est une table, et porte
-- ArePaidRandomItemsRestricted == false EXACTEMENT. Appel en échec, réponse absente, champ manquant ou d'un autre
-- type : restreint. Les coffres GAGNÉS (cadeau du jour, quêtes, récompenses) ne passent jamais par ce module.
-- Dérogation Studio (MET_Debug « PolicyRestrict ») : `override` true / false prime sur la réponse ; nil = réponse.
-- Testé : tests/unit/Analytics.spec (section PolicyService).

export type PolicyState = {
	known: boolean, -- une réponse valide est arrivée
	restricted: boolean, -- coffres payants interdits (true tant que `known` est faux)
	override: boolean?, -- dérogation Studio (nil : aucune)
}

local PolicyRules = {}

-- Résultat d'un appel `pcall(GetPolicyInfoForPlayerAsync)` -> (réponse valide ?, restreint ?).
function PolicyRules.FromCall(ok: boolean, result: unknown): (boolean, boolean)
	if not ok or typeof(result) ~= "table" then
		return false, true
	end
	local flag = (result :: { [string]: unknown }).ArePaidRandomItemsRestricted
	if typeof(flag) ~= "boolean" then
		return false, true
	end
	return true, flag
end

function PolicyRules.NewState(): PolicyState
	return { known = false, restricted = true, override = nil }
end

-- Restreint pour les coffres payants ? (dérogation d'abord, puis réponse ; inconnu = restreint).
function PolicyRules.IsRestricted(state: PolicyState?): boolean
	if state == nil then
		return true
	end
	if state.override ~= nil then
		return state.override
	end
	return not state.known or state.restricted
end

-- Raison du refus d'un achat de coffre en € (nil : permis).
function PolicyRules.PaidChestRefusal(state: PolicyState?): "RegionRestricted"?
	return if PolicyRules.IsRestricted(state) then "RegionRestricted" else nil
end

return table.freeze(PolicyRules)
