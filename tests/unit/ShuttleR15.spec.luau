--!strict
-- ShuttleR15.spec : test PS5 du créateur (2026-12-12 midi, DEC-165). 1. Passagers de la navette du nouveau début en vrais personnages R15 (Utilities/ShuttleRules.PassengerLooks, PassengerStagger, PassengerStep ; Config/NewStart.Shuttle). 2. Arrêt sans quai pavé (créateur, 2026-12-12 : l'abri seul, Config/NewStart.PlaceDecor). 3. Jamais de petit train devant l'arche (Config/NewStart.Shuttle.steps, ShuttleRules.TrackVisible). Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NewStart = require(Shared.Config.NewStart)
local R15Rules = require(Shared.Utilities.R15Rules)
local ShuttleRules = require(Shared.Utilities.ShuttleRules)

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local CFG = NewStart.Shuttle

return function(test: TestKit.TestFn)
	test("navette R15 : apparence du k-ième passager = celle du k-ième visiteur à venir", function()
		local looks = ShuttleRules.PassengerLooks(41, 3, 12)
		Equal(#looks, 3, "un regard par passager")
		Equal(looks[1], R15Rules.AppearanceOf(42, 12), "1er passager = visiteur 42 (le prochain)")
		Equal(looks[2], R15Rules.AppearanceOf(43, 12), "2e passager = visiteur 43")
		Equal(looks[3], R15Rules.AppearanceOf(44, 12), "3e passager = visiteur 44")
		for _, look in looks do
			True(look >= 1 and look <= 12, "gabarit de la foule (1..r15Count)")
		end
	end)

	test("navette R15 : identifiants qui bouclent comme VisitorRules (65535 puis 1)", function()
		Equal(ShuttleRules.MaxVisitorId, 65535, "même plafond que VisitorRules (2 octets)")
		local looks = ShuttleRules.PassengerLooks(65534, 3, 7)
		Equal(looks[1], R15Rules.AppearanceOf(65535, 7), "65535")
		Equal(looks[2], R15Rules.AppearanceOf(1, 7), "puis 1")
		Equal(looks[3], R15Rules.AppearanceOf(2, 7), "puis 2")
		local none = ShuttleRules.PassengerLooks(0, 2, 5)
		Equal(none[1], R15Rules.AppearanceOf(1, 5), "aucun visiteur connu : à partir de 1")
	end)

	test("navette R15 : sans gabarit ou sans passager, liste vide (repli de l'appelant)", function()
		Equal(#ShuttleRules.PassengerLooks(10, 4, 0), 0, "aucun gabarit R15")
		Equal(#ShuttleRules.PassengerLooks(10, 0, 8), 0, "aucun passager")
		Equal(#ShuttleRules.PassengerLooks(0 / 0, 2, 8), 2, "identifiant invalide : repli sur 1, 2")
		Equal(#ShuttleRules.PassengerLooks(10, 0 / 0, 8), 0, "nombre invalide")
	end)

	test("navette R15 : réglages (budget, tout tient dans l'arrêt)", function()
		True(CFG.passengersMax >= 1 and CFG.passengersMax <= 8, "8 personnages au plus, comme les cars")
		True(
			CFG.passengerWalkSeconds + CFG.passengerFadeSeconds < CFG.stopSeconds,
			"un passager a fini avant le départ"
		)
		for _, step in CFG.steps do
			True(step.seats >= 1, `places du {step.size}`)
		end
	end)

	test("navette R15 : écart resserré pour que le dernier passager ait fini avant le départ", function()
		Equal(ShuttleRules.PassengerStagger(CFG, 1), 0, "un seul passager")
		Equal(ShuttleRules.PassengerStagger(CFG, 0), 0, "aucun")
		for count = 2, 16 do
			local stagger = ShuttleRules.PassengerStagger(CFG, count)
			True(stagger >= 0 and stagger <= CFG.passengerStaggerSeconds + 1e-9, `écart borné ({count})`)
			local lastEnd = (count - 1) * stagger + CFG.passengerWalkSeconds + CFG.passengerFadeSeconds
			True(lastEnd <= CFG.stopSeconds + 1e-6, `{count} passagers : le dernier a fini avant le départ`)
			local _, _, finished = ShuttleRules.PassengerStep(CFG, count, count, CFG.stopSeconds)
			True(finished, `{count} passagers : fini à la fin de l'arrêt`)
		end
	end)

	test("navette R15 : sortie en fondu, marche, effacement à la descente", function()
		local walk, fade = CFG.passengerWalkSeconds, CFG.passengerFadeSeconds
		local p, alpha, finished = ShuttleRules.PassengerStep(CFG, 1, 3, 0)
		Equal(p, 0, "à la porte")
		Near(alpha, 1, 1e-9, "encore invisible à la porte")
		True(not finished, "pas fini")
		p, alpha = ShuttleRules.PassengerStep(CFG, 1, 3, walk / 2)
		Near(p :: number, 0.5, 1e-9, "à mi-chemin")
		Equal(alpha, 0, "bien visible en marchant")
		p, alpha, finished = ShuttleRules.PassengerStep(CFG, 1, 3, walk + fade / 2)
		Equal(p, 1, "arrivé à la descente")
		Near(alpha, 0.5, 1e-9, "s'efface : le visiteur prend le relais")
		True(not finished, "fondu en cours")
		_, alpha, finished = ShuttleRules.PassengerStep(CFG, 1, 3, walk + fade + 0.01)
		True(finished, "fini : détruit")
		Equal(alpha, 1, "invisible")
		local wait, hidden, done = ShuttleRules.PassengerStep(CFG, 3, 3, 0.1)
		Nil(wait, "3e passager encore dans le véhicule")
		Equal(hidden, 1, "invisible dans le véhicule")
		True(not done, "pas fini")
		local bad, badAlpha, badDone = ShuttleRules.PassengerStep(CFG, 1, 3, 0 / 0)
		Nil(bad, "temps invalide : reste dans le véhicule")
		Equal(badAlpha, 1, "invisible")
		True(not badDone, "pas fini")
	end)

	test("arrêt sans quai : le quai pavé n'est plus posé, l'abri seul, sur la neige et à niveau", function()
		local shelter = nil
		for _, decor in NewStart.PlaceDecor do
			True(
				string.find(decor.asset, "ShuttleQuay", 1, true) == nil,
				`{decor.id} : pas le quai pavé (trottoir, bordure, bande jaune, bornes)`
			)
			True(decor.id ~= "Quay", "aucune entrée Quay")
			Nil(decor.hiddenParts, `{decor.id} : rien de caché`)
			if decor.id == "Shelter" then
				shelter = decor
			end
		end
		True(shelter ~= nil, "l'abri reste (arrêt de la navette)")
		if shelter == nil then
			return
		end
		Nil(shelter.onMarker, "posé au sol, pas sur le repère d'un quai disparu")
		Equal(shelter.asset, "Place/MET_Place_ShuttleShelter_A", "modèle de l'abri")
		Near(shelter.at.X, 8, 1e-9, "ancien repère Shelter du quai (x)")
		Near(shelter.at.Y, -115, 1e-9, "ancien repère Shelter du quai (z)")
		Equal(shelter.rot, 0, "façade vers la voie, comme avant")
		-- Les passagers descendent toujours au même endroit : l'entrée des visiteurs, à côté de l'abri.
		local dropOff = NewStart.Layout.shuttleStop.dropOff
		True((dropOff - shelter.at).Magnitude <= 20, "descente à côté de l'abri (20 m au plus)")
	end)

	-- Créateur (2026-12-12, après la navette en Play) : plus de petit train devant l'arche ; le seul train est celui
	-- d'en bas (Config/Village.Train, dans la vallée).
	test("jamais de train devant l'arche : aucun palier ni modèle de train, pas de rails", function()
		local coach = ShuttleRules.StepFor(CFG, 4)
		Equal(coach.size, "Coach", "le car dès le niveau 4")
		for _, step in CFG.steps do
			True(step.size ~= "RackTrain", `palier {step.fromLevel} : pas un train`)
			True(string.find(step.asset, "Train", 1, true) == nil, `palier {step.fromLevel} : modèle {step.asset}`)
			for _, path in step.fallback or {} do
				True(string.find(path, "Train", 1, true) == nil, `palier {step.fromLevel} : repli {path}`)
			end
		end
		for level = 0, 10 do
			True(ShuttleRules.StepFor(CFG, level).size ~= "RackTrain", `niveau {level} : pas de train`)
			Equal(ShuttleRules.TrackVisible(CFG, level), false, `niveau {level} : pas de rails`)
		end
		Equal(NewStart.Arch.shuttle, CFG.steps, "l'arche lit les mêmes paliers")
		-- Même débit que le train : le palier 9 garde 16 places, même nombre de passagers montrés et même rythme.
		local top = ShuttleRules.StepFor(CFG, 9)
		Equal(top.size, "Coach", "le palier du train garde le car")
		Equal(top.seats, 16, "16 places, comme le petit train")
		Equal(ShuttleRules.SkiersShown(CFG, top, 60), 16, "60/min × 45 s : 16 montrés au plus, comme avant")
		Equal(ShuttleRules.SkiersShown(CFG, ShuttleRules.StepFor(CFG, 8), 60), 12, "niveaux 4 à 8 : 12, inchangé")
		Equal(CFG.intervalSeconds, 45, "un passage toutes les 45 s, inchangé")
	end)
end
