--!strict
-- BuildGeometry.spec : tests de la géométrie pure (crans de rotation, zone orientée, emprises, chevauchement 2D, repère local). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Tolérance 1e-4 : CFrame, Vector2 et Vector3 stockent leurs composantes en float32.

local function nearV2(actual: Vector2, expected: Vector2, label: string)
	Near(actual.X, expected.X, 1e-4, `{label} (X)`)
	Near(actual.Y, expected.Y, 1e-4, `{label} (Z)`)
end

return function(test: TestKit.TestFn)
	-- ===== Crans de rotation =====

	test("rotation : crans de 15°, normalisation et boucle 0..23", function()
		Equal(BuildGeometry.NormalizeRot(0), 0)
		Equal(BuildGeometry.NormalizeRot(24), 0)
		Equal(BuildGeometry.NormalizeRot(-1), 23)
		Equal(BuildGeometry.NormalizeRot(49), 1)
		Equal(BuildGeometry.RotateStep(23, 1), 0, "23 + 1 -> 0")
		Equal(BuildGeometry.RotateStep(0, -1), 23, "0 - 1 -> 23")
		Equal(BuildGeometry.DegreesOf(1), 15)
		Equal(BuildGeometry.DegreesOf(6), 90)
		Near(BuildGeometry.YawOf(6), math.pi / 2, 1e-9)
		Near(BuildGeometry.YawOf(12), math.pi, 1e-9)
		local rot = 0
		for _ = 1, 24 do
			rot = BuildGeometry.RotateStep(rot, 1)
		end
		Equal(rot, 0, "24 crans = un tour")
	end)

	test("rotation du plan : même sens que CFrame.Angles(0, yaw, 0)", function()
		for step = 0, 23 do
			local yaw = BuildGeometry.YawOf(step)
			local v = Vector2.new(3, -7)
			local world = CFrame.Angles(0, yaw, 0):PointToWorldSpace(Vector3.new(v.X, 0, v.Y))
			nearV2(BuildGeometry.Rotate(v, yaw), Vector2.new(world.X, world.Z), `cran {step}`)
			nearV2(BuildGeometry.Unrotate(BuildGeometry.Rotate(v, yaw), yaw), v, `aller-retour cran {step}`)
			Near(BuildGeometry.YawOfCFrame(CFrame.Angles(0, yaw, 0)) % (2 * math.pi), yaw % (2 * math.pi), 1e-4)
		end
	end)

	-- ===== Zones orientées =====

	test("point dans une zone alignée : intérieur, bord, extérieur", function()
		local zone: BuildGeometry.Zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }
		True(BuildGeometry.PointInZone(zone, Vector2.new(0, -60)), "centre")
		True(BuildGeometry.PointInZone(zone, Vector2.new(150, -8)), "coin (bord compris)")
		Equal(BuildGeometry.PointInZone(zone, Vector2.new(150.1, -60)), false, "juste dehors en X")
		Equal(BuildGeometry.PointInZone(zone, Vector2.new(0, -7.9)), false, "juste dehors en Z")
	end)

	test("point dans une zone orientée à 45°", function()
		local zone: BuildGeometry.Zone = { center = Vector2.zero, half = Vector2.new(10, 2), yaw = math.rad(45) }
		-- L'axe long (X de la zone) est tourné de 45° : le point (7, -7) est sur cet axe (sens de Rotate).
		local onAxis = BuildGeometry.Rotate(Vector2.new(9, 0), zone.yaw)
		True(BuildGeometry.PointInZone(zone, onAxis), "sur l'axe long, à 9 du centre")
		Equal(BuildGeometry.PointInZone(zone, Vector2.new(9, 0)), false, "même distance mais hors de l'axe tourné")
		Equal(BuildGeometry.PointInZone(zone, BuildGeometry.Rotate(Vector2.new(0, 3), zone.yaw)), false)
	end)

	test("zone tirée d'une Part : centre, demi-tailles et yaw dans le repère Origin", function()
		local origin = CFrame.new(400, 4, -760)
		local partCFrame = origin * CFrame.new(0, 20, -60) * CFrame.Angles(0, BuildGeometry.YawOf(3), 0)
		local zone = BuildGeometry.ZoneFromPart(origin, partCFrame, Vector3.new(300, 40, 104))
		nearV2(zone.center, Vector2.new(0, -60), "centre local")
		nearV2(zone.half, Vector2.new(150, 52), "demi-tailles")
		Near(zone.yaw, BuildGeometry.YawOf(3), 1e-4, "yaw")
	end)

	test("emprise : dans la zone seulement si tous ses coins le sont, rotation comprise", function()
		local zones: { BuildGeometry.Zone } = { { center = Vector2.zero, half = Vector2.new(20, 10), yaw = 0 } }
		local size = Vector2.new(20, 14)
		True(BuildGeometry.FootprintInZones(zones, Vector2.new(0, 0), size, 0))
		Equal(BuildGeometry.FootprintInZones(zones, Vector2.new(11, 0), size, 0), false, "dépasse en X")
		-- Tournée de 90° : 14 de large et 20 de profondeur -> dépasse la zone (profondeur 20 max, centrée).
		Equal(BuildGeometry.FootprintInZones(zones, Vector2.new(0, 1), size, BuildGeometry.YawOf(6)), false)
		True(BuildGeometry.FootprintInZones(zones, Vector2.new(0, 0), size, BuildGeometry.YawOf(6)), "pile à 90°")
		-- Deux zones accolées : une emprise à cheval est acceptée (chaque coin est dans l'une ou l'autre).
		local twin: { BuildGeometry.Zone } = {
			{ center = Vector2.new(-10, 0), half = Vector2.new(10, 10), yaw = 0 },
			{ center = Vector2.new(10, 0), half = Vector2.new(10, 10), yaw = 0 },
		}
		True(BuildGeometry.FootprintInZones(twin, Vector2.zero, Vector2.new(30, 10), 0))
		Equal(BuildGeometry.FootprintInZones({}, Vector2.zero, size, 0), false, "aucune zone")
	end)

	test("coins d'une emprise tournée : cohérents avec CFrame", function()
		local center, size, yaw = Vector2.new(5, -3), Vector2.new(20, 14), BuildGeometry.YawOf(5)
		local corners = BuildGeometry.Corners(center, size, yaw)
		Equal(#corners, 4)
		local frame = CFrame.new(center.X, 0, center.Y) * CFrame.Angles(0, yaw, 0)
		local expected = frame:PointToWorldSpace(Vector3.new(-10, 0, -7))
		nearV2(corners[1], Vector2.new(expected.X, expected.Z), "coin (-x, -z)")
	end)

	-- ===== Chevauchement 2D =====

	test("chevauchement : alignés, bords qui se touchent, séparés", function()
		local size = Vector2.new(10, 10)
		True(BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.new(9, 0), size, 0), "recouvrement de 1")
		Equal(BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.new(10, 0), size, 0), false, "bords en contact")
		Equal(BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.new(0, 10.5), size, 0), false, "séparés")
		True(BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.zero, Vector2.new(2, 2), 0), "inclus")
	end)

	test("chevauchement : rectangles tournés (axes séparateurs)", function()
		-- Deux carrés de 10 dont l'un tourné à 45° : sa demi-diagonale vaut 7,07.
		local size = Vector2.new(10, 10)
		local yaw45 = BuildGeometry.YawOf(3)
		True(
			BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.new(11.5, 0), size, yaw45),
			"pointe dans le carré"
		)
		Equal(
			BuildGeometry.RectsOverlap(Vector2.zero, size, 0, Vector2.new(12.2, 0), size, yaw45),
			false,
			"pointe à 0,13 du bord"
		)
		-- Long banc tourné de 90° le long d'un autre : 6 x 3, posés côte à côte sans contact.
		Equal(
			BuildGeometry.RectsOverlap(Vector2.zero, Vector2.new(6, 3), 0, Vector2.new(0, 3.1), Vector2.new(6, 3), 0),
			false
		)
		True(
			BuildGeometry.RectsOverlap(
				Vector2.zero,
				Vector2.new(6, 3),
				0,
				Vector2.new(0, 3.1),
				Vector2.new(6, 3),
				BuildGeometry.YawOf(6)
			),
			"tourné de 90° : 6 de profondeur, il recouvre"
		)
	end)

	-- ===== Repère de la vallée =====

	test("repère local : ToLocal / ToWorldFlat / ObjectCFrame (translation seule)", function()
		local origin = CFrame.new(-400, 4, 440)
		local p = BuildGeometry.ToLocal(origin, Vector3.new(-390, 50, 400))
		nearV2(p, Vector2.new(10, -40), "monde -> local")
		local back = BuildGeometry.ToWorldFlat(origin, p)
		Near(back.X, -390, 1e-4)
		Near(back.Z, 400, 1e-4)
		Near(back.Y, 4, 1e-4, "hauteur de l'Origin")
		local cframe = BuildGeometry.ObjectCFrame(origin, Vector2.new(10, -40), 6, 12.5)
		Near(cframe.Y, 12.5, 1e-4, "posé à la hauteur du sol")
		Near(cframe.X, -390, 1e-4)
		Near(BuildGeometry.YawOfCFrame(cframe), math.pi / 2, 1e-4, "cran 6 = 90°")
	end)

	test("arrondi au demi-stud (ce que la sauvegarde garde)", function()
		nearV2(BuildGeometry.SnapPoint(Vector2.new(10.26, -3.74)), Vector2.new(10.5, -3.5), "arrondi")
		nearV2(BuildGeometry.SnapPoint(Vector2.new(-0.2, 0.2)), Vector2.new(0, 0), "vers 0")
	end)

	-- ===== Correctif QA E3-03 c (jalon 5) : contrôle minimal des zones lues sur la carte =====

	test("E3-03 c : zones du gabarit acceptées ; trop petite, démesurée ou hors gabarit -> problème", function()
		local boundsMin, boundsMax = Vector2.new(-200, -120), Vector2.new(200, 440)
		local function zone(cx: number, cz: number, hx: number, hz: number, yaw: number?): BuildGeometry.Zone
			return { center = Vector2.new(cx, cz), half = Vector2.new(hx, hz), yaw = yaw or 0 }
		end
		Equal(BuildGeometry.ZoneProblem(zone(0, -60, 150, 52), boundsMin, boundsMax), nil, "Building du gabarit")
		Equal(BuildGeometry.ZoneProblem(zone(-65, 216, 85, 216), boundsMin, boundsMax), nil, "Slope du gabarit")
		Equal(BuildGeometry.ZoneProblem(zone(70, 216, 30, 216), boundsMin, boundsMax), nil, "Lift du gabarit")
		Equal(BuildGeometry.ZoneProblem(zone(0, 0, 1, 50), boundsMin, boundsMax), "zone trop petite")
		Equal(BuildGeometry.ZoneProblem(zone(0, 0, 0 / 0, 50), boundsMin, boundsMax), "zone trop petite", "NaN")
		Equal(BuildGeometry.ZoneProblem(zone(0, 0, 2000, 50), boundsMin, boundsMax), "zone démesurée")
		Equal(
			BuildGeometry.ZoneProblem(zone(0, 500, 20, 20), boundsMin, boundsMax),
			"zone hors du gabarit de la vallée",
			"zone déplacée hors de la vallée"
		)
		Equal(
			BuildGeometry.ZoneProblem(zone(190, 0, 20, 20, math.rad(45)), boundsMin, boundsMax),
			"zone hors du gabarit de la vallée",
			"coin tourné qui dépasse"
		)
	end)

	-- ===== Guide de prise en main (§8 sexies) =====

	test(
		"point le plus proche dans une zone rétrécie : dedans inchangé, dehors ramené, zone tournée, aucune zone",
		function()
			local slope: BuildGeometry.Zone = { center = Vector2.new(-65, 216), half = Vector2.new(85, 216), yaw = 0 }
			nearV2(
				BuildGeometry.ClosestPointInZones({ slope }, Vector2.new(-40, 200), 2) :: Vector2,
				Vector2.new(-40, 200),
				"dedans"
			)
			nearV2(
				BuildGeometry.ClosestPointInZones({ slope }, Vector2.new(60, 300), 2) :: Vector2,
				Vector2.new(18, 300),
				"à droite"
			)
			nearV2(
				BuildGeometry.ClosestPointInZones({ slope }, Vector2.new(19.5, 300), 2) :: Vector2,
				Vector2.new(18, 300),
				"bande de marge"
			)
			nearV2(
				BuildGeometry.ClosestPointInZones({ slope }, Vector2.new(-300, -50), 2) :: Vector2,
				Vector2.new(-148, 2),
				"coin"
			)
			local turned: BuildGeometry.Zone = { center = Vector2.zero, half = Vector2.new(10, 10), yaw = math.rad(90) }
			local inside = BuildGeometry.ClosestPointInZones({ turned }, Vector2.new(50, 0), 1) :: Vector2
			True(BuildGeometry.PointInZone(turned, inside), "zone tournée : résultat dans la zone")
			Near(inside.X, 9, 1e-4, "zone tournée : X ramené à 10 - 1")
			Equal(BuildGeometry.ClosestPointInZones({}, Vector2.zero, 2), nil, "aucune zone")
		end
	)
end
