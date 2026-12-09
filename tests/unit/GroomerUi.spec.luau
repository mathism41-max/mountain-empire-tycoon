--!strict
-- GroomerUi.spec : interface de la dameuse améliorable (DEC-085, ui-ux) : règles PURES de UI/GroomerSheetRules (« avant → après » en unités du jeu, porte de niveau du joueur, aide, piste montrée, Lina) et textes de l'écran de conduite (voyant du régulateur, « Piste 2 / 5 », transfert), clés Strings et icônes des 3 effets. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI ;
-- absents : tests ignorés avec un avertissement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local EconomyProgression = require(Shared.Config.EconomyProgression)
local GroomerRules = require(Shared.Utilities.GroomerRules)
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
		warn(`[GroomerUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Texte contient-il `fragment` (recherche simple, sans motif) ?
local function has(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

return function(test: TestKit.TestFn)
	local Strings = clientModule("Strings")
	local Rules = clientModule("GroomerSheetRules")
	if Strings == nil or Rules == nil then
		return
	end
	local G = Strings.Groomer
	local U = Strings.Refonte.Upgrades
	local target = (EconomyProgression :: any).Upgrades.Groomer

	test("Config : 3 lignes Speed, Width, Comfort ; noms, effets et icônes propres", function()
		True(target ~= nil, "Upgrades.Groomer")
		local ids: { string } = {}
		for _, line in target.lines do
			table.insert(ids, line.id)
			True(typeof(U.Lines[line.id]) == "string", `nom de la ligne {line.id}`)
			True(typeof(U.Effects[line.effect]) == "string", `effet {line.effect}`)
		end
		Equal(table.concat(ids, ","), "Speed,Width,Comfort")
		Equal(U.Kinds.Groomer, "Ta dameuse")
		local Icons = clientModule("Icons")
		if Icons then
			for _, line in target.lines do
				local key = Icons.ForEffect(line.effect)
				True(Icons.Has(key) and key ~= "Star", `icône de {line.effect}`)
			end
		end
	end)

	test("Strings : textes du Lead présents (DoneChain, LinaChain) et remplissables", function()
		Equal(Strings.Fill(G.DoneChain, { count = 3 }), "3 pistes damées !")
		True(typeof(G.LinaChain) == "string" and has(G.LinaChain, "Lina"), "réplique de Lina")
		True(not has(G.LinaChain, "{"), "LinaChain sans trou")
		for _, key in { "CruiseOn", "CruiseOff", "ThrottleCruise", "Transfer", "ArrivedChain", "ExitChain" } do
			True(typeof(G[key]) == "string" and G[key] ~= "", `Groomer.{key}`)
		end
	end)

	test("Vitesse sans pastille : « Piste bleue : 65 s → 59 s » (316 m, spec §2.1)", function()
		local row = Rules.Row("Speed", { lines = {}, slopeLength = 316, slopeColor = "bleue", playerLevel = 20 })
		True(row ~= nil, "ligne Speed")
		local before = math.floor(GroomerRules.ExpectedSeconds(316, 0, GroomerRules.Machine({}, false)) + 0.5)
		local after = math.floor(GroomerRules.ExpectedSeconds(316, 0, GroomerRules.Machine({ Speed = 1 }, false)) + 0.5)
		Equal(before, 63, "10 s de sortie + 316 / 6")
		Equal(after, 56, "10 s de sortie + 316 / 6,8")
		Equal(row.detail, `Piste bleue : {before} s → {after} s`)
		Equal(row.count, 0)
		Equal(row.total, 3)
		Equal(row.gate, 16, "1re pastille Vitesse au niveau 16")
		Equal(row.gated, false, "niveau 20 >= 16")
		True(has(row.help, "Crampons d'acier"), "pièce de la pastille 1")
	end)

	test("Vitesse : sans piste, km/h ; ligne pleine, valeur seule ; arbre plafonné", function()
		local row = Rules.Row("Speed", { lines = {}, playerLevel = 1 })
		Equal(row.detail, "Vitesse : 22 → 24 km/h", "6 et 6,8 m/s")
		True(row.gated, "niveau 1 < 16")
		True(has(row.help, "S'ouvre au niveau 16 (tu es niveau 1)"), "porte dans l'aide")
		local full = Rules.Row("Speed", { lines = { Speed = 3 }, playerLevel = 99 })
		Equal(full.detail, "Vitesse : 30 km/h", "8,4 m/s")
		Nil(full.gate, "ligne pleine : aucune porte")
		Equal(full.help, G.Sheet.HelpMax)
		-- Arbre forgé à +100 % : plafonné comme le serveur (25 %, 10,5 m/s au plus).
		local tree = Rules.Row("Speed", { lines = { Speed = 3 }, treeSpeed = 1, playerLevel = 99 })
		Equal(tree.detail, "Vitesse : 38 km/h", "10,5 m/s × 3,6 = 37,8")
	end)

	test("Largeur : temps « Damée » en plus, plancher 0,5 respecté", function()
		local first = Rules.Row("Width", { lines = {}, playerLevel = 14 })
		Equal(first.detail, "Reste damée +8 % plus longtemps", "1 / 0,925")
		Equal(first.gated, false)
		local second = Rules.Row("Width", { lines = { Width = 1 }, playerLevel = 14 })
		Equal(second.detail, "Reste damée +8 % → +18 %", "1 / 0,85")
		True(second.gated, "2e pastille au niveau 27")
		local full = Rules.Row("Width", { lines = { Width = 4 }, playerLevel = 99 })
		Equal(full.detail, "Reste damée +43 % plus longtemps", "1 / 0,70")
		-- Arbre SnowWear 0,35 : (0,65 × 0,70) = 0,455 -> plancher 0,5 : +30 % seulement.
		local floored = Rules.Row("Width", { lines = { Width = 4 }, treeWear = 0.35, playerLevel = 99 })
		Equal(floored.detail, "Reste damée +30 % plus longtemps")
	end)

	test("Confort : régulateur, enchaînement (appris par Lina), sortie du garage", function()
		local c1 = Rules.Row("Comfort", { lines = {}, playerLevel = 8, key = "R2" })
		Equal(c1.detail, "Régulateur · sortie 10 → 8 s")
		True(has(c1.help, "R2"), "touche dans l'aide du régulateur")
		local c2 = Rules.Row("Comfort", { lines = { Comfort = 1 }, playerLevel = 18 })
		Equal(c2.detail, "Enchaînement · sortie 8 → 6 s")
		local learned = Rules.Row("Comfort", { lines = { Comfort = 1 }, linaChain = true, playerLevel = 18 })
		Equal(learned.detail, "Déjà appris · sortie 8 → 6 s")
		Equal(learned.help, G.Sheet.HelpChainLearned)
		local full = Rules.Row("Comfort", { lines = { Comfort = 4 }, playerLevel = 99 })
		Equal(full.detail, "Tout le confort · sortie 4 s")
		Nil(Rules.Row("Inconnue", { lines = {} }), "ligne inconnue")
	end)

	test("Porte : bouton court et refus clair", function()
		Equal(Rules.GateButton(16), "🔒 Niv. 16")
		Equal(Rules.GateRefusal(30, 12), "🔒 S'ouvre au niveau 30 (tu es niveau 12).")
		Nil(Rules.GateRefusal(nil, 12))
	end)

	test("Piste montrée : prochaine sortie, sinon la plus longue ; Lina", function()
		local slopes = {
			{ id = 1, length = 200, color = "Green" },
			{ id = 2, length = 450, color = "Red" },
			{ id = 3, length = 0 / 0, color = "Blue" },
		}
		Equal(Rules.PickSlope(slopes, 1).id, 1, "prochaine sortie")
		Equal(Rules.PickSlope(slopes, nil).id, 2, "la plus longue")
		Equal(Rules.PickSlope(slopes, 3).id, 2, "longueur invalide ignorée")
		Nil(Rules.PickSlope({}, nil))
		True(Rules.LinaChainDone({ [GroomerRules.LinaMission] = "Done" }))
		True(not Rules.LinaChainDone({ [GroomerRules.LinaMission] = "Open" }))
		True(not Rules.LinaChainDone(nil))
	end)

	test("Écran de conduite : titre, voyant, état, aides, bouton tactile", function()
		Equal(Rules.DriveTitle(2, 5, "bleue"), "Piste 2 / 5 · bleue")
		Equal(Rules.DriveTitle(2, 5, nil), "Piste 2 / 5")
		Equal(Rules.DriveTitle(1, 1, "bleue"), Strings.Fill(G.TitleSlope, { color = "bleue" }))
		Equal(Rules.DriveTitle(0, 0, nil), G.Title)
		local text, on = Rules.CruiseLamp({ cruiseReady = true, cruise = true })
		Equal(text, G.CruiseOn)
		True(on)
		Nil((Rules.CruiseLamp({ cruiseReady = false, cruise = false })), "pas de voyant sans Confort 1")
		Equal(Rules.DriveStatus({ state = "Boarding", leg = 2, legs = 3 }, "R2"), G.Transfer)
		Equal(Rules.DriveStatus({ state = "Boarding", leg = 1, legs = 3 }, "R2"), G.Boarding)
		Equal(Rules.DriveStatus({ state = "Done", leg = 3, legs = 3 }, "R2"), G.ArrivedChain)
		Equal(Rules.DriveStatus({ state = "Done", leg = 1, legs = 1 }, "R2"), G.Arrived)
		Equal(Rules.DriveStatus({ state = "Driving", cruiseReady = false }, "R2"), G.Idle)
		True(has(Rules.DriveStatus({ state = "Driving", cruiseReady = true }, "R2"), "R2"), "invite du régulateur")
		True(
			has(
				Rules.DriveStatus({ state = "Driving", cruiseReady = true, cruise = true, throttle = true }, "R2"),
				"R2"
			),
			"régulateur engagé : comment l'arrêter"
		)
		Equal(Rules.DriveStatus({ state = "Driving", throttle = true }, "R2"), "")
		Equal(Rules.DriveStatus(nil, "R2"), "")
		Equal(Rules.ThrottleHint(false), G.Throttle)
		Equal(Rules.ThrottleHint(true), G.ThrottleCruise)
		Equal(Rules.ExitHint(3), G.ExitChain)
		Equal(Rules.ExitHint(1), G.Exit)
		Equal(Rules.TouchThrottleText(false, false), G.TouchThrottle)
		Equal(Rules.TouchThrottleText(true, false), G.TouchCruise)
		Equal(Rules.TouchThrottleText(true, true), G.TouchStop)
	end)

	test("QA m1 : cycle inconnu = jour ; la nuit, le garage revient « de jour (dans N min) »", function()
		-- (minutes avant la nuit, minutes avant le jour)
		local nightIn, dayIn = Rules.CycleWait({ phase = "Day", secondsLeft = 61 })
		Equal(nightIn, 2)
		Equal(dayIn, nil)
		nightIn, dayIn = Rules.CycleWait({ phase = "Night", secondsLeft = 10 })
		Equal(nightIn, nil)
		Equal(dayIn, 1)
		nightIn, dayIn = Rules.CycleWait(nil)
		True(nightIn == nil and dayIn == nil, "cycle non publié : ni jour ni nuit")
		local unknowns: { any } = { {}, { phase = "Night" }, { phase = "Night", secondsLeft = 0 / 0 }, 42 }
		for _, unknown in unknowns do
			nightIn, dayIn = Rules.CycleWait(unknown)
			True(nightIn == nil and dayIn == nil, "état inconnu : ni jour ni nuit")
		end
		True(Rules.GarageOffered(nil), "jour ou inconnu : panneau du garage proposé")
		True(not Rules.GarageOffered(3), "nuit connue : Carré à la dameuse")
		Equal(Rules.NightUpgradeLine(nil), nil)
		Equal(Rules.NightUpgradeLine(4), "Améliorer la dameuse : de jour (dans 4 min)")
		Equal(Rules.NightUpgradeLine(0.2), "Améliorer la dameuse : de jour (dans 1 min)")
		True(not has(G.UpgradeAtDay, "Carré"), "la ligne ne promet aucune touche")
	end)
end
