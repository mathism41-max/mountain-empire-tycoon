--!strict
-- DistantViewRules : règles PURES du rendu lointain côté client (niveau de brume selon le préréglage et le niveau graphique Roblox, bandes de relèvement du ruban des pistes). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/DistantView.spec. Valeurs : Config/DistantView. Appliqué par
-- Controllers/DistantViewController. Affichage seulement (aucun effet de jeu).
--
-- Niveaux = Types/Settings Enums.Distance (Short 0, Medium 1, Long 2, Max 3).
-- API :
--   DistantViewRules.SuggestedPreset(quality: number?): number      -- SETTINGS_SPEC §2 (nil = Roblox « Automatique »)
--   DistantViewRules.EngineLevel(quality: number?, config?): number -- ce que le moteur dessine au niveau Roblox lu
--   DistantViewRules.SettingsLevel(settings, quality: number?): number
--       Mode performance -> Bas ; préréglage proposé -> préréglage conseillé d'après `quality` ; Personnalisé ->
--       graphics.distance ; sinon la distance du préréglage (SettingsRules.PresetGraphics).
--   DistantViewRules.AtmosphereLevel(settings, quality: number?, config?): number -- min des deux niveaux ci-dessus
--   DistantViewRules.Profile(level: number, config?): AtmosphereProfile             -- niveau borné à 0..#Profiles - 1
--   DistantViewRules.RibbonBand(distance: number, current: number?, config?): number -- indice 1..#RibbonBands
--       (hystérésis : on ne redescend de `current` que sous FromDistance - RibbonHysteresis ; NaN / négatif -> 1)
--   DistantViewRules.RibbonLift(band: number, config?): number

local DistantView = require(script.Parent.Parent.Config.DistantView)
local SettingsRules = require(script.Parent.SettingsRules)

type Settings = SettingsRules.Settings
type DistantViewConfig = DistantView.DistantViewConfig
export type AtmosphereProfile = DistantView.AtmosphereProfile

local Enums = SettingsRules.Enums

local DistantViewRules = {}

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Niveau Roblox lisible : entier 1..10, sinon nil (automatique ou valeur absurde).
local function qualityOrNil(quality: number?): number?
	if quality == nil or not finite(quality) or quality < 1 then
		return nil
	end
	return math.clamp(math.floor(quality), 1, 10)
end

function DistantViewRules.SuggestedPreset(quality: number?): number
	local level = qualityOrNil(quality)
	if level == nil then
		return Enums.Preset.Medium
	elseif level <= 3 then
		return Enums.Preset.Low
	elseif level <= 6 then
		return Enums.Preset.Medium
	elseif level <= 8 then
		return Enums.Preset.High
	end
	return Enums.Preset.Ultra
end

function DistantViewRules.EngineLevel(quality: number?, config: DistantViewConfig?): number
	local c = config or DistantView
	local level = qualityOrNil(quality)
	if level == nil then
		return c.AutomaticLevel
	end
	for _, cap in c.QualityCaps do
		if level <= cap.MaxQuality then
			return cap.Level
		end
	end
	return c.QualityCaps[#c.QualityCaps].Level
end

function DistantViewRules.SettingsLevel(settings: Settings, quality: number?): number
	local preset = settings.preset
	if settings.perf then
		preset = Enums.Preset.Low
	elseif preset == Enums.Preset.Proposed then
		preset = DistantViewRules.SuggestedPreset(quality)
	end
	local graphics = SettingsRules.PresetGraphics(preset, settings.graphics)
	return if graphics then graphics.distance else settings.graphics.distance
end

function DistantViewRules.AtmosphereLevel(settings: Settings, quality: number?, config: DistantViewConfig?): number
	return math.min(DistantViewRules.SettingsLevel(settings, quality), DistantViewRules.EngineLevel(quality, config))
end

function DistantViewRules.Profile(level: number, config: DistantViewConfig?): AtmosphereProfile
	local c = config or DistantView
	local index = if finite(level) then math.clamp(math.floor(level), 0, #c.Profiles - 1) + 1 else 1
	return c.Profiles[index]
end

-- Bande la plus haute dont FromDistance <= distance.
local function bandAt(distance: number, c: DistantViewConfig): number
	local band = 1
	for index, item in c.RibbonBands do
		if distance >= item.FromDistance then
			band = index
		end
	end
	return band
end

function DistantViewRules.RibbonBand(distance: number, current: number?, config: DistantViewConfig?): number
	local c = config or DistantView
	if not finite(distance) or distance < 0 then
		return 1
	end
	local target = bandAt(distance, c)
	if current ~= nil and current > target and current <= #c.RibbonBands then
		if distance >= c.RibbonBands[current].FromDistance - c.RibbonHysteresis then
			return current
		end
	end
	return target
end

function DistantViewRules.RibbonLift(band: number, config: DistantViewConfig?): number
	local c = config or DistantView
	local item = c.RibbonBands[band]
	return if item then item.Lift else 0
end

return table.freeze(DistantViewRules)
