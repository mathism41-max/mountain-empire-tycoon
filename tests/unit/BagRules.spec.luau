--!strict
-- BagRules.spec : sac de la collection v6 (Utilities/BagRules, utilisé par Services/BagService et Controllers/BagController ; docs/ui/SAC_ET_REVELATION.md) : schéma des intentions, rangement et échange, possession et catégorie, 5e place, utilisation (course, cadence, objet tenu), lanceurs, attribut BagSlots, cadence des annonces, touches et drapeau. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local BagRules = require(ReplicatedStorage.Shared.Utilities.BagRules)
local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function collectionWith(owned: { string }): any
	local collection = AlphaSave.DefaultCollection()
	for _, id in owned do
		collection.owned[id] = true
	end
	return collection
end

-- Attendu « places séparées par des virgules », complété jusqu'à MaxSlots champs (6 depuis COFFRES_V7 §9) : le
-- prochain changement du nombre de places ne casse pas ces tests, qui vérifient l'ordre et le contenu.
local function slots(...: string): string
	local parts = table.create(BagRules.MaxSlots, "")
	for index, id in { ... } do
		parts[index] = id
	end
	return table.concat(parts, ",")
end

return function(test: TestKit.TestFn)
	test("schéma des intentions : place 1..MaxSlots (6, COFFRES_V7 §9) ; identifiant du catalogue ou vide", function()
		Equal(BagRules.MaxSlots, 6, "4 de base + pass + train de luges (COFFRES_V7 §9)")
		True(BagRules.IsUseRequest(1))
		True(BagRules.IsUseRequest(5))
		True(BagRules.IsUseRequest(BagRules.MaxSlots))
		for _, bad in { 0, BagRules.MaxSlots + 1, 1.5, 0 / 0, "1", true } do
			Equal(BagRules.IsUseRequest(bad), false, `BagUse({bad})`)
		end
		Equal(BagRules.IsUseRequest(1, 2), false, "argument en trop")
		True(BagRules.IsAssignRequest("GadgetThermos", 2))
		True(BagRules.IsAssignRequest("", 3), "vider une place")
		Equal(BagRules.IsAssignRequest("1bad", 2), false)
		Equal(BagRules.IsAssignRequest(string.rep("a", 40), 2), false, "trop long")
		Equal(BagRules.IsAssignRequest("GadgetThermos", 9), false)
		Equal(BagRules.IsAssignRequest(2, "GadgetThermos"), false, "ordre des arguments")
		Equal(BagRules.IsAssignRequest("GadgetThermos"), false)
	end)

	test("rangement : possession, catégorie, 5e place, échange, rien de perdu", function()
		local c = collectionWith({ "GadgetThermos", "LauncherPine", "PalStoat", "RideSledTrain" })
		local bag, err = BagRules.Assign(c, 1, "GadgetThermos")
		assert(bag, err)
		Equal(bag[1], "GadgetThermos")
		Equal(c.bag[1], "", "le sac d'origine n'est pas modifié")
		c.bag = bag
		local _, notOwned = BagRules.Assign(c, 2, "GadgetCompass")
		Equal(notOwned, "NotOwned")
		local _, notGadget = BagRules.Assign(c, 2, "PalStoat")
		Equal(notGadget, "NotGadget")
		local _, locked = BagRules.Assign(c, 5, "LauncherPine")
		Equal(locked, "SlotLocked", "5e place sans le train de luges (v7)")
		c.equip.Ride = "RideSledTrain" -- avantage BagSlot (COFFRES_V7 §9)
		local five = BagRules.Assign(c, 5, "LauncherPine")
		assert(five)
		Equal(five[5], "LauncherPine", "5e place avec le train de luges")
		c.bag = { "GadgetThermos", "LauncherPine", "", "", "" }
		local swapped = BagRules.Assign(c, 2, "GadgetThermos")
		assert(swapped)
		Equal(
			table.concat(swapped, ","),
			slots("LauncherPine", "GadgetThermos"),
			"échange : l'objet déplacé prend l'autre place"
		)
		local cleared = BagRules.Assign(c, 1, "")
		assert(cleared)
		Equal(cleared[1], "")
	end)

	test("utilisation : vide, course, cadence, objet tenu (Hold) ou effet (Instant)", function()
		local c = collectionWith({ "GadgetThermos", "LauncherPine" })
		c.bag = { "GadgetThermos", "LauncherPine", "", "", "" }
		local instant = BagRules.Use(c, 1, 0, false, -math.huge, 100)
		assert(instant)
		Equal(instant.kind, "Instant")
		local hold = BagRules.Use(c, 2, 0, false, -math.huge, 100)
		assert(hold)
		Equal(hold.kind, "Hold")
		Equal(hold.held, true, "prise en main")
		local putAway = BagRules.Use(c, 2, 2, false, -math.huge, 100)
		assert(putAway)
		Equal(putAway.held, false, "2e pression : rangé")
		Equal(select(2, BagRules.Use(c, 3, 0, false, -math.huge, 100)), "Empty")
		Equal(select(2, BagRules.Use(c, 1, 0, true, -math.huge, 100)), "Racing", "rien en course")
		Equal(select(2, BagRules.Use(c, 1, 0, false, 99.9, 100)), "TooSoon")
		Equal(select(2, BagRules.Use(c, 5, 0, false, -math.huge, 100)), "SlotLocked")
		c.owned.GadgetThermos = nil
		Equal(select(2, BagRules.Use(c, 1, 0, false, -math.huge, 100)), "NotOwned", "objet plus possédé")
		Equal(BagRules.SnowballGadget("LauncherPine"), "Launcher")
		Nil(BagRules.SnowballGadget("GadgetThermos"))
	end)

	test("attribut BagSlots : MaxSlots champs, objets inconnus écartés à la lecture", function()
		local encoded = slots("GadgetThermos", "", "LauncherPine")
		Equal(BagRules.EncodeSlots({ "GadgetThermos", "", "LauncherPine" }), encoded)
		Equal(#string.split(encoded, ","), BagRules.MaxSlots, "toujours MaxSlots champs")
		local back = BagRules.DecodeSlots(encoded)
		Equal(table.concat(back, ","), encoded)
		local junk = BagRules.DecodeSlots("Inconnu,1bad,GadgetThermos,,,,,,")
		Equal(table.concat(junk, ","), slots("", "", "GadgetThermos"), "champs en trop écartés")
		Equal(#BagRules.DecodeSlots(nil), BagRules.MaxSlots)
	end)

	test("annonces : une par minute et par serveur ; diamant sans numéro jamais annoncé", function()
		local diamond =
			{ kind = "DiamondFrost" :: any, playerName = "A", userId = 1, itemId = "SkisGoldLeaf", serial = 12 }
		True(BagRules.CanAnnounce(diamond, -math.huge, 0))
		Equal(BagRules.CanAnnounce(diamond, 0, 59), false)
		True(BagRules.CanAnnounce(diamond, 0, 60))
		local pending = table.clone(diamond)
		pending.serial = 0
		Equal(BagRules.CanAnnounce(pending, -math.huge, 0), false, "n° en attente")
		local other = table.clone(diamond)
		other.kind = "Chat" :: any
		Equal(BagRules.CanAnnounce(other, -math.huge, 0), false, "genre inconnu")
		Equal(Network.Remotes.ServerAnnounce.direction, "ToClient")
		True(Network.Remotes.BagUse.rateLimit ~= nil and Network.Remotes.BagAssign.rateLimit ~= nil)
	end)

	test("touches : L2 dans BagHold, places dans Bag (croix, R2, 1 à 5) ; drapeau éteint", function()
		Equal(Features.Bag, false, "sac éteint tant que coffres, noms et relecture ne sont pas prêts")
		local contexts: { [string]: any } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local hold, bag = contexts.BagHold, contexts.Bag
		assert(hold and bag, "contextes BagHold et Bag")
		Equal(hold.enabledAtStart, false)
		Equal(bag.enabledAtStart, false)
		Equal(bag.sink, true, "L2 + croix n'ouvre pas aussi les raccourcis de la croix")
		True(bag.priority > contexts.Interact.priority and bag.priority < contexts.Build.priority)
		Equal(hold.actions[1].name, "BagModifier")
		Equal(hold.actions[1].bindings[1].key, "ButtonL2")
		local pad = { "DPadUp", "DPadRight", "DPadDown", "DPadLeft", "ButtonR2" }
		local keys = { "One", "Two", "Three", "Four", "Five" }
		for slot = 1, 5 do
			local action = bag.actions[slot]
			Equal(action.name, `BagSlot{slot}`)
			Equal(action.bindings[1].key, pad[slot])
			Equal(action.bindings[2].key, keys[slot])
		end
		-- L2 n'est plus pris dans Explore (la motoneige est sur Rond).
		for _, action in contexts.Explore.actions do
			for _, binding in action.bindings do
				True(binding.key ~= "ButtonL2", `Explore : {action.name} sur L2`)
			end
		end
		Equal(ClientContract.PlayerAttributes.BagOn, "BagOn")
	end)

	test("QA m2 : recharge centrale des objets « Instant » (capacité, sinon 3 s)", function()
		Equal(BagRules.InstantCooldown("GadgetThermos"), BagRules.DefaultInstantCooldown, "sans capacité : 3 s")
		True(BagRules.InstantCooldown("GadgetSkyLantern") >= BagRules.DefaultInstantCooldown)
		Equal(BagRules.CooldownLeft("GadgetThermos", nil, 100), 0, "jamais utilisé : prêt")
		Equal(BagRules.CooldownLeft("GadgetThermos", 100, 101), BagRules.DefaultInstantCooldown - 1)
		Equal(BagRules.CooldownLeft("GadgetThermos", 100, 100 + BagRules.DefaultInstantCooldown), 0)
	end)

	test("QA m1 : l'objet tenu doit rester celui de sa place", function()
		local bag = { "GadgetThermos", "GadgetShovel", "", "", "" }
		True(BagRules.HeldStillValid(bag, 4, 1, "GadgetThermos"))
		True(not BagRules.HeldStillValid(bag, 4, 1, "GadgetShovel"), "autre objet rangé à sa place : rangé")
		True(not BagRules.HeldStillValid(bag, 4, 3, "GadgetThermos"), "place vidée")
		True(not BagRules.HeldStillValid(bag, 1, 2, "GadgetShovel"), "place au-delà de la taille du sac")
		True(BagRules.HeldStillValid(bag, 4, nil, nil), "rien en main")
	end)
end
