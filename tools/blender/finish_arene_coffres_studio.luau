--!strict
-- finish_arene_coffres_studio.luau : GÉNÉRÉ par tools/blender/model_chest_arena.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté (DEC-133).
-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :
--   0. créer ReplicatedStorage.MET_Assets.ChestArena s'il n'existe pas ;
--   1. un envoi Open Cloud par FBX (3 envois), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :
--      FinishImport { name = "MET_ChestArena_Cave_A", folder = "ChestArena", x = 71, y = 23.03, z = 71, parts = 20 }
--      FinishImport { name = "MET_ChestArena_Plinth_A", folder = "ChestArena", x = 3, y = 1.9, z = 2.6, parts = 3 }
--      FinishImport { name = "MET_ChestArena_ChestKit_A", folder = "ChestArena", x = 7.29, y = 5.42, z = 4.13, parts = 28 }
--   2. sélectionner les 3 Models rangés dans ReplicatedStorage.MET_Assets.ChestArena et coller ce fichier dans la
--      barre de commande.
-- Arène : MeshParts ancrées sans collision, look « glace » (matières, couleurs, transparences), attributs
--   MET_Obsidian_* sur chaque pièce (look Limited), Part invisible `Markers` (repères nommés), lumières sous les
--   repères (CREATE_LIGHTS), dossier `Colliders` ; puis copie `<nom>_Obsidian` (mêmes MeshId, look obsidienne).
-- Socle d'objet : même traitement (repère ItemSpot, pièce Neon `Glow`).
-- Kit des coffres : construit MET_Assets.ChestArena.Chests.<Rareté> (Common … Limited) par clonage des pièces
--   du kit (mêmes MeshId) : PrimaryPart `Base`, Attachment `Hinge`, Model `Lid` pivoté sur la charnière, `Glow`
--   Neon éteint + PointLight `LidLight`, `Markers`, `Colliders`, attributs. Le kit reste en place (source).
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local CREATE_LIGHTS = true -- lumières proposées posées sous les repères de l'arène (le code peut les régler)
local MAKE_OBSIDIAN_COPY = true -- copie de l'arène au look obsidienne (coffre Limited)
local GLOW_REST = Color3.fromHex("16171D")
local LID_OPEN_DEG = 105

type Look = { color: string, material: string, transparency: number, reflectance: number }
type Box = { name: string, cf: CFrame, size: Vector3 }

-- Bois du coffre Commun : copies _met Poly Haven CC0 déjà envoyées (rough_wood)
local WOOD_MAPS = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }

local ARENA_LOOKS: { [string]: { [string]: Look } } = {
	Ice = {
		CaveIce = { color = "7BB1DA", material = "Glacier", transparency = 0, reflectance = 0 },
		FloorIce = { color = "A9D2EE", material = "Ice", transparency = 0, reflectance = 0.05 },
		DeepIce = { color = "6FB2E0", material = "Ice", transparency = 0, reflectance = 0 },
		ClearIce = { color = "CFF1FF", material = "Glass", transparency = 0.3, reflectance = 0 },
		PedStone = { color = "9AA8B6", material = "Slate", transparency = 0, reflectance = 0 },
		PedIce = { color = "D6F4FF", material = "Glass", transparency = 0.35, reflectance = 0 },
		Rarity = { color = "7FE6FF", material = "Neon", transparency = 0, reflectance = 0 },
		CrystalGlow = { color = "7FE9FF", material = "Neon", transparency = 0, reflectance = 0 },
		Snow = { color = "EAF2FB", material = "Snow", transparency = 0, reflectance = 0 },
		DaisIce = { color = "8CC4E8", material = "Glacier", transparency = 0, reflectance = 0 },
		Gold = { color = "E8B84A", material = "Foil", transparency = 0, reflectance = 0.1 },
		Filet = { color = "E8B84A", material = "Foil", transparency = 0, reflectance = 0.1 },
		Rune = { color = "8FE8FF", material = "Neon", transparency = 0, reflectance = 0 },
		Vein = { color = "E6F7FF", material = "Glass", transparency = 0.6, reflectance = 0 },
		Shaft = { color = "FFF1C9", material = "Neon", transparency = 0.86, reflectance = 0 },
		GoldGlow = { color = "FFD36A", material = "Neon", transparency = 0, reflectance = 0 },
	},
	Obsidian = {
		CaveIce = { color = "1A1622", material = "Glass", transparency = 0, reflectance = 0.1 },
		FloorIce = { color = "0E0C13", material = "Glass", transparency = 0, reflectance = 0.25 },
		DeepIce = { color = "241B36", material = "Glass", transparency = 0, reflectance = 0.2 },
		ClearIce = { color = "3B2A5E", material = "Glass", transparency = 0.25, reflectance = 0 },
		PedStone = { color = "16131C", material = "Basalt", transparency = 0, reflectance = 0 },
		PedIce = { color = "2A1E46", material = "Glass", transparency = 0.3, reflectance = 0 },
		Rarity = { color = "9B5CFF", material = "Neon", transparency = 0, reflectance = 0 },
		CrystalGlow = { color = "A46BFF", material = "Neon", transparency = 0, reflectance = 0 },
		Snow = { color = "2E2838", material = "Slate", transparency = 0, reflectance = 0 },
		DaisIce = { color = "17131F", material = "Glass", transparency = 0, reflectance = 0.25 },
		Gold = { color = "C9A04A", material = "Foil", transparency = 0, reflectance = 0.1 },
		Filet = { color = "9B5CFF", material = "Neon", transparency = 0, reflectance = 0 },
		Rune = { color = "B07CFF", material = "Neon", transparency = 0, reflectance = 0 },
		Vein = { color = "9B5CFF", material = "Neon", transparency = 0, reflectance = 0 },
		Shaft = { color = "B48CFF", material = "Neon", transparency = 0.86, reflectance = 0 },
		GoldGlow = { color = "B07CFF", material = "Neon", transparency = 0, reflectance = 0 },
	},
}

local CHEST_LOOKS: { [string]: { [string]: Look } } = {
	Common = {
		Body = { color = "8A5A34", material = "Wood", transparency = 0, reflectance = 0 },
		Lid = { color = "8A5A34", material = "Wood", transparency = 0, reflectance = 0 },
		Trim = { color = "3A3D44", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "3A3D44", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "2A2D33", material = "Metal", transparency = 0, reflectance = 0 },
		Engrave = { color = "5A3A20", material = "Wood", transparency = 0, reflectance = 0 },
		HaspGem = { color = "3CCB6A", material = "Neon", transparency = 0, reflectance = 0 },
	},
	Rare = {
		Body = { color = "5E646D", material = "Metal", transparency = 0, reflectance = 0 },
		Lid = { color = "5E646D", material = "Metal", transparency = 0, reflectance = 0 },
		Trim = { color = "2E3238", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "2E3238", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "4AA8FF", material = "Neon", transparency = 0, reflectance = 0 },
		Engrave = { color = "A3ACB8", material = "Metal", transparency = 0, reflectance = 0 },
		HaspGem = { color = "4AA8FF", material = "Neon", transparency = 0, reflectance = 0 },
		RareBase = { color = "2E3238", material = "Metal", transparency = 0, reflectance = 0 },
		RareLid = { color = "2E3238", material = "Metal", transparency = 0, reflectance = 0 },
	},
	Epic = {
		Body = { color = "6A44C0", material = "Marble", transparency = 0, reflectance = 0.1 },
		Lid = { color = "6A44C0", material = "Marble", transparency = 0, reflectance = 0.1 },
		Trim = { color = "CDEEFF", material = "Ice", transparency = 0, reflectance = 0 },
		LidTrim = { color = "CDEEFF", material = "Ice", transparency = 0, reflectance = 0 },
		Stud = { color = "B07CFF", material = "Neon", transparency = 0, reflectance = 0 },
		Engrave = { color = "E6F6FF", material = "Ice", transparency = 0, reflectance = 0 },
		Gem = { color = "B36BFF", material = "Neon", transparency = 0, reflectance = 0 },
		GemSet = { color = "CDEEFF", material = "Ice", transparency = 0, reflectance = 0 },
		EpicBase = { color = "9EE3FF", material = "Glass", transparency = 0.1, reflectance = 0.2 },
		EpicLid = { color = "9EE3FF", material = "Glass", transparency = 0.1, reflectance = 0.2 },
	},
	Legendary = {
		Body = { color = "D4A238", material = "Metal", transparency = 0, reflectance = 0 },
		Lid = { color = "D4A238", material = "Metal", transparency = 0, reflectance = 0 },
		Trim = { color = "A8761E", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "A8761E", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "FFB020", material = "Neon", transparency = 0, reflectance = 0 },
		Engrave = { color = "F2C14E", material = "Foil", transparency = 0, reflectance = 0 },
		Gem = { color = "FFB020", material = "Neon", transparency = 0, reflectance = 0 },
		GemSet = { color = "F2C14E", material = "Foil", transparency = 0, reflectance = 0 },
		Scroll = { color = "F2C14E", material = "Foil", transparency = 0, reflectance = 0 },
		LegLid = { color = "F2C14E", material = "Foil", transparency = 0, reflectance = 0 },
	},
	Mythic = {
		Body = { color = "8A2418", material = "CrackedLava", transparency = 0, reflectance = 0 },
		Lid = { color = "8A2418", material = "CrackedLava", transparency = 0, reflectance = 0 },
		Trim = { color = "3A3533", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "3A3533", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "FF2D2D", material = "Neon", transparency = 0, reflectance = 0 },
		Gem = { color = "FF2D2D", material = "Neon", transparency = 0, reflectance = 0 },
		GemSet = { color = "3A3533", material = "Metal", transparency = 0, reflectance = 0 },
		MythBase = { color = "D9A441", material = "Metal", transparency = 0, reflectance = 0 },
		MythVein = { color = "FF6A1A", material = "Neon", transparency = 0, reflectance = 0 },
		MythLid = { color = "FF5A2A", material = "Neon", transparency = 0, reflectance = 0 },
		MythLidVein = { color = "FF6A1A", material = "Neon", transparency = 0, reflectance = 0 },
	},
	Divine = {
		Body = { color = "F5F1E8", material = "SmoothPlastic", transparency = 0, reflectance = 0.15 },
		Lid = { color = "F5F1E8", material = "SmoothPlastic", transparency = 0, reflectance = 0.15 },
		Trim = { color = "EFD488", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "EFD488", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "F6DE95", material = "Foil", transparency = 0, reflectance = 0 },
		Engrave = { color = "EFD488", material = "Foil", transparency = 0, reflectance = 0 },
		Gem = { color = "CDB8EE", material = "Neon", transparency = 0, reflectance = 0 },
		GemSet = { color = "F6DE95", material = "Foil", transparency = 0, reflectance = 0 },
		Scroll = { color = "EFD488", material = "Foil", transparency = 0, reflectance = 0 },
		DivBase = { color = "F6DE95", material = "Foil", transparency = 0, reflectance = 0 },
		DivLid = { color = "F7E7B4", material = "Foil", transparency = 0, reflectance = 0 },
		DivLidAura = { color = "F0C85A", material = "Neon", transparency = 0, reflectance = 0 },
	},
	Limited = {
		Body = { color = "15121E", material = "Glass", transparency = 0, reflectance = 0.3 },
		Lid = { color = "15121E", material = "Glass", transparency = 0, reflectance = 0.3 },
		Trim = { color = "1B1A20", material = "Metal", transparency = 0, reflectance = 0 },
		LidTrim = { color = "1B1A20", material = "Metal", transparency = 0, reflectance = 0 },
		Stud = { color = "DFF3FF", material = "Neon", transparency = 0, reflectance = 0 },
		Engrave = { color = "B4C3F0", material = "SmoothPlastic", transparency = 0, reflectance = 0 },
		Gem = { color = "0F6B6B", material = "Neon", transparency = 0, reflectance = 0 },
		GemSet = { color = "D9A93A", material = "Foil", transparency = 0, reflectance = 0 },
		LimBase = { color = "1C1726", material = "Glass", transparency = 0, reflectance = 0.35 },
		LimLid = { color = "1C1726", material = "Glass", transparency = 0, reflectance = 0.35 },
		LimIris = { color = "4B2A7A", material = "Neon", transparency = 0, reflectance = 0 },
	},
}

local CHEST_ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" }
local SHARED = { "Body", "Lid", "Trim", "LidTrim", "Glow", "Seam", "Stud" }
local TIER_PARTS: { [string]: { string } } = {
	Common = { "Engrave", "HaspGem" },
	Rare = { "Engrave", "HaspGem", "RareBase", "RareLid" },
	Epic = { "Engrave", "Gem", "GemSet", "EpicBase", "EpicLid" },
	Legendary = { "Engrave", "Gem", "GemSet", "Scroll", "LegLid" },
	Mythic = { "Gem", "GemSet", "MythBase", "MythVein", "MythLid", "MythLidVein" },
	Divine = { "Engrave", "Gem", "GemSet", "Scroll", "DivBase", "DivLid", "DivLidAura" },
	Limited = { "Engrave", "Gem", "GemSet", "LimBase", "LimLid", "LimIris" },
}
local LID_GROUPS: { [string]: boolean } = {
	DivLid = true,
	DivLidAura = true,
	EpicLid = true,
	HaspGem = true,
	LegLid = true,
	Lid = true,
	LidTrim = true,
	LimLid = true,
	MythLid = true,
	MythLidVein = true,
	RareLid = true,
}
local RARITY_COLOR: { [string]: string } = {
	Common = "60BA60",
	Rare = "4682DC",
	Epic = "9650C8",
	Legendary = "E2B03C",
	Mythic = "E8343F",
	Divine = "F0C85A",
	Limited = "7A4AD0",
}
local LIDLIGHT: { [string]: { number } } = {
	Common = { 1.0, 8 },
	Rare = { 1.5, 9 },
	Epic = { 2.0, 10 },
	Legendary = { 2.5, 12 },
	Mythic = { 3.0, 13 },
	Divine = { 4.0, 16 },
	Limited = { 4.0, 16 },
}
-- pièces dont la teinte est animée par le code (Art Bible §47.3, §55.3)
local COLOR_CYCLE: { [string]: { [string]: string } } = {
	Divine = { DivLidAura = "Rainbow", Gem = "Rainbow", Seam = "Rainbow" },
	Limited = { LimIris = "Chameleon", Gem = "Chameleon", Seam = "Chameleon" },
}

type LightSpec = { marker: string, class: string, ice: string, obsidian: string, brightness: number, range: number,
	angle: number?, shadows: boolean, rarity: boolean }
local LIGHTS: { LightSpec } = {
	{ marker = "KeyLight", class = "SpotLight", ice = "E4F6FF", obsidian = "F1E6FF", brightness = 3.0, range = 40, angle = 55, shadows = true, rarity = false },
	{ marker = "RimLight_L", class = "SpotLight", ice = "6FD3FF", obsidian = "9B5CFF", brightness = 4.0, range = 34, angle = 45, shadows = false, rarity = false },
	{ marker = "RimLight_R", class = "SpotLight", ice = "9FE8FF", obsidian = "2BD9C6", brightness = 4.0, range = 34, angle = 45, shadows = false, rarity = false },
	{ marker = "HaloLight", class = "PointLight", ice = "7FE6FF", obsidian = "9B5CFF", brightness = 3.0, range = 24, shadows = false, rarity = true },
	{ marker = "PedestalLight", class = "PointLight", ice = "7FE6FF", obsidian = "9B5CFF", brightness = 2.0, range = 14, shadows = false, rarity = true },
	{ marker = "FillLight", class = "PointLight", ice = "BFE4FF", obsidian = "6A4C9C", brightness = 0.8, range = 28, shadows = false, rarity = false },
	{ marker = "CrystalLight_1", class = "PointLight", ice = "7FE9FF", obsidian = "A46BFF", brightness = 1.2, range = 16, shadows = false, rarity = false },
	{ marker = "CrystalLight_2", class = "PointLight", ice = "7FE9FF", obsidian = "A46BFF", brightness = 1.2, range = 16, shadows = false, rarity = false },
	{ marker = "CrystalLight_3", class = "PointLight", ice = "7FE9FF", obsidian = "2BD9C6", brightness = 1.2, range = 16, shadows = false, rarity = false },
	{ marker = "CrystalLight_4", class = "PointLight", ice = "7FE9FF", obsidian = "2BD9C6", brightness = 1.2, range = 16, shadows = false, rarity = false },
}

local ARENA_NAME = "MET_ChestArena_Cave_A"
local PLINTH_NAME = "MET_ChestArena_Plinth_A"
local KIT_NAME = "MET_ChestArena_ChestKit_A"

local ARENA = {
	markers = {
		ChestSpot = CFrame.lookAt(Vector3.new(0, 1.7, 0), Vector3.new(0, 1.7, -1)),
		PedestalLight = CFrame.new(0, 1, 0),
		BurstOrigin = CFrame.lookAt(Vector3.new(0, 4.7, 0), Vector3.new(0, 5.7, 0)),
		RingCenter = CFrame.new(0, 0, 0),
		Slot_01 = CFrame.lookAt(Vector3.new(0, 0, -10), Vector3.new(0, 0, -11)),
		Slot_02 = CFrame.lookAt(Vector3.new(-5.8779, 0, -8.0902), Vector3.new(-5.8779, 0, -9.0902)),
		Slot_03 = CFrame.lookAt(Vector3.new(-9.5106, 0, -3.0902), Vector3.new(-9.5106, 0, -4.0902)),
		Slot_04 = CFrame.lookAt(Vector3.new(-9.5106, 0, 3.0902), Vector3.new(-9.5106, 0, 2.0902)),
		Slot_05 = CFrame.lookAt(Vector3.new(-5.8779, 0, 8.0902), Vector3.new(-5.8779, 0, 7.0902)),
		Slot_06 = CFrame.lookAt(Vector3.new(0, 0, 10), Vector3.new(0, 0, 9)),
		Slot_07 = CFrame.lookAt(Vector3.new(5.8779, 0, 8.0902), Vector3.new(5.8779, 0, 7.0902)),
		Slot_08 = CFrame.lookAt(Vector3.new(9.5106, 0, 3.0902), Vector3.new(9.5106, 0, 2.0902)),
		Slot_09 = CFrame.lookAt(Vector3.new(9.5106, 0, -3.0902), Vector3.new(9.5106, 0, -4.0902)),
		Slot_10 = CFrame.lookAt(Vector3.new(5.8779, 0, -8.0902), Vector3.new(5.8779, 0, -9.0902)),
		WinSlot = CFrame.lookAt(Vector3.new(0, 0, -10), Vector3.new(0, 0, -11)),
		HaloCenter = CFrame.lookAt(Vector3.new(0, 9.9, 15), Vector3.new(0, 9.9, 14)),
		HaloLight = CFrame.new(0, 9.9, 13.5),
		Sparkle_Halo = CFrame.lookAt(Vector3.new(0, 9.9, 15), Vector3.new(0, 9.9, 14)),
		CrystalLight_1 = CFrame.new(-13.95, 5.5, 12.09),
		Sound_Crystal_1 = CFrame.new(-15, 2, 13),
		CrystalLight_2 = CFrame.new(13.95, 5.5, 12.09),
		Sound_Crystal_2 = CFrame.new(15, 2, 13),
		CrystalLight_3 = CFrame.new(-18.6, 5.5, -3.72),
		Sound_Crystal_3 = CFrame.new(-20, 2, -4),
		CrystalLight_4 = CFrame.new(18.6, 5.5, -3.72),
		Sound_Crystal_4 = CFrame.new(20, 2, -4),
		ShaftTop = CFrame.lookAt(Vector3.new(0, 19.5, 3.8), Vector3.new(0, 18.5, 3.8)),
		KeyLight = CFrame.lookAt(Vector3.new(0, 17, -14), Vector3.new(0, 3.7, 0)),
		RimLight_L = CFrame.lookAt(Vector3.new(-12, 12, 12), Vector3.new(0, 3.7, 0)),
		RimLight_R = CFrame.lookAt(Vector3.new(12, 12, 12), Vector3.new(0, 3.7, 0)),
		FillLight = CFrame.new(0, 6, -17),
		CameraStart = CFrame.lookAt(Vector3.new(0, 11.5, -22.5), Vector3.new(0, 3.6, 0)),
		CameraZoom = CFrame.lookAt(Vector3.new(0, 5.6, -16.8), Vector3.new(0, 2.8, -10)),
		CameraChest = CFrame.lookAt(Vector3.new(0, 7, -11), Vector3.new(0, 3.9, 0)),
		DustEmitter_1 = CFrame.new(0, 14, 4),
		DustEmitter_2 = CFrame.new(0, 9, -6),
		Snow_1 = CFrame.lookAt(Vector3.new(-8, 18, 6), Vector3.new(-8, 17, 6)),
		Snow_2 = CFrame.lookAt(Vector3.new(8, 18, 6), Vector3.new(8, 17, 6)),
		Snow_3 = CFrame.lookAt(Vector3.new(0, 17, -4), Vector3.new(0, 16, -4)),
		Mist_1 = CFrame.new(-12, 0.3, 4),
		Mist_2 = CFrame.new(12, 0.3, 4),
		Mist_3 = CFrame.new(0, 0.3, 14),
		Sound_Ambience = CFrame.new(0, 6, 0),
		Sound_Drip_1 = CFrame.new(-9, 15, 9),
		Sound_Drip_2 = CFrame.new(10, 15.5, 5),
		Sound_Wind = CFrame.new(0, 8, 26),
	},
	colliders = {
		{ name = "Floor", cf = CFrame.new(0, -0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(60.000, 1.000, 60.000) },
		{ name = "Pedestal", cf = CFrame.new(0, 0.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.000, 1.700, 9.600) },
		{ name = "Stairs", cf = CFrame.new(0, 0.255, -6.0926, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 0.510, 1.900) },
	},
	attrs = { RingRadius = 10, SlotCount = 10, PlinthHeight = 1.9, CameraStartFov = 50, CameraZoomFov = 34, CameraChestFov = 45 },
}
local PLINTH = {
	markers = {
		ItemSpot = CFrame.lookAt(Vector3.new(0, 2.45, 0), Vector3.new(0, 2.45, -1)),
		GlowCenter = CFrame.new(0, 1.47, 0),
	},
}
local KIT = {
	hinge = CFrame.new(0, 2.62, 1.58),
	markers = {
		LidHinge = CFrame.new(0, 2.62, 1.58),
		GlowCenter = CFrame.new(0, 2.28, 0),
		BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.85, 0), Vector3.new(0, 3.85, 0)),
		Burst = CFrame.lookAt(Vector3.new(0, 5.084, 0), Vector3.new(0, 6.084, 0)),
	},
	colliders = {
		{ name = "Body", cf = CFrame.new(0, 1.942, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 3.884, 3.200) },
	},
}

-- groupes de l'arène à plusieurs matières : la pièce s'appelle <Groupe><Clé> (ex. HaloGold, HaloRarity)
local MULTI_KEY: { [string]: boolean } = { Halo = true, Pedestal = true }

local function materialOf(name: string): Enum.Material
	local ok, value = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and value then value else Enum.Material.SmoothPlastic
end

local function applyLook(part: BasePart, lk: Look)
	part.Color = Color3.fromHex(lk.color)
	local okMat = pcall(function()
		part.Material = materialOf(lk.material)
	end)
	if not okMat then
		part.Material = Enum.Material.SmoothPlastic -- ex. CrackedLava refusée : repli sûr
	end
	part.Transparency = lk.transparency
	part.Reflectance = lk.reflectance
	if lk.material == "Neon" or lk.material == "Glass" or lk.transparency > 0 then
		part.CastShadow = false
	end
end

local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	return p
end

local function splitName(part: Instance): (string?, string?)
	local group, key = string.match(part.Name, "_(%a+)_(%a+)$")
	if key == nil then
		key = string.match(part.Name, "_(%a+)$")
	end
	return group, key
end

local function meshesOf(model: Instance): { MeshPart }
	local out: { MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(out, d)
		end
	end
	return out
end

local function prep(part: MeshPart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

local function addMarkers(model: Model, pivot: CFrame, markers: { [string]: CFrame }): (Part, number)
	local host = invisiblePart("Markers", pivot, Vector3.new(0.2, 0.2, 0.2), false)
	local n = 0
	for nm, c in markers do
		local att = Instance.new("Attachment")
		att.Name = nm
		att.CFrame = c
		att.Parent = host
		n += 1
	end
	host.Parent = model
	return host, n
end

local function addColliders(model: Model, pivot: CFrame, boxes: { Box }): number
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, b in boxes do
		invisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder
	end
	folder.Parent = model
	return #boxes
end

-- Look d'arène (glace / obsidienne) sur un Model déjà fini ; lumières recolorées aussi. Exposé en attribut pour le code.
local function setArenaLook(model: Model, lookName: string)
	for _, part in meshesOf(model) do
		local _, nameKey = splitName(part)
		local attrKey = part:GetAttribute("MET_Key") -- pièces déjà renommées (Shell, Floor…) : la clé est dans l'attribut
		local key = if typeof(attrKey) == "string" then attrKey else nameKey
		local lk = if key then ARENA_LOOKS[lookName][key] else nil
		if lk then
			applyLook(part, lk)
		end
	end
	for _, l in model:GetDescendants() do
		if l:IsA("Light") then
			local c = l:GetAttribute(if lookName == "Obsidian" then "MET_ObsidianColor" else "MET_IceColor")
			if typeof(c) == "string" then
				l.Color = Color3.fromHex(c)
			end
		end
	end
	model:SetAttribute("Look", lookName)
end

local function finishArena(model: Model): string
	local pivot = model:GetPivot()
	local meshes = meshesOf(model)
	for _, part in meshes do
		prep(part)
		local group, key = splitName(part)
		if key == "Anchor" then
			part.Transparency = 1
			part.CastShadow = false
			continue
		end
		if group then
			part:SetAttribute("MET_Group", group)
		end
		if key then
			part:SetAttribute("MET_Key", key)
			local ob = ARENA_LOOKS.Obsidian[key]
			if ob then
				part:SetAttribute("MET_Obsidian_Color", ob.color)
				part:SetAttribute("MET_Obsidian_Material", ob.material)
				part:SetAttribute("MET_Obsidian_Transparency", ob.transparency)
				part:SetAttribute("MET_Obsidian_Reflectance", ob.reflectance)
			end
			if key == "Rarity" then
				part:SetAttribute("MET_RarityColor", true) -- couleur posée par le code
			end
		end
		-- noms pour le code (voir la fiche) : Shell, Floor, PedestalDaisIce, PedestalPedIce, Filet, PedGlow, Runes, Frame,
		-- HaloGold, HaloRarity, HaloRunes, Spikes, Crystals, FloatA, FloatB, Drift, Veins, Shafts
		if group then
			part.Name = if MULTI_KEY[group] then group .. (key or "") else group
		end
	end
	local host, nMarkers = addMarkers(model, pivot, ARENA.markers)
	for k, v in ARENA.attrs do
		host:SetAttribute(k, v)
	end
	local nLights = 0
	if CREATE_LIGHTS then
		for _, ls in LIGHTS do
			local att = host:FindFirstChild(ls.marker)
			if att and att:IsA("Attachment") then
				local l: Light = if ls.class == "SpotLight" then Instance.new("SpotLight") else Instance.new("PointLight")
				l.Name = ls.marker
				l.Brightness = ls.brightness
				l.Shadows = ls.shadows
				l.Color = Color3.fromHex(ls.ice)
				l:SetAttribute("MET_IceColor", ls.ice)
				l:SetAttribute("MET_ObsidianColor", ls.obsidian)
				l:SetAttribute("MET_RarityColor", ls.rarity)
				if l:IsA("SpotLight") then
					l.Range = ls.range
					l.Angle = ls.angle or 45
					l.Face = Enum.NormalId.Front -- l'Attachment regarde la cible (LookVector)
				elseif l:IsA("PointLight") then
					l.Range = ls.range
				end
				l.Parent = att
				nLights += 1
			end
		end
	end
	local nCols = addColliders(model, pivot, ARENA.colliders)
	setArenaLook(model, "Ice")
	model:SetAttribute("MET_AssetName", ARENA_NAME)
	local msg = `{#meshes} MeshParts, {nMarkers} repères, {nLights} lumières, {nCols} Parts de collision, look Ice`
	if MAKE_OBSIDIAN_COPY then
		local parent = model.Parent
		local copyName = ARENA_NAME .. "_Obsidian"
		if parent and parent:FindFirstChild(copyName) == nil then
			local copy = model:Clone()
			copy.Name = copyName
			setArenaLook(copy, "Obsidian")
			copy.Parent = parent
			msg ..= ` ; copie {copyName} (look Obsidian)`
		end
	end
	return msg
end

local function finishPlinth(model: Model): string
	local pivot = model:GetPivot()
	local meshes = meshesOf(model)
	for _, part in meshes do
		prep(part)
		local group, key = splitName(part)
		if key then
			local lk = ARENA_LOOKS.Ice[key]
			if lk then
				applyLook(part, lk)
			end
			local ob = ARENA_LOOKS.Obsidian[key]
			if ob then
				part:SetAttribute("MET_Obsidian_Color", ob.color)
				part:SetAttribute("MET_Obsidian_Material", ob.material)
				part:SetAttribute("MET_Obsidian_Transparency", ob.transparency)
				part:SetAttribute("MET_Obsidian_Reflectance", ob.reflectance)
			end
		end
		if group then
			part.Name = group -- Body, Top, Glow
		end
		if group == "Glow" then
			part.CastShadow = false
			part:SetAttribute("MET_RarityColor", true)
		end
	end
	local _, n = addMarkers(model, pivot, PLINTH.markers)
	model:SetAttribute("MET_AssetName", PLINTH_NAME)
	return `{#meshes} MeshParts, {n} repères`
end

local function buildChest(kit: Model, rarity: string, dest: Folder): string
	local pivot = kit:GetPivot()
	local keep: { [string]: boolean } = {}
	for _, g in SHARED do
		keep[g] = true
	end
	for _, g in TIER_PARTS[rarity] do
		keep[g] = true
	end
	local model = Instance.new("Model")
	model.Name = rarity
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	local base: MeshPart? = nil
	local lidMain: MeshPart? = nil
	local glow: MeshPart? = nil
	local n = 0
	for _, src in meshesOf(kit) do
		local group, key = splitName(src)
		if group == nil or key == "Anchor" or not keep[group] then
			continue
		end
		local part = src:Clone()
		prep(part)
		part.Transparency = 0
		part:SetAttribute("MET_Group", group)
		local lk = CHEST_LOOKS[rarity][group]
		if group == "Glow" then
			part.Material = Enum.Material.Neon
			part.Color = GLOW_REST
			part.CastShadow = false
			part.Name = "Glow"
			glow = part
		elseif group == "Seam" then
			-- liseré entre caisse et couvercle : couleur de la rareté, allumé même fermé (designs du créateur)
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromHex(RARITY_COLOR[rarity])
			part.CastShadow = false
			part.Name = "Seam"
			part:SetAttribute("MET_RarityColor", true)
		elseif lk then
			applyLook(part, lk)
			part.Name = if group == "Body" then "Base" elseif group == "Lid" then "LidShell" else group
		end
		local cyc = COLOR_CYCLE[rarity]
		if cyc and cyc[group] then
			part:SetAttribute("MET_ColorCycle", cyc[group])
		end
		if rarity == "Common" and (group == "Body" or group == "Lid") then
			local ok, err = pcall(function()
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = WOOD_MAPS[1]
				sa.NormalMap = WOOD_MAPS[2]
				sa.RoughnessMap = WOOD_MAPS[3]
				sa.Parent = part
			end)
			if not ok then
				warn(`[MET] SurfaceAppearance refusée ({rarity}.{part.Name}) : {err}`)
			end
		end
		if group == "Body" then
			base = part
		end
		if group == "Lid" then
			lidMain = part
		end
		part.Parent = if LID_GROUPS[group] then lid else model
		n += 1
	end
	if base == nil or lidMain == nil or glow == nil then
		model:Destroy()
		lid:Destroy()
		return `{rarity} : Base, couvercle ou Glow introuvable, coffre non construit`
	end
	local basePart = base :: MeshPart
	local lidPart = lidMain :: MeshPart
	local glowPart = glow :: MeshPart
	model.PrimaryPart = basePart
	basePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)
	local hingeWorld = pivot * KIT.hinge
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Parent = basePart
	hinge.WorldCFrame = hingeWorld
	lid.PrimaryPart = lidPart
	lidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)
	lid.Parent = model
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = LIDLIGHT[rarity][2]
	light.Shadows = false
	light.Color = Color3.fromHex(RARITY_COLOR[rarity])
	light:SetAttribute("MET_OpenBrightness", LIDLIGHT[rarity][1])
	light.Parent = glowPart
	addColliders(model, pivot, KIT.colliders)
	addMarkers(model, pivot, KIT.markers)
	model:SetAttribute("ChestRarity", rarity)
	model:SetAttribute("RarityColor", RARITY_COLOR[rarity])
	model:SetAttribute("MET_AssetName", "MET_ChestArena_Chest_" .. rarity)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	model:SetAttribute("ArenaLook", if rarity == "Limited" then "Obsidian" else "Ice")
	model.WorldPivot = pivot
	model.Parent = dest
	return `{rarity} : {n} MeshParts (couvercle {#lid:GetChildren()} pièces)`
end

local function finishKit(kit: Model): string
	for _, part in meshesOf(kit) do
		prep(part)
		local _, key = splitName(part)
		if key == "Anchor" then
			part.Transparency = 1
			part.CastShadow = false
		end
	end
	kit:SetAttribute("MET_AssetName", KIT_NAME)
	kit:SetAttribute("MET_Source", true)
	local parent = kit.Parent
	if parent == nil then
		return "kit sans parent : rien construit"
	end
	local dest = parent:FindFirstChild("Chests")
	if dest == nil then
		local f = Instance.new("Folder")
		f.Name = "Chests"
		f.Parent = parent
		dest = f
	end
	local lines = {}
	for _, rarity in CHEST_ORDER do
		if (dest :: Instance):FindFirstChild(rarity) then
			table.insert(lines, `{rarity} : déjà construit, rien refait`)
		else
			table.insert(lines, buildChest(kit, rarity, dest :: Folder))
		end
	end
	return table.concat(lines, " | ")
end

local recording = ChangeHistoryService:TryBeginRecording("MET : finition de l'arène des coffres")
local done = 0
for _, root in Selection:Get() do
	if not root:IsA("Model") then
		warn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local stored = model:GetAttribute("MET_AssetName")
	local assetName = if typeof(stored) == "string" then stored else model.Name
	if model:FindFirstChild("Markers") and assetName ~= KIT_NAME then
		warn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)
		continue
	end
	local msg: string
	if assetName == ARENA_NAME then
		msg = finishArena(model)
	elseif assetName == PLINTH_NAME then
		msg = finishPlinth(model)
	elseif assetName == KIT_NAME then
		msg = finishKit(model)
	else
		warn(`[MET] Ignoré (modèle inconnu) : {model:GetFullName()}`)
		continue
	end
	done += 1
	print(`[MET] {assetName} : {msg}`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Arène des coffres : {done} modèle(s) finis`)
