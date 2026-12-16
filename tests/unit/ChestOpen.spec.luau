--!strict
-- ChestOpen.spec : ouverture de 1 à 10 coffres gagnés (Utilities/ChestOpenRules) : réserve, tirages enchaînés,
-- plafond des éclats, sac, historique, état du menu, numéro arrivé, validation de ChestOpenKind(kind, count).
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local ChestBuyRules = require(ReplicatedStorage.Shared.Utilities.ChestBuyRules)
local ChestOpenRules = require(ReplicatedStorage.Shared.Utilities.ChestOpenRules)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiveRequests = require(ReplicatedStorage.Shared.Utilities.LiveRequests)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local RateLimiter = require(ReplicatedStorage.Shared.Utilities.RateLimiter)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local SEED = 20261209

local function input(overrides: { [string]: any }?): ChestOpenRules.BatchInput
	local base: { [string]: any } = {
		kind = "Pine",
		count = 1,
		stock = 10,
		state = { owned = {}, stars = {}, frost = {}, diamonds = {} },
		shards = 0,
		pity = {},
		history = {},
		bag = { "", "", "", "", "" },
		equip = {},
		now = 1_800_000_000,
		globe = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

return function(test: TestKit.TestFn)
	test("réserve : pin dans collection.chests, les autres dans chestStock ; copies seulement", function()
		local stock = { 1, 2, 3 }
		Equal(ChestOpenRules.StockOf(7, stock, "Pine"), 7)
		Equal(ChestOpenRules.StockOf(7, stock, "Alpine"), 1)
		Equal(ChestOpenRules.StockOf(7, stock, "Glow"), 3)
		Equal(ChestOpenRules.StockOf(7, {}, "Summit"), 0)
		local chests, after = ChestOpenRules.WithStock(7, stock, "Summit", 0)
		Equal(chests, 7)
		Equal(after[2], 0)
		Equal(stock[2], 2, "réserve d'origine intacte")
		local pine = ChestOpenRules.WithStock(7, stock, "Pine", 4)
		Equal(pine, 4)
	end)

	test("lot : borné par la réserve et par 10 ; réserve vide -> Empty, rien d'ouvert", function()
		local three = ChestOpenRules.Batch(input({ count = 10, stock = 3 }), Random.new(SEED))
		Equal(three.opened, 3)
		Equal(#three.results, 3)
		local ten = ChestOpenRules.Batch(input({ count = 50, stock = 99 }), Random.new(SEED))
		Equal(ten.opened, ChestOpenRules.MaxBatch)
		local empty = ChestOpenRules.Batch(input({ stock = 0 }), Random.new(SEED))
		Equal(empty.opened, 0)
		Equal(empty.stopped, "Empty")
		local bad = ChestOpenRules.Batch(input({ kind = "Golden" }), Random.new(SEED))
		Equal(bad.stopped, "Invalid")
	end)

	test(
		"tirages enchaînés : même graine = mêmes résultats ; chaque objet devient possédé ; état d'origine intact",
		function()
			local base = input({ count = 10 })
			local a = ChestOpenRules.Batch(base, Random.new(SEED))
			local b = ChestOpenRules.Batch(input({ count = 10 }), Random.new(SEED))
			for index, result in a.results do
				Equal(result.id, b.results[index].id, `coffre {index}`)
				True(a.state.owned[result.id] == true, `{result.id} possédé`)
				True(ChestRules.RarityOf(result.id) == result.rarity, "rareté du catalogue")
			end
			Equal(next(base.state.owned), nil, "entrée non modifiée")
			Equal(#a.history, 10 + (function()
				local secrets = 0
				for _, result in a.results do
					if result.secret ~= nil then
						secrets += 1
					end
				end
				return secrets
			end)(), "une entrée par coffre (+ une par objet secret)")
			Equal(#a.pity, #b.pity)
		end
	)

	test("plafond des éclats : le lot s'arrête AVANT le coffre qui dépasserait (rien perdu)", function()
		-- 1er passage : 10 objets possédés. 2e passage, même graine : le 1er tirage est le même objet, donc un doublon
		-- qui donne des éclats ; au plafond, il bute : rien n'est ouvert, la réserve reste entière.
		local firstPass = ChestOpenRules.Batch(input({ count = 10 }), Random.new(SEED))
		local full = input({ count = 10, shards = Limits.SchemaMaxShards, state = firstPass.state })
		local capped = ChestOpenRules.Batch(full, Random.new(SEED))
		Equal(capped.stopped, "Cap")
		Equal(capped.opened, 0, "arrêt avant le coffre en trop")
		Equal(capped.shards, Limits.SchemaMaxShards)
		Equal(#capped.history, 0)
	end)

	test(
		"QA S3-18 : plafond des éclats décidé AVANT le tirage : même un objet neuf est refusé, pitié intacte",
		function()
			local max = ChestRules.MaxShardsPerDraw
			True(max >= ChestRules.LimitedOwnedShards + EconomyShop.Surprises.DiamondOwnedShards, "borne prudente")
			-- Rien n'est possédé : tout tirage donnerait un objet NEUF (aucun éclat). Avant S3-18 il passait et le joueur ne
			-- payait que les objets neufs (les doublons étaient refusés gratuitement).
			local near = input({ count = 10, shards = Limits.SchemaMaxShards - max + 1, pity = { 3, 2 } })
			local refused = ChestOpenRules.Batch(near, Random.new(SEED))
			Equal(refused.stopped, "Cap")
			Equal(refused.opened, 0, "aucun tirage")
			Equal(#refused.results, 0)
			True(rawequal(refused.pity, near.pity), "pitié non avancée")
			Equal(refused.shards, near.shards)
			-- Juste à la limite (le pire tirage atteindrait le plafond sans le dépasser) : le lot s'ouvre.
			local edge = ChestOpenRules.Batch(input({ shards = Limits.SchemaMaxShards - max }), Random.new(SEED))
			Equal(edge.opened, 1)
			True(edge.shards <= Limits.SchemaMaxShards, "jamais au-delà du plafond")
			-- Achat : refus « Cap » sans débit, quel que soit le tirage.
			local called = false
			local bought, why = ChestBuyRules.Purchase(near, 50_000, Random.new(SEED), function(): boolean
				called = true
				return true
			end)
			Nil(bought)
			Equal(why, "Cap")
			Equal(called, false, "aucun débit")
			True(ChestRules.ShardCapBlocks(0 / 0), "NaN : refusé")
			True(not ChestRules.ShardCapBlocks(0))
		end
	)

	test(
		"QA relecture S3-18 : la borne MaxShardsPerDraw tient (tout possédé, diamants compris) : jamais de Cap APRÈS le tirage",
		function()
			-- Pire cas réel : chaque tirage est un doublon (éclats), potions au maximum, diamants déjà possédés. Juste sous
			-- le seuil du refus préalable, aucun tirage ne doit buter sur le plafond après coup (sinon : relance gratuite).
			local owned: { [string]: boolean } = {}
			local diamonds: { [string]: number } = {}
			local charges: { [string]: number } = {}
			for id in Catalog.ById do
				owned[id] = true
				diamonds[id] = 1
				charges[id] = EconomyShop.Surprises.PotionStackMax
			end
			local edge = Limits.SchemaMaxShards - ChestRules.MaxShardsPerDraw
			local opened, gained, kinds = 0, 0, 0
			for _, spec in EconomyShop.Chests do
				kinds += 1
				for seed = 1, 150 do
					local batch = ChestOpenRules.Batch(
						input({
							kind = spec.kind,
							shards = edge,
							state = { owned = owned, stars = {}, frost = {}, diamonds = diamonds, charges = charges },
						}),
						Random.new(seed)
					)
					True(batch.stopped ~= "Cap", `{spec.kind}, graine {seed} : refus « Cap » après le tirage`)
					True(batch.shards <= Limits.SchemaMaxShards, `{spec.kind}, graine {seed} : plafond dépassé`)
					opened += batch.opened
					gained = math.max(gained, batch.shards - edge)
				end
			end
			True(kinds > 0, "des genres de coffre testés")
			True(opened > 0, "des tirages ont eu lieu")
			True(gained > 0, "des doublons ont donné des éclats")
			True(gained <= ChestRules.MaxShardsPerDraw, "jamais plus que la borne en un tirage")
		end
	)

	test("sac : un objet à utiliser NEUF va dans la 1re place libre ; sac plein -> bagFull", function()
		local rng = Random.new(SEED)
		local found = false
		for _ = 1, 400 do
			local batch = ChestOpenRules.Batch(input({ count = 10 }), rng)
			for _, result in batch.results do
				if result.category == "Gadget" and not result.duplicate then
					found = true
					True(table.find(batch.bag, result.id) ~= nil, `{result.id} rangé dans le sac`)
				end
			end
			if found then
				break
			end
		end
		True(found, "un objet à utiliser tiré en 4 000 coffres")
		local full = { "GadgetThermos", "GadgetShovel", "GadgetThermos", "GadgetShovel", "" }
		local rng2 = Random.new(SEED)
		local checked = false
		for _ = 1, 400 do
			local batch = ChestOpenRules.Batch(input({ count = 10, bag = full }), rng2)
			for _, result in batch.results do
				local other = result.id ~= "GadgetThermos" and result.id ~= "GadgetShovel"
				if not checked and result.category == "Gadget" and not result.duplicate and other then
					Equal(result.bagFull, true, "4 places pleines sans train de luges (v7) : la 5e est fermée")
					checked = true
				end
			end
			if checked then
				break
			end
		end
		True(checked, "sac plein vérifié")
	end)

	test("diamant forcé (ChestRig, Studio) : n° en attente, historique à 0, puis numéro reçu", function()
		local batch = ChestOpenRules.Batch(input({ kind = "Glow", count = 1, rig = "DiamondFrost" }), Random.new(SEED))
		Equal(batch.opened, 1)
		local result = batch.results[1]
		Equal(result.variant, "DiamondFrost")
		Equal(result.serial, 0, "n° en attente")
		Equal(batch.newDiamonds[1], result.id)
		True(batch.bestDiamond)
		Equal(batch.state.diamonds[result.id], 0)
		local entry = batch.history[1]
		Equal(entry.serial, 0)
		local updated = ChestOpenRules.WithSerial(batch.history, result.id, 42)
		assert(updated, "entrée mise à jour")
		Equal(updated[1].serial, 42)
		Equal(batch.history[1].serial, 0, "copie")
		Nil(ChestOpenRules.WithSerial(updated, result.id, 43), "déjà numéroté : rien à changer")
		-- QA security-chests-v19 m1 : seul le 1er coffre du lot est forcé (le serveur de Studio ne fige jamais).
		local frost = ChestOpenRules.Batch(input({ count = 3, rig = "Frost" }), Random.new(SEED))
		Equal(frost.opened, 3)
		Equal(frost.results[1].variant, "Frost", "1er coffre forcé")
		Nil(frost.results[1].serial)
		True(ChestOpenRules.RigMaxTries <= 20_000, "plafond de tirages par coffre forcé")
	end)

	test("historique : 20 entrées au plus, la plus ancienne d'abord", function()
		local history = {}
		local rng = Random.new(SEED)
		for _ = 1, 3 do
			local batch = ChestOpenRules.Batch(input({ count = 10, history = history }), rng)
			history = batch.history
		end
		Equal(#history, CollectionSave.HistoryMax)
	end)

	test("état du menu : réserve et pitié par genre, chances des surprises", function()
		local state = ChestOpenRules.PickerState({
			chests = 2,
			chestStock = { 0, 4, 1 },
			pity = {},
			owned = {},
			history = {},
			globe = false,
		})
		Equal(state.stock.Pine, 2)
		Equal(state.stock.Summit, 4)
		Equal(state.stock.Glow, 1)
		for _, kind in Chest.ChestKindList do
			local _, count = ChestRules.PityRange(kind)
			Equal(#state.pity[kind], count, `pitié {kind}`)
		end
		True(state.frost > 0 and state.frost < 1)
		True(state.diamond > 0 and state.diamond < state.frost)
	end)

	test("ChestOpenKind(kind, count 1..10) : nombre entier borné, aucun prix", function()
		local validate = LiveRequests.Validators.ChestOpenKind
		True(validate("Pine"), "ancien appel : 1 coffre")
		True(validate("Pine", 1))
		True(validate("Glow", 10))
		for _, bad in { 0, 11, 1.5, 0 / 0, math.huge, "3", true } do
			Equal(validate("Pine", bad), false, `nombre {tostring(bad)}`)
		end
		Equal(validate("Pine", 3, 1), false, "trois arguments")
	end)
	test("m-5 : réserve pleine -> aucun coffre gagné jeté en silence (CanStore)", function()
		Equal(ChestOpenRules.CanStore(0, 1), true)
		Equal(ChestOpenRules.CanStore(Limits.SchemaMaxChests - 1, 1), true, "dernière place")
		Equal(ChestOpenRules.CanStore(Limits.SchemaMaxChests, 1), false, "réserve pleine (99)")
		Equal(ChestOpenRules.CanStore(Limits.SchemaMaxChests - 1, 2), false, "pas de remplissage partiel")
		Equal(ChestOpenRules.CanStore(0, 0), false, "au moins 1 coffre")
		Equal(ChestOpenRules.CanStore(0, 1.5), false)
		Equal(ChestOpenRules.CanStore(0 / 0, 1), false)
		Equal(ChestOpenRules.CanStore(0, 0 / 0), false)
		Equal(ChestOpenRules.CanStore(-1, 1), false)
		Equal(ChestOpenRules.CanStore(nil, 1), false)
	end)

	-- ===== Achat de coffres (DEC-123, Remote ChestBuy) =====

	local function check(overrides: { [string]: any }?): (boolean, string?)
		local base: { [string]: any } = {
			kind = "Pine",
			enabled = true,
			paidAllowed = true,
			loaded = true,
			price = 50_000,
			balance = 1_000_000,
			skiers = 1_000_000,
			hotelDone = true,
		}
		for key, value in overrides or {} do
			base[key] = value
		end
		return ChestBuyRules.Check(base :: any)
	end

	test("ChestBuy : ordre des refus ; PolicyService (pays restreint ou inconnu) AVANT le prix et le solde", function()
		Equal(check(), true)
		local _, off = check({ enabled = false, paidAllowed = false })
		Equal(off, "Unavailable", "drapeau éteint d'abord")
		local _, region = check({ paidAllowed = false, loaded = false, price = nil, balance = 0 })
		Equal(region, "RegionRestricted", "restreint : refusé avant le profil, le prix et le solde")
		local _, notLoaded = check({ loaded = false, price = nil })
		Equal(notLoaded, "NotLoaded")
		local _, badKind = check({ kind = "Golden" })
		Equal(badKind, "Invalid")
		local _, noPrice = check({ price = "aucun" }) -- { price = nil } ne remplace rien dans la table : un prix non numérique
		Equal(noPrice, "Invalid")
		local _, nanPrice = check({ price = 0 / 0 })
		Equal(nanPrice, "Invalid")
		local _, zero = check({ price = 0 })
		Equal(zero, "Invalid", "jamais un coffre gratuit par l'achat")
		local _, funds = check({ balance = 49_999 })
		Equal(funds, "Funds", "solde insuffisant")
		Equal(check({ balance = 50_000 }), true, "solde exact")
		local _, nanBalance = check({ balance = 0 / 0 })
		Equal(nanBalance, "Funds")
	end)

	test("ChestBuy : mise en vente (ChestUnlock : N-ième client, hôtel fini)", function()
		for _, kind in Chest.ChestKindList do
			local spec = ChestRules.Spec(kind) :: Chest.ChestSpec
			-- DEC-189 : un seul coffre en vente ; les autres genres jamais.
			if kind ~= EconomyShop.SingleChest.Kind then
				Equal(ChestBuyRules.ForSale(kind, 1_000_000, true), false, `{kind} plus en vente`)
				continue
			end
			Equal(ChestBuyRules.ForSale(kind, spec.unlock.skiers, true), true, `{kind} au seuil`)
			if spec.unlock.skiers > 0 then
				Equal(ChestBuyRules.ForSale(kind, spec.unlock.skiers - 1, true), false, `{kind} sous le seuil`)
				local _, locked = check({ kind = kind, skiers = spec.unlock.skiers - 1 })
				Equal(locked, "Locked", `{kind} : Locked avant Funds`)
			end
			if spec.unlock.hotelDone then
				Equal(ChestBuyRules.ForSale(kind, 1_000_000, false), false, `{kind} : hôtel exigé`)
			end
		end
		Equal(ChestBuyRules.ForSale("Golden", 1_000_000, true), false)
		Equal(ChestBuyRules.ForSale("Pine", 0 / 0, true), EconomyShop.Chests[1].unlock.skiers == 0)
	end)

	test("DEC-189 : chances du coffre unique par palier (0 à 10, total 10 000, plafond au palier 10)", function()
		local single = EconomyShop.SingleChest
		local first = ChestRules.TierOdds(0) :: any
		local last = ChestRules.TierOdds(10) :: any
		for rarity, weight in single.FirstOdds :: any do
			Equal(first[rarity], weight, `palier 0 {rarity}`)
		end
		for rarity, weight in single.LastOdds :: any do
			Equal(last[rarity], weight, `palier 10 {rarity}`)
		end
		local previous = 0
		for tier = 0, 12 do
			local odds = ChestRules.TierOdds(tier) :: any
			local total = 0
			for _, weight in odds do
				total += weight
			end
			Equal(total, 10_000, `total palier {tier}`)
			Equal(odds.Legendary >= previous, true, `Légendaire ne baisse jamais (palier {tier})`)
			previous = odds.Legendary
		end
		Equal(ChestRules.TierOdds(nil).Common, 7_000)
		Equal(ChestRules.TierOdds(0 / 0).Common, 7_000)
		Equal(ChestRules.TierOdds(-3).Common, 7_000)
		Equal(ChestRules.TierOdds(99).Common, 4_500)
		local spec = ChestRules.Spec(single.Kind) :: Chest.ChestSpec
		Equal(#spec.pity, 1)
		Equal(spec.pity[1].floor, "Legendary")
		Equal(spec.pity[1].nth, 30)
		local odds = ChestRules.Odds(single.Kind, { pity = {}, globe = false, secretsOwned = {}, tier = 5 })
		local legendary = 0
		for _, line in (odds :: any).rarities do
			if line.rarity == "Legendary" then
				legendary = line.weight
			end
		end
		Equal(legendary, 495, "palier 5 : 240 + (750 - 240) / 2 arrondi")
	end)

	test(
		"ChestBuy : tirage puis débit dans le même pas ; pas de coffre sans débit, pas de débit sans coffre",
		function()
			-- Débit accepté : un coffre tiré, débit du prix exact, une seule fois.
			local debits: { number } = {}
			local batch, refusal = ChestBuyRules.Purchase(
				input({ stock = 0, count = 10 }),
				50_000,
				Random.new(SEED),
				function(cents)
					table.insert(debits, cents)
					return true
				end
			)
			Nil(refusal)
			True(batch ~= nil)
			Equal((batch :: any).opened, 1, "un seul coffre, même si la réserve gagnée est vide et count = 10")
			Equal(#debits, 1)
			Equal(debits[1], 50_000)
			-- Débit refusé (solde insuffisant au moment du débit) : aucun lot renvoyé, donc rien à écrire.
			local refused, why = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function()
				return false
			end)
			Nil(refused)
			Equal(why, "Funds")
			-- Débit qui lève une erreur : refusé de même.
			local thrown, whyThrown = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function(): boolean
				error("panne")
			end)
			Nil(thrown)
			Equal(whyThrown, "Funds")
			-- Éclats au plafond (lot vide) : refus "Cap" SANS débit. Tout le catalogue possédé : chaque tirage est un doublon
			-- qui donne des éclats, donc le coffre ne peut pas s'ouvrir.
			local everything: { [string]: boolean } = {}
			local full: { [string]: number } = {}
			for id in Catalog.ById do
				everything[id] = true
				full[id] = EconomyShop.Surprises.PotionStackMax -- potions au plein : doublon = éclats
			end
			local called = false
			local capped, whyCap = ChestBuyRules.Purchase(
				input({
					shards = Limits.SchemaMaxShards,
					state = { owned = everything, stars = {}, frost = {}, diamonds = {}, charges = full },
				}),
				50_000,
				Random.new(SEED),
				function()
					called = true
					return true
				end
			)
			Nil(capped)
			Equal(whyCap, "Cap")
			Equal(called, false, "aucun débit quand aucun coffre n'est tiré")
			-- Genre inconnu : aucun débit.
			called = false
			local bad, whyBad = ChestBuyRules.Purchase(input({ kind = "Golden" }), 50_000, Random.new(SEED), function()
				called = true
				return true
			end)
			Nil(bad)
			Equal(whyBad, "Invalid")
			Equal(called, false)
			-- Prix invalide : aucun débit.
			local _, whyPrice = ChestBuyRules.Purchase(input(), 0, Random.new(SEED), function()
				called = true
				return true
			end)
			Equal(whyPrice, "Invalid")
			Equal(called, false)
			-- Forçage (rig) et plancher de glace ignorés pour un achat.
			local rigged = ChestBuyRules.Purchase(
				input({ rig = "DiamondFrost", iceFloor = "Legendary" }),
				50_000,
				Random.new(SEED),
				function()
					return true
				end
			)
			local plain = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function()
				return true
			end)
			Equal((rigged :: any).results[1].id, (plain :: any).results[1].id, "aucun forçage par l'achat")
		end
	)
	test("QA achat m-A : 2 s entre deux achats, au rythme du seau de ChestBuy (aucun rejet muet)", function()
		Equal(ChestBuyRules.MIN_GAP_SECONDS, 2)
		True(ChestBuyRules.GapOk(nil, 0), "premier achat")
		Equal(ChestBuyRules.GapOk(10, 11.9), false, "1,9 s : Busy")
		Equal(ChestBuyRules.GapOk(10, 12), true, "2 s : permis")
		Equal(ChestBuyRules.GapOk(10, 9), false, "horloge qui recule : refusé")
		Equal(ChestBuyRules.GapOk(10, 0 / 0), false, "NaN : refusé")
		-- Un client qui respecte l'écart ne vide jamais le seau (même capacité et recharge que Types/Network).
		local spec = Network.Remotes.ChestBuy
		local limit = spec.rateLimit :: any
		Equal(1 / limit.refillPerSecond, ChestBuyRules.MIN_GAP_SECONDS, "écart = 1 / recharge du seau")
		local clock = 0
		local limiter = RateLimiter.new(limit.capacity, limit.refillPerSecond, function()
			return clock
		end)
		local owner = {} :: any
		local last: number? = nil
		local sent, refusedLocally = 0, 0
		for step = 0, 60 do
			clock = step * 0.5 -- un clic toutes les 0,5 s pendant 30 s
			if ChestBuyRules.GapOk(last, clock) then
				True(limiter:Consume(owner, "ChestBuy"), `envoi à {clock} s : le seau accepte`)
				last = clock
				sent += 1
			else
				refusedLocally += 1
			end
		end
		Equal(sent, 16, "un envoi toutes les 2 s")
		True(refusedLocally > 0)
	end)

	test("QA achat m-C : débit qui lève une erreur APRÈS avoir retiré l'argent -> montant à rembourser", function()
		Equal(ChestBuyRules.LostOnFailure(100_000, 50_000, 50_000), 50_000)
		Equal(ChestBuyRules.LostOnFailure(100_000, 100_000, 50_000), 0, "solde inchangé : rien")
		Equal(ChestBuyRules.LostOnFailure(100_000, 120_000, 50_000), 0, "solde monté : rien")
		Equal(ChestBuyRules.LostOnFailure(100_000, 0, 50_000), 50_000, "borné au prix")
		Equal(ChestBuyRules.LostOnFailure(0 / 0, 0, 50_000), 0, "lecture illisible : rien")
		Equal(ChestBuyRules.LostOnFailure(100_000, nil, 50_000), 0)
		-- Débit qui retire puis lève une erreur (ex. publish après data.cents = newBalance).
		local wallet = 100_000
		local function balance(): number
			return wallet
		end
		local batch, why, lost = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function(cents): boolean
			wallet -= cents
			error("panne après débit")
		end, balance)
		Nil(batch, "aucun coffre")
		Equal(why, "Invalid", "panne, pas un manque de fonds")
		Equal(lost, 50_000, "l'appelant rembourse le prix retiré")
		-- Débit qui lève une erreur AVANT de retirer : rien à rendre, refus "Funds" comme avant.
		wallet = 100_000
		local _, whyBefore, lostBefore = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function(): boolean
			error("panne avant débit")
		end, balance)
		Equal(whyBefore, "Funds")
		Equal(lostBefore, 0)
		-- Débit réussi : rien à rendre.
		local ok, okWhy, okLost = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function(cents): boolean
			wallet -= cents
			return true
		end, balance)
		True(ok ~= nil)
		Nil(okWhy)
		Equal(okLost, 0)
		-- Lecture du solde qui lève une erreur : jamais de remboursement deviné.
		local _, _, lostUnread = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function(): boolean
			error("panne")
		end, function(): number
			error("solde illisible")
		end)
		Equal(lostUnread, 0)
	end)

	test(
		"QA achat m-D : écriture ratée en cours de route -> état d'avant rétabli, ou jamais remboursée",
		function()
			local batch = ChestBuyRules.Purchase(input(), 50_000, Random.new(SEED), function()
				return true
			end) :: ChestOpenRules.BatchResult
			local function profile(): any
				return {
					chestPity = { 1, 2 },
					collection = {
						owned = {},
						stars = {},
						frost = {},
						diamonds = {},
						potions = {},
						shards = 7,
						history = {},
						bag = { "", "", "", "", "" },
					},
				}
			end
			local function fullWrite(data: any, b: ChestOpenRules.BatchResult)
				local collection = data.collection
				collection.owned = b.state.owned
				collection.stars = b.state.stars
				collection.frost = b.state.frost
				collection.diamonds = b.state.diamonds
				collection.potions = b.state.charges or collection.potions
				collection.shards = b.shards
				collection.history = b.history
				collection.bag = b.bag
				data.chestPity = b.pity
			end
			-- Écriture normale.
			local written = profile()
			local outcome = ChestBuyRules.Commit(written, batch, fullWrite)
			Equal(outcome, "Written")
			True(rawequal(written.collection.owned, batch.state.owned))
			-- Erreur au milieu : owned déjà écrit, puis panne. État d'avant rétabli et relu : "RolledBack" (rembourser).
			local data = profile()
			local ownedBefore, pityBefore, shardsBefore = data.collection.owned, data.chestPity, data.collection.shards
			local rolled, err = ChestBuyRules.Commit(data, batch, function(d: any, b: ChestOpenRules.BatchResult)
				d.collection.owned = b.state.owned
				d.collection.shards = b.shards
				error("panne au milieu")
			end)
			Equal(rolled, "RolledBack")
			True(err ~= nil and string.find(err, "panne au milieu", 1, true) ~= nil)
			True(rawequal(data.collection.owned, ownedBefore), "objet NON donné")
			True(rawequal(data.chestPity, pityBefore))
			Equal(data.collection.shards, shardsBefore)
			-- Erreur au milieu ET remise impossible (collection gelée après l'écriture d'owned) : "Partial", jamais remboursé.
			local stuck = profile()
			local partial = ChestBuyRules.Commit(stuck, batch, function(d: any, b: ChestOpenRules.BatchResult)
				d.collection.owned = b.state.owned
				table.freeze(d.collection)
				error("panne puis gel")
			end)
			Equal(partial, "Partial", "objet resté donné : pas de remboursement")
			True(rawequal(stuck.collection.owned, batch.state.owned))
			-- Profil illisible : rien n'est tenté, rien n'a changé -> "RolledBack".
			local broken: any = { chestPity = {} }
			local called = false
			local none = ChestBuyRules.Commit(broken, batch, function()
				called = true
			end)
			Equal(none, "RolledBack")
			Equal(called, false)
		end
	)

	test(
		"m-6 : coffre de glace au plafond des éclats -> ouvert quand même, éclats en trop perdus (clipShards)",
		function()
			local everything: { [string]: boolean } = {}
			local full: { [string]: number } = {}
			for id in Catalog.ById do
				everything[id] = true
				full[id] = EconomyShop.Surprises.PotionStackMax
			end
			local function iceInput(clip: boolean?): ChestOpenRules.BatchInput
				return input({
					kind = "Glow",
					stock = 1,
					iceFloor = "Epic",
					clipShards = clip,
					shards = Limits.SchemaMaxShards - 5,
					state = { owned = everything, stars = {}, frost = {}, diamonds = {}, charges = full },
				})
			end
			-- Sans clipShards (coffre gagné ou acheté) : refus "Cap", rien n'est ouvert.
			local refused = ChestOpenRules.Batch(iceInput(nil), Random.new(SEED))
			Equal(refused.opened, 0)
			Equal(refused.stopped, "Cap")
			Equal(refused.shardsLost, 0)
			-- Avec clipShards (OpenIce) : ouvert, éclats bornés au plafond, surplus compté.
			local opened = ChestOpenRules.Batch(iceInput(true), Random.new(SEED))
			Equal(opened.opened, 1)
			Nil(opened.stopped)
			Equal(opened.shards, Limits.SchemaMaxShards, "éclats au plafond, jamais au-delà")
			local gained = opened.results[1].shards
			True(gained > 5, "doublon : plus d'éclats que la place restante")
			Equal(opened.shardsLost, (Limits.SchemaMaxShards - 5) + gained - Limits.SchemaMaxShards, "surplus perdu")
			-- Loin du plafond : rien de perdu.
			local normal = ChestOpenRules.Batch(input({ clipShards = true }), Random.new(SEED))
			Equal(normal.shardsLost, 0)
			Equal(normal.opened, 1)
		end
	)
end
