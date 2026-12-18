--!strict
-- HandsOnOpening (Config) : cinématique d'ouverture du nouveau début (« Marcel sur son banc », ≈ 31 s, quatre phrases, passable) : plans de caméra (séquence lue par Utilities/ShotRules), instants des accessoires, phrases, place du banc, neige, barbe, horloge accélérée, emplacements de musique et de sons. Propriétaire : lead-luau-developer.
--
-- Storyboard validé par le créateur le 2026-12-17 (« Oui go ») ; jouée seulement derrière l'interrupteur
-- Features.HandsOnStart (attribut Player « HandsOn » posé par Services/HandsOnService), au PREMIER lancement
-- (identifiant « déjà vu » Arrival inchangé, comme l'ancienne ouverture). Interrupteur éteint : rien ne change.
-- Scène : client/Cinematic/HandsOnOpeningScene. Règles pures : Utilities/HandsOnOpeningRules
-- (tests/unit/HandsOnOpening.spec). Studio : MET_Debug « HandsOnOpening » la rejoue (sans rien écrire).
--
-- Repères des points (ShotRules) :
--   "Bench" : pieds du banc de Marcel, au sol ; x à la droite de Marcel, y vers le haut, z DERRIÈRE lui (z négatif =
--             devant lui, vers le joueur). Marcel regarde le joueur ; la station est donc derrière lui, en fond.
--   "Meet"  : pieds du VRAI personnage, face au banc (x à sa droite, z derrière lui). La copie de l'avatar y arrive.
--   "GameCamera" / "GameFocus" : caméra de jeu de fin (dans le dos du joueur) : main rendue sans coupure.
--   "Station" : sol de la place (Config StationCenter), tourné vers la montagne (x à droite, y vers le haut, z vers le
--             bas de la vallée). Plan large du début.
-- DEC-192 point 7 et consigne du créateur du 18/12 (« au moins 30 s ») : un plan large de la station vivante passe
-- AVANT l'histoire de Marcel. Les instants de `baseBeats` sont comptés depuis le premier plan sur Marcel ; UNE seule
-- constante, STATION_SECONDS, les décale tous (plans, phrases et sons en découlent).
-- Plans (sans le plan du ciel ; début -> fin, secondes de la scène) :
--   0  0 -> 5,5          la station finie, pleine de skieurs, plein jour (Config/HandsOnOpeningStation).
--   1  5,5 -> 15,5       Marcel sur son banc, plan serré, très légère poussée ; le temps défile de 6,5 à 15.
--   3  15,5 -> 19        le vent seul, même cadre, nuit ; Marcel sous une épaisse couche de neige.
--   4a 19 -> 21,75       retour au présent : plan large, la copie de l'avatar arrive (marche : 1,75 s) puis s'arrête.
--   4b 21,75 -> 24       sur le visage de Marcel qui relève la tête (la neige tombe de ses épaules).
--   5  24 -> 28          gros plan : il tend la clé d'un geste grincheux (tête détournée), avec sa bulle.
--   6  28 -> 31,25       la clé brille, saute dans la main à 29,1 ; la caméra glisse dans le dos du joueur.

local ShotRules = require(script.Parent.Parent.Utilities.ShotRules)

type Sequence = ShotRules.Sequence
type Point = ShotRules.Point
type Move = ShotRules.Move
type Curve = ShotRules.Curve

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local function at(anchor: string, x: number, y: number, z: number): Point
	return { anchor = anchor, x = x, y = y, z = z }
end

local function line(from: number, to: number, curve: Curve, path: { Point }, look: { Point }, extra: any?): Move
	local move: Move = { from = from, to = to, curve = curve, kind = "Line", path = path, look = look }
	if extra then
		for key, value in extra do
			(move :: any)[key] = value
		end
	end
	return move
end

local function ramp(a: number, b: number?): { ShotRules.Key }
	if b == nil then
		return { { p = 0, v = a } }
	end
	return { { p = 0, v = a }, { p = 1, v = b } }
end

local GLISSE: Curve = { name = "Glisse" }
local DERIVE: Curve = { name = "Derive" }
local FIXE: Curve = { name = "Fixe" }

local GAME_CAMERA = at("GameCamera", 0, 0, 0)
local GAME_FOCUS = at("GameFocus", 0, 0, 0)

export type Beats = {
	StationTo: number, -- fin du plan large : le premier plan sur Marcel commence
	LapseFrom: number, -- le temps commence à défiler (horloge accélérée)
	LapseTo: number, -- fin du défilement (jour)
	SkyFrom: number, -- plan du ciel (= LapseTo) ; sans plan du ciel : = NightFrom
	NightFrom: number, -- le vent seul, presque noir
	PresentAt: number, -- retour au présent, vitesse normale
	CrowdFrom: number, -- les skieurs commencent à disparaître
	CrowdTo: number, -- plus aucun skieur
	BeardTo: number, -- barbe blanche (grise à mi-chemin)
	SnowThick: number, -- neige épaisse sur Marcel et le banc
	WalkFrom: number, -- la copie de l'avatar part
	WalkTo: number, -- elle s'arrête à la place du vrai personnage
	HeadShotAt: number, -- plan 4b : visage de Marcel
	HeadUpFrom: number, -- Marcel relève la tête (la neige tombe de ses épaules)
	HeadUpTo: number,
	KeyShotAt: number, -- plan 5 : la clé tendue
	HeadAwayFrom: number, -- il détourne la tête (grincheux)
	ArmFrom: number, -- il tend la clé d'un coup sec
	ArmTo: number,
	GlowFrom: number, -- la clé commence à briller (il regarde de nouveau le joueur)
	JumpShotAt: number, -- plan 6 : la clé saute, la caméra repart vers le jeu
	KeyJumpFrom: number, -- la clé saute
	KeyJumpTo: number, -- elle est dans la main
	End: number,
}

-- Phrase à l'écran : clé de Strings.Cinematic.HandsOnOpening ; `from` -> `to` fondus compris (PhraseFade).
export type Phrase = { key: string, from: number, to: number, bubble: boolean }

-- Thème du début du jeu, version longue en boucle (id vide = la musique habituelle) : il entre en `fadeIn` s au volume
-- `from`, puis baisse en `settle` s jusqu'à `volume` ; après `seconds`, fondu vers la musique habituelle.
export type Theme = { id: string, from: number, volume: number, fadeIn: number, settle: number, seconds: number }

-- Emplacement de son (id vide = silence, rien n'est créé). Son tenu : `envelope` = { instant, part du volume } (linéaire
-- entre les points), en boucle. Son ponctuel : `times` = instants où il part.
export type SoundSlot = {
	id: string,
	volume: number, -- avant le réglage du joueur
	bus: string, -- "ambience" ou "effects" (Paramètres > Audio)
	envelope: { { number } }?,
	times: { number }?,
}

-- Cadre du plan large, studs dans le repère « Station » : départ, arrivée (ligne droite, vitesse constante), point
-- regardé, angle de vue vertical. HoldAt : instant figé par MET_Debug « HandsOnStation true ».
export type StationView = {
	FromX: number,
	FromY: number,
	FromZ: number,
	ToX: number,
	ToY: number,
	ToZ: number,
	LookX: number,
	LookY: number,
	LookZ: number,
	Fov: number,
	HoldAt: number,
}

export type Grade = {
	brightness: number, -- correction de couleur au plus noir (plan 3)
	contrast: number,
	saturation: number,
	tint: Color3,
}

export type HandsOnOpeningConfig = {
	-- Plan 2 (la station vue du ciel) : true = joué ; false = sauté, plans 1 et 3 allongés.
	SkyShot: boolean,
	Duration: number,
	StationSeconds: number, -- durée du plan large, et décalage de tout le reste
	StationCenter: Vector2, -- mètres du repère de la vallée : origine du repère « Station »
	StationClock: number, -- heure du plan large (plein jour, quelle que soit l'heure du joueur)
	StationView: StationView,
	Phrases: { Phrase },
	PhraseFade: number, -- s : fondu d'entrée et de sortie
	BubbleOffset: Vector3, -- studs, repère de la caméra : de la tête de Marcel à la pointe de sa bulle (x < 0 : à gauche)
	-- Place du banc dans le repère du VRAI personnage à son arrivée (studs) : devant lui et à sa droite. Marcel est
	-- tourné vers le joueur : la station (ce que la caméra de jeu regarde) est derrière lui.
	-- Play du 17/12 : le banc était dans le passage ; il est maintenant sur le CÔTÉ (BenchSide < 0 : à gauche), au
	-- niveau du joueur : la clé saute jusqu'à sa main (KeyHop).
	BenchAhead: number,
	BenchSide: number,
	SeatBack: number, -- studs : Marcel assis vers le fond de l'assise (dossier dans son dos, côté station)
	BenchWidth: number, -- studs
	BenchDepth: number,
	SeatTop: number, -- studs : dessus de l'assise au-dessus du sol
	BackHeight: number, -- studs : haut du dossier au-dessus du sol
	BenchColor: Color3,
	BenchCollides: boolean, -- banc gardé après la scène : on ne le traverse pas (pièce LOCALE)
	MarcelWait: number, -- s : attente au plus du gabarit R15 de Marcel (sinon : scène non jouée, version désactivée)
	-- Après la scène : Marcel reste assis sur son banc (pièces locales) tant que le joueur est à moins de LingerStuds,
	-- au plus LingerSeconds ; puis fondu de LingerFade s et retrait.
	LingerStuds: number,
	LingerSeconds: number,
	LingerFade: number,
	-- Neige (pièces locales) : épaisseurs en studs à neige pleine (1) ; la couche de Marcel retombe à MarcelSnowLeft
	-- (part de l'épaisseur) quand il relève la tête.
	BenchSnow: number,
	MarcelSnow: number,
	MarcelSnowLeft: number,
	SnowColor: Color3,
	SnowfallRate: number, -- flocons / s pendant le défilement du temps
	WindRate: number, -- flocons / s pendant le vent seul
	-- Barbe (touffes ovales locales, aucun asset) : couleur au départ, à mi-chemin (gris), à la fin (blanc cassé).
	-- Touffes (2026-12-18, retour du créateur : une seule boule faisait un « pâté blanc ») : `side` et `down` = place en
	-- parts de la largeur et de la hauteur de la tête, `size` en studs, `tilt` en degrés, `shade` = part de la couleur
	-- (plus sombre sur les joues). `side` > 0 : posée des deux côtés. `down` et `forward` de la barbe : repli de place.
	Beard: {
		from: Color3,
		mid: Color3,
		to: Color3,
		down: number,
		forward: number,
		tufts: { { side: number, down: number, size: Vector3, tilt: number, shade: number } },
	},
	-- Visage grincheux en pièces simples (le sourire de base du gabarit est caché ; aucun visage grincheux n'existe dans
	-- le projet) : places en parts de la taille de la tête, tailles en studs ; sourcils et moustache de la couleur de la
	-- barbe (grisonnent avec elle).
	Face: {
		surface: number,
		eye: number,
		eyeColor: Color3,
		eyeSide: number,
		eyeUp: number,
		brow: Vector3,
		browUp: number,
		browTilt: number, -- degrés : bout extérieur relevé (froncé)
		moustache: Vector3, -- une moitié (deux moitiés tombantes)
		moustacheDown: number,
		moustacheSide: number, -- part de la largeur de la tête
		moustacheTilt: number, -- degrés : bout extérieur baissé
	},
	HairColor: Color3, -- cheveux de Marcel dans la scène (gris-blanc ; texture de l'accessoire retirée)
	MoonLight: number, -- éclat de la lumière froide sur Marcel au plus noir (plan 3)
	-- Nuit lisible (plans 1 à 3) : ambiances et exposition locales visées au plus noir (rendues à la fin).
	NightLight: { ambient: Color3, outdoor: Color3, exposure: number },
	ArmAimHeight: number, -- hauteur (studs au-dessus des pieds du joueur) visée par le bras tendu de Marcel
	ShoulderSnowWidth: number, -- plaque de neige sur chaque épaule (studs), au bord extérieur du torse
	ShoulderSnowBack: number, -- décalage vers le dos (studs) : rien devant le visage
	GameMusicFade: number, -- s : retour de la musique du jeu après la scène
	-- Horloge : heures défilées pendant le plan 1 (48 = jour, nuit, jour, nuit, jour), accélération progressive ;
	-- « réduire les mouvements » : ReducedLapseHours (un seul tour, plus doux).
	LapseDays: number, -- jours qui passent avant la dernière nuit
	ReducedLapseDays: number,
	-- Dernière nuit : UNE course continue (demande du créateur, 18/12 : ni saut de lune, ni jour d'un coup). Heures à la
	-- fin du défilement, au creux de la nuit, et quand le joueur arrive (le soleil se lève avec lui) ; puis l'horloge
	-- rejoint l'heure du joueur, atteinte à DawnSeconds après son arrivée (Utilities/HandsOnOpeningRules).
	NightHours: { dusk: number, deep: number, dawn: number },
	DawnSeconds: number,
	DarkGrade: Grade,
	-- Skieurs de la station vivante derrière Marcel (vrais R15 des visiteurs, clip Ski) : nombre, zone (repère Bench,
	-- studs : z derrière Marcel), vitesse de traversée en temps accéléré.
	Skiers: { count: number, nearZ: number, farZ: number, halfWidth: number, speed: number },
	-- Copie de l'avatar : distance parcourue (studs) jusqu'à la place du vrai personnage.
	WalkDistance: number,
	-- Pose de Marcel (degrés) : tête baissée (sommeil), tête levée, tête détournée (grincheux), bras au repos et tendu.
	HeadDown: number,
	HeadUp: number,
	HeadAway: number,
	ArmRest: number,
	ArmOut: number,
	-- Clé plate tendue puis sautée (mêmes pièces que Controllers/HandsOnRepairController, pour un raccord exact) :
	-- hauteur du saut (studs) et couleur de l'éclat.
	KeyHop: number,
	KeyGlow: Color3,
	KeyScale: number, -- taille de la clé de serrage (HandsOn/MarcelWrench : ≈ 2,4 studs à 1)
	-- Musique de la scène : UNE piste calée sur toute la durée, lancée à 0 (id vide = aucune). Fondu de `fadeOut` s à la
	-- fin (il continue après la dernière image, puis la musique du jeu revient), de `skipFade` s si la scène est passée.
	Music: { id: string, volume: number, fadeOut: number, skipFade: number },
	Bed: { id: string, volume: number }, -- petits bruits (station, souffle, nuit, pas, clé) en une piste, sous le piano
	Theme: Theme, -- thème du piano, en boucle après la scène
	-- Sons sous la musique, très bas ; seul KeyJingle ressort un peu. Ids vides tant que le créateur n'a pas choisi.
	Sounds: { [string]: SoundSlot },
	Beats: Beats,
	Sequence: Sequence,
	-- Construit les instants et la séquence avec ou sans le plan du ciel (tests : les deux versions sont contrôlées).
	Build: (sky: boolean) -> (Beats, Sequence),
}

-- ===== Instants =====

-- Plan large du début : le SEUL décalage de toute la scène.
local STATION_SECONDS = 5.5

-- Instants comptés depuis le premier plan sur Marcel.
local function baseBeats(sky: boolean): Beats
	local lapseTo = if sky then 8.5 else 9.5
	local nightFrom = if sky then 11.5 else 10.0
	return {
		StationTo = 0,
		LapseFrom = 1.0,
		LapseTo = lapseTo,
		SkyFrom = if sky then 8.5 else nightFrom,
		NightFrom = nightFrom,
		PresentAt = 13.5,
		CrowdFrom = 2.0,
		CrowdTo = 6.5,
		BeardTo = lapseTo,
		SnowThick = nightFrom + 0.75,
		WalkFrom = 13.5,
		WalkTo = 15.25, -- marche à sa vitesse naturelle (1,75 s), puis 1 s d'arrêt devant lui
		HeadShotAt = 16.25,
		HeadUpFrom = 16.75,
		HeadUpTo = 17.35,
		KeyShotAt = 18.5,
		HeadAwayFrom = 18.75,
		ArmFrom = 19.0,
		ArmTo = 19.35,
		GlowFrom = 21.75,
		JumpShotAt = 22.5,
		KeyJumpFrom = 23.0,
		KeyJumpTo = 23.6,
		End = 25.75, -- un peu plus de 2 s de respiration après la clé
	}
end

local function beats(sky: boolean): Beats
	local shifted: { [string]: number } = {}
	for name, value in baseBeats(sky) :: any do
		shifted[name] = value + STATION_SECONDS
	end
	return shifted :: any
end

-- ===== Phrases et sons =====

local function phrases(b: Beats): { Phrase }
	return {
		{ key = "Phrase1", from = 0.5, to = b.StationTo - 0.25, bubble = false },
		{ key = "Phrase2", from = b.LapseFrom + 1, to = b.LapseTo - 1, bubble = false },
		{ key = "Phrase3", from = b.PresentAt + 0.25, to = b.HeadUpTo + 0.25, bubble = false },
		{ key = "Bubble", from = b.ArmFrom + 0.25, to = b.JumpShotAt - 0.1, bubble = true },
	}
end

-- Instants repris de la liste de sons validée sur la vidéo (tools/audio/mix_ouverture.py), recalés sur les gestes.
local function sounds(b: Beats): { [string]: SoundSlot }
	local steps: { number } = {}
	local step = b.WalkFrom + 0.2
	while step < b.WalkTo - 0.1 do
		table.insert(steps, step)
		step += 0.45
	end
	return {
		-- La station vivante : pleine pendant le plan large, elle s'éteint avec les derniers skieurs.
		StationLife = {
			id = "",
			volume = 0.12,
			bus = "ambience",
			envelope = { { 0, 0 }, { 0.4, 1 }, { b.StationTo, 1 }, { b.CrowdFrom, 0.5 }, { b.CrowdTo, 0 } },
		},
		-- Le souffle du temps : il monte pendant l'accéléré, puis s'arrête net à la nuit.
		TimeBreath = {
			id = "",
			volume = 0.12,
			bus = "ambience",
			envelope = {
				{ b.LapseFrom, 0 },
				{ b.LapseFrom + 1.8, 0.45 },
				{ b.LapseTo - 1.5, 0.75 },
				{ b.LapseTo, 1 },
				{ b.NightFrom + 0.25, 0 },
			},
		},
		NightHush = {
			id = "",
			volume = 0.08,
			bus = "ambience",
			envelope = { { b.NightFrom, 0 }, { b.NightFrom + 0.7, 1 }, { b.PresentAt - 0.3, 1 }, { b.PresentAt, 0 } },
		},
		Morning = {
			id = "",
			volume = 0.06,
			bus = "ambience",
			envelope = { { b.PresentAt, 0 }, { b.PresentAt + 0.4, 1 }, { b.KeyJumpTo + 0.4, 1 }, { b.End, 0 } },
		},
		SoftStep = { id = "", volume = 0.08, bus = "effects", times = steps },
		SnowPoof = { id = "", volume = 0.12, bus = "effects", times = { b.HeadUpFrom + 0.1 } },
		KeyJingle = { id = "", volume = 0.3, bus = "effects", times = { b.KeyJumpTo - 0.05 } },
	}
end

-- ===== Plans =====

-- Plan 1 / 3 : cadre serré devant Marcel, la station derrière lui. Poussée très légère (≈ 1,5 stud en 7 s).
local BENCH_FAR = at("Bench", 1.4, 4.6, -9.5)
local BENCH_NEAR = at("Bench", 1.1, 4.4, -8.0)
local BENCH_LOOK = at("Bench", 0, 4.0, 0)

-- Plan large : depuis la place, sapin et chalets au premier plan, remontée et montagne au fond ; lent glissé vers
-- l'avant. Réglé à l'œil dans Studio le 2026-12-18 (MET_Debug « HandsOnStation »).
local STATION_VIEW: StationView = {
	FromX = 47,
	FromY = 22,
	FromZ = 22,
	ToX = 41,
	ToY = 18,
	ToZ = 10,
	LookX = -22,
	LookY = 6,
	LookZ = -90,
	Fov = 55,
	HoldAt = STATION_SECONDS / 2,
}

local function sequence(sky: boolean, b: Beats): Sequence
	local shots: { ShotRules.Shot } = {}
	local view = STATION_VIEW
	table.insert(shots, {
		name = "0 La station vivante",
		start = 0,
		cut = false,
		restAt = b.StationTo / 2,
		moves = {
			line(
				0,
				b.StationTo,
				DERIVE,
				{ at("Station", view.FromX, view.FromY, view.FromZ), at("Station", view.ToX, view.ToY, view.ToZ) },
				{ at("Station", view.LookX, view.LookY, view.LookZ) },
				{ fov = ramp(view.Fov) }
			),
		},
	})
	table.insert(shots, {
		name = "1 Marcel sur son banc",
		start = b.StationTo,
		cut = true,
		restAt = b.StationTo + 1.0,
		reducedFade = 0.4,
		moves = {
			line(b.StationTo, b.SkyFrom, DERIVE, { BENCH_FAR, BENCH_NEAR }, { BENCH_LOOK }, { fov = ramp(48, 46) }),
		},
	})
	if sky then
		table.insert(shots, {
			name = "2 La station vue du ciel",
			start = b.SkyFrom,
			cut = true,
			restAt = b.SkyFrom + 1.5,
			reducedFade = 0.4,
			moves = {
				line(b.SkyFrom, b.NightFrom, DERIVE, { at("Bench", 12, 80, -45), at("Bench", 9, 62, -34) }, {
					at("Bench", 0, 0, 55),
					at("Bench", 0, 0, 50),
				}, { fov = ramp(60) }),
			},
		})
	end
	table.insert(shots, {
		name = "3 Le vent seul",
		start = b.NightFrom,
		cut = true,
		restAt = b.NightFrom + 0.5,
		reducedFade = 0.4,
		moves = { line(b.NightFrom, b.PresentAt, FIXE, { BENCH_NEAR }, { BENCH_LOOK }, { fov = ramp(46) }) },
		shakes = { { at = b.NightFrom + 0.75, duration = 0.5, amplitude = 0.08 } }, -- rafale
	})
	table.insert(shots, {
		name = "4a Le joueur arrive",
		start = b.PresentAt,
		cut = true,
		restAt = b.PresentAt + 1.0,
		reducedFade = 0.3,
		moves = {
			line(b.PresentAt, b.HeadShotAt, DERIVE, { at("Meet", 15, 6, 1), at("Meet", 13.5, 5.5, -0.5) }, {
				at("Meet", -2.5, 3, -1),
				at("Meet", -2.5, 3, -1.5),
			}, { fov = ramp(58) }),
		},
	})
	table.insert(shots, {
		name = "4b Marcel releve la tete",
		start = b.HeadShotAt,
		cut = true,
		restAt = b.HeadUpTo,
		reducedFade = 0.3,
		moves = {
			line(b.HeadShotAt, b.KeyShotAt, DERIVE, { at("Bench", 1.3, 4.7, -4.6), at("Bench", 1.1, 4.6, -4.1) }, {
				at("Bench", 0, 4.4, 0),
			}, { fov = ramp(40) }),
		},
	})
	table.insert(shots, {
		name = "5 La cle tendue",
		start = b.KeyShotAt,
		cut = true,
		restAt = b.KeyShotAt + 1.25,
		reducedFade = 0.3,
		moves = {
			-- 2e passe du 17/12 (« caméra dans son bras ») : devant lui, côté de sa main droite, à ≈ 5 studs de son
			-- visage et ≈ 3 de la main : la main et la clé au premier tiers, le visage entier de trois quarts derrière ;
			-- l'axe caméra-visage passe ≈ 1 stud à côté du bras tendu (vers le joueur, -Z du banc).
			-- 4e passe : ≈ 50° sur le côté (au lieu de ≈ 34°) pour voir le bras de profil, la clé et le visage entier.
			line(b.KeyShotAt, b.JumpShotAt, DERIVE, { at("Bench", 3.9, 4.2, -3.0), at("Bench", 3.7, 4.15, -2.8) }, {
				at("Bench", 0.5, 3.8, -1.1),
				at("Bench", 0.5, 3.85, -1.2),
			}, { fov = ramp(46, 44) }),
		},
	})
	table.insert(shots, {
		name = "6 La cle dans la main",
		start = b.JumpShotAt,
		cut = true,
		restAt = b.End,
		reducedFade = 0.3,
		moves = {
			-- Le vol de la clé vu de côté (milieu du saut), puis glissé dans le dos du joueur.
			-- 2e passe : plus loin (≈ 4 studs) et à hauteur du saut (cloche basse, KeyHop) : la clé dorée se lit en vol.
			line(
				b.JumpShotAt,
				b.End - 0.25,
				GLISSE,
				{ at("Bench", 4.5, 4.8, -4.6), at("Meet", 2.5, 5.5, 4), GAME_CAMERA },
				{
					at("Bench", 0.3, 4.4, -4.6),
					GAME_FOCUS,
				},
				{ fov = ramp(50, 70) }
			),
			line(b.End - 0.25, b.End, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
		},
	})
	-- Instants nommés pour la scène (copie de Beats ; ShotRules ne lit que les nombres).
	local named: { [string]: number } = {}
	for key, value in b :: any do
		named[key] = value
	end
	-- Aucun son du lecteur (créateur, 18/12 : plus de sons de la bibliothèque ici) : voir `sounds`, joués par la scène.
	return {
		id = "HandsOnOpening",
		seenId = "Arrival", -- identifiant « déjà vu » du premier lancement, inchangé
		duration = b.End,
		shots = shots,
		slows = {},
		flashes = {},
		gusts = {},
		texts = {}, -- phrases : Config Phrases (UI/OpeningPhrases), style doux, pas les grands mots animés du lecteur
		letterbox = {
			{ at = 0, value = 0.1 },
			{ at = b.End, value = 0, glide = true },
		},
		cues = {},
		beats = named,
	}
end

local function build(sky: boolean): (Beats, Sequence)
	local b = beats(sky)
	return b, sequence(sky, b)
end

-- Play du 17/12 : la station n'est pas encore construite au premier lancement, le ciel ne montrait qu'une vallée vide.
local SKY = false
local BEATS, SEQUENCE = build(SKY)

local HandsOnOpening: HandsOnOpeningConfig = deepFreeze({
	SkyShot = SKY,
	Duration = BEATS.End,
	StationSeconds = STATION_SECONDS,
	StationCenter = Vector2.new(20, -60),
	StationClock = 13,
	StationView = STATION_VIEW,
	Phrases = phrases(BEATS),
	PhraseFade = 0.4,
	BubbleOffset = Vector3.new(-0.85, 0.35, 0),
	BenchAhead = 1.5,
	BenchSide = -7,
	SeatBack = 0.2,
	BenchWidth = 5,
	BenchDepth = 1.6,
	SeatTop = 1.7,
	BackHeight = 3.6,
	BenchColor = Color3.fromHex("6E4A2E"),
	BenchCollides = true,
	MarcelWait = 4,
	LingerStuds = 80,
	LingerSeconds = 600,
	LingerFade = 0.8,
	BenchSnow = 0.85,
	MarcelSnow = 0.3, -- 3e passe : plaques fines (épaules, genoux), plus de bloc jusqu'à la bouche
	MarcelSnowLeft = 0.15,
	SnowColor = Color3.fromHex("F4F8FF"),
	SnowfallRate = 70,
	WindRate = 220,
	Beard = {
		-- 2e passe du 17/12 : grise au plan 1, blanche dès le plan 3 ; plus grande pour se voir.
		from = Color3.fromHex("8C8A88"),
		mid = Color3.fromHex("C4C2BE"),
		to = Color3.fromHex("DEDBD3"),
		down = 0.33,
		forward = 0.4,
		tufts = {
			{ side = 0, down = 0.36, size = Vector3.new(0.42, 0.4, 0.26), tilt = 0, shade = 0.96 }, -- menton
			{ side = 0, down = 0.46, size = Vector3.new(0.34, 0.3, 0.2), tilt = 0, shade = 1 }, -- pointe
			{ side = 0.17, down = 0.33, size = Vector3.new(0.3, 0.36, 0.2), tilt = 24, shade = 0.9 }, -- mâchoire
			{ side = 0.28, down = 0.22, size = Vector3.new(0.2, 0.46, 0.12), tilt = 16, shade = 0.88 }, -- joues
		},
	},
	Face = {
		surface = 0.5,
		eye = 0.12,
		eyeColor = Color3.fromHex("2A2320"),
		eyeSide = 0.17,
		eyeUp = 0.06,
		brow = Vector3.new(0.3, 0.08, 0.06),
		browUp = 0.17,
		browTilt = 16,
		moustache = Vector3.new(0.32, 0.12, 0.12),
		moustacheDown = 0.15,
		moustacheSide = 0.1,
		moustacheTilt = 16,
	},
	MoonLight = 2.4,
	HairColor = Color3.fromHex("C8C8C8"),
	NightLight = {
		ambient = Color3.fromRGB(70, 82, 110),
		outdoor = Color3.fromRGB(95, 110, 145),
		exposure = 0.5,
	},
	ArmAimHeight = 2.3,
	ShoulderSnowWidth = 0.45,
	ShoulderSnowBack = 0.1,
	GameMusicFade = 4.5,
	LapseDays = 3,
	ReducedLapseDays = 2,
	NightHours = { dusk = -2, deep = 1.5, dawn = 6 },
	DawnSeconds = 3.25,
	DarkGrade = {
		brightness = -0.1, -- 4e passe : au plus un fondu léger
		contrast = 0.08,
		saturation = -0.45,
		tint = Color3.fromRGB(170, 190, 230),
	},
	Skiers = { count = 4, nearZ = 26, farZ = 44, halfWidth = 40, speed = 30 },
	WalkDistance = 11,
	HeadDown = -28,
	HeadUp = 4,
	HeadAway = -35,
	ArmRest = 28,
	ArmOut = 82,
	KeyHop = 1.5,
	KeyScale = 0.75,
	KeyGlow = Color3.fromHex("FFD27A"),
	Music = { id = "rbxassetid://93419072856033", volume = 0.5, fadeOut = 2.5, skipFade = 0.8 },
	Bed = { id = "rbxassetid://119867182906529", volume = 0.5 },
	Theme = { id = "rbxassetid://118246273829609", from = 0.4, volume = 0.16, fadeIn = 2, settle = 10, seconds = 900 },
	Sounds = sounds(BEATS),
	Beats = BEATS,
	Sequence = SEQUENCE,
	Build = build,
} :: HandsOnOpeningConfig)

return HandsOnOpening
