--!strict
-- ChestOdds.spec : chances PAR OBJET des coffres du lancement (Utilities/ChestOddsRules ; docs/design/CHANCES_PAR_OBJET.md §2 à §9), coffres de glace des cadeaux (DEC-119, DEC-120 : Utilities/DailyRules.IceGift, ChestRules plancher Épique), Limited de coffre (lignes disjointes, garde-fou du déjà possédé), PolicyService (restricted, achat refusé, coffres gagnés ouvrables), prix avec la courbe B, LiveChecks. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local ChestOddsRules = require(ReplicatedStorage.Shared.Utilities.ChestOddsRules)
local ChestOpenRules = require(ReplicatedStorage.Shared.Utilities.ChestOpenRules)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local DailyRules = require(ReplicatedStorage.Shared.Utilities.DailyRules)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PolicyRules = require(ReplicatedStorage.Shared.Utilities.PolicyRules)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local SEED = 20_261_210
local LIMITEDS = { "LtdCometIce", "LtdTestB", "LtdTestC", "LtdTestD", "LtdTestE" } -- 5 Limited de test (§3)

local function pityZero(): { number }
	return table.create(LiveChecks.PityCount(), 0)
end

local function input(kind: string, overrides: { [string]: any }?): any
	local value: { [string]: any } = {
		kind = kind,
		pity = pityZero(),
		owned = {},
		charges = {},
		luck = nil,
		globe = false,
		restricted = false,
	}
	for key, inner in overrides or {} do
		value[key] = inner
	end
	return value
end

local function group(view: Chest.OddsView, rarity: string): Chest.OddsViewRarity?
	for _, entry in view.rarities do
		if entry.rarity == rarity then
			return entry
		end
	end
	return nil
end

local function itemPct(view: Chest.OddsView, rarity: string): number?
	local entry = group(view, rarity)
	return if entry and #entry.items > 0 then entry.items[1].pct else nil
end

-- Écart permis : une unité de la dernière décimale affichée (§9, 1er critère).
local function NearShown(actual: number?, expected: number, label: string)
	assert(actual ~= nil, `{label} : ligne absente`)
	local k = if expected >= 1 then 0 else -math.floor(math.log10(expected))
	Near(actual, expected, 1.01 / 10 ^ (k + 4), label)
end

-- Pitié : compteur `value` à l'indice `index` de la règle du genre.
local function pityWith(kind: Chest.ChestKind, index: number, value: number): { number }
	local pity = pityZero()
	local start = ChestRules.PityRange(kind)
	pity[start + index - 1] = value
	return pity
end

local function draw(kind: string, state: any, pity: { number }, rng: Random, pool: { string }?): Chest.ChestDraw?
	local chestKind, floor = ChestOddsRules.Resolve(kind)
	return ChestRules.Draw(
		chestKind :: Chest.ChestKind,
		state,
		{ pity = pity, globe = false, secretsOwned = state.owned, iceFloor = floor, limitedPool = pool },
		rng
	)
end

local function emptyState(): any
	return { owned = {}, stars = {}, frost = {}, diamonds = {}, charges = {} }
end

return function(test: TestKit.TestFn)
	test("somme EXACTE de 100 avant arrondi : 6 coffres × 0 à 5 Limited possédés (calcul en entiers)", function()
		for _, kind in ChestOddsRules.ViewKinds do
			for ownedCount = 0, #LIMITEDS do
				local owned: { [string]: boolean } = {}
				for index = 1, ownedCount do
					owned[LIMITEDS[index]] = true
				end
				local view, exact = ChestOddsRules.View(input(kind, { owned = owned, limitedPool = LIMITEDS }))
				assert(view ~= nil and exact ~= nil, `{kind} : vue absente`)
				Equal(
					exact.sum,
					exact.denominator,
					`{kind}, {ownedCount} Limited possédés : numérateurs = dénominateur`
				)
				Equal(view.total, 100, `{kind} : total exact`)
				True(exact.denominator < 2 ^ 53, `{kind} : dénominateur sous 2^53`)
				-- Somme des chances AFFICHÉES : dans la borne d'arrondi (§2.3 : 0,002 point au plus, plafond 0,01).
				local shown = 0
				for _, entry in view.rarities do
					for _, item in entry.items do
						shown += item.pct
					end
				end
				Near(shown, 100, 0.01, `{kind} : total affiché proche de 100`)
				local limitedGroup = group(view, "Limited")
				local left = #LIMITEDS - ownedCount
				if left == 0 then
					Nil(limitedGroup, `{kind} : aucun groupe Limited quand tout est possédé`)
				else
					assert(limitedGroup ~= nil, `{kind} : groupe Limited`)
					Equal(#limitedGroup.items, left, `{kind} : une ligne par Limited NON possédé`)
					for _, item in limitedGroup.items do
						True(not owned[item.id], `{kind} : Limited possédé jamais affiché ({item.id})`)
					end
				end
			end
		end
	end)

	-- DEC-161 (2026-12-11) : liste de lancement (n = 7/8/9/9/6/5 tirables, exception motoneige comprise, braise Mythique incluse) et AUCUN
	-- Limited de coffre à la sortie (Config.ChestLimitedIds vide) ; N gardé pour leur retour (pin 25 000, alpin 12 500,
	-- sommet 6 000, aurore 3 000). Valeurs : (1 - L/N) × poids / 10 000 / n(r) × 100 (recalculées en fractions exactes,
	-- même formule que tools/validation/economy_chest_launch_sim.item_table).
	test("valeurs du §3 (liste de lancement sans Limited, puis 5 Limited de test)", function()
		local launch = ChestOddsRules.View(input("Pine")) :: Chest.OddsView
		Nil(group(launch, "Limited"), "sortie : aucun groupe Limited (DEC-161 point 2), ni vide ni « bientôt »")
		-- DEC-189 : coffre unique au palier 0 (70 / 20 / 7 / 2,4 / 0,5 / 0,1 %).
		NearShown(itemPct(launch, "Common"), 10, "pin, Commun")
		NearShown(itemPct(launch, "Rare"), 2.5, "pin, Rare")
		NearShown(itemPct(launch, "Epic"), 0.77778, "pin, Épique")
		NearShown(itemPct(launch, "Legendary"), 0.26667, "pin, Légendaire")
		NearShown(itemPct(launch, "Mythic"), 0.083333, "pin, Mythique (0,5 % ÷ 6)")
		NearShown(itemPct(launch, "Divine"), 0.02, "pin, Divin (0,1 % ÷ 5)")
		True(launch.rounded, "pin : lignes arrondies, mention obligatoire")
		local pine5 = ChestOddsRules.View(input("Pine", { limitedPool = LIMITEDS })) :: Chest.OddsView
		NearShown(itemPct(pine5, "Common"), 9.998, "pin (5 Limited), Commun")
		NearShown(itemPct(pine5, "Legendary"), 0.26661, "pin (5 Limited), Légendaire")
		NearShown(itemPct(pine5, "Limited"), 0.004, "pin, Limited 1 sur 25 000")
		local alpine5 = ChestOddsRules.View(input("Alpine", { limitedPool = LIMITEDS })) :: Chest.OddsView
		NearShown(itemPct(alpine5, "Common"), 7.854, "alpin, Commun")
		NearShown(itemPct(alpine5, "Divine"), 0.019992, "alpin, Divine")
		NearShown(itemPct(alpine5, "Limited"), 0.008, "alpin, Limited 1 sur 12 500")
		local summit5 = ChestOddsRules.View(input("Summit", { limitedPool = LIMITEDS })) :: Chest.OddsView
		NearShown(itemPct(summit5, "Rare"), 4.9958, "sommet, Rare")
		NearShown(itemPct(summit5, "Limited"), 0.016667, "sommet, Limited 1 sur 6 000")
		local glow5 = ChestOddsRules.View(input("Glow", { limitedPool = LIMITEDS })) :: Chest.OddsView
		NearShown(itemPct(glow5, "Epic"), 4.2152, "aurore, Épique")
		NearShown(itemPct(glow5, "Limited"), 0.033333, "aurore, Limited 1 sur 3 000")
		Nil(group(glow5, "Common"), "aurore : aucun Commun")
	end)

	test(
		"DEC-119 : coffre de glace Épique ou mieux (1er cadeau) et clé de glace (2e) ; plancher, ni pitié ni secret",
		function()
			local epic = ChestOddsRules.View(input("IceEpic")) :: Chest.OddsView
			Nil(group(epic, "Common"))
			Nil(group(epic, "Rare"))
			-- DEC-161 : aucun Limited de coffre à la sortie : chances de IceChestEpicOdds telles quelles.
			Nil(group(epic, "Limited"), "aucun groupe Limited")
			Near((group(epic, "Epic") :: any).pct, 47.5, 2e-4, "Épique 47,5 %")
			Near((group(epic, "Legendary") :: any).pct, 32.5, 2e-4)
			Near((group(epic, "Mythic") :: any).pct, 13.75, 2e-4)
			Near((group(epic, "Divine") :: any).pct, 6.25, 2e-4)
			NearShown(itemPct(epic, "Epic"), 5.2778, "Épique par objet (9 tirables)")
			NearShown(itemPct(epic, "Legendary"), 3.6111, "Légendaire par objet (9 tirables)")
			Nil(epic.pity, "coffre de glace : aucune pitié")
			local key = ChestOddsRules.View(input("IceKey")) :: Chest.OddsView
			Nil(group(key, "Epic"), "clé de glace : Légendaire ou mieux")
			NearShown(itemPct(key, "Legendary"), 6.8783, "clé, Légendaire")
			NearShown(itemPct(key, "Divine"), 2.381, "clé, Divine")
			local epic5 = ChestOddsRules.View(input("IceEpic", { limitedPool = LIMITEDS })) :: Chest.OddsView
			NearShown(itemPct(epic5, "Epic"), 5.269, "glace Épique+ (5 Limited), Épique")
			NearShown(itemPct(epic5, "Limited"), 0.033333, "glace : Limited aux chances de l'aurore")
			-- Tirages forcés (graine fixe) : jamais sous Épique ; répartition 47,5 / 32,5 / 13,75 / 6,25 % ± 4 écarts-types ;
			-- compteurs de pitié inchangés, aucun objet secret.
			local rng = Random.new(SEED)
			local pity = pityWith("Glow", 1, 7)
			local counts: { [string]: number } = {}
			local runs = 4_000
			for _ = 1, runs do
				local result = draw("IceEpic", emptyState(), pity, rng) :: Chest.ChestDraw
				True(ChestRules.Rank(result.rarity) >= ChestRules.Rank("Epic"), "jamais sous Épique")
				Nil(result.secret, "aucun objet secret")
				Equal(result.nextPity[ChestRules.PityRange("Glow")], 7, "pitié inchangée")
				counts[result.rarity] = (counts[result.rarity] or 0) + 1
			end
			for rarity, p in { Epic = 0.475, Legendary = 0.325, Mythic = 0.1375, Divine = 0.0625 } do
				local sigma = math.sqrt(runs * p * (1 - p))
				Near(counts[rarity] or 0, runs * p, 4 * sigma, `répartition {rarity}`)
			end
			local odds = ChestRules.Odds("Glow", { pity = pity, globe = false, secretsOwned = {}, iceFloor = "Epic" })
			assert(odds ~= nil, "table du coffre de glace")
			Equal(odds.total, 8_000, "IceChestEpicOdds : total 8 000")
			Equal(odds.secretOneIn, 0)
			Nil(odds.pityFloor)
			Equal(odds.iceFloor, "Epic")
			Nil(ChestRules.IceWeights("Rare"), "plancher inconnu refusé")
		end
	)

	test(
		"DEC-119 / DEC-120 (§11 du 2026-12-10 soir) : n° 1 sans glace, n° 2 (Épique+ SEUL), n° 3 (clé SEULE), n° 14 (clé EN PLUS)",
		function()
			Nil((DailyRules.IceGift(0)), "1er cadeau : aucun coffre de glace (celui de Marcel en tient lieu)")
			local floor, alone = DailyRules.IceGift(1)
			Equal(floor, "Epic")
			Equal(alone, true, "2e cadeau : le coffre Épique+ seul, ni Fête ni argent")
			floor, alone = DailyRules.IceGift(2)
			Equal(floor, "Legendary")
			Equal(alone, true, "3e cadeau : la clé seule, ni Fête ni argent")
			for opened = 3, 12 do
				Nil((DailyRules.IceGift(opened)), `cadeau n° {opened + 1} : aucun coffre de glace`)
			end
			floor, alone = DailyRules.IceGift(13)
			Equal(floor, "Legendary", "DEC-120 : clé de glace du 14e cadeau gardée")
			Equal(alone, false, "14e : en plus du cadeau du cycle")
			Nil((DailyRules.IceGift(14)))
			Nil((DailyRules.IceGift(29)), "30e : rien en plus")
			Nil((DailyRules.IceGift(0 / 0)))
			Nil((DailyRules.IceGift(-1)))
			local gift = { day = 2, cents = 1_500, party = 1, speed = 1, decor = "Common" }
			local only = DailyRules.WithIce(gift, "Legendary", true)
			Equal(only.ice, "Legendary")
			Equal(only.cents, 0)
			Equal(only.party, 0, "la Fête du cycle n'est pas donnée")
			Equal(only.speed, 0)
			Nil(only.decor)
			Equal(gift.cents, 1_500, "copie : l'entrée n'est pas modifiée")
			local extra = DailyRules.WithIce(gift, "Legendary", false)
			Equal(extra.cents, 1_500, "14e : le cycle reste")
			Equal(extra.party, 1)
			-- Profil neuf (DEC-156) : le 1er cadeau = la Fête de 300 s + le lagopède offert ; ni cagnotte ni glace.
			local daily = { nextDay = 1, cycle = 0, streak = 0, lastAt = 0, refCentsPerMin = 0, decorsOwed = {} }
			local ok, _, _, first = DailyRules.Open(daily :: any, 1_800_000_000)
			True(ok and first ~= nil)
			Equal((first :: any).cents, 0, "1er cadeau : cagnotte de Steve retirée")
			Equal((first :: any).partyNow, 300, "1er cadeau : Fête de 300 s à l'ouverture")
			Equal(((first :: any).items or {})[1], "PalPtarmigan", "1er cadeau : lagopède offert")
			Nil((first :: any).ice)
			Nil((first :: any).chests, "1er cadeau : plus de coffre en pin")
			-- Un plancher non seul (14e) garde le cycle, Fête lancée comprise.
			local withIce = DailyRules.WithIce(first :: any, "Legendary", false)
			Equal(withIce.cents, 0)
			Equal(withIce.partyNow, 300)
			Equal(withIce.ice, "Legendary")
			Equal(EconomyShop.IceKeyMilestones[1], 14, "Config : DEC-120")
		end
	)

	test("pitié : table de la garantie due, ligne montrée, chance de la prochaine ouverture", function()
		-- Alpin, compteur Épique+ à 9 : la 10e ouverture garantit Épique ou mieux (§4).
		local due = ChestOddsRules.View(input("Alpine", { pity = pityWith("Alpine", 1, 9) })) :: Chest.OddsView
		Nil(group(due, "Common"), "garantie : Commun retiré")
		Nil(group(due, "Rare"), "garantie : Rare retiré")
		NearShown(itemPct(due, "Epic"), 8.1481, "alpin, garantie Épique : Épique par objet")
		NearShown(itemPct(due, "Divine"), 0.13333, "alpin, garantie Épique : Divine par objet")
		local pity = due.pity :: Chest.OddsViewPity
		Equal(pity.guarantee, "Epic")
		Equal(pity.threshold, 10)
		Equal(pity.opens, 9)
		Equal(pity.pctNext, 100, "garantie due : 100 %")
		Equal(due.total, 100)
		-- Après l'ouverture (compteur remis à 0) : retour à la table normale.
		local normal = ChestOddsRules.View(input("Alpine")) :: Chest.OddsView
		True(group(normal, "Common") ~= nil, "table normale")
		local p = normal.pity :: Chest.OddsViewPity
		Equal(p.guarantee, "Epic", "la garantie la plus proche")
		Equal(p.opens, 0)
		-- DEC-161 : aucun Limited de coffre à la sortie : 15 % exactement (1 500 / 10 000).
		Near(p.pctNext :: number, 15, 2e-4, "Épique ou mieux : 15 % (1 500 / 10 000)")
		-- Compteurs (6, 10) : Épique+ tombe dans 3 ouvertures, Légendaire+ dans 29 : la ligne montre Épique+.
		local both = pityWith("Alpine", 1, 6)
		both[ChestRules.PityRange("Alpine") + 1] = 10
		local near = ChestOddsRules.View(input("Alpine", { pity = both })) :: Chest.OddsView
		Equal((near.pity :: any).guarantee, "Epic")
		Equal((near.pity :: any).opens, 6)
		-- Compteur Légendaire+ à 39 : garantie Légendaire (la plus haute due).
		local legend = ChestOddsRules.View(input("Alpine", { pity = pityWith("Alpine", 2, 39) })) :: Chest.OddsView
		Nil(group(legend, "Epic"))
		NearShown(itemPct(legend, "Legendary"), 9.1667, "alpin, garantie Légendaire")
		Equal((legend.pity :: any).guarantee, "Legendary")
		Equal((legend.pity :: any).threshold, 40)
		-- La table montrée est celle du tirage : 2 000 tirages à compteur 9 ne donnent jamais sous Épique.
		local rng = Random.new(SEED)
		for _ = 1, 2_000 do
			local result = draw("Alpine", emptyState(), pityWith("Alpine", 1, 9), rng) :: Chest.ChestDraw
			True(ChestRules.Rank(result.rarity) >= ChestRules.Rank("Epic"))
		end
	end)

	test("chocolat de chance : chances des objets inchangées, luck en chiffres, givré et diamant à jour", function()
		local plain = ChestOddsRules.View(input("Glow")) :: Chest.OddsView
		Nil(plain.luck, "sans chocolat : aucune ligne")
		local cocoa = ChestOddsRules.View(input("Glow", {
			luck = { aurora = false, cocoaCups = 2, eveningPct = 0 },
		})) :: Chest.OddsView
		local luck = cocoa.luck :: Chest.OddsViewLuck
		Equal(luck.cups, 2)
		Equal(luck.bonusPct, 50, "+25 % par tasse")
		for index, entry in plain.rarities do
			Equal(
				cocoa.rarities[index].pct,
				entry.pct,
				`{entry.rarity} : le chocolat ne change pas la chance d'un objet`
			)
		end
		local one = ChestOddsRules.View(input("Glow", { luck = { aurora = false, cocoaCups = 1, eveningPct = 0 } }))
		Equal(((one :: any).luck :: any).bonusPct, 25)
		local tooMany = ChestOddsRules.View(input("Glow", { luck = { aurora = false, cocoaCups = 9, eveningPct = 0 } }))
		Equal(((tooMany :: any).luck :: any).cups, EconomyShop.Surprises.CocoaMaxCups, "tasses bornées")
		-- §9 : 2 tasses -> givré 3,00 %, diamant 1 sur 667 ; 1 tasse -> 2,50 %, 1 sur 800 (chances tirées = ChestState).
		local two = ChestRules.Odds("Glow", {
			pity = pityZero(),
			globe = false,
			secretsOwned = {},
			luck = { aurora = false, cocoaCups = 2, eveningPct = 0 },
		}) :: any
		Equal(two.frostPpm, 30_000)
		Equal(two.diamondOneIn, 667)
		local single = ChestRules.Odds("Glow", {
			pity = pityZero(),
			globe = false,
			secretsOwned = {},
			luck = { aurora = false, cocoaCups = 1, eveningPct = 0 },
		}) :: any
		Equal(single.frostPpm, 25_000)
		Equal(single.diamondOneIn, 800)
	end)

	test(
		"objets possédés : doublon gardé avec ses éclats ; potion sous 10 charges sans éclats ; Limited retiré",
		function()
			local pool = ChestRules.Pool("Rare") :: { string }
			local rareId = pool[1]
			local owned = { [rareId] = true, PotionLuckCocoa = true }
			local view =
				ChestOddsRules.View(input("Pine", { owned = owned, charges = { PotionLuckCocoa = 3 } })) :: Chest.OddsView
			local base = ChestOddsRules.View(input("Pine")) :: Chest.OddsView
			local rare = group(view, "Rare") :: Chest.OddsViewRarity
			for _, item in rare.items do
				if item.id == rareId then
					Equal(item.owned, true)
					Equal(
						item.shards,
						EconomyShop.DuplicateShards.Rare,
						"déjà possédé -> éclats d'un doublon Rare"
					)
				else
					Equal(item.owned, false)
					Nil(item.shards)
				end
			end
			Equal(#rare.items, #(group(base, "Rare") :: any).items, "doublon : la ligne reste")
			Equal(rare.pct, (group(base, "Rare") :: any).pct, "doublon : chances inchangées")
			local function cocoaLine(v: Chest.OddsView): Chest.OddsViewItem?
				for _, item in (group(v, "Common") :: any).items do
					if item.id == "PotionLuckCocoa" then
						return item
					end
				end
				return nil
			end
			local cocoa = cocoaLine(view) :: Chest.OddsViewItem
			Equal(cocoa.owned, true)
			Nil(cocoa.shards, "potion à 3 charges : +1 charge, pas d'éclats")
			local full = ChestOddsRules.View(input("Pine", {
				owned = { PotionLuckCocoa = true },
				charges = { PotionLuckCocoa = EconomyShop.Surprises.PotionStackMax },
			})) :: Chest.OddsView
			Equal(
				(cocoaLine(full) :: any).shards,
				EconomyShop.DuplicateShards.Common,
				"potion à 10 charges : ses éclats"
			)
			-- Limited possédé : sa ligne disparaît, m passe de 5 à 4, les raretés sont recalculées (1 - 4 / 25 000).
			local four =
				ChestOddsRules.View(input("Pine", { owned = { LtdCometIce = true }, limitedPool = LIMITEDS })) :: Chest.OddsView
			local limited = group(four, "Limited") :: Chest.OddsViewRarity
			Equal(#limited.items, 4)
			for _, item in limited.items do
				True(item.id ~= "LtdCometIce", "Limited possédé absent")
			end
			NearShown(itemPct(four, "Common"), 9.9984, "pin, m = 4 : Commun recalculé")
			NearShown(itemPct(four, "Epic"), 0.77765, "pin, m = 4 : Épique recalculé")
		end
	)

	test("Limited : jamais un 2e exemplaire ; garde-fou d'Apply (éclats, aucun numéro, anomalie)", function()
		-- 100 000 tirages forcés (graine fixe) du coffre de l'aurore (1 sur 3 000, DEC-156) avec LtdCometIce possédé.
		local rng = Random.new(SEED)
		local state = emptyState()
		state.owned.LtdCometIce = true
		local limitedDraws = 0
		for _ = 1, 100_000 do
			local result = draw("Glow", state, pityZero(), rng, LIMITEDS) :: Chest.ChestDraw
			True(result.item ~= "LtdCometIce", "jamais LtdCometIce")
			if result.rarity == "Limited" then
				limitedDraws += 1
				Equal(result.variant, "Normal", "Limited : aucune variante")
			end
		end
		True(limitedDraws > 0, "des Limited sortent bien (4 sur 3 000)")
		Near(limitedDraws, 100_000 * 4 / 3_000, 4 * math.sqrt(100_000 * 4 / 3_000), "4 / 3 000 des tirages")
		-- Garde-fou (§7, §9) : Apply forcé d'un Limited déjà possédé.
		local forced: Chest.ChestDraw = {
			kind = "Glow",
			rarity = "Limited",
			item = "LtdCometIce",
			duplicate = false,
			shards = 0,
			pity = false,
			nextPity = pityZero(),
			variant = "Normal",
			frostNew = false,
			diamondNew = false,
			stars = 0,
			starAdded = false,
			secret = nil,
			chargeAdded = false,
		}
		local applied = ChestRules.Apply(state, 40, forced) :: ChestRules.Applied
		Equal(applied.anomaly, "LimitedOwned")
		Equal(applied.shards, 40 + ChestRules.LimitedOwnedShards, "+1 000 éclats")
		Equal(ChestRules.LimitedOwnedShards, 1_000)
		Equal(applied.guardShards, 1_000)
		Nil(applied.diamonds.LtdCometIce, "aucun numéro")
		Equal(applied.owned.LtdCometIce, true)
		Nil(applied.owned.SecretLantern, "aucun secret tiré : rien d'autre")
		-- Relecture QA m-7 : un objet secret tiré au même coup que le garde-fou est POSSÉDÉ (chemin d'anomalie).
		local withSecret = table.clone(forced)
		withSecret.secret = "SecretLantern"
		local guarded = ChestRules.Apply(state, 40, withSecret) :: ChestRules.Applied
		Equal(guarded.anomaly, "LimitedOwned")
		Equal(guarded.owned.SecretLantern, true, "m-7 : le secret est possédé, même dans le chemin d'anomalie")
		Nil(state.owned.SecretLantern, "l'état d'entrée n'est pas muté")
		-- Un Limited non possédé passe normalement (1er exemplaire) ; aucune anomalie.
		local fresh = ChestRules.Apply(emptyState(), 0, forced) :: ChestRules.Applied
		Nil(fresh.anomaly)
		Equal(fresh.owned.LtdCometIce, true)
		Equal(fresh.shards, 0)
		-- Coffre de glace par le lot (OpenIce) : plancher respecté, aucune réserve décomptée, aucune anomalie.
		local batch = ChestOpenRules.Batch({
			kind = "Glow",
			count = 1,
			stock = 1,
			state = emptyState(),
			shards = 0,
			pity = pityZero(),
			history = {},
			bag = {},
			equip = {},
			now = 1_800_000_000,
			globe = false,
			iceFloor = "Legendary",
		}, Random.new(SEED))
		Equal(batch.opened, 1)
		True(ChestRules.Rank(batch.results[1].rarity) >= ChestRules.Rank("Legendary"), "clé de glace : Légendaire+")
		Equal(#batch.anomalies, 0)
	end)

	test(
		"PolicyService : restricted vrai pour un joueur restreint ; achat en € refusé ; coffres gagnés ouvrables",
		function()
			local view = ChestOddsRules.View(input("IceEpic", { restricted = true })) :: Chest.OddsView
			Equal(view.restricted, true, "restreint : drapeau d'affichage")
			Equal(view.total, 100, "restreint : les chances restent affichées (coffre gagné)")
			Equal((ChestOddsRules.View(input("Pine")) :: any).restricted, false)
			-- Refus serveur de l'achat (RegionPolicyService.CheckPaidChest) : inconnu ou restreint -> "RegionRestricted".
			Equal(PolicyRules.PaidChestRefusal(nil), "RegionRestricted", "réponse inconnue : prudence")
			local state = PolicyRules.NewState()
			Equal(PolicyRules.PaidChestRefusal(state), "RegionRestricted", "réponse pas encore arrivée")
			state.known = true
			state.restricted = true
			Equal(PolicyRules.PaidChestRefusal(state), "RegionRestricted")
			state.restricted = false
			Nil(PolicyRules.PaidChestRefusal(state), "autorisé")
			-- L'ouverture d'un coffre gagné ne lit pas PolicyService : le lot ne dépend d'aucun drapeau de région.
			local batch = ChestOpenRules.Batch({
				kind = "Pine",
				count = 1,
				stock = 1,
				state = emptyState(),
				shards = 0,
				pity = pityZero(),
				history = {},
				bag = {},
				equip = {},
				now = 1_800_000_000,
				globe = false,
			}, Random.new(SEED))
			Equal(batch.opened, 1)
		end
	)

	test(
		"Remote ChestOddsRequest : intention seule (genre de la liste fermée), débit ; ChestOdds serveur -> client",
		function()
			for _, kind in ChestOddsRules.ViewKinds do
				True(ChestOddsRules.ValidRequest(kind), kind)
			end
			for _, bad in { "Golden", "pine", "Ice", 1, 0 / 0, math.huge, true, {} :: any } do
				Equal(ChestOddsRules.ValidRequest(bad), false, tostring(bad))
			end
			Equal(ChestOddsRules.ValidRequest(), false, "argument absent")
			Equal(ChestOddsRules.ValidRequest("Pine", 3), false, "un seul argument")
			local request = Network.Remotes.ChestOddsRequest
			Equal(request.direction, "ToServer")
			True(request.rateLimit ~= nil, "débit par seau")
			local reply = Network.Remotes.ChestOdds
			Equal(reply.direction, "ToClient")
			Nil(reply.rateLimit)
			Equal((Network.Names :: any).ChestOddsRequest, "ChestOddsRequest")
			Equal((Network.Names :: any).ChestOdds, "ChestOdds")
		end
	)

	test(
		"arrondi §2.3 : k + 4 décimales ; prix des coffres (courbe B éteinte : Config ; allumée : sig2)",
		function()
			Equal(ChestOddsRules.Round(100 * 8_600 / 10_000 / 28), 3.0714)
			Equal(ChestOddsRules.Round(100 / 12_000), 0.0083333)
			Equal(ChestOddsRules.Round(100 / 50_000), 0.002)
			Equal(ChestOddsRules.Round(1.9), 1.9)
			Equal(ChestOddsRules.Round(100), 100)
			Equal(ChestOddsRules.Round(0), 0)
			Equal(ChestOddsRules.Round(0 / 0), 0)
			for _, spec in EconomyShop.Chests do
				if not RenownRules.Enabled then
					Equal(ChestRules.PriceCents(spec.kind, 5), spec.price, `{spec.kind} : prix de la Config (palier 0)`)
				end
			end
			Nil(ChestRules.PriceCents("Golden" :: any, 0))
			-- 15/12 : jamais moins que ses minutes de vraie recette (DEC-189 : Pine 1,5 min de 12 M €/min = 18 M €).
			Equal(ChestRules.PriceCents("Pine", 5, 12_000_000), 18_000_000)
			Equal(ChestRules.PriceCents("Glow", 5, 12_000_000), 240_000_000)
			Equal(ChestRules.PriceCents("Pine", 5, 1), ChestRules.PriceCents("Pine", 5), "petite recette : prix de base")
			-- Courbe B (COFFRES_V7 §21.2) : palier 2 = 2 500 / 7 500 / 22 000 / 60 000 €.
			local minutes = EconomyRenown.ShopMinutes.Chests
			Equal(RenownRules.ShopPriceCents(minutes.Pine, 2), 450_000) -- DEC-189 : 1,5 min
			Equal(RenownRules.ShopPriceCents(minutes.Alpine, 2), 750_000)
			Equal(RenownRules.ShopPriceCents(minutes.Summit, 2), 2_200_000)
			Equal(RenownRules.ShopPriceCents(minutes.Glow, 2), 6_000_000)
		end
	)

	test(
		"LiveChecks : plancher Épique accepté pour IceChestEpicOdds ; Rare refusé ; FirstGiftIce, Limited",
		function()
			local function thaw(value: any): any
				if typeof(value) ~= "table" then
					return value
				end
				local copy = {}
				for key, inner in value do
					copy[key] = thaw(inner)
				end
				return copy
			end
			local function problemsWith(edit: (any) -> ()): { string }
				local c = thaw(EconomyShop)
				c.Provisional = false
				edit(c)
				return LiveChecks.Chests(c)
			end
			Equal(#problemsWith(function() end), 0, "Config du lancement : aucun problème")
			True(#problemsWith(function(c)
				c.IceChestEpicOdds.Rare = 100
			end) > 0, "Rare sous le plancher Épique : refusé")
			True(#problemsWith(function(c)
				c.FirstGiftIce[1] = "Rare"
			end) > 0, "plancher de cadeau inconnu")
			True(#problemsWith(function(c)
				c.IceKeyMilestones = { 3 }
			end) > 0, "clé en plus sur un cadeau déjà de glace (table à trous : plus grand index 3)")
			True(#problemsWith(function(c)
				c.FirstGiftIce[0.5] = "Epic"
			end) > 0, "index de cadeau non entier refusé")
			True(#problemsWith(function(c)
				c.ChestLimitedIds = { "PotionLuckCocoa" }
			end) > 0, "Limited de coffre qui n'est pas un Limited")
			True(#problemsWith(function(c)
				c.ChestLimitedOneIn.Pine = 0
			end) > 0, "1 sur 0 refusé")
		end
	)
end
