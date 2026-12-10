--!strict
-- CameraShell.spec : 3e Play du 2026-12-10. (1) Caméra dans les modèles (portique, guichet, panneau d'accueil) : pièces retenues comme « coques de caméra » (Utilities/CameraShellRules). (2) Tapis du guichet décalé : centre de la boîte des pièces visibles (BuildGeometry.BoundsCenter) qui recale le caillebotis sur le point CounterMat. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. Écrite le 2026-12-10, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local CameraShellRules = require(Shared.Utilities.CameraShellRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil

local R = CameraShellRules

local function candidate(
	name: string,
	transparency: number,
	size: Vector3,
	ancestors: { string }?
): CameraShellRules.Candidate
	return { name = name, transparency = transparency, size = size, ancestors = ancestors or {} }
end

return function(test: TestKit.TestFn)
	test("coques de caméra : grosses pièces opaques de l'Art retenues", function()
		Equal(R.Qualifies(candidate("MET_Wake_StationSign_Timber", 0, Vector3.new(19, 11.8, 2.6), { "Asset" })), true)
		Equal(R.Qualifies(candidate("MET_Building_Counter_L1_BlockDark", 0, Vector3.new(8.5, 9, 9))), true)
		Equal(R.Qualifies(candidate("MET_Wake_StationSign_Sign_Night", 0, Vector3.new(12, 2, 0.2))), true)
		-- Toits greybox des niveaux 2 à 4 (pièces sans collision) : retenus aussi.
		Equal(R.Qualifies(candidate("RoofFront", 0, Vector3.new(9.75, 0.3, 4.25))), true)
	end)

	test("coques de caméra : vitres, lumières, repères, collisions, tapis et petites pièces exclus", function()
		local big = Vector3.new(6, 6, 6)
		Equal(R.Qualifies(candidate("MET_Building_Counter_L1_Pane", 0.45, big)), false, "vitre transparente")
		Equal(R.Qualifies(candidate("MET_Wake_StationSign_Glass", 0, big)), false, "verre (s'allume la nuit)")
		Equal(R.Qualifies(candidate("MET_Building_Counter_L1_Light", 0, big)), false, "lanterne")
		Equal(R.Qualifies(candidate("MET_Building_Counter_L1_Anchor", 0, big)), false, "repère d'ancrage")
		Equal(R.Qualifies(candidate("Desk", 1, big, { "Colliders" })), false, "collision invisible")
		Equal(R.Qualifies(candidate("Desk", 0, big, { "Colliders" })), false, "dossier Colliders exclu même opaque")
		Equal(R.Qualifies(candidate("Markers", 0, big)), false)
		Equal(R.Qualifies(candidate("MET_Building_Counter_Mat_L1_BlockLight", 0, big, { "Asset", "Mat" })), false)
		Equal(R.Qualifies(candidate("Mat", 0, Vector3.new(4, 0.125, 3))), false, "tapis greybox")
		Equal(R.Qualifies(candidate("LightHolder", 0, big, { "CounterLamp" })), false)
		Equal(R.Qualifies(candidate("Bolt", 0, Vector3.new(1, 1, 1))), false, "trop petite")
		Equal(R.Qualifies(candidate("Board", 0.25, big)), false, "seuil de transparence de la caméra Roblox")
		Equal(R.Qualifies(candidate("Board", 0 / 0, big)), false, "transparence illisible")
		Equal(R.Qualifies(candidate("Board", 0, Vector3.new(0 / 0, 4, 4))), false, "taille illisible")
	end)

	test("coques de caméra : seules les pièces proches du sujet sont activées", function()
		local focus = Vector3.new(0, 5, 0)
		Equal(R.InRange(focus, Vector3.new(30, 5, 0), Vector3.new(2, 2, 2)), true)
		Equal(R.InRange(focus, Vector3.new(R.RADIUS + 20, 5, 0), Vector3.new(2, 2, 2)), false)
		-- Une grande pièce dont le centre est un peu au-delà du rayon reste prise (son bord est proche).
		Equal(R.InRange(focus, Vector3.new(R.RADIUS + 5, 5, 0), Vector3.new(19, 12, 3)), true)
		Equal(R.InRange(focus, Vector3.new(0 / 0, 5, 0), Vector3.new(2, 2, 2)), false)
	end)

	test("tapis du guichet : centre de la boîte des pièces visibles", function()
		Nil(BuildGeometry.BoundsCenter({}))
		-- Caillebotis de 4 x 3 studs : lames (BlockLight) et traverses (BlockTimber) autour du pivot.
		local placed = CFrame.new(-950, 6, -1692)
		local centered = BuildGeometry.BoundsCenter({
			{ cframe = placed * CFrame.new(0, 0.145, 0), size = Vector3.new(4, 0.11, 3) },
			{ cframe = placed * CFrame.new(0, 0.045, -1.05), size = Vector3.new(4, 0.09, 0.44) },
			{ cframe = placed * CFrame.new(0, 0.045, 1.05), size = Vector3.new(4, 0.09, 0.44) },
		})
		True(centered ~= nil)
		if centered then
			Near(centered.X, -950, 1e-6)
			Near(centered.Z, -1692, 1e-6)
		end
		-- Maillage décalé de 2,5 studs par rapport au pivot : le recalage XZ attendu est de 2,5 studs.
		local shifted =
			BuildGeometry.BoundsCenter({ { cframe = placed * CFrame.new(2.5, 0.1, 0), size = Vector3.new(4, 0.2, 3) } })
		True(shifted ~= nil)
		if shifted then
			local shift = Vector3.new(placed.X - shifted.X, 0, placed.Z - shifted.Z)
			Near(shift.Magnitude, 2.5, 1e-6)
			Near(shift.X, -2.5, 1e-6)
		end
		-- Pièce tournée d'un quart de tour : sa largeur en X devient sa profondeur (2), d'où un centre à -0,5 (sans la
		-- rotation, ce serait 0).
		local turned = BuildGeometry.BoundsCenter({
			{ cframe = CFrame.new(10, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), size = Vector3.new(4, 1, 2) },
			{ cframe = CFrame.new(-10, 0, 0), size = Vector3.new(4, 1, 2) },
		})
		True(turned ~= nil)
		if turned then
			Near(turned.X, -0.5, 1e-6, "bords -12 et 11")
			Near(turned.Z, 0, 1e-6)
		end
		Nil(BuildGeometry.BoundsCenter({ { cframe = CFrame.new(0 / 0, 0, 0), size = Vector3.new(1, 1, 1) } }))
	end)
end
