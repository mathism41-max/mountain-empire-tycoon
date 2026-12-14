--!strict
-- NewStart.spec : nouveau début (DEC-137, DEC-139, DEC-140), lots 0 et 1 : drapeau Config/Features.NewStart (allumé par défaut le 2026-12-11 ; base des tests : ancien début forcé par RunAll), contrat Types/NewStart (listes, identifiants sauvegardés) ; lot 1 : drapeau éteint, chaque accesseur de Utilities/NewStartLayout rend les ANCIENNES valeurs ; drapeau forcé (SetTestOverride), positions, zones Lift, ligne fixe, fin de piste, plaques, décors décalés, vestige déplacé ; navette (ShuttleRules), skieurs de l'ouverture et client du café (WelcomeRules), skieurs équipés (VisitorRules.NeedsRentalAt), déclencheur de la cinématique (NewStartRules) ; lot 2 : arche à niveaux (ArchRules), primes DEC-143 (NewStartEconomy), voie et modèles de la navette ; lot 11 : chalet dans l'arbre (NewStartLayout.TreeSpot, V1Rules : sites proposés, boîte InsideZone) ; lot 4 : parcours des plaques (NewStartProgression), téléski accordé, file d'avant l'ouverture (VisitorRules, liftClosed), Rental_N et Shop_N, HireFirst réservé, primes affichées ; DEC-162 : prix de pose (PadPrices) et coup de pouce de l'ouverture (NewStartRules.WelcomeBoost). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestKit = require(script.Parent.TestKit)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Buildings = require(Shared.Config.Buildings)
local Features = require(Shared.Config.Features)
local Heritage = require(Shared.Config.Heritage)
local NewStartConfig = require(Shared.Config.NewStart)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local NewStart = require(Shared.Types.NewStart)
local ArchRules = require(Shared.Utilities.ArchRules)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local HeritageBoltRules = require(Shared.Utilities.HeritageBoltRules)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local LiftRules = require(Shared.Utilities.LiftRules)
local NewStartEconomy = require(Shared.Utilities.NewStartEconomy)
local PadRules = require(Shared.Utilities.PadRules)
local V1Rules = require(Shared.Utilities.V1Rules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local ShuttleRules = require(Shared.Utilities.ShuttleRules)
local SpotRules = require(Shared.Utilities.SpotRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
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

-- Exécute `body` avec le drapeau forcé (nil : règle normale), puis rend TOUJOURS la dérogation précédente (même en cas
-- d'échec). Base de RunAll depuis le 2026-12-11 : ancien début forcé (false) ; les tests sans `with` le voient.
local function with(on: boolean?, body: () -> ())
	local previous = NewStartLayout.GetTestOverride()
	NewStartLayout.SetTestOverride(on)
	local ok, err = pcall(body)
	NewStartLayout.SetTestOverride(previous)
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
	-- 2026-12-11 (soir) : drapeau ALLUMÉ par défaut (test du créateur sur une partie neuve). Les tests de l'ancien début
	-- ci-dessous le voient éteint : RunAll force false comme base, `with` force true ou rend la règle normale.
	test("drapeau NewStart allumé par défaut (2026-12-11), dérogation de session en Studio", function()
		Equal(Features.NewStart, true, "Features.NewStart")
		with(nil, function()
			local session = ReplicatedStorage:GetAttribute(NewStartLayout.Attribute)
			if typeof(session) == "boolean" then
				-- MET_Debug « NewStart true|false » posé dans ce Play : il décide pour la session.
				Equal(NewStartLayout.IsOn(), session, "NewStartLayout.IsOn suit la dérogation de session")
			else
				Equal(NewStartLayout.IsOn(), true, "NewStartLayout.IsOn sans dérogation")
			end
		end)
		with(false, function()
			Equal(NewStartLayout.IsOn(), false, "dérogation de test : ancien début")
		end)
		with(true, function()
			Equal(NewStartLayout.IsOn(), true, "dérogation de test : nouveau début")
		end)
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
			-- DEC-165 : TBar1 EST une plaque au sol, placée par la règle de PadPlaces (devant la gare aval, TBarPad165.spec).
			Nil(
				NewStartLayout.PadAt("TBar1", "TBar"),
				"TBar1 et autres plaques : règle de PadPlaces (aucune place forcée)"
			)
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
		Equal(ShuttleRules.StepFor(SHUTTLE, 9).size, "Coach", "niveau 9 : toujours le car (plus de train, 2026-12-12)")
		Equal(ShuttleRules.TrackVisible(SHUTTLE, 8), false, "voie cachée au niveau 8")
		Equal(ShuttleRules.TrackVisible(SHUTTLE, 9), false, "voie cachée au niveau 9 : pas de train")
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
		local served = EconomyNewStart.Cinematic.ServedAfter -- 3 depuis DEC-163
		Equal(
			due({ servedSinceCafe = served - 1, now = 75, playSeconds = 75 }),
			false,
			"avant le dernier client : pas encore"
		)
		local ok, reason = due({ servedSinceCafe = served, now = 81, playSeconds = 81 })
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
		Equal(EconomyNewStart.Cinematic.ServedAfter, 3, "Config : 3e client (DEC-163)")
		Equal(EconomyNewStart.Cinematic.LatestSecondsAfter, 40, "Config : 40 s")
		Equal(EconomyNewStart.Cinematic.LatestSessionSeconds, 130, "Config : 2:10")
	end)
	-- ===== Lot 2 : arche à niveaux =====

	test("lot 2 : niveaux de l'arche = plaques Welcome1 à Welcome10 (ligne et rang de pastille)", function()
		local pads: { [string]: any } = {}
		for _, pad in EconomyProgression.Pads do
			pads[pad.id] = pad
		end
		local rank: { [string]: number } = {}
		for _, level in NewStartConfig.Arch.levels do
			local pad = pads[level.pad]
			True(pad ~= nil, `plaque {level.pad}`)
			if pad then
				rank[pad.line] = (rank[pad.line] or 0) + 1
				Equal(level.line, pad.line, `{level.pad} : ligne`)
				Equal(level.step, rank[pad.line], `{level.pad} : rang sur sa ligne`)
				Equal(level.pad, `Welcome{level.level}`, `niveau {level.level}`)
			end
		end
		Equal(#NewStartConfig.Arch.levels, 10, "10 niveaux")
		Equal(ArchRules.PlannedLights(), NewStartConfig.Arch.maxLights, "8 lumières prévues")
		Equal(#NewStartConfig.ArchLights, NewStartConfig.Arch.maxLights, "8 lumières posées au plus")
		local art = "0:Case9;1:PillarLanterns;2:Poster;3:Speaker,PotFirs;5:FamilySign;6:Garlands;7:StopShelter;"
			.. "8:LitSign;9:DecoratedFirs;10:PartnerFlags,NightGlow"
		Equal(join(ArchRules.LayerMismatches(ArchRules.ParseLayersAttribute(art))), "", "MET_Layers de l'Art = Config")
		Equal(
			join(ArchRules.LayerMismatches(ArchRules.ParseLayersAttribute("0:Case9;1:Poster"))) ~= "",
			true,
			"écart signalé"
		)
		Equal(join(NewStartConfig.ArchGroundPads), "Welcome1", "seule Welcome1 reste au sol (DEC-141)")
	end)

	test("lot 2 : couches visibles, panneau famille, suggestions (ArchRules)", function()
		local lines = ArchRules.ParseSteps("Ads=3,Partners=1")
		Equal(lines.Ads, 3, "Ads lu")
		Equal(lines.Partners, 1, "Partners lu")
		Equal(next(ArchRules.ParseSteps(42)), nil, "pas une chaîne : rien")
		Equal(ArchRules.ParseSteps("Ads=99").Ads, 20, "borné à 20")
		local none = ArchRules.Layers({})
		Equal(none.Case9, true, "base toujours là")
		Equal(none.PillarLanterns, nil, "lanternes éteintes au départ")
		local three = ArchRules.Layers({ Ads = 3 })
		True(three.PillarLanterns and three.Poster and three.Speaker and three.PotFirs, "niveaux 1 à 3")
		Equal(three.FamilySign, nil, "pas de panneau famille")
		Equal(ArchRules.FamilySignShown({ Ads = 5 }), false, "Partners 0 : collision coupée")
		Equal(ArchRules.FamilySignShown({ Partners = 1 }), true, "Partners 1 : panneau solide")
		Equal(ArchRules.VisibleLevel({ Ads = 4, Transport = 4, Partners = 2 }), 10, "niveau 10")
		Equal(ArchRules.VisibleLevel({ Ads = 20, Transport = 20 }), 10, "plafond 10")
		local full = ArchRules.State({ Ads = 4, Transport = 4, Partners = 2 })
		Equal(full.shuttle, "Coach", "car au niveau 10 (plus de train devant l'arche, 2026-12-12)")
		Nil(full.nextPad, "plus rien à suggérer")
		Equal(ArchRules.State({}).nextPad, "Welcome1", "1re plaque")
		Equal(ArchRules.State({ Ads = 1 }).nextPad, "Welcome2", "puis la 1re suggestion")
		Equal(ArchRules.IsHintPad("Welcome1", true), false, "Welcome1 : plaque au sol")
		Equal(ArchRules.IsHintPad("Welcome2", true), true, "Welcome2 : suggestion")
		Equal(ArchRules.IsHintPad("Welcome10", true), true, "Welcome10 : suggestion")
		Equal(ArchRules.IsHintPad("Welcome2", false), false, "drapeau éteint : plaque au sol")
		Equal(ArchRules.IsHintPad("Notebook", true), false, "autre plaque")
		Equal(ArchRules.IsHintPad(nil, true), false, "pas un identifiant")
		Equal(ArchRules.HintState(600, 599), "Grey", "pas assez : gris")
		Equal(ArchRules.HintState(600, 600), "Pulse", "assez : pulse")
		local prefix = NewStartConfig.ArchModel.partPrefix
		local all = ArchRules.AllLayers()
		Equal(ArchRules.PartLayer(prefix .. "PotFirs_Fir", prefix, all), "PotFirs", "pièce de couche")
		Equal(ArchRules.PartLayer(prefix .. "PartnerFlags_Fabric", prefix, all), "PartnerFlags", "drapeaux")
		Nil(ArchRules.PartLayer(NewStartConfig.ArchModel.glassPart, prefix, all), "vitre : pas une couche")
		Nil(ArchRules.PartLayer("MET_Other_PotFirs_Fir", prefix, all), "autre modèle")
	end)

	test("lot 2 : modèles importés de la navette et de la voie (chemins de MET_Assets)", function()
		for _, step in SHUTTLE.steps do
			Equal(string.sub(step.asset, 1, 8), "Shuttle/", `{step.size} : dossier Shuttle`)
		end
		Equal(NewStartConfig.Track.piece, "Place/MET_Place_RackTrack_7", "tronçon")
		Equal(NewStartConfig.Track.buffer, "Place/MET_Place_RackTrack_End", "heurtoir")
		Near(SHUTTLE.laneZ, -118.2, 1e-9, "axe de la voie = repère Stop du quai")
		local length = (SHUTTLE.trackTo - SHUTTLE.trackFrom).Magnitude
		Equal(math.floor(length / NewStartConfig.Track.pieceMeters + 0.5), 10, "10 tronçons de 7 m")
		local ids: { string } = {}
		for _, decor in NewStartConfig.PlaceDecor do
			table.insert(ids, decor.id)
			True(string.find(decor.asset, "Buvette", 1, true) == nil, "la buvette est un achat, pas un décor")
		end
		Equal(join(ids), "Shelter,BigTree,Campfire", "décor fixe de la place (quai pavé retiré le 2026-12-12)")
	end)

	test("lot 2 : primes DEC-143 (NewStartEconomy), drapeau éteint puis allumé", function()
		Nil(NewStartEconomy.Objective("BuildCafe", false), "éteint : Config/Economy")
		Nil(NewStartEconomy.Objective("HireFirst", false), "éteint : pas d'embauche primée")
		Nil(NewStartEconomy.BuvettePrice(false), "éteint : prix du catalogue")
		local cafe = NewStartEconomy.Objective("BuildCafe", true)
		True(cafe ~= nil, "café remplacé")
		Equal(if cafe then cafe.reward else nil, EconomyNewStart.Objectives.BuildCafe, "café 1 500 €")
		local hire = NewStartEconomy.Objective("HireFirst", true)
		Equal(if hire then hire.reward else nil, EconomyNewStart.Objectives.HireFirst, "HireFirst 2 500 €")
		Equal(if hire then hire.condition else nil, "StaffHired", "condition")
		Nil(NewStartEconomy.Objective("TraceSlope", true), "prime inchangée : Config/Economy")
		Equal(
			NewStartEconomy.BuvettePrice(true),
			EconomyNewStart.PadPrices.MulledWineStand,
			`buvette {EconomyNewStart.PadPrices.MulledWineStand} € (Config)`
		)
		local oldCafe = EconomyRules.GetObjective("BuildCafe")
		Equal(
			EconomyNewStart.Objectives.BuildCafe + EconomyNewStart.Objectives.HireFirst,
			if oldCafe then oldCafe.reward else -1,
			"total des primes inchangé (NOUVEAU_DEBUT_ECONOMIE §4)"
		)
		-- Paiement : la prime versée est celle du nouveau début ; une seule fois par sauvegarde.
		local override = function(id: unknown)
			return NewStartEconomy.Objective(id, true)
		end
		local completed: { [string]: number } = {}
		local paid = 0
		local function pay(spec: any): boolean
			paid += spec.reward
			return true
		end
		local ok = EconomyRules.CompleteObjective(completed, "HireFirst", 100, pay, override)
		Equal(ok, true, "HireFirst réussi")
		Equal(paid, EconomyNewStart.Objectives.HireFirst, "2 500 € versés")
		local again, refusal = EconomyRules.CompleteObjective(completed, "HireFirst", 101, pay, override)
		Equal(again, false, "pas deux fois")
		Equal(refusal, "AlreadyCompleted", "refus")
		local _, unknown = EconomyRules.CompleteObjective({}, "HireFirst", 100, pay)
		Equal(unknown, "Unknown", "sans le nouveau début : objectif inconnu")
		paid = 0
		EconomyRules.CompleteObjective({}, "BuildCafe", 100, pay, override)
		Equal(paid, EconomyNewStart.Objectives.BuildCafe, "café : 1 500 €")
		Equal(#Economy.Objectives > 0, true, "Config/Economy intacte")
	end)

	-- ===== Lot 11 : chalet dans l'arbre =====

	test("lot 11 : emplacements du chalet dans l'arbre (drapeau éteint puis allumé)", function()
		with(false, function()
			Nil(NewStartLayout.TreeSpot("Treehouse_A"), "éteint : emplacement d'aujourd'hui")
			Nil(NewStartLayout.TreeOffered(), "éteint : tous les sites")
		end)
		with(true, function()
			local spm = ValleyTemplate.SpotStudsPerMeter
			for _, site in NewStartConfig.TreeChalet.sites do
				local spot = NewStartLayout.TreeSpot(site.id)
				local base = ValleyTemplate.Emplacements[site.id]
				True(spot ~= nil and base ~= nil, `{site.id} déplacé`)
				if spot and base then
					Equal(spot.x, site.x, `{site.id} : x`)
					Equal(spot.z, site.z, `{site.id} : z`)
					Equal(spot.rot, site.rot, `{site.id} : cran`)
					Equal(spot.size, Vector2.new(47, 47), `{site.id} : emprise 47 × 47`)
					local center = Vector2.new(spot.x, spot.z)
					local grow = (47 - base.size.Y) / 2 / spm
					local before = (base.plaque - Vector2.new(base.x, base.z)).Magnitude
					Near((spot.plaque - center).Magnitude, before + grow, 1e-3, `{site.id} : plaque au même retrait`)
					-- Plaque devant le chalet : 15,5 à 23,5 studs du tronc (fiche d'import).
					local studs = (spot.plaque - center).Magnitude * spm
					True(studs >= 15.5 and studs <= 23.5, `{site.id} : plaque à {studs} studs du tronc`)
				end
			end
			local a = NewStartLayout.TreeSpot("Treehouse_A")
			True(a ~= nil and a.plaque.X > a.x, "A (cran 18) : façade +X")
			local c = NewStartLayout.TreeSpot("Treehouse_C")
			True(c ~= nil and c.plaque.X < c.x, "C (cran 6) : façade -X")
			Equal(numbers(NewStartLayout.TreeOffered() or {}), "1,3", "A et C proposés, B en réserve")
			Equal((NewStartLayout.TreeSite(3) :: any).model, "B", "Treehouse_C = exemplaire B")
		end)
	end)

	test("lot 11 : site en réserve refusé, boîte « dans le chalet » (V1Rules)", function()
		local looks = {
			Treehouse = { sites = 3, previewShare = 0, offered = { 1, 3 } },
			AltBar = { sites = 3, previewShare = 0.5 },
		}
		local school = V1Rules.WithPlate(V1Rules.WithPlate(V1Rules.WithPlate(0, "School1"), "School2"), "School3")
		local rich = { skiersWelcomed = 10_000, chairlift = false, cents = 1_000_000_000 }
		local visible = V1Rules.Visible(school, rich :: any, looks)
		local ids: { string } = {}
		for _, entry in visible do
			if entry.building == "Treehouse" then
				table.insert(ids, entry.padId)
			end
		end
		Equal(join(ids), "V1_Treehouse1_A,V1_Treehouse1_C", "B non proposé")
		local _, why = V1Rules.CheckBuy(school, "V1_Treehouse1_B", rich :: any, looks)
		Equal(why, "Invalid", "B refusé (requête forgée)")
		local ok = V1Rules.CheckBuy(school, "V1_Treehouse1_C", rich :: any, looks)
		Equal(ok, true, "C accepté")
		-- Un profil qui a déjà choisi B le garde (étape 2 sur son site).
		local onB = V1Rules.WithSite(V1Rules.WithPlate(school, "Treehouse1"), "Treehouse", 2)
		local okB = V1Rules.CheckBuy(onB, "V1_Treehouse2_B", rich :: any, looks)
		Equal(okB, true, "site B déjà retenu : étape 2 permise")
		local size = Vector3.new(17.8, 7.4, 5.8)
		Equal(V1Rules.InCabinBox(Vector3.zero, size, 1.5), true, "centre")
		Equal(V1Rules.InCabinBox(Vector3.new(10, 0, 0), size, 1.5), true, "bord + marge")
		Equal(V1Rules.InCabinBox(Vector3.new(11, 0, 0), size, 1.5), false, "dehors")
		Equal(V1Rules.InCabinBox(Vector3.new(0, -6, 0), size, 1.5), false, "au pied de l'arbre")
	end)

	-- ===== Relecture QA du 2026-12-11 (docs/reports/qa-nouveau-debut-lots1-2-2026-12-11.md) =====

	-- QA-NS-01 : pas de prime à la pastille de Léa d'un ancien profil (embauchée avant cette session).
	test("QA lots 1-2 : HireFirst seulement pour une 1re embauche de la session", function()
		local base = { awakening = true, hiredNow = true, hiredAtLoad = false, completed = false, cafeOldRate = false }
		local function due(changes: { [string]: any }): boolean
			local input = table.clone(base) :: any
			for key, value in changes do
				input[key] = if value == "none" then nil else value
			end
			return NewStartRules.HireFirstDue(input)
		end
		Equal(due({}), true, "1re embauche pendant le Réveil : prime")
		Equal(due({ hiredAtLoad = true }), false, "Léa embauchée au chargement : pastille sans prime")
		Equal(due({ hiredAtLoad = "none" }), false, "relevé du chargement inconnu : refus prudent")
		Equal(due({ hiredNow = false }), false, "personne d'embauché")
		Equal(due({ awakening = false }), false, "Réveil fini")
		Equal(due({ completed = true }), false, "une seule fois par sauvegarde")
		Equal(due({ cafeOldRate = true }), false, "lot 4 : café payé 4 000 € : pas de +2 500 €")
		Equal(due({ cafeOldRate = "none" }), true, "repère absent (appel d'avant le lot 4) : règle des lots 1-2")
	end)

	test("QA lots 1-2 : clients de Welcome3 achetée par la fiche (syncDonePads, pas syncHiredPads)", function()
		local before = { OpenSlope = 1, OpenTBar = 1, RentalCabin = 1, Welcome1 = 1, Welcome2 = 1 }
		local onboarding = { phase = "Awakening", pads = before } :: any
		-- Pastille Ads 3 achetée par la fiche de l'arche : MarkDonePads inscrit Welcome3 (rang 3 sur Ads).
		local done = PadRules.MarkDonePads(onboarding, function(spec: any): number?
			if spec.target == "WelcomeSign" and spec.line == "Ads" then
				return 3
			end
			return nil
		end, 100)
		True(done ~= nil and done.Welcome3 ~= nil, "Welcome3 marquée faite")
		Equal(join(ArchRules.NewHintPads(before, done or {}, true)), "Welcome3", "allumé : clients envoyés")
		Equal(join(ArchRules.NewHintPads(before, done or {}, false)), "", "éteint : rien (comme aujourd'hui)")
		Equal(join(ArchRules.NewHintPads(done or {}, done or {}, true)), "", "déjà inscrite : rien de plus")
		-- Ce que voyait l'ancien emplacement (syncHiredPads) : seulement des plaques Hire, jamais une plaque Hint.
		local hired = PadRules.MarkHiredPads(onboarding, function(post: string): boolean
			return post == "Tickets"
		end, 100)
		True(hired ~= nil and hired.HireTickets ~= nil, "HireTickets marquée par l'embauche")
		Equal(join(ArchRules.NewHintPads(before, hired or {}, true)), "", "syncHiredPads ne voit aucune plaque Hint")
		Equal(numbers(WelcomeRules.PadSkiersFor("Welcome3", true, false, true) or {}), "8", "1 client à 8 s")
	end)

	test("QA lots 1-2 : drapeau éteint, l'ancienne cabane garde le cylindre (InsideBoxSize)", function()
		local oldCabin = Vector3.new(8.9, 7.3, 6.9) -- attribut InsideSize de l'ancienne cabane (treehouse_2)
		Nil(V1Rules.InsideBoxSize(false, oldCabin), "éteint : cylindre d'aujourd'hui (QA-NS-03)")
		Equal(V1Rules.InsideBoxSize(true, oldCabin), oldCabin, "allumé : boîte du modèle")
		Nil(V1Rules.InsideBoxSize(true, Vector3.zero), "taille nulle refusée")
		Nil(V1Rules.InsideBoxSize(true, Vector3.new(0 / 0, 1, 1)), "NaN refusé")
		Nil(V1Rules.InsideBoxSize(true, "8,7,6"), "pas un Vector3")
	end)

	-- ===== Lot 4 : téléski accordé, ordre des plaques, Rental_N, buvette, HireFirst réservé, primes affichées =====

	test("lot 4 : parcours des plaques (NewStartProgression), drapeau éteint puis allumé", function()
		True(
			rawequal(NewStartProgression.Config(false), EconomyProgression),
			"éteint : Config d'aujourd'hui (même table)"
		)
		local cfg = NewStartProgression.Config(true)
		local ids: { string } = {}
		local count: { [string]: number } = {}
		for _, spec in cfg.Pads do
			table.insert(ids, spec.id)
			count[spec.id] = (count[spec.id] or 0) + 1
		end
		Equal(
			table.concat(ids, ",", 1, 5),
			"OpenSlope,Welcome1,CafeCrepes,OpenTBar,RentalCabin",
			"téléski juste après le café (EconomyNewStart.BeforeLift)"
		)
		Equal(#cfg.Pads, #EconomyProgression.Pads + 1, "toutes les plaques + la buvette")
		for _, spec in EconomyProgression.Pads do
			Equal(count[spec.id], 1, `{spec.id} une seule fois`)
		end
		-- Ordre conseillé : chaque identifiant de EconomyNewStart.Order à son rang.
		local at: { [string]: number } = {}
		for index, id in ids do
			at[id] = index
		end
		local previous = 0
		for _, id in EconomyNewStart.Order do
			True(at[id] ~= nil and at[id] > previous, `{id} dans l'ordre`)
			previous = at[id] or previous
		end
		-- Rang des pastilles sur leur ligne inchangé (identifiants sauvegardés, MarkDonePads).
		for _, spec in cfg.Pads do
			if spec.id ~= NewStartProgression.BuvettePad then
				local old = PadRules.Spec(spec.id)
				Equal(PadRules.Rank(spec, cfg), if old then PadRules.Rank(old) else -1, `rang de {spec.id}`)
			end
		end
		-- Location sur Rental_N ; plus rien sur Rental_A.
		for _, spec in cfg.Pads do
			True(spec.spot ~= "Rental_A", `{spec.id} : pas sur Rental_A`)
		end
		local rental = PadRules.Spec("RentalCabin", cfg)
		Equal(if rental then rental.spot else nil, "Rental_N", "location sur Rental_N")
		-- Buvette : plaque simple, MulledWineStand sur Shop_N, prix de EconomyNewStart.PadPrices.MulledWineStand.
		local buvette = NewStartProgression.Spec("Buvette", true)
		True(buvette ~= nil, "plaque Buvette")
		if buvette then
			Equal(buvette.price, EconomyNewStart.PadPrices.MulledWineStand, `{buvette.price} € (Config)`)
			Equal(buvette.price, NewStartEconomy.BuvettePrice(true), "même prix que NewStartEconomy")
			Equal(buvette.effect, "Build", "pose")
			Equal(buvette.target, "MulledWineStand", "genre")
			Equal(buvette.spot, "Shop_N", "emplacement")
			Equal(buvette.lane, "Work", "voie des chantiers")
			True(PadRules.Rank(buvette, cfg) == nil, "pas une pastille")
		end
		Nil(NewStartProgression.Spec("Buvette", false), "éteint : pas de plaque Buvette")
		-- Garage et dameuse : après le carnet (coupés du Réveil).
		for _, id in EconomyNewStart.AfterNotebook do
			local spec = PadRules.Spec(id, cfg)
			True(spec ~= nil and PadRules.IsDisabled(spec, cfg), `{id} coupé du Réveil`)
		end
		True(table.isfrozen(cfg) and table.isfrozen(cfg.Pads), "gelée")
	end)

	test("lot 4 : téléski accordé (jamais une plaque) et plaques d'avant le téléski", function()
		local cfg = NewStartProgression.Config(true)
		local pads: { [string]: number } = { OpenSlope = 1, Welcome1 = 1, CafeCrepes = 1 }
		local onboarding = { phase = "Awakening", pads = pads } :: any
		local work = PadRules.Visible(onboarding, cfg).Work
		Equal(if work then work.id else nil, "OpenTBar", "après le café : le téléski bloque la voie")
		True(NewStartProgression.IsGrantPad("OpenTBar", true), "OpenTBar accordé")
		Equal(NewStartProgression.IsGrantPad("OpenTBar", false), false, "éteint : plaque d'aujourd'hui")
		Equal(NewStartProgression.Placeable("OpenTBar", pads, true), false, "jamais au sol")
		Equal(NewStartProgression.Placeable("RentalCabin", pads, true), false, "location : après le téléski")
		Equal(NewStartProgression.Placeable("CafeCrepes", {}, true), true, "café : avant le téléski")
		Equal(NewStartProgression.Placeable("Welcome1", {}, true), true, "Welcome1 : avant le téléski")
		Equal(NewStartProgression.Placeable("RentalCabin", { OpenTBar = 1 }, true), true, "après le téléski")
		Equal(NewStartProgression.Placeable("OpenTBar", {}, false), true, "éteint : tout comme aujourd'hui")
		Equal(NewStartProgression.Placeable("RentalCabin", {}, false), true, "éteint")
		pads.OpenTBar = 2
		local following = PadRules.Visible(onboarding, cfg).Work
		Equal(if following then following.id else nil, "RentalCabin", "téléski accordé : la location suit")
		-- Décision d'accorder.
		local base =
			{ on = true, awakening = true, granted = false, heritageSeen = true, acked = true, fallbackDue = false }
		local function due(changes: { [string]: any }): boolean
			local input = table.clone(base) :: any
			for key, value in changes do
				input[key] = value
			end
			return NewStartProgression.LiftGrantDue(input)
		end
		Equal(due({}), true, "fin de la cinématique (accusé)")
		Equal(due({ acked = false }), false, "cinématique en cours")
		Equal(due({ acked = false, fallbackDue = true }), true, "délai de secours ou vue avant cette session")
		Equal(due({ heritageSeen = false, fallbackDue = true }), false, "jamais avant « L'héritage »")
		Equal(due({ granted = true }), false, "une seule fois")
		Equal(due({ awakening = false }), false, "Réveil fini")
		Equal(due({ on = false }), false, "drapeau éteint")
		True(NewStartProgression.GrantFallbackSeconds >= 60, "délai de secours plus long que la cinématique (44 s)")
	end)

	test("lot 4 : avant le téléski, la station accueille et la file attend à la gare (VisitorRules)", function()
		local Stages = VisitorTypes.Stages
		local closed = VisitorRules.EmptyEnv()
		closed.open = false
		Equal(VisitorRules.CanRun(closed), false, "sans liftClosed : station fermée comme aujourd'hui")
		closed.liftClosed = true
		closed.counter = {
			arrivalsPerMinute = 0,
			staffPerMinute = 600,
			patienceSeconds = 0,
			pauseAt = nil,
			spendMultiplier = 1,
			rentalPrice = 300,
		} :: any
		True(VisitorRules.CanRun(closed), "liftClosed : la station tourne")
		local state = VisitorRules.NewState(50, 0)
		Equal(VisitorRules.ChooseLine(state, closed), "TBar", "servi au guichet : file du téléski")
		for id = 1, 3 do
			local visitor = {
				id = id,
				stage = Stages.LiftQueue,
				timer = 0,
				duration = 0,
				needsRental = false,
				lapsLeft = 2,
				wait = 0,
				satExtra = 0,
				noCafe = false,
			} :: any
			table.insert(state.visitors, visitor)
			table.insert(state.liftQueue, visitor)
		end
		local report = VisitorRules.NewReport()
		for _ = 1, 60 do
			VisitorRules.Step(state, closed, report)
		end
		Equal(#state.liftQueue, 3, "personne ne monte ni ne repart")
		Equal(state.liftQueue[1].wait, 0, "attente de l'ouverture : aucun malus")
		local open = VisitorRules.EmptyEnv()
		open.open = true
		open.liftLevel = 1
		open.liftLengthMeters = 290
		open.slopeLengthMeters = 315.8
		open.rentalLevel = 1
		open.counter = closed.counter
		VisitorRules.Step(state, open, report)
		Equal(#state.liftQueue, 2, "téléski accordé : les skieurs qui attendaient montent")
	end)

	test("lot 4 : emplacements Rental_N et Shop_N, modèle de la buvette, décors de la location", function()
		Nil(NewStartLayout.Emplacement("Rental_N"), "éteint : gabarit seul")
		Nil(NewStartLayout.Emplacement("Shop_N"), "éteint")
		True(rawequal(NewStartLayout.EmplacementList(), ValleyTemplate.EmplacementList), "éteint : même liste")
		Nil(NewStartLayout.SpotModel("Shop_N", "MulledWineStand"), "éteint : modèle du genre")
		Equal(NewStartLayout.ShiftFixed(Vector2.new(-13, -49)), Vector2.new(-13, -49), "éteint : décor en place")
		with(true, function()
			local rental = NewStartLayout.Emplacement("Rental_N")
			True(rental ~= nil, "Rental_N")
			if rental then
				Equal(rental.family, "Rental", "famille")
				Equal(Vector2.new(rental.x, rental.z), Vector2.new(36, -36), "(36 ; −36)")
				Equal(rental.rot, 0, "cran 0")
				Equal(rental.size, Vector2.new(32, 26), "32 × 26 studs")
			end
			local shop = NewStartLayout.Emplacement("Shop_N")
			True(shop ~= nil, "Shop_N")
			if shop then
				Equal(shop.family, "Shop", "famille")
				Equal(Vector2.new(shop.x, shop.z), Vector2.new(-7, -60), "(−7 ; −60)")
				Equal(shop.rot, 18, "cran 18 (façade vers la place)")
				-- Test PS5 du 2026-12-14 : plaque d'achat de la buvette DEVANT la façade (côté place, +X), hors de
				-- l'emprise ; la sortie des avatars au-delà de la plaque.
				Equal(NewStartLayout.WorkPlateStuds, PadRules.Side.Work, "dalle de chantier")
				local spm = ValleyTemplate.SpotStudsPerMeter
				local facadeX = shop.x + shop.size.Y / 2 / spm
				local plateHalf = PadRules.Side.Work / 2 / spm
				True(shop.plaque.X - plateHalf > facadeX, `plaque hors de l'emprise (bord {shop.plaque.X - plateHalf})`)
				Near(shop.plaque.Y, shop.z, 1e-6, "plaque dans l'axe de la buvette")
				True(shop.exit.X > shop.plaque.X + plateHalf, "sortie au-delà de la plaque")
			end
			Equal(#NewStartLayout.EmplacementList(), #ValleyTemplate.EmplacementList + 2, "2 emplacements ajoutés")
			True(NewStartLayout.Emplacement("Shop_1") == ValleyTemplate.Emplacements.Shop_1, "gabarit gardé")
			Equal(
				NewStartLayout.SpotModel("Shop_N", "MulledWineStand"),
				"Place/MET_Place_Buvette_A",
				"buvette : modèle de l'Art"
			)
			Nil(NewStartLayout.SpotModel("Shop_N", "PhotoSpot"), "autre genre : modèle du genre")
			Nil(NewStartLayout.SpotModel("Rental_N", "Rental"), "location : modèle du genre")
			local moved = NewStartLayout.ShiftFixed(Vector2.new(-13, -49))
			Near((moved - Vector2.new(28, -40)).Magnitude, 0, 1e-6, "SER08 suit Rental_N")
		end)
	end)

	test("lot 4 : HireFirst réservé aux nouveaux départs, primes affichées", function()
		Equal(NewStartEconomy.MarkerAfter("BuildCafe", true), NewStartEconomy.CafeMarkerId, "repère avec le café")
		Nil(NewStartEconomy.MarkerAfter("BuildCafe", false), "éteint : aucun repère")
		Nil(NewStartEconomy.MarkerAfter("TraceSlope", true), "autre objectif : aucun repère")
		Equal(NewStartEconomy.CafePaidOldRate({}), false, "café pas encore payé")
		Equal(NewStartEconomy.CafePaidOldRate({ BuildCafe = 1 }), true, "café payé 4 000 € (ancien début)")
		Equal(NewStartEconomy.CafePaidOldRate({ BuildCafe = 1, NewStartCafe = 1 }), false, "café payé 1 500 €")
		Nil(EconomyRules.GetObjective(NewStartEconomy.CafeMarkerId), "repère : jamais un objectif de la Config")
		Equal(EconomyRules.CompletedCount({ BuildCafe = 1, NewStartCafe = 1 }), 1, "repère jamais compté")
		Equal(EconomyRules.CompletedList({ BuildCafe = 1, NewStartCafe = 1 }), "BuildCafe", "repère jamais affiché")
		local oldCafe = EconomyRules.GetObjective("BuildCafe")
		local shownOff = NewStartEconomy.DisplayObjective("BuildCafe", false)
		Equal(if shownOff then shownOff.reward else nil, if oldCafe then oldCafe.reward else -1, "éteint : 4 000 €")
		local shownOn = NewStartEconomy.DisplayObjective("BuildCafe", true)
		Equal(if shownOn then shownOn.reward else nil, EconomyNewStart.Objectives.BuildCafe, "allumé : 1 500 €")
		local slope = NewStartEconomy.DisplayObjective("TraceSlope", true)
		True(slope ~= nil and slope == EconomyRules.GetObjective("TraceSlope"), "prime inchangée : Config")
		Nil(NewStartEconomy.DisplayObjective("HireFirst", false), "éteint : pas de HireFirst")
		Nil(NewStartEconomy.DisplayObjective("Nope", true), "inconnu")
		Nil(NewStartEconomy.DisplayObjective(42, true), "pas une chaîne")
		-- Ligne d'objectif (attribut HireFirstGoal).
		local base =
			{ completed = false, awakening = true, hiredAtLoad = false, cafeOldRate = false, leaPadCurrent = true }
		local function goal(changes: { [string]: any }): string
			local input = table.clone(base) :: any
			for key, value in changes do
				input[key] = if value == "none" then nil else value
			end
			return NewStartRules.HireFirstGoal(input)
		end
		Equal(goal({}), "Open", "plaque de Léa courante : objectif affiché")
		Equal(goal({ completed = true }), "Done", "réussi")
		Equal(goal({ leaPadCurrent = false }), "", "pas encore")
		Equal(goal({ cafeOldRate = true }), "", "ancien profil : jamais affiché")
		Equal(goal({ hiredAtLoad = true }), "", "déjà une employée au chargement")
		Equal(goal({ hiredAtLoad = "none" }), "", "relevé inconnu")
		Equal(goal({ awakening = false }), "", "Réveil fini")
	end)

	-- ===== Play du 2026-12-11 (profil d'essai) : bloqué au café =====

	-- Guichet d'avant le téléski et d'avant Léa : personne n'encaisse tout seul, patience infinie, pause à 12.
	local function beforeLiftEnv(): any
		local env = VisitorRules.EmptyEnv()
		env.open = false -- StationOpen = false : aucune remontée en service
		env.liftClosed = true
		env.counter = {
			arrivalsPerMinute = 0,
			staffPerMinute = 0,
			patienceSeconds = 0,
			pauseAt = 12,
			spendMultiplier = 1,
			rentalPrice = 300,
		} :: any
		return env
	end

	local function walker(id: number): any
		return {
			id = id,
			stage = VisitorTypes.Stages.WalkIn,
			timer = 1,
			duration = 1,
			needsRental = false,
			lapsLeft = 2,
			wait = 0,
			satExtra = 0,
			noCafe = false,
			counterWait = 0,
		}
	end

	test("Play 2026-12-11 : le café (CafeCrepes) s'achète avant le téléski, station fermée", function()
		local cfg = NewStartProgression.Config(true)
		local pads: { [string]: number } = { OpenSlope = 1, Welcome1 = 1 }
		local onboarding = { phase = "Awakening", pads = pads } :: any
		local work = PadRules.Visible(onboarding, cfg).Work
		Equal(if work then work.id else nil, "CafeCrepes", "PadsVisible = CafeCrepes")
		local ok, refusal = PadRules.CanBuy("CafeCrepes", onboarding, 0, cfg)
		True(ok, `PadRules.CanBuy : {tostring(refusal)}`)
		True(NewStartProgression.Placeable("CafeCrepes", pads, true), "plaque d'avant le téléski")
		-- Cause du blocage : la réparation pose un Cafe (requiresOpen) et la station est fermée avant le téléski.
		True(Buildings.Specs.Cafe.requiresOpen, "le café du catalogue attend l'ouverture")
		local zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }
		local context = { zones = { zone }, buildings = {}, stationOpen = false } :: any
		local refused, why = ConstructionRules.CheckPlacement(context, "Cafe", 0, -60, 0)
		Equal(refused, false, "pose libre, station fermée : refusée comme avant")
		Equal(why, "Locked", "pose libre : Locked")
		context.fromPad = true
		local placed, padWhy = ConstructionRules.CheckPlacement(context, "Cafe", 0, -60, 0)
		True(placed, `bouton au sol, station fermée : {tostring(padWhy)}`)
		-- Même règle pour les emplacements (location, buvette : SpotRules), bouton au sol seulement.
		local spot = {
			buildings = {},
			phase = "Awakening",
			stationOpen = false,
			stars = 0,
			balance = 1_000_000,
			fromPad = true,
		} :: any
		local spotOk, spotWhy = SpotRules.CheckBuild(spot, "MulledWineStand", "Shop_1")
		True(spotOk, `emplacement par bouton, station fermée : {tostring(spotWhy)}`)
		spot.fromPad = nil
		spot.phase = "FreeBuild"
		local _, freeWhy = SpotRules.CheckBuild(spot, "MulledWineStand", "Shop_1")
		Equal(freeWhy, "Locked", "construction libre, station fermée : Locked comme avant")
	end)

	test("Play 2026-12-11 : avant le téléski, le client attend au guichet et paie quand on l'encaisse", function()
		local env = beforeLiftEnv()
		True(VisitorRules.CanRun(env), "la station tourne sans téléski")
		local state = VisitorRules.NewState(50, 0)
		for id = 1, 2 do
			table.insert(state.visitors, walker(id))
		end
		local report = VisitorRules.NewReport()
		for _ = 1, 30 do
			VisitorRules.Step(state, env, report)
		end
		Equal(#state.ticketQueue, 2, "les 2 clients attendent au guichet (avant Léa : personne ne sert seul)")
		Equal(report.earned, 0, "rien d'encaissé (crédité) sans le joueur")
		local price = VisitorRules.TicketPrice(env, false)
		Equal(VisitorRules.IncomePerMinute(state), 2 * price, "DEC-162 : les 2 clients au guichet comptent déjà")
		Equal(#state.visitors, 2, "patience infinie avant Léa : personne ne repart")
		local paid = VisitorRules.ServeTicket(state, env, report)
		Equal(paid, VisitorRules.TicketPrice(env, false), "encaissé au prix du forfait")
		True((paid or 0) > 0, "le client paie")
		Equal(#state.liftQueue, 1, "servi : il attend à la gare du téléski")
		True(VisitorRules.IncomePerMinute(state) > 0, "le revenu par minute bouge")
		True(VisitorRules.ServeTicket(state, env, report) ~= nil, "2e client encaissé")
		Equal(VisitorRules.ServeTicket(state, env, report), nil, "file vide : rien")
		Equal(VisitorRules.IncomePerMinute(state), 2 * price, "DEC-162 : encaisser ne compte pas une 2e fois")
	end)

	-- Play du 2026-12-12 : « +X €/min » restait à 0 avec 9 skieurs, tant que le joueur n'encaissait pas à la main.
	test(
		"DEC-162 : des clients paient au guichet sans encaissement -> gains par minute > 0, comptés une fois",
		function()
			local env = beforeLiftEnv()
			env.counter.arrivalsPerMinute = 6 -- un achat fait venir des clients (navette, accueil)
			local state = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			for _ = 1, 90 do
				VisitorRules.Step(state, env, report)
			end
			True(#state.ticketQueue > 0, "des clients attendent au guichet")
			Equal(report.earned, 0, "personne n'a encaissé : rien de crédité")
			local price = VisitorRules.TicketPrice(env, false)
			local before = VisitorRules.IncomePerMinute(state)
			True(before > 0, `gains par minute > 0 sans encaissement (lu : {before})`)
			Equal(before % price, 0, "multiple du forfait (clients équipés)")
			-- Encaissé à la main : la valeur ne bouge pas (déjà comptée à l'arrivée au guichet).
			local paid = VisitorRules.ServeTicket(state, env, report)
			Equal(paid, price, "le 1er client paie le forfait")
			Equal(VisitorRules.IncomePerMinute(state), before, "pas de double compte à l'encaissement")

			-- Employé qui encaisse : même total que les arrivées, une seule fois.
			local staffed = beforeLiftEnv()
			staffed.counter.staffPerMinute = 600
			local crew = VisitorRules.NewState(50, 0)
			for id = 1, 3 do
				table.insert(crew.visitors, walker(id))
			end
			local crewReport = VisitorRules.NewReport()
			for _ = 1, 5 do
				VisitorRules.Step(crew, staffed, crewReport)
			end
			Equal(crewReport.earned, 3 * price, "les 3 clients crédités par l'employé")
			Equal(VisitorRules.IncomePerMinute(crew), 3 * price, "comptés une seule fois")

			-- Reparti sans payer (patience) : il ne compte plus.
			local impatient = beforeLiftEnv()
			impatient.counter.patienceSeconds = 10
			local gone = VisitorRules.NewState(50, 0)
			table.insert(gone.visitors, walker(1))
			local goneReport = VisitorRules.NewReport()
			VisitorRules.Step(gone, impatient, goneReport)
			Equal(VisitorRules.IncomePerMinute(gone), price, "compté à l'arrivée au guichet")
			for _ = 1, 15 do
				VisitorRules.Step(gone, impatient, goneReport)
			end
			Equal(goneReport.counterLeft, 1, "il est reparti sans payer")
			Equal(VisitorRules.IncomePerMinute(gone), 0, "argent jamais payé retiré des gains")
		end
	)

	test(
		"DEC-145 : café acheté, clients encaissés -> AUCUNE cinématique (ancien déclencheur gardé, coupé)",
		function()
			Equal(EconomyNewStart.Cinematic.ServedAfter, 3, "3e client (DEC-163)")
			local env = beforeLiftEnv()
			env.cafeLevel = 1
			local state = VisitorRules.NewState(50, 0)
			for id = 1, 4 do
				table.insert(state.visitors, walker(id))
			end
			local report = VisitorRules.NewReport()
			for _ = 1, 5 do
				VisitorRules.Step(state, env, report)
			end
			-- Comptage de NewStartService : un encaissement ne compte qu'APRÈS le café (cafeAt).
			local input =
				{ seen = false, awakening = true, cafeAt = nil, servedSinceCafe = 0, now = 70, playSeconds = 70 }
			True(VisitorRules.ServeTicket(state, env, report) ~= nil, "client avant le café")
			Equal((NewStartRules.CinematicDue(input :: any)), false, "avant le café : pas de cinématique")
			input.cafeAt = 70 -- CafeCrepes acheté (achetable depuis ce correctif)
			for served = 1, EconomyNewStart.Cinematic.ServedAfter do
				True(VisitorRules.ServeTicket(state, env, report) ~= nil, `client {served} après le café`)
				input.servedSinceCafe = served
				input.now += 3
				input.playSeconds += 3
			end
			local due, reason = NewStartRules.CinematicDue(input :: any)
			True(due, "règle gardée : 3e client après le café")
			Equal(reason, "Served", "raison Served")
			-- DEC-145 : le service passe par ClientTrigger : les clients ne lancent plus rien (ni 2e client, ni 40 s, ni 2:10).
			Equal(NewStartRules.CinematicTrigger, "Bolt", "déclencheur : réparation du téléski")
			Equal((NewStartRules.ClientTrigger(input :: any)), false, "2e client : rien")
			input.servedSinceCafe = 9
			input.now = 70 + 120
			input.playSeconds = 600
			Equal((NewStartRules.ClientTrigger(input :: any)), false, "40 s après le café, 2:10 de jeu : rien")
		end
	)

	test("DEC-145 : réparation du téléski (R2) après le café -> cinématique -> téléski accordé", function()
		local pads: { [string]: number } = { OpenSlope = 1, Welcome1 = 1 }
		local base = { on = true, awakening = true, pads = pads, heritageSeen = false }
		local function pending(changes: { [string]: any }): boolean
			local input = table.clone(base) :: any
			for key, value in changes do
				input[key] = if value == "none" then nil else value
			end
			return NewStartProgression.BoltPending(input)
		end
		Equal(NewStartProgression.BoltAfterPad, "CafeCrepes", "proposée après le café")
		Equal(pending({}), false, "avant le café : pas de réparation")
		pads.CafeCrepes = 2
		True(pending({}), "café acheté : grand bouton à la gare aval")
		Equal(pending({ on = false }), false, "drapeau éteint : règle de la plaque TBar6")
		Equal(pending({ awakening = false }), false, "Réveil fini")
		Equal(pending({ pads = "none" }), false, "sans plaques")
		-- Réparation faite : « Heritage » vu (écrit par le serveur avant l'ordre de la cinématique).
		Equal(pending({ heritageSeen = true }), false, "réparée : plus proposée")
		-- Fin de la cinématique : accusé du client (finie, passée, désactivée) -> téléski accordé.
		local grant = { on = true, awakening = true, granted = false, heritageSeen = true, acked = false }
		local function due(acked: boolean, fallback: boolean): boolean
			local input = table.clone(grant) :: any
			input.acked = acked
			input.fallbackDue = fallback
			return NewStartProgression.LiftGrantDue(input)
		end
		Equal(NewStartProgression.GrantFallbackEnabled, false, "secours de 90 s coupé")
		local cinematicRunning =
			NewStartProgression.FallbackDue({ seenAtLoad = false, fired = true, cineAt = 10, now = 30 })
		Equal(due(false, cinematicRunning), false, "cinématique en cours : pas encore")
		local late = NewStartProgression.FallbackDue({ seenAtLoad = false, fired = true, cineAt = 10, now = 400 })
		Equal(late, false, "plus de secours après 90 s (accusé attendu)")
		True(due(true, late), "fin de la cinématique : téléski accordé")
		-- Repli « cinématiques désactivées » : le serveur pose l'accusé lui-même à la réparation.
		True(due(true, false), "cinématiques désactivées : accordé tout de suite")
		-- Départ pendant la cinématique : vue et sauvegardée, accordé au chargement suivant (aucun ordre cette session).
		True(NewStartProgression.FallbackDue({ seenAtLoad = true, fired = false, now = 5 }), "session suivante")
		Equal(
			NewStartProgression.FallbackDue({ seenAtLoad = false, fired = false, now = 5 }),
			false,
			"jamais avant la réparation"
		)
		pads.OpenTBar = 3
		Equal(pending({}), false, "téléski accordé : plus de réparation")
		local work =
			PadRules.Visible({ phase = "Awakening", pads = pads } :: any, NewStartProgression.Config(true)).Work
		Equal(if work then work.id else nil, "RentalCabin", "la location suit")
	end)

	test("Play 2026-12-11 : RepairLift -> téléski accordé à la FIN de la cinématique, jamais avant", function()
		-- Séquence du journal : chargement (« Heritage » pas vu) -> boulon serré (« Heritage » vu, sauvegarde, lanternes)
		-- -> ordre de la cinématique (Repaired : fired, cineAt) -> accusé de fin du client. Chaque seconde, NewStartService
		-- calcule LiftGrantDue avec l'état COURANT : seul l'accusé doit accorder le téléski.
		local seenAtLoad = false
		local session = { fired = false, cineAt = nil :: number?, acked = false }
		local function grantNow(heritageSeen: boolean, now: number): boolean
			return NewStartProgression.LiftGrantDue({
				on = true,
				awakening = true,
				granted = false,
				heritageSeen = heritageSeen,
				acked = session.acked,
				fallbackDue = NewStartProgression.FallbackDue({
					seenAtLoad = seenAtLoad,
					fired = session.fired,
					cineAt = session.cineAt,
					now = now,
				}),
			})
		end
		Equal(grantNow(false, 100), false, "avant le boulon")
		-- Boulon serré à 100 s : « Heritage » vu tout de suite ; l'ordre part ~2,3 s plus tard (sauvegarde, lanternes).
		for _, now in { 100.3, 101, 102 } do
			Equal(
				grantNow(true, now),
				false,
				`{now} s : « vu » mais ordre pas encore parti -> PAS de téléski (le bug)`
			)
		end
		session.fired, session.cineAt = true, 102.3 -- HeritageCinematic.Repaired
		for _, now in { 103, 130, 146, 400 } do
			Equal(grantNow(true, now), false, `{now} s : cinématique en cours ou accusé attendu -> pas de téléski`)
		end
		session.acked = true -- CinematicSeen « Heritage » (finie, passée, ou désactivée côté client)
		True(grantNow(true, 147), "accusé de fin : téléski accordé")
		-- Repli Paramètres : le serveur pose l'accusé lui-même à Repaired (cinématiques désactivées).
		session.acked = false
		Equal(grantNow(true, 103), false, "sans repli : rien")
		session.acked = true
		True(grantNow(true, 103), "cinématiques désactivées : accordé dès l'ordre")
		-- Chargement suivant (départ pendant la cinématique) : vue au chargement, aucun ordre cette session.
		seenAtLoad = true
		session = { fired = false, cineAt = nil, acked = false }
		True(grantNow(true, 5), "session suivante : accordé au chargement")
	end)

	test(
		"DEC-145 : bouton de la réparation à la gare aval de la ligne fixe (avant que le téléski existe)",
		function()
			with(false, function()
				Nil(NewStartLayout.LiftBottomStuds(S), "éteint : gare du téléski de Steve (modèle)")
			end)
			with(true, function()
				local bottom = NewStartLayout.LiftBottomStuds(S)
				local line = NewStartLayout.LiftLine()
				True(bottom ~= nil and line ~= nil, "ligne fixe")
				if bottom and line then
					Equal(bottom, line * S, "gare aval en studs")
					local reach = HeritageBoltRules.Tuning.ButtonDistance
					True(HeritageLiftRules.InBoltReach(bottom + Vector2.new(reach, 0), bottom, reach), "au bouton")
					Equal(
						HeritageLiftRules.InBoltReach(bottom + Vector2.new(reach + 40, 0), bottom, reach),
						false,
						"loin : refusé par le serveur"
					)
				end
			end)
		end
	)

	-- DEC-162 (NOUVEAU_DEBUT_ECONOMIE §12.3, §12.6 point 3) : tout PadPrices appliqué par identifiant de plaque.
	test("DEC-162 : prix de pose du nouveau départ (PadPrices) et maintien de 0,5 s au-delà de 5 000 €", function()
		local priced: { [string]: boolean } = {}
		for key, price in EconomyNewStart.PadPrices :: any do
			local id = if key == NewStartProgression.BuvetteKind then NewStartProgression.BuvettePad else key
			priced[id] = true
			local spec = NewStartProgression.Spec(id, true)
			True(spec ~= nil, `{id} : plaque du nouveau début`)
			if spec then
				Equal(spec.price, price, `{id} : prix de PadPrices ({price} €)`)
				Equal(spec.holdSeconds, if price > 5_000 then 0.5 else 0, `{id} : maintien recalculé`)
			end
			local old = PadRules.Spec(id)
			local off = NewStartProgression.Spec(id, false)
			if old then
				Equal(if off then off.price else nil, old.price, `{id} : drapeau éteint, prix de la Config`)
				Equal(if off then off.holdSeconds else nil, old.holdSeconds, `{id} : drapeau éteint, maintien`)
			else
				Nil(off, `{id} : drapeau éteint, pas de plaque`)
			end
		end
		-- Aucune autre plaque ne change de prix (arche, pastilles de ligne : DEC-137 point 4).
		for _, spec in NewStartProgression.Config(true).Pads do
			local old = PadRules.Spec(spec.id)
			if not priced[spec.id] and old then
				Equal(spec.price, old.price, `{spec.id} : prix inchangé`)
			end
		end
	end)

	-- Accélération du 2026-12-12 soir (créateur : « ×2 après le carnet ») : facteur permanent de dépense.
	test(
		"SpendFactor : ×2 allumé, 1 éteint, hors de [1, 2] refusé ; garde earnRate hors budget des passes",
		function()
			Equal(EconomyNewStart.SpendFactor, 2, "Config : ×2 validé par le créateur pour le soir du 12/12")
			Equal(NewStartRules.SpendFactor(true), 2, "drapeau NewStart allumé : ×2")
			Equal(NewStartRules.SpendFactor(false), 1, "drapeau éteint : 1")
			Equal(NewStartRules.SpendFactor(true, 1.5), 1.5, "valeur dans [1, 2] : lue telle quelle")
			Equal(NewStartRules.SpendFactor(true, 1), 1, "borne basse 1 acceptée")
			Equal(NewStartRules.SpendFactor(true, 2.0001), 1, "au-dessus de 2 : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, 3), 1, "×3 : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, 0.5), 1, "sous 1 : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, 0), 1, "0 : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, -2), 1, "négatif : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, 0 / 0), 1, "NaN : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, math.huge), 1, "infini : refusé (1)")
			Equal(NewStartRules.SpendFactor(true, "2" :: any), 1, "chaîne : refusée (1)")
			Equal(NewStartRules.SpendFactor(false, 2), 1, "drapeau éteint, valeur valide : 1")
			Equal(NewStartRules.SpendFactor(nil :: any), 1, "drapeau inconnu : 1")

			-- Garde earnRate : le facteur entre à part (newStartFactor), en produit, hors de la borne des passes.
			local function input(permanent: number?, newStart: number?, renown: number?): any
				return {
					level = 5,
					treeShare = 0,
					spendMultiplier = 1,
					night = false,
					rush = false,
					bus = false,
					renownFactor = renown,
					permanentFactor = permanent,
					newStartFactor = newStart,
				}
			end
			Equal(EconomyRules.NewStartSpendFactor(input(nil, nil)), 1, "absent : 1 (formule d'avant)")
			Equal(EconomyRules.NewStartSpendFactor(input(nil, 2)), 2)
			Equal(EconomyRules.NewStartSpendFactor(input(nil, 0 / 0)), 1, "NaN : 1")
			Equal(EconomyRules.NewStartSpendFactor(input(nil, 9)), 2, "borné à 2")
			Equal(
				EconomyRules.EarnRateThresholdCents(input(nil, 1)),
				EconomyRules.EarnRateThresholdCents(input(nil, nil)),
				"facteur 1 : seuil inchangé"
			)
			for _, curve in { 0, 3 } do
				local renown: number? = if curve == 0 then nil else curve -- 0 : formule d'avant ; 3 : courbe B
				local passes = 2.2 -- radio × pass ×2 : budget des passes plein
				local plain = EconomyRules.EarnRateThresholdCents(input(passes, 1, renown))
				local doubled = EconomyRules.EarnRateThresholdCents(input(passes, 2, renown))
				local clamped = EconomyRules.EarnRateThresholdCents(input(passes * 2, 1, renown))
				Equal(
					clamped,
					plain,
					`×2 passé dans permanentFactor : écrêté au budget des passes (courbe {curve})`
				)
				True(
					doubled > plain * 1.5,
					`pass ×2 + SpendFactor ×2 : seuil relevé hors du budget (courbe {curve})`
				)
			end
		end
	)

	-- DEC-162 (§12.1, §12.6 points 1 et 2) : coup de pouce de l'ouverture lu au niveau de l'arche.
	-- Accélération du 2026-12-12 soir : WelcomeBoost à plat (1,0) ; le ×2 du départ vient de SpendFactor (test suivant).
	test("DEC-162 : coup de pouce × SpendFactor >= 2 au départ, jamais en hausse, 1 au carnet et éteint", function()
		local boosts = EconomyNewStart.WelcomeBoost
		-- Forme du jeu : le panneau d'accueil est une installation fixe (pastilles sous la clé « WelcomeSign », aucun
		-- bâtiment) ; la ligne d'apparence « Look » rangée sous la même clé ne compte pas dans le niveau de l'arche.
		local function profile(level: number?, phase: string?): any
			return {
				onboarding = if phase then { phase = phase, pads = {} } else nil,
				station = { buildings = {}, lifts = {} },
				upgrades = { WelcomeSign = { Ads = level, Look = 2 } },
			}
		end
		local start = NewStartRules.WelcomeBoostOf(profile(nil, "Awakening"), true)
		Equal(start, boosts[1], "départ : WelcomeBoost[1]")
		Equal(NewStartRules.ArchLevel(profile(3, "Awakening")), 3, "installation fixe lue, ligne Look exclue")
		Equal(
			NewStartRules.ArchLevel({
				station = { buildings = {} },
				upgrades = { WelcomeSign = { Ads = 2, Partners = 1 } },
			}),
			3,
			"lignes de l'arche additionnées (Welcome1 à Welcome10 sur plusieurs lignes)"
		)
		True(start * NewStartRules.SpendFactor(true) >= 2 - 1e-9, "×2 au départ : coup de pouce × SpendFactor")
		local previous = start
		for level = 1, 12 do
			local factor = NewStartRules.WelcomeBoostOf(profile(level, "Awakening"), true)
			Equal(factor, boosts[math.min(level, 10) + 1], `arche {level} : WelcomeBoost[min(niveau, 10) + 1]`)
			True(factor <= previous, `arche {level} : jamais en hausse ({factor} <= {previous})`)
			True(factor >= 1, `arche {level} : jamais sous 1`)
			previous = factor
		end
		True(
			NewStartRules.WelcomeBoostOf(profile(2, "Awakening"), true) <= start,
			"jamais en hausse à l'achat des panneaux"
		)
		Equal(NewStartRules.WelcomeBoostOf(profile(10, "Awakening"), true), 1, "arche 10 : ×1")
		Equal(NewStartRules.WelcomeBoostOf(profile(0, "FreeBuild"), true), 1, "carnet acheté : 1")
		Equal(NewStartRules.WelcomeBoostOf(profile(0, "Awakening"), false), 1, "drapeau éteint : 1")
		Equal(NewStartRules.WelcomeBoostOf(profile(0, nil), true), 1, "sans onboarding (ancien profil) : 1")
		Equal(NewStartRules.WelcomeBoostOf(nil, true), 1, "profil absent : 1")
		Equal(NewStartRules.WelcomeBoost({ on = true, notebook = false, archLevel = 0 / 0 }), 1, "niveau NaN : 1")
		Equal(NewStartRules.WelcomeBoost({ on = true, notebook = false, archLevel = -3 }), boosts[1], "niveau < 0 : 0")

		-- Recette « Customer » seulement : par le multiplicateur des clients (counter.spendMultiplier = max(Fête,
		-- boosts, coup de pouce)), donc le forfait payé ET les gains par minute (comptés à l'arrivée au guichet).
		local function incomeWith(multiplier: number): (number, number)
			local env = beforeLiftEnv()
			env.counter.spendMultiplier = multiplier
			local state = VisitorRules.NewState(50, 0)
			for id = 1, 2 do
				table.insert(state.visitors, walker(id))
			end
			local report = VisitorRules.NewReport()
			for _ = 1, 30 do
				VisitorRules.Step(state, env, report)
			end
			return VisitorRules.IncomePerMinute(state), VisitorRules.TicketPrice(env, false)
		end
		local plain, plainPrice = incomeWith(1)
		local boosted, boostedPrice = incomeWith(math.max(1, start))
		Equal(boostedPrice, math.floor(plainPrice * start + 0.5), "forfait × coup de pouce")
		Equal(boosted, 2 * boostedPrice, "€/min : les 2 clients au guichet au prix × coup de pouce")
		Near(boosted, plain * start, 2, "€/min ×2 au départ")

		-- Garde earnRate : le coup de pouce compte comme le boost actif (seuil relevé), sinon un joueur normal la déclenche.
		local base = { level = 1, treeShare = 0, night = false, rush = false, bus = false }
		local function threshold(spend: number): number
			local input = table.clone(base) :: any
			input.spendMultiplier = spend
			return EconomyRules.EarnRateThresholdCents(input)
		end
		True(threshold(start) >= threshold(1), "garde earnRate : seuil relevé par le coup de pouce (égal à ×1)")

		-- Jamais sur les primes : les primes du nouveau début restent celles de la Config (le facteur n'est lu que par
		-- BoostService pour la dépense des clients ; ObjectiveService verse Config/EconomyNewStart.Objectives).
		for id, reward in EconomyNewStart.Objectives :: any do
			local objective = NewStartEconomy.Objective(id, true) or EconomyRules.GetObjective(id)
			True(objective ~= nil, `{id} : prime connue`)
			if objective and NewStartEconomy.Objective(id, true) then
				Equal(objective.reward, reward, `{id} : prime de la Config, sans coup de pouce`)
			end
		end
	end)
end
