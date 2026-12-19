--!strict
-- HeritageCinematic (Config) : réglages de la cinématique « L'héritage d'Émile » v2 (DEC-109, 44 s, 6 plans FIXES) jouée à la grande réparation du téléski (DEC-108) : deux pistes de musique et leur horloge, transitions (noir ou fondu par voile), étalonnage par plan, sous-titres tapés à la machine, poses tenues des personnages (ou animations publiées), sons, particules à 3 niveaux, options de débogage. Propriétaire : lead-luau-developer.
--
-- v2 (2026-12-09, refus de la v1 par le créateur : trop de coupes, objets qui sautent, on ne comprend rien) : plan en
-- 6 plans fixes du Studio Director, « BEAUCOUP PLUS SIMPLE, avec ce qu'on a », sous-titres courts en bas de l'écran.
-- Règles : transitions = noir ou fondu de 1,0 à 1,5 s ; chaque plan dure 6 s au moins ; caméra fixe, au plus une
-- avancée très lente de 2 studs ; au plus 2 personnages à l'écran ; tout est posé et ancré SOUS le noir ou le voile
-- plein, rien n'apparaît ni ne disparaît pendant qu'un plan est visible (sauf l'action voulue, les lampes, les
-- particules). Ni ralenti, ni flou, ni recadrage automatique.
-- Fondu enchaîné : Roblox ne sait pas mêler deux images de caméra ; le « fondu » (kind = "Veil") passe par un voile
-- plein de la couleur du plan (montée, tenue de 0,1 s pendant laquelle tout change, descente).
-- Temps en SECONDES de la cinématique (0 = noir du début, 44 = fin au noir). Version courte (réglage « Cinématiques :
-- courtes ») : la même, lue à partir de ShortFrom (plans 5 et 6).
-- Règles pures : Utilities/HeritageCinematicRules (tests/unit/HeritageCinematic.spec). Lecteur : client/Cinematic/
-- HeritagePlayer ; scène : client/Cinematic/HeritageScene ; poses : client/Cinematic/Heritage/PoseRig.
-- À caler en Play : Tracks[*].from / startAt (outil MusicProbe), Poses (angles), Pull (instant du levier).

-- Abaissement de volume : de `from` (en `down` s) jusqu'à `level`, tenu, puis remonté à `to` (en `up` s).
export type Duck = { from: number, down: number, level: number, to: number, up: number }

export type Track = {
	id: string,
	asset: string, -- "rbxassetid://…" (bibliothèque sous licence de Roblox, APMOfficial)
	from: number, -- début dans la cinématique
	to: number, -- fin dans la cinématique
	startAt: number, -- position dans le morceau jouée à `from` (calage : MusicProbe)
	volume: number, -- 0..1 avant le réglage « Musique » du joueur
	fadeIn: number, -- secondes (depuis `from`, ou depuis l'arrivée tardive du son)
	fadeOutAt: number, -- début du fondu de sortie (cinématique)
	ducks: { Duck },
}

-- Étalonnage : Lighting, ColorCorrection, Bloom, SunRays, Atmosphere, vignette (effets propres à la cinématique).
export type Grade = {
	clock: number, -- Lighting.ClockTime (heures)
	brightness: number,
	exposure: number,
	ambient: Color3,
	outdoor: Color3,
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

-- Étalonnage atteint à `at`, glissé depuis le précédent pendant les `blend` secondes avant.
export type GradeKey = { at: number, grade: string, blend: number }

export type ShotCode = number
-- Plan fixe : de `from` à `to` ; `fov` = angle de vue vertical (nil : calculé par la scène, plan 6) ; `push` = avancée
-- lente de la caméra (studs, 2 au plus, coupée par « réduire les mouvements »).
export type Shot = { code: ShotCode, from: number, to: number, title: string, fov: number?, push: number }

-- Transition centrée sur `at` : montée de `out` s, tenue de `hold` s (tout change ici), descente de `inn` s.
-- "Black" : noir ; "Veil" : voile plein de couleur `color` (fondu enchaîné simulé).
export type TransitionKind = "Black" | "Veil"
export type Transition = { at: number, kind: TransitionKind, color: Color3?, out: number, hold: number, inn: number }

-- Sous-titre : la bande entre en fondu à `at`, le texte se tape à partir de `at + TypeDelay`, tout sort en fondu à
-- `out`. Texte : Strings.Cinematic.Heritage[key] (anglais : Strings.CinematicEnglish.Heritage), sinon fr / en ici.
export type Subtitle = { key: string, at: number, out: number, fr: string, en: string }

export type TypeClick = { sound: string, volume: number, pitch: number } -- clé de UI/FeedbackSounds

-- Bruitages (demande du créateur, 2026-12-09) : calés sur l'horloge de la musique, SOUS la musique (discrets).
-- Bus : « Effects » = réglage « Effets » du joueur ; « Ambience » = réglage « Ambiance », et coupé aussi quand « Effets »
-- est à 0 (un seul geste coupe tous les bruitages).
export type FoleyBus = "Effects" | "Ambience"
-- Son : `volume` 0..1 avant le réglage du joueur ; `startAt` : position de départ dans le fichier ; `length` : durée
-- jouée (cinématique), terminée par un fondu de `fadeOut` s (nil : jusqu'au bout du fichier) ; `voices` : voix
-- simultanées (réserve, 1 par défaut) ; `loop` : nappe en boucle (voir FoleyBeds).
export type FoleySound = {
	asset: string,
	volume: number,
	bus: FoleyBus,
	loop: boolean?,
	startAt: number?,
	length: number?,
	fadeOut: number?,
	voices: number?,
}
-- Coup ponctuel à `at` (temps de la cinématique), hauteur `pitch` (1 par défaut, variée à la main : pas de hasard).
export type FoleyHit = { at: number, sound: string, pitch: number? }
-- Nappe en boucle : gain 0..1 interpolé entre les clés (0 avant la 1re et après la dernière).
export type FoleyKey = { at: number, gain: number }
export type FoleyBed = { sound: string, keys: { FoleyKey } }

export type FramingConfig = {
	Letterbox: number, -- bandes noires (part de la hauteur) en 16/9 et 4/3
	LetterboxWide: number, -- sur les écrans de 2:1 et plus
	WideAspect: number,
	SafeShare: number, -- les sujets restent dans les 60 % centraux de la largeur (sûr en 4/3)
}

export type TierName = "High" | "Medium" | "Low"
export type Tier = { factor: number, lampShadows: boolean, lampRange: number, dof: boolean }

-- Geste animé publié (mode « Anim ») : identifiant et fenêtre jouée (secondes de l'animation ; recalage par
-- TimePosition, jamais en régénérant l'animation).
-- `assetId` (DEC-115, animations Blender de l'Art) : identifiant numérique publié ; > 0 passe avant `id`, 0 = pas publié.
export type Animation = { id: string, length: number, from: number, to: number, assetId: number? }

-- DEC-115 : Steve jeune serre le boulon avec l'animation Blender de l'Art (EmileYoung_TightenBolt.rbxm, Action, 4 s en
-- boucle propre), active dès que Animations[Gesture].assetId > 0 ; sinon ancien geste (poses ou ancienne animation).
-- Steve est posé pour que le boulon soit à `BoltOffset` de ses pieds (repère du personnage : +X droite, +Y haut, -Z
-- devant ; valeur de la scène Blender : 0,6 à droite, 3,35 de haut, 2 devant) ; s'il faut le monter de plus de
-- `CrateMin` studs, une caisse est posée sous ses pieds.
-- Clé TENUE (test PS5 du créateur, 2026-12-10 : « l'objet tenu ne fait pas une utilisation réaliste » ; l'ancienne
-- soudure à RightHand était ré-ancrée chaque seconde par la scène et ne suivait plus la main) : recalculée à chaque
-- image (Utilities/HeldItemRules) : repère Grip de la clé dans la paume, axe Grip -> Jaw vers le boulon. En pose
-- calculée, la main vise le point de prise : à la longueur de la clé du boulon, côté personnage, `KeyRise` studs
-- au-dessus (`PlayerKeyRise` pour l'avatar du joueur, mains plus grosses). Paume à moins de `KeyMinAim` x longueur du
-- boulon : la clé part à l'horizontale vers l'avant de Steve. Play du 2026-12-10 : `BoltOffset` est la place de la MAIN
-- dans le geste animé ; Steve est reculé de la longueur de la clé (HeldItemRules.ReachTarget) pour que la clé, tenue à
-- l'horizontale, touche le boulon.
-- Après le serrage (2026-12-10, EmileYoung_LeanRiseLookLine de l'Art) : `After` joué de AfterFrom à AfterTo (4 s,
-- vitesse naturelle), Steve se penche, se relève et regarde la ligne du téléski ; dernière pose (4,0 s) tenue.
-- Actif seulement avec le serrage Blender et un identifiant publié ; les cliquets du plan 2 pendant ce geste se taisent
-- (HeritageCinematicRules.FoleyMuted). AfterFrom = From + 4 : fin d'une boucle propre du serrage.
export type BoltR15Config = {
	Gesture: string,
	From: number,
	To: number,
	After: string,
	AfterFrom: number,
	AfterTo: number,
	BoltOffset: Vector3,
	CrateMin: number,
	KeyRise: number,
	PlayerKeyRise: number,
	KeyMinAim: number,
}
-- Plan 3 (test PS5 du 2026-12-12 : « Steve debout à travers le banc ») : Steve âgé ASSIS par l'animation R15 de l'Art
-- (Sit_R15, la même que les visiteurs assis : Config/CharacterRigs.Clips.Sit ; bassin non déplacé, cuisses à
-- l'horizontale, mains sur les cuisses), en boucle de `From` à `To`. La scène pose ses hanches réelles (lues sur les
-- articulations animées) sur le repère Seat_1 du banc ; si le geste n'est pas chargé ou si ses cuisses font moins de
-- `MinThighDeg` degrés avec le buste au moment du plan 3, repli : pose assise calculée (PoseRig.SolveSit).
export type BenchR15Config = { Gesture: string, From: number, To: number, MinThighDeg: number }
-- Plan 2 (Play du 2026-12-10 : caméra qui cadrait mal Steve) : caméra CALCULÉE sur le modèle réel (racine et tête de
-- Steve, boulon), plus de coordonnées en dur. Steve de trois quarts face : la caméra est à `Yaws[i]` degrés de l'avant
-- de Steve (+ : son côté droit, celui de la clé ; essais dans l'ordre jusqu'au premier point de vue dégagé), à
-- `Distance` studs (à plat) du point visé, `Rise` studs au-dessus du centre de sa tête. Point visé : de la tête (0) au
-- boulon (1) selon `Aim`. Angle de vue : le plus petit (entre MinFov et MaxFov) qui garde dans l'image le haut de la tête
-- (+HeadRoom), les mains sous le boulon (-HandRoom) et le regard (`GazeLead` studs au-delà du boulon dans l'axe
-- tête -> boulon), dans `SafeHeight` de la hauteur et Framing.SafeShare de la largeur (16/9).
export type BoltCameraConfig = {
	Yaws: { number },
	Distance: number,
	Rise: number,
	Aim: number,
	HeadRoom: number,
	HandRoom: number,
	GazeLead: number,
	SafeHeight: number,
	MinFov: number,
	MaxFov: number,
}
-- File d'attente du plan 1 (DEC-115 : vrais personnages R15) : les MÊMES personnages que les visiteurs
-- (Characters/R15Rig, gabarits de Config/CharacterRigs, sans bonnet ni masque), animation `Clip` (repli Idle), sur
-- leurs skis, tournés vers la gare. Le i-e est à First + (stagger si i pair, 0, -(i - 1) × Step) dans le repère du
-- kit ; son animation démarre décalée de (i - 1) × Phase s (pas de foule synchronisée). `Count` : jamais plus que les
-- 4 skieurs d'avant.
export type QueueConfig = {
	Count: number,
	Appearances: { number },
	Clip: string,
	First: Vector3,
	Step: number,
	Stagger: number,
	Phase: number,
}
-- Plan 1 : caméra large FIXE, dans le repère du kit (LookVector vers l'aval : -Z = aval, +X = gauche de la ligne vue
-- depuis l'aval). `From` = place de la caméra, `Look` = point regardé (studs).
export type WideCameraConfig = { From: Vector3, Look: Vector3 }
-- Calendrier du mode « Anim » : l'acteur joue le geste de `from` à `to` à vitesse naturelle (to - from = longueur de la
-- fenêtre) ; `pingpong` : aller-retour ; `hold` : pose tenue (temps de l'animation). Avant sa 1re entrée, 1re pose.
export type Play = {
	actor: string,
	gesture: string,
	from: number,
	to: number,
	loop: boolean?,
	pingpong: boolean?,
	hold: number?,
}

-- Pose tenue (mode « Pose », par défaut) : rotations des Motor6D en DEGRÉS (x, y, z) dans le repère de l'articulation
-- (R15 : x positif = membre vers l'avant, buste et tête vers l'arrière). Articulations absentes : pose droite.
export type PoseDef = { [string]: { number } }
export type ActorMode = "Pose" | "Anim"

-- Geste de serrage (clé à cliquet) : balayage horizontal du bras droit, A·cos(2π(t − origin)/period), monté en douceur
-- de `from` à from + 0,4 et éteint en 0,4 s après `to` ; un clic de clé à chaque retour au maximum.
export type Stroke = { from: number, to: number, origin: number, period: number, amplitude: number }

export type HeritageCinematicConfig = {
	SequenceId: string,
	SeenId: string, -- indicateur « déjà vu » (Config/Cinematics.SeenIds), écrit par le SERVEUR à la réparation
	Duration: number,
	ShortFrom: number, -- version courte : lecture à partir de cet instant (plans 5 et 6)
	Tracks: { Track },
	LoadWaitSeconds: number,
	SlowAudioDelay: number,
	ResyncSeconds: number,
	StallSeconds: number,
	MaxStep: number,
	DriftTolerance: number,
	SkipHoldSeconds: number,
	SkipGrace: number,
	ExitFade: number,
	ExitReveal: number,
	HintSeconds: number,
	HintFade: number,
	LightResumeSeconds: number,
	Shots: { Shot },
	MinShotSeconds: number,
	MaxPush: number,
	Transitions: { Transition },
	Grades: { [string]: Grade },
	GradeKeys: { GradeKey },
	Subtitles: { Subtitle },
	SubtitleFade: number, -- fondu de la bande (entrée) et de la ligne (sortie)
	SubtitleBand: number, -- opacité de la bande sombre (0,4 = 40 %)
	SubtitleMinPx: number, -- taille de police minimale (px) à 720p et sur téléphone
	SubtitlePx720: number, -- taille de police à 720p (mise à l'échelle de l'écran)
	SubtitleMinSeconds: number, -- chaque ligne reste au moins ce temps
	TypeDelay: number, -- le texte commence à se taper après l'entrée de la bande
	TypeRate: number, -- caractères par seconde
	TypePause: number, -- pause après « , » et « … »
	TypeHold: number, -- la ligne complète reste au moins ce temps avant de sortir
	TypeClicks: { TypeClick },
	TypePitchJitter: number, -- hauteur au hasard de 1 ± jitter
	TypeClickFrames: number, -- au plus un clic toutes les N images
	TypeDuck: number, -- part du volume de la musique gardée pendant que la ligne se tape
	Cues: { { at: number, sound: string } }, -- sons (clés de Config/CinematicShots.Sounds)
	FoleySounds: { [string]: FoleySound },
	Foley: { FoleyHit },
	FoleyBeds: { FoleyBed },
	FoleyLate: number, -- un coup en retard de plus de ça (saut, reprise, image lente) n'est pas joué
	Framing: FramingConfig,
	Aspects: { [string]: number },
	Tiers: { [TierName]: Tier },
	Animations: { [string]: Animation },
	BoltR15: BoltR15Config,
	BenchR15: BenchR15Config,
	BoltCamera: BoltCameraConfig,
	Queue: QueueConfig,
	WideCamera: WideCameraConfig,
	Plays: { Play },
	ActorModes: { [string]: ActorMode },
	Poses: { [string]: PoseDef },
	Breath: { amplitude: number, period: number }, -- léger balancement du buste (degrés, secondes)
	Strokes: { [string]: Stroke },
	Pull: { from: number, to: number }, -- le levier passe de « Marche » à « Arrêt » ; la lampe s'éteint à `to`
	Lamps: { count: number, side: number, first: number, step: number, from: number, interval: number },
	Gold: { from: number, to: number },
	SilhouetteFade: { from: number, to: number },
	StreamAnchors: { string },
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

local GRADES: { [string]: Grade } = {
	-- Plans 1 et 2 : le passé, photo dorée.
	G1 = grade({}),
	-- Plan 3 : les hivers vides, gris désaturé, sans soleil.
	G2 = grade({
		clock = 15.0,
		brightness = 1.0,
		exposure = 0,
		ccBrightness = -0.02,
		contrast = 0.05,
		saturation = -0.7,
		tint = hex("DCE2EA"),
		bloomIntensity = 0.3,
		sunRays = 0,
		atmDensity = 0.5,
		atmHaze = 2.8,
		atmGlare = 0,
		atmColor = hex("CDD6E0"),
		atmDecay = hex("8E99A6"),
		ambient = rgb(118, 126, 138),
		outdoor = rgb(130, 138, 150),
		vignette = 0,
	}),
	-- Plan 4 : la dernière nuit, bleue ; la lampe de la cabane est la seule source chaude.
	G3 = grade({
		clock = 21.5,
		brightness = 1.0,
		exposure = 0.3, -- v3 : nuit lisible après l extinction de la lampe (Studio Director)
		ccBrightness = -0.04,
		contrast = 0.18,
		saturation = -0.3,
		tint = hex("BFD3FF"),
		ambient = hex("4A5A80"),
		outdoor = hex("5A6C94"),
		bloomIntensity = 0.45,
		bloomSize = 30,
		bloomThreshold = 0.85,
		sunRays = 0,
		atmDensity = 0.36,
		atmHaze = 1.2,
		atmGlare = 0,
		atmColor = hex("2C3A5C"),
		atmDecay = hex("1A2236"),
		vignette = 0,
	}),
	-- Plan 5 : le présent, lumière de jour froide…
	G4 = grade({
		clock = 16.5,
		brightness = 1.4,
		exposure = 0,
		ccBrightness = -0.02,
		contrast = 0.1,
		saturation = -0.25,
		tint = hex("D3E3F7"),
		bloomIntensity = 0.4,
		sunRays = 0,
		atmDensity = 0.38,
		atmHaze = 1.6,
		atmGlare = 0.1,
		atmColor = hex("C9D6E6"),
		atmDecay = hex("8C9AB0"),
		ambient = rgb(132, 140, 156),
		outdoor = rgb(146, 156, 174),
		vignette = 0,
	}),
	-- … qui se réchauffe quand les lampes s'allument.
	G4Warm = grade({
		clock = 16.5,
		brightness = 1.9,
		ccBrightness = 0.01,
		contrast = 0.12,
		saturation = -0.05,
		tint = hex("F2E6D6"),
		bloomIntensity = 0.6,
		sunRays = 0.08,
		atmDensity = 0.36,
		atmHaze = 1.6,
		atmGlare = 0.3,
		atmColor = hex("E6DCCB"),
		atmDecay = hex("A89880"),
		ambient = rgb(146, 138, 130),
		outdoor = rgb(166, 158, 148),
		vignette = 0,
	}),
	-- Plan 6 : la station revit, or chaud.
	G5 = grade({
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
		vignette = 0.15,
	}),
}

-- Transition de plan : noir (1 s de chaque côté) ou voile (0,7 s de chaque côté), tenue de 0,1 s au milieu.
local function black(at: number): Transition
	return { at = at, kind = "Black", out = 0.95, hold = 0.1, inn = 0.95 }
end

local function veil(at: number, color: string): Transition
	return { at = at, kind = "Veil", color = hex(color), out = 0.7, hold = 0.1, inn = 0.7 }
end

local HeritageCinematic: HeritageCinematicConfig = deepFreeze({
	SequenceId = "Heritage",
	SeenId = "Heritage",
	Duration = 44,
	ShortFrom = 31,
	-- « My Mother B » (plans 1 à 4, 1re note à 0,25), « Returning Hope » (plans 5 et 6, sur la sortie du noir à 31).
	Tracks = {
		{
			id = "MyMotherB",
			asset = "rbxassetid://9043683845",
			from = 0.25,
			to = 31.0,
			startAt = 0,
			volume = 0.5,
			fadeIn = 0,
			fadeOutAt = 30.0,
			ducks = {},
		},
		{
			id = "ReturningHope",
			asset = "rbxassetid://9045879466",
			from = 31.0,
			to = 44.0,
			startAt = 0,
			volume = 0.5,
			fadeIn = 0.05,
			fadeOutAt = 42.5,
			ducks = {},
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
	Shots = {
		{ code = 1, from = 0, to = 8, title = "La station de Marcel", fov = 50, push = 1.5 },
		{ code = 2, from = 8, to = 15, title = "Marcel au boulon", fov = 45, push = 1.0 },
		{ code = 3, from = 15, to = 23, title = "Le banc", fov = 45, push = 1.0 },
		{ code = 4, from = 23, to = 31, title = "Le levier", fov = 55, push = 0.8 },
		{ code = 5, from = 31, to = 38, title = "A toi", fov = 50, push = 1.0 },
		{ code = 6, from = 38, to = 44, title = "La station revit", fov = nil, push = 1.5 },
	},
	MinShotSeconds = 6,
	MaxPush = 2,
	Transitions = {
		{ at = 0, kind = "Black", out = 0, hold = 0, inn = 1.5 }, -- ouverture du noir
		veil(8, "EFE2C6"), -- or, vers Émile au boulon
		veil(15, "C9C6BF"), -- de l'or au gris
		black(23), -- vers la nuit
		black(31), -- vers le présent
		veil(38, "F1E3CB"), -- vers la station qui revit
		{ at = 44, kind = "Black", out = 1.5, hold = 0, inn = 0 }, -- fin au noir
	},
	Grades = GRADES,
	-- Chaque étalonnage change sous la tenue de la transition (0,1 s), sauf le réchauffement voulu du plan 5.
	GradeKeys = {
		{ at = 0, grade = "G1", blend = 0 },
		{ at = 15.05, grade = "G2", blend = 0.1 },
		{ at = 23.05, grade = "G3", blend = 0.1 },
		{ at = 31.05, grade = "G4", blend = 0.1 },
		{ at = 37.0, grade = "G4Warm", blend = 1.8 }, -- les lampes s'allument (35,2 -> 37,0)
		{ at = 38.05, grade = "G5", blend = 0.1 },
	},
	-- Textes validés par le créateur (2026-12-09), 4 lignes, pas de 5e.
	Subtitles = {
		{
			key = "Sub1",
			at = 1.0,
			out = 6.65,
			fr = "Il y a 30 ans, Marcel faisait vivre cette station.",
			en = "Thirty years ago, Marcel kept this resort alive.",
		},
		{
			key = "Sub2",
			at = 15.75,
			out = 21.4,
			fr = "Puis, hiver après hiver, les skieurs ne sont plus venus.",
			en = "Then, winter after winter, the skiers stopped coming.",
		},
		{
			key = "Sub3",
			at = 24.05,
			out = 29.4,
			fr = "Un soir, il a tout arrêté.",
			en = "One evening, he shut it all down.",
		},
		{
			key = "Sub4",
			at = 32.0,
			out = 36.65,
			fr = "Aujourd'hui, c'est à toi de la faire revivre.",
			en = "Today, it's your turn to bring it back to life.",
		},
	},
	SubtitleFade = 0.6,
	SubtitleBand = 0.4,
	SubtitleMinPx = 22,
	SubtitlePx720 = 26,
	SubtitleMinSeconds = 3.5,
	TypeDelay = 0.2,
	TypeRate = 28,
	TypePause = 0.25,
	TypeHold = 2.5,
	-- Clic de machine à écrire : sons DÉJÀ relevés dans UI/FeedbackSounds (tic très léger, coup de bois aigu), aucun
	-- son d'un autre jeu. À remplacer par un clic de la bibliothèque gratuite de Roblox si le créateur en choisit un.
	TypeClicks = {
		{ sound = "UiMove", volume = 0.35, pitch = 1.0 },
		{ sound = "UiMove", volume = 0.3, pitch = 0.97 },
		{ sound = "UiMove", volume = 0.3, pitch = 1.03 },
	},
	TypePitchJitter = 0.02, -- hauteur finale toujours entre 0,95 et 1,05 (demande du créateur)
	TypeClickFrames = 2,
	TypeDuck = 0.9,
	-- Ponctuations de l'ancienne liste (sons d'interface en repli, Config/CinematicShots.Sounds). Clé, levier, banc,
	-- lampes et moteur sont passés aux bruitages ci-dessous (2026-12-09).
	Cues = {
		{ at = 2.0, sound = "HeritageBell" }, -- cloche de remontée de la station vivante
		{ at = 35.2, sound = "HeritageShimmer" }, -- poudre dorée
		-- 40,0 s « HeritageCheer » retiré (créateur, 2026-12-09 : « petit bruit insatisfaisant » sur la dernière image).
	},
	-- Bruitages : sons GRATUITS de la bibliothèque de Roblox (ProSoundEffects), relevés par le Studio Director le
	-- 2026-12-09. Volumes bas : la musique (0,5) reste devant. Instants vérifiés par HeritageCinematic.spec (bon plan,
	-- coups de clé sur les retours du geste, lampes, levier, rien après la fin). À régler à l'oreille en Play.
	FoleySounds = {
		Ratchet = { asset = "rbxassetid://9118046636", volume = 0.3, bus = "Effects", length = 0.8, fadeOut = 0.15 },
		Wind = { asset = "rbxassetid://9113286969", volume = 0.18, bus = "Ambience", loop = true },
		BenchCreak = { asset = "rbxassetid://9120829478", volume = 0.3, bus = "Effects", length = 2.0, fadeOut = 0.5 },
		LeverClack = { asset = "rbxassetid://9117881523", volume = 0.38, bus = "Effects", length = 1.2, fadeOut = 0.3 },
		SwitchOff = { asset = "rbxassetid://9117028855", volume = 0.28, bus = "Effects", length = 0.6, fadeOut = 0.1 },
		LampClick = {
			asset = "rbxassetid://9117029050",
			volume = 0.22,
			bus = "Effects",
			length = 0.5,
			fadeOut = 0.1,
			voices = 2,
		},
		-- Moteur du téléski qui part : seulement le début du fichier, fondu de sortie.
		MotorStart = {
			asset = "rbxassetid://9113910518",
			volume = 0.28,
			bus = "Effects",
			startAt = 0,
			length = 3.6,
			fadeOut = 1.6,
		},
	},
	Foley = {
		-- Plan 2 : Émile serre le boulon, un cliquet à chaque retour du geste (Strokes.EmileBolt, origine 7,6, 1,6 s).
		{ at = 9.2, sound = "Ratchet", pitch = 1.0 },
		{ at = 10.8, sound = "Ratchet", pitch = 0.97 },
		{ at = 12.4, sound = "Ratchet", pitch = 1.03 },
		{ at = 14.0, sound = "Ratchet", pitch = 0.99 },
		-- Plan 3 : le banc craque quand le voile se lève sur Émile âgé.
		{ at = 15.3, sound = "BenchCreak", pitch = 1.0 },
		-- Plan 4 : le « clac » du levier (Pull.to), puis le petit clic de l'interrupteur de la lampe qui s'éteint.
		{ at = 27.45, sound = "LeverClack", pitch = 1.0 },
		{ at = 27.5, sound = "SwitchOff", pitch = 1.0 },
		-- Plan 5 : le joueur serre le boulon (Strokes.Player), puis les lampes s'allument une à une (Lamps).
		{ at = 33.6, sound = "Ratchet", pitch = 1.02 },
		{ at = 35.2, sound = "Ratchet", pitch = 0.98 },
		{ at = 35.2, sound = "LampClick", pitch = 1.0 },
		{ at = 35.65, sound = "LampClick", pitch = 1.05 },
		{ at = 36.1, sound = "LampClick", pitch = 0.97 },
		{ at = 36.55, sound = "LampClick", pitch = 1.08 },
		{ at = 37.0, sound = "LampClick", pitch = 1.02 },
		-- Plan 5 -> 6 : la machinerie du téléski redémarre sous le voile.
		{ at = 37.5, sound = "MotorStart", pitch = 1.0 },
	},
	FoleyBeds = {
		-- Vent d'hiver : plans 3 et 4 surtout (plus fort la nuit), un souffle dans le plan 5, éteint quand le moteur part.
		{
			sound = "Wind",
			keys = {
				{ at = 14.3, gain = 0 },
				{ at = 15.8, gain = 0.8 },
				{ at = 22.6, gain = 0.8 },
				{ at = 23.6, gain = 1 },
				{ at = 30.2, gain = 1 },
				{ at = 31.0, gain = 0.45 },
				{ at = 32.0, gain = 0.35 },
				{ at = 37.2, gain = 0.35 },
				{ at = 38.4, gain = 0 },
			},
		},
	},
	FoleyLate = 0.15,
	Framing = { Letterbox = 0.1, LetterboxWide = 0.03, WideAspect = 2.0, SafeShare = 0.6 },
	Aspects = { ["4:3"] = 4 / 3, ["16:9"] = 16 / 9, ["19.5:9"] = 19.5 / 9 },
	Tiers = {
		High = { factor = 1, lampShadows = true, lampRange = 1, dof = true },
		Medium = { factor = 0.5, lampShadows = false, lampRange = 1, dof = true },
		Low = { factor = 0.33, lampShadows = false, lampRange = 0.75, dof = false },
	},
	-- Animations R15 générées et publiées par le Studio Director (2026-12-09). Faites sur le mannequin standard de
	-- Studio : sur nos rigs rigides, des articulations ont paru fausses au créateur. Mode « Anim » seulement (option de
	-- débogage `anims = true`, ou ActorModes) ; par défaut, poses tenues (Poses).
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
		-- DEC-115 : animation Blender de l'Art ; assetId à remplir par le Studio Director après la publication (0 : repli).
		EmileYoung_TightenBolt_R15 = { id = "", assetId = 128478092070557, length = 4, from = 0, to = 4 },
		-- Fiche import-animations-r15-2026-12-10 : publié par le Studio Director (Approved). Ne revient pas au repos.
		EmileYoung_LeanRiseLookLine_R15 = { id = "", assetId = 92360780603140, length = 4, from = 0, to = 4 },
		-- 2026-12-12 : Sit_R15 de l'Art (= Config/CharacterRigs.Clips.Sit, contrôlé par HeritageCinematic.spec).
		EmileOld_Sit_R15 = { id = "", assetId = 96784273433210, length = 4, from = 0, to = 4 },
	},
	BenchR15 = {
		Gesture = "EmileOld_Sit_R15",
		From = 14.0, -- lancé avant le fondu du plan 3 (15 s), comme l'ancien geste assis (Plays, EmileBench)
		To = 23.0,
		MinThighDeg = 45, -- assis : cuisses à 85° du buste dans le geste ; debout : 0°
	},
	BoltR15 = {
		Gesture = "EmileYoung_TightenBolt_R15",
		From = 7.0, -- même fenêtre que l'ancien geste (Plays, EmileBolt), en boucle
		To = 15.5,
		After = "EmileYoung_LeanRiseLookLine_R15",
		AfterFrom = 11.0, -- serrage vu de 8 à 11 s (fin de sa 1re boucle de 4 s), puis il se penche et regarde la ligne
		AfterTo = 15.0, -- pose finale (4,0 s) atteinte à la coupe vers le plan 3
		BoltOffset = Vector3.new(0.6, 3.35, -2),
		CrateMin = 0.25,
		KeyRise = 0.35,
		PlayerKeyRise = 0.55,
		KeyMinAim = 0.6,
	},
	BoltCamera = {
		Yaws = { 40, -40, 28, -28, 55 },
		Distance = 7.5,
		Rise = 0.3,
		Aim = 0.45,
		HeadRoom = 1.0,
		HandRoom = 0.5,
		GazeLead = 1.0,
		SafeHeight = 0.75,
		MinFov = 26,
		MaxFov = 45,
	},
	-- Test PS5 du 2026-12-14 : la clé de Steve à inspecter (caisse de Config/StartKit.KeyCrate, à gauche de la ligne)
	-- était cachée par les 3e et 4e skieurs, sur la ligne de vue du plan 1 (elle croise l'axe vers 18 studs en aval).
	-- File de 3 skieurs, plus serrée et plus près de la ligne : tous à plus de 2 studs de cette ligne de vue
	-- (HeritageCinematic.spec). Le 1er garde sa place (8 studs en aval de la poulie).
	Queue = {
		Count = 3,
		Appearances = { 1, 2, 4 },
		Clip = "Queue",
		First = Vector3.new(2, 0, -8),
		Step = 2.6,
		Stagger = 1.4,
		Phase = 0.9,
	},
	WideCamera = { From = Vector3.new(-13, 7.5, -30), Look = Vector3.new(0, 3, 2) },
	-- Mode « Anim » : chaque piste démarre AVANT le fondu de son plan (0,3 s au moins), à vitesse naturelle.
	Plays = {
		{ actor = "EmileBolt", gesture = "EmileYoung_TightenBolt", from = 7.0, to = 15.5, pingpong = true },
		{ actor = "EmileBench", gesture = "EmileOld_BenchSit", from = 14.0, to = 23.0, hold = 5.9 },
		{ actor = "EmileLever", gesture = "EmileOld_PullLever", from = 25.4, to = 29.4 },
		{ actor = "Player", gesture = "Player_TightenBolt", from = 30.7, to = 38.0, pingpong = true },
	},
	ActorModes = { EmileBolt = "Pose", EmileBench = "Pose", EmileLever = "Pose", Player = "Pose", Silhouette = "Pose" },
	-- Poses tenues. Le bras droit qui atteint le boulon ou la poignée, et les jambes assises, sont CALCULÉS par
	-- PoseRig (cinématique directe : la main tombe sur le repère, les hanches sur l'assise, les pieds au sol).
	Poses = {
		Stand = { LeftShoulder = { 3, 0, -3 }, RightShoulder = { 3, 0, 3 } },
		BoltReach = {
			Waist = { -12, 0, 0 },
			Neck = { -18, 0, 0 },
			LeftShoulder = { 50, 0, -6 },
			LeftElbow = { 35, 0, 0 },
			RightElbow = { 20, 0, 0 },
			LeftHip = { 6, 0, 0 },
			RightHip = { 6, 0, 0 },
			LeftKnee = { -10, 0, 0 },
			RightKnee = { -10, 0, 0 },
			LeftAnkle = { 4, 0, 0 },
			RightAnkle = { 4, 0, 0 },
		},
		Sit = {
			Waist = { -8, 0, 0 },
			Neck = { -14, 0, 0 },
			LeftShoulder = { 28, 0, -4 },
			RightShoulder = { 28, 0, 4 },
			LeftElbow = { 55, 0, 0 },
			RightElbow = { 55, 0, 0 },
		},
		LeverReach = {
			Waist = { -6, 0, 0 },
			Neck = { -6, 0, 0 },
			LeftShoulder = { 8, 0, -4 },
			LeftElbow = { 10, 0, 0 },
			RightElbow = { 12, 0, 0 },
		},
		Silhouette = { Neck = { -4, 0, 0 }, LeftShoulder = { 6, 0, -3 }, RightShoulder = { 6, 0, 3 } },
	},
	Breath = { amplitude = 1.2, period = 3.6 },
	Strokes = {
		EmileBolt = { from = 7.6, to = 15.6, origin = 7.6, period = 1.6, amplitude = 10 },
		Player = { from = 32.0, to = 35.2, origin = 32.0, period = 1.6, amplitude = 10 },
	},
	Pull = { from = 27.0, to = 27.45 },
	Lamps = { count = 5, side = 7, first = 8, step = 12, from = 35.2, interval = 0.45 },
	Gold = { from = 35.0, to = 37.0 },
	SilhouetteFade = { from = 41.6, to = 42.2 },
	StreamAnchors = { "Kit", "Bench", "Window" },
})

return HeritageCinematic
