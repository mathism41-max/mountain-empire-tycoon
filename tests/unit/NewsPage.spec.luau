--!strict
-- NewsPage.spec : page « Nouveautés » (docs/ui/DEMARRAGE.md §8 ; décision du créateur du 2026-12-10) : UI/NewsRules (sections, L1 / R1 en boucle, lignes « Nouveau » la plus récente d'abord, annonces « Bientôt » qui disparaissent quand leur fonction sort, secrets) ; UI/BootConfig (9 annonces, 6 secrets) ; Strings.News et Strings.Boot (textes inchangés, parité français / anglais, aucune date, aucun Robux, rien de la bible §12). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function uiFolder(): Instance?
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	if mapped then
		return mapped
	end
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	return if client then client:FindFirstChild("UI") else nil
end

local function clientModule(name: string): any
	local folder = uiFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[NewsPage.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function length(text: string): number
	return utf8.len(text) or #text
end

local function keysOf(t: { [string]: any }): { [string]: boolean }
	local keys = {}
	for key in t do
		keys[key] = true
	end
	return keys
end

return function(test: TestKit.TestFn)
	local R = clientModule("NewsRules")
	local Config = clientModule("BootConfig")
	local Strings = clientModule("Strings")
	if R == nil or Config == nil or Strings == nil then
		return
	end

	local function content(): any
		return { newsId = Config.NewsId, news = Strings.Boot.News, teasers = Config.Teasers, secrets = Config.Secrets }
	end

	test("sections : trois onglets, L1 / R1 en boucle", function()
		Equal(#R.Sections, 3)
		Equal(R.Sections[1], "New", "« Nouveau » d'abord")
		Equal(R.Sections[2], "Soon")
		Equal(R.Sections[3], "Secrets")
		Equal(R.Cycle(1, 1, 3), 2)
		Equal(R.Cycle(3, 1, 3), 1, "R1 sur la dernière : retour à la première")
		Equal(R.Cycle(1, -1, 3), 3, "L1 sur la première : la dernière")
		Equal(R.Cycle(2, 0, 3), 2)
		Equal(R.Cycle(0 / 0, 1, 3), 2, "index absurde : traité comme 1")
		Equal(R.Cycle(1, 1, 0), 1, "aucune section : 1")
		Equal(R.IndexOf("Secrets"), 3)
		Equal(R.IndexOf("Inconnue"), 1, "section inconnue : « Nouveau »")
	end)

	test("contenu : les 9 annonces et les 6 secrets, identifiants et familles", function()
		Equal(#Config.Teasers, 9, "9 annonces « Bientôt » (B01 à B09)")
		Equal(#Config.Secrets, 6, "6 secrets (S01 à S06)")
		for index, def in Config.Teasers do
			Equal(def.id, string.format("B%02d", index))
			Equal(def.kind, "Teaser")
		end
		for index, def in Config.Secrets do
			Equal(def.id, string.format("S%02d", index))
			Equal(def.kind, "Secret")
		end
	end)

	test("« Nouveau » : la version courante d'abord, puis les plus récentes", function()
		local ids = R.NewsIds({ News1 = "a", News3 = "c", News2 = "b", Vide = "" }, "News2")
		Equal(#ids, 3, "ligne vide ignorée")
		Equal(ids[1], "News2", "version courante en tête")
		Equal(ids[2], "News3")
		Equal(ids[3], "News1")
		local entries = R.Entries("New", content(), {})
		True(#entries >= 1, "au moins la ligne de cette version")
		Equal(entries[1].id, Config.NewsId)
		Equal(entries[1].kind, "News")
	end)

	test("« Bientôt » : une annonce disparaît quand sa fonction sort (B09 et les classements)", function()
		local all = R.Entries("Soon", content(), {})
		Equal(#all, 9, "tous les drapeaux éteints : 9 annonces")
		local withBoards = R.Entries("Soon", content(), { Leaderboards = true })
		Equal(#withBoards, 8, "classements sortis : 8 annonces")
		for _, entry in withBoards do
			True(entry.id ~= "B09", "B09 (classements) retirée")
			Equal(entry.kind, "Teaser")
		end
		local released = R.Entries(
			"Soon",
			content(),
			{ Leaderboards = true, Races = true, Companions = true, Evenings = true, Snowballs = true }
		)
		Equal(#released, 4, "5 fonctions sorties : restent B01, B02, B05, B06")
		local defs = { { id = "X", kind = "Teaser", requires = "Quests" } }
		Equal(#R.Soon(defs, {}), 0, "`requires` éteint : annonce cachée")
		Equal(#R.Soon(defs, { Quests = true }), 1)
	end)

	test("« Secrets de la vallée » : les 6 indices, toujours là", function()
		local entries = R.Entries("Secrets", content(), { Leaderboards = true })
		Equal(#entries, 6)
		for _, entry in entries do
			Equal(entry.kind, "Secret")
		end
		Equal(#R.Entries("Inconnue" :: any, content(), {}), 0, "section inconnue : rien")
	end)

	test("textes : inchangés et lisibles, français et anglais, ni date ni Robux ni bible §12", function()
		for _, list in { Config.Teasers, Config.Secrets } do
			for _, def in list do
				local fr = Strings.Boot.Tips[def.id]
				local en = Strings.Boot.English.Tips[def.id]
				True(typeof(fr) == "string" and fr ~= "", `texte français {def.id}`)
				True(typeof(en) == "string" and en ~= "", `texte anglais {def.id}`)
				if typeof(fr) == "string" then
					True(length(fr) <= 90, `{def.id} : {length(fr)} caractères ≤ 90`)
					local lower = string.lower(fr)
					for _, banned in { "lueur", "grotte", "cristal", "robux", "décembre", "janvier", "2027" } do
						True(string.find(lower, banned, 1, true) == nil, `{def.id} sans « {banned} »`)
					end
				end
			end
		end
	end)

	test("cadre de la page : parité français / anglais de Strings.News", function()
		local fr = Strings.News
		local en = Strings.News.English
		for _, section in { "Tabs", "Intro", "Stamps", "Empty", "Hints", "SettingsRow" } do
			local frKeys = keysOf(fr[section])
			local enKeys = keysOf(en[section])
			for key in frKeys do
				True(enKeys[key] == true, `anglais : {section}.{key}`)
			end
			for key in enKeys do
				True(frKeys[key] == true, `français : {section}.{key}`)
			end
		end
		for _, name in R.Sections do
			True(typeof(fr.Tabs[name]) == "string", `onglet {name}`)
			True(typeof(fr.Intro[name]) == "string", `phrase d'entrée {name}`)
			True(typeof(fr.Empty[name]) == "string", `état vide {name}`)
		end
		for _, kind in { "News", "Teaser", "Secret" } do
			True(typeof(fr.Stamps[kind]) == "string", `tampon {kind}`)
		end
		True(length(fr.Tabs.Secrets) <= 24, "onglet « Secrets de la vallée » tient dans sa flèche")
		True(
			typeof(fr.SettingsRow.label) == "string" and typeof(fr.SettingsRow.help) == "string",
			"ligne des Paramètres"
		)
	end)

	test("invite au sol : « Il te manque … » paramétrée, français et anglais", function()
		local P = Strings.PadPrompt
		Equal(Strings.Fill(P.Missing, { amount = "16 €" }), "Il te manque 16 €")
		True(string.find(P.English.Missing, "{amount}", 1, true) ~= nil, "anglais paramétré")
	end)
	test("quêtes et coffres : réserve pleine, coffres perdus, coffres éteints (textes, 2026-12-10)", function()
		Equal(Strings.QuestCollectError("Full"), "Ta réserve de coffres est pleine : ouvre-en quelques-uns !")
		True(Strings.QuestCollectError("Unavailable") ~= "", "autres refus : texte commun")
		Equal(Strings.QuestChestsLost(nil), nil, "champ absent : rien")
		Equal(Strings.QuestChestsLost(0), nil, "aucun coffre perdu : rien")
		Equal(Strings.QuestChestsLost(0 / 0), nil, "valeur absurde : rien")
		Equal(Strings.QuestChestsLost(1), "1 coffre perdu : réserve pleine")
		Equal(Strings.QuestChestsLost(3), "3 coffres perdus : réserve pleine")
		True(typeof(Strings.QuestNotes.English.Errors.Full) == "string", "anglais : réserve pleine")
		Equal(Strings.Odds.Off, "Les coffres arrivent bientôt.")
		True(typeof(Strings.Odds.English.Off) == "string", "anglais : coffres bientôt")
	end)
end
