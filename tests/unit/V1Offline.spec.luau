--!strict
-- V1Offline.spec : lot V1-1 de la V1 (DEC-066) : gains hors ligne (critères de CONTENU_V1 §3.7 et PHASE4 B1 : 4 min -> 0, 1 h à 100 €/min avec 1 poste = 1 200,00 €, plafond 2 h / 2 h 30, date future, pas de second versement, référence sans boost), garde-fou relevé, valeurs V1 reprises dans Config/EconomyAlpha, entier `v1` (V1Save) et schéma v13. Propriétaire : lead-luau-developer.
-- Modules PURS seulement : Utilities/OfflineRules, Utilities/V1Save, Types/PlayerData, Config. OfflineService (horloge,
-- crédit, Remote Notice) se vérifie en Play (MET_Debug "Offline" / "OfflineSimulate").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alpha = require(ReplicatedStorage.Shared.Types.Alpha)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local EconomySummit = require(ReplicatedStorage.Shared.Config.EconomySummit)
local EconomyTypes = require(ReplicatedStorage.Shared.Types.Economy)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SummitRules = require(ReplicatedStorage.Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local V1 = require(ReplicatedStorage.Shared.Types.V1)
local V1Save = require(ReplicatedStorage.Shared.Utilities.V1Save)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local HOUR = 3600
local BASE_MAX = EconomyAlpha.Offline.MaxSeconds

-- Départ type : 100 €/min de référence (10 000 centimes), 1 poste embauché, station ouverte.
local function away(secondsAgo: number, overrides: { [string]: any }?): Alpha.AwayData
	local a: Alpha.AwayData =
		{ departedAt = NOW - secondsAgo, refCents = 10_000, roles = 1, wasOpen = true, teleport = false }
	for key, value in overrides or {} do
		(a :: any)[key] = value
	end
	return a
end

local function completeChalet(): number
	local gc = SummitRules.WithDiscovered(0)
	for index = 1, SummitRules.BlockCount do
		gc = SummitRules.WithBlock(gc, index)
	end
	return gc
end

local function corrected(corrections: { PlayerData.Correction }, field: string): PlayerData.Correction?
	for _, correction in corrections do
		if correction.field == field then
			return correction
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : hors ligne de DEC-029 sans écart, garde-fou relevé à 15 000 €/min (DEC-066)", function()
		local o = EconomyAlpha.Offline
		Equal(o.Rate, 0.15)
		Equal(o.PerRole, 0.05)
		Equal(o.MaxRate, 0.25)
		Equal(o.MaxSeconds, 2 * HOUR)
		Equal(o.MinAbsenceSeconds, 5 * 60)
		Equal(o.RefWindowSeconds, 10 * 60)
		Equal(EconomySummit.OfflineExtraSeconds, 30 * 60, "grand chalet : 2 h 30")
		Equal(Limits.MaxOfflineRefCents, 1_500_000, "15 000,00 € par minute")
		True(Limits.MaxOfflineRefCents > 232_300, "au-dessus de la courbe à 3 h (2 323 €/min)")
	end)

	test("Config : valeurs de CONTENU_V1 reprises dans EconomyAlpha.V1 (14 étapes, 111 000 €)", function()
		local v = EconomyAlpha.V1
		Equal(v.ThirdSlopeBonusCents, 80_000)
		local total = 0
		local index = 0
		for _, key in { "School", "AltBar", "Treehouse", "Hotel", "SchoolL2", "HotelL2" } do
			for _, step in ((v :: any)[key] :: EconomyAlpha.V1BuildingConfig).Steps do
				index += 1
				Equal(step.Plate, V1.Plates[index], `étape {index}`)
				total += step.Price
			end
		end
		Equal(index, 14)
		Equal(total, 11_100_000, "total 111 000 €")
		Equal(v.School.UnlockSkiers, 1_500)
		Equal(v.School.Steps[1].StudentsPerMin, 8, "tapis actif dès l'étape 1 (DEC-066 point 1)")
		Equal(v.School.Steps[3].LessonCents, 650)
		Equal(v.School.OpenBonusCents, 250_000)
		Equal(v.AltBar.UnlockSkiers, 4_000)
		Equal(v.AltBar.PriceCents, 450)
		Equal(v.AltBar.ChairSkierShare, 0.25)
		Equal(v.Treehouse.OpenBonusCents, 0, "cabane : aucune prime (D9)")
		Equal(v.Hotel.UnlockSkiers, 6_000)
		Equal(v.Hotel.OpenBonusCents, 600_000)
		local hotel = v.Hotel :: any
		Equal(math.round(hotel.Rooms * hotel.Occupancy * hotel.NightCents), 275_400, "2 754,00 € par aube")
		local suites = v.HotelL2 :: any
		Equal(math.round(suites.Rooms * suites.Occupancy * suites.NightCents), 918_000, "+9 180,00 € par aube")
		Equal(v.SchoolL2.Steps[2].StudentsPerMin, 20)
		Equal(v.SchoolL2.Steps[2].LessonCents, 1_250)
		True(table.isfrozen(v.School.Steps[1]), "Config gelée")
	end)

	test('raison de crédit "Offline" : réservée (payeur unique), ni recette client ni prime', function()
		True(EconomyTypes.CreditReasons.Offline == true)
		Equal(EconomyRules.IsPublicCreditReason("Offline"), false, "jamais par Credit public")
		Equal(EconomyRules.CountsAsEarned("Offline"), false)
		Equal(EconomyRules.CountsAsBonus("Offline"), false)
	end)

	-- ===== Taux et gain =====

	test("taux : 15 % + 5 % par poste embauché, au plus 25 %", function()
		Equal(OfflineRules.RatePct(0), 15)
		Equal(OfflineRules.RatePct(1), 20)
		Equal(OfflineRules.RatePct(2), 25)
		Equal(OfflineRules.RatePct(3), 25, "plafond")
		Equal(OfflineRules.RatePct(0 / 0), 15, "NaN : aucun poste")
		Equal(OfflineRules.RatePct(-4), 15)
	end)

	test("critère : absence de 4 min -> 0 €", function()
		local result = OfflineRules.Settle(away(4 * 60), NOW, BASE_MAX)
		Equal(result.cents, 0)
		Equal(result.outcome, "TooShort")
		Equal(OfflineRules.Settle(away(5 * 60 - 1), NOW, BASE_MAX).cents, 0, "4 min 59 s : 0 €")
		True(OfflineRules.Settle(away(5 * 60), NOW, BASE_MAX).cents > 0, "5 min pile : versé")
	end)

	test("critère : 1 h, référence 100 €/min, 1 poste -> 1 200,00 € exactement (20 %)", function()
		local result = OfflineRules.Settle(away(HOUR), NOW, BASE_MAX)
		Equal(result.outcome, "Paid")
		Equal(result.cents, 120_000)
		Equal(result.ratePct, 20)
		Equal(result.seconds, HOUR)
		Equal(result.absenceSeconds, HOUR)
		-- PHASE4 B1 : 0 rôle -> 900,00 €.
		Equal(OfflineRules.Settle(away(HOUR, { roles = 0 }), NOW, BASE_MAX).cents, 90_000)
		Equal(OfflineRules.Payout(10_000, 20, HOUR), 120_000)
	end)

	test("critère : 3 h et 30 jours d'absence -> plafond de 2 h (2 h 30 avec le grand chalet)", function()
		local cap = 10_000 * 20 * 2 * HOUR // 6000 -- 2 400,00 €
		for _, seconds in { 3 * HOUR, 30 * 24 * HOUR } do
			local result = OfflineRules.Settle(away(seconds), NOW, BASE_MAX)
			Equal(result.seconds, 2 * HOUR, `{seconds} s comptées 2 h`)
			Equal(result.cents, cap)
		end
		local chaletMax = SummitRules.OfflineMaxSeconds(completeChalet(), BASE_MAX)
		Equal(chaletMax, 2 * HOUR + 30 * 60)
		local withChalet = OfflineRules.Settle(away(3 * HOUR), NOW, chaletMax)
		Equal(withChalet.seconds, 9_000)
		-- DEC-107 J : les 30 min au-delà de 2 h sont des heures de nuit (taux / 5) : 2 400 € + 600 € / 5 = 2 520,00 €.
		Equal(withChalet.cents, 252_000, "2 h 30 : 2 520,00 € (heures de nuit)")
		Equal(SummitRules.OfflineMaxSeconds(0, BASE_MAX), BASE_MAX, "sans chalet : 2 h")
	end)

	test("critère : date de départ dans le futur -> 0 €, aucune erreur", function()
		local ok, result = pcall(OfflineRules.Settle, away(-60), NOW, BASE_MAX)
		True(ok, "aucune erreur")
		Equal(result.cents, 0)
		Equal(result.outcome, "Future")
		local _, consumed = OfflineRules.Settle(away(-60), NOW, BASE_MAX)
		Equal(consumed.departedAt, 0, "horodatage consommé quand même")
		Equal(OfflineRules.Settle(away(HOUR), 0 / 0, BASE_MAX).cents, 0, "horloge NaN : 0 €")
	end)

	test("critère : pas de second versement (horodatage consommé ; reconnexion immédiate)", function()
		local before = away(HOUR)
		local first, consumed = OfflineRules.Settle(before, NOW, BASE_MAX)
		Equal(first.cents, 120_000)
		Equal(before.departedAt, NOW - HOUR, "l'entrée n'est pas modifiée")
		Equal(consumed.departedAt, 0)
		Equal(consumed.teleport, false)
		Equal(consumed.refCents, 10_000, "référence gardée pour la session suivante")
		local second = OfflineRules.Settle(consumed, NOW + 5, BASE_MAX)
		Equal(second.cents, 0)
		Equal(second.outcome, "None")
		-- Pendant la session, OfflineService note chaque seconde le dernier instant de présence : une reconnexion 30 s
		-- après le départ est trop courte.
		local reconnect = OfflineRules.Settle(away(30), NOW, BASE_MAX)
		Equal(reconnect.cents, 0)
		Equal(reconnect.outcome, "TooShort")
	end)

	test("station fermée au départ, « Jouer seul », référence nulle -> 0 €", function()
		Equal(OfflineRules.Settle(away(HOUR, { wasOpen = false }), NOW, BASE_MAX).outcome, "Closed")
		local teleport, consumed = OfflineRules.Settle(away(HOUR, { teleport = true }), NOW, BASE_MAX)
		Equal(teleport.outcome, "Teleport")
		Equal(teleport.cents, 0, "une téléportation n'est pas une absence")
		Equal(consumed.teleport, false, "drapeau consommé")
		Equal(OfflineRules.Settle(away(HOUR, { refCents = 0 }), NOW, BASE_MAX).outcome, "NoReference")
		Equal(OfflineRules.Settle(away(HOUR, { departedAt = 0 }), NOW, BASE_MAX).outcome, "None")
	end)

	test("garde-fou : une référence au-delà de Limits.MaxOfflineRefCents est bornée", function()
		local huge = OfflineRules.Settle(away(HOUR, { refCents = Limits.MaxOfflineRefCents * 10 }), NOW, BASE_MAX)
		Equal(huge.cents, Limits.MaxOfflineRefCents * 20 * HOUR // 6000)
		local max = OfflineRules.Settle(
			away(30 * 24 * HOUR, { refCents = Limits.MaxOfflineRefCents, roles = 3 }),
			NOW,
			SummitRules.OfflineMaxSeconds(completeChalet(), BASE_MAX)
		)
		-- DEC-107 J : 15 000 €/min x 25 % x (120 + 30 / 5) min = 472 500 € (avant : 562 500 €, sans heures de nuit).
		Equal(max.cents, 47_250_000, "pire cas à 2 h 30 : 472 500 €")
		True(max.cents < Limits.MaxCents)
	end)

	-- ===== Référence =====

	test(
		"référence : moyenne par minute des secondes ouvertes ; moins de 60 s -> aucune nouvelle référence",
		function()
			local window = OfflineRules.NewWindow()
			Equal(window.size, 600, "10 minutes")
			for _ = 1, 59 do
				OfflineRules.Push(window, 100)
			end
			Nil(OfflineRules.Reference(window), "59 s : référence précédente gardée")
			OfflineRules.Push(window, 100)
			Equal(OfflineRules.Reference(window), 6_000, "1 €/s = 60 €/min")
			-- Fenêtre glissante : 600 s à 100 puis 600 s à 50 -> seules les 10 dernières minutes comptent.
			for _ = 1, 600 do
				OfflineRules.Push(window, 100)
			end
			for _ = 1, 600 do
				OfflineRules.Push(window, 50)
			end
			Equal(OfflineRules.Reference(window), 3_000)
			local capped = OfflineRules.NewWindow()
			for _ = 1, 60 do
				OfflineRules.Push(capped, 1e9)
			end
			Equal(OfflineRules.Reference(capped), Limits.MaxOfflineRefCents, "bornée par le garde-fou")
		end
	)

	test("critère : partir pendant un boost x2 -> la référence est celle sans boost", function()
		local plain = OfflineRules.NewWindow()
		local boosted = OfflineRules.NewWindow()
		local mixed = OfflineRules.NewWindow()
		for second = 1, 120 do
			OfflineRules.Push(plain, OfflineRules.Unboosted(100, 1))
			-- Fête : les clients paient le double ; la recette est ramenée à sa valeur sans boost.
			OfflineRules.Push(boosted, OfflineRules.Unboosted(200, 2))
			if second <= 60 then
				OfflineRules.Push(mixed, OfflineRules.Unboosted(100, 1))
			else
				OfflineRules.Push(mixed, OfflineRules.Unboosted(200, 2))
			end
		end
		Equal(OfflineRules.Reference(plain), 6_000)
		Equal(OfflineRules.Reference(boosted), 6_000, "boost pendant toute la fenêtre")
		Equal(OfflineRules.Reference(mixed), 6_000, "boost sur la dernière minute (départ pendant la Fête)")
		Equal(OfflineRules.Unboosted(100, 0.5), 100, "multiplicateur < 1 : jamais de hausse")
		Equal(OfflineRules.Unboosted(-5, 1), 0)
		Equal(OfflineRules.Unboosted(0 / 0, 2), 0)
	end)

	-- Relecture QA ItemsV7 (2026-12-11) : COFFRES_V7 §19.1 : référence sans AUCUN temporaire (affiche, soir compris),
	-- avec les permanents. Avant : seule la Fête était retirée ; une affiche bue avant de partir donnait ×1,2 hors ligne.
	test("référence hors ligne : ni Fête, ni affiche, ni soir ; radio et pass gardés", function()
		local base = 100
		local radio, pass = 1.1, 2
		-- Recette créditée = base × groupe × temporaire (déjà limité à ×2,40 avec le groupe) × permanents.
		local cases = {
			{ group = 1, temp = 1, label = "rien" },
			{ group = 1, temp = 1.2, label = "affiche" },
			{ group = 1, temp = 1.2 * 1.2, label = "affiche × soir violet" },
			{ group = 2, temp = 1.2, label = "Fête × affiche (limite ×2,40)" },
			{ group = 5, temp = 1, label = "boost gagné ×5 (temporaire ramené à 1)" },
		}
		for _, case in cases do
			local credited = base * case.group * case.temp * radio * pass
			local counted = OfflineRules.BaseCustomer(credited, case.group, case.temp)
			True(math.abs(counted - base * radio * pass) < 1e-6, `{case.label} : {counted} au lieu de 220`)
		end
		local window = OfflineRules.NewWindow()
		for _ = 1, 600 do
			OfflineRules.Push(window, OfflineRules.BaseCustomer(100 * 1.2, 1, 1.2))
		end
		Equal(OfflineRules.Reference(window), 6_000, "10 min sous l'affiche : même référence que sans elle")
		Equal(OfflineRules.BaseCustomer(100, 0.5, 0.5), 100, "facteurs < 1 : jamais de hausse")
		Equal(OfflineRules.BaseCustomer(100, 0 / 0, math.huge), 100, "facteurs illisibles : 1")
		Equal(OfflineRules.BaseCustomer(-5, 2, 1.2), 0)
	end)

	-- ===== Entier `v1` (CONTENU_V1 §3.9) =====

	test("v1 : codage, plaques, emplacements, plafond du format", function()
		Equal(V1Save.V1Max, 2 ^ 37 - 1, "bits 21-36 : jour du chocolat d'Émile (lot V1-3 bis)")
		Equal(V1Save.PlateCount, 14)
		local state = V1Save.Decode(V1Save.V1Max)
		Equal(state.plates, 2 ^ 14 - 1)
		True(state.schoolSiteB and state.hotelSiteB and state.spawnTreehouse)
		Equal(state.barSite, 3, "format : 2 bits (3 = inexistant, ramené à A par Sanitize)")
		local value = V1Save.Encode({
			plates = 0,
			schoolSiteB = true,
			hotelSiteB = false,
			barSite = 2,
			treehouseSite = 1,
			spawnTreehouse = false,
			chocolateDay = 0,
		})
		Equal(value, 2 ^ 14 + 2 * 2 ^ 16 + 2 ^ 18)
		local decoded = V1Save.Decode(value)
		Equal(decoded.barSite, 2)
		Equal(decoded.treehouseSite, 1)
		Equal(V1Save.Encode(decoded), value, "aller-retour exact")
		local withSchool = V1Save.WithPlate(0, "School1")
		Equal(withSchool, 1)
		Equal(V1Save.WithPlate(withSchool, "School1"), 1, "idempotent")
		True(V1Save.HasPlate(V1Save.WithPlate(0, "HotelL2_2"), "HotelL2_2"))
		Equal(V1Save.WithPlate(0, "HotelL2_2"), 2 ^ 13, "dernière plaque = bit 13")
		Equal(V1Save.HasPlate(withSchool, "School2"), false)
	end)

	test("v1 : assainissement prudent (absent = 0, jamais un achat retiré)", function()
		local absent, none = V1Save.Sanitize(nil)
		Equal(absent, 0)
		Equal(#none, 0, "absent : aucune correction")
		local fromText, typeIssues = V1Save.Sanitize("9999")
		Equal(fromText, 0)
		Equal(typeIssues[1], "type")
		Equal((V1Save.Sanitize(0 / 0)), 0)
		Equal((V1Save.Sanitize(-1)), 0)
		local wide, bitIssues = V1Save.Sanitize(2 ^ 37 + 1)
		Equal(wide, 1, "bits au-delà du format écartés, plaque gardée")
		Equal(bitIssues[1], "bits")
		local badSite, siteIssues = V1Save.Sanitize(3 * 2 ^ 16)
		Equal(badSite, 0, "bar sur un emplacement inexistant -> A")
		Equal(siteIssues[1], "site")
		local spawn, spawnIssues = V1Save.Sanitize(2 ^ 20)
		Equal(spawn, 0, "apparition à la cabane sans cabane : retirée")
		Equal(spawnIssues[1], "spawn")
		local withTreehouse = V1Save.WithPlate(V1Save.WithPlate(0, "Treehouse1"), "Treehouse2") + 2 ^ 20
		local kept, keptIssues = V1Save.Sanitize(withTreehouse)
		Equal(kept, withTreehouse)
		Equal(#keptIssues, 0)
		local orphan, orphanIssues = V1Save.Sanitize(V1Save.WithPlate(0, "School2"))
		Equal(orphan, V1Save.WithPlate(0, "School2"), "étape orpheline GARDÉE")
		Equal(orphanIssues[1], "orphan")
		local max, maxIssues = V1Save.Sanitize(V1Save.Encode(V1Save.Decode(2 ^ 21 - 1 - 2 ^ 16 - 2 ^ 18)))
		True(max > 0)
		Equal(#maxIssues, 0, "toutes les plaques, sites B et C, apparition : aucune correction")
	end)

	-- ===== Schéma v13 =====

	test(
		"schéma v13 : migration v12 -> v13 (v1 = 0, aucun gain hors ligne rétroactif), garde, aller-retour",
		function()
			Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
			Equal(PlayerData.Default(NOW).v1, 0)
			local record = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
			record.schemaVersion = 12
			record.v1 = nil
			record.vl = nil -- champ v14 (lotissements)
			record.vn = nil -- champ v15 (niveaux des commerces du village)
			record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
				nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
			record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
			local data, err, _, corrections, from = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
			Nil(err)
			assert(data, "profil attendu")
			Equal(from, 12)
			Equal(data.v1, 0)
			Nil(corrected(corrections, "v1"), "champ ajouté : pas une correction")
			Equal(data.away.departedAt, 0, "away jamais écrit avant le lot V1-1")
			Equal(OfflineRules.Settle(data.away, NOW, BASE_MAX).cents, 0, "aucun gain au premier chargement")
			-- Un v13 réétiqueté v12 (champ v1 présent) : refusé, rien n'est écrit.
			local relabeled = PlayerData.DeepCopy(record)
			relabeled.v1 = V1Save.WithPlate(0, "School1")
			local none, refused = PlayerData.Migrate(relabeled, NOW)
			Nil(none)
			Equal(refused, "MigrationFailed")
			-- Aller-retour v13 : v1 et référence hors ligne identiques.
			local original = PlayerData.Default(NOW - 100)
			original.v1 = V1Save.WithPlate(V1Save.WithPlate(0, "School1"), "School2") + 2 ^ 14
			original.away = { departedAt = NOW - 50, refCents = 232_300, roles = 2, wasOpen = true, teleport = false }
			local back, backErr, _, backFixes =
				PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(original)), NOW)
			Nil(backErr)
			assert(back, "profil attendu")
			Equal(back.v1, original.v1)
			Equal(back.away.refCents, 232_300)
			Equal(back.away.departedAt, NOW - 50)
			Nil(corrected(backFixes, "v1"))
			Nil(corrected(backFixes, "away"))
			-- Valeur forgée sur disque : 0 et correction.
			local forged = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
			forged.v1 = "9999"
			local fixed, _, _, fixes = PlayerData.Migrate(forged, NOW)
			assert(fixed, "profil attendu")
			Equal(fixed.v1, 0)
			True(corrected(fixes, "v1") ~= nil, "correction v1")
		end
	)

	-- ===== DEC-107 J : de 2 h à 8 h (COFFRES_V7 §19, §13 ; economy_robux_shop_sim.py H1 à H5) =====

	test("DEC-107 J : Config (2 h plein, ÷ 5 ensuite, Veilleur 5 h, 8 h au plus, plafonds du §13)", function()
		local o = EconomyAlpha.Offline
		Equal(o.FullRateSeconds, 2 * HOUR)
		Equal(o.NightRateDivisor, 5)
		Equal(o.FromTier, 1, "rien avant le carnet")
		Equal(o.AbsoluteMaxSeconds, 8 * HOUR)
		Equal(#o.CreditCapCentsByTier, 11, "paliers 0 à 10")
		Equal(o.CreditCapCentsByTier[1], 0, "palier 0 : aucun crédit")
		Equal(o.CreditCapCentsByTier[2], 448_000, "palier 1 : 4 480 €")
		Equal(o.CreditCapCentsByTier[11], 312_000_000_000_000, "palier 10 : 3,12 Bn€")
		-- H4 : plus gros crédit (palier 10, facteur 2,2) sous MaxCents de la courbe B (9e15), seule courbe où il s'applique.
		True(o.CreditCapCentsByTier[11] * o.CreditCapFactorMax < 9e15, "sous MaxCents de la courbe B")
		Equal(o.CreditCapFactorMax, 2.2, "budget des multiplicateurs permanents (§18)")
		True(table.isfrozen(o.NightWatch), "Config gelée")
	end)

	test("DEC-107 J : Veilleur de nuit par palier, chemin 2 h -> 8 h (§19.2)", function()
		local expected = { 0, 0, 30, 60, 120, 180, 240, 300, 300, 300, 300 }
		for tier = 0, 10 do
			Equal(OfflineRules.NightWatchSeconds(tier), expected[tier + 1] * 60, `palier {tier}`)
		end
		Equal(OfflineRules.NightWatchSeconds(0 / 0), 0, "NaN : rien")
		-- Palier 9 : 2 h + 5 h (Veilleur) + 30 min (grand chalet) + 2 × 15 min (chalets 2 et 3) = 8 h pile.
		local total = EconomyAlpha.Offline.MaxSeconds
			+ OfflineRules.NightWatchSeconds(9)
			+ EconomySummit.OfflineExtraSeconds
			+ 2 * 15 * 60
		Equal(total, 8 * HOUR)
	end)

	test("DEC-107 J : heures de nuit (taux / 5 au-delà de 2 h), égal à l'ancien calcul jusqu'à 2 h", function()
		Equal(OfflineRules.NightPayout(10_000, 20, HOUR), 120_000, "1 h : inchangé")
		Equal(OfflineRules.NightPayout(10_000, 20, 2 * HOUR), OfflineRules.Payout(10_000, 20, 2 * HOUR))
		-- §19.5 : 8 h à 25 % (3 postes) = 0,25 × 120 + 0,05 × 360 = 48 min de recette de base.
		Equal(OfflineRules.NightPayout(10_000, 25, 8 * HOUR), 48 * 10_000, "8 h : 48 min de recette")
		Equal(OfflineRules.NightPayout(10_000, 25, 3 * HOUR), 30 * 10_000 + 3 * 10_000, "3 h : 30 + 3 min")
		Equal(OfflineRules.NightPayout(0 / 0, 25, HOUR), 0, "NaN : 0")
		Equal(OfflineRules.NightPayout(10_000, 25, -5), 0, "négatif : 0")
		local result = OfflineRules.Settle(away(8 * HOUR, { roles = 3 }), NOW, 8 * HOUR)
		Equal(result.outcome, "Paid")
		Equal(result.seconds, 8 * HOUR)
		Equal(result.cents, 480_000, "8 h, 100 €/min, 25 % : 4 800,00 €")
		Equal(result.capped, false)
	end)

	test("DEC-107 J : absence bornée à 8 h même si l'appelant donne plus (30 jours)", function()
		local result = OfflineRules.Settle(away(30 * 24 * HOUR, { roles = 3 }), NOW, 30 * 24 * HOUR)
		Equal(result.seconds, 8 * HOUR)
		Equal(result.cents, 480_000)
	end)

	test("DEC-107 J : plafond d'un crédit (palier × facteur permanent borné), « coffre plein »", function()
		Equal(OfflineRules.CreditCap(1), 448_000)
		Equal(OfflineRules.CreditCap(1, 1.1), 492_800, "radio +10 %")
		Equal(OfflineRules.CreditCap(1, 2.2), 985_600, "pass ×2 + radio")
		Equal(OfflineRules.CreditCap(1, 50), 985_600, "facteur borné à 2,2")
		Equal(OfflineRules.CreditCap(1, 0.5), 448_000, "facteur < 1 : 1")
		Equal(OfflineRules.CreditCap(1, 0 / 0), 448_000, "facteur NaN : 1")
		Equal(OfflineRules.CreditCap(-3), 0, "palier négatif : palier 0")
		Equal(OfflineRules.CreditCap(99), 312_000_000_000_000, "au-delà : dernier palier")
		local capped = OfflineRules.Settle(away(8 * HOUR, { roles = 3 }), NOW, 8 * HOUR, nil, nil, 300_000)
		Equal(capped.cents, 300_000, "réduit au plafond")
		Equal(capped.capped, true)
		Equal(capped.outcome, "Paid")
		local under = OfflineRules.Settle(away(HOUR), NOW, 8 * HOUR, nil, nil, 300_000)
		Equal(under.cents, 120_000, "sous le plafond : inchangé")
		Equal(under.capped, false)
		local zero = OfflineRules.Settle(away(HOUR), NOW, 8 * HOUR, nil, nil, 0)
		Equal(zero.cents, 0)
		Equal(zero.outcome, "NoReference", "plafond 0 : rien versé")
	end)

	test("DEC-107 J : rien avant le carnet (Réveil), horodatage consommé quand même", function()
		local result, consumed = OfflineRules.Settle(away(3 * HOUR), NOW, 8 * HOUR, nil, nil, nil, false)
		Equal(result.outcome, "Awakening")
		Equal(result.cents, 0)
		Equal(consumed.departedAt, 0, "un second règlement ne verse rien")
		Equal(OfflineRules.Settle(away(3 * HOUR), NOW, 8 * HOUR, nil, nil, nil, true).outcome, "Paid")
		Equal(OfflineRules.Settle(away(3 * HOUR), NOW, 8 * HOUR).outcome, "Paid", "eligible absent : comme avant")
	end)

	test("DEC-107 J : règles lues sur un profil (palier, chalet, courbe B seulement pour le plafond)", function()
		local data = PlayerData.Default(NOW) :: any
		data.onboarding.phase = "Awakening"
		Equal(OfflineRules.EligibleFor(data), false, "Réveil : rien")
		Equal(OfflineRules.MaxSecondsFor(data), 2 * HOUR)
		data.onboarding.phase = "FreeBuild"
		Equal(OfflineRules.EligibleFor(data), true, "carnet : palier 1")
		Equal(OfflineRules.MaxSecondsFor(data), 2 * HOUR, "palier 1 : 2 h")
		Nil(OfflineRules.CreditCapFor(data, 1), "courbe actuelle (`rn` absent) : aucun plafond de palier")
		data.gc = completeChalet()
		Equal(OfflineRules.MaxSecondsFor(data), 2 * HOUR + 30 * 60, "grand chalet achevé : + 30 min")
		data.rn = { endless = {} }
		Equal(OfflineRules.CreditCapFor(data, 1.1), 492_800, "courbe B, palier 1, radio")
	end)
end
