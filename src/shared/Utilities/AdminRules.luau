--!strict
-- AdminRules : règles PURES du mini menu admin du créateur (schéma de la Remote AdminCommand, commandes de test permises selon le store). Propriétaire : lead-luau-developer.
-- Appliqué par Services/AdminService (qui vérifie aussi l'UserId du créateur côté serveur). Testé par
-- tests/unit/LaunchMinors.spec.
--
-- m5 (audit QA du 2026-12-10) : "Party" (Fête sans plafond) et "Mission" (valide la mission ouverte) faussent les
-- chiffres d'analyse et les classements : permises SEULEMENT avec le store "Dev" (Studio, places de test) ou
-- "Memory" (Studio sans accès aux API). Store "Production" ou "None" : refusées. "Speed" et "Night" : partout.

local AdminRules = {}

export type Command = "Speed" | "Night" | "Party" | "Mission"

local COMMANDS: { [string]: boolean } = { Speed = true, Night = true, Party = true, Mission = true }
local TEST_ONLY: { [string]: boolean } = { Party = true, Mission = true }

-- Schéma exact de la Remote AdminCommand : UN argument, nom de commande connu.
function AdminRules.IsValidCommand(...: unknown): boolean
	local command = ...
	return select("#", ...) == 1 and typeof(command) == "string" and COMMANDS[command] == true
end

-- Commande réservée aux tests (Studio et places de test) ?
function AdminRules.IsTestOnly(command: unknown): boolean
	return typeof(command) == "string" and TEST_ONLY[command] == true
end

-- Les commandes de test sont-elles permises avec ce genre de store (PlayerDataService.GetStoreKind) ?
function AdminRules.TestCommandsAllowed(storeKind: unknown): boolean
	return storeKind == "Dev" or storeKind == "Memory"
end

-- La commande est-elle permise avec ce store ? (l'identité de l'admin est vérifiée à part, par le service)
function AdminRules.Allowed(command: unknown, storeKind: unknown): boolean
	if typeof(command) ~= "string" or COMMANDS[command] ~= true then
		return false
	end
	return not AdminRules.IsTestOnly(command) or AdminRules.TestCommandsAllowed(storeKind)
end

return table.freeze(AdminRules)
