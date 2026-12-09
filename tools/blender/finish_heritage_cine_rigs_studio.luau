--!strict
-- finish_heritage_cine_rigs_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_cine.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu.
-- Personnages R15 de la cinématique « L'héritage d'Émile » (DEC-109) : Émile âgé, Émile jeune, l'enfant.
-- Usage (Studio Director, MET_Sandbox, Édition, APRÈS l'accord du créateur) : envoi Open Cloud de l'image
-- assets/textures/heritage_cine/MET_Cine_Characters_Color.png (type Image) et des 3 FBX (type Model), insert_asset, FinishImport :
--   FinishImport { name = "MET_Char_EmileOld_R15", folder = "Characters", x = 1.81, y = 5.6, z = 1.23, parts = 15 }
--   FinishImport { name = "MET_Char_EmileYoung_R15", folder = "Characters", x = 1.81, y = 5.51, z = 1.15, parts = 15 }
--   FinishImport { name = "MET_Char_ChildPerche_R15", folder = "Characters", x = 1.25, y = 4.21, z = 3.3, parts = 15 }
--   FinishImport { name = "MET_Char_EmileOld_R15_v2", folder = "Characters", x = 1.81, y = 5.6, z = 1.23, parts = 15 }
--   FinishImport { name = "MET_Char_EmileYoung_R15_v2", folder = "Characters", x = 1.81, y = 5.51, z = 1.15, parts = 15 }
-- puis remplir ATLAS ci-dessous, sélectionner le ou les Models rangés et coller ce fichier dans la barre de commande.
-- Pour chaque personnage : 1. les 15 MeshParts sont renommées aux noms R15 (Head, UpperTorso, ...) ; 2. atlas en
-- TextureID (couleur blanche), matière par pièce, sans collision ni requête, Massless ; 3. HumanoidRootPart invisible
-- ancrée ; 4. 15 Motor6D aux noms standard (Root, Waist, Neck, LeftShoulder, ...) + RigAttachments ; 5. Humanoid
-- (RigType R15, mise à l'échelle automatique coupée, nom et barre de vie cachés) + Animator ; 6. PrimaryPart = HRP,
-- pivot du Model AU SOL entre les pieds, face avant = -Z ; les membres ne sont PAS ancrés (les Motor6D les tiennent).
-- Contrôle : chaque articulation est calculée depuis ses DEUX pièces ; un écart > 0,08 stud signale un demi-tour ou un
-- miroir (rig non construit). Ne refait rien si un Humanoid existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté.
-- Lot v3 (2026-12-09) : Émile v2 (têtes refaites, même squelette) ajoutés par tools/blender/model_heritage_cine_v3.py ; même atlas (ATLAS ci-dessous), aucune nouvelle image.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local ATLAS = "rbxassetid://115343121218772" -- rbxassetid://<id> de MET_Cine_Characters_Color.png (à remplir après l'envoi ; vide = couleurs de la palette)

type Joint = { name: string, p0: string, p1: string, off0: Vector3, off1: Vector3 }
type Rig = { parts: { [string]: Enum.Material }, joints: { Joint }, hrpSize: Vector3, hrpOff: Vector3,
	groundOff: Vector3, hipHeight: number }
local RIGS: { [string]: Rig } = {
	MET_Char_EmileOld_R15 = {
		parts = {
			Head = Enum.Material.SmoothPlastic,
			UpperTorso = Enum.Material.Fabric,
			LowerTorso = Enum.Material.Fabric,
			LeftUpperArm = Enum.Material.Fabric,
			LeftLowerArm = Enum.Material.Fabric,
			LeftHand = Enum.Material.Leather,
			RightUpperArm = Enum.Material.Fabric,
			RightLowerArm = Enum.Material.Fabric,
			RightHand = Enum.Material.Leather,
			LeftUpperLeg = Enum.Material.Fabric,
			LeftLowerLeg = Enum.Material.Fabric,
			LeftFoot = Enum.Material.Leather,
			RightUpperLeg = Enum.Material.Fabric,
			RightLowerLeg = Enum.Material.Fabric,
			RightFoot = Enum.Material.Leather,
		},
		joints = {
			{ name = "Root", p0 = "HumanoidRootPart", p1 = "LowerTorso", off0 = Vector3.new(0.0000, 0.0000, 0.0000), off1 = Vector3.new(0.0000, -0.0714, -0.0055) },
			{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", off0 = Vector3.new(0.0000, 0.3393, -0.0055), off1 = Vector3.new(0.0000, -0.6250, -0.0107) },
			{ name = "Neck", p0 = "UpperTorso", p1 = "Head", off0 = Vector3.new(0.0000, 0.6429, -0.0107), off1 = Vector3.new(0.0000, -0.3804, 0.0268) },
			{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", off0 = Vector3.new(-0.6500, 0.4464, -0.0107), off1 = Vector3.new(0.0135, 0.4384, 0.0000) },
			{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", off0 = Vector3.new(-0.0508, -0.4723, 0.0179), off1 = Vector3.new(0.0129, 0.3347, 0.0009) },
			{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", off0 = Vector3.new(-0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0000, 0.2321, 0.0322) },
			{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", off0 = Vector3.new(0.6500, 0.4464, -0.0107), off1 = Vector3.new(-0.0135, 0.4384, 0.0000) },
			{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", off0 = Vector3.new(0.0508, -0.4723, 0.0179), off1 = Vector3.new(-0.0129, 0.3347, 0.0009) },
			{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", off0 = Vector3.new(0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0000, 0.2321, 0.0322) },
			{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", off0 = Vector3.new(-0.3143, -0.2143, -0.0055), off1 = Vector3.new(0.0714, 0.5932, -0.0143) },
			{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", off0 = Vector3.new(0.0571, -0.6747, -0.0321), off1 = Vector3.new(0.0021, 0.6225, -0.0366) },
			{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", off0 = Vector3.new(-0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
			{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", off0 = Vector3.new(0.3143, -0.2143, -0.0055), off1 = Vector3.new(-0.0714, 0.5932, -0.0143) },
			{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", off0 = Vector3.new(-0.0571, -0.6747, -0.0321), off1 = Vector3.new(-0.0021, 0.6225, -0.0366) },
			{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", off0 = Vector3.new(0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
		},
		hrpSize = Vector3.new(2.0000, 2.0000, 1.0000),
		hrpOff = Vector3.new(0.0000, -0.0714, -0.0055),
		groundOff = Vector3.new(0.0000, -3.0714, -0.0055),
		hipHeight = 2.000,
	},
	MET_Char_EmileYoung_R15 = {
		parts = {
			Head = Enum.Material.SmoothPlastic,
			UpperTorso = Enum.Material.Fabric,
			LowerTorso = Enum.Material.Fabric,
			LeftUpperArm = Enum.Material.Fabric,
			LeftLowerArm = Enum.Material.Fabric,
			LeftHand = Enum.Material.Fabric,
			RightUpperArm = Enum.Material.Fabric,
			RightLowerArm = Enum.Material.Fabric,
			RightHand = Enum.Material.Fabric,
			LeftUpperLeg = Enum.Material.Fabric,
			LeftLowerLeg = Enum.Material.Fabric,
			LeftFoot = Enum.Material.Leather,
			RightUpperLeg = Enum.Material.Fabric,
			RightLowerLeg = Enum.Material.Fabric,
			RightFoot = Enum.Material.Leather,
		},
		joints = {
			{ name = "Root", p0 = "HumanoidRootPart", p1 = "LowerTorso", off0 = Vector3.new(0.0000, 0.0000, 0.0000), off1 = Vector3.new(0.0000, -0.0357, -0.0143) },
			{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", off0 = Vector3.new(0.0000, 0.3750, -0.0143), off1 = Vector3.new(0.0000, -0.6696, 0.0000) },
			{ name = "Neck", p0 = "UpperTorso", p1 = "Head", off0 = Vector3.new(0.0000, 0.5982, 0.0000), off1 = Vector3.new(0.0000, -0.3362, -0.0011) },
			{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", off0 = Vector3.new(-0.6500, 0.4018, 0.0000), off1 = Vector3.new(0.0135, 0.4384, 0.0000) },
			{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", off0 = Vector3.new(-0.0508, -0.4723, 0.0179), off1 = Vector3.new(0.0129, 0.3347, 0.0009) },
			{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", off0 = Vector3.new(-0.0299, -0.5046, -0.0170), off1 = Vector3.new(-0.0031, 0.2946, 0.0322) },
			{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", off0 = Vector3.new(0.6500, 0.4018, 0.0000), off1 = Vector3.new(-0.0135, 0.4384, 0.0000) },
			{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", off0 = Vector3.new(0.0508, -0.4723, 0.0179), off1 = Vector3.new(-0.0129, 0.3347, 0.0009) },
			{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", off0 = Vector3.new(0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0031, 0.2946, 0.0322) },
			{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", off0 = Vector3.new(-0.3143, -0.1786, -0.0143), off1 = Vector3.new(0.0000, 0.5898, 0.0000) },
			{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", off0 = Vector3.new(-0.0143, -0.6781, -0.0179), off1 = Vector3.new(0.0021, 0.6225, -0.0366) },
			{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", off0 = Vector3.new(-0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
			{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", off0 = Vector3.new(0.3143, -0.1786, -0.0143), off1 = Vector3.new(0.0000, 0.5898, 0.0000) },
			{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", off0 = Vector3.new(0.0143, -0.6781, -0.0179), off1 = Vector3.new(-0.0021, 0.6225, -0.0366) },
			{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", off0 = Vector3.new(0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
		},
		hrpSize = Vector3.new(2.0000, 2.0000, 1.0000),
		hrpOff = Vector3.new(0.0000, -0.0357, -0.0143),
		groundOff = Vector3.new(0.0000, -3.0357, -0.0143),
		hipHeight = 2.000,
	},
	MET_Char_ChildPerche_R15 = {
		parts = {
			Head = Enum.Material.SmoothPlastic,
			UpperTorso = Enum.Material.Fabric,
			LowerTorso = Enum.Material.Fabric,
			LeftUpperArm = Enum.Material.Fabric,
			LeftLowerArm = Enum.Material.Fabric,
			LeftHand = Enum.Material.Fabric,
			RightUpperArm = Enum.Material.Fabric,
			RightLowerArm = Enum.Material.Fabric,
			RightHand = Enum.Material.Fabric,
			LeftUpperLeg = Enum.Material.Fabric,
			LeftLowerLeg = Enum.Material.Fabric,
			LeftFoot = Enum.Material.SmoothPlastic,
			RightUpperLeg = Enum.Material.Fabric,
			RightLowerLeg = Enum.Material.Fabric,
			RightFoot = Enum.Material.SmoothPlastic,
		},
		joints = {
			{ name = "Root", p0 = "HumanoidRootPart", p1 = "LowerTorso", off0 = Vector3.new(0.0000, 0.0000, 0.0000), off1 = Vector3.new(0.0000, -0.0243, -0.0097) },
			{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", off0 = Vector3.new(0.0000, 0.2550, -0.0097), off1 = Vector3.new(0.0000, -0.4189, 0.0000) },
			{ name = "Neck", p0 = "UpperTorso", p1 = "Head", off0 = Vector3.new(0.0000, 0.4432, 0.0000), off1 = Vector3.new(0.0000, -0.4026, 0.0110) },
			{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", off0 = Vector3.new(-0.4420, 0.3096, 0.0000), off1 = Vector3.new(0.0079, 0.2969, 0.0000) },
			{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", off0 = Vector3.new(-0.0358, -0.3223, 0.0121), off1 = Vector3.new(0.0082, 0.2218, 0.0001) },
			{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", off0 = Vector3.new(-0.0209, -0.3489, -0.0120), off1 = Vector3.new(0.0000, 0.2004, 0.0245) },
			{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", off0 = Vector3.new(0.4420, 0.3096, 0.0000), off1 = Vector3.new(-0.0079, 0.2969, 0.0000) },
			{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", off0 = Vector3.new(0.0358, -0.3223, 0.0121), off1 = Vector3.new(-0.0082, 0.2218, 0.0001) },
			{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", off0 = Vector3.new(0.0209, -0.3489, -0.0120), off1 = Vector3.new(0.0000, 0.2004, 0.0245) },
			{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", off0 = Vector3.new(-0.2137, -0.1214, -0.0097), off1 = Vector3.new(0.0000, 0.3974, 0.0000) },
			{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", off0 = Vector3.new(-0.0097, -0.4647, -0.0121), off1 = Vector3.new(0.0015, 0.4216, -0.0255) },
			{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", off0 = Vector3.new(-0.0034, -0.4527, 0.0110), off1 = Vector3.new(0.0000, 0.0073, 0.1700) },
			{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", off0 = Vector3.new(0.2137, -0.1214, -0.0097), off1 = Vector3.new(0.0000, 0.3974, 0.0000) },
			{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", off0 = Vector3.new(0.0097, -0.4647, -0.0121), off1 = Vector3.new(-0.0015, 0.4216, -0.0255) },
			{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", off0 = Vector3.new(0.0034, -0.4527, 0.0110), off1 = Vector3.new(0.0000, 0.0073, 0.1700) },
		},
		hrpSize = Vector3.new(1.3600, 1.3600, 0.6800),
		hrpOff = Vector3.new(0.0000, -0.0243, -0.0097),
		groundOff = Vector3.new(0.0000, -2.1536, -0.0097),
		hipHeight = 1.449,
	},
	MET_Char_EmileOld_R15_v2 = {
		parts = {
			Head = Enum.Material.SmoothPlastic,
			UpperTorso = Enum.Material.Fabric,
			LowerTorso = Enum.Material.Fabric,
			LeftUpperArm = Enum.Material.Fabric,
			LeftLowerArm = Enum.Material.Fabric,
			LeftHand = Enum.Material.Leather,
			RightUpperArm = Enum.Material.Fabric,
			RightLowerArm = Enum.Material.Fabric,
			RightHand = Enum.Material.Leather,
			LeftUpperLeg = Enum.Material.Fabric,
			LeftLowerLeg = Enum.Material.Fabric,
			LeftFoot = Enum.Material.Leather,
			RightUpperLeg = Enum.Material.Fabric,
			RightLowerLeg = Enum.Material.Fabric,
			RightFoot = Enum.Material.Leather,
		},
		joints = {
			{ name = "Root", p0 = "HumanoidRootPart", p1 = "LowerTorso", off0 = Vector3.new(0.0000, 0.0000, 0.0000), off1 = Vector3.new(0.0000, -0.0714, -0.0055) },
			{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", off0 = Vector3.new(0.0000, 0.3393, -0.0055), off1 = Vector3.new(0.0000, -0.6250, -0.0107) },
			{ name = "Neck", p0 = "UpperTorso", p1 = "Head", off0 = Vector3.new(0.0000, 0.6429, -0.0107), off1 = Vector3.new(0.0000, -0.3804, 0.0268) },
			{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", off0 = Vector3.new(-0.6500, 0.4464, -0.0107), off1 = Vector3.new(0.0135, 0.4384, 0.0000) },
			{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", off0 = Vector3.new(-0.0508, -0.4723, 0.0179), off1 = Vector3.new(0.0129, 0.3347, 0.0009) },
			{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", off0 = Vector3.new(-0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0000, 0.2321, 0.0322) },
			{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", off0 = Vector3.new(0.6500, 0.4464, -0.0107), off1 = Vector3.new(-0.0135, 0.4384, 0.0000) },
			{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", off0 = Vector3.new(0.0508, -0.4723, 0.0179), off1 = Vector3.new(-0.0129, 0.3347, 0.0009) },
			{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", off0 = Vector3.new(0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0000, 0.2321, 0.0322) },
			{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", off0 = Vector3.new(-0.3143, -0.2143, -0.0055), off1 = Vector3.new(0.0714, 0.5932, -0.0143) },
			{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", off0 = Vector3.new(0.0571, -0.6747, -0.0321), off1 = Vector3.new(0.0021, 0.6225, -0.0366) },
			{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", off0 = Vector3.new(-0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
			{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", off0 = Vector3.new(0.3143, -0.2143, -0.0055), off1 = Vector3.new(-0.0714, 0.5932, -0.0143) },
			{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", off0 = Vector3.new(-0.0571, -0.6747, -0.0321), off1 = Vector3.new(-0.0021, 0.6225, -0.0366) },
			{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", off0 = Vector3.new(0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
		},
		hrpSize = Vector3.new(2.0000, 2.0000, 1.0000),
		hrpOff = Vector3.new(0.0000, -0.0714, -0.0055),
		groundOff = Vector3.new(0.0000, -3.0714, -0.0055),
		hipHeight = 2.000,
	},
	MET_Char_EmileYoung_R15_v2 = {
		parts = {
			Head = Enum.Material.SmoothPlastic,
			UpperTorso = Enum.Material.Fabric,
			LowerTorso = Enum.Material.Fabric,
			LeftUpperArm = Enum.Material.Fabric,
			LeftLowerArm = Enum.Material.Fabric,
			LeftHand = Enum.Material.Fabric,
			RightUpperArm = Enum.Material.Fabric,
			RightLowerArm = Enum.Material.Fabric,
			RightHand = Enum.Material.Fabric,
			LeftUpperLeg = Enum.Material.Fabric,
			LeftLowerLeg = Enum.Material.Fabric,
			LeftFoot = Enum.Material.Leather,
			RightUpperLeg = Enum.Material.Fabric,
			RightLowerLeg = Enum.Material.Fabric,
			RightFoot = Enum.Material.Leather,
		},
		joints = {
			{ name = "Root", p0 = "HumanoidRootPart", p1 = "LowerTorso", off0 = Vector3.new(0.0000, 0.0000, 0.0000), off1 = Vector3.new(0.0000, -0.0357, -0.0143) },
			{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", off0 = Vector3.new(0.0000, 0.3750, -0.0143), off1 = Vector3.new(0.0000, -0.6696, 0.0000) },
			{ name = "Neck", p0 = "UpperTorso", p1 = "Head", off0 = Vector3.new(0.0000, 0.5982, 0.0000), off1 = Vector3.new(0.0000, -0.3362, -0.0011) },
			{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", off0 = Vector3.new(-0.6500, 0.4018, 0.0000), off1 = Vector3.new(0.0135, 0.4384, 0.0000) },
			{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", off0 = Vector3.new(-0.0508, -0.4723, 0.0179), off1 = Vector3.new(0.0129, 0.3347, 0.0009) },
			{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", off0 = Vector3.new(-0.0299, -0.5046, -0.0170), off1 = Vector3.new(-0.0031, 0.2946, 0.0322) },
			{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", off0 = Vector3.new(0.6500, 0.4018, 0.0000), off1 = Vector3.new(-0.0135, 0.4384, 0.0000) },
			{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", off0 = Vector3.new(0.0508, -0.4723, 0.0179), off1 = Vector3.new(-0.0129, 0.3347, 0.0009) },
			{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", off0 = Vector3.new(0.0299, -0.5046, -0.0170), off1 = Vector3.new(0.0031, 0.2946, 0.0322) },
			{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", off0 = Vector3.new(-0.3143, -0.1786, -0.0143), off1 = Vector3.new(0.0000, 0.5898, 0.0000) },
			{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", off0 = Vector3.new(-0.0143, -0.6781, -0.0179), off1 = Vector3.new(0.0021, 0.6225, -0.0366) },
			{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", off0 = Vector3.new(-0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
			{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", off0 = Vector3.new(0.3143, -0.1786, -0.0143), off1 = Vector3.new(0.0000, 0.5898, 0.0000) },
			{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", off0 = Vector3.new(0.0143, -0.6781, -0.0179), off1 = Vector3.new(-0.0021, 0.6225, -0.0366) },
			{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", off0 = Vector3.new(0.0050, -0.6632, 0.0170), off1 = Vector3.new(0.0000, 0.0179, 0.2589) },
		},
		hrpSize = Vector3.new(2.0000, 2.0000, 1.0000),
		hrpOff = Vector3.new(0.0000, -0.0357, -0.0143),
		groundOff = Vector3.new(0.0000, -3.0357, -0.0143),
		hipHeight = 2.000,
	},
}

local function attach(part: BasePart, name: string, cf: CFrame)
	if part:FindFirstChild(name) then
		return
	end
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = part
end

local recording = ChangeHistoryService:TryBeginRecording("MET : rigs R15 de la cinématique L'héritage d'Émile")
local done = 0
for _, root in Selection:Get() do
	local rig = RIGS[root.Name]
	if not (root:IsA("Model") and rig) then
		warn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	if model:FindFirstChildOfClass("Humanoid") then
		warn(`[MET] {model.Name} : Humanoid déjà présent, rien refait`)
		continue
	end
	-- 1. pièces R15 : <Modèle>_<Pièce>_<Clé> -> <Pièce>
	local parts: { [string]: BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local piece = string.match(d.Name, "^" .. model.Name .. "_(%a+)_%a+$") or d.Name
			if rig.parts[piece] then
				d.Name = piece
				parts[piece] = d
			end
		end
	end
	local missing = {}
	for piece in rig.parts do
		if not parts[piece] then
			table.insert(missing, piece)
		end
	end
	if #missing > 0 then
		warn(`[MET] {model.Name} : pièces R15 absentes : {table.concat(missing, ", ")} (rig non construit)`)
		continue
	end
	-- 2. apparence et physique des membres
	for piece, part in parts do
		local mp = part :: MeshPart
		mp.Material = rig.parts[piece]
		if ATLAS ~= "" then
			mp.TextureID = ATLAS
			mp.Color = Color3.new(1, 1, 1)
		end
		mp.CanCollide = false
		mp.CanQuery = false
		mp.CanTouch = false
		mp.Massless = true
		mp.CastShadow = true
	end
	-- 3. articulations calculées depuis les deux pièces (contrôle d'orientation)
	local rot = model:GetPivot().Rotation
	local lt = parts.LowerTorso
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = rig.hrpSize
	hrp.CFrame = CFrame.new(lt.Position + rot * rig.hrpOff) * rot
	hrp.Transparency = 1
	hrp.Anchored = true
	hrp.CanCollide = false
	hrp.CanQuery = false
	hrp.CanTouch = false
	hrp.CastShadow = false
	parts.HumanoidRootPart = hrp
	local worst = 0
	local plan = {}
	for _, j in rig.joints do
		local a = parts[j.p0].Position + rot * j.off0
		local b = parts[j.p1].Position + rot * j.off1
		worst = math.max(worst, (a - b).Magnitude)
		table.insert(plan, { j = j, at = CFrame.new((a + b) / 2) * rot })
	end
	if worst > 0.08 then
		hrp:Destroy()
		warn(`[MET] {model.Name} : écart d'articulation {math.floor(worst * 1000) / 1000} stud > 0,08 : demi-tour ou miroir ? rig non construit (CONTRÔLE VISUEL)`)
		continue
	end
	hrp.Parent = model
	for _, step in plan do
		local j, at = step.j, step.at
		local p0, p1 = parts[j.p0], parts[j.p1]
		local m = Instance.new("Motor6D")
		m.Name = j.name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = p0.CFrame:ToObjectSpace(at)
		m.C1 = p1.CFrame:ToObjectSpace(at)
		m.Parent = p1
		attach(p0, j.name .. "RigAttachment", m.C0)
		attach(p1, j.name .. "RigAttachment", m.C1)
	end
	-- 4. Humanoid R15 + Animator (éditeur d'animation de Studio, Props.Animate)
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.AutomaticScalingEnabled = false
	hum.HipHeight = rig.hipHeight
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.Parent = model
	Instance.new("Animator").Parent = hum
	-- 5. pivot au sol entre les pieds ; membres libres (tenus par les Motor6D), racine ancrée
	model.PrimaryPart = hrp
	hrp.PivotOffset = hrp.CFrame:ToObjectSpace(CFrame.new(lt.Position + rot * rig.groundOff) * rot)
	for _, part in parts do
		if part ~= hrp then
			part.Anchored = false
		end
	end
	model:SetAttribute("MET_Rig", "R15")
	done += 1
	print(`[MET] {model.Name} : rig R15 construit, 15 Motor6D, écart max {math.floor(worst * 1000) / 1000} stud, texture {if ATLAS ~= "" then "oui" else "NON (ATLAS vide)"}`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] rigs R15 L'héritage d'Émile : {done} personnage(s) finis`)
