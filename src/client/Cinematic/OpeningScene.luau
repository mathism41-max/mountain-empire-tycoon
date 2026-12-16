--!strict
-- OpeningScene : scène de l'ouverture (21 s, et sa version courte de 10 s) : sujets (Émile, siège du vieux télésiège, sommet, rencontre avec Marcel, plaque et cabane du montage, avatar), accessoires locaux et leur jeu image par image (nuit, rideau, Lueur, matin, lettre, montage « demain », vallée animée, empreintes, lanterne, texte de la plaque). Propriétaire : lead-luau-developer.
--
-- Plan validé par le créateur après son 1er test PS5 (2026-12-07) ; temps : Config/CinematicShots.Opening.beats
-- (OpeningShort : mêmes noms, les repères absents ne se jouent jamais).
-- Tout est LOCAL (Props) ; le vrai personnage n'est jamais déplacé : au plan 5 une COPIE locale de l'avatar arrive
-- (animations de marche et d'attente du personnage, Props.Animate) jusqu'à ses pieds, le vrai étant seulement masqué
-- localement (LocalTransparencyModifier) pendant ce plan. Vraies pièces masquées ou déplacées localement et rendues :
-- rideau de la gare (plan 1), siège du vieux télésiège (balancé au plan 2, il repart au plan 6d), plaques et aperçus
-- du joueur avec leurs prix (jusqu'au retour au présent).
-- Montage « demain » (plan 6) : joué sur la place de la cabane de location (ValleyTemplate.Emplacements.Rental_A) :
-- plaque-accessoire qui s'enfonce, cabane qui sort de la neige, skieurs qui arrivent, pièces qui filent ; puis skieurs
-- sur la pente (7a). Tout est retiré au retour au présent (rafale de 19,25 s), avant que la caméra ne se pose.
-- Positions : vrais modèles quand ils existent (rideau de Station.Heritage.Heritage_OldStation, siège HangingChair du
-- vieux télésiège, plaque du chantier, Massif.Summit), sinon gabarit (Config/Heritage, HeritageModels,
-- Utilities/PadPlaces, Cinematics.MassifFallbackLocal). Marcel n'existe pas encore dans le monde : il n'apparaît
-- qu'au plan 5.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Buildings = require(Config:WaitForChild("Buildings"))
local Cinematics = require(Config:WaitForChild("Cinematics"))
local CinematicShots = require(Config:WaitForChild("CinematicShots"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Config:WaitForChild("EconomyProgression"))
local Heritage = require(Config:WaitForChild("Heritage"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local Format = require(Utilities:WaitForChild("Format"))
local HeritageModels = require(Utilities:WaitForChild("HeritageModels"))
local HeritageRules = require(Utilities:WaitForChild("HeritageRules"))
local PadPlaces = require(Utilities:WaitForChild("PadPlaces"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local ShotRules = require(Utilities:WaitForChild("ShotRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Strings = require(UI:WaitForChild("Strings"))

local Props = require(script.Parent:WaitForChild("Props"))
local MarcelPose = require(script.Parent:WaitForChild("MarcelPose"))
local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

local PADATTR = ClientContract.PadAttributes
local CLOSING = CinematicShots.ClosingLight
local PREVIEWATTR = ClientContract.PadPreviewAttributes
local NIGHT_CLOCK = 0.5
local FOOT_STEP = 3.5 -- comme UI/PadGuide (relais sans saut à la fin)
local FOOT_MAX = 80 -- la 1re plaque peut être à ~93 m du point d'apparition : les empreintes mènent jusqu'à elle
local FOOT_CLOSE = 7.5
local LAMP_SCALE = 3 -- lampadaires vus de loin (plan de la Lueur)
local WALK_DISTANCE = 10 -- studs parcourus par la copie de l'avatar (plan 5)
local SNOW_PRINT = Color3.fromRGB(196, 207, 224) -- traces de pas dans la neige
local LIFT_TRAVEL = 14 -- studs : le vieux siège remonte le long du câble (plan 6d)

local OpeningScene = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zAxis
end

local function onGround(ctx: SceneContext, p: Vector3): Vector3
	local y = ctx.world.groundAt(p.X, p.Z)
	return Vector3.new(p.X, if typeof(y) == "number" then y else p.Y, p.Z)
end

local function facing(position: Vector3, direction: Vector3): CFrame
	return CFrame.lookAt(position, position + flat(direction))
end

-- ===== Repères du monde =====

-- `parts` / `guis` : plaques du joueur (courantes et aperçus, avec leur petit prix) cachées localement pendant la scène.
type Plate = { position: Vector3, padId: string, price: number, parts: { BasePart }, guis: { BillboardGui } }

-- Place de repli de la 1re plaque (Art absent ou serveur en retard) : celle du 1er bouton (Utilities/PadPlaces).
local function fallbackPlate(ctx: SceneContext): (Vector3, string)
	local first = EconomyProgression.Pads[1]
	local place = if first then PadPlaces.Place(first) else nil
	if first and place then
		return ctx.toWorld(place.at.X, place.at.Y), first.id
	end
	local spawn = NewStartLayout.Spawn()
	return ctx.toWorld(spawn.X, spawn.Y), "OpenSlope"
end

local function findPlate(ctx: SceneContext): Plate
	local station = ctx.world.station
	local fallbackPosition, fallbackId = fallbackPlate(ctx)
	local plate: Plate = {
		position = fallbackPosition,
		padId = fallbackId,
		price = 0,
		parts = {},
		guis = {},
	}
	if station then
		for _, child in station:GetChildren() do
			if child:IsA("Model") and typeof(child:GetAttribute(PREVIEWATTR.PreviewId)) == "string" then
				for _, descendant in child:GetDescendants() do
					if descendant:IsA("BasePart") then
						table.insert(plate.parts, descendant)
					elseif descendant:IsA("BillboardGui") then
						table.insert(plate.guis, descendant)
					end
				end
				continue
			end
			local padId = child:GetAttribute(PADATTR.PadId)
			if child:IsA("Model") and typeof(padId) == "string" then
				for _, descendant in child:GetDescendants() do
					if descendant:IsA("BasePart") then
						table.insert(plate.parts, descendant)
					end
				end
				if child:GetAttribute(PADATTR.Lane) == "Work" then
					-- Pivot = centre de la dalle au sol (PadModels.CreatePad, modèle P5 ou repli) ; la 1re pièce
					-- du modèle de l'Art peut être la lanterne, à 4 studs du centre.
					plate.position = onGround(ctx, child:GetPivot().Position)
					plate.padId = padId
					local price = child:GetAttribute(PADATTR.Price)
					plate.price = if typeof(price) == "number" then price else 0
				end
			end
		end
	end
	if plate.price == 0 then
		for _, spec in EconomyProgression.Pads do
			if spec.id == plate.padId then
				plate.price = spec.price
			end
		end
	end
	return plate
end

type Gare = { center: Vector3, outward: Vector3, height: number, width: number, real: BasePart? }

local function findGare(ctx: SceneContext): Gare
	local spec = Heritage.Specs.OldStation
	local origin = ctx.world.origin
	local x = flat(origin:VectorToWorldSpace(Vector3.xAxis))
	local station = ctx.world.station
	local folder = if station then station:FindFirstChild(Heritage.FolderName) else nil
	local model = if folder then folder:FindFirstChild(`Heritage_{spec.id}`) else nil
	if model and model:IsA("Model") then
		for _, descendant in model:GetDescendants() do
			if descendant.Name == "Curtain" and descendant:IsA("BasePart") then
				local pivot = model:GetPivot()
				local rel = flat(descendant.Position - pivot.Position)
				local best, bestDot = x, -2
				for _, axis in { pivot.RightVector, -pivot.RightVector, pivot.LookVector, -pivot.LookVector } do
					local dot = flat(axis):Dot(rel)
					if dot > bestDot then
						best, bestDot = flat(axis), dot
					end
				end
				local size = descendant.Size
				return {
					center = descendant.Position,
					outward = best,
					height = size.Y,
					width = math.max(size.X, size.Z),
					real = descendant,
				}
			end
		end
	end
	local wallTop = spec.height * 0.62
	local ground = ctx.toWorld(spec.x, spec.z)
	return {
		center = ground + x * (spec.size.X / 2 - 0.4) + Vector3.new(0, 1.2 + (wallTop - 0.4) / 2, 0),
		outward = x,
		height = wallTop - 0.4,
		width = spec.size.Y * 0.6,
		real = nil,
	}
end

-- Vieux télésiège d'Émile (E2) : point d'accroche du siège qui pend, sur le câble, face le long de la ligne (vers le
-- haut). `real` : sous-modèle « HangingChair » du vrai vestige (balancé localement pendant le plan 3, remis en place) ;
-- sinon (vestige pas encore chargé, ou modèle de l'Art sans ce sous-modèle) : point du gabarit et sommets de la portée
-- pour le siège-accessoire.
type Chair = {
	pivot: CFrame,
	base: CFrame, -- repère du vestige (pivot du modèle : centre de l'emprise au sol)
	real: Model?,
	topA: Vector3,
	topB: Vector3,
	groundA: number,
}

local function chairTemplateBase(ctx: SceneContext): CFrame
	local spec = Heritage.Specs.OldChairlift
	local ground = ctx.toWorld(spec.x, spec.z)
	return BuildGeometry.ObjectCFrame(ctx.world.origin, HeritageRules.Center(spec), spec.rotDeg / 15, ground.Y)
end

local function findChair(ctx: SceneContext): Chair
	local spec = Heritage.Specs.OldChairlift
	local station = ctx.world.station
	local folder = if station then station:FindFirstChild(Heritage.FolderName) else nil
	local model = if folder then folder:FindFirstChild(`Heritage_{spec.id}`) else nil
	if model and model:IsA("Model") then
		local hanging = model:FindFirstChild(HeritageModels.HangingChairName, true)
		if hanging and hanging:IsA("Model") then
			local pivot = hanging:GetPivot()
			return {
				pivot = pivot,
				base = model:GetPivot(),
				real = hanging,
				topA = pivot.Position,
				topB = pivot.Position,
				groundA = pivot.Position.Y,
			}
		end
	end
	local base = chairTemplateBase(ctx)
	local function groundOffset(lx: number, lz: number): number
		local p = base * Vector3.new(lx, 0, lz)
		local y = ctx.world.groundAt(p.X, p.Z)
		return if typeof(y) == "number" then y - base.Y else 0
	end
	local localPivot, localA, localB = HeritageModels.HangingChairPivot(groundOffset)
	local pivot = if localPivot then base * localPivot else base * CFrame.new(0, spec.height - 1.2, 0)
	local topA = if localA then base * localA else pivot.Position - pivot.LookVector * 50
	local topB = if localB then base * localB else pivot.Position + pivot.LookVector * 50
	local groundA = ctx.world.groundAt(topA.X, topA.Z)
	return {
		pivot = pivot,
		base = base,
		real = nil,
		topA = topA,
		topB = topB,
		groundA = if typeof(groundA) == "number" then groundA else topA.Y - (spec.height - 1.2),
	}
end

-- Point d'un sujet comme ShotRules.Resolve (x à droite, y en haut, z DERRIÈRE le sujet).
local function pointOf(subject: CFrame, x: number, y: number, z: number): Vector3
	return subject.Position + subject.RightVector * x + subject.UpVector * y - subject.LookVector * z
end

local function summitPosition(ctx: SceneContext): Vector3
	local map = Workspace:FindFirstChild("MET_Map")
	local massif = if map then map:FindFirstChild("Massif") else nil
	local summit = if massif then massif:FindFirstChild("Summit") else nil
	if summit and summit:IsA("BasePart") then
		return summit.Position
	end
	return (ctx.world.origin * CFrame.new(Cinematics.MassifFallbackLocal)).Position
end

-- Caméra de jeu de fin : derrière le vrai avatar, regard vers la 1re plaque, à la distance et à l'inclinaison de la
-- caméra de jeu capturée (la caméra Roblox garde ce regard et sa distance : aucun saut à la reprise en main).
function OpeningScene.Landing(ctx: SceneContext): (CFrame, Vector3)
	local focus = ctx.gameFocus
	local plate = findPlate(ctx)
	local toPlate = plate.position - focus
	local direction = if Vector3.new(toPlate.X, 0, toPlate.Z).Magnitude > 2
		then flat(toPlate)
		else flat(ctx.gameCamera.LookVector)
	local zoom = (ctx.gameCamera.Position - focus).Magnitude
	if not (zoom >= 6 and zoom <= 30) then
		zoom = 12.5
	end
	local pitch = math.asin(math.clamp(ctx.gameCamera.LookVector.Y, -1, 1))
	pitch = math.clamp(if pitch == pitch then pitch else math.rad(-15), math.rad(-35), math.rad(-8))
	local look = direction * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)
	return CFrame.lookAt(focus - look * zoom, focus), focus
end

function OpeningScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local gare = Heritage.Specs.OldStation
	local rental = ValleyTemplate.Emplacements.Rental_A
	local points = {
		ctx.toWorld(gare.x, gare.z),
		ctx.toWorld(0, 480), -- vue du sommet (Lueur)
		ctx.toWorld(-40, 175), -- survol du matin (plan 4)
		ctx.toWorld(rental.x, rental.z), -- montage (plan 6) et vallée animée
	}
	if ctx.sequence.beats.ChairFrom ~= nil then
		-- Plans 2 et 6d : le vrai siège du vieux télésiège (x ≈ -125 m) doit être chargé pour être montré.
		local localPivot = HeritageModels.HangingChairPivot()
		local base = chairTemplateBase(ctx)
		table.insert(points, if localPivot then (base * localPivot).Position else base.Position)
	end
	return points
end

-- ===== Petites aides =====

local function setLocalHidden(parts: { BasePart }, hidden: boolean)
	for _, part in parts do
		if part.Parent then
			part.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Plaques et petits prix des aperçus (BillboardGui serveur : Enabled changé localement, rendu à la fin).
local function setPlateHidden(plate: Plate, hidden: boolean)
	setLocalHidden(plate.parts, hidden)
	for _, gui in plate.guis do
		if gui.Parent then
			gui.Enabled = not hidden
		end
	end
end

local function characterParts(character: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	return parts
end

-- Place une copie d'avatar pour que sa racine soit en `target`.
local function placeByRoot(model: Model, target: CFrame)
	local root = model.PrimaryPart
	if root then
		model:PivotTo(model:GetPivot() * root.CFrame:Inverse() * target)
	else
		model:PivotTo(target)
	end
end

local function colorEffect(name: string, props: { [string]: any }): ColorCorrectionEffect
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = name
	effect.Enabled = false
	for key, value in props do
		(effect :: any)[key] = value
	end
	effect.Parent = Workspace.CurrentCamera
	return effect
end

-- ===== Construction =====

-- Pièces d'un modèle rendues inertes (accessoires de scène).
local function inertParts(model: Instance)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
end

-- Skieurs du montage (6b, 7a) : vrais personnages R15 des visiteurs (DEC-115, gabarits du serveur, skis aux pieds,
-- clip Ski) ; repli : mannequin / modèle P9 de l'Art si les gabarits ne sont pas prêts.
type Figure = { model: Instance, place: (ground: CFrame) -> (), r15: R15Rig.Rig? }

local function skierFigure(index: number, style: Props.MannequinStyle): Figure
	local count = if R15Rig.Ready() then R15Rig.Count() else 0
	local rig = if count > 0 then R15Rig.New((index - 1) % count + 1) else nil
	if rig then
		local r15 = rig
		return {
			model = r15.holder,
			place = function(ground: CFrame)
				R15Rig.Place(r15, ground, true)
			end,
			r15 = r15,
		}
	end
	local block = Props.Mannequin("Skier", style)
	block.model.Parent = nil
	return {
		model = block.model,
		place = function(ground: CFrame)
			Props.Place(block, ground)
		end,
		r15 = nil,
	}
end

-- Montre un skieur (dans le monde : ses pistes d'animation peuvent alors se charger).
local function showFigure(figure: Figure, parent: Instance?)
	figure.model.Parent = parent
	local r15 = figure.r15
	if r15 and parent then
		R15Rig.Play(r15, "Ski", 1)
	end
end

function OpeningScene.Build(ctx: SceneContext): Scene
	local world = ctx.world
	local seq = ctx.sequence
	local beats = seq.beats
	local slows = seq.slows
	local origin = world.origin
	local up = Vector3.yAxis
	local valleyZ = flat(origin:VectorToWorldSpace(Vector3.zAxis))
	local downhill = -valleyZ
	local never = math.huge
	-- Instant d'un repère (absent de la version courte : jamais).
	local function beat(name: string): number
		local value = beats[name]
		return if typeof(value) == "number" then value else never
	end
	local function between(t: number, from: string, to: string): boolean
		return t >= beat(from) and t < beat(to)
	end

	local landing, focus = OpeningScene.Landing(ctx)
	local plate = findPlate(ctx)
	local gare = findGare(ctx)
	local outward = gare.outward

	-- Sujets.
	local emilePos = onGround(ctx, gare.center + outward * 3.5)
	local summit = summitPosition(ctx)
	local padCF = facing(plate.position, downhill)
	local feet = onGround(ctx, world.root.Position)
	local toPlate = Vector3.new(plate.position.X - feet.X, 0, plate.position.Z - feet.Z)
	local meetCF = facing(feet, if toPlate.Magnitude > 2 then toPlate else ctx.gameCamera.LookVector)
	-- Montage « demain » : tout se joue sur la place de la cabane de location (Rental_A) : une plaque-accessoire
	-- devant elle s'enfonce et la cabane sort de la neige derrière (indépendant de la place de la vraie 1re plaque).
	local rentalSpot = ValleyTemplate.Emplacements.Rental_A -- place de la location du Réveil (B6)
	local rentalCenter = ctx.toWorld(rentalSpot.x, rentalSpot.z)
	local rentalSpec = Buildings.Specs.Rental
	local rentalDepth = if rentalSpec then rentalSpec.footprint.Y else 14
	local rentalFront = onGround(ctx, rentalCenter + downhill * (rentalDepth / 2))
	local buildPlate = onGround(ctx, rentalFront + downhill * 12)
	local rentalCF = facing(rentalFront, downhill)
	local useChair = beats.ChairFrom ~= nil or beats.LiftFrom ~= nil
	local chair = findChair(ctx)
	local downLine = -flat(chair.pivot.LookVector)
	local subjects: { [string]: CFrame } = {
		Emile = facing(emilePos, -outward),
		Seat = facing(chair.pivot.Position, downLine), -- point d'accroche sur le câble, face au bas de la ligne
		Summit = facing(summit, -valleyZ),
		Meet = meetCF,
		Build = facing(buildPlate, rentalCenter - buildPlate),
		Pad = padCF,
		Rental = rentalCF,
		Land = facing(focus, plate.position - focus),
	}

	-- Éclairage (local) : nuit (plans 1 à 3), teinte du matin (plan 4), couleurs chaudes du montage (plan 6).
	local savedClock = Lighting.ClockTime
	local night = colorEffect("MET_CinematicNight", {
		Brightness = -0.12,
		Contrast = 0.15,
		Saturation = -0.7,
		TintColor = Color3.fromRGB(175, 195, 235),
	})
	local morning = colorEffect("MET_CinematicMorning", {
		Brightness = 0.04,
		Contrast = 0.06,
		Saturation = 0.15,
		TintColor = Color3.fromRGB(255, 242, 222),
	})
	local warm = colorEffect("MET_CinematicWarm", {
		Brightness = 0.03,
		Contrast = 0.08,
		Saturation = 0.35,
		TintColor = Color3.fromRGB(255, 238, 215),
	})
	local nightOn = false
	local function setNight(on: boolean)
		if on == nightOn then
			return
		end
		nightOn = on
		night.Enabled = on
		Lighting.ClockTime = if on then NIGHT_CLOCK else savedClock
	end
	setNight(true)

	-- Plan 1 : tempête, rideau, Émile de dos.
	local stormHolder, storm = Props.Snowstorm()
	local curtain = Props.Curtain()
	local curtainTop = gare.center + up * (gare.height / 2) + outward * 0.25
	local emile = Props.Mannequin("Emile", {
		skin = Props.Colors.SkinOld,
		coat = Props.Colors.Charcoal,
		pants = Props.Colors.Navy,
		hat = Props.Colors.Navy,
		scarf = Props.Colors.Red,
	})
	Props.Place(emile, subjects.Emile)
	local realCurtain: { BasePart } = if gare.real then { gare.real } else {}
	setLocalHidden(realCurtain, true)
	-- Lumières chaudes du plan 1 (retour en Play du 2026-12-07 : plan trop sombre) : la lanterne de la gare au-dessus
	-- du rideau, visible dans l'image, et une lumière d'appoint derrière Émile, côté caméra, qui éclaire son dos,
	-- son écharpe rouge et ses bras levés. Retirées avec Émile à la fin du plan.
	local closingLights = Instance.new("Folder")
	closingLights.Name = "ClosingLights"
	closingLights.Parent = Props.Folder()
	local doorLamp = Props.Part(
		closingLights,
		"Prop_DoorLamp",
		Vector3.new(0.7, 0.9, 0.7),
		CFrame.new(curtainTop + up * 1.2 + outward * 0.6 + outward:Cross(up) * (gare.width / 2 + 0.6)),
		Props.Colors.Warm,
		Enum.Material.Neon
	)
	local doorLight = Instance.new("PointLight")
	doorLight.Color = Props.Colors.Warm
	doorLight.Range = 26
	doorLight.Brightness = 2.5
	doorLight.Shadows = true
	doorLight.Parent = doorLamp
	local fill = Props.Part(
		closingLights,
		"Prop_FillLight",
		Vector3.one * 0.2,
		subjects.Emile * CFrame.new(2, 5.5, 3.5),
		Props.Colors.Warm
	)
	fill.Transparency = 1
	local fillLight = Instance.new("PointLight")
	fillLight.Color = Color3.fromRGB(255, 214, 160)
	fillLight.Range = 14
	fillLight.Brightness = 2.5
	fillLight.Parent = fill
	local savedExposure = Lighting.ExposureCompensation
	local closingLit = false
	local function setClosingLit(on: boolean)
		if on == closingLit then
			return
		end
		closingLit = on
		-- Plan 1 (Play du 2026-12-10 : 1re image trop sombre) : exposition et nuit adoucie propres à la cinématique
		-- (CinematicShots.ClosingLight) ; les plans 2 et 3 gardent la nuit profonde ; tout est rendu à la fin (cleanup).
		Lighting.ExposureCompensation = savedExposure + (if on then CLOSING.exposure else 0)
		night.Brightness = if on then CLOSING.brightness else -0.12
		night.Contrast = if on then CLOSING.contrast else 0.15
		night.Saturation = if on then CLOSING.saturation else -0.7
		night.TintColor = if on then CLOSING.tint else Color3.fromRGB(175, 195, 235)
	end
	-- Allumé à la fin de la construction (ci-dessous, avant la 1re image) : la 1re image du plan n'est jamais rendue
	-- avec la nuit profonde ; rendu par cleanup (appelé aussi si la séquence échoue après la construction).

	-- Plan « La Lueur » : deux vieux lampadaires sur la ligne du regard, la Lueur au sommet.
	local view = ctx.toWorld(0, 480) + up * 200
	local lamps: { Model } = {}
	for _, fraction in { 0.42, 0.5 } do
		local p = view:Lerp(summit, fraction)
		local ground = onGround(ctx, p)
		local distance = (p - view).Magnitude
		local bottom = p.Y - distance * math.tan(math.rad(25)) * 0.7
		local base = if ground.Y >= bottom then ground else Vector3.new(p.X, bottom, p.Z)
		local lamp = Props.StreetLamp(CFrame.new(base))
		lamp:ScaleTo(LAMP_SCALE)
		table.insert(lamps, lamp)
	end
	local glow, halo = Props.Glow(summit + up * 12)
	local glowCore = glow:FindFirstChild("Core") :: BasePart?
	local glowSize = if glowCore then glowCore.Size else Vector3.one * 14

	-- Vieux siège (plan 2 : balancé ; plan 6d : il repart le long du câble). Pièces du VRAI vestige déplacées
	-- LOCALEMENT (rien n'est répliqué) et remises à leur place au retour au présent ou au nettoyage. Repli : siège-
	-- accessoire pendu entre les deux sommets de la portée.
	local seatModel: Model? = nil
	local seatFrame = chair.pivot
	local swinging: { { part: BasePart, rel: CFrame, home: CFrame } } = {}
	local function addSwinging(part: BasePart)
		table.insert(swinging, { part = part, rel = seatFrame:ToObjectSpace(part.CFrame), home = part.CFrame })
	end
	if useChair then
		local realChair = chair.real
		if realChair then
			for _, part in realChair:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= HeritageModels.ChairPivotName then
					addSwinging(part)
				end
			end
		else
			local model, _, middle = Props.HangingSeat(chair.topA, chair.topB, chair.groundA)
			seatModel = model
			seatFrame = CFrame.lookAt(middle, middle + flat(chair.pivot.LookVector))
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "Cable" and part.Name ~= "Pylon" then
					addSwinging(part)
				end
			end
		end
	end
	local chairHome = true
	local function restoreChair()
		for _, entry in swinging do
			if entry.part.Parent then
				entry.part.CFrame = entry.home
			end
		end
		table.clear(swinging)
		local prop = seatModel
		seatModel = nil
		if prop then
			prop:Destroy()
		end
	end
	local function poseChair(offset: Vector3, angle: number)
		chairHome = false
		local pivot = (seatFrame + offset) * CFrame.Angles(angle, 0, 0)
		for _, entry in swinging do
			if entry.part.Parent then
				entry.part.CFrame = pivot * entry.rel
			end
		end
	end
	local liftPowder, liftEmitter = Props.Powder(seatFrame * CFrame.new(0, -3, 0))

	-- Plan 5 : la copie de l'avatar arrive dans la neige (animations du personnage si possible), Marcel lui tend la
	-- lettre d'Émile. Le vrai personnage est seulement masqué localement pendant ce plan.
	-- Dossier hors du monde jusqu'au plan 5 (rien n'apparaît dans les vues lointaines d'avant) ; animations chargées
	-- à ce moment (un Animator doit être dans le monde pour charger une animation).
	local meetFolder = Instance.new("Folder")
	meetFolder.Name = "Meet"
	local walker, rootHeight = Props.AvatarCopy(world.character)
	local walkerRig: Props.Rig? = nil
	local animationIds = Props.AnimationIds(world.character)
	local tracks: { [string]: AnimationTrack } = {}
	if walker then
		walker.Parent = meetFolder
	else
		local rig = Props.Mannequin("Avatar", { coat = Props.Colors.Red })
		rig.model.Parent = meetFolder
		walkerRig = rig
	end
	local function placeWalker(feetCF: CFrame)
		if walker then
			placeByRoot(walker, feetCF * CFrame.new(0, rootHeight, 0))
		elseif walkerRig then
			Props.Place(walkerRig, feetCF)
		end
	end
	local walkFrom = onGround(ctx, pointOf(meetCF, 0, 0, WALK_DISTANCE))
	placeWalker(facing(walkFrom, meetCF.LookVector))
	-- Marcel (Play du 2026-12-10 : « notaire en blocs ») : vrai personnage R15 (Config/CharacterRigs.Named.Marcel,
	-- manteau marron, sans bonnet ni masque) ; repli : modèle P7 / mannequin si le gabarit n'est pas prêt.
	-- Play du 2026-12-10 (2e passage : « Marcel de dos ») : il fait face au joueur. Regard tourné vers un point entre
	-- les pieds de la copie et la caméra du plan (côté droit, `letterCamera`) : visage vu de trois quarts, jamais le dos.
	local marcelPos = onGround(ctx, pointOf(meetCF, 1.2, 0, -5))
	local letterCamera = pointOf(meetCF, 10, 4.5, 1.5)
	local toWalkerFlat = flat(feet - marcelPos)
	local toCameraFlat = flat(letterCamera - marcelPos)
	local marcelToward = marcelPos
		+ (if toWalkerFlat.Magnitude > 1e-3 then toWalkerFlat.Unit else meetCF.LookVector) * 0.6
		+ (if toCameraFlat.Magnitude > 1e-3 then toCameraFlat.Unit else Vector3.zero) * 0.4
	local marcelCF = facing(marcelPos, marcelToward - marcelPos)
	local marcelR15 = MarcelPose.New()
	local marcel: Props.Rig? = nil
	if marcelR15 then
		marcelR15.rig.holder.Parent = meetFolder
		MarcelPose.Place(marcelR15, marcelPos, marcelToward)
	else
		local block = Props.Mannequin("Marcel", {
			skin = Props.Colors.SkinOld,
			coat = Props.Colors.Brown,
			pants = Props.Colors.Charcoal,
			moustache = true,
		})
		block.model.Parent = meetFolder
		Props.Place(block, marcelCF)
		marcel = block
	end
	-- Lettre SANS texte (illisible à cette distance : « Sur la valeur… ») : lignes d'encre et sceau de la Lueur.
	local letter = Props.Letter(nil)
	letter.Parent = meetFolder
	-- Traces de pas dans la neige derrière la copie (apparaissent au fil de la marche).
	local prints: { { part: BasePart, along: number } } = {}
	do
		local along = 1.5
		local index = 0
		while along < WALK_DISTANCE do
			index += 1
			local point = onGround(ctx, pointOf(meetCF, if index % 2 == 0 then 0.5 else -0.5, 0, WALK_DISTANCE - along))
			local part = Props.Part(
				meetFolder,
				"Prop_SnowPrint",
				Vector3.new(0.7, 0.06, 1.2),
				CFrame.lookAt(point + up * 0.04, point + up * 0.04 + flat(meetCF.LookVector)),
				SNOW_PRINT,
				Enum.Material.SmoothPlastic
			)
			part.Transparency = 1
			table.insert(prints, { part = part, along = along })
			along += 1.6
		end
	end
	local walking = false
	local meetDone = false
	local realCharacter = characterParts(world.character)

	-- Plan 6 : montage « demain » (seulement dans la version de 21 s).
	local future: Folder? = nil
	local futureShown = beats.FutureFrom ~= nil
	local plaque: Model? = nil
	local buildCF = subjects.Build
	local cabinParts: { { part: BasePart, target: CFrame, delay: number } } = {}
	local cabinDrop = 12
	local skiers: { { rig: Figure, from: Vector3, to: Vector3, shown: boolean } } = {}
	local slopeSkiers: { { rig: Figure, from: Vector3, to: Vector3, shown: boolean } } = {}
	local coins: { { part: BasePart, from: Vector3, to: Vector3, delay: number } } = {}
	local platePowder, plateEmitter = Props.Powder(buildCF * CFrame.new(0, 0.6, 0))
	local cabinPowder, cabinEmitter = Props.Powder(CFrame.new(rentalCenter + up * 1))
	local skierPowder, skierEmitter = Props.Powder(rentalCF * CFrame.new(0, 0.6, -9))
	if futureShown then
		-- Hors du monde jusqu'au plan 6 (la plaque-accessoire n'apparaît pas dans les vues d'avant).
		local folder = Instance.new("Folder")
		folder.Name = "Future"
		future = folder
		local prop = Props.Plaque(buildCF)
		prop.Parent = folder
		plaque = prop
		local cabin = BuildingModels.Create("Rental", 1)
		if cabin then
			inertParts(cabin)
			cabin:PivotTo(CFrame.new(rentalCenter) * origin.Rotation)
			local _, size = cabin:GetBoundingBox()
			cabinDrop = size.Y + 2
			local index = 0
			for _, descendant in cabin:GetDescendants() do
				if descendant:IsA("BasePart") then
					index += 1
					table.insert(
						cabinParts,
						{ part = descendant, target = descendant.CFrame, delay = ((index * 37) % 10) / 10 * 0.25 }
					)
					descendant.CFrame = descendant.CFrame - up * cabinDrop
				end
			end
			cabin.Parent = folder
		end
		-- 6b : trois skieurs glissent en travers jusque devant la cabane.
		for index = 1, 3 do
			local rig = skierFigure(index, {
				coat = if index == 2 then Props.Colors.Red else Props.Colors.Navy,
				pants = Props.Colors.Charcoal,
				hat = if index == 3 then Props.Colors.Red else Props.Colors.White,
				skis = true,
			})
			local from = onGround(ctx, pointOf(rentalCF, 26 + 3 * index, 0, -10 - 2.5 * index))
			local to = onGround(ctx, pointOf(rentalCF, -6 + 4 * index, 0, -8 - 2.5 * index))
			table.insert(skiers, { rig = rig, from = from, to = to, shown = false })
		end
		-- 7a : quelques skieurs descendent la pente (vallée animée, vue de loin).
		for index = 1, 4 do
			local rig = skierFigure(3 + index, {
				coat = if index % 2 == 0 then Props.Colors.Red else Props.Colors.Navy,
				pants = Props.Colors.Charcoal,
				hat = Props.Colors.White,
				skis = true,
			})
			local x = -35 + 14 * index
			table.insert(slopeSkiers, {
				rig = rig,
				from = ctx.toWorld(x, 30 + 6 * index),
				to = ctx.toWorld(x + 6, -25 + 3 * index),
				shown = false,
			})
		end
		-- 6c : des pièces filent du guichet vers la caméra.
		for index = 1, 5 do
			local coin = Props.Coin()
			coin.Parent = folder
			coin.Transparency = 1
			local x = -3 + 1.5 * (index - 1)
			table.insert(coins, {
				part = coin,
				from = pointOf(rentalCF, x, 3, -3),
				to = pointOf(rentalCF, 1.5 + 0.35 * x, 5.2, -13.5),
				delay = (index - 1) * 0.07,
			})
		end
	end
	local plateHidden = true
	setPlateHidden(plate, true)
	-- Les vraies plaques (et leurs prix) reviennent au retour au présent (version courte : à la fin de la lettre).
	local platesBack = if beats.FutureEnd ~= nil then beat("FutureEnd") else beat("MeetEnd")

	-- Fin : empreintes lumineuses jusqu'à la 1re plaque (même pas que UI/PadGuide), lanterne, texte de la plaque.
	local flatToPlate = Vector3.new(plate.position.X - feet.X, 0, plate.position.Z - feet.Z)
	local footprints: { BasePart } = {}
	if flatToPlate.Magnitude >= FOOT_CLOSE then
		local direction = flatToPlate.Unit
		local side = direction:Cross(up)
		local count = math.min(FOOT_MAX, math.floor((flatToPlate.Magnitude - FOOT_CLOSE * 0.5) / FOOT_STEP))
		for index = 1, count do
			local along = 2.5 + (index - 1) * FOOT_STEP
			local point = onGround(ctx, feet + direction * along + side * (if index % 2 == 0 then 0.6 else -0.6))
			local part = Props.Part(
				Props.Folder(),
				"Prop_Footprint",
				Vector3.new(0.9, 0.08, 1.5),
				CFrame.lookAt(point + up * 0.05, point + up * 0.05 + direction),
				Props.Colors.Glow,
				Enum.Material.Neon
			)
			part.Transparency = 1
			table.insert(footprints, part)
		end
	end
	local lantern = Props.Part(
		Props.Folder(),
		"Prop_PlateGlow",
		Vector3.new(0.2, 7, 7),
		CFrame.new(plate.position + up * 0.3) * CFrame.Angles(0, 0, math.rad(90)),
		Props.Colors.Warm,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	lantern.Transparency = 1
	local lanternLight = Instance.new("PointLight")
	lanternLight.Color = Props.Colors.Warm
	lanternLight.Range = 16
	lanternLight.Brightness = 0
	lanternLight.Parent = lantern
	local labelAnchor = Props.Part(
		Props.Folder(),
		"Prop_PlateLabel",
		Vector3.one,
		CFrame.new(plate.position + up * 6),
		Props.Colors.White
	)
	labelAnchor.Transparency = 1
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(460, 64)
	billboard.LightInfluence = 0
	billboard.Enabled = false
	billboard.Parent = labelAnchor
	local plateLabel = Instance.new("TextLabel")
	plateLabel.BackgroundTransparency = 1
	plateLabel.Size = UDim2.fromScale(1, 1)
	plateLabel.Font = Enum.Font.GothamBlack
	plateLabel.TextScaled = true
	plateLabel.TextColor3 = Props.Colors.White
	plateLabel.TextStrokeTransparency = 0.3
	local names = (Strings.Refonte :: any).Pads.Names
	local padName = if typeof(names) == "table" and typeof(names[plate.padId]) == "string"
		then names[plate.padId]
		else plate.padId
	plateLabel.Text = if plate.price > 0 then `{padName} · {Format.Money(plate.price)}` else padName
	plateLabel.Parent = billboard
	local labelScale = Instance.new("UIScale")
	labelScale.Parent = plateLabel
	local labelEvent: ShotRules.TextEvent =
		{ id = "PlateLabel", key = "", style = "Bounce", slot = "High", at = beat("PlateLabel"), out = 1e9 }

	-- ===== Image par image =====

	local emitted: { [string]: boolean } = {}
	local function once(name: string): boolean
		if emitted[name] then
			return false
		end
		emitted[name] = true
		return true
	end

	local function play(name: string, fade: number, speed: number)
		local track = tracks[name]
		if track and not track.IsPlaying then
			pcall(function()
				track:Play(fade, 1, speed)
			end)
		end
	end
	local function stop(name: string, fade: number)
		local track = tracks[name]
		if track and track.IsPlaying then
			pcall(function()
				track:Stop(fade)
			end)
		end
	end

	local function finishMeet()
		if meetDone then
			return
		end
		meetDone = true
		for _, track in tracks do
			pcall(function()
				track:Stop(0)
			end)
		end
		meetFolder:Destroy()
		setLocalHidden(realCharacter, false)
	end

	local function finishFuture()
		if not futureShown then
			return
		end
		futureShown = false
		local folder = future
		future = nil
		if folder then
			folder:Destroy()
		end
		for _, list in { skiers, slopeSkiers } do
			for _, entry in list do
				entry.rig.model:Destroy()
			end
		end
	end

	local function update(t: number)
		local rate = ShotRules.PropRate(slows, t)
		local camera = Workspace.CurrentCamera
		local nightEnd = beat("NightEnd")
		-- Nuit (plans 1 à 3) ; tempête qui suit la caméra, puis neige qui tombe.
		setNight(t < nightEnd)
		storm.TimeScale = rate
		storm.Rate = if t < beat("StormEnd") then 300 elseif t < nightEnd then 140 else 0
		if camera then
			stormHolder.CFrame = camera.CFrame * CFrame.new(0, 6, -16)
		end
		morning.Enabled = beats.MorningEnd ~= nil and t >= nightEnd and t < beat("MorningEnd")
		warm.Enabled = between(t, "FutureFrom", "WarmEnd")
		-- Plan 1 : le rideau descend lentement et frappe le sol ; Émile, bras levés, l'accompagne.
		if t < beat("StormEnd") then
			local u = ShotRules.PropProgress(slows, t, beat("CurtainFrom"), beat("CurtainHit"))
			local height = 0.8 + (gare.height - 0.8) * u * u
			curtain.Size = Vector3.new(gare.width, height, 0.4)
			curtain.CFrame = CFrame.lookAt(curtainTop - up * (height / 2), curtainTop - up * (height / 2) + outward)
			local arms = if t < beat("CurtainFrom") then 165 elseif t < beat("CurtainHit") then 165 - 95 * u else 20
			Props.PoseArm(emile, "Right", arms)
			Props.PoseArm(emile, "Left", arms)
		elseif curtain.Parent then
			curtain:Destroy()
			emile.model:Destroy()
			closingLights:Destroy()
			setLocalHidden(realCurtain, false)
		end
		setClosingLit(t < beat("StormEnd"))
		-- Plan 2 : le siège se balance à son câble.
		if useChair and between(t, "ChairFrom", "NightEnd") then
			poseChair(Vector3.zero, math.rad(10) * math.sin(ShotRules.PropTime(slows, t) * 2.6))
		end
		-- Lampadaires (s'éteignent l'un après l'autre) et Lueur (s'allume au flash, respire au ralenti).
		if #lamps > 0 then
			Props.SetLight(lamps[1], t < beat("LampOff1"))
			if lamps[2] then
				Props.SetLight(lamps[2], t < beat("LampOff2"))
			end
		end
		local glowOn = t >= beat("GlowOn") and t < nightEnd
		halo.Enabled = glowOn
		if glowCore then
			glowCore.Transparency = if glowOn then 0 else 1
			local light = glowCore:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = glowOn
			end
			local breath = 1
				+ 0.35 * math.sin(math.pi * ShotRules.PropProgress(slows, t, beat("GlowOn"), beat("GlowBreathEnd")))
			glowCore.Size = glowSize * breath
			halo.Size = UDim2.fromOffset(260 * breath, 260 * breath)
		end
		if t >= nightEnd and #lamps > 0 then
			for _, lamp in lamps do
				lamp:Destroy()
			end
			lamps = {}
			glow:Destroy()
		end
		-- Plan 5 : la copie marche jusqu'aux pieds du vrai personnage ; Marcel tend la lettre qui se déplie.
		if between(t, "MeetFrom", "MeetEnd") and not meetDone then
			if meetFolder.Parent == nil then
				-- Gabarit R15 de Marcel pas encore prêt au début de la scène (serveur qui démarre) : nouvel essai au
				-- début du plan ; le remplaçant n'est gardé que si le gabarit manque toujours.
				if marcelR15 == nil then
					local late = MarcelPose.New()
					if late then
						late.rig.holder.Parent = meetFolder
						MarcelPose.Place(late, marcelPos, marcelToward)
						local block = marcel
						if block then
							block.model:Destroy()
						end
						marcel = nil
						marcelR15 = late
					end
				end
				meetFolder.Parent = Props.Folder()
				local copy = walker
				if copy then
					tracks = Props.Animate(copy, animationIds)
				end
			end
			setLocalHidden(realCharacter, true)
			local walk01 = math.clamp((t - beat("MeetFrom")) / math.max(beat("WalkTo") - beat("MeetFrom"), 1e-3), 0, 1)
			local eased = 1 - (1 - walk01) ^ 2
			local traveled = WALK_DISTANCE * eased
			local bob = if walker == nil and walk01 < 1 then 0.12 * math.abs(math.sin(walk01 * math.pi * 6)) else 0
			placeWalker(
				facing(onGround(ctx, pointOf(meetCF, 0, 0, WALK_DISTANCE - traveled)), meetCF.LookVector)
					* CFrame.new(0, bob, 0)
			)
			if walk01 < 1 then
				if not walking then
					walking = true
					play("walk", 0.1, 0.75)
				end
			elseif walking then
				walking = false
				stop("walk", 0.25)
				play("idle", 0.25, 1)
			end
			for _, entry in prints do
				entry.part.Transparency = if entry.along <= traveled - 0.8 then 0.15 else 1
			end
			local u = ShotRules.PropProgress(slows, t, beat("LetterFrom"), beat("LetterTo"))
			local arm = 15 + 65 * u
			local hand: Vector3
			local block = marcel
			if marcelR15 then
				hand = MarcelPose.Pose(marcelR15, arm, t, feet + up * 4.5, ctx.reduced) -- regarde le visage
			elseif block then
				Props.PoseArm(block, "Right", arm)
				hand = Props.HandOf(block, "Right", arm)
			else
				hand = marcelPos + up * 3
			end
			local height = 1.15 + 1.15 * u
			letter.Size = Vector3.new(1.7, height, 0.05)
			local toWalker = flat(feet - marcelPos)
			letter.CFrame = CFrame.lookAt(hand + up * (height / 2 - 0.1) + toWalker * 0.3, letterCamera)
		elseif t >= beat("MeetEnd") then
			finishMeet()
		end
		-- Plan 6 : montage « demain ».
		if futureShown and t >= beat("FutureFrom") and t < beat("FutureEnd") then
			local folder = future
			if folder and folder.Parent == nil then
				folder.Parent = Props.Folder()
			end
			-- 6a : la plaque s'enfonce (gerbe de poudreuse), la cabane sort de la neige pièce par pièce.
			local plaqueModel = plaque
			if plaqueModel then
				local sink = 0.45 * ShotRules.PropProgress(slows, t, beat("PlateFrom"), beat("PlateTo"))
				plaqueModel:PivotTo(buildCF * CFrame.new(0, -sink, 0))
			end
			plateEmitter.TimeScale = rate
			if t >= beat("PlateFrom") and once("PlatePowder") then
				plateEmitter:Emit(35)
			end
			local rise = ShotRules.PropProgress(slows, t, beat("CabinFrom"), beat("CabinTo"))
			for _, entry in cabinParts do
				local local01 = math.clamp((rise - entry.delay) / 0.75, 0, 1)
				local easedRise = 1 - (1 - local01) ^ 3
				entry.part.CFrame = entry.target - up * (cabinDrop * (1 - easedRise))
			end
			if t >= beat("CabinFrom") and once("CabinPowder") then
				cabinEmitter:Emit(25)
			end
			if t >= beat("CabinTo") and once("CabinPouf") then
				cabinEmitter:Emit(30)
			end
			-- 6b : les skieurs arrivent (freinage) et soulèvent la neige en s'arrêtant.
			if t >= beat("SkiersFrom") then
				local u = ShotRules.PropProgress(slows, t, beat("SkiersFrom"), beat("SkiersTo"))
				local glide = 1 - (1 - u) ^ 3
				for _, entry in skiers do
					if not entry.shown then
						entry.shown = true
						showFigure(entry.rig, future)
					end
					local p = onGround(ctx, entry.from:Lerp(entry.to, glide))
					entry.rig.place(facing(p, entry.to - entry.from))
				end
				if t >= beat("SkiersTo") and once("SkierPowder") then
					skierEmitter:Emit(30)
				end
			end
			-- 6c : les pièces filent en tournant, l'une après l'autre.
			local coinSpan = math.max(beat("CoinTo") - beat("CoinFrom"), 1e-3)
			for _, entry in coins do
				local start = beat("CoinFrom") + entry.delay
				local u = math.clamp((t - start) / (coinSpan - 0.28), 0, 1)
				local visible = t >= start and t < beat("CoinTo") + 0.1
				entry.part.Transparency = if visible then 0 else 1
				local position = entry.from:Lerp(entry.to, u) + up * (2.5 * math.sin(math.pi * u))
				entry.part.CFrame = CFrame.new(position) * CFrame.Angles(0, t * 14 + entry.delay * 20, 0)
			end
			-- 6d : le télésiège repart (léger recul du siège au démarrage, la neige tombe du siège).
			if useChair and t >= beat("LiftFrom") then
				local u = math.clamp((t - beat("LiftFrom")) / math.max(beat("LiftTo") - beat("LiftFrom"), 1e-3), 0, 1)
				local travel = LIFT_TRAVEL * u * u * (3 - 2 * u)
				poseChair(-downLine * travel, math.rad(-9) * math.sin(math.pi * math.min(u * 1.6, 1)))
				if once("LiftPowder") then
					liftEmitter:Emit(30)
				end
			end
			-- 7a : skieurs sur la pente.
			if t >= beat("SlopeFrom") then
				local u =
					math.clamp((t - beat("SlopeFrom")) / math.max(beat("FutureEnd") - beat("SlopeFrom"), 1e-3), 0, 1)
				for _, entry in slopeSkiers do
					if not entry.shown then
						entry.shown = true
						showFigure(entry.rig, future)
					end
					local p = onGround(ctx, entry.from:Lerp(entry.to, u))
					entry.rig.place(facing(p, entry.to - entry.from))
				end
			end
		elseif futureShown and t >= beat("FutureEnd") then
			finishFuture()
			if useChair and not chairHome then
				chairHome = true
				restoreChair()
			end
		end
		if useChair and not chairHome and t >= nightEnd and t < beat("LiftFrom") then
			-- Entre la nuit et le montage : siège immobile à sa place.
			chairHome = true
			for _, entry in swinging do
				if entry.part.Parent then
					entry.part.CFrame = entry.home
				end
			end
		end
		if plateHidden and t >= platesBack then
			plateHidden = false
			setPlateHidden(plate, false)
		end
		-- Fin : lanterne qui s'allume, empreintes en stop motion jusqu'à la plaque, texte de la plaque en Rebond 12.
		if t >= beat("LanternOn") then
			local pulse = math.clamp((t - beat("LanternOn")) / 0.6, 0, 1)
			lantern.Transparency = 0.35 + 0.5 * pulse
			lanternLight.Brightness = 3 * (1 - 0.5 * pulse)
			local frames = ShotRules.Frame(t - beat("LanternOn"))
			local total = #footprints
			local span = math.max(ShotRules.Frame(beat("FootprintsTo") - beat("LanternOn")), 1)
			local shown = math.min(total, math.ceil(total * (frames + 1) / span))
			for index, part in footprints do
				part.Transparency = if index <= shown then 0.3 else 1
			end
		end
		local states = ShotRules.TextFrame(labelEvent, t, 1, ctx.reduced)
		local state = if states then states[1] else nil
		billboard.Enabled = state ~= nil and state.alpha > 0
		if state then
			labelScale.Scale = math.max(state.scale, 0.01)
			plateLabel.Rotation = state.rotation
			plateLabel.TextTransparency = 1 - state.alpha
		end
	end

	local function cleanup()
		setClosingLit(false)
		setNight(false)
		night:Destroy()
		morning:Destroy()
		warm:Destroy()
		setLocalHidden(realCurtain, false)
		setPlateHidden(plate, false)
		finishMeet()
		finishFuture()
		setLocalHidden(realCharacter, false)
		restoreChair()
		for _, holder in { platePowder, cabinPowder, skierPowder, liftPowder } do
			if holder.Parent then
				holder:Destroy()
			end
		end
	end

	setClosingLit(true) -- plan 1 éclairé dès la 1re image (éteint par update à StormEnd, rendu par cleanup)

	return {
		subjects = subjects,
		gameCamera = landing,
		gameFocus = focus,
		update = update,
		finish = function(_skipped: boolean) end,
		cleanup = cleanup,
	}
end

-- Réglage « désactivées » : fondu depuis le noir sur l'avatar tourné vers la plaque, bannière non bloquante 3 s.
function OpeningScene.Disabled(ctx: SceneContext)
	local landing = OpeningScene.Landing(ctx)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CFrame = landing
	end
	-- DEC-190 : plus de bannière « Une lettre de Steve : Suis la Lueur bleue » (les empreintes le montrent, Marcel parle).
end

return OpeningScene
