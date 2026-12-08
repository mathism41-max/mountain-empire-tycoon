--!strict
-- Guichet1208.spec : DEC-068 (guichet d'Émile) : niveaux 2 à 4 (Config, niveau = ligne "Level", barre cumulée, effets). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyProgression = require(Shared.Config.EconomyProgression)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function counter()
	local target = UpgradeRules.Target("Counter")
	assert(target ~= nil, "Upgrades.Counter absent de la Config")
	return target
end

return function(test: TestKit.TestFn)
	-- ===== Niveaux du guichet =====

	test("Counter : 3 niveaux (2 à 4) aux prix du téléski, barre cumulée croissante et réalisable", function()
		local target = counter()
		local tbar = UpgradeRules.Target("TBar")
		assert(tbar ~= nil)
		Equal(#target.levels, 3)
		local counted = 0
		for _, line in target.lines do
			True(line.countsForLevel, `la ligne {line.id} compte pour le niveau`)
			counted += #line.steps
		end
		Equal(counted, 14)
		local previous = 0
		for index, spec in target.levels do
			Equal(spec.level, index + 1)
			Equal(spec.price, tbar.levels[index].price, `prix du niveau {spec.level} = téléski`)
			True(spec.stepsRequired > previous and spec.stepsRequired <= counted, `barre du niveau {spec.level}`)
			previous = spec.stepsRequired
		end
	end)

	test("FixtureLevel : 1 sans achat, 1 + niveaux achetés, borné, valeurs absurdes = 1", function()
		local target = counter()
		Equal(UpgradeRules.FixtureLevel(target, nil), 1)
		Equal(UpgradeRules.FixtureLevel(target, {}), 1)
		Equal(UpgradeRules.FixtureLevel(target, { Level = 1 }), 2)
		Equal(UpgradeRules.FixtureLevel(target, { Level = 3 }), 4)
		Equal(UpgradeRules.FixtureLevel(target, { Level = 99 }), 4, "borné par la Config")
		Equal(UpgradeRules.FixtureLevel(target, { Level = -4 }), 1)
		Equal(UpgradeRules.FixtureLevel(target, { Level = 0 / 0 }), 1)
	end)

	test("Équipement et Confort de file font monter la barre : niveau 2 à 3 pastilles, niveau 4 à 11", function()
		local target = counter()
		Equal(UpgradeRules.LevelSteps(target, { Equipment = 2, QueueComfort = 1 }), 3)
		local spec, full = UpgradeRules.NextLevel(target, { Equipment = 2, QueueComfort = 1 }, 1)
		Equal(spec and spec.level, 2)
		True(full, "barre pleine : niveau 2")
		local _, partial = UpgradeRules.NextLevel(target, { Equipment = 2 }, 1)
		True(not partial, "2 pastilles : pas encore")
		local _, level4 = UpgradeRules.NextLevel(target, { Equipment = 2, QueueComfort = 9 }, 3)
		True(level4, "11 pastilles : niveau 4")
		Equal(UpgradeRules.NextLevel(target, { Equipment = 2, QueueComfort = 12 }, 4), nil, "après le niveau 4 : rien")
	end)

	test("LevelEffects et Totals : patience en secondes (somme), vitesse multiplicative, niveau 1 neutre", function()
		local target = counter()
		Equal(next(UpgradeRules.LevelEffects(target, 1)), nil, "niveau 1 : aucun effet")
		Equal(UpgradeRules.LevelEffects(target, 2).CounterPatience, 5)
		Equal(UpgradeRules.LevelEffects(target, 2).CounterSpeed, nil)
		Near(UpgradeRules.LevelEffects(target, 3).CounterSpeed :: number, 1.05, 1e-9)
		local top = UpgradeRules.LevelEffects(target, 4)
		Equal(top.CounterPatience, 10)
		Near(top.CounterSpeed :: number, 1.05 * 1.05, 1e-9)
		local function kindOf(key: string): string?
			return if key == "Counter" then "Counter" else nil
		end
		local plain = UpgradeRules.Totals({ Counter = { Equipment = 1 } }, kindOf)
		Near(UpgradeRules.Effect(plain, "CounterSpeed"), 4 / 3, 1e-9)
		Equal(UpgradeRules.Effect(plain, "CounterPatience"), 0)
		-- Niveau 4 + Équipement 1 + Confort 2 : bonus de pastilles ET de niveau.
		local rich = UpgradeRules.Totals({ Counter = { Equipment = 1, QueueComfort = 2, Level = 3 } }, kindOf)
		Equal(UpgradeRules.Effect(rich, "CounterPatience"), 20 + 10)
		Near(UpgradeRules.Effect(rich, "CounterSpeed"), (4 / 3) * 1.05 * 1.05, 1e-9)
		-- Un autre genre n'a jamais les effets du guichet.
		local other = UpgradeRules.Totals({ o5 = { Poles = 1, Level = 3 } }, function(_: string)
			return "TBar"
		end)
		Equal(UpgradeRules.Effect(other, "CounterPatience"), 0)
	end)

	test('Le niveau n\'est pas une pastille : ligne "Level" absente de la Config, StepBuy la refuse', function()
		local target = counter()
		Equal(UpgradeRules.Line(target, UpgradeRules.LevelLine), nil)
		local ok, refusal = UpgradeRules.CheckStep({
			kind = "Counter",
			line = UpgradeRules.LevelLine,
			current = 0,
			level = 1,
			stars = 0,
			discount = 0,
		})
		True(not ok and refusal == "Invalid", "StepBuy(guichet, Level) = Invalid")
		True(EconomyProgression.Upgrades.Counter ~= nil)
	end)
end
