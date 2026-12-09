--!strict
-- GroomerMotion.spec : mouvement continu de la dameuse et figurants qui s'écartent (test du créateur du 2026-12-09 : « petites téléportations à gauche et à droite », « pivote d'un seul coup », « on traverse encore les PNJ »). Propriétaire : lead-luau-developer.
-- Règles pures de GroomerRules (section « Mouvement continu » et « Figurants qui s'écartent ») : conduite simulée à
-- 60 images/s sur un tracé à angles vifs (4 virages de 45°), stick plein, relâché, à gauche, à droite ; comparaison
-- avec l'ancienne règle (segment du tracé + LateralOffset immédiat) qui DOIT montrer les sauts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local GroomerRules = require(ReplicatedStorage.Shared.Utilities.GroomerRules)
local TestKit = require(script.Parent.TestKit)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local FRAME = 1 / 60
local RIBBON = 40 -- studs : marge de 12,5 studs de chaque côté

-- Tracé du HAUT vers le BAS (comme SlopeRules), échantillonné comme la mesure serveur (TrackSampleStep).
local CONTROL = {
	Vector2.new(0, 400),
	Vector2.new(0, 300),
	Vector2.new(80, 220), -- virage de 45°
	Vector2.new(80, 120),
	Vector2.new(0, 40),
	Vector2.new(0, -60),
}

local function makePath(): GroomerRules.Path
	local samples = BuildGeometry.SamplePath(CONTROL, World.TrackSampleStep)
	local heights = table.create(#samples, 0)
	local raw = 0
	for index = 2, #samples do
		raw += (samples[index] - samples[index - 1]).Magnitude
	end
	local path = GroomerRules.BuildPath(samples, heights, raw / World.StudsPerMeter)
	assert(path, "tracé valide")
	return path
end

local function angleBetween(a: Vector2, b: Vector2): number
	return math.abs(math.atan2(a.X * b.Y - a.Y * b.X, a.X * b.X + a.Y * b.Y))
end

-- Stick du scénario (t en secondes de conduite) : plein à droite, relâché, plein à gauche, petit coup, relâché.
local function stickAt(t: number): number
	if t >= 3 and t < 5 then
		return 1
	elseif t >= 7 and t < 9 then
		return -1
	elseif t >= 12 and t < 12.5 then
		return 0.6
	end
	return 0
end

type Run = { lateralMax: number, yawRateMax: number, snaps: number, offsetMax: number, frames: number }

-- Conduite simulée, accélérateur tenu à `speedMps`, avec la NOUVELLE règle (celle de GroomerService.update).
local function driveNew(
	path: GroomerRules.Path,
	speedMps: number,
	stick: (number) -> number
): (Run, GroomerRules.Motion)
	local motion = GroomerRules.NewMotion()
	local progress, t = 0, 0
	local room = GroomerRules.LateralRoom(RIBBON)
	local offsetMax = 0
	while progress < path.total - 1e-6 do
		local before = progress
		progress = math.min(path.total, progress + speedMps * FRAME)
		t += FRAME
		local forward = (progress - before) * World.StudsPerMeter / FRAME
		local p, _, heading, offset = GroomerRules.DrivingTarget(
			path,
			progress,
			motion.offset,
			GroomerRules.SteerInput(stick(t)),
			forward,
			room,
			FRAME
		)
		motion.offset = offset
		offsetMax = math.max(offsetMax, math.abs(offset))
		GroomerRules.StepMotion(motion, p, heading, FRAME, GroomerRules.MaxYawRate, true)
	end
	return {
		lateralMax = motion.lateralJumpMax,
		yawRateMax = motion.yawRateMax,
		snaps = motion.snaps,
		offsetMax = offsetMax,
		frames = motion.frames,
	},
		motion
end

-- Même conduite avec l'ANCIENNE règle (segment du tracé, stick -> décalage immédiat, regard posé tel quel).
local function driveOld(path: GroomerRules.Path, speedMps: number, stick: (number) -> number): Run
	local progress, t = 0, 0
	local lastPos: Vector2? = nil
	local lastDir: Vector2? = nil
	local run: Run = { lateralMax = 0, yawRateMax = 0, snaps = 0, offsetMax = 0, frames = 0 }
	while progress < path.total - 1e-6 do
		progress = math.min(path.total, progress + speedMps * FRAME)
		t += FRAME
		local p, _, dir = GroomerRules.PoseAt(path, progress)
		local right = Vector2.new(-dir.Y, dir.X)
		local pos = p + right * GroomerRules.LateralOffset(stick(t), RIBBON)
		if lastPos and lastDir then
			local lateral = math.abs((pos - lastPos):Dot(right))
			local yaw = angleBetween(lastDir, dir)
			run.frames += 1
			run.lateralMax = math.max(run.lateralMax, lateral)
			run.yawRateMax = math.max(run.yawRateMax, math.deg(yaw) / FRAME)
			if lateral > GroomerRules.SnapLateral or yaw > GroomerRules.SnapYaw then
				run.snaps += 1
			end
		end
		lastPos, lastDir = pos, dir
	end
	return run
end

return function(test: TestKit.TestFn)
	test("Ancienne règle : le diagnostic voit bien les sauts (cause des téléportations et du pivot)", function()
		local old = driveOld(makePath(), 6, stickAt)
		True(old.snaps >= 4, `recalages comptés ({old.snaps})`)
		True(old.lateralMax >= 10, `saut de côté de toute la marge en une image ({old.lateralMax})`)
		True(old.yawRateMax >= 1000, `virage pris en une image ({old.yawRateMax} °/s)`)
	end)

	test("Nouvelle règle : aucun saut, rotation bornée, à 6 m/s et à 10,5 m/s (plafond de la machine)", function()
		for _, speed in { 6, GroomerRules.TotalSpeedCap } do
			local run = driveNew(makePath(), speed, stickAt)
			True(run.frames > 100, "conduite mesurée")
			Equal(run.snaps, 0, `aucun recalage à {speed} m/s`)
			True(run.lateralMax < 0.5, `déplacement de côté par image < 0,5 stud à {speed} m/s ({run.lateralMax})`)
			True(
				run.yawRateMax <= math.deg(GroomerRules.MaxYawRate) + 1e-3, -- Vector2 en simple précision
				`rotation <= {math.deg(GroomerRules.MaxYawRate)} °/s à {speed} m/s ({run.yawRateMax})`
			)
			True(run.offsetMax > 3, "le stick décale bien la dameuse")
			True(run.offsetMax <= GroomerRules.LateralRoom(RIBBON) + 1e-6, "jamais hors de la marge du ruban")
		end
	end)

	test("PathFrame : direction continue le long du tracé (plus de changement d'un coup aux angles)", function()
		local path = makePath()
		local _, _, previous = GroomerRules.PathFrame(path, 0)
		local worst = 0
		local step = 0.05 -- m
		local s = step
		while s <= path.total do
			local _, _, tangent = GroomerRules.PathFrame(path, s)
			worst = math.max(worst, angleBetween(previous, tangent))
			previous = tangent
			s += step
		end
		-- 0,05 m de plus ne tourne jamais de plus de 2° (le segment, lui, tourne de 45 à 90° d'un coup).
		True(math.deg(worst) < 2, `rotation par 5 cm : {math.deg(worst)}°`)
		local _, _, segment = GroomerRules.PoseAt(path, 0)
		local _, _, start = GroomerRules.PathFrame(path, 0)
		True(angleBetween(segment, start) < math.rad(1), "au départ : même direction que la sortie du garage")
	end)

	test(
		"SteerOffset : vitesse de côté proportionnelle à l'avance, rien à l'arrêt, bornée, NaN neutres",
		function()
			Equal(GroomerRules.SteerOffset(0, 1, 0, 12, FRAME), 0, "à l'arrêt : pas de glissade de côté")
			Near(GroomerRules.SteerOffset(0, 1, 15, 12, 1), GroomerRules.SteerRatio * 15, 1e-9, "1 s à 15 studs/s")
			Equal(GroomerRules.SteerOffset(11, 1, 15, 12, 1), 12, "bornée à la marge")
			Equal(GroomerRules.SteerOffset(-11, -1, 15, 12, 1), -12, "bornée des deux côtés")
			Equal(GroomerRules.SteerOffset(5, 0, 15, 12, 1), 5, "stick relâché : la trajectoire est gardée")
			-- Marge plus étroite (piste suivante) : retour progressif, jamais un saut.
			Near(
				GroomerRules.SteerOffset(10, 0, 15, 4, 0.5),
				10 - GroomerRules.RecenterSpeed * 0.5,
				1e-9,
				"retour doux"
			)
			Equal(GroomerRules.SteerOffset(0 / 0, 1, 15, 12, 0), 0, "décalage NaN")
			Equal(GroomerRules.SteerOffset(2, 0 / 0, 15, 12, 1), 2, "stick NaN")
			Equal(GroomerRules.SteerOffset(2, 1, 0 / 0, 12, 1), 2, "avance NaN")
			Equal(GroomerRules.SteerOffset(2, 1, 15, 12, 0 / 0), 2, "dt NaN")
		end
	)

	test("SteerInput : zone morte, remise à l'échelle, bornes", function()
		Equal(GroomerRules.SteerInput(0.1), 0, "bruit du stick ignoré")
		Equal(GroomerRules.SteerInput(-GroomerRules.SteerDeadzone), 0)
		Near(GroomerRules.SteerInput(1), 1, 1e-9)
		Near(GroomerRules.SteerInput(-1), -1, 1e-9)
		Near(GroomerRules.SteerInput(5), 1, 1e-9, "borné")
		Equal(GroomerRules.SteerInput(0 / 0), 0, "NaN")
		local mid = GroomerRules.SteerInput(0.5)
		True(mid > 0 and mid < 0.5, "progressif")
	end)

	test("TurnToward : jamais plus vite que MaxYawRate, converge, indépendant de la cadence", function()
		local from, goal = Vector2.new(0, 1), Vector2.new(1, 0) -- 90°
		local h = GroomerRules.TurnToward(from, goal, FRAME)
		True(angleBetween(from, h) <= GroomerRules.MaxYawRate * FRAME + 1e-5, "1 image : bornée")
		local pose = from
		for _ = 1, 180 do
			pose = GroomerRules.TurnToward(pose, goal, FRAME)
		end
		True(angleBetween(pose, goal) < math.rad(0.5), "rejoint en 3 s")
		local big = GroomerRules.TurnToward(from, goal, 10)
		True(angleBetween(from, big) <= GroomerRules.MaxYawRate * GroomerRules.MaxStepSeconds + 1e-5, "pause : bornée")
		Equal(GroomerRules.TurnToward(from, goal, 0 / 0), from, "dt NaN : inchangé")
		local fast = GroomerRules.TurnToward(from, goal, FRAME, GroomerRules.BoardYawRate)
		True(angleBetween(from, fast) <= GroomerRules.BoardYawRate * FRAME + 1e-5, "vitesse de sortie du garage")
	end)

	test(
		"StepMotion : 1re pose prise telle quelle, sortie du garage non mesurée, saut détecté en conduite",
		function()
			local motion = GroomerRules.NewMotion()
			GroomerRules.StepMotion(motion, Vector2.new(5, 5), Vector2.new(0, 1), FRAME, nil, true)
			True(motion.ready, "prête")
			Equal(motion.pos, Vector2.new(5, 5))
			Equal(motion.frames, 0, "1re pose : aucune mesure")
			GroomerRules.StepMotion(motion, Vector2.new(5, 6), Vector2.new(0, 1), FRAME, nil, false)
			Equal(motion.frames, 0, "sortie du garage : non mesurée")
			GroomerRules.StepMotion(motion, Vector2.new(9, 6.2), Vector2.new(0, 1), FRAME, nil, true)
			Equal(motion.snaps, 1, "4 studs de côté en une image : recalage compté")
			Near(motion.lateralJumpMax, 4, 1e-6)
		end
	)

	test("Intention de direction à durée limitée (SteerHoldSeconds), comme l'accélérateur", function()
		local drive = GroomerRules.NewDrive(100, 0)
		Equal(GroomerRules.EffectiveSteer(drive, 0), 0, "aucune intention")
		GroomerRules.Intent(drive, 1, true, -0.8)
		Near(GroomerRules.EffectiveSteer(drive, 1.2), -0.8, 1e-9, "tenue")
		Equal(GroomerRules.EffectiveSteer(drive, 1 + GroomerRules.SteerHoldSeconds + 0.01), 0, "périmée : tout droit")
		GroomerRules.Intent(drive, 2, true, 0 / 0)
		Equal(drive.lateral, 0, "NaN : 0")
		-- Le client renouvelle plus souvent que la durée de tenue.
		True(GroomerRules.ResendSeconds < GroomerRules.SteerHoldSeconds, "renvoi < tenue")
		local leg = GroomerRules.NewLeg(drive, 50, 3)
		Equal(GroomerRules.EffectiveSteer(leg, 3), 0, "piste suivante : direction remise à 0")
	end)

	test(
		"YieldOffset : un figurant devant la dameuse s'écarte progressivement, garde son côté, reprend sa place",
		function()
			local footprint: GroomerRules.Footprint =
				{ center = Vector2.zero, forward = Vector2.new(0, 1), halfWidth = 7, halfLength = 10 }
			local need = 7 + GroomerRules.YieldMargin
			-- Loin devant : rien.
			local push, side =
				GroomerRules.YieldOffset(Vector2.new(1, 10 + GroomerRules.YieldAheadStuds + 1), footprint)
			Equal(push, Vector2.zero, "loin devant")
			Equal(side, 0)
			-- Sur le flanc (dans l'emprise) : écart complet, du côté où il est.
			local right = Vector2.new(-1, 0) -- « droite » de forward (0, 1) dans la convention de la règle (-forward.Y, forward.X)
			push, side = GroomerRules.YieldOffset(Vector2.new(2, 0), footprint) -- x = -2 : côté -1
			Equal(side, -1, "côté où il se trouve déjà")
			Near((Vector2.new(2, 0) + push):Dot(right), -need, 1e-9, "écarté à demi-largeur + marge")
			-- À l'approche : écart partiel puis complet avant l'avant de la dameuse.
			local far = GroomerRules.YieldOffset(Vector2.new(0, 10 + 30), footprint).Magnitude
			local near = GroomerRules.YieldOffset(Vector2.new(0, 10 + 20), footprint).Magnitude
			local full = GroomerRules.YieldOffset(Vector2.new(0, 10 + GroomerRules.YieldFullStuds), footprint).Magnitude
			True(far < near and near < full, "progressif")
			Near(full, need, 1e-9, "écart complet avant l'avant")
			-- Côté imposé : un figurant dont le trajet passe de l'autre côté de l'axe reste de SON côté (pas de traversée).
			local kept, keptSide = GroomerRules.YieldOffset(Vector2.new(3, 0), footprint, 1) -- naturel : -1, imposé : +1
			Equal(keptSide, 1)
			Near((Vector2.new(3, 0) + kept):Dot(right), need, 1e-9, "côté gardé")
			-- Déjà assez loin sur le côté : rien.
			push = GroomerRules.YieldOffset(Vector2.new(need + 0.1, 0), footprint)
			Equal(push, Vector2.zero, "hors du couloir")
			-- Derrière, au-delà de YieldBehindStuds : rien (il a repris sa place).
			push = GroomerRules.YieldOffset(Vector2.new(0, -10 - GroomerRules.YieldBehindStuds - 0.1), footprint)
			Equal(push, Vector2.zero, "derrière : place reprise")
			-- Entrées absurdes.
			push = GroomerRules.YieldOffset(Vector2.new(0 / 0, 0), footprint)
			Equal(push, Vector2.zero, "NaN")
		end
	)

	test("Écart + suivi lissé : un skieur qui descend face à la dameuse n'entre jamais dans son emprise", function()
		-- Dameuse qui monte (+Z) à 10,5 m/s ; skieur qui descend (-Z) dans l'axe à 12 m/s ; le figurant rejoint son point
		-- visé comme VisitorController (FOLLOW_RATE 8, exponentiel), à 60 images/s.
		local groomerSpeed = GroomerRules.TotalSpeedCap * World.StudsPerMeter
		local skierSpeed = 12 * World.StudsPerMeter
		local follow = 1 - math.exp(-8 * FRAME)
		for _, lane in { 0, 2.5, -4, 6 } do
			local groomerZ, skierZ = 0, 120
			local shown: Vector2? = nil
			local side: number? = nil
			local inside = 0
			for _ = 1, 600 do
				groomerZ += groomerSpeed * FRAME
				skierZ -= skierSpeed * FRAME
				local footprint: GroomerRules.Footprint =
					{ center = Vector2.new(0, groomerZ), forward = Vector2.new(0, 1), halfWidth = 7, halfLength = 10 }
				local raw = Vector2.new(lane, skierZ)
				local push, used = GroomerRules.YieldOffset(raw, footprint, side)
				side = if used ~= 0 then used else nil
				local target = raw + push
				shown = if shown then shown:Lerp(target, follow) else target
				if GroomerRules.InFootprint(shown :: Vector2, footprint) then
					inside += 1
				end
			end
			Equal(inside, 0, `couloir {lane} : jamais dans l'emprise`)
		end
	end)
end
