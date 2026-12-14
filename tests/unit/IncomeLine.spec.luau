--!strict
-- IncomeLine.spec : gains sous l'argent (DEC-162, par seconde depuis DEC-163, 2026-12-12 ; UI/IncomeLineRules) : texte « 0 €/s » et « +X €/s » (arrondi), gain des plaques (table absente), badge « ×2 », effet SEULEMENT à la hausse (sommet, seuil, attente entre deux effets, retour du sommet après une baisse), regard en « réduire les mouvements », 2e rangée du haut sous la ligne. Propriétaire : lead-luau-developer (demande ui-ux).
-- À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

-- Module client (src/client/UI) : ServerStorage.ClientUI (test.project.json) ou StarterPlayerScripts.Client.UI.
local function clientModule(name: string): any
	local folder: Instance? = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	test("PartyText : badge « Fête ×2 · m:ss » pendant la Fête seulement (test PS5 du 14/12)", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		Equal(Rules.PartyText(1_000 + 272, 1_000, 2), "Fête ×2 · 4:32")
		Equal(Rules.PartyText(1_000 + 0.2, 1_000, 2), "Fête ×2 · 0:01", "seconde entamée arrondie au-dessus")
		Equal(Rules.PartyText(1_000, 1_000, 2), "", "Fête finie")
		Equal(Rules.PartyText(0, 1_000, 2), "", "aucune Fête (attribut à 0)")
		Equal(Rules.PartyText(nil, 1_000, 2), "", "attribut absent")
		Equal(Rules.PartyText(0 / 0, 1_000, 2), "", "NaN")
		Equal(Rules.PartyText(2_000, 1_000, 1), "", "facteur ×1 : rien à dire")
		Equal(Rules.PartyText(1e12, 1_000, 2), "Fête ×2 · 99:59", "plafond d'affichage")
	end)

	test("Text : 0 €/s au début, +X €/s ensuite (DEC-163), valeurs méfiantes", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Text(0), "0 €/s", "zéro sans « + »")
		Equal(Rules.Text(nil), "0 €/s", "absent : zéro")
		Equal(Rules.Text(0 / 0), "0 €/s", "NaN : zéro")
		Equal(Rules.Text(-40), "0 €/s", "négatif : zéro")
		Equal(Rules.Text(30), "+0,5 €/s", "30 €/min = 0,5 €/s : 1 décimale sous 10 €/s")
		Equal(Rules.Text(120), "+2 €/s", "« ,0 » retiré")
		Equal(Rules.Text(594), "+9,9 €/s")
		Equal(Rules.Text(597), "+10 €/s", "9,95 arrondi passe à l'entier")
		Equal(Rules.Text(840), "+14 €/s", "entier à partir de 10 €/s")
		Equal(Rules.Text(1), "+0,1 €/s", "un vrai gain ne s'écrit jamais 0")
		Equal(Rules.Text(747000), "+12,4 K €/s", "court dès 1 000 €/s (Format.MoneyShort)")
		True(string.find(Rules.Text(75000000), "M", 1, true) ~= nil, "court au-delà du million")
		Equal(Rules.GainText(42), "+0,7 €/s")
		Equal(Rules.GainText(0), "", "pas de gain : rien")
		Equal(Rules.PerMinuteAmount(900), "15 €", "montant par seconde, sans « /s » (autres règles d'affichage)")
		Equal(Rules.PerMinuteAmount(40), "0,7 €")
		Equal(Rules.PerMinuteAmount(0), "", "rien : chaîne vide")
		Equal(Rules.PerMinuteAmount(0 / 0), "")
		Equal(Rules.RateAmount(2.44), "2,4 €")
		Equal(Rules.RateAmount(0.04), "0,1 €")
		Equal(Rules.RateAmount(0 / 0), "0 €")
	end)

	test("PadGain : gain des plaques avant l'achat, table absente ou incomplète (DEC-163)", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		Equal(Rules.PadGain(nil, "CafeCrepes"), 0, "table absente : pas de gain")
		Equal(Rules.PadGain({}, "CafeCrepes"), 0, "entrée absente : pas de gain")
		Equal(Rules.PadGain(table.freeze({ Other = 3 }), "CafeCrepes"), 0, "table gelée sans l'entrée : pas d'erreur")
		Equal(Rules.PadGain({ CafeCrepes = 0 }, "CafeCrepes"), 0, "zéro : pas de gain")
		Equal(Rules.PadGain({ CafeCrepes = 0 / 0 }, "CafeCrepes"), 0, "NaN : pas de gain")
		Equal(Rules.PadGain({ CafeCrepes = "2" }, "CafeCrepes"), 0, "pas un nombre : pas de gain")
		Equal(Rules.PadGain({ CafeCrepes = 0.5 }, "CafeCrepes"), 0.5, "fractions acceptées")
		Equal(Rules.PadGain({ CafeCrepes = 2 }, nil), 0, "identifiant absent")
		Equal(Rules.PadGainText(0.5), "+0,5 €/s")
		Equal(Rules.PadGainText(25), "+25 €/s")
		Equal(Rules.PadGainText(0), "", "zéro : prix seul")
		Equal(Rules.PadGainText(nil), "", "absent : prix seul")
	end)

	test("BoostText : badge du coup de pouce de l'ouverture (DEC-162)", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		Equal(Rules.BoostText(2), "×2")
		Equal(Rules.BoostText(1.8), "×1,8")
		Equal(Rules.BoostText(1.72), "×1,7", "1 décimale")
		Equal(Rules.BoostText(1), "", "×1 : pas de badge")
		Equal(Rules.BoostText(1.04), "", "arrondi à ×1 : pas de badge")
		Equal(Rules.BoostText(nil), "", "absent : pas de badge")
		Equal(Rules.BoostText(0 / 0), "", "NaN : pas de badge")
		Equal(Rules.BoostText(50), "", "valeur abîmée : pas de badge")
	end)

	test("Step : 1re valeur sans effet, puis le compteur part de zéro au 1er client", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		local state, change = Rules.Step(Rules.New(), 0, 0)
		Equal(change.kind, "First", "chargement : aucune fête")
		state, change = Rules.Step(state, 0, 1)
		Equal(change.kind, "Same")
		state, change = Rules.Step(state, 6, 2)
		Equal(change.kind, "Rise", "1er client qui paie : la hausse se voit")
		Equal(change.from, 0, "défile depuis zéro")
		Equal(change.to, 6)
		Equal(change.gain, 6, "« +0,1 €/s »")
		-- Profil chargé avec un revenu déjà là : affiché tel quel, sans effet.
		local _, loaded = Rules.Step(Rules.New(), 500, 0)
		Equal(loaded.kind, "First")
	end)

	test("Step : effet seulement à la hausse (baisse et petite hausse discrètes)", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		local state = Rules.Step(Rules.New(), 1000, 0)
		local change
		state, change = Rules.Step(state, 900, 1)
		Equal(change.kind, "Quiet", "baisse : sans effet")
		state, change = Rules.Step(state, 1040, 2)
		Equal(change.kind, "Quiet", "+4 % du sommet : sous le seuil de 5 %")
		state, change = Rules.Step(state, 1060, 3)
		Equal(change.kind, "Rise", "+6 % : fêté")
		Equal(change.gain, 60, "le « +Y » compte toute la hausse depuis le dernier sommet")
		Equal(change.from, 1040, "défile depuis la valeur affichée")
		-- Attente entre deux effets : la hausse suivante, trop tôt, est discrète ; elle s'ajoute à la prochaine.
		state, change = Rules.Step(state, 1200, 4)
		Equal(change.kind, "Quiet", "moins de 2,5 s après le dernier effet")
		state, change = Rules.Step(state, 1210, 3 + Rules.CooldownSeconds)
		Equal(change.kind, "Rise", "après l'attente : fêté")
		Equal(change.gain, 150, "hausses cumulées depuis le sommet de 1060")
		Equal(Rules.Threshold(0), 6, "au début : 0,1 €/s (6 €/min) suffit")
		Equal(Rules.Threshold(1000), 50, "ensuite : 5 % du sommet")
	end)

	test("Step : après une vraie baisse, la remontée se fête de nouveau", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		local state = Rules.Step(Rules.New(), 1000, 0)
		local change
		state, change = Rules.Step(state, 400, 10)
		Equal(change.kind, "Quiet")
		state, change = Rules.Step(state, 600, 15)
		Equal(change.kind, "Quiet", "remontée sous l'ancien sommet : sans effet")
		state = Rules.Step(state, 400, 10 + Rules.RelaxSeconds)
		Equal(state.peak, 400, "resté bas assez longtemps : nouveau sommet")
		state, change = Rules.Step(state, 700, 11 + Rules.RelaxSeconds)
		Equal(change.kind, "Rise", "la remontée se voit")
		Equal(change.gain, 300)
	end)

	test("Look : réduire les mouvements = fondu de couleur seulement", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		local calm = Rules.Look(true)
		Equal(calm.count, false, "calme : pas de défilement")
		Equal(calm.bounce, 1, "calme : pas de rebond")
		Equal(calm.float, false, "calme : rien ne flotte")
		Equal(calm.glow, false, "calme : pas d'éclat")
		True(calm.tintSeconds > 0, "calme : la teinte verte s'éteint en fondu")
		local normal = Rules.Look(false)
		True(normal.count and normal.float and normal.glow, "normal : défilement, « +Y », éclat")
		True(normal.bounce > 1 and normal.bounce <= 1.15, "rebond léger (≤ 15 %)")
		True(normal.bounceSeconds <= 0.35, "rebond court (registre Playful, ≤ 350 ms)")
	end)

	test("TopRow : la 2e rangée (écran étroit) passe sous la ligne des gains", function()
		local Rules = clientModule("CarnetRules")
		local Theme = clientModule("CarnetTheme")
		if Rules == nil or Theme == nil then
			return
		end
		local Z = Theme.Sizes
		local big = Rules.TopRow(1920, 1080, 3, nil)
		Equal(big.stacked, true)
		local incomeBottom = big.money.y + Z.MoneyHeight + Z.IncomeGap + Z.IncomeHeight
		True(big.reputation.y >= incomeBottom, "réputation sous les gains par seconde")
		True(big.level.y >= incomeBottom, "niveau sous les gains par seconde")
		local tv = Rules.TopRow(1920, 1080, 1.5, nil)
		Equal(tv.stacked, false, "télé 1080p : réputation et niveau restent en haut à droite")
	end)
end
