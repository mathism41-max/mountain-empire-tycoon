--!strict
-- LeaUpgrade.spec : DEC-164 (2026-12-12), menu Améliorations montré à l'embauche de Léa : UI/LeaUpgradeRules (déclenchement, une seule fois, attente pendant une cinématique ou un autre guide, embauche depuis une fenêtre, onglet ouvert), UI/HudRevealRules (Améliorations attend Léa, repli), textes Strings.Spotlight, notion HintTileStation (une fois par profil, avant HintSkillOpen). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécification : docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5 bis.
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local GuideSeenRules = require(ReplicatedStorage.Shared.Utilities.GuideSeenRules)
local NoveltyQueue = require(ReplicatedStorage.Shared.Config.NoveltyQueue)
local SpotlightRules = require(ReplicatedStorage.Shared.Utilities.SpotlightRules)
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
		return nil -- signalé par un test en échec (jamais sauté en silence)
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local Lea = clientModule("LeaUpgradeRules")
	local Reveal = clientModule("HudRevealRules")
	local MenuRules = clientModule("MenuRules")
	local Strings = clientModule("Strings")
	if Lea == nil or Reveal == nil or MenuRules == nil or Strings == nil then
		test("Léa : modules UI/LeaUpgradeRules, HudRevealRules, MenuRules et Strings trouvés", function()
			error("introuvables : mapper src/client/UI (ServerStorage.ClientUI) dans test.project.json")
		end)
		return
	end

	local function input(now: number, overrides: { [string]: any }?): any
		local value: { [string]: any } = {
			now = now,
			ready = true,
			newStart = true,
			leaHired = false,
			busy = false,
			windowOpen = false,
		}
		for key, v in overrides or {} do
			value[key] = v
		end
		return value
	end

	-- ===== Déclenchement =====

	test("Léa : embauche vue pendant la session -> Armed puis Show, une seule fois", function()
		local state = Lea.New()
		Nil(Lea.Step(state, input(0, { ready = false })), "interface pas encore décidée : rien")
		Nil(Lea.Step(state, input(1)), "1re lecture : base (Léa pas embauchée)")
		Nil(Lea.Step(state, input(2)), "rien tant que Léa n'est pas là")
		Equal(Lea.Step(state, input(3, { leaHired = true })), "Armed")
		True(Lea.IsArmed(state), "texte relié à Léa voulu")
		Equal(Lea.Step(state, input(3.2, { leaHired = true })), "Show", "écran libre : tout de suite")
		for now = 4, 30 do
			Nil(Lea.Step(state, input(now, { leaHired = true })), "plus jamais ensuite")
		end
	end)

	test("Léa : déjà embauchée au chargement (joueur qui revient) -> jamais", function()
		local state = Lea.New()
		Nil(Lea.Step(state, input(0, { leaHired = true })))
		for now = 1, 10 do
			Nil(Lea.Step(state, input(now, { leaHired = true })))
		end
		Equal(Lea.IsArmed(state), false)
		Nil(Lea.TakeOpenTab(state, 5), "aucun onglet imposé")
	end)

	test("Léa : drapeau du nouveau début éteint -> rien", function()
		local state = Lea.New()
		Lea.Step(state, input(0, { newStart = false }))
		for now = 1, 5 do
			Nil(Lea.Step(state, input(now, { newStart = false, leaHired = true })))
		end
	end)

	-- ===== Pas de conflit : on attend la fin =====

	test("Léa : cinématique ou autre guide à l'écran -> on attend la fin, puis Show", function()
		local state = Lea.New()
		Lea.Step(state, input(0))
		Equal(Lea.Step(state, input(1, { leaHired = true, busy = true })), "Armed")
		for now = 2, 60 do
			Nil(Lea.Step(state, input(now, { leaHired = true, busy = true })), "rien pendant la cinématique")
		end
		Equal(Lea.Step(state, input(61, { leaHired = true })), "Show", "fin de la cinématique : maintenant")
		Nil(Lea.Step(state, input(62, { leaHired = true })))
	end)

	test("Léa : embauche depuis une fenêtre (onglet Équipe) -> bouton seulement, sans guide ni onglet", function()
		local state = Lea.New()
		Lea.Step(state, input(0, { windowOpen = true, busy = true }))
		Equal(Lea.Step(state, input(1, { leaHired = true, windowOpen = true, busy = true })), "Armed")
		Equal(Lea.IsArmed(state), false, "pas de texte relié à Léa")
		Nil(Lea.Step(state, input(2, { leaHired = true, windowOpen = true, busy = true })), "fenêtre encore ouverte")
		Equal(Lea.Step(state, input(3, { leaHired = true })), "RevealOnly")
		Nil(Lea.TakeOpenTab(state, 4))
	end)

	-- ===== Ouverture du menu =====

	test("Léa : 1re ouverture après le guide -> onglet Équipe, une fois, dans la fenêtre d'ouverture", function()
		True(table.find(MenuRules.StationTabs, Lea.OpenTab) ~= nil, "onglet de Ma station")
		Equal(Lea.OpenTab, "Crew")
		local state = Lea.New()
		Lea.Step(state, input(0))
		Lea.Step(state, input(10, { leaHired = true }))
		Nil(Lea.TakeOpenTab(state, 10), "pas avant le guide")
		Equal(Lea.Step(state, input(10.2, { leaHired = true })), "Show")
		Equal(Lea.TakeOpenTab(state, 15), "Crew")
		Nil(Lea.TakeOpenTab(state, 16), "une seule fois")
		local late = Lea.New()
		Lea.Step(late, input(0))
		Lea.Step(late, input(1, { leaHired = true }))
		Lea.Step(late, input(2, { leaHired = true }))
		Nil(Lea.TakeOpenTab(late, 2 + Lea.OpenWindowSeconds + 1), "trop tard : ouverture normale")
	end)

	-- ===== Interface bouton par bouton (UI/HudRevealRules) =====

	local function revealInput(now: number, overrides: { [string]: any }?): any
		local value: { [string]: any } = {
			now = now,
			newStart = true,
			loaded = true,
			phase = "Awakening",
			welcomeOver = false,
			heritageSeen = false,
			leaGate = true,
			leaHired = false,
		}
		for key, v in overrides or {} do
			value[key] = v
		end
		return value
	end

	test("Interface : Améliorations attend Léa (DEC-164), Quêtes et Carte comme avant", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0))
		Reveal.Update(state, revealInput(2))
		local wanted = Reveal.Update(state, revealInput(100, { heritageSeen = true }))
		Equal(table.concat(wanted, ","), "Journal,Map", "pas d'Améliorations à la fin de l'accueil")
		Equal(#Reveal.Update(state, revealInput(300, { heritageSeen = true })), 0, "toujours pas sans Léa")
		wanted = Reveal.Update(state, revealInput(330, { heritageSeen = true, leaHired = true }))
		Equal(table.concat(wanted, ","), "Station", "voulu à l'embauche de Léa")
		Equal(#Reveal.Update(state, revealInput(331, { heritageSeen = true, leaHired = true })), 0, "une fois")
	end)

	test("Interface : Léa jamais embauchée -> Améliorations par le repli StationFallbackSeconds", function()
		True(Reveal.StationFallbackSeconds > 300, "après Léa du joueur moyen (5:55, accueil vers 1:21)")
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0))
		Reveal.Update(state, revealInput(2))
		Reveal.Update(state, revealInput(100, { heritageSeen = true }))
		Equal(#Reveal.Update(state, revealInput(100 + Reveal.StationFallbackSeconds - 1, { heritageSeen = true })), 0)
		local wanted = Reveal.Update(state, revealInput(100 + Reveal.StationFallbackSeconds, { heritageSeen = true }))
		Equal(table.concat(wanted, ","), "Station")
	end)

	test("Interface : sans leaGate (ancien appel) -> Quêtes, Carte, Améliorations à la fin de l'accueil", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0, { leaGate = false }))
		Reveal.Update(state, revealInput(2, { leaGate = false }))
		local wanted = Reveal.Update(state, revealInput(100, { heritageSeen = true, leaGate = false }))
		Equal(table.concat(wanted, ","), "Journal,Map,Station")
	end)

	test("Interface : Améliorations montré par Léa -> plus jamais dans la file ni en retard", function()
		local state = Reveal.New()
		Reveal.Update(state, revealInput(0))
		Reveal.Update(state, revealInput(2))
		Reveal.Update(state, revealInput(100, { heritageSeen = true }))
		Reveal.Update(state, revealInput(330, { heritageSeen = true, leaHired = true }))
		Reveal.MarkShown(state, "Station", 330)
		True(Reveal.Visible(state, "Station"))
		Equal(table.find(Reveal.Pending(state), "Station"), nil, "hors de la file")
		Equal(table.find(Reveal.Overdue(state, 2000), "Station"), nil, "jamais forcé une 2e fois")
	end)

	-- ===== Guide : une seule fois par profil, un seul écran grisé sur ce bouton =====

	test("Guide : HintTileStation sauvegardé, rangé avant « Ouvre Ma station », non rythmé", function()
		True(GuideSeenRules.IsGuide("HintTileStation"), "« déjà vu » sauvegardé (champ guides)")
		local spec = SpotlightRules.Spec("HintTileStation")
		True(spec ~= nil and spec.form == "Ui", "écran grisé sur le bouton")
		local tileIndex: number?, skillIndex: number? = nil, nil
		for index, notion in SpotlightRules.Notions do
			if notion.id == "HintTileStation" then
				tileIndex = index
			elseif notion.id == "HintSkillOpen" then
				skillIndex = index
			end
		end
		True(
			tileIndex ~= nil and skillIndex ~= nil and (tileIndex :: number) < (skillIndex :: number),
			"le guide de Léa passe d'abord"
		)
		local entry = NoveltyQueue.Entries.HintTileStation
		True(entry ~= nil and entry.paced == false, "suite immédiate de l'apparition du bouton")
	end)

	test("Guide : passé ou réussi -> fini pour toujours (pas de 2e écran grisé)", function()
		local spec = SpotlightRules.Spec("HintTileStation") :: any
		local on: SpotlightRules.Input = { eligible = true, done = false, skip = false, allowed = true }
		for _, ending in { "skip", "done" } do
			local state = SpotlightRules.New()
			state = SpotlightRules.Step(state, spec, 0, on)
			local event: SpotlightRules.Event? = nil
			state, event = SpotlightRules.Step(state, spec, spec.delay, on)
			Equal(event, "Shown")
			local finish: SpotlightRules.Input =
				{ eligible = true, done = ending == "done", skip = ending == "skip", allowed = true }
			state, event = SpotlightRules.Step(state, spec, spec.delay + 1, finish)
			True(event == "Skipped" or event == "Succeeded", ending)
			True((SpotlightRules.Persist(event, 1, true)), "« déjà vu » envoyé")
			for now = 10, 60, 5 do
				local _, again = SpotlightRules.Step(state, spec, now, on)
				Nil(again, "jamais remontré")
			end
		end
	end)

	-- ===== Textes =====

	-- Bulle de 8 mots au plus (Strings.Spotlight) ; l'anglais (non affiché) en a 9.
	test("Textes : guide relié à Léa, français et anglais, court", function()
		local S = Strings.Spotlight :: any
		for _, text in { S.HintTileStationLea, S.English.HintTileStationLea } do
			True(typeof(text) == "string" and string.find(text, "Léa", 1, true) ~= nil, "nomme Léa")
			local words = 0
			for _ in string.gmatch(text, "[%w\128-\255]+") do
				words += 1
			end
			True(words <= 9, `{text} : bulle courte`)
			True((utf8.len(text) or 0) <= 56, "tient dans la bulle sur deux lignes")
		end
		True(string.find(S.HintTileStationLea, "Améliore", 1, true) ~= nil, "relie le menu Améliorations")
	end)
end
