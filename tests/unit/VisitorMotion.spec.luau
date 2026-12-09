--!strict
-- VisitorMotion.spec : DEC-099 point 3 : routines animées des visiteurs (phases du siège, file par rangées de 4, place libre, piétinement, virages à ski, gorgée au café, paliers de détail). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairCycle = require(ReplicatedStorage.Shared.Utilities.ChairCycle)
local VisitorMotion = require(ReplicatedStorage.Shared.Utilities.VisitorMotion)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function loop(): ChairCycle.Loop
	local built = ChairCycle.Build({ Vector3.new(0, 0, 0), Vector3.new(0, 80, -400) }, 5, 10, 40, 0.5, 1)
	assert(built, "boucle")
	return built
end

return function(test: TestKit.TestFn)
	test("ChairPhase et avancement", function()
		local l = loop()
		Equal(VisitorMotion.ChairPhase(l, l.boardS + 10), "Seated")
		Equal(VisitorMotion.ChairPhase(l, l.unloadS + 1), "Arrived")
		Equal(VisitorMotion.ChairPhase(l, l.downEnd + 1), "Waiting", "demi-tour aval")
		Equal(VisitorMotion.ChairPhase(l, 0), "Waiting", "avant la ligne")
		Near(VisitorMotion.ChairProgressDistance(l, 0), l.boardS, 1e-6)
		Near(VisitorMotion.ChairProgressDistance(l, 1), l.unloadS, 1e-6)
		Near(VisitorMotion.ChairProgressDistance(l, 7), l.unloadS, 1e-6, "borné")
	end)

	test("FreePlace et file par rangées de 4", function()
		Equal(VisitorMotion.FreePlace({}), 1)
		Equal(VisitorMotion.FreePlace({ [1] = true, [2] = true }), 3)
		Equal(VisitorMotion.FreePlace({ [1] = true, [2] = true, [3] = true, [4] = true }), 0)
		local xs = { -3, -1, 1, 3 }
		local head = VisitorMotion.ChairQueueOffset(0, xs)
		Equal(head.X, -3)
		Near(head.Z, VisitorMotion.FirstRow, 1e-6, "derrière la ligne")
		local fifth = VisitorMotion.ChairQueueOffset(4, xs)
		Equal(fifth.X, -3, "nouvelle rangée, même colonne")
		Near(fifth.Z, VisitorMotion.FirstRow + VisitorMotion.RowSpacing, 1e-6)
		Equal(VisitorMotion.ChairQueueOffset(3, xs).X, 3)
	end)

	test("Gestes bornés et nuls aux bouts de la piste", function()
		for step = 0, 50 do
			local now = step * 0.37
			local yaw, side = VisitorMotion.Sway(now, step)
			True(math.abs(yaw) <= VisitorMotion.SwayYaw + 1e-9 and math.abs(side) <= VisitorMotion.SwayStep + 1e-9)
			local sip = VisitorMotion.Sip(now, step)
			True(sip >= 0 and sip <= VisitorMotion.SipPitch + 1e-9, "gorgée")
			local offset, roll = VisitorMotion.Carve(step * 7, 350, step)
			True(
				math.abs(offset) <= VisitorMotion.CarveAmplitude + 1e-9
					and math.abs(roll) <= VisitorMotion.CarveRoll + 1e-9
			)
		end
		local startOffset, startRoll = VisitorMotion.Carve(0, 350, 3)
		Equal(startOffset, 0, "départ dans l'axe")
		Equal(startRoll, 0)
		local endOffset = VisitorMotion.Carve(350, 350, 3)
		Equal(endOffset, 0, "arrivée dans l'axe")
		local nanOffset = VisitorMotion.Carve(0 / 0, 350, 3)
		Equal(nanOffset, 0, "NaN")
		True(VisitorMotion.GestureStuds < VisitorMotion.HideStuds, "paliers de détail")
	end)
end
