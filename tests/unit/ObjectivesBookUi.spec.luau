--!strict
-- ObjectivesBookUi.spec : règles PURES d'affichage du menu Objectifs en chapitres et de Ma station (UI/ObjectivesBookUiRules,
-- maquettes « carnet cartoon » validées le 2026-12-17) : vue du chapitre, « Nouveau ! », « Y aller » (une seule
-- prochaine étape, jamais « il te manque »), ligne du HUD, quêtes du jour sans montant inventé, chiffres un par un,
-- messages de la réclamation, aides, téléphone, textes (longueurs, couverture de la Config). Propriétaire : ui-ux
-- (relecture lead-luau-developer).
-- Style de la planche « UI Style Sheet » (2026-12-17) : jauge segmentée, bouton de la récompense (gris à cadenas / vert
-- / « Patiente… »), libellés des boutons en majuscules écrites.
-- Écrite le 2026-12-17 ; exécutée hors de Studio le même jour avec un faux arbre Roblox (modules purs seulement :
-- 23 réussis, 0 échoué), jamais encore dans Studio. À lancer dans Studio :
-- require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local ObjectivesBook = require(Shared:WaitForChild("Config"):WaitForChild("ObjectivesBook"))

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
		warn(
			`[ObjectivesBookUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

local function set(list: { string }): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, id in list do
		result[id] = true
	end
	return result
end

local function words(text: string): number
	local count = 0
	for _ in string.gmatch(text, "%S+") do
		count += 1
	end
	return count
end

return function(test: TestKit.TestFn)
	local R = clientModule("ObjectivesBookUiRules")
	local Strings = clientModule("Strings")
	if R == nil or Strings == nil then
		return
	end
	local OB = Strings.ObjectivesBook
	local C1 = ObjectivesBook.Chapters[1].objectives

	test("actif seulement quand l'attribut vaut vrai", function()
		True(R.Active(true))
		Equal(R.Active(nil), false)
		Equal(R.Active("true"), false)
		Equal(R.Active(1), false)
	end)

	test("chapitre 1 au départ : 1re ligne en cours, les autres « ? » sans texte", function()
		local view = R.Chapter({}, {}, nil)
		Equal(view.index, 1)
		Equal(view.over, "Chapitre 1 · " .. OB.Chapters.C1.Name)
		Equal(view.title, OB.Chapters.C1.Title)
		Equal(#view.lines, #C1)
		Equal(view.lines[1].state, "Now")
		Equal(view.lines[1].id, C1[1])
		for index = 2, #view.lines do
			Equal(view.lines[index].state, "Hidden")
			Equal(view.lines[index].text, "", "ligne future sans texte")
			Equal(view.lines[index].reward, "", "ligne future sans prime")
		end
		Equal(view.finished, false)
		Equal(view.claimable, false)
		Nil(view.teaser)
	end)

	test("ligne faite puis ligne suivante en cours, prime en billet (€ de la Config)", function()
		local loop = R.Chapter({}, set({ C1[1] }), nil)
		Equal(loop.lines[1].state, "Done")
		Equal(loop.lines[2].state, "Now")
		Equal(loop.lines[2].reward, "", "boucle du début : objectif sans prime propre")
		local C2 = ObjectivesBook.Chapters[2].objectives
		local view = R.Chapter({ [1] = true }, set({ C2[1] }), nil)
		local spec: any = EconomyRules.GetObjective(C2[2])
		Equal(view.lines[2].reward, Format.Money(spec.reward))
		True(string.find(view.lines[2].reward, "$", 1, true) == nil, "jamais de « $ »")
	end)

	test("chapitre fini : RÉCLAMER, titre de fin, chapitre 2 en « ? »", function()
		local view = R.Chapter({}, set(C1), nil)
		True(view.finished)
		True(view.claimable)
		Equal(view.title, OB.Chapters.C1.Done)
		Equal(view.teaser, "Chapitre 2 · ? — Il s'ouvrira quand tu auras réclamé")
		Equal(R.HudText(view), OB.Hud.ClaimChapter)
	end)

	test("chapitre 1 réclamé : on ne voit que le chapitre 2", function()
		local view = R.Chapter({ [1] = true }, set(C1), nil)
		Equal(view.index, 2)
		True(string.find(view.over, "Chapitre 2", 1, true) ~= nil)
		Equal(#view.lines, #ObjectivesBook.Chapters[2].objectives)
	end)

	test("tous les chapitres réclamés : rien à faire, pas de ligne au HUD", function()
		local claimed: { [number]: boolean } = {}
		for index = 1, #ObjectivesBook.Chapters do
			claimed[index] = true
		end
		local view = R.Chapter(claimed, {}, nil)
		True(view.allDone)
		Nil(view.index)
		Nil(R.HudText(view))
	end)

	test("« Y aller » : seulement après le délai, une prochaine étape, bouton si une plaque est visée", function()
		local loop = R.Chapter({}, {}, { nudge = true })
		Equal(loop.lines[1].canGo, false, "boucle du début : texte seul, aucune plaque")
		local before = R.Chapter({ [1] = true }, {}, { nudge = false })
		Nil(before.lines[1].nextText)
		Equal(before.lines[1].canGo, false)
		local after = R.Chapter({ [1] = true }, {}, { nudge = true })
		True(after.lines[1].nextText ~= nil)
		True(string.find(after.lines[1].nextText :: string, "Prochaine étape : ", 1, true) == 1)
		Equal(after.lines[1].canGo, #R.GoPads(after.lines[1].id) > 0, "bouton si une plaque est visée")
		-- Les lignes cachées n'ont jamais d'étape.
		Nil(after.lines[2].nextText)
		-- Objectif sans endroit (étoile) : texte seul.
		local chapter2 = R.Chapter({ [1] = true }, set(C1), { nudge = true })
		for _, line in chapter2.lines do
			if line.state == "Now" and #R.GoPads(line.id) == 0 then
				Equal(line.canGo, false)
			end
		end
	end)

	test("prochaines étapes : 8 mots au plus, jamais « il te manque » ni montant", function()
		for _, chapter in ObjectivesBook.Chapters do
			for _, id in chapter.objectives do
				local step = OB.Next[id]
				True(typeof(step) == "string", `étape de {id}`)
				True(words(step) <= 8, `{id} : {words(step)} mots`)
				True(string.find(string.lower(step), "manque", 1, true) == nil, `{id} : pas de « il te manque »`)
				True(string.find(step, "€", 1, true) == nil, `{id} : pas de montant`)
			end
		end
	end)

	test("textes : chaque objectif et chaque chapitre de la Config a son texte court", function()
		for _, chapter in ObjectivesBook.Chapters do
			local entry = OB.Chapters[chapter.key]
			True(typeof(entry) == "table", `chapitre {chapter.key}`)
			True((utf8.len(entry.Title) or 99) <= 32, `titre {chapter.key}`)
			for _, id in chapter.objectives do
				local line = OB.Lines[id]
				True(typeof(line) == "string", `ligne {id}`)
				True((utf8.len(line) or 99) <= 34, `ligne {id} trop longue`)
			end
		end
	end)

	test("plaques de « Y aller » : toutes ont un nom connu", function()
		local names = Strings.Refonte.Pads.Names
		for _, chapter in ObjectivesBook.Chapters do
			for _, id in chapter.objectives do
				for _, padId in R.GoPads(id) do
					True(typeof(names[padId]) == "string", `{id} -> {padId}`)
				end
			end
		end
	end)

	test("« Nouveau ! » : seulement la ligne arrivée pendant la partie", function()
		local empty: { [string]: boolean } = {}
		local notReady = R.Arrived(empty, "TraceSlope", "OpenStation", false)
		Nil(notReady.OpenStation, "avant le chargement : rien de nouveau")
		local first = R.Arrived(empty, nil, "TraceSlope", true)
		Nil(first.TraceSlope, "ligne en cours au chargement : pas nouvelle")
		local arrived = R.Arrived(empty, C1[1], C1[2], true)
		True(arrived[C1[2]])
		Nil(empty[C1[2]], "ensemble d'origine intact")
		local view = R.Chapter({}, set({ C1[1] }), { unseen = arrived })
		True(view.lines[2].isNew)
		Equal(view.lines[1].isNew, false, "une ligne faite n'est jamais « Nouveau ! »")
	end)

	test("HUD : « Objectif : » + texte de la ligne en cours", function()
		local view = R.Chapter({}, {}, nil)
		Equal(R.HudText(view), "Objectif : " .. OB.Lines[C1[1]])
	end)

	test("chiffres un par un : €/s toujours, puis skieurs/min, puis total", function()
		local values: any = { skiersWelcomed = 0, incomePerMinute = 120, multFactor = nil, arrivalsPerMinute = 3.45 }
		local rows = R.Stats(values, nil)
		Equal(#rows, 3)
		Equal(rows[1].key, "Income")
		True(rows[1].shown)
		True(string.find(rows[1].value, "/s", 1, true) ~= nil)
		Equal(rows[2].shown, false)
		Equal(rows[2].value, "?")
		Equal(rows[3].shown, false)
		values.skiersWelcomed = ObjectivesBook.PerMinuteAfterSkiers
		rows = R.Stats(values, nil)
		True(rows[2].shown)
		Equal(rows[2].value, "3,5")
		Equal(rows[3].shown, false)
		values.skiersWelcomed = ObjectivesBook.TotalAfterSkiers
		rows = R.Stats(values, { Total = true })
		True(rows[3].shown)
		True(rows[3].isNew)
		Equal(rows[2].isNew, false)
	end)

	test("chiffres arrivés : rien à la 1re lecture, puis la ligne révélée", function()
		local none = R.StatsArrived(nil, 500, {})
		Nil(none.PerMinute)
		Nil(none.Total)
		local one = R.StatsArrived(0, ObjectivesBook.PerMinuteAfterSkiers, {})
		True(one.PerMinute)
		Nil(one.Total)
		local both = R.StatsArrived(0, ObjectivesBook.TotalAfterSkiers, {})
		True(both.PerMinute)
		True(both.Total)
	end)

	test(
		"boucle du début : €/s cachés tant que Léa n'encaisse pas seule ; après le chapitre 1, rien d'impossible",
		function()
			local rows = R.Stats({ skiersWelcomed = 5, incomePerMinute = nil, loop = true }, nil)
			Equal(rows[1].shown, false)
			rows = R.Stats({ skiersWelcomed = 5, incomePerMinute = 300, loop = true }, nil)
			True(rows[1].shown)
			local soon = R.Soon()
			Equal(#soon.lines, 0)
			Nil(R.HudText(soon))
			Equal(R.ClaimLook(soon, false), "Hidden")
			Equal(R.Daily(nil, true).emptyText, OB.Daily.LockedLoop)
		end
	)

	test("décimales à la française", function()
		Equal(R.Decimal(3.45), "3,5")
		Equal(R.Decimal(2), "2")
		Equal(R.Decimal(0), "0")
		Equal(R.Decimal(nil), "0")
		Equal(R.Decimal(0 / 0), "0")
	end)

	test("quêtes du jour : fermées -> phrase d'attente ; ouvertes -> compte et récompense sans montant", function()
		local closed = R.Daily(nil)
		Equal(closed.open, false)
		True(string.find(closed.emptyText :: string, "min", 1, true) ~= nil)
		local reward = { minutes = 0, xpShare = 0.1, shards = 0, chest = nil, boost = nil, boostCount = 0 }
		local chestReward = { minutes = 0, xpShare = 0.1, shards = 0, chest = "Pine", boost = nil, boostCount = 0 }
		local vm = {
			open = true,
			daily = {
				{
					id = "QJ01",
					titleKey = "Quests.QJ01",
					progress = 12,
					goal = 20,
					done = false,
					claimed = false,
					reward = reward,
				},
				{
					id = "QJ02",
					titleKey = "Quests.QJ02",
					progress = 5,
					goal = 5,
					done = true,
					claimed = false,
					reward = reward,
				},
				{
					id = "QJ03",
					titleKey = "Quests.QJ03",
					progress = 3,
					goal = 3,
					done = true,
					claimed = true,
					reward = chestReward,
				},
			},
		}
		local view = R.Daily(vm)
		True(view.open)
		Equal(#view.rows, 3)
		Equal(view.rows[1].count, "12 / 20")
		Equal(view.rows[1].state, "Progress")
		Equal(view.rows[2].state, "Ready")
		Equal(view.rows[3].state, "Claimed")
		Equal(view.rows[1].reward, OB.Daily.Reward)
		Equal(view.rows[3].reward, OB.Daily.RewardChest)
		for _, row in view.rows do
			True(string.find(row.reward, "€", 1, true) == nil, "aucun montant inventé côté client")
		end
	end)

	test("réclamation : montant du serveur, coffre, refus lisibles", function()
		local text, kind =
			R.ClaimMessage({ action = "ChapterCollect", ok = true, chapter = 1, cents = 240, chest = "Pine" })
		Equal(kind, "Success")
		True(string.find(text, Format.Money(240), 1, true) ~= nil)
		True(string.find(text, OB.ChestOne, 1, true) ~= nil)
		local many = R.ClaimMessage({ action = "ChapterCollect", ok = true, chapter = 2, cents = 10, chests = 2 })
		True(string.find(many, "2 coffres", 1, true) ~= nil)
		local full, errorKind = R.ClaimMessage({ action = "ChapterCollect", ok = false, error = "Full", chapter = 1 })
		Equal(errorKind, "Error")
		Equal(full, OB.ClaimErrors.Full)
		Equal(R.ClaimMessage({ ok = false, error = "Weird" }), OB.ClaimErrors.Default)
		Equal(R.ClaimMessage(nil), OB.ClaimErrors.Default)
	end)

	test("aides : Réclamer ou Y aller sur Objectifs, ni l'un ni l'autre sur Ma station", function()
		local function has(hints: { any }, text: string): boolean
			for _, hint in hints do
				if hint.text == text then
					return true
				end
			end
			return false
		end
		True(has(R.Hints("Objectives", true, true), OB.Hints.Claim))
		Equal(has(R.Hints("Objectives", true, true), OB.Hints.Go), false, "un seul bouton principal")
		True(has(R.Hints("Objectives", false, true), OB.Hints.Go))
		Equal(has(R.Hints("Station", true, true), OB.Hints.Claim), false)
		True(has(R.Hints("Station", false, false), OB.Hints.Close))
	end)

	test("téléphone : une page à la fois sur un petit écran tactile seulement", function()
		True(R.Compact("Touch", Vector2.new(780, 360)))
		Equal(R.Compact("Touch", Vector2.new(1024, 768)), false)
		Equal(R.Compact("Gamepad", Vector2.new(780, 360)), false)
		Equal(R.Compact("Touch", nil), false)
	end)

	test("onglets L1 / R1 en boucle", function()
		Equal(R.NextTab("Objectives", 1), "Station")
		Equal(R.NextTab("Station", 1), "Objectives")
		Equal(R.NextTab("Objectives", -1), "Station")
	end)

	-- Planche « UI Style Sheet » validée le 2026-12-17.
	test("jauge segmentée : traits montrés seulement sous le remplissage", function()
		Equal(R.GaugeLit(0, 10), 0, "jauge vide : aucun trait")
		Equal(R.GaugeLit(0.05, 10), 0)
		Equal(R.GaugeLit(0.1, 10), 1)
		Equal(R.GaugeLit(0.5, 10), 5, "moitié : 5 traits")
		Equal(R.GaugeLit(0.99, 10), 9)
		Equal(R.GaugeLit(1, 10), 9, "pleine : les 9 traits entre 10 cases")
		Equal(R.GaugeLit(3, 10), 9, "au-delà de 1 : borné")
		Equal(R.GaugeLit(-1, 10), 0)
		Equal(R.GaugeLit(0 / 0, 10), 0, "NaN : rien")
		Equal(R.GaugeLit(math.huge, 10), 0, "infini : rien")
		Equal(R.GaugeLit("0.5", 10), 0, "pas un nombre : rien")
		Equal(R.GaugeLit(0.5, 1), 0, "une seule case : aucun trait")
	end)

	test("bouton de la récompense : gris à cadenas, puis vert, puis « Patiente… »", function()
		Equal(R.ClaimLook(nil, false), "Hidden")
		local start = R.Chapter({}, {}, nil)
		Equal(R.ClaimLook(start, false), "Locked", "chapitre pas fini : gris + cadenas")
		Equal(R.ClaimLook(start, true), "Locked", "jamais « Patiente… » sur un chapitre pas fini")
		local done: { [string]: boolean } = {}
		for _, id in C1 do
			done[id] = true
		end
		local finished = R.Chapter({}, done, nil)
		True(finished.claimable)
		Equal(R.ClaimLook(finished, false), "Ready")
		Equal(R.ClaimLook(finished, true), "Pending")
		local claimedAll: { [number]: boolean } = {}
		for index = 1, #ObjectivesBook.Chapters do
			claimedAll[index] = true
		end
		Equal(R.ClaimLook(R.Chapter(claimedAll, done, nil), false), "Hidden", "tout réclamé : plus de bouton")
	end)

	test("libellés des boutons brillants : majuscules écrites (é compris), courts", function()
		for key, label in OB.Buttons do
			True(typeof(label) == "string" and label ~= "", `bouton {key} vide`)
			Equal(string.find(label, "%l"), nil, `bouton {key} : pas de minuscule ASCII`)
			True(string.find(label, "é", 1, true) == nil, `bouton {key} : « é » minuscule`)
			True(utf8.len(label) ~= nil and (utf8.len(label) :: number) <= 12, `bouton {key} trop long`)
		end
		Equal(OB.Buttons.Claim, "RÉCLAMER")
	end)
end
