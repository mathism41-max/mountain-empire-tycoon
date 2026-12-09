--!strict
-- SkiFeel.spec : sensations du ski (DEC-094) : Config/SkiFeel et Utilities/SkiFeelRules (rotation du corps lissée et bornée, inclinaison bornée vers l'intérieur du virage, genoux, chasse-neige, saut autorisé, hauteur de saut contrôlée par le serveur, gerbe, traces, effets les plus proches, Transform sans accumulation). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. Animations, pose procédurale, effets (SkiFeelController), rotation et saut
-- (SkiController) et contrôle de hauteur (SkiService) se vérifient en Play. Écrite le 2026-12-09, NON exécutée à la
-- livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local SkiFeel = require(Shared.Config.SkiFeel)
local SkiFeelRules = require(Shared.Utilities.SkiFeelRules)
local SkiRules = require(Shared.Utilities.SkiRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

local DT = 1 / 60
local G = 196.2
local THRESHOLDS =
	{ deadzone = Movement.MoveDeadzone, brakeDot = Movement.Skis.BrakeDot, pivotSpeed = Movement.Skis.PivotSpeed }

local function jumpInput(overrides: { [string]: any }): SkiFeelRules.JumpInput
	local input: { [string]: any } = {
		skiing = true,
		grounded = true,
		onSnow = true,
		sinceJump = 10,
		sinceLanding = 10,
	}
	for key, value in overrides do
		input[key] = value
	end
	return input :: any
end

return function(test: TestKit.TestFn)
	test("Config/SkiFeel : gelée, 3 animations publiées, inclinaison ≈ 20°, rotation bornée", function()
		True(table.isfrozen(SkiFeel))
		True(table.isfrozen(SkiFeel.Animations))
		Equal(SkiFeel.Animations.Stance, "rbxassetid://72447021325389", "position (rapport du 2026-12-09)")
		Equal(SkiFeel.Animations.Jump, "rbxassetid://117790672998609", "saut + réception")
		Equal(SkiFeel.Animations.Brake, "rbxassetid://85650193280989", "chasse-neige")
		Near(SkiFeel.MaxLean, math.rad(20), 1e-9)
		True(SkiFeel.MaxYawRate > 0 and SkiFeel.MaxYawRate <= math.rad(360), "rotation bornée à un tour par seconde")
		True(SkiFeel.FxMaxSkiers >= 1)
	end)

	test("WrapAngle et YawOf : convention du moteur (yaw qui augmente = virage à gauche)", function()
		Near(SkiFeelRules.WrapAngle(0.5), 0.5, 1e-12)
		Near(SkiFeelRules.WrapAngle(3 * math.pi), math.pi, 1e-9)
		Near(SkiFeelRules.WrapAngle(-math.pi), math.pi, 1e-9, "-pi ramené à pi")
		Near(SkiFeelRules.WrapAngle(-3.5), -3.5 + 2 * math.pi, 1e-9)
		Equal(SkiFeelRules.WrapAngle(0 / 0), 0, "NaN -> 0")
		Near(SkiFeelRules.YawOf(0, -1), 0, 1e-12, "regard vers -Z")
		Near(SkiFeelRules.YawOf(-1, 0), math.pi / 2, 1e-12, "vers -X (gauche) : +90°")
		Near(SkiFeelRules.YawOf(1, 0), -math.pi / 2, 1e-12)
		Near(math.abs(SkiFeelRules.YawOf(0, 1)), math.pi, 1e-12)
		Equal(SkiFeelRules.YawOf(0, 0), 0, "direction nulle")
		-- Le lacet reproduit la direction dans le moteur : CFrame.Angles(0, yaw, 0).LookVector = (hx, 0, hz).
		for _, direction in { Vector3.new(0.6, 0, -0.8), Vector3.new(-0.28, 0, 0.96), Vector3.new(1, 0, 0) } do
			local look = CFrame.Angles(0, SkiFeelRules.YawOf(direction.X, direction.Z), 0).LookVector
			Near(look.X, direction.X, 1e-5)
			Near(look.Z, direction.Z, 1e-5)
		end
		True(CFrame.Angles(0, 0.1, 0).LookVector.X < 0, "yaw > 0 : regard vers -X = gauche")
		True(CFrame.identity.RightVector.X > 0, "la droite est +X")
	end)

	test("StepYaw : lissé, borné à MaxYawRate, chemin le plus court, rien sans dt", function()
		local small = 0.01
		local yaw, rate = SkiFeelRules.StepYaw(0, small, DT)
		Near(yaw, small * (1 - math.exp(-DT / SkiFeel.YawSmoothing)), 1e-9, "petit écart : lissage exponentiel")
		Near(rate, yaw / DT, 1e-9)
		-- Demi-tour : jamais plus vite que MaxYawRate, durée au moins pi / MaxYawRate.
		local current, maxRate, frames = 0, 0, 0
		local target = math.pi - 0.01
		while math.abs(SkiFeelRules.WrapAngle(target - current)) > 0.01 and frames < 600 do
			local nextYaw, stepRate = SkiFeelRules.StepYaw(current, target, DT)
			current = nextYaw
			maxRate = math.max(maxRate, math.abs(stepRate))
			frames += 1
		end
		True(maxRate <= SkiFeel.MaxYawRate * (1 + 1e-9), `rotation max {math.deg(maxRate)}°/s`)
		True(frames * DT >= (math.pi - 0.03) / SkiFeel.MaxYawRate, "pas de pivot d'un coup")
		True(frames < 600, "converge")
		-- Passage par ±pi : le court chemin (+0,28 rad), pas un tour complet.
		local across, acrossRate = SkiFeelRules.StepYaw(3.0, -3.0, DT)
		True(acrossRate > 0, "tourne dans le sens positif")
		True(across > 3.0 or across < -3.0, "reste près de pi")
		local still, stillRate = SkiFeelRules.StepYaw(1, 2, 0)
		Equal(still, 1)
		Equal(stillRate, 0)
		local nan, nanRate = SkiFeelRules.StepYaw(1, 0 / 0, DT)
		Equal(nan, 1)
		Equal(nanRate, 0)
	end)

	test("LeanTarget : vers l'intérieur du virage, borné à ±MaxLean, nul à basse vitesse", function()
		Equal(SkiFeelRules.LeanTarget(SkiFeel.LeanMinSpeed - 1, 3, G), 0, "trop lent")
		Equal(SkiFeelRules.LeanTarget(40, 0, G), 0, "tout droit")
		local left = SkiFeelRules.LeanTarget(30, 1, G)
		Near(left, math.atan(SkiFeel.LeanGain * 30 * 1 / G), 1e-9)
		True(left > 0, "virage à gauche (yawRate > 0) : penché à gauche")
		Near(SkiFeelRules.LeanTarget(30, -1, G), -left, 1e-12, "symétrique")
		Near(SkiFeelRules.LeanTarget(80, 5, G), SkiFeel.MaxLean, 1e-12, "borné")
		Near(SkiFeelRules.LeanTarget(80, -5, G), -SkiFeel.MaxLean, 1e-12)
		Equal(SkiFeelRules.LeanTarget(0 / 0, 2, G), 0, "NaN")
		Equal(SkiFeelRules.LeanTarget(40, 2, 0), 0, "gravité nulle")
		-- Le roulis positif penche le haut du corps vers -X (gauche) ; le pivot (pieds) ne bouge pas.
		local roll = SkiFeelRules.LeanTransform(math.rad(15), 2)
		True(roll.UpVector.X < 0, "lean > 0 : penché à gauche")
		local feet = roll * Vector3.new(0, -2, 0)
		Near(feet.X, 0, 1e-5)
		Near(feet.Y, -2, 1e-5)
		True(SkiFeelRules.LeanTransform(0, 2) == CFrame.identity, "lean nul : identité")
	end)

	test("genoux : flexion selon la vitesse, réception qui décroît", function()
		Equal(SkiFeelRules.KneeTarget(SkiFeel.KneeFromSpeed - 5), 0)
		Near(
			SkiFeelRules.KneeTarget((SkiFeel.KneeFromSpeed + SkiFeel.KneeFullSpeed) / 2),
			SkiFeel.KneeMaxExtra / 2,
			1e-12
		)
		Near(SkiFeelRules.KneeTarget(500), SkiFeel.KneeMaxExtra, 1e-12, "borné")
		Near(SkiFeelRules.LandingFlex(0), SkiFeel.LandingFlex, 1e-12)
		Near(SkiFeelRules.LandingFlex(SkiFeel.LandingSeconds / 2), SkiFeel.LandingFlex / 2, 1e-12)
		Equal(SkiFeelRules.LandingFlex(SkiFeel.LandingSeconds), 0)
		Equal(SkiFeelRules.LandingFlex(math.huge), 0, "jamais de réception")
		Equal(SkiFeelRules.LandingFlex(-1), 0)
		-- Flexion positive de la hanche : la cuisse part vers l'avant (-Z).
		local thigh = SkiFeelRules.LimbBend(0.3) * Vector3.new(0, -1, 0)
		True(thigh.Z < 0, "hanche : vers l'avant")
		True(SkiFeelRules.LimbBend(0) == CFrame.identity)
	end)

	test("chasse-neige : freinage franc 1, stick relâché lancé 0,6, sinon 0 ; poids complémentaires", function()
		Equal(SkiFeelRules.BrakeAmount(20, 0, 0, 0, -1, THRESHOLDS), SkiFeel.SnowplowRelease, "relâché, lancé")
		Equal(SkiFeelRules.BrakeAmount(SkiFeel.SnowplowMinSpeed - 1, 0, 0, 0, -1, THRESHOLDS), 0, "relâché, lent")
		Equal(SkiFeelRules.BrakeAmount(20, 0, 1, 0, -1, THRESHOLDS), 1, "stick opposé")
		Equal(SkiFeelRules.BrakeAmount(3, 0, 1, 0, -1, THRESHOLDS), 0, "opposé mais presque arrêté : pivot")
		Equal(SkiFeelRules.BrakeAmount(20, 0, -1, 0, -1, THRESHOLDS), 0, "même direction")
		Equal(SkiFeelRules.BrakeAmount(20, 1, 0, 0, -1, THRESHOLDS), 0, "virage à 90°")
		local stance, brake = SkiFeelRules.AnimWeights(0.25)
		Near(stance, 0.75, 1e-12)
		Near(brake, 0.25, 1e-12)
		local s0, b0 = SkiFeelRules.AnimWeights(0 / 0)
		Equal(s0, 1)
		Equal(b0, 0)
		local s1, b1 = SkiFeelRules.AnimWeights(3)
		Equal(s1, 0)
		Equal(b1, 1)
	end)

	test("saut : au sol, sur la neige, délais respectés", function()
		True(SkiFeelRules.CanJump(jumpInput({})))
		Equal(SkiFeelRules.CanJump(jumpInput({ skiing = false })), false, "pas sur skis")
		Equal(SkiFeelRules.CanJump(jumpInput({ grounded = false })), false, "en l'air")
		Equal(SkiFeelRules.CanJump(jumpInput({ onSnow = false })), false, "hors neige")
		Equal(SkiFeelRules.CanJump(jumpInput({ sinceJump = SkiFeel.JumpCooldown / 2 })), false, "délai")
		True(SkiFeelRules.CanJump(jumpInput({ sinceJump = SkiFeel.JumpCooldown })), "délai écoulé")
		Equal(SkiFeelRules.CanJump(jumpInput({ sinceLanding = SkiFeel.LandSettle / 2 })), false, "juste reçu")
		Equal(SkiFeelRules.CanJump(jumpInput({ sinceJump = 0 / 0 })), false, "NaN")
		local up = SkiFeelRules.JumpSpeed(SkiFeel.JumpHeight, G)
		Near(up * up / (2 * G), SkiFeel.JumpHeight, 1e-9, "sommet = JumpHeight")
		Equal(SkiFeelRules.JumpSpeed(0, G), 0)
		Equal(SkiFeelRules.JumpSpeed(4, -1), 0)
		Equal(SkiFeelRules.JumpSpeed(0 / 0, G), 0)
	end)

	-- Bug du Play du 2026-12-09 : SkiController passe `now - (-math.huge)` = +inf tant qu'aucun saut ni aucune réception
	-- n'a eu lieu ; l'ancienne règle lisait +inf comme 0 -> porte fermée pour toujours (SkiFeelJumps = 0).
	test("saut : premier saut possible (jamais sauté ni reçu = +inf), porte ouverte sur toute neige", function()
		local never = -math.huge
		local now = 1234.5
		local first = jumpInput({ sinceJump = now - never, sinceLanding = now - never })
		Equal(first.sinceJump, math.huge, "le contrôleur passe bien +inf")
		Equal(SkiFeelRules.JumpBlock(first), "Open", "premier saut : porte ouverte")
		True(SkiFeelRules.CanJump(first))
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceJump = math.huge, sinceLanding = 0 })), "Landing")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceJump = 0, sinceLanding = math.huge })), "Cooldown")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceJump = -math.huge })), "Cooldown", "-inf : fermé")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceLanding = 0 / 0 })), "Landing", "NaN : fermé par prudence")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceJump = "x" :: any })), "Cooldown", "non numérique : fermé")

		-- onSnow tel que SkiController le calcule : sol lu par le rayon ET SkiRules.Surface(hit).snow.
		local function onSnowFor(hit: SkiRules.GroundHit): boolean
			return SkiRules.Surface(hit).snow
		end
		for _, difficulty in { "Green", "Blue", "Red", "Black" } do
			local snow = onSnowFor({ material = "SmoothPlastic", slopeDifficulty = difficulty })
			Equal(
				SkiFeelRules.JumpBlock(jumpInput({ onSnow = snow, sinceJump = math.huge, sinceLanding = math.huge })),
				"Open",
				`piste {difficulty}`
			)
		end
		for _, material in { "Snow", "Glacier" } do
			local snow = onSnowFor({ material = material, slopeDifficulty = nil })
			Equal(
				SkiFeelRules.JumpBlock(jumpInput({ onSnow = snow, sinceJump = math.huge, sinceLanding = math.huge })),
				"Open",
				`hors-piste {material}`
			)
		end
		for _, material in { "Rock", "Grass", "Concrete", "WoodPlanks" } do
			local snow = onSnowFor({ material = material, slopeDifficulty = nil })
			Equal(
				SkiFeelRules.JumpBlock(jumpInput({ onSnow = snow, floorSnow = false, sinceJump = math.huge })),
				"NoSnow",
				`jamais hors neige : {material}`
			)
		end
		-- Rayon qui manque le sol (bosse) mais personnage debout sur la neige (FloorMaterial) : saut permis.
		Equal(SkiFeelRules.JumpBlock(jumpInput({ onSnow = false, floorSnow = true })), "Open", "repli FloorMaterial")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ onSnow = false, floorSnow = nil })), "NoSnow")
		True(SkiRules.SnowMaterials.Snow and SkiRules.SnowMaterials.Glacier, "matériaux de neige du repli")
		Equal(SkiRules.SnowMaterials.Rock, nil)

		-- Ordre des raisons (la première qui ferme la porte est publiée).
		Equal(SkiFeelRules.JumpBlock(jumpInput({ skiing = false, grounded = false, onSnow = false })), "NotSkiing")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ grounded = false, onSnow = false })), "Air")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ onSnow = false, sinceJump = 0 })), "NoSnow")
		Equal(SkiFeelRules.JumpBlock(jumpInput({ sinceJump = 0, sinceLanding = 0 })), "Cooldown")

		Equal(SkiFeel.Diag.JumpBlock, "SkiFeelJumpBlock")
		Equal(SkiFeel.Diag.JumpPresses, "SkiFeelJumpPresses")
		True(SkiFeel.JumpFixSeconds > 0 and SkiFeel.JumpFixSeconds < SkiFeel.JumpCooldown, "correction avant le délai")
	end)

	test("serveur : un saut normal passe, un envol bien plus haut est signalé", function()
		local limit = SkiFeelRules.RiseLimit()
		Near(limit, SkiFeel.JumpHeight * SkiFeel.RiseTolerance + SkiFeel.RiseSlackStuds, 1e-12)
		Equal(SkiFeelRules.RiseVerdict(SkiFeel.JumpHeight), "Ok", "saut des skis")
		-- Saut lancé sur une bosse à la vitesse maximale d'une pente de 40 % (élan vertical v·sin(atan 0,4)).
		local vy = Movement.Skis.MaxSpeedSteep * math.sin(math.atan(Movement.Skis.SteepGrade))
		Equal(SkiFeelRules.RiseVerdict(SkiFeel.JumpHeight + vy * vy / (2 * G)), "Ok", "saut sur une bosse")
		Equal(SkiFeelRules.RiseVerdict(limit + 0.5), "High")
		Equal(SkiFeelRules.RiseVerdict(0 / 0), "Ok", "mesure inexploitable")
		Equal(SkiFeelRules.RiseVerdict(-30), "Ok", "descente")
	end)

	test("gerbe et traces : virage serré ou freinage, rien à l'arrêt ni tout droit", function()
		Equal(SkiFeelRules.SprayRate(SkiFeel.SprayMinSpeed - 1, 5, 1), 0, "trop lent")
		Equal(SkiFeelRules.SprayRate(50, 0, 0), 0, "tout droit")
		Near(SkiFeelRules.SprayRate(50, 4, 0), SkiFeel.SprayMaxRate, 1e-9, "virage serré : 200 studs/s²")
		local half = (SkiFeel.SprayTurnFrom + SkiFeel.SprayTurnFull) / 2
		Near(SkiFeelRules.SprayRate(50, half / 50, 0), SkiFeel.SprayMaxRate / 2, 1e-9)
		Near(SkiFeelRules.SprayRate(50, -half / 50, 0), SkiFeel.SprayMaxRate / 2, 1e-9, "à droite aussi")
		Near(SkiFeelRules.SprayRate(30, 0, 1), SkiFeel.SprayMaxRate, 1e-9, "freinage franc")
		Equal(SkiFeelRules.SprayRate(30, 0, SkiFeel.SprayBrakeFrom), 0, "freinage trop doux")
		True(SkiFeelRules.SprayRate(80, 100, 1) <= SkiFeel.SprayMaxRate, "borné")
		Equal(SkiFeelRules.SprayRate(0 / 0, 4, 1), 0, "NaN")
		True(SkiFeelRules.TrailOn(SkiFeel.TrailMinSpeed, true))
		Equal(SkiFeelRules.TrailOn(40, false), false, "en l'air")
		Equal(SkiFeelRules.TrailOn(SkiFeel.TrailMinSpeed - 1, true), false, "trop lent")
	end)

	test("effets : seulement les skieurs les plus proches, dans la portée", function()
		local distances: { number } = {}
		for index = 1, SkiFeel.FxMaxSkiers + 3 do
			distances[index] = index * 5
		end
		distances[2] = SkiFeel.FxRange + 1 -- hors de portée
		distances[3] = 0 / 0 -- invalide
		local active = SkiFeelRules.FxRanks(distances)
		local count = 0
		for _ in active do
			count += 1
		end
		Equal(count, SkiFeel.FxMaxSkiers, "au plus FxMaxSkiers")
		Equal(active[2], nil, "hors de portée")
		Equal(active[3], nil, "invalide")
		True(active[1] == true, "le plus proche")
		Equal(active[#distances], nil, "le plus loin")
		local tie = SkiFeelRules.FxRanks({ 10, 10 })
		True(tie[1] == true and tie[2] == true)
	end)

	test("Transform : notre ajout ne s'accumule jamais (joint non animé)", function()
		local offset = CFrame.Angles(0.2, 0, 0)
		local animated = CFrame.new(0, 0.1, 0)
		-- Image 1 : l'Animator a écrit `animated`.
		local base1 = SkiFeelRules.BaseTransform(animated, nil, nil)
		True(base1 == animated)
		local written1 = base1 * offset
		-- Image 2 : aucune piste n'anime ce joint, il garde notre écriture : on repart de la base.
		local base2 = SkiFeelRules.BaseTransform(written1, written1, base1)
		True(base2 == animated, "base précédente")
		True(base2 * offset == written1, "même valeur écrite : pas d'accumulation")
		-- Image 3 : l'Animator a réécrit une nouvelle pose : on la prend.
		local fresh = CFrame.new(0, 0.2, 0)
		True(SkiFeelRules.BaseTransform(fresh, written1, base1) == fresh)
	end)
end
