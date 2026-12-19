--!strict
-- PlanUnlockPage.spec : page « Nouveau plan d'Émile » (DEC-098, docs/ui/CONSTRUIRE_MODELES.md §2.6 ; narration CARNET_PLANS_EMILE §1 et §2.2) : vue de la page (titre, nom, note, annonce, image, réplique de Marcel des plans 4 à 10), file sans doublon, minutage (3 s à l'écran, ≤ 8 s DEC-043, mode calme sans glissade), réplique abandonnée après 2 min, longueurs des textes. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Teste les règles PURES (UI/PlanPageRules) : l'affichage (UI/PlanUnlockPage) se vérifie en Play (spec §8).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "PlanUnlockPage.spec" à EXPECTED_SPECS par le Lead).

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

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
		warn(
			`[PlanUnlockPage.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

-- Mots d'une phrase (jetons qui contiennent au moins une lettre : « ! » et « : » ne comptent pas).
local function words(text: string): number
	local count = 0
	for token in string.gmatch(text, "%S+") do
		if string.find(token, "[%a\128-\255]") then
			count += 1
		end
	end
	return count
end

return function(test: TestKit.TestFn)
	test("vue de la page : titre, nom, note, annonce, image, n° de page", function()
		local Rules = clientModule("PlanPageRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local view = Rules.PageView("TwoBanks")
		True(view ~= nil, "plan connu")
		Equal(view.id, "TwoBanks")
		Equal(view.order, 4)
		Equal(view.title, "Nouveau plan de Marcel")
		Equal(view.name, "Les deux rives")
		Equal(view.note, Strings.Models.Plan.TwoBanks.Note)
		Equal(view.announce, "Nouveau plan de Marcel : Les deux rives")
		Equal(view.image, Rules.Images.TwoBanks)
		Nil(Rules.PageView("Inconnu"), "plan inconnu : rien n'est montré")
		Nil(Rules.PageView(nil), "id absent : rien n'est montré")
		local failed = Rules.PageView("TwoBanks", { [Rules.Images.TwoBanks] = true })
		Nil(failed.image, "image en échec : repli (papier + icône)")
		Equal(failed.name, "Les deux rives", "le repli garde le nom et la note")
	end)

	test("réplique de Marcel : plans 4 à 10 seulement (les 3 premiers sont dans la cinématique)", function()
		local Rules = clientModule("PlanPageRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		for index, id in Rules.Order do
			local view = Rules.PageView(id)
			True(view ~= nil, `page {id}`)
			if index <= 3 then
				Nil(view.marcel, `pas de réplique pour le plan {index}`)
			else
				Equal(view.marcel, Strings.Story.Marcel.PlanUnlock[id], `réplique du plan {index}`)
			end
		end
	end)

	test("file : une page à la fois, sans doublon, jamais deux fois dans la session", function()
		local Rules = clientModule("PlanPageRules")
		if Rules == nil then
			return
		end
		local queue: { string } = {}
		local done: { [string]: boolean } = {}
		True(Rules.Enqueue(queue, "TwoBanks", nil, done), "ajout")
		True(not Rules.Enqueue(queue, "TwoBanks", nil, done), "déjà dans la file")
		True(Rules.Enqueue(queue, "FirHamlets", nil, done), "2e plan")
		True(not Rules.Enqueue(queue, "Perched", "Perched", done), "déjà à l'écran")
		done.GrandRue = true
		True(not Rules.Enqueue(queue, "GrandRue", nil, done), "déjà annoncé")
		True(not Rules.Enqueue(queue, "", nil, done), "id vide")
		Equal(#queue, 2)
		Equal(queue[1], "TwoBanks", "ordre d'arrivée")
	end)

	test(
		"minutage : 3 s à l'écran, glissades courtes, ≤ 8 s (DEC-043), calme sans glissade, Marcel 2 min",
		function()
			local Rules = clientModule("PlanPageRules")
			if Rules == nil then
				return
			end
			Equal(Rules.Hold, 3, "3 s à l'écran")
			True(Rules.SlideIn > 0 and Rules.SlideIn <= 0.5, "entrée courte")
			True(Rules.SlideOut > 0 and Rules.SlideOut <= 0.5, "sortie courte")
			Near(Rules.TotalSeconds(false), Rules.SlideIn + 3 + Rules.SlideOut, 0.001)
			True(Rules.TotalSeconds(false) <= 8, "carnet ≤ 8 s (DEC-043)")
			Equal(Rules.TotalSeconds(true), 3, "mode calme : la tenue seule, aucune glissade")
			Equal(Rules.MarcelMaxWait, 120, "réplique abandonnée sans moment calme en 2 min")
		end
	)

	test("textes : titre et bouton courts, notes ≤ 14 mots, répliques ≤ 13 mots, aucun nom de touche", function()
		local Rules = clientModule("PlanPageRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		True((utf8.len(Strings.Models.PageTitle) or 99) <= 22, "titre ≤ 22 caractères")
		True((utf8.len(Strings.Models.See) or 99) <= 8, "« Voir » ≤ 8 caractères")
		for _, id in Rules.Order do
			local plan = Strings.Models.Plan[id]
			True((utf8.len(plan.Name) or 99) <= 26, `nom de {id} ≤ 26 caractères`)
			True(words(plan.Note) <= 14, `note de {id} ≤ 14 mots`)
			local line = Strings.Story.Marcel.PlanUnlock[id]
			if line then
				True(words(line) <= 13, `réplique de {id} ≤ 13 mots`)
				for _, key in { "Triangle", "Croix", "Carré", "Rond", "R1", "L1" } do
					True(string.find(line, key, 1, true) == nil, `réplique de {id} sans nom de touche`)
				end
			end
		end
	end)
end
