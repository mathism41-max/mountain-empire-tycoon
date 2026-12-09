--!strict
-- U0Speed.spec : lot U0-A, tâche 3 (DEC-071 point 3) : course SANS bouton (MovementRules.RunWanted : stick au maximum avec hystérésis, clavier maintenu 0,6 s, tactile), montée douce (StepToward, durées), vitesse ×2 du début (EarlySpeedAvailable, condition centralisée Config/Movement.EarlySpeedUntil, même ×2 que le boost, la course n'ajoute rien), Remote EarlySpeedSet (schéma, seau, cadence du client), attributs du Player. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. MovementService (rampe, refus), MovementController (amplitude du ControlModule),
-- SpeedController et le gel de BuildController se vérifient en Play. Écrite le 2026-12-09, NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local ClientContract = require(Shared.Types.ClientContract)
local Movement = require(Shared.Config.Movement)
local MovementRules = require(Shared.Utilities.MovementRules)
local Network = require(Shared.Types.Network)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

local function run(device: MovementRules.InputDevice, magnitude: number, held: number, running: boolean): boolean
	return MovementRules.RunWanted({ device = device, magnitude = magnitude, heldSeconds = held, running = running })
end

-- Temps (s) pour passer de `from` à `to` avec la rampe du serveur (pas de SpeedRampStep s).
local function rampSeconds(from: number, to: number): (number, boolean)
	local current = from
	local steps = 0
	local overshoot = false
	local maxDelta = Movement.SpeedRampPerSecond * Movement.SpeedRampStep
	while current ~= to and steps < 1_000 do
		local nextValue = MovementRules.StepToward(current, to, maxDelta)
		if (to > from and nextValue > to) or (to < from and nextValue < to) then
			overshoot = true
		end
		current = nextValue
		steps += 1
	end
	return steps * Movement.SpeedRampStep, overshoot
end

return function(test: TestKit.TestFn)
	test(
		"Config/Movement (DEC-071) : course +60 %, seuils 0,9 / 0,8, clavier 0,6 s, ×2 du début toujours disponible",
		function()
			True(table.isfrozen(Movement))
			Near(Movement.SprintSpeed, Movement.BaseWalkSpeed * 1.6, 1e-9)
			Equal(Movement.RunStartMagnitude, 0.9)
			Equal(Movement.RunStopMagnitude, 0.8)
			Equal(Movement.KeyboardRunDelay, 0.6)
			Equal(
				Movement.EarlySpeedUntil,
				nil,
				"DEC-090 : toujours disponible (gardé à pied hors neige jusqu'à la motoneige)"
			)
		end
	)

	test("course : manette au maximum, hystérésis 0,9 / 0,8, rien sous la zone morte", function()
		True(run("Gamepad", 1, 0, false), "stick au maximum")
		True(run("Gamepad", 0.9, 0, false), "au seuil")
		Equal(run("Gamepad", 0.85, 5, false), false, "pas assez poussé : marche, même longtemps")
		True(run("Gamepad", 0.85, 0, true), "déjà en course : gardée au-dessus de 0,8")
		Equal(run("Gamepad", 0.75, 0, true), false, "relâché : retour à la marche")
		Equal(run("Gamepad", 0, 10, true), false, "arrêt")
		Equal(run("Gamepad", 0 / 0, 0, true), false, "NaN")
	end)

	test("course : tactile au bord du joystick (même règle que la manette)", function()
		True(run("Touch", 0.97, 0, false))
		Equal(run("Touch", 0.5, 3, false), false)
		True(run("Touch", 0.82, 0, true))
	end)

	test("course : clavier après 0,6 s de déplacement maintenu", function()
		Equal(run("KeyboardMouse", 1, 0, false), false, "appui : marche")
		Equal(run("KeyboardMouse", 1, 0.59, false), false)
		True(run("KeyboardMouse", 1, 0.6, false), "maintenu 0,6 s : course")
		True(run("KeyboardMouse", 1, 30, true))
		Equal(run("KeyboardMouse", 0, 30, true), false, "touche relâchée : marche")
		Equal(run("KeyboardMouse", 1, 0 / 0, false), false, "durée NaN")
	end)

	test("course : jamais hors de « à pied » (gel : construction, menu, cinématique, dameuse, assis)", function()
		for _, context in
			{ "Build", "Menu", "Cinematic", "Groomer", "Seated", "Absent" } :: { MovementRules.MoveContext }
		do
			local wanted = run("Gamepad", 1, 0, false) and MovementRules.CanSprint(context)
			Equal(wanted, false, context)
			Equal(
				MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = context }),
				Movement.BaseWalkSpeed,
				`{context} : la course ne rend aucune vitesse`
			)
		end
	end)

	test("montée douce : 20 -> 32 en moins de 0,4 s, sans dépasser ; retour aussi doux", function()
		local up, upOvershoot = rampSeconds(Movement.BaseWalkSpeed, Movement.SprintSpeed)
		True(up > Movement.SpeedRampStep, "plusieurs pas (pas un saut)")
		True(up <= 0.4, `course atteinte en {up} s`)
		Equal(upOvershoot, false)
		local down, downOvershoot = rampSeconds(Movement.SprintSpeed, Movement.BaseWalkSpeed)
		Near(down, up, 1e-9, "même durée à la descente")
		Equal(downOvershoot, false)
		local boost = rampSeconds(Movement.BaseWalkSpeed, Movement.BaseWalkSpeed * 2)
		True(boost <= 0.6 + 1e-9, `×2 atteint en {boost} s`)
		Near(MovementRules.StepToward(20, 32, 1.8), 21.8, 1e-9)
		Near(MovementRules.StepToward(32, 20, 1.8), 30.2, 1e-9)
		Equal(MovementRules.StepToward(31, 32, 1.8), 32, "dernier pas : la cible exacte")
		Equal(MovementRules.StepToward(0 / 0, 20, 1.8), 20, "valeur absurde : la cible")
		Equal(MovementRules.StepToward(20, 32, 0), 32, "pas nul : la cible")
	end)

	test("×2 du début : condition centralisée, même ×2 que le boost, la course n'ajoute rien", function()
		True(MovementRules.EarlySpeedAvailable({}), "aujourd'hui : toujours disponible")
		True(MovementRules.EarlySpeedAvailable(nil))
		True(MovementRules.EarlySpeedAvailable({ Skis = true }), "Config : aucun outil ne le retire encore")
		local skis = { untilTool = "Skis" }
		True(MovementRules.EarlySpeedAvailable({}, skis), "skis pas débloqués : disponible")
		Equal(MovementRules.EarlySpeedAvailable({ Skis = true }, skis), false, "skis débloqués : retiré")
		True(MovementRules.EarlySpeedAvailable({ Snowmobile = true }, skis))
		local doubled = Movement.BaseWalkSpeed * 2
		Equal(MovementRules.WalkSpeed({ sprint = false, speedBoost = true, context = "OnFoot" }), doubled)
		Equal(MovementRules.WalkSpeed({ sprint = true, speedBoost = true, context = "OnFoot" }), doubled)
	end)

	test("Remote EarlySpeedSet : intention ToServer, un booléen, seau >= cadence du client", function()
		local spec = Network.Remotes.EarlySpeedSet
		Equal(spec.direction, "ToServer")
		Equal(spec.kind, "RemoteEvent")
		Equal(Network.Names.EarlySpeedSet, "EarlySpeedSet")
		local limit = spec.rateLimit
		assert(limit, "seau attendu")
		True(1 / Movement.EarlySpeedSendInterval <= limit.refillPerSecond, "client honnête jamais rejeté")
		True(limit.capacity >= 2 and limit.refillPerSecond <= 4, "débit borné")
		True(MovementRules.IsValidEarlySpeedRequest(true))
		True(MovementRules.IsValidEarlySpeedRequest(false))
		for _, bad in { 1, "true", 0 / 0, {} } :: { any } do
			Equal(MovementRules.IsValidEarlySpeedRequest(bad), false, tostring(bad))
		end
		Equal(MovementRules.IsValidEarlySpeedRequest(), false, "aucun argument")
		Equal(MovementRules.IsValidEarlySpeedRequest(true, 40), false, "vitesse ajoutée par le client")
		Equal(AlphaRequests.IsForbiddenName("EarlySpeedSet"), false)
	end)

	test(
		"×2 (boost ou début) : 40 dans tous les contextes, voulu (dameuse et siège : avatar ancré ou assis)",
		function()
			-- Relecture QA U0-A, spec manquante 6 : le ×2 ignore le contexte. Sans effet de jeu : dans la dameuse l'avatar est
			-- ancré et déplacé par le serveur, assis il ne marche pas ; la course, elle, reste coupée hors « à pied ».
			local doubled = Movement.BaseWalkSpeed * 2
			for _, context in { "OnFoot", "Groomer", "Seated", "Build", "Menu" } :: { MovementRules.MoveContext } do
				Equal(
					MovementRules.WalkSpeed({ sprint = false, speedBoost = true, context = context }),
					doubled,
					context
				)
				Equal(
					MovementRules.WalkSpeed({ sprint = true, speedBoost = true, context = context }),
					doubled,
					"pas de cumul"
				)
			end
			Equal(
				MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = "Groomer" }),
				Movement.BaseWalkSpeed
			)
			Equal(
				MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = "Seated" }),
				Movement.BaseWalkSpeed
			)
		end
	)

	test("attributs du Player : EarlySpeedOn et EarlySpeedAvailable déclarés (lecture par le HUD)", function()
		Equal(ClientContract.PlayerAttributes.EarlySpeedOn, "EarlySpeedOn")
		Equal(ClientContract.PlayerAttributes.EarlySpeedAvailable, "EarlySpeedAvailable")
	end)
end
