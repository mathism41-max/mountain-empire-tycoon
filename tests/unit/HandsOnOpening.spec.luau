--!strict
-- HandsOnOpening.spec : ouverture du nouveau début (« Marcel sur son banc », Config/HandsOnOpening, Utilities/HandsOnOpeningRules) : séquence conforme (grille, coupes, fin sur la caméra de jeu), avec et sans le plan du ciel, instants dans l'ordre, quand la jouer, horloge, neige, barbe, skieurs, phrases, emplacements de sons, plan large, gestes de Marcel, clé. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicShots = require(Shared.Config.CinematicShots)
local Cinematics = require(Shared.Config.Cinematics)
local HandsOnOpening = require(Shared.Config.HandsOnOpening)
local HandsOnOpeningStation = require(Shared.Config.HandsOnOpeningStation)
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
	"StationTo",
	"LapseFrom",
	"LapseTo",
	"SkyFrom",
	"NightFrom",
	"PresentAt",
	"WalkFrom",
	"WalkTo",
	"HeadShotAt",
	"HeadUpFrom",
	"HeadUpTo",
	"KeyShotAt",
	"HeadAwayFrom",
	"ArmFrom",
	"ArmTo",
	"GlowFrom",
	"JumpShotAt",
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
	Equal(beats.StationTo, CFG.StationSeconds, `{label} : le plan large est le seul décalage`)
	Near(beats.WalkTo - beats.WalkFrom, 1.75, 1e-6, `{label} : marche à sa vitesse naturelle`)
	True(beats.End - beats.KeyJumpTo >= 2, `{label} : 2 s de respiration après la clé`)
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
			True(sequence.duration >= 31 and sequence.duration <= 32, "31 à 32 s (au moins 30 s : créateur, 18/12)")
			Equal(#sequence.texts, 0, "aucun grand mot animé du lecteur")
			local point = lastPoint(sequence)
			Equal(if point then point.anchor else nil, "GameCamera", "fin exacte sur la caméra de jeu (sans coupure)")
			checkBeats(beats, `ciel {sky}`)
			-- Plan large d'abord, cadre de Config StationView ; Marcel juste après.
			local wide = sequence.shots[1].moves[1]
			Equal(wide.to, beats.StationTo, "le plan large dure StationSeconds")
			Equal((wide.path :: any)[1].anchor, "Station")
			Equal(sequence.shots[2].start, beats.StationTo, "puis Marcel, par une coupe")
			Equal(sequence.shots[2].cut, true)
			-- Plans 1 et 3 : même cadre ; sans le ciel, le plan 1 s'allonge.
			Equal(sequence.shots[2].moves[1].to, beats.SkyFrom, "plan 1 jusqu'au ciel (ou jusqu'au vent)")
			Equal(#sequence.shots, if sky then 8 else 7, "nombre de plans")
		end
		local _, noSky = CFG.Build(false)
		local skyBeats = CFG.Build(true)
		True(noSky.shots[2].moves[1].to > skyBeats.SkyFrom, "sans le ciel : plan 1 allongé")
	end)

	test(
		"HandsOnOpening : branchée dans les cinématiques v2, « déjà vu » Arrival, pas de musique du lecteur",
		function()
			local sequence = CinematicShots.Sequences.HandsOnOpening
			True(sequence ~= nil, "séquence enregistrée")
			Equal(sequence.id, R.SequenceId)
			Equal(sequence.seenId, "Arrival", "identifiant « déjà vu » du premier lancement inchangé")
			Nil(CinematicShots.MusicSequences[R.SequenceId], "musique jouée par la scène, pas par le lecteur")
			Equal(#sequence.cues, 0, "aucun son de la bibliothèque (créateur, 18/12) : emplacements de la Config")
			True(Cinematics.SkipGrace > 0, "bouton Passer : délai de grâce du lecteur existant")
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
		Near(R.Clock(0, present, false), present, 1e-6, "plan large en plein jour")
		Equal(R.Clock(1, 22, false), CFG.StationClock, "plein jour même si le joueur arrive la nuit")
		Near(R.Clock(B.StationTo, 10, false), 10, 1e-6, "Marcel : heure du joueur")
		Near(R.Clock(B.PresentAt, present, false), CFG.NightHours.dawn, 1e-6, "l'aube arrive avec le joueur")
		Near(R.Clock(B.PresentAt + CFG.DawnSeconds, present, false), present, 1e-6, "retour au présent")
		Near(R.Clock(B.End, present, false), present, 1e-6)
		True(math.abs(R.Clock((B.LapseFrom + B.LapseTo) / 2, present, false) - present) > 0.5, "le temps défile")
		Equal(R.Nightness(R.Clock(B.NightFrom + 0.5, present, false)), 1, "nuit du vent seul")
		-- Une seule course, vers l'avant et sans saut, quelle que soit l'heure du joueur.
		for _, hour in { 0.5, 5, 6.5, 8, 13, 18, 22, 23.9 } do
			for _, reduced in { false, true } do
				local before, dark = R.Clock(B.StationTo, hour, reduced), R.Dark(B.StationTo)
				for t = B.StationTo, B.End, 1 / 60 do
					local now = R.Clock(t, hour, reduced)
					local step = (now - before + 12) % 24 - 12
					True(step > -1e-6 and step < 0.4, string.format("pas de saut d'horloge (%.1f h, %.2f s)", hour, t))
					True(math.abs(R.Dark(t) - dark) < 0.05, "pas de saut de lumière")
					before, dark = now, R.Dark(t)
				end
				Near(before, hour, 1e-6, "fin : l'heure du joueur")
			end
		end
		for step = 0, math.ceil(B.End * 4) do
			local clock = R.Clock(step * 0.25, present, false)
			True(clock >= 0 and clock < 24, "horloge dans 0..24")
		end
		Equal(R.Dark(0), 0, "pas de nuit au départ")
		Near(R.Dark(B.NightFrom + 0.5), 1, 1e-6, "presque noir pendant le vent")
		Equal(R.Dark(B.HeadShotAt), 0, "plus rien au présent")
		Near(R.Clock(B.End, 0 / 0, false), 13, 1e-6, "horloge illisible : midi passé")
	end)

	test("HandsOnOpening : neige, barbe, skieurs", function()
		local last = -1
		for step = 0, math.ceil(B.End * 4) do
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
		for step = 0, math.ceil(B.PresentAt * 4) do
			local count = R.Crowd(step * 0.25)
			True(count <= before, "les skieurs ne reviennent pas")
			before = count
		end
		local rate, gusty = R.Snowfall(B.NightFrom + 0.5)
		True(gusty and rate == CFG.WindRate, "rafales pendant le vent seul")
	end)

	test("HandsOnOpening : musique et emplacements de sons", function()
		Equal(type(CFG.Music.id), "string", "une seule piste, branchée par un id")
		True(CFG.Music.fadeOut > 0 and CFG.Music.skipFade > 0, "fondu à la fin et au passage")
		Equal(type(CFG.Theme.id) .. type(CFG.Bed.id), "stringstring", "thème en boucle et petits bruits, branchés par un id")
		True(CFG.Theme.from <= CFG.Music.volume, "le thème n'entre jamais plus fort que la scène")
		True(CFG.Theme.volume < CFG.Theme.from * 0.5, "puis il baisse nettement, jusqu'au fond de jeu")
		True(CFG.Theme.settle >= 6 and CFG.Theme.fadeIn > 0, "baisse progressive, jamais d'un coup")
		True(CFG.GameMusicFade >= 4 and CFG.GameMusicFade <= 5, "musique du jeu : retour en 4 à 5 s")
		for _, name in { "StationLife", "TimeBreath", "NightHush", "Morning", "SoftStep", "SnowPoof", "KeyJingle" } do
			local slot = CFG.Sounds[name]
			True(slot ~= nil, `emplacement {name}`)
			True((slot.envelope ~= nil) ~= (slot.times ~= nil), `{name} : tenu ou ponctuel`)
			True(slot.bus == "ambience" or slot.bus == "effects", `{name} : réglage du joueur`)
			True(
				slot.volume < CFG.Music.volume and (name == "KeyJingle" or slot.volume < CFG.Sounds.KeyJingle.volume),
				`{name} : sous la musique ; seule la clé ressort un peu`
			)
			local last = 0
			for _, point in slot.envelope or {} do
				True(point[1] >= last and point[1] <= B.End, `{name} : instants dans l'ordre, dans la scène`)
				last = point[1]
			end
			for _, at in slot.times or {} do
				True(at >= last and at <= B.End, `{name} : instants dans l'ordre, dans la scène`)
				last = at
			end
		end
		local life = CFG.Sounds.StationLife.envelope or {}
		Equal(R.Envelope(life, 0), 0, "fondu d'entrée")
		Equal(R.Envelope(life, B.StationTo - 1), 1, "la station vit")
		Equal(R.Envelope(life, B.CrowdTo), 0, "éteinte avec les skieurs")
		Near(R.Envelope({ { 1, 0 }, { 3, 1 } }, 2), 0.5, 1e-9)
		Equal(R.Envelope({}, 2), 0)
		Near(CFG.Sounds.KeyJingle.times[1], B.KeyJumpTo, 0.1, "tintement à la clé dans la main")
	end)

	test("HandsOnOpening : quatre phrases, une à la fois, assez longues", function()
		Equal(#CFG.Phrases, 4)
		local last = 0
		for index, phrase in CFG.Phrases do
			True(phrase.from >= last, `{phrase.key} : après la précédente`)
			True(phrase.to - phrase.from >= 2.5 + CFG.PhraseFade, `{phrase.key} : au moins 2,5 s lisible`)
			True(phrase.to <= B.End)
			Equal(phrase.bubble, index == 4, "la 4e est la bulle de Marcel")
			Equal(R.PhraseAlpha(phrase, phrase.from), 0)
			Near(R.PhraseAlpha(phrase, (phrase.from + phrase.to) / 2), 1, 1e-9)
			Equal(R.PhraseAlpha(phrase, phrase.to), 0)
			last = phrase.to
		end
		True(CFG.Phrases[1].to <= B.StationTo, "la 1re tient dans le plan large")
		True(CFG.Phrases[2].from >= B.LapseFrom and CFG.Phrases[2].to <= B.NightFrom, "la 2e pendant l'accéléré")
		True(CFG.Phrases[3].from >= B.PresentAt, "la 3e à l'arrivée du joueur")
		True(
			CFG.Phrases[4].from >= B.ArmFrom and CFG.Phrases[4].to <= B.JumpShotAt,
			"la bulle pendant la clé tendue, finie avant la coupe"
		)
	end)

	test("HandsOnOpening : plan large (décor, figurants, cadre réglable)", function()
		local station = HandsOnOpeningStation
		True(station.MaxInstances <= 400, "plafond d'instances (mobile et PS5)")
		for _, list in { station.Buildings, station.Dressing } do
			for _, entry in list do
				True(string.match(entry.model, "^[%w_]+/[%w_]+$") ~= nil, `chemin de modèle : {entry.model}`)
				True(entry.rot >= 0 and entry.rot < 24 and entry.rot % 1 == 0, `{entry.model} : cran 0 à 23`)
			end
		end
		for name, group in { Slope = station.Slope :: any, Front = station.Front :: any } do
			local length = R.PathLength(group.path)
			True(group.to + group.speed * B.StationTo < length, `{name} : aucun skieur ne disparaît à l'image`)
			local point, direction = R.Figure(group, 1, 4, 1)
			True(point == point and math.abs(direction.Magnitude - 1) < 1e-4, `{name} : place et sens lisibles`)
		end
		local path = { Vector2.new(0, 0), Vector2.new(10, 0), Vector2.new(10, 10) }
		Equal(R.PathLength(path), 20)
		Equal(R.PathAt(path, 15), Vector2.new(10, 5))
		Equal(R.PathAt(path, 99), Vector2.new(10, 10), "borné au bout")
		True(R.InStation(0) and not R.InStation(B.StationTo), "plan large au début seulement")
		for _, key in R.ViewKeys do
			Equal(R.ViewValue(key, nil), (CFG.StationView :: any)[key], `{key} : Config par défaut`)
		end
		Nil(R.ViewValue("Inconnu", 3))
		Equal(R.ViewValue("Fov", 500), 100, "borné")
		Equal(R.ViewValue("FromX", 0 / 0), CFG.StationView.FromX, "NaN refusé")
		local from = R.ViewAt(CFG.StationView, 0)
		Equal(from, Vector3.new(CFG.StationView.FromX, CFG.StationView.FromY, CFG.StationView.FromZ))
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
