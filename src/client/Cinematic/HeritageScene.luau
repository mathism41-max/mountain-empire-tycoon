--!strict
-- HeritageScene : scène de « L'héritage d'Émile » v2 (DEC-109, 6 plans FIXES, 44 s) : caméras posées une fois pour toutes, personnages R15 tenus dans une pose calculée (main sur le boulon ou la poignée, assis sur le banc), kit du téléski d'Émile (poulie neuve puis rouillée, câble, cabane du levier), lampes de la ligne, fenêtre de la gare historique ; tout ce qui est caché est rendu à la fin. Propriétaire : lead-luau-developer.
--
-- Plan du Studio Director (2026-12-09), après le refus de la v1 par le créateur :
--   1 (0-8)   large : la station vivante (vrai téléski, skieurs immobiles à la gare, neige qui tombe) ;
--   2 (8-15)  moyen, 3/4 face : Émile jeune serre le boulon de la poulie neuve (clé à cliquet) ;
--   3 (15-23) moyen-large : Émile âgé seul sur le banc, le guichet fermé derrière, neige légère ;
--   4 (23-31) moyen : la cabane du levier, de nuit ; Émile âgé tire le levier, la lampe s'éteint ;
--   5 (31-38) moyen, de côté : l'avatar du joueur serre le boulon de la poulie rouillée ; vers 35 s les lampes de la
--             ligne s'allument une à une et la poudre dorée tombe ;
--   6 (38-44) large : le vrai téléski qui tourne, la gare historique au fond, fenêtre éclairée et silhouette.
-- Kit du début (DEC-110 §1) : aux plans 2 et 5, la clé de Steve au ruban rouge (Story/MET_Story_SteveKey, trouvée sur la
-- caisse du téléski par Controllers/StartKitController) remplace les clés à cliquet en pièces simples.
-- Règles tenues ici : caméra fixe (avancée lente de Shot.push au plus), au plus 2 personnages par plan, TOUT change
-- sous le noir ou le voile plein (Scene.update ne change la visibilité qu'au changement de plan, que le lecteur fait
-- tomber dans la tenue de la transition), toutes les pièces sont ANCRÉES sauf les membres des personnages (reliés à la
-- racine ancrée par Motor6D, sans masse), aucune collision. Télésièges et télécabines (cabines en cubes du décor bas
-- détail) cachés pendant toute la cinématique.
-- Placement : le kit d'Émile est posé À LA PLACE de la gare aval du vrai téléski (premier téléski du joueur), le vrai
-- téléski étant caché pendant les plans 2 à 5 ; plans 1 et 6 : le vrai téléski, le kit caché. Sans téléski : le kit
-- partout, sur la ligne conseillée.
-- Tout est LOCAL (vu par ce joueur seul) ; le serveur ne bouge rien.
-- Correctif du 2026-12-09 (retour du créateur : décor tourné ailleurs, lanternes et poulie disparues au retour) :
-- - les gares du téléski (attributs BottomX/Z, TopX/Z de LiftService) sont en STUDS du plan local : elles passaient par
--   ctx.toWorld (MÈTRES x StudsPerMeter), d'où un kit posé 2,5 fois trop loin de l'origine (155 studs à côté du vrai
--   téléski sur la vallée du créateur). Elles passent maintenant par world.origin sans échelle (liftToWorld) ;
-- - le téléski choisi est le téléski restauré (attribut HeritageRestored), sinon le premier téléski du joueur (plus petit
--   LiftId, comme le serveur), et non plus le premier trouvé dans l'arbre ;
-- - téléski restauré (Utilities/HeritageLiftRules, posé par le serveur avant l'ordre de lancement) : le kit local se
--   pose EXACTEMENT sur sa poulie, sa cabane et ses lanternes ; ses pylônes, câbles et perches restent visibles dans
--   tous les plans (plus de câble local au ras du sol) ; au plan 6, le vrai téléski restauré, et les lanternes locales
--   allumées aux places mêmes des vraies (cachées pendant toute la cinématique, elles restent ensuite).
-- Retouches du 2026-12-10 (Play du Studio Director, partie neuve) : caméra du plan 2 calculée sur Steve réel (racine,
-- tête, boulon : Rules.BoltCamera) et recalée sur sa pose animée juste avant le plan ; file du plan 1 en personnages
-- R15 des visiteurs (Characters/R15Rig, Config Queue).
-- Test PS5 du créateur (2026-12-10) : « beaucoup de bugs sur la cinématique avec Steve, des écharpes qui volent en l'air,
-- l'objet tenu dans les mains pas réaliste », et « Steve doit être un personnage Roblox » :
-- - Steve jeune et âgé = vrais R15 (gabarits nommés EmileYoung / EmileOld du serveur, R15Rig.NewNamedModel) ; repli :
--   rigs de MeshParts de l'Art, puis mannequins ;
-- - accessoires des rigs soudés au corps (Utilities/RigAccessories, dans R15Rig et sur la copie de l'avatar) ;
-- - clé TENUE : plus de soudure à la main (anchorAll la ré-ancrait chaque seconde : la clé restait figée en l'air et
--   retenait la main) ; posée à chaque image, repère Grip dans la paume, mâchoires vers le boulon (Utilities/
--   HeldItemRules), la main visant le point de prise (à la longueur de la clé du boulon) au lieu du boulon lui-même.
--
-- Test PS5 du 2026-12-12 (nouveau début, DEC-145 : la cinématique part AVANT que le téléski soit accordé) :
-- - « les poteaux n'apparaissent pas » : sans téléski, la scène prenait la ligne conseillée de l'ancien début et rien
--   ne portait de pylône. Elle filme maintenant la ligne FIXE (NewStartLayout.LiftLine) avec une copie LOCALE du téléski
--   restauré (TrackModels.CreateLift, comme le serveur) ; journal du plan 1 : pylônes présents et visibles ;
-- - « Steve debout à travers le banc » : banc et guichet posés à l'ancienne place du guichet, le sapin de la place du
--   nouveau début : place du guichet de NewStartLayout ; Steve âgé ASSIS par l'animation Sit_R15 de l'Art (Config
--   BenchR15), hanches réelles calées sur Seat_1 seulement si la pose est vraiment assise, repli sur la pose calculée ;
--   journal du plan 3 : mesure sur les pièces réelles (« Steve assis » ou « Steve PAS assis »).
--
-- API : HeritageScene.Build(ctx, tier, anims, standIn?): Scene ; HeritageScene.StreamPoints(ctx): { Vector3 }
--   standIn (MET_Debug « HeritageCinematic { standIn = true } ») : copie locale du téléski même si le joueur a le sien.
--   Scene.cameraAt(t): (CFrame, number)   -- caméra et angle de vue vertical (16/9) du plan à t
--   Scene.update(t) ; Scene.report(): { string } ; Scene.gameCamera / gameFocus ; Scene.cleanup()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Heritage = require(Config:WaitForChild("Heritage"))
local HeritageCinematic = require(Config:WaitForChild("HeritageCinematic"))
local HeldItemRules = require(Utilities:WaitForChild("HeldItemRules"))
local HeritageLiftRules = require(Utilities:WaitForChild("HeritageLiftRules"))
local LiftRules = require(Utilities:WaitForChild("LiftRules"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local R15Rules = require(Utilities:WaitForChild("R15Rules"))
local RigAccessories = require(Utilities:WaitForChild("RigAccessories"))
local Rules = require(Utilities:WaitForChild("HeritageCinematicRules"))
local TrackModels = require(Utilities:WaitForChild("TrackModels"))
local World = require(Config:WaitForChild("World"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))
local HeritageFolder = script.Parent:WaitForChild("Heritage")
local AnimationBank = require(HeritageFolder:WaitForChild("AnimationBank"))
local ParticleBudget = require(HeritageFolder:WaitForChild("ParticleBudget"))
local PoseRig = require(HeritageFolder:WaitForChild("PoseRig"))

type SceneContext = SequencePlayer.SceneContext
type Tier = HeritageCinematic.Tier
type Play = HeritageCinematic.Play
type Pose = PoseRig.Pose
type Rig = PoseRig.Rig

type Actor = {
	name: string,
	model: Model,
	rig: Rig?,
	pivot: CFrame,
	pose: Pose,
	mode: HeritageCinematic.ActorMode,
	entries: { HeritageCinematic.Play },
	tracks: { [number]: AnimationTrack? },
	current: number?,
}
type Cam = { cf: CFrame, fov: number }

export type Scene = {
	cameraAt: (t: number) -> (CFrame, number),
	gameCamera: CFrame,
	gameFocus: Vector3,
	update: (t: number) -> (),
	report: () -> { string },
	cleanup: () -> (),
}

local CFG = HeritageCinematic
local LATTR = ClientContract.LiftAttributes
local COLORS = Props.Colors
local WARM = Color3.fromHex("FFB65C")
local GOLD = Color3.fromHex("FFD27A")

local DEFAULT_BOTTOM = Vector2.new(32, 12) -- mètres : ligne conseillée si le joueur n'a pas de téléski
local DEFAULT_TOP = Vector2.new(34, 285)
-- Cabane du levier : à droite de la poulie (vue de l'aval), un peu en aval (même place que le monde restauré).
local CABIN_OFFSET = CFrame.new(HeritageLiftRules.CabinOffset.X, 0, HeritageLiftRules.CabinOffset.Y)
local CABLE_LENGTH = 200 -- studs : câble local du kit (sort du cadre)
local CABLE_HEIGHT = 9 -- studs au-dessus du sol, après la montée depuis la poulie
local CINE_HIDDEN = "MET_CineHidden" -- attribut d'une lumière cachée par la cinématique (lu par LightingController)
local BOLT_CAM_LEAD = 0.4 -- s avant le plan 2 : caméra recalée sur la pose animée de Steve (sous le plan 1)
local GESTURE_BLEND = 0.3 -- s : fondu croisé entre deux gestes d'un même acteur (serrage -> se penche)
local ALWAYS_HIDDEN_NAMES = { "chairlift", "gondola", "telecabine", "télécabine", "telesiege", "télésiège" }

local player = Players.LocalPlayer

local HeritageScene = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

-- Téléski de Steve : le téléski restauré du joueur (attribut HeritageRestored), sinon son premier téléski (plus petit
-- LiftId, comme HeritageLiftRules.HeritageLiftId côté serveur). Renvoie (gare aval, gare amont, modèle) en STUDS du plan
-- local (attributs de LiftService, ClientContract.LiftAttributes) ; sans téléski : la ligne conseillée.
local function findLift(ctx: SceneContext): (Vector2, Vector2, Model?)
	local station = ctx.world.station
	local best: Model? = nil
	local bestRestored, bestId = false, math.huge
	local line: { Vector2 } = {}
	if station then
		for _, item in station:GetDescendants() do
			if item:IsA("Model") and item:GetAttribute(LATTR.LiftId) ~= nil then
				local id = item:GetAttribute(LATTR.LiftId)
				local kind = item:GetAttribute(LATTR.LiftKind)
				local owner = item:GetAttribute(LATTR.OwnerUserId)
				local bx, bz = item:GetAttribute(LATTR.BottomX), item:GetAttribute(LATTR.BottomZ)
				local tx, tz = item:GetAttribute(LATTR.TopX), item:GetAttribute(LATTR.TopZ)
				if
					kind ~= "Chair"
					and (owner == nil or owner == player.UserId)
					and typeof(id) == "number"
					and typeof(bx) == "number"
					and typeof(bz) == "number"
					and typeof(tx) == "number"
					and typeof(tz) == "number"
				then
					local restored = item:GetAttribute(LATTR.HeritageRestored) == true
					if (restored and not bestRestored) or (restored == bestRestored and id < bestId) then
						best, bestRestored, bestId = item, restored, id
						line = { Vector2.new(bx, bz), Vector2.new(tx, tz) }
					end
				end
			end
		end
	end
	if best then
		return line[1], line[2], best
	end
	-- Test PS5 du 2026-12-12 (DEC-145, nouveau début) : la cinématique part AVANT que le téléski soit accordé ; sa ligne
	-- est la ligne FIXE (Config/NewStart, la même que LiftService.PlaceOnLine), pas la ligne conseillée de l'ancien début.
	local fixedBottom, fixedTop = NewStartLayout.LiftLine()
	local s = ctx.world.studsPerMeter
	if fixedBottom and fixedTop then
		return BuildGeometry.SnapPoint(fixedBottom * s), BuildGeometry.SnapPoint(fixedTop * s), nil
	end
	return DEFAULT_BOTTOM * s, DEFAULT_TOP * s, nil
end

-- Guichet du Réveil (plan 3 : banc et guichet fermé), point au sol : place du nouveau début si le drapeau est allumé.
-- Test PS5 du 2026-12-12 : l'ancienne place (20 ; -60) est le sapin de la place du nouveau début (banc dedans).
local function counterPoint(ctx: SceneContext): Vector3
	local spot = NewStartLayout.Spot("Counter")
	assert(spot, "[Heritage] place Counter absente")
	return ctx.toWorld(spot.x, spot.z)
end

-- Copie LOCALE du téléski de Steve restauré (test PS5 du 2026-12-12 : « les poteaux n'apparaissent pas »). Nouveau
-- début (DEC-145) : la cinématique est jouée juste après la réparation, AVANT que le serveur accorde le téléski (il
-- l'accorde à la fin) : aucun pylône, aucun câble, aucune lanterne n'existait. Même construction que le serveur
-- (Utilities/TrackModels.CreateLift, décor restauré `heritage`, pylônes de LiftRules.PylonPositions, sol du client),
-- posée dans le dossier des accessoires (détruite à la fin par Props.ClearAll) : le vrai téléski accordé ensuite est au
-- même endroit. Renvoie (modèle ou nil, ligne du journal).
local function buildStandIn(ctx: SceneContext, bottom: Vector2, top: Vector2): (Model?, string)
	local world = ctx.world
	local function heightAt(p: Vector2): number?
		local flatPoint = world.origin:PointToWorldSpace(Vector3.new(p.X, 0, p.Y))
		local y = world.groundAt(flatPoint.X, flatPoint.Z)
		return if typeof(y) == "number" and y == y then y else nil
	end
	local bottomHeight, topHeight = heightAt(bottom), heightAt(top)
	if bottomHeight == nil or topHeight == nil then
		return nil, "copie locale du téléski impossible : sol de la ligne fixe introuvable"
	end
	local flatLength = (top - bottom).Magnitude
	local rise = topHeight - bottomHeight
	local lengthMeters = World.StudsToMeters(math.sqrt(flatLength * flatLength + rise * rise))
	local pylons = LiftRules.PylonPositions(bottom, top, lengthMeters)
	local pylonHeights: { number } = {}
	for position, pylon in pylons do
		local u = position / (#pylons + 1)
		pylonHeights[position] = heightAt(pylon) or (bottomHeight + rise * u)
	end
	local along = top - bottom
	local sizes = TrackModels.StationSizesFor("TBar")
	local ok, made = pcall(TrackModels.CreateLift, world.origin, {
		bottom = bottom,
		top = top,
		bottomHeight = bottomHeight,
		topHeight = topHeight,
		pylons = pylons,
		pylonHeights = pylonHeights,
		bottomLow = (BuildGeometry.HeightRange(LiftRules.StationSamples(bottom, along, sizes.Bottom), heightAt)),
		topLow = (BuildGeometry.HeightRange(LiftRules.StationSamples(top, along, sizes.Top), heightAt)),
		chair = false,
		heritage = true,
		heightAt = heightAt,
	})
	if not ok or typeof(made) ~= "Instance" or not made:IsA("Model") then
		return nil, `copie locale du téléski impossible : {made}`
	end
	local model = made :: Model
	model.Name = "Prop_HeritageLiftStandIn"
	model:SetAttribute(LATTR.HeritageRestored, true)
	model.Parent = Props.Folder()
	return model, `copie locale du téléski restauré sur la ligne fixe ({#pylons} pylône(s) posés)`
end

-- Téléski filmé : celui du joueur, sinon (nouveau début, pas encore accordé) la copie locale de la ligne fixe.
-- `forceStandIn` (MET_Debug « HeritageCinematic { standIn = true } ») : copie locale même si le joueur a son téléski,
-- le vrai étant alors caché pendant toute la cinématique (`hiddenReal`).
type LiftChoice = { hiddenReal: Model?, source: string }
local function chooseLift(ctx: SceneContext, forceStandIn: boolean): (Vector2, Vector2, Model?, LiftChoice)
	local bottom, top, model = findLift(ctx)
	local choice: LiftChoice = { hiddenReal = nil, source = "pas de téléski : ligne conseillée" }
	local fixedBottom, fixedTop = NewStartLayout.LiftLine()
	if model and forceStandIn then
		choice.hiddenReal = model
		model = nil
		if fixedBottom and fixedTop then
			local s = ctx.world.studsPerMeter
			bottom, top = BuildGeometry.SnapPoint(fixedBottom * s), BuildGeometry.SnapPoint(fixedTop * s)
		end
	end
	if model then
		choice.source = "téléski du joueur"
		return bottom, top, model, choice
	end
	if (fixedBottom and fixedTop) or forceStandIn then
		local made, line = buildStandIn(ctx, bottom, top)
		choice.source = line
		return bottom, top, made, choice
	end
	return bottom, top, nil, choice
end

-- Point au sol d'un point du plan local en STUDS (gares des remontées) : repère de la vallée SANS échelle.
local function liftToWorld(ctx: SceneContext, p: Vector2): Vector3
	local world = ctx.world
	local flatPoint = world.origin:PointToWorldSpace(Vector3.new(p.X, 0, p.Y))
	local y = world.groundAt(flatPoint.X, flatPoint.Z)
	return Vector3.new(flatPoint.X, if typeof(y) == "number" then y else world.origin.Y, flatPoint.Z)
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

-- Pylônes du téléski filmé (`Pylon_<n>` de TrackModels) : présents (au moins une pièce chargée) et visibles à l'image
-- (au moins une pièce opaque, ni cachée par la scène).
local function countPylons(model: Instance?): (number, number)
	local present, shown = 0, 0
	if model == nil then
		return 0, 0
	end
	for _, child in model:GetChildren() do
		if string.match(child.Name, "^Pylon_%d+$") then
			local any, visible = false, false
			for _, part in partsOf(child) do
				any = true
				if part.Transparency < 1 and part.LocalTransparencyModifier < 1 then
					visible = true
				end
			end
			if any then
				present += 1
			end
			if visible then
				shown += 1
			end
		end
	end
	return present, shown
end

-- Mesure d'un personnage assis : milieu des hanches et angle buste / cuisses. `real` : sur les pièces telles que le
-- moteur les affiche (preuve du journal) ; sinon par la chaîne des articulations (Transform actuels, pivot donné).
local function seatedMeasure(rig: Rig, pivot: CFrame, real: boolean): (Vector3?, number)
	local left, right = rig.motors.LeftHip, rig.motors.RightHip
	local torso, thigh = rig.parts.LowerTorso, rig.parts.LeftUpperLeg
	if left == nil or right == nil or torso == nil or thigh == nil then
		return nil, 0
	end
	if real then
		local hips = ((left.Part1 :: BasePart).CFrame * left.C1).Position:Lerp(
			((right.Part1 :: BasePart).CFrame * right.C1).Position,
			0.5
		)
		return hips, Rules.ThighAngle(torso.CFrame.UpVector, thigh.CFrame.UpVector)
	end
	local a = PoseRig.JointPosition(rig, "LeftHip", nil, pivot)
	local b = PoseRig.JointPosition(rig, "RightHip", nil, pivot)
	local torsoFrame = PoseRig.PartCFrame(rig, "LowerTorso", nil, pivot)
	local thighFrame = PoseRig.PartCFrame(rig, "LeftUpperLeg", nil, pivot)
	if a == nil or b == nil or torsoFrame == nil or thighFrame == nil then
		return nil, 0
	end
	return (a + b) / 2, Rules.ThighAngle(torsoFrame.UpVector, thighFrame.UpVector)
end

-- ===== Steve âgé assis sur le banc (plan 3) =====

-- Test PS5 du 2026-12-12 (« Steve debout à travers le banc ») : la scène ne vérifiait la pose assise que par le calcul ;
-- elle est maintenant jouée par l'animation Sit_R15 de l'Art (Config BenchR15) et contrôlée sur les pièces réelles.
type BenchFit = {
	seat: Vector3, -- repère Seat_1 du banc (monde)
	pose: Pose, -- repli : pose assise calculée (PoseRig.SolveSit)
	pivot: CFrame,
	calibrated: number,
	nextAt: number,
	logged: boolean,
	source: string,
}

-- Mode « Anim » : hanches RÉELLES de la pose animée (Transform posés par l'Animator) sur l'assise (Seat_1 + épaisseur
-- de cuisse, 0,15 stud en arrière du bord), dès que le geste est chargé et VRAIMENT assis (cuisses à MinThighDeg du
-- buste au moins : un geste pas encore chargé laisse le personnage debout, et poser des hanches debout sur l'assise
-- donnait exactement « debout à travers le banc »), puis une 2e fois 1 s plus tard (pose stable).
local function fitBench(item: Actor, fit: BenchFit, t: number)
	local rig = item.rig
	if rig == nil or fit.calibrated >= 2 or t < fit.nextAt then
		return
	end
	local track = item.tracks[1]
	if track == nil or track.Length <= 0 then
		return
	end
	local hips, thighDeg = seatedMeasure(rig, item.pivot, false)
	if hips == nil or thighDeg < CFG.BenchR15.MinThighDeg then
		return
	end
	local thigh = rig.parts.LeftUpperLeg
	local lift = if thigh then math.min(thigh.Size.Z, thigh.Size.X) * 0.45 else 0.45
	local target = fit.seat + Vector3.new(0, lift, 0) - item.pivot.LookVector * 0.15
	item.pivot = item.pivot + (target - hips)
	PoseRig.Place(rig, item.pivot)
	fit.calibrated += 1
	fit.nextAt = t + 1
end

-- Plan 3 sans geste assis calé (pas chargé, ou pas assis) : repli sur la pose assise calculée, sous le noir du plan.
local function benchFallback(item: Actor, fit: BenchFit)
	for _, track in item.tracks do
		if track then
			pcall(function()
				track:Stop(0)
			end)
		end
	end
	item.mode = "Pose"
	item.pivot = fit.pivot
	item.pose = fit.pose
	local rig = item.rig
	if rig then
		PoseRig.Place(rig, fit.pivot)
		PoseRig.Apply(rig, fit.pose)
	end
	fit.source = "pose calculée, repli : geste Sit_R15 pas chargé ou pas assis"
end

-- Preuve du plan 3 (journal) : mesure sur les pièces telles que le moteur les affiche.
local function logBench(item: Actor, fit: BenchFit)
	local rig = item.rig
	local hips: Vector3?, thighDeg = nil, 0
	if rig then
		hips, thighDeg = seatedMeasure(rig, item.pivot, true)
	end
	if hips == nil then
		warn(`[Heritage] plan 3 : Steve PAS assis : pas un rig R15 ({fit.source})`)
		return
	end
	local above = hips.Y - fit.seat.Y
	local aside = Vector3.new(hips.X - fit.seat.X, 0, hips.Z - fit.seat.Z).Magnitude
	local sitting = thighDeg >= CFG.BenchR15.MinThighDeg and above > 0 and above < 1 and aside < 1
	local line = `[Heritage] plan 3 : Steve {if sitting then "assis" else "PAS assis"} sur le banc ({fit.source}) : `
		.. `hanches réelles à {string.format("%.2f", above)} stud au-dessus de Seat_1 `
		.. `({string.format("%.2f", aside)} stud à côté), cuisses à {string.format("%.0f", thighDeg)}° du buste`
	if sitting then
		print(line)
	else
		warn(line)
	end
end

-- ===== Visibilité des accessoires (LocalTransparencyModifier ; détruits à la fin par Props.ClearAll) =====

type Fadeable = { parts: { BasePart }, decals: { Decal }, lights: { Light }, alpha: number }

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

-- alpha 1 = visible, 0 = caché (fondu sur place si entre les deux : silhouette, neige du câble).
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
		light.Enabled = alpha > 0.5 and light:GetAttribute("MET_HeritageOff") ~= true
	end
end

-- ===== Monde caché (station construite, vrai téléski, visiteurs, télésièges) : rendu tel quel à la fin =====

type HideGroup = {
	active: boolean,
	saved: { [Instance]: any },
	conns: { RBXScriptConnection },
	roots: () -> { Instance },
	keep: (Instance) -> boolean, -- vrai : cette instance n'est PAS cachée par ce groupe
}

-- 2026-12-11 (écharpes qui volent) : une pièce déjà notée est RECACHÉE quand même (figurant rangé puis remontré pendant
-- la scène : avant, la sortie anticipée laissait visible ce qu'un autre script avait remontré entre-temps).
local function hideOne(group: HideGroup, item: Instance)
	local known = group.saved[item] ~= nil
	if known and (item:IsA("BasePart") or item:IsA("Decal")) then
		(item :: any).LocalTransparencyModifier = 1
		return
	end
	if known or group.keep(item) then
		return
	end
	if item:IsA("BasePart") or item:IsA("Decal") then
		group.saved[item] = (item :: any).LocalTransparencyModifier;
		(item :: any).LocalTransparencyModifier = 1
	elseif
		item:IsA("Light")
		or item:IsA("ParticleEmitter")
		or item:IsA("Beam")
		or item:IsA("Trail")
		or item:IsA("BillboardGui")
		or item:IsA("SurfaceGui")
	then
		group.saved[item] = (item :: any).Enabled;
		(item :: any).Enabled = false
		if item:IsA("Light") then
			-- LightingController (lanternes du joueur et du téléski restauré) ne la rallume pas pendant la cinématique.
			item:SetAttribute(CINE_HIDDEN, true)
		end
	end
end

local function newGroup(roots: () -> { Instance }, keep: (Instance) -> boolean): HideGroup
	return { active = false, saved = {}, conns = {}, roots = roots, keep = keep }
end

local function setHidden(group: HideGroup, hidden: boolean)
	if hidden == group.active then
		return
	end
	group.active = hidden
	if hidden then
		for _, root in group.roots() do
			hideOne(group, root)
			for _, item in root:GetDescendants() do
				hideOne(group, item)
			end
			table.insert(
				group.conns,
				root.DescendantAdded:Connect(function(item)
					if group.active then
						hideOne(group, item)
					end
				end)
			)
		end
	else
		for _, conn in group.conns do
			conn:Disconnect()
		end
		table.clear(group.conns)
		for item, value in group.saved do
			pcall(function()
				if item:IsA("BasePart") or item:IsA("Decal") then
					(item :: any).LocalTransparencyModifier = value
				else
					(item :: any).Enabled = value
					if item:IsA("Light") then
						item:SetAttribute(CINE_HIDDEN, nil)
					end
				end
			end)
		end
		table.clear(group.saved)
	end
end

-- Garde-fou (1 fois par seconde) : une pièce cachée qu'un autre script a remise visible (fondu, détail à distance) est
-- recachée, comme PlayerHider.Refresh pour les joueurs.
local function refreshHidden(group: HideGroup)
	if not group.active then
		return
	end
	for item in group.saved do
		if
			item.Parent
			and (item:IsA("BasePart") or item:IsA("Decal"))
			and (item :: any).LocalTransparencyModifier < 1
		then
			(item :: any).LocalTransparencyModifier = 1
		end
	end
end

-- Studio : contrôle des accessoires (Utilities/RigAccessories.Audit : poignées libres, orphelines, figées ou visibles
-- sans leur corps) une seconde après chaque plan et après la fin ; résultat dans la sortie, préfixe [Heritage].
local function auditAccessories(label: string)
	if not RunService:IsStudio() then
		return
	end
	task.delay(1, function()
		local ok, findings = pcall(RigAccessories.Audit, Workspace)
		if ok then
			print(`[Heritage] accessoires {label} : {RigAccessories.Describe(findings)}`)
		else
			warn(`[Heritage] contrôle des accessoires impossible : {findings}`)
		end
	end)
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

-- Lampe de la ligne allumée ou éteinte, notée pour que setAlpha ne rallume pas une lampe éteinte.
local function setLamp(model: Instance, lit: boolean)
	Props.SetLight(model, lit)
	for _, light in model:GetDescendants() do
		if light:IsA("Light") then
			light:SetAttribute("MET_HeritageOff", not lit)
			if not lit then
				light.Enabled = false
			end
		end
	end
end

local function sequenceOf(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function oldStationModel(ctx: SceneContext): Model?
	for _, root in { ctx.world.station, ctx.world.valley } :: { Instance? } do
		if root then
			for _, item in (root :: Instance):GetDescendants() do
				if item:IsA("Model") and string.find(item.Name, "OldStation", 1, true) then
					return item
				end
			end
		end
	end
	return nil
end

function HeritageScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local bottom, top = findLift(ctx)
	local old = Heritage.Specs.OldStation
	return {
		liftToWorld(ctx, bottom),
		liftToWorld(ctx, (bottom + top) / 2),
		counterPoint(ctx),
		ctx.toWorld(old.x, old.z),
	}
end

-- ===== Construction =====

function HeritageScene.Build(ctx: SceneContext, tier: Tier, anims: boolean, standIn: boolean?): Scene
	local world = ctx.world
	local notes: { string } = {}
	local function note(line: string)
		table.insert(notes, line)
	end
	local function groundY(p: Vector3): number
		local y = world.groundAt(p.X, p.Z)
		return if typeof(y) == "number" then y else p.Y
	end
	local function ground(p: Vector3): Vector3
		return Vector3.new(p.X, groundY(p), p.Z)
	end

	-- ----- Repères -----
	local bottomS, topS, liftModel, liftChoice = chooseLift(ctx, standIn == true)
	local realLift = liftModel ~= nil
	local restored = liftModel ~= nil and liftModel:GetAttribute(LATTR.HeritageRestored) == true
	local liftFrame = HeritageLiftRules.FrameOf(bottomS, topS)
	local liftBottom = ground(liftToWorld(ctx, bottomS))
	local liftTop = liftToWorld(ctx, topS)
	local up = flat(liftTop - liftBottom) -- la ligne qui monte
	-- Décor du téléski restauré (serveur) : le kit local se pose exactement sur lui.
	local realKit = if restored and liftModel then liftModel:FindFirstChild(HeritageLiftRules.KitFolder) else nil
	local function realPivot(name: string): CFrame?
		local found = if realKit then realKit:FindFirstChild(name) else nil
		return if found and found:IsA("Model") then found:GetPivot() else nil
	end
	-- Repère du kit : LookVector vers l'aval (face −Z des modèles de l'Art), +Z = la ligne qui monte.
	local kitFoot = realPivot(HeritageLiftRules.PulleyName) or CFrame.lookAt(liftBottom, liftBottom - up)
	local cabinFoot = realPivot(HeritageLiftRules.CabinName)
		or CFrame.new(ground((kitFoot * CABIN_OFFSET).Position))
			* kitFoot.Rotation
			* CFrame.Angles(0, HeritageLiftRules.CabinYaw, 0)
	note(
		if restored
			then `{liftChoice.source} : kit posé sur sa poulie, sa cabane et ses lanternes`
			elseif realLift then "téléski du joueur pas encore restauré : kit à sa gare aval, câble local"
			else liftChoice.source
	)
	local counterPos = ground(counterPoint(ctx))
	local downhill = flat((world.origin * CFrame.new(0, 0, -10)).Position - world.origin.Position)
	local counterFoot = CFrame.lookAt(counterPos, counterPos + downhill)
	local benchFoot = CFrame.new(ground((counterFoot * CFrame.new(4, 0, -4)).Position)) * counterFoot.Rotation
	local limbs: { [BasePart]: boolean } = {}

	-- ----- Kit du téléski d'Émile (poulie neuve : passé ; rouillée : présent ; cabane du levier neuve) -----
	local function kit(name: string, at: CFrame): Model?
		local model = Props.FromAsset(name)
		if model then
			model:PivotTo(at)
			model.Parent = Props.Folder()
		else
			note(`modèle {name} absent : repli en volumes simples`)
		end
		return model
	end
	local pulleyNew = kit("PulleyNew", kitFoot)
	local pulleyRusty = kit("PulleyRusty", kitFoot)
	local cabin = if Props.FromAsset("LeverCabinNew")
		then kit("LeverCabinNew", cabinFoot)
		else kit("LeverNew", cabinFoot)
	local pulleyRef = pulleyNew or pulleyRusty
	local fallbackKit = Instance.new("Model")
	fallbackKit.Name = "Prop_HeritageKitFallback"
	if pulleyRef == nil then
		Props.Part(
			fallbackKit,
			"Mast",
			Vector3.new(1.2, 3.4, 1.2),
			kitFoot * CFrame.new(0, 1.7, 0),
			COLORS.Iron,
			Enum.Material.Metal
		)
		Props.Part(
			fallbackKit,
			"Wheel",
			Vector3.new(0.6, 8.6, 8.6),
			kitFoot * CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.Red,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
	end
	if cabin == nil then
		Props.Part(
			fallbackKit,
			"LeverBox",
			Vector3.new(2.5, 4, 1.5),
			cabinFoot * CFrame.new(0, 2, 0),
			COLORS.Wood,
			Enum.Material.WoodPlanks
		)
	end
	fallbackKit.Parent = Props.Folder()
	local bolt = (marker(pulleyRef, "BoltTop") or kitFoot * CFrame.new(0, 4.37, -3.55)).Position
	local stand = (marker(pulleyRef, "Stand") or kitFoot * CFrame.new(0, 0, -5.51)).Position
	local leverAxis = marker(cabin, "LeverAxis") or cabinFoot * CFrame.new(0.32, 3.6, -0.62)
	local gripOn = (marker(cabin, "LeverGrip") or cabinFoot * CFrame.new(0.32, 5.12, -0.3)).Position
	local lampBulb = (marker(cabin, "LampBulb") or cabinFoot * CFrame.new(1.7, 7.1, -0.75)).Position
	local cabinStand = (marker(cabin, "Stand") or cabinFoot * CFrame.new(1.07, 0.18, -2.5)).Position
	local onToOff = if cabin and typeof(cabin:GetAttribute("MET_LeverOnToOffDeg")) == "number"
		then cabin:GetAttribute("MET_LeverOnToOffDeg") :: number
		else -70

	-- Poignée du levier (groupe « _Lever_ » autour de l'axe X de LeverAxis) et lampe de la cabane (« _Lamp_ »).
	local handleParts: { BasePart } = {}
	local handleRel: { CFrame } = {}
	local lampParts: { BasePart } = {}
	if cabin then
		for _, part in partsOf(cabin) do
			-- Fin du nom seulement (« …_Lever_Steel ») : le modèle s'appelle lui-même « MET_Cine_Lever_New », toutes ses pièces
			-- contiennent « _Lever_ » et la cabane entière basculait avec la poignée (retour du créateur, v2.1).
			if string.find(part.Name, "_Lever_[^_]+$") then
				table.insert(handleParts, part)
				table.insert(handleRel, leverAxis:ToObjectSpace(part.CFrame))
			elseif string.find(part.Name, "_Lamp_", 1, true) then
				table.insert(lampParts, part)
			end
		end
	end
	local function leverAt(u: number): CFrame
		return leverAxis * CFrame.Angles(math.rad(onToOff * u), 0, 0)
	end
	local function gripAt(u: number): Vector3
		return leverAt(u) * leverAxis:PointToObjectSpace(gripOn)
	end
	local cabinLight = Instance.new("PointLight")
	cabinLight.Color = WARM
	cabinLight.Brightness = 2.2
	ParticleBudget.Light(tier, cabinLight, 14)
	local cabinHolder =
		Props.Part(Props.Folder(), "Prop_HeritageCabinLight", Vector3.new(0.3, 0.3, 0.3), CFrame.new(lampBulb), WARM)
	cabinHolder.Transparency = 1
	cabinLight.Parent = cabinHolder

	-- Câble local (deux brins) : des poulies d'Émile vers le haut de la ligne, en suivant le sol (sort du cadre). Téléski
	-- restauré : aucun câble local, ce sont ses vrais câbles, portés par ses pylônes, qui partent de la poulie.
	local cableModel = Instance.new("Model")
	cableModel.Name = "Prop_HeritageCable"
	local dropLeft = (marker(pulleyRef, "CableDropLeft") or kitFoot * CFrame.new(-4.13, 3.95, 4.5)).Position
	local dropRight = (marker(pulleyRef, "CableDropRight") or kitFoot * CFrame.new(4.13, 3.95, 4.5)).Position
	local cableDrops: { Vector3 } = if restored then {} else { dropLeft, dropRight }
	for _, drop in cableDrops do
		local side = kitFoot:PointToObjectSpace(drop).X
		local function point(d: number): Vector3
			if d <= 4.5 then
				return drop
			end
			local base = (kitFoot * CFrame.new(side, 0, d)).Position
			local u = math.clamp((d - 4.5) / 40, 0, 1)
			local height = drop.Y - groundY(base)
			local wanted = height + (CABLE_HEIGHT - height) * (u * u * (3 - 2 * u))
			return Vector3.new(base.X, groundY(base) + wanted, base.Z)
		end
		local last = point(4.5)
		for d = 12.5, CABLE_LENGTH, 8 do
			local p = point(d)
			local length = (p - last).Magnitude
			Props.Part(
				cableModel,
				"Cable",
				Vector3.new(length + 0.05, 0.16, 0.16),
				CFrame.lookAt((p + last) / 2, p) * CFrame.Angles(0, math.rad(90), 0),
				COLORS.Iron,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			)
			last = p
		end
	end
	cableModel.Parent = Props.Folder()

	-- Lampes de la ligne (plans 5 et 6), allumées une à une. Locales, posées aux places des lanternes PERSISTANTES du
	-- téléski restauré (HeritageLiftRules.LampPlaces, posées par le serveur) : elles les remplacent pendant la
	-- cinématique (les vraies sont cachées) et les vraies restent après.
	local lamps: { { model: Model, lit: boolean, at: number } } = {}
	local lampModel = Instance.new("Model")
	lampModel.Name = "Prop_HeritageLamps"
	lampModel.Parent = Props.Folder()
	local realLamps: { Instance } = {}
	local lampFeet: { CFrame } = {}
	for index, at in HeritageLiftRules.LampPlaces(liftFrame) do
		local real = realKit and realKit:FindFirstChild(`{HeritageLiftRules.LampPrefix}{index}`)
		if real and real:IsA("Model") then
			table.insert(realLamps, real)
			table.insert(lampFeet, real:GetPivot())
		else
			local base = ground(liftToWorld(ctx, at))
			table.insert(lampFeet, CFrame.lookAt(base, base - kitFoot.RightVector))
		end
	end
	for index, foot in lampFeet do
		local lamp = Props.StreetLamp(foot)
		lamp:ScaleTo(0.6)
		lamp.Parent = lampModel
		for _, light in lamp:GetDescendants() do
			if light:IsA("PointLight") then
				ParticleBudget.Light(tier, light, 20)
			end
		end
		setLamp(lamp, false)
		table.insert(lamps, { model = lamp, lit = false, at = CFG.Lamps.from + (index - 1) * CFG.Lamps.interval })
	end
	-- Tête de chaque lanterne (haut de son emprise), visée par la caméra du plan 5.
	local lampHeads: { Vector3 } = {}
	for index, item in lamps do
		local box, size = item.model:GetBoundingBox()
		lampHeads[index] = box.Position + Vector3.new(0, size.Y * 0.45, 0)
	end
	local function lampHead(index: number): Vector3
		return lampHeads[index]
	end

	-- ----- Personnages (rigs R15 de l'Art, sinon mannequins) -----
	local youngStyle: Props.MannequinStyle = { coat = COLORS.Charcoal, hat = COLORS.Navy, scarf = COLORS.Red }
	local oldStyle: Props.MannequinStyle = { coat = COLORS.Charcoal, scarf = COLORS.Red, skin = COLORS.SkinOld }
	-- DEC-115 (retour du créateur, test PS5 du 2026-12-10) : Steve est un vrai personnage Roblox R15, gabarit nommé du
	-- serveur (Config/CharacterRigs.Named[assetName]) ; repli seulement si le gabarit n'est pas prêt : rig de l'Art, puis
	-- mannequin.
	local function character(assetName: string, fallback: string, style: Props.MannequinStyle): Model
		local named = R15Rig.NewNamedModel(assetName)
		if named then
			named.Parent = Props.Folder()
			return named
		end
		note(`gabarit R15 {assetName} pas prêt : rig de l'Art en repli`)
		local model = Props.FromAsset(assetName .. "V2") or Props.FromAsset(assetName)
		if model then
			model.Parent = Props.Folder()
			return model
		end
		note(`personnage {assetName} absent : mannequin (pose droite)`)
		return Props.Mannequin(fallback, style).model
	end
	local function prepare(model: Model, label: string): Rig?
		local rig = PoseRig.Prepare(model)
		if rig then
			for part in PoseRig.Limbs(rig) do
				limbs[part] = true
			end
		else
			note(`{label} : pas un rig R15, pose droite`)
		end
		return rig
	end
	local function facing(at: Vector3, toward: Vector3): CFrame
		return CFrame.lookAt(at, at + flat(toward))
	end
	local poses: { [string]: Pose } = {}
	for name, def in CFG.Poses do
		poses[name] = PoseRig.FromDegrees(def)
	end

	local actors: { Actor } = {}
	-- `override` (DEC-115) : calendrier imposé (animation Blender de l'Art), mode « Anim » forcé.
	local function actor(name: string, model: Model, rig: Rig?, pivot: CFrame, pose: Pose, override: { Play }?): Actor
		local mode: HeritageCinematic.ActorMode = if anims then "Anim" else (CFG.ActorModes[name] or "Pose")
		local entries = Rules.PlaysOf(CFG.Plays, name)
		if override then
			entries, mode = override, "Anim"
		end
		if #entries == 0 then
			mode = "Pose"
		end
		local tracks: { [number]: AnimationTrack? } = {}
		if mode == "Anim" then
			for index, entry in entries do
				local loaded = AnimationBank.Load(model, entry.gesture)
				-- Load pose la 1re image de CHAQUE piste : seule la 1re entrée reste jouée (sinon mélange à poids égal).
				if loaded and index > 1 then
					loaded:Stop(0)
				end
				tracks[index] = loaded
			end
		end
		local item: Actor = {
			name = name,
			model = model,
			rig = rig,
			pivot = pivot,
			pose = pose,
			mode = mode,
			entries = entries,
			tracks = tracks,
			current = nil,
		}
		if rig then
			PoseRig.Place(rig, pivot)
			if mode == "Pose" then
				PoseRig.Apply(rig, pose)
			end
		else
			model:PivotTo(pivot)
		end
		table.insert(actors, item)
		return item
	end

	-- Clés à cliquet en pièces simples (repli) : de la paume au boulon, recalculées chaque image.
	local function wrench(): (Part, Part)
		local handle = Props.Part(
			Props.Folder(),
			"Prop_HeritageWrench",
			Vector3.new(0.14, 0.14, 1),
			CFrame.identity,
			COLORS.Iron,
			Enum.Material.Metal
		)
		local head = Props.Part(
			Props.Folder(),
			"Prop_HeritageWrenchHead",
			Vector3.new(0.36, 0.14, 0.36),
			CFrame.identity,
			COLORS.Iron,
			Enum.Material.Metal
		)
		handle.CastShadow = false
		head.CastShadow = false
		return handle, head
	end
	local youngWrench, youngWrenchHead = wrench()
	local playerWrench, playerWrenchHead = wrench()
	-- Kit du début (DEC-110 §1, point-techniques-debut-2026-12-09) : la MÊME clé de Steve au ruban rouge dans la main
	-- de Steve jeune (plan 2) et dans celle de l'avatar (plan 5) : repère Grip dans la paume, mâchoires (Jaw) vers le
	-- boulon (HeldItemRules). Chargée AVANT les personnages : sa longueur fixe le point de prise visé par la main.
	-- Modèle absent : les clés à cliquet en pièces simples ci-dessus.
	-- Clé tenue (une seule table : Build est près de la limite de 200 registres de Luau) : repères Grip et Jaw de
	-- MET_Story_SteveKey (import-debut-souvenir), mâchoires posées sur la tête du boulon, longueur, seuil de visée.
	local held: { jaw: Vector3?, grip: Vector3, tip: Vector3, length: number, minAim: number } = {
		jaw = nil,
		grip = Vector3.new(-0.4, 0.06, 0),
		tip = bolt + Vector3.new(0, 0.12, 0),
		length = 1,
		minAim = 0.6,
	}
	local function steveKey(): Model?
		local model = Props.FromAsset("SteveKey")
		if model == nil then
			return nil
		end
		model.Parent = Props.Folder()
		local pivot = model:GetPivot()
		local jaw = marker(model, "Jaw")
		local grip = marker(model, "Grip")
		held.jaw = if jaw then pivot:PointToObjectSpace(jaw.Position) else Vector3.new(0.95, 0.07, 0)
		if grip then
			held.grip = pivot:PointToObjectSpace(grip.Position)
		end
		for _, part in partsOf(model) do
			part.CastShadow = false
		end
		return model
	end
	local youngKey = steveKey()
	local playerKey = if youngKey then steveKey() else nil
	if youngKey == nil then
		note("clé de Steve (Story/MET_Story_SteveKey) absente : clés à cliquet en pièces simples")
	end
	if held.jaw then
		held.length = HeldItemRules.Length(held.grip, held.jaw :: Vector3)
	end
	held.minAim = held.length * CFG.BoltR15.KeyMinAim

	-- Steve jeune au boulon (plan 2) : la main droite tient la clé, mâchoires sur le boulon ; il glisse d'au plus 1,2 stud.
	local youngModel = character("EmileYoung", "Emile", youngStyle)
	local youngRig = prepare(youngModel, "Émile jeune")
	local youngPivot = facing(stand, -kitFoot.LookVector)
	local youngPose = poses.BoltReach
	-- DEC-115 : animation Blender de Steve jeune publiée (assetId > 0) : Steve posé pour que le boulon tombe là où
	-- l'Art l'a mis (BoltR15.BoltOffset), caisse sous ses pieds s'il faut le monter, clé tenue dans sa main droite.
	-- Play du 2026-12-10 (plan 2 : clé dressée au-dessus de la tête, Steve collé à la roue) : BoltOffset est la place de
	-- la MAIN dans le geste ; Steve est donc reculé de la longueur de la clé (HeldItemRules.ReachTarget) : poing à
	-- BoltOffset, clé à l'horizontale, mâchoires sur la tête du boulon (held.tip).
	-- 2026-12-10 : après le serrage, geste After (EmileYoung_LeanRiseLookLine : il se penche, se relève et regarde la
	-- ligne, pose finale tenue), calendrier Rules.BoltPlays ; nil : serrage Blender pas publié (poses calculées).
	local boltR15 = CFG.BoltR15
	local boltPlays: { Play }? = Rules.BoltPlays(boltR15, CFG.Animations)
	local youngCrate: Model? = nil
	if boltPlays then
		local rotation = youngPivot.Rotation
		local reach = HeldItemRules.ReachTarget(boltR15.BoltOffset, held.length)
		youngPivot = rotation + (held.tip - rotation:VectorToWorldSpace(reach))
		local rise = youngPivot.Position.Y - stand.Y
		if rise > boltR15.CrateMin then
			local crate = Instance.new("Model")
			crate.Name = "Prop_HeritageCrate"
			Props.Part(
				crate,
				"Crate",
				Vector3.new(2.4, rise, 1.9),
				youngPivot * CFrame.new(0, -rise / 2, 0),
				COLORS.Wood,
				Enum.Material.WoodPlanks
			)
			crate.Parent = Props.Folder()
			youngCrate = crate
		end
		note(`Steve jeune : animation Blender, monté de {string.format("%.2f", rise)} stud`)
		if rise < -0.05 then
			-- Pieds sous le niveau du marchepied : visible seulement en Play (le boulon dicte la place de Steve).
			note(`Steve jeune : pieds {string.format("%.2f", -rise)} stud SOUS le marchepied (BoltOffset à revoir)`)
		end
	elseif youngRig then
		local err
		local gripAt = HeldItemRules.GripTarget(held.tip, youngPivot.Position, held.length, boltR15.KeyRise)
		youngPose, youngPivot, err = PoseRig.SolveReach(youngRig, youngPose, youngPivot, gripAt, 1.2)
		note(`Steve jeune : paume à {string.format("%.2f", err)} stud du point de prise de la clé`)
	end
	local young = actor("EmileBolt", youngModel, youngRig, youngPivot, youngPose, boltPlays)

	-- Émile âgé sur le banc (plan 3).
	local bench: Instance
	local assets = ReplicatedStorage:FindFirstChild("MET_Assets")
	local benchAsset: Instance? = Props.FromAsset("BenchOld")
	if benchAsset == nil then
		benchAsset = if assets then assets:FindFirstChild("MET_KitV_Bench_Wood", true) else nil
	end
	local seat: Vector3
	if benchAsset and (benchAsset:IsA("Model") or benchAsset:IsA("BasePart")) then
		local clone = benchAsset:Clone()
		if clone:IsA("Model") then
			clone:PivotTo(benchFoot)
		else
			(clone :: BasePart).CFrame = benchFoot * CFrame.new(0, (clone :: BasePart).Size.Y / 2, 0)
		end
		clone.Parent = Props.Folder()
		bench = clone
		local seatMarker: Attachment? = nil
		for _, item in clone:GetDescendants() do
			if item:IsA("Attachment") and item.Name == "Seat_1" then
				seatMarker = item
				break
			end
		end
		seat = if seatMarker then seatMarker.WorldPosition else (benchFoot * CFrame.new(0, 1.75, 0)).Position
		note(`banc : assise {if seatMarker then "repère Seat_1" else "1,75 stud (sans repère)"}`)
	else
		local model = Instance.new("Model")
		model.Name = "Prop_HeritageBench"
		Props.Part(
			model,
			"Seat",
			Vector3.new(5, 0.4, 1.6),
			benchFoot * CFrame.new(0, 1.55, 0),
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
		seat = (benchFoot * CFrame.new(0, 1.75, 0)).Position
		note("banc : MET_KitV_Bench_Wood absent, banc simple")
	end
	local benchModel = character("EmileOld", "Emile", oldStyle)
	local benchRig = prepare(benchModel, "Émile âgé (banc)")
	local benchPivot = facing(Vector3.new(seat.X, groundY(seat), seat.Z), benchFoot.LookVector)
	local benchPose = poses.Sit
	if benchRig then
		benchPose, benchPivot = PoseRig.SolveSit(benchRig, benchPose, benchPivot, seat, groundY(seat))
		local hips = PoseRig.JointPosition(benchRig, "LeftHip", benchPose, benchPivot)
		note(
			`Steve âgé, pose assise CALCULÉE (repli) : hanche à {if hips
				then string.format("%.2f", hips.Y - seat.Y)
				else "?"} stud au-dessus de l'assise (calcul, preuve réelle au plan 3)`
		)
	end
	-- Test PS5 du 2026-12-12 : animation Sit_R15 de l'Art (vraie pose assise R15, DEC-115) ; pose calculée en repli.
	local seated = actor(
		"EmileBench",
		benchModel,
		benchRig,
		benchPivot,
		benchPose,
		if benchRig then Rules.BenchPlays(CFG.BenchR15, CFG.Animations) else nil
	)
	local benchFit: BenchFit = {
		seat = seat,
		pose = benchPose,
		pivot = benchPivot,
		calibrated = 0,
		nextAt = 0,
		logged = false,
		source = if seated.mode == "Anim" then "animation Sit_R15 de l'Art" else "pose calculée",
	}

	-- Guichet fermé derrière le banc (plan 3).
	local booth = Instance.new("Model")
	booth.Name = "Prop_HeritageBooth"
	local boothAsset = Props.FromAsset("BoothClosed")
	if boothAsset then
		boothAsset:PivotTo(counterFoot * CFrame.new(0, 0, 2.2))
		boothAsset.Parent = booth
	end
	if boothAsset == nil then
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
		Props.Part(
			booth,
			"Shutter",
			Vector3.new(7.6, 3.6, 0.2),
			counterFoot * CFrame.new(0, 5.0, 0.2),
			COLORS.Shutter,
			Enum.Material.Metal
		)
	end
	booth.Parent = Props.Folder()

	-- Émile âgé au levier (plan 4) : main droite sur la poignée ; le bras suit la poignée pendant qu'il tire.
	local leverModel = character("EmileOld", "Emile", oldStyle)
	local leverRig = prepare(leverModel, "Émile âgé (levier)")
	local leverPivot = facing(cabinStand, -cabinFoot.LookVector)
	local pullPoses: { Pose } = {}
	local PULL_STEPS = 6
	if leverRig then
		local first, moved, err = PoseRig.SolveReach(leverRig, poses.LeverReach, leverPivot, gripAt(0), 1.2)
		leverPivot = moved
		pullPoses[1] = first
		for step = 1, PULL_STEPS - 1 do
			pullPoses[step + 1] = (
				PoseRig.SolveReach(leverRig, poses.LeverReach, leverPivot, gripAt(step / (PULL_STEPS - 1)), 0)
			)
		end
		note(`Émile âgé au levier : paume à {string.format("%.2f", err)} stud de la poignée`)
	end
	local leverActor = actor("EmileLever", leverModel, leverRig, leverPivot, pullPoses[1] or poses.Stand)

	-- Avatar du joueur à la poulie rouillée (plan 5), vu en entier, de côté.
	local playerModel: Model
	local playerHeight = 0
	local okCopy, copy, height = pcall(Props.AvatarCopy, world.character)
	if okCopy and copy then
		playerModel, playerHeight = copy, height
	else
		note("copie de l'avatar impossible : mannequin")
		playerModel = Props.Mannequin("Skier", { coat = COLORS.Red }).model
	end
	local playerRig = prepare(playerModel, "avatar du joueur")
	local playerPivot = facing(stand + Vector3.new(0, playerHeight, 0), -kitFoot.LookVector)
	local playerPose = poses.BoltReach
	if playerRig then
		local err
		-- v2.1 : mains de l'avatar plus grosses, au-dessus de la jante (photo du créateur) : prise plus haute.
		local gripAt = HeldItemRules.GripTarget(held.tip, playerPivot.Position, held.length, boltR15.PlayerKeyRise)
		playerPose, playerPivot, err = PoseRig.SolveReach(playerRig, playerPose, playerPivot, gripAt, 1.5)
		note(`avatar : paume à {string.format("%.2f", err)} stud du point de prise de la clé`)
	end
	local playerActor = actor("Player", playerModel, playerRig, playerPivot, playerPose)

	-- Silhouette à la fenêtre de la gare historique (plan 6) : fenêtre est.
	local oldModel = oldStationModel(ctx)
	local oldSpec = Heritage.Specs.OldStation
	local east = flat((world.origin * CFrame.new(10, 0, 0)).Position - world.origin.Position)
	local windowBase: Vector3
	if oldModel then
		local box, size = oldModel:GetBoundingBox()
		local reach = math.abs(box.RightVector:Dot(east)) * size.X / 2 + math.abs(box.LookVector:Dot(east)) * size.Z / 2
		windowBase = ground(box.Position + east * (reach + 0.4))
	else
		windowBase = ground(ctx.toWorld(oldSpec.x + oldSpec.size.X / 2 + 0.2, oldSpec.z))
		note("gare historique introuvable : fenêtre posée d'après la Config")
	end
	local windowFoot = CFrame.lookAt(windowBase + Vector3.new(0, 3, 0), windowBase + Vector3.new(0, 3, 0) + east)
	local window = kit("ChaletWindow", windowFoot)
	local windowCenter = (marker(window, "WindowCenter") or windowFoot * CFrame.new(0, 4.2, 0)).Position
	local roomLight = Instance.new("PointLight")
	roomLight.Color = WARM
	roomLight.Brightness = 2.5
	roomLight.Range = 10
	roomLight.Shadows = tier.lampShadows
	local roomHolder = Props.Part(
		Props.Folder(),
		"Prop_HeritageRoomLight",
		Vector3.new(0.3, 0.3, 0.3),
		(marker(window, "RoomLight") or windowFoot * CFrame.new(0, 4.3, 1.3)) * CFrame.new(0, 0, 0.8),
		WARM
	)
	roomHolder.Transparency = 1
	roomLight.Parent = roomHolder
	local kitSilhouette: BasePart? = nil
	if window then
		for _, part in partsOf(window) do
			if string.find(part.Name, "_Silhouette_", 1, true) then
				kitSilhouette = part
			end
		end
	end
	local silhouetteModel = character("EmileOld", "Emile", oldStyle)
	local silhouetteRig = prepare(silhouetteModel, "silhouette")
	local headMarker = marker(window, "SilhouetteHead") or windowFoot * CFrame.new(-0.1, 4.6, 1.12)
	local silhouetteFoot = (headMarker * CFrame.new(0, -5.1, 0.6)).Position
	actor("Silhouette", silhouetteModel, silhouetteRig, facing(silhouetteFoot, east), poses.Silhouette)
	if kitSilhouette and silhouetteRig then
		kitSilhouette.LocalTransparencyModifier = 1 -- le rig R15 la remplace
		kitSilhouette = nil
	end

	-- File de skieurs à la gare (plan 1), tournés vers la gare. DEC-115 (Play du 2026-12-10 : ils étaient encore en
	-- blocs) : les MÊMES personnages R15 que les visiteurs (Characters/R15Rig, gabarits du serveur, sans bonnet ni
	-- masque), sur leurs skis, animation d'attente (Queue, repli Idle) décalée d'un skieur à l'autre. Membres non ancrés
	-- (Motor6D vers la racine ancrée) : notés dans `limbs` pour qu'anchorAll ne les fige pas. Gabarits absents
	-- (réglage Legacy ou serveur pas prêt) : anciens mannequins, même place.
	local skiers = Instance.new("Model")
	skiers.Name = "Prop_HeritageSkiers"
	skiers.Parent = Props.Folder()
	local queue = CFG.Queue
	local queueRigs: { { rig: R15Rig.Rig, phase: number } } = {}
	local templates = if R15Rig.Ready() then R15Rig.Count() else 0
	for index = 1, queue.Count do
		local offset, appearance, phase = Rules.QueueSlot(queue, index, templates)
		local foot = facing(ground((kitFoot * CFrame.new(offset)).Position), -kitFoot.LookVector)
		local rig = if templates > 0 then R15Rig.New(appearance) else nil
		if rig then
			rig.holder.Parent = skiers
			R15Rig.Place(rig, foot, true)
			for _, part in partsOf(rig.holder) do
				if part ~= rig.root then
					limbs[part] = true
				end
			end
			table.insert(queueRigs, { rig = rig, phase = phase })
		else
			local mannequin =
				Props.Mannequin("Skier", { coat = if index % 2 == 0 then COLORS.Navy else COLORS.Red }).model
			mannequin:PivotTo(foot)
			mannequin.Parent = skiers
		end
	end
	-- Pistes chargées une fois les rigs dans le Workspace (Animator:LoadAnimation), décalées dans la boucle.
	for _, entry in queueRigs do
		R15Rig.Play(entry.rig, queue.Clip :: R15Rules.ClipKey, 1)
		-- QA S3-10 (2026-12-10) : la piste vient d'être chargée (durée encore nulle) ; le décalage est posé dès
		-- qu'elle l'est, sinon les skieurs de la file piétinaient tous en même temps.
		R15Rig.SetPhase(entry.rig, entry.phase)
	end
	note(
		if #queueRigs > 0
			then `file : {#queueRigs} skieurs R15 (gabarits des visiteurs), {queue.Count - #queueRigs} mannequins`
			else "file : gabarits R15 absents, mannequins"
	)

	-- ----- Particules (x1 / x0,5 / x0,33 selon le niveau) -----
	local snowHolder, snowFx = emitter(CFrame.identity, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(COLORS.White),
		LightEmission = 0.15,
		Size = NumberSequence.new(0.16),
		Lifetime = NumberRange.new(3, 4.5),
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0.5, -1.8, 0),
	})
	snowHolder.Size = Vector3.new(60, 2, 50)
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
	for _, at in { dropLeft, dropRight, bolt + Vector3.new(0, 1.5, 0) } do
		local _, fx = emitter(CFrame.new(at), {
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
	local puffHolder, puffFx = emitter(CFrame.new((dropLeft + dropRight) / 2 + Vector3.new(0, 0.5, 0)), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(COLORS.White),
		Size = sequenceOf(0.4, 1.4),
		Transparency = sequenceOf(0.3, 1),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, -8, 0),
	})
	puffHolder.Size = Vector3.new(9, 1, 2)
	local cableSnow: { BasePart } = {}
	if pulleyRusty then
		for _, part in partsOf(pulleyRusty) do
			if string.find(part.Name, "_CableSnow_", 1, true) then
				table.insert(cableSnow, part)
			end
		end
	end

	-- ----- Monde caché -----
	local station = world.station
	local liftContainer: Instance? = nil
	if station and liftModel then
		liftContainer = liftModel
		while liftContainer and liftContainer.Parent ~= station do
			liftContainer = liftContainer.Parent
		end
	end
	local function topUnder(root: Instance, item: Instance): Instance?
		local current: Instance? = item
		while current and current.Parent ~= root do
			current = current.Parent
		end
		return current
	end
	local function nameHidden(name: string): boolean
		local lower = string.lower(name)
		for _, pattern in ALWAYS_HIDDEN_NAMES do
			if string.find(lower, pattern, 1, true) then
				return true
			end
		end
		return false
	end
	-- Toujours caché : télésièges (genre Chair), sièges animés, vieux télésiège des vestiges, télécabines du décor.
	local alwaysRoots: { Instance } = {}
	if station then
		for _, item in station:GetDescendants() do
			if
				item:IsA("Model")
				and (item:GetAttribute(LATTR.LiftKind) == "Chair" or string.find(item.Name, "OldChairlift", 1, true))
			then
				table.insert(alwaysRoots, item)
			end
		end
	end
	for _, item in world.valley:GetDescendants() do
		if item:IsA("Model") and nameHidden(item.Name) then
			table.insert(alwaysRoots, item)
		end
	end
	if liftChoice.hiddenReal then
		table.insert(alwaysRoots, liftChoice.hiddenReal) -- débogage standIn : le vrai téléski, caché tout du long
	end
	local alwaysGroup = newGroup(function(): { Instance }
		local roots = table.clone(alwaysRoots)
		local seats = Workspace:FindFirstChild("MET_ChairSeats")
		if seats then
			table.insert(roots, seats)
		end
		return roots
	end, function()
		return false
	end)
	-- Passé (plans 1 à 4) : la station construite (sauf le téléski) et les vestiges (sauf la gare historique).
	local builtGroup = newGroup(function(): { Instance }
		return if station then { station } else {}
	end, function(item: Instance): boolean
		if station == nil or item == station then
			return true
		end
		local top = topUnder(station, item)
		if top == nil or top == liftContainer then
			return true
		end
		if top.Name == "Heritage" then
			local vestige = topUnder(top, item)
			return vestige == nil or string.find(vestige.Name, "OldStation", 1, true) ~= nil
		end
		return false
	end)
	-- Vrai téléski caché aux plans 1 à 5. Restauré : seule sa gare aval (poulie, cabane) est cachée ; ses pylônes, câbles,
	-- perches et sa gare amont restent (la ligne du kit d'Émile), et ses lanternes sont cachées TOUTE la cinématique
	-- (lampGroup : les lanternes locales, aux mêmes places, s'allument au plan 5 et restent allumées au plan 6).
	local LINE_PARTS: { [string]: boolean } = {
		CableUp = true,
		CableDown = true,
		Hanger = true,
		Bar = true,
		TopBase = true,
		TopHouse = true,
		TopRoof = true,
		TopFoundation = true,
		TopStation = true,
	}
	local function isRealLamp(item: Instance): boolean
		for _, lamp in realLamps do
			if item == lamp or item:IsDescendantOf(lamp) then
				return true
			end
		end
		return false
	end
	local liftGroup = newGroup(function(): { Instance }
		return if liftModel then { liftModel } else {}
	end, function(item: Instance): boolean
		local real = liftModel
		if not restored or real == nil then
			return false
		end
		local top = topUnder(real, item)
		if top == nil then
			return true
		end
		local name = top.Name
		return LINE_PARTS[name] == true
			or string.sub(name, 1, 6) == "Pylon_"
			or string.sub(name, 1, 9) == "Crossbar_"
			or isRealLamp(item)
	end)
	local lampGroup = newGroup(function(): { Instance }
		return realLamps
	end, function()
		return false
	end)
	setHidden(lampGroup, true)
	local visitorsGroup = newGroup(function(): { Instance }
		local visitors = Workspace:FindFirstChild("MET_Visitors")
		return if visitors then { visitors } else {}
	end, function()
		return false
	end)
	setHidden(alwaysGroup, true)

	-- ----- Ancrage : tout ce qui n'est pas un membre de personnage est ancré, rien ne touche ni ne collisionne -----
	local function anchorAll()
		-- 2026-12-11 (écharpes qui volent) : visiteurs et sièges cachés recachés si un autre script les a remontrés.
		refreshHidden(visitorsGroup)
		refreshHidden(alwaysGroup)
		for _, part in partsOf(Props.Folder()) do
			if not limbs[part] and not part.Anchored then
				part.Anchored = true
			end
			if part.CanCollide then
				part.CanCollide = false
			end
			if part.CanTouch then
				part.CanTouch = false
			end
			if part.CanQuery then
				part.CanQuery = false
			end
		end
	end
	anchorAll()

	-- ----- Caméras (posées une fois ; contrôle de la vue par rayons) -----
	local excludeBase: { Instance } = { Props.Folder() }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(excludeBase, other.Character)
		end
	end
	for _, name in { "MET_Visitors", "MET_ChairSeats" } do
		local found = Workspace:FindFirstChild(name)
		if found then
			table.insert(excludeBase, found)
		end
	end
	local function clearLine(from: Vector3, to: Vector3, stopShort: number, withStation: boolean): boolean
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local exclude = table.clone(excludeBase)
		if not withStation and station then
			table.insert(exclude, station)
		end
		params.FilterDescendantsInstances = exclude
		params.IgnoreWater = true
		local delta = to - from
		local length = delta.Magnitude
		if length <= stopShort + 0.1 then
			return true
		end
		return Workspace:Raycast(from, delta.Unit * (length - stopShort), params) == nil
	end
	local function lifted(p: Vector3, minAbove: number): Vector3
		local floor = groundY(p) + minAbove
		return if p.Y < floor then Vector3.new(p.X, floor, p.Z) else p
	end
	local function fixed(frame: CFrame, from: Vector3, look: Vector3, fov: number): Cam
		local position = lifted((frame * CFrame.new(from)).Position, 1.5)
		return { cf = CFrame.lookAt(position, (frame * CFrame.new(look)).Position), fov = fov }
	end
	-- Large (plan 1) : autour de la gare aval, le premier point de vue qui voit la gare et la ligne.
	local function wideOnLift(fov: number, withStation: boolean): (Cam, number)
		local target = liftBottom + up * 16 + Vector3.new(0, 4, 0)
		local station0 = liftBottom + Vector3.new(0, 4, 0)
		local candidates = {
			Vector3.new(-26, 13, -40),
			Vector3.new(26, 13, -40),
			Vector3.new(0, 15, -46),
			Vector3.new(-38, 11, -26),
			Vector3.new(38, 11, -26),
			Vector3.new(-20, 24, -62),
		}
		for index, offset in candidates do
			local base = (kitFoot * CFrame.new(offset.X, 0, offset.Z)).Position
			local position = Vector3.new(base.X, groundY(base) + offset.Y, base.Z)
			if clearLine(position, target, 2, withStation) and clearLine(position, station0, 2, withStation) then
				return { cf = CFrame.lookAt(position, target), fov = fov }, index
			end
		end
		local base = (kitFoot * CFrame.new(candidates[1].X, 0, candidates[1].Z)).Position
		return { cf = CFrame.lookAt(Vector3.new(base.X, groundY(base) + candidates[1].Y, base.Z), target), fov = fov },
			0
	end
	local shots = CFG.Shots
	local cams: { Cam } = {}
	-- Plan 1 (Studio Director, v2.1) : plan large FIXE depuis l'aval, la file de skieurs mène à la poulie et à Émile
	-- jeune ; le kit est toujours visible au plan 1 (le vrai téléski fait partie des constructions, cachées au passé).
	cams[1] = fixed(kitFoot, Vector3.new(-13, 7.5, -30), Vector3.new(0, 3, 2), shots[1].fov or 50)
	note("plan 1 : plan large fixe depuis l'aval (kit, skieurs, Émile jeune)")
	-- Plan 2 (Play du 2026-12-10 : Steve regardait hors du cadre) : caméra CALCULÉE sur Steve réel (avant de sa racine,
	-- position de sa tête, boulon) : trois quarts face, côté de la clé d'abord, mains sur le boulon et regard dans le
	-- champ (Rules.BoltCamera, Config BoltCamera). Posée ici sur la pose de départ, puis recalée UNE fois sur la pose
	-- animée réelle avant que le plan ne soit montré (update, sous le plan 1).
	local youngHeadFound = if youngRig then youngRig.parts.Head else youngModel:FindFirstChild("Head", true)
	local youngHead: BasePart? = if youngHeadFound and youngHeadFound:IsA("BasePart") then youngHeadFound else nil
	local function boltCam(): (Cam, string)
		local headPos = if youngHead then youngHead.Position else (young.pivot * CFrame.new(0, 4.6, 0)).Position
		local rootLook = if youngRig then youngRig.root.CFrame.LookVector else young.pivot.LookVector
		local face, corrected = Rules.BoltFacing(rootLook, headPos, bolt)
		local first: Cam? = nil
		for attempt, yaw in CFG.BoltCamera.Yaws do
			local cf, fov = Rules.BoltCamera(headPos, bolt, face, yaw, CFG.BoltCamera, 16 / 9, CFG.Framing.SafeShare)
			local position = lifted(cf.Position, 1.5)
			if position ~= cf.Position then
				cf = CFrame.lookAt(position, cf.Position + cf.LookVector * CFG.BoltCamera.Distance)
			end
			local cam: Cam = { cf = cf, fov = fov }
			first = first or cam
			if clearLine(position, headPos, 0.8, false) and clearLine(position, bolt, 0.5, false) then
				return cam,
					`essai {attempt} ({yaw}°), angle {string.format("%.1f", fov)}°{if corrected
						then ", avant de Steve pris sur l'axe tête -> boulon (racine retournée)"
						else ""}`
			end
		end
		return first :: Cam, "aucun point de vue dégagé : 1er essai"
	end
	local boltLine: string
	cams[2], boltLine = boltCam()
	note(`plan 2 : caméra calculée sur Steve, {boltLine}`)
	cams[3] = fixed(benchFoot, Vector3.new(3, 3.4, -12), Vector3.new(-1.5, 2.8, 2.5), shots[3].fov or 45)
	cams[4] = fixed(cabinFoot, Vector3.new(12.5, 6.0, -8.0), Vector3.new(0.2, 4.6, -1.2), shots[4].fov or 55) -- v2.1 : Émile de profil au levier
	cams[5] = fixed(kitFoot, Vector3.new(-8.5, 4.0, -10), Vector3.new(0, 3.2, -3.8), shots[5].fov or 50)
	-- Plan 6 : le téléski au premier plan, la fenêtre de la gare historique au fond, tous deux dans les 60 % centraux.
	do
		local lift = liftBottom + up * 10 + Vector3.new(0, 5, 0)
		local away = flat(lift - windowCenter)
		local side = Vector3.new(-away.Z, 0, away.X)
		local chosen: Cam? = nil
		local pick = 0
		local tries = 0
		for _, distance in { 150, 210, 110 } do
			for _, offset in { 40, -40, 70, -70 } do
				for _, height in { 14, 28 } do
					tries += 1
					if chosen == nil then
						local base = lift + away * distance + side * offset
						local position = Vector3.new(base.X, groundY(base) + height, base.Z)
						if clearLine(position, windowCenter, 2, true) and clearLine(position, lift, 8, true) then
							local look = ((lift - position).Unit + (windowCenter - position).Unit).Unit
							local frame = CFrame.lookAt(position, position + look)
							local safe = CFG.Framing.SafeShare
							local need = 0
							for _, point in { lift, windowCenter } do
								local p = frame:PointToObjectSpace(point)
								local depth = math.max(-p.Z, 1)
								local tx = math.abs(p.X) / depth / safe -- tan(hfov/2) au moins
								local ty = math.abs(p.Y) / depth / safe -- tan(vfov/2) au moins
								need = math.max(need, tx / (16 / 9), ty)
							end
							local fov = math.clamp(math.deg(2 * math.atan(need * 1.1)), 8, 40)
							chosen = { cf = frame, fov = fov }
							pick = tries
						end
					end
				end
			end
		end
		if chosen then
			cams[6] = chosen
			note(`plan 6 : point de vue {pick}, angle {string.format("%.1f", chosen.fov)}°`)
		else
			local fallback = wideOnLift(shots[1].fov or 50, true)
			cams[6] = fallback
			note("plan 6 : la fenêtre n'est visible d'aucun point de vue essayé, plan large du téléski seul")
		end
	end
	local function cameraAt(t: number): (CFrame, number)
		local index = Rules.ShotIndexAt(shots, t)
		local shot = shots[index]
		local cam = cams[index]
		local push = if ctx.reduced then 0 else math.min(shot.push, CFG.MaxPush)
		local cf = cam.cf + cam.cf.LookVector * (push * Rules.PushU(shot, t))
		-- Plan 5 (créateur, 2026-12-09) : la caméra se tourne un peu vers le haut et suit les lanternes à mesure
		-- qu'elles s'allument (de la 1re à la dernière), sans bouger de place. Coupé si « Réduire les mouvements ».
		if index == 5 and not ctx.reduced and #lamps > 0 then
			local follow = Rules.LampFollow(t, CFG.Lamps, #lamps)
			if follow.weight > 0 then
				local first = lampHead(1)
				local last = lampHead(#lamps)
				local along = first:Lerp(last, follow.along)
				local base = cf.Position + cf.LookVector * (first - cf.Position).Magnitude
				cf = CFrame.lookAt(cf.Position, base:Lerp(along, follow.weight))
			end
		end
		return cf, cam.fov
	end

	-- ----- Visibilité par plan (changée seulement au changement de plan, sous le noir ou le voile plein) -----
	local function inShots(list: { number }, index: number): boolean
		return table.find(list, index) ~= nil
	end
	local kitShots = if realLift then { 1, 2, 4 } else { 1, 2, 4, 6 }
	local fades: { [string]: Fadeable } = {
		pulleyNew = fadeable(pulleyNew or Instance.new("Model")),
		pulleyRusty = fadeable(pulleyRusty or Instance.new("Model")),
		cabin = fadeable(cabin or Instance.new("Model")),
		fallback = fadeable(fallbackKit),
		cable = fadeable(cableModel),
		lamps = fadeable(lampModel),
		young = fadeable(young.model),
		youngWrench = fadeable(youngWrench),
		youngWrenchHead = fadeable(youngWrenchHead),
		bench = fadeable(bench),
		booth = fadeable(booth),
		seated = fadeable(seated.model),
		lever = fadeable(leverActor.model),
		player = fadeable(playerActor.model),
		playerWrench = fadeable(playerWrench),
		playerWrenchHead = fadeable(playerWrenchHead),
		skiers = fadeable(skiers),
		window = fadeable(window or Instance.new("Model")),
		silhouette = fadeable(silhouetteModel),
		room = fadeable(roomHolder),
	}
	local cabinFade = fadeable(cabinHolder)
	local VIS: { [string]: { number } } = {
		pulleyNew = kitShots,
		pulleyRusty = if realLift then { 5 } else { 5 },
		cabin = { 1, 2, 4 },
		fallback = if realLift then { 1, 2, 4, 5 } else { 1, 2, 4, 5, 6 },
		cable = if restored then {} elseif realLift then { 1, 2, 4, 5 } else { 1, 2, 4, 5, 6 },
		lamps = { 5, 6 },
		young = { 1, 2 },
		youngWrench = { 1, 2 },
		youngWrenchHead = { 1, 2 },
		bench = { 3 },
		booth = { 3 },
		seated = { 3 },
		lever = { 4 },
		player = { 5 },
		playerWrench = { 5 },
		playerWrenchHead = { 5 },
		skiers = { 1 },
		window = { 6 },
		silhouette = { 6 },
		room = { 6 },
	}
	-- DEC-115 : caisse sous Steve jeune (animation Blender), vue avec lui.
	if youngCrate then
		fades.youngCrate = fadeable(youngCrate)
		VIS.youngCrate = VIS.young
	end
	-- Clé de Steve à la place des clés à cliquet (mêmes plans).
	if youngKey then
		fades.youngKey = fadeable(youngKey)
		VIS.youngKey = VIS.youngWrench
		VIS.youngWrench, VIS.youngWrenchHead = {}, {}
	end
	if playerKey then
		fades.playerKey = fadeable(playerKey)
		VIS.playerKey = VIS.playerWrench
		VIS.playerWrench, VIS.playerWrenchHead = {}, {}
	end
	-- Membres masqués de la copie de l'avatar (HumanoidRootPart) : setAlpha ne touche que les pièces visibles.
	local SNOW_RATE = { 25, 0, 45, 60, 0, 0 }
	local DUST_RATE = { 6, 6, 0, 0, 0, 0 }
	local currentShot = 0
	local function applyShot(index: number)
		currentShot = index
		for key, item in fades do
			setAlpha(item, if inShots(VIS[key], index) then 1 else 0)
		end
		setAlpha(cabinFade, if inShots(VIS.cabin, index) then 1 else 0)
		setHidden(builtGroup, index <= 4)
		setHidden(liftGroup, realLift and index <= 5)
		setHidden(visitorsGroup, index <= 5)
		auditAccessories(`plan {index}`)
		-- Particules de l'ambiance : posées autour de la nouvelle caméra et pré-remplies (aucune neige qui « arrive »).
		local cf = cams[index].cf
		snowHolder.CFrame = cf * CFrame.new(0, 14, -22)
		dustHolder.CFrame = cf * CFrame.new(0, 0, -7)
		snowFx.Rate = ParticleBudget.Rate(tier, SNOW_RATE[index])
		dustFx.Rate = ParticleBudget.Rate(tier, DUST_RATE[index])
		snowFx:Clear()
		dustFx:Clear()
		if SNOW_RATE[index] > 0 then
			snowFx:Emit(ParticleBudget.Count(tier, math.floor(SNOW_RATE[index] * 3.5)))
		end
		if DUST_RATE[index] > 0 then
			dustFx:Emit(ParticleBudget.Count(tier, DUST_RATE[index] * 4))
		end
	end

	-- ----- Mise à jour (chaque image) -----
	local burst: { [string]: boolean } = {}
	local lastAnchor = os.clock()
	local animChecked = false
	local boltCamLive = false
	local function poseWithBreath(base: Pose, t: number, phase: number): Pose
		local pose = table.clone(base)
		local breath = Rules.BreathAngle(t + phase, CFG.Breath.amplitude, CFG.Breath.period)
		pose.Waist = (base.Waist or CFrame.identity) * CFrame.Angles(math.rad(breath), 0, 0)
		pose.Neck = (base.Neck or CFrame.identity) * CFrame.Angles(math.rad(-breath * 0.5), 0, 0)
		return pose
	end
	local function withStroke(base: Pose, angle: number): Pose
		if angle == 0 then
			return base
		end
		local pose = table.clone(base)
		pose.RightShoulder = CFrame.Angles(0, math.rad(angle), 0) * (base.RightShoulder or CFrame.identity)
		return pose
	end
	-- pose nil (mode « Anim ») : Transform réels posés par l'animation (cinématique directe : aucune image de retard).
	-- Clé de Steve TENUE (test PS5 du 2026-12-10) : repère Grip dans la paume, axe Grip -> Jaw vers le boulon
	-- (HeldItemRules.HoldPivot) ; paume trop près du boulon : la clé part à l'horizontale vers l'avant du personnage
	-- (Play du 2026-12-10 : l'avant de la main, bras tendu, pointait vers le haut : clé dressée au-dessus de la tête).
	-- Sans main (mannequin) : clé posée en biais, mâchoires sur le boulon.
	local function placeKey(key: Model?, palm: Vector3?, handForward: Vector3, free: boolean?)
		local jaw = held.jaw
		if key == nil or jaw == nil then
			return
		end
		if palm == nil then
			local slant = Vector3.new(0.6, -0.6, 0).Unit
			key:PivotTo(HeldItemRules.HoldPivot(held.tip - slant * held.length, held.tip, held.grip, jaw, slant, 0))
			return
		end
		-- `free` : clé lâchée du boulon (seuil de visée infini : toujours à l'horizontale devant la main).
		key:PivotTo(
			HeldItemRules.HoldPivot(
				palm,
				held.tip,
				held.grip,
				jaw,
				handForward,
				if free then math.huge else held.minAim
			)
		)
	end
	local function placeWrench(item: Actor, pose: Pose?, handle: BasePart, head: BasePart, key: Model?, free: boolean?)
		local rig = item.rig
		local palm = if rig then PoseRig.PalmPosition(rig, "Right", pose, item.pivot) else nil
		local forward = HeldItemRules.Forward(item.pivot.LookVector)
		placeKey(key, palm, forward, free)
		if palm == nil then
			handle.CFrame = CFrame.new(bolt + Vector3.new(0, 0.4, 0))
			head.CFrame = CFrame.new(bolt + Vector3.new(0, 0.1, 0))
			return
		end
		-- Clé en pièces simples : du poing au boulon, ou à l'horizontale devant le personnage si le poing est sur le boulon.
		local tip = if not free and (held.tip - palm).Magnitude >= held.minAim
			then held.tip
			else palm + forward * held.length
		local length = math.clamp((tip - palm).Magnitude, 0.3, 2)
		handle.Size = Vector3.new(0.14, 0.14, length)
		handle.CFrame = CFrame.lookAt((palm + tip) / 2, tip)
		head.CFrame = CFrame.lookAt(tip, tip + (tip - palm))
	end
	local function driveAnim(item: Actor, t: number)
		local index, animTime = Rules.GesturePose(item.entries, CFG.Animations, t)
		if index == nil then
			return
		end
		local track = item.tracks[index]
		local fadeIn = 0
		if item.current ~= index then
			local previous = if item.current then item.tracks[item.current :: number] else nil
			if previous and previous ~= track and previous.IsPlaying then
				-- Enchaînement de deux gestes (serrage -> se penche) : fondu croisé, jamais de saut de pose.
				previous:Stop(GESTURE_BLEND)
				fadeIn = GESTURE_BLEND
			end
			item.current = index
		end
		AnimationBank.Drive(track, animTime, fadeIn)
	end

	local function update(t: number)
		local index = Rules.ShotIndexAt(shots, t)
		if index ~= currentShot then
			applyShot(index)
		end
		-- Plan 2 : caméra recalée une fois sur la pose réelle de Steve (geste lancé depuis BoltR15.From), pendant que le
		-- plan 1 est encore à l'écran : le plan 2 s'ouvre directement sur le bon cadre.
		if not boltCamLive and index <= 2 and t >= shots[2].from - BOLT_CAM_LEAD then
			boltCamLive = true
			local line: string
			cams[2], line = boltCam()
			print(`[Heritage] plan 2 : caméra recalée sur la pose animée de Steve, {line}`)
		end

		-- Personnages : pose tenue + respiration (mode « Pose »), ou animation calée sur l'horloge (mode « Anim »).
		for _, item in actors do
			if item.mode == "Anim" then
				driveAnim(item, t)
			end
		end
		-- Plan 1 (test PS5 du 2026-12-12 : « les poteaux n'apparaissent pas ») : preuve dans le journal.
		if index == 1 and not burst.pylons and t >= 1 then
			burst.pylons = true
			local present, shown = countPylons(liftModel)
			local line =
				`[Heritage] plan 1 : {present} pylône(s) présent(s), {shown} visible(s) ({liftChoice.source})`
			if shown > 0 then
				print(line)
			else
				warn(line)
			end
		end
		if young.mode == "Pose" and young.rig and index <= 3 then
			local pose = withStroke(poseWithBreath(young.pose, t, 0), Rules.StrokeAngle(CFG.Strokes.EmileBolt, t))
			PoseRig.Apply(young.rig :: Rig, pose)
			placeWrench(young, pose, youngWrench, youngWrenchHead, youngKey)
		elseif young.mode == "Anim" and index <= 3 then
			-- Geste After (se penche, regarde la ligne) : la clé quitte le boulon et reste tenue, à l'horizontale.
			local after = if boltPlays then boltPlays[2] else nil
			placeWrench(young, nil, youngWrench, youngWrenchHead, youngKey, after ~= nil and t >= after.from)
		end
		-- Plan 3 (test PS5 du 2026-12-12) : geste assis calé sur Seat_1 sous les plans 1 et 2 ; au plan 3, sans calage
		-- réussi, repli sur la pose calculée (sous le noir) ; puis preuve sur les pièces réelles dans le journal.
		if seated.mode == "Anim" and index <= 2 then
			fitBench(seated, benchFit, t)
		elseif seated.mode == "Anim" and index >= 3 and benchFit.calibrated == 0 and seated.rig then
			benchFallback(seated, benchFit)
		end
		if seated.mode == "Pose" and seated.rig and index >= 2 and index <= 4 then
			PoseRig.Apply(seated.rig :: Rig, poseWithBreath(seated.pose, t, 1.1))
		end
		if index == 3 and not benchFit.logged and t >= shots[3].from + 0.6 then
			benchFit.logged = true
			logBench(seated, benchFit)
		end
		local pullU = Rules.Ramp(t, CFG.Pull.from, CFG.Pull.to)
		if leverActor.mode == "Pose" and leverActor.rig and index >= 3 and index <= 5 and #pullPoses > 0 then
			local scaled = pullU * (#pullPoses - 1)
			local lower = math.clamp(math.floor(scaled) + 1, 1, #pullPoses)
			local upper = math.min(lower + 1, #pullPoses)
			local frac = scaled - (lower - 1)
			local pose = table.clone(pullPoses[lower])
			local a = pullPoses[lower].RightShoulder or CFrame.identity
			local b = pullPoses[upper].RightShoulder or CFrame.identity
			pose.RightShoulder = a:Lerp(b, frac)
			PoseRig.Apply(leverActor.rig :: Rig, poseWithBreath(pose, t, 2.3))
		end
		if playerActor.mode == "Pose" and playerActor.rig and index >= 4 then
			local pose = withStroke(poseWithBreath(playerActor.pose, t, 0.6), Rules.StrokeAngle(CFG.Strokes.Player, t))
			PoseRig.Apply(playerActor.rig :: Rig, pose)
			placeWrench(playerActor, pose, playerWrench, playerWrenchHead, playerKey)
		elseif playerActor.mode == "Anim" then
			placeWrench(playerActor, nil, playerWrench, playerWrenchHead, playerKey)
		end

		-- Levier (action voulue du plan 4) et lampe de la cabane qui s'éteint au clac.
		local frame = leverAt(pullU)
		for i, part in handleParts do
			part.CFrame = frame * handleRel[i]
		end
		local lampOn = t < CFG.Pull.to
		if cabinLight.Enabled ~= (lampOn and inShots(VIS.cabin, index)) then
			cabinLight.Enabled = lampOn and inShots(VIS.cabin, index)
		end
		cabinLight:SetAttribute("MET_HeritageOff", not lampOn)
		if not lampOn and not burst.lampOff then
			burst.lampOff = true
			for _, part in lampParts do
				part.Material = Enum.Material.SmoothPlastic
				part.Color = Color3.fromRGB(70, 62, 50)
				for _, light in part:GetDescendants() do
					if light:IsA("Light") then
						light.Enabled = false
						light:SetAttribute("MET_HeritageOff", true)
					end
				end
			end
		end

		-- Plan 5 : neige du câble secouée, poudre dorée, lampes de la ligne une à une ; plan 6 : toutes allumées.
		if index == 5 then
			local fall = Rules.Ramp(t, CFG.Gold.from, CFG.Gold.from + 0.5)
			for _, part in cableSnow do
				part.LocalTransparencyModifier = fall
			end
			if t >= CFG.Gold.from and not burst.puff then
				burst.puff = true
				puffFx:Emit(ParticleBudget.Count(tier, 30))
			end
		end
		local gold = index == 5 and t >= CFG.Gold.from and t < CFG.Gold.to
		for _, fx in goldFx do
			fx.Rate = if gold then ParticleBudget.Rate(tier, 40) else 0
		end
		for _, lamp in lamps do
			local lit = (index == 5 and t >= lamp.at) or index == 6
			if lit ~= lamp.lit then
				lamp.lit = lit
				setLamp(lamp.model, lit)
			end
		end
		-- Plan 6 : la silhouette s'efface (fondu voulu).
		if index == 6 then
			local alpha = 1 - Rules.Ramp(t, CFG.SilhouetteFade.from, CFG.SilhouetteFade.to)
			setAlpha(fades.silhouette, alpha)
			if kitSilhouette then
				kitSilhouette.LocalTransparencyModifier = 1 - alpha
			end
		elseif kitSilhouette then
			kitSilhouette.LocalTransparencyModifier = 1
		end

		-- Garde-fous (1 fois par seconde) : tout reste ancré ; gestes non chargés signalés une fois.
		local now = os.clock()
		if now - lastAnchor >= 1 then
			lastAnchor = now
			anchorAll()
			if not animChecked then
				animChecked = true
				for _, item in actors do
					if item.mode == "Anim" then
						for i, entry in item.entries do
							local track = item.tracks[i]
							if track == nil or track.Length <= 0 then
								warn(
									`[Heritage] geste {entry.gesture} ({item.name}) non chargé : pose fixe à la place`
								)
							end
						end
					end
				end
			end
		end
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

	update(0)

	local function cleanup()
		setHidden(builtGroup, false)
		setHidden(liftGroup, false)
		setHidden(lampGroup, false)
		setHidden(visitorsGroup, false)
		setHidden(alwaysGroup, false)
		AnimationBank.StopAll()
		auditAccessories("après la fin")
		-- Les accessoires (dossier Props) sont détruits par Props.ClearAll (HeritagePlayer).
	end

	return {
		cameraAt = cameraAt,
		gameCamera = gameCamera,
		gameFocus = focus,
		update = update,
		report = function(): { string }
			return notes
		end,
		cleanup = cleanup,
	}
end

return HeritageScene
