--!strict
-- HeritageController : vestiges d'Émile côté client (lecture de l'état, vestige à portée, intentions Réparer / Dégager). Propriétaire : lead-luau-developer.
-- Aucune interface ici (invite « Réparer » / « Dégager », avertissement et textes : ui-ux, src/client/UI). Aucune autorité :
-- l'état vient de l'attribut Player "Heritage" (HeritageService) ; les intentions n'envoient que l'identifiant du vestige
-- (Remotes HeritageRepair / HeritageClear) ; la réponse arrive par ActionResult (action "HeritageRepair" /
-- "HeritageClear", kind = identifiant). Positions : Config/Heritage (aucun besoin que les modèles soient chargés).
--
-- API publique (client) :
--   HeritageController.StatesChanged : Signal<({ [string]: VestigeState })>
--   HeritageController.GetStates(): { [string]: VestigeState }        -- Ruin | Repaired | Cleared, par identifiant
--   HeritageController.Nearest(): Target?                              -- vestige actionnable le plus proche, à portée
--   HeritageController.RequestRepair(id): boolean                      -- false si une intention attend déjà sa réponse
--   HeritageController.RequestClear(id): boolean
--   HeritageController.ResultReceived : Signal<(ActionResult)>     -- réponse du serveur (HeritageRepair / HeritageClear),
--                                                                     acceptée ou refusée ; UI/HeritagePrompt affiche les refus

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Heritage = require(Config:WaitForChild("Heritage"))
local HeritageRules = require(Utilities:WaitForChild("HeritageRules"))
local HeritageTypes = require(Types:WaitForChild("Heritage"))
local Limits = require(Config:WaitForChild("Limits"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local World = require(Config:WaitForChild("World"))

type VestigeState = HeritageTypes.VestigeState

-- Vestige actionnable : action proposée, prix (réparation), distance (studs) au bord de son emprise.
export type Target = {
	id: string,
	action: "Repair" | "Clear",
	cost: number, -- centimes (0 pour Dégager)
	distance: number,
}

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local PENDING_TIMEOUT = 3

local player = Players.LocalPlayer

local HeritageController = {}

HeritageController.StatesChanged = Signal.new() :: Signal.Signal<{ [string]: VestigeState }>
HeritageController.ResultReceived = Signal.new() :: Signal.Signal<ClientContract.ActionResult>

local states: { [string]: VestigeState } = HeritageRules.FromAttribute(nil)
local pendingUntil = 0

function HeritageController.GetStates(): { [string]: VestigeState }
	return table.clone(states)
end

local function valleyOrigin(): CFrame?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	return if typeof(origin) == "CFrame" then origin else nil
end

function HeritageController.Nearest(): Target?
	local origin = valleyOrigin()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if origin == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	local from = BuildGeometry.ToLocal(origin, root.Position)
	local best: Target? = nil
	for _, id in Heritage.Order do
		local spec = Heritage.Specs[id]
		if
			states[id] == "Ruin"
			and (spec.clearable or spec.repair ~= nil)
			and not NewStartLayout.HeritageDisabled(id)
		then
			local distance =
				BuildGeometry.DistanceToRect(from, HeritageRules.Center(spec), spec.size, HeritageRules.Yaw(spec))
			local reach = if spec.clearReach then World.MetersToStuds(spec.clearReach) else Limits.MaxBuildReach
			if distance <= reach and (best == nil or distance < best.distance) then
				local repair = spec.repair
				best = {
					id = id,
					action = if repair then "Repair" else "Clear",
					cost = if repair then repair.cost else 0,
					distance = distance,
				}
			end
		end
	end
	return best
end

local function request(name: string, id: string): boolean
	if not HeritageRules.IsVestigeId(id) or os.clock() < pendingUntil then
		return false
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(name, id)
	return true
end

-- Réparer (la vieille buvette : café niv. 1 au prix affiché par Config/Economy.Heritage ; le serveur décide).
function HeritageController.RequestRepair(id: string): boolean
	return request(Network.Names.HeritageRepair, id)
end

-- Dégager (gratuit, irréversible : l'ui-ux demande confirmation avant).
function HeritageController.RequestClear(id: string): boolean
	return request(Network.Names.HeritageClear, id)
end

local function refresh()
	states = HeritageRules.FromAttribute(player:GetAttribute(ATTR.Heritage))
	HeritageController.StatesChanged:Fire(table.clone(states))
end

function HeritageController.Init() end

function HeritageController.Start()
	player:GetAttributeChangedSignal(ATTR.Heritage):Connect(refresh)
	refresh()
	Net.OnClientEvent(Network.Names.ActionResult, function(result: unknown)
		if typeof(result) == "table" then
			local action = (result :: { [string]: unknown }).action
			if action == "HeritageRepair" or action == "HeritageClear" then
				pendingUntil = 0
				-- Copie : un écouteur (interface) ne modifie jamais la table reçue des autres contrôleurs.
				HeritageController.ResultReceived:Fire(table.clone(result :: any) :: ClientContract.ActionResult)
			end
		end
	end)
end

return HeritageController
