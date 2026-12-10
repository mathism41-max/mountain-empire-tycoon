--!strict
-- ChestArena (Config) : réglages de l'arène 3D d'ouverture des coffres « grotte de glace » (DEC-133) : position cachée, noms des modèles de l'Art et repères de secours, cercle de socles, caméra, couleurs de rareté, durées par rareté, accessibilité, particules, sons. Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; règles : Utilities/ChestArenaRules ; scène : client/ChestArena ; pilote :
-- client/Controllers/ChestArenaController. Modèles : docs/reports/import-arene-coffres-2026-12-10.md (V1 ; la V2 garde
-- les mêmes noms et repères : le code lit les NOMS et les REPÈRES, jamais des formes).
--
-- Choix (2026-12-10, Lead) :
-- - 8 socles (références du créateur, 02_arene_glace_8_socles) : la fiche de l'Art pose 10 repères Slot_* ; le code
--   place lui-même N socles sur le cercle (RingCenter, rayon RingRadius), comme la fiche le prévoit pour N quelconque.
-- - Durées : plus c'est rare, plus c'est long (DEC-133 point 5) ; le Commun dure plus de 8 s (8 s jugé court).
-- - Coffre posé au centre : celui de la rareté de l'objet gagné (ChestLookFrom = "Winner") ; "Kind" = celui du genre de
--   coffre ouvert (KindChest). À confirmer par le créateur (le coffre annonce-t-il la rareté avant la roue ?).
-- - Couleurs de rareté : celles de Config/Rarities (Épique violet #9650C8), sauf la lueur Limited (le noir ne brille
--   pas : violet caméléon de l'Art) ; le coffre Épique de l'Art reste bleu (écart signalé par l'Art).

local Rarities = require(script.Parent.Rarities)
local Types = require(script.Parent.Parent.Types.ChestArena)

type RarityTiming = Types.RarityTiming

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

export type SoundCue = { tone: string, volume: number, pitch: number }

-- Éclairage PROPRE à l'arène (Play du 2026-12-10 : au coucher du soleil, l'Atmosphere du monde délavait la grotte en
-- crème ; la nuit, elle était bien). Posé par client/ChestArena/ArenaLight pendant toute la scène, puis rendu.
export type ArenaLighting = {
	ClockTime: number, -- heure figée (la grotte est fermée : seule l'ambiance compte)
	Brightness: number,
	ExposureCompensation: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShiftTop: Color3,
	ColorShiftBottom: Color3,
	FogEnd: number, -- brouillard classique repoussé (sans effet si une Atmosphere existe)
	AtmosphereDensity: number, -- 0 : aucune brume dans la grotte
	AtmosphereHaze: number,
	AtmosphereGlare: number,
	AtmosphereOffset: number,
	-- Lueur propre (l'éclat du Bloom du monde est coupé avec les autres effets) ; coupée en qualité basse.
	BloomIntensity: number,
	BloomSize: number,
	BloomThreshold: number,
}

-- Cadrage de la révélation (Play du 2026-12-10 : la boîte cadeau gagnante, 2,2 studs à ≈ 5 studs de la caméra,
-- couvrait 58 % de la hauteur de l'écran et cachait le coffre). L'objet gagné est réduit pour occuper ScreenHeight de la
-- hauteur de l'image à la distance de la caméra, et la caméra vise un peu sous lui : il apparaît AboveCenter au-dessus
-- du centre (en part de la hauteur de l'écran). La caméra reste au repère CameraZoom de l'Art (aucun mur traversé).
export type RevealFraming = {
	ScreenHeight: number,
	AboveCenter: number,
	MinItemStuds: number,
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
	},
	Markers: MarkerSet,
	Fov: { Start: number, Chest: number, Zoom: number },
	RarityGlow: { [string]: Color3 },
	Cycles: { [string]: Cycle },
	ChestBody: { [string]: Color3 },
	Looks: { Ice: LookColors, Obsidian: LookColors },
	Timings: { [string]: RarityTiming },
	Reduced: {
		enter: number,
		land: number,
		idle: number,
		openSpeed: number,
		rise: number,
		focus: number,
		zoom: number,
		burst: number,
	},
	Transition: { blackIn: number, line: number, open: number, out: number, lineThickness: number },
	FastMaxSeconds: number,
	FastRevealHold: number,
	ShortFactor: number,
	ManualOpenTimeout: number,
	RevealHoldMax: number,
	SpecialMaxSeconds: number,
	ChestLookFrom: "Winner" | "Kind",
	KindChest: { [string]: string },
	Flash: {
		peak: { [string]: number },
		rise: number,
		fall: number,
		reducedPeak: number,
		reducedRise: number,
		reducedFall: number,
		whiteFromRank: number,
	},
	Particles: { reducedFactor: number, lowFactor: number, dustRate: number, maxBurst: number },
	MaxRays: number,
	HaloTurnSeconds: number,
	FloatAmplitude: number,
	FloatPeriod: number,
	Sounds: { [string]: SoundCue },
	DisplayOrder: number,
	DebugAttribute: string,
	Lighting: ArenaLighting,
	Reveal: RevealFraming,
}

local function timing(
	enter: number,
	idle: number,
	rise: number,
	spin: number,
	turns: number,
	zoom: number,
	burst: number,
	revealHold: number,
	burstParticles: number,
	rays: number
): RarityTiming
	return table.freeze({
		enter = enter,
		idle = idle,
		rise = rise,
		spin = spin,
		turns = turns,
		zoom = zoom,
		burst = burst,
		revealHold = revealHold,
		burstParticles = burstParticles,
		rays = rays,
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

-- Repère de la caméra : position et point visé (LookVector de la fiche de l'Art).
local function view(x: number, y: number, z: number, dx: number, dy: number, dz: number): CFrame
	local at = Vector3.new(x, y, z)
	return CFrame.lookAt(at, at + Vector3.new(dx, dy, dz))
end

-- Lueurs de rareté : Config/Rarities (charte ui-ux), Limited remplacé par le violet caméléon de l'Art.
local glow: { [string]: Color3 } = {}
for _, spec in Rarities.List do
	glow[spec.id] = spec.color
end
glow.Limited = Color3.fromHex("9B5CFF")
assert(glow.Epic == Color3.fromRGB(150, 80, 200), "[Config.ChestArena] Épique = #9650C8 (Config/Rarities)")

local ChestArena: ChestArenaConfig = {
	-- Très loin de la carte (6 vallées autour de l'origine, relief < 1 000 studs) ; grotte fermée : le ciel n'y entre pas.
	-- Clonée par le CLIENT (jamais répliquée) : StreamingEnabled ne la concerne pas.
	HiddenOrigin = CFrame.new(40_000, 3_000, 40_000),
	SlotCount = 8,
	RingRadius = 10, -- fiche de l'Art : 10 studs pour 8 à 12 socles ; au-delà de 11, le socle de devant sort du cadre
	PlinthHeight = 1.25, -- bas du socle (RingCenter) -> dessus (ItemSpot)
	ItemHover = 1.1, -- l'objet flotte au-dessus du dessus du socle
	ItemSize = 2.2, -- côté de l'image de l'objet (studs)
	RiseDepth = 3.5, -- les socles montent de sous le sol
	Assets = table.freeze({
		Root = "MET_Assets", -- ReplicatedStorage.MET_Assets.ChestArena (créé à l'import, DEC-025) ; absent : greybox
		Folder = "ChestArena",
		Cave = "MET_ChestArena_Cave_A",
		CaveObsidian = "MET_ChestArena_Cave_A_Obsidian",
		Plinth = "MET_ChestArena_Plinth_A",
		Chests = "Chests", -- Chests.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>
	}),
	-- Repères de SECOURS (repère du pivot de la grotte, sol à Y = 0, caméra côté -Z) : les Attachments de
	-- Markers priment quand le modèle de l'Art est là. Valeurs recopiées de la fiche d'import (V1).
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
	Fov = table.freeze({ Start = 50, Chest = 45, Zoom = 40 }), -- Attributs CameraStartFov / CameraChestFov / CameraZoomFov
	RarityGlow = table.freeze(glow),
	-- Teintes animées (Art Bible §47.2) : Divin arc-en-ciel doré (4 s par tour), Limited caméléon (8 s).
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
	-- Coffre greybox (sans le modèle de l'Art) : couleur de la caisse par rareté (fiche de l'Art, colonne « Corps »).
	ChestBody = table.freeze({
		Common = Color3.fromHex("8A5A34"), -- bois
		Rare = Color3.fromHex("6B7179"), -- fer
		Epic = Color3.fromHex("1E55D6"), -- bleu brillant (DEC-133)
		Legendary = Color3.fromHex("C9952C"), -- or
		Mythic = Color3.fromHex("7A1020"), -- rouge
		Divine = Color3.fromHex("F5F1E8"), -- nacre
		Limited = Color3.fromHex("131118"), -- obsidienne
	}),
	-- Looks glace / obsidienne (fiche de l'Art : matières et lumières proposées).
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
	-- Version complète (s). Totaux avec land 0,94 et open de la fiche : Commun ≈ 9,7 s, Rare ≈ 10,8, Épique ≈ 12,0,
	-- Légendaire ≈ 13,3, Mythique ≈ 14,6, Divin et Limited ≈ 16,2 (hors révélation tenue).
	--                   enter idle rise spin turns zoom burst hold particles rays
	Timings = table.freeze({
		Common = timing(0.6, 1.2, 0.7, 3.7, 2, 0.9, 0.6, 2.5, 12, 6),
		Rare = timing(0.6, 1.3, 0.75, 4.2, 2, 1.0, 0.7, 2.5, 18, 6),
		Epic = timing(0.6, 1.5, 0.8, 4.8, 3, 1.1, 0.8, 3.0, 24, 8),
		Legendary = timing(0.6, 1.7, 0.85, 5.4, 3, 1.2, 1.0, 3.0, 32, 10),
		Mythic = timing(0.6, 1.9, 0.9, 6.0, 4, 1.3, 1.2, 3.5, 40, 12),
		Divine = timing(0.6, 2.1, 0.95, 6.8, 4, 1.4, 1.5, 3.5, 48, 12),
		Limited = timing(0.6, 2.1, 0.95, 6.8, 4, 1.4, 1.5, 3.5, 48, 12),
	}),
	-- « Réduire les mouvements » : coffre qui apparaît en fondu, ouverture sans secousses, roue arrêtée d'emblée
	-- (l'objet gagné devant, les autres s'assombrissent), caméra qui coupe, lueur douce (≈ 4 s).
	Reduced = table.freeze({
		enter = 0.4,
		land = 0.3,
		idle = 0.3,
		openSpeed = 1.5, -- vitesse du mouvement open (secousses retirées)
		rise = 0.4,
		focus = 0.6,
		zoom = 0.15,
		burst = 0.5,
	}),
	-- Transition (DEC-133 point 1) : écran noir, ligne de lumière horizontale, l'image s'ouvre depuis la ligne.
	Transition = table.freeze({ blackIn = 0.25, line = 0.35, open = 0.4, out = 0.35, lineThickness = 0.006 }),
	FastMaxSeconds = 3, -- DEC-122 : plusieurs coffres d'un coup (ou « Ouverture rapide ») : 3 s au plus, révélation comprise
	FastRevealHold = 0.5,
	ShortFactor = 0.7, -- « Cinématiques courtes » (mouvements du coffre inchangés)
	ManualOpenTimeout = 15, -- manualOpen : le coffre s'ouvre seul après ce délai
	RevealHoldMax = 120, -- holdAtReveal : filet si l'interface n'appelle jamais Close() (caméra et contrôles rendus)
	SpecialMaxSeconds = 4, -- animation spéciale d'un objet spécial (DEC-133 point 5)
	ChestLookFrom = "Winner",
	KindChest = table.freeze({ Pine = "Common", Alpine = "Rare", Summit = "Epic", Glow = "Legendary" }),
	-- Éclair de l'explosion (DEC-097 point 6, DEC-122) : UNE montée puis une descente, jamais de clignotement.
	-- Réduire les flashs : montée lente, pic bas, jamais blanc.
	Flash = table.freeze({
		peak = table.freeze({
			Common = 2,
			Rare = 2.5,
			Epic = 3,
			Legendary = 4,
			Mythic = 5,
			Divine = 6,
			Limited = 6,
		}),
		rise = 0.15,
		fall = 0.8,
		reducedPeak = 1.2,
		reducedRise = 0.6,
		reducedFall = 1.2,
		whiteFromRank = 4, -- rang de Config/Rarities (4 = Légendaire) : rayons blanchis au cœur
	}),
	-- Particules (budget PS5 et mobile, Art Bible §55.3) : explosion = Emit() d'UN émetteur réutilisé ; givre = 2
	-- émetteurs à Rate 4. Effets visuels « Réduits » : × reducedFactor ; « Désactivés » : aucune particule.
	Particles = table.freeze({ reducedFactor = 0.4, lowFactor = 0.5, dustRate = 4, maxBurst = 60 }),
	MaxRays = 12,
	HaloTurnSeconds = 20, -- tour du halo au repos (accélère pendant la roue)
	FloatAmplitude = 0.4, -- éclats flottants : montée et descente (studs)
	FloatPeriod = 3.2,
	-- Sons : clés de UI/FeedbackSounds (UI/Feedback.PlayTone, qui applique déjà le réglage de hauteur de chaque clé :
	-- pitch = facteur en plus), aucun nouvel envoi audio.
	Sounds = table.freeze({
		Impact = table.freeze({ tone = "ChestThud", volume = 0.8, pitch = 1 }),
		Rattle = table.freeze({ tone = "IceCrack", volume = 0.4, pitch = 1 }),
		LidBurst = table.freeze({ tone = "ChestCreak", volume = 0.9, pitch = 1 }),
		LightOn = table.freeze({ tone = "ChestClimb", volume = 0.6, pitch = 1 }),
		Rise = table.freeze({ tone = "RevealRise", volume = 0.6, pitch = 1 }),
		Tick = table.freeze({ tone = "ChestTick", volume = 0.3, pitch = 1 }),
		Stop = table.freeze({ tone = "ChestStop", volume = 0.6, pitch = 1 }),
		Burst = table.freeze({ tone = "IceShatter", volume = 0.7, pitch = 1 }),
		Bell = table.freeze({ tone = "RevealBell", volume = 0.7, pitch = 1 }),
		-- "Reveal" : Reveal<Rareté> (RevealCommon .. RevealLimited), choisi par la rareté.
		Reveal = table.freeze({ tone = "Reveal", volume = 1.0, pitch = 1 }),
	}),
	DisplayOrder = 29, -- écran noir et ligne de lumière : JUSTE SOUS UI/RarityReveal (30), qui s'affiche par-dessus
	DebugAttribute = "MET_DebugArena", -- Studio : attribut LOCAL du joueur (voir ChestArenaController)
	-- Valeurs de la nuit du cycle (Config/DayLighting, DEC-082), jugée bien rendue au Play du 2026-12-10, sans brume.
	Lighting = table.freeze({
		ClockTime = 0.6,
		Brightness = 1,
		ExposureCompensation = 0.15,
		Ambient = Color3.fromHex("303A62"),
		OutdoorAmbient = Color3.fromHex("5A6AA4"),
		ColorShiftTop = Color3.fromHex("A8BCEE"),
		ColorShiftBottom = Color3.fromHex("34467A"),
		FogEnd = 100_000,
		AtmosphereDensity = 0,
		AtmosphereHaze = 0,
		AtmosphereGlare = 0,
		AtmosphereOffset = 0,
		BloomIntensity = 0.5,
		BloomSize = 24,
		BloomThreshold = 1.2,
	}),
	Reveal = table.freeze({
		ScreenHeight = 0.24, -- ≈ un quart de la hauteur de l'écran (proposition ui-ux : « taille raisonnable »)
		AboveCenter = 0.12, -- un peu au-dessus du centre (la carte de révélation est en bas, le titre en haut)
		MinItemStuds = 0.6,
	}),
}

for _, spec in Rarities.List do
	assert(ChestArena.Timings[spec.id] ~= nil, `[Config.ChestArena] durées absentes pour {spec.id}`)
	assert(ChestArena.ChestBody[spec.id] ~= nil, `[Config.ChestArena] coffre absent pour {spec.id}`)
	assert(ChestArena.Flash.peak[spec.id] ~= nil, `[Config.ChestArena] éclair absent pour {spec.id}`)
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

return table.freeze(ChestArena)
