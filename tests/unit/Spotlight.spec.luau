--!strict
-- Spotlight.spec : projecteur du nouveau début (DEC-108 ; Utilities/SpotlightRules) : délai juste à temps (3 s puis 8 s), petite flèche après 10 s, geste fait seul ou pendant l'aide, passer, cible partie, une seule aide à la fois, « déjà vu » déclaré au serveur (Config/Cinematics.SeenIds), contexte d'entrée Spotlight (Rond, Retour arrière, Sink, sous la cinématique). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local Cinematics = require(Shared.Config.Cinematics)
local InputActions = require(Shared.Config.InputActions)
local Limits = require(Shared.Config.Limits)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local ELIGIBLE = { eligible = true, done = false, skip = false }
local AWAY = { eligible = false, done = false, skip = false }
local DONE = { eligible = true, done = true, skip = false }
local SKIP = { eligible = true, done = false, skip = true }

local function spec(id: string): SpotlightRules.NotionSpec
	local found = SpotlightRules.Spec(id)
	assert(found, `notion {id}`)
	return found
end

return function(test: TestKit.TestFn)
	test("Spotlight : catalogue (formes, délais 3 s puis 8 s, identifiants « déjà vu » acceptés)", function()
		local ids: { [string]: boolean } = {}
		for _, notion in SpotlightRules.Notions do
			Nil(ids[notion.id], `{notion.id} en double`)
			ids[notion.id] = true
			True(notion.form == "World" or notion.form == "Ui", `{notion.id} : forme`)
			True(notion.delay == SpotlightRules.FirstDelay or notion.delay == SpotlightRules.LaterDelay, "délai")
			True(CinematicRules.IsSeenId(notion.id), `{notion.id} accepté par CinematicSeen`)
		end
		Equal(spec("HintPad").form, "World")
		Equal(spec("HintPad").delay, 3, "premier geste : 3 s")
		Equal(spec("HintServe").delay, 3)
		Equal(spec("HintUpgrade").form, "Ui")
		Equal(spec("HintSkillOpen").delay, 8, "gestes suivants : 8 s")
		Equal(spec("HintSkill").delay, 3, "2e temps de la compétence : juste après l'ouverture du menu")
		Equal(spec("HintSkillOpen").form, "Ui")
		True(#Cinematics.SeenIds <= Limits.SchemaMaxCinematics, "ensemble « déjà vu » sous son plafond")
		True(SpotlightRules.IsNotion("HintPad"))
		True(not SpotlightRules.IsNotion("Arrival"), "une cinématique n'est pas une notion")
		True(not SpotlightRules.IsNotion(42))
	end)

	test("Spotlight : juste à temps (rien avant le délai), puis flèche après 10 s", function()
		local pad = spec("HintPad")
		local state, event = SpotlightRules.Step(SpotlightRules.New(), pad, 100, ELIGIBLE)
		Equal(state.phase, "Waiting")
		Nil(event)
		state, event = SpotlightRules.Step(state, pad, 102.9, ELIGIBLE)
		Equal(state.phase, "Waiting", "pas encore à 2,9 s")
		Nil(event)
		state, event = SpotlightRules.Step(state, pad, 103, ELIGIBLE)
		Equal(state.phase, "Shown")
		Equal(event, "Shown")
		state, event = SpotlightRules.Step(state, pad, 112.9, ELIGIBLE)
		Equal(state.phase, "Shown")
		Nil(event)
		state, event = SpotlightRules.Step(state, pad, 113, ELIGIBLE)
		Equal(state.phase, "Arrow", "petite flèche après 10 s")
		Equal(event, "Arrow")
	end)

	test("Spotlight : le joueur qui a compris n'est jamais interrompu (geste fait seul)", function()
		local pad = spec("HintPad")
		local state = SpotlightRules.Step(SpotlightRules.New(), pad, 0, ELIGIBLE)
		local done, event = SpotlightRules.Step(state, pad, 1, DONE)
		Equal(done.phase, "Done")
		Equal(event, "SelfDone")
		Equal(SpotlightRules.Ending(event), "Finished")
		local after, again = SpotlightRules.Step(done, pad, 50, ELIGIBLE)
		Equal(after, done, "plus jamais")
		Nil(again)
	end)

	test("Spotlight : réussi pendant l'aide, ou passé (une seule fois)", function()
		local serve = spec("HintServe")
		local state = SpotlightRules.Step(SpotlightRules.New(), serve, 0, ELIGIBLE)
		state = SpotlightRules.Step(state, serve, 3, ELIGIBLE)
		Equal(state.phase, "Shown")
		local ok, event = SpotlightRules.Step(state, serve, 4, DONE)
		Equal(ok.phase, "Done")
		Equal(event, "Succeeded")
		local skipped, skipEvent = SpotlightRules.Step(state, serve, 4, SKIP)
		Equal(skipped.phase, "Done")
		Equal(skipEvent, "Skipped")
		Equal(SpotlightRules.Ending(skipEvent), "Skipped")
		-- « Passer » sans aide à l'écran ne fait rien.
		local waiting = SpotlightRules.Step(SpotlightRules.New(), serve, 0, ELIGIBLE)
		local still, none = SpotlightRules.Step(waiting, serve, 1, SKIP)
		Equal(still.phase, "Waiting")
		Nil(none)
		Nil(SpotlightRules.Ending("Shown"))
		Nil(SpotlightRules.Ending(nil))
	end)

	test(
		"Spotlight : cible partie (fenêtre ouverte, plaque achetée ailleurs) : aide rangée, attente reprise",
		function()
			local hire = spec("HintHire")
			local state = SpotlightRules.Step(SpotlightRules.New(), hire, 0, ELIGIBLE)
			state = SpotlightRules.Step(state, hire, 3, ELIGIBLE)
			Equal(state.phase, "Shown")
			local away, event = SpotlightRules.Step(state, hire, 4, AWAY)
			Equal(away.phase, "Idle")
			Equal(event, "Hidden", "rangée, pas marquée vue")
			local back = SpotlightRules.Step(away, hire, 5, ELIGIBLE)
			Equal(back.phase, "Waiting", "le délai repart de zéro")
			local waitingAway, quiet = SpotlightRules.Step(back, hire, 6, AWAY)
			Equal(waitingAway.phase, "Idle")
			Nil(quiet, "attente interrompue : aucun événement")
		end
	)

	test("Spotlight : une seule aide à la fois", function()
		local states: { [string]: SpotlightRules.State } = {
			HintPad = { phase = "Shown", since = 0 },
			HintServe = { phase = "Waiting", since = 0 },
			HintHire = SpotlightRules.New(),
		}
		True(SpotlightRules.Blocks(states, "HintServe"), "le guichet attend la fin de la plaque")
		True(not SpotlightRules.Blocks(states, "HintPad"), "l'aide montrée n'est pas bloquée par elle-même")
		Equal(SpotlightRules.Pick(states, { HintPad = true, HintServe = true }), "HintPad")
		Nil(SpotlightRules.Pick(states, { HintServe = true }), "cible partie : rien à montrer")
		states.HintPad = { phase = "Done", since = 1 }
		True(not SpotlightRules.Blocks(states, "HintServe"))
	end)

	test(
		"Spotlight : contexte d'entrée (Rond / Retour arrière, Sink, inactif au départ, sous la cinématique)",
		function()
			local contexts: { [string]: InputActions.ContextSpec } = {}
			for _, context in InputActions.Contexts do
				contexts[context.name] = context
			end
			local spot, cinematic, repair = contexts.Spotlight, contexts.Cinematic, contexts.Repair
			assert(spot and cinematic and repair, "contextes")
			Equal(spot.enabledAtStart, false)
			Equal(spot.sink, true)
			True(spot.priority < cinematic.priority, "sous la cinématique")
			True(spot.priority > repair.priority, "au-dessus de la réparation")
			local keys: { [string]: string } = {}
			for _, action in spot.actions do
				for _, binding in action.bindings do
					keys[`{binding.device}:{binding.key}`] = action.name
				end
			end
			Equal(keys["Gamepad:ButtonB"], "SpotlightSkip")
			Equal(keys["KeyboardMouse:Backspace"], "SpotlightSkip")
			Nil(keys["KeyboardMouse:Escape"], "Échap est réservé par Roblox")
		end
	)
end
