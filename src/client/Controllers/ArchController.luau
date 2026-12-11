--!strict
-- ArchController : affichage de l'arche à niveaux du nouveau début (lot 2, DEC-139, plan précis §5.1) : couches montrées selon les pastilles achetées, lanternes et lumières de nuit, scène de croissance à l'achat, petits mouvements ; feu de camp et couche « Decor » de l'abri de l'arrêt. Propriétaire : lead-luau-developer.
--
-- AFFICHAGE SEULEMENT, CLIENT SEULEMENT : aucune Remote, rien de sauvegardé. Source unique : l'attribut Steps du
-- modèle WelcomeSign (pastilles des lignes Ads / Transport / Partners, écrit par le serveur, Services/CounterService),
-- lu par Utilities/ArchRules. Le serveur pose l'arche (attribut NewStartArch) et décide seul de la collision du panneau
-- « Forfait famille » ; ici, seule la Transparency des pièces de couche change (aucune n'a de collision).
-- Toutes les vallées : couches et lueurs (léger, au changement seulement). Lumières (PointLight / SpotLight) : 8 au
-- plus par arche (Config/NewStart.ArchLights), allumées la nuit (LightingController.LightAllowed) et à moins de
-- LIGHT_CUT_STUDS de la caméra. Mouvements (Flicker, Twinkle) : arche proche seulement, 20 fois par seconde au plus.
-- « Réduire les mouvements » : couches posées d'un coup (pas de fondu ni de nuage), aucun mouvement, pas de neige ni
-- de flammes animées (lumières fixes).
-- Non fait (à l'Art ou à ui-ux, voir le rapport du lot 2) : ondulation des drapeaux (Sway : les 2 drapeaux sont une
-- seule MeshPart), images de l'affiche et du panneau (SurfaceGui), radio du haut-parleur (son à importer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local ArchRules = require(Utilities:WaitForChild("ArchRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local NewStart = require(Config:WaitForChild("NewStart"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local NewStartTypes = require(Shared:WaitForChild("Types"):WaitForChild("NewStart"))
local World = require(Config:WaitForChild("World"))

local LightingController = require(script.Parent:WaitForChild("LightingController"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))

local BATTR = ClientContract.BuildingAttributes
local MODEL = NewStart.ArchModel
local SIGN_NAME = "WelcomeSign"
local ARCH_ATTR = "NewStartArch"
local PLAZA_NAME = "NewStartPlaza"
local SCAN_SECONDS = 1
local MOTION_SECONDS = 1 / 20
local LIGHT_CUT_STUDS = 220
local MOTION_STUDS = 160
local WARM = Color3.fromHex("FFB65C")
local DARK = Color3.fromHex("3A2E22")
local TWINKLE_LAYERS = { "Garlands", "DecoratedFirs" }

type ArchLayer = NewStartTypes.ArchLayer
type LayerParts = { [string]: { BasePart } }
type ArchLight = { spec: NewStartTypes.ArchLight, light: Light, base: number }
type Arch = {
	model: Model,
	shelter: Model?,
	parts: LayerParts,
	glass: { BasePart },
	lights: { ArchLight },
	shown: { [string]: boolean },
	fading: { [BasePart]: Tween },
	snow: ParticleEmitter?,
	steps: string?,
	first: boolean,
}
type Campfire = { model: Model, flames: ParticleEmitter?, smoke: ParticleEmitter? }

local ArchController = {}

local arches: { [Instance]: Arch } = {} -- clé : vallée
local campfires: { [Instance]: Campfire } = {}
local scanAt = 0
local motionAt = 0

local function reducedMotion(): boolean
	local ok, options = pcall(Feedback.VisualOptions)
	if ok and typeof(options) == "table" and options.reducedMotion then
		return true
	end
	return Components.reducedMotion()
end

local function cameraPosition(): Vector3?
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end

local function findMarker(root: Instance?, name: string): Attachment?
	if root == nil then
		return nil
	end
	for _, host in root:GetDescendants() do
		if host.Name == "Markers" and host:IsA("BasePart") then
			local found = host:FindFirstChild(name)
			if found and found:IsA("Attachment") then
				return found
			end
		end
	end
	return nil
end

-- ===== Construction de l'état d'une arche =====

local LAYERS = ArchRules.AllLayers()

local function addPart(parts: LayerParts, layer: string, part: BasePart)
	local list = parts[layer]
	if list == nil then
		list = {}
		parts[layer] = list
	end
	table.insert(list, part)
end

local function collectParts(model: Model, shelter: Model?): (LayerParts, { BasePart })
	local parts: LayerParts = {}
	local glass: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant.Name == MODEL.glassPart then
				table.insert(glass, descendant)
			else
				local layer = ArchRules.PartLayer(descendant.Name, MODEL.partPrefix, LAYERS)
				if layer and layer ~= "Case9" then
					addPart(parts, layer, descendant)
				end
			end
		end
	end
	if shelter then
		for _, descendant in shelter:GetDescendants() do
			if
				descendant:IsA("BasePart")
				and string.sub(descendant.Name, 1, #MODEL.shelterDecorPrefix) == MODEL.shelterDecorPrefix
			then
				addPart(parts, "StopShelter", descendant)
			end
		end
	end
	return parts, glass
end

local function makeLights(model: Model, shelter: Model?): { ArchLight }
	local out: { ArchLight } = {}
	for _, spec in NewStart.ArchLights do
		if #out >= NewStart.Arch.maxLights then
			break
		end
		local marker = findMarker(if spec.inShelter then shelter else model, spec.marker)
		if marker then
			local light: Light
			if spec.kind == "Spot" then
				local spot = Instance.new("SpotLight")
				spot.Face = Enum.NormalId.Top
				spot.Angle = 70
				light = spot
			else
				light = Instance.new("PointLight")
			end
			light.Name = `MET_Arch_{spec.layer}`
			light.Color = WARM
			light.Range = spec.range
			light.Brightness = spec.brightness
			light.Shadows = false
			light.Enabled = false
			light.Parent = marker
			table.insert(out, { spec = spec, light = light, base = spec.brightness })
		end
	end
	return out
end

local function plazaModel(station: Instance, id: string): Model?
	local plaza = station:FindFirstChild(PLAZA_NAME)
	local found = if plaza then plaza:FindFirstChild(id) else nil
	return if found and found:IsA("Model") then found else nil
end

local function release(valley: Instance)
	local arch = arches[valley]
	arches[valley] = nil
	if arch == nil then
		return
	end
	for _, tween in arch.fading do
		tween:Cancel()
	end
	for _, entry in arch.lights do
		entry.light:Destroy()
	end
	if arch.snow then
		arch.snow:Destroy()
	end
end

-- ===== Couches =====

local function growPuff(parts: { BasePart })
	local first = parts[1]
	if first == nil then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "MET_ArchGrow"
	attachment.Parent = first
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromHex("F4F7FB"))
	puff.Transparency = NumberSequence.new(0.35, 1)
	puff.Size = NumberSequence.new(1.5, 3.5)
	puff.Lifetime = NumberRange.new(0.8, 1.4)
	puff.Speed = NumberRange.new(2, 5)
	puff.SpreadAngle = Vector2.new(180, 180)
	puff.Rate = 0
	puff.Parent = attachment
	puff:Emit(12)
	task.delay(2, function()
		attachment:Destroy()
	end)
end

local function setLayer(arch: Arch, layer: string, on: boolean, animate: boolean)
	local parts = arch.parts[layer] or {}
	local target = if on then 0 else 1
	for _, part in parts do
		local running = arch.fading[part]
		if running then
			running:Cancel()
			arch.fading[part] = nil
		end
		if animate and on then
			part.Transparency = 1
			local tween = TweenService:Create(part, TweenInfo.new(MODEL.growSeconds, Enum.EasingStyle.Sine), {
				Transparency = 0,
			})
			arch.fading[part] = tween
			tween.Completed:Once(function()
				if arch.fading[part] == tween then
					arch.fading[part] = nil
				end
			end)
			tween:Play()
		else
			part.Transparency = target
		end
	end
	if animate and on then
		growPuff(parts)
	end
end

local function setLanterns(arch: Arch, on: boolean)
	for _, part in arch.glass do
		local value = part:GetAttribute("GlowColor")
		local color = if typeof(value) == "Color3" then value else WARM
		LightingController.SetGlow(part, on, {
			onColor = color,
			offColor = DARK,
			offMaterial = Enum.Material.SmoothPlastic,
			dayMix = 0.2,
			group = arch.model:GetPivot().Position,
		})
	end
end

local function setSnow(arch: Arch, on: boolean)
	if on and arch.snow == nil then
		local marker = findMarker(arch.model, "SnowFx")
		if marker == nil then
			return
		end
		local snow = Instance.new("ParticleEmitter")
		snow.Name = "MET_ArchSnow"
		snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		snow.Color = ColorSequence.new(Color3.fromHex("F4F7FB"))
		snow.LightEmission = 0.4
		snow.Size = NumberSequence.new(0.25)
		snow.Lifetime = NumberRange.new(6, 9)
		snow.Speed = NumberRange.new(1, 2)
		snow.Acceleration = Vector3.new(0, -1, 0)
		snow.SpreadAngle = Vector2.new(70, 70)
		snow.EmissionDirection = Enum.NormalId.Bottom
		snow.Rate = 6
		snow.Parent = marker
		arch.snow = snow
	elseif not on and arch.snow then
		arch.snow:Destroy()
		arch.snow = nil
	end
end

local function syncLayers(arch: Arch)
	local steps = arch.model:GetAttribute(BATTR.Steps)
	local text = if typeof(steps) == "string" then steps else ""
	if text == arch.steps and not arch.first then
		return
	end
	arch.steps = text
	local layers = ArchRules.Layers(ArchRules.ParseSteps(text))
	local animate = not arch.first and not reducedMotion()
	for _, layer in LAYERS do
		local on = layers[layer :: ArchLayer] == true
		if layer ~= "Case9" and (arch.first or arch.shown[layer] ~= on) then
			setLayer(arch, layer, on, animate and on and arch.shown[layer] ~= true)
			arch.shown[layer] = on
		end
	end
	setLanterns(arch, arch.shown.PillarLanterns == true)
	setSnow(arch, arch.shown.NightGlow == true and not reducedMotion())
	arch.first = false
end

local function register(valley: Instance, model: Model, station: Instance)
	local shelter = plazaModel(station, "Shelter")
	local parts, glass = collectParts(model, shelter)
	local arch: Arch = {
		model = model,
		shelter = shelter,
		parts = parts,
		glass = glass,
		lights = makeLights(model, shelter),
		shown = {},
		fading = {},
		snow = nil,
		steps = nil,
		first = true,
	}
	arches[valley] = arch
	syncLayers(arch)
end

-- ===== Feu de camp de la place (DEC-103 : flammes et fumée, client seulement) =====

local function syncCampfire(valley: Instance, station: Instance)
	local model = plazaModel(station, "Campfire")
	local entry = campfires[valley]
	if entry and entry.model ~= model then
		if entry.flames then
			entry.flames:Destroy()
		end
		if entry.smoke then
			entry.smoke:Destroy()
		end
		campfires[valley] = nil
		entry = nil
	end
	if model == nil or entry ~= nil then
		return
	end
	local created: Campfire = { model = model }
	local fire = findMarker(model, "Fire")
	if fire then
		local flames = Instance.new("ParticleEmitter")
		flames.Name = "MET_CampfireFlames"
		flames.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		flames.Color = ColorSequence.new(Color3.fromHex("FFB65C"), Color3.fromHex("FF6A2A"))
		flames.LightEmission = 1
		flames.Size = NumberSequence.new(1.2, 0.2)
		flames.Lifetime = NumberRange.new(0.4, 0.8)
		flames.Speed = NumberRange.new(3, 5)
		flames.SpreadAngle = Vector2.new(12, 12)
		flames.EmissionDirection = Enum.NormalId.Top
		flames.Rate = 14
		flames.Parent = fire
		created.flames = flames
	end
	local smokeMarker = findMarker(model, "Smoke_1")
	if smokeMarker then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "MET_CampfireSmoke"
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromHex("C9CDD2"))
		smoke.Transparency = NumberSequence.new(0.6, 1)
		smoke.Size = NumberSequence.new(1, 4)
		smoke.Lifetime = NumberRange.new(3, 5)
		smoke.Speed = NumberRange.new(1.5, 2.5)
		smoke.SpreadAngle = Vector2.new(10, 10)
		smoke.EmissionDirection = Enum.NormalId.Top
		smoke.Rate = 2
		smoke.Parent = smokeMarker
		created.smoke = smoke
	end
	campfires[valley] = created
end

-- ===== Contrôle périodique et mouvements =====

local function valleys(): { Instance }
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:GetChildren() else {}
end

local function scan()
	local on = NewStartLayout.IsOn()
	local seen: { [Instance]: boolean } = {}
	if on then
		for _, valley in valleys() do
			local station = valley:FindFirstChild(World.StationName)
			local sign = if station then station:FindFirstChild(SIGN_NAME) else nil
			if station and sign and sign:IsA("Model") and sign:GetAttribute(ARCH_ATTR) == true then
				seen[valley] = true
				local arch = arches[valley]
				local shelter = plazaModel(station, "Shelter")
				if arch == nil or arch.model ~= sign or arch.shelter ~= shelter then
					release(valley)
					register(valley, sign, station)
				else
					syncLayers(arch)
				end
				syncCampfire(valley, station)
			end
		end
	end
	for valley in arches do
		if not seen[valley] then
			release(valley)
		end
	end
	for valley, entry in campfires do
		if not seen[valley] or entry.model.Parent == nil then
			campfires[valley] = nil
		end
	end
end

local function noise(t: number, seed: number): number
	return math.noise(t * 2.3, seed * 0.37, 0.5) -- -1..1 (environ -0,5..0,5)
end

local function motion(now: number)
	local eye = cameraPosition()
	local still = reducedMotion()
	for _, arch in arches do
		local at = arch.model:GetPivot().Position
		local distance = if eye then (eye - at).Magnitude else math.huge
		local lit = LightingController.LightAllowed(at, at)
		-- Lumières : couche montrée, nuit, pas trop loin (8 au plus par arche, Config/NewStart.ArchLights).
		for index, entry in arch.lights do
			local wanted = lit and arch.shown[entry.spec.layer] == true and distance <= LIGHT_CUT_STUDS
			if entry.light.Enabled ~= wanted then
				entry.light.Enabled = wanted
			end
			if wanted then
				local flicker = arch.shown[entry.spec.layer]
					and entry.spec.layer == "PillarLanterns"
					and not still
					and distance <= MOTION_STUDS
				entry.light.Brightness = if flicker
					then entry.base * (0.88 + 0.24 * (noise(now, index) + 0.5))
					else entry.base
			end
		end
		-- Scintillement des guirlandes et des sapins décorés (Transparency 0 à 0,15), proche et la nuit seulement.
		local twinkle = not still and lit and distance <= MOTION_STUDS
		for _, layer in TWINKLE_LAYERS do
			if arch.shown[layer] then
				for index, part in arch.parts[layer] or {} do
					if arch.fading[part] == nil then
						local value = if twinkle
							then math.clamp(0.075 + 0.15 * noise(now * 1.7, index + 11), 0, 0.15)
							else 0
						if math.abs(part.Transparency - value) > 0.01 then
							part.Transparency = value
						end
					end
				end
			end
		end
		if arch.snow then
			arch.snow.Enabled = lit and not still
		end
	end
	for _, entry in campfires do
		local near = eye ~= nil and (eye - entry.model:GetPivot().Position).Magnitude <= LIGHT_CUT_STUDS
		if entry.flames then
			entry.flames.Enabled = near and not still
		end
		if entry.smoke then
			entry.smoke.Enabled = near and not still
		end
	end
end

local function step()
	local now = os.clock()
	if now >= scanAt then
		scanAt = now + SCAN_SECONDS
		scan()
	end
	if now >= motionAt and next(arches) ~= nil then
		motionAt = now + MOTION_SECONDS
		motion(now)
	end
end

-- Diagnostic Studio (Edit/Play) : état de l'arche de la vallée du joueur (couches montrées, lumières allumées).
function ArchController.GetDebug(): { [string]: any }
	local out: { [string]: any } = {}
	local index = Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.ValleyIndex)
	for valley, arch in arches do
		local layers: { string } = {}
		for layer, on in arch.shown do
			if on then
				table.insert(layers, layer)
			end
		end
		table.sort(layers)
		local lit = 0
		for _, entry in arch.lights do
			if entry.light.Enabled then
				lit += 1
			end
		end
		out[valley.Name] = {
			own = valley.Name == `{World.ValleyPrefix}{index}`,
			steps = arch.steps,
			layers = table.concat(layers, ","),
			lights = `{lit}/{#arch.lights}`,
			glass = #arch.glass,
		}
	end
	return out
end

function ArchController.Init() end

function ArchController.Start()
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn(`[Arch] {err}`)
			scanAt = os.clock() + 5 -- pas d'avertissement à chaque image
			motionAt = scanAt
		end
	end)
end

return ArchController
