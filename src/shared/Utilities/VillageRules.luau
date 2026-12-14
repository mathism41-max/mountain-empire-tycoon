--!strict
-- VillageRules : règles PURES du village de montagne (sauvegarde compacte `vg`, achats ouverts et plaques visibles, achat, déplacement, assainissement, effets sur la station, maisons réveillées, échafaudages, petit train). Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE.md v1.1 (§3, §5, §6, §7, §8) ; valeurs : Config/EconomyVillage ; positions :
-- Config/ValleyTemplate.Village ; aspect et train : Config/Village. Aucun service ni Instance : testé par
-- tests/unit/Village.spec.
--
-- Sauvegarde `vg` (un seul entier, 16 octets au pire en JSON, §7) :
--   vg = plaques (bits 0 à 24, bit n-1 = plaque n de Config/EconomyVillage.Plates ; poste de secours = plaque 6 = bit 5)
--      + site B des bâtiments à 2 emplacements (bits 25 à 29 : gare, patinoire, restaurant, auberge, igloos)
--      + intro vue = village ouvert (bit 30)
--   Au plus 2^31 − 1 = 2 147 483 647 : entier exact en JSON et en `number`.
-- Assainissement (Sanitize) : valeur illisible (non-nombre, NaN, négative, non entière, >= 2^53) -> 0 ; entier
-- au-delà de 2^31 − 1 : bits 31 et plus écartés (« bits ») ; bits de plaques au-delà de la Config écartés ;
-- un bit de site B sans 1re étape du bâtiment -> 0 ; des plaques sans le bit « ouvert » le posent ; une étape sans
-- l'étape précédente du même bâtiment est GARDÉE (on ne retire jamais un achat) et signalée ("orphan", anomalie
-- villageOrphan) ; jamais de remboursement.
--
-- Lotissements (DEC-068, VILLAGE_V2_ETOILES §3 et §4) : champ SÉPARÉ `vl` (schéma v14), un entier 0..63, bit n - 1 =
-- lotissement n de Config/EconomyVillage.Lots (6 au plus). Un seul lotissement est ouvert à la fois : le premier non
-- possédé, une fois les 25 plaques du village achetées (Lot n + 1 s'ouvre quand Lot n est acheté). Plaque « Village_Lot<n> »
-- (même routage PadBuy que le village). Assainissement (SanitizeLots) : valeur illisible -> 0 ; bits >= 6 écartés ; un
-- lotissement sans le précédent ou sans village complet est GARDÉ (on ne retire jamais un achat) et signalé "orphan"
-- (anomalie lotOrphan).

local EconomyVillage = require(script.Parent.Parent.Config.EconomyVillage)
local MultPrices = require(script.Parent.MultPrices)

type PlateSpec = EconomyVillage.VillagePlateSpec

export type VillageState = {
	mask: number, -- plaques possédées (bits 0 à 24)
	sitesB: number, -- site B des 5 bâtiments à 2 emplacements (bits 0 à 4 de ce champ)
	open: boolean, -- intro vue : village ouvert
}

-- Plaque visible : index de la plaque (Config), site (1 = A, 2 = B ; 1 pour une place fixe), identifiant.
export type Plate = { index: number, spec: PlateSpec, site: number, padId: string }

export type SanitizeIssue = "type" | "bits" | "site" | "intro" | "orphan"

export type LotSpec = EconomyVillage.VillageLotSpec

-- Commerce du village dans la simulation (même forme que VisitorTypes.SmallSpotEnv).
export type ShopEffect = { kind: string, sharePoints: number, priceCents: number }

export type Effects = {
	arrivalsPct: number, -- somme des % de clients en plus
	shops: { ShopEffect }, -- un par bâtiment commerçant (dernière étape possédée), triés par genre
	beauty: number,
	satisfaction: number,
	patienceSeconds: number, -- poste de secours (0 sans lui)
}

-- Environnement du village lu par la simulation (VisitorRules, CrewRules) ; = VisitorTypes.VillageEnv.
export type VillageEnv = {
	arrivalsPct: number, -- % (5 = +5 % d'arrivées)
	shops: { ShopEffect },
	counterPatienceSeconds: number,
	satisfaction: number, -- §5.3 : ajoutée à la satisfaction de chaque client (VisitorRules.VillageSatisfaction)
}

-- Paramètres du mouvement du train (Config/Village.Train) ; studs le long de la voie, secondes.
export type TrainMotion = { speed: number, brake: number, stopSeconds: number }

local PLATES = EconomyVillage.Plates
local PLATE_COUNT = #PLATES
local SITE_UNIT = 2 ^ 25
local OPEN_BIT = 2 ^ 30
local VG_MAX = 2 ^ 31 - 1
local MASK_LIMIT = 2 ^ PLATE_COUNT -- plaques de la Config : bits 0 .. PLATE_COUNT - 1
local PAD_PREFIX = "Village_"
local SITE_LETTERS = { "A", "B" }
local LOTS = EconomyVillage.Lots
local LOT_COUNT = #LOTS
local VL_LIMIT = 2 ^ LOT_COUNT -- `vl` : bits 0 .. LOT_COUNT - 1
local LOT_PAD_PREFIX = PAD_PREFIX .. "Lot"

local VillageRules = {}

VillageRules.VgMax = VG_MAX
VillageRules.LotCount = LOT_COUNT
VillageRules.VlMax = VL_LIMIT - 1
VillageRules.PlateCount = PLATE_COUNT
VillageRules.PadPrefix = PAD_PREFIX

-- Index des plaques par identifiant, étapes de chaque bâtiment, rang des bâtiments à 2 emplacements.
local INDEX_OF: { [string]: number } = {}
local STEPS_OF: { [string]: { number } } = {}
for index, spec in PLATES do
	INDEX_OF[spec.id] = index
	local list = STEPS_OF[spec.building]
	if list == nil then
		list = {}
		STEPS_OF[spec.building] = list
	end
	list[spec.step] = index
end
local TWO_SITE_RANK: { [string]: number } = {}
for rank, building in EconomyVillage.TwoSiteBuildings do
	TWO_SITE_RANK[building] = rank
end

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value == math.floor(value) and value >= min and value <= max
end

local function bit(index: number): number
	return 2 ^ (index - 1)
end

local function hasBit(mask: number, index: number): boolean
	return (mask // bit(index)) % 2 == 1
end

-- ===== Codage de `vg` =====

function VillageRules.Decode(vg: number): VillageState
	local value = if isInteger(vg, 0, VG_MAX) then vg else 0
	return {
		mask = value % SITE_UNIT,
		sitesB = (value // SITE_UNIT) % 32,
		open = (value // OPEN_BIT) % 2 == 1,
	}
end

function VillageRules.Encode(state: VillageState): number
	local mask = if isInteger(state.mask, 0, SITE_UNIT - 1) then state.mask else 0
	local sites = if isInteger(state.sitesB, 0, 31) then state.sitesB else 0
	return mask + sites * SITE_UNIT + (if state.open then OPEN_BIT else 0)
end

function VillageRules.IndexOf(id: string): number?
	return INDEX_OF[id]
end

function VillageRules.Plate(index: unknown): PlateSpec?
	return if isInteger(index, 1, PLATE_COUNT) then PLATES[index :: number] else nil
end

function VillageRules.Has(vg: number, index: number): boolean
	return isInteger(index, 1, PLATE_COUNT) and hasBit(VillageRules.Decode(vg).mask, index)
end

function VillageRules.HasId(vg: number, id: string): boolean
	local index = INDEX_OF[id]
	return index ~= nil and VillageRules.Has(vg, index)
end

function VillageRules.Count(vg: number): number
	local mask = VillageRules.Decode(vg).mask
	local count = 0
	for index = 1, PLATE_COUNT do
		if hasBit(mask, index) then
			count += 1
		end
	end
	return count
end

function VillageRules.IsOpen(vg: number): boolean
	return VillageRules.Decode(vg).open
end

function VillageRules.WithOpen(vg: number): number
	local state = VillageRules.Decode(vg)
	state.open = true
	return VillageRules.Encode(state)
end

function VillageRules.WithPlate(vg: number, index: number): number
	local state = VillageRules.Decode(vg)
	if isInteger(index, 1, PLATE_COUNT) and not hasBit(state.mask, index) then
		state.mask += bit(index)
	end
	return VillageRules.Encode(state)
end

function VillageRules.WithoutPlate(vg: number, index: number): number
	local state = VillageRules.Decode(vg)
	if isInteger(index, 1, PLATE_COUNT) and hasBit(state.mask, index) then
		state.mask -= bit(index)
	end
	return VillageRules.Encode(state)
end

-- Rang 1..5 d'un bâtiment à 2 emplacements (bits de site B, VillageMove), nil pour une place fixe.
function VillageRules.TwoSiteRank(building: string): number?
	return TWO_SITE_RANK[building]
end

function VillageRules.TwoSiteBuilding(rank: unknown): string?
	return if isInteger(rank, 1, #EconomyVillage.TwoSiteBuildings)
		then EconomyVillage.TwoSiteBuildings[rank :: number]
		else nil
end

-- Site d'un bâtiment : 1 (A, ou place fixe) ou 2 (B).
function VillageRules.SiteOf(vg: number, building: string): number
	local rank = TWO_SITE_RANK[building]
	if rank == nil then
		return 1
	end
	return if hasBit(VillageRules.Decode(vg).sitesB, rank) then 2 else 1
end

function VillageRules.WithSite(vg: number, building: string, site: number): number
	local rank = TWO_SITE_RANK[building]
	if rank == nil then
		return vg
	end
	local state = VillageRules.Decode(vg)
	local isB = hasBit(state.sitesB, rank)
	if site == 2 and not isB then
		state.sitesB += bit(rank)
	elseif site ~= 2 and isB then
		state.sitesB -= bit(rank)
	end
	return VillageRules.Encode(state)
end

-- Index des plaques d'un bâtiment, dans l'ordre de ses étapes (vide s'il est inconnu).
function VillageRules.StepsOf(building: string): { number }
	return STEPS_OF[building] or {}
end

-- Étapes possédées d'un bâtiment (0 = pas commencé).
function VillageRules.StepsOwned(vg: number, building: string): number
	local mask = VillageRules.Decode(vg).mask
	local count = 0
	for _, index in VillageRules.StepsOf(building) do
		if hasBit(mask, index) then
			count += 1
		end
	end
	return count
end

-- Échafaudages et tas (§3.2 point 4) : bâtiment à plusieurs étapes commencé et pas achevé.
function VillageRules.ScaffoldsVisible(vg: number, building: string): boolean
	local steps = #VillageRules.StepsOf(building)
	local owned = VillageRules.StepsOwned(vg, building)
	return steps > 1 and owned > 0 and owned < steps
end

-- Étape précédente du même bâtiment possédée (une 1re étape : toujours vrai).
function VillageRules.PreviousOwned(vg: number, index: number): boolean
	local spec = VillageRules.Plate(index)
	if spec == nil then
		return false
	end
	if spec.step == 1 then
		return true
	end
	local previous = STEPS_OF[spec.building][spec.step - 1]
	return previous ~= nil and VillageRules.Has(vg, previous)
end

-- ===== Plaques =====

function VillageRules.PadId(index: number, site: number): string
	return `{PAD_PREFIX}{index}_{SITE_LETTERS[site] or "A"}`
end

function VillageRules.IsPadId(id: unknown): boolean
	return typeof(id) == "string" and string.sub(id, 1, #PAD_PREFIX) == PAD_PREFIX
end

-- (index de la plaque, site) d'un identifiant « Village_<n>_<A|B> » ; nil si mal formé ou plaque inconnue.
function VillageRules.ParsePadId(id: unknown): (number?, number?)
	if typeof(id) ~= "string" or #id > 16 then
		return nil, nil
	end
	local digits, letter = string.match(id, "^Village_(%d%d?)_([AB])$")
	local index = if digits then tonumber(digits) else nil
	if
		index == nil
		or letter == nil
		or not isInteger(index, 1, PLATE_COUNT)
		or string.sub(digits :: string, 1, 1) == "0"
	then
		return nil, nil
	end
	return index, if letter == "B" then 2 else 1
end

-- Achats ouverts et plaques visibles (§3.2 point 3) : rien avant l'ouverture ; les plaques non achetées dont l'étape
-- précédente est possédée, dans l'ordre de la Config, au plus OpenOffers achats et MaxPlates plaques (une 1re étape à
-- 2 emplacements en montre une sur A et une sur B ; une offre qui ferait dépasser MaxPlates est sautée, la suivante
-- est prise : jamais plus de 4 plaques, même si le joueur n'a pas suivi l'ordre).
-- `openTier` : test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre).
function VillageRules.Visible(vg: number, openTier: number?): { Plate }
	local list: { Plate } = {}
	local state = VillageRules.Decode(vg)
	if not state.open then
		return list
	end
	local offers, plates = 0, 0
	for index, spec in PLATES do
		if offers >= EconomyVillage.OpenOffers then
			break
		end
		if
			not hasBit(state.mask, index)
			and VillageRules.PreviousOwned(vg, index)
			and MultPrices.Sellable(`VIL:{spec.id}`, openTier)
		then
			local twoSites = spec.step == 1 and TWO_SITE_RANK[spec.building] ~= nil
			local need = if twoSites then 2 else 1
			if plates + need <= EconomyVillage.MaxPlates then
				offers += 1
				plates += need
				if twoSites then
					for site = 1, 2 do
						table.insert(
							list,
							{ index = index, spec = spec, site = site, padId = VillageRules.PadId(index, site) }
						)
					end
				else
					local site = VillageRules.SiteOf(vg, spec.building)
					table.insert(
						list,
						{ index = index, spec = spec, site = site, padId = VillageRules.PadId(index, site) }
					)
				end
			end
		end
	end
	return list
end

-- DEC-172 / DEC-173 (lot 3) : prix d'achat d'une plaque (« VIL:<plaque> » de l'échelle drapeau allumé, sinon la Config).
function VillageRules.PlatePrice(spec: PlateSpec): number
	return MultPrices.PriceOr(`VIL:{spec.id}`, spec.price)
end

-- Plaque la moins chère parmi les visibles (« Montrer »), nil si aucune.
function VillageRules.Cheapest(vg: number, openTier: number?): Plate?
	local best: Plate? = nil
	for _, entry in VillageRules.Visible(vg, openTier) do
		if best == nil or VillageRules.PlatePrice(entry.spec) < VillageRules.PlatePrice(best.spec) then
			best = entry
		end
	end
	return best
end

-- Achat d'une plaque (§8). Refus dans l'ordre : "Invalid" (plaque ou site), "Locked" (village fermé), "Owned",
-- "Locked" (étape précédente manquante, ou plaque/site pas parmi les plaques visibles), "Funds".
-- Renvoie (ok, refus, prix, site retenu).
function VillageRules.CheckBuy(
	vg: number,
	index: unknown,
	site: unknown,
	cents: unknown,
	openTier: number? -- test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre)
): (boolean, string?, number?, number?)
	local spec = VillageRules.Plate(index)
	if spec == nil or not isInteger(site, 1, 2) then
		return false, "Invalid", nil, nil
	end
	local i = index :: number
	if not MultPrices.Sellable(`VIL:{spec.id}`, openTier) then
		return false, "Locked", nil, nil
	end
	local price = VillageRules.PlatePrice(spec) -- DEC-172 / DEC-173 (lot 3)
	if not VillageRules.IsOpen(vg) then
		return false, "Locked", price, nil
	end
	if VillageRules.Has(vg, i) then
		return false, "Owned", price, nil
	end
	if not VillageRules.PreviousOwned(vg, i) then
		return false, "Locked", price, nil
	end
	local shown = false
	for _, entry in VillageRules.Visible(vg, openTier) do
		if entry.index == i and entry.site == site then
			shown = true
		end
	end
	if not shown then
		return false, "Locked", price, nil
	end
	if typeof(cents) ~= "number" or cents ~= cents or cents < price then
		return false, "Funds", price, site :: number
	end
	return true, nil, price, site :: number
end

-- Déplacement gratuit d'un grand bâtiment (§3.2 point 7, VillageMove) : bâtiment 1..5, site 1..2, 1re étape possédée,
-- site différent.
function VillageRules.CheckMove(vg: number, rank: unknown, site: unknown): (boolean, string?)
	local building = VillageRules.TwoSiteBuilding(rank)
	if building == nil or not isInteger(site, 1, 2) then
		return false, "Invalid"
	end
	if VillageRules.StepsOwned(vg, building) == 0 then
		return false, "Locked"
	end
	if VillageRules.SiteOf(vg, building) == site then
		return false, "Invalid"
	end
	return true, nil
end

-- ===== Lotissements (DEC-068) =====

function VillageRules.Lot(n: unknown): LotSpec?
	return if isInteger(n, 1, LOT_COUNT) then LOTS[n :: number] else nil
end

-- DEC-172 / DEC-173 (lot 3) : prix d'achat du lotissement n (« LOT:<n> » de l'échelle drapeau allumé, sinon la Config) ;
-- nil si n est inconnu.
function VillageRules.LotPrice(n: unknown): number?
	local spec = VillageRules.Lot(n)
	return if spec then MultPrices.PriceOr(`LOT:{n}`, spec.price) else nil
end

-- Village complet : les 25 plaques sont achetées (condition d'ouverture du 1er lotissement).
function VillageRules.VillageComplete(vg: number): boolean
	return VillageRules.Count(vg) >= PLATE_COUNT
end

function VillageRules.HasLot(vl: number, n: number): boolean
	return isInteger(vl, 0, VL_LIMIT - 1) and isInteger(n, 1, LOT_COUNT) and hasBit(vl, n)
end

function VillageRules.LotsOwned(vl: number): number
	local count = 0
	if isInteger(vl, 0, VL_LIMIT - 1) then
		for n = 1, LOT_COUNT do
			if hasBit(vl, n) then
				count += 1
			end
		end
	end
	return count
end

function VillageRules.WithLot(vl: number, n: number): number
	local value = if isInteger(vl, 0, VL_LIMIT - 1) then vl else 0
	if isInteger(n, 1, LOT_COUNT) and not hasBit(value, n) then
		value += bit(n)
	end
	return value
end

function VillageRules.WithoutLot(vl: number, n: number): number
	local value = if isInteger(vl, 0, VL_LIMIT - 1) then vl else 0
	if isInteger(n, 1, LOT_COUNT) and hasBit(value, n) then
		value -= bit(n)
	end
	return value
end

-- Clients en plus des lotissements possédés (points de pourcentage, somme des Lots[n].arrivalsPct).
function VillageRules.LotArrivalsPct(vl: number): number
	local total = 0
	if isInteger(vl, 0, VL_LIMIT - 1) then
		for n = 1, LOT_COUNT do
			if hasBit(vl, n) then
				total += LOTS[n].arrivalsPct
			end
		end
	end
	return total
end

-- Le lotissement ouvert à l'achat : village complet, puis le 1er non possédé dont les précédents le sont tous ; nil sinon.
-- `openTier` : test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre) (le lotissement suivant d'un palier fermé : nil).
function VillageRules.NextLot(vg: number, vl: number, openTier: number?): number?
	if not VillageRules.VillageComplete(vg) or not isInteger(vl, 0, VL_LIMIT - 1) then
		return nil
	end
	for n = 1, LOT_COUNT do
		if not hasBit(vl, n) then
			return if MultPrices.Sellable(`LOT:{n}`, openTier) then n else nil
		end
	end
	return nil
end

function VillageRules.LotPadId(n: number): string
	return `{LOT_PAD_PREFIX}{n}`
end

-- n d'un identifiant « Village_Lot<n> » ; nil si mal formé ou lotissement inconnu.
function VillageRules.ParseLotPadId(id: unknown): number?
	if typeof(id) ~= "string" or #id > 16 then
		return nil
	end
	local digits = string.match(id, "^Village_Lot(%d)$")
	local n = if digits then tonumber(digits) else nil
	if n == nil or not isInteger(n, 1, LOT_COUNT) then
		return nil
	end
	return n
end

-- Achat d'un lotissement. Refus dans l'ordre : "Invalid" (numéro), "Owned", "Locked" (village incomplet, ou lotissement
-- précédent manquant), "Funds". Renvoie (ok, refus, prix).
function VillageRules.CheckBuyLot(
	vg: number,
	vl: number,
	n: unknown,
	cents: unknown,
	openTier: number? -- test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre)
): (boolean, string?, number?)
	local spec = VillageRules.Lot(n)
	if spec == nil or not isInteger(vl, 0, VL_LIMIT - 1) then
		return false, "Invalid", nil
	end
	local lot = n :: number
	if not MultPrices.Sellable(`LOT:{lot}`, openTier) then
		return false, "Locked", nil
	end
	local price = VillageRules.LotPrice(lot) :: number -- DEC-172 / DEC-173 (lot 3)
	if hasBit(vl, lot) then
		return false, "Owned", price
	end
	if VillageRules.NextLot(vg, vl, openTier) ~= lot then
		return false, "Locked", price
	end
	if typeof(cents) ~= "number" or cents ~= cents or cents < price then
		return false, "Funds", price
	end
	return true, nil, price
end

-- Assainissement de `vl` au chargement : (vl, problèmes). `raw` nil : 0 sans problème. Illisible -> 0 ("type") ;
-- bits au-delà des lotissements de la Config écartés ("bits") ; lotissement sans le précédent, ou sans les 25 plaques
-- du village : GARDÉ et signalé ("orphan") ; jamais de remboursement.
function VillageRules.SanitizeLots(raw: unknown, vg: number): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	if not isInteger(raw, 0, 2 ^ 53 - 1) then
		table.insert(issues, "type")
		return 0, issues
	end
	local value = raw :: number
	if value >= VL_LIMIT then
		value = value % VL_LIMIT
		table.insert(issues, "bits")
	end
	local complete = VillageRules.VillageComplete(vg)
	local gap = false
	for n = 1, LOT_COUNT do
		if hasBit(value, n) then
			if gap or not complete then
				table.insert(issues, "orphan")
				break
			end
		else
			gap = true
		end
	end
	return value, issues
end

-- ===== Assainissement au chargement =====

-- (vg assaini, problèmes). `raw` nil (profil sans le champ) : 0 sans problème.
function VillageRules.Sanitize(raw: unknown): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	-- A2 (revue QA, VILLAGE.md §7) : seule une valeur ILLISIBLE (non-nombre, NaN, négative, non entière, ou >= 2^53,
	-- inexacte en double) remet à 0 ; un entier plus grand que le format garde ses 31 bits bas (bits 31 et plus écartés,
	-- problème "bits") : on ne retire jamais un achat.
	if not isInteger(raw, 0, 2 ^ 53 - 1) then
		table.insert(issues, "type")
		return 0, issues
	end
	local value0 = raw :: number
	if value0 > VG_MAX then
		value0 = value0 % (VG_MAX + 1)
		table.insert(issues, "bits")
	end
	local state = VillageRules.Decode(value0)
	if state.mask >= MASK_LIMIT then
		state.mask = state.mask % MASK_LIMIT
		if table.find(issues, "bits") == nil then
			table.insert(issues, "bits")
		end
	end
	for rank, building in EconomyVillage.TwoSiteBuildings do
		if hasBit(state.sitesB, rank) then
			local first = STEPS_OF[building][1]
			if first == nil or not hasBit(state.mask, first) then
				state.sitesB -= bit(rank)
				table.insert(issues, "site")
			end
		end
	end
	if state.mask > 0 and not state.open then
		state.open = true
		table.insert(issues, "intro")
	end
	local value = VillageRules.Encode(state)
	for index = 1, PLATE_COUNT do
		if hasBit(state.mask, index) and not VillageRules.PreviousOwned(value, index) then
			table.insert(issues, "orphan")
			break
		end
	end
	return value, issues
end

-- ===== Effets sur la station (§5) =====

local effectsCache: { [number]: Effects } = {}
local cacheSize = 0

-- Effets bruts des plaques possédées (sans l'arbre). Résultat partagé et gelé : ne pas le modifier.
function VillageRules.Effects(vg: number): Effects
	local key = if isInteger(vg, 0, VG_MAX) then vg else 0
	local cached = effectsCache[key]
	if cached then
		return cached
	end
	local mask = VillageRules.Decode(key).mask
	local arrivals, beauty, satisfaction, patience = 0, 0, 0, 0
	local shopByBuilding: { [string]: EconomyVillage.VillageShop } = {}
	for index, spec in PLATES do
		if hasBit(mask, index) then
			arrivals += spec.arrivalsPct or 0
			beauty += spec.beauty or 0
			satisfaction += spec.satisfaction or 0
			patience += spec.patienceSeconds or 0
			if spec.shop then
				shopByBuilding[spec.building] = spec.shop -- la dernière étape possédée remplace les précédentes
			end
		end
	end
	local shops: { ShopEffect } = {}
	for building, shop in shopByBuilding do
		table.insert(shops, {
			kind = EconomyVillage.ShopKindPrefix .. building,
			sharePoints = shop.sharePoints,
			priceCents = shop.priceCents,
		})
	end
	table.sort(shops, function(a, b)
		return a.kind < b.kind
	end)
	for _, shop in shops do
		table.freeze(shop)
	end
	local effects: Effects = table.freeze({
		arrivalsPct = arrivals,
		shops = table.freeze(shops),
		beauty = beauty,
		satisfaction = satisfaction,
		patienceSeconds = patience,
	})
	if cacheSize >= 256 then
		table.clear(effectsCache)
		cacheSize = 0
	end
	effectsCache[key] = effects
	cacheSize += 1
	return effects
end

-- BEAUTE v0.2 §3 (conseil du village) : beauté encore à gagner par les plaques du village NON achetées (0 : toutes).
function VillageRules.BeautyLeft(vg: number): number
	local key = if isInteger(vg, 0, VG_MAX) then vg else 0
	local mask = VillageRules.Decode(key).mask
	local left = 0
	for index, spec in PLATES do
		if not hasBit(mask, index) then
			left += spec.beauty or 0
		end
	end
	return left
end

-- Environnement lu par la simulation : % d'arrivées × (1 + arbre « arrivées du village », déjà plafonné) + lotissements
-- (`vl`, DEC-068), part des
-- commerces + arbre « part des boutiques du village » bornée à ShopShareMax, patience du poste de secours.
-- DEC-087 : `overrides` (VillageLevelRules.ShopOverrides : niveaux 2 et 3 des commerces) REMPLACE la part et le prix d'un
-- commerce construit AVANT l'arbre (la part de l'arbre s'ajoute ensuite, même plafond).
function VillageRules.Env(
	vg: number,
	treeArrivals: number?,
	treeShopShare: number?,
	vl: number?,
	overrides: { [string]: ShopEffect }?
): VillageEnv
	local effects = VillageRules.Effects(vg)
	local arrivalsBonus = math.max(0, if treeArrivals == treeArrivals then treeArrivals or 0 else 0)
	local shareBonus = math.max(0, if treeShopShare == treeShopShare then treeShopShare or 0 else 0)
	local shops: { ShopEffect } = {}
	for _, shop in effects.shops do
		local level = if overrides then overrides[shop.kind] else nil
		local base = level or shop
		table.insert(shops, {
			kind = shop.kind,
			sharePoints = math.clamp(base.sharePoints + shareBonus, 0, EconomyVillage.ShopShareMax),
			priceCents = base.priceCents,
		})
	end
	return {
		-- DEC-068 : les lotissements s'ajoutent APRÈS l'arbre (non multipliés par lui), +6 % au plus.
		arrivalsPct = effects.arrivalsPct * (1 + arrivalsBonus) + VillageRules.LotArrivalsPct(vl or 0),
		shops = shops,
		counterPatienceSeconds = effects.patienceSeconds,
		satisfaction = effects.satisfaction,
	}
end

-- Maisons endormies réveillées (§3.2 point 6) : min(12, plaques ÷ 2), sans sauvegarde.
function VillageRules.HousesAwake(vg: number): number
	return math.min(EconomyVillage.Houses, VillageRules.Count(vg) // EconomyVillage.HousesPerPlates)
end

-- ===== Petit train (§6, client seul) =====

-- Voitures derrière la locomotive : CarsBase, une de plus après `afterPlate` (horloge de la gare).
function VillageRules.TrainCars(vg: number, base: number, afterPlate: string): number
	return if VillageRules.HasId(vg, afterPlate) then base + 1 else base
end

-- Voyageurs qui descendent à un arrêt (CINEMATIQUES_VILLAGE C8) : AUCUN tant que la 1re étape de la gare n'est pas
-- possédée (le train ne s'arrête pas : TrainDistance sans `stopAt`) ; sinon min(maxCount, base + étapes de la gare).
function VillageRules.TravellersAtStop(vg: number, base: number, maxCount: number): number
	if not VillageRules.HasId(vg, "Station1") then
		return 0
	end
	return math.clamp(base + VillageRules.StepsOwned(vg, "Station"), 0, maxCount)
end

-- Distance parcourue (studs, >= 0) par la tête du train `t` secondes après son départ, le long d'un trajet de
-- `length` studs, avec un arrêt de motion.stopSeconds à `stopAt` studs du départ (nil : sans arrêt). Freinage et
-- accélération uniformes sur motion.brake studs autour de l'arrêt. Renvoie (distance, arrêté). Au-delà du trajet :
-- distance > length (le train est dans le tunnel d'arrivée).
function VillageRules.TrainDistance(t: number, length: number, stopAt: number?, motion: TrainMotion): (number, boolean)
	local v, b = motion.speed, motion.brake
	if t <= 0 then
		return 0, false
	end
	if stopAt == nil or stopAt < b or length - stopAt < b then
		return v * t, false
	end
	local cruiseA = (stopAt - b) / v
	if t <= cruiseA then
		return v * t, false
	end
	local brakeTime = 2 * b / v
	local a = v * v / (2 * b)
	t -= cruiseA
	if t <= brakeTime then
		return (stopAt - b) + v * t - a * t * t / 2, false
	end
	t -= brakeTime
	if t <= motion.stopSeconds then
		return stopAt, true
	end
	t -= motion.stopSeconds
	if t <= brakeTime then
		return stopAt + a * t * t / 2, false
	end
	t -= brakeTime
	return stopAt + b + v * t, false
end

-- Durée d'un passage complet (secondes), arrêt compris.
function VillageRules.TrainDuration(length: number, stopAt: number?, motion: TrainMotion): number
	local v, b = motion.speed, motion.brake
	if stopAt == nil or stopAt < b or length - stopAt < b then
		return length / v
	end
	return length / v + 2 * b / v + motion.stopSeconds
end

return table.freeze(VillageRules)
