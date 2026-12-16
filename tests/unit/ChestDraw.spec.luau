--!strict
-- ChestDraw.spec : tirage des coffres de la liste v6 (Utilities/ChestRules ; ECONOMIE_BOUTIQUE_V2 §2.3, §2.4, §17.6, §17.7, §17.13) : chances affichées = chances tirées, pitié, givré 2 % (4 % sous la neige de la boule), diamant givré 1/1000 des Légendaires ou mieux, objets secrets (jamais déjà possédés), étoiles des doublons et éclats, coffre de glace, offre Mythique dimanche/mercredi/samedi, quêtes de la semaine. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local SEED = 20_261_209

local function emptyState(): any
	return { owned = {}, stars = {}, frost = {}, diamonds = {} }
end

local function context(overrides: { [string]: any }?): any
	local c: { [string]: any } = {
		pity = table.create(LiveChecks.PityCount(), 0),
		globe = false,
		secretsOwned = {},
		-- DEC-156 : aucun Limited de coffre dans ces tests (le tirage du Limited passe EN PREMIER et consomme le hasard
		-- scripté) ; les Limited ont leurs propres tests (FirstChests.spec). Les chances réelles ne changent pas.
		limitedPool = {},
	}
	for key, value in overrides or {} do
		c[key] = value
	end
	return c
end

-- Random scripté : renvoie les valeurs données dans l'ordre (bornées à [min, max]), puis max.
local function scripted(values: { number }): Random
	local index = 0
	local fake = {}
	function fake.NextInteger(_self: any, min: number, max: number): number
		index += 1
		local value = values[index] or max
		return math.clamp(value, min, max)
	end
	return fake :: any
end

-- v7 (COFFRES_V7 §5.4) : une potion ne prend jamais d'étoile ; la fixture n'en donne donc pas aux potions (un état
-- « potion à 2 étoiles » est impossible en jeu).
local function allOwned(stars: number): any
	local state = emptyState()
	for _, entry in EconomyShop.Items do
		state.owned[entry.id] = true
		if stars > 0 and not ChestRules.IsPotion(entry.id) then
			state.stars[entry.id] = stars
		end
	end
	return state
end

return function(test: TestKit.TestFn)
	test("chances affichées = Config (10 000), sans pitié ; la table de l'écran est celle du tirage", function()
		for _, spec in EconomyShop.Chests do
			local odds = ChestRules.Odds(spec.kind, context())
			assert(odds, spec.kind)
			Equal(odds.total, 10_000, `{spec.kind} : total`)
			Nil(odds.pityFloor, "aucune garantie au départ")
			local sum = 0
			for rarity, weight in spec.odds do
				if weight > 0 then
					Near(ChestRules.Percent(odds, rarity), weight / 100, 1e-9, `{spec.kind}.{rarity} affiché`)
					sum += ChestRules.Percent(odds, rarity)
				end
			end
			Near(sum, 100, 1e-6, "100 %")
			Equal(odds.frostOneIn, 50, "givré 2 %")
			Equal(odds.diamondOneIn, 1_000, "diamant 1 sur 1 000")
			Equal(odds.secretOneIn, EconomyShop.Surprises.SecretOneIn[spec.kind], "objet secret")
		end
	end)

	test("pitié : au N-ième coffre, la rareté garantie ou mieux ; compteurs remis à 0 dès qu'elle sort", function()
		local start, count = ChestRules.PityRange("Alpine")
		Equal(count, 2)
		local pity = table.create(LiveChecks.PityCount(), 0)
		pity[start] = 9 -- Épique garanti au 10e coffre alpin
		local odds = ChestRules.Odds("Alpine", context({ pity = pity }))
		assert(odds)
		Equal(odds.pityFloor, "Epic")
		Equal(ChestRules.Percent(odds, "Common"), 0, "plus de Commun")
		Equal(ChestRules.Percent(odds, "Rare"), 0, "plus de Rare")
		pity[start + 1] = 39 -- Légendaire garanti au 40e : la règle la plus haute l'emporte
		local high = ChestRules.Odds("Alpine", context({ pity = pity }))
		assert(high)
		Equal(high.pityFloor, "Legendary")
		local rng = Random.new(SEED)
		for _ = 1, 200 do
			local draw = ChestRules.Draw("Alpine", emptyState(), context({ pity = pity }), rng)
			assert(draw)
			True(ChestRules.Rank(draw.rarity) >= ChestRules.Rank("Legendary"), "garantie respectée")
			True(draw.pity, "pitié signalée")
			Equal(draw.nextPity[start], 0, "Épique ou mieux sorti : compteur Épique à 0")
			Equal(draw.nextPity[start + 1], 0, "compteur Légendaire à 0")
		end
		local plain = ChestRules.Draw("Pine", emptyState(), context(), scripted({ 1, 1, 1000, 50, 13_000 }))
		assert(plain)
		Equal(plain.rarity, "Common")
		local pineStart = ChestRules.PityRange("Pine")
		Equal(plain.nextPity[pineStart], 1, "Commun : compteur du pin +1")
	end)

	test(
		"100 000 versions tirées (graine fixe) : givré 2 % ± 0,2 ; diamant 0,1 % des Légendaires ± 0,03",
		function()
			local odds = ChestRules.Odds("Glow", context())
			assert(odds)
			local rng = Random.new(SEED)
			local n = 100_000
			local frost, diamond = 0, 0
			for _ = 1, n do
				local variant = ChestRules.RollVariant(odds, "Legendary", rng)
				if variant == "Frost" then
					frost += 1
				elseif variant == "DiamondFrost" then
					diamond += 1
				end
			end
			Near(100 * frost / n, 2, 0.2, "givré (%)")
			Near(100 * diamond / n, 0.1, 0.03, "diamant (%)")
			local epic = 0
			for _ = 1, 50_000 do
				if ChestRules.RollVariant(odds, "Epic", rng) == "DiamondFrost" then
					epic += 1
				end
			end
			Equal(epic, 0, "jamais de diamant sur un Épique")
		end
	)

	test("20 000 coffres en pin : raretés de la Config ; jamais de diamant sous Légendaire", function()
		local rng = Random.new(SEED + 1)
		local n = 20_000
		local counts: { [string]: number } = {}
		for _ = 1, n do
			local draw = ChestRules.Draw("Pine", emptyState(), context(), rng)
			assert(draw)
			counts[draw.rarity] = (counts[draw.rarity] or 0) + 1
			if draw.variant == "DiamondFrost" then
				True(ChestRules.Rank(draw.rarity) >= ChestRules.Rank("Legendary"), "diamant Légendaire ou mieux")
			end
			Equal(ChestRules.RarityOf(draw.item), draw.rarity, "objet de la rareté tirée")
		end
		-- DEC-189 : coffre unique, palier 0 (aucun palier dans le contexte).
		Near(100 * (counts.Common or 0) / n, 70, 1.5, "Commun 70 %")
		Near(100 * (counts.Rare or 0) / n, 20, 1.2, "Rare 20 %")
	end)

	test("neige de la boule à neige : givré 4 % affiché ET tiré ; diamant et secrets inchangés", function()
		local odds = ChestRules.Odds("Summit", context({ globe = true }))
		assert(odds)
		Equal(odds.frostOneIn, 25, "4 %")
		Equal(odds.diamondOneIn, 1_000)
		Equal(odds.secretOneIn, EconomyShop.Surprises.SecretOneIn.Summit)
		local rng = Random.new(SEED + 2)
		local frost = 0
		for _ = 1, 50_000 do
			if ChestRules.RollVariant(odds, "Common", rng) == "Frost" then
				frost += 1
			end
		end
		Near(100 * frost / 50_000, 4, 0.4, "givré sous la neige (%)")
	end)

	test("objets secrets : ligne absente quand les 3 sont possédés ; jamais un secret déjà possédé", function()
		local all: { [string]: boolean } = {}
		for _, entry in Catalog.Secrets do
			all[entry.id] = true
		end
		local none = ChestRules.Odds("Glow", context({ secretsOwned = all }))
		assert(none)
		Equal(none.secretOneIn, 0, "ligne « objet secret » absente")
		local rng = Random.new(SEED + 3)
		for _ = 1, 5_000 do
			local draw = ChestRules.Draw("Glow", emptyState(), context({ secretsOwned = all }), rng)
			assert(draw)
			Nil(draw.secret, "aucun secret tiré")
		end
		local two = { SecretLantern = true, SecretSnowGlobe = true }
		local hits = 0
		for _ = 1, 50_000 do
			local draw = ChestRules.Draw("Glow", emptyState(), context({ secretsOwned = two }), rng)
			assert(draw)
			if draw.secret ~= nil then
				hits += 1
				Equal(draw.secret, "SecretIceKey", "seul secret restant")
			end
		end
		True(hits >= 1, `objet secret tiré au moins une fois en 50 000 coffres de l'aurore ({hits})`)
		-- Secret EN PLUS de l'objet : Glow, Rare (roll 1), objet 1, pas de diamant (Rare), pas de givré, secret (1), choix 1.
		local draw = ChestRules.Draw("Glow", emptyState(), context(), scripted({ 1, 1, 50, 1, 1 }))
		assert(draw)
		Equal(draw.rarity, "Rare")
		Equal(draw.secret, Catalog.Secrets[1].id, "objet + objet secret")
	end)

	test(
		"doublons : une étoile (3 au plus) ET les éclats ; au-delà, les éclats seulement ; potion : jamais d'étoile",
		function()
			local rng = Random.new(SEED + 4)
			for _ = 1, 200 do
				local draw = ChestRules.Draw("Summit", allOwned(2), context(), rng)
				assert(draw)
				True(draw.duplicate)
				if ChestRules.IsPotion(draw.item) then
					-- v7 : doublon de potion = +1 charge (aucune en réserve ici), ni étoile ni éclat.
					Equal(draw.starAdded, false, "potion : jamais d'étoile")
					Equal(draw.stars, 0)
					True(draw.chargeAdded, "potion : une charge")
					continue
				end
				Equal(draw.stars, 3)
				True(draw.starAdded, "3e étoile")
				True(draw.shards >= EconomyShop.DuplicateShards[draw.rarity], "éclats du doublon")
			end
			for _ = 1, 200 do
				local draw = ChestRules.Draw("Summit", allOwned(3), context(), rng)
				assert(draw)
				if ChestRules.IsPotion(draw.item) then
					Equal(draw.starAdded, false, "potion : jamais d'étoile")
					continue
				end
				Equal(draw.stars, 3, "jamais plus de 3 étoiles")
				Equal(draw.starAdded, false)
				True(draw.shards >= EconomyShop.DuplicateShards[draw.rarity], "éclats seulement")
			end
			local fresh = ChestRules.Draw("Summit", emptyState(), context(), rng)
			assert(fresh)
			Equal(fresh.duplicate, false)
			Equal(fresh.stars, 0)
			Equal(fresh.shards, 0, "nouvel objet : aucun éclat")
		end
	)

	test("diamant givré : n° en attente à l'application ; déjà possédé sur cet objet = 1 000 éclats", function()
		-- Glow sans pitié : Rare 2 000, Épique 3 800, puis Légendaire : 5 801 tombe sur Légendaire ; objet 1 ;
		-- diamant (1) ; pas de secret (2).
		local values = { 5_801, 1, 1, 2 }
		local draw = ChestRules.Draw("Glow", emptyState(), context(), scripted(values))
		assert(draw)
		Equal(draw.rarity, "Legendary")
		Equal(draw.variant, "DiamondFrost")
		True(draw.diamondNew, "diamant nouveau")
		True(draw.frostNew, "le diamant donne aussi l'apparence givrée")
		local applied = ChestRules.Apply(emptyState(), 0, draw)
		assert(applied)
		Equal(applied.diamonds[draw.item], 0, "« n° en attente »")
		True(applied.owned[draw.item] == true)
		local owned = emptyState()
		owned.owned[draw.item] = true
		owned.diamonds[draw.item] = 7
		local again = ChestRules.Draw("Glow", owned, context(), scripted(values))
		assert(again)
		Equal(again.diamondNew, false)
		Equal(
			again.shards,
			EconomyShop.Surprises.DiamondOwnedShards + EconomyShop.DuplicateShards.Legendary,
			"1 000 éclats + éclats du doublon"
		)
	end)

	test("application : copie, éclats bornés au format (refus Cap), secret ajouté à la collection", function()
		local draw = ChestRules.Draw("Pine", emptyState(), context(), scripted({ 1, 1, 50, 1, 1 }))
		assert(draw)
		local state = emptyState()
		local applied, err = ChestRules.Apply(state, 10, draw)
		Nil(err)
		assert(applied)
		Nil(state.owned[draw.item], "l'état d'origine n'est pas modifié")
		True(applied.owned[draw.item] == true)
		True(applied.owned[Catalog.Secrets[1].id] == true, "secret dans la collection")
		local dup = ChestRules.Draw("Pine", allOwned(0), context(), scripted({ 1, 1, 50, 2 }))
		assert(dup)
		local capped, capErr = ChestRules.Apply(allOwned(0), Limits.SchemaMaxShards, dup)
		Nil(capped)
		Equal(capErr, "Cap")
	end)

	test("coffre de glace (variante B) : Légendaire ou mieux, sans pitié ni secret", function()
		local pity = table.create(LiveChecks.PityCount(), 5)
		local odds = ChestRules.Odds("Glow", context({ ice = true, pity = pity }))
		assert(odds)
		Equal(odds.total, 4_200)
		Equal(odds.secretOneIn, 0)
		Nil(odds.pityFloor)
		local rng = Random.new(SEED + 5)
		for _ = 1, 500 do
			local draw = ChestRules.Draw("Glow", emptyState(), context({ ice = true, pity = pity }), rng)
			assert(draw)
			True(ChestRules.Rank(draw.rarity) >= ChestRules.Rank("Legendary"), "Légendaire ou mieux")
			Nil(draw.secret)
			for index, value in draw.nextPity do
				Equal(value, pity[index], "pitié inchangée")
			end
		end
	end)

	test(
		"v7 : offre Légendaire ET offre Mythique chaque jour ; quêtes de la semaine sommet et aurore (COFFRES_V7 §6)",
		function()
			local offers = ChestRules.OfferRarities()
			Equal(#offers, 2, "2 offres par jour")
			Equal(offers[1], "Legendary")
			Equal(offers[2], "Mythic")
			Equal(ChestRules.Weekday(0), 4, "1er janvier 1970 : jeudi")
			Equal((EconomyShop.Shop :: any).MythicOfferWeekdays, nil, "MythicOfferWeekdays retiré")
			local weekly = EconomyShop.Quests.Rewards.Weekly
			Equal(weekly.Easy.chest, "Pine")
			Equal(weekly.Medium.chest, "Summit")
			Equal(weekly.Hard.chest, "Glow")
		end
	)
end
