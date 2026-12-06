--!strict
-- Station : contrats de la station d'un joueur (objets posés, erreurs d'action, formes codées). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Coordonnées dans le repère LOCAL de la vallée (plan XZ, studs) :
-- la hauteur n'est jamais stockée, le serveur la recalcule sur le terrain fixe (docs/TechnicalArchitecture.md §2, §5).

-- Catalogue des bâtiments du prototype D3 (Config/Buildings, à venir : valeurs Game & Economy).
export type BuildingKind = "Rental" | "Cafe"
export type LiftKind = "TBar"
export type ZoneKind = "Building" | "Slope" | "Lift"
export type Difficulty = "Green" | "Blue" | "Red" | "Black"

-- rot : entier 0..Limits.RotationSteps-1 (pas de 15°).
export type BuildingRecord = { id: number, kind: BuildingKind, x: number, z: number, rot: number }
-- width en studs ; points de contrôle du tracé, 2..Limits.MaxSlopePoints.
export type SlopeRecord = { id: number, width: number, points: { Vector2 } }
export type LiftRecord = { id: number, kind: LiftKind, bottom: Vector2, top: Vector2 }

-- Forme en mémoire (serveur). nextId : prochain identifiant libre, partagé par tous les objets de la station.
export type StationData = {
	nextId: number,
	buildings: { BuildingRecord },
	slopes: { SlopeRecord },
	lifts: { LiftRecord },
}

-- Refus d'une action (ActionResult.error).
export type ActionError = "NotLoaded" | "NotOwner" | "OutOfZone" | "Overlap" | "Cap" | "Funds" | "Invalid"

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
-- Bâtiment : { id, kind, x2, z2, rot }
export type EncodedBuilding = { number | string }
-- Piste : { id, width2, x2, z2, x2, z2, ... }
export type EncodedSlope = { number }
-- Téléski : { id, "TBar", bx2, bz2, tx2, tz2 }
export type EncodedLift = { number | string }
-- n : nextId ; b, s, l : listes codées.
export type EncodedStation = {
	n: number,
	b: { EncodedBuilding },
	s: { EncodedSlope },
	l: { EncodedLift },
}

local BUILDING_KINDS: { [string]: boolean } = table.freeze({ Rental = true, Cafe = true })
local LIFT_KINDS: { [string]: boolean } = table.freeze({ TBar = true })

local Station = {}

-- Ensembles fermés pour Guard.OneOf et le décodage.
Station.BuildingKinds = BUILDING_KINDS
Station.LiftKinds = LIFT_KINDS

function Station.Empty(): StationData
	return { nextId = 1, buildings = {}, slopes = {}, lifts = {} }
end

return table.freeze(Station)
