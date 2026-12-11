--!strict
-- RarityFx (Config) : échelle d'effets visuels par rareté des objets portés (DEC-149) : éclat, lueur qui pulse, étincelles, braises et traînée, aurore Divine ; images de particules et budgets PS5 / mobile. Propriétaire : lead-luau-developer (valeurs visuelles : art-blender-artist).
--
-- Échelle (DEC-149, créateur, 2026-12-11 ; remplace « aucune particule de Commun à Épique » de l'Art Bible §47.3) :
-- - Rare       : léger éclat (une étincelle de givre de temps en temps aux pointes).
-- - Épique     : lueur qui pulse (couleur des pièces d'accent + petite lumière) + l'éclat.
-- - Légendaire : étincelles dorées (scintillement Glint, Art Bible §55.3) + lueur dorée qui pulse.
-- - Mythique   : braises qui montent + traînée rouge derrière l'objet en mouvement + lueur de braise.
-- - Divin      : couleur qui change et bouge sans arrêt (pièces `_Aurora`), aurore qui coule sur l'objet (ruban à
--                texture qui défile, teinte animée, lueur), poussière de cristal, traînée d'aurore.
-- Commun et Limitée : rien ici (Limitée : caméléon de l'interface, effet à définir).
--
-- Budget (Art Bible §55.3, DEC-149) : MaxAlivePerObject particules vivantes au plus par objet (taux réduits si besoin,
-- Utilities/RarityFxRules.BudgetFactor) ; particules à moins de ParticleStuds de la caméra, pour les MaxParticleObjects
-- objets les plus proches seulement ; animations (pulsation, teinte, défilement) à moins de AnimateStuds ; tout effet
-- ajouté retiré au-delà de DrawStuds. Effets réduits (Paramètres, qualité basse) : particules × ReducedFactor ; effets
-- coupés : aucune particule ni lumière. « Réduire les mouvements » : aucune particule, couleur figée, aurore immobile,
-- lueur fixe ; la traînée (suit le joueur, aucun mouvement propre) reste.
-- Purement visuel : aucun argent, aucune capacité.

export type Particle = {
	slot: "Tip" | "Heel", -- repères de l'objet qui l'émettent (pointes / talons ; un seul repère pour un compagnon)
	texture: string, -- clé de Textures
	colors: { Color3 }, -- 1 à 7 couleurs réparties sur la vie de la particule
	rate: number, -- particules / s PAR repère (avant budget)
	lifeMin: number,
	lifeMax: number,
	sizeMin: number,
	sizeMax: number,
	speedMin: number,
	speedMax: number,
	accelY: number, -- studs/s² (braises : vers le haut)
	lightEmission: number,
	rotSpeed: number, -- degrés/s (± au hasard)
	spread: number, -- degrés
}

export type Pulse = {
	color: Color3, -- couleur de lueur vers laquelle tendent les pièces d'accent
	mix: number, -- 0..1 : part de la couleur de lueur au sommet de la pulsation
	period: number, -- s
	light: number, -- luminosité max de la PointLight (0 : aucune)
	range: number, -- studs
}

export type TrailSpec = {
	colors: { Color3 },
	lifetime: number, -- s
	width: number, -- studs (écart des deux repères)
	lightEmission: number,
	transparency: number, -- au départ (1 à la fin)
}

export type AuroraSpec = {
	period: number, -- s : un tour des 7 couleurs
	beamWidth: number, -- studs
	textureSpeed: number, -- défilement de la texture (Beam.TextureSpeed)
	textureLength: number, -- studs
	lightEmission: number,
	transparency: number,
}

export type Tier = {
	particles: { Particle },
	pulse: Pulse?,
	trail: TrailSpec?,
	aurora: AuroraSpec?,
}

export type RarityFxConfig = {
	Textures: { [string]: string },
	AuroraColors: { Color3 },
	ParticleStuds: number,
	AnimateStuds: number,
	DrawStuds: number,
	MaxParticleObjects: number,
	MaxAlivePerObject: number,
	ReducedFactor: number,
	UpdateHz: number,
	Tiers: { [string]: Tier },
}

local hex = Color3.fromHex

-- Images envoyées le 2026-12-11 (fiche docs/reports/import-heritage-steve-2026-12-11.md, « Résultat de l'import »).
local TEXTURES = table.freeze({
	FrostSparkle = "rbxassetid://75941510255542",
	FireworkSpark = "rbxassetid://74966291248093",
	CrystalShard = "rbxassetid://105441913310308",
	PowderTrail = "rbxassetid://124378623309467",
})

-- Les 7 clés de l'aurore (Art Bible §47.2) : or, pêche, rose, lilas, bleu glacier, vert d'eau, or.
local AURORA: { Color3 } = table.freeze({
	hex("F0C85A"),
	hex("F6C3A0"),
	hex("EFB3C8"),
	hex("CDB8EE"),
	hex("A9D3F2"),
	hex("B5E8CF"),
	hex("F0C85A"),
})

local function particle(spec: Particle): Particle
	return table.freeze(spec)
end

local RarityFx: RarityFxConfig = {
	Textures = TEXTURES,
	AuroraColors = AURORA,
	ParticleStuds = 80,
	AnimateStuds = 120,
	DrawStuds = 160,
	MaxParticleObjects = 6, -- Art Bible §55.3 : 6 émetteurs Glint actifs au plus dans la vue
	MaxAlivePerObject = 20, -- Art Bible §55.3
	ReducedFactor = 0.5,
	UpdateHz = 15,
	Tiers = table.freeze({
		Rare = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("E4F0FF"), hex("8FB6F0") },
					rate = 0.5,
					lifeMin = 0.4,
					lifeMax = 0.7,
					sizeMin = 0.12,
					sizeMax = 0.26,
					speedMin = 0,
					speedMax = 0.2,
					accelY = 0,
					lightEmission = 0.8,
					rotSpeed = 0,
					spread = 180,
				}),
			}),
		}),
		Epic = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("F2E6FF"), hex("B98AE6") },
					rate = 0.6,
					lifeMin = 0.4,
					lifeMax = 0.8,
					sizeMin = 0.14,
					sizeMax = 0.28,
					speedMin = 0,
					speedMax = 0.25,
					accelY = 0,
					lightEmission = 0.85,
					rotSpeed = 0,
					spread = 180,
				}),
			}),
			pulse = table.freeze({ color = hex("C79BFF"), mix = 0.45, period = 2.4, light = 0.8, range = 6 }),
		}),
		Legendary = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("FFE9B0"), hex("FFD27A") },
					rate = 1.5, -- Art Bible §55.3 (Glint)
					lifeMin = 0.6,
					lifeMax = 1.0,
					sizeMin = 0.12,
					sizeMax = 0.3,
					speedMin = 0.3,
					speedMax = 1,
					accelY = 0.4,
					lightEmission = 0.8,
					rotSpeed = 30,
					spread = 60,
				}),
			}),
			pulse = table.freeze({ color = hex("FFD27A"), mix = 0.5, period = 2.0, light = 1.0, range = 7 }),
		}),
		Mythic = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Heel",
					texture = "FireworkSpark",
					colors = { hex("FF7A5C"), hex("E8343F") },
					rate = 3, -- fiche HS-1 : 10 vivantes au plus par ski
					lifeMin = 0.8,
					lifeMax = 1.3,
					sizeMin = 0.08,
					sizeMax = 0.2,
					speedMin = 0.5,
					speedMax = 1.5,
					accelY = 2,
					lightEmission = 0.8,
					rotSpeed = 0,
					spread = 35,
				}),
			}),
			pulse = table.freeze({ color = hex("FF5A3C"), mix = 0.5, period = 1.6, light = 1.1, range = 7 }),
			trail = table.freeze({
				colors = { hex("FF7A5C"), hex("E8343F") },
				lifetime = 0.35,
				width = 0.16,
				lightEmission = 0.6,
				transparency = 0.35,
			}),
		}),
		Divine = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Heel",
					texture = "CrystalShard",
					colors = AURORA,
					rate = 2, -- fiche HS-1 : 16 vivantes au plus par objet
					lifeMin = 0.8,
					lifeMax = 1.4,
					sizeMin = 0.12,
					sizeMax = 0.25,
					speedMin = 0.3,
					speedMax = 1.2,
					accelY = 0.6,
					lightEmission = 0.7,
					rotSpeed = 40,
					spread = 50,
				}),
				particle({
					slot = "Tip",
					texture = "CrystalShard",
					colors = AURORA,
					rate = 1,
					lifeMin = 0.6,
					lifeMax = 1.0,
					sizeMin = 0.1,
					sizeMax = 0.22,
					speedMin = 0,
					speedMax = 0.4,
					accelY = 0,
					lightEmission = 0.9,
					rotSpeed = 40,
					spread = 180,
				}),
			}),
			pulse = table.freeze({ color = hex("FFF3D0"), mix = 0.35, period = 3, light = 1.2, range = 8 }),
			trail = table.freeze({
				colors = AURORA,
				lifetime = 0.5,
				width = 0.18,
				lightEmission = 0.7,
				transparency = 0.3,
			}),
			aurora = table.freeze({
				period = 8,
				beamWidth = 0.22,
				textureSpeed = 0.6,
				textureLength = 1.6,
				lightEmission = 0.9,
				transparency = 0.2,
			}),
		}),
	}),
}

for id, tier in RarityFx.Tiers do
	for _, p in tier.particles do
		assert(RarityFx.Textures[p.texture] ~= nil, `[Config.RarityFx] image inconnue {p.texture} ({id})`)
		assert(#p.colors >= 1 and #p.colors <= 7, `[Config.RarityFx] couleurs ({id})`)
		assert(p.lifeMin > 0 and p.lifeMin <= p.lifeMax, `[Config.RarityFx] durée ({id})`)
		assert(p.rate > 0 and p.rate <= 10, `[Config.RarityFx] taux ({id})`)
	end
	if tier.pulse then
		assert(tier.pulse.period > 0 and tier.pulse.mix >= 0 and tier.pulse.mix <= 1, `[Config.RarityFx] lueur ({id})`)
	end
end
assert(RarityFx.ParticleStuds <= RarityFx.AnimateStuds, "[Config.RarityFx] portées")
assert(RarityFx.AnimateStuds <= RarityFx.DrawStuds, "[Config.RarityFx] portées")
assert(#RarityFx.AuroraColors >= 2, "[Config.RarityFx] aurore")

return table.freeze(RarityFx)
