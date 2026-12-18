--!strict
-- HandsOnOpeningScene : scène de l'ouverture du nouveau début (« Marcel sur son banc », ≈ 31 s, Config/HandsOnOpening) : plan large de la station vivante, banc et Marcel assis (vrai R15, pose écrite à la main), neige qui s'empile, barbe qui blanchit, skieurs qui disparaissent, horloge accélérée, copie de l'avatar qui arrive, clé tendue puis sautée dans la main ; quatre phrases ; emplacements de musique et de sons. Propriétaire : lead-luau-developer.
--
-- - Tout est LOCAL (ce client seul) ; le vrai personnage n'est jamais déplacé : il est masqué localement pendant toute
--   la scène, et une COPIE locale de l'avatar (Props.AvatarCopy, animations de marche et d'attente du personnage)
--   arrive à ses pieds au plan 4. La caméra finit exactement sur la caméra de jeu, dans son dos (SequencePlayer).
-- - Repères (Config/HandsOnOpening) : « Meet » = pieds du vrai personnage, face à son regard ; « Bench » = banc posé
--   sur le côté du joueur (BenchAhead, BenchSide), Marcel tourné vers lui, dossier dans son dos. Sol : rayon sur le
--   décor (personnages et accessoires exclus), repli : pieds du personnage.
-- - Marcel : gabarit R15 nommé (MarcelPose.New ; attendu au plus MarcelWait s, sinon erreur : le contrôleur joue la
--   version « désactivée »), dans sa tenue de Config/CharacterRigs, skis retirés, assis par le clip « Sit » existant ;
--   tête et bras droit écrits après l'animation (PreSimulation). Barbe (petite ellipsoïde) et neige des épaules et des
--   genoux = pièces simples locales (plus de neige sur la tête : Play du 17/12).
-- - Lumière : Lighting.ClockTime local (LightingController est en pause pendant une cinématique) et une correction de
--   couleur « MET_CinematicHandsOnNight » ; tout est rendu à la fin.
-- - Plan large du début (DEC-192 point 7) : décor de HandsOnOpeningStation, posé pendant le noir, retiré juste avant le
--   plan sur Marcel ; plein jour ; les 4 skieurs R15 y glissent aussi. Une erreur dans ce décor n'arrête pas la scène.
--   Studio : MET_Debug « HandsOnStation » fige ce plan et règle son cadre (attributs du Player, lus ici).
-- - Sons : uniquement les emplacements de Config Music et Sounds (id vide = rien) ; plus aucun son de la bibliothèque.
-- - Après la scène (jouée ou passée) : le banc et Marcel RESTENT (dossier Workspace.MET_HandsOnBench, pièces locales),
--   assis, la tête qui suit le joueur de près, jusqu'à LingerStuds ou LingerSeconds, puis fondu et retrait. La clé
--   arrivée dans la main (KeyLanded) : Controllers/HandsOnRepairController pose la sienne au même endroit, sans éclat.
-- - « Réduire les mouvements » : caméra en images fixes (ShotRules), un seul tour d'horloge, ni souffle, ni tête qui
--   suit, ni rotation de la clé.
--
-- API (scène v2, SequencePlayer.SceneModule) : StreamPoints(ctx), Build(ctx), Disabled = nil (chemin habituel).
--   HandsOnOpeningScene.KeyLanded(): boolean   -- la clé est arrivée dans la main de la copie (dernière lecture)
--   HandsOnOpeningScene.ClearLinger()          -- retire le banc et Marcel restés après la scène

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicShots = require(Shared:WaitForChild("Config"):WaitForChild("CinematicShots"))
local HandsOnOpening = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnOpening"))
local HandsOnOpeningRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnOpeningRules"))

local Client = script.Parent.Parent
local MarcelWrench = require(Client:WaitForChild("HandsOn"):WaitForChild("MarcelWrench"))
local R15Rig = require(Client:WaitForChild("Characters"):WaitForChild("R15Rig"))
local InputController = require(Client:WaitForChild("Controllers"):WaitForChild("InputController"))
local MusicController = require(Client:WaitForChild("Controllers"):WaitForChild("MusicController"))
local SettingsController = require(Client:WaitForChild("Controllers"):WaitForChild("SettingsController"))

local OpeningPhrases = require(Client:WaitForChild("UI"):WaitForChild("OpeningPhrases"))

local HandsOnOpeningStation = require(script.Parent:WaitForChild("HandsOnOpeningStation"))
local MarcelPose = require(script.Parent:WaitForChild("MarcelPose"))
local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

local CFG = HandsOnOpening
local B = CFG.Beats
local R = HandsOnOpeningRules

local LINGER_NAME = "MET_HandsOnBench"
local MUSIC_NAME = "MET_HandsOnOpeningMusic"
local SOUND_PREFIX = "MET_HandsOnOpening_"
local NIGHT_NAME = "MET_CinematicHandsOnNight"
local SNOW_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local UP = Vector3.yAxis
local SOUND_FADE = 0.4 -- s : fondu de sortie des sons (fin ou passage)
local HEAD_FOLLOW_STUDS = 25 -- après la scène : Marcel suit le joueur des yeux en deçà
local HEAD_FOLLOW_MAX = 40 -- degrés

local HandsOnOpeningScene = {}

local keyLanded = false
local lingerFolder: Folder? = nil
local lingerConnection: RBXScriptConnection? = nil
local armConnection: RBXScriptConnection? = nil
local MUSIC_HOLD = "HandsOnOpening" -- pause de la musique du jeu (MusicController.Hold / Release)
local plays = 0 -- n° de lecture : le retour de la musique du jeu prévu par une lecture est annulé par la suivante

function HandsOnOpeningScene.KeyLanded(): boolean
	return keyLanded
end

function HandsOnOpeningScene.ClearLinger()
	local connection = lingerConnection
	if connection then
		connection:Disconnect()
		lingerConnection = nil
	end
	local arm = armConnection
	if arm then
		arm:Disconnect()
		armConnection = nil
	end
	local folder = lingerFolder
	if folder then
		folder:Destroy()
		lingerFolder = nil
	end
end

-- ===== Petites aides =====

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.new(0, 0, -1)
end

local function part(
	parent: Instance?,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.Magnitude > 2
	p.Parent = parent
	return p
end

local function setLocalHidden(parts: { BasePart }, hidden: boolean)
	for _, item in parts do
		if item.Parent then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function partsOf(model: Instance): { BasePart }
	local parts: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	return parts
end

-- Sol sous (x, z) : rayon sur le décor (personnages, accessoires de scène exclus) ; repli `fallbackY`.
local function groundY(position: Vector3, fallbackY: number, exclude: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	local hit = Workspace:Raycast(Vector3.new(position.X, fallbackY + 8, position.Z), Vector3.new(0, -20, 0), params)
	return if hit then hit.Position.Y else fallbackY
end

-- Volumes du joueur (Paramètres > Audio, % entiers ; 80 % si les réglages manquent).
local function audioFactor(key: string): number
	local ok, settings = pcall(SettingsController.Get)
	local audio = if ok and typeof(settings) == "table" then (settings :: any).audio else nil
	local percent = if typeof(audio) == "table" then audio[key] else nil
	return if typeof(percent) == "number" and percent == percent then math.clamp(percent / 100, 0, 1) else 0.8
end

local function newSound(name: string, id: string, looped: boolean): Sound
	for _, child in SoundService:GetChildren() do
		if child.Name == name and child:IsA("Sound") then
			child:Destroy()
		end
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = looped
	sound.Volume = 0
	sound.Parent = SoundService
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		if not ok then
			warn(`[HandsOnOpening] son non chargé ({name}) : {err}`)
		end
	end)
	return sound
end

local function fadeAndDestroy(sound: Sound?)
	if sound == nil or sound.Parent == nil then
		return
	end
	local tween = TweenService:Create(sound, TweenInfo.new(SOUND_FADE), { Volume = 0 })
	tween:Play()
	task.delay(SOUND_FADE + 0.05, function()
		sound:Destroy()
	end)
end

-- Échelle d'interface du joueur (comme HeritagePlayer) et réglage des sous-titres (aucun aujourd'hui ; 0 = coupés).
local function phraseSettings(): (boolean, number)
	local ok, settings = pcall(SettingsController.Get)
	local ui = if ok and typeof(settings) == "table" then (settings :: any).ui else nil
	if typeof(ui) ~= "table" then
		return true, 1
	end
	local device = InputController.GetDevice()
	local family = if device == "Gamepad" then "Gamepad" elseif device == "Touch" then "Touch" else "KeyboardMouse"
	local value = if typeof(ui.scale) == "table" then ui.scale[family] else nil
	return ui.subtitles ~= 0, if value == 1 then 1.15 elseif value == 3 then 1.1 else 1
end

-- Repère « Station » : sol de la place, tourné vers la montagne.
local function stationFrame(ctx: SceneContext): CFrame
	local center = ctx.toWorld(CFG.StationCenter.X, CFG.StationCenter.Y)
	return CFrame.lookAt(center, center + flat(ctx.world.origin:VectorToWorldSpace(Vector3.zAxis)))
end

-- Repères de la scène : pieds du vrai personnage (face à son regard) et banc (Marcel tourné vers le joueur).
local function frames(ctx: SceneContext, exclude: { Instance }): (CFrame, CFrame)
	local root = ctx.world.root
	local humanoid = ctx.world.character:FindFirstChildOfClass("Humanoid")
	local rootHeight = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2
	local feet = root.Position - UP * rootHeight
	local lookSource = root.CFrame.LookVector
	if Vector3.new(lookSource.X, 0, lookSource.Z).Magnitude < 1e-3 then
		lookSource = ctx.gameCamera.LookVector
	end
	local look = flat(lookSource)
	local meet = CFrame.lookAt(feet, feet + look)
	local benchFlat = (meet * CFrame.new(CFG.BenchSide, 0, -CFG.BenchAhead)).Position
	local benchPos = Vector3.new(benchFlat.X, groundY(benchFlat, feet.Y, exclude), benchFlat.Z)
	local bench = CFrame.lookAt(benchPos, benchPos + flat(feet - benchPos))
	return meet, bench
end

function HandsOnOpeningScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local root = ctx.world.root.Position
	local look = flat(ctx.world.root.CFrame.LookVector)
	-- Plan large : la place, le bas de la piste et de la remontée.
	return { root, root + look * 60, root + look * 160, ctx.toWorld(10, 40), ctx.toWorld(10, 160) }
end

-- ===== Marcel assis =====

-- Articulation de l'avatar : Motor6D, ou AnimationConstraint (mise à niveau des articulations d'avatar de Roblox,
-- celle du gabarit Named_R15_Marcel, constatée en Play le 18/12). Même formule pour les deux :
-- pièce1 = pièce0 · c0 · Transform · c1⁻¹ (c0, c1 = C0, C1 du Motor6D, ou CFrame de Attachment0, Attachment1).
type Joint = {
	instance: Motor6D | AnimationConstraint,
	part0: BasePart,
	part1: BasePart,
	c0: CFrame,
	c1: CFrame,
}

local function jointOf(item: Instance): Joint?
	if item:IsA("Motor6D") then
		local part0, part1 = item.Part0, item.Part1
		if part0 and part1 then
			return { instance = item, part0 = part0, part1 = part1, c0 = item.C0, c1 = item.C1 }
		end
	elseif item:IsA("AnimationConstraint") then
		local a0, a1 = item.Attachment0, item.Attachment1
		local part0 = if a0 then a0.Parent else nil
		local part1 = if a1 then a1.Parent else nil
		if a0 and a1 and part0 and part1 and part0:IsA("BasePart") and part1:IsA("BasePart") then
			return { instance = item, part0 = part0, part1 = part1, c0 = a0.CFrame, c1 = a1.CFrame }
		end
	end
	return nil
end

local function getTransform(joint: Joint): CFrame
	local item = joint.instance
	if item:IsA("Motor6D") then
		return item.Transform
	end
	return (item :: AnimationConstraint).Transform
end

local function setTransform(joint: Joint, value: CFrame)
	local item = joint.instance
	if item:IsA("Motor6D") then
		item.Transform = value
	else
		(item :: AnimationConstraint).Transform = value
	end
end

local function setJointEnabled(joint: Joint, enabled: boolean)
	local item = joint.instance
	if item:IsA("Motor6D") then
		item.Enabled = enabled
	else
		(item :: AnimationConstraint).Enabled = enabled
	end
end

type Seated = {
	pose: MarcelPose.Pose,
	joints: { [string]: Joint },
	sign: number, -- 1, ou -1 si le gabarit est retourné (visage vers +Z de la racine)
}

local function seated(pose: MarcelPose.Pose): Seated
	local joints: { [string]: Joint } = {}
	for _, item in pose.rig.avatar:GetDescendants() do
		local joint = jointOf(item)
		if joint and joints[item.Name] == nil then
			joints[item.Name] = joint
		end
	end
	return { pose = pose, joints = joints, sign = if pose.turn == CFrame.identity then 1 else -1 }
end

-- Marcel est assis par le clip « Sit » existant (Config/CharacterRigs.Clips.Sit, celui des visiteurs assis et de Lina :
-- R15Rig.Play) ; seuls la tête et le bras droit sont écrits à la main, APRÈS l'animation de l'image (PreSimulation,
-- conseil de la doc Roblox : un Transform écrit avant est écrasé par l'Animator).
-- Bras (2e passe du 17/12 : « il reste presque croisé ») : visé en monde vers `armTarget` (la main du joueur), quel que
-- soit le sens du gabarit : rotation de l'épaule qui amène le bras de repos sur la direction voulue, coude tendu ;
-- mélange depuis la pose du clip (0 = clip, 1 = bras tendu), donc aucun saut au début ni à la fin du geste.
type Drive = {
	pitch: number,
	yaw: number,
	arm: number,
	snow: number,
	beard: number,
	armTarget: Vector3?,
}

-- Bras droit tendu (3e passe du 18/12 : le Transform écrit en PreSimulation ne prenait pas, le clip « Sit » gardait les
-- bras croisés). Pendant le geste, les trois articulations du bras (épaule, coude, poignet) sont DÉSACTIVÉES et leurs
-- pièces ancrées, posées à chaque image en PreRender (après l'animation et la physique, juste avant l'image) : rien ne
-- peut plus les écraser. Pose visée : bras de repos tourné vers `target` (la main du joueur), coude et poignet droits ;
-- mélange depuis la pose du clip (alpha 0..1). Alpha revenu à 0 : articulations rendues, pièces libérées.
type ArmChain = { motors: { Joint }, parts: { BasePart }, overridden: boolean }

local function armChain(s: Seated): ArmChain?
	local shoulder, elbow, wrist = s.joints.RightShoulder, s.joints.RightElbow, s.joints.RightWrist
	if shoulder == nil or elbow == nil or wrist == nil then
		return nil
	end
	local upper, lower, hand = shoulder.part1, elbow.part1, wrist.part1
	return { motors = { shoulder, elbow, wrist }, parts = { upper, lower, hand }, overridden = false }
end

local function releaseArm(chain: ArmChain)
	if not chain.overridden then
		return
	end
	chain.overridden = false
	for _, motor in chain.motors do
		setJointEnabled(motor, true)
	end
	for _, item in chain.parts do
		item.Anchored = false
	end
end

local function poseArm(chain: ArmChain, target: Vector3?, alpha: number)
	if alpha <= 0.001 or target == nil then
		releaseArm(chain)
		return
	end
	local shoulder, elbow, wrist = chain.motors[1], chain.motors[2], chain.motors[3]
	local joint = shoulder.part0.CFrame * shoulder.c0
	-- Pose du clip (ce que l'Animator écrit) : départ du mélange.
	local clipUpper = joint * getTransform(shoulder) * shoulder.c1:Inverse()
	local clipLower = clipUpper * elbow.c0 * getTransform(elbow) * elbow.c1:Inverse()
	local clipHand = clipLower * wrist.c0 * getTransform(wrist) * wrist.c1:Inverse()
	-- Pose visée : le bras de repos (vers le bas de la pièce) tourné vers la cible.
	local rest = shoulder.c1:Inverse():VectorToWorldSpace(Vector3.new(0, -1, 0))
	local toward = joint:VectorToObjectSpace(target - joint.Position)
	if toward.Magnitude < 1e-3 or rest.Magnitude < 1e-3 then
		return
	end
	local want, restUnit = toward.Unit, rest.Unit
	local axis = restUnit:Cross(want)
	local angle = math.acos(math.clamp(restUnit:Dot(want), -1, 1))
	local aimed = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, angle) else CFrame.identity
	local upper = joint * aimed * shoulder.c1:Inverse()
	local lower = upper * elbow.c0 * elbow.c1:Inverse()
	local hand = lower * wrist.c0 * wrist.c1:Inverse()
	if not chain.overridden then
		chain.overridden = true
		for _, item in chain.parts do
			item.Anchored = true -- ancrées AVANT de couper les articulations : rien ne tombe
		end
		for _, motor in chain.motors do
			setJointEnabled(motor, false)
		end
	end
	chain.parts[1].CFrame = clipUpper:Lerp(upper, alpha)
	chain.parts[2].CFrame = clipLower:Lerp(lower, alpha)
	chain.parts[3].CFrame = clipHand:Lerp(hand, alpha)
end

local function applyOverride(s: Seated, drive: Drive)
	local neck = s.joints.Neck
	if neck then
		setTransform(neck, CFrame.Angles(s.sign * math.rad(drive.pitch), math.rad(drive.yaw), 0))
	end
end

local function armBlend(drive: Drive): number
	return math.clamp((drive.arm - CFG.ArmRest) / math.max(CFG.ArmOut - CFG.ArmRest, 1), 0, 1)
end

-- ===== Construction =====

type Tuft = { part: Part, side: number, down: number, tilt: number, shade: number, depth: number? }

type Dressing = {
	shoulderSnow: { Part },
	lapSnow: Part,
	beard: { Tuft }, -- touffes de la barbe (Config Beard.tufts)
	moustache: { Part }, -- deux moitiés
	eyes: { Part },
	brows: { Part },
	-- Profondeur réelle de la tête (studs depuis son centre vers l'avant) relevée par rayon aux hauteurs du visage :
	-- tête maillée « Tête d'homme » (nuit du 18/12). Absente : repli sur les parts de Config Face / Beard.
	depths: { [string]: number },
}

-- Relève la surface avant de la tête à la hauteur `y` (studs, repère de la tête) : rayon de l'avant vers le centre, sur
-- la tête seule (CanQuery ouvert le temps du rayon). nil si rien n'est touché.
local function measureDepth(head: BasePart, front: number, y: number, x: number?): number?
	local hs = head.Size
	local origin = head.CFrame * Vector3.new(x or 0, y, front * hs.Z * 1.5)
	local direction = head.CFrame:VectorToWorldSpace(Vector3.new(0, 0, -front * hs.Z * 1.5))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { head }
	local before = head.CanQuery
	head.CanQuery = true
	local hit = Workspace:Raycast(origin, direction, params)
	head.CanQuery = before
	if hit == nil then
		return nil
	end
	local depth = front * head.CFrame:PointToObjectSpace(hit.Position).Z
	return if depth > 0.05 then depth else nil
end

-- Barbe en touffes (ovales, aucun cube) posées sur la surface du visage, et neige des épaules et des genoux : suivent les pièces
-- de Marcel (posées par le moteur depuis ses articulations). Plus de neige sur la tête (Play du 17/12 : elle flottait).
local function placeDressing(s: Seated, d: Dressing, snow: number, beard: number)
	local avatar = s.pose.rig.avatar
	local head = s.pose.rig.head
	local front = if s.sign == 1 then -1 else 1 -- visage vers -Z de la tête (ou +Z si retourné)
	local thick = CFG.MarcelSnow * snow
	if head and head.Parent then
		local hs = head.Size
		local depths = d.depths
		local face = CFG.Face
		local function surfaceAt(key: string): number
			return front * (depths[key] or hs.Z * face.surface)
		end
		local from, mid, to = CFG.Beard.from, CFG.Beard.mid, CFG.Beard.to
		local hair = Color3.new(
			R.Lerp3(from.R, mid.R, to.R, beard),
			R.Lerp3(from.G, mid.G, to.G, beard),
			R.Lerp3(from.B, mid.B, to.B, beard)
		)
		for _, tuft in d.beard do
			local depth = tuft.depth or depths.chin or hs.Z * CFG.Beard.forward
			tuft.part.CFrame = head.CFrame
				* CFrame.new(tuft.side * hs.X, -hs.Y * tuft.down, front * (depth - tuft.part.Size.Z * 0.15))
				* CFrame.Angles(0, 0, math.rad(tuft.tilt))
			tuft.part.Color = Color3.new(hair.R * tuft.shade, hair.G * tuft.shade, hair.B * tuft.shade)
		end
		-- Visage grincheux (pièces simples, le sourire de base est caché) : yeux, sourcils froncés, moustache.
		for index, side in { -1, 1 } do
			d.moustache[index].Color = hair
			d.moustache[index].CFrame = head.CFrame
				* CFrame.new(side * hs.X * face.moustacheSide, -hs.Y * face.moustacheDown, surfaceAt("moustache"))
				* CFrame.Angles(0, 0, math.rad(-side * face.moustacheTilt))
			local x = side * hs.X * face.eyeSide
			d.eyes[index].CFrame = head.CFrame * CFrame.new(x, hs.Y * face.eyeUp, surfaceAt("eye"))
			d.brows[index].Color = hair
			-- Bout extérieur relevé, bout intérieur baissé : froncés.
			d.brows[index].CFrame = head.CFrame
				* CFrame.new(x, hs.Y * face.browUp, surfaceAt("brow"))
				* CFrame.Angles(0, 0, math.rad(side * face.browTilt))
		end
	end
	local torso = s.pose.rig.torso
	if torso and torso.Parent then
		-- 3e passe (18/12) : deux plaques fines sur le dessus des épaules seulement, en retrait vers le dos, à l'écart
		-- du cou : rien devant la bouche ni la barbe.
		local width = CFG.ShoulderSnowWidth
		local x = torso.Size.X / 2 - width / 2
		local back = -front * CFG.ShoulderSnowBack -- vers le dos
		for index, side in { -1, 1 } do
			local pad = d.shoulderSnow[index]
			pad.Size = Vector3.new(width, math.max(thick, 0.02), torso.Size.Z * 0.9)
			pad.CFrame = torso.CFrame * CFrame.new(side * x, torso.Size.Y / 2 + thick / 2 - 0.05, back)
			pad.Transparency = if thick > 0.02 then 0 else 1
		end
	end
	local left = avatar:FindFirstChild("LeftUpperLeg")
	local right = avatar:FindFirstChild("RightUpperLeg")
	if left and right and left:IsA("BasePart") and right:IsA("BasePart") then
		-- Sur les cuisses (à l'horizontale une fois assis) : au-dessus de la plus haute des deux.
		local lap = thick * 0.8
		local middle = (left.Position + right.Position) / 2
		local top = math.max(left.Size.X, left.Size.Y, left.Size.Z) * 0.25
		d.lapSnow.Size = Vector3.new(1.6, math.max(lap, 0.02), 1.1)
		d.lapSnow.CFrame = CFrame.new(middle) * s.pose.rig.root.CFrame.Rotation * CFrame.new(0, top + lap / 2, 0)
		d.lapSnow.Transparency = if lap > 0.02 then 0 else 1
	end
end

-- Marcel conduit image par image (scène, puis présent après la scène) : tête, bras, barbe et neige APRÈS l'animation
-- (PreSimulation). Après la scène (`lingering`), il suit le joueur des yeux de près, puis s'efface au loin.
type Driver = { drive: Drive, lingering: boolean, lingerFrom: number }

local function startDriver(folder: Folder, s: Seated, d: Dressing, reduced: boolean, character: Model?): Driver
	local driver: Driver = {
		drive = { pitch = CFG.HeadDown, yaw = 0, arm = CFG.ArmRest, snow = 0, beard = 0 },
		lingering = false,
		lingerFrom = 0,
	}
	local fadeFrom: number? = nil
	local parts: { BasePart }? = nil
	local chain = armChain(s)
	if chain == nil then
		warn("[HandsOn] ouverture : bras droit de Marcel introuvable (épaule, coude, poignet)")
	end
	local armLogged = false
	armConnection = RunService.PreRender:Connect(function()
		local arm = chain
		if arm == nil or folder.Parent == nil then
			return
		end
		local alpha = armBlend(driver.drive)
		poseArm(arm, driver.drive.armTarget, alpha)
		if alpha >= 1 and not armLogged then
			armLogged = true
			local torso = s.pose.rig.torso
			local hand = arm.parts[3]
			if torso then
				local ahead = (s.pose.rig.root.CFrame * s.pose.turn):VectorToObjectSpace(hand.Position - torso.Position)
				print(string.format("[HandsOn] ouverture : bras tendu, main à %.2f stud devant le torse", -ahead.Z))
			end
		end
	end)
	lingerConnection = RunService.PreSimulation:Connect(function(dt: number)
		if folder.Parent == nil then
			HandsOnOpeningScene.ClearLinger()
			return
		end
		local drive = driver.drive
		if driver.lingering then
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local head = s.pose.rig.head
			local distance = math.huge
			local wantedYaw = 0
			if root and root:IsA("BasePart") and head then
				distance = (root.Position - head.Position).Magnitude
				if not reduced and distance < HEAD_FOLLOW_STUDS then
					-- Repère « visage devant » (comme MarcelPose.Pose : racine · correction d'orientation).
					local localTarget = (s.pose.rig.root.CFrame * s.pose.turn):PointToObjectSpace(root.Position)
					local raw = math.deg(math.atan2(-localTarget.X, -localTarget.Z))
					wantedYaw = math.clamp(raw, -HEAD_FOLLOW_MAX, HEAD_FOLLOW_MAX)
				end
			end
			drive.yaw += (wantedYaw - drive.yaw) * math.clamp(dt * 4, 0, 1)
			drive.pitch, drive.arm, drive.snow, drive.beard = CFG.HeadUp, CFG.ArmRest, CFG.MarcelSnowLeft, 1
			local now = os.clock()
			if fadeFrom == nil and (distance > CFG.LingerStuds or now - driver.lingerFrom > CFG.LingerSeconds) then
				fadeFrom = now
				parts = partsOf(folder)
			end
			local from = fadeFrom
			local list = parts
			if from and list then
				local u = math.clamp((now - from) / math.max(CFG.LingerFade, 0.05), 0, 1)
				for _, item in list do
					if item.Parent then
						item.LocalTransparencyModifier = u
					end
				end
				if u >= 1 then
					HandsOnOpeningScene.ClearLinger()
					return
				end
			end
		end
		applyOverride(s, drive)
		placeDressing(s, d, drive.snow, drive.beard)
	end)
	return driver
end

function HandsOnOpeningScene.Build(ctx: SceneContext): Scene
	HandsOnOpeningScene.ClearLinger() -- rejouée (MET_Debug) : l'ancien banc part
	keyLanded = false
	local world = ctx.world
	local reduced = ctx.reduced
	local character = world.character
	local realCharacter = partsOf(character)

	-- Marcel : gabarit R15 nommé (le serveur le prépare au démarrage ; attendu au plus MarcelWait s).
	local found = MarcelPose.New()
	local deadline = os.clock() + CFG.MarcelWait
	while found == nil and os.clock() < deadline do
		task.wait(0.25)
		found = MarcelPose.New()
	end
	if found == nil then
		error("gabarit R15 de Marcel absent (Named_Marcel)", 0)
	end
	local pose = found :: MarcelPose.Pose -- non nil (erreur ci-dessus)
	local marcel = seated(pose)
	R15Rig.RemoveSkis(pose.rig)

	local folder = Instance.new("Folder")
	folder.Name = LINGER_NAME
	local exclude: { Instance } = { character, folder, Props.Folder() }
	local camera = Workspace.CurrentCamera
	if camera then
		table.insert(exclude, camera)
	end
	local meet, bench = frames(ctx, exclude)
	local right = bench.RightVector

	-- Banc (pièces locales) : assise, dossier, deux pieds ; neige sur l'assise (de part et d'autre de Marcel) et sur
	-- le haut du dossier.
	local w, d = CFG.BenchWidth, CFG.BenchDepth
	local seat = part(
		folder,
		"Seat",
		Vector3.new(w, 0.25, d),
		bench * CFrame.new(0, CFG.SeatTop - 0.125, 0.1),
		CFG.BenchColor,
		Enum.Material.Wood
	)
	local backHeight = CFG.BackHeight - CFG.SeatTop - 0.2
	local back = part(
		folder,
		"Back",
		Vector3.new(w, backHeight, 0.2),
		bench * CFrame.new(0, CFG.SeatTop + 0.2 + backHeight / 2, d / 2 + 0.05) * CFrame.Angles(math.rad(8), 0, 0), -- penché en arrière
		CFG.BenchColor,
		Enum.Material.Wood
	)
	for _, side in { -1, 1 } do
		part(
			folder,
			"Leg",
			Vector3.new(0.25, CFG.SeatTop - 0.25, d * 0.9),
			bench * CFrame.new(side * (w / 2 - 0.35), (CFG.SeatTop - 0.25) / 2, 0.1),
			Color3.fromHex("3A3A40"),
			Enum.Material.Metal
		)
	end
	if CFG.BenchCollides then
		seat.CanCollide = true
		back.CanCollide = true
	end
	local sideWidth = w / 2 - 0.95
	local seatSnow: { Part } = {}
	for _, side in { -1, 1 } do
		local snowPart =
			part(folder, "Snow", Vector3.new(sideWidth, 0.05, d), CFrame.identity, CFG.SnowColor, Enum.Material.Snow)
		snowPart:SetAttribute("Side", side)
		table.insert(seatSnow, snowPart)
	end
	local backSnow = part(folder, "Snow", Vector3.new(w, 0.05, 0.4), CFrame.identity, CFG.SnowColor, Enum.Material.Snow)
	local function placeBenchSnow(amount: number)
		local h = math.max(CFG.BenchSnow * amount, 0.02)
		for _, snowPart in seatSnow do
			local side = snowPart:GetAttribute("Side") :: number
			snowPart.Size = Vector3.new(sideWidth, h, d)
			snowPart.CFrame = bench * CFrame.new(side * (0.95 + sideWidth / 2), CFG.SeatTop + h / 2, 0.1)
			snowPart.Transparency = if amount > 0.02 then 0 else 1
		end
		backSnow.Size = Vector3.new(w, h * 0.7, 0.4)
		backSnow.CFrame = back.CFrame * CFrame.new(0, back.Size.Y / 2 + h * 0.35, 0)
		backSnow.Transparency = if amount > 0.02 then 0 else 1
	end

	-- Marcel assis (clip « Sit » des visiteurs), dans sa tenue de Config/CharacterRigs (cheveux Pal Hair gardés) ;
	-- barbe en touffes ovales (menton, mâchoire, joues) et moustache en deux moitiés.
	pose.rig.holder.Parent = folder
	R15Rig.PlaceSeated(pose.rig, bench * CFrame.new(0, CFG.SeatTop, CFG.SeatBack) * pose.turn)
	local function oval(name: string, size: Vector3): Part
		local p = part(folder, name, size, CFrame.identity, CFG.Beard.from, Enum.Material.SmoothPlastic)
		p.CastShadow = false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local beardTufts: { Tuft } = {}
	for _, spec in CFG.Beard.tufts do
		for _, way in if spec.side > 0 then { -1, 1 } else { 1 } do
			table.insert(beardTufts, {
				part = oval("Beard", spec.size),
				side = spec.side * way,
				down = spec.down,
				tilt = spec.tilt * way,
				shade = spec.shade,
			})
		end
	end
	local dressing: Dressing = {
		shoulderSnow = {
			part(folder, "Snow", Vector3.new(0.5, 0.05, 1), CFrame.identity, CFG.SnowColor, Enum.Material.Snow),
			part(folder, "Snow", Vector3.new(0.5, 0.05, 1), CFrame.identity, CFG.SnowColor, Enum.Material.Snow),
		},
		lapSnow = part(folder, "Snow", Vector3.new(2, 0.05, 1), CFrame.identity, CFG.SnowColor, Enum.Material.Snow),
		beard = beardTufts,
		moustache = { oval("Moustache", CFG.Face.moustache), oval("Moustache", CFG.Face.moustache) },
		eyes = {},
		brows = {},
		depths = {},
	}
	for _ = 1, 2 do
		local eye = part(folder, "Eye", Vector3.one * CFG.Face.eye, CFrame.identity, CFG.Face.eyeColor)
		eye.Shape = Enum.PartType.Ball
		eye.CastShadow = false
		table.insert(dressing.eyes, eye)
		local brow = part(folder, "Brow", CFG.Face.brow, CFrame.identity, CFG.Beard.from)
		brow.CastShadow = false
		table.insert(dressing.brows, brow)
	end
	-- Le sourire de base du gabarit est caché (aucun visage grincheux n'existe dans le projet).
	local head = pose.rig.head
	if head then
		for _, child in head:GetChildren() do
			if child:IsA("Decal") then
				child.Transparency = 1
			end
		end
	end
	placeBenchSnow(0)
	folder.Parent = Workspace
	-- Tête maillée : surface réelle du visage relevée une fois (yeux, sourcils, moustache, menton) ; cheveux gris-blanc
	-- dans la scène seulement (Pal Hair est châtain).
	if head then
		local hs = head.Size
		local face = CFG.Face
		local front = if marcel.sign == 1 then -1 else 1
		local heights = {
			eye = hs.Y * face.eyeUp,
			brow = hs.Y * face.browUp,
			moustache = -hs.Y * face.moustacheDown,
			chin = -hs.Y * CFG.Beard.down,
		}
		local measured: { string } = {}
		for key, y in heights do
			local depth = measureDepth(head, front, y)
			if depth then
				dressing.depths[key] = depth
				table.insert(measured, string.format("%s %.2f", key, depth))
			end
		end
		for _, tuft in dressing.beard do
			-- Sous le menton, le rayon passe à côté de la tête : la touffe prend la profondeur du menton (placeDressing).
			tuft.depth = measureDepth(head, front, -hs.Y * tuft.down, tuft.side * hs.X)
		end
		table.sort(measured)
		print(
			string.format(
				"[HandsOn] ouverture : tête de Marcel %.2f × %.2f × %.2f, visage relevé (%s)",
				hs.X,
				hs.Y,
				hs.Z,
				if #measured > 0 then table.concat(measured, ", ") else "rien, repli Config"
			)
		)
	end
	for _, item in pose.rig.avatar:GetDescendants() do
		if item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			if handle and handle:IsA("MeshPart") then
				handle.TextureID = ""
				handle.Color = CFG.HairColor
			elseif handle and handle:IsA("BasePart") then
				handle.Color = CFG.HairColor
				local mesh = handle:FindFirstChildOfClass("SpecialMesh")
				if mesh then
					mesh.TextureId = ""
					mesh.VertexColor = Vector3.one
				end
			end
		end
	end
	lingerFolder = folder
	R15Rig.Play(pose.rig, "Sit", 1) -- après la mise dans le monde (l'Animator charge la piste)
	local driver = startDriver(folder, marcel, dressing, reduced, character)
	print(
		string.format(
			"[HandsOn] ouverture : banc à %.1f studs du joueur, Marcel %s",
			(bench.Position - meet.Position).Magnitude,
			if marcel.sign == 1 then "face -Z (normal)" else "gabarit retourné (turn)"
		)
	)

	-- Neige qui tombe sur la scène (émetteur au-dessus du banc) et lumière froide d'appoint la nuit.
	local sky = part(
		Props.Folder(),
		"Prop_HandsOnSnowfall",
		Vector3.new(40, 1, 40),
		bench * CFrame.new(0, 22, 4),
		CFG.SnowColor
	)
	sky.Transparency = 1
	local snowfall = Instance.new("ParticleEmitter")
	snowfall.Texture = SNOW_TEXTURE
	snowfall.Color = ColorSequence.new(CFG.SnowColor)
	snowfall.LightEmission = 0.15
	snowfall.LightInfluence = 0 -- 3e passe : la nuit, des flocons éclairés virent au gris sombre et noircissaient l'image
	snowfall.Size = NumberSequence.new(0.16)
	snowfall.Lifetime = NumberRange.new(3, 4.5)
	snowfall.Speed = NumberRange.new(4, 7)
	snowfall.EmissionDirection = Enum.NormalId.Bottom
	snowfall.SpreadAngle = Vector2.new(15, 15)
	snowfall.Rate = 0
	snowfall.Parent = sky
	-- 2e passe (17/12) : « plan 3 trop noir » : lune froide plus proche et plus forte sur Marcel.
	local fill =
		part(Props.Folder(), "Prop_HandsOnFill", Vector3.one, bench * CFrame.new(0.8, 5.5, -4.5), CFG.SnowColor)
	fill.Transparency = 1
	local fillLight = Instance.new("PointLight")
	fillLight.Color = Color3.fromRGB(175, 200, 255)
	fillLight.Range = 18
	fillLight.Brightness = 0
	fillLight.Shadows = false
	fillLight.Parent = fill
	local puffHolder, puff = Props.Powder(bench * CFrame.new(0, 4.2, 0), CFG.SnowColor)

	-- Skieurs de la station vivante, derrière Marcel (vrais R15 des visiteurs ; aucun si les gabarits manquent).
	type Skier = { rig: R15Rig.Rig, lane: number, offset: number, shown: boolean }
	local skiers: { Skier } = {}
	local skierFolder = Instance.new("Folder")
	skierFolder.Name = "HandsOnSkiers"
	skierFolder.Parent = Props.Folder()
	local templates = if R15Rig.Ready() then R15Rig.Count() else 0
	if templates > 0 then
		for index = 1, CFG.Skiers.count do
			local rig = R15Rig.New((index - 1) % templates + 1)
			if rig then
				local lane = CFG.Skiers.nearZ
					+ (CFG.Skiers.farZ - CFG.Skiers.nearZ) * ((index - 1) / math.max(CFG.Skiers.count - 1, 1))
				table.insert(skiers, { rig = rig, lane = lane, offset = (index - 1) * 23.7, shown = false })
			end
		end
	end

	-- Plan large : la station finie. Les skieurs R15 lui sont prêtés jusqu'au plan sur Marcel.
	local rigs: { R15Rig.Rig } = {}
	for _, skier in skiers do
		table.insert(rigs, skier.rig)
	end
	local stationCF = stationFrame(ctx)
	local station: HandsOnOpeningStation.Decor? = nil
	local stationBuilt, stationMade = pcall(HandsOnOpeningStation.Build, ctx, rigs)
	if stationBuilt then
		station = stationMade
	else
		warn(`[HandsOn] ouverture : décor du plan large impossible, le plan continue sans lui : {stationMade}`)
		local leftover = Props.Folder():FindFirstChild("HandsOnStation")
		for _, rig in rigs do
			rig.holder.Parent = nil
		end
		if leftover then
			leftover:Destroy()
		end
	end
	local function endStation()
		local decor = station
		if decor then
			station = nil
			HandsOnOpeningStation.Destroy(decor)
		end
	end

	-- Phrases : trois lignes en bas de l'écran et la bulle de Marcel.
	local phrasesOn, phraseScale = phraseSettings()
	local phrases = if phrasesOn then OpeningPhrases.New(CinematicShots.Language, phraseScale, head) else nil

	-- Copie de l'avatar (hors du monde jusqu'au plan 4) et sa clé.
	local meetFolder = Instance.new("Folder")
	meetFolder.Name = "HandsOnMeet"
	local walker, rootHeight = Props.AvatarCopy(character)
	if walker then
		walker.Parent = meetFolder
	end
	local animationIds = Props.AnimationIds(character)
	local tracks: { [string]: AnimationTrack } = {}
	local walking = false
	local function placeWalker(feetCF: CFrame)
		local copy = walker
		if copy == nil then
			return
		end
		local copyRoot = copy.PrimaryPart
		local target = feetCF * CFrame.new(0, rootHeight, 0)
		if copyRoot then
			copy:PivotTo(copy:GetPivot() * copyRoot.CFrame:Inverse() * target)
		else
			copy:PivotTo(target)
		end
	end
	local function play(name: string, fade: number, speed: number)
		local track = tracks[name]
		if track and not track.IsPlaying then
			track:Play(fade, 1, speed)
		end
	end
	local function stop(name: string, fade: number)
		local track = tracks[name]
		if track and track.IsPlaying then
			track:Stop(fade)
		end
	end
	local walkFrom = meet * CFrame.new(0, 0, CFG.WalkDistance)
	placeWalker(walkFrom)
	MarcelWrench.Preload()
	local key = MarcelWrench.New(Props.Folder(), CFG.KeyScale)
	key.model.Parent = nil

	-- Lumière et sons.
	local savedClock = Lighting.ClockTime
	-- 4e passe (18/12) : la fin du plan 3 virait au noir (l'éclairage du ciel se recalcule progressivement après le
	-- passage à la nuit). Ambiances et exposition relevées localement pendant la nuit, rendues à la fin (le
	-- LightingController, en pause pendant la scène, reprend ensuite en fondu).
	local savedAmbient = Lighting.Ambient
	local savedOutdoor = Lighting.OutdoorAmbient
	local savedExposure = Lighting.ExposureCompensation
	local night = Instance.new("ColorCorrectionEffect")
	night.Name = NIGHT_NAME
	night.Enabled = false
	night.Parent = Workspace.CurrentCamera
	-- Musique et sons : emplacements de la Config, id vide = rien n'est créé.
	local music: Sound? = if CFG.Music.id ~= "" then newSound(MUSIC_NAME, CFG.Music.id, false) else nil
	local musicVolume = CFG.Music.volume * audioFactor("music")
	-- Petits bruits sous le piano : une seule piste, calée sur l'image comme la musique (réglage « Ambiance »).
	local bed: Sound? = if CFG.Bed.id ~= "" then newSound(SOUND_PREFIX .. "Bed", CFG.Bed.id, false) else nil
	type Voice = { name: string, slot: HandsOnOpening.SoundSlot, sound: Sound, volume: number, nextTime: number }
	local voices: { Voice } = {}
	for name, slot in CFG.Sounds do
		if slot.id ~= "" then
			local sound = newSound(SOUND_PREFIX .. name, slot.id, slot.envelope ~= nil)
			local volume = slot.volume * audioFactor(slot.bus)
			table.insert(voices, { name = name, slot = slot, sound = sound, volume = volume, nextTime = 1 })
		end
	end
	plays += 1
	local playId = plays
	MusicController.Hold(MUSIC_HOLD) -- la musique du jeu se tait pendant toute la scène (locale)
	print(
		`[HandsOn] ouverture : musique du jeu en pause ; musique de scène {if music then "prête" else "aucune"}, {#voices} son(s)`
	)
	local fired: { [string]: boolean } = {}
	local function once(name: string): boolean
		if fired[name] then
			return false
		end
		fired[name] = true
		return true
	end

	-- Musique : une seule piste, calée sur l'image (position = temps de la scène, même si elle se charge en retard).
	-- Sons tenus : volume suivi image par image ; sons ponctuels : à leur instant, jamais rattrapés en retard.
	local function updateSound(t: number)
		local track = music
		if track and track.IsLoaded and once("Music") then
			track.TimePosition = math.max(t, 0)
			track.Volume = musicVolume
			track:Play()
			print(string.format("[HandsOn] ouverture : musique de scène lancée à %.2f s", t))
		end
		if bed and bed.IsLoaded and once("Bed") then
			bed.TimePosition = math.max(t, 0)
			bed.Volume = CFG.Bed.volume * audioFactor("ambience")
			bed:Play()
		end
		for _, voice in voices do
			local envelope, times = voice.slot.envelope, voice.slot.times
			if envelope then
				local level = R.Envelope(envelope, t)
				if voice.sound.IsLoaded and level > 0 and not voice.sound.IsPlaying then
					voice.sound:Play()
				elseif level <= 0 and voice.sound.IsPlaying then
					voice.sound:Stop()
				end
				voice.sound.Volume = voice.volume * level
			elseif times then
				local at = times[voice.nextTime]
				if at and t >= at then
					voice.nextTime += 1
					if voice.sound.IsLoaded and t - at < 0.25 then
						voice.sound.Volume = voice.volume
						voice.sound.PlaybackSpeed = if voice.nextTime % 2 == 0 then 1 else 0.95 -- pas jamais identiques
						voice.sound.TimePosition = 0
						voice.sound:Play()
					end
				end
			end
		end
	end

	-- Journal : nom du plan en cours (captures du Play) et dernier instant joué.
	local shotSeen: { [string]: boolean } = {}
	local lastT = 0
	local wasSkipped = false
	local function shotAt(t: number): string
		local name = ctx.sequence.shots[1].name
		for _, shot in ctx.sequence.shots do
			if t >= shot.start then
				name = shot.name
			end
		end
		return name
	end

	-- Horloge propre des skieurs du plan large : ils glissent encore quand le plan est figé pour le réglage.
	local stationFrom = os.clock()
	local started = false
	local function update(t: number)
		if not started then
			started = true
			stationFrom = os.clock()
		end
		setLocalHidden(realCharacter, true)
		local inStation = R.InStation(t)
		local decor = station
		if decor then
			if inStation then
				HandsOnOpeningStation.Update(decor, os.clock() - stationFrom)
			else
				endStation()
			end
		end
		local screen = phrases
		if screen then
			local key: string?, alpha, bubble = nil, 0, false
			for _, phrase in CFG.Phrases do
				local shown = R.PhraseAlpha(phrase, t)
				if shown > 0 then
					key, alpha, bubble = phrase.key, shown, phrase.bubble
				end
			end
			OpeningPhrases.Render(screen, key, alpha, if bubble then CFG.BubbleOffset else nil)
		end
		-- Lumière : horloge accélérée, nuit qui tombe, presque noir, présent.
		local clock = R.Clock(t, savedClock, reduced)
		Lighting.ClockTime = clock
		local dark = R.Dark(t)
		local grade = CFG.DarkGrade
		night.Enabled = dark > 0
		night.Brightness = grade.brightness * dark
		night.Contrast = grade.contrast * dark
		night.Saturation = grade.saturation * dark
		night.TintColor = Color3.new(1, 1, 1):Lerp(grade.tint, dark)
		local nightTime = R.Nightness(clock) -- fondu : jamais de saut de lumière
		local lift = math.max(dark, 0.6 * nightTime)
		local nightLight = CFG.NightLight
		Lighting.Ambient = savedAmbient:Lerp(nightLight.ambient, lift)
		Lighting.OutdoorAmbient = savedOutdoor:Lerp(nightLight.outdoor, lift)
		Lighting.ExposureCompensation = savedExposure + nightLight.exposure * lift
		-- La lumière froide sur Marcel s'en va avec la nuit, avant la fin de la scène même si le joueur est arrivé de nuit.
		local moon = if t < B.PresentAt then math.max(0.45 * nightTime, dark) else dark
		fillLight.Brightness = CFG.MoonLight * moon
		-- Neige.
		local rate, gusty = R.Snowfall(t)
		snowfall.Rate = if reduced then rate * 0.5 else rate
		snowfall.Acceleration = if gusty then right * 22 + Vector3.new(0, -4, 0) else Vector3.new(0, -2, 0)
		snowfall.SpreadAngle = if gusty then Vector2.new(35, 35) else Vector2.new(15, 15)
		placeBenchSnow(R.BenchSnow(t))
		-- Marcel : il dort (tête baissée), relève la tête, la détourne, tend la clé (écrit après l'animation : startDriver).
		local drive = driver.drive
		drive.pitch, drive.yaw = R.Head(t)
		drive.arm = R.Arm(t)
		drive.snow = R.MarcelSnow(t)
		drive.beard = R.Beard(t)
		if not shotSeen[shotAt(t)] then
			shotSeen[shotAt(t)] = true
			print(string.format("[HandsOn] ouverture : plan « %s » à %.2f s", shotAt(t), t))
		end
		lastT = t
		if t >= B.HeadUpFrom and once("Shake") then
			puff:Emit(if reduced then 10 else 28)
		end
		-- Skieurs : ils traversent derrière Marcel (plus vite quand le temps défile), puis disparaissent un à un.
		local visible = if inStation then 0 else R.Crowd(t)
		local lapsed = t - B.StationTo + 3 * math.max(0, math.min(t, B.LapseTo) - B.LapseFrom)
		local span = 2 * CFG.Skiers.halfWidth
		for index, skier in skiers do
			local show = index <= visible
			if show and not skier.shown then
				skier.shown = true
				skier.rig.holder.Parent = skierFolder
				R15Rig.Play(skier.rig, "Ski", 1)
			elseif not show and skier.shown then
				skier.shown = false
				skier.rig.holder.Parent = nil
			end
			if show then
				local x = ((skier.offset + lapsed * CFG.Skiers.speed) % span) - CFG.Skiers.halfWidth
				local flatPoint = (bench * CFrame.new(x, 0, skier.lane)).Position
				local y = world.groundAt(flatPoint.X, flatPoint.Z)
				local p = Vector3.new(flatPoint.X, if typeof(y) == "number" then y else flatPoint.Y, flatPoint.Z)
				R15Rig.Place(skier.rig, CFrame.lookAt(p, p + flat(-right)), true)
			end
		end
		-- La copie de l'avatar arrive dans la neige (le vrai personnage reste masqué).
		if t >= B.WalkFrom then
			if meetFolder.Parent == nil then
				meetFolder.Parent = Props.Folder()
				local copy = walker
				if copy then
					tracks = Props.Animate(copy, animationIds)
				end
			end
			local walk = R.Walk(t)
			placeWalker(walkFrom:Lerp(meet, walk))
			if walk < 1 then
				if not walking then
					walking = true
					play("walk", 0.1, 0.8)
				end
			elseif walking then
				walking = false
				stop("walk", 0.25)
				play("idle", 0.25, 1)
			end
		end
		-- La clé de serrage : sortie au geste (bras tendu vers la main du joueur), brille, saute en cloche dans sa main droite.
		local state, u = R.Key(t)
		local glow = R.Glow(t)
		local marcelHand = pose.rig.avatar:FindFirstChild("RightHand")
		local copyHand = if walker then walker:FindFirstChild("RightHand") else nil
		local toCF = if copyHand and copyHand:IsA("BasePart") then MarcelWrench.Grip(copyHand) else meet
		-- 4e passe : visée à hauteur de taille du joueur (point Meet), plus bas que le visage, jamais vers la caméra.
		drive.armTarget = (meet * CFrame.new(0, CFG.ArmAimHeight, 0)).Position
		if state == "Hidden" then
			key.model.Parent = nil
		else
			key.model.Parent = Props.Folder()
			MarcelWrench.SetGlow(key, glow)
			-- Clé couchée dans le prolongement du bras (poignée dans la main, mâchoire vers le joueur) : jamais devant
			-- le visage.
			local fromCF = if marcelHand and marcelHand:IsA("BasePart")
				then MarcelWrench.GripAlong(marcelHand)
				else bench
			if state == "Held" then
				MarcelWrench.Place(key, fromCF)
			elseif state == "Flying" then
				local position = R.KeyArc(fromCF.Position, toCF.Position, u, CFG.KeyHop)
				local spin = if reduced then CFrame.identity else CFrame.Angles(0, u * 2 * math.pi, 0)
				MarcelWrench.Place(key, CFrame.new(position) * fromCF.Rotation:Lerp(toCF.Rotation, u) * spin)
			else
				MarcelWrench.Place(key, toCF)
				if not keyLanded then
					keyLanded = true
					MarcelWrench.Burst(key, if reduced then 6 else 16)
				end
			end
		end
		updateSound(t)
	end

	local cleaned = false
	local function cleanup()
		if cleaned then
			return
		end
		cleaned = true
		Lighting.ClockTime = savedClock
		Lighting.Ambient = savedAmbient
		Lighting.OutdoorAmbient = savedOutdoor
		Lighting.ExposureCompensation = savedExposure
		night:Destroy()
		setLocalHidden(realCharacter, false)
		for _, track in tracks do
			pcall(function()
				track:Stop(0)
			end)
		end
		endStation()
		if phrases then
			OpeningPhrases.Destroy(phrases)
		end
		meetFolder:Destroy()
		key.model:Destroy()
		skierFolder:Destroy()
		for _, holder in { sky, fill, puffHolder } do
			if holder.Parent then
				holder:Destroy()
			end
		end
		-- Sortie du son : la musique de scène finit son fondu, PUIS la musique du jeu revient (jamais deux ensemble).
		local musicLeft = 0
		local track = music
		if track then
			musicLeft = if wasSkipped then CFG.Music.skipFade else CFG.Music.fadeOut
			TweenService:Create(track, TweenInfo.new(musicLeft, Enum.EasingStyle.Sine), { Volume = 0 }):Play()
			task.delay(musicLeft + 0.05, function()
				track:Destroy()
			end)
		end
		for _, voice in voices do
			fadeAndDestroy(voice.sound)
		end
		fadeAndDestroy(bed)
		-- Créateur (18/12) : quand le joueur reprend la main, le même thème continue et baisse peu à peu jusqu'au fond.
		if MusicController.PlayTheme(CFG.Theme) then
			MusicController.Release(MUSIC_HOLD, CFG.Theme.fadeIn)
			musicLeft = 0
		end
		task.delay(musicLeft, function()
			if plays == playId and CFG.Theme.id == "" then
				print(
					string.format("[HandsOn] ouverture : musique du jeu reprend (fondu de %.1f s)", CFG.GameMusicFade)
				)
				MusicController.Release(MUSIC_HOLD, CFG.GameMusicFade)
			end
		end)
		-- Le banc et Marcel restent (présent : tête levée, peu de neige sur lui, barbe blanche, banc enneigé).
		if folder.Parent then
			placeBenchSnow(1)
			driver.lingerFrom = os.clock()
			driver.lingering = true
		end
	end

	-- Studio : plan large figé et cadre réglé en direct (attributs du Player posés par MET_Debug « HandsOnStation »).
	local tuned = Players.LocalPlayer
	local function viewInUse(): HandsOnOpening.StationView
		local view: { [string]: number } = {}
		for _, name in R.ViewKeys do
			view[name] = R.ViewValue(name, tuned:GetAttribute(R.ViewAttribute(name))) or 0
		end
		return view :: any
	end
	local tuning = RunService:IsStudio()

	return {
		subjects = { Bench = bench, Meet = meet, Station = stationCF },
		retime = if tuning
			then function(t: number): number
				if t < B.StationTo and tuned:GetAttribute(R.HoldAttribute) == true then
					return viewInUse().HoldAt
				end
				return t
			end
			else nil,
		adjust = if tuning
			then function(t: number, frame: any)
				if R.InStation(t) then
					local position, look, fov = R.ViewAt(viewInUse(), if reduced then B.StationTo / 2 else t)
					frame.position = stationCF:PointToWorldSpace(position)
					frame.look = stationCF:PointToWorldSpace(look)
					frame.fov = fov
				end
			end
			else nil,
		update = update,
		finish = function(skipped: boolean)
			wasSkipped = skipped
			print(
				string.format(
					"[HandsOn] ouverture : fin à %.2f s (%s)",
					lastT,
					if skipped then "passée" else "jouée"
				)
			)
		end,
		cleanup = cleanup,
	}
end

return HandsOnOpeningScene
