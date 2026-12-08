--!strict
-- Guichet1208.spec : DEC-068 (guichet d'Émile) : niveaux 2 à 4 (Config, niveau = ligne "Level", barre cumulée, effets) boost « Coup de feu » (RushRules, Remote BoostActivate("Rush"), jamais cumulé avec la Fête, hors ligne) arbres enfoncés sous le tronc sans socle de pierre (Buildings.TreeKinds, ConstructionRules.MeasureFooting, Footings) et migration du coin détente (SpotRules.MigrateRelaxCorner). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Buildings = require(Shared.Config.Buildings)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local Footings = require(Shared.Utilities.Footings)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local OfflineRules = require(Shared.Utilities.OfflineRules)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local RushRules = require(Shared.Utilities.RushRules)
local SpotRules = require(Shared.Utilities.SpotRules)
local Station = require(Shared.Types.Station)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local World = require(Shared.Config.World)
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

	-- ===== Coup de feu au guichet =====

	test("Rush : Config ×1,5 / 120 s / 600 s, jamais plus que la Fête (jamais ×3)", function()
		local rush = EconomyProgression.Rush
		Equal(rush.Multiplier, 1.5)
		Equal(rush.DurationSeconds, 120)
		Equal(rush.CooldownSeconds, 600)
		True(rush.Multiplier <= EconomyProgression.Boosts.Party.Multiplier)
		Equal(EconomyProgression.Boosts.Party.Multiplier, 2)
	end)

	test("RushRules.Activate : actif 120 s, Busy pendant, NotReady 600 s après la fin, relançable ensuite", function()
		local now = 1_000_000
		local ok, refusal, state, endsAt = RushRules.Activate(nil, now)
		True(ok and refusal == nil and state ~= nil)
		Equal(endsAt, now + 120)
		local active = state :: RushRules.RushState
		True(RushRules.IsActive(active, now + 119))
		True(not RushRules.IsActive(active, now + 120))
		Equal(select(2, RushRules.Activate(active, now + 60)), "Busy")
		Equal(select(2, RushRules.Activate(active, now + 120)), "NotReady", "attente comptée depuis la FIN")
		Equal(select(2, RushRules.Activate(active, now + 120 + 599)), "NotReady")
		True((RushRules.Activate(active, now + 120 + 600)), "relançable 600 s après la fin")
		Equal(active.endsAt, now + 120, "l'état d'entrée n'est pas modifié")
		Equal(select(2, RushRules.Activate(nil, 0 / 0)), "Invalid")
		Equal(RushRules.EndsAtAttribute(active, now + 10), now + 120)
		Equal(RushRules.EndsAtAttribute(active, now + 200), 0)
		Equal(RushRules.ReadyAtAttribute(active, now + 200), now + 120 + 600)
		Equal(RushRules.ReadyAtAttribute(active, now + 721), 0)
		Equal(RushRules.WaitLeft(active, now + 120), 600)
	end)

	test("SpendMultiplier : max(Fête, Coup de feu), jamais leur produit, jamais ×3", function()
		local now = 5_000
		local _, _, state = RushRules.Activate(nil, now)
		local rush = state :: RushRules.RushState
		Equal(RushRules.SpendMultiplier(1, nil, now), 1, "ni l'un ni l'autre")
		Equal(RushRules.SpendMultiplier(1, rush, now + 1), 1.5, "Coup de feu seul")
		Equal(RushRules.SpendMultiplier(2, nil, now + 1), 2, "Fête seule")
		Equal(RushRules.SpendMultiplier(2, rush, now + 1), 2, "Fête + Coup de feu : le plus fort, pas ×3")
		Equal(RushRules.SpendMultiplier(1, rush, now + 500), 1, "Coup de feu fini")
		Equal(RushRules.SpendMultiplier(0 / 0, rush, now + 1), 1.5, "Fête invalide = 1")
		Equal(RushRules.SpendMultiplier(9, nil, now), 2, "borné à la Fête")
	end)

	test("Hors ligne : la recette du Coup de feu est ramenée à sa valeur sans boost", function()
		Near(OfflineRules.Unboosted(150, 1.5), 100, 1e-9)
		Near(OfflineRules.Unboosted(200, 2), 100, 1e-9)
		Near(OfflineRules.Unboosted(100, 1), 100, 1e-9)
	end)

	test("BoostActivate : « Rush » est la seule valeur ajoutée, rien d'autre ne passe", function()
		local validate = RefonteRequests.Validators.BoostActivate
		True(validate("Rush"))
		True(validate("Party"))
		True(validate("Speed"))
		True(not validate())
		True(not validate("rush"))
		True(not validate("Rush", 120))
		True(not validate(1.5))
		True(not validate(nil))
		True(not validate({ "Rush" }))
	end)

	-- ===== Arbres sans socle =====

	local function incline(rate: number): (Vector2) -> number?
		return function(p: Vector2): number?
			return p.Y * rate
		end
	end

	test("TreeKinds : les 4 sapins, jamais un bâtiment de service ni un autre décor", function()
		for _, kind in { "Tree", "FirSmall", "FirLarge", "FirSnow" } do
			True(Buildings.TreeKinds[kind], kind)
			True(Buildings.Specs[kind] ~= nil and Buildings.Specs[kind].category == "Decor", `{kind} est un décor`)
		end
		for _, kind in { "Bench", "Lamp", "Rental", "Cafe", "Deckchair" } do
			True(not Buildings.TreeKinds[kind], kind)
		end
	end)

	test("Arbre en pente : pivot au terrain le plus bas sous l'emprise ET le tronc, avec la marge TreeSink", function()
		for _, kind in { "Tree", "FirSmall", "FirLarge" } do
			local spec = Buildings.Specs[kind]
			local p = Vector2.new(0, -60)
			local footing = ConstructionRules.MeasureFooting(kind, p, 0, incline(0.1)) :: ConstructionRules.Footing
			local corner = (p.Y - spec.footprint.Y / 2) * 0.1
			Near(footing.baseY, corner - World.TreeSink, 1e-9, `{kind} : coin aval de l'emprise`)
			Equal(footing.foundationDepth, 0, `{kind} : aucune fondation`)
		end
		True(World.TreeSink > World.FootingSink, "marge plus grande que celle des bâtiments")
	end)

	test("Arbre : un creux sous le tronc (hors des 5 points de l'emprise) compte, pas pour un autre décor", function()
		local p = Vector2.new(0, -60)
		local spot = p + Vector2.new(World.TrunkRadius, World.TrunkRadius)
		local function pit(at: Vector2): number?
			return if (at - spot).Magnitude <= 0.3 then -9 else 0
		end
		local tree = ConstructionRules.MeasureFooting("FirSmall", p, 0, pit) :: ConstructionRules.Footing
		Near(tree.baseY, -9 - World.TreeSink, 1e-9, "creux sous le tronc")
		Near(tree.drop, 0, 1e-9, "drop (refus TooSteep) mesuré sur l'emprise seulement")
		local bench = ConstructionRules.MeasureFooting("Bench", p, 0, pit) :: ConstructionRules.Footing
		Near(bench.baseY, 0 - World.FootingSink, 1e-9, "un banc ne regarde pas sous le tronc")
		local points = ConstructionRules.TrunkSamples(p)
		Equal(#points, 5)
		Equal(
			ConstructionRules.TrunkLow(p, function(_: Vector2): number?
				return nil
			end),
			nil,
			"aucun terrain : nil"
		)
	end)

	test("Footings : jamais de colonne sous un arbre, mesure sous le tronc", function()
		local model = Instance.new("Model")
		model:SetAttribute("Kind", "FirLarge")
		local trunk = Instance.new("Part")
		trunk.Anchored = true
		trunk.Size = Vector3.new(2, 10, 2)
		trunk.CFrame = CFrame.new(0, 15, 0)
		trunk.Parent = model
		model.WorldPivot = CFrame.new(0, 10, 0)
		True(Footings.IsTree(model))
		local function ground(_x: number, _z: number, _fromY: number): number?
			return 4
		end
		local report = Footings.Apply(model, ground)
		Equal(report.parts, 0, "aucune colonne")
		Equal(report.analysed, false)
		for _, child in model:GetChildren() do
			True(child.Name ~= Footings.PartName, "aucune pièce AutoFoundation")
		end
		-- Bas du tronc à y = 10, terrain sous le tronc à 4 : le tronc flotte de 6 studs ; à 10 ou plus haut : posé.
		Near(Footings.MeasureTrunk(model, ground).gap, 6, 1e-6)
		Near(
			Footings.MeasureTrunk(model, function(): number?
				return 10.2
			end).gap,
			0,
			1e-6
		)
		local house = Instance.new("Model")
		house:SetAttribute("Kind", "Rental")
		True(not Footings.IsTree(house))
		model:Destroy()
		house:Destroy()
	end)

	-- ===== Coin détente : banc, transat et luge déjà posés =====

	local S = World.StudsPerMeter

	local function placed(
		id: number,
		kind: string,
		xMeters: number,
		zMeters: number,
		rot: number
	): Station.BuildingRecord
		local at = BuildGeometry.SnapPoint(Vector2.new(xMeters * S, zMeters * S)) -- ce que la sauvegarde conserve
		return {
			id = id,
			kind = kind :: any,
			x = at.X,
			z = at.Y,
			rot = rot,
			level = 1,
			paid = 500 + id,
			gifted = false,
			colors = { 1, 2, 3 },
			fineRot = 0,
		}
	end

	local OLD: { { kind: string, spot: string, x: number, z: number } } = {
		{ kind = "Bench", spot = "Bench1", x = 40, z = -50 },
		{ kind = "SledWood", spot = "Sled1", x = 35, z = -80 },
		{ kind = "Deckchair", spot = "Deckchair1", x = 45, z = -58 },
	}

	test("MigrateRelaxCorner : les 3 objets aux anciennes places vont aux nouvelles, sans rien perdre", function()
		for index, row in OLD do
			local record = placed(index, row.kind, row.x, row.z, 0)
			local list = { record }
			local changes = SpotRules.MigrateRelaxCorner(list)
			local target = ValleyTemplate.Spots[row.spot]
			local to = BuildGeometry.SnapPoint(Vector2.new(target.x * S, target.z * S))
			Equal(#changes, 1, row.kind)
			Equal(changes[1].reason, "RelaxCorner")
			Equal(record.x, to.X, `{row.kind} x`)
			Equal(record.z, to.Y, `{row.kind} z`)
			Equal(record.rot, target.rot, `{row.kind} cran`)
			Equal(record.id, index)
			Equal(record.paid, 500 + index, "prix payé gardé")
			Equal(record.colors and record.colors[2], 2, "couleurs gardées")
			Equal(#list, 1, "aucun objet retiré")
			Equal(#SpotRules.MigrateRelaxCorner(list), 0, `{row.kind} : un 2e passage ne change plus rien`)
		end
	end)

	test(
		"MigrateRelaxCorner : un objet ailleurs, d'un autre genre, tourné ou déjà au bon endroit ne bouge pas",
		function()
			local far = placed(1, "Bench", 40, -45, 0)
			local turned = placed(2, "Bench", 40, -50, 3)
			local other = placed(3, "Lamp", 40, -50, 0)
			local fine = placed(4, "Deckchair", 45, -58, 0)
			fine.fineRot = 7
			local already = placed(5, "Bench", ValleyTemplate.Spots.Bench1.x, ValleyTemplate.Spots.Bench1.z, 12)
			local list = { far, turned, other, fine, already }
			Equal(#SpotRules.MigrateRelaxCorner(list), 0)
			Equal(far.z, placed(1, "Bench", 40, -45, 0).z)
			Equal(turned.rot, 3)
			Equal(fine.fineRot, 7)
		end
	)

	test("MigrateRelaxCorner : nouvelle place prise par un autre objet -> l'objet reste, retenté plus tard", function()
		local bench = placed(1, "Bench", 40, -50, 0)
		local blocker = placed(2, "Bench", ValleyTemplate.Spots.Bench1.x, ValleyTemplate.Spots.Bench1.z, 12)
		local list = { bench, blocker }
		Equal(#SpotRules.MigrateRelaxCorner(list), 0)
		Equal(bench.rot, 0)
		table.remove(list, 2) -- la place se libère
		Equal(#SpotRules.MigrateRelaxCorner(list), 1)
		Equal(bench.rot, 12)
	end)

	test(
		"Reconcile : le coin détente déplacé n'est jamais retiré ni remboursé (nouvelles places valides)",
		function()
			local list: { Station.BuildingRecord } = {}
			for index, row in OLD do
				table.insert(list, placed(index, row.kind, row.x, row.z, 0))
			end
			local result = SpotRules.Reconcile(list)
			Equal(#result.refunds, 0, "aucun remboursement")
			Equal(#list, 3, "aucun objet perdu")
			local moved = 0
			for _, change in result.changes do
				if change.reason == "RelaxCorner" then
					moved += 1
				end
				True(change.reason ~= "DecorOnSpot" and change.reason ~= "DecorOnAlley", "pas de décor refusé")
			end
			Equal(moved, 3)
			Equal(#SpotRules.Reconcile(list).changes, 0, "idempotent")
		end
	)
end
