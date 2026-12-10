--!strict
-- ImageGrade (Config) : filtres d'image à essayer au test PS5 (DEC-104 : un rendu un peu plus net, plus contrasté et légèrement plus sombre, « comme dans les bons jeux Roblox »), posés PAR-DESSUS l'éclairage jour / nuit, et profondeur de champ des cinématiques. Propriétaire : lead-luau-developer.
-- Affichage seulement (aucun effet de jeu). Règles pures : Utilities/ImageGradeRules (tests/unit/ImageGrade.spec) ;
-- appliqué par Controllers/ImageGradeController (ColorCorrection propre, Bloom.Size, profondeur de champ),
-- LightingController (exposition, Bloom, SunRays, Decay de l'Atmosphere, 10 fois par seconde comme avant) et
-- DistantViewController (Density, Haze, Glare de l'Atmosphere, à chaque changement seulement).
-- Coût PS5 : aucun travail en plus par image ; un seul ColorCorrectionEffect en plus (éteint pour « Actuel ») ;
-- profondeur de champ allumée seulement pendant une cinématique.
-- Roblox n'a pas de filtre de netteté : « plus net » = moins de voile (Haze, Glare), un halo de Bloom plus court et
-- plus de contraste.
-- VALEURS DE DÉPART, À CHOISIR EN JEU par le créateur (menu admin, R1 / touche 5).

export type Preset = {
	Name: string, -- identifiant (attribut Lighting « MET_ImageGrade »)
	Label: string, -- texte du menu admin
	Exposure: number, -- ajouté à Lighting.ExposureCompensation de l'éclairage (négatif = plus sombre)
	BloomIntensityScale: number, -- × intensité du Bloom de l'éclairage
	BloomThresholdAdd: number, -- + seuil du Bloom (moins de halo)
	BloomSize: number?, -- BloomEffect.Size ; nil = celle de la place
	SunRaysScale: number, -- × intensité des rayons du soleil
	DecayDarken: number, -- 0..1 : Decay de l'Atmosphere mélangé vers le noir (ombres du lointain plus denses)
	DensityScale: number, -- × Atmosphere.Density du profil de DistantViewController
	HazeScale: number, -- × Atmosphere.Haze
	GlareScale: number, -- × Atmosphere.Glare
	Contrast: number, -- ColorCorrectionEffect « MET_ImageGrade »
	Saturation: number,
	Brightness: number,
}

-- Mise au point PAR IMAGE (Play du Studio Director, 2026-12-10 : tout l'écran flou sur les plans larges de
-- l'ouverture, la mise au point fixe à 28 ± 22 studs floutait tout ce qui était plus loin) : client/Cinematic/
-- SequencePlayer met au point sur le point regardé par la caméra (ImageGradeRules.CinematicFocus) ; sujet net, flou
-- LÉGER derrière lui seulement ; aucun flou sur un plan large (point regardé au-delà de WideFrom studs).
export type DepthOfField = {
	FarIntensity: number, -- flou de l'arrière-plan (plan serré)
	NearIntensity: number, -- flou du premier plan (plan serré)
	FocusDistance: number, -- studs : valeur posée avant la 1re image d'une cinématique
	InFocusRadius: number, -- studs : idem
	RadiusShare: number, -- zone nette = distance du sujet × RadiusShare (au moins MinRadius)
	MinRadius: number, -- studs
	WideFrom: number, -- studs : sujet au-delà -> plan large, aucun flou
	WideFade: number, -- studs : le flou s'efface sur cette distance avant WideFrom (pas de saut pendant un mouvement)
}

export type ImageGradeConfig = {
	Presets: { Preset },
	Default: number, -- index dans Presets : 1 = « Actuel » tant que le créateur n'a pas choisi
	AttributeName: string,
	DepthOfField: DepthOfField,
}

local ImageGrade: ImageGradeConfig = {
	Presets = {
		{
			-- Rendu actuel, inchangé (filtre éteint).
			Name = "Actuel",
			Label = "Actuel",
			Exposure = 0,
			BloomIntensityScale = 1,
			BloomThresholdAdd = 0,
			BloomSize = nil,
			SunRaysScale = 1,
			DecayDarken = 0,
			DensityScale = 1,
			HazeScale = 1,
			GlareScale = 1,
			Contrast = 0,
			Saturation = 0,
			Brightness = 0,
		},
		{
			-- A : net et propre (moins de voile, contraste léger, à peine plus sombre).
			Name = "Net",
			Label = "A · Net",
			Exposure = -0.1,
			BloomIntensityScale = 0.8,
			BloomThresholdAdd = 0.1,
			BloomSize = 18,
			SunRaysScale = 0.9,
			DecayDarken = 0.08,
			DensityScale = 0.85,
			HazeScale = 0.6,
			GlareScale = 0.7,
			Contrast = 0.08,
			Saturation = 0.04,
			Brightness = -0.01,
		},
		{
			-- B : contrasté (demande du créateur au plus près : plus net, plus contrasté, plus sombre).
			Name = "Contraste",
			Label = "B · Contrasté",
			Exposure = -0.2,
			BloomIntensityScale = 0.7,
			BloomThresholdAdd = 0.15,
			BloomSize = 16,
			SunRaysScale = 1,
			DecayDarken = 0.15,
			DensityScale = 0.8,
			HazeScale = 0.5,
			GlareScale = 0.6,
			Contrast = 0.15,
			Saturation = 0.08,
			Brightness = -0.03,
		},
		{
			-- C : cinéma (plus sombre et plus dense, couleurs riches, lueurs du soir un peu plus présentes).
			Name = "Cinema",
			Label = "C · Cinéma",
			Exposure = -0.3,
			BloomIntensityScale = 1.1,
			BloomThresholdAdd = 0.05,
			BloomSize = 22,
			SunRaysScale = 1.2,
			DecayDarken = 0.25,
			DensityScale = 1,
			HazeScale = 0.75,
			GlareScale = 0.9,
			Contrast = 0.2,
			Saturation = 0.12,
			Brightness = -0.04,
		},
	},
	Default = 1,
	AttributeName = "MET_ImageGrade",
	DepthOfField = {
		FarIntensity = 0.12, -- était 0,35 (tout l'arrière-plan noyé)
		NearIntensity = 0.06, -- était 0,2
		FocusDistance = 28,
		InFocusRadius = 22,
		RadiusShare = 0.6,
		MinRadius = 12,
		WideFrom = 70,
		WideFade = 25,
	},
}

assert(#ImageGrade.Presets >= 1, "[Config.ImageGrade] au moins un réglage")
assert(ImageGrade.Default >= 1 and ImageGrade.Default <= #ImageGrade.Presets, "[Config.ImageGrade] Default borné")
for _, preset in ImageGrade.Presets do
	assert(preset.DecayDarken >= 0 and preset.DecayDarken <= 1, "[Config.ImageGrade] DecayDarken 0..1")
	assert(math.abs(preset.Exposure) <= 1, "[Config.ImageGrade] exposition bornée")
	table.freeze(preset)
end
table.freeze(ImageGrade.Presets)
do
	local dof = ImageGrade.DepthOfField
	assert(dof.RadiusShare > 0 and dof.MinRadius > 0, "[Config.ImageGrade] zone nette positive")
	assert(dof.WideFade > 0 and dof.WideFade < dof.WideFrom, "[Config.ImageGrade] WideFade < WideFrom")
end
table.freeze(ImageGrade.DepthOfField)
table.freeze(ImageGrade)

return ImageGrade
