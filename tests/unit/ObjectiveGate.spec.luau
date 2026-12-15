--!strict
-- ObjectiveGate.spec : test du soir du 14/12, bug bloquant n° 1 : une quête ne demande jamais un achat caché. Objectif en attente
-- (Utilities/ObjectiveGate) sauté par l'objectif affiché (EconomyRules.CurrentObjective) et sans effet bloquant sur une mission qui a
-- d'autres étapes (StoryRules.ConditionsMet). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyRules = require(Shared.Utilities.EconomyRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local ObjectiveGate = require(Shared.Utilities.ObjectiveGate)
local StoryRules = require(Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Profil au palier 2 (comme MultTierLock.spec) : le niveau 2 du téléski (palier 4) est caché.
local function tier2Profile(): any
	return {
		onboarding = { phase = "FreeBuild" },
		station = { buildings = {}, lifts = { { id = 5, kind = "Chair", level = 1 } } },
		upgrades = { o5 = { Sections = 2 } },
		crew = { Tickets = { hired = true, paid = 0, traits = {} } },
		v1 = 0,
		gc = 0,
		ac = 0,
		vg = 0,
		vn = 0,
		vl = 0,
	}
end

local function input(objectives: { [string]: number }, deferred: { [string]: boolean }?): StoryRules.EvalInput
	local story = StoryRules.Empty()
	story.done.Ch01M1 = NOW - 1_000
	return { story = story, objectives = objectives, heritage = {}, now = NOW, deferred = deferred }
end

return function(test: TestKit.TestFn)
	test("Deferred : achat d'un palier fermé -> objectif en attente ; drapeau éteint -> aucun", function()
		Equal(ObjectiveGate.KeyFor("UpgradeLift"), "LVL:TBar#2")
		Nil(ObjectiveGate.KeyFor("Star1"), "objectif qui ne s'achète pas")
		MultPrices.WithEnabled(true, function()
			local deferred = ObjectiveGate.Deferred(tier2Profile())
			True(deferred.UpgradeLift == true, "niveau 2 du téléski caché au palier 2")
			True(deferred.Star1 == nil)
		end)
		MultPrices.WithEnabled(false, function()
			Equal(next(ObjectiveGate.Deferred(tier2Profile())), nil, "drapeau éteint : rien en attente")
		end)
		Equal(next(ObjectiveGate.Deferred(nil)), nil, "profil absent : rien en attente")
	end)

	test("objectif affiché : un objectif en attente est sauté, puis revient", function()
		local completed = {
			TraceSlope = NOW,
			OpenStation = NOW,
			BuildRental = NOW,
			BuildCafe = NOW,
			Star1 = NOW,
		}
		Equal((EconomyRules.CurrentObjective(completed) :: any).id, "UpgradeLift", "sans attente : comme avant")
		local deferred = { UpgradeLift = true }
		Equal(
			(EconomyRules.CurrentObjective(completed, deferred) :: any).id,
			"Serve50Chocolates",
			"téléski caché : sauté"
		)
		Equal((EconomyRules.CurrentObjective(completed, {}) :: any).id, "UpgradeLift", "palier ouvert : il revient")
	end)

	test("mission 1.2 : le téléski caché ne la bloque pas ; une mission faite seulement d'attente attend", function()
		local m2 = { BuildCafe = NOW, Star1 = NOW }
		Equal(StoryRules.ConditionsMet(input(m2), "Ch01M2"), false, "sans attente : comme avant")
		Equal(StoryRules.ConditionsMet(input(m2, { UpgradeLift = true }), "Ch01M2"), true, "téléski caché")
		Equal(
			StoryRules.ConditionsMet(input({ BuildCafe = NOW }, { UpgradeLift = true }), "Ch01M2"),
			false,
			"les autres étapes restent exigées"
		)
		local deferred = { OpenSkiSchool = true }
		local spec = nil
		for id, mission in require(Shared.Config.Story).Missions do
			local objectives = mission.objectives
			if objectives ~= nil and #objectives == 1 and objectives[1] == "OpenSkiSchool" then
				spec = id
			end
		end
		True(spec ~= nil, "mission de l'école trouvée")
		Equal(
			StoryRules.ConditionsMet(input({}, deferred), spec :: string),
			false,
			"seulement en attente : elle attend"
		)
	end)
end
