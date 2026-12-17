--!strict
-- Chest (types) : contrats des coffres de collection (achetés en euros du jeu ou gagnés), de la garantie (pitié) par genre de coffre, du stock par genre et de l'atelier d'éclats (DEC-089 à DEC-091, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/EconomyShop (recopiées de docs/design/ECONOMIE_BOUTIQUE_V2.md §2 et §10). Règles :
-- Utilities/ChestRules (lot G3). Service prévu : Services/ChestService (lot G3, drapeau Config/Features.Chests).
-- Plan : docs/gemini/PLAN_INTEGRATION_V2.md §3.
--
-- Règles non négociables (rappel) :
-- - Aucun effet sur l'argent, la recette, la réputation ni l'XP (D11), SAUF les 2 exceptions de DEC-101 (radio
--   `ClientSpend`, affiche `Affluence` : facteur sur la recette « Customer », COFFRES_V7 §5.3 et §7). Un décor de coffre posé donne exactement la
--   beauté de sa base (DEC-098). Voie B (DEC-097 points 14 et 20) : glisse, compagnons et objets Épique et plus ont une
--   capacité (vitesse, portée, recharge) HORS COURSE seulement ; égalité en course.
-- - Mêmes chances et même compteur de pitié pour un coffre gagné ou acheté du même genre.
-- - Tirage fait par le serveur AVANT l'animation ; le client ne reçoit que le résultat (Notice).
-- - Achat : « tout calculer sur une COPIE (pitié, objet), puis TryDebit("Chest"), puis écrire » sans yield ; filet :
--   EconomyService.IssuePurchaseRefundPayer("Chest") si l'écriture échoue après le débit.
-- - Stock de coffres gagnés : "Pine" dans `collection.chests` (v8, inchangé) ; "Alpine", "Summit", "Glow" dans le
--   champ v16 `chestStock` (Utilities/LiveSave). Ouverture d'un coffre du stock : Remote ChestOpenKind(kind).

local Alpha = require(script.Parent.Alpha)
local ChestBonus = require(script.Parent.ChestBonus)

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

-- Catégorie d'un objet (pages d'album par catégorie). Identifiants publiés. Liste v7 (DEC-100, COFFRES_V7 §1.4) :
-- 18 catégories. "Outfit" (tenues) n'existe plus ; "Trinket" ne garde que les 4 autocollants (« Petit plaisir »).
-- Renommage SANS risque : le nom de catégorie n'est jamais sauvegardé (l'album garde l'INDICE de sa page, et aucun
-- profil n'a de page récupérée : drapeau Shop éteint depuis le lot G1, vérifié le 2026-12-09).
-- v7 : "Impact" (boule de neige), "Skin" (habillage d'installation), "Aura", "Frame" (cadre de nom), "RideSkin"
-- (habillage de glisse : motoneige, skis), "Potion" (consommable), "Gear" (objet de déplacement du sac), "Equipment"
-- (matériel de station posé : canon à neige doré).
export type CatalogCategory =
	"Decor"
	| "Facade"
	| "Ride"
	| "Effect"
	| "Companion"
	| "Gadget"
	| "Monument"
	| "Emote"
	| "Title"
	| "Trinket"
	| "Impact"
	| "Skin"
	| "Aura"
	| "Frame"
	| "RideSkin"
	| "Potion"
	| "Gear"
	| "Equipment"

-- Type d'emplacement de décor (docs/design/MODELES_STATION.md annexe A, DEC-098 ; identifiants exacts). Un objet de
-- décor, de façade ou de monument ne se pose que sur un emplacement de son type ; il donne la beauté de sa base.
export type DecorSlotType = string

-- Emplacement d'équipement d'un objet porté (DEC-097 point 20, §17.8 règle 4 : une seule capacité par emplacement).
-- L'ordre de EquipSlotList est SAUVEGARDÉ (champ `eq` de la collection, Utilities/CollectionSave) : ajouter à la fin.
export type EquipSlot = string

-- Manière d'utiliser un objet du sac (docs/ui/SAC_ET_REVELATION.md §1.2) : "Instant" (l'effet part) ou "Hold" (en
-- main : 1re pression prend, 2e range ; lance-boules). v7 : "Consumable" (potion : une charge est bue, l'effet dure
-- quelques minutes ; COFFRES_V7 §5.4).
export type UseKind = "Instant" | "Hold" | "Consumable"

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
-- v7 (COFFRES_V7 §4, §5.1 ; SOIREES §4.1) : frostPpm / diamondPpm = chances EXACTES tirées, en millionièmes, après la
-- chance de variantes (aurore, boule à neige, chocolat, soir ; plafond ×2,25) ; frostOneIn / diamondOneIn = arrondis
-- d'affichage (« 1 sur N »). Les objets secrets ne sont jamais touchés.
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
	frostPpm: number, -- v7 : givré, millionièmes (20 000 = 2 %)
	diamondPpm: number, -- v7 : diamant (Légendaire ou mieux), millionièmes (1 000 = 1 sur 1 000)
	luckFrost: number, -- v7 : multiplicateur appliqué au givré (1..VariantLuckCap)
	luckDiamond: number, -- v7 : multiplicateur appliqué au diamant (1..VariantLuckCap)
	-- 2026-12-10 (DEC-119, CHANCES_PAR_OBJET §2.1) : plancher du coffre de glace ("Epic" : 2e cadeau depuis le 2026-12-10 soir ; "Legendary" : clé
	-- de glace), nil hors coffre de glace.
	iceFloor: CosmeticRarity?,
	-- Limited de coffre NON possédés tirables à cette ouverture (Config/EconomyShop.ChestLimitedIds), chacun à 1 sur
	-- limitedOneIn ; les raretés se partagent le reste (1 - #limiteds / limitedOneIn). Vide au lancement.
	limiteds: { string },
	limitedOneIn: number, -- 0 si aucun Limited tirable
	-- DEC-156 (premiers coffres sans doublon, COLLECTION_LANCEMENT §7) : vrai = chaque rareté tire SEULEMENT parmi ses
	-- objets NON possédés (`pools`) ; une rareté sans objet neuf est retirée de la table. nil / false : tirage normal.
	noDuplicate: boolean?,
	pools: { [string]: { string } }?, -- objets tirables de chaque rareté À CETTE ouverture (absent : ChestRules.Pool)
}

-- v7 : sources de la chance de variantes d'une ouverture (serveur ; ChestRules.LuckMultipliers).
export type LuckInput = {
	aurora: boolean, -- aurore boréale en cours sur le serveur, à l'heure du TIRAGE
	cocoaCups: number, -- tasses de chocolat actives du joueur (0..CocoaMaxCups)
	eveningPct: number, -- soir orangé (+25) ou violet (+75), 0 sinon (Config/Evenings)
}

-- État de la collection lu par le tirage (champs de Alpha.CollectionData, schéma compact v6) : jamais modifié par
-- ChestRules.Draw (ChestRules.Apply rend une copie).
export type DrawState = {
	owned: { [string]: boolean },
	stars: { [string]: number }, -- 1..StarMax (absent = 0)
	frost: { [string]: boolean },
	diamonds: { [string]: number }, -- numéro de série, 0 = « n° en attente »
	charges: { [string]: number }?, -- v7 : charges des potions (absent = 0)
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
	-- v7 (COFFRES_V7 §5.4) : potion : 1re fois = 1 charge ; doublon = +1 charge jusqu'à PotionStackMax (sans éclats ni
	-- étoile), puis les éclats. Jamais givrée ni diamant.
	chargeAdded: boolean,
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
	charges: number?, -- v7 : potion : charges APRÈS ce tirage
	-- DEC-188, puis décision du 17/12 : vraie chance de CET objet dans CETTE version (givré, diamant givré), « 1 sur N »,
	-- chances de l'ouverture (ChestRules.ItemOneIn, même fonction que la fenêtre « ? ») : compteur de l'arène.
	oneIn: number?,
	-- « 1 sur N » d'UN objet de chaque rareté à cette ouverture (ChestRules.OneInByRarity) : paliers du compteur.
	oneInBy: { [string]: number }?,
}

-- Charge utile de ChestResult (serveur -> client qui a ouvert) : genre, résultats, compteurs de pitié du genre AVANT
-- l'ouverture (affichage de la plaque), état des coffres APRÈS (réserve décomptée avant l'envoi).
export type OpenPayload = {
	kind: ChestKind,
	results: { OpenResult },
	pityCounters: { number },
	-- 2026-12-10 (DEC-119) : coffre de glace du cadeau du jour (ouvert tout de suite) : son plancher ("Epic" : coffre de
	-- glace du 2e cadeau ; "Legendary" : clé de glace). Absent pour un coffre ordinaire. `kind` vaut alors "Glow".
	ice: CosmeticRarity?,
	-- DEC-136 point 2 : un bonus par coffre, dans l'ordre de `results` (Types/ChestBonus.BonusResult : ligne tirée,
	-- bonus donné, raison du remplacement par des éclats). Absent ou plus court : bonus non donné (anomalie journalisée).
	bonuses: { ChestBonus.BonusResult }?,
}

-- ===== Chances PAR OBJET affichées (Remote ChestOdds ; Utilities/ChestOddsRules ; CHANCES_PAR_OBJET.md) =====
-- CONTRAT (2026-12-10, écran « Détails » de l'ui-ux) : ne pas changer sans prévenir l'ui-ux.
-- Genre affiché : un genre de coffre (ChestKind) ou un coffre de glace du cadeau du jour ("IceEpic" : Épique ou mieux,
-- 2e cadeau ; "IceKey" : clé de glace, Légendaire ou mieux).
export type OddsViewKind = ChestKind | "IceEpic" | "IceKey"
-- Pourcentages 0..100 ARRONDIS (CHANCES_PAR_OBJET §2.3 : 4 décimales au-delà de la décimale du 1er chiffre non nul,
-- 4 décimales au moins).
export type OddsViewItem = {
	id: string, -- identifiant du catalogue (le client écrit le nom et l'image)
	pct: number, -- chance de CET objet
	owned: boolean, -- déjà possédé (doublon possible : la ligne reste)
	shards: number?, -- déjà possédé : éclats donnés par un doublon ; absent si non possédé ou potion qui gagne une charge
	-- Décision du 17/12 (ChestRules.ItemOneIn, même fonction que le compteur de l'arène) : « 1 sur N » de cet objet,
	-- de sa version givrée et de sa version diamant givré (absent : impossible, potion, Limited, rang trop bas).
	oneIn: number?,
	frostOneIn: number?,
	diamondOneIn: number?,
}
export type OddsViewRarity = {
	rarity: CosmeticRarity, -- ordre de Config/Rarities ; "Limited" : groupe des Limited de coffre non possédés
	pct: number, -- chance de la rareté (somme de ses objets, arrondie)
	items: { OddsViewItem }, -- même chance pour chaque objet du groupe (Limited : 1 sur N chacun)
}
export type OddsViewPity = {
	opens: number, -- ouvertures comptées sans la rareté garantie (compteur du serveur)
	threshold: number, -- la garantie tombe au plus tard à la threshold-ième ouverture (encore threshold - opens)
	guarantee: CosmeticRarity, -- rareté garantie, ou mieux
	pctNext: number?, -- chance (arrondie) que la PROCHAINE ouverture donne `guarantee` ou mieux (100 si elle est due)
}
export type OddsViewLuck = {
	cups: number, -- tasses de chocolat de chance actives (1..CocoaMaxCups)
	bonusPct: number, -- bonus du chocolat sur la chance de variantes (+25 % par tasse) ; les chances des OBJETS ne
	-- changent pas (CHANCES_PAR_OBJET §5) : givré et diamant à jour dans ChestState (frost, diamond)
}
export type OddsView = {
	kind: string, -- OddsViewKind
	total: number, -- somme EXACTE des chances avant arrondi : 100
	rounded: boolean, -- au moins une ligne arrondie : afficher la mention « Chances arrondies… »
	rarities: { OddsViewRarity },
	pity: OddsViewPity?, -- absent pour les coffres de glace
	luck: OddsViewLuck?, -- présent seulement pendant un chocolat de chance
	restricted: boolean, -- PolicyService : achat en € interdit à ce joueur (coffres gagnés ouvrables quand même)
	-- DEC-156 (premiers coffres sans doublon) : vrai = les objets déjà possédés sont RETIRÉS de cette table (le client
	-- l'annonce en tête : « Objets déjà possédés retirés »). Absent : table normale.
	noDuplicate: boolean?,
	-- DEC-136 point 2 : 2e liste « Le bonus (en plus) » (Types/ChestBonus.BonusView), celle du tirage pour CE joueur à cet
	-- instant (bonus remplacés par des éclats déjà montrés). Absent : coffres sans bonus (Config incomplète).
	bonus: ChestBonus.BonusView?,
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
	-- DEC-123 (achat de coffres, Remote ChestBuy ; contrat de l'ui-ux, UI/ChestPicker, docs/ui/COFFRES_ACHAT_UI.md) :
	-- CALCULÉS PAR LE SERVEUR, affichage seulement (le client n'envoie jamais de prix).
	-- prices : CENTIMES au palier de renommée du joueur, SEULEMENT pour les genres en vente pour lui (ChestUnlock
	-- atteint ; absent = pas en vente) ; restricted : PolicyService interdit l'achat (ou réponse inconnue) : aucun
	-- bouton d'achat (le serveur refuse "RegionRestricted" de toute façon).
	prices: { [string]: number }?,
	restricted: boolean?,
	-- DEC-189 (Play du 16/12) : chance Légendaire du coffre unique (sur 10 000) au palier actuel et au suivant, pour la
	-- ligne « palier suivant » sous le coffre ; absent au dernier palier.
	upgrade: { now: number, next: number }?,
	-- DEC-189 (Play du 16/12) : coffre unique PAS ENCORE en vente (N-ième client) : seuil et clients déjà accueillis.
	saleAt: { skiers: number, now: number }?,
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
-- "Funds", "Cap" (éclats ou stock au plafond du format), "RegionRestricted" (ChestBuy : PolicyService, DEC-107 E).
export type ChestRefusal =
	"NotLoaded"
	| "Unavailable"
	| "Invalid"
	| "Locked"
	| "NoStock"
	| "Funds"
	| "Cap"
	| "RegionRestricted"

-- Atelier (ShardCraft) : refus "Owned" (déjà possédé), "Points" (éclats insuffisants), "Invalid" (objet inconnu ou
-- exclusif), "Unavailable".
export type CraftRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "Owned" | "Points"

local CHEST_KINDS: { [string]: boolean } = table.freeze({ Pine = true, Alpine = true, Summit = true, Glow = true })
-- Ordre d'affichage (du moins cher au plus cher) et ordre de la Config.
local CHEST_KIND_LIST: { ChestKind } = table.freeze({ "Pine", "Alpine", "Summit", "Glow" } :: { ChestKind })
-- Genres rangés dans `chestStock` (le pin reste dans collection.chests).
local STOCK_KINDS: { ChestKind } = table.freeze({ "Alpine", "Summit", "Glow" } :: { ChestKind })
-- Ordre des catégories (pages de l'album : Types/Shop.AlbumOrder, qui garde son ordre figé de bits). Liste v7.
local CATEGORY_LIST: { CatalogCategory } = table.freeze({
	"Decor",
	"Facade",
	"Impact",
	"Ride",
	"Effect",
	"Companion",
	"Gadget",
	"Monument",
	"Emote",
	"Title",
	"Trinket",
	"Skin",
	"Aura",
	"Frame",
	"RideSkin",
	"Potion",
	"Gear",
	"Equipment",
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
	SnowCannon = table.freeze({ 4, 4 }), -- v7 : un canon par piste, au départ (COFFRES_V7 §5.5) ; Légendaire seulement
})
-- Catégories posées sur un emplacement (slot obligatoire) ; les autres n'en ont jamais.
local PLACED_CATEGORIES: { [string]: boolean } =
	table.freeze({ Decor = true, Facade = true, Monument = true, Equipment = true })
-- v7 : catégories rangées dans le SAC (usage obligatoire : Instant, Hold ou Consumable). Seuls ces objets vont dans
-- `bg` et dans l'emplacement "Held".
local BAG_CATEGORIES: { [string]: boolean } = table.freeze({ Gadget = true, Gear = true, Potion = true })

-- Emplacements d'équipement, ordre SAUVEGARDÉ (indices du champ `eq` de la collection) : ajouter à la fin seulement.
-- Liste v7 (COFFRES_V7 §11.3, schéma v23 / v24) : les emplacements de tenue (Head, Neck, Hands, Face, Back, Body, Feet)
-- sont retirés ; l'ancien ordre v6 vit dans Utilities/CatalogRemap.V6EquipSlots (migration du champ `eq`).
local EQUIP_SLOT_LIST: { EquipSlot } = table.freeze({
	"Companion",
	"Ride",
	"Held", -- objet du sac tenu en main
	"Title",
	"Emote1",
	"Emote2",
	"Emote3",
	"Emote4",
	"Effect",
	"Badge", -- autocollants
	"Aura",
	"Frame", -- cadre de nom
	"Impact", -- impact de boule de neige
	"SkinChair", -- habillage des sièges du télésiège
	"SkinTBar", -- habillage de la cabine du téléski
	"SkinGroomer", -- habillage de la dameuse
	"SkinSigns", -- habillage des panneaux de piste
	"SkinSnowmob", -- habillage de la motoneige du joueur
	"SkinSkis", -- habillage des skis du joueur
})
-- Familles d'équipement d'un objet (CatalogItem.equip) : "Emote" va dans Emote1..4, les autres dans le même nom.
local EQUIP_FAMILIES: { [string]: boolean } = table.freeze({
	Companion = true,
	Ride = true,
	Title = true,
	Emote = true,
	Effect = true,
	Badge = true,
	Aura = true,
	Frame = true,
	Impact = true,
	SkinChair = true,
	SkinTBar = true,
	SkinGroomer = true,
	SkinSigns = true,
	SkinSnowmob = true,
	SkinSkis = true,
})
-- v7 : cible d'un habillage (Skin, RideSkin) -> emplacement d'équipement (COFFRES_V7 §11.3). Lu par les services
-- d'installations : un habillage équipé change l'APPARENCE seulement (jamais la capacité d'une remontée, la vitesse
-- de la dameuse ni la satisfaction).
local SKIN_TARGETS: { [string]: string } = table.freeze({
	Chairlift = "SkinChair",
	TBar = "SkinTBar",
	Groomer = "SkinGroomer",
	PisteSigns = "SkinSigns",
	Snowmobile = "SkinSnowmob",
	Skis = "SkinSkis",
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
	-- v7 (COFFRES_V7 §11.3) : habillages, gears, aurore, cadres, matériel de station.
	"DuoRide", -- un ami monte avec toi (siège, cabine)
	"LiftPriority", -- passage du pisteur : TOI seul sans file (les clients ne sont pas touchés)
	"ClientSpend", -- radio : DEC-101, exception explicite (facteur sur la recette « Customer »)
	"Convoy", -- train de luges : 3 joueurs qui acceptent s'accrochent derrière
	"PogoJump", -- bâton sauteur
	"Grapple", -- grappin
	"Paraglide", -- parapente
	"Flight", -- planche volante de l'aurore (vrai vol)
	"AuroraBiome", -- aurore boréale : « biome » du serveur (variantes des coffres, jamais d'argent)
	"RenownBeacon", -- cadre aurore : nom vu de toute la vallée, ami qui rejoint
	"StarSky", -- DEC-156 : ciel étoilé (Limited) : biome du serveur, étoiles filantes à attraper (jamais d'argent)
	"GoldBeams", -- dameuse dorée : phares d'or la nuit
	"SnowWear", -- canon à neige doré : neige de sa piste qui s'use moins vite
	-- Potions (Consumable) :
	"VariantLuck", -- chocolat chaud : chance de variantes
	"SpeedBoost", -- thermos : vitesse hors course
	"Affluence", -- affiche : DEC-101, exception explicite (facteur sur la recette « Customer »)
})
local CAPABILITIES: { [string]: boolean } = {}
for _, kind in CAPABILITY_LIST do
	CAPABILITIES[kind] = true
end
table.freeze(CAPABILITIES)
-- Point 15 (exceptions gardées au point 20) : seules capacités admises en Commun et Rare, au palier 0.
local TIER0_KINDS: { [string]: boolean } = table.freeze({ Follow = true, Fetch = true, RideSpeed = true })
-- v7 (COFFRES_V7 §5) : potions Commun et Rare, au palier 0 (consommables ; DEC-100 2e liste).
local POTION_TIER0_KINDS: { [string]: boolean } = table.freeze({ VariantLuck = true, SpeedBoost = true })
-- v7 : catégories SANS capacité, même en Épique et plus (impacts : « purement visuels », créateur 16:35 UTC).
local NO_CAPABILITY_CATEGORIES: { [string]: boolean } = table.freeze({ Impact = true })
-- DEC-101 : seules capacités qui touchent l'argent (facteur sur la recette « Customer », hors BonusCap). Liste FERMÉE
-- relue par tests/unit/CapabilityRules.spec.
local MONEY_KINDS: { [string]: boolean } = table.freeze({ ClientSpend = true, Affluence = true })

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
	BagCategories = BAG_CATEGORIES,
	SkinTargets = SKIN_TARGETS,
	EquipSlotList = EQUIP_SLOT_LIST,
	EquipFamilies = EQUIP_FAMILIES,
	CapabilityList = CAPABILITY_LIST,
	Capabilities = CAPABILITIES,
	Tier0Kinds = TIER0_KINDS,
	PotionTier0Kinds = POTION_TIER0_KINDS,
	NoCapabilityCategories = NO_CAPABILITY_CATEGORIES,
	MoneyKinds = MONEY_KINDS,
	UseKinds = table.freeze({ Instant = true, Hold = true, Consumable = true } :: { [string]: boolean }),
	OddsTotal = ODDS_TOTAL,
	MaxOpenBatch = 10, -- coffres ouverts d'un coup au plus (ChestOpenKind ; QA security-chests-v19 m5 : constante unique)
	MaxPityRulesPerChest = MAX_PITY_RULES_PER_CHEST,
})
