--!strict
-- CinematicShots : planches des cinématiques v2 (ouverture de 8 s « hier, aujourd'hui, demain, à toi », carnet d'Émile de 8 s et sa version courte de 3,5 s) en données lues par Utilities/ShotRules. Propriétaire : lead-luau-developer.
--
-- Source : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 (§1.2, §1.3, §1.5 ; §2.1 à §2.3), DEC-043, DEC-049.
-- Repères (ShotRules) : sujets en STUDS (x à droite, y en haut, z DERRIÈRE le sujet ; position = ses pieds au sol),
-- "Valley" en MÈTRES (y = studs au-dessus du sol), "GameCamera" / "GameFocus" = caméra de jeu de fin.
-- Sujets fournis par les scènes client (client/Cinematic/OpeningScene, NotebookScene) :
--   Emile (devant le rideau de la gare historique, face au rideau), Sign (panneau « STATION FERMÉE », face avant),
--   Seat (sol sous le vieux siège suspendu), Marcel (sur le quai, face à la vallée), Summit (sommet du massif),
--   Pad (1re plaque, face à l'aval), Rental (devant la cabane de location), Counter (copie de l'avatar derrière le
--   comptoir, face aux clients), Land (point regardé par la caméra de jeu, face à la 1re plaque) ;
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

-- ===== Ouverture (8 s) : §1.2 et §1.3 =====

local OPENING: Sequence = {
	id = "Opening",
	seenId = "Arrival", -- identifiant « déjà vu » inchangé (§1.6)
	duration = 8,
	shots = {
		-- 1 Hier : Coup derrière Émile vers le haut du rideau, dérive pendant le ralenti, choc et secousse.
		{
			name = "1 Hier",
			start = 0,
			cut = false,
			restAt = 0.4,
			moves = {
				line(0, 0.4, COUP, { at("Emile", 0, 3, 20), at("Emile", 0, 2, 9) }, { at("Emile", 0, 8, -3.5) }, {
					roll = ramp(0, 6),
				}),
				line(0.4, 1.0, DERIVE, { at("Emile", 0, 2, 9), at("Emile", 0, 2, 8) }, { at("Emile", 0, 8, -3.5) }, {
					roll = ramp(6),
				}),
				line(1.0, 1.5, FIXE, { at("Emile", 0, 2, 8) }, { at("Emile", 0, 8, -3.5) }, { roll = ramp(6) }),
			},
			shakes = { { at = 1.0, duration = 0.15, amplitude = 0.3 } },
		},
		-- 2 La Lueur : orbite lente de 6° (sens des aiguilles d'une montre vu du dessus), poussée d'angle 50 -> 40.
		{
			name = "2 La Lueur",
			start = 1.5,
			cut = true,
			restAt = 1.5,
			moves = {
				{
					from = 1.5,
					to = 2.5,
					curve = DERIVE,
					kind = "Orbit",
					center = at("Summit", 0, 0, 0),
					startPoint = valley(0, 480, 200),
					sweep = -6,
					fov = ramp(50),
				},
				line(2.5, 2.8, COUP, {}, {}, { continues = true, fov = ramp(50, 40) }),
				line(2.8, 3.0, FIXE, {}, {}, { continues = true, fov = ramp(40) }),
			},
		},
		-- 3 Aujourd'hui : travelling rapide (panneau, siège suspendu, virage) et long freinage face à Marcel.
		{
			name = "3 Aujourd'hui",
			start = 3.0,
			cut = true,
			restAt = 4.5,
			reducedFade = 0.25,
			moves = {
				line(3.0, 4.5, { name = "Coup", share = 0.85, at = 0.5 }, {
					valley(-110, -125, 40),
					at("Sign", 0, 8, -12),
					at("Seat", 0, 7, 0),
					at("Marcel", -5, 6, -16),
					at("Marcel", 0, 5, -7),
				}, {
					at("Sign", 0, 6, 0),
					at("Seat", 0, 11, 0),
					at("Marcel", 0, 4.5, 0),
					at("Marcel", 0, 4.5, 0),
					at("Marcel", 0, 4.5, 0),
				}, { roll = { { p = 0, v = 0 }, { p = 0.55, v = 8 }, { p = 0.8, v = 3 }, { p = 1, v = 0 } } }),
				line(4.5, 5.0, FIXE, { at("Marcel", 0, 5, -7) }, { at("Marcel", 0, 4.5, 0) }),
			},
		},
		-- 4a Achète ! : au ras du sol, contre-plongée sur la botte de la copie de l'avatar.
		{
			name = "4a Achete",
			start = 5.0,
			cut = true,
			restAt = 5.12,
			moves = {
				line(
					5.0,
					5.12,
					COUP,
					{ at("Pad", -1.2, 0.8, -6), at("Pad", 0.8, 0.8, -6) },
					{ at("Pad", 0.5, 2.2, 0) },
					{
						roll = ramp(10),
					}
				),
				line(
					5.12,
					5.5,
					DERIVE,
					{ at("Pad", 0.8, 0.8, -6), at("Pad", 1.0, 0.8, -6) },
					{ at("Pad", 0.5, 2.2, 0) },
					{
						roll = ramp(10),
					}
				),
			},
		},
		-- 4b Construis ! : la caméra monte avec le toit de la cabane, cadre penché de l'autre côté.
		{
			name = "4b Construis",
			start = 5.5,
			cut = true,
			restAt = 5.65,
			moves = {
				line(
					5.5,
					5.65,
					COUP,
					{ at("Rental", -2, 2, -10), at("Rental", -2, 9, -10) },
					{ at("Rental", 0, 4, 4), at("Rental", 0, 12, 4) },
					{ roll = ramp(-8) }
				),
				line(
					5.65,
					6.0,
					DERIVE,
					{ at("Rental", -2, 9, -10), at("Rental", -2, 9.3, -9.7) },
					{ at("Rental", 0, 12, 4) },
					{ roll = ramp(-8) }
				),
			},
		},
		-- 4c Encaisse ! : par-dessus l'épaule de la copie, avance de 3 studs vers la main du skieur.
		{
			name = "4c Encaisse",
			start = 6.0,
			cut = true,
			restAt = 6.12,
			moves = {
				line(
					6.0,
					6.12,
					COUP,
					{ at("Counter", 1.6, 5.6, 4), at("Counter", 1.3, 5.2, 1.2) },
					{ at("Counter", 0, 3.5, -4.5) },
					{ roll = ramp(6) }
				),
				line(
					6.12,
					6.5,
					DERIVE,
					{ at("Counter", 1.3, 5.2, 1.2), at("Counter", 1.25, 5.15, 1.0) },
					{ at("Counter", 0, 3.5, -4.5) },
					{ roll = ramp(6) }
				),
			},
		},
		-- 5 À toi : spirale de 270° depuis 60 studs au-dessus du vrai avatar, glissement de 160° (devant puis derrière),
		-- arrivée exacte sur la caméra de jeu (regard vers la 1re plaque).
		{
			name = "5 A toi",
			start = 6.5,
			cut = true,
			restAt = 8.0,
			reducedFade = 0.4,
			moves = {
				{
					from = 6.5,
					to = 6.95,
					curve = { name = "Coup", share = 0.8, at = 0.12 / 0.45 },
					kind = "Orbit",
					center = at("Land", 0, 0, 0),
					fromAngle = 160 + 270,
					toAngle = 160,
					fromRadius = 3,
					toRadius = 10,
					fromHeight = 60,
					toHeight = 6,
					roll = ramp(12, 0),
				},
				{
					from = 6.95,
					to = 7.7,
					curve = GLISSE,
					kind = "Orbit",
					center = at("Land", 0, 0, 0),
					fromAngle = 160,
					toAngle = 0,
					fromRadius = 10,
					fromHeight = 6,
					endPoint = GAME_CAMERA,
				},
				line(7.7, 8.0, FIXE, { GAME_CAMERA }, { GAME_FOCUS }),
			},
		},
	},
	slows = {
		{ from = 0.5, to = 0.9, rate = 0.25 }, -- rideau
		{ from = 2.5, to = 2.8, rate = 0.5 }, -- pulsation de la Lueur
		{ from = 4.5, to = 4.9, rate = 0.3 }, -- lettre
		{ from = 5.12, to = 5.4, rate = 0.25 }, -- plaque
		{ from = 5.65, to = 5.9, rate = 0.3 }, -- cabane
		{ from = 6.12, to = 6.4, rate = 0.25 }, -- pièce
	},
	flashes = { { at = 2.5, color = GLOW_BLUE, alpha = 0.6 } },
	gusts = {
		{ from = 2.75, peak = 3.0, to = 3.15, alpha = 0.7, rise = true }, -- monte et s'ouvre sur le jour
		{ from = 6.42, peak = 6.5, to = 6.65, alpha = 0.7 }, -- retour au présent
	},
	texts = {
		{ id = "Line1", key = "Line1", style = "Words", slot = "Low", at = 0.1, out = 2.5 },
		{ id = "Line2", key = "Line2", style = "Words", slot = "Low", at = 3.5, out = 4.85 },
		{ id = "WordBuy", key = "WordBuy", style = "Bounce", slot = "High", at = 5.05, out = 5.5, cutOut = true },
		{ id = "WordBuild", key = "WordBuild", style = "Bounce", slot = "High", at = 5.55, out = 6.0, cutOut = true },
		{ id = "WordCash", key = "WordCash", style = "Bounce", slot = "High", at = 6.05, out = 6.5, cutOut = true },
		{ id = "Logo", key = "Title", style = "Bounce", slot = "Logo", at = 6.55, out = 7.55 },
	},
	letterbox = {
		{ at = 0, value = 0.12 },
		{ at = 3.0, value = 0.06 },
		{ at = 6.5, value = 0.06 },
		{ at = 8.0, value = 0, glide = true },
	},
	cues = {
		{ at = 1.0, sound = "Clang" },
		{ at = 2.5, sound = "Glow" },
		{ at = 5.4, sound = "Ding" },
		{ at = 5.9, sound = "Pouf" },
		{ at = 6.4, sound = "Cling" },
		{ at = 7.0, sound = "Lantern" },
	},
	beats = {
		CurtainFrom = 0.5, -- le rideau se décroche
		CurtainHit = 1.0, -- il frappe le sol (temps 3)
		LampOff1 = 2.0,
		LampOff2 = 2.25,
		GlowOn = 2.5,
		GlowBreathEnd = 2.9,
		NightEnd = 3.0, -- couleurs normales
		LetterFrom = 4.5,
		LetterTo = 4.9,
		FutureFrom = 5.0, -- couleurs chaudes, accessoires « demain »
		BootDown = 5.12,
		PlateTo = 5.4,
		CabinTo = 5.9,
		CoinFrom = 6.12,
		CoinTo = 6.4,
		FutureEnd = 6.5, -- retour au présent : accessoires retirés
		LanternOn = 7.0,
		FootprintsTo = 7.5,
		PlateLabel = 7.6,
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

export type CinematicShotsConfig = {
	Sequences: { [string]: Sequence },
	-- Sons des repères (cues) : clés de UI/FeedbackSounds essayées dans l'ordre (la 1re non vide joue). Aucun son
	-- nouveau : seulement ceux déjà relevés dans le projet ; une clé vide = silence, sans erreur.
	Sounds: { [string]: { string } },
	-- Emplacements surlignés par le carnet (K3, DEC-051) : ceux qu'on peut acheter à ce moment-là (petits commerces,
	-- luge des enfants, déplacement de la location), JAMAIS le restaurant d'altitude, une 2e remontée ni un « café
	-- neuf ». Positions de docs/design/CONSTRUCTION_ENCADREE.md §3.3 (vallée 1), recopiées ici comme DONNÉES DE LA
	-- CINÉMATIQUE tant que le code des emplacements (B6) n'existe pas. Groupes allumés ensemble sur un temps ; `id` =
	-- identifiant stable B6 ; x, z en MÈTRES (repère de la vallée) ; `size` = emprise max en STUDS selon les axes x et z
	-- de la vallée (cran déjà appliqué) ; `kind` = genre (silhouette fantôme, hauteur de Config/Buildings si connu,
	-- sinon `height`). B6 : CinematicController.SetNotebookSpotsProvider(fonction) prend la main sans toucher ici.
	NotebookSpots: { { { id: string?, kind: string, x: number, z: number, size: Vector2, height: number? } } },
	NotebookSpotsSeconds: number, -- contours gardés au sol après le carnet, au plus (ou jusqu'au mode construction)
	MinGapSeconds: number, -- deux cinématiques ne se suivent jamais à moins de 60 s (§4.2 point 11)
	Language: "FR" | "EN", -- langue des textes de la cinématique (le jeu est en français ; EN prêt dans Strings)
	MinClearance: number, -- studs : plancher de la caméra au-dessus du sol (plans au ras du sol de 4a et 4b)
}

local CinematicShots: CinematicShotsConfig = deepFreeze({
	Sequences = {
		Opening = OPENING,
		Notebook = NOTEBOOK,
		NotebookShort = NOTEBOOK_SHORT,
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
	},
	NotebookSpots = {
		{ -- temps 1 : 4 places de petits commerces (16 × 16)
			{ id = "Shop_1", kind = "Shop", x = 0, z = -25, size = Vector2.new(16, 16), height = 8 },
			{ id = "Shop_2", kind = "Shop", x = 72, z = -30, size = Vector2.new(16, 16), height = 8 },
			{ id = "Shop_3", kind = "Shop", x = 25, z = -95, size = Vector2.new(16, 16), height = 8 },
			{ id = "Shop_4", kind = "Shop", x = -25, z = -45, size = Vector2.new(16, 16), height = 8 },
		},
		{ -- temps 2 : 2 places pour la piste de luge des enfants (20 × 60, cran 0)
			{ id = "Sled_A", kind = "KidsSledRun", x = -105, z = -50, size = Vector2.new(20, 60), height = 3 },
			{ id = "Sled_B", kind = "KidsSledRun", x = 140, z = -60, size = Vector2.new(20, 60), height = 3 },
		},
		{ -- temps 3 : la location peut déménager (32 × 26, crans 18 et 6 : façade sur x) ; Rental_A = place actuelle
			{ id = "Rental_B", kind = "Rental", x = -30, z = -68, size = Vector2.new(26, 32) },
			{ id = "Rental_C", kind = "Rental", x = 90, z = -50, size = Vector2.new(26, 32) },
		},
	},
	NotebookSpotsSeconds = 60,
	MinGapSeconds = 60,
	Language = "FR",
	MinClearance = 0.5,
} :: CinematicShotsConfig)

return CinematicShots
