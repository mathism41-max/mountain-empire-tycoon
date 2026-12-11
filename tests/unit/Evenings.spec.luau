--!strict
-- Evenings.spec : soirs orangés et violets (DEC-105, docs/design/SOIREES.md §5 et §6) : fenêtre du soir (181 s), tirage déterministe (1 violet sur 5 à 7, jamais deux de suite, au plus 8 orangés), curseur sans rejeu, annonce une minute avant, bonus (chance, dépense, pourboire, légende), facteurs de la garde earnRate. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local EveningRules = require(ReplicatedStorage.Shared.Utilities.EveningRules)
local Evenings = require(ReplicatedStorage.Shared.Config.Evenings)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local SpendRules = require(ReplicatedStorage.Shared.Utilities.SpendRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("valeurs validées (SOIREES §5) et drapeau éteint", function()
		Equal(Evenings.FromClock, 16.75)
		Equal(Evenings.ToClock, 19.5)
		Equal(Evenings.PurpleOneIn, 6)
		Equal(Evenings.PurpleMaxOrangeRun, 8)
		Equal(Evenings.LegendMinGapSeconds, 600)
		Equal(Evenings.PurpleSalt, "MET_PurpleEvening_v1")
		Equal(Evenings.Orange.LuckPct, 25)
		Equal(Evenings.Purple.LuckPct, 75)
		Equal(Evenings.Orange.SpendPct, 10)
		Equal(Evenings.Purple.SpendPct, 20)
		Equal(Evenings.Orange.TipMult, 1.5)
		Equal(Evenings.Purple.TipMult, 2)
		Equal(Features.Evenings, true, "drapeau allumé (créateur, revue de la carte des 6 heures, 2026-12-11)")
	end)

	test("hachage : vecteurs de référence (port Python identique, scratchpad evening_sim.py)", function()
		Equal(EveningRules.Hash32(""), 2_872_998_923)
		Equal(EveningRules.Hash32("a"), 444_641_715)
		Equal(EveningRules.Hash32("MET_PurpleEvening_v1" .. tostring(Evenings.SeedCycle)), 2_242_645_843)
	end)

	test("fenêtre : 16 h 45 -> 19 h 30 du cycle, 181,25 s, une par cycle de 20 min", function()
		local day = EconomyAlpha.DayCycle
		local startsAt, endsAt = EveningRules.Window(0)
		Near(startsAt - day.AnchorOffset, 731.25, 1e-9, "16 h 45 : 9,75 h de jour × 75 s")
		Near(endsAt - day.AnchorOffset, 912.5, 1e-9, "19 h 30 : 900 s + 0,5 h de nuit × 25 s")
		Near(endsAt - startsAt, 181.25, 1e-9)
		local s2 = EveningRules.Window(1)
		Equal(s2 - startsAt, day.DaySeconds + day.NightSeconds)
	end)

	test(
		"tirage sur 20 000 cycles : 1 violet sur 5 à 7, jamais deux de suite, au plus 8 orangés d'affilée",
		function()
			local cursor = EveningRules.NewCursor()
			local purples, run, maxRun, doubles = 0, 0, 0, 0
			local previous = false
			for _ = 1, 20_000 do
				local kind
				cursor, kind = EveningRules.Step(cursor)
				local purple = kind == "Purple"
				if purple then
					purples += 1
					run = 0
					if previous then
						doubles += 1
					end
				else
					run += 1
					maxRun = math.max(maxRun, run)
				end
				previous = purple
			end
			True(purples >= 20_000 / 7 and purples <= 20_000 / 5, `violets : {purples}`)
			Equal(doubles, 0, "jamais deux violets de suite")
			True(maxRun <= 8, `série d'orangés : {maxRun}`)
			Equal(purples, 3_552, "même calendrier que le port Python (déterminisme)")
		end
	)

	test("KindOf : même résultat avec ou sans curseur, et sans rejeu quand le curseur est à jour", function()
		local seed = Evenings.SeedCycle
		local kinds: { string } = {}
		local cursor = EveningRules.NewCursor()
		for index = 1, 200 do
			local kind
			cursor, kind = EveningRules.Step(cursor)
			kinds[index] = kind
		end
		for _, index in { 1, 2, 37, 120, 200 } do
			local fresh = EveningRules.KindOf(seed + index - 1)
			Equal(fresh, kinds[index], `cycle {index} sans curseur`)
		end
		local kind, after = EveningRules.KindOf(seed + 199, cursor)
		Equal(kind, kinds[200], "curseur au même cycle")
		Equal(after, cursor, "aucun rejeu : même curseur")
		local prev = EveningRules.KindOf(seed + 198, cursor)
		Equal(prev, kinds[199], "cycle précédent lu dans le curseur")
		Equal(EveningRules.KindOf(seed - 5), "Orange", "avant SeedCycle : orangé")
	end)

	test("état : soir seulement dans la fenêtre ; annonce du violet une minute avant", function()
		local cursor = EveningRules.NewCursor()
		local purpleCycle: number? = nil
		local c = Evenings.SeedCycle - 1
		while purpleCycle == nil do
			local kind
			cursor, kind = EveningRules.Step(cursor)
			c += 1
			if kind == "Purple" then
				purpleCycle = c
			end
		end
		local cycle = purpleCycle :: number
		local startsAt, endsAt = EveningRules.Window(cycle)
		local before = EveningRules.At(startsAt - 30)
		Nil(before.kind, "avant le soir : aucun")
		Equal(before.nextKind, "Purple")
		True(before.announce, "annonce 30 s avant")
		local early = EveningRules.At(startsAt - 120)
		Equal(early.announce, false, "pas d'annonce 2 min avant")
		local during = EveningRules.At(startsAt + 10)
		Equal(during.kind, "Purple")
		Equal(during.endsAt, endsAt)
		local after = EveningRules.At(endsAt + 1)
		Nil(after.kind, "après la fin")
		Equal(after.announce, false, "jamais deux violets de suite : pas d'annonce")
	end)

	test("bonus : chance de variantes dans le plafond ×2,25 ; dépense ; pourboire ; légende", function()
		Equal(EveningRules.LuckPct("Orange"), 25)
		Equal(EveningRules.LuckPct("Purple"), 75)
		Equal(EveningRules.LuckPct(nil), 0)
		Near(EveningRules.SpendFactor("Orange"), 1.1, 1e-9)
		Near(EveningRules.SpendFactor("Purple"), 1.2, 1e-9)
		Equal(EveningRules.SpendFactor(nil), 1)
		Equal(EveningRules.TipMult("Purple"), 2)
		Equal(EveningRules.TipMult(nil), 1)
		True(EveningRules.ShouldCallLegend("Purple", nil, 1000))
		True(EveningRules.ShouldCallLegend("Purple", 0, 600))
		Equal(EveningRules.ShouldCallLegend("Purple", 500, 1000), false, "dernier légendaire il y a 500 s")
		Equal(EveningRules.ShouldCallLegend("Orange", nil, 1000), false)
		-- Critère 3 : soir + aurore + 2 tasses = ×2,25 exactement (plafond).
		local frost, diamond = ChestRules.LuckMultipliers(false, { aurora = true, cocoaCups = 2, eveningPct = 75 })
		Near(frost, 2.25, 1e-9)
		Near(diamond, 2.25, 1e-9)
		local orangeFrost = ChestRules.LuckMultipliers(false, { aurora = false, cocoaCups = 0, eveningPct = 25 })
		Near(orangeFrost, 1.25, 1e-9, "soir orangé seul : givré 2,5 %")
	end)

	test(
		"garde earnRate : soir dans le facteur temporaire, radio dans la référence ; nil = formule d'avant",
		function()
			local base = {
				level = 50,
				treeShare = 0.5,
				spendMultiplier = 1,
				night = false,
				rush = false,
				bus = false,
			}
			local before = EconomyRules.EarnRateThresholdCents(base)
			local same = table.clone(base) :: any
			same.permanentFactor = 1
			same.tempFactor = 1
			Equal(EconomyRules.EarnRateThresholdCents(same), before, "facteurs à 1 : seuil inchangé")
			local evening = table.clone(base) :: any
			evening.tempFactor = SpendRules.Temporary(true, "Purple")
			True(EconomyRules.EarnRateThresholdCents(evening) > before, "affiche + soir violet : seuil plus haut")
			local wild = table.clone(base) :: any
			wild.tempFactor = 1e9
			wild.permanentFactor = 0 / 0
			local capped = table.clone(base) :: any
			capped.tempFactor = 2
			Equal(EconomyRules.EarnRateThresholdCents(wild), EconomyRules.EarnRateThresholdCents(capped), "bornes")
		end
	)

	-- 2026-12-11 (soirs allumés) : Fête × affiche × soir donnait ×2,88. Limite de cumul lue dans la Config :
	-- EconomyShop.ChestBonus.MaxPartyPoster (×2,40, BONUS_COFFRES §5.1, DEC-136) ; SpendRules.CapTemporary.
	test("cumul Fête × affiche × soir : jamais au-dessus de la limite de la Config (×2,40)", function()
		local cap = EconomyShop.ChestBonus.MaxPartyPoster
		Near(cap, 2.4, 1e-9, "limite en vigueur")
		local fete = EconomyProgression.Boosts.Party.Multiplier
		Equal(fete, 2, "Fête ×2")
		Near(1 + ItemCapabilities.Potions.AffluencePct / 100, 1.2, 1e-9, "affiche ×1,20")
		local function total(poster: boolean, evening: EveningRules.EveningKind?, group: number): number
			return group * SpendRules.CapTemporary(SpendRules.Temporary(poster, evening), group)
		end
		-- Les 3 ensemble : ×2,88 sans limite (violet), ×2,64 (orangé) -> ×2,40.
		Near(fete * SpendRules.Temporary(true, "Purple"), 2.88, 1e-9, "sans limite : ×2,88")
		Near(total(true, "Purple", fete), cap, 1e-9, "Fête × affiche × soir violet = limite")
		Near(total(true, "Orange", fete), cap, 1e-9, "Fête × affiche × soir orangé = limite")
		-- Deux sur trois : déjà dans la limite, inchangés.
		Near(total(true, nil, fete), 2.4, 1e-9, "Fête × affiche = ×2,40 (inchangé)")
		Near(total(false, "Purple", fete), 2.4, 1e-9, "Fête × soir violet = ×2,40 (inchangé)")
		Near(total(false, "Orange", fete), 2.2, 1e-9, "Fête × soir orangé = ×2,20 (inchangé)")
		-- Sans Fête : affiche × soir inchangés (×1,44 au plus).
		Near(total(true, "Purple", 1), 1.44, 1e-9, "affiche × soir violet sans Fête")
		Near(total(false, "Orange", 1), 1.1, 1e-9, "soir orangé seul")
		Equal(total(false, nil, 1), 1, "rien")
		-- Groupe déjà au-dessus de la limite (courbe B : boost gagné ×5) : il garde sa valeur, rien n'y est ajouté.
		Equal(SpendRules.CapTemporary(1.44, 5), 1, "×5 : affiche et soir n'ajoutent rien")
		-- Entrées invalides : bornées, jamais sous 1.
		Equal(SpendRules.CapTemporary(0 / 0, 2), 1, "NaN")
		Equal(SpendRules.CapTemporary(1.44, 0 / 0), 1.44, "groupe NaN = 1")
		Equal(SpendRules.CapTemporary(0.5, 1), 1, "jamais sous 1")
		-- Garde earnRate : elle reçoit le facteur LIMITÉ (CustomerSpend.Temporary) ; Fête × facteur <= limite.
		local kinds: { EveningRules.EveningKind } = { "Orange", "Purple" }
		for _, evening in kinds do
			local temp = SpendRules.CapTemporary(SpendRules.Temporary(true, evening), fete)
			True(
				fete * EconomyRules.TempSpendFactor({ tempFactor = temp } :: any) <= cap + 1e-9,
				`garde, soir {evening}`
			)
		end
	end)
end
