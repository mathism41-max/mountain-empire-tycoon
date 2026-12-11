--!strict
-- RarityRevealRules : règles PURES de la mise en scène du déblocage d'un objet de collection selon sa rareté (DEC-097, points 3, 5 et 6) : durée, temps forts, lumière, particules, son, vibration, titre, mouvement de l'objet, et leur version adoucie selon les réglages. Propriétaire : ui-ux.
-- Spécification : docs/ui/RARITY_REVEAL.md. Noms, ordre et couleurs : Config/Rarities (seule source de la liste) ; le
-- texte affiché vient de UI/Strings (Strings.Rarity), repli sur le nom de la Config. Testé par tests/unit/RarityReveal.spec.
-- Aucun service, aucune Instance, aucune donnée de jeu : le module d'affichage (UI/RarityReveal) applique le plan.
-- Le tirage est fait par le serveur AVANT l'animation (Types/Chest) : ici, on ne fait que mettre en scène le résultat.
--
-- Échelle (DEC-097) : chaque rareté est NETTEMENT au-dessus de la précédente sur chaque canal (durée, particules,
-- lumière, voile, vibration, volume) ; vrai palier entre Rare et Épique (trois choses nouvelles : faisceau, rayons,
-- éclair, montée sonore, secousse d'écran) ; le mouvement de l'objet n'apparaît qu'à partir de Légendaire (point 5) ;
-- durées ≈ 3 s Commun, 5 s Légendaire, 8 s Divine, toujours passable (point 6) ; Limited est à part, au niveau
-- Légendaire au moins, avec sa propre couleur caméléon.
--
-- API :
--   RarityRevealRules.Ids(): { string }                      -- raretés de la Config, ordre de rang
--   RarityRevealRules.Rank(id): number                       -- 1 (Commun) .. 6 (Divine) ; Limited : rang de Légendaire ; inconnu : 1
--   RarityRevealRules.Known(id): boolean
--   RarityRevealRules.Color(id): Color3                      -- couleur de la Config (repli : Commun)
--   RarityRevealRules.Name(id, strings?): string             -- « Légendaire » (Strings.Rarity.Names, sinon Config)
--   RarityRevealRules.Pips(id): string                       -- « ◆◆◆◇◇◇ » (jamais la couleur seule) ; Limited : « ◆ Limitée »
--   RarityRevealRules.Plan(id, options?): Plan               -- mise en scène, adoucie selon les réglages
--   RarityRevealRules.Phase(plan, t): Phase                  -- "Build" | "Burst" | "Reveal" | "Card"
--   RarityRevealRules.CanSkip(plan, t): boolean              -- passable dès SkipAfter (évite le double appui)
--   RarityRevealRules.Intensity(plan): number                -- score croissant avec la rareté (tests d'échelle)
-- Carte v2 (DEC-097 points 13 à 17, docs/ui/SAC_ET_REVELATION.md §2) :
--   RarityRevealRules.Plan(id, options?, extras?)             -- extras : { variant = "Frost" | "DiamondFrost", secret = true }
--   RarityRevealRules.Variant(id, variant): Variant?          -- diamant givré ramené à givré sous Légendaire
--   RarityRevealRules.ActionFor(category?, explicit?): Action? -- "Place" | "Equip" | "Bag" selon le genre de l'objet
--   RarityRevealRules.Buttons(card, available): Buttons      -- bouton principal (s'il a un rappel) + « Plus tard » / « Super ! »
--   RarityRevealRules.StarsText(stars): string               -- « ★★☆ » (3 au plus)
--   RarityRevealRules.DuplicateNote(info, strings): string   -- « +1 étoile · +12 éclats », 3e étoile, déjà 3 étoiles
--   RarityRevealRules.NameVisible(plan, t): boolean          -- objet secret : « ??? » jusqu'à nameAt
--   RarityRevealRules.ForArena(plan): Plan                   -- arène 3D (DEC-133) : titre, carte compacte, son ; rien par-dessus la scène

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))

export type Phase = "Build" | "Burst" | "Reveal" | "Card"

export type Pulse = { motor: "Large" | "Small", intensity: number, ms: number, gapMs: number? }

export type Options = {
	reducedMotion: boolean?, -- GuiService.ReducedMotionEnabled : aucun mouvement (ni secousse, ni rotation, ni rebond)
	visualEffects: ("Full" | "Reduced" | "Off")?, -- réglage Effets visuels (UI/Feedback)
	reduceFlashes: boolean?, -- Confort : aucun éclair, particules divisées par deux
	reduceShake: boolean?, -- Confort : aucune secousse d'écran
	short: boolean?, -- « Cinématiques courtes » (D12) : temps forts raccourcis de 40 %, jamais sous 2 s
}

export type Variant = "Frost" | "DiamondFrost"

-- Ce qui change la mise en scène en plus de la rareté (fourni par l'appelant, résultat du serveur).
export type Extras = {
	variant: string?, -- "Frost" (givré) | "DiamondFrost" (diamant givré, dès Légendaire) ; autre : ignoré
	secret: boolean?, -- objet secret : nom caché jusqu'après l'éclatement
}

export type Plan = {
	rarity: string,
	rank: number, -- 1..6 (Limited : 4)
	limited: boolean,
	color: Color3,
	style: string, -- Config/Rarities.style : Solid, Shine, Rainbow, Chameleon
	duration: number, -- s, de l'ouverture à la carte finale (toujours passable dès skipAfter)
	skipAfter: number, -- s
	build: number, -- s : anticipation (le coffre tremble, la lumière monte)
	burst: number, -- s : éclatement
	chestShakes: number, -- secousses du coffre pendant l'anticipation
	particles: number, -- étincelles de la rafale (0 si effets désactivés)
	sparkleRain: number, -- étincelles qui retombent pendant la révélation (Légendaire et plus)
	shockwave: number, -- anneaux d'onde de choc (0 = aucun)
	beam: boolean, -- faisceau vertical derrière l'objet (palier Épique)
	rays: number, -- rayons tournants derrière l'objet (palier Épique)
	raySpeed: number, -- degrés / s (0 si mouvement réduit)
	flash: number, -- opacité de l'éclair blanc à l'éclatement (0 = aucun)
	screenShake: number, -- pixels de référence (0 = aucune)
	veil: number, -- transparence du voile sombre (plus petit = plus sombre, plus solennel)
	tint: number, -- opacité de la teinte de rareté sur le voile
	rainbow: boolean, -- couleur qui tourne (Divine : arc-en-ciel doré ; Limited : caméléon)
	itemMotion: boolean, -- l'objet tourne et flotte (Légendaire et plus seulement, DEC-097 point 5)
	itemScale: number, -- taille finale de l'objet (1 = carte de base)
	titleSize: number, -- pixels de référence du nom de la rareté
	titleShout: boolean, -- « LÉGENDAIRE ! » en capitales avec point d'exclamation
	sound: string, -- clé de UI/FeedbackSounds (son propre à chaque rareté, DEC-097 point 6)
	soundPitch: number,
	soundVolume: number, -- 0..1
	riseSound: string?, -- montée sonore pendant l'anticipation (palier Épique), clé FeedbackSounds
	extraSound: string?, -- couche de son finale (Mythique et plus)
	haptic: { Pulse },
	-- Carte v2 : versions givrées et objet secret (0 / false / nil pour un objet ordinaire : plan inchangé).
	frost: number, -- 0 = ordinaire, 1 = givré, 2 = diamant givré
	frostParticles: number, -- cristaux de givre (ou éclats de diamant) en plus à l'éclatement
	twinkle: boolean, -- diamant givré : scintillement de la carte pendant la révélation (pas si mouvement réduit)
	variantSound: string?, -- clé FeedbackSounds jouée juste après le son de la rareté
	secret: boolean,
	nameAt: number, -- s : instant où le nom de l'objet apparaît (objet secret : après l'éclatement)
}

-- ===== Lecture de la Config =====

local ORDER: { string } = {}
local SPECS: { [string]: Rarities.RaritySpec } = {}
for _, spec in Rarities.List do
	table.insert(ORDER, spec.id)
	SPECS[spec.id] = spec
end
table.freeze(ORDER)

local LIMITED = "Limited"
local LIMITED_RANK = 4 -- au niveau Légendaire au moins (DEC-097 point 1)
local MAX_RANK = 6

-- ===== Échelle (une ligne par rang 1..6 ; Limited : ligne à part) =====
-- Valeurs de départ (docs/ui/RARITY_REVEAL.md §2), à régler en Play. Chaque colonne monte strictement de rang en rang ;
-- le saut Rare -> Épique ajoute le faisceau, les rayons, l'éclair, la montée sonore et la secousse d'écran.

type Row = {
	duration: number,
	build: number,
	burst: number,
	chestShakes: number,
	particles: number,
	sparkleRain: number,
	shockwave: number,
	beam: boolean,
	rays: number,
	raySpeed: number,
	flash: number,
	screenShake: number,
	veil: number,
	tint: number,
	itemScale: number,
	titleSize: number,
	sound: string,
	soundPitch: number,
	soundVolume: number,
	riseSound: string?,
	extraSound: string?,
	haptic: { Pulse },
}

local function pulse(motor: "Large" | "Small", intensity: number, ms: number, gapMs: number?): Pulse
	return table.freeze({ motor = motor, intensity = intensity, ms = ms, gapMs = gapMs })
end

local ROWS: { Row } = {
	{ -- 1 Commun : sobre, net, court
		duration = 3.0,
		build = 0.6,
		burst = 0.3,
		chestShakes = 1,
		particles = 10,
		sparkleRain = 0,
		shockwave = 0,
		beam = false,
		rays = 0,
		raySpeed = 0,
		flash = 0,
		screenShake = 0,
		veil = 0.62,
		tint = 0.06,
		itemScale = 1.0,
		titleSize = 30,
		sound = "RevealCommon",
		soundPitch = 1.0,
		soundVolume = 0.55,
		haptic = { pulse("Small", 0.25, 50) },
	},
	{ -- 2 Rare : un peu plus long, plus d'étincelles, arpège
		duration = 3.5,
		build = 0.8,
		burst = 0.35,
		chestShakes = 2,
		particles = 18,
		sparkleRain = 0,
		shockwave = 1,
		beam = false,
		rays = 0,
		raySpeed = 0,
		flash = 0,
		screenShake = 0,
		veil = 0.56,
		tint = 0.12,
		itemScale = 1.05,
		titleSize = 34,
		sound = "RevealRare",
		soundPitch = 1.0,
		soundVolume = 0.65,
		haptic = { pulse("Small", 0.35, 60, 60), pulse("Small", 0.4, 60) },
	},
	{ -- 3 Épique : VRAI PALIER (faisceau, rayons, éclair, montée sonore, secousse d'écran)
		duration = 4.4,
		build = 1.3,
		burst = 0.4,
		chestShakes = 3,
		particles = 36,
		sparkleRain = 0,
		shockwave = 2,
		beam = true,
		rays = 6,
		raySpeed = 20,
		flash = 0.35,
		screenShake = 3,
		veil = 0.42,
		tint = 0.28,
		itemScale = 1.12,
		titleSize = 42,
		sound = "RevealEpic",
		soundPitch = 1.0,
		soundVolume = 0.75,
		riseSound = "RevealRise",
		haptic = { pulse("Large", 0.45, 90, 60), pulse("Large", 0.6, 140) },
	},
	{ -- 4 Légendaire : l'objet bouge (DEC-097 point 5), pluie d'or, fanfare
		duration = 5.0,
		build = 1.5,
		burst = 0.45,
		chestShakes = 4,
		particles = 56,
		sparkleRain = 24,
		shockwave = 2,
		beam = true,
		rays = 10,
		raySpeed = 28,
		flash = 0.5,
		screenShake = 4,
		veil = 0.34,
		tint = 0.36,
		itemScale = 1.2,
		titleSize = 52,
		sound = "RevealLegendary",
		soundPitch = 1.0,
		soundVolume = 0.85,
		riseSound = "RevealRise",
		haptic = { pulse("Large", 0.5, 80, 60), pulse("Large", 0.65, 80, 60), pulse("Large", 0.8, 180) },
	},
	{ -- 5 Mythique : plus sombre, braises, deux couches de son
		duration = 6.5,
		build = 2.0,
		burst = 0.5,
		chestShakes = 5,
		particles = 80,
		sparkleRain = 40,
		shockwave = 3,
		beam = true,
		rays = 14,
		raySpeed = 34,
		flash = 0.6,
		screenShake = 5,
		veil = 0.24,
		tint = 0.45,
		itemScale = 1.28,
		titleSize = 60,
		sound = "RevealMythic",
		soundPitch = 1.0,
		soundVolume = 0.92,
		riseSound = "RevealRise",
		extraSound = "RevealBell",
		haptic = {
			pulse("Large", 0.55, 80, 50),
			pulse("Large", 0.7, 80, 50),
			pulse("Large", 0.85, 80, 50),
			pulse("Large", 0.95, 200),
		},
	},
	{ -- 6 Divine : le sommet, arc-en-ciel doré, battement de cœur, 8 s
		duration = 8.0,
		build = 2.8,
		burst = 0.6,
		chestShakes = 6,
		particles = 120,
		sparkleRain = 64,
		shockwave = 4,
		beam = true,
		rays = 18,
		raySpeed = 40,
		flash = 0.7,
		screenShake = 6,
		veil = 0.14,
		tint = 0.55,
		itemScale = 1.36,
		titleSize = 68,
		sound = "RevealDivine",
		soundPitch = 1.0,
		soundVolume = 1.0,
		riseSound = "RevealRise",
		extraSound = "RevealBell",
		haptic = {
			pulse("Large", 0.6, 70, 120),
			pulse("Large", 0.6, 70, 300),
			pulse("Large", 0.8, 70, 120),
			pulse("Large", 0.8, 70, 300),
			pulse("Large", 1.0, 260),
		},
	},
}

-- Limited (événements) : au niveau Légendaire au moins, couleur caméléon, son propre ; jamais en coffre (Config).
local LIMITED_ROW: Row = {
	duration = 6.0,
	build = 1.8,
	burst = 0.5,
	chestShakes = 4,
	particles = 64,
	sparkleRain = 32,
	shockwave = 3,
	beam = true,
	rays = 12,
	raySpeed = 30,
	flash = 0.55,
	screenShake = 4,
	veil = 0.26,
	tint = 0.4,
	itemScale = 1.24,
	titleSize = 56,
	sound = "RevealLimited",
	soundPitch = 1.0,
	soundVolume = 0.9,
	riseSound = "RevealRise",
	extraSound = "RevealBell",
	haptic = { pulse("Large", 0.5, 80, 60), pulse("Small", 0.7, 60, 60), pulse("Large", 0.85, 200) },
}

-- Versions givrées (DEC-097 point 13) : en plus de la rareté ; le diamant givré n'existe qu'à partir de Légendaire.
type VariantRow = {
	frost: number,
	extra: number, -- s de plus (avant « Cinématiques courtes »)
	particles: number,
	flash: number, -- éclair ajouté (borné à 0,8)
	twinkle: boolean,
	sound: string,
	pulse: Pulse,
}
local VARIANTS: { [string]: VariantRow } = {
	Frost = {
		frost = 1,
		extra = 0.8,
		particles = 24,
		flash = 0,
		twinkle = false,
		sound = "RevealFrost",
		pulse = pulse("Small", 0.5, 80),
	},
	DiamondFrost = {
		frost = 2,
		extra = 1.6,
		particles = 60,
		flash = 0.15,
		twinkle = true,
		sound = "RevealDiamond",
		pulse = pulse("Large", 0.9, 220),
	},
}
local DIAMOND_MIN_RANK = 4 -- Légendaire
local SECRET_NAME_DELAY = 0.6 -- s après l'éclatement

local SKIP_AFTER = 0.35 -- s : l'appui qui a ouvert le coffre ne passe pas la révélation
local SHORT_FACTOR = 0.6 -- Cinématiques courtes (D12)
local MIN_SHORT = 2.0

local RarityRevealRules = {}

-- ===== Identité =====

function RarityRevealRules.Ids(): { string }
	return ORDER
end

function RarityRevealRules.Known(id: any): boolean
	return typeof(id) == "string" and SPECS[id] ~= nil
end

function RarityRevealRules.Rank(id: any): number
	if typeof(id) ~= "string" then
		return 1
	end
	if id == LIMITED then
		return LIMITED_RANK
	end
	local index = table.find(ORDER, id)
	return if index then math.min(index, MAX_RANK) else 1
end

function RarityRevealRules.Color(id: any): Color3
	local spec = if typeof(id) == "string" then SPECS[id] else nil
	return if spec then spec.color else Rarities.List[1].color
end

-- Nom affiché : Strings.Rarity.Names[id] (ui-ux), sinon le nom par défaut de la Config, sinon Commun.
function RarityRevealRules.Name(id: any, strings: any?): string
	local key = if typeof(id) == "string" and SPECS[id] then id else ORDER[1]
	local names = if typeof(strings) == "table" and typeof(strings.Names) == "table" then strings.Names else nil
	local text = if names then names[key] else nil
	if typeof(text) == "string" and text ~= "" then
		return text
	end
	return SPECS[key].name
end

-- Rang lisible sans la couleur : losanges pleins = rang sur 6. Limited : un losange et le mot (à part de l'échelle).
function RarityRevealRules.Pips(id: any): string
	if id == LIMITED then
		return "◆"
	end
	local rank = RarityRevealRules.Rank(id)
	return string.rep("◆", rank) .. string.rep("◇", MAX_RANK - rank)
end

-- ===== Plan =====

-- Version givrée retenue pour une rareté : nil si inconnue ; diamant givré sous Légendaire ramené à givré.
function RarityRevealRules.Variant(id: any, variant: any): Variant?
	if variant == "Frost" then
		return "Frost"
	elseif variant == "DiamondFrost" then
		return if RarityRevealRules.Rank(id) >= DIAMOND_MIN_RANK then "DiamondFrost" else "Frost"
	end
	return nil
end

function RarityRevealRules.Plan(id: any, options: Options?, extras: Extras?): Plan
	local known = typeof(id) == "string" and SPECS[id] ~= nil
	local rarity = if known then id :: string else ORDER[1]
	local limited = rarity == LIMITED
	local rank = RarityRevealRules.Rank(rarity)
	local row = if limited then LIMITED_ROW else ROWS[rank]
	local spec = SPECS[rarity]
	local o: Options = options or {}
	local visual = o.visualEffects or "Full"
	local still = o.reducedMotion == true
	local particles = row.particles
	local rain = row.sparkleRain
	if visual == "Off" then
		particles, rain = 0, 0
	elseif visual == "Reduced" or o.reduceFlashes == true then
		particles, rain = math.floor(particles / 2), math.floor(rain / 2)
	end
	local duration, build, burst = row.duration, row.build, row.burst
	if o.short == true then
		duration = math.max(MIN_SHORT, duration * SHORT_FACTOR)
		build = build * SHORT_FACTOR
		burst = burst * SHORT_FACTOR
	end
	local haptic: { Pulse } = table.clone(row.haptic)
	local e: Extras = extras or {}
	local variant = RarityRevealRules.Variant(rarity, e.variant)
	local vrow = if variant then VARIANTS[variant] else nil
	local frostParticles = 0
	local flashBonus = 0
	if vrow then
		duration += if o.short == true then vrow.extra * SHORT_FACTOR else vrow.extra
		frostParticles = vrow.particles
		if visual == "Off" then
			frostParticles = 0
		elseif visual == "Reduced" or o.reduceFlashes == true then
			frostParticles = math.floor(frostParticles / 2)
		end
		flashBonus = vrow.flash
		table.insert(haptic, vrow.pulse)
	end
	local secret = e.secret == true
	local plan: Plan = {
		rarity = rarity,
		rank = rank,
		limited = limited,
		color = spec.color,
		style = spec.style,
		duration = duration,
		skipAfter = SKIP_AFTER,
		build = build,
		burst = burst,
		chestShakes = if still then 0 else row.chestShakes,
		particles = particles,
		sparkleRain = rain,
		shockwave = if visual == "Off" or still then 0 else row.shockwave,
		beam = row.beam and visual ~= "Off",
		rays = if visual == "Off" then 0 else row.rays,
		raySpeed = if still then 0 else row.raySpeed,
		flash = if o.reduceFlashes == true or visual ~= "Full" then 0 else math.min(0.8, row.flash + flashBonus),
		screenShake = if still or o.reduceShake == true then 0 else row.screenShake,
		veil = row.veil,
		tint = row.tint,
		rainbow = spec.style == "Rainbow" or spec.style == "Chameleon",
		itemMotion = rank >= LIMITED_RANK and not still,
		itemScale = row.itemScale,
		titleSize = row.titleSize,
		titleShout = rank >= LIMITED_RANK,
		sound = row.sound,
		soundPitch = row.soundPitch,
		soundVolume = row.soundVolume,
		riseSound = row.riseSound,
		extraSound = row.extraSound,
		haptic = haptic,
		frost = if vrow then vrow.frost else 0,
		frostParticles = frostParticles,
		twinkle = vrow ~= nil and vrow.twinkle and not still and visual ~= "Off",
		variantSound = if vrow then vrow.sound else nil,
		secret = secret,
		nameAt = if secret then build + burst + SECRET_NAME_DELAY else build,
	}
	return plan
end

-- Arène 3D des coffres (DEC-133, 2026-12-10 soir) : la grotte a déjà fait le spectacle (zoom, rayons, éclair,
-- particules) ; la révélation ne garde que le titre, la carte compacte (nom, rareté, note), les boutons, le son de la
-- rareté, les vibrations et la glace des objets givrés. Pas de voile, de teinte, d'éclair, de rayons ni de secousse
-- d'écran par-dessus la scène ; la carte arrive vite (ARENA_REVEAL s après l'éclatement au plus), à 85 %.
local ARENA_REVEAL = 0.5
local ARENA_CARD_SCALE = 0.85

function RarityRevealRules.ForArena(plan: Plan): Plan
	local out = table.clone(plan)
	out.chestShakes = 0
	out.particles = 0
	out.sparkleRain = 0
	out.shockwave = 0
	out.beam = false
	out.rays = 0
	out.flash = 0
	out.screenShake = 0
	out.veil = 1
	out.tint = 0
	out.itemMotion = false
	out.itemScale = ARENA_CARD_SCALE -- carte compacte un peu plus petite : l'objet 3D garde la place
	-- Storyboard du 2026-12-11 (téléphone) : la rareté est le plus gros texte de l'écran, pour toutes les raretés.
	out.titleShout = true
	out.riseSound = nil
	out.duration = math.min(plan.duration, plan.build + plan.burst + ARENA_REVEAL)
	out.skipAfter = math.min(plan.skipAfter, out.duration)
	out.nameAt = math.min(plan.nameAt, out.duration)
	return out
end

-- Objet secret : le nom (et l'image) restent cachés jusqu'à `nameAt` ; ordinaire : visible dès l'éclatement.
function RarityRevealRules.NameVisible(plan: Plan, t: number): boolean
	return t == t and t >= plan.nameAt
end

-- ===== Carte v2 : boutons selon le genre de l'objet (point 17) =====

export type Action = "Place" | "Equip" | "Bag"

-- Genre -> action. Liste ouverte : les catégories de Types/Chest.CatalogCategory et celles prévues par la liste v6
-- (compagnons, monuments, émotes et titres, objets secrets). Façade et enseigne : « Poser » (à confirmer).
local ACTION_BY_CATEGORY: { [string]: Action } = {
	Decor = "Place",
	Monument = "Place",
	Facade = "Place",
	Sign = "Place",
	Outfit = "Equip",
	Ride = "Equip",
	Companion = "Equip",
	Effect = "Equip",
	Emote = "Equip",
	Title = "Equip",
	Gadget = "Bag",
	Secret = "Bag",
}

function RarityRevealRules.ActionFor(category: any, explicit: any): Action?
	if explicit == "Place" or explicit == "Equip" or explicit == "Bag" then
		return explicit
	end
	return if typeof(category) == "string" then ACTION_BY_CATEGORY[category] else nil
end

export type CardInfo = {
	category: string?,
	action: string?,
	duplicate: boolean?,
	canPlace: boolean?, -- ancien champ (U10) : équivaut à action = "Place"
}

export type Buttons = {
	primary: Action?, -- bouton principal (nil : aucun)
	secondary: "Later" | "Continue", -- « Plus tard » quand il y a un bouton principal, sinon « Super ! »
}

-- `available[action]` : l'appelant a fourni le rappel (onPlace, onEquip, onBag). Doublon : aucun bouton principal
-- (l'objet ne prend pas de place, point 17).
function RarityRevealRules.Buttons(card: CardInfo, available: { [string]: boolean }): Buttons
	if card.duplicate == true then
		return { primary = nil, secondary = "Continue" }
	end
	local action = RarityRevealRules.ActionFor(card.category, card.action)
	if action == nil and card.canPlace == true then
		action = "Place"
	end
	if action ~= nil and available[action] == true then
		return { primary = action, secondary = "Later" }
	end
	return { primary = nil, secondary = "Continue" }
end

local MAX_STARS = 3

-- Étoiles d'un objet (doublons, point 13) : « ★★☆ » ; 0 étoile : « ☆☆☆ ».
function RarityRevealRules.StarsText(stars: any): string
	local n = if typeof(stars) == "number" and stars == stars then math.clamp(math.floor(stars), 0, MAX_STARS) else 0
	return string.rep("★", n) .. string.rep("☆", MAX_STARS - n)
end

export type DuplicateInfo = {
	stars: number?, -- étoiles APRÈS ce tirage (0..3)
	starAdded: boolean?, -- ce doublon a donné une étoile
	shards: number?,
}

-- Ligne du doublon : « +1 étoile · +12 éclats », « 3 étoiles : effet en plus ! · +12 éclats », « Déjà 3 étoiles · … ».
-- `strings` = Strings.Rarity. Sans étoiles connues : ancienne ligne (Duplicate).
function RarityRevealRules.DuplicateNote(info: DuplicateInfo, strings: any): string
	local shards = if typeof(info.shards) == "number" and info.shards == info.shards
		then math.max(0, math.floor(info.shards))
		else 0
	local stars = info.stars
	if typeof(stars) ~= "number" then
		return (string.gsub(strings.Duplicate, "{shards}", tostring(shards)))
	end
	local head: string
	if info.starAdded == true and stars >= MAX_STARS then
		head = strings.StarsFull
	elseif info.starAdded == true then
		head = strings.StarGained
	elseif stars >= MAX_STARS then
		head = strings.StarsMax
	else
		head = strings.StarGained
	end
	if shards <= 0 then
		return head
	end
	local shardText = string.gsub(strings.Shards, "{shards}", tostring(shards))
	return `{head} · {shardText}`
end

-- Temps fort à l'instant t (secondes depuis l'ouverture) : anticipation, éclatement, révélation, puis carte finale.
function RarityRevealRules.Phase(plan: Plan, t: number): Phase
	if t ~= t or t < plan.build then
		return "Build"
	elseif t < plan.build + plan.burst then
		return "Burst"
	elseif t < plan.duration then
		return "Reveal"
	end
	return "Card"
end

function RarityRevealRules.CanSkip(plan: Plan, t: number): boolean
	return t == t and t >= plan.skipAfter
end

-- Score d'intensité (tests d'échelle, DEC-097 point 1) : chaque canal compte, aucun ne peut à lui seul compenser.
function RarityRevealRules.Intensity(plan: Plan): number
	local pulses = 0
	for _, p in plan.haptic do
		pulses += p.intensity * p.ms / 100
	end
	return plan.duration
		+ plan.particles / 10
		+ plan.sparkleRain / 10
		+ plan.shockwave
		+ (if plan.beam then 2 else 0)
		+ plan.rays / 4
		+ plan.flash * 4
		+ plan.screenShake / 2
		+ (1 - plan.veil) * 4
		+ plan.tint * 4
		+ (if plan.itemMotion then 2 else 0)
		+ plan.soundVolume * 2
		+ (if plan.riseSound then 1 else 0)
		+ (if plan.extraSound then 1 else 0)
		+ pulses
		+ plan.frost * 2
		+ plan.frostParticles / 10
end

RarityRevealRules.MaxRank = MAX_RANK
RarityRevealRules.LimitedRank = LIMITED_RANK
RarityRevealRules.SkipAfter = SKIP_AFTER
RarityRevealRules.MaxStars = MAX_STARS
RarityRevealRules.DiamondMinRank = DIAMOND_MIN_RANK
RarityRevealRules.ArenaReveal = ARENA_REVEAL
RarityRevealRules.ArenaCardScale = ARENA_CARD_SCALE

return table.freeze(RarityRevealRules)
