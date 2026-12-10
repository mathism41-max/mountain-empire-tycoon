--!strict
-- MarcelPose : Marcel en vrai personnage R15 pour l'ouverture (plan 5, il tend la lettre de Steve) : copie locale du gabarit nommé, bras droit levé, tête tournée vers le joueur, souffle léger, position de la main. Propriétaire : lead-luau-developer.
--
-- Play du Studio Director (2026-12-10) : le personnage de la lettre était en blocs (modèle P7) alors que les visiteurs
-- sont de vrais R15 (DEC-114, DEC-115). Gabarit : Config/CharacterRigs.Named.Marcel (serveur : CharacterRigService ;
-- client : Characters/R15Rig.NewNamed). Aucune animation jouée sur ce rig : la pose est écrite à la main dans les
-- Motor6D.Transform (l'Animator n'écrit rien sans piste), donc rien ne l'écrase. La main est calculée par la chaîne
-- des articulations (C0 · Transform · C1⁻¹), sans dépendre de la mise à jour des pièces par le moteur.
-- « Réduire les mouvements » : ni souffle ni tête qui suit (bras seulement, c'est le geste du plan).
--
-- API :
--   MarcelPose.New(): Pose?                                   -- nil si le gabarit Named_Marcel manque
--   MarcelPose.Pose(pose, armDegrees, t, lookAt, reduced): Vector3  -- applique la pose, renvoie la main droite

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

export type Pose = {
	rig: R15Rig.Rig,
	root: Motor6D?, -- HumanoidRootPart -> LowerTorso
	waist: Motor6D?, -- LowerTorso -> UpperTorso
	neck: Motor6D?, -- UpperTorso -> Head
	shoulder: Motor6D?, -- UpperTorso -> RightUpperArm
	elbow: Motor6D?, -- RightUpperArm -> RightLowerArm
	wrist: Motor6D?, -- RightLowerArm -> RightHand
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

function MarcelPose.New(): Pose?
	local rig = R15Rig.NewNamed("Marcel")
	if rig == nil then
		return nil
	end
	return {
		rig = rig,
		root = joint(rig, "Root"),
		waist = joint(rig, "Waist"),
		neck = joint(rig, "Neck"),
		shoulder = joint(rig, "RightShoulder"),
		elbow = joint(rig, "RightElbow"),
		wrist = joint(rig, "RightWrist"),
	}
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
	local waistT = CFrame.Angles(breath, 0, 0)
	local shoulderT = CFrame.Angles(math.rad(armDegrees), 0, 0)
	local elbowT = CFrame.Angles(math.rad(ELBOW_BEND * math.clamp(armDegrees / 80, 0, 1)), 0, 0)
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
			local localTarget = upper:PointToObjectSpace(lookAt)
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
