--!strict
-- finish_chalet_arbre_studio.luau : GÉNÉRÉ par tools/blender/model_chalet_arbre.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- chalet dans l'arbre
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_TreeChalet_A_Tree", folder = "TreeChalet", x = 47, y = 58.07, z = 47, parts = 9, groundOffset = -2 }
--   FinishImport { name = "MET_TreeChalet_A_Cabin_Light", folder = "TreeChalet", x = 47, y = 58, z = 47, parts = 7, groundOffset = -2 }
--   FinishImport { name = "MET_TreeChalet_A_Cabin_Dark", folder = "TreeChalet", x = 47, y = 58, z = 47, parts = 6, groundOffset = -2 }
--   FinishImport { name = "MET_TreeChalet_B_Tree", folder = "TreeChalet", x = 47, y = 66.07, z = 47, parts = 9, groundOffset = -2 }
--   FinishImport { name = "MET_TreeChalet_B_Cabin_Light", folder = "TreeChalet", x = 47, y = 66, z = 47, parts = 7, groundOffset = -2 }
--   FinishImport { name = "MET_TreeChalet_B_Cabin_Dark", folder = "TreeChalet", x = 47, y = 66, z = 47, parts = 6, groundOffset = -2 }
-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre
-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;
-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (table EXTRA) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`
-- au pivot avec les Attachments nommés pour le code ; 7. état par défaut (groupes cachés, vitres éteintes), attributs.
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall, 1 image = 2.33 m
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02, 1 image = 1.5 m
}
-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Cream = { color = "E6DCC3", material = Enum.Material.SmoothPlastic },
	Ice = { color = "B4D7EC", material = Enum.Material.Ice },
	Rope = { color = "9C8560", material = Enum.Material.Fabric },
	PaintBlue = { color = "2F6FD6", material = Enum.Material.Wood },
	Water = { color = "3E8DAE", material = Enum.Material.Glass },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_TreeChalet_A_Tree = {
		colliders = {
			{ name = "LandRail_1", cf = CFrame.new(1.3542, 4.3, -8.7787, 0.9917, 0, -0.1288, 0, 1, 0, 0.1288, 0, 0.9917), size = Vector3.new(0.400, 3.800, 2.566) },
			{ name = "LandRail_2", cf = CFrame.new(2.6287, 2.6169, -12.5424, 0.9135, 0.2484, -0.322, 0, 0.7918, 0.6108, 0.4067, -0.558, 0.7233), size = Vector3.new(0.400, 3.800, 4.420) },
			{ name = "LandRail_3", cf = CFrame.new(7.5619, 2.6169, -10.3461, 0.9135, 0.2484, -0.322, 0, 0.7918, 0.6108, 0.4067, -0.558, 0.7233), size = Vector3.new(0.400, 3.800, 4.420) },
			{ name = "LandRail_4", cf = CFrame.new(5.6689, 4.3, -6.8382, 0.7919, 0, -0.6107, 0, 1, 0, 0.6107, 0, 0.7919), size = Vector3.new(0.400, 3.800, 2.567) },
			{ name = "Landing", cf = CFrame.new(2.7658, 2.2, -6.2121, 0.9135, 0, -0.4067, 0, 1, 0, 0.4067, 0, 0.9135), size = Vector3.new(5.800, 1.000, 6.600) },
			{ name = "Steps", cf = CFrame.new(4.8625, 0.9142, -10.9213, -0.9135, 0.1994, 0.3545, 0, 0.8716, -0.4903, -0.4067, -0.4479, -0.7962), size = Vector3.new(5.400, 1.000, 5.507) },
			{ name = "Ramp_1", cf = CFrame.new(3.2596, 2.9587, -4.5217, -0.5189, -0.3667, -0.7722, 0, 0.9033, -0.429, 0.8549, -0.2226, -0.4687), size = Vector3.new(4.300, 1.000, 3.312) },
			{ name = "RailOut_1", cf = CFrame.new(3.4691, 4.8136, -6.7323, -0.5189, -0.2819, -0.8071, 0, 0.9441, -0.3297, 0.8549, -0.1711, -0.4898), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "Ramp_2", cf = CFrame.new(4.7773, 4.0577, -2.846, -0.8387, -0.2336, -0.4919, 0, 0.9033, -0.429, 0.5446, -0.3598, -0.7576), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_2", cf = CFrame.new(6.0494, 6.0199, -4.5566, -0.8387, -0.1796, -0.5141, 0, 0.9441, -0.3297, 0.5446, -0.2765, -0.7918), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "Ramp_3", cf = CFrame.new(5.5394, 5.264, -0.4879, -0.992, -0.0541, -0.1139, 0, 0.9033, -0.429, 0.1261, -0.4255, -0.8961), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_3", cf = CFrame.new(7.4283, 7.2261, -1.476, -0.992, -0.0416, -0.119, 0, 0.9441, -0.3297, 0.1261, -0.3271, -0.9365), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_3", cf = CFrame.new(3.4097, 7.0008, -1.3941, -0.992, -0.0751, -0.1013, 0, 0.8032, -0.5957, 0.1261, -0.5909, -0.7968), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_4", cf = CFrame.new(5.2013, 6.4702, 1.9671, -0.9483, 0.1362, 0.2867, 0, 0.9033, -0.429, -0.3174, -0.4068, -0.8566), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_4", cf = CFrame.new(7.3319, 8.4324, 1.8978, -0.9483, 0.1047, 0.2997, 0, 0.9441, -0.3297, -0.3174, -0.3127, -0.8953), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_4", cf = CFrame.new(3.6767, 8.2071, 0.2256, -0.9483, 0.1891, 0.255, 0, 0.8032, -0.5957, -0.3174, -0.5649, -0.7617), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_5", cf = CFrame.new(3.8302, 7.6765, 4.0314, -0.7162, 0.2994, 0.6304, 0, 0.9033, -0.429, -0.6979, -0.3072, -0.647), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_5", cf = CFrame.new(5.7794, 9.6386, 4.8946, -0.7162, 0.2301, 0.6588, 0, 0.9441, -0.3297, -0.6979, -0.2362, -0.6762), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_5", cf = CFrame.new(3.2136, 9.4133, 1.8006, -0.7162, 0.4157, 0.5606, 0, 0.8032, -0.5957, -0.6979, -0.4266, -0.5753), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_6", cf = CFrame.new(1.6984, 8.8827, 5.2951, -0.3419, 0.4031, 0.8489, 0, 0.9033, -0.429, -0.9397, -0.1467, -0.3089), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_6", cf = CFrame.new(3.079, 10.8449, 6.9194, -0.3419, 0.3099, 0.8872, 0, 0.9441, -0.3297, -0.9397, -0.1127, -0.3228), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_6", cf = CFrame.new(2.1122, 10.6196, 3.0179, -0.3419, 0.5598, 0.7548, 0, 0.8032, -0.5957, -0.9397, -0.2037, -0.2746), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_7", cf = CFrame.new(-0.7707, 10.089, 5.5072, 0.1003, 0.4268, 0.8988, 0, 0.9033, -0.429, -0.995, 0.043, 0.0906), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_7", cf = CFrame.new(-0.2328, 12.0511, 7.57, 0.1003, 0.3281, 0.9393, 0, 0.9441, -0.3297, -0.995, 0.0331, 0.0947), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_7", cf = CFrame.new(0.5914, 11.8258, 3.6359, 0.1003, 0.5927, 0.7992, 0, 0.8032, -0.5957, -0.995, 0.0597, 0.0806), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_8", cf = CFrame.new(-3.0867, 11.2952, 4.6255, 0.5226, 0.3657, 0.7702, 0, 0.9033, -0.429, -0.8526, 0.2242, 0.4721), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_8", cf = CFrame.new(-3.4984, 13.2574, 6.7171, 0.5226, 0.2811, 0.8049, 0, 0.9441, -0.3297, -0.8526, 0.1723, 0.4934), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_8", cf = CFrame.new(-1.0469, 13.0321, 3.5318, 0.5226, 0.5078, 0.6848, 0, 0.8032, -0.5957, -0.8526, 0.3113, 0.4198), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_9", cf = CFrame.new(-4.7897, 12.5015, 2.8251, 0.8411, 0.232, 0.4886, 0, 0.9033, -0.429, -0.5409, 0.3608, 0.7598), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_9", cf = CFrame.new(-6.0693, 14.4636, 4.5302, 0.8411, 0.1783, 0.5106, 0, 0.9441, -0.3297, -0.5409, 0.2773, 0.7941), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_9", cf = CFrame.new(-2.4773, 14.2383, 2.7262, 0.8411, 0.3222, 0.4345, 0, 0.8032, -0.5957, -0.5409, 0.501, 0.6756), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_10", cf = CFrame.new(-5.5415, 13.7077, 0.4637, 0.9926, 0.0522, 0.11, 0, 0.9033, -0.429, -0.1218, 0.4258, 0.8966), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_10", cf = CFrame.new(-7.4347, 15.6699, 1.4436, 0.9926, 0.0401, 0.115, 0, 0.9441, -0.3297, -0.1218, 0.3273, 0.9371), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_10", cf = CFrame.new(-3.4157, 15.4446, 1.3792, 0.9926, 0.0725, 0.0978, 0, 0.8032, -0.5957, -0.1218, 0.5912, 0.7973), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_11", cf = CFrame.new(-5.1927, 14.914, -1.9898, 0.9469, -0.1379, -0.2905, 0, 0.9033, -0.429, 0.3215, 0.4062, 0.8554), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_11", cf = CFrame.new(-7.3236, 16.8762, -1.9297, 0.9469, -0.106, -0.3036, 0, 0.9441, -0.3297, 0.3215, 0.3122, 0.8939), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_11", cf = CFrame.new(-3.6757, 16.6508, -0.2417, 0.9469, -0.1915, -0.2583, 0, 0.8032, -0.5957, 0.3215, 0.564, 0.7606), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_12", cf = CFrame.new(-3.8126, 16.1202, -4.0481, 0.7132, -0.3007, -0.6332, 0, 0.9033, -0.429, 0.701, 0.3059, 0.6442), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_12", cf = CFrame.new(-5.758, 18.0824, -4.9198, 0.7132, -0.2311, -0.6618, 0, 0.9441, -0.3297, 0.701, 0.2352, 0.6733), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_12", cf = CFrame.new(-3.2057, 17.8571, -1.8146, 0.7132, -0.4175, -0.5631, 0, 0.8032, -0.5957, 0.701, 0.4248, 0.5729), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_13", cf = CFrame.new(-1.6753, 17.3265, -5.3025, 0.3378, -0.4037, -0.8502, 0, 0.9033, -0.429, 0.9412, 0.1449, 0.3052), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_13", cf = CFrame.new(-3.0488, 19.2887, -6.9328, 0.3378, -0.3103, -0.8886, 0, 0.9441, -0.3297, 0.9412, 0.1114, 0.3189), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_13", cf = CFrame.new(-2.0991, 19.0633, -3.0271, 0.3378, -0.5606, -0.756, 0, 0.8032, -0.5957, 0.9412, 0.2012, 0.2713), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_14", cf = CFrame.new(0.7947, 18.5327, -5.5038, -0.1046, -0.4266, -0.8984, 0, 0.9033, -0.429, 0.9945, -0.0449, -0.0945), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_14", cf = CFrame.new(0.2658, 20.4949, -7.5689, -0.1046, -0.3279, -0.9389, 0, 0.9441, -0.3297, 0.9945, -0.0345, -0.0988), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_14", cf = CFrame.new(-0.5755, 20.2696, -3.6384, -0.1046, -0.5924, -0.7988, 0, 0.8032, -0.5957, 0.9945, -0.0623, -0.084), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_15", cf = CFrame.new(3.1069, 19.739, -4.612, -0.5263, -0.3647, -0.7681, 0, 0.9033, -0.429, 0.8503, -0.2258, -0.4754), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_15", cf = CFrame.new(3.5277, 21.7011, -6.7018, -0.5263, -0.2804, -0.8027, 0, 0.9441, -0.3297, 0.8503, -0.1735, -0.4969), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_15", cf = CFrame.new(1.0623, 21.4758, -3.5272, -0.5263, -0.5065, -0.683, 0, 0.8032, -0.5957, 0.8503, -0.3135, -0.4227), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_16", cf = CFrame.new(4.6807, 20.838, -2.9947, -0.8434, -0.2304, -0.4853, 0, 0.9033, -0.429, 0.5372, -0.3618, -0.7619), size = Vector3.new(4.300, 1.000, 3.312) },
			{ name = "RailOut_16", cf = CFrame.new(6.089, 22.9074, -4.5037, -0.8434, -0.1771, -0.5072, 0, 0.9441, -0.3297, 0.5372, -0.2781, -0.7963), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_16", cf = CFrame.new(2.4892, 22.6821, -2.7154, -0.8434, -0.32, -0.4315, 0, 0.8032, -0.5957, 0.5372, -0.5024, -0.6775), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Arrival", cf = CFrame.new(5.1239, 21.5, -0.7449, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(5.700, 1.000, 3.007) },
			{ name = "ArrivalRail_1", cf = CFrame.new(0.6882, 23.6, -2.1413, 0.306, 0, 0.952, 0, 1, 0, -0.952, 0, 0.306), size = Vector3.new(0.400, 3.800, 5.876) },
			{ name = "ArrivalRail_2", cf = CFrame.new(-2.2467, 23.6, -0.1056, -0.9989, 0, 0.0469, 0, 1, 0, -0.0469, 0, -0.9989), size = Vector3.new(0.400, 3.800, 5.876) },
			{ name = "ArrivalRail_3", cf = CFrame.new(0.4844, 23.6, 2.1964, 0.2154, 0, -0.9765, 0, 1, 0, 0.9765, 0, 0.2154), size = Vector3.new(0.400, 3.800, 5.876) },
			{ name = "Balcony_1", cf = CFrame.new(8.0964, 23.6, 14.7432, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(0.400, 3.800, 22.900) },
			{ name = "Balcony_2", cf = CFrame.new(11.6091, 23.6, 2.0632, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(0.400, 3.800, 12.964) },
			{ name = "Balcony_3", cf = CFrame.new(2.0151, 23.6, 4.561, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(0.400, 3.800, 5.700) },
			{ name = "Balcony_4", cf = CFrame.new(3.6487, 23.6, 2.1643, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(0.400, 3.800, 1.079) },
			{ name = "Balcony_5", cf = CFrame.new(-4.0305, 23.6, 2.5456, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(0.400, 3.800, 11.400) },
			{ name = "Balcony_6", cf = CFrame.new(-12.1269, 23.6, 2.5809, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(0.400, 3.800, 11.500) },
			{ name = "Balcony_7", cf = CFrame.new(-8.0964, 23.6, 14.7432, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(0.400, 3.800, 22.900) },
			{ name = "Deck_1", cf = CFrame.new(4.0305, 21.5, 10.6773, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(23.400, 1.000, 12.000) },
			{ name = "Deck_2", cf = CFrame.new(-8.2731, 21.5, 6.4347, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(11.400, 1.000, 12.000) },
			{ name = "Trunk_1", cf = CFrame.new(0, 7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 14.000, 5.000) },
			{ name = "Trunk_1b", cf = CFrame.new(0, 7, 0, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(5.000, 14.000, 5.000) },
			{ name = "Trunk_2", cf = CFrame.new(0, 22.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 17.000, 4.400) },
			{ name = "Trunk_2b", cf = CFrame.new(0, 22.5, 0, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(4.400, 17.000, 4.400) },
			{ name = "LampPost", cf = CFrame.new(8.9, 4, -9.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 8.000, 0.700) },
			{ name = "Bench", cf = CFrame.new(-6.5743, 0.875, -9.9295, 0.9397, 0, 0.342, 0, 1, 0, -0.342, 0, 0.9397), size = Vector3.new(4.200, 1.750, 1.350) },
			{ name = "SkiRack", cf = CFrame.new(-10.6, 1.7, -5.2, 0.8192, 0, 0.5736, 0, 1, 0, -0.5736, 0, 0.8192), size = Vector3.new(4.000, 3.400, 1.800) },
			{ name = "Stump", cf = CFrame.new(-9.8, 0.7, 1.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 1.400, 2.200) },
		},
		markers = {
			CrownSnow = CFrame.new(0, 33, 0),
			StairBottom = CFrame.lookAt(Vector3.new(6.101, 0, -13.7032), Vector3.new(5.6943, 0, -12.7896)),
			StairTop = CFrame.lookAt(Vector3.new(5.6861, 22, -0.3976), Vector3.new(5.6861, 22, 0.6024)),
			Lights_1 = CFrame.new(7.0642, 5.875, -8.9104),
			Lights_2 = CFrame.new(16.1927, 26.2, 6.6468),
			Platform = CFrame.lookAt(Vector3.new(4.6669, 22, 3.2527), Vector3.new(4.6669, 22, 2.2527)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_TreeChalet_A_Cabin_Light = {
		colliders = {
			{ name = "A1N_1", cf = CFrame.new(6.7175, 25.8, 13.3643, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(19.000, 7.600, 1.000) },
			{ name = "A1E_1", cf = CFrame.new(10.9602, 25.8, 4.1719, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A1W_1", cf = CFrame.new(-2.4749, 25.8, 17.607, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A1S_1", cf = CFrame.new(-4.6316, 25.8, 14.8139, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(0.900, 7.600, 1.000) },
			{ name = "A1S_2", cf = CFrame.new(2.1213, 25.8, 8.061, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(7.800, 7.600, 1.000) },
			{ name = "A1S_3", cf = CFrame.new(7.7428, 25.8, 2.4395, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(2.100, 7.600, 1.000) },
			{ name = "A1S_L3", cf = CFrame.new(-2.4749, 29.1, 12.6572, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(5.200, 1.000, 1.000) },
			{ name = "A1S_L3", cf = CFrame.new(5.9397, 29.1, 4.2426, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(3.000, 1.000, 1.000) },
			{ name = "A1Roof_S", cf = CFrame.new(2.434, 30.9706, 9.0808, -0.7071, -0.4353, -0.5572, 0, 0.788, -0.6157, 0.7071, -0.4353, -0.5572), size = Vector3.new(21.000, 1.200, 5.711) },
			{ name = "A1Roof_N", cf = CFrame.new(6.0513, 30.9706, 12.6981, -0.7071, 0.4353, -0.5572, 0, 0.788, 0.6157, 0.7071, 0.4353, -0.5572), size = Vector3.new(21.000, 1.200, 5.711) },
			{ name = "A2N_1", cf = CFrame.new(-4.2426, 25.8, 5.9397, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(12.000, 7.600, 1.000) },
			{ name = "A2S_1", cf = CFrame.new(-9.1924, 25.8, 10.8894, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(12.000, 7.600, 1.000) },
			{ name = "A2E_1", cf = CFrame.new(-10.9602, 25.8, 4.1719, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A2Roof_S", cf = CFrame.new(-6.9352, 30.9706, 11.8142, 0.7071, -0.4353, -0.5572, 0, 0.788, -0.6157, 0.7071, 0.4353, 0.5572), size = Vector3.new(18.500, 1.200, 5.711) },
			{ name = "A2Roof_N", cf = CFrame.new(-3.3179, 30.9706, 8.1969, 0.7071, 0.4353, -0.5572, 0, 0.788, 0.6157, 0.7071, -0.4353, 0.5572), size = Vector3.new(18.500, 1.200, 5.711) },
			{ name = "Hearth", cf = CFrame.new(-6.0104, 23.6, 12.5158, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 3.200, 2.000) },
			{ name = "Chest", cf = CFrame.new(3.8891, 23, 14.2128, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(3.000, 2.000, 1.700) },
			{ name = "Table", cf = CFrame.new(9.1924, 23.3, 6.7882, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(2.800, 2.600, 1.800) },
			{ name = "Firewood", cf = CFrame.new(-4.3134, 23, 4.5962, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.000, 2.400) },
		},
		markers = {
			Smoke_1 = CFrame.new(-5.3033, 35.5345, 11.8087),
			Chest = CFrame.lookAt(Vector3.new(2.5456, 23.3, 12.8693), Vector3.new(1.8385, 23.3, 12.1622)),
			Cocoa = CFrame.lookAt(Vector3.new(8.9095, 25.2, 7.0711), Vector3.new(8.2024, 25.2, 6.364)),
			Lights_3 = CFrame.new(7.0004, 26.775, 1.9092),
			Lights_4 = CFrame.new(8.4853, 27.35, 0.9192),
			Spawn = CFrame.lookAt(Vector3.new(5.1619, 22, 2.8991), Vector3.new(5.1619, 22, 1.8991)),
			Door = CFrame.lookAt(Vector3.new(5.3033, 22, 3.6062), Vector3.new(4.5962, 22, 2.8991)),
			InsideZone = CFrame.lookAt(Vector3.new(4.2426, 25.8, 10.8894), Vector3.new(4.9497, 25.8, 10.1823)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
			Variant = "Light",
			InsideSize = Vector3.new(17.80, 7.40, 5.80),
		},
	},
	MET_TreeChalet_A_Cabin_Dark = {
		colliders = {
			{ name = "A1N_1", cf = CFrame.new(6.7175, 25.8, 13.3643, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(19.000, 7.600, 1.000) },
			{ name = "A1E_1", cf = CFrame.new(10.9602, 25.8, 4.1719, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A1W_1", cf = CFrame.new(-2.4749, 25.8, 17.607, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A1S_1", cf = CFrame.new(-4.6316, 25.8, 14.8139, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(0.900, 7.600, 1.000) },
			{ name = "A1S_2", cf = CFrame.new(2.1213, 25.8, 8.061, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(7.800, 7.600, 1.000) },
			{ name = "A1S_3", cf = CFrame.new(7.7428, 25.8, 2.4395, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(2.100, 7.600, 1.000) },
			{ name = "A1S_L3", cf = CFrame.new(-2.4749, 29.1, 12.6572, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(5.200, 1.000, 1.000) },
			{ name = "A1S_L3", cf = CFrame.new(5.9397, 29.1, 4.2426, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(3.000, 1.000, 1.000) },
			{ name = "A1Roof_S", cf = CFrame.new(2.434, 30.9706, 9.0808, -0.7071, -0.4353, -0.5572, 0, 0.788, -0.6157, 0.7071, -0.4353, -0.5572), size = Vector3.new(21.000, 1.200, 5.711) },
			{ name = "A1Roof_N", cf = CFrame.new(6.0513, 30.9706, 12.6981, -0.7071, 0.4353, -0.5572, 0, 0.788, 0.6157, 0.7071, 0.4353, -0.5572), size = Vector3.new(21.000, 1.200, 5.711) },
			{ name = "A2N_1", cf = CFrame.new(-4.2426, 25.8, 5.9397, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(12.000, 7.600, 1.000) },
			{ name = "A2S_1", cf = CFrame.new(-9.1924, 25.8, 10.8894, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(12.000, 7.600, 1.000) },
			{ name = "A2E_1", cf = CFrame.new(-10.9602, 25.8, 4.1719, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(1.000, 7.600, 7.000) },
			{ name = "A2Roof_S", cf = CFrame.new(-6.9352, 30.9706, 11.8142, 0.7071, -0.4353, -0.5572, 0, 0.788, -0.6157, 0.7071, 0.4353, 0.5572), size = Vector3.new(18.500, 1.200, 5.711) },
			{ name = "A2Roof_N", cf = CFrame.new(-3.3179, 30.9706, 8.1969, 0.7071, 0.4353, -0.5572, 0, 0.788, 0.6157, 0.7071, -0.4353, 0.5572), size = Vector3.new(18.500, 1.200, 5.711) },
			{ name = "Hearth", cf = CFrame.new(-6.0104, 23.6, 12.5158, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 3.200, 2.000) },
			{ name = "Chest", cf = CFrame.new(3.8891, 23, 14.2128, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(3.000, 2.000, 1.700) },
			{ name = "Table", cf = CFrame.new(9.1924, 23.3, 6.7882, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(2.800, 2.600, 1.800) },
			{ name = "Firewood", cf = CFrame.new(-4.3134, 23, 4.5962, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.000, 2.400) },
		},
		markers = {
			Smoke_1 = CFrame.new(-5.3033, 35.5345, 11.8087),
			Chest = CFrame.lookAt(Vector3.new(2.5456, 23.3, 12.8693), Vector3.new(1.8385, 23.3, 12.1622)),
			Cocoa = CFrame.lookAt(Vector3.new(8.9095, 25.2, 7.0711), Vector3.new(8.2024, 25.2, 6.364)),
			Lights_3 = CFrame.new(7.0004, 26.775, 1.9092),
			Lights_4 = CFrame.new(8.4853, 27.35, 0.9192),
			Spawn = CFrame.lookAt(Vector3.new(5.1619, 22, 2.8991), Vector3.new(5.1619, 22, 1.8991)),
			Door = CFrame.lookAt(Vector3.new(5.3033, 22, 3.6062), Vector3.new(4.5962, 22, 2.8991)),
			InsideZone = CFrame.lookAt(Vector3.new(4.2426, 25.8, 10.8894), Vector3.new(4.9497, 25.8, 10.1823)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
			Variant = "Dark",
			InsideSize = Vector3.new(17.80, 7.40, 5.80),
		},
	},
	MET_TreeChalet_B_Tree = {
		colliders = {
			{ name = "LandRail_1", cf = CFrame.new(1.3542, 4.3, -8.7787, 0.9917, 0, -0.1288, 0, 1, 0, 0.1288, 0, 0.9917), size = Vector3.new(0.400, 3.800, 2.566) },
			{ name = "LandRail_2", cf = CFrame.new(2.6287, 2.6169, -12.5424, 0.9135, 0.2484, -0.322, 0, 0.7918, 0.6108, 0.4067, -0.558, 0.7233), size = Vector3.new(0.400, 3.800, 4.420) },
			{ name = "LandRail_3", cf = CFrame.new(7.5619, 2.6169, -10.3461, 0.9135, 0.2484, -0.322, 0, 0.7918, 0.6108, 0.4067, -0.558, 0.7233), size = Vector3.new(0.400, 3.800, 4.420) },
			{ name = "LandRail_4", cf = CFrame.new(5.6689, 4.3, -6.8382, 0.7919, 0, -0.6107, 0, 1, 0, 0.6107, 0, 0.7919), size = Vector3.new(0.400, 3.800, 2.567) },
			{ name = "Landing", cf = CFrame.new(2.7658, 2.2, -6.2121, 0.9135, 0, -0.4067, 0, 1, 0, 0.4067, 0, 0.9135), size = Vector3.new(5.800, 1.000, 6.600) },
			{ name = "Steps", cf = CFrame.new(4.8625, 0.9142, -10.9213, -0.9135, 0.1994, 0.3545, 0, 0.8716, -0.4903, -0.4067, -0.4479, -0.7962), size = Vector3.new(5.400, 1.000, 5.507) },
			{ name = "Ramp_1", cf = CFrame.new(3.2596, 2.9587, -4.5217, -0.5189, -0.3667, -0.7722, 0, 0.9033, -0.429, 0.8549, -0.2226, -0.4687), size = Vector3.new(4.300, 1.000, 3.312) },
			{ name = "RailOut_1", cf = CFrame.new(3.4691, 4.8136, -6.7323, -0.5189, -0.2819, -0.8071, 0, 0.9441, -0.3297, 0.8549, -0.1711, -0.4898), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "Ramp_2", cf = CFrame.new(4.7773, 4.0577, -2.846, -0.8387, -0.2336, -0.4919, 0, 0.9033, -0.429, 0.5446, -0.3598, -0.7576), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_2", cf = CFrame.new(6.0494, 6.0199, -4.5566, -0.8387, -0.1796, -0.5141, 0, 0.9441, -0.3297, 0.5446, -0.2765, -0.7918), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "Ramp_3", cf = CFrame.new(5.5394, 5.264, -0.4879, -0.992, -0.0541, -0.1139, 0, 0.9033, -0.429, 0.1261, -0.4255, -0.8961), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_3", cf = CFrame.new(7.4283, 7.2261, -1.476, -0.992, -0.0416, -0.119, 0, 0.9441, -0.3297, 0.1261, -0.3271, -0.9365), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_3", cf = CFrame.new(3.4097, 7.0008, -1.3941, -0.992, -0.0751, -0.1013, 0, 0.8032, -0.5957, 0.1261, -0.5909, -0.7968), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_4", cf = CFrame.new(5.2013, 6.4702, 1.9671, -0.9483, 0.1362, 0.2867, 0, 0.9033, -0.429, -0.3174, -0.4068, -0.8566), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_4", cf = CFrame.new(7.3319, 8.4324, 1.8978, -0.9483, 0.1047, 0.2997, 0, 0.9441, -0.3297, -0.3174, -0.3127, -0.8953), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_4", cf = CFrame.new(3.6767, 8.2071, 0.2256, -0.9483, 0.1891, 0.255, 0, 0.8032, -0.5957, -0.3174, -0.5649, -0.7617), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_5", cf = CFrame.new(3.8302, 7.6765, 4.0314, -0.7162, 0.2994, 0.6304, 0, 0.9033, -0.429, -0.6979, -0.3072, -0.647), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_5", cf = CFrame.new(5.7794, 9.6386, 4.8946, -0.7162, 0.2301, 0.6588, 0, 0.9441, -0.3297, -0.6979, -0.2362, -0.6762), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_5", cf = CFrame.new(3.2136, 9.4133, 1.8006, -0.7162, 0.4157, 0.5606, 0, 0.8032, -0.5957, -0.6979, -0.4266, -0.5753), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_6", cf = CFrame.new(1.6984, 8.8827, 5.2951, -0.3419, 0.4031, 0.8489, 0, 0.9033, -0.429, -0.9397, -0.1467, -0.3089), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_6", cf = CFrame.new(3.079, 10.8449, 6.9194, -0.3419, 0.3099, 0.8872, 0, 0.9441, -0.3297, -0.9397, -0.1127, -0.3228), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_6", cf = CFrame.new(2.1122, 10.6196, 3.0179, -0.3419, 0.5598, 0.7548, 0, 0.8032, -0.5957, -0.9397, -0.2037, -0.2746), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_7", cf = CFrame.new(-0.7707, 10.089, 5.5072, 0.1003, 0.4268, 0.8988, 0, 0.9033, -0.429, -0.995, 0.043, 0.0906), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_7", cf = CFrame.new(-0.2328, 12.0511, 7.57, 0.1003, 0.3281, 0.9393, 0, 0.9441, -0.3297, -0.995, 0.0331, 0.0947), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_7", cf = CFrame.new(0.5914, 11.8258, 3.6359, 0.1003, 0.5927, 0.7992, 0, 0.8032, -0.5957, -0.995, 0.0597, 0.0806), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_8", cf = CFrame.new(-3.0867, 11.2952, 4.6255, 0.5226, 0.3657, 0.7702, 0, 0.9033, -0.429, -0.8526, 0.2242, 0.4721), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_8", cf = CFrame.new(-3.4984, 13.2574, 6.7171, 0.5226, 0.2811, 0.8049, 0, 0.9441, -0.3297, -0.8526, 0.1723, 0.4934), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_8", cf = CFrame.new(-1.0469, 13.0321, 3.5318, 0.5226, 0.5078, 0.6848, 0, 0.8032, -0.5957, -0.8526, 0.3113, 0.4198), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_9", cf = CFrame.new(-4.7897, 12.5015, 2.8251, 0.8411, 0.232, 0.4886, 0, 0.9033, -0.429, -0.5409, 0.3608, 0.7598), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_9", cf = CFrame.new(-6.0693, 14.4636, 4.5302, 0.8411, 0.1783, 0.5106, 0, 0.9441, -0.3297, -0.5409, 0.2773, 0.7941), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_9", cf = CFrame.new(-2.4773, 14.2383, 2.7262, 0.8411, 0.3222, 0.4345, 0, 0.8032, -0.5957, -0.5409, 0.501, 0.6756), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_10", cf = CFrame.new(-5.5415, 13.7077, 0.4637, 0.9926, 0.0522, 0.11, 0, 0.9033, -0.429, -0.1218, 0.4258, 0.8966), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_10", cf = CFrame.new(-7.4347, 15.6699, 1.4436, 0.9926, 0.0401, 0.115, 0, 0.9441, -0.3297, -0.1218, 0.3273, 0.9371), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_10", cf = CFrame.new(-3.4157, 15.4446, 1.3792, 0.9926, 0.0725, 0.0978, 0, 0.8032, -0.5957, -0.1218, 0.5912, 0.7973), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_11", cf = CFrame.new(-5.1927, 14.914, -1.9898, 0.9469, -0.1379, -0.2905, 0, 0.9033, -0.429, 0.3215, 0.4062, 0.8554), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_11", cf = CFrame.new(-7.3236, 16.8762, -1.9297, 0.9469, -0.106, -0.3036, 0, 0.9441, -0.3297, 0.3215, 0.3122, 0.8939), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_11", cf = CFrame.new(-3.6757, 16.6508, -0.2417, 0.9469, -0.1915, -0.2583, 0, 0.8032, -0.5957, 0.3215, 0.564, 0.7606), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_12", cf = CFrame.new(-3.8126, 16.1202, -4.0481, 0.7132, -0.3007, -0.6332, 0, 0.9033, -0.429, 0.701, 0.3059, 0.6442), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_12", cf = CFrame.new(-5.758, 18.0824, -4.9198, 0.7132, -0.2311, -0.6618, 0, 0.9441, -0.3297, 0.701, 0.2352, 0.6733), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_12", cf = CFrame.new(-3.2057, 17.8571, -1.8146, 0.7132, -0.4175, -0.5631, 0, 0.8032, -0.5957, 0.701, 0.4248, 0.5729), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_13", cf = CFrame.new(-1.6753, 17.3265, -5.3025, 0.3378, -0.4037, -0.8502, 0, 0.9033, -0.429, 0.9412, 0.1449, 0.3052), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_13", cf = CFrame.new(-3.0488, 19.2887, -6.9328, 0.3378, -0.3103, -0.8886, 0, 0.9441, -0.3297, 0.9412, 0.1114, 0.3189), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_13", cf = CFrame.new(-2.0991, 19.0633, -3.0271, 0.3378, -0.5606, -0.756, 0, 0.8032, -0.5957, 0.9412, 0.2012, 0.2713), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_14", cf = CFrame.new(0.7947, 18.5327, -5.5038, -0.1046, -0.4266, -0.8984, 0, 0.9033, -0.429, 0.9945, -0.0449, -0.0945), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_14", cf = CFrame.new(0.2658, 20.4949, -7.5689, -0.1046, -0.3279, -0.9389, 0, 0.9441, -0.3297, 0.9945, -0.0345, -0.0988), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_14", cf = CFrame.new(-0.5755, 20.2696, -3.6384, -0.1046, -0.5924, -0.7988, 0, 0.8032, -0.5957, 0.9945, -0.0623, -0.084), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_15", cf = CFrame.new(3.1069, 19.739, -4.612, -0.5263, -0.3647, -0.7681, 0, 0.9033, -0.429, 0.8503, -0.2258, -0.4754), size = Vector3.new(4.300, 1.000, 3.812) },
			{ name = "RailOut_15", cf = CFrame.new(3.5277, 21.7011, -6.7018, -0.5263, -0.2804, -0.8027, 0, 0.9441, -0.3297, 0.8503, -0.1735, -0.4969), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_15", cf = CFrame.new(1.0623, 21.4758, -3.5272, -0.5263, -0.5065, -0.683, 0, 0.8032, -0.5957, 0.8503, -0.3135, -0.4227), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Ramp_16", cf = CFrame.new(4.6807, 20.838, -2.9947, -0.8434, -0.2304, -0.4853, 0, 0.9033, -0.429, 0.5372, -0.3618, -0.7619), size = Vector3.new(4.300, 1.000, 3.312) },
			{ name = "RailOut_16", cf = CFrame.new(6.089, 22.9074, -4.5037, -0.8434, -0.1771, -0.5072, 0, 0.9441, -0.3297, 0.5372, -0.2781, -0.7963), size = Vector3.new(0.400, 3.800, 3.658) },
			{ name = "RailIn_16", cf = CFrame.new(2.4892, 22.6821, -2.7154, -0.8434, -0.32, -0.4315, 0, 0.8032, -0.5957, 0.5372, -0.5024, -0.6775), size = Vector3.new(0.400, 3.800, 2.025) },
			{ name = "Arrival", cf = CFrame.new(5.3488, 21.5, -1.5133, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.566, 1.000, 2.227) },
			{ name = "DeckLow", cf = CFrame.new(12.7, 21.5, 6.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.600, 1.000, 13.600) },
			{ name = "ArrivalRail_1", cf = CFrame.new(3.5658, 23.6, -0.9567, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(0.400, 3.800, 0.713) },
			{ name = "ArrivalRail_2", cf = CFrame.new(7.1317, 23.6, -1.6133, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(0.400, 3.800, 2.027) },
			{ name = "BalconyLow_1", cf = CFrame.new(14.4408, 23.6, -0.35, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(0.400, 3.800, 14.618) },
			{ name = "BalconyLow_2", cf = CFrame.new(21.75, 23.6, 6.2, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(0.400, 3.800, 13.100) },
			{ name = "BalconyLow_3", cf = CFrame.new(12.7, 23.6, 12.75, 0, 0, 1, 0, 1, 0, -1, 0, 0), size = Vector3.new(0.400, 3.800, 18.100) },
			{ name = "BalconyLow_6", cf = CFrame.new(3.65, 23.6, 4.325, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.800, 9.350) },
			{ name = "StairUpRail_O", cf = CFrame.new(-2.5084, 28.1857, 12.65, 0, 0.526, 0.8505, 0, 0.8505, -0.526, -1, 0, 0), size = Vector3.new(0.400, 3.800, 15.874) },
			{ name = "StairUpRail_I", cf = CFrame.new(-2.5084, 28.1857, 9.15, 0, 0.526, 0.8505, 0, 0.8505, -0.526, -1, 0, 0), size = Vector3.new(0.400, 3.800, 15.874) },
			{ name = "StairUp", cf = CFrame.new(-2.8572, 26.0713, 10.9, 0, 0.5145, 0.8575, 0, 0.8575, -0.5145, -1, 0, 0), size = Vector3.new(3.800, 1.000, 17.493) },
			{ name = "StairUpPost_O", cf = CFrame.new(-3.6, 12.75, 12.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 25.500, 0.800) },
			{ name = "StairUpPost_I", cf = CFrame.new(-3.6, 12.75, 9.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 25.500, 0.800) },
			{ name = "DeckHigh_1", cf = CFrame.new(-6.85, 30.5, 2.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.500, 1.000, 11.800) },
			{ name = "DeckHigh_2", cf = CFrame.new(-16.05, 30.5, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.900, 1.000, 16.000) },
			{ name = "BalconyHigh_2", cf = CFrame.new(-7.1, 32.6, 8.55, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(0.400, 3.800, 6.500) },
			{ name = "BalconyHigh_3", cf = CFrame.new(-3.85, 32.6, 2.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.800, 11.300) },
			{ name = "BalconyHigh_4", cf = CFrame.new(-12.8, 32.6, -2.75, 0, 0, 1, 0, 1, 0, -1, 0, 0), size = Vector3.new(0.400, 3.800, 17.900) },
			{ name = "BalconyHigh_5", cf = CFrame.new(-21.75, 32.6, 5, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(0.400, 3.800, 15.500) },
			{ name = "BalconyHigh_6", cf = CFrame.new(-16.05, 32.6, 12.75, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(0.400, 3.800, 11.400) },
			{ name = "Trunk_1", cf = CFrame.new(0, 7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 14.000, 5.000) },
			{ name = "Trunk_1b", cf = CFrame.new(0, 7, 0, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(5.000, 14.000, 5.000) },
			{ name = "Trunk_2", cf = CFrame.new(0, 28.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 29.000, 4.400) },
			{ name = "Trunk_2b", cf = CFrame.new(0, 28.5, 0, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(4.400, 29.000, 4.400) },
			{ name = "LampPost", cf = CFrame.new(8.9, 4, -9.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 8.000, 0.700) },
			{ name = "Bench", cf = CFrame.new(-6.5743, 0.875, -9.9295, 0.9397, 0, 0.342, 0, 1, 0, -0.342, 0, 0.9397), size = Vector3.new(4.200, 1.750, 1.350) },
			{ name = "SkiRack", cf = CFrame.new(-10.6, 1.7, -5.2, 0.8192, 0, 0.5736, 0, 1, 0, -0.5736, 0, 0.8192), size = Vector3.new(4.000, 3.400, 1.800) },
			{ name = "Stump", cf = CFrame.new(-9.8, 0.7, 1.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 1.400, 2.200) },
		},
		markers = {
			CrownSnow = CFrame.new(0, 45, 0),
			StairBottom = CFrame.lookAt(Vector3.new(6.101, 0, -13.7032), Vector3.new(5.6943, 0, -12.7896)),
			StairTop = CFrame.lookAt(Vector3.new(5.6861, 22, -0.3976), Vector3.new(5.6861, 22, 0.6024)),
			StairUpBottom = CFrame.lookAt(Vector3.new(4.9, 22, 10.9), Vector3.new(3.9, 22, 10.9)),
			StairUpTop = CFrame.lookAt(Vector3.new(-11.1, 31, 10.9), Vector3.new(-12.1, 31, 10.9)),
			Lights_1 = CFrame.new(7.0642, 5.875, -8.9104),
			Lights_2 = CFrame.new(21.75, 26.2, -0.35),
			Platform = CFrame.lookAt(Vector3.new(8.7, 22, 1.4), Vector3.new(8.7, 22, 0.4)),
			PlatformHigh = CFrame.lookAt(Vector3.new(-8, 31, 0), Vector3.new(-8, 31, -1)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_TreeChalet_B_Cabin_Light = {
		colliders = {
			{ name = "BLE_1", cf = CFrame.new(14.5, 25.8, 3.2, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 7.600, 10.000) },
			{ name = "BLN_1", cf = CFrame.new(19.5, 25.8, 7.7, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(9.000, 7.600, 1.000) },
			{ name = "BLS_1", cf = CFrame.new(9.5, 25.8, 9.6, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(5.200, 7.600, 1.000) },
			{ name = "BLS_2", cf = CFrame.new(9.5, 25.8, 3.6, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(0.800, 7.600, 1.000) },
			{ name = "BLS_L2", cf = CFrame.new(9.5, 29.1, 5.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(3.000, 1.000, 1.000) },
			{ name = "BLW_1", cf = CFrame.new(14.5, 25.8, 12.2, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 7.600, 10.000) },
			{ name = "BLRoof_S", cf = CFrame.new(11.1922, 31.5566, 7.7, -0, -0.6157, -0.788, 0, 0.788, -0.6157, 1, -0, -0), size = Vector3.new(11.000, 1.200, 7.614) },
			{ name = "BLRoof_N", cf = CFrame.new(17.8078, 31.5566, 7.7, -0, 0.6157, -0.788, 0, 0.788, 0.6157, 1, 0, -0), size = Vector3.new(11.000, 1.200, 7.614) },
			{ name = "Hearth", cf = CFrame.new(18.4, 23.6, 10.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.200, 3.000) },
			{ name = "Table", cf = CFrame.new(12.9, 23.3, 6.1, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(2.800, 2.600, 1.800) },
			{ name = "BUE_1", cf = CFrame.new(-18.5, 34.3, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 4.000) },
			{ name = "BUE_2", cf = CFrame.new(-13.1, 34.3, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 1.200) },
			{ name = "BUE_L2", cf = CFrame.new(-15.1, 37.1, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 1.000, 2.800) },
			{ name = "BUN_1", cf = CFrame.new(-12.5, 34.3, 8.25, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(7.500, 6.600, 1.000) },
			{ name = "BUS_1", cf = CFrame.new(-20.5, 34.3, 8.25, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(7.500, 6.600, 1.000) },
			{ name = "BUW_1", cf = CFrame.new(-16.5, 34.3, 12, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 8.000) },
			{ name = "BURoof_S", cf = CFrame.new(-19.3078, 39.1659, 8.25, -0, -0.6157, -0.788, 0, 0.788, -0.6157, 1, -0, -0), size = Vector3.new(9.500, 1.200, 6.345) },
			{ name = "BURoof_N", cf = CFrame.new(-13.6922, 39.1659, 8.25, -0, 0.6157, -0.788, 0, 0.788, 0.6157, 1, 0, -0), size = Vector3.new(9.500, 1.200, 6.345) },
			{ name = "Chest", cf = CFrame.new(-16.5, 32, 10.45, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(3.000, 2.000, 1.700) },
		},
		markers = {
			Smoke_1 = CFrame.new(16.9, 36.7064, 10.1),
			Cocoa = CFrame.lookAt(Vector3.new(12.9, 25.2, 6.5), Vector3.new(11.9, 25.2, 6.5)),
			Lights_3 = CFrame.new(8.6, 26.775, 3.1),
			Chest = CFrame.lookAt(Vector3.new(-16.5, 32.3, 8.65), Vector3.new(-16.5, 32.3, 9.65)),
			Lights_4 = CFrame.new(-17.3, 35.25, 3.6),
			Spawn = CFrame.lookAt(Vector3.new(9, 22, 1.2), Vector3.new(9, 22, 0.2)),
			Door = CFrame.lookAt(Vector3.new(8.6, 22, 5.5), Vector3.new(7.6, 22, 5.5)),
			DoorHigh = CFrame.lookAt(Vector3.new(-15.1, 31, 3.6), Vector3.new(-15.1, 31, 2.6)),
			InsideZone = CFrame.lookAt(Vector3.new(14.5, 25.7, 7.7), Vector3.new(14.5, 25.7, 6.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
			Variant = "Light",
			InsideSize = Vector3.new(7.80, 7.40, 8.80),
		},
	},
	MET_TreeChalet_B_Cabin_Dark = {
		colliders = {
			{ name = "BLE_1", cf = CFrame.new(14.5, 25.8, 3.2, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 7.600, 10.000) },
			{ name = "BLN_1", cf = CFrame.new(19.5, 25.8, 7.7, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(9.000, 7.600, 1.000) },
			{ name = "BLS_1", cf = CFrame.new(9.5, 25.8, 9.6, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(5.200, 7.600, 1.000) },
			{ name = "BLS_2", cf = CFrame.new(9.5, 25.8, 3.6, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(0.800, 7.600, 1.000) },
			{ name = "BLS_L2", cf = CFrame.new(9.5, 29.1, 5.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(3.000, 1.000, 1.000) },
			{ name = "BLW_1", cf = CFrame.new(14.5, 25.8, 12.2, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 7.600, 10.000) },
			{ name = "BLRoof_S", cf = CFrame.new(11.1922, 31.5566, 7.7, -0, -0.6157, -0.788, 0, 0.788, -0.6157, 1, -0, -0), size = Vector3.new(11.000, 1.200, 7.614) },
			{ name = "BLRoof_N", cf = CFrame.new(17.8078, 31.5566, 7.7, -0, 0.6157, -0.788, 0, 0.788, 0.6157, 1, 0, -0), size = Vector3.new(11.000, 1.200, 7.614) },
			{ name = "Hearth", cf = CFrame.new(18.4, 23.6, 10.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.200, 3.000) },
			{ name = "Table", cf = CFrame.new(12.9, 23.3, 6.1, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(2.800, 2.600, 1.800) },
			{ name = "BUE_1", cf = CFrame.new(-18.5, 34.3, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 4.000) },
			{ name = "BUE_2", cf = CFrame.new(-13.1, 34.3, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 1.200) },
			{ name = "BUE_L2", cf = CFrame.new(-15.1, 37.1, 4.5, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 1.000, 2.800) },
			{ name = "BUN_1", cf = CFrame.new(-12.5, 34.3, 8.25, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(7.500, 6.600, 1.000) },
			{ name = "BUS_1", cf = CFrame.new(-20.5, 34.3, 8.25, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(7.500, 6.600, 1.000) },
			{ name = "BUW_1", cf = CFrame.new(-16.5, 34.3, 12, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(1.000, 6.600, 8.000) },
			{ name = "BURoof_S", cf = CFrame.new(-19.3078, 39.1659, 8.25, -0, -0.6157, -0.788, 0, 0.788, -0.6157, 1, -0, -0), size = Vector3.new(9.500, 1.200, 6.345) },
			{ name = "BURoof_N", cf = CFrame.new(-13.6922, 39.1659, 8.25, -0, 0.6157, -0.788, 0, 0.788, 0.6157, 1, 0, -0), size = Vector3.new(9.500, 1.200, 6.345) },
			{ name = "Chest", cf = CFrame.new(-16.5, 32, 10.45, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(3.000, 2.000, 1.700) },
		},
		markers = {
			Smoke_1 = CFrame.new(16.9, 36.7064, 10.1),
			Cocoa = CFrame.lookAt(Vector3.new(12.9, 25.2, 6.5), Vector3.new(11.9, 25.2, 6.5)),
			Lights_3 = CFrame.new(8.6, 26.775, 3.1),
			Chest = CFrame.lookAt(Vector3.new(-16.5, 32.3, 8.65), Vector3.new(-16.5, 32.3, 9.65)),
			Lights_4 = CFrame.new(-17.3, 35.25, 3.6),
			Spawn = CFrame.lookAt(Vector3.new(9, 22, 1.2), Vector3.new(9, 22, 0.2)),
			Door = CFrame.lookAt(Vector3.new(8.6, 22, 5.5), Vector3.new(7.6, 22, 5.5)),
			DoorHigh = CFrame.lookAt(Vector3.new(-15.1, 31, 3.6), Vector3.new(-15.1, 31, 2.6)),
			InsideZone = CFrame.lookAt(Vector3.new(14.5, 25.7, 7.7), Vector3.new(14.5, 25.7, 6.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
			Variant = "Dark",
			InsideSize = Vector3.new(7.80, 7.40, 8.80),
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition chalet dans l'arbre")
local done = 0
for _, root in Selection:Get() do
	local spec = SPECS[root.Name]
	if not (root:IsA("Model") and spec) then
		warn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local pivot = model:GetPivot()
	local maps, hiddenCount, glassCount = 0, 0, 0
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			local key = string.match(part.Name, "_(%a+)$") or ""
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			if key == "Anchor" then
				part.Transparency = 1
				part.CastShadow = false
			elseif key == "Glass" or key == "Light" then
				part.CastShadow = false
			end
			local extra = EXTRA[key]
			if extra then
				part.Color = Color3.fromHex(extra.color)
				part.Material = extra.material
			end
			local tr = spec.transp[key]
			if tr then
				part.Transparency = tr
				part.CastShadow = false
			end
			local ids = MAPS[key]
			if ids and not part:FindFirstChildOfClass("SurfaceAppearance") then
				local ok, err = pcall(function()
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap = ids[1]
					sa.NormalMap = ids[2]
					sa.RoughnessMap = ids[3]
					sa.Parent = part
				end)
				if ok then
					maps += 1
				else
					warn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)
				end
			end
			-- état par défaut : groupes cachés (volets ouverts, etc.), vitres éteintes (lueur #FFB65C rangée en attribut)
			for _, g in spec.hidden do
				if string.find(part.Name, "_" .. g .. "_", 1, true) then
					part.Transparency = 1
					part.CastShadow = false
					hiddenCount += 1
				end
			end
			if spec.sleepGlass and key == "Glass" then
				part:SetAttribute("GlowColor", Color3.fromHex("FFB65C"))
				part.Color = Color3.fromHex("2B3A4F")
				part.Material = Enum.Material.Glass
				glassCount += 1
			end
		end
	end
	if not model:FindFirstChild("Colliders") then
		local folder = Instance.new("Folder")
		folder.Name = "Colliders"
		for _, b in spec.colliders do
			local p: BasePart = if b.truss then Instance.new("TrussPart") else Instance.new("Part")
			p.Name = b.name
			p.Anchored = true
			p.CanCollide = true
			p.CanQuery = true
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 1
			p.Size = b.size
			p.CFrame = pivot * b.cf
			p.Parent = folder
		end
		folder.Parent = model
	end
	if not model:FindFirstChild("Markers") then
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.CFrame = pivot
		for nm, cf in spec.markers do
			local att = Instance.new("Attachment")
			att.Name = nm
			att.CFrame = cf
			att.Parent = host
		end
		host.Parent = model
	end
	for hostName, marks in spec.hosts do
		if model:FindFirstChild(hostName) then
			continue
		end
		local host = Instance.new("Part")
		host.Name = hostName
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.CFrame = pivot
		for nm, cf in marks do
			local att = Instance.new("Attachment")
			att.Name = nm
			att.CFrame = cf
			att.Parent = host
		end
		host.Parent = model
	end
	for k, v in spec.attrs do
		model:SetAttribute(k, v)
	end
	done += 1
	local nMarkers = 0
	for _ in spec.markers do
		nMarkers += 1
	end
	print(`[MET] {model.Name} : {maps} SurfaceAppearance, {#spec.colliders} Parts de collision, {nMarkers} repères, {hiddenCount} pièces cachées, {glassCount} vitres éteintes`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] chalet dans l'arbre : {done} modèle(s) finis`)
