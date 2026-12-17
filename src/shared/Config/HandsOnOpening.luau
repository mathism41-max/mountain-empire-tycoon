--!strict
-- HandsOnOpening (Config) : cinématique d'ouverture du nouveau début (« Marcel sur son banc », ≈ 21 s, sans paroles, passable) : plans de caméra (séquence lue par Utilities/ShotRules), instants des accessoires, place du banc, neige, barbe, horloge accélérée, musique et sons. Propriétaire : lead-luau-developer.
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
-- Plans (version avec le plan du ciel ; sans lui : SkyShot = false, plans 1 et 3 allongés) :
--   1  0 -> 7 s     Marcel sur son banc, plan serré fixe, très légère poussée ; le temps défile (jour, nuit, jour).
--   2  7 -> 10 s    la station vue du ciel, descente lente, la nuit tombe (facultatif, peu coûteux : caméra seule).
--   3  10 -> 12 s   le vent seul, même cadre que le 1, presque noir ; Marcel sous une épaisse couche de neige.
--   4a 12 -> 13,75  retour au présent : plan large, la copie de l'avatar arrive dans la neige.
--   4b 13,75 -> 15  sur le visage de Marcel qui relève la tête (la neige tombe de ses épaules).
--   5  15 -> 18 s   gros plan : il tend la clé d'un geste grincheux (tête détournée).
--   6  18 -> 21 s   la clé brille, saute dans la main ; la caméra glisse dans le dos du joueur (caméra de jeu).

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
	LapseFrom: number, -- le temps commence à défiler (horloge accélérée)
	LapseTo: number, -- fin du défilement (jour)
	SkyFrom: number, -- plan du ciel (= LapseTo) ; sans plan du ciel : = NightFrom
	NightFrom: number, -- le vent seul, presque noir
	PresentAt: number, -- retour au présent, vitesse normale
	CrowdFrom: number, -- les skieurs commencent à disparaître
	CrowdTo: number, -- plus aucun skieur
	BeardTo: number, -- barbe blanche (grise à mi-chemin)
	SnowThick: number, -- neige épaisse sur Marcel et le banc
	MusicFadeFrom: number, -- la musique ralentit et s'éteint avec les lumières
	MusicOffAt: number, -- plus que le vent
	WalkFrom: number, -- la copie de l'avatar part
	WalkTo: number, -- elle s'arrête à la place du vrai personnage
	HeadUpFrom: number, -- Marcel relève la tête (la neige tombe de ses épaules)
	HeadUpTo: number,
	HeadAwayFrom: number, -- il détourne la tête (grincheux)
	ArmFrom: number, -- il tend la clé d'un coup sec
	ArmTo: number,
	MusicBackAt: number, -- la musique revient, plus lumineuse (2e passage)
	GlowFrom: number, -- la clé commence à briller (il regarde de nouveau le joueur)
	KeyJumpFrom: number, -- la clé saute
	KeyJumpTo: number, -- elle est dans la main (aucun son : la musique porte le moment)
	End: number,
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
	-- Barbe (petite ellipsoïde locale, aucun asset) : couleur au départ, à mi-chemin (gris), à la fin (blanc) ; place
	-- sous le centre de la tête (part de sa hauteur) et devant (part de sa profondeur).
	Beard: { from: Color3, mid: Color3, to: Color3, size: Vector3, down: number, forward: number },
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
		moustache: Vector3,
		moustacheDown: number,
	},
	HairColor: Color3, -- cheveux de Marcel dans la scène (gris-blanc ; texture de l'accessoire retirée)
	MoonLight: number, -- éclat de la lumière froide sur Marcel au plus noir (plan 3)
	-- Nuit lisible (plans 1 à 3) : ambiances et exposition locales visées au plus noir (rendues à la fin).
	NightLight: { ambient: Color3, outdoor: Color3, exposure: number },
	ArmAimHeight: number, -- hauteur (studs au-dessus des pieds du joueur) visée par le bras tendu de Marcel
	ShoulderSnowWidth: number, -- plaque de neige sur chaque épaule (studs), au bord extérieur du torse
	ShoulderSnowBack: number, -- décalage vers le dos (studs) : rien devant le visage
	-- Sortie du son : fondu de Sad To Hopeful si la scène est passée avant la clé, vent seul, retour de la musique du jeu.
	Exit: { skipMusicFade: number, windAlone: number, gameMusicFade: number },
	-- Horloge : heures défilées pendant le plan 1 (48 = jour, nuit, jour, nuit, jour), accélération progressive ;
	-- « réduire les mouvements » : ReducedLapseHours (un seul tour, plus doux).
	LapseHours: number,
	ReducedLapseHours: number,
	SkyClock: { from: number, to: number }, -- plan du ciel : la nuit tombe
	NightClock: number, -- plan 3
	DarkGrade: Grade,
	SkyDark: number, -- part de DarkGrade à la fin du plan du ciel (les lumières s'éteignent)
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
	KeyScale: number, -- taille de la clé dorée (HandsOn/GoldenKey : ≈ 1,7 stud à 1)
	-- Musique « Sad To Hopeful » (bibliothèque Roblox, gratuite) : volume avant le réglage « Musique » du joueur,
	-- vitesse au plus lent (elle ralentit en s'éteignant), départ du 2e passage dans le morceau (s, borné à la durée
	-- du morceau moins 6 s), renfort de volume du 2e passage, fondu de fin.
	-- `enabled = false` (créateur, 18/12 : Sad To Hopeful abandonnée, une musique sur mesure viendra) : aucune musique
	-- dans la scène, seulement le vent et les pas ; la musique du jeu reste coupée pendant la scène et revient en fondu
	-- après. Brancher la future piste = mettre son id et `enabled = true`.
	Music: {
		enabled: boolean,
		id: string,
		volume: number,
		fadeIn: number,
		slowSpeed: number,
		secondFrom: number,
		brightBoost: number,
		backRamp: number,
		fadeOut: number,
	},
	-- Vent (son existant de « L'héritage », Config/HeritageCinematic.FoleySounds.Wind) : volume au plus fort.
	Wind: { id: string, volume: number },
	-- Tintement très doux quand la clé touche la main du joueur (volume avant le réglage « Effets » ; id vide = rien).
	KeyTouch: { id: string, volume: number },
	Beats: Beats,
	Sequence: Sequence,
	-- Construit les instants et la séquence avec ou sans le plan du ciel (tests : les deux versions sont contrôlées).
	Build: (sky: boolean) -> (Beats, Sequence),
}

-- ===== Instants =====

local function beats(sky: boolean): Beats
	-- Sans le plan du ciel : le plan 1 s'allonge jusqu'à 8,5 s et le plan 3 commence à 8,5 s.
	local lapseTo = if sky then 7.0 else 8.0
	local nightFrom = if sky then 10.0 else 8.5
	return {
		LapseFrom = 1.5,
		LapseTo = lapseTo,
		SkyFrom = if sky then 7.0 else nightFrom,
		NightFrom = nightFrom,
		PresentAt = 12.0,
		CrowdFrom = 2.0,
		CrowdTo = 5.5,
		BeardTo = lapseTo,
		SnowThick = nightFrom + 0.75,
		MusicFadeFrom = lapseTo - 0.5,
		MusicOffAt = nightFrom,
		WalkFrom = 12.0,
		WalkTo = 13.75,
		HeadUpFrom = 14.0,
		HeadUpTo = 14.6,
		HeadAwayFrom = 15.25,
		ArmFrom = 15.5,
		ArmTo = 15.85,
		MusicBackAt = 14.0, -- avec la tête qui se relève (plan 4b), fondu de Music.backRamp s
		GlowFrom = 17.25,
		KeyJumpFrom = 18.5,
		KeyJumpTo = 19.1,
		End = 21.0,
	}
end

-- ===== Plans =====

-- Plan 1 / 3 : cadre serré devant Marcel, la station derrière lui. Poussée très légère (≈ 1,5 stud en 7 s).
local BENCH_FAR = at("Bench", 1.4, 4.6, -9.5)
local BENCH_NEAR = at("Bench", 1.1, 4.4, -8.0)
local BENCH_LOOK = at("Bench", 0, 4.0, 0)

local function sequence(sky: boolean, b: Beats): Sequence
	local shots: { ShotRules.Shot } = {}
	table.insert(shots, {
		name = "1 Marcel sur son banc",
		start = 0,
		cut = false,
		restAt = 1.0,
		moves = {
			line(0, b.SkyFrom, DERIVE, { BENCH_FAR, BENCH_NEAR }, { BENCH_LOOK }, { fov = ramp(48, 46) }),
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
			line(b.PresentAt, b.WalkTo, DERIVE, { at("Meet", 15, 6, 1), at("Meet", 13.5, 5.5, -0.5) }, {
				at("Meet", -2.5, 3, -1),
				at("Meet", -2.5, 3, -1.5),
			}, { fov = ramp(58) }),
		},
	})
	table.insert(shots, {
		name = "4b Marcel releve la tete",
		start = b.WalkTo,
		cut = true,
		restAt = b.HeadUpTo,
		reducedFade = 0.3,
		moves = {
			line(b.WalkTo, 15.0, DERIVE, { at("Bench", 1.3, 4.7, -4.6), at("Bench", 1.1, 4.6, -4.1) }, {
				at("Bench", 0, 4.4, 0),
			}, { fov = ramp(40) }),
		},
	})
	table.insert(shots, {
		name = "5 La cle tendue",
		start = 15.0,
		cut = true,
		restAt = 16.25,
		reducedFade = 0.3,
		moves = {
			-- 2e passe du 17/12 (« caméra dans son bras ») : devant lui, côté de sa main droite, à ≈ 5 studs de son
			-- visage et ≈ 3 de la main : la main et la clé au premier tiers, le visage entier de trois quarts derrière ;
			-- l'axe caméra-visage passe ≈ 1 stud à côté du bras tendu (vers le joueur, -Z du banc).
			-- 4e passe : ≈ 50° sur le côté (au lieu de ≈ 34°) pour voir le bras de profil, la clé et le visage entier.
			line(15.0, 18.0, DERIVE, { at("Bench", 3.9, 4.2, -3.0), at("Bench", 3.7, 4.15, -2.8) }, {
				at("Bench", 0.5, 3.8, -1.1),
				at("Bench", 0.5, 3.85, -1.2),
			}, { fov = ramp(46, 44) }),
		},
	})
	table.insert(shots, {
		name = "6 La cle dans la main",
		start = 18.0,
		cut = true,
		restAt = 21.0,
		reducedFade = 0.3,
		moves = {
			-- Le vol de la clé vu de côté (milieu du saut), puis glissé dans le dos du joueur.
			-- 2e passe : plus loin (≈ 4 studs) et à hauteur du saut (cloche basse, KeyHop) : la clé dorée se lit en vol.
			line(18.0, 20.75, GLISSE, { at("Bench", 4.5, 4.8, -4.6), at("Meet", 2.5, 5.5, 4), GAME_CAMERA }, {
				at("Bench", 0.3, 4.4, -4.6),
				GAME_FOCUS,
			}, { fov = ramp(50, 70) }),
			line(20.75, 21.0, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
		},
	})
	-- Instants nommés pour la scène (copie de Beats ; ShotRules ne lit que les nombres).
	local named: { [string]: number } = {}
	for key, value in b :: any do
		named[key] = value
	end
	-- Pas dans la neige (son « Place » : toc feutré dans la neige) pendant la marche.
	local cues: { ShotRules.Cue } = {}
	local step = b.WalkFrom + 0.2
	while step < b.WalkTo - 0.1 do
		table.insert(cues, { at = step, sound = "SnowStep" })
		step += 0.45
	end
	table.insert(cues, { at = b.HeadUpFrom + 0.1, sound = "SnowStep" }) -- la neige tombe de ses épaules
	-- Créateur (17/12) : ni grincement du banc, ni son à la clé : la musique porte le moment.
	return {
		id = "HandsOnOpening",
		seenId = "Arrival", -- identifiant « déjà vu » du premier lancement, inchangé
		duration = b.End,
		shots = shots,
		slows = {},
		flashes = {},
		gusts = {},
		texts = {},
		letterbox = {
			{ at = 0, value = 0.1 },
			{ at = b.End, value = 0, glide = true },
		},
		cues = cues,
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
		to = Color3.fromHex("F4F4F0"),
		size = Vector3.new(0.72, 0.52, 0.34),
		down = 0.33,
		forward = 0.4,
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
		moustache = Vector3.new(0.55, 0.16, 0.14),
		moustacheDown = 0.14,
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
	Exit = { skipMusicFade = 1.5, windAlone = 6, gameMusicFade = 4.5 },
	LapseHours = 48,
	ReducedLapseHours = 24,
	SkyClock = { from = 19, to = 23 },
	NightClock = 0.5,
	DarkGrade = {
		brightness = -0.1, -- 4e passe : au plus un fondu léger
		contrast = 0.08,
		saturation = -0.45,
		tint = Color3.fromRGB(170, 190, 230),
	},
	SkyDark = 0.6,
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
	Music = {
		enabled = false, -- aucune musique pour l'instant (piste sur mesure à venir)
		id = "rbxassetid://79524851366053", -- ancienne piste « Sad To Hopeful », abandonnée (enabled = false)
		volume = 0.5,
		fadeIn = 0.5,
		slowSpeed = 1, -- 2e passe du 17/12 : la hauteur ne change jamais, elle « ralentit » par le volume seulement
		secondFrom = 52, -- À RÉGLER À L'OREILLE : morceau de 81 s, du triste à l'espoir ; entrée du 2e passage
		brightBoost = 1.3,
		backRamp = 2.0, -- fondu d'entrée du 2e passage, dès que Marcel relève la tête
		fadeOut = 3.5, -- fondu de fin, commencé quand la clé touche la main (continue après la scène)
	},
	Wind = { id = "rbxassetid://9113286969", volume = 0.4 },
	-- Le plus doux des sons métalliques du projet : la petite pièce (UI/FeedbackSounds.Coin, « très discret », ≤ 0,2 s).
	KeyTouch = { id = "rbxassetid://9113849011", volume = 0.2 },
	Beats = BEATS,
	Sequence = SEQUENCE,
	Build = build,
} :: HandsOnOpeningConfig)

return HandsOnOpening
