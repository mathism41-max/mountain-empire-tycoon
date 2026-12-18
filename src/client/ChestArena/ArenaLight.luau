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
-- - Relecture QA 2, S3-14 : un effet déjà éteint par l'arène ne signale pas une écriture `false` d'un autre module.
--   Les modules qui allument OU éteignent un effet du monde passent par ArenaLight.WriteEffect (ImageGradeController) :
--   pendant la scène, le souhait est noté et rendu à la sortie (ChestArenaRules.EffectWrite). Un module qui écrirait
--   `Enabled = false` directement pendant la scène serait rallumé à la sortie : le faire passer par WriteEffect.
-- - Relecture QA 2, S3-15 : le Bloom propre (gardé d'une scène à l'autre) est recréé s'il a été détruit (caméra
--   remplacée pendant une scène) : son affectation est protégée, l'arène ne reste jamais bloquée en erreur.
-- Aucune boucle par image : tout est posé une fois, les rallumages sont suivis par événement.
--
-- DEC-188 (16/12) : pendant la scène, la couleur du palier gagne l'ambiance (SetCave : la couleur domine l'écran, noir
-- autour pendant la tension) ; séquence C : éclairage du sommet au-dessus des nuages (SetSky). End rend tout pareil.
--
-- API : ArenaLight.Begin(low: boolean) ; ArenaLight.End() ; ArenaLight.IsHolding(): boolean ;
--       ArenaLight.SetCave(color: Color3, tint: number, level: number, fill: number?) ; ArenaLight.SetSky(on: boolean) ;
--       ArenaLight.WriteEffect(effect: PostEffect, enabled: boolean)  -- écriture d'Enabled respectée pendant la scène
--       ArenaLight.Released: Signal<()> ; ArenaLight.GetDebug(): { [string]: any }

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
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
local sky = false
local caveKey = ""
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

local function newBloom(): BloomEffect
	local made = Instance.new("BloomEffect")
	made.Name = `{OWN_PREFIX}Bloom`
	bloom = made
	return made
end

-- Réglages et place du Bloom propre ; faux si l'objet ne les accepte plus (détruit : Parent verrouillé).
local function setupBloom(b: BloomEffect, low: boolean): boolean
	local cfg = ChestArena.Lighting
	local ok = pcall(function()
		b.Intensity = cfg.BloomIntensity
		b.Size = cfg.BloomSize
		b.Threshold = cfg.BloomThreshold
		b.Enabled = not low
		-- Sous la caméra (comme l'étalonnage de ArenaScene) : jamais trouvé par un FindFirstChildOfClass("BloomEffect")
		-- de Lighting (LightingController, filtre d'image).
		b.Parent = Workspace.CurrentCamera or Lighting
	end)
	return ok
end

local function ownBloom(low: boolean)
	local effect = bloom or newBloom()
	if not setupBloom(effect, low) then
		-- QA 2, S3-15 : Bloom détruit avec une ancienne caméra : un neuf (un seul nouvel essai, sans erreur).
		pcall(function()
			effect:Destroy()
		end)
		if not setupBloom(newBloom(), low) then
			warn("[ChestArena] Bloom de la grotte impossible à poser : scène sans Bloom")
		end
	end
end

-- Écriture de `Enabled` d'un effet d'image du monde, respectée pendant l'arène (QA 2, S3-14) : souhait noté et rendu à
-- la sortie (allumer OU éteindre) ; hors scène, écriture directe.
function ArenaLight.WriteEffect(effect: PostEffect, enabled: boolean)
	local verdict = ChestArenaRules.EffectWrite(holding, effects[effect] ~= nil, isOwn(effect))
	if verdict == "Write" then
		effect.Enabled = enabled
		return
	end
	if verdict == "SilenceRecord" then
		silence(effect)
	end
	effects[effect] = enabled == true
end

function ArenaLight.IsHolding(): boolean
	return holding
end

-- Éclairage de la grotte (Config.ChestArena.Lighting), sans teinte de palier.
local function caveLighting()
	sky = false
	caveKey = ""
	local cfg = ChestArena.Lighting
	Lighting.ClockTime = cfg.ClockTime
	Lighting.Brightness = cfg.Brightness
	Lighting.ExposureCompensation = cfg.ExposureCompensation
	Lighting.Ambient = cfg.Ambient
	Lighting.OutdoorAmbient = cfg.OutdoorAmbient
	Lighting.ColorShift_Top = cfg.ColorShiftTop
	Lighting.ColorShift_Bottom = cfg.ColorShiftBottom
	Lighting.FogEnd = cfg.FogEnd
	local atm = atmosphere
	if atm and atm.Parent then
		local saved = savedAtmosphere
		pcall(function()
			atm.Density = cfg.AtmosphereDensity
			atm.Haze = cfg.AtmosphereHaze
			atm.Glare = cfg.AtmosphereGlare
			atm.Offset = cfg.AtmosphereOffset
			-- Couleurs du monde (la brume est nulle dans la grotte) : celles notées à l'entrée.
			if saved.Color ~= nil then
				atm.Color = saved.Color
			end
			if saved.Decay ~= nil then
				atm.Decay = saved.Decay
			end
		end)
	end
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
	caveLighting()
	ownBloom(low)
end

-- Couleur du palier dans l'ambiance de la grotte : `tint` 0..1 (part de la couleur), `level` 0..1 (lumière : noir
-- autour à 0). Écrit seulement au changement ; sans effet hors scène ou au sommet.
-- `fill` 0..1 : avant le 1er palier, lumière d'ambiance qui ne dépend d'aucune lampe (2026-12-18 : en arrivant dans la
-- grotte, les lampes mettent 2 à 3 s à s'afficher ; le coffre tombait dans le noir).
function ArenaLight.SetCave(color: Color3, tint: number, level: number, fill: number?)
	if not holding or sky then
		return
	end
	local k = math.clamp(math.floor(tint * 100 + 0.5) / 100, 0, 1)
	local l = math.clamp(math.floor(level * 100 + 0.5) / 100, 0, 1)
	local f = math.clamp(math.floor((fill or 0) * 20 + 0.5) / 20, 0, 1)
	local key = `{color:ToHex()}|{k}|{l}|{f}`
	if key == caveKey then
		return
	end
	caveKey = key
	local cfg = ChestArena.Lighting
	local dark = 0.35 + 0.65 * l
	local function scaled(c: Color3): Color3
		return Color3.new(c.R * dark, c.G * dark, c.B * dark)
	end
	Lighting.Ambient = scaled(cfg.Ambient:Lerp(color, k)):Lerp(cfg.StartAmbient, f)
	Lighting.OutdoorAmbient = scaled(cfg.OutdoorAmbient:Lerp(color, k)):Lerp(cfg.StartAmbient, f)
	Lighting.ColorShift_Top = cfg.ColorShiftTop:Lerp(color, k)
	Lighting.ExposureCompensation = (cfg.ExposureCompensation - 0.5 * (1 - l)) * (1 - 0.7 * f)
end

-- Éclairage du sommet au-dessus des nuages (séquence C) ou retour à celui de la grotte. Sans effet hors scène.
function ArenaLight.SetSky(on: boolean)
	if not holding or sky == on then
		return
	end
	if not on then
		caveLighting()
		return
	end
	sky = true
	local cfg = ChestArena.Sky
	Lighting.ClockTime = cfg.ClockTime
	Lighting.Brightness = cfg.Brightness
	Lighting.ExposureCompensation = cfg.ExposureCompensation
	Lighting.Ambient = cfg.Ambient
	Lighting.OutdoorAmbient = cfg.OutdoorAmbient
	Lighting.ColorShift_Top = cfg.ColorShiftTop
	Lighting.ColorShift_Bottom = cfg.ColorShiftBottom
	Lighting.FogEnd = cfg.FogEnd
	local atm = atmosphere
	if atm and atm.Parent then
		pcall(function()
			atm.Density = cfg.AtmosphereDensity
			atm.Haze = cfg.AtmosphereHaze
			atm.Glare = cfg.AtmosphereGlare
			atm.Offset = cfg.AtmosphereOffset
			atm.Color = cfg.AtmosphereColor
			atm.Decay = cfg.AtmosphereDecay
		end)
	end
end

-- Scénario Divin (18/12) : au sommet, `sunrise` 0 (avant l'aube) -> 1 (matin de Config.Sky), puis `night` 0 -> 1 (nuit
-- d'aurore). Écrit seulement au changement ; sans effet hors du sommet. End et SetSky(false) rendent tout pareil.
function ArenaLight.SetSkyBlend(sunrise: number, night: number)
	if not holding or not sky then
		return
	end
	local s = math.clamp(math.floor(sunrise * 100 + 0.5) / 100, 0, 1)
	local n = math.clamp(math.floor(night * 100 + 0.5) / 100, 0, 1)
	local key = `sky|{s}|{n}`
	if key == caveKey then
		return
	end
	caveKey = key
	local cfg = ChestArena.Sky
	local alt = ChestArena.SkyStory
	local day = alt.DawnClock + (cfg.ClockTime - alt.DawnClock) * s
	local light = 0.55 + 0.45 * s
	Lighting.ClockTime = day + (alt.NightClock - day) * n
	Lighting.Brightness = cfg.Brightness * light + (alt.NightBrightness - cfg.Brightness * light) * n
	Lighting.Ambient = cfg.Ambient:Lerp(alt.NightAmbient, n)
	Lighting.OutdoorAmbient = cfg.OutdoorAmbient:Lerp(alt.DawnAmbient, 1 - s):Lerp(alt.NightAmbient, n)
	Lighting.ColorShift_Top = cfg.ColorShiftTop:Lerp(alt.NightAmbient, n)
	local atm = atmosphere
	if atm and atm.Parent then
		pcall(function()
			atm.Color = cfg.AtmosphereColor:Lerp(alt.NightHaze, n)
			atm.Decay = cfg.AtmosphereDecay:Lerp(alt.NightHaze, n)
			atm.Haze = cfg.AtmosphereHaze * (1 - 0.7 * n)
			atm.Density = cfg.AtmosphereDensity * (1 - 0.35 * n)
			atm.Glare = cfg.AtmosphereGlare * (1 - n)
		end)
	end
end

-- Rend l'éclairage du monde. Chaque étape sous pcall : rien ne reste bloqué. Sans effet si rien n'est posé.
function ArenaLight.End()
	if not holding then
		return
	end
	holding = false
	sky = false
	caveKey = ""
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
	return { holding = holding, sky = sky, silenced = count, restoreErrors = restoreErrors }
end

return ArenaLight
