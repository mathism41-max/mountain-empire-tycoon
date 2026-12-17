--!strict
-- CinematicShots : planches des cinématiques v2 (ouverture de 21 s et sa version courte de 10 s, avec musique ; carnet d'Émile de 8 s et sa version courte de 3,5 s) en données lues par Utilities/ShotRules. Propriétaire : lead-luau-developer.
--
-- Source : ouverture refaite selon le plan en 7 temps validé par le créateur après son 1er test PS5 (2026-12-07 :
-- l'ancienne de 8 s était bien trop rapide) ; carnet : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 (§2.1 à §2.3),
-- DEC-043, DEC-049.
-- Repères (ShotRules) : sujets en STUDS (x à droite, y en haut, z DERRIÈRE le sujet ; position = ses pieds au sol),
-- "Valley" en MÈTRES (y = studs au-dessus du sol), "GameCamera" / "GameFocus" = caméra de jeu de fin.
-- Sujets fournis par les scènes client (client/Cinematic/OpeningScene, NotebookScene) :
--   Emile (devant le rideau de la gare historique, face au rideau), Seat (pince du siège du vrai vestige du vieux
--   télésiège, sur le câble, face au bas de la ligne), Summit (sommet du massif), Meet (pieds du vrai personnage, face
--   à la 1re plaque : la copie de l'avatar y arrive, Marcel l'attend devant), Build (1re plaque, face à la place de la
--   cabane de location Rental_A), Pad (1re plaque, face à l'aval), Rental (devant la cabane de location, face à
--   l'aval), Land (point regardé par la caméra de jeu, face à la 1re plaque) ;
--   carnet : Marcel (à côté de l'avatar, face à lui), Book (pupitre du carnet ouvert), Front (centre du front de neige).
-- Toutes les coupes sont sur la grille de 0,25 s ; « beats » = instants des accessoires (scènes client).
-- Contrôles : tests/unit/CinematicV2.spec (ShotRules.Check : grille, 2 coupes par seconde au plus, un seul flash
-- coloré ≤ 60 %, rafales ≤ 70 %, ralentis 25-100 % sans chevauchement, une ligne de texte à la fois).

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

local function valley(xMeters: number, zMeters: number, above: number): Point
	return { anchor = "Valley", x = xMeters, y = above, z = zMeters }
end

local GAME_CAMERA = at("GameCamera", 0, 0, 0)
local GAME_FOCUS = at("GameFocus", 0, 0, 0)

local COUP: Curve = { name = "Coup" }
local GLISSE: Curve = { name = "Glisse" }
local DERIVE: Curve = { name = "Derive" }
local FIXE: Curve = { name = "Fixe" }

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

-- Couleurs des flashs (jamais blanc, ShotRules.Check) : Lueur d'Émile (charte UI « Glow ») et bleu glacier.
local GLOW_BLUE = Color3.fromHex("6FD0FF")
local GLACIER_BLUE = Color3.fromHex("8FD3FF")

-- ===== Ouverture (21 s) : plan validé par le créateur après son 1er test PS5 (2026-12-07) =====
-- Ambiance émouvante (piano), puis la musique accélère pour montrer le jeu (montage du plan 6). Le plan 1 (Émile
-- ferme), le plan 3 (la Lueur) et la fin (raccord exact sur la caméra de jeu) sont partagés avec la version courte.

-- Plan 1 « La fermeture » (0 -> 3 s) : de dos, derrière Émile (écharpe rouge) qui baisse le rideau de sa gare dans la
-- tempête ; poussée lente, choc du rideau au sol (secousse légère, retirée en mouvements réduits). Cadrage serré
-- (retour du Studio Director en Play, 2026-12-07 : de loin on ne voyait qu'une façade noire) : Émile de dos à
-- mi-corps, éclairé par la lanterne de la gare (OpeningScene), ses bras et le rideau qui descend dans l'image.
local function closingShot(): ShotRules.Shot
	return {
		name = "1 La fermeture",
		start = 0,
		cut = false,
		restAt = 1.25,
		moves = {
			line(0, 2.5, GLISSE, { at("Emile", 1.6, 4.4, 10.5), at("Emile", 0.9, 3.9, 7) }, {
				at("Emile", 0, 5.2, -3.5),
				at("Emile", 0, 4.6, -3.5),
			}, { roll = ramp(2, 1) }),
			line(2.5, 3.0, FIXE, { at("Emile", 0.9, 3.9, 7) }, { at("Emile", 0, 4.6, -3.5) }, { roll = ramp(1) }),
		},
		shakes = { { at = 2.2, duration = 0.15, amplitude = 0.25 } },
	}
end

-- Plan « La Lueur » (2 s à partir de `s`) : vue lointaine du sommet, orbite lente, les deux vieux lampadaires
-- s'éteignent, flash bleu UNIQUE (jamais blanc) quand la Lueur s'allume, poussée d'angle 50 -> 40.
local function glowShot(name: string, s: number): ShotRules.Shot
	return {
		name = name,
		start = s,
		cut = true,
		restAt = s + 1.25,
		reducedFade = 0.4,
		moves = {
			{
				from = s,
				to = s + 1,
				curve = DERIVE,
				kind = "Orbit",
				center = at("Summit", 0, 0, 0),
				startPoint = valley(0, 480, 200),
				sweep = -5,
				fov = ramp(50),
			},
			line(s + 1, s + 1.4, COUP, {}, {}, { continues = true, fov = ramp(50, 40) }),
			line(s + 1.4, s + 2, FIXE, {}, {}, { continues = true, fov = ramp(40) }),
		},
	}
end

-- Plan « La lettre » (`d` s à partir de `s`) : de profil, l'avatar du joueur (copie locale) arrive dans la neige,
-- Marcel lui tend la lettre d'Émile. Sujet « Meet » : pieds du VRAI personnage, face à la 1re plaque.
local function letterShot(s: number, d: number): ShotRules.Shot
	return {
		name = "5 La lettre",
		start = s,
		cut = true,
		restAt = s + d * 0.6,
		reducedFade = 0.3,
		moves = {
			line(s, s + d, GLISSE, { at("Meet", 11, 5, 4), at("Meet", 8.5, 4.5, -1) }, {
				at("Meet", 0.3, 3.2, 2),
				at("Meet", 0.5, 3.4, -2.5),
			}),
		},
	}
end

local OPENING: Sequence = {
	id = "Opening",
	seenId = "Arrival", -- identifiant « déjà vu » inchangé (§1.6)
	duration = 21,
	shots = {
		closingShot(),
		-- 2 Les pistes endormies (3 -> 6 s) : le siège du VRAI vestige du vieux télésiège (x ≈ -125 m) se balance à son
		-- câble dans la neige qui tombe ; dérive lente de côté.
		{
			name = "2 Les pistes endormies",
			start = 3.0,
			cut = true,
			restAt = 4.25,
			reducedFade = 0.4,
			moves = {
				line(3.0, 6.0, DERIVE, { at("Seat", 16, -4, 16), at("Seat", 12, -5, 7) }, {
					at("Seat", 0, -5, 0),
					at("Seat", 0, -5.5, -3),
				}),
			},
		},
		-- 3 La Lueur (6 -> 8 s), puis rafale qui monte et s'ouvre sur le jour.
		glowShot("3 La Lueur", 6.0),
		-- 4 La vallée au matin (8 -> 11 s) : survol lent, haut dans la vallée, regard vers le front de neige au soleil.
		{
			name = "4 La vallee au matin",
			start = 8.0,
			cut = true,
			restAt = 9.25,
			reducedFade = 0.4,
			moves = {
				line(8.0, 11.0, DERIVE, { valley(-70, 170, 190), valley(-15, 178, 195) }, {
					valley(-30, -40, 0),
					valley(5, -50, 0),
				}, { fov = ramp(62) }),
			},
		},
		-- 5 La lettre (11 -> 14 s).
		letterShot(11.0, 3.0),
		-- 6 Montage (14 -> 18 s), calé sur la musique qui accélère. 6a Construis ! : par-dessus la plaque, qui
		-- s'enfonce, la cabane de location sort de la neige au fond (sujet « Build » : plaque, face à la cabane).
		{
			name = "6a Construis",
			start = 14.0,
			cut = true,
			restAt = 14.75,
			moves = {
				line(14.0, 15.0, { name = "Coup", share = 0.7, at = 0.4 }, {
					at("Build", 3.5, 4, 15),
					at("Build", 2.5, 4.5, 9),
				}, { at("Build", 0, 3, -35), at("Build", 0, 5, -45) }, { roll = ramp(5) }),
			},
		},
		-- 6b Accueille ! : trois skieurs arrivent en glissant devant la cabane.
		{
			name = "6b Accueille",
			start = 15.0,
			cut = true,
			restAt = 15.6,
			moves = {
				line(15.0, 15.75, DERIVE, { at("Rental", -14, 3.5, -22), at("Rental", -12, 3.5, -21) }, {
					at("Rental", 4, 3, -8),
				}, { roll = ramp(-5) }),
			},
		},
		-- 6c Encaisse ! : des pièces filent du guichet vers la caméra.
		{
			name = "6c Encaisse",
			start = 15.75,
			cut = true,
			restAt = 16.25,
			moves = {
				line(15.75, 16.5, COUP, { at("Rental", 3, 4.5, -17), at("Rental", 2.5, 4.5, -14.5) }, {
					at("Rental", 0, 4, -4),
				}, { roll = ramp(4) }),
			},
		},
		-- 6d Le télésiège repart : le vieux siège se remet à monter le long du câble (la neige tombe du siège).
		{
			name = "6d Le telesiege repart",
			start = 16.5,
			cut = true,
			restAt = 17.25,
			moves = {
				line(16.5, 18.0, GLISSE, { at("Seat", 14, -7, -12), at("Seat", 11, -6, -3) }, {
					at("Seat", 0, -4, 0),
					at("Seat", 0, -4, 9),
				}),
			},
		},
		-- 7a La vallée animée (18 -> 19,25 s) : vue de loin, depuis le bas du front de neige.
		{
			name = "7a La vallee animee",
			start = 18.0,
			cut = true,
			restAt = 18.5,
			reducedFade = 0.3,
			moves = {
				line(18.0, 19.25, DERIVE, { valley(-50, -150, 90), valley(-42, -142, 82) }, {
					valley(-5, -40, 10),
					valley(0, -45, 8),
				}),
			},
		},
		-- 7b À toi (19,25 -> 21 s) : la caméra redescend sur le personnage et se pose EXACTEMENT sur la caméra de jeu
		-- (regard vers la 1re plaque) ; main rendue sans coupure.
		{
			name = "7b A toi",
			start = 19.25,
			cut = false,
			restAt = 21.0,
			reducedFade = 0.4,
			moves = {
				line(
					19.25,
					20.75,
					GLISSE,
					{ at("Land", 0, 40, 50), GAME_CAMERA },
					{ GAME_FOCUS },
					{ continues = true }
				),
				line(20.75, 21.0, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
			},
		},
	},
	slows = {
		{ from = 7.0, to = 7.4, rate = 0.5 }, -- pulsation de la Lueur
		{ from = 12.5, to = 12.9, rate = 0.5 }, -- la lettre se déplie
	},
	flashes = { { at = 7.0, color = GLOW_BLUE, alpha = 0.6 } },
	gusts = {
		{ from = 7.65, peak = 8.0, to = 8.15, alpha = 0.7, rise = true }, -- monte et s'ouvre sur le jour
		{ from = 19.0, peak = 19.25, to = 19.45, alpha = 0.5 }, -- retour au présent (accessoires « demain » retirés)
	},
	texts = {
		{ id = "Line1", key = "Line1", style = "Words", slot = "Low", at = 0.25, out = 2.75 },
		{ id = "Line2", key = "Line2", style = "Words", slot = "Low", at = 3.25, out = 5.75 },
		{ id = "Line3", key = "Line3", style = "Words", slot = "Low", at = 8.5, out = 10.75 },
		{ id = "Line4", key = "Line4", style = "Words", slot = "Low", at = 11.5, out = 13.75 },
		{ id = "WordBuild", key = "WordBuild", style = "Bounce", slot = "High", at = 14.05, out = 15.0, cutOut = true },
		{
			id = "WordWelcome",
			key = "WordWelcome",
			style = "Bounce",
			slot = "High",
			at = 15.05,
			out = 15.75,
			cutOut = true,
		},
		{ id = "WordCash", key = "WordCash", style = "Bounce", slot = "High", at = 15.8, out = 16.5, cutOut = true },
		{ id = "Logo", key = "Title", style = "Bounce", slot = "Logo", at = 18.5, out = 20.5 },
	},
	letterbox = {
		{ at = 0, value = 0.12 },
		{ at = 8.0, value = 0.06 },
		{ at = 19.25, value = 0.06 },
		{ at = 21.0, value = 0, glide = true },
	},
	cues = {
		{ at = 2.2, sound = "Clang" },
		{ at = 7.0, sound = "Glow" },
		{ at = 14.2, sound = "Ding" },
		{ at = 14.95, sound = "Pouf" },
		{ at = 16.1, sound = "Cling" },
		{ at = 16.6, sound = "Pouf" },
		{ at = 19.75, sound = "Lantern" },
	},
	beats = {
		CurtainFrom = 0.9, -- le rideau commence à descendre
		CurtainHit = 2.2, -- il frappe le sol
		StormEnd = 3.0, -- fin de la tempête (neige qui tombe ensuite)
		ChairFrom = 3.0, -- le siège du vieux télésiège se balance
		LampOff1 = 6.4,
		LampOff2 = 6.7,
		GlowOn = 7.0,
		GlowBreathEnd = 7.6,
		NightEnd = 8.0, -- couleurs normales, matin
		MorningEnd = 11.0, -- fin de la teinte du matin
		MeetFrom = 11.0, -- la copie de l'avatar arrive, Marcel l'attend
		WalkTo = 12.25,
		LetterFrom = 12.4,
		LetterTo = 13.0,
		MeetEnd = 14.0, -- Marcel, la lettre et la copie retirés ; vrai personnage rendu
		FutureFrom = 14.0, -- couleurs chaudes, accessoires « demain »
		PlateFrom = 14.2,
		PlateTo = 14.5,
		CabinFrom = 14.4,
		CabinTo = 14.95,
		SkiersFrom = 15.0,
		SkiersTo = 15.6,
		CoinFrom = 15.85,
		CoinTo = 16.4,
		LiftFrom = 16.6,
		LiftTo = 18.0,
		WarmEnd = 18.0, -- fin de la teinte chaude (vue de loin aux couleurs du jeu)
		SlopeFrom = 18.0, -- skieurs sur la pente (vallée animée)
		FutureEnd = 19.25, -- retour au présent : accessoires retirés
		LanternOn = 19.75,
		FootprintsTo = 20.25,
		PlateLabel = 20.5,
	},
}

-- ===== Ouverture courte (10 s, réglage « Cinématiques : courtes ») =====
-- Émile ferme (3 s), la Lueur (2 s), la lettre (2,5 s), retour sur l'avatar avec le titre (2,5 s).
local OPENING_SHORT: Sequence = {
	id = "OpeningShort",
	seenId = "Arrival",
	duration = 10,
	shots = {
		closingShot(),
		glowShot("3 La Lueur", 3.0),
		letterShot(5.0, 2.5),
		{
			name = "7 A toi",
			start = 7.5,
			cut = true,
			restAt = 10.0,
			reducedFade = 0.4,
			moves = {
				line(7.5, 9.75, GLISSE, { at("Land", 0, 40, 50), GAME_CAMERA }, { at("Land", 0, 2, -20), GAME_FOCUS }),
				line(9.75, 10.0, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
			},
		},
	},
	slows = {
		{ from = 4.0, to = 4.4, rate = 0.5 },
		{ from = 6.2, to = 6.6, rate = 0.5 },
	},
	flashes = { { at = 4.0, color = GLOW_BLUE, alpha = 0.6 } },
	gusts = { { from = 4.65, peak = 5.0, to = 5.15, alpha = 0.7, rise = true } },
	texts = {
		{ id = "Line1", key = "Line1", style = "Words", slot = "Low", at = 0.25, out = 2.75 },
		{ id = "Line4", key = "Line4", style = "Words", slot = "Low", at = 5.4, out = 7.25 },
		{ id = "Logo", key = "Title", style = "Bounce", slot = "Logo", at = 7.75, out = 9.6 },
	},
	letterbox = {
		{ at = 0, value = 0.12 },
		{ at = 5.0, value = 0.06 },
		{ at = 7.5, value = 0.06 },
		{ at = 10.0, value = 0, glide = true },
	},
	cues = {
		{ at = 2.2, sound = "Clang" },
		{ at = 4.0, sound = "Glow" },
		{ at = 8.5, sound = "Lantern" },
	},
	beats = {
		CurtainFrom = 0.9,
		CurtainHit = 2.2,
		StormEnd = 3.0,
		LampOff1 = 3.4,
		LampOff2 = 3.7,
		GlowOn = 4.0,
		GlowBreathEnd = 4.6,
		NightEnd = 5.0,
		MeetFrom = 5.0,
		WalkTo = 6.0,
		LetterFrom = 6.1,
		LetterTo = 6.7,
		MeetEnd = 7.5,
		LanternOn = 8.5,
		FootprintsTo = 9.0,
		PlateLabel = 9.25,
	},
}

-- ===== Carnet d'Émile (8 s) : §2.1 et §2.2 =====

local function notebookShots(): { ShotRules.Shot }
	return {
		-- K1 Le cordon : de la caméra de jeu à un plan moyen sur Marcel ; ralenti sur le cordon ; le cadre se redresse.
		{
			name = "K1 Le cordon",
			start = 0,
			cut = false,
			restAt = 0.35,
			moves = {
				line(
					0,
					0.35,
					COUP,
					{ GAME_CAMERA, at("Marcel", 1.5, 4, -8) },
					{ GAME_FOCUS, at("Marcel", 0, 3.5, 0) },
					{
						roll = ramp(0, 6),
					}
				),
				line(0.35, 1.0, DERIVE, { at("Marcel", 1.5, 4, -8), at("Marcel", 1.5, 4, -7) }, {
					at("Marcel", 0, 3.5, 0),
				}, { roll = ramp(6) }),
				line(1.0, 1.5, GLISSE, { at("Marcel", 1.5, 4, -7) }, {
					at("Marcel", 0, 3.5, 0),
					at("Marcel", 0, 3, -1.5),
				}, { roll = ramp(6, 0) }),
			},
		},
		-- K2 Les pages : vue de dessus du carnet ouvert ; poussée très lente (l'image se resserre de 5 %).
		{
			name = "K2 Les pages",
			start = 1.5,
			cut = true,
			restAt = 1.5,
			moves = {
				line(1.5, 2.5, FIXE, { at("Book", 0, 7, 0.3) }, { at("Book", 0, 0, 0) }),
				line(2.5, 4.0, DERIVE, { at("Book", 0, 7, 0.3) }, { at("Book", 0, 0, 0) }, { fov = ramp(70, 66.5) }),
			},
		},
		-- K3 Les emplacements : flash bleu glacier sur la coupe, montée en plongée à 45° (200 studs au lieu des 110 du
		-- document : les 8 emplacements de B6 couvrent 245 m de large), orbite de 12°.
		{
			name = "K3 Les emplacements",
			start = 4.0,
			cut = true,
			restAt = 4.45,
			moves = {
				line(4.0, 4.45, COUP, { at("Land", 0, 2, 10), at("Front", 0, 200, 200) }, {
					at("Land", 0, 0, -10),
					at("Front", 0, 0, 0),
				}, { roll = ramp(8, 2) }),
				{
					from = 4.45,
					to = 6.5,
					curve = DERIVE,
					kind = "Orbit",
					center = at("Front", 0, 0, 0),
					startPoint = at("Front", 0, 200, 200),
					sweep = 12,
					roll = ramp(2, 0),
				},
			},
		},
		-- K4 Le titre : retour exact sur la caméra de jeu (Glisse), puis immobile.
		{
			name = "K4 Le titre",
			start = 6.5,
			cut = false,
			restAt = 8.0,
			reducedFade = 0.4,
			moves = {
				line(6.5, 7.6, GLISSE, { GAME_CAMERA }, { GAME_FOCUS }, { continues = true }),
				line(7.6, 8.0, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
			},
		},
	}
end

local NOTEBOOK: Sequence = {
	id = "Notebook",
	duration = 8,
	shots = notebookShots(),
	slows = { { from = 0.4, to = 0.9, rate = 0.3 } }, -- cordon
	flashes = { { at = 4.0, color = GLACIER_BLUE, alpha = 0.6 } },
	gusts = {},
	texts = {
		{ id = "Title", key = "Title", style = "Words", slot = "High", at = 6.6, out = 7.85 },
		{ id = "BuildHint", key = "BuildHint", style = "Bounce", slot = "Hint", at = 7.5, out = 8.0, cutOut = true },
	},
	letterbox = {
		{ at = 0, value = 0.06 },
		{ at = 6.5, value = 0.06 },
		{ at = 8.0, value = 0, glide = true },
	},
	cues = {
		{ at = 2.5, sound = "Ting" },
		{ at = 3.0, sound = "Ting" },
		{ at = 3.5, sound = "Ting" },
		{ at = 4.5, sound = "Ting" },
		{ at = 5.0, sound = "Ting" },
		{ at = 5.5, sound = "Ting" },
		{ at = 7.5, sound = "Fanfare" },
	},
	beats = {
		CordFrom = 0.4,
		CordTo = 0.9,
		OpenFrom = 1.0, -- Marcel ouvre le carnet vers la caméra
		PagesFrom = 1.5, -- 6 pages tournées en stop motion (une toutes les 2 images)
		PagesTo = 2.5,
		PageText = 2.6, -- « Chaque bâtiment a plusieurs places. À toi de choisir ! » (Mots 12, sur la page)
		Circle1 = 2.5,
		Circle2 = 3.0,
		Circle3 = 3.5,
		ValleyFrom = 4.0, -- coupe vers la vraie vallée : Marcel et le carnet retirés
		Group1 = 4.5,
		Group2 = 5.0,
		Group3 = 5.5,
		Pulse = 6.0,
	},
}

-- Version courte (réglage « courtes », §2.3) : K3 raccourci à 2 s (montée 0,4 s + 3 groupes), puis K4 (1,5 s).
local NOTEBOOK_SHORT: Sequence = {
	id = "NotebookShort",
	duration = 3.5,
	shots = {
		{
			name = "K3 court",
			start = 0,
			cut = false,
			restAt = 0.4,
			moves = {
				line(0, 0.4, COUP, { GAME_CAMERA, at("Front", 0, 200, 200) }, { GAME_FOCUS, at("Front", 0, 0, 0) }, {
					roll = ramp(0, 2),
				}),
				{
					from = 0.4,
					to = 2.0,
					curve = DERIVE,
					kind = "Orbit",
					center = at("Front", 0, 0, 0),
					startPoint = at("Front", 0, 200, 200),
					sweep = 10,
					roll = ramp(2, 0),
				},
			},
		},
		{
			name = "K4 court",
			start = 2.0,
			cut = false,
			restAt = 3.5,
			reducedFade = 0.4,
			moves = {
				line(2.0, 3.1, GLISSE, { GAME_CAMERA }, { GAME_FOCUS }, { continues = true }),
				line(3.1, 3.5, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
			},
		},
	},
	slows = {},
	flashes = {},
	gusts = {},
	texts = {
		{ id = "Title", key = "Title", style = "Words", slot = "High", at = 2.1, out = 3.35 },
		{ id = "BuildHint", key = "BuildHint", style = "Bounce", slot = "Hint", at = 3.0, out = 3.5, cutOut = true },
	},
	letterbox = {
		{ at = 0, value = 0.06 },
		{ at = 2.0, value = 0.06 },
		{ at = 3.5, value = 0, glide = true },
	},
	cues = {
		{ at = 0.5, sound = "Ting" },
		{ at = 1.0, sound = "Ting" },
		{ at = 1.5, sound = "Ting" },
		{ at = 3.0, sound = "Fanfare" },
	},
	beats = {
		ValleyFrom = 0,
		Group1 = 0.5,
		Group2 = 1.0,
		Group3 = 1.5,
		Pulse = 1.75,
	},
}

-- ===== Grand chalet du sommet : paliers de 8 s (DEC-043 ; GRAND_CHALET v1.1 §2.2 point 4 et §5.1 bloc 10) =====
-- Scène : client/Cinematic/SummitScene. Sujets : Cairn (pierre d'Émile, face à la vallée en contrebas), Sites (milieu
-- des emplacements Summit_A et Summit_B, face à la vallée), Chalet (centre de l'emprise du chalet, face à sa façade).
-- Version simple du Lead (aucun texte : un titre éventuel viendra de la Narrative et de l'ui-ux, clés
-- Strings.Cinematic.Summit) ; le message d'une ligne de la découverte est montré APRÈS la cinématique
-- (SummitController). Le serveur refuse achats et trajets du sommet pendant EconomySummit.CinematicLockSeconds.

-- La pierre : derrière la pierre d'Émile (côté montagne), regard par-dessus elle vers la vallée.
local function cairnShot(stop: number): ShotRules.Shot
	return {
		name = "S1 La pierre",
		start = 0,
		cut = false,
		restAt = math.min(1.0, stop),
		moves = {
			line(0, stop, DERIVE, { at("Cairn", 2.5, 4.5, 9), at("Cairn", 1.5, 5, 7) }, { at("Cairn", 0, 2.5, 0) }),
		},
	}
end

-- Les emplacements : de face, au-dessus du vide du cirque, les deux emplacements (300 studs d'écart) dans l'image ;
-- les plaques des fondations s'allument au beat PlatesOn.
local function sitesShot(s: number, stop: number): ShotRules.Shot
	return {
		name = "S3 Les emplacements",
		start = s,
		cut = true,
		restAt = s + 0.75,
		reducedFade = 0.3,
		moves = {
			line(s, stop, GLISSE, { at("Sites", 0, 60, -190), at("Sites", 0, 50, -165) }, { at("Sites", 0, 4, 0) }),
		},
	}
end

-- Retour exact sur la caméra de jeu (Glisse, puis immobile 0,25 s).
local function backShot(s: number, stop: number): ShotRules.Shot
	return {
		name = "S4 Retour",
		start = s,
		cut = false,
		restAt = stop,
		reducedFade = 0.4,
		moves = {
			line(s, stop - 0.25, GLISSE, { GAME_CAMERA }, { GAME_FOCUS }, { continues = true }),
			line(stop - 0.25, stop, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
		},
	}
end

local SUMMIT_DISCOVERY: Sequence = {
	id = "SummitDiscovery",
	duration = 8,
	shots = {
		cairnShot(2.0),
		-- La vallée en contrebas : haut au-dessus de la pierre, balayage de gauche à droite (cible à ≈ 460 studs).
		{
			name = "S2 La vallee",
			start = 2.0,
			cut = true,
			restAt = 3.0,
			reducedFade = 0.4,
			moves = {
				line(2.0, 5.0, DERIVE, { at("Cairn", -12, 30, 6), at("Cairn", 12, 32, 6) }, {
					valley(-70, 330, 0),
					valley(70, 330, 0),
				}, { fov = ramp(60) }),
			},
		},
		sitesShot(5.0, 6.75),
		backShot(6.75, 8.0),
	},
	slows = {},
	flashes = {},
	gusts = {},
	texts = {},
	letterbox = { { at = 0, value = 0.06 }, { at = 6.75, value = 0.06 }, { at = 8.0, value = 0, glide = true } },
	cues = { { at = 0.25, sound = "Glow" }, { at = 5.5, sound = "Ding" } },
	beats = { PlatesOn = 5.5 },
}

local SUMMIT_DISCOVERY_SHORT: Sequence = {
	id = "SummitDiscoveryShort",
	duration = 4,
	shots = { cairnShot(1.5), sitesShot(1.5, 2.75), backShot(2.75, 4.0) },
	slows = {},
	flashes = {},
	gusts = {},
	texts = {},
	letterbox = { { at = 0, value = 0.06 }, { at = 2.75, value = 0.06 }, { at = 4.0, value = 0, glide = true } },
	cues = { { at = 2.0, sound = "Ding" } },
	beats = { PlatesOn = 2.0 },
}

-- Chalet achevé (baie et lumières) : de face et de loin, poussée lente ; orbite autour du chalet éclairé ; retour.
local function chaletShot(stop: number): ShotRules.Shot
	return {
		name = "C1 Le chalet",
		start = 0,
		cut = false,
		restAt = math.min(1.5, stop),
		moves = {
			line(0, stop, DERIVE, { at("Chalet", -40, 14, -110), at("Chalet", -28, 16, -95) }, {
				at("Chalet", 0, 22, 0),
			}, { fov = ramp(60) }),
		},
	}
end

local function orbitShot(s: number, stop: number, sweep: number): ShotRules.Shot
	return {
		name = "C2 Les lumieres",
		start = s,
		cut = true,
		restAt = s + 1,
		reducedFade = 0.4,
		moves = {
			{
				from = s,
				to = stop,
				curve = DERIVE,
				kind = "Orbit",
				center = at("Chalet", 0, 20, 0),
				startPoint = at("Chalet", 60, 30, -75),
				sweep = sweep,
				fov = ramp(62),
			},
		},
	}
end

local SUMMIT_COMPLETE: Sequence = {
	id = "SummitComplete",
	duration = 8,
	shots = { chaletShot(3.0), orbitShot(3.0, 6.25, 30), backShot(6.25, 8.0) },
	slows = {},
	flashes = {},
	gusts = {},
	texts = {},
	letterbox = { { at = 0, value = 0.06 }, { at = 6.25, value = 0.06 }, { at = 8.0, value = 0, glide = true } },
	cues = { { at = 0.25, sound = "Fanfare" }, { at = 3.0, sound = "Lantern" } },
	beats = { LightsOn = 3.0 },
}

local SUMMIT_COMPLETE_SHORT: Sequence = {
	id = "SummitCompleteShort",
	duration = 4,
	shots = { chaletShot(1.5), orbitShot(1.5, 2.75, 15), backShot(2.75, 4.0) },
	slows = {},
	flashes = {},
	gusts = {},
	texts = {},
	letterbox = { { at = 0, value = 0.06 }, { at = 2.75, value = 0.06 }, { at = 4.0, value = 0, glide = true } },
	cues = { { at = 0.25, sound = "Fanfare" } },
	beats = { LightsOn = 1.5 },
}

-- ===== Village de montagne : « Le village se réveille » et « Le village renaît » (8 s ; courtes 4 s) =====
-- Source : docs/narrative/CINEMATIQUES_VILLAGE.md §1.1, §2.1, §5 (narrative-designer). Scène :
-- client/Cinematic/VillageScene. Sujets : Counter (guichet, face aux clients), Last (milieu de la façade du dernier
-- bâtiment acheté, face hors de sa façade), LastTop (même repère, au point regardé : centre du bâtiment, à 80 % de sa
-- hauteur, 26 studs au plus), Quay (caméra d'arrivée sur le quai de la gare choisie, face au train) et QuayLook (voie,
-- devant le centre de la gare). Écarts au document (moteur) : le Coup de R3 recule le long de l'axe du regard (le
-- point de départ « côté rue » dépend du côté de la gare) ; V4 glisse toujours vers la caméra de jeu (la rafale
-- réservée au joueur lointain n'existe pas dans une planche fixe). Accessoires et masquages : VillageScene. Le serveur
-- refuse achats et déplacements du village pendant Config/Village.CinematicLockSeconds.

-- Retour exact sur la caméra de jeu (Glisse jusqu'à stop - 0,25, puis immobile).
local function villageBack(name: string, s: number, stop: number): ShotRules.Shot
	return {
		name = name,
		start = s,
		cut = false,
		restAt = stop,
		reducedFade = 0.4,
		moves = {
			line(s, stop - 0.25, GLISSE, { GAME_CAMERA }, { GAME_FOCUS }, { continues = true }),
			line(stop - 0.25, stop, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
		},
	}
end

-- V3 « Les plaques » : crête est, plongée de trois quarts sur toute la Grand-Rue, orbite lente (la caméra remonte
-- vers la station : angle décroissant).
local function villagePlatesShot(s: number, stop: number, sweep: number): ShotRules.Shot
	return {
		name = "V3 Les plaques",
		start = s,
		cut = s > 0,
		restAt = s + 0.5,
		reducedFade = 0.3,
		moves = {
			line(s, s + 0.5, COUP, { valley(175, -262, 120), valley(165, -250, 110) }, { valley(0, -236, 0) }, {
				roll = ramp(4, 0),
			}),
			{
				from = s + 0.5,
				to = stop,
				curve = DERIVE,
				kind = "Orbit",
				center = valley(0, -236, 0),
				startPoint = valley(165, -250, 110),
				sweep = sweep,
			},
		},
	}
end

local VILLAGE_OPEN: Sequence = {
	id = "VillageOpen",
	duration = 8,
	seenId = "VillageOpen", -- 2026-12-08 : rattrapage au chargement si jamais vue (Cinematics.SeenIds)
	shots = {
		{
			name = "V1 Le 1 000e client",
			start = 0,
			cut = false,
			restAt = 0.4,
			moves = {
				line(0, 0.4, COUP, { at("Counter", -6, 6, -22), at("Counter", -3, 4, -12) }, {
					at("Counter", 0, 4, 0),
				}, { roll = ramp(0, 6) }),
				line(0.4, 1.75, DERIVE, { at("Counter", -3, 4, -12), at("Counter", -3, 4, -11) }, {
					at("Counter", 0, 4, 0),
				}, { roll = ramp(6) }),
			},
		},
		{
			name = "V2 Le train passe",
			start = 1.75,
			cut = true,
			restAt = 2.25,
			moves = {
				line(1.75, 2.25, COUP, { valley(-4, -348, 8), valley(-8, -352, 5) }, { valley(-60, -358, 6) }, {
					roll = ramp(0, 5),
				}),
				line(2.25, 4.25, DERIVE, { valley(-8, -352, 5) }, { valley(-60, -358, 6), valley(40, -358, 6) }, {
					roll = ramp(5, 3),
				}),
			},
		},
		villagePlatesShot(4.25, 6.5, -8),
		villageBack("V4 Retour", 6.5, 8.0),
	},
	slows = {
		{ from = 0.5, to = 0.9, rate = 0.25 }, -- la pièce du 1 000e client
		{ from = 2.75, to = 3.15, rate = 0.3 }, -- le train passe devant le quai
	},
	flashes = {},
	gusts = {
		{ from = 0, peak = 0.1, to = 0.25, alpha = 0.6 },
		{ from = 1.5, peak = 1.75, to = 1.95, alpha = 0.6 },
	},
	texts = {
		{ id = "OpenCount", key = "OpenCount", style = "Bounce", slot = "High", at = 0.9, out = 1.65 },
		{ id = "OpenMarcel", key = "OpenMarcel", style = "Words", slot = "Low", at = 2.0, out = 4.5 },
		{ id = "OpenTitle", key = "OpenTitle", style = "Words", slot = "High", at = 6.6, out = 7.85 },
	},
	letterbox = { { at = 0, value = 0.06 }, { at = 6.5, value = 0.06 }, { at = 8.0, value = 0, glide = true } },
	cues = {
		{ at = 0.9, sound = "Cling" },
		{ at = 1.75, sound = "Whistle" },
		{ at = 1.75, sound = "TrainRun" },
		{ at = 3.15, sound = "Whistle" },
		{ at = 4.75, sound = "Ting" },
		{ at = 5.25, sound = "Ting" },
		{ at = 5.75, sound = "Ting" },
		{ at = 6.5, sound = "Fanfare" },
	},
	beats = {
		Coin = 0.5,
		CoinTo = 1.5,
		TrainFrom = 1.75,
		TrainPass = 2.95, -- la locomotive est devant le quai (milieu du ralenti)
		TrainTo = 6.5, -- copie retirée
		PlatesGate = 4.75,
		PlatesShop = 5.25,
		PlatesStation = 5.75,
		PlatesPulse = 6.0,
	},
}

-- Courte (§5.1) : rafale d'ouverture, V3 de 0 à 2,5 (orbite de 5°), V4 ; ni pièce, ni train, ni réplique (la
-- réplique de Marcel passe sur la ligne du bas au moment calme suivant, VillageScene).
local VILLAGE_OPEN_SHORT: Sequence = {
	id = "VillageOpenShort",
	duration = 4,
	seenId = "VillageOpen",
	shots = { villagePlatesShot(0, 2.5, -5), villageBack("V4 Retour", 2.5, 4.0) },
	slows = {},
	flashes = {},
	gusts = { { from = 0, peak = 0.1, to = 0.25, alpha = 0.6 } },
	texts = { { id = "OpenTitle", key = "OpenTitle", style = "Words", slot = "High", at = 2.6, out = 3.85 } },
	letterbox = { { at = 0, value = 0.06 }, { at = 2.5, value = 0.06 }, { at = 4.0, value = 0, glide = true } },
	cues = {
		{ at = 0.75, sound = "Ting" },
		{ at = 1.25, sound = "Ting" },
		{ at = 1.75, sound = "Ting" },
		{ at = 2.5, sound = "Fanfare" },
	},
	beats = { PlatesGate = 0.75, PlatesShop = 1.25, PlatesStation = 1.75, PlatesPulse = 2.0 },
}

-- R1 « La dernière pièce » : contre-plongée devant la façade du dernier bâtiment, puis recul de 2 studs.
local function lastShot(stop: number): ShotRules.Shot
	return {
		name = "R1 La derniere piece",
		start = 0,
		cut = false,
		restAt = 0.4,
		moves = {
			line(0, 0.4, COUP, { GAME_CAMERA, at("Last", 6, 4, -14) }, { GAME_FOCUS, at("LastTop", 0, 0, 0) }, {
				roll = ramp(0, -6),
			}),
			line(0.4, stop, DERIVE, { at("Last", 6, 4, -14), at("Last", 6, 4, -16) }, { at("LastTop", 0, 0, 0) }, {
				roll = ramp(-6, -3),
			}),
		},
	}
end

-- R4 « Le village entier » : plongée sur la Grand-Rue depuis l'arrière de la gare.
local function wholeShot(s: number, stop: number, fromQuay: boolean): ShotRules.Shot
	local moves: { Move }
	if fromQuay then
		moves = {
			line(s, s + 0.5, COUP, { valley(0, -368, 120) }, { valley(0, -215, 0) }, { continues = true }),
			line(s + 0.5, stop, DERIVE, { valley(0, -368, 120), valley(0, -372, 120) }, { valley(0, -215, 0) }),
		}
	else
		moves = {
			line(s, stop, DERIVE, { valley(0, -368, 120), valley(0, -372, 120) }, { valley(0, -215, 0) }),
		}
	end
	return {
		name = "R4 Le village entier",
		start = s,
		cut = not fromQuay,
		restAt = if fromQuay then s + 0.5 else s,
		reducedFade = 0.3,
		moves = moves,
	}
end

local VILLAGE_COMPLETE: Sequence = {
	id = "VillageComplete",
	duration = 8,
	shots = {
		lastShot(2.0),
		{
			name = "R2 La Grand-Rue",
			start = 2.0,
			cut = true,
			restAt = 2.5,
			reducedFade = 0.3,
			moves = {
				line(2.0, 2.5, COUP, { valley(0, -122, 7), valley(0, -168, 6) }, { valley(0, -215, 5) }, {
					roll = ramp(0, 6),
				}),
				line(2.5, 3.75, DERIVE, { valley(0, -168, 6), valley(0, -176, 6) }, { valley(0, -215, 5) }, {
					roll = ramp(6, 2),
				}),
			},
		},
		{
			name = "R3 Le train s'arrete",
			start = 3.75,
			cut = true,
			restAt = 4.25,
			moves = {
				line(3.75, 4.25, COUP, { at("Quay", 0, 8, 20), at("Quay", 0, 5, 0) }, { at("QuayLook", 0, 5, 0) }, {
					roll = ramp(0, 4),
				}),
				line(4.25, 5.5, DERIVE, { at("Quay", 0, 5, 0), at("Quay", 0, 5, -1) }, { at("QuayLook", 0, 5, 0) }, {
					roll = ramp(4, 0),
				}),
			},
		},
		wholeShot(5.5, 6.75, true),
		villageBack("R5 Retour", 6.75, 8.0),
	},
	slows = {
		{ from = 0.5, to = 0.9, rate = 0.25 }, -- la dernière pièce se pose
		{ from = 4.5, to = 4.9, rate = 0.3 }, -- le train freine et s'arrête
	},
	flashes = {},
	gusts = {},
	texts = {
		{ id = "CompleteMarcel", key = "CompleteMarcel", style = "Words", slot = "Low", at = 2.1, out = 5.0 },
		{ id = "CompleteTitle", key = "CompleteTitle", style = "Words", slot = "High", at = 5.6, out = 7.85 },
	},
	letterbox = { { at = 0, value = 0.06 }, { at = 6.75, value = 0.06 }, { at = 8.0, value = 0, glide = true } },
	cues = {
		{ at = 0.9, sound = "Pouf" },
		{ at = 1.5, sound = "Lantern" },
		{ at = 2.5, sound = "Ting" },
		{ at = 3.75, sound = "Whistle" },
		{ at = 4.5, sound = "Brakes" },
		{ at = 4.9, sound = "ClockBell" },
		{ at = 5.5, sound = "Fanfare" },
	},
	beats = {
		LastBuilt = 0.5,
		LastBuiltTo = 0.9,
		ScaffoldOff = 1.25,
		SignOn = 1.5,
		StreetGlow = 2.5,
		TrainFrom = 3.75,
		TrainStop = 4.9, -- arrêt (fin du freinage)
		DoorsOpen = 5.0,
	},
}

-- Courte (§5.1) : R1 (ralenti 0,4 -> 0,7, échafaudage 1,0, enseigne 1,25), R4 en coupe franche, R5 ; pas de train.
local VILLAGE_COMPLETE_SHORT: Sequence = {
	id = "VillageCompleteShort",
	duration = 4,
	shots = { lastShot(1.5), wholeShot(1.5, 2.75, false), villageBack("R5 Retour", 2.75, 4.0) },
	slows = { { from = 0.4, to = 0.7, rate = 0.25 } },
	flashes = {},
	gusts = {},
	texts = { { id = "CompleteTitle", key = "CompleteTitle", style = "Words", slot = "High", at = 1.6, out = 3.85 } },
	letterbox = { { at = 0, value = 0.06 }, { at = 2.75, value = 0.06 }, { at = 4.0, value = 0, glide = true } },
	cues = { { at = 0.7, sound = "Pouf" }, { at = 1.25, sound = "Lantern" }, { at = 1.5, sound = "Fanfare" } },
	beats = { LastBuilt = 0.4, LastBuiltTo = 0.7, ScaffoldOff = 1.0, SignOn = 1.25 },
}

-- ===== « L'héritage d'Émile » v2 (DEC-109, 44 s, 6 plans FIXES, refonte demandée par le créateur le 2026-12-09) =====
-- Tout le découpage (plans, transitions, étalonnages, sous-titres, sons, poses) est dans Config/HeritageCinematic ; le
-- lecteur client/Cinematic/HeritagePlayer et la scène client/Cinematic/HeritageScene le lisent directement. Cette
-- séquence ne sert qu'au contexte commun (SequencePlayer.MakeContext), à l'identifiant « déjà vu » et aux liens des
-- sons : ses plans sont des repères fixes (jamais lus par HeritagePlayer), ses sons sont ceux de la Config.
local HeritageCinematic = require(script.Parent.HeritageCinematic)
-- Ouverture du nouveau début (« Marcel sur son banc », 2026-12-17, derrière Features.HandsOnStart) : séquence et
-- réglages dans Config/HandsOnOpening, scène client/Cinematic/HandsOnOpeningScene.
local HandsOnOpening = require(script.Parent.HandsOnOpening)

local function heritageShots(): { ShotRules.Shot }
	local shots: { ShotRules.Shot } = {}
	for _, shot in HeritageCinematic.Shots do
		table.insert(shots, {
			name = `{shot.code} {shot.title}`,
			start = shot.from,
			cut = false,
			restAt = shot.from,
			moves = { line(shot.from, shot.to, FIXE, { valley(-5, -125, 60) }, { valley(25, 10, 5) }) },
		})
	end
	return shots
end

local HERITAGE_CUES: { ShotRules.Cue } = {}
for _, cue in HeritageCinematic.Cues do
	table.insert(HERITAGE_CUES, { at = cue.at, sound = cue.sound })
end

local HERITAGE: Sequence = {
	id = "Heritage",
	seenId = "Heritage",
	duration = HeritageCinematic.Duration,
	shots = heritageShots(),
	slows = {},
	flashes = {},
	gusts = {},
	texts = {}, -- sous-titres Sub1..Sub4 : HeritagePlayer (Config/HeritageCinematic.Subtitles, UI/Strings)
	letterbox = { { at = 0, value = HeritageCinematic.Framing.Letterbox } },
	cues = HERITAGE_CUES,
	beats = {},
}

-- Sons propres à « L'héritage d'Émile » : identifiants vides tant que l'Art ou le Studio n'en ont pas choisi dans la
-- bibliothèque sous licence de Roblox (clé, levier, grincement, moteur qui toussote, lampe, rire, joie lointaine) ;
-- repli = sons déjà relevés dans UI/FeedbackSounds (aucun son copié), ou silence.
local HERITAGE_SOUND_IDS = {
	Bell = "",
	Bolt = "",
	Laugh = "",
	Stamp = "",
	Lever = "",
	Creak = "",
	Tap = "",
	Cough = "",
	Motor = "",
	Shimmer = "",
	Lamp = "",
	Cheer = "",
}

-- Sons propres au village : AUCUN son de train n'existe encore dans le jeu (ni dans UI/FeedbackSounds ni ailleurs,
-- relevé du 2026-12-08). Identifiants vides = repli (clé suivante de la liste) ou silence, sans erreur. À chercher dans
-- la bibliothèque gratuite (ProSoundEffects) : sifflet de petit train à vapeur (< 1,5 s), roulement de train sur rails
-- (boucle ou 3 s), freins de train (souffle « pschh », < 1,5 s), cloche d'horloge de gare (un coup, < 2 s).
local VILLAGE_SOUND_IDS = {
	Whistle = "",
	TrainRun = "",
	Brakes = "",
	ClockBell = "",
}

-- Plan 1 de l'ouverture (Play du 2026-12-10 : 1re image trop sombre) : `exposure` = stops AJOUTÉS à
-- Lighting.ExposureCompensation du jeu ; le reste = réglages du ColorCorrection « MET_CinematicNight » pendant ce plan.
export type ClosingLight = {
	exposure: number,
	brightness: number,
	contrast: number,
	saturation: number,
	tint: Color3,
}

export type CinematicShotsConfig = {
	Sequences: { [string]: Sequence },
	-- Sons des repères (cues) : clés de UI/FeedbackSounds essayées dans l'ordre (la 1re non vide joue). Aucun son
	-- nouveau : seulement ceux déjà relevés dans le projet ; une clé vide = silence, sans erreur.
	Sounds: { [string]: { string } },
	-- B6 : les emplacements surlignés par le carnet (K3, DEC-051) viennent du gabarit (SpotRules.NotebookGroups,
	-- branché par CinematicController.SetNotebookSpotsProvider) : petits commerces, luge, location.
	NotebookSpotsSeconds: number, -- contours gardés au sol après le carnet, au plus (ou jusqu'au mode construction)
	MinGapSeconds: number, -- deux cinématiques ne se suivent jamais à moins de 60 s (§4.2 point 11)
	Language: "FR" | "EN", -- langue des textes de la cinématique (le jeu est en français ; EN prêt dans Strings)
	MinClearance: number, -- studs : plancher de la caméra au-dessus du sol (plans au ras du sol)
	-- Musique de l'ouverture (bibliothèque officielle gratuite de Roblox, créateur APMOfficial) : jouée par
	-- client/Cinematic/SequencePlayer depuis le début des séquences de MusicSequences, fondu de sortie sur les
	-- MusicFadeOut dernières secondes, coupée en fondu (Cinematics.SkipFade) si le joueur passe. Volume x réglage
	-- « Musique » du joueur (Paramètres > Audio). Identifiant vide = pas de musique.
	MusicId: string,
	MusicStartAt: { [string]: number }, -- secondes : départ dans la piste, par séquence (caler la montée du montage)
	MusicSequences: { [string]: boolean },
	MusicVolume: number, -- 0..1 avant le réglage du joueur
	MusicFadeIn: number, -- secondes
	MusicFadeOut: number, -- secondes
	-- Plan 1 de l'ouverture (« La fermeture », nuit et tempête) : éclairage PROPRE à la cinématique, posé par
	-- client/Cinematic/OpeningScene pendant ce plan seulement et rendu à la fin (exposition ajoutée à celle du jeu,
	-- correction de couleur « nuit » adoucie). L'ambiance de nuit du jeu (LightingController) ne change pas.
	ClosingLight: ClosingLight,
}

local CinematicShots: CinematicShotsConfig = deepFreeze({
	Sequences = {
		Opening = OPENING,
		OpeningShort = OPENING_SHORT,
		Notebook = NOTEBOOK,
		NotebookShort = NOTEBOOK_SHORT,
		SummitDiscovery = SUMMIT_DISCOVERY,
		SummitDiscoveryShort = SUMMIT_DISCOVERY_SHORT,
		SummitComplete = SUMMIT_COMPLETE,
		SummitCompleteShort = SUMMIT_COMPLETE_SHORT,
		VillageOpen = VILLAGE_OPEN,
		VillageOpenShort = VILLAGE_OPEN_SHORT,
		VillageComplete = VILLAGE_COMPLETE,
		VillageCompleteShort = VILLAGE_COMPLETE_SHORT,
		Heritage = HERITAGE,
		HandsOnOpening = HandsOnOpening.Sequence,
	},
	Sounds = {
		Clang = { "Remove" },
		Glow = { "PadReady", "PlaceBeauty100" },
		Ding = { "PadAppear" },
		Pouf = { "BuildRise" },
		Cling = { "Serve", "Coin" },
		Lantern = { "PadReady" },
		Ting = { "GuideHint" },
		Fanfare = { "LevelUp" },
		-- Village : identifiant propre (vide pour l'instant), puis repli du document (§5.2) : Ting pour le sifflet,
		-- cloche de remontée puis Ding pour la cloche d'horloge, silence pour le roulement et les freins.
		Whistle = { VILLAGE_SOUND_IDS.Whistle, "GuideHint" },
		TrainRun = { VILLAGE_SOUND_IDS.TrainRun },
		Brakes = { VILLAGE_SOUND_IDS.Brakes },
		ClockBell = { VILLAGE_SOUND_IDS.ClockBell, "StationOpen", "PadAppear" },
		-- « L'héritage d'Émile » : identifiant propre (vide pour l'instant), puis repli sur un son existant.
		HeritageBell = { HERITAGE_SOUND_IDS.Bell, "StationOpen" },
		HeritageBolt = { HERITAGE_SOUND_IDS.Bolt, "Tick" },
		HeritageLaugh = { HERITAGE_SOUND_IDS.Laugh },
		HeritageStamp = { HERITAGE_SOUND_IDS.Stamp, "Place" },
		HeritageLever = { HERITAGE_SOUND_IDS.Lever, "ChestThud" },
		HeritageCreak = { HERITAGE_SOUND_IDS.Creak, "UiClose" },
		HeritageTap = { HERITAGE_SOUND_IDS.Tap, "BagUse" },
		HeritageCough = { HERITAGE_SOUND_IDS.Cough, "BoostOff" },
		HeritageMotor = { HERITAGE_SOUND_IDS.Motor, "BoostOn" },
		HeritageShimmer = { HERITAGE_SOUND_IDS.Shimmer, "BoostGet" },
		HeritageLamp = { HERITAGE_SOUND_IDS.Lamp, "PadReady" },
		HeritageCheer = { HERITAGE_SOUND_IDS.Cheer, "Gift" },
		-- Ouverture du nouveau début (Config/HandsOnOpening) : pas dans la neige (« Place », toc feutré dans la neige)
		-- et grincement du banc (son existant de « L'héritage », FoleySounds.BenchCreak). Aucun son nouveau.
		SnowStep = { "Place" },
		HandsOnCreak = { "rbxassetid://9120829478" },
	},
	NotebookSpotsSeconds = 60,
	MinGapSeconds = 60,
	Language = "FR",
	MinClearance = 0.5,
	-- « Returning Hope (30a) », 31 s (APMOfficial). Proposition du Studio Director, PAS ENCORE ÉCOUTÉE ; autre choix
	-- prêt : "rbxassetid://9045878886" « Yet the Sun Rose (30a) », 30 s.
	MusicId = "rbxassetid://9045879466",
	MusicStartAt = { Opening = 0, OpeningShort = 0 },
	MusicSequences = { Opening = true, OpeningShort = true },
	MusicVolume = 0.5,
	MusicFadeIn = 0.3,
	MusicFadeOut = 2,
	-- 2026-12-10 (1re image trop sombre en Play) : exposition +0,25 -> +0,65, plus clair, moins contrasté, teinte bleue
	-- plus légère ; la nuit profonde des plans 2 et 3 ne change pas.
	ClosingLight = {
		exposure = 0.65,
		brightness = 0.06,
		contrast = 0.06,
		saturation = -0.3,
		tint = Color3.fromRGB(200, 214, 240),
	},
} :: CinematicShotsConfig)

return CinematicShots
