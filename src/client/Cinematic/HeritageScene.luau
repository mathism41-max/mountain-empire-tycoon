--!strict
-- HeritageScene : scène de « L'héritage d'Émile » (DEC-109, 45,5 s) : sujets de la caméra, personnages R15 animés, kit « gros plan » du téléski (poulie, levier, neuf puis rouillé), guichet et banc d'Émile, hivers en fondus sur place, nuit et lanterne, mains du joueur, poudre dorée, lampes de la ligne, fenêtre de la gare historique ; tout ce qui est caché est rendu à la fin. Propriétaire : lead-luau-developer.
--
-- Découpage : docs/narrative/CINEMATIQUE_HERITAGE.md (§1.1 sujets, §2 planche, §5 règles de tournage). Tout est LOCAL
-- (vu par ce joueur seul) ; le serveur ne bouge rien, la station continue de tourner.
-- Modèles de l'Art (import du 2026-12-09, Props.ASSETS) : rigs R15 EmileYoung / EmileOld / ChildPerche, kit Cinematic
-- (MET_Cine_Pulley_New / _Rusty, _Lever_New / _Rusty, _ChaletWindow_Lit, _Perche_New ; repères dans la Part `Markers`).
-- Absent : repli en volumes simples (la cinématique se joue toujours, sans erreur).
-- Placement : le kit est posé À CÔTÉ de la gare aval du vrai téléski (KIT_SIDE studs à sa gauche, vu de l'aval), pour ne
-- jamais la traverser ; TBarFoot = pied du mât du kit. Le vrai téléski : premier téléski du joueur (LiftAttributes),
-- sinon la ligne conseillée par défaut.
-- Caché (§5.1) : plans 2 à 5 (t < 31) : la station construite et les clients (LocalTransparencyModifier) ; plans 6 à 7b
-- (31 <= t < 39,75) : le vrai téléski (la gare rouillée locale est à sa place). Les personnages des joueurs : PlayerHider.
-- Gestes : calendrier Config/HeritageCinematic.Plays (AnimationBank : position imposée, 1re pose avant le fondu).
--
-- API : HeritageScene.Build(ctx, tier): Scene ; HeritageScene.StreamPoints(ctx): { Vector3 }
--   Scene.subjects (sujets ShotRules) ; Scene.keyPoint(name): Vector3? (sujet clé, risque 7) ; Scene.update(t, propT)
--   Scene.gameCamera / gameFocus (caméra de fin, face au téléski réparé) ; Scene.cleanup()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Heritage = require(Config:WaitForChild("Heritage"))
local HeritageCinematic = require(Config:WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))

local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))
local AnimationBank = require(script.Parent:WaitForChild("Heritage"):WaitForChild("AnimationBank"))
local ParticleBudget = require(script.Parent:WaitForChild("Heritage"):WaitForChild("ParticleBudget"))

type SceneContext = SequencePlayer.SceneContext
type Tier = HeritageCinematic.Tier

export type Scene = {
	subjects: { [string]: CFrame },
	gameCamera: CFrame,
	gameFocus: Vector3,
	keyPoint: (name: string) -> Vector3?,
	update: (t: number, propT: number) -> (),
	cleanup: () -> (),
}

local LATTR = ClientContract.LiftAttributes
local COLORS = Props.Colors
local WARM = Color3.fromHex("FFB65C")
local GOLD = Color3.fromHex("FFD27A")

local KIT_SIDE = -12 -- studs : le kit à gauche de la vraie gare aval (vu de l'aval)
local LEVER_OFFSET = CFrame.new(-7.5, 0, -4) -- levier : à gauche du mât, un peu en aval
local WHEEL_SPEED = 1.6 -- rad/s : poulie en marche
local PERCH_SPEED = 5 -- studs/s : montée des perches
local CABLE_HEIGHT = 21 -- studs au-dessus du sol (pince des perches à 19,5 + 1,5)
local CABLE_LENGTH = 150 -- studs : longueur du câble local
local DEFAULT_BOTTOM = Vector2.new(32, 12) -- mètres : ligne conseillée si le joueur n'a pas de téléski
local DEFAULT_TOP = Vector2.new(34, 285)
local LAMP_COUNT = 6

local player = Players.LocalPlayer

local HeritageScene = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

-- Premier téléski du joueur : (gare aval, gare amont, modèle) en mètres du repère de la vallée.
local function findLift(ctx: SceneContext): (Vector2, Vector2, Model?)
	local station = ctx.world.station
	if station then
		for _, item in station:GetDescendants() do
			if item:IsA("Model") and item:GetAttribute(LATTR.LiftId) ~= nil then
				local kind = item:GetAttribute(LATTR.LiftKind)
				local owner = item:GetAttribute(LATTR.OwnerUserId)
				local bx, bz = item:GetAttribute(LATTR.BottomX), item:GetAttribute(LATTR.BottomZ)
				local tx, tz = item:GetAttribute(LATTR.TopX), item:GetAttribute(LATTR.TopZ)
				if
					kind ~= "Chair"
					and (owner == nil or owner == player.UserId)
					and typeof(bx) == "number"
					and typeof(bz) == "number"
					and typeof(tx) == "number"
					and typeof(tz) == "number"
				then
					return Vector2.new(bx, bz), Vector2.new(tx, tz), item
				end
			end
		end
	end
	return DEFAULT_BOTTOM, DEFAULT_TOP, nil
end

local function marker(model: Instance?, name: string): CFrame?
	local host = if model then model:FindFirstChild("Markers") else nil
	local att = if host then host:FindFirstChild(name) else nil
	return if att and att:IsA("Attachment") then att.WorldCFrame else nil
end

local function partsOf(root: Instance): { BasePart }
	local list: { BasePart } = {}
	if root:IsA("BasePart") then
		table.insert(list, root)
	end
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(list, item)
		end
	end
	return list
end

-- ===== Visibilité locale (LocalTransparencyModifier : rendu à 0 au nettoyage) =====

type Fadeable = { parts: { BasePart }, decals: { Decal }, lights: { Light }, alpha: number }
type Group = { parts: { BasePart }, rel: { CFrame }, axis: CFrame }
type ActorState = { entries: { HeritageCinematic.Play }, tracks: { [number]: AnimationTrack? }, current: number? }

local function fadeable(model: Instance): Fadeable
	local decals: { Decal } = {}
	local lights: { Light } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Decal") then
			table.insert(decals, item)
		elseif item:IsA("Light") then
			table.insert(lights, item)
		end
	end
	return { parts = partsOf(model), decals = decals, lights = lights, alpha = -1 }
end

-- alpha 1 = visible, 0 = caché (fondu sur place si entre les deux).
local function setAlpha(item: Fadeable, alpha: number)
	alpha = math.clamp(alpha, 0, 1)
	if math.abs(item.alpha - alpha) < 1e-3 then
		return
	end
	item.alpha = alpha
	local modifier = 1 - alpha
	for _, part in item.parts do
		if part.Transparency < 1 then
			part.LocalTransparencyModifier = modifier
		end
	end
	for _, decal in item.decals do
		decal.LocalTransparencyModifier = modifier
	end
	for _, light in item.lights do
		light.Enabled = alpha > 0.5
	end
end

-- ===== Personnages =====

local function rig(assetName: string, fallback: string, style: Props.MannequinStyle): Model
	local model = Props.FromAsset(assetName)
	if model then
		model.Parent = Props.Folder()
		return model
	end
	return Props.Mannequin(fallback, style).model
end

local function placeRig(model: Model, at: Vector3, facing: Vector3)
	model:PivotTo(CFrame.lookAt(at, at + flat(facing)))
end

-- ===== Effets =====

local function emitter(at: CFrame, props: { [string]: any }): (Part, ParticleEmitter)
	local holder = Props.Part(Props.Folder(), "Prop_HeritageFx", Vector3.new(1, 1, 1), at, COLORS.White)
	holder.Transparency = 1
	local fx = Instance.new("ParticleEmitter")
	fx.Rate = 0
	for key, value in props do
		(fx :: any)[key] = value
	end
	fx.Parent = holder
	return holder, fx
end

local function sequenceOf(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

function HeritageScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local bottom, top = findLift(ctx)
	local counter = ValleyTemplate.Spots.Counter
	local old = Heritage.Specs.OldStation
	return {
		ctx.toWorld(bottom.X, bottom.Y),
		ctx.toWorld((bottom.X + top.X) / 2, (bottom.Y + top.Y) / 2),
		ctx.toWorld(counter.x, counter.z),
		ctx.toWorld(old.x, old.z),
		ctx.toWorld(-5, -125),
	}
end

function HeritageScene.Build(ctx: SceneContext, tier: Tier): Scene
	local world = ctx.world
	local function ground(p: Vector3): Vector3
		local y = world.groundAt(p.X, p.Z)
		return Vector3.new(p.X, if typeof(y) == "number" then y else p.Y, p.Z)
	end

	-- ----- Repères -----
	local bottomM, topM, liftModel = findLift(ctx)
	local liftBottom = ctx.toWorld(bottomM.X, bottomM.Y)
	local liftTop = ctx.toWorld(topM.X, topM.Y)
	local up = flat(liftTop - liftBottom) -- +Z du pied du mât : la ligne qui monte
	local liftFoot = CFrame.lookAt(liftBottom, liftBottom - up)
	local kitFoot = CFrame.new(ground((liftFoot * CFrame.new(KIT_SIDE, 0, 0)).Position)) * liftFoot.Rotation
	local leverFoot = CFrame.new(ground((kitFoot * LEVER_OFFSET).Position)) * kitFoot.Rotation
	local counterSpot = ValleyTemplate.Spots.Counter
	local counterPos = ctx.toWorld(counterSpot.x, counterSpot.z)
	-- Vers le parking : z de la vallée décroissant (la ligne monte vers +z).
	local downhill = flat((world.origin * CFrame.new(0, 0, -10)).Position - world.origin.Position)
	local counterFoot = CFrame.lookAt(counterPos, counterPos + downhill)
	local benchFoot = CFrame.new(ground((counterFoot * CFrame.new(4, 0, -4)).Position)) * counterFoot.Rotation

	-- ----- Kit « gros plan » du téléski (neuf : passé ; rouillé : présent) -----
	local function kit(name: string, at: CFrame): Model?
		local model = Props.FromAsset(name)
		if model then
			model:PivotTo(at)
			model.Parent = Props.Folder()
		end
		return model
	end
	local pulleyNew = kit("PulleyNew", kitFoot)
	local pulleyRusty = kit("PulleyRusty", kitFoot)
	local leverNew = kit("LeverNew", leverFoot)
	local leverRusty = kit("LeverRusty", leverFoot)
	local fallbackKit: Model? = nil
	if pulleyNew == nil then
		-- Repli : mât, poulie et palier en volumes simples.
		local model = Instance.new("Model")
		model.Name = "Prop_HeritageKitFallback"
		Props.Part(
			model,
			"Mast",
			Vector3.new(1.2, 4, 1.2),
			kitFoot * CFrame.new(0, 2, 0),
			COLORS.Iron,
			Enum.Material.Metal
		)
		Props.Part(
			model,
			"_Wheel_",
			Vector3.new(0.6, 8, 8),
			kitFoot * CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.Iron,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		Props.Part(
			model,
			"Bearing",
			Vector3.new(1, 0.8, 1.4),
			kitFoot * CFrame.new(0, 3.8, -0.7),
			COLORS.Rust,
			Enum.Material.Metal
		)
		Props.Part(
			model,
			"LeverBox",
			Vector3.new(2.5, 4, 1.5),
			leverFoot * CFrame.new(0, 2, 0),
			COLORS.Wood,
			Enum.Material.WoodPlanks
		)
		model.Parent = Props.Folder()
		fallbackKit = model
	end
	local bolt = marker(pulleyNew or pulleyRusty, "BoltTop") or kitFoot * CFrame.new(0, 3.8, -0.7)
	local boltCF = CFrame.new(bolt.Position) * kitFoot.Rotation
	local hub = (marker(pulleyNew or pulleyRusty, "HubAxis") or kitFoot * CFrame.new(0, 3.75, 0)).Position
	local stand = marker(pulleyNew or pulleyRusty, "Stand") or kitFoot * CFrame.new(0, 0, -5.51)
	local leverStand = marker(leverNew or leverRusty, "Stand") or leverFoot * CFrame.new(1.07, 0, -2.5)
	local leverGrip = (marker(leverNew or leverRusty, "LeverGrip") or leverFoot * CFrame.new(0.3, 4.4, -1.9)).Position
	local lampBulb = (marker(leverNew or leverRusty, "LampBulb") or leverFoot * CFrame.new(1.7, 7.1, -0.75)).Position
	local pylonStand = kitFoot * CFrame.new(0.3, 0, -3.6)

	-- Groupes mobiles : roue (axe Y de HubAxis), levier (axe X de LeverAxis), neige du câble.
	local function group(model: Model?, tags: { string }, axisName: string): Group?
		if model == nil then
			return nil
		end
		local axis = marker(model, axisName)
		if axis == nil then
			return nil
		end
		local out: Group = { parts = {}, rel = {}, axis = axis }
		for _, part in partsOf(model) do
			for _, tag in tags do
				if string.find(part.Name, tag, 1, true) then
					table.insert(out.parts, part)
					table.insert(out.rel, axis:ToObjectSpace(part.CFrame))
					break
				end
			end
		end
		return if #out.parts > 0 then out else nil
	end
	local function turn(g: Group?, rotation: CFrame)
		if g == nil then
			return
		end
		local frame = g.axis * rotation
		for index, part in g.parts do
			part.CFrame = frame * g.rel[index]
		end
	end
	local wheelNew = group(pulleyNew, { "_Wheel_", "_Bolt_" }, "HubAxis")
	local wheelRusty = group(pulleyRusty, { "_Wheel_", "_Bolt_" }, "HubAxis")
	local handleNew = group(leverNew, { "_Lever_" }, "LeverAxis")
	local handleRusty = group(leverRusty, { "_Lever_" }, "LeverAxis")
	local cableSnow: { BasePart } = {}
	if pulleyRusty then
		for _, part in partsOf(pulleyRusty) do
			if string.find(part.Name, "_CableSnow_", 1, true) then
				table.insert(cableSnow, part)
			end
		end
	end
	local onToOff = if leverNew and typeof(leverNew:GetAttribute("MET_LeverOnToOffDeg")) == "number"
		then leverNew:GetAttribute("MET_LeverOnToOffDeg") :: number
		else -70

	-- Câble local (deux brins) des gares d'Émile vers le haut de la ligne.
	local cableModel = Instance.new("Model")
	cableModel.Name = "Prop_HeritageCable"
	local function cablePoint(side: number, d: number): Vector3
		local base = (kitFoot * CFrame.new(side * 4.13, 0, d)).Position
		local start = (kitFoot * CFrame.new(side * 4.13, 3.95, 4.5)).Position
		local high = ground(base) + Vector3.new(0, CABLE_HEIGHT, 0)
		local u = math.clamp((d - 4.5) / 20, 0, 1)
		return start:Lerp(high, u * u * (3 - 2 * u))
	end
	for _, side in { -1, 1 } do
		local last = cablePoint(side, 4.5)
		for d = 10, CABLE_LENGTH, 10 do
			local p = cablePoint(side, d)
			local length = (p - last).Magnitude
			Props.Part(
				cableModel,
				"Cable",
				Vector3.new(length, 0.18, 0.18),
				CFrame.lookAt((p + last) / 2, p) * CFrame.Angles(0, math.rad(90), 0),
				COLORS.Iron,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			)
			last = p
		end
	end
	cableModel.Parent = Props.Folder()

	-- ----- Personnages (rigs R15 de l'Art, sinon mannequins) -----
	local youngStyle: Props.MannequinStyle = { coat = COLORS.Charcoal, hat = COLORS.Navy, scarf = COLORS.Red }
	local oldStyle: Props.MannequinStyle = { coat = COLORS.Charcoal, scarf = COLORS.Red, skin = COLORS.SkinOld }
	local emileBolt = rig("EmileYoung", "Emile", youngStyle)
	placeRig(emileBolt, stand.Position, kitFoot.LookVector * -1)
	local emileCounter = rig("EmileYoung", "Emile", youngStyle)
	placeRig(emileCounter, (counterFoot * CFrame.new(0, 0, 2.5)).Position, counterFoot.LookVector)
	local emileBench = rig("EmileOld", "Emile", oldStyle)
	placeRig(emileBench, benchFoot.Position, benchFoot.LookVector)
	local emileNight = rig("EmileOld", "Emile", oldStyle)
	local child = rig("ChildPerche", "Skier", { coat = COLORS.Red })
	local childPerch = Props.FromAsset("Perche")
	if childPerch then
		childPerch.Parent = Props.Folder()
	end

	-- Copie de l'avatar : seuls avant-bras et mains restent visibles (§5.2) ; repli : bras d'Émile jeune.
	local arms: Model? = nil
	local armsHeight = 0
	local okCopy, copy, height = pcall(Props.AvatarCopy, world.character)
	if okCopy and copy and copy:FindFirstChild("RightLowerArm") then
		arms, armsHeight = copy, height
	else
		if okCopy and copy then
			copy:Destroy()
		end
		arms = rig("EmileYoung", "Emile", youngStyle)
	end
	local armsModel = arms :: Model
	local KEEP = { LeftLowerArm = true, LeftHand = true, RightLowerArm = true, RightHand = true }
	local armsParts: { BasePart } = {}
	for _, part in partsOf(armsModel) do
		local keep = KEEP[part.Name] == true
		part.LocalTransparencyModifier = if keep then 0 else 1
		if keep then
			table.insert(armsParts, part)
		end
	end
	for _, item in armsModel:GetDescendants() do
		if item:IsA("Decal") then
			item.LocalTransparencyModifier = 1
		end
	end
	local function placeArms(at: CFrame)
		armsModel:PivotTo(at * CFrame.new(0, armsHeight, 0))
	end

	-- Silhouette de la fenêtre (§2 plan 8b) : gare historique, fenêtre est.
	local oldSpec = Heritage.Specs.OldStation
	local oldModel: Instance? = nil
	for _, item in world.valley:GetDescendants() do
		if item:IsA("Model") and string.find(item.Name, "OldStation", 1, true) then
			oldModel = item
			break
		end
	end
	local east = flat((world.origin * CFrame.new(10, 0, 0)).Position - world.origin.Position)
	local windowBase: Vector3
	if oldModel and oldModel:IsA("Model") then
		local box, size = oldModel:GetBoundingBox()
		local reach = math.abs(box.RightVector:Dot(east)) * size.X / 2 + math.abs(box.LookVector:Dot(east)) * size.Z / 2
		windowBase = ground(box.Position + east * (reach + 0.4))
	else
		windowBase = ground(ctx.toWorld(oldSpec.x + oldSpec.size.X / 2 + 0.2, oldSpec.z))
	end
	local windowFoot = CFrame.lookAt(windowBase + Vector3.new(0, 3, 0), windowBase + Vector3.new(0, 3, 0) + east)
	local window = kit("ChaletWindow", windowFoot)
	local windowCenter = marker(window, "WindowCenter") or windowFoot * CFrame.new(0, 4.2, 0)
	local silhouette = rig("EmileOld", "Emile", oldStyle)
	local headMarker = marker(window, "SilhouetteHead") or windowFoot * CFrame.new(-0.1, 4.6, 1.12)
	local silhouetteFoot = headMarker * CFrame.new(0, -5.1, 0.6)
	placeRig(silhouette, silhouetteFoot.Position, east)
	local silhouetteRig = silhouette:FindFirstChildOfClass("Humanoid") ~= nil
	local kitSilhouette: BasePart? = nil
	if window then
		for _, part in partsOf(window) do
			if string.find(part.Name, "_Silhouette_", 1, true) then
				kitSilhouette = part
				part.LocalTransparencyModifier = 1 -- montrée au plan 8b seulement si le rig R15 manque
			end
		end
		local roomLight = Instance.new("PointLight")
		roomLight.Color = WARM
		roomLight.Brightness = 2.5
		roomLight.Range = 10
		roomLight.Shadows = tier.lampShadows
		roomLight.Parent = Props.Part(
			Props.Folder(),
			"Prop_HeritageRoomLight",
			Vector3.new(0.4, 0.4, 0.4),
			(marker(window, "RoomLight") or windowFoot * CFrame.new(0, 4.3, 1.3)) * CFrame.new(0, 0, 0.8),
			WARM
		)
	end

	-- ----- Guichet et banc d'Émile, clients, skieurs -----
	local booth = Instance.new("Model")
	booth.Name = "Prop_HeritageBooth"
	Props.Part(
		booth,
		"Counter",
		Vector3.new(8, 3.2, 2),
		counterFoot * CFrame.new(0, 1.6, 1),
		COLORS.Wood,
		Enum.Material.WoodPlanks
	)
	Props.Part(
		booth,
		"Back",
		Vector3.new(8, 7, 0.6),
		counterFoot * CFrame.new(0, 3.5, 4.2),
		COLORS.WoodLight,
		Enum.Material.WoodPlanks
	)
	Props.Part(
		booth,
		"Roof",
		Vector3.new(9, 0.5, 5),
		counterFoot * CFrame.new(0, 7.2, 2.2),
		COLORS.Brown,
		Enum.Material.Wood
	)
	booth.Parent = Props.Folder()
	local shutter = Props.Part(
		Props.Folder(),
		"Prop_HeritageShutter",
		Vector3.new(7.6, 2.4, 0.2),
		counterFoot * CFrame.new(0, 5.6, 0.2),
		COLORS.Shutter,
		Enum.Material.CorrugatedPlate
	)
	local bench = nil :: Instance?
	local assets = ReplicatedStorage:FindFirstChild("MET_Assets")
	local benchAsset = if assets then assets:FindFirstChild("MET_KitV_Bench_Wood", true) else nil
	if benchAsset and (benchAsset:IsA("Model") or benchAsset:IsA("BasePart")) then
		local clone = benchAsset:Clone()
		for _, part in partsOf(clone) do
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
		if clone:IsA("Model") then
			clone:PivotTo(benchFoot)
		else
			(clone :: BasePart).CFrame = benchFoot * CFrame.new(0, (clone :: BasePart).Size.Y / 2, 0)
		end
		clone.Parent = Props.Folder()
		bench = clone
	else
		local model = Instance.new("Model")
		model.Name = "Prop_HeritageBench"
		Props.Part(
			model,
			"Seat",
			Vector3.new(5, 0.4, 1.6),
			benchFoot * CFrame.new(0, 1.6, 0),
			COLORS.Wood,
			Enum.Material.Wood
		)
		Props.Part(
			model,
			"Back",
			Vector3.new(5, 1.4, 0.3),
			benchFoot * CFrame.new(0, 2.6, 0.7),
			COLORS.Wood,
			Enum.Material.Wood
		)
		model.Parent = Props.Folder()
		bench = model
	end
	local benchSnow = Props.Part(
		Props.Folder(),
		"Prop_HeritageBenchSnow",
		Vector3.new(4.8, 0.25, 1.5),
		benchFoot * CFrame.new(0, 1.95, 0),
		COLORS.White,
		Enum.Material.Snow
	)
	local snowSheets = Instance.new("Model")
	snowSheets.Name = "Prop_HeritageSnowSheets"
	for index = -1, 1 do
		local at = ground((counterFoot * CFrame.new(index * 30, 0, 45 + math.abs(index) * 10)).Position)
		Props.Part(
			snowSheets,
			"Sheet",
			Vector3.new(34, 0.5, 50),
			CFrame.new(at + Vector3.new(0, 0.15, 0)) * counterFoot.Rotation,
			COLORS.White,
			Enum.Material.Snow
		)
	end
	snowSheets.Parent = Props.Folder()

	local queue: { Model } = {}
	for index = 1, 4 do
		local customer = Props.Mannequin("Skier", { coat = if index % 2 == 0 then COLORS.Navy else COLORS.Red }).model
		placeRig(customer, (counterFoot * CFrame.new(-1 + index * 0.4, 0, -3 - (index - 1) * 2.2)).Position, -downhill)
		table.insert(queue, customer)
	end
	local skiers: { { model: Model, x: number, phase: number, fade: Fadeable } } = {}
	for index = 1, 8 do
		local skier = Props.Mannequin("Skier", { coat = if index % 3 == 0 then COLORS.Red else COLORS.Navy }).model
		table.insert(skiers, { model = skier, x = -36 + index * 9, phase = index * 1.37, fade = fadeable(skier) })
	end
	local riders: { { model: Model, fade: Fadeable, track: AnimationTrack? } } = {}
	for _ = 1, 4 do
		local rider = Props.Mannequin("Skier", { coat = COLORS.Navy }).model
		table.insert(
			riders,
			{ model = rider, fade = fadeable(rider), track = AnimationBank.Load(rider, "Skier_TBarRide") }
		)
	end
	local liftRiders: { { model: Model, fade: Fadeable } } = {}
	for index = 1, 3 do
		local rider = Props.Mannequin("Skier", { coat = if index == 2 then COLORS.Red else COLORS.Navy }).model
		table.insert(liftRiders, { model = rider, fade = fadeable(rider) })
	end

	-- Lampes de la ligne (plan 7c) : à côté du vrai téléski, allumées du bas vers le haut. Locales à la cinématique :
	-- l'Art doit les ajouter au vrai modèle du téléski restauré (n° 13 du §6), sinon le joueur les voit disparaître.
	local lamps: { { model: Model, fade: Fadeable, lit: boolean } } = {}
	for index = 1, LAMP_COUNT do
		local base = ground(liftBottom + up * (16 * index) + liftFoot.RightVector * -5)
		local lamp = Props.StreetLamp(CFrame.lookAt(base, base + liftFoot.LookVector))
		lamp:ScaleTo(0.6)
		for _, light in lamp:GetDescendants() do
			if light:IsA("PointLight") then
				ParticleBudget.Light(tier, light, 20)
			end
		end
		Props.SetLight(lamp, false)
		table.insert(lamps, { model = lamp, fade = fadeable(lamp), lit = false })
	end

	-- Lanterne d'Émile (plan 5) : seule source chaude.
	local lanternPart = Props.Part(
		Props.Folder(),
		"Prop_HeritageLantern",
		Vector3.new(0.5, 0.7, 0.5),
		CFrame.new(lampBulb),
		WARM,
		Enum.Material.Neon
	)
	local lantern = Instance.new("PointLight")
	lantern.Color = WARM
	lantern.Brightness = 3
	ParticleBudget.Light(tier, lantern, 16)
	lantern.Parent = lanternPart

	-- ----- Particules (x1 / x0,5 / x0,33 selon le niveau, risque 10) -----
	local factor = tier.factor
	local snowHolder, snowFx = emitter(CFrame.identity, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(COLORS.White),
		LightEmission = 0.15,
		Size = NumberSequence.new(0.16),
		Lifetime = NumberRange.new(3, 4.5),
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(0.8, -2.2, 0),
	})
	snowHolder.Size = Vector3.new(70, 2, 50)
	local dustHolder, dustFx = emitter(CFrame.identity, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(GOLD),
		LightEmission = 0.8,
		Size = sequenceOf(0.05, 0.12),
		Transparency = sequenceOf(0.3, 1),
		Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(0.2, 0.6),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.15, 0),
	})
	dustHolder.Size = Vector3.new(14, 8, 10)
	local goldFx: { ParticleEmitter } = {}
	for _, name in { "CableDropLeft", "CableDropRight" } do
		local at = marker(pulleyRusty, name)
			or kitFoot * CFrame.new(if name == "CableDropLeft" then -4.13 else 4.13, 3.95, 4.5)
		local _, fx = emitter(at, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(GOLD),
			LightEmission = 0.7,
			Size = sequenceOf(0.25, 0.08),
			Transparency = sequenceOf(0.1, 1),
			Lifetime = NumberRange.new(1.4, 2.2),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -3, 0),
		})
		table.insert(goldFx, fx)
	end
	local _, rustFx = emitter(CFrame.new(bolt.Position), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(COLORS.Rust),
		Size = sequenceOf(0.08, 0.04),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -12, 0),
	})
	local _, smokeFx = emitter(leverFoot * CFrame.new(-2.5, 7.5, 1), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(60, 60, 64)),
		Size = sequenceOf(0.8, 3),
		Transparency = sequenceOf(0.3, 1),
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(20, 20),
	})
	local _, leverSnowFx = emitter(CFrame.new(leverGrip), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(COLORS.White),
		Size = sequenceOf(0.3, 0.9),
		Transparency = sequenceOf(0.2, 1),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -14, 0),
	})
	local _, chimneyFx = emitter(counterFoot * CFrame.new(3, 8, 3.5), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(205, 205, 210)),
		Size = sequenceOf(0.6, 2.5),
		Transparency = sequenceOf(0.5, 1),
		Lifetime = NumberRange.new(2.5, 3.5),
		Speed = NumberRange.new(1.5, 2.5),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(10, 10),
		Acceleration = Vector3.new(0.6, 0.2, 0),
	})

	-- ----- Ce que la scène cache (rendu au nettoyage) -----
	local hiddenBuilt: { [BasePart]: boolean } = {}
	local liftParts: { BasePart } = if liftModel then partsOf(liftModel) else {}
	local station = world.station
	local function scanBuilt(): { BasePart }
		local list: { BasePart } = {}
		if station then
			for _, child in station:GetChildren() do
				local isLift = liftModel ~= nil and (child == liftModel or liftModel:IsDescendantOf(child))
				if not isLift and child.Name ~= "Heritage" then
					for _, part in partsOf(child) do
						table.insert(list, part)
					end
				end
			end
		end
		local visitors = Workspace:FindFirstChild("MET_Visitors")
		if visitors then
			for _, part in partsOf(visitors) do
				table.insert(list, part)
			end
		end
		return list
	end
	local builtHidden = false
	local liftHidden = false
	local lastScan = -math.huge
	local function setBuiltHidden(hidden: boolean, t: number)
		if hidden and (not builtHidden or t - lastScan > 0.5) then
			lastScan = t
			for _, part in scanBuilt() do
				if not hiddenBuilt[part] then
					hiddenBuilt[part] = true
					part.LocalTransparencyModifier = 1
				end
			end
		elseif not hidden and builtHidden then
			for part in hiddenBuilt do
				part.LocalTransparencyModifier = 0
			end
			table.clear(hiddenBuilt)
		end
		builtHidden = hidden
	end
	local function setLiftHidden(hidden: boolean)
		if hidden == liftHidden then
			return
		end
		liftHidden = hidden
		for _, part in liftParts do
			if part.Parent then
				part.LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
	end

	-- ----- Gestes (calendrier) -----
	local actors: { [string]: Model } = {
		EmileBolt = emileBolt,
		Child = child,
		EmileCounter = emileCounter,
		EmileBench = emileBench,
		EmileNight = emileNight,
		PlayerArms = armsModel,
		Silhouette = silhouette,
	}
	local states: { [string]: ActorState } = {}
	for name, model in actors do
		local entries = Rules.PlaysOf(HeritageCinematic.Plays, name)
		local tracks: { [number]: AnimationTrack? } = {}
		local byGesture: { [string]: AnimationTrack? } = {}
		for index, entry in entries do
			if byGesture[entry.gesture] == nil then
				byGesture[entry.gesture] = AnimationBank.Load(model, entry.gesture)
			end
			tracks[index] = byGesture[entry.gesture]
		end
		states[name] = { entries = entries, tracks = tracks, current = nil }
	end
	-- La copie de l'avatar reste figée par Props.AvatarCopy (inerte) : AnimationBank.Load l'a rendue animable ; ses
	-- pièces cachées gardent leur LocalTransparencyModifier.
	local loadCheckedAt = os.clock() + 4
	local loadChecked = false
	local function driveActors(t: number)
		for name, state in states do
			local index, animTime = Rules.GesturePose(state.entries, HeritageCinematic.Animations, t)
			if index then
				local track = state.tracks[index]
				if state.current ~= index then
					local previous = if state.current then state.tracks[state.current :: number] else nil
					if previous and previous ~= track and previous.IsPlaying then
						previous:Stop(0)
					end
					state.current = index
				end
				AnimationBank.Drive(track, animTime)
			end
		end
		for _, rider in riders do
			AnimationBank.Drive(rider.track, (t % 2))
		end
		if not loadChecked and os.clock() >= loadCheckedAt then
			loadChecked = true
			for name, state in states do
				for index, entry in state.entries do
					local track = state.tracks[index]
					if track == nil or track.Length <= 0 then
						warn(`[Heritage] geste {entry.gesture} ({name}) non chargé : pose fixe à la place`)
					end
				end
			end
		end
	end

	-- ----- Fondus sur place -----
	local fades: { [string]: Fadeable } = {}
	local function fadeOf(key: string, model: Instance): Fadeable
		local existing = fades[key]
		if existing then
			return existing
		end
		local created = fadeable(model)
		fades[key] = created
		return created
	end
	local f = {
		pulleyNew = if pulleyNew then fadeOf("pulleyNew", pulleyNew) else nil,
		pulleyRusty = if pulleyRusty then fadeOf("pulleyRusty", pulleyRusty) else nil,
		leverNew = if leverNew then fadeOf("leverNew", leverNew) else nil,
		leverRusty = if leverRusty then fadeOf("leverRusty", leverRusty) else nil,
		fallbackKit = if fallbackKit then fadeOf("fallbackKit", fallbackKit) else nil,
		cable = fadeOf("cable", cableModel),
		emileBolt = fadeOf("emileBolt", emileBolt),
		emileCounter = fadeOf("emileCounter", emileCounter),
		emileBench = fadeOf("emileBench", emileBench),
		emileNight = fadeOf("emileNight", emileNight),
		child = fadeOf("child", child),
		perch = if childPerch then fadeOf("perch", childPerch) else nil,
		silhouette = fadeOf("silhouette", silhouette),
		booth = fadeOf("booth", booth),
		bench = fadeOf("bench", bench :: Instance),
		sheets = fadeOf("sheets", snowSheets),
	}
	local armsVisible = true
	local function setArms(visible: boolean)
		if visible == armsVisible then
			return
		end
		armsVisible = visible
		for _, part in armsParts do
			part.LocalTransparencyModifier = if visible then 0 else 1
		end
	end
	local function show(item: Fadeable?, alpha: number)
		if item then
			setAlpha(item, alpha)
		end
	end
	local function partAlpha(part: BasePart, alpha: number)
		part.LocalTransparencyModifier = 1 - math.clamp(alpha, 0, 1)
	end

	-- ----- Mise à jour -----
	local wheelAngle = 0
	local lastPropT: number? = nil
	local armsCalibrated = false
	local burst: { [string]: boolean } = {}
	local function once(key: string, t: number, at: number, fn: () -> ())
		if t >= at and not burst[key] then
			burst[key] = true
			fn()
		end
	end
	local camera = Workspace.CurrentCamera

	local function update(t: number, propT: number)
		local dp = if lastPropT then math.max(propT - (lastPropT :: number), 0) else 0
		lastPropT = propT
		local past = t < 31
		local rusty = t >= 31 and t < 39.75
		setBuiltHidden(past, t)
		setLiftHidden(rusty)

		-- Kit : neuf dans le passé, rouillé de 31 à 39,75, puis le vrai téléski.
		show(f.pulleyNew, if past then 1 else 0)
		show(f.leverNew, if past then 1 else 0)
		show(f.fallbackKit, if t < 39.75 then 1 else 0)
		show(f.pulleyRusty, if rusty then 1 else 0)
		show(f.leverRusty, if rusty then 1 else 0)
		show(f.cable, if t < 39.75 then 1 else 0)
		local speed: number
		if t < 27.25 then
			speed = WHEEL_SPEED
		elseif t < 29.25 then
			speed = WHEEL_SPEED * (1 - Rules.Ramp(t, 27.25, 29.25))
		elseif t < 38.25 then
			speed = 0
		else
			speed = WHEEL_SPEED * Rules.Ramp(t, 38.25, 39.5)
		end
		wheelAngle = (wheelAngle + speed * dp) % (2 * math.pi)
		turn(if past then wheelNew else wheelRusty, CFrame.Angles(0, wheelAngle, 0))
		turn(handleNew, CFrame.Angles(math.rad(onToOff * Rules.Ramp(t, 26.75, 27.0)), 0, 0))
		turn(handleRusty, CFrame.Angles(math.rad(-onToOff * Rules.Ramp(t, 36.5, 36.75)), 0, 0))
		for _, part in cableSnow do
			partAlpha(part, 1 - Rules.Ramp(t, 38.25, 38.75))
		end

		-- Plan 2 et 3 : Émile au boulon, l'enfant, les perches.
		show(f.emileBolt, if t >= 5 and t < 18 then 1 else 0)
		local childD = 6 + math.max(t - 15.25, 0) * PERCH_SPEED
		local childOn = t >= 15.25 and t < 18
		show(f.child, if childOn then 1 else 0)
		show(f.perch, if childOn then 1 else 0)
		if childOn then
			local clamp = cablePoint(1, childD)
			local foot = Vector3.new(clamp.X, clamp.Y - 19.54, clamp.Z)
			local facing = kitFoot.LookVector * -1
			if childPerch then
				childPerch:PivotTo(CFrame.lookAt(foot, foot + facing))
			end
			placeRig(child, foot, facing)
		end
		local ridersOn = t >= 5 and t < 18
		for index, rider in riders do
			setAlpha(rider.fade, if ridersOn then 1 else 0)
			if ridersOn then
				local d = 20 + ((t * PERCH_SPEED + index * 28) % (CABLE_LENGTH - 30))
				local clamp = cablePoint(1, d)
				placeRig(rider.model, Vector3.new(clamp.X, clamp.Y - 19.54, clamp.Z), kitFoot.LookVector * -1)
			end
		end
		-- Skieurs de la piste : 8 (plan 2, hiver 1), puis 3 (hiver 2), puis personne.
		local skierCount = if t < 19.5 then 8 elseif t < 21 then 3 else 0
		for index, skier in skiers do
			local alpha = 0
			if t >= 5 and index <= 8 then
				if index <= 3 then
					alpha = 1 - Rules.Ramp(t, 20.75, 21.25)
				else
					alpha = 1 - Rules.Ramp(t, 19.25, 19.75)
				end
				alpha = if index <= skierCount or t < 21.25 then alpha else 0
			end
			setAlpha(skier.fade, alpha)
			if alpha > 0 then
				local cycle = ((t + skier.phase) % 9) / 9
				local z = 150 - cycle * 120
				local at = ground((counterFoot * CFrame.new(skier.x + math.sin(cycle * 6 + index) * 6, 0, z)).Position)
				placeRig(skier.model, at, downhill)
			end
		end
		-- Plan 4 : les hivers (fondus sur place).
		local inFour = t >= 18 and t < 25
		show(f.booth, if t >= 5 and t < 25 then 1 else 0)
		show(f.bench, if t >= 5 and t < 25 then 1 else 0)
		show(f.emileCounter, if inFour then 1 - Rules.Ramp(t, 20.75, 21.25) else 0)
		for index, customer in queue do
			local alpha = 0
			if t >= 5 and t < 25 then
				alpha = if index == 1 then 1 - Rules.Ramp(t, 20.75, 21.25) else 1 - Rules.Ramp(t, 19.25, 19.75)
				if t < 18 then
					alpha = if index <= 3 then 1 else 0 -- plan 2 : le guichet ouvert avec 3 clients
				end
			end
			setAlpha(fadeOf(`queue{index}`, customer), alpha)
		end
		partAlpha(shutter, if inFour then Rules.Ramp(t, 20.75, 21.25) else 0)
		show(f.sheets, if inFour then Rules.Ramp(t, 20.75, 21.25) else 0)
		partAlpha(benchSnow, if inFour then Rules.Ramp(t, 22.25, 22.75) else 0)
		show(f.emileBench, if inFour then Rules.Ramp(t, 22.25, 22.75) else 0)

		-- Plan 5 : la dernière nuit.
		local night = t >= 25 and t < 31
		show(f.emileNight, if night then 1 else 0)
		lantern.Enabled = night
		partAlpha(lanternPart, if night then 1 else 0)
		if night then
			local from = leverStand * CFrame.new(2.5, 0, -4)
			local nightFoot: CFrame
			if t < 26.25 then
				local u = Rules.Ramp(t, 25.25, 26.25)
				nightFoot = from:Lerp(leverStand, u)
				placeRig(emileNight, nightFoot.Position, leverStand.Position - from.Position)
			elseif t < 27.75 then
				placeRig(emileNight, leverStand.Position, kitFoot.LookVector * -1)
			elseif t < 29.5 then
				local u = Rules.Ramp(t, 27.75, 29.5)
				local target = pylonStand * CFrame.new(0, 0, -1)
				nightFoot = leverStand:Lerp(target, u)
				placeRig(emileNight, nightFoot.Position, target.Position - leverStand.Position)
			else
				placeRig(emileNight, (pylonStand * CFrame.new(0, 0, -1)).Position, kitFoot.LookVector * -1)
			end
		end

		-- Plans 6 et 7a : les mains du joueur.
		local armsOn = t >= 33 and t < 38.25
		setArms(armsOn)
		if armsOn then
			if t < 36 then
				placeArms(CFrame.lookAt(stand.Position, stand.Position - kitFoot.LookVector))
				-- Calage du boulon sur la main (§5.2) : à la prise, la copie glisse pour que la main droite tombe sur le
				-- repère HandRight (au plus 1,5 stud).
				if t >= 33.5 and not armsCalibrated then
					armsCalibrated = true
					local hand = armsModel:FindFirstChild("RightHand")
					local wanted = marker(pulleyRusty, "HandRight")
					if hand and hand:IsA("BasePart") and wanted then
						local delta = wanted.Position - hand.Position
						if delta.Magnitude <= 1.5 then
							stand = stand + delta
						end
					end
				end
			else
				placeArms(CFrame.lookAt(leverStand.Position, leverStand.Position - kitFoot.LookVector))
			end
		end
		once("rust1", t, 34.25, function()
			rustFx:Emit(ParticleBudget.Count(tier, 18))
		end)
		once("rust2", t, 35.0, function()
			rustFx:Emit(ParticleBudget.Count(tier, 18))
		end)
		once("leverSnow", t, 36.75, function()
			leverSnowFx:Emit(ParticleBudget.Count(tier, 24))
		end)
		once("cough1", t, 37.5, function()
			smokeFx:Emit(ParticleBudget.Count(tier, 10))
		end)
		once("cough2", t, 37.9, function()
			smokeFx:Emit(ParticleBudget.Count(tier, 8))
		end)
		smokeFx.Rate = if t >= 38.2 and t < 39.75 then ParticleBudget.Rate(tier, 6) else 0

		-- Plan 7b : poudre dorée (au ralenti avec les accessoires).
		local gold = t >= 38.25 and t < 39.75
		local timeScale = if t >= 38.5 and t < 39.25 then 0.5 else 1
		for _, fx in goldFx do
			fx.Rate = if gold then ParticleBudget.Rate(tier, 45) else 0
			fx.TimeScale = timeScale
		end

		-- Plan 7c : lampes de la ligne et premiers skieurs ; plan 8 : la fenêtre.
		local present = t >= 39.75
		for index, lamp in lamps do
			setAlpha(lamp.fade, if present then 1 else 0)
			local lit = present and t >= 40.0 + (index - 1) * 0.25
			if lit ~= lamp.lit then
				lamp.lit = lit
				Props.SetLight(lamp.model, lit)
			end
		end
		for index, rider in liftRiders do
			local d = 6 + (t - 39.75) * PERCH_SPEED - (index - 1) * 12
			local on = present and d >= 0
			setAlpha(rider.fade, if on then 1 else 0)
			if on then
				local at = ground(liftBottom + up * d + liftFoot.RightVector * 1.5) + Vector3.new(0, 0.2, 0)
				placeRig(rider.model, at, up)
			end
		end
		-- Silhouette : le rig R15 d'Émile âgé (geste WindowWatch, il recule) ; sans rig, la silhouette du kit recule.
		local silhouetteOn = t >= 43.25
		if silhouetteRig then
			show(f.silhouette, if silhouetteOn then 1 else 0)
			if t >= 45.0 and states.Silhouette.tracks[1] == nil then
				local u = Rules.Ramp(t, 45.0, 45.25)
				placeRig(silhouette, (silhouetteFoot * CFrame.new(0, 0, 1.2 * u)).Position, east)
			end
		else
			show(f.silhouette, 0)
			if kitSilhouette then
				partAlpha(kitSilhouette, if silhouetteOn then 1 - Rules.Ramp(t, 45.0, 45.25) else 0)
			end
		end

		-- Neige qui tombe (hivers 3 et 4, nuit), poussière dorée du souvenir (plans 2 et 3), fumée de la cheminée.
		local cam = camera or Workspace.CurrentCamera
		if cam then
			snowHolder.CFrame = cam.CFrame * CFrame.new(0, 14, -22)
			dustHolder.CFrame = cam.CFrame * CFrame.new(0, 0, -7)
		end
		local snowRate = 0
		if t >= 21 and t < 25 then
			snowRate = 90 * Rules.Ramp(t, 20.75, 22.5)
		elseif night then
			snowRate = 40 + 80 * Rules.Ramp(t, 28, 31)
		end
		snowFx.Rate = ParticleBudget.Rate(tier, snowRate)
		dustFx.Rate = if t >= 5 and t < 18 then ParticleBudget.Rate(tier, 8) else 0
		chimneyFx.Rate = if t >= 5 and t < 21 then ParticleBudget.Rate(tier, 3) else 0

		driveActors(t)
	end

	-- ----- Points clés (risque 7) -----
	local function headOf(model: Model): Vector3?
		local head = model:FindFirstChild("Head")
		return if head and head:IsA("BasePart") then head.Position else nil
	end
	local function keyPoint(name: string): Vector3?
		if name == "TBarFoot" then
			return (kitFoot * CFrame.new(0, 4, 0)).Position
		elseif name == "Bolt" then
			return bolt.Position
		elseif name == "EmileFace" then
			return headOf(emileBolt) or (boltCF * CFrame.new(0.2, 1.3, -1.7)).Position
		elseif name == "Child" then
			local root = child:FindFirstChild("HumanoidRootPart")
			return if root and root:IsA("BasePart") then root.Position else child:GetPivot().Position
		elseif name == "Bench" then
			return (benchFoot * CFrame.new(0, 3, 0)).Position
		elseif name == "Lever" or name == "LeverHandle" then
			return leverGrip
		elseif name == "Pulley" then
			return hub
		elseif name == "PylonHand" then
			return (kitFoot * CFrame.new(0, 4.4, -0.5)).Position
		elseif name == "LineMid" then
			return ground(liftBottom + up * 50) + Vector3.new(0, 6, 0)
		elseif name == "OldWindow" then
			return windowCenter.Position
		end
		return nil
	end

	-- ----- Caméra de fin : derrière le personnage, face au téléski réparé -----
	local focus = ctx.gameFocus
	local toLift = flat(liftBottom - focus)
	local zoom = (ctx.gameCamera.Position - focus).Magnitude
	if not (zoom >= 6 and zoom <= 30) then
		zoom = 12.5
	end
	local pitch = math.rad(-15)
	local look = toLift * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)
	local gameCamera = CFrame.lookAt(focus - look * zoom, focus)

	update(0, 0)

	local function cleanup()
		setBuiltHidden(false, math.huge)
		setLiftHidden(false)
		AnimationBank.StopAll()
		-- Les accessoires (dossier Props) sont détruits par Props.ClearAll (HeritagePlayer).
	end

	return {
		subjects = {
			TBarFoot = kitFoot,
			Bolt = boltCF,
			Lever = leverFoot,
			Counter = counterFoot,
			OldWindow = CFrame.new(windowCenter.Position) * windowFoot.Rotation,
		},
		gameCamera = gameCamera,
		gameFocus = focus,
		keyPoint = keyPoint,
		update = update,
		cleanup = cleanup,
	}
end

return HeritageScene
