--!strict
-- ImageGradeRules : règles PURES des filtres d'image (DEC-104) : réglage choisi (index, nom, suivant), éclairage jour / nuit filtré, brume filtrée, mise au point des cinématiques image par image. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/ImageGrade.spec. Valeurs : Config/ImageGrade.
-- Le filtre se pose PAR-DESSUS l'éclairage (DayLightingRules.Sample) : le cycle jour / nuit garde ses étapes et ses
-- fondus ; « Actuel » rend exactement l'éclairage d'origine.

local DayLighting = require(script.Parent.Parent.Config.DayLighting)
local DistantView = require(script.Parent.Parent.Config.DistantView)
local ImageGrade = require(script.Parent.Parent.Config.ImageGrade)

type Preset = ImageGrade.Preset
type LightingLook = DayLighting.LightingLook
type AtmosphereProfile = DistantView.AtmosphereProfile

local ImageGradeRules = {}

local function finite(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

-- Index borné d'un réglage (valeur invalide : Default).
function ImageGradeRules.Index(index: unknown, config: ImageGrade.ImageGradeConfig?): number
	local cfg = config or ImageGrade
	local n = finite(index)
	if n == nil or n ~= math.floor(n) or n < 1 or n > #cfg.Presets then
		return cfg.Default
	end
	return n
end

-- Index du réglage de ce nom (attribut Lighting « MET_ImageGrade »), nil s'il n'existe pas.
function ImageGradeRules.FindByName(name: unknown, config: ImageGrade.ImageGradeConfig?): number?
	local cfg = config or ImageGrade
	if typeof(name) ~= "string" then
		return nil
	end
	for index, preset in cfg.Presets do
		if preset.Name == name then
			return index
		end
	end
	return nil
end

-- Réglage suivant (menu admin), en boucle.
function ImageGradeRules.Next(index: number, config: ImageGrade.ImageGradeConfig?): number
	local cfg = config or ImageGrade
	return (ImageGradeRules.Index(index, cfg) % #cfg.Presets) + 1
end

function ImageGradeRules.Preset(index: unknown, config: ImageGrade.ImageGradeConfig?): Preset
	local cfg = config or ImageGrade
	return cfg.Presets[ImageGradeRules.Index(index, cfg)]
end

-- Le réglage ne change rien (filtre éteint) ?
function ImageGradeRules.IsNeutral(preset: Preset): boolean
	return preset.Exposure == 0
		and preset.BloomIntensityScale == 1
		and preset.BloomThresholdAdd == 0
		and preset.BloomSize == nil
		and preset.SunRaysScale == 1
		and preset.DecayDarken == 0
		and preset.DensityScale == 1
		and preset.HazeScale == 1
		and preset.GlareScale == 1
		and preset.Contrast == 0
		and preset.Saturation == 0
		and preset.Brightness == 0
end

-- Éclairage filtré (nouvelle table ; `look` n'est pas modifié) : exposition décalée, Bloom et rayons mis à l'échelle,
-- Decay assombri. Les couleurs, le soleil et les étoiles restent ceux du cycle.
function ImageGradeRules.Grade(look: LightingLook, preset: Preset): LightingLook
	if ImageGradeRules.IsNeutral(preset) then
		return look
	end
	local graded = table.clone(look)
	graded.Exposure = math.clamp(look.Exposure + preset.Exposure, -3, 3)
	graded.BloomIntensity = math.max(0, look.BloomIntensity * preset.BloomIntensityScale)
	graded.BloomThreshold = math.max(0, look.BloomThreshold + preset.BloomThresholdAdd)
	graded.SunRays = math.clamp(look.SunRays * preset.SunRaysScale, 0, 1)
	graded.FogDecay = look.FogDecay:Lerp(Color3.new(0, 0, 0), math.clamp(preset.DecayDarken, 0, 1))
	return graded
end

-- Brume filtrée (Density, Haze, Glare du profil de DistantViewController ; bornes de l'API Roblox).
function ImageGradeRules.GradeAtmosphere(profile: AtmosphereProfile, preset: Preset): AtmosphereProfile
	if preset.DensityScale == 1 and preset.HazeScale == 1 and preset.GlareScale == 1 then
		return profile
	end
	local graded = table.clone(profile)
	graded.Density = math.clamp(profile.Density * preset.DensityScale, 0, 1)
	graded.Haze = math.clamp(profile.Haze * preset.HazeScale, 0, 10)
	graded.Glare = math.clamp(profile.Glare * preset.GlareScale, 0, 10)
	return graded
end

-- Mise au point d'une image de cinématique (Play du 2026-12-10, plans larges tout flous) : `distance` = studs de la
-- caméra au point qu'elle regarde (le sujet du plan). Sujet net (zone nette centrée sur lui, au moins MinRadius),
-- flou léger devant et derrière ; plan large (sujet au-delà de WideFrom) : intensités 0 (aucun flou), avec un fondu
-- sur WideFade studs pour qu'un mouvement de caméra ne fasse pas sauter le flou. Bornes de l'API Roblox
-- (DepthOfFieldEffect : FocusDistance 0..200, InFocusRadius 0..50). Distance invalide : aucun flou.
export type Focus = { focus: number, radius: number, far: number, near: number }

function ImageGradeRules.CinematicFocus(distance: unknown, dof: ImageGrade.DepthOfField?): Focus
	local cfg = dof or ImageGrade.DepthOfField
	local d = finite(distance)
	if d == nil or d <= 0 then
		return { focus = cfg.FocusDistance, radius = cfg.InFocusRadius, far = 0, near = 0 }
	end
	local share = math.clamp((cfg.WideFrom - d) / cfg.WideFade, 0, 1)
	return {
		focus = math.clamp(d, 0, 200),
		radius = math.clamp(math.max(cfg.MinRadius, d * cfg.RadiusShare), 0, 50),
		far = cfg.FarIntensity * share,
		near = cfg.NearIntensity * share,
	}
end

return table.freeze(ImageGradeRules)
