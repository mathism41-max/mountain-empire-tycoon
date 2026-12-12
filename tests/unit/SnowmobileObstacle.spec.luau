--!strict
-- SnowmobileObstacle.spec : test d'obstacle de la motoneige sur de VRAIES pièces (rayons du moteur), bug du 2026-12-11 (motoneige à 0 km/h sur la plaque d'apparition, « obstacle 616 »). Propriétaire : lead-luau-developer.
-- Monde de test : un dossier posé très haut dans Workspace (Y = BASE), sol simulé par une fonction (plan incliné,
-- terrain du place ignoré), filtre d'exclusion = tout Workspace sauf ce dossier. Plaque reproduite d'après la fiche
-- docs/reports/import-pad-ornate-2026-12-09.md (dalle 8 × 0,55 × 8 enfoncée de 0,25 ; 4 poteaux 0,9 × 1,45 × 0,9 aux
-- coins). Conduite réelle par SnowmobileRules.Step (60 images/s), comme le service.
-- Doit tourner dans un Play (rayons du moteur) : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Ride = require(ReplicatedStorage.Shared.Types.Ride)
local Snowmobile = require(ReplicatedStorage.Shared.Config.Snowmobile)
local SnowmobileObstacle = require(ReplicatedStorage.Shared.Utilities.SnowmobileObstacle)
local SnowmobileRules = require(ReplicatedStorage.Shared.Utilities.SnowmobileRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local FRAME = 1 / 60
local BASE = 4000 -- studs : hauteur du monde de test (loin de la carte)
local NONE: Ride.RideEffect = { speedMultiplier = 1, passenger = false, climb = false }
local SINK = 0.25 -- PadModels.Sink
-- Repère de vallée tourné (30°) : le passage plan local -> monde est vérifié en même temps.
local ORIGIN = CFrame.new(37, BASE, -21) * CFrame.Angles(0, math.rad(30), 0)

type World = {
	folder: Folder,
	groundAt: (Vector2) -> number?,
	filter: { Instance },
}

-- Sol simulé : plan qui MONTE de `grade` vers -Z local (sens de conduite des tests : cap (0, -1)).
local function groundOf(grade: number): (Vector2) -> number?
	return function(p: Vector2): number?
		return BASE - grade * p.Y
	end
end

-- Exécute `body` dans un monde de test neuf, détruit ensuite (même si une assertion échoue).
local function withWorld(grade: number, body: (World) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "MET_SpecSnowmobileObstacle"
	folder.Parent = Workspace
	local filter: { Instance } = {}
	for _, child in Workspace:GetChildren() do
		if child ~= folder then
			table.insert(filter, child)
		end
	end
	local world: World = { folder = folder, groundAt = groundOf(grade), filter = filter }
	local ok, err = pcall(body, world)
	folder:Destroy()
	if not ok then
		error(err, 0)
	end
end

-- Boîte ancrée et solide : centre local (x, z), bas à `bottom` studs du sol (sous le centre), taille (sx, sy, sz).
local function box(world: World, name: string, at: Vector2, bottom: number, size: Vector3): Part
	local ground = world.groundAt(at) :: number
	local flat = ORIGIN:PointToWorldSpace(Vector3.new(at.X, 0, at.Y))
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = true
	part.Size = size
	part.CFrame = CFrame.new(flat.X, ground + bottom + size.Y / 2, flat.Z) * ORIGIN.Rotation
	part.Parent = world.folder
	return part
end

-- Plaque sculptée « chantier » (MET_Pad_Ornate_Work) posée à plat au niveau du sol sous son centre, comme PadService.
local function pad(world: World, center: Vector2)
	box(world, "Plate", center, -SINK, Vector3.new(8, 0.55, 8))
	for _, corner in { Vector2.new(-4, -4), Vector2.new(-4, 4), Vector2.new(4, -4), Vector2.new(4, 4) } do
		local at = center + corner
		-- Poteau : même bas que la dalle (plaque horizontale), pas le sol sous le coin.
		local ground = world.groundAt(center) :: number
		local shift = ground - (world.groundAt(at) :: number)
		box(world, "Pillar", at, shift - SINK, Vector3.new(0.9, 1.45, 0.9))
	end
end

local function probeOf(world: World): SnowmobileObstacle.Probe
	return SnowmobileObstacle.NewProbe(Workspace, ORIGIN, world.groundAt, world.filter)
end

-- ANCIENNE règle (SnowmobileService.blockedFn avant le 2026-12-12), gardée ici pour prouver que le cas est reproduit :
-- rayons horizontaux depuis le sol sous le départ, toute pièce touchée = mur.
local function oldBlocked(world: World): (Vector2, Vector2) -> boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = world.filter
	return function(from: Vector2, to: Vector2): boolean
		local delta = to - from
		local distance = delta.Magnitude
		if distance < 1e-6 then
			return false
		end
		local dir = delta / distance
		local ground = world.groundAt(from) :: number
		local right = Vector2.new(-dir.Y, dir.X)
		local worldDir = ORIGIN:VectorToWorldSpace(Vector3.new(dir.X, 0, dir.Y)) * (distance + Snowmobile.HalfLength)
		for _, side in { -1, 0, 1 } do
			local p = from + right * (side * Snowmobile.ObstacleHalfWidth)
			local flat = ORIGIN:PointToWorldSpace(Vector3.new(p.X, 0, p.Y))
			for _, height in { Snowmobile.ObstacleHeight, Snowmobile.ObstacleLowHeight } do
				if Workspace:Raycast(Vector3.new(flat.X, ground + height, flat.Z), worldDir, params) then
					return true
				end
			end
		end
		return false
	end
end

local function newBlocked(world: World): (Vector2, Vector2) -> boolean
	local probe = probeOf(world)
	return function(from: Vector2, to: Vector2): boolean
		return (SnowmobileObstacle.Sweep(probe, from, to))
	end
end

-- Gâchette à fond tout droit vers -Z local pendant `seconds` s, depuis `start` ; renvoie la conduite.
local function driveStraight(
	world: World,
	start: Vector2,
	seconds: number,
	isBlocked: (Vector2, Vector2) -> boolean
): SnowmobileRules.Drive
	local env: SnowmobileRules.Env = {
		heightAt = world.groundAt,
		inArea = function(_p: Vector2): boolean
			return true
		end,
		isBlocked = isBlocked,
	}
	local drive = SnowmobileRules.NewDrive(start, Vector2.new(0, -1), 0)
	local now = 0
	while now < seconds - 1e-9 do
		now += FRAME
		SnowmobileRules.Intent(drive, now, 1, 0)
		SnowmobileRules.Step(drive, now, FRAME, NONE, env)
	end
	return drive
end

return function(test: TestKit.TestFn)
	test("règle pure : marche franchissable jusqu'à ObstacleStepHeight, dessus inconnu = obstacle", function()
		True(SnowmobileObstacle.IsLowStep(0.3, 0), "dalle de plaque (0,3)")
		True(SnowmobileObstacle.IsLowStep(Snowmobile.ObstacleStepHeight, 0), "pile à la limite")
		Equal(SnowmobileObstacle.IsLowStep(1.2, 0), false, "poteau de lanterne (1,2) : obstacle")
		Equal(SnowmobileObstacle.IsLowStep(nil, 0), false, "dessus introuvable : obstacle")
		Equal(SnowmobileObstacle.IsLowStep(0.3, nil), false, "sol introuvable : obstacle")
		True(Snowmobile.ObstacleStepHeight < Snowmobile.ObstacleHeight, "un mur reste un mur")
	end)

	test(
		"cas du 2026-12-11 : plaque sur une montée de 9 % — l'ancienne règle bloque, la nouvelle franchit",
		function()
			withWorld(0.09, function(world)
				local padAt = Vector2.new(0, -12)
				pad(world, padAt)
				local old = driveStraight(world, Vector2.zero, 2.5, oldBlocked(world))
				True(old.obstacleStops > 0, "reproduit : l'ancienne règle voit la dalle comme un mur")
				True(old.pos.Y > padAt.Y + 4, `reproduit : arrêtée AVANT la plaque (z = {old.pos.Y})`)
				local fixed = driveStraight(world, Vector2.zero, 2.5, newBlocked(world))
				Equal(fixed.obstacleStops, 0, "nouvelle règle : aucun arrêt")
				True(fixed.pos.Y < padAt.Y - 8, `nouvelle règle : plaque traversée (z = {fixed.pos.Y})`)
			end)
		end
	)

	test("départ posé sur la plaque (le joueur debout dessus) : sortie acceptée et la motoneige roule", function()
		withWorld(0.09, function(world)
			local padAt = Vector2.new(0, -2)
			pad(world, padAt)
			local root = padAt + Vector2.new(0, 2) -- le joueur au milieu arrière de la dalle
			local point = SnowmobileRules.SummonPoint(root, Vector2.new(0, -1))
			local probe = probeOf(world)
			Equal((SnowmobileObstacle.Sweep(probe, root, point)), false, "pas d'« Overlap » au départ")
			local drive = driveStraight(world, point, 2, newBlocked(world))
			Equal(drive.obstacleStops, 0, "aucun arrêt")
			True(drive.traveled > 30, `la motoneige roule ({drive.traveled} studs)`)
		end)
	end)

	test("plancher bas sur terrain plat (quai, 0,9) : franchi ; l'ancienne règle le prenait pour un mur", function()
		withWorld(0, function(world)
			box(world, "Sidewalk", Vector2.new(0, -14), -0.1, Vector3.new(12, 1, 4))
			local old = driveStraight(world, Vector2.zero, 2, oldBlocked(world))
			True(old.obstacleStops > 0, "ancienne règle : bloquée")
			local fixed = driveStraight(world, Vector2.zero, 2, newBlocked(world))
			Equal(fixed.obstacleStops, 0, "nouvelle règle : franchi")
		end)
	end)

	test("toujours des obstacles : mur, banc (rangée basse, QA m4), poteau de lanterne de la plaque", function()
		withWorld(0.05, function(world)
			box(world, "Wall", Vector2.new(0, -15), -0.5, Vector3.new(10, 6, 1))
			local drive = driveStraight(world, Vector2.zero, 3, newBlocked(world))
			True(drive.obstacleStops > 0, "mur : arrêt")
			True(drive.pos.Y - Snowmobile.HalfLength > -14.5 - 1, `mur : jamais traversé (avant à {drive.pos.Y})`)
		end)
		withWorld(0, function(world)
			box(world, "Bench", Vector2.new(0, -15), 0, Vector3.new(5, 1.5, 1.2))
			local drive = driveStraight(world, Vector2.zero, 3, newBlocked(world))
			True(drive.obstacleStops > 0, "banc : arrêt")
			True(drive.pos.Y - Snowmobile.HalfLength > -14.4 - 1, "banc : jamais traversé")
		end)
		withWorld(0, function(world)
			pad(world, Vector2.new(-4, -16)) -- poteaux à x = -8 et x = 0 : celui de x = 0 sur l'axe de conduite
			local drive = driveStraight(world, Vector2.zero, 3, newBlocked(world))
			True(drive.obstacleStops > 0, "poteau de lanterne : arrêt")
			True(drive.pos.Y - Snowmobile.HalfLength > -11.55 - 1, "poteau : jamais traversé")
		end)
	end)

	test("muret caché derrière un plancher bas : le rayon bas franchit le plancher et s'arrête au muret", function()
		withWorld(0, function(world)
			-- Plancher (dessus 0,9 : touché par la rangée basse, franchissable), muret (dessus 1,6 : sous la rangée
			-- haute, seule la rangée basse le voit, DERRIÈRE le plancher).
			box(world, "Deck", Vector2.new(0, -3), -0.1, Vector3.new(6, 1, 2))
			box(world, "Muret", Vector2.new(0, -5.5), 0, Vector3.new(6, 1.6, 1))
			local probe = probeOf(world)
			local blocked, hit = SnowmobileObstacle.Sweep(probe, Vector2.zero, Vector2.new(0, -1))
			True(blocked, "bloqué par le muret derrière le plancher")
			Equal(if hit then hit.instance.Name else nil, "Muret", "c'est le muret qui bloque")
			Equal(if hit then hit.low else nil, false, "verdict : obstacle")
			-- Sans le muret : le plancher seul est franchi, et c'est lui la dernière pièce jugée.
			local muret = world.folder:FindFirstChild("Muret")
			if muret then
				muret:Destroy()
			end
			local blocked2, hit2 = SnowmobileObstacle.Sweep(probe, Vector2.zero, Vector2.new(0, -1))
			Equal(blocked2, false, "plancher seul : franchi")
			Equal(if hit2 then hit2.instance.Name else nil, "Deck", "dernière pièce jugée : le plancher")
			Equal(if hit2 then hit2.low else nil, true, "verdict : franchie")
		end)
	end)
end
