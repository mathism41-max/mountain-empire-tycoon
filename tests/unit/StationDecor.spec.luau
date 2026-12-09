--!strict
-- StationDecor.spec : décors visibles et quartiers de renommée (points 6.5 et 6.6, DEC-098) : modèle de chaque entrée (objet de coffre, base, aucun), placements par importance et par étape, emplacements du Réveil pris par le décor de leur bouton (ni pose, ni « Décorer pour moi »), budget de 2 000 instances, maisons des quartiers (8 par palier, noms des modèles, bascule proche / lointaine vers 60 m, sortie en 3 s). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local QuarterRules = require(ReplicatedStorage.Shared.Utilities.QuarterRules)
local StationDecorRules = require(ReplicatedStorage.Shared.Utilities.StationDecorRules)
local StationModelRules = require(ReplicatedStorage.Shared.Utilities.StationModelRules)
local StationModels = require(ReplicatedStorage.Shared.Config.StationModels)
local StationModelsTypes = require(ReplicatedStorage.Shared.Types.StationModels)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local S = StationModelsTypes.StudsPerMeter
local HERITAGE = StationModels.ById.Heritage

local function emptyModels(): StationModelsTypes.ModelsData
	return { model = 1, seen = 1, decor = {}, reserve = {} }
end

-- Premier objet du catalogue rangé sur un type d'emplacement donné (rang dans l'ordre figé, id).
local function catalogItemFor(slotType: string): (number?, string?)
	for index, id in Catalog.Order do
		local item = Catalog.ById[id]
		if item and item.slot == slotType then
			return index, id
		end
	end
	return nil, nil
end

local function reveilSlot(spec: StationModelsTypes.StationModelSpec, slotType: string): StationModelsTypes.DecorSlotSpec
	for _, slot in spec.slots do
		if slot.reveil ~= nil and slot.type == slotType then
			return slot
		end
	end
	error(`aucun emplacement du Réveil de type {slotType}`)
end

local function input(models: StationModelsTypes.ModelsData, stage: number, taken: { [string]: string }?): any
	return {
		data = models,
		spec = HERITAGE,
		stage = stage,
		owned = {},
		stars = {},
		cents = 1_000_000,
		priceOf = function(_kind: string): number?
			return 400
		end,
		taken = taken,
	}
end

return function(test: TestKit.TestFn)
	test("AssetFor : objet de coffre du bon type, base vendue, base sans modèle, rang vide", function()
		local index, id = catalogItemFor("PathLight")
		assert(index and id, "un objet de coffre PathLight au catalogue")
		local asset = StationDecorRules.AssetFor("PathLight", { object = index, base = 1, pinned = true })
		assert(asset, "objet de coffre")
		Equal(asset.source, "Collection")
		Equal(asset.name, id)
		Equal(StationDecorRules.CollectionAssetName(id), "MET_Collection_" .. id)
		Nil(StationDecorRules.AssetFor("Bench", { object = index, base = 1, pinned = true }), "mauvais type : rien")
		local base = StationDecorRules.AssetFor("Fir", { object = 0, base = 3, pinned = false })
		assert(base, "base sapin enneigé")
		Equal(base.source, "Base")
		Equal(base.name, "FirSnow")
		Nil(StationDecorRules.AssetFor("Garland", { object = 0, base = 1, pinned = false }), "fanions : pas de genre")
		Nil(StationDecorRules.AssetFor("Fir", { object = 0, base = 0, pinned = false }), "rang vide")
		Equal(
			StationDecorRules.AssetFor("Arch", { object = 0, base = 1, pinned = false }) ~= nil,
			true,
			"arche offerte"
		)
	end)

	test("Desired : emplacements OUVERTS remplis, par importance, positions en studs", function()
		local models = emptyModels()
		local firSlots = HERITAGE.slotsByType.Fir
		local list = {}
		for rank = 1, #firSlots do
			list[rank] = { object = 0, base = 1, pinned = false }
		end
		models.decor.Fir = list
		local atE0 = StationDecorRules.Desired(models, HERITAGE, 0, nil)
		local atE8 = StationDecorRules.Desired(models, HERITAGE, 8, nil)
		True(#atE0 < #atE8, "l'étape ouvre des emplacements")
		Equal(#atE8, #firSlots, "un placement par sapin")
		for position = 2, #atE8 do
			True(atE8[position - 1].importance <= atE8[position].importance, "ordre d'importance")
		end
		local first = atE8[1]
		local slot = HERITAGE.slotById[first.slotId]
		Equal(first.x, slot.x * S)
		Equal(first.z, slot.z * S)
		Equal(first.rot, slot.rot)
		Equal(first.key, "B:FirSmall")
	end)

	test(
		"Réveil : emplacement pris par le décor de son bouton -> ni rendu, ni pose, ni « Décorer pour moi »",
		function()
			local bench = reveilSlot(HERITAGE, "Bench")
			local legacy = { { kind = "Bench", x = bench.x * S + 0.5, z = bench.z * S - 0.5 } }
			local taken = StationDecorRules.TakenReveil(HERITAGE, 0, legacy)
			Equal(taken[bench.id], "Bench")
			local far =
				StationDecorRules.TakenReveil(HERITAGE, 0, { { kind = "Bench", x = bench.x * S + 5, z = bench.z * S } })
			Nil(far[bench.id], "trop loin : libre")
			local wrong =
				StationDecorRules.TakenReveil(HERITAGE, 0, { { kind = "Lamp", x = bench.x * S, z = bench.z * S } })
			Nil(wrong[bench.id], "autre type : libre")
			local models = emptyModels()
			models.decor.Bench = { { object = 0, base = 1, pinned = false } }
			local _, rank = StationModelRules.RankOf(HERITAGE, bench.id)
			Equal(rank, 1, "le banc du Réveil est le 1er banc du plan")
			Equal(
				#StationDecorRules.Desired(models, HERITAGE, 0, taken),
				#StationDecorRules.Desired(models, HERITAGE, 0, nil) - 1
			)
			local decision = StationModelRules.CheckSet(input(emptyModels(), 0, taken), bench.id, 0, 1)
			Equal(decision.refusal, "Busy")
			local plan = StationModelRules.AutoPlan(input(emptyModels(), 0, taken), "Fill")
			local free = StationModelRules.AutoPlan(input(emptyModels(), 0, nil), "Fill")
			Equal(plan.placed, free.placed - 1, "« Décorer pour moi » saute la place prise")
			Equal(plan.cost, free.cost - 400, "et ne la fait pas payer")
		end
	)

	test("Fit : budget d'instances, ordre gardé, modèle absent sans coût", function()
		Equal(StationModelsTypes.DecorInstanceBudget, 2000)
		local placements = {}
		for i = 1, 5 do
			table.insert(placements, {
				slotId = `S{i}`,
				slotType = "Fir",
				importance = i,
				asset = { source = "Base", name = "Tree" },
				key = "B:Tree",
				x = 0,
				z = 0,
				rot = 0,
			})
		end
		local costs = { 900, 900, 500, nil, 100 } :: { number? }
		local kept, dropped, total = StationDecorRules.Fit(placements :: any, function(p: any): number?
			return costs[p.importance]
		end, 2000)
		Equal(#kept, 3)
		Equal(kept[1].slotId, "S1")
		Equal(kept[3].slotId, "S5", "un petit tient encore après un gros écarté")
		Equal(dropped, 1)
		Equal(total, 1900)
		True(StationDecorRules.Ident(placements[1] :: any) == StationDecorRules.Ident(placements[2] :: any))
	end)

	test("quartiers : 8 maisons par palier ouvert, places du plan en studs, noms des modèles", function()
		Equal(#QuarterRules.Houses(HERITAGE, 5), 0, "aucun quartier avant le palier 6")
		Equal(#QuarterRules.Houses(HERITAGE, 6), 8)
		Equal(#QuarterRules.Houses(HERITAGE, 8), 24)
		local all = QuarterRules.Houses(HERITAGE, 10)
		Equal(#all, 40)
		local first = HERITAGE.quarters[1].houses[1]
		Equal(all[1].x, first.x * S)
		Equal(all[1].z, first.z * S)
		Equal(all[1].key, "1:" .. first.id)
		Equal(QuarterRules.AssetName("Q6_B", false), "MET_Village_Quarter6_B")
		Equal(QuarterRules.AssetName("Q10_A", true), "MET_Village_Quarter10_A_Far")
		Nil(QuarterRules.AssetName("Maison", false))
		for _, spec in StationModels.List do
			for _, house in QuarterRules.Houses(spec, 10) do
				True(QuarterRules.AssetName(house.variant, false) ~= nil, `{spec.id} {house.id} : variante lisible`)
			end
		end
	end)

	test("quartiers : bascule proche / lointaine vers 60 m avec hystérésis, sortie en 3 s", function()
		local edge = 60 * S
		True(not QuarterRules.WantFar(edge, false), "proche reste proche à 60 m")
		True(QuarterRules.WantFar(edge + 6 * S, false), "au-delà de 65 m : lointaine")
		True(QuarterRules.WantFar(edge, true), "lointaine reste lointaine à 60 m")
		True(not QuarterRules.WantFar(edge - 6 * S, true), "en deçà de 55 m : proche")
		local delay1, duration = QuarterRules.Rise(1, 8)
		local delay8 = QuarterRules.Rise(8, 8)
		Equal(delay1, 0)
		TestKit.Near(delay8 + duration, StationModelsTypes.QuarterRiseSeconds, 1e-9, "la 8e maison debout à 3 s")
	end)
end
