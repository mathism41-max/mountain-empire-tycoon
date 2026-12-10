--!strict
-- Catalog (Config) : catalogue v7 de la collection : 115 objets de coffre, 4 Limited, 3 objets secrets, 1 récompense de progression (radio, DEC-107 C), 1 objet exclusif de la boutique Robux (motoneige « Pionnier », DEC-120) (identifiant, rareté, catégorie, emplacement, équipement, usage, capacité) et ORDRE FIGÉ de la sauvegarde (124 places). Propriétaire : lead-luau-developer (forme) ; liste : décision du créateur, valeurs : game-economy-designer.
--
-- Source : docs/design/COFFRES_V7.md (DEC-100 : aucun vêtement, 23 objets retirés et 31 ajoutés ; DEC-101 : radio et
-- affiche, seules capacités d'argent ; réponses du créateur du 2026-12-09 17:31 UTC : cadre « éclipse » au carnaval).
-- Capacités : §1.3 (voie B, DEC-097 points 14 et 20 : HORS COURSE seulement ; exceptions DEC-101 `ClientSpend` et
-- `Affluence`). Emplacements : MODELES_STATION annexe A (Types/Chest.SlotRanks). Vérifié par Utilities/LiveChecks.Catalog
-- (tests/unit/CollectionV6.spec, devenu le contrôle v7).
--
-- ORDRE FIGÉ (`Order`) : la POSITION d'un identifiant est sauvegardée (bits de la collection, Utilities/CollectionSave ;
-- 256 places au plus, Limits.SchemaMaxCatalog). L'ordre v7 (§11.1) a REMPLACÉ l'ordre v6 UNE SEULE FOIS (DEC-100) ; les
-- profils d'avant le schéma v23 sont convertis par Utilities/CatalogRemap.V6ToV7. Désormais : ne JAMAIS réordonner,
-- retirer ni renommer ; ajouter À LA FIN seulement (objets exclusifs, Limited des années suivantes, ajouts de saison).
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

-- Objet porté ou équipé (compagnon, glisse, effet, émote, titre, autocollant, aura, cadre, impact, habillage).
local function worn(id: string, rarity: string, category: string, equip: string, capability: Capability?): CatalogItem
	return table.freeze({
		id = id,
		rarity = rarity,
		category = category :: any,
		equip = equip,
		capability = capability,
	})
end

-- Objet du sac (v7 : Gadget, Gear, Potion ; Types/Chest.BagCategories).
local function bagged(
	id: string,
	rarity: string,
	category: string,
	use: Chest.UseKind,
	capability: Capability?
): CatalogItem
	return table.freeze({
		id = id,
		rarity = rarity,
		category = category :: any,
		use = use,
		capability = capability,
	})
end

local function gadget(id: string, rarity: string, use: Chest.UseKind, capability: Capability?): CatalogItem
	return bagged(id, rarity, "Gadget", use, capability)
end

-- ===== Objets de coffre (115) et Limited (4), COFFRES_V7 §1.3 et §11.1 (même ordre que ORDER) =====
local ITEMS: { CatalogItem } = table.freeze({
	-- Commun (28) : mobilier de la station et petits plaisirs ; capacité : compagnons et potion (palier 0).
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
	worn("ImpactPof", "Common", "Impact", "Impact"), -- visuel seulement (créateur, 16:35 UTC)
	-- Chocolat chaud de chance (§5.1) : +25 % de variantes, 10 min par tasse, 2 tasses au plus.
	bagged(
		"PotionLuckCocoa",
		"Common",
		"Potion",
		"Consumable",
		cap("VariantLuck", 0, { effectPct = 25, duration = 600, count = 2 })
	),
	-- Rare (18) : capacité : marmotte, luge et thermos seulement (palier 0).
	worn("PalMarmot", "Rare", "Companion", "Companion", cap("Fetch", 0)),
	worn("PalMarmotBeanie", "Rare", "Companion", "Companion", cap("Fetch", 0)),
	worn("RideSledWood", "Rare", "Ride", "Ride", cap("RideSpeed", 0, { speedPct = 5 })),
	worn("RideSledRed", "Rare", "Ride", "Ride", cap("RideSpeed", 0, { speedPct = 5 })),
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
	worn("SignCarvedWood", "Rare", "Skin", "SkinSigns"), -- panneaux de piste en bois gravé
	worn("AuraFrost", "Rare", "Aura", "Aura"),
	-- Thermos de vitesse (§5.2) : +10 % hors course, 10 min, cumul 30 min au plus.
	bagged("PotionSpeed", "Rare", "Potion", "Consumable", cap("SpeedBoost", 0, { speedPct = 10, duration = 600 })),
	-- Épique (25) : palier 1, confort (<= 20 studs, aucune téléportation).
	worn("PalOwlSnowy", "Epic", "Companion", "Companion", cap("NightLight", 1, { range = 24 })),
	worn("PalOwlLantern", "Epic", "Companion", "Companion", cap("NightLight", 1, { range = 24 })),
	worn("RideBoardPine", "Epic", "Ride", "Ride", cap("RideSpeed", 1, { speedPct = 10 })),
	worn("RideBoardCarved", "Epic", "Ride", "Ride", cap("RideSpeed", 1, { speedPct = 10 })),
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
	-- Habillages (§1.3) : apparence + capacité du JOUEUR, jamais la capacité de la remontée ni la satisfaction.
	worn("ChairWoodRetro", "Epic", "Skin", "SkinChair", cap("DuoRide", 1, { range = 10, count = 2 })),
	worn("ChairRed", "Epic", "Skin", "SkinChair", cap("DuoRide", 1, { range = 10, count = 2 })),
	worn("TBarFresco", "Epic", "Skin", "SkinTBar", cap("LiftPriority", 1)),
	worn("AuraFlurry", "Epic", "Aura", "Aura", cap("WalkSpeed", 1, { speedPct = 25 })), -- à pied, hors des pistes
	worn("AuraHearth", "Epic", "Aura", "Aura", cap("ClearView", 1)),
	worn(
		"SnowmobFlames",
		"Epic",
		"RideSkin",
		"SkinSnowmob",
		cap("Dash", 1, { speedPct = 10, duration = 3, cooldown = 30 })
	),
	worn("SkisAuroraPaint", "Epic", "RideSkin", "SkinSkis", cap("StarTrail", 1, { duration = 60 })),
	worn("ImpactSnowman", "Epic", "Impact", "Impact"),
	-- DEC-107 C : la radio (RadioVintage) SORT des coffres (liste REWARDS ci-dessous, donnée par la progression). Sa place
	-- d'Épique est tenue par la longue-vue en laiton (COFFRES_V7 §20.2) : même catégorie et même emplacement que la radio,
	-- capacité « point de rendez-vous » (comme BigFirLantern), aucun argent. Identifiant limité à 16 caractères
	-- (Limits.CatalogIdMaxLength). Son rang dans l'ordre figé est NEUF (123, ajouté à la fin) : le rang 69 de la radio
	-- n'est jamais réutilisé. Relecture QA m5 : renommée depuis l'identifiant provisoire « EpicPlaceholdV7 » AVANT tout
	-- profil réel (drapeaux Chests et ItemsV7 éteints : aucune sauvegarde ne porte le rang 123).
	placed("SpyglassBrass", "Epic", "Decor", "SmallDecor", cap("MeetPoint", 1)),
	-- Affiche (§5.3, DEC-101) : +20 % de clients pendant 15 min (facteur sur la recette « Customer »).
	bagged("PosterAdvert", "Epic", "Potion", "Consumable", cap("Affluence", 1, { effectPct = 20, duration = 900 })),
	bagged("GearPogo", "Epic", "Gear", "Hold", cap("PogoJump", 1, { effectPct = 200, range = 22 })),
	-- Légendaire (21) : palier 2, pratique et social (<= 60 studs, ou repère vu de toute la vallée).
	worn("PalFoxGold", "Legendary", "Companion", "Companion", cap("SecretScent", 2, { range = 120 })),
	worn("SkisGoldLeaf", "Legendary", "Ride", "Ride", cap("RideSpeed", 2, { speedPct = 15 })),
	worn("SkisIvoryGold", "Legendary", "Ride", "Ride", cap("RideSpeed", 2, { speedPct = 15 })),
	placed("StatueChamois", "Legendary", "Monument", "Monument", cap("SpawnPoint", 2, { cooldown = 120 })),
	placed("ClockAutomaton", "Legendary", "Monument", "Monument", cap("Gathering", 2)),
	placed("FirGoldStar", "Legendary", "Monument", "Monument", cap("Vigil", 2, { count = 8, duration = 600 })),
	placed("Carousel", "Legendary", "Monument", "Monument", cap("Seats", 2, { count = 6 })),
	worn("FireGolden", "Legendary", "Effect", "Effect", cap("HandFirework", 2, { cooldown = 600 })),
	worn("FireGoldComet", "Legendary", "Effect", "Effect", cap("HandFirework", 2, { cooldown = 600 })),
	worn("EmoteGoldRain", "Legendary", "Emote", "Emote", cap("GroupEmote", 2, { count = 6 })),
	worn("TitleKeeper", "Legendary", "Title", "Title", cap("FriendBeacon", 2, { range = 200 })),
	gadget("GadgetSkyLantern", "Legendary", "Instant", cap("Beacon", 2, { duration = 120 })),
	gadget("HornGold", "Legendary", "Instant", cap("MountainCall", 2, { duration = 15 })),
	gadget("LauncherGold", "Legendary", "Hold", cap("Launcher", 2, { range = 70, count = 3 })),
	worn("Groomer70s", "Legendary", "Skin", "SkinGroomer", cap("DuoRide", 2, { count = 2 })), -- couleurs rétro, pas d'or
	worn("AuraPolarStar", "Legendary", "Aura", "Aura", cap("RockClimb", 2, { range = 20 })),
	worn("SnowmobChrome", "Legendary", "RideSkin", "SkinSnowmob", cap("MountainCall", 2, { duration = 15 })),
	worn("ImpactAvalanche", "Legendary", "Impact", "Impact"), -- enfouit jusqu'au cou, 2 s au plus
	-- Train de luges (§1.3, §9) : +15 % hors course, convoi de 3 joueurs qui acceptent, +1 place de sac (perk BagSlot).
	worn(
		"RideSledTrain",
		"Legendary",
		"Ride",
		"Ride",
		cap("RideSpeed", 2, { speedPct = 15, count = 3, perks = { "Convoy", "BagSlot" } })
	),
	bagged("GearGrapple", "Legendary", "Gear", "Hold", cap("Grapple", 2, { range = 40, cooldown = 3 })),
	placed("SnowCannonGold", "Legendary", "Equipment", "SnowCannon", cap("SnowWear", 2, { effectPct = 40 })),
	-- Mythique (15) : palier 3, fort (toute la vallée ; recharge >= 5 min pour les effets de groupe).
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
	worn("LandEmber", "Mythic", "Effect", "Effect", cap("DoubleJump", 3)),
	gadget("GadgetTorch", "Mythic", "Hold", cap("Torch", 3, { range = 40 })),
	gadget("GadgetCompass", "Mythic", "Instant", cap("Compass", 3, { count = 3 })),
	gadget("LauncherEmber", "Mythic", "Hold", cap("Launcher", 3, { range = 90, count = 3 })),
	worn("GroomerGold", "Mythic", "Skin", "SkinGroomer", cap("GoldBeams", 3, { count = 3 })), -- 3 passagers
	worn("AuraBlizzard", "Mythic", "Aura", "Aura", cap("HighJump", 3, { effectPct = 25 })),
	worn("FrameEmberIce", "Mythic", "Frame", "Frame", cap("SummitSight", 3, { range = 60 })), -- couronne de braise et de glace
	worn("ImpactIceStatue", "Mythic", "Impact", "Impact"), -- la cible se brise, 2 s au plus
	bagged("GearParaglider", "Mythic", "Gear", "Hold", cap("Paraglide", 3, { range = 30, duration = 60 })),
	-- Divine (8) : palier 4, spectaculaire (tout le massif ; recharge >= 2 min pour les déplacements).
	worn("PalAuroraSpirit", "Divine", "Companion", "Companion", cap("Teleport", 4, { cooldown = 180 })), -- loup (point 26)
	worn(
		"SnowmobileAurora",
		"Divine",
		"Ride",
		"Ride",
		cap("RideSpeed", 4, { speedPct = 25, perks = { "Passenger", "Climb" } })
	),
	placed("AuroraSpire", "Divine", "Monument", "Monument", cap("SpireTeleport", 4, { cooldown = 120 })),
	gadget(
		"GadgetAuroraWand",
		"Divine",
		"Instant",
		cap("LightBridge", 4, { range = 20, duration = 15, cooldown = 60 })
	),
	gadget("LauncherAurora", "Divine", "Hold", cap("Launcher", 4, { range = 110, count = 3 })),
	-- Aurore boréale (§4) : 10 min pour tout le serveur, recharge 4 h par propriétaire ; jamais d'argent ni d'XP.
	gadget("SkyAurora", "Divine", "Instant", cap("AuroraBiome", 4, { duration = 600, cooldown = 14_400 })),
	worn("FrameAurora", "Divine", "Frame", "Frame", cap("RenownBeacon", 4, { cooldown = 180 })),
	bagged(
		"GearAuroraBoard",
		"Divine",
		"Gear",
		"Hold",
		cap("Flight", 4, { range = 150, duration = 180, cooldown = 60 })
	),
	-- Limited (4) : événements, au niveau Légendaire au moins (palier 2) ; jamais en coffre, en vitrine ni à l'atelier.
	gadget("LtdNoelLauncher", "Limited", "Hold", cap("Launcher", 2, { range = 70, count = 3 })),
	placed("LtdNoelSleigh", "Limited", "Monument", "Monument", cap("Seats", 2, { count = 4 })),
	placed("LtdCarnivalFloat", "Limited", "Monument", "Monument", cap("Parade", 2, { count = 4 })),
	-- Cadre « éclipse » (noir caméléon) : gagné au carnaval (créateur, 2026-12-09 17:31 UTC).
	worn("LtdFrameEclipse", "Limited", "Frame", "Frame", cap("GuideFollow", 2, { range = 20 })),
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

-- ===== Récompenses de progression (DEC-107 C) : objets du catalogue donnés par le jeu, JAMAIS tirés en coffre =====
-- Hors des coffres, de la vitrine, de l'atelier et des éclats (absents de ITEMS, donc de Config/EconomyShop.Items) ;
-- présents dans BY_ID (possession, pose, capacité) et dans l'ordre figé à leur rang d'origine (un joueur qui possédait
-- déjà la radio la garde : même bit). Don : Services/ItemsV7Service (palier Config/EconomyShop.Radio.GrantTier).
local REWARDS: { CatalogItem } = table.freeze({
	-- Radio (§7, DEC-101, validée par le créateur 17:31 UTC) : +10 % sur ce que paient les clients, dès qu'on la possède
	-- (valeur : Config/EconomyShop.Radio.ClientPct). Rang 69 de l'ordre figé, gardé.
	placed("RadioVintage", "Epic", "Decor", "SmallDecor", cap("ClientSpend", 1, { effectPct = 10 })),
})

-- ===== Objets EXCLUSIFS de la boutique Robux (DEC-118, DEC-120) : donnés par un achat, JAMAIS tirés en coffre =====
-- Hors des coffres, de la vitrine, de l'atelier et des éclats (absents de ITEMS, donc de Config/EconomyShop.Items) ;
-- présents dans BY_ID (possession, équipement, capacité) et dans l'ordre figé, à la fin. Contrôlés par
-- Utilities/LiveChecks.Catalog comme un objet de leur rareté, jamais comptés dans ItemsPerRarity.
-- Don : Services/RobuxShopService (RobuxShopRules.GrantPack, Config/Monetization.Pack.SledItemId).
local EXCLUSIVES: { CatalogItem } = table.freeze({
	-- DEC-120 : motoneige « Pionnier », version Divine du pack « Pionnier » (rouge et bois), conduisible tout de suite
	-- (Config/Snowmobile.Unlock.ItemEquips : habillage "SkinSnowmob"). Capacité VISUELLE seulement (traînée d'étoiles,
	-- palier 4 exigé par le point 20 pour une Divine) : aucun avantage de jeu vendu contre des Robux (DEC-107).
	-- Rendu de l'habillage : recoloration rouge et bois des pièces du modèle de motoneige (Config/Snowmobile.Skins,
	-- SnowmobileRules.SkinOf ; relecture QA B-2, 2026-12-10), couleurs à valider par l'Art en Play.
	worn("SnowmobPioneer", "Divine", "RideSkin", "SkinSnowmob", cap("StarTrail", 4, { duration = 60 })),
})

-- ===== ORDRE FIGÉ v7 de la sauvegarde (COFFRES_V7 §11.1 ; ajouter À LA FIN seulement) =====
local ORDER: { string } = table.freeze({
	-- 1 à 28 : Commun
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
	"ImpactPof",
	"PotionLuckCocoa",
	-- 29 à 46 : Rare
	"PalMarmot",
	"PalMarmotBeanie",
	"RideSledWood",
	"RideSledRed",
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
	"SignCarvedWood",
	"AuraFrost",
	"PotionSpeed",
	-- 47 à 71 : Épique
	"PalOwlSnowy",
	"PalOwlLantern",
	"RideBoardPine",
	"RideBoardCarved",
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
	"ChairWoodRetro",
	"ChairRed",
	"TBarFresco",
	"AuraFlurry",
	"AuraHearth",
	"SnowmobFlames",
	"SkisAuroraPaint",
	"ImpactSnowman",
	"RadioVintage",
	"PosterAdvert",
	"GearPogo",
	-- 72 à 92 : Légendaire
	"PalFoxGold",
	"SkisGoldLeaf",
	"SkisIvoryGold",
	"StatueChamois",
	"ClockAutomaton",
	"FirGoldStar",
	"Carousel",
	"FireGolden",
	"FireGoldComet",
	"EmoteGoldRain",
	"TitleKeeper",
	"GadgetSkyLantern",
	"HornGold",
	"LauncherGold",
	"Groomer70s",
	"AuraPolarStar",
	"SnowmobChrome",
	"ImpactAvalanche",
	"RideSledTrain",
	"GearGrapple",
	"SnowCannonGold",
	-- 93 à 107 : Mythique
	"PalChamoisEmber",
	"RideDogSled",
	"Montgolfiere",
	"BrazierSummit",
	"ForgeEmber",
	"SnowWheel",
	"LandEmber",
	"GadgetTorch",
	"GadgetCompass",
	"LauncherEmber",
	"GroomerGold",
	"AuraBlizzard",
	"FrameEmberIce",
	"ImpactIceStatue",
	"GearParaglider",
	-- 108 à 115 : Divine
	"PalAuroraSpirit",
	"SnowmobileAurora",
	"AuroraSpire",
	"GadgetAuroraWand",
	"LauncherAurora",
	"SkyAurora",
	"FrameAurora",
	"GearAuroraBoard",
	-- 116 à 119 : Limited (1re année)
	"LtdNoelLauncher",
	"LtdNoelSleigh",
	"LtdCarnivalFloat",
	"LtdFrameEclipse",
	-- 120 à 122 : objets secrets
	"SecretLantern",
	"SecretSnowGlobe",
	"SecretIceKey",
	-- 123 : DEC-107 C, longue-vue en laiton (COFFRES_V7 §20.2), Épique qui tient la place de la radio dans les coffres
	-- (la radio garde le 69).
	"SpyglassBrass",
	-- 124 : DEC-120, motoneige « Pionnier » (Divine, exclusive au pack « Pionnier »).
	"SnowmobPioneer",
	-- Suite : objets exclusifs (chapitres, visiteurs légendaires, courses), Limited des années suivantes : ICI.
})

-- Index (identifiant -> position dans ORDER, identifiant -> fiche).
local INDEX: { [string]: number } = {}
for position, id in ORDER do
	INDEX[id] = position
end
table.freeze(INDEX)
local BY_ID: { [string]: CatalogItem } = {}
for _, list in { ITEMS, SECRETS, REWARDS, EXCLUSIVES } do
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
local REWARD_IDS: { [string]: boolean } = {}
for _, entry in REWARDS do
	REWARD_IDS[entry.id] = true
end
table.freeze(REWARD_IDS)
local EXCLUSIVE_IDS: { [string]: boolean } = {}
for _, entry in EXCLUSIVES do
	EXCLUSIVE_IDS[entry.id] = true
end
table.freeze(EXCLUSIVE_IDS)

-- Noms de REPLI (relecture QA m5) : affichés tant que UI/Strings (ui-ux, propriétaire des noms) n'a pas le sien ; jamais
-- l'identifiant brut à l'écran pour un objet de cette liste. Les noms définitifs restent dans Strings.Collection.Items.
local FALLBACK_NAMES: { [string]: string } = table.freeze({
	SpyglassBrass = "Longue-vue en laiton",
	SnowmobPioneer = "Motoneige Pionnier",
})

return table.freeze({
	Items = ITEMS,
	Secrets = SECRETS,
	SecretIds = SECRET_IDS,
	Rewards = REWARDS,
	RewardIds = REWARD_IDS,
	Exclusives = EXCLUSIVES,
	ExclusiveIds = EXCLUSIVE_IDS,
	Order = ORDER,
	Index = INDEX,
	ById = BY_ID,
	FallbackNames = FALLBACK_NAMES,
})
