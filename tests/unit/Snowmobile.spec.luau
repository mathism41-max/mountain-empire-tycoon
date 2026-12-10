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

	test("drapeau Snowmobile éteint au livrage ; déblocage par le palier 3 ou un objet de motoneige", function()
		Equal(Features.Snowmobile, false, "Features.Snowmobile (allumé par le Studio Director après Play)")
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

	test("pente montante : arrêt « Climb » sans Grimpe, passe avec Grimpe", function()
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
		Equal(stop, "Climb", "trop raide sans Grimpe")
		True(base.climbStops > 0)
		Near(base.pos.Y, 0, 1e-6, "n'a pas monté")
		local climb = SnowmobileRules.Effective({ speedBonus = 0, abilities = { "Climb" } }, false)
		local climber = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		drive(climber, 0, 2, 1, 0, climb, uphill)
		Equal(climber.climbStops, 0, "Grimpe : passe")
		True(climber.pos.Y < -5, "a monté")
		True(Snowmobile.MaxClimbGrade < Snowmobile.ClimbGrade)
	end)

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
		local step: SnowmobileRules.Env = {
			heightAt = function(p: Vector2): number?
				return if p.Y < -(Snowmobile.ProbeStuds + 2) then 10 else 0
			end,
			inArea = function(_p: Vector2): boolean
				return true
			end,
		}
		local d = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		d.speed = 60
		SnowmobileRules.Intent(d, 0, 1, 0)
		local stop = SnowmobileRules.Step(d, 0, Snowmobile.MaxStepSeconds, NONE, step)
		Equal(stop, "Climb", "pas de 15 studs sur une marche de 10 : arrêt")
		Equal(d.pos, Vector2.zero, "n'a pas sauté la marche")
		local climb = SnowmobileRules.Effective({ speedBonus = 0, abilities = { "Climb" } }, false)
		local c = SnowmobileRules.NewDrive(Vector2.zero, Vector2.new(0, -1), 0)
		c.speed = 60
		SnowmobileRules.Intent(c, 0, 1, 0)
		Nil(SnowmobileRules.Step(c, 0, Snowmobile.MaxStepSeconds, climb, step), "Grimpe : passe")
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
			Nil(
				SnowmobileRules.SkinOf({ owned = { SnowmobileAurora = true }, equip = {} }),
				"aurore possédée mais non équipée : apparence d'origine"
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
end
