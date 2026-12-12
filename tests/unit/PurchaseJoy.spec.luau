--!strict
-- PurchaseJoy.spec : retours d'achat satisfaisants (DEC-095, docs/design/ACHATS_SATISFAISANTS.md §3 et §8 ; docs/ui/ACHATS_SATISFAISANTS_UI.md) : UI/PurchaseJoyRules (montants courts et précis arrondis vers le bas, gain, effet, tic qui monte, étoiles et grands paliers décalés, « Acheter tout », jalons sans compte à rebours, nettoyage des événements) ; noms des plaques des chalets 2 et 3 (relecture QA M2) ; encres de la migration carnet (UI/CarnetRules). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "PurchaseJoy.spec" à EXPECTED_SPECS par le Lead).

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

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
		warn(`[PurchaseJoy.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	test("montants courts (ARGENT §6) : arrondis vers le bas, jamais plus que la vraie valeur", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		-- DEC-126 : 1 unité stockée = 1 € (Format, Config/MoneyDisplay) ; DEC-144 : K dès 1 000 €, toujours 3 chiffres.
		Equal(Rules.MoneyShort(650), "650 €")
		Equal(Rules.MoneyShort(0), "0 €")
		Equal(Rules.MoneyShort(99_999), "99,9 K €", "DEC-144 : K dès 1 000 €")
		Equal(Rules.MoneyShort(1_245_050), "1,24 M €")
		Equal(Rules.MoneyShort(123_456_789), "123 M €")
		Equal(Rules.MoneyShort(1_259_999_999), "1,25 Md €", "1,259… Md € -> 1,25 (vers le bas)")
		Equal(Rules.MoneyShort(98_799_999_999), "98,7 Md €")
		Equal(Rules.MoneyShort(125_000_000_000), "125 Md €")
		Equal(Rules.MoneyShort(2_593_000_000_000), "2,59 Bn €")
		Equal(Rules.MoneyShort(420_000_000_000_000), "420 Bn €")
		Equal(Rules.MoneyShort(1_200_000), "1,20 M €", "DEC-144 : 3 chiffres, zéro gardé")
		Equal(Rules.MoneyShort(2 ^ 53), "9,00 Bd €", "limite technique")
		Equal(Rules.MoneyShort(-650), "-650 €")
		Equal(Rules.MoneyShort(0 / 0), "? €")
		Equal(Rules.MoneyPrecise(2_593_000_000_000), "2,593 Bn €", "U2 : 4 chiffres")
		Equal(Rules.MoneyPrecise(2_593_999_999_999), "2,593 Bn €", "vers le bas")
		Equal(Rules.MoneyPrecise(98_765_000_000), "98,76 Md €")
		Equal(Rules.MoneyPrecise(999_999), "999 999 €", "sous 1 M € : euros entiers (règle d'avant DEC-144)")
	end)

	test("gain et effet", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		-- Créateur (2026-12-12) : une seule unité affichée, €/s ; valeur serveur en unités par minute (÷ 60, arrondi du
		-- compteur sous l'argent, IncomeLineRules).
		Equal(Rules.Gain(747_000), "+12,4 K €/s", "court dès 1 000 €/s")
		Equal(Rules.Gain(5_500), "+92 €/s", "euros entiers dès 10 €/s")
		Equal(Rules.Gain(42), "+0,7 €/s", "1 décimale sous 10 €/s")
		Equal(Rules.Income(900), "Recette : 15 €/s")
		Equal(Rules.Income(0), "", "recette nulle : rien")
		Equal(Rules.Gain(0), "", "gain nul : rien (l'effet prend le relais)")
		Equal(Rules.Gain(-5), "")
		Equal(Rules.Gain("x"), "")
		Equal(Rules.Effect("Patience", 12), "+12 s de patience")
		Equal(Rules.Effect("Beauty", 2.5), "+2,5 beauté")
		Equal(Rules.Effect("Style", nil), "Nouveau style")
		Equal(Rules.Effect("None", 3), "", "aucun effet : rien")
		Equal(Rules.Effect("Patience", 0), "")
	end)

	test("tic qui monte (U1) : +1 demi-ton par achat des 5 dernières secondes, au plus 6, puis retour", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		local times: { number } = {}
		local steps: { number } = {}
		for i = 0, 8 do
			local semitones
			semitones, times = Rules.TicStep(times, 100 + i * 0.5)
			table.insert(steps, semitones)
		end
		Equal(steps[1], 0)
		Equal(steps[2], 1)
		Equal(steps[7], 6, "au plus 6 demi-tons")
		Equal(steps[8], 0, "puis retour au départ")
		local later
		later, times = Rules.TicStep(times, 200)
		Equal(later, 0, "plus de 5 s après : départ")
		Near(Rules.Pitch(12), 2, 1e-9)
		Near(Rules.Pitch(0), 1, 1e-9)
	end)

	test("étoiles et grands paliers décalés par ligne (§3.2, §3.3)", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		Equal(Rules.StarPhase("TBar"), 1)
		Equal(Rules.StarPhase("Cafe"), 3)
		Equal(Rules.GrandPhase("Rental"), 33)
		Equal(Rules.NextStarIn(0, 0), 5, "accueil : 1re étoile au niveau 5")
		Equal(Rules.NextStarIn(5, 0), 5, "juste après une étoile : 5 niveaux")
		Equal(Rules.NextStarIn(3, 0), 2)
		Equal(Rules.NextStarIn(0, 1), 1, "téléski : étoile au niveau 1")
		Equal(Rules.NextStarIn(1, 1), 5)
		Equal(Rules.NextGrandAt(0, 0), 50)
		Equal(Rules.NextGrandAt(8, 8), 58)
		Equal(Rules.NextGrandAt(7, 8), 8)
		Equal(Rules.GrandDecor(1), "fanions")
		Equal(Rules.GrandDecor(8), "couronne de Steve")
		Equal(Rules.GrandDecor(9), "fanions", "au-delà : en boucle")
		Equal(Rules.LineName("TBar"), "Téléski")
		Equal(Rules.LineName("?"), "")
	end)

	test("« Acheter tout » (U8) et jalons (U9)", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		Equal(Rules.BuyAll(12, 747_000, 2), "12 niveaux · +12,4 K €/s · 2 ★")
		Equal(Rules.BuyAll(3, 5_500, 0), "3 niveaux · +92 €/s")
		local title, text = Rules.Milestone(500, "Summit")
		Equal(title, "500e achat !")
		Equal(text, "Coffre du sommet offert")
		local _, none = Rules.Milestone(100, "Inconnu")
		Equal(none, "")
		local Strings = clientModule("Strings")
		if Strings then
			for key, value in Strings.Joy do
				if typeof(value) == "string" then
					True(not string.find(string.lower(value), "plus que", 1, true), `{key} : aucun « plus que n »`)
					True(not string.find(value, "%d+ ?s restantes?"), `{key} : aucun compte à rebours`)
				end
			end
		end
	end)

	test("événements : nettoyage et niveau du moment", function()
		local Rules = clientModule("PurchaseJoyRules")
		if Rules == nil then
			return
		end
		Nil(Rules.Clean(nil))
		Nil(Rules.Clean({ kind = "LevelUp" }), "genre d'un autre module : ignoré")
		local e =
			Rules.Clean({ kind = "EndlessLevel", line = "TBar", level = 12.7, gainCentsPerMin = 0 / 0, star = true })
		True(e ~= nil)
		if e then
			Equal(e.level, 12, "entier")
			Equal(e.gain, 0, "NaN -> 0")
			Equal(Rules.Moment(e), 2, "étoile : niveau 2")
		end
		local grand = Rules.Clean({ kind = "EndlessLevel", grand = 3 })
		if grand then
			Equal(Rules.Moment(grand), 3)
		end
		local server = Rules.Clean({ kind = "Bought", moment = 2, gainCentsPerMin = 100 })
		if server then
			Equal(Rules.Moment(server), 2, "le serveur décide")
		end
		local plain = Rules.Clean({ kind = "Bought", moment = 9 })
		if plain then
			Equal(Rules.Moment(plain), 1, "valeur hors bornes : repli")
		end
		for _, kind in { "RenownTier", "ChaletPiece", "ChaletStyle", "Exception" } do
			local big = Rules.Clean({ kind = kind })
			if big then
				Equal(Rules.Moment(big), 3, kind)
			end
		end
	end)

	test("plaques des chalets 2 et 3 : noms français (QA M2)", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		for _, id in { "Refuge_1", "Refuge_4", "Refuge_7", "Lake_1", "Lake_6" } do
			local name = Strings.PadName(id)
			True(not string.find(name, "_", 1, true), `{id} : {name}`)
			True((utf8.len(name) or 99) <= 20, `{id} : 20 caractères au plus`)
		end
		Equal(Strings.PadName("Refuge_2"), "Refuge : murs")
		Equal(Strings.PadName("Lake_3"), "Lac : verrière")
		Equal(Strings.PadName("Lake_9"), "Lake_9", "morceau inconnu : identifiant (aucune erreur)")
		for _, code in { "Locked", "Owned", "Funds", "TooFar", "NotOwner", "Maintenance" } do
			True(typeof(Strings.Chalets.Errors[code]) == "string", `refus ChaletStyle {code} traduit (QA M3)`)
		end
	end)

	test("migration carnet : encre selon le fond (CarnetRules)", function()
		local Rules = clientModule("CarnetRules")
		local Theme = clientModule("Theme")
		local CarnetTheme = clientModule("CarnetTheme")
		if Rules == nil or Theme == nil or CarnetTheme == nil then
			return
		end
		local night = Theme.Colors
		local K = CarnetTheme.Colors
		Equal(Rules.TextRole(night.Snow, night), "Ink")
		Equal(Rules.TextRole(night.Frost, night), "InkSoft")
		Equal(Rules.TextRole(night.Pine, night), "ForestInk")
		Nil(Rules.TextRole(K.Ink, night), "couleur déjà du carnet : inchangée")
		Equal(Rules.InkFor("Ink", K.Paper), K.Ink, "encre foncée sur le papier")
		Equal(Rules.InkFor("Ink", K.Leather), CarnetTheme.LightInks.Ink, "encre claire sur le cuir")
		Equal(Rules.InkFor("Ink", nil), K.Ink, "fond inconnu : page de papier")
		Equal(Rules.Background(night.Night, night), K.Paper)
		Equal(Rules.Background(night.Wood, night), K.Leather)
		True(Rules.IsDark(K.Leather) and not Rules.IsDark(K.Paper))
		for key, value in night do
			True(CarnetTheme.FromNight[key] ~= nil, `FromNight.{key} existe (mêmes clés que Theme.Colors)`)
			local _ = value
		end
	end)
end
