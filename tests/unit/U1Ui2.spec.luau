--!strict
-- U1Ui2.spec : lot U1-UI-2 de l'ui-ux (PRISE_EN_MAIN_ULTRA §3, DEC-071 point 3, DEC-073 point 7) : règles PURES de la tuile « Vitesse ×2 » (UI/SpeedTileRules : état, changement à fêter, porte de la touche, vraie touche lue dans Config/InputActions), textes de l'astuce de course par appareil (plus de « Maintiens L3 »), et AUCUNE clé d'icône connue qui retombe sur l'étoile (genres d'objets, plaques, apparences, emplacements, effets, V1, village) ; lot U0-B (P3) : ligne « Pistes damées n / N » de la mission 7.2, piste de la dameuse (UI/GroomGoalRules), textes dont Refonte.Build.DemolishWait. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (dossier src/client/UI, à mapper dans test.project.json : proposé
-- au Lead) puis dans StarterPlayer.StarterPlayerScripts.Client.UI ; absents : tests ignorés avec un avertissement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local Buildings = require(Shared.Config.Buildings)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyVillage = require(Shared.Config.EconomyVillage)
local InputActions = require(Shared.Config.InputActions)
local Story = require(Shared.Config.Story)
local V1Look = require(Shared.Config.V1Look)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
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
		warn(`[U1Ui2.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Toutes les clés d'icône que le jeu peut demander d'après la configuration (même chemins que UI/PadGuide,
-- UI/BuildTray via GuidedBuildController, UI/SpotPads, UI/VillageText, UI/UpgradePanel).
local function expectedIconKeys(): { [string]: string }
	local keys: { [string]: string } = {}
	local function add(key: any, origin: string)
		if typeof(key) == "string" and key ~= "" then
			keys[key] = keys[key] or origin
		end
	end
	-- Plateau « Construire » : genres d'objets (Config/Buildings), remontées, piste, onglets.
	for kind in (Buildings :: any).Specs do
		add(kind, "Buildings.Specs")
	end
	for _, key in { "TBar", "Chair", "Slope", "Rental", "FirSmall", "Lock" } do
		add(key, "plateau Construire")
	end
	-- Boutons au sol du Réveil : attribut Icon = target ou post ou effet (Services/PadService).
	for _, pad in (EconomyProgression :: any).Pads do
		if pad.effect ~= "Hire" and pad.effect ~= "Renfort" then -- PadGuide : pictogramme d'embauche
			add(pad.target or pad.post or pad.effect, `Pads.{pad.id}`)
		end
	end
	-- Plaques d'apparence : genre de l'objet devant lequel la plaque est posée, ou la cible (Services/LookService).
	for _, target in (EconomyProgression :: any).Looks.Targets do
		add(target.id, `Looks.{target.id}`)
		for _, kind in target.kinds or {} do
			add(kind, `Looks.{target.id}`)
		end
	end
	-- Pupitres d'emplacement (UI/SpotPads : attribut Family).
	for family in (ValleyTemplate :: any).EmplacementFamilies do
		add(family, "EmplacementFamilies")
	end
	-- Plaques V1 (attribut Icon de V1Service).
	for _, look in (V1Look :: any).Buildings do
		add(look.icon, "V1Look")
	end
	-- Village : VillageText.IconFor (Shop1..3 -> Shop, Lodge1..3 -> VillageLodge, Cafe, sinon Village<bâtiment>).
	local villageMap = {
		Shop1 = "Shop",
		Shop2 = "Shop",
		Shop3 = "Shop",
		Cafe = "Cafe",
		Lodge1 = "VillageLodge",
		Lodge2 = "VillageLodge",
		Lodge3 = "VillageLodge",
	}
	for _, plate in (EconomyVillage :: any).Plates do
		add((villageMap :: any)[plate.building] or `Village{plate.building}`, `Village.{plate.id}`)
	end
	-- HUD, boosts, demandes au comptoir, familles de messages.
	for _, key in
		{
			"Gift",
			"Journal",
			"Station",
			"Settings",
			"Build",
			"Party",
			"Speed",
			"Coin",
			"Skier",
			"Pass",
			"Pack",
			"Snack",
			"Check",
			"Warning",
			"Lantern",
			"FlagPole",
			"Flake",
			"Marcel",
			"Hire",
			"Notebook",
			"Chalet",
			"Village",
		}
	do
		add(key, "HUD")
	end
	return keys
end

return function(test: TestKit.TestFn)
	-- ===== Tuile « Vitesse ×2 » =====

	test("vitesse ×2 : état affiché, jamais deviné", function()
		local Rules = clientModule("SpeedTileRules")
		if Rules == nil then
			return
		end
		Equal(Rules.State(false, true, true), "Hidden", "serveur pas encore lu : cachée")
		Equal(Rules.State(true, false, true), "Hidden", "plus disponible (skis) : cachée")
		Equal(Rules.State(true, true, false), "Off")
		Equal(Rules.State(true, true, true), "On")
	end)

	test("vitesse ×2 : changement à fêter (rien au chargement)", function()
		local Rules = clientModule("SpeedTileRules")
		if Rules == nil then
			return
		end
		Equal(Rules.ChangeOf(nil, "On"), "None", "1re lecture : ni son ni message")
		Equal(Rules.ChangeOf(nil, "Hidden"), "None", "connexion avec les skis : pas de message des skis")
		Equal(Rules.ChangeOf("Off", "Off"), "None")
		Equal(Rules.ChangeOf("Off", "On"), "On")
		Equal(Rules.ChangeOf("On", "Off"), "Off")
		Equal(Rules.ChangeOf("On", "Hidden"), "Retire", "skis reçus pendant la partie")
		Equal(Rules.ChangeOf("Off", "Hidden"), "Retire")
		Equal(Rules.ChangeOf("Hidden", "Off"), "Appear")
	end)

	test("vitesse ×2 : la touche ne bascule pas pendant le carrousel, une fenêtre ou un menu", function()
		local Rules = clientModule("SpeedTileRules")
		if Rules == nil then
			return
		end
		local free = { playing = false, blocked = false, windowOpen = false, carousel = false }
		True(Rules.CanToggle(free), "joueur libre")
		for _, field in { "playing", "blocked", "windowOpen", "carousel" } do
			local gate = table.clone(free);
			(gate :: any)[field] = true
			Equal(Rules.CanToggle(gate), false, field)
		end
	end)

	test("vitesse ×2 : la tuile et les textes citent la vraie touche de SpeedToggle", function()
		local Rules = clientModule("SpeedTileRules")
		if Rules == nil then
			return
		end
		local pad, keyboard = nil, nil
		for _, context in InputActions.Contexts do
			for _, action in context.actions do
				if action.name == "SpeedToggle" then
					True(context.name == "Explore", "SpeedToggle dans le contexte Explore")
					for _, binding in action.bindings do
						if binding.device == "Gamepad" and pad == nil then
							pad = binding.key
						elseif binding.device == "KeyboardMouse" and keyboard == nil then
							keyboard = binding.key
						end
					end
				end
			end
		end
		True(pad ~= nil and keyboard ~= nil, "SpeedToggle liée à la manette et au clavier")
		Equal(Rules.BindingKey("Gamepad"), pad)
		Equal(Rules.KeyLetter(), keyboard)
		Equal(Rules.KeyText("KeyboardMouse", "x"), keyboard)
		Equal(Rules.KeyText("Touch", "Touche la tuile"), "Touche la tuile")
		if pad == "ButtonL1" then
			Equal(Rules.KeyText("Gamepad", "x"), "L1")
			Equal(Rules.PadKeyCode(), Enum.KeyCode.ButtonL1)
		end
	end)

	-- ===== Astuce de course =====

	test("astuce de course : un texte par appareil, plus aucun bouton pour courir", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local tip = Strings.Refonte.Hud.SprintTip
		True(typeof(tip) == "table", "SprintTip par appareil")
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			local text = tip[device]
			True(typeof(text) == "string" and text ~= "", device)
			True(string.find(text, "Maintiens", 1, true) == nil, `{device} : plus de « Maintiens »`)
			True(string.find(text, "L3", 1, true) == nil, `{device} : plus de L3`)
			True(string.find(text, "Maj", 1, true) == nil, `{device} : plus de Maj`)
			True(utf8.len(text) ~= nil and (utf8.len(text) :: number) <= 140, `{device} : 140 caractères au plus`)
		end
		True(string.find(tip.KeyboardMouse, "{key}", 1, true) ~= nil, "clavier : touche d'avance citée")
		True(string.find(tip.Gamepad, "stick", 1, true) ~= nil, "manette : stick")
		True(string.find(tip.Touch, "joystick", 1, true) ~= nil, "tactile : joystick")
		local english = Strings.Refonte.Hud.SprintTipEnglish
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(english[device]) == "string", `anglais {device}`)
		end
		local hud = Strings.Refonte.Hud
		for _, key in { "EarlySpeed", "EarlySpeedOn", "EarlySpeedFirst", "EarlySpeedTouch", "EarlySpeedSkis" } do
			True(typeof(hud[key]) == "string" and hud[key] ~= "", key)
		end
		True(string.find(hud.EarlySpeedFirst, "{key}", 1, true) ~= nil, "1re activation : touche citée")
	end)

	-- ===== Icônes : plus d'étoile de repli pour une clé connue (DEC-073 point 7) =====

	test("icônes : toute clé demandée par la configuration a son pictogramme", function()
		local Icons = clientModule("Icons")
		if Icons == nil then
			return
		end
		local missing: { string } = {}
		for key, origin in expectedIconKeys() do
			if not Icons.Has(key) then
				table.insert(missing, `{key} ({origin})`)
			end
		end
		table.sort(missing)
		Equal(#missing, 0, "clés sans pictogramme : " .. table.concat(missing, ", "))
	end)

	test("icônes : effets des lignes d'amélioration (pas d'étoile sauf « Opens »)", function()
		local Icons = clientModule("Icons")
		if Icons == nil then
			return
		end
		for _, target in (EconomyProgression :: any).Upgrades do
			for _, line in target.lines or {} do
				local key = Icons.ForEffect(line.effect)
				True(Icons.Has(key), `effet {line.effect}`)
				if line.effect ~= "Opens" then
					True(key ~= "Star", `effet {line.effect} : pictogramme propre`)
				end
			end
		end
	end)

	-- ===== Lot U0-B (P3) : mission 7.2 et piste de la dameuse =====

	test("7.2 : ligne « Pistes damées » seulement mission ouverte, profil chargé, hors conduite", function()
		local Rules = clientModule("GroomGoalRules")
		if Rules == nil then
			return
		end
		True(Story.Missions[Rules.Mission] ~= nil, "Ch07M2 existe dans Config/Story")
		True(Rules.MissionOpen({ Ch07M2 = "Open" }))
		Equal(Rules.MissionOpen({ Ch07M2 = "Done" }), false)
		Equal(Rules.MissionOpen({ Ch07M2 = "Locked" }), false)
		Equal(Rules.MissionOpen(nil), false)
		True(Rules.ShowGoal(true, true, false))
		Equal(Rules.ShowGoal(true, true, true), false, "conduite : l'écran de la dameuse dit la piste")
		Equal(Rules.ShowGoal(true, false, false), false, "profil pas chargé")
		Equal(Rules.ShowGoal(false, true, false), false)
	end)

	test("7.2 : compte borné, prêt quand toutes les pistes sont damées", function()
		local Rules = clientModule("GroomGoalRules")
		if Rules == nil then
			return
		end
		local count = Rules.Count(1, 3)
		Equal(count.groomed, 1)
		Equal(count.total, 3)
		Equal(count.ready, false)
		True(math.abs(count.share - 1 / 3) < 1e-9)
		Equal(Rules.Count(3, 3).ready, true)
		Equal(Rules.Count(5, 3).groomed, 3, "jamais plus que le total")
		Equal(Rules.Count(0, 0).ready, false, "aucune piste : pas « prêt »")
		Equal(Rules.Count(0, 0).share, 0)
		Equal(Rules.Count(nil, 0 / 0).total, 0, "attributs absents ou invalides")
		Equal(Rules.Count(-2, 4).groomed, 0)
	end)

	test("dameuse : piste en cours pendant la conduite, prochaine sortie à pied", function()
		local Rules = clientModule("GroomGoalRules")
		if Rules == nil then
			return
		end
		Equal(Rules.SlopeColor(false, 0, "", 7, "Blue"), "Blue", "à pied : prochaine sortie")
		Equal(Rules.SlopeColor(true, 4, "Red", 7, "Blue"), "Red", "conduite : passage en cours")
		Equal(Rules.SlopeColor(false, 0, "", 0, ""), nil, "aucune piste")
		Equal(Rules.SlopeColor(true, 0, "", 7, "Blue"), nil, "conduite sans piste publiée")
		Equal(Rules.SlopeColor(false, 0, "", 7, "Pink"), nil, "couleur inconnue")
	end)

	test("textes U0-B : dameuse, 7.2 et démolition trop rapide", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local G = Strings.Groomer
		for _, key in { "StartSlope", "TitleSlope", "NextSlope" } do
			True(typeof(G[key]) == "string" and string.find(G[key], "{color}", 1, true) ~= nil, key)
		end
		True(
			string.find(G.SlopesGroomed, "{n}", 1, true) ~= nil
				and string.find(G.SlopesGroomed, "{total}", 1, true) ~= nil
		)
		True(typeof(G.AllGroomed) == "string")
		for _, color in { "Green", "Blue", "Red", "Black" } do
			True(typeof(Strings.Difficulty[color]) == "string", color)
		end
		True(typeof(Strings.Refonte.Build.DemolishWait) == "string" and Strings.Refonte.Build.DemolishWait ~= "")
	end)
end
