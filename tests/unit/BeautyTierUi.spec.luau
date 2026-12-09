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

	test("effet et montant : unités du jeu, €/min arrondis, rien si nul", function()
		Equal(R.Effect("Cafe", 4), "+4 clients sur 100 prennent un chocolat")
		Equal(R.Effect("Rental", 1), "+1 skieurs équipés sur 100 louent des skis de test")
		Equal(R.Effect("Village", 6), "+6 clients sur 100 font un achat de plus au village")
		Equal(R.Effect("Cafe", 0), "")
		Equal(R.Effect("Inconnu", 2), "")
		Equal(R.Earn(900), "≈ +9 €/min")
		Equal(R.Earn(40), "≈ +0,40 €/min")
		Equal(R.Earn(1449), "≈ +14 €/min", "dès 10 € : arrondi à l'euro")
		Equal(R.Earn(0), "")
		Equal(R.Earn(0 / 0), "")
	end)

	test("ligne d'un lieu : palier, ce qu'il fait acheter, montant en direct", function()
		Equal(
			R.Line(state("Cafe", 3, 82, 0, 900)),
			"Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +9 €/min)"
		)
		Equal(
			R.Line(state("Base", 2, 55)),
			"Pied des pistes · Charmant : +2 clients sur 100 achètent aux petits stands"
		)
		Equal(R.Line(state("Rental", 0, 12)), "Location : pas encore de palier (Coquet à 25 de beauté)")
	end)

	test("ce qu'il manque : version d'un bâtiment, niveau d'un commerce, points de beauté, maximum", function()
		Equal(R.Advice(state("Cafe", 2, 80, 2)), "Passe un bâtiment du café en version « Bois » pour Superbe")
		Equal(
			R.Advice(state("Cafe", 3, 100, 3)),
			"Passe un bâtiment du café en version « Réaliste » pour Carte postale"
		)
		Equal(R.Advice(state("Village", 3, 100, 3)), "Monte un commerce du village au niveau 3 pour Carte postale")
		Equal(R.Advice(state("Rental", 1, 43)), "Encore 7 beauté pour Charmant : décore autour")
		Equal(
			R.Advice(state("Rental", 0, 24.5)),
			"Encore 1 beauté pour Coquet : décore autour",
			"jamais « encore 0 »"
		)
		Equal(R.Advice(state("Village", 1, 30)), "Encore 20 beauté pour Charmant : améliore les commerces du village")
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
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Cafe"), " · Superbe avec la version « Bois »")
		Equal(R.PreviewSuffix(80, 5, 2, 2, "Cafe"), " · Superbe avec la version « Bois »", "lieu bloqué")
		Equal(R.PreviewSuffix(70, 10, 2, 0, "Village"), " · Superbe avec un commerce niveau 2")
		Equal(R.PreviewSuffix(80, 5, nil, nil, "Cafe"), "", "serveur sans paliers")
		Equal(R.PreviewSuffix(100, 5, 4, 0, "Cafe"), "", "déjà Carte postale")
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
		Equal(L.Effect(1), "30 sur 100 · 2,50 €")
		Equal(L.Effect(5), "25 sur 100 · 6 €")
		Equal(L.Effect(6), "Étape 1/2 · moitié du gain")
		Equal(L.Effect(7, true), "40 clients sur 100 achètent à 3,50 €")
		Equal(L.Effect(nil), "")
	end)

	test("message après l'achat : niveau fini, étape 1 / 2, tout fini", function()
		local title, text = L.Built("CafeL2", 1, 2)
		Equal(title, "Niveaux 1 / 12")
		Equal(
			text,
			"Café du village : terrasse chauffée : niveau 2 ! 30 clients sur 100 achètent à 2,50 € · +5 beauté au village"
		)
		local _, step = L.Built("CafeL3a", 6, nil)
		Equal(
			step,
			"Café du village : véranda vitrée · étape 1 / 2, la moitié du gain tout de suite, puis 40 clients sur 100 à 3,50 €"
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
				"Commerces : niveaux 1 / 12 · prête : Sport : auvent (3 500 €)"
			)
			Equal(L.Summary(1, {}), "Commerces : niveaux 1 / 12")
			Equal(L.Summary(4095, {}), "Commerces : niveaux 12 / 12, tous au niveau 3")
		end
	)
end
