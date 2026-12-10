--!strict
-- Palier1Bois.spec : modèles du palier 1 « bois » de l'Art branchés le 2026-12-10 (DEC-077, fiche docs/reports/import-palier1-bois-2026-12-10.md) : tapis de l'école par version (V1Look, V1Rules.LookPaths), canon du 1er rang (SkillVisuals `prefer`), location niveau 1 (Buildings.Rental), pylône et perche du téléski greybox (TrackModels.CreateLift). Propriétaire : lead-luau-developer.
-- Les modèles vivent dans le place (ReplicatedStorage.MET_Assets, import en parallèle) : chaque test accepte les deux
-- cas (copie de l'Art ou repli) et vérifie ce qui doit tenir dans chacun. Écrite le 2026-12-10, NON exécutée à la
-- livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local SkillVisualRules = require(Shared.Utilities.SkillVisualRules)
local SkillVisuals = require(Shared.Config.SkillVisuals)
local TestKit = require(script.Parent.TestKit)
local TrackModels = require(Shared.Utilities.TrackModels)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local BOTTOM_HEIGHT, TOP_HEIGHT, PYLON_GROUND = 50, 120, 85

-- Ligne droite vers -Z (origine identité) : travers +X, câble montant à -X (comme DebutModels.spec).
local function liftShape(heritage: boolean?): TrackModels.LiftShape
	return {
		bottom = Vector2.new(0, 0),
		top = Vector2.new(0, -200),
		bottomHeight = BOTTOM_HEIGHT,
		topHeight = TOP_HEIGHT,
		pylons = { Vector2.new(0, -100) },
		pylonHeights = { PYLON_GROUND },
		heritage = heritage,
	}
end

local function childrenNamed(model: Instance, name: string): { Instance }
	local out = {}
	for _, child in model:GetChildren() do
		if child.Name == name then
			table.insert(out, child)
		end
	end
	return out
end

local function assetModel(path: string): Model?
	local asset = BuildingModels.FindAsset(path)
	return if asset and asset:IsA("Model") then asset else nil
end

-- Position d'un repère (Attachment sous « Markers ») dans le repère du pivot du modèle, nil s'il manque.
local function markerLocal(model: Model, name: string): Vector3?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == name then
			local host = descendant.Parent
			if host and host.Name == "Markers" then
				return model:GetPivot():PointToObjectSpace(descendant.WorldPosition)
			end
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("Palier1Bois : ordre d'essai des versions (voulue, puis la plus proche, la plus basse d'abord)", function()
		local by = { [1] = "A/One", [2] = "A/Two", [3] = "A/Three" }
		local function joined(list: { string }): string
			return table.concat(list, ",")
		end
		Equal(joined(V1Rules.LookPaths(by, 1)), "A/One,A/Two,A/Three")
		Equal(joined(V1Rules.LookPaths(by, 2)), "A/Two,A/One,A/Three")
		Equal(joined(V1Rules.LookPaths(by, 3)), "A/Three,A/Two,A/One")
		Equal(joined(V1Rules.LookPaths(by, 9)), "A/Three,A/Two,A/One", "bornée à 3")
		Equal(joined(V1Rules.LookPaths(by, 0 / 0)), "A/One,A/Two,A/Three", "NaN : version 1")
		Equal(joined(V1Rules.LookPaths({ [1] = "A/One", [3] = "A/Three" }, 2)), "A/One,A/Three", "trou")
		Equal(#V1Rules.LookPaths(nil, 1), 0, "sans versions : liste vide (modèle de repli)")
		Equal(joined(V1Rules.LookPaths({ [1] = "A/X", [2] = "A/X" }, 1)), "A/X", "sans doublon")
	end)

	test("Palier1Bois : tapis de l'école, 3 versions, l'actuel gardé en version 2 et en repli", function()
		local ground = V1Look.Buildings.School.ground :: V1Look.V1GroundLook
		local looks = ground.carpetLooks :: { [number]: string }
		True(looks ~= nil, "versions du tapis")
		Equal(looks[1], "School/MET_School_Carpet_A_Look1")
		Equal(looks[2], ground.carpet.asset, "version 2 = tapis actuel (rien supprimé)")
		Equal(looks[3], "School/MET_School_Carpet_A_Look3")
		Equal(ground.carpetVersion, 1, "DEC-077 : palier 1 en bois montré")
		True(#ground.carpet.boxes > 0, "blocs gris de repli")
		local signs = ground.carpetSigns or {}
		Equal(#signs, 2, "enseignes des versions 1 et 3")
		-- Contrat de remplacement (fiche) : mêmes repères que le tapis actuel, collisions de la bande.
		for version, path in looks do
			local model = if version ~= 2 then assetModel(path) else nil -- version 2 : déjà en jeu (V1School.spec)
			if model then
				for _, name in { "Belt_0", "Belt_1", "Belt_2", "Belt_3", "RideStart", "RideEnd", "Exit", "Queue_1" } do
					True(markerLocal(model, name) ~= nil, `tapis v{version} : repère {name}`)
				end
				local colliders = model:FindFirstChild("Colliders", true)
				True(colliders ~= nil and colliders:FindFirstChild("Belt_1") ~= nil, `tapis v{version} : bande solide`)
				local sign = signs[if version == 1 then 1 else 2]
				local board = model:FindFirstChild(sign.part, true)
				True(board ~= nil and board:IsA("BasePart"), `tapis v{version} : enseigne vierge {sign.part}`)
			end
		end
	end)

	test("Palier1Bois : canon du 1er rang (PIS-06) en palier 1, repli sur le canon de l'arbre", function()
		local visual = SkillVisuals.Visuals.PIS_06[1]
		Equal(visual.asset, "Tree/MET_Tree_SnowCannon", "modèle de repli inchangé")
		local prefer = visual.prefer or {}
		Equal(prefer[1], "Equipment/MET_Equip_SnowCannon_A_Look1")
		local size = SkillVisuals.AssetSizes[prefer[1]]
		True(size ~= nil, "taille du canon palier 1 (fiche)")
		local tree = SkillVisuals.AssetSizes["Tree/MET_Tree_SnowCannon"]
		local foot = SkillVisualRules.Footprint(visual)
		local treeOnly = SkillVisualRules.Footprint(SkillVisuals.Visuals.PIS_SA[1])
		True(foot.X >= treeOnly.X - 1e-9 and foot.Y >= treeOnly.Y - 1e-9, "emprise : le plus grand des deux modèles")
		True(tree.X >= (size :: Vector3).X, "le canon palier 1 tient dans l'emprise du canon de l'arbre")
		-- Les autres rangs gardent le canon de l'arbre.
		Nil(SkillVisuals.Visuals.PIS_SA[1].prefer)
		local model = assetModel(prefer[1])
		if model then
			for _, name in { "HeadPivot", "FanAxis", "Nozzle" } do
				True(markerLocal(model, name) ~= nil, `canon palier 1 : repère {name}`)
			end
			local art = BuildingModels.CreateFromAsset("Test", { prefer[1], visual.asset :: string }) :: Model
			True(art ~= nil, "copie du canon palier 1")
			art:Destroy()
		end
	end)

	test("Palier1Bois : location niveau 1 = palier 1, anciens modèles gardés en repli, enseigne", function()
		local spec = Buildings.Specs.Rental
		local assets = spec.assets or {}
		Equal(assets[1], "Buildings/MET_Building_Rental_L1_Look1")
		Equal(assets[2], "Buildings/MET_Building_Rental_L1_V3", "V3 gardée")
		Equal(assets[3], "Buildings/MET_Building_Rental_L1", "L1 gardée")
		local hasSign = false
		for _, sign in spec.signs or {} do
			if sign.part == "MET_Building_Rental_L1_Look1_Sign_BlockSand" then
				hasSign = true
				Equal(sign.text, "Location")
			end
		end
		True(hasSign, "enseigne « Location » du palier 1")
		local path = BuildingModels.AssetPathFor("Rental", 1, nil)
		if assetModel(assets[1]) then
			Equal(path, assets[1], "niveau 1 : palier 1 importé")
		else
			True(path ~= assets[1], "palier 1 absent : repli")
		end
		-- Niveau 2 : modèle du niveau 2 inchangé s'il est importé.
		if assetModel("Buildings/MET_Building_Rental_L2_V2") then
			Equal(BuildingModels.AssetPathFor("Rental", 2, nil), "Buildings/MET_Building_Rental_L2_V2")
		end
	end)

	test(
		"Palier1Bois : ligne du téléski greybox, pylône et perches de l'Art ou greybox, appuis inchangés",
		function()
			local names = TrackModels.TBarLineAssets
			local pylonAsset = TrackModels.FindAsset(names.Folder, names.Pylon)
			local hangerAsset = TrackModels.FindAsset(names.Folder, names.Hanger)
			local model = TrackModels.CreateLift(CFrame.identity, liftShape(nil))
			local pylon = model:FindFirstChild("Pylon_1")
			True(pylon ~= nil, "pylône présent")
			if pylonAsset then
				True((pylon :: Instance):IsA("Model"), "pylône de l'Art")
				Nil(model:FindFirstChild("Crossbar_1"), "traverse greybox remplacée")
				local up = markerLocal(pylon :: Model, "CableUp")
				True(up ~= nil, "repère CableUp")
				Near((up :: Vector3).X, -2.5, 0.05, "câble montant à -2,5 (côté -X de la ligne)")
				Near((up :: Vector3).Y, 12.3, 0.05, "galets à 12,3 = appui greybox")
				Near((pylon :: Model):GetPivot().Position.Y, PYLON_GROUND, 0.01, "pied du pylône au sol")
			else
				True((pylon :: Instance):IsA("BasePart"), "pylône greybox")
				True(model:FindFirstChild("Crossbar_1") ~= nil, "traverse greybox")
			end
			local hangers = childrenNamed(model, "Hanger")
			True(#hangers > 0, "perches fixes")
			if hangerAsset then
				for _, hanger in hangers do
					True(hanger:IsA("Model"), "perche de l'Art")
				end
				Equal(#childrenNamed(model, "Bar"), 0, "barres greybox remplacées")
				local cable = markerLocal(hangers[1] :: Model, "Cable")
				True(cable ~= nil, "repère Cable de la perche")
				Near((cable :: Vector3).Y, names.HangerDrop, 0.05, "pivot au bas de la barre")
			else
				Equal(#childrenNamed(model, "Bar"), #hangers, "une barre greybox par perche")
			end
			Equal(#childrenNamed(model, "CableUp"), 2, "câble montant : gare aval -> pylône -> gare amont")
			model:Destroy()
		end
	)

	test("Palier1Bois : téléski restauré, jamais le pylône ni la perche du palier 1", function()
		local model = TrackModels.CreateLift(CFrame.identity, liftShape(true))
		for _, hanger in childrenNamed(model, "Hanger") do
			True(hanger:IsA("BasePart"), "perches d'Émile (Parts), pas celles du palier 1")
		end
		local names = TrackModels.TBarLineAssets
		for _, d in model:GetDescendants() do
			True(string.find(d.Name, names.Pylon, 1, true) == nil, `aucune pièce du pylône palier 1 : {d.Name}`)
		end
		model:Destroy()
	end)
end
