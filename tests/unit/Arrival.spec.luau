--!strict
-- Arrival.spec : arrivée au chargement sans caméra volante (Utilities/ArrivalRules, 2026-12-09) : fin de l'attente de la station, fondu, titre, densité de la neige, réglages et ligne de diagnostic. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArrivalRules = require(ReplicatedStorage.Shared.Utilities.ArrivalRules)
local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local CFG = Cinematics.Arrival

local function state(): ArrivalRules.LoadState
	return {
		elapsed = 2,
		timeout = 6,
		minimum = 0.6,
		streamDone = true,
		expected = 10,
		present = 10,
		preloaded = true,
		stableFor = 0,
		settle = 1.2,
	}
end

return function(test: TestKit.TestFn)
	test("LoadStatus : station complète = Ready", function()
		Equal(ArrivalRules.LoadStatus(state()), "Ready")
		local more = state()
		more.present = 12 -- modèles ajoutés après le compte du serveur
		Equal(ArrivalRules.LoadStatus(more), "Ready")
	end)

	test("LoadStatus : attente tant que le flux, le préchargement ou l'écran minimal ne sont pas finis", function()
		for _, key in { "streamDone", "preloaded" } do
			local s = state() :: any
			s[key] = false
			Equal(ArrivalRules.LoadStatus(s), "Waiting", `{key} faux`)
		end
		local early = state()
		early.elapsed = 0.2
		Equal(ArrivalRules.LoadStatus(early), "Waiting", "écran minimal")
	end)

	test("LoadStatus : modèles manquants, stable depuis Settle s = Settled ; sinon on attend", function()
		local missing = state()
		missing.present = 7
		missing.stableFor = 0.5
		Equal(ArrivalRules.LoadStatus(missing), "Waiting")
		missing.stableFor = 1.2
		Equal(ArrivalRules.LoadStatus(missing), "Settled")
		local unknown = state()
		unknown.expected = nil
		unknown.stableFor = 0.3
		Equal(ArrivalRules.LoadStatus(unknown), "Waiting", "compte inconnu : stabilité exigée")
		unknown.stableFor = 2
		Equal(ArrivalRules.LoadStatus(unknown), "Settled")
	end)

	test("LoadStatus : délai max toujours respecté (même flux en cours), temps NaN = délai", function()
		local late = state()
		late.elapsed = 6
		late.streamDone = false
		late.present = 0
		Equal(ArrivalRules.LoadStatus(late), "Timeout")
		local nan = state()
		nan.elapsed = 0 / 0
		Equal(ArrivalRules.LoadStatus(nan), "Timeout")
	end)

	test("Config : délai max ~6 s, titre ~3 s, neige réduite au départ", function()
		Equal(CFG.LoadTimeout, 6)
		True(CFG.MinCover < CFG.LoadTimeout and CFG.Settle < CFG.LoadTimeout)
		local title = ArrivalRules.TitleDuration(CFG.TitleIn, CFG.TitleHold, CFG.TitleOut)
		True(title >= 2.5 and title <= 4, `titre ~3 s ({title})`)
		True(CFG.SnowStart > 0 and CFG.SnowStart < 1, "densité de départ réduite")
		True(CFG.SnowBaseRate > 0 and CFG.SnowBaseRate <= 120, "budget PS5 : densité légère")
		True(CFG.CoverFade > 0 and CFG.CoverFade <= 1.5, "fondu doux et court")
	end)

	test("CoverAlpha : plein au début, jeu visible après le fondu, monotone", function()
		Equal(ArrivalRules.CoverAlpha(0, 0.9), 1)
		Equal(ArrivalRules.CoverAlpha(0.9, 0.9), 0)
		Equal(ArrivalRules.CoverAlpha(5, 0.9), 0)
		local previous = 1
		for i = 1, 9 do
			local a = ArrivalRules.CoverAlpha(i / 10, 0.9)
			True(a <= previous, "décroissant")
			previous = a
		end
		Equal(ArrivalRules.CoverAlpha(0, 0), 0, "sans fondu")
	end)

	test("TitleAlpha : apparition, plein, disparition, rien hors de la plage", function()
		local fi, hold, fo = 0.5, 2.2, 0.6
		Equal(ArrivalRules.TitleAlpha(-1, fi, hold, fo), 0)
		Equal(ArrivalRules.TitleAlpha(0, fi, hold, fo), 0)
		Equal(ArrivalRules.TitleAlpha(1, fi, hold, fo), 1)
		Near(ArrivalRules.TitleAlpha(0.25, fi, hold, fo), 0.5, 1e-9, "mi-apparition")
		Near(ArrivalRules.TitleAlpha(3.3, fi, hold, fo), 0, 1e-9, "fin (arrondi flottant de 0,5 + 2,2 + 0,6)")
		Equal(ArrivalRules.TitleAlpha(10, fi, hold, fo), 0)
		Equal(ArrivalRules.TitleAlpha(0 / 0, fi, hold, fo), 0)
		Near(ArrivalRules.TitleDuration(fi, hold, fo), 3.3, 1e-9)
	end)

	test("SnowFactor : densité réduite, remontée progressive, arrêt après la fin", function()
		Near(ArrivalRules.SnowFactor(0, 0.25, 4, 2.5), 0.25, 1e-9, "départ réduit")
		Equal(ArrivalRules.SnowFactor(4, 0.25, 4, 2.5), 1, "pleine densité après la montée")
		local previous = 0
		for i = 0, 40 do
			local f = ArrivalRules.SnowFactor(i / 10, 0.25, 4, 2.5)
			True(f >= previous - 1e-12, "croissant pendant la montée")
			previous = f
		end
		Equal(ArrivalRules.SnowFactor(5, 0.25, 4, 2.5, 5), 1, "au moment de la fin")
		Equal(ArrivalRules.SnowFactor(7.5, 0.25, 4, 2.5, 5), 0, "arrêtée SnowOut s après")
		True(ArrivalRules.SnowFactor(6, 0.25, 4, 2.5, 5) < 1, "en train de s'arrêter")
		Near(ArrivalRules.SnowFactor(0 / 0, 0.25, 4, 2.5), 0.25, 1e-9, "NaN : densité de départ")
	end)

	test("SnowRate : réglage « Flocons et météo » appliqué, valeurs illisibles bornées", function()
		Equal(ArrivalRules.SnowRate(60, 100, 1), 60)
		Equal(ArrivalRules.SnowRate(60, 50, 1), 30)
		Equal(ArrivalRules.SnowRate(60, 25, 0.5), 7.5)
		Equal(ArrivalRules.SnowRate(60, nil, 1), 60, "réglage absent : 100 %")
		Equal(ArrivalRules.SnowRate(60, 0 / 0, 1), 60, "réglage NaN : 100 %")
		Equal(ArrivalRules.SnowRate(60, 500, 1), 60, "borné à 100 %")
		Equal(ArrivalRules.SnowRate(60, 100, 0 / 0), 0, "facteur NaN : rien")
		Equal(ArrivalRules.SnowRate(-5, 100, 1), 0)
	end)

	test("ShowTitle : titre sauf cinématiques désactivées ; Choose garde ArrivalReturn au retour", function()
		local enum = Settings.Enums.Cinematics
		True(ArrivalRules.ShowTitle(enum.Full))
		True(ArrivalRules.ShowTitle(enum.Short))
		Equal(ArrivalRules.ShowTitle(enum.Off), false)
		-- Retour : l'arrivée simple garde l'identifiant ArrivalReturn (Started / Ended) ; désactivées : nil.
		Equal((CinematicRules.Choose("Arrival", false, enum.Full)), "ArrivalReturn")
		Equal((CinematicRules.Choose("Arrival", false, enum.Off)), nil)
		Equal((CinematicRules.Choose("Arrival", true, enum.Full)), "Opening", "premier lancement : ouverture gardée")
	end)

	test("ExpectedCount : attribut du serveur lu sans confiance", function()
		Equal(ArrivalRules.ExpectedCount(12), 12)
		Equal(ArrivalRules.ExpectedCount(3.7), 3)
		Equal(ArrivalRules.ExpectedCount(0), 0)
		Equal(ArrivalRules.ExpectedCount(-1), nil)
		Equal(ArrivalRules.ExpectedCount(0 / 0), nil)
		Equal(ArrivalRules.ExpectedCount(math.huge), nil)
		Equal(ArrivalRules.ExpectedCount("12"), nil)
		Equal(ArrivalRules.ExpectedCount(nil), nil)
	end)

	test("Summary : ligne [Arrival] avec durée, modèles prêts / attendus, délai max", function()
		local line = ArrivalRules.Summary({
			kind = "retour",
			seconds = 2.346,
			present = 14,
			expected = 16,
			status = "Settled",
			stream = "ok",
		})
		True(string.find(line, "[Arrival] retour : chargement 2.35 s", 1, true) ~= nil, line)
		True(string.find(line, "station 14/16 modèles prêts", 1, true) ~= nil, line)
		True(string.find(line, "délai max atteint : non", 1, true) ~= nil, line)
		local timeout = ArrivalRules.Summary({
			kind = "premier lancement",
			seconds = 6.01,
			present = 0,
			expected = nil,
			status = "Timeout",
			stream = "timeout",
		})
		True(string.find(timeout, "station 0/? modèles prêts", 1, true) ~= nil, timeout)
		True(string.find(timeout, "délai max atteint : oui", 1, true) ~= nil, timeout)
	end)
end
