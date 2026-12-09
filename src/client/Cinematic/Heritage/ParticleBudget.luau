--!strict
-- ParticleBudget : niveau de détail des effets de « L'héritage d'Émile » selon la qualité graphique du joueur : particules x1, x0,5 ou x0,33, et lampes sans ombre en qualité basse (risque 10). Propriétaire : lead-luau-developer.
--
-- Niveau (pur, testé) : HeritageCinematicRules.Tier(préréglage des Paramètres, mode performance, post-traitement, niveau
-- de qualité de Roblox). Lu UNE fois au départ (le plan reste beau à x0,33 : la lumière des lampes porte l'émotion).
--
-- API : ParticleBudget.Read(): (TierName, Tier) ; ParticleBudget.Rate(tier, base): number ;
--       ParticleBudget.Count(tier, base): number ; ParticleBudget.Light(tier, light, range)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))

local SettingsController =
	require(script.Parent.Parent.Parent:WaitForChild("Controllers"):WaitForChild("SettingsController"))

local ParticleBudget = {}

local function robloxQuality(): number?
	local ok, value = pcall(function(): any
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(value) ~= "EnumItem" then
		return nil
	end
	local n = (value :: EnumItem).Value
	return if n >= 1 then n else nil
end

function ParticleBudget.Read(): (HeritageCinematic.TierName, HeritageCinematic.Tier)
	local preset: number?, perf, post: number? = nil, false, nil
	local ok, settings = pcall(SettingsController.Get)
	if ok and typeof(settings) == "table" then
		local s = settings :: any
		preset = if typeof(s.preset) == "number" then s.preset else nil
		perf = s.perf == true
		post = if typeof(s.graphics) == "table" and typeof(s.graphics.post) == "number" then s.graphics.post else nil
	end
	local name = Rules.Tier(preset, perf, post, robloxQuality())
	return name, HeritageCinematic.Tiers[name]
end

function ParticleBudget.Rate(tier: HeritageCinematic.Tier, base: number): number
	return base * tier.factor
end

function ParticleBudget.Count(tier: HeritageCinematic.Tier, base: number): number
	return math.max(1, math.floor(base * tier.factor + 0.5))
end

-- Lampe : ombres seulement si le niveau le permet ; portée x 0,75 en qualité basse (§5.3).
function ParticleBudget.Light(tier: HeritageCinematic.Tier, light: PointLight, range: number)
	light.Shadows = tier.lampShadows
	light.Range = range * tier.lampRange
end

return ParticleBudget
