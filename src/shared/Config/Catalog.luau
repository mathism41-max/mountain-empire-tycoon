--!strict
-- Catalog (Config) : catalogue v6 de la collection : 106 objets de coffre, 4 Limited, 3 objets secrets (identifiant, rareté, catégorie, emplacement, équipement, usage, capacité) et ORDRE FIGÉ de la sauvegarde. Propriétaire : lead-luau-developer (forme) ; liste : décision du créateur, valeurs : game-economy-designer.
--
-- Source : docs/design/ECONOMIE_BOUTIQUE_V2.md §17.4 (liste v6 validée, DEC-097 points 21, 22, 25 et 26 : Hermine
-- `PalStoat` à la place du lagopède moucheté, « Couronne des cimes », « Salle de glace »). Capacités : §17.4 et §17.5
-- (voie B, points 14, 15 et 20 : HORS COURSE seulement, jamais d'argent, d'XP ni de réputation). Emplacements :
-- MODELES_STATION annexe A (Types/Chest.SlotRanks). Vérifié par Utilities/LiveChecks.Catalog (tests/unit/CollectionV6.spec).
--
-- ORDRE FIGÉ (`Order`) : la POSITION d'un identifiant est sauvegardée (bits de la collection, Utilities/CollectionSave ;
-- 256 places au plus, Limits.SchemaMaxCatalog). Ne JAMAIS réordonner, retirer ni renommer : ajouter À LA FIN seulement
-- (objets exclusifs, Limited des années suivantes, ajouts de saison). Un objet retiré du jeu garde sa place.
-- Les noms affichés vivent dans UI/Strings (ui-ux), pas ici.

local Chest = require(script.Parent.Parent.Types.Chest)

type CatalogItem = Chest.CatalogItem
type Capability = Chest.Capability

export type CapabilityFields = {
	speedPct: number?,
	effectPct: number?,
	range: number?,
	cooldown: number?,
	duration: number?,
	count: number?,
	perks: { string }?,
}

local function cap(kind: string, tier: number, fields: CapabilityFields?): Capability
	local f: CapabilityFields = fields or {}
	return table.freeze({
		kind = kind,
		tier = tier,
		speedPct = f.speedPct,
		effectPct = f.effectPct,
		range = f.range,
		cooldown = f.cooldown,
		duration = f.duration,
		count = f.count,
		perks = if f.perks then table.freeze(table.clone(f.perks)) else nil,
	})
end

-- Objet posé (décor, façade, monument) sur un type d'emplacement.
local function placed(id: string, rarity: string, category: string, slot: string, capability: Capability?): CatalogItem
	return table.freeze({
		id = id,
		rarity = rarity,
		category = category :: any,
		slot = slot,
		capability = capability,
	})
end

-- Objet porté ou équipé (compagnon, glisse, tenue, effet, émote, titre, pin's).
local function worn(id: string, rarity: string, category: string, equip: string, capability: Capability?): CatalogItem
	return table.freeze({
		id = id,
		rarity = rarity,
		category = category :: any,
		equip = equip,
		capability = capability,
	})
end

-- Objet à utiliser (sac).
local function gadget(id: string, rarity: string, use: Chest.UseKind, capability: Capability?): CatalogItem
	return table.freeze({
		id = id,
		rarity = rarity,
		category = "Gadget" :: any,
		use = use,
		capability = capability,
	})
end

-- ===== Objets de coffre (106) et Limited (4), §17.4 =====
local ITEMS: { CatalogItem } = table.freeze({
	-- Commun (30) : mobilier de la station et petits plaisirs ; capacité : compagnons seulement (point 15).
	worn("PalPtarmigan", "Common", "Companion", "Companion", cap("Follow", 0)),
	worn("PalStoat", "Common", "Companion", "Companion", cap("Follow", 0)), -- Hermine (DEC-097 point 26)
	placed("BenchCastIron", "Common", "Decor", "Bench"),
	placed("LampCrown", "Common", "Decor", "Lamp"),
	placed("PathLightLantern", "Common", "Decor", "PathLight"),
	placed("LightsGolden", "Common", "Decor", "Garland"),
	placed("DeckchairPlaid", "Common", "Decor", "Deckchair"),
	placed("ParasolStripe", "Common", "Decor", "Parasol"),
	placed("FlagGold", "Common", "Decor", "Flag"),
	placed("ArchLantern", "Common", "Decor", "Arch"),
	placed("SkiRackPainted", "Common", "Decor", "SmallDecor"),
	placed("FirRibbon", "Common", "Decor", "Fir"),
	placed("RentalShutRed", "Common", "Facade", "Facade"),
	placed("CafeAwnStripe", "Common", "Facade", "Facade"),
	placed("RestoChalet", "Common", "Facade", "Facade"),
	placed("InnGoldSign", "Common", "Facade", "Facade"),
	worn("PinFlake", "Common", "Trinket", "Badge"),
	worn("PinChamois", "Common", "Trinket", "Badge"),
	worn("PinChairlift", "Common", "Trinket", "Badge"),
	worn("PinEdelweiss", "Common", "Trinket", "Badge"),
	worn("StickerPeak", "Common", "Trinket", "Badge"),
	worn("StickerGroomer", "Common", "Trinket", "Badge"),
	worn("StickerCocoa", "Common", "Trinket", "Badge"),
	worn("StickerHeart", "Common", "Trinket", "Badge"),
	worn("EmoteWave", "Common", "Emote", "Emote"),
	worn("EmoteThumb", "Common", "Emote", "Emote"),
	worn("EmoteRubHands", "Common", "Emote", "Emote"),
	worn("TitleSunday", "Common", "Title", "Title"),
	worn("TitleMarmot", "Common", "Title", "Title"),
	worn("TitleCocoa", "Common", "Title", "Title"),
	-- Rare (24) : laine, cuir, toile et neige ; capacité : marmotte et luge seulement (point 15).
	worn("PalMarmot", "Rare", "Companion", "Companion", cap("Fetch", 0)),
	worn("PalMarmotBeanie", "Rare", "Companion", "Companion", cap("Fetch", 0)),
	worn("RideSledWood", "Rare", "Ride", "Ride", cap("RideSpeed", 0, { speedPct = 5 })),
	worn("RideSledRed", "Rare", "Ride", "Ride", cap("RideSpeed", 0, { speedPct = 5 })),
	worn("BeaniePompom", "Rare", "Outfit", "Head"),
	worn("BeanieNordic", "Rare", "Outfit", "Head"),
	worn("BeanieEarflap", "Rare", "Outfit", "Head"),
	worn("ScarfStripe", "Rare", "Outfit", "Neck"),
	worn("ScarfTartan", "Rare", "Outfit", "Neck"),
	worn("MittensKnit", "Rare", "Outfit", "Hands"),
	worn("MittensLeather", "Rare", "Outfit", "Hands"),
	worn("GogglesRetro", "Rare", "Outfit", "Face"),
	worn("GogglesAmber", "Rare", "Outfit", "Face"),
	worn("TrailFlakes", "Rare", "Effect", "Effect"),
	worn("TrailBlueMist", "Rare", "Effect", "Effect"),
	worn("TrailStars", "Rare", "Effect", "Effect"),
	worn("DanceChamois", "Rare", "Emote", "Emote"),
	worn("DanceWaltz", "Rare", "Emote", "Emote"),
	worn("DanceJig", "Rare", "Emote", "Emote"),
	gadget("GadgetThermos", "Rare", "Instant"), -- on boit : vapeur, aucun effet
	gadget("GadgetShovel", "Rare", "Instant"), -- petit mur de neige décoratif 30 s, sans collision pour les autres
	placed("SnowmanSkier", "Rare", "Decor", "Snowman"),
	placed("SnowmanFamily", "Rare", "Decor", "Snowman"),
	placed("BigFirWool", "Rare", "Decor", "BigFir"),
	-- Épique (18) : palier 1, confort (<= 20 studs, aucune téléportation).
	worn("PalOwlSnowy", "Epic", "Companion", "Companion", cap("NightLight", 1, { range = 24 })),
	worn("PalOwlLantern", "Epic", "Companion", "Companion", cap("NightLight", 1, { range = 24 })),
	worn("RideBoardPine", "Epic", "Ride", "Ride", cap("RideSpeed", 1, { speedPct = 10 })),
	worn("RideBoardCarved", "Epic", "Ride", "Ride", cap("RideSpeed", 1, { speedPct = 10 })),
	worn("HatFur", "Epic", "Outfit", "Head", cap("ClearView", 1)),
	worn("PackGuide", "Epic", "Outfit", "Back", cap("BagSlot", 1, { count = 1 })),
	worn("PackSnowshoe", "Epic", "Outfit", "Back", cap("WalkSpeed", 1, { speedPct = 25 })), -- hors des pistes
	worn("PackIceAxe", "Epic", "Outfit", "Back", cap("RockClimb", 1)),
	worn("SprayIce", "Epic", "Effect", "Effect", cap("IceEdge", 1, { effectPct = 30 })),
	worn("SprayStars", "Epic", "Effect", "Effect", cap("StarTrail", 1, { duration = 60 })),
	worn("EmoteCocoa", "Epic", "Emote", "Emote", cap("DuoEmote", 1, { range = 10, count = 2 })),
	worn("EmoteSnowman", "Epic", "Emote", "Emote", cap("Marker", 1, { duration = 300 })),
	gadget("GadgetCamera", "Epic", "Instant", cap("PhotoMode", 1, { range = 30 })),
	gadget("GadgetCowbell", "Epic", "Instant", cap("Call", 1, { range = 60, duration = 10 })),
	gadget("LauncherPine", "Epic", "Hold", cap("Launcher", 1, { range = 70, count = 1 })),
	placed("IglooLantern", "Epic", "Decor", "Igloo", cap("Shelter", 1, { count = 4, duration = 300 })),
	placed("IglooForged", "Epic", "Decor", "Igloo", cap("Shelter", 1, { count = 4, duration = 300 })),
	placed("BigFirLantern", "Epic", "Decor", "BigFir", cap("MeetPoint", 1)),
	-- Légendaire (16) : palier 2, pratique et social (<= 60 studs, ou repère vu de toute la vallée).
	worn("PalFoxGold", "Legendary", "Companion", "Companion", cap("SecretScent", 2, { range = 120 })),
	worn("SkisGoldLeaf", "Legendary", "Ride", "Ride", cap("RideSpeed", 2, { speedPct = 15 })),
	worn("SkisIvoryGold", "Legendary", "Ride", "Ride", cap("RideSpeed", 2, { speedPct = 15 })),
	placed("StatueChamois", "Legendary", "Monument", "Monument", cap("SpawnPoint", 2, { cooldown = 120 })),
	placed("ClockAutomaton", "Legendary", "Monument", "Monument", cap("Gathering", 2)),
	placed("FirGoldStar", "Legendary", "Monument", "Monument", cap("Vigil", 2, { count = 8, duration = 600 })),
	placed("Carousel", "Legendary", "Monument", "Monument", cap("Seats", 2, { count = 6 })),
	worn("CoatLoden", "Legendary", "Outfit", "Body", cap("GuideFollow", 2, { range = 20 })),
	worn("HatTyrol", "Legendary", "Outfit", "Head", cap("HighJump", 2, { effectPct = 25 })),
	worn("FireGolden", "Legendary", "Effect", "Effect", cap("HandFirework", 2, { cooldown = 600 })),
	worn("FireGoldComet", "Legendary", "Effect", "Effect", cap("HandFirework", 2, { cooldown = 600 })),
	worn("EmoteGoldRain", "Legendary", "Emote", "Emote", cap("GroupEmote", 2, { count = 6 })),
	worn("TitleKeeper", "Legendary", "Title", "Title", cap("FriendBeacon", 2, { range = 200 })),
	gadget("GadgetSkyLantern", "Legendary", "Instant", cap("Beacon", 2, { duration = 120 })),
	gadget("HornGold", "Legendary", "Instant", cap("MountainCall", 2, { duration = 15 })),
	gadget("LauncherGold", "Legendary", "Hold", cap("Launcher", 2, { range = 70, count = 3 })),
	-- Mythique (12) : palier 3, fort (toute la vallée ; recharge >= 5 min pour les effets de groupe).
	worn(
		"PalChamoisEmber",
		"Mythic",
		"Companion",
		"Companion",
		cap("Dash", 3, { speedPct = 20, duration = 2, cooldown = 15 })
	),
	worn("RideDogSled", "Mythic", "Ride", "Ride", cap("RideSpeed", 3, { speedPct = 20, perks = { "Passenger" } })),
	placed(
		"Montgolfiere",
		"Mythic",
		"Monument",
		"Monument",
		cap("Balloon", 3, { count = 4, range = 60, duration = 120 })
	),
	placed("BrazierSummit", "Mythic", "Monument", "Monument", cap("GatherTeleport", 3, { cooldown = 300 })),
	placed(
		"ForgeEmber",
		"Mythic",
		"Monument",
		"Monument",
		cap("Sharpen", 3, { speedPct = 10, range = 20, duration = 600, cooldown = 3_600 })
	),
	placed("SnowWheel", "Mythic", "Monument", "Monument", cap("Seats", 3, { count = 6 })),
	worn("CrownRockCrystal", "Mythic", "Outfit", "Head", cap("SummitSight", 3, { range = 60 })), -- Couronne des cimes
	worn("BootsEmber", "Mythic", "Outfit", "Feet", cap("WalkSpeed", 3, { speedPct = 25 })),
	worn("LandEmber", "Mythic", "Effect", "Effect", cap("DoubleJump", 3)),
	gadget("GadgetTorch", "Mythic", "Hold", cap("Torch", 3, { range = 40 })),
	gadget("GadgetCompass", "Mythic", "Instant", cap("Compass", 3, { count = 3 })),
	gadget("LauncherEmber", "Mythic", "Hold", cap("Launcher", 3, { range = 90, count = 3 })),
	-- Divine (6) : palier 4, spectaculaire (tout le massif ; recharge >= 2 min pour les déplacements).
	worn("PalAuroraSpirit", "Divine", "Companion", "Companion", cap("Teleport", 4, { cooldown = 180 })), -- loup (point 26)
	worn(
		"SnowmobileAurora",
		"Divine",
		"Ride",
		"Ride",
		cap("RideSpeed", 4, { speedPct = 25, perks = { "Passenger", "Climb" } })
	),
	placed("AuroraSpire", "Divine", "Monument", "Monument", cap("SpireTeleport", 4, { cooldown = 120 })),
	worn("CapeAurora", "Divine", "Outfit", "Back", cap("Glide", 4, { duration = 6 })),
	gadget(
		"GadgetAuroraWand",
		"Divine",
		"Instant",
		cap("LightBridge", 4, { range = 20, duration = 15, cooldown = 60 })
	),
	gadget("LauncherAurora", "Divine", "Hold", cap("Launcher", 4, { range = 110, count = 3 })),
	-- Limited (4) : événements, au niveau Légendaire au moins (palier 2) ; jamais en coffre, en vitrine ni à l'atelier.
	gadget("LtdNoelLauncher", "Limited", "Hold", cap("Launcher", 2, { range = 70, count = 3 })),
	placed("LtdNoelSleigh", "Limited", "Monument", "Monument", cap("Seats", 2, { count = 4 })),
	worn("LtdCarnivalMask", "Limited", "Outfit", "Face", cap("GroupEmote", 2, { count = 8 })),
	placed("LtdCarnivalFloat", "Limited", "Monument", "Monument", cap("Parade", 2, { count = 4 })),
})

-- ===== Objets secrets (3), §17.9 : hors coffres de rareté, ni vitrine, ni atelier, ni éclats ; une fois chacun =====
-- Rareté d'AFFICHAGE "Divine" (apparence au niveau Divine au moins) ; jamais dans le tirage d'une rareté.
local SECRETS: { CatalogItem } = table.freeze({
	gadget("SecretLantern", "Divine", "Hold", cap("Lantern", 4, { range = 20 })),
	gadget(
		"SecretSnowGlobe",
		"Divine",
		"Instant",
		cap("SnowGlobe", 4, { speedPct = 10, duration = 600, cooldown = 7_200, count = 5 })
	),
	gadget("SecretIceKey", "Divine", "Instant", cap("IceKey", 4, { count = 5 })),
})

-- ===== ORDRE FIGÉ de la sauvegarde (ajouter À LA FIN seulement) =====
local ORDER: { string } = table.freeze({
	-- 1 à 30 : Commun
	"PalPtarmigan",
	"PalStoat",
	"BenchCastIron",
	"LampCrown",
	"PathLightLantern",
	"LightsGolden",
	"DeckchairPlaid",
	"ParasolStripe",
	"FlagGold",
	"ArchLantern",
	"SkiRackPainted",
	"FirRibbon",
	"RentalShutRed",
	"CafeAwnStripe",
	"RestoChalet",
	"InnGoldSign",
	"PinFlake",
	"PinChamois",
	"PinChairlift",
	"PinEdelweiss",
	"StickerPeak",
	"StickerGroomer",
	"StickerCocoa",
	"StickerHeart",
	"EmoteWave",
	"EmoteThumb",
	"EmoteRubHands",
	"TitleSunday",
	"TitleMarmot",
	"TitleCocoa",
	-- 31 à 54 : Rare
	"PalMarmot",
	"PalMarmotBeanie",
	"RideSledWood",
	"RideSledRed",
	"BeaniePompom",
	"BeanieNordic",
	"BeanieEarflap",
	"ScarfStripe",
	"ScarfTartan",
	"MittensKnit",
	"MittensLeather",
	"GogglesRetro",
	"GogglesAmber",
	"TrailFlakes",
	"TrailBlueMist",
	"TrailStars",
	"DanceChamois",
	"DanceWaltz",
	"DanceJig",
	"GadgetThermos",
	"GadgetShovel",
	"SnowmanSkier",
	"SnowmanFamily",
	"BigFirWool",
	-- 55 à 72 : Épique
	"PalOwlSnowy",
	"PalOwlLantern",
	"RideBoardPine",
	"RideBoardCarved",
	"HatFur",
	"PackGuide",
	"PackSnowshoe",
	"PackIceAxe",
	"SprayIce",
	"SprayStars",
	"EmoteCocoa",
	"EmoteSnowman",
	"GadgetCamera",
	"GadgetCowbell",
	"LauncherPine",
	"IglooLantern",
	"IglooForged",
	"BigFirLantern",
	-- 73 à 88 : Légendaire
	"PalFoxGold",
	"SkisGoldLeaf",
	"SkisIvoryGold",
	"StatueChamois",
	"ClockAutomaton",
	"FirGoldStar",
	"Carousel",
	"CoatLoden",
	"HatTyrol",
	"FireGolden",
	"FireGoldComet",
	"EmoteGoldRain",
	"TitleKeeper",
	"GadgetSkyLantern",
	"HornGold",
	"LauncherGold",
	-- 89 à 100 : Mythique
	"PalChamoisEmber",
	"RideDogSled",
	"Montgolfiere",
	"BrazierSummit",
	"ForgeEmber",
	"SnowWheel",
	"CrownRockCrystal",
	"BootsEmber",
	"LandEmber",
	"GadgetTorch",
	"GadgetCompass",
	"LauncherEmber",
	-- 101 à 106 : Divine
	"PalAuroraSpirit",
	"SnowmobileAurora",
	"AuroraSpire",
	"CapeAurora",
	"GadgetAuroraWand",
	"LauncherAurora",
	-- 107 à 110 : Limited (1re année)
	"LtdNoelLauncher",
	"LtdNoelSleigh",
	"LtdCarnivalMask",
	"LtdCarnivalFloat",
	-- 111 à 113 : objets secrets
	"SecretLantern",
	"SecretSnowGlobe",
	"SecretIceKey",
	-- Suite : objets exclusifs (chapitres, visiteurs légendaires, courses), Limited des années suivantes : ICI.
})

-- Index (identifiant -> position dans ORDER, identifiant -> fiche).
local INDEX: { [string]: number } = {}
for position, id in ORDER do
	INDEX[id] = position
end
table.freeze(INDEX)
local BY_ID: { [string]: CatalogItem } = {}
for _, list in { ITEMS, SECRETS } do
	for _, entry in list do
		BY_ID[entry.id] = entry
	end
end
table.freeze(BY_ID)
local SECRET_IDS: { [string]: boolean } = {}
for _, entry in SECRETS do
	SECRET_IDS[entry.id] = true
end
table.freeze(SECRET_IDS)

return table.freeze({
	Items = ITEMS,
	Secrets = SECRETS,
	SecretIds = SECRET_IDS,
	Order = ORDER,
	Index = INDEX,
	ById = BY_ID,
})
