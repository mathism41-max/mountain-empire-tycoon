--!strict
-- SnowmobileFxController : effets des motoneiges en route côté client (flammes violettes à l'échappement et étincelles d'élan, braises du capot et traînée de lave de la braise, reflet qui balaie la chromée, traînée d'étoiles bleues de l'aurore et dorées du « Pionnier », repère du klaxon d'appel montré aux amis, sons du moteur) ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Exception du créateur à DEC-161 (2026-12-11) ; règle DEC-103 (monde vivant, arcade). Aucune donnée envoyée.
--   Appelé par SnowmobileController sur la COPIE LISSÉE de chaque motoneige en route : Attach à la création de la
--   copie, Detach avant sa destruction ; ce module met à jour les effets à chaque Heartbeat (rien quand aucune copie).
-- - Effet choisi par l'attribut Skin du modèle du serveur (Config/SnowmobileFx.SkinFx). Repères de l'Art s'ils sont
--   posés avec l'habillage 3D (Trail_L/R, Spark_L/R) ; sinon repères de repli (Config/SnowmobileFx.Fallback), sans
--   erreur : la recoloration seule a aussi ses effets.
-- - Capacités : l'attribut AbilityUntil du modèle change quand le serveur accepte une capacité. "Dash" : étincelles
--   aux repères Spark et échappement plus fort pendant l'élan, son d'élan (braise : gerbe de braises au capot et sur
--   la lave, débits et lueur plus forts) ; "MountainCall" : son de klaxon et, pour
--   les AMIS du conducteur (Player:IsFriendsWith sous pcall, en cache ; Studio : tous), un repère doré au-dessus de
--   la motoneige, visible de toute la vallée jusqu'à la fin publiée par le serveur ; le conducteur le voit aussi
--   (confirmation de son appel).
-- - Budget (Art Bible §55.3, PS5 et mobile) : au plus SnowmobileFx.MaxRides motoneiges décorées (les plus proches de
--   la caméra), détail Near / Mid / Off selon la distance ; chaque émetteur est plafonné (débit × durée de vie <=
--   MaxAlivePerEmitter) : au pire 4 × 2 émetteurs × 16 particules vivantes, plus 2 × 10 étincelles par élan ; une
--   seule PointLight par motoneige (chromée ou lueur de la braise, Near). Braise (Mythique, 2026-12-11, recoloration
--   seule) : 2 émetteurs (capot, braises de la traînée) + 1 ruban à plat (lave posée sur la neige, Trail) + 1 lueur.
--   Repères de l'Art s'ils existent un jour (Hood, Lava_L/R, EmberTrail), sinon repli (Config/SnowmobileFx.Fallback).
-- - Confort (Paramètres) : effets visuels réduits (moitié) ou coupés (rien) ; « Réduire les mouvements » : ni
--   particules, ni ruban, ni balayage, repère fixe, lave coupée ; « Réduire les flashs » : ni étincelles ni éclat,
--   repère fixe, lueur de la braise fixe et sans éclat à l'élan, gerbe d'élan réduite de moitié ; lave plus courte en
--   effets réduits ou en mode performance ;
--   mode performance : débits réduits, aucune lumière ; éclairage en mode bas : aucune lumière.
-- - Sons (points d'accroche, Config/SnowmobileFx.Sounds) : démarrage, moteur en boucle (hauteur selon la vitesse),
--   élan, klaxon. Identifiants vides = muet (le créateur choisira, DEC-159). Groupe « MET_Effects » s'il existe.
--
-- API (SnowmobileController) :
--   SnowmobileFxController.Attach(copy: Model, source: Model, fresh: boolean)
--   SnowmobileFxController.Detach(copy: Model)
--   SnowmobileFxController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Snowmobile = require(Shared:WaitForChild("Config"):WaitForChild("Snowmobile"))
local SnowmobileFx = require(Shared:WaitForChild("Config"):WaitForChild("SnowmobileFx"))
local SnowmobileFxRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SnowmobileFxRules"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local LightingController = require(script.Parent:WaitForChild("LightingController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type FxKind = SnowmobileFxRules.FxKind
type Detail = SnowmobileFxRules.Detail

type Entry = {
	copy: Model,
	source: Model,
	fx: FxKind?,
	owner: number,
	carrier: BasePart?,
	created: { Instance }, -- tout ce que ce module a ajouté à la copie (détruit avec elle)
	emitters: { ParticleEmitter }, -- échappement (flammes), étoiles (aurore, Pionnier) ou braises de la traînée (braise)
	sparks: { ParticleEmitter },
	hood: ParticleEmitter?, -- braises du capot (braise)
	ribbon: Trail?, -- ruban d'étoiles (aurore, Pionnier) ou lave posée sur la neige (braise)
	sweep: Attachment?,
	light: PointLight?,
	glint: ParticleEmitter?,
	sweepFrom: Vector3,
	sweepTo: Vector3,
	engine: Sound?,
	dash: Sound?,
	horn: Sound?,
	call: BillboardGui?,
	callScale: UIScale?,
	callUntil: number, -- heure du serveur
	dashUntil: number, -- horloge locale
	lastPos: Vector3?,
	speed: number, -- studs/s (lissée)
	detail: Detail,
	connections: { RBXScriptConnection },
}

local SATTR = ClientContract.SnowmobileAttributes
local FIRE_TEXTURE = "rbxasset://textures/particles/fire_main.dds"
local STAR_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local SPEED_SMOOTH = 8 -- 1/s : lissage de la vitesse mesurée sur la copie

local SnowmobileFxController = {}

local player = Players.LocalPlayer
local entries: { [Model]: Entry } = {}
local friendCache: { [number]: boolean } = {}
local friendPending: { [number]: boolean } = {}
local heartbeat: RBXScriptConnection? = nil
local comfort: SnowmobileFxRules.Comfort =
	{ visualEffects = 0, reduceFlashes = false, reducedMotion = false, perf = false, lowLighting = false }
local comfortAt = 0
local clock = 0
local warnedAt = -math.huge -- une erreur d'effet est signalée au plus toutes les 5 s (jamais à chaque image)

-- ===== Réglages =====

local function readComfort(now: number)
	if now < comfortAt then
		return
	end
	comfortAt = now + 1
	local ok, settings = pcall(SettingsController.Get)
	if ok and typeof(settings) == "table" then
		local s = settings :: any
		local c = if typeof(s.comfort) == "table" then s.comfort else {}
		comfort.visualEffects = if typeof(c.visualEffects) == "number" then c.visualEffects else 0
		comfort.reduceFlashes = c.reduceFlashes == true
		comfort.perf = s.perf == true
	end
	local okMotion, motion = pcall(CinematicController.IsReducedMotion)
	comfort.reducedMotion = okMotion and motion == true
	local okLevel, level = pcall(LightingController.GetLevel)
	comfort.lowLighting = okLevel and level == "Low"
end

-- ===== Construction =====

local function effectsGroup(): SoundGroup?
	local group = SoundService:FindFirstChild("MET_Effects")
	return if group and group:IsA("SoundGroup") then group else nil
end

-- Point d'accroche d'un son : rien n'est créé tant que l'identifiant est vide (muet, sans erreur).
local function newSound(parent: Instance, name: string, spec: SnowmobileFx.SoundSpec, looped: boolean): Sound?
	if spec.id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = spec.id
	sound.Looped = looped
	sound.Volume = spec.volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = SnowmobileFx.SoundRollOff
	sound.SoundGroup = effectsGroup()
	sound.Parent = parent
	return sound
end

local function carrierOf(copy: Model): BasePart?
	local primary = copy.PrimaryPart
	if primary then
		return primary
	end
	local red = copy:FindFirstChild(`{Snowmobile.ModelName}_Red`, true)
	if red and red:IsA("BasePart") then
		return red
	end
	return copy:FindFirstChildWhichIsA("BasePart", true)
end

-- Repère `name` de l'Art (Attachment posé avec l'habillage 3D) ou Attachment de repli au décalage `offset` du pivot.
local function anchorAt(entry: Entry, name: string, offset: Vector3): Attachment?
	local found = entry.copy:FindFirstChild(name, true)
	if found and found:IsA("Attachment") then
		return found
	end
	local carrier = entry.carrier
	if carrier == nil then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = `MET_Fx_{name}`
	attachment.CFrame = carrier.CFrame:ToObjectSpace(entry.copy:GetPivot() * CFrame.new(offset))
	attachment.Parent = carrier
	table.insert(entry.created, attachment)
	return attachment
end

local function sequence(colors: { Color3 }): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, colors[1]),
		ColorSequenceKeypoint.new(0.5, colors[2] or colors[1]),
		ColorSequenceKeypoint.new(1, colors[3] or colors[2] or colors[1]),
	})
end

local function newEmitter(
	parent: Attachment,
	name: string,
	texture: string,
	colors: { Color3 },
	lifetime: NumberRange,
	size: number,
	speed: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Color = sequence(colors)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Lifetime = lifetime
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(speed * 0.7, speed)
	e.SpreadAngle = Vector2.new(12, 12)
	e.EmissionDirection = Enum.NormalId.Back -- arrière de la motoneige (avant vers -Z)
	e.Rate = 0
	e.Parent = parent
	return e
end

local function buildFlames(entry: Entry)
	local f = SnowmobileFx.Flames
	local fb = SnowmobileFx.Fallback
	for index, offset in fb.exhaust do
		local at = anchorAt(entry, if index == 1 then "Exhaust_L" else "Exhaust_R", offset)
		if at then
			local e = newEmitter(at, "MET_FxFlames", FIRE_TEXTURE, f.colors, f.lifetime, f.size, f.speed)
			table.insert(entry.emitters, e)
			table.insert(entry.created, e)
		end
	end
	for index, offset in fb.spark do
		local at = anchorAt(entry, if index == 1 then "Spark_L" else "Spark_R", offset)
		if at then
			local e = newEmitter(at, "MET_FxSparks", STAR_TEXTURE, f.colors, NumberRange.new(0.3, 0.6), 0.35, 14)
			e.SpreadAngle = Vector2.new(35, 35)
			e.Acceleration = Vector3.new(0, -20, 0)
			table.insert(entry.sparks, e)
			table.insert(entry.created, e)
		end
	end
end

-- Braise (Mythique) : braises du capot, lave à plat sur la neige (Trail entre deux repères au ras du sol : le ruban
-- reste posé et refroidit, du jaune au charbon, en se resserrant), braises au-dessus de la lave, lueur orange.
local function buildEmber(entry: Entry)
	local e = SnowmobileFx.Ember
	local fb = SnowmobileFx.Fallback
	local hoodAt = anchorAt(entry, "Hood", fb.hood)
	if hoodAt then
		local hood =
			newEmitter(hoodAt, "MET_FxEmberHood", FIRE_TEXTURE, e.colors, e.hoodLifetime, e.hoodSize, e.hoodRise)
		hood.EmissionDirection = Enum.NormalId.Top
		hood.SpreadAngle = Vector2.new(25, 25)
		hood.Acceleration = Vector3.new(0, 1.5, 0)
		hood.Drag = 1.2
		hood.RotSpeed = NumberRange.new(-60, 60)
		hood.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.6, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		entry.hood = hood
		table.insert(entry.created, hood)
	end
	local emberAt = anchorAt(entry, "EmberTrail", fb.embers)
	if emberAt then
		local embers =
			newEmitter(emberAt, "MET_FxEmberTrail", STAR_TEXTURE, e.colors, e.trailLifetime, e.trailSize, 1.5)
		embers.EmissionDirection = Enum.NormalId.Top
		embers.SpreadAngle = Vector2.new(60, 60)
		embers.Acceleration = Vector3.new(0, 0.8, 0)
		embers.Drag = 2
		table.insert(entry.emitters, embers)
		table.insert(entry.created, embers)
		local glow = Instance.new("PointLight")
		glow.Name = "MET_FxEmberGlow"
		glow.Color = e.colors[2]
		glow.Range = e.glowRange
		glow.Brightness = 0
		glow.Shadows = false
		glow.Enabled = false
		glow.Parent = emberAt
		entry.light = glow
		table.insert(entry.created, glow)
	end
	local pair: { Attachment } = {}
	for index, offset in fb.lava do
		local at = anchorAt(entry, if index == 1 then "Lava_L" else "Lava_R", offset)
		if at then
			table.insert(pair, at)
		end
	end
	if #pair == 2 then
		local lava = Instance.new("Trail")
		lava.Name = "MET_FxLava"
		lava.Attachment0 = pair[1]
		lava.Attachment1 = pair[2]
		lava.FaceCamera = false -- à plat entre les deux bords, posé sur la neige
		lava.Lifetime = e.lavaSeconds
		lava.Color = sequence(e.lavaColors)
		lava.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		lava.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.4) })
		lava.LightEmission = 0 -- additif sur la neige blanche = lave creme (Play 11-12) : couleur pleine
		lava.LightInfluence = 0
		lava.MinLength = 0.2
		lava.Enabled = false
		lava.Parent = pair[1]
		entry.ribbon = lava
		table.insert(entry.created, lava)
	end
end

local function buildStars(entry: Entry, spec: SnowmobileFx.TrailSpec)
	local fb = SnowmobileFx.Fallback
	local pair: { Attachment } = {}
	for index, offset in fb.trail do
		local at = anchorAt(entry, if index == 1 then "Trail_L" else "Trail_R", offset)
		if at then
			table.insert(pair, at)
			local e = newEmitter(at, "MET_FxStars", STAR_TEXTURE, spec.colors, spec.lifetime, spec.size, 2)
			e.Drag = 2
			e.Acceleration = Vector3.new(0, 1.5, 0)
			e.RotSpeed = NumberRange.new(-90, 90)
			e.SpreadAngle = Vector2.new(30, 30)
			table.insert(entry.emitters, e)
			table.insert(entry.created, e)
		end
	end
	if #pair == 2 then
		local ribbon = Instance.new("Trail")
		ribbon.Name = "MET_FxRibbon"
		ribbon.Attachment0 = pair[1]
		ribbon.Attachment1 = pair[2]
		ribbon.Lifetime = spec.ribbonSeconds
		ribbon.Color = sequence(spec.colors)
		ribbon.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		ribbon.LightEmission = 0.7
		ribbon.FaceCamera = true
		ribbon.Enabled = false
		ribbon.Parent = pair[1]
		entry.ribbon = ribbon
		table.insert(entry.created, ribbon)
	end
end

local function buildChrome(entry: Entry)
	local spec = SnowmobileFx.Chrome
	local fb = SnowmobileFx.Fallback
	local at = anchorAt(entry, "MET_ChromeSweep", fb.sweepFrom)
	if at == nil then
		return
	end
	entry.sweep = at
	local light = Instance.new("PointLight")
	light.Name = "MET_FxSweepLight"
	light.Color = spec.color
	light.Range = spec.range
	light.Brightness = 0
	light.Shadows = false
	light.Enabled = false
	light.Parent = at
	entry.light = light
	table.insert(entry.created, light)
	local glint = newEmitter(at, "MET_FxGlint", STAR_TEXTURE, { spec.color }, NumberRange.new(0.25, 0.4), 0.5, 0)
	glint.EmissionDirection = Enum.NormalId.Top
	entry.glint = glint
	table.insert(entry.created, glint)
	local carrier = entry.carrier
	if carrier then
		local pivot = entry.copy:GetPivot()
		entry.sweepFrom = carrier.CFrame:PointToObjectSpace((pivot * CFrame.new(fb.sweepFrom)).Position)
		entry.sweepTo = carrier.CFrame:PointToObjectSpace((pivot * CFrame.new(fb.sweepTo)).Position)
	end
end

-- ===== Klaxon d'appel =====

local function isFriend(owner: number): boolean
	if RunService:IsStudio() then
		return true -- joueurs de test de Studio (comme SnowmobileService.areFriends)
	end
	local cached = friendCache[owner]
	if cached ~= nil then
		return cached
	end
	if not friendPending[owner] then
		friendPending[owner] = true
		task.spawn(function()
			local ok, result = pcall(function(): boolean
				return player:IsFriendsWith(owner)
			end)
			friendPending[owner] = nil
			if ok then
				friendCache[owner] = result == true
			end
		end)
	end
	return false
end

local function buildCall(entry: Entry): BillboardGui?
	local carrier = entry.carrier
	if carrier == nil then
		return nil
	end
	local spec = SnowmobileFx.Call
	local gui = Instance.new("BillboardGui")
	gui.Name = "MET_FxMountainCall"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = spec.maxDistance
	gui.Size = UDim2.fromOffset(spec.sizePx + 120, spec.sizePx + 26)
	gui.StudsOffsetWorldSpace = SnowmobileFx.Fallback.call
	gui.Adornee = carrier
	gui.Enabled = false
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0)
	ring.Position = UDim2.new(0.5, 0, 0, 0)
	ring.Size = UDim2.fromOffset(spec.sizePx, spec.sizePx)
	ring.BackgroundColor3 = spec.color
	ring.BackgroundTransparency = 0.15
	ring.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 3
	stroke.Parent = ring
	local scale = Instance.new("UIScale")
	scale.Name = "Pulse"
	scale.Parent = ring
	local owner = Players:GetPlayerByUserId(entry.owner)
	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, 0)
	label.Size = UDim2.new(1, 0, 0, 22)
	label.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	label.TextSize = 18
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = if owner then owner.DisplayName else ""
	label.Parent = gui
	gui.Parent = carrier
	entry.callScale = scale
	table.insert(entry.created, gui)
	return gui
end

-- ===== Capacités =====

local function playOnce(sound: Sound?)
	if sound then
		sound.TimePosition = 0
		sound:Play()
	end
end

local function onAbility(entry: Entry)
	local untilTime = entry.source:GetAttribute(SATTR.AbilityUntil)
	local kind = entry.source:GetAttribute(SATTR.Ability)
	local serverNow = Workspace:GetServerTimeNow()
	if not SnowmobileFxRules.CallShown(serverNow, untilTime) then
		return
	end
	local remaining = (untilTime :: number) - serverNow
	if kind == "Dash" then
		entry.dashUntil = os.clock() + remaining
		playOnce(entry.dash)
		local count =
			SnowmobileFxRules.DashBurst(entry.fx, entry.detail, SnowmobileFxRules.Allow(entry.detail, comfort))
		if count > 0 then
			-- Flammes : étincelles aux repères Spark ; braise : gerbe au capot et au-dessus de la lave.
			local burst: { ParticleEmitter } = if entry.fx == "Ember" then table.clone(entry.emitters) else entry.sparks
			local hood = entry.hood
			if entry.fx == "Ember" and hood then
				table.insert(burst, hood)
			end
			for _, emitter in burst do
				emitter:Emit(count)
			end
		end
	elseif kind == "MountainCall" then
		entry.callUntil = untilTime :: number
		playOnce(entry.horn) -- le repère suit dans update (amitié lue en arrière-plan si besoin)
	end
end

-- ===== Mise à jour =====

local function setOne(e: ParticleEmitter, rate: number)
	if math.abs(e.Rate - rate) > 0.5 or (rate == 0 and e.Rate ~= 0) then
		e.Rate = rate
	end
end

local function setRate(emitters: { ParticleEmitter }, rate: number)
	for _, e in emitters do
		setOne(e, rate)
	end
end

local function update(entry: Entry, dt: number, detail: Detail)
	entry.detail = detail
	local pos = entry.copy:GetPivot().Position
	local last = entry.lastPos
	entry.lastPos = pos
	if last and dt > 0 then
		local measured = (pos - last).Magnitude / dt
		local k = math.clamp(SPEED_SMOOTH * dt, 0, 1)
		entry.speed += (math.min(measured, Snowmobile.HardMaxSpeed * 1.5) - entry.speed) * k
	end
	local ratio = entry.speed / Snowmobile.HardMaxSpeed
	local allow = SnowmobileFxRules.Allow(detail, comfort)
	local fx = entry.fx
	if fx == "Flames" then
		setRate(entry.emitters, SnowmobileFxRules.FlameRate(ratio, os.clock() < entry.dashUntil, allow.particles))
	elseif fx == "Ember" then
		local dashing = os.clock() < entry.dashUntil
		local hood = entry.hood
		if hood then
			setOne(hood, SnowmobileFxRules.EmberHoodRate(ratio, dashing, allow.particles))
		end
		setRate(
			entry.emitters,
			SnowmobileFxRules.EmberTrailRate(entry.speed, Snowmobile.HardMaxSpeed, dashing, allow.particles)
		)
		local lava = entry.ribbon
		if lava then
			local on, seconds = SnowmobileFxRules.Lava(allow, entry.speed, comfort)
			if on and lava.Lifetime ~= seconds then
				lava.Lifetime = seconds
			end
			if lava.Enabled ~= on then
				lava.Enabled = on
			end
			local emission = if dashing and allow.glints then 0.35 else 0
			if lava.LightEmission ~= emission then
				lava.LightEmission = emission
			end
		end
		local glow = entry.light
		if glow then
			local brightness = SnowmobileFxRules.EmberGlow(clock, dashing, allow, comfort)
			local lit = brightness > 0
			if lit then
				glow.Brightness = brightness
			end
			if glow.Enabled ~= lit then
				glow.Enabled = lit
			end
		end
	elseif fx == "Aurora" or fx == "StarTrail" then
		local spec = if fx == "Aurora" then SnowmobileFx.Aurora else SnowmobileFx.StarTrail
		setRate(entry.emitters, SnowmobileFxRules.StarRate(spec, entry.speed, Snowmobile.HardMaxSpeed, allow.particles))
		local ribbon = entry.ribbon
		if ribbon then
			local on = allow.ribbon and entry.speed >= spec.minSpeed
			if ribbon.Enabled ~= on then
				ribbon.Enabled = on
			end
		end
	elseif fx == "Chrome" then
		local active, x, intensity = SnowmobileFxRules.Sweep(clock)
		local sweep, light = entry.sweep, entry.light
		if sweep and light then
			local lit = active and allow.light and allow.sweep
			if lit then
				sweep.Position = entry.sweepFrom:Lerp(entry.sweepTo, x)
				light.Brightness = SnowmobileFx.Chrome.brightness
					* intensity
					* (if comfort.reduceFlashes then 0.5 else 1)
			end
			if light.Enabled ~= lit then
				light.Enabled = lit
				local glint = entry.glint
				if lit and glint and allow.glints then
					glint:Emit(SnowmobileFx.Chrome.glints)
				end
			end
		end
	end
	-- Moteur : hauteur selon la vitesse, coupé hors de portée.
	local engine = entry.engine
	if engine then
		if detail ~= "Off" then
			engine.PlaybackSpeed = SnowmobileFxRules.EnginePitch(ratio)
			if not engine.IsPlaying then
				engine:Play()
			end
		elseif engine.IsPlaying then
			engine:Stop()
		end
	end
	-- Klaxon d'appel : repère tant que le serveur le dit, pulsation douce sauf réglages de confort.
	local calling = SnowmobileFxRules.CallShown(Workspace:GetServerTimeNow(), entry.callUntil)
	if calling and entry.call == nil and (entry.owner == player.UserId or isFriend(entry.owner)) then
		entry.call = buildCall(entry)
	end
	local call = entry.call
	if call then
		local shown = calling
		if call.Enabled ~= shown then
			call.Enabled = shown
		end
		local pulse = entry.callScale
		if shown and pulse then
			pulse.Scale = SnowmobileFxRules.CallScale(clock, allow.pulse)
		end
	end
end

local function step(dt: number)
	clock += dt
	local now = os.clock()
	readComfort(now)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local list: { Entry } = {}
	local distances: { number } = {}
	for copy, entry in entries do
		if copy.Parent == nil then
			continue
		end
		table.insert(list, entry)
		table.insert(distances, (copy:GetPivot().Position - eye).Magnitude)
	end
	local chosen: { [number]: boolean } = {}
	for _, index in SnowmobileFxRules.Nearest(distances, SnowmobileFx.MaxRides) do
		chosen[index] = true
	end
	for index, entry in list do
		local detail: Detail = if chosen[index] then SnowmobileFxRules.Detail(distances[index]) else "Off"
		local ok, err = pcall(update, entry, dt, detail)
		if not ok and now - warnedAt >= 5 then
			warnedAt = now
			warn(`[SnowmobileFx] {err}`)
		end
	end
end

local function updateBinding()
	local wanted = next(entries) ~= nil
	if wanted and heartbeat == nil then
		heartbeat = RunService.Heartbeat:Connect(step)
	elseif not wanted and heartbeat ~= nil then
		(heartbeat :: RBXScriptConnection):Disconnect()
		heartbeat = nil
	end
end

-- ===== API =====

function SnowmobileFxController.Attach(copy: Model, source: Model, fresh: boolean)
	if entries[copy] ~= nil then
		return
	end
	local owner = source:GetAttribute(SATTR.OwnerUserId)
	local entry: Entry = {
		copy = copy,
		source = source,
		fx = SnowmobileFxRules.FxOf(source:GetAttribute(SATTR.Skin)),
		owner = if typeof(owner) == "number" then owner else 0,
		carrier = carrierOf(copy),
		created = {},
		emitters = {},
		sparks = {},
		hood = nil,
		ribbon = nil,
		sweep = nil,
		light = nil,
		glint = nil,
		sweepFrom = Vector3.zero,
		sweepTo = Vector3.zero,
		engine = nil,
		dash = nil,
		horn = nil,
		call = nil,
		callScale = nil,
		callUntil = 0,
		dashUntil = 0,
		lastPos = nil,
		speed = 0,
		detail = "Off",
		connections = {},
	}
	local fx = entry.fx
	if fx == "Flames" then
		buildFlames(entry)
	elseif fx == "Chrome" then
		buildChrome(entry)
	elseif fx == "Ember" then
		buildEmber(entry)
	elseif fx == "Aurora" then
		buildStars(entry, SnowmobileFx.Aurora)
	elseif fx == "StarTrail" then
		buildStars(entry, SnowmobileFx.StarTrail)
	end
	local carrier = entry.carrier
	if carrier then
		local hook = Instance.new("Attachment")
		hook.Name = "MET_SnowmobileSound"
		hook.Parent = carrier
		table.insert(entry.created, hook)
		local sounds = SnowmobileFx.Sounds
		entry.engine = newSound(hook, "MET_SnowmobileEngine", sounds.Engine, true)
		entry.dash = newSound(hook, "MET_SnowmobileDash", sounds.Dash, false)
		entry.horn = newSound(hook, "MET_SnowmobileHorn", sounds.Horn, false)
		if fresh then
			playOnce(newSound(hook, "MET_SnowmobileStart", sounds.Start, false))
		end
	end
	table.insert(
		entry.connections,
		source:GetAttributeChangedSignal(SATTR.AbilityUntil):Connect(function()
			onAbility(entry)
		end)
	)
	entries[copy] = entry
	if entry.owner ~= player.UserId and entry.owner > 0 then
		isFriend(entry.owner) -- amitié lue d'avance (klaxon d'appel)
	end
	onAbility(entry) -- copie créée pendant un appel ou un élan en cours (diffusion)
	updateBinding()
end

function SnowmobileFxController.Detach(copy: Model)
	local entry = entries[copy]
	if entry == nil then
		return
	end
	entries[copy] = nil
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	for _, instance in entry.created do
		instance:Destroy()
	end
	updateBinding()
end

function SnowmobileFxController.GetDebug(): { [string]: any }
	local rides, near, emitters = 0, 0, 0
	for _, entry in entries do
		rides += 1
		if entry.detail == "Near" then
			near += 1
		end
		emitters += #entry.emitters + #entry.sparks + (if entry.hood then 1 else 0)
	end
	return {
		rides = rides,
		near = near,
		emitters = emitters,
		visualEffects = comfort.visualEffects,
		reducedMotion = comfort.reducedMotion,
		reduceFlashes = comfort.reduceFlashes,
		perf = comfort.perf,
	}
end

function SnowmobileFxController.Init() end

function SnowmobileFxController.Start()
	Players.PlayerRemoving:Connect(function(leaving: Player)
		friendCache[leaving.UserId] = nil
	end)
	-- Diagnostic lisible dans l'Explorer du client en Play (attributs de ce module, une fois par seconde).
	task.spawn(function()
		while true do
			task.wait(1)
			if next(entries) ~= nil then
				local info = SnowmobileFxController.GetDebug()
				script:SetAttribute("FxRides", info.rides)
				script:SetAttribute("FxNear", info.near)
				script:SetAttribute("FxEmitters", info.emitters)
			end
		end
	end)
end

return SnowmobileFxController
