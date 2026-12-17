--!strict
-- ChestOddsRules : chances PAR OBJET d'un coffre pour UN joueur (pitié, chocolat de chance, objets uniques possédés, PolicyService), construites depuis LA table du tirage (ChestRules.Odds), arrondi et mention (CHANCES_PAR_OBJET.md ; règles Roblox « Paid random items », RELECTURE_COFFRES_LANCEMENT §1). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance. Appelé par Services/ChestService (Remote ChestOddsRequest -> ChestOdds),
-- testé par tests/unit/ChestOdds.spec. Le client affiche ce qu'il reçoit, il ne recalcule rien (§2.2).
--
-- CONTRAT envoyé au client (Types/Chest.OddsView ; écran « Détails » de l'ui-ux, à ne pas changer sans le prévenir) :
--   OddsView = {
--     kind: string,              -- "Pine" | "Alpine" | "Summit" | "Glow" | "IceEpic" (2e cadeau) | "IceKey" (clé)
--     total: number,             -- somme EXACTE des chances avant arrondi : 100 (calcul en entiers, voir plus bas)
--     rounded: boolean,          -- au moins une valeur arrondie : mention « Chances arrondies… » obligatoire
--     rarities = { {             -- ordre de Config/Rarities ; groupe "Limited" en dernier (Limited NON possédés)
--       rarity: string, pct: number,                      -- chance de la rareté (arrondie)
--       items = { { id: string, pct: number, owned: boolean, shards: number? } },
--     } },
--     pity = { opens: number, threshold: number, guarantee: string, pctNext: number? }?,  -- absent : coffre de glace
--     luck = { cups: number, bonusPct: number }?,          -- présent seulement pendant un chocolat de chance
--     restricted: boolean,       -- PolicyService (ArePaidRandomItemsRestricted) : achat en € interdit à ce joueur
--     noDuplicate: boolean?,     -- DEC-156 : objets déjà possédés RETIRÉS (en tête : « Objets déjà possédés retirés »)
--   }
--
-- Règles (CHANCES_PAR_OBJET §2 à §7) :
-- - Objet de la rareté r : (1 - m / N) × w(r) / Σw × 1 / n(r) ; Limited non possédé : 1 / N (m Limited restants, N =
--   ChestLimitedOneIn du genre). Calcul en ENTIERS sur le dénominateur commun N × Σw × ppcm(n(r)) (< 2^53) : `total`
--   vaut 100 seulement si la somme des numérateurs est exactement le dénominateur.
-- - Pitié : la table est celle du tirage (raretés sous la garantie retirées quand elle tombe à cette ouverture). La
--   ligne montrée : la garantie due, sinon celle qui tombera la première (à égalité, la plus haute). pctNext = chance
--   que la prochaine ouverture donne `guarantee` ou mieux (Limited compris), 100 quand elle est due.
-- - Chocolat, aurore, boule à neige, soir : ne changent JAMAIS la chance d'un objet (§5) ; `luck` le dit en chiffres,
--   les chances de givré / diamant à jour partent dans ChestState (frost, diamond).
-- - Doublon : la ligne reste, owned = true, shards = éclats du doublon ; potion possédée sous PotionStackMax charges :
--   shards absent (+1 charge). Limited possédé : ligne RETIRÉE et chances recalculées (m baisse de 1).
-- - Arrondi (§2.3) : décimale k du 1er chiffre non nul (0 si >= 1 %), on garde k + 4 décimales, au plus proche.
--
-- API :
--   ChestOddsRules.ViewKinds: { string }
--   ChestOddsRules.Resolve(kind): (ChestKind?, iceFloor: string?)  -- genre du tirage et plancher de glace
--   ChestOddsRules.ValidRequest(...): boolean                       -- schéma de ChestOddsRequest (1 argument)
--   ChestOddsRules.Round(pct): number
--   ChestOddsRules.View(input): (OddsView?, Exact?)                -- Exact : numérateurs (tests)

local Chest = require(script.Parent.Parent.Types.Chest)
local ChestRules = require(script.Parent.ChestRules)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)

type OddsView = Chest.OddsView

export type OddsInput = {
	kind: string, -- Types/Chest.OddsViewKind
	pity: { number }, -- champ chestPity complet
	owned: { [string]: boolean }, -- collection.owned
	charges: { [string]: number }?, -- collection.potions
	luck: Chest.LuckInput?,
	globe: boolean?,
	restricted: boolean, -- RegionPolicyService.IsPaidRandomRestricted
	limitedPool: { string }?, -- TESTS seulement (remplace Config/EconomyShop.ChestLimitedIds)
	noDuplicate: boolean?, -- DEC-156 : premiers coffres sans doublon (même règle que le tirage, ChestRules)
	tier: number?, -- DEC-189 : palier de la vallée (chances du coffre unique) ; absent = palier 0
}

-- Numérateurs exacts (tests) : chance d'une ligne = num / denominator.
export type Exact = {
	denominator: number,
	sum: number,
	items: { [string]: number },
}

local LIMITED = "Limited"
local MAX_SAFE = 2 ^ 53

local VIEW_KINDS: { string } = { "Pine", "Alpine", "Summit", "Glow", "IceEpic", "IceKey" }
local VIEW_SET: { [string]: boolean } = {}
for _, kind in VIEW_KINDS do
	VIEW_SET[kind] = true
end

local ChestOddsRules = {}

ChestOddsRules.ViewKinds = table.freeze(VIEW_KINDS)

function ChestOddsRules.Resolve(kind: string): (Chest.ChestKind?, string?)
	if kind == "IceEpic" then
		return "Glow", "Epic"
	elseif kind == "IceKey" then
		return "Glow", "Legendary"
	elseif Chest.ChestKinds[kind] then
		return kind :: Chest.ChestKind, nil
	end
	return nil, nil
end

-- (kind) seulement : un genre de la liste fermée. Aucun nombre, aucune chance du client.
function ChestOddsRules.ValidRequest(...: unknown): boolean
	if select("#", ...) ~= 1 then
		return false
	end
	local kind = (...)
	return typeof(kind) == "string" and VIEW_SET[kind] == true
end

-- Arrondi d'affichage (§2.3) : k + 4 décimales (k = décimale du 1er chiffre non nul, 0 au-dessus de 1 %).
function ChestOddsRules.Round(pct: number): number
	if pct ~= pct or pct <= 0 then
		return 0
	end
	if pct >= 100 then
		return 100
	end
	local k = if pct >= 1 then 0 else -math.floor(math.log10(pct))
	local scale = 10 ^ (k + 4)
	return math.floor(pct * scale + 0.5) / scale
end

local function gcd(a: number, b: number): number
	while b ~= 0 do
		a, b = b, a % b
	end
	return a
end

local RANK: { [string]: number } = {}

local function rankOf(rarity: string): number
	local cached = RANK[rarity]
	if cached == nil then
		cached = ChestRules.Rank(rarity)
		RANK[rarity] = cached
	end
	return cached
end

-- Éclats montrés sur une ligne d'objet possédé (nil : non possédé, ou potion qui gagne encore une charge).
local function shardsFor(id: string, rarity: string, owned: boolean, charges: { [string]: number }?): number?
	if not owned then
		return nil
	end
	if ChestRules.IsPotion(id) then
		local held = if charges then charges[id] or 0 else 0
		if held < EconomyShop.Surprises.PotionStackMax then
			return nil
		end
	end
	return EconomyShop.DuplicateShards[rarity] or 0
end

-- Règle de pitié montrée (index dans spec.pity) : la garantie due, sinon celle qui tombera la première.
local function pityRule(spec: Chest.ChestSpec, pity: { number }, kind: Chest.ChestKind, due: string?): number?
	if #spec.pity == 0 then
		return nil
	end
	local start = ChestRules.PityRange(kind)
	if due ~= nil then
		for index, rule in spec.pity do
			if rule.floor == due then
				return index
			end
		end
	end
	local best, bestLeft = nil, math.huge
	for index, rule in spec.pity do
		local left = rule.nth - 1 - (pity[start + index - 1] or 0)
		if left <= bestLeft then
			best, bestLeft = index, left
		end
	end
	return best
end

function ChestOddsRules.View(input: OddsInput): (OddsView?, Exact?)
	local chestKind, iceFloor = ChestOddsRules.Resolve(input.kind)
	if chestKind == nil then
		return nil, nil
	end
	local odds = ChestRules.Odds(chestKind, {
		pity = input.pity,
		globe = input.globe == true,
		secretsOwned = input.owned,
		iceFloor = iceFloor,
		luck = input.luck,
		limitedPool = input.limitedPool,
		noDuplicate = input.noDuplicate,
		tier = input.tier,
	})
	if odds == nil or odds.total <= 0 then
		return nil, nil
	end
	local m = #odds.limiteds
	local n = if m > 0 then odds.limitedOneIn else 1
	local w = odds.total
	local lcm = 1
	for _, line in odds.rarities do
		local pool = ChestRules.PoolFor(odds, line.rarity)
		if pool ~= nil and #pool > 0 then
			lcm = lcm // gcd(lcm, #pool) * #pool
		end
	end
	local denominator = n * w * lcm
	if denominator >= MAX_SAFE then
		return nil, nil -- format impossible avec la Config actuelle (6,3e12 au plus) : refus plutôt qu'un total faux
	end
	local exact: Exact = { denominator = denominator, sum = 0, items = {} }
	local rounded = false
	local function show(value: number): number
		local shown = ChestOddsRules.Round(value)
		if shown ~= value then
			rounded = true
		end
		return shown
	end
	local rarities: { Chest.OddsViewRarity } = {}
	local groupNum: { [string]: number } = {}
	for _, line in odds.rarities do
		local pool = ChestRules.PoolFor(odds, line.rarity)
		if pool == nil or #pool == 0 then
			continue
		end
		local itemNum = (n - m) * line.weight * (lcm // #pool)
		local items: { Chest.OddsViewItem } = {}
		local itemPct = show(100 * itemNum / denominator)
		for _, id in pool do
			local owned = input.owned[id] == true
			table.insert(items, {
				id = id,
				pct = itemPct,
				owned = owned,
				shards = shardsFor(id, line.rarity, owned, input.charges),
				-- Décision du 17/12 : même fonction que le compteur de l'arène (ChestRules.ItemOneIn).
				oneIn = ChestRules.ItemOneIn(odds, line.rarity, nil, id),
				frostOneIn = ChestRules.ItemOneIn(odds, line.rarity, "Frost", id),
				diamondOneIn = ChestRules.ItemOneIn(odds, line.rarity, "DiamondFrost", id),
			})
			exact.items[id] = itemNum
			exact.sum += itemNum
		end
		local num = itemNum * #pool
		groupNum[line.rarity] = num
		table.insert(rarities, { rarity = line.rarity, pct = show(100 * num / denominator), items = items })
	end
	if m > 0 then
		local itemNum = w * lcm
		local items: { Chest.OddsViewItem } = {}
		local itemPct = show(100 * itemNum / denominator)
		for _, id in odds.limiteds do
			table.insert(items, {
				id = id,
				pct = itemPct,
				owned = false,
				shards = nil,
				oneIn = ChestRules.ItemOneIn(odds, LIMITED),
			})
			exact.items[id] = itemNum
			exact.sum += itemNum
		end
		groupNum[LIMITED] = itemNum * m
		table.insert(rarities, { rarity = LIMITED, pct = show(100 * itemNum * m / denominator), items = items })
	end
	local pity: Chest.OddsViewPity? = nil
	local spec = ChestRules.Spec(chestKind)
	if not odds.ice and spec ~= nil then
		local index = pityRule(spec, input.pity, chestKind, odds.pityFloor)
		if index ~= nil then
			local rule = spec.pity[index]
			local start = ChestRules.PityRange(chestKind)
			local floorRank = rankOf(rule.floor)
			local nextNum = 0
			for rarity, num in groupNum do
				if rankOf(rarity) >= floorRank then
					nextNum += num
				end
			end
			pity = {
				opens = input.pity[start + index - 1] or 0,
				threshold = rule.nth,
				guarantee = rule.floor,
				pctNext = show(100 * nextNum / denominator),
			}
		end
	end
	local luck: Chest.OddsViewLuck? = nil
	local rawCups = if input.luck then input.luck.cocoaCups else 0
	local surprises = EconomyShop.Surprises
	local cups = if typeof(rawCups) == "number" and rawCups == rawCups
		then math.clamp(math.floor(rawCups), 0, surprises.CocoaMaxCups)
		else 0
	if cups > 0 then
		luck = { cups = cups, bonusPct = cups * surprises.CocoaPct }
	end
	local view: OddsView = {
		kind = input.kind,
		-- Exactement 100 quand la somme des numérateurs entiers égale le dénominateur (toujours, par construction).
		total = 100 * exact.sum / denominator,
		rounded = rounded,
		rarities = rarities,
		pity = pity,
		luck = luck,
		restricted = input.restricted == true,
		noDuplicate = if odds.noDuplicate then true else nil,
	}
	return view, exact
end

return table.freeze(ChestOddsRules)
