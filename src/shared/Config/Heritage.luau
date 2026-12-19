--!strict
-- Heritage (Config) : catalogue des vestiges d'Émile posés dans la vallée du joueur (positions fixes du gabarit, emprises, règles de réparation et de dégagement). Propriétaire : lead-luau-developer (structure, positions) ; prix : game-economy-designer (Config/Economy.Heritage).
--
-- Origine : D13 (DEC-028), plan validé DEC-030, DEC-031 (vieille buvette réparable en café ; vieux télésiège en ruine
-- jusqu'au chapitre 3), GDD v1.4 §11.1, docs/narrative/CHAPITRE_01_HERITAGE.md §7.
-- Positions en MÈTRES dans le repère local de la vallée (comme Config/ValleyTemplate) ; emprises et hauteurs en STUDS
-- (échelle de l'avatar et du kit, comme Config/Buildings). JAMAIS envoyées par le client, jamais sauvegardées (D2).
--
-- Contraintes de placement (vérifiées par tests/unit/Heritage.spec) :
-- - aucun vestige ne touche le tracé conseillé, le téléski conseillé, le Spawn (et son disque libre) ni l'entrée et la
--   sortie des visiteurs : la station s'ouvre toujours en 6 pressions au plus sans rien dégager (DEC-018) ;
-- - un vestige NON dégageable est hors de toutes les zones constructibles (une pose ne peut jamais le toucher), SAUF
--   le vieux télésiège : ligne aérienne posée SUR sa ligne (DEC-051, x ≈ -125 m, 2e couloir de remontée, dans la zone
--   des pistes) ; les pistes passent dessous (HeritageRules : une piste ne le touche jamais), aucun bâtiment ne peut y
--   aller (hors zone Building) et le téléski ne se pose plus librement (lignes prédéfinies, B6) ;
-- - aucun autre vestige dans les couloirs de piste ni de remontée.
-- Les vallées LIBRES gardent le décor « station abandonnée » de la carte (Dressing_Abandoned, BuildMountain) ; ces
-- vestiges ne sont posés (greybox, Utilities/HeritageModels) que dans la vallée d'un joueur, par HeritageService.

local Buildings = require(script.Parent.Buildings)
local Economy = require(script.Parent.Economy)
local HeritageTypes = require(script.Parent.Parent.Types.Heritage)
local Station = require(script.Parent.Parent.Types.Station)

type VestigeId = HeritageTypes.VestigeId
type VestigeRole = HeritageTypes.VestigeRole

-- Réparation : le vestige devient un objet de station NORMAL (genre, cran, degrés), posé à sa place fixe, au prix
-- `cost` (centimes), avec tous les contrôles d'une pose (ConstructionService).
export type RepairSpec = {
	kind: Station.BuildingKind,
	rot: number, -- cran 0..23
	fineRot: number, -- degrés ajoutés 0..14
	cost: number, -- centimes (Config/Economy)
}

export type VestigeSpec = {
	id: VestigeId,
	displayName: string, -- repli (textes définitifs : src/client/UI/Strings, ui-ux)
	role: VestigeRole,
	x: number, -- MÈTRES, repère local de la vallée
	z: number,
	size: Vector2, -- emprise en STUDS (X, Z locaux avant rotation)
	height: number, -- studs (greybox)
	rotDeg: number, -- orientation en degrés (même sens que les bâtiments)
	clearable: boolean, -- « Dégager » (0 €, remboursé 0 €) permis au chapitre 1
	clearReach: number?, -- MÈTRES : distance maximale du personnage pour dégager (nil = Limits.MaxBuildReach)
	repair: RepairSpec?, -- réparable au chapitre 1 (la vieille buvette)
	repairFromChapter: number?, -- réparation prévue plus tard (vieux télésiège : chapitre 3, alpha), sans code ici
	mission: string?, -- mission de l'histoire dont c'est l'action (vieux panneaux : mission secrète 1.S)
	asset: string?, -- modèle de l'Art attendu "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets (repli greybox)
	-- Vestige dessiné par le CLIENT (portique de l'entrée : Controllers/StartKitController) : le serveur garde son état
	-- (sauvegarde, Dégager) mais ne pose aucun modèle (HeritageService). nil = false.
	clientDrawn: boolean?,
}

export type HeritageConfig = {
	Order: { VestigeId }, -- ordre fixe (attribut, journal, debug)
	Specs: { [string]: VestigeSpec },
	FolderName: string, -- Station.<FolderName> : modèles des vestiges de la vallée du joueur
	ViewCenter: Vector2, -- MÈTRES : centre du survol des vestiges (ancre "Vestiges" de Config/Cinematics)
	LiftHalfWidth: number, -- studs : demi-largeur d'un téléski (gares, pylônes) pour « touche un vestige »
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

local SIGN_SIZE = Vector2.new(4, 2)

local Heritage: HeritageConfig = deepFreeze({
	Order = {
		"OldStation",
		"ClosedSign",
		"Buvette",
		"Fence",
		"OldChairlift",
		"OldSignGreen",
		"OldSignBlue",
		"OldSignRed",
		"StationSign",
	},
	Specs = {
		-- Gare historique : hors des zones (à gauche du front de neige), lieu du prologue et de l'accueil de Marcel ;
		-- rideau levé à l'ouverture de la station (automatique, gratuit). Modèle de l'Art manquant (DEC-030).
		OldStation = {
			id = "OldStation",
			displayName = "Gare historique",
			role = "Station",
			x = -158,
			z = -60,
			size = Vector2.new(24, 36),
			height = 18,
			rotDeg = 0,
			clearable = false,
			asset = "Heritage/MET_Heritage_OldStation",
		},
		-- Panneau « STATION FERMÉE » : à côté de la gare, hors des zones, face tournée vers le front de neige (-90° :
		-- face avant vers +X local) ; se retourne à l'ouverture.
		ClosedSign = {
			id = "ClosedSign",
			displayName = "Panneau « Station fermée »",
			role = "ClosedSign",
			x = -156,
			z = -95,
			size = Vector2.new(8, 2),
			height = 9,
			rotDeg = -90,
			clearable = false,
			asset = "Heritage/MET_Heritage_ClosedSign",
		},
		-- Vieille buvette d'Émile : à la place de la cabane cassée de l'ancien décor, (60, -70) m, dans la zone des
		-- bâtiments ; même emprise que le café (elle DEVIENT le café niv. 1 à cette place).
		Buvette = {
			id = "Buvette",
			displayName = "Vieille buvette de Marcel",
			role = "Buvette",
			x = 60,
			z = -70,
			size = Buildings.Specs.Cafe.footprint,
			height = 11,
			rotDeg = 0,
			clearable = true,
			repair = { kind = "Cafe", rot = 0, fineRot = 0, cost = Economy.Heritage.BuvetteRepairCost },
			asset = "Heritage/MET_Heritage_Buvette_Ruin",
		},
		-- Vieille clôture : décor, dans la zone des bâtiments (loin du Spawn et de l'arrivée de la piste conseillée).
		Fence = {
			id = "Fence",
			displayName = "Clôture de Marcel",
			role = "Fence",
			x = -60,
			z = -20,
			size = Vector2.new(30, 2),
			height = 4,
			rotDeg = 0,
			clearable = true,
			asset = "Heritage/MET_Heritage_Fence",
		},
		-- Grand portique « STATION DE STEVE » (décision du créateur, 2026-12-10) : vestige à retirer comme la clôture
		-- (gratuit, irréversible, après le Réveil, invite près de lui). Place = celle du portique du kit du début
		-- (Config/StartKit.Sign : 16 studs derrière le panneau d'accueil Spots.WelcomeSign (-20 ; -90) m, cran 0) :
		-- (-20 ; -83,6) m ; emprise du modèle de l'Art MET_Wake_StationSign (19 × 2,6 studs, 11,8 de haut). Dessiné par
		-- le client (réveil lettre par lettre) ; tant qu'il est debout, le panneau d'accueil est caché (CounterService) ;
		-- retiré, le panneau d'accueil affiche « Bienvenue dans la station de <nom du joueur> ».
		StationSign = {
			id = "StationSign",
			displayName = "Portique de Marcel",
			role = "Gateway",
			x = -20,
			z = -83.6,
			size = Vector2.new(19, 3),
			height = 12,
			rotDeg = 0,
			clearable = true,
			clearReach = 10,
			clientDrawn = true,
		},
		-- Vieux télésiège d'Émile : pylônes rouillés sur la ligne EmileChair (Config/ValleyTemplate.Lines), au milieu
		-- du 2e couloir de remontée (x -126,6 à -123,4 m, z 40 à 240 m), un siège qui pend. DEC-051 : déplacé de x = 112
		-- à x ≈ -125 pour qu'une 3e piste parte de sa gare amont. Ni dégageable ni réparable au chapitre 1 (sections
		-- réparées aux chapitres 2 et 3, DEC-049). Ligne aérienne : les pistes passent dessous.
		OldChairlift = {
			id = "OldChairlift",
			displayName = "Vieux télésiège de Marcel",
			role = "Chairlift",
			x = -125,
			z = 140,
			size = Vector2.new(8, 500),
			height = 26,
			rotDeg = 0,
			clearable = false,
			repairFromChapter = 3,
			asset = "Heritage/MET_Heritage_OldChairlift",
		},
		-- Vieux panneaux de piste (mission secrète 1.S) : hors des zones, des couloirs et du Spawn.
		OldSignGreen = {
			id = "OldSignGreen",
			displayName = "Vieux panneau vert",
			role = "TrailSign",
			x = -163,
			z = 40,
			size = SIGN_SIZE,
			height = 5,
			rotDeg = 20,
			clearable = true,
			clearReach = 12,
			mission = "Ch01MS",
			asset = "Heritage/MET_Heritage_OldSign_Green",
		},
		OldSignBlue = {
			id = "OldSignBlue",
			displayName = "Vieux panneau bleu",
			role = "TrailSign",
			x = -163,
			z = 200,
			size = SIGN_SIZE,
			height = 5,
			rotDeg = -15,
			clearable = true,
			clearReach = 12,
			mission = "Ch01MS",
			asset = "Heritage/MET_Heritage_OldSign_Blue",
		},
		OldSignRed = {
			id = "OldSignRed",
			displayName = "Vieux panneau rouge",
			role = "TrailSign",
			x = 116,
			z = 320,
			size = SIGN_SIZE,
			height = 5,
			rotDeg = 10,
			clearable = true,
			clearReach = 12,
			mission = "Ch01MS",
			asset = "Heritage/MET_Heritage_OldSign_Red",
		},
	},
	FolderName = "Heritage",
	ViewCenter = Vector2.new(-20, -50),
	LiftHalfWidth = 12,
} :: HeritageConfig)

do
	for _, id in Heritage.Order do
		local spec = Heritage.Specs[id]
		assert(spec ~= nil and spec.id == id, `[Config.Heritage] vestige {id} absent ou mal nommé`)
		assert(spec.size.X > 0 and spec.size.Y > 0, `[Config.Heritage] {id} : emprise`)
		local repair = spec.repair
		if repair then
			assert(Buildings.Specs[repair.kind] ~= nil, `[Config.Heritage] {id} : genre de réparation inconnu`)
			assert(
				Buildings.Specs[repair.kind].footprint == spec.size,
				`[Config.Heritage] {id} : l'emprise doit être celle de {repair.kind}`
			)
			assert(repair.cost > 0 and math.floor(repair.cost) == repair.cost, `[Config.Heritage] {id} : prix`)
		end
	end
	local count = 0
	for _ in Heritage.Specs do
		count += 1
	end
	assert(count == #Heritage.Order, "[Config.Heritage] Order et Specs diffèrent")
end

return Heritage
