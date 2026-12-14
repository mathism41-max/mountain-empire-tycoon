--!strict
-- HudTv.spec : 4e essai du créateur sur PS5 (2026-12-10) : argent seul en haut au centre et plus grand (UI/CarnetTheme), réputation et niveau en haut à droite (UI/CarnetRules.TopRow, testé dans Carnet1.spec), Réveil et prochain achat sur une ligne fine, notifications jamais sur la colonne des boosts (UI/OneCueRules.PhoneRoom), touche de la Carte (Config/InputActions : ToggleMap). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécification : docs/ui/HUD.md §9.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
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
	if found == nil and name == "Strings" then
		found = ServerStorage:FindFirstChild("ClientStrings")
	end
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[HudTv.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Contexte et touches d'une action ("Gamepad:ButtonR3" -> vrai).
local function find(name: string): (string?, { [string]: boolean })
	for _, context in InputActions.Contexts do
		for _, action in context.actions do
			if action.name == name then
				local keys: { [string]: boolean } = {}
				for _, binding in action.bindings do
					keys[`{binding.device}:{binding.key}`] = true
				end
				return context.name, keys
			end
		end
	end
	return nil, {}
end

return function(test: TestKit.TestFn)
	test("argent plus grand, ligne fine du Réveil (tailles de référence 1280 × 720)", function()
		local Theme = clientModule("CarnetTheme")
		if Theme == nil then
			return
		end
		local Z = Theme.Sizes
		True(Z.MoneyWidth >= 300, "plaque d'argent nettement plus large qu'avant (212)")
		True(Z.MoneyHeight > Z.PlateHeight, "plus haute que réputation et niveau")
		True(Z.MoneyText * 1.5 >= 54, "chiffres d'au moins 54 px sur une télé 1080p (avant : 26 px)")
		True(Z.MoneyText <= Z.MoneyHeight - 8 - 2, "le chiffre tient dans le papier de la plaque")
		-- Créateur (2026-12-12) : plus de cartouche des skieurs sous l'argent ; argent > gains €/s ; colonne plus grande.
		True(Z.MoneyTabHeight == nil and Z.MoneyTabText == nil, "cartouche « N SKIEURS » retiré du HUD")
		True(Z.MoneyText > Z.IncomeText, "l'argent reste l'info n° 1")
		True(Z.IncomeText >= Theme.TextSizes.Number, "gains au moins aussi gros que les chiffres de la réputation")
		True(Z.ColumnMedallion > Z.Medallion and Z.ColumnMedallion <= Z.Medallion * 1.15, "colonne +10 à 15 %")
		True(Z.LineHeight <= 32, "ligne fine (avant : planche 56 + bandeau 40)")
		True(Z.LineText >= Theme.TextSizes.Floor, "texte de la ligne au plancher TV (18)")
	end)

	test("notifications : une 2e n'entre que si elle tient au-dessus des boosts", function()
		local R = clientModule("OneCueRules")
		if R == nil then
			return
		end
		local boosts = {
			{ left = 1144, right = 1216, top = 220 }, -- tuile du boost Fête
			{ left = 1096, right = 1216, top = 296 }, -- son étiquette
		}
		-- Console : pile sous réputation et niveau (haut 114), une notification de 50 -> bas 164.
		True(R.PhoneRoom(114, 164, 60, 8, 956, 1216, boosts) == false, "164 + 8 + 60 > 220 : la 2e attend")
		True(R.PhoneRoom(40, 90, 60, 8, 956, 1216, boosts), "PC : 90 + 8 + 60 <= 220 : elle entre")
		True(R.PhoneRoom(114, 164, 60, 8, 956, 1216, {}), "aucun boost : elle entre")
		True(R.PhoneRoom(114, 164, 60, 8, 400, 660, boosts), "colonne ailleurs : les boosts ne comptent pas")
		True(R.PhoneRoom(114, 240, 60, 8, 956, 1216, boosts) == false, "pile qui touche déjà le boost : non")
		True(R.PhoneRoom(0 / 0, 164, 60, 8, 956, 1216, boosts), "mesure illisible : jamais bloquer")
		-- Élément au-dessus du haut de la pile (plaques) : ignoré ici (PhoneTop place déjà la pile dessous).
		True(R.PhoneRoom(114, 164, 60, 8, 956, 1216, { { left = 956, right = 1216, top = 46 } }))
	end)

	test("Carte : pavé tactile / M en exploration (DEC-179), R3 = vue, la construction garde R3 (nuancier)", function()
		local context, keys = find("ToggleMap")
		Equal(context, "Explore")
		True(keys["Gamepad:ButtonSelect"], "pavé tactile (DEC-179)")
		True(keys["KeyboardMouse:M"], "M (QWERTY)")
		True(keys["KeyboardMouse:Semicolon"], "touche M de l'AZERTY")
		Nil(keys["Gamepad:ButtonL3"], "L3 reste libre (DEC-071)")
		Nil(keys["Gamepad:ButtonR3"], "R3 = vue 1re / 3e personne (DEC-179)")
		local viewContext, view = find("ViewToggle")
		Equal(viewContext, "Explore")
		True(view["Gamepad:ButtonR3"], "R3 : vue")
		-- Aucune autre action d'exploration des joueurs sur R3, M ou « ; » (le menu admin du créateur est à part).
		for _, ctx in InputActions.Contexts do
			if ctx.name == "Explore" or ctx.name == "Heritage" or ctx.name == "Interact" then
				for _, action in ctx.actions do
					if action.name ~= "ToggleMap" and action.name ~= "AdminMenu" and action.name ~= "ViewToggle" then
						for _, binding in action.bindings do
							local id = `{binding.device}:{binding.key}`
							True(not keys[id], `{ctx.name}.{action.name} utilise aussi {id}`)
						end
					end
				end
			end
		end
		local customizeContext, customize = find("Customize")
		Equal(customizeContext, "Build")
		True(customize["Gamepad:ButtonR3"], "R3 = nuancier en construction (contexte Build prioritaire, Sink)")
	end)

	test("textes de la ligne fine", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local short = Strings.Refonte.Hud.AwakeningShort
		True(typeof(short) == "string" and short ~= "", "titre court du Réveil")
		True((utf8.len(short) or 0) <= 10, "titre court (ligne fine)")
	end)

	-- Soirée de test (2026-12-10, décision du créateur, docs/ui/HUD.md §10) : « Cadeaux » devient « Boutique » (onglets
	-- Cadeau du jour · Coffres, UI/ShopTabs), même touche ; aucun bouton ni touche « Coffres » dédiés.
	test("Boutique : même touche que l'ancien Cadeaux, onglets et message du nouveau coffre", function()
		local context, keys = find("ToggleRewards")
		Equal(context, "Explore")
		True(keys["Gamepad:DPadRight"], "croix droite")
		True(keys["KeyboardMouse:R"], "R")
		Equal(find("ToggleChests"), nil, "pas de touche Coffres dédiée")
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		Equal(Strings.Carnet.Medallions.Gift, "BOUTIQUE")
		local tabs = Strings.Refonte.Daily.Tabs
		True(typeof(tabs.Daily) == "string" and tabs.Daily ~= "", "onglet Cadeau du jour")
		True(typeof(tabs.Chests) == "string" and tabs.Chests ~= "", "onglet Coffres")
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			local text = Strings.Chest.NewInStock[device]
			True(typeof(text) == "string" and text ~= "", `message du nouveau coffre ({device})`)
			True((utf8.len(text) or 0) <= 90, `message court ({device})`)
		end
	end)
end
