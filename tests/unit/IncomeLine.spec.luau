--!strict
-- IncomeLine.spec : gains par minute sous l'argent (DEC-162, 2026-12-12 ; UI/IncomeLineRules) : texte « 0 €/min » et « +X €/min », effet SEULEMENT à la hausse (sommet, seuil, attente entre deux effets, retour du sommet après une baisse), regard en « réduire les mouvements », 2e rangée du haut sous la ligne. Propriétaire : lead-luau-developer (demande ui-ux).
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
	test("Text : 0 €/min au début, +X €/min ensuite, valeurs méfiantes", function()
		local Rules = clientModule("IncomeLineRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Text(0), "0 €/min", "zéro sans « + »")
		Equal(Rules.Text(nil), "0 €/min", "absent : zéro")
		Equal(Rules.Text(0 / 0), "0 €/min", "NaN : zéro")
		Equal(Rules.Text(-40), "0 €/min", "négatif : zéro")
		Equal(Rules.Text(12), "+12 €/min")
		Equal(Rules.Text(12450), "+12,4 K €/min", "court dès 1 000 € (Format.MoneyShort, DEC-144)")
		Equal(Rules.Text(12.9), "+12 €/min", "arrondi vers le bas")
		True(string.find(Rules.Text(1250000), "M", 1, true) ~= nil, "court au-delà du million")
		Equal(Rules.GainText(40), "+40 €/min")
		Equal(Rules.GainText(0), "", "pas de gain : rien")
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
		Equal(change.gain, 6, "« +6 €/min »")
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
		Equal(Rules.Threshold(0), 1, "au début : 1 € suffit")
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
		local incomeBottom = big.money.y
			+ Z.MoneyHeight
			+ (Z.MoneyTabHeight - Z.TabOverlap)
			+ Z.IncomeGap
			+ Z.IncomeHeight
		True(big.reputation.y >= incomeBottom, "réputation sous les gains par minute")
		True(big.level.y >= incomeBottom, "niveau sous les gains par minute")
		local tv = Rules.TopRow(1920, 1080, 1.5, nil)
		Equal(tv.stacked, false, "télé 1080p : réputation et niveau restent en haut à droite")
	end)
end
