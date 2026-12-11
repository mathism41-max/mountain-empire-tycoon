--!strict
-- BootSequence.spec : séquence au démarrage (docs/ui/DEMARRAGE.md, DEC-122) : UI/BootRules (avertissement, bandeau « Nouveautés », « déjà vu » envoyés, progression réelle jamais à 100 % avant la fin, barre qui ne recule pas, conseils de jeu seuls au chargement, filtrés et ordonnés, tailles de texte (titre ≥ 1,4 × texte, ≥ 26 px à 1080p), piste toujours en descente, résumé de la station, pluie de billets) ; UI/BootConfig (identifiants déclarés au serveur, durées) ; Strings.Boot (astuces lisibles à la télé, parité français / anglais, aucun secret de la bible §12). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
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
		warn(`[BootSequence.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function length(text: string): number
	return utf8.len(text) or #text
end

local function state(overrides: { [string]: any }?): any
	local base = {
		gameLoaded = false,
		dataLoaded = false,
		settingsLoaded = false,
		valleyReady = false,
		characterReady = false,
		stationReady = false,
		expectedModels = nil,
		presentModels = 0,
		queueMax = 0,
		queueNow = 0,
		handedOff = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base
end

local function keysOf(t: { [string]: any }): { [string]: boolean }
	local keys = {}
	for key in t do
		keys[key] = true
	end
	return keys
end

return function(test: TestKit.TestFn)
	local R = clientModule("BootRules")
	local Config = clientModule("BootConfig")
	local Strings = clientModule("Strings")
	if R == nil or Config == nil or Strings == nil then
		return
	end

	test("nouveau joueur, avertissement et bandeau : qui voit quoi", function()
		True(R.IsNewPlayer({}), "aucune arrivée vue : nouveau")
		True(not R.IsNewPlayer({ Arrival = true }), "arrivée vue : revient")
		True(R.NeedsWarning({}, "FlashWarning"), "avertissement jamais vu")
		True(not R.NeedsWarning({ FlashWarning = true }, "FlashWarning"), "avertissement déjà vu")
		True(not R.NeedsWarning({}, ""), "identifiant vide : jamais")
		True(R.NewsDue({ Arrival = true }, "News1", false, true), "joueur qui revient : bandeau")
		True(not R.NewsDue({ Arrival = true, News1 = true }, "News1", false, true), "déjà lu : plus de bandeau")
		True(not R.NewsDue({}, "News1", true, true), "nouveau joueur : pas de bandeau")
		True(not R.NewsDue({ Arrival = true }, "News1", false, false), "id non déclaré : jamais (reviendrait)")
	end)

	test("« déjà vu » envoyés à la fin de la séquence", function()
		local ids =
			{ warningId = "FlashWarning", newsId = "News1", warned = true, newsShown = true, newsDeclared = true }
		local marks = R.MarksAfterBoot({ Arrival = true }, ids, false)
		Equal(#marks, 2, "avertissement + bandeau")
		Equal(#R.MarksAfterBoot({ Arrival = true, FlashWarning = true, News1 = true }, ids, false), 0, "rien en double")
		local fresh = R.MarksAfterBoot({}, {
			warningId = "FlashWarning",
			newsId = "News1",
			warned = false,
			newsShown = false,
			newsDeclared = true,
		}, true)
		Equal(#fresh, 1, "nouveau joueur : la nouveauté de cette version est sans objet")
		Equal(fresh[1], "News1")
		local undeclared = R.MarksAfterBoot({}, {
			warningId = "FlashWarning",
			newsId = "News9",
			warned = false,
			newsShown = true,
			newsDeclared = false,
		}, false)
		Equal(#undeclared, 0, "id non déclaré : jamais envoyé (refusé par le serveur)")
	end)

	test("progression réelle : 0 au départ, jamais 100 % avant la fin, 1 à la fin", function()
		Equal(R.Progress(state()), 0, "rien de chargé")
		local all = state({
			gameLoaded = true,
			dataLoaded = true,
			settingsLoaded = true,
			valleyReady = true,
			characterReady = true,
			stationReady = true,
			expectedModels = 10,
			presentModels = 10,
		})
		True(R.Progress(all) <= 0.97, "tout chargé mais pas rendu : ≤ 97 %")
		True(R.Progress(all) >= 0.95, "tout chargé : près de la fin")
		Equal(R.Progress(state({ handedOff = true })), 1, "fin donnée par le contrôleur")
		local half = state({
			gameLoaded = true,
			dataLoaded = true,
			stationReady = true,
			expectedModels = 10,
			presentModels = 5,
		})
		local more = state({
			gameLoaded = true,
			dataLoaded = true,
			stationReady = true,
			expectedModels = 10,
			presentModels = 8,
		})
		True(R.Progress(more) > R.Progress(half), "plus de modèles : plus de progression")
		local unknown = state({ gameLoaded = true, stationReady = true, presentModels = 1000 })
		True(R.Progress(unknown) < 0.97, "compte inconnu : jamais la fin")
		local weird = state({ queueMax = 0 / 0, queueNow = math.huge, expectedModels = 0 / 0, presentModels = -4 })
		local p = R.Progress(weird)
		True(p == p and p >= 0 and p <= 1, "valeurs absurdes : progression bornée")
		local sum = 0
		for _, w in R.Weights do
			sum += w
		end
		True(math.abs(sum - 1) < 1e-9, "poids : somme = 1")
	end)

	test("étapes affichées", function()
		Equal(R.Stage(state()), "Connect")
		Equal(R.Stage(state({ dataLoaded = true })), "Profile")
		Equal(R.Stage(state({ dataLoaded = true, valleyReady = true, characterReady = true })), "Valley")
		Equal(
			R.Stage(state({ dataLoaded = true, valleyReady = true, characterReady = true, stationReady = true })),
			"Station"
		)
		Equal(R.Stage(state({ handedOff = true })), "Ready")
		for _, key in { "Connect", "Profile", "Valley", "Station", "Ready" } do
			True(typeof(Strings.Boot.Stages[key]) == "string", `texte de l'étape {key}`)
			True(typeof(Strings.Boot.English.Stages[key]) == "string", `anglais de l'étape {key}`)
		end
	end)

	test("barre affichée : ne recule jamais, vitesse bornée, atteint la cible", function()
		Equal(R.Step(0.5, 0.2, 0.1), 0.5, "cible plus basse : la barre reste")
		local shown = 0
		for _ = 1, 200 do
			local nextShown = R.Step(shown, 1, 1 / 30)
			True(nextShown >= shown, "jamais en arrière")
			True(nextShown - shown <= R.MaxSpeed / 30 + 1e-9, "vitesse bornée")
			shown = nextShown
		end
		True(shown >= 0.999, "atteint la fin en moins de 7 s")
		Equal(R.Step(0.3, 0 / 0, 0.1), 0.3, "cible absurde : rien ne bouge")
	end)

	test("avertissement : suite automatique seulement si le joueur n'a rien touché", function()
		True(not R.WarningAutoContinue(2.9, false, 3))
		True(R.WarningAutoContinue(3, false, 3))
		True(not R.WarningAutoContinue(30, true, 3), "le joueur choisit : on attend")
		Equal(Config.WarningSeconds, 3, "3 s (demande du créateur)")
	end)

	test("identifiants « déjà vu » déclarés au serveur, sous le plafond", function()
		True(table.find(Cinematics.SeenIds, Config.WarningId) ~= nil, "FlashWarning accepté par le serveur")
		True(table.find(Cinematics.SeenIds, Config.NewsId) ~= nil, "bandeau de la version accepté par le serveur")
		True(#Cinematics.SeenIds <= Limits.SchemaMaxCinematics, `{#Cinematics.SeenIds} identifiants ≤ limite`)
		True(typeof(Strings.Boot.News[Config.NewsId]) == "string", "texte du bandeau")
		True(typeof(Strings.Boot.English.News[Config.NewsId]) == "string", "texte anglais du bandeau")
	end)

	test("durées : avertissement + chargement courts, garde-fous", function()
		True(Config.DarkMaxSeconds + Config.MinLoadingSeconds <= 3, "attente imposée courte")
		True(Config.WarningSeconds + Config.MinLoadingSeconds + Config.DarkMaxSeconds <= 8, "≤ 8 s imposées")
		True(Config.PlayAutoSeconds >= 10 and Config.PlayAutoSeconds <= 30, "« Jouer » part tout seul")
		True(Config.SafetySeconds >= 30, "garde-fou après le pire chargement normal")
	end)

	-- Décision du créateur du 2026-12-10 : le chargement ne montre QUE les conseils de jeu ; annonces « Bientôt » et
	-- secrets sont dans la page « Nouveautés » (tests/unit/NewsPage.spec).
	test(
		"chargement : conseils de jeu seulement, textes courts, français et anglais, rien de la bible §12",
		function()
			local count = 0
			local seen: { [string]: boolean } = {}
			for _, def in Config.Tips do
				count += 1
				True(seen[def.id] == nil, `identifiant unique {def.id}`)
				seen[def.id] = true
				Equal(def.kind, "Tip", `{def.id} : conseil de jeu (ni annonce ni secret au chargement)`)
				local fr = Strings.Boot.Tips[def.id]
				local en = Strings.Boot.English.Tips[def.id]
				True(typeof(fr) == "string" and fr ~= "", `texte français {def.id}`)
				True(typeof(en) == "string" and en ~= "", `texte anglais {def.id}`)
				if typeof(fr) == "string" then
					True(length(fr) <= 90, `{def.id} : {length(fr)} caractères ≤ 90`)
					local lower = string.lower(fr)
					for _, banned in { "lueur", "grotte", "cristal", "robux", "décembre", "janvier" } do
						True(string.find(lower, banned, 1, true) == nil, `{def.id} sans « {banned} »`)
					end
				end
				if typeof(en) == "string" then
					True(length(en) <= 90, `{def.id} anglais : {length(en)} caractères ≤ 90`)
				end
				if def.requires ~= nil or def.untilOn ~= nil then
					local flag = def.requires or def.untilOn
					True(typeof(flag) == "string" and flag ~= "", `drapeau nommé {def.id}`)
				end
			end
			True(count >= 10 and count <= 20, `{count} conseils (10 à 20)`)
			local ordered = R.OrderTips(R.SelectTips(Config.Tips, {}), 7)
			for _, def in ordered do
				Equal(def.kind, "Tip", "ordre du chargement : conseils seulement")
			end
		end
	)

	test("tailles de texte : titre de l'avertissement le plus grand, carte de retour lisible à 3 m", function()
		local sizes = Config.TextSizes
		True(sizes.WarningTitle >= 1.4 * sizes.WarningBody, "titre ≥ 1,4 × texte de l'avertissement")
		-- Référence 1280 × 720 : × 1,5 sur une télé 1080p ; game-ui-design : ≥ 26 px à 1080p sur console.
		for _, key in { "WarningBody", "Welcome", "StationName", "Stars", "ReturnLine", "NewsLine" } do
			True(sizes[key] * 1.5 >= 26, `{key} : {sizes[key] * 1.5} px à 1080p ≥ 26`)
		end
		True(sizes.Welcome >= 1.4 * sizes.ReturnLine, "« Bon retour ! » nettement plus grand que les lignes")
		True(sizes.StationName >= sizes.Welcome, "nom de la station au moins aussi grand que « Bon retour ! »")
	end)

	test("astuces : filtre par drapeaux", function()
		local defs = {
			{ id = "A", kind = "Tip" },
			{ id = "B", kind = "Tip", requires = "Quests" },
			{ id = "C", kind = "Teaser", untilOn = "Races" },
		}
		Equal(#R.SelectTips(defs, {}), 2, "quêtes éteintes : B caché ; courses à venir : C gardé")
		Equal(
			#R.SelectTips(defs, { Quests = true, Races = true }),
			2,
			"quêtes allumées : B ; courses sorties : C caché"
		)
		local kept = R.SelectTips(defs, { Quests = true })
		Equal(#kept, 3)
		-- 2026-12-11 : quêtes du jour allumées (Config/Features.Quests) : l'astuce T12 revient d'elle-même (BootScreen
		-- passe Config/Features tel quel à SelectTips).
		local live = R.SelectTips(Config.Tips, Features :: any)
		local seen = false
		for _, def in live do
			if def.id == "T12" then
				seen = true
			end
		end
		True(seen, "T12 (quêtes du jour) visible avec les vrais drapeaux")
	end)

	test("astuces : ordre déterministe, toutes présentes, alternance", function()
		local defs = {}
		for i = 1, 6 do
			table.insert(defs, { id = `T{i}`, kind = "Tip" })
		end
		for i = 1, 3 do
			table.insert(defs, { id = `B{i}`, kind = "Teaser" })
			table.insert(defs, { id = `S{i}`, kind = "Secret" })
		end
		local a = R.OrderTips(defs, 42)
		local b = R.OrderTips(defs, 42)
		Equal(#a, #defs, "aucune astuce perdue")
		for i = 1, #a do
			Equal(a[i].id, b[i].id, "même graine : même ordre")
		end
		Equal(a[1].kind, "Tip", "une astuce de jeu d'abord")
		Equal(a[2].kind, "Teaser")
		Equal(a[3].kind, "Tip")
		Equal(a[4].kind, "Secret")
		local ids = {}
		for _, def in a do
			ids[def.id] = true
		end
		for _, def in defs do
			True(ids[def.id] == true, `{def.id} présente`)
		end
		Equal(#R.OrderTips({ { id = "X", kind = "Secret" } }, 1), 1, "une seule famille : rien ne bloque")
	end)

	-- Créateur, 2026-12-11 : chargement de 20 à 25 s, « au moins 2 astuces », chacune « environ 6 à 7 s ».
	test("temps de lecture des astuces : 6 à 7 s", function()
		Equal(R.TipSeconds(""), 6, "plancher")
		Equal(R.TipSeconds(string.rep("a", 400)), 7, "plafond")
		True(R.TipSeconds(string.rep("a", 90)) > R.TipSeconds(string.rep("a", 40)), "plus long : plus de temps")
		for _, def in Config.Tips do
			local seconds = R.TipSeconds(Strings.Boot.Tips[def.id] or "")
			True(seconds >= 6 and seconds <= 7, `{def.id} : {seconds} s entre 6 et 7`)
		end
		-- Au moins 2 astuces tiennent dans un chargement de 20 s ; le filet de HandOff reste court.
		True(Config.MinTipsRead >= 2, "au moins 2 astuces")
		True(Config.MinTipsRead * R.TipMaxSeconds <= 20, "2 astuces lues en moins de 20 s")
		True(Config.TipFadeOut < Config.TipFadeIn, "sortie plus courte que l'entrée (motion-design)")
		True(Config.TipFadeIn <= 0.6 and Config.TipRise <= 10, "fondu doux, petite montée")
	end)

	test("astuces lues avant la fin du chargement", function()
		local read = Config.TipReadSeconds
		True(not R.TipsReadEnough(0, 0, 12, 2, read), "rien vu : on attend")
		True(not R.TipsReadEnough(1, 9, 12, 2, read), "une seule astuce : on attend")
		True(not R.TipsReadEnough(2, read - 0.5, 12, 2, read), "2e astuce pas encore lue")
		True(R.TipsReadEnough(2, read, 12, 2, read), "2e astuce lue")
		True(R.TipsReadEnough(3, 0, 12, 2, read), "déjà une 3e : fini")
		True(R.TipsReadEnough(1, read, 1, 2, read), "une seule disponible : elle suffit")
		True(R.TipsReadEnough(0, 0, 0, 2, read), "aucune astuce : rien à attendre")
		True(R.TipsReadEnough(0 / 0, 0 / 0, 0 / 0, 2, read), "valeurs absurdes : jamais bloqué")
	end)

	test("barre de chargement : valeur du chargeur, sinon repli qui avance avec le temps", function()
		local seconds = Config.LoadSeconds
		True(seconds >= 20 and seconds <= 25, "chargement prévu de 20 à 25 s")
		Equal(R.TimeCurve(0, seconds), 0)
		True(math.abs(R.TimeCurve(seconds, seconds) - 0.97) < 1e-9, "0,97 au bout du temps prévu")
		Equal(R.TimeCurve(seconds * 3, seconds), R.TimeCurve(seconds, seconds), "jamais au-delà")
		local previous = -1
		for i = 0, 40 do
			local value = R.TimeCurve(i * seconds / 40, seconds)
			True(value >= previous, "ne recule jamais")
			previous = value
		end
		-- Valeur du chargeur : elle prime, bornée à 0..1.
		Equal(R.Target(0.4, 0.9, 1, seconds, false), 0.4)
		Equal(R.Target(1.7, 0, 0, seconds, false), 1)
		Equal(R.Target(-2, 0.5, 5, seconds, false), 0)
		-- Pas de valeur (ou une valeur invalide) : étapes réelles, jamais plus vite que la courbe.
		Equal(R.Target(nil, 0.9, 0, seconds, false), 0, "rien d'affiché d'emblée")
		Equal(R.Target("x", 0.3, seconds, seconds, false), 0.3, "étapes réelles en retard : elles priment")
		Equal(R.Target(0 / 0, 0.9, seconds / 2, seconds, false), R.TimeCurve(seconds / 2, seconds))
		True(R.Target(nil, 1, seconds * 2, seconds, false) <= 0.97, "jamais 100 % sans la fin")
		-- Fin connue : 1.
		Equal(R.Target(nil, 0, 0, seconds, true), 1)
		Equal(R.Target(0.2, 0, 0, seconds, true), 1)
		-- Étape donnée par le chargeur : seulement une clé connue de Strings.Boot.Stages.
		Equal(R.LeadStage("Valley"), "Valley")
		Equal(R.LeadStage("valley"), nil)
		Equal(R.LeadStage(3), nil)
		for _, key in { "Connect", "Profile", "Valley", "Station", "Ready" } do
			True(typeof(Strings.Boot.Stages[key]) == "string", `texte d'étape {key}`)
		end
		True(typeof(Config.ProgressAttribute) == "string" and Config.ProgressAttribute ~= "", "attribut nommé")
	end)

	test("piste : toujours en descente, skieur incliné vers le bas", function()
		local _, previous = R.TrackPoint(0)
		for i = 1, 100 do
			local x, y = R.TrackPoint(i / 100)
			True(y > previous, `descente à t = {i / 100}`)
			True(x >= 0 and x <= 1 and y >= 0 and y <= 1, "dans la boîte")
			previous = y
			True(R.TrackAngle(i / 100, 1000, 56) > 0, "inclinaison vers le bas")
		end
		local x0 = R.TrackPoint(-3)
		local x1 = R.TrackPoint(9)
		Equal(x0, 0, "borné à 0")
		Equal(x1, 1, "borné à 1")
	end)

	test("carte de la station : valeurs assainies", function()
		local s = R.ReturnSummary("Steve\n", 7, -3)
		Equal(s.name, "Steve", "caractères de contrôle retirés")
		Equal(s.stars, 5, "étoiles bornées à 5")
		Equal(s.skiers, 0, "skieurs jamais négatifs")
		local t = R.ReturnSummary(nil, 0 / 0, 12.7)
		Equal(t.name, "")
		Equal(t.stars, 0)
		Equal(t.skiers, 12)
		Equal(R.StarsGlyphs(3), "★★★☆☆")
		Equal(R.StarsGlyphs(99), "★★★★★")
		Equal(Strings.Fill(Strings.Boot.Return.Station, { name = "Steve" }), "La station de Steve")
	end)

	test("pluie de billets : bornée et déterministe", function()
		Equal(#R.BillRain(500, 1), 40, "40 billets au plus")
		Equal(#R.BillRain(-2, 1), 0)
		local a = R.BillRain(14, 7)
		local b = R.BillRain(14, 7)
		for i, bill in a do
			Equal(bill.x, b[i].x, "même graine : même pluie")
			True(bill.x >= 0 and bill.x <= 1, "dans la carte")
			True(bill.delay >= 0 and bill.delay <= 0.6, "départs étalés ≤ 0,6 s")
			True(bill.delay + bill.fall <= 2.2, "fini avant la fin de la couche (2,2 s)")
			True(bill.size >= 0.8 and bill.size <= 1.2)
		end
	end)

	test("textes : parité français / anglais des clés de Strings.Boot", function()
		local fr = Strings.Boot
		local en = Strings.Boot.English
		for _, section in { "Warning", "Stages", "Kinds", "Hints", "Return", "News", "Tips" } do
			local frKeys = keysOf(fr[section])
			local enKeys = keysOf(en[section])
			for key in frKeys do
				True(enKeys[key] == true, `anglais : {section}.{key}`)
			end
			for key in enKeys do
				True(frKeys[key] == true, `français : {section}.{key}`)
			end
		end
		True(length(fr.Warning.Title) <= 40, "titre de l'avertissement court")
	end)
end
