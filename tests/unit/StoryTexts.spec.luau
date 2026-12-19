--!strict
-- StoryTexts.spec : textes de l'histoire après la réécriture de la narration (CHAPITRE_01_HERITAGE v2.0 §9,
-- CHAPITRE_02_PREMIERS_CLIENTS v1.2 §9, QUETES_V2 v1.2 ; DEC-098 : plus de pose libre ni de démolition) : nouvelles
-- clés présentes, clés mortes retirées, aucun mot de pose libre / déplacement / démolition dans Strings.Story,
-- longueurs des textes (bulles et messages ≤ 140 caractères avec le nom, but du HUD ≤ 70, journal ≤ 320, lieu
-- d'enveloppe ≤ 90, bannière ≤ 30, bouton ≤ 16), variante « Already » de la mission 2.S. Propriétaire : ui-ux
-- (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "StoryTexts.spec" à EXPECTED_SPECS par le Lead).

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- Nom affiché le plus long accepté par Roblox (20 caractères) : remplace « {player} » avant de compter.
local LONG_NAME = "Joueur12345678901234"
local MESSAGE_MAX = 140 -- carte de message et ligne de Marcel : 4 lignes au plus (PRISE_EN_MAIN_ULTRA §2.3)
local GOAL_MAX = 70 -- ligne d'objectif du HUD et du journal (Strings.Story, commentaire des chapitres)
local JOURNAL_MAX = 320 -- texte de journal d'une carte de mission (≈ 4 lignes à 18 px dans le journal de 940 px)
local PLACE_MAX = 90 -- lieu de l'enveloppe, ajouté après « Dedans : … » dans le message de trouvaille
local BANNER_MAX = 30 -- bannière de 2 s « La station rouvre ! »
local BUTTON_MAX = 16 -- « Y aller » : bouton de 260 px avec la touche (« Y aller  ·  Carré »)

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
		warn(`[StoryTexts.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function length(text: string): number
	local value = string.gsub(text, "{player}", LONG_NAME)
	return utf8.len(value) or #value
end

-- Toutes les chaînes d'une table (récursif), avec leur chemin.
local function collect(node: any, path: string, out: { { path: string, text: string } })
	if typeof(node) == "string" then
		table.insert(out, { path = path, text = node })
	elseif typeof(node) == "table" then
		for key, value in node do
			collect(value, `{path}.{tostring(key)}`, out)
		end
	end
end

local function lines(value: any, label: string, count: number?)
	True(typeof(value) == "table", `{label} : liste de répliques`)
	if typeof(value) ~= "table" then
		return
	end
	if count then
		Equal(#value, count, `{label} : nombre de lignes`)
	end
	for index, line in value do
		True(typeof(line) == "string" and line ~= "", `{label}[{index}] : texte`)
	end
end

return function(test: TestKit.TestFn)
	test("chapitre 1 v2.0 : nouvelles clés", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local S = Strings.Story
		lines(S.Ch01.Notebook.Marcel, "Ch01.Notebook.Marcel", 2)
		lines(S.Ch01.Notebook.Evening, "Ch01.Notebook.Evening", 2)
		lines(S.Ch01.FlakePage, "Ch01.FlakePage", 2)
		lines(S.Ch01.AfterGlow, "Ch01.AfterGlow", 2)
		Equal(S.Ch01.Star1, "Une étoile ! La première depuis trente ans.", "1re étoile : une seule ligne")
		True(typeof(S.Ch01.Queue) == "string", "Ch01.Queue")
		Equal(S.Ch01.ResortReopens, "La station rouvre !")
		True(typeof(S.Ch01.EndCh2Started) == "string", "carte de fin : le chapitre 2 a déjà commencé")
		for _, key in { "TBarOpen", "Facade", "Rental", "LeaHired", "CafeCrepes", "CafeCounter", "Flag", "Groomer" } do
			True(typeof(S.Marcel[key]) == "string", `Story.Marcel.{key}`)
		end
		lines(S.Marcel.Idle, "Story.Marcel.Idle", 7)
		lines(S.Marcel.StoneHints, "Story.Marcel.StoneHints", 5)
		Equal(S.Marcel.StoneHints[4], S.Marcel.Hint.Summit, "pierre 4 = réplique du grand chalet")
		Equal(S.Find.Place.Ch01.M1, "Léa l'a trouvée dans le vieux tiroir du guichet.")
		Equal(S.Find.Place.Ch01.M2, "Elle était glissée entre deux pages du carnet.")
		Equal(
			S.JournalPages.Slope.Text,
			"Une bonne piste descend toujours, sans jamais se presser. Soigne sa neige : la montagne fait le reste."
		)
		for _, mission in { "M1", "M2", "M3" } do
			for _, field in { "Title", "Goal", "JournalBefore", "JournalAfter" } do
				True(typeof(S.Ch01[mission][field]) == "string", `Ch01.{mission}.{field}`)
			end
		end
		Equal(S.Ch01.M3.JournalBefore, "Ce soir…", "mission 1.3 : rien à faire, elle arrive toute seule")
	end)

	test("chapitre 2 v1.2 et quêtes : nouvelles clés, variante « Already »", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local Ch02 = Strings.Story.Ch02
		Equal(Ch02.MS.Goto, "Y aller")
		lines(Ch02.MS.Open, "Ch02.MS.Open (Firmin)", 2)
		lines(Ch02.MS.Done, "Ch02.MS.Done", 2)
		lines(Ch02.FirminAlready, "Ch02.FirminAlready", 2)
		Equal(Ch02.MS.DoneAlready, Ch02.FirminAlready, "même table")
		Equal(Strings.StoryDoneLines("Ch02MS", "Already"), Ch02.FirminAlready, "variante Already")
		Equal(Strings.StoryDoneLines("Ch02MS", nil), Ch02.MS.Done, "sans variante : Done")
		Equal(Strings.StoryDoneLines("Ch02MS", "Inconnue"), Ch02.MS.Done, "variante inconnue : Done")
		Equal(Strings.StoryDoneLines("Ch02M1", "Already"), Ch02.M1.Done, "mission sans variante : Done")
		Nil(Strings.StoryDoneLines("Ch99M1", nil), "mission inconnue")
		for _, id in { "QJ04", "QH04", "QJ06" } do
			local text = Strings.Quests[id]
			True(typeof(text) == "string" and string.find(text, "{n}", 1, true) ~= nil, `Quests.{id} avec {"{n}"}`)
			True(length(text) <= 40, `Quests.{id} : court`)
		end
	end)

	test("clés mortes retirées (DEC-051, DEC-052, DEC-098)", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local Ch01 = Strings.Story.Ch01
		for _, key in
			{
				"CafeNew",
				"BuvetteCleared",
				"BuvetteRepaired",
				"BuildCafe",
				"BuildRental",
				"TraceSlope",
				"OpenStation",
				"UpgradeLift",
				"Welcome",
			}
		do
			Nil(Ch01[key], `Story.Ch01.{key}`)
		end
		Nil(Ch01.MS.ClearSign, "Story.Ch01.MS.ClearSign")
		Nil(Strings.Story.MarcelIdle, "Story.MarcelIdle (devenu Story.Marcel.Idle)")
		Nil(Strings.Heritage.ClearWarning, "Heritage.ClearWarning")
		Nil(Strings.Heritage.Buvette, "Heritage.Buvette")
		-- Aucun mot de pose libre, de déplacement ni de démolition dans l'histoire (narration §2 point 7, §11).
		local all: { { path: string, text: string } } = {}
		collect(Strings.Story, "Story", all)
		for _, entry in all do
			local lower = string.lower(entry.text)
			for _, word in { "où tu veux", "démoli", "dégag", "déplac", "café tout neuf", "café neuf" } do
				True(string.find(lower, word, 1, true) == nil, `{entry.path} : « {word} »`)
			end
		end
	end)

	-- DEC-193 (créateur, 2026-12-19 : « il faut que Steve soit retiré du jeu ») : plus aucun texte affiché ne le nomme, et
	-- Marcel ne parle jamais de lui-même à la 3e personne. Les identifiants (clés SteveSkis…) ne sont pas des textes.
	test("DEC-193 : Marcel est le grand-père, plus aucun « Steve » ni « Émile » affiché", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local all: { { path: string, text: string } } = {}
		collect(Strings, "Strings", all)
		True(#all > 1000, "textes lus")
		for _, entry in all do
			for _, word in { "Steve", "STEVE", "Émile" } do
				True(string.find(entry.text, word, 1, true) == nil, `{entry.path} : « {word} »`)
			end
			local said = string.match(entry.text, "^Marcel ?: (.*)$")
			if said then
				True(string.find(said, "Marcel", 1, true) == nil, `{entry.path} : Marcel se nomme lui-même`)
				True(string.find(said, "on grand-père", 1, true) == nil, `{entry.path} : Marcel parle d'un autre grand-père`)
			end
		end
	end)

	test("longueurs : bulles, messages, buts, journal, lieux, bannière, bouton", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local S = Strings.Story
		local function atMost(text: any, max: number, label: string)
			True(typeof(text) == "string", `{label} : texte`)
			if typeof(text) == "string" then
				local n = length(text)
				True(n <= max, `{label} : {n} caractères (≤ {max})`)
			end
		end
		-- Bulles de Marcel (« Marcel : » ajouté par Story.Marcel.Prefix).
		local bubbles: { { path: string, text: string } } = {}
		for _, key in { "TBarOpen", "Facade", "Rental", "LeaHired", "CafeCrepes", "CafeCounter", "Flag", "Groomer" } do
			table.insert(bubbles, { path = `Marcel.{key}`, text = S.Marcel[key] })
		end
		collect(S.Marcel.Idle, "Marcel.Idle", bubbles)
		collect(S.Marcel.StoneHints, "Marcel.StoneHints", bubbles)
		table.insert(bubbles, { path = "Ch01.Star1", text = S.Ch01.Star1 })
		table.insert(bubbles, { path = "Ch01.Queue", text = S.Ch01.Queue })
		for _, entry in bubbles do
			atMost(Strings.Fill(S.Marcel.Prefix, { line = entry.text }), MESSAGE_MAX, entry.path)
		end
		-- Boîtes de dialogue et répliques de mission (2 lignes, chacune un message).
		local said: { { path: string, text: string } } = {}
		collect(S.Ch01.Notebook, "Ch01.Notebook", said)
		collect(S.Ch01.FlakePage, "Ch01.FlakePage", said)
		collect(S.Ch01.AfterGlow, "Ch01.AfterGlow", said)
		collect(S.Ch02.MS.Open, "Ch02.MS.Open", said)
		collect(S.Ch02.MS.Done, "Ch02.MS.Done", said)
		collect(S.Ch02.FirminAlready, "Ch02.FirminAlready", said)
		for _, entry in said do
			atMost(entry.text, MESSAGE_MAX, entry.path)
		end
		atMost(`{S.Ch01.End}. {S.Ch01.EndCh2Started}`, MESSAGE_MAX, "message de fin du chapitre 1")
		-- Buts (ligne du HUD) et textes de journal.
		for _, mission in { "M1", "M2", "M3", "MS" } do
			atMost(S.Ch01[mission].Goal, GOAL_MAX, `Ch01.{mission}.Goal`)
		end
		atMost(S.Ch02.MS.Goal, GOAL_MAX, "Ch02.MS.Goal")
		for _, mission in { "M1", "M2", "M3" } do
			atMost(S.Ch01[mission].JournalBefore, JOURNAL_MAX, `Ch01.{mission}.JournalBefore`)
			atMost(S.Ch01[mission].JournalAfter, JOURNAL_MAX, `Ch01.{mission}.JournalAfter`)
		end
		atMost(S.Ch02.MS.Before, JOURNAL_MAX, "Ch02.MS.Before")
		atMost(S.Ch02.MS.After, JOURNAL_MAX, "Ch02.MS.After")
		atMost(S.JournalPages.Slope.Text, JOURNAL_MAX, "page « La piste »")
		for mission, text in S.Find.Place.Ch01 do
			atMost(text, PLACE_MAX, `Find.Place.Ch01.{mission}`)
		end
		atMost(S.Ch01.ResortReopens, BANNER_MAX, "Ch01.ResortReopens")
		atMost(S.Ch02.MS.Goto, BUTTON_MAX, "Ch02.MS.Goto")
	end)
end
