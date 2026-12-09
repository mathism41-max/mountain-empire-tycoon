--!strict
-- StationModelRequests.spec : validateurs des Remotes des modèles de station (nombre exact d'arguments, bornes du format, aucune valeur du client acceptée hors intention) et entrées du catalogue Network (débit déclaré, sens, genre). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local StationModelRequests = require(ReplicatedStorage.Shared.Utilities.StationModelRequests)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True
local V = StationModelRequests.Validators

local NAMES = { "BuildKind", "ModelAdopt", "DecorSet", "DecorClear", "DecorAuto", "DecorAutoPreview" }

return function(test: TestKit.TestFn)
	test(
		"catalogue : 6 intentions ToServer avec débit, ModelsState ToClient, DecorAutoPreview RemoteFunction",
		function()
			for _, name in NAMES do
				local spec = Network.Remotes[name]
				assert(spec, name)
				Equal(spec.direction, "ToServer", name)
				True(spec.rateLimit ~= nil, `{name} : débit déclaré`)
				True(V[name] ~= nil, `{name} : validateur`)
				Equal((Network.Names :: any)[name], name)
			end
			Equal(Network.Remotes.DecorAutoPreview.kind, "RemoteFunction")
			Equal(Network.Remotes.ModelsState.direction, "ToClient")
			local adopt = Network.Remotes.ModelAdopt.rateLimit :: any
			Equal(adopt.capacity, 1, "1 changement de modèle en rafale")
			True(adopt.refillPerSecond <= 1 / 20 + 1e-9, "1 / 20 s au plus")
			Equal(ClientContract.PlayerAttributes.StationModel, "StationModel")
		end
	)

	test("BuildKind / ModelAdopt : ensembles fermés, un seul argument", function()
		True(V.BuildKind("Rental"))
		True(V.BuildKind("KidsSledRun"))
		True(not V.BuildKind("Cafe"), "genre hors modèle")
		True(not V.BuildKind("Rental", 1), "argument en trop")
		True(not V.BuildKind())
		True(V.ModelAdopt("Heritage"))
		True(V.ModelAdopt("WholeValley"))
		True(not V.ModelAdopt("heritage"))
		True(not V.ModelAdopt(1))
		True(not V.ModelAdopt("Heritage", "x"))
	end)

	test("DecorSet : (slot, index > 0) ou (slot, 0, baseKey) ; rien d'autre", function()
		True(V.DecorSet("Bench_04", 12))
		True(V.DecorSet("Fir_01", 0, "FirSmall"))
		True(not V.DecorSet("Fir_01", 0), "base sans clé")
		True(not V.DecorSet("Fir_01", 12, "FirSmall"), "objet de coffre avec une clé de base")
		True(not V.DecorSet("Fir_01", 0, "Castle"), "clé de base inconnue")
		True(not V.DecorSet("Fir_01", -1))
		True(not V.DecorSet("Fir_01", 1.5))
		True(not V.DecorSet("Fir_01", 0 / 0))
		True(not V.DecorSet("Fir_01", 257), "au-delà de l'ordre figé")
		True(not V.DecorSet("Fir 01", 3), "caractère interdit")
		True(not V.DecorSet(string.rep("a", 40), 3), "identifiant trop long")
		True(not V.DecorSet({}, 3))
		True(not V.DecorSet("Fir_01", 3, nil, nil), "argument en trop")
	end)

	test("DecorClear / DecorAuto / DecorAutoPreview", function()
		True(V.DecorClear("Lamp_02"))
		True(not V.DecorClear("Lamp_02", 1))
		True(not V.DecorClear(""))
		for _, name in { "DecorAuto", "DecorAutoPreview" } do
			True(V[name]("Fill"))
			True(V[name]("Redo"))
			True(not V[name]("All"))
			True(not V[name]())
			True(not V[name]("Fill", 2))
		end
	end)

	test("BaseIndex : clé de base -> rang dans le type", function()
		Equal(StationModelRequests.BaseIndex("Fir", "FirSmall"), 1)
		Equal(StationModelRequests.BaseIndex("SmallDecor", "SkiRack"), 3)
		Equal(StationModelRequests.BaseIndex("Bench", "FirSmall"), nil, "clé d'un autre type")
		Equal(StationModelRequests.BaseIndex("Nope", "Bench"), nil)
	end)
end
