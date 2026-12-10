--!strict
-- DailyParty.spec : cadeau du jour 1 = Fête ×2 de 300 s EXACTES lancée à l'ouverture (CALENDRIER_CADEAUX §11, option A ; Config/EconomyProgression.Daily.Days[1].partyAtOpen), coffre de glace Épique+ au 2e cadeau et clé au 3e (EconomyShop.FirstGiftIce à trous), BoostRules.StartTimed (hors réserve, sans arbre, reste max 540 s, plafond du jour). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyShop = require(Shared.Config.EconomyShop)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local Refonte = require(Shared.Types.Refonte)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000 -- milieu d'un jour UTC (BoostRules.Day)
local PARTY = EconomyProgression.Boosts.Party

local function boosts(): Refonte.BoostData
	return {
		stock = { Party = 2, Speed = 0 },
		partyEndsAt = 0,
		speedEndsAt = 0,
		partyDay = 0,
		partyUsedToday = 0,
		freePartyDay = 0,
	}
end

local function daily(nextDay: number, streak: number, lastAt: number): Refonte.DailyData
	return { nextDay = nextDay, cycle = 0, streak = streak, lastAt = lastAt, refCentsPerMin = 500, decorsOwed = {} }
end

return function(test: TestKit.TestFn)
	test(
		"Config : jour 1 = Fête de 300 s lancée à l'ouverture, sans argent ; jour 2 inchangé (réserve)",
		function()
			local day1 = EconomyProgression.Daily.Days[1]
			Equal(day1.partySeconds, 300, "Fête du jour 1 : 5 min")
			Equal(day1.partyAtOpen, true, "option A (CALENDRIER_CADEAUX §11.2) : lancée à l'ouverture")
			Nil(day1.moneyMinutes, "3 min de recette du jour 1 retirées")
			Nil(day1.moneyMinCents)
			local day2 = EconomyProgression.Daily.Days[2]
			Equal(day2.partySeconds, 180)
			True(day2.partyAtOpen ~= true, "jour 2 : Fête dans la réserve")
			Equal(EconomyProgression.Daily.FirstEverDay1Cents, 2000, "20 € de Steve gardés")
			True(
				300 <= PARTY.MaxRemainingSeconds and 300 <= (PARTY.DailyCapSeconds or 0),
				"300 s tiennent dans les limites"
			)
		end
	)

	test("1er cadeau ouvert : 20 € + Fête de 300 s exactes, aucun coffre de glace", function()
		local ok, _, out, gift = DailyRules.Open(daily(1, 0, 0), NOW)
		True(ok and out ~= nil and gift ~= nil, "ouvert")
		local g = gift :: Refonte.DailyGiftResult
		Equal(g.day, 1)
		Equal(g.cents, 2000, "20 € de Steve (± 0)")
		Equal(g.party, 1)
		Equal(g.partyNow, 300, "Fête lancée à l'ouverture, 300 s (pas 180 s + arbre)")
		Equal(g.speed, 0)
		Nil(g.ice)
		Nil((DailyRules.IceGift(0)), "1er cadeau : plus de coffre de glace (celui de Marcel en tient lieu)")
	end)

	test(
		"2e cadeau : coffre Épique+ SEUL ; 3e : clé SEULE ; 4e : cycle ; 8e : Fête de 5 min ; 9e : Fête en réserve",
		function()
			local floor, alone = DailyRules.IceGift(1)
			Equal(floor, "Epic", "2e cadeau : coffre de glace Épique ou mieux")
			Equal(alone, true, "seul : ni argent ni Fête")
			local _, _, _, day2 = DailyRules.Open(daily(2, 1, NOW - 21 * 3600), NOW)
			local only = DailyRules.WithIce(day2 :: Refonte.DailyGiftResult, floor :: string, alone)
			Equal(only.ice, "Epic")
			Equal(only.party, 0, "Fête du jour 2 non donnée au 2e cadeau")
			Nil(only.partyNow)
			Equal(only.cents, 0)
			floor, alone = DailyRules.IceGift(2)
			Equal(floor, "Legendary", "3e cadeau : clé de glace")
			Equal(alone, true)
			Nil((DailyRules.IceGift(3)), "4e cadeau : le cycle seul")
			floor, alone = DailyRules.IceGift(13)
			Equal(floor, "Legendary", "14e : clé en plus (DEC-120)")
			Equal(alone, false)
			-- 8e cadeau (cycle 2, jour 1) : la Fête de 5 min, ni argent ni coffre.
			local _, _, _, day8 = DailyRules.Open(daily(1, 7, NOW - 21 * 3600), NOW)
			local g8 = day8 :: Refonte.DailyGiftResult
			Equal(g8.cents, 0, "8e : pas d'argent (les 20 € ne valent qu'au tout 1er cadeau)")
			Equal(g8.partyNow, 300)
			Nil((DailyRules.IceGift(7)))
			-- 9e cadeau (jour 2) : Fête de la réserve.
			local _, _, _, day9 = DailyRules.Open(daily(2, 8, NOW - 21 * 3600), NOW)
			local g9 = day9 :: Refonte.DailyGiftResult
			Equal(g9.party, 1)
			Nil(g9.partyNow, "jour 2 : Fête ajoutée à la réserve")
		end
	)

	test(
		"BoostRules.StartTimed : 300 s exactes, hors réserve, sans arbre ; ×2 puis ×1 à la seconde près",
		function()
			local before = boosts()
			local out, endsAt, given = BoostRules.StartTimed(before, "Party", 300, NOW, { PartyDuration = 120 })
			Equal(given, 300, "durée exacte, le bonus de l'arbre ne s'ajoute pas")
			Equal(endsAt, NOW + 300)
			Equal(out.partyEndsAt, NOW + 300)
			Equal(out.stock.Party, 2, "la réserve n'est pas touchée")
			Equal(out.partyUsedToday, 300, "compté dans le plafond du jour")
			Equal(out.partyDay, BoostRules.Day(NOW))
			Equal(before.partyEndsAt, 0, "copie : l'entrée n'est pas modifiée")
			Equal(BoostRules.SpendMultiplier(out, NOW + 299), 2, "×2 pendant la Fête")
			Equal(BoostRules.SpendMultiplier(out, NOW + 300), 1, "fin à 300 s")
			True(BoostRules.SpendMultiplier(out, NOW) <= 2, "jamais ×3")
		end
	)

	test("BoostRules.StartTimed : Fête en cours prolongée au plus 540 s ; plafond du jour ; rien si plein", function()
		local running = boosts()
		running.partyEndsAt = NOW + 400
		running.partyDay = BoostRules.Day(NOW)
		running.partyUsedToday = 400
		local out, endsAt, given = BoostRules.StartTimed(running, "Party", 300, NOW, {})
		Equal(given, PARTY.MaxRemainingSeconds - 400, "prolongée jusqu'au reste max")
		Equal(endsAt, NOW + PARTY.MaxRemainingSeconds)
		Equal(out.partyUsedToday, 400 + given)
		local capped = boosts()
		capped.partyDay = BoostRules.Day(NOW)
		capped.partyUsedToday = (PARTY.DailyCapSeconds or 0) - 100
		local _, _, cappedGiven = BoostRules.StartTimed(capped, "Party", 300, NOW, {})
		Equal(cappedGiven, 100, "bornée au reste du plafond du jour")
		local full = boosts()
		full.partyDay = BoostRules.Day(NOW)
		full.partyUsedToday = PARTY.DailyCapSeconds or 0
		local same, _, none = BoostRules.StartTimed(full, "Party", 300, NOW, {})
		Equal(none, 0, "plafond atteint : rien ne démarre (DailyGiftService met alors la Fête en réserve)")
		True(same == full, "état rendu tel quel")
		local yesterday = boosts()
		yesterday.partyDay = BoostRules.Day(NOW) - 1
		yesterday.partyUsedToday = PARTY.DailyCapSeconds or 0
		Equal(select(3, BoostRules.StartTimed(yesterday, "Party", 300, NOW, {})), 300, "compteur d'hier ignoré")
		Equal(select(3, BoostRules.StartTimed(boosts(), "Party", 0 / 0, NOW, {})), 0, "NaN refusé")
		Equal(select(3, BoostRules.StartTimed(boosts(), "Party", 0, NOW, {})), 0, "0 refusé")
		Equal(select(3, BoostRules.StartTimed(boosts(), "Glow", 300, NOW, {})), 0, "genre inconnu refusé")
	end)

	test(
		"BoostReply (QA S3-1, S3-2) : la réponse annonce la vraie durée de la Fête, la réserve ou la perte",
		function()
			local day1: Refonte.DailyGiftResult = { day = 1, cents = 2000, party = 1, partyNow = 300, speed = 0 }
			local full = DailyRules.BoostReply(day1, 300, 0, 0)
			Equal(full.partyNow, 300, "Fête entière")
			Equal(full.partyStarted, 300)
			Equal(full.party, 1)
			local bounded = DailyRules.BoostReply(day1, 140, 0, 0)
			Equal(bounded.partyNow, 140, "Fête bornée : durée réelle")
			Equal(bounded.partyStarted, 140)
			local stored = DailyRules.BoostReply(day1, 0, 1, 0)
			Nil(stored.partyNow, "rien lancé : réserve")
			Equal(stored.partyStarted, 0)
			Equal(stored.party, 1, "Fête dans la réserve")
			local lost = DailyRules.BoostReply(day1, 0, 0, 0)
			Nil(lost.partyNow)
			Equal(lost.party, 0, "réserve pleine et plafond atteint : rien")
			Equal(day1.partyNow, 300, "le cadeau d'origine n'est pas modifié")
			Equal(DailyRules.BoostReply(day1, 0 / 0, 1, 0).party, 1, "NaN : rien lancé")
			local day2: Refonte.DailyGiftResult = { day = 2, cents = 0, party = 1, speed = 1 }
			local reserve = DailyRules.BoostReply(day2, 0, 1, 0)
			Equal(reserve.party, 1)
			Nil(reserve.partyStarted, "jour sans Fête lancée : champ absent")
			Equal(reserve.speed, 0, "Vitesse : réserve pleine")
			Equal(DailyRules.BoostReply(day2, 0, 5, 3).party, 1, "jamais plus que le cadeau")
		end
	)

	test(
		"BoostReply (QA 2, S3-12) : boost « rangé » et boost « activé » (réserve pleine) distingués",
		function()
			local day2: Refonte.DailyGiftResult = { day = 2, cents = 0, party = 1, speed = 1 }
			local stored = DailyRules.BoostReply(day2, 0, 1, 1, 0, 0)
			Equal(stored.speed, 1)
			Nil(stored.speedActivated, "Vitesse rangée dans la réserve")
			Nil(stored.partyActivated, "Fête rangée dans la réserve")
			local active = DailyRules.BoostReply(day2, 0, 1, 1, 1, 1)
			Equal(active.speed, 1, "Vitesse donnée")
			Equal(active.speedActivated, 1, "réserve pleine : Vitesse activée tout de suite")
			Equal(active.partyActivated, 1, "réserve pleine : Fête activée tout de suite")
			local lost = DailyRules.BoostReply(day2, 0, 0, 0, 0, 0)
			Equal(lost.speed, 0, "réserve pleine et activation refusée : rien")
			Nil(lost.speedActivated)
			Nil(lost.partyActivated)
			Equal(DailyRules.BoostReply(day2, 0, 1, 1, 5, 9).speedActivated, 1, "jamais plus que le donné")
			Nil(DailyRules.BoostReply(day2, 0, 1, 1, 0 / 0, 0 / 0).speedActivated, "NaN : rien d'activé")
			Nil(DailyRules.BoostReply(day2, 0, 1, 1).speedActivated, "ancien appel (sans activés) : absent")
			local day1: Refonte.DailyGiftResult = { day = 1, cents = 2000, party = 1, partyNow = 300, speed = 0 }
			Nil(
				DailyRules.BoostReply(day1, 300, 0, 0, 1, 0).partyActivated,
				"Fête lancée à l'ouverture : champ absent"
			)
			Equal(
				DailyRules.BoostReply(day1, 0, 1, 0, 1, 0).partyActivated,
				1,
				"rien lancé, réserve pleine : activée"
			)
		end
	)

	test("EconomyShop.FirstGiftIce à trous : lu par index, LiveChecks sans problème", function()
		Nil(EconomyShop.FirstGiftIce[1], "index 1 vide")
		Equal(EconomyShop.FirstGiftIce[2], "Epic")
		Equal(EconomyShop.FirstGiftIce[3], "Legendary")
		local problems = LiveChecks.Chests(nil)
		for _, problem in problems do
			True(string.find(problem, "FirstGiftIce", 1, true) == nil, problem)
			True(string.find(problem, "IceKeyMilestones", 1, true) == nil, problem)
		end
	end)
end
