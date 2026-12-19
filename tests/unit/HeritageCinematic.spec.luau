--!strict
-- HeritageCinematic.spec : tests des règles pures de « L'héritage d'Émile » v2 (Utilities/HeritageCinematicRules) et de
-- ses données (Config/HeritageCinematic, Config/CinematicShots.Heritage, UI/Strings) : horloge calée sur la musique,
-- pistes, 6 plans fixes (au moins 6 s, avancée de 2 studs au plus), transitions au noir ou par voile (1 à 1,5 s, tout
-- change pendant la tenue), étalonnages, gestes et poses (coup de clé continu), format d'écran, sous-titres (4 lignes
-- approuvées, frappe, clics, durées), bruitages (calés sur l'image, jamais en retard, rien après la fin), particules,
-- passage, options de débogage, « déjà vu » ; test PS5 du 2026-12-12 : Steve assis (Sit_R15, angle des cuisses),
-- banc et ligne du téléski aux places du nouveau début.
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local CharacterRigs = require(ReplicatedStorage.Shared.Config.CharacterRigs)
local CinematicShots = require(ReplicatedStorage.Shared.Config.CinematicShots)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local Config = require(ReplicatedStorage.Shared.Config.HeritageCinematic)
local NewStartLayout = require(ReplicatedStorage.Shared.Utilities.NewStartLayout)
local Rules = require(ReplicatedStorage.Shared.Utilities.HeritageCinematicRules)
local StartKit = require(ReplicatedStorage.Shared.Config.StartKit)
local ShotRules = require(ReplicatedStorage.Shared.Utilities.ShotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local CLOCK: Rules.ClockConfig = { ResyncSeconds = 0.25, StallSeconds = 0.3, MaxStep = 0.5 }

-- Textes approuvés par le créateur (2026-12-09) ; « Steve » devenu « Marcel » à sa demande (2026-12-19, DEC-193).
local APPROVED_FR = {
	Sub1 = "Il y a 30 ans, Marcel faisait vivre cette station.",
	Sub2 = "Puis, hiver après hiver, les skieurs ne sont plus venus.",
	Sub3 = "Un soir, il a tout arrêté.",
	Sub4 = "Aujourd'hui, c'est à toi de la faire revivre.",
}

local function heritage(): ShotRules.Sequence
	local found = CinematicShots.Sequences.Heritage
	assert(found, "séquence Heritage absente")
	return found
end

-- Strings vit côté client (StarterPlayerScripts.Client.UI) ; absent dans un projet de test sans client.
local function strings(): any
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	local ui = if client then client:FindFirstChild("UI") else nil
	local module = if ui then ui:FindFirstChild("Strings") else nil
	if module and module:IsA("ModuleScript") then
		local ok, value = pcall(require, module)
		if ok then
			return value
		end
	end
	return nil
end

local function blocksAt(t: number): boolean
	for _, tr in Config.Transitions do
		if t >= tr.at - tr.hold / 2 - tr.out - 1e-6 and t <= tr.at + tr.hold / 2 + tr.inn + 1e-6 then
			return true
		end
	end
	return false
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
		local fallback = Rules.ClockNew(0)
		local ti, src = Rules.ClockStep(fallback, 2.1, nil, CLOCK)
		Equal(src, "Internal")
		Near(ti, 0.5, 1e-6, "saccade de 2 s : +MaxStep seulement")
		local short = Rules.ClockNew(5, Config.ShortFrom)
		Near(short.t, 31, 1e-6, "départ de la version courte")
	end)

	test("Pistes : My Mother B (plans 1 à 4), Returning Hope (plans 5 et 6), fondus, piste de départ", function()
		local tracks = Config.Tracks
		Equal(#tracks, 2)
		Near(tracks[1].from, 0.25, 1e-6)
		Near(tracks[2].from, Config.ShortFrom, 1e-6, "Returning Hope sur la sortie du noir du plan 5")
		Near(tracks[2].to, Config.Duration, 1e-6)
		local index, position = Rules.TrackAt(tracks, 10)
		Equal(index, 1)
		Near(position :: number, tracks[1].startAt + 9.75, 1e-6)
		Nil((Rules.TrackAt(tracks, 0.1)), "avant la 1re note : pas de piste")
		Near(Rules.TrackEnvelope(tracks[2], 34, nil), 1, 1e-6)
		True(Rules.TrackEnvelope(tracks[2], 43.5, nil) < 0.6, "fondu de sortie")
		Near(Rules.TrackEnvelope(tracks[2], 44, nil), 0, 1e-6)
		True(Rules.TrackEnvelope(tracks[1], 30.9, nil) < 0.2, "My Mother B éteinte sous le noir de 31")
		Equal(Rules.FirstTrackFrom(tracks, 0), 1)
		Equal(Rules.FirstTrackFrom(tracks, Config.ShortFrom), 2, "version courte : piste 2")
	end)

	test("Plans : 6 plans contigus de 6 s au moins, 44 s, avancée de 2 studs au plus", function()
		local shots = Config.Shots
		Equal(#shots, 6)
		Near(shots[1].from, 0, 1e-6)
		Near(shots[#shots].to, Config.Duration, 1e-6)
		Near(Config.Duration, 44, 1e-6)
		for index, shot in shots do
			Equal(shot.code, index, "codes 1..6 dans l'ordre")
			True(shot.to - shot.from >= Config.MinShotSeconds - 1e-6, `plan {index} : 6 s au moins`)
			True(shot.push >= 0 and shot.push <= Config.MaxPush + 1e-6, `plan {index} : avancée <= 2 studs`)
			if index > 1 then
				Near(shot.from, shots[index - 1].to, 1e-6, `plan {index} : contigu`)
			end
		end
		Equal(Rules.ShotIndexAt(shots, 0), 1)
		Equal(Rules.ShotIndexAt(shots, 7.99), 1)
		Equal(Rules.ShotIndexAt(shots, 8.0), 2)
		Equal(Rules.ShotIndexAt(shots, 43.9), 6)
		Near(Rules.ShotStart(shots, 5) :: number, Config.ShortFrom, 1e-6, "version courte = plans 5 et 6")
		Nil(Rules.ShotStart(shots, 7))
		Near(Rules.PushU(shots[2], 8), 0, 1e-6)
		Near(Rules.PushU(shots[2], 11.5), 0.5, 1e-6, "avancée à vitesse constante")
		Near(Rules.PushU(shots[2], 20), 1, 1e-6)
	end)

	test("Transitions : noir ou voile, 1 à 1,5 s, plein pendant la tenue où le plan change", function()
		local transitions = Config.Transitions
		Equal(#transitions, 7)
		for index, tr in transitions do
			True(tr.kind == "Black" or tr.kind == "Veil", `transition {index} : noir ou voile`)
			if index > 1 and index < #transitions then
				True(
					tr.out >= 0.6 and tr.out <= 1.5 + 1e-6 and tr.inn >= 0.6 and tr.inn <= 1.5 + 1e-6,
					`transition {index} : 1 à 1,5 s de chaque côté au plus`
				)
				if tr.kind == "Veil" then
					local total = tr.out + tr.hold + tr.inn
					True(total >= 1.0 - 1e-6 and total <= 1.5 + 1e-6, `fondu enchaîné {index} : 1 à 1,5 s`)
					True(tr.color ~= nil, `voile {index} : couleur`)
				else
					Near(tr.out, 0.95, 0.06, `noir {index} : ~1 s de sortie`)
					Near(tr.inn, 0.95, 0.06, `noir {index} : ~1 s d'entrée`)
				end
				-- Le plan change exactement pendant la tenue (écran plein).
				True(Rules.ShotStart(Config.Shots, index) ~= nil)
				Near(Config.Shots[index].from, tr.at, 1e-6, `plan {index} : coupe au milieu de la tenue`)
				Near((Rules.CoverAt(transitions, tr.at)), 1, 1e-6, `transition {index} pleine à la coupe`)
			end
		end
		Near(transitions[1].inn, 1.5, 1e-6, "ouverture du noir en 1,5 s")
		Near(transitions[#transitions].out, 1.5, 1e-6, "fin au noir en 1,5 s")
		Near((Rules.CoverAt(transitions, 0)), 1, 1e-6, "noir au départ")
		True((Rules.CoverAt(transitions, 0.75)) > 0 and (Rules.CoverAt(transitions, 0.75)) < 1, "ouverture")
		Near((Rules.CoverAt(transitions, 2)), 0, 1e-6, "image libre")
		Near((Rules.CoverAt(transitions, 11)), 0, 1e-6)
		Near((Rules.CoverAt(transitions, Config.Duration)), 1, 1e-6, "fin au noir")
		Near((Rules.CoverAt(transitions, 45)), 1, 1e-6, "plein après la fin")
		local mid, which = Rules.CoverAt(transitions, 22.5)
		True(mid > 0 and mid < 1, "noir de 23 : montée")
		Equal(which, 4)
	end)

	test("Étalonnages : clés connues et triées, changement sous la tenue, réchauffement du plan 5", function()
		local last = -1
		for _, key in Config.GradeKeys do
			True(Config.Grades[key.grade] ~= nil, `étalonnage {key.grade} défini`)
			True(key.at > last, "clés triées")
			last = key.at
			if key.grade ~= "G4Warm" and key.at > 0 then
				-- Le fondu d'étalonnage va de at - blend à at.
				local before = Rules.CoverAt(Config.Transitions, key.at - key.blend)
				local cover = Rules.CoverAt(Config.Transitions, key.at)
				True(cover >= 0.999 and before >= 0.999, `{key.grade} : changé sous l'écran plein`)
			end
		end
		local a, b = Rules.GradeAt(Config.GradeKeys, 27)
		Equal(a, "G3", "plan 4 : nuit")
		Equal(b, "G3")
		local fromGrade, toGrade, alpha = Rules.GradeAt(Config.GradeKeys, 36.0)
		Equal(fromGrade, "G4")
		Equal(toGrade, "G4Warm")
		True(alpha > 0 and alpha < 1, "le présent se réchauffe quand les lampes s'allument")
		a = Rules.GradeAt(Config.GradeKeys, 40)
		Equal(a, "G5")
		local mid = Rules.LerpGrade(Config.Grades.G4, Config.Grades.G5, 0.5)
		Near(mid.saturation, (Config.Grades.G4.saturation + Config.Grades.G5.saturation) / 2, 1e-6)
	end)

	test("Gestes : départ 0,3 s avant le fondu, aller-retour, pose tenue ; gestes autorisés seulement", function()
		local allowed = {
			EmileYoung_TightenBolt = true,
			EmileOld_BenchSit = true,
			EmileOld_PullLever = true,
			Player_TightenBolt = true,
			EmileYoung_LeanWait = true,
		}
		for _, play in Config.Plays do
			True(allowed[play.gesture] == true, `{play.gesture} : geste autorisé`)
			local animation = Config.Animations[play.gesture]
			True(animation ~= nil, `{play.gesture} défini`)
			-- Plan où le personnage est vu : celui où l'entrée a commencé depuis 1 s.
			local shot = Config.Shots[Rules.ShotIndexAt(Config.Shots, play.from + 1)]
			local tr = Config.Transitions[shot.code]
			local visible = tr.at + tr.hold / 2
			if play.pingpong or play.loop or play.hold then
				True(play.from <= visible - 0.3 + 1e-6, `{play.actor} : animation lancée 0,3 s avant d'être vue`)
			else
				-- Geste unique (levier) : l'action voulue, entière dans l'image libre du plan.
				local clear = visible + tr.inn
				local nextTr = Config.Transitions[shot.code + 1]
				local closing = nextTr.at - nextTr.hold / 2 - nextTr.out
				True(play.from >= clear - 1e-6 and play.to <= closing + 1e-6, `{play.actor} : geste en pleine image`)
			end
		end
		local bolt = Rules.PlaysOf(Config.Plays, "EmileBolt")
		Equal(#bolt, 1)
		local index, pose = Rules.GesturePose(bolt, Config.Animations, 7.0 + 4 + 1)
		Equal(index, 1)
		Near(pose, 3, 1e-6, "aller-retour : redescend à vitesse naturelle")
		local bench = Rules.PlaysOf(Config.Plays, "EmileBench")
		local _, held = Rules.GesturePose(bench, Config.Animations, 18)
		Near(held, 5.9, 1e-6, "assis : pose tenue")
		local _, before = Rules.GesturePose(bench, Config.Animations, 3)
		Near(before, 5.9, 1e-6, "pose tenue même avant l'entrée")
		for name, mode in Config.ActorModes do
			Equal(mode, "Pose", `{name} : pose tenue par défaut (articulations jugées fausses en animation)`)
		end
	end)

	test("Poses : coup de clé continu (aucun saut), respiration douce, levier tiré dans le plan 4", function()
		for name, stroke in Config.Strokes do
			local previous = Rules.StrokeAngle(stroke, stroke.from - 0.1)
			Near(previous, 0, 1e-6, `{name} : nul avant`)
			local t = stroke.from - 0.1
			while t < stroke.to + 0.6 do
				t += 1 / 60
				local angle = Rules.StrokeAngle(stroke, t)
				True(math.abs(angle - previous) <= 1.5, `{name} : continu à {string.format("%.2f", t)} s`)
				True(math.abs(angle) <= stroke.amplitude + 1e-6, `{name} : amplitude`)
				previous = angle
			end
			Near(previous, 0, 1e-6, `{name} : nul après`)
		end
		True(Config.Breath.amplitude <= 2, "respiration : 2° au plus")
		Near(Rules.BreathAngle(0, 1.2, 3.6), 0, 1e-6)
		Near(Rules.BreathAngle(0.9, 1.2, 3.6), 1.2, 1e-6)
		True(Config.Pull.from >= 23 + 1.05 and Config.Pull.to <= 31 - 1.05, "le levier est tiré en pleine image")
		True(Config.Lamps.from >= 31 and Config.Lamps.from + (Config.Lamps.count - 1) * Config.Lamps.interval <= 37.25)
		True(Config.SilhouetteFade.to <= 44 - 1.5, "la silhouette s'efface avant le noir final")
	end)

	test("Format : bandes noires, format simulé (bandes latérales ou hautes), champ réglé", function()
		local framing = Config.Framing
		Near(Rules.Letterbox(16 / 9, framing), 0.1, 1e-6)
		Near(Rules.Letterbox(19.5 / 9, framing), 0.03, 1e-6)
		local side, top = Rules.AspectBars(16 / 9, 4 / 3)
		Near(side, 0.125, 1e-6, "4/3 sur 16/9 : un huitième de chaque côté")
		Near(top, 0, 1e-6)
		side, top = Rules.AspectBars(16 / 9, 19.5 / 9)
		Near(side, 0, 1e-6)
		True(top > 0.08 and top < 0.09, "19,5/9 sur 16/9 : bandes hautes")
		side, top = Rules.AspectBars(16 / 9, nil)
		Near(side + top, 0, 1e-6)
		Near(Rules.SimulatedFov(40, 16 / 9, 4 / 3), 40, 1e-6)
		True(Rules.SimulatedFov(40, 16 / 9, 19.5 / 9) > 40)
		Near(framing.SafeShare, 0.6, 1e-6, "sujets dans les 60 % centraux")
	end)

	test("Sous-titres : 4 lignes approuvées mot pour mot, aucune 5e, FR et EN, clés Sub1..Sub4", function()
		Equal(#Config.Subtitles, 4, "pas de 5e ligne")
		for index, sub in Config.Subtitles do
			Equal(sub.key, `Sub{index}`)
			Equal(sub.fr, APPROVED_FR[sub.key], `{sub.key} : texte approuvé`)
			True(#sub.en > 0, `{sub.key} : anglais`)
		end
		local loaded = strings()
		if loaded then
			for key, text in APPROVED_FR do
				Equal(loaded.Cinematic.Heritage[key], text, `Strings.Cinematic.Heritage.{key}`)
				True(
					typeof(loaded.CinematicEnglish.Heritage[key]) == "string",
					`Strings.CinematicEnglish.Heritage.{key}`
				)
			end
		end
		True(Config.SubtitleMinPx >= 22, "22 px au moins à 720p")
		Near(Config.SubtitleBand, 0.4, 1e-6, "bande sombre à 40 %")
		Near(Config.SubtitleFade, 0.6, 1e-6)
	end)

	test("Sous-titres : frappe complète puis 2,5 s lisibles, 3,5 s au moins, disparus avant la transition", function()
		for _, sub in Config.Subtitles do
			for _, text in { sub.fr, sub.en } do
				local schedule = Rules.TypeSchedule(text, Config.TypeRate, Config.TypePause)
				True(schedule.count > 0, `{sub.key} : texte valide`)
				local typedAt = sub.at + Config.TypeDelay + schedule.duration
				True(typedAt + Config.TypeHold <= sub.out + 1e-6, `{sub.key} : ligne entière 2,5 s avant le fondu`)
				True(schedule.duration <= 2.6, `{sub.key} : frappe de 2,6 s au plus`)
			end
			True(sub.out - sub.at >= Config.SubtitleMinSeconds - 1e-6, `{sub.key} : 3,5 s au moins`)
			local gone = sub.out + Config.SubtitleFade
			local t = sub.at
			while t <= gone do
				local cover = Rules.CoverAt(Config.Transitions, t)
				True(cover < 0.5, `{sub.key} : lisible, pas sous un noir ou un voile ({string.format("%.2f", t)} s)`)
				t += 0.05
			end
			True(not blocksAt(gone - 0.01), `{sub.key} : parti avant la transition suivante`)
		end
		local band, text = Rules.SubtitleAlpha(1.3, 1.0, 6.65, 0.6)
		True(band > 0 and band < 1, "la bande entre en fondu")
		Near(text, 1, 1e-6, "le texte ne fond pas : il se tape")
		band, text = Rules.SubtitleAlpha(6.95, 1.0, 6.65, 0.6)
		True(band < 1 and text < 1 and text > 0, "sortie : bande et texte en fondu")
		band = Rules.SubtitleAlpha(7.4, 1.0, 6.65, 0.6)
		Near(band, 0, 1e-6)
	end)

	test("Machine à écrire : pas de clic sur espaces et ponctuation, pause après « , » et « … »", function()
		local schedule = Rules.TypeSchedule("Un soir, il…", 20, 0.25)
		Equal(schedule.count, 12)
		Near(schedule.times[1], 0, 1e-6)
		Near(schedule.times[2], 0.05, 1e-6)
		Equal(schedule.clicks[3], false, "espace silencieux")
		Equal(schedule.clicks[8], false, "virgule silencieuse")
		Near(schedule.times[9], 8 * 0.05 + 0.25, 1e-6, "pause après la virgule")
		Equal(schedule.clicks[12], false, "points de suspension silencieux")
		local accented = Rules.TypeSchedule("Émile", 28, 0.25)
		Equal(accented.count, 5, "une lettre accentuée = un graphème")
		Equal(Rules.TypeVisible(schedule, -0.1), 0)
		Equal(Rules.TypeVisible(schedule, 0), 1)
		Equal(Rules.TypeVisible(schedule, 0.39), 8)
		Equal(Rules.TypeVisible(schedule, 0.6), 8, "pendant la pause")
		Equal(Rules.TypeVisible(schedule, 99), 12)
		Equal(Rules.TypeClicksBetween(schedule, -1, 0.11), 2, "U, n : l'espace ne clique pas")
		Equal(Rules.TypeClicksBetween(schedule, 0.11, 0.11), 0)
		Equal(Rules.TypeSchedule("", 28, 0.25).count, 0)
		local bad = Rules.TypeSchedule("\255\254", 28, 0.25)
		Equal(bad.count, 0, "texte invalide : affiché d'un coup")
		Near(Config.TypeRate, 28, 1e-6, "28 lettres par seconde")
		Near(Config.TypePause, 0.25, 1e-6)
		True(#Config.TypeClicks >= 2 and #Config.TypeClicks <= 3, "2 ou 3 clics")
		for _, click in Config.TypeClicks do
			True(click.volume <= 0.4, "clic discret")
			True(
				click.pitch - Config.TypePitchJitter >= 0.95 - 1e-6
					and click.pitch + Config.TypePitchJitter <= 1.05 + 1e-6,
				"hauteur entre 0,95 et 1,05"
			)
		end
		Equal(Config.TypeClickFrames, 2, "un clic toutes les 2 images au plus")
		Near(Config.TypeDuck, 0.9, 1e-6, "musique abaissée de 10 % pendant la frappe")
	end)

	test("Particules : niveaux et préréglages", function()
		Equal(Rules.Tier(4, false, 1, 10), "High")
		Equal(Rules.Tier(2, false, 1, 10), "Medium")
		Equal(Rules.Tier(1, false, 1, 10), "Low")
		Equal(Rules.Tier(4, true, 1, 10), "Low", "mode performance")
		Equal(Rules.Tier(nil, false, nil, nil), "Medium")
		Near(Config.Tiers.Low.factor, 0.33, 1e-6, "x 0,33 en qualité basse")
		Equal(Config.Tiers.Low.lampShadows, false)
	end)

	test("Interface : indication 3 s puis fondu ; maintien pour passer", function()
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
	end)

	test("Options de débogage : skipAt 1..6, anims, format connu, le reste ignoré", function()
		local count = #Config.Shots
		local options = Rules.ParseOptions(
			{ skipAt = 3, slowAudio = true, aspect = "4:3", short = true, anims = true },
			Config.Aspects,
			count
		)
		Equal(options.skipAt, 3)
		Equal(options.slowAudio, true)
		Near(options.aspect :: number, 4 / 3, 1e-6)
		Equal(options.aspectName, "4:3")
		Equal(options.short, true)
		Equal(options.anims, true)
		Equal(Rules.ParseOptions({ skipAt = 6 }, Config.Aspects, count).skipAt, 6)
		local bad =
			Rules.ParseOptions({ skipAt = 7, aspect = "1:1", slowAudio = "oui", anims = 1 }, Config.Aspects, count)
		Nil(bad.skipAt, "plan 7 : n'existe plus")
		Nil(bad.aspect)
		Equal(bad.slowAudio, false)
		Equal(bad.anims, false)
		Equal(Rules.ParseOptions(nil, Config.Aspects, count).replay, false)
		Equal(Rules.ParseOptions({ standIn = true }, Config.Aspects, count).standIn, true, "copie locale du téléski")
		Equal(Rules.ParseOptions({ standIn = 1 }, Config.Aspects, count).standIn, false)
	end)

	test(
		"Bruitages : sons de la Config (bibliothèque Roblox), volumes discrets sous la musique, réserve bornée",
		function()
			local musicMin = math.huge
			for _, track in Config.Tracks do
				musicMin = math.min(musicMin, track.volume)
			end
			local voices = 0
			for key, sound in Config.FoleySounds do
				True(string.match(sound.asset, "^rbxassetid://%d+$") ~= nil, `{key} : identifiant d'asset`)
				True(sound.volume > 0 and sound.volume < musicMin, `{key} : sous la musique ({sound.volume})`)
				True(sound.bus == "Effects" or sound.bus == "Ambience", `{key} : bus connu`)
				if sound.length then
					True(sound.length > 0 and (sound.fadeOut or 0) <= sound.length, `{key} : durée et fondu`)
				end
				voices += sound.voices or 1
			end
			True(voices <= 12, `réserve de voix bornée ({voices})`)
			True(Config.FoleyLate > 0 and Config.FoleyLate <= 0.2, "retard toléré court")
			Equal(Config.FoleySounds.Wind.loop, true, "vent en boucle")
			Equal(Config.FoleySounds.Wind.bus, "Ambience")
		end
	)

	test("Bruitages : chaque coup dans le bon plan, hors du noir, aucun bruitage après la fin", function()
		-- Plan attendu de chaque son (le moteur part sous le voile 5 -> 6, encore dans le plan 5).
		local expected: { [string]: { [number]: boolean } } = {
			Ratchet = { [2] = true, [5] = true },
			BenchCreak = { [3] = true },
			LeverClack = { [4] = true },
			SwitchOff = { [4] = true },
			LampClick = { [5] = true },
			MotorStart = { [5] = true },
		}
		local last = -1
		for index, hit in Config.Foley do
			local sound = Config.FoleySounds[hit.sound]
			True(sound ~= nil, `coup {index} : son {hit.sound} connu`)
			True(hit.at >= last, `coup {index} : coups triés`)
			last = hit.at
			local shot = Config.Shots[Rules.ShotIndexAt(Config.Shots, hit.at)]
			local allowed = expected[hit.sound]
			True(allowed ~= nil and allowed[shot.code] == true, `{hit.sound} à {hit.at} s : plan {shot.code}`)
			if sound then
				local length = sound.length or 3
				True(
					hit.at + length <= Config.Duration - Config.ExitFade,
					`{hit.sound} à {hit.at} s : fini avant la fin`
				)
				True(Config.FoleySounds[hit.sound].loop ~= true, `{hit.sound} : un coup n'est pas une boucle`)
			end
			local pitch = hit.pitch or 1
			True(pitch >= 0.9 and pitch <= 1.1, `{hit.sound} à {hit.at} s : hauteur légèrement variée`)
		end
		for _, bed in Config.FoleyBeds do
			True(Config.FoleySounds[bed.sound] ~= nil, `nappe {bed.sound} connue`)
			local keys = bed.keys
			Equal(keys[1].gain, 0, "nappe : entre depuis le silence")
			Equal(keys[#keys].gain, 0, "nappe : finit dans le silence")
			True(keys[#keys].at <= Config.Duration, "nappe : éteinte avant la fin")
			Equal(Rules.FoleyEnvelope(keys, Config.Duration), 0, "nappe muette à la fin")
			Equal(Rules.FoleyEnvelope(keys, Config.Duration + 1), 0)
			for index = 2, #keys do
				True(keys[index].at > keys[index - 1].at, `nappe {bed.sound} : clés triées`)
			end
		end
	end)

	test("Bruitages : calés sur l'image (coups de clé, levier, lampes, vent des plans 3 et 4)", function()
		local function hitsOf(name: string): { number }
			local out = {}
			for _, hit in Config.Foley do
				if hit.sound == name then
					table.insert(out, hit.at)
				end
			end
			return out
		end
		-- Coups de clé : un cliquet à chaque retour du geste au maximum, geste pleinement monté.
		local ratchets = hitsOf("Ratchet")
		Equal(#ratchets, 6, "4 coups d'Émile (plan 2), 2 du joueur (plan 5)")
		for _, at in ratchets do
			local stroke = if at < 20 then Config.Strokes.EmileBolt else Config.Strokes.Player
			True(at >= stroke.from + 0.4 and at <= stroke.to, `cliquet à {at} s : pendant le geste`)
			Near(Rules.StrokeAngle(stroke, at), stroke.amplitude, 1e-3, `cliquet à {at} s : au retour du bras`)
		end
		-- Levier : clac à la fin de la course (la lampe s'éteint), puis l'interrupteur juste après.
		local clack = hitsOf("LeverClack")
		Equal(#clack, 1)
		Near(clack[1], Config.Pull.to, 1e-6, "clac du levier à Pull.to")
		local switch = hitsOf("SwitchOff")
		Equal(#switch, 1)
		True(switch[1] >= Config.Pull.to and switch[1] <= Config.Pull.to + 0.1, "interrupteur collé au clac")
		-- Lampes : un clic par lampe, à l'instant où elle s'allume.
		local lamps = hitsOf("LampClick")
		Equal(#lamps, Config.Lamps.count)
		for index, at in lamps do
			Near(at, Config.Lamps.from + (index - 1) * Config.Lamps.interval, 1e-6, `lampe {index}`)
		end
		-- Banc : quand le plan 3 commence (sous la fin du voile).
		local creak = hitsOf("BenchCreak")
		Equal(#creak, 1)
		local plan3 = assert(Rules.ShotStart(Config.Shots, 3))
		True(creak[1] >= plan3 and creak[1] <= plan3 + 1, "craquement au début du plan 3")
		-- Moteur : sous le voile 5 -> 6, au plus 1 s avant le plan 6.
		local motor = hitsOf("MotorStart")
		Equal(#motor, 1)
		local plan6 = assert(Rules.ShotStart(Config.Shots, 6))
		True(motor[1] < plan6 and motor[1] >= plan6 - 1, "moteur qui part sous le voile")
		True(blocksAt(motor[1]), "moteur : départ sous le voile")
		-- Vent : surtout plans 3 et 4 (plus fort la nuit), silencieux au plan 1, 2 et 6.
		local wind = Config.FoleyBeds[1]
		Equal(wind.sound, "Wind")
		Equal(Rules.FoleyEnvelope(wind.keys, 4), 0, "plan 1 : pas de vent")
		Equal(Rules.FoleyEnvelope(wind.keys, 11), 0, "plan 2 : pas de vent")
		True(Rules.FoleyEnvelope(wind.keys, 19) >= 0.7, "plan 3 : vent")
		Near(Rules.FoleyEnvelope(wind.keys, 27), 1, 1e-6, "plan 4 : vent plein")
		True(Rules.FoleyEnvelope(wind.keys, 34) < Rules.FoleyEnvelope(wind.keys, 19), "plan 5 : un souffle")
		Equal(Rules.FoleyEnvelope(wind.keys, 41), 0, "plan 6 : pas de vent")
	end)

	test("Bruitages : jamais en retard (rattrapage, saut), fin en fondu, bus des réglages", function()
		local state, offset = Rules.FoleyHitState(10, 9.99, 0.15)
		Equal(state, "Wait")
		state, offset = Rules.FoleyHitState(10, 10, 0.15)
		Equal(state, "Play")
		Near(offset, 0, 1e-9)
		state, offset = Rules.FoleyHitState(10, 10.05, 0.15)
		Equal(state, "Play", "une image de retard : joué")
		Near(offset, 0.05, 1e-9, "démarré 0,05 s plus loin dans le fichier")
		state = Rules.FoleyHitState(10, 10.5, 0.15)
		Equal(state, "Missed", "saut ou reprise : pas joué en retard")
		Equal((Rules.FoleyHitState(10, 0 / 0, 0.15)), "Wait", "temps invalide")
		-- Version courte : à partir de ShortFrom, aucun coup des plans 1 à 4 n'est joué.
		for _, hit in Config.Foley do
			if hit.at < Config.ShortFrom then
				Equal(
					(Rules.FoleyHitState(hit.at, Config.ShortFrom, Config.FoleyLate)),
					"Missed",
					`{hit.sound} {hit.at}`
				)
			end
		end
		-- Fin d'un coup : plein, puis fondu sur fadeOut, muet après length.
		Equal(Rules.FoleyTail(0.2, 1, 0.4), 1)
		Near(Rules.FoleyTail(0.8, 1, 0.4), 0.5, 1e-9)
		Equal(Rules.FoleyTail(1, 1, 0.4), 0)
		Equal(Rules.FoleyTail(5, nil, nil), 1, "sans durée : jusqu'au bout du fichier")
		Equal(Rules.FoleyTail(0.3, 1, 0), 1)
		-- Nappe : interpolation entre clés, 0 hors des clés.
		local keys = { { at = 1, gain = 0 }, { at = 2, gain = 1 }, { at = 4, gain = 0.5 } }
		Equal(Rules.FoleyEnvelope(keys, 0.5), 0)
		Near(Rules.FoleyEnvelope(keys, 1.5), 0.5, 1e-9)
		Near(Rules.FoleyEnvelope(keys, 3), 0.75, 1e-9)
		Equal(Rules.FoleyEnvelope(keys, 4.5), 0)
		Equal(Rules.FoleyEnvelope({}, 1), 0)
		-- Réglages : « Effets » à 0 coupe tout, « Ambiance » ne coupe que la nappe.
		Near(Rules.FoleyBusFactor("Effects", 0.8, 0.5), 0.8, 1e-9)
		Near(Rules.FoleyBusFactor("Ambience", 0.8, 0.5), 0.5, 1e-9)
		Equal(Rules.FoleyBusFactor("Ambience", 0, 1), 0, "Effets à 0 : vent coupé aussi")
		Equal(Rules.FoleyBusFactor("Effects", 1, 0), 1, "Ambiance à 0 : coups gardés")
		Equal(Rules.FoleyBusFactor("Effects", 0 / 0, 1), 0)
	end)

	test("Séquence Heritage : dérivée de la Config, ShotRules.Check, sons reliés, aucun texte, 44 s", function()
		local seq = heritage()
		local problems = ShotRules.Check(seq)
		Equal(#problems, 0, table.concat(problems, " ; "))
		Equal(#seq.shots, #Config.Shots)
		Near(seq.duration, Config.Duration, 1e-6)
		for index, shot in seq.shots do
			Near(shot.start, Config.Shots[index].from, 1e-6, `plan {index} : début`)
		end
		Equal(#seq.cues, #Config.Cues)
		for _, cue in Config.Cues do
			True(CinematicShots.Sounds[cue.sound] ~= nil, `son {cue.sound} relié`)
			True(cue.at >= 0 and cue.at <= Config.Duration, `son {cue.sound} dans la cinématique`)
		end
		Equal(#seq.texts, 0, "sous-titres rendus par HeritagePlayer, pas par la séquence")
		Equal(#seq.slows, 0, "aucun ralenti")
	end)

	test("Déjà vu : identifiant connu de CinematicService", function()
		True(table.find(Cinematics.SeenIds, Config.SeenId) ~= nil)
		True(CinematicRules.IsSeenId(Config.SeenId))
		Equal(heritage().seenId, Config.SeenId)
	end)

	test("Plan 5 : la caméra suit les lanternes, un peu, pendant les allumages", function()
		local lamps = Config.Lamps
		local lastAt = lamps.from + (lamps.count - 1) * lamps.interval
		local before = Rules.LampFollow(lamps.from - 1, lamps, lamps.count)
		Equal(before.weight, 0, "immobile avant la 1re lanterne")
		local after = Rules.LampFollow(lastAt + 1, lamps, lamps.count)
		Near(after.along, 1, 1e-6, "vise la dernière lanterne à la fin")
		Near(after.weight, Rules.LampFollowMax, 1e-6, "tenu jusqu'à la fin du plan")
		True(Rules.LampFollowMax > 0 and Rules.LampFollowMax <= 0.5, "un petit peu seulement")
		local mid = Rules.LampFollow((lamps.from + lastAt) / 2, lamps, lamps.count)
		True(mid.along > 0 and mid.along < 1, "suit les allumages")
		True(lastAt + 0.6 <= Config.Shots[6].from, "mouvement fini avant le plan 6")
		Equal(Rules.LampFollow(lastAt, lamps, 0).weight, 0, "aucune lanterne : aucun mouvement")
	end)
	test("HeritageCinematic : animation Blender du boulon prête à brancher (DEC-115)", function()
		local bolt = Config.BoltR15
		local entry = Config.Animations[bolt.Gesture]
		True(entry ~= nil, "geste déclaré")
		local asset = (entry :: any).assetId
		True(typeof(asset) == "number" and asset >= 0 and asset % 1 == 0, "identifiant numérique (0 = repli)")
		True(bolt.From < bolt.To, "fenêtre")
		local old = Rules.PlaysOf(Config.Plays, "EmileBolt")[1]
		Equal(bolt.From, old.from, "même départ que l'ancien geste (lancé avant d'être vu)")
		Near(bolt.BoltOffset.Y, 3.35, 0.01, "boulon à hauteur de poitrine du R15")
		True(bolt.BoltOffset.Z < 0, "boulon devant Steve")
		local index, pose = Rules.GesturePose({
			{ actor = "EmileBolt", gesture = bolt.Gesture, from = bolt.From, to = bolt.To, loop = true },
		}, Config.Animations, bolt.From + 4 + 1)
		Equal(index, 1)
		Near(pose, 1, 1e-6, "boucle propre de 4 s")
	end)
	test(
		"HeritageCinematic : plan 2, caméra calculée sur Steve réel (trois quarts face, mains et regard dans le champ)",
		function()
			local cfg = Config.BoltCamera
			local safe = Config.Framing.SafeShare
			-- Steve tourné vers -Z, tête à 6,4 studs, boulon 2 devant, 0,6 à sa droite, plus bas (valeurs du BoltR15).
			local head = Vector3.new(10, 6.4, 20)
			local bolt = Vector3.new(10.6, 4.37, 18)
			local look = Vector3.new(0, 0, -1)
			local facing, corrected = Rules.BoltFacing(look, head, bolt)
			True(not corrected, "racine tournée vers le boulon : gardée")
			Near(facing:Dot(look), 1, 1e-6)
			True(#cfg.Yaws >= 2, "au moins un repli de l'autre côté")
			True(cfg.Yaws[1] > 0, "côté de la clé (main droite) d'abord")
			True(cfg.MinFov > 0 and cfg.MinFov < cfg.MaxFov and cfg.MaxFov <= 50, "plan moyen")
			local right = facing:Cross(Vector3.yAxis)
			for _, yaw in cfg.Yaws do
				local cf, fov = Rules.BoltCamera(head, bolt, facing, yaw, cfg, 16 / 9, safe)
				True(fov >= cfg.MinFov - 1e-6 and fov <= cfg.MaxFov + 1e-6, "angle de vue borné")
				local toCam = Vector3.new(cf.Position.X - head.X, 0, cf.Position.Z - head.Z).Unit
				local angle = math.deg(math.acos(math.clamp(toCam:Dot(facing), -1, 1)))
				True(angle >= 15 and angle <= 70, `trois quarts face ({string.format("%.1f", angle)}°)`)
				True((toCam:Dot(right) > 0) == (yaw > 0), "côté demandé")
				True(math.abs(cf.Position.Y - head.Y) <= 1.5, "à hauteur du visage")
				local tanV = math.tan(math.rad(fov) / 2)
				local lead = bolt + (bolt - head).Unit * cfg.GazeLead
				for _, point in { head + Vector3.new(0, cfg.HeadRoom * 0.9, 0), head, bolt, lead } do
					local o = cf:PointToObjectSpace(point)
					True(o.Z < -1, "devant la caméra")
					True(math.abs(o.Y) / -o.Z <= tanV + 1e-6, "dans la hauteur de l'image")
					True(math.abs(o.X) / -o.Z <= tanV * 16 / 9 + 1e-6, "dans la largeur de l'image")
				end
			end
			-- Racine retournée (modèle importé à l'envers) : l'avant est pris sur l'axe tête -> boulon.
			local flipped, fixedFace = Rules.BoltFacing(-look, head, bolt)
			True(fixedFace, "racine retournée détectée")
			True(flipped:Dot(look) > 0.9, "avant vers le boulon")
			-- Aucune coordonnée en dur : Steve tourné de 90° et déplacé, la caméra le suit exactement.
			local move = CFrame.new(40, 3, -25) * CFrame.Angles(0, math.rad(90), 0)
			local a, fovA = Rules.BoltCamera(head, bolt, facing, cfg.Yaws[1], cfg, 16 / 9, safe)
			local b, fovB = Rules.BoltCamera(
				move * head,
				move * bolt,
				move:VectorToWorldSpace(facing),
				cfg.Yaws[1],
				cfg,
				16 / 9,
				safe
			)
			Near(((move * a).Position - b.Position).Magnitude, 0, 1e-3, "position qui suit Steve")
			Near(move:VectorToWorldSpace(a.LookVector):Dot(b.LookVector), 1, 1e-4, "regard qui suit Steve")
			Near(fovA, fovB, 1e-4)
		end
	)
	test("HeritageCinematic : file du plan 1 en personnages R15 des visiteurs (DEC-115)", function()
		local queue = Config.Queue
		True(queue.Count >= 1 and queue.Count <= 4, "pas plus de personnages qu'avant (4)")
		Equal(queue.Clip, "Queue", "attente des visiteurs (repli Idle)")
		local looks = CharacterRigs.Appearances
		local seen: { [number]: boolean } = {}
		for index = 1, queue.Count do
			local offset, appearance, phase = Rules.QueueSlot(queue, index, #looks)
			True(appearance >= 1 and appearance <= #looks, "gabarit existant")
			True(not seen[appearance], "apparences différentes")
			seen[appearance] = true
			for _, item in looks[appearance].accessories do
				True(item.kind ~= "Hat" and item.kind ~= "Face", "sans bonnet ni masque")
			end
			Near(phase, (index - 1) * queue.Phase, 1e-9, "animations décalées")
			True(offset.Z < 0, "en aval de la poulie, face à la gare")
			if index > 1 then
				local previous = Rules.QueueSlot(queue, index - 1, #looks)
				local gapZ = math.abs(offset.Z - previous.Z)
				local gapX = math.abs(offset.X - previous.X)
				-- Skis (CharacterRigs.SkiSize) : file assez espacée, ou décalée de côté, pour qu'ils ne se croisent pas.
				True(
					gapZ >= CharacterRigs.SkiSize.Z or gapX >= 1 + CharacterRigs.SkiSize.X,
					"skis qui ne se croisent pas"
				)
				True(gapZ >= 2.4, "au moins l'écart d'avant")
			end
		end
		-- Test PS5 du 2026-12-14 : la clé à inspecter (caisse de StartKit.KeyCrate) n'est cachée par aucun skieur au
		-- plan 1. Repère du kit : x = -x du repère de la ligne (StartKit), z identique (vers l'amont).
		local crate = StartKit.KeyCrate
		local cam = Vector2.new(Config.WideCamera.From.X, Config.WideCamera.From.Z)
		local keyAt = Vector2.new(-crate.x, crate.z)
		local sight = keyAt - cam
		for index = 1, queue.Count do
			local offset = Rules.QueueSlot(queue, index, #looks)
			local rel = Vector2.new(offset.X, offset.Z) - cam
			local along = rel:Dot(sight.Unit)
			local off = math.abs(sight.Unit.X * rel.Y - sight.Unit.Y * rel.X)
			True(
				along < 0 or along > sight.Magnitude or off >= 2,
				`skieur {index} hors de la vue de la clé ({off} studs)`
			)
		end
		-- Moins de gabarits prêts que voulu : bouclé, jamais hors limites.
		for index = 1, queue.Count do
			local _, appearance = Rules.QueueSlot(queue, index, 2)
			True(appearance >= 1 and appearance <= 2, "bouclé sur les gabarits prêts")
		end
	end)
	test("Plan 3 (test PS5 du 2026-12-12) : Steve assis par l'animation Sit_R15 de l'Art", function()
		local bench = Config.BenchR15
		local entry = Config.Animations[bench.Gesture]
		True(entry ~= nil, "geste assis déclaré")
		Equal((entry :: any).assetId, CharacterRigs.Clips.Sit, "même Sit_R15 que les visiteurs assis")
		local plays = Rules.BenchPlays(bench, Config.Animations)
		True(plays ~= nil, "publié : calendrier")
		local list = plays :: { any }
		Equal(#list, 1)
		Equal(list[1].actor, "EmileBench")
		Equal(list[1].loop, true, "boucle de 4 s")
		-- Lancé avant d'être vu (fondu du plan 3), tenu jusqu'à la fin du plan.
		local shot3 = Config.Shots[3]
		True(bench.From <= shot3.from - 0.3 + 1e-6, "assis avant le fondu du plan 3")
		True(bench.To >= shot3.to - 1e-6, "assis jusqu'à la fin du plan 3")
		-- Avant son départ : 1re image (déjà assise), jamais une pose debout.
		local index, at = Rules.GesturePose(list :: any, Config.Animations, 2)
		Equal(index, 1)
		Near(at, 0, 1e-6)
		Nil(Rules.BenchPlays({ Gesture = "Inconnu", From = 14, To = 23, MinThighDeg = 45 }, Config.Animations))
		-- Angle des cuisses : debout 0°, assis 85-90°, seuil entre les deux.
		Near(Rules.ThighAngle(Vector3.yAxis, Vector3.yAxis), 0, 1e-6, "debout")
		Near(Rules.ThighAngle(Vector3.yAxis, Vector3.new(0, 0.087, -0.996)), 85, 0.2, "assis")
		True(bench.MinThighDeg > 20 and bench.MinThighDeg < 80, "seuil entre debout et assis")
		Equal(Rules.ThighAngle(Vector3.zero, Vector3.yAxis), 0, "vecteur nul : 0")
	end)

	test("Plan 3 et ligne du téléski (test PS5 du 2026-12-12) : places du nouveau début", function()
		local previous = NewStartLayout.GetTestOverride()
		NewStartLayout.SetTestOverride(true)
		local ok, err = pcall(function()
			local counter = NewStartLayout.Spot("Counter")
			True(counter ~= nil, "guichet du nouveau début")
			local c = counter :: any
			-- Le banc (4 studs du guichet) ne tombe plus dans le sapin de la place (ancienne place du guichet).
			local tree = require(ReplicatedStorage.Shared.Config.NewStart).Layout.plazaTree.center :: Vector2
			True((Vector2.new(c.x, c.z) - tree).Magnitude > 10, "guichet loin du sapin de la place")
			local bottom, top = NewStartLayout.LiftLine()
			True(bottom ~= nil and top ~= nil, "ligne fixe : la cinématique filme le téléski à sa vraie place")
		end)
		NewStartLayout.SetTestOverride(previous)
		if not ok then
			error(err, 0)
		end
	end)
end
