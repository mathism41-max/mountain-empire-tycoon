--!strict
-- SpawnView.spec : regard à l'apparition qui dégage la caméra (écran noir au démarrage du Play du 2026-12-09 : caméra dans les Colliders de la cabane). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpawnView = require(ReplicatedStorage.Shared.Utilities.SpawnView)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("Candidats : regard voulu d'abord, 8 directions distinctes, sens de CFrame.Angles", function()
		local look = Vector3.new(1, 0, 0)
		local list = SpawnView.Candidates(look)
		Equal(#list, 8)
		Near((list[1] - look).Magnitude, 0, 1e-9, "1er = regard voulu")
		Near((list[8] + look).Magnitude, 0, 1e-9, "dernier = demi-tour")
		local expected = CFrame.Angles(0, math.rad(45), 0):VectorToWorldSpace(look)
		Near((list[2] - expected).Magnitude, 0, 1e-9, "+45° comme CFrame.Angles")
		for i = 1, #list do
			for j = i + 1, #list do
				True((list[i] - list[j]).Magnitude > 0.5, "distincts")
			end
		end
	end)

	test("CameraPoint : derrière et au-dessus de la tête", function()
		local head, camera = SpawnView.CameraPoint(Vector3.new(0, 10, 0), Vector3.new(0, 0, -1))
		Equal(head, Vector3.new(0, 10 + SpawnView.HeadUp, 0))
		Near(camera.Z, SpawnView.CameraBack, 1e-9, "derrière (regard -Z)")
		Near(camera.Y, head.Y + SpawnView.CameraUp, 1e-9, "au-dessus")
	end)

	test("Choose : garde le regard s'il est dégagé, tourne sinon, nil si tout est bouché", function()
		local root = Vector3.new(0, 0, 0)
		local look = Vector3.new(1, 0, 0)
		local chosen, tries = SpawnView.Choose(root, look, function()
			return true
		end)
		Equal(tries, 1)
		Near(((chosen :: Vector3) - look).Magnitude, 0, 1e-9, "regard gardé")
		-- Mur derrière (caméra à X < -5 bouchée, cas de la cabane) : un regard qui met la caméra ailleurs.
		chosen, tries = SpawnView.Choose(root, look, function(_head: Vector3, camera: Vector3)
			return camera.X > -5
		end)
		True(tries > 1, "regard tourné")
		local _, camera = SpawnView.CameraPoint(root, chosen :: Vector3)
		True(camera.X > -5, "caméra dégagée")
		chosen, tries = SpawnView.Choose(root, look, function()
			return false
		end)
		Nil(chosen, "aucun regard")
		Equal(tries, #SpawnView.Steps)
		local flat = SpawnView.FlatLook(Vector3.new(0, 1, 0))
		Equal(flat, Vector3.new(0, 0, -1), "regard vertical : repli -Z")
	end)
end
