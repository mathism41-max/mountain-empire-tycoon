--!strict
-- ArbreV2Ui.spec : interface de l'arbre v2, lot 1 (ui-ux) : 64 textes à jour (chiffres de la Config, aucun texte v1), « Tu verras », fiche « avant → après » (UI/SkillSheetRules.Lines), prochain palier, sommet, états de la cloche et du levier, textes des refus, durée de la vue. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. Les 64 textes ont été contrôlés hors de Studio par un script (chiffres de la Config présents).
-- À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local LOT1 = { ACC = true, REM = true, SER = true, PIS = true }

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
		warn(`[ArbreV2Ui.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function lot1Nodes(): { any }
	local list: { any } = {}
	for _, node in EconomyProgression.Tree.Nodes do
		if LOT1[node.branch] then
			table.insert(list, node)
		end
	end
	return list
end

-- Anciens textes v1 qui ne doivent plus apparaître (noms retirés, règles changées).
local V1_GONE_NAMES =
	{ "Bouche-à-oreille", "La file d'Émile", "La file de Steve", "Banc de la file", "Neige d'altitude" }
local V1_GONE_EFFECTS: { [string]: string } = {
	ACC_03 = "+3 % d'arrivées",
	ACC_SA = "Toutes les 12 min de station ouverte, un car de 8 skieurs arrive d'un coup",
	ACC_SB = "Un client dans la file du guichet ne repart plus jamais sans payer",
	REM_01 = "Capacité +2 %",
	REM_SB = "+20 % de vitesse quand la file dépasse 12 skieurs",
	PIS_SA = "La neige d'une piste ne descend jamais sous l'état « Bonne »",
	PIS_SB = "Les pistes restent ouvertes la nuit avec les lampadaires allumés",
	PIS_03 = "Dameuse +5 % de vitesse",
}

return function(test: TestKit.TestFn)
	local Strings = clientModule("Strings")
	local Rules = clientModule("SkillSheetRules")
	if Strings == nil or Rules == nil then
		return
	end
	local T = Strings.Refonte.Tree

	test("64 compétences du lot 1 : nom et effet présents, chiffres de la Config v2 dans l'effet", function()
		local nodes = lot1Nodes()
		Equal(#nodes, 64, "4 branches × (14 maillons + SA + SB)")
		for _, node in nodes do
			local name, effect = Strings.SkillText(node.id)
			True(name ~= node.id and name ~= "", `{node.id} : nom`)
			True(effect ~= "", `{node.id} : effet`)
			True((utf8.len(effect) or 999) <= 120, `{node.id} : effet court (120 caractères au plus)`)
			for _, fragment in Rules.ExpectedFragments(node.id) do
				True(string.find(effect, fragment, 1, true) ~= nil, `{node.id} : « {fragment} » dans « {effect} »`)
			end
		end
	end)

	test("aucun texte v1 restant dans le lot 1", function()
		for _, node in lot1Nodes() do
			local name, effect = Strings.SkillText(node.id)
			for _, gone in V1_GONE_NAMES do
				True(name ~= gone, `{node.id} : ancien nom « {gone} »`)
			end
			local old = V1_GONE_EFFECTS[node.id]
			if old then
				True(effect ~= old, `{node.id} : ancien effet v1`)
			end
		end
	end)

	test("« Tu verras » : un texte pour chacune des 64 compétences", function()
		for _, node in lot1Nodes() do
			local text = T.Visible[node.id]
			True(typeof(text) == "string" and text ~= "", `{node.id} : Tu verras`)
		end
		for _, branch in { "ACC", "REM", "SER", "PIS" } do
			local changer = T.GameChangers[branch]
			True(changer ~= nil and changer.before ~= "" and changer.after ~= "", `{branch} : avant / après du sommet`)
		end
	end)

	test("fiche avant → après : unités du jeu, le % en petit", function()
		Equal(Rules.Number(7.35), "7,4")
		Equal(Rules.Number(6), "6")
		Equal(Rules.Number(0.3, 2), "0,3")
		-- ACC_01 : patience 60 → 70 s (après la 1re embauche, sans Amabilité).
		local lines = Rules.Lines("ACC_01", {}, {})
		Equal(#lines, 1)
		Equal(lines[1].text, "Patience au guichet : 60 → 70 s")
		Equal(lines[1].delta, "+10 s")
		-- ACC_02 : 7 skieurs/min aujourd'hui → 7,1 (+2 %).
		lines = Rules.Lines("ACC_02", {}, { arrivalsPerMinute = 7 })
		Equal(lines[1].text, "Arrivées : 7 → 7,1 skieurs/min")
		Equal(lines[1].delta, "+2 %")
		-- Sans valeur vivante : pourcentages (jamais de chiffre inventé).
		lines = Rules.Lines("ACC_02", {}, {})
		Equal(lines[1].text, "Arrivées : +0 % → +2 %")
		-- ACC_03 (navette) : ligne d'arrivées + ligne de la navette.
		lines = Rules.Lines("ACC_03", { ACC_01 = 1, ACC_02 = 1 }, { arrivalsPerMinute = 7.14 })
		Equal(#lines, 2, "arrivées + navette")
		True(string.find(lines[2].text, "Navette", 1, true) ~= nil, "ligne de la navette")
		-- ACC_06 : le saisonnier, 1 → 1,3 caissier.
		lines = Rules.Lines("ACC_06", {}, {})
		Equal(lines[1].text, "Caissiers au guichet : 1 → 1,3")
		-- REM_12 : capacité + pannes 100 % → 50 % de la durée.
		lines = Rules.Lines("REM_12", {}, {})
		Equal(#lines, 2)
		Equal(lines[2].text, "Durée d'une panne : 100 % → 50 %")
		-- PIS_03 : dameuse 6 → 6,6 m/s.
		lines = Rules.Lines("PIS_03", {}, {})
		Equal(lines[1].text, "Dameuse : 6 → 6,6 m/s")
		-- PIS_02 : la neige reste « Damée » 640 → 674 passages.
		lines = Rules.Lines("PIS_02", {}, {})
		Equal(lines[1].text, "La neige reste « Damée » : 640 → 674 passages")
		-- Signature sans chiffre : aucune ligne (la fiche montre le texte de l'effet).
		Equal(#Rules.Lines("ACC_SB", {}, {}), 0)
		-- Compétence déjà acquise : « sans elle → avec elle ».
		lines = Rules.Lines("ACC_01", { ACC_01 = 1 }, {})
		Equal(lines[1].text, "Patience au guichet : 60 → 70 s")
	end)

	test("prochain palier, sommet, moment fort, son de branche", function()
		Equal(Rules.NextMilestone("ACC", {}), 3, "ACC_03 ◆ : 3 achats")
		Equal(Rules.NextMilestone("ACC", { ACC_01 = 1, ACC_02 = 1, ACC_03 = 1 }), 3, "ACC_06 ◆")
		Equal(
			Rules.NextMilestone("ACC", { ACC_01 = 1, ACC_02 = 1, ACC_03 = 1, ACC_04 = 1, ACC_05 = 1, ACC_06 = 1 }),
			1,
			"SA"
		)
		local id, level = Rules.Summit("ACC")
		Equal(id, "ACC_SB")
		Equal(level, EconomyProgression.Tree.SignatureLevel.ACC[2], "niveau du game changer")
		Equal(Rules.MomentKind("ACC_03"), "Milestone")
		Equal(Rules.MomentKind("ACC_SA"), "Signature")
		Equal(Rules.MomentKind("ACC_SB"), "GameChanger")
		Equal(Rules.MomentKind("ACC_01"), nil, "petit achat : repère clignotant seulement")
		for _, branch in { "ACC", "REM", "SER", "PIS" } do
			local event = Rules.BranchSound(branch)
			True(typeof(event) == "string" and event ~= "", `{branch} : son`)
		end
		Equal(Rules.ViewSeconds(0), 2, "cinématiques complètes : 2 s")
		Equal(Rules.ViewSeconds(1), 1, "courtes : 1 s")
		Equal(Rules.ViewSeconds(2), 0, "désactivées : bannière seule")
		Equal(Rules.ViewSeconds(nil), 2)
	end)

	test("game changer disponible : 14 maillons, niveau qui passe le seuil", function()
		local owned: { [string]: number } = {}
		for _, node in lot1Nodes() do
			if node.branch == "ACC" and node.stage ~= "SB" then
				owned[node.id] = 1
			end
		end
		local level = EconomyProgression.Tree.SignatureLevel.ACC[2]
		Equal(#Rules.GameChangersReady(owned, level - 1, level), 1, "le niveau passe le seuil")
		Equal(#Rules.GameChangersReady(owned, level, level + 1), 0, "déjà annoncé")
		Equal(#Rules.GameChangersReady(owned, 0, level - 1), 0, "niveau trop bas")
		owned.ACC_SB = 1
		Equal(#Rules.GameChangersReady(owned, level - 1, level), 0, "déjà acheté")
	end)

	test("cloche du car d'Émile : états du bouton", function()
		local cooldown = EconomyProgression.Tree.SignatureRules.EmileBus.CooldownSeconds
		Equal(Rules.Bell(false, 0, 0, 0, 100).state, "Locked")
		local ready = Rules.Bell(true, 0, 0, 0, 100)
		Equal(ready.state, "Ready")
		Equal(ready.share, 1)
		Equal(Rules.BellLabel(ready), T.Signatures.Ready)
		local coming = Rules.Bell(true, 100 + cooldown - 5, 110, 0, 100)
		Equal(coming.state, "Coming")
		Equal(Rules.BellLabel(coming), "EN ROUTE 0:10")
		local cooling = Rules.Bell(true, 100 + 120, 0, 0, 100)
		Equal(cooling.state, "Cooldown")
		Equal(Rules.BellLabel(cooling), "2:00")
		True(cooling.share > 0 and cooling.share < 1, "anneau de recharge partiel")
		local regrouping = Rules.Bell(true, 0, 0, 7, 100)
		Equal(regrouping.state, "Regrouping")
		Equal(Rules.BellLabel(regrouping), "CAR 7")
		-- Attributs absents ou faux (nil, NaN) : prête, jamais d'erreur.
		Equal(Rules.Bell(true, nil, 0 / 0, "x", 100).state, "Ready")
		for _, view in { ready, coming, cooling, regrouping } do
			True((utf8.len(Rules.BellLabel(view)) or 99) <= 13, "étiquette : 13 caractères au plus")
		end
	end)

	test("levier de l'Heure de pointe : états et chrono", function()
		local rush = EconomyProgression.Tree.SignatureRules.RushHour
		Equal(Rules.Lever(false, 0, 0, "", 100).state, "Locked")
		Equal(Rules.Lever(true, 0, 0, "", 100).state, "Ready")
		local active = Rules.Lever(true, 147, 147 + rush.RestSeconds, "Player", 100)
		Equal(active.state, "Active")
		Equal(Rules.LeverLabel(active), "POINTE 0:47")
		local marcel = Rules.Lever(true, 120, 120 + rush.RestSeconds, "Marcel", 100)
		Equal(Rules.LeverLabel(marcel), "MARCEL 0:20")
		local rest = Rules.Lever(true, 90, 160, "Player", 100)
		Equal(rest.state, "Rest")
		Equal(Rules.LeverLabel(rest), "REPOS 1:00")
		True(rest.share > 0 and rest.share < 1)
		for _, view in { active, marcel, rest } do
			True((utf8.len(Rules.LeverLabel(view)) or 99) <= 13, "étiquette : 13 caractères au plus")
		end
	end)

	test("refus du serveur : un texte clair pour chaque raison", function()
		local R = T.Signatures.Refusals
		for _, use in { "Bell", "Lever" } do
			for _, reason in { "NotLoaded", "NotOwner", "Locked", "Unavailable", "Busy", "NotReady", "Inconnu" } do
				local text = Rules.RefusalText(use, reason, 30)
				True(typeof(text) == "string" and text ~= "", `{use} / {reason}`)
			end
		end
		Equal(Rules.RefusalText("Bell", "Busy"), R.BellBusy)
		Equal(Rules.RefusalText("Lever", "Busy"), R.LeverBusy)
		Equal(Rules.RefusalText("Bell", "NotReady", 90), "La cloche se recharge : encore 1:30.")
		Equal(Rules.RefusalText("Bell", "NotReady", 0), R.Regrouping, "cloche rechargée mais car en regroupement")
		Equal(Rules.RefusalText("Lever", "NotReady", 61), "Le levier remonte : encore 1:01.")
		Equal(Rules.RefusalText("Bell", "Locked"), R.Locked)
		Equal(Rules.RefusalText("Lever", "Inconnu"), R.Unavailable, "raison inconnue : texte générique")
	end)
end
