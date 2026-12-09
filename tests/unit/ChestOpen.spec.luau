--!strict
-- ChestOpen.spec : ouverture de 1 à 10 coffres gagnés (Utilities/ChestOpenRules) : réserve, tirages enchaînés,
-- plafond des éclats, sac, historique, état du menu, numéro arrivé, validation de ChestOpenKind(kind, count).
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local ChestOpenRules = require(ReplicatedStorage.Shared.Utilities.ChestOpenRules)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiveRequests = require(ReplicatedStorage.Shared.Utilities.LiveRequests)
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
end
