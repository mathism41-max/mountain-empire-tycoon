--!strict
-- ConsumableView.spec : vue client des objets à lancer (QA-B3, Utilities/ConsumableViewRules) : drapeau éteint, charges et minuteurs décodés, refus locaux identiques au serveur (PotionRules.Drink, AuroraRules.CanStart), aurore offerte d'abord, clé de changement. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuroraRules = require(ReplicatedStorage.Shared.Utilities.AuroraRules)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local ConsumableViewRules = require(ReplicatedStorage.Shared.Utilities.ConsumableViewRules)
local Consumables = require(ReplicatedStorage.Shared.Types.Consumables)
local PotionRules = require(ReplicatedStorage.Shared.Utilities.PotionRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Attributs d'un joueur ItemsV7 allumé, rien d'actif.
local function snap(overrides: { [string]: any }?): Consumables.Snapshot
	local s: Consumables.Snapshot = {
		potionCharges = "0|0|0",
		cocoaEnds = "0|0",
		speedEnds = 0,
		posterEnds = 0,
		auroraNext = 0,
		auroraOwned = false,
		auroraGift = false,
		radioOwned = false,
		radioGiftAt = nil,
		spendFactor = 1,
		skyUntil = 0,
		skyCalmUntil = 0,
		skyOwner = "",
	}
	for key, value in overrides or {} do
		(s :: any)[key] = value
	end
	return s
end

local function potion(view: Consumables.ViewModel, id: string): Consumables.PotionView
	for _, p in view.potions do
		if p.id == id then
			return p
		end
	end
	error(`potion {id} absente`)
end

return function(test: TestKit.TestFn)
	test("ordre des charges = CollectionSave.PotionIds (chocolat, thermos, affiche)", function()
		Equal(#CollectionSave.PotionIds, 3)
		Equal(CollectionSave.PotionIds[1], PotionRules.CocoaId)
		Equal(CollectionSave.PotionIds[2], PotionRules.SpeedId)
		Equal(CollectionSave.PotionIds[3], PotionRules.PosterId)
	end)

	test("drapeau éteint (PotionCharges absent) : rien d'utilisable, aucun envoi", function()
		local off = snap({ auroraGift = true, potionCharges = "5|5|5" })
		off.potionCharges = nil -- attribut absent (un nil dans le littéral d'overrides serait ignoré)
		local view = ConsumableViewRules.Build(off, NOW)
		Equal(potion(view, "PotionLuckCocoa").charges, 0, "charges ignorées drapeau éteint")
		Equal(view.available, false)
		Equal(#view.owned, 0)
		Equal(#view.timers, 0)
		Equal(view.aurora.canLaunch, false)
		Equal(view.aurora.blocked, "Unavailable")
		Equal(view.radio.owned, false)
		for _, id in { "PotionLuckCocoa", "PotionSpeed", "PosterAdvert", "SkyAurora" } do
			local ok, refusal = ConsumableViewRules.Check(view, id)
			Equal(ok, false)
			Equal(refusal, "Unavailable", id)
		end
	end)

	test("charges décodées, potions possédées, NoCharge sans charge", function()
		local view = ConsumableViewRules.Build(snap({ potionCharges = "3|0|12" }), NOW)
		Equal(view.available, true)
		Equal(potion(view, "PotionLuckCocoa").charges, 3)
		Equal(potion(view, "PosterAdvert").charges, 12, "au-delà de 10 après un bonus (QA-B1)")
		Equal(#view.owned, 2)
		True(potion(view, "PotionLuckCocoa").canUse)
		local speed = potion(view, "PotionSpeed")
		Equal(speed.canUse, false)
		Equal(speed.blocked, "NoCharge")
		local bad = ConsumableViewRules.Build(snap({ potionCharges = "x|-4|99" }), NOW)
		Equal(potion(bad, "PotionLuckCocoa").charges, 0)
		Equal(potion(bad, "PotionSpeed").charges, 0)
		Equal(potion(bad, "PosterAdvert").charges, CollectionSave.Limits.PotionChargesMax, "borné au format")
	end)

	test("chocolat : 2 tasses -> CupsFull, 2 minuteurs triés", function()
		local view =
			ConsumableViewRules.Build(snap({ potionCharges = "2|0|0", cocoaEnds = `{NOW + 500}|{NOW + 100}` }), NOW)
		Equal(view.cocoaCups, 2)
		local cocoa = potion(view, "PotionLuckCocoa")
		Equal(cocoa.canUse, false)
		Equal(cocoa.blocked, "CupsFull")
		Equal(cocoa.endsAt, NOW + 500)
		Equal(#view.timers, 2)
		Equal(view.timers[1].cup, 2)
		Equal(view.timers[1].remaining, 100)
		Equal(view.timers[2].endsAt, NOW + 500)
	end)

	test("thermos au plafond -> AtMax ; affiche active : minuteur sur 30 min", function()
		local view = ConsumableViewRules.Build(
			snap({ potionCharges = "0|1|1", speedEnds = NOW + 1800, posterEnds = NOW + 600 }),
			NOW
		)
		Equal(potion(view, "PotionSpeed").blocked, "AtMax")
		True(potion(view, "PosterAdvert").canUse, "affiche à 10 min : +15 min encore possibles")
		Equal(#view.timers, 2)
		Equal(view.timers[1].id, "PosterAdvert")
		Equal(view.timers[1].totalSeconds, 1800)
	end)

	test("refus locaux = refus du serveur (PotionRules.Drink) sur des états variés", function()
		local rng = Random.new(7)
		for _ = 1, 300 do
			local charges = { rng:NextInteger(0, 2), rng:NextInteger(0, 2), rng:NextInteger(0, 2) }
			local c1 = if rng:NextNumber() < 0.5 then NOW + rng:NextInteger(-50, 600) else 0
			local c2 = if rng:NextNumber() < 0.5 then NOW + rng:NextInteger(-50, 600) else 0
			local sp = if rng:NextNumber() < 0.5 then NOW + rng:NextInteger(-50, 1800) else 0
			local po = if rng:NextNumber() < 0.5 then NOW + rng:NextInteger(-50, 1800) else 0
			local view = ConsumableViewRules.Build(
				snap({
					potionCharges = table.concat(charges, "|"),
					cocoaEnds = `{c1}|{c2}`,
					speedEnds = sp,
					posterEnds = po,
				}),
				NOW
			)
			local potions: { [string]: number } = {}
			for index, id in CollectionSave.PotionIds do
				potions[id] = charges[index]
			end
			local ends = { cocoa1 = c1, cocoa2 = c2, speed = sp, poster = po }
			for _, id in CollectionSave.PotionIds do
				local result, err = PotionRules.Drink(potions, ends, id, NOW)
				local ok, refusal = ConsumableViewRules.Check(view, id)
				Equal(ok, result ~= nil, id)
				Equal(refusal, err, id)
			end
		end
	end)

	test("aurore : offerte d'abord (sans recharge), puis possédée ; ciel occupé ou calme", function()
		local gift =
			ConsumableViewRules.Build(snap({ auroraGift = true, auroraOwned = true, auroraNext = NOW + 900 }), NOW)
		True(gift.aurora.canLaunch, "l'aurore offerte ignore la recharge du catalogue")
		Equal(gift.aurora.rechargeEndsAt, NOW + 900)
		local recharging = ConsumableViewRules.Build(snap({ auroraOwned = true, auroraNext = NOW + 900 }), NOW)
		Equal(recharging.aurora.blocked, "Recharging")
		Equal(recharging.aurora.waitSeconds, 900)
		local active =
			ConsumableViewRules.Build(snap({ auroraGift = true, skyUntil = NOW + 60, skyOwner = "Ana" }), NOW)
		Equal(active.aurora.blocked, "Active")
		Equal(active.aurora.ownerName, "Ana")
		True(active.aurora.skyActive)
		local calm = ConsumableViewRules.Build(snap({ auroraGift = true, skyCalmUntil = NOW + 120 }), NOW)
		Equal(calm.aurora.blocked, "SkyResting")
		Equal(calm.aurora.waitSeconds, 120)
		local none = ConsumableViewRules.Build(snap(), NOW)
		Equal(none.aurora.blocked, "Empty")
		local ok, refusal, wait = ConsumableViewRules.Check(calm, "SkyAurora")
		Equal(ok, false)
		Equal(refusal, "SkyResting")
		Equal(wait, 120)
		-- Mêmes règles que le serveur (aurore offerte : recharge 0).
		local sky = { activeUntil = 0, calmUntil = NOW + 120, ownerUserId = 0 }
		local serverOk, serverRefusal = AuroraRules.CanStart(sky, 0, NOW)
		Equal(serverOk, false)
		Equal(serverRefusal, "SkyResting")
	end)

	test("identifiant hors liste fermée -> Invalid", function()
		local view = ConsumableViewRules.Build(snap({ potionCharges = "1|1|1" }), NOW)
		for _, id in { "GadgetThermos", "", 5, true } :: { any } do
			local ok, refusal = ConsumableViewRules.Check(view, id)
			Equal(ok, false)
			Equal(refusal, "Invalid")
		end
	end)

	test("radio et facteur affiché ; valeurs invalides -> 1", function()
		local view =
			ConsumableViewRules.Build(snap({ radioOwned = true, radioGiftAt = NOW - 5, spendFactor = 1.1 }), NOW)
		True(view.radio.owned)
		Equal(view.radio.giftAt, NOW - 5)
		Equal(view.radio.spendFactor, 1.1)
		local bad = ConsumableViewRules.Build(snap({ spendFactor = 0 / 0 }), NOW)
		Equal(bad.radio.spendFactor, 1)
		Nil(bad.radio.giftAt)
	end)

	test("clé : change quand un effet finit, pas pendant le compte à rebours", function()
		local s = snap({ potionCharges = "1|0|0", cocoaEnds = `{NOW + 100}|0` })
		local a = ConsumableViewRules.Key(ConsumableViewRules.Build(s, NOW))
		local b = ConsumableViewRules.Key(ConsumableViewRules.Build(s, NOW + 50))
		local c = ConsumableViewRules.Key(ConsumableViewRules.Build(s, NOW + 101))
		Equal(a, b)
		True(a ~= c)
	end)
end
