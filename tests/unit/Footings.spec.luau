--!strict
-- Footings.spec : fondation de pierre automatique (retour du test PS5 du 2026-12-08, bâtiments dans le vide du côté qui descend) : regroupement des cases (PlanColumns, pur), colonnes sous un modèle synthétique sur terrain en pente (hauteur injectée), terrain plat sans colonne, modèle suspendu ignoré, terrasse hors emprise couverte, fondation existante sans doublon, idempotence, pièces ignorées, couleur de la palette Stone. Propriétaire : lead-luau-developer.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingModels = require(ReplicatedStorage.Shared.Utilities.BuildingModels)
local Footings = require(ReplicatedStorage.Shared.Utilities.Footings)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function box(parent: Instance, name: string, size: Vector3, center: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(center)
	part.Parent = parent
	return part
end

-- Bâtiment synthétique : base 24 x 1 x 16 dont le dessous est à y = 10, pivot au dessous (0, 10, 0).
local function building(): Model
	local model = Instance.new("Model")
	model.Name = "FootingTest"
	box(model, "Base", Vector3.new(24, 1, 16), Vector3.new(0, 10.5, 0))
	model.WorldPivot = CFrame.new(0, 10, 0)
	return model
end

local function columnsOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child.Name == Footings.PartName and child:IsA("BasePart") then
			table.insert(list, child)
		end
	end
	return list
end

-- Terrain en pente : 10 au bord gauche (x = -12), -2 au bord droit (x = 12).
local function slope(x: number, _z: number, _fromY: number): number?
	return 10 - 0.5 * (x + 12)
end

local function flat(height: number): Footings.GroundFn
	return function(_x: number, _z: number, _fromY: number): number?
		return height
	end
end

local function cell(ix: number, iz: number, bottom: number, ground: number?): Footings.Cell
	return { ix = ix, iz = iz, bottom = bottom, ground = ground, groundMax = ground }
end

return function(test: TestKit.TestFn)
	test("PlanColumns : rangées de cases voisines de même niveau, une colonne par rangée", function()
		local columns = Footings.PlanColumns({
			cell(0, 0, 10, 0),
			cell(1, 0, 10, 0),
			cell(2, 0, 10, 0),
			cell(4, 0, 10, 0), -- case 3 absente : rangée séparée
			cell(0, 1, 10, 9.9), -- écart 0,1 : déjà posée sur le sol, aucune colonne
			cell(1, 1, 10, nil), -- pas de terrain mesuré
		})
		Equal(#columns, 2, "deux rangées")
		Equal(columns[1].ix0, 0)
		Equal(columns[1].ix1, 2)
		Equal(columns[1].iz, 0)
		Equal(columns[2].ix0, 4)
		Equal(columns[2].ix1, 4)
	end)

	test("PlanColumns : le niveau du dessous et le dénivelé coupent la rangée (escalier)", function()
		local byLevel = Footings.PlanColumns({ cell(0, 0, 10, 0), cell(1, 0, 13, 3) })
		Equal(#byLevel, 2, "terrasse 3 studs plus haut : colonne séparée")
		local bySlope = Footings.PlanColumns({ cell(0, 0, 10, 0), cell(1, 0, 10, 5) })
		Equal(#bySlope, 2, "dénivelé de 5 studs : marche")
		local gentle = Footings.PlanColumns({ cell(0, 0, 10, 1), cell(1, 0, 10, 0), cell(2, 0, 10, 0.5) })
		Equal(#gentle, 1, "dénivelé de 1 stud : une seule colonne")
		Equal(gentle[1].ground, 0, "descend jusqu'au point le plus bas de la rangée")
	end)

	test("Apply : bâtiment en pente = colonnes de pierre jusqu'au terrain, plus aucun écart", function()
		local model = building()
		local before = Footings.Measure(model, slope)
		True(before.gap > 10, `écart avant : {before.gap}`)
		local report = Footings.Apply(model, slope)
		True(report.parts > 0 and report.parts <= 24, `colonnes : {report.parts}`)
		True(report.gap > 10, "écart AVANT fondation")
		local columns = columnsOf(model)
		Equal(#columns, report.parts)
		local lowest = math.huge
		for _, column in columns do
			lowest = math.min(lowest, column.Position.Y - column.Size.Y / 2)
			True(column.Anchored, "ancrée")
			True(
				column.Position.Y + column.Size.Y / 2 <= 10.3 + 1e-3,
				"haut de la colonne : dans la base, pas au-dessus"
			)
		end
		True(lowest <= -2.4, `la colonne la plus basse atteint le terrain le plus bas : {lowest}`)
		local after = Footings.Measure(model, slope)
		True(after.gap <= Footings.ReportGap, `écart après : {after.gap}`)
		True(not after.lifted)
		True(CollectionService:HasTag(model, Footings.Tag), "tag")
		Equal(model:GetAttribute(Footings.PartsAttribute), report.parts)
		model:Destroy()
	end)

	test("Apply : terrain plat sous le bas = aucune pièce ajoutée", function()
		local model = building()
		local report = Footings.Apply(model, flat(9.9))
		Equal(report.parts, 0)
		Equal(#columnsOf(model), 0)
		model:Destroy()
	end)

	test("Apply : bas du modèle très au-dessus du sol (étage, toit) = suspendu, ignoré", function()
		local model = building()
		local report = Footings.Apply(model, flat(-50))
		True(report.lifted, "suspendu")
		Equal(report.parts, 0)
		Equal(Footings.Measure(model, flat(-50)).gap, 0, "non mesuré")
		model:Destroy()
	end)

	test("Apply : idempotent (un 2e appel remplace les colonnes, n'en ajoute pas)", function()
		local model = building()
		local first = Footings.Apply(model, slope)
		local second = Footings.Apply(model, slope)
		Equal(second.parts, first.parts)
		Equal(#columnsOf(model), first.parts)
		model:Destroy()
	end)

	test("Apply : une terrasse qui dépasse de l'emprise est couverte aussi", function()
		local model = Instance.new("Model")
		box(model, "Base", Vector3.new(16, 1, 16), Vector3.new(0, 10.5, 0))
		box(model, "Terrace", Vector3.new(8, 1, 16), Vector3.new(12, 11, 0)) -- x de 8 à 16, dessous à 10,5
		model.WorldPivot = CFrame.new(0, 10, 0)
		local report = Footings.Apply(model, flat(7))
		True(report.parts > 0, "colonnes posées")
		local farthest = -math.huge
		for _, column in columnsOf(model) do
			farthest = math.max(farthest, column.Position.X + column.Size.X / 2)
		end
		True(farthest >= 15.5, `la colonne suit la terrasse jusqu'à x = 16 : {farthest}`)
		True(Footings.Measure(model, flat(7)).gap <= Footings.ReportGap)
		model:Destroy()
	end)

	test("Apply : la fondation existante (BuildingModels.AddFoundation) compte, aucun doublon", function()
		local model = building()
		box(model, Footings.OldFoundationName, Vector3.new(23.6, 20, 15.6), Vector3.new(0, 0, 0)) -- de -10 à 10
		local report = Footings.Apply(model, slope)
		Equal(report.parts, 0, "déjà couvert")
		True(Footings.Measure(model, slope).gap <= Footings.ReportGap)
		model:Destroy()
	end)

	test("Apply : badge de niveau, pièce invisible sans collision et toit ne comptent pas", function()
		local model = building()
		local badge = box(model, Footings.BadgeName, Vector3.new(2, 2, 2), Vector3.new(0, -30, 0))
		badge.CanCollide = false
		local marker = box(model, "Marker", Vector3.new(1, 1, 1), Vector3.new(0, -30, 0))
		marker.Transparency = 1
		marker.CanCollide = false
		box(model, "Roof", Vector3.new(24, 1, 16), Vector3.new(0, 30.5, 0))
		local report = Footings.Apply(model, flat(9.9))
		Equal(report.parts, 0, "le bas du modèle reste la base")
		local sloped = Footings.Apply(model, slope)
		True(sloped.parts > 0 and not sloped.lifted)
		for _, column in columnsOf(model) do
			True(column.Position.Y < 11, "aucune colonne partant du toit")
		end
		model:Destroy()
	end)

	test("Apply : pivot tourné, les colonnes suivent l'orientation du modèle", function()
		local model = building()
		model.WorldPivot = CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0)
		local ground = function(_x: number, z: number, _fromY: number): number?
			return 10 - 0.5 * (z + 12)
		end
		local report = Footings.Apply(model, ground)
		True(report.parts > 0, "colonnes")
		for _, column in columnsOf(model) do
			local look = column.CFrame.LookVector
			True(math.abs(look.X) > 0.99 or math.abs(look.Z) > 0.99, "alignée sur les axes du pivot")
		end
		model:Destroy()
	end)

	test("couleur de la palette Stone, matière ardoise, constantes bornées", function()
		Equal(Footings.Color, BuildingModels.Colors.Stone)
		Equal(Footings.Material, Enum.Material.Slate)
		True(Footings.MaxHeight >= 30 and Footings.MaxCellsAxis <= 12, "budget de pièces borné")
		True(Footings.ReportGap == 0.5, "seuil du contrôle MET_Debug Footings : 0,5 stud")
	end)
end
