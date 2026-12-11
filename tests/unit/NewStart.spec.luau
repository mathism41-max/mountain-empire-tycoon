--!strict
-- NewStart.spec : nouveau début (DEC-137, DEC-139, DEC-140), lots 0 et 1 : drapeau Config/Features.NewStart éteint, contrat Types/NewStart (listes, identifiants sauvegardés) ; lot 1 : drapeau éteint, chaque accesseur de Utilities/NewStartLayout rend les ANCIENNES valeurs ; drapeau forcé (SetTestOverride), positions, zones Lift, ligne fixe, fin de piste, plaques, décors décalés, vestige déplacé ; navette (ShuttleRules), skieurs de l'ouverture et client du café (WelcomeRules), skieurs équipés (VisitorRules.NeedsRentalAt), déclencheur de la cinématique (NewStartRules). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestKit = require(script.Parent.TestKit)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Features = require(Shared.Config.Features)
local Heritage = require(Shared.Config.Heritage)
local NewStartConfig = require(Shared.Config.NewStart)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local NewStart = require(Shared.Types.NewStart)
local LiftRules = require(Shared.Utilities.LiftRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local ShuttleRules = require(Shared.Utilities.ShuttleRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)

local Equal = TestKit.Equal
local Near = TestKit.Near
local Nil = TestKit.Nil
local True = TestKit.True

local S = World.StudsPerMeter
local SHUTTLE = NewStartConfig.Shuttle

local function join(list: { string }): string
	return table.concat(list, ",")
end

local function numbers(list: { number }): string
	local out = {}
	for _, n in list do
		table.insert(out, tostring(n))
	end
	return table.concat(out, ",")
end

-- Exécute `body` avec le drapeau forcé, puis rend TOUJOURS la règle normale (même en cas d'échec).
local function with(on: boolean, body: () -> ())
	NewStartLayout.SetTestOverride(on)
	local ok, err = pcall(body)
	NewStartLayout.SetTestOverride(nil)
	if not ok then
		error(err, 0)
	end
end

local function liftZonesStuds(): { any }
	local out = {}
	for _, zone in NewStartLayout.Zones() do
		if zone.kind == "Lift" then
			table.insert(out, NewStartLayout.ZoneStuds(zone, S))
		end
	end
	return out
end

return function(test: TestKit.TestFn)
	test("drapeau NewStart éteint (lot 1 branché derrière lui)", function()
		Equal(Features.NewStart, false, "Features.NewStart")
		Equal(NewStartLayout.IsOn(), false, "NewStartLayout.IsOn sans dérogation")
	end)

	test("listes du contrat", function()
		Equal(
			join(NewStart.StepOrder),
			"Arrive,OpenSlope,Welcome1,CafeRepair,Counter,Cinematic,LiftOpen",
			"ordre des étapes (Studio Director, 2026-12-11)"
		)
		Equal(join(NewStart.ArchLines), "Ads,Transport,Partners", "lignes de l'arche")
		Equal(join(NewStart.ShuttleSizes), "Minibus,Coach,RackTrain", "tailles de la navette (planche 224)")
		Equal(join(NewStart.HintStates), "Normal,Pulse,Grey", "états de la flèche (planche 225)")
		Equal(join(NewStart.GainKinds), "SkiersPerMinute,Beauty,Visitor", "effets « +N »")
		Equal(NewStart.ArchMaxVisibleLevel, 10, "10 niveaux visibles")
		Equal(NewStart.BadgeMax, 9, "pastille : 9 puis « 9+ »")
		True(table.isfrozen(NewStart) and table.isfrozen(NewStart.StepOrder), "contrat gelé")
	end)

	test("identifiants du contrat présents dans la Config (aucun nouvel identifiant sauvegardé)", function()
		local pads: { [string]: any } = {}
		for _, pad in EconomyProgression.Pads do
			pads[pad.id] = pad
		end
		for _, id in { "OpenSlope", "OpenTBar", "CafeCrepes", "RentalCabin", "HireTickets", "Notebook" } do
			True(pads[id] ~= nil, `plaque {id}`)
		end
		-- Les 10 niveaux de l'arche = Welcome1 à Welcome10, pastilles « Step » de WelcomeSign sur les 3 lignes.
		local perLine: { [string]: number } = {}
		for level = 1, NewStart.ArchMaxVisibleLevel do
			local pad = pads["Welcome" .. level]
			True(pad ~= nil, `plaque Welcome{level}`)
			if pad then
				Equal(pad.effect, "Step", `Welcome{level} : pastille`)
				Equal(pad.target, "WelcomeSign", `Welcome{level} : cible`)
				True(table.find(NewStart.ArchLines, pad.line) ~= nil, `Welcome{level} : ligne {pad.line}`)
				perLine[pad.line] = (perLine[pad.line] or 0) + 1
			end
		end
		local lines = EconomyProgression.Upgrades.WelcomeSign.lines
		Equal(#lines, 3, "WelcomeSign : 3 lignes")
		for _, line in lines do
			True(table.find(NewStart.ArchLines, line.id) ~= nil, `ligne {line.id}`)
			Equal(#line.steps, 20, `ligne {line.id} : 20 pastilles`)
		end
		Equal(
			(perLine.Ads or 0) + (perLine.Transport or 0) + (perLine.Partners or 0),
			10,
			"10 pastilles pour 10 niveaux"
		)
	end)

	-- ===== Lot 1 : drapeau éteint, rien ne change =====

	test("lot 1, drapeau éteint : anciennes valeurs partout", function()
		with(false, function()
			Equal(NewStartLayout.Spawn(), ValleyTemplate.Spawn, "apparition")
			Nil(NewStartLayout.SpawnLook(), "regard (celui de la carte)")
			True(NewStartLayout.Spots() == ValleyTemplate.Spots, "emplacements fixes = ValleyTemplate.Spots")
			Equal(NewStartLayout.VisitorEntrance(), ValleyTemplate.VisitorEntrance, "entrée des visiteurs")
			Equal(NewStartLayout.VisitorExit(), ValleyTemplate.VisitorExit, "sortie des visiteurs")
			True(NewStartLayout.Alleys() == ValleyTemplate.Alleys, "allées")
			Equal(NewStartLayout.AlleyHalfWidth("N1b"), ValleyTemplate.AlleyHalfWidth, "demi-largeur")
			True(NewStartLayout.GuideSlope() == ValleyTemplate.GuideSlope, "piste conseillée")
			True(NewStartLayout.Zones() == ValleyTemplate.Zones, "zones")
			Equal(#NewStartLayout.ExtraZones(), 0, "aucune zone ajoutée")
			local bottom, top = NewStartLayout.LiftLine()
			Nil(bottom, "pas de ligne fixe (bas)")
			Nil(top, "pas de ligne fixe (haut)")
			Equal(NewStartLayout.IsSpotDisabled("Rental_A"), false, "Rental_A gardé")
			True(NewStartLayout.HeritageSpec("Buvette") == Heritage.Specs.Buvette, "buvette d'Émile à sa place")
			local at, yaw = NewStartLayout.ShiftFixed(Vector2.new(17.2, -68.5))
			Equal(at, Vector2.new(17.2, -68.5), "décor fixe non décalé")
			Equal(yaw, 0, "décor fixe non tourné")
			Nil(NewStartLayout.PadAt("OpenSlope", nil), "plaque OpenSlope : règle de PadPlaces")
			Nil(NewStartLayout.PadAt("Welcome1", "WelcomeSign"), "plaque de l'arche : règle de PadPlaces")
			Equal(WelcomeRules.OpeningPad(false), "OpenTBar", "ouverture lancée par OpenTBar")
			Equal(numbers(WelcomeRules.OpeningSkiersFor(false)), "6,14,22,38", "skieurs de l'ouverture")
			Nil(WelcomeRules.PadSkiersFor("CafeCrepes", true, false, false), "aucun client envoyé par le café")
			Equal(numbers(WelcomeRules.PadSkiersFor("Welcome3", true, false, false) or {}), "8", "Welcome3 inchangé")
		end)
	end)

	-- ===== Lot 1 : drapeau allumé =====

	test("lot 1, drapeau allumé : positions de l'axe", function()
		with(true, function()
			local layout = NewStartConfig.Layout
			Equal(NewStartLayout.Spawn(), Vector2.new(20, -98), "apparition (20 ; -98)")
			local look = NewStartLayout.SpawnLook()
			True(look ~= nil and (look - Vector2.new(0, 1)).Magnitude < 1e-6, "regard vers +Z (la montagne)")
			local spots = NewStartLayout.Spots()
			Equal(spots.Counter.x, 20, "guichet x")
			Equal(spots.Counter.z, -38, "guichet z")
			Equal(spots.CounterMat.z, -34, "tapis z")
			Equal(spots.WelcomeSign.x, 20, "arche = panneau d'accueil (x)")
			Equal(spots.WelcomeSign.z, -82, "arche = panneau d'accueil (z)")
			True(spots.PadWork == ValleyTemplate.Spots.PadWork, "autres places fixes inchangées")
			Equal(NewStartLayout.VisitorEntrance(), Vector2.new(24, -114), "entrée = descente de la navette")
			Equal(NewStartLayout.VisitorExit(), Vector2.new(16, -114), "sortie = montée de la navette")
			Equal(#NewStartLayout.Alleys(), 11, "11 allées N1 à N4")
			Equal(NewStartLayout.AlleyHalfWidth("N1b"), 2.5, "sous l'arche : 2,5 m")
			Equal(NewStartLayout.AlleyHalfWidth("N2"), ValleyTemplate.AlleyHalfWidth, "ailleurs : largeur normale")
			Equal(NewStartLayout.IsSpotDisabled("Rental_A"), true, "Rental_A désactivé")
			Equal(NewStartLayout.IsSpotDisabled("Shop_3"), true, "Shop_3 désactivé")
			Equal(NewStartLayout.IsSpotDisabled("Cafe_1"), false, "autres emplacements gardés")
			-- Arbitrages du Studio Director (2026-12-11).
			Equal(layout.arch.footprint.size, Vector2.new(23 * S, 3 * S), "réserve de l'arche 23 × 3 m")
			Equal(layout.skiersPad, Vector2.new(5.9, -79), "plaque skieurs (5,9 ; -79)")
			Equal(layout.arch.passageMeters, 13, "passage libre de 13 m")
			-- Rien n'a bougé dans les Config d'origine (DEC-137 point 9).
			Equal(ValleyTemplate.Spots.Counter.z, -60, "ValleyTemplate : guichet d'origine")
			Equal(Heritage.Specs.Buvette.x, 60, "Heritage : buvette d'origine")
		end)
	end)

	test("lot 1, drapeau allumé : zones Lift, ligne fixe du téléski, fin de piste", function()
		with(true, function()
			local bottom, top = NewStartLayout.LiftLine()
			True(bottom ~= nil and top ~= nil, "ligne fixe")
			if bottom and top then
				Equal(bottom, Vector2.new(20, -16), "gare aval sur l'axe")
				Equal(top, Vector2.new(44, 300), "gare amont")
				True(LiftRules.LineInZone(liftZonesStuds(), bottom * S, top * S), "ligne dans les zones Lift (8 m)")
			end
			Equal(#NewStartLayout.ExtraZones(), 2, "2 zones Lift ajoutées")
			local guide = NewStartLayout.GuideSlope()
			Equal(guide[#guide], Vector2.new(4, 8), "fin de piste conseillée (4 ; 8)")
			Equal(guide[1], ValleyTemplate.GuideSlope[1], "haut de la piste inchangé")
			local studs = NewStartLayout.GuideSlopeStuds(S)
			Equal(studs[#studs], Vector2.new(4, 8) * S, "piste en studs")
		end)
		-- Anciennes zones : la ligne fixe n'y tient PAS (preuve que les zones ajoutées servent).
		with(false, function()
			local fixed = NewStartConfig.Layout.liftLine
			Equal(
				LiftRules.LineInZone(liftZonesStuds(), fixed.bottom * S, fixed.top * S),
				false,
				"ligne fixe hors des zones actuelles"
			)
		end)
	end)

	test("lot 1, drapeau allumé : plaques, décors décalés, vestige déplacé", function()
		with(true, function()
			Equal(NewStartLayout.PadAt("OpenSlope", nil), Vector2.new(20, -93), "OpenSlope devant l'apparition")
			Equal(NewStartLayout.PadAt("Welcome1", "WelcomeSign"), Vector2.new(5.9, -79), "plaque skieurs")
			Nil(NewStartLayout.PadAt("TBar1", "TBar"), "autres plaques : règle de PadPlaces")
			-- Décor de l'accueil : suit le guichet (+22 m en z, sans rotation).
			local at, yaw = NewStartLayout.ShiftFixed(Vector2.new(17.2, -68.5))
			Near(at.X, 17.2, 1e-6, "ACC01 x")
			Near(at.Y, -46.5, 1e-6, "ACC01 z (+22 m)")
			Equal(yaw, 0, "ACC01 non tourné")
			-- Décor du café : tourne d'un quart de tour autour du nouveau café.
			local cafeAt, cafeYaw = NewStartLayout.ShiftFixed(Vector2.new(60, -70))
			Equal(cafeAt, Vector2.new(47, -60), "centre du café déplacé")
			Near(cafeYaw, math.pi / 2, 1e-6, "café : cran 6")
			-- Loin de tout : inchangé.
			local far = NewStartLayout.ShiftFixed(Vector2.new(-100, 200))
			Equal(far, Vector2.new(-100, 200), "décor lointain inchangé")
			local buvette = NewStartLayout.HeritageSpec("Buvette")
			True(buvette ~= nil, "buvette d'Émile")
			if buvette then
				Equal(buvette.x, 47, "buvette x")
				Equal(buvette.z, -60, "buvette z")
				Equal(buvette.rotDeg, 90, "buvette tournée vers la place")
				True(table.isfrozen(buvette), "copie gelée")
			end
			True(NewStartLayout.HeritageSpec("OldStation") == Heritage.Specs.OldStation, "autres vestiges inchangés")
		end)
	end)

	test("lot 1 : navette (planche 224), affichage seulement", function()
		Equal(ShuttleRules.ArchLevel(nil, 10), 0, "aucune pastille")
		Equal(ShuttleRules.ArchLevel("Ads=3,Partners=1", 10), 4, "4 pastilles")
		Equal(ShuttleRules.ArchLevel("Ads=20,Transport=20,Partners=20", 10), 10, "plafond 10")
		Equal(ShuttleRules.StepFor(SHUTTLE, 0).size, "Minibus", "niveau 0 : minibus")
		Equal(ShuttleRules.StepFor(SHUTTLE, 3).size, "Minibus", "niveau 3 : minibus")
		Equal(ShuttleRules.StepFor(SHUTTLE, 4).size, "Coach", "niveau 4 : car")
		Equal(ShuttleRules.StepFor(SHUTTLE, 9).size, "RackTrain", "niveau 9 : train")
		Equal(ShuttleRules.TrackVisible(SHUTTLE, 8), false, "voie cachée au niveau 8")
		Equal(ShuttleRules.TrackVisible(SHUTTLE, 9), true, "voie visible au niveau 9")
		Equal(SHUTTLE.intervalSeconds, 45, "un passage toutes les 45 s")
		local drive = ShuttleRules.DriveSeconds(SHUTTLE)
		True(2 * drive + SHUTTLE.stopSeconds < SHUTTLE.intervalSeconds, "un passage tient dans l'intervalle")
		local phase, x = ShuttleRules.Pose(SHUTTLE, 20, 0)
		Equal(phase, "Arriving", "arrive")
		Near(x, 20 - SHUTTLE.approachMeters, 1e-6, "arrive par -X")
		phase, x = ShuttleRules.Pose(SHUTTLE, 20, drive + 1)
		Equal(phase, "Stopped", "arrêté au quai")
		Equal(x, 20, "au quai")
		phase = ShuttleRules.Pose(SHUTTLE, 20, drive + SHUTTLE.stopSeconds + 1)
		Equal(phase, "Leaving", "repart")
		phase = ShuttleRules.Pose(SHUTTLE, 20, SHUTTLE.intervalSeconds - 0.1)
		Equal(phase, "Away", "parti")
		local minibus = ShuttleRules.StepFor(SHUTTLE, 0)
		Equal(ShuttleRules.SkiersShown(SHUTTLE, minibus, 0), 0, "aucune arrivée : personne")
		Equal(ShuttleRules.SkiersShown(SHUTTLE, minibus, 0.5), 1, "au moins 1")
		Equal(ShuttleRules.SkiersShown(SHUTTLE, minibus, 4), 3, "4/min × 45 s = 3")
		Equal(ShuttleRules.SkiersShown(SHUTTLE, minibus, 60), minibus.seats, "plafond des places")
		Equal(ShuttleRules.SkiersShown(SHUTTLE, minibus, 0 / 0), 0, "NaN refusé")
	end)

	test("lot 1, drapeau allumé : économie (ouverture, client du café, skieurs équipés)", function()
		Equal(WelcomeRules.OpeningPad(true), "Welcome1", "ouverture lancée par Welcome1 (la navette)")
		Equal(numbers(WelcomeRules.OpeningSkiersFor(true)), "6,14,22,36", "4e skieur à 36 s")
		Equal(numbers(WelcomeRules.PadSkiersFor("CafeCrepes", true, false, true) or {}), "20", "client du café")
		Equal(numbers(WelcomeRules.PadSkiersFor("Welcome3", true, false, true) or {}), "8", "Welcome3 gardé")
		Nil(WelcomeRules.PadSkiersFor("CafeCrepes", true, true, true), "une seule fois")
		Nil(WelcomeRules.PadSkiersFor("CafeCrepes", false, false, true), "pendant l'accueil seulement")
		Equal(EconomyNewStart.EquippedBeforeRental, true, "Config : équipés avant la location")
		-- Arrivée n° 2 : « sans matériel » selon la règle 1 sur 2.
		local withoutGear = 0
		for n = 1, 4 do
			if VisitorRules.NeedsRental(n) then
				withoutGear = n
			end
		end
		True(withoutGear > 0, "la règle 1 sur 2 donne un client sans matériel")
		local noRental = { rentalLevel = 0, equippedBeforeRental = true } :: any
		local withRental = { rentalLevel = 1, equippedBeforeRental = true } :: any
		local oldEnv = { rentalLevel = 0 } :: any
		Equal(VisitorRules.NeedsRentalAt(withoutGear, noRental), false, "sans location : équipé")
		Equal(VisitorRules.NeedsRentalAt(withoutGear, withRental), true, "avec location : règle normale")
		Equal(VisitorRules.NeedsRentalAt(withoutGear, oldEnv), true, "drapeau éteint (champ nil) : règle normale")
	end)

	test("lot 1 : déclencheur de la cinématique (2e client après le café, 40 s, 2:10)", function()
		local base = {
			seen = false,
			awakening = true,
			cafeAt = 57,
			servedSinceCafe = 0,
			now = 60,
			playSeconds = 60,
		}
		local function due(changes: { [string]: any }): (boolean, string?)
			local input = table.clone(base) :: any
			for key, value in changes do
				input[key] = if value == "none" then nil else value
			end
			return NewStartRules.CinematicDue(input)
		end
		Equal(due({}), false, "café réparé, personne encaissé")
		Equal(due({ servedSinceCafe = 1, now = 67, playSeconds = 67 }), false, "1er client : pas encore")
		local ok, reason = due({ servedSinceCafe = 2, now = 81, playSeconds = 81 })
		Equal(ok, true, "2e client : cinématique")
		Equal(reason, "Served", "raison Served")
		ok, reason = due({ servedSinceCafe = 1, now = 97, playSeconds = 97 })
		Equal(ok, true, "40 s après le café")
		Equal(reason, "AfterCafe", "raison AfterCafe")
		ok, reason = due({ cafeAt = "none", playSeconds = 130 })
		Equal(ok, true, "2:10 sans café : garde-fou")
		Equal(reason, "Session", "raison Session")
		Equal(due({ cafeAt = "none", playSeconds = 129 }), false, "avant 2:10 sans café")
		Equal(due({ servedSinceCafe = 5, seen = true }), false, "déjà vue : jamais relancée")
		Equal(due({ servedSinceCafe = 5, awakening = false }), false, "début fini : rien")
		Equal(EconomyNewStart.Cinematic.ServedAfter, 2, "Config : 2e client")
		Equal(EconomyNewStart.Cinematic.LatestSecondsAfter, 40, "Config : 40 s")
		Equal(EconomyNewStart.Cinematic.LatestSessionSeconds, 130, "Config : 2:10")
	end)
end
