--!strict
-- DayLighting.spec : tests de l'éclairage du cycle jour / nuit (Config/DayLighting, Utilities/DayLightingRules : interpolation entre étapes, soleil qui avance, ordre d'allumage une à une, sauts d'horloge, budget des lumières, mode bas). Propriétaire : lead-luau-developer.
-- DEC-082 (jour doré, soir orangé, nuit bleutée, lanternes et fenêtres ambre) ; docs/TechnicalArchitecture.md,
-- « Éclairage de nuit et transition jour / nuit (U3) ». Les valeurs de lumière se calibrent en jeu ; ici : ordre, bornes,
-- continuité, règles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayLighting = require(ReplicatedStorage.Shared.Config.DayLighting)
local DayLightingRules = require(ReplicatedStorage.Shared.Utilities.DayLightingRules)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local TestKit = require(script.Parent.TestKit)
local Village = require(ReplicatedStorage.Shared.Config.Village)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local E = SettingsRules.Enums

local function colorGap(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end

local function forward(from: number, to: number): number
	local delta = (to - from) % 24
	return if delta > 20 then delta - 24 else delta
end

return function(test: TestKit.TestFn)
	test("Config gelée : étapes croissantes dans [0, 24[, les 5 moments clés de DEC-082 présents", function()
		True(table.isfrozen(DayLighting), "Config gelée")
		True(table.isfrozen(DayLighting.Keyframes), "étapes gelées")
		local names: { [string]: boolean } = {}
		local previous = -1
		for index, frame in DayLighting.Keyframes do
			True(table.isfrozen(frame), `étape {index} gelée`)
			True(frame.At > previous and frame.At < 24, `étape {index} : At croissant`)
			True(frame.Sun >= 0 and frame.Sun < 24, `étape {index} : Sun dans [0, 24[`)
			True(frame.Brightness > 0 and frame.Brightness <= 4, `étape {index} : Brightness`)
			True(frame.Stars >= 0 and frame.Stars <= 5000, `étape {index} : Stars`)
			names[frame.Name] = true
			previous = frame.At
		end
		for _, name in { "Matin", "Jour", "Coucher", "Crépuscule", "Nuit" } do
			True(names[name] == true, `étape « {name} » présente`)
		end
	end)

	test("valeurs du jour = ART_BIBLE §27.4 ; nuit bleutée ; coucher orangé (DEC-082)", function()
		local day = DayLightingRules.Sample(13)
		Near(day.Brightness, 2.6, 1e-9, "Brightness du jour")
		Near(day.Exposure, -0.2, 1e-9, "exposition du jour")
		True(colorGap(day.ShiftTop, Color3.fromHex("FFE6C4")) < 1e-6, "soleil chaud du jour")
		Equal(DayLightingRules.Stage(13), "Jour")
		local night = DayLightingRules.Sample(1)
		True(night.OutdoorAmbient.B > night.OutdoorAmbient.R + 0.1, "nuit bleutée (bleu > rouge)")
		True(night.Brightness < 1.2, "nuit sombre")
		True(night.Stars >= 3000, "étoiles la nuit")
		Equal(DayLightingRules.Stage(1), "Nuit")
		local sunset = DayLightingRules.Sample(17.8)
		True(sunset.ShiftTop.R > sunset.ShiftTop.B + 0.3, "coucher orangé (rouge >> bleu)")
		Equal(DayLightingRules.Stage(18), "Coucher")
		Equal(DayLightingRules.Stage(19), "Crépuscule")
		Equal(DayLightingRules.Stage(8), "Matin")
		-- Ciel rose-violet des planches non repris : la brume du coucher n'est pas plus bleue que rouge.
		True(sunset.FogColor.R >= sunset.FogColor.B, "brume du coucher chaude")
	end)

	test(
		"interpolation : valeurs exactes aux étapes, entre les deux au milieu, continue (y compris à minuit)",
		function()
			for _, frame in DayLighting.Keyframes do
				local look = DayLightingRules.Sample(frame.At)
				Near(look.Brightness, frame.Brightness, 1e-9, `Brightness à {frame.At}`)
				Near(look.Sun, frame.Sun, 1e-9, `Sun à {frame.At}`)
				True(colorGap(look.OutdoorAmbient, frame.OutdoorAmbient) < 1e-6, `OutdoorAmbient à {frame.At}`)
			end
			local frames = DayLighting.Keyframes
			for k = 1, #frames do
				local a, b = frames[k], frames[k % #frames + 1]
				local span = (b.At - a.At) % 24
				local middle = DayLightingRules.Sample(a.At + span / 2)
				local low, high = math.min(a.Brightness, b.Brightness), math.max(a.Brightness, b.Brightness)
				True(
					middle.Brightness >= low - 1e-9 and middle.Brightness <= high + 1e-9,
					`milieu {a.Name} -> {b.Name}`
				)
			end
			-- Continuité : 1 s de jeu de nuit (0,04 h) ne change la luminosité que de peu ; aucun saut à minuit.
			local step = 0.04
			local h = 0
			while h < 24 do
				local a, b = DayLightingRules.Sample(h), DayLightingRules.Sample(h + step)
				True(math.abs(a.Brightness - b.Brightness) < 0.15, `saut de luminosité à {h}`)
				True(colorGap(a.Ambient, b.Ambient) < 0.1, `saut de couleur ambiante à {h}`)
				True(math.abs(forward(a.Sun, b.Sun)) < 0.2, `saut du soleil à {h}`)
				h += step
			end
			local justBefore, midnight = DayLightingRules.Sample(23.999), DayLightingRules.Sample(0)
			Near(justBefore.Brightness, midnight.Brightness, 1e-3, "minuit sans saut")
			-- Entrées absurdes : rendu du jour, jamais d'erreur.
			Near(DayLightingRules.Sample(0 / 0).Brightness, DayLightingRules.Sample(13).Brightness, 1e-9, "NaN")
			Near(DayLightingRules.Sample(37).Brightness, DayLightingRules.Sample(13).Brightness, 1e-9, "37 h = 13 h")
		end
	)

	test("le soleil avance toujours vers l'avant et fait un tour complet en un jour de jeu", function()
		local total = 0
		local previous = DayLightingRules.Sample(0).Sun
		for i = 1, 480 do
			local h = i * 0.05 -- 24 h en 480 pas (entiers : pas d'erreur d'arrondi cumulée)
			local sun = DayLightingRules.Sample(h).Sun
			local delta = forward(previous, sun)
			True(delta >= -1e-9, `soleil qui recule à {h}`)
			True(sun >= 0 and sun < 24, `Sun hors bornes à {h}`)
			total += delta
			previous = sun
		end
		Near(total, 24, 1e-6, "un tour complet")
	end)

	test("fondu d'un saut : bornes exactes, soleil vers l'avant (jour -> nuit passe par le coucher)", function()
		local day, night = DayLightingRules.Sample(13), DayLightingRules.Sample(1)
		local start = DayLightingRules.LerpLook(day, night, 0)
		local finish = DayLightingRules.LerpLook(day, night, 1)
		Near(start.Brightness, day.Brightness, 1e-9)
		Near(finish.Brightness, night.Brightness, 1e-9)
		Near(finish.Sun, night.Sun, 1e-9)
		local middle = DayLightingRules.LerpLook(day, night, 0.5)
		True(middle.Sun > day.Sun and middle.Sun < 24, `soleil vers l'avant : {middle.Sun}`)
		Equal(DayLightingRules.Smooth(0), 0)
		Equal(DayLightingRules.Smooth(1), 1)
		Equal(DayLightingRules.Smooth(2), 1)
		Equal(DayLightingRules.Smooth(0 / 0), 0)
	end)

	test(
		"graines stables : déterministes, dans [0, 1[, différentes d'une fenêtre à l'autre, bien réparties",
		function()
			local a = DayLightingRules.Seed(Vector3.new(12.3, 40, -250.75))
			Equal(DayLightingRules.Seed(Vector3.new(12.3, 40, -250.75)), a, "même position -> même graine")
			local sum, distinct = 0, {} :: { [number]: boolean }
			local count = 0
			for x = -20, 19 do
				for z = -10, 9 do
					local seed = DayLightingRules.Seed(Vector3.new(x * 3, 20, z * 3 - 300))
					True(seed >= 0 and seed < 1, "graine dans [0, 1[")
					sum += seed
					distinct[seed] = true
					count += 1
				end
			end
			local mean = sum / count
			True(mean > 0.4 and mean < 0.6, `graines mal réparties (moyenne {mean})`)
			local unique = 0
			for _ in distinct do
				unique += 1
			end
			True(unique >= count * 0.99, "graines presque toutes différentes")
			Equal(DayLightingRules.Seed(Vector3.new(0 / 0, 0, 0)), 0.5, "NaN -> 0,5")
			-- Bâtiment : ses fenêtres restent groupées autour de la graine du bâtiment.
			local jitter = DayLighting.Schedule.GroupJitter
			for _, own in { 0, 0.3, 0.99 } do
				local seed = DayLightingRules.GroupSeed(0.5, own, jitter)
				True(math.abs(seed - 0.5) <= jitter / 2 + 1e-9, "écart de fenêtre borné")
			end
			True(DayLightingRules.GroupSeed(0.999, 0.99, 1) < 1, "graine de groupe < 1")
			True(DayLightingRules.GroupSeed(0, 0, 1) >= 0, "graine de groupe >= 0")
		end
	)

	test(
		"allumage une à une : éteintes le jour, allumées la nuit, ordre des graines au crépuscule et à l'aube",
		function()
			local s = DayLighting.Schedule
			for _, seed in { 0, 0.25, 0.5, 0.75, 0.999 } do
				True(not DayLightingRules.IsLit(13, seed), `jour : éteinte ({seed})`)
				True(not DayLightingRules.IsLit(s.OnFrom - 0.01, seed), `avant le crépuscule ({seed})`)
				True(DayLightingRules.IsLit(s.OnTo + 0.01, seed), `après le crépuscule ({seed})`)
				True(DayLightingRules.IsLit(1, seed), `nuit : allumée ({seed})`)
				True(DayLightingRules.IsLit(s.OffFrom - 0.01, seed), `fin de nuit : allumée ({seed})`)
				True(not DayLightingRules.IsLit(s.OffTo + 0.01, seed), `matin : éteinte ({seed})`)
			end
			-- Une graine plus petite s'allume avant (et jamais après) une plus grande.
			local seeds = { 0.05, 0.2, 0.45, 0.7, 0.95 }
			local h = s.OnFrom
			local stepsWithChange = 0
			local lastCount = 0
			while h <= s.OnTo + 0.01 do
				local litCount = 0
				for index, seed in seeds do
					local lit = DayLightingRules.IsLit(h, seed)
					if lit then
						litCount += 1
						for k = 1, index - 1 do
							True(DayLightingRules.IsLit(h, seeds[k]), `ordre d'allumage à {h}`)
						end
					end
				end
				True(litCount >= lastCount, `une lumière s'éteint au crépuscule à {h}`)
				if litCount > lastCount then
					stepsWithChange += 1
				end
				lastCount = litCount
				h += 0.01
			end
			Equal(lastCount, #seeds, "toutes allumées à la fin du crépuscule")
			True(stepsWithChange >= 4, "allumage étalé (pas toutes d'un coup)")
			-- Fenêtre du crépuscule : ≈ 1 min de jeu réel (75 s par heure le jour, 25 s la nuit).
			local seconds = (math.min(s.OnTo, 19) - s.OnFrom) * 75 + math.max(0, s.OnTo - 19) * 25
			True(seconds >= 40 and seconds <= 120, `allumage étalé sur {seconds} s`)
			True(not DayLightingRules.IsLit(0 / 0, 0.5), "heure NaN : éteinte")
		end
	)

	test("sauts d'horloge (bouton admin « Nuit », DayCycleSkip) : détection et rattrapage une à une", function()
		True(not DayLightingRules.IsJump(nil, 13), "premier pas : pas un saut")
		True(not DayLightingRules.IsJump(13, 13.0133), "écoulement normal du jour")
		True(not DayLightingRules.IsJump(23.98, 0.02), "passage de minuit")
		True(not DayLightingRules.IsJump(13.01, 13), "petit retour (gigue)")
		True(DayLightingRules.IsJump(13, 19), "jour -> nuit forcée")
		True(DayLightingRules.IsJump(1, 7), "nuit -> jour forcé")
		local catchUp = DayLighting.Schedule.CatchUpSeconds
		-- Juste après un saut de 13 h à 20 h : graine 0,9 encore éteinte, graine 0,05 déjà allumée après 1 s.
		True(not DayLightingRules.LitDuring(20, 13, 1, 0.9), "graine haute pas encore allumée")
		True(DayLightingRules.LitDuring(20, 13, 1, 0.05), "graine basse allumée")
		True(DayLightingRules.LitDuring(20, 13, catchUp, 0.9), "toutes allumées après le rattrapage")
		True(DayLightingRules.LitDuring(20, nil, nil, 0.9), "sans saut : IsLit")
		-- Saut inverse (nuit -> jour) : elles s'éteignent aussi une à une.
		True(DayLightingRules.LitDuring(8, 1, 1, 0.9), "encore allumée juste après le jour forcé")
		True(not DayLightingRules.LitDuring(8, 1, catchUp, 0.9), "éteinte après le rattrapage")
	end)

	test("aspect d'une vitre : éteinte, discrète le jour, néon la nuit", function()
		Equal(DayLightingRules.GlowState(false, true), "Off")
		Equal(DayLightingRules.GlowState(false, false), "Off")
		Equal(DayLightingRules.GlowState(true, false), "Day")
		Equal(DayLightingRules.GlowState(true, true), "Night")
		local g = DayLighting.Glow
		True(g.WindowDayMix >= 0 and g.WindowDayMix < 1, "mélange du jour des fenêtres")
		True(g.BulbDayMix >= 0 and g.BulbDayMix < 1, "mélange du jour des ampoules")
		True(g.WarmColor.R > g.WarmColor.B, "fenêtres ambre")
	end)

	test("budget : ≤ 24 lumières par vallée, les plus proches d'abord, jamais au-delà", function()
		Equal(DayLighting.Budget.MaxLightsPerValley, 24, "TechnicalArchitecture §6")
		-- Les quotas du village (VillageLifeController) tiennent dans le même budget.
		local quota = 0
		for _, n in Village.Life.LightQuota :: { [string]: number } do
			quota += n
		end
		True(quota <= DayLighting.Budget.MaxLightsPerValley, `quotas du village {quota} > budget`)
		Equal(DayLightingRules.Allowance(24, 20), 4)
		Equal(DayLightingRules.Allowance(24, 30), 0)
		Equal(DayLightingRules.Allowance(24, 0 / 0), 0)
		local candidates = {
			{ distance = 50, wanted = true },
			{ distance = 10, wanted = true },
			{ distance = 5, wanted = false },
			{ distance = 30, wanted = true },
			{ distance = 0 / 0, wanted = true },
		}
		local picked = DayLightingRules.PickLights(candidates, 2)
		Equal(picked[1], false, "trop loin pour le budget restant")
		Equal(picked[2], true, "la plus proche")
		Equal(picked[3], false, "ne veut pas (jour ou mode bas)")
		Equal(picked[4], true, "la 2e plus proche")
		Equal(picked[5], false, "distance invalide")
		local none = DayLightingRules.PickLights(candidates, 0)
		for index = 1, #candidates do
			Equal(none[index], false, "budget épuisé")
		end
		-- Propriété : jamais plus que le budget restant, quel que soit le nombre de lampadaires (40 au plus).
		for others = 0, 30, 5 do
			local list = {}
			for k = 1, 40 do
				table.insert(list, { distance = k * 7, wanted = true })
			end
			local allowance = DayLightingRules.Allowance(24, others)
			local on = 0
			for _, value in DayLightingRules.PickLights(list, allowance) do
				if value then
					on += 1
				end
			end
			True(others + on <= 24 or on == 0, `budget dépassé : {others} + {on}`)
		end
	end)

	test(
		"mode bas d'après les Paramètres (Mode performance, Bas, Proposé + Roblox bas, Personnalisé sans effets)",
		function()
			local settings = SettingsRules.Defaults()
			settings.preset = E.Preset.Proposed
			Equal(DayLightingRules.Level(settings, nil), "Full", "Automatique -> Moyen -> complet (PS5)")
			Equal(DayLightingRules.Level(settings, 2), "Low", "Roblox à 2 -> Bas")
			Equal(DayLightingRules.Level(settings, 8), "Full")
			settings.preset = E.Preset.Low
			Equal(DayLightingRules.Level(settings, 10), "Low")
			settings.preset = E.Preset.Ultra
			Equal(DayLightingRules.Level(settings, 1), "Full", "préréglage choisi : respecté")
			settings.perf = true
			Equal(DayLightingRules.Level(settings, 10), "Low", "Mode performance")
			settings.perf = false
			settings.preset = E.Preset.Custom
			settings.graphics.post = E.Post.None
			Equal(DayLightingRules.Level(settings, 10), "Low", "Personnalisé sans effets")
			settings.graphics.post = E.Post.Glow
			Equal(DayLightingRules.Level(settings, 10), "Full")
			local low, full = DayLighting.Low, DayLighting.Full
			True(not low.PointLights and full.PointLights, "mode bas : néon seul")
			True(not low.PostEffects, "mode bas : effets d'image non animés")
			True(
				low.UpdateSeconds >= full.UpdateSeconds and low.GlowSeconds >= full.GlowSeconds,
				"mode bas : moins de pas"
			)
			True(low.StarFactor <= full.StarFactor, "mode bas : moins d'étoiles")
		end
	)
end
