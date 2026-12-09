--!strict
-- LightFreeze : pendant « L'héritage d'Émile », fige la lumière du jeu chez ce joueur (cycle jour / nuit, soirées, aurore, filtre, météo) et pose l'étalonnage de chaque plan (Lighting, ColorCorrection, Bloom, SunRays, DepthOfField, Blur, Atmosphere) ; à la fin, rend tout à l'identique, puis le cycle reprend en fondu (risque 4). Propriétaire : lead-luau-developer.
--
-- - Begin : note les réglages de Lighting et de l'Atmosphere, et l'état (Enabled) de TOUS les effets d'image du jeu
--   (Lighting et caméra : MET_ImageGrade, MET_EveningTint, Bloom du cycle, profondeur de champ…), puis les éteint. Crée
--   les effets propres à la cinématique « MET_CinematicHeritage_* » (jamais touchés par les autres contrôleurs).
--   LightingController se met en pause seul (CinematicController.IsPlaying) ; EveningSkyController ne fait que changer
--   la teinte de son effet, éteint ici : rien ne s'affiche avant la fin.
-- - Apply : un étalonnage (déjà mélangé par HeritageCinematicRules.LerpGrade), à chaque image.
-- - Watch : 2 fois par seconde, un effet du jeu rallumé pendant la cinématique (par ImageGradeController au Started, par
--   exemple) est noté puis réteint.
-- - End : réglages et effets rendus tels qu'avant, effets propres détruits, Atmosphere créée retirée. La reprise en
--   fondu de 1 s est faite par LightingController (CinematicController.TakeResumeBlend).
--
-- API : LightFreeze.Begin(): Freeze ; LightFreeze.Apply(freeze, grade) ; LightFreeze.ApplyFocus(freeze, focus) ;
--       LightFreeze.SetBlur(freeze, size) ; LightFreeze.SetDofAllowed(freeze, allowed) ; LightFreeze.Watch(freeze) ;
--       LightFreeze.End(freeze)

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))

type Grade = HeritageCinematic.Grade

export type Freeze = {
	lighting: { [string]: any },
	atmosphere: Atmosphere?,
	atmosphereSaved: { [string]: any }?,
	createdAtmosphere: boolean,
	effects: { [Instance]: boolean },
	own: {
		cc: ColorCorrectionEffect,
		bloom: BloomEffect,
		dof: DepthOfFieldEffect,
		rays: SunRaysEffect,
		blur: BlurEffect,
	},
	active: boolean,
}

local LightFreeze = {}

local PREFIX = "MET_CinematicHeritage"
local LIGHTING_PROPS = {
	"ClockTime",
	"Brightness",
	"ExposureCompensation",
	"Ambient",
	"OutdoorAmbient",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
	"FogStart",
	"FogEnd",
	"FogColor",
}
local ATMOSPHERE_PROPS = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" }

local function isOwn(instance: Instance): boolean
	return string.sub(instance.Name, 1, #PREFIX) == PREFIX
end

local function save(instance: Instance, props: { string }): { [string]: any }
	local out: { [string]: any } = {}
	for _, name in props do
		local ok, value = pcall(function(): any
			return (instance :: any)[name]
		end)
		if ok then
			out[name] = value
		end
	end
	return out
end

local function restore(instance: Instance, saved: { [string]: any })
	for name, value in saved do
		pcall(function()
			(instance :: any)[name] = value
		end)
	end
end

local function containers(): { Instance }
	local list: { Instance } = { Lighting }
	local camera = Workspace.CurrentCamera
	if camera then
		table.insert(list, camera)
	end
	return list
end

-- Note puis éteint les effets d'image du jeu (une seule fois par effet : l'état d'origine est gardé).
local function silence(freeze: Freeze)
	for _, container in containers() do
		for _, child in container:GetChildren() do
			if child:IsA("PostEffect") and not isOwn(child) then
				if freeze.effects[child] == nil then
					freeze.effects[child] = child.Enabled
				end
				if child.Enabled then
					child.Enabled = false
				end
			end
		end
	end
end

local function make(className: string, name: string): Instance
	local effect = Instance.new(className)
	effect.Name = `{PREFIX}_{name}`
	effect.Parent = Lighting
	return effect
end

function LightFreeze.Begin(): Freeze
	for _, child in Lighting:GetChildren() do
		if isOwn(child) then
			child:Destroy() -- reste d'une cinématique interrompue
		end
	end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local created = false
	if atmosphere == nil then
		local fresh = Instance.new("Atmosphere")
		fresh.Name = `{PREFIX}_Atmosphere`
		fresh.Parent = Lighting
		atmosphere = fresh
		created = true
	end
	local freeze: Freeze = {
		lighting = save(Lighting, LIGHTING_PROPS),
		atmosphere = atmosphere,
		atmosphereSaved = if atmosphere and not created then save(atmosphere, ATMOSPHERE_PROPS) else nil,
		createdAtmosphere = created,
		effects = {},
		own = {
			cc = make("ColorCorrectionEffect", "Grade") :: ColorCorrectionEffect,
			bloom = make("BloomEffect", "Bloom") :: BloomEffect,
			dof = make("DepthOfFieldEffect", "Dof") :: DepthOfFieldEffect,
			rays = make("SunRaysEffect", "SunRays") :: SunRaysEffect,
			blur = make("BlurEffect", "Blur") :: BlurEffect,
		},
		active = true,
	}
	silence(freeze)
	return freeze
end

function LightFreeze.Apply(freeze: Freeze, grade: Grade)
	if not freeze.active then
		return
	end
	Lighting.ClockTime = grade.clock
	Lighting.Brightness = grade.brightness
	Lighting.ExposureCompensation = grade.exposure
	Lighting.Ambient = grade.ambient
	Lighting.OutdoorAmbient = grade.outdoor
	local own = freeze.own
	own.cc.Brightness = grade.ccBrightness
	own.cc.Contrast = grade.contrast
	own.cc.Saturation = grade.saturation
	own.cc.TintColor = grade.tint
	own.bloom.Intensity = grade.bloomIntensity
	own.bloom.Size = grade.bloomSize
	own.bloom.Threshold = grade.bloomThreshold
	own.rays.Intensity = grade.sunRays
	own.rays.Spread = grade.sunSpread
	local atmosphere = freeze.atmosphere
	if atmosphere and atmosphere.Parent then
		atmosphere.Density = grade.atmDensity
		atmosphere.Offset = grade.atmOffset
		atmosphere.Haze = grade.atmHaze
		atmosphere.Glare = grade.atmGlare
		atmosphere.Color = grade.atmColor
		atmosphere.Decay = grade.atmDecay
	end
end

-- Mise au point (inutilisée depuis la v2 : profondeur de champ coupée ; gardée pour une autre cinématique).
function LightFreeze.ApplyFocus(freeze: Freeze, focus: { far: number, near: number, focus: number, radius: number })
	if not freeze.active then
		return
	end
	local dof = freeze.own.dof
	dof.FarIntensity = focus.far
	dof.NearIntensity = focus.near
	dof.FocusDistance = focus.focus
	dof.InFocusRadius = focus.radius
end

-- Fondu flou (BlurEffect.Size, 0 = net).
function LightFreeze.SetBlur(freeze: Freeze, size: number)
	if freeze.active then
		freeze.own.blur.Size = size
		freeze.own.blur.Enabled = size > 0.05
	end
end

-- Profondeur de champ coupée (Paramètres : effets d'image coupés ou mode performance) : reste éteinte.
function LightFreeze.SetDofAllowed(freeze: Freeze, allowed: boolean)
	freeze.own.dof.Enabled = allowed
end

function LightFreeze.Watch(freeze: Freeze)
	if freeze.active then
		silence(freeze)
	end
end

function LightFreeze.End(freeze: Freeze)
	if not freeze.active then
		return
	end
	freeze.active = false
	restore(Lighting, freeze.lighting)
	local atmosphere = freeze.atmosphere
	if atmosphere then
		if freeze.createdAtmosphere then
			atmosphere:Destroy()
		elseif freeze.atmosphereSaved then
			restore(atmosphere, freeze.atmosphereSaved)
		end
	end
	for effect, enabled in freeze.effects do
		pcall(function()
			(effect :: any).Enabled = enabled
		end)
	end
	table.clear(freeze.effects)
	local own = freeze.own
	for _, effect in { own.cc, own.bloom, own.dof, own.rays, own.blur } :: { Instance } do
		effect:Destroy()
	end
end

return LightFreeze
