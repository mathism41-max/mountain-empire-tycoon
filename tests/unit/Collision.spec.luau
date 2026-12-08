--!strict
-- Collision.spec : tests des règles pures du critère 19c (risques QA R1 à R3, 2026-12-06) : zone d'apparition, point d'apparition libre pour les stations anciennes, avatars, visée de départ, appui au sol des bâtiments et des gares. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiftRules = require(ReplicatedStorage.Shared.Utilities.LiftRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local TestKit = require(script.Parent.TestKit)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

-- Gabarit greybox (tools/studio/BuildGreybox.luau) : zone Building X [-150, 150] x Z [-112, -8], Spawn (0, -100).
local ZONE: BuildGeometry.Zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }
local SPAWN = Vector2.new(0, -100)

local function context(overrides: { [string]: any }?): ConstructionRules.PlacementContext
	local ctx: { [string]: any } = { zones = { ZONE }, buildings = {}, stationOpen = true, balance = 18_000 }
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function record(id: number, kind: Station.BuildingKind, x: number, z: number, rot: number): Station.BuildingRecord
	local spec = Buildings.Specs[kind]
	return { id = id, kind = kind, x = x, z = z, rot = rot, level = 1, paid = spec.cost, gifted = false }
end

local function flat(height: number): (Vector2) -> number?
	return function(_: Vector2): number?
		return height
	end
end

-- Sol qui monte de `rate` stud par stud vers +Z.
local function incline(rate: number): (Vector2) -> number?
	return function(p: Vector2): number?
		return p.Y * rate
	end
end

return function(test: TestKit.TestFn)
	-- ===== Géométrie =====

	test("DistanceToRect : 0 dedans, distance au bord, au coin, rectangle tourné", function()
		local size = Vector2.new(20, 14)
		Equal(BuildGeometry.DistanceToRect(Vector2.new(3, 2), Vector2.zero, size, 0), 0, "dedans")
		Near(BuildGeometry.DistanceToRect(Vector2.new(13, 0), Vector2.zero, size, 0), 3, 1e-9, "bord X")
		Near(BuildGeometry.DistanceToRect(Vector2.new(13, 11), Vector2.zero, size, 0), 5, 1e-9, "coin (3, 4)")
		-- Tourné de 90° : l'emprise 20 x 14 devient 14 x 20.
		Near(
			BuildGeometry.DistanceToRect(Vector2.new(0, 13), Vector2.zero, size, BuildGeometry.YawOf(6)),
			3,
			1e-6,
			"tourné de 90°"
		)
	end)

	test("HeightRange : plus bas, plus haut, points sans terrain comptés", function()
		local points = { Vector2.new(0, 0), Vector2.new(0, 10), Vector2.new(0, -5), Vector2.new(999, 0) }
		local low, high, missing = BuildGeometry.HeightRange(points, function(p: Vector2): number?
			return if p.X > 500 then nil else p.Y
		end)
		Equal(low, -5)
		Equal(high, 10)
		Equal(missing, 1)
		local noneLow, noneHigh, noneMissing = BuildGeometry.HeightRange(points, function(_: Vector2): number?
			return nil
		end)
		Nil(noneLow)
		Nil(noneHigh)
		Equal(noneMissing, 4)
	end)

	-- ===== R1 : zone d'apparition =====

	test("R1 : emprise sur le Spawn -> SpawnArea ; loin -> accepté ; sans spawnPoint -> non vérifié", function()
		local ctx = context({ spawnPoint = SPAWN })
		local ok, refusal, price = ConstructionRules.CheckPlacement(ctx, "Rental", 0, -100, 0)
		Equal(ok, false)
		Equal(refusal, "SpawnArea")
		Equal(price, Buildings.Specs.Rental.cost, "prix renvoyé avec le refus")
		True((ConstructionRules.CheckPlacement(ctx, "Rental", 0, -60, 0)), "loin du Spawn")
		True((ConstructionRules.CheckPlacement(context(), "Rental", 0, -100, 0)), "ancien contexte (tests) inchangé")
	end)

	test("R1 : limite du disque World.SpawnClearRadius (bord à 12 studs accepté, 11 refusé)", function()
		Equal(World.SpawnClearRadius, 12, "valeur de référence de ce test")
		local ctx = context({ spawnPoint = SPAWN })
		-- Location 20 x 14 au cran 0 : bord bas à z - 7. Centre z = -81 -> bord à -88, 12 studs du Spawn.
		True((ConstructionRules.CheckPlacement(ctx, "Rental", 0, -81, 0)), "bord à 12 studs")
		local _, refusal = ConstructionRules.CheckPlacement(ctx, "Rental", 0, -82, 0)
		Equal(refusal, "SpawnArea", "bord à 11 studs")
		-- Même centre, tourné de 90° (14 x 20) : bord à -91, 9 studs -> refusé.
		local _, rotated = ConstructionRules.CheckPlacement(ctx, "Rental", 0, -81, 6)
		Equal(rotated, "SpawnArea", "rotation prise en compte")
		-- Un lampadaire (2 x 2) à 13 studs : accepté.
		True((ConstructionRules.CheckPlacement(ctx, "Lamp", 14, -100, 0)), "petit objet hors du disque")
	end)

	test("R1 : ordre des refus (Locked, OutOfZone avant SpawnArea ; SpawnArea avant Overlap et Funds)", function()
		local _, locked =
			ConstructionRules.CheckPlacement(context({ spawnPoint = SPAWN, stationOpen = false }), "Rental", 0, -100, 0)
		Equal(locked, "Locked")
		local existing = { record(1, "Cafe", 0, -100, 0) }
		local _, beforeOverlap = ConstructionRules.CheckPlacement(
			context({ spawnPoint = SPAWN, buildings = existing, balance = 0 }),
			"Rental",
			0,
			-100,
			0
		)
		Equal(beforeOverlap, "SpawnArea")
	end)

	test("R1 : la revalidation au chargement GARDE un bâtiment posé sur le Spawn (jamais supprimé)", function()
		local records = { record(1, "Rental", 0, -100, 0) }
		local kept, removed = ConstructionRules.Revalidate(records, { ZONE })
		Equal(#kept, 1)
		Equal(#removed, 0)
	end)

	test("R1 : FindSpawnPoint -> le Spawn s'il est libre, sinon le point libre le plus proche vers -Z", function()
		local free = ConstructionRules.FindSpawnPoint(SPAWN, {})
		Equal(free, SPAWN, "Spawn libre")
		local far = ConstructionRules.FindSpawnPoint(SPAWN, { record(1, "Cafe", 0, -40, 0) :: any })
		Equal(far, SPAWN, "bâtiment loin du Spawn")
		-- Location (20 x 14) centrée sur le Spawn : anneaux de 4 et 8 studs tous à < 3 studs de l'emprise ; premier
		-- candidat libre : anneau de 12 studs, direction -Z -> (0, -112).
		local buildings = { record(1, "Rental", 0, -100, 0) :: any }
		local moved = ConstructionRules.FindSpawnPoint(SPAWN, buildings)
		Equal(moved, Vector2.new(0, -112))
		local spec = Buildings.Specs.Rental
		local point = moved :: Vector2
		True(
			BuildGeometry.DistanceToRect(point, Vector2.new(0, -100), spec.footprint, 0) >= World.AvatarClearance,
			"hors de l'emprise, avec la marge d'avatar"
		)
		Equal(#buildings, 1, "aucun bâtiment retiré")
	end)

	test("R1 : FindSpawnPoint respecte isAllowed (terrain) et renvoie nil si rien n'est permis", function()
		local buildings = { record(1, "Rental", 0, -100, 0) :: any }
		local allowed = ConstructionRules.FindSpawnPoint(SPAWN, buildings, function(p: Vector2): boolean
			return p.Y >= -105 -- pas de terrain vers le bas du front de neige
		end)
		True(allowed ~= nil, "un autre point est trouvé")
		local point = allowed :: Vector2
		True(point.Y >= -105, "candidat permis")
		True(
			BuildGeometry.DistanceToRect(point, Vector2.new(0, -100), Buildings.Specs.Rental.footprint, 0)
				>= World.AvatarClearance,
			"libre"
		)
		True((point - SPAWN).Magnitude <= World.SpawnSearchRadius, "dans le rayon de recherche")
		Nil(
			ConstructionRules.FindSpawnPoint(SPAWN, buildings, function(_: Vector2): boolean
				return false
			end),
			"rien de permis -> nil (le serveur garde le Spawn)"
		)
	end)

	-- ===== R2 : avatars =====

	test("R2 : emprise sur un avatar ou à moins de World.AvatarClearance -> OnAvatar", function()
		Equal(World.AvatarClearance, 3, "valeur de référence de ce test")
		local center = Vector2.new(0, -60)
		local _, onIt = ConstructionRules.CheckPlacement(context({ avatars = { center } }), "Rental", 0, -60, 0)
		Equal(onIt, "OnAvatar", "avatar au centre")
		-- Bord droit de la location à x = 10 : avatar à x = 12 (2 studs) refusé, à x = 14 (4 studs) accepté.
		local _, close =
			ConstructionRules.CheckPlacement(context({ avatars = { Vector2.new(12, -60) } }), "Rental", 0, -60, 0)
		Equal(close, "OnAvatar", "à 2 studs du mur")
		True(
			(ConstructionRules.CheckPlacement(context({ avatars = { Vector2.new(14, -60) } }), "Rental", 0, -60, 0)),
			"à 4 studs du mur"
		)
		-- N'importe quel avatar de la liste (visiteur compris).
		local _, visitor = ConstructionRules.CheckPlacement(
			context({ avatars = { Vector2.new(100, -30), center } }),
			"Rental",
			0,
			-60,
			0
		)
		Equal(visitor, "OnAvatar", "deuxième avatar")
		True((ConstructionRules.CheckPlacement(context({ avatars = {} }), "Rental", 0, -60, 0)), "personne")
	end)

	test("R2 : ordre des refus (Overlap avant OnAvatar ; OnAvatar avant TooFar et Funds)", function()
		local existing = { record(1, "Cafe", 0, -60, 0) }
		local _, overlap = ConstructionRules.CheckPlacement(
			context({ buildings = existing, avatars = { Vector2.new(0, -60) } }),
			"Rental",
			0,
			-60,
			0
		)
		Equal(overlap, "Overlap")
		local _, avatar = ConstructionRules.CheckPlacement(
			context({
				avatars = { Vector2.new(0, -60) },
				checkReach = true,
				reachFrom = Vector2.new(0, 4000),
				balance = 0,
			}),
			"Rental",
			0,
			-60,
			0
		)
		Equal(avatar, "OnAvatar")
	end)

	test(
		"R2 : un bâtiment posé à la visée de départ ne recouvre jamais l'avatar (tous genres, tous crans)",
		function()
			local ahead = ConstructionRules.AimStartDistance()
			True(ahead > 0 and math.floor(ahead) == ahead, "distance entière")
			local avatar = Vector2.new(0, -100)
			for _, kind in Buildings.Order do
				for rot = 0, Limits.RotationSteps - 1 do
					for _, direction in { Vector2.new(0, 1), Vector2.new(1, 0), Vector2.new(-0.6, 0.8) } do
						local p = avatar + direction * ahead
						Equal(
							ConstructionRules.CoversAvatar(kind, p, rot, { avatar }),
							false,
							`{kind} cran {rot} direction {direction}`
						)
					end
				end
			end
		end
	)

	-- ===== R3 : appui au sol =====

	test("R3 : sol plat -> base au sol moins FootingSink, aucune fondation", function()
		local footing =
			ConstructionRules.MeasureFooting("Rental", Vector2.new(0, -60), 0, flat(10)) :: ConstructionRules.Footing
		True(footing ~= nil)
		Near(footing.baseY, 10 - World.FootingSink, 1e-9)
		Equal(footing.foundationDepth, 0)
		Equal(footing.drop, 0)
	end)

	test("R3 : bâtiment en dévers -> base au centre, fondation jusqu'au coin le plus bas", function()
		-- Location 20 x 14 au cran 0 centrée en z = -60 : coins à z = -67 et -53 ; sol = 0,1 x z.
		local footing =
			ConstructionRules.MeasureFooting("Rental", Vector2.new(0, -60), 0, incline(0.1)) :: ConstructionRules.Footing
		Near(footing.drop, 1.4, 1e-9, "écart sous l'emprise")
		Near(footing.baseY, -6 - World.FootingSink, 1e-9, "base au sol du centre")
		-- Le bas de la fondation (baseY - profondeur) passe sous le point le plus bas (-6,7) : rien ne flotte.
		Near(footing.baseY - footing.foundationDepth, -6.7 - 0.3, 1e-9, "fondation enterrée de 0,3 stud")
		True(footing.baseY - footing.foundationDepth < -6.7, "sous le coin aval")
	end)

	test("R3 : décoration en dévers -> base au point le plus bas, sans fondation", function()
		local footing =
			ConstructionRules.MeasureFooting("Tree", Vector2.new(0, -60), 0, incline(0.1)) :: ConstructionRules.Footing
		Near(
			footing.baseY,
			-6.3 - World.TreeSink,
			1e-9,
			"DEC-068 : point le plus bas (coin à z = -63), marge de l'arbre"
		)
		Equal(footing.foundationDepth, 0)
	end)

	test("R3 : coin sans terrain -> MeasureFooting nil et pose refusée OutOfZone", function()
		local holed = function(p: Vector2): number?
			return if p.X > 9 then nil else 0
		end
		Nil(ConstructionRules.MeasureFooting("Rental", Vector2.new(0, -60), 0, holed))
		local _, refusal = ConstructionRules.CheckPlacement(context({ heightAt = holed }), "Rental", 0, -60, 0)
		Equal(refusal, "OutOfZone")
	end)

	test("R3 : pente au-delà de World.MaxFootingDrop -> TooSteep (après TooFar, avant Funds)", function()
		Equal(World.MaxFootingDrop, 3, "valeur de référence de ce test")
		-- 0,3 stud / stud : location (14 de profondeur) 4,2 studs d'écart -> refusée ; sapin (6) 1,8 -> acceptée.
		local steep = incline(0.3)
		local _, rental = ConstructionRules.CheckPlacement(context({ heightAt = steep }), "Rental", 0, -60, 0)
		Equal(rental, "TooSteep")
		True((ConstructionRules.CheckPlacement(context({ heightAt = steep }), "Tree", 0, -60, 0)), "sapin accepté")
		local _, poor =
			ConstructionRules.CheckPlacement(context({ heightAt = steep, balance = 0 }), "Rental", 0, -60, 0)
		Equal(poor, "TooSteep", "pente avant fonds")
		local _, far = ConstructionRules.CheckPlacement(
			context({ heightAt = steep, checkReach = true, reachFrom = Vector2.new(0, 4000) }),
			"Rental",
			0,
			-60,
			0
		)
		Equal(far, "TooFar", "portée avant pente")
		True((ConstructionRules.CheckPlacement(context({ heightAt = flat(0) }), "Rental", 0, -60, 0)), "sol plat")
	end)

	test("R3 : socle de gare -> centre puis 4 coins orientés selon la ligne", function()
		local samples = LiftRules.StationSamples(Vector2.new(70, 20), Vector2.new(0, 200), 12)
		Equal(#samples, 5)
		Equal(samples[1], Vector2.new(70, 20), "centre d'abord")
		for index = 2, 5 do
			local offset = samples[index] - samples[1]
			Near(math.abs(offset.X), 6, 1e-6, `coin {index} X`)
			Near(math.abs(offset.Y), 6, 1e-6, `coin {index} Z`)
		end
		-- Ligne en diagonale : coins à 6 x racine(2) du centre, alignés sur la ligne et son travers.
		local diagonal = LiftRules.StationSamples(Vector2.zero, Vector2.new(100, 100), 12)
		for index = 2, 5 do
			Near(diagonal[index].Magnitude, 6 * math.sqrt(2), 1e-6, `coin diagonal {index}`)
		end
		Near(diagonal[2].Y, 0, 1e-6, "coin sur l'axe X (ligne à 45°)")
	end)
end
