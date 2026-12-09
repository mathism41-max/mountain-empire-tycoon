--!strict
-- Assist.spec : branchements des aides du nouveau début (DEC-108) demandés par l'ui-ux le 2026-12-09.
-- - « Revoir les aides » : Remote HintsReplay (aucun argument, rare), CinematicRules.ValidReplayArgs et Forget (seules
--   les aides du projecteur sont oubliées ; arrivée, réparation, Onboarding gardés).
-- - « File pleine » du téléski (aide « + capacité ») : VisitorRules.QueueFullStep, attribut Player LiftQueueFull.
-- Réglages `assist` (format 4) : Settings.spec. Propriétaire : lead-luau-developer.
-- Règles PURES : SpotlightController, CinematicService et VisitorService se vérifient en Play. Écrite le 2026-12-10,
-- NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local Cinematics = require(Shared.Config.Cinematics)
local ClientContract = require(Shared.Types.ClientContract)
local Network = require(Shared.Types.Network)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("HintsReplay : intention sans argument, client -> serveur, 1 jeton / 30 s", function()
		local spec = Network.Remotes.HintsReplay
		True(spec ~= nil, "Remote déclarée")
		Equal(spec.direction, "ToServer")
		Equal(spec.kind, "RemoteEvent")
		local limit = spec.rateLimit
		assert(limit, "seau attendu")
		Equal(limit.capacity, 1)
		True(limit.refillPerSecond <= 1 / 30 + 1e-12, "au plus une demande toutes les 30 s")
		Equal(Network.Names.HintsReplay, "HintsReplay")
		True(CinematicRules.ValidReplayArgs(), "aucun argument : accepté")
		Equal(CinematicRules.ValidReplayArgs(nil), false, "nil explicite refusé")
		Equal(CinematicRules.ValidReplayArgs("HintPad"), false, "un identifiant forgé est refusé")
		Equal(CinematicRules.ValidReplayArgs({}), false)
	end)

	test("Revoir les aides : seules les aides du projecteur sont oubliées", function()
		local hints: { string } = {}
		for _, spec in SpotlightRules.Notions do
			table.insert(hints, spec.id)
			True(table.find(Cinematics.SeenIds, spec.id) ~= nil, `aide {spec.id} déclarée dans SeenIds`)
		end
		True(#hints >= 7, "au moins les 7 aides du scénario")
		local set: { [string]: number } =
			{ Arrival = 1, Onboarding = 2, HintPad = 3, HintSkillOpen = 4, HintCapacity = 5 }
		Equal(CinematicRules.Forget(set, hints), 3)
		Equal(set.Arrival, 1, "arrivée gardée")
		Equal(set.Onboarding, 2, "prise en main gardée")
		Nil(set.HintPad)
		Nil(set.HintSkillOpen)
		Nil(set.HintCapacity)
		Equal(CinematicRules.Forget(set, hints), 0, "deuxième demande : rien à oublier")
		for _, id in hints do
			True(string.sub(id, 1, 4) == "Hint", `{id} : identifiant d'aide`)
		end
	end)

	test("File pleine du téléski : 3 skieurs pendant 10 s sans interruption", function()
		local rule = VisitorRules.QueueFull
		Equal(rule.Skiers, 3)
		Equal(rule.Seconds, 10)
		local since, full = VisitorRules.QueueFullStep(nil, 3, 100)
		Equal(since, 100)
		Equal(full, false, "file longue depuis 0 s")
		since, full = VisitorRules.QueueFullStep(since, 4, 109.9)
		Equal(since, 100)
		Equal(full, false)
		since, full = VisitorRules.QueueFullStep(since, 3, 110)
		Equal(full, true, "10 s : pleine")
		since, full = VisitorRules.QueueFullStep(since, 2, 111)
		Nil(since, "file redevenue courte : compteur remis à zéro")
		Equal(full, false)
		since, full = VisitorRules.QueueFullStep(since, 5, 112)
		Equal(since, 112, "nouvelle file longue : on recompte")
		Equal(full, false)
		-- Valeurs illisibles : jamais pleine.
		Equal(select(2, VisitorRules.QueueFullStep(0, 0 / 0, 50)), false, "longueur NaN")
		Equal(select(2, VisitorRules.QueueFullStep(0, 9, 0 / 0)), false, "horloge NaN")
		Equal(select(2, VisitorRules.QueueFullStep(200, 9, 100)), false, "début dans le futur : repris à maintenant")
		Equal(ClientContract.PlayerAttributes.LiftQueueFull, "LiftQueueFull")
	end)
end
