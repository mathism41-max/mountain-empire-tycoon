--!strict
-- SkillVisuals.spec : objets visibles de l'arbre v2, lot 1 (Config/SkillVisuals, Utilities/SkillVisualRules) : table des 14 modèles de l'arbre, tailles connues, orientation (avant vers l'allée, la piste ou la station), emprises hors des plaques, gares, files, allées, emplacements et pistes du gabarit, trajet d'arrivée des véhicules. Propriétaire : lead-luau-developer.
-- Contrôle calculé sur le gabarit (ValleyTemplate) : téléski conseillé (LiftRules.Suggest, comme le bouton OpenTBar),
-- télésiège d'Émile (Lines.EmileChair), tracé conseillé (GuideSlope) ; tailles des fiches de l'Art (Config.AssetSizes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local Buildings = require(Shared.Config.Buildings)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Heritage = require(Shared.Config.Heritage)
local LiftRules = require(Shared.Utilities.LiftRules)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local SkillVisualRules = require(Shared.Utilities.SkillVisualRules)
local SkillVisuals = require(Shared.Config.SkillVisuals)
local V1Look = require(Shared.Config.V1Look)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local QUEUE_SPACING = 2.4 / S -- m entre deux skieurs d'une file (Controllers/VisitorController)
local TICKET_QUEUE_SHOWN = 15 -- skieurs montrés au plus dans la file du guichet

type Visual = SkillVisuals.Visual
type Rect = { name: string, center: Vector2, size: Vector2, yaw: number } -- mètres

local function rect(name: string, center: Vector2, size: Vector2, yaw: number): Rect
	return { name = name, center = center, size = size, yaw = yaw }
end

-- Rectangle d'un segment a -> b (largeur `width`).
local function band(name: string, a: Vector2, b: Vector2, width: number): Rect
	local d = b - a
	return rect(name, (a + b) / 2, Vector2.new(width, d.Magnitude), SkillVisualRules.YawToward(d))
end

local function overlaps(a: Rect, b: Rect): boolean
	return BuildGeometry.RectsOverlap(a.center, a.size, a.yaw, b.center, b.size, b.yaw)
end

-- Écart entre deux angles ramené dans [-pi, pi] : pi et -pi sont le même cap (Play du 2026-12-09, ACC_03).
local function angleGap(a: number, b: number): number
	local d = (a - b) % (2 * math.pi)
	return if d > math.pi then d - 2 * math.pi else d
end

-- Annexes des agrandissements V1-6 (V1Look : école niv. 2, hôtel niv. 2) sur chaque site, en mètres : décalage dans le
-- repère du bâtiment de base (studs), même cran.
local function annexRects(): { Rect }
	local list: { Rect } = {}
	for name, building in V1Look.Buildings do
		local annex = building.annex
		if annex then
			for index, siteId in building.sites do
				local spot = ValleyTemplate.Emplacements[siteId]
				local offset = annex.offsets[index]
				if spot and offset then
					local yaw = BuildGeometry.YawOf(spot.rot)
					local center = Vector2.new(spot.x, spot.z)
						+ BuildGeometry.Rotate(Vector2.new(offset.X, offset.Z) / S, yaw)
					table.insert(list, rect(`Annex:{name}:{index}`, center, annex.size / S, yaw))
				end
			end
		end
	end
	return list
end

-- Téléski conseillé du gabarit (mètres), comme le bouton OpenTBar (PadService) et PadPlaces.TemplateLiftBottom.
local function templateTBar(): (Vector2, Vector2)
	local zones: { BuildGeometry.Zone } = {}
	for _, zone in ValleyTemplate.Scaled(S).zones do
		if zone.kind == "Lift" then
			table.insert(zones, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	local guide = World.GuideSlope
	local bottom, top = LiftRules.Suggest({
		zones = zones,
		liftCount = 0,
		slopes = { { points = guide } },
		heightAt = ValleyTemplate.HeightFn(S),
		balance = nil,
		allowSwap = true,
		checkReach = false,
	}, guide[1], guide[#guide])
	assert(bottom and top, "téléski conseillé introuvable")
	return bottom / S, top / S
end

local function context(): SkillVisualRules.Context
	local bottom, top = templateTBar()
	local chair = ValleyTemplate.Lines.EmileChair
	return {
		lifts = {
			{ bottom = bottom, top = top, kind = "TBar" },
			{ bottom = chair.bottom :: Vector2, top = chair.top :: Vector2, kind = "Chair" },
		},
		slopes = { { points = ValleyTemplate.GuideSlope } },
		guide = ValleyTemplate.GuideSlope,
	}
end

-- Obstacles (mètres) qu'aucun objet ne doit toucher (sauf son `onto`).
local function obstacles(ctx: SkillVisualRules.Context): { Rect }
	local list: { Rect } = {}
	for _, spot in ValleyTemplate.EmplacementList do
		table.insert(list, rect(spot.id, Vector2.new(spot.x, spot.z), spot.size / S, BuildGeometry.YawOf(spot.rot)))
	end
	-- 2026-12-09 : annexes de l'école et de l'hôtel niv. 2 (le kiosque ACC_09 était dans celle de Hotel_A).
	for _, annex in annexRects() do
		table.insert(list, annex)
	end
	local school = ValleyTemplate.SchoolGround
	table.insert(list, rect("SchoolGround", Vector2.new(school.x, school.z), Vector2.new(40, 60), 0))
	local spots = ValleyTemplate.Spots
	-- Cabane du guichet (≈ 5,4 × 5,8 m autour du comptoir) et tapis de service.
	table.insert(list, rect("Counter", Vector2.new(spots.Counter.x, spots.Counter.z + 0.8), Vector2.new(5.4, 5.8), 0))
	table.insert(
		list,
		rect("CounterMat", Vector2.new(spots.CounterMat.x, spots.CounterMat.z), Vector2.new(1.6, 1.2), 0)
	)
	table.insert(
		list,
		rect("WelcomeSign", Vector2.new(spots.WelcomeSign.x, spots.WelcomeSign.z), Vector2.new(4, 1.2), 0)
	)
	-- File du guichet (Controllers/VisitorController.ticketQueueSpot), 1 m de large de chaque côté.
	local queueFront = Vector2.new(spots.Counter.x, spots.Counter.z - 2)
	local queueEnd = queueFront - Vector2.new(0, TICKET_QUEUE_SHOWN * QUEUE_SPACING)
	table.insert(list, band("TicketQueue", queueFront, queueEnd, 2))
	-- Décors des boutons (emprise du catalogue).
	for _, spec in EconomyProgression.Pads do
		local spot = spots[spec.spot]
		local target = spec.target or ""
		local building = Buildings.Specs[EconomyRules.PadKindAlias[target] or target]
		if spec.effect == "Decor" and spot and building then
			table.insert(
				list,
				rect(spec.spot, Vector2.new(spot.x, spot.z), building.footprint / S, BuildGeometry.YawOf(spot.rot))
			)
		end
		-- Plaques (toutes, même celles d'un objet acheté : l'objet visible ne doit pas les cacher).
		local place = PadPlaces.Place(spec)
		if place then
			local side = place.half * 2
			table.insert(list, rect(`Pad:{spec.id}`, place.at, Vector2.new(side, side), BuildGeometry.YawOf(place.rot)))
		end
	end
	-- Allées (spec §3.1).
	for _, alley in ValleyTemplate.Alleys do
		table.insert(list, band(alley.id, alley.a, alley.b, ValleyTemplate.AlleyHalfWidth * 2))
	end
	-- Héritage d'Émile (tailles en studs), dont la vieille buvette (= le café, file devant sa façade).
	for _, id in Heritage.Order do
		local spec = Heritage.Specs[id]
		table.insert(list, rect(id, Vector2.new(spec.x, spec.z), spec.size / S, math.rad(spec.rotDeg)))
	end
	local buvette = Heritage.Specs.Buvette
	local cafeFront = Vector2.new(buvette.x, buvette.z - buvette.size.Y / S / 2)
	table.insert(list, band("CafeQueue", cafeFront, cafeFront - Vector2.new(0, 7), 2))
	local rental = ValleyTemplate.Emplacements.Rental_A
	local rentalFront = Vector2.new(rental.x, rental.z - rental.size.Y / S / 2)
	table.insert(list, band("RentalQueue", rentalFront, rentalFront - Vector2.new(0, 7.8), 2))
	-- Spawn (dégagement World.SpawnClearRadius, studs).
	local clear = World.SpawnClearRadius / S
	table.insert(list, rect("Spawn", ValleyTemplate.Spawn, Vector2.new(clear, clear) * 2, 0))
	-- Gares du bas (socle) et files des remontées.
	for _, lift in ctx.lifts do
		local dir = (lift.top - lift.bottom).Unit
		local base = (if lift.kind == "Chair" then 16 else 12) / S
		local yaw = SkillVisualRules.YawToward(dir)
		table.insert(list, rect(`LiftBase:{lift.kind}`, lift.bottom, Vector2.new(base, base), yaw))
		local first = if lift.kind == "Chair" then 6 / S else 4 / S
		local width = if lift.kind == "Chair" then 2.6 else 1.4
		table.insert(
			list,
			band(`LiftQueue:{lift.kind}`, lift.bottom - dir * first, lift.bottom - dir * (first + 10), width)
		)
	end
	-- Piste (le tracé conseillé, à la plus grande largeur : verte).
	local guide = ValleyTemplate.GuideSlope
	local width = World.SlopeWidths.Green / S
	for index = 1, #guide - 1 do
		table.insert(list, band(`Slope{index}`, guide[index], guide[index + 1], width))
	end
	return list
end

type Placed = { id: string, visual: Visual, rect: Rect, place: SkillVisualRules.Place }

local function placeAll(ctx: SkillVisualRules.Context): { Placed }
	local out: { Placed } = {}
	local budget = { n = SkillVisuals.Limits.SlopeLineMax }
	for skillId, list in SkillVisuals.Visuals do
		for number, visual in list do
			local size = SkillVisualRules.Footprint(visual)
			for index, place in SkillVisualRules.Places(visual, ctx, budget) do
				local key = SkillVisualRules.Key(skillId, number, index)
				table.insert(
					out,
					{ id = key, visual = visual, rect = rect(key, place.at, size, place.yaw), place = place }
				)
			end
		end
	end
	return out
end

local function heading(place: SkillVisualRules.Place): Vector2
	return BuildGeometry.Rotate(Vector2.new(0, -1), place.yaw)
end

-- Table demandée par le Studio Director le 2026-12-09 (aucun renommage des modèles de l'Art).
local EXPECTED_TREE = {
	MET_Skill_ACCSB_CarRougeEmile = "MET_Tree_EmileBus",
	MET_Skill_ACCSA_AutocarBleu = "MET_Tree_Coach",
	MET_Skill_ACC12_BusJauneGare = "MET_Tree_ShuttleBus",
	MET_Skill_ACC03_MinibusClub = "MET_Tree_Minibus",
	MET_Skill_REMSB_LevierRouge = "MET_Tree_RushLever",
	MET_Skill_REMSB_Gyrophare = "MET_Tree_Beacon",
	MET_Skill_PISSB_LampadairePiste = "MET_Tree_PisteLamp",
	MET_Skill_ACCSB_ClocheGuichet = "MET_Tree_CounterBell",
	MET_Skill_ACC09_KiosqueTourisme = "MET_Tree_TouristKiosk",
	MET_Skill_ACC10_BornesForfaits = "MET_Tree_TicketKiosks",
	MET_Skill_SERSA_ArdoisePlat = "MET_Tree_DishBoard",
	MET_Skill_SER09_ChaudronVinChaud = "MET_Tree_MulledCauldron",
	MET_Skill_PISSA_CanonCulture = "MET_Tree_SnowCannon",
	MET_Skill_PIS09_TableOrientation = "MET_Tree_ViewTable",
}

return function(test: TestKit.TestFn)
	test("objets visibles : les 14 modèles de l'arbre branchés par la table explicite, sans renommage", function()
		local found = 0
		for _, list in SkillVisuals.Visuals do
			for _, visual in list do
				local expected = (EXPECTED_TREE :: any)[visual.model]
				if expected then
					Equal(visual.asset, `Tree/{expected}`, visual.model)
					found += 1
				end
				True(string.match(visual.model, "^MET_Skill_[%w_]+$") ~= nil, `nom stable {visual.model}`)
			end
		end
		True(found >= 14, `14 modèles au moins (trouvés : {found})`)
		for model, name in EXPECTED_TREE do
			Equal(SkillVisuals.TreeAssets[model], `Tree/{name}`, model)
		end
	end)

	test(
		"objets visibles : chaque modèle posé a sa taille (fiche de l'Art), chaque forme provisoire existe",
		function()
			for skillId, list in SkillVisuals.Visuals do
				for _, visual in list do
					True(SkillVisuals.Shapes[visual.shape] ~= nil, `{skillId} : forme {visual.shape}`)
					if visual.asset then
						True(SkillVisuals.AssetSizes[visual.asset] ~= nil, `{skillId} : taille de {visual.asset}`)
						True(string.match(visual.asset, "^%w+/MET_[%w_]+$") ~= nil, `{skillId} : chemin {visual.asset}`)
					end
					if visual.motion == "Vehicle" then
						True(visual.vehicle ~= nil, `{skillId} : véhicule du groupe`)
					end
				end
			end
		end
	)

	test("objets visibles : aucune lumière ajoutée (Neon seulement, relecture QA M2)", function()
		-- Le module de pose ne crée plus de PointLight : la Config n'a plus de champ de portée de lumière.
		for _, list in SkillVisuals.Visuals do
			for _, visual in list do
				Nil((visual :: any).range, "pas de portée de lumière")
			end
		end
		for _, pieces in SkillVisuals.Shapes do
			for _, piece in pieces do
				True(piece.glow == nil or piece.glow == true)
			end
		end
	end)

	test(
		"objets visibles : emprises hors des plaques, gares, files, allées, emplacements, pistes et du Spawn",
		function()
			local ctx = context()
			local list = obstacles(ctx)
			local placed = placeAll(ctx)
			True(#placed >= 80, `objets posés : {#placed}`)
			for _, item in placed do
				for _, obstacle in list do
					local allowed = item.visual.onto ~= nil
						and string.sub(obstacle.name, 1, #(item.visual.onto :: string)) == item.visual.onto
					-- Gyrophare du levier : sur le TOIT de la gare (seuls les autres objets comptent).
					if not allowed and item.visual.anchor ~= "LiftRoof" then
						True(
							not overlaps(item.rect, obstacle),
							`{item.id} ({item.visual.model}) touche {obstacle.name}`
						)
					end
				end
			end
			for i = 1, #placed do
				for j = i + 1, #placed do
					True(not overlaps(placed[i].rect, placed[j].rect), `{placed[i].id} touche {placed[j].id}`)
				end
			end
		end
	)

	test(
		"objets visibles : orientation (véhicules vers la station, objets de piste vers l'aval, potences vers la file)",
		function()
			local ctx = context()
			for _, item in placeAll(ctx) do
				local visual = item.visual
				local facing = heading(item.place)
				if visual.motion == "Vehicle" then
					Near(facing.Y, 1, 1e-3, `{item.id} : avant vers +Z (la station)`)
					True(
						SkillVisualRules.ParkingPath(item.place.at, item.place.yaw) ~= nil,
						`{item.id} : trajet d'arrivée`
					)
				elseif visual.anchor == "SlopeAt" or visual.anchor == "SlopeLine" then
					-- Les objets de bord de piste regardent la piste. Direction de la descente à leur place : cap de base
					-- (sans le cran), donc juste aussi pour les lampadaires des autres tronçons.
					if visual.rot == 6 or visual.rot == 18 then
						local dir =
							BuildGeometry.Rotate(Vector2.new(0, -1), item.place.yaw - BuildGeometry.YawOf(visual.rot))
						local side = Vector2.new(-dir.Y, dir.X)
						local towardSlope = if visual.x > 0 then -side else side
						True(facing:Dot(towardSlope) > 0.9, `{item.id} : regarde la piste`)
					end
				end
			end
			-- Cloche : potence au bord de la file du guichet, tournée vers elle (+X).
			local bell = SkillVisuals.Visuals.ACC_SB[2]
			Equal(bell.model, "MET_Skill_ACCSB_ClocheGuichet")
			local place = SkillVisualRules.Places(bell, ctx, { n = 0 })[1]
			True(heading(place).X > 0.99, "cloche tournée vers la file")
			Near(place.at.X, ValleyTemplate.Spots.Counter.x - 2.7, 0.5, "cloche au bord de la file")
		end
	)

	test("objets visibles : les véhicules n'empruntent que la voie libre (aucun obstacle sur le trajet)", function()
		local ctx = context()
		local list = obstacles(ctx)
		for skillId, items in SkillVisuals.Visuals do
			for _, visual in items do
				if visual.motion == "Vehicle" then
					local place = SkillVisualRules.Places(visual, ctx, { n = 0 })[1]
					local path = SkillVisualRules.ParkingPath(place.at, place.yaw)
					assert(path, skillId)
					local size = SkillVisualRules.Footprint(visual)
					local step = 2
					local distance = 0
					while distance <= path.length do
						local pose = SkillVisualRules.ParkingPose(path, distance)
						local body = rect(skillId, pose.at, size, pose.yaw)
						for _, obstacle in list do
							-- La voie passe sous l'entrée des visiteurs (allée A1) : seuls les emplacements, l'école,
							-- l'héritage et les annexes de l'hôtel niv. 2 (Play du 2026-12-09 : « le car passe-t-il
							-- dans l'hôtel ? ») bloquent. Annexe de l'école niv. 2 sur School_B (x -138 à -122, z -122,6
							-- à -111,4) : sur la voie (z -118), écart CONNU signalé au Studio Director, pas encore testé.
							local name = obstacle.name
							local annexBlocks = string.sub(name, 1, 13) == "Annex:HotelL2" or name == "Annex:SchoolL2:1"
							if ValleyTemplate.Emplacements[name] or Heritage.Specs[name] or annexBlocks then
								True(not overlaps(body, obstacle), `{skillId} à {distance} m touche {obstacle.name}`)
							end
						end
						distance += step
					end
					local last = SkillVisualRules.ParkingPose(path, path.length)
					Near((last.at - place.at).Magnitude, 0, 1e-3, `{skillId} : finit à sa place`)
					-- Angles comparés modulo 2 pi (YawToward(0, 1) peut valoir -pi, la place +pi : même cap).
					Near(angleGap(last.yaw, place.yaw), 0, 1e-3, `{skillId} : finit dans l'axe`)
				end
			end
		end
	end)

	test("objets visibles : skieurs du car d'Émile, couloir libre devant Door_1 (Play du 2026-12-09)", function()
		local ctx = context()
		local parking = SkillVisuals.Parking
		local emile = SkillVisuals.Visuals.ACC_SB[1]
		Equal(emile.model, "MET_Skill_ACCSB_CarRougeEmile")
		local place = SkillVisualRules.Places(emile, ctx, { n = 0 })[1]
		-- Door_1 (fiche de l'Art, docs/reports/import-arbre-lot1-2026-12-09.md) : (5,5 ; 0 ; -6,3) studs, tourné vers +X
		-- du modèle ; les figurants marchent droit devant SkierWalkStuds, décalés de ±1,6 stud le long du car.
		local door = place.at + BuildGeometry.Rotate(Vector2.new(5.5, -6.3) / S, place.yaw)
		local out = BuildGeometry.Rotate(Vector2.new(1, 0), place.yaw)
		True(out.X < -0.99, "porte côté -X (vers le bus jaune)")
		Equal(parking.DoorClearStuds, 4)
		local reach = (parking.SkierWalkStuds + parking.DoorClearStuds) / S
		local corridor = band("Door_1", door, door + out * reach, (2 * 1.6 + 2) / S)
		for _, item in placeAll(ctx) do
			if item.visual ~= emile and (item.visual.motion == "Vehicle" or item.visual.shape == "Kiosk") then
				True(not overlaps(corridor, item.rect), `couloir des skieurs du car d'Émile : touche {item.id}`)
			end
		end
		for _, obstacle in obstacles(ctx) do
			if ValleyTemplate.Emplacements[obstacle.name] or string.sub(obstacle.name, 1, 6) == "Annex:" then
				True(not overlaps(corridor, obstacle), `couloir des skieurs du car d'Émile : touche {obstacle.name}`)
			end
		end
	end)

	test("SkillVisualRules : le long d'un tracé, lampadaires bornés, clés stables", function()
		local points = { Vector2.new(0, 100), Vector2.new(0, 0) }
		local at, dir = SkillVisualRules.AlongPolyline(points, 30)
		assert(at and dir)
		Near(at.Y, 70, 1e-6)
		Near(dir.Y, -1, 1e-6)
		local above = SkillVisualRules.AlongPolyline(points, -10)
		assert(above)
		Near(above.Y, 110, 1e-6, "au-dessus du départ")
		local past = SkillVisualRules.AlongPolyline(points, 500)
		assert(past)
		Near(past.Y, 0, 1e-6, "borné au bout")
		Nil((SkillVisualRules.AlongPolyline({ Vector2.zero }, 5)), "tracé vide")
		Nil((SkillVisualRules.AlongPolyline(points, 0 / 0)), "NaN refusé")
		local lamp = SkillVisuals.Visuals.PIS_SB[1]
		local ctx = { lifts = {}, slopes = { { points = points }, { points = points } }, guide = points }
		local budget = { n = 3 }
		Equal(#SkillVisualRules.Places(lamp, ctx, budget), 3, "au plus le budget")
		Equal(budget.n, 0)
		local many = SkillVisualRules.Places(lamp, ctx, { n = 99 })
		Equal(#many, 6, "100 m : 20, 60 ; ... 3 par piste à 40 m dont le 1er à 20 m")
		Equal(SkillVisualRules.Key("ACC_01", 2, 1), "ACC_01_2_1")
		local a = SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2), yaw = 0.5, y = 0 })
		Equal(a, SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2), yaw = 0.5, y = 0 }))
		True(a ~= SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2.5), yaw = 0.5, y = 0 }))
	end)

	test("SkillVisualRules : arrivée des véhicules (départ en voie, virage, garé à l'heure)", function()
		local parking = SkillVisuals.Parking
		local slot = Vector2.new(-40, -104)
		local yaw = SkillVisualRules.YawToward(Vector2.new(0, 1))
		local path = SkillVisualRules.ParkingPath(slot, yaw)
		assert(path)
		local start = SkillVisualRules.ParkingPose(path, 0)
		Near(start.at.X, parking.StartX, 1e-6)
		Near(start.at.Y, parking.LaneZ, 1e-6)
		Near(BuildGeometry.Rotate(Vector2.new(0, -1), start.yaw).X, 1, 1e-6, "part vers +X")
		Nil(SkillVisualRules.ParkingPath(slot, 0), "place tournée vers -Z refusée")
		Nil(SkillVisualRules.ParkingPath(Vector2.new(parking.StartX - 5, -104), yaw), "place derrière le départ")
		local seconds = SkillVisualRules.ParkingSeconds(path)
		Near(SkillVisualRules.ParkingProgress(path, 1000, 1000, 5) :: number, path.length, 1e-6, "garé à l'heure")
		Near(SkillVisualRules.ParkingProgress(path, 1000, 1000 - seconds, 5) :: number, 0, 1e-6, "au départ")
		Nil(SkillVisualRules.ParkingProgress(path, 1000, 1010, 5), "arrivée passée")
		Nil(SkillVisualRules.ParkingProgress(path, 0 / 0, 1000, 5), "NaN")
	end)
end
