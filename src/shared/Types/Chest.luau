--!strict
-- Chest (types) : contrats des coffres de collection (achetés en euros du jeu ou gagnés), de la garantie (pitié) par genre de coffre, du stock par genre et de l'atelier d'éclats (DEC-089 à DEC-091, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/EconomyShop (recopiées de docs/design/ECONOMIE_BOUTIQUE_V2.md §2 et §10). Règles :
-- Utilities/ChestRules (lot G3). Service prévu : Services/ChestService (lot G3, drapeau Config/Features.Chests).
-- Plan : docs/gemini/PLAN_INTEGRATION_V2.md §3.
--
-- Règles non négociables (rappel) :
-- - Aucun effet sur l'argent, la recette, la réputation ni l'XP (D11). Un décor de coffre posé donne exactement la
--   beauté de sa base (DEC-098). Voie B (DEC-097 points 14 et 20) : glisse, compagnons et objets Épique et plus ont une
--   capacité (vitesse, portée, recharge) HORS COURSE seulement ; égalité en course.
-- - Mêmes chances et même compteur de pitié pour un coffre gagné ou acheté du même genre.
-- - Tirage fait par le serveur AVANT l'animation ; le client ne reçoit que le résultat (Notice).
-- - Achat : « tout calculer sur une COPIE (pitié, objet), puis TryDebit("Chest"), puis écrire » sans yield ; filet :
--   EconomyService.IssuePurchaseRefundPayer("Chest") si l'écriture échoue après le débit.
-- - Stock de coffres gagnés : "Pine" dans `collection.chests` (v8, inchangé) ; "Alpine", "Summit", "Glow" dans le
--   champ v16 `chestStock` (Utilities/LiveSave). Ouverture d'un coffre du stock : Remote ChestOpenKind(kind).

local Alpha = require(script.Parent.Alpha)

export type CosmeticRarity = Alpha.CosmeticRarity

-- Genre de coffre (publié au client et clé de la Config : ne jamais renommer). "Glow" : coffre de l'aurore (DEC-091,
-- identifiant choisi par le créateur ; nom affiché « coffre de l'aurore »).
export type ChestKind = "Pine" | "Alpine" | "Summit" | "Glow"

-- Chances d'un coffre en dix-millièmes ENTIERS (somme = 10 000), par rareté. Une rareté absente = 0.
export type ChestOdds = { [CosmeticRarity]: number }

-- Garantie (pitié) : au `nth`-ième coffre de CE genre sans la rareté `floor` ou mieux, la rareté est tirée parmi les
-- raretés >= floor (chances relatives) ; le compteur repart à 0 dès que floor ou mieux sort (ECONOMIE_BOUTIQUE_V2 §2.4).
export type PityRule = { floor: CosmeticRarity, nth: number }

-- Mise en vente (le coffre peut être REÇU avant) : skiers = N-ième client (stats.skiersWelcomed) ; hotelDone = hôtel
-- fini (V1Rules). Les deux conditions sont cumulées (0 / false = sans condition).
export type ChestUnlock = { skiers: number, hotelDone: boolean }

-- Genre de coffre (Config/EconomyShop.Chests, ordre ChestKindList). price : CENTIMES entiers > 0.
export type ChestSpec = {
	kind: ChestKind,
	price: number,
	unlock: ChestUnlock,
	odds: ChestOdds,
	pity: { PityRule }, -- ordre croissant de nth et de floor ; 2 règles au plus
}

-- Champ v16 `chestPity` (propriétaire prévu : ChestService) : un compteur par règle de pitié, dans l'ordre des genres
-- (ChestKindList) puis des règles (7 compteurs au lancement). Entiers 0..Limits.SchemaMaxChestPity.
export type ChestPity = { number }

-- Champ v16 `chestStock` : coffres gagnés non ouverts des genres StockKinds ("Alpine", "Summit", "Glow"), même
-- ordre. Entiers 0..Limits.SchemaMaxChests. Les coffres en pin restent dans `collection.chests`.
export type ChestStock = { number }

-- Catégorie d'un objet (pages d'album par catégorie). Identifiants publiés. Liste v6 (DEC-097 points 21 et 22,
-- ECONOMIE_BOUTIQUE_V2 §17.2) : 11 catégories. "Sign" (« Enseignes ») n'existe plus : les enseignes sont des façades.
-- Renommage SANS risque : le nom de catégorie n'est jamais sauvegardé (l'album garde l'INDICE de sa page, et aucun
-- profil n'a de page récupérée : drapeau Shop éteint depuis le lot G1, vérifié le 2026-12-09).
export type CatalogCategory =
	"Decor"
	| "Facade"
	| "Outfit"
	| "Ride"
	| "Effect"
	| "Companion"
	| "Gadget"
	| "Monument"
	| "Emote"
	| "Title"
	| "Trinket"

-- Type d'emplacement de décor (docs/design/MODELES_STATION.md annexe A, DEC-098 ; identifiants exacts). Un objet de
-- décor, de façade ou de monument ne se pose que sur un emplacement de son type ; il donne la beauté de sa base.
export type DecorSlotType = string

-- Emplacement d'équipement d'un objet porté (DEC-097 point 20, §17.8 règle 4 : une seule capacité par emplacement).
-- L'ordre de EquipSlotList est SAUVEGARDÉ (champ `eq` de la collection, Utilities/CollectionSave) : ajouter à la fin.
export type EquipSlot = string

-- Manière d'utiliser un objet du sac (docs/ui/SAC_ET_REVELATION.md §1.2) : "Instant" (l'effet part) ou "Hold" (en
-- main : 1re pression prend, 2e range ; lance-boules).
export type UseKind = "Instant" | "Hold"

-- Capacité d'un objet (DEC-097 points 14, 15 et 20 ; voie B). Données GÉNÉRIQUES lues par les services des capacités
-- (aucun ne lit d'argent, d'XP ni de réputation : tests/unit/CollectionV6.spec). tier : palier = rang de la rareté
-- (Épique 1, Légendaire 2, Mythique 3, Divine 4 ; Limited et objets secrets : au moins 2) ; 0 = exceptions du point 15
-- (lagopède, hermine, marmotte, luge). Champs absents = sans objet.
export type Capability = {
	kind: string, -- liste fermée CapabilityKinds
	tier: number,
	speedPct: number?, -- bonus de vitesse HORS COURSE en % (glisse, à pied, élan, affûtage, neige de la boule)
	effectPct: number?, -- autre pourcentage (hauteur de saut, vitesse perdue en moins au virage)
	range: number?, -- studs
	cooldown: number?, -- s (horloge du serveur)
	duration: number?, -- s
	count: number?, -- places, boules par tir, coffres cachés…
	perks: { string }?, -- capacités de glisse (Types/Ride.Abilities : "Passenger", "Climb")
}

-- Objet du catalogue de collection (Config/Catalog : objets de coffre, Limited, objets secrets). id :
-- Utilities/AlphaSave.IsCatalogId (<= 16 caractères) ; sa position dans Config/Catalog.Order est SAUVEGARDÉE (bits de
-- la collection) : ne jamais renommer ni réordonner. slot : type d'emplacement (décor, façade, monument) ; equip :
-- emplacement d'équipement (porté) ; use : objet du sac (catégorie Gadget) ; capability : DEC-097 point 20.
export type CatalogItem = {
	id: string,
	rarity: CosmeticRarity,
	category: CatalogCategory,
	slot: DecorSlotType?,
	equip: EquipSlot?,
	use: UseKind?,
	capability: Capability?,
}

-- Base GRATUITE d'un objet de collection (DEC-087 : aucun objet de coffre sans équivalent gratuit). CONTRAT seulement :
-- aucune donnée tant que la liste des objets n'est pas refaite (liste v5 refusée le 2026-12-09). Le prix et les points de beauté d'une base de décor
-- sont des valeurs de l'économie (Config/Economy*, à simuler) : absents ici tant qu'ils ne sont pas fixés.
-- kind : "Decor" (posé dans la station, emprise et famille de beauté), "Action" (objet à utiliser : boule à la main,
-- cloche), "Effect" (effet du joueur : gerbe, réception), "Vehicle" (véhicule du joueur).
-- available = false : base pas encore jouable (un objet de coffre ne devrait pas reposer dessus).
export type BaseKind = "Decor" | "Action" | "Effect" | "Vehicle"
export type CollectionBase = {
	id: string, -- <= 16 caractères (Utilities/AlphaSave.IsCatalogId) ; une base posée peut devenir un genre sauvegardé
	kind: BaseKind,
	available: boolean,
	family: string?, -- "Decor" : famille de beauté (Config/Economy.Beauty.FamilyNames)
	footprint: Vector2?, -- "Decor" : emprise en studs (X, Z) ; un objet de coffre garde l'emprise de sa base (DEC-087)
	fallbackHeight: number?, -- "Decor" : hauteur de la boîte de repli (studs)
	model: string?, -- "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets, si un modèle de l'Art existe déjà
	source: string, -- référence du document qui la décrit
}

-- Version de l'objet tiré (ECONOMIE_BOUTIQUE_V2 §17.6) : normale, givrée (apparence), diamant givré (Légendaire ou
-- mieux, numéro de série par objet).
export type Variant = "Normal" | "Frost" | "DiamondFrost"

-- Chances AFFICHÉES et TIRÉES d'une ouverture (Utilities/ChestRules.Odds) : la même table sert à l'écran du coffre et
-- au tirage (Audit « Boutique et fidélisation », §17.6 : « même liste pour l'affichage et le tirage »).
-- rarities : poids entiers sur `total` dans l'ordre de Config/Rarities (pitié appliquée) ; frostOneIn : 1 chance sur N
-- (2 %, 4 % pendant la neige de la boule) ; diamondOneIn : 1 sur N des objets de rang >= diamondMinRank ;
-- secretOneIn : 1 sur N par ouverture, 0 = aucune ligne (les 3 secrets possédés, ou coffre de glace).
export type OddsLine = { rarity: CosmeticRarity, weight: number }
export type OpenOdds = {
	kind: ChestKind,
	ice: boolean, -- coffre de glace (clé de glace, variante B) : Légendaire ou mieux, sans pitié ni secret
	rarities: { OddsLine },
	total: number,
	pityFloor: CosmeticRarity?, -- la garantie impose cette rareté ou mieux à cette ouverture
	frostOneIn: number,
	diamondOneIn: number,
	diamondMinRank: number,
	secretOneIn: number,
}

-- État de la collection lu par le tirage (champs de Alpha.CollectionData, schéma compact v6) : jamais modifié par
-- ChestRules.Draw (ChestRules.Apply rend une copie).
export type DrawState = {
	owned: { [string]: boolean },
	stars: { [string]: number }, -- 1..StarMax (absent = 0)
	frost: { [string]: boolean },
	diamonds: { [string]: number }, -- numéro de série, 0 = « n° en attente »
}

-- Annonce sur le serveur (Remote ServerAnnounce, collection v6 point 6 ; affichage : UI/ServerBanner). Le serveur limite
-- la cadence (Utilities/BagRules.AnnounceGap). `itemId` : identifiant du catalogue (le client écrit son nom).
export type AnnounceKind = "DiamondFrost" | "GoldenSnow"
export type ServerAnnounce = {
	kind: AnnounceKind,
	playerName: string, -- DisplayName (déjà filtré par Roblox)
	userId: number,
	itemId: string?, -- diamant givré
	serial: number?, -- diamant givré : numéro de série (0 = en attente : non annoncé)
}

-- Résultat d'un tirage (ChestRules.Draw) : calculé sur une COPIE de la pitié ; appliqué seulement après le débit (achat)
-- ou le retrait du stock (coffre gagné), par ChestRules.Apply.
export type ChestDraw = {
	kind: ChestKind,
	rarity: CosmeticRarity,
	item: string,
	duplicate: boolean, -- objet déjà possédé : une étoile (jusqu'à StarMax) ET ses éclats (§17.7)
	shards: number, -- éclats gagnés (doublon, diamant déjà possédé)
	pity: boolean, -- la garantie a choisi la rareté
	nextPity: ChestPity, -- compteurs après ce tirage (à écrire après le débit) ; inchangés pour un coffre de glace
	variant: Variant,
	frostNew: boolean, -- la version givrée de cet objet est débloquée par ce tirage
	diamondNew: boolean, -- diamant givré attribué : numéro de série à demander (SerialService), « n° en attente »
	stars: number, -- étoiles de l'objet après ce tirage
	starAdded: boolean,
	secret: string?, -- objet secret gagné EN PLUS de l'objet (§17.6), jamais déjà possédé
}

-- Schéma v19 : entrée de l'historique des 20 dernières ouvertures (champ collection.history, Utilities/CollectionSave).
export type HistoryEntry = Alpha.HistoryEntry

-- Résultat d'une ouverture envoyé au client (Remote ChestResult) : un par coffre, dans l'ordre du lot
-- (docs/ui/OUVERTURE_COFFRE.md §12.3). Le client écrit le nom et l'image d'après `id` (UI/Strings) ; `secret` : objet
-- secret gagné EN PLUS (identifiant), jamais déjà possédé.
export type OpenResult = {
	id: string,
	rarity: CosmeticRarity,
	category: string,
	duplicate: boolean,
	shards: number,
	stars: number,
	starAdded: boolean,
	pity: boolean,
	variant: Variant,
	serial: number?, -- diamant : 0 = « n° en attente » (le numéro arrive par ChestState, historique, et l'annonce)
	secret: string?,
	bagFull: boolean, -- objet à utiliser gagné alors que le sac est plein (il reste dans la Collection)
}

-- Charge utile de ChestResult (serveur -> client qui a ouvert) : genre, résultats, compteurs de pitié du genre AVANT
-- l'ouverture (affichage de la plaque), état des coffres APRÈS (réserve décomptée avant l'envoi).
export type OpenPayload = {
	kind: ChestKind,
	results: { OpenResult },
	pityCounters: { number },
}

-- État des coffres pour ChestPicker et ChestHistory (Remote ChestState, serveur -> client propriétaire) : réserve par
-- genre, compteurs de pitié par genre (ordre des règles de Config), chances des surprises, historique.
export type PickerState = {
	stock: { [string]: number },
	pity: { [string]: { number } },
	frost: number, -- probabilité (0..1)
	diamond: number, -- probabilité (0..1)
	secretOneIn: { [string]: number },
	history: { HistoryEntry },
}

-- Rayon de lumière (Remote RarityBeam, serveur -> clients) : joueur qui a ouvert (UserId), rareté, diamant (rayon
-- au-dessus de la station, vu par tout le serveur), délai avant l'affichage (s, durée de la scène du monde).
export type BeamEvent = {
	userId: number,
	rarity: CosmeticRarity,
	diamond: boolean,
	delay: number,
	at: Vector3?, -- diamant : point au pied du grand rayon (origine de la vallée du joueur) ; absent sinon
}

-- Refus (ActionResult.error) : "NotLoaded", "Unavailable" (drapeau éteint ou Config incomplète), "Invalid" (genre
-- inconnu), "Locked" (genre pas encore en vente : ChestUnlock), "NoStock" (aucun coffre de ce genre en stock),
-- "Funds", "Cap" (éclats ou stock au plafond du format).
export type ChestRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "Locked" | "NoStock" | "Funds" | "Cap"

-- Atelier (ShardCraft) : refus "Owned" (déjà possédé), "Points" (éclats insuffisants), "Invalid" (objet inconnu ou
-- exclusif), "Unavailable".
export type CraftRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "Owned" | "Points"

local CHEST_KINDS: { [string]: boolean } = table.freeze({ Pine = true, Alpine = true, Summit = true, Glow = true })
-- Ordre d'affichage (du moins cher au plus cher) et ordre de la Config.
local CHEST_KIND_LIST: { ChestKind } = table.freeze({ "Pine", "Alpine", "Summit", "Glow" } :: { ChestKind })
-- Genres rangés dans `chestStock` (le pin reste dans collection.chests).
local STOCK_KINDS: { ChestKind } = table.freeze({ "Alpine", "Summit", "Glow" } :: { ChestKind })
-- Ordre des pages de catégorie de l'album (Types/Shop.AlbumOrder, bits 6 à 16) : ne jamais réordonner, ajouter à la fin.
-- Liste v6 : les 5 premières gardent leur bit ; "Companion" prend le bit de l'ancienne "Sign" (jamais récupérée).
local CATEGORY_LIST: { CatalogCategory } = table.freeze({
	"Decor",
	"Facade",
	"Outfit",
	"Ride",
	"Effect",
	"Companion",
	"Gadget",
	"Monument",
	"Emote",
	"Title",
	"Trinket",
} :: { CatalogCategory })
local CATEGORIES: { [string]: boolean } = {}
for _, category in CATEGORY_LIST do
	CATEGORIES[category] = true
end
table.freeze(CATEGORIES)

-- Types d'emplacement (MODELES_STATION annexe A) et raretés admises, en RANGS de Config/Rarities (1 = Commun ...
-- 6 = Divine, 7 = Limited). Mobilier de rue en Commun seulement (DEC-097 point 10) ; Monument à partir de Légendaire
-- (point 13). Limited (rang 7) : monuments d'événement seulement.
local SLOT_RANKS: { [string]: { number } } = table.freeze({
	Fir = table.freeze({ 1, 3 }),
	BigFir = table.freeze({ 2, 4 }),
	Bench = table.freeze({ 1, 1 }),
	Lamp = table.freeze({ 1, 1 }),
	PathLight = table.freeze({ 1, 2 }),
	Garland = table.freeze({ 1, 3 }),
	Deckchair = table.freeze({ 1, 3 }),
	Parasol = table.freeze({ 1, 3 }),
	Snowman = table.freeze({ 1, 3 }),
	Igloo = table.freeze({ 2, 4 }),
	Flag = table.freeze({ 1, 1 }),
	Arch = table.freeze({ 1, 1 }),
	SmallDecor = table.freeze({ 1, 3 }),
	Monument = table.freeze({ 4, 7 }),
	Facade = table.freeze({ 1, 3 }),
})
-- Catégories posées sur un emplacement (slot obligatoire) ; les autres n'en ont jamais.
local PLACED_CATEGORIES: { [string]: boolean } = table.freeze({ Decor = true, Facade = true, Monument = true })

-- Emplacements d'équipement, ordre SAUVEGARDÉ (indices du champ `eq` de la collection) : ajouter à la fin seulement.
local EQUIP_SLOT_LIST: { EquipSlot } = table.freeze({
	"Companion",
	"Ride",
	"Held", -- objet du sac tenu en main
	"Title",
	"Emote1",
	"Emote2",
	"Emote3",
	"Emote4",
	"Head",
	"Neck",
	"Hands",
	"Face",
	"Back",
	"Body",
	"Feet",
	"Effect",
	"Badge", -- pin's et autocollants
})
-- Familles d'équipement d'un objet (CatalogItem.equip) : "Emote" va dans Emote1..4, les autres dans le même nom.
local EQUIP_FAMILIES: { [string]: boolean } = table.freeze({
	Companion = true,
	Ride = true,
	Title = true,
	Emote = true,
	Head = true,
	Neck = true,
	Hands = true,
	Face = true,
	Back = true,
	Body = true,
	Feet = true,
	Effect = true,
	Badge = true,
})

-- Genres de capacité (liste FERMÉE, CatalogItem.capability.kind). Aucun ne touche l'argent, l'XP ni la réputation.
local CAPABILITY_LIST: { string } = table.freeze({
	"Follow", -- compagnon : suit et réagit (point 15, Commun)
	"Fetch", -- compagnon : rapporte les boules (point 15, Rare)
	"NightLight", -- éclaire la nuit
	"SecretScent", -- flaire les découvertes cachées (montre ce qui existe, aucune récompense)
	"Dash", -- élan
	"Teleport", -- emmène en un instant (ami, objectif)
	"RideSpeed", -- vitesse de la glisse hors course
	"WalkSpeed", -- vitesse à pied hors course
	"ClearView", -- vue claire dans la tempête
	"BagSlot", -- +1 place de sac
	"RockClimb", -- raccourcis rocheux balisés
	"IceEdge", -- moins de vitesse perdue au virage serré
	"StarTrail", -- trace visible plus longtemps
	"DuoEmote",
	"GroupEmote",
	"Marker", -- repère visible des amis
	"PhotoMode",
	"Call", -- appel (compagnon, amis proches)
	"Launcher", -- lance-boules (portée, rafale)
	"Shelter", -- abri (igloo)
	"MeetPoint", -- destination « Y aller »
	"SpawnPoint",
	"Gathering", -- invitation à rejoindre
	"Vigil", -- places assises, vue claire
	"Seats", -- on monte dessus
	"GuideFollow",
	"HighJump",
	"HandFirework",
	"FriendBeacon",
	"Beacon", -- repère dans toute la vallée
	"MountainCall",
	"Balloon",
	"GatherTeleport",
	"Sharpen", -- glisse + x % pour soi et ses amis proches, une fois par heure
	"SummitSight",
	"DoubleJump",
	"Torch",
	"Compass", -- coffres cachés de la boussole (§17.9.4)
	"SpireTeleport",
	"Glide",
	"LightBridge",
	"Parade",
	"Lantern", -- lanterne d'Émile (§17.9.1)
	"SnowGlobe", -- boule à neige (§17.9.2)
	"IceKey", -- clé de glace (§17.9.3)
})
local CAPABILITIES: { [string]: boolean } = {}
for _, kind in CAPABILITY_LIST do
	CAPABILITIES[kind] = true
end
table.freeze(CAPABILITIES)
-- Point 15 (exceptions gardées au point 20) : seules capacités admises en Commun et Rare, au palier 0.
local TIER0_KINDS: { [string]: boolean } = table.freeze({ Follow = true, Fetch = true, RideSpeed = true })

local ODDS_TOTAL = 10_000
local MAX_PITY_RULES_PER_CHEST = 2

return table.freeze({
	ChestKinds = CHEST_KINDS,
	ChestKindList = CHEST_KIND_LIST,
	StockKinds = STOCK_KINDS,
	CategoryList = CATEGORY_LIST,
	Categories = CATEGORIES,
	SlotRanks = SLOT_RANKS,
	PlacedCategories = PLACED_CATEGORIES,
	EquipSlotList = EQUIP_SLOT_LIST,
	EquipFamilies = EQUIP_FAMILIES,
	CapabilityList = CAPABILITY_LIST,
	Capabilities = CAPABILITIES,
	Tier0Kinds = TIER0_KINDS,
	UseKinds = table.freeze({ Instant = true, Hold = true } :: { [string]: boolean }),
	OddsTotal = ODDS_TOTAL,
	MaxOpenBatch = 10, -- coffres ouverts d'un coup au plus (ChestOpenKind ; QA security-chests-v19 m5 : constante unique)
	MaxPityRulesPerChest = MAX_PITY_RULES_PER_CHEST,
})
