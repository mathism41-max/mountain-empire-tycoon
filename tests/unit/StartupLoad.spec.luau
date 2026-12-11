--!strict
-- StartupLoad.spec : chargement du début allongé (Utilities/StartupLoadRules, consigne du créateur du 2026-12-11) : poids des phases, barre honnête, durée minimum et plafond par appareil, décision « prêt à lever », valeurs de l'écran, grille de la vallée, relais du voile par l'écran de démarrage. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LoadingVeilRules = require(ReplicatedStorage.Shared.Utilities.LoadingVeilRules)
local StartupLoadRules = require(ReplicatedStorage.Shared.Utilities.StartupLoadRules)
local Streaming = require(ReplicatedStorage.Shared.Config.Streaming)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local R = StartupLoadRules
local CFG = Streaming.Startup

local function parts(value: number): StartupLoadRules.Parts
	return { Stream = value, Station = value, Content = value, Characters = value, Settle = value }
end

return function(test: TestKit.TestFn)
	test("Config : poids de somme 1, minimum pour 2 astuces, plafonds 25 s et 30 s", function()
		local w = CFG.Weights
		Near(w.Stream + w.Station + w.Content + w.Characters + w.Settle, 1, 1e-6)
		True(CFG.MinSeconds >= 12, "2 astuces de 6 à 7 s")
		True(CFG.MaxSeconds <= 25, "plafond PS5 / PC")
		True(CFG.MaxSecondsTouch <= 30 and CFG.MaxSecondsTouch >= CFG.MaxSeconds, "plafond tactile")
		True(CFG.MaxAssetsTouch <= CFG.MaxAssets, "téléphone : moins d'objets préchargés (mémoire)")
	end)

	test("Fraction : bornée, rien à faire = fini", function()
		Equal(R.Fraction(0, 0), 1)
		Equal(R.Fraction(3, 0), 1)
		Equal(R.Fraction(5, 10), 0.5)
		Equal(R.Fraction(12, 10), 1)
		Equal(R.Fraction(0 / 0, 10), 0)
		Equal(R.Fraction(3, 0 / 0), 1)
	end)

	test("Progress : somme pondérée des parts finies, jamais hors de 0..1", function()
		Equal(R.Progress(parts(0)), 0)
		Near(R.Progress(parts(1)), 1, 1e-9)
		local p = parts(0)
		p.Content = 1
		Near(R.Progress(p), CFG.Weights.Content, 1e-9)
		p.Stream = 0.5
		Near(R.Progress(p), CFG.Weights.Content + CFG.Weights.Stream / 2, 1e-9)
		local bad = parts(2) :: any
		bad.Settle = 0 / 0
		local value = R.Progress(bad)
		True(value >= 0 and value <= 1, "valeurs folles bornées")
		Near(R.Progress(bad), 1 - CFG.Weights.Settle, 1e-9)
	end)

	test("CurrentPhase : 1re phase non finie dans l'ordre, puis Ready", function()
		Equal(R.CurrentPhase(parts(0)), R.Order[1])
		local p = parts(1)
		p.Characters = 0.5
		Equal(R.CurrentPhase(p), "Characters")
		Equal(R.CurrentPhase(parts(1)), "Ready")
		True(R.AllDone(parts(1)))
		Equal(R.AllDone(p), false)
	end)

	test("Limits : minimum seulement avec les astuces ; plafond par appareil moins la réserve", function()
		local minimum, maximum = R.Limits(false, true)
		Equal(minimum, CFG.MinSeconds)
		Equal(maximum, CFG.MaxSeconds - CFG.HandOffReserve)
		local _, touchMax = R.Limits(true, true)
		Equal(touchMax, CFG.MaxSecondsTouch - CFG.HandOffReserve)
		local noTips = R.Limits(false, false)
		Equal(noTips, 0, "sans écran d'astuces : fin dès que tout est chargé")
	end)

	test("MakeWindow : comptée depuis la 1re image ; heure illisible = début du chargement", function()
		local w = R.MakeWindow(100, 104, false, true)
		Equal(w.startedAt, 100)
		Equal(w.minAt, 100 + CFG.MinSeconds)
		Equal(w.maxAt, 100 + CFG.MaxSeconds - CFG.HandOffReserve)
		local lost = R.MakeWindow(nil, 104, false, true)
		Equal(lost.startedAt, 104)
		Equal(R.MakeWindow("x", 104, false, true).startedAt, 104)
		Equal(R.MakeWindow(0 / 0, 104, false, true).startedAt, 104)
		Equal(R.MakeWindow(200, 104, false, true).startedAt, 104, "heure dans le futur")
		Equal(R.MakeWindow(104 - 3 * CFG.MaxSecondsTouch, 104, false, true).startedAt, 104, "heure trop ancienne")
	end)

	test("MakeWindow : toujours LoaderFloor s de travail, même après un avant très long", function()
		local w = R.MakeWindow(100, 100 + CFG.MaxSeconds + 5, false, true)
		Equal(w.maxAt, w.loaderAt + CFG.LoaderFloor)
		True(w.minAt <= w.maxAt, "le minimum ne dépasse jamais le plafond")
	end)

	test("Decide : délai max d'abord, puis tout fini ET minimum passé", function()
		local w = R.MakeWindow(0, 2, false, true)
		Equal(R.Decide(5, w, parts(1)), "Wait", "tout chargé à 5 s : on garde les astuces")
		Equal(R.Decide(w.minAt, w, parts(1)), "Ready")
		Equal(R.Decide(w.minAt + 3, w, parts(0.9)), "Wait", "pas fini : on charge encore")
		Equal(R.Decide(w.maxAt, w, parts(0)), "Timeout", "jamais bloqué")
		Equal(R.Decide(0 / 0, w, parts(1)), "Timeout", "heure invalide")
		local quick = R.MakeWindow(0, 2, false, false)
		Equal(R.Decide(3, quick, parts(1)), "Ready", "sans astuces : fin dès que tout est chargé")
	end)

	test("ArrivalProgress : l'avant compte pour ScreenShare, 1 seulement quand tout est chargé", function()
		Near(R.ArrivalProgress(0, false), CFG.ScreenShare, 1e-9)
		Near(R.ArrivalProgress(0.5, false), CFG.ScreenShare + (1 - CFG.ScreenShare) * 0.5, 1e-9)
		Equal(R.ArrivalProgress(1, false), 0.99, "jamais 100 % avant la fin")
		Equal(R.ArrivalProgress(0.3, true), 1)
		Near(R.ArrivalProgress(0 / 0, false), CFG.ScreenShare, 1e-9)
		Near(R.ArrivalProgress(-4, false), CFG.ScreenShare, 1e-9)
	end)

	test("ScreenStage : clés de Strings.Boot.Stages, jamais en arrière dans l'ordre des phases", function()
		local rank = { Valley = 1, Station = 2, Ready = 3 }
		local last = 0
		for _, phase in R.Order do
			local stage = R.ScreenStage(phase)
			True(rank[stage] ~= nil, phase)
			True(rank[stage] >= last, `{phase} : étiquette en arrière`)
			last = rank[stage]
		end
		Equal(R.ScreenStage("Ready"), "Ready")
		Equal(R.ScreenStage("n'importe quoi"), "Valley")
		Equal(R.ScreenStage(nil), "Valley")
	end)

	test("ReadState : attributs lus sans confiance", function()
		local s = R.ReadState(0.4, "Content", true)
		Equal(s.progress, 0.4)
		Equal(s.phase, "Content")
		Equal(s.ready, true)
		local bad = R.ReadState(0 / 0, "Inconnue", "oui")
		Equal(bad.progress, 0)
		Equal(bad.phase, "Waiting")
		Equal(bad.ready, false)
		Equal(R.ReadState(7, nil, nil).progress, 1)
	end)

	test("MaxAssets : plafond du téléphone plus bas", function()
		Equal(R.MaxAssets(false), CFG.MaxAssets)
		Equal(R.MaxAssets(true), CFG.MaxAssetsTouch)
	end)

	test("GridPoints : centres des cases, dans l'emprise, coins inversés tolérés", function()
		local points = R.GridPoints(Vector2.new(-500, -300), Vector2.new(500, 1100), 3, 4)
		Equal(#points, 12)
		for _, p in points do
			True(p.X > -500 and p.X < 500 and p.Y > -300 and p.Y < 1100)
		end
		Equal(points[1], Vector2.new(-500 + 1000 / 6, -300 + 1400 / 8))
		local swapped = R.GridPoints(Vector2.new(500, 1100), Vector2.new(-500, -300), 3, 4)
		Equal(swapped[1], points[1])
		Equal(#R.GridPoints(Vector2.zero, Vector2.one, 0, 0 / 0), 1, "au moins un point")
		Equal(#R.GridPoints(Vector2.new(0 / 0, 0), Vector2.one, 2, 2), 0, "emprise illisible")
	end)

	test("Summary : ligne « [Startup] » avec chaque phase et son temps", function()
		local line = R.Summary({
			kind = "retour",
			decision = "Ready",
			before = 2.5,
			loader = 12,
			minimum = 14,
			maximum = 23,
			progress = 1,
			phases = {
				{ phase = "Stream", seconds = 4.25, detail = "18/18 points" },
				{ phase = "Settle", seconds = nil, detail = "-" },
			},
		})
		True(string.find(line, "[Startup] retour : 14.50 s", 1, true) ~= nil, line)
		True(string.find(line, "Stream 4.25 s (18/18 points)", 1, true) ~= nil, line)
		True(string.find(line, "Settle pas finie", 1, true) ~= nil, line)
		True(string.find(line, "barre 100 %", 1, true) ~= nil, line)
	end)

	test("Voile : levé dès que l'écran de démarrage couvre, sans attendre le monde", function()
		local covered: LoadingVeilRules.Input = {
			elapsed = 2,
			gameLoaded = true,
			worldReady = false,
			nearbyPreloaded = false,
			bootReady = true,
			bootCovers = true,
		}
		Equal(LoadingVeilRules.Decide(covered), "Lift")
		covered.gameLoaded = false
		Equal(LoadingVeilRules.Decide(covered), "Wait", "jeu pas chargé")
		covered.gameLoaded = true
		covered.elapsed = LoadingVeilRules.MinSeconds - 0.01
		Equal(LoadingVeilRules.Decide(covered), "Wait", "pas de clignement")
		local bare: LoadingVeilRules.Input = {
			elapsed = 2,
			gameLoaded = true,
			worldReady = false,
			nearbyPreloaded = false,
			bootReady = true,
			bootCovers = false,
		}
		Equal(LoadingVeilRules.Decide(bare), "Wait", "sans écran de démarrage : règle d'avant (monde prêt)")
	end)
end
