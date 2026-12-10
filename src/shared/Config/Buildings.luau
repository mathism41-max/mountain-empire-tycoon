--!strict
-- Buildings : catalogue des bâtiments et décorations (nom affiché, prix, emprise, plafonds, déblocage, modèle du kit). Propriétaire : lead-luau-developer (structure) ; prix et plafonds de jeu : game-economy-designer.
-- Table gelée en profondeur, lue par le serveur (ConstructionService, décision) et par le client (aperçu et
-- HUD, affichage seulement). Les PRIX viennent de Config/Economy (centimes) : rien n'est dupliqué ici.
-- Emprises en studs (échelle de l'avatar et du kit de l'Art, 3,57 studs/m ; elles ne suivent pas
-- World.StudsPerMeter) : X = largeur, Y du Vector2 = profondeur (axe Z local).
-- GDD v1.1 §5 : location, café et décorations se débloquent à l'ouverture de la station (requiresOpen).
-- Phase 3, tranche A (GDD v1.3 §10.6) : décorations du kit de l'Art (catégorie Decor, vendues) et repère offert
-- (catégorie Landmark : WelcomeArch, jamais vendu, posé gratuitement une fois l'objectif PostcardStation réussi,
-- 1 par vallée, remboursement 0 €). `asset` : modèle importé ReplicatedStorage.MET_Assets.<Dossier>.<Nom>
-- (docs/reports/import-kit-phase3-2026-12-06.md) ; repli greybox si absent (Utilities/BuildingModels).
-- Order : catalogue actuel du HUD (prototype, inchangé) ; KitOrder : décorations du kit et repère, à afficher par
-- l'interface de la tranche B (le catalogue du HUD ne contient que 7 cases : voir rapport ui-ux).
-- Phase 3, tranche B (GDD v1.3 §10.2) : ServiceOrder = garage de la dameuse ("Groomer", catégorie Service, 120 €
-- dameuse comprise, Economy.Groomer.MaxPerValley par vallée, débloqué à Economy.Groomer.UnlockStars étoiles :
-- champ `unlockStars`, refus "Locked" avant). Hangar ouvert sur l'avant et les côtés (aucun avatar coincé).
-- 2026-12-07 (accord du créateur) : location niveau 1 réaliste (`assets` : V3 d'abord, v1 en repli, puis greybox),
-- niveau 2 réaliste (`levelAssets[2]` : L2_V2, repli sur `assets`) et enseignes écrites par le jeu (`signs` :
-- SurfaceGui « Location » sur la face de la planche qui regarde la direction voulue, calculée au montage).
-- Construction encadrée (B6, DEC-048, DEC-051, CONSTRUCTION_ENCADREE §5.1) : champ `placement` ("Spot" : sur un
-- emplacement de Config/ValleyTemplate.Emplacements, BuildAtSpot ; "Decor" : décor libre à 45°, BuildPlace ; "Fixed" :
-- place fixe de l'histoire, le café = buvette d'Émile). SpotOrder : petits commerces et luge des enfants (genres neufs,
-- prix = Config/EconomyProgression.SmallSpots[kind].Cost, source unique : 60, 40, 80, 300 € ; §5.5).
-- Emprises de ces genres : greybox à l'intérieur de la taille max de leur famille (16 × 16, 20 × 60 studs).
-- 2026-12-07 (lot Art P8, docs/reports/import-p8-2026-12-07.md) : ces 4 genres ont leur modèle de l'Art (`assets`,
-- repli sur leur greybox), une enseigne écrite par le jeu (`signs`) et `solidParts` : seules les pièces de sol et de
-- plate-forme gardent leur collision (décor traversable, la piste de luge ne bloque pas l'avatar).

local Economy = require(script.Parent.Economy)
local EconomyProgression = require(script.Parent.EconomyProgression)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Spots = require(script.Parent.Parent.Types.Spots)
local Station = require(script.Parent.Parent.Types.Station)

type BuildingKind = Station.BuildingKind

export type BuildingCategory = "Service" | "Decor" | "Landmark"

export type BuildingSign = { part: string, text: string, facing: Vector3 }

export type BuildingSpec = {
	kind: BuildingKind,
	displayName: string, -- texte du HUD (une ligne courte)
	category: BuildingCategory,
	cost: number, -- centimes (Config/Economy), prix de niveau 1 ; 0 pour un repère offert (Landmark)
	debitReason: EconomyTypes.DebitReason, -- raison du débit (EconomyService.TryDebit)
	footprint: Vector2, -- emprise au sol en studs (X, Z locaux, avant rotation)
	height: number, -- studs (aperçu, modèle greybox)
	maxCount: number, -- plafond par vallée (À CONFIRMER PAR GAME & ECONOMY ; plafond global : Limits.MaxBuildings)
	requiresOpen: boolean, -- verrouillé tant que la station n'est pas ouverte (StationService)
	objective: EconomyTypes.ObjectiveId?, -- objectif validé à la pose (GDD §5)
	asset: string?, -- phase 3 : "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets (repli greybox si absent)
	-- Modèles de l'Art essayés DANS L'ORDRE (le premier importé gagne) ; aucun importé : greybox du genre (pas la
	-- boîte de repli de `asset`). Badge « NIV. n » au-dessus à partir du niveau 2.
	assets: { string }?,
	-- Modèles propres à un niveau (clé = niveau, essayés dans l'ordre) ; niveau sans entrée ou aucun importé : celui du
	-- niveau inférieur, puis `assets`. Le serveur remplace le modèle à l'amélioration (ConstructionService).
	levelAssets: { [number]: { string } }?,
	-- DEC-056 (paliers visuels, docs/design/PALIERS_VISUELS.md) : modèles de l'Art par VERSION (clé 2 = bois et
	-- détails, 3 = réaliste ; essayés dans l'ordre, le premier importé gagne). Un genre qui a ce champ est « à versions » :
	-- la VERSION choisit le modèle (le niveau ne le change plus ; `asset`, `assets` et `levelAssets` ne sont plus lus) ;
	-- version 1 = blocs (greybox du genre, Utilities/BuildingModels) ; version sans modèle importé : celle d'en dessous.
	-- Exception (§1) : la location n'a pas ce champ (réaliste dès le départ, modèle par niveau). Version d'un objet :
	-- Utilities/LookRules (ligne « Look » du champ `upgrades`).
	lookAssets: { [number]: { string } }?,
	-- Enseignes écrites par le jeu sur un modèle de l'Art : SurfaceGui sur la pièce nommée `part` (ignorée si absente
	-- du modèle choisi), face dont la normale s'aligne le mieux sur `facing` (repère du Model : -Z = façade, +X = mur
	-- de gauche vu de face). Texte du jeu, jamais une marque ni un texte anglais (DEC-036).
	signs: { BuildingSign }?,
	-- Collision d'un modèle de l'Art (nil : collision gardée telle qu'importée) : suffixes de pièce (« WoodDark » vise
	-- « <Modèle>_WoodDark ») qui GARDENT leur collision ; toutes les autres pièces deviennent traversables.
	solidParts: { string }?,
	unlockStars: number?, -- phase 3 (tranche B) : étoiles de réputation nécessaires à la pose (refus "Locked" avant)
	placement: Spots.Placement, -- B6 : "Spot" (emplacement), "Decor" (décor libre à 45°), "Fixed" (place de l'histoire)
}

export type BuildingsConfig = {
	Order: { BuildingKind }, -- ordre du catalogue dans le HUD (prototype)
	KitOrder: { BuildingKind }, -- phase 3 : décorations du kit et repère (catalogue de la tranche B)
	ServiceOrder: { BuildingKind }, -- phase 3, tranche B : bâtiments de service ajoutés (garage de la dameuse)
	SpotOrder: { BuildingKind }, -- B6 : petits commerces et luge des enfants (emplacements)
	Specs: { [string]: BuildingSpec },
	TreeKinds: { [string]: boolean }, -- DEC-068 : décors de type arbre (pivot enfoncé, jamais de socle de pierre)
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

-- Décoration vendue du kit (phase 3) : même règles que sapin, banc et lampadaire (40 par vallée au plus).
local function kitDecor(
	kind: BuildingKind,
	displayName: string,
	footprint: Vector2,
	height: number,
	asset: string
): BuildingSpec
	return {
		kind = kind,
		displayName = displayName,
		category = "Decor",
		cost = Economy.Decor[kind],
		debitReason = "Decor",
		footprint = footprint,
		height = height,
		maxCount = 40,
		requiresOpen = true,
		asset = asset,
		-- DEC-056 : version 1 = blocs (BuildingModels), version 2 = le modèle du kit, version 3 : à produire (Art).
		lookAssets = { [2] = { asset } },
		placement = "Decor",
	}
end

-- B6 (CONSTRUCTION_ENCADREE §5.5) : prix d'un petit endroit = EconomyProgression.SmallSpots[kind].Cost (source unique ;
-- les anciennes lignes « Opens » de Upgrades.SmallSpots ne sont plus lues ici).
local function smallSpotPrice(kind: string): number
	local spot = (EconomyProgression.SmallSpots :: any)[kind]
	if spot == nil then
		error(`[Config.Buildings] EconomyProgression.SmallSpots.{kind} absent`)
	end
	return spot.Cost
end

-- B6 : petit endroit construit sur un emplacement (catégorie Service : aucun point de beauté ; 1 par vallée).
-- Lot P8 : modèle de l'Art `asset` (« Buildings/<Nom> », mis dans `assets` : repli sur la greybox du genre s'il n'est
-- pas importé), enseigne `signText` sur la pièce « <Nom>_Sign_WoodLight » (face avant vers -Z, fiches
-- assets/models/buildings/*_FICHE.md) et pièces solides `solidParts`.
local function spotService(
	kind: BuildingKind,
	displayName: string,
	footprint: Vector2,
	height: number,
	asset: string,
	signText: string,
	solidParts: { string }
): BuildingSpec
	local assetName = string.match(asset, "^[%w_]+/([%w_]+)$")
	assert(assetName ~= nil, `[Config.Buildings] asset mal formé : {kind}`)
	return {
		kind = kind,
		displayName = displayName,
		category = "Service",
		cost = smallSpotPrice(kind),
		debitReason = "Building",
		footprint = footprint,
		height = height,
		maxCount = 1,
		requiresOpen = true,
		placement = "Spot",
		-- DEC-056 : version 1 = greybox du genre, version 2 = « <Nom>_Look2 » (Art, lot V1), version 3 = modèle P8.
		-- Chaque version a son panneau vierge « <Nom>[_Look2]_Sign_WoodLight » (fiches *_look2_FICHE.md).
		lookAssets = { [2] = { `{asset}_Look2` }, [3] = { asset } },
		signs = {
			{ part = `{assetName}_Sign_WoodLight`, text = signText, facing = Vector3.new(0, 0, -1) },
			{ part = `{assetName}_Look2_Sign_WoodLight`, text = signText, facing = Vector3.new(0, 0, -1) },
		},
		solidParts = solidParts,
	}
end

local Buildings: BuildingsConfig = deepFreeze({
	-- DEC-068 : décors de type arbre. Aucun socle de pierre (Footings) : le pivot est enfoncé jusqu'au terrain le plus
	-- bas sous le tronc (ConstructionRules.MeasureFooting, World.TreeSink / TrunkRadius).
	TreeKinds = { Tree = true, FirSmall = true, FirLarge = true, FirSnow = true },
	Order = { "Rental", "Cafe", "Tree", "Bench", "Lamp" },
	KitOrder = {
		"FirSmall",
		"FirLarge",
		"FirSnow",
		"Deckchair",
		"Parasol",
		"SkiRack",
		"BollardLight",
		"Snowman",
		"SledWood",
		"Woodpile",
		"FlagPole",
		"WelcomeArch",
	},
	ServiceOrder = { "Groomer" },
	SpotOrder = { "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" },
	Specs = {
		Rental = {
			kind = "Rental",
			displayName = "Location de skis",
			category = "Service",
			cost = Economy.Rental.Cost,
			debitReason = "Building",
			footprint = Vector2.new(20, 14),
			height = 15, -- boîte de repli ; V3 (niv. 1) 16,48 x 14,66 x 12,46 studs, L2_V2 (niv. 2) 19,68 x 17,82 x 13,90
			maxCount = 1, -- prototype D3 : 1 location (GDD §3)
			requiresOpen = true,
			placement = "Spot",
			objective = "BuildRental",
			-- 2026-12-10 (DEC-077, fiche import-palier1-bois) : le palier 1 « blocs bois » est l'apparence du niveau 1 ;
			-- L1_V3 puis L1 restent en stock et servent de repli s'il n'est pas importé (choix réversible : retirer la
			-- 1re ligne). Look1 : 17,34 x 13,22 x 13,49 studs, tient dans l'emprise 20 x 14.
			assets = {
				"Buildings/MET_Building_Rental_L1_Look1",
				"Buildings/MET_Building_Rental_L1_V3",
				"Buildings/MET_Building_Rental_L1",
			},
			-- Niveau 2 : L2_V2 (19,68 x 17,82 x 13,90 studs, tient dans l'emprise) ; repli : modèle du niveau 1.
			levelAssets = { [2] = { "Buildings/MET_Building_Rental_L2_V2" } },
			-- Planches _Red tournées d'un demi-tour à l'import (face Back) : face calculée, pas codée en dur.
			signs = {
				{
					part = "MET_Building_Rental_L1_Look1_Sign_BlockSand",
					text = "Location",
					facing = Vector3.new(0, 0, -1),
				},
				{ part = "MET_Building_Rental_L1_V3_Red", text = "Location", facing = Vector3.new(0, 0, -1) },
				{ part = "MET_Building_Rental_L2_V2_Red", text = "Location", facing = Vector3.new(0, 0, -1) },
				{ part = "MET_Building_Rental_L2_V2_SignSide", text = "Location", facing = Vector3.new(1, 0, 0) },
			},
		},
		Cafe = {
			kind = "Cafe",
			displayName = "Café",
			category = "Service",
			cost = Economy.Cafe.Cost,
			debitReason = "Building",
			footprint = Vector2.new(24, 16),
			height = 14,
			maxCount = 1, -- prototype D3 : 1 café (GDD §3)
			requiresOpen = true,
			placement = "Fixed", -- DEC-051 / DEC-052 : seule la buvette d'Émile réparée, pas de café neuf
			objective = "BuildCafe",
			-- DEC-056 (arbitrage du lot V1) : version 2 = café L1 du kit (21,21 x 16,51 x 14,32 studs), version 3 =
			-- café L2 (23,93 x 15,85 x 15,94) ; les deux tiennent dans l'emprise 24 x 16 (16,51 : arrondi d'export).
			lookAssets = { [2] = { "Buildings/MET_Building_Cafe_L1" }, [3] = { "Buildings/MET_Building_Cafe_L2" } },
		},
		Tree = {
			kind = "Tree",
			displayName = "Sapin",
			category = "Decor",
			cost = Economy.Decor.Tree,
			debitReason = "Decor",
			footprint = Vector2.new(6, 6),
			height = 18,
			maxCount = 40,
			requiresOpen = true,
			placement = "Decor",
			-- DEC-056 : sapin du Réveil (cible « FirSmall ») : version 2 = petit sapin du kit (5,77 x 10,96 x 6,01).
			lookAssets = { [2] = { "Vegetation/MET_Tree_Fir_S" } },
		},
		Bench = {
			kind = "Bench",
			displayName = "Banc",
			category = "Decor",
			cost = Economy.Decor.Bench,
			debitReason = "Decor",
			footprint = Vector2.new(6, 3),
			height = 3,
			maxCount = 40,
			requiresOpen = true,
			placement = "Decor",
			lookAssets = { [2] = { "Decor/MET_Decor_Bench_A" } }, -- DEC-056 : banc du kit (5,57 x 2,95 x 2,02)
		},
		Lamp = {
			kind = "Lamp",
			displayName = "Lampadaire",
			category = "Decor",
			cost = Economy.Decor.Lamp,
			debitReason = "Decor",
			footprint = Vector2.new(2, 2),
			height = 12,
			maxCount = 40,
			requiresOpen = true,
			placement = "Decor",
			lookAssets = { [2] = { "Decor/MET_Decor_Lamp_A" } }, -- DEC-056 : lampadaire du kit (1,57 x 12,21 x 1,57)
		},
		-- Phase 3 : kit de l'Art. Emprises arrondies depuis les tailles mesurées à l'import (assets/models/IMPORT_PHASE3.md).
		FirSmall = kitDecor("FirSmall", "Petit sapin", Vector2.new(6, 6), 11, "Vegetation/MET_Tree_Fir_S"),
		FirLarge = kitDecor("FirLarge", "Grand sapin", Vector2.new(14, 14), 29, "Vegetation/MET_Tree_Fir_L"),
		FirSnow = kitDecor("FirSnow", "Sapin enneigé", Vector2.new(9, 9), 16, "Vegetation/MET_Tree_FirSnow_A"),
		Deckchair = kitDecor("Deckchair", "Transat", Vector2.new(2.5, 4.5), 3, "Decor/MET_Decor_Deckchair_A"),
		-- Parasol : emprise du pied seulement (la toile, en hauteur, peut couvrir un transat).
		Parasol = kitDecor("Parasol", "Parasol", Vector2.new(3, 3), 9.5, "Decor/MET_Decor_Parasol_A"),
		SkiRack = kitDecor("SkiRack", "Râtelier à skis", Vector2.new(9, 2.5), 6, "Decor/MET_Decor_SkiRack_A"),
		BollardLight = kitDecor(
			"BollardLight",
			"Borne lumineuse",
			Vector2.new(1, 1),
			3,
			"Decor/MET_Decor_BollardLight_A"
		),
		Snowman = kitDecor("Snowman", "Bonhomme de neige", Vector2.new(5.5, 3), 6.5, "Decor/MET_Decor_Snowman_A"),
		SledWood = kitDecor("SledWood", "Luge en bois", Vector2.new(2, 5), 1, "Decor/MET_Decor_SledWood_A"),
		Woodpile = kitDecor("Woodpile", "Tas de bois", Vector2.new(8, 3.5), 5.5, "Decor/MET_Decor_Woodpile_A"),
		FlagPole = kitDecor("FlagPole", "Mât et drapeau", Vector2.new(6.5, 2), 22.5, "Decor/MET_Decor_FlagPole_A"),
		WelcomeArch = {
			kind = "WelcomeArch",
			displayName = "Arche d'accueil",
			category = "Landmark",
			cost = 0, -- offerte (objectif PostcardStation), jamais vendue
			debitReason = "Decor", -- jamais débitée (prix 0)
			footprint = Vector2.new(31, 6),
			height = 22,
			maxCount = 1, -- GDD §10.6 : 1 par vallée
			requiresOpen = true,
			placement = "Decor",
			asset = "Landmarks/MET_Landmark_WelcomeArch_A",
			lookAssets = { [2] = { "Landmarks/MET_Landmark_WelcomeArch_A" } }, -- DEC-056 : version 1 en blocs
		},
		-- Phase 3, tranche B : garage de la dameuse (hangar greybox : dalle, mur du fond, 4 poteaux, toit ; dameuse
		-- garée dedans, BuildingModels). Emprise : dameuse greybox 13 x 24 studs + 3,5 studs de passage de chaque côté.
		-- Dameuse de l'Art (13,60 x 25,55) : 3,2 studs de passage, emprise inchangée (une emprise plus grande pourrait
		-- faire refuser à la reconstruction un garage déjà posé contre un voisin). Hauteur 14 (toit relevé).
		Groomer = {
			kind = "Groomer",
			displayName = "Garage de la dameuse",
			category = "Service",
			cost = Economy.Groomer.Cost,
			debitReason = "Building",
			footprint = Vector2.new(20, 28),
			height = 14,
			maxCount = Economy.Groomer.MaxPerValley,
			requiresOpen = true,
			unlockStars = Economy.Groomer.UnlockStars,
			placement = "Spot",
			-- DEC-056, lot V1 : version 1 = hangar greybox, version 2 = « _Look2 », version 3 = modèle sans suffixe.
			-- La dameuse garée (réaliste dès le départ) est ajoutée par BuildingModels dans toutes les versions.
			lookAssets = {
				[2] = { "Buildings/MET_Building_GroomerGarage_A_Look2" },
				[3] = { "Buildings/MET_Building_GroomerGarage_A" },
			},
			signs = {
				{
					part = "MET_Building_GroomerGarage_A_Sign_WoodLight",
					text = "Garage",
					facing = Vector3.new(0, 0, -1),
				},
				{
					part = "MET_Building_GroomerGarage_A_Look2_Sign_WoodLight",
					text = "Garage",
					facing = Vector3.new(0, 0, -1),
				},
			},
			solidParts = { "Concrete", "WoodDark", "Stone", "Timber" },
		},
		-- B6 : petits commerces (famille Shop, 16 × 16 max) et piste de luge des enfants avec sa butte (Sled, 20 × 60).
		-- Lot P8 (Size mesurée à l'import, X × hauteur × Z) : 12 × 9,85 × 10 ; 12 × 8,42 × 6 ; 14 × 10,36 × 12,01 ;
		-- 16 × 11,47 × 56 studs : chaque modèle tient dans son emprise (12,01 : arrondi d'export) et dans son
		-- emplacement (Shop 16 × 16, Sled 20 × 60). `height` = greybox de repli (inchangée). Pièces solides (fiches P8) :
		-- point photo = terrasse (WoodDark) ; casiers = plancher, caisson et socle (WoodDark, Stone) ; vin chaud =
		-- plancher et murs du chalet (WoodDark) ; luge = butte (SnowPack), plate-forme et mur de soutènement (WoodDark),
		-- escalier, lèvre de départ et barrières (WoodLight). Cadres, poteaux, échafaudage, matelas, comptoir, chaudron,
		-- guirlandes : traversables.
		PhotoSpot = spotService(
			"PhotoSpot",
			"Point photo",
			Vector2.new(12, 10),
			9,
			"Buildings/MET_Bld_PhotoSpot_A",
			"Point photo",
			{ "WoodDark" }
		),
		SkiLockers = spotService(
			"SkiLockers",
			"Casiers à skis",
			Vector2.new(12, 6),
			8,
			"Buildings/MET_Bld_SkiLockers_A",
			"Casiers",
			{ "WoodDark", "Stone" }
		),
		MulledWineStand = spotService(
			"MulledWineStand",
			"Stand de vin chaud",
			Vector2.new(14, 12),
			10,
			"Buildings/MET_Bld_MulledWine_A",
			"Vin chaud",
			{ "WoodDark" }
		),
		KidsSledRun = spotService(
			"KidsSledRun",
			"Piste de luge des enfants",
			Vector2.new(16, 56),
			6,
			"Buildings/MET_Bld_SledRun_A",
			"Luge",
			{ "SnowPack", "WoodDark", "WoodLight" }
		),
	},
} :: BuildingsConfig)

-- Cohérence au chargement : chaque genre du catalogue Station a une fiche, et réciproquement ; prix tirés de la
-- Config ; chaque décoration ou repère a des points de beauté (phase 3).
do
	for kind in Station.BuildingKinds do
		local spec = Buildings.Specs[kind]
		assert(spec ~= nil and spec.kind == kind, `[Config.Buildings] Fiche absente ou incohérente : {kind}`)
		if spec.category == "Landmark" then
			assert(spec.cost == 0 and Economy.Decor[kind] == nil, `[Config.Buildings] Repère vendu : {kind}`)
		else
			assert(spec.cost > 0 and math.floor(spec.cost) == spec.cost, `[Config.Buildings] Prix invalide : {kind}`)
		end
		if spec.category ~= "Service" then
			assert(Economy.Beauty.Points[kind] ~= nil, `[Config.Buildings] Points de beauté absents : {kind}`)
		end
		assert(spec.footprint.X > 0 and spec.footprint.Y > 0, `[Config.Buildings] Emprise invalide : {kind}`)
	end
	assert(
		#Buildings.Order + #Buildings.KitOrder + #Buildings.ServiceOrder + #Buildings.SpotOrder
			== #Station.BuildingKindList,
		"[Config.Buildings] Order + KitOrder + ServiceOrder + SpotOrder incomplets"
	)
	for kind, spec in Buildings.Specs do
		assert(Spots.Placements[spec.placement] == true, `[Config.Buildings] placement invalide : {kind}`)
		assert(spec.placement ~= "Decor" or spec.category ~= "Service", `[Config.Buildings] service en décor : {kind}`)
	end
	for _, spec in Buildings.Specs do
		local stars = spec.unlockStars
		assert(
			stars == nil or (stars >= 0 and math.floor(stars) == stars),
			`[Config.Buildings] unlockStars invalide : {spec.kind}`
		)
	end
end

return Buildings
