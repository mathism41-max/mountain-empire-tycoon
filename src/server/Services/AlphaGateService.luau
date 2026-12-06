--!strict
-- AlphaGateService : branche les Remotes client -> serveur de l'alpha qui n'ont pas encore leur service, et les refuse proprement ("Unavailable"). Propriétaire : lead-luau-developer.
--
-- Garanties (spec phase 4 §9 R3 ; docs/TechnicalArchitecture.md §4 et §8 quindecies) :
-- - Chaque intention passe par la chaîne normale de Net : débit (seau par joueur et par Remote, Types/Network), puis
--   validation du schéma (Utilities/AlphaRequests, nombre exact d'arguments, Guard), rejet silencieux compté.
-- - Une intention valide reçoit ActionResult { action, ok = false, error = "Unavailable" } : rien n'est lu ni écrit
--   dans le profil, aucun argent ne bouge, aucune Instance n'est créée.
-- - Quand un lot branche sa fonctionnalité, il RETIRE le nom de GATED ci-dessous et enregistre son propre gestionnaire
--   (Net n'en garde qu'un par Remote : un second gestionnaire est signalé par un warn).
--
-- API publique (serveur) :
--   AlphaGateService.GetRefusals(): { [string]: number }   -- intentions refusées "Unavailable", par Remote (diagnostic)
--   AlphaGateService.IsGated(name): boolean

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

-- Remotes de l'alpha encore sans service. Chaque lot retire ici ce qu'il branche.
local GATED: { [string]: boolean } = {}
for _, name in AlphaRequests.Names do
	GATED[name] = true
end

local AlphaGateService = {}

local refusals: { [string]: number } = {}

function AlphaGateService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function AlphaGateService.IsGated(name: string): boolean
	return GATED[name] == true
end

function AlphaGateService.Init() end

function AlphaGateService.Start()
	for _, name in AlphaRequests.Names do
		if GATED[name] and Network.Remotes[name] ~= nil then
			Net.OnServerEvent(name, AlphaRequests.Validators[name], function(player: Player)
				refusals[name] = (refusals[name] or 0) + 1
				Net.FireClient(Network.Names.ActionResult, player, AlphaRequests.GatedReply(name))
			end)
		elseif Network.Remotes[name] == nil then
			warn(`[AlphaGate] {name} absente du catalogue Types/Network`)
		end
	end
end

return AlphaGateService
