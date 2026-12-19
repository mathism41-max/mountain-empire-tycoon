--!strict
-- Beauty.spec : tests de la phase 3, tranche A, côté beauté, 2e tasse, notes et objectifs (BeautyRules, NoteRules, VisitorRules, EconomyRules, Config). Propriétaire : lead-luau-developer.
-- Critères GDD v1.3 §10.8 : n° 6 (rayon et lieu le plus proche, aperçu), 7 (café 92 / station 31 / +3, bulle),
-- 8 (plafonds), 9 (2e tasse : 40 sur 100 à beauté 100, aucune à 0, prix normal), 11 (notes : formules, aucun
-- argent), 12 (objectifs 9, 11 et 13) et 15 (beauté envoyée par le client : aucun point d'entrée).
-- Chiffres attendus : GDD §10.3 / §10.6 et tools/validation/economy_phase3_sim.py (arrondi au demi supérieur).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeautyRules = require(ReplicatedStorage.Shared.Utilities.BeautyRules)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local NoteRules = require(ReplicatedStorage.Shared.Utilities.NoteRules)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type StationEnv = VisitorTypes.StationEnv
type PlaceAnchor = BeautyRules.PlaceAnchor
type DecorInput = BeautyRules.DecorInput

local S = VisitorTypes.Stages
local B = VisitorTypes.Bubbles

local SLOPE_METERS = 315.8 -- piste de référence (bonus de piste 7)
local LIFT_METERS = 290
local NOW = 1_800_000_000

local function env(overrides: { [string]: any }?): StationEnv
	local value: { [string]: any } = {
		open = true,
		liftLevel = 1,
		liftLengthMeters = LIFT_METERS,
		slopeLengthMeters = SLOPE_METERS,
		rentalLevel = 0,
		cafeLevel = 0,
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

local function visitor(overrides: { [string]: any }?): VisitorTypes.VisitorRecord
	local value: { [string]: any } = {
		id = 1,
		stage = S.Descent,
		timer = 10,
		duration = 40,
		needsRental = false,
		lapsLeft = 1,
		wait = 0,
		satExtra = 0,
		noCafe = false,
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function decor(kind: string, x: number, z: number): DecorInput
	return { kind = kind, x = x, z = z }
end

local function noteInput(overrides: { [string]: any }?): NoteRules.NoteInput
	local value: { [string]: any } = {
		open = true,
		slopeLengthMeters = SLOPE_METERS,
		snowQuality = 0,
		stationBeauty = 0,
		rentalLevel = 0,
		cafeLevel = 0,
		meanWait = 0,
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

return function(test: TestKit.TestFn)
	-- ===== Config (§10.6) =====

	test("Config : 3 lieux, rayon 30 m, variété 8, couleur 10, plafond 100 ; décorations du kit notées", function()
		Equal(#Economy.Beauty.Places, 3)
		Equal(Economy.Beauty.PlaceRadius, 30)
		Equal(Economy.Beauty.FamilyPoints, 8)
		Equal(Economy.Beauty.CustomColorPoints, 10)
		Equal(Economy.Beauty.PlaceCap, 100)
		Equal(BeautyRules.RadiusStuds(), 30 * 2.5, "30 m = 75 studs (World.StudsPerMeter 2,5)")
		Equal(Economy.Beauty.Points.Tree, 16)
		Equal(Economy.Beauty.Points.Bench, 22)
		Equal(Economy.Beauty.Points.Lamp, 30)
		Equal(Economy.Beauty.Points.FlagPole, 35, "GDD v1.4 : 3,5 points par euro")
		Equal(Economy.Beauty.BaseAnchor, "BuildingZoneNearest", "GDD v1.4 §10.3")
		for kind in Economy.Decor do
			local points = Economy.Beauty.Points[kind]
			True(points ~= nil, `{kind} : points de beauté`)
			local perEuro = (points or 0) / (Economy.Decor[kind] / 100)
			True(perEuro >= 3.5 - 1e-9 and perEuro <= 5.5 + 1e-9, `{kind} : {perEuro} points par euro (3,5 à 5,5)`)
			True(Economy.Beauty.Families[kind] ~= nil, `{kind} : famille`)
			True(
				Buildings.Specs[kind] ~= nil and Buildings.Specs[kind].category == "Decor",
				`{kind} : décoration vendue`
			)
		end
		local arch = Buildings.Specs.WelcomeArch
		Equal(arch.category, "Landmark")
		Equal(arch.cost, 0, "jamais vendue")
		Equal(arch.maxCount, 1, "1 par vallée")
		Nil(Economy.Decor.WelcomeArch, "absente du catalogue vendu")
		Equal(Economy.Cafe.SecondCupMax, 0.4)
		Equal(Economy.Cafe.SecondCupLingerSeconds, 10)
		Equal(Economy.Satisfaction.BeautyMax, 10)
		Equal(Economy.Satisfaction.SnowMax, 5)
		Equal(Economy.Guards.EarnedPerMinuteWarnCents, 70_000)
	end)

	-- ===== Critère 7 =====

	test("critère 7 : sapin + banc + lampadaire au café -> café 92, station 31, terme Beauté +3", function()
		Equal(BeautyRules.PlaceBeauty({ "Tree", "Bench", "Lamp" }), 92, "16 + 22 + 30 + 3 familles x 8")
		Equal(BeautyRules.StationBeauty({ Base = 0, Rental = 0, Cafe = 92 }), 31)
		Equal(BeautyRules.BeautyTerm(31), 3)
		local anchors: { PlaceAnchor } = { { place = "Cafe", position = Vector2.new(0, 0) } }
		local result =
			BeautyRules.Compute({ decor("Tree", 10, 0), decor("Bench", 0, 12), decor("Lamp", -8, -8) }, anchors)
		Equal(result.places.Cafe, 92)
		Equal(result.places.Base, 0, "lieu absent : 0")
		Equal(result.places.Rental, 0)
		Equal(result.station, 31)
		-- 3 sapins seulement : café 56, station 19, +2.
		Equal(BeautyRules.PlaceBeauty({ "Tree", "Tree", "Tree" }), 56)
		Equal(BeautyRules.StationBeauty({ Cafe = 56 }), 19)
		Equal(BeautyRules.BeautyTerm(19), 2)
	end)

	test("critère 7 : bulle « Super piste ! » à 60 + 7 + 3 = 70, pas avec 3 sapins (69)", function()
		local happy = env({ stationBeauty = 31 })
		Equal(VisitorRules.Satisfaction(visitor(), happy), 70)
		Equal(VisitorRules.BubbleOf(visitor(), happy), B.GreatSlope)
		local trees = env({ stationBeauty = 19 })
		Equal(VisitorRules.Satisfaction(visitor(), trees), 69)
		Equal(VisitorRules.BubbleOf(visitor(), trees), B.None)
	end)

	-- ===== Critère 6 =====

	test("critère 6 : à plus de 30 m de tout lieu -> 0 ; entre deux lieux -> le plus proche seulement", function()
		local radius = BeautyRules.RadiusStuds()
		local anchors: { PlaceAnchor } = {
			{ place = "Cafe", position = Vector2.new(0, 0) },
			{ place = "Rental", position = Vector2.new(100, 0) },
		}
		Equal(BeautyRules.PlaceOf(Vector2.new(40, 0), anchors), "Cafe", "40 studs du café, 60 de la location")
		Equal(BeautyRules.PlaceOf(Vector2.new(60, 0), anchors), "Rental")
		Equal(BeautyRules.PlaceOf(Vector2.new(-radius, 0), anchors), "Cafe", "exactement 30 m : compte")
		Nil(BeautyRules.PlaceOf(Vector2.new(-radius - 0.5, 0), anchors), "au-delà de 30 m : rien")
		Nil(BeautyRules.PlaceOf(Vector2.new(50, 0), { { place = "Base", position = Vector2.new(500, 0) } }))
		local result = BeautyRules.Compute({ decor("Tree", 40, 0), decor("Lamp", 200, 0) }, anchors)
		Equal(result.places.Cafe, 24, "le sapin compte pour le café seulement : 16 + 8")
		Equal(result.places.Rental, 0, "le lampadaire à 100 studs de la location ne compte pas")
		Equal(#result.assigned.Cafe, 1)
		Equal(#result.assigned.Rental, 0)
		Equal(result.station, 8)
		-- Lieu pas encore construit : n'attire aucune décoration.
		local noCafe = BeautyRules.Compute(
			{ decor("Tree", 5, 5) },
			{ { place = "Base", position = Vector2.new(300, 300) } }
		)
		Equal(noCafe.station, 0)
		-- Égalité de distance : ordre de Economy.Beauty.Places (Base, Rental, Cafe).
		local tie: { PlaceAnchor } = {
			{ place = "Cafe", position = Vector2.new(-10, 0) },
			{ place = "Base", position = Vector2.new(10, 0) },
		}
		Equal(BeautyRules.PlaceOf(Vector2.new(0, 0), tie), "Base")
	end)

	test(
		"critère 6 : aperçu de pose = lieu gagné et gain avant validation (règle pure, affichage en tranche B)",
		function()
			local anchors: { PlaceAnchor } = {
				{ place = "Cafe", position = Vector2.new(0, 0) },
				{ place = "Rental", position = Vector2.new(100, 0) },
			}
			local existing = { decor("Tree", 40, 0) }
			local place, gain, station = BeautyRules.Preview(existing, anchors, decor("Lamp", 60, 0))
			Equal(place, "Rental")
			Equal(gain, 38, "30 + nouvelle famille 8")
			Equal(station, BeautyRules.StationBeauty({ Cafe = 24, Rental = 38 }))
			local same, sameGain = BeautyRules.Preview(existing, anchors, decor("FirSmall", 30, 0))
			Equal(same, "Cafe")
			Equal(sameGain, 11, "même famille (végétation) : pas de bonus de variété")
			local outside, outsideGain = BeautyRules.Preview(existing, anchors, decor("Lamp", 400, 400))
			Nil(outside, "hors des lieux")
			Equal(outsideGain, 0)
		end
	)

	-- ===== Critère 8 =====

	test(
		"GDD v1.4 §10.3 : pied des pistes mesuré depuis le point de la zone des bâtiments le plus proche",
		function()
			-- Zone des bâtiments du gabarit : X [-150, 150] x Z [-112, -8] ; gare aval dans le couloir, au-delà (z = 200).
			local zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }
			local liftBottom = Vector2.new(40, 200)
			local anchor = BeautyRules.BaseAnchorPoint(liftBottom, { zone })
			Near(anchor.X, 40, 0.5)
			Near(anchor.Y, -8, 0.5)
			Equal(BeautyRules.BaseAnchorPoint(liftBottom, nil), liftBottom, "sans zone : la gare elle-même")
			Equal(BeautyRules.BaseAnchorPoint(liftBottom, {}), liftBottom)
			-- Critère 9 du §10.10 : une décoration posée dans la zone juste en dessous compte pour le pied des pistes.
			local _, anchors = BeautyRules.Gather({}, { position = anchor })
			local place, gain = BeautyRules.Preview({}, anchors, decor("Bench", 40, -20))
			Equal(place, "Base")
			Equal(gain, BeautyRules.PlaceBeauty({ "Bench" }))
			local farPlace = BeautyRules.Preview(
				{},
				{ { place = "Base", position = liftBottom } },
				decor("Bench", 40, -20)
			)
			Nil(farPlace, "mesurée depuis la gare elle-même, la même décoration ne comptait pas (écart d)")
			local applies, previewPlace = BeautyRules.PlacementPreview({}, { position = anchor }, "Bench", 40, -20)
			True(applies)
			Equal(previewPlace, "Base", "aperçu « +N Beauté (Pied des pistes) »")
		end
	)

	test("critère 8 : lieu <= 100, station <= 100, terme Beauté <= +10, jamais négatif", function()
		local many = table.create(12, "FlagPole")
		Equal(BeautyRules.PlaceBeauty(many), 100, "plafond du lieu")
		Equal(BeautyRules.StationBeauty({ Base = 100, Rental = 100, Cafe = 100 }), 100)
		Equal(BeautyRules.StationBeauty({ Base = 500, Rental = 500, Cafe = 500 }), 100, "lieu borné avant la moyenne")
		Equal(BeautyRules.BeautyTerm(100), 10)
		Equal(BeautyRules.BeautyTerm(1_000), 10)
		Equal(BeautyRules.BeautyTerm(-20), 0)
		Equal(BeautyRules.BeautyTerm(0 / 0), 0, "NaN -> 0")
		local anchors: { PlaceAnchor } = {
			{ place = "Base", position = Vector2.new(0, 0) },
			{ place = "Rental", position = Vector2.new(200, 0) },
			{ place = "Cafe", position = Vector2.new(400, 0) },
		}
		local decorations: { DecorInput } = {}
		for index = 1, 40 do
			table.insert(decorations, decor("FlagPole", (index % 3) * 200, 1))
		end
		local result = BeautyRules.Compute(decorations, anchors)
		Equal(result.station, 100)
		Equal(VisitorRules.BeautyBonus(env({ stationBeauty = result.station })), 10)
		Equal(VisitorRules.Satisfaction(visitor({ satExtra = 100 }), env({ stationBeauty = 100 })), 100)
	end)

	test(
		"beauté d'un lieu : variété par famille (une fois), +10 si personnalisé, genres non décoratifs ignorés",
		function()
			Equal(BeautyRules.PlaceBeauty({ "Tree", "FirSmall" }), 35, "16 + 11 + une seule famille")
			Equal(BeautyRules.PlaceBeauty({ "Tree" }, true), 34, "16 + 8 + couleur 10")
			Equal(BeautyRules.PlaceBeauty({ "Cafe", "Rental" }), 0, "bâtiments de service : 0")
			Equal(BeautyRules.PlaceBeauty({}), 0)
			Equal(BeautyRules.PlaceBeauty({ "WelcomeArch" }), 48, "repère : 40 + famille 8")
			local anchors: { PlaceAnchor } = { { place = "Rental", position = Vector2.new(0, 0), customized = true } }
			Equal(BeautyRules.Compute({}, anchors).places.Rental, 10, "lieu personnalisé sans décoration")
		end
	)

	-- ===== Critère 9 =====

	test("critère 9 : beauté du café 100 -> exactement 40 clients sur 100 ; 0 -> aucun ; 50 -> 20", function()
		for _, case in { { beauty = 100, expected = 40 }, { beauty = 0, expected = 0 }, { beauty = 50, expected = 20 } } do
			local accumulator, seconds = 0, 0
			for _ = 1, 100 do
				local second, nextValue = BeautyRules.SecondCupNext(accumulator, case.beauty)
				accumulator = nextValue
				if second then
					seconds += 1
				end
			end
			Equal(seconds, case.expected, `beauté {case.beauty}`)
		end
		Near(BeautyRules.SecondCupShare(100), 0.4, 1e-12)
		Equal(BeautyRules.SecondCupShare(0), 0)
		Near(BeautyRules.SecondCupShare(250), 0.4, 1e-12, "beauté bornée à 100")
	end)

	test("critère 9 : 2e tasse servie au prix normal, comptée dans les chocolats, puis 10 s en terrasse", function()
		local state = VisitorRules.NewState(40, 0)
		local client = visitor({ stage = S.Cafe, timer = 1, duration = 8, lapsLeft = 0 })
		table.insert(state.visitors, client)
		state.secondCupAcc = BeautyRules.CupUnit - 1 -- la prochaine tasse déclenche la 2e (beauté > 0)
		local stationEnv = env({ cafeLevel = 1, cafeBeauty = 100 })
		local report = VisitorRules.NewReport()
		VisitorRules.Step(state, stationEnv, report)
		Equal(report.cocoas, 2, "2 chocolats servis")
		Equal(report.secondCups, 1)
		Equal(report.cocoaCents, 2 * Economy.Prices.Cafe, "même prix")
		Equal(report.earned, 2 * Economy.Prices.Cafe)
		Equal(client.stage, S.Terrace)
		Equal(client.timer, Economy.Cafe.SecondCupLingerSeconds)
		for _ = 1, Economy.Cafe.SecondCupLingerSeconds do
			VisitorRules.Step(state, stationEnv, report)
		end
		Equal(client.stage, S.WalkOut, "après 10 s en terrasse")
		Equal(client.timer, Economy.Visitors.WalkOutSeconds)
		Equal(VisitorRules.DisplayPriority(S.Terrace), 2, "affiché avec le café")
	end)

	test(
		"critère 9 : simulation, café niv. 1 à beauté 100 -> 2es tasses = 40 % des premières, prix normal",
		function()
			local state = VisitorRules.NewState(40, 0)
			local stationEnv = env({ rentalLevel = 1, cafeLevel = 1, cafeBeauty = 100 })
			local report = VisitorRules.NewReport()
			for _ = 1, 3_600 do
				VisitorRules.Step(state, stationEnv, report)
			end
			local first = report.cocoas - report.secondCups
			True(first > 0, "des chocolats servis")
			Equal(report.secondCups, math.floor(first * 0.4 + 1e-9), "compteur déterministe")
			Equal(report.cocoaCents, report.cocoas * Economy.Prices.Cafe)
			local zero = VisitorRules.NewState(40, 0)
			local zeroReport = VisitorRules.NewReport()
			for _ = 1, 3_600 do
				VisitorRules.Step(zero, env({ rentalLevel = 1, cafeLevel = 1, cafeBeauty = 0 }), zeroReport)
			end
			Equal(zeroReport.secondCups, 0, "beauté 0 : aucune 2e tasse")
		end
	)

	-- ===== Critère 11 =====

	test("critère 11 : note de service = moyenne arrondie de Attente, Accueil, Restauration, Entretien", function()
		local full = NoteRules.ServiceDetail(noteInput({ rentalLevel = 1, cafeLevel = 2, snowQuality = 100 }))
		Equal(full.wait, 100)
		Equal(full.welcome, 100)
		Equal(full.food, 100)
		Equal(full.upkeep, 100)
		Equal(full.note, 100)
		Equal(
			NoteRules.ServiceNote(noteInput({ rentalLevel = 1, cafeLevel = 1 })),
			68,
			"(100 + 100 + 70 + 0) / 4 = 67,5"
		)
		-- Attente moyenne 60 s : malus 10 -> 100 - 2,5 x 10 = 75 ; sans location 50 ; sans café 0 ; neige 100.
		Equal(NoteRules.ServiceNote(noteInput({ meanWait = 60, snowQuality = 100 })), 56, "(75 + 50 + 0 + 100) / 4")
		Equal(NoteRules.ServiceDetail(noteInput({ meanWait = 10_000 })).wait, 0, "attente : jamais négative")
	end)

	test(
		"critère 11 : attribut ServiceDetail « attente,accueil,restauration,entretien » en entiers bornés",
		function()
			local detail = NoteRules.ServiceDetail(noteInput({ meanWait = 60, rentalLevel = 1, cafeLevel = 1 }))
			Equal(NoteRules.ServiceDetailAttribute(detail), "75,100,70,0")
			Equal(
				NoteRules.ServiceDetailAttribute(NoteRules.ServiceDetail(noteInput({ snowQuality = 37.5 }))),
				"100,50,0,38",
				"entretien au dixième arrondi à l'entier"
			)
			Equal(
				NoteRules.ServiceDetailAttribute({ wait = 0 / 0, welcome = -5, food = 250, upkeep = 99.4, note = 0 }),
				"0,0,100,99",
				"NaN -> 0, bornes 0..100"
			)
			-- Le panneau de l'ui-ux relit 4 nombres séparés par des virgules.
			local parts = string.split(NoteRules.ServiceDetailAttribute(detail), ",")
			Equal(#parts, 4)
			for _, text in parts do
				local value = tonumber(text)
				True(value ~= nil and value == math.floor(value :: number), "entier")
			end
		end
	)

	test("critère 11 : note globale = satisfaction prévue d'un visiteur moyen ; 0 station fermée", function()
		Equal(NoteRules.GlobalNote(noteInput({ open = false, stationBeauty = 100 })), 0)
		-- 60 + piste 7 + neige 5 + beauté 10 + café niv. 2 15 + location niv. 2 (5 x 0,5) = 99,5 -> 100 (borné).
		Equal(
			NoteRules.GlobalNote(noteInput({ snowQuality = 100, stationBeauty = 100, cafeLevel = 2, rentalLevel = 2 })),
			100
		)
		-- 60 + 7 + 0 + 3 + 10 = 80.
		Equal(NoteRules.GlobalNote(noteInput({ stationBeauty = 31, cafeLevel = 1, rentalLevel = 1 })), 80)
		-- Piste minimale, sans café (-5), attente moyenne 45 s (malus 5) : 60 - 5 - 5 = 50.
		Equal(NoteRules.GlobalNote(noteInput({ slopeLengthMeters = 150, meanWait = 45 })), 50)
		Equal(NoteRules.MeanWait({}), 0)
		Equal(NoteRules.MeanWait({ 10, 20, 30 }), 20)
		Equal(NoteRules.MeanWait({ 10, 20, 30 }, 2), 25, "les plus récentes")
		local waits: { number } = {}
		for index = 1, 25 do
			table.insert(waits, if index <= 5 then 1_000 else 0)
		end
		Equal(NoteRules.MeanWait(waits), 0, "fenêtre des 20 derniers clients servis")
	end)

	test(
		"critère 11 : les notes ne créditent jamais d'argent (le revenu de la simulation ne dépend pas d'elles)",
		function()
			local state = VisitorRules.NewState(40, 0)
			local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
			local report = VisitorRules.NewReport()
			for _ = 1, 600 do
				VisitorRules.Step(state, stationEnv, report)
				NoteRules.ServiceNote(noteInput({ meanWait = NoteRules.MeanWait(state.recentWaits) }))
				NoteRules.GlobalNote(noteInput())
			end
			Equal(report.earned, 27_500, "même recette que sans calcul de notes (Visitor.spec)")
			True(#state.recentWaits <= Economy.Notes.WaitWindow, "fenêtre bornée")
			True(#state.recentWaits > 0, "attentes des clients servis consignées")
			for key, value in NoteRules :: any do
				True(typeof(value) == "function", `NoteRules.{key} : fonction pure`)
			end
		end
	)

	-- ===== Critère 12 =====

	test(
		"critère 12 : « Station de carte postale » = arche offerte, aucun argent ; primes 50 € et 110 €",
		function()
			local postcard = EconomyRules.GetObjective("PostcardStation") :: any
			Equal(postcard.reward, 0)
			Equal(postcard.gift, "WelcomeArch")
			Equal(postcard.condition, "SkiersWelcomed", "DEC-187 (Q6) : arche au 5 000e skieur")
			Equal(postcard.threshold, 5_000)
			Equal((EconomyRules.GetObjective("GroomSlope") :: any).reward, 5_000)
			Equal((EconomyRules.GetObjective("GroomSlope") :: any).condition, "SnowQuality")
			Equal((EconomyRules.GetObjective("Welcome200Skiers") :: any).reward, 11_000)
			local completed: { [string]: number } = {}
			local payments = 0
			local function pay(_spec: any): boolean
				payments += 1
				return true
			end
			local ok = EconomyRules.CompleteObjective(completed, "PostcardStation", NOW, pay)
			True(ok)
			Equal(payments, 0, "aucun paiement pour une récompense objet")
			Equal(completed.PostcardStation, NOW)
			local again, refusal = EconomyRules.CompleteObjective(completed, "PostcardStation", NOW, pay)
			Equal(again, false)
			Equal(refusal, "AlreadyCompleted", "une seule fois")
			True(EconomyRules.CompleteObjective(completed, "GroomSlope", NOW, pay))
			Equal(payments, 1, "« Dame ta piste » payée une fois")
			Equal(EconomyRules.RefundFor("WelcomeArch", 1, 0, true), 0, "arche démolie : 0 €")
		end
	)

	test("objectifs 9 et 11 : SnowQuality >= 90 ; carte postale au 5 000e skieur accueilli (DEC-187)", function()
		local groom = EconomyRules.GetObjective("GroomSlope") :: any
		local postcard = EconomyRules.GetObjective("PostcardStation") :: any
		local base = { reputation = 0, stars = 0, chocolatesServed = 0, skiersWelcomed = 0 }
		local function with(fields: { [string]: number }): VisitorRules.Progress
			local progress = table.clone(base) :: any
			for key, value in fields do
				progress[key] = value
			end
			return progress
		end
		Equal(VisitorRules.ObjectiveMet(groom, with({ snowQuality = 89.5 })), false)
		True(VisitorRules.ObjectiveMet(groom, with({ snowQuality = 90 })))
		Equal(VisitorRules.ObjectiveMet(groom, with({})), false, "sans mesure : non rempli")
		Equal(VisitorRules.ObjectiveMet(postcard, with({ skiersWelcomed = 4_999, stationBeauty = 100 })), false)
		True(VisitorRules.ObjectiveMet(postcard, with({ skiersWelcomed = 5_000 })))
		Equal(#EconomyRules.ObjectivesWithCondition("StationBeauty"), 0, "plus aucun objectif de beauté (DEC-185)")
	end)

	-- ===== Critère 15 (partie tranche A) =====

	test(
		"critère 15 : beauté et neige n'ont aucun point d'entrée client (catalogue des Remotes inchangé)",
		function()
			local expected: { [string]: boolean } = {
				BuildPlace = true,
				BuildRemove = true,
				SlopePlace = true,
				SlopeRemove = true,
				LiftPlace = true,
				LiftRemove = true,
				BuildUpgrade = true,
				SettingsSave = true,
				CinematicSeen = true,
				-- Tranche B : intentions seulement (indices de palette, appuyer / lâcher), aucune beauté ni neige.
				BuildPaint = true,
				GroomerStart = true,
				GroomerDrive = true,
				GroomerExit = true,
				AdminCommand = true, -- 2026-12-08 : menu admin du créateur (UserId vérifié par AdminService)
				-- Vestiges d'Émile : un identifiant du catalogue seulement (prix, position, portée : serveur).
				HeritageRepair = true,
				HeritageClear = true,
				-- Alpha, lot 1 : intentions seulement, refusées "Unavailable" tant que leur lot n'est pas branché ; aucune
				-- ne transporte de beauté, de note ni de prix (Utilities/AlphaRequests, AlphaSocle.spec).
				StaffHire = true,
				StaffFire = true,
				StaffTrain = true,
				DomainPurchase = true,
				ChaletBuy = true,
				ChaletPlace = true,
				ChaletRemove = true,
				SpawnChoose = true,
				DecorStore = true,
				DecorRestore = true,
				CosmeticApply = true,
				ChestOpen = true,
				ShardCraft = true,
				SoloPlay = true,
				PublicJoin = true,
				VisitTeleport = true,
				StationLike = true,
				CollabGrant = true,
				CollabRespond = true,
				CollabRevoke = true,
				-- Refonte (B1) : intentions seulement (identifiant, poste, qualité, genre de boost), refusées "Unavailable"
				-- tant que B2 ne les a pas branchées ; aucune ne transporte de beauté, de note, de prix ni d'XP
				-- (Utilities/RefonteRequests, Refonte.spec).
				PadBuy = true,
				StepBuy = true,
				StepBuyAll = true, -- DEC-144 point 4 : objet et ligne seulement (UpgradeService.BuyAll)
				StationBuyAll = true, -- DEC-172 §4 (lot 4) : aucun argument (UpgradeService.BuyAllStation)
				PostHire = true,
				PostTrain = true,
				CounterServe = true,
				SkillUnlock = true,
				SkillRespec = true,
				MasteryBuy = true,
				BoostActivate = true,
				DailyGiftOpen = true,
				-- Arbre v2 (DEC-074) : geste d'une signature ("Bell" | "Lever"), aucun montant (ArbreV2.spec).
				SignatureUse = true,
				-- Construction encadrée (B6) : identifiants d'emplacement et de bâtiment seulement (SpotRules, Spots.spec).
				BuildAtSpot = true,
				BuildMove = true,
				-- DEC-061 : sprint maintenu ou relâché (un booléen ; vitesse décidée par MovementService, Movement.spec).
				SprintSet = true,
				-- DEC-071 (lot U0-A) : vitesse ×2 du début activée / coupée (un booléen ; MovementService, U0Speed.spec).
				EarlySpeedSet = true,
				-- DEC-089 point 3 (skis) : mode chaussé / à l'épaule / à pied (une chaîne ; plafond relu par le serveur,
				-- SkiService, Skis.spec).
				SkisWear = true,
				-- DEC-059 : grand chalet (bloc et site, direction, site, aucun argument ; prix, portée, beauté : serveur ;
				-- SummitRequests, Summit.spec).
				SummitBuy = true,
				SummitTravel = true,
				SummitMove = true,
				SummitParty = true,
				-- DEC-062 : village (bâtiment et site ; achat par PadBuy ; VillageRequests, Village.spec).
				VillageMove = true,
				-- DEC-092 : style d'un chalet 2 ou 3 (chalet, côté, style ; prix et fonds : serveur ; AfterChaletRequests,
				-- AfterChalet.spec).
				ChaletStyle = true,
				-- DEC-089 (lot G1) : genre de coffre, indices d'emplacement / de page / de quête, abandon ; prix, tirage,
				-- récompense, temps : serveur (Utilities/LiveRequests, LiveContracts.spec).
				ChestBuy = true,
				ChestOpenKind = true,
				ShopBuy = true,
				AlbumCollect = true,
				QuestCollect = true,
				-- 2026-12-17 : numéro du chapitre du menu Objectifs (entier) ; argent et coffre : serveur (ObjectivesBook.spec).
				ChapterCollect = true,
				RaceCancel = true,
				-- DEC-097 point 10 (liste v5) : boules de neige (origine et direction ; états du joueur lui-même) ; touches,
				-- cadence et zones : serveur, aucun effet de jeu (Utilities/SnowballRules, Snowball.spec).
				SnowballThrow = true,
				SnowballBusy = true,
				-- DEC-097 point 12 : motoneige du joueur (aucun argument, gâchette et direction -1..1, UserId du conducteur) ;
				-- vitesse, position, pente : serveur, aucun effet sur l'argent ni l'XP (SnowmobileRules, Snowmobile.spec).
				SnowmobileStart = true,
				SnowmobileDrive = true,
				SnowmobileExit = true,
				SnowmobileBoard = true,
				SnowmobileSeat = true, -- DEC-097 point 27 : le conducteur ouvre ou ferme sa place (booléen seul)
				-- 2026-12-11 : capacité de l'habillage, SANS argument (élan, klaxon) ; recharge et effet : serveur, aucune
				-- beauté ni argent (SnowmobileRules.UseAbility, Snowmobile.spec).
				SnowmobileAbility = true,
				-- 2026-12-11 : écran des habillages, identifiant de la liste fermée Config/Snowmobile.SkinCards ou nil (seau 3 puis
				-- 1 / 2 s) ; possession lue dans le profil, appliqué au prochain départ, aucune beauté, argent ni XP
				-- (SnowmobileSkinRules, SnowmobileSkins.spec).
				SnowmobileSkinEquip = true,
				-- Collection v6 (point 6) : sac (place 1..5, identifiant du catalogue) ; possession, taille, course et
				-- cadence : serveur, aucun effet sur l'argent ni l'XP (Utilities/BagRules, BagRules.spec).
				BagUse = true,
				BagAssign = true,
				-- DEC-136 point 2 : potion gardée ou aurore offerte lancée hors du sac (identifiant de la liste fermée ;
				-- charge, effet, recharge : serveur, ItemsV7Service ; aucun effet sur la beauté). Ajoutée le 2026-12-11.
				ConsumableUse = true,
				-- DEC-098 : modèles de station (genre, identifiants de modèle et d'emplacement ; prix, possession, places :
				-- serveur, Utilities/StationModelRequests, StationModelRequests.spec). Ajoutés le 2026-12-09 (DEC-099).
				BuildKind = true,
				ModelAdopt = true,
				DecorSet = true,
				DecorClear = true,
				DecorAuto = true,
				DecorAutoPreview = true,
				-- DEC-099 : télésiège animé (booléen seul ; siège, place, heure : serveur ; aucun argent ni XP ; ChairCycle.spec).
				ChairRide = true,
				-- DEC-107 G : entonnoir de la boutique Robux ("Open" | "View", produit de la liste fermée) ; mesure
				-- seulement, aucun effet de jeu (Utilities/FunnelRules.ValidShopIntent, Analytics.spec).
				ShopFunnel = true,
				RobuxShopBuy = true, -- 2026-12-10 : boutique Robux (DEC-118), identifiant d'offre seulement
				-- DEC-148 (A1, A7) : réponse aux fenêtres Roblox (notifications, groupe), liste fermée de 4 mots, débit bas ;
				-- le serveur vérifie la proposition due et l'appartenance au groupe (CommunityRules.ValidAck, Retention.spec).
				CommunityAck = true,
				-- DEC-157 point 5 : guide vu (identifiant de la liste fermée GuideSeenRules.Ids, façon de finir facultative) ;
				-- un bit de sauvegarde, aucun effet de jeu (NoveltyQueue.spec).
				GuideSeen = true,
				-- 2026-12-10 (CHANCES_PAR_OBJET) : chances par objet d'un coffre, genre de la liste fermée seulement ; lecture
				-- seule, aucun prix ni chance du client (ChestOddsRules.ValidRequest, ChestOdds.spec).
				ChestOddsRequest = true,
				-- 2026-12-19 : fin de la scène du coffre, sans argument (repousse la pause de Léa ; aucun gain).
				ChestSceneDone = true,
				-- U1 (DEC-110 technique 1) : dernier boulon de la grande réparation, SANS argument (1 jeton / 5 s) ; le
				-- serveur vérifie tout (profil, vallée occupée, plaque TBar6 payée, boulon pas encore serré) ; aucun argent
				-- ni XP, seulement le « déjà vu » Heritage et la cinématique (HeritageCinematic.Repair, HeritageBolt.spec).
				HeritageBolt = true,
				-- DEC-108 : « Revoir les aides », sans argument (1 / 30 s) ; oublie seulement le « déjà vu » des aides du
				-- projecteur, aucun effet de jeu (Assist.spec).
				HintsReplay = true,
				-- DEC-147 : skin « Héritage de Steve » porté (objet et choix de listes fermées ; possession : serveur,
				-- Utilities/LegacyRules.Choose ; aucun argent, XP ni beauté ; SteveLegacy.spec).
				LegacyWear = true,
				-- 2026-12-17 : forme de la 1re piste verte au PC ("S" | "Soft", liste fermée, 1 / s) ; le serveur refuse
				-- hors de la boucle, hors du PC, piste déjà posée ; aucun argent, aucun point du client (HandsOnShapes.spec).
				HandsOnShape = true,
			}
			for name, spec in Network.Remotes do
				if spec.direction ~= "ToClient" then
					True(expected[name] == true, `Remote client -> serveur inattendue : {name}`)
				end
			end
			-- La pose ne transporte que genre, position et cran : la beauté est recalculée à partir des genres posés ;
			-- un genre inconnu ou un bâtiment de service n'ajoute rien.
			local anchors: { PlaceAnchor } = { { place = "Cafe", position = Vector2.new(0, 0) } }
			local forged = BeautyRules.Compute({ decor("Hotel", 1, 1), decor("Cafe", 2, 2) }, anchors)
			Equal(forged.station, 0)
		end
	)
end
