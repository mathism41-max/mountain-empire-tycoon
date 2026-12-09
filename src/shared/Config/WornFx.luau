--!strict
-- WornFx : rendu des auras et des impacts de boule de neige du catalogue v7 (COFFRES_V7 §2 et §4), échelle de prestige DEC-097, budget PS5 et mobile (Art Bible §55.3). Propriétaire : lead-luau-developer (valeurs visuelles : art-blender-artist).
--
-- Échelle de prestige (DEC-097 points 1, 5 et 8) :
-- - Rare (Givre) : anneau au sol et lueur, FIXES, aucune particule.
-- - Épique (Tourbillon de flocons, Braise de chalet) : deux anneaux, lueur plus forte, couronne de cristaux, FIXES ;
--   aucune particule (le mouvement commence à Légendaire).
-- - Légendaire (Étoile polaire) : + mouvement (anneau qui tourne, étoile au-dessus de la tête) + scintillement léger.
-- - Mythique (Blizzard) : + flocons en tourbillon et éclats de glace, lueur la plus forte.
-- Budget : au plus MaxAuras auras dessinées (les plus proches de la caméra, à moins de DrawStuds) ; particules à moins de
-- ParticleStuds, en qualité graphique >= MinQualityParticles (ou « automatique ») ; « réduire les mouvements » : plus
-- de rotation ni de particules (anneaux et lueur gardés).
-- Impacts : 2 s au plus (ImpactSeconds), purement visuels, jamais sur l'argent ni la partie.
-- Planche de référence des auras (194, `references_canva/`) : introuvable dans le dépôt le 2026-12-09 ; valeurs
-- provisoires à rapprocher de la planche par l'Art (couleurs, tailles).

export type AuraSpec = {
	rarity: string,
	color: Color3,
	accent: Color3,
	rings: number, -- 1 (Rare) ou 2 (dès Épique)
	ringRadius: number, -- studs
	light: number, -- luminosité de la PointLight (0 : aucune)
	lightRange: number,
	crown: number, -- cristaux fixes autour du corps (0 : aucun)
	spin: number, -- tours / s de l'anneau extérieur (0 : fixe ; dès Légendaire)
	star: boolean, -- étoile au-dessus de la tête (Étoile polaire)
	particles: number, -- particules / s (0 : aucune ; dès Légendaire)
	particleKind: string, -- "Sparkle" | "Snow" | "Ember"
}

export type ImpactSpec = {
	rarity: string,
	kind: string, -- "IceStatue" | "Avalanche"
	seconds: number, -- <= ImpactSeconds
	color: Color3,
}

export type WornFxConfig = {
	MaxAuras: number,
	DrawStuds: number,
	ParticleStuds: number,
	MinQualityParticles: number,
	ImpactSeconds: number,
	MaxImpacts: number,
	SparkleTexture: string,
	Auras: { [string]: AuraSpec },
	Impacts: { [string]: ImpactSpec },
}

local WornFx: WornFxConfig = {
	MaxAuras = 8,
	DrawStuds = 160,
	ParticleStuds = 80,
	MinQualityParticles = 4,
	ImpactSeconds = 2,
	MaxImpacts = 6,
	SparkleTexture = "rbxasset://textures/particles/sparkles_main.dds",
	Auras = table.freeze({
		AuraFrost = table.freeze({
			rarity = "Rare",
			color = Color3.fromRGB(190, 226, 255),
			accent = Color3.fromRGB(235, 246, 255),
			rings = 1,
			ringRadius = 2.6,
			light = 0.6,
			lightRange = 7,
			crown = 0,
			spin = 0,
			star = false,
			particles = 0,
			particleKind = "Sparkle",
		}),
		AuraFlurry = table.freeze({
			rarity = "Epic",
			color = Color3.fromRGB(214, 236, 255),
			accent = Color3.fromRGB(255, 255, 255),
			rings = 2,
			ringRadius = 3,
			light = 0.9,
			lightRange = 9,
			crown = 6,
			spin = 0,
			star = false,
			particles = 0,
			particleKind = "Snow",
		}),
		AuraHearth = table.freeze({
			rarity = "Epic",
			color = Color3.fromRGB(255, 170, 92),
			accent = Color3.fromRGB(255, 214, 150),
			rings = 2,
			ringRadius = 3,
			light = 1,
			lightRange = 9,
			crown = 6,
			spin = 0,
			star = false,
			particles = 0,
			particleKind = "Ember",
		}),
		AuraPolarStar = table.freeze({
			rarity = "Legendary",
			color = Color3.fromRGB(255, 226, 140),
			accent = Color3.fromRGB(200, 232, 255),
			rings = 2,
			ringRadius = 3.3,
			light = 1.3,
			lightRange = 11,
			crown = 8,
			spin = 0.12,
			star = true,
			particles = 3,
			particleKind = "Sparkle",
		}),
		AuraBlizzard = table.freeze({
			rarity = "Mythic",
			color = Color3.fromRGB(160, 214, 255),
			accent = Color3.fromRGB(240, 250, 255),
			rings = 2,
			ringRadius = 3.6,
			light = 1.7,
			lightRange = 13,
			crown = 10,
			spin = 0.3,
			star = false,
			particles = 14,
			particleKind = "Snow",
		}),
	}),
	Impacts = table.freeze({
		ImpactAvalanche = table.freeze({
			rarity = "Legendary",
			kind = "Avalanche",
			seconds = 1.8,
			color = Color3.fromRGB(246, 249, 252),
		}),
		ImpactIceStatue = table.freeze({
			rarity = "Mythic",
			kind = "IceStatue",
			seconds = 2,
			color = Color3.fromRGB(170, 220, 255),
		}),
	}),
}

for id, spec in WornFx.Auras do
	assert(spec.rings >= 1 and spec.rings <= 2, `[Config.WornFx] anneaux : {id}`)
	-- DEC-097 point 5 et 8 : ni mouvement ni particule sous Légendaire.
	if spec.rarity == "Rare" or spec.rarity == "Epic" then
		assert(
			spec.spin == 0 and spec.particles == 0 and not spec.star,
			`[Config.WornFx] mouvement sous Légendaire : {id}`
		)
	end
	assert(spec.particles <= 20, `[Config.WornFx] budget de particules : {id}`)
end
for id, spec in WornFx.Impacts do
	assert(spec.seconds > 0 and spec.seconds <= WornFx.ImpactSeconds, `[Config.WornFx] durée d'impact : {id}`)
end

return table.freeze(WornFx)
