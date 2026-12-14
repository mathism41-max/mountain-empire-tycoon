--!strict
-- Spots.spec : tests de la construction encadrée (B6) : gabarit des emplacements (identifiants, familles, zone, sol plat, allées, plaques), règles serveur BuildAtSpot / BuildMove (ordre des refus, validateurs des Remotes), décor libre, rattachement au chargement (migration v9 -> v10, idempotence), plaques et groupes du carnet, sauvegarde v10. Propriétaire : lead-luau-developer.
-- Références : docs/design/CONSTRUCTION_ENCADREE.md §3, §4.3, §5 et §7 (critères 1, 4 à 8, 10, 12 à 14), DEC-048 à DEC-051.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageRules = require(ReplicatedStorage.Shared.Utilities.HeritageRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiftRules = require(ReplicatedStorage.Shared.Utilities.LiftRules)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SpotRules = require(ReplicatedStorage.Shared.Utilities.SpotRules)
local Spots = require(ReplicatedStorage.Shared.Types.Spots)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local NOW = 1_800_000_000
local scaled = ValleyTemplate.Scaled(S)

type BuildingRecord = Station.BuildingRecord

local function zonesOf(kind: string): { BuildGeometry.Zone }
	local list: { BuildGeometry.Zone } = {}
	for _, zone in scaled.zones do
		if zone.kind == kind then
			table.insert(list, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	return list
end

local function record(id: number, kind: string, x: number, z: number, rot: number, spot: string?): BuildingRecord
	local spec = Buildings.Specs[kind]
	return {
		id = id,
		kind = kind :: any,
		x = x,
		z = z,
		rot = rot,
		level = 1,
		paid = if spec then spec.cost else 0,
		gifted = false,
		colors = { 0, 0, 0 },
		fineRot = 0,
		spot = spot,
	}
end

-- Bâtiment posé exactement sur son emplacement.
local function onSpot(id: number, kind: string, spotId: string): BuildingRecord
	local spot = ValleyTemplate.Emplacements[spotId]
	local center = SpotRules.Center(spot)
	return record(id, kind, center.X, center.Y, spot.rot, spotId)
end

local function context(overrides: { [string]: any }?): SpotRules.BuildContext
	local ctx: { [string]: any } = {
		buildings = { onSpot(1, "Rental", "Rental_A") },
		phase = "FreeBuild",
		stationOpen = true,
		stars = 0,
		balance = 1_000_000,
	}
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function refusal(ctx: SpotRules.BuildContext, kind: unknown, spotId: unknown): string
	local ok, why = SpotRules.CheckBuild(ctx, kind, spotId)
	return if ok then "ok" else tostring(why)
end

return function(test: TestKit.TestFn)
	-- ===== Gabarit =====

	test(
		"gabarit : 24 emplacements, identifiants stables et bien formés, crans 0/6/12/18, familles connues",
		function()
			Equal(#ValleyTemplate.EmplacementList, 24)
			local seen: { [string]: boolean } = {}
			for _, spot in ValleyTemplate.EmplacementList do
				True(SpotRules.IsSpotId(spot.id), `{spot.id} bien formé`)
				True(#spot.id <= Spots.IdMaxLength, `{spot.id} <= 16 caractères`)
				True(not seen[spot.id], `{spot.id} unique`)
				seen[spot.id] = true
				Equal(ValleyTemplate.Emplacements[spot.id], spot)
				True(Spots.Families[spot.family] == true, `{spot.id} : famille`)
				True(spot.rot == 0 or spot.rot == 6 or spot.rot == 12 or spot.rot == 18, `{spot.id} : cran`)
				Equal(string.sub(spot.id, 1, #spot.family + 1), spot.family .. "_", `{spot.id} : préfixe = famille`)
			end
			Equal(SpotRules.IsSpotId("Rental_AB"), false)
			Equal(SpotRules.IsSpotId("rental_A"), false)
			Equal(SpotRules.IsSpotId("Abcdefghijklmno_A"), false, "17 caractères")
			Equal(SpotRules.IsSpotId(42), false)
			-- Critère 1 : boutons du Réveil -> Rental_A (cran 0) et Groomer_A (cran 12), mêmes centres qu'avant.
			Equal(ValleyTemplate.Emplacements.Rental_A.rot, 0)
			Equal(ValleyTemplate.Emplacements.Groomer_A.rot, 12)
			Equal(ValleyTemplate.Emplacements.Rental_A.x, -5)
			Equal(ValleyTemplate.Emplacements.Rental_A.z, -45)
			Equal(ValleyTemplate.Emplacements.Groomer_A.x, -40)
			Equal(ValleyTemplate.Emplacements.Groomer_A.z, -40)
			-- Données mortes retirées (relecture B6) : anciennes places et alias de PadService.
			Nil((ValleyTemplate.Spots :: any).RentalCabin, "ancienne place RentalCabin retirée")
			Nil((ValleyTemplate.Spots :: any).Garage, "ancienne place Garage retirée")
			for _, pad in EconomyProgression.Pads do
				if pad.effect == "Build" and (pad.target == "Rental" or pad.target == "Groomer") then
					True(ValleyTemplate.Emplacements[pad.spot] ~= nil, `{pad.id} : spot = emplacement`)
				end
			end
		end
	)

	test("familles : genres connus de placement Spot, au moins plafond + 1 emplacements, étapes", function()
		for family, spec in ValleyTemplate.EmplacementFamilies do
			True(Spots.Families[family] == true, family)
			True(#SpotRules.SpotsOfFamily(family) >= spec.maxCount + 1, `{family} : plafond + 1 emplacements`)
			for _, kind in spec.accepts do
				if spec.stage == "Awakening" or spec.stage == "Notebook" then
					True(Station.BuildingKinds[kind] == true, `{family} : {kind} dans le catalogue`)
					Equal(SpotRules.PlacementOf(kind), "Spot", `{kind} se pose sur un emplacement`)
				end
				Equal(SpotRules.FamilyOfKind(kind), family)
			end
		end
		-- Placements du catalogue : bâtiments sur emplacement, café fixe, décors libres.
		for kind, spec in Buildings.Specs do
			True(Spots.Placements[spec.placement] == true, `{kind} : placement`)
			if spec.placement == "Spot" then
				True(SpotRules.FamilyOfKind(kind) ~= nil, `{kind} : une famille l'accepte`)
			end
		end
		Equal(SpotRules.PlacementOf("Cafe"), "Fixed")
		Equal(SpotRules.PlacementOf("Tree"), "Decor")
		Equal(SpotRules.PlacementOf("Groomer"), "Spot")
		Nil(SpotRules.PlacementOf("Nope"))
	end)

	test("critère 14 : front de neige dans la zone, sans chevauchement, emprises tous niveaux, sol plat", function()
		local building = zonesOf("Building")
		local heightAt = ValleyTemplate.HeightFn(S)
		local front: { Spots.SpotSpec } = {}
		for _, spot in ValleyTemplate.EmplacementList do
			if spot.place == "Front" then
				table.insert(front, spot)
				local center, yaw = SpotRules.Center(spot), SpotRules.Yaw(spot)
				True(
					BuildGeometry.FootprintInZones(building, center, spot.size, yaw),
					`{spot.id} dans la zone Building`
				)
				local low, high, missing =
					BuildGeometry.HeightRange(BuildGeometry.FootprintSamples(center, spot.size, yaw), heightAt)
				Equal(missing, 0, `{spot.id} : terrain sous l'emprise`)
				if low and high then
					True(high - low <= World.MaxFootingDrop, `{spot.id} : sol plat ({high - low} studs)`)
				end
				-- L'emprise de chaque genre accepté tient dans la taille max.
				for _, kind in ValleyTemplate.EmplacementFamilies[spot.family].accepts do
					local spec = Buildings.Specs[kind]
					if spec then
						True(
							spec.footprint.X <= spot.size.X + 1e-6 and spec.footprint.Y <= spot.size.Y + 1e-6,
							`{kind} tient dans {spot.id}`
						)
					end
				end
			end
		end
		for i = 1, #front do
			for j = i + 1, #front do
				local a, b = front[i], front[j]
				True(
					not BuildGeometry.RectsOverlap(
						SpotRules.Center(a),
						a.size,
						SpotRules.Yaw(a),
						SpotRules.Center(b),
						b.size,
						SpotRules.Yaw(b)
					),
					`{a.id} / {b.id}`
				)
			end
		end
	end)

	test("plaques et sorties : plaque dans l'emplacement côté façade, sortie hors de tout emplacement", function()
		for _, spot in ValleyTemplate.EmplacementList do
			local plaque = SpotRules.Plaque(spot)
			True(SpotRules.InSpot(spot, plaque, 0), `{spot.id} : plaque dans l'emplacement`)
			local facade = ValleyTemplate.FacadeOf(spot.rot)
			True((plaque - SpotRules.Center(spot)):Dot(facade) > 0, `{spot.id} : plaque côté façade`)
			local exit = SpotRules.Exit(spot)
			True(not SpotRules.InSpot(spot, exit, World.AvatarClearance), `{spot.id} : sortie hors de l'emplacement`)
			if spot.place == "Front" then
				for _, other in ValleyTemplate.EmplacementList do
					if other.place == "Front" then
						True(not SpotRules.InSpot(other, exit, 0), `{spot.id} : sortie dans {other.id}`)
					end
				end
			end
		end
		-- Façade : cran 0 -> -Z, 6 -> -X, 12 -> +Z, 18 -> +X (un modèle regarde -Z à rot 0).
		True((ValleyTemplate.FacadeOf(0) - Vector2.new(0, -1)).Magnitude < 1e-6)
		True((ValleyTemplate.FacadeOf(6) - Vector2.new(-1, 0)).Magnitude < 1e-6)
		True((ValleyTemplate.FacadeOf(12) - Vector2.new(0, 1)).Magnitude < 1e-6)
		True((ValleyTemplate.FacadeOf(18) - Vector2.new(1, 0)).Magnitude < 1e-6)
	end)

	test("lignes : EmileChair acceptée par LiftRules (télésiège de l'alpha), gares fixes", function()
		local line = ValleyTemplate.Lines.EmileChair
		local bottom, top = line.bottom, line.top
		assert(bottom and top, "gares fixes")
		Equal(line.kind, "Chair")
		True(line.fixed)
		local ctx: any = {
			zones = zonesOf("Lift"),
			liftCount = 0,
			slopes = {},
			heightAt = ValleyTemplate.HeightFn(S),
			balance = nil,
			allowSwap = false,
			checkReach = false,
			kind = "Chair",
			maxLifts = 2,
		}
		local ok, why = LiftRules.Evaluate(ctx, bottom * S, top * S, false)
		True(ok, `EmileChair refusée : {tostring(why)}`)
		Equal(ValleyTemplate.Lines.EmileTBar.bottom, nil, "téléski conseillé : calculé (LiftRules.Suggest)")
	end)

	-- ===== BuildAtSpot (CONSTRUCTION_ENCADREE §5.2) =====

	test("BuildAtSpot : ordre des refus Invalid, Phase, SpotInvalid, Locked, Cap, SpotTaken, Funds", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			Equal(refusal(context(), "PhotoSpot", "Shop_1"), "ok")
			Equal(refusal(context(), "Hotel", "Shop_1"), "Invalid", "genre hors catalogue")
			Equal(refusal(context(), "PhotoSpot", "Shop_12"), "Invalid", "identifiant mal formé")
			Equal(refusal(context(), "PhotoSpot", 3), "Invalid")
			Equal(
				refusal(context({ phase = "Awakening" }), "PhotoSpot", "Shop_1"),
				"Phase",
				"critère 6 : avant le carnet"
			)
			Equal(refusal(context(), "Tree", "Shop_1"), "SpotInvalid", "décor")
			Equal(refusal(context(), "Cafe", "Shop_1"), "SpotInvalid", "café : place fixe")
			Equal(refusal(context(), "PhotoSpot", "Shop_9"), "SpotInvalid", "emplacement inconnu")
			Equal(refusal(context(), "PhotoSpot", "Sled_A"), "SpotInvalid", "autre famille")
			Equal(refusal(context({ stationOpen = false }), "PhotoSpot", "Shop_1"), "Locked")
			Equal(refusal(context(), "Groomer", "Groomer_B"), "Locked", "garage : 2 étoiles")
			Equal(refusal(context({ stars = 2 }), "Groomer", "Groomer_B"), "ok")
			local built = context({ buildings = { onSpot(1, "Rental", "Rental_A"), onSpot(2, "PhotoSpot", "Shop_2") } })
			Equal(refusal(built, "PhotoSpot", "Shop_1"), "Cap", "1 point photo")
			Equal(refusal(context(), "Rental", "Rental_B"), "Cap", "1 location : elle se déplace")
			Equal(refusal(built, "SkiLockers", "Shop_2"), "SpotTaken", "critère 6 : emplacement pris")
			Equal(refusal(context({ balance = 100 }), "PhotoSpot", "Shop_1"), "Funds")
			-- Critère 7 : prix = Config, jamais celui du client.
			local ok, _, price = SpotRules.CheckBuild(context(), "MulledWineStand", "Shop_3")
			True(ok)
			Equal(price, Buildings.Specs.MulledWineStand.cost)
			-- Familles de l'alpha : genres absents du catalogue -> Invalid avant tout.
			Equal(refusal(context(), "SkiSchool", "School_A"), "Invalid")
			-- Plafond de la famille des commerces : 3 sur 4 emplacements.
			local three = context({
				buildings = {
					onSpot(2, "PhotoSpot", "Shop_1"),
					onSpot(3, "SkiLockers", "Shop_2"),
					onSpot(4, "MulledWineStand", "Shop_3"),
				},
			})
			True(SpotRules.AtCap(three.buildings, "PhotoSpot"))
			Equal(#SpotRules.BuildableKinds(three, "Shop"), 0, "plus de commerce constructible")
		end)
	end)

	test("bouton du Réveil : location sur Rental_A et garage sur Groomer_A au prix du bouton", function()
		local ctx = context({
			buildings = {},
			phase = "Awakening",
			stationOpen = true,
			stars = 0,
			fromPad = true,
			price = 800,
		})
		local ok, why, price = SpotRules.CheckBuild(ctx, "Rental", "Rental_A")
		True(ok, tostring(why))
		Equal(price, 800)
		local garageOk, garageWhy = SpotRules.CheckBuild(ctx, "Groomer", "Groomer_A")
		True(garageOk, tostring(garageWhy))
		Equal(refusal(context({ phase = "Awakening" }), "Rental", "Rental_B"), "Phase", "menu fermé au Réveil")
	end)

	test("BuildMove : gratuit, emplacement libre de la même famille, ordre des refus", function()
		local function move(ctx: SpotRules.BuildContext, id: unknown, spotId: unknown): string
			local ok, why = SpotRules.CheckMove(ctx, id, spotId)
			return if ok then "ok" else tostring(why)
		end
		local ctx = context({
			buildings = {
				onSpot(1, "Rental", "Rental_A"),
				onSpot(2, "PhotoSpot", "Shop_1"),
				record(3, "Tree", 0, 0, 0),
			},
		})
		Equal(move(ctx, 1, "Rental_B"), "ok")
		Equal(move(ctx, 2, "Shop_4"), "ok")
		Equal(move(ctx, 0, "Rental_B"), "Invalid")
		Equal(move(ctx, 1.5, "Rental_B"), "Invalid")
		Equal(move(ctx, 0 / 0, "Rental_B"), "Invalid")
		Equal(move(ctx, 1, "Rental"), "Invalid")
		Equal(move(context({ phase = "Awakening", buildings = ctx.buildings }), 1, "Rental_B"), "Phase")
		Equal(move(ctx, 99, "Rental_B"), "Invalid", "objet absent de SA station")
		Equal(move(ctx, 3, "Shop_2"), "SpotInvalid", "décor")
		Equal(move(ctx, 1, "Shop_2"), "SpotInvalid", "autre famille")
		Equal(move(ctx, 1, "Rental_A"), "SpotInvalid", "emplacement actuel (« Ici »)")
		Equal(move(ctx, 1, "Rental_Z"), "SpotInvalid", "inconnu")
		local taken = context({
			buildings = {
				onSpot(1, "Rental", "Rental_A"),
				onSpot(2, "PhotoSpot", "Shop_1"),
				onSpot(3, "SkiLockers", "Shop_4"),
			},
		})
		Equal(move(taken, 2, "Shop_4"), "SpotTaken")
	end)

	test("validateurs des Remotes : nombre exact d'arguments, types, aucune position ni prix", function()
		True(SpotRules.ValidBuildAtSpot("PhotoSpot", "Shop_1"))
		Equal(SpotRules.ValidBuildAtSpot("PhotoSpot", "Shop_1", 0), false, "3 arguments")
		Equal(SpotRules.ValidBuildAtSpot("PhotoSpot"), false)
		Equal(SpotRules.ValidBuildAtSpot("Hotel", "Shop_1"), false)
		Equal(SpotRules.ValidBuildAtSpot("PhotoSpot", string.rep("A", 200)), false)
		Equal(SpotRules.ValidBuildAtSpot({}, "Shop_1"), false)
		True(SpotRules.ValidBuildMove(12, "Rental_B"))
		Equal(SpotRules.ValidBuildMove(12, "Rental_B", 5), false)
		Equal(SpotRules.ValidBuildMove(-1, "Rental_B"), false)
		Equal(SpotRules.ValidBuildMove(math.huge, "Rental_B"), false)
		Equal(SpotRules.ValidBuildMove(Limits.MaxId + 1, "Rental_B"), false)
		Equal(SpotRules.ValidBuildMove("12", "Rental_B"), false)
	end)

	-- ===== Décor libre (§4.5, critère 10) =====

	test("décor : refusé sur un emplacement (libre ou pris, + 1 m) et sur une allée, accepté ailleurs", function()
		local shop = SpotRules.Center(ValleyTemplate.Emplacements.Shop_1)
		Equal(SpotRules.DecorProblem("Tree", shop.X, shop.Y, 0), "OnSpot")
		local edge = shop + Vector2.new(ValleyTemplate.Emplacements.Shop_1.size.X / 2 + 0.5 * S, 0)
		Equal(SpotRules.DecorProblem("Lamp", edge.X, edge.Y, 0), "OnSpot", "à moins de 1 m du bord")
		local alley = ValleyTemplate.Alleys[2]
		local middle = (alley.a + alley.b) / 2 * S
		Equal(SpotRules.DecorProblem("Lamp", middle.X, middle.Y, 0), "OnAlley")
		-- Décors du Réveil (places fixes) : toujours permis (sinon rangés à chaque chargement).
		for _, name in { "Fir1", "Bench1", "Lantern1" } do
			local place = ValleyTemplate.Spots[name]
			local kind = if name == "Fir1" then "Tree" elseif name == "Bench1" then "Bench" else "Lamp"
			Nil(SpotRules.DecorProblem(kind, place.x * S, place.z * S, place.rot), `{name} permis`)
		end
	end)

	-- ===== Rattachement au chargement (§5.3, critères 12 et 13) =====

	test("rattachement : location libre -> emplacement le plus proche, niveau et prix gardés ; idempotent", function()
		local rentalA = SpotRules.Center(ValleyTemplate.Emplacements.Rental_A)
		local rental = record(1, "Rental", rentalA.X + 7, rentalA.Y - 3, 2)
		rental.level, rental.paid, rental.fineRot, rental.colors = 2, 16_500, 9, { 1, 2, 3 }
		local garage = record(2, "Groomer", -40 * S, -40 * S, 0)
		local photo = record(3, "PhotoSpot", 0, 0, 0, "Shop_Z") -- emplacement retiré du gabarit
		local buildings = { rental, garage, photo }
		local result = SpotRules.Reconcile(buildings)
		Equal(#result.refunds, 0)
		Equal(#buildings, 3)
		Equal(rental.spot, "Rental_A")
		Equal(rental.x, rentalA.X)
		Equal(rental.z, rentalA.Y)
		Equal(rental.rot, 0)
		Equal(rental.fineRot, 0, "fineRot ignoré")
		Equal(rental.level, 2)
		Equal(rental.paid, 16_500)
		Equal(rental.colors[3], 3, "couleurs gardées")
		Equal(garage.spot, "Groomer_A")
		Equal(garage.rot, 12, "garage tourné vers les pistes")
		True(photo.spot ~= nil and ValleyTemplate.Emplacements[photo.spot :: string].family == "Shop")
		local again = SpotRules.Reconcile(buildings)
		Equal(#again.changes, 0, "critère 12 : un 2e chargement ne change rien")
	end)

	test("rattachement : doublon d'emplacement, position décalée, café à la buvette, décors rangés", function()
		local shop1 = SpotRules.Center(ValleyTemplate.Emplacements.Shop_1)
		local moved = onSpot(1, "PhotoSpot", "Shop_1")
		moved.x += 2.5 -- gabarit retouché d'1 m : le bâtiment suit (critère 13), raison "Moved"
		local twin = onSpot(2, "SkiLockers", "Shop_1") -- doublon : rattaché ailleurs
		local cafe = record(3, "Cafe", 0, -100, 6)
		local onShop = record(4, "Tree", shop1.X + 20 * S, shop1.Y, 0)
		local alley = ValleyTemplate.Alleys[2]
		local middle = (alley.a + alley.b) / 2 * S
		local onAlley = record(5, "Lamp", middle.X, middle.Y, 0)
		onAlley.gifted, onAlley.paid = true, 0
		local fine = record(6, "Bench", ValleyTemplate.Spots.Bench1.x * S, ValleyTemplate.Spots.Bench1.z * S, 0)
		local shop2 = SpotRules.Center(ValleyTemplate.Emplacements.Shop_2)
		local onShop2 = record(7, "Tree", shop2.X, shop2.Y, 0)
		local buildings = { moved, twin, cafe, onShop, onAlley, fine, onShop2 }
		local result = SpotRules.Reconcile(buildings)
		local reasons: { [number]: string } = {}
		for _, change in result.changes do
			reasons[change.id] = change.reason
		end
		Equal(reasons[1], "Moved")
		Equal(moved.x, shop1.X)
		Equal(reasons[2], "Attached")
		True(twin.spot ~= nil and twin.spot ~= "Shop_1")
		Equal(reasons[3], "Cafe")
		local _, cx, cz, crot = HeritageRules.RepairPlacement(Heritage.Specs.Buvette)
		Equal(cafe.x, cx)
		Equal(cafe.z, cz)
		Equal(cafe.rot, crot)
		Nil(cafe.spot)
		Equal(reasons[5], "DecorOnAlley")
		Equal(reasons[7], "DecorOnSpot")
		Nil(reasons[6], "décor bien placé gardé")
		Equal(#result.refunds, 2)
		Equal(#buildings, 5)
		True(table.find(buildings, onAlley) == nil and table.find(buildings, onShop2) == nil)
		Equal(#SpotRules.Reconcile(buildings).changes, 0, "idempotent")
	end)

	test("rattachement : aucun emplacement libre compatible -> retiré et remboursé (NoSpot)", function()
		local buildings: { BuildingRecord } = {}
		for i, spot in SpotRules.SpotsOfFamily("Shop") do
			table.insert(buildings, onSpot(i, "PhotoSpot", spot.id))
		end
		-- 4 points photo (état impossible en jeu, plafond 1) : chacun garde son emplacement, aucun retrait.
		local result = SpotRules.Reconcile(buildings)
		Equal(#result.refunds, 0)
		table.insert(buildings, record(9, "SkiLockers", 0, 0, 0))
		local full = SpotRules.Reconcile(buildings)
		Equal(#full.refunds, 1)
		Equal(full.refunds[1].id, 9)
		Equal(full.changes[1].reason, "NoSpot")
	end)

	-- ===== Plaques, emplacements libres, carnet =====

	test("critère 4 : emplacements libres de la famille, numérotés par distance au guichet", function()
		local free = SpotRules.FreeSpots({ onSpot(1, "PhotoSpot", "Shop_1") }, "Shop")
		Equal(#free, 3)
		for i = 2, #free do
			True(SpotRules.CounterDistance(free[i - 1]) <= SpotRules.CounterDistance(free[i]), `rang {i}`)
		end
		for _, spot in free do
			True(spot.id ~= "Shop_1", "emplacement pris absent")
		end
	end)

	test("critère 5 et §4.3 : 6 plaques au carnet (4 commerces, 2 luges), aucune pendant le Réveil", function()
		local base = { onSpot(1, "Rental", "Rental_A"), onSpot(2, "Groomer", "Groomer_A") }
		Equal(#SpotRules.PlaqueOffers(context({ buildings = base, phase = "Awakening" })), 0)
		local offers = SpotRules.PlaqueOffers(context({ buildings = base }))
		Equal(#offers, 6)
		local families: { [string]: number } = {}
		for _, offer in offers do
			families[offer.spot.family] = (families[offer.spot.family] or 0) + 1
			True(#offer.kinds > 0)
		end
		Equal(families.Shop, 4)
		Equal(families.Sled, 2)
		-- Les 3 commerces construits : plus aucune plaque de commerce.
		local shops = table.clone(base)
		table.insert(shops, onSpot(3, "PhotoSpot", "Shop_1"))
		table.insert(shops, onSpot(4, "SkiLockers", "Shop_2"))
		table.insert(shops, onSpot(5, "MulledWineStand", "Shop_3"))
		for _, offer in SpotRules.PlaqueOffers(context({ buildings = shops })) do
			True(offer.spot.family ~= "Shop", offer.spot.id)
		end
	end)

	test("carnet (K3) : 3 groupes tirés du gabarit, location sans sa place actuelle", function()
		local groups = SpotRules.NotebookGroups({ onSpot(1, "Rental", "Rental_A") })
		Equal(#groups, 3)
		Equal(#groups[1], 4)
		Equal(groups[1][1].kind, "Shop")
		Equal(#groups[2], 2)
		Equal(groups[2][1].kind, "KidsSledRun")
		Equal(#groups[3], 2)
		for _, spot in groups[3] do
			True(spot.id ~= "Rental_A")
		end
		-- Cran 6 / 18 : côtés échangés selon les axes de la vallée.
		local c = ValleyTemplate.Emplacements.Rental_C
		Equal(c.rot % 12, 6)
		local shown = groups[3][2]
		Equal(shown.size, Vector2.new(c.size.Y, c.size.X))
	end)

	-- ===== Sauvegarde v10 =====

	test("sauvegarde v10 : 13e élément = emplacement, aller-retour, entrées mal formées écartées", function()
		local station = Station.Empty()
		local rental = onSpot(1, "Rental", "Rental_A")
		station.buildings = { rental, record(2, "Tree", 10, -100, 3) }
		station.nextId = 3
		local encoded, dropped = StationCodec.Encode(station)
		Equal(dropped, 0)
		Equal(#(encoded.b[1] :: { any }), 13)
		Equal((encoded.b[1] :: { any })[13], "Rental_A")
		Equal(#(encoded.b[2] :: { any }), 12, "décor sans emplacement")
		local decoded, droppedOnRead = StationCodec.Decode(encoded)
		Equal(droppedOnRead, 0)
		Equal(decoded.buildings[1].spot, "Rental_A")
		Nil(decoded.buildings[2].spot)
		local function droppedOf(entry: { any }): number
			local _, n = StationCodec.Decode({ n = 1, b = { entry }, s = {}, l = {} })
			return n
		end
		Equal(droppedOf({ 5, "Rental", 0, 0, 0, 1, 800, 0, 0, 0, 0, 0, "Rental_A" }), 0)
		Equal(droppedOf({ 5, "Rental", 0, 0, 0, 1, 800, 0, 0, 0, 0, 0, "rental a" }), 1, "forme invalide")
		Equal(droppedOf({ 5, "Rental", 0, 0, 0, 1, 800, 0, 0, 0, 0, 0, 7 }), 1, "pas une chaîne")
		Equal(droppedOf({ 5, "Rental", 0, 0, 0, 1, 800, 0, 0, 0, 0, 0, "Rental_A", 1 }), 1, "14 éléments")
		-- Genre futur posé sur un emplacement (garde de publication) : gardé tel quel.
		local future = { 6, "SkiSchool", 0, 0, 0, 1, 90_000, 0, 0, 0, 0, 0, "School_A" }
		local kept = StationCodec.Decode({ n = 1, b = { future }, s = {}, l = {} })
		assert(kept.foreign, "entrée étrangère gardée")
		Equal(kept.foreign.buildings[1][13], "School_A")
	end)

	test("migration v9 -> v10 : version seulement, station relue telle quelle (rattachement au chargement)", function()
		local data = PlayerData.Default(NOW)
		data.station.buildings = { record(1, "Rental", -12.5, -112.5, 0) }
		data.station.nextId = 2
		local v9 = PlayerData.Encode(data) :: any
		v9.schemaVersion = 9
		v9.gc = nil -- champ v11 (grand chalet)
		v9.vg = nil -- champ v12 (village)
		v9.v1 = nil -- champ v13 (V1)
		v9.vl = nil -- champ v14 (lotissements)
		v9.vn = nil -- champ v15 (niveaux des commerces du village)
		v9.chestPity, v9.chestStock, v9.shop, v9.quests, v9.races, v9.legends = nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
		v9.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		local migrated, err, dropped, _, from = PlayerData.Migrate(v9, NOW)
		Nil(err)
		assert(migrated, "profil attendu")
		Equal(from, 9)
		Equal(dropped, 0)
		Equal(
			migrated.schemaVersion,
			PlayerData.CURRENT_SCHEMA_VERSION,
			"v9 -> v10 -> v11 -> v12 -> v13 -> v14 -> v15 -> v16 -> v17 -> v19 -> v21 -> v23"
		)
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		Equal(migrated.station.buildings[1].x, -12.5)
		Nil(migrated.station.buildings[1].spot, "rattaché par ConstructionService au chargement")
	end)
end
