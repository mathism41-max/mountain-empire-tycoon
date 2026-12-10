--!strict
-- DebutModels.spec : modèles de l'Art du tout début branchés le 2026-12-10 (docs/reports/import-debut-2026-12-10.md) : gares du téléski palier 1 (TrackModels.CreateLift), panneau d'accueil version 1 (LookRules.FixtureAssets), contrat des repères du guichet niveau 1 et de son tapis (CounterService). Propriétaire : lead-luau-developer.
-- Les modèles vivent dans le place (ReplicatedStorage.MET_Assets, v469) : chaque test accepte les deux cas (copie de
-- l'Art ou repli greybox) et vérifie ce qui doit tenir dans chacun.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Characters = require(Shared.Config.Characters)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local LookRules = require(Shared.Utilities.LookRules)
local TestKit = require(script.Parent.TestKit)
local TrackModels = require(Shared.Utilities.TrackModels)
local World = require(Shared.Config.World)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local BOTTOM_HEIGHT, TOP_HEIGHT = 50, 120

-- Ligne droite vers -Z (origine identité) : travers +X (`side`), câble montant à -X, gares sans rotation.
local function liftShape(heritage: boolean?): TrackModels.LiftShape
	return {
		bottom = Vector2.new(0, 0),
		top = Vector2.new(0, -200),
		bottomHeight = BOTTOM_HEIGHT,
		topHeight = TOP_HEIGHT,
		pylons = { Vector2.new(0, -100) },
		pylonHeights = { 85 },
		heritage = heritage,
	}
end

local function childNamed(model: Instance, name: string): Instance?
	return model:FindFirstChild(name)
end

local function count(model: Instance, name: string): number
	local n = 0
	for _, child in model:GetChildren() do
		if child.Name == name then
			n += 1
		end
	end
	return n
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

local function assetModel(path: string): Model?
	local asset = BuildingModels.FindAsset(path)
	return if asset and asset:IsA("Model") then asset else nil
end

-- Collisions d'une gare de l'Art : seules les Parts du dossier « Colliders » sont solides (et invisibles).
local function checkStationCollisions(station: Instance, label: string)
	local colliders = 0
	for _, descendant in station:GetDescendants() do
		if descendant:IsA("BasePart") then
			local parentName = if descendant.Parent then descendant.Parent.Name else ""
			True(descendant.Anchored, `{label} : {descendant.Name} ancrée`)
			if parentName == "Colliders" then
				colliders += 1
				True(descendant.CanCollide, `{label} : {descendant.Name} solide`)
				Equal(descendant.Transparency, 1, `{label} : {descendant.Name} invisible`)
			else
				True(not descendant.CanCollide, `{label} : {descendant.Name} traversable`)
			end
		end
	end
	True(colliders > 0, `{label} : boîtes de collision gardées`)
end

return function(test: TestKit.TestFn)
	test("DebutModels : panneau d'accueil version 1 = rondins, jamais vendu sur une plaque", function()
		local byVersion = LookRules.FixtureAssets.WelcomeSign
		Equal(byVersion[1][1], "Signage/MET_Sign_Welcome_A_Look1")
		Equal(byVersion[2][1], "Signage/MET_Sign_Welcome_A_Look2")
		Equal(byVersion[3][1], "Signage/MET_Sign_Welcome_A")
		local sign = LookRules.Target("WelcomeSign") :: any
		local function everything(_path: string): boolean
			return true
		end
		True(not LookRules.ModelAvailable(sign, 1, everything), "version 1 : modèle de départ, aucune plaque")
		True(LookRules.ModelAvailable(sign, 2, everything), "version 2 : plaque inchangée")
		local asset = assetModel(byVersion[1][1])
		if asset then
			local board = asset:FindFirstChild("MET_Sign_Welcome_A_Look1_Sign_BlockLight", true)
			True(board ~= nil and board:IsA("BasePart"), "planche vierge (texte « Bienvenue » posé par le jeu)")
			local model = BuildingModels.CreateFromAsset("WelcomeSign", byVersion[1], {
				{
					part = "MET_Sign_Welcome_A_Look1_Sign_BlockLight",
					text = "Bienvenue",
					facing = Vector3.new(0, 0, -1),
				},
			}) :: Model
			True(model ~= nil, "copie de l'Art")
			local copy = model:FindFirstChild("MET_Sign_Welcome_A_Look1_Sign_BlockLight", true)
			local gui = if copy then copy:FindFirstChildOfClass("SurfaceGui") else nil
			True(gui ~= nil, "texte posé sur la planche")
			model:Destroy()
		end
	end)

	test("DebutModels : gares du téléski de l'Art (palier 1) ou greybox, câbles et perches inchangés", function()
		local names = TrackModels.TBarStationAssets
		local hasBottom = TrackModels.FindAsset(names.Folder, names.Bottom) ~= nil
		local hasTop = TrackModels.FindAsset(names.Folder, names.Top) ~= nil
		local model = TrackModels.CreateLift(CFrame.identity, liftShape(nil))
		local bottom = childNamed(model, "BottomStation")
		local top = childNamed(model, "TopStation")
		if hasBottom then
			True(bottom ~= nil and bottom:IsA("Model"), "gare aval de l'Art")
			for _, greybox in { "BottomBase", "BottomHouse", "BottomRoof" } do
				Nil(childNamed(model, greybox), `{greybox} remplacé`)
			end
			checkStationCollisions(bottom :: Instance, "gare aval")
			local station = bottom :: Model
			-- Poulie à la hauteur du câble des gares, gorge sous les câbles du code (montant à -X, descendant à +X).
			local wheel = markerLocal(station, "Bullwheel")
			local up = markerLocal(station, "CableUp")
			True(wheel ~= nil and up ~= nil, "repères Bullwheel et CableUp")
			Near((wheel :: Vector3).Y, 8, 0.05, "poulie à 8 studs")
			Near((up :: Vector3).X, -2.5, 0.05, "câble montant à -2,5")
			Near(station:GetPivot().Position.Y, BOTTOM_HEIGHT, 0.01, "pivot au sol de la gare aval")
			local light = station:FindFirstChild("StationWindowLight")
			True(light ~= nil, "lumière de nuit à la fenêtre du perchman")
			Equal((light :: Instance):GetAttribute("Kind"), "Lamp", "genre Lamp (budget de la vallée)")
			local pointLight = (light :: Instance):FindFirstChildWhichIsA("PointLight", true)
			True(pointLight ~= nil and not (pointLight :: PointLight).Enabled, "éteinte jusqu'à la nuit")
		else
			Nil(bottom, "pas de gare de l'Art sans modèle importé")
			Equal(count(model, "BottomHouse"), 1, "greybox de la gare aval")
		end
		if hasTop then
			True(top ~= nil and top:IsA("Model"), "gare amont de l'Art")
			for _, greybox in { "TopBase", "TopHouse", "TopRoof" } do
				Nil(childNamed(model, greybox), `{greybox} remplacé`)
			end
			checkStationCollisions(top :: Instance, "gare amont")
			local wheel = markerLocal(top :: Model, "Bullwheel")
			Near((wheel :: Vector3).Y, 8, 0.05, "poulie amont à 8 studs")
		else
			Nil(top, "pas de gare amont de l'Art sans modèle importé")
			Equal(count(model, "TopHouse"), 1, "greybox de la gare amont")
		end
		-- Câbles, pylônes et perches : toujours là, quelle que soit la gare.
		Equal(count(model, "CableUp"), 2, "câble montant : gare aval -> pylône -> gare amont")
		Equal(count(model, "CableDown"), 2)
		True(model:FindFirstChild("Pylon_1") ~= nil, "pylône greybox")
		True(count(model, "Hanger") > 0, "perches fixes")
		-- Personnalisation des couleurs (LiftService) : emplacements toujours présents, sans erreur.
		True(BuildingModels.ApplyColors(model, { 0, 0, 0 }) > 0, "pièces recolorables")
		model:Destroy()
	end)

	test("DebutModels : gare de l'Art recolorée par ses pièces _BlockDark / _BlockLight", function()
		local names = TrackModels.TBarStationAssets
		if TrackModels.FindAsset(names.Folder, names.Bottom) == nil then
			return -- modèle non importé : couvert par le greybox (test précédent)
		end
		local model = TrackModels.CreateLift(CFrame.identity, liftShape(nil))
		local station = model:FindFirstChild("BottomStation") :: Instance
		local slots: { [number]: number } = {}
		for _, descendant in station:GetDescendants() do
			local slot = descendant:GetAttribute(CustomizeRules.SlotAttribute)
			if typeof(slot) == "number" then
				slots[slot] = (slots[slot] or 0) + 1
				local suffix = if slot == 1 then "_BlockDark" else "_BlockLight"
				Equal(string.sub(descendant.Name, -#suffix), suffix, `emplacement {slot} : {descendant.Name}`)
			end
		end
		True((slots[1] or 0) > 0, "murs (emplacement 1)")
		True((slots[2] or 0) > 0, "toit (emplacement 2)")
		Nil(slots[3], "socle : pas d'emplacement (pierre et fer du palier 1)")
		model:Destroy()
	end)

	test("DebutModels : téléski restauré, jamais de gare aval de l'Art (poulie d'Émile)", function()
		local model = TrackModels.CreateLift(CFrame.identity, liftShape(true))
		Nil(model:FindFirstChild("BottomStation"), "gare aval remplacée par la poulie")
		Nil(model:FindFirstChild("BottomHouse"))
		local names = TrackModels.TBarStationAssets
		local hasTop = TrackModels.FindAsset(names.Folder, names.Top) ~= nil
		Equal(model:FindFirstChild("TopStation") ~= nil, hasTop, "gare amont de l'Art si importée")
		model:Destroy()
	end)

	test("DebutModels : contrat du guichet niveau 1 et de son tapis (repères, enseigne, collisions)", function()
		local counter = assetModel("Buildings/MET_Building_Counter_L1")
		if counter then
			-- Léa : repère Staff = Config/Characters.StaffPlaces.Tickets (mètres -> studs), sur le plancher.
			local place = Characters.StaffPlaces.Tickets
			local staff = markerLocal(counter, "Staff")
			True(staff ~= nil, "repère Staff")
			Near((staff :: Vector3).X, place.offset.X * World.StudsPerMeter, 0.05, "Léa : x")
			Near((staff :: Vector3).Z, place.offset.Y * World.StudsPerMeter, 0.05, "Léa : derrière le bureau")
			True((staff :: Vector3).Y >= 0 and (staff :: Vector3).Y < 0.5, "Léa : sur le plancher")
			local calendar = markerLocal(counter, "Calendar")
			True(calendar ~= nil and (calendar :: Vector3).X > 4, "calendrier du secret : paroi +X")
			True(markerLocal(counter, "Lamp") ~= nil, "repère de la lanterne")
			local board = counter:FindFirstChild("MET_Building_Counter_L1_Sign_BlockLight", true)
			True(board ~= nil and board:IsA("BasePart"), "enseigne vierge (« Billets » posé par le jeu)")
			local colliders = counter:FindFirstChild("Colliders", true)
			True(colliders ~= nil and #(colliders :: Instance):GetChildren() > 0, "boîtes de collision")
			for _, descendant in counter:GetDescendants() do
				if descendant:IsA("MeshPart") then
					True(not descendant.CanCollide, `{descendant.Name} : aucune MeshPart ne collisionne`)
				end
			end
		end
		local mat = assetModel("Buildings/MET_Building_Counter_Mat_L1")
		if mat then
			-- Emprise des MeshParts seules (la Part « Markers » de la finition ne compte pas).
			local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
			for _, descendant in mat:GetDescendants() do
				if descendant:IsA("MeshPart") then
					local corner = descendant.Size / 2
					low = low:Min(descendant.Position - corner)
					high = high:Max(descendant.Position + corner)
				end
			end
			local size = high - low
			Near(size.X, 4, 0.1, "tapis : même largeur que le greybox")
			Near(size.Z, 3, 0.1, "tapis : même profondeur")
			True(size.Y < 0.5, "tapis à plat")
			local copy = BuildingModels.CreateFromAsset("Mat", { "Buildings/MET_Building_Counter_Mat_L1" }) :: Model
			True(copy ~= nil, "copie du tapis")
			copy:Destroy()
		end
	end)
end
