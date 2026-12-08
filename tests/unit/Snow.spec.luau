--!strict
-- Snow.spec : tests de la neige de la piste (SnowRules : tronçons, usure, damage, terme Neige, états, forme sauvegardée) et de son usure dans la simulation (VisitorRules). Propriétaire : lead-luau-developer.
-- Critères GDD v1.3 §10.8 : n° 1 (neige neuve à 0, station fermée sans usure, 10 descentes = -0,625 par tronçon
-- depuis le 2026-12-08 : usure 1/16, retour PS5 du créateur « un damage par jour »),
-- 4 (terme Neige +5 / +3 / 0, jamais négatif), 15 (tronçon hors piste refusé). Miroir de
-- tools/validation/economy_phase3_sim.py (tronçons de 20 m, usure 0,5 par descente, arrondi au demi supérieur).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local SnowRules = require(ReplicatedStorage.Shared.Utilities.SnowRules)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type StationEnv = VisitorTypes.StationEnv

local S = VisitorTypes.Stages
local SLOPE_METERS = 315.8
local LIFT_METERS = 290

local function env(overrides: { [string]: any }?): StationEnv
	local value: { [string]: any } = {
		open = true,
		liftLevel = 1,
		liftLengthMeters = LIFT_METERS,
		slopeLengthMeters = SLOPE_METERS,
		rentalLevel = 1,
		cafeLevel = 1,
		stationBeauty = 0,
		cafeBeauty = 0,
		snow = {},
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function filled(count: number, quality: number): { number }
	return table.create(count, quality)
end

return function(test: TestKit.TestFn)
	test("Config : tronçons de 20 m, usure 1/16 par descente, départ 0, damée 100, seuils 60 / 20", function()
		Equal(Economy.Snow.SectionLength, 20)
		Equal(Economy.Snow.WearPerDescent, 0.0625)
		Equal(Economy.Snow.Start, 0)
		Equal(Economy.Snow.Groomed, 100)
		Equal(Economy.Snow.GroomedLabel, 60)
		Equal(Economy.Snow.TrackedLabel, 20)
	end)

	test("tronçons : un par 20 m commencés, au moins 1", function()
		Equal(SnowRules.SectionCount(SLOPE_METERS), 16)
		Equal(SnowRules.SectionCount(400), 20)
		Equal(SnowRules.SectionCount(150), 8)
		Equal(SnowRules.SectionCount(20), 1)
		Equal(SnowRules.SectionCount(20.5), 2)
		Equal(SnowRules.SectionCount(0), 1)
		Equal(SnowRules.SectionCount(0 / 0), 1, "NaN")
	end)

	-- ===== Critère 1 =====

	test("critère 1 : piste neuve ou retracée -> neige 0 « Tracée » sur chaque tronçon", function()
		local snow = SnowRules.Fresh(SLOPE_METERS)
		Equal(#snow, 16)
		for index, quality in snow do
			Equal(quality, 0, `tronçon {index}`)
		end
		Equal(SnowRules.StateOf(SnowRules.Mean(snow)), "Tracked")
		Equal(SnowRules.StateOf(20), "Marked")
		Equal(SnowRules.StateOf(60), "Groomed")
		Equal(SnowRules.StateOf(59.5), "Marked")
	end)

	test("critère 1 : 10 descentes font baisser d'exactement 0,625 chaque tronçon (plancher 0)", function()
		local snow = { 100, 80, 37.5, 0.5, 0 }
		SnowRules.WearInPlace(snow, 10)
		Equal(snow[1], 99.375)
		Equal(snow[2], 79.375)
		Equal(snow[3], 36.875)
		Equal(snow[4], 0, "plancher 0")
		Equal(snow[5], 0)
		local one = { 100 }
		for _ = 1, 10 do
			SnowRules.WearInPlace(one, 1)
		end
		Equal(one[1], 99.375, "10 usures successives = une usure de 10 (exact : 1/16)")
		local original = { 50, 50 }
		local copy = SnowRules.Wear(original, 4)
		Equal(original[1], 50, "Wear ne modifie pas l'original")
		Equal(copy[1], 49.75)
	end)

	test(
		"2026-12-08 : un jour de jeu au trafic maximal estimé (720 descentes) laisse une piste damée « Marquée »",
		function()
			local snow = filled(16, 100)
			for _ = 1, 720 do
				SnowRules.WearInPlace(snow, 1)
			end
			Equal(snow[1], 55, "100 - 720 / 16")
			Equal(SnowRules.StateOf(SnowRules.Mean(snow)), "Marked")
			True(SnowRules.SnowTerm(SnowRules.Mean(snow)) >= 3, "le bonus Neige reste là")
		end
	)

	test("critère 1 : station fermée 2 min -> la qualité ne bouge pas", function()
		local closed = env({ open = false, snow = filled(16, 100) })
		local state = VisitorRules.NewState(40, 0)
		local report = VisitorRules.NewReport()
		for _ = 1, 120 do
			VisitorRules.Step(state, closed, report)
		end
		Equal(report.descents, 0)
		for index, quality in closed.snow do
			Equal(quality, 100, `tronçon {index}`)
		end
	end)

	test("critère 1 : simulation ouverte -> chaque descente use tous les tronçons de 0,5", function()
		local open = env({ snow = filled(16, 100) })
		local state = VisitorRules.NewState(40, 0)
		local report = VisitorRules.NewReport()
		for _ = 1, 900 do
			VisitorRules.Step(state, open, report)
		end
		True(report.descents > 0, "des descentes terminées")
		local expected = math.max(0, 100 - Economy.Snow.WearPerDescent * report.descents)
		for index, quality in open.snow do
			Equal(quality, expected, `tronçon {index}`)
		end
		-- Le service reporte l'usure sur la neige sauvegardée avec le même nombre de descentes.
		local saved = filled(16, 100)
		SnowRules.WearInPlace(saved, report.descents)
		Equal(saved[1], expected)
	end)

	-- ===== Critère 4 =====

	test("critère 4 : terme Neige +5 à 100, +3 à 50, 0 à 0, jamais négatif", function()
		Equal(SnowRules.SnowTerm(100), 5)
		Equal(SnowRules.SnowTerm(50), 3, "2,5 arrondi au demi supérieur")
		Equal(SnowRules.SnowTerm(0), 0)
		Equal(SnowRules.SnowTerm(-40), 0, "jamais négatif")
		Equal(SnowRules.SnowTerm(250), 5, "borné")
		Equal(SnowRules.SnowTerm(0 / 0), 0)
		Equal(VisitorRules.SnowBonus(env({ snow = filled(16, 100) })), 5)
		Equal(VisitorRules.SnowBonus(env({ snow = { 100, 0 } })), 3, "moyenne 50")
		local walker: VisitorTypes.VisitorRecord = {
			id = 1,
			stage = S.WalkOut,
			timer = 1,
			duration = 15,
			needsRental = false,
			lapsLeft = 0,
			wait = 0,
			satExtra = 0,
			noCafe = false,
		}
		Equal(VisitorRules.Satisfaction(walker, env({ snow = filled(4, 100) })), 72, "60 + piste 7 + neige 5")
		Equal(VisitorRules.Satisfaction(walker, env({ snow = filled(4, 0) })), 67, "piste jamais damée : v1.2")
	end)

	-- ===== Damage par tronçon (tranche B) et critère 15 =====

	test("damage : un tronçon passe à 100 ; tronçon hors piste refusé sans effet (critère 15)", function()
		local snow = filled(16, 0)
		True(SnowRules.Groom(snow, 3))
		Equal(snow[3], 100)
		for _, bad in { 0, 17, -1, 2.5, 0 / 0, "3", nil } :: { any } do
			Equal(SnowRules.Groom(snow, bad), false, `indice {tostring(bad)}`)
		end
		local total = 0
		for _, quality in snow do
			total += quality
		end
		Equal(total, 100, "seul le tronçon 3 a changé")
		Equal(SnowRules.SectionAt(16, 0), 1)
		Equal(SnowRules.SectionAt(16, 19.9), 1)
		Equal(SnowRules.SectionAt(16, 20), 2)
		Equal(SnowRules.SectionAt(16, 319.9), 16)
		Nil(SnowRules.SectionAt(16, 320), "au-delà du dernier tronçon")
		Nil(SnowRules.SectionAt(16, -1))
	end)

	-- ===== Forme sauvegardée =====

	test("sauvegarde : qualité au demi-point (entiers 0..200) ; neige relue recalée sur la piste", function()
		Equal(SnowRules.EncodeQuality(37.5), 75)
		Equal(SnowRules.DecodeQuality(75), 37.5)
		Equal(SnowRules.EncodeQuality(100), 200)
		Equal(SnowRules.EncodeQuality(-3), 0)
		Equal(SnowRules.EncodeQuality(0 / 0), 0)
		local fresh, freshChanged = SnowRules.Resize(nil, SLOPE_METERS)
		Equal(#fresh, 16)
		True(freshChanged, "absente : neige neuve")
		local same, sameChanged = SnowRules.Resize(filled(16, 42.5), SLOPE_METERS)
		Equal(sameChanged, false)
		Equal(same[16], 42.5)
		local longer, longerChanged = SnowRules.Resize(filled(16, 100), 400)
		True(longerChanged)
		Equal(#longer, 20)
		Equal(longer[16], 100)
		Equal(longer[17], Economy.Snow.Start, "tronçons ajoutés : neige neuve")
		local fixed, fixedChanged = SnowRules.Resize({ 150, -2, 33.3 }, 60)
		True(fixedChanged)
		Equal(fixed[1], 100)
		Equal(fixed[2], 0)
		Equal(fixed[3], 33.3125, "arrondi au 1/16 (pas de l'usure)")
		-- Neige usée en cours de partie (pas de 1/16) : jamais « recalée » à la reconstruction.
		local worn, wornChanged = SnowRules.Resize(filled(16, 99.9375), SLOPE_METERS)
		Equal(wornChanged, false)
		Equal(worn[1], 99.9375)
		Equal(SnowRules.EncodeQuality(99.9375), 200, "sauvegarde au demi-point le plus proche")
		Equal(SnowRules.EncodeQuality(36.875), 74)
	end)
end
