--!strict
-- HeritageCinematic.spec : tests des règles pures de « L'héritage d'Émile » (Utilities/HeritageCinematicRules) et de ses
-- données (Config/HeritageCinematic, Config/CinematicShots.Heritage) : horloge calée sur la musique (risque 1), pistes,
-- abaissement M11, noirs, fondus flous, étalonnages et mise au point, gestes (risque 6), format d'écran et cadre
-- (risque 7), niveau de particules (risque 10), indication et maintien pour passer, options de débogage, séquence
-- (17 plans, 8 plans du découpage, coupes, sujets clés), « déjà vu ». Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CinematicShots = require(ReplicatedStorage.Shared.Config.CinematicShots)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local Config = require(ReplicatedStorage.Shared.Config.HeritageCinematic)
local Rules = require(ReplicatedStorage.Shared.Utilities.HeritageCinematicRules)
local ShotRules = require(ReplicatedStorage.Shared.Utilities.ShotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local CLOCK: Rules.ClockConfig = { ResyncSeconds = 0.25, StallSeconds = 0.3, MaxStep = 0.5 }

local function heritage(): ShotRules.Sequence
	local found = CinematicShots.Sequences.Heritage
	assert(found, "séquence Heritage absente")
	return found
end

return function(test: TestKit.TestFn)
	test("Horloge : suit la musique, ne recule jamais, rattrape un son en avance", function()
		local state = Rules.ClockNew(0)
		local t, source = Rules.ClockStep(state, 0.1, 0.1, CLOCK)
		Equal(source, "Music")
		Near(t, 0.1, 1e-6)
		t = Rules.ClockStep(state, 0.2, 0.18, CLOCK)
		Near(t, 0.18, 1e-6, "suit TimePosition")
		t = Rules.ClockStep(state, 0.3, 0.17, CLOCK)
		Near(t, 0.18, 1e-6, "son qui recule à peine : image tenue")
		t = Rules.ClockStep(state, 0.31, 0.9, CLOCK)
		Near(t, 0.9, 1e-6, "son en avance (saccade) : l'image saute")
	end)

	test("Horloge : repli interne sans son, pas plafonné, recalage d'un son en retard, son bloqué", function()
		local state = Rules.ClockNew(0)
		local t, source, resync = Rules.ClockStep(state, 0.1, nil, CLOCK)
		Equal(source, "Internal")
		Near(t, 0.1, 1e-6)
		Equal(resync, false)
		t = Rules.ClockStep(state, 2.1, nil, CLOCK)
		Near(t, 0.6, 1e-6, "saccade de 2 s : +MaxStep seulement")
		t, source, resync = Rules.ClockStep(state, 2.2, 0.1, CLOCK)
		Equal(source, "Internal")
		Equal(resync, true, "son en retard de plus de 0,25 s : recalage")
		Near(t, 0.7, 1e-6)
		local stalled = Rules.ClockNew(0)
		Rules.ClockStep(stalled, 0.1, 0.1, CLOCK)
		Rules.ClockStep(stalled, 0.2, 0.2, CLOCK)
		Rules.ClockStep(stalled, 0.3, 0.2, CLOCK)
		local _, src, again = Rules.ClockStep(stalled, 0.6, 0.2, CLOCK)
		Equal(src, "Internal", "TimePosition immobile plus de 0,3 s")
		Equal(again, true)
		local short = Rules.ClockNew(5, 31)
		Near(short.t, 31, 1e-6, "départ de la version courte")
	end)

	test("Pistes : M1, M9, positions, fondu de sortie, abaissement M11, piste de départ", function()
		local tracks = Config.Tracks
		Equal(#tracks, 2)
		Near(tracks[1].from, 0.25, 1e-6, "M1 : 1re note de piano à 0,25")
		Near(tracks[2].from, 31.0, 1e-6, "M9 : Returning Hope à 31,0")
		Near(tracks[2].to, Config.Duration, 1e-6)
		local index, position = Rules.TrackAt(tracks, 10)
		Equal(index, 1)
		Near(position :: number, tracks[1].startAt + 9.75, 1e-6)
		index = Rules.TrackAt(tracks, 0.1)
		Nil(index, "avant la 1re note : pas de piste")
		index, position = Rules.TrackAt(tracks, 32)
		Equal(index, 2)
		Near(Rules.TrackTime(tracks[2], position :: number), 32, 1e-6)
		Near(Rules.TrackEnvelope(tracks[2], 34, nil), 1, 1e-6)
		Near(Rules.TrackEnvelope(tracks[2], 37.5, nil), 0.12, 1e-6, "M11 : musique à 12 % pendant le silence")
		Near(Rules.TrackEnvelope(tracks[2], 38.75, nil), 1, 1e-6, "M11 : remontée en 0,5 s à 38,25")
		True(Rules.TrackEnvelope(tracks[2], 44.5, nil) < 0.6, "M13 : fondu de sortie")
		Near(Rules.TrackEnvelope(tracks[2], 45.5, nil), 0, 1e-6)
		True(Rules.TrackEnvelope(tracks[1], 10, 9.9) < 1, "arrivée tardive : fondu d'entrée depuis l'arrivée")
		Equal(Rules.FirstTrackFrom(tracks, 0), 1)
		Equal(Rules.FirstTrackFrom(tracks, Config.ShortFrom), 2, "version courte : piste 2")
	end)

	test("Noirs et fondus flous : noir au départ, FN1, FN2, fin au noir ; flou maximal sur la coupe", function()
		Near(Rules.BlackAt(Config.BlackKeys, 0), 1, 1e-6)
		Near(Rules.BlackAt(Config.BlackKeys, 4.9), 1, 1e-6, "plan 1 : noir")
		Near(Rules.BlackAt(Config.BlackKeys, 8), 0, 1e-6)
		Near(Rules.BlackAt(Config.BlackKeys, 25.1), 1, 1e-6, "FN1 tenu")
		Near(Rules.BlackAt(Config.BlackKeys, 31.0), 1, 1e-6, "FN2 : ouverture du présent au noir")
		Near(Rules.BlackAt(Config.BlackKeys, 33), 0, 1e-6)
		Near(Rules.BlackAt(Config.BlackKeys, Config.Duration), 1, 1e-6, "fin au noir")
		Near(Rules.BlurAt(Config.BlurKeys, 12.0), 1, 1e-6, "FF1 : coupe au plus flou")
		Near(Rules.BlurAt(Config.BlurKeys, 13), 0, 1e-6)
		True(Rules.BlurAt(Config.BlurKeys, 11.9) > 0 and Rules.BlurAt(Config.BlurKeys, 11.9) < 1)
		True(Config.VeilMax <= 0.25 + 1e-6, "voile de 25 % au plus")
		for _, key in Config.BlurKeys do
			local cut = (key.from + key.to) / 2
			True(ShotRules.OnGrid(cut), `fondu flou centré sur la grille ({cut})`)
		end
	end)

	test("Étalonnages : clés connues et triées, fondu enchaîné, heure par le plus court chemin", function()
		local last = -1
		for _, key in Config.GradeKeys do
			True(Config.Grades[key.grade] ~= nil, `étalonnage {key.grade} défini`)
			True(key.at > last, "clés triées")
			last = key.at
		end
		local a, b, alpha = Rules.GradeAt(Config.GradeKeys, 5.75)
		Equal(a, "G1Reveal")
		Equal(b, "G1")
		True(alpha > 0 and alpha < 1, "révélation de la vieille photo")
		a, b = Rules.GradeAt(Config.GradeKeys, 27)
		Equal(a, "G3", "plan 5 : nuit bleue")
		Equal(b, "G3")
		a = Rules.GradeAt(Config.GradeKeys, 42.5)
		Equal(a, "G5b", "plan 8 : or chaud")
		local mid = Rules.LerpGrade(Config.Grades.G4, Config.Grades.G5, 0.5)
		Near(mid.saturation, (Config.Grades.G4.saturation + Config.Grades.G5.saturation) / 2, 1e-6)
		Near(Rules.LerpClock(23, 1, 0.5), 0, 1e-6, "minuit")
		Near(Config.Grades.G1.saturation, -0.35, 1e-6, "G1 : saturation -0,35 (découpage §4)")
		Near(Config.Grades.G5.saturation, 0.08, 1e-6)
	end)

	test("Mise au point : sautée à la coupe, glissée avant une clé avec fondu", function()
		local f = Rules.FocusAt(Config.FocusKeys, 12.5)
		Near(f.focus, 2, 1e-6, "3a : mise au point à 2 studs")
		local g = Rules.FocusAt(Config.FocusKeys, 13.9)
		True(g.focus > 2 and g.focus < 3, "3b : la mise au point suit le visage")
		local h = Rules.FocusAt(Config.FocusKeys, 42.5)
		Near(h.far, 0, 1e-6, "8a : tout est net")
	end)

	test("Gestes : 1re pose avant l'entrée, fenêtre étirée, boucle, dernière pose tenue", function()
		local animations = Config.Animations
		local entries = Rules.PlaysOf(Config.Plays, "EmileBolt")
		Equal(#entries, 4)
		local index, pose = Rules.GesturePose(entries, animations, 2)
		Equal(index, 1, "avant la 1re entrée")
		Near(pose, 0, 1e-6, "1re pose")
		index, pose = Rules.GesturePose(entries, animations, 12.875)
		Equal(index, 2)
		Near(pose, 2, 1e-6, "3a : la moitié de la fenêtre de 4 s")
		index, pose = Rules.GesturePose(entries, animations, 9.0)
		Equal(index, 1)
		Near(pose, 0, 1e-6, "boucle de 4 s (plan 2)")
		index, pose = Rules.GesturePose(entries, animations, 16.0)
		Equal(index, 3, "entre deux entrées : la précédente")
		Near(pose, animations.EmileYoung_LookUpSmile.to, 1e-6, "dernière pose tenue")
		for _, play in Config.Plays do
			local animation = animations[play.gesture]
			True(animation ~= nil, `geste {play.gesture} défini`)
			if animation then
				True(string.sub(animation.id, 1, 13) == "rbxassetid://", `{play.gesture} : identifiant`)
				True(
					animation.from >= 0 and animation.to <= animation.length,
					`{play.gesture} : fenêtre dans l'animation`
				)
			end
			True(
				play.to > play.from and play.to <= Config.Duration + 1e-6,
				`{play.actor} : entrée dans la cinématique`
			)
		end
	end)

	test("Format : pas d'élargissement en 4/3, zooms 3c et 8b, bandes, zone sûre, simulation", function()
		local framing = Config.Framing
		Near(Rules.ZoomFactor(nil, 4 / 3, framing), 1, 1e-6)
		Near(Rules.ZoomFactor(Config.Zooms["3c"], 19.5 / 9, framing), 0.92, 1e-6)
		Near(Rules.ZoomFactor(Config.Zooms["3c"], 16 / 9, framing), 1, 1e-6)
		Near(Rules.ZoomFactor(Config.Zooms["8b"], 4 / 3, framing), 0.95, 1e-6)
		Near(Rules.ZoomFactor(Config.Zooms["8b"], 19.5 / 9, framing), 0.9, 1e-6)
		Near(Rules.Letterbox(16 / 9, framing), 0.1, 1e-6)
		Near(Rules.Letterbox(19.5 / 9, framing), 0.03, 1e-6)
		local x43 = Rules.SafeTangents(40, 4 / 3, framing)
		local x169 = Rules.SafeTangents(40, 16 / 9, framing)
		Near(x43, x169, 1e-6, "même zone sûre en 4/3 et 16/9 (44 % du 16/9)")
		local tan = math.tan(math.rad(20))
		Near(x43 / (tan * 4 / 3), 0.587, 0.01, "≈ 60 % centraux du 4/3")
		Near(
			Rules.SimulatedFov(40, 16 / 9, 4 / 3),
			40,
			1e-6,
			"format plus étroit que l'écran : bandes sur les côtés"
		)
		True(Rules.SimulatedFov(40, 16 / 9, 19.5 / 9) > 40, "format plus large : champ réglé plus grand")
	end)

	test(
		"Cadre : correction minimale vers la zone sûre, bornée ; sujet trop petit : resserré par pas de 2°",
		function()
			local yaw, pitch, outside = Rules.Correction(0.1, 0.05, true, 0.3, 0.2, 12)
			Equal(outside, false)
			Near(yaw, 0, 1e-6)
			Near(pitch, 0, 1e-6)
			yaw, pitch, outside = Rules.Correction(0.5, 0, true, 0.3, 0.2, 12)
			Equal(outside, true)
			Near(yaw, math.deg(math.atan(0.5)) - math.deg(math.atan(0.3)), 1e-6)
			yaw = Rules.Correction(-0.2, 0, false, 0.3, 0.2, 12)
			Near(yaw, -12, 1e-6, "sujet derrière : rotation maximale")
			Near(Rules.TightenFov(27, 0.07, 0.06, 2, 20), 27, 1e-6, "assez grand : rien")
			local tight = Rules.TightenFov(27, 0.05, 0.06, 2, 20)
			True(tight < 27 and (27 - tight) % 2 < 1e-6, "pas de 2°")
			Near(Rules.TightenFov(27, 0.01, 0.06, 2, 20), 20, 1e-6, "20° au plus serré")
		end
	)

	test("Particules : niveaux et préréglages", function()
		Equal(Rules.Tier(4, false, 1, 10), "High")
		Equal(Rules.Tier(2, false, 1, 10), "Medium")
		Equal(Rules.Tier(1, false, 1, 10), "Low")
		Equal(Rules.Tier(4, true, 1, 10), "Low", "mode performance")
		Equal(Rules.Tier(5, false, 0, 10), "Low", "personnalisé sans effets d'image")
		Equal(Rules.Tier(0, false, nil, 2), "Low")
		Equal(Rules.Tier(0, false, nil, 9), "High")
		Equal(Rules.Tier(nil, false, nil, nil), "Medium")
		Near(Config.Tiers.Low.factor, 0.33, 1e-6, "x 0,33 en qualité basse")
		Equal(Config.Tiers.Low.lampShadows, false)
		Equal(Config.Tiers.Low.dof, false, "profondeur de champ coupée en qualité basse")
	end)

	test("Interface : indication 3 s puis fondu ; maintien pour passer ; texte en fondu", function()
		Near(Rules.HintAlpha(2.9, 0, 3, 0.4), 1, 1e-6)
		Near(Rules.HintAlpha(3.5, 0, 3, 0.4), 0, 1e-6)
		local since, fire = Rules.HoldStep(nil, true, 10, 0.6)
		Equal(since, 10)
		Equal(fire, false)
		since, fire = Rules.HoldStep(since, true, 10.6, 0.6)
		Equal(fire, true, "0,6 s maintenu")
		since, fire = Rules.HoldStep(since, false, 10.7, 0.6)
		Nil(since, "relâché : on repart de zéro")
		Equal(fire, false)
		local text = Config.Text
		Near(Rules.TextAlpha(0.9, text.at, text.out, text.fade), 0, 1e-6)
		Near(Rules.TextAlpha(2.5, text.at, text.out, text.fade), 1, 1e-6)
		Near(Rules.TextAlpha(4.6, text.at, text.out, text.fade), 0, 1e-6, "sorti avant le plan 2")
		Equal(Config.Text.fallback, "Il y a 30 ans…")
	end)

	test("Options de débogage : bornes, format connu, le reste ignoré", function()
		local options =
			Rules.ParseOptions({ skipAt = 3, slowAudio = true, aspect = "4:3", short = true }, Config.Aspects)
		Equal(options.skipAt, 3)
		Equal(options.slowAudio, true)
		Near(options.aspect :: number, 4 / 3, 1e-6)
		Equal(options.aspectName, "4:3")
		Equal(options.short, true)
		local bad = Rules.ParseOptions({ skipAt = 9, aspect = "1:1", slowAudio = "oui" }, Config.Aspects)
		Nil(bad.skipAt)
		Nil(bad.aspect)
		Equal(bad.slowAudio, false)
		Equal(Rules.ParseOptions(nil, Config.Aspects).replay, false)
	end)

	test(
		"Séquence Heritage : ShotRules.Check, 17 plans, 8 plans du découpage, coupes, sujets clés, 45,5 s",
		function()
			local seq = heritage()
			local problems = ShotRules.Check(seq)
			Equal(#problems, 0, table.concat(problems, " ; "))
			Equal(#seq.shots, 17)
			Near(seq.duration, 45.5, 1e-6, "plan 8 allongé de 0,5 s")
			Near(Config.Duration, seq.duration, 1e-6)
			for plan = 1, 8 do
				True(Rules.PlanStart(seq, plan) ~= nil, `plan {plan} présent`)
			end
			Near(Rules.PlanStart(seq, 6) :: number, Config.ShortFrom, 1e-6, "version courte = plans 6 à 8")
			local cuts = ShotRules.CutTimes(seq)
			local expected = { 12.0, 15.25, 18.0, 25.0, 27.25, 31.0, 36.0, 38.25, 39.75, 42.0, 43.25 }
			Equal(#cuts, #expected, "coupes du découpage")
			for index, at in expected do
				Near(cuts[index] or -1, at, 1e-6, `coupe {index}`)
			end
			for _, shot in seq.shots do
				local code = Rules.ShotCode(shot.name)
				if code ~= "1" and code ~= "7d" then
					True(Config.KeySubjects[code] ~= nil, `plan {code} : sujet clé`)
				end
			end
			Equal(Rules.ShotCode("3c L'enfant"), "3c")
			Equal(Rules.PlanOf("3c L'enfant"), 3)
			Equal(Rules.ShotIndexAt(seq, 0), 1)
			Equal(seq.shots[Rules.ShotIndexAt(seq, 44)].name, "8b La fenetre")
			for _, cue in seq.cues do
				True(CinematicShots.Sounds[cue.sound] ~= nil, `son {cue.sound} relié`)
			end
			Equal(#seq.texts, 1, "un seul texte")
		end
	)

	test("Déjà vu : identifiant connu de CinematicService", function()
		True(table.find(Cinematics.SeenIds, Config.SeenId) ~= nil)
		True(CinematicRules.IsSeenId(Config.SeenId))
		Equal(heritage().seenId, Config.SeenId)
	end)
end
