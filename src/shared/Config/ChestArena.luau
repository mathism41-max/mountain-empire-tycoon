--!strict
-- ChestArena (Config) : réglages de l'arène 3D d'ouverture des coffres « grotte de glace » (DEC-133, DEC-160 : storyboard validé) : position cachée, noms des modèles de l'Art et repères de secours, cercle de socles, caméra, couleurs de rareté, horaire du storyboard (tronc commun, escalier des couleurs, roue, plongée, explosion, séquences spéciales), version enchaînée d'un lot, mouvements réduits, « Passer », particules, sons par moment (clés vides en attendant les envois), sons d'explosion calés sur leurs repères mesurés, vibrations, peau du coffre acheté (DEC-160 point 6 : pose et cadrage ChestFit, teintes irisées SkinCycles) et sa brillance par rareté (Aura, AuraBudget). Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; règles : Utilities/ChestArenaRules ; scène : client/ChestArena ; pilote :
-- client/Controllers/ChestArenaController. Modèles : docs/reports/import-arene-coffres-2026-12-10.md (le code lit les
-- NOMS et les REPÈRES, jamais des formes). Storyboard : docs/ui/STORYBOARD_COFFRE.md (§4 : horaire ; §7 : liste du Lead).
--
-- Choix (2026-12-11, DEC-160, puis storyboard docs/design/STORYBOARD_OUVERTURE_COFFRE.md, mise à jour du créateur
-- de 22 h 52) :
-- - Durées jusqu'à l'objet montré (nom, rareté, boutons), depuis l'appui, transition comprise : Commun 8 s ; Rare 9 ;
--   Épique 10 ; Légendaire 11,5 ; Mythique 13 ; Divin 14,5 ; Limited 15 (la cinématique Limited, aimée du créateur,
--   est la référence de rythme et ne change pas). Même début (0 à 3,6 s) pour tous. Révélation V1 « la plongée » pour
--   toutes les raretés (le « type animé » V3 et le geste de l'avatar sont reportés).
-- - Plus c'est rare, plus il y a d'ÉTAGES (jamais un même plan vide rallongé) : marches de l'escalier (1 à 7), roue qui
--   ralentit longtemps (tics de plus en plus espacés), plongée, explosion et ralenti, puis PRÉSENTATION de l'objet
--   (Commun, Rare, Épique : anneau, étincelles, caméra qui s'approche) ou SÉQUENCE SPÉCIALE (Légendaire et plus).
-- - « Passer » disponible dès Skip.availableAt (1,5 s), à la manette, au clavier et au toucher.
-- - Coffre posé : celui du GENRE acheté (ChestLookFrom = "Kind") : il n'annonce rien.
-- - Plusieurs coffres : on reste dans la grotte, le coffre suivant redescend à la place de l'ancien (Chain, 3 s par
--   coffre + 1,2 s de lecture au moins, storyboard du 2026-12-11). « Passer » (Rond) : objet montré en moins de
--   0,6 s (Skip).
-- - Sons : les sons de révélation choisis par le créateur sont envoyés et branchés dans UI/FeedbackSounds
--   (Reveal<Rareté>, une seule source) ; l'explosion tombe pile sur leur impact mesuré (BurstSounds.impact = décalage
--   de départ du son). Les autres moments ont une clé `id` VIDE en attendant leurs sons, et, quand il existe, un son
--   provisoire de UI/FeedbackSounds (`tone`).

local Rarities = require(script.Parent.Rarities)
local RarityFx = require(script.Parent.RarityFx)
local Types = require(script.Parent.Parent.Types.ChestArena)

type RarityTiming = Types.RarityTiming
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

-- Pose et cadrage des coffres par rareté (DEC-160 point 6 : 4,95 à 8,44 studs de large, 4,0 à 6,4 de haut, couvercle
-- qui recule jusqu'à 5,7 studs). Repères : coffres de l'ancien kit (le plus grand : 7,29 × 5,42), validés en Play.
export type ChestFitSpec = {
	fill: number, -- part du demi-champ occupée au plus par le coffre (caisse + couvercle ouvert), au champ le plus serré
	minAspect: number, -- format le plus étroit cadré (largeur / hauteur)
	maxAspect: number, -- format le plus large pris en compte (16:9 : une fenêtre plus large est cadrée comme du 16:9)
	maxPull: number, -- recul maximal de CameraChest (studs)
	pullStep: number, -- pas de la recherche du recul (studs)
	maxReach: number, -- distance horizontale maximale à l'axe du coffre, couvercle compris (socles du cercle au-delà)
	maxTop: number, -- hauteur maximale, couvercle ouvert compris (cadre de CameraChest)
	minBottom: number, -- point le plus bas permis du couvercle ouvert (au-dessus du dessus du socle hexagonal)
	minScale: number, -- jamais plus petit (un coffre trop grand est signalé, pas écrasé)
	lidOvershoot: number, -- dépassement de l'ouverture (OutBack ≈ 10 %) : LidOpenDeg × lidOvershoot
	sweepSteps: number, -- angles testés de 0 à l'ouverture maximale
}

-- Brillance des coffres par rareté (créateur, 2026-12-11 : « de la brillance, des effets, une aura de coffre pour les
-- plus rares »). Une COUCHE = un ParticleEmitter (créé une fois par coffre, débit réglé à chaque image) :
-- `source` : "Metal" (ferrures : pièces Metal / Foil du coffre et du couvercle), "Body" (surface de la boîte du coffre),
-- "Center" (point au centre : aura douce derrière le coffre, ZOffset négatif).
-- `idle` / `open` : particules par seconde coffre posé / couvercle ouvert (avant budget et réglages).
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
	sizeEnd: number, -- taille en fin de vie (× taille) : 0 = scintillement qui s'éteint
	transparency: number, -- au plus visible (0..1)
	speedMin: number,
	speedMax: number,
	accelY: number, -- studs/s² (braises : vers le haut ; paillettes, plumes : vers le bas)
	drag: number,
	rotSpeed: number, -- degrés/s (± au hasard)
	spread: number, -- degrés autour du haut
	lightEmission: number,
	zOffset: number,
}

-- Aura (Highlight, DepthMode Occluded) : voile de couleur sur le coffre et contour lumineux. Transparences au repos ;
-- `openBoost` : part de visibilité en plus à l'ouverture ; `depth` : amplitude de la pulsation (InOut Sine, `period`) ;
-- `cycle` : clé de SkinCycles (contour et voile irisés).
export type AuraGlow = {
	fill: Color3,
	outline: Color3,
	fillTransparency: number,
	outlineTransparency: number,
	openBoost: number,
	period: number,
	depth: number,
	cycle: string?,
	cycleFill: number, -- part de la teinte du cycle dans le voile (0 : voile fixe ; le contour suit le cycle)
}

-- Rayons doux (Divin) : Beams en éventail derrière le coffre, qui se balancent lentement.
export type AuraRays = {
	count: number,
	length: number,
	width0: number,
	width1: number,
	transparency: number, -- au plus visible
	spreadDeg: number,
	swayDeg: number,
	period: number,
	cycle: string?,
	lightEmission: number, -- part ajoutée à l'image (Bloom) : basse sur la nacre du Divin
}

export type AuraLight = { color: Color3, idle: number, open: number, range: number }

-- `lidLight` : facteur sur MET_OpenBrightness (lumière du lit du coffre) ; nacre du Divin : plus bas (Bloom).
-- `fill` : facteur sur la lumière d'appoint de la révélation (RevealLight) : métal sombre plus, nacre moins.
export type AuraSpec = {
	layers: { AuraLayer },
	glow: AuraGlow?,
	rays: AuraRays?,
	light: AuraLight?,
	lidLight: number?,
	fill: number?,
}

-- Budget de la brillance (Art Bible §55.3) : particules vivantes au plus par coffre, rampes d'allumage.
export type AuraBudget = {
	maxAlive: number,
	settle: number, -- s : l'éclat monte après l'impact (coffre posé)
	openRamp: number, -- s : montée à l'ouverture
	softRamp: number, -- s : montée à l'ouverture avec « Réduire les flashs »
	softDepth: number, -- « Réduire les flashs » : part de la pulsation gardée
	softBoost: number, -- « Réduire les flashs » : part du surplus d'ouverture gardé
}

-- Son d'un moment : `id` = rbxassetid du son choisi par le créateur (VIDE tant qu'il n'est pas envoyé) ; `tone` = clé
-- provisoire de UI/FeedbackSounds ("" = silence) ; `loop` : boucle (seulement avec un id) ; `slot` : emplacement de
-- SoundSlots dont le son est repris quand `id` est vide (même fichier, hauteur et volume du moment).
export type SoundCue = { id: string, tone: string, volume: number, pitch: number, loop: boolean?, slot: string? }

-- Emplacement d'un des 6 sons retenus pour l'ouverture (storyboard du 2026-12-11) : `id` VIDE tant que le Studio
-- Director ne l'a pas rempli (après le « oui » du créateur). Un emplacement vide = silence, jamais d'erreur.
export type SoundSlot = { id: string, label: string }

-- Rampe de vibration recalée sur la durée réelle d'un plan (grondement de la roue, plongée) : de `from` à `to`,
-- durée du plan bornée à [minSeconds, maxSeconds].
export type HapticRamp = { from: number, to: number, minSeconds: number, maxSeconds: number }

-- Son d'explosion d'une rareté. Le fichier vient d'UNE seule source : la clé Reveal<Rareté> de UI/FeedbackSounds
-- (sons choisis par le créateur, envoyés le 2026-12-11). `impact` = instant (s, dans le fichier) de l'impact sur
-- lequel tombe l'explosion : le son démarre donc `impact` secondes avant (décalage de repère). `hits` : autres
-- attaques mesurées (petits éclats synchronisés). Lu à sa vitesse d'origine (PlaybackSpeed 1) pour que les repères
-- restent exacts.
export type BurstSound = {
	name: string, -- titre du son choisi (CREDITS.md)
	impact: number,
	hits: { number },
	tail: number, -- fin de la traîne (s)
	volume: number,
}

-- Vibration : impulsions { motor, intensity, ms, gapMs? } (UI/Feedback.PlayPulses, HapticEffect avec repli SetMotor).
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
	-- Étalonnage de la scène (ColorCorrection de ArenaScene) : contraste et saturation gardés dans les couleurs vives.
	GradeContrast: number,
	GradeSaturation: number,
	-- Lumières de rareté (HaloLight, PedestalLight, lumières MET_RarityColor de l'Art) : part de leur intensité d'origine.
	RarityLightScale: number,
	-- Pièces Neon de rareté (anneau du halo, runes, lueurs des socles) : luminance gardée sous le seuil du Bloom.
	RarityNeonScale: number,
	-- Colonne de lumière du couvercle : opacité maximale (0..1).
	ColumnOpacity: number,
}

export type RevealFraming = {
	ScreenHeight: number,
	AboveCenter: number,
	MinItemStuds: number,
	-- Gros plan de révélation (Play 2 du 2026-12-11 : caisse coupée en bas, couvercle qui remplissait le haut) : la
	-- caisse ENTIÈRE (socle -> couvercle ouvert) tient dans ChestFill de l'image, derrière et sous l'objet. L'œil
	-- recule de Camera.heroDistance jusqu'à MaxDistance (pas DistanceStep) et descend sous l'objet de 0 à MaxBelow
	-- (pas BelowStep), jamais à moins de MinEyeAboveSpot au-dessus du pied du coffre.
	ChestFill: number,
	MaxDistance: number,
	MaxBelow: number,
	MinEyeAboveSpot: number,
	DistanceStep: number,
	BelowStep: number,
}

-- Lumière d'appoint de la révélation (Play 2 du 2026-12-11 : caisse noire dans la phase sombre de la plongée) :
-- SpotLight blanc chaud, faible, sans ombre, `distance` studs devant la caisse (côté caméra) et `up` au-dessus de son
-- centre, tourné vers elle ; monte en `ramp` s dès l'arrêt de la roue. Pièces Neon de la peau (lit, liseré, gemmes)
-- assombries de `neonDim` et lumière du lit baissée de `lidDim` pendant la révélation : l'objet reste la vedette.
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

-- Matière d'une clé de peau (attribut MET_Key) remplacée sur le CLONE de l'arène (l'asset n'est pas modifié).
export type SkinOverride = { color: Color3, material: Enum.Material, reflectance: number }

export type StoryStepSpec = { rarity: string, start: number, duration: number }

-- Caméra (storyboard §2 à §3). Angles en degrés, distances en studs.
export type StoryCamera = {
	approachFov: number, -- rapprochement pendant les tremblements (50 -> 44)
	lidKick: number, -- à-coup du couvercle (champ -4° en 0,08 s)
	lidKickSeconds: number,
	lidBreath: number, -- respiration (+3° en 0,5 s)
	lidBreathSeconds: number,
	wideMix: number, -- plan large pendant la roue : part de CameraStart entre CameraChest (0) et CameraStart (1)
	orbitDeg: number, -- orbite lente pendant la roue
	stepKick: number, -- à-coup de champ à chaque marche
	stepBreath: number,
	stepShake: number, -- micro-secousse à chaque marche dès l'or
	impactShake: number,
	rattleShake: { number },
	diveFov: number, -- fin de la plongée
	diveRoll: number, -- inclinaison qui se redresse à l'arrivée
	diveArc: number, -- hauteur de l'arc de la plongée
	heroDistance: number, -- repli de CameraHero : distance horizontale à l'objet
	heroBelow: number, -- repli de CameraHero : la caméra est un peu SOUS l'objet (légère contre-plongée)
	slowmoFov: number, -- recul pendant le ralenti
	revealOrbit: number, -- respiration de la révélation : orbite ±
	revealFov: number, -- et champ ±
	revealPeriod: number,
}

export type ChestArenaConfig = {
	HiddenOrigin: CFrame,
	SlotCount: number,
	RingRadius: number,
	PlinthHeight: number,
	ItemHover: number,
	ItemSize: number,
	RiseDepth: number,
	Assets: {
		Root: string,
		Folder: string,
		Cave: string,
		CaveObsidian: string,
		Plinth: string,
		Chests: string,
		RarityChests: string, -- MET_Assets.<RarityChests>.<Rareté> : peau du coffre acheté (DEC-160 point 6)
		Collection: string, -- MET_Assets.<Collection>.MET_Collection_<Id> : modèle 3D d'un objet de coffre
		HeroMarker: string, -- repère CameraHero (demandé à l'Art ; repli calculé)
	},
	Markers: MarkerSet,
	Fov: { Start: number, Chest: number, Zoom: number },
	RarityGlow: { [string]: Color3 },
	Neutral: Color3,
	Cycles: { [string]: Cycle },
	-- Teintes irisées des pièces MET_ColorCycle des coffres (clé = valeur de l'attribut : "Divine" nacre, "Limited"
	-- caméléon) ; fondu InOut Sine d'une couleur à l'autre. Les explosions gardent Cycles.
	SkinCycles: { [string]: Cycle },
	ChestFit: ChestFitSpec,
	Aura: { [string]: AuraSpec },
	AuraBudget: AuraBudget,
	ChestBody: { [string]: Color3 },
	Looks: { Ice: LookColors, Obsidian: LookColors },
	Trunk: TrunkTimes,
	Steps: { StoryStepSpec },
	Timings: { [string]: RarityTiming },
	Camera: StoryCamera,
	Climb: {
		holdDim: number, -- souffle retenu : lumières -40 %
		longHoldDim: number, -- avant l'obsidienne : -60 %
		dimFade: number,
		reducedDim: number, -- « Réduire les flashs » : baisse douce
		reducedDimFade: number,
		blend: number, -- passage d'une couleur à l'autre (fondu court ; « Réduire les flashs » : marche entière)
		waveSeconds: number, -- anneau de couleur au sol
		waveRadius: number,
		obsidianSeconds: number, -- onde d'obsidienne (marche 7)
		passedFade: number, -- socles des raretés dépassées
	},
	Wheel: { turnsPerSecond: number, minTurns: number },
	Items: { stagger: number, arc: number, landBounce: number, spinSeconds: number, heroLift: number },
	DropHeight: number,
	SlowmoScale: number,
	Chain: {
		first: TrunkTimes,
		next: TrunkTimes,
		stepSeconds: number,
		stop: number,
		burst: number,
		reveal: number,
		hold: number,
		shortSpecial: number, -- « Cinématiques courtes » : séquence spéciale raccourcie
		itemStagger: number,
		itemArc: number,
	},
	Reduced: {
		trunk: TrunkTimes,
		stepSeconds: number,
		stop: number,
		burst: number,
		reveal: number,
	},
	-- « Passer » : fondu, explosion courte ; `availableAt` : s depuis l'appui avant que « Passer » soit possible (le
	-- bouton apparaît à ce moment, à la manette, au clavier et au toucher).
	Skip: { fade: number, burst: number, availableAt: number },
	-- Présentation de l'objet (Commun, Rare, Épique : pas de séquence spéciale) : il faut au moins `minSeconds` entre la
	-- fin du ralenti et l'objet montré ; `fovPush` : la caméra s'approche (degrés de champ, InOut Sine) ; `sparkles` :
	-- étincelles de la couleur (avant budget) ; anneau au sol de `waveRadius` studs en `waveSeconds`.
	Showcase: { minSeconds: number, fovPush: number, sparkles: number, waveRadius: number, waveSeconds: number },
	-- Mouvements réduits : la caméra ne coupe plus, elle passe par un fondu au noir de `fade` s de part et d'autre.
	ReducedCut: { fade: number },
	Transition: { blackIn: number, line: number, open: number, out: number, lineThickness: number },
	FastMaxSeconds: number,
	FastRevealHold: number,
	RevealHoldMax: number,
	ChestLookFrom: "Winner" | "Kind",
	KindChest: { [string]: string },
	KindChestDefault: string,
	Flash: {
		peak: { [string]: number },
		rise: number,
		fall: number,
		reducedPeak: number,
		reducedRise: number,
		reducedFall: number,
		whiteFromRank: number,
		whiteSeconds: number, -- le cœur blanc ne dure que ces secondes après l'explosion (quelques images)
		specialHit: number, -- éclat (couleur de la rareté) du coup final de la séquence spéciale
	},
	Particles: { reducedFactor: number, lowFactor: number, dustRate: number, maxBurst: number, maxAlive: number },
	MaxRays: number,
	HaloTurnSeconds: number,
	FloatAmplitude: number,
	FloatPeriod: number,
	Sounds: { [string]: SoundCue },
	SoundSlots: { [string]: SoundSlot },
	BurstSounds: { [string]: BurstSound },
	BurstSoundFor: { [string]: string },
	Haptics: { [string]: { Pulse } },
	BurstHaptic: { [string]: { Pulse } },
	HapticRamps: { [string]: HapticRamp },
	DisplayOrder: number,
	DebugAttribute: string,
	Lighting: ArenaLighting,
	Reveal: RevealFraming,
	RevealLight: RevealLightSpec,
	SkinOverrides: { [string]: SkinOverride },
	-- Écrans de PlayerGui gardés allumés quand l'arène cache le HUD (Cinematic/Heritage/UiHider) ; s'ajoutent à
	-- UI/ChestOpeningRules.ArenaKeep (ui-ux), relu à chaque scène.
	HudKeep: { string },
	-- Médaillons de glace des socles (storyboard §7 point 11, repli sans modèle 3D) : diamètre (studs), part de la
	-- couleur de rareté dans la glace, taille du cœur lumineux.
	Medallion: { diameter: number, tint: number, core: number, sway: number },
}

local function timing(
	stop: number,
	burst: number,
	reveal: number,
	special: number,
	slowmo: number,
	shake: number,
	revealHold: number,
	burstParticles: number,
	rays: number,
	recipe: string
): RarityTiming
	return table.freeze({
		stop = stop,
		burst = burst,
		reveal = reveal,
		special = special,
		slowmo = slowmo,
		shake = shake,
		revealHold = revealHold,
		burstParticles = burstParticles,
		rays = rays,
		recipe = recipe,
	})
end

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
	lid: number,
	itemsOut: number,
	itemsLand: number,
	itemsDone: number,
	wheel: number,
	climb: number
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
		itemsOut = itemsOut,
		itemsLand = itemsLand,
		itemsDone = itemsDone,
		wheel = wheel,
		climb = climb,
	})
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

-- Rampe de vibration (grondement continu) : `steps` impulsions de 100 ms, de `from` à `to`.
local function ramp(from: number, to: number, seconds: number): { Pulse }
	local steps = math.max(1, math.floor(seconds * 10 + 0.5))
	local out: { Pulse } = {}
	for index = 1, steps do
		local k = if steps > 1 then (index - 1) / (steps - 1) else 1
		table.insert(out, pulse("Large", from + (to - from) * k, 100))
	end
	return table.freeze(out)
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
	SlotCount = 8,
	RingRadius = 10,
	PlinthHeight = 1.25,
	ItemHover = 1.1,
	ItemSize = 2.2,
	RiseDepth = 3.5,
	Assets = table.freeze({
		Root = "MET_Assets",
		Folder = "ChestArena",
		Cave = "MET_ChestArena_Cave_A",
		CaveObsidian = "MET_ChestArena_Cave_A_Obsidian",
		Plinth = "MET_ChestArena_Plinth_A",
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
	-- Tronc commun (storyboard §2, plans 1 à 6) : identique pour toutes les raretés.
	--            close  noir  ligne ouvert swap chute impact tremblements         tasse couv. sortie pose  complet roue escalier
	Trunk = trunk(
		0.10,
		0.35,
		0.55,
		0.80,
		0,
		0.80,
		1.05,
		{ 1.40, 1.70, 1.92 },
		2.05,
		2.10,
		2.45,
		2.80,
		3.10,
		3.10,
		3.60
	),
	-- Escalier des couleurs (storyboard §3, plan 7) : même horaire pour tout le monde ; un souffle retenu précède
	-- chaque marche qui ne suit pas directement la précédente (dès l'or).
	Steps = table.freeze({
		table.freeze({ rarity = "Common", start = 3.60, duration = 0.40 }),
		table.freeze({ rarity = "Rare", start = 4.00, duration = 0.40 }),
		table.freeze({ rarity = "Epic", start = 4.40, duration = 0.40 }),
		table.freeze({ rarity = "Legendary", start = 5.10, duration = 0.50 }),
		table.freeze({ rarity = "Mythic", start = 5.90, duration = 0.50 }),
		table.freeze({ rarity = "Divine", start = 6.70, duration = 0.50 }),
		table.freeze({ rarity = "Limited", start = 7.70, duration = 1.00 }),
	}),
	-- Fin de chaque rareté. `reveal` = durée voulue par le créateur (mise à jour du 2026-12-11, 22 h 52). Étages après
	-- la dernière marche (fin : 4,0 / 4,4 / 4,8 / 5,6 / 6,4 / 7,2 / 8,7 s) : la roue ralentit (1,4 à 2,0 s), plongée
	-- (0,8 à 1,0 s), explosion et ralenti, puis présentation (Commun à Épique, 1,15 à 1,6 s) ou un temps calme de
	-- 0,7 à 0,8 s et la séquence spéciale (Légendaire 2,0 s, Mythique 2,6, Divin 2,9, Limited 2,8). Limited inchangé.
	--                   arrêt  boom  objet spécial ralenti secousse tenue part. rayons explosion
	Timings = table.freeze({
		Common = timing(5.5, 6.4, 8.0, 0, 0.45, 0.06, 2.5, 12, 6, "Frost"),
		Rare = timing(6.2, 7.1, 9.0, 0, 0.50, 0.09, 2.5, 18, 6, "Star"),
		Epic = timing(6.8, 7.8, 10.0, 0, 0.60, 0.12, 3.0, 24, 8, "Spiral"),
		Legendary = timing(7.4, 8.3, 11.5, 2.0, 0.50, 0.16, 3.0, 32, 10, "Gold"),
		Mythic = timing(8.2, 9.1, 13.0, 2.6, 0.55, 0.20, 3.5, 40, 12, "Shock"),
		Divine = timing(9.2, 10.2, 14.5, 2.9, 0.60, 0.25, 3.5, 48, 12, "Prism"),
		Limited = timing(10.1, 10.9, 15.0, 2.8, 0.60, 0.25, 3.5, 48, 12, "Eclipse"),
	}),
	Camera = table.freeze({
		approachFov = 44,
		lidKick = 4,
		lidKickSeconds = 0.08,
		lidBreath = 3,
		lidBreathSeconds = 0.5,
		wideMix = 0.55,
		orbitDeg = 8,
		stepKick = 2,
		stepBreath = 0.25,
		stepShake = 0.05,
		impactShake = 0.12,
		rattleShake = table.freeze({ 0, 0.05, 0.08 }),
		-- Gros plan final (planche du 2026-12-11 : plongée à peine visible, objet petit) : œil à 3 studs de l'objet,
		-- champ 34° (la vue large est à 50°), objet à 34 % de la hauteur de l'image. Play 2 du 2026-12-11 :
		-- heroDistance est la distance MINIMALE ; ChestArenaRules.HeroFit recule l'œil et règle la contre-plongée par
		-- coffre pour que la caisse entière tienne sous l'objet (Reveal.ChestFill).
		diveFov = 34,
		diveRoll = 3,
		diveArc = 3,
		heroDistance = 3,
		heroBelow = 0.35,
		slowmoFov = 2,
		revealOrbit = 2,
		revealFov = 0.5,
		revealPeriod = 4,
	}),
	Climb = table.freeze({
		holdDim = 0.4,
		longHoldDim = 0.6,
		dimFade = 0.1,
		reducedDim = 0.2,
		reducedDimFade = 0.3,
		blend = 0.12,
		waveSeconds = 0.3,
		waveRadius = 16,
		obsidianSeconds = 1.0,
		passedFade = 0.5,
	}),
	Wheel = table.freeze({ turnsPerSecond = 0.9, minTurns = 1 }),
	Items = table.freeze({ stagger = 0.04, arc = 4, landBounce = 0.1, spinSeconds = 6, heroLift = 0.6 }),
	DropHeight = 14,
	SlowmoScale = 0.35,
	-- Plusieurs coffres (lot) ou ouverture rapide : objet montré à 2,5 s, puis LISIBLE au moins 1,2 s avant le coffre
	-- suivant (storyboard du 2026-12-11 : 0,5 s avant) ; le coffre suivant redescend à la place de l'ancien, sans
	-- écran noir (DEC-160 point 5). « Passer » pendant ces 1,2 s n'abrège rien.
	Chain = table.freeze({
		first = trunk(0, 0.10, 0.14, 0.20, 0, 0.20, 0.35, { 0.42 }, 0.49, 0.52, 0.60, 0.75, 0.90, 0.60, 1.10),
		next = trunk(0, 0, 0, 0, 0.20, 0.20, 0.35, { 0.42 }, 0.49, 0.52, 0.60, 0.75, 0.90, 0.60, 1.10),
		stepSeconds = 0.15, -- un seul changement de couleur, directement à la rareté gagnée
		stop = 1.7,
		burst = 2.0,
		reveal = 2.5,
		hold = 1.2,
		shortSpecial = 1.0,
		itemStagger = 0.02,
		itemArc = 2,
	}),
	-- « Réduire les mouvements » (storyboard §6) : fondus, coffre déjà posé, roue arrêtée, un seul fondu de couleur de
	-- 0,15 s, caméra qui coupe, pas de ralenti ni de séquence spéciale : ≈ 4 s jusqu'à l'objet.
	Reduced = table.freeze({
		trunk = trunk(0, 0.30, 0.30, 0.60, 0, 0.60, 0.60, {}, 1.20, 1.40, 1.80, 1.80, 2.40, 2.40, 3.00),
		stepSeconds = 0.15,
		stop = 3.30,
		burst = 3.45,
		reveal = 4.0,
	}),
	-- « Passer » (Rond, DEC-160 point 5) : fondu de 0,15 s puis explosion courte de 0,4 s : objet montré à 0,55 s.
	Skip = table.freeze({ fade = 0.15, burst = 0.4, availableAt = 1.5 }),
	Showcase = table.freeze({ minSeconds = 0.4, fovPush = 2, sparkles = 10, waveRadius = 9, waveSeconds = 0.6 }),
	ReducedCut = table.freeze({ fade = 0.2 }),
	-- Écran noir (ChestOpening lit blackIn et out) : blackIn = noir complet après l'appui (storyboard plan 1).
	Transition = table.freeze({ blackIn = 0.35, line = 0.20, open = 0.25, out = 0.35, lineThickness = 0.006 }),
	FastMaxSeconds = 3.7, -- lot : 2,5 s jusqu'à l'objet + 1,2 s de lecture
	FastRevealHold = 0.5,
	RevealHoldMax = 120,
	ChestLookFrom = "Kind",
	-- Coffre posé selon le genre ouvert (DEC-160 point 2). Coffre de glace du cadeau du jour : coffre de son plancher.
	KindChest = table.freeze({ Pine = "Common", Alpine = "Rare", Summit = "Epic", Glow = "Legendary" }),
	KindChestDefault = "Common",
	-- Éclair de l'explosion (planche du 2026-12-11 : image presque blanche) : pics plus bas, descente plus courte, et
	-- blanc seulement pendant `whiteSeconds` (≈ 7 images à 60 i/s), puis la couleur de la rareté.
	Flash = table.freeze({
		peak = table.freeze({
			Common = 1.5,
			Rare = 1.8,
			Epic = 2.2,
			Legendary = 2.6,
			Mythic = 3,
			Divine = 3.4,
			Limited = 3.4,
		}),
		rise = 0.08,
		fall = 0.5,
		reducedPeak = 1,
		reducedRise = 0.6,
		reducedFall = 1.2,
		whiteFromRank = 4,
		whiteSeconds = 0.12,
		specialHit = 1.8,
	}),
	-- Budget PS5 et mobile (Art Bible §55.3, storyboard §6) : une émission ≤ 60, ≤ 150 particules vivantes.
	Particles = table.freeze({ reducedFactor = 0.4, lowFactor = 0.5, dustRate = 4, maxBurst = 60, maxAlive = 150 }),
	MaxRays = 12,
	HaloTurnSeconds = 20,
	FloatAmplitude = 0.4,
	FloatPeriod = 3.2,
	-- Sons par moment (storyboard §7 point 14). `id` VIDE : le son choisi n'est pas encore envoyé ; `tone` : son
	-- provisoire déjà dans le jeu (UI/FeedbackSounds), "" = silence.
	-- Créateur, 2026-12-11 (écoute de l'ouverture) : les sons provisoires empruntés à l'interface (DailyOpen au
	-- couvercle, toc de pose, Tick, Remove, ding de beauté, BoostOn, cloche) « ne vont pas du tout » : TOUS muets en
	-- attendant les sons choisis par le créateur. Seul le son d'explosion de la rareté (BurstSounds) reste.
	-- Storyboard du 2026-12-11 : les moments reprennent l'un des 6 emplacements de SoundSlots (`slot`) avec leur
	-- hauteur et leur volume (souffle plus aigu à la plongée, chute très basse aux tremblements, glace lente avant
	-- l'obsidienne, tic plus franc à l'arrêt, ding qui monte d'un ton à chaque marche).
	Sounds = table.freeze({
		WhooshIn = cue("", "", 0.6, 1, false, "Whoosh"), -- aspiration à l'appui
		IceCrack = cue("", "", 0.5, 1, false, "Ice"), -- la ligne de glace se fend
		CaveAmbience = cue("", "", 0.35, 1, true),
		ChestDrop = cue("", "", 0.6, 1, false, "Drop"), -- chute, impact compris
		ChestImpact = cue("", "", 0.8, 1),
		ChestRattle = cue("", "", 0.3, 0.55, false, "Drop"), -- coups sourds (hauteur montante à chaque tremblement)
		Pulse = cue("", "", 0.4, 1, true), -- pulsation basse qui accélère
		LidBurst = cue("", "", 0.9, 1, false, "Lid"),
		ItemWhoosh = cue("", "", 0.35, 1.1, false, "Whoosh"), -- souffle léger des objets
		ItemLand = cue("", "", 0.2, 1, false, "Ding"), -- gamme qui monte
		WheelSpin = cue("", "", 0.4, 1, true),
		WheelTick = cue("", "", 0.3, 1, false, "Tick"),
		ColorStep = cue("", "", 0.6, 1, false, "Ding"), -- un ton plus haut à chaque marche
		DeepIceGroan = cue("", "", 0.7, 0.6, false, "Ice"), -- craquement grave avant l'obsidienne
		ObsidianSpread = cue("", "", 0.6, 1),
		WheelStop = cue("", "", 0.6, 0.9, false, "Tick"), -- le « clac » d'arrêt
		DiveWhoosh = cue("", "", 0.6, 1.2, false, "Whoosh"), -- plongée, un peu plus aigu
		IceShatter = cue("", "", 0.6, 1),
		SpecialIn = cue("", "", 0.6, 1, false, "Whoosh"),
		SpecialHit = cue("", "", 0.7, 1),
		Showcase = cue("", "", 0.5, 1.5, false, "Ding"), -- présentation de l'objet (Commun à Épique)
		-- Le son de la rareté (Reveal<Rareté>) joue à l'EXPLOSION, calé sur son impact : rien de plus à la révélation.
		RevealSting = cue("", "", 1.0, 1),
		ItemLoop = cue("", "", 0.3, 1, true),
	}),
	-- Les 6 sons retenus pour l'ouverture : identifiants à remplir par le Studio Director après le « oui » du créateur
	-- (envoi Open Cloud, DEC-025). Vides : silence, sans erreur (ArenaAudio).
	SoundSlots = table.freeze({
		Ice = table.freeze({ id = "", label = "Craquement de glace" }),
		Tick = table.freeze({ id = "", label = "Tic de la roue" }),
		Drop = table.freeze({ id = "", label = "Chute du coffre" }),
		Whoosh = table.freeze({ id = "", label = "Souffle de la caméra" }),
		Lid = table.freeze({ id = "", label = "Couvercle" }),
		Ding = table.freeze({ id = "", label = "Ding de couleur" }),
	}),
	-- Sons d'explosion choisis par le créateur (assets/audio/choisis/CREDITS.md), repères mesurés au centième ; le
	-- fichier joué est celui de la clé FeedbackSounds Reveal<Rareté> (BurstSoundFor : rareté -> repères de ce son).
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
	BurstSoundFor = table.freeze({
		Common = "Shimmering",
		Rare = "Shimmering",
		Epic = "LevelUp08",
		Legendary = "LevelUp08",
		Mythic = "MagicBoom",
		Divine = "MagicBoom",
		Limited = "EpicHybridLogo",
	}),
	-- Vibrations (storyboard, colonne « Vibration ») ; jamais sur téléphone, réglages du joueur (UI/Feedback).
	Haptics = table.freeze({
		IceCrack = table.freeze({ pulse("Small", 0.3, 60) }),
		Impact = table.freeze({ pulse("Large", 0.6, 120) }),
		Rattle1 = table.freeze({ pulse("Small", 0.3, 80) }),
		Rattle2 = table.freeze({ pulse("Small", 0.4, 80) }),
		Rattle3 = table.freeze({ pulse("Small", 0.5, 80) }),
		Lid = table.freeze({ pulse("Large", 0.7, 150) }),
		ItemLand = table.freeze({ pulse("Small", 0.15, 30) }),
		WheelRumble = ramp(0.15, 0.3, 0.5),
		Heartbeat = table.freeze({ pulse("Large", 0.35, 60, 80), pulse("Large", 0.5, 80) }),
		Groan = ramp(0.2, 0.5, 0.5),
		ObsidianRoll = table.freeze({ pulse("Large", 0.5, 600) }),
		WheelStop = table.freeze({ pulse("Small", 0.4, 60) }),
		Dive = ramp(0.2, 0.6, 0.6),
		SpecialIn = table.freeze({ pulse("Small", 0.3, 80) }),
		SpecialHit = table.freeze({ pulse("Large", 0.8, 200) }),
		RevealName = table.freeze({ pulse("Small", 0.2, 60) }),
		Showcase = table.freeze({ pulse("Small", 0.25, 60, 120), pulse("Small", 0.15, 50) }),
	}),
	BurstHaptic = table.freeze({
		Common = table.freeze({ pulse("Large", 0.5, 150) }),
		Rare = table.freeze({ pulse("Large", 0.6, 180) }),
		Epic = table.freeze({ pulse("Large", 0.7, 220) }),
		Legendary = table.freeze({ pulse("Large", 0.8, 260) }),
		Mythic = table.freeze({ pulse("Large", 0.9, 300) }),
		Divine = table.freeze({ pulse("Large", 1, 200), pulse("Large", 0.6, 200) }),
		Limited = table.freeze({ pulse("Large", 1, 200), pulse("Large", 0.6, 200) }),
	}),
	-- Rampes recalées sur les horaires (storyboard du 2026-12-11) : grondement de la roue jusqu'à la 1re marche,
	-- plongée de l'arrêt à l'explosion (WheelRumble et Dive ci-dessus : valeurs de repli).
	HapticRamps = table.freeze({
		WheelRumble = table.freeze({ from = 0.15, to = 0.3, minSeconds = 0.3, maxSeconds = 1 }),
		Dive = table.freeze({ from = 0.2, to = 0.6, minSeconds = 0.3, maxSeconds = 1.2 }),
	}),
	DisplayOrder = 29,
	DebugAttribute = "MET_DebugArena",
	-- Planche du 2026-12-11 (essai Mythique) : dès la 2e moitié (violet, rose), l'image devenait presque blanche et la
	-- grotte disparaissait. Exposition, ambiance et Bloom baissés (ambiance proposée par la fiche de l'Art : #1E2A3A,
	-- seuil du Bloom 1,6), lumières et Neon de rareté retenus, contraste et saturation remontés.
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
		RarityLightScale = 0.55,
		RarityNeonScale = 0.78,
		ColumnOpacity = 0.35,
	}),
	Reveal = table.freeze({
		ScreenHeight = 0.34,
		AboveCenter = 0.06,
		MinItemStuds = 0.6,
		ChestFill = 0.86,
		MaxDistance = 10.5,
		MaxBelow = 2.5,
		MinEyeAboveSpot = 0.8,
		DistanceStep = 0.25,
		BelowStep = 0.05,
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
	-- Nacre du Divin (Glass EEE6F3, Reflectance 0,25) : aplat blanc avec le Bloom au gros plan (Play 2 du 2026-12-11).
	-- Dans l'arène : marbre pastel, peu réfléchissant ; ferrures et ailes lisibles.
	-- Or du Légendaire (Play 3 du 2026-12-11 : caisse NOIRE au gros plan) : seule peau tout en Metal ; en rendu
	-- physique, un métal ne renvoie presque pas de lumière diffuse, il reflète la grotte sombre (lumière d'appoint sans
	-- effet). Dans l'arène : or peint satiné, éclairé par les lampes. Le scintillement suit toujours ces pièces
	-- (attribut MET_WasMetal).
	SkinOverrides = table.freeze({
		Nacre = table.freeze({ color = hexColor("C9BEDB"), material = Enum.Material.Marble, reflectance = 0.1 }),
		GiltDeep = table.freeze({
			color = hexColor("C99A3E"),
			material = Enum.Material.SmoothPlastic,
			reflectance = 0.1,
		}),
		Gilt = table.freeze({ color = hexColor("E9B949"), material = Enum.Material.SmoothPlastic, reflectance = 0.2 }),
		-- Rubis du Mythique (Glass 9B1426, reflet 0,15) et obsidienne du Limited (Glass 1B1724, reflet 0,25) : même
		-- risque de caisse noire (le verre reflète la grotte sombre). Dans l'arène : rubis un peu plus clair, obsidienne
		-- violet nuit, peu réfléchissants ; liserés Neon (RubyGlow, Violet, Amethyst) inchangés. RubyLight (Metal) suit
		-- l'or du Légendaire : laque rouge, scintillement gardé (MET_WasMetal).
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
}

-- Contrôles au chargement (une erreur ici empêche une Config incohérente d'atteindre le jeu).
for index, spec in Rarities.List do
	local t = ChestArena.Timings[spec.id]
	assert(t ~= nil, `[Config.ChestArena] horaire absent pour {spec.id}`)
	assert(ChestArena.ChestBody[spec.id] ~= nil, `[Config.ChestArena] coffre absent pour {spec.id}`)
	assert(ChestArena.Flash.peak[spec.id] ~= nil, `[Config.ChestArena] éclair absent pour {spec.id}`)
	assert(ChestArena.BurstSoundFor[spec.id] ~= nil, `[Config.ChestArena] son d'explosion absent pour {spec.id}`)
	assert(ChestArena.BurstHaptic[spec.id] ~= nil, `[Config.ChestArena] vibration absente pour {spec.id}`)
	local step = ChestArena.Steps[index]
	assert(step ~= nil and step.rarity == spec.id, `[Config.ChestArena] marche {index} = {spec.id}`)
	local climbEnd = step.start + step.duration
	assert(climbEnd <= t.stop and t.stop < t.burst, `[Config.ChestArena] {spec.id} : escalier, arrêt, explosion`)
	assert(t.burst + t.slowmo <= t.reveal - t.special + 1e-9, `[Config.ChestArena] {spec.id} : ralenti avant la suite`)
	assert(t.burstParticles <= ChestArena.Particles.maxBurst, `[Config.ChestArena] {spec.id} : ≤ 60 particules`)
	assert(t.rays <= ChestArena.MaxRays, `[Config.ChestArena] {spec.id} : ≤ 12 rayons`)
end
for index = 2, #ChestArena.Steps do
	local a, b = ChestArena.Steps[index - 1], ChestArena.Steps[index]
	assert(b.start >= a.start + a.duration - 1e-9, "[Config.ChestArena] marches dans l'ordre, sans chevauchement")
	-- Au plus 2,5 changements de couleur par seconde (sous le seuil des 3 flashs par seconde, storyboard §3).
	assert(b.start - a.start >= 0.4 - 1e-9, "[Config.ChestArena] une marche toutes les 0,4 s au plus vite")
end
for key, spec in ChestArena.BurstSounds do
	assert(spec.impact > 0 and spec.impact < spec.tail, `[Config.ChestArena] son {key} : impact dans le son`)
end
assert(ChestArena.Trunk.climb == ChestArena.Steps[1].start, "[Config.ChestArena] l'escalier suit le tronc commun")
assert(
	ChestArena.Chain.reveal + ChestArena.Chain.hold <= ChestArena.FastMaxSeconds + 1e-9,
	"[Config.ChestArena] lot : objet à 2,5 s + 1,2 s de lecture"
)
assert(ChestArena.Chain.hold >= 1.2 - 1e-9, "[Config.ChestArena] lot : objet lisible au moins 1,2 s")
assert(ChestArena.Skip.fade + ChestArena.Skip.burst < 0.6, "[Config.ChestArena] Passer : objet en moins de 0,6 s")
assert(ChestArena.Skip.availableAt == 1.5, "[Config.ChestArena] Passer : disponible dès 1,5 s")
for _, spec in Rarities.List do
	local t = ChestArena.Timings[spec.id]
	local after = t.burst + t.slowmo
	if t.special <= 0 then
		-- Sans séquence spéciale : la présentation remplit la fin (jamais un plan vide trop long).
		local show = t.reveal - after
		assert(
			show >= ChestArena.Showcase.minSeconds and show <= 1.8,
			`[Config.ChestArena] {spec.id} : présentation de 0,4 à 1,8 s`
		)
	else
		assert(t.reveal - t.special - after <= 1, `[Config.ChestArena] {spec.id} : temps calme d'une seconde au plus`)
	end
end
assert(ChestArena.SlotCount >= 4 and ChestArena.SlotCount <= 12, "[Config.ChestArena] 4 à 12 socles")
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
	-- Teinte lente : au moins 1 s par couleur (aucun clignotement, « Réduire les flashs » compris).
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
