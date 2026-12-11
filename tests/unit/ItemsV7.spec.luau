--!strict
-- ItemsV7.spec : règles pures des objets du catalogue v7 (COFFRES_V7 §4, §5, §7, §8) : potions (charges, 2 tasses, thermos et affiche plafonnés à 30 min, refus sans dépense), aurore (recharge 4 h, une par serveur, ciel calme 20 min), radio et affiche (facteurs « Customer »), pourboire (montant, plafonds par visiteur, minute et fenêtre sauvegardée), drapeau éteint. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuroraRules = require(ReplicatedStorage.Shared.Utilities.AuroraRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local PotionRules = require(ReplicatedStorage.Shared.Utilities.PotionRules)
local SpendRules = require(ReplicatedStorage.Shared.Utilities.SpendRules)
local TipRules = require(ReplicatedStorage.Shared.Utilities.TipRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

local function noEnds()
	return { cocoa1 = 0, cocoa2 = 0, speed = 0, poster = 0 }
end

return function(test: TestKit.TestFn)
	test("drapeau éteint par défaut", function()
		Equal(Features.ItemsV7, false)
	end)

	test("chocolat : 2 tasses au plus, chacune 10 min ; la 3e est refusée sans dépenser", function()
		local potions = { PotionLuckCocoa = 3 }
		local one = PotionRules.Drink(potions, noEnds(), "PotionLuckCocoa", NOW)
		assert(one)
		Equal(one.potions.PotionLuckCocoa, 2)
		Equal(potions.PotionLuckCocoa, 3, "entrée jamais modifiée")
		Equal(one.ends.cocoa1, NOW + 600)
		local two = PotionRules.Drink(one.potions, one.ends, "PotionLuckCocoa", NOW + 5)
		assert(two)
		Equal(two.ends.cocoa2, NOW + 605)
		Equal(PotionRules.CocoaCups(two.ends, NOW + 10), 2)
		local three, err = PotionRules.Drink(two.potions, two.ends, "PotionLuckCocoa", NOW + 10)
		Nil(three)
		Equal(err, "CupsFull")
		Equal(PotionRules.CocoaCups(two.ends, NOW + 601), 1, "1re tasse finie")
		local again = PotionRules.Drink(two.potions, two.ends, "PotionLuckCocoa", NOW + 601)
		assert(again, "une place libérée")
		Equal(again.ends.cocoa1, NOW + 1201)
		local _, empty = PotionRules.Drink({ PotionLuckCocoa = 0 }, noEnds(), "PotionLuckCocoa", NOW)
		Equal(empty, "NoCharge")
		local _, unknown = PotionRules.Drink({ GadgetThermos = 5 }, noEnds(), "GadgetThermos", NOW)
		Equal(unknown, "UnknownPotion")
	end)

	test("thermos et affiche : +10 / +15 min par charge, 30 min au plus, refus quand plein", function()
		local p = { PotionSpeed = 5, PosterAdvert = 5 }
		local ends = noEnds()
		local t = NOW
		for _ = 1, 3 do
			local r = PotionRules.Drink(p, ends, "PotionSpeed", t)
			assert(r)
			p, ends = r.potions, r.ends
		end
		Equal(ends.speed, NOW + 1800, "plafond 30 min")
		local _, full = PotionRules.Drink(p, ends, "PotionSpeed", t)
		Equal(full, "AtMax", "4e thermos refusé")
		Equal(p.PotionSpeed, 2, "charge gardée")
		Near(PotionRules.SpeedBonus(ends, NOW + 10, false), 0.1, 1e-9)
		Equal(PotionRules.SpeedBonus(ends, NOW + 10, true), 0, "en course : 0")
		local poster = PotionRules.Drink(p, ends, "PosterAdvert", NOW)
		assert(poster)
		Equal(poster.ends.poster, NOW + 900)
		True(PotionRules.PosterActive(poster.ends, NOW + 899))
		Equal(PotionRules.PosterActive(poster.ends, NOW + 900), false)
	end)

	test("aurore : recharge 4 h du propriétaire, une seule par serveur, puis 20 min de ciel calme", function()
		local sky = AuroraRules.NewSky()
		local ok = AuroraRules.CanStart(sky, 0, NOW)
		True(ok)
		local nextSky, charge = AuroraRules.Start(1, NOW)
		Equal(charge, NOW + 4 * 3600)
		Equal(nextSky.activeUntil, NOW + 600)
		Equal(nextSky.calmUntil, NOW + 600 + 1200)
		True(AuroraRules.IsActive(nextSky, NOW + 599))
		local other, refusal = AuroraRules.CanStart(nextSky, 0, NOW + 60)
		Equal(other, false)
		Equal(refusal, "Active", "un autre propriétaire attend la fin")
		local _, resting, wait = AuroraRules.CanStart(nextSky, 0, NOW + 700)
		Equal(resting, "SkyResting")
		Equal(wait, 1100)
		local _, recharging = AuroraRules.CanStart(AuroraRules.NewSky(), charge, NOW + 3600)
		Equal(recharging, "Recharging", "le propriétaire attend sa charge")
		True(AuroraRules.CanStart(nextSky, 0, NOW + 1800), "ciel libre après le calme")
	end)

	test("radio et affiche : facteurs « Customer » (×1,10 permanent, ×1,20 temporaire), bornés à ×2", function()
		Equal(EconomyShop.Radio.ItemId, "RadioVintage")
		Near(SpendRules.Permanent(true), 1.1, 1e-9)
		Equal(SpendRules.Permanent(false), 1)
		Near(SpendRules.Temporary(true, nil), 1.2, 1e-9)
		Near(SpendRules.Temporary(true, "Purple"), 1.44, 1e-9)
		Equal(SpendRules.Temporary(false, nil), 1)
		Near(SpendRules.Factor(1.1, 1.44), 1.584, 1e-9, "radio × affiche × soir violet")
		Equal(SpendRules.Factor(5, 5), SpendRules.MaxFactor)
		Equal(SpendRules.Factor(0 / 0, 0 / 0), 1)
	end)

	test("pourboire : 4 s de R_ref arrondies à 0,10 €, ×1,5 / ×2 le soir, 0,10 € au moins", function()
		Equal(TipRules.Amount(6_000), 400, "60 €/min -> 4 €")
		Equal(TipRules.Amount(6_000, 1.5), 600)
		Equal(TipRules.Amount(6_000, 2), 800)
		Equal(TipRules.Amount(1_234), 80, "82,2 c -> 80 c")
		Equal(TipRules.Amount(10), EconomyShop.Tip.MinCents)
		Equal(TipRules.Amount(0 / 0), EconomyShop.Tip.MinCents)
		Equal(TipRules.Amount(6_000, 10), 800, "multiplicateur borné à 2")
	end)

	test("pourboire : 1 par visiteur / 5 min, 6 par minute, 12 par fenêtre de 60 min (sauvegardée)", function()
		local session = TipRules.NewSession()
		local window = { start = 0, count = 0 }
		local w, s = TipRules.Check(session, window, "v1", NOW)
		assert(w and s)
		Equal(w.start, NOW)
		Equal(w.count, 1)
		Equal(window.count, 0, "entrée jamais modifiée")
		local _, _, again = TipRules.Check(s, w, "v1", NOW + 10)
		Equal(again, "VisitorCooldown")
		local cw, cs = w, s
		for index = 2, 6 do
			local nw, ns = TipRules.Check(cs :: any, cw :: any, `v{index}`, NOW + index)
			assert(nw and ns, `pourboire {index}`)
			cw, cs = nw, ns
		end
		local _, _, minute = TipRules.Check(cs :: any, cw :: any, "v7", NOW + 7)
		Equal(minute, "PerMinute", "7e pourboire dans la minute")
		-- Fenêtre pleine (12) sauvegardée : un nouveau serveur (session vide) refuse encore.
		local _, _, perWindow = TipRules.Check(TipRules.NewSession(), { start = NOW, count = 12 }, "v9", NOW + 600)
		Equal(perWindow, "PerWindow")
		local reopened = TipRules.Check(TipRules.NewSession(), { start = NOW, count = 12 }, "v9", NOW + 3600)
		assert(reopened, "fenêtre rouverte après 60 min")
		Equal(reopened.count, 1)
	end)

	test(
		"m3 (COFFRES_V7 §20.4) : nuit d'hôtel et hôte VIP × radio × affiche × soir (SpendRules.Apply)",
		function()
			Equal(SpendRules.Apply(10_000, 1), 10_000)
			Equal(SpendRules.Apply(10_000, SpendRules.Factor(SpendRules.Permanent(true), 1)), 11_000, "radio +10 %")
			Equal(SpendRules.Apply(10_000, 1.32), 13_200, "radio × affiche")
			Equal(SpendRules.Apply(10_001, 1.1), 11_001, "arrondi en dessous")
			Equal(SpendRules.Apply(10_000, 5), 20_000, "borné à MaxFactor")
			Equal(SpendRules.Apply(10_000, 0.5), 10_000, "jamais sous 1")
			Equal(SpendRules.Apply(10_000, 0 / 0), 10_000, "NaN -> 1")
			Equal(SpendRules.Apply(0, 1.5), 0)
			Equal(SpendRules.Apply(-5, 1.5), -5, "montant invalide rendu tel quel (refusé par l'appelant)")
		end
	)
end
