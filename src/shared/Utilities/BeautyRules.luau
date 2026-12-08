--!strict
-- BeautyRules : règles PURES de la note de beauté (3 lieux, rayon, variété, plafond), du terme Beauté de la satisfaction et de la 2e tasse au café (compteur déterministe). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement), testé hors Studio par tests/unit/Beauty.spec.
-- Référence : GDD v1.3 §10.3, §10.6, critères §10.8 n° 6 à 9 ; DEC-027 points 1 et 2. Miroir de
-- tools/validation/economy_phase3_sim.py (place_beauty, station_beauty, beauty_term, cup_acc).
-- Appliqué par BeautyService (serveur, AUTORITÉ : la beauté n'est jamais envoyée par le client) ; le client pourra
-- l'utiliser pour l'aperçu de pose (tranche B), à titre indicatif seulement.
--
-- Lieux (Economy.Beauty.Places) : "Base" = pied des pistes (gare aval du téléski), "Rental" = location,
-- "Cafe" = café. Un lieu pas encore construit vaut 0 et n'attire aucune décoration.
-- Chaque décoration compte pour le lieu existant le PLUS PROCHE à au plus Beauty.PlaceRadius mètres (distance à
-- plat entre le centre de la décoration et le point du lieu : centre du bâtiment, gare aval), une seule fois ;
-- plus loin, elle ne compte pour rien. Distance égale : ordre de Beauty.Places.
-- Beauté d'un lieu = somme des points + FamilyPoints par famille différente + CustomColorPoints si le bâtiment du
-- lieu est personnalisé (tranche B), plafond PlaceCap. Beauté de la station = arrondi de la moyenne des 3 lieux.
-- Arrondis « au demi supérieur » (half_up du script : 0,5 -> 1), comme le reste de la simulation.
-- DEC-056 (paliers visuels, PALIERS_VISUELS §2.3) : `looks` (Utilities/LookRules.BeautyItems) = points des versions
-- achetées, ajoutés au lieu de l'objet (même rattachement que les décorations), une fois par lieu et par clé (un genre
-- de décor compte une fois par lieu où il a au moins un exemplaire), AVANT le plafond PlaceCap (inchangé).

local Economy = require(script.Parent.Parent.Config.Economy)
local World = require(script.Parent.Parent.Config.World)
local BuildGeometry = require(script.Parent.BuildGeometry)
local CustomizeRules = require(script.Parent.CustomizeRules)

local BEAUTY = Economy.Beauty
local SAT = Economy.Satisfaction
local CAFE = Economy.Cafe

-- Échelle entière du compteur de 2e tasse : une tasse = CUP_UNIT ; chaque client servi ajoute
-- SecondCupMax x 10 000 x beauté (beauté entière 0..100) : exact, sans dérive de virgule flottante.
local CUP_UNIT = 1_000_000
local CUP_RATE = math.round(CAFE.SecondCupMax * 10_000)

export type PlaceName = string -- une valeur de Economy.Beauty.Places

-- Point d'ancrage d'un lieu existant (repère local de la vallée, studs).
export type PlaceAnchor = { place: PlaceName, position: Vector2, customized: boolean? }

-- Décoration vue par la règle (bâtiment de catégorie Decor ou Landmark ; les autres genres sont ignorés).
export type DecorInput = { kind: string, x: number, z: number }

-- Objet posé vu par Gather (enregistrement serveur ou attributs répliqués lus par le client).
export type PlacedInput = { kind: string, x: number, z: number, colors: { number }? }
-- Pied des pistes : gare aval du premier téléski mesuré et ses couleurs.
export type BaseInput = { position: Vector2, colors: { number }? }

-- DEC-056 : points d'apparence (position en studs ; `key` compté une fois par lieu).
export type LookInput = { key: string, position: Vector2, points: number }

export type BeautyResult = {
	places: { [PlaceName]: number }, -- beauté de chaque lieu de Economy.Beauty.Places (0 si absent)
	station: number, -- beauté de la station 0..100
	assigned: { [PlaceName]: { string } }, -- genres comptés par lieu (diagnostic, aperçu)
	village: number?, -- village de montagne (WithVillage) : beauté du lieu « Village » 0..PlaceCap, nil sans village
}

local BeautyRules = {}

BeautyRules.Places = BEAUTY.Places
BeautyRules.CupUnit = CUP_UNIT

local function halfUp(value: number): number
	return math.floor(value + 0.5)
end

-- Points de beauté d'un genre (0 si ce n'est pas une décoration notée).
function BeautyRules.Points(kind: string): number
	return BEAUTY.Points[kind] or 0
end

-- Vrai si ce genre compte pour la beauté (décoration vendue ou repère offert).
function BeautyRules.IsDecoration(kind: string): boolean
	return BEAUTY.Points[kind] ~= nil
end

-- Rayon d'un lieu en studs (Beauty.PlaceRadius mètres x World.StudsPerMeter).
function BeautyRules.RadiusStuds(): number
	return World.MetersToStuds(BEAUTY.PlaceRadius)
end

-- Lieu auquel une décoration en `position` est rattachée (le plus proche à au plus `radius` studs), nil sinon.
function BeautyRules.PlaceOf(position: Vector2, anchors: { PlaceAnchor }, radius: number?): PlaceName?
	local limit = radius or BeautyRules.RadiusStuds()
	local best: PlaceName? = nil
	local bestDistance = math.huge
	for _, place in BEAUTY.Places do
		for _, anchor in anchors do
			if anchor.place == place then
				local distance = (anchor.position - position).Magnitude
				if distance <= limit + 1e-9 and distance < bestDistance then
					best, bestDistance = place, distance
				end
			end
		end
	end
	return best
end

-- Beauté d'UN lieu (0..PlaceCap) à partir des genres de décorations qui lui sont rattachés (GDD : PlaceBeauty).
-- customized : bâtiment du lieu personnalisé (palette, tranche B) -> + CustomColorPoints.
-- bonus (DEC-056) : points d'apparence du lieu (BeautyRules.LookBonus), dans le même plafond.
function BeautyRules.PlaceBeauty(kinds: { string }, customized: boolean?, bonus: number?): number
	local points = 0
	local families: { [string]: boolean } = {}
	local familyCount = 0
	for _, kind in kinds do
		local value = BEAUTY.Points[kind]
		if value then
			points += value
			local family = BEAUTY.Families[kind]
			if family and not families[family] then
				families[family] = true
				familyCount += 1
			end
		end
	end
	points += familyCount * BEAUTY.FamilyPoints
	if customized == true then
		points += BEAUTY.CustomColorPoints
	end
	if bonus ~= nil and bonus == bonus and bonus > 0 then
		points += bonus
	end
	return math.clamp(points, 0, BEAUTY.PlaceCap)
end

-- Beauté de la station (0..100) = arrondi de la moyenne des lieux de Economy.Beauty.Places (un lieu absent : 0).
function BeautyRules.StationBeauty(places: { [PlaceName]: number }): number
	local total = 0
	for _, place in BEAUTY.Places do
		total += math.clamp(places[place] or 0, 0, BEAUTY.PlaceCap)
	end
	return math.clamp(halfUp(total / #BEAUTY.Places), 0, 100)
end

-- Terme Beauté de la satisfaction : arrondi(beauté de la station / BeautyStep), 0..BeautyMax.
function BeautyRules.BeautyTerm(stationBeauty: number): number
	if stationBeauty ~= stationBeauty then
		return 0
	end
	return math.clamp(halfUp(stationBeauty / SAT.BeautyStep), 0, SAT.BeautyMax)
end

-- Village de montagne (VILLAGE.md §5.3, lot 2) : 4e lieu, hors de la moyenne des 3 lieux du GDD §10.3 (sinon
-- l'ouverture du village ferait BAISSER la beauté de toutes les stations) : ses points (fontaine, sapin, kiosque,
-- éclairage, bar de glace : +5 chacun, VillageRules.Effects) s'AJOUTENT à la beauté de la station, plafonds existants
-- (lieu : PlaceCap ; station : 100 ; terme de satisfaction : BeautyMax). Un village sans décor ne change rien.
-- Renvoie un NOUVEAU résultat (celui d'entrée n'est pas modifié).
function BeautyRules.WithVillage(result: BeautyResult, villagePoints: number?): BeautyResult
	local points = villagePoints or 0
	if points ~= points or points <= 0 then
		return { places = result.places, station = result.station, assigned = result.assigned, village = nil }
	end
	local village = math.clamp(points, 0, BEAUTY.PlaceCap)
	return {
		places = result.places,
		station = math.clamp(result.station + village, 0, 100),
		assigned = result.assigned,
		village = village,
	}
end

-- DEC-056 : points d'apparence par lieu (lieu le plus proche à au plus `radius`, comme une décoration), chaque clé
-- comptée une fois par lieu.
function BeautyRules.LookBonus(looks: { LookInput }, anchors: { PlaceAnchor }, radius: number?): { [PlaceName]: number }
	local bonus: { [PlaceName]: number } = {}
	local seen: { [string]: boolean } = {}
	for _, item in looks do
		local place = if item.points > 0 then BeautyRules.PlaceOf(item.position, anchors, radius) else nil
		if place then
			local mark = `{place}|{item.key}`
			if not seen[mark] then
				seen[mark] = true
				bonus[place] = (bonus[place] or 0) + item.points
			end
		end
	end
	return bonus
end

-- Calcul complet : rattache chaque décoration à un lieu existant, puis beauté de chaque lieu et de la station.
-- `looks` (DEC-056, facultatif) : points d'apparence des versions achetées.
function BeautyRules.Compute(
	decorations: { DecorInput },
	anchors: { PlaceAnchor },
	radius: number?,
	looks: { LookInput }?
): BeautyResult
	local assigned: { [PlaceName]: { string } } = {}
	local exists: { [PlaceName]: boolean } = {}
	local customized: { [PlaceName]: boolean } = {}
	for _, place in BEAUTY.Places do
		assigned[place] = {}
	end
	for _, anchor in anchors do
		if assigned[anchor.place] then
			exists[anchor.place] = true
			customized[anchor.place] = customized[anchor.place] or anchor.customized == true
		end
	end
	for _, decoration in decorations do
		if BeautyRules.IsDecoration(decoration.kind) then
			local place = BeautyRules.PlaceOf(Vector2.new(decoration.x, decoration.z), anchors, radius)
			if place then
				table.insert(assigned[place], decoration.kind)
			end
		end
	end
	local bonus = if looks then BeautyRules.LookBonus(looks, anchors, radius) else {}
	local places: { [PlaceName]: number } = {}
	for _, place in BEAUTY.Places do
		places[place] = if exists[place]
			then BeautyRules.PlaceBeauty(assigned[place], customized[place], bonus[place])
			else 0
	end
	return { places = places, station = BeautyRules.StationBeauty(places), assigned = assigned }
end

-- Aperçu de pose (critère 6, tranche B) : lieu gagné et gain de beauté de ce lieu si `candidate` est posée en plus.
-- Renvoie (lieu ou nil si hors des lieux, gain du lieu >= 0, beauté de la station après).
function BeautyRules.Preview(
	decorations: { DecorInput },
	anchors: { PlaceAnchor },
	candidate: DecorInput,
	radius: number?
): (PlaceName?, number, number)
	local before = BeautyRules.Compute(decorations, anchors, radius)
	local place = BeautyRules.PlaceOf(Vector2.new(candidate.x, candidate.z), anchors, radius)
	if place == nil or not BeautyRules.IsDecoration(candidate.kind) then
		return nil, 0, before.station
	end
	local list = table.clone(decorations)
	table.insert(list, candidate)
	local after = BeautyRules.Compute(list, anchors, radius)
	return place, math.max(0, after.places[place] - before.places[place]), after.station
end

-- GDD v1.4 §10.3 (Beauty.BaseAnchor) : point d'où se mesure le pied des pistes. La gare aval est dans le couloir
-- de remontée, hors de la zone des bâtiments : on prend le point de la zone des bâtiments (`buildingZones`, repère
-- local) le plus proche d'elle (BuildGeometry.ClosestPointInZones, même calcul côté serveur et client). Sans zone
-- (ou BaseAnchor = "LiftBottom") : la gare elle-même.
function BeautyRules.BaseAnchorPoint(liftBottom: Vector2, buildingZones: { BuildGeometry.Zone }?): Vector2
	if BEAUTY.BaseAnchor ~= "BuildingZoneNearest" or buildingZones == nil or #buildingZones == 0 then
		return liftBottom
	end
	return BuildGeometry.ClosestPointInZones(buildingZones, liftBottom) or liftBottom
end

-- Lieux et décorations à partir des objets posés (même tri que BeautyService.gather) : location et café = lieux
-- (personnalisés si au moins une couleur de palette), décorations notées = décorations, le reste est ignoré ;
-- `base` = pied des pistes (position déjà passée par BaseAnchorPoint), personnalisé selon les couleurs du téléski.
function BeautyRules.Gather(buildings: { PlacedInput }, base: BaseInput?): ({ DecorInput }, { PlaceAnchor })
	local decorations: { DecorInput } = {}
	local anchors: { PlaceAnchor } = {}
	if base then
		table.insert(anchors, {
			place = "Base",
			position = base.position,
			customized = CustomizeRules.IsCustomized(base.colors),
		})
	end
	for _, placed in buildings do
		if placed.kind == "Rental" or placed.kind == "Cafe" then
			table.insert(anchors, {
				place = placed.kind,
				position = Vector2.new(placed.x, placed.z),
				customized = CustomizeRules.IsCustomized(placed.colors),
			})
		elseif BeautyRules.IsDecoration(placed.kind) then
			table.insert(decorations, { kind = placed.kind, x = placed.x, z = placed.z })
		end
	end
	return decorations, anchors
end

-- Aperçu de pose du client (tranche B, GDD §10.4 : « +N Beauté (lieu) » ou « Hors des lieux : 0 »), INDICATIF.
-- Renvoie (genre concerné : décoration notée ?, lieu gagné ou nil hors des lieux, gain de beauté du lieu >= 0).
-- Un genre qui n'est pas une décoration (location, café, garage) renvoie (false, nil, 0) : pas d'aperçu.
function BeautyRules.PlacementPreview(
	buildings: { PlacedInput },
	base: BaseInput?,
	kind: string,
	x: number,
	z: number
): (boolean, PlaceName?, number)
	if not BeautyRules.IsDecoration(kind) then
		return false, nil, 0
	end
	local decorations, anchors = BeautyRules.Gather(buildings, base)
	local place, gain = BeautyRules.Preview(decorations, anchors, { kind = kind, x = x, z = z })
	return true, place, gain
end

-- ===== 2e tasse au café (DEC-027 point 2) =====

-- Part des clients qui prennent une 2e tasse (0..SecondCupMax) selon la beauté du café (affichage).
function BeautyRules.SecondCupShare(cafeBeauty: number): number
	if cafeBeauty ~= cafeBeauty then
		return 0
	end
	return CAFE.SecondCupMax * math.clamp(cafeBeauty, 0, 100) / 100
end

-- Compteur DÉTERMINISTE (pas de tirage) : appelé une fois par client servi. Renvoie (2e tasse ?, nouveau compteur).
-- Beauté 100 : exactement 40 clients sur 100 ; beauté 0 : aucun. Beauté arrondie à l'entier (la beauté d'un lieu
-- est toujours entière).
function BeautyRules.SecondCupNext(accumulator: number, cafeBeauty: number): (boolean, number)
	local beauty = if cafeBeauty == cafeBeauty then math.clamp(math.floor(cafeBeauty + 0.5), 0, 100) else 0
	local value = accumulator + CUP_RATE * beauty
	if value >= CUP_UNIT then
		return true, value - CUP_UNIT
	end
	return false, value
end

return table.freeze(BeautyRules)
