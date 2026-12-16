--!strict
-- ArenaFx : particules de l'ouverture des coffres (DEC-188, 16/12 : le rendu est refait, plus de colonne, d'anneau, d'aurore, de rayons ni de halo) : étincelles de la couleur à chaque palier, éclats de glace à l'ouverture et quand la grotte se brise, neige soufflée pendant la montée, étincelles qui montent du sol pendant que la lumière monte. Propriétaire : lead-luau-developer.
-- Piloté image par image par client/Controllers/ChestArenaController (aucune boucle ici). Tout est créé UNE fois sous
-- l'arène (Fx) puis réutilisé : 4 émetteurs. Budget PS5 et mobile (Art Bible §55.3) : une émission ≤ 60 particules
-- (Config.Particles.maxBurst), neige soufflée ≤ 12 / s, étincelles du sol ≤ 20 / s ; réglages « effets Réduits /
-- Désactivés » et mode performance appliqués par ChestArenaRules.Budget. « Réduire les flashs » : couleurs seulement,
-- jamais de blanc pur ; « Réduire les mouvements » : pas de neige soufflée (le contrôleur ne l'allume pas).
-- Textures : Config/RarityFx.Textures (envoyées par le studio), aucune image d'un autre jeu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
local RarityFx = require(Shared:WaitForChild("Config"):WaitForChild("RarityFx"))

local ArenaScene = require(script.Parent:WaitForChild("ArenaScene"))

type Scene = ArenaScene.Scene

export type Fx = {
	folder: Folder,
	burstPart: BasePart, -- point d'émission des gerbes (déplacé avant chaque émission)
	sparks: ParticleEmitter, -- étincelles de la couleur (étoiles de givre)
	shards: ParticleEmitter, -- éclats de glace qui retombent
	gustPart: BasePart, -- boîte autour du coffre : neige soufflée
	gust: ParticleEmitter,
	risePart: BasePart, -- disque sous le coffre : étincelles qui montent
	rise: ParticleEmitter,
	gustRate: number,
	riseRate: number,
	timeScale: number,
}

local TEX = RarityFx.Textures
local ICE = Color3.fromHex("DDF4FF")
local GUST_MAX = 12
local RISE_MAX = 20

local ArenaFx = {}

local cache: { [Scene]: Fx } = setmetatable({}, { __mode = "k" }) :: any

local function part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function emitter(parent: Instance, name: string, texture: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Rate = 0
	e.Enabled = true
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = parent
	return e
end

local function build(scene: Scene): Fx
	local folder = Instance.new("Folder")
	folder.Name = "ArenaFx"
	local spot: CFrame = scene.markers.ChestSpot
	local burstPart = part({ Name = "Burst", Size = Vector3.new(1, 1, 1), CFrame = spot }, folder)
	-- Étincelles de la couleur : étoiles de givre qui jaillissent puis ralentissent (aucun halo).
	local sparks = emitter(burstPart, "Sparks", TEX.FrostSparkle)
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(6, 14)
	sparks.Drag = 4
	sparks.Acceleration = Vector3.new(0, -3, 0)
	sparks.RotSpeed = NumberRange.new(-180, 180)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.6, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	-- Éclats de glace : partent vite, tombent (gravité), tournent.
	local shards = emitter(burstPart, "Shards", TEX.CrystalShard)
	shards.LightEmission = 0.3
	shards.LightInfluence = 0.6
	shards.Lifetime = NumberRange.new(0.9, 1.6)
	shards.Speed = NumberRange.new(10, 22)
	shards.Drag = 1.5
	shards.Acceleration = Vector3.new(0, -30, 0)
	shards.RotSpeed = NumberRange.new(-360, 360)
	shards.Rotation = NumberRange.new(0, 360)
	shards.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0.25),
	})
	shards.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.8, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	shards.Color = ColorSequence.new(ICE)
	-- Neige soufflée : flocons qui traversent l'image (vent de la droite vers la gauche de l'image).
	local gustPart = part({
		Name = "Gust",
		Size = Vector3.new(26, 10, 14),
		CFrame = spot * CFrame.new(0, 4, 2),
	}, folder)
	local gust = emitter(gustPart, "Gust", TEX.Smoke)
	gust.Shape = Enum.ParticleEmitterShape.Box
	gust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	gust.Enabled = false
	gust.LightEmission = 0.2
	gust.LightInfluence = 0.8
	gust.Lifetime = NumberRange.new(1.4, 2.4)
	gust.Speed = NumberRange.new(0.5, 1.5)
	gust.Acceleration = Vector3.new(14, -1, 0)
	gust.Drag = 0.6
	gust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	gust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	gust.Color = ColorSequence.new(ICE)
	-- Étincelles du sol : montent doucement autour du coffre (lumière qui monte).
	local risePart = part({
		Name = "Rise",
		Size = Vector3.new(9, 0.2, 9),
		CFrame = spot * CFrame.new(0, -1.2, 0),
	}, folder)
	local rise = emitter(risePart, "Rise", TEX.FrostSparkle)
	rise.Shape = Enum.ParticleEmitterShape.Disc
	rise.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	rise.Enabled = false
	rise.EmissionDirection = Enum.NormalId.Top
	rise.SpreadAngle = Vector2.new(8, 8)
	rise.Lifetime = NumberRange.new(1.0, 1.6)
	rise.Speed = NumberRange.new(3, 6)
	rise.Drag = 0.8
	rise.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.5, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	folder.Parent = scene.root
	return {
		folder = folder,
		burstPart = burstPart,
		sparks = sparks,
		shards = shards,
		gustPart = gustPart,
		gust = gust,
		risePart = risePart,
		rise = rise,
		gustRate = 0,
		riseRate = 0,
		timeScale = 1,
	}
end

function ArenaFx.Get(scene: Scene): Fx
	local existing = cache[scene]
	if existing and existing.folder.Parent ~= nil then
		return existing
	end
	local made = build(scene)
	cache[scene] = made
	return made
end

local function emitters(fx: Fx): { ParticleEmitter }
	return { fx.sparks, fx.shards, fx.gust, fx.rise }
end

-- Tout éteint et vidé (début et fin de scène, « Passer », coffre suivant d'un lot).
function ArenaFx.Reset(fx: Fx, _scene: Scene)
	ArenaFx.Gust(fx, ICE, 0)
	ArenaFx.Rise(fx, ICE, 0)
	ArenaFx.SetTimeScale(fx, 1)
	for _, e in emitters(fx) do
		e:Clear()
	end
end

-- Repose les émetteurs autour d'un autre repère (sommet de la séquence C).
function ArenaFx.MoveTo(fx: Fx, spot: CFrame)
	fx.gustPart.CFrame = spot * CFrame.new(0, 4, 2)
	fx.risePart.CFrame = spot * CFrame.new(0, -1.2, 0)
end

-- Étincelles de la couleur en `at` (`count` déjà dans le budget : ChestArenaRules.Budget).
function ArenaFx.Sparks(fx: Fx, at: Vector3, color: Color3, count: number)
	if count <= 0 then
		return
	end
	fx.burstPart.CFrame = CFrame.new(at)
	fx.sparks.Color = ColorSequence.new(color)
	fx.sparks:Emit(math.min(count, ChestArena.Particles.maxBurst))
end

-- Éclats de glace en `at`, teintés d'un peu de couleur (`tint` 0..1).
function ArenaFx.Shards(fx: Fx, at: Vector3, color: Color3, tint: number, count: number)
	if count <= 0 then
		return
	end
	fx.burstPart.CFrame = CFrame.new(at)
	fx.shards.Color = ColorSequence.new(ICE:Lerp(color, math.clamp(tint, 0, 1)))
	fx.shards:Emit(math.min(count, ChestArena.Particles.maxBurst))
end

-- Neige soufflée (particules / s, plafonnée) ; 0 = arrêt. Écrit seulement au changement.
function ArenaFx.Gust(fx: Fx, color: Color3, rate: number)
	local r = math.clamp(math.floor(rate + 0.5), 0, GUST_MAX)
	if r ~= fx.gustRate then
		fx.gustRate = r
		fx.gust.Rate = r
		fx.gust.Enabled = r > 0
	end
	if r > 0 then
		fx.gust.Color = ColorSequence.new(ICE:Lerp(color, 0.25))
	end
end

-- Étincelles qui montent du sol (particules / s, plafonnées) ; 0 = arrêt.
function ArenaFx.Rise(fx: Fx, color: Color3, rate: number)
	local r = math.clamp(math.floor(rate + 0.5), 0, RISE_MAX)
	if r ~= fx.riseRate then
		fx.riseRate = r
		fx.rise.Rate = r
		fx.rise.Enabled = r > 0
	end
	if r > 0 then
		fx.rise.Color = ColorSequence.new(color)
	end
end

-- Vitesse des particules (faux bug : 0 = image figée).
function ArenaFx.SetTimeScale(fx: Fx, k: number)
	local scale = math.clamp(k, 0, 1)
	if scale == fx.timeScale then
		return
	end
	fx.timeScale = scale
	for _, e in emitters(fx) do
		e.TimeScale = scale
	end
end

-- Particules par seconde d'un réglage continu, après effets Réduits / Désactivés et mode performance.
function ArenaFx.RateFor(rate: number, visualEffects: number?, low: boolean?): number
	if visualEffects == 2 then
		return 0
	end
	local p = ChestArena.Particles
	local k = (if visualEffects == 1 then p.reducedFactor else 1) * (if low == true then p.lowFactor else 1)
	return rate * k
end

ArenaFx.Budget = ChestArenaRules.Budget

return ArenaFx
