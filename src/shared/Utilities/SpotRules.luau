--!strict
-- SpotRules : règles PURES de la construction encadrée (DEC-048, DEC-051, B6) : emplacements libres d'une famille, contrôle d'une construction et d'un déplacement sur emplacement, décor interdit sur les emplacements et les allées, rattachement des bâtiments sauvegardés (migration v9 -> v10 et chaque chargement), groupes de la cinématique du carnet. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Vector2 seulement) : le serveur (ConstructionService, SpotService) DÉCIDE avec ces règles ;
-- le client (UI/SpotPads, cinématique du carnet) les applique seulement pour l'affichage. Testé par tests/unit/Spots.spec.
-- Spec : docs/design/CONSTRUCTION_ENCADREE.md §3 (gabarit), §4.3 (plaques), §5.2 (validation), §5.3 (migration).
-- Données : Config/ValleyTemplate (Emplacements en MÈTRES, tailles en studs) ; résultats en STUDS du plan local
-- (comme les bâtiments enregistrés), arrondis au demi-stud (StationCodec).

local BuildGeometry = require(script.Parent.BuildGeometry)
local Buildings = require(script.Parent.Parent.Config.Buildings)
local CustomizeRules = require(script.Parent.CustomizeRules)
local Heritage = require(script.Parent.Parent.Config.Heritage)
local HeritageRules = require(script.Parent.HeritageRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
local NewStartLayout = require(script.Parent.NewStartLayout)
local Spots = require(script.Parent.Parent.Types.Spots)
local Station = require(script.Parent.Parent.Types.Station)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local World = require(script.Parent.Parent.Config.World)

type SpotSpec = Spots.SpotSpec
type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

-- Forme minimale d'un bâtiment posé (enregistrement serveur ou attributs côté client).
export type Placed = {
	id: number,
	kind: string,
	x: number,
	z: number,
	rot: number,
	fineRot: number?,
	spot: string?,
}

-- Contexte d'une construction ou d'un déplacement (valeurs du SERVEUR ; le client les relit des attributs).
export type BuildContext = {
	buildings: { Placed },
	phase: string, -- "Awakening" | "FreeBuild" (PadRules.EffectivePhase)
	stationOpen: boolean,
	stars: number,
	balance: number?, -- centimes ; nil = fonds non vérifiés
	fromPad: boolean?, -- bouton au sol du Réveil : phase et étoiles non vérifiées (ordre du Réveil)
	price: number?, -- prix imposé (bouton au sol) au lieu du prix de la fiche
}

export type ReconcileResult = {
	changes: { Spots.ReconcileChange },
	refunds: { BuildingRecord }, -- retirés de la liste (NoSpot, décor sur un emplacement ou une allée)
}

assert(
	World.StudsPerMeter == ValleyTemplate.SpotStudsPerMeter,
	"[SpotRules] ValleyTemplate.SpotStudsPerMeter doit valoir World.StudsPerMeter"
)

local S = World.StudsPerMeter
local SPOT_DECOR_MARGIN = 1 * S -- décor : emplacement (libre ou pris) + 1 m (spec §4.5)

local SpotRules = {}

-- ===== Catalogue =====

-- Identifiant bien formé (Famille_X, <= 16 caractères) ; ne dit pas s'il existe.
function SpotRules.IsSpotId(value: unknown): boolean
	return typeof(value) == "string" and #value <= Spots.IdMaxLength and string.match(value, Spots.IdPattern) ~= nil
end

function SpotRules.GetSpot(id: unknown): SpotSpec?
	if not SpotRules.IsSpotId(id) then
		return nil
	end
	return NewStartLayout.Emplacement(id) -- lot 4 : Rental_N et Shop_N quand le nouveau début est allumé
end

-- Placement d'un genre ("Spot" | "Decor" | "Fixed"), nil si genre inconnu.
function SpotRules.PlacementOf(kind: unknown): Spots.Placement?
	local spec = if typeof(kind) == "string" then Buildings.Specs[kind] else nil
	return if spec then spec.placement else nil
end

-- Famille qui accepte ce genre (nil : genre qui ne se pose pas sur un emplacement).
local KIND_FAMILY: { [string]: string } = {}
for family, spec in ValleyTemplate.EmplacementFamilies do
	for _, kind in spec.accepts do
		KIND_FAMILY[kind] = family
	end
end
table.freeze(KIND_FAMILY)

function SpotRules.FamilyOfKind(kind: unknown): string?
	return if typeof(kind) == "string" then KIND_FAMILY[kind] else nil
end

function SpotRules.Accepts(spot: SpotSpec, kind: string): boolean
	return KIND_FAMILY[kind] == spot.family
end

-- Familles dans l'ordre d'affichage (EmplacementFamilies.order).
function SpotRules.FamilyOrder(): { string }
	local list: { string } = {}
	for family in ValleyTemplate.EmplacementFamilies do
		table.insert(list, family)
	end
	table.sort(list, function(a: string, b: string): boolean
		return ValleyTemplate.EmplacementFamilies[a].order < ValleyTemplate.EmplacementFamilies[b].order
	end)
	return list
end

-- Emplacements d'une famille (ordre du gabarit).
function SpotRules.SpotsOfFamily(family: string): { SpotSpec }
	local list: { SpotSpec } = {}
	for _, spot in NewStartLayout.EmplacementList() do
		if spot.family == family then
			table.insert(list, spot)
		end
	end
	return list
end

-- ===== Géométrie (studs du plan local) =====

local function snap(p: Vector2): Vector2
	return BuildGeometry.SnapPoint(p)
end

function SpotRules.Center(spot: SpotSpec): Vector2
	return snap(Vector2.new(spot.x, spot.z) * S)
end

function SpotRules.Plaque(spot: SpotSpec): Vector2
	return snap(spot.plaque * S)
end

function SpotRules.Exit(spot: SpotSpec): Vector2
	return snap(spot.exit * S)
end

function SpotRules.Yaw(spot: SpotSpec): number
	return BuildGeometry.YawOf(spot.rot)
end

-- Distance (studs) au point du guichet (tri des emplacements libres : n° 1 = le plus proche, REFONTE_UI §9.3).
function SpotRules.CounterDistance(spot: SpotSpec): number
	local counter = NewStartLayout.Spots().Counter -- nouveau début (lot 1) : guichet sur l'axe
	return (Vector2.new(spot.x, spot.z) - Vector2.new(counter.x, counter.z)).Magnitude * S
end

-- Le point `p` (studs) est-il dans l'emplacement agrandi de `margin` studs ?
function SpotRules.InSpot(spot: SpotSpec, p: Vector2, margin: number?): boolean
	return BuildGeometry.DistanceToRect(p, SpotRules.Center(spot), spot.size, SpotRules.Yaw(spot)) <= (margin or 0)
end

-- ===== État de la station =====

-- Objet vivant posé sur `spotId` (ignoreId exclu), nil si l'emplacement est libre.
function SpotRules.Occupant(buildings: { Placed }, spotId: string, ignoreId: number?): Placed?
	for _, placed in buildings do
		if placed.spot == spotId and placed.id ~= ignoreId then
			return placed
		end
	end
	return nil
end

function SpotRules.CountFamily(buildings: { Placed }, family: string): number
	local count = 0
	for _, placed in buildings do
		if KIND_FAMILY[placed.kind] == family then
			count += 1
		end
	end
	return count
end

-- Emplacements LIBRES d'une famille, triés par distance au guichet (puis identifiant). `ignoreId` : objet déplacé
-- (son emplacement actuel n'est pas compté comme libre : il est marqué « Ici » par l'interface).
function SpotRules.FreeSpots(buildings: { Placed }, family: string): { SpotSpec }
	local list: { SpotSpec } = {}
	for _, spot in SpotRules.SpotsOfFamily(family) do
		-- Nouveau début (lot 1) : Rental_A et Shop_3 fermés à la pose (allée N3, axe) ; gardés (identifiants sauvegardés).
		if SpotRules.Occupant(buildings, spot.id) == nil and not NewStartLayout.IsSpotDisabled(spot.id) then
			table.insert(list, spot)
		end
	end
	table.sort(list, function(a: SpotSpec, b: SpotSpec): boolean
		local da, db = SpotRules.CounterDistance(a), SpotRules.CounterDistance(b)
		if da ~= db then
			return da < db
		end
		return a.id < b.id
	end)
	return list
end

-- Emplacement d'un modèle de station (StationModelSpec.buildings : famille du modèle -> emplacement) pour la famille
-- `family`. Test PS5 du 2026-12-12 : les plans 1, 7 et 10 mettent le point photo sur Shop_3 (fermé par le nouveau
-- début : à 5,8 m de l'apparition, sur l'allée d'arrivée), certains plans la location sur Rental_A (fermé). Un
-- emplacement fermé est remplacé par l'emplacement OUVERT de même famille le plus proche, non utilisé par le plan et
-- non réservé à un autre genre (`kind` : genre posé ; Shop_N reste à la buvette). nil : famille absente du plan.
function SpotRules.PlanSpot(plan: { [string]: string }, family: string, kind: string?): string?
	local spotId = plan[family]
	if spotId == nil or not NewStartLayout.IsSpotDisabled(spotId) then
		return spotId
	end
	local closed = SpotRules.GetSpot(spotId)
	if closed == nil then
		return spotId
	end
	local used: { [string]: boolean } = {}
	for _, id in plan do
		used[id] = true
	end
	local best = SpotRules.NearestOpen(used, closed.family, kind, SpotRules.Center(closed))
	return if best then best.id else spotId
end

-- Emplacement HORS SERVICE pour ce genre : fermé par le nouveau début (Shop_3, Rental_A) ou réservé à un autre genre
-- (Shop_N : buvette de la place). Toujours faux drapeau éteint.
function SpotRules.IsOffFor(spotId: string, kind: string?): boolean
	local reserved = NewStartLayout.SpotReservedKind(spotId)
	return NewStartLayout.IsSpotDisabled(spotId) or (reserved ~= nil and reserved ~= kind)
end

-- Emplacement OUVERT de la famille, non pris (`taken`), en service pour `kind`, le plus proche de `here` (studs).
-- L'emplacement réservé à ce genre passe avant tous les autres (la buvette va sur Shop_N). nil : aucun.
function SpotRules.NearestOpen(taken: { [string]: boolean }, family: string, kind: string?, here: Vector2): SpotSpec?
	local best: SpotSpec? = nil
	local bestDistance = math.huge
	for _, spot in SpotRules.SpotsOfFamily(family) do
		if not taken[spot.id] and not SpotRules.IsOffFor(spot.id, kind) then
			if kind ~= nil and NewStartLayout.SpotReservedKind(spot.id) == kind then
				return spot
			end
			local distance = (SpotRules.Center(spot) - here).Magnitude
			if distance < bestDistance then
				best, bestDistance = spot, distance
			end
		end
	end
	return best
end

-- Repli du rattachement (relecture QA du 2026-12-12) : aucun emplacement ouvert libre. Emplacement fermé libre le plus
-- proche, sinon emplacement réservé à un autre genre libre le plus proche : un bâtiment payé n'est remboursé que
-- s'il n'y a VRAIMENT plus aucune place de sa famille. Le bâtiment y sera sorti dès qu'un emplacement ouvert se libère.
local function nearestFallback(taken: { [string]: boolean }, family: string, kind: string, here: Vector2): SpotSpec?
	for _, closedFirst in { true, false } do
		local best: SpotSpec? = nil
		local bestDistance = math.huge
		for _, spot in SpotRules.SpotsOfFamily(family) do
			if
				not taken[spot.id]
				and SpotRules.IsOffFor(spot.id, kind)
				and NewStartLayout.IsSpotDisabled(spot.id) == closedFirst
			then
				local distance = (SpotRules.Center(spot) - here).Magnitude
				if distance < bestDistance then
					best, bestDistance = spot, distance
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

-- Famille débloquée pour le MENU (et les plaques d'emplacement) dans cette phase : Réveil = rien ; après le carnet,
-- les familles du Réveil et du carnet ; l'alpha jamais ici (lots à venir).
function SpotRules.IsFamilyOpen(family: string, phase: string): boolean
	local spec = ValleyTemplate.EmplacementFamilies[family]
	if spec == nil or phase ~= "FreeBuild" then
		return false
	end
	return spec.stage == "Awakening" or spec.stage == "Notebook"
end

-- Plafond d'un genre (fiche, Limits.MaxBuildings, famille) atteint ?
function SpotRules.AtCap(buildings: { Placed }, kind: string): boolean
	local spec = Buildings.Specs[kind]
	local family = KIND_FAMILY[kind]
	if spec == nil or family == nil then
		return true
	end
	local sameKind = 0
	for _, placed in buildings do
		if placed.kind == kind then
			sameKind += 1
		end
	end
	return #buildings >= Limits.MaxBuildings
		or sameKind >= spec.maxCount
		or SpotRules.CountFamily(buildings, family) >= ValleyTemplate.EmplacementFamilies[family].maxCount
end

-- Prix d'une construction (centimes) : prix imposé (bouton) ou fiche.
-- DEC-172 / DEC-173 (lot 3) : drapeau allumé, prix de l'échelle (« BUILD:<genre> ») au lieu du prix de la fiche ; un
-- bouton au sol garde son prix (palier 0, Réveil : prix inchangés). Éteint : prix d'avant.
function SpotRules.BuildPrice(kind: string): number
	return MultPrices.PriceOr(MultPrices.BuildKey(kind), Buildings.Specs[kind].cost)
end

local function priceOf(context: BuildContext, kind: string): number
	if context.price ~= nil then
		return context.price
	end
	return SpotRules.BuildPrice(kind)
end

-- Déblocage d'un genre (sans l'emplacement) : Phase, Locked. Le Réveil ne passe que par les boutons (fromPad).
local function unlockRefusal(context: BuildContext, kind: string): ActionError?
	local spec = Buildings.Specs[kind]
	local family = KIND_FAMILY[kind]
	if context.fromPad ~= true then
		if context.phase ~= "FreeBuild" then
			return "Phase"
		end
		if family == nil or not SpotRules.IsFamilyOpen(family, context.phase) then
			return "Locked"
		end
		if spec.unlockStars ~= nil and context.stars < spec.unlockStars then
			return "Locked"
		end
		-- Bouton au sol : l'ordre du Réveil (PadRules) suffit, station fermée comprise (nouveau début : café et
		-- location avant ou juste après l'accord du téléski, Play du 2026-12-11).
		if spec.requiresOpen and not context.stationOpen then
			return "Locked"
		end
	end
	return nil
end

-- Contrôle complet d'une construction sur emplacement (spec §5.2, étapes 3 à 6, puis fonds), dans l'ordre :
-- Invalid (genre ou identifiant mal formés), Phase, SpotInvalid (genre qui ne se pose pas sur un emplacement,
-- emplacement inconnu ou d'une autre famille), Locked, Cap, SpotTaken, Funds. Renvoie (accepté, refus, prix).
-- Profil, vallée et quarantaine sont vérifiés par le service AVANT.
function SpotRules.CheckBuild(context: BuildContext, kind: unknown, spotId: unknown): (boolean, ActionError?, number?)
	if typeof(kind) ~= "string" or Station.BuildingKinds[kind] ~= true or not SpotRules.IsSpotId(spotId) then
		return false, "Invalid", nil
	end
	local spec = Buildings.Specs[kind]
	local price = priceOf(context, kind)
	if context.fromPad ~= true and context.phase ~= "FreeBuild" then
		return false, "Phase", price
	end
	local spot = SpotRules.GetSpot(spotId)
	if spec == nil or spec.placement ~= "Spot" or spot == nil or not SpotRules.Accepts(spot, kind) then
		return false, "SpotInvalid", price
	end
	-- Test PS5 du 2026-12-12 : un emplacement fermé par le nouveau début (Shop_3 sur l'allée d'arrivée, Rental_A sur
	-- l'allée N3) n'accepte plus aucune pose (FreeSpots ne le proposait déjà plus) ; Shop_N n'accepte que la buvette
	-- (relecture QA du 2026-12-12).
	if SpotRules.IsOffFor(spot.id, kind) then
		return false, "SpotInvalid", price
	end
	local locked = unlockRefusal(context, kind)
	if locked then
		return false, locked, price
	end
	if SpotRules.AtCap(context.buildings, kind) then
		return false, "Cap", price
	end
	if SpotRules.Occupant(context.buildings, spot.id) ~= nil then
		return false, "SpotTaken", price
	end
	if context.balance ~= nil and price > context.balance then
		return false, "Funds", price
	end
	return true, nil, price
end

-- Contrôle d'un déplacement (spec §5.2, gratuit) : Invalid (identifiants), Phase, Invalid (objet absent de SA
-- station), SpotInvalid (genre hors emplacement, cible inconnue, d'une autre famille ou emplacement actuel), SpotTaken.
function SpotRules.CheckMove(context: BuildContext, id: unknown, spotId: unknown): (boolean, ActionError?, Placed?)
	if
		typeof(id) ~= "number"
		or id ~= id
		or math.floor(id) ~= id
		or id < 1
		or id > Limits.MaxId
		or not SpotRules.IsSpotId(spotId)
	then
		return false, "Invalid", nil
	end
	if context.phase ~= "FreeBuild" then
		return false, "Phase", nil
	end
	local record: Placed? = nil
	for _, placed in context.buildings do
		if placed.id == id then
			record = placed
			break
		end
	end
	if record == nil then
		return false, "Invalid", nil
	end
	local spot = SpotRules.GetSpot(spotId)
	if SpotRules.PlacementOf(record.kind) ~= "Spot" or spot == nil or not SpotRules.Accepts(spot, record.kind) then
		return false, "SpotInvalid", record
	end
	if record.spot == spot.id or SpotRules.IsOffFor(spot.id, record.kind) then
		return false, "SpotInvalid", record
	end
	if SpotRules.Occupant(context.buildings, spot.id, record.id) ~= nil then
		return false, "SpotTaken", record
	end
	return true, nil, record
end

-- Genres constructibles MAINTENANT dans une famille (déblocage, plafond ; fonds non comptés : l'état « trop cher »
-- est affiché), dans l'ordre de Config/Buildings.SpotOrder puis des autres genres acceptés.
function SpotRules.BuildableKinds(context: BuildContext, family: string): { string }
	local list: { string } = {}
	local spec = ValleyTemplate.EmplacementFamilies[family]
	if spec == nil then
		return list
	end
	local ordered: { string } = {}
	for _, kind in Buildings.SpotOrder do
		if KIND_FAMILY[kind] == family then
			table.insert(ordered, kind)
		end
	end
	for _, kind in spec.accepts do
		if table.find(ordered, kind) == nil then
			table.insert(ordered, kind)
		end
	end
	for _, kind in ordered do
		if
			Buildings.Specs[kind] ~= nil
			and unlockRefusal(context, kind) == nil
			and not SpotRules.AtCap(context.buildings, kind)
		then
			table.insert(list, kind)
		end
	end
	return list
end

-- Plaques d'emplacement (spec §4.3) : emplacements libres où un objet de la famille peut être construit maintenant.
-- Renvoie { spot, kinds (constructibles), price (le moins cher) }, dans l'ordre du gabarit.
export type PlaqueOffer = { spot: SpotSpec, kinds: { string }, price: number }
function SpotRules.PlaqueOffers(context: BuildContext): { PlaqueOffer }
	local offers: { PlaqueOffer } = {}
	local kindsByFamily: { [string]: { string } } = {}
	for _, spot in NewStartLayout.EmplacementList() do
		local kinds = kindsByFamily[spot.family]
		if kinds == nil then
			kinds = SpotRules.BuildableKinds(context, spot.family)
			kindsByFamily[spot.family] = kinds
		end
		if #kinds > 0 and SpotRules.Occupant(context.buildings, spot.id) == nil then
			local cheapest = math.huge
			for _, kind in kinds do
				cheapest = math.min(cheapest, SpotRules.BuildPrice(kind))
			end
			table.insert(offers, { spot = spot, kinds = kinds, price = cheapest })
		end
	end
	return offers
end

-- ===== Validateurs des Remotes (nombre EXACT d'arguments, types seulement ; Net les appelle sous pcall) =====

function SpotRules.ValidBuildAtSpot(...: unknown): boolean
	if select("#", ...) ~= 2 then
		return false
	end
	local kind, spotId = ...
	return typeof(kind) == "string" and Station.BuildingKinds[kind] == true and SpotRules.IsSpotId(spotId)
end

function SpotRules.ValidBuildMove(...: unknown): boolean
	if select("#", ...) ~= 2 then
		return false
	end
	local id, spotId = ...
	return typeof(id) == "number"
		and id == id
		and math.floor(id) == id
		and id >= 1
		and id <= Limits.MaxId
		and SpotRules.IsSpotId(spotId)
end

-- ===== Décor libre (spec §4.5) =====

-- Distance (studs) du point `p` à l'allée la plus proche (axe du segment).
function SpotRules.AlleyDistance(p: Vector2): number
	local best = math.huge
	for _, alley in NewStartLayout.Alleys() do -- nouveau début (lot 1) : allées N1 à N4
		best = math.min(best, BuildGeometry.DistanceToSegment(p, alley.a * S, alley.b * S))
	end
	return best
end

-- Refus d'un décor à cet endroit : "OnSpot" (emprise à moins de 1 m d'un emplacement, libre ou pris), "OnAlley"
-- (centre sur une allée, comme le contrôle 5 du script de l'économie), nil sinon. `turn` : cran fractionnaire.
function SpotRules.DecorProblem(kind: string, x: number, z: number, turn: number): ActionError?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return nil
	end
	local p = Vector2.new(x, z)
	local yaw = BuildGeometry.YawOf(turn)
	for _, spot in NewStartLayout.EmplacementList() do
		if spot.place == "Front" then
			local grown = spot.size + Vector2.new(SPOT_DECOR_MARGIN * 2, SPOT_DECOR_MARGIN * 2)
			if
				BuildGeometry.RectsOverlap(p, spec.footprint, yaw, SpotRules.Center(spot), grown, SpotRules.Yaw(spot))
			then
				return "OnSpot"
			end
		end
	end
	if SpotRules.AlleyDistance(p) < ValleyTemplate.AlleyHalfWidth * S then
		return "OnAlley"
	end
	return nil
end

-- ===== Coin détente (DEC-068, point 4) =====

-- Le banc, le transat et la luge du Réveil ont été regroupés à l'est de la buvette (commit 4258b7d : Spots Bench1,
-- Deckchair1, Sled1 de Config/ValleyTemplate). Un profil sauvegardé garde leurs COORDONNÉES, donc l'ancien endroit.
-- `old` : anciennes places de ValleyTemplate (mètres, cran), `spot` : nom de la nouvelle place.
SpotRules.RelaxCorner = table.freeze({
	Bench = table.freeze({ old = table.freeze({ x = 40, z = -50, rot = 0 }), spot = "Bench1" }),
	SledWood = table.freeze({ old = table.freeze({ x = 35, z = -80, rot = 0 }), spot = "Sled1" }),
	Deckchair = table.freeze({ old = table.freeze({ x = 45, z = -58, rot = 0 }), spot = "Deckchair1" }),
}) :: { [string]: { old: ValleyTemplate.Spot, spot: string } }

local RELAX_TOLERANCE = 0.3 -- studs : la sauvegarde arrondit au demi-stud (StationCodec)

-- Déplace aux nouvelles places les bancs, transats et luges posés EXACTEMENT aux anciennes (x, z, cran 0, sans rotation
-- fine). Sans perte : l'objet garde son identifiant, son prix payé, ses couleurs ; il reste en place si la nouvelle place
-- est prise par un autre objet ou refusée pour un décor (emplacement, allée), et il est retenté au chargement suivant.
-- Idempotent : une fois déplacé, plus rien n'est aux anciennes coordonnées. MODIFIE les enregistrements ; renvoie les
-- changements (raison "RelaxCorner"). Ordre : identifiants croissants.
function SpotRules.MigrateRelaxCorner(buildings: { BuildingRecord }): { Spots.ReconcileChange }
	local changes: { Spots.ReconcileChange } = {}
	local ordered = table.clone(buildings)
	table.sort(ordered, function(a: BuildingRecord, b: BuildingRecord): boolean
		return a.id < b.id
	end)
	for _, record in ordered do
		local entry = SpotRules.RelaxCorner[record.kind]
		local target = if entry then ValleyTemplate.Spots[entry.spot] else nil
		if
			entry == nil
			or target == nil
			or record.rot ~= entry.old.rot
			or (record.fineRot or 0) ~= 0
			or math.abs(record.x - entry.old.x * S) > RELAX_TOLERANCE
			or math.abs(record.z - entry.old.z * S) > RELAX_TOLERANCE
		then
			continue
		end
		local spec = Buildings.Specs[record.kind]
		local to = BuildGeometry.SnapPoint(Vector2.new(target.x * S, target.z * S))
		local yaw = BuildGeometry.YawOf(target.rot)
		local free = spec ~= nil and SpotRules.DecorProblem(record.kind, to.X, to.Y, target.rot) == nil
		if free then
			for _, other in buildings do
				local otherSpec = Buildings.Specs[other.kind]
				if
					other ~= record
					and otherSpec ~= nil
					and BuildGeometry.RectsOverlap(
						to,
						spec.footprint,
						yaw,
						Vector2.new(other.x, other.z),
						otherSpec.footprint,
						BuildGeometry.YawOf(CustomizeRules.TurnOf(other))
					)
				then
					free = false
					break
				end
			end
		end
		if free then
			record.x, record.z, record.rot, record.fineRot = to.X, to.Y, target.rot, 0
			table.insert(changes, { id = record.id, kind = record.kind, reason = "RelaxCorner", spot = nil })
		end
	end
	return changes
end

-- ===== Rattachement des bâtiments sauvegardés (spec §5.3 ; migration v9 -> v10 et chaque chargement) =====

local function applySpot(record: Placed, spot: SpotSpec): boolean
	local center = SpotRules.Center(spot)
	local changed = record.x ~= center.X
		or record.z ~= center.Y
		or record.rot ~= spot.rot
		or (record.fineRot or 0) ~= 0
		or record.spot ~= spot.id
	record.x, record.z, record.rot, record.fineRot, record.spot = center.X, center.Y, spot.rot, 0, spot.id
	return changed
end

-- Place fixe du café (buvette d'Émile réparée) en studs : HeritageRules.RepairPlacement fait foi.
local function cafePlace(): (Vector2, number, number)
	local buvette = NewStartLayout.HeritageSpec("Buvette") or Heritage.Specs.Buvette -- nouveau début : (47 ; -60)
	local _, x, z, rot, fineRot = HeritageRules.RepairPlacement(buvette)
	return Vector2.new(x, z), rot, fineRot
end

-- Rattache les bâtiments de genre "Spot" à leur emplacement (l'emplacement fait foi : x, z, rot réécrits, fineRot
-- = 0), ramène le café à la place de la buvette, retire les décors posés sur un emplacement ou une allée. MODIFIE
-- `buildings` (liste et enregistrements) ; les objets retirés sont renvoyés dans `refunds` (l'appelant rembourse).
-- Ordre : identifiants croissants. Idempotent : un 2e appel ne change plus rien (testé).
function SpotRules.Reconcile(buildings: { BuildingRecord }): ReconcileResult
	-- 0. DEC-068 : coin détente (banc, transat, luge aux anciennes coordonnées -> nouvelles), AVANT le contrôle des décors.
	local changes: { Spots.ReconcileChange } = SpotRules.MigrateRelaxCorner(buildings)
	local refunds: { BuildingRecord } = {}
	local ordered = table.clone(buildings)
	table.sort(ordered, function(a: BuildingRecord, b: BuildingRecord): boolean
		return a.id < b.id
	end)
	-- 1. Emplacements valides déjà tenus (le premier par identifiant garde un doublon). Test PS5 du 2026-12-12 (point
	-- photo d'un ancien profil posé sur Shop_3, à 5,8 m de l'apparition, sur l'allée d'arrivée des visiteurs) : un
	-- emplacement FERMÉ par le nouveau début n'est plus tenu ; son bâtiment va au libre ouvert le plus proche (étape 2),
	-- et reste où il est si aucun n'est libre (jamais retiré ni remboursé pour cette raison).
	-- Relecture QA du 2026-12-12 : même règle pour un bâtiment posé sur un emplacement réservé à un autre genre (Shop_N).
	local claimed: { [string]: boolean } = {}
	local homeless: { BuildingRecord } = {} -- sans emplacement valide
	local offSpot: { BuildingRecord } = {} -- sur un emplacement hors service pour lui (fermé ou réservé), gardé
	for _, record in ordered do
		if SpotRules.PlacementOf(record.kind) == "Spot" then
			local spot = SpotRules.GetSpot(record.spot)
			if spot ~= nil and SpotRules.Accepts(spot, record.kind) and not claimed[spot.id] then
				claimed[spot.id] = true
				if SpotRules.IsOffFor(spot.id, record.kind) then
					table.insert(offSpot, record) -- gardé s'il n'est pas déplacé (étape 2b)
				elseif applySpot(record :: any, spot) then
					table.insert(changes, { id = record.id, kind = record.kind, reason = "Moved", spot = spot.id })
				end
			else
				table.insert(homeless, record)
			end
		end
	end
	-- 2a. Sans emplacement (ancienne pose libre, emplacement inconnu, doublon) EN PREMIER (relecture QA du 2026-12-12 :
	-- un bâtiment déjà logé sur un emplacement fermé ne lui prend plus la dernière place libre) : libre ouvert le plus
	-- proche (la buvette d'abord sur Shop_N), sinon repli sur un emplacement fermé ou réservé encore libre ; remboursé
	-- seulement s'il n'y a plus aucune place de sa famille.
	local removed: { [BuildingRecord]: boolean } = {}
	for _, record in homeless do
		local family = KIND_FAMILY[record.kind] or ""
		local here = Vector2.new(record.x, record.z)
		local best = SpotRules.NearestOpen(claimed, family, record.kind, here)
			or nearestFallback(claimed, family, record.kind, here)
		if best then
			claimed[best.id] = true
			applySpot(record :: any, best)
			table.insert(changes, { id = record.id, kind = record.kind, reason = "Attached", spot = best.id })
		else
			removed[record] = true
			table.insert(refunds, record)
			table.insert(changes, { id = record.id, kind = record.kind, reason = "NoSpot" })
		end
	end
	-- 2b. Sur un emplacement hors service : libre ouvert le plus proche s'il en reste un, sinon il reste où il est
	-- (jamais retiré ni remboursé pour cette raison). Idempotent : 2a ne fait que prendre des places, donc un 2e passage
	-- ne trouve pas de place ouverte que le 1er n'avait pas.
	for _, record in offSpot do
		local spotId = record.spot :: string
		local best =
			SpotRules.NearestOpen(claimed, KIND_FAMILY[record.kind] or "", record.kind, Vector2.new(record.x, record.z))
		if best then
			claimed[best.id] = true
			claimed[spotId] = nil
			applySpot(record :: any, best)
			table.insert(changes, { id = record.id, kind = record.kind, reason = "Attached", spot = best.id })
		elseif applySpot(record :: any, SpotRules.GetSpot(spotId) :: SpotSpec) then
			table.insert(changes, { id = record.id, kind = record.kind, reason = "Moved", spot = spotId })
		end
	end
	-- 3. Café : toujours à la place de la buvette ; décors hors des emplacements et des allées.
	local cafeCenter, cafeRot, cafeFine = cafePlace()
	for _, record in ordered do
		local placement = SpotRules.PlacementOf(record.kind)
		if record.kind == "Cafe" then
			if
				record.x ~= cafeCenter.X
				or record.z ~= cafeCenter.Y
				or record.rot ~= cafeRot
				or (record.fineRot or 0) ~= cafeFine
			then
				record.x, record.z, record.rot, record.fineRot = cafeCenter.X, cafeCenter.Y, cafeRot, cafeFine
				table.insert(changes, { id = record.id, kind = record.kind, reason = "Cafe" })
			end
			record.spot = nil
		elseif placement == "Decor" then
			record.spot = nil
			local problem = SpotRules.DecorProblem(record.kind, record.x, record.z, CustomizeRules.TurnOf(record))
			if problem ~= nil then
				removed[record] = true
				table.insert(refunds, record)
				table.insert(changes, {
					id = record.id,
					kind = record.kind,
					reason = if problem == "OnSpot" then "DecorOnSpot" else "DecorOnAlley",
				})
			end
		end
	end
	if next(removed) ~= nil then
		for index = #buildings, 1, -1 do
			if removed[buildings[index]] then
				table.remove(buildings, index)
			end
		end
	end
	return { changes = changes, refunds = refunds }
end

-- ===== Cinématique du carnet (K3, DEC-051) =====

export type NotebookSpot = { id: string?, kind: string, x: number, z: number, size: Vector2, height: number? }

-- Taille d'un emplacement selon les axes x et z de la vallée (cran déjà appliqué : 6 et 18 échangent les côtés).
local function axisSize(spot: SpotSpec): Vector2
	if spot.rot % 12 == 6 then
		return Vector2.new(spot.size.Y, spot.size.X)
	end
	return spot.size
end

-- Groupes surlignés par le carnet : petits commerces (libres), luge des enfants (libres), location (emplacements
-- libres où elle peut déménager). Positions en MÈTRES, tailles en studs (forme de NotebookScene.Spot).
function SpotRules.NotebookGroups(buildings: { Placed }): { { NotebookSpot } }
	local groups: { { NotebookSpot } } = {}
	local plan = {
		{ family = "Shop", kind = "Shop", height = 8 },
		{ family = "Sled", kind = "KidsSledRun", height = 3 },
		{ family = "Rental", kind = "Rental" },
	}
	for _, entry in plan do
		local group: { NotebookSpot } = {}
		for _, spot in SpotRules.SpotsOfFamily(entry.family) do
			if SpotRules.Occupant(buildings, spot.id) == nil then
				table.insert(group, {
					id = spot.id,
					kind = entry.kind,
					x = spot.x,
					z = spot.z,
					size = axisSize(spot),
					height = entry.height,
				})
			end
		end
		if #group > 0 then
			table.insert(groups, group)
		end
	end
	return groups
end

return table.freeze(SpotRules)
