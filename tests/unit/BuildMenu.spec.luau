--!strict
-- BuildMenu.spec : menu « Construire » à 3 onglets Bâtir · Décor · Modèles (DEC-098, docs/ui/CONSTRUIRE_MODELES.md) : UI/BuildMenuRules (onglets, cartes « plan d'Émile », ordre des objets, emplacement conseillé, « Décorer pour moi », pressions, quartiers) et textes Strings.BuildMenu. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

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
		warn(`[BuildMenu.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local MODELS = {
	{ id = "Heritage", order = 1, style = "Heritage", condition = "Start" },
	{ id = "TwoBanks", order = 4, style = "Wood", condition = "Clients1000" },
	{ id = "BuvetteStreet", order = 2, style = "Wood", condition = "Notebook" },
	{ id = "OldStation", order = 3, style = "Heritage", condition = "Notebook" },
}

return function(test: TestKit.TestFn)
	test("onglets : Bâtir · Décor · Modèles, plus d'onglet Pistes", function()
		local Rules = clientModule("BuildMenuRules")
		if Rules == nil then
			return
		end
		local tabs = Rules.Tabs({ Models = true })
		Equal(#tabs, 3)
		Equal(tabs[1].label, "Bâtir")
		Equal(tabs[2].label, "Décor")
		Equal(tabs[3].label, "Modèles")
		True(tabs[3].dot and not tabs[1].dot, "pastille sur Modèles seulement")
		for _, tab in tabs do
			True(tab.label ~= "Pistes", "aucun onglet Pistes")
		end
		Equal(Rules.TabIndex("Models"), 3)
	end)

	test("plans d'Émile : ordre des pages, actuel, fermé avec condition, nouveau choisi d'abord", function()
		local Rules = clientModule("BuildMenuRules")
		if Rules == nil then
			return
		end
		local state: any = {
			current = "Heritage",
			unlocked = { Heritage = true, BuvetteStreet = true, OldStation = true },
			seen = { Heritage = true, BuvetteStreet = true },
		}
		local cards = Rules.ModelCards(MODELS, state)
		Equal(#cards, 4)
		Equal(cards[1].plan, 1, "trié par n° de page")
		Equal(cards[4].plan, 4)
		Equal(cards[1].state, "Built", "plan actuel")
		Equal(cards[1].price, "Mon plan")
		Equal(cards[2].state, "Available")
		Equal(cards[4].state, "Soon", "plan fermé")
		Equal(cards[4].icon, "Lock")
		Equal(cards[4].sub, "le 1 000e client", "condition écrite")
		True(cards[3].isNew and not cards[2].isNew, "OldStation jamais annoncé : Nouveau")
		Equal(Rules.FirstModel(MODELS, state), 3, "le plan nouveau est choisi à l'ouverture")
		state.seen.OldStation = true
		Equal(Rules.FirstModel(MODELS, state), 1, "sinon le plan actuel")
	end)

	test("adopter : refus Fermé, Actuel, attente de 20 s, refus du serveur", function()
		local Rules = clientModule("BuildMenuRules")
		if Rules == nil then
			return
		end
		local state: any = { current = "Heritage", unlocked = { Heritage = true, BuvetteStreet = true } }
		local street, banks, heritage = MODELS[3], MODELS[2], MODELS[1]
		Nil(Rules.AdoptRefusal(street, state, 100))
		Equal(Rules.AdoptRefusal(banks, state, 100), "Locked")
		Equal(Rules.AdoptRefusal(heritage, state, 100), "Current")
		state.cooldownEnds = 112
		Equal(Rules.AdoptRefusal(street, state, 100), "Cooldown")
		local _, lines = Rules.ModelSheet(street, state, 100)
		True(string.find(lines[#lines], "12", 1, true) ~= nil, "attente affichée en secondes")
		state.cooldownEnds = nil
		state.blocked = "Grooming"
		Equal(Rules.AdoptRefusal(street, state, 100), "Grooming")
		Equal(Rules.RefusalText("Grooming"), "Termine le damage d'abord.")
		Equal(Rules.RefusalText("Inconnu"), "Impossible pour le moment.")
		local title = Rules.ModelSheet(street, state, 100)
		Equal(title, "Plan n° 2 · La rue de la buvette")
	end)

	test(
		"objets : le plus rare d'abord (Limited entre Mythique et Légendaire), étoiles, style, bases à la fin",
		function()
			local Rules = clientModule("BuildMenuRules")
			if Rules == nil then
				return
			end
			local objects: any = {
				{ index = 0, name = "Sapin enneigé", base = true, priceCents = 400, baseKey = "FirSnow" },
				{ index = 5, name = "Sapin enrubanné", rarity = "Common" },
				{ index = 9, name = "Légendaire A", rarity = "Legendary", stars = 0 },
				{ index = 8, name = "Légendaire B", rarity = "Legendary", stars = 2 },
				{ index = 0, name = "Petit sapin", base = true, priceCents = 200, baseKey = "FirSmall" },
				{ index = 12, name = "Limitée", rarity = "Limited" },
				{ index = 3, name = "Divin", rarity = "Divine" },
				{ index = 7, name = "Épique bois", rarity = "Epic", style = "Wood" },
				{ index = 6, name = "Épique givre", rarity = "Epic", style = "Frost" },
			}
			local sorted = Rules.SortObjects(objects, "Wood")
			local names = {}
			for _, object in sorted do
				table.insert(names, object.name)
			end
			Equal(
				table.concat(names, ","),
				"Divin,Limitée,Légendaire B,Légendaire A,Épique bois,Épique givre,Sapin enrubanné,Petit sapin,Sapin enneigé"
			)
			local slot = { id = "s1", type = "Fir", importance = 5 }
			local rows = Rules.ObjectRows(slot, objects, 300, "Wood")
			Equal(rows[#rows].state, "TooExpensive", "base à 4 € avec 3 € : trop cher")
			Equal(rows[#rows - 1].state, "Available")
			True(string.find(rows[#rows].detail, "4,00", 1, true) ~= nil, "base avec son prix")
			local cards, selected = Rules.ObjectCards(rows)
			Equal(selected, 1, "le plus rare est choisi")
			Equal(cards[1].rarity, "Divine")
			Nil(cards[#cards].rarity, "base : pas de liseré de rareté")
			local _, preferred = Rules.ObjectCards(rows, 8)
			Equal(preferred, 3, "objet révélé (« Poser ») choisi")
		end
	)

	test("emplacements : conseillé = le plus important encore vide ; meilleur emplacement pour « Poser »", function()
		local Rules = clientModule("BuildMenuRules")
		if Rules == nil then
			return
		end
		local slots: any = {
			{ id = "a", type = "Fir", importance = 9, filled = { index = 4, name = "Divin", rarity = "Divine" } },
			{ id = "b", type = "Bench", importance = 7, place = "Cafe" },
			{ id = "c", type = "Fir", importance = 5 },
			{ id = "d", type = "Fir", importance = 8, filled = { index = 0, name = "Sapin", base = true } },
			{
				id = "e",
				type = "Lamp",
				importance = 9,
				filled = { index = 0, name = "Lampadaire", base = true },
				pinned = true,
			},
		}
		Equal(Rules.SuggestedSlot(slots), 2, "banc vide d'importance 7")
		local cards, order, selected = Rules.DecorSlotCards(slots)
		Equal(#cards, 5)
		Equal(order[selected], 2, "carte conseillée présélectionnée")
		True(cards[selected].recommended)
		Equal(cards[selected].name, "Banc · café")
		Equal(cards[selected].price, "Vide")
		Equal(Rules.BestSlotFor(slots, "Fir"), 3, "sapin : l'emplacement vide")
		slots[3].filled = { index = 0, name = "Sapin", base = true }
		Equal(Rules.BestSlotFor(slots, "Fir"), 4, "sinon le plus important qui porte une base")
		Equal(Rules.BestSlotFor(slots, "Lamp"), 5, "épinglé seul : le plus important du type")
		Nil(Rules.BestSlotFor(slots, "Igloo"), "aucun emplacement de ce type")
	end)

	test(
		"« Décorer pour moi » : coût avant l'appui, emplacements vides annoncés, « Tout refaire » confirmé",
		function()
			local Rules = clientModule("BuildMenuRules")
			if Rules == nil then
				return
			end
			True(string.find(Rules.AutoLabel({ cost = 4600, slots = 12 }), "46", 1, true) ~= nil, "« · 46 € »")
			Equal(Rules.AutoLabel({ cost = 0, slots = 3 }), "Décorer pour moi · gratuit")
			Equal(Rules.AutoLabel({ cost = 0, slots = 0 }), "Tout est déjà décoré")
			Equal(Rules.AutoResult({ placed = 23 }), "23 objets posés")
			Equal(Rules.AutoResult({ placed = 16, empty = 12 }), "16 objets posés · 12 emplacements restent vides")
			local view = Rules.AutoCardView({ cost = 900, slots = 16, empty = 12 }, "Confirm")
			Equal(#view.buttons, 3)
			Equal(view.buttons[1].action, "TrayConfirm")
			Equal(view.buttons[2].action, "TrayClose", "Triangle : Tout refaire")
			Equal(view.lines[#view.lines], "12 emplacements restent vides")
			local nothing = Rules.AutoCardView({ cost = 0, slots = 0 }, "Confirm")
			True(nothing.buttons[1].action ~= "TrayConfirm", "rien à décorer : pas de bouton Décorer")
			local redo = Rules.AutoCardView({ cost = 900, slots = 16 }, "Redo")
			Equal(redo.buttons[1].text, "Oui, tout refaire")
		end
	)

	test(
		"pressions : construire 2, poser 3, décorer 3, changer de modèle 6 au plus (sauts de 4 sur 10 plans)",
		function()
			local Rules = clientModule("BuildMenuRules")
			if Rules == nil then
				return
			end
			local P = Rules.Presses
			Equal(P.Build, 2)
			Equal(P.PlaceObject, 3)
			Equal(P.DecorateForMe, 3)
			local worst = 0
			for from = 1, 10 do
				for to = 1, 10 do
					worst = math.max(worst, Rules.NavPresses(from, to, 10))
				end
			end
			Equal(worst, 2, "toute carte en 2 sauts au plus")
			True(1 + 1 + worst + 2 <= P.ChangeModel, "Triangle + L1 + navigation + Aperçu + Adopter ≤ 6")
			Equal(Rules.NavPresses(1, 6, 10, 1), 5, "sans L2 / R2 : 5 pressions")
			-- Aides de touches : les actions du contexte Tray.
			local hints = Rules.Hints("Decor")
			Equal(hints[1].action, "TrayPrev")
			Equal(hints[1].pair, "TrayNext")
			Equal(Rules.Hints("Picker", { filled = true })[2].action, "TrayModify", "Carré : Retirer")
			Equal(Rules.Hints("Models", { adoptable = true })[1].text, "Aperçu")
			Equal(Rules.Hints("Preview")[1].text, "Adopter")
		end
	)

	test("quartiers : ligne d'ouverture, paliers 6 à 10 seulement", function()
		local Rules = clientModule("BuildMenuRules")
		if Rules == nil then
			return
		end
		Equal(Rules.QuarterLine(7, 4), "Le Hameau du torrent ouvre : +4 % de visiteurs")
		Equal(Rules.QuarterLine(10, 7), "Le Bourg d'Émile ouvre : +7 % de visiteurs")
		Equal(Rules.QuarterLine(6, 3.5), "Les Sorbiers ouvre : +3,5 % de visiteurs")
		Nil(Rules.QuarterLine(5, 3), "pas de quartier au palier 5")
		Nil(Rules.QuarterLine(8, 0))
		Nil(Rules.QuarterLine("8", 5))
	end)

	test("textes : longueurs (onglets 10, noms de plan 26, refus 60), 10 plans nommés", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local M = Strings.BuildMenu
		for _, label in M.Tabs do
			True((utf8.len(label) :: number) <= 10, label)
		end
		local count = 0
		for id, model in M.Models do
			count += 1
			True((utf8.len(model.name) :: number) <= 26, `nom du plan {id}`)
			True((utf8.len(model.idea) :: number) <= 60, `idée du plan {id}`)
		end
		Equal(count, 10, "10 plans d'Émile")
		for code, text in M.Refusals do
			True((utf8.len(text) :: number) <= 60, `refus {code}`)
		end
		for tier = 6, 10 do
			True(typeof(M.Quarters[tier]) == "string", `quartier du palier {tier}`)
		end
	end)
end
