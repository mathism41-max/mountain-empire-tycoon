--!strict
-- RarityFx (Config) : échelle d'effets visuels par rareté des objets portés ou utilisés (DEC-149, style DEC-150) : liseré lumineux, éclats, lueur qui pulse, étincelles en étoile, flammes, braises et fumée, aurore Divine ; images et budgets PS5 / mobile. Propriétaire : lead-luau-developer (valeurs visuelles : art-blender-artist).
--
-- Échelle (DEC-149, créateur, 2026-12-11 ; remplace « aucune particule de Commun à Épique » de l'Art Bible §47.3) et
-- style des planches de référence (DEC-150, docs/reports/raretes-reference-2026-12-11/ : objets PORTÉS ou utilisés
-- seulement, jamais les bâtiments) :
-- - Rare       : liseré bleu glacier sur les arêtes (Highlight), quelques éclats bleus.
-- - Épique     : teinte violette légère, arêtes en néon violet, bulles de lumière violettes ; le tout PULSE.
-- - Légendaire : teinte dorée, arêtes d'or, étincelles dorées en étoile, poussière d'or ; lueur dorée qui pulse.
-- - Mythique   : bois brûlé (voile sombre) aux arêtes de lave orange qui pulsent, petites flammes, braises qui
--                montent, fumée grise ; traînée de braise derrière l'objet en mouvement.
-- - Divin      : ivoire nacré dont la couleur change sans arrêt (ivoire -> rose violacé -> vert d'eau), arêtes
--                lumineuses, rubans d'aurore (vert d'eau, violet, rose) enroulés en spirale qui défilent, étoiles,
--                poussière de cristal, traînée d'aurore.
-- Commun et Limitée : rien ici (Limitée : caméléon de l'interface, effet à définir).
--
-- Budget (Art Bible §55.3, DEC-149) : MaxAlivePerObject particules vivantes au plus par objet (taux réduits si besoin,
-- Utilities/RarityFxRules.Alive) ; particules à moins de ParticleStuds de la caméra, pour les MaxParticleObjects
-- objets les plus proches seulement ; liseré (Highlight : le moteur n'en affiche que 31 à la fois) pour les
-- MaxHighlights objets les plus proches à moins de DrawStuds ; animations (pulsation, teinte, défilement) à moins de
-- AnimateStuds ; rubans, traînées et lumière retirés au-delà de DrawStuds. Effets réduits (Paramètres, qualité
-- basse) : particules × ReducedFactor ; effets coupés : ni particule, ni lumière, ni liseré. « Réduire les
-- mouvements » : aucune particule, couleur figée, rubans immobiles, liseré fixe ; la traînée (suit le joueur, aucun
-- mouvement propre) reste.
-- Images : 4 envoyées le 2026-12-11 (fiche docs/reports/import-heritage-steve-2026-12-11.md), 6 de rareté (fiche
-- docs/reports/import-textures-rarete-2026-12-11.md) et 2 textures du moteur
-- (rbxasset://, aucun contenu importé ni copié).
-- Purement visuel : aucun argent, aucune capacité.

export type Particle = {
	slot: "Tip" | "Heel", -- repères de l'objet qui l'émettent (pointes / talons ; compagnon : tête / corps)
	texture: string, -- clé de Textures
	colors: { Color3 }, -- 1 à 7 couleurs réparties sur la vie de la particule
	rate: number, -- particules / s PAR repère (avant budget)
	lifeMin: number,
	lifeMax: number,
	sizeMin: number,
	sizeMax: number,
	sizeEnd: number, -- taille en fin de vie (× taille de départ) : < 1 éclat qui s'éteint, > 1 fumée qui gonfle
	transparency: number, -- au départ (1 en fin de vie)
	speedMin: number,
	speedMax: number,
	accelY: number, -- studs/s² (flammes, braises : vers le haut)
	lightEmission: number,
	rotSpeed: number, -- degrés/s (± au hasard)
	spread: number, -- degrés
}

-- Liseré lumineux des arêtes et voile de couleur sur tout l'objet (Highlight, DepthMode Occluded).
export type Outline = {
	color: Color3, -- arêtes
	fill: Color3, -- voile (teinte de l'objet)
	outlineTransparency: number,
	fillTransparency: number,
	cycle: boolean, -- Divin : arêtes et voile parcourent AuroraColors
}

export type Pulse = {
	color: Color3, -- couleur de lueur vers laquelle tendent les pièces d'accent
	mix: number, -- 0..1 : part de la couleur de lueur au sommet de la pulsation
	period: number, -- s
	depth: number, -- 0..1 : amplitude de la pulsation du liseré et du voile (transparences)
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

-- Rubans d'aurore enroulés : deux Beams par paire de repères, courbés en S opposés (spirale), texture qui défile.
export type AuroraSpec = {
	period: number, -- s : un tour des couleurs de l'objet (AuroraColors)
	curve: number, -- studs : bombé des rubans (CurveSize, le long de l'axe X des repères = vers le haut)
	beamWidth: number, -- studs
	textureSpeed: number, -- défilement de la texture (Beam.TextureSpeed)
	textureLength: number, -- studs
	lightEmission: number,
	transparency: number,
}

export type Tier = {
	particles: { Particle },
	outline: Outline?,
	pulse: Pulse?,
	trail: TrailSpec?,
	aurora: AuroraSpec?,
}

export type RarityFxConfig = {
	Textures: { [string]: string },
	AuroraColors: { Color3 }, -- couleur de l'objet Divin (cycle)
	RibbonColors: { Color3 }, -- rubans d'aurore
	ParticleStuds: number,
	AnimateStuds: number,
	DrawStuds: number,
	MaxParticleObjects: number,
	MaxHighlights: number,
	MaxAlivePerObject: number,
	ReducedFactor: number,
	UpdateHz: number,
	Tiers: { [string]: Tier },
}

local hex = Color3.fromHex

local TEXTURES = table.freeze({
	FrostSparkle = "rbxassetid://75941510255542", -- étoile de givre (éclats, étincelles en étoile)
	FireworkSpark = "rbxassetid://74966291248093", -- braise
	CrystalShard = "rbxassetid://105441913310308", -- éclat de cristal
	PowderTrail = "rbxassetid://124378623309467", -- ruban granuleux (rubans d'aurore, traînée de poudreuse)
	Orb = "rbxasset://textures/particles/smoke_main.dds", -- moteur : tache douce (bulles de lumière)
	Smoke = "rbxasset://textures/particles/smoke_main.dds", -- moteur : fumée
	Flame = "rbxasset://textures/particles/fire_main.dds", -- moteur : flamme
	-- Textures de rareté (envoyées le 2026-12-11, 65 Approved ; fiche docs/reports/import-textures-rarete-2026-12-11.md
	-- §3 : réglages conseillés).
	LavaCracks = "rbxassetid://73818109559908", -- Mythique : fissures de lave (traînée, déjà colorée)
	VioletWisp = "rbxassetid://82363741213127", -- Épique : volute de lumière (particule, blanche)
	WispRibbon = "rbxassetid://77516450318326", -- Épique : rubans de volutes (Beam, à brancher)
	FrostLace = "rbxassetid://78214300141323", -- Rare : filet de givre (Beam, à brancher)
	CompanionHalo = "rbxassetid://80242433171199", -- compagnons : halo doux (à brancher)
	GoldTrail = "rbxassetid://115280210182114", -- A5 VIP : traînée dorée (à brancher)
})

-- Couleur de l'objet Divin (planche divin-gros-plan) : ivoire, or pâle, rose violacé, lilas, vert d'eau, ivoire.
local AURORA: { Color3 } = table.freeze({
	hex("FFF6E6"),
	hex("F3E2B0"),
	hex("E9B6DC"),
	hex("CDB8EE"),
	hex("A8E8D4"),
	hex("FFF6E6"),
})

-- Rubans d'aurore (planches) : vert d'eau, violet, rose (dernière = première : la suite boucle).
local RIBBON: { Color3 } = table.freeze({
	hex("7FF0C8"),
	hex("B58CFF"),
	hex("FF9ED8"),
	hex("7FF0C8"),
})

local function particle(spec: Particle): Particle
	return table.freeze(spec)
end

local RarityFx: RarityFxConfig = {
	Textures = TEXTURES,
	AuroraColors = AURORA,
	RibbonColors = RIBBON,
	ParticleStuds = 80,
	AnimateStuds = 120,
	DrawStuds = 160,
	MaxParticleObjects = 6, -- Art Bible §55.3 : 6 émetteurs Glint actifs au plus dans la vue
	MaxHighlights = 8, -- le moteur n'affiche que 31 Highlight à la fois (construction, cinématiques en gardent)
	MaxAlivePerObject = 20, -- Art Bible §55.3
	ReducedFactor = 0.5,
	UpdateHz = 15,
	Tiers = table.freeze({
		Rare = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("E4F4FF"), hex("7FC4FF") },
					rate = 0.7,
					lifeMin = 0.4,
					lifeMax = 0.7,
					sizeMin = 0.14,
					sizeMax = 0.28,
					sizeEnd = 0.3,
					transparency = 0.05,
					speedMin = 0,
					speedMax = 0.3,
					accelY = 0,
					lightEmission = 1,
					rotSpeed = 0,
					spread = 180,
				}),
			}),
			outline = table.freeze({
				color = hex("8FD3FF"),
				fill = hex("CFEAFF"),
				outlineTransparency = 0.1,
				fillTransparency = 1,
				cycle = false,
			}),
		}),
		Epic = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Heel",
					texture = "VioletWisp", -- 2026-12-11 : volute (fiche des textures de rareté §3), remplace « Orb »
					colors = { hex("E6C8FF"), hex("B07CFF") },
					rate = 1.2, -- taux et vies d'avant gardés (budget et échelle croissante inchangés)
					lifeMin = 1.0,
					lifeMax = 1.6,
					sizeMin = 0.3,
					sizeMax = 0.4,
					sizeEnd = 2,
					transparency = 0.2,
					speedMin = 0.2,
					speedMax = 0.5,
					accelY = 0.4,
					lightEmission = 0.9,
					rotSpeed = 25,
					spread = 70,
				}),
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("F2E6FF"), hex("B98AE6") },
					rate = 0.6,
					lifeMin = 0.4,
					lifeMax = 0.8,
					sizeMin = 0.14,
					sizeMax = 0.28,
					sizeEnd = 0.3,
					transparency = 0.05,
					speedMin = 0,
					speedMax = 0.25,
					accelY = 0,
					lightEmission = 1,
					rotSpeed = 0,
					spread = 180,
				}),
			}),
			outline = table.freeze({
				color = hex("C77DFF"),
				fill = hex("B48CFF"),
				outlineTransparency = 0,
				fillTransparency = 0.82,
				cycle = false,
			}),
			pulse = table.freeze({
				color = hex("C79BFF"),
				mix = 0.45,
				period = 2.4,
				depth = 0.5,
				light = 0.8,
				range = 6,
			}),
		}),
		Legendary = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("FFF4D0"), hex("FFD27A") },
					rate = 1.5, -- Art Bible §55.3 (Glint)
					lifeMin = 0.6,
					lifeMax = 1.0,
					sizeMin = 0.16,
					sizeMax = 0.36,
					sizeEnd = 0.3,
					transparency = 0,
					speedMin = 0.2,
					speedMax = 0.8,
					accelY = 0.3,
					lightEmission = 1,
					rotSpeed = 20,
					spread = 90,
				}),
				particle({
					slot = "Heel",
					texture = "FrostSparkle",
					colors = { hex("FFE9B0"), hex("E2B03C") },
					rate = 2,
					lifeMin = 0.5,
					lifeMax = 0.9,
					sizeMin = 0.05,
					sizeMax = 0.12,
					sizeEnd = 0.5,
					transparency = 0.1,
					speedMin = 0.3,
					speedMax = 1,
					accelY = 0.6,
					lightEmission = 0.9,
					rotSpeed = 0,
					spread = 80,
				}),
			}),
			outline = table.freeze({
				color = hex("FFD86B"),
				fill = hex("E9B949"),
				outlineTransparency = 0,
				fillTransparency = 0.72,
				cycle = false,
			}),
			pulse = table.freeze({
				color = hex("FFD27A"),
				mix = 0.5,
				period = 2.0,
				depth = 0.25,
				light = 1.0,
				range = 7,
			}),
		}),
		Mythic = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Heel",
					texture = "Flame",
					colors = { hex("FFC266"), hex("FF6A2A"), hex("C8261E") },
					rate = 3,
					lifeMin = 0.35,
					lifeMax = 0.6,
					sizeMin = 0.18,
					sizeMax = 0.34,
					sizeEnd = 0.2,
					transparency = 0.2,
					speedMin = 0.4,
					speedMax = 1,
					accelY = 3,
					lightEmission = 1,
					rotSpeed = 30,
					spread = 25,
				}),
				particle({
					slot = "Heel",
					texture = "FireworkSpark",
					colors = { hex("FF9A5C"), hex("E8343F") },
					rate = 2.5,
					lifeMin = 0.8,
					lifeMax = 1.3,
					sizeMin = 0.06,
					sizeMax = 0.16,
					sizeEnd = 0.3,
					transparency = 0,
					speedMin = 0.5,
					speedMax = 1.5,
					accelY = 2,
					lightEmission = 1,
					rotSpeed = 0,
					spread = 40,
				}),
				particle({
					slot = "Tip",
					texture = "Smoke",
					colors = { hex("9A9590"), hex("6E6A66") },
					rate = 0.8,
					lifeMin = 1.2,
					lifeMax = 1.8,
					sizeMin = 0.3,
					sizeMax = 0.5,
					sizeEnd = 2.2,
					transparency = 0.6,
					speedMin = 0.3,
					speedMax = 0.7,
					accelY = 0.8,
					lightEmission = 0,
					rotSpeed = 25,
					spread = 30,
				}),
			}),
			outline = table.freeze({
				color = hex("FF7A2A"), -- lave
				fill = hex("3A1A10"), -- voile brûlé
				outlineTransparency = 0,
				fillTransparency = 0.55,
				cycle = false,
			}),
			pulse = table.freeze({
				color = hex("FF8A3C"),
				mix = 0.55,
				period = 1.6,
				depth = 0.45,
				light = 1.1,
				range = 7,
			}),
			trail = table.freeze({
				colors = { hex("FFB066"), hex("E8343F") },
				lifetime = 0.35,
				width = 0.16,
				lightEmission = 0.8,
				transparency = 0.3,
			}),
		}),
		Divine = table.freeze({
			particles = table.freeze({
				particle({
					slot = "Tip",
					texture = "FrostSparkle",
					colors = { hex("FFFFFF"), hex("FFF0C0") },
					rate = 1.2,
					lifeMin = 0.6,
					lifeMax = 1.0,
					sizeMin = 0.16,
					sizeMax = 0.36,
					sizeEnd = 0.3,
					transparency = 0,
					speedMin = 0,
					speedMax = 0.4,
					accelY = 0,
					lightEmission = 1,
					rotSpeed = 20,
					spread = 180,
				}),
				particle({
					slot = "Heel",
					texture = "CrystalShard",
					colors = AURORA,
					rate = 1.5, -- fiche HS-1 : 16 vivantes au plus par objet
					lifeMin = 0.8,
					lifeMax = 1.4,
					sizeMin = 0.1,
					sizeMax = 0.22,
					sizeEnd = 0.4,
					transparency = 0,
					speedMin = 0.3,
					speedMax = 1.2,
					accelY = 0.6,
					lightEmission = 0.9,
					rotSpeed = 40,
					spread = 50,
				}),
			}),
			outline = table.freeze({
				color = hex("FFF6E6"),
				fill = hex("FFF6E6"),
				outlineTransparency = 0,
				fillTransparency = 0.6,
				cycle = true,
			}),
			pulse = table.freeze({
				color = hex("FFF3D0"),
				mix = 0.35,
				period = 3,
				depth = 0.2,
				light = 1.2,
				range = 8,
			}),
			trail = table.freeze({
				colors = RIBBON,
				lifetime = 0.5,
				width = 0.18,
				lightEmission = 0.8,
				transparency = 0.3,
			}),
			aurora = table.freeze({
				period = 8,
				curve = 0.9,
				beamWidth = 0.28,
				textureSpeed = 0.6,
				textureLength = 1.6,
				lightEmission = 1,
				transparency = 0.25,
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
		assert(p.sizeEnd > 0 and p.transparency >= 0 and p.transparency < 1, `[Config.RarityFx] aspect ({id})`)
	end
	if tier.pulse then
		assert(tier.pulse.period > 0 and tier.pulse.mix >= 0 and tier.pulse.mix <= 1, `[Config.RarityFx] lueur ({id})`)
		assert(tier.pulse.depth >= 0 and tier.pulse.depth <= 1, `[Config.RarityFx] pulsation ({id})`)
	end
end
assert(RarityFx.ParticleStuds <= RarityFx.AnimateStuds, "[Config.RarityFx] portées")
assert(RarityFx.AnimateStuds <= RarityFx.DrawStuds, "[Config.RarityFx] portées")
assert(#RarityFx.AuroraColors >= 2 and #RarityFx.RibbonColors >= 2, "[Config.RarityFx] aurore")
assert(RarityFx.MaxHighlights >= 1 and RarityFx.MaxHighlights <= 20, "[Config.RarityFx] liserés")

return table.freeze(RarityFx)
