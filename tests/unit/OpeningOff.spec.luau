--!strict
-- OpeningOff.spec : ouverture du premier lancement retirée (décision du créateur du 2026-12-10) : interrupteur
-- Config/Cinematics.OpeningEnabled et règle pure CinematicRules.ChooseArrival (premier lancement -> version
-- « désactivée », retours et réglage du joueur inchangés, séquence Opening toujours déclarée pour le débogage).
-- Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local CinematicShots = require(ReplicatedStorage.Shared.Config.CinematicShots)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local ENUM = Settings.Enums.Cinematics

return function(test: TestKit.TestFn)
	test("Config : l'ouverture du premier lancement est retirée (OpeningEnabled = false)", function()
		Equal(Cinematics.OpeningEnabled, false)
	end)

	test("ChooseArrival : 1er lancement sans ouverture -> nil (« désactivée »), tout réglage", function()
		for _, setting in { ENUM.Full, ENUM.Short, ENUM.Off } do
			local id = CinematicRules.ChooseArrival(true, setting, false)
			Equal(id, nil, `réglage {setting}`)
		end
		-- La version courte reste signalée (même valeur que Choose) : aucun effet sur le chemin « désactivée ».
		local _, short = CinematicRules.ChooseArrival(true, ENUM.Short, false)
		Equal(short, true)
	end)

	test("ChooseArrival : ouverture rétablie -> mêmes plans qu'avant (Opening / OpeningShort / nil)", function()
		Equal((CinematicRules.ChooseArrival(true, ENUM.Full, true)), "Opening")
		Equal((CinematicRules.ChooseArrival(true, ENUM.Short, true)), "OpeningShort")
		Equal((CinematicRules.ChooseArrival(true, ENUM.Off, true)), nil)
	end)

	test("ChooseArrival : retours inchangés (arrivée simple, ou rien si désactivées)", function()
		for _, enabled in { true, false } do
			Equal((CinematicRules.ChooseArrival(false, ENUM.Full, enabled)), "ArrivalReturn")
			Equal((CinematicRules.ChooseArrival(false, ENUM.Short, enabled)), "ArrivalReturn")
			Equal((CinematicRules.ChooseArrival(false, ENUM.Off, enabled)), nil)
		end
	end)

	test("ChooseArrival : valeur d'interrupteur inattendue = retirée (jamais l'ouverture par erreur)", function()
		Equal((CinematicRules.ChooseArrival(true, ENUM.Full, nil :: any)), nil)
		Equal((CinematicRules.ChooseArrival(true, ENUM.Full, "true" :: any)), nil)
	end)

	test("Rien n'est supprimé : séquences Opening et OpeningShort toujours déclarées", function()
		True(CinematicShots.Sequences.Opening ~= nil)
		True(CinematicShots.Sequences.OpeningShort ~= nil)
		-- L'accusé « déjà vu » envoyé par la version « désactivée » reste accepté par le serveur.
		True(CinematicRules.ValidSeenArgs("Arrival", "Off"))
	end)

	test("Les autres cinématiques ne dépendent pas de l'interrupteur", function()
		Equal((CinematicRules.Choose("Notebook", true, ENUM.Full)), "Notebook")
		Equal((CinematicRules.Choose("VillageOpen", true, ENUM.Short)), "VillageOpenShort")
		Equal((CinematicRules.Choose("SummitDiscovery", true, ENUM.Full)), "SummitDiscovery")
	end)
end
