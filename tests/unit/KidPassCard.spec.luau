--!strict
-- KidPassCard.spec : carte du forfait de l'enfant côté interface (UI/KidPassCardRules, UI/Strings.KidPass, UI/WorldPromptRules) : prénom borné et repli, « La station de {joueur} » (jamais une station réelle, DEC-050), date en français (« 1er »), aide de fermeture par appareil, touches de retour (Rond, Échap, Retour arrière), code-barres stable, ordre des invites. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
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
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[KidPassCard.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = clientModule("KidPassCardRules")
	local Strings = clientModule("Strings")
	local P = clientModule("WorldPromptRules")
	if R == nil or Strings == nil or P == nil then
		return
	end
	local S = Strings.KidPass

	test("Textes de la carte présents", function()
		for _, key in { "Verb", "Title", "Kind", "NameLabel", "StationLabel", "DateLabel", "Station", "KidNoName" } do
			True(typeof(S[key]) == "string" and S[key] ~= "", `KidPass.{key}`)
		end
		Equal(#S.Months, 12, "12 mois")
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(S.Close[device]) == "string" and S.Close[device] ~= "", `Close.{device}`)
		end
		True(string.find(S.Station, "{name}", 1, true) ~= nil, "station = celle du joueur (DEC-050)")
	end)

	test("Prénom : nettoyé, borné, repli", function()
		Equal(R.KidName("Léo", "Petit skieur"), "Léo")
		Equal(R.KidName("  Inès ", "Petit skieur"), "Inès", "espaces retirés")
		Equal(R.KidName("", "Petit skieur"), "Petit skieur")
		Equal(R.KidName(nil, "Petit skieur"), "Petit skieur")
		Equal(R.KidName(42, "Petit skieur"), "Petit skieur", "pas une chaîne")
		local long = R.KidName("Éléonore-Héloïse-Clémence", "x")
		Equal(utf8.len(long), R.NameMax, "borné en caractères")
		True(utf8.len(long) ~= nil, "jamais coupé au milieu d'un accent")
	end)

	test("Station : toujours celle du joueur", function()
		Equal(R.StationText("Paul", S.Station, S.StationNoName), "La station de Paul")
		Equal(R.StationText("Alex", S.Station, S.StationNoName), "La station d'Alex", "élision")
		Equal(R.StationText("Émilie", S.Station, S.StationNoName), "La station d'Émilie", "élision, accent")
		Equal(R.StationText("hugo", S.Station, S.StationNoName), "La station de hugo", "h laissé tel quel")
		Equal(R.StationText("", S.Station, S.StationNoName), "Ta station")
		Equal(R.StationText(nil, S.Station, S.StationNoName), "Ta station")
		Equal(R.StationText("50%", S.Station, S.StationNoName), "La station de 50%", "caractères spéciaux intacts")
	end)

	test("Date en français", function()
		Equal(R.DateText(10, 12, 2026, S.Months, S.First), "10 décembre 2026")
		Equal(R.DateText(1, 1, 2027, S.Months, S.First), "1er janvier 2027")
		Equal(R.DateText(31, 8, 2027, S.Months, S.First), "31 août 2027")
		Equal(R.DateText(0, 12, 2026, S.Months, S.First), "", "jour 0")
		Equal(R.DateText(10, 13, 2026, S.Months, S.First), "", "mois 13")
		Equal(R.DateText(10.5, 12, 2026, S.Months, S.First), "", "jour non entier")
		Equal(R.DateText(0 / 0, 12, 2026, S.Months, S.First), "", "NaN")
		Equal(R.DateText(nil, 12, 2026, S.Months, S.First), "", "absent")
	end)

	test("Fermeture : Rond, Échap, Retour arrière libre", function()
		True(R.IsBack("ButtonB", false), "Rond")
		True(R.IsBack("ButtonB", true), "Rond même pris par l'interface (carte choisie)")
		True(R.IsBack("Escape", true), "Échap")
		True(R.IsBack("Backspace", false), "Retour arrière")
		True(not R.IsBack("Backspace", true), "Retour arrière dans une zone de texte")
		True(not R.IsBack("ButtonA", false), "Croix : passe par la carte choisie, pas ici")
		True(not R.IsBack("Space", false), "Espace")
		Equal(R.CloseHint("Gamepad", S.Close), S.Close.Gamepad)
		Equal(R.CloseHint("Touch", S.Close), S.Close.Touch)
		Equal(R.CloseHint("Inconnu" :: any, S.Close), "", "appareil inconnu : rien")
	end)

	test("Code-barres stable et borné", function()
		local a = R.Barcode("Léo10 décembre 2026", 40, 214)
		local b = R.Barcode("Léo10 décembre 2026", 40, 214)
		Equal(#a, #b, "même dessin pour le même forfait")
		local total = 0
		for index, width in a do
			Equal(width, b[index], `barre {index}`)
			True(width >= 2 and width <= 4, `largeur {index}`)
			total += 2 * width
		end
		True(total <= 214, "tient dans le cadre")
		True(#a >= 20, "assez de barres pour ressembler à un code")
	end)

	test("Mouvement : sortie plus courte que l'entrée, fondu court", function()
		True(R.ExitSeconds < R.EnterSeconds, "sortie plus courte")
		True(R.FadeSeconds <= 0.15, "Réduire les mouvements : fondu ≤ 0,15 s")
		True(math.abs(R.Tilt) <= 6, "un peu de travers, pas renversée")
		True(R.SwayDegrees <= 1, "main presque immobile")
	end)

	test("Invite : KidPass après Interact et Heritage", function()
		Equal(P.Choose({ KidPass = true }), "KidPass")
		Equal(P.Choose({ KidPass = true, Heritage = true }), "Heritage")
		Equal(P.Choose({ KidPass = true, Interact = true }), "Interact")
	end)
end
