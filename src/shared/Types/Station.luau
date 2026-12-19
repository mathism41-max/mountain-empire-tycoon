--!strict
-- Station : contrats de la station d'un joueur (objets posés, erreurs d'action, formes codées). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Coordonnées dans le repère LOCAL de la vallée (plan XZ, studs) :
-- la hauteur n'est jamais stockée, le serveur la recalcule sur le terrain fixe (docs/TechnicalArchitecture.md §2, §5).

-- Catalogue des bâtiments du prototype D3 (prix : Config/Economy). Location et café ont 2 niveaux ; les
-- décorations (sapin, banc, lampadaire) sont des bâtiments de niveau 1, éventuellement offerts (palier de réputation).
-- Phase 3 (GDD v1.3 §10.6, kit importé dans ReplicatedStorage.MET_Assets) : décorations du kit (vendues) et repère
-- offert (WelcomeArch : objectif « Station de carte postale », jamais vendu). Phase 3, tranche B (GDD v1.3 §10.2) :
-- "Groomer" = garage de la dameuse (bâtiment de service, 120 € dameuse comprise, 1 par vallée, débloqué à 2 étoiles).
-- Les noms sont SAUVEGARDÉS : ne jamais renommer un genre existant.
export type BuildingKind =
	"Rental"
	| "Cafe"
	| "Tree"
	| "Bench"
	| "Lamp"
	| "FirSmall"
	| "FirLarge"
	| "FirSnow"
	| "Deckchair"
	| "Parasol"
	| "SkiRack"
	| "BollardLight"
	| "Snowman"
	| "SledWood"
	| "Woodpile"
	| "FlagPole"
	| "WelcomeArch"
	| "Groomer"
	-- Construction encadrée (B6, DEC-048, DEC-051) : petits commerces et piste de luge des enfants, construits sur des
	-- emplacements (Config/ValleyTemplate.Emplacements, familles Shop et Sled), prix de Config/EconomyProgression.
	| "PhotoSpot"
	| "SkiLockers"
	| "MulledWineStand"
	| "KidsSledRun"
-- Alpha, lot 2 (spec phase 4 §3 A1) : "Chair" = télésiège 4 places (1 par vallée, 2e couloir de remontée).
export type LiftKind = "TBar" | "Chair"
export type ZoneKind = "Building" | "Slope" | "Lift"
export type Difficulty = "Green" | "Blue" | "Red" | "Black"

-- Champs communs aux objets payants (schéma v2, jalon 2 : format seulement, aucune logique de construction) :
--   level  : entier 1..Limits.SchemaMaxLevel (jeu : 1..Limits.MaxLevel)
--   paid   : CENTIMES réellement payés, améliorations comprises (base du remboursement à 100 %, GDD §5)
--   gifted : objet offert (palier de réputation) -> remboursement 0 € quel que soit `paid`
-- rot : entier 0..Limits.RotationSteps-1 (pas de 15°).
-- Phase 3, schéma v6 (champs OPTIONNELS : absents = valeurs d'origine ; utilisés depuis la tranche B) :
--   colors  : 3 emplacements de couleur (principal, secondaire, accent), entiers 0..Limits.SchemaMaxColor ;
--             0 = couleur d'origine ; en jeu 1..#Config/Customization.Palette (8 couleurs, GDD §10.4) : toute autre
--             valeur est refusée par le serveur (BuildPaint) et affichée comme la couleur d'origine
--   fineRot : degrés AJOUTÉS au cran (0..Limits.FineRotationMax) : orientation au degré = rot x 15 + fineRot
--             (CustomizeRules.Degrees / Turn : emprises, règles et modèle tournés au degré près). Depuis B6, plus aucune
--             rotation fine n'est posée (décor à 45°, bâtiments à l'orientation de leur emplacement) : seulement relu.
-- Construction encadrée, schéma v10 (B6, CONSTRUCTION_ENCADREE §5.1) :
--   spot : identifiant de l'emplacement (Config/ValleyTemplate.Emplacements, Types/Spots) d'un genre de placement
--          "Spot". L'EMPLACEMENT FAIT FOI : x, z, rot sont recalculés depuis le gabarit à chaque chargement
--          (SpotRules.Reconcile) et fineRot vaut 0. nil pour un décor ou le café (place fixe).
export type BuildingRecord = {
	id: number,
	kind: BuildingKind,
	x: number,
	z: number,
	rot: number,
	level: number,
	paid: number,
	gifted: boolean,
	colors: { number }?,
	fineRot: number?,
	spot: string?,
}
-- width en studs ; points de contrôle du tracé, 2..Limits.MaxSlopePoints (jeu : Economy.Slope.MinPoints..MaxPoints,
-- du départ en haut à l'arrivée en bas). paid : centimes payés pour ce tracé.
-- Phase 3, schéma v6 : snow = qualité de la neige de chaque tronçon de Economy.Snow.SectionLength (20 m), du départ
-- (haut) à l'arrivée (bas), 0..100 par pas de 0,5 (Utilities/SnowRules). Absent = neige naturelle (0). Seul
-- SlopeService l'écrit (nouvelle piste = 0, usure à chaque descente, damage en tranche B).
-- LiftRecord : bottom = gare aval (en bas), top = gare amont (en haut), repère local. colors : comme les bâtiments.
export type SlopeRecord = { id: number, width: number, paid: number, points: { Vector2 }, snow: { number }? }
export type LiftRecord = {
	id: number,
	kind: LiftKind,
	bottom: Vector2,
	top: Vector2,
	level: number,
	paid: number,
	colors: { number }?,
}

-- Entrées d'un genre INCONNU de ce code (ajouté par une version plus récente du jeu), relues bien formées et gardées
-- TELLES QUELLES pour être réécrites à l'identique (Utilities/StationCodec, garde de publication du lot 2 : un serveur
-- resté sur une ancienne version ne détruit plus les objets qu'il ne connaît pas). Aucun service ne les lit.
export type ForeignEntries = { buildings: { { any } }, lifts: { { any } } }

-- Forme en mémoire (serveur). nextId : prochain identifiant libre, partagé par tous les objets de la station.
-- foreign : entrées de genre inconnu (nil si aucune) ; leurs identifiants restent réservés (nextId au-delà).
export type StationData = {
	nextId: number,
	buildings: { BuildingRecord },
	slopes: { SlopeRecord },
	lifts: { LiftRecord },
	foreign: ForeignEntries?,
}

-- Refus d'une action (ActionResult.error). "Locked" (jalon 3) : élément verrouillé tant que la station n'est
-- pas ouverte (GDD §5 : location, café et décorations se débloquent à l'ouverture).
-- Jalon 4 (piste, téléski ; correctif QA E3-06) :
--   TooShort / TooLong : longueur hors bornes (piste 150-400 m, téléski 150-350 m : Config/Economy)
--   NotDownhill        : un tronçon de piste ne descend pas, ou le téléski ne monte pas la pente
--   NotLinked          : départ / arrivée de piste à plus de Slope.StationReach des gares (quand les deux existent)
--   TooFar             : point visé trop loin du personnage (Limits.MaxBuildReach ; GDD §5 « distance »)
-- Jalon 5 (correctif QA E3-03 b) :
--   Maintenance        : objets de ce genre en quarantaine au chargement (carte en erreur) : pose, démolition et
--                        amélioration refusées pendant la session, rien n'est modifié ni écrit
-- Critère 19c (collisions, risques QA R1 à R3, 2026-12-06), bâtiments seulement :
--   SpawnArea          : l'emprise touche la zone d'apparition (disque World.SpawnClearRadius autour du Spawn)
--   OnAvatar           : l'emprise recouvre un avatar (le sien ou celui d'un visiteur, marge World.AvatarClearance)
--   TooSteep           : le sol sous l'emprise (centre + 4 coins) varie de plus de World.MaxFootingDrop
-- Phase 3, tranche B (dameuse, GDD v1.3 §10.2) :
--   NoGroomer          : « Damer la piste » sans garage de dameuse posé (et reconstruit) dans SA station
--   NoSlope            : « Damer la piste » sans piste valide (mesurée) dans SA station
--   Busy               : dameuse déjà en route (un seul passage à la fois par joueur)
-- Alpha, lot 1 (Utilities/AlphaRequests, AlphaGateService) :
--   Unavailable        : intention de l'alpha déclarée mais pas encore branchée (refus propre, rien n'est modifié)
--   Phase, Owned, NotReady, NoStock, Points : refonte des 10 premières minutes (Types/Refonte, Utilities/RefonteRequests)
export type ActionError =
	"NotLoaded"
	| "NotOwner"
	| "OutOfZone"
	| "Overlap"
	| "Cap"
	| "Funds"
	| "Invalid"
	| "Locked"
	| "TooShort"
	| "TooLong"
	| "NotDownhill"
	| "NotLinked"
	| "TooFar"
	| "Maintenance"
	| "SpawnArea"
	| "OnAvatar"
	| "TooSteep"
	| "NoGroomer"
	| "NoSlope"
	| "Busy"
	| "Daytime" -- dameuse : elle ne sort que la nuit (GroomerRules.CanStartIn, 2026-12-08)
	| "Unavailable"
	| "RegionRestricted" -- DEC-107 E : achat de coffre en € refusé (PolicyService, Services/RegionPolicyService)
	-- Refonte (Types/Refonte, B2) :
	| "Phase" -- action d'une autre phase (bouton au sol après le carnet d'Émile, arbre pendant le Réveil)
	| "Owned" -- déjà acheté (bouton, embauche, compétence)
	| "NotReady" -- cadeau du jour pas encore prêt (20 h)
	| "NoStock" -- aucun boost gratuit en réserve
	| "Points" -- pas assez de ❄
	| "Full" -- arbre v2 (QA m9) : cloche prête mais la file des groupes ne peut pas recevoir le car d'Émile
	-- Construction encadrée (B6, CONSTRUCTION_ENCADREE §5.1 et §5.2) :
	| "SpotInvalid" -- emplacement inconnu, d'une famille qui n'accepte pas ce genre, ou genre qui ne se pose pas là
	| "SpotTaken" -- emplacement déjà occupé par un objet vivant
	| "OnSpot" -- décor refusé sur un emplacement (libre ou pris, + 1 m)
	| "OnAlley" -- décor refusé sur une allée des skieurs
	-- Modèles de station (DEC-098, Types/StationModels.ModelRefusal ; textes : Strings.BuildMenu.Refusals) :
	| "Current" -- modèle déjà adopté, ou objet déjà posé sur cet emplacement ; SkillRespec : aucune compétence à rendre
	| "Cooldown" -- 1 changement de modèle / 20 s ; SkillRespec (DEC-136) : 1 réattribution / 20 h (waitSeconds)
	| "Grooming" -- dameuse en route : pas de changement de modèle
	| "Race" -- descente chronométrée en cours
	| "Collaborator" -- réservé (station d'un autre joueur) : jamais renvoyé tant que les collaborateurs n'existent pas
	| "NotOwned" -- objet de la Collection non possédé
	| "WrongType" -- objet d'un autre type que l'emplacement
	-- Menu Objectifs en chapitres (2026-12-17, ChapterCollect ; Utilities/ObjectivesBookRules.ClaimRefusal) :
	| "Unknown"
	| "NotCurrent"
	| "NotFinished"
	| "AlreadyClaimed"

-- Métriques calculées par le serveur (jamais sauvegardées, jamais acceptées du client) : Utilities/SlopeRules
-- (SlopeMetrics) et Utilities/LiftRules (LiftMetrics), jalon 4.

-- ===== Forme codée sur disque (Utilities/StationCodec) =====
-- Coordonnées quantifiées au demi-stud : x2 = arrondi(x * 2), entiers.
-- Schéma v2 (forme v1 entre parenthèses, convertie par la migration PlayerData v1 -> v2) :
-- Bâtiment : { id, kind, x2, z2, rot, level, paid, gifted (0 | 1) }   (v1 : { id, kind, x2, z2, rot })
--   schéma v6 : + { c1, c2, c3, fineRot } en fin d'entrée (12 éléments) ; une entrée à 8 éléments reste lue
--   (couleurs d'origine, aucun degré en plus) : le format v6 n'ajoute qu'à la fin, rien n'est réinterprété.
--   schéma v10 (B6) : + { spot } (13 éléments, chaîne Types/Spots.IdPattern) pour un bâtiment posé sur un
--   emplacement ; un décor reste à 12 éléments. Un serveur v9 ne lit pas une entrée à 13 éléments : d'où la version.
export type EncodedBuilding = { number | string }
-- Piste : { id, width2, paid, x2, z2, x2, z2, ... }                    (v1 : { id, width2, x2, z2, ... })
export type EncodedSlope = { number }
-- Téléski : { id, "TBar", bx2, bz2, tx2, tz2, level, paid }            (v1 : { id, "TBar", bx2, bz2, tx2, tz2 })
--   schéma v6 : + { c1, c2, c3 } (11 éléments) ; 8 éléments toujours lus.
export type EncodedLift = { number | string }
-- Neige (schéma v6) : { slopeId, h1, h2, ... } ; h = qualité x 2 (entier 0..200 : pas de 0,5 exact).
export type EncodedSnow = { number }
-- n : nextId ; b, s, l : listes codées ; q (v6, optionnelle) : neige des pistes.
export type EncodedStation = {
	n: number,
	b: { EncodedBuilding },
	s: { EncodedSlope },
	l: { EncodedLift },
	q: { EncodedSnow }?,
}

local BUILDING_KINDS: { [string]: boolean } = table.freeze({
	Rental = true,
	Cafe = true,
	Tree = true,
	Bench = true,
	Lamp = true,
	FirSmall = true,
	FirLarge = true,
	FirSnow = true,
	Deckchair = true,
	Parasol = true,
	SkiRack = true,
	BollardLight = true,
	Snowman = true,
	SledWood = true,
	Woodpile = true,
	FlagPole = true,
	WelcomeArch = true,
	Groomer = true,
	PhotoSpot = true,
	SkiLockers = true,
	MulledWineStand = true,
	KidsSledRun = true,
})
local LIFT_KINDS: { [string]: boolean } = table.freeze({ TBar = true, Chair = true })

local Station = {}

-- Ensembles fermés pour Guard.OneOf et le décodage.
Station.BuildingKinds = BUILDING_KINDS
Station.LiftKinds = LIFT_KINDS
-- Liste ordonnée des genres de bâtiments (même contenu que BuildingKinds).
Station.BuildingKindList = table.freeze({
	"Rental",
	"Cafe",
	"Tree",
	"Bench",
	"Lamp",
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
	"Groomer",
	"PhotoSpot",
	"SkiLockers",
	"MulledWineStand",
	"KidsSledRun",
} :: { BuildingKind })

function Station.Empty(): StationData
	return { nextId = 1, buildings = {}, slopes = {}, lifts = {} }
end

return table.freeze(Station)
