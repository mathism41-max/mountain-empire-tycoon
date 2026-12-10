--!strict
-- MarcelPose : Marcel en vrai personnage R15 pour l'ouverture (plan 5, il tend la lettre de Steve) : copie locale du gabarit nommé, bras droit levé, tête tournée vers le joueur, souffle léger, position de la main. Propriétaire : lead-luau-developer.
--
-- Play du Studio Director (2026-12-10) : le personnage de la lettre était en blocs (modèle P7) alors que les visiteurs
-- sont de vrais R15 (DEC-114, DEC-115). Gabarit : Config/CharacterRigs.Named.Marcel (serveur : CharacterRigService ;
-- client : Characters/R15Rig.NewNamed). Aucune animation jouée sur ce rig : la pose est écrite à la main dans les
-- Motor6D.Transform (l'Animator n'écrit rien sans piste), donc rien ne l'écrase. La main est calculée par la chaîne
-- des articulations (C0 · Transform · C1⁻¹), sans dépendre de la mise à jour des pièces par le moteur.
-- « Réduire les mouvements » : ni souffle ni tête qui suit (bras seulement, c'est le geste du plan).
-- Play du Studio Director (2026-12-10, 2e passage) : Marcel était DE DOS au joueur, tête en bloc blanc sans visage.
-- - Tête : couleur de peau de Config/CharacterRigs.Named.Marcel posée sur la copie locale ; visage par défaut des
--   visiteurs R15 (CharacterRigs.FaceTexture, Decal sur la face avant) s'il n'en a aucun (ni Decal, ni FaceControls) ;
--   tête « bloc » (Part sans maillage) : forme de tête classique du moteur (SpecialMesh Head, aucun asset). Pas de
--   cheveux : les visiteurs n'ont pas de système de cheveux (rien n'est ajouté) ; ni bonnet ni masque.
-- - Face : `turn` corrige l'orientation si l'avant du visage (normale du Decal dans le repère de la racine) ne regarde
--   pas le LookVector de la racine ; MarcelPose.Place pose toujours le visage vers `toward`.
--
-- API :
--   MarcelPose.New(): Pose?                                   -- nil si le gabarit Named_Marcel manque
--   MarcelPose.Place(pose, position, toward)                  -- pieds à `position`, visage tourné vers `toward`
--   MarcelPose.Pose(pose, armDegrees, t, lookAt, reduced): Vector3  -- applique la pose, renvoie la main droite

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterRigs =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("CharacterRigs"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

export type Pose = {
	rig: R15Rig.Rig,
	root: Motor6D?, -- HumanoidRootPart -> LowerTorso
	waist: Motor6D?, -- LowerTorso -> UpperTorso
	neck: Motor6D?, -- UpperTorso -> Head
	shoulder: Motor6D?, -- UpperTorso -> RightUpperArm
	elbow: Motor6D?, -- RightUpperArm -> RightLowerArm
	wrist: Motor6D?, -- RightLowerArm -> RightHand
	turn: CFrame, -- correction d'orientation (identité, ou demi-tour si le visage regarde vers +Z de la racine)
}

local MarcelPose = {}

local BREATH_DEGREES = 1.2
local BREATH_HZ = 0.35
local HEAD_MAX = math.rad(30)
local ELBOW_BEND = 20 -- degrés : coude un peu plié quand le bras se lève (geste naturel)

local function joint(rig: R15Rig.Rig, name: string): Motor6D?
	for _, item in rig.joints do
		if item.Name == name then
			return item
		end
	end
	return nil
end

-- Tête de la copie locale : peau, visage par défaut, forme de tête si c'est un simple bloc. Renvoie la normale du
-- visage dans le repère de la tête (nil : aucun visage repérable).
local function dressHead(rig: R15Rig.Rig): Vector3?
	local head = rig.head
	if head == nil then
		return nil
	end
	local look = CharacterRigs.Named.Marcel
	if look then
		head.Color = look.skin
	end
	if head.ClassName == "Part" and head:FindFirstChildWhichIsA("DataModelMesh") == nil then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Head
		mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
		mesh.Parent = head
	end
	local decal = head:FindFirstChildOfClass("Decal")
	if decal == nil and head:FindFirstChildOfClass("FaceControls") == nil then
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = CharacterRigs.FaceTexture
		face.Parent = head
		decal = face
	end
	if decal == nil then
		return Vector3.new(0, 0, -1) -- tête dynamique (FaceControls) : visage sur la face avant du maillage
	end
	return Vector3.FromNormalId((decal :: Decal).Face)
end

function MarcelPose.New(): Pose?
	local rig = R15Rig.NewNamed("Marcel")
	if rig == nil then
		return nil
	end
	-- Avant du visage dans le repère de la racine (pose de repos de la copie, avant tout placement).
	local turn = CFrame.identity
	local faceNormal = dressHead(rig)
	local head = rig.head
	if faceNormal and head then
		local front = rig.root.CFrame:VectorToObjectSpace(head.CFrame:VectorToWorldSpace(faceNormal))
		if front.Z > 0 then
			turn = CFrame.Angles(0, math.pi, 0)
		end
	end
	return {
		turn = turn,
		rig = rig,
		root = joint(rig, "Root"),
		waist = joint(rig, "Waist"),
		neck = joint(rig, "Neck"),
		shoulder = joint(rig, "RightShoulder"),
		elbow = joint(rig, "RightElbow"),
		wrist = joint(rig, "RightWrist"),
	}
end

-- Pieds à `position`, visage tourné vers `toward` (à plat).
function MarcelPose.Place(pose: Pose, position: Vector3, toward: Vector3)
	local direction = Vector3.new(toward.X - position.X, 0, toward.Z - position.Z)
	if direction.Magnitude < 1e-3 then
		direction = Vector3.new(0, 0, -1)
	end
	R15Rig.Place(pose.rig, CFrame.lookAt(position, position + direction) * pose.turn, false)
end

-- Repère de Part1 d'une articulation depuis celui de Part0 (formule des Motor6D).
local function through(part0: CFrame, motor: Motor6D?, transform: CFrame): CFrame
	if motor == nil then
		return part0
	end
	return part0 * motor.C0 * transform * motor.C1:Inverse()
end

function MarcelPose.Pose(pose: Pose, armDegrees: number, t: number, lookAt: Vector3, reduced: boolean): Vector3
	local breath = if reduced then 0 else math.rad(BREATH_DEGREES) * math.sin(t * BREATH_HZ * 2 * math.pi)
	-- Rig retourné (`turn`) : l'avant du corps est +Z, le bras se lève donc dans l'autre sens.
	local sign = if pose.turn == CFrame.identity then 1 else -1
	local waistT = CFrame.Angles(breath * sign, 0, 0)
	local shoulderT = CFrame.Angles(sign * math.rad(armDegrees), 0, 0)
	local elbowT = CFrame.Angles(sign * math.rad(ELBOW_BEND * math.clamp(armDegrees / 80, 0, 1)), 0, 0)
	if pose.waist then
		pose.waist.Transform = waistT
	end
	if pose.shoulder then
		pose.shoulder.Transform = shoulderT
	end
	if pose.elbow then
		pose.elbow.Transform = elbowT
	end
	local lower = through(pose.rig.root.CFrame, pose.root, CFrame.identity)
	local upper = through(lower, pose.waist, waistT)
	if pose.neck then
		local headYaw = 0
		if not reduced then
			local localTarget = (upper * pose.turn):PointToObjectSpace(lookAt)
			headYaw = math.clamp(math.atan2(-localTarget.X, -localTarget.Z), -HEAD_MAX, HEAD_MAX)
		end
		pose.neck.Transform = CFrame.Angles(0, headYaw, 0)
	end
	local arm = through(upper, pose.shoulder, shoulderT)
	local fore = through(arm, pose.elbow, elbowT)
	local hand = through(fore, pose.wrist, CFrame.identity)
	return hand.Position
end

return MarcelPose
