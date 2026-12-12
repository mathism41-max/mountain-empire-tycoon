--!strict
-- SceneEarnings.spec : DEC-163, audit des débuts (2026-12-12) : la cinématique « L'héritage » ne coupe pas l'argent (arrivées et part automatique pendant la scène, téléski pas encore accordé, personne au guichet), bilan « +X € pendant la scène » sans double compte et rien pour 0 (Utilities/SceneEarningsRules), réparation proposée après au moins 2 achats payés (OpenSlope, Welcome1, CafeCrepes). Propriétaire : lead-luau-developer.
-- Pur (aucun service) : environnements construits à la main, comme AutoShare.spec ; rien ne lit le drapeau NewStart
-- (Config(true) et `on = true` passés explicitement). Écrite le 2026-12-12, NON exécutée à la livraison (pas
-- d'exécuteur Luau hors de Studio) : `stylua --check` et `rojo build` seulement. À lancer dans Studio :
-- require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local PadRules = require(Shared.Utilities.PadRules)
local SceneEarningsRules = require(Shared.Utilities.SceneEarningsRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local QUEUE_MAX = 12
local SCENE_SECONDS = 47 -- noir de 3 s + 44 s de scène (version complète, DEC-163 point 4)

-- Station pendant « L'héritage » (nouveau début) : piste posée, téléski pas encore accordé (VisitorService :
-- liftClosed), skieurs équipés (pas de location), café acheté, guichet avant Léa avec part automatique 0,4 et file
-- plafonnée à 12 ; personne ne sert (le joueur regarde la scène). `maxSimulated` bas : la file de la gare aval se
-- remplit vite et les arrivées suivantes passent par le chemin des clients agrégés.
local function sceneEnv(arrivalsPerMinute: number): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = false
	env.liftClosed = true
	env.slopeLengthMeters = 315.8
	env.cafeLevel = 1
	env.equippedBeforeRental = true
	env.maxSimulated = 8
	env.counter = {
		arrivalsPerMinute = arrivalsPerMinute,
		staffPerMinute = 0,
		patienceSeconds = 0,
		pauseAt = nil,
		autoShare = 0.4,
		queueCap = QUEUE_MAX,
		spendMultiplier = 1,
		rentalPrice = 300,
	} :: any
	return env
end

-- Un pas par seconde, comme VisitorService (une recette créditée par seconde) ; renvoie les recettes de chaque pas.
local function seconds(
	state: VisitorTypes.SimState,
	env: VisitorTypes.StationEnv,
	count: number
): ({ number }, VisitorTypes.StepReport)
	local credits: { number } = {}
	local total = VisitorRules.NewReport()
	for _ = 1, count do
		local report = VisitorRules.NewReport()
		VisitorRules.Step(state, env, report)
		table.insert(credits, report.earned)
		total.arrivals += report.arrivals
		total.earned += report.earned
		total.autoCents = (total.autoCents or 0) + (report.autoCents or 0)
		total.passes += report.passes
	end
	return credits, total
end

return function(test: TestKit.TestFn)
	test(
		"Pendant la scène : arrivées et part automatique continuent (téléski fermé, personne au guichet)",
		function()
			local env = sceneEnv(30)
			True(VisitorRules.CanRun(env), "station qui accueille avant le téléski (liftClosed)")
			local state = VisitorRules.NewState(50, 0)
			local _, first = seconds(state, env, 60)
			True(first.arrivals >= 25, `arrivées pendant la 1re minute ({first.arrivals})`)
			True(first.earned > 0, "argent crédité sans service")
			Equal(first.earned, first.autoCents, "seule la part automatique (personne ne sert)")
			Equal(first.passes, 0, "aucun encaissement à la main")
			-- 2e minute : la gare aval est pleine (téléski fermé, plafond simulé atteint), la file du guichet aussi : aucun gel.
			local _, second = seconds(state, env, 60)
			True(second.arrivals >= 25, `arrivées toujours là ({second.arrivals}), aucune pause`)
			True(second.earned > 0, `part automatique toujours versée ({second.earned})`)
			True(#state.ticketQueue <= QUEUE_MAX, "file du guichet plafonnée à 12")
			True(VisitorRules.IncomePerMinute(state) > 0, "compteur par minute non nul pendant la scène")
		end
	)

	test("Bilan : somme des crédits de la scène, une seule fois, débits ignorés", function()
		local env = sceneEnv(30)
		local state = VisitorRules.NewState(50, 0)
		local credits, total = seconds(state, env, SCENE_SECONDS)
		local window = SceneEarningsRules.Open(100)
		for index, cents in credits do
			SceneEarningsRules.Add(window, cents, 100 + index)
		end
		True(SceneEarningsRules.Add(window, 5, 150), "crédit compté")
		Equal(SceneEarningsRules.Add(window, -3000, 150), false, "débit : ignoré")
		Equal(SceneEarningsRules.Add(window, 0 / 0, 150), false, "NaN : ignoré")
		Equal(SceneEarningsRules.Add(window, math.huge, 150), false, "infini : ignoré")
		local x = SceneEarningsRules.Close(window, 150)
		Equal(x, total.earned + 5, "X = argent réellement crédité pendant la scène")
		True(x > 0 and SceneEarningsRules.ShouldShow(x), "bilan montré")
		-- Aucun double compte : 2e accusé, crédit après la fermeture.
		Equal(SceneEarningsRules.Close(window, 151), 0, "2e fermeture : 0")
		Equal(SceneEarningsRules.Add(window, 100, 151), false, "après la fin : plus rien n'entre")
		Equal(SceneEarningsRules.Close(window, 152), 0)
	end)

	test("Rien d'affiché si X = 0 ; fenêtre oubliée (pas d'accusé) : 0", function()
		local empty = SceneEarningsRules.Open(10)
		local zero = SceneEarningsRules.Close(empty, 40)
		Equal(zero, 0, "aucun crédit : 0")
		Equal(SceneEarningsRules.ShouldShow(zero), false, "0 : rien d'affiché")
		Equal(SceneEarningsRules.ShouldShow(0.4), false, "moins d'une unité : rien")
		Equal(SceneEarningsRules.ShouldShow(-5), false)
		Equal(SceneEarningsRules.ShouldShow(0 / 0), false)
		Equal(SceneEarningsRules.ShouldShow("350"), false, "pas un nombre")
		Equal(SceneEarningsRules.ShouldShow(nil), false)
		True(SceneEarningsRules.ShouldShow(1), "1 € : montré")
		-- Accusé jamais reçu (cinématiques désactivées sans accusé, monde pas prêt) : la fenêtre expire.
		local stale = SceneEarningsRules.Open(0)
		True(SceneEarningsRules.Add(stale, 500, 30))
		Equal(SceneEarningsRules.Add(stale, 500, SceneEarningsRules.MaxSeconds + 1), false, "trop tard : ignoré")
		Equal(SceneEarningsRules.Close(stale, SceneEarningsRules.MaxSeconds + 5), 0, "fenêtre expirée : 0")
		True(SceneEarningsRules.MaxSeconds >= SCENE_SECONDS + 60, "marge au-delà de la scène complète")
		-- Montant arrondi à l'unité inférieure (aucune fraction dans le bilan).
		local fraction = SceneEarningsRules.Open(0)
		SceneEarningsRules.Add(fraction, 2.6, 1)
		Equal(SceneEarningsRules.Close(fraction, 2), 2)
	end)

	test("Placement : réparation du téléski (Bolt) après au moins 2 achats payés", function()
		local config = NewStartProgression.Config(true)
		local function work(pads: { [string]: number }): string?
			local current = PadRules.Visible({ phase = "Awakening", pads = pads } :: any, config).Work
			return if current then current.id else nil
		end
		Equal(work({}), "OpenSlope", "1re plaque : la piste")
		Equal(work({ OpenSlope = 1 }), "Welcome1", "puis l'arche")
		Equal(work({ OpenSlope = 1, Welcome1 = 2 }), "CafeCrepes", "puis le café")
		Equal(NewStartProgression.BoltAfterPad, "CafeCrepes", "réparation proposée après le café")
		local paid = 0
		for _, id in { "OpenSlope", "Welcome1", "CafeCrepes" } do
			local spec = NewStartProgression.Spec(id, true)
			if spec and spec.price > 0 then
				paid += 1
			end
		end
		True(paid >= 2, `achats payés avant la réparation : {paid}`)
		local base = { on = true, awakening = true, heritageSeen = false }
		local function pending(pads: { [string]: number }): boolean
			local input = table.clone(base) :: any
			input.pads = pads
			return NewStartProgression.BoltPending(input)
		end
		Equal(pending({ OpenSlope = 1 }), false, "1 achat : pas encore")
		Equal(pending({ OpenSlope = 1, Welcome1 = 2 }), false, "2 plaques, café non acheté : pas encore")
		True(pending({ OpenSlope = 1, Welcome1 = 2, CafeCrepes = 3 }), "après le café : proposée")
	end)
end
