--!strict
-- RiseRules.spec : « sortie de neige » des bâtiments (Utilities/RiseRules) : enfoui au départ, dépassement borné, deux retombées au sol, fin exacte, aucun saut. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RiseRules = require(ReplicatedStorage.Shared.Utilities.RiseRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

return function(test: TestKit.TestFn)
	test("enfoui au départ, à sa place à la fin", function()
		for _, height in { 2, 12, 40 } do
			True(math.abs(RiseRules.Offset(0, height) + height) < 1e-6, `hauteur {height}`)
			True(math.abs(RiseRules.Offset(-1, height) + height) < 1e-6, `hauteur {height}`)
			Equal(RiseRules.Offset(RiseRules.Seconds, height), 0)
			Equal(RiseRules.Offset(99, height), 0)
		end
		Equal(RiseRules.Offset(0.1, 0), 0)
	end)
	test("dépasse un peu le sol, jamais plus de 0,9 stud", function()
		for _, height in { 2, 12, 40 } do
			local top = -math.huge
			for k = 0, 500 do
				top = math.max(top, RiseRules.Offset(k / 1000, height))
			end
			True(top >= 0.29 and top <= 0.9001, `hauteur {height} : {top}`)
		end
	end)
	test("aucun saut après la montée, jamais sous le sol", function()
		local previous = RiseRules.Offset(0.18, 20)
		for k = 181, 500 do
			local now = RiseRules.Offset(k / 1000, 20)
			True(now >= 0 and math.abs(now - previous) < 0.02, `à {k} ms : {now}`)
			previous = now
		end
	end)
	test("neige : jamais zéro, bornée, moins en effets réduits", function()
		for _, length in { 0, 12, 40, 500 } do
			local flakes, powder = RiseRules.SnowCounts(length, false)
			local fewFlakes, fewPowder = RiseRules.SnowCounts(length, true)
			True(flakes <= 64 and powder <= 44, `côté {length} : {flakes}, {powder}`)
			True(fewFlakes >= 1 and fewPowder >= 1 and fewFlakes < flakes and fewPowder < powder, `réduit {length}`)
		end
		True(RiseRules.LandAt > 0 and RiseRules.LandAt < RiseRules.Seconds, "retombée pendant le mouvement")
	end)
end
