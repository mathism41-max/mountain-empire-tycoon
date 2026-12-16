--!strict
-- V1Hotel.spec : tests du lot V1-4 (DEC-066, DEC-067, CONTENU_V1 §3.5, §3.10) : hôtel en 3 étapes (3 500 / 5 000 / 7 000 €, 6 000e client ET 3 flocons du Guide, plaque grise « GuideFlakes3 » après le 6 000e client, ordre des refus d'achat, site B au bit 15), environnement de l'hôtel (24 chambres à 135 €, nuit de 2 754 € à 3 flocons et plus, 2 592 € à 2, 2 430 € à 1 ; suites du niveau 2), +4 % d'arrivées dans la simulation, prime unique « Ouvre ton hôtel » 6 000 € et anciens chemins de l'alpha non branchés (BuildHotel, Attract.Hotel). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/V1Rules, VisitorRules, DomainRules) : aucun service. Le service (Services/V1Service : plaques,
-- chantier, grue cachée, paie à l'aube sous DayCycleService.Dawn, station ouverte seulement) se vérifie en Play
-- (MET_Debug V1, V1Steps, V1Buy, V1Night).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DomainRules = require(Shared.Utilities.DomainRules)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomyConfig = require(Shared.Config.Economy)
local MultPrices = require(Shared.Utilities.MultPrices)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local LOOKS = { Hotel = { sites = 2, previewShare = 0.5 } }
local RICH = 1_000_000_000

local function ctx(skiers: number, best: number?, cents: number?): any
	return { skiersWelcomed = skiers, chairlift = true, cents = cents or RICH, guideBest = best }
end

local function withPlates(v1: number, plates: { string }): number
	for _, plate in plates do
		v1 = V1Rules.WithPlate(v1, plate :: any)
	end
	return v1
end

local HOTEL = { "Hotel1", "Hotel2", "Hotel3" }
local HOTEL_L2 = { "HotelL2_1", "HotelL2_2" }

local function stationEnv(hotel: any): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = {
		arrivalsPerMinute = 60,
		staffPerMinute = 60,
		patienceSeconds = 0,
		spendMultiplier = 1,
		rentalPrice = 300,
	} :: any
	env.hotel = hotel
	return env
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test(
		"Config : 3 étapes à 3 500 €, 5 000 €, 7 000 € ; 6 000e client ET 3 flocons ; 24 chambres à 135 € ; prime 6 000 €",
		function()
			local hotel = EconomyAlpha.V1.Hotel
			Equal(#hotel.Steps, 3)
			Equal(hotel.Steps[1].Price, 350_000)
			Equal(hotel.Steps[2].Price, 500_000)
			Equal(hotel.Steps[3].Price, 700_000)
			Equal(hotel.Steps[1].Plate, "Hotel1")
			Equal(hotel.Steps[3].Plate, "Hotel3")
			Equal(hotel.UnlockSkiers, 6_000)
			Equal(hotel.Needs, "GuideFlakes3")
			Equal(hotel.Rooms, 24)
			Equal(hotel.NightCents, 13_500)
			Near(hotel.Occupancy :: number, 0.85, 1e-9)
			Near(hotel.ArrivalsBonus :: number, 0.04, 1e-9)
			Equal(hotel.OpenBonusCents, 600_000)
			Equal(#V1Look.Buildings.Hotel.steps, 3, "un aspect par étape")
			Equal(V1Look.Buildings.Hotel.scaffoldUntil, 2, "échafaudages et grue retirés à l'étape 3")
			Equal(V1Look.Buildings.Hotel.worksiteHiddenFrom, 3, "grue et pièces *_Worksite_* cachées à l'étape 3")
		end
	)

	test("ValleyTemplate : Hotel_A et Hotel_B (64 × 44 studs, cran 0)", function()
		local spots = ValleyTemplate.Emplacements :: any
		True(spots.Hotel_A ~= nil and spots.Hotel_B ~= nil, "2 emplacements d'hôtel")
		Equal(#V1Look.Buildings.Hotel.sites, 2)
		Equal(V1Look.Buildings.Hotel.sites[1], "Hotel_A")
		Equal(V1Look.Buildings.Hotel.sites[2], "Hotel_B")
		Equal(spots.Hotel_A.size, Vector2.new(64, 44))
	end)

	-- ===== Plaques visibles et achat =====

	test("DEC-187 (Q4) : échelle allumée, l'hôtel s'ouvre au 6 000e client sans les flocons du Guide", function()
		MultPrices.WithEnabled(true, function()
			Equal(V1Rules.Condition(0, "Hotel", ctx(6_000, 0)), "", "6 000 clients, 0 flocon : ouvert")
			Equal(V1Rules.Condition(0, "Hotel", ctx(5_999, 5)), "Clients6000", "les clients restent la condition")
		end)
	end)

	test(
		"V1Rules.Visible : grise dès 3 000 clients ; après le 6 000e, grise tant que le Guide < 3 flocons",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				Equal(#V1Rules.Visible(0, ctx(2_999, 3), LOOKS), 0, "rien avant la moitié du déblocage")
				local early = V1Rules.Visible(0, ctx(3_000, 0), LOOKS)
				Equal(#early, 2, "une plaque par site")
				Equal(early[1].state, "Locked")
				Equal(early[1].condition, "Clients6000")
				Equal(early[1].padId, "V1_Hotel1_A")
				Equal(early[2].padId, "V1_Hotel1_B")
				local waiting = V1Rules.Visible(0, ctx(6_000, 2), LOOKS)
				Equal(#waiting, 2)
				Equal(waiting[1].state, "Locked", "6 000e client sans 3 flocons : encore grise")
				Equal(waiting[1].condition, "NeedsGuideFlakes3", "« 3 flocons du Guide »")
				local sooner = V1Rules.Visible(0, ctx(100, 3), LOOKS)
				Equal(#sooner, 0, "3 flocons mais trop peu de clients : rien de montré")
				local open = V1Rules.Visible(0, ctx(6_000, 3), LOOKS)
				Equal(open[1].state, "Open")
				Equal(open[1].condition, "")
				Equal(open[1].price, 350_000)
				local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "Hotel1"), "Hotel", 2)
				local next2 = V1Rules.Visible(v1, ctx(6_000, 3), LOOKS)
				Equal(#next2, 1)
				Equal(next2[1].padId, "V1_Hotel2_B", "ensuite seulement sur le site retenu")
				Equal(next2[1].price, 500_000)
				Equal(#V1Rules.Visible(withPlates(0, HOTEL), ctx(6_000, 3), LOOKS), 0, "hôtel fini : plus de plaque")
			end)
		end
	)

	test("V1Rules : site B de l'hôtel au bit 15 ; le niveau 2 suit le site du niveau 1", function()
		local one = V1Rules.WithPlate(0, "Hotel1")
		local siteB = V1Rules.WithSite(one, "Hotel", 2)
		Equal(siteB - one, 2 ^ 15, "bit 15")
		Equal(V1Rules.SiteOf(siteB, "Hotel"), 2)
		Equal(V1Rules.SiteOf(siteB, "HotelL2"), 2)
		True(V1Save.Decode(siteB).hotelSiteB)
		Equal(V1Rules.WithSite(one, "Hotel", 3), one, "site hors format : inchangé")
		Equal(V1Rules.WithoutPlate(siteB, "Hotel1"), 2 ^ 15, "retour arrière : seul le bit de la plaque")
	end)

	test("V1Rules.CheckBuy : ordre Invalid, Owned, Locked (clients, Guide), Funds ; prix de la Config", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local function refusal(v1: number, padId: any, c: any): string?
				local _, why = V1Rules.CheckBuy(v1, padId, c, LOOKS)
				return why
			end
			local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "Hotel1"), "Hotel", 2)
			Equal(refusal(0, "V1_Hotel1_C", ctx(6_000, 3)), "Invalid", "site C inexistant pour l'hôtel")
			Equal(refusal(v1, "V1_Hotel2_A", ctx(6_000, 3)), "Invalid", "autre site que celui du départ")
			Equal(refusal(v1, "V1_Hotel1_B", ctx(6_000, 3)), "Owned")
			Equal(refusal(0, "V1_Hotel2_A", ctx(6_000, 3)), "Locked", "étape précédente manquante")
			Equal(refusal(0, "V1_Hotel1_A", ctx(5_999, 3)), "Locked", "clients insuffisants")
			Equal(
				refusal(0, "V1_Hotel1_A", ctx(6_000, 2)),
				"Locked",
				"Guide à 2 flocons seulement : requête forgée refusée"
			)
			Equal(refusal(0, "V1_Hotel1_A", ctx(6_000, nil)), "Locked", "jamais noté")
			Equal(refusal(0, "V1_Hotel1_A", ctx(6_000, 3, 349_999)), "Funds")
			Equal(refusal(0, "V1_Hotel1_A", ctx(6_000, 3, 0 / 0)), "Funds", "argent NaN")
			local ok, why, price, plate, site = V1Rules.CheckBuy(v1, "V1_Hotel2_B", ctx(6_000, 5, 500_000), LOOKS)
			True(ok)
			Nil(why)
			Equal(price, 500_000)
			Equal(plate, "Hotel2")
			Equal(site, 2)
			-- Les flocons s'obtiennent une fois : une note qui redescend ne referme pas la plaque (meilleur niveau).
			Equal(refusal(0, "V1_Hotel1_A", ctx(6_000, 4)), nil)
		end)
	end)

	-- ===== Effets =====

	test("V1Rules.HotelEnv : rien avant l'étape 3, 24 chambres à 135 €, +4 % d'arrivées", function()
		Nil(V1Rules.HotelEnv(0))
		Nil(V1Rules.HotelEnv(withPlates(0, { "Hotel1", "Hotel2" })), "2 étapes sur 3 : pas d'hôtel ouvert")
		local env = V1Rules.HotelEnv(withPlates(0, HOTEL)) :: any
		True(env ~= nil)
		Equal(#env.blocks, 1)
		Equal(env.blocks[1].rooms, 24)
		Equal(env.blocks[1].nightCents, 13_500)
		Near(env.arrivalsPct, 4, 1e-9)
		True(
			V1Rules.ScaffoldsVisible(withPlates(0, { "Hotel1", "Hotel2" }), "Hotel", 2),
			"chantier visible aux étapes 1 et 2"
		)
		True(
			not V1Rules.ScaffoldsVisible(withPlates(0, HOTEL), "Hotel", 2),
			"échafaudages et tas retirés à l'étape 3"
		)
	end)

	test(
		"V1Rules.HotelNightCents : 2 754 € à 3 flocons et plus, 2 592 € à 2, 2 430 € à 1 ; rien sans hôtel",
		function()
			local env = V1Rules.HotelEnv(withPlates(0, HOTEL))
			Equal(V1Rules.HotelNightCents(env, 3), 275_400, "24 × 0,85 × 135,00 € = 2 754,00 €")
			Equal(V1Rules.HotelNightCents(env, 4), 275_400, "pas de gain en plus au-delà de 3 flocons (DEC-067)")
			Equal(V1Rules.HotelNightCents(env, 5), 275_400)
			Equal(V1Rules.HotelNightCents(env, 2), 259_200, "24 × 0,80 × 135,00 € = 2 592,00 €")
			Equal(V1Rules.HotelNightCents(env, 1), 243_000, "24 × 0,75 × 135,00 € = 2 430,00 €")
			Equal(V1Rules.HotelNightCents(env, 0), 243_000, "jamais noté : occupation minimale")
			Equal(V1Rules.HotelNightCents(env, 0 / 0), 243_000, "note NaN : occupation minimale")
			Equal(V1Rules.HotelNightCents(nil, 5), 0, "sans hôtel : 0 €")
		end
	)

	test(
		"V1Rules.HotelEnv : les 20 suites du niveau 2 (540 €, 85 %) s'ajoutent une fois ses 2 étapes achetées",
		function()
			local half = V1Rules.HotelEnv(withPlates(withPlates(0, HOTEL), { "HotelL2_1" })) :: any
			Equal(#half.blocks, 1, "niveau 2 commencé : rien de plus")
			local full = V1Rules.HotelEnv(withPlates(withPlates(0, HOTEL), HOTEL_L2)) :: any
			Equal(#full.blocks, 2)
			Near(full.arrivalsPct, 7, 1e-9, "+4 % puis +3 %")
			Equal(V1Rules.HotelNightCents(full, 3), 275_400 + 918_000, "2 754 € + 9 180 € = 11 934 € par aube")
		end
	)

	-- ===== Simulation : arrivées =====

	test("VisitorRules : +4 % d'arrivées avec l'hôtel, rien ne change sans hôtel", function()
		local function arrivals(hotel: any, village: any): number
			local env = stationEnv(hotel)
			env.village = village
			local state = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			for _ = 1, 600 do
				VisitorRules.Step(state, env, report)
			end
			return report.arrivals
		end
		local base = arrivals(nil, nil)
		local withHotel = arrivals({ blocks = {}, arrivalsPct = 4 }, nil)
		Near(VisitorRules.VillageArrivalFactor(stationEnv({ blocks = {}, arrivalsPct = 4 })), 1.04, 1e-9)
		Near(VisitorRules.VillageArrivalFactor(stationEnv(nil)), 1, 1e-9)
		True(withHotel > base, "des arrivées en plus")
		True(math.abs(withHotel - base * 1.04) <= 2, `{withHotel} arrivées pour {base} sans hôtel (≈ +4 %)`)
		Near(
			VisitorRules.VillageArrivalFactor(stationEnv({ blocks = {}, arrivalsPct = 0 / 0 })),
			1,
			1e-9,
			"NaN ignoré"
		)
		Near(
			VisitorRules.VillageArrivalFactor(stationEnv({ blocks = {}, arrivalsPct = -50 })),
			1,
			1e-9,
			"jamais moins de 1"
		)
		local village = { arrivalsPct = 10, shops = {}, counterPatienceSeconds = 0, satisfaction = 0 }
		local env = stationEnv({ blocks = {}, arrivalsPct = 4 })
		env.village = village
		Near(VisitorRules.VillageArrivalFactor(env), 1.1 * 1.04, 1e-9, "village et hôtel se multiplient")
	end)

	-- ===== Primes et anciens chemins =====

	test("Objectifs : une seule prime pour l'hôtel (6 000 €), anciens chemins de l'alpha non branchés", function()
		local byId: { [string]: any } = {}
		for _, objective in EconomyConfig.Objectives do
			byId[objective.id] = objective
		end
		Equal(byId.OpenHotel.reward, 600_000)
		Equal(byId.OpenHotel.condition, "HotelOpen")
		Nil(byId.OpenHotel.threshold)
		Nil(byId.BuildHotel, "ancien objectif de l'alpha (45 000 €) non branché")
		Nil(byId.GuideFlakes3, "la prime de la note est celle du Guide (2 000 €), pas un objectif de plus")
		Equal(
			DomainRules.Attractiveness({ slopes = {}, lifts = {} }, true),
			1,
			"aucun bonus d'attractivité d'hôtel (Attract.Hotel non lu)"
		)
	end)
end
