--!strict
-- V1Look (Config) : aspect des bâtiments par étapes de la V1 (DEC-060, DEC-066 ; lot V1-2 : école de ski) : emplacements, modèle de l'Art de chaque étape et blocs de secours, terrain des débutants et tapis, échafaudages, réglages des effets client (tapis, élèves, moniteurs). Propriétaire : lead-luau-developer.
--
-- Valeurs de jeu (prix, élèves, cours, primes) : Config/EconomyAlpha.V1 ; positions : Config/ValleyTemplate
-- (Emplacements School_A / School_B, SchoolGround). Fiches de l'Art : docs/reports/import-v1-school-2026-12-08.md et
-- import-v1-beginner-2026-12-08.md (repères `Belt_0..3`, `Carpet_1`, `GroomFrom` / `GroomTo`, `Beginner_*`,
-- `Instructor_*`, `Kids_*`, `Scaffold_*`, `Pile_*`, pièces `*_Groomed_*`, `*_Worksite_*`, `*_RailLight_*`).
-- Repère d'un bâtiment (comme le village) : centre de l'emplacement, au sol, façade vers -Z local tournée du cran du
-- site. Les étapes d'un bâtiment partagent ce repère et S'AJOUTENT (même pivot `_Anchor` 48 × 30 × 40 pour l'école).
-- Un modèle `MET_Assets.<Dossier>.<Nom>` absent : boîtes grises sans collision (attribut VillagePlaceholder) ; le
-- moteur (Services/V1Service) ne casse jamais faute de modèle.
-- Seuls les bâtiments présents dans `Buildings` ont des plaques (lots V1-2 : School ; V1-3 : AltBar et Treehouse ;
-- V1-4 : Hotel ; V1-6 : SchoolL2 et HotelL2, annexes posées à côté du bâtiment fini, voir `annex`).

local EconomyAlpha = require(script.Parent.EconomyAlpha)
local Village = require(script.Parent.Village)

type VillagePiece = Village.VillagePiece
type VillageBox = Village.VillageBox

export type V1StepLook = {
	appear: Village.VillageAppear, -- "Rise" : sort de la neige ; "Drop" : descend en place
	pieces: { VillagePiece },
}

-- Terrain fixe d'un bâtiment (école : terrain des débutants + tapis), posé avec l'étape `fromStep`.
export type V1GroundLook = {
	fromStep: number,
	piece: VillagePiece, -- posé sur ValleyTemplate.SchoolGround
	carpet: VillagePiece, -- posé au repère `Carpet_1` du terrain (repli : carpetFallback) ; ses boîtes = repli gris
	carpetFallback: CFrame, -- repère du terrain
	-- 2026-12-10 (palier 1 « bois », DEC-077) : modèle du tapis par version (1 = blocs bois, 2 = actuel, 3 = réaliste),
	-- mêmes pivot, repères et collisions ; essayés dans l'ordre de V1Rules.LookPaths(carpetLooks, carpetVersion), puis
	-- `carpet.asset`, puis les boîtes de `carpet`. nil : `carpet` seul.
	carpetLooks: { [number]: string }?,
	carpetVersion: number?, -- version montrée (pas encore de plaque d'apparence « Tapis » : prix à fixer par l'Économie)
	-- Enseignes vierges des modèles du tapis (pièce cherchée par nom) : texte posé face -Z du repère du tapis (la file).
	carpetSigns: { { part: string, text: string } }?,
}

-- Lot V1-6 : annexe d'un agrandissement (école niv. 2, hôtel niv. 2), posée à côté du bâtiment de base FINI, sur son site
-- (même cran, même façade). `offsets[site]` : décalage du centre de l'annexe dans le repère du bâtiment de base (studs ;
-- +X = droite en regardant la façade, +Z = derrière) ; `size` : emprise L × P de l'annexe (studs), la même pour les deux
-- étapes ; ses pièces (`at` = 0) sont posées sur son centre. Contrôles : tools/studio/check_village_footprints.py (§11).
export type V1AnnexLook = {
	size: Vector2,
	offsets: { Vector3 }, -- un par site du bâtiment de base (1 = A, 2 = B)
}

export type V1BuildingLook = {
	annex: V1AnnexLook?, -- agrandissement seulement ; nil : étapes posées sur l'emplacement du bâtiment lui-même
	sites: { string }, -- identifiants de ValleyTemplate.Emplacements ; rang = site (1 = A, 2 = B, 3 = C)
	icon: string, -- clé d'icône de la plaque (PadAttributes.Icon)
	previewShare: number, -- plaque grise (Locked) montrée dès cette part du nombre de clients du déblocage
	steps: { V1StepLook },
	scaffoldUntil: number, -- échafaudages et tas de l'étape 1 gardés jusqu'à cette étape incluse (retirés après)
	scaffoldOffsets: { Vector3 }, -- repli sans repères `Scaffold_*` / `Pile_*` sur le modèle de l'étape 1
	scaffoldPiles: { string }, -- tas n° n (repère `Pile_<n>`)
	worksiteHiddenFrom: number?, -- pièces `*Worksite*` de l'étape 1 cachées dès cette étape (échelle)
	spawnMarker: string?, -- cabane : repère de la dernière étape qui porte le point d'apparition
	spawnFallback: CFrame?, -- repère sans modèle (repère du bâtiment)
	ground: V1GroundLook?,
}

local GREY = Color3.fromRGB(150, 150, 150)
local WOOD = Color3.fromRGB(138, 90, 52) -- #8A5A34
local TIMBER = Color3.fromRGB(74, 48, 32) -- #4A3020
local ROOF = Color3.fromRGB(59, 63, 70) -- #3B3F46
local SNOW = Color3.fromRGB(238, 243, 250) -- #EEF3FA
local RUBBER = Color3.fromRGB(28, 28, 30) -- #1C1C1E
local BLUE = Color3.fromRGB(47, 111, 214) -- #2F6FD6 (PisteBlue : moniteurs, Art Bible §29)
local WARM = Color3.fromRGB(255, 182, 92) -- #FFB65C

local function box(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, color: Color3?): VillageBox
	return table.freeze({ center = Vector3.new(cx, cy, cz), size = Vector3.new(sx, sy, sz), color = color or GREY })
end

local function glow(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, color: Color3): VillageBox
	return table.freeze({ center = Vector3.new(cx, cy, cz), size = Vector3.new(sx, sy, sz), color = color, neon = true })
end

local function piece(path: string, boxes: { VillageBox }): VillagePiece
	return table.freeze({ asset = path, at = Vector3.zero, boxes = table.freeze(boxes) })
end

local SCHOOL: V1BuildingLook = {
	sites = { "School_A", "School_B" },
	icon = "School",
	previewShare = 0.5, -- plaque grise « 1 500 clients » visible dès 750 clients (choix réversible du Lead)
	steps = {
		-- 1. Terrain des débutants et tapis : dalle, soubassement, plancher à moitié posé, poteaux (+ terrain fixe).
		{
			appear = "Rise",
			pieces = {
				piece("School/MET_School_Building_1", {
					box(0, 0.5, 0, 30, 1, 24, GREY),
					box(-13, 5, -10, 1, 10, 1, TIMBER),
					box(13, 5, -10, 1, 10, 1, TIMBER),
					box(-13, 5, 10, 1, 10, 1, TIMBER),
					box(13, 5, 10, 1, 10, 1, TIMBER),
				}),
			},
		},
		-- 2. Chalet de l'école : murs de madriers, casiers à skis, drapeaux.
		{
			appear = "Rise",
			pieces = {
				piece("School/MET_School_Building_2", {
					box(0, 7.9, 0, 28, 10.2, 22, WOOD),
					box(18, 3.5, 1, 6, 7, 10, BLUE),
				}),
			},
		},
		-- 3. Toit, balcon, enseigne, mât du point de rassemblement.
		{
			appear = "Drop",
			pieces = {
				piece("School/MET_School_Building_3", {
					box(0, 18, 0, 31, 9, 25, ROOF),
					glow(0, 11.8, -11.5, 14, 0.6, 0.4, WARM),
					box(16, 5, -13.3, 0.6, 10, 0.6, BLUE),
				}),
			},
		},
	},
	scaffoldUntil = 2, -- DEC-060 : chantier visible entre les étapes ; retirés à l'étape 3 (fiche de l'Art)
	scaffoldOffsets = { Vector3.new(-7, 0, 17.62), Vector3.new(7, 0, 17.62) },
	scaffoldPiles = { "Buildings/MET_SummitChalet_Piles_A", "Buildings/MET_SummitChalet_Piles_B" }, -- pierres, rondins
	worksiteHiddenFrom = 3,
	ground = {
		fromStep = 1,
		piece = piece("School/MET_School_Ground_A", {
			box(0, 0.15, 0, 100, 0.3, 150, SNOW),
			box(0, 4.4, 40, 74, 8.8, 40, SNOW),
		}),
		carpet = piece("School/MET_School_Carpet_A", {
			box(0, 0.5, 1, 3.2, 1, 120, RUBBER),
		}),
		carpetFallback = CFrame.new(33, 0, -7),
		-- Fiche docs/reports/import-palier1-bois-2026-12-10.md. Version 1 montrée (DEC-077 : le palier 1 est en bois) ;
		-- choix réversible du Lead : remettre 2 pour revoir le tapis actuel. Les trois modèles restent en stock.
		carpetLooks = table.freeze({
			[1] = "School/MET_School_Carpet_A_Look1",
			[2] = "School/MET_School_Carpet_A",
			[3] = "School/MET_School_Carpet_A_Look3",
		}),
		carpetVersion = 1,
		carpetSigns = table.freeze({
			table.freeze({ part = "MET_School_Carpet_A_Look1_Sign_BlockSand", text = "Tapis débutants" }),
			table.freeze({ part = "MET_School_Carpet_A_Look3_Sign_WoodLight", text = "Tapis débutants" }),
		}),
	},
}

-- Hôtel (lot V1-4, CONTENU_V1 §3.5) : 3 étapes sur le même pivot `_Anchor` (64 × 66 × 44 studs ; fiche de l'Art
-- docs/reports/import-v1-hotel-2026-12-08.md). Étape 1 : rez de pierre, échafaudages, grue (pièces `*_Worksite_*`) ;
-- étape 2 : 2 étages de bois et balcons ; étape 3 : toit, enseigne (repère `Sign`), vitres, valises. La grue, les
-- échafaudages et les tas (étape 1) restent jusqu'à l'étape 2 et disparaissent à l'étape 3.
local STONE = Color3.fromRGB(140, 140, 136) -- #8C8C88

local HOTEL: V1BuildingLook = {
	sites = { "Hotel_A", "Hotel_B" },
	icon = "Hotel",
	previewShare = 0.5, -- plaque grise dès 3 000 clients ; la condition du Guide (3 flocons) garde la plaque visible
	steps = {
		-- 1. Fondations et rez : dalle, rez de pierre, grue (mât) en repli.
		{
			appear = "Rise",
			pieces = {
				piece("Hotel/MET_Hotel_1", {
					box(0, 0.5, 0, 56, 1, 40, GREY),
					box(0, 7, 0, 44, 13, 26, STONE),
					box(24, 29, 16.5, 2.4, 58, 2.4, WARM),
				}),
			},
		},
		-- 2. Étages et balcons : deux étages de madriers.
		{
			appear = "Rise",
			pieces = {
				piece("Hotel/MET_Hotel_2", {
					box(0, 24.5, 0, 42, 21.5, 24, WOOD),
					box(0, 20, -13.6, 34, 0.8, 3.2, TIMBER),
				}),
			},
		},
		-- 3. Toit, enseigne, 1re nuit.
		{
			appear = "Drop",
			pieces = {
				piece("Hotel/MET_Hotel_3", {
					box(0, 40, 0, 48, 10, 32, ROOF),
					glow(20.6, 19.1, -11.3, 3.6, 4, 0.4, WARM),
					box(-3, 1, -15.3, 2, 2, 1.4, TIMBER),
				}),
			},
		},
	},
	scaffoldUntil = 2, -- DEC-060 : chantier visible entre les étapes ; retiré à l'étape 3
	-- Repli sans repères `Scaffold_*` (fiche de l'Art : côté gauche et arrière) ; tas aux coins avant.
	scaffoldOffsets = {
		Vector3.new(-24.92, 0, 11),
		Vector3.new(-24.92, 0, 3),
		Vector3.new(-8, 0, 20.12),
		Vector3.new(4, 0, 20.12),
	},
	scaffoldPiles = { "Buildings/MET_SummitChalet_Piles_A", "Buildings/MET_SummitChalet_Piles_B" },
	worksiteHiddenFrom = 3, -- grue et pièces `*_Worksite_*` cachées à l'étape 3
}

-- Bar d'altitude (lot V1-3, CONTENU_V1 §3.3) : 2 étapes sur le même pivot `_Anchor` (32 × 22 × 24 studs ; fiche de l'Art
-- docs/reports/import-v1-altbar-2026-12-08.md). Étape 1 : terrasse en bois, comptoir, parasols repliés, tas du grand chalet
-- (repères `Pile_1` / `Pile_2`) ; étape 2 : chalet, poêle (`Smoke_1`), braseros, guirlande, 2 skieurs au sommet. Sites
-- `AltBar_A`, `AltBar_B`, `AltBar_C` (40 à 70 m de la gare amont du télésiège). Les achats (25 % des skieurs du
-- télésiège, 4,50 €) sont ceux de la simulation (VisitorRules.AltBarSale), pas ceux de ce décor.
local ALTBAR: V1BuildingLook = {
	sites = { "AltBar_A", "AltBar_B", "AltBar_C" },
	icon = "AltBar",
	previewShare = 0.5, -- plaque grise dès 2 000 clients (visible quand le télésiège est posé)
	steps = {
		-- 1. Terrasse et comptoir.
		{
			appear = "Rise",
			pieces = {
				piece("AltBar/MET_AltBar_1", {
					box(0, 0.4, 0, 30, 0.8, 22, WOOD),
					box(8.5, 2.2, 6.4, 8, 2.8, 2, TIMBER),
				}),
			},
		},
		-- 2. Chalet, poêle, ouverture.
		{
			appear = "Rise",
			pieces = {
				piece("AltBar/MET_AltBar_2", {
					box(-4, 5.8, 3, 22, 10, 14, WOOD),
					box(-4, 12.2, 3, 24, 2.4, 16, ROOF),
					glow(-6.3, 11, 1.7, 7, 1.6, 0.4, WARM),
				}),
			},
		},
	},
	scaffoldUntil = 1, -- les tas de l'étape 1 (repères `Pile_*`) disparaissent à l'étape 2
	scaffoldOffsets = {}, -- aucun échafaudage : seulement les tas aux repères du modèle
	scaffoldPiles = { "Buildings/MET_SummitChalet_Piles_A", "Buildings/MET_SummitChalet_Piles_B" },
}

-- Cabane dans les arbres (lot V1-3, CONTENU_V1 §3.4) : 2 étapes sur le même pivot `_Anchor` (24 × 46 × 24 studs ; fiche de
-- l'Art docs/reports/import-v1-treehouse-2026-12-08.md). Étape 1 : sapins porteurs, plateforme à 11 studs, échelle de corde
-- (collision TrussPart `LadderTruss`), chantier (pièces `*_Worksite_*`) ; étape 2 : cabane, toit, lanterne, repère `Spawn`
-- (point d'apparition « Cabane », V1Service.GetSpawnCFrame). Sites `Treehouse_A`, `_B`, `_C` (crêtes).
local TREEHOUSE: V1BuildingLook = {
	sites = { "Treehouse_A", "Treehouse_B", "Treehouse_C" },
	icon = "Treehouse",
	previewShare = 0, -- aucune condition de clients : la plaque grise se montre dès que l'école est commencée
	steps = {
		-- 1. Plateforme et échelle : sapins, plancher à 11 studs, échelle.
		{
			appear = "Rise",
			pieces = {
				piece("Treehouse/MET_Treehouse_1", {
					box(-8, 23, -6, 2.4, 46, 2.4, TIMBER),
					box(8, 23, 6, 2.4, 46, 2.4, TIMBER),
					box(0, 10.5, 0, 20, 1, 20, WOOD),
					box(6.6, 5.5, -6.2, 0.6, 11, 0.6, TIMBER),
				}),
			},
		},
		-- 2. Cabane, toit et lanterne.
		{
			appear = "Drop",
			pieces = {
				piece("Treehouse/MET_Treehouse_2", {
					box(0, 16.5, 3.5, 14, 10, 12, WOOD),
					box(0, 23, 3.5, 17, 2.6, 15, ROOF),
					glow(2.9, 15.7, -1.6, 1, 1.4, 1, WARM),
				}),
			},
		},
	},
	scaffoldUntil = 0, -- aucun échafaudage ni tas
	scaffoldOffsets = {},
	scaffoldPiles = {},
	worksiteHiddenFrom = 2, -- chantier de l'étape 1 (planches, chevalet, palan) caché à l'étape 2
	spawnMarker = "Spawn", -- repère de l'étape 2 : point d'apparition (repli : spawnFallback)
	spawnFallback = CFrame.new(0.4, 11, -2.6),
}

-- Lot 11 du nouveau début (fiche docs/reports/import-chalet-arbre-2026-12-11.md, drapeau NewStart) : le chalet dans
-- l'arbre remplace la cabane ci-dessus (gardée, plus utilisée quand le drapeau est allumé ; rien n'est supprimé).
-- Exemplaire A (Treehouse_A, et Treehouse_B en réserve) ou B (Treehouse_C), pivot au pied du tronc, façade -Z. Étape 1 :
-- sapin, escaliers, plates-formes ; étape 2 : chalet perché (variante claire par défaut). Repli greybox : boîtes de
-- l'ancienne cabane (le modèle est importé, version 552).
local function chalet(model: string, step: number, variant: string): VillagePiece
	local old = TREEHOUSE.steps[step].pieces[1]
	local name = if step == 1 then `MET_TreeChalet_{model}_Tree` else `MET_TreeChalet_{model}_Cabin_{variant}`
	return table.freeze({ asset = `TreeChalet/{name}`, at = Vector3.zero, boxes = old.boxes })
end

local TREE_CHALET_STEPS: { [string]: { [string]: { VillagePiece } } } = {}
for _, model in { "A", "B" } do
	local variants: { [string]: { VillagePiece } } = {}
	for _, variant in { "Light", "Dark" } do
		variants[variant] = table.freeze({ chalet(model, 1, variant), chalet(model, 2, variant) })
	end
	TREE_CHALET_STEPS[model] = table.freeze(variants)
end
table.freeze(TREE_CHALET_STEPS)

-- École niv. 2 (lot V1-6, CONTENU_V1 §3.6) : ANNEXE derrière l'école finie (+Z local), même façade, sur le site retenu
-- (décision du Studio Director : l'emprise de l'école est pleine). Emprise 40 × 28 studs (16 × 11,2 m), à 6 studs (2,4 m)
-- du bâtiment : centre à 20 + 6 + 14 = 40 studs derrière le pivot. Sur School_B (cran 12, façade vers le terrain des
-- débutants), « derrière » est du côté du village : l'annexe déborde de 1,6 m la zone Building, sur la bande plate du village
-- (z -122,6 à -111,4 m ; relief plat jusqu'à z = -122, VillageProfile). Étape 1 : 2e tapis et jardin des neiges ; étape 2 :
-- club des moniteurs. Noms prêts pour l'Art : School/MET_School_Annex_1 et _2 (pivot au sol, au centre).
local SCHOOL_L2: V1BuildingLook = {
	annex = { size = Vector2.new(40, 28), offsets = { Vector3.new(0, 0, 40), Vector3.new(0, 0, 40) } },
	sites = { "School_A", "School_B" },
	icon = "School",
	previewShare = 0.5, -- plaque grise dès 15 000 clients (hôtel ouvert et école finie : sinon rien)
	steps = {
		-- 1. 2e tapis et jardin des neiges : dalle damée, tapis, haies de neige.
		{
			appear = "Rise",
			pieces = {
				piece("School/MET_School_Annex_1", {
					box(0, 0.4, 0, 40, 0.8, 28, SNOW),
					box(-8, 1.2, 4, 3.2, 1, 20, RUBBER),
					box(10, 1.5, -4, 14, 1.6, 4, SNOW),
				}),
			},
		},
		-- 2. Club des moniteurs : chalet bas bleu et blanc, toit, enseigne.
		{
			appear = "Drop",
			pieces = {
				piece("School/MET_School_Annex_2", {
					box(5, 5, 4, 22, 8.4, 16, BLUE),
					box(5, 10.4, 4, 25, 2.4, 19, ROOF),
					glow(5, 7, -4.2, 8, 1.2, 0.4, WARM),
				}),
			},
		},
	},
	scaffoldUntil = 0, -- aucun échafaudage : le chantier de l'annexe est la sortie de neige
	scaffoldOffsets = {},
	scaffoldPiles = {},
}

-- Hôtel niv. 2 (lot V1-6, CONTENU_V1 §3.6) : ANNEXE à côté de l'hôtel fini, sur son site (décision du Studio Director). Pavillon
-- indépendant (façade identique à celle de l'hôtel, symétrique : aucun miroir à faire), emprise 48 × 36 studs (19,2 × 14,4 m)
-- à 6 studs de l'hôtel : Hotel_A à DROITE (+X : 32 + 6 + 24 = 62 studs), Hotel_B à GAUCHE (-X : -62 studs ; à droite elle
-- sortirait de la zone Building). Étape 1 : aile des suites ; étape 2 : spa et salon panoramique. Noms prêts pour l'Art :
-- Hotel/MET_Hotel_Annex_1 et _2 (pivot au sol, au centre).
local HOTEL_L2: V1BuildingLook = {
	annex = { size = Vector2.new(48, 36), offsets = { Vector3.new(62, 0, 0), Vector3.new(-62, 0, 0) } },
	sites = { "Hotel_A", "Hotel_B" },
	icon = "Hotel",
	previewShare = 0.5, -- plaque grise dès 20 000 clients (école niv. 2 finie : sinon rien)
	steps = {
		-- 1. Aile des suites : rez de pierre et deux étages de bois.
		{
			appear = "Rise",
			pieces = {
				piece("Hotel/MET_Hotel_Annex_1", {
					box(0, 6, 0, 44, 11, 32, STONE),
					box(0, 21, 0, 42, 19, 30, WOOD),
					box(0, 31.5, 0, 46, 2.4, 34, ROOF),
				}),
			},
		},
		-- 2. Spa et salon panoramique : verrière chaude devant l'aile.
		{
			appear = "Drop",
			pieces = {
				piece("Hotel/MET_Hotel_Annex_2", {
					box(0, 4, -20, 30, 8, 8, SNOW),
					glow(0, 4.5, -24.2, 26, 5, 0.4, WARM),
				}),
			},
		},
	},
	scaffoldUntil = 0,
	scaffoldOffsets = {},
	scaffoldPiles = {},
}

local V1Look = {
	FolderName = "V1", -- Station/V1 : étapes et terrains des bâtiments V1 du joueur
	GroundPlate = "SchoolGround", -- VillagePlate du terrain des débutants (Model « Plate_SchoolGround »)
	PlateReachStuds = 12, -- personnage -> plaque (3D, serveur), comme le village
	UnlockPollSeconds = 1, -- contrôle du déblocage (plaque grise -> ouverte) par le serveur
	Buildings = {
		School = SCHOOL,
		AltBar = ALTBAR,
		Treehouse = TREEHOUSE,
		Hotel = HOTEL,
		SchoolL2 = SCHOOL_L2,
		HotelL2 = HOTEL_L2,
	} :: { [string]: V1BuildingLook },
	-- Lot 11 : pièces du chalet dans l'arbre par exemplaire ("A" | "B") et variante ("Light" | "Dark") ; rang = étape.
	TreeChaletSteps = TREE_CHALET_STEPS,
	-- Tapis (serveur : collisions `Belt_1..3` qui portent les avatars ; client : lamelles qui défilent).
	BeltSpeedStuds = 3, -- studs / s (≈ 1,2 m/s, vitesse d'un tapis de débutants)
	-- Cabane finie (lot V1-3 bis ; serveur, Services/TreehouseService). Chocolat d'Émile : le personnage est « dans la
	-- cabane » quand il est à moins de ChocolateRadiusStuds du pivot (au sol, plateforme à 11 studs) et entre
	-- ChocolateMinHeight et ChocolateMaxHeight au-dessus (plateforme et cabane ; pas au pied des sapins).
	-- Lot 11 : chalet dans l'arbre (plancher à 22 studs) : « dans le chalet » = boîte orientée du repère `InsideZone` de
	-- l'étape 2 × attribut `InsideSize` du modèle (InsideMarginStuds ajoutés de chaque côté) ; le cylindre ci-dessous
	-- reste le repli (ancienne cabane, ou repère absent).
	Cabin = table.freeze({
		InsideMarker = "InsideZone",
		InsideSizeAttribute = "InsideSize",
		InsideMarginStuds = 1.5,
		ChocolateRadiusStuds = 12,
		ChocolateMinHeight = 8,
		ChocolateMaxHeight = 34,
		PollSeconds = 1, -- contrôle de présence (joueurs dont le chocolat du jour est prêt seulement)
	}),
	-- Effets client (Controllers/SchoolController ; aucun réseau). Budgets : au plus 4 élèves et 1 moniteur MOBILES
	-- (CONTENU_V1 §3.2, pris dans les 15 PNJ mobiles de D3) ; moniteurs et file d'enfants de l'étape 3 au mât.
	Life = table.freeze({
		CutStuds = 260, -- au-delà (caméra -> terrain), ni élèves, ni lamelles, ni file d'enfants
		MaxStudents = 4,
		SlatCount = 14, -- lamelles visibles sur le tapis
		SlatSpacing = 9, -- studs entre deux lamelles
		GroomFadeSeconds = 2.5, -- stries de damage révélées à l'achat (fondu)
		RailLightAfter = 0.8, -- s après la « sortie de neige » : bandeaux du tapis allumés
		SkiStuds = 6, -- vitesse d'un élève qui descend (studs / s)
		WalkStuds = 3.5,
		KidsSpacing = 2, -- studs entre deux enfants de la file
		InstructorLoopStuds = 5, -- rayon de la petite boucle du moniteur devant l'école (la file le suit)
		InstructorColor = BLUE, -- moniteurs en bleu (Art Bible §29 ; décision du Studio Director)
		StudentColors = table.freeze({
			Color3.fromRGB(242, 194, 48),
			Color3.fromRGB(47, 168, 79),
			Color3.fromRGB(200, 40, 46),
			Color3.fromRGB(170, 80, 130),
		}),
		ChildModel = "Characters/MET_NPC_Child_A", -- modèles P9 existants (Config/Characters), repli : silhouette
		InstructorModel = "Characters/MET_NPC_Skier_A",
	}),
}

-- ===== Cohérence au chargement =====
for name, building in V1Look.Buildings do
	assert(#building.sites >= 1 and #building.sites <= 3, `[Config.V1Look] {name} : 1 à 3 sites`)
	local economy = (EconomyAlpha.V1 :: any)[name]
	assert(economy ~= nil and #building.steps == #economy.Steps, `[Config.V1Look] {name} : une étape par plaque`)
	assert(building.previewShare >= 0 and building.previewShare <= 1, `[Config.V1Look] {name} : previewShare`)
	assert(
		building.scaffoldUntil >= 0 and building.scaffoldUntil < #building.steps,
		`[Config.V1Look] {name} : scaffoldUntil`
	)
	table.freeze(building.sites)
	local annex = building.annex
	if annex then
		assert(
			#annex.offsets == #building.sites and annex.size.X > 0 and annex.size.Y > 0,
			`[Config.V1Look] {name} : une position d'annexe par site`
		)
		table.freeze(annex.offsets)
		table.freeze(annex)
	end
	for _, step in building.steps do
		table.freeze(step.pieces)
		table.freeze(step)
	end
	table.freeze(building.steps)
	table.freeze(building.scaffoldOffsets)
	table.freeze(building.scaffoldPiles)
	if building.ground then
		table.freeze(building.ground)
	end
	table.freeze(building)
end
assert(V1Look.BeltSpeedStuds > 0 and V1Look.PlateReachStuds > 0, "[Config.V1Look] réglages")
table.freeze(V1Look.Buildings)

return table.freeze(V1Look)
