--!strict
-- Forest.spec : tests des règles de placement des sapins (Utilities/ForestRules, bloc FOREST recopié par tools/studio/BuildMountain.luau) : déterminisme, exclusions (fronts de neige, couloirs, Spawn, pentes), limite des arbres, budget. Propriétaire : lead-luau-developer.
-- docs/TechnicalArchitecture.md §8 decies. Le relief testé est le gabarit d'UNE vallée (Config/ValleyTemplate, repère
-- local en mètres) ; la forêt de toute la carte (massif, bords) n'est comptée que par l'outil Studio (résumé).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ForestRules = require(ReplicatedStorage.Shared.Utilities.ForestRules)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)

local Equal, True = TestKit.Equal, TestKit.True

local C = ForestRules.Config
local LINE = ForestRules.TreeLine()

local function outsideBounds(x: number, z: number): number
	local min, max = ValleyTemplate.BoundsMin, ValleyTemplate.BoundsMax
	local dx = math.max(min.X - x, 0, x - max.X)
	local dz = math.max(min.Y - z, 0, z - max.Y)
	return math.sqrt(dx * dx + dz * dz)
end

-- Une vallée seule, repère local = monde (mètres).
local function valleySampler(x: number, z: number): (number, number, number, number)
	return ValleyTemplate.HeightMeters(x, z),
		ValleyTemplate.ProtectedDistanceMeters(x, z),
		(Vector2.new(x, z) - ValleyTemplate.Spawn).Magnitude,
		outsideBounds(x, z)
end

local function valleyPlan(maxTrees: number): { ForestRules.Tree }
	local trees = ForestRules.Plan(-200, -260, 200, 600, valleySampler, maxTrees)
	return trees
end

local function isKind(kind: string): boolean
	return table.find(ForestRules.Kinds, kind) ~= nil
end

return function(test: TestKit.TestFn)
	test("limite des arbres dans la fourchette de l'Art Bible §27.2.6 (55-60 % du massif)", function()
		True(C.TreeLineFraction >= 0.55 and C.TreeLineFraction <= 0.6)
		True(math.abs(LINE - C.TreeLineFraction * C.MassifHeight) < 1e-9)
	end)

	test("hachage : entier déterministe, dans [0, 1[, réparti", function()
		local sum = 0
		for i = 1, 2000 do
			local h = ForestRules.Hash(i, -i * 3, 7)
			True(h >= 0 and h < 1)
			Equal(h, ForestRules.Hash(i, -i * 3, 7))
			sum += h
		end
		True(math.abs(sum / 2000 - 0.5) < 0.05, `moyenne {sum / 2000}`)
		True(ForestRules.Hash(1, 2, 3) ~= ForestRules.Hash(2, 1, 3))
	end)

	test("vallée du gabarit : placement déterministe (deux exécutions identiques), non vide", function()
		local first, second = valleyPlan(10000), valleyPlan(10000)
		True(#first > 0, "des sapins sur les versants et le cirque")
		Equal(#first, #second)
		for index, tree in first do
			local other = second[index]
			Equal(tree.x, other.x)
			Equal(tree.z, other.z)
			Equal(tree.kind, other.kind)
			Equal(tree.scale, other.scale)
			Equal(tree.yaw, other.yaw)
		end
	end)

	test(
		"exclusions : jamais dans les zones (fronts de neige, couloirs) + marge, ni près du Spawn, ni trop raide, ni trop haut",
		function()
			local trees = valleyPlan(10000)
			local margin = ValleyTemplate.FlatMargin + C.ZoneClearance
			for _, tree in trees do
				True(isKind(tree.kind), tree.kind)
				for _, zone in ValleyTemplate.Zones do
					local inside = tree.x >= zone.min.X - margin
						and tree.x <= zone.max.X + margin
						and tree.z >= zone.min.Y - margin
						and tree.z <= zone.max.Y + margin
					-- Rectangle élargi : un coin peut être plus loin que la marge, la distance exacte est vérifiée ensuite.
					if inside then
						True(
							ValleyTemplate.ProtectedDistanceMeters(tree.x, tree.z) >= C.ZoneClearance,
							`{tree.kind} en ({tree.x}, {tree.z}) dans la zone {zone.kind}`
						)
					end
				end
				True((Vector2.new(tree.x, tree.z) - ValleyTemplate.Spawn).Magnitude >= C.SpawnClearance, "Spawn")
				True(ForestRules.Slope(valleySampler, tree.x, tree.z) < C.SlopeMax, "pente")
				local height = ValleyTemplate.HeightMeters(tree.x, tree.z)
				True(height <= LINE + C.TreelineBand, "au-dessus de la bande de la limite des arbres")
				if tree.kind == "Treeline" then
					True(height > LINE and tree.scale >= 0.9 and tree.scale <= 1.2, "sapin de limite")
				else
					True(height <= LINE and tree.scale >= 1 and tree.scale <= 1.5, "sapin de forêt")
				end
			end
		end
	)

	test("Density : chaque règle d'exclusion, bande de la limite, éclaircie loin des vallées", function()
		local function d(
			height: number,
			slope: number,
			protected: number,
			spawn: number,
			outside: number
		): (number, string?)
			return ForestRules.Density(height, slope, protected, spawn, 1, outside)
		end
		local base, band = d(20, 10, 100, 500, 0)
		Equal(band, "Forest")
		True(base > 0.5)
		Equal((d(20, 10, C.ZoneClearance - 0.1, 500, 0)), 0, "zone")
		Equal((d(20, 10, 100, C.SpawnClearance - 0.1, 0)), 0, "Spawn")
		Equal((d(20, C.SlopeMax, 100, 500, 0)), 0, "pente")
		Equal((d(LINE + C.TreelineBand + 0.1, 10, 100, 500, 0)), 0, "au-dessus de la bande")
		local sparse, sparseBand = d(LINE + 1, 10, 100, 500, 0)
		Equal(sparseBand, "Treeline")
		True(sparse > 0 and sparse <= C.TreelineDensity)
		local far = d(20, 10, 100, 500, C.FarStart + C.FarRun + 1)
		True(math.abs(far - base * C.FarDensity) < 1e-9, "loin des vallées : FarDensity")
		local _, none = d(20, 10, 0, 500, 0)
		Equal(none, nil)
		-- Lisière : plus dense loin des zones.
		True((d(20, 10, C.ZoneClearance + 2, 500, 0)) < (d(20, 10, C.ZoneClearance + C.ZoneFade, 500, 0)))
	end)

	test("pente régulière : forêt sous la limite, sapins couchés dans la bande, plus rien au-dessus", function()
		-- Plan incliné de 15 % vers +z (≈ 8,5°), loin de toute zone et de tout Spawn.
		local function ramp(x: number, z: number): (number, number, number, number)
			return 0.15 * z, 1000, 1000, 0
		end
		local trees = ForestRules.Plan(0, 0, 400, (LINE + C.TreelineBand + 60) / 0.15, ramp, 100000)
		local forest, treeline = 0, 0
		for _, tree in trees do
			local height = 0.15 * tree.z
			True(height <= LINE + C.TreelineBand)
			if tree.kind == "Treeline" then
				treeline += 1
				True(height > LINE)
			else
				forest += 1
				True(height <= LINE)
			end
		end
		True(forest > 0 and treeline > 0, `forêt {forest}, limite {treeline}`)
		True(forest > treeline * 3, "forêt dense en dessous, clairsemée au-dessus")
	end)

	test("budget : au plus maxTrees, toujours les mêmes (rangs les plus bas)", function()
		local all = valleyPlan(10000)
		local capped, again = valleyPlan(10), valleyPlan(10)
		True(#all > 10)
		Equal(#capped, 10)
		for index, tree in capped do
			Equal(tree.x, again[index].x)
			Equal(tree.z, again[index].z)
		end
		local maxRank = 0
		for _, tree in capped do
			maxRank = math.max(maxRank, tree.rank)
		end
		local below = 0
		for _, tree in all do
			if tree.rank <= maxRank then
				below += 1
			end
		end
		Equal(below, 10, "les 10 rangs les plus bas")
	end)
end
