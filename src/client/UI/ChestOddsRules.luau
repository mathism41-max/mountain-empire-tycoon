--!strict
-- ChestOddsRules : règles PURES de la fenêtre « Détails » des coffres (DEC-118, chances par objet) : pourcentages à la française sans jamais « 0 % » pour une chance non nulle, groupement par rareté avec la chance commune écrite une fois, « déjà possédé → N éclats », ligne de garantie chiffrée, chocolat de chance, mention d'arrondi, joueur restreint. Propriétaire : ui-ux.
-- Aucune Instance, aucun service (lisible par tests/unit/ChestOddsUi.spec). Vue : UI/ChestOddsView ; menu : UI/ChestPicker.
-- Spécification : docs/ui/COFFRES_CHANCES_UI.md ; méthode chiffrée : docs/design/CHANCES_PAR_OBJET.md (§2.3 arrondi,
-- §4 pitié, §5 chocolat, §6 doublons) ; règles de Roblox : docs/gemini/RELECTURE_COFFRES_LANCEMENT.md §1.
--
-- Contrat du serveur (Lead Luau, NE PAS changer ici) : `pct` en pourcentage 0..100.
--   OddsView = { kind, total, rounded, rarities = { { rarity, pct, items = { { id, pct, owned, shards? } } } },
--                pity = { opens, threshold, guarantee, pctNext? }?, luck = { cups, bonusPct }?, restricted }
-- Règle d'or (CHANCES_PAR_OBJET §2.2) : afficher = tirer. Le client ne recalcule AUCUNE chance : il met en forme les
-- nombres reçus. Une entrée mal formée est écartée (jamais d'erreur), une chance nulle n'est pas une issue (retirée).

local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RobuxShopRules = require(script.Parent:WaitForChild("RobuxShopRules"))

local ChestOddsRules = {}

-- oneIn / frostOneIn / diamondOneIn : « 1 sur N » de l'objet exact, de sa version givrée et diamant givré (serveur,
-- ChestRules.ItemOneIn : la même fonction que le compteur de l'arène ; décision du créateur du 17/12).
export type Item = {
	id: string,
	pct: number,
	owned: boolean,
	shards: number?,
	oneIn: number?,
	frostOneIn: number?,
	diamondOneIn: number?,
}
export type Rarity = { rarity: string, pct: number, items: { Item } }
export type Pity = { opens: number, threshold: number, guarantee: string, pctNext: number? }
export type Luck = { cups: number, bonusPct: number }
export type View = {
	kind: string,
	total: number?,
	rounded: boolean,
	rarities: { Rarity },
	pity: Pity?,
	luck: Luck?,
	restricted: boolean,
}
export type Group = {
	rarity: string,
	known: boolean, -- rareté de Config/Rarities (sinon : identifiant affiché tel quel, rangée à la fin)
	pct: number, -- chance de la rareté (reçue, sinon somme de ses objets)
	shared: number?, -- chance commune à TOUS les objets du groupe (2 objets au moins), écrite une fois
	items: { Item },
}
export type RowKind = "Group" | "Item"
export type Row = {
	kind: RowKind,
	rarity: string,
	title: string,
	detail: string?, -- groupe : chance commune ou nombre d'objets ; objet : « 1 sur N », « déjà possédé → N éclats »
	pct: string?, -- objet : sa chance (absente quand le groupe l'écrit une fois)
	owned: boolean,
	group: number, -- indice du groupe (saut d'une rareté à l'autre)
}
export type BuyArea = "Buy" | "Restricted" | "None"

-- Plafonds défensifs (un contrat absurde ne fige pas l'écran) : le catalogue v7 compte 115 objets.
ChestOddsRules.MaxRarities = 16
ChestOddsRules.MaxItemsPerRarity = 200
-- En dessous de ce pourcentage, on écrit « < 0,0000000001 % » (jamais « 0 % » pour une chance non nulle).
ChestOddsRules.MinPct = 1e-10
local MAX_EXTRA_DECIMALS = 10 -- 10 + 4 décimales au plus : 10^14 < 2^53, calcul entier exact

local NBSP = "\u{00A0}" -- espace insécable avant « % » (le pourcentage ne se coupe jamais en fin de ligne)

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local RARITY_INDEX: { [string]: number } = {}
for index, id in RarityRevealRules.Ids() do
	RARITY_INDEX[id] = index
end

-- ===== Nombres =====

-- Pourcentage affiché (`pct` en pourcentage 0..100). Arrondi de CHANCES_PAR_OBJET §2.3 : 4 décimales au-delà de la
-- décimale du 1er chiffre non nul (4 décimales dès 1 %), arrondi au plus proche, zéros de fin retirés.
-- FR : « 3,0711 % », « 0,05 % », « 0,0021 % » ; EN (`english`) : « 3.0711% ». Jamais « 0 % » si pct > 0.
function ChestOddsRules.Pct(pct: any, english: boolean?): string
	local comma = if english then "." else ","
	local sign = if english then "%" else NBSP .. "%"
	if not finite(pct) or pct <= 0 then
		return "0" .. sign
	end
	if pct >= 100 then
		return "100" .. sign
	end
	if pct < ChestOddsRules.MinPct then
		return `< 0{comma}{string.rep("0", 9)}1{sign}`
	end
	local k = 0
	local probe = pct
	while probe < 1 and k < MAX_EXTRA_DECIMALS do
		probe *= 10
		k += 1
	end
	local decimals = k + 4
	local scale = 10 ^ decimals
	local n = math.floor(pct * scale + 0.5)
	local whole = n // scale
	local fraction = n - whole * scale
	local text = string.format("%d", whole)
	if fraction > 0 then
		local digits = string.format(`%0{decimals}d`, fraction)
		digits = string.gsub(digits, "0+$", "")
		text ..= comma .. digits
	end
	return text .. sign
end

-- « 1 sur N » : N entier ≥ 2 quand la chance vaut exactement 100 / N (Limited de coffre : 1 sur 25 000), sinon nil.
function ChestOddsRules.OneIn(pct: any): number?
	if not finite(pct) or pct <= 0 or pct > 50 then
		return nil
	end
	local n = 100 / pct
	local rounded = math.floor(n + 0.5)
	if rounded >= 2 and math.abs(n - rounded) <= rounded * 1e-9 then
		return rounded
	end
	return nil
end

-- Entier groupé par 3 : « 25 000 » (espace fine insécable, RobuxShopRules.Group) ; EN : « 25,000 ».
function ChestOddsRules.Group(value: number, english: boolean?): string
	local text = RobuxShopRules.Group(value)
	if english then
		text = (string.gsub(text, "\u{202F}", ","))
	end
	return text
end

-- Rang ordinal : FR « 1er », « 10e » ; EN « 1st », « 10th ».
function ChestOddsRules.Ordinal(n: number, english: boolean?): string
	local value = math.max(1, math.floor(n))
	if not english then
		return if value == 1 then "1er" else `{value}e`
	end
	local lastTwo = value % 100
	local suffix = "th"
	if lastTwo < 11 or lastTwo > 13 then
		local last = value % 10
		suffix = if last == 1 then "st" elseif last == 2 then "nd" elseif last == 3 then "rd" else "th"
	end
	return `{value}{suffix}`
end

-- ===== Assainissement du contrat =====

local function sanitizeItem(raw: any): Item?
	if typeof(raw) ~= "table" or typeof(raw.id) ~= "string" or raw.id == "" then
		return nil
	end
	if not finite(raw.pct) or raw.pct <= 0 then
		return nil -- chance nulle : pas une issue possible
	end
	local shards = if finite(raw.shards) and raw.shards > 0 then math.floor(raw.shards) else nil
	local function oneIn(value: any): number?
		return if finite(value) and value >= 1 and value < 2 ^ 53 then math.floor(value) else nil
	end
	return {
		id = raw.id,
		pct = math.min(raw.pct, 100),
		owned = raw.owned == true,
		shards = shards,
		oneIn = oneIn(raw.oneIn),
		frostOneIn = oneIn(raw.frostOneIn),
		diamondOneIn = oneIn(raw.diamondOneIn),
	}
end

-- Vue assainie, ou nil si rien d'affichable (pas de table, aucune issue). Objets en double : le 1er reçu ; raretés
-- en double : fusionnées ; ordre des objets reçu conservé.
function ChestOddsRules.Sanitize(raw: any): View?
	if typeof(raw) ~= "table" or typeof(raw.rarities) ~= "table" then
		return nil
	end
	local seen: { [string]: boolean } = {}
	local byRarity: { [string]: Rarity } = {}
	local rarities: { Rarity } = {}
	for _, entry in raw.rarities do
		if #rarities >= ChestOddsRules.MaxRarities then
			break
		end
		if typeof(entry) == "table" and typeof(entry.rarity) == "string" and entry.rarity ~= "" then
			local group = byRarity[entry.rarity]
			if group == nil then
				group = { rarity = entry.rarity, pct = 0, items = {} }
				byRarity[entry.rarity] = group
				table.insert(rarities, group)
			end
			local g = group :: Rarity
			if finite(entry.pct) and entry.pct > 0 then
				g.pct = math.min(100, g.pct + entry.pct)
			end
			if typeof(entry.items) == "table" then
				for _, rawItem in entry.items do
					if #g.items >= ChestOddsRules.MaxItemsPerRarity then
						break
					end
					local item = sanitizeItem(rawItem)
					if item and not seen[item.id] then
						seen[item.id] = true
						table.insert(g.items, item)
					end
				end
			end
		end
	end
	local kept: { Rarity } = {}
	for _, group in rarities do
		if #group.items > 0 then
			if group.pct <= 0 then
				local sum = 0
				for _, item in group.items do
					sum += item.pct
				end
				group.pct = math.min(100, sum)
			end
			table.insert(kept, group)
		elseif group.pct > 0 then
			table.insert(kept, group) -- rareté sans liste d'objets : sa ligne reste (chance par rareté)
		end
	end
	if #kept == 0 then
		return nil
	end
	local pity: Pity? = nil
	local rawPity = raw.pity
	if
		typeof(rawPity) == "table"
		and finite(rawPity.threshold)
		and rawPity.threshold >= 1
		and typeof(rawPity.guarantee) == "string"
		and rawPity.guarantee ~= ""
	then
		pity = {
			opens = if finite(rawPity.opens) then math.max(0, math.floor(rawPity.opens)) else 0,
			threshold = math.floor(rawPity.threshold),
			guarantee = rawPity.guarantee,
			pctNext = if finite(rawPity.pctNext) and rawPity.pctNext > 0 then math.min(100, rawPity.pctNext) else nil,
		}
	end
	local luck: Luck? = nil
	local rawLuck = raw.luck
	if typeof(rawLuck) == "table" and finite(rawLuck.cups) and rawLuck.cups >= 1 then
		luck = {
			cups = math.floor(rawLuck.cups),
			bonusPct = if finite(rawLuck.bonusPct) and rawLuck.bonusPct > 0 then rawLuck.bonusPct else 0,
		}
	end
	return {
		kind = if typeof(raw.kind) == "string" then raw.kind else "",
		total = if finite(raw.total) then raw.total else nil,
		rounded = raw.rounded == true,
		rarities = kept,
		pity = pity,
		luck = luck,
		restricted = raw.restricted == true,
	}
end

-- ===== Groupes =====

-- Chance commune à tous les objets (2 au moins), à 1e-9 près en relatif ; nil sinon.
function ChestOddsRules.SharedPct(items: { Item }): number?
	if #items < 2 then
		return nil
	end
	local first = items[1].pct
	for index = 2, #items do
		if math.abs(items[index].pct - first) > math.max(1e-12, first * 1e-9) then
			return nil
		end
	end
	return first
end

-- Groupes dans l'ordre de Config/Rarities (raretés inconnues à la fin, dans l'ordre reçu).
function ChestOddsRules.Groups(view: View): { Group }
	local groups: { Group } = {}
	for _, rarity in view.rarities do
		table.insert(groups, {
			rarity = rarity.rarity,
			known = RARITY_INDEX[rarity.rarity] ~= nil,
			pct = rarity.pct,
			shared = ChestOddsRules.SharedPct(rarity.items),
			items = rarity.items,
		})
	end
	local position: { [Group]: number } = {}
	for index, group in groups do
		position[group] = index
	end
	table.sort(groups, function(a: Group, b: Group): boolean
		local ia = RARITY_INDEX[a.rarity] or (1000 + position[a])
		local ib = RARITY_INDEX[b.rarity] or (1000 + position[b])
		return ia < ib
	end)
	return groups
end

-- Rareté la plus haute du coffre (hors Limited, à part de l'échelle) : la garantie qui la vise n'écrit pas « ou mieux ».
function ChestOddsRules.TopRarity(view: View): string?
	local top: string? = nil
	local topIndex = 0
	for _, rarity in view.rarities do
		local index = RARITY_INDEX[rarity.rarity]
		if index and rarity.rarity ~= "Limited" and rarity.pct > 0 and index > topIndex then
			top, topIndex = rarity.rarity, index
		end
	end
	return top
end

local function rarityName(id: string, rarityStrings: any?): string
	if RARITY_INDEX[id] == nil then
		return id
	end
	return RarityRevealRules.Name(id, rarityStrings)
end

local function rarityLabel(id: string, rarityStrings: any?): string
	if RARITY_INDEX[id] == nil then
		return id
	end
	return `{rarityName(id, rarityStrings)} {RarityRevealRules.Pips(id)}`
end

local function fill(template: string, values: { [string]: string | number }): string
	local result = string.gsub(template, "{(%w+)}", function(key: string): string?
		local value = values[key]
		return if value ~= nil then tostring(value) else nil
	end)
	return result
end

-- Note d'un objet déjà possédé : « déjà possédé → 60 éclats », ou « déjà possédé » sans nombre d'éclats ; nil sinon.
function ChestOddsRules.OwnedNote(item: Item, strings: any): string?
	if not item.owned then
		return nil
	end
	local shards = item.shards
	if shards and shards > 0 then
		return fill(strings.Owned, { n = ChestOddsRules.Group(shards, strings.IsEnglish == true) })
	end
	return strings.OwnedNoShards
end

-- Lignes de la liste « Détails » : pour chaque rareté, un en-tête (« Épique ◆◆◆◇◇◇ · 11 % » + « Chance de chaque
-- objet ci-dessous : 0,44 % » ou « 25 objets ») puis ses objets (nom, chance si elle diffère, 1 sur N, doublon).
-- strings : Strings.Odds (ou sa table English) ; rarityStrings : Strings.Rarity ; nameOf(id) : nom affiché.
function ChestOddsRules.Rows(view: View, strings: any, rarityStrings: any?, nameOf: (id: string) -> string): { Row }
	local english = strings.IsEnglish == true
	local rows: { Row } = {}
	for index, group in ChestOddsRules.Groups(view) do
		local detail: string
		if group.shared then
			detail = fill(strings.SharedPct, { pct = ChestOddsRules.Pct(group.shared, english) })
		elseif #group.items == 1 then
			detail = strings.ItemOne
		else
			detail = fill(strings.ItemCount, { n = #group.items })
		end
		table.insert(rows, {
			kind = "Group",
			rarity = group.rarity,
			title = fill(strings.GroupTitle, {
				rarity = rarityLabel(group.rarity, rarityStrings),
				pct = ChestOddsRules.Pct(group.pct, english),
			}),
			detail = if #group.items > 0 then detail else nil,
			pct = nil,
			owned = false,
			group = index,
		})
		for _, item in group.items do
			local notes: { string } = {}
			-- « déjà possédé → N éclats » en premier : la ligne est coupée en fin (relecture QA du 17/12).
			local owned = ChestOddsRules.OwnedNote(item, strings)
			if owned then
				table.insert(notes, owned)
			end
			-- « 1 sur N » de l'objet exact (serveur), sinon déduit du pourcentage (Limited : 1 sur 25 000) ; puis ses
			-- versions givrée et diamant givré (décision du 17/12 : les mêmes chiffres que le compteur de l'arène).
			local oneIn = item.oneIn or (if group.rarity == "Limited" then ChestOddsRules.OneIn(item.pct) else nil)
			if oneIn then
				table.insert(notes, fill(strings.OneIn, { n = ChestOddsRules.Group(oneIn, english) }))
			end
			if item.frostOneIn and strings.FrostOneIn then
				table.insert(notes, fill(strings.FrostOneIn, { n = ChestOddsRules.Group(item.frostOneIn, english) }))
			end
			if item.diamondOneIn and strings.DiamondOneIn then
				table.insert(
					notes,
					fill(strings.DiamondOneIn, { n = ChestOddsRules.Group(item.diamondOneIn, english) })
				)
			end
			table.insert(rows, {
				kind = "Item",
				rarity = group.rarity,
				title = nameOf(item.id),
				detail = if #notes > 0 then table.concat(notes, " · ") else nil,
				pct = if group.shared then nil else ChestOddsRules.Pct(item.pct, english),
				owned = item.owned,
				group = index,
			})
		end
	end
	return rows
end

-- Indices (dans `rows`) des en-têtes de groupe : sauts d'une rareté à l'autre (L1 / R1, croix gauche / droite).
function ChestOddsRules.GroupStarts(rows: { Row }): { number }
	local starts: { number } = {}
	for index, row in rows do
		if row.kind == "Group" then
			table.insert(starts, index)
		end
	end
	return starts
end

-- En-tête de groupe visé par un saut depuis la ligne `current` : direction -1 = groupe précédent (ou début du groupe
-- courant si on est dans ses objets), +1 = groupe suivant. Borné (jamais hors de la liste) ; nil si aucun groupe.
function ChestOddsRules.JumpTarget(rows: { Row }, current: number, direction: number): number?
	local starts = ChestOddsRules.GroupStarts(rows)
	if #starts == 0 then
		return nil
	end
	if direction > 0 then
		for _, start in starts do
			if start > current then
				return start
			end
		end
		return starts[#starts]
	end
	local target = starts[1]
	for _, start in starts do
		if start < current then
			target = start
		end
	end
	return target
end

-- ===== Garantie, chocolat, arrondi, restriction =====

-- Lignes de garantie (CHANCES_PAR_OBJET §4), toujours en chiffres : « Garanti : Épique ou mieux au plus tard au 10e
-- coffre (encore 4) » + « Où tu en es : 6 / 10 » ; garantie due à la prochaine ouverture : « Garantie active : cette
-- ouverture donne au moins un objet Épique ». + la chance de la prochaine ouverture si le serveur la donne.
function ChestOddsRules.PityLines(view: View, strings: any, rarityStrings: any?): { string }
	local lines: { string } = {}
	local pity = view.pity
	if pity == nil then
		return lines
	end
	local english = strings.IsEnglish == true
	local name = rarityName(pity.guarantee, rarityStrings)
	local who = if ChestOddsRules.TopRarity(view) == pity.guarantee
		then name
		else fill(strings.OrBetter, { rarity = name })
	local left = math.max(1, pity.threshold - pity.opens)
	if left <= 1 then
		table.insert(lines, fill(strings.PityActive, { rarity = name }))
	else
		table.insert(
			lines,
			fill(strings.PityDue, {
				rarity = who,
				nth = ChestOddsRules.Ordinal(pity.threshold, english),
				left = left,
			})
		)
		table.insert(
			lines,
			fill(strings.PityCount, { opens = math.min(pity.opens, pity.threshold), threshold = pity.threshold })
		)
	end
	if pity.pctNext then
		table.insert(
			lines,
			fill(strings.PityNextPct, { rarity = who, pct = ChestOddsRules.Pct(pity.pctNext, english) })
		)
	end
	return lines
end

-- Chocolat chaud de chance (CHANCES_PAR_OBJET §5) : « Chocolat de chance actif : chances mises à jour » + l'effet en
-- chiffres (« 2 tasses : +50 % de chances de variantes (givré, diamant) »). Vide sans chocolat.
function ChestOddsRules.LuckLines(view: View, strings: any): { string }
	local luck = view.luck
	if luck == nil then
		return {}
	end
	local lines = { strings.Luck }
	if luck.bonusPct > 0 then
		local template = if luck.cups == 1 then strings.LuckCup else strings.LuckCups
		table.insert(
			lines,
			fill(template, { n = luck.cups, pct = ChestOddsRules.Pct(luck.bonusPct, strings.IsEnglish == true) })
		)
	end
	return lines
end

-- Mention d'arrondi (obligatoire dès qu'une chance affichée est arrondie : `rounded` du serveur).
function ChestOddsRules.RoundedNote(view: View, strings: any): string?
	return if view.rounded then strings.Rounded else nil
end

function ChestOddsRules.Restricted(view: View?): boolean
	return view ~= nil and view.restricted
end

-- Zone d'achat de la fenêtre : « Buy » (bouton d'achat fourni et joueur non restreint), « Restricted » (message
-- bienveillant à la place des boutons d'achat ; les coffres GAGNÉS restent ouvrables ailleurs), « None ».
function ChestOddsRules.BuyArea(view: View?, canBuy: boolean): BuyArea
	if ChestOddsRules.Restricted(view) then
		return "Restricted"
	end
	return if canBuy then "Buy" else "None"
end

-- ===== Délai d'attente et repli (QA m-8, 2026-12-10) =====

-- Secondes d'attente de l'OddsView du serveur avant « Chances indisponibles pour le moment » et le repli.
ChestOddsRules.LoadTimeout = 5

-- Repli sur les chances PAR RARETÉ de la Config (Config/EconomyShop.Chests[i].odds, dix-millièmes entiers) quand le
-- serveur ne répond pas : une ligne par rareté, sans liste d'objets, sans garantie ni chocolat (ce sont les chances de
-- base, pas celles de la prochaine ouverture). Jamais d'achat sur ce repli (chances par objet absentes : la vue
-- appelle BuyArea avec canBuy = false). nil si `odds` est illisible ou vide.
function ChestOddsRules.FromConfig(kind: string, odds: any): View?
	if typeof(odds) ~= "table" then
		return nil
	end
	local raw: { any } = {}
	for _, id in RarityRevealRules.Ids() do
		local value = odds[id]
		if finite(value) and value > 0 then
			table.insert(raw, { rarity = id, pct = value / 100, items = {} })
		end
	end
	return ChestOddsRules.Sanitize({ kind = kind, rarities = raw, rounded = false, restricted = false })
end

-- Chance d'une ligne « 1 sur N » écrite en pourcentage (objet secret « en plus », QA m-4) : 100 / N, même arrondi que
-- les autres lignes (« 1 sur 13 000 » -> « 0,0076923 % »). « 0 % » si N est invalide.
function ChestOddsRules.OneInPct(n: any, english: boolean?): string
	if not finite(n) or n < 1 then
		return ChestOddsRules.Pct(0, english)
	end
	return ChestOddsRules.Pct(100 / math.floor(n), english)
end

-- Lignes courtes du panneau du menu des coffres (une par rareté + la 1re ligne de garantie + le chocolat) :
-- `oddsLine` = Strings.Chest.OddsLine (« {rarity} : {pct} »).
function ChestOddsRules.SummaryLines(view: View, strings: any, rarityStrings: any?, oddsLine: string): { string }
	local english = strings.IsEnglish == true
	local lines: { string } = {}
	for _, group in ChestOddsRules.Groups(view) do
		table.insert(
			lines,
			fill(
				oddsLine,
				{ rarity = rarityLabel(group.rarity, rarityStrings), pct = ChestOddsRules.Pct(group.pct, english) }
			)
		)
	end
	local pity = ChestOddsRules.PityLines(view, strings, rarityStrings)
	if pity[1] then
		table.insert(lines, pity[1])
	end
	local luck = ChestOddsRules.LuckLines(view, strings)
	if luck[1] then
		table.insert(lines, luck[1])
	end
	return lines
end

-- Somme des chances par objet telles qu'affichées (lecture des textes arrondis) : contrôle des tests (écart à 100 %
-- borné par l'arrondi, CHANCES_PAR_OBJET §2.3). Raretés sans objets : leur chance.
function ChestOddsRules.DisplayedTotal(view: View): number
	local total = 0
	for _, rarity in view.rarities do
		if #rarity.items == 0 then
			total += rarity.pct
		end
		for _, item in rarity.items do
			local text = ChestOddsRules.Pct(item.pct, true)
			local number = tonumber((string.gsub(text, "%%", ""))) or 0
			total += number
		end
	end
	return total
end

return table.freeze(ChestOddsRules)
