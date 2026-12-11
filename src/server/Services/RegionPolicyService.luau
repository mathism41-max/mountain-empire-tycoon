--!strict
-- RegionPolicyService : PolicyService (ArePaidRandomItemsRestricted) lu à l'arrivée de chaque joueur pour les coffres PAYANTS en € (DEC-107 E) ; attribut d'affichage, refus serveur "RegionRestricted", dérogation Studio. Propriétaire : lead-luau-developer.
--
-- Garanties (DEC-107 E ; docs/reports/point-boutique-robux-lancement-2026-12-09.md §5 C ; skill roblox-security-review) :
-- - `PolicyService:GetPolicyInfoForPlayerAsync` appelé CÔTÉ SERVEUR, dans un pcall, à l'arrivée ;
--   essais à 0, 5 et 20 s, puis toutes les 60 s tant que la réponse est inconnue (relecture QA S3-19,
--   PolicyRules.RetryDelay). Tant qu'aucune réponse valide n'est arrivée, le joueur
--   est RESTREINT (Utilities/PolicyRules : seul ArePaidRandomItemsRestricted == false ouvre l'achat).
-- - Restreint : TOUT achat de coffre en € est refusé par le serveur (raison "RegionRestricted") : la Remote ChestBuy
--   (AlphaGateService aujourd'hui, ChestService quand l'achat sera branché) DOIT appeler CheckPaidChest AVANT tout
--   débit. Les coffres GAGNÉS (cadeau du jour, quêtes, récompenses, ChestOpenKind) ne sont jamais bloqués ici.
-- - Attribut Player PaidRandomRestricted (ClientContract) : affichage seulement (bouton grisé) ; le client ne décide rien.
-- - Dérogation Studio (MET_Debug « PolicyRestrict ») : Studio ET store de test seulement (FeatureGate.OverridesAllowed),
--   pour un joueur et pour la session ; jamais sauvegardée. Hors Studio : refusée.
-- - Aucune donnée personnelle conservée ni journalisée (ni pays ni âge) : seul le booléen est gardé en mémoire.
--
-- API publique (serveur) :
--   RegionPolicyService.IsPaidRandomRestricted(player): boolean     -- true si inconnu, en échec ou restreint
--   RegionPolicyService.CheckPaidChest(player): (boolean, string?)  -- (permis ?, "RegionRestricted")
--   RegionPolicyService.SetOverride(player, restricted?): boolean   -- Studio + store de test ; nil = retire
--   RegionPolicyService.GetDebug(player?): { [string]: any }
--   RegionPolicyService.Register(commands, resolvePlayer, noPlayer) / Help -- MET_Debug

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local PolicyRules = require(Shared.Utilities.PolicyRules)

local FeatureGate = require(script.Parent.FeatureGate)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes

local RegionPolicyService = {}

local states: { [Player]: PolicyRules.PolicyState } = {}
local stats = { calls = 0, failures = 0, gaveUp = 0, restricted = 0, allowed = 0, refusals = 0 }

local function publish(player: Player)
	if player.Parent ~= Players then
		return
	end
	player:SetAttribute(PATTR.PaidRandomRestricted, PolicyRules.IsRestricted(states[player]))
end

local function query(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	-- Relecture QA S3-19 (2026-12-11) : on ne renonce plus. 5 s, 15 s, puis toutes les 60 s tant que la réponse est
	-- inconnue et que le joueur est là (PolicyRules.RetryDelay) ; le joueur reste restreint en attendant.
	local attempt = 0
	while true do
		attempt += 1
		if attempt > 1 then
			task.wait(PolicyRules.RetryDelay(attempt - 1))
		end
		if states[player] ~= state or player.Parent ~= Players then
			return
		end
		stats.calls += 1
		local ok, result = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		local known, restricted = PolicyRules.FromCall(ok, result)
		if states[player] ~= state then
			return
		end
		if known then
			state.known = true
			state.restricted = restricted
			if restricted then
				stats.restricted += 1
			else
				stats.allowed += 1
			end
			publish(player)
			return
		end
		stats.failures += 1
		if attempt == #PolicyRules.RetryDelays + 1 then
			-- Essais rapides épuisés : le joueur reste restreint (prudence, DEC-107 E) et on réessaie toutes les 60 s.
			-- Relecture QA m8 : aucun identifiant de joueur dans la sortie (compteur `gaveUp`, MET_Debug « Policy »).
			stats.gaveUp += 1
			warn(
				`[RegionPolicy] PolicyService sans réponse : coffres payants fermés, nouvel essai toutes les `
					.. `{PolicyRules.SlowRetrySeconds} s ({stats.gaveUp} joueur(s))`
			)
		end
	end
end

local function onPlayerAdded(player: Player)
	if states[player] ~= nil then
		return
	end
	states[player] = PolicyRules.NewState()
	publish(player)
	task.spawn(query, player)
end

function RegionPolicyService.IsPaidRandomRestricted(player: Player): boolean
	return PolicyRules.IsRestricted(states[player])
end

-- À appeler AVANT tout débit d'un achat de coffre en € (ChestBuy). Compte chaque refus.
function RegionPolicyService.CheckPaidChest(player: Player): (boolean, string?)
	local refusal = PolicyRules.PaidChestRefusal(states[player])
	if refusal ~= nil then
		stats.refusals += 1
		return false, refusal
	end
	return true, nil
end

function RegionPolicyService.SetOverride(player: Player, restricted: boolean?): boolean
	if not FeatureGate.OverridesAllowed() then
		return false
	end
	local state = states[player]
	if state == nil then
		return false
	end
	state.override = restricted
	publish(player)
	return true
end

function RegionPolicyService.GetDebug(player: Player?): { [string]: any }
	local state = if player then states[player] else nil
	return {
		stats = table.clone(stats),
		known = if state then state.known else nil,
		restricted = if state then state.restricted else nil,
		override = if state then state.override else nil,
		effective = if player then RegionPolicyService.IsPaidRandomRestricted(player) else nil,
	}
end

function RegionPolicyService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	-- PolicyRestrict(on, joueur?) : true = simuler un joueur restreint ; false = simuler un joueur autorisé ;
	-- "clear" (ou nil) = retirer la dérogation (réponse réelle de PolicyService).
	commands.PolicyRestrict = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local value: boolean? = if typeof(on) == "boolean" then on else nil
		local done = RegionPolicyService.SetOverride(player, value)
		local reply = RegionPolicyService.GetDebug(player)
		reply.ok = done
		reply.error = if done then nil else "Studio + store _DEV ou mémoire seulement"
		return reply
	end
	commands.Policy = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local reply = RegionPolicyService.GetDebug(player)
		reply.ok = true
		return reply
	end
end

RegionPolicyService.Help = table.freeze({
	'PolicyRestrict(true|false|"clear", joueur?) : simule un joueur restreint / autorisé pour les coffres payants (DEC-107 E)',
	"Policy(joueur?) : réponse PolicyService retenue, dérogation, refus comptés",
})

function RegionPolicyService.Init() end

function RegionPolicyService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return RegionPolicyService
