--!strict
-- Streaming.spec : correctifs du chargement par morceaux (audit docs/reports/perf-chargement-fable-2026-12-11.md) : hauteur des visiteurs sans cache d'échec (C-03), foule R15 (C-05), téléports (C-04), garde-fou des réglages (C-01), compteur par station (C-14), arrivée élargie et délai par appareil (C-02, C-16), apparitions étalées et fondues (C-06). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArrivalRules = require(ReplicatedStorage.Shared.Utilities.ArrivalRules)
local Streaming = require(ReplicatedStorage.Shared.Config.Streaming)
local StreamingRules = require(ReplicatedStorage.Shared.Utilities.StreamingRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local GROUND = { RetrySeconds = 0.5, MissGraceSeconds = 6 }
local CROWD = { HoldSeconds = 5, TemplatePreloadSeconds = 3 }

return function(test: TestKit.TestFn)
	test("C-03 : un rayon qui touche le terrain est mis en cache", function()
		local r = StreamingRules.Ground(812.5, 700, nil, 10, GROUND)
		Equal(r.height, 812.5)
		Equal(r.cache, true)
		Equal(r.hide, false)
		Nil(r.firstMissAt)
		Nil(r.retryAt)
	end)

	test("C-03 : un rayon raté n'est JAMAIS mis en cache, figurant rangé pendant le délai de grâce", function()
		local first = StreamingRules.Ground(nil, 700, nil, 10, GROUND)
		Equal(first.cache, false, "échec en cache")
		Equal(first.hide, true, "figurant rangé")
		Equal(first.height, 700, "hauteur de repli")
		Equal(first.firstMissAt, 10)
		Near(first.retryAt :: number, 10.5, 1e-9)
		-- Nouvel échec 3 s plus tard : premier échec gardé, toujours rangé, toujours sans cache.
		local again = StreamingRules.Ground(nil, 700, first.firstMissAt, 13, GROUND)
		Equal(again.cache, false)
		Equal(again.hide, true)
		Equal(again.firstMissAt, 10)
		-- Au-delà du délai de grâce : repli montré (case sans terrain), mais toujours sans cache (nouvel essai).
		local late = StreamingRules.Ground(nil, 700, 10, 16.5, GROUND)
		Equal(late.cache, false)
		Equal(late.hide, false)
		Near(late.retryAt :: number, 17, 1e-9)
		-- Le terrain arrive enfin : vraie hauteur, en cache.
		local found = StreamingRules.Ground(640, 700, 10, 18, GROUND)
		Equal(found.cache, true)
		Equal(found.height, 640)
	end)

	test("C-03 : hauteur NaN ou infinie = échec ; premier échec dans le futur ou invalide = maintenant", function()
		local nan = StreamingRules.Ground(0 / 0, 700, nil, 5, GROUND)
		Equal(nan.cache, false)
		local inf = StreamingRules.Ground(math.huge, 700, nil, 5, GROUND)
		Equal(inf.cache, false)
		local future = StreamingRules.Ground(nil, 700, 99, 5, GROUND)
		Equal(future.firstMissAt, 5)
		Equal(future.hide, true)
	end)

	test("C-05 : foule R15 seulement préchargée ; attente au démarrage ; repli après le délai", function()
		Equal(StreamingRules.CrowdMode(false, 8, true, 0, CROWD), "Legacy", "réglage Legacy ou qualité basse")
		Equal(StreamingRules.CrowdMode(true, 8, true, 0.2, CROWD), "R15", "gabarits prêts et préchargés")
		Equal(StreamingRules.CrowdMode(true, 8, false, 1, CROWD), "Hold", "préchargement en cours")
		Equal(StreamingRules.CrowdMode(true, 0, false, 1, CROWD), "Hold", "gabarits pas encore construits")
		Equal(StreamingRules.CrowdMode(true, 0, true, 4.9, CROWD), "Hold")
		Equal(StreamingRules.CrowdMode(true, 8, false, 5, CROWD), "R15", "délai passé : montrée quand même")
		Equal(StreamingRules.CrowdMode(true, 0, false, 5, CROWD), "Legacy", "délai passé sans gabarit")
		Equal(StreamingRules.CrowdMode(true, 0 / 0, true, 9, CROWD), "Legacy", "compte invalide")
	end)

	test("C-04 : préchargement seulement au-delà de MinStuds ; échéance = acceptation + MaxWaitSeconds", function()
		local cfg = { MinStuds = 300, RequestTimeout = 3, MaxWaitSeconds = 2 }
		Equal(StreamingRules.ShouldPrestream(Vector3.zero, Vector3.new(0, 0, 250), cfg), false)
		Equal(StreamingRules.ShouldPrestream(Vector3.zero, Vector3.new(0, 1300, 200), cfg), true, "sommet")
		Equal(StreamingRules.ShouldPrestream(nil, Vector3.new(1, 0, 0), cfg), true, "départ inconnu")
		Near(StreamingRules.WaitDeadline(100, cfg), 102, 1e-9)
		True(Streaming.Teleport.MaxWaitSeconds < 2.5, "sous MOVE_TIMEOUT de UI/SummitUi")
	end)

	test("C-01 : valeurs lues en texte, écarts triés, ligne [Streaming]", function()
		Equal(StreamingRules.ValueText(Enum.StreamOutBehavior.Opportunistic), "Opportunistic")
		Equal(StreamingRules.ValueText(3072), "3072")
		Equal(StreamingRules.ValueText(true), "true")
		Equal(StreamingRules.ValueText(nil), "?")
		Equal(StreamingRules.ValueText(1.5), "1.50")
		local good: { [string]: string } = {
			StreamingEnabled = "true",
			StreamingTargetRadius = "3072",
			StreamingMinRadius = "64",
			StreamingIntegrityMode = "PauseOutsideLoadedArea",
			StreamOutBehavior = "Opportunistic",
			ModelStreamingBehavior = "Default",
		}
		Equal(#StreamingRules.SettingsDiff(good, Streaming.Expected), 0, "place conforme")
		local changed = table.clone(good)
		changed.StreamingTargetRadius = "2048"
		changed.StreamingMinRadius = nil
		local diffs = StreamingRules.SettingsDiff(changed, Streaming.Expected)
		Equal(#diffs, 2)
		Equal(diffs[1], "StreamingMinRadius = ? (attendu 64)")
		Equal(diffs[2], "StreamingTargetRadius = 2048 (attendu 3072)")
		local line = StreamingRules.SettingsLine(changed, Streaming.Logged, diffs)
		True(string.find(line, "[Streaming] réglages du place : StreamingEnabled=true", 1, true) == 1, line)
		True(string.find(line, "2 écart(s)", 1, true) ~= nil, line)
		True(string.find(StreamingRules.SettingsLine(good, Streaming.Logged, {}), "conforme", 1, true) ~= nil)
	end)

	test("C-14 : alerte une fois au passage du plafond, une fois au retour", function()
		local event, over = StreamingRules.StationAlert(false, 1500, 2000)
		Equal(event, "None")
		Equal(over, false)
		event, over = StreamingRules.StationAlert(false, 2001, 2000)
		Equal(event, "Over")
		Equal(over, true)
		event, over = StreamingRules.StationAlert(true, 2600, 2000)
		Equal(event, "None", "pas de répétition")
		Equal(over, true)
		event, over = StreamingRules.StationAlert(true, 2000, 2000)
		Equal(event, "Back")
		Equal(over, false)
		Equal(Streaming.StationInstanceWarn, 2000)
	end)

	test("C-16 : délai max de l'arrivée selon l'appareil", function()
		Equal(StreamingRules.IsTouchOnly(true, false, false), true, "téléphone")
		Equal(StreamingRules.IsTouchOnly(true, false, true), false, "tablette + manette")
		Equal(StreamingRules.IsTouchOnly(false, false, true), false, "PS5")
		Equal(StreamingRules.LoadTimeout(false), Streaming.Arrival.LoadTimeout)
		Equal(StreamingRules.LoadTimeout(true), Streaming.Arrival.LoadTimeoutTouch)
		True(Streaming.Arrival.LoadTimeoutTouch >= Streaming.Arrival.LoadTimeout)
	end)

	test("C-02 : points lointains dans le champ de la caméra (2 distances x 3 directions)", function()
		local cfg = table.clone(Streaming.Arrival) :: any
		local points = StreamingRules.FocusPoints(Vector3.new(10, 50, 20), Vector3.new(0, 0, -2), cfg)
		Equal(#points, #cfg.FocusDistances * #cfg.FocusAnglesDeg)
		-- Point droit devant à 400 studs : même hauteur, 400 studs vers -Z.
		local ahead = points[2]
		Near(ahead.X, 10, 1e-3) -- Vector3 en float32
		Near(ahead.Y, 50, 1e-3)
		Near(ahead.Z, 20 - 400, 1e-3)
		for _, point in points do
			local flat = Vector3.new(point.X - 10, 0, point.Z - 20)
			True(flat.Z < 0, "devant l'avatar")
		end
		Equal(#StreamingRules.FocusPoints(Vector3.zero, Vector3.new(0, 1, 0), cfg), 0, "regard vertical : aucun point")
		True(StreamingRules.Within(Vector3.new(0, 500, 0), Vector3.new(300, 0, 400), 500), "à plat, hauteur ignorée")
		True(not StreamingRules.Within(Vector3.zero, Vector3.new(300, 0, 401), 500))
	end)

	test("C-02 : l'arrivée attend la forêt proche stable, jamais au-delà du délai max", function()
		local base: ArrivalRules.LoadState = {
			elapsed = 2,
			timeout = 8,
			minimum = 0.6,
			streamDone = true,
			expected = 10,
			present = 10,
			preloaded = true,
			stableFor = 0,
			settle = 1.2,
			forestStableFor = 0.4,
			forestSettle = 1,
		}
		Equal(ArrivalRules.LoadStatus(base), "Waiting", "sapins encore en arrivée")
		local settled = table.clone(base)
		settled.forestStableFor = 1.1
		Equal(ArrivalRules.LoadStatus(settled), "Ready")
		local none = table.clone(base)
		none.forestSettle = nil
		none.forestStableFor = nil
		Equal(ArrivalRules.LoadStatus(none), "Ready", "pas de forêt suivie : comme avant")
		local late = table.clone(base)
		late.elapsed = 8
		Equal(ArrivalRules.LoadStatus(late), "Timeout", "délai max prioritaire")
		local line = ArrivalRules.Summary({
			kind = "retour",
			seconds = 3,
			present = 10,
			expected = 10,
			status = "Ready",
			stream = "ok",
			forest = 42,
			timeout = 10,
		})
		True(string.find(line, "sapins proches 42", 1, true) ~= nil, line)
		True(string.find(line, "(délai max 10.00 s)", 1, true) ~= nil, line)
	end)

	test("C-06 : au moins un clone par image, puis tant que le budget le permet", function()
		Equal(StreamingRules.SliceContinue(0, 50, 2), true, "toujours un par image")
		Equal(StreamingRules.SliceContinue(3, 1.2, 2), true)
		Equal(StreamingRules.SliceContinue(3, 2.0, 2), false)
		Equal(StreamingRules.SliceContinue(3, 0 / 0, 2), false)
		Equal(StreamingRules.BudgetMs(false), Streaming.Appear.BudgetMs)
		Equal(StreamingRules.BudgetMs(true), Streaming.Appear.BudgetMsTouch)
	end)

	test("C-06 : fondu d'apparition de 1 à 0, plus court avec « réduire les mouvements »", function()
		Equal(StreamingRules.FadeIn(0, 0.3), 1)
		Near(StreamingRules.FadeIn(0.15, 0.3), 0.5, 1e-9)
		Equal(StreamingRules.FadeIn(0.3, 0.3), 0)
		Equal(StreamingRules.FadeIn(0.1, 0), 0, "durée nulle : visible")
		Equal(StreamingRules.FadeIn(0 / 0, 0.3), 0, "temps invalide : visible")
		True(StreamingRules.FadeIn(0.05, 0.3) > StreamingRules.FadeIn(0.2, 0.3), "décroissant")
		Equal(StreamingRules.FadeSeconds(false), Streaming.Appear.FadeSeconds)
		Equal(StreamingRules.FadeSeconds(true), Streaming.Appear.FadeReducedSeconds)
		True(Streaming.Appear.FadeReducedSeconds > 0, "fondu gardé (aucun mouvement)")
	end)
end
