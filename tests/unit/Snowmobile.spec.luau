--!strict
-- Snowmobile.spec : motoneige du joueur (DEC-097 points 12, 14, 15 ; Config/Snowmobile, Types/Ride, Utilities/SnowmobileRules, Services/SnowmobileService). Propriétaire : lead-luau-developer.
-- Règles pures appliquées par le serveur : intentions du client (schéma exact, expiration), voie B (bonus et capacités
-- en mode libre, égalité en course), conduite pas à pas (vitesse plafonnée, pas borné = aucune téléportation, pente
-- et Grimpe, virage, bords, obstacles), déblocage provisoire, zone de conduite, catalogue des Remotes, entrées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CapabilityRules = require(ReplicatedStorage.Shared.Utilities.CapabilityRules)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local Ride = require(ReplicatedStorage.Shared.Types.Ride)
local Snowmobile = require(ReplicatedStorage.Shared.Config.Snowmobile)
local SnowmobileRules = require(ReplicatedStorage.Shared.Utilities.SnowmobileRules)
local TestKit = require(script.Parent.TestKit)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

local FRAME = 1 / 60
local NONE: Ride.RideEffect = { speedMultiplier = 1, passenger = false, climb = false }

local function flatEnv(): SnowmobileRules.Env
	return {
		heightAt = function(_p: Vector2): number?
			return 0
		end,
		inArea = function(_p: Vector2): boolean
			return true
		end,
		isBlocked = nil,
	}
end

-- Conduit `seconds` s à 60 images/s en renvoyant l'intention à chaque image ; renvoie (motif du dernier arrêt, temps).
local function drive(
	d: SnowmobileRules.Drive,
	start: number,
	seconds: number,
	throttle: number,
	steer: number,
	effect: Ride.RideEffect,
	env: SnowmobileRules.Env
): (string?, number)
	local now = start
	local stop: string? = nil
	while now < start + seconds - 1e-9 do
		now += FRAME
		SnowmobileRules.Intent(d, now, throttle, steer)
		stop = SnowmobileRules.Step(d, now, FRAME, effect, env) or stop
	end
	return stop, now
end

return function(test: TestKit.TestFn)
	-- ===== Drapeau, déblocage =====

	test("drapeau Snowmobile allumé (sortie) ; déblocage par le palier 3 ou un objet de motoneige", function()
		Equal(Features.Snowmobile, true, "Features.Snowmobile (exception du créateur à DEC-161, 2026-12-11)")
		Equal(Snowmobile.Unlock.Provisional, false, "règle définitive (M4, 2026-12-10)")
		local tier = Snowmobile.Unlock.Tier
		Equal(tier, 3, "« Station locale »")
		Equal(SnowmobileRules.IsUnlockedFor(tier, nil), true, "au palier requis")
		Equal(SnowmobileRules.IsUnlockedFor(10, nil), true, "au-delà")
		Equal(SnowmobileRules.IsUnlockedFor(tier - 1, nil), false, "avant, sans objet")
		Equal(SnowmobileRules.IsUnlockedFor(0, {}), false, "Réveil")
		Equal(SnowmobileRules.IsUnlockedFor(nil, nil), false, "palier inconnu")
		Equal(SnowmobileRules.IsUnlockedFor(0 / 0, nil), false, "NaN")
		Equal(SnowmobileRules.IsUnlockedFor(math.huge, nil), false, "infini")
		-- Possession : identifiant listé, ou objet équipé à un emplacement listé (habillages : SkinSnowmob).
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobileAurora = true } }), true, "motoneige de l'aurore")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobFlames = true } }), true, "habillage SkinSnowmob")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobChrome = true } }), true, "habillage Légendaire")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobileAurora = false } }), false, "non possédé")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { AuraFlurry = true } }), false, "autre objet")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { NotAnItem = true } }), false, "identifiant inconnu")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = "x" }), false, "forme invalide")
		Equal(SnowmobileRules.IsUnlockedFor(1, "x"), false, "collection invalide")
		-- Une Config de test avec l'identifiant de la motoneige « Pionnier » (le pack de la boutique l'y ajoute).
		-- (IsUnlockedFor ne lit que `Unlock`.)
		local custom =
			{ Unlock = { Tier = 3, ItemIds = { "SnowmobPioneer" }, ItemEquips = {}, Provisional = false } } :: any
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobPioneer = true } }, custom), true, "pack Pionnier")
		Equal(SnowmobileRules.IsUnlockedFor(1, { owned = { SnowmobFlames = true } }, custom), false, "liste vide")
	end)

	-- ===== Intentions du client =====

	test("SnowmobileDrive : deux nombres finis dans -1..1, rien d'autre", function()
		True(SnowmobileRules.IsValidDrive(1, 0), "plein gaz")
		True(SnowmobileRules.IsValidDrive(-1, -1), "bornes")
		True(SnowmobileRules.IsValidDrive(0.3, 0.7), "valeurs analogiques")
		Equal(SnowmobileRules.IsValidDrive(1.01, 0), false, "au-delà de 1")
		Equal(SnowmobileRules.IsValidDrive(0, -2), false, "direction hors bornes")
		Equal(SnowmobileRules.IsValidDrive(0 / 0, 0), false, "NaN")
		Equal(SnowmobileRules.IsValidDrive(math.huge, 0), false, "infini")
		Equal(SnowmobileRules.IsValidDrive("1", 0), false, "chaîne")
		Equal(SnowmobileRules.IsValidDrive(1, 0, Vector3.zero), false, "argument en plus (position du client)")
		Equal(SnowmobileRules.IsValidDrive(), false, "aucun argument")
	end)

	test("SnowmobileBoard : un UserId entier positif, rien d'autre", function()
		True(SnowmobileRules.IsValidBoard(123456), "UserId")
		Equal(SnowmobileRules.IsValidBoard(0), false, "zéro")
		Equal(SnowmobileRules.IsValidBoard(-5), false, "négatif")
		Equal(SnowmobileRules.IsValidBoard(1.5), false, "décimal")
		Equal(SnowmobileRules.IsValidBoard(2 ^ 60), false, "trop grand")
		Equal(SnowmobileRules.IsValidBoard("12"), false, "chaîne")
		Equal(SnowmobileRules.IsValidBoard(12, 13), false, "argument en plus")
	end)

	test("une intention ne tient que IntentHoldSeconds : client muet = arrêt", function()
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local t0, s0 = SnowmobileRules.ActiveInput(d, 0)
		Equal(t0, 0, "aucune intention au départ")
		Equal(s0, 0)
		SnowmobileRules.Intent(d, 10, 1, -0.5)
		local t1, s1 = SnowmobileRules.ActiveInput(d, 10 + Snowmobile.IntentHoldSeconds - 0.01)
		Equal(t1, 1, "encore tenue")
		Equal(s1, -0.5)
		local t2 = SnowmobileRules.ActiveInput(d, 10 + Snowmobile.IntentHoldSeconds + 0.01)
		Equal(t2, 0, "expirée")
		True(Snowmobile.ResendSeconds < Snowmobile.IntentHoldSeconds, "le client renvoie avant l'expiration")
		-- Lancée puis client muet : elle ralentit seule jusqu'à l'arrêt.
		local m = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local _, now = drive(m, 0, 3, 1, 0, NONE, flatEnv())
		True(m.speed > 50, "lancée")
		local t = now
		for _ = 1, 60 * 10 do
			t += FRAME
			SnowmobileRules.Step(m, t, FRAME, NONE, flatEnv())
		end
		Equal(m.speed, 0, "arrêtée sans intention")
	end)

	-- ===== Voie B =====

	test("voie B : bonus de l'objet (+5 % à +25 %) et capacités en mode libre ; égalité en course", function()
		Equal(Snowmobile.MaxSpeedBonus, 0.25, "+25 % au plus")
		local best: Ride.RideStats = { speedBonus = 0.25, abilities = { "Passenger", "Climb" } }
		local free = SnowmobileRules.Effective(best, false)
		Near(free.speedMultiplier, 1.25, 1e-9)
		Equal(free.passenger, true, "Passager")
		Equal(free.climb, true, "Grimpe")
		Near(SnowmobileRules.MaxSpeed(free), Snowmobile.BaseSpeed * 1.25, 1e-9)
		local race = SnowmobileRules.Effective(best, true)
		Equal(race.speedMultiplier, 1, "course : égalité")
		Equal(race.passenger, false, "course : aucune capacité")
		Equal(race.climb, false)
		Equal(SnowmobileRules.MaxSpeed(race), Snowmobile.BaseSpeed, "course : vitesse de base")
		local small = SnowmobileRules.Effective({ speedBonus = 0.05, abilities = {} }, false)
		Near(SnowmobileRules.MaxSpeed(small), Snowmobile.BaseSpeed * 1.05, 1e-9, "+5 %")
		local nothing = SnowmobileRules.Effective(nil, false)
		Equal(nothing.speedMultiplier, 1, "sans objet")
		-- L'effet ne porte QUE sur la conduite (aucun champ d'argent, d'XP ni de réputation).
		local keys = 0
		for key in free :: any do
			keys += 1
			True(key == "speedMultiplier" or key == "passenger" or key == "climb", `champ {key}`)
		end
		Equal(keys, 3)
	end)

	test(
		"données d'objet relues prudemment : bonus borné, capacités inconnues ignorées, aucune liste codée en dur",
		function()
			local clean = SnowmobileRules.SanitizeStats({
				speedBonus = 0.9,
				abilities = { "Passenger", "Teleport", "Climb", "Climb" },
			})
			assert(clean, "forme valide")
			Near(clean.speedBonus, Snowmobile.MaxSpeedBonus, 1e-9, "bonus borné")
			Equal(#clean.abilities, 2, "inconnue et doublon retirés")
			local negative = SnowmobileRules.SanitizeStats({ speedBonus = -1, abilities = {} })
			assert(negative, "forme valide")
			Equal(negative.speedBonus, 0, "jamais de malus")
			Nil(SnowmobileRules.SanitizeStats("rapide"), "pas une table")
			Nil(SnowmobileRules.SanitizeStats({ speedBonus = 0 / 0, abilities = {} }), "NaN")
			Nil(SnowmobileRules.SanitizeStats({ speedBonus = 0.1 }), "capacités absentes")
			local long = table.create(17, "Climb")
			Nil(SnowmobileRules.SanitizeStats({ speedBonus = 0.1, abilities = long }), "liste trop longue")
			Equal(Ride.Abilities.Passenger, true, "Passager : capacité générique de Types/Ride")
			Equal(Ride.Abilities.Climb, true, "Grimpe : capacité générique de Types/Ride")
			True(
				SnowmobileRules.MaxSpeed({ speedMultiplier = 9, passenger = false, climb = false })
					<= Snowmobile.HardMaxSpeed
			)
		end
	)

	-- ===== Conduite =====

	test("plein gaz sur le plat : atteint la vitesse max sans la dépasser", function()
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		drive(d, 0, 4, 1, 0, NONE, flatEnv())
		Near(d.speed, Snowmobile.BaseSpeed, 1e-6, "vitesse de base atteinte")
		True(d.pos.Y < 0, "avance vers -Z (l'avant)")
		Near(d.pos.X, 0, 1e-6, "tout droit")
	end)

	test("aucune téléportation : un pas avance d'au plus HardMaxSpeed × MaxStepSeconds, quel que soit dt", function()
		Equal(SnowmobileRules.MaxStepStuds(), Snowmobile.HardMaxSpeed * Snowmobile.MaxStepSeconds)
		local downhill: SnowmobileRules.Env = {
			heightAt = function(p: Vector2): number?
				return p.Y * 0.5 -- forte descente vers -Z
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
		}
		local best = SnowmobileRules.Effective({ speedBonus = 0.25, abilities = { "Climb" } }, false)
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local now = 0
		local dts = { FRAME, 0.5, 3, FRAME, 10, 0.25, 1e6, FRAME, -1, 0 / 0 }
		for round = 1, 200 do
			local dt = dts[(round - 1) % #dts + 1]
			now += 0.1
			SnowmobileRules.Intent(d, now, 1, if round % 7 == 0 then 1 else 0)
			local before = d.pos
			SnowmobileRules.Step(d, now, dt, best, downhill)
			True((d.pos - before).Magnitude <= SnowmobileRules.MaxStepStuds() + 1e-9, `pas {round} borné`)
			True(d.speed <= Snowmobile.HardMaxSpeed + 1e-9, `vitesse {round} plafonnée`)
		end
		True(d.maxStep <= SnowmobileRules.MaxStepStuds() + 1e-9, "diagnostic maxStep borné")
	end)

	test("frein puis marche arrière lente ; garée à l'arrêt sur une pente", function()
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local _, now = drive(d, 0, 2, 1, 0, NONE, flatEnv())
		local fast = d.speed
		drive(d, now, 0.2, -1, 0, NONE, flatEnv())
		True(d.speed < fast and d.speed >= 0, "freine d'abord")
		drive(d, now + 0.2, 5, -1, 0, NONE, flatEnv())
		Near(d.speed, -Snowmobile.ReverseSpeed, 1e-6, "recule à ReverseSpeed au plus")
		-- Garée sur une pente, sans gâchette : ne glisse pas.
		local slope: SnowmobileRules.Env = {
			heightAt = function(p: Vector2): number?
				return p.Y * 0.1
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
		}
		local parked = SnowmobileRules.NewDrive(Vector2.new(5, 5), Vector2.new(0, -1), 0)
		for frame = 1, 120 do
			SnowmobileRules.Step(parked, frame * FRAME, FRAME, NONE, slope)
		end
		Equal(parked.speed, 0, "garée")
		Equal(parked.pos, Vector2.new(5, 5), "immobile")
	end)

	-- DEC-174 (2026-12-13) : plus de capacité Grimpe : TOUTES les motoneiges montent jusqu'à ClimbGrade (0,9), en
	-- ralentissant ; au-delà, arrêt « Climb » pour toutes. Ce test vérifiait l'inverse (arrêt sans Grimpe à 30 %).
	test(
		"DEC-174 : pente de 30 % montée sans capacité, en ralentissant ; mur au-delà de ClimbGrade : arrêt « Climb »",
		function()
			local uphill: SnowmobileRules.Env = {
				heightAt = function(p: Vector2): number?
					return -p.Y * 0.3 -- pente de 30 % en montant vers -Z
				end,
				inArea = function(_p: Vector2): boolean
					return true
				end,
			}
			Near(SnowmobileRules.Grade(uphill.heightAt, Vector2.zero, Vector2.new(0, -1)), 0.3, 1e-9)
			local base = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			local stop = drive(base, 0, 2, 1, 0, NONE, uphill)
			Equal(stop, nil, "sans capacité : monte")
			Equal(base.climbStops, 0)
			True(base.pos.Y < -5, "a monté")
			-- La capacité « Climb » est gardée dans les données, sans effet : même trajet au centième près.
			local climb = SnowmobileRules.Effective({ speedBonus = 0, abilities = { "Climb" } }, false)
			local climber = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			drive(climber, 0, 2, 1, 0, climb, uphill)
			Near(climber.pos.Y, base.pos.Y, 1e-9, "Climb : sans effet")
			-- Ralentit : vitesse de pointe en montée = BaseSpeed × (1 − UphillSpeedLoss × sinus), sous celle du plat.
			local sine = 0.3 / math.sqrt(1 + 0.3 * 0.3)
			local uphillMax = Snowmobile.BaseSpeed * (1 - Snowmobile.UphillSpeedLoss * sine)
			local long = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			drive(long, 0, 10, 1, 0, NONE, uphill)
			Near(long.speed, uphillMax, 1e-6, "pointe de la montée atteinte, jamais dépassée")
			True(long.speed < Snowmobile.BaseSpeed - 5, "plus lente qu'à plat")
			-- Arrivée lancée dans la montée : la vitesse baisse en douceur (jamais d'un coup), sans s'arrêter.
			local fast = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			fast.speed = Snowmobile.BaseSpeed
			SnowmobileRules.Intent(fast, 0, 1, 0)
			SnowmobileRules.Step(fast, FRAME, FRAME, NONE, uphill)
			True(fast.speed < Snowmobile.BaseSpeed and fast.speed > Snowmobile.BaseSpeed - 2, "baisse douce")
			-- Mur plus raide que ClimbGrade (120 %) : arrêt « Climb » pour toutes, capacité ou non.
			local wall: SnowmobileRules.Env = {
				heightAt = function(p: Vector2): number?
					return -p.Y * 1.2
				end,
				inArea = function(_p: Vector2): boolean
					return true
				end,
			}
			for _, effect in { NONE, climb } do
				local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
				d.speed = 30 -- arrive lancée au pied du mur
				SnowmobileRules.Intent(d, 0, 1, 0)
				Equal(SnowmobileRules.Step(d, FRAME, FRAME, effect, wall), "Climb", "mur : arrêt")
				Equal(d.speed, 0)
				Equal(d.pos, Vector2.zero, "n'a pas monté le mur")
			end
			True(Snowmobile.ClimbGrade >= 0.26 and Snowmobile.ClimbGrade < 1.2)
		end
	)

	test("virage : proportionnel à la vitesse, à droite = +X en regardant -Z, nul à l'arrêt", function()
		local right = SnowmobileRules.TurnRight(Vector2.new(0, -1), math.pi / 2)
		Near(right.X, 1, 1e-9, "droite de -Z : +X")
		Near(right.Y, 0, 1e-9)
		local still = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		SnowmobileRules.Intent(still, 0, 0, 1)
		SnowmobileRules.Step(still, 0, FRAME, NONE, flatEnv())
		Equal(still.heading, Vector2.new(0, -1), "à l'arrêt : ne pivote pas sur place")
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local _, now = drive(d, 0, 2, 1, 0, NONE, flatEnv())
		drive(d, now, 0.5, 1, 1, NONE, flatEnv())
		True(d.heading.X > 0.3, "tourne à droite")
		Near(d.heading.Magnitude, 1, 1e-6, "cap unitaire")
	end)

	test("bord de la zone ou du terrain : arrêt « Edge », la motoneige reste dedans", function()
		local env: SnowmobileRules.Env = {
			heightAt = function(_p: Vector2): number?
				return 0
			end,
			inArea = function(p: Vector2): boolean
				return p.X < 10
			end,
		}
		local d = SnowmobileRules.NewDrive(Vector2.new(0, 0), Vector2.new(1, 0), 0)
		local stop = drive(d, 0, 3, 1, 0, NONE, env)
		Equal(stop, "Edge")
		True(d.pos.X < 10, "jamais hors zone")
		True(d.edgeStops > 0)
		local noGround: SnowmobileRules.Env = {
			heightAt = function(p: Vector2): number?
				return if p.X < 10 then 0 else nil
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
		}
		local g = SnowmobileRules.NewDrive(Vector2.new(0, 0), Vector2.new(1, 0), 0)
		Equal(drive(g, 0, 3, 1, 0, NONE, noGround), "Edge", "terrain absent")
		True(g.pos.X < 10)
	end)

	test("obstacle : arrêt « Obstacle », aucune traversée", function()
		local env: SnowmobileRules.Env = {
			heightAt = function(_p: Vector2): number?
				return 0
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
			isBlocked = function(_from: Vector2, to: Vector2): boolean
				return to.Y < -20 -- mur à z = -20
			end,
		}
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local stop = drive(d, 0, 3, 1, 0, NONE, env)
		Equal(stop, "Obstacle")
		True(d.pos.Y >= -20, "devant le mur")
		True(d.obstacleStops > 0)
	end)

	-- ===== Zone, apparition =====

	test("zone de conduite : gabarit et village de SA vallée, pas le sommet ni au-delà", function()
		local spm = World.StudsPerMeter
		True(SnowmobileRules.InArea(Vector2.new(0, 0), spm), "front de neige")
		True(SnowmobileRules.InArea(Vector2.new(-150, 300) * spm, spm), "haut des pistes")
		True(SnowmobileRules.InArea(Vector2.new(0, -200) * spm, spm), "village")
		True(SnowmobileRules.InArea(Vector2.new(0, -119) * spm, spm), "raccord gabarit / village")
		Equal(SnowmobileRules.InArea(Vector2.new(0, 520) * spm, spm), false, "sommet")
		Equal(SnowmobileRules.InArea(Vector2.new(260, 0) * spm, spm), false, "vallée voisine")
		Equal(SnowmobileRules.InArea(Vector2.new(0 / 0, 0), spm), false, "NaN")
	end)

	test("apparition : SummonAhead studs devant le personnage, jamais ailleurs", function()
		local point, heading = SnowmobileRules.SummonPoint(Vector2.new(10, 10), Vector2.new(0, -2))
		Equal(point, Vector2.new(10, 10 - Snowmobile.SummonAhead))
		Equal(heading, Vector2.new(0, -1))
		local fallback, fallbackHeading = SnowmobileRules.SummonPoint(Vector2.zero, Vector2.zero)
		Equal(fallbackHeading, Vector2.new(0, -1), "regard nul : avant par défaut")
		Near(fallback.Magnitude, Snowmobile.SummonAhead, 1e-9)
	end)

	-- ===== Contrats =====

	test("Remotes : cinq intentions client -> serveur, débit limité, assez pour le renvoi du client", function()
		for _, name in { "SnowmobileStart", "SnowmobileDrive", "SnowmobileExit", "SnowmobileBoard", "SnowmobileSeat" } do
			local spec = (Network.Remotes :: any)[name]
			assert(spec, `{name} au catalogue`)
			Equal(spec.kind, "RemoteEvent", name)
			Equal(spec.direction, "ToServer", name)
			True(spec.rateLimit ~= nil, `{name} : débit limité`)
		end
		local driveLimit = (Network.Remotes :: any).SnowmobileDrive.rateLimit
		True(driveLimit.refillPerSecond >= 1 / Snowmobile.MinSendSeconds, "débit >= renvoi au changement")
		True(driveLimit.refillPerSecond >= 1 / Snowmobile.ResendSeconds, "débit >= renvoi régulier")
	end)

	test(
		"entrées : SnowmobileSummon dans Explore ; contexte Snowmobile inactif au départ, Sink, sans conflit",
		function()
			local summonContext: string? = nil
			local ride: any = nil
			for _, context in InputActions.Contexts do
				local checked = context.name == "Explore" or context.name == "Snowmobile"
				local used: { [string]: string } = {}
				for _, action in context.actions do
					if action.name == "SnowmobileSummon" then
						summonContext = context.name
					end
					for _, binding in action.bindings do
						local key = (binding :: any).key
						if checked and key ~= nil then
							local id = `{binding.device}:{key}`
							True(
								used[id] == nil,
								`{context.name} : {id} utilisé deux fois ({used[id]}, {action.name})`
							)
							used[id] = action.name
						end
					end
				end
				if context.name == "Snowmobile" then
					ride = context
				end
			end
			Equal(summonContext, "Explore")
			assert(ride, "contexte Snowmobile")
			Equal(ride.enabledAtStart, false, "actif pendant une balade seulement")
			Equal(ride.sink, true, "gâchettes et stick ne vont pas au personnage")
			local names: { [string]: boolean } = {}
			for _, action in ride.actions do
				names[action.name] = true
			end
			for _, name in
				{ "SnowmobileThrottle", "SnowmobileBrake", "SnowmobileSteer", "SnowmobileExit", "SnowmobileSeat" }
			do
				True(names[name] == true, name)
			end
		end
	)
	-- ===== Relecture QA du 2026-12-09 (DEC-097 point 27) =====

	test("M5 : pas de départ ni de montée en l'air ou en hauteur (écart pieds-sol <= SummonMaxDrop)", function()
		True(Snowmobile.SummonMaxDrop > 0 and Snowmobile.SummonMaxDrop <= 8)
		Equal(SnowmobileRules.DropOk(5, 3, 2), true, "debout sur la neige")
		Equal(SnowmobileRules.DropOk(5 + Snowmobile.SummonMaxDrop, 3, 2), true, "à la limite")
		Equal(SnowmobileRules.DropOk(45, 3, 2), false, "toit ou rocher à 40 studs")
		Equal(SnowmobileRules.DropOk(-20, 3, 2), false, "sous le sol")
		Equal(SnowmobileRules.DropOk(0 / 0, 3, 2), false, "valeur illisible")
	end)

	test("m5 : un long pas ne franchit pas une marche trop raide au-delà de la mesure de pente", function()
		-- DEC-174 : marche de 20 sur un pas de 15 studs (133 % > ClimbGrade) ; celle de 10 (67 %) se monte désormais.
		local step: SnowmobileRules.Env = {
			heightAt = function(p: Vector2): number?
				return if p.Y < -(Snowmobile.ProbeStuds + 2) then 20 else 0
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
		}
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		d.speed = 60
		SnowmobileRules.Intent(d, 0, 1, 0)
		local stop = SnowmobileRules.Step(d, 0, Snowmobile.MaxStepSeconds, NONE, step)
		Equal(stop, "Climb", "pas de 15 studs sur une marche de 20 : arrêt")
		Equal(d.pos, Vector2.zero, "n'a pas sauté la marche")
		local climb = SnowmobileRules.Effective({ speedBonus = 0, abilities = { "Climb" } }, false)
		local c = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		c.speed = 60
		SnowmobileRules.Intent(c, 0, 1, 0)
		Equal(
			SnowmobileRules.Step(c, 0, Snowmobile.MaxStepSeconds, climb, step),
			"Climb",
			"Climb : sans effet (DEC-174)"
		)
		True(Snowmobile.ObstacleLowHeight < Snowmobile.ObstacleHeight, "m4 : rangée basse sous la rangée haute")
	end)

	test("M3 : données de glisse de l'objet équipé ET possédé (Divine : +25 %, Passager, Grimpe)", function()
		local aurora = { owned = { SnowmobileAurora = true }, equip = { Ride = "SnowmobileAurora" } }
		local stats = SnowmobileRules.SanitizeStats(CapabilityRules.RideStatsOf(aurora))
		assert(stats, "objet Divine équipé")
		Near(stats.speedBonus, 0.25, 1e-9)
		local effect = SnowmobileRules.Effective(stats, false)
		Equal(effect.passenger, true)
		Equal(effect.climb, true)
		Near(SnowmobileRules.MaxSpeed(effect), Snowmobile.BaseSpeed * 1.25, 1e-9)
		Equal(SnowmobileRules.Effective(stats, true).passenger, false, "en course : égalité")
		Nil(CapabilityRules.RideStatsOf({ owned = {}, equip = { Ride = "SnowmobileAurora" } }), "pas possédé")
		Nil(CapabilityRules.RideStatsOf({ owned = { SnowmobileAurora = true }, equip = {} }), "rien d'équipé")
		Nil(CapabilityRules.RideStatsOf(nil), "profil absent")
		local sled = CapabilityRules.RideStatsOf({ owned = { RideSledWood = true }, equip = { Ride = "RideSledWood" } })
		assert(sled, "luge")
		Near(sled.speedBonus, 0.05, 1e-9)
		Equal(#sled.abilities, 0, "luge : aucune capacité")
	end)

	test("m7 : place passager fermable (Remote booléenne, attribut SeatOpen)", function()
		local seat = (Network.Remotes :: any).SnowmobileSeat
		assert(seat, "SnowmobileSeat au catalogue")
		Equal(seat.direction, "ToServer")
		True(seat.rateLimit ~= nil and seat.rateLimit.capacity <= 3, "débit bas")
		Equal(ClientContract.SnowmobileAttributes.SeatOpen, "SeatOpen")
	end)
	test(
		"m11 : en balade, L2 et R2 vont à la motoneige, jamais au sac (contexte Snowmobile au-dessus de BagHold et Bag)",
		function()
			local byName: { [string]: any } = {}
			for _, context in InputActions.Contexts do
				byName[context.name] = context
			end
			local ride, hold, bag = byName.Snowmobile, byName.BagHold, byName.Bag
			assert(ride and hold and bag, "contextes Snowmobile, BagHold et Bag")
			True(ride.sink == true, "Snowmobile absorbe ses touches")
			True(ride.priority > hold.priority and ride.priority > bag.priority, "Snowmobile au-dessus du sac")
			local rideKeys: { [string]: boolean } = {}
			for _, action in ride.actions do
				for _, binding in action.bindings do
					local key = (binding :: any).key
					if binding.device == "Gamepad" and key ~= nil then
						rideKeys[key] = true
					end
				end
			end
			True(rideKeys.ButtonL2 == true and rideKeys.ButtonR2 == true, "gâchettes de conduite")
			for _, action in hold.actions do
				for _, binding in action.bindings do
					local key = (binding :: any).key
					if binding.device == "Gamepad" and (key == "ButtonL2" or key == "ButtonR2") then
						True(rideKeys[key] == true, `{action.name} : {key} recouvert pendant une balade`)
					end
				end
			end
		end
	)
	test(
		"B-2 : habillage de la motoneige (équipé, aurore, « Pionnier » possédée) ; recoloration des pièces existantes",
		function()
			-- Tous les habillages de motoneige du catalogue ont une peinture (aucun habillage vendu sans apparence).
			local skins = 0
			for id, entry in Catalog.ById do
				if entry.equip == SnowmobileRules.SkinSlot then
					skins += 1
					True(Snowmobile.Skins[id] ~= nil, `{id} : peinture dans Config/Snowmobile.Skins`)
				end
			end
			True(skins >= 3, "Flammes, Chrome, Pionnier")
			True(Snowmobile.Skins[SnowmobileRules.SkinRide] ~= nil, "motoneige de l'aurore")
			for id, skin in Snowmobile.Skins do
				True(Catalog.ById[id] ~= nil, `{id} : objet du catalogue`)
				for suffix, paint in skin do
					True(
						table.find({ "Red", "Steel", "Iron", "Rubber", "Glass", "Light" }, suffix) ~= nil,
						`{id}.{suffix}`
					)
					Equal(typeof(paint.color), "Color3")
					Equal(typeof(paint.material), "EnumItem")
				end
			end
			-- « Rouge et bois » : le pack vend une motoneige rouge et bois (Strings, DEC-120).
			local pioneer = Snowmobile.Skins.SnowmobPioneer
			Equal(pioneer.Steel.material, Enum.Material.Wood)
			True(pioneer.Red.color.R > 0.5 and pioneer.Red.color.G < 0.25, "capot rouge")
			-- Choix de l'habillage.
			Nil(SnowmobileRules.SkinOf(nil))
			Nil(SnowmobileRules.SkinOf({ owned = {}, equip = {} }), "rien : modèle d'origine")
			Equal(
				SnowmobileRules.SkinOf({ owned = { SnowmobPioneer = true }, equip = {} }),
				"SnowmobPioneer",
				"pack : visible tout de suite, sans rien équiper"
			)
			Equal(
				SnowmobileRules.SkinOf({
					owned = { SnowmobPioneer = true, SnowmobChrome = true },
					equip = { SkinSnowmob = "SnowmobChrome" },
				}),
				"SnowmobChrome",
				"habillage équipé d'abord"
			)
			Equal(
				SnowmobileRules.SkinOf({ owned = { SnowmobPioneer = true }, equip = { SkinSnowmob = "SnowmobChrome" } }),
				"SnowmobPioneer",
				"équipé mais non possédé : ignoré"
			)
			Equal(
				SnowmobileRules.SkinOf({ owned = { SnowmobileAurora = true }, equip = { Ride = "SnowmobileAurora" } }),
				"SnowmobileAurora",
				"motoneige de l'aurore équipée comme glisse"
			)
			-- 2026-12-11 : aucun écran d'équipement n'existe (aucune Remote ne pose "SkinSnowmob" ni "Ride") : un
			-- habillage POSSÉDÉ s'applique quand rien n'est équipé (Config/Snowmobile.OwnedSkinOrder).
			Equal(
				SnowmobileRules.SkinOf({ owned = { SnowmobileAurora = true }, equip = {} }),
				"SnowmobileAurora",
				"aurore possédée, rien d'équipé : visible tout de suite"
			)
			Nil(
				SnowmobileRules.SkinOf({ owned = { SkisGoldLeaf = true }, equip = { SkinSnowmob = "SkisGoldLeaf" } }),
				"objet d'un autre emplacement : ignoré"
			)
			-- Peinture par pièce : suffixe de la MeshPart du modèle.
			local prefix = Snowmobile.ModelName .. "_"
			Equal(SnowmobileRules.PaintFor("SnowmobPioneer", prefix .. "Steel"), pioneer.Steel)
			Nil(SnowmobileRules.PaintFor("SnowmobPioneer", prefix .. "Glass"), "vitre gardée")
			Nil(SnowmobileRules.PaintFor("SnowmobPioneer", "Hull"), "collision ou autre pièce : gardée")
			Nil(SnowmobileRules.PaintFor(nil, prefix .. "Red"), "sans habillage : rien")
			Nil(SnowmobileRules.PaintFor("Inconnu", prefix .. "Red"))
			-- Le serveur publie l'habillage sur le modèle (effets du client plus tard).
			Equal(ClientContract.SnowmobileAttributes.Skin, "Skin")
		end
	)

	-- ===== Sortie : 3 habillages jouables (exception du créateur à DEC-161, 2026-12-11) =====

	test(
		"habillage possédé sans équipement : le plus rare d'abord ; l'équipé et le Pionnier gardent la main",
		function()
			local function skin(owned: { [string]: boolean }, equip: { [string]: string }?): string?
				return SnowmobileRules.SkinOf({ owned = owned, equip = equip or {} })
			end
			Equal(skin({ SnowmobFlames = true }), "SnowmobFlames", "flammes gagnées au coffre de bienvenue")
			Equal(skin({ SnowmobFlames = true, SnowmobChrome = true }), "SnowmobChrome", "Légendaire avant Épique")
			Equal(skin({ SnowmobChrome = true, SnowmobileAurora = true }), "SnowmobileAurora", "Divin d'abord")
			Equal(skin({ SnowmobFlames = true }, { SkinSnowmob = "SnowmobFlames" }), "SnowmobFlames")
			Equal(
				skin({ SnowmobFlames = true, SnowmobChrome = true }, { SkinSnowmob = "SnowmobFlames" }),
				"SnowmobFlames",
				"choix explicite du joueur respecté"
			)
			Equal(skin({ SnowmobPioneer = true, SnowmobChrome = true }), "SnowmobPioneer", "pack acheté : gardé")
			Nil(skin({ SkisGoldLeaf = true }), "objet sans rapport : apparence d'origine")
			Nil(SnowmobileRules.SkinOf({ owned = "x", equip = {} }), "forme fausse")
			for _, id in Snowmobile.OwnedSkinOrder do
				True(Snowmobile.Skins[id] ~= nil and Catalog.ById[id] ~= nil, `{id} : peinture et fiche`)
			end
		end
	)

	test(
		"aurore possédée sans rien d'équipé : +25 %, Passager, Grimpe ; une glisse équipée garde la main",
		function()
			local aurora = SnowmobileRules.RideStatsFor({ owned = { SnowmobileAurora = true }, equip = {} })
			assert(aurora, "aurore possédée")
			Near(aurora.speedBonus, 0.25, 1e-9)
			local effect = SnowmobileRules.Effective(aurora, false)
			True(effect.passenger and effect.climb, "Passager et Grimpe")
			local skis = SnowmobileRules.RideStatsFor({
				owned = { SnowmobileAurora = true, SkisGoldLeaf = true },
				equip = { Ride = "SkisGoldLeaf" },
			})
			assert(skis, "skis équipés")
			Near(skis.speedBonus, 0.15, 1e-9, "objet équipé d'abord")
			Nil(SnowmobileRules.RideStatsFor({ owned = {}, equip = {} }), "rien : vitesse de base")
			Nil(
				SnowmobileRules.RideStatsFor({ owned = { SnowmobFlames = true }, equip = {} }),
				"un habillage n'est pas une glisse"
			)
			Nil(SnowmobileRules.RideStatsFor(nil))
		end
	)

	test(
		"capacités : élan (flammes) et klaxon d'appel (chromée) d'après le catalogue, bornés ; rien ailleurs",
		function()
			local dash = SnowmobileRules.AbilityOf("SnowmobFlames")
			assert(dash, "élan des flammes")
			Equal(dash.kind, "Dash")
			Near(dash.boost, 0.10, 1e-9, "catalogue : +10 %")
			Near(dash.duration, 3, 1e-9)
			Near(dash.cooldown, 30, 1e-9)
			local call = SnowmobileRules.AbilityOf("SnowmobChrome")
			assert(call, "klaxon de la chromée")
			Equal(call.kind, "MountainCall")
			Equal(call.boost, 0, "le klaxon ne pousse pas")
			Near(call.duration, 15, 1e-9, "catalogue : 15 s")
			Near(call.cooldown, Snowmobile.Ability.CallCooldownSeconds, 1e-9, "recharge de la Config")
			True(call.cooldown >= call.duration, "pas deux appels en même temps")
			Nil(SnowmobileRules.AbilityOf("SnowmobileAurora"), "aurore : vitesse et capacités passives")
			Nil(SnowmobileRules.AbilityOf("SnowmobPioneer"), "Pionnier : traînée visuelle seulement")
			Nil(SnowmobileRules.AbilityOf("PalChamoisEmber"), "élan d'un compagnon : pas celui de la motoneige")
			Nil(SnowmobileRules.AbilityOf(nil))
			Nil(SnowmobileRules.AbilityOf("Inconnu"))
			True(Ride.ActiveAbilities.Dash and Ride.ActiveAbilities.MountainCall, "liste fermée")
		end
	)

	-- Braise (Mythique, sortie le 2026-12-11) : version plus forte de l'élan des flammes, jamais un doublon.
	test("élan de la braise : plus fort et plus long que celui des flammes, même recharge, borné", function()
		local flames = SnowmobileRules.AbilityOf("SnowmobFlames")
		local ember = SnowmobileRules.AbilityOf("SnowmobEmber")
		assert(flames and ember, "deux élans")
		Equal(ember.kind, "Dash", "même code serveur (SnowmobileService)")
		Near(ember.boost, 0.15, 1e-9, "catalogue : +15 %")
		Near(ember.duration, 4, 1e-9, "catalogue : 4 s")
		Near(ember.cooldown, 30, 1e-9, "recharge 30 s")
		True(ember.boost > flames.boost and ember.duration > flames.duration, "braise > flammes : distincte")
		True(ember.boost <= Snowmobile.Ability.DashMaxPct / 100, "borne de l'élan")
		-- Pleine vitesse puis élan : +15 % au sommet, puis retour ; avec +25 % (aurore) : HardMaxSpeed.
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local _, now = drive(d, 0, 6, 1, 0, NONE, flatEnv())
		SnowmobileRules.StartBoost(d, ember, now)
		local top, t = 0, now
		while t < now + ember.duration do
			t += FRAME
			SnowmobileRules.Intent(d, t, 1, 0)
			SnowmobileRules.Step(d, t, FRAME, NONE, flatEnv())
			top = math.max(top, d.speed)
		end
		Near(top, Snowmobile.BaseSpeed * 1.15, 1e-6, "+15 % pendant l'élan")
		local fast = SnowmobileRules.Effective({ speedBonus = 0.25, abilities = {} }, false)
		local f = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		local _, t2 = drive(f, 0, 6, 1, 0, fast, flatEnv())
		SnowmobileRules.StartBoost(f, ember, t2)
		for _ = 1, 40 do
			t2 += 0.25
			SnowmobileRules.Intent(f, t2, 1, 0)
			SnowmobileRules.Step(f, t2, 0.25, fast, flatEnv())
			True(f.speed <= Snowmobile.HardMaxSpeed + 1e-9, "plafond de vitesse du serveur")
		end
	end)

	test("capacité : recharge sur l'horloge du serveur, refusée en course ou sans capacité", function()
		local spec = SnowmobileRules.AbilityOf("SnowmobFlames")
		assert(spec, "élan")
		local state = SnowmobileRules.NewAbilityState()
		local ok = SnowmobileRules.UseAbility(state, spec, 100, false)
		Equal(ok, true, "1er appui")
		Equal(state.uses, 1)
		local again, refusal, waitSeconds = SnowmobileRules.UseAbility(state, spec, 101, false)
		Equal(again, false)
		Equal(refusal, "Cooldown")
		Equal(waitSeconds, 29, "secondes restantes, arrondies au-dessus")
		Equal(SnowmobileRules.UseAbility(state, spec, 100 + spec.cooldown, false), true, "de nouveau prête")
		local _, race = SnowmobileRules.UseAbility(SnowmobileRules.NewAbilityState(), spec, 0, true)
		Equal(race, "Race", "voie B : aucune capacité en course")
		local _, none = SnowmobileRules.UseAbility(SnowmobileRules.NewAbilityState(), nil, 0, false)
		Equal(none, "Locked", "aucune capacité")
		local _, nan = SnowmobileRules.UseAbility(SnowmobileRules.NewAbilityState(), spec, 0 / 0, false)
		Equal(nan, "Locked", "horloge illisible : refus")
		Equal(SnowmobileRules.IsValidAbility(), true, "Remote sans argument")
		Equal(SnowmobileRules.IsValidAbility("Dash"), false, "le client ne choisit rien")
		Equal(SnowmobileRules.IsValidAbility(nil), false)
	end)

	test(
		"élan : poussée vers l'avant, vitesse max relevée puis retombée ; jamais au-delà de HardMaxSpeed",
		function()
			local spec = SnowmobileRules.AbilityOf("SnowmobFlames")
			assert(spec, "élan")
			local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			local _, now = drive(d, 0, 6, 1, 0, NONE, flatEnv())
			Near(d.speed, Snowmobile.BaseSpeed, 1e-6, "pleine vitesse avant l'élan")
			SnowmobileRules.StartBoost(d, spec, now)
			local top = 0
			local t = now
			while t < now + spec.duration do
				t += FRAME
				SnowmobileRules.Intent(d, t, 1, 0)
				SnowmobileRules.Step(d, t, FRAME, NONE, flatEnv())
				top = math.max(top, d.speed)
			end
			Near(top, Snowmobile.BaseSpeed * (1 + spec.boost), 1e-6, "+10 % pendant l'élan")
			drive(d, t, 1, 1, 0, NONE, flatEnv())
			Near(d.speed, Snowmobile.BaseSpeed, 1e-6, "retour à la vitesse max normale")
			-- Depuis l'arrêt, sans gâchette : poussée vers l'avant.
			local still = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			SnowmobileRules.StartBoost(still, spec, 0)
			SnowmobileRules.Step(still, FRAME, FRAME, NONE, flatEnv())
			True(still.speed > 5, "poussée")
			True(still.pos.Y < 0, "vers l'avant")
			-- En marche arrière : aucune poussée.
			local back = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			back.speed = -8
			SnowmobileRules.StartBoost(back, spec, 0)
			SnowmobileRules.Step(back, FRAME, FRAME, NONE, flatEnv())
			True(back.speed <= 0, "marche arrière : pas de poussée")
			-- Aurore (+25 %) + élan : borné à HardMaxSpeed, pas toujours <= MaxStepStuds.
			local fast = SnowmobileRules.Effective({ speedBonus = 0.25, abilities = {} }, false)
			local f = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
			local _, t2 = drive(f, 0, 6, 1, 0, fast, flatEnv())
			SnowmobileRules.StartBoost(f, spec, t2)
			for _ = 1, 200 do
				t2 += 0.5
				SnowmobileRules.Intent(f, t2, 1, 0)
				local before = f.pos
				SnowmobileRules.Step(f, t2, 0.5, fast, flatEnv())
				True(f.speed <= Snowmobile.HardMaxSpeed + 1e-9, "plafond absolu")
				True((f.pos - before).Magnitude <= SnowmobileRules.MaxStepStuds() + 1e-9, "aucune téléportation")
			end
			Equal(SnowmobileRules.BoostFactor(f, 0 / 0), 1, "horloge illisible : aucun bonus")
		end
	)

	test("Remote SnowmobileAbility, touche Carré / E pendant la balade, attributs du modèle", function()
		local spec = (Network.Remotes :: any).SnowmobileAbility
		assert(spec, "SnowmobileAbility au catalogue")
		Equal(spec.kind, "RemoteEvent")
		Equal(spec.direction, "ToServer")
		True(spec.rateLimit ~= nil and spec.rateLimit.capacity <= 3, "débit bas")
		Equal(Network.Names.SnowmobileAbility, "SnowmobileAbility")
		local found: any = nil
		for _, context in InputActions.Contexts do
			for _, action in context.actions do
				if action.name == "SnowmobileAbility" then
					Equal(context.name, "Snowmobile", "pendant la balade seulement")
					found = action
				end
			end
		end
		assert(found, "action SnowmobileAbility")
		local keys: { [string]: boolean } = {}
		for _, binding in found.bindings do
			keys[`{binding.device}:{binding.key}`] = true
		end
		True(keys["Gamepad:ButtonX"] and keys["KeyboardMouse:E"], "Carré / E")
		for _, name in { "Ability", "AbilityReadyAt", "AbilityUntil" } do
			Equal((ClientContract.SnowmobileAttributes :: any)[name], name)
		end
	end)

	-- Tests du 12/12 : motoneige chromée gagnée au coffre « jamais reçue » (débloquée, mais rien ne le disait).
	test("Guidage : réplique « ta motoneige t'attend » (déblocage, arrivée, une fois par profil)", function()
		local due = SnowmobileRules.ReadyLineDue
		True(due(false, true, false, false), "débloquée pendant la session : dite")
		True(due(false, true, true, false), "débloquée pendant la session : dite même si déjà vue")
		True(due(nil, true, false, false), "déjà prête à l'arrivée, jamais vue : dite")
		True(not due(nil, true, true, false), "déjà prête à l'arrivée, déjà vue : rien")
		True(not due(true, true, false, false), "rien de neuf")
		True(not due(nil, false, false, false), "pas prête : rien")
		True(not due(false, false, false, false), "toujours pas prête : rien")
		True(not due(false, true, false, true), "déjà montée dessus : rien")
		-- La chromée débloque bien la motoneige (habillage "SkinSnowmob"), sans palier.
		True(SnowmobileRules.IsUnlockedFor(0, { owned = { SnowmobChrome = true } }), "chromée possédée")
		True(not SnowmobileRules.IsUnlockedFor(0, { owned = {} }), "rien possédé, palier 0")
		local GuideSeenRules = require(ReplicatedStorage.Shared.Utilities.GuideSeenRules)
		True(GuideSeenRules.IsGuide("GuideSnowmobile"), "guide sauvegardé")
		Equal(GuideSeenRules.IndexOf("GuideSnowmobile"), 43, "ajouté à la fin (ordre figé)")
		Equal(GuideSeenRules.IndexOf("HintTileBuild"), 42, "rangs précédents inchangés")
	end)

	test("Guidage : arrêt forcé publié au conducteur (SnowmobileBlocked)", function()
		local after = SnowmobileRules.BlockedAfterStep
		Equal(after("Climb", 0, ""), "Climb")
		Equal(after("Edge", 0, "Climb"), "Edge")
		Equal(after("Obstacle", 0, ""), "Obstacle")
		Equal(after(nil, 0.4, "Climb"), "Climb", "presque à l'arrêt : gardé (pas de clignotement)")
		Equal(after(nil, 12, "Climb"), "", "roule de nouveau : effacé")
		Equal(after(nil, -5, "Obstacle"), "", "marche arrière : effacé")
		Equal(after(nil, 0 / 0, "Climb"), "Climb", "NaN : inchangé")
		Equal(after(nil, 0, ""), "")
		Equal(ClientContract.PlayerAttributes.SnowmobileBlocked, "SnowmobileBlocked")
		-- « S'arrête toute seule en montée » (tests du 12/12) : DEC-174, toutes les motoneiges montent les pistes (26 %).
		local plain = SnowmobileRules.Effective(nil, false)
		True(SnowmobileRules.ClimbLimit(plain) > 0.26, "pistes (26 %) montées sans capacité")
		local climb = SnowmobileRules.Effective({ speedBonus = 0, abilities = { "Climb" } }, false)
		Equal(SnowmobileRules.ClimbLimit(plain), SnowmobileRules.ClimbLimit(climb), "Climb : sans effet")
	end)
end
