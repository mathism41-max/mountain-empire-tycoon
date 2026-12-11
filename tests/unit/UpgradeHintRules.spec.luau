--!strict
-- UpgradeHintRules.spec : règles pures de la flèche verte du nouveau début, lot 3 (UI/UpgradeHintRules, docs/ui/NOUVEAU_DEBUT_FLECHE.md §8) : pastille « 9+ », lecture méfiante des attributs Hint*, état de la flèche (suggestion > Réveil > payable), invite « Améliorer » au Réveil, étincelles en « réduire les mouvements ». Propriétaire : lead-luau-developer (demande ui-ux).
-- À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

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

-- Attributs d'un modèle simulés (lecture `get(name)`).
local function getter(values: { [string]: any }): (string) -> any
	return function(name: string): any
		return values[name]
	end
end

local GOOD = { HintPad = "Welcome2", HintLine = "Ads", HintStep = 2, HintCents = 1700, HintState = "Pulse" }

local function with(changes: { [string]: any }): { [string]: any }
	local out = table.clone(GOOD)
	for key, value in changes do
		out[key] = if value == "none" then nil else value
	end
	return out
end

return function(test: TestKit.TestFn)
	local Rules = clientModule("UpgradeHintRules")

	test("UpgradeHintRules : module trouvé", function()
		True(Rules ~= nil, "UI/UpgradeHintRules présent (synchronisé par Rojo)")
	end)
	if Rules == nil then
		return
	end

	test("pastille : 0 / 1 / 9 / 10 / NaN", function()
		Equal(Rules.BadgeText(0), "", "0 : cachée")
		Equal(Rules.BadgeText(1), "1", "1")
		Equal(Rules.BadgeText(9), "9", "9")
		Equal(Rules.BadgeText(10), "9+", "10 : 9+")
		Equal(Rules.BadgeText(0 / 0), "", "NaN : cachée")
		Equal(Rules.BadgeText(-3), "", "négatif : cachée")
		Equal(Rules.BadgeText("4"), "", "texte : cachée")
		Equal(Rules.BadgeText(math.huge), "", "infini : cachée")
		local badge = Rules.Badge(12.7)
		Equal(badge.count, 12, "Badge : nombre entier")
		Equal(badge.text, "9+", "Badge : texte 9+")
		Equal(Rules.Badge(0 / 0).count, 0, "Badge NaN : 0")
	end)

	test("Read : suggestion valide, refus d'un état inconnu ou d'un prix négatif", function()
		local hint = Rules.Read(getter(GOOD))
		True(hint ~= nil, "suggestion complète lue")
		if hint then
			Equal(hint.pad, "Welcome2", "pad")
			Equal(hint.line, "Ads", "ligne")
			Equal(hint.step, 2, "pastille")
			Equal(hint.cents, 1700, "prix")
			Equal(hint.state, "Pulse", "état")
		end
		Nil(Rules.Read(getter(with({ HintState = "Blink" }))), "état inconnu refusé")
		Nil(Rules.Read(getter(with({ HintState = 3 }))), "état non texte refusé")
		Nil(Rules.Read(getter(with({ HintCents = -1 }))), "prix négatif refusé")
		Nil(Rules.Read(getter(with({ HintCents = 0 / 0 }))), "prix NaN refusé")
		Nil(Rules.Read(getter(with({ HintStep = 0 }))), "pastille 0 refusée")
		Nil(Rules.Read(getter(with({ HintPad = "none" }))), "pas de plaque : rien")
		Nil(Rules.Read(getter(with({ HintPad = "Wel come" }))), "identifiant mal formé refusé")
		Nil(Rules.Read(getter(with({ HintLine = string.rep("A", 41) }))), "ligne trop longue refusée")
		local floored = Rules.Read(getter(with({ HintStep = 3.6 })))
		Equal(if floored then floored.step else nil, 3, "pastille arrondie vers le bas")
	end)

	test("ArrowState : suggestion > Réveil > payable", function()
		local hint = Rules.Read(getter(with({ HintState = "Grey" })))
		Equal(Rules.ArrowState(hint, 0, true), "Grey", "suggestion : son état, même au Réveil")
		Equal(Rules.ArrowState(hint, 5, false), "Grey", "suggestion : son état, même payable")
		Nil(Rules.ArrowState(nil, 5, true), "Réveil sans suggestion : aucune flèche")
		Equal(Rules.ArrowState(nil, 1, false), "Normal", "après le Réveil, payable : verte")
		Nil(Rules.ArrowState(nil, 0, false), "rien de payable : aucune flèche")
		Nil(Rules.ArrowState(nil, 0 / 0, false), "NaN : aucune flèche")
	end)

	test("PromptAllowed : Réveil seulement sur l'objet suggéré", function()
		Equal(Rules.PromptAllowed("Awakening", false), false, "Réveil, objet non suggéré : pas d'invite")
		Equal(Rules.PromptAllowed("Awakening", true), true, "Réveil, objet suggéré : invite")
		Equal(Rules.PromptAllowed("FreeBuild", false), true, "après le Réveil : invite")
	end)

	test("LineIndex et regards (réduire les mouvements)", function()
		Equal(Rules.LineIndex({ "Ads", "Transport", "Partners" }, "Transport"), 2, "ligne conseillée : rang 2")
		Nil(Rules.LineIndex({ "Ads" }, "Motor"), "ligne absente")
		Nil(Rules.LineIndex({ "Ads" }, nil), "pas de ligne")
		local calm = Rules.ArrowLook("Pulse", true)
		Equal(calm.pulse, false, "calme : la flèche ne respire pas")
		Equal(calm.outline, true, "calme : contour gardé")
		Equal(calm.outlineBreathes, false, "calme : contour fixe")
		local grey = Rules.ArrowLook("Grey", false)
		Equal(grey.green or grey.outline, false, "grise : ni vert ni contour")
		Equal(Rules.BurstLook(true).sparks, 0, "calme : aucune étincelle")
		True(Rules.BurstLook(true).flashSeconds <= 0.15, "calme : éclat de 0,15 s au plus")
		True(Rules.BurstLook(false).sparks > 0, "normal : étincelles")
	end)
end
