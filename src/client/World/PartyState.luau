--!strict
-- PartyState : état du moment « Fête ×2 » lu par les autres affichages (badge, skieurs, pièces, cadeau du jour). Écrit seulement par Controllers/PartyMomentController. Propriétaire : lead-luau-developer.
-- Aucune dépendance vers l'interface ni les contrôleurs (pas de boucle de chargement).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Features = require(Shared:WaitForChild("Config"):WaitForChild("Features"))
local PartyMomentRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PartyMomentRules"))

local ATTR = ClientContract.PlayerAttributes
local DEBUG_ATTRIBUTE = "MET_DebugParty" -- Studio : true = essai sans allumer le drapeau

local player = Players.LocalPlayer

local PartyState = {
	plan = nil :: PartyMomentRules.Plan?, -- lancement en cours
	startedAt = 0, -- os.clock()
	holdBadge = false, -- lancement demandé, badge pas encore arrivé
	showEarned = nil :: ((cents: number) -> ())?, -- phrase de fin « La Fête t'a rapporté … » (PartyMomentController)
}

local queued: { [number]: boolean } = {}
local hops: { [number]: number } = {}

function PartyState.IsOn(): boolean
	return Features.PartyMoment or (RunService:IsStudio() and player:GetAttribute(DEBUG_ATTRIBUTE) == true)
end

function PartyState.IsActive(): boolean
	local endsAt = player:GetAttribute(ATTR.PartyEndsAt)
	return PartyState.IsOn() and typeof(endsAt) == "number" and endsAt > Workspace:GetServerTimeNow()
end

-- Hauteur du saut d'un skieur à cette image ; `inQueue` : il attend encore (un départ de la file = il vient de payer).
function PartyState.Hop(id: number, inQueue: boolean): number
	if not PartyState.IsActive() then
		if next(queued) ~= nil or next(hops) ~= nil then
			table.clear(queued)
			table.clear(hops)
		end
		return 0
	end
	local now = os.clock()
	if queued[id] and not inQueue and PartyMomentRules.Celebrates(id) then
		hops[id] = now
	end
	queued[id] = if inQueue then true else nil
	local height = 0
	local at = hops[id]
	if at then
		height = PartyMomentRules.Hop(now - at)
		if now - at >= PartyMomentRules.HopSeconds then
			hops[id] = nil
		end
	end
	local plan = PartyState.plan
	if plan then
		height = math.max(height, PartyMomentRules.LaunchHop(plan, id, now - PartyState.startedAt))
	end
	return height
end

return PartyState
