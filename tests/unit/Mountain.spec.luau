--!strict
-- Mountain.spec : tests de l'échelle du monde (Config/World, une seule constante StudsPerMeter), du gabarit de vallée et du relief local (Config/ValleyTemplate, recopié par tools/studio/BuildMountain.luau). Propriétaire : lead-luau-developer.
-- docs/TechnicalArchitecture.md §8 nonies. Le relief testé ici est le gabarit d'UNE vallée (identique pour les 6,
-- DEC-011) ; le raccord au massif et l'horizon sont faits par l'outil Studio (hors gabarit, non testables ici).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiftRules = require(ReplicatedStorage.Shared.Utilities.LiftRules)
local SlopeRules = require(ReplicatedStorage.Shared.Utilities.SlopeRules)
local StationRules = require(ReplicatedStorage.Shared.Utilities.StationRules)
local TestKit = require(script.Parent.TestKit)
local TrackModels = require(ReplicatedStorage.Shared.Utilities.TrackModels)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local scaled = ValleyTemplate.Scaled(S)

local function zonesOf(kind: string): { BuildGeometry.Zone }
	local list: { BuildGeometry.Zone } = {}
	for _, zone in scaled.zones do
		if zone.kind == kind then
			table.insert(list, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	return list
end

local function templateZone(kind: string): ValleyTemplate.ZoneSpec
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == kind then
			return zone
		end
	end
	error(`zone {kind} absente du gabarit`)
end

-- Solde explicite des contextes de pose (180 €, l'ancien départ) : depuis ACCUEIL_10_MIN §12, le départ est de 10 €
-- et la piste et le téléski de l'accueil sont offerts (plaques OpenSlope / OpenTBar) ; ces tests vérifient la pose
-- libre, qui doit rester possible avec un solde courant.
local BALANCE = 18_000

return function(test: TestKit.TestFn)
	-- ===== Échelle : une seule constante =====

	test("échelle : les longueurs liées à la carte suivent StudsPerMeter, celles de l'avatar non", function()
		True(S > 0)
		Equal(World.MetersToStuds(1), S)
		Near(World.StudsToMeters(World.MetersToStuds(316)), 316, 1e-9)
		Equal(World.TrackSampleStep, World.MetersToStuds(8))
		Equal(World.TrackMinSegment, World.MetersToStuds(8))
		Equal(World.LiftMinRise, World.MetersToStuds(4))
		Equal(Limits.MaxBuildReach, World.MetersToStuds(300))
		Equal(SlopeRules.AutoMargin, World.MetersToStuds(2))
		Equal(SlopeRules.LiftStationMargin, World.MetersToStuds(2))
		Equal(StationRules.ReachStuds, World.MetersToStuds(Economy.Slope.StationReach))
		-- Échelle de l'avatar (critère 19c) : inchangées.
		Equal(World.SpawnClearRadius, 12)
		Equal(World.AvatarClearance, 3)
		Equal(World.MaxFootingDrop, 3)
		Equal(World.SlopeMinSegmentDrop, 0.5)
	end)

	test("largeur visuelle des pistes (Art Bible §28.1) : 48 / 40 / 36 / 32, jamais moins de 32", function()
		Equal(World.SlopeMinWidth, 32)
		Equal(World.SlopeWidthFor("Green"), 48)
		Equal(World.SlopeWidthFor("Blue"), 40)
		Equal(World.SlopeWidthFor("Red"), 36)
		Equal(World.SlopeWidthFor("Black"), 32)
		Equal(World.SlopeWidthFor("Inconnue"), 40, "repli : bleue")
		Equal(World.SlopeWidth, 40)
		for _, width in World.SlopeWidths do
			True(width >= World.SlopeMinWidth and width <= Limits.SlopeWidthMax, "dans les bornes du codage")
		end
	end)

	test("World tire son gabarit de ValleyTemplate (mètres x StudsPerMeter)", function()
		Equal(World.DefaultBoundsMin, BuildGeometry.SnapPoint(ValleyTemplate.BoundsMin * S))
		Equal(World.DefaultBoundsMax, BuildGeometry.SnapPoint(ValleyTemplate.BoundsMax * S))
		Equal(World.VisitorEntrance, BuildGeometry.SnapPoint(ValleyTemplate.VisitorEntrance * S))
		Equal(World.VisitorExit, BuildGeometry.SnapPoint(ValleyTemplate.VisitorExit * S))
		Equal(#World.GuideSlope, #ValleyTemplate.GuideSlope)
		for index, point in ValleyTemplate.GuideSlope do
			Equal(World.GuideSlope[index], BuildGeometry.SnapPoint(point * S))
		end
		True(World.DefaultBoundsMax.Y <= Limits.CoordinateLimit, "gabarit dans CoordinateLimit")
	end)

	-- ===== Gabarit =====

	test(
		"gabarit : 4 zones valides (ZoneProblem), Spawn dans le front de neige, entrée et sortie dans le gabarit",
		function()
			-- Alpha, lot 2 : 2e couloir Lift (télésiège, DEC-029 point 3) entièrement DANS la zone Slope (relief inchangé).
			Equal(#scaled.zones, 4)
			for kind, count in { Building = 1, Slope = 1, Lift = 2 } :: { [string]: number } do
				local zones = zonesOf(kind)
				Equal(#zones, count, kind)
				for _, zone in zones do
					Nil(BuildGeometry.ZoneProblem(zone, scaled.boundsMin, scaled.boundsMax), kind)
				end
			end
			local slopeZone = templateZone("Slope")
			local chairZone = ValleyTemplate.Zones[4]
			Equal(chairZone.kind, "Lift")
			True(chairZone.min.X >= slopeZone.min.X and chairZone.max.X <= slopeZone.max.X, "2e couloir : X dans Slope")
			True(chairZone.min.Y >= slopeZone.min.Y and chairZone.max.Y <= slopeZone.max.Y, "2e couloir : Z dans Slope")
			True(BuildGeometry.PointInAnyZone(zonesOf("Building"), scaled.spawn), "Spawn dans la zone Building")
			for _, p in { scaled.visitorEntrance, scaled.visitorExit } do
				True(p.X >= scaled.boundsMin.X and p.X <= scaled.boundsMax.X, "entrée/sortie : X")
				True(p.Y >= scaled.boundsMin.Y and p.Y <= scaled.boundsMax.Y, "entrée/sortie : Z")
			end
		end
	)

	test("gabarit : l'ancien front de neige de la greybox (sauvegardes de test) reste dans la zone Building", function()
		if S < 1 then
			return -- échelle < 1 : sans objet
		end
		local building = zonesOf("Building")
		for _, corner in
			{ Vector2.new(-150, -112), Vector2.new(150, -112), Vector2.new(-150, -8), Vector2.new(150, -8) }
		do
			True(BuildGeometry.PointInAnyZone(building, corner), `coin {corner}`)
		end
	end)

	-- ===== Relief =====

	test("relief : zones planes en travers et sans bruit ; front de neige à hauteur 0", function()
		for _, zone in ValleyTemplate.Zones do
			for i = 0, 14 do
				for j = 0, 14 do
					local x = zone.min.X + (zone.max.X - zone.min.X) * i / 14
					local z = zone.min.Y + (zone.max.Y - zone.min.Y) * j / 14
					local h = ValleyTemplate.HeightMeters(x, z)
					Near(h, ValleyTemplate.FloorMeters(z), 1e-9, `{zone.kind} ({x}, {z})`)
					if zone.kind == "Building" then
						Near(h, 0, 1e-9, "front de neige plat")
					end
				end
			end
		end
	end)

	test("relief : couloirs en pente régulière (montée continue, pente <= 30 %)", function()
		local slope = templateZone("Slope")
		local previous = ValleyTemplate.FloorMeters(slope.min.Y)
		local z = slope.min.Y + 2
		while z <= slope.max.Y do
			local h = ValleyTemplate.FloorMeters(z)
			True(h >= previous - 1e-9, `monte (z = {z})`)
			True((h - previous) / 2 <= 0.30, `pente <= 30 % (z = {z})`)
			previous = h
			z += 2
		end
		Near(ValleyTemplate.FloorMeters(slope.max.Y), 68, 0.5, "replat de la gare amont à 68 m")
	end)

	test("relief : deux vallées voisines se raccordent sans marche (bords x = ±200 m identiques)", function()
		local z = ValleyTemplate.BoundsMin.Y - 80
		while z <= ValleyTemplate.BoundsMax.Y + 80 do
			local left = ValleyTemplate.HeightMeters(ValleyTemplate.BoundsMin.X, z)
			local right = ValleyTemplate.HeightMeters(ValleyTemplate.BoundsMax.X, z)
			Near(left, right, 1e-6, `z = {z}`)
			z += 10
		end
	end)

	test("relief : continu (aucune paroi : pas plus de 10 m sur 2 m), déterministe, sous RaycastHeight", function()
		local highest = -math.huge
		local x = ValleyTemplate.BoundsMin.X
		while x <= ValleyTemplate.BoundsMax.X - 2 do
			local z = ValleyTemplate.BoundsMin.Y
			while z <= ValleyTemplate.BoundsMax.Y - 2 do
				local h = ValleyTemplate.HeightMeters(x, z)
				highest = math.max(highest, h)
				True(math.abs(ValleyTemplate.HeightMeters(x + 2, z) - h) <= 10, `marche en X ({x}, {z})`)
				True(math.abs(ValleyTemplate.HeightMeters(x, z + 2) - h) <= 10, `marche en Z ({x}, {z})`)
				z += 6
			end
			x += 6
		end
		Equal(ValleyTemplate.HeightMeters(-180.5, 312.25), ValleyTemplate.HeightMeters(-180.5, 312.25))
		True(highest * S < World.RaycastHeight, `point le plus haut {highest} m sous le départ du rayon`)
		True(highest > 60, "crêtes marquées")
	end)

	test("relief : tracé conseillé accepté (bleu, ~316 m), téléski conseillé trouvé, station ouverte", function()
		local heightAt = ValleyTemplate.HeightFn(S)
		local slopeContext: SlopeRules.SlopeContext = {
			zones = zonesOf("Slope"),
			slopeCount = 0,
			lifts = {},
			heightAt = heightAt,
			balance = BALANCE, -- solde de pose libre (180 €) : le départ de 10 € passe par les plaques offertes
			checkReach = true,
			reachFrom = scaled.spawn,
			liftZones = zonesOf("Lift"),
		}
		local ok, refusal, metrics = SlopeRules.Evaluate(slopeContext, World.GuideSlope, true)
		True(ok, `refus : {refusal}`)
		local m = metrics :: SlopeRules.SlopeMetrics
		Equal(m.difficulty, "Blue")
		True(m.lengthMeters > 300 and m.lengthMeters < 330, `longueur {m.lengthMeters}`)
		local liftContext: LiftRules.LiftContext = {
			zones = zonesOf("Lift"),
			liftCount = 0,
			slopes = { { points = World.GuideSlope } },
			heightAt = heightAt,
			balance = nil,
			allowSwap = true,
			checkReach = false,
		}
		local bottom, top = LiftRules.Suggest(liftContext, World.GuideSlope[1], World.GuideSlope[#World.GuideSlope])
		True(bottom ~= nil and top ~= nil, "téléski conseillé trouvé")
		local b, t = bottom :: Vector2, top :: Vector2
		local liftOk, liftRefusal = LiftRules.Evaluate(liftContext, b, t, true)
		True(liftOk, `téléski refusé : {liftRefusal}`)
		True(StationRules.IsOpen({
			nextId = 3,
			buildings = {},
			slopes = { { id = 1, width = World.SlopeWidth, paid = 0, points = World.GuideSlope } },
			lifts = { { id = 2, kind = "TBar", bottom = b, top = t, level = 1, paid = 0 } },
		}))
		-- Le tracé automatique depuis les extrémités du tracé conseillé aboutit aussi.
		local route, autoRefusal =
			SlopeRules.AutoRoute(slopeContext, World.GuideSlope[1], World.GuideSlope[#World.GuideSlope])
		True(route ~= nil and autoRefusal == nil, `tracé automatique : {autoRefusal}`)
	end)

	-- ===== Pistes (TrackModels, phase 3) =====

	local function line(from: Vector2, to: Vector2, step: number): { Vector2 }
		local list: { Vector2 } = {}
		local count = math.floor((to - from).Magnitude / step + 0.5)
		for index = 0, count do
			table.insert(list, from:Lerp(to, index / count))
		end
		return list
	end

	local function checkCoverage(segments: { TrackModels.RibbonSegment }, count: number)
		Equal(segments[1].first, 1, "première bande au départ")
		Equal(segments[#segments].last, count, "dernière bande à l'arrivée")
		for index = 2, #segments do
			Equal(segments[index].first, segments[index - 1].last, "bandes contiguës")
		end
	end

	test("ruban : ligne droite plate = une bande ; longueur maximale ; coupures imposées", function()
		local straight = line(Vector2.zero, Vector2.new(0, 60), 6)
		local flat = table.create(#straight, 0)
		local one = TrackModels.RibbonSegments(straight, flat, 0.15, 96)
		Equal(#one, 1)
		Equal(one[1].first, 1)
		Equal(one[1].last, #straight)
		Equal(one[1].raise, 0)

		local long = line(Vector2.zero, Vector2.new(0, 300), 6)
		local segments = TrackModels.RibbonSegments(long, table.create(#long, 0), 0.15, 96)
		checkCoverage(segments, #long)
		True(#segments >= 4, "300 studs en bandes de 96 au plus")
		for _, segment in segments do
			True((long[segment.last] - long[segment.first]).Magnitude <= 96 + 1e-6, "longueur maximale")
		end

		local cut = TrackModels.RibbonSegments(straight, flat, 0.15, 96, { [4] = true })
		Equal(#cut, 2)
		Equal(cut[1].last, 4)
		checkCoverage(cut, #straight)
	end)

	test("ruban : coupure au coude ; jamais sous le terrain (relevage)", function()
		local bend = line(Vector2.zero, Vector2.new(0, 30), 6)
		for _, p in line(Vector2.new(0, 30), Vector2.new(30, 30), 6) do
			if p ~= bend[#bend] then
				table.insert(bend, p)
			end
		end
		local segments = TrackModels.RibbonSegments(bend, table.create(#bend, 0), 0.15, 96)
		checkCoverage(segments, #bend)
		Equal(segments[1].last, 6, "la première bande s'arrête au coude")

		-- Terrain bosselé (bosses sous la tolérance) puis rampe : chaque échantillon reste sous la bande relevée.
		local path = line(Vector2.zero, Vector2.new(0, 120), 6)
		local heights: { number } = {}
		for index in path do
			heights[index] = (if index % 3 == 0 then 0.1 else 0) + math.max(0, index - 12) * 0.8
		end
		local bands = TrackModels.RibbonSegments(path, heights, 0.15, 96)
		checkCoverage(bands, #path)
		for _, band in bands do
			True(band.raise >= 0, "relevage positif")
			for k = band.first, band.last do
				local t = (k - band.first) / math.max(1, band.last - band.first)
				local under = heights[band.first] + (heights[band.last] - heights[band.first]) * t + band.raise
				True(heights[k] <= under + 1e-9, `échantillon {k} sous la bande`)
			end
		end
	end)

	test("jalons : quinconce tous les 12 studs en ligne droite, 8 dans les virages, côtés alternés", function()
		local straight = { Vector2.zero, Vector2.new(0, 200) }
		local placements = TrackModels.MarkerPlacements(straight, function(_: number): number
			return 10
		end)
		Equal(#placements, 16)
		Equal(placements[1].distance, 6)
		for index, placement in placements do
			Near(math.abs(placement.position.X), 10, 1e-9, "à l'offset de l'axe")
			if index > 1 then
				Equal(placement.side, -placements[index - 1].side, "côtés alternés")
				Near(placement.distance - placements[index - 1].distance, 12, 1e-9, "pas de 12")
			end
		end
		local corner = { Vector2.zero, Vector2.new(0, 100), Vector2.new(100, 100) }
		local turning = TrackModels.MarkerPlacements(corner, function(_: number): number
			return 10
		end)
		local tight = false
		for index = 2, #turning do
			if math.abs(turning[index].distance - turning[index - 1].distance - 8) < 1e-9 then
				tight = true
			end
		end
		True(tight, "pas resserré dans le virage")
	end)

	test("largeur du ruban : aire de départ x1,25, aire d'arrivée x1,5 (40 derniers studs)", function()
		Equal(TrackModels.RibbonWidth(40, 10, 300), 50)
		Equal(TrackModels.RibbonWidth(40, 150, 300), 40)
		Equal(TrackModels.RibbonWidth(40, 270, 300), 60)
	end)

	test("piste conseillée en repli greybox : budget de pièces, ruban au-dessus de la neige", function()
		local heightAt = ValleyTemplate.HeightFn(S)
		local metrics = SlopeRules.Measure(World.GuideSlope, heightAt) :: SlopeRules.SlopeMetrics
		True(metrics ~= nil, "tracé mesuré")
		local model = TrackModels.CreateSlope(CFrame.identity, {
			samples = metrics.samples,
			heights = metrics.heights,
			points = metrics.points,
			pointHeights = metrics.pointHeights,
			difficulty = metrics.difficulty,
			width = World.SlopeWidthFor(metrics.difficulty),
			heightAt = heightAt,
		})
		local parts = TrackModels.CountParts(model)
		print(`[Mountain.spec] piste conseillée ({metrics.lengthMeters} m) : {parts} pièces`)
		True(parts <= 320, `budget de pièces : {parts}`)
		local ribbon = model:FindFirstChild("Ribbon") :: Model
		local markers = model:FindFirstChild("Markers") :: Model
		local ends = model:FindFirstChild("Ends") :: Model
		True(ribbon ~= nil and markers ~= nil and ends ~= nil, "Ribbon, Markers, Ends")
		True(#markers:GetChildren() >= 40, "jalons le long de la piste")
		local fences = 0
		for _, child in ends:GetChildren() do
			if child.Name == "FinishFence" then
				fences += 1
			end
		end
		Equal(fences, 0, "plus de barrières d'arrivée (test PS5 du 2026-12-08)")
		for _, child in ribbon:GetChildren() do
			if child:IsA("BasePart") and child.Name:sub(1, 6) == "Strip_" then
				local top = child.CFrame * CFrame.new(0, child.Size.Y / 2, 0)
				local ground = heightAt(Vector2.new(top.X, top.Z)) :: number
				True(top.Y >= ground - 0.25, `{child.Name} au-dessus de la neige`)
			end
		end
		model:Destroy()
	end)
end
