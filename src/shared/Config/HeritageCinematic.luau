--!strict
-- HeritageCinematic (Config) : réglages de la cinématique « L'héritage d'Émile » (DEC-109, 45,5 s, 8 plans, 17 plans ShotRules) jouée à la grande réparation du téléski (DEC-108) : deux pistes de musique et leur horloge, noirs, fondus flous, étalonnages G1 à G5 avec fondus enchaînés, mise au point par plan, cadrage selon le format, particules à 3 niveaux, gestes animés R15 et leur calendrier, options de débogage. Propriétaire : lead-luau-developer.
--
-- Découpage suivi : docs/narrative/CINEMATIQUE_HERITAGE.md (narrative-designer, commit fb5d220), points du §10 tranchés
-- par le Studio Director le 2026-12-09 (déclin sur plusieurs hivers ; vieux chalet = gare historique, fenêtre est ;
-- silhouette ambiguë, sans effet de fantôme, un peu de rouge à l'écharpe ; mêmes gants et même clé ; « son guichet »
-- = guichet d'accueil du joueur ; plan 8 allongé de 0,5 s : 45,5 s au total).
-- Caméra, sons, repères : Config/CinematicShots.Heritage. Règles pures : Utilities/HeritageCinematicRules (testées par
-- tests/unit/HeritageCinematic.spec). Lecteur : client/Cinematic/HeritagePlayer ; scène : client/Cinematic/HeritageScene.
-- Temps en SECONDES de la cinématique (0 = début du noir du plan 1, 45,5 = fin). Version courte (réglage
-- « Cinématiques : courtes », §5.5) : la même cinématique, lue à partir de ShortFrom (plans 6 à 8).
-- À caler en Play : Tracks[*].from / startAt (D1, D2 : outil client/Cinematic/Heritage/MusicProbe), les étalonnages et
-- les fenêtres des gestes (Animations[*].from / to).

-- Abaissement de volume (M11) : de `from` (en `down` s) jusqu'à `level`, tenu, puis remonté à `to` (en `up` s).
export type Duck = { from: number, down: number, level: number, to: number, up: number }

export type Track = {
	id: string,
	asset: string, -- "rbxassetid://…" (bibliothèque sous licence de Roblox, APMOfficial)
	from: number, -- début dans la cinématique
	to: number, -- fin dans la cinématique
	startAt: number, -- position dans le morceau jouée à `from` (D1 / D2, calage : MusicProbe)
	volume: number, -- 0..1 avant le réglage « Musique » du joueur
	fadeIn: number, -- secondes (depuis `from`, ou depuis l'arrivée tardive du son)
	fadeOutAt: number, -- début du fondu de sortie (cinématique)
	ducks: { Duck },
}

-- Étalonnage : Lighting, ColorCorrection, Bloom, SunRays, Atmosphere, vignette (effets propres à la cinématique).
export type Grade = {
	clock: number, -- Lighting.ClockTime (heures)
	brightness: number, -- Lighting.Brightness (soleil ; baissé = « nuage »)
	exposure: number, -- Lighting.ExposureCompensation
	ambient: Color3,
	outdoor: Color3, -- OutdoorAmbient
	ccBrightness: number,
	contrast: number,
	saturation: number,
	tint: Color3,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
	sunRays: number,
	sunSpread: number,
	atmDensity: number,
	atmOffset: number,
	atmHaze: number,
	atmGlare: number,
	atmColor: Color3,
	atmDecay: Color3,
	vignette: number, -- 0..1 : opacité des bords (dégradés, sans image)
}

-- Étalonnage atteint à `at`, fondu enchaîné depuis le précédent pendant les `blend` secondes avant.
export type GradeKey = { at: number, grade: string, blend: number }
export type BlackKey = { at: number, value: number } -- noir plein écran 0..1, interpolé en douceur entre deux clés
export type BlurKey = { from: number, to: number } -- fondu flou : flou maximal (et coupe) au milieu
-- Mise au point (DepthOfField) atteinte à `at`, glissée pendant `blend` s avant.
export type Focus = { focus: number, radius: number, far: number, near: number }
export type FocusKey = { at: number, blend: number, focus: number, radius: number, far: number, near: number }

export type FramingConfig = {
	DesignAspect: number, -- cadrages pensés en 16/9
	SafeWidth: number, -- zone sûre : part de la largeur du 16/9 (44 % = les 60 % centraux du 4/3)
	SafeHeight: number, -- zone sûre : part de la hauteur visible
	NarrowAspect: number, -- au plus : écran « 4/3 »
	WideAspect: number, -- au moins : écran « téléphone » (2:1 et plus)
	Letterbox: number, -- bandes noires (part de la hauteur) en 16/9 et 4/3
	LetterboxWide: number, -- sur les écrans de 2:1 et plus
	MaxCorrectionDeg: number,
	CorrectionRate: number, -- 1/s : approche douce de la correction pendant un plan
	FovStep: number, -- sujet trop petit : resserrement par pas de FovStep degrés…
	MinFov: number, -- … jusqu'à MinFov au plus serré
}

-- Sujet clé d'un plan (risque 7) : point de la scène contrôlé dans la zone sûre ; `height` (studs) et `minShare` :
-- taille minimale à l'écran (part de la hauteur visible), sinon l'angle de vue se resserre.
export type KeySubject = { point: string, height: number?, minShare: number? }
-- Léger zoom par format (§1.4) : facteur de l'angle de vue sur écran étroit (4/3) ou large (téléphone).
export type Zoom = { narrow: number?, wide: number? }

export type TierName = "High" | "Medium" | "Low"
export type Tier = { factor: number, lampShadows: boolean, lampRange: number, dof: boolean }

-- Geste animé : identifiant publié et fenêtre jouée dans l'animation (secondes de l'animation ; recalage par
-- TimePosition, jamais en régénérant l'animation).
export type Animation = { id: string, length: number, from: number, to: number }
-- Calendrier : l'acteur joue le geste de `from` à `to` (temps de la cinématique) ; boucle = vitesse 1, sinon la
-- fenêtre du geste est étirée sur [from, to]. Avant sa 1re entrée, l'acteur tient la 1re pose ; après la fin d'une
-- entrée, la dernière pose jusqu'à l'entrée suivante.
export type Play = { actor: string, gesture: string, from: number, to: number, loop: boolean? }

export type HeritageCinematicConfig = {
	SequenceId: string,
	SeenId: string, -- indicateur « déjà vu » (Config/Cinematics.SeenIds), écrit par le SERVEUR à la réparation
	Duration: number,
	ShortFrom: number, -- version courte : lecture à partir de cet instant (plans 6 à 8)
	Tracks: { Track },
	LoadWaitSeconds: number, -- attente au plus du chargement de la musique avant de partir (risque 1)
	SlowAudioDelay: number, -- débogage « slowAudio » : la musique n'est déclarée prête qu'après ce délai
	ResyncSeconds: number, -- écart image/son au-delà duquel le son est recalé sur l'image (jamais l'inverse en arrière)
	StallSeconds: number, -- son « bloqué » (TimePosition immobile) : repli sur l'horloge interne
	MaxStep: number, -- pas maximal de l'horloge interne par image
	DriftTolerance: number, -- écart image/son jugé bon (journal, preuve du risque 1)
	SkipHoldSeconds: number, -- « passer » : maintenir Croix / Rond / Espace / Entrée (tactile : un appui)
	SkipGrace: number, -- aucun passage pendant les premières secondes (appui hérité de l'action précédente)
	ExitFade: number, -- fondu au noir de la sortie (fin normale et passage : un seul chemin)
	ExitReveal: number, -- relève du noir une fois tout rendu
	HintSeconds: number, -- indication « passer » visible au départ et après chaque action
	HintFade: number,
	LightResumeSeconds: number, -- reprise du cycle jour / nuit en fondu (risque 4)
	Text: { key: string, fallback: string, at: number, out: number, fade: number }, -- « Il y a 30 ans… » (style Fondu)
	Grades: { [string]: Grade },
	GradeKeys: { GradeKey },
	BlackKeys: { BlackKey },
	BlurKeys: { BlurKey },
	BlurMax: number, -- BlurEffect.Size au plus flou
	VeilMax: number, -- voile de la couleur de l'étalonnage au plus flou (25 % au plus)
	FocusKeys: { FocusKey },
	Framing: FramingConfig,
	Zooms: { [string]: Zoom }, -- code du plan ("3c") -> zoom selon le format
	KeySubjects: { [string]: KeySubject }, -- code du plan -> sujet clé
	Aspects: { [string]: number }, -- débogage « aspect » : formats simulés (bandes noires)
	Tiers: { [TierName]: Tier },
	Animations: { [string]: Animation }, -- NOM DU GESTE -> animation publiée
	Plays: { Play },
	StreamAnchors: { string }, -- points de la scène dont le décor est demandé au moteur (risque 3)
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local function hex(code: string): Color3
	return Color3.fromHex(code)
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Base d'un étalonnage (G1 « Photo dorée ») ; chaque étalonnage n'écrit que ce qui change.
local BASE: Grade = {
	clock = 16.25,
	brightness = 2.4,
	exposure = 0.05,
	ambient = rgb(150, 124, 96),
	outdoor = rgb(178, 150, 116),
	ccBrightness = 0.04,
	contrast = 0.12,
	saturation = -0.35,
	tint = hex("FFE0B0"),
	bloomIntensity = 0.7,
	bloomSize = 28,
	bloomThreshold = 0.9,
	sunRays = 0.12,
	sunSpread = 0.5,
	atmDensity = 0.32,
	atmOffset = 0.1,
	atmHaze = 1.8,
	atmGlare = 0.4,
	atmColor = hex("F2D7A8"),
	atmDecay = rgb(186, 140, 96),
	vignette = 0.25,
}

local function grade(patch: { [string]: any }): Grade
	local out = table.clone(BASE) :: any
	for key, value in patch do
		out[key] = value
	end
	return out :: Grade
end

-- Gris des hivers (G2b à G2d) : pas de soleil, brume, vignette coupée.
local function winter(patch: { [string]: any }): Grade
	local base: { [string]: any } = { sunRays = 0, atmGlare = 0, vignette = 0, exposure = 0 }
	for key, value in patch do
		base[key] = value
	end
	return grade(base)
end

-- §4 du découpage. Valeurs de départ, à juger en Play et sur PS5.
local G5: { [string]: any } = {
	clock = 16.5,
	brightness = 2.6,
	ccBrightness = 0.03,
	contrast = 0.14,
	saturation = 0.08,
	tint = hex("FFE6C2"),
	bloomIntensity = 0.9,
	bloomSize = 30,
	bloomThreshold = 0.85,
	sunRays = 0.22,
	sunSpread = 0.8,
	atmHaze = 1.5,
	atmGlare = 0.6,
	atmColor = hex("F5D9AE"),
	vignette = 0,
}
local G5B = table.clone(G5)
G5B.tint = hex("FFEBD0")

local GRADES: { [string]: Grade } = {
	-- Plan 2 : la vieille photo, surexposée et chaude, qui se pose en G1 (5,0 -> 6,5).
	G1Reveal = grade({ ccBrightness = 0.35, saturation = -0.6, exposure = 0.3 }),
	G1 = grade({}),
	G2a = grade({
		clock = 15.5,
		ccBrightness = 0.02,
		contrast = 0.08,
		saturation = -0.45,
		tint = hex("F3E6CF"),
		bloomIntensity = 0.5,
		sunRays = 0.06,
		vignette = 0,
	}),
	G2b = winter({
		clock = 15.0,
		brightness = 1.2,
		ccBrightness = 0,
		contrast = 0.05,
		saturation = -0.6,
		tint = hex("E2E2E0"),
		bloomIntensity = 0.35,
		atmDensity = 0.45,
		atmHaze = 2.6,
		atmColor = hex("D8DADC"),
		atmDecay = hex("9EA4AA"),
		ambient = rgb(128, 132, 138),
		outdoor = rgb(140, 144, 150),
	}),
	G2c = winter({
		clock = 15.0,
		brightness = 1.0,
		ccBrightness = -0.02,
		contrast = 0.05,
		saturation = -0.7,
		tint = hex("DCE2EA"),
		bloomIntensity = 0.3,
		atmDensity = 0.5,
		atmHaze = 2.8,
		atmColor = hex("CDD6E0"),
		atmDecay = hex("8E99A6"),
		ambient = rgb(118, 126, 138),
		outdoor = rgb(130, 138, 150),
	}),
	G2d = winter({
		clock = 17.25,
		brightness = 0.9,
		ccBrightness = -0.05,
		contrast = 0.05,
		saturation = -0.75,
		tint = hex("D2DAE6"),
		bloomIntensity = 0.3,
		atmDensity = 0.48,
		atmHaze = 2.4,
		atmGlare = 0.1,
		atmColor = hex("B7C3D6"),
		atmDecay = hex("6E7C94"),
		ambient = rgb(98, 108, 128),
		outdoor = rgb(110, 120, 142),
	}),
	G3 = winter({
		clock = 21.5,
		brightness = 1.0,
		ccBrightness = -0.04,
		contrast = 0.18,
		saturation = -0.3,
		tint = hex("BFD3FF"),
		ambient = hex("2A3550"),
		outdoor = hex("34425F"),
		bloomIntensity = 0.9,
		bloomSize = 30,
		bloomThreshold = 0.85,
		atmDensity = 0.36,
		atmHaze = 1.2,
		atmColor = hex("2C3A5C"),
		atmDecay = hex("1A2236"),
	}),
	G4 = winter({
		clock = 16.5,
		brightness = 1.4,
		ccBrightness = -0.02,
		contrast = 0.1,
		saturation = -0.25,
		tint = hex("D3E3F7"),
		bloomIntensity = 0.4,
		atmDensity = 0.38,
		atmHaze = 1.6,
		atmGlare = 0.1,
		atmColor = hex("C9D6E6"),
		atmDecay = hex("8C9AB0"),
		ambient = rgb(132, 140, 156),
		outdoor = rgb(146, 156, 174),
	}),
	-- À partir de 35,5 s : premier réchauffement très léger.
	G4Warm = winter({
		clock = 16.5,
		brightness = 1.6,
		ccBrightness = -0.01,
		contrast = 0.1,
		saturation = -0.2,
		tint = hex("E2E4EC"),
		bloomIntensity = 0.45,
		sunRays = 0.03,
		atmDensity = 0.37,
		atmHaze = 1.6,
		atmGlare = 0.15,
		atmColor = hex("D3D8E2"),
		atmDecay = hex("96A0B2"),
		ambient = rgb(138, 142, 154),
		outdoor = rgb(152, 158, 172),
	}),
	G5 = grade(G5),
	G5b = grade(G5B),
}

local function focus(at: number, blend: number, distance: number, radius: number, far: number, near: number): FocusKey
	return { at = at, blend = blend, focus = distance, radius = radius, far = far, near = near }
end

local HeritageCinematic: HeritageCinematicConfig = deepFreeze({
	SequenceId = "Heritage",
	SeenId = "Heritage",
	Duration = 45.5,
	ShortFrom = 31,
	-- §3 : « My Mother B » (plans 1 à 5, 1re note à 0,25 = M1, accord final voulu à 29,25 = M7), « Returning Hope »
	-- (plans 6 à 8, 1re note à 31,0 = M9, silence M11 de 36,75 à 38,25, fondu de sortie M13 jusqu'à 45,5).
	-- D1 = `from` de MyMotherB (0,25 par défaut), D2 = `startAt` de ReturningHope (0 par défaut) : à mesurer.
	Tracks = {
		{
			id = "MyMotherB",
			asset = "rbxassetid://9043683845",
			from = 0.25,
			to = 31.0,
			startAt = 0,
			volume = 0.5,
			fadeIn = 0,
			fadeOutAt = 30.6,
			ducks = {},
		},
		{
			id = "ReturningHope",
			asset = "rbxassetid://9045879466",
			from = 31.0,
			to = 45.5,
			startAt = 0,
			volume = 0.5,
			fadeIn = 0.05,
			fadeOutAt = 43.5,
			ducks = { { from = 36.75, down = 0.25, level = 0.12, to = 38.25, up = 0.5 } },
		},
	},
	LoadWaitSeconds = 2,
	SlowAudioDelay = 3.5,
	ResyncSeconds = 0.25,
	StallSeconds = 0.3,
	MaxStep = 0.5,
	DriftTolerance = 0.05,
	SkipHoldSeconds = 0.6,
	SkipGrace = 1,
	ExitFade = 0.5,
	ExitReveal = 0.75,
	HintSeconds = 3,
	HintFade = 0.4,
	LightResumeSeconds = 1,
	Text = { key = "Years", fallback = "Il y a 30 ans…", at = 1.0, out = 3.75, fade = 0.75 },
	Grades = GRADES,
	GradeKeys = {
		{ at = 0, grade = "G1Reveal", blend = 0 },
		{ at = 6.5, grade = "G1", blend = 1.5 }, -- révélation de la vieille photo
		{ at = 18.0, grade = "G2a", blend = 0.25 }, -- FF2 : le gris arrive pendant le flou
		{ at = 19.75, grade = "G2b", blend = 0.5 }, -- hivers : fondus sur place
		{ at = 21.25, grade = "G2c", blend = 0.5 },
		{ at = 22.75, grade = "G2d", blend = 0.5 },
		{ at = 25.0, grade = "G3", blend = 0.1 }, -- sous le noir FN1
		{ at = 31.0, grade = "G4", blend = 0.1 }, -- sous le noir FN2
		{ at = 36.0, grade = "G4Warm", blend = 0.5 },
		{ at = 39.75, grade = "G5", blend = 1.5 }, -- le soleil perce (38,25 -> 39,75)
		{ at = 42.0, grade = "G5b", blend = 0.15 },
	},
	BlackKeys = {
		{ at = 0, value = 1 },
		{ at = 5.0, value = 1 },
		{ at = 6.5, value = 0 }, -- fondu depuis le noir du plan 2
		{ at = 24.75, value = 0 },
		{ at = 25.0, value = 1 }, -- FN1
		{ at = 25.25, value = 1 },
		{ at = 25.75, value = 0 },
		{ at = 30.5, value = 0 },
		{ at = 31.0, value = 1 }, -- FN2, sur la note tenue
		{ at = 31.75, value = 0 }, -- ouverture au noir du présent
		{ at = 45.1, value = 0 },
		{ at = 45.5, value = 1 }, -- fin au noir
	},
	BlurKeys = {
		{ from = 11.75, to = 12.25 }, -- FF1
		{ from = 17.75, to = 18.25 }, -- FF2
		{ from = 35.85, to = 36.15 }, -- FF3
		{ from = 41.85, to = 42.15 }, -- FF4
		{ from = 43.1, to = 43.4 }, -- FF5
	},
	BlurMax = 20,
	VeilMax = 0.25,
	FocusKeys = {
		focus(0, 0, 40, 30, 0, 0),
		focus(10.0, 1.0, 40, 30, 0.15, 0), -- plan 2 : léger flou au loin, net sur la gare
		focus(12.0, 0, 2, 0.8, 0.6, 0.3), -- 3a
		focus(14.5, 0.75, 3, 1, 0.6, 0.3), -- 3b : suit le visage
		focus(15.25, 0, 10, 4, 0.4, 0.7), -- 3c : sur l'enfant, épaule et main floues devant
		focus(18.0, 0, 26, 20, 0.1, 0), -- 4 : presque net
		focus(25.0, 0, 11, 4, 0.5, 0.1), -- 5a
		focus(27.25, 0, 6, 3, 0.4, 0.2), -- 5b
		focus(30.0, 0.5, 2.5, 1, 0.6, 0.2), -- 5c : bascule de la poulie à la main
		focus(31.0, 0, 3, 1.2, 0.6, 0.1), -- 6a
		focus(34.25, 1.25, 1.8, 1, 0.6, 0.1), -- 6b : suit le boulon
		focus(35.9, 1.6, 3.5, 1.2, 0.6, 0.1),
		focus(36.0, 0, 4.5, 1.5, 0.5, 0), -- 7a
		focus(38.25, 0, 6, 3, 0.3, 0), -- 7b
		focus(39.75, 0, 40, 30, 0.15, 0), -- 7c, 7d
		focus(42.0, 0, 80, 60, 0, 0), -- 8a : tout est net
		focus(43.25, 0, 85, 15, 0.2, 0.4), -- 8b : sur la vitre
	},
	Framing = {
		DesignAspect = 16 / 9,
		SafeWidth = 0.44,
		SafeHeight = 0.6,
		NarrowAspect = 1.5,
		WideAspect = 2.0,
		Letterbox = 0.1,
		LetterboxWide = 0.03,
		MaxCorrectionDeg = 12,
		CorrectionRate = 5,
		FovStep = 2,
		MinFov = 20,
	},
	Zooms = {
		["3c"] = { wide = 0.92 },
		["8b"] = { narrow = 0.95, wide = 0.9 },
	},
	KeySubjects = {
		["2"] = { point = "TBarFoot" },
		["3a"] = { point = "Bolt" },
		["3b"] = { point = "EmileFace" },
		["3c"] = { point = "Child" },
		["4"] = { point = "Bench" },
		["5a"] = { point = "Lever" },
		["5b"] = { point = "Pulley" },
		["5c"] = { point = "PylonHand" },
		["6a"] = { point = "Bolt" },
		["6b"] = { point = "Bolt" },
		["7a"] = { point = "LeverHandle" },
		["7b"] = { point = "Pulley" },
		["7c"] = { point = "LineMid" },
		["8a"] = { point = "TBarFoot" },
		["8b"] = { point = "OldWindow", height = 2.6, minShare = 0.06 },
	},
	Aspects = { ["4:3"] = 4 / 3, ["16:9"] = 16 / 9, ["19.5:9"] = 19.5 / 9 },
	Tiers = {
		High = { factor = 1, lampShadows = true, lampRange = 1, dof = true },
		Medium = { factor = 0.5, lampShadows = false, lampRange = 1, dof = true },
		Low = { factor = 0.33, lampShadows = false, lampRange = 0.75, dof = false },
	},
	-- Animations R15 générées et publiées par le Studio Director (2026-12-09, MET_Sandbox). Si l'une ne se charge pas en
	-- Play (compte de publication), la sortie l'écrit et la scène garde ses poses simples (Props.PoseArm).
	Animations = {
		EmileYoung_TightenBolt = { id = "rbxassetid://88079814400421", length = 4, from = 0, to = 4 },
		EmileYoung_WaveBack = { id = "rbxassetid://120055611428383", length = 3, from = 0, to = 3 },
		EmileYoung_LookUpSmile = { id = "rbxassetid://107351889894360", length = 2, from = 0, to = 2 },
		EmileYoung_GiveTicket = { id = "rbxassetid://105339965893276", length = 2, from = 0, to = 2 },
		EmileYoung_LeanWait = { id = "rbxassetid://100369448753242", length = 3, from = 0, to = 3 },
		Child_TBarRide_Wave = { id = "rbxassetid://91302808427786", length = 3, from = 0, to = 3 },
		Skier_TBarRide = { id = "rbxassetid://95380784070011", length = 2, from = 0, to = 2 },
		EmileOld_BenchSit = { id = "rbxassetid://135558050595432", length = 6, from = 0, to = 6 },
		EmileOld_Walk = { id = "rbxassetid://90556900249765", length = 2, from = 0, to = 2 },
		EmileOld_PullLever = { id = "rbxassetid://121225008004569", length = 4, from = 0, to = 4 },
		EmileOld_StepToPylon_HandOn = { id = "rbxassetid://102536368143113", length = 4, from = 0, to = 4 },
		EmileOld_WindowWatch = { id = "rbxassetid://81863500624091", length = 4, from = 0, to = 4 },
		Player_TightenBolt = { id = "rbxassetid://111343616831276", length = 4, from = 0, to = 4 },
		Player_PullLever = { id = "rbxassetid://139522143083205", length = 4, from = 0, to = 4 },
	},
	-- §2 et §7 : qui joue quoi, quand (acteurs de client/Cinematic/HeritageScene).
	Plays = {
		{ actor = "EmileBolt", gesture = "EmileYoung_TightenBolt", from = 5.0, to = 12.0, loop = true }, -- plan 2
		{ actor = "EmileBolt", gesture = "EmileYoung_TightenBolt", from = 12.0, to = 13.75 }, -- 3a
		{ actor = "EmileBolt", gesture = "EmileYoung_LookUpSmile", from = 13.75, to = 15.25 }, -- 3b
		{ actor = "EmileBolt", gesture = "EmileYoung_WaveBack", from = 16.25, to = 17.75 }, -- 3c
		{ actor = "Child", gesture = "Child_TBarRide_Wave", from = 15.25, to = 18.0 },
		{ actor = "Skier", gesture = "Skier_TBarRide", from = 0, to = 45.5, loop = true },
		{ actor = "EmileCounter", gesture = "EmileYoung_GiveTicket", from = 18.0, to = 19.5 }, -- H1
		{ actor = "EmileCounter", gesture = "EmileYoung_LeanWait", from = 19.5, to = 21.25, loop = true }, -- H2
		{ actor = "EmileBench", gesture = "EmileOld_BenchSit", from = 22.5, to = 25.0 }, -- H4
		{ actor = "EmileNight", gesture = "EmileOld_Walk", from = 25.25, to = 26.25, loop = true }, -- 5a
		{ actor = "EmileNight", gesture = "EmileOld_PullLever", from = 26.25, to = 27.25 }, -- clac à 27,0
		{ actor = "EmileNight", gesture = "EmileOld_Walk", from = 27.75, to = 29.5, loop = true }, -- vers le mât
		{ actor = "EmileNight", gesture = "EmileOld_StepToPylon_HandOn", from = 29.5, to = 31.0 }, -- 5c
		{ actor = "PlayerArms", gesture = "Player_TightenBolt", from = 33.25, to = 36.0 }, -- 6b
		{ actor = "PlayerArms", gesture = "Player_PullLever", from = 36.0, to = 37.0 }, -- 7a, clac à 36,75
		{ actor = "Silhouette", gesture = "EmileOld_WindowWatch", from = 43.25, to = 45.5 }, -- 8b
	},
	StreamAnchors = { "TBarFoot", "Counter", "OldWindow", "LineTop", "ValleyHigh" },
})

return HeritageCinematic
