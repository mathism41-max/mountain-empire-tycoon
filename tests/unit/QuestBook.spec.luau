--!strict
-- QuestBook.spec : règles pures de la carte des 6 heures côté interface (ui-ux, 2026-12-11) : page « Du jour » du journal
-- branchée sur QuestController (UI/DailyQuestsRules : FromViewModel, RewardText, TitleKey, JournalTab, BackTab), bandeau
-- des soirs (UI/EveningBadgeRules) et ligne « Fête offerte à l'ouverture du carnet » (UI/DailyGiftRules.NotebookNote).
-- Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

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
		warn(`[QuestBook.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local WORDS = {
	Shards = "{n} éclats",
	Xp = "+{n} % d'XP",
	Minutes = "{n} min de recettes",
	Boosts = { Party = "Fête ×2", Speed = "Vitesse ×2" },
	BoostMany = "{name} · {n} fois",
	Sep = " · ",
}
local CHESTS = { Pine = "Coffre en pin", Alpine = "Coffre alpin" }

return function(test: TestKit.TestFn)
	local Q = clientModule("DailyQuestsRules")
	local E = clientModule("EveningBadgeRules")
	local G = clientModule("DailyGiftRules")
	if Q == nil or E == nil or G == nil then
		return
	end

	test("récompense : coffre, éclats, XP dans cet ordre", function()
		local text = Q.RewardText(
			{ minutes = 0, xpShare = 0.1, shards = 25, chest = "Pine", boost = nil, boostCount = 0 },
			WORDS,
			CHESTS
		)
		Equal(text, "Coffre en pin · 25 éclats · +10 % d'XP")
	end)

	test("récompense : boost de repli (coffres éteints), minutes de la semaine", function()
		Equal(
			Q.RewardText({ minutes = 0, xpShare = 0, shards = 0, boost = "Party", boostCount = 1 }, WORDS, CHESTS),
			"Fête ×2"
		)
		Equal(
			Q.RewardText({ minutes = 30, xpShare = 0.05, shards = 0, boost = "Speed", boostCount = 2 }, WORDS, CHESTS),
			"Vitesse ×2 · 2 fois · 30 min de recettes · +5 % d'XP"
		)
	end)

	test("récompense illisible ou vide : nil", function()
		Nil(Q.RewardText(nil, WORDS, CHESTS))
		Nil(Q.RewardText({ minutes = 0, xpShare = 0, shards = 0, boostCount = 0 }, WORDS, CHESTS))
		Nil(Q.RewardText({ chest = "Inconnu", xpShare = 0 / 0 }, WORDS, CHESTS))
	end)

	test("clé de titre courte", function()
		Equal(Q.TitleKey("Quests.QJ01", "QJ01"), "QJ01")
		Equal(Q.TitleKey("QJ02", "QJ02"), "QJ02")
		Equal(Q.TitleKey(nil, "QJ03"), "QJ03")
	end)

	test("modèle : tableau fermé -> page vide qui dit quand les quêtes arrivent", function()
		local model = Q.FromViewModel({ open = false, daily = {}, weekly = {} }, WORDS, CHESTS, "Bientôt")
		Equal(#model.daily, 0)
		Equal(model.emptyText, "Bientôt")
		Equal(Q.FromViewModel(nil, WORDS, CHESTS, "Bientôt").emptyText, "Bientôt")
	end)

	test("modèle : quêtes du jour seulement, titre court, récompense écrite, état gardé", function()
		local vm = {
			open = true,
			resetsAt = 1000,
			daily = {
				{
					id = "QJ01",
					titleKey = "Quests.QJ01",
					progress = 150,
					goal = 150,
					done = true,
					claimed = false,
					reward = { minutes = 0, xpShare = 0.1, shards = 10, boostCount = 0 },
				},
				{
					id = "QJ20",
					titleKey = "Quests.QJ20",
					progress = 400,
					goal = 1000,
					done = false,
					claimed = false,
					reward = { minutes = 0, xpShare = 0.2, shards = 0, chest = "Alpine", boostCount = 0 },
				},
			},
			weekly = { { id = "QH01", titleKey = "Quests.QH01", progress = 1, goal = 2, reward = {} } },
		}
		local model = Q.FromViewModel(vm, WORDS, CHESTS, "Bientôt")
		Equal(#model.daily, 2, "la semaine n'est pas sur cette page")
		Equal(model.resetsAt, 1000)
		Nil(model.emptyText)
		Equal(model.daily[1].titleKey, "QJ01")
		Equal(model.daily[1].rewardText, "10 éclats · +10 % d'XP")
		True(model.daily[1].done and not model.daily[1].claimed)
		Equal(model.daily[2].rewardText, "Coffre alpin · +20 % d'XP")
		True(Q.IsMoney(model.daily[2].titleKey), "QJ20 : montant en centimes")
		Equal(Q.ReadyCount(Q.Sanitize(model.daily)), 1)
	end)

	test("intercalaires du journal : « Du jour » en dernier, on tourne aux deux bouts", function()
		local target, daily = Q.JournalTab(4, 3, true)
		Equal(target, 4)
		True(daily, "4e = Du jour")
		target, daily = Q.JournalTab(0, 3, true) -- L1 depuis Histoire
		Equal(target, 4)
		True(daily)
		target, daily = Q.JournalTab(5, 3, true) -- R1 depuis Du jour (géré par la page, mais la règle tourne)
		Equal(target, 1)
		True(not daily)
		target, daily = Q.JournalTab(0, 3, false) -- quêtes éteintes : 3 pages
		Equal(target, 3)
		True(not daily)
		target, daily = Q.JournalTab(4, 3, false)
		Equal(target, 1)
		True(not daily)
	end)

	test("retour de « Du jour » : L1 -> dernière page, R1 ou clic -> Histoire", function()
		Equal(Q.BackTab(-1, 3), 3)
		Equal(Q.BackTab(1, 3), 1)
		Equal(Q.BackTab(nil, 3), 1)
	end)

	test("soir : état, fin passée, sans fin connue", function()
		Nil(E.State(nil, 0, 100))
		Nil(E.State("", 0, 100))
		Nil(E.State("Rouge", 200, 100))
		local s = E.State("Purple", 281, 100)
		Equal(s.kind, "Purple")
		Equal(s.remaining, 181)
		Nil(E.State("Orange", 100, 100), "fin atteinte : plus de bandeau")
		local unknown = E.State("Orange", 0, 100)
		Equal(unknown.kind, "Orange")
		Nil(unknown.remaining)
	end)

	test("soir : minuteur et nombres à la française", function()
		Equal(E.Clock(181), "3:01")
		Equal(E.Clock(9), "0:09")
		Equal(E.Clock(-5), "0:00")
		Equal(E.Decimal(1.5), "1,5")
		Equal(E.Decimal(2), "2")
		Equal(E.Decimal(25), "25")
	end)

	test("soir : lignes des bonus (§6.8), bonus nuls omis", function()
		local words = { Spend = "Clients +{n} %", Tip = "Pourboires ×{n}", Luck = "Chance des coffres +{n} %" }
		local lines = E.Lines({ LuckPct = 75, SpendPct = 20, TipMult = 2 }, words)
		Equal(#lines, 2)
		Equal(lines[1], "Clients +20 % · Pourboires ×2")
		Equal(lines[2], "Chance des coffres +75 %")
		lines = E.Lines({ LuckPct = 0, SpendPct = 10, TipMult = 1 }, words)
		Equal(#lines, 1)
		Equal(lines[1], "Clients +10 %")
		Equal(#E.Lines(nil, words), 0)
	end)

	test("soir : message seulement au début d'un soir violet", function()
		True(E.ShouldToastStart(nil, "Purple"))
		True(E.ShouldToastStart("Orange", "Purple"))
		True(not E.ShouldToastStart("Purple", "Purple"))
		True(not E.ShouldToastStart(nil, "Orange"))
		True(not E.ShouldToastStart("Purple", nil))
	end)

	test("cadeau : ligne « Fête offerte à l'ouverture du carnet » jusqu'à l'achat du carnet", function()
		True(G.NotebookNote(true, true, "Awakening", false), "avant le carnet")
		True(not G.NotebookNote(true, true, "FreeBuild", false), "carnet acheté")
		True(not G.NotebookNote(true, true, "FreeBuild", true), "carnet acheté, même après la réponse")
		True(not G.NotebookNote(false, true, "Awakening", false), "interrupteur éteint")
		True(not G.NotebookNote(true, false, "Awakening", false), "jour 1 sans Fête à l'ouverture")
		True(not G.NotebookNote(true, true, nil, false), "phase inconnue")
		True(G.NotebookNote(false, false, nil, true), "la réponse du serveur fait foi")
		Equal(G.PartyAtNotebook({ party = 0, partyAtNotebook = 300 }), 300)
		Nil(G.PartyAtNotebook({ party = 1, partyNow = 300 }))
		Nil(G.PartyAtNotebook(nil))
	end)
end
