--!strict
-- ChestArena (Config) : réglages de l'arène 3D d'ouverture des coffres « grotte de glace » (DEC-133 ; mise en scène DEC-188 et DEC-189) : position cachée, noms des modèles de l'Art et repères de secours, caméra, couleurs de palier, horaire par rareté (chute, tension, montée des couleurs, fausse fin, sommet au-dessus des nuages, portes), compteur « 1 sur X », faux bug (coupé), version enchaînée d'un lot, « Passer », particules, sons par moment (clés vides en attendant les envois), son de l'objet calé sur son impact mesuré, vibrations, peau du coffre (pose et cadrage ChestFit, teintes SkinCycles) et sa brillance (Aura, AuraBudget), textes de l'arène. Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; règles : Utilities/ChestArenaRules ; scène : client/ChestArena ; pilote :
-- client/Controllers/ChestArenaController. Storyboard accepté : docs/design/STORYBOARD_COFFRES_brouillon_2026-12-15.md ;
-- croquis : docs/design/croquis-coffres-2026-12-16.png ; vidéos de référence : docs/design/COFFRE_UNIQUE_proposition
-- _2026-12-16.md §1 et §1 bis (idées de mise en scène seulement, rien de copié).
--
-- Choix (DEC-188, 16/12) :
-- - Durées de la CHUTE du coffre jusqu'à l'objet montré : Commun ~4 s, Rare ~5, Épique ~7, Légendaire ~12, Mythique
--   ~20, Divin et Limited ~40 (Story.*.reveal, comptées depuis Trunk.dropStart). Même début pour tous : chute, tension,
--   tremblements ; personne ne devine la rareté avant le 1er palier.
-- - 3 séquences : A courte (Commun, Rare, Épique) ; B « la montée » avec fausse fin (Légendaire, Mythique) ; C changement
--   de monde : la grotte se brise, sommet au-dessus des nuages, choix d'une porte (Divin, Limited).
-- - La montée : AUCUNE marche ; les murs de la grotte prennent la couleur de chaque palier (une couleur domine tout
--   l'écran), plus de lumière, de particules, de vibration à chaque palier. Couleurs : celles des raretés du jeu
--   (Config/Rarities, DEC-097 point 2 : Commun vert, Rare bleu, Épique violet, Légendaire or, Mythique rouge, Divin
--   irisé, Limited violet), pour que la grotte et la carte de l'objet disent la même chose.
-- - Rendu refait (le créateur a jugé laides la lueur après ouverture et les étoiles) : ni bulle de lumière, ni colonne,
--   ni rayons en étoile, ni blanc qui sature l'écran. Lumière par en dessous, noir autour, couleur du palier ; des
--   particules (éclats de glace, neige soufflée, étincelles de la couleur) plutôt que des halos.

local Rarities = require(script.Parent.Rarities)
local RarityFx = require(script.Parent.RarityFx)
local Types = require(script.Parent.Parent.Types.ChestArena)

type TrunkTimes = Types.TrunkTimes

export type MarkerSet = {
	ChestSpot: CFrame,
	RingCenter: CFrame,
	BurstOrigin: CFrame,
	HaloCenter: CFrame,
	CameraStart: CFrame,
	CameraChest: CFrame,
	CameraZoom: CFrame,
	PedestalLight: CFrame,
	DustEmitter_1: CFrame,
	DustEmitter_2: CFrame,
}

export type LookColors = {
	cave: Color3,
	floor: Color3,
	deep: Color3,
	crystal: Color3,
	clearIce: Color3,
	pedStone: Color3,
	pedIce: Color3,
	key: Color3,
	rimL: Color3,
	rimR: Color3,
	fill: Color3,
	dust: Color3,
	grade: Color3, -- teinte du ColorCorrection de la scène
}

export type Cycle = { colors: { Color3 }, period: number }

-- Pose et cadrage des coffres par rareté (DEC-160 point 6).
export type ChestFitSpec = {
	fill: number, -- part du demi-champ occupée au plus par le coffre (caisse + couvercle ouvert), au champ le plus serré
	minAspect: number, -- format le plus étroit cadré (largeur / hauteur)
	maxAspect: number, -- format le plus large pris en compte (16:9)
	maxPull: number, -- recul maximal de CameraChest (studs)
	pullStep: number, -- pas de la recherche du recul (studs)
	maxReach: number, -- distance horizontale maximale à l'axe du coffre, couvercle compris
	maxTop: number, -- hauteur maximale, couvercle ouvert compris (cadre de CameraChest)
	minBottom: number, -- point le plus bas permis du couvercle ouvert
	minScale: number, -- jamais plus petit (un coffre trop grand est signalé, pas écrasé)
	lidOvershoot: number, -- dépassement de l'ouverture (OutBack ≈ 10 %) : LidOpenDeg × lidOvershoot
	sweepSteps: number, -- angles testés de 0 à l'ouverture maximale
}

-- Brillance des coffres par rareté (couches de particules sur la peau). `source` : "Metal" (ferrures), "Body" (surface
-- de la boîte), "Center" (point au centre). `idle` / `open` : particules par seconde coffre posé / ouvert.
export type AuraLayer = {
	name: string,
	texture: string,
	colors: { Color3 },
	source: "Metal" | "Body" | "Center",
	idle: number,
	open: number,
	lifeMin: number,
	lifeMax: number,
	sizeMin: number,
	sizeMax: number,
	sizeEnd: number,
	transparency: number,
	speedMin: number,
	speedMax: number,
	accelY: number,
	drag: number,
	rotSpeed: number,
	spread: number,
	lightEmission: number,
	zOffset: number,
}

export type AuraGlow = {
	fill: Color3,
	outline: Color3,
	fillTransparency: number,
	outlineTransparency: number,
	openBoost: number,
	period: number,
	depth: number,
	cycle: string?,
	cycleFill: number,
}

export type AuraRays = {
	count: number,
	length: number,
	width0: number,
	width1: number,
	transparency: number,
	spreadDeg: number,
	swayDeg: number,
	period: number,
	cycle: string?,
	lightEmission: number,
}

export type AuraLight = { color: Color3, idle: number, open: number, range: number }

export type AuraSpec = {
	layers: { AuraLayer },
	glow: AuraGlow?,
	rays: AuraRays?,
	light: AuraLight?,
	lidLight: number?,
	fill: number?,
}

export type AuraBudget = {
	maxAlive: number,
	settle: number,
	openRamp: number,
	softRamp: number,
	softDepth: number,
	softBoost: number,
}

-- Son d'un moment : `id` = rbxassetid (VIDE tant qu'il n'est pas envoyé) ; `tone` = toujours "" (créateur, 11/12 : aucun
-- son provisoire de l'interface) ; `loop` : boucle ; `slot` : emplacement de SoundSlots repris quand `id` est vide.
export type SoundCue = { id: string, tone: string, volume: number, pitch: number, loop: boolean?, slot: string? }

export type SoundSlot = { id: string, label: string }

-- Rampe de vibration recalée sur la durée réelle d'un plan : de `from` à `to`, durée bornée à [minSeconds, maxSeconds].
export type HapticRamp = { from: number, to: number, minSeconds: number, maxSeconds: number }

-- Son de l'objet d'une rareté (clé Reveal<Rareté> de UI/FeedbackSounds, sons choisis par le créateur). `impact` =
-- instant (s, dans le fichier) sur lequel tombe l'ouverture ; `hits` : autres attaques mesurées.
export type BurstSound = { name: string, impact: number, hits: { number }, tail: number, volume: number }

-- Vibration : impulsions { motor, intensity, ms, gapMs? } (UI/Feedback.PlayPulses).
export type Pulse = { motor: "Large" | "Small", intensity: number, ms: number, gapMs: number? }

export type ArenaLighting = {
	ClockTime: number,
	Brightness: number,
	ExposureCompensation: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShiftTop: Color3,
	ColorShiftBottom: Color3,
	FogEnd: number,
	AtmosphereDensity: number,
	AtmosphereHaze: number,
	AtmosphereGlare: number,
	AtmosphereOffset: number,
	BloomIntensity: number,
	BloomSize: number,
	BloomThreshold: number,
	GradeContrast: number,
	GradeSaturation: number,
	StartAmbient: Color3, -- ambiance avant le 1er palier (les lampes tardent à s'afficher en arrivant)
	StartFillColor: Color3, -- voile clair du coffre avant le 1er palier, et sa force (0..1)
	StartFill: number,
	NeutralSaturation: number, -- avant le 1er palier : glace blanche, aucune couleur de rareté
	-- Lumières de rareté (HaloLight, PedestalLight, lumières MET_RarityColor de l'Art) : part de leur intensité d'origine.
	RarityLightScale: number,
	-- Pièces Neon de rareté : luminance gardée sous le seuil du Bloom.
	RarityNeonScale: number,
}

-- Éclairage du sommet au-dessus des nuages (séquence C) : matin clair, mer de nuages, légère brume au loin.
export type SkyLighting = {
	ClockTime: number,
	Brightness: number,
	ExposureCompensation: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShiftTop: Color3,
	ColorShiftBottom: Color3,
	FogEnd: number,
	AtmosphereDensity: number,
	AtmosphereHaze: number,
	AtmosphereGlare: number,
	AtmosphereOffset: number,
	AtmosphereColor: Color3,
	AtmosphereDecay: Color3,
}

-- Cadrage de l'objet montré : part de la hauteur de l'image, un peu au-dessus du centre.
export type RevealFraming = { ScreenHeight: number, AboveCenter: number, MinItemStuds: number }

-- Lumière d'appoint de la peau pendant la révélation (ChestAura) : SpotLight blanc chaud, faible.
export type RevealLightSpec = {
	color: Color3,
	brightness: number,
	range: number,
	angle: number,
	distance: number,
	up: number,
	ramp: number,
	neonDim: number,
	lidDim: number,
}

export type SkinOverride = { color: Color3, material: Enum.Material, reflectance: number }

-- Horaire d'une rareté (secondes comptées depuis Trunk.dropStart, la chute du coffre). `paliers` : instants des
-- paliers dans l'ordre de Story.climb (le dernier est la rareté gagnée) ; `holds` : souffle retenu avant chaque palier ;
-- `falseEnd` / `restart` : fausse fin (B, C), le dernier palier tombe à `restart` ; C : `shatter` (la grotte se brise),
-- `summit`, `doors`, `doorPick` (la porte s'ouvre seule) ; `open` : le couvercle (ou la porte) s'ouvre ; `rise` : fin de
-- la montée de l'objet ; `reveal` : objet montré = durée de DEC-188 point 3.
export type StorySpec = {
	sequence: Types.Sequence,
	paliers: { number },
	holds: { number },
	falseEnd: number?,
	restart: number?,
	shatter: number?,
	summit: number?,
	doors: number?,
	doorPick: number?,
	open: number,
	rise: number,
	reveal: number,
	shake: number, -- secousse de l'ouverture (studs)
	particles: number, -- étincelles et éclats à l'ouverture (avant budget)
}

-- Caméra. Angles en degrés, distances en studs.
export type StoryCamera = {
	approachFov: number, -- rapprochement pendant la tension (50 -> 44)
	lidKick: number, -- à-coup de champ à l'ouverture
	climbPull: number, -- part de CameraStart atteinte à la fin de la montée (la caméra recule : les murs se voient)
	climbFov: number, -- champ à la fin de la montée
	orbitDeg: number, -- orbite lente pendant la montée
	palierKick: number, -- à-coup de champ à chaque palier
	palierKickSeconds: number,
	palierShake: number, -- micro-secousse à chaque palier (×rang)
	restartShake: number, -- reprise après la fausse fin
	impactShake: number,
	rattleShake: { number },
	heroDistance: number, -- distance de l'œil à l'objet montré
	heroBelow: number, -- l'œil est un peu SOUS l'objet (légère contre-plongée)
	heroLift: number, -- l'objet monte à heroLift studs au-dessus du haut du coffre ouvert (le coffre sort du cadre)
	heroFov: number,
	revealOrbit: number, -- respiration de la révélation : orbite ±
	revealFov: number, -- et champ ±
	revealPeriod: number,
}

-- Montée des couleurs. `dark` : lumière d'ambiance pendant la tension (noir autour) ; `levelStart` / `levelStep` :
-- niveau de lumière au palier de rang 1, puis en plus par rang ; `blend` : passage d'une couleur à la suivante
-- (« Réduire les flashs » : `softBlend`) ; `tintStart` / `tintStep` : part de la couleur du palier dans l'étalonnage et
-- l'ambiance (la couleur domine l'écran) ; `holdDim` : souffle retenu ; `falseEndDim` / `falseEndFade` : fausse fin
-- (presque noir) ; `surge` : lumière en plus jusqu'à l'ouverture.
export type ClimbSpec = {
	dark: number,
	levelStart: number,
	levelStep: number,
	blend: number,
	softBlend: number,
	tintStart: number,
	tintStep: number,
	tintMax: number,
	holdDim: number,
	falseEndDim: number,
	falseEndFade: number,
	softFalseEndFade: number,
	surge: number,
	minGap: number, -- au plus 2,5 changements de couleur par seconde (sous le seuil des 3 flashs par seconde)
}

-- Compteur « 1 sur X » (énorme, lisible) : `climb` = durée de la montée du chiffre à chaque palier ; `pop` = grossit un
-- instant à chaque palier ; `whiten` : part de blanc mélangée à la couleur (lisibilité) ; `y` / `finalY` : place
-- (part de la hauteur de l'écran) pendant la montée et à la fin ; `height` / `finalHeight` : taille du texte.
export type CounterSpec = {
	climb: number,
	pop: number,
	popSeconds: number,
	whiten: number,
	y: number,
	finalY: number,
	height: number,
	finalHeight: number,
	finalPop: number, -- coup de zoom du nombre quand il se fige sur la vraie chance
	tickGap: number, -- au plus un tic sonore toutes les tickGap s
}

-- Sommet au-dessus des nuages (séquence C), construit à la demande au-dessus de la grotte, détruit à la fin de la scène.
export type SummitSpec = {
	offset: Vector3, -- depuis HiddenOrigin
	chestHover: number, -- le coffre flotte à chestHover studs au-dessus du repère
	bob: number, -- flottement (studs)
	bobPeriod: number,
	cloudY: number, -- mer de nuages, sous le repère
	cloudPuffs: number,
	peakTiers: number, -- anneaux de roche du pic, du plateau jusqu'aux nuages
	cloudRate: number, -- volutes (particules / s)
	doorSpacing: number,
	doorDepth: number, -- les portes sont à doorDepth studs derrière le repère
	doorSize: Vector3,
	doorRise: number, -- s : les portes sortent de la neige
	doorOpenSeconds: number,
	doorOpenDeg: number,
	camWide: Vector3, -- œil au début du sommet (depuis le repère)
	camNear: Vector3, -- œil avant les portes
	camDoors: Vector3, -- œil pendant le choix
	lookUp: number,
	fov: number,
}

export type DoorsSpec = {
	count: number, -- 2 ou 3 portes
	autoSeconds: number, -- sans choix, une porte s'ouvre seule
	pickPush: number, -- s : la caméra s'approche de la porte choisie avant qu'elle s'ouvre
}

-- Faux bug (DEC-188 point 2) : seulement si le SERVEUR a marqué le coffre comme gratuit (ArenaRequest.free).
-- `enabled` : faux tant que le résultat du serveur ne porte pas cette information.
export type FakeBugSpec = {
	enabled: boolean,
	oneIn: number, -- 1 coffre gratuit sur oneIn
	at: number, -- s depuis la chute : l'image se fige pendant la tension
	freeze: number, -- s d'image figée
	black: number, -- s d'écran noir
	rise: number,
	reveal: number, -- s entre l'ouverture et l'objet montré
	bands: number, -- bandes de couleur sur l'image figée
	bandPeriod: number, -- elles bougent au plus toutes les bandPeriod s (aucun clignotement)
}

export type ArenaTexts = {
	OneIn: string, -- « 1 sur {n} »
	OneInUnknown: string,
	OneInClimb: string, -- « {rarity} : {oneIn} » pendant la montée (palier atteint)
	VariantOneIn: string, -- « {variant} : {oneIn} » : version tirée (givré, diamant givré)
	VariantFrost: string,
	VariantDiamond: string,
	ChooseDoor: string,
	DoorHintPad: string,
	DoorHintKeys: string,
	DoorHintTouch: string,
	DoorNumber: string, -- « {n} »
}

export type ChestArenaConfig = {
	HiddenOrigin: CFrame,
	RingRadius: number, -- anneau décoratif au sol de la greybox
	ItemSize: number,
	Assets: {
		Root: string,
		Folder: string,
		Cave: string,
		CaveObsidian: string,
		Chests: string,
		RarityChests: string,
		Collection: string,
		HeroMarker: string,
	},
	Markers: MarkerSet,
	Fov: { Start: number, Chest: number, Zoom: number },
	RarityGlow: { [string]: Color3 },
	Neutral: Color3,
	Cycles: { [string]: Cycle },
	SkinCycles: { [string]: Cycle },
	ChestFit: ChestFitSpec,
	Aura: { [string]: AuraSpec },
	AuraBudget: AuraBudget,
	ChestBody: { [string]: Color3 },
	Looks: { Ice: LookColors, Obsidian: LookColors },
	Durations: { [string]: number },
	-- Paliers montés par la rareté gagnée (du Commun jusqu'à elle ; Limited saute le Divin).
	Climb: { [string]: { string } },
	Trunk: TrunkTimes,
	Story: { [string]: StorySpec },
	ClimbLight: ClimbSpec,
	Counter: CounterSpec,
	Camera: StoryCamera,
	Summit: SummitSpec,
	Doors: DoorsSpec,
	FakeBug: FakeBugSpec,
	Shatter: { cracks: number, crackSeconds: number, fade: number, shards: number },
	DropHeight: number,
	-- Plusieurs coffres (lot), « Ouverture rapide », « Cinématiques courtes » : version enchaînée. `hold` : objet lisible
	-- au moins hold s avant le coffre suivant (lu aussi par UI/ChestOpening).
	Chain: {
		first: TrunkTimes,
		next: TrunkTimes,
		paliers: { number }, -- Commun, puis directement la rareté gagnée
		open: number,
		rise: number,
		reveal: number,
		hold: number,
	},
	-- « Passer » : fondu, puis la fin seule ; `availableAt` : s depuis l'appui (lu par UI/ChestOpening).
	Skip: { fade: number, rise: number, reveal: number, availableAt: number },
	-- Écran noir (UI/ChestOpening lit blackIn et out).
	Transition: { blackIn: number, line: number, open: number, out: number, lineThickness: number },
	FastMaxSeconds: number,
	RevealHold: number, -- objet tenu avant la fermeture automatique (holdAtReveal = false)
	RevealHoldMax: number,
	-- « Réduire les mouvements » : la caméra change de plan derrière un fondu au noir de `fade` s (jamais de coupe sèche).
	ReducedCut: { fade: number },
	ChestLookFrom: "Common" | "Winner" | "Kind",
	KindChest: { [string]: string },
	KindChestDefault: string,
	Particles: { reducedFactor: number, lowFactor: number, dustRate: number, maxBurst: number, maxAlive: number },
	FloatAmplitude: number,
	FloatPeriod: number,
	HaloTurnSeconds: number,
	Sounds: { [string]: SoundCue },
	SoundSlots: { [string]: SoundSlot },
	BurstSounds: { [string]: BurstSound },
	BurstSoundFor: { [string]: string },
	-- Anciens jingles de l'objet (Pixabay, 11 et 12/12) joués pendant l'ouverture et la révélation. Éteints le
	-- 2026-12-18 : le créateur les entendait par-dessus les nouveaux sons. Le calage de la scène ne change pas.
	BurstJingle: boolean,
	-- Une piste mixée par moment (créateur, 18/12) : `climb` de l'appui à l'ouverture, `open` l'ouverture et sa traîne,
	-- `summit` (séquence C) de la grotte brisée au choix de la porte ; là, `climb` finit à la brisure et `open` part à la
	-- porte. Ids vides : anciens sons par moment.
	Tracks: { [string]: { climb: string, open: string, summit: string? } },
	TrackVolume: number,
	-- Un clic à chaque changement du compteur. `climbSteps` : demi-tons par rareté (commun .. divin) pendant la montée.
	Click: { id: string, volume: number, openVolume: number, gap: number, climbSteps: { number } },
	Haptics: { [string]: { Pulse } },
	BurstHaptic: { [string]: { Pulse } },
	HapticRamps: { [string]: HapticRamp },
	DisplayOrder: number,
	DebugAttribute: string,
	Lighting: ArenaLighting,
	Sky: SkyLighting,
	Reveal: RevealFraming,
	RevealLight: RevealLightSpec,
	SkyStory: {
		DawnClock: number,
		NightClock: number,
		NightBrightness: number,
		DawnAmbient: Color3,
		NightAmbient: Color3,
		NightHaze: Color3,
	},
	SummitPeaks: { { model: string, at: Vector3, width: number, yaw: number } },
	SkinOverrides: { [string]: SkinOverride },
	ChestFinishes: { [string]: { [string]: SkinOverride } },
	HudKeep: { string },
	-- Médaillon de glace de repli (objet sans modèle 3D) : diamètre (studs), part de la couleur dans la glace, cœur.
	Medallion: { diameter: number, tint: number, core: number, sway: number },
	Texts: ArenaTexts,
}

local function trunk(
	closeStart: number,
	closeEnd: number,
	lineEnd: number,
	openEnd: number,
	swap: number,
	dropStart: number,
	impact: number,
	rattles: { number },
	squash: number,
	lid: number
): TrunkTimes
	return table.freeze({
		closeStart = closeStart,
		closeEnd = closeEnd,
		lineEnd = lineEnd,
		openEnd = openEnd,
		swap = swap,
		dropStart = dropStart,
		impact = impact,
		rattles = table.freeze(rattles),
		squash = squash,
		lid = lid,
	})
end

-- Horaire d'une rareté (StorySpec) : `any` pour la table partielle (champs vérifiés par les contrôles de fin).
local function story(spec: { [string]: any }): StorySpec
	spec.paliers = table.freeze(spec.paliers)
	spec.holds = table.freeze(spec.holds)
	return table.freeze(spec) :: any
end

local function look(
	cave: string,
	floor: string,
	deep: string,
	crystal: string,
	clearIce: string,
	pedStone: string,
	pedIce: string,
	key: string,
	rimL: string,
	rimR: string,
	fill: string,
	dust: string,
	grade: string
): LookColors
	return table.freeze({
		cave = Color3.fromHex(cave),
		floor = Color3.fromHex(floor),
		deep = Color3.fromHex(deep),
		crystal = Color3.fromHex(crystal),
		clearIce = Color3.fromHex(clearIce),
		pedStone = Color3.fromHex(pedStone),
		pedIce = Color3.fromHex(pedIce),
		key = Color3.fromHex(key),
		rimL = Color3.fromHex(rimL),
		rimR = Color3.fromHex(rimR),
		fill = Color3.fromHex(fill),
		dust = Color3.fromHex(dust),
		grade = Color3.fromHex(grade),
	})
end

local function view(x: number, y: number, z: number, dx: number, dy: number, dz: number): CFrame
	local at = Vector3.new(x, y, z)
	return CFrame.lookAt(at, at + Vector3.new(dx, dy, dz))
end

local function cue(id: string, tone: string, volume: number, pitch: number, loop: boolean?, slot: string?): SoundCue
	return table.freeze({ id = id, tone = tone, volume = volume, pitch = pitch, loop = loop, slot = slot })
end

local function pulse(motor: "Large" | "Small", intensity: number, ms: number, gapMs: number?): Pulse
	return table.freeze({ motor = motor, intensity = intensity, ms = ms, gapMs = gapMs })
end

-- ===== Brillance des coffres (couches de particules) =====

local TEX = RarityFx.Textures

local LAYER_BASE: AuraLayer = {
	name = "",
	texture = TEX.FrostSparkle,
	colors = { Color3.new(1, 1, 1) },
	source = "Body",
	idle = 0,
	open = 0,
	lifeMin = 0.5,
	lifeMax = 0.8,
	sizeMin = 0.2,
	sizeMax = 0.3,
	sizeEnd = 0,
	transparency = 0.1,
	speedMin = 0,
	speedMax = 0,
	accelY = 0,
	drag = 0,
	rotSpeed = 0,
	spread = 180,
	lightEmission = 1,
	zOffset = 0,
}

-- Couche : LAYER_BASE + surcharges (`any` : table partielle d'AuraLayer, champs vérifiés par les contrôles de fin).
local function layer(overrides: { [string]: any }): AuraLayer
	local out = table.clone(LAYER_BASE) :: any
	for key, value in overrides do
		out[key] = value
	end
	out.colors = table.freeze(table.clone(out.colors))
	return table.freeze(out) :: AuraLayer
end

-- Scintillement des ferrures : petite étoile immobile qui grandit et s'éteint (aucun mouvement propre).
local function glint(colors: { Color3 }, idle: number, open: number, size: number): AuraLayer
	return layer({
		name = "Glint",
		texture = TEX.FrostSparkle,
		colors = colors,
		source = "Metal",
		idle = idle,
		open = open,
		lifeMin = 0.35,
		lifeMax = 0.6,
		sizeMin = size * 0.7,
		sizeMax = size,
		sizeEnd = 0,
		transparency = 0.05,
		rotSpeed = 90,
	})
end

-- Aura douce : grande tache lumineuse au centre, rendue derrière le coffre (ZOffset négatif), presque transparente.
local function halo(
	colors: { Color3 },
	idle: number,
	open: number,
	size: number,
	transparency: number,
	lightEmission: number
): AuraLayer
	return layer({
		name = "Halo",
		texture = TEX.Orb,
		colors = colors,
		source = "Center",
		idle = idle,
		open = open,
		lifeMin = 2.0,
		lifeMax = 2.6,
		sizeMin = size * 0.9,
		sizeMax = size,
		sizeEnd = 1.15,
		transparency = transparency,
		rotSpeed = 15,
		lightEmission = lightEmission,
		zOffset = -3,
	})
end

local function aura(spec: AuraSpec): AuraSpec
	return table.freeze({
		layers = table.freeze(spec.layers),
		glow = if spec.glow then table.freeze(spec.glow) else nil,
		rays = if spec.rays then table.freeze(spec.rays) else nil,
		light = if spec.light then table.freeze(spec.light) else nil,
		lidLight = spec.lidLight,
		fill = spec.fill,
	})
end

local hexColor = Color3.fromHex

local glow: { [string]: Color3 } = {}
for _, spec in Rarities.List do
	glow[spec.id] = spec.color
end
glow.Limited = Color3.fromHex("9B5CFF")
assert(glow.Epic == Color3.fromRGB(150, 80, 200), "[Config.ChestArena] Épique = #9650C8 (Config/Rarities)")

local ChestArena: ChestArenaConfig = {
	HiddenOrigin = CFrame.new(40_000, 3_000, 40_000),
	RingRadius = 10,
	ItemSize = 2.2,
	Assets = table.freeze({
		Root = "MET_Assets",
		Folder = "ChestArena",
		Cave = "MET_ChestArena_Cave_A",
		CaveObsidian = "MET_ChestArena_Cave_A_Obsidian",
		Chests = "Chests",
		RarityChests = "RarityChests", -- sous Root (fiche docs/reports/import-coffres-rarete-2026-12-11.md)
		Collection = "Collection", -- Utilities/StationDecorRules.CollectionAssetName
		HeroMarker = "CameraHero",
	}),
	Markers = table.freeze({
		ChestSpot = CFrame.lookAt(Vector3.new(0, 1.7, 0), Vector3.new(0, 1.7, -1)),
		RingCenter = CFrame.new(0, 1.4, 0),
		BurstOrigin = CFrame.new(0, 4.7, 0),
		HaloCenter = CFrame.lookAt(Vector3.new(0, 10.5, 15), Vector3.new(0, 10.5, 14)),
		CameraStart = view(0, 11.5, -22.5, 0, -0.33, 0.94),
		CameraChest = view(0, 7, -11, 0, -0.27, 0.96),
		CameraZoom = view(0, 5.4, -15.2, 0, -0.32, 0.95),
		PedestalLight = CFrame.new(0, 1, 0),
		DustEmitter_1 = CFrame.new(0, 14, 4),
		DustEmitter_2 = CFrame.new(0, 9, -6),
	}),
	Fov = table.freeze({ Start = 50, Chest = 45, Zoom = 40 }),
	RarityGlow = table.freeze(glow),
	Neutral = Color3.fromHex("DDF4FF"), -- blanc de glace : lumière de tout le tronc commun (storyboard §1)
	Cycles = table.freeze({
		Divine = table.freeze({
			colors = table.freeze({
				Color3.fromHex("F0C85A"),
				Color3.fromHex("FF9A8B"),
				Color3.fromHex("F7A8E0"),
				Color3.fromHex("B9A8FF"),
				Color3.fromHex("8FD8FF"),
				Color3.fromHex("A8F0C0"),
				Color3.fromHex("FFF1A8"),
			}),
			period = 4,
		}),
		Limited = table.freeze({
			colors = table.freeze({
				Color3.fromHex("4B2A7A"),
				Color3.fromHex("0F6B6B"),
				Color3.fromHex("1F6B3A"),
				Color3.fromHex("7A4A22"),
			}),
			period = 8,
		}),
	}),
	-- Peaux irisées (créateur : effet nacre ou caméléon) : couleurs voisines et lentes, jamais de flash (une boucle
	-- complète en 7 et 9 s). Divin : gemme prisme (Prism) ; Limited : liserés violets (Violet).
	SkinCycles = table.freeze({
		Divine = table.freeze({
			colors = table.freeze({
				hexColor("E9DCFF"), -- nacre lilas
				hexColor("CFEFFF"), -- bleu d'eau
				hexColor("D9FFE8"), -- vert d'eau
				hexColor("FFF0CF"), -- champagne
				hexColor("FFD9EC"), -- rose
			}),
			period = 7,
		}),
		Limited = table.freeze({
			colors = table.freeze({
				hexColor("9A5CFF"), -- violet (couleur d'origine de la pièce)
				hexColor("5B6CFF"), -- indigo
				hexColor("2FC6C0"), -- sarcelle
				hexColor("C25CFF"), -- magenta
			}),
			period = 9,
		}),
	}),
	ChestFit = table.freeze({
		-- Play du 2026-12-11 (fenêtre 1734 × 584) : coffre qui remplissait l'image à l'ouverture. Le coffre entier,
		-- du socle au couvercle ouvert, tient dans 78 % du demi-champ à 40° (champ le plus serré du plan).
		fill = 0.78,
		minAspect = 1,
		maxAspect = 16 / 9,
		maxPull = 10,
		pullStep = 0.25,
		-- Socles du cercle : rayon 10, socle de 3,0 × 2,6 (demi-diagonale ≈ 2) : 8 studs laissent ~0,5 stud de marge.
		maxReach = 8,
		maxTop = 10,
		minBottom = 0.5,
		minScale = 0.75,
		lidOvershoot = 1.1,
		sweepSteps = 12,
	}),
	-- Brillance (créateur, 2026-12-11) : Commun et Rare, scintillement des ferrures ; Épique, quelques étincelles ;
	-- Légendaire, aura dorée douce et paillettes ; Mythique, aura rouge pulsée et braises ; Divin, aura irisée, rayons
	-- doux et plumes de lumière ; Limited, aura sombre violette au contour lumineux et éclats de cristal.
	Aura = table.freeze({
		Common = aura({
			layers = { glint({ hexColor("FFF4D8"), hexColor("FFFFFF") }, 1.2, 2.5, 0.32) },
		}),
		Rare = aura({
			layers = { glint({ hexColor("E2F2FF"), hexColor("9FD4FF") }, 1.8, 4, 0.36) },
		}),
		Epic = aura({
			layers = {
				glint({ hexColor("F0E2FF"), hexColor("C9A2FF") }, 2, 4, 0.36),
				layer({
					name = "Sparks",
					texture = TEX.FrostSparkle,
					colors = { hexColor("EAD8FF"), hexColor("B36BFF"), hexColor("9650C8") },
					source = "Body",
					idle = 1.5,
					open = 6,
					lifeMin = 0.8,
					lifeMax = 1.3,
					sizeMin = 0.12,
					sizeMax = 0.2,
					sizeEnd = 0.2,
					speedMin = 1.2,
					speedMax = 2.4,
					accelY = 1.5,
					drag = 1,
					spread = 35,
				}),
			},
		}),
		Legendary = aura({
			layers = {
				glint({ hexColor("FFF1C2"), hexColor("FFD36A") }, 2.5, 5, 0.4),
				layer({
					name = "Glitter",
					texture = TEX.FrostSparkle,
					colors = { hexColor("FFF4C8"), hexColor("F2C14E"), hexColor("FFE08A") },
					source = "Body",
					idle = 4,
					open = 10,
					lifeMin = 1.2,
					lifeMax = 2.0,
					sizeMin = 0.1,
					sizeMax = 0.18,
					sizeEnd = 0.3,
					speedMin = 0.3,
					speedMax = 0.9,
					accelY = -0.6,
					drag = 0.5,
					rotSpeed = 180,
				}),
				halo({ hexColor("F2C14E"), hexColor("FFD36A") }, 0.6, 1.2, 5.5, 0.9, 0.5),
			},
			glow = {
				fill = hexColor("F2C14E"),
				outline = hexColor("FFD36A"),
				fillTransparency = 0.9,
				outlineTransparency = 0.55,
				openBoost = 0.5,
				period = 2.8,
				depth = 0.25,
				cycleFill = 0,
			},
			light = { color = hexColor("FFD36A"), idle = 0.5, open = 1.0, range = 10 },
			fill = 1.4, -- or profond (GiltDeep) : presque noir sans lumière (Play 2)
		}),
		Mythic = aura({
			layers = {
				glint({ hexColor("FFD0B0"), hexColor("FF6A4A") }, 2, 4, 0.36),
				layer({
					name = "Embers",
					texture = TEX.FireworkSpark,
					colors = { hexColor("FFB347"), hexColor("FF6A1A"), hexColor("FF3A2A") },
					source = "Body",
					idle = 4,
					open = 12,
					lifeMin = 1.0,
					lifeMax = 1.8,
					sizeMin = 0.1,
					sizeMax = 0.2,
					sizeEnd = 0.3,
					speedMin = 0.6,
					speedMax = 1.6,
					accelY = 2.5,
					drag = 0.8,
					spread = 30,
				}),
				halo({ hexColor("D8343E"), hexColor("9B1426") }, 0.6, 1.4, 6, 0.88, 0.6),
			},
			glow = {
				fill = hexColor("9B1426"),
				outline = hexColor("FF4A3A"),
				fillTransparency = 0.88,
				outlineTransparency = 0.35,
				openBoost = 0.5,
				period = 1.1,
				depth = 0.45,
				cycleFill = 0,
			},
			light = { color = hexColor("FF4A3A"), idle = 0.6, open = 1.4, range = 11 },
		}),
		Divine = aura({
			layers = {
				glint({ hexColor("FFFFFF"), hexColor("F4E9FF") }, 2, 4, 0.4),
				layer({
					name = "Feathers",
					texture = TEX.VioletWisp,
					colors = { hexColor("FFF6E6"), hexColor("F7D6F0"), hexColor("D8F3FF"), hexColor("E9FFE9") },
					source = "Body",
					idle = 2,
					open = 6,
					lifeMin = 2.2,
					lifeMax = 3.2,
					sizeMin = 0.35,
					sizeMax = 0.6,
					sizeEnd = 0.6,
					transparency = 0.25,
					speedMin = 0.2,
					speedMax = 0.6,
					accelY = -0.35,
					drag = 0.6,
					rotSpeed = 60,
				}),
				-- Nacre (Play du 2026-12-11 : brûlée en blanc) : halo pastel plus sombre, presque sans émission.
				halo({ hexColor("D9C9EE"), hexColor("C9DCEE") }, 0.6, 1.2, 6.5, 0.92, 0.15),
			},
			glow = {
				fill = hexColor("CDBFE6"),
				outline = hexColor("E2D6F2"),
				fillTransparency = 0.92,
				outlineTransparency = 0.5,
				openBoost = 0.4,
				period = 3.2,
				depth = 0.2,
				cycle = "Divine",
				cycleFill = 0.3,
			},
			rays = {
				count = 5,
				length = 7,
				width0 = 0.35,
				width1 = 2.4,
				transparency = 0.9,
				spreadDeg = 70,
				swayDeg = 8,
				period = 9,
				cycle = "Divine",
				lightEmission = 0.3,
			},
			light = { color = hexColor("E6D8FF"), idle = 0.3, open = 0.7, range = 12 },
			lidLight = 0.5,
			fill = 0.6,
		}),
		Limited = aura({
			layers = {
				glint({ hexColor("E6D6FF"), hexColor("C08CFF") }, 2, 4, 0.36),
				layer({
					name = "Shards",
					texture = TEX.CrystalShard,
					colors = { hexColor("C9A2FF"), hexColor("9A5CFF"), hexColor("7FE6FF") },
					source = "Body",
					idle = 2.5,
					open = 7,
					lifeMin = 1.4,
					lifeMax = 2.2,
					sizeMin = 0.18,
					sizeMax = 0.32,
					sizeEnd = 0.4,
					speedMin = 0.4,
					speedMax = 1.2,
					accelY = 0.3,
					drag = 0.6,
					rotSpeed = 120,
				}),
				-- Aura SOMBRE : tache violette foncée sans émission de lumière.
				layer({
					name = "Halo",
					texture = TEX.Orb,
					colors = { hexColor("2A1240"), hexColor("1B0F2E") },
					source = "Center",
					idle = 0.6,
					open = 1.2,
					lifeMin = 2.0,
					lifeMax = 2.6,
					sizeMin = 5.8,
					sizeMax = 6.5,
					sizeEnd = 1.15,
					transparency = 0.65,
					rotSpeed = 15,
					lightEmission = 0,
					zOffset = -3,
				}),
			},
			glow = {
				fill = hexColor("1B0F2E"),
				outline = hexColor("C08CFF"),
				fillTransparency = 0.85,
				outlineTransparency = 0.15,
				openBoost = 0.3,
				period = 3.6,
				depth = 0.2,
				cycle = "Limited",
				cycleFill = 0.15,
			},
			light = { color = hexColor("9A5CFF"), idle = 0.4, open = 1.0, range = 10 },
		}),
	}),
	AuraBudget = table.freeze({
		maxAlive = 40,
		settle = 0.3,
		openRamp = 0.15,
		softRamp = 0.6,
		softDepth = 0.3,
		softBoost = 0.5,
	}),
	ChestBody = table.freeze({
		Common = Color3.fromHex("8A5A34"),
		Rare = Color3.fromHex("6B7179"),
		Epic = Color3.fromHex("1E55D6"),
		Legendary = Color3.fromHex("C9952C"),
		Mythic = Color3.fromHex("7A1020"),
		Divine = Color3.fromHex("F5F1E8"),
		Limited = Color3.fromHex("131118"),
	}),
	Looks = table.freeze({
		Ice = look(
			"7BB1DA",
			"A9D2EE",
			"6FB2E0",
			"7FE9FF",
			"CFF1FF",
			"2C3A55",
			"D6F4FF",
			"E4F6FF",
			"6FD3FF",
			"9FE8FF",
			"BFE4FF",
			"DDF4FF",
			"E8F4FF"
		),
		Obsidian = look(
			"1A1622",
			"0E0C13",
			"241B36",
			"A46BFF",
			"3B2A5E",
			"110F15",
			"2A1E46",
			"F1E6FF",
			"9B5CFF",
			"2BD9C6",
			"6A4C9C",
			"C9B5FF",
			"F1E8FF"
		),
	}),
	-- DEC-188 point 3, allongé le 16/12 au soir (Play de Mathis : « ça va un peu vite ») : de la CHUTE du coffre à
	-- l'objet montré (secondes).
	Durations = table.freeze({
		Common = 6,
		Rare = 8,
		Epic = 11,
		Legendary = 16,
		Mythic = 24,
		Divine = 40,
		Limited = 40,
	}),
	Climb = table.freeze({
		Common = table.freeze({ "Common" }),
		Rare = table.freeze({ "Common", "Rare" }),
		Epic = table.freeze({ "Common", "Rare", "Epic" }),
		Legendary = table.freeze({ "Common", "Rare", "Epic", "Legendary" }),
		Mythic = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic" }),
		Divine = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }),
		Limited = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic", "Limited" }),
	}),
	-- Début commun (croquis : chute 0 -> 0,6 s, tension 0,6 -> 2,5 s, depuis la chute). `squash` et `lid` : posés par
	-- ChestArenaRules.Timeline selon la rareté (le couvercle s'ouvre à Story.open).
	--            close  noir  ligne ouvert swap chute impact tremblements (5, de plus en plus serrés)   tasse couv.
	Trunk = trunk(0.05, 0.30, 0.45, 0.65, 0, 0.50, 0.95, { 1.45, 1.95, 2.35, 2.65, 2.85 }, 0, 0),
	-- Horaire par rareté, en secondes DEPUIS LA CHUTE (Trunk.dropStart).
	Story = table.freeze({
		-- A : la montée démarre et s'arrête tôt (petit frisson), le couvercle saute dans la couleur, l'objet monte.
		Common = story({
			sequence = "A",
			paliers = { 2.5 },
			holds = { 0 },
			open = 4.2,
			rise = 5.2,
			reveal = 6,
			shake = 0.06,
			particles = 14,
		}),
		Rare = story({
			sequence = "A",
			paliers = { 2.5, 4.0 },
			holds = { 0, 0.3 },
			open = 5.6,
			rise = 7.0,
			reveal = 8,
			shake = 0.08,
			particles = 20,
		}),
		Epic = story({
			sequence = "A",
			paliers = { 2.5, 4.0, 5.8 },
			holds = { 0, 0.3, 0.5 },
			open = 8.2,
			rise = 9.8,
			reveal = 11,
			shake = 0.11,
			particles = 26,
		}),
		-- B : la montée, fausse fin (tout s'éteint et se fige), ça repart d'un cran, la lumière monte, l'objet sort.
		Legendary = story({
			sequence = "B",
			paliers = { 2.5, 4.0, 5.6, 9.0 },
			holds = { 0, 0.3, 0.5, 0 },
			falseEnd = 7.6,
			restart = 9.0,
			open = 12.8,
			rise = 14.6,
			reveal = 16,
			shake = 0.15,
			particles = 34,
		}),
		Mythic = story({
			sequence = "B",
			paliers = { 2.5, 4.4, 6.6, 9.2, 13.6 },
			holds = { 0, 0.3, 0.5, 0.7, 0 },
			falseEnd = 12.2,
			restart = 13.6,
			open = 20.4,
			rise = 22.4,
			reveal = 24,
			shake = 0.2,
			particles = 42,
		}),
		-- C : comme B, puis la grotte se brise, sommet au-dessus des nuages, choix d'une porte, l'objet sort de la porte.
		Divine = story({
			sequence = "C",
			paliers = { 2.5, 4.0, 5.6, 7.6, 10.0, 12.8 },
			holds = { 0, 0, 0.3, 0.5, 0.6, 0 },
			falseEnd = 11.4,
			restart = 12.8,
			shatter = 15.0,
			summit = 16.0,
			doors = 24.0,
			doorPick = 30.0,
			open = 30.5,
			rise = 35.0,
			reveal = 40,
			shake = 0.22,
			particles = 50,
		}),
		Limited = story({
			sequence = "C",
			paliers = { 2.5, 4.0, 5.6, 7.6, 10.0, 12.8 },
			holds = { 0, 0, 0.3, 0.5, 0.6, 0 },
			falseEnd = 11.4,
			restart = 12.8,
			shatter = 15.0,
			summit = 16.0,
			doors = 24.0,
			doorPick = 30.0,
			open = 30.5,
			rise = 35.0,
			reveal = 40,
			shake = 0.22,
			particles = 50,
		}),
	}),
	ClimbLight = table.freeze({
		dark = 0.3,
		levelStart = 0.45,
		levelStep = 0.1,
		blend = 0.15,
		softBlend = 0.6,
		tintStart = 0.18,
		tintStep = 0.05,
		tintMax = 0.45,
		holdDim = 0.4,
		falseEndDim = 0.85,
		falseEndFade = 0.3,
		softFalseEndFade = 0.7,
		surge = 0.25,
		minGap = 0.4,
	}),
	Counter = table.freeze({
		climb = 0.6,
		pop = 0.18,
		popSeconds = 0.25,
		whiten = 0.35,
		y = 0.07,
		finalY = 0.16,
		height = 0.12,
		finalHeight = 0.15, -- la vraie chance de l'objet s'affiche en grand (17/12)
		finalPop = 0.6,
		tickGap = 0.06,
	}),
	Camera = table.freeze({
		approachFov = 44,
		lidKick = 4,
		climbPull = 0.45,
		climbFov = 50,
		orbitDeg = 6,
		palierKick = 2,
		palierKickSeconds = 0.3,
		palierShake = 0.03,
		restartShake = 0.2,
		impactShake = 0.12,
		rattleShake = table.freeze({ 0, 0.03, 0.05, 0.07, 0.09 }),
		heroDistance = 6.5,
		heroBelow = 0.35,
		heroLift = 2.8,
		heroFov = 34,
		revealOrbit = 2,
		revealFov = 0.5,
		revealPeriod = 4,
	}),
	Summit = table.freeze({
		offset = Vector3.new(0, 400, 0),
		chestHover = 3.5,
		bob = 0.35,
		bobPeriod = 3.2,
		cloudY = -30,
		cloudPuffs = 55,
		cloudRate = 3,
		peakTiers = 4,
		doorSpacing = 6,
		doorDepth = 7,
		doorSize = Vector3.new(3.6, 6.4, 0.5),
		doorRise = 0.8,
		doorOpenSeconds = 0.7,
		doorOpenDeg = 105,
		camWide = Vector3.new(-26, 10, -42),
		camNear = Vector3.new(0, 3.5, -15),
		camDoors = Vector3.new(0, 3.2, -10.5),
		lookUp = 2,
		fov = 50,
	}),
	-- Scénario Divin (18/12) : montagnes du sommet (modèles du kit d'horizon). at : depuis le coffre, Y depuis les nuages.
	SummitPeaks = table.freeze({
		table.freeze({ model = "MET_Horizon_Peak_E", at = Vector3.new(-190, -25, 330), width = 260, yaw = 170 }),
		table.freeze({ model = "MET_Horizon_Peak_D", at = Vector3.new(210, -30, 380), width = 300, yaw = 150 }),
		table.freeze({ model = "MET_Horizon_Peak_B", at = Vector3.new(15, -30, 450), width = 330, yaw = 200 }),
	}),
	Doors = table.freeze({ count = 3, autoSeconds = 6, pickPush = 0.5 }),
	FakeBug = table.freeze({
		-- Coupé : le résultat du serveur ne dit pas encore si le coffre est gratuit (rapport du Lead, 2026-12-16).
		enabled = false,
		oneIn = 50,
		at = 2.2,
		freeze = 2.0,
		black = 1.0,
		rise = 0.8,
		reveal = 1.5,
		bands = 5,
		bandPeriod = 0.5,
	}),
	Shatter = table.freeze({ cracks = 7, crackSeconds = 2.2, fade = 0.35, shards = 40 }),
	DropHeight = 14,
	-- Lot (3 s par coffre) : Commun, puis la rareté gagnée ; objet à 2,5 s, lisible au moins 1,2 s.
	Chain = table.freeze({
		first = trunk(0, 0.10, 0.14, 0.20, 0, 0.20, 0.35, { 0.5, 0.65 }, 0, 0),
		next = trunk(0, 0, 0, 0, 0.20, 0.20, 0.35, { 0.5, 0.65 }, 0, 0),
		paliers = table.freeze({ 0.8, 1.2 }),
		open = 1.6,
		rise = 2.2,
		reveal = 2.5,
		hold = 1.2,
	}),
	Skip = table.freeze({ fade = 0.15, rise = 0.3, reveal = 0.4, availableAt = 1.5 }),
	-- Écran noir (ChestOpening lit blackIn et out) : blackIn = noir complet après l'appui.
	Transition = table.freeze({ blackIn = 0.30, line = 0.15, open = 0.20, out = 0.35, lineThickness = 0.006 }),
	FastMaxSeconds = 3.7, -- lot : 2,5 s jusqu'à l'objet + 1,2 s de lecture
	RevealHold = 3,
	RevealHoldMax = 120,
	ReducedCut = table.freeze({ fade = 0.2 }),
	-- 2026-12-18 (créateur) : on commence toujours par un coffre Commun, qui s'embellit à chaque palier (même coffre de
	-- glace ou cadeau à plancher Rare). "Kind" : coffre selon le genre ouvert (KindChest).
	ChestLookFrom = "Common",
	-- Coffre posé selon le genre ouvert (le coffre unique de DEC-188 est le genre Pine : bois). Coffre de glace du cadeau
	-- du jour : coffre de son plancher.
	KindChest = table.freeze({ Pine = "Common", Alpine = "Rare", Summit = "Epic", Glow = "Legendary" }),
	KindChestDefault = "Common",
	-- Budget PS5 et mobile (Art Bible §55.3) : une émission ≤ 60, ≤ 150 particules vivantes.
	Particles = table.freeze({ reducedFactor = 0.4, lowFactor = 0.5, dustRate = 4, maxBurst = 60, maxAlive = 150 }),
	FloatAmplitude = 0.4,
	FloatPeriod = 3.2,
	HaloTurnSeconds = 40,
	-- Sons par moment. `id` VIDE : son pas encore envoyé (emplacement `slot` repris s'il est rempli, sinon silence).
	-- Bruitages ElevenLabs choisis par Mathis à l'écoute le 17/12 (assets/audio/candidats/coffres-elevenlabs/ECOUTE.md ;
	-- 7 moments muets choisis le soir et envoyés avec son oui : aspiration, glace, tremblements, souffle, objet, givré, diamant),
	-- joués à leur vitesse d'origine (pitch 1, comme à l'écoute) ; la montée voulue passe par l'argument de Play (palier,
	-- tic, déplacement entre les portes).
	Sounds = table.freeze({
		WhooshIn = cue("rbxassetid://84283342875823", "", 0.6, 1, false, "Whoosh"), -- aspiration à l'appui
		IceCrack = cue("rbxassetid://129880811534105", "", 0.5, 1, false, "Ice"), -- la ligne de glace se fend
		CaveAmbience = cue("rbxassetid://138631457826631", "", 0.35, 1, true),
		ChestDrop = cue("rbxassetid://98056187735183", "", 0.6, 1, false, "Drop"),
		ChestImpact = cue("rbxassetid://123272833675918", "", 0.8, 1),
		ChestRattle = cue("rbxassetid://99069133915633", "", 0.35, 1), -- coups sourds, plus aigus à chaque tremblement
		Pulse = cue("rbxassetid://107867791855080", "", 0.4, 1, true), -- battement grave pendant la montée
		Palier = cue("rbxassetid://113148460903768", "", 0.6, 1, false, "Ding"), -- un ton plus haut à chaque palier
		Hold = cue("rbxassetid://75167630382367", "", 0.25, 1), -- souffle retenu avant un palier
		FalseEnd = cue("rbxassetid://130298462174669", "", 0.5, 1, false, "Whoosh"), -- tout retombe
		Restart = cue("rbxassetid://139337107009472", "", 0.9, 1, false, "Lid"), -- ça repart d'un cran
		CounterTick = cue("rbxassetid://104032534726424", "", 0.25, 1, false, "Tick"), -- le compteur grimpe
		Cracks = cue("rbxassetid://120094980062719", "", 0.6, 1, false, "Ice"), -- C : les fissures traversent la grotte
		Shatter = cue("rbxassetid://124910922808914", "", 0.9, 1, false, "Ice"), -- C : la grotte vole en éclats
		SummitWind = cue("rbxassetid://103784344852571", "", 0.4, 1, true), -- C : vent au-dessus des nuages
		DoorsIn = cue("rbxassetid://109942462191306", "", 0.5, 1, false, "Whoosh"),
		DoorMove = cue("rbxassetid://104032534726424", "", 0.15, 1), -- tic v3 du compteur, plus doux (plus l'ancien coup de bois)
		DoorPick = cue("rbxassetid://104373591694528", "", 0.7, 1, false, "Ding"),
		LidBurst = cue("rbxassetid://110390534666491", "", 0.7, 1, false, "Lid"), -- le couvercle (ou la porte) s'ouvre
		ItemRise = cue("rbxassetid://73065685766399", "", 0.5, 1),
		FrostReveal = cue("rbxassetid://111875174092816", "", 0.8, 1), -- révélation d'un objet givré
		DiamondReveal = cue("rbxassetid://122353114031385", "", 0.9, 1), -- révélation d'un diamant givré
		RevealSting = cue("", "", 1.0, 1),
		ItemLoop = cue("", "", 0.3, 1, true),
	}),
	-- Les 6 sons retenus (storyboard du 2026-12-11) : identifiants à remplir par le Studio Director après le « oui » du
	-- créateur (DEC-025). Vides : silence, sans erreur (ArenaAudio).
	SoundSlots = table.freeze({
		Ice = table.freeze({ id = "", label = "Craquement de glace" }),
		Tick = table.freeze({ id = "", label = "Tic du compteur" }),
		Drop = table.freeze({ id = "", label = "Chute du coffre" }),
		Whoosh = table.freeze({ id = "", label = "Souffle" }),
		Lid = table.freeze({ id = "", label = "Couvercle" }),
		Ding = table.freeze({ id = "", label = "Ding de palier" }),
	}),
	-- Sons de l'objet choisis par le créateur (assets/audio/choisis/CREDITS.md), repères mesurés au centième.
	BurstSounds = table.freeze({
		Shimmering = table.freeze({
			name = "Shimmering",
			impact = 1.51,
			hits = table.freeze({}),
			tail = 2.2,
			volume = 0.9,
		}),
		LevelUp08 = table.freeze({
			name = "Level Up 08",
			impact = 1.03,
			hits = table.freeze({}),
			tail = 2.77,
			volume = 0.9,
		}),
		MagicBoom = table.freeze({
			name = "Magic Boom FX",
			impact = 0.49,
			hits = table.freeze({ 0.66, 0.82, 1.21, 1.40, 1.56, 1.79 }),
			tail = 3.12,
			volume = 1,
		}),
		EpicHybridLogo = table.freeze({
			name = "Epic Hybrid Logo",
			impact = 4.22,
			hits = table.freeze({ 0.20, 0.51, 0.71, 1.08, 2.60, 3.07, 3.30, 4.17 }),
			tail = 7.56,
			volume = 1,
		}),
	}),
	BurstJingle = false,
	-- Fichiers : assets/audio/candidats/coffres-final, envoyés le 18/12 avec l'accord du créateur (modération en cours).
	-- Une piste qui ne se charge pas : toute l'ouverture garde les anciens sons par moment.
	Tracks = table.freeze({
		Common = table.freeze({ climb = "rbxassetid://140009117015102", open = "rbxassetid://71001018867397" }),
		Rare = table.freeze({ climb = "rbxassetid://98694828470561", open = "rbxassetid://94026684285958" }),
		Epic = table.freeze({ climb = "rbxassetid://92639612526997", open = "rbxassetid://133781962436151" }),
		Legendary = table.freeze({ climb = "rbxassetid://84504019177090", open = "rbxassetid://136251073603440" }),
		Mythic = table.freeze({ climb = "rbxassetid://82606239305169", open = "rbxassetid://92387189715104" }),
		Divine = table.freeze({
			climb = "rbxassetid://94005322666519",
			summit = "rbxassetid://129185875785519",
			open = "rbxassetid://71071249947356",
		}),
		Limited = table.freeze({
			climb = "rbxassetid://94005322666519",
			summit = "rbxassetid://129185875785519",
			open = "rbxassetid://71071249947356",
		}), -- les mêmes que le Divin, en attendant les siennes
	}),
	TrackVolume = 0.8,
	Click = table.freeze({
		id = "rbxassetid://89579186702720",
		volume = 0.28,
		openVolume = 0.7,
		gap = 0.04,
		climbSteps = table.freeze({ -12, -10.5, -9, -6.75, -5.25, -3 }),
	}),
	BurstSoundFor = table.freeze({
		Common = "Shimmering",
		Rare = "Shimmering",
		Epic = "LevelUp08",
		Legendary = "LevelUp08",
		Mythic = "MagicBoom",
		Divine = "MagicBoom",
		Limited = "EpicHybridLogo",
	}),
	-- Vibrations (croquis, ligne bleue sous chaque case) ; jamais sur téléphone, réglages du joueur (UI/Feedback).
	Haptics = table.freeze({
		IceCrack = table.freeze({ pulse("Small", 0.3, 60) }),
		Impact = table.freeze({ pulse("Large", 0.6, 120) }), -- un coup sec
		Rattle1 = table.freeze({ pulse("Small", 0.2, 70) }), -- petites secousses qui montent
		Rattle2 = table.freeze({ pulse("Small", 0.3, 70) }),
		Rattle3 = table.freeze({ pulse("Small", 0.35, 80) }),
		Rattle4 = table.freeze({ pulse("Small", 0.45, 80) }),
		Rattle5 = table.freeze({ pulse("Large", 0.5, 90) }),
		Palier = table.freeze({ pulse("Large", 0.5, 90) }), -- un coup par palier, de plus en plus fort (force × rang)
		Restart = table.freeze({ pulse("Large", 1, 220) }), -- ça repart : un très gros coup
		SummitWave = table.freeze({ pulse("Small", 0.15, 300, 500), pulse("Small", 0.2, 300) }), -- douce, en vagues
		DoorMove = table.freeze({ pulse("Small", 0.15, 40) }),
		DoorPick = table.freeze({ pulse("Large", 0.6, 120) }), -- un coup au choix
		RevealName = table.freeze({ pulse("Small", 0.2, 60) }),
		BugBlack = table.freeze({ pulse("Small", 0.15, 40) }), -- faux bug : un tout petit coup dans le noir
	}),
	-- Ouverture : de plus en plus fort ; Divin et Limited : le plus gros coup du jeu.
	BurstHaptic = table.freeze({
		Common = table.freeze({ pulse("Large", 0.55, 150) }),
		Rare = table.freeze({ pulse("Large", 0.65, 180) }),
		Epic = table.freeze({ pulse("Large", 0.75, 220) }),
		Legendary = table.freeze({ pulse("Large", 0.85, 260) }),
		Mythic = table.freeze({ pulse("Large", 0.95, 300) }),
		Divine = table.freeze({ pulse("Large", 1, 260, 80), pulse("Large", 0.8, 260) }),
		Limited = table.freeze({ pulse("Large", 1, 260, 80), pulse("Large", 0.8, 260) }),
	}),
	-- Rampes recalées sur la durée réelle du plan : longue secousse de la grotte qui se brise, lumière qui monte (B).
	HapticRamps = table.freeze({
		Shatter = table.freeze({ from = 0.3, to = 0.9, minSeconds = 1, maxSeconds = 2.5 }),
		Surge = table.freeze({ from = 0.1, to = 0.45, minSeconds = 0.5, maxSeconds = 2 }),
	}),
	DisplayOrder = 29,
	DebugAttribute = "MET_DebugArena",
	-- Grotte : exposition, ambiance et Bloom retenus (planche du 2026-12-11) ; la couleur de palier vient des lumières.
	Lighting = table.freeze({
		ClockTime = 0.6,
		Brightness = 0.6,
		ExposureCompensation = -0.35,
		Ambient = Color3.fromHex("1E2A3A"),
		OutdoorAmbient = Color3.fromHex("2A3458"),
		ColorShiftTop = Color3.fromHex("8296C8"),
		ColorShiftBottom = Color3.fromHex("1E2A4A"),
		FogEnd = 100_000,
		AtmosphereDensity = 0,
		AtmosphereHaze = 0,
		AtmosphereGlare = 0,
		AtmosphereOffset = 0,
		BloomIntensity = 0.3,
		BloomSize = 16,
		BloomThreshold = 1.6,
		GradeContrast = 0.18,
		GradeSaturation = 0.28,
		StartAmbient = Color3.fromHex("9AA6B6"),
		StartFillColor = Color3.fromHex("D9A066"),
		StartFill = 0.3,
		NeutralSaturation = -0.7,
		RarityLightScale = 0.55,
		RarityNeonScale = 0.78,
	}),
	Sky = table.freeze({
		ClockTime = 7.6,
		Brightness = 2.2,
		ExposureCompensation = 0,
		Ambient = Color3.fromHex("7F93B5"),
		OutdoorAmbient = Color3.fromHex("A8BEDC"),
		ColorShiftTop = Color3.fromHex("FFE2B5"),
		ColorShiftBottom = Color3.fromHex("93AEDB"),
		FogEnd = 6000,
		AtmosphereDensity = 0.28,
		AtmosphereHaze = 1.4,
		AtmosphereGlare = 0.3,
		AtmosphereOffset = 0.15,
		AtmosphereColor = Color3.fromHex("DCE8FF"),
		AtmosphereDecay = Color3.fromHex("8FA9D6"),
	}),
	Reveal = table.freeze({ ScreenHeight = 0.36, AboveCenter = 0.04, MinItemStuds = 0.6 }),
	-- Scénario Divin (18/12) : avant l'aube et nuit d'aurore, mélangées à Sky (ArenaLight.SetSkyBlend).
	SkyStory = table.freeze({
		DawnClock = 5.75,
		NightClock = 4.6,
		NightBrightness = 0.9,
		DawnAmbient = Color3.fromHex("7E90B8"),
		NightAmbient = Color3.fromHex("585C6C"),
		NightHaze = Color3.fromHex("30343F"),
	}),
	RevealLight = table.freeze({
		color = hexColor("FFE6CC"),
		brightness = 1.4,
		range = 16,
		angle = 70,
		distance = 6,
		up = 2.5,
		ramp = 0.5,
		neonDim = 0.45,
		lidDim = 0.6,
	}),
	-- Le coffre s'embellit à chaque palier (Mathis, 17/12) : même modèle, ferrures (Iron), laiton (Brass) et bois sombre
	-- (Timber) repeints selon la rareté atteinte. Commun : finition d'origine (aucune entrée).
	ChestFinishes = table.freeze({
		Rare = table.freeze({
			Iron = table.freeze({ color = hexColor("AEB8C4"), material = Enum.Material.Metal, reflectance = 0.15 }),
			Brass = table.freeze({ color = hexColor("5AA8FF"), material = Enum.Material.Neon, reflectance = 0 }),
		}),
		Epic = table.freeze({
			Iron = table.freeze({ color = hexColor("6A3FA0"), material = Enum.Material.Metal, reflectance = 0.1 }),
			Brass = table.freeze({ color = hexColor("C77DFF"), material = Enum.Material.Neon, reflectance = 0 }),
		}),
		Legendary = table.freeze({
			Iron = table.freeze({ color = hexColor("D4A040"), material = Enum.Material.Metal, reflectance = 0.2 }),
			Brass = table.freeze({ color = hexColor("FFE08A"), material = Enum.Material.Neon, reflectance = 0 }),
		}),
		Mythic = table.freeze({
			Iron = table.freeze({ color = hexColor("221A1C"), material = Enum.Material.Metal, reflectance = 0.1 }),
			Brass = table.freeze({ color = hexColor("FF3A3A"), material = Enum.Material.Neon, reflectance = 0 }),
			Timber = table.freeze({ color = hexColor("3A1A1A"), material = Enum.Material.Wood, reflectance = 0 }),
		}),
		Divine = table.freeze({
			Iron = table.freeze({ color = hexColor("F2EEE6"), material = Enum.Material.Metal, reflectance = 0.2 }),
			Brass = table.freeze({ color = hexColor("FFD86B"), material = Enum.Material.Neon, reflectance = 0 }),
			Timber = table.freeze({ color = hexColor("E8DCC4"), material = Enum.Material.Wood, reflectance = 0 }),
		}),
	}),
	SkinOverrides = table.freeze({
		-- Planches peintes en vert du coffre Commun de l'Art : bois foncé à la place (Play du 16/12 : « un coffre vert ne
		-- fait pas très beau »), en attendant le vrai modèle avec la refonte de la vallée.
		WoodGreen = table.freeze({ color = hexColor("5A3820"), material = Enum.Material.Wood, reflectance = 0 }),
		Nacre = table.freeze({ color = hexColor("C9BEDB"), material = Enum.Material.Marble, reflectance = 0.1 }),
		GiltDeep = table.freeze({
			color = hexColor("C99A3E"),
			material = Enum.Material.SmoothPlastic,
			reflectance = 0.1,
		}),
		Gilt = table.freeze({ color = hexColor("E9B949"), material = Enum.Material.SmoothPlastic, reflectance = 0.2 }),
		Ruby = table.freeze({ color = hexColor("B01E30"), material = Enum.Material.SmoothPlastic, reflectance = 0.1 }),
		RubyLight = table.freeze({
			color = hexColor("D8343E"),
			material = Enum.Material.SmoothPlastic,
			reflectance = 0.1,
		}),
		ObsidianDark = table.freeze({
			color = hexColor("2A2438"),
			material = Enum.Material.SmoothPlastic,
			reflectance = 0.15,
		}),
	}),
	HudKeep = table.freeze({
		"MET_ChestArenaOverlay",
		"MET_ChestArenaSkip",
		"MET_RarityRevealVeil",
		"MET_RarityReveal",
		"MET_FrostScreen",
		"MET_GadgetBagPick",
	}),
	Medallion = table.freeze({ diameter = 1.7, tint = 0.3, core = 0.5, sway = 25 }),
	-- Textes de l'arène (le Studio Director modifie UI/Strings en même temps : ils vivent ici). Flèches en mots : les
	-- glyphes ◀ ▶ manquent à la police du HUD (UI/Strings, 2026-12-06).
	Texts = table.freeze({
		OneIn = "1 sur {n}",
		OneInUnknown = "1 sur ???",
		OneInClimb = "{rarity} : {oneIn}",
		-- Décision du 17/12 : palier de la version (chiffre de l'objet EXACT).
		VariantOneIn = "{variant} : {oneIn}",
		VariantFrost = "Givré",
		VariantDiamond = "Diamant givré",
		ChooseDoor = "Choisis une porte",
		DoorHintPad = "Gauche / droite, puis Croix",
		DoorHintKeys = "Gauche / droite ou 1, 2, 3, puis E",
		DoorHintTouch = "Touche une porte",
		DoorNumber = "{n}",
	}),
}

-- ===== Contrôles au chargement (une erreur ici empêche une Config incohérente d'atteindre le jeu) =====

local function rankOf(id: string): number
	for index, spec in Rarities.List do
		if spec.id == id then
			return index
		end
	end
	return 0
end

for _, spec in Rarities.List do
	local id = spec.id
	local s = ChestArena.Story[id]
	local climb = ChestArena.Climb[id]
	assert(s ~= nil and climb ~= nil, `[Config.ChestArena] horaire absent pour {id}`)
	assert(ChestArena.ChestBody[id] ~= nil, `[Config.ChestArena] coffre absent pour {id}`)
	assert(ChestArena.BurstSoundFor[id] ~= nil, `[Config.ChestArena] son de l'objet absent pour {id}`)
	assert(ChestArena.BurstHaptic[id] ~= nil, `[Config.ChestArena] vibration absente pour {id}`)
	assert(climb[#climb] == id and climb[1] == "Common", `[Config.ChestArena] {id} : montée du Commun jusqu'à {id}`)
	for index = 2, #climb do
		assert(rankOf(climb[index]) > rankOf(climb[index - 1]), `[Config.ChestArena] {id} : paliers dans l'ordre`)
	end
	assert(#s.paliers == #climb and #s.holds == #climb, `[Config.ChestArena] {id} : un instant par palier`)
	assert(
		math.abs(s.reveal - ChestArena.Durations[id]) < 1e-9,
		`[Config.ChestArena] {id} : objet montré à la durée de DEC-188`
	)
	assert(
		math.abs(s.paliers[1] - ChestArena.Story.Common.paliers[1]) < 1e-9,
		`[Config.ChestArena] {id} : même début pour tous`
	)
	for index = 2, #s.paliers do
		local gap = s.paliers[index] - s.paliers[index - 1]
		assert(gap >= ChestArena.ClimbLight.minGap - 1e-9, `[Config.ChestArena] {id} : 2,5 changements/s au plus`)
		assert(s.holds[index] < gap, `[Config.ChestArena] {id} : souffle retenu plus court que l'écart`)
	end
	local last = s.paliers[#s.paliers]
	assert(last < s.open and s.open < s.rise and s.rise <= s.reveal, `[Config.ChestArena] {id} : ouverture puis objet`)
	assert(s.particles <= ChestArena.Particles.maxBurst, `[Config.ChestArena] {id} : ≤ 60 particules`)
	if s.sequence == "A" then
		assert(s.falseEnd == nil and s.summit == nil, `[Config.ChestArena] {id} : séquence courte`)
	else
		local falseEnd, restart = s.falseEnd :: number, s.restart :: number
		assert(falseEnd ~= nil and restart ~= nil, `[Config.ChestArena] {id} : fausse fin`)
		assert(
			falseEnd > s.paliers[#s.paliers - 1] and math.abs(restart - last) < 1e-9,
			`[Config.ChestArena] {id} : la fausse fin précède le dernier palier`
		)
		assert(restart - falseEnd >= 1 - 1e-9, `[Config.ChestArena] {id} : tout s'arrête ~1 s`)
	end
	if s.sequence == "C" then
		local shatter, summit, doors, pick =
			s.shatter :: number, s.summit :: number, s.doors :: number, s.doorPick :: number
		assert(
			last < shatter and shatter < summit and summit < doors and doors < pick and pick < s.open,
			`[Config.ChestArena] {id} : brise, sommet, portes, ouverture`
		)
		assert(
			math.abs(pick - doors - ChestArena.Doors.autoSeconds) < 1e-9,
			`[Config.ChestArena] {id} : une porte s'ouvre seule après {ChestArena.Doors.autoSeconds} s`
		)
	end
end
assert(
	ChestArena.Story.Common.sequence == "A" and ChestArena.Story.Legendary.sequence == "B",
	"[Config.ChestArena] séquences A et B"
)
assert(ChestArena.Doors.count >= 2 and ChestArena.Doors.count <= 3, "[Config.ChestArena] 2 ou 3 portes")
for index, at in ChestArena.Chain.paliers do
	assert(index == 1 or at - ChestArena.Chain.paliers[index - 1] >= ChestArena.ClimbLight.minGap - 1e-9, "lot")
end
assert(
	ChestArena.Chain.reveal + ChestArena.Chain.hold <= ChestArena.FastMaxSeconds + 1e-9,
	"[Config.ChestArena] lot : objet à 2,5 s + 1,2 s de lecture"
)
assert(ChestArena.Chain.hold >= 1.2 - 1e-9, "[Config.ChestArena] lot : objet lisible au moins 1,2 s")
assert(ChestArena.Skip.fade + ChestArena.Skip.reveal < 0.6, "[Config.ChestArena] Passer : objet en moins de 0,6 s")
assert(ChestArena.Skip.availableAt == 1.5, "[Config.ChestArena] Passer : disponible dès 1,5 s")
for key, spec in ChestArena.BurstSounds do
	assert(spec.impact > 0 and spec.impact < spec.tail, `[Config.ChestArena] son {key} : impact dans le son`)
end
assert(
	ChestArena.Reveal.ScreenHeight > 0 and ChestArena.Reveal.ScreenHeight <= 0.4,
	"[Config.ChestArena] objet gagné : 40 % de l'écran au plus"
)
assert(
	math.abs(ChestArena.Reveal.AboveCenter) + ChestArena.Reveal.ScreenHeight / 2 <= 0.45,
	"[Config.ChestArena] objet gagné : entièrement dans l'image"
)
assert(ChestArena.Lighting.AtmosphereDensity == 0, "[Config.ChestArena] aucune brume dans la grotte fermée")
for _, spec in Rarities.List do
	local a = ChestArena.Aura[spec.id]
	assert(a ~= nil and #a.layers > 0, `[Config.ChestArena] brillance absente pour {spec.id}`)
	local alive = 0
	for _, l in a.layers do
		assert(l.texture ~= "" and #l.colors >= 1, `[Config.ChestArena] {spec.id}.{l.name} : image et couleur`)
		assert(l.idle >= 0 and l.idle <= l.open, `[Config.ChestArena] {spec.id}.{l.name} : posé <= ouvert`)
		assert(l.lifeMin > 0 and l.lifeMin <= l.lifeMax, `[Config.ChestArena] {spec.id}.{l.name} : durée de vie`)
		assert(l.sizeMin > 0 and l.sizeMin <= l.sizeMax, `[Config.ChestArena] {spec.id}.{l.name} : taille`)
		assert(l.transparency >= 0 and l.transparency < 1, `[Config.ChestArena] {spec.id}.{l.name} : transparence`)
		alive += l.open * (l.lifeMin + l.lifeMax) / 2
	end
	assert(alive <= ChestArena.AuraBudget.maxAlive, `[Config.ChestArena] {spec.id} : brillance dans le budget`)
	local g = a.glow
	if g then
		assert(g.period >= 1 and g.depth >= 0 and g.depth <= 0.5, `[Config.ChestArena] {spec.id} : pulsation douce`)
		assert(g.cycle == nil or ChestArena.SkinCycles[g.cycle] ~= nil, `[Config.ChestArena] {spec.id} : cycle`)
	end
end
for key, cycle in ChestArena.SkinCycles do
	assert(#cycle.colors >= 2 and cycle.period / #cycle.colors >= 1, `[Config.ChestArena] peau {key} : cycle lent`)
end
assert(ChestArena.ChestFit.minScale > 0 and ChestArena.ChestFit.minScale <= 1, "[Config.ChestArena] ChestFit.minScale")
for key, spec in ChestArena.Sounds do
	-- Aucun son provisoire de l'interface dans l'arène (créateur, 2026-12-11) : un vrai son (id) ou le silence.
	assert(spec.tone == "", `[Config.ChestArena] son {key} : aucun son provisoire de l'interface`)
	assert(spec.slot == nil or ChestArena.SoundSlots[spec.slot] ~= nil, `[Config.ChestArena] son {key} : emplacement`)
	assert(spec.slot == nil or spec.loop ~= true, `[Config.ChestArena] son {key} : une boucle n'a pas d'emplacement`)
end
for key, ramp in ChestArena.HapticRamps do
	assert(ramp.minSeconds > 0 and ramp.minSeconds <= ramp.maxSeconds, `[Config.ChestArena] rampe {key}`)
	assert(ramp.from >= 0 and ramp.to <= 1, `[Config.ChestArena] rampe {key} : intensités`)
end

return table.freeze(ChestArena)
