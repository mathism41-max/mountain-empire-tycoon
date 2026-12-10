--!strict
-- ArenaLight : pendant l'arène des coffres, remplace l'éclairage du monde (Lighting, Atmosphere, effets d'image : filtre, teinte du soir, Bloom, SunRays…) par l'éclairage PROPRE à la grotte (Config/ChestArena.Lighting), puis rend tout exactement à la sortie, erreur comprise. Propriétaire : lead-luau-developer.
--
-- Play du 2026-12-10 : au coucher du soleil (ClockTime 17, Atmosphere Density 0,24, Haze 0,40, Glare 0,30, couleur
-- #FFA75F), toute la grotte devenait crème ; la nuit, elle était bien. La grotte est fermée : elle a son éclairage.
-- - Begin : note les propriétés de Lighting et de l'Atmosphere, et l'état (Enabled) de chaque effet d'image du monde
--   (enfants PostEffect de Lighting et de la caméra), éteint ces effets et pose l'éclairage de la grotte. Les effets
--   de l'arène (nom « MET_ChestArena… » : étalonnage de ArenaScene, Bloom propre) ne sont jamais touchés.
-- - Pendant la scène : LightingController (cycle jour / nuit) et DistantViewController (brume) ne s'appliquent plus
--   (ArenaLight.IsHolding). Un effet du monde rallumé par un autre contrôleur (teinte du soir, filtre d'image) est noté
--   « à rallumer » puis réteint aussitôt ; un effet ajouté pendant la scène est éteint de même.
-- - End : propriétés et effets rendus tels qu'avant (ou tels que le monde les a redemandés pendant la scène), puis
--   Released : DistantViewController réapplique sa brume ; LightingController reprend par son fondu habituel.
-- Aucune boucle par image : tout est posé une fois, les rallumages sont suivis par événement.
--
-- API : ArenaLight.Begin(low: boolean) ; ArenaLight.End() ; ArenaLight.IsHolding(): boolean ;
--       ArenaLight.Released: Signal<()> ; ArenaLight.GetDebug(): { [string]: any }

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local OWN_PREFIX = "MET_ChestArena"
local LIGHTING_PROPS = {
	"ClockTime",
	"Brightness",
	"ExposureCompensation",
	"Ambient",
	"OutdoorAmbient",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"FogStart",
	"FogEnd",
	"FogColor",
	"GeographicLatitude",
}
local ATMOSPHERE_PROPS = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" }

local ArenaLight = {}

ArenaLight.Released = Signal.new() :: Signal.Signal<()>

local holding = false
local savedLighting: { [string]: any } = {}
local atmosphere: Atmosphere? = nil
local savedAtmosphere: { [string]: any } = {}
local effects: { [PostEffect]: boolean } = {} -- effet du monde -> Enabled à rendre
local connections: { RBXScriptConnection } = {}
local bloom: BloomEffect? = nil
local restoreErrors = 0

local function isOwn(instance: Instance): boolean
	return string.sub(instance.Name, 1, #OWN_PREFIX) == OWN_PREFIX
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
		local ok = pcall(function()
			(instance :: any)[name] = value
		end)
		if not ok then
			restoreErrors += 1
		end
	end
end

-- Éteint un effet du monde (son état d'origine n'est noté qu'une fois) et suit ses rallumages.
local function silence(effect: PostEffect)
	if isOwn(effect) or effects[effect] ~= nil then
		return
	end
	effects[effect] = effect.Enabled
	effect.Enabled = false
	table.insert(
		connections,
		effect:GetPropertyChangedSignal("Enabled"):Connect(function()
			if holding and effect.Enabled then
				effects[effect] = true -- le monde le veut allumé : il le sera à la sortie
				effect.Enabled = false
			end
		end)
	)
end

local function watchContainer(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("PostEffect") then
			silence(child)
		end
	end
	table.insert(
		connections,
		container.ChildAdded:Connect(function(child: Instance)
			if holding and child:IsA("PostEffect") then
				silence(child)
			end
		end)
	)
end

local function ownBloom(low: boolean)
	local cfg = ChestArena.Lighting
	local effect = bloom
	if effect == nil then
		local made = Instance.new("BloomEffect")
		made.Name = `{OWN_PREFIX}Bloom`
		bloom = made
		effect = made
	end
	local b = effect :: BloomEffect
	b.Intensity = cfg.BloomIntensity
	b.Size = cfg.BloomSize
	b.Threshold = cfg.BloomThreshold
	b.Enabled = not low
	-- Sous la caméra (comme l'étalonnage de ArenaScene) : jamais trouvé par un FindFirstChildOfClass("BloomEffect")
	-- de Lighting (LightingController, filtre d'image).
	b.Parent = Workspace.CurrentCamera or Lighting
end

function ArenaLight.IsHolding(): boolean
	return holding
end

-- Pose l'éclairage de la grotte. `low` : qualité basse (pas de Bloom propre). Sans effet si déjà posé.
function ArenaLight.Begin(low: boolean)
	if holding then
		return
	end
	holding = true
	restoreErrors = 0
	savedLighting = save(Lighting, LIGHTING_PROPS)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	atmosphere = atm
	savedAtmosphere = if atm then save(atm, ATMOSPHERE_PROPS) else {}
	table.clear(effects)
	watchContainer(Lighting)
	local camera = Workspace.CurrentCamera
	if camera then
		watchContainer(camera)
	end
	local cfg = ChestArena.Lighting
	Lighting.ClockTime = cfg.ClockTime
	Lighting.Brightness = cfg.Brightness
	Lighting.ExposureCompensation = cfg.ExposureCompensation
	Lighting.Ambient = cfg.Ambient
	Lighting.OutdoorAmbient = cfg.OutdoorAmbient
	Lighting.ColorShift_Top = cfg.ColorShiftTop
	Lighting.ColorShift_Bottom = cfg.ColorShiftBottom
	Lighting.FogEnd = cfg.FogEnd
	if atm then
		atm.Density = cfg.AtmosphereDensity
		atm.Haze = cfg.AtmosphereHaze
		atm.Glare = cfg.AtmosphereGlare
		atm.Offset = cfg.AtmosphereOffset
	end
	ownBloom(low)
end

-- Rend l'éclairage du monde. Chaque étape sous pcall : rien ne reste bloqué. Sans effet si rien n'est posé.
function ArenaLight.End()
	if not holding then
		return
	end
	holding = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	local b = bloom
	if b then
		pcall(function()
			b.Enabled = false
			b.Parent = nil
		end)
	end
	restore(Lighting, savedLighting)
	local atm = atmosphere
	if atm and atm.Parent then
		restore(atm, savedAtmosphere)
	end
	for effect, enabled in effects do
		local ok = pcall(function()
			effect.Enabled = enabled
		end)
		if not ok then
			restoreErrors += 1
		end
	end
	table.clear(effects)
	atmosphere = nil
	if restoreErrors > 0 then
		warn(`[ChestArena] éclairage : {restoreErrors} réglage(s) non rendu(s)`)
	end
	local ok, err = pcall(function()
		ArenaLight.Released:Fire()
	end)
	if not ok then
		warn(`[ChestArena] éclairage rendu : {err}`)
	end
end

function ArenaLight.GetDebug(): { [string]: any }
	local count = 0
	for _ in effects do
		count += 1
	end
	return { holding = holding, silenced = count, restoreErrors = restoreErrors }
end

return ArenaLight
