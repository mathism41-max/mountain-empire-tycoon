--!strict
-- PlanThumbs.spec : vignettes des 10 plans d'Émile sur les cartes du menu Modèles (DEC-098, docs/ui/CONSTRUIRE_MODELES.md §2.3) : table id de plan -> image (ids envoyés et approuvés le 2026-12-09, docs/reports/import-plans-station-2026-12-09.md), page verrouillée pâlie avec « Plus tard », repli sans image, bandes réservées au texte, cartes de BuildMenuRules qui portent l'id du plan. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "PlanThumbs.spec" à EXPECTED_SPECS par le Lead).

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
		warn(`[PlanThumbs.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Copie de la fiche d'import (section « Résultat de l'envoi des vignettes ») : toute modification de la table du jeu
-- doit être faite exprès, ici aussi.
local EXPECTED: { [string]: string } = {
	Heritage = "rbxassetid://110388060470753",
	BuvetteStreet = "rbxassetid://83524231284747",
	OldStation = "rbxassetid://108038941651736",
	TwoBanks = "rbxassetid://92260255529041",
	FirHamlets = "rbxassetid://135351972979948",
	Perched = "rbxassetid://133400371961410",
	GrandRue = "rbxassetid://101266219897619",
	VillageSquare = "rbxassetid://101082483554152",
	Lights = "rbxassetid://114714304705357",
	WholeValley = "rbxassetid://122309147023082",
}

return function(test: TestKit.TestFn)
	test("vignettes : 10 images, une par plan de Strings.Models, ids de la fiche, toutes différentes", function()
		local Rules = clientModule("PlanPageRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local count = 0
		local seen: { [string]: boolean } = {}
		for id, image in Rules.Images do
			count += 1
			Equal(image, EXPECTED[id], `image du plan {id}`)
			True(string.match(image, "^rbxassetid://%d+$") ~= nil, `format de l'id {id}`)
			True(seen[image] == nil, `image en double : {image}`)
			seen[image] = true
			True(typeof(Strings.Models.Plan[id]) == "table", `plan {id} connu des textes`)
		end
		Equal(count, 10, "10 vignettes")
		Equal(#Rules.Order, 10, "10 pages")
		for index, id in Rules.Order do
			True(Rules.Images[id] ~= nil, `page {index} : {id} a une vignette`)
			Equal(Rules.OrderOf(id), index, `n° de page de {id}`)
		end
	end)

	test("image d'un plan : inconnu ou en échec -> nil (repli)", function()
		local Rules = clientModule("PlanPageRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Image("TwoBanks"), EXPECTED.TwoBanks)
		Nil(Rules.Image("Inconnu"), "plan inconnu")
		Nil(Rules.Image(nil), "id absent")
		Nil(Rules.Image("TwoBanks", { [EXPECTED.TwoBanks] = true }), "image en échec")
		Equal(Rules.Image("Lights", { [EXPECTED.TwoBanks] = true }), EXPECTED.Lights, "les autres restent")
	end)

	test(
		"carte : page verrouillée pâlie avec « Plus tard », débloquée nette, repli à icône sans image",
		function()
			local Rules = clientModule("PlanPageRules")
			if Rules == nil then
				return
			end
			local image = EXPECTED.Perched
			local locked = Rules.CardLook("Soon", image)
			Equal(locked.image, image)
			True(
				locked.imageTransparency >= 0.4 and locked.imageTransparency < 1,
				"pâleur visible, page encore lisible"
			)
			True(locked.later, "« Plus tard » sur la page verrouillée")
			True(not locked.icon, "pas d'icône au centre (cadenas posé par la vue)")
			for _, state in { "Available", "Built" } do
				local open = Rules.CardLook(state, image)
				Equal(open.imageTransparency, 0, `dessin net ({state})`)
				True(not open.later, `pas de « Plus tard » ({state})`)
			end
			local missing = Rules.CardLook("Soon", nil)
			Nil(missing.image, "repli : aucune image")
			True(missing.icon, "repli : mise en page à icône")
			True(not missing.later, "repli : le mot « Plus tard » reste dans la pastille de prix")
		end
	)

	test("bandes réservées au texte : 60 px en haut, 72 px en bas sur 384 (4:3)", function()
		local Rules = clientModule("PlanPageRules")
		if Rules == nil then
			return
		end
		Equal(Rules.SourceW, 512)
		Equal(Rules.SourceH, 384)
		Near(Rules.HeightFor(144), 108, 0.001, "carte : 144 × 108")
		Near(Rules.HeightFor(416), 312, 0.001, "page : 416 × 312")
		local top, bottom = Rules.Bands(108)
		Near(top, 16.875, 0.001, "bande du haut de la carte")
		Near(bottom, 20.25, 0.001, "bande du bas de la carte")
		local pageTop, pageBottom = Rules.Bands(312)
		True(pageTop >= 45 and pageBottom >= 55, "page : place pour le nom et 2 lignes de note")
		local zeroTop, zeroBottom = Rules.Bands(0 / 0)
		Equal(zeroTop, 0, "NaN -> 0")
		Equal(zeroBottom, 0, "NaN -> 0")
	end)

	test("cartes du menu Modèles : id du plan porté, « Plus tard » sur la page fermée", function()
		local Rules = clientModule("BuildMenuRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local models = {
			{ id = "Heritage", order = 1, condition = "Start" },
			{ id = "TwoBanks", order = 4, condition = "Clients1000" },
		}
		local cards = Rules.ModelCards(models, { current = "Heritage", unlocked = { Heritage = true }, seen = {} })
		Equal(cards[1].planId, "Heritage")
		Equal(cards[2].planId, "TwoBanks")
		Equal(cards[2].state, "Soon")
		Equal(cards[2].price, Strings.Models.Locked.Later, "« Plus tard » de la main d'Émile")
		True(typeof(cards[2].sub) == "string" and cards[2].sub ~= "", "condition en une ligne")
	end)
end
