--!strict
-- HandsOnOpening.spec : ouverture du nouveau début (« Marcel sur son banc », Config/HandsOnOpening, Utilities/HandsOnOpeningRules) : séquence conforme (grille, coupes, fin sur la caméra de jeu), avec et sans le plan du ciel, instants dans l'ordre, quand la jouer, horloge, neige, barbe, skieurs, musique, vent, gestes de Marcel, clé. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicShots = require(Shared.Config.CinematicShots)
local Cinematics = require(Shared.Config.Cinematics)
local HandsOnOpening = require(Shared.Config.HandsOnOpening)
local HandsOnOpeningRules = require(Shared.Utilities.HandsOnOpeningRules)
local Settings = require(Shared.Types.Settings)
local ShotRules = require(Shared.Utilities.ShotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local R = HandsOnOpeningRules
local CFG = HandsOnOpening
local B = CFG.Beats
local CIN = Settings.Enums.Cinematics

local ORDER = {
	"LapseFrom",
	"LapseTo",
	"SkyFrom",
	"NightFrom",
	"PresentAt",
	"WalkFrom",
	"WalkTo",
	"HeadUpFrom",
	"HeadUpTo",
	"HeadAwayFrom",
	"ArmFrom",
	"ArmTo",
	"GlowFrom",
	"KeyJumpFrom",
	"KeyJumpTo",
	"End",
}

local function checkBeats(beats: HandsOnOpening.Beats, label: string)
	local named = beats :: any
	for index = 2, #ORDER do
		local before, after = ORDER[index - 1], ORDER[index]
		True(named[before] <= named[after], `{label} : {before} <= {after}`)
	end
	True(
		beats.CrowdFrom < beats.CrowdTo and beats.CrowdTo <= beats.LapseTo,
		`{label} : skieurs partis pendant le défilement`
	)
	True(
		beats.MusicFadeFrom < beats.MusicOffAt and beats.MusicOffAt <= beats.PresentAt,
		`{label} : musique éteinte avant le présent`
	)
	True(
		beats.MusicBackAt >= beats.PresentAt and beats.MusicBackAt + CFG.Music.backRamp <= beats.ArmTo + 0.5,
		`{label} : la musique revient en fondu avant la clé tendue`
	)
	True(CFG.Music.backRamp >= 1.5, `{label} : fondu d'entrée d'au moins 1,5 s`)
end

local function lastPoint(sequence: ShotRules.Sequence): ShotRules.Point?
	local shot = sequence.shots[#sequence.shots]
	local move = shot.moves[#shot.moves]
	local path = move.path
	return if path then path[#path] else nil
end

return function(test: TestKit.TestFn)
	test("HandsOnOpening : séquence conforme, avec et sans le plan du ciel", function()
		for _, sky in { true, false } do
			local beats, sequence = CFG.Build(sky)
			local problems = ShotRules.Check(sequence)
			Equal(#problems, 0, `ShotRules.Check (ciel {sky}) : {table.concat(problems, " ; ")}`)
			Equal(sequence.duration, beats.End, "durée = fin")
			Near(sequence.duration, 21, 0.01, "≈ 21 s")
			Equal(#sequence.texts, 0, "sans paroles ni texte")
			local point = lastPoint(sequence)
			Equal(if point then point.anchor else nil, "GameCamera", "fin exacte sur la caméra de jeu (sans coupure)")
			checkBeats(beats, `ciel {sky}`)
			-- Plans 1 et 3 : même cadre ; sans le ciel, le plan 1 s'allonge.
			Equal(sequence.shots[1].moves[1].to, beats.SkyFrom, "plan 1 jusqu'au ciel (ou jusqu'au vent)")
			Equal(#sequence.shots, if sky then 7 else 6, "nombre de plans")
		end
		local _, noSky = CFG.Build(false)
		True(noSky.shots[1].moves[1].to > 7, "sans le ciel : plan 1 allongé")
	end)

	test(
		"HandsOnOpening : branchée dans les cinématiques v2, « déjà vu » Arrival, pas de musique du lecteur",
		function()
			local sequence = CinematicShots.Sequences.HandsOnOpening
			True(sequence ~= nil, "séquence enregistrée")
			Equal(sequence.id, R.SequenceId)
			Equal(sequence.seenId, "Arrival", "identifiant « déjà vu » du premier lancement inchangé")
			Nil(
				CinematicShots.MusicSequences[R.SequenceId],
				"musique jouée par la scène (Sad To Hopeful), pas par le lecteur"
			)
			for _, cue in sequence.cues do
				True(CinematicShots.Sounds[cue.sound] ~= nil, `son de repère connu : {cue.sound}`)
				True(cue.at >= 0 and cue.at <= sequence.duration, "repère dans la séquence")
				True(
					cue.sound ~= "HandsOnCreak" and cue.sound ~= "Ding",
					"ni grincement ni son à la clé (créateur, 17/12)"
				)
			end
			True(Cinematics.SkipGrace > 0, "bouton Passer : délai de grâce du lecteur existant")
			Equal(CFG.Music.id, "rbxassetid://79524851366053", "Sad To Hopeful")
		end
	)

	test("HandsOnOpening : quand la jouer", function()
		Equal(R.Choose(true, true, CIN.Full, CIN.Off), "HandsOnOpening", "1er lancement, boucle allumée")
		Equal(R.Choose(true, true, CIN.Short, CIN.Off), "HandsOnOpening", "« courtes » : jouée entière")
		Nil(R.Choose(true, true, CIN.Off, CIN.Off), "« désactivées » : chemin habituel")
		Nil(R.Choose(false, true, CIN.Full, CIN.Off), "retour : arrivée habituelle")
		Nil(R.Choose(true, false, CIN.Full, CIN.Off), "interrupteur éteint : ancien début")
		True(R.WaitForLoop(true, true), "drapeau allumé : on attend l'attribut")
		Equal(R.WaitForLoop(true, false), false, "drapeau éteint : aucune attente (ancien début inchangé)")
		Equal(R.WaitForLoop(false, true), false, "retour : aucune attente")
	end)

	test("HandsOnOpening : horloge accélérée et nuit", function()
		local present = 13
		Near(R.Clock(0, present, false), present, 1e-6, "départ au présent")
		Near(R.Clock(B.PresentAt, present, false), present, 1e-6, "retour au présent")
		Near(R.Clock(B.End, present, false), present, 1e-6)
		True(math.abs(R.Clock((B.LapseFrom + B.LapseTo) / 2, present, false) - present) > 0.5, "le temps défile")
		Near(R.Clock(B.NightFrom + 0.5, present, false), CFG.NightClock, 1e-6, "nuit du vent seul")
		Near(
			R.Clock(B.LapseTo - 1e-6, present, true),
			(present + CFG.ReducedLapseHours) % 24,
			0.05,
			"réduit : un tour"
		)
		for step = 0, 84 do
			local clock = R.Clock(step * 0.25, present, false)
			True(clock >= 0 and clock < 24, "horloge dans 0..24")
		end
		Equal(R.Dark(0), 0, "pas de nuit au départ")
		Equal(R.Dark(B.NightFrom + 0.5), 1, "presque noir pendant le vent")
		Equal(R.Dark(B.PresentAt), 0, "plus rien au présent")
		Near(R.Clock(0, 0 / 0, false), 13, 1e-6, "horloge illisible : midi passé")
	end)

	test("HandsOnOpening : neige, barbe, skieurs", function()
		local last = -1
		for step = 0, 84 do
			local value = R.BenchSnow(step * 0.25)
			True(value >= last - 1e-9, "la neige du banc ne fait que monter")
			last = value
		end
		Equal(R.BenchSnow(0), 0)
		Near(R.BenchSnow(B.SnowThick), 1, 1e-6, "épaisse au vent seul")
		Near(R.MarcelSnow(B.NightFrom + 1), 1, 1e-6, "Marcel sous la neige")
		Near(R.MarcelSnow(B.HeadUpFrom + 0.3), CFG.MarcelSnowLeft, 1e-6, "elle tombe quand il relève la tête")
		Equal(R.Beard(0), 0, "barbe d'origine")
		Near(R.Beard(B.BeardTo), 1, 1e-6, "barbe blanche")
		Near(R.Lerp3(0, 0.5, 1, 0.5), 0.5, 1e-9, "gris à mi-chemin")
		Near(R.Lerp3(0.2, 0.6, 1, 1), 1, 1e-9)
		Equal(R.Crowd(0), CFG.Skiers.count, "la station vit")
		Equal(R.Crowd(B.CrowdTo), 0, "plus personne")
		Equal(R.Crowd(B.PresentAt + 1), 0, "station fermée au présent")
		local before = CFG.Skiers.count
		for step = 0, 40 do
			local count = R.Crowd(step * 0.25)
			True(count <= before, "les skieurs ne reviennent pas")
			before = count
		end
		local rate, gusty = R.Snowfall(B.NightFrom + 0.5)
		True(gusty and rate == CFG.WindRate, "rafales pendant le vent seul")
	end)

	test("HandsOnOpening : musique, vent", function()
		local volume, speed, pass = R.Music(0)
		Equal(pass, 1)
		Equal(volume, 0, "fondu d'entrée")
		volume, speed = R.Music(3)
		Near(volume, 1, 1e-6, "mélodie douce au plan 1")
		Equal(speed, 1)
		volume, speed = R.Music(B.MusicOffAt)
		Equal(volume, 0, "éteinte avec les lumières")
		Equal(speed, 1, "vitesse de lecture toujours 1 (hauteur inchangée)")
		volume, speed, pass = R.Music(B.MusicBackAt + CFG.Music.backRamp + 0.5)
		Equal(pass, 2, "2e passage à la clé")
		Near(volume, CFG.Music.brightBoost, 1e-6, "plus fort")
		Equal(speed, 1)
		True(R.Music(B.End) > 0, "le fondu de fin continue après la scène")
		Near(R.Music(B.KeyJumpTo + CFG.Music.fadeOut), 0, 1e-6, "fondu de fin, depuis la clé dans la main")
		True(CFG.Music.fadeOut >= 3 and CFG.Music.fadeOut <= 4, "fondu de fin de 3 à 4 s")
		True(CFG.Exit.gameMusicFade >= 4 and CFG.Exit.gameMusicFade <= 5, "musique du jeu : retour en 4 à 5 s")
		True(CFG.Exit.windAlone > 0, "le vent seul avant la musique du jeu")
		Equal(CFG.Music.enabled, false, "aucune musique de scène (Sad To Hopeful abandonnée le 18/12)")
		True(type(CFG.Music.id) == "string", "la future piste se branche par un simple id")
		True(CFG.KeyTouch.volume >= 0.15 and CFG.KeyTouch.volume <= 0.25, "tintement de la clé très doux")
		Equal(R.Wind(0), 0, "pas de vent au départ")
		Equal(R.Wind(B.NightFrom + 0.5), 1, "le vent seul")
		True(R.Wind(B.PresentAt + 2) < 0.2, "il retombe au présent")
	end)

	test("HandsOnOpening : Marcel, la copie, la clé", function()
		Equal(R.Walk(B.WalkFrom), 0)
		Near(R.Walk(B.WalkTo), 1, 1e-9, "la copie arrive à la place du vrai personnage")
		local pitch, yaw = R.Head(0)
		Equal(pitch, CFG.HeadDown, "tête baissée")
		Equal(yaw, 0)
		pitch = R.Head(B.HeadUpTo)
		Near(pitch, CFG.HeadUp, 1e-9, "il relève la tête")
		local _, away = R.Head(B.HeadAwayFrom + 0.35)
		Near(away, CFG.HeadAway, 1e-9, "grincheux : tête détournée")
		local _, back = R.Head(B.End)
		Near(back, 0, 1e-9, "il regarde de nouveau le joueur")
		Equal(R.Arm(0), CFG.ArmRest, "bras au repos")
		Near(R.Arm(B.ArmTo), CFG.ArmOut, 1e-6, "bras tendu")
		True(R.Arm((B.ArmFrom + B.ArmTo) / 2) > CFG.ArmRest, "le bras monte")
		Near(R.Arm(B.End), CFG.ArmRest, 1e-6, "il redescend")
		local state = R.Key(0)
		Equal(state, "Hidden")
		state = R.Key((B.ArmTo + B.KeyJumpFrom) / 2)
		Equal(state, "Held")
		local flying, u = R.Key((B.KeyJumpFrom + B.KeyJumpTo) / 2)
		Equal(flying, "Flying")
		Near(u, 0.5, 1e-6)
		state = R.Key(B.KeyJumpTo)
		Equal(state, "Landed", "la clé est dans la main avant la fin")
		True(B.KeyJumpTo < B.End - 1, "assez de temps pour la voir dans la main")
		Equal(R.Glow(0), 0)
		Near(R.Glow(B.KeyJumpFrom), 1, 1e-6, "elle brille au saut")
		local from, to = Vector3.new(0, 0, 0), Vector3.new(4, 0, 0)
		Equal(R.KeyArc(from, to, 0, 2), from)
		Equal(R.KeyArc(from, to, 1, 2), to)
		True(R.KeyArc(from, to, 0.5, 2).Y > 1.5, "elle saute en cloche")
	end)
end
