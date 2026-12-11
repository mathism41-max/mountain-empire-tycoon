--!strict
-- Movement.spec : tests des règles PURES de déplacement (DEC-061) : vitesse effective selon le sprint, le boost Vitesse et le contexte (MovementRules), Config/Movement, boost ×2, cadeau du jour 1, Remote SprintSet ; DEC-071 : course 32, plus de bouton de course, entrée SpeedToggle temporaire (suite : U0Speed.spec). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local InputActions = require(Shared.Config.InputActions)
local Movement = require(Shared.Config.Movement)
local MovementRules = require(Shared.Utilities.MovementRules)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

local CONTEXTS: { MovementRules.MoveContext } =
	{ "OnFoot", "Build", "Menu", "Groomer", "Seated", "Cinematic", "Absent" }

local function state(overrides: { [string]: boolean }?): MovementRules.ClientState
	local base: MovementRules.ClientState = {
		alive = true,
		cinematic = false,
		groomer = false,
		seated = false,
		building = false,
		tray = false,
		paused = false,
	}
	for key, value in overrides or {} do
		(base :: any)[key] = value
	end
	return base
end

return function(test: TestKit.TestFn)
	test(
		"Config/Movement et boost : marche 20, course 32 (+60 %, DEC-071), Vitesse ×2 (40), course < boost",
		function()
			True(table.isfrozen(Movement), "Config gelée")
			Equal(Movement.BaseWalkSpeed, 20)
			Equal(Movement.SprintSpeed, 32)
			Near(Movement.SprintSpeed, Movement.BaseWalkSpeed * 1.6, 1e-9, "marche + 60 %")
			Equal(EconomyProgression.Boosts.Speed.Multiplier, 2)
			Equal(MovementRules.DefaultConfig.boostMultiplier, 2)
			True(
				Movement.SprintSpeed < Movement.BaseWalkSpeed * EconomyProgression.Boosts.Speed.Multiplier,
				"le boost reste plus rapide que le sprint"
			)
			True(Movement.SprintSendInterval > 0 and Movement.SprintSendInterval <= 0.5, "intention envoyée vite")
		end
	)

	test("MovementRules.WalkSpeed : marche, sprint à pied, boost sans effet du sprint", function()
		Equal(MovementRules.WalkSpeed({ sprint = false, speedBoost = false, context = "OnFoot" }), 20, "marche")
		Equal(MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = "OnFoot" }), 32, "course")
		Equal(MovementRules.WalkSpeed({ sprint = false, speedBoost = true, context = "OnFoot" }), 40, "boost")
		Equal(
			MovementRules.WalkSpeed({ sprint = true, speedBoost = true, context = "OnFoot" }),
			40,
			"le sprint n'ajoute rien pendant le boost"
		)
	end)

	test(
		"MovementRules.WalkSpeed : sprint ignoré hors de « à pied » (construction, menu, dameuse, assis, cinématique)",
		function()
			for _, context in CONTEXTS do
				local speed = MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = context })
				if context == "OnFoot" then
					Equal(speed, 32, context)
				else
					Equal(speed, 20, `{context} : marche de base`)
				end
				Equal(MovementRules.CanSprint(context), context == "OnFoot", context)
				Equal(MovementRules.WalkSpeed({ sprint = true, speedBoost = true, context = context }), 40, context)
			end
		end
	)

	test("MovementRules : multiplicateur borné 1..2 (NaN, ×3, ×0,5) et configuration injectée", function()
		Equal(MovementRules.BoostMultiplier(0 / 0), 1, "NaN")
		Equal(MovementRules.BoostMultiplier(3), 2, "jamais plus que ×2")
		Equal(MovementRules.BoostMultiplier(0.5), 1, "jamais un ralentissement")
		Near(MovementRules.BoostMultiplier(1.5), 1.5, 1e-9)
		local custom: MovementRules.SpeedConfig = { baseWalkSpeed = 16, sprintSpeed = 24, boostMultiplier = 1.5 }
		Equal(MovementRules.WalkSpeed({ sprint = false, speedBoost = true, context = "OnFoot" }, custom), 24)
		Equal(MovementRules.WalkSpeed({ sprint = true, speedBoost = false, context = "OnFoot" }, custom), 24)
		Equal(MovementRules.WalkSpeed({ sprint = false, speedBoost = false, context = "Build" }, custom), 16)
	end)

	test(
		"MovementRules.ClientContext : priorités (absent > cinématique > dameuse > assis > construction > menu)",
		function()
			Equal(MovementRules.ClientContext(state()), "OnFoot")
			Equal(MovementRules.ClientContext(state({ alive = false, cinematic = true })), "Absent")
			Equal(MovementRules.ClientContext(state({ cinematic = true, paused = true })), "Cinematic")
			Equal(MovementRules.ClientContext(state({ groomer = true, seated = true })), "Groomer")
			Equal(MovementRules.ClientContext(state({ seated = true, building = true })), "Seated")
			Equal(MovementRules.ClientContext(state({ building = true, paused = true })), "Build")
			Equal(MovementRules.ClientContext(state({ tray = true })), "Build", "plateau « Construire »")
			Equal(MovementRules.ClientContext(state({ paused = true })), "Menu", "menu ouvert en exploration")
		end
	)

	test("MovementRules.ShouldSend : changements seulement, écart minimal respecté", function()
		local interval = Movement.SprintSendInterval
		True(MovementRules.ShouldSend(true, false, -math.huge, 0, interval), "premier envoi")
		Equal(MovementRules.ShouldSend(true, true, 0, 10, interval), false, "pas de changement : rien")
		Equal(MovementRules.ShouldSend(false, true, 10, 10 + interval / 2, interval), false, "trop tôt")
		True(MovementRules.ShouldSend(false, true, 10, 10 + interval, interval), "écart écoulé")
		-- Débit maximal d'un client honnête (1 / interval) <= recharge du seau serveur : jamais rejeté.
		local limit = Network.Remotes.SprintSet.rateLimit
		assert(limit, "SprintSet : seau attendu")
		True(1 / interval <= limit.refillPerSecond, "recharge >= cadence du client")
		True(limit.capacity >= 2, "rafale d'un appui / relâché")
	end)

	test("SprintSet : intention ToServer, un seul booléen (nombre exact d'arguments)", function()
		local spec = Network.Remotes.SprintSet
		Equal(spec.direction, "ToServer")
		Equal(spec.kind, "RemoteEvent")
		Equal(Network.Names.SprintSet, "SprintSet")
		True(MovementRules.IsValidSprintRequest(true))
		True(MovementRules.IsValidSprintRequest(false))
		for _, bad in { 1, "true", 0 / 0, {} } :: { any } do
			Equal(MovementRules.IsValidSprintRequest(bad), false, tostring(bad))
		end
		Equal(MovementRules.IsValidSprintRequest(), false, "aucun argument")
		Equal(MovementRules.IsValidSprintRequest(nil), false, "nil")
		Equal(MovementRules.IsValidSprintRequest(true, 32), false, "vitesse ajoutée par le client")
	end)

	test("InputActions (DEC-071) : plus de bouton de course ; SpeedToggle (Explore) temporaire sur L1 et G", function()
		local found: InputActions.ActionSpec? = nil
		local contextName: string? = nil
		for _, context in InputActions.Contexts do
			for _, action in context.actions do
				True((action.name :: string) ~= "Sprint", "aucune action de course (pas de bouton pour courir)")
				for _, binding in action.bindings do
					True(binding.key ~= "ButtonL3" and binding.key ~= "LeftShift", `{action.name} : L3 / Maj libres`)
				end
				if action.name == "SpeedToggle" then
					found, contextName = action, context.name
				end
			end
		end
		assert(found, "action SpeedToggle attendue")
		Equal(contextName, "Explore")
		Equal(found.type, "Bool")
		local keys: { [string]: boolean } = {}
		for _, binding in found.bindings do
			keys[`{binding.device}:{binding.key}`] = true
		end
		True(keys["Gamepad:ButtonL1"], "L1")
		True(keys["KeyboardMouse:G"], "G")
	end)

	test(
		"Cadeau du jour 1 : Vitesse retirée (DEC-110 A), Fête de 300 s (2026-12-10 soir), jour 4 inchangé",
		function()
			local day1 = EconomyProgression.Daily.FirstWeek[1] -- DEC-146 : 1er cadeau = 1re semaine
			Equal(
				day1.speedSeconds,
				nil,
				"DEC-110 A : Vitesse du jour 1 invisible (déplacement ×2 déjà actif), retirée"
			)
			Equal(day1.moneyMinCents, nil, "CALENDRIER_CADEAUX §11 : recette du jour 1 remplacée par la Fête")
			-- DEC-146 (variante A) : la Vitesse invisible du jour 4 est retirée ; plus aucune Vitesse au calendrier.
			for _, week in
				{
					EconomyProgression.Daily.FirstWeek,
					EconomyProgression.Daily.SecondWeek,
					EconomyProgression.Daily.Days,
				}
			do
				for _, spec in week do
					Equal(spec.speedSeconds, nil, `jour {spec.day} : aucune Vitesse`)
				end
			end
			local daily: Refonte.DailyData =
				{ nextDay = 1, cycle = 0, streak = 0, lastAt = 0, refCentsPerMin = 0, decorsOwed = {} }
			local ok, _, _, gift = DailyRules.Open(daily, 1_000_000)
			True(ok)
			local result = gift :: Refonte.DailyGiftResult
			Equal(result.day, 1)
			Equal(result.cents, 0, "DEC-156 point 3 : plus de 20 € au tout 1er jour (lagopède à la place)")
			Equal(result.speed, 0, "aucun boost Vitesse (DEC-110 A)")
			Equal(result.party, 1, "Fête du jour 1")
			Equal(result.partyNow, 300, "lancée à l'ouverture, 300 s")
		end
	)
end
