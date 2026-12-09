--!strict
-- MenusV2.spec : menus v2 (DEC-113, docs/ui/MENUS_V2.md) : règles PURES de UI/MenuRules (glyphe du bouton Fermer selon l'entrée, onglet voisin en boucle qui saute les onglets cachés, voyants, son de survol, largeur des onglets, aides de touches, mission mise en avant du carnet, texte riche des étapes), contrastes des jetons du tableau de bois (CarnetTheme.Board) et textes (Strings.MenusV2). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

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
	if found == nil and name == "Strings" then
		found = ServerStorage:FindFirstChild("ClientStrings")
	end
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[MenusV2.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function luminance(color: Color3): number
	local function channel(c: number): number
		return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

local function contrast(a: Color3, b: Color3): number
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

return function(test: TestKit.TestFn)
	test("bouton Fermer : Rond à la manette, Retour arrière au clavier, croix seule au toucher", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		Equal(Rules.CloseGlyph("Gamepad"), "PadB", "manette")
		Equal(Rules.CloseGlyph("KeyboardMouse"), "Backspace", "clavier (Échap réservé par Roblox)")
		Equal(Rules.CloseGlyph("Touch"), "Cross", "toucher")
		Equal(Rules.CloseGlyph(nil), "Backspace", "appareil inconnu : clavier")
	end)

	test("onglets de Ma station : ordre, boucle L1 / R1, onglets cachés sautés", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		local tabs = Rules.StationTabs
		Equal(table.concat(tabs, ","), "Board,Guide,Tree,Crew,Summit,Village,Styles", "ordre (Station d'abord)")
		local hidden = { Summit = true, Village = true, Styles = true }
		local function shown(index: number): boolean
			return not hidden[tabs[index]]
		end
		Equal(Rules.Neighbour(#tabs, 1, 1, shown), 2, "R1 depuis Station : Guide")
		Equal(
			Rules.Neighbour(#tabs, 4, 1, shown),
			1,
			"R1 depuis Équipe : retour à Station (Chalet, Village, Styles cachés)"
		)
		Equal(Rules.Neighbour(#tabs, 1, -1, shown), 4, "L1 depuis Station : Équipe")
		hidden.Village = nil
		Equal(Rules.Neighbour(#tabs, 4, 1, shown), 6, "Village ouvert : R1 depuis Équipe")
		Equal(
			Rules.Neighbour(#tabs, 3, 1, function(): boolean
				return false
			end),
			3,
			"aucun autre onglet visible : on reste"
		)
		Equal(table.concat(Rules.JournalTabs, ","), "Story,Souvenirs,Letter", "onglets du carnet")
	end)

	test("voyants : arrondi, au moins 1 pour une valeur positive, bornes", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Segments(82, 100, 10), 8, "82 -> 8")
		Equal(Rules.Segments(85, 100, 10), 9, "85 -> 9 (arrondi)")
		Equal(Rules.Segments(2, 100, 10), 1, "valeur positive : au moins 1")
		Equal(Rules.Segments(0, 100, 10), 0, "0 -> 0")
		Equal(Rules.Segments(140, 100, 10), 10, "plafonné")
		Equal(Rules.Segments(-5, 100, 10), 0, "négatif")
		Equal(Rules.Segments(0 / 0, 100, 10), 0, "NaN")
		Equal(Rules.Segments("x", 100, 10), 0, "pas un nombre")
		Equal(Rules.SegmentRole(true, true, true), "Weak", "le plus faible l'emporte")
		Equal(Rules.SegmentRole(false, true, false), "Focus", "lieu mis en avant")
		Equal(Rules.SegmentRole(false, false, true), "Top", "palier maximal")
		Equal(Rules.SegmentRole(false, false, false), "Normal", "normal")
	end)

	test("survol : son au plus toutes les 80 ms, jamais sur un bouton désactivé, plus doux", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		True(Rules.HoverSoundAllowed(nil, 10, false), "premier survol")
		True(not Rules.HoverSoundAllowed(10, 10.05, false), "trop tôt")
		True(Rules.HoverSoundAllowed(10, 10.08, false), "80 ms plus tard")
		True(not Rules.HoverSoundAllowed(nil, 10, true), "désactivé")
		Equal(Rules.HoverIn, 0.08, "soulèvement en 0,08 s")
		True(Rules.HoverVolume < 1, "son de survol plus doux que le déplacement de sélection")
		True(Rules.PressScale < 1 and Rules.HoverScale > 1, "pression et survol")
	end)

	test("largeur des onglets : selon le texte, réduites ensemble, jamais sous le minimum", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		local few = Rules.TabWidths({ "Station", "Guide", "Arbre", "Équipe" }, 560, 6, 72, 140)
		local total = 0
		for _, width in few do
			total += width
		end
		True(total + 3 * 6 <= 560, "4 onglets tiennent")
		True(few[1] > few[2], "Station plus large que Guide")
		local many =
			Rules.TabWidths({ "Station", "Guide", "Arbre", "Équipe", "Chalet", "Village", "Styles" }, 480, 6, 72, 140)
		for index, width in many do
			True(width >= 72, `onglet {index} au minimum`)
		end
	end)

	test("aides de touches : Damer seulement prêt, Arbre L2 / R2 + Triangle, Fermer toujours", function()
		local Rules = clientModule("MenuRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local words = Strings.MenusV2.Hints
		local function texts(hints: { any }): string
			local out = {}
			for _, hint in hints do
				table.insert(out, hint.text)
			end
			return table.concat(out, "|")
		end
		Equal(texts(Rules.StationHints("Board", true, words)), "Onglets|Damer|Fermer", "Station, dameuse prête")
		Equal(texts(Rules.StationHints("Board", false, words)), "Onglets|Fermer", "Station, pas de dameuse")
		Equal(texts(Rules.StationHints("Tree", false, words)), "Onglets|Choisir|Sapins|Prochain achat|Fermer", "Arbre")
		local close = Rules.StationHints("Guide", false, words)
		local last = close[#close]
		Equal(table.concat(Rules.HintKeys(last, "Gamepad"), ","), "ButtonB", "Fermer : Rond")
		Equal(table.concat(Rules.HintKeys(last, "KeyboardMouse"), ","), "Backspace", "Fermer : Retour arrière")
		Equal(#Rules.HintKeys(last, "Touch"), 0, "rien au toucher")
		local journal = Rules.JournalHints(true, false, words)
		True(#journal == 4, "carnet : onglets, défiler, Y aller, fermer")
		Equal(journal[3].pads[1], "ButtonX", "Y aller : Carré")
		Equal(table.concat(journal[1].keys, ","), "Left,Right", "onglets au clavier : flèches")
		local words2 = { Choose = "Choisir", Later = "Plus tard", Close = "Fermer" }
		Equal(texts(Rules.GiftHints(true, words2)), "Choisir|Plus tard", "cadeau prêt : Rond = plus tard")
		Equal(texts(Rules.GiftHints(false, words2)), "Choisir|Fermer", "cadeau déjà pris : Rond = fermer")
		local map = Rules.MapHints({ Goto = "Y aller", Wheel = "molette", Scroll = "défiler", Close = "Fermer" })
		Equal(texts(map), "Y aller|défiler|Fermer", "carte")
		Equal(table.concat(Rules.HintKeys(map[3], "KeyboardMouse"), ","), "Backspace", "carte : Retour arrière")
	end)

	test("carnet : mission mise en avant (principale ouverte, sinon la 1re ouverte, sinon rien)", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		local specs = {
			A = { chapter = 2 },
			S = { chapter = 2, secret = true },
			B = { chapter = 2 },
			Z = { chapter = 3 },
		}
		local function isMain(spec: any): boolean
			return not spec.secret and spec.optional ~= true
		end
		local order = { "A", "S", "B", "Z" }
		Equal(Rules.FeaturedMission(order, { A = "Done", S = "Open", B = "Open" }, specs, 2, isMain), "B", "principale")
		Equal(Rules.FeaturedMission(order, { A = "Done", S = "Open" }, specs, 2, isMain), "S", "secrète seule ouverte")
		Equal(Rules.FeaturedMission(order, { A = "Done", Z = "Open" }, specs, 2, isMain), nil, "autre chapitre")
	end)

	test("étapes : barré + (fait), gras + en cours, texte échappé", function()
		local Rules = clientModule("MenuRules")
		if Rules == nil then
			return
		end
		Equal(Rules.StepMarkup("Pose", "Done", "fait", "en cours", "74500C"), "<s>Pose</s>  (fait)", "faite")
		Equal(
			Rules.StepMarkup("Achète", "Current", "fait", "en cours", "74500C"),
			'<b>Achète</b>  <font color="#74500C">— en cours</font>',
			"en cours"
		)
		Equal(Rules.StepMarkup("A & <B>", "Todo", "fait", "en cours", "74500C"), "A &amp; &lt;B&gt;", "échappé")
		Equal(Rules.Multiplier(1.15), "1,15", "attrait")
		Equal(Rules.Multiplier(nil), "1,00", "attrait absent")
	end)

	test("tableau de bois : contrastes et textes", function()
		local Theme = clientModule("CarnetTheme")
		local Strings = clientModule("Strings")
		if Theme == nil or Strings == nil then
			return
		end
		local B, K = Theme.Board, Theme.Colors
		True(contrast(K.Stitch, B.Plank) >= 4.5, "fil sur la planche")
		True(contrast(K.BrassLight, B.Plank) >= 4.5, "laiton clair sur la planche")
		True(contrast(K.Stitch, B.HeaderPlank) >= 4.5, "titre crème sur la planche du haut")
		True(contrast(B.Chalk, B.Slate) >= 4.5, "craie sur l'ardoise")
		True(contrast(K.Stitch, B.Alert) >= 4.5, "cartouche « à améliorer »")
		True(contrast(K.Ink, B.Enamel) >= 4.5, "encre sur l'émail")
		True(contrast(K.Stitch, B.TabWood) >= 4.5, "onglet inactif")
		local M = Strings.MenusV2
		Equal(M.Close, "Fermer", "Fermer")
		Equal(M.Station.Title, "MA STATION", "titre gravé")
		Equal(M.Journal.Title, "Quêtes", "titre du carnet")
		Equal(M.Journal.Stamps.Open, "EN COURS", "tampon")
		Equal(M.Map.Title, "Carte", "titre de la carte")
		True(M.English.Map ~= nil, "carte : anglais prévu")
		True(M.English ~= nil and M.English.Close == "Close", "anglais prévu")
		for _, value in { M.Station.Bulletin, M.Journal.LetterTitle, M.Hints.Replay } do
			True(string.find(value, "Émile") == nil, "Steve, pas Émile (DEC-112)")
		end
	end)
end
