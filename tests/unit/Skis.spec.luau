--!strict
-- Skis.spec : skis du joueur (DEC-089 point 3, DEC-090, ECONOMIE_BOUTIQUE_V2 §8, SCENE_CH02_SKIS_D_EMILE §4) : Config/Movement.Skis, Utilities/SkiRules (possession, sol, plafonds, pente, glisse jamais au-delà du plafond, freinage, virage borné, mode chaussé / à l'épaule / à pied, schéma de SkisWear, contrôle de la vitesse réelle), Remotes SkisWear / SkisGift, attributs du Player. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. SkiService (plafond lu sous les pieds, modèle porté), SkiController (Humanoid:Move,
-- contrainte de glisse LinearVelocity, scène du don) et le contrôle de vitesse de MovementService se vérifient en
-- Play. Écrite le 2026-12-09, NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Movement = require(Shared.Config.Movement)
local Network = require(Shared.Types.Network)
local SkiModels = require(Shared.Utilities.SkiModels)
local SkiRules = require(Shared.Utilities.SkiRules)
local Story = require(Shared.Config.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

local SKIS = Movement.Skis
local DT = 1 / 60

-- Normale d'un plan qui descend de `grade` (fraction) vers +X.
local function slopeNormal(grade: number): Vector3
	return Vector3.new(grade, 1, 0).Unit
end

local function glideFor(
	seconds: number,
	state: SkiRules.GlideState,
	moveX: number,
	moveZ: number,
	normal: Vector3?,
	cap: number
): (SkiRules.GlideState, number)
	local maxSeen = 0
	for _ = 1, math.floor(seconds / DT) do
		state = SkiRules.Step(state, { moveX = moveX, moveZ = moveZ, normal = normal, cap = cap, dt = DT })
		maxSeen = math.max(maxSeen, state.speed)
	end
	return state, maxSeen
end

local function modeInput(overrides: { [string]: any }): SkiRules.ModeInput
	local input: { [string]: any } = {
		owned = true,
		onFoot = true,
		held = false,
		snowSeconds = 1,
		offSnowSeconds = 0,
		grade = 0,
		moving = true,
		speed = 0,
	}
	for key, value in overrides do
		input[key] = value
	end
	return input :: any
end

return function(test: TestKit.TestFn)
	test(
		"Config/Movement.Skis (§8) : 50 / 80 / 100 / 120, épaule 20 / 32, mission 2.3, ×2 du début gardé",
		function()
			True(table.isfrozen(SKIS))
			Equal(SKIS.FlatSpeed, 50)
			Equal(SKIS.CruiseSpeed, 80)
			Equal(SKIS.MaxSpeedGentle, 100)
			Equal(SKIS.MaxSpeedSteep, 120)
			Equal(SKIS.CarryWalkSpeed, Movement.BaseWalkSpeed)
			Equal(SKIS.CarryRunSpeed, Movement.SprintSpeed)
			Equal(SKIS.GrantMission, "Ch02M3")
			True(Story.Missions[SKIS.GrantMission] ~= nil, "mission de don connue de Config/Story")
			True(SKIS.KeepEarlySpeedOnFoot, "DEC-090")
			Equal(Movement.EarlySpeedUntil, nil, "DEC-090 : le ×2 du début reste jusqu'à la motoneige")
			Equal(SKIS.CruiseGrade, 0.15, "croisière à la pente des bleues")
			Equal(SKIS.SteepGrade, 0.40, "maximum à la pente des noires")
		end
	)

	test("possession : mission 2.3 réussie ou don de debug, rien d'autre", function()
		True(SkiRules.Owns({ Ch02M3 = 1_700_000_000 }, nil))
		Equal(SkiRules.Owns({ Ch02M2 = 1 }, nil), false)
		Equal(SkiRules.Owns({}, false), false)
		Equal(SkiRules.Owns(nil, nil), false, "profil absent")
		True(SkiRules.Owns(nil, true), "don de debug")
	end)

	test("sol et plafond : piste 100 / 120, neige hors piste 80, hors neige 50", function()
		local function cap(material: string?, difficulty: string?): number
			return SkiRules.MaxSpeed(SkiRules.Surface({ material = material, slopeDifficulty = difficulty }))
		end
		Equal(cap("Snow", "Green"), 100)
		Equal(cap("Snow", "Blue"), 100)
		Equal(cap("Snow", "Red"), 120)
		Equal(cap("SmoothPlastic", "Black"), 120, "la couleur du ruban suffit")
		Equal(cap("Snow", nil), SKIS.MaxSpeedOffPiste)
		Equal(cap("Glacier", nil), SKIS.MaxSpeedOffPiste)
		Equal(cap("Snow", "Violet"), SKIS.MaxSpeedOffPiste, "couleur inconnue : hors piste")
		Equal(cap("Cobblestone", nil), SKIS.FlatSpeed)
		Equal(cap(nil, nil), SKIS.FlatSpeed)
		Equal(SkiRules.Surface({ material = "Rock" }).snow, false)
		True(SkiRules.Surface({ material = "Snow" }).snow)
	end)

	test("pente le long d'une direction : descente > 0, montée < 0, travers 0", function()
		local normal = slopeNormal(0.3)
		-- Vector3 en simple précision : tolérance 1e-6 sur les valeurs issues de la normale (Play 2026-12-09).
		Near(SkiRules.GradeAlong(normal, 1, 0), 0.3, 1e-6)
		Near(SkiRules.GradeAlong(normal, -1, 0), -0.3, 1e-6)
		Near(SkiRules.GradeAlong(normal, 0, 1), 0, 1e-6)
		Near(SkiRules.GradeAlong(normal, 2, 0), 0.3, 1e-6, "direction non unitaire")
		Equal(SkiRules.GradeAlong(nil, 1, 0), 0, "en l'air")
		Equal(SkiRules.GradeAlong(normal, 0, 0), 0, "sans direction")
		Equal(SkiRules.GradeAlong(normal, 0 / 0, 1), 0, "NaN")
	end)

	test("vitesse visée : plat 50, croisière 80 à 15 %, maximum à 40 %, jamais au-delà du plafond", function()
		Equal(SkiRules.TargetSpeed(0, 120, 1), 50)
		Near(SkiRules.TargetSpeed(0.15, 120, 1), 80, 1e-9)
		Near(SkiRules.TargetSpeed(0.40, 120, 1), 120, 1e-9)
		Near(SkiRules.TargetSpeed(0.60, 120, 1), 120, 1e-9)
		Near(SkiRules.TargetSpeed(0.40, 100, 1), 100, 1e-9, "bleue raide : 100")
		Near(SkiRules.TargetSpeed(0.40, 80, 1), 80, 1e-9, "hors piste : 80")
		Near(SkiRules.TargetSpeed(0, 120, 0.5), 25, 1e-9, "stick à moitié")
		True(SkiRules.TargetSpeed(-0.2, 120, 1) < 50, "montée : plus lent")
		Equal(SkiRules.TargetSpeed(0 / 0, 120, 1), 50, "pente NaN : plat")
		for grade = -0.5, 1, 0.05 do
			for _, cap in { 50, 80, 100, 120 } do
				True(SkiRules.TargetSpeed(grade, cap, 1) <= cap, `pente {grade}, plafond {cap}`)
			end
		end
	end)

	test("glisse : la pente accélère, plafond jamais dépassé, plat à 36", function()
		local start: SkiRules.GlideState = { speed = 0, headingX = 1, headingZ = 0 }
		local red, redMax = glideFor(12, start, 1, 0, slopeNormal(0.32), 120)
		True(red.speed > 80 and red.speed <= 120, `rouge : {red.speed}`)
		True(redMax <= 120, "jamais au-delà de 120")
		local black, blackMax = glideFor(12, start, 1, 0, slopeNormal(0.6), 120)
		Near(black.speed, 120, 1e-6, "noire raide : 120")
		True(blackMax <= 120)
		local blue, blueMax = glideFor(12, start, 1, 0, slopeNormal(0.6), 100)
		Near(blue.speed, 100, 1e-6, "bleue : 100 au plus")
		True(blueMax <= 100)
		local flat = glideFor(8, start, 1, 0, slopeNormal(0), 120)
		Near(flat.speed, 50, 1e-6, "plat : 50")
		-- La pente accélère plus que le plat.
		local early = glideFor(1, start, 1, 0, slopeNormal(0.32), 120)
		local earlyFlat = glideFor(1, start, 1, 0, slopeNormal(0), 120)
		True(early.speed > earlyFlat.speed, "descente plus vive que le plat")
		-- Plafond qui baisse (sortie de la rouge sur la verte) : on redescend sous le nouveau plafond tout de suite.
		local slower = SkiRules.Step(
			{ speed = 80, headingX = 1, headingZ = 0 },
			{ moveX = 1, moveZ = 0, normal = slopeNormal(0.1), cap = 70, dt = DT }
		)
		True(slower.speed <= 70)
	end)

	test("glisse : stick relâché = chasse-neige jusqu'à l'arrêt ; stick opposé = freinage franc", function()
		local state: SkiRules.GlideState = { speed = 45, headingX = 1, headingZ = 0 }
		local glided = glideFor(45 / SKIS.GlideDecel + 0.1, state, 0, 0, slopeNormal(0.3), 80)
		Equal(glided.speed, 0, "arrêt")
		Equal(glided.headingX, 1, "direction gardée")
		local braked = SkiRules.Step(state, { moveX = -1, moveZ = 0, normal = slopeNormal(0.3), cap = 80, dt = 0.1 })
		Near(braked.speed, 45 - SKIS.BrakeDecel * 0.1, 1e-9)
		Equal(braked.headingX, 1, "freiner ne fait pas demi-tour")
		True(SKIS.BrakeDecel > SKIS.GlideDecel)
		-- Presque arrêté : on pivote vers le stick (pas de freinage).
		local pivot = SkiRules.Step(
			{ speed = 2, headingX = 1, headingZ = 0 },
			{ moveX = -1, moveZ = 0, normal = slopeNormal(0), cap = 80, dt = DT }
		)
		Near(pivot.headingX, -1, 1e-9)
	end)

	test("glisse : virage borné, plus lent à grande vitesse", function()
		local fast = SkiRules.Step(
			{ speed = 70, headingX = 1, headingZ = 0 },
			{ moveX = 0, moveZ = 1, normal = slopeNormal(0.3), cap = 80, dt = 0.1 }
		)
		local turned = math.acos(math.clamp(fast.headingX, -1, 1))
		Near(turned, SkiRules.TurnRate(70) * 0.1, 1e-6)
		True(SkiRules.TurnRate(70) < SkiRules.TurnRate(10), "plus vif à basse vitesse")
		Near(fast.headingX * fast.headingX + fast.headingZ * fast.headingZ, 1, 1e-9, "direction unitaire")
	end)

	test("glisse : entrées absurdes sans NaN ni vitesse négative", function()
		local nan = 0 / 0
		local out = SkiRules.Step(
			{ speed = nan, headingX = nan, headingZ = 0 },
			{ moveX = nan, moveZ = 1, normal = nil, cap = nan, dt = nan }
		)
		True(out.speed == out.speed and out.speed >= 0)
		True(out.headingX == out.headingX and out.headingZ == out.headingZ)
		local huge = SkiRules.Step(
			{ speed = 1e9, headingX = 0, headingZ = 0 },
			{ moveX = 1, moveZ = 0, normal = slopeNormal(0.5), cap = 80, dt = 10 }
		)
		True(huge.speed <= 80, "vitesse ramenée sous le plafond, pas de temps borné")
	end)

	test("amplitude de Humanoid:Move : vitesse / WalkSpeed du serveur, bornée 0..1", function()
		Near(SkiRules.MoveScale(35, 70), 0.5, 1e-9)
		Equal(SkiRules.MoveScale(90, 80), 1, "jamais au-delà de la WalkSpeed du serveur")
		Equal(SkiRules.MoveScale(30, 0), 0, "personnage figé")
		Equal(SkiRules.MoveScale(0 / 0, 70), 0)
		Equal(SkiRules.MoveScale(-5, 70), 0)
	end)

	test("contrainte de glisse : consigne dans la direction de glisse, bornée à la WalkSpeed", function()
		local vx, vz = SkiRules.DriveVelocity(35, 0, -1, 70)
		Near(vx, 0, 1e-12)
		Near(vz, -35, 1e-9, "vitesse de glisse sous la WalkSpeed : tenue telle quelle")
		local hx, hz = SkiRules.DriveVelocity(90, 3, 4, 80)
		Near(math.sqrt(hx * hx + hz * hz), 80, 1e-9, "bornée à la WalkSpeed du serveur")
		Near(hx / hz, 3 / 4, 1e-9, "direction normalisée gardée")
		local sx, sz = SkiRules.DriveVelocity(30, 1, 0, 0)
		Equal(sx, 0, "personnage figé (WalkSpeed 0) : consigne nulle")
		Equal(sz, 0)
		local nx, nz = SkiRules.DriveVelocity(0 / 0, 1, 0, 70)
		Equal(nx, 0, "NaN -> arrêt")
		Equal(nz, 0)
		local ax, az = SkiRules.DriveVelocity(30, 0, 0, 70)
		Equal(ax, 0, "sans direction : arrêt")
		Equal(az, 0)
		local bx, bz = SkiRules.DriveVelocity(-5, 1, 0, 70)
		Equal(bx, 0, "vitesse négative : arrêt")
		Equal(bz, 0)
		for _, walk in { SKIS.FlatSpeed, SKIS.MaxSpeedOffPiste, SKIS.MaxSpeedGentle, SKIS.MaxSpeedSteep } do
			local x, z = SkiRules.DriveVelocity(1e9, 1, 1, walk)
			True(math.sqrt(x * x + z * z) <= walk + 1e-9, "contrôle serveur : consigne <= WalkSpeed")
		end
	end)

	test("contrainte de glisse : force bornée proportionnelle à la masse", function()
		Near(SkiRules.DriveForce(12), 12 * SKIS.DriveAccel, 1e-9)
		Equal(SkiRules.DriveForce(0), 0, "masse nulle : contrainte inerte")
		Equal(SkiRules.DriveForce(-3), 0)
		Equal(SkiRules.DriveForce(0 / 0), 0)
		Equal(SkiRules.DriveForce(math.huge), 0, "jamais de force infinie")
		True(SKIS.DriveAccel > SKIS.BrakeDecel, "la contrainte suit le freinage le plus franc")
	end)

	test("contrainte de glisse : glisse ramenée à la vitesse réelle contre un obstacle", function()
		Equal(SkiRules.Reconcile(70, 0), SKIS.DriveSlack, "mur : la consigne repart de la vitesse réelle + marge")
		Equal(SkiRules.Reconcile(40, 38), 40, "vitesse réelle proche : glisse inchangée")
		Equal(SkiRules.Reconcile(40, 75), 40, "jamais accélérée par la mesure")
		Equal(SkiRules.Reconcile(40, 0 / 0), 40, "mesure invalide : glisse inchangée")
		Equal(SkiRules.Reconcile(0 / 0, 20), 0)
		Equal(SkiRules.Reconcile(-4, 20), 0, "jamais négative")
	end)

	test("contrainte de glisse : diagnostic de fuite seulement sous la WalkSpeed", function()
		True(SkiRules.DriveLeaks(30, 70, 70), "consigne 30, réelle 70 : le Humanoid l'emporte")
		True(not SkiRules.DriveLeaks(30, 35, 70), "réelle proche de la consigne")
		True(not SkiRules.DriveLeaks(65, 70, 70), "consigne au plafond : indiscernable, pas d'alerte")
		True(not SkiRules.DriveLeaks(0 / 0, 70, 70))
	end)

	test("intention : MoveDirection lue telle quelle, bornée à 1, NaN ignoré", function()
		local x, z, state = SkiRules.ReadIntent(SkiRules.NewIntent(), 0.6, -0.3, DT)
		Near(x, 0.6, 1e-12)
		Near(z, -0.3, 1e-12)
		Equal(state.echoSeconds, 0)
		local bx, bz = SkiRules.ReadIntent(SkiRules.NewIntent(), 3, 4, DT)
		Near(bx * bx + bz * bz, 1, 1e-9, "amplitude bornée à 1")
		local nx, nz = SkiRules.ReadIntent(SkiRules.NewIntent(), 0 / 0, 1, DT)
		Equal(nx, 0, "NaN -> 0")
		Equal(nz, 1)
		local zx, zz = SkiRules.ReadIntent(SkiRules.NewIntent(), 0, 0, DT)
		Equal(zx, 0, "stick relâché")
		Equal(zz, 0)
	end)

	test("intention : écriture de la glisse décalée d'un angle alterné, amplitude gardée", function()
		local state = SkiRules.NewIntent()
		local x1, z1
		x1, z1, state = SkiRules.WriteVector(state, 1, 0, 0.5)
		Near(math.sqrt(x1 * x1 + z1 * z1), 0.5, 1e-9, "amplitude = MoveScale")
		Near(math.abs(math.atan2(z1, x1)), SkiRules.EchoNudge, 1e-9)
		local x2, z2
		x2, z2, state = SkiRules.WriteVector(state, 1, 0, 0.5)
		Near(math.atan2(z2, x2), -math.atan2(z1, x1), 1e-12, "signe alterné : moyenne nulle")
		True(SkiRules.EchoNudge < math.rad(0.5), "invisible à l'écran")
		True(
			SkiRules.EchoTolerance < math.sin(SkiRules.EchoNudge),
			"un stick dans l'axe de la glisse n'est pas un écho"
		)
		local x0, z0, cleared = SkiRules.WriteVector(state, 1, 0, 0)
		Equal(x0, 0)
		Equal(z0, 0)
		Equal(cleared.writtenX, 0, "rien à reconnaître sans glisse")
		local xn = SkiRules.WriteVector(state, 0 / 0, 0, 1)
		Equal(xn, 0, "direction NaN : vecteur nul")
	end)

	test("intention : contrôles qui écrivent chaque image -> jamais d'écho, même stick dans l'axe", function()
		local state = SkiRules.NewIntent()
		for _ = 1, 120 do
			local x, z
			-- Les contrôles écrivent le stick (clavier : amplitude 1, droit devant), puis la glisse écrit le sien.
			x, z, state = SkiRules.ReadIntent(state, 1, 0, DT)
			Equal(x, 1)
			Equal(z, 0)
			local _wx, _wz
			_wx, _wz, state = SkiRules.WriteVector(state, 1, 0, 1)
		end
		Equal(state.echoSeconds, 0)
		-- Stick analogique à moitié, glisse convergée à la même amplitude : toujours pas d'écho.
		for _ = 1, 120 do
			local x, _z, _wx, _wz
			x, _z, state = SkiRules.ReadIntent(state, 0.5, 0, DT)
			Near(x, 0.5, 1e-12)
			_wx, _wz, state = SkiRules.WriteVector(state, 1, 0, 0.5)
		end
		Equal(state.echoSeconds, 0)
	end)

	test("intention : contrôles muets -> écho reconnu, dernière intention gardée puis relâchée", function()
		local state = SkiRules.NewIntent()
		local x, z
		x, z, state = SkiRules.ReadIntent(state, 0, 1, DT)
		local wx, wz
		wx, wz, state = SkiRules.WriteVector(state, 0, 1, 0.8)
		-- Plus personne n'écrit : MoveDirection garde (en simple précision) notre dernière écriture.
		local released = false
		local frames = 0
		while frames < 120 do
			frames += 1
			local read = Vector3.new(wx, 0, wz)
			x, z, state = SkiRules.ReadIntent(state, read.X, read.Z, DT)
			if x == 0 and z == 0 then
				released = true
				break
			end
			Equal(x, 0, "écho bref : dernière vraie intention")
			Equal(z, 1)
			wx, wz, state = SkiRules.WriteVector(state, 0, 1, 0.8)
		end
		True(released, "glisse relâchée")
		True(frames * DT >= SkiRules.EchoSeconds - 1e-9 and frames * DT <= SkiRules.EchoSeconds + 2 * DT)
		-- Les contrôles reprennent : l'intention revient tout de suite.
		x, z, state = SkiRules.ReadIntent(state, 1, 0, DT)
		Equal(x, 1)
		Equal(state.echoSeconds, 0)
		-- Glisse quittée : plus d'écho possible.
		local cleared = SkiRules.ClearWritten(state)
		Equal(cleared.writtenX, 0)
		Equal(cleared.writtenZ, 0)
	end)

	test("intention : même direction à la tolérance près, NaN et vecteurs nuls exclus", function()
		True(SkiRules.SameDirection(1, 0, 2, 0))
		Equal(SkiRules.SameDirection(1, 0, -1, 0), false, "sens opposé")
		Equal(SkiRules.SameDirection(1, 0, 0, 0), false, "vecteur nul")
		Equal(SkiRules.SameDirection(0 / 0, 0, 1, 0), false, "NaN")
		local c, s = math.cos(SkiRules.EchoNudge), math.sin(SkiRules.EchoNudge)
		Equal(SkiRules.SameDirection(1, 0, c, s), false, "décalage de l'écriture reconnu")
	end)

	test("mode : neige -> skis (après le délai), hors neige -> à pied, montée raide -> épaule", function()
		Equal(SkiRules.NextMode("Foot", modeInput({ owned = false })), "Foot", "sans skis")
		Equal(SkiRules.NextMode("Skis", modeInput({ onFoot = false })), "Foot", "menu, dameuse, assis…")
		Equal(SkiRules.NextMode("Foot", modeInput({ held = true })), "Foot", "skis plantés : invite d'abord")
		Equal(SkiRules.NextMode("Foot", modeInput({ snowSeconds = SKIS.SnowEnterSeconds / 2 })), "Foot", "trop tôt")
		Equal(SkiRules.NextMode("Foot", modeInput({ snowSeconds = SKIS.SnowEnterSeconds })), "Skis")
		Equal(
			SkiRules.NextMode("Skis", modeInput({ snowSeconds = 0, offSnowSeconds = SKIS.SnowLeaveSeconds / 2 })),
			"Skis",
			"petit trou : skis gardés"
		)
		Equal(
			SkiRules.NextMode("Skis", modeInput({ snowSeconds = 0, offSnowSeconds = SKIS.SnowLeaveSeconds })),
			"Foot",
			"rue pavée : déchaussés"
		)
		Equal(
			SkiRules.NextMode("Foot", modeInput({ snowSeconds = 0, offSnowSeconds = 0.01 })),
			"Foot",
			"hors neige à pied"
		)
		local steep = -(SKIS.CarryGradeOn + 0.05)
		Equal(SkiRules.NextMode("Skis", modeInput({ grade = steep, speed = 2 })), "Carry", "montée raide, lent")
		Equal(SkiRules.NextMode("Skis", modeInput({ grade = steep, speed = 30 })), "Skis", "élan : on glisse encore")
		Equal(
			SkiRules.NextMode("Skis", modeInput({ grade = steep, moving = false })),
			"Skis",
			"arrêté : skis gardés"
		)
		local between = -(SKIS.CarryGradeOff + SKIS.CarryGradeOn) / 2
		Equal(SkiRules.NextMode("Carry", modeInput({ grade = between })), "Carry", "hystérésis")
		Equal(
			SkiRules.NextMode("Carry", modeInput({ grade = -SKIS.CarryGradeOff / 2 })),
			"Skis",
			"replat : rechaussés"
		)
		Equal(SkiRules.NextMode("Carry", modeInput({ grade = 0.2 })), "Skis", "descente")
		Equal(
			SkiRules.NextMode("Carry", modeInput({ snowSeconds = 0, offSnowSeconds = 1 })),
			"Foot",
			"hors neige : à pied (×2 du début de nouveau possible)"
		)
	end)

	test("SkisWear : exactement une chaîne connue ; envoi des changements seulement", function()
		True(SkiRules.IsValidWearRequest("Skis"))
		True(SkiRules.IsValidWearRequest("Carry"))
		True(SkiRules.IsValidWearRequest("Foot"))
		Equal(SkiRules.IsValidWearRequest("Fly"), false)
		Equal(SkiRules.IsValidWearRequest(1), false)
		Equal(SkiRules.IsValidWearRequest(true), false)
		Equal(SkiRules.IsValidWearRequest(), false)
		Equal(SkiRules.IsValidWearRequest("Skis", 80), false, "aucune vitesse acceptée")
		Equal(SkiRules.IsValidWearRequest(nil), false)
		True(SkiRules.ShouldSend("Skis", "Foot", 0, SKIS.WearSendInterval))
		Equal(SkiRules.ShouldSend("Skis", "Foot", 0, SKIS.WearSendInterval / 2), false, "trop tôt")
		Equal(SkiRules.ShouldSend("Skis", "Skis", 0, 10), false, "pas de changement")
	end)

	test("Remotes et attributs : SkisWear (seau >= cadence du client), SkisGift serveur -> client", function()
		local wear = Network.Remotes.SkisWear
		Equal(wear.direction, "ToServer")
		local limit = wear.rateLimit :: Network.RateLimit
		True(limit.refillPerSecond >= 1 / SKIS.WearSendInterval, "un client honnête n'est jamais rejeté")
		Equal(Network.Names.SkisWear, "SkisWear")
		local gift = Network.Remotes.SkisGift
		Equal(gift.direction, "ToClient")
		Equal(gift.rateLimit, nil)
		Equal(ClientContract.PlayerAttributes.SkisOwned, "SkisOwned")
		Equal(ClientContract.PlayerAttributes.SkisMode, "SkisMode")
	end)

	test("contrôle de vitesse réelle : marge sur la WalkSpeed du serveur, téléportation, skis à 80", function()
		local check = Movement.SpeedCheck
		local window = check.WindowSeconds
		Equal(SkiRules.SpeedVerdict(20 * window, window, 20), "Ok", "marche")
		Equal(SkiRules.SpeedVerdict(80 * window, window, 80), "Ok", "skis au maximum")
		Equal(SkiRules.SpeedVerdict(40 * window * 1.05, window, 40), "Ok", "×2 du début, petite marge")
		Equal(SkiRules.SpeedVerdict(40 * window, window, 20), "Over", "deux fois la marche")
		Equal(SkiRules.SpeedVerdict(check.TeleportStuds + 1, window, 20), "Jump", "téléportation du jeu")
		Equal(SkiRules.SpeedVerdict(0 / 0, window, 20), "Ok", "mesure absurde ignorée")
		Equal(SkiRules.SpeedVerdict(10, 0, 20), "Ok", "fenêtre vide")
		True(check.TeleportStuds > SKIS.MaxSpeedSteep * window * check.Tolerance + check.SlackStuds)
		-- SEC-01 (2026-12-11) : Strikes remplacé par un budget d'excès cumulé ; même garantie : une fenêtre isolée en
		-- excès ne ramène personne (détails et scénarios : SpeedGuard.spec).
		True(check.OverBudgetSeconds >= 2 * window, "une fenêtre isolée en excès ne ramène personne")
	end)

	-- Scène du don (correctif du Play du 2026-12-09 : mode resté « Foot », rien de planté) : jamais d'état bloqué.
	local function giftFor(
		seconds: number,
		state: SkiRules.GiftState,
		input: { onFoot: boolean, onSnow: boolean, cinematic: boolean }
	): ({ [string]: number }, SkiRules.GiftState)
		local counts: { [string]: number } = {}
		for _ = 1, math.floor(seconds / DT + 0.5) do
			local action: SkiRules.GiftAction
			action, state = SkiRules.GiftStep(
				state,
				{ onFoot = input.onFoot, onSnow = input.onSnow, cinematic = input.cinematic, dt = DT }
			)
			counts[action] = (counts[action] or 0) + 1
		end
		return counts, state
	end

	test("don : prêt sur la neige -> plantation tout de suite ; sans don -> rien", function()
		local action, state =
			SkiRules.GiftStep(SkiRules.NewGift(true), { onFoot = true, onSnow = true, cinematic = false, dt = DT })
		Equal(action, "Plant", "1re image prête : on plante")
		True(state.pending, "en attente tant que le contrôleur n'a pas réussi")
		local none, same =
			SkiRules.GiftStep(SkiRules.NewGift(false), { onFoot = true, onSnow = true, cinematic = false, dt = DT })
		Equal(none, "None")
		Equal(same.pending, false)
		local nan =
			SkiRules.GiftStep(SkiRules.NewGift(true), { onFoot = true, onSnow = true, cinematic = false, dt = 0 / 0 })
		Equal(nan, "Plant", "dt absurde : aucune erreur")
	end)

	test("don : plantation impossible -> chaussage direct après GiftWearAfterSeconds de temps prêt", function()
		local counts, state = giftFor(
			SKIS.GiftWearAfterSeconds + 0.5,
			SkiRules.NewGift(true),
			{ onFoot = true, onSnow = true, cinematic = false }
		)
		Equal(counts.WearNow, 1, "chaussage direct une seule fois")
		Equal(state.pending, false, "don clos : plus de « held »")
		True((counts.Plant or 0) >= math.floor(SKIS.GiftWearAfterSeconds / DT) - 1, "essais à chaque image avant")
		-- Temps prêt CUMULÉ : une alternance prêt / pas prêt finit aussi par chausser.
		local flicker = SkiRules.NewGift(true)
		local worn = false
		for index = 1, math.floor(4 * SKIS.GiftWearAfterSeconds / DT) do
			local action: SkiRules.GiftAction
			action, flicker =
				SkiRules.GiftStep(flicker, { onFoot = true, onSnow = index % 2 == 0, cinematic = false, dt = DT })
			worn = worn or action == "WearNow"
		end
		True(worn, "sol qui clignote : jamais bloqué")
	end)

	test("don : hors de la neige -> GiftWaiting une fois, rien de chaussé ; cinématique -> on attend", function()
		local counts, state = giftFor(
			SKIS.GiftWaitingSeconds * 3,
			SkiRules.NewGift(true),
			{ onFoot = true, onSnow = false, cinematic = false }
		)
		Equal(counts.Waiting, 1, "un seul signal d'attente")
		Equal(counts.Plant, nil, "pas de plantation hors neige")
		True(state.pending, "le don attend la neige")
		local cinematic = giftFor(
			SKIS.GiftWearAfterSeconds * 2,
			SkiRules.NewGift(true),
			{ onFoot = true, onSnow = true, cinematic = true }
		)
		Equal(cinematic.Plant, nil, "rien pendant une cinématique")
		Equal(cinematic.WearNow, nil)
		local menu = giftFor(
			SKIS.GiftWearAfterSeconds * 2,
			SkiRules.NewGift(true),
			{ onFoot = false, onSnow = true, cinematic = false }
		)
		Equal(menu.Plant, nil, "menu ou construction : on attend")
	end)

	test("skis plantés : invite à portée, abandon au délai, à la distance ou si le modèle a disparu", function()
		local function planted(overrides: { [string]: any }): SkiRules.PlantedVerdict
			local input: { [string]: any } = {
				valid = true,
				ageSeconds = 1,
				distance = 3,
				reach = 10,
				leave = 50,
				onFoot = true,
				cinematic = false,
			}
			for key, value in overrides do
				input[key] = value
			end
			return SkiRules.PlantedStep(input :: any)
		end
		Equal(planted({}), "Prompt")
		Equal(planted({ distance = 20 }), "Wait", "hors de portée")
		Equal(planted({ onFoot = false }), "Wait", "menu ouvert : pas d'invite")
		Equal(planted({ cinematic = true }), "Wait", "cinématique : pas d'invite")
		Equal(planted({ ageSeconds = SKIS.PromptSeconds }), "Expire", "ignorée trop longtemps")
		Equal(planted({ distance = 50 }), "Expire", "parti trop loin")
		Equal(planted({ valid = false }), "Expire", "modèle disparu : jamais bloqué")
		Equal(planted({ distance = 0 / 0 }), "Expire", "distance absurde")
		Equal(planted({ ageSeconds = 0 / 0 }), "Expire", "âge absurde")
		True(SKIS.GiftWearAfterSeconds < SKIS.PromptSeconds)
		-- Le mode reste « à pied » pendant la scène, puis repasse aux skis dès qu'elle est close.
		Equal(SkiRules.NextMode("Foot", modeInput({ held = true })), "Foot")
		Equal(SkiRules.NextMode("Foot", modeInput({ held = false, snowSeconds = SKIS.SnowEnterSeconds })), "Skis")
	end)

	test(
		"skis plantés : talon enfoncé de 0,6 stud (greybox centrée, modèle de l'Art au pivot décentré)",
		function()
			Near(SkiModels.PlantLift(2.2, nil), 1.6, 1e-6, "greybox : talon à 2,2 du pivot")
			Near(SkiModels.PlantLift(2.35, 4.96), 1.75, 1e-6, "Art : pivot au centre de la chaussure (fiche)")
			Near(SkiModels.PlantLift(nil, 4.96), 4.96 / 2 - 0.6, 1e-6, "talon inconnu : moitié de SkiLength")
			Near(SkiModels.PlantLift(nil, nil), 4.4 / 2 - 0.6, 1e-6, "repli : greybox")
			Near(SkiModels.PlantLift(0 / 0, 0 / 0), 4.4 / 2 - 0.6, 1e-6, "NaN : repli")
			Near(SkiModels.PlantLift(50, 4.96), 4.96 / 2 - 0.6, 1e-6, "boîte absurde : moitié de la longueur")
			-- Le vrai Planted (greybox, sans MET_Assets) : objet hors du monde, talon bien sous le sol.
			local model = SkiModels.Planted(Vector3.new(0, 10, 0), Vector3.new(0, 0, -1), nil)
			local low, high = math.huge, -math.huge
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					local cf, half = part.CFrame, part.Size / 2
					local reach = math.abs(cf.RightVector.Y) * half.X
						+ math.abs(cf.UpVector.Y) * half.Y
						+ math.abs(cf.LookVector.Y) * half.Z
					low = math.min(low, cf.Position.Y - reach)
					high = math.max(high, cf.Position.Y + reach)
				end
			end
			Near(low, 10 - 0.6, 0.05, "talon 0,6 stud sous le sol")
			True(high > 10 + 3, "spatules en haut")
			Equal(model.Parent, nil)
			model:Destroy()
		end
	)
end
