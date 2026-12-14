--!strict
-- SummitRules : règles PURES du grand chalet du sommet (sauvegarde compacte `gc`, plaques visibles, achat, découverte, indice de Marcel, trajets, déplacement, soirée, avantages). Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/GRAND_CHALET.md v1.1 (§2, §4, §5, §7.2, §7.3) ; valeurs : Config/EconomySummit ; géométrie :
-- Config/Summit. Aucun service ni Instance : testé par tests/unit/Summit.spec.
--
-- Sauvegarde `gc` (un seul entier, 16 octets au pire en JSON) :
--   gc = blocs (bits 0 à 10, bit i-1 = bloc i de Config/EconomySummit.Blocks)
--      + site B (bit 11 ; 0 = Summit_A)
--      + site découvert (bit 12)
--      + jour UTC de la dernière soirée × 8 192 (bits 13 à 30)
--   Au plus 2^31 − 1 : entier exact en JSON et en `number`, jusqu'en l'an 2687.
-- Assainissement (Sanitize) : valeur non entière ou hors bornes -> 0 ; bits au-delà des blocs de la Config écartés ;
-- un bloc sans le bit « découvert » le force à 1 ; jour de soirée dans le futur -> 0 ; un bloc sans ses prérequis est
-- GARDÉ (on ne retire jamais un achat) et signalé ("orphan", anomalie summitOrphan) ; jamais de remboursement.

local EconomySummit = require(script.Parent.Parent.Config.EconomySummit)
local MultPrices = require(script.Parent.MultPrices)
local Summit = require(script.Parent.Parent.Config.Summit)

type BlockSpec = EconomySummit.SummitBlockSpec
type Perk = EconomySummit.SummitPerk

export type SummitState = {
	mask: number, -- blocs possédés (bits 0 à 10)
	siteB: boolean,
	discovered: boolean,
	partyDay: number, -- jour UTC (os.time() // 86 400) de la dernière soirée, 0 = jamais
}

export type PlateKind = "Spine" | "Annex"

-- Plaque visible : bloc (index de la Config), voie (gros œuvre / aménagement), site (1 = A, 2 = B), identifiant.
export type Plate = { index: number, block: BlockSpec, kind: PlateKind, site: number, padId: string }

export type SanitizeIssue = "type" | "bits" | "discovered" | "day" | "orphan"

-- Contrôle de découverte (valeurs du SERVEUR : distance mesurée sur le personnage, jamais envoyée par le client).
export type DiscoverInput = {
	trailOpen: boolean,
	discovered: boolean,
	ownValley: boolean,
	horizontal: number, -- studs, à plat, personnage -> pierre d'Émile
	vertical: number, -- studs, personnage - pierre (signé)
}

export type TravelInput = {
	ownValley: boolean,
	discovered: boolean,
	busy: boolean, -- dameuse en route ou personnage absent
	now: number, -- os.clock() du serveur
	lastAt: number?, -- os.clock() du dernier trajet de la session
	lockedUntil: number?, -- os.clock() de fin de la fenêtre d'une cinématique de palier (lot 2), nil : aucune
}

local BLOCK_COUNT = #EconomySummit.Blocks
local SITE_BIT = 2 ^ 11
local DISCOVERED_BIT = 2 ^ 12
local DAY_UNIT = 2 ^ 13
local DAY_MAX = 2 ^ 18 - 1
local GC_MAX = 2 ^ 31 - 1
local BLOCK_MASK = 2 ^ BLOCK_COUNT - 1
local SECONDS_PER_DAY = 86_400
local PAD_PREFIX = "Summit_"
local SITE_LETTERS = { "A", "B" }

local SummitRules = {}

SummitRules.GcMax = GC_MAX
SummitRules.BlockCount = BLOCK_COUNT
SummitRules.PadPrefix = PAD_PREFIX

local INDEX_OF: { [string]: number } = {}
for index, block in EconomySummit.Blocks do
	INDEX_OF[block.id] = index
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

-- ===== Codage de `gc` =====

function SummitRules.Decode(gc: number): SummitState
	local value = if isInteger(gc, 0, GC_MAX) then gc else 0
	return {
		mask = value % SITE_BIT,
		siteB = (value // SITE_BIT) % 2 == 1,
		discovered = (value // DISCOVERED_BIT) % 2 == 1,
		partyDay = value // DAY_UNIT,
	}
end

function SummitRules.Encode(state: SummitState): number
	local mask = if isInteger(state.mask, 0, SITE_BIT - 1) then state.mask else 0
	local day = if isInteger(state.partyDay, 0, DAY_MAX) then state.partyDay else 0
	return mask
		+ (if state.siteB then SITE_BIT else 0)
		+ (if state.discovered then DISCOVERED_BIT else 0)
		+ day * DAY_UNIT
end

function SummitRules.IndexOf(id: string): number?
	return INDEX_OF[id]
end

function SummitRules.Block(index: number): BlockSpec?
	return if isInteger(index, 1, BLOCK_COUNT) then EconomySummit.Blocks[index] else nil
end

function SummitRules.Has(gc: number, index: number): boolean
	return isInteger(index, 1, BLOCK_COUNT) and hasBit(SummitRules.Decode(gc).mask, index)
end

function SummitRules.HasId(gc: number, id: string): boolean
	local index = INDEX_OF[id]
	return index ~= nil and SummitRules.Has(gc, index)
end

function SummitRules.Count(gc: number): number
	local mask = SummitRules.Decode(gc).mask
	local count = 0
	for index = 1, BLOCK_COUNT do
		if hasBit(mask, index) then
			count += 1
		end
	end
	return count
end

function SummitRules.IsDiscovered(gc: number): boolean
	return SummitRules.Decode(gc).discovered
end

-- Site du chalet : 1 (Summit_A) ou 2 (Summit_B).
function SummitRules.Site(gc: number): number
	return if SummitRules.Decode(gc).siteB then 2 else 1
end

function SummitRules.PartyDay(gc: number): number
	return SummitRules.Decode(gc).partyDay
end

function SummitRules.WithBlock(gc: number, index: number): number
	local state = SummitRules.Decode(gc)
	if isInteger(index, 1, BLOCK_COUNT) and not hasBit(state.mask, index) then
		state.mask += bit(index)
	end
	return SummitRules.Encode(state)
end

function SummitRules.WithoutBlock(gc: number, index: number): number
	local state = SummitRules.Decode(gc)
	if isInteger(index, 1, BLOCK_COUNT) and hasBit(state.mask, index) then
		state.mask -= bit(index)
	end
	return SummitRules.Encode(state)
end

function SummitRules.WithSite(gc: number, site: number): number
	local state = SummitRules.Decode(gc)
	state.siteB = site == 2
	return SummitRules.Encode(state)
end

function SummitRules.WithDiscovered(gc: number): number
	local state = SummitRules.Decode(gc)
	state.discovered = true
	return SummitRules.Encode(state)
end

function SummitRules.WithPartyDay(gc: number, day: number): number
	local state = SummitRules.Decode(gc)
	state.partyDay = if isInteger(day, 0, DAY_MAX) then day else 0
	return SummitRules.Encode(state)
end

function SummitRules.UtcDay(now: number): number
	return math.floor(now / SECONDS_PER_DAY)
end

-- ===== Assainissement au chargement =====

-- (gc assaini, problèmes). `raw` nil (profil sans le champ) : 0 sans problème.
function SummitRules.Sanitize(raw: unknown, now: number): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	if not isInteger(raw, 0, GC_MAX) then
		table.insert(issues, "type")
		return 0, issues
	end
	local state = SummitRules.Decode(raw :: number)
	if state.mask > BLOCK_MASK then
		state.mask = state.mask % (BLOCK_MASK + 1)
		table.insert(issues, "bits")
	end
	if state.mask > 0 and not state.discovered then
		state.discovered = true
		table.insert(issues, "discovered")
	end
	if state.partyDay > SummitRules.UtcDay(now) + 1 then
		state.partyDay = 0
		table.insert(issues, "day")
	end
	for index, block in EconomySummit.Blocks do
		if hasBit(state.mask, index) then
			for _, required in block.requires do
				if not hasBit(state.mask, INDEX_OF[required]) then
					table.insert(issues, "orphan")
					break
				end
			end
		end
	end
	return SummitRules.Encode(state), issues
end

-- ===== Plaques =====

function SummitRules.RequiresMet(gc: number, index: number): boolean
	local block = SummitRules.Block(index)
	if block == nil then
		return false
	end
	local mask = SummitRules.Decode(gc).mask
	for _, required in block.requires do
		if not hasBit(mask, INDEX_OF[required]) then
			return false
		end
	end
	return true
end

function SummitRules.PadId(index: number, site: number): string
	local block = EconomySummit.Blocks[index]
	return `{PAD_PREFIX}{block.id}_{SITE_LETTERS[site] or "A"}`
end

function SummitRules.IsPadId(id: unknown): boolean
	return typeof(id) == "string" and string.sub(id, 1, #PAD_PREFIX) == PAD_PREFIX
end

-- (index du bloc, site) d'un identifiant de plaque « Summit_<bloc>_<A|B> » ; nil si mal formé ou bloc inconnu.
function SummitRules.ParsePadId(id: unknown): (number?, number?)
	if typeof(id) ~= "string" or #id > 32 then
		return nil, nil
	end
	local blockId, letter = string.match(id, "^Summit_(%a%w*)_([AB])$")
	if blockId == nil or letter == nil then
		return nil, nil
	end
	local index = INDEX_OF[blockId]
	if index == nil then
		return nil, nil
	end
	return index, if letter == "B" then 2 else 1
end

local function plate(index: number, kind: PlateKind, site: number): Plate
	return {
		index = index,
		block = EconomySummit.Blocks[index],
		kind = kind,
		site = site,
		padId = SummitRules.PadId(index, site),
	}
end

-- Plaques visibles (spec §4.1) : rien avant la découverte ; avant le 1er bloc, la fondation sur CHAQUE emplacement ;
-- ensuite, au plus 2 : le prochain bloc du gros œuvre (ordre de la Config) et l'aménagement ouvert le moins cher.
-- `openTier` : test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre).
function SummitRules.Visible(gc: number, openTier: number?): { Plate }
	local state = SummitRules.Decode(gc)
	local list: { Plate } = {}
	if not state.discovered then
		return list
	end
	if state.mask == 0 then
		if MultPrices.Sellable(`GC:{EconomySummit.Blocks[1].id}`, openTier) then
			for site = 1, #Summit.Sites do
				table.insert(list, plate(1, "Spine", site))
			end
		end
		return list
	end
	local site = if state.siteB then 2 else 1
	local spine: number? = nil
	local annex: number? = nil
	for index, block in EconomySummit.Blocks do
		if
			not hasBit(state.mask, index)
			and SummitRules.RequiresMet(gc, index)
			and MultPrices.Sellable(`GC:{block.id}`, openTier)
		then
			if block.spine then
				if spine == nil then
					spine = index
				end
			elseif annex == nil or block.price < EconomySummit.Blocks[annex].price then
				annex = index
			end
		end
	end
	if spine then
		table.insert(list, plate(spine, "Spine", site))
	end
	if annex and #list < EconomySummit.MaxVisiblePlates then
		table.insert(list, plate(annex, "Annex", site))
	end
	return list
end

-- DEC-172 / DEC-173 (lot 3) : prix d'achat du bloc `index` (« GC:<bloc> » de l'échelle drapeau allumé, sinon la
-- Config). Le choix de l'aménagement visible (Visible) garde l'ordre des prix de la Config.
function SummitRules.BlockPrice(index: number): number
	local block = EconomySummit.Blocks[index]
	return MultPrices.PriceOr(`GC:{block.id}`, block.price)
end

-- Plaque la moins chère parmi les visibles (ligne d'objectif du HUD), nil si aucune.
function SummitRules.Cheapest(gc: number, openTier: number?): Plate?
	local best: Plate? = nil
	for _, entry in SummitRules.Visible(gc, openTier) do
		if best == nil or SummitRules.BlockPrice(entry.index) < SummitRules.BlockPrice(best.index) then
			best = entry
		end
	end
	return best
end

-- Achat d'un bloc (spec §4.2, §7.3). `site` n'est lu que pour la fondation (choix de l'emplacement) ; ensuite, le site
-- du chalet. Refus dans l'ordre : "Invalid" (bloc ou site), "Locked" (site non découvert), "Owned", "Locked"
-- (prérequis ou plaque non visible), "Funds". Renvoie (ok, refus, prix, site retenu).
function SummitRules.CheckBuy(
	gc: number,
	index: unknown,
	site: unknown,
	cents: number,
	openTier: number? -- test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre)
): (boolean, string?, number?, number?)
	if not isInteger(index, 1, BLOCK_COUNT) then
		return false, "Invalid", nil, nil
	end
	local i = index :: number
	if not MultPrices.Sellable(`GC:{EconomySummit.Blocks[i].id}`, openTier) then
		return false, "Locked", nil, nil
	end
	local price = SummitRules.BlockPrice(i) -- DEC-172 / DEC-173 (lot 3)
	local state = SummitRules.Decode(gc)
	if not state.discovered then
		return false, "Locked", price, nil
	end
	if hasBit(state.mask, i) then
		return false, "Owned", price, nil
	end
	if not SummitRules.RequiresMet(gc, i) then
		return false, "Locked", price, nil
	end
	local chosen: number
	if state.mask == 0 then
		if not isInteger(site, 1, #Summit.Sites) then
			return false, "Invalid", price, nil
		end
		chosen = site :: number
	else
		chosen = if state.siteB then 2 else 1
	end
	local shown = false
	for _, entry in SummitRules.Visible(gc, openTier) do
		if entry.index == i and entry.site == chosen then
			shown = true
		end
	end
	if not shown then
		return false, "Locked", price, nil
	end
	if typeof(cents) ~= "number" or cents < price then
		return false, "Funds", price, chosen
	end
	return true, nil, price, chosen
end

-- ===== Découverte et indice de Marcel =====

-- Sentier ouvert : sections réparées du télésiège d'Émile (pastilles de la ligne Config GateLine).
function SummitRules.TrailOpen(sections: number?): boolean
	return typeof(sections) == "number" and sections >= EconomySummit.GateSections
end

-- Découverte : sentier ouvert, pas déjà découvert, DANS SA vallée, à DiscoverRadiusStuds à plat de la pierre et à
-- DiscoverHeightStuds en hauteur (spec §2.2 point 3 : aucun bouton).
function SummitRules.CanDiscover(input: DiscoverInput): boolean
	return input.trailOpen
		and not input.discovered
		and input.ownValley
		and input.horizontal == input.horizontal
		and input.horizontal <= EconomySummit.DiscoverRadiusStuds
		and math.abs(input.vertical) <= EconomySummit.DiscoverHeightStuds
end

-- Réplique de Marcel (spec §2.3) : une fois, `openSeconds` de jeu (session) sentier ouvert sans découverte.
function SummitRules.HintDue(openSeconds: number, discovered: boolean, hinted: boolean): boolean
	return not discovered and not hinted and openSeconds >= EconomySummit.HintAfterSeconds
end

-- ===== Trajets, déplacement, soirée =====

function SummitRules.CheckTravel(input: TravelInput): (boolean, string?)
	if not input.ownValley then
		return false, "NotOwner"
	end
	if not input.discovered then
		return false, "Locked"
	end
	if input.busy or SummitRules.CinematicLocked(input.now, input.lockedUntil) then
		return false, "Busy"
	end
	local last = input.lastAt
	if last ~= nil and input.now - last < EconomySummit.TravelCooldownSeconds then
		return false, "Busy"
	end
	return true, nil
end

-- « Déplacer » (spec §4.1) : au moins un bloc, autre site, gratuit.
function SummitRules.CheckMove(gc: number, site: unknown): (boolean, string?)
	if not isInteger(site, 1, #Summit.Sites) then
		return false, "Invalid"
	end
	if SummitRules.Count(gc) == 0 then
		return false, "Locked"
	end
	if SummitRules.Site(gc) == site then
		return false, "Invalid"
	end
	return true, nil
end

-- Soirée au salon (spec §5.1) : bloc du salon possédé, personnage dans le salon, une par jour UTC.
function SummitRules.CheckParty(gc: number, today: number, inLounge: boolean): (boolean, string?)
	if not SummitRules.HasPerk(gc, "Party") then
		return false, "Locked"
	end
	if not inLounge then
		return false, "TooFar"
	end
	if SummitRules.PartyDay(gc) == today then
		return false, "Owned"
	end
	return true, nil
end

-- Réputation après une soirée : + bonus, plafonnée (jamais au-dessus du plafond, jamais en baisse).
function SummitRules.PartyReputation(current: number): number
	local party = EconomySummit.Party
	if current ~= current then
		return current
	end
	return math.max(current, math.min(party.ReputationCap, current + party.ReputationBonus))
end

-- ===== Avantages =====

function SummitRules.HasPerk(gc: number, perk: Perk): boolean
	for index, block in EconomySummit.Blocks do
		if block.perk == perk then
			return SummitRules.Has(gc, index)
		end
	end
	return false
end

-- Point d'apparition « Sommet » permis (bloc du rez, porte ouverte).
function SummitRules.SpawnAllowed(gc: number): boolean
	return SummitRules.IsDiscovered(gc) and SummitRules.HasPerk(gc, "Spawn")
end

-- Chalet achevé (bloc « Complete » : baie et lumières).
function SummitRules.IsComplete(gc: number): boolean
	return SummitRules.HasPerk(gc, "Complete")
end

-- Échafaudages et tas visibles : dès le 1er bloc, jusqu'au bloc qui achève le chalet (quel que soit l'ordre des
-- aménagements).
function SummitRules.TemporariesVisible(gc: number): boolean
	return SummitRules.Count(gc) > 0 and not SummitRules.IsComplete(gc)
end

-- Plafond de l'absence comptée hors ligne (spec §5.1) : `base` (EconomyAlpha.Offline.MaxSeconds), + 30 min avec le
-- chalet achevé. Lu par OfflineService (lot V1-1, DEC-066) au chargement, sur le `gc` du profil.
function SummitRules.OfflineMaxSeconds(gc: number, base: number): number
	return base + (if SummitRules.IsComplete(gc) then EconomySummit.OfflineExtraSeconds else 0)
end

-- ===== Lot 2 : cinématiques de palier, suite VIP, longue-vue, guidage =====

-- Vrai pendant la fenêtre d'une cinématique de palier (horloge du serveur, `lockedUntil` nil : aucune fenêtre).
function SummitRules.CinematicLocked(now: number, lockedUntil: number?): boolean
	return typeof(lockedUntil) == "number" and lockedUntil == lockedUntil and now < lockedUntil
end

-- Le passage `before` -> `after` découvre le site (cinématique « SummitDiscovery »).
function SummitRules.DiscoveredBy(before: number, after: number): boolean
	return SummitRules.IsDiscovered(after) and not SummitRules.IsDiscovered(before)
end

-- Le passage `before` -> `after` achève le chalet (cinématique « SummitComplete »).
function SummitRules.CompletedBy(before: number, after: number): boolean
	return SummitRules.IsComplete(after) and not SummitRules.IsComplete(before)
end

-- Suite VIP : compteur de secondes de station OUVERTE (session). Renvoie (nouveau compteur, hôte dû). Station fermée :
-- le compteur ne bouge pas (D11 : rien sans station ouverte). Au seuil, le compteur repart de 0 (spec §7.3).
function SummitRules.VipStep(seconds: number, open: boolean, dt: number): (number, boolean)
	local current = if typeof(seconds) == "number" and seconds == seconds and seconds >= 0 then seconds else 0
	if not open or typeof(dt) ~= "number" or dt ~= dt or dt <= 0 then
		return current, false
	end
	current += math.min(dt, 60) -- un trou de la boucle serveur ne paie jamais plus d'une minute d'un coup
	if current >= EconomySummit.Vip.EverySeconds then
		return 0, true
	end
	return current, false
end

-- Relevés du revenu (centimes par minute, attribut serveur IncomePerMinute) : ajoute `value` (NaN, négatif -> 0,
-- arrondi à l'entier inférieur) et garde les RefSamples derniers. Renvoie une NOUVELLE liste.
function SummitRules.PushSample(samples: { number }, value: number): { number }
	local out = table.clone(samples)
	local clean = if typeof(value) == "number"
			and value == value
			and value > 0
			and value < math.huge
		then math.floor(value)
		else 0
	table.insert(out, clean)
	while #out > EconomySummit.Vip.RefSamples do
		table.remove(out, 1)
	end
	return out
end

-- Paiement d'un hôte VIP (centimes) : RefMinutes × moyenne des relevés, revenu de référence borné par `capPerMinute`
-- (Limits.MaxOfflineRefCents, même garde-fou que le hors-ligne). Aucun relevé : 0.
function SummitRules.VipPayout(samples: { number }, capPerMinute: number): number
	if #samples == 0 then
		return 0
	end
	local total = 0
	for _, value in samples do
		total += value
	end
	local reference = math.min(total / #samples, math.max(0, capPerMinute))
	return math.max(0, math.floor(reference * EconomySummit.Vip.RefMinutes))
end

-- Longue-vue : bloc de la terrasse possédé et personnage à ReachStuds (à plat) de la longue-vue.
function SummitRules.SpyglassAllowed(gc: number, flatDistance: number): boolean
	return SummitRules.HasPerk(gc, "Spyglass")
		and typeof(flatDistance) == "number"
		and flatDistance == flatDistance
		and flatDistance <= EconomySummit.Spyglass.ReachStuds
end

-- Angle de vue (degrés) d'un zoom ×`zoom` à partir de `fov` : tan(fov' / 2) = tan(fov / 2) / zoom.
function SummitRules.ZoomFov(fov: number, zoom: number): number
	if not (zoom >= 1) or not (fov > 0 and fov < 180) then
		return fov
	end
	return math.deg(2 * math.atan(math.tan(math.rad(fov) / 2) / zoom))
end

-- Survol automatique de la longue-vue : lacet (degrés) au temps `t` (s), aller-retour doux de ±YawSpan / 2.
function SummitRules.SpyglassYaw(t: number): number
	local spyglass = EconomySummit.Spyglass
	if typeof(t) ~= "number" or t ~= t or spyglass.SweepSeconds <= 0 then
		return 0
	end
	return spyglass.YawSpan / 2 * math.sin(2 * math.pi * t / spyglass.SweepSeconds)
end

-- Guidage (PadGuide, ui-ux) : une plaque du sommet n'est montrée (empreintes, flèche, « prochain achat ») qu'après la
-- découverte ET quand le personnage est à GuideRadiusStuds à plat d'elle ; les autres plaques ne changent pas.
function SummitRules.GuideAllowed(padId: unknown, discovered: boolean, flatDistance: number): boolean
	if not SummitRules.IsPadId(padId) then
		return true
	end
	return discovered == true
		and typeof(flatDistance) == "number"
		and flatDistance == flatDistance
		and flatDistance <= Summit.GuideRadiusStuds
end

return table.freeze(SummitRules)
