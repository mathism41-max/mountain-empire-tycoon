--!strict
-- HandsOnGestureController : gestes VISIBLES de « servir un client » (nouvelle boucle du début, passe de finition du 2026-12-17 ; Features.HandsOnStart éteint par défaut) : coup de tampon du joueur (forfait dans la main droite, tampon dans la gauche, écrasement et trace d'encre), skis tenus, remise des skis ; clients qui montrent le râtelier, lèvent le pouce, tapent du pied. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : le serveur dit ce qui se passe (attributs Player HandsOnPaidSeq / HandsOnPaidKind /
--   HandsOnCarry ; attributs HandsOnPhase / HandsOnCarry de chaque client taggé HandsOnCustomer, Services/HandsOnService).
-- - Animation ou code : chaque geste a un identifiant dans Config/HandsOnStart.Animations. Identifiant > 0 : la piste
--   publiée est jouée. 0 (pas encore publiée) : le geste est joué PAR LE CODE (Utilities/HandsOnPoses), écrit dans
--   `Transform` des joints en PreSimulation (après l'Animator), comme AutoServeController ; jamais « rien du tout ».
--   Bras : la pose REMPLACE celle de l'animation (les skis ne se balancent pas avec la marche) ; buste, racine et
--   cheville : la pose s'AJOUTE. Rendu quand le geste finit (SkiFeelRules.BaseTransform : aucune accumulation).
-- - Coup de tampon (17/12, d'après la référence du créateur) : ce sont les OBJETS du comptoir qui bougent, aucune
--   main à l'écran. Le forfait de l'Art (Config Models.Pass, taille StampProps.PassScale) glisse du côté client vers
--   le milieu du plateau (ancre HandsOnTray du serveur) ; le tampon posé sur son encreur (modèle du serveur, tag
--   HandsOnStampTool) se lève, s'abat (écrasement, petit choc, quelques étoiles), laisse une trace d'encre rouge ;
--   le forfait repart vers le client, qui lève le pouce à la frappe. Plusieurs clients (18/12 : 1 appui = 1 forfait) :
--   chaque appui pose UN forfait de plus sur la pile en éventail et le frappe ; la pile reste sur le comptoir jusqu'au
--   dernier coup du lot, puis repart d'un coup, et les clients lèvent le pouce ensemble. Courbes : HandsOnPoses.
--   StampLot ; instants : HandsOnCameraController.CurrentPlan, relu à chaque image (un clic rapide ajoute sa frappe
--   sans couper celle d'avant ; la scène part quand le joueur est en place et que la vue du comptoir est posée). Le geste des bras par le code
--   (HandsOnPoses.Stamp) est joué en même temps : on le voit en vue normale ; dans la vue du comptoir le
--   personnage est caché pour le joueur. Animations.PlayerHandover vaut 0.
--   Tout cela est LOCAL (le temps du geste) : les autres joueurs voient le tampon posé, les skis (serveur) et les
--   animations publiées. Personnage R6 : aucun geste par code.
-- - « Réduire les mouvements » (Feedback.VisualOptions) : gestes deux fois plus petits, aucun saut, encre sans rebond.
-- - Budget : une boucle PreSimulation, seulement pendant qu'un geste est en cours ; clients à plus de FarStuds de la
--   caméra : aucun geste ; au plus QueueMax clients par joueur.
--
-- API publique : aucune.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local HandsOnPoses = require(Utilities:WaitForChild("HandsOnPoses"))
local HandsOnRules = require(Utilities:WaitForChild("HandsOnRules"))
local HandsOnStart = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnStart"))
local SkiFeelRules = require(Utilities:WaitForChild("SkiFeelRules"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local HandsOnCameraController = require(script.Parent.HandsOnCameraController)
local HandsOnCameraRules = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Utilities")
		:WaitForChild("HandsOnCameraRules")
)

local HandsOnGestureController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_CARRY = "HandsOnCarry"
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local ATTR_PAID_KIND = "HandsOnPaidKind"
local ATTR_LOT_LEFT = "HandsOnLotLeft" -- coups qui restent dans le lot de tampons
local ATTR_CAMERA = "HandsOnCamera"
local ATTR_HOLD = "HandsOnViewHold" -- essai MET_Debug « HandsOnView »
local CUSTOMER_TAG = "HandsOnCustomer"
local RACK_TAG = "HandsOnRack"
local TRAY_TAG = "HandsOnTray" -- plateau du comptoir (LookVector = de l'employé vers le client)
local PHASE_ATTR = "HandsOnPhase"

-- Le geste des bras frappe au même instant que le tampon de la scène.
local STAMP_POSE_RATE = HandsOnPoses.StampImpact / HandsOnPoses.StampSceneImpact
local STAMP_PAIR_SECONDS = 0.5 -- un client qui change de phase à moins de cela du tampon du joueur : c'est lui
local FAR_STUDS = 140 -- au-delà : aucun geste de client
local CARRY_BLEND = 6 -- /s : le bras prend (ou rend) la pose de port en ≈ 0,2 s
local STAMP_TOOL_TAG = "HandsOnStampTool" -- le tampon posé sur le comptoir (modèle, attribut Bottom)
local TOOL_TILT = math.rad(-14)
local FAN_MAX = HandsOnStart.QueueMax -- forfaits montrés au plus : un par client du lot
local FAN_TURN = math.rad(16) -- d'un forfait au suivant…
local FAN_SPREAD = math.rad(32) -- … et de bout en bout au plus
local INK_TURN = math.rad(-12) -- la marque est un peu de travers, comme un vrai coup de tampon
local SHAKE_STUDS = 0.05
local INK = Color3.fromHex("C0392B")
local FACE_PAPER = Color3.fromHex("F3E9D2") -- papier crème du carnet
local FACE_INK = Color3.fromHex("3B2F2A")
local FACE_PEAK = Color3.fromHex("2F5D8A")
local FACE_PEAK_FAR = Color3.fromHex("7FA3C7")
local FACE_SNOW = Color3.fromHex("B9D2E8") -- neige du sommet (bleu très clair : lisible sur le papier crème)
local FACE_FILL = 0.9 -- part du dessus de la carte couverte par la face imprimée

local JOINT_NAMES = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Waist", "Root", "RightAnkle" }
local ARM_JOINTS = { RightShoulder = true, RightElbow = true, LeftShoulder = true, LeftElbow = true }

type Last = { written: CFrame, base: CFrame }
type Rig = {
	model: Model,
	joints: { [string]: any }, -- Motor6D ou AnimationConstraint (propriété Transform commune)
	last: { [string]: Last },
	tracks: { [number]: AnimationTrack },
	preloaded: boolean, -- ses pistes ont été demandées d'avance (prêtes dès le 1er geste)
}
-- Ce qu'un joint doit montrer à cette image : `weight` 0..1 pour un bras (remplace), ignoré pour le reste (ajout).
type Wanted = { [string]: { cf: CFrame, weight: number } }

type Customer = {
	rig: Rig,
	phase: string,
	since: number, -- os.clock() du dernier changement de phase
	gesture: "Point" | "Happy" | nil,
	gestureAt: number,
	turn: number,
	rigAt: number, -- os.clock() du dernier relevé des joints (refait tant qu'ils ne sont pas tous arrivés)
}

local connection: RBXScriptConnection? = nil
local playerRig: Rig? = nil
local customers: { [Model]: Customer } = {}
local lastSeq = 0
local stamping = false -- la scène d'un lot de tampons est en cours (instants : HandsOnCameraController.CurrentPlan)
local armsAt: number? = nil -- début du geste des bras par le code (nil : aucun)
local stampedAt = -math.huge -- os.clock() du dernier coup de tampon du joueur
local stampImpactAt = 0
local holding = false -- objets posés pour la vue figée du studio
local holdDirty = false -- un réglage d'essai a changé : les reposer
local stampArms = true -- faux : le bras droit est laissé à la piste Staff_TicketHandover
local giveAt: number? = nil
local carryWeight = 0
-- Scène du tampon : objets posés sur le comptoir, animés pour le joueur seul (HandsOnPoses.StampScene).
local function tune(key: string): number
	return HandsOnCameraRules.Value(key, player:GetAttribute(HandsOnCameraRules.TuneAttribute(key)))
end

-- Un forfait de la pile : son modèle, sa place au milieu du plateau, et la marque « VALIDÉ » de SON cadre.
type LaidPass = {
	model: Model?,
	rest: CFrame,
	mark: GuiObject?,
	markScale: UIScale?,
	hitAt: Vector3, -- là où le tampon le frappe (milieu du cadre)
}

type Props = {
	holder: Model, -- forfaits et encre (rangés sous la caméra : locaux)
	passes: { LaidPass }, -- un par client du lot, du dessous au dessus
	ink: BasePart?, -- repère invisible au milieu du cadre du tampon (étoiles de la frappe)
	facing: Vector3, -- de l'employé vers le client
	tool: Model?, -- le tampon posé sur le comptoir (Services/HandsOnService, tag HandsOnStampTool)
	toolRest: CFrame,
	toolUp: Vector3, -- du forfait au pivot du tampon posé dessus
	base: BasePart?, -- pied du tampon (il s'écrase à la frappe)
	baseSize: Vector3,
	sparks: ParticleEmitter?,
	struck: number, -- frappes déjà montrées
}
local props: Props? = nil

local function readTransform(joint: any): CFrame?
	local ok, value = pcall(function()
		return joint.Transform
	end)
	return if ok and typeof(value) == "CFrame" then value else nil
end

-- Joints d'un personnage R15 par nom (un AnimationConstraint passe avant un Motor6D du même nom).
local PLAYER_TRACKS = { "PlayerStamp", "PlayerHandover", "PlayerCarry", "PlayerGive" }
local CUSTOMER_TRACKS = { "CustomerHappy", "CustomerTapFoot" }

local function newRig(model: Model): Rig
	local joints: { [string]: any } = {}
	local wanted: { [string]: boolean } = {}
	for _, name in JOINT_NAMES do
		wanted[name] = true
	end
	for _, descendant in model:GetDescendants() do
		if wanted[descendant.Name] and readTransform(descendant) ~= nil then
			if joints[descendant.Name] == nil or descendant:IsA("AnimationConstraint") then
				joints[descendant.Name] = descendant
			end
		end
	end
	return { model = model, joints = joints, last = {}, tracks = {}, preloaded = false }
end

-- Écrit la pose de l'image ; un joint qui n'est plus demandé retrouve la pose de l'animation.
local function apply(rig: Rig, wanted: Wanted)
	for name, joint in rig.joints do
		local current = readTransform(joint)
		if current == nil or joint.Parent == nil then
			continue
		end
		local last = rig.last[name]
		local base =
			SkiFeelRules.BaseTransform(current, if last then last.written else nil, if last then last.base else nil)
		local entry = wanted[name]
		if entry and (not ARM_JOINTS[name] or entry.weight > 0.001) then
			local out = if ARM_JOINTS[name] then base:Lerp(entry.cf, entry.weight) else base * entry.cf
			joint.Transform = out
			rig.last[name] = { written = out, base = base }
		elseif last then
			if current == last.written then
				joint.Transform = last.base
			end
			rig.last[name] = nil
		end
	end
end

local function release(rig: Rig)
	apply(rig, {})
end

-- Poids d'un bras d'après ses angles : 0 au repos, 1 dès que le geste est engagé (les poses partent de 0 en douceur).
local function armWeight(a: number, b: number, c: number): number
	return math.clamp((math.abs(a) + math.abs(b) + math.abs(c)) / math.rad(14), 0, 1)
end

local function addPose(wanted: Wanted, pose: HandsOnPoses.Pose, right: boolean, left: boolean)
	local transforms = HandsOnPoses.Transforms(pose)
	if right then
		local weight = armWeight(pose.rShoulder, pose.rOut, pose.rElbow)
		wanted.RightShoulder = { cf = transforms.RightShoulder, weight = weight }
		wanted.RightElbow = { cf = transforms.RightElbow, weight = weight }
	end
	if left then
		local weight = armWeight(pose.lShoulder, pose.lOut, pose.lElbow)
		wanted.LeftShoulder = { cf = transforms.LeftShoulder, weight = weight }
		wanted.LeftElbow = { cf = transforms.LeftElbow, weight = weight }
	end
	if pose.waist ~= 0 then
		wanted.Waist = { cf = transforms.Waist, weight = 1 }
	end
	if pose.hop ~= 0 then
		wanted.Root = { cf = transforms.Root, weight = 1 }
	end
	if pose.foot ~= 0 then
		wanted.RightAnkle = { cf = transforms.RightAnkle, weight = 1 }
	end
end

-- Piste publiée (identifiant > 0) jouée sur l'Animator du modèle ; nil : pas publiée, pas d'Animator ou pas chargée.
-- La piste d'un geste sur ce personnage, chargée une fois (priorité Action imposée ici : le fichier de l'Art peut
-- être exporté autrement, Customer_TapFoot l'est en Movement). nil : pas d'identifiant, pas d'Animator, refusée.
local function loadTrack(rig: Rig, key: string): AnimationTrack?
	local id = HandsOnStart.Animations[key]
	if id == nil or id <= 0 then
		return nil
	end
	local track = rig.tracks[id]
	if track == nil then
		local animator = rig.model:FindFirstChildWhichIsA("Animator", true)
		if animator == nil then
			return nil
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = `rbxassetid://{id}`
		local ok, loaded = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if not ok or loaded == nil then
			return nil
		end
		track = loaded :: AnimationTrack
		track.Priority = Enum.AnimationPriority.Action
		rig.tracks[id] = track
	end
	return track
end

-- Pistes demandées D'AVANCE, dès que le personnage a son Animator (Play du 17/12 : le 1er tampon et la 1re remise
-- jouaient encore le geste par code, la piste n'étant chargée qu'au 1er appel). Sans Animator : réessayé plus tard.
local function preloadTracks(rig: Rig, keys: { string })
	if rig.preloaded or rig.model:FindFirstChildWhichIsA("Animator", true) == nil then
		return
	end
	rig.preloaded = true
	for _, key in keys do
		loadTrack(rig, key)
	end
end

local function playTrack(rig: Rig, key: string, looped: boolean, speed: number?): AnimationTrack?
	local track = loadTrack(rig, key)
	if track == nil then
		return nil
	end
	if track.Length <= 0 then
		return nil -- pas encore chargée (ou refusée) : le code joue le geste cette fois-ci
	end
	track.Looped = looped
	if not track.IsPlaying then
		track:Play(0.12, 1, speed or 1)
	end
	return track
end

local function stopTrack(rig: Rig, key: string)
	local id = HandsOnStart.Animations[key]
	local track = if id then rig.tracks[id] else nil
	if track and track.IsPlaying then
		track:Stop(0.15)
	end
end

-- ===== Accessoires du coup de tampon (locaux) =====

-- Fin de la scène : forfaits retirés, tampon remis sur son encreur à sa taille.
local function clearProps()
	local current = props
	props = nil
	if current then
		local tool, base = current.tool, current.base
		if tool and tool.Parent ~= nil then
			if base and base.Parent ~= nil then
				base.Size = current.baseSize
			end
			tool:PivotTo(current.toolRest)
		end
		current.holder:Destroy()
	end
end

local function loose(item: BasePart)
	item.Anchored = false
	item.Massless = true
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
end

local function placed(item: BasePart)
	loose(item)
	item.Anchored = true
end

local function ownTray(): BasePart?
	for _, instance in CollectionService:GetTagged(TRAY_TAG) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

local function ownStampTool(): Model?
	for _, instance in CollectionService:GetTagged(STAMP_TOOL_TAG) do
		local set = instance.Parent
		local owner = if set then set.Parent else nil
		if instance:IsA("Model") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

-- Un forfait posé à plat (`base` : place de son dessous). Rend le modèle (nil sans gabarit), son épaisseur et sa
-- largeur.
local function layPass(holder: Model, base: CFrame): (Model?, number, number)
	local template = BuildingModels.FindAsset(HandsOnStart.Models.Pass)
	if template == nil or not template:IsA("Model") then
		return nil, 0.04, 0.9
	end
	local pass = template:Clone()
	pass.Name = "Pass"
	-- Mis à une taille FIXE (plus grand côté = PassWidthStuds) : le gabarit de l'Art est grand, et sa taille « tenue
	-- en main » ne convient pas à un objet posé (17/12 : il remplissait le bas de l'écran).
	local _, raw = pass:GetBoundingBox()
	local longest = math.max(raw.X, raw.Y, raw.Z)
	if longest > 1e-3 then
		pass:ScaleTo(pass:GetScale() * tune("PassWidthStuds") / longest)
	end
	local box, size = pass:GetBoundingBox()
	local thin = math.min(size.X, size.Y, size.Z)
	local wide = math.max(size.X, size.Y, size.Z)
	-- Le côté le plus mince du forfait devient la verticale.
	local flat = if size.X == thin
		then CFrame.Angles(0, 0, math.pi / 2)
		elseif size.Z == thin then CFrame.Angles(-math.pi / 2, 0, 0)
		else CFrame.identity
	local wantedBox = (base + Vector3.new(0, thin / 2, 0)) * flat
	pass:PivotTo(wantedBox * box:Inverse() * pass:GetPivot())
	for _, item in pass:GetDescendants() do
		if item:IsA("BasePart") then
			placed(item)
		end
	end
	pass.Parent = holder
	return pass, thin, wide
end

local function faceText(parent: Instance, text: string, at: UDim2, size: UDim2, color: Color3, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = at
	label.Size = size
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.PatrickHand
	label.TextScaled = true
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = parent
	return label
end

-- Petite montagne DESSINÉE (deux sommets en bandes, le grand coiffé de neige) : aucun caractère de police.
local function peaks(parent: Instance, at: UDim2, size: UDim2)
	local holder = Instance.new("Frame")
	holder.Name = "Peaks"
	holder.BackgroundTransparency = 1
	holder.Position = at
	holder.Size = size
	local function peak(center: number, top: number, half: number, color: Color3, snow: number)
		local rows = 8
		local height = (1 - top) / rows
		for row = 1, rows do
			local bar = Instance.new("Frame")
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = if row <= snow then FACE_SNOW else color
			bar.AnchorPoint = Vector2.new(0.5, 0)
			bar.Position = UDim2.fromScale(center, top + (row - 1) * height)
			bar.Size = UDim2.fromScale(half * 2 * row / rows, height * 1.08) -- léger recouvrement : pas de fente
			bar.Parent = holder
		end
	end
	peak(0.68, 0.38, 0.32, FACE_PEAK_FAR, 0)
	peak(0.38, 0, 0.38, FACE_PEAK, 2)
	holder.Parent = parent
end

-- Face imprimée d'un forfait posé (papier crème du carnet) : titre, petite montagne, durée, et un cadre vide où la
-- marque du tampon vient se poser. Collée sur le dessus de la CARTE (la plus grosse pièce du modèle de l'Art), sur une
-- pièce invisible orientée comme `base` (haut du texte vers le client : le joueur le lit à l'endroit). Rend le milieu
-- du cadre (monde), la marque et son échelle ; nil sans carte.
local function printFace(pass: Model, base: CFrame): (Vector3?, GuiObject?, UIScale?)
	local card: BasePart? = nil
	local volume = 0
	for _, item in pass:GetDescendants() do
		if item:IsA("BasePart") then
			local v = item.Size.X * item.Size.Y * item.Size.Z
			if v > volume then
				card, volume = item, v
			end
		end
	end
	if card == nil then
		return nil, nil, nil
	end
	local frame, cardSize, cardAt = card.CFrame, card.Size, card.Position
	local function extent(axis: Vector3): number
		return math.abs(axis:Dot(frame.RightVector)) * cardSize.X
			+ math.abs(axis:Dot(frame.UpVector)) * cardSize.Y
			+ math.abs(axis:Dot(frame.LookVector)) * cardSize.Z
	end
	local width, depth = extent(base.RightVector) * FACE_FILL, extent(base.LookVector) * FACE_FILL
	if width < 0.05 or depth < 0.05 then
		return nil, nil, nil
	end
	local center = Vector3.new(cardAt.X, cardAt.Y + extent(Vector3.yAxis) / 2 + 0.006, cardAt.Z)
	-- Sur le dessus d'une pièce, un SurfaceGui a sa DROITE vers l'avant de la pièce (LookVector) et son HAUT vers sa
	-- gauche (constat du studio, 17/12 : texte couché avec la pièce orientée comme le forfait). La pièce est donc
	-- tournée d'un quart de tour : droite du texte = droite du joueur, haut du texte = vers le client. FaceTurns
	-- (MET_Debug HandsOnView) ajoute des quarts de tour si c'est encore faux.
	local turns = math.floor(tune("FaceTurns") + 0.5) % 4
	local face = Instance.new("Part")
	face.Name = "Face"
	face.Transparency = 1
	face.CFrame = base.Rotation * CFrame.Angles(0, -math.pi / 2 + turns * math.pi / 2, 0) + center
	-- Toile : largeur le long de l'avant de la pièce (Size.Z), hauteur le long de son côté (Size.X).
	local canvasWide, canvasTall = width, depth
	if turns % 2 == 1 then
		canvasWide, canvasTall = depth, width
	end
	face.Size = Vector3.new(canvasTall, 0.01, canvasWide)
	placed(face)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Print"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 220
	gui.LightInfluence = 0.6
	local paper = Instance.new("Frame")
	paper.Size = UDim2.fromScale(1, 1)
	paper.BackgroundColor3 = FACE_PAPER
	paper.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.1, 0)
	corner.Parent = paper
	local edge = Instance.new("UIStroke")
	edge.Color = FACE_INK
	edge.Thickness = 3
	edge.Transparency = 0.35
	edge.Parent = paper
	paper.Parent = gui
	-- Carte en long (cas attendu) : texte à gauche, cadre à droite ; en hauteur : texte en haut, cadre en bas.
	local long = canvasWide >= canvasTall
	local S = Strings.StampPass
	if long then
		faceText(paper, S.Title, UDim2.fromScale(0.06, 0.1), UDim2.fromScale(0.42, 0.28), FACE_INK, true)
		peaks(paper, UDim2.fromScale(0.06, 0.46), UDim2.fromScale(0.2, 0.42))
		faceText(paper, S.Day, UDim2.fromScale(0.28, 0.56), UDim2.fromScale(0.2, 0.28), FACE_INK, false)
	else
		faceText(paper, S.Title, UDim2.fromScale(0.1, 0.05), UDim2.fromScale(0.8, 0.16), FACE_INK, true)
		peaks(paper, UDim2.fromScale(0.1, 0.23), UDim2.fromScale(0.3, 0.16))
		faceText(paper, S.Day, UDim2.fromScale(0.46, 0.26), UDim2.fromScale(0.44, 0.13), FACE_INK, false)
	end
	local boxAt = if long then Vector2.new(0.74, 0.5) else Vector2.new(0.5, 0.72)
	local box = Instance.new("Frame")
	box.Name = "StampBox"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(boxAt.X, boxAt.Y)
	box.Size = if long then UDim2.fromScale(0.46, 0.86) else UDim2.fromScale(0.8, 0.5)
	box.BackgroundTransparency = 1
	local boxEdge = Instance.new("UIStroke")
	boxEdge.Color = FACE_INK
	boxEdge.Thickness = 2
	boxEdge.Transparency = 0.6
	boxEdge.Parent = box
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0.12, 0)
	boxCorner.Parent = box
	box.Parent = paper
	-- La marque : cercle rouge « VALIDÉ », un peu de travers ; cachée jusqu'à la frappe.
	local mark = Instance.new("Frame")
	mark.Name = "Mark"
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Size = UDim2.fromScale(0.94, 0.94)
	mark.BackgroundTransparency = 1
	mark.Rotation = math.deg(INK_TURN)
	mark.Visible = false
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = mark
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = mark
	local ring = Instance.new("UIStroke")
	ring.Color = INK
	ring.Thickness = 4
	ring.Parent = mark
	local word = faceText(mark, S.Stamp, UDim2.fromScale(0.12, 0.32), UDim2.fromScale(0.76, 0.36), INK, true)
	word.TextXAlignment = Enum.TextXAlignment.Center
	local scale = Instance.new("UIScale")
	scale.Parent = mark
	mark.Parent = box
	gui.Parent = face
	face.Parent = pass
	-- Milieu du cadre dans le monde (haut de la face = vers le client, droite = droite du joueur).
	-- Milieu du cadre dans le monde : droite de la toile = avant de la pièce, bas de la toile = sa droite.
	local at = center
		+ face.CFrame.LookVector * ((boxAt.X - 0.5) * canvasWide)
		+ face.CFrame.RightVector * ((boxAt.Y - 0.5) * canvasTall)
	return at, mark, scale
end

-- Monte la scène : `count` forfaits (un par client du lot) en éventail au milieu du plateau, chacun avec sa face
-- imprimée et sa marque, le tampon du comptoir prêt à frapper. Ils sont cachés jusqu'à leur coup (stepProps). Sans
-- plateau connu : rien.
local function buildProps(count: number)
	clearProps()
	local tray = ownTray()
	local facing = if tray then tray.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.zero
	if tray == nil or facing.Magnitude < 1e-3 then
		return
	end
	facing = facing.Unit
	local holder = Instance.new("Model")
	holder.Name = "ServeProps"
	local built: Props = {
		holder = holder,
		passes = {},
		ink = nil,
		facing = facing,
		tool = nil,
		toolRest = CFrame.identity,
		toolUp = Vector3.zero,
		base = nil,
		baseSize = Vector3.one,
		sparks = nil,
		struck = 0,
	}
	local center = tray.Position + facing * tune("PassFrontStuds")
	local top = center
	local wide = 0.9
	local shown = math.clamp(count, 1, FAN_MAX)
	local fan = if shown > 1 then math.min(FAN_TURN, FAN_SPREAD / (shown - 1)) else 0
	for index = 1, shown do
		local turn = (index - (shown + 1) / 2) * fan
		local base = CFrame.lookAt(top, top + facing) * CFrame.Angles(0, turn, 0)
		local pass, thin, width = layPass(holder, base)
		top += Vector3.new(0, thin, 0)
		wide = width
		-- Le tampon frappe DANS le cadre de chaque forfait (sans face imprimée : au milieu du forfait).
		local laid: LaidPass = { model = pass, rest = CFrame.identity, mark = nil, markScale = nil, hitAt = top }
		if pass then
			local at, mark, scale = printFace(pass, base)
			laid.hitAt, laid.mark, laid.markScale = at or top, mark, scale
			laid.rest = pass:GetPivot()
		end
		built.passes[index] = laid
	end
	local hitAt = built.passes[1].hitAt
	local ink = Instance.new("Part")
	ink.Name = "Ink"
	ink.Size = Vector3.new(wide * 0.2, 0.02, wide * 0.2)
	ink.CFrame = CFrame.lookAt(hitAt, hitAt + facing) + Vector3.new(0, 0.012, 0)
	ink.Transparency = 1
	placed(ink)
	ink.Parent = holder
	built.ink = ink
	-- Petit choc à la frappe : quelques étoiles (aucune en « Réduire les mouvements »).
	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Rate = 0
	sparks.Lifetime = NumberRange.new(0.25, 0.4)
	sparks.Speed = NumberRange.new(3, 5)
	sparks.SpreadAngle = Vector2.new(70, 70)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Acceleration = Vector3.new(0, -14, 0)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
	sparks.Color = ColorSequence.new(Color3.fromHex("FFE08A"))
	sparks.LightEmission = 0.6
	sparks.Parent = ink
	built.sparks = sparks

	local tool = ownStampTool()
	local base = if tool then tool.PrimaryPart else nil
	if tool and base then
		local bottom = tool:GetAttribute("Bottom")
		built.tool, built.toolRest = tool, tool:GetPivot()
		built.base, built.baseSize = base, base.Size
		built.toolUp = Vector3.new(0, if typeof(bottom) == "number" then bottom else base.Size.Y / 2, 0)
	end
	holder.Parent = Workspace.CurrentCamera or Workspace
	props = built
end

-- Une image de la scène (Utilities/HandsOnPoses.StampLot).
local function stepProps(scene: HandsOnPoses.LotScene, reduced: boolean)
	local current = props
	if current == nil then
		return
	end
	local shake = if reduced then Vector3.zero else Vector3.new(0, -SHAKE_STUDS * scene.shake, 0)
	for index, laid in current.passes do
		local state = scene.passes[index]
		local slide = if state then state.slide else 0
		local mark, markScale = laid.mark, laid.markScale
		if mark and markScale then
			-- Rebond léger (Back Out) : la marque dépasse sa taille puis s'y pose.
			local a = if state then state.ink else 0
			mark.Visible = a > 0.02
			local pop = if reduced then 1 else math.max((1 + 2.2 * (1 - a) * a) * math.min(1, a * 2.5), 0.05)
			markScale.Scale = pop * tune("MarkScale")
		end
		local pass = laid.model
		if pass == nil then
			continue
		end
		-- Chaque forfait arrive du côté client à SON coup, reste sur la pile, et tous repartent ensemble.
		local away = current.facing * (tune("PassSlideStuds") * ((1 - slide) + scene.leave))
		pass:PivotTo(laid.rest + away + shake)
		local hidden = slide <= 0
		if hidden ~= (pass:GetAttribute("Hidden") == true) then
			pass:SetAttribute("Hidden", hidden)
			for _, item in pass:GetDescendants() do
				if item:IsA("BasePart") then
					item.LocalTransparencyModifier = if hidden then 1 else 0
				elseif item:IsA("SurfaceGui") then
					item.Enabled = not hidden
				end
			end
		end
	end
	-- Point visé : le cadre du forfait de ce coup ; d'un coup au suivant, le tampon passe de l'un à l'autre.
	local last = #current.passes
	local from = current.passes[math.clamp(math.floor(scene.aim), 1, last)].hitAt
	local to = current.passes[math.clamp(math.ceil(scene.aim), 1, last)].hitAt
	local hitAt = from:Lerp(to, scene.aim % 1)
	local tool, base = current.tool, current.base
	if tool and base and tool.Parent ~= nil then
		local rest = current.toolRest
		local squash = if reduced then 1 else scene.squash
		local wide = 1 / math.sqrt(math.max(squash, 0.3))
		base.Size = Vector3.new(current.baseSize.X * wide, current.baseSize.Y * squash, current.baseSize.Z * wide)
		local at = rest.Position:Lerp(hitAt + current.toolUp, scene.reach)
			+ Vector3.new(0, tune("LiftStuds") * scene.lift - current.baseSize.Y * (1 - squash) / 2, 0)
		-- Le tampon penche un peu en se levant (anticipation), droit à la frappe.
		local tilt = if reduced then 0 else TOOL_TILT * scene.lift
		tool:PivotTo(rest.Rotation * CFrame.Angles(tilt, 0, 0) + at)
	end
	if scene.struck > current.struck then
		current.struck = scene.struck
		local ink, sparks = current.ink, current.sparks
		if ink and sparks and not reduced then
			ink.CFrame = ink.CFrame.Rotation + current.passes[math.clamp(scene.struck, 1, last)].hitAt
			sparks:Emit(8)
		end
	end
end

-- ===== Joueur =====

local function rigOfPlayer(): Rig?
	local character = player.Character
	if character == nil then
		playerRig = nil
		return nil
	end
	local current = playerRig
	if current == nil or current.model ~= character then
		clearProps()
		current = newRig(character)
		playerRig = current
	end
	preloadTracks(current, PLAYER_TRACKS) -- à chaque nouveau personnage (réapparition comprise)
	return current
end

local function carryCount(): number
	local value = player:GetAttribute(ATTR_CARRY)
	return if typeof(value) == "number" and value == value then value else 0
end

-- Vrai tant que le joueur a un geste en cours (ou un bras à rendre).
local function stepPlayer(now: number, dt: number, reduced: boolean): boolean
	local rig = rigOfPlayer()
	if rig == nil then
		-- Plus de personnage : rien ne reste posé sur le comptoir.
		stamping, armsAt = false, nil
		holding = false
		clearProps()
		return false
	end
	local wanted: Wanted = {}
	local busy = false

	-- Skis tenus : pose de port du bras droit (ou la piste Player_CarrySkis une fois publiée).
	local look = if player:GetAttribute(ATTR_ON) == true then HandsOnRules.CarryLook(carryCount()) else "None"
	local carrying = look ~= "None"
	local carryTrack = if carrying then playTrack(rig, "PlayerCarry", true) else nil
	if not carrying then
		stopTrack(rig, "PlayerCarry")
	end
	local target = if carrying and carryTrack == nil then 1 else 0
	carryWeight += math.clamp(target - carryWeight, -dt * CARRY_BLEND, dt * CARRY_BLEND)
	if carryWeight > 0.001 then
		busy = true
		local pose = HandsOnPoses.Transforms(HandsOnPoses.Carry(if carrying then look else "Pair"))
		wanted.RightShoulder = { cf = pose.RightShoulder, weight = carryWeight }
		wanted.RightElbow = { cf = pose.RightElbow, weight = carryWeight }
	end

	-- Essai du studio (MET_Debug « HandsOnView ») : vue figée, objets figés juste avant la frappe (tampon levé
	-- au-dessus du forfait), reconstruits à chaque réglage.
	if not stamping and player:GetAttribute(ATTR_HOLD) == true and player:GetAttribute(ATTR_ON) == true then
		busy = true
		if props == nil or holdDirty then
			holdDirty = false
			buildProps(1)
		end
		stepProps(
			HandsOnPoses.StampLot(HandsOnPoses.StampSceneImpact - 0.08, 0, { HandsOnPoses.StampSceneImpact }),
			true
		)
		holding = true
	elseif holding and not stamping then
		holding = false
		clearProps()
	end

	-- Lot de tampons : la scène des objets du comptoir, jusqu'au départ de la pile. Le plan est relu à chaque image :
	-- un appui de plus y ajoute sa frappe, la fin du lot y met le départ.
	if stamping then
		local plan = HandsOnCameraController.CurrentPlan()
		if plan and now < plan.backAt then
			busy = true
			stepProps(HandsOnPoses.StampLot(now, plan.sceneAt, plan.hits, plan.leaveAt), reduced)
		else
			stamping = false
			clearProps()
		end
	end
	-- … et le geste des bras par le code (vu en vue normale).
	local armsStart = armsAt
	if armsStart then
		local t = now - armsStart
		if t < HandsOnPoses.StampSceneSeconds then
			busy = true
			if t >= 0 then
				addPose(wanted, HandsOnPoses.Stamp(t * STAMP_POSE_RATE, reduced), stampArms, true)
			end
		else
			armsAt = nil
		end
	end

	-- Remise des skis.
	local giveStart = giveAt
	if giveStart then
		local t = now - giveStart
		if t < HandsOnPoses.GiveSeconds then
			busy = true
			-- La paire donnée est tendue debout devant le joueur (posée par le serveur). S'il lui en reste en main, son
			-- bras droit les garde le long du corps (elles resteraient debout) : il tend la main gauche seule.
			addPose(wanted, HandsOnPoses.Give(t, reduced), not carrying, true)
		else
			giveAt = nil
		end
	end

	apply(rig, wanted)
	return busy
end

-- ===== Clients =====

local function rackTurn(model: Model): number
	local pivot = model:GetPivot()
	local best: Vector3? = nil
	local bestGap = math.huge
	for _, instance in CollectionService:GetTagged(RACK_TAG) do
		if instance:IsA("BasePart") and instance.Parent == model.Parent then
			local gap = (instance.Position - pivot.Position).Magnitude
			if gap < bestGap then
				best, bestGap = instance.Position, gap
			end
		end
	end
	if best == nil then
		return 0
	end
	local offset = pivot:PointToObjectSpace(best)
	return math.atan2(-offset.X, -offset.Z) -- > 0 : le râtelier est à gauche du client
end

local function stepCustomer(model: Model, customer: Customer, now: number, reduced: boolean, eye: Vector3): boolean
	if (model:GetPivot().Position - eye).Magnitude > FAR_STUDS then
		release(customer.rig)
		return false
	end
	if next(customer.rig.joints) == nil and now - customer.rigAt > 0.5 then
		customer.rig = newRig(model) -- le modèle n'était pas encore arrivé en entier
		customer.rigAt = now
	end
	local rig = customer.rig
	preloadTracks(rig, CUSTOMER_TRACKS)
	local wanted: Wanted = {}
	local busy = false
	local gesture = customer.gesture
	if gesture == "Point" then
		local t = now - customer.gestureAt
		if t < HandsOnPoses.PointSeconds then
			busy = true
			addPose(wanted, HandsOnPoses.Point(t, customer.turn), true, false)
		else
			customer.gesture = nil
		end
	elseif gesture == "Happy" then
		local t = now - customer.gestureAt
		if t < 0 then
			busy = true -- sa joie attend la frappe du tampon
		elseif t < HandsOnPoses.HappySeconds then
			busy = true
			if playTrack(rig, "CustomerHappy", false) == nil then
				-- Sa paire est dans la main droite : le pouce se lève de la main GAUCHE (pose en miroir).
				local pose = HandsOnPoses.Happy(t, reduced)
				pose.lShoulder, pose.lOut, pose.lElbow = pose.rShoulder, pose.rOut, pose.rElbow
				addPose(wanted, pose, false, true)
			end
		else
			customer.gesture = nil
		end
	end
	if customer.gesture == nil then
		local waited = now - customer.since
		if HandsOnRules.Impatient(customer.phase, waited) then
			busy = true
			if playTrack(rig, "CustomerTapFoot", true) == nil and not reduced then
				-- La main vient sur la hanche en 0,3 s (pas de saut de pose).
				local ease = math.clamp((waited - HandsOnStart.ImpatientSeconds) / 0.3, 0, 1)
				local pose = HandsOnPoses.TapFoot(waited)
				pose.lShoulder *= ease
				pose.lElbow *= ease
				pose.lOut *= ease
				addPose(wanted, pose, false, true)
			end
		else
			stopTrack(rig, "CustomerTapFoot")
		end
		-- Il attend (son tampon ou ses skis) : bras le long du corps, par-dessus l'animation de repos qui garde le
		-- reste du corps vivant (bras écartés « comme des poupées », captures du studio du 17/12).
		if customer.phase == "WaitSkis" or customer.phase == "WaitStamp" or customer.phase == "Stamped" then
			busy = true
			local still = HandsOnPoses.Transforms(HandsOnPoses.Rest)
			for name in ARM_JOINTS do
				if wanted[name] == nil then
					wanted[name] = { cf = still[name] or CFrame.identity, weight = 1 }
				end
			end
		end
		-- Il repart avec sa paire : debout dans sa main droite, le bras le long du corps.
		if model:GetAttribute(ATTR_CARRY) == "Pair" then
			busy = true
			local pose = HandsOnPoses.Transforms(HandsOnPoses.Carry("Pair"))
			wanted.RightShoulder = { cf = pose.RightShoulder, weight = 1 }
			wanted.RightElbow = { cf = pose.RightElbow, weight = 1 }
		end
	end
	apply(rig, wanted)
	-- Un client qui attend sera peut-être impatient plus tard : la boucle reste en vie tant qu'il y en a un.
	return busy or customer.phase == "WaitStamp" or customer.phase == "Stamped" or customer.phase == "WaitSkis"
end

local function step(dt: number)
	local now = os.clock()
	local reduced = Feedback.VisualOptions().reducedMotion == true
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local busy = stepPlayer(now, dt, reduced)
	for model, customer in customers do
		if model.Parent == nil then
			customers[model] = nil
		elseif stepCustomer(model, customer, now, reduced, eye) then
			busy = true
		end
	end
	if not busy and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function wake()
	if connection == nil then
		connection = RunService.PreSimulation:Connect(step)
	end
end

local function onPhase(model: Model)
	local customer = customers[model]
	local phase = model:GetAttribute(PHASE_ATTR)
	if customer == nil or typeof(phase) ~= "string" or phase == customer.phase then
		return
	end
	local now = os.clock()
	if customer.phase == "Stamped" and phase == "WaitSkis" then
		-- Tamponné par le joueur, son lot est fini : tous lèvent le pouce ensemble, à la dernière frappe si elle n'est
		-- pas encore tombée.
		customer.gesture = "Happy"
		customer.gestureAt = math.max(now, if now - stampedAt < STAMP_PAIR_SECONDS then stampImpactAt else 0)
	elseif customer.phase == "WaitStamp" and phase == "WaitSkis" then
		if now - stampedAt < STAMP_PAIR_SECONDS then
			-- Tamponné par le joueur : il lève le pouce à la frappe (on le voit en face, de la vue du comptoir).
			customer.gesture = "Happy"
			customer.gestureAt = stampImpactAt
		else
			customer.gesture = "Point" -- tamponné par Léa : « mes skis ! », il montre le râtelier
			customer.gestureAt = now
			customer.turn = rackTurn(model)
		end
	elseif phase == "Leaving" then
		customer.gesture = "Happy"
		customer.gestureAt = now
	end
	customer.phase = phase
	customer.since = now
	wake()
end

local function addCustomer(instance: Instance)
	if not instance:IsA("Model") or customers[instance] ~= nil then
		return
	end
	local phase = instance:GetAttribute(PHASE_ATTR)
	customers[instance] = {
		rig = newRig(instance),
		phase = if typeof(phase) == "string" then phase else "Arriving",
		since = os.clock(),
		gesture = nil,
		gestureAt = 0,
		turn = 0,
		rigAt = os.clock(),
	}
	instance:GetAttributeChangedSignal(PHASE_ATTR):Connect(function()
		onPhase(instance)
	end)
	instance:GetAttributeChangedSignal(ATTR_CARRY):Connect(wake)
	wake()
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	if not fresh then
		return
	end
	local kind = player:GetAttribute(ATTR_PAID_KIND)
	local rig = rigOfPlayer()
	if rig == nil then
		return
	end
	if kind == "Stamp" then
		-- Instants donnés par la caméra (vue du comptoir ou non) : la scène part quand le joueur est en place ; un coup
		-- de plus dans le même lot (`first` > 1) s'ajoute à la scène en cours.
		local plan, first = HandsOnCameraController.StampPlan(seq)
		-- Piste publiée du coup de tampon (Player_StampPass) ; sinon le geste par code. PlayerHandover vaut 0 (main
		-- contraire à celle de l'Art) : jamais jouée aujourd'hui.
		local full = playTrack(rig, "PlayerStamp", false)
		local handover = if full == nil
			then playTrack(rig, "PlayerHandover", false, HandsOnStart.PlayerHandoverSpeed)
			else nil
		stampArms = full == nil and handover == nil
		-- Clics rapides : le geste des bras en cours va au bout (le relancer à chaque clic le couperait avant sa frappe).
		local arms = armsAt
		if first == 1 then
			armsAt = plan.sceneAt
		elseif arms == nil or os.clock() >= arms + HandsOnPoses.StampSceneSeconds then
			armsAt = os.clock()
		end
		-- Le client tamponné par le dernier coup du lot (sa phase arrive juste avant ou juste après ce signal) lève le
		-- pouce à la frappe, avec ceux du lot.
		stampedAt, stampImpactAt = os.clock(), plan.impactAt
		for _, customer in customers do
			local recent = not plan.open and stampedAt - customer.gestureAt < STAMP_PAIR_SECONDS
			if
				recent
				and (customer.gesture == "Point" or (customer.gesture == "Happy" and customer.phase == "WaitSkis"))
			then
				customer.gesture = "Happy"
				customer.gestureAt = plan.impactAt
			end
		end
		if player:GetAttribute(ATTR_CAMERA) ~= "A" then -- l'essai « A » a ses propres objets
			if first == 1 or props == nil then
				local left = player:GetAttribute(ATTR_LOT_LEFT)
				buildProps(#plan.hits + (if typeof(left) == "number" and left == left then left else 0))
			end
			stamping = true
			stepProps(HandsOnPoses.StampLot(os.clock(), plan.sceneAt, plan.hits, plan.leaveAt), false)
		end
	elseif kind == "Give" then
		if playTrack(rig, "PlayerGive", false) == nil then
			giveAt = os.clock()
		end
	end
	wake()
end

function HandsOnGestureController.Init() end

function HandsOnGestureController.Start()
	-- Animations prêtes AVANT le 1er geste : fichiers demandés au démarrage de la boucle, pistes chargées sur le
	-- personnage dès qu'il a son Animator ; refait à chaque réapparition. Dans une tâche à part : rien n'attend.
	local fetched = false
	local function warm()
		if player:GetAttribute("HandsOn") ~= true then
			return
		end
		task.spawn(function()
			if not fetched then
				fetched = true
				local list: { Instance } = {}
				for _, id in HandsOnStart.Animations :: { [string]: number } do
					if id > 0 then
						local animation = Instance.new("Animation")
						animation.AnimationId = `rbxassetid://{id}`
						table.insert(list, animation)
					end
				end
				pcall(function()
					ContentProvider:PreloadAsync(list)
				end)
			end
			local character = player.Character
			local humanoid = if character then character:WaitForChild("Humanoid", 10) else nil
			if humanoid and humanoid:WaitForChild("Animator", 10) and player.Character == character then
				rigOfPlayer()
			end
		end)
	end
	player:GetAttributeChangedSignal("HandsOn"):Connect(warm)
	player.CharacterAdded:Connect(warm)
	warm()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(wake)
	player:GetAttributeChangedSignal(ATTR_HOLD):Connect(wake)
	for _, key in HandsOnCameraRules.TuneKeys do
		player:GetAttributeChangedSignal(HandsOnCameraRules.TuneAttribute(key)):Connect(function()
			holdDirty = true
			wake()
		end)
	end
	CollectionService:GetInstanceAddedSignal(CUSTOMER_TAG):Connect(addCustomer)
	CollectionService:GetInstanceRemovedSignal(CUSTOMER_TAG):Connect(function(instance)
		if instance:IsA("Model") then
			customers[instance] = nil
		end
	end)
	for _, instance in CollectionService:GetTagged(CUSTOMER_TAG) do
		addCustomer(instance)
	end
end

return HandsOnGestureController
