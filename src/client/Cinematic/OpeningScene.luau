--!strict
-- OpeningScene : scène de l'ouverture v2.1 (8 s) : sujets (Émile, panneau, siège, Marcel, sommet, plaque, cabane, comptoir, avatar), accessoires locaux et leur jeu image par image (nuit, rideau, Lueur, lettre, gestes « demain » au ralenti, empreintes, lanterne, texte de la plaque). Propriétaire : lead-luau-developer.
--
-- Planche : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 §1.2, §1.3 ; temps : Config/CinematicShots.Opening.beats.
-- Tout est LOCAL (Props) ; le vrai personnage n'est jamais déplacé (copies locales en 4a et 4c ; pendant le plan 4,
-- il est seulement masqué localement par LocalTransparencyModifier, rendu à 0 ensuite). Vraies pièces masquées
-- localement et rendues à la fin : rideau de la gare (plan 1), plaques Pad_* (plans 1 à 4).
-- Positions : vrais modèles quand ils existent (rideau de Station.Heritage.Heritage_OldStation, plaque du chantier,
-- Massif.Summit), sinon gabarit (Config/Heritage, Config/ValleyTemplate.Spots, Cinematics.MassifFallbackLocal).
-- Plan 3 (E2, CINEMATIQUE_OUVERTURE_V2 v2.2 §8, 2026-12-07) : le siège montré est CELUI DU VRAI VESTIGE du vieux
-- télésiège (Config/Heritage.OldChairlift, x ≈ -125 m, sous-modèle « HangingChair » de HeritageModels), sur son câble :
-- le plan s'ouvre sur ce siège qui se balance (balancé localement, remis en place à la fin), puis le travelling longe
-- la vieille ligne côté +X, vire vers le quai (le panneau « STATION FERMÉE » passe dans le regard) et freine sur
-- Marcel ; même durée (3,0 -> 5,0 s). Vestige pas encore chargé chez le client : même point calculé sur le gabarit
-- (HeritageModels.HangingChairPivot) et siège-accessoire avec son câble. La vraie buvette n'est pas sur le trajet.
-- La plaque est là où le serveur la pose : ≈ 12,6 m du point d'apparition depuis DEC-053 (Spawn recalé ; 36 m
-- avant), la caméra de fin (Landing) se recalcule sur l'avatar et la plaque. Marcel n'existe pas encore dans le monde :
-- il n'apparaît qu'au plan 3 (pas de « Marcel lève la main » au plan 5).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Buildings = require(Config:WaitForChild("Buildings"))
local Cinematics = require(Config:WaitForChild("Cinematics"))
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
local ShotRules = require(Utilities:WaitForChild("ShotRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Strings = require(UI:WaitForChild("Strings"))

local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

local PADATTR = ClientContract.PadAttributes
local NIGHT_CLOCK = 0.5
local FOOT_STEP = 3.5 -- comme UI/PadGuide (relais sans saut à la fin)
local FOOT_MAX = 18
local FOOT_CLOSE = 7.5
local LAMP_SCALE = 3 -- lampadaires vus de loin (plan 2)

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

type Plate = { position: Vector3, padId: string, price: number, parts: { BasePart } }

local function findPlate(ctx: SceneContext): Plate
	local station = ctx.world.station
	local fallbackSpot = ValleyTemplate.Spots.PadWork
	local plate: Plate = {
		position = ctx.toWorld(fallbackSpot.x, fallbackSpot.z),
		padId = "OpenSlope",
		price = 0,
		parts = {},
	}
	if station then
		for _, child in station:GetChildren() do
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
	local counter = ValleyTemplate.Spots.Counter
	-- Plan 3 (E2) : le vrai siège du vieux télésiège (x ≈ -125 m) doit être chargé pour être montré.
	local localPivot = HeritageModels.HangingChairPivot()
	local base = chairTemplateBase(ctx)
	local chair = if localPivot then (base * localPivot).Position else base.Position
	return {
		ctx.toWorld(gare.x, gare.z),
		ctx.toWorld(0, 480),
		ctx.toWorld(counter.x, counter.z),
		chair,
	}
end

-- ===== Petites aides =====

local function setLocalHidden(parts: { BasePart }, hidden: boolean)
	for _, part in parts do
		if part.Parent then
			part.LocalTransparencyModifier = if hidden then 1 else 0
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

function OpeningScene.Build(ctx: SceneContext): Scene
	local world = ctx.world
	local seq = ctx.sequence
	local beats = seq.beats
	local slows = seq.slows
	local origin = world.origin
	local up = Vector3.yAxis
	local valleyZ = flat(origin:VectorToWorldSpace(Vector3.zAxis))
	local downhill = -valleyZ

	local landing, focus = OpeningScene.Landing(ctx)
	local plate = findPlate(ctx)
	local gare = findGare(ctx)
	local outward = gare.outward
	local right = outward:Cross(up)

	-- Sujets.
	local emilePos = onGround(ctx, gare.center + outward * 3.5)
	local marcelPos = onGround(ctx, gare.center + outward * 5 - right * 6)
	local signSpec = Heritage.Specs.ClosedSign
	local signPos = ctx.toWorld(signSpec.x, signSpec.z)
	-- Plan 3 (E2) : siège du vrai vestige ; trajet le long de la vieille ligne, côté +X (hors des pylônes et des
	-- câbles : 8 puis 6 studs du câble), puis virage vers le quai. Line1 : 40 m sous le siège ; Line2 : 20 m sous le
	-- pylône du bas ; Line3 : à mi-chemin du point d'approche de Marcel (Marcel(14, _, -24) de Config/CinematicShots).
	local chair = findChair(ctx)
	local chairSpec = Heritage.Specs.OldChairlift
	local downLine = -flat(chair.pivot.LookVector)
	local chairLocal = chair.base:PointToObjectSpace(chair.pivot.Position)
	local marcelCF = facing(marcelPos, outward)
	local approach = onGround(ctx, pointOf(marcelCF, 14, 0, -24))
	local line1 = onGround(ctx, chair.base * Vector3.new(chairLocal.X + 8, 0, chairLocal.Z - 100))
	local line2 = onGround(ctx, chair.base * Vector3.new(chairLocal.X + 6, 0, -chairSpec.size.Y / 2 - 50))
	local line3 = onGround(ctx, line2:Lerp(approach, 0.5))
	local summit = summitPosition(ctx)
	local padCF = facing(plate.position, downhill)
	local rentalSpot = ValleyTemplate.Emplacements.Rental_A -- place de la location du Réveil (B6)
	local rentalCenter = ctx.toWorld(rentalSpot.x, rentalSpot.z)
	local rentalSpec = Buildings.Specs.Rental
	local rentalDepth = if rentalSpec then rentalSpec.footprint.Y else 14
	local rentalFront = onGround(ctx, rentalCenter + downhill * (rentalDepth / 2))
	local counterSpot = ValleyTemplate.Spots.Counter
	local counterPos = onGround(ctx, ctx.toWorld(counterSpot.x, counterSpot.z) + valleyZ * 3)
	local subjects: { [string]: CFrame } = {
		Emile = facing(emilePos, -outward),
		Marcel = marcelCF,
		Sign = facing(signPos, outward),
		Seat = facing(chair.pivot.Position, downLine), -- point d'accroche sur le câble, face au bas de la ligne
		Line1 = facing(line1, line2 - line1),
		Line2 = facing(line2, line3 - line2),
		Line3 = facing(line3, approach - line3),
		Summit = facing(summit, -valleyZ),
		Pad = padCF,
		Rental = facing(rentalFront, downhill),
		Counter = facing(counterPos, downhill),
		Land = facing(focus, plate.position - focus),
	}

	-- Éclairage (local) : nuit, puis couleurs chaudes du plan 4.
	local savedClock = Lighting.ClockTime
	local night = colorEffect("MET_CinematicNight", {
		Brightness = -0.12,
		Contrast = 0.15,
		Saturation = -0.7,
		TintColor = Color3.fromRGB(175, 195, 235),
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

	-- Plan 2 : deux vieux lampadaires sur la ligne du regard, la Lueur au sommet.
	local view = ctx.toWorld(0, 480) + up * 200
	local lamps: { Model } = {}
	for _, fraction in { 0.42, 0.5 } do
		local p = view:Lerp(summit, fraction)
		local ground = onGround(ctx, p)
		local lineY = p.Y
		local distance = (p - view).Magnitude
		local bottom = lineY - distance * math.tan(math.rad(25)) * 0.7
		local base = if ground.Y >= bottom then ground else Vector3.new(p.X, bottom, p.Z)
		local lamp = Props.StreetLamp(CFrame.new(base))
		lamp:ScaleTo(LAMP_SCALE)
		table.insert(lamps, lamp)
	end
	local glow, halo = Props.Glow(summit + up * 12)
	local glowCore = glow:FindFirstChild("Core") :: BasePart?
	local glowSize = if glowCore then glowCore.Size else Vector3.one * 14

	-- Plan 3 : Marcel, la lettre, le vieux siège suspendu.
	local marcel = Props.Mannequin("Marcel", {
		skin = Props.Colors.SkinOld,
		coat = Props.Colors.Brown,
		pants = Props.Colors.Charcoal,
		hat = Props.Colors.Charcoal,
		moustache = true,
		lantern = true,
		notebook = true,
	})
	Props.Place(marcel, subjects.Marcel)
	local letter = Props.Letter(ctx.text("Letter"))
	local letterCamera = marcelPos + up * 5 + outward * 7
	-- Le siège du vrai vestige se balance autour de sa pince (axe en travers du câble) : ses pièces sont déplacées
	-- LOCALEMENT (rien n'est répliqué) et remises à leur place à la fin du plan 3 ou au nettoyage. Repli : siège-
	-- accessoire pendu entre les deux sommets de la portée (Props.HangingSeat : câble, pylône, siège).
	local seatModel: Model? = nil
	local seatFrame = chair.pivot
	local swinging: { { part: BasePart, rel: CFrame, home: CFrame } } = {}
	local function addSwinging(part: BasePart)
		table.insert(swinging, { part = part, rel = seatFrame:ToObjectSpace(part.CFrame), home = part.CFrame })
	end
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
		-- Tout ce qui pend se balance (remplaçant : Seat, Hanger ; modèle P7 : Seat, Hanger, Frame, SeatSnow).
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Cable" and part.Name ~= "Pylon" then
				addSwinging(part)
			end
		end
	end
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

	-- Plan 4 : plaque, copies de l'avatar, cabane qui sort de la neige, skieurs, comptoir et pièce.
	local future = Instance.new("Folder")
	future.Name = "Future"
	future.Parent = Props.Folder()
	local plaque = Props.Plaque(padCF)
	plaque.Parent = future
	local copyPad, rootHeight = Props.AvatarCopy(world.character)
	local copyCounter = Props.AvatarCopy(world.character)
	local fallbackPad: Props.Rig? = nil
	local fallbackCounter: Props.Rig? = nil
	if copyPad == nil then
		fallbackPad = Props.Mannequin("Avatar", { coat = Props.Colors.Red })
	end
	if copyCounter == nil then
		fallbackCounter = Props.Mannequin("Avatar", { coat = Props.Colors.Red })
	end
	local padPowder, padEmitter = Props.Powder(padCF * CFrame.new(0, 0.6, -3))
	local cabin = BuildingModels.Create("Rental", 1)
	local cabinParts: { { part: BasePart, target: CFrame, delay: number } } = {}
	local cabinDrop = 12
	if cabin then
		for _, descendant in cabin:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
			end
		end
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
		cabin.Parent = future
	end
	local cabinPowder, cabinEmitter = Props.Powder(CFrame.new(rentalCenter + up * 1))
	local skiers: { Props.Rig } = {}
	for index = 1, 3 do
		local rig = Props.Mannequin("Skier", {
			coat = if index == 2 then Props.Colors.Red else Props.Colors.Navy,
			pants = Props.Colors.Charcoal,
			hat = if index == 3 then Props.Colors.Red else Props.Colors.White,
			skis = true,
		})
		rig.model.Parent = future
		table.insert(skiers, rig)
	end
	local client = Props.Mannequin("Skier", { coat = Props.Colors.Navy, hat = Props.Colors.Red })
	client.model.Parent = future
	local clientCF = subjects.Counter * CFrame.new(0, 0, -7) * CFrame.Angles(0, math.pi, 0)
	Props.Place(client, clientCF)
	Props.PoseArm(client, "Right", 80)
	local coin = Props.Coin()
	coin.Parent = future
	local coinFrom = Props.HandOf(client, "Right", 80)
	local coinTo = (subjects.Counter * CFrame.new(0.6, 3.6, -1.4)).Position
	local function placeCopy(copy: Model?, fallback: Props.Rig?, feet: CFrame)
		if copy then
			placeByRoot(copy, feet * CFrame.new(0, rootHeight, 0))
			copy.Parent = future
		elseif fallback then
			Props.Place(fallback, feet)
			fallback.model.Parent = future
		end
	end
	placeCopy(copyCounter, fallbackCounter, subjects.Counter)
	placeCopy(copyPad, fallbackPad, padCF * CFrame.new(0, 1.4, 0))
	coin.CFrame = CFrame.new(coinFrom)
	for index, rig in skiers do
		local p = subjects.Rental * CFrame.new(-18 + 7 * index, 0, 24 + 4 * index)
		Props.Place(rig, facing(onGround(ctx, p.Position), subjects.Rental.RightVector))
	end
	local realCharacter = characterParts(world.character)
	setLocalHidden(plate.parts, true)

	-- Plan 5 : empreintes (comme UI/PadGuide), lanterne de la plaque, texte de la plaque.
	local feet = onGround(ctx, world.root.Position)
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
		{ id = "PlateLabel", key = "", style = "Bounce", slot = "High", at = beats.PlateLabel, out = 1e9 }

	-- ===== Image par image =====

	local emitted: { [string]: boolean } = {}
	local futureShown = true
	local function once(name: string): boolean
		if emitted[name] then
			return false
		end
		emitted[name] = true
		return true
	end

	local function update(t: number)
		local rate = ShotRules.PropRate(slows, t)
		local camera = Workspace.CurrentCamera
		-- Nuit (plans 1 et 2), tempête qui suit la caméra.
		setNight(t < beats.NightEnd)
		storm.TimeScale = rate
		storm.Rate = if t < 1.5 then 450 elseif t < beats.NightEnd then 120 else 0
		if camera then
			stormHolder.CFrame = camera.CFrame * CFrame.new(0, 6, -16)
		end
		-- Rideau : levé, se décroche, tombe au ralenti, frappe le sol sur le temps 3.
		if t < 1.5 then
			local u = ShotRules.PropProgress(slows, t, beats.CurtainFrom, beats.CurtainHit)
			local height = 0.8 + (gare.height - 0.8) * u * u
			curtain.Size = Vector3.new(gare.width, height, 0.4)
			curtain.CFrame = CFrame.lookAt(curtainTop - up * (height / 2), curtainTop - up * (height / 2) + outward)
			local arms = if t < beats.CurtainFrom then 165 elseif t < beats.CurtainHit then 165 - 95 * u else 20
			Props.PoseArm(emile, "Right", arms)
			Props.PoseArm(emile, "Left", arms)
		elseif curtain.Parent then
			curtain:Destroy()
			emile.model:Destroy()
			setLocalHidden(realCurtain, false)
		end
		-- Lampadaires (s'éteignent l'un après l'autre) et Lueur (s'allume au flash, respire au ralenti).
		if #lamps > 0 then
			Props.SetLight(lamps[1], t < beats.LampOff1)
			if lamps[2] then
				Props.SetLight(lamps[2], t < beats.LampOff2)
			end
		end
		local glowOn = t >= beats.GlowOn and t < beats.NightEnd
		halo.Enabled = glowOn
		if glowCore then
			glowCore.Transparency = if glowOn then 0 else 1
			local light = glowCore:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = glowOn
			end
			local breath = 1
				+ 0.35 * math.sin(math.pi * ShotRules.PropProgress(slows, t, beats.GlowOn, beats.GlowBreathEnd))
			glowCore.Size = glowSize * breath
			halo.Size = UDim2.fromOffset(260 * breath, 260 * breath)
		end
		if t >= beats.NightEnd and #lamps > 0 then
			for _, lamp in lamps do
				lamp:Destroy()
			end
			lamps = {}
			glow:Destroy()
		end
		-- Plan 3 : le siège se balance ; Marcel tend la lettre qui se déplie au ralenti.
		if t < beats.FutureFrom then
			local swing = math.rad(12) * math.sin(ShotRules.PropTime(slows, t) * 3.2)
			local pivot = seatFrame * CFrame.Angles(swing, 0, 0)
			for _, entry in swinging do
				if entry.part.Parent then
					entry.part.CFrame = pivot * entry.rel
				end
			end
			local u = ShotRules.PropProgress(slows, t, beats.LetterFrom, beats.LetterTo)
			local arm = 15 + 65 * u
			Props.PoseArm(marcel, "Right", arm)
			local hand = Props.HandOf(marcel, "Right", arm)
			local height = 1.15 + 1.15 * u
			letter.Size = Vector3.new(1.7, height, 0.05)
			local center = hand + up * (height / 2 - 0.1) + outward * 0.3
			letter.CFrame = CFrame.lookAt(center, letterCamera)
		elseif marcel.model.Parent then
			marcel.model:Destroy()
			letter:Destroy()
			restoreChair()
		end
		-- Plan 4 : « demain », couleurs chaudes ; le vrai personnage est masqué localement (sa copie joue).
		local inFuture = t >= beats.FutureFrom and t < beats.FutureEnd
		warm.Enabled = inFuture
		setLocalHidden(realCharacter, inFuture)
		if inFuture then
			-- 4a : la botte se pose, la plaque s'enfonce au ralenti (gerbe de poudreuse).
			local landing01 = math.clamp((t - beats.FutureFrom) / (beats.BootDown - beats.FutureFrom), 0, 1)
			local lift = 0.9 * (1 - ShotRules.Ease({ name = "Coup" }, landing01))
			local sink = 0.45 * ShotRules.PropProgress(slows, t, beats.BootDown, beats.PlateTo)
			plaque:PivotTo(padCF * CFrame.new(0, -sink, 0))
			placeCopy(copyPad, fallbackPad, padCF * CFrame.new(0, 0.5 + lift - sink, 0))
			padEmitter.TimeScale = rate
			if t >= beats.BootDown and once("PadPowder") then
				padEmitter:Emit(35)
			end
			-- 4b : la cabane sort de la neige pièce par pièce ; trois skieurs passent au fond.
			local rise = ShotRules.PropProgress(slows, t, 5.5, beats.CabinTo)
			for _, entry in cabinParts do
				local local01 = math.clamp((rise - entry.delay) / 0.75, 0, 1)
				local eased = 1 - (1 - local01) ^ 3
				entry.part.CFrame = entry.target - up * (cabinDrop * (1 - eased))
			end
			cabinEmitter.TimeScale = rate
			if t >= 5.5 and once("CabinPowder") then
				cabinEmitter:Emit(25)
			end
			if t >= beats.CabinTo and once("CabinPouf") then
				cabinEmitter:Emit(30)
			end
			local walk = ShotRules.PropProgress(slows, t, 5.5, 6.0)
			for index, rig in skiers do
				local p = subjects.Rental * CFrame.new(-18 + 7 * index + 10 * walk, 0, 24 + 4 * index)
				Props.Place(rig, facing(onGround(ctx, p.Position), subjects.Rental.RightVector))
			end
			-- 4c : la pièce saute et tourne au ralenti jusqu'à la main de l'avatar.
			local u = ShotRules.PropProgress(slows, t, beats.CoinFrom, beats.CoinTo)
			local position = coinFrom:Lerp(coinTo, u) + up * (3.2 * math.sin(math.pi * u))
			coin.CFrame = CFrame.new(position) * CFrame.Angles(0, ShotRules.PropTime(slows, t) * 14, 0)
		elseif t >= beats.FutureEnd and futureShown then
			futureShown = false
			future:Destroy()
			padPowder:Destroy()
			cabinPowder:Destroy()
			setLocalHidden(plate.parts, false)
		end
		-- Plan 5 : lanterne qui s'allume, empreintes en stop motion, texte de la plaque en Rebond 12.
		if t >= beats.LanternOn then
			local pulse = math.clamp((t - beats.LanternOn) / 0.6, 0, 1)
			lantern.Transparency = 0.35 + 0.5 * pulse
			lanternLight.Brightness = 3 * (1 - 0.5 * pulse)
			local frames = ShotRules.Frame(t - beats.LanternOn)
			local total = #footprints
			local span = math.max(ShotRules.Frame(beats.FootprintsTo - beats.LanternOn), 1)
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
		setNight(false)
		night:Destroy()
		warm:Destroy()
		setLocalHidden(realCurtain, false)
		setLocalHidden(plate.parts, false)
		setLocalHidden(realCharacter, false)
		restoreChair()
	end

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
	SequencePlayer.ShowBanner(ctx.text("DisabledBanner"), 3, true)
end

return OpeningScene
