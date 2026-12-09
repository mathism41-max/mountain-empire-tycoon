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
-- DEC-087 (BEAUTE_QUI_RAPPORTE §2, contrat Types/Beauty) : 4 paliers par lieu (Base, Rental, Cafe, Village) : seuils
-- Beauty.Tiers, les 2 derniers demandent un bâtiment du lieu en version 2 / 3 (village : un commerce au niveau 2 / 3) ;
-- clients en plus sur 100 (TierPointsOf) appliqués par VisitorRules.BeautyExtras ; fenêtre de recette (EarnAdd /
-- EarnPerMinute) pour l'affichage. Rien n'est sauvegardé : tout se recalcule à partir de la station.
-- v0.2 (relecture QA, docs/reports/qa-beaute-village-2026-12-09.md) : M3 apport du village à la station borné à
-- Beauty.VillageStationCap (WithVillage) ; M5 bâtiments attitrés Beauty.TierBuildings (PlaceOfLook, PlaceVersions) ;
-- M1 aucune bannière avant que la station de la session soit restaurée (TierSettled, TierGains) ; M4 palier ouvert par
-- une version d'apparence (LookOpens) ; m3 €/min divisé par la durée réellement couverte (EarnPerMinute).

local BeautyTypes = require(script.Parent.Parent.Types.Beauty)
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

-- DEC-056 : points d'apparence (position en studs ; `key` compté une fois par lieu). DEC-087 : `version` (2 ou 3) et
-- `building` (objet ou installation fixe, pas un genre de décor) pour les paliers Superbe / Carte postale.
-- v0.2 (QA M5) : `target` = identifiant de la cible Looks (EconomyProgression) d'un bâtiment, pour Beauty.TierBuildings.
export type LookInput = {
	key: string,
	position: Vector2,
	points: number,
	version: number?,
	building: boolean?,
	target: string?,
}

export type PlaceTier = BeautyTypes.PlaceTier
export type EarnWindow = BeautyTypes.EarnWindow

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
-- l'ouverture du village ferait BAISSER la beauté de toutes les stations) : ses points (plaques du village à +5,
-- VillageRules.Effects, et +5 par niveau de commerce, VillageLevelRules.BeautyPoints) forment la beauté du lieu
-- « Village » (`village`, plafond PlaceCap, sert à SES paliers). BEAUTE_QUI_RAPPORTE v0.2 §2.3 (relecture QA M3) : la
-- beauté de la STATION n'en reçoit que min(village, Beauty.VillageStationCap) (25), plafond 100 ; le terme de
-- satisfaction reste borné à BeautyMax. Un village sans beauté ne change rien.
-- Renvoie un NOUVEAU résultat (celui d'entrée n'est pas modifié).
function BeautyRules.WithVillage(result: BeautyResult, villagePoints: number?): BeautyResult
	local points = villagePoints or 0
	if points ~= points or points <= 0 then
		return { places = result.places, station = result.station, assigned = result.assigned, village = nil }
	end
	local village = math.clamp(points, 0, BEAUTY.PlaceCap)
	return {
		places = result.places,
		station = math.clamp(result.station + math.min(village, BEAUTY.VillageStationCap), 0, 100),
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

-- ===== Paliers de beauté par lieu (DEC-087, docs/design/BEAUTE_QUI_RAPPORTE.md §2) =====

BeautyRules.TierPlaces = BEAUTY.TierPlaces

-- v0.2 (QA M5) : lieu d'un élément d'apparence pour les paliers. Bâtiment ATTITRÉ (Beauty.TierBuildings[target]) :
-- son lieu s'il existe (aucune distance), sinon aucun (jamais un autre lieu plus proche) ; les autres : PlaceOf.
function BeautyRules.PlaceOfLook(item: LookInput, anchors: { PlaceAnchor }, radius: number?): PlaceName?
	local target = item.target
	local owner = if target ~= nil and item.building == true then BEAUTY.TierBuildings[target] else nil
	if owner ~= nil then
		for _, anchor in anchors do
			if anchor.place == owner then
				return owner
			end
		end
		return nil
	end
	return BeautyRules.PlaceOf(item.position, anchors, radius)
end

-- Meilleure version d'un « bâtiment du lieu » (objet ou installation fixe en version 2 / 3, rattaché au lieu le plus
-- proche à au plus `radius`, comme une décoration ; v0.2 : bâtiment attitré -> son lieu, BeautyRules.PlaceOfLook) ; un
-- lieu sans bâtiment amélioré est absent (= 1).
function BeautyRules.PlaceVersions(
	looks: { LookInput },
	anchors: { PlaceAnchor },
	radius: number?
): { [PlaceName]: number }
	local versions: { [PlaceName]: number } = {}
	for _, item in looks do
		local version = item.version
		if item.building == true and version ~= nil and version == version and version >= 2 then
			local place = BeautyRules.PlaceOfLook(item, anchors, radius)
			if place then
				versions[place] = math.max(versions[place] or 1, math.floor(version))
			end
		end
	end
	return versions
end

-- Palier d'un lieu : seuils de Beauty.Tiers atteints dans l'ordre, chacun seulement si la version demandée
-- (Beauty.TierVersion) est là. Renvoie (palier 0..#Tiers, version qui manque pour le palier suivant alors que la beauté
-- suffit : 0 sinon). `version` : meilleure version d'un bâtiment du lieu (village : niveau d'un commerce).
function BeautyRules.TierOf(beauty: number, version: number?): (number, number)
	local value = if beauty == beauty then beauty else 0
	local have = if version ~= nil and version == version then version else 1
	local tier = 0
	for index, threshold in BEAUTY.Tiers do
		if value + 1e-9 < threshold then
			break
		end
		local need = BEAUTY.TierVersion[index] or 0
		if need > 0 and have < need then
			return tier, need
		end
		tier = index
	end
	return tier, 0
end

-- Clients en plus sur 100 d'un palier (cumul de Beauty.TierPoints, borné à TierCap) : 0, 1, 2, 4, 6.
function BeautyRules.TierPointsOf(tier: number): number
	local count = if tier == tier then math.clamp(math.floor(tier), 0, #BEAUTY.Tiers) else 0
	local total = 0
	for index = 1, count do
		total += BEAUTY.TierPoints[index]
	end
	return math.min(total, BEAUTY.TierCap)
end

-- Seuil de beauté du palier suivant (0 au palier maximal).
function BeautyRules.NextTierAt(tier: number): number
	return BEAUTY.Tiers[math.floor(tier) + 1] or 0
end

-- État de chaque lieu à palier (Beauty.TierPlaces) : beauté (`result.places`, village = `result.village`), version du
-- meilleur bâtiment (`versions`, BeautyRules.PlaceVersions) et niveau du meilleur commerce du village (`villageLevel`).
function BeautyRules.PlaceTiers(
	result: BeautyResult,
	versions: { [PlaceName]: number }?,
	villageLevel: number?
): { [PlaceName]: PlaceTier }
	local out: { [PlaceName]: PlaceTier } = {}
	for _, place in BEAUTY.TierPlaces do
		local beauty = if place == "Village" then result.village or 0 else result.places[place] or 0
		local version = if place == "Village" then villageLevel or 0 else (versions and versions[place]) or 1
		local tier, need = BeautyRules.TierOf(beauty, version)
		out[place] = {
			place = place,
			beauty = beauty,
			tier = tier,
			points = BeautyRules.TierPointsOf(tier),
			version = version,
			needVersion = need,
			nextAt = if need > 0 then 0 else BeautyRules.NextTierAt(tier),
		}
	end
	return out
end

-- Points par lieu pour la simulation (StationEnv.beautyTiers).
function BeautyRules.TierPointsEnv(tiers: { [PlaceName]: PlaceTier }): { [PlaceName]: number }
	local env: { [PlaceName]: number } = {}
	for place, info in tiers do
		env[place] = info.points
	end
	return env
end

-- Fenêtre glissante de la recette des paliers (affichage « ≈ +x €/min ») : `count` seaux de `bucketSeconds`.
function BeautyRules.NewEarnWindow(count: number?, bucketSeconds: number?): EarnWindow
	local n = math.max(1, math.floor(count or 5))
	local buckets: { [PlaceName]: { number } } = {}
	for _, place in BEAUTY.TierPlaces do
		buckets[place] = table.create(n, 0)
	end
	return {
		bucketSeconds = math.max(1, bucketSeconds or 60),
		buckets = buckets,
		stamps = table.create(n, -1),
		count = n,
		since = {},
	}
end

-- Seau de l'instant `now` (secondes) : vidé s'il appartient à un tour précédent de l'anneau.
local function earnSlot(window: EarnWindow, now: number): number
	local stamp = math.floor(now / window.bucketSeconds)
	local slot = stamp % window.count + 1
	if window.stamps[slot] ~= stamp then
		window.stamps[slot] = stamp
		for _, list in window.buckets do
			list[slot] = 0
		end
	end
	return slot
end

-- Centimes d'un lieu encore dans la fenêtre à l'instant `now` (seaux du tour en cours seulement).
local function earnTotal(window: EarnWindow, place: PlaceName, now: number): number
	local list = window.buckets[place]
	if list == nil then
		return 0
	end
	local stamp = math.floor(now / window.bucketSeconds)
	local total = 0
	for slot = 1, window.count do
		local age = stamp - window.stamps[slot]
		if window.stamps[slot] >= 0 and age >= 0 and age < window.count then
			total += list[slot]
		end
	end
	return total
end

-- Ajoute la recette des paliers d'une seconde (`cents` par lieu) à l'instant `now`. m3 : la 1re recette d'un lieu dont
-- la fenêtre est vide marque le début de la période couverte (`since`).
function BeautyRules.EarnAdd(window: EarnWindow, cents: { [PlaceName]: number }?, now: number)
	local slot = earnSlot(window, now)
	for place, value in cents or {} do
		local list = window.buckets[place]
		if list and value == value and value > 0 then
			if earnTotal(window, place, now) <= 0 then
				window.since[place] = now
			end
			list[slot] += value
		end
	end
end

-- Centimes par minute d'un lieu, arrondis au centime. m3 (relecture QA) : divisés par la durée RÉELLEMENT couverte
-- (depuis le début du plus ancien seau gardé, ou depuis la 1re recette du lieu si elle est plus récente), au moins un
-- seau (une 1re vente ne s'affiche pas en « 150 €/min »), au plus la fenêtre : ni sous-estimation due au seau en
-- cours, ni montée lente pendant 5 minutes après la connexion ou un premier palier.
function BeautyRules.EarnPerMinute(window: EarnWindow, place: PlaceName, now: number): number
	earnSlot(window, now)
	local total = earnTotal(window, place, now)
	if total <= 0 then
		return 0
	end
	local stamp = math.floor(now / window.bucketSeconds)
	local start = (stamp - window.count + 1) * window.bucketSeconds
	local since = window.since[place]
	if since ~= nil and since == since and since > start then
		start = since
	end
	local seconds = math.clamp(now - start, window.bucketSeconds, window.count * window.bucketSeconds)
	return math.floor(total * 60 / seconds + 0.5)
end

-- ===== Bannière « palier gagné » (relecture QA M1) =====

-- Délai de grâce (s) après le chargement du profil : au-delà, la base de la session est posée même si un élément ne
-- s'est jamais présenté (remontée jamais mesurée, quarantaine qui dure).
BeautyRules.TierSettleSeconds = 20

export type TierSettleInput = {
	villageKnown: boolean, -- 1re beauté du village reçue (VillageService.SetVillageBeauty, même 0)
	liftsPending: number, -- remontées du profil pas encore mesurées (pied des pistes encore inconnu)
	maintenance: boolean, -- quarantaine de reconstruction (bâtiments ignorés)
	elapsed: number, -- secondes depuis le chargement du profil
}

-- Vrai quand la station de la session est restaurée (village connu, remontées mesurées, hors quarantaine) ou après
-- TierSettleSeconds. Avant : les paliers changent sans bannière (un chargement ne rejoue jamais les bannières, quel
-- que soit l'ordre de démarrage des services).
function BeautyRules.TierSettled(input: TierSettleInput): boolean
	local elapsed = if input.elapsed == input.elapsed then input.elapsed else 0
	if elapsed >= BeautyRules.TierSettleSeconds then
		return true
	end
	return input.villageKnown and input.liftsPending <= 0 and not input.maintenance
end

-- Lieux qui GAGNENT un palier entre `before` et `after` (ordre de TierPlaces), seulement si `settled` (base de la
-- session posée AVANT ce calcul) et s'il y a un calcul d'avant. Jamais à la perte d'un palier.
function BeautyRules.TierGains(
	before: { [PlaceName]: PlaceTier }?,
	after: { [PlaceName]: PlaceTier },
	settled: boolean
): { PlaceTier }
	local gains: { PlaceTier } = {}
	if not settled or before == nil then
		return gains
	end
	for _, place in BEAUTY.TierPlaces do
		local old, new = before[place], after[place]
		if old and new and new.tier > old.tier then
			table.insert(gains, new)
		end
	end
	return gains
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

-- ===== Palier ouvert par une version d'apparence (relecture QA M4) =====

export type LookOpensInput = {
	decorations: { DecorInput },
	anchors: { PlaceAnchor },
	before: { LookInput }, -- éléments d'apparence actuels (LookRules.BeautyItems)
	after: { LookInput }, -- les mêmes avec la version de la plaque achetée
	village: number?, -- beauté du village (WithVillage)
	villageLevel: number?, -- niveau du meilleur commerce du village
	home: PlaceName?, -- lieu de l'objet de la plaque (PlaceOfLook), nil hors des lieux
	radius: number?,
}

local function tiersWith(input: LookOpensInput, looks: { LookInput }): { [PlaceName]: PlaceTier }
	local result = BeautyRules.WithVillage(
		BeautyRules.Compute(input.decorations, input.anchors, input.radius, looks),
		input.village
	)
	local versions = BeautyRules.PlaceVersions(looks, input.anchors, input.radius)
	return BeautyRules.PlaceTiers(result, versions, input.villageLevel)
end

-- (lieu, palier ouvert) par l'achat : palier gagné au lieu de l'objet (`home`) d'abord, sinon le plus haut palier gagné
-- ailleurs (un genre de décor compte dans chaque lieu où il a un exemplaire) ; aucun gain : (`home`, 0) = « Look
-- seulement ». Affichage seulement (attributs LookPlace / LookOpensTier des plaques Look_*).
function BeautyRules.LookOpens(input: LookOpensInput): (PlaceName?, number)
	local before = tiersWith(input, input.before)
	local after = tiersWith(input, input.after)
	local home = input.home
	if home and before[home] and after[home] and after[home].tier > before[home].tier then
		return home, after[home].tier
	end
	local bestPlace: PlaceName? = nil
	local bestTier = 0
	for _, place in BEAUTY.TierPlaces do
		local old, new = before[place], after[place]
		if old and new and new.tier > old.tier and new.tier > bestTier then
			bestPlace, bestTier = place, new.tier
		end
	end
	if bestPlace then
		return bestPlace, bestTier
	end
	return home, 0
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
