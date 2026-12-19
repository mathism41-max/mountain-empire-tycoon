--!strict
-- Motion.spec : lot G2 (docs/gemini/PLAN_INTEGRATION_V2.md §1) : règles PURES des animations d'interface (UI/MotionRules) : courbes d'accélération, valeurs intermédiaires du compteur dans les deux sens, formateur INJECTÉ (Format.Money, pas de 2e formateur), durée selon l'écart, arc de Bézier, conversion sous UIScale, décalage et mode du glissement (rangement automatique, fondu), mode calme. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Module client cherché dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function rulesModule(): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild("MotionRules") else nil
	if found == nil or not found:IsA("ModuleScript") then
		error("UI/MotionRules introuvable (src/client/UI doit être mappé dans test.project.json)")
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = rulesModule()

	test("courbes : bornes, milieu, alpha hors de [0,1] et NaN bornés", function()
		Equal(R.QuadOut(0), 0)
		Equal(R.QuadOut(1), 1)
		Near(R.QuadOut(0.5), 0.75, 1e-9)
		Equal(R.QuadOut(-3), 0)
		Equal(R.QuadOut(7), 1)
		Equal(R.QuadOut(0 / 0), 1, "NaN termine l'animation")
		Near(R.SineIn(0), 0, 1e-9)
		Near(R.SineIn(1), 1, 1e-9)
		True(R.SineIn(0.5) < 0.5, "SineIn accélère : moins de la moitié du chemin à mi-temps")
	end)

	test("compteur : valeurs entières intermédiaires, montée et descente, arrivée exacte", function()
		Equal(R.CountValue(0, 1000, 0), 0)
		Equal(R.CountValue(0, 1000, 0.5), 750)
		Equal(R.CountValue(0, 1000, 0.5, true), 500, "vitesse constante : argent qui rentre en continu")
		Equal(R.CountValue(0, 1000, 1, true), 1000)
		Equal(R.CountValue(0, 1000, 1), 1000)
		Equal(R.CountValue(0, 1000, 2), 1000)
		Equal(R.CountValue(5000, 2000, 0.5), 2750, "achat : le solde descend")
		Equal(R.CountValue(5000, 2000, 1), 2000)
		Equal(R.CountValue(0, 3, 0.1), 1, "arrondi à l'entier le plus proche")
		Equal(R.CountValue(10, 10, 0.4), 10)
		local last = -1
		for i = 0, 20 do
			local v = R.CountValue(0, 12345, i / 20)
			True(v >= last, `jamais de recul pendant la montée (étape {i})`)
			Equal(v, math.floor(v), "toujours un entier")
			last = v
		end
	end)

	test("formateur injecté : Format.Money au solde, aucun autre formateur d'argent", function()
		Equal(R.CountText(0, 125050, 1, Format.Money), Format.Money(125050))
		Equal(R.CountText(0, 1000, 0.5, Format.Money), Format.Money(750))
		Equal(
			R.CountText(0, 40, 1, function(n: number): string
				return `{n} XP`
			end),
			"40 XP"
		)
		Equal(R.FormaterCentimes, nil, "le formateur de Gemini n'est pas repris")
	end)

	test("durée du défilement : base, plafond, écart nul, valeurs folles", function()
		Equal(R.CountDuration(100, 100), 0)
		Equal(R.CountDuration(0, 500), R.CountBase, "petit gain : durée de base (0,45 s)")
		Equal(R.CountDuration(0, 10000), R.CountBase)
		Near(R.CountDuration(0, 100000), R.CountBase + 0.15, 1e-9)
		Equal(R.CountDuration(0, 1e12), R.CountMax, "gros achat : jamais plus que le plafond")
		Equal(R.CountDuration(1e12, 0), R.CountMax, "même règle en descente")
		Equal(R.CountDuration(0, math.huge), R.CountMax)
		Equal(R.CountDuration(0, 0 / 0), 0)
		Equal(R.CountDuration(0, 500, 0.2, 0.1), 0.2, "plafond jamais sous la base")
	end)

	test("arc : sommet au-dessus du point le plus haut, extrémités exactes", function()
		local a, b = Vector2.new(100, 400), Vector2.new(300, 200)
		local control = R.ArcControl(a, b, 160)
		Equal(control, Vector2.new(200, 40))
		Equal(R.ArcControl(a, b, -50), Vector2.new(200, 200), "hauteur négative bornée à 0")
		Equal(R.Bezier(a, control, b, 0), a)
		Equal(R.Bezier(a, control, b, 1), b)
		local mid = R.Bezier(a, control, b, 0.5)
		Near(mid.X, 200, 1e-6)
		Near(mid.Y, 0.25 * 400 + 0.5 * 40 + 0.25 * 200, 1e-6)
		Equal(R.Bezier(a, control, b, 5), b, "t borné")
	end)

	test("repère local sous UIScale (échelle PS5) : division par l'échelle, jamais par 0", function()
		Equal(R.ToLocal(Vector2.new(300, 200), Vector2.new(100, 0), 2), Vector2.new(100, 100))
		Equal(R.ToLocal(Vector2.new(50, 50), Vector2.new(0, 0), 1), Vector2.new(50, 50))
		Near(R.ToLocal(Vector2.new(1, 1), Vector2.new(0, 0), 0).X, 100, 1e-3, "échelle 0 bornée à 0,01")
		Equal(R.ToLocal(Vector2.new(5, 5), Vector2.new(0, 0), 0 / 0), Vector2.new(5, 5), "NaN : échelle 1")
	end)

	test("glissement : décalage de départ selon la direction du mouvement", function()
		local function pair(direction: string, distance: number): { number }
			local x, y = R.SlideOffset(direction, distance)
			return { x, y }
		end
		local up, down, left, right = pair("Up", 48), pair("Down", 48), pair("Left", 48), pair("Right", 48)
		Equal(up[1], 0)
		Equal(up[2], 48, "« Up » part d'en dessous et monte")
		Equal(down[2], -48)
		Equal(left[1], 48)
		Equal(right[1], -48)
		local negative = pair("Up", -10)
		Equal(negative[2], 0, "distance négative bornée à 0")
	end)

	test("mode du glissement : rangement automatique et calme = fondu ou rien", function()
		Equal(R.SlideMode(false, false, false), "Offset")
		Equal(R.SlideMode(false, true, false), "Offset")
		Equal(R.SlideMode(true, false, false), "None", "UIListLayout : Position réécrite, on ne glisse pas")
		Equal(R.SlideMode(true, true, false), "Fade", "CanvasGroup sous rangement : fondu")
		Equal(R.SlideMode(false, false, true), "None", "Réduire les mouvements : rien ne bouge")
		Equal(R.SlideMode(false, true, true), "Fade", "Réduire les mouvements : fondu au plus")
	end)

	test("mode calme : réglage de Roblox OU confort du joueur", function()
		Equal(R.IsCalm(false, false, "Full"), false)
		Equal(R.IsCalm(false, false, "Reduced"), false)
		Equal(R.IsCalm(true, false, "Full"), true, "Réduire les mouvements de Roblox")
		Equal(R.IsCalm(false, true, "Full"), true, "Confort : réduire les secousses")
		Equal(R.IsCalm(false, false, "Off"), true, "Effets d'action désactivés")
		Equal(R.IsCalm(false, false, nil), false)
	end)
end
