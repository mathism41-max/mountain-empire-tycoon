--!strict
-- NewStartUi.spec : nouveau début, chantier du 2026-12-11 (« on monte la note vers 8/10 ») : tour à sens unique de la place (Utilities/PlazaLoopRules, Config/NewStart.PlayerLoop), répliques de Marcel N1 à N10 (Utilities/MarcelRules.NextNewStart), interface qui apparaît bouton par bouton (UI/HudRevealRules, CarnetRules.MedallionState). Propriétaire : lead-luau-developer.
-- Spécification : docs/ui/NOUVEAU_DEBUT_INTERFACE.md.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. Le cas du tour est rejoué par un portage Python (scratchpad, même logique). À lancer dans
-- Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local MarcelRules = require(ReplicatedStorage.Shared.Utilities.MarcelRules)
local NewStart = require(ReplicatedStorage.Shared.Config.NewStart)
local NoveltyQueue = require(ReplicatedStorage.Shared.Config.NoveltyQueue)
local PlazaLoopRules = require(ReplicatedStorage.Shared.Utilities.PlazaLoopRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function clientModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local folder: Instance? = mapped
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[NewStartUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local v = Vector2.new

local function marcelInput(now: number, overrides: { [string]: any }?): MarcelRules.Input
	local input: { [string]: any } = {
		now = now,
		blocked = false,
		awakening = true,
		openingDone = true,
		padsBought = 0,
		affordable = false,
		leaHired = false,
		leaPadVisible = false,
		queue = 0,
		frontWait = 0,
		staffed = false,
		newStart = true,
		padsVisible = {},
		welcomeOver = false,
	}
	for key, value in overrides or {} do
		input[key] = value
	end
	return input :: any
end

return function(test: TestKit.TestFn)
	-- ===== 1. Tour à sens unique =====

	local loop, options = PlazaLoopRules.Scaled(NewStart.PlayerLoop, 1) -- en mètres
	test("Tour : Config valide (7 points, ≈ 153 m, ≈ 19 s à 8 m/s)", function()
		True(loop ~= nil, "tour construit")
		local built = loop :: PlazaLoopRules.Loop
		Equal(#built.points, 7)
		TestKit.Near(built.total, 153.04, 0.05)
		True(built.total / 8 <= 21, "≈ 20 s de tour (DEC-137 point 1)")
		True(options.reached * 2.5 > 7.5, "point atteint au-delà des 3 m où PadGuide efface les pas")
	end)

	test("Tour : sens du tour (arche -> guichet passe devant le café)", function()
		local built = loop :: PlazaLoopRules.Loop
		local point, route = PlazaLoopRules.Route(built, v(5.9, -79), v(20, -36), options)
		Equal(route, "Forward")
		Equal(point, v(40, -60))
		point, route = PlazaLoopRules.Route(built, v(40, -60), v(20, -36), options)
		Equal(route, "Forward")
		Equal(point, v(28, -44), "contourne le guichet par le passage côté location")
		-- Buvette -> café : par l'arche (sens du tour), jamais tout droit à travers la place.
		point, route = PlazaLoopRules.Route(built, v(1, -60), v(41, -60), options)
		Equal(route, "Forward")
		Equal(point, v(5.9, -79))
		-- Téléski -> buvette : la buvette est le point suivant : visée directe.
		point, route = PlazaLoopRules.Route(built, v(20, -21), v(1, -60), options)
		Equal(route, "Direct")
		Equal(point, v(1, -60))
	end)

	test("Tour : à rebours seulement si 2 fois plus court (guichet -> café)", function()
		local built = loop :: PlazaLoopRules.Loop
		local point, route = PlazaLoopRules.Route(built, v(20, -33), v(41, -60), options)
		Equal(route, "Backward", "36 m à rebours contre 123 m")
		Equal(point, v(28, -33))
		-- Sens unique strict (part 0) : on fait le tour.
		local strict = table.clone(options)
		strict.backwardShare = 0
		point, route = PlazaLoopRules.Route(built, v(20, -33), v(41, -60), strict)
		Equal(route, "Forward")
		Equal(point, v(20, -21))
	end)

	test("Tour : hors de la place -> ligne droite (apparition, pistes)", function()
		local built = loop :: PlazaLoopRules.Loop
		local point, route = PlazaLoopRules.Route(built, v(20, -98), v(5.9, -79), options)
		Equal(route, "Direct", "apparition à 24 m du tour")
		Equal(point, v(5.9, -79))
		point, route = PlazaLoopRules.Route(built, v(20, -33), v(44, 300), options)
		Equal(route, "Direct", "gare amont loin du tour")
		Nil(PlazaLoopRules.Build({ v(0, 0), v(1, 0) }), "moins de 3 points : pas de tour")
	end)

	-- ===== 4. Répliques de Marcel du nouveau début =====

	test("Marcel : N1 à l'arrivée, N4 au 1er client, N2 à l'achat de la plaque skieurs", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Equal(MarcelRules.Next(marcelInput(0, { padsVisible = { OpenSlope = true } }), memory), "N1")
		-- Plaque Welcome1 vue, puis achetée (elle disparaît) : N2 après 6 s, sans attendre 20 s.
		Nil(MarcelRules.Next(marcelInput(2, { padsVisible = { Welcome1 = true } }), memory))
		Nil(MarcelRules.Next(marcelInput(4, { padsBought = 2, padsVisible = {} }), memory), "écart de 6 s")
		Equal(MarcelRules.Next(marcelInput(7, { padsBought = 2, padsVisible = {} }), memory), "N2")
		-- 1er client : N4 (remplace M6), qui envoie au guichet.
		Equal(MarcelRules.Next(marcelInput(14, { padsBought = 2, queue = 1 }), memory), "N4")
		Nil(MarcelRules.Next(marcelInput(30, { padsBought = 2, queue = 1 }), memory), "N4 une seule fois")
	end)

	test("Marcel : café, réparation du téléski, fin de l'accueil, flèche, buvette (dans l'ordre)", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory) -- N1
		Equal(MarcelRules.Next(marcelInput(10, { cafeAffordable = true }), memory), "N3")
		Equal(MarcelRules.Next(marcelInput(20, { boltPending = true }), memory), "N5")
		-- Accueil déjà fini au 1er passage (joueur qui revient) : pas de N6 ; ici il finit PENDANT la session.
		Equal(MarcelRules.Next(marcelInput(30, { welcomeOver = true }), memory), "N6")
		Nil(MarcelRules.Next(marcelInput(40, { welcomeOver = true, buvetteAffordable = true }), memory), "N7 après N8")
		Equal(MarcelRules.Next(marcelInput(50, { welcomeOver = true, archArrow = true }), memory), "N8")
		Equal(MarcelRules.Next(marcelInput(60, { welcomeOver = true, buvetteAffordable = true }), memory), "N7")
	end)

	test("Marcel : joueur qui revient (accueil fini au chargement) -> pas de N6", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Equal(MarcelRules.Next(marcelInput(0, { welcomeOver = true }), memory), "N1")
		Nil(MarcelRules.Next(marcelInput(10, { welcomeOver = true }), memory))
	end)

	test("Marcel : relances N9 / N10 après 10 s sans achat, ancien début inchangé", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory) -- N1
		Equal(MarcelRules.Next(marcelInput(21, { affordable = true }), memory), "N9")
		Nil(MarcelRules.Next(marcelInput(45, { affordable = true }), memory), "une relance par achat")
		Equal(MarcelRules.Next(marcelInput(70, { padsBought = 1 }), memory), nil, "achat : délai remis à zéro")
		Equal(MarcelRules.Next(marcelInput(81, { padsBought = 1 }), memory), "N10")
		-- Drapeau éteint : M1 comme avant.
		local old = MarcelRules.NewMemory(0, 0)
		Equal(MarcelRules.Next(marcelInput(0, { newStart = false }), old), "M1")
	end)

	-- ===== 5. Interface bouton par bouton =====

	local Reveal = clientModule("HudRevealRules")
	local Carnet = clientModule("CarnetRules")
	if Reveal == nil or Carnet == nil then
		return
	end

	local function revealInput(now: number, overrides: { [string]: any }?): any
		local input: { [string]: any } = {
			now = now,
			newStart = true,
			loaded = true,
			phase = "Awakening",
			welcomeOver = false,
			heritageSeen = false,
		}
		for key, value in overrides or {} do
			input[key] = value
		end
		return input
	end

	test("Interface : nouveau joueur -> argent et Paramètres seulement", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0, { loaded = false }))
		for _, key in Reveal.Keys do
			Equal(Reveal.Visible(state, key), false, `{key} caché avant le chargement`)
		end
		True(Reveal.Visible(state, "Settings"), "Paramètres toujours là")
		True(Reveal.Visible(state, "Gift"), "Boutique : règle DEC-156, pas gérée ici")
		Reveal.Update(state, revealInput(1))
		Reveal.Update(state, revealInput(1 + Reveal.DecideSeconds))
		True(state.decided, "décision prise après DecideSeconds")
		Equal(state.returning, false)
		for _, key in Reveal.Keys do
			Equal(Reveal.Visible(state, key), false, `{key} caché au début`)
		end
	end)

	test(
		"Interface : après l'accueil, Quêtes puis Carte (+ réputation) puis Améliorations ; Construire au carnet",
		function()
			local state = Reveal.New()
			Reveal.Update(state, revealInput(0))
			Reveal.Update(state, revealInput(2))
			local wanted = Reveal.Update(state, revealInput(100, { heritageSeen = true }))
			Equal(table.concat(wanted, ","), "Journal,Map,Station")
			Equal(#Reveal.Update(state, revealInput(101, { heritageSeen = true })), 0, "une seule fois")
			Reveal.MarkShown(state, "Journal")
			True(Reveal.Visible(state, "Journal"))
			Equal(Reveal.Visible(state, "Map"), false, "attend son tour")
			Reveal.MarkShown(state, "Map")
			True(Reveal.Visible(state, "Reputation"), "la réputation vient avec la Carte")
			Equal(table.concat(Reveal.Pending(state), ","), "Station")
			Equal(Reveal.Visible(state, "Build"), false, "pas de Construire verrouillé avant le carnet")
			wanted = Reveal.Update(state, revealInput(700, { heritageSeen = true, phase = "FreeBuild" }))
			Equal(table.concat(wanted, ","), "Build")
		end
	)

	test("Interface : file bloquée -> montré quand même après ForceSeconds", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0))
		Reveal.Update(state, revealInput(2))
		Reveal.Update(state, revealInput(10, { welcomeOver = true }))
		Equal(#Reveal.Overdue(state, 10 + Reveal.ForceSeconds - 1), 0)
		Equal(#Reveal.Overdue(state, 10 + Reveal.ForceSeconds), 3)
	end)

	test("Interface : joueur qui revient ou drapeau éteint -> tout, tout de suite", function()
		for _, overrides in
			{ { welcomeOver = true }, { heritageSeen = true }, { phase = "FreeBuild" }, { newStart = false } } :: { any }
		do
			local state = Reveal.New()
			Reveal.Update(state, revealInput(0, overrides))
			Reveal.Update(state, revealInput(2, overrides))
			for _, key in Reveal.Keys do
				True(Reveal.Visible(state, key), `{key} montré`)
			end
			Equal(#Reveal.Pending(state), 0, "aucune animation en attente")
		end
		-- Construire d'un joueur qui revient pendant le Réveil : verrouillé, comme avant.
		Equal(Carnet.MedallionState("Build", true, "Awakening", nil, nil), "Locked")
		Equal(Carnet.MedallionState("Build", true, "Awakening", nil, false), "Hidden")
		Equal(Carnet.MedallionState("Map", true, "Awakening", nil, true), "Normal")
	end)

	test("Interface : drapeau basculé en Play (MET_Debug) -> nouvelle décision", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0, { newStart = false }))
		True(Reveal.Visible(state, "Map"))
		Reveal.Update(state, revealInput(1, { newStart = true }))
		Equal(Reveal.Visible(state, "Map"), false)
		-- WelcomeOver arrivé juste après le chargement : compte encore pour « revient ».
		local late = Reveal.New()
		Reveal.Update(late, revealInput(0))
		Reveal.Update(late, revealInput(1, { welcomeOver = true }))
		Reveal.Update(late, revealInput(2, { welcomeOver = true }))
		True(late.returning, "attribut posé dans le délai de décision")
	end)

	test("File des nouveautés : Quêtes avant le carrousel, Carte et Améliorations rythmées", function()
		local journal = NoveltyQueue.Entries["Reveal:Journal"]
		True(journal ~= nil and journal.paced, "Quêtes rythmée")
		True(journal.priority > NoveltyQueue.Entries.Carousel.priority, "avant le carrousel")
		True(NoveltyQueue.Families.Reveal.paced, "Carte et Améliorations : une par minute")
	end)
end
