--!strict
-- Station : contrats de la station d'un joueur (objets posés, erreurs d'action, formes codées). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Coordonnées dans le repère LOCAL de la vallée (plan XZ, studs) :
-- la hauteur n'est jamais stockée, le serveur la recalcule sur le terrain fixe (docs/TechnicalArchitecture.md §2, §5).

-- Catalogue des bâtiments du prototype D3 (prix : Config/Economy). Location et café ont 2 niveaux ; les
-- décorations (sapin, banc, lampadaire) sont des bâtiments de niveau 1, éventuellement offerts (palier de réputation).
export type BuildingKind = "Rental" | "Cafe" | "Tree" | "Bench" | "Lamp"
export type LiftKind = "TBar"
export type ZoneKind = "Building" | "Slope" | "Lift"
export type Difficulty = "Green" | "Blue" | "Red" | "Black"

-- Champs communs aux objets payants (schéma v2, jalon 2 : format seulement, aucune logique de construction) :
--   level  : entier 1..Limits.SchemaMaxLevel (jeu : 1..Limits.MaxLevel)
--   paid   : CENTIMES réellement payés, améliorations comprises (base du remboursement à 100 %, GDD §5)
--   gifted : objet offert (palier de réputation) -> remboursement 0 € quel que soit `paid`
-- rot : entier 0..Limits.RotationSteps-1 (pas de 15°).
export type BuildingRecord = {
	id: number,
	kind: BuildingKind,
	x: number,
	z: number,
	rot: number,
	level: number,
	paid: number,
	gifted: boolean,
}
-- width en studs ; points de contrôle du tracé, 2..Limits.MaxSlopePoints. paid : centimes payés pour ce tracé.
export type SlopeRecord = { id: number, width: number, paid: number, points: { Vector2 } }
export type LiftRecord = { id: number, kind: LiftKind, bottom: Vector2, top: Vector2, level: number, paid: number }

-- Forme en mémoire (serveur). nextId : prochain identifiant libre, partagé par tous les objets de la station.
export type StationData = {
	nextId: number,
	buildings: { BuildingRecord },
	slopes: { SlopeRecord },
	lifts: { LiftRecord },
}

-- Refus d'une action (ActionResult.error). "Locked" (jalon 3) : élément verrouillé tant que la station n'est
-- pas ouverte (GDD §5 : location, café et décorations se débloquent à l'ouverture).
export type ActionError = "NotLoaded" | "NotOwner" | "OutOfZone" | "Overlap" | "Cap" | "Funds" | "Invalid" | "Locked"

-- Métriques calculées par le serveur (jamais sauvegardées, jamais acceptées du client).
export type SlopeInfo = {
	id: number,
	length: number,
	maxGradient: number,
	difficulty: Difficulty,
	startWorld: Vector3,
	endWorld: Vector3,
}
export type LiftInfo = {
	id: number,
	length: number,
	rideSeconds: number,
	capacityPerMinute: number,
	bottomWorld: Vector3,
	topWorld: Vector3,
}

-- ===== Forme codée sur disque (Utilities/StationCodec) =====
-- Coordonnées quantifiées au demi-stud : x2 = arrondi(x * 2), entiers.
-- Schéma v2 (forme v1 entre parenthèses, convertie par la migration PlayerData v1 -> v2) :
-- Bâtiment : { id, kind, x2, z2, rot, level, paid, gifted (0 | 1) }   (v1 : { id, kind, x2, z2, rot })
export type EncodedBuilding = { number | string }
-- Piste : { id, width2, paid, x2, z2, x2, z2, ... }                    (v1 : { id, width2, x2, z2, ... })
export type EncodedSlope = { number }
-- Téléski : { id, "TBar", bx2, bz2, tx2, tz2, level, paid }            (v1 : { id, "TBar", bx2, bz2, tx2, tz2 })
export type EncodedLift = { number | string }
-- n : nextId ; b, s, l : listes codées.
export type EncodedStation = {
	n: number,
	b: { EncodedBuilding },
	s: { EncodedSlope },
	l: { EncodedLift },
}

local BUILDING_KINDS: { [string]: boolean } =
	table.freeze({ Rental = true, Cafe = true, Tree = true, Bench = true, Lamp = true })
local LIFT_KINDS: { [string]: boolean } = table.freeze({ TBar = true })

local Station = {}

-- Ensembles fermés pour Guard.OneOf et le décodage.
Station.BuildingKinds = BUILDING_KINDS
Station.LiftKinds = LIFT_KINDS
-- Liste ordonnée des genres de bâtiments (même contenu que BuildingKinds).
Station.BuildingKindList = table.freeze({ "Rental", "Cafe", "Tree", "Bench", "Lamp" } :: { BuildingKind })

function Station.Empty(): StationData
	return { nextId = 1, buildings = {}, slopes = {}, lifts = {} }
end

return table.freeze(Station)
