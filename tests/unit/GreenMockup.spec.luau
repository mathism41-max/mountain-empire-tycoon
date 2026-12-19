--!strict
-- GreenMockup.spec : maquette grise du palier vert (Config/GreenMockup) : aucun bloc ne se chevauche, dans les 4 combinaisons PC × hôtel. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local GreenMockup = require(Shared.Config.GreenMockup)
local TestKit = require(script.Parent.TestKit)

local True = TestKit.True
local WALK = 1 -- mètre libre autour de chaque bloc

local function overlap(a: GreenMockup.Block, b: GreenMockup.Block): boolean
	local grown = a.size + Vector2.one * WALK
	return BuildGeometry.RectsOverlap(a.center, grown, math.rad(a.yaw), b.center, b.size, math.rad(b.yaw))
end

return function(test: TestKit.TestFn)
	test("maquette verte : aucun bloc ne se chevauche, dans les 4 combinaisons", function()
		for _, pc in GreenMockup.Choices.Pc.options do
			for _, hotel in GreenMockup.Choices.Hotel.options do
				local blocks = { pc, hotel }
				for _, list in { GreenMockup.Buildings, GreenMockup.Lots } do
					for _, spec in list do
						table.insert(blocks, spec)
					end
				end
				for i = 1, #blocks do
					for j = i + 1, #blocks do
						True(not overlap(blocks[i], blocks[j]), `{blocks[i].label} / {blocks[j].label}`)
					end
				end
			end
		end
	end)

	test("maquette verte : l'apparition, la piste, les sapins restent dégagés", function()
		for _, list in
			{
				GreenMockup.Buildings,
				GreenMockup.Lots,
				GreenMockup.Choices.Pc.options,
				GreenMockup.Choices.Hotel.options,
			}
		do
			for _, spec in list :: { [any]: GreenMockup.Block } do
				local yaw = math.rad(spec.yaw)
				True(
					BuildGeometry.DistanceToRect(GreenMockup.Spawn, spec.center, spec.size, yaw) >= 12,
					`{spec.label} / départ`
				)
				for _, at in GreenMockup.Slope.points do
					True(
						BuildGeometry.DistanceToRect(at, spec.center, spec.size, yaw) > GreenMockup.Slope.width / 2,
						`{spec.label} / piste`
					)
				end
				for _, at in GreenMockup.Trees do
					True(BuildGeometry.DistanceToRect(at, spec.center, spec.size, yaw) > 1, `{spec.label} / sapin {at}`)
				end
			end
		end
	end)
end
