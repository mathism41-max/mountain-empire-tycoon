--!strict
-- AfterChaletModels (Config) : contrats de l'Art des chalets 2 et 3 (DEC-092) : morceaux, boîte, chantier, styles extérieurs et intérieurs. Propriétaire : lead-luau-developer.
--
-- FICHIER GÉNÉRÉ par tools/code/gen_after_chalet.py (ne pas modifier à la main : relancer le script ; `--check`
-- vérifie que ce fichier = les JSON). Sources : assets/models/chalet_refuge/refuge_styles.json et
-- assets/models/chalet_lac/lac_styles.json (art-blender-artist), fiches docs/reports/import-refuge-foret-2026-12-09.md
-- et import-lac-gele-2026-12-09.md.
-- Repère : celui du pivot commun du chalet (studs Roblox, façade vers -Z) ; tous les morceaux et habillages se posent
-- au MÊME CFrame (repère `_Anchor`). Meubles : `pos` dans ce repère, `rotY` en degrés autour de Y.
-- Palette : la 1re règle dont `match` est trouvé (recherche simple) dans « nom de la MeshPart .. "_" » s'applique
-- (Utilities/AfterChaletRules.PaletteRule). `tint` : SurfaceAppearance.Color d'une pièce texturée (Part.Color
-- sinon) ; `color` : Part.Color ; `maps` : images de la SurfaceAppearance d'une autre clé avant la teinte ; `hide` :
-- pièce invisible, sans collision. Recoloration d'un meuble : clé (fin du nom de la MeshPart) -> couleur.
-- Placement dans la vallée, prix, sauvegarde : Config/AfterChalet, Config/EconomyAfterChalet, Utilities/AfterChaletRules.

export type PaletteRule = { match: string, tint: Color3?, color: Color3?, maps: string?, hide: boolean? }

export type ExteriorStyle = {
	id: string,
	name: string,
	free: boolean,
	overlay: string?, -- habillage posé au même CFrame (nil : aucun)
	roofLift: number, -- studs : `liftModel` soulevé d'autant
	liftModel: string?,
	hidePieces: { string }, -- morceaux non posés avec ce style
	palette: { PaletteRule },
}

export type InteriorItem = { asset: string, pos: Vector3, rotY: number, recolor: { [string]: Color3 } }

export type InteriorStyle = {
	id: string,
	name: string,
	free: boolean,
	palette: { PaletteRule }, -- appliquée aux morceaux posés (plancher)
	items: { InteriorItem },
}

export type ChaletModels = {
	id: string,
	pieces: { string }, -- ordre d'achat (morceau n = pieces[n])
	trailPost: string?, -- poteau du sentier rapide (modèle autonome, posé à un repère)
	boxMin: Vector3, -- boîte commune (studs, repère du pivot)
	boxMax: Vector3,
	scaffold: string, -- échafaudage du chantier (repères Scaffold_*)
	piles: { string }, -- tas du chantier (repères Piles_1, Piles_2...)
	removeAtPiece: number, -- chantier retiré à l'achat de ce morceau
	exterior: { ExteriorStyle },
	interior: { InteriorStyle },
}

local REFUGE: ChaletModels = {
	id = "Refuge",
	pieces = {
		"MET_Refuge_01_Foundation",
		"MET_Refuge_02_LogWalls",
		"MET_Refuge_03_Roof",
		"MET_Refuge_04_CommonRoom",
		"MET_Refuge_05_SnowshoeRelay",
		"MET_Refuge_06_Kennel",
		"MET_Chalet_TrailPost",
	},
	trailPost = "MET_Chalet_TrailPost",
	boxMin = Vector3.new(-36, 0, -28),
	boxMax = Vector3.new(36, 58, 28),
	scaffold = "MET_SummitChalet_Scaffold_A",
	piles = { "MET_Refuge_LogPile", "MET_SummitChalet_Piles_B" },
	removeAtPiece = 3,
	exterior = {
		{
			id = "RusticLogs",
			name = "Rondins bruts",
			free = true,
			overlay = nil,
			roofLift = 0,
			liftModel = "MET_Refuge_03_Roof",
			hidePieces = {},
			palette = {},
		},
		{
			id = "Trapper",
			name = "Cabane de trappeur",
			free = false,
			overlay = "MET_Refuge_Style_Trapper",
			roofLift = 0,
			liftModel = "MET_Refuge_03_Roof",
			hidePieces = {},
			palette = {
				{ match = "_Logs_WoodLight", tint = Color3.fromHex("7C6A58") },
				{ match = "_Shutters_Timber", color = Color3.fromHex("2E241C") },
				{ match = "_Stone_", tint = Color3.fromHex("8C8780") },
				{ match = "_WoodLight_", tint = Color3.fromHex("9A8A78") },
				{ match = "_WoodDark_", tint = Color3.fromHex("8A7A6A") },
			},
		},
		{
			id = "GrandLodge",
			name = "Grand lodge",
			free = false,
			overlay = "MET_Refuge_Style_GrandLodge",
			roofLift = 9.6,
			liftModel = "MET_Refuge_03_Roof",
			hidePieces = {},
			palette = {
				{ match = "_Logs_WoodLight", tint = Color3.fromHex("F4CB94") },
				{ match = "_Shutters_Timber", color = Color3.fromHex("3C6B4E") },
				{ match = "_Stone_", tint = Color3.fromHex("E8E2D6") },
				{ match = "_Timber_", color = Color3.fromHex("5A3A24") },
			},
		},
	},
	interior = {
		{
			id = "CommonRoom",
			name = "Salle commune",
			free = true,
			palette = {},
			items = {
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(-14, 3.6, -4.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-14, 3.6, -1.8),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-14, 3.6, -7.2),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(-14, 3.6, 6.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-14, 3.6, 9.2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-14, 3.6, 3.8),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(16.5, 3.6, -4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(16.5, 3.6, -1.3),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(16.5, 3.6, -6.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chandelier_Antler",
					pos = Vector3.new(-14, 8.83, -4.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chandelier_Antler",
					pos = Vector3.new(-14, 8.83, 6.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(16.5, 7.32, -4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BootRack",
					pos = Vector3.new(-8, 3.6, -10.54),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BootRack",
					pos = Vector3.new(8, 3.6, -10.54),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Skis_Wall",
					pos = Vector3.new(-23.74, 3.6, 8),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Skis_Wall",
					pos = Vector3.new(-23.74, 3.6, -2),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Bookcase",
					pos = Vector3.new(23.69, 3.6, 8),
					rotY = 90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Buffet",
					pos = Vector3.new(-4, 3.6, 18.44),
					rotY = 0,
					recolor = {},
				},
			},
		},
		{
			id = "StoveCorner",
			name = "Coin du poêle",
			free = false,
			palette = {},
			items = {
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(5, 3.6, -1.4),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(5, 3.6, 9.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(3, 5.45, -1.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(7.2, 5.45, 9.4),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(-1.2, 3.6, 4),
					rotY = -90,
					recolor = { LeatherTan = Color3.fromHex("6E4A30") },
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(11.6, 3.6, 3),
					rotY = 90,
					recolor = { LeatherTan = Color3.fromHex("6E4A30") },
				},
				{
					asset = "MET_KitV_Plaid",
					pos = Vector3.new(-1, 6.5, 3.1),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Rug_8",
					pos = Vector3.new(-13, 3.6, -1.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_CoffeeTable",
					pos = Vector3.new(-13, 3.6, -1.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(-13, 3.6, -6.3),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(-19.2, 3.6, -1.5),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(-6.6, 3.65, -1.5),
					rotY = 90,
					recolor = {},
				},
				{
					asset = "MET_KitV_Woodpile_4",
					pos = Vector3.new(-23.54, 3.6, 2),
					rotY = -90,
					recolor = { Snow = Color3.fromHex("4A3222") },
				},
				{
					asset = "MET_KitV_Woodpile_4",
					pos = Vector3.new(-23.54, 3.6, -3),
					rotY = -90,
					recolor = { Snow = Color3.fromHex("4A3222") },
				},
				{
					asset = "MET_KitV_Woodpile_4",
					pos = Vector3.new(9.2, 3.6, 6.6),
					rotY = 0,
					recolor = { Snow = Color3.fromHex("4A3222") },
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(-13, 5.8, -1.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(2.4, 3.6, 0.8),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Skis_Wall",
					pos = Vector3.new(-23.74, 3.6, 9),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(16.5, 3.6, -4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(13.5, 3.6, -1.3),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(13.5, 3.6, -6.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(16.5, 3.6, -1.3),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(16.5, 3.6, -6.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(19.5, 3.6, -1.3),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(19.5, 3.6, -6.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(16.5, 7.32, -4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Buffet",
					pos = Vector3.new(-4, 3.6, 18.44),
					rotY = 0,
					recolor = {},
				},
			},
		},
		{
			id = "Scandi",
			name = "Scandinave clair",
			free = false,
			palette = {
				{ match = "_Floor_WoodDark", tint = Color3.fromHex("F2DEC0"), maps = "WoodLight" },
			},
			items = {
				{
					asset = "MET_KitIn_Rug_8",
					pos = Vector3.new(-13, 3.6, -1),
					rotY = 0,
					recolor = { Cushion = Color3.fromHex("C9BFAE"), RugRed = Color3.fromHex("E9E2D4") },
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(-13, 3.6, -5.6),
					rotY = 180,
					recolor = {
						LeatherTan = Color3.fromHex("ECE6DC"),
						Plaid = Color3.fromHex("D8D0C2"),
						PlaidDark = Color3.fromHex("B9AE9C"),
						WoodDark = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(-13, 3.6, 3.6),
					rotY = 0,
					recolor = {
						LeatherTan = Color3.fromHex("ECE6DC"),
						Plaid = Color3.fromHex("D8D0C2"),
						PlaidDark = Color3.fromHex("B9AE9C"),
						WoodDark = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_CoffeeTable",
					pos = Vector3.new(-13, 3.6, -1),
					rotY = 0,
					recolor = { WoodDark = Color3.fromHex("F2DEC0"), WoodLight = Color3.fromHex("F2DEC0") },
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(-19.4, 3.6, -1),
					rotY = -90,
					recolor = { LeatherTan = Color3.fromHex("ECE6DC"), WoodDark = Color3.fromHex("F2DEC0") },
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(-6.8, 3.65, -1),
					rotY = 90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(5, 3.65, -0.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(-19.2, 3.6, -6.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(-6.8, 3.6, 4.8),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(-22.44, 3.6, -9.44),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(22.44, 3.6, -9.44),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(-6, 3.6, -9.44),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Bookcase",
					pos = Vector3.new(23.69, 3.6, 8),
					rotY = 90,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Frame_L",
					pos = Vector3.new(-24.39, 8.6, 9),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Frame_L",
					pos = Vector3.new(-24.39, 8.6, 5.6),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(16.5, 3.6, -4),
					rotY = 0,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(13.5, 3.6, -1.3),
					rotY = 0,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(13.5, 3.6, -6.7),
					rotY = 180,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(16.5, 3.6, -1.3),
					rotY = 0,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(16.5, 3.6, -6.7),
					rotY = 180,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(19.5, 3.6, -1.3),
					rotY = 0,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Chair_Inn",
					pos = Vector3.new(19.5, 3.6, -6.7),
					rotY = 180,
					recolor = {
						Timber = Color3.fromHex("C8A882"),
						WoodDark = Color3.fromHex("F2DEC0"),
						WoodLight = Color3.fromHex("F2DEC0"),
					},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(16.5, 7.32, -4),
					rotY = 0,
					recolor = {},
				},
			},
		},
	},
}

local LAKE: ChaletModels = {
	id = "Lake",
	pieces = {
		"MET_LakeChalet_01_Stilts",
		"MET_LakeChalet_02_Walls",
		"MET_LakeChalet_03_Roof",
		"MET_LakeChalet_04_Pontoon",
		"MET_LakeChalet_05_FishingHuts",
		"MET_LakeChalet_06_Salon",
	},
	trailPost = "MET_Chalet_TrailPost",
	boxMin = Vector3.new(-42, 0, -32),
	boxMax = Vector3.new(42, 60, 32),
	scaffold = "MET_SummitChalet_Scaffold_A",
	piles = { "MET_Refuge_LogPile", "MET_SummitChalet_Piles_A" },
	removeAtPiece = 3,
	exterior = {
		{
			id = "Fisher",
			name = "Pêcheur",
			free = true,
			overlay = nil,
			roofLift = 0,
			liftModel = nil,
			hidePieces = {},
			palette = {},
		},
		{
			id = "GlassHouse",
			name = "Maison de verre",
			free = false,
			overlay = "MET_LakeChalet_Style_GlassHouse",
			roofLift = 0,
			liftModel = nil,
			hidePieces = { "MET_LakeChalet_03_Roof" },
			palette = {
				{ match = "_Shutters_", hide = true },
				{ match = "_WoodDark_", tint = Color3.fromHex("9C9690") },
			},
		},
		{
			id = "Manor",
			name = "Manoir du lac",
			free = false,
			overlay = "MET_LakeChalet_Style_Manor",
			roofLift = 0,
			liftModel = nil,
			hidePieces = {},
			palette = {
				{ match = "_Stone_", tint = Color3.fromHex("F2ECE0") },
				{ match = "_Shutters_Timber", color = Color3.fromHex("2B3A55") },
				{ match = "_WoodDark_", tint = Color3.fromHex("E0B27C"), maps = "WoodLight" },
			},
		},
	},
	interior = {
		{
			id = "Pontoon",
			name = "Ponton",
			free = true,
			palette = {},
			items = {
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(-12, 6.4, -2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-12, 6.4, 0.7),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-12, 6.4, -4.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(12, 6.4, -2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(12, 6.4, 0.7),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(12, 6.4, -4.7),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(-12, 6.4, 9),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-12, 6.4, 11.7),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(-12, 6.4, 6.3),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Stove_Iron",
					pos = Vector3.new(-25.4, 6.4, 3),
					rotY = -90,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Oars_Net",
					pos = Vector3.new(-4, 10.4, 18.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Oars_Net",
					pos = Vector3.new(8, 10.4, 18.4),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(-12, 10.12, -2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(12, 10.12, -2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(-12, 10.12, 9),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Buffet",
					pos = Vector3.new(18, 6.4, 17.6),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Skis_Wall",
					pos = Vector3.new(25.9, 6.4, 10),
					rotY = 90,
					recolor = {},
				},
				{
					asset = "MET_KitV_Woodpile_4",
					pos = Vector3.new(-25.7, 6.4, -4),
					rotY = -90,
					recolor = { Snow = Color3.fromHex("4A3222") },
				},
			},
		},
		{
			id = "Panorama",
			name = "Salon panoramique",
			free = false,
			palette = {},
			items = {
				{
					asset = "MET_KitIn_Fireplace_Hanging",
					pos = Vector3.new(0, 6.4, -6),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Rug_8",
					pos = Vector3.new(0, 6.4, -0.5),
					rotY = 0,
					recolor = { Cushion = Color3.fromHex("8A7A62"), RugRed = Color3.fromHex("D9CDB8") },
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(-5, 6.4, 2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(5, 6.4, 2),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_CoffeeTable",
					pos = Vector3.new(0, 6.4, -1),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(-10, 6.4, -3.5),
					rotY = -60,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(10, 6.4, -3.5),
					rotY = 60,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(-10, 6.45, -6.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(10, 6.45, -6.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(-11.5, 6.4, 2.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(11.5, 6.4, 2.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(-24, 6.4, -10.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(24, 6.4, -10.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Bookcase",
					pos = Vector3.new(-6, 6.4, 17.85),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Bookcase",
					pos = Vector3.new(6, 6.4, 17.85),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(17, 6.4, 9),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(17, 6.4, 11.7),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_BenchLong",
					pos = Vector3.new(17, 6.4, 6.3),
					rotY = 180,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(17, 10.12, 9),
					rotY = 0,
					recolor = {},
				},
			},
		},
		{
			id = "IceHall",
			name = "Grand salon des glaces",
			free = false,
			palette = {
				{ match = "_Floor_WoodDark", tint = Color3.fromHex("EFE3CF"), maps = "WoodLight" },
			},
			items = {
				{
					asset = "MET_KitIn_Chandelier_Crystal",
					pos = Vector3.new(-8, 11.3, 0),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Chandelier_Crystal",
					pos = Vector3.new(8, 11.3, 0),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Rug_8",
					pos = Vector3.new(0, 6.4, 0),
					rotY = 0,
					recolor = { Cushion = Color3.fromHex("EAF2F8"), RugRed = Color3.fromHex("8EB8D6") },
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(0, 6.4, 4.4),
					rotY = 0,
					recolor = {
						LeatherTan = Color3.fromHex("8EB8D6"),
						Plaid = Color3.fromHex("EAF2F8"),
						PlaidDark = Color3.fromHex("C9DCEB"),
						WoodDark = Color3.fromHex("EFE3CF"),
					},
				},
				{
					asset = "MET_KitIn_Sofa_Plaid",
					pos = Vector3.new(0, 6.4, -4.4),
					rotY = 180,
					recolor = {
						LeatherTan = Color3.fromHex("8EB8D6"),
						Plaid = Color3.fromHex("EAF2F8"),
						PlaidDark = Color3.fromHex("C9DCEB"),
						WoodDark = Color3.fromHex("EFE3CF"),
					},
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(-6, 6.4, 0),
					rotY = -90,
					recolor = { LeatherTan = Color3.fromHex("EAF2F8"), WoodDark = Color3.fromHex("EFE3CF") },
				},
				{
					asset = "MET_KitIn_Armchair_Club",
					pos = Vector3.new(6, 6.4, 0),
					rotY = 90,
					recolor = { LeatherTan = Color3.fromHex("EAF2F8"), WoodDark = Color3.fromHex("EFE3CF") },
				},
				{
					asset = "MET_KitIn_CoffeeTable",
					pos = Vector3.new(0, 6.4, 0),
					rotY = 0,
					recolor = { WoodDark = Color3.fromHex("EFE3CF"), WoodLight = Color3.fromHex("EFE3CF") },
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(-14, 6.45, -6),
					rotY = 30,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Sheepskin",
					pos = Vector3.new(14, 6.45, -6),
					rotY = -30,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(-24, 6.4, -10.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Plant_Pot",
					pos = Vector3.new(24, 6.4, -10.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(-11, 6.4, -9.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_FloorLamp",
					pos = Vector3.new(11, 6.4, -9.5),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Frame_L",
					pos = Vector3.new(-5, 11.4, 18.55),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Frame_L",
					pos = Vector3.new(5, 11.4, 18.55),
					rotY = 0,
					recolor = {},
				},
				{
					asset = "MET_KitIn_Bookcase",
					pos = Vector3.new(25.85, 6.4, 9),
					rotY = 90,
					recolor = {
						Timber = Color3.fromHex("C9B79A"),
						WoodDark = Color3.fromHex("EFE3CF"),
						WoodLight = Color3.fromHex("EFE3CF"),
					},
				},
				{
					asset = "MET_KitIn_TableLong",
					pos = Vector3.new(17, 6.4, 9),
					rotY = 0,
					recolor = { Timber = Color3.fromHex("C9B79A"), WoodDark = Color3.fromHex("EFE3CF") },
				},
				{
					asset = "MET_KitIn_Lantern_Storm",
					pos = Vector3.new(17, 10.12, 9),
					rotY = 0,
					recolor = {},
				},
			},
		},
	},
}

local function deepFreeze(value: any)
	if typeof(value) == "table" and not table.isfrozen(value) then
		for _, child in value do
			deepFreeze(child)
		end
		table.freeze(value)
	end
end

local Models: { [string]: ChaletModels } = {
	Refuge = REFUGE,
	Lake = LAKE,
}
deepFreeze(Models)

return Models
