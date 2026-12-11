--!strict
-- MenuBlur.spec : règles pures du flou derrière les menus (UI/MenuBlurRules ; demande du créateur du 2026-12-11).
-- Propriétaire : ui-ux (relecture lead-luau-developer). Spécification : docs/ui/MENU_BLUR.md.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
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
		warn(`[MenuBlur.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = clientModule("MenuBlurRules")
	if R == nil then
		return
	end

	test("aucun menu : aucun flou", function()
		Equal(R.Size(0, "Default", "Full"), 0)
		Equal(R.Size(-1, "Default", "Full"), 0)
		Equal(R.Size(0 / 0, "Default", "Full"), 0)
	end)

	test("deux menus ouverts : le flou ne s'empile pas", function()
		local one = R.Size(1, "Default", "Full")
		True(one > 0, "un menu : flou")
		Equal(R.Size(2, "Default", "Full"), one)
		Equal(R.Size(5, "Default", "Full"), one)
	end)

	test("léger : bien sous le flou par défaut de Roblox (24), plus léger sur téléphone", function()
		local tv = R.Size(1, "Default", "Full")
		local phone = R.Size(1, "Phone", "Full")
		True(tv <= 12, "léger sur télé et PC")
		True(phone > 0 and phone < tv, "plus léger sur téléphone")
	end)

	test("effets visuels désactivés : aucun flou ; réduits : flou gardé", function()
		Equal(R.Size(1, "Default", "Off"), 0)
		Equal(R.Size(1, "Default", "Reduced"), R.Size(1, "Default", "Full"))
	end)

	test("téléphone = tactile ET petit écran", function()
		Equal(R.Platform("Touch", Vector2.new(844, 390)), "Phone")
		Equal(R.Platform("Touch", Vector2.new(1024, 768)), "Default") -- tablette
		Equal(R.Platform("Gamepad", Vector2.new(844, 390)), "Default")
		Equal(R.Platform("KeyboardAndMouse", Vector2.new(1920, 1080)), "Default")
		Equal(R.Platform("Touch", nil), "Phone")
		Equal(R.Platform(nil, Vector2.new(400, 300)), "Default")
	end)

	test("fondu de 0,25 s, instantané en mouvements réduits", function()
		Equal(R.Fade(false), 0.25)
		Equal(R.Fade(true), 0)
	end)

	test("garde-fou : rendu après deux contrôles ratés de suite, remis à zéro si l'écran revient", function()
		local misses, release = R.GuardStep(0, false)
		Equal(misses, 1)
		Equal(release, false, "un seul raté : on garde (écran en train de s'ouvrir)")
		misses, release = R.GuardStep(misses, false)
		Equal(release, true, "deux ratés : flou rendu")
		misses, release = R.GuardStep(1, true)
		Equal(misses, 0)
		Equal(release, false)
		misses, release = R.GuardStep(0 / 0, false)
		Equal(misses, 1, "compteur invalide : repart de 0")
	end)

	test("voile de fenêtre : flou seulement s'il cache le jeu", function()
		True(R.VeilBlurs(true, 0.65), "fenêtre carnet (voile 35 %)")
		True(R.VeilBlurs(true, 0.45), "fenêtre non habillée")
		Equal(R.VeilBlurs(true, 1), false, "panneau collé à droite / carrousel en bandeau")
		Equal(R.VeilBlurs(false, 0.65), false, "fenêtre fermée")
		Equal(R.VeilBlurs(true, 0 / 0), false)
	end)
end
