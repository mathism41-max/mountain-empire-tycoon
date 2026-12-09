--!strict
-- StationModels (Types) : contrats des modèles de station « plans d'Émile » (DEC-098, docs/design/MODELES_STATION.md v1.2 ; docs/ui/CONSTRUIRE_MODELES.md §6) : modèle, emplacement de décor typé, quartier de renommée, champs de sauvegarde v21 / v22, instantané envoyé au client. Propriétaire : lead-luau-developer.
--
-- Remplace le CONTRAT PROVISOIRE de UI/BuildMenuRules (ModelInfo, ModelsState, DecorSlot, DecorObject) : les noms et
-- formes de l'instantané client (ModelInfoView, ModelsSnapshot, DecorSlotView, DecorObjectView) reprennent ceux de
-- l'interface, pour un branchement sans traduction.
--
-- Unités : positions en MÈTRES du repère de la vallée (comme Config/ValleyTemplate), cran 0 / 6 / 12 / 18 = façade vers
-- -Z / -X / +Z / +X (pas de 15°). Emprises en STUDS (annexe A). Prix en CENTIMES.
--
-- Règles non négociables (rappel) :
-- - D11 : un modèle ne crée ni argent, ni achat, ni prime ; seules les bases sans coffre se paient, au prix du décor.
-- - Le client n'envoie que des INTENTIONS (BuildKind, ModelAdopt, DecorSet, DecorClear, DecorAuto, DecorAutoPreview) ;
--   le serveur (Services/StationModelService) décide de tout : modèle débloqué, emplacement, type, objet possédé, prix.
-- - Un objet de coffre posé donne EXACTEMENT la beauté de sa base (voie B) : la rareté ne change jamais les points.

-- Types d'emplacement de décor (annexe A). L'ordre de DecorSlotTypeList est SAUVEGARDÉ (clé du champ `dk`, codage
-- Utilities/StationModelSave) : ajouter à la fin seulement. "Facade" n'a pas d'emplacement au sol (apparence du
-- bâtiment) : hors de cette liste.
export type DecorSlotType =
	"Fir"
	| "BigFir"
	| "Bench"
	| "Lamp"
	| "PathLight"
	| "Garland"
	| "Deckchair"
	| "Parasol"
	| "Snowman"
	| "Igloo"
	| "Flag"
	| "Arch"
	| "SmallDecor"
	| "Monument"

-- Style d'un modèle (« Décorer pour moi » : à rareté égale, les objets du style du modèle passent devant).
export type ModelStyle = "Wood" | "Frost" | "Light" | "Heritage"

-- Condition de déblocage (clés de Strings.BuildMenu.Unlock, ui-ux). Valeurs : MODELES_STATION §2.1.
export type UnlockCondition =
	"Start"
	| "Notebook"
	| "Clients1000"
	| "Tier3"
	| "Tier4"
	| "Tier5"
	| "Tier6"
	| "Tier8"
	| "AltBar"
	| "Village"
	| "Chapter7"

-- Variante d'une piste (SlopeRules.AutoRoute) : K conseillé, C court, L long.
export type SlopeVariant = "K" | "C" | "L"
export type VillageSite = "A" | "B"

-- Étape d'ouverture d'un emplacement (§3.2) : 0 = E0 (Réveil) … 8 = E8 (vallée entière).
export type Stage = number

-- Un emplacement de décor d'un modèle (lu dans les plans de l'Art, assets/plans/station_models, recopiés sous
-- Config/StationModelPlans). `importance` : 1 = le plus important (le plus visible), croissant ensuite ; unique par
-- modèle. `host` : porteur ("reveil", "plan", identifiant d'emplacement de bâtiment, "Village_<x>", "Q<n>", "Refuge",
-- "Lake"…). `place` : lieu de beauté ("Rental", "Cafe", "Base", "Village") ou "" (aucun).
export type DecorSlotSpec = {
	id: string, -- "Bench_04" : unique dans le modèle (pas entre modèles)
	type: DecorSlotType,
	x: number,
	z: number,
	rot: number, -- cran 0 / 6 / 12 / 18
	stage: Stage,
	importance: number,
	host: string,
	place: string,
	a: Vector2?, -- guirlande : accroches (m)
	b: Vector2?,
	reveil: string?, -- emplacement fixe du Réveil (ValleyTemplate.Spots : "Fir1", "Bench1"…), commun à tous les modèles
}

export type QuarterHouse = {
	id: string, -- "Q6_1"
	x: number,
	z: number,
	rot: number, -- cran
	variant: string, -- "Q6_A" / "Q6_B" : modèle MET_Assets.Village.Quarters.MET_Quarter_<variant>
}

-- Quartier de renommée (§9 bis) : 8 maisons à l'achat de l'ouvreur du palier `tier` (6 à 10). Aucune sauvegarde.
export type QuarterSpec = {
	tier: number,
	name: string,
	houses: { QuarterHouse },
}

-- Familles de bâtiment qu'un modèle place (clés de StationModelSpec.buildings) : Photo, Lockers et Wine sont les 3
-- petits commerces (famille Shop du gabarit).
export type BuildingSlot =
	"Rental"
	| "Groomer"
	| "Photo"
	| "Lockers"
	| "Wine"
	| "Sled"
	| "School"
	| "Hotel"
	| "AltBar"
	| "Treehouse"

export type StationModelSpec = {
	id: string, -- "Heritage" … "WholeValley" (identifiant stable)
	order: number, -- 1..10 : n° du plan d'Émile ; c'est l'INDEX SAUVEGARDÉ (champ `md`)
	name: string, -- nom de travail (le nom affiché vit dans UI/Strings.Models)
	style: ModelStyle,
	unlock: UnlockCondition,
	fallback: UnlockCondition?, -- repli sans l'histoire (D13) : seulement pour une condition d'histoire
	buildings: { [BuildingSlot]: string }, -- famille -> identifiant d'emplacement (ValleyTemplate.Emplacements)
	villageSites: { [string]: VillageSite }, -- Station, Rink, Resto, Inn, Igloo -> site
	slopes: { SlopeVariant }, -- pistes 1, 2, 3
	quarters: { QuarterSpec }, -- paliers 6 à 10, dans l'ordre
	slots: { DecorSlotSpec }, -- par importance croissante (1 d'abord)
	slotsByType: { [DecorSlotType]: { DecorSlotSpec } }, -- même ordre : le rang d'un emplacement dans son type
	slotById: { [string]: DecorSlotSpec },
}

-- Une base sans coffre d'un type (annexe A) : genre de bâtiment existant (prix Config/Economy.Decor, modèle et beauté
-- d'aujourd'hui). `kind` nil : base encore à créer (igloo de jardin, sculpture de neige) : pas vendue.
export type DecorBase = { key: string, kind: string? }

-- Entrée de la liste ordonnée d'un type (§4.2) : rang r = r-ième emplacement de ce type dans le modèle adopté ;
-- au-delà du nombre d'emplacements du modèle : réserve (gardé, reposé gratuitement au retour). `object` : rang dans
-- Config/Catalog.Order (0 = base sans coffre) ; `base` : 1..3 = base du type (0 = rang vide) ; `pinned` : choisi à la
-- main (« Décorer pour moi » n'y touche pas).
export type DecorEntry = { object: number, base: number, pinned: boolean }

-- Champs de sauvegarde v21 / v22 (en mémoire). Propriétaire : StationModelService.
export type ModelsData = {
	model: number, -- `md` : StationModelSpec.order adopté, 1..10 (1 = le Réveil) ; 0 = à choisir (profil migré, §7)
	seen: number, -- `mu` : bits des plans déjà annoncés (bit order - 1) ; le déblocage se DÉDUIT du profil
	decor: { [string]: { DecorEntry } }, -- `dk` : type -> liste ordonnée (rang = importance dans le type)
	reserve: { [string]: { number } }, -- `dr` : type -> nombre de bases en réserve, par base (1..3), gratuites
}

-- Faits du serveur qui décident les déblocages (StationModelRules.Unlocked) ; jamais venus du client.
export type UnlockFacts = {
	notebook: boolean, -- carnet d'Émile acheté (phase FreeBuild)
	villageOpen: boolean, -- 1 000e client : village ouvert
	villagePlates: number, -- plaques du village posées (0..25)
	tier: number, -- palier de renommée (RenownTier.TierOf, 0..10)
	altBar: boolean, -- bar d'altitude construit
	chapter: number, -- chapitre de l'histoire en cours (attribut StoryChapter)
	storyOn: boolean, -- l'histoire est jouée (D13) ; faux : replis `fallback`
}

-- Faits qui décident l'étape ouverte (StationModelRules.StageOf) ; jamais venus du client.
export type StageFacts = {
	notebook: boolean, -- E1
	villageOpen: boolean, -- E2
	tier: number, -- E3 (palier 3), E4 (palier 4 : hôtel), E5 (palier 5), E6 (palier 6), E7 (palier 7), E8 (palier 9)
}

-- Refus des Remotes des modèles (Strings.BuildMenu.Refusals, ui-ux ; ActionResult.error). Codes en plus de
-- Station.ActionError : "Current", "Cooldown", "Grooming", "Race", "Collaborator", "NotOwned", "WrongType".
export type ModelRefusal =
	"NotLoaded"
	| "Unavailable"
	| "Invalid"
	| "Locked"
	| "Current"
	| "Cooldown"
	| "Grooming"
	| "Race"
	| "Maintenance"
	| "Collaborator"
	| "NotOwned"
	| "WrongType"
	| "Funds"
	| "Busy"
	| "Phase"

-- Portée de « Décorer pour moi » : "Fill" = emplacements non épinglés ; "Redo" = tous (épingles retirées).
export type AutoScope = "Fill" | "Redo"

-- Résultat pur de « Décorer pour moi » (StationModelRules.AutoPlan) : nouvelles listes, coût, nombres.
export type AutoPlan = {
	decor: { [string]: { DecorEntry } },
	reserve: { [string]: { number } },
	cost: number, -- CENTIMES de bases achetées
	placed: number, -- emplacements remplis par cette action
	empty: number, -- emplacements ouverts restés vides (argent insuffisant, aucune base vendue)
}

-- ===== Instantané client (attribut Player JSON `StationModels`, ClientContract) =====
-- Forme de UI/BuildMenuRules (contrat du §6.2) ; AFFICHAGE seulement, le serveur revalide tout.

export type ModelInfoView = { id: string, order: number, style: string, condition: string }

export type DecorObjectView = {
	index: number, -- rang dans Catalog.Order (0 = base)
	name: string, -- identifiant (objet) ou clé de base ; le nom affiché est dans UI/Strings
	rarity: string?,
	stars: number?,
	style: string?,
	base: boolean?,
	baseKey: string?,
	priceCents: number?, -- base : prix d'aujourd'hui ; nil : gratuit (en réserve)
	reserve: number?,
	placedAt: string?,
}

export type DecorSlotView = {
	id: string,
	type: string,
	importance: number, -- plus grand = plus visible (contrat ui-ux : inverse du rang des plans)
	place: string?,
	filled: DecorObjectView?,
	pinned: boolean?,
}

export type ModelsSnapshot = {
	current: string,
	unlocked: { string },
	seen: { string },
	cooldownEnds: number, -- Workspace:GetServerTimeNow() de fin d'attente (0 = aucune)
	blocked: string?, -- "Grooming" | "Race" | "Maintenance" | "Collaborator"
	stage: number,
	slots: { DecorSlotView },
	objects: { [string]: { DecorObjectView } }, -- type -> objets possédés (collection) et bases
}

local DECOR_SLOT_TYPE_LIST: { DecorSlotType } = table.freeze({
	"Fir",
	"BigFir",
	"Bench",
	"Lamp",
	"PathLight",
	"Garland",
	"Deckchair",
	"Parasol",
	"Snowman",
	"Igloo",
	"Flag",
	"Arch",
	"SmallDecor",
	"Monument",
} :: { DecorSlotType })

local DECOR_SLOT_TYPES: { [string]: boolean } = {}
for _, slotType in DECOR_SLOT_TYPE_LIST do
	DECOR_SLOT_TYPES[slotType] = true
end
table.freeze(DECOR_SLOT_TYPES)

-- Emprises (L × P en studs, hauteur max) : annexe A. Guirlande : aucune emprise au sol (accroches).
local FOOTPRINTS: { [string]: { w: number, d: number, h: number } } = table.freeze({
	Fir = table.freeze({ w = 9, d = 9, h = 18 }),
	BigFir = table.freeze({ w = 14, d = 14, h = 30 }),
	Bench = table.freeze({ w = 7, d = 4, h = 5 }),
	Lamp = table.freeze({ w = 3, d = 3, h = 13 }),
	PathLight = table.freeze({ w = 2, d = 2, h = 4 }),
	Garland = table.freeze({ w = 0, d = 0, h = 12 }),
	Deckchair = table.freeze({ w = 4, d = 6, h = 4 }),
	Parasol = table.freeze({ w = 4, d = 4, h = 10 }),
	Snowman = table.freeze({ w = 6, d = 6, h = 8 }),
	Igloo = table.freeze({ w = 12, d = 12, h = 8 }),
	Flag = table.freeze({ w = 7, d = 3, h = 23 }),
	Arch = table.freeze({ w = 32, d = 8, h = 22 }),
	SmallDecor = table.freeze({ w = 9, d = 5, h = 6 }),
	Monument = table.freeze({ w = 24, d = 24, h = 40 }),
})

-- Bases sans coffre par type (annexe A), dans l'ordre SAUVEGARDÉ (indice 1..3 de DecorEntry.base). Genres de
-- Types/Station : prix Config/Economy.Decor, beauté Config/Economy.Beauty.Points. Arche : offerte par l'objectif
-- « Station de carte postale », jamais vendue. Igloo et Monument : bases à créer (pas encore vendues).
local BASES: { [string]: { DecorBase } } = table.freeze({
	Fir = table.freeze({
		table.freeze({ key = "FirSmall", kind = "FirSmall" }),
		table.freeze({ key = "Tree", kind = "Tree" }),
		table.freeze({ key = "FirSnow", kind = "FirSnow" }),
	}),
	BigFir = table.freeze({ table.freeze({ key = "FirLarge", kind = "FirLarge" }) }),
	Bench = table.freeze({ table.freeze({ key = "Bench", kind = "Bench" }) }),
	Lamp = table.freeze({ table.freeze({ key = "Lamp", kind = "Lamp" }) }),
	PathLight = table.freeze({ table.freeze({ key = "BollardLight", kind = "BollardLight" }) }),
	Garland = table.freeze({ table.freeze({ key = "Bunting", kind = nil }) }),
	Deckchair = table.freeze({ table.freeze({ key = "Deckchair", kind = "Deckchair" }) }),
	Parasol = table.freeze({ table.freeze({ key = "Parasol", kind = "Parasol" }) }),
	Snowman = table.freeze({ table.freeze({ key = "Snowman", kind = "Snowman" }) }),
	Igloo = table.freeze({ table.freeze({ key = "GardenIgloo", kind = nil }) }),
	Flag = table.freeze({ table.freeze({ key = "FlagPole", kind = "FlagPole" }) }),
	Arch = table.freeze({ table.freeze({ key = "WelcomeArch", kind = nil }) }),
	SmallDecor = table.freeze({
		table.freeze({ key = "SledWood", kind = "SledWood" }),
		table.freeze({ key = "Woodpile", kind = "Woodpile" }),
		table.freeze({ key = "SkiRack", kind = "SkiRack" }),
	}),
	Monument = table.freeze({ table.freeze({ key = "SnowSculpture", kind = nil }) }),
})

local UNLOCK_CONDITIONS: { [string]: boolean } = table.freeze({
	Start = true,
	Notebook = true,
	Clients1000 = true,
	Tier3 = true,
	Tier4 = true,
	Tier5 = true,
	Tier6 = true,
	Tier8 = true,
	AltBar = true,
	Village = true,
	Chapter7 = true,
})

local BUILDING_SLOTS: { BuildingSlot } = table.freeze({
	"Rental",
	"Groomer",
	"Photo",
	"Lockers",
	"Wine",
	"Sled",
	"School",
	"Hotel",
	"AltBar",
	"Treehouse",
} :: { BuildingSlot })

-- Genre de bâtiment (Types/Station) -> famille d'emplacement du modèle (BuildKind ; ConstructionService).
local KIND_TO_BUILDING: { [string]: BuildingSlot } = table.freeze({
	Rental = "Rental" :: BuildingSlot,
	Groomer = "Groomer" :: BuildingSlot,
	PhotoSpot = "Photo" :: BuildingSlot,
	SkiLockers = "Lockers" :: BuildingSlot,
	MulledWineStand = "Wine" :: BuildingSlot,
	KidsSledRun = "Sled" :: BuildingSlot,
})

return table.freeze({
	DecorSlotTypeList = DECOR_SLOT_TYPE_LIST,
	DecorSlotTypes = DECOR_SLOT_TYPES,
	Footprints = FOOTPRINTS,
	Bases = BASES,
	UnlockConditions = UNLOCK_CONDITIONS,
	BuildingSlots = BUILDING_SLOTS,
	KindToBuilding = KIND_TO_BUILDING,
	ModelCount = 10,
	MaxModels = 255, -- borne du format (`md` : un entier 1..255)
	CooldownSeconds = 20, -- §4.3 : 1 changement de modèle toutes les 20 s au plus
	StageCount = 9, -- E0 à E8
	MaxEntriesPerType = 64, -- borne du codage (plus grand nombre d'emplacements d'un type : 32, + réserve)
	MaxReservePerBase = 99, -- bases rangées gardées par base (au-delà : refus de ranger, rien n'est perdu)
	StudsPerMeter = 2.5,
	-- Décors visibles (point 6.5, Services/StationDecorService) : instances au plus dans le dossier des décors d'UNE
	-- station (Model compris). Au-delà : les emplacements les moins importants restent vides à l'écran (beauté inchangée).
	DecorInstanceBudget = 2000,
	-- Emplacement fixe du Réveil déjà occupé par le décor de son bouton (ancien système, station.buildings) : même
	-- position à cette distance près (studs). Le décor du bouton reste ; l'emplacement est « pris ».
	ReveilToleranceStuds = 1.5,
	-- Quartiers de renommée (point 6.6, Controllers/QuarterController) : bascule proche / lointaine vers 60 m, avec 5 m
	-- d'hystérésis ; sortie des 8 maisons en 3 s ; ligne « s'éveillent » envoyée après la sortie.
	QuarterLodMeters = 60,
	QuarterLodHysteresisMeters = 5,
	QuarterRiseSeconds = 3,
})
