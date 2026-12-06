--!strict
-- StationView : lecture SEULE de la station répliquée du joueur (objets posés, niveaux, couleurs) pour l'interface. Propriétaire : ui-ux.
-- Aucune décision : les valeurs servent à l'affichage (panneau de la station, catalogue, palette). Le serveur reste
-- l'autorité (ClientContract : attributs posés par ConstructionService, LiftService, SlopeService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local LATTR = ClientContract.LiftAttributes
local VATTR = ClientContract.ValleyAttributes

local player = Players.LocalPlayer

local StationView = {}

export type Summary = {
	counts: { [string]: number }, -- objets posés par genre de bâtiment
	levels: { [string]: number }, -- niveau le plus haut par genre (location, café)
	liftCount: number,
	slopeCount: number,
}

-- Dossier Station de la vallée du joueur, nil tant qu'il n'est pas répliqué.
function StationView.Folder(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" or index < 1 then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local valleys = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local valley = if valleys then valleys:FindFirstChild(World.ValleyPrefix .. index) else nil
	return if valley then valley:FindFirstChild(World.StationName) else nil
end

-- Repère local de la vallée (attribut OriginCFrame), nil si absent.
function StationView.Origin(): CFrame?
	local station = StationView.Folder()
	local valley = if station then station.Parent else nil
	local origin = if valley then valley:GetAttribute(VATTR.OriginCFrame) else nil
	return if typeof(origin) == "CFrame" then origin else nil
end

function StationView.Summarize(): Summary
	local summary: Summary = { counts = {}, levels = {}, liftCount = 0, slopeCount = 0 }
	local station = StationView.Folder()
	if station == nil then
		return summary
	end
	for _, child in station:GetChildren() do
		local kind = child:GetAttribute(BATTR.Kind)
		if typeof(kind) == "string" and typeof(child:GetAttribute(BATTR.BuildingId)) == "number" then
			summary.counts[kind] = (summary.counts[kind] or 0) + 1
			local level = child:GetAttribute(BATTR.Level)
			local value = if typeof(level) == "number" then level else 1
			summary.levels[kind] = math.max(summary.levels[kind] or 0, value)
		elseif typeof(child:GetAttribute(LATTR.LiftId)) == "number" then
			summary.liftCount += 1
		elseif typeof(child:GetAttribute(ClientContract.SlopeAttributes.SlopeId)) == "number" then
			summary.slopeCount += 1
		end
	end
	return summary
end

-- Objet posé par identifiant : bâtiment (BuildingId) ou, si `isLift`, téléski (LiftId).
function StationView.FindPlaced(id: number, isLift: boolean): Instance?
	local station = StationView.Folder()
	if station == nil then
		return nil
	end
	local key = if isLift then LATTR.LiftId else BATTR.BuildingId
	for _, child in station:GetChildren() do
		if child:GetAttribute(key) == id then
			return child
		end
	end
	return nil
end

-- Point du monde d'un lieu de beauté (« Base » : gare aval du téléski ; « Rental », « Cafe » : le bâtiment), nil sinon.
function StationView.PlacePosition(place: string): Vector3?
	local station = StationView.Folder()
	if station == nil then
		return nil
	end
	for _, child in station:GetChildren() do
		if place == "Base" and typeof(child:GetAttribute(LATTR.LiftId)) == "number" then
			local x, z = child:GetAttribute(LATTR.BottomX), child:GetAttribute(LATTR.BottomZ)
			local origin = StationView.Origin()
			if origin and typeof(x) == "number" and typeof(z) == "number" then
				local point = origin:PointToWorldSpace(Vector3.new(x, 0, z))
				if child:IsA("Model") then
					return Vector3.new(point.X, child:GetPivot().Position.Y, point.Z)
				end
				return point
			end
		elseif child:GetAttribute(BATTR.Kind) == place and child:IsA("Model") then
			return child:GetPivot().Position
		end
	end
	return nil
end

return table.freeze(StationView)
