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
-- - Coffre de glace (clé de glace, variante B) : IceChestOdds, sans pitié (nextPity inchangé), sans objet secret.

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Limits = require(script.Parent.Parent.Config.Limits)
local Rarities = require(script.Parent.Parent.Config.Rarities)

type ChestKind = Chest.ChestKind
type ChestDraw = Chest.ChestDraw
type DrawState = Chest.DrawState
type OpenOdds = Chest.OpenOdds

export type OddsContext = {
	pity: { number }, -- champ `chestPity` complet (tous les genres)
	globe: boolean, -- neige de la boule à neige du propriétaire en cours (givré x2)
	secretsOwned: { [string]: boolean }, -- objets secrets déjà possédés
	ice: boolean?, -- coffre de glace
	luck: Chest.LuckInput?, -- v7 : aurore, chocolat, soir (absent = aucun)
}

local PPM = 1_000_000

local ChestRules = {}

local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

-- Objets tirables par rareté (Config/EconomyShop.Items, ordre de la Config), calculés une fois.
local function buildPools(items: { Chest.CatalogItem }): { [string]: { string } }
	local pools: { [string]: { string } } = {}
	for _, entry in items do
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

-- LA table de chances d'une ouverture (affichée avant l'ouverture ET utilisée par Draw).
function ChestRules.Odds(kind: ChestKind, context: OddsContext): OpenOdds?
	local spec = ChestRules.Spec(kind)
	if spec == nil then
		return nil
	end
	local surprises = EconomyShop.Surprises
	local ice = context.ice == true
	local weights: { [string]: number } = if ice then EconomyShop.IceChestOdds :: any else spec.odds :: any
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
	local lines: { Chest.OddsLine } = {}
	local total = 0
	for _, rarity in Rarities.List do
		local weight = weights[rarity.id] or 0
		if weight > 0 and RANK[rarity.id] >= floorRank and POOLS[rarity.id] ~= nil then
			table.insert(lines, { rarity = rarity.id, weight = weight })
			total += weight
		end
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
	}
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
	local rarity = pickRarity(odds, rng)
	if rarity == nil then
		return nil
	end
	local pool = POOLS[rarity]
	local item = pool[rng:NextInteger(1, #pool)]
	local potion = ChestRules.IsPotion(item)
	-- v7 : le tirage du givré est SAUTÉ pour une potion (« Givré : 2 % (hors potions) »).
	local variant: Chest.Variant = if potion then "Normal" else ChestRules.RollVariant(odds, rarity, rng)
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
	if potion then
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
}
function ChestRules.Apply(state: DrawState, shards: number, draw: ChestDraw): (Applied?, string?)
	local total = shards + draw.shards
	if total > Limits.SchemaMaxShards then
		return nil, "Cap"
	end
	local owned = table.clone(state.owned)
	local stars = table.clone(state.stars)
	local frost = table.clone(state.frost)
	local diamonds = table.clone(state.diamonds)
	local charges = table.clone(state.charges or {})
	owned[draw.item] = true
	if draw.chargeAdded then
		charges[draw.item] = math.min((charges[draw.item] or 0) + 1, EconomyShop.Surprises.PotionStackMax)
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
	return { owned = owned, stars = stars, frost = frost, diamonds = diamonds, charges = charges, shards = total }, nil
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
