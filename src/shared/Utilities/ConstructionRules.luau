--!strict
-- ConstructionRules : règles PURES de la construction de base (intention valide, déblocage, plafonds, zone, zone d'apparition, chevauchement, avatars, portée, appui au sol, fonds, remboursement, revalidation et quarantaine au chargement, point d'apparition libre). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Le serveur (ConstructionService) DÉCIDE avec ces règles ; le client (BuildController)
-- les applique seulement pour colorer l'aperçu (indicatif). Testé par tests/unit/Construction.spec.
-- Montants en CENTIMES. Coordonnées dans le plan local de la vallée (studs). docs/TechnicalArchitecture.md §3.
-- Phase 3, tranche B : orientation au degré (fineRot, CustomizeRules.Turn : les fonctions qui prennent `rot`
-- acceptent un cran fractionnaire) et déblocage par étoiles (Config/Buildings.unlockStars : garage de la dameuse).

local Buildings = require(script.Parent.Parent.Config.Buildings)
local BuildGeometry = require(script.Parent.BuildGeometry)
local CustomizeRules = require(script.Parent.CustomizeRules)
local EconomyRules = require(script.Parent.EconomyRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
local Station = require(script.Parent.Parent.Types.Station)
local World = require(script.Parent.Parent.Config.World)

type Zone = BuildGeometry.Zone
type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

export type HeightFn = (Vector2) -> number?

-- Forme minimale d'un objet déjà posé (enregistrement serveur ou attributs d'un Model côté client).
-- fineRot (phase 3, tranche B) : degrés ajoutés au cran (absent = 0).
-- colors : couleurs de palette (tranche B ; lues par l'aperçu de beauté, ignorées par les règles de pose).
export type Placed = {
	id: number,
	kind: string,
	x: number,
	z: number,
	rot: number,
	fineRot: number?,
	colors: { number }?,
}

export type PlacementContext = {
	zones: { Zone }, -- zones "Building" de la vallée du joueur
	buildings: { Placed }, -- objets déjà posés dans SA station
	stationOpen: boolean,
	-- Bouton au sol du Réveil (PadRules a vérifié l'ordre) : la station fermée ne verrouille pas le genre (nouveau
	-- début : le café se répare AVANT le téléski, Play du 2026-12-11).
	fromPad: boolean?,
	stars: number?, -- phase 3 : étoiles de réputation du joueur (genre à unlockStars : refus Locked en dessous ; nil = 0)
	balance: number?, -- solde en centimes ; nil = fonds non vérifiés
	-- E3-06 : portée. checkReach = true -> refus TooFar si `reachFrom` (position locale du personnage) est nil ou
	-- à plus de Limits.MaxBuildReach du centre. checkReach absent ou false : portée non vérifiée (tests).
	checkReach: boolean?,
	reachFrom: Vector2?,
	-- Critère 19c (risques QA R1 à R3). Champs absents : contrôle non fait (tests anciens).
	spawnPoint: Vector2?, -- R1 : Spawn de la vallée (plan local) -> refus SpawnArea dans World.SpawnClearRadius
	avatars: { Vector2 }?, -- R2 : avatars présents (plan local) -> refus OnAvatar à moins de World.AvatarClearance
	heightAt: HeightFn?, -- R3 : sol sous le centre et les 4 coins -> OutOfZone (sans terrain), TooSteep
}

-- Appui d'un bâtiment sur le sol (R3). baseY : hauteur monde du pivot (base du modèle) ; foundationDepth :
-- profondeur de la fondation visuelle sous baseY (0 = aucune) ; drop : écart plus haut - plus bas du sol.
export type Footing = { baseY: number, foundationDepth: number, drop: number }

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

-- Intention bien formée : genre du catalogue, x et z finis dans ±CoordinateLimit, rot entier 0..23 (le cran
-- fractionnaire est réservé aux règles internes : un client envoie fineRot à part, CheckPlacement).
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
				BuildGeometry.YawOf(CustomizeRules.TurnOf(placed))
			)
			if overlaps then
				return placed.id
			end
		end
	end
	return nil
end

-- ===== Critère 19c : apparition, avatars, appui au sol (risques QA R1 à R3) =====

-- R1 : l'emprise touche-t-elle le disque d'apparition (centre `spawn`, rayon World.SpawnClearRadius) ?
function ConstructionRules.TouchesSpawn(kind: string, p: Vector2, rot: number, spawn: Vector2, radius: number?): boolean
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return false
	end
	local distance = BuildGeometry.DistanceToRect(spawn, p, spec.footprint, BuildGeometry.YawOf(rot))
	return distance < (radius or World.SpawnClearRadius)
end

-- R2 : l'emprise recouvre-t-elle un avatar (à moins de World.AvatarClearance de son bord) ?
function ConstructionRules.CoversAvatar(
	kind: string,
	p: Vector2,
	rot: number,
	avatars: { Vector2 },
	clearance: number?
): boolean
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return false
	end
	local margin = clearance or World.AvatarClearance
	local yaw = BuildGeometry.YawOf(rot)
	for _, avatar in avatars do
		if BuildGeometry.DistanceToRect(avatar, p, spec.footprint, yaw) < margin then
			return true
		end
	end
	return false
end

-- R2 : distance (studs, entière) devant l'avatar où démarre la visée de construction : demi-diagonale de la plus
-- grande emprise (vraie à tout cran de rotation) + World.AvatarClearance + 2 de marge. Un bâtiment posé là sans
-- bouger la visée ne recouvre jamais l'avatar (testé).
function ConstructionRules.AimStartDistance(): number
	local largest = 0
	for _, spec in Buildings.Specs do
		largest = math.max(largest, spec.footprint.Magnitude / 2)
	end
	return math.ceil(largest + World.AvatarClearance + 2)
end

-- R3 : points d'appui d'un bâtiment (centre puis 4 coins de l'emprise orientée) ; {} si genre inconnu.
function ConstructionRules.FootingSamples(kind: string, p: Vector2, rot: number): { Vector2 }
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return {}
	end
	return BuildGeometry.FootprintSamples(p, spec.footprint, BuildGeometry.YawOf(rot))
end

-- DEC-068 : points de mesure sous le tronc d'un arbre (centre + 4 points à World.TrunkRadius studs).
function ConstructionRules.TrunkSamples(p: Vector2): { Vector2 }
	local r = World.TrunkRadius
	return { p, p + Vector2.new(r, r), p + Vector2.new(-r, r), p + Vector2.new(r, -r), p + Vector2.new(-r, -r) }
end

-- Terrain le plus bas sous le tronc (nil : aucun point mesuré ; les points sans terrain sont ignorés).
function ConstructionRules.TrunkLow(p: Vector2, heightAt: HeightFn): number?
	local low: number? = nil
	for _, sample in ConstructionRules.TrunkSamples(p) do
		local y = heightAt(sample)
		if y ~= nil and (low == nil or y < low) then
			low = y
		end
	end
	return low
end

-- R3 : appui d'un bâtiment à partir du sol au centre et des extrêmes (plus bas, plus haut) des 5 points.
-- - Service (location, café, socle de pierre) : base au sol du CENTRE (moins World.FootingSink) ; si un coin
--   aval descend plus bas, fondation visuelle jusqu'au point le plus bas (+ 0,3 stud enterré) : jamais de jour.
--   Côté amont, la base s'enfonce d'au plus (plus haut - centre), borné par World.MaxFootingDrop à la pose.
-- - Décoration (sapin, banc, lampadaire : petits pieds) : base au point le PLUS BAS, sans fondation : rien ne
--   flotte, le pied amont s'enfonce un peu dans la neige.
-- - Arbre (Buildings.TreeKinds, DEC-068) : base au terrain le plus bas SOUS LE TRONC (`low` y est déjà compris, voir
--   MeasureFooting), enfoncée de World.TreeSink ; jamais de socle de pierre.
function ConstructionRules.FootingFrom(kind: string, center: number, low: number, high: number): Footing
	local spec = Buildings.Specs[kind]
	local drop = math.max(0, high - low)
	if Buildings.TreeKinds[kind] then
		return { baseY = low - World.TreeSink, foundationDepth = 0, drop = drop }
	end
	if spec ~= nil and spec.category == "Service" then
		local baseY = center - World.FootingSink
		local gap = baseY - low
		return { baseY = baseY, foundationDepth = if gap > 0.05 then gap + 0.3 else 0, drop = drop }
	end
	return { baseY = low - World.FootingSink, foundationDepth = 0, drop = drop }
end

-- R3 : mesure l'appui avec la hauteur injectée. nil si le genre est inconnu ou si un des 5 points n'a pas de
-- terrain (l'appelant refuse alors OutOfZone).
function ConstructionRules.MeasureFooting(kind: string, p: Vector2, rot: number, heightAt: HeightFn): Footing?
	local samples = ConstructionRules.FootingSamples(kind, p, rot)
	if #samples == 0 then
		return nil
	end
	local low, high, missing = BuildGeometry.HeightRange(samples, heightAt)
	local center = heightAt(samples[1])
	if missing > 0 or low == nil or high == nil or center == nil then
		return nil
	end
	-- DEC-068 : arbre = terrain le plus bas sous le tronc aussi (une bosse ou un creux sous le tronc compte). `drop`
	-- (refus TooSteep) reste mesuré sur l'emprise.
	local trunkLow = if Buildings.TreeKinds[kind] then ConstructionRules.TrunkLow(p, heightAt) else nil
	local base = if trunkLow ~= nil then math.min(low, trunkLow) else low
	local footing = ConstructionRules.FootingFrom(kind, center, base, high)
	footing.drop = math.max(0, high - low)
	return footing
end

-- R1 (stations sauvegardées avant la zone interdite) : point d'apparition libre le plus proche du Spawn. Le
-- Spawn lui-même s'il est à au moins `clearance` (World.AvatarClearance) de toute emprise ; sinon, anneaux de
-- World.SpawnSearchStep studs jusqu'à World.SpawnSearchRadius, en commençant vers -Z (le bas du front de neige,
-- loin du versant). `isAllowed` (facultatif) écarte un candidat (ex. sans terrain). nil si rien n'est libre :
-- l'appelant garde le Spawn. Ne déplace ni ne supprime aucun bâtiment.
function ConstructionRules.FindSpawnPoint(
	spawn: Vector2,
	buildings: { Placed },
	isAllowed: ((Vector2) -> boolean)?,
	clearance: number?
): Vector2?
	local margin = clearance or World.AvatarClearance
	local function isFree(point: Vector2): boolean
		for _, placed in buildings do
			local spec = Buildings.Specs[placed.kind]
			if spec ~= nil then
				local distance = BuildGeometry.DistanceToRect(
					point,
					Vector2.new(placed.x, placed.z),
					spec.footprint,
					BuildGeometry.YawOf(CustomizeRules.TurnOf(placed))
				)
				if distance < margin then
					return false
				end
			end
		end
		return true
	end
	if isFree(spawn) then
		return spawn
	end
	local step = math.max(World.SpawnSearchStep, 1)
	local radius = step
	while radius <= World.SpawnSearchRadius do
		local count = math.max(8, math.ceil(2 * math.pi * radius / step))
		for k = 0, count - 1 do
			local angle = -math.pi / 2 + 2 * math.pi * k / count
			local candidate = BuildGeometry.SnapPoint(spawn + Vector2.new(math.cos(angle), math.sin(angle)) * radius)
			if isFree(candidate) and (isAllowed == nil or isAllowed(candidate)) then
				return candidate
			end
		end
		radius += step
	end
	return nil
end

-- Phase 3, tranche B : genre verrouillé par les étoiles (garage de la dameuse : Economy.Groomer.UnlockStars) ?
function ConstructionRules.IsStarLocked(kind: string, stars: number?): boolean
	local spec = Buildings.Specs[kind]
	local needed = if spec then spec.unlockStars else nil
	return needed ~= nil and (stars or 0) < needed
end

-- Contrôle complet d'une pose, dans l'ordre : Invalid (fineRot compris), Locked (station fermée sauf bouton au sol,
-- puis étoiles),
-- Cap, OutOfZone, SpawnArea (si spawnPoint), Overlap, OnAvatar (si avatars), TooFar (si demandé), OutOfZone /
-- TooSteep (si heightAt), Funds. Toutes les emprises sont tournées au degré près (rot x 15 + fineRot).
-- (La propriété de la vallée et le débit sont vérifiés par le serveur en plus.)
-- Renvoie (accepté, refus, prix en centimes si le genre est connu).
function ConstructionRules.CheckPlacement(
	context: PlacementContext,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown?
): (boolean, ActionError?, number?)
	if not ConstructionRules.IsValidIntent(kind, x, z, rot) or not CustomizeRules.IsFineRot(fineRot) then
		return false, "Invalid", nil
	end
	local spec = Buildings.Specs[kind :: string]
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle (« BUILD:<genre> ») drapeau allumé ; éteint : prix de la fiche.
	local cost = MultPrices.PriceOr(MultPrices.BuildKey(spec.kind), spec.cost)
	local p = Vector2.new(x :: number, z :: number)
	local r = CustomizeRules.Turn(rot :: number, fineRot :: number?)
	if spec.requiresOpen and not context.stationOpen and context.fromPad ~= true then
		return false, "Locked", cost
	end
	if ConstructionRules.IsStarLocked(spec.kind, context.stars) then
		return false, "Locked", cost
	end
	if ConstructionRules.AtCap(context.buildings, spec.kind) then
		return false, "Cap", cost
	end
	if not ConstructionRules.InZone(context.zones, spec.kind, p, r) then
		return false, "OutOfZone", cost
	end
	local spawn = context.spawnPoint
	if spawn ~= nil and ConstructionRules.TouchesSpawn(spec.kind, p, r, spawn) then
		return false, "SpawnArea", cost
	end
	if ConstructionRules.FindOverlap(context.buildings, spec.kind, p, r, nil) ~= nil then
		return false, "Overlap", cost
	end
	local avatars = context.avatars
	if avatars ~= nil and ConstructionRules.CoversAvatar(spec.kind, p, r, avatars) then
		return false, "OnAvatar", cost
	end
	if context.checkReach and not ConstructionRules.WithinReach(context.reachFrom, { p }) then
		return false, "TooFar", cost
	end
	local heightAt = context.heightAt
	if heightAt ~= nil then
		local footing = ConstructionRules.MeasureFooting(spec.kind, p, r, heightAt)
		if footing == nil then
			return false, "OutOfZone", cost
		end
		if footing.drop > World.MaxFootingDrop then
			return false, "TooSteep", cost
		end
	end
	if context.balance ~= nil and cost > context.balance then
		return false, "Funds", cost
	end
	return true, nil, cost
end

-- Remboursement d'une démolition (GDD §5) : DemolishRefundPercent (100 %) du prix payé, améliorations
-- comprises ; objet offert : GiftedRefundPercent (0 %). Entier, arrondi au centime inférieur. Correctif QA
-- E3-04 : le prix payé est d'abord borné (EconomyRules.ClampPaid : max(plafond historique du genre, prix actuel),
-- règle E4-03).
-- `kind` : BuildingKind, "Slope" ou "TBar".
-- QA R1 (DEC-172) : `replacement` = prix de reconstruction au prix du moment (drapeau allumé), nil sinon.
function ConstructionRules.RefundFor(
	record: { kind: string, level: number, paid: number, gifted: boolean },
	replacement: number?
): number
	return EconomyRules.RefundFor(record.kind, record.level, record.paid, record.gifted, replacement)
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
-- revérifié : un objet posé le reste. Zone d'apparition, avatars et pente (critère 19c) ne sont PAS revérifiés :
-- un bâtiment sauvegardé sur le Spawn est gardé, l'avatar apparaît ailleurs (FindSpawnPoint).
-- Renvoie (gardés, retirés avec leur raison) ; ne modifie pas `records`.
function ConstructionRules.Revalidate(records: { BuildingRecord }, zones: { Zone }): ({ BuildingRecord }, { Removal })
	local kept: { BuildingRecord } = {}
	local removed: { Removal } = {}
	for _, record in records do
		local reason: ActionError? = nil
		if Buildings.Specs[record.kind] == nil then
			reason = "Invalid"
		elseif ConstructionRules.AtCap(kept :: { any }, record.kind) then
			reason = "Cap"
		elseif
			not ConstructionRules.InZone(
				zones,
				record.kind,
				Vector2.new(record.x, record.z),
				CustomizeRules.TurnOf(record)
			)
		then
			reason = "OutOfZone"
		elseif
			ConstructionRules.FindOverlap(
				kept :: { any },
				record.kind,
				Vector2.new(record.x, record.z),
				CustomizeRules.TurnOf(record)
			) ~= nil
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
