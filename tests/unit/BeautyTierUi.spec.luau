--!strict
-- BeautyTierUi.spec : DEC-087, interface (ui-ux) : règles PURES d'affichage des paliers de beauté (UI/BeautyTierRules : étoiles, noms, clients sur 100, €/min, ce qu'il manque, lieu mis en avant, bannière, aperçu de pose) et des niveaux des commerces du village (UI/VillageLevelText : noms et effets des 12 plaques « Village_N<n> », message après l'achat, résumé de l'onglet Village), noms des plaques (Strings.PadName, Strings.PadCondition). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local EconomyVillage = require(ReplicatedStorage.Shared.Config.EconomyVillage)
local TestKit = require(script.Parent.TestKit)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

local function uiModule(name: string): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		error(`UI/{name} introuvable (src/client/UI doit être mappé dans test.project.json)`)
	end
	return (require :: any)(found)
end

local function state(place: string, tier: number, beauty: number, need: number?, earn: number?, exists: boolean?): any
	return {
		place = place,
		exists = exists ~= false,
		beauty = beauty,
		tier = tier,
		need = need or 0,
		earn = earn or 0,
	}
end

-- Village avec ce qui reste à acheter (v0.2 §3, attributs BeautyVillagePlatesLeft / BeautyVillageLevelsLeft).
local function village(tier: number, beauty: number, platesLeft: number?, levelsLeft: number?): any
	local value = state("Village", tier, beauty)
	value.platesLeft = platesLeft
	value.levelsLeft = levelsLeft
	return value
end

return function(test: TestKit.TestFn)
	local R = uiModule("BeautyTierRules")
	local L = uiModule("VillageLevelText")
	local Strings = uiModule("Strings")

	test("paliers : étoiles, noms, clients sur 100, valeurs illisibles bornées", function()
		Equal(R.Stars(0), "☆☆☆☆")
		Equal(R.Stars(3), "★★★☆")
		Equal(R.Stars(9), "★★★★", "au-delà du maximum : borné")
		Equal(R.Stars(nil), "☆☆☆☆")
		Equal(R.Clean(0 / 0), 0, "NaN")
		Equal(R.Name(0), "")
		Equal(R.Name(1), "Coquet")
		Equal(R.Name(3), "Superbe")
		Equal(R.Name(4), "Carte postale")
		Equal(R.Points(0), 0)
		Equal(R.Points(1), 1)
		Equal(R.Points(2), 2)
		Equal(R.Points(3), 4)
		Equal(R.Points(4), 6, "Carte postale : +6 sur 100 (TierCap)")
	end)

	test("effet et montant : unités du jeu, €/s (une seule unité, 2026-12-12), rien si nul", function()
		Equal(R.Effect("Cafe", 4), "+4 clients sur 100 prennent un chocolat")
		-- 3e essai du créateur (2026-12-10) : accord après un compteur (Strings.Fill / Strings.Agree).
		Equal(R.Effect("Rental", 1), "+1 skieur équipé sur 100 loue des skis de test")
		Equal(R.Effect("Village", 6), "+6 clients sur 100 font un achat de plus au village")
		Equal(R.Effect("Cafe", 0), "")
		Equal(R.Effect("Inconnu", 2), "")
		-- Valeur serveur en unités PAR MINUTE, affichée par seconde avec l'arrondi du compteur (IncomeLineRules).
		Equal(R.Earn(900), "≈ +15 €/s", "900 €/min = 15 €/s")
		Equal(R.Earn(40), "≈ +0,7 €/s", "1 décimale sous 10 €/s")
		Equal(R.Earn(1449), "≈ +24 €/s", "euros entiers dès 10 €/s")
		Equal(R.Earn(1), "≈ +0,1 €/s", "un vrai gain ne s'écrit jamais 0")
		True(string.find(R.Earn(900), "/min", 1, true) == nil, "plus aucun « /min »")
		Equal(R.Earn(0), "")
		Equal(R.Earn(0 / 0), "")
	end)

	test("ligne d'un lieu : palier, ce qu'il fait acheter, montant en direct", function()
		Equal(
			R.Line(state("Cafe", 3, 82, 0, 900)),
			"Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +15 €/s)"
		)
		Equal(
			R.Line(state("Base", 2, 55)),
			"Pied des pistes · Charmant : +2 clients sur 100 achètent aux petits stands"
		)
		Equal(R.Line(state("Rental", 0, 12)), "Location : pas encore de palier (Coquet à 25 de beauté)")
	end)

	test("ce qu'il manque : version d'un bâtiment, niveau d'un commerce, points de beauté, maximum", function()
		Equal(
			R.Advice(state("Cafe", 2, 80, 2)),
			"Passe la buvette (ou un objet tout près) en version « Bois » pour Superbe"
		)
		Equal(
			R.Advice(state("Cafe", 3, 100, 3)),
			"Passe la buvette (ou un objet tout près) en version « Réaliste » pour Carte postale"
		)
		Equal(R.Advice(state("Rental", 2, 80, 2)), "Passe le guichet en version « Bois » pour Superbe", "M5")
		Equal(
			R.Advice(state("Base", 2, 80, 2)),
			"Passe le téléski (ou un objet du pied des pistes) en version « Bois » pour Superbe"
		)
		Equal(R.Advice(state("Village", 3, 100, 3)), "Monte un commerce du village au niveau 3 pour Carte postale")
		Equal(R.Advice(state("Rental", 1, 43)), "Encore 7 beauté pour Charmant : décore autour")
		Equal(
			R.Advice(state("Rental", 0, 24.5)),
			"Encore 1 beauté pour Coquet : décore autour",
			"jamais « encore 0 »"
		)
		Equal(
			R.Advice(state("Village", 1, 30)),
			"Encore 20 beauté pour Charmant : améliore les commerces du village",
			"serveur sans BeautyVillage*Left"
		)
		-- v0.2 §3 (QA M2) : plaques du village d'abord, puis niveaux, jamais une promesse impossible.
		Equal(R.Advice(village(1, 30, 25, 60)), "Encore 20 beauté pour Charmant : continue le village")
		Equal(R.Advice(village(1, 30, 0, 60)), "Encore 20 beauté pour Charmant : améliore les commerces du village")
		Equal(
			R.Advice(village(3, 85, 0, 0)),
			"Village : Superbe, le plus beau palier du village pour l'instant",
			"plus rien à acheter"
		)
		Equal(
			R.Advice(village(3, 85, 5, 5)),
			"Village : Superbe, le plus beau palier du village pour l'instant",
			"ce qui reste ne suffit pas (10 < 15)"
		)
		Equal(R.Advice(village(0, 10, 0, 0)), "Village : pas encore de palier (Coquet à 25 de beauté)")
		Equal(R.Advice(state("Cafe", 4, 100)), "Café : Carte postale, le plus beau palier !")
	end)

	test("lieu mis en avant : version qui manque > palier le plus bas > gain ; lieux absents ignorés", function()
		local needFirst = R.Focus({
			state("Base", 1, 30),
			state("Rental", 2, 60),
			state("Cafe", 2, 80, 2),
			state("Village", 0, 0, 0, 0, false),
		})
		Equal(needFirst and needFirst.place, "Cafe")
		local weakest = R.Focus({
			state("Base", 2, 60),
			state("Rental", 1, 40),
			state("Cafe", 1, 30),
			state("Village", 0, 0, 0, 0, false),
		})
		Equal(weakest and weakest.place, "Cafe", "à égalité de palier : la beauté la plus basse")
		local best = R.Focus({
			state("Base", 4, 100, 0, 300),
			state("Rental", 4, 100, 0, 900),
			state("Cafe", 4, 100, 0, 500),
		})
		Equal(best and best.place, "Rental", "tout au maximum : celui qui rapporte le plus")
		Nil(R.Focus({ state("Base", 0, 0, 0, 0, false) }), "aucun lieu construit")
		Equal(R.TotalEarn({ state("Base", 2, 60, 0, 300), state("Village", 3, 80, 0, 999, false) }), 300)
	end)

	test("bannière de palier : titre étoilé, phrase du lieu, repli des points", function()
		local title, text = R.Banner("Cafe", 3, 4)
		Equal(title, "★★★☆ Superbe !")
		Equal(text, "Café : +4 clients sur 100 prennent un chocolat")
		local _, fallback = R.Banner("Cafe", 3, nil)
		Equal(fallback, text, "points absents : calculés depuis le palier")
		local _, unknown = R.Banner("Inconnu", 2, 2)
		Equal(unknown, "", "lieu inconnu : pas de phrase")
	end)

	test("aperçu de pose : palier atteint, points qui manquent, version demandée, serveur sans paliers", function()
		Equal(R.PreviewSuffix(48, 22, 1, 0, "Cafe"), " · Charmant !")
		Equal(R.PreviewSuffix(60, 10, 2, 0, "Cafe"), " · encore 5 pour Superbe")
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Cafe"), " · Superbe avec la version « Bois »", "serveur ancien")
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Cafe", 2), " · Superbe !", "QA m1 : version Bois déjà là")
		Equal(
			R.PreviewSuffix(70, 10, 2, 0, "Cafe", 0),
			" · Superbe avec la version « Bois »",
			"QA m1 : aucune version"
		)
		Equal(
			R.PreviewSuffix(95, 10, 3, 0, "Cafe", 2),
			" · Carte postale avec la version « Réaliste »",
			"Bois ne suffit pas à Carte postale"
		)
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Village", 2), " · Superbe !", "village : un commerce déjà au niveau 2")
		Equal(R.PreviewSuffix(80, 5, 2, 2, "Cafe"), " · Superbe avec la version « Bois »", "lieu bloqué")
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Village"), " · Superbe avec un commerce niveau 2")
		Equal(R.PreviewSuffix(80, 5, nil, nil, "Cafe"), "", "serveur sans paliers")
		Equal(R.PreviewSuffix(100, 5, 4, 0, "Cafe"), "", "déjà Carte postale")
	end)

	test("plaque d'apparence (QA M4) : palier ouvert, look seulement, repli", function()
		Equal(R.LookStatus(4, "Cafe", 3, 2), "+4 beauté → Superbe")
		Equal(R.LookStatus(4, "Cafe", 2, 1), "+4 beauté → Charmant")
		Equal(R.LookStatus(4, "Cafe", 4, 3), "+4 → Carte postale", "plus de 20 caractères : forme serrée")
		Equal(R.LookStatus(4, "", 0, nil), "Apparence seulement", "hors des lieux")
		Equal(R.LookStatus(4, "Cafe", 0, 4), "Apparence seulement", "lieu déjà Carte postale")
		Nil(R.LookStatus(4, "Cafe", 0, 1), "le palier ne bouge pas encore : « +4 beauté » d'avant")
		Nil(R.LookStatus(4, nil, nil, nil), "serveur sans LookOpensTier")
		for tier = 1, 4 do
			local text = R.LookStatus(4, "Base", tier, 0) or ""
			True((utf8.len(text) or 99) <= 20, `ligne de plaque ≤ 20 caractères : « {text} »`)
		end
	end)

	test("ligne courte d'un lieu (QA m2) et aide du village (v0.2 M3)", function()
		Equal(R.PlaceEarn(state("Cafe", 2, 60, 0, 400)), "★★☆☆ · ≈ +6,7 €/s")
		Equal(R.PlaceEarn(state("Cafe", 2, 60)), "★★☆☆", "ne rapporte rien en ce moment : étoiles seules")
		Equal(R.VillageCapHelp(), "Le village compte pour 25 au plus dans la beauté de la station")
	end)

	test("plaques du village à deux effets (v0.2 §2.6) : la beauté s'ajoute, forme serrée sur la plaque", function()
		local VT = uiModule("VillageText")
		local found = 0
		for _, spec in EconomyVillage.Plates do
			if (spec.beauty or 0) > 0 and (spec.shop or spec.arrivalsPct) then
				found += 1
				local short = VT.Effect(spec)
				True(string.find(short, `+{spec.beauty} beauté`, 1, true) ~= nil, `{spec.id} : « {short} »`)
				True((utf8.len(short) or 99) <= 20, `{spec.id} : ligne de plaque ≤ 20 caractères « {short} »`)
				local long = VT.Effect(spec, true)
				True(string.find(long, "beauté au village", 1, true) ~= nil, `{spec.id} : « {long} »`)
			end
		end
		Equal(found, 5, "Station3, Resto2, Inn2, Rink2, Inn3")
	end)

	test("plaques de niveau : identifiants, noms (≤ 18 caractères), icônes, ordre de la Config", function()
		Equal(L.Total, #EconomyVillage.Levels)
		Equal(L.IndexOf("Village_N1"), 1)
		Equal(L.IndexOf("Village_N12"), 12)
		Nil(L.IndexOf("Village_N13"))
		Nil(L.IndexOf("Village_N01"))
		Nil(L.IndexOf("Village_1_A"), "plaque du village, pas un niveau")
		True(L.IsPad("Village_N5"))
		Equal(L.PlateIndex("CafeL2"), 1)
		Equal(L.Icon(1), "Cafe")
		Equal(L.Icon(2), "Shop")
		Equal(L.Icon(5), "VillageResto")
		Equal(L.Name(1), "Café : terrasse")
		Equal(L.Name(1, true), "Café du village : terrasse chauffée")
		for index, spec in EconomyVillage.Levels do
			Equal(Strings.VillageLevels.Order[index], spec.id, `ordre {index}`)
			local short = L.Name(index)
			True(short ~= spec.id and (utf8.len(short) or 99) <= 18, `nom court {spec.id} : « {short} »`)
			True(L.Name(index, true) ~= spec.id, `nom complet {spec.id}`)
			Equal(Strings.PadName(`Village_N{index}`), short, `Strings.PadName Village_N{index}`)
		end
		Equal(Strings.PadCondition("Clients15000"), "15 000 clients", "plaque grise")
	end)

	test("effet d'une plaque : part × prix de fin de niveau, 1re étape d'un niveau en 2 étapes = moitié", function()
		Equal(L.Effect(1), "30 sur 100 · 250 €")
		Equal(L.Effect(5), "25 sur 100 · 600 €")
		Equal(L.Effect(6), "Étape 1/2 · moitié du gain")
		Equal(L.Effect(7, true), "40 clients sur 100 achètent à 350 €")
		Equal(L.Effect(nil), "")
	end)

	test("message après l'achat : niveau fini, étape 1 / 2, tout fini", function()
		local title, text = L.Built("CafeL2", 1, 2)
		Equal(title, "Niveaux 1 / 12")
		Equal(
			text,
			"Café du village : terrasse chauffée : niveau 2 ! 30 clients sur 100 achètent à 250 € · +5 beauté au village"
		)
		local _, step = L.Built("CafeL3a", 6, nil)
		Equal(
			step,
			"Café du village : véranda vitrée · étape 1 / 2, la moitié du gain tout de suite, puis 40 clients sur 100 à 350 € · +5 beauté au village",
			"QA m11"
		)
		local _, done = L.Built("RestoL3b", 12, 3)
		Equal(done, "Les 5 commerces sont au niveau 3 : le village brille !")
	end)

	test(
		"résumé de l'onglet Village : rien, prochain déblocage, plaque prête la moins chère, tout fini",
		function()
			Equal(L.Summary(0, {}), "")
			Equal(
				L.Summary(0, { { index = 1, state = "Locked", condition = "Clients15000", price = 150000 } }),
				"Commerces : niveaux 0 / 12 · prochain niveau : 15 000 clients"
			)
			Equal(
				L.Summary(1, {
					{ index = 2, state = "Open", condition = "", price = 400000 },
					{ index = 3, state = "Open", condition = "", price = 350000 },
					{ index = 6, state = "Locked", condition = "Clients55000", price = 350000 },
				}),
				"Commerces : niveaux 1 / 12 · prête : Sport : auvent (350 K €)"
			)
			Equal(L.Summary(1, {}), "Commerces : niveaux 1 / 12")
			Equal(L.Summary(4095, {}), "Commerces : niveaux 12 / 12, tous au niveau 3")
		end
	)
end
