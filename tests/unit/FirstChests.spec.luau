--!strict
-- FirstChests.spec : premiers coffres sans doublon (DEC-156 ; COLLECTION_LANCEMENT §7) : coffre de Marcel Légendaire ou mieux (Config/EarlyMoments), coffres de glace des 2e et 3e cadeaux (DailyRules.IceNoDuplicate), tirage parmi les objets NON possédés (ChestRules.UnownedPools), écran des chances = tirage (ChestOddsRules, noDuplicate), Limited de coffre (aucun à la sortie, DEC-161 ; retour à 3 objets, N ÷ 2). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Chest = require(Shared.Types.Chest)
local ChestOddsRules = require(Shared.Utilities.ChestOddsRules)
local ChestRules = require(Shared.Utilities.ChestRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyShop = require(Shared.Config.EconomyShop)
local LaunchPool = require(Shared.Utilities.LaunchPool)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local SEED = 20_261_211

local function pityZero(): { number }
	return table.create(LiveChecks.PityCount(), 0)
end

local function drawable(rarity: string): { string }
	local out: { string } = {}
	for _, item in LaunchPool.Drawable(EconomyShop.Items) do
		if item.rarity == rarity then
			table.insert(out, item.id)
		end
	end
	return out
end

local function state(owned: { [string]: boolean }): any
	return { owned = owned, stars = {}, frost = {}, diamonds = {}, charges = {} }
end

local function context(owned: { [string]: boolean }, noDuplicate: boolean?): ChestRules.OddsContext
	return {
		pity = pityZero(),
		globe = false,
		secretsOwned = owned,
		iceFloor = "Legendary",
		noDuplicate = noDuplicate,
	}
end

local function viewInput(owned: { [string]: boolean }, noDuplicate: boolean?): any
	return {
		kind = "IceKey",
		pity = pityZero(),
		owned = owned,
		charges = {},
		luck = nil,
		globe = false,
		restricted = false,
		noDuplicate = noDuplicate,
	}
end

return function(test: TestKit.TestFn)
	test("Config : Marcel Légendaire+ sans doublon ; 2e et 3e cadeaux sans doublon ; 14e normal", function()
		Equal(EarlyMoments.Chest.IceFloor, "Legendary", "DEC-155 : coffre de Marcel Légendaire ou mieux")
		Equal(EarlyMoments.Chest.NoDuplicate, true)
		True(ChestRules.IceWeights(EarlyMoments.Chest.IceFloor) ~= nil, "plancher connu des coffres de glace")
		Equal(EconomyShop.FirstChestsNoDuplicate, true)
		True(not DailyRules.IceNoDuplicate(0), "1er cadeau : aucun coffre de glace")
		True(DailyRules.IceNoDuplicate(1), "2e cadeau : Épique+ sans doublon")
		True(DailyRules.IceNoDuplicate(2), "3e cadeau : clé sans doublon")
		True(not DailyRules.IceNoDuplicate(3))
		True(not DailyRules.IceNoDuplicate(13), "clé du 14e : tirage normal")
		True(not DailyRules.IceNoDuplicate(-1))
		True(not DailyRules.IceNoDuplicate(0 / 0))
	end)

	test(
		"UnownedPools : objets possédés retirés ; rareté vidée retirée ; tout possédé -> tirage normal",
		function()
			local legendary = drawable("Legendary")
			True(#legendary >= 2, "au moins 2 Légendaires")
			local owned: { [string]: boolean } = {}
			for index = 2, #legendary do
				owned[legendary[index]] = true
			end
			local odds = ChestRules.Odds("Glow", context(owned, true)) :: Chest.OpenOdds
			assert(odds ~= nil, "table du coffre")
			Equal(odds.noDuplicate, true)
			local pool = ChestRules.PoolFor(odds, "Legendary") :: { string }
			Equal(#pool, 1, "un seul Légendaire non possédé")
			Equal(pool[1], legendary[1])
			Equal(#(ChestRules.PoolFor(odds, "Mythic") :: { string }), #drawable("Mythic"), "Mythiques intacts")
			-- Rareté entièrement possédée : retirée de la table, les autres se partagent son poids.
			local allLegendary: { [string]: boolean } = {}
			for _, id in legendary do
				allLegendary[id] = true
			end
			local noLeg = ChestRules.Odds("Glow", context(allLegendary, true)) :: Chest.OpenOdds
			for _, line in noLeg.rarities do
				True(line.rarity ~= "Legendary", "Légendaire retiré")
			end
			-- Tout possédé (Légendaire, Mythique, Divin) : tirage normal (un doublon plutôt qu'un coffre vide).
			local everything: { [string]: boolean } = {}
			for _, rarity in { "Legendary", "Mythic", "Divine" } do
				for _, id in drawable(rarity) do
					everything[id] = true
				end
			end
			local normal = ChestRules.Odds("Glow", context(everything, true)) :: Chest.OpenOdds
			Nil(normal.noDuplicate, "aucun objet neuf : table normale")
			Nil(normal.pools)
			-- Sans le drapeau : pools du lancement.
			local plain = ChestRules.Odds("Glow", context(owned, nil)) :: Chest.OpenOdds
			Nil(plain.noDuplicate)
			Equal(#(ChestRules.PoolFor(plain, "Legendary") :: { string }), #legendary)
		end
	)

	test("tirage sans doublon : 3 000 coffres de glace, jamais un objet possédé, jamais sous Légendaire", function()
		local owned: { [string]: boolean } = {}
		for _, rarity in { "Legendary", "Mythic", "Divine" } do
			local ids = drawable(rarity)
			for index = 1, #ids - 2 do -- il reste 2 objets neufs par rareté
				owned[ids[index]] = true
			end
		end
		local rng = Random.new(SEED)
		for _ = 1, 3_000 do
			local result = ChestRules.Draw("Glow", state(owned), context(owned, true), rng) :: Chest.ChestDraw
			assert(result ~= nil, "tirage")
			True(not owned[result.item], `jamais un objet possédé ({result.item})`)
			True(ChestRules.Rank(result.rarity) >= ChestRules.Rank("Legendary"), "plancher Légendaire")
			Equal(result.duplicate, false, "aucun doublon")
		end
	end)

	test(
		"écran des chances = tirage : objets possédés retirés de l'écran, fréquences dans 4 écarts-types",
		function()
			local legendary = drawable("Legendary")
			local owned: { [string]: boolean } = {}
			for index = 1, #legendary - 3 do
				owned[legendary[index]] = true
			end
			local view, exact = ChestOddsRules.View(viewInput(owned, true))
			assert(view ~= nil and exact ~= nil, "vue")
			Equal(view.noDuplicate, true, "en tête : « Objets déjà possédés retirés »")
			Equal(exact.sum, exact.denominator, "total exact 100")
			local shown: { [string]: number } = {}
			for _, group in view.rarities do
				for _, item in group.items do
					True(not owned[item.id], `objet possédé jamais affiché ({item.id})`)
					shown[item.id] = item.pct
				end
			end
			local legShown = 0
			for _, entry in view.rarities do
				if entry.rarity == "Legendary" then
					legShown = #entry.items
				end
			end
			Equal(legShown, 3, "3 Légendaires neufs à l'écran")
			local runs = 30_000
			local counts: { [string]: number } = {}
			local rng = Random.new(SEED + 1)
			for _ = 1, runs do
				local result = ChestRules.Draw("Glow", state(owned), context(owned, true), rng) :: Chest.ChestDraw
				counts[result.item] = (counts[result.item] or 0) + 1
			end
			-- Preuve EXACTE (sans hasard) : l'écran et le tirage lisent la même table (ChestRules.Odds) ; le tirage prend
			-- la rareté au poids puis l'objet uniformément dans ChestRules.PoolFor : mêmes lots, même ordre.
			local odds = ChestRules.Odds("Glow", context(owned, true)) :: Chest.OpenOdds
			for _, group in view.rarities do
				if group.rarity ~= "Limited" then
					local pool = ChestRules.PoolFor(odds, group.rarity) :: { string }
					Equal(#group.items, #pool, `{group.rarity} : même lot à l'écran et au tirage`)
					for index, item in group.items do
						Equal(item.id, pool[index], `{group.rarity} : même ordre`)
					end
				end
			end
			-- Contrôle statistique (graine fixe) sur les numérateurs EXACTS (pas les pourcentages arrondis) : rareté à
			-- 4 écarts-types, objet à 5 (une vingtaine d'objets ; à 4, BoardDiv sortait de 0,01 écart au Play du
			-- 2026-12-11, 476 contre 396 ± 79, avec un lot et des poids identiques).
			local byRarity: { [string]: number } = {}
			local drawnByRarity: { [string]: number } = {}
			for _, group in view.rarities do
				for _, item in group.items do
					local p = (exact.items[item.id] or 0) / exact.denominator
					byRarity[group.rarity] = (byRarity[group.rarity] or 0) + p
					drawnByRarity[group.rarity] = (drawnByRarity[group.rarity] or 0) + (counts[item.id] or 0)
					if p >= 0.01 then
						local sigma = math.sqrt(runs * p * (1 - p))
						Near(counts[item.id] or 0, runs * p, 5 * sigma, `{item.id} : tiré comme affiché`)
					end
				end
			end
			for rarity, p in byRarity do
				if p >= 0.01 then
					local sigma = math.sqrt(runs * p * (1 - p))
					Near(drawnByRarity[rarity], runs * p, 4 * sigma, `{rarity} : rareté tirée comme affichée`)
				end
			end
			-- Sans le drapeau : l'écran garde les objets possédés (doublons possibles, chances inchangées).
			local plain = ChestOddsRules.View(viewInput(owned, nil)) :: Chest.OddsView
			Nil(plain.noDuplicate)
		end
	)

	-- DEC-161 point 2 (créateur, 2026-12-11) : les 3 Limited de coffre sortent plus tard, en événement. Liste VIDE à la
	-- sortie : aucun groupe Limited (ni vide ni « bientôt »), total exact 100 ; N gardé pour leur retour.
	test("Limited de coffre : aucun à la sortie (DEC-161), aucun groupe vide, N gardé pour le retour", function()
		Equal(#EconomyShop.ChestLimitedIds, 0, "DEC-161 point 2 : liste vide")
		Equal(EconomyShop.ChestLimitedOneIn.Pine, 25_000)
		Equal(EconomyShop.ChestLimitedOneIn.Alpine, 12_500)
		Equal(EconomyShop.ChestLimitedOneIn.Summit, 6_000)
		Equal(EconomyShop.ChestLimitedOneIn.Glow, 3_000)
		Equal(#ChestRules.LimitedsLeft({}), 0, "LimitedsLeft : liste vide acceptée")
		for _, kind in ChestOddsRules.ViewKinds do
			local input = viewInput({}, nil)
			input.kind = kind
			local view, exact = ChestOddsRules.View(input)
			assert(view ~= nil and exact ~= nil, `{kind} : vue`)
			Equal(exact.sum, exact.denominator, `{kind} : total exact`)
			for _, entry in view.rarities do
				True(entry.rarity ~= "Limited", `{kind} : aucun groupe Limited à la sortie`)
				True(#entry.items > 0, `{kind} : aucun groupe vide ({entry.rarity})`)
			end
		end
		-- Retour des Limited (même code, liste de test) : 3 objets, total exact ; tous possédés : plus de
		-- groupe.
		local pool = { "LtdCometIce", "LtdBoardStar", "LtdSkyStars" }
		for _, kind in ChestOddsRules.ViewKinds do
			local input = viewInput({}, nil)
			input.kind = kind
			input.limitedPool = pool
			local view, exact = ChestOddsRules.View(input)
			assert(view ~= nil and exact ~= nil, `{kind} : vue (retour)`)
			Equal(exact.sum, exact.denominator, `{kind} : total exact (retour)`)
			local limited = nil :: Chest.OddsViewRarity?
			for _, entry in view.rarities do
				if entry.rarity == "Limited" then
					limited = entry
				end
			end
			assert(limited ~= nil, `{kind} : groupe Limited (retour)`)
			Equal(#limited.items, 3, `{kind} : 3 Limited (retour)`)
		end
		local all = { LtdCometIce = true, LtdBoardStar = true, LtdSkyStars = true }
		local input = viewInput(all, nil)
		input.kind = "Glow"
		input.limitedPool = pool
		local none = ChestOddsRules.View(input) :: Chest.OddsView
		for _, entry in none.rarities do
			True(entry.rarity ~= "Limited", "tous possédés : aucun groupe Limited")
		end
		Equal(#LiveChecks.Chests(), 0, table.concat(LiveChecks.Chests(), " ; "))
	end)
end
