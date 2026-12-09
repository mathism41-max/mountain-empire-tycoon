--!strict
-- DayLighting (Config) : éclairage du cycle jour / nuit côté client (étapes clés de la lumière, allumage des fenêtres et lanternes au crépuscule, budget des lumières, mode bas). Propriétaire : lead-luau-developer.
-- DEC-082 (créateur, 2026-12-09) : journée chaude et dorée (ART_BIBLE §27.4), soir orangé de coucher de soleil, nuit
-- bleutée avec lanternes et fenêtres ambre. Références : assets/references/objets/132_jour-nuit-station (v1 à v3),
-- 134 / 134_v2 (kit d'éclairage). Le ciel rose-violet des planches n'est PAS repris (Decay et brume restent bleu-gris).
-- Affichage seulement : aucune valeur ici n'a d'effet de jeu (la nuit du jeu reste décidée par le serveur,
-- DayCycleService). Règles pures : Utilities/DayLightingRules (tests/unit/DayLighting.spec). Appliqué par
-- Controllers/LightingController. docs/TechnicalArchitecture.md, « Éclairage de nuit et transition jour / nuit ».
--
-- Heures : `At` = heure du CYCLE (0..24, DayCycleRules : le jour va de 7 h à 19 h en 15 min, la nuit de 19 h à 7 h en
-- 5 min ; 1 h de jeu = 75 s le jour, 25 s la nuit). `Sun` = Lighting.ClockTime posé à cette étape (position du soleil
-- et de la lune) ; entre deux étapes, le soleil avance toujours vers l'avant (passage de 24 h à 0 h compris).
-- VALEURS DE DÉPART, NON CALIBRÉES EN JEU (comme ART_BIBLE §27.4) : à régler sur les captures du Studio Director.

export type LightingLook = {
	Sun: number, -- Lighting.ClockTime
	Brightness: number,
	Exposure: number, -- Lighting.ExposureCompensation
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ShiftTop: Color3, -- Lighting.ColorShift_Top
	ShiftBottom: Color3, -- Lighting.ColorShift_Bottom
	FogColor: Color3, -- Atmosphere.Color (Density, Offset, Haze, Glare : DistantViewController)
	FogDecay: Color3, -- Atmosphere.Decay
	BloomThreshold: number, -- BloomEffect.Threshold (mode complet seulement)
	BloomIntensity: number,
	SunRays: number, -- SunRaysEffect.Intensity (mode complet seulement)
	Tint: Color3, -- ColorCorrectionEffect.TintColor de l'Art (MET_ColorCorrection), mode complet seulement
	Stars: number, -- Sky.StarCount
}

export type Keyframe = LightingLook & {
	At: number, -- heure du cycle, 0 <= At < 24, croissantes dans la liste
	Name: string, -- repère lisible (attribut LightingStage du contrôleur)
}

-- Allumage des lumières : chaque fenêtre, lanterne ou lampadaire a une « graine » stable dans [0, 1[ (tirée de sa
-- position, DayLightingRules.Seed) ; elle s'allume à OnFrom + graine x (OnTo - OnFrom) et s'éteint le matin à
-- OffFrom + graine x (OffTo - OffFrom). Les petites graines s'allument les premières et s'éteignent les premières.
export type ScheduleConfig = {
	OnFrom: number, -- heure du cycle : première lumière allumée
	OnTo: number, -- dernière lumière allumée
	OffFrom: number, -- matin : première lumière éteinte
	OffTo: number, -- dernière lumière éteinte
	GroupJitter: number, -- écart de graine des fenêtres d'un même bâtiment (0 : toutes ensemble)
	CatchUpSeconds: number, -- saut d'horloge (bouton admin « Nuit », DayCycleSkip, fin de cinématique) : lumières
	-- rattrapées une à une sur ces secondes au lieu de toutes d'un coup
}

export type GlowConfig = {
	WarmColor: Color3, -- fenêtres et lanternes la nuit (ART_BIBLE §2 « Lumière chaude » #FFB65C)
	LanternColor: Color3, -- lanternes et lampadaires sans couleur propre
	WindowDayMix: number, -- le jour, fenêtre allumée = mélange (couleur d'origine -> lueur) à cette part, sans néon
	BulbDayMix: number, -- le jour, ampoule ou lanterne allumée : idem
	LampDarkColor: Color3, -- ampoule d'un lampadaire du joueur éteinte (avant le mélange du jour)
}

export type BudgetConfig = {
	MaxLightsPerValley: number, -- TechnicalArchitecture §6 : PointLight + SpotLight + SurfaceLight allumées par vallée
	LampCutStuds: number, -- lumières des lampadaires du joueur coupées au-delà (comme Village.Life.LightsCutStuds)
	CheckSeconds: number, -- recompte et choix des lumières des lampadaires
}

export type LevelConfig = {
	UpdateSeconds: number, -- pas de la lumière (Lighting, Atmosphere)
	GlowSeconds: number, -- pas de l'allumage des fenêtres et lanternes
	PointLights: boolean, -- PointLight allumées la nuit (village, lampadaires) ; false : néon seul
	PostEffects: boolean, -- Bloom, SunRays, teinte de ColorCorrection animés
	StarFactor: number, -- part de Stars appliquée
}

export type DayLightingConfig = {
	Enabled: boolean,
	Keyframes: { Keyframe },
	JumpHours: number, -- écart d'heure entre deux pas au-delà duquel on parle de saut (et non d'écoulement normal)
	TransitionSeconds: number, -- fondu d'un saut (ancien rendu -> nouveau)
	Schedule: ScheduleConfig,
	Glow: GlowConfig,
	Budget: BudgetConfig,
	Full: LevelConfig, -- préréglages Moyen, Élevé, Ultra, et Proposé hors qualité Roblox basse
	Low: LevelConfig, -- Mode performance, préréglage Bas (ou Proposé avec Roblox à 1-3), Personnalisé sans effets
}

local hex = Color3.fromHex

local function key(look: Keyframe): Keyframe
	return table.freeze(look)
end

local DayLighting: DayLightingConfig = table.freeze({
	Enabled = true,
	Keyframes = table.freeze({
		-- Nuit profonde : lune haute, lumière bleutée (valeurs de la « vraie nuit » du 2026-12-08, déjà vue en Play).
		key({
			At = 1,
			Name = "Nuit",
			Sun = 0.5,
			Brightness = 0.9,
			Exposure = 0,
			Ambient = hex("262E4E"),
			OutdoorAmbient = hex("46528A"),
			ShiftTop = hex("9FB4E8"),
			ShiftBottom = hex("2A3A66"),
			FogColor = hex("1B2A4E"),
			FogDecay = hex("2A3A66"),
			BloomThreshold = 1.2,
			BloomIntensity = 0.5,
			SunRays = 0,
			Tint = hex("E8EEFF"),
			Stars = 5000,
		}),
		-- Fin de nuit : même rendu (la lune descend), point de départ de l'aube.
		key({
			At = 5.6,
			Name = "Nuit",
			Sun = 4.9,
			Brightness = 0.9,
			Exposure = 0,
			Ambient = hex("262E4E"),
			OutdoorAmbient = hex("46528A"),
			ShiftTop = hex("9FB4E8"),
			ShiftBottom = hex("2A3A66"),
			FogColor = hex("1B2A4E"),
			FogDecay = hex("2A3A66"),
			BloomThreshold = 1.2,
			BloomIntensity = 0.5,
			SunRays = 0,
			Tint = hex("E8EEFF"),
			Stars = 5000,
		}),
		-- Aube : ciel qui pâlit, premières couleurs chaudes à l'horizon (sans rose-violet).
		key({
			At = 6.5,
			Name = "Aube",
			Sun = 6.1,
			Brightness = 1.1,
			Exposure = 0,
			Ambient = hex("363C5A"),
			OutdoorAmbient = hex("5E6894"),
			ShiftTop = hex("FFB27A"),
			ShiftBottom = hex("4E5C8C"),
			FogColor = hex("9C9AAE"),
			FogDecay = hex("3A4572"),
			BloomThreshold = 1.4,
			BloomIntensity = 0.45,
			SunRays = 0.03,
			Tint = hex("F4F0F2"),
			Stars = 1500,
		}),
		-- Matin : soleil bas et doré (planche 132 « Matin »), ombres longues.
		key({
			At = 7.6,
			Name = "Matin",
			Sun = 7.4,
			Brightness = 2.2,
			Exposure = -0.1,
			Ambient = hex("4E5066"),
			OutdoorAmbient = hex("9A9AB0"),
			ShiftTop = hex("FFD29A"),
			ShiftBottom = hex("9DB0D0"),
			FogColor = hex("E6D8C8"),
			FogDecay = hex("8A93AE"),
			BloomThreshold = 1.8,
			BloomIntensity = 0.35,
			SunRays = 0.08,
			Tint = hex("FFF4E6"),
			Stars = 0,
		}),
		-- Jour : valeurs de référence d'ART_BIBLE §27.4 (soleil chaud, ombres bleutées, la neige ne « brûle » pas).
		key({
			At = 10.5,
			Name = "Jour",
			Sun = 11.6,
			Brightness = 2.6,
			Exposure = -0.2,
			Ambient = hex("4B5568"),
			OutdoorAmbient = hex("8E9CB4"),
			ShiftTop = hex("FFE6C4"),
			ShiftBottom = hex("9DB4D6"),
			FogColor = hex("C9D6EA"),
			FogDecay = hex("7F93B0"),
			BloomThreshold = 1.8,
			BloomIntensity = 0.35,
			SunRays = 0.04,
			Tint = hex("F6F9FF"),
			Stars = 0,
		}),
		-- Fin du jour : même rendu, le soleil a avancé (13,5 h d'ART_BIBLE au milieu de la journée).
		key({
			At = 15.6,
			Name = "Jour",
			Sun = 15.2,
			Brightness = 2.6,
			Exposure = -0.2,
			Ambient = hex("4B5568"),
			OutdoorAmbient = hex("8E9CB4"),
			ShiftTop = hex("FFE6C4"),
			ShiftBottom = hex("9DB4D6"),
			FogColor = hex("C9D6EA"),
			FogDecay = hex("7F93B0"),
			BloomThreshold = 1.8,
			BloomIntensity = 0.35,
			SunRays = 0.04,
			Tint = hex("F6F9FF"),
			Stars = 0,
		}),
		-- Coucher de soleil : lumière orangée (ART_BIBLE §27.4 « Coucher de soleil » ; Decay moins violet que la planche).
		key({
			At = 17.8,
			Name = "Coucher",
			Sun = 17.35,
			Brightness = 2,
			Exposure = -0.05,
			Ambient = hex("574E58"),
			OutdoorAmbient = hex("8A8FB0"),
			ShiftTop = hex("FFB65C"),
			ShiftBottom = hex("9AA0C4"),
			FogColor = hex("F2C9A8"),
			FogDecay = hex("7F86A6"),
			BloomThreshold = 1.6,
			BloomIntensity = 0.4,
			SunRays = 0.1,
			Tint = hex("FFEBD6"),
			Stars = 0,
		}),
		-- Crépuscule : soleil sous l'horizon, dernières lueurs orange, les lumières s'allument.
		key({
			At = 18.8,
			Name = "Crépuscule",
			Sun = 18.2,
			Brightness = 1.2,
			Exposure = 0,
			Ambient = hex("3E4260"),
			OutdoorAmbient = hex("66709A"),
			ShiftTop = hex("FF9E5A"),
			ShiftBottom = hex("4F5E8E"),
			FogColor = hex("C99A80"),
			FogDecay = hex("3F4A78"),
			BloomThreshold = 1.4,
			BloomIntensity = 0.45,
			SunRays = 0.04,
			Tint = hex("F6EEEC"),
			Stars = 1500,
		}),
		-- Nuit tombée : bleu nuit, étoiles, fenêtres et lanternes ambre.
		key({
			At = 19.7,
			Name = "Nuit",
			Sun = 19.9,
			Brightness = 0.9,
			Exposure = 0,
			Ambient = hex("262E4E"),
			OutdoorAmbient = hex("46528A"),
			ShiftTop = hex("9FB4E8"),
			ShiftBottom = hex("2A3A66"),
			FogColor = hex("1B2A4E"),
			FogDecay = hex("2A3A66"),
			BloomThreshold = 1.2,
			BloomIntensity = 0.5,
			SunRays = 0,
			Tint = hex("E8EEFF"),
			Stars = 5000,
		}),
	}),
	JumpHours = 0.5, -- l'écoulement normal fait au plus 0,04 h par seconde (nuit) : 0,5 h = un saut
	TransitionSeconds = 4, -- comme l'ancien fondu de la nuit (DayCycleController, 2026-12-08)
	Schedule = table.freeze({
		OnFrom = 18.2, -- ≈ 70 s avant la nuit du jeu (19 h) : allumage étalé sur ≈ 1 min
		OnTo = 19.3,
		OffFrom = 6.4, -- ≈ 15 s avant l'aube du jeu (7 h), jusqu'à ≈ 30 s après
		OffTo = 7.4,
		GroupJitter = 0.04,
		CatchUpSeconds = 8,
	}),
	Glow = table.freeze({
		WarmColor = hex("FFB65C"),
		LanternColor = hex("FFC27A"),
		WindowDayMix = 0.3,
		BulbDayMix = 0.55,
		LampDarkColor = Color3.fromRGB(60, 55, 50),
	}),
	Budget = table.freeze({
		MaxLightsPerValley = 24,
		LampCutStuds = 300,
		CheckSeconds = 1,
	}),
	Full = table.freeze({
		UpdateSeconds = 0.1,
		GlowSeconds = 0.25,
		PointLights = true,
		PostEffects = true,
		StarFactor = 1,
	}),
	Low = table.freeze({
		UpdateSeconds = 1,
		GlowSeconds = 1,
		PointLights = false,
		PostEffects = false,
		StarFactor = 0.5,
	}),
})

-- Cohérence au chargement (comme les autres Config) : étapes croissantes dans [0, 24[, fenêtres d'allumage valides.
do
	local previous = -1
	for index, frame in DayLighting.Keyframes do
		assert(frame.At > previous and frame.At < 24, `DayLighting.Keyframes[{index}].At hors ordre ou hors bornes`)
		assert(frame.Sun >= 0 and frame.Sun < 24, `DayLighting.Keyframes[{index}].Sun hors bornes`)
		previous = frame.At
	end
	assert(#DayLighting.Keyframes >= 2, "DayLighting : au moins 2 étapes")
	local s = DayLighting.Schedule
	assert(s.OnFrom < s.OnTo and s.OffFrom < s.OffTo, "DayLighting.Schedule : fenêtres d'allumage inversées")
end

return DayLighting
