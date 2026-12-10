--!strict
-- SubtitlesPrompts.spec : sous-titres façon cinéma (UI/SubtitleRules) et invite au-dessus de l'objet (UI/WorldPromptRules), demandes du créateur après son test PS5 du 2026-12-10. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécification : docs/ui/SOUS_TITRES_ET_INVITES.md.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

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
		warn(
			`[SubtitlesPrompts.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local Sub = clientModule("SubtitleRules")
	local WP = clientModule("WorldPromptRules")
	if Sub == nil or WP == nil then
		return
	end

	-- ===== Sous-titres =====

	test("Split : nom du personnage séparé de la ligne", function()
		local name, line = Sub.Split("Marcel : Le vieux télésiège de Steve… Trente ans qu'il dort.")
		Equal(name, "Marcel")
		Equal(line, "Le vieux télésiège de Steve… Trente ans qu'il dort.")
		name, line = Sub.Split("Un client : « Au village, on dit qu'une bête énorme vit là-haut ! »")
		Equal(name, "Un client")
		Equal(line, "« Au village, on dit qu'une bête énorme vit là-haut ! »")
		name, line = Sub.Split("Firmin : Parfait ! Je reviendrai tous les jours, tu verras.")
		Equal(name, "Firmin")
	end)

	test("Split : pas de nom reconnu -> texte entier", function()
		local name, line = Sub.Split("Pose un télésiège neuf, puis achète ses sections.")
		Nil(name)
		Equal(line, "Pose un télésiège neuf, puis achète ses sections.")
		-- Deux-points dans la phrase, pas un nom (trop long, ponctuation) : gardé tel quel.
		name = Sub.Split("Il te reste une chose à faire avant ce soir, vraiment : damer la piste")
		Nil(name)
		name = Sub.Split("Réparé ! Bravo : c'est ton café")
		Nil(name)
		name = Sub.Split("« Bonjour » : dit-il")
		Nil(name)
		name = Sub.Split("Prix 20 : trop cher")
		Nil(name)
	end)

	test("Durée inchangée : 2 s + longueur / 14, entre 5 et 10 s", function()
		Equal(Sub.Duration("Court."), 5)
		local ninety = string.rep("a", 90)
		TestKit.Near(Sub.Duration(ninety), 2 + 90 / 14, 1e-6)
		Equal(Sub.Duration(string.rep("a", 400)), 10)
		-- Caractères accentués comptés une fois (utf8.len).
		TestKit.Near(Sub.Duration(string.rep("é", 98)), 9, 1e-6)
	end)

	test("Largeur : bornée, panneaux des côtés libres", function()
		Equal(Sub.Width(1280), Sub.MaxWidth) -- 1280 - 500 = 780 -> 760
		Equal(Sub.Width(1280 / 1.2), math.floor(1280 / 1.2 - 2 * Sub.SideClear)) -- taille Télévision
		Equal(Sub.Width(500), Sub.MinWidth)
		Equal(Sub.Width(0 / 0), Sub.MaxWidth)
	end)

	test("Tailles : nom 20 / ligne 23 de référence, planchers 16 et 18 px écran (Play du 2026-12-10)", function()
		-- Télé 1080p (échelle 1,5) : tailles de base ; nom 30 px, ligne 34,5 px à l'écran.
		local line, name = Sub.Sizes(1.5)
		Equal(line, 23)
		Equal(name, 20)
		True(name * 1.5 >= 26 and line * 1.5 >= 26, "règle télé : ≥ 26 px à 1080p")
		-- Capture 1734 × 507 (échelle ≈ 0,66) : relevées au plancher, l'onglet du nom ≥ 14 px écran.
		line, name = Sub.Sizes(0.66)
		True(name * 0.66 >= 14 and name * 0.66 >= Sub.NameMinScreen - 1e-9, "nom lisible")
		True(line * 0.66 >= Sub.LineMinScreen - 1e-9, "ligne ≥ 18 px écran")
		True(line > name, "la ligne reste plus grande que le nom")
		-- Ligne jamais plus petite que le texte courant du HUD (CarnetTheme : Body 22, ligne fine 18), à toute échelle.
		for _, scale in { 0.4, 0.66, 1, 1.5, 3 } do
			local l = Sub.Sizes(scale)
			True(l >= 22, `ligne ≥ texte courant du HUD à l'échelle {scale}`)
		end
		-- Taille d'interface 50 % sur un petit écran (échelle 0,4) : planchers tenus.
		line, name = Sub.Sizes(0.4)
		True(name * 0.4 >= Sub.NameMinScreen - 1e-9 and line * 0.4 >= Sub.LineMinScreen - 1e-9)
		-- Valeurs absurdes : tailles de base.
		line, name = Sub.Sizes(0 / 0)
		Equal(line, 23)
		Equal(name, 20)
		line, name = Sub.Sizes(0)
		Equal(line, 23)
	end)

	test("Bas : marge seule sans obstacle", function()
		Equal(Sub.Bottom(1080, 1.5, 600, 1300, {}, 720), Sub.Margin)
	end)

	test("Bas : au-dessus de l'invite du bas qui croise la bande", function()
		-- Écran 1080 px de haut, échelle 1,5 ; invite dont le haut est à 1080 - 156 px (36 + 68 de référence).
		local top = 1080 - (36 + 68) * 1.5
		local bottom = Sub.Bottom(1080, 1.5, 600, 1300, { { left = 660, right = 1260, top = top } }, 720)
		Equal(bottom, 36 + 68 + Sub.Gap)
		-- Obstacle loin à droite (sac) : ignoré.
		Equal(Sub.Bottom(1080, 1.5, 600, 1300, { { left = 1500, right = 1800, top = 700 } }, 720), Sub.Margin)
	end)

	test("Bas : jamais plus haut que 45 % de l'écran", function()
		local bottom = Sub.Bottom(1080, 1.5, 600, 1300, { { left = 600, right = 1300, top = 50 } }, 720)
		Equal(bottom, math.floor(720 * Sub.MaxRise + 0.5))
	end)

	-- ===== Invite au-dessus de l'objet =====

	test("Choose : une seule invite, celle que Carré / E déclenche", function()
		Equal(WP.Choose({ Interact = true, Heritage = true }), "Interact")
		Equal(WP.Choose({ Heritage = true }), "Heritage")
		Nil(WP.Choose({}))
		Equal(WP.Choose({ Other = true }), "Other")
		Equal(WP.Choose({ Other = true, Heritage = true }), "Heritage")
	end)

	test("Rect : pointe en bas au centre", function()
		local minPoint, maxPoint = WP.Rect(Vector2.new(500, 400), Vector2.new(200, 80))
		Equal(minPoint, Vector2.new(400, 320))
		Equal(maxPoint, Vector2.new(600, 400))
	end)

	local function input(overrides: { [string]: any }): any
		local base = {
			hasAnchor = true,
			onScreen = true,
			min = Vector2.new(800, 400),
			max = Vector2.new(1100, 480),
			viewport = Vector2.new(1920, 1022),
			covered = false,
			enabled = true,
		}
		for key, value in overrides do
			(base :: any)[key] = value
		end
		return base
	end

	test("Want : au-dessus de l'objet seulement si tout tient", function()
		Equal(WP.Want(input({})), "World")
		Equal(WP.Want(input({ hasAnchor = false })), "Screen")
		Equal(WP.Want(input({ onScreen = false })), "Screen")
		Equal(WP.Want(input({ covered = true })), "Screen", "touche le HUD, une bulle ou les sous-titres")
		Equal(WP.Want(input({ enabled = false })), "Screen")
		-- Dans la marge de 5 % (zone sûre TV) : en bas de l'écran.
		Equal(WP.Want(input({ min = Vector2.new(50, 400) })), "Screen")
		Equal(WP.Want(input({ min = Vector2.new(800, 30) })), "Screen")
		Equal(WP.Want(input({ max = Vector2.new(1890, 480) })), "Screen")
		Equal(WP.Want(input({ max = Vector2.new(1100, 1000) })), "Screen")
	end)

	test("Settle : nouvelle cible tout de suite, sinon 0,3 s avant de changer", function()
		local mode, since = WP.Settle(nil, "World", nil, 10, false)
		Equal(mode, "World")
		Nil(since)
		mode, since = WP.Settle("World", "Screen", nil, 10, true)
		Equal(mode, "Screen", "nouvelle cible")
		mode, since = WP.Settle("World", "Screen", nil, 10, false)
		Equal(mode, "World", "pas encore")
		Equal(since, 10)
		mode, since = WP.Settle("World", "Screen", 10, 10.2, false)
		Equal(mode, "World")
		mode, since = WP.Settle("World", "Screen", 10, 10 + WP.Dwell, false)
		Equal(mode, "Screen")
		Nil(since)
		mode, since = WP.Settle("World", "World", 10, 11, false)
		Equal(mode, "World")
		Nil(since, "souhait revenu : compteur remis à zéro")
	end)

	test("AnchorY : au-dessus de l'objet, borné", function()
		Equal(WP.AnchorY(0, nil), WP.MinRise)
		Equal(WP.AnchorY(0, 4), 4 + WP.Lift)
		Equal(WP.AnchorY(0, 1), WP.MinRise, "petit objet : jamais dans les pieds")
		Equal(WP.AnchorY(10, 60), 10 + WP.MaxRise, "grand bâtiment : pas au toit")
	end)

	test("Device : d'après PreferredInput", function()
		Equal(WP.Device("Gamepad"), "Gamepad")
		Equal(WP.Device("MicroGamepad"), "Gamepad")
		Equal(WP.Device("Touch"), "Touch")
		Equal(WP.Device("KeyboardAndMouse"), "KeyboardMouse")
		Equal(WP.Device(nil), "KeyboardMouse")
	end)

	test("Overlap : marge comprise", function()
		True(WP.Overlap(Vector2.new(0, 0), Vector2.new(10, 10), Vector2.new(5, 5), Vector2.new(20, 20)))
		True(not WP.Overlap(Vector2.new(0, 0), Vector2.new(10, 10), Vector2.new(15, 0), Vector2.new(20, 10)))
		True(WP.Overlap(Vector2.new(0, 0), Vector2.new(10, 10), Vector2.new(15, 0), Vector2.new(20, 10), 6))
	end)

	-- Relecture QA du 2026-12-10 soir (docs/reports/qa-lots-soir-2026-12-10.md).
	test("S3-7 : Enabled écrit seulement quand notre souhait change", function()
		True(WP.WriteEnabled(false, true), "allumer")
		True(WP.WriteEnabled(true, false), "éteindre")
		True(not WP.WriteEnabled(true, true), "même souhait à chaque tick : rien n'est réécrit")
		True(not WP.WriteEnabled(false, false))
		-- Garde : éteinte par un autre module (UiHider) / rallumée par lui / notre propre écriture.
		Equal(WP.ExternalChange(true, false), "Hidden")
		Equal(WP.ExternalChange(false, true), "Shown")
		Nil(WP.ExternalChange(true, true), "notre écriture")
		Nil(WP.ExternalChange(false, false))
	end)

	test("S3-8 : la bande testée de sa place actuelle à sa place la plus basse", function()
		-- Écran de 720 px de haut, échelle 1 ; bande de 60 px montée de 100 px (au-dessus de l'invite du bas).
		local rootBottom = 720
		local raisedTop = rootBottom - (Sub.Margin + 100) - 60
		local a, b = Sub.SweptRect(Vector2.new(300, raisedTop), Vector2.new(400, 60), rootBottom, 1)
		Equal(a.Y, raisedTop, "haut : place actuelle")
		Equal(b.Y, rootBottom - Sub.Margin, "bas : place la plus basse")
		Equal(a.X, 300)
		Equal(b.X, 700)
		-- Invite flottante basse qui touchait la bande posée en bas : elle la touche encore (pas de saut).
		local pMin, pMax =
			Vector2.new(450, rootBottom - Sub.Margin - 40), Vector2.new(600, rootBottom - Sub.Margin - 10)
		True(WP.Overlap(pMin, pMax, a, b), "toujours couverte pendant la réplique")
		-- Bande à sa place la plus basse : rectangle = la bande elle-même.
		local lowTop = rootBottom - Sub.Margin - 60
		a, b = Sub.SweptRect(Vector2.new(300, lowTop), Vector2.new(400, 60), rootBottom, 1)
		Equal(a.Y, lowTop)
		Equal(b.Y, rootBottom - Sub.Margin)
		-- Échelle 1,5 : la marge suit l'échelle ; échelle invalide = 1.
		a, b = Sub.SweptRect(Vector2.new(0, 500), Vector2.new(100, 60), 1080, 1.5)
		Equal(b.Y, 1080 - Sub.Margin * 1.5)
		a, b = Sub.SweptRect(Vector2.new(0, 500), Vector2.new(100, 60), 720, 0 / 0)
		Equal(b.Y, 720 - Sub.Margin)
	end)

	test("S3-9 : repli de la touche sans police (formes dessinées)", function()
		Equal((WP.PadFallback("ButtonX")), "Square")
		Equal((WP.PadFallback("ButtonB")), "Circle")
		Equal((WP.PadFallback("ButtonA")), "Cross")
		Equal((WP.PadFallback("ButtonY")), "Triangle")
		local shape, text = WP.PadFallback("ButtonL1")
		Nil(shape)
		Equal(text, "L1")
		shape, text = WP.PadFallback("DPadUp")
		Nil(shape)
		Equal(text, "?", "nom trop long : jamais un texte qui déborde")
		for _, name in { "ButtonL1", "ButtonR2", "Thumbstick1" } do
			local _, short = WP.PadFallback(name)
			True(string.match(short, "^[%w%?]+$") ~= nil, `ASCII seulement ({name})`)
		end
	end)
end
