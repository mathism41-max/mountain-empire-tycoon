--!strict
-- ConstructionRules : règles PURES de la construction de base (intention valide, déblocage, plafonds, zone, chevauchement, portée, fonds, remboursement, revalidation et quarantaine au chargement). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Le serveur (ConstructionService) DÉCIDE avec ces règles ; le client (BuildController)
-- les applique seulement pour colorer l'aperçu (indicatif). Testé par tests/unit/Construction.spec.
-- Montants en CENTIMES. Coordonnées dans le plan local de la vallée (studs). docs/TechnicalArchitecture.md §3.

local Buildings = require(script.Parent.Parent.Config.Buildings)
local BuildGeometry = require(script.Parent.BuildGeometry)
local EconomyRules = require(script.Parent.EconomyRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Parent.Types.Station)

type Zone = BuildGeometry.Zone
type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

-- Forme minimale d'un objet déjà posé (enregistrement serveur ou attributs d'un Model côté client).
export type Placed = { id: number, kind: string, x: number, z: number, rot: number }

export type PlacementContext = {
	zones: { Zone }, -- zones "Building" de la vallée du joueur
	buildings: { Placed }, -- objets déjà posés dans SA station
	stationOpen: boolean,
	balance: number?, -- solde en centimes ; nil = fonds non vérifiés
	-- E3-06 : portée. checkReach = true -> refus TooFar si `reachFrom` (position locale du personnage) est nil ou
	-- à plus de Limits.MaxBuildReach du centre. checkReach absent ou false : portée non vérifiée (tests).
	checkReach: boolean?,
	reachFrom: Vector2?,
}

export type Removal = { record: BuildingRecord, reason: ActionError }

local ConstructionRules = {}

function ConstructionRules.GetSpec(kind: unknown): Buildings.BuildingSpec?
	if typeof(kind) ~= "string" then
		return nil
	end
	return Buildings.Specs[kind]
end

local function isFiniteIn(value: unknown, limit: number): boolean
	return typeof(value) == "number" and value == value and value >= -limit and value <= limit
end

-- Intention bien formée : genre du catalogue, x et z finis dans ±CoordinateLimit, rot entier 0..23.
function ConstructionRules.IsValidIntent(kind: unknown, x: unknown, z: unknown, rot: unknown): boolean
	return ConstructionRules.GetSpec(kind) ~= nil
		and isFiniteIn(x, Limits.CoordinateLimit)
		and isFiniteIn(z, Limits.CoordinateLimit)
		and typeof(rot) == "number"
		and rot == rot
		and math.floor(rot) == rot
		and rot >= 0
		and rot <= Limits.RotationSteps - 1
end

function ConstructionRules.CountKind(buildings: { Placed }, kind: string): number
	local count = 0
	for _, placed in buildings do
		if placed.kind == kind then
			count += 1
		end
	end
	return count
end

-- Plafond atteint (global Limits.MaxBuildings ou par genre Config/Buildings.maxCount) ?
function ConstructionRules.AtCap(buildings: { Placed }, kind: string): boolean
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return true
	end
	return #buildings >= Limits.MaxBuildings or ConstructionRules.CountKind(buildings, kind) >= spec.maxCount
end

-- L'emprise (genre, position, cran) est-elle entièrement dans les zones ?
function ConstructionRules.InZone(zones: { Zone }, kind: string, p: Vector2, rot: number): boolean
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return false
	end
	return BuildGeometry.FootprintInZones(zones, p, spec.footprint, BuildGeometry.YawOf(rot))
end

-- Identifiant du premier objet posé chevauché (ignoreId exclu), nil si aucun.
function ConstructionRules.FindOverlap(
	buildings: { Placed },
	kind: string,
	p: Vector2,
	rot: number,
	ignoreId: number?
): number?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return nil
	end
	local yaw = BuildGeometry.YawOf(rot)
	for _, placed in buildings do
		local other = Buildings.Specs[placed.kind]
		if other ~= nil and placed.id ~= ignoreId then
			local overlaps = BuildGeometry.RectsOverlap(
				p,
				spec.footprint,
				yaw,
				Vector2.new(placed.x, placed.z),
				other.footprint,
				BuildGeometry.YawOf(placed.rot)
			)
			if overlaps then
				return placed.id
			end
		end
	end
	return nil
end

-- Contrôle complet d'une pose, dans l'ordre : Invalid, Locked, Cap, OutOfZone, Overlap, TooFar (si demandé), Funds.
-- (La hauteur du terrain, la propriété de la vallée et le débit sont vérifiés par le serveur en plus.)
-- Renvoie (accepté, refus, prix en centimes si le genre est connu).
function ConstructionRules.CheckPlacement(
	context: PlacementContext,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown
): (boolean, ActionError?, number?)
	if not ConstructionRules.IsValidIntent(kind, x, z, rot) then
		return false, "Invalid", nil
	end
	local spec = Buildings.Specs[kind :: string]
	local p = Vector2.new(x :: number, z :: number)
	local r = rot :: number
	if spec.requiresOpen and not context.stationOpen then
		return false, "Locked", spec.cost
	end
	if ConstructionRules.AtCap(context.buildings, spec.kind) then
		return false, "Cap", spec.cost
	end
	if not ConstructionRules.InZone(context.zones, spec.kind, p, r) then
		return false, "OutOfZone", spec.cost
	end
	if ConstructionRules.FindOverlap(context.buildings, spec.kind, p, r, nil) ~= nil then
		return false, "Overlap", spec.cost
	end
	if context.checkReach and not ConstructionRules.WithinReach(context.reachFrom, { p }) then
		return false, "TooFar", spec.cost
	end
	if context.balance ~= nil and spec.cost > context.balance then
		return false, "Funds", spec.cost
	end
	return true, nil, spec.cost
end

-- Remboursement d'une démolition (GDD §5) : DemolishRefundPercent (100 %) du prix payé, améliorations
-- comprises ; objet offert : GiftedRefundPercent (0 %). Entier, arrondi au centime inférieur. Correctif QA
-- E3-04 : le prix payé est d'abord borné (EconomyRules.ClampPaid : max(plafond historique du genre, prix actuel),
-- règle E4-03).
-- `kind` : BuildingKind, "Slope" ou "TBar".
function ConstructionRules.RefundFor(record: { kind: string, level: number, paid: number, gifted: boolean }): number
	return EconomyRules.RefundFor(record.kind, record.level, record.paid, record.gifted)
end

-- Correctif QA E3-06 : le point visé est-il à portée du personnage ? `from` = position locale du personnage
-- (nil = pas de personnage : hors de portée). Distance À PLAT au point le plus proche de `path` (1 point pour
-- un bâtiment, la ligne brisée d'une piste, le segment d'un téléski). reach par défaut : Limits.MaxBuildReach.
function ConstructionRules.WithinReach(from: Vector2?, path: { Vector2 }, reach: number?): boolean
	if from == nil or #path == 0 then
		return false
	end
	return BuildGeometry.DistanceToPolyline(from, path) <= (reach or Limits.MaxBuildReach)
end

-- Correctif QA E3-03 : faut-il mettre la revalidation au chargement en QUARANTAINE (ne rien retirer, ne rien
-- rembourser, ne rien écrire) ? Oui si la carte est en erreur, si la station a des objets mais que la vallée n'a
-- aucune zone du genre concerné, si le terrain manque sous un objet (erreur de carte, D2 : terrain fixe), ou si
-- la revalidation retirerait plus de la moitié des objets (au moins 2) : une démolition en masse signale une
-- carte modifiée par erreur plutôt que des objets invalides. Renvoie (quarantaine ?, raison).
export type QuarantineInput = {
	mapError: boolean,
	zoneCount: number,
	total: number, -- objets sauvegardés de ce genre
	removed: number, -- objets que les règles retireraient (hors terrain manquant)
	groundMissing: number, -- objets sans terrain sous eux
}

function ConstructionRules.ShouldQuarantine(input: QuarantineInput): (boolean, string?)
	if input.mapError then
		return true, "mapError"
	end
	if input.total > 0 and input.zoneCount == 0 then
		return true, "noZones"
	end
	if input.groundMissing > 0 then
		return true, "noGround"
	end
	if input.removed >= 2 and input.removed * 2 > input.total then
		return true, "massRemoval"
	end
	return false, nil
end

-- Revalidation des bâtiments relus au chargement (D2 : terrain fixe, mais la carte ou les règles peuvent
-- changer entre deux versions). Dans l'ordre de la liste : genre inconnu -> Invalid ; plafond -> Cap ; hors
-- zone -> OutOfZone ; chevauchement d'un objet déjà gardé -> Overlap. Le déblocage (station ouverte) n'est pas
-- revérifié : un objet posé le reste. Renvoie (gardés, retirés avec leur raison) ; ne modifie pas `records`.
function ConstructionRules.Revalidate(records: { BuildingRecord }, zones: { Zone }): ({ BuildingRecord }, { Removal })
	local kept: { BuildingRecord } = {}
	local removed: { Removal } = {}
	for _, record in records do
		local reason: ActionError? = nil
		if Buildings.Specs[record.kind] == nil then
			reason = "Invalid"
		elseif ConstructionRules.AtCap(kept :: { any }, record.kind) then
			reason = "Cap"
		elseif not ConstructionRules.InZone(zones, record.kind, Vector2.new(record.x, record.z), record.rot) then
			reason = "OutOfZone"
		elseif
			ConstructionRules.FindOverlap(kept :: { any }, record.kind, Vector2.new(record.x, record.z), record.rot)
			~= nil
		then
			reason = "Overlap"
		end
		if reason == nil then
			table.insert(kept, record)
		else
			table.insert(removed, { record = record, reason = reason })
		end
	end
	return kept, removed
end

return table.freeze(ConstructionRules)
