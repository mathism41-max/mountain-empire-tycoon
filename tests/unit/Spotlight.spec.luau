--!strict
-- Spotlight.spec : projecteur du nouveau début (DEC-108 ; Utilities/SpotlightRules) : délai juste à temps (3 s puis 8 s), petite flèche après 10 s, geste fait seul ou pendant l'aide, passer, cible partie, une seule aide à la fois, « déjà vu » déclaré au serveur (Config/Cinematics.SeenIds), contexte d'entrée Spotlight (Croix, Espace, Entrée, Sink, sous la cinématique ; 2026-12-11), effacée toute seule après ExpireAfter, tour donné par la file des nouveautés (`allowed`). Propriétaire : lead-luau-developer.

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

	-- 2026-12-11 (robustesse du projecteur, DEC-157 point 5) : jamais coincé, et la file des nouveautés donne le tour.
	test("Spotlight : effacée toute seule après ExpireAfter (vue), attend son tour dans la file", function()
		local pad = spec("HintPad")
		True(SpotlightRules.ExpireAfter > SpotlightRules.ArrowAfter)
		local state = SpotlightRules.Step(SpotlightRules.New(), pad, 0, ELIGIBLE)
		state = SpotlightRules.Step(state, pad, 3, ELIGIBLE)
		state = SpotlightRules.Step(state, pad, 13, ELIGIBLE)
		Equal(state.phase, "Arrow")
		local still, none = SpotlightRules.Step(state, pad, 3 + SpotlightRules.ExpireAfter - 0.1, ELIGIBLE)
		Equal(still.phase, "Arrow")
		Nil(none)
		local gone, event = SpotlightRules.Step(state, pad, 3 + SpotlightRules.ExpireAfter, ELIGIBLE)
		Equal(gone.phase, "Done")
		Equal(event, "Expired")
		local persist, ending = SpotlightRules.Persist("Expired", SpotlightRules.ExpireAfter, false)
		True(persist, "effacée toute seule : vue, ne revient pas")
		Nil(ending)
		-- File : délai écoulé mais pas son tour -> elle attend, sans événement ; son tour -> montrée.
		local waiting = SpotlightRules.Step(SpotlightRules.New(), pad, 0, ELIGIBLE)
		Equal(SpotlightRules.Ready(waiting, pad, 2.9, true), false, "délai pas écoulé")
		True(SpotlightRules.Ready(waiting, pad, 3, true))
		Equal(SpotlightRules.Ready(waiting, pad, 3, false), false, "cible partie")
		local held, heldEvent =
			SpotlightRules.Step(waiting, pad, 30, { eligible = true, done = false, skip = false, allowed = false })
		Equal(held.phase, "Waiting")
		Nil(heldEvent)
		local _, shown =
			SpotlightRules.Step(held, pad, 31, { eligible = true, done = false, skip = false, allowed = true })
		Equal(shown, "Shown")
		-- Le geste fait pendant l'attente compte toujours (jamais retenu par la file).
		local _, self =
			SpotlightRules.Step(held, pad, 31, { eligible = true, done = true, skip = false, allowed = false })
		Equal(self, "SelfDone")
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
			Equal(event, "Hidden", "rangée (vue ou non : SpotlightRules.Persist)")
			local back = SpotlightRules.Step(away, hire, 5, ELIGIBLE)
			Equal(back.phase, "Waiting", "le délai repart de zéro")
			local waitingAway, quiet = SpotlightRules.Step(back, hire, 6, AWAY)
			Equal(waitingAway.phase, "Idle")
			Nil(quiet, "attente interrompue : aucun événement")
		end
	)

	-- Bug du créateur (2026-12-11, profil DEV niveau 20) : au retour, après la carte « Pendant ton absence », les aides du
	-- début revenaient à chaque session. Cause : une aide MONTRÉE puis rangée sans geste (fenêtre ouverte par-dessus :
	-- cadeau du jour, Ma station ouverte par la croix haut au lieu de l'icône éclairée) ne déclenchait que « Hidden »,
	-- jamais envoyé au serveur. Ce test rejoue trois sessions du même joueur avec la règle du contrôleur
	-- (SpotlightController.tick : une notion présente dans le « déjà vu » publié ne repart jamais).
	test(
		"Spotlight : joueur de retour : aide vue puis rangée sous une fenêtre = déjà vue, jamais remontrée",
		function()
			local open = spec("HintSkillOpen")
			local serverSeen: { [string]: true } = {} -- profil sauvegardé (attribut CinematicsSeen relu à chaque session)
			local shownCount = 0
			local function session(start: number)
				if serverSeen[open.id] then
					return -- tick : déjà vue -> Done, rien à l'écran
				end
				-- La carte « Pendant ton absence » se ferme : l'icône « Ma station » est à l'écran, le joueur ne la touche pas.
				local state, event = SpotlightRules.Step(SpotlightRules.New(), open, start, ELIGIBLE)
				state, event = SpotlightRules.Step(state, open, start + open.delay, ELIGIBLE)
				Equal(event, "Shown")
				shownCount += 1
				local shownAt = start + open.delay
				-- 4 s plus tard, le joueur ouvre Ma station par la croix haut (l'icône n'est pas activée) : cible partie.
				local hiddenAt = shownAt + 4
				state, event = SpotlightRules.Step(state, open, hiddenAt, AWAY)
				Equal(event, "Hidden")
				local persist, ending = SpotlightRules.Persist(event, hiddenAt - shownAt, true)
				True(persist, "aide vue 4 s puis rangée : « déjà vu » envoyé")
				Nil(ending, "pas de mesure HintFinished / HintSkipped pour une aide simplement rangée")
				if persist then
					serverSeen[open.id] = true
				end
			end
			session(0)
			session(1000)
			session(2000)
			Equal(shownCount, 1, "montrée une seule fois en trois sessions")

			-- Clignotement (cible invisible un instant, < SeenAfter) : pas « vue », l'aide peut revenir.
			local flicker, flickerEnding = SpotlightRules.Persist("Hidden", SpotlightRules.SeenAfter - 0.1, true)
			True(not flicker, "rangée trop tôt : pas vue")
			Nil(flickerEnding)
			True(not (SpotlightRules.Persist("Hidden", 0 / 0, true)), "durée invalide : pas vue")
			-- Le reste ne change pas : réussie et passée toujours envoyées (avec la mesure), geste seul selon la notion.
			local ok, okEnding = SpotlightRules.Persist("Succeeded", 0.2, false)
			True(ok)
			Equal(okEnding, "Finished")
			local skipped, skipEnding = SpotlightRules.Persist("Skipped", 0.2, false)
			True(skipped)
			Equal(skipEnding, "Skipped")
			True(SpotlightRules.Persist("SelfDone", 0, true), "geste seul qui ne se relit pas : envoyé")
			True(
				not (SpotlightRules.Persist("SelfDone", 0, false)),
				"geste seul relu dans l'état (plaques) : pas envoyé"
			)
			True(not (SpotlightRules.Persist("Shown", 5, true)), "apparition : rien envoyé")
			True(not (SpotlightRules.Persist("Arrow", 15, true)), "petite flèche : rien envoyé")
			True(not (SpotlightRules.Persist(nil, 15, true)))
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
		"Spotlight : contexte d'entrée (Croix / Espace / Entrée, Sink, inactif au départ, sous la cinématique)",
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
			-- 2026-12-11 (PLAN_AIDES §7.0) : un seul appui, Croix / Espace / Entrée ; Croix ne fait pas sauter (Sink).
			Equal(keys["Gamepad:ButtonA"], "SpotlightSkip")
			Equal(keys["KeyboardMouse:Space"], "SpotlightSkip")
			Equal(keys["KeyboardMouse:Return"], "SpotlightSkip")
			Nil(keys["Gamepad:ButtonB"], "Rond n'est plus pris (plus de Rond maintenu)")
			Nil(keys["KeyboardMouse:Escape"], "Échap est réservé par Roblox")
			-- Aide d'interface sur un bouton : Croix reste à la sélection (elle active le bouton éclairé).
			local ui = contexts.SpotlightUi
			assert(ui, "contexte SpotlightUi")
			Equal(ui.sink, true)
			Equal(ui.enabledAtStart, false)
			True(ui.priority < spot.priority and ui.priority > repair.priority, "juste sous Spotlight")
			local uiKeys: { [string]: string } = {}
			for _, action in ui.actions do
				for _, binding in action.bindings do
					uiKeys[`{binding.device}:{binding.key}`] = action.name
				end
			end
			Nil(uiKeys["Gamepad:ButtonA"], "Croix active le bouton sélectionné")
			Equal(uiKeys["KeyboardMouse:Space"], "SpotlightSkipKeys")
			Equal(uiKeys["KeyboardMouse:Return"], "SpotlightSkipKeys")
		end
	)

	-- Tests du 12/12 (« écran gris : seule la Croix marche ») : la touche dessinée d'un bouton du HUD présenté fait
	-- l'action du bouton. Les touches de SpotlightRules.TileKeys doivent être CELLES de l'action dans le contexte Explore.
	test("Spotlight : boutons du HUD présentés, touche dessinée = touche de l'action Explore", function()
		local contexts: { [string]: InputActions.ContextSpec } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local explore, ui = contexts.Explore, contexts.SpotlightUi
		assert(explore and ui, "contextes Explore et SpotlightUi")
		local exploreKeys: { [string]: { [string]: boolean } } = {}
		for _, action in explore.actions do
			local keys: { [string]: boolean } = {}
			for _, binding in action.bindings do
				if binding.key then
					keys[binding.key] = true
				end
			end
			exploreKeys[action.name] = keys
		end
		local tiles = 0
		for _, notion in SpotlightRules.Notions do
			local tile = SpotlightRules.TileKeys[notion.id]
			if string.sub(notion.id, 1, 8) == "HintTile" then
				assert(tile, `{notion.id} : touches du bouton`)
				tiles += 1
				local keys = exploreKeys[tile.action]
				assert(keys, `{notion.id} : action {tile.action} dans Explore`)
				True(keys[tile.gamepad] == true, `{notion.id} : {tile.gamepad} lié à {tile.action}`)
				True(keys[tile.keyboard] == true, `{notion.id} : {tile.keyboard} lié à {tile.action}`)
				local names = SpotlightRules.TileKeyNames(notion.id)
				True(table.find(names, tile.gamepad) ~= nil, "touche dessinée liée pendant l'aide")
				True(table.find(names, "ButtonA") ~= nil, "Croix fait toujours l'action")
				True(table.find(names, tile.keyboard) ~= nil, "lettre du clavier liée")
			else
				Nil(tile, `{notion.id} : pas un bouton du HUD`)
				Equal(#SpotlightRules.TileKeyNames(notion.id), 0, `{notion.id} : rien de lié`)
			end
		end
		Equal(tiles, 4, "Quêtes, Carte, Améliorations, Construire")
		-- Action sans liaison fixe dans SpotlightUi (posées en cours de jeu, retirées à la fermeture).
		local found = false
		for _, action in ui.actions do
			if action.name == "SpotlightTileKey" then
				found = true
				Equal(#action.bindings, 0, "aucune liaison fixe")
				Equal(action.type, "Bool")
			end
		end
		True(found, "action SpotlightTileKey dans SpotlightUi")
	end)
end
