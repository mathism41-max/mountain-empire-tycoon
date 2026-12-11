--!strict
-- DailyParty.spec : cadeau du jour 1 = Fête ×2 de 300 s EXACTES lancée à l'ouverture (CALENDRIER_CADEAUX §11, option A ; Config/EconomyProgression.Daily.Days[1].partyAtOpen), coffre de glace Épique+ au 2e cadeau et clé au 3e (EconomyShop.FirstGiftIce à trous), BoostRules.StartTimed (hors réserve, sans arbre, reste max 540 s, plafond du jour). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local DailyOpenRules = require(Shared.Utilities.DailyOpenRules)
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
			local day1 = EconomyProgression.Daily.FirstWeek[1] -- DEC-146 : 1er cadeau = jour 1 de la 1re semaine
			Equal(day1.partySeconds, 300, "Fête du jour 1 : 5 min")
			Equal(day1.partyAtOpen, true, "option A (CALENDRIER_CADEAUX §11.2) : lancée à l'ouverture")
			Nil(day1.moneyMinutes, "3 min de recette du jour 1 retirées")
			Nil(day1.moneyMinCents)
			local day2 = EconomyProgression.Daily.FirstWeek[2]
			Equal(day2.partySeconds, 180)
			True(day2.partyAtOpen ~= true, "jour 2 : Fête dans la réserve")
			Equal(EconomyProgression.Daily.FirstEverDay1Cents, 0, "DEC-156 : cagnotte de Steve retirée")
			True(
				300 <= PARTY.MaxRemainingSeconds and 300 <= (PARTY.DailyCapSeconds or 0),
				"300 s tiennent dans les limites"
			)
		end
	)

	test("1er cadeau ouvert (DEC-156) : Fête de 300 s exactes + lagopède, ni argent ni coffre", function()
		local ok, _, out, gift = DailyRules.Open(daily(1, 0, 0), NOW)
		True(ok and out ~= nil and gift ~= nil, "ouvert")
		local g = gift :: Refonte.DailyGiftResult
		Equal(g.day, 1)
		Equal(g.cents, 0, "cagnotte de Steve retirée")
		Equal(#(g.items or {}), 1, "un objet offert")
		Equal((g.items or {})[1], "PalPtarmigan", "le lagopède")
		Nil(g.chests, "plus de coffre en pin")
		Equal(g.party, 1)
		Equal(g.partyNow, 300, "Fête lancée à l'ouverture, 300 s (pas 180 s + arbre)")
		Equal(g.speed, 0)
		Nil(g.ice)
		Nil((DailyRules.IceGift(0)), "1er cadeau : plus de coffre de glace (celui de Marcel en tient lieu)")
	end)

	-- Créateur, 2026-12-11 (CARTE_6_HEURES §5.B, CALENDRIER_CADEAUX §11.2 option C) : Fête du 1er cadeau au carnet.
	-- DEC-156 point 3 : interrupteur ÉTEINT dans la Config (le 1er cadeau arrive après le carnet, au moment du besoin) ;
	-- le mécanisme reste testé avec une Config allumée.
	test(
		"option C (Config de test allumée) : 1er cadeau ouvert AVANT le carnet -> Fête lancée à l'achat du carnet",
		function()
			Equal(EconomyProgression.Daily.FirstPartyAtNotebook, false, "DEC-156 : interrupteur éteint")
			local on = table.clone(EconomyProgression) :: any
			on.Daily = table.clone(EconomyProgression.Daily)
			on.Daily.FirstPartyAtNotebook = true
			local _, _, _, gift = DailyRules.Open(daily(1, 0, 0), NOW)
			local g = gift :: Refonte.DailyGiftResult
			Equal(DailyRules.PartyWaitsForNotebook(g, 0, false), false, "Config du jeu : Fête à l'ouverture")
			True(DailyRules.PartyWaitsForNotebook(g, 0, false, on), "1er cadeau, carnet pas acheté : attend")
			local deferred = DailyRules.DeferPartyToNotebook(g)
			Equal(deferred.party, 0, "rien lancé ni rangé maintenant")
			Nil(deferred.partyNow)
			Equal(deferred.partyAtNotebook, 300, "300 s promises au carnet")
			Equal(deferred.cents, 0, "aucune cagnotte")
			Equal(g.party, 1, "copie : contenu d'origine intact")
			-- Réponse au client : ni « Fête ! » ni réserve (partyStarted absent, party 0).
			local replyGift = DailyRules.BoostReply(deferred, 0, 0, 0, 0, 0)
			Nil(replyGift.partyStarted)
			Equal(replyGift.party, 0)
			Equal(replyGift.partyAtNotebook, 300)
			-- À l'achat du carnet : au moins 1 cadeau ouvert -> 300 s exactes ; aucun cadeau ouvert -> rien.
			Nil(DailyRules.NotebookParty(1), "Config du jeu (DEC-156) : rien au carnet")
			Equal(DailyRules.NotebookParty(1, on), 300)
			Equal(
				DailyRules.NotebookParty(2, on),
				300,
				"2 cadeaux ouverts avant le carnet : la Fête du 1er est toujours due"
			)
			Nil(DailyRules.NotebookParty(0, on), "aucun cadeau ouvert : la Fête viendra à l'ouverture")
			Nil(DailyRules.NotebookParty(0 / 0, on))
			Nil(DailyRules.NotebookParty(-1, on))
		end
	)

	test("option C : carnet déjà acheté, 2e cadeau ou interrupteur éteint -> comme avant", function()
		local _, _, _, gift = DailyRules.Open(daily(1, 0, 0), NOW)
		local g = gift :: Refonte.DailyGiftResult
		Equal(DailyRules.PartyWaitsForNotebook(g, 0, true), false, "carnet acheté : Fête à l'ouverture")
		Equal(
			DailyRules.PartyWaitsForNotebook(g, 7, false),
			false,
			"8e cadeau (jour 1 du cycle suivant) : à l'ouverture"
		)
		local _, _, _, second = DailyRules.Open(daily(2, 1, NOW - 86_400), NOW)
		Equal(DailyRules.PartyWaitsForNotebook(second :: Refonte.DailyGiftResult, 1, false), false, "2e cadeau")
		local off = table.clone(EconomyProgression) :: any
		off.Daily = table.clone(EconomyProgression.Daily)
		off.Daily.FirstPartyAtNotebook = false
		Equal(DailyRules.PartyWaitsForNotebook(g, 0, false, off), false, "interrupteur éteint : option A")
		Nil(DailyRules.NotebookParty(1, off), "interrupteur éteint : rien au carnet")
		local noOpen = table.clone(EconomyProgression) :: any
		noOpen.Daily = table.clone(EconomyProgression.Daily)
		local days = table.clone(EconomyProgression.Daily.FirstWeek) :: any
		days[1] = { day = 1, partySeconds = 300 }
		noOpen.Daily.FirstWeek = days
		Nil(DailyRules.NotebookParty(1, noOpen), "jour 1 sans Fête lancée à l'ouverture : rien au carnet")
	end)

	test(
		"2e cadeau : coffre Épique+ SEUL ; 3e : clé SEULE ; 4e : cycle ; 8e et 9e : Fête de 5 min ; 11e : Fête en réserve",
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
			-- DEC-147 (CALENDRIER_SEMAINES v3 §1) : 9e cadeau = Fête 5 min, lancée à l'ouverture comme au 8e (une Fête de
			-- la réserve ne dure que Boosts.Party.DurationSeconds, 3 min).
			local _, _, _, day9 = DailyRules.Open(daily(2, 8, NOW - 21 * 3600), NOW)
			local g9 = day9 :: Refonte.DailyGiftResult
			Equal(g9.party, 1)
			Equal(g9.partyNow, 300, "9e : Fête de 5 min à l'ouverture")
			-- 11e cadeau (2e semaine, jour 4) : 5 min + Fête 3 min, ajoutée à la réserve.
			local _, _, _, day11 = DailyRules.Open(daily(4, 10, NOW - 21 * 3600), NOW)
			local g11 = day11 :: Refonte.DailyGiftResult
			Equal(g11.party, 1)
			Nil(g11.partyNow, "11e : Fête de 3 min ajoutée à la réserve")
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

	-- ===== Relecture QA du 2026-12-11 : enchaînement serveur de l'ouverture (S3-21, S3-22, S3-24, S3-29) =====

	-- Banc : effets simulés de DailyGiftService (état, coffre de glace, payeur) ; les fonctions ice et pay décident.
	type OpenBench = { daily: Refonte.DailyData, iceCalls: number, pays: number, logs: { string } }
	local COOLDOWN = EconomyProgression.Daily.CooldownSeconds

	local function openWith(
		before: Refonte.DailyData,
		ice: (string) -> (boolean, string?),
		pay: (number) -> boolean,
		chestsOn: boolean?
	): (DailyOpenRules.OpenOutcome, OpenBench)
		local b: OpenBench = { daily = before, iceCalls = 0, pays = 0, logs = {} }
		local outcome = DailyOpenRules.Open({
			before = before,
			now = NOW,
			chestsOn = chestsOn ~= false,
			store = function(d: Refonte.DailyData)
				b.daily = d
			end,
			current = function(): Refonte.DailyData
				return b.daily
			end,
			openIce = function(floor: string): (boolean, string?)
				b.iceCalls += 1
				return ice(floor)
			end,
			pay = function(cents: number): boolean
				b.pays += 1
				return pay(cents)
			end,
			log = function(message: string)
				table.insert(b.logs, message)
			end,
		})
		return outcome, b
	end

	local function iceOk(): (boolean, string?)
		return true, nil
	end
	local function payOk(): boolean
		return true
	end

	test("S3-29 : chemin normal : 2e cadeau = coffre de glace Épique SEUL, état écrit, aucun argent", function()
		local out, b = openWith(daily(2, 1, NOW - COOLDOWN), iceOk, payOk)
		True(out.ok)
		local gift = out.gift :: Refonte.DailyGiftResult
		Equal(gift.ice, "Epic")
		Equal(gift.cents, 0)
		Equal(b.iceCalls, 1)
		Equal(b.pays, 0)
		Equal(b.daily.streak, 2, "cadeau consommé")
		Equal(#out.notes, 0)
	end)

	test("S3-21 : coffre de glace en ERREUR -> réponse quand même, cadeau consommé, jamais un 2e coffre", function()
		local before = daily(2, 1, NOW - COOLDOWN)
		local out, b = openWith(before, function(): (boolean, string?)
			error("BagService en panne")
		end, payOk)
		True(out.ok, "le client reçoit une réponse")
		Nil((out.gift :: Refonte.DailyGiftResult).ice, "coffre non annoncé")
		Equal(out.notes[1], "IceError")
		Equal(b.daily.streak, 2, "consommé : jamais un 2e coffre")
		Equal(#b.logs, 1, "journalisé")
		-- Nouvelle demande aussitôt : pas prêt (20 h).
		local again = openWith(b.daily, iceOk, payOk)
		Equal(again.error, "NotReady")
	end)

	test(
		"S3-22 : refus Cap au 2e cadeau -> contenu RÉDUIT de §11 (ni argent ni Fête), jamais le cycle entier",
		function()
			local out, b = openWith(daily(2, 1, NOW - COOLDOWN), function(): (boolean, string?)
				return false, "Cap"
			end, payOk)
			True(out.ok)
			local gift = out.gift :: Refonte.DailyGiftResult
			Nil(gift.ice)
			Equal(gift.cents, 0)
			Equal(gift.party, 0)
			Nil(gift.partyNow)
			Equal(gift.speed, 0)
			Nil(gift.decor)
			Equal(b.pays, 0)
			Equal(out.notes[1], "IceRefused:Cap")
		end
	)

	test("S3-24 : refus durable Invalid au 3e cadeau -> consommé, le calendrier continue", function()
		local refuse = function(): (boolean, string?)
			return false, "Invalid"
		end
		local out, b = openWith(daily(3, 2, NOW - COOLDOWN), refuse, payOk)
		True(out.ok)
		Equal(b.daily.streak, 3, "plus jamais bloqué sur ce cadeau")
		Equal(out.notes[1], "IceRefused:Invalid")
		-- Le cadeau suivant (4e, sans coffre de glace) s'ouvre normalement 20 h plus tard.
		local nextDaily = table.clone(b.daily)
		nextDaily.lastAt = NOW - COOLDOWN
		local after, b2 = openWith(nextDaily, refuse, payOk)
		True(after.ok)
		Equal(b2.iceCalls, 0)
		Equal(b2.daily.streak, 4)
	end)

	test("Refus PASSAGER du coffre (NotLoaded, Unavailable) -> état rétabli, cadeau toujours prêt", function()
		local before = daily(2, 1, NOW - COOLDOWN)
		local out, b = openWith(before, function(): (boolean, string?)
			return false, "NotLoaded"
		end, payOk)
		Equal(out.ok, false)
		Equal(out.error, "NotLoaded")
		True(rawequal(b.daily, before), "état d'avant rétabli")
	end)

	test("14e cadeau : clé de glace + argent refusé (plafond) -> consommé, argent 0, jamais une 2e clé", function()
		local out, b = openWith(daily(7, 13, NOW - COOLDOWN), iceOk, function(): boolean
			return false
		end)
		True(out.ok)
		local gift = out.gift :: Refonte.DailyGiftResult
		Equal(gift.ice, "Legendary")
		Equal(gift.cents, 0)
		Equal(b.pays, 1)
		Equal(b.daily.streak, 14)
		Equal(out.notes[1], "PayRefusedAfterIce")
	end)

	test(
		"Sans coffre de glace : argent refusé -> Cap, état rétabli ; payeur en erreur -> consommé, argent 0",
		function()
			local before = daily(7, 5, NOW - COOLDOWN)
			local refused, b = openWith(before, iceOk, function(): boolean
				return false
			end)
			Equal(refused.ok, false)
			Equal(refused.error, "Cap")
			True(rawequal(b.daily, before))
			Equal(b.iceCalls, 0)
			local thrown, b2 = openWith(before, iceOk, function(): boolean
				error("panne du payeur")
			end)
			True(thrown.ok, "réponse quand même")
			Equal((thrown.gift :: Refonte.DailyGiftResult).cents, 0)
			Equal(thrown.notes[1], "PayError")
			Equal(b2.daily.streak, 6, "jamais un 2e versement")
		end
	)

	test("Coffres éteints pour le joueur : aucun coffre de glace demandé, cadeau du cycle", function()
		local out, b = openWith(daily(2, 1, NOW - COOLDOWN), iceOk, payOk, false)
		True(out.ok)
		Equal(b.iceCalls, 0)
		Nil((out.gift :: Refonte.DailyGiftResult).ice)
	end)

	test("S3-29 : MET_Debug DailySet : série, jour et heure du cadeau ; arguments invalides refusés", function()
		local base = daily(1, 0, 0)
		local set = DailyOpenRules.DebugState(base, 13, 7, 0, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal(set.streak, 13)
		Equal(set.nextDay, 7)
		True(DailyRules.IsReady(set, NOW), "prêt maintenant")
		Equal(DailyRules.ReadyAt(set), NOW)
		local later = DailyOpenRules.DebugState(base, nil, nil, 60, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal(DailyRules.ReadyAt(later), NOW + 60)
		Equal(later.streak, 0, "nil = inchangé")
		local never = DailyOpenRules.DebugState(set, nil, nil, -1, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal(never.lastAt, 0)
		-- Relecture QA du 2026-12-11 : la 1re moitié de l'ancienne assertion (base comparé à lui-même) était toujours vraie.
		True(not rawequal(set, base), "copie de l'état")
		True(not rawequal(set.decorsOwed, base.decorsOwed), "copie des décors dus")
		Nil(DailyOpenRules.DebugState(base, -1, nil, nil, NOW, COOLDOWN, 7))
		Nil(DailyOpenRules.DebugState(base, nil, 8, nil, NOW, COOLDOWN, 7))
		Nil(DailyOpenRules.DebugState(base, nil, nil, COOLDOWN + 1, NOW, COOLDOWN, 7))
		Nil(DailyOpenRules.DebugState(base, 0 / 0, nil, nil, NOW, COOLDOWN, 7))
		-- Le 14e cadeau réglé par DailySet donne bien la clé de glace en plus du cycle.
		local floor, alone = DailyRules.IceGift(set.streak)
		Equal(floor, "Legendary")
		Equal(alone, false)
	end)
end
