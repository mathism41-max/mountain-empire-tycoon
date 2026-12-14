--!strict
-- V1Guide.spec : tests du lot V1-G (Guide des Neiges, version simple ; DEC-066 point 5, DEC-067 ; CONTENU_V1 v0.2 §3.10) : les 10 critères d'acceptation sur les règles PURES (Utilities/SnowGuideRules, V1Rules pour la plaque de l'hôtel, AlphaSave pour la reconnexion, EconomyRules pour la raison de crédit, catalogue des Remotes). Propriétaire : lead-luau-developer.
-- Le service (Services/GuideService : boucle, lecture des attributs, prime, Notice) et l'inspecteur du client
-- (Controllers/VisitorController) se vérifient en Play (MET_Debug Guide*).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local AlphaSave = require(Shared.Utilities.AlphaSave)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EconomyTypes = require(Shared.Types.Economy)
local MultPrices = require(Shared.Utilities.MultPrices)
local Network = require(Shared.Types.Network)
local SnowGuideRules = require(Shared.Utilities.SnowGuideRules)
local V1 = require(Shared.Types.V1)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local function False(value: unknown, label: string?)
	True(not value, label)
end

local G = EconomyAlpha.Guide

-- Entrée de la note : exemple 1 de la spec (neige 80, 2 pistes, attente 100, location, buvette 70, beauté 50).
local function input(overrides: { [string]: any }?): V1.GuideInput
	local base: { [string]: any } = {
		snowQuality = 80,
		slopes = 2,
		wait = 100,
		welcome = 100,
		food = 70,
		schoolSteps = 0,
		altBarOpen = false,
		beauty = 50,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

local function clock(flakes: number, best: number, nextVisitIn: number, visitLeft: number?): V1.GuideClock
	return { flakes = flakes, best = best, nextVisitIn = nextVisitIn, visitLeft = visitLeft or 0 }
end

-- Tirage fixe : renvoie `pick(min, max)` (par défaut le minimum) et note les bornes demandées.
local function ctx(open: boolean, skiers: number, mission: boolean?, pick: ((number, number) -> number)?): any
	local asked: { { number } } = {}
	return {
		open = open,
		skiersWelcomed = skiers,
		missionOpen = mission == true,
		draw = function(min: number, max: number): number
			table.insert(asked, { min, max })
			return if pick then pick(min, max) else min
		end,
		asked = asked,
	}
end

-- Avance de `seconds` secondes, une à la fois (comme le service) ; renvoie la seconde (1..) de chaque événement.
local function run(c: V1.GuideClock, seconds: number, context: any): { [string]: number }
	local seen: { [string]: number } = {}
	for second = 1, seconds do
		local event = SnowGuideRules.Tick(c, 1, context)
		if event ~= "None" and seen[event] == nil then
			seen[event] = second
		end
	end
	return seen
end

local HOTEL_LOOKS = { Hotel = { sites = 2, previewShare = 0.5 } }

return function(test: TestKit.TestFn)
	-- ===== Critère 1 : même état -> même note =====

	test("1. les 3 exemples de la spec donnent 64, 50 et 98 ; seuils 40 / 60 / 75 / 90", function()
		local a = SnowGuideRules.Score(input())
		Equal(a.slopes, 14, "12 × 0,80 + 4 = 13,6 -> 14")
		Equal(a.lifts, 20)
		Equal(a.welcome, 10)
		Equal(a.food, 10, "14 × 0,70 = 9,8 -> 10")
		Equal(a.beauty, 10)
		Equal(a.score, 64)
		Equal(a.computed, 3)
		local again = SnowGuideRules.Score(input())
		Equal(again.score, a.score, "même état -> même note")
		-- « Jamais damée (neige 0), beauté 30 » : 4 + 20 + 10 + 10 + 6 (beauté 30 -> 6).
		local never = SnowGuideRules.Score(input({ snowQuality = 0, beauty = 30 }))
		Equal(never.slopes, 4)
		Equal(never.beauty, 6)
		Equal(never.score, 50, "exemple 2")
		Equal(never.computed, 2)
		local schooled = SnowGuideRules.Score(input({ snowQuality = 0, beauty = 30, slopes = 3, schoolSteps = 3 }))
		Equal(schooled.score, 64, "la même avec 3 pistes et l'école ouverte")
		Equal(schooled.computed, 3)
		local top = SnowGuideRules.Score(
			input({ snowQuality = 100, slopes = 3, food = 100, schoolSteps = 3, altBarOpen = true, beauty = 90 })
		)
		Equal(top.score, 98, "tout au maximum")
		Equal(top.computed, 5)
		Equal(SnowGuideRules.CriteriaAttribute(top), "20,20,20,20,18")
		for score, flakes in { [39] = 1, [40] = 2, [59] = 2, [60] = 3, [74] = 3, [75] = 4, [89] = 4, [90] = 5 } do
			Equal(SnowGuideRules.FlakesFor(score), flakes, `{score} -> {flakes}`)
		end
		Equal(SnowGuideRules.FlakesFor(0), 1)
		Equal(SnowGuideRules.FlakesFor(100), 5)
	end)

	test("1 bis. entrées défensives : NaN, négatif, > 100, pistes au-delà de 3, école 1/2/3", function()
		local weird = SnowGuideRules.Score(input({
			snowQuality = 0 / 0,
			wait = -50,
			welcome = 500,
			food = math.huge,
			beauty = 0 / 0,
			slopes = 9,
		}))
		Equal(weird.slopes, 8, "neige NaN = 0 ; au plus +8 de pistes")
		Equal(weird.lifts, 0)
		Equal(weird.welcome, 10)
		Equal(weird.food, 0, "infini = 0")
		Equal(weird.beauty, 0)
		Equal(weird.lowest, "Lifts", "critère le plus bas (1er à égalité dans l'ordre)")
		for steps, bonus in { [1] = 3, [2] = 7, [3] = 10 } do
			Equal(SnowGuideRules.Score(input({ welcome = 0, schoolSteps = steps })).welcome, bonus, `école {steps}`)
		end
		Equal(SnowGuideRules.Score(input({ slopes = 0, snowQuality = 100 })).slopes, 12, "aucune piste : pas de bonus")
		Equal(SnowGuideRules.Score(input({ snowQuality = 0, slopes = 2, beauty = 30 })).lowest, "Slopes")
		-- Sans école ni bar, le plafond est 84 (4 flocons).
		local noV1 = SnowGuideRules.Score(input({ snowQuality = 100, slopes = 3, food = 100, beauty = 100 }))
		Equal(noV1.score, 84)
		Equal(noV1.computed, 4)
	end)

	test("1 ter. ServiceDetail lu sur l'attribut « attente,accueil,restauration,entretien »", function()
		local wait, welcome, food = SnowGuideRules.ParseServiceDetail("90,100,70,0")
		Equal(wait, 90)
		Equal(welcome, 100)
		Equal(food, 70)
		local w2, a2, f2 = SnowGuideRules.ParseServiceDetail(nil)
		Equal(w2 + a2 + f2, 0, "absent : 0")
		local w3, a3, f3 = SnowGuideRules.ParseServiceDetail("x,250,-4")
		Equal(w3, 0)
		Equal(a3, 100)
		Equal(f3, 0)
	end)

	-- ===== Critère 2 : 1re visite =====

	test(
		"2. 1re visite après 1 080 s ouvertes suivant le 100e client ; elle vaut 1 flocon quel que soit le score",
		function()
			local c = clock(0, 0, 0)
			local before = run(c, 600, ctx(true, 99))
			Nil(before.Scheduled, "avant le 100e client : rien")
			Equal(c.nextVisitIn, 0)
			Equal(SnowGuideRules.Tick(c, 1, ctx(true, 100)), "Scheduled")
			Equal(c.nextVisitIn, 1_080)
			local seen = run(c, 1_080, ctx(true, 100))
			Equal(seen.VisitStarted, 1_080, "commence après 1 080 s ouvertes")
			Equal(c.visitLeft, 180, "visite de 3 min")
			Equal(c.nextVisitIn, 1, "pendant la visite : 1 dans le profil (recommence à la reconnexion)")
			local done = run(c, 180, ctx(true, 100))
			Equal(done.VisitDone, 180, "la note tombe à la fin (180 s)")
			local outcome = SnowGuideRules.Conclude(c, 5, function(min: number, _max: number): number
				return min
			end)
			Equal(outcome.previous, 0)
			Equal(outcome.flakes, 1, "1re visite : 1 flocon même avec un score de 5")
			Equal(outcome.best, 1)
			True(outcome.bestRaised)
			Equal(outcome.rewardCents, 0, "1 flocon : aucune prime")
			Equal(c.visitLeft, 0)
			Equal(SnowGuideRules.NextFlakes(0, 1), 1)
		end
	)

	test("2 bis. visite suivante : 25 min ± 5 après la fin (tirage borné)", function()
		local asked: { number } = {}
		Equal(
			SnowGuideRules.NextVisitDelay(function(min: number, max: number): number
				table.insert(asked, min)
				table.insert(asked, max)
				return 99_999
			end),
			1_800,
			"tirage hors bornes : ramené"
		)
		Equal(asked[1], 1_200)
		Equal(asked[2], 1_800)
		local c = clock(2, 2, 1, 0)
		local outcome = SnowGuideRules.Conclude(c, 2, function(min: number, _max: number): number
			return min + 300
		end)
		Equal(outcome.nextVisitIn, 1_500)
		Equal(c.nextVisitIn, 1_500)
	end)

	-- ===== Critère 3 : au plus 1 flocon par visite =====

	test("3. calculée à 5 avec une note de 2 -> 3 ; calculée à 1 avec une note de 4 -> 3", function()
		Equal(SnowGuideRules.NextFlakes(2, 5), 3)
		Equal(SnowGuideRules.NextFlakes(4, 1), 3)
		Equal(SnowGuideRules.NextFlakes(3, 3), 3)
		Equal(SnowGuideRules.NextFlakes(5, 5), 5)
		Equal(SnowGuideRules.NextFlakes(1, 1), 1, "jamais sous 1")
		Equal(SnowGuideRules.NextFlakes(5, 99), 5)
	end)

	-- ===== Critère 4 : primes =====

	test("4. 1 -> 2 verse 1 500,00 € une fois ; 3 -> 2 -> 3 rien de plus ; total des 4 primes 11 000 €", function()
		local c = clock(1, 1, 1, 0)
		local fixed = function(min: number, _max: number): number
			return min
		end
		local up = SnowGuideRules.Conclude(c, 5, fixed)
		Equal(up.flakes, 2)
		Equal(up.rewardCents, 150_000)
		local up3 = SnowGuideRules.Conclude(c, 5, fixed)
		Equal(up3.flakes, 3)
		Equal(up3.rewardCents, 200_000)
		local down = SnowGuideRules.Conclude(c, 1, fixed)
		Equal(down.flakes, 2)
		Equal(down.rewardCents, 0)
		False(down.bestRaised)
		local back = SnowGuideRules.Conclude(c, 5, fixed)
		Equal(back.flakes, 3)
		Equal(back.rewardCents, 0, "3 -> 2 -> 3 : rien de plus")
		Equal(c.best, 3)
		local total = 0
		for level = 1, 5 do
			total += SnowGuideRules.RewardFor(level - 1, level)
		end
		Equal(total, 1_100_000, "11 000,00 €")
		Equal(SnowGuideRules.RewardFor(4, 3), 0, "redescendre ne paie rien")
		Equal(SnowGuideRules.RewardFor(0, 1), 0, "1 flocon : 0")
	end)

	test('4 bis. raison de crédit "Guide" : réservée, comptée comme prime, jamais "Customer"', function()
		True(EconomyTypes.CreditReasons.Guide == true)
		Equal(EconomyRules.IsPublicCreditReason("Guide"), false, "jamais par Credit public")
		True(EconomyRules.CountsAsBonus("Guide"), "prime (bonusEarned)")
		True(EconomyRules.CountsAsEarned("Guide"))
		True(EconomyTypes.CreditReasons.Customer == true)
	end)

	-- ===== Critère 5 : pause station fermée =====

	test(
		"5. station fermée 10 min pendant le compte : la visite arrive 10 min plus tard ; fermée pendant une visite : elle reprend",
		function()
			local openCtx, closedCtx = ctx(true, 500), ctx(false, 500)
			local c = clock(2, 2, 1_500)
			run(c, 300, openCtx)
			Equal(c.nextVisitIn, 1_200)
			local paused = run(c, 600, closedCtx)
			Nil(paused.VisitStarted, "rien station fermée")
			Equal(c.nextVisitIn, 1_200, "le compte ne bouge pas")
			local seen = run(c, 1_200, openCtx)
			Equal(seen.VisitStarted, 1_200, "arrive 10 min plus tard que sans fermeture")
			run(c, 60, openCtx)
			Equal(c.visitLeft, 120)
			run(c, 300, closedCtx)
			Equal(c.visitLeft, 120, "visite en pause")
			local resumed = run(c, 120, openCtx)
			Equal(resumed.VisitDone, 120, "la visite reprend à la réouverture")
			Equal(SnowGuideRules.Tick(clock(2, 2, 10), 1, closedCtx), "None")
			Equal(SnowGuideRules.Tick(clock(2, 2, 10), 0 / 0, openCtx), "None", "durée NaN : rien")
		end
	)

	-- ===== Critère 6 : rattrapage =====

	test(
		"6. mission 4.2 ouverte, note 1 : visite dans 20 min -> entre 5 et 10 min ; dans 3 min -> inchangée",
		function()
			local far = clock(1, 1, 1_200)
			local context = ctx(true, 2_000, true, function(min: number, max: number): number
				return max + 1_000 -- hors bornes : ramené dans [300, 600]
			end)
			Equal(SnowGuideRules.Tick(far, 1, context), "CaughtUp")
			True(far.nextVisitIn >= 299 and far.nextVisitIn <= 600, `ramenée : {far.nextVisitIn}`)
			Equal(context.asked[1][1], 300)
			Equal(context.asked[1][2], 600)
			local near = clock(1, 1, 180)
			Equal(SnowGuideRules.Tick(near, 1, ctx(true, 2_000, true)), "None")
			Equal(near.nextVisitIn, 179, "3 min : inchangée (seulement le compte)")
			local mid = clock(1, 1, 500)
			SnowGuideRules.Tick(mid, 1, ctx(true, 2_000, true))
			Equal(mid.nextVisitIn, 499, "déjà sous 10 min : jamais retardée")
			-- Note >= 2 : la mission ne rattrape plus.
			local two = clock(2, 2, 1_200)
			SnowGuideRules.Tick(two, 1, ctx(true, 2_000, true))
			Equal(two.nextVisitIn, 1_199)
			-- Mission fermée, moins de 6 000 clients : rien.
			local closed = clock(1, 1, 1_200)
			SnowGuideRules.Tick(closed, 1, ctx(true, 5_999, false))
			Equal(closed.nextVisitIn, 1_199)
		end
	)

	test("6 bis. 6 000e client atteint et meilleur niveau < 3 : même rattrapage ; meilleur 3 : aucun", function()
		local c = clock(2, 2, 1_200)
		Equal(SnowGuideRules.Tick(c, 1, ctx(true, 6_000, false)), "CaughtUp")
		True(c.nextVisitIn >= 299 and c.nextVisitIn <= 600)
		local short = clock(2, 2, 180)
		SnowGuideRules.Tick(short, 1, ctx(true, 6_000, false))
		Equal(short.nextVisitIn, 179)
		local done = clock(2, 3, 1_200)
		SnowGuideRules.Tick(done, 1, ctx(true, 9_000, false))
		Equal(done.nextVisitIn, 1_199, "meilleur niveau 3 : plus de rattrapage")
		-- Le rattrapage ne change ni la note ni le meilleur niveau, et rien pendant une visite.
		Equal(c.flakes, 2)
		Equal(c.best, 2)
		local visiting = clock(1, 1, 1, 100)
		SnowGuideRules.Tick(visiting, 1, ctx(true, 6_000, true))
		Equal(visiting.visitLeft, 99)
		Equal(visiting.nextVisitIn, 1)
		False(SnowGuideRules.ApplyCatchUp(clock(0, 0, 0), ctx(true, 6_000, true)), "1re visite pas programmée")
	end)

	-- ===== Critère 7 : plaque 1 de l'hôtel =====

	test(
		"7. plaque 1 de l'hôtel grise (« GuideFlakes3 ») si meilleur < 3, même après le 6 000e client ; achat refusé",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				Equal(EconomyAlpha.V1.Hotel.Needs, "GuideFlakes3")
				Equal(SnowGuideRules.FlakesNeed("GuideFlakes3"), 3)
				Nil(SnowGuideRules.FlakesNeed("Chairlift"))
				local ctx2 = { skiersWelcomed = 6_000, chairlift = true, cents = 1e9, guideBest = 2 }
				Equal(V1Rules.Condition(0, "Hotel", ctx2), "NeedsGuideFlakes3")
				False(V1Rules.IsUnlocked(0, "Hotel", ctx2))
				local visible = V1Rules.Visible(0, ctx2, HOTEL_LOOKS)
				Equal(#visible, 2, "une plaque grise par site")
				Equal(visible[1].plate, "Hotel1")
				Equal(visible[1].state, "Locked")
				Equal(visible[1].condition, "NeedsGuideFlakes3")
				local ok, refusal = V1Rules.CheckBuy(0, "V1_Hotel1_A", ctx2, HOTEL_LOOKS)
				False(ok)
				Equal(refusal, "Locked", "requête forgée refusée (aucun débit : CheckBuy avant TryDebit)")
				local noGuide = { skiersWelcomed = 6_000, chairlift = true, cents = 1e9 }
				Equal(V1Rules.Condition(0, "Hotel", noGuide), "NeedsGuideFlakes3", "guideBest absent = 0")
				local ready = { skiersWelcomed = 6_000, chairlift = true, cents = 1e9, guideBest = 3 }
				Equal(V1Rules.Condition(0, "Hotel", ready), "")
				local okReady = V1Rules.CheckBuy(0, "V1_Hotel1_A", ready, HOTEL_LOOKS)
				True(okReady, "3 flocons et 6 000 clients : achat accepté")
				local early = { skiersWelcomed = 5_999, chairlift = true, cents = 1e9, guideBest = 5 }
				Equal(V1Rules.Condition(0, "Hotel", early), "Clients6000", "les clients d'abord")
				-- Les autres conditions cachent encore un bâtiment lointain (comportement du lot V1-2 inchangé).
				local bar = V1Rules.Visible(0, { skiersWelcomed = 4_000, chairlift = false, cents = 0 }, {
					AltBar = { sites = 3, previewShare = 0.5 },
				})
				Equal(#bar, 0, "bar sans télésiège : caché")
			end)
		end
	)

	-- ===== Critère 8 : attractivité =====

	test("8. attractivité + 0,05 × (flocons - 2) de 3 à 5 flocons, redescend avec la note", function()
		Equal(SnowGuideRules.AttractBonus(0), 0)
		Equal(SnowGuideRules.AttractBonus(1), 0)
		Equal(SnowGuideRules.AttractBonus(2), 0)
		Near(SnowGuideRules.AttractBonus(3), 0.05, 1e-9)
		Near(SnowGuideRules.AttractBonus(4), 0.10, 1e-9)
		Near(SnowGuideRules.AttractBonus(5), 0.15, 1e-9)
		local c = clock(4, 4, 1, 0)
		SnowGuideRules.Conclude(c, 1, function(min: number, _max: number): number
			return min
		end)
		Equal(c.flakes, 3)
		Near(SnowGuideRules.AttractBonus(c.flakes), 0.05, 1e-9, "la note baisse : l'attractivité aussi")
	end)

	-- ===== Critère 9 : hôtel =====

	test(
		"9. hôtel, aube : 2 flocons -> 2 592,00 € ; 4 flocons -> 2 754,00 € (24 chambres à 135,00 €)",
		function()
			local hotel = EconomyAlpha.V1.Hotel
			Equal(SnowGuideRules.HotelNightCents(hotel.Rooms or 0, hotel.NightCents or 0, 2), 259_200)
			Equal(SnowGuideRules.HotelNightCents(hotel.Rooms or 0, hotel.NightCents or 0, 4), 275_400)
			Equal(SnowGuideRules.HotelNightCents(24, 13_500, 1), 243_000, "1 flocon : 0,75")
			Equal(SnowGuideRules.HotelNightCents(24, 13_500, 3), 275_400, "3 flocons : 0,85")
			Equal(SnowGuideRules.HotelNightCents(24, 13_500, 5), 275_400, "pas de bonus au-dessus de 0,85")
			Near(SnowGuideRules.HotelOccupancy(2), 0.80, 1e-9)
			Near(SnowGuideRules.HotelOccupancy(0), G.HotelOccupancyMin, 1e-9)
		end
	)

	-- ===== Critère 10 : reconnexion, aucune Remote =====

	test(
		"10. reconnexion : note, meilleur niveau et compte gardés ; aucune Remote n'accepte de note ni de visite",
		function()
			local fields = AlphaSave.Defaults()
			fields.guide = { flakes = 3, best = 4, nextVisitIn = 1_234, boostLeft = 0, boostPct = 0 }
			local decoded = AlphaSave.Decode(AlphaSave.Encode(fields) :: any)
			Equal(decoded.guide.flakes, 3)
			Equal(decoded.guide.best, 4)
			Equal(decoded.guide.nextVisitIn, 1_234)
			-- Visite interrompue : nextVisitIn = 1 dans le profil -> elle recommence entièrement (3 min) à la reconnexion.
			local resumed = clock(2, 2, 1)
			Equal(SnowGuideRules.Tick(resumed, 1, ctx(true, 500)), "VisitStarted")
			Equal(resumed.visitLeft, G.VisitSeconds)
			-- 1re visite pas encore programmée (profil d'avant le lot, déjà au-delà de 100 clients) : 18 min après le chargement.
			local legacy = clock(0, 0, 0)
			Equal(SnowGuideRules.Tick(legacy, 1, ctx(true, 5_000)), "Scheduled")
			Equal(legacy.nextVisitIn, 1_080)
			for name, spec in Network.Remotes do
				-- DEC-157 points 5 à 7 : GuideSeen (guides vus de la file unique, pas le Guide des neiges) est voulue :
				-- aucun effet de jeu, liste fermée de guides, débit limité ; seule exception.
				if spec.direction ~= "ToClient" and name ~= "GuideSeen" then
					Equal(string.find(name, "Guide", 1, true), nil, `Remote client -> serveur du Guide : {name}`)
					Equal(AlphaRequests.IsForbiddenName(name), false, `Remote interdite : {name}`)
				end
			end
			Equal(Network.Remotes.Notice.direction, "ToClient")
		end
	)

	test("Config : bloc Guide reporté (CONTENU_V1 §3.10) et sauvegarde sans octet de plus", function()
		Equal(G.FirstVisitAfterSeconds, 1_080)
		Equal(G.VisitSeconds, 180)
		Equal(G.PeriodSeconds, 1_500)
		Equal(G.JitterSeconds, 300)
		Equal(G.CatchUpMinSeconds, 300)
		Equal(G.CatchUpMaxSeconds, 600)
		Equal(G.CatchUpSkiers, 6_000)
		Equal(G.Rewards[3], 200_000)
		Equal(G.Rewards[4], 300_000)
		Equal(#V1.GuideCriteria, 5)
		-- `v1` n'a rien gagné (l'école et le bar sont lus, rien n'y est écrit) ; `guide` garde ses 5 clés codées.
		local encoded = AlphaSave.Encode(AlphaSave.Defaults()) :: any
		local keys = 0
		for _ in encoded.guide do
			keys += 1
		end
		Equal(keys, 5, "f, b, v, l, p")
		Equal(V1Save.Decode(0).plates, 0)
	end)
end
