--!strict
-- ChestRules : tirage d'un coffre de collection (rareté avec garantie, objet, givré, diamant givré, objet secret, étoiles des doublons, éclats), chances affichées = chances tirées, coffre de glace et offre du jour (DEC-097 points 21 et 22 ; ECONOMIE_BOUTIQUE_V2 §2.3, §2.4, §17.6, §17.7, §17.13). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance, aucune horloge. Le hasard vient d'un Random fourni par le SERVEUR
-- (jamais du client) ; les tests injectent un Random à graine fixe.
--
-- Règles :
-- - ChestRules.Odds construit LA table de chances d'une ouverture (pitié appliquée, neige de la boule, secrets restants).
--   ChestRules.Draw tire AVEC cette même table : ce que l'écran affiche avant l'ouverture est exactement ce qui est tiré.
-- - Ordre du tirage (comme economy_chest_v6_sim.py) : rareté, objet (uniforme dans la rareté, ordre de la Config),
--   diamant givré (rang >= DiamondMinRarity, 1 sur DiamondOneIn), sinon givré (1 sur FrostOneIn), puis objet secret EN
--   PLUS de l'objet (1 sur SecretOneIn[genre], parmi les secrets non possédés).
-- - Doublon : une étoile (jusqu'à StarMax) ET ses éclats (DuplicateShards) ; au-delà, les éclats seulement. Givré sur
--   un objet déjà givré : doublon normal. Diamant déjà possédé sur cet objet : DiamondOwnedShards éclats à la place.
--   Une étoile ne change jamais une capacité.
-- - Draw ne modifie RIEN : il rend un ChestDraw ; Apply écrit sur une COPIE de la collection, après le débit (achat) ou
--   le retrait du stock (coffre gagné). Un diamant appliqué porte le numéro 0 (« n° en attente ») : le numéro est
--   attribué ensuite par SerialService (compteur global, UpdateAsync).
-- - Coffre de glace : sans pitié (nextPity inchangé), sans objet secret. Plancher (DEC-119) : "Epic" -> IceChestEpicOdds
--   (2e cadeau du jour), "Legendary" (ou `ice = true` sans plancher) -> IceChestOdds (clé de glace).
-- - Limited de coffre (DEC-106, CHANCES_PAR_OBJET §2.1, §7) : chaque Limited NON possédé de
--   Config/EconomyShop.ChestLimitedIds sort à 1 sur ChestLimitedOneIn[genre] (lignes disjointes, un seul tirage
--   uniforme AVANT la rareté) ; les raretés se partagent le reste. Liste vide au lancement : aucun tirage de plus (le
--   hasard consommé est celui d'avant). Garde-fou (§7) : Apply d'un Limited DÉJÀ possédé -> LimitedOwnedShards éclats,
--   aucun 2e exemplaire ni numéro, anomalie "LimitedOwned" renvoyée à l'appelant (journal).
-- - Prix (COFFRES_V7 §21.3) : ChestRules.PriceCents(genre, palier) : courbe B allumée -> sig2(ShopMinutes × début du
--   palier) (RenownRules.ShopPriceCents) ; éteinte -> prix de Config/EconomyShop.Chests (inchangés).
-- - DEC-156 (liste de lancement) : les objets tirables de chaque rareté viennent de Utilities/LaunchPool (Config/Catalog
--   .LaunchPool quand Features.LaunchPool est allumé ; jamais les objets offerts, Catalog.GiftIds). n(r) est donc compté
--   DANS le pool : la même table sert à l'écran des chances (ChestOddsRules) et au tirage.
-- - DEC-156 (premiers coffres sans doublon, COLLECTION_LANCEMENT §7) : `noDuplicate` (coffre de Marcel, coffres de
--   glace des 2e et 3e cadeaux) : chaque rareté tire SEULEMENT parmi ses objets non possédés (odds.pools) ; une rareté
--   sans objet neuf est retirée de la table (les autres se partagent son poids). Tout possédé dans toutes les raretés
--   du coffre : tirage normal (un doublon vaut mieux qu'un coffre vide).

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Limits = require(script.Parent.Parent.Config.Limits)
local EconomyRenown = require(script.Parent.Parent.Config.EconomyRenown)
local LaunchPool = require(script.Parent.LaunchPool)
local Rarities = require(script.Parent.Parent.Config.Rarities)
local RenownRules = require(script.Parent.RenownRules)

type ChestKind = Chest.ChestKind
type ChestDraw = Chest.ChestDraw
type DrawState = Chest.DrawState
type OpenOdds = Chest.OpenOdds

export type OddsContext = {
	pity: { number }, -- champ `chestPity` complet (tous les genres)
	globe: boolean, -- neige de la boule à neige du propriétaire en cours (givré x2)
	secretsOwned: { [string]: boolean }, -- objets secrets déjà possédés
	ice: boolean?, -- coffre de glace
	iceFloor: string?, -- DEC-119 : plancher du coffre de glace ("Epic" | "Legendary") ; implique ice
	luck: Chest.LuckInput?, -- v7 : aurore, chocolat, soir (absent = aucun)
	-- Limited de coffre candidats (TESTS seulement : remplace Config/EconomyShop.ChestLimitedIds) ; les possédés
	-- (secretsOwned, qui est la liste `owned` complète) sont retirés.
	limitedPool: { string }?,
	-- DEC-156 : premiers coffres sans doublon (coffre de Marcel, 2e et 3e cadeaux) ; les possédés = secretsOwned.
	noDuplicate: boolean?,
	-- DEC-189 : palier de la vallée du joueur (RenownTier.TierOf) ; chances du coffre unique. Absent = palier 0.
	tier: number?,
}

local PPM = 1_000_000
local LIMITED = "Limited"

local ChestRules = {}

local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

-- Objets tirables par rareté (Config/EconomyShop.Items filtré par Utilities/LaunchPool, ordre de la Config), calculés
-- une fois.
local function buildPools(items: { Chest.CatalogItem }): { [string]: { string } }
	local pools: { [string]: { string } } = {}
	for _, entry in LaunchPool.Drawable(items) do
		local pool = pools[entry.rarity]
		if pool == nil then
			pool = {}
			pools[entry.rarity] = pool
		end
		table.insert(pool, entry.id)
	end
	return pools
end
local POOLS = buildPools(EconomyShop.Items)
local RARITY_OF: { [string]: string } = {}
for _, entry in EconomyShop.Items do
	RARITY_OF[entry.id] = entry.rarity
end

-- Rang d'une rareté (1 = Commun), 0 si inconnue.
function ChestRules.Rank(rarity: string): number
	return RANK[rarity] or 0
end

-- Fiche de Config d'un genre de coffre.
function ChestRules.Spec(kind: ChestKind): Chest.ChestSpec?
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

-- Premier indice (1-based) et nombre de compteurs de pitié du genre dans le champ `chestPity`.
function ChestRules.PityRange(kind: ChestKind): (number, number)
	local start = 1
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return start, #spec.pity
		end
		start += #spec.pity
	end
	return start, 0
end

-- Objets secrets non possédés (ordre de Config/Catalog.Secrets).
function ChestRules.SecretsLeft(owned: { [string]: boolean }): { string }
	local left: { string } = {}
	for _, entry in Catalog.Secrets do
		if not owned[entry.id] then
			table.insert(left, entry.id)
		end
	end
	return left
end

-- DEC-189 : chances du coffre unique au palier `tier` (sur 10 000) : interpolation linéaire entière de
-- SingleChest.FirstOdds (palier 0) à LastOdds (palier LastTier et au-delà) ; l'arrondi est repris par le Commun pour
-- que le total reste exactement celui de FirstOdds. Palier invalide = palier 0.
function ChestRules.TierOdds(tier: number?): Chest.ChestOdds
	local single = EconomyShop.SingleChest
	local last = single.LastTier
	local t = if typeof(tier) == "number" and tier == tier and tier > 0 then math.min(math.floor(tier), last) else 0
	local first = single.FirstOdds :: { [string]: number }
	local final = single.LastOdds :: { [string]: number }
	local out: { [string]: number } = {}
	local total, firstTotal = 0, 0
	for _, rarity in Rarities.List do
		local a = first[rarity.id] or 0
		local b = final[rarity.id] or 0
		firstTotal += a
		if rarity.id ~= "Common" then
			local w = a + math.floor((b - a) * t / last + 0.5)
			if w > 0 then
				out[rarity.id] = w
				total += w
			end
		end
	end
	out.Common = math.max(firstTotal - total, 0)
	return out :: any
end

-- LA table de chances d'une ouverture (affichée avant l'ouverture ET utilisée par Draw).
function ChestRules.Odds(kind: ChestKind, context: OddsContext): OpenOdds?
	local spec = ChestRules.Spec(kind)
	if spec == nil then
		return nil
	end
	local surprises = EconomyShop.Surprises
	local iceFloor = context.iceFloor
	local ice = context.ice == true or iceFloor ~= nil
	local weights: { [string]: number }
	if ice then
		local iceWeights = ChestRules.IceWeights(iceFloor)
		if iceWeights == nil then
			return nil
		end
		weights = iceWeights
	elseif kind == EconomyShop.SingleChest.Kind then
		weights = ChestRules.TierOdds(context.tier) :: any
	else
		weights = spec.odds :: any
	end
	-- Garantie : la règle la plus haute dont le compteur atteint nth - 1 impose sa rareté ou mieux.
	local floor: string? = nil
	if not ice then
		local start = ChestRules.PityRange(kind)
		for index = #spec.pity, 1, -1 do
			local rule = spec.pity[index]
			local counter = context.pity[start + index - 1] or 0
			if counter >= rule.nth - 1 then
				floor = rule.floor
				break
			end
		end
	end
	local floorRank = if floor then RANK[floor] else 0
	local pools = if context.noDuplicate == true
		then ChestRules.UnownedPools(weights, floorRank, context.secretsOwned)
		else nil
	local lines: { Chest.OddsLine } = {}
	local total = 0
	for _, rarity in Rarities.List do
		local weight = weights[rarity.id] or 0
		local pool = if pools then pools[rarity.id] else POOLS[rarity.id]
		if weight > 0 and RANK[rarity.id] >= floorRank and pool ~= nil then
			table.insert(lines, { rarity = rarity.id, weight = weight })
			total += weight
		end
	end
	local limitedOneIn = ChestRules.LimitedOneIn(kind, ice)
	local limiteds = if limitedOneIn > 0 then ChestRules.LimitedsLeft(context.secretsOwned, context.limitedPool) else {}
	if #limiteds >= limitedOneIn then
		limiteds = {} -- garde-fou de format (Config incohérente : LiveChecks la refuse)
	end
	local secretOneIn = 0
	if not ice and #ChestRules.SecretsLeft(context.secretsOwned) > 0 then
		secretOneIn = surprises.SecretOneIn[kind] or 0
	end
	local luckFrost, luckDiamond = ChestRules.LuckMultipliers(context.globe, context.luck)
	local frostPpm = math.floor(PPM / surprises.FrostOneIn * luckFrost + 0.5)
	local diamondPpm = math.floor(PPM / surprises.DiamondOneIn * luckDiamond + 0.5)
	return {
		kind = kind,
		ice = ice,
		rarities = lines,
		total = total,
		pityFloor = floor,
		frostOneIn = math.floor(PPM / frostPpm + 0.5),
		diamondOneIn = math.floor(PPM / diamondPpm + 0.5),
		diamondMinRank = RANK[surprises.DiamondMinRarity],
		secretOneIn = secretOneIn,
		frostPpm = frostPpm,
		diamondPpm = diamondPpm,
		luckFrost = luckFrost,
		luckDiamond = luckDiamond,
		iceFloor = if ice then (iceFloor or "Legendary") else nil,
		limiteds = limiteds,
		limitedOneIn = if #limiteds > 0 then limitedOneIn else 0,
		noDuplicate = if pools then true else nil,
		pools = pools,
	}
end

-- DEC-156 (premiers coffres sans doublon) : objets NON possédés de chaque rareté tirable (poids > 0, au plancher ou
-- au-dessus). nil si AUCUNE rareté n'a d'objet neuf : le coffre tire alors normalement (doublon plutôt que rien).
function ChestRules.UnownedPools(
	weights: { [string]: number },
	floorRank: number,
	owned: { [string]: boolean }
): { [string]: { string } }?
	local out: { [string]: { string } } = {}
	local any = false
	for _, rarity in Rarities.List do
		local pool = POOLS[rarity.id]
		if pool ~= nil and (weights[rarity.id] or 0) > 0 and RANK[rarity.id] >= floorRank then
			local left: { string } = {}
			for _, id in pool do
				if not owned[id] then
					table.insert(left, id)
				end
			end
			if #left > 0 then
				out[rarity.id] = left
				any = true
			end
		end
	end
	return if any then out else nil
end

-- Objets tirables d'une rareté À CETTE ouverture (pools sans doublon, sinon le pool de la rareté).
function ChestRules.PoolFor(odds: OpenOdds, rarity: string): { string }?
	local pools = odds.pools
	if pools ~= nil then
		return pools[rarity]
	end
	return POOLS[rarity]
end

-- DEC-119 : chances du coffre de glace de plancher `floor` ("Epic" : IceChestEpicOdds ; "Legendary" ou nil :
-- IceChestOdds). nil pour un autre plancher.
function ChestRules.IceWeights(floor: string?): { [string]: number }?
	if floor == nil or floor == "Legendary" then
		return EconomyShop.IceChestOdds :: any
	elseif floor == "Epic" then
		return EconomyShop.IceChestEpicOdds :: any
	end
	return nil
end

-- « 1 sur N » d'un Limited de coffre pour ce genre (coffres de glace : N du coffre de l'aurore). 0 si inconnu.
function ChestRules.LimitedOneIn(kind: ChestKind, ice: boolean): number
	local byKind = EconomyShop.ChestLimitedOneIn :: { [string]: number }
	local value = byKind[if ice then "Glow" else kind]
	return if typeof(value) == "number" and value >= 1 then math.floor(value) else 0
end

-- Limited de coffre tirables (non possédés, ordre de la Config ; `pool` remplace la Config dans les tests).
function ChestRules.LimitedsLeft(owned: { [string]: boolean }, pool: { string }?): { string }
	local left: { string } = {}
	for _, id in pool or EconomyShop.ChestLimitedIds do
		if not owned[id] then
			table.insert(left, id)
		end
	end
	return left
end

-- Objets tirables d'une rareté (ordre de la Config ; nil si aucun). Lecture seule.
function ChestRules.Pool(rarity: string): { string }?
	return POOLS[rarity]
end

-- Audit du 17/12 (point A) : recette (centimes / min) qui sert au prix d'un coffre = la plus grande des deux :
-- recette en direct (`live`, nil juste après une reconnexion ou station à l'arrêt) et référence sauvegardée par le
-- serveur (`savedRef` : away.refCents). Avant, une recette en direct absente donnait le prix minimum (500 €) à un
-- joueur riche qui revenait. nil : aucune des deux n'est lisible (joueur neuf : prix de la Config).
function ChestRules.PriceIncome(live: unknown, savedRef: unknown): number?
	local function valid(value: unknown): number
		return if typeof(value) == "number"
				and value == value
				and value > 0
				and value < math.huge
			then value :: number
			else 0
	end
	local best = math.max(valid(live), valid(savedRef))
	return if best > 0 then math.min(best, 2 ^ 53 - 1) else nil
end

-- Prix d'un coffre en euros du jeu (centimes) pour un joueur au palier de renommée `tier` (COFFRES_V7 §21.3). Courbe B
-- éteinte : prix de la Config (palier 0, inchangés) ; allumée : sig2(ShopMinutes.Chests[genre] × refStartCents du
-- palier). nil si le genre est inconnu.
function ChestRules.PriceCents(kind: ChestKind, tier: number, incomePerMinute: number?): number?
	local spec = ChestRules.Spec(kind)
	if spec == nil then
		return nil
	end
	local minutes = (EconomyRenown.ShopMinutes.Chests :: { [string]: number })[kind]
	local validMinutes = typeof(minutes) == "number" and minutes == minutes and minutes > 0
	local base = if RenownRules.Enabled and validMinutes then RenownRules.ShopPriceCents(minutes, tier) else spec.price
	-- 15/12 (Play du créateur : coffre à 50 K € avec 20 Md € en poche) : jamais moins que ses minutes de VRAIE
	-- recette (`incomePerMinute`, multiplicateur compris), même courbe B éteinte.
	if
		validMinutes
		and typeof(incomePerMinute) == "number"
		and incomePerMinute == incomePerMinute
		and incomePerMinute > 0
	then
		local raw = minutes * incomePerMinute
		local magnitude = 10 ^ (math.floor(math.log10(raw)) - 1)
		local rounded = math.floor(math.floor(raw / magnitude + 0.5) * magnitude + 0.5)
		base = math.max(base, math.min(rounded, 2 ^ 53 - 1))
	end
	return base
end

-- v7 (COFFRES_V7 §5.1, SOIREES §4.1) : multiplicateurs (givré, diamant) de la chance de variantes. Sources ADDITIONNÉES
-- en %, puis plafond Surprises.VariantLuckCap (×2,25) :
--   givré   = max(aurore, boule à neige) + chocolat × tasses + soir ;
--   diamant = aurore + chocolat × tasses + soir (la boule à neige ne touche que le givré).
-- Entrées invalides bornées (tasses 0..CocoaMaxCups, soir 0..100 %). Les objets secrets ne sont jamais touchés.
function ChestRules.LuckMultipliers(globe: boolean, luck: Chest.LuckInput?): (number, number)
	local s = EconomyShop.Surprises
	local aurora = luck ~= nil and luck.aurora == true
	local rawCups = if luck then luck.cocoaCups else 0
	local cups = if typeof(rawCups) == "number" and rawCups == rawCups
		then math.clamp(math.floor(rawCups), 0, s.CocoaMaxCups)
		else 0
	local rawEvening = if luck then luck.eveningPct else 0
	local evening = if typeof(rawEvening) == "number" and rawEvening == rawEvening
		then math.clamp(rawEvening, 0, 100)
		else 0
	local auroraFrost = if aurora then (s.AuroraFrostMult - 1) * 100 else 0
	local globeFrost = if globe then (s.GlobeFrostMult - 1) * 100 else 0
	local common = cups * s.CocoaPct + evening
	local frost = math.max(auroraFrost, globeFrost) + common
	local diamond = (if aurora then (s.AuroraDiamondMult - 1) * 100 else 0) + common
	return math.min(1 + frost / 100, s.VariantLuckCap), math.min(1 + diamond / 100, s.VariantLuckCap)
end

-- Pourcentage affiché d'une ligne de rareté (0..100), à partir de la même table.
function ChestRules.Percent(odds: OpenOdds, rarity: string): number
	if odds.total <= 0 then
		return 0
	end
	for _, line in odds.rarities do
		if line.rarity == rarity then
			return 100 * line.weight / odds.total
		end
	end
	return 0
end

-- Rareté tirée dans la table (NextInteger sur le total, lignes dans l'ordre de Config/Rarities).
local function pickRarity(odds: OpenOdds, rng: Random): string?
	if odds.total <= 0 then
		return nil
	end
	local roll = rng:NextInteger(1, odds.total)
	for _, line in odds.rarities do
		if roll <= line.weight then
			return line.rarity
		end
		roll -= line.weight
	end
	return nil
end

-- Version de l'objet (diamant d'abord si le rang le permet, sinon givré), tirée avec la table (v7 : chances exactes en
-- millionièmes, chance de variantes comprise).
function ChestRules.RollVariant(odds: OpenOdds, rarity: string, rng: Random): Chest.Variant
	if (RANK[rarity] or 0) >= odds.diamondMinRank and rng:NextInteger(1, PPM) <= odds.diamondPpm then
		return "DiamondFrost"
	end
	if rng:NextInteger(1, PPM) <= odds.frostPpm then
		return "Frost"
	end
	return "Normal"
end

-- Vraie chance d'un objet EXACT, « 1 sur N » (décision du créateur du 17/12 : de vrais chiffres partout, énormes parce
-- qu'ils visent l'objet exact). UNE fonction pour le serveur (résultat d'ouverture, compteur de l'arène) ET pour la
-- fenêtre « ? » (ChestOddsRules.View) : les deux ne peuvent pas diverger. Calculée sur LA table du tirage (`odds` :
-- garantie, palier, glace, sans doublon, chance de variantes déjà appliqués) :
--   objet de rareté r : (1 - m / L) × w(r) / Σw × 1 / n(r)   (m Limited restants sur 1 sur L ; n(r) : objets tirables)
--   Limited : 1 / L
--   × variante : "Frost" (1 - d) × f, d = chance du diamant si le rang le permet ; "DiamondFrost" d (rang >= minimum) ;
--   "Normal" ou absent : 1 (chance de l'objet, toutes versions). Potion et Limited : jamais de variante (nil).
-- `item` (facultatif) : une potion n'a ni givré ni diamant. nil : rareté absente de la table, ou variante impossible.
-- Arrondi à l'entier le plus proche (au moins 1).
function ChestRules.ItemOneIn(odds: OpenOdds, rarity: string, variant: string?, item: string?): number?
	if odds.total <= 0 then
		return nil
	end
	local wantVariant = variant == "Frost" or variant == "DiamondFrost"
	local m = #odds.limiteds
	local l = odds.limitedOneIn
	local p: number
	if rarity == LIMITED then
		if m <= 0 or l <= 0 or wantVariant then
			return nil
		end
		p = 1 / l
	else
		local weight = 0
		for _, line in odds.rarities do
			if line.rarity == rarity then
				weight = line.weight
				break
			end
		end
		local pool = ChestRules.PoolFor(odds, rarity)
		if weight <= 0 or pool == nil or #pool == 0 then
			return nil
		end
		local share = if m > 0 and l > m then 1 - m / l else 1
		p = share * weight / odds.total / #pool
		if wantVariant then
			if item ~= nil and ChestRules.IsPotion(item) then
				return nil
			end
			local diamondOk = (RANK[rarity] or 0) >= odds.diamondMinRank
			local d = if diamondOk then odds.diamondPpm / PPM else 0
			if variant == "DiamondFrost" then
				if not diamondOk then
					return nil
				end
				p *= d
			else
				p *= (1 - d) * odds.frostPpm / PPM
			end
		end
	end
	if p <= 0 then
		return nil
	end
	return math.max(1, math.floor(1 / p + 0.5))
end

-- « 1 sur N » d'UN objet de chaque rareté de la table (toutes versions) : paliers et rareté espérée du compteur de
-- l'arène, calculés par le serveur à l'ouverture (même fonction que la fenêtre « ? »).
function ChestRules.OneInByRarity(odds: OpenOdds): { [string]: number }
	local out: { [string]: number } = {}
	for _, line in odds.rarities do
		local n = ChestRules.ItemOneIn(odds, line.rarity)
		if n ~= nil then
			out[line.rarity] = n
		end
	end
	local limited = ChestRules.ItemOneIn(odds, LIMITED)
	if limited ~= nil then
		out[LIMITED] = limited
	end
	return out
end

-- v7 : une potion n'a ni givré, ni diamant, ni étoile (COFFRES_V7 §5.4).
function ChestRules.IsPotion(item: string): boolean
	local entry = Catalog.ById[item]
	return entry ~= nil and entry.category == "Potion"
end

-- Compteurs de pitié après une rareté tirée (copie complète du champ `chestPity`).
local function nextPity(kind: ChestKind, pity: { number }, rarity: string): { number }
	local out = table.clone(pity)
	local spec = ChestRules.Spec(kind)
	if spec == nil then
		return out
	end
	local start = ChestRules.PityRange(kind)
	local rank = RANK[rarity] or 0
	for index, rule in spec.pity do
		local slot = start + index - 1
		out[slot] = if rank >= RANK[rule.floor] then 0 else math.min((out[slot] or 0) + 1, Limits.SchemaMaxChestPity)
	end
	return out
end

-- Tirage complet (rien n'est écrit). nil si le genre est inconnu ou si la table est vide.
function ChestRules.Draw(kind: ChestKind, state: DrawState, context: OddsContext, rng: Random): ChestDraw?
	local odds = ChestRules.Odds(kind, context)
	if odds == nil then
		return nil
	end
	-- Limited de coffre (lignes disjointes) : un seul tirage uniforme sur 1..N, seulement s'il en reste (aucun hasard
	-- consommé sinon : tirages d'avant inchangés).
	local limited: string? = nil
	if #odds.limiteds > 0 and odds.limitedOneIn > #odds.limiteds then
		local roll = rng:NextInteger(1, odds.limitedOneIn)
		if roll <= #odds.limiteds then
			limited = odds.limiteds[roll]
		end
	end
	local rarity: string
	local item: string
	if limited ~= nil then
		rarity, item = LIMITED, limited
	else
		local picked = pickRarity(odds, rng)
		if picked == nil then
			return nil
		end
		rarity = picked
		local pool = ChestRules.PoolFor(odds, rarity) :: { string }
		item = pool[rng:NextInteger(1, #pool)]
	end
	local potion = ChestRules.IsPotion(item)
	-- v7 : le tirage du givré est SAUTÉ pour une potion (« Givré : 2 % (hors potions) ») ; un Limited n'a pas de variante.
	local variant: Chest.Variant = if potion or limited ~= nil
		then "Normal"
		else ChestRules.RollVariant(odds, rarity, rng)
	local secret: string? = nil
	if odds.secretOneIn > 0 and rng:NextInteger(1, odds.secretOneIn) == 1 then
		local left = ChestRules.SecretsLeft(context.secretsOwned)
		secret = left[rng:NextInteger(1, #left)]
	end
	local surprises = EconomyShop.Surprises
	local duplicate = state.owned[item] == true
	local stars = state.stars[item] or 0
	local shards = 0
	local starAdded = false
	local chargeAdded = false
	if limited ~= nil then
		-- §7 : ne doit pas arriver (la liste exclut les possédés) ; garde-fou : éclats, jamais un 2e exemplaire.
		if duplicate then
			shards += ChestRules.LimitedOwnedShards
		end
	elseif potion then
		-- v7 : 1re fois = 1 charge ; doublon : +1 charge jusqu'à PotionStackMax, puis les éclats ; jamais d'étoile.
		local charges = if state.charges then state.charges[item] or 0 else 0
		if not duplicate or charges < surprises.PotionStackMax then
			chargeAdded = true
		else
			shards += EconomyShop.DuplicateShards[rarity] or 0
		end
	elseif duplicate then
		shards += EconomyShop.DuplicateShards[rarity] or 0
		if stars < surprises.StarMax then
			stars += 1
			starAdded = true
		end
	end
	local diamondNew = false
	local frostNew = false
	if variant == "DiamondFrost" then
		if state.diamonds[item] ~= nil then
			shards += surprises.DiamondOwnedShards
		else
			diamondNew = true
		end
		frostNew = not state.frost[item]
	elseif variant == "Frost" then
		frostNew = not state.frost[item]
	end
	return {
		kind = kind,
		rarity = rarity,
		item = item,
		duplicate = duplicate,
		shards = shards,
		pity = odds.pityFloor ~= nil,
		nextPity = if odds.ice then table.clone(context.pity) else nextPity(kind, context.pity, rarity),
		variant = variant,
		frostNew = frostNew,
		diamondNew = diamondNew,
		stars = stars,
		starAdded = starAdded,
		secret = secret,
		chargeAdded = chargeAdded,
	}
end

-- Collection après le tirage (COPIE ; l'appelant écrit seulement après le débit ou le retrait du stock). Le diamant
-- est inscrit « n° en attente » (0). Refus "Cap" si les éclats dépasseraient le format : rien n'est donné.
export type Applied = {
	owned: { [string]: boolean },
	stars: { [string]: number },
	frost: { [string]: boolean },
	diamonds: { [string]: number },
	charges: { [string]: number }, -- v7 : charges des potions
	shards: number,
	-- Garde-fou §7 : "LimitedOwned" si un Limited de coffre DÉJÀ possédé arrive ici (profil chargé deux fois, sauvegarde
	-- réparée, tirage forcé) : LimitedOwnedShards éclats, aucun 2e exemplaire ni numéro ; l'appelant journalise.
	anomaly: string?,
	guardShards: number, -- éclats ajoutés par le garde-fou (0 sinon), déjà comptés dans `shards`
	lost: number, -- éclats PERDUS au plafond (`clip` seulement, relecture QA m-6) ; 0 sinon
}

-- Éclats d'un Limited de coffre déjà possédé (valeur d'un doublon Divine, CHANCES_PAR_OBJET §7).
ChestRules.LimitedOwnedShards = EconomyShop.DuplicateShards.Divine or 1_000

-- Relecture QA S3-18 (2026-12-11) : plus gros gain d'éclats possible en UN tirage, quel que soit le coffre : plus gros
-- doublon (DuplicateShards, garde-fou du Limited compris) + diamant déjà possédé. Borne prudente (un tirage réel en
-- donne au plus autant).
local function maxShardsPerDraw(): number
	local biggest = ChestRules.LimitedOwnedShards
	for _, shards in EconomyShop.DuplicateShards :: { [string]: number } do
		biggest = math.max(biggest, shards)
	end
	return biggest + EconomyShop.Surprises.DiamondOwnedShards
end
ChestRules.MaxShardsPerDraw = maxShardsPerDraw()

-- S3-18 : le refus « Cap » (plafond des éclats) est décidé AVANT le tirage, d'après les éclats déjà possédés : un
-- tirage qui POURRAIT dépasser Limits.SchemaMaxShards est refusé, quel que soit son résultat. Avant : seul un tirage
-- qui donnait des éclats était refusé, gratuitement et sans avancer la pitié (relance gratuite jusqu'à un objet neuf).
function ChestRules.ShardCapBlocks(shards: number): boolean
	if typeof(shards) ~= "number" or shards ~= shards then
		return true
	end
	return shards + ChestRules.MaxShardsPerDraw > Limits.SchemaMaxShards
end

-- Vrai si l'objet est un Limited (rareté "Limited" du catalogue).
function ChestRules.IsLimited(item: string): boolean
	local entry = Catalog.ById[item]
	return entry ~= nil and entry.rarity == LIMITED
end

-- `clip` (relecture QA m-6, coffre de glace du cadeau du jour) : éclats au-delà de Limits.SchemaMaxShards PERDUS (champ
-- `lost`) au lieu du refus "Cap" ; l'objet est donné quand même. Sans `clip` : refus "Cap", rien n'est écrit.
function ChestRules.Apply(state: DrawState, shards: number, draw: ChestDraw, clip: boolean?): (Applied?, string?)
	local limited = draw.rarity == LIMITED or ChestRules.IsLimited(draw.item)
	local guardShards = 0
	local anomaly: string? = nil
	if limited and state.owned[draw.item] == true then
		anomaly = "LimitedOwned"
		-- Le tirage a déjà compté les éclats s'il voyait le doublon ; sinon le garde-fou les ajoute ici.
		if not draw.duplicate then
			guardShards = ChestRules.LimitedOwnedShards
		end
	end
	local total = shards + draw.shards + guardShards
	local lost = 0
	if total > Limits.SchemaMaxShards then
		if clip ~= true then
			return nil, "Cap"
		end
		lost = total - math.max(shards, Limits.SchemaMaxShards)
		total = math.max(shards, Limits.SchemaMaxShards)
	end
	if anomaly ~= nil then
		-- Rien d'autre ne change : ni exemplaire, ni numéro, ni variante. Relecture QA m-7 (2026-12-10) : un objet
		-- secret tiré au même coup est un AJOUT indépendant du Limited : il est possédé, comme dans le chemin normal
		-- (sinon il serait affiché et rangé dans le sac sans être possédé).
		local owned = table.clone(state.owned)
		if draw.secret ~= nil then
			owned[draw.secret] = true
		end
		return {
			owned = owned,
			stars = table.clone(state.stars),
			frost = table.clone(state.frost),
			diamonds = table.clone(state.diamonds),
			charges = table.clone(state.charges or {}),
			shards = total,
			anomaly = anomaly,
			guardShards = guardShards,
			lost = lost,
		},
			nil
	end
	local owned = table.clone(state.owned)
	local stars = table.clone(state.stars)
	local frost = table.clone(state.frost)
	local diamonds = table.clone(state.diamonds)
	local charges = table.clone(state.charges or {})
	owned[draw.item] = true
	if draw.chargeAdded then
		-- QA-B1 : des charges données par un bonus de coffre peuvent dépasser PotionStackMax (borne du format) ; une
		-- 1re potion tirée ne les fait jamais baisser.
		local held = charges[draw.item] or 0
		charges[draw.item] = math.max(held, math.min(held + 1, EconomyShop.Surprises.PotionStackMax))
	end
	if draw.stars > 0 then
		stars[draw.item] = draw.stars
	end
	if draw.frostNew then
		frost[draw.item] = true
	end
	if draw.diamondNew then
		diamonds[draw.item] = 0
	end
	if draw.secret ~= nil then
		owned[draw.secret] = true
	end
	return {
		owned = owned,
		stars = stars,
		frost = frost,
		diamonds = diamonds,
		charges = charges,
		shards = total,
		anomaly = nil,
		guardShards = 0,
		lost = lost,
	},
		nil
end

-- Rareté d'un objet de coffre (nil : Limited, secret ou inconnu).
function ChestRules.RarityOf(item: string): string?
	return RARITY_OF[item]
end

-- Jour de la semaine UTC d'un jour os.time() // 86 400 (0 = dimanche ... 6 = samedi ; le 1er janvier 1970 était un
-- jeudi).
function ChestRules.Weekday(utcDay: number): number
	return (utcDay + 4) % 7
end

-- v7 (COFFRES_V7 §6) : raretés des offres du jour (une par emplacement « offer » de Config/EconomyShop.Shop.Slots :
-- Légendaire et Mythique, CHAQUE jour). Remplace l'offre unique des jours MythicOfferWeekdays (retirée).
function ChestRules.OfferRarities(): { string }
	local out: { string } = {}
	for _, slot in EconomyShop.Shop.Slots do
		if slot.offer then
			for _, rarity in slot.rarities do
				table.insert(out, rarity)
			end
		end
	end
	return out
end

return table.freeze(ChestRules)
