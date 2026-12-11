--!strict
-- SnowmobileFx (Config) : habillages 3D posés sur la motoneige, effets visuels par habillage (flammes, reflet chromé, braises et traînée de lave, traînée d'étoiles), repère du klaxon d'appel et points d'accroche des sons. Propriétaire : lead-luau-developer.
--
-- Exception du créateur à DEC-161 (2026-12-11) : la motoneige sort avec 3 habillages (SnowmobFlames Épique,
-- SnowmobChrome Légendaire, SnowmobileAurora Divin), puis la braise (SnowmobEmber Mythique, même jour : recoloration
-- seule, aucun habillage 3D, effet "Ember" propre). Pose : Services/SnowmobileService (modèles de l'Art, fiches
-- docs/reports/import-collection-lotM2 et lotM4) ; effets : Controllers/SnowmobileFxController ; règles pures :
-- Utilities/SnowmobileFxRules (tests/unit/SnowmobileFx.spec). Règle DEC-103 : monde vivant, budget PS5 et mobile
-- (Art Bible §55.3), « Réduire les effets / flashs / mouvements » et mode performance respectés.
-- ⚠ PROVISOIRE : couleurs, débits et distances à valider en Play (Art, PS5).
--
-- Sons (DEC-159) : identifiants VIDES = muet, aucune erreur. Le créateur choisit chaque son (2 ou 3 propositions de
-- banques libres de droits), aucun son d'interface emprunté.

export type Paint = { color: Color3, material: Enum.Material }

-- Habillage 3D (Model `model` sous ReplicatedStorage.<AssetsFolder>.<CollectionFolder>, attribut OverlayOf = le
-- modèle de la motoneige, même pivot). `paint` : couleur et matière par suffixe de MeshPart (`<model>_<Suffixe>`),
-- appliquées sur la copie posée (l'asset n'est pas modifié).
export type OverlaySpec = { model: string, paint: { [string]: Paint } }

export type FlamesSpec = {
	colors: { Color3 }, -- dégradé des particules (début, milieu, fin)
	rateIdle: number, -- particules/s à l'arrêt, moteur en marche
	rateFull: number, -- particules/s à pleine vitesse
	lifetime: NumberRange,
	size: number, -- studs (taille de départ)
	speed: number, -- studs/s, vers l'arrière
	dashBurst: number, -- étincelles émises d'un coup à l'élan (par côté)
	dashFactor: number, -- débit multiplié pendant l'élan
}

-- Braise (Mythique) : signature distincte des flammes violettes de l'Épique : braises orange qui s'échappent du capot,
-- traînée de lave rougeoyante POSÉE sur la neige derrière la chenille (ruban à plat qui refroidit en quelques secondes),
-- braises qui flottent au-dessus de la lave, lueur orange sur la neige (Near seulement).
export type EmberSpec = {
	colors: { Color3 }, -- braises : chaud, orange, rouge sombre
	lavaColors: { Color3 }, -- lave sur la neige : fraîche, rouge, refroidie (charbon)
	hoodRateIdle: number, -- braises du capot par seconde à l'arrêt, moteur en marche
	hoodRateFull: number, -- à pleine vitesse
	hoodLifetime: NumberRange,
	hoodSize: number,
	hoodRise: number, -- studs/s vers le haut
	trailRateFull: number, -- braises au-dessus de la lave à pleine vitesse (aucune sous minSpeed)
	minSpeed: number, -- studs/s : en dessous, ni lave ni braises de traînée
	trailLifetime: NumberRange,
	trailSize: number,
	lavaSeconds: number, -- la lave reste posée ... secondes (effets complets)
	lavaShortSeconds: number, -- effets réduits ou mode performance
	glowBrightness: number, -- lueur orange sur la neige (PointLight, Near, ni mode performance ni éclairage bas)
	glowRange: number, -- studs
	dashBurst: number, -- braises émises d'un coup à l'élan (par émetteur)
	dashFactor: number, -- débits multipliés pendant l'élan
}

export type SweepSpec = {
	everySeconds: number, -- un balayage toutes les ...
	sweepSeconds: number, -- durée d'un balayage, de l'avant vers l'arrière
	color: Color3,
	brightness: number, -- PointLight au sommet du balayage
	range: number, -- studs
	glints: number, -- étincelles au passage (0 si « Réduire les flashs »)
}

export type TrailSpec = {
	colors: { Color3 },
	rateFull: number, -- étoiles/s à pleine vitesse (aucune à l'arrêt)
	minSpeed: number, -- studs/s : en dessous, pas d'étoile
	lifetime: NumberRange,
	size: number,
	ribbonSeconds: number, -- durée du ruban (Trail) derrière la chenille
}

export type CallSpec = {
	color: Color3,
	sizePx: number, -- taille du repère à l'écran (pixels, constante)
	maxDistance: number, -- studs : visible de toute la vallée
	pulseSeconds: number,
}

export type SoundSpec = {
	id: string, -- "" = muet (choix du créateur à venir)
	volume: number,
}

export type SnowmobileFxConfig = {
	AssetsFolder: string,
	CollectionFolder: string,
	Overlays: { [string]: OverlaySpec },
	OverlayDrop: { string }, -- suffixes jamais posés (boîte de calage `_Anchor`)
	-- Effet par habillage : "Flames" | "Chrome" | "Ember" | "Aurora" | "StarTrail"
	SkinFx: { [string]: string },
	-- Repères de repli (studs, repère du pivot de la motoneige ; avant vers -Z) quand le modèle de l'Art est absent.
	Fallback: {
		exhaust: { Vector3 },
		trail: { Vector3 },
		spark: { Vector3 },
		sweepFrom: Vector3,
		sweepTo: Vector3,
		call: Vector3,
		hood: Vector3, -- braises du capot (repère Hood de l'Art s'il existe)
		lava: { Vector3 }, -- bords de la traînée de lave, au ras de la neige (repères Lava_L / Lava_R)
		embers: Vector3, -- braises au-dessus de la lave (repère EmberTrail)
	},
	-- Détail selon la distance à la caméra : Near (tout), Mid (sans particules ni lumière), au-delà rien.
	NearStuds: number,
	MidStuds: number,
	MaxRides: number, -- motoneiges décorées à la fois (les plus proches)
	MaxAlivePerEmitter: number, -- plafond : débit × durée de vie maximale (particules vivantes par émetteur)
	ReducedFactor: number, -- « Effets visuels : réduits »
	PerfFactor: number, -- mode performance
	Flames: FlamesSpec,
	Ember: EmberSpec,
	Chrome: SweepSpec,
	Aurora: TrailSpec,
	StarTrail: TrailSpec,
	Call: CallSpec,
	Sounds: {
		Start: SoundSpec, -- démarrage (montée en selle du conducteur)
		Engine: SoundSpec, -- moteur en boucle
		Dash: SoundSpec, -- élan des flammes et de la braise
		Horn: SoundSpec, -- klaxon d'appel de la chromée
	},
	EnginePitchIdle: number,
	EnginePitchFull: number,
	SoundRollOff: number, -- studs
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

local SnowmobileFx: SnowmobileFxConfig = deepFreeze({
	AssetsFolder = "MET_Assets",
	CollectionFolder = "Collection",
	Overlays = {
		-- Lot M4 : flammes Neon (orange dans l'asset) en VIOLET (DEC-158, créateur 2026-12-11), pare-buffle forgé gardé.
		SnowmobFlames = {
			model = "MET_Collection_SnowmobFlames",
			paint = {
				Fire = { color = Color3.fromHex("9A4DFF"), material = Enum.Material.Neon },
				Light = { color = Color3.fromHex("D2A8FF"), material = Enum.Material.Neon },
			},
		},
		-- Lot M2 : « Feu bleu » (COLLECTION_LANCEMENT : « des flammes bleues qui lèchent la neige ») : rubans bleu feu.
		SnowmobileAurora = {
			model = "MET_Collection_SnowmobileAurora",
			paint = {
				Aurora = { color = Color3.fromHex("4FA8FF"), material = Enum.Material.Neon },
			},
		},
	},
	OverlayDrop = { "Anchor" },
	SkinFx = {
		SnowmobFlames = "Flames",
		SnowmobChrome = "Chrome",
		SnowmobEmber = "Ember",
		SnowmobileAurora = "Aurora",
		SnowmobPioneer = "StarTrail",
	},
	Fallback = {
		exhaust = { Vector3.new(-0.55, 1.3, 5.6), Vector3.new(0.55, 1.3, 5.6) },
		trail = { Vector3.new(-0.6, 0.6, 5.9), Vector3.new(0.6, 0.6, 5.9) }, -- repères Trail_L / Trail_R du lot M2
		spark = { Vector3.new(-1.7, 1.9, -4.55), Vector3.new(1.7, 1.9, -4.55) }, -- repères Spark_L / Spark_R du lot M4
		sweepFrom = Vector3.new(0, 2.7, -5.4),
		sweepTo = Vector3.new(0, 2.7, 5.2),
		call = Vector3.new(0, 7, 0),
		-- Braise (2026-12-11, aucun modèle 3D) : repères PROVISOIRES du Lead, pivot au sol (SnowmobileService), avant -Z.
		hood = Vector3.new(0, 2.2, -3.2),
		lava = { Vector3.new(-0.7, 0.15, 5.5), Vector3.new(0.7, 0.15, 5.5) },
		embers = Vector3.new(0, 0.35, 5.6),
	},
	NearStuds = 140,
	MidStuds = 320,
	MaxRides = 4,
	MaxAlivePerEmitter = 16,
	ReducedFactor = 0.5,
	PerfFactor = 0.35,
	Flames = {
		colors = { Color3.fromHex("E9D2FF"), Color3.fromHex("9A4DFF"), Color3.fromHex("3B1C6E") },
		rateIdle = 4,
		rateFull = 30,
		lifetime = NumberRange.new(0.25, 0.5),
		size = 0.7,
		speed = 7,
		dashBurst = 10,
		dashFactor = 1.8,
	},
	-- Braise (Mythique) : orange et rouge de lave, jamais de violet (DEC-158 : violet = flammes de l'Épique).
	Ember = {
		colors = { Color3.fromHex("FFE39A"), Color3.fromHex("FF6A1F"), Color3.fromHex("5A1608") },
		lavaColors = { Color3.fromHex("FF6A1A"), Color3.fromHex("C8240C"), Color3.fromHex("3A1A14") },
		hoodRateIdle = 3,
		hoodRateFull = 8,
		hoodLifetime = NumberRange.new(1.2, 1.9),
		hoodSize = 0.22,
		hoodRise = 2.5,
		trailRateFull = 10,
		minSpeed = 4,
		trailLifetime = NumberRange.new(0.9, 1.5),
		trailSize = 0.3,
		lavaSeconds = 3,
		lavaShortSeconds = 1.5,
		glowBrightness = 0.9,
		glowRange = 9,
		dashBurst = 10,
		dashFactor = 1.6,
	},
	Chrome = {
		everySeconds = 4.5,
		sweepSeconds = 1.1,
		color = Color3.fromHex("FFF1C9"),
		brightness = 2.2,
		range = 7,
		glints = 3,
	},
	Aurora = {
		colors = { Color3.fromHex("E6F4FF"), Color3.fromHex("6FB8FF"), Color3.fromHex("1E5BD8") },
		rateFull = 18,
		minSpeed = 4,
		lifetime = NumberRange.new(0.8, 1.3),
		size = 0.45,
		ribbonSeconds = 0.5,
	},
	-- « Pionnier » du pack (DEC-120, capacité visuelle StarTrail) : étoiles dorées, plus discrètes.
	StarTrail = {
		colors = { Color3.fromHex("FFF6D8"), Color3.fromHex("FFD36B"), Color3.fromHex("B8862C") },
		rateFull = 10,
		minSpeed = 4,
		lifetime = NumberRange.new(0.7, 1.1),
		size = 0.4,
		ribbonSeconds = 0.4,
	},
	Call = {
		color = Color3.fromHex("FFD86B"),
		sizePx = 46,
		maxDistance = 1500,
		pulseSeconds = 1.2,
	},
	Sounds = {
		Start = { id = "", volume = 0.6 },
		Engine = { id = "", volume = 0.45 },
		Dash = { id = "", volume = 0.7 },
		Horn = { id = "", volume = 0.8 },
	},
	EnginePitchIdle = 0.8,
	EnginePitchFull = 1.35,
	SoundRollOff = 90,
} :: SnowmobileFxConfig)

assert(SnowmobileFx.NearStuds < SnowmobileFx.MidStuds, "[Config.SnowmobileFx] Near < Mid")
assert(SnowmobileFx.MaxRides >= 1 and SnowmobileFx.MaxAlivePerEmitter > 0, "[Config.SnowmobileFx] plafonds")
assert(SnowmobileFx.Chrome.sweepSeconds < SnowmobileFx.Chrome.everySeconds, "[Config.SnowmobileFx] balayage")
assert(
	#SnowmobileFx.Fallback.lava == 2 and SnowmobileFx.Ember.lavaShortSeconds <= SnowmobileFx.Ember.lavaSeconds,
	"[Config.SnowmobileFx] braise : deux bords de lave, durée courte <= durée pleine"
)

return SnowmobileFx
