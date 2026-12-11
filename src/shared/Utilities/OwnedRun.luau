--!strict
-- OwnedRun : appelle une tâche « en cours » sous pcall et libère TOUJOURS son marqueur (SEC-07, audit anti-triche du 2026-12-11). Propriétaire : lead-luau-developer.
--
-- `owners[key]` marque une tâche en cours (ex. HeritageCinematic : réparation d'un joueur). La tâche reçoit un jeton
-- NEUF et pose `owners[key] = jeton` quand elle commence vraiment (après ses refus). Après la tâche (finie, refusée ou
-- en erreur), le marqueur est remis à nil s'il porte encore CE jeton : jamais celui d'une autre tâche (refus « Busy »).
-- La tâche peut céder (pcall de Luau accepte les yields). Testé par tests/unit/AntiCheat.spec.

local OwnedRun = {}

export type Token = { owner: "OwnedRun" }

-- Renvoie (sans erreur, résultat, raison, message d'erreur). En cas d'erreur : (false, false, nil, message).
function OwnedRun.Call(
	owners: { [any]: any },
	key: any,
	task: (token: Token) -> (boolean, string?)
): (boolean, boolean, string?, string?)
	local token: Token = { owner = "OwnedRun" }
	local ok, result, reason = pcall(task, token)
	if owners[key] == token then
		owners[key] = nil
	end
	if not ok then
		return false, false, nil, tostring(result)
	end
	return true, result == true, if typeof(reason) == "string" then reason else nil, nil
end

return table.freeze(OwnedRun)
