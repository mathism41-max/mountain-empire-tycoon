--!strict
-- VillageMarkers : lecture des repères de l'Art d'un modèle du village (Attachments sous la Part `Markers`) et pose des échafaudages et tas d'un bâtiment (serveur et client). Propriétaire : lead-luau-developer.
--
-- Convention des scripts de finition (tools/blender/finish_village_*_studio.luau) : Part invisible `Markers` posée au
-- pivot du modèle, Attachments nommés (CFrame relatif à cette Part). Read renvoie les repères dans le repère du
-- PIVOT du modèle (même si la Part a été déplacée avec lui). Règles pures : Utilities/VillageArtRules.
--
-- API :
--   VillageMarkers.Read(root): { [string]: CFrame }         -- repères d'un modèle (repère du pivot de `root`)
--   VillageMarkers.Find(root, name): Attachment?            -- repère nommé (descendant Attachment de `Markers`)
--   VillageMarkers.ScaffoldLayout(building): { VillageArtRules.ScaffoldEntry }   -- repère du bâtiment

local Config = script.Parent.Parent.Config
local BuildingModels = require(script.Parent.BuildingModels)
local EconomyVillage = require(Config.EconomyVillage)
local Village = require(Config.Village)
local VillageArtRules = require(script.Parent.VillageArtRules)

local VillageMarkers = {}

local HOST_NAME = "Markers"

local function pivotOf(root: Instance): CFrame?
	if root:IsA("Model") then
		return root:GetPivot()
	elseif root:IsA("BasePart") then
		return root.CFrame
	end
	return nil
end

function VillageMarkers.Read(root: Instance): { [string]: CFrame }
	local out: { [string]: CFrame } = {}
	local pivot = pivotOf(root)
	if pivot == nil then
		return out
	end
	for _, host in root:GetDescendants() do
		if host.Name == HOST_NAME and host:IsA("BasePart") then
			local relative = pivot:ToObjectSpace(host.CFrame)
			for _, child in host:GetChildren() do
				if child:IsA("Attachment") and out[child.Name] == nil then
					out[child.Name] = relative * child.CFrame
				end
			end
		end
	end
	return out
end

function VillageMarkers.Find(root: Instance, name: string): Attachment?
	for _, host in root:GetDescendants() do
		if host.Name == HOST_NAME and host:IsA("BasePart") then
			local found = host:FindFirstChild(name)
			if found and found:IsA("Attachment") then
				return found
			end
		end
	end
	return nil
end

-- Modèle de l'Art de la 1re étape d'un bâtiment et décalage de sa pièce (repère du bâtiment).
local function firstStepAsset(building: string): (Instance?, CFrame)
	for _, spec in EconomyVillage.Plates do
		if spec.building == building and spec.step == 1 then
			local lookSpec = Village.Plates[spec.id]
			local first = if lookSpec then lookSpec.pieces[1] else nil
			if first then
				local offset = CFrame.new(first.at) * CFrame.Angles(0, math.rad(first.yaw or 0), 0)
				return BuildingModels.FindAsset(first.asset), offset
			end
		end
	end
	return nil, CFrame.identity
end

-- Échafaudages et tas d'un bâtiment : repères de la 1re étape (modèle de ReplicatedStorage.MET_Assets), sinon
-- Config/Village.Scaffolds. Liste vide pour un bâtiment sans échafaudage.
function VillageMarkers.ScaffoldLayout(building: string): { VillageArtRules.ScaffoldEntry }
	local offsets = Village.Scaffolds[building]
	if offsets == nil then
		return {}
	end
	local asset, offset = firstStepAsset(building)
	local markers: { [string]: CFrame } = {}
	if asset then
		for name, cf in VillageMarkers.Read(asset) do
			markers[name] = offset * cf
		end
	end
	local piles = Village.ScaffoldPiles[building] or Village.ScaffoldPiles.Default
	return VillageArtRules.ScaffoldLayout(markers, offsets, piles, Village.Scaffold.asset)
end

return table.freeze(VillageMarkers)
