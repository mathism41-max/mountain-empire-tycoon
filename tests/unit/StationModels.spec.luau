--!strict
-- StationModels.spec : Config/StationModels (DEC-098, MODELES_STATION §2, §3, §10 critères 4, 11 et 20) : 10 plans, 180 emplacements chacun, mêmes totaux et monuments à chaque étape (T3), emplacements du Réveil fixes, aucun chevauchement entre emplacements, bâtiments du gabarit, 5 quartiers de 8 maisons, et points fixes de l'histoire libres (empreintes, 6 pierres, vieux garage, gravures). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StationModels = require(ReplicatedStorage.Shared.Config.StationModels)
local StationModelsTypes = require(ReplicatedStorage.Shared.Types.StationModels)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local SPM = StationModelsTypes.StudsPerMeter

-- Demi-diagonale de l'emprise d'un type (m) : rayon du cercle qui la contient.
local function radius(slotType: string): number
	local fp = StationModelsTypes.Footprints[slotType]
	return math.sqrt(fp.w * fp.w + fp.d * fp.d) / 2 / SPM
end

local function distanceTo(reserve: StationModels.StoryReserve, p: Vector2): number
	if reserve.kind == "disc" then
		return (p - reserve.a).Magnitude
	elseif reserve.kind == "rect" then
		local b = reserve.b :: Vector2
		local dx = math.max(reserve.a.X - p.X, 0, p.X - b.X)
		local dz = math.max(reserve.a.Y - p.Y, 0, p.Y - b.Y)
		return math.sqrt(dx * dx + dz * dz)
	end
	local b = reserve.b :: Vector2
	local v = b - reserve.a
	local t = math.clamp((p - reserve.a):Dot(v) / v:Dot(v), 0, 1)
	return (p - (reserve.a + v * t)).Magnitude
end

-- Rectangle (m) d'un emplacement tourné à son cran (0 / 6 / 12 / 18).
local function rect(slot: StationModelsTypes.DecorSlotSpec): (number, number, number, number)
	local fp = StationModelsTypes.Footprints[slot.type]
	local w, d = fp.w, fp.d
	if slot.rot == 6 or slot.rot == 18 then
		w, d = d, w
	end
	return slot.x - w / 2 / SPM, slot.z - d / 2 / SPM, slot.x + w / 2 / SPM, slot.z + d / 2 / SPM
end

return function(test: TestKit.TestFn)
	test("10 plans, numéros 1 à 10, identifiants et déblocages de MODELES_STATION §2.1", function()
		Equal(#StationModels.List, StationModelsTypes.ModelCount, "10 modèles")
		local expected = {
			"Heritage",
			"BuvetteStreet",
			"OldStation",
			"TwoBanks",
			"FirHamlets",
			"Perched",
			"GrandRue",
			"VillageSquare",
			"Lights",
			"WholeValley",
		}
		for order, id in expected do
			local spec = StationModels.ByOrder[order]
			True(spec ~= nil, `plan {order}`)
			Equal(spec.id, id, `plan {order}`)
			Equal(StationModels.ById[id], spec)
			True(StationModelsTypes.UnlockConditions[spec.unlock] == true, `{id} : condition`)
		end
		Equal(StationModels.ByOrder[1].unlock, "Start", "le Réveil")
		Equal(StationModels.ByOrder[2].unlock, "Notebook")
		Equal(StationModels.ByOrder[3].unlock, "Notebook")
		Equal(StationModels.FirstModel, "Heritage")
	end)

	test("T3 : 180 emplacements, mêmes totaux et mêmes monuments à chaque étape dans les 10 plans", function()
		local reference: { number }? = nil
		local refMonuments: { number }? = nil
		for _, spec in StationModels.List do
			Equal(#spec.slots, 180, `{spec.id} : 180 emplacements`)
			local perStage, monuments = table.create(9, 0), table.create(9, 0)
			local seenImportance: { [number]: boolean } = {}
			for index, slot in spec.slots do
				perStage[slot.stage + 1] += 1
				if slot.type == "Monument" then
					monuments[slot.stage + 1] += 1
				end
				True(not seenImportance[slot.importance], `{spec.id} : importance {slot.importance} unique`)
				seenImportance[slot.importance] = true
				Equal(slot.importance, index, `{spec.id} : trié par importance`)
				True(StationModelsTypes.DecorSlotTypes[slot.type] == true, `{spec.id} : type {slot.type}`)
				True(slot.rot == 0 or slot.rot == 6 or slot.rot == 12 or slot.rot == 18, `{spec.id} : cran`)
			end
			if reference == nil then
				reference, refMonuments = perStage, monuments
			else
				for stage = 1, 9 do
					Equal(perStage[stage], (reference :: { number })[stage], `{spec.id} : E{stage - 1}`)
					Equal(monuments[stage], (refMonuments :: { number })[stage], `{spec.id} : monuments E{stage - 1}`)
				end
			end
		end
		Equal(table.concat(reference :: { number }, ","), "7,20,24,18,19,17,23,21,31", "répartition du §3.2")
	end)

	test("noyau du Réveil : 7 emplacements fixes, aux places de ValleyTemplate.Spots, dans tous les plans", function()
		for _, spec in StationModels.List do
			local count = 0
			for _, slot in spec.slots do
				if slot.reveil ~= nil then
					count += 1
					Equal(slot.stage, 0, `{spec.id} : {slot.id} en E0`)
					local spot = (ValleyTemplate.Spots :: any)[slot.reveil]
					True(spot ~= nil, `{spec.id} : {slot.reveil} au gabarit`)
					Equal(slot.x, spot.x, `{spec.id} : {slot.reveil} x`)
					Equal(slot.z, spot.z, `{spec.id} : {slot.reveil} z`)
				end
			end
			Equal(count, 7, `{spec.id} : 7 emplacements du Réveil`)
		end
	end)

	test("critère 4 : aucun emplacement ne chevauche un autre (emprises tournées, guirlandes à part)", function()
		for _, spec in StationModels.List do
			local ground: { StationModelsTypes.DecorSlotSpec } = {}
			for _, slot in spec.slots do
				if slot.type ~= "Garland" then
					table.insert(ground, slot)
				end
			end
			local overlaps = 0
			for i = 1, #ground do
				local ax0, az0, ax1, az1 = rect(ground[i])
				for j = i + 1, #ground do
					local bx0, bz0, bx1, bz1 = rect(ground[j])
					if ax0 < bx1 - 1e-6 and bx0 < ax1 - 1e-6 and az0 < bz1 - 1e-6 and bz0 < az1 - 1e-6 then
						overlaps += 1
					end
				end
			end
			Equal(overlaps, 0, `{spec.id} : chevauchements`)
		end
	end)

	test("bâtiments : chaque famille du modèle sur un emplacement de sa famille du gabarit", function()
		local families: { [string]: string } = {
			Rental = "Rental",
			Groomer = "Groomer",
			Photo = "Shop",
			Lockers = "Shop",
			Wine = "Shop",
			Sled = "Sled",
			School = "School",
			Hotel = "Hotel",
			AltBar = "AltBar",
			Treehouse = "Treehouse",
		}
		for _, spec in StationModels.List do
			local used: { [string]: boolean } = {}
			for _, slotName in StationModelsTypes.BuildingSlots do
				local spotId = (spec.buildings :: any)[slotName]
				local spot = ValleyTemplate.Emplacements[spotId]
				True(spot ~= nil, `{spec.id} : {slotName} -> {tostring(spotId)}`)
				Equal(spot.family, families[slotName], `{spec.id} : famille de {spotId}`)
				True(not used[spotId], `{spec.id} : {spotId} une seule fois`)
				used[spotId] = true
			end
			Equal(#spec.slopes, 3, `{spec.id} : 3 pistes`)
		end
		local first = StationModels.ByOrder[1]
		Equal((first.buildings :: any).Rental, "Rental_A", "critère 1 : location du Réveil")
		Equal((first.buildings :: any).Groomer, "Groomer_A", "critère 1 : garage du Réveil")
	end)

	test("quartiers de renommée : 5 quartiers (paliers 6 à 10) de 8 maisons dans chaque plan", function()
		for _, spec in StationModels.List do
			Equal(#spec.quarters, 5, `{spec.id} : 5 quartiers`)
			for index, quarter in spec.quarters do
				Equal(quarter.tier, index + 5, `{spec.id} : palier`)
				Equal(#quarter.houses, 8, `{spec.id} : 8 maisons au palier {quarter.tier}`)
				for _, house in quarter.houses do
					True(string.match(house.variant, `^Q{quarter.tier}_[AB]$`) ~= nil, `{spec.id} : {house.variant}`)
				end
			end
		end
	end)

	test("critère 20 : points fixes de l'histoire libres (emplacements de décor et maisons des quartiers)", function()
		Equal(#StationModels.StoryReserves, 11, "11 points fixes recopiés de story_reserves.json")
		local worst = math.huge
		for _, spec in StationModels.List do
			for _, slot in spec.slots do
				local p = Vector2.new(slot.x, slot.z)
				for _, reserve in StationModels.StoryReserves do
					local free = distanceTo(reserve, p) - reserve.margin - radius(slot.type)
					worst = math.min(worst, free)
					True(free >= 0, `{spec.id} : {slot.id} sur {reserve.name} ({free} m)`)
				end
			end
			for _, quarter in spec.quarters do
				for _, house in quarter.houses do
					local p = Vector2.new(house.x, house.z)
					for _, reserve in StationModels.StoryReserves do
						-- Maison : 12 × 12 m au plus (variantes Q6..Q10), rayon 8,5 m.
						True(
							distanceTo(reserve, p) - reserve.margin >= 8.5,
							`{spec.id} : {house.id} sur {reserve.name}`
						)
					end
				end
			end
		end
		True(worst >= 0, "marge la plus faible positive")
	end)

	test("emplacements de bâtiment du gabarit utilisés par les plans : hors des points fixes (F1)", function()
		for _, spec in StationModels.List do
			for _, spotId in spec.buildings :: any do
				local spot = ValleyTemplate.Emplacements[spotId]
				for _, reserve in StationModels.StoryReserves do
					if reserve.name ~= "LanternCarvings" then
						local free = distanceTo(reserve, Vector2.new(spot.x, spot.z)) - reserve.margin
						True(free >= 0, `{spec.id} : {spotId} près de {reserve.name}`)
					end
				end
			end
		end
	end)
end
