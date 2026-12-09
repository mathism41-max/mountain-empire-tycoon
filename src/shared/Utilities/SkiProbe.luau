--!strict
-- SkiProbe : lit le sol sous un personnage (rayon vers le bas) pour les skis : matériau, couleur de la piste, normale. Partagé par le client (SkiController : glisse, mode) et le serveur (SkiService : plafond de vitesse). Propriétaire : lead-luau-developer.
--
-- - Un rayon vertical depuis la HumanoidRootPart jusqu'à (demi-hauteur + hanches + Config/Movement.Skis.ProbeDepth)
--   sous elle. Le ruban de piste (TrackModels : Part "Strip_<n>" d'un Model "Ribbon" dans le Model de la piste, nommé
--   "Slope_<id>" par SlopeService ; sans collision mais visable) donne la couleur (attribut
--   ClientContract.SlopeAttributes.Difficulty du Model parent du ruban, quel que soit son nom).
--   Toute autre pièce SANS collision est traversée (au plus MAX_PASSES rayons) : feuillage, effets, décor.
-- - Exclus : les personnages de `exclude` (le sien et ceux des autres joueurs).
-- - Renvoie SkiRules.GroundHit (+ normale, nil en l'air) : forme simple, jugée par SkiRules.Surface.

local Workspace = game:GetService("Workspace")

local ClientContract = require(script.Parent.Parent.Types.ClientContract)
local Movement = require(script.Parent.Parent.Config.Movement)
local SkiRules = require(script.Parent.SkiRules)

local MAX_PASSES = 4
local DIFFICULTY_ATTR = ClientContract.SlopeAttributes.Difficulty

export type Probe = {
	hit: SkiRules.GroundHit,
	normal: Vector3?, -- nil : rien sous les pieds (en l'air)
	position: Vector3?,
}

local SkiProbe = {}

-- Couleur de la piste si `part` est une bande de ruban de piste.
local function slopeDifficulty(part: Instance): string?
	local ribbon = part.Parent
	local slope = if ribbon and ribbon.Name == "Ribbon" then ribbon.Parent else nil
	if slope and slope:IsA("Model") and slope:GetAttribute(DIFFICULTY_ATTR) ~= nil then
		local value = slope:GetAttribute(DIFFICULTY_ATTR)
		return if typeof(value) == "string" then value else nil
	end
	return nil
end

-- Distance de la racine au sol pour ce personnage (R15 : HipHeight ; R6 : jambes de 2 studs).
function SkiProbe.GroundOffset(root: BasePart, humanoid: Humanoid): number
	local hip = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
	return root.Size.Y / 2 + hip
end

function SkiProbe.Read(root: BasePart, humanoid: Humanoid, exclude: { Instance }): Probe
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = table.clone(exclude)
	params.FilterDescendantsInstances = ignored
	local origin = root.Position
	local direction = Vector3.new(0, -(SkiProbe.GroundOffset(root, humanoid) + Movement.Skis.ProbeDepth), 0)
	for _ = 1, MAX_PASSES do
		local result = Workspace:Raycast(origin, direction, params)
		if result == nil then
			return { hit = { material = nil, slopeDifficulty = nil }, normal = nil, position = nil }
		end
		local instance = result.Instance
		if instance:IsA("BasePart") and not instance.CanCollide and not instance:IsA("Terrain") then
			local difficulty = slopeDifficulty(instance)
			if difficulty then
				return {
					hit = { material = result.Material.Name, slopeDifficulty = difficulty },
					normal = result.Normal,
					position = result.Position,
				}
			end
			-- Pièce sans collision qui n'est pas une piste : on la traverse.
			table.insert(ignored, instance)
			params.FilterDescendantsInstances = ignored
			continue
		end
		return {
			hit = { material = result.Material.Name, slopeDifficulty = nil },
			normal = result.Normal,
			position = result.Position,
		}
	end
	return { hit = { material = nil, slopeDifficulty = nil }, normal = nil, position = nil }
end

return table.freeze(SkiProbe)
