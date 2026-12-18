--!strict
-- PlayerData : schéma v17 des données joueur (prototype D3, économie D11 en centimes ; réputation, étoiles et cadeaux au jalon 5 ; réglages du joueur en phase 2 ; cinématiques déjà vues, puis neige, couleurs, rotation au degré et repères offerts en phase 3 ; vestiges d'Émile, histoire et trouvailles en v7 ; champs de l'alpha en v8 ; refonte des 10 premières minutes en v9 ; emplacement des bâtiments en v10, construction encadrée ; grand chalet du sommet en v11 ; village de montagne en v12 ; contenu de la V1 en v13 ; lotissements du village en v14 ; niveaux des commerces du village en v15 ; coffres, boutique, quêtes, courses et Album des légendes en v16 ; chalets 2 et 3 de l'après-chalet en v17 ; courbe B « paliers de renommée » en v18, SEULEMENT si Config/EconomyRenown.Enabled = true ; collection v6 protégée en v19 / v20, versions par paires ; modèles de station en v21 / v22), défauts, codage et migrations. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement via StationCodec).
-- Le solde de départ n'est PAS dans Default : EconomyService le verse une seule fois (startingBalanceGranted),
-- ce qui couvre aussi les profils migrés depuis v1 (qui ne l'ont jamais reçu).
-- Référence : docs/TechnicalArchitecture.md §5. Stockage : PlayerDataService (enveloppe StoredRecord).

local Alpha = require(script.Parent.Alpha)
local AfterChaletRules = require(script.Parent.Parent.Utilities.AfterChaletRules)
local AlphaSave = require(script.Parent.Parent.Utilities.AlphaSave)
local CatalogRemap = require(script.Parent.Parent.Utilities.CatalogRemap)
local Cinematics = require(script.Parent.Parent.Config.Cinematics)
local ChairLine = require(script.Parent.Parent.Utilities.ChairLine)
local CollectionSave = require(script.Parent.Parent.Utilities.CollectionSave)
local Community = require(script.Parent.Community)
local CommunityRules = require(script.Parent.Parent.Utilities.CommunityRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyRules = require(script.Parent.Parent.Utilities.EconomyRules)
local GuideSeenRules = require(script.Parent.Parent.Utilities.GuideSeenRules)
local HandsOnSave = require(script.Parent.Parent.Utilities.HandsOnSave)
local Heritage = require(script.Parent.Heritage)
local HeritageRules = require(script.Parent.Parent.Utilities.HeritageRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local LiveSave = require(script.Parent.Parent.Utilities.LiveSave)
local Quest = require(script.Parent.Quest)
local Race = require(script.Parent.Race)
local Refonte = require(script.Parent.Refonte)
local RefonteSave = require(script.Parent.Parent.Utilities.RefonteSave)
local Renown = require(script.Parent.Renown)
local RenownRules = require(script.Parent.Parent.Utilities.RenownRules)
local Settings = require(script.Parent.Settings)
local SettingsRules = require(script.Parent.Parent.Utilities.SettingsRules)
local Shop = require(script.Parent.Shop)
local Station = require(script.Parent.Station)
local StationCodec = require(script.Parent.Parent.Utilities.StationCodec)
local Story = require(script.Parent.Story)
local StationModelSave = require(script.Parent.Parent.Utilities.StationModelSave)
local StationModels = require(script.Parent.StationModels)
local StoryRules = require(script.Parent.Parent.Utilities.StoryRules)
local SummitRules = require(script.Parent.Parent.Utilities.SummitRules)
local V1Save = require(script.Parent.Parent.Utilities.V1Save)
local VillageLevelRules = require(script.Parent.Parent.Utilities.VillageLevelRules)
local VillageRules = require(script.Parent.Parent.Utilities.VillageRules)
local VisitorRules = require(script.Parent.Parent.Utilities.VisitorRules)

-- Version courante du schéma. Toute modification de forme => +1 et une entrée dans MIGRATIONS (testée).
-- Courbe B (DEC-093, ARGENT_QUI_ACCELERE §23) : le schéma v18 n'est la version courante QUE si
-- Config/EconomyRenown.Enabled = true. Avec Enabled = false (aujourd'hui), la version courante reste 17 et rien ne change ;
-- un profil v18 (bascule faite puis défaite) est REFUSÉ (NewerVersion, Kick, aucune écriture) : on ne revient jamais à
-- l'ancienne économie sans la restauration écrite (docs/TechnicalArchitecture.md, courbe B, restauration).
--
-- Schéma v19 (DEC-097 point 29, relecture QA security-collection-v6 M1 et M2) : la collection v6 (bits sur l'ordre
-- figé, étoiles, givré, diamants, sac, équipement, historique des coffres) et la longueur `n` de l'ordre figé. Un
-- serveur d'avant la v19 (17 ou 18) refuse un profil v19 / v20 (NewerVersion) au lieu d'écraser la collection, et un
-- serveur dont l'ordre figé est plus court que `n` refuse aussi (NewerVersion). Comme la courbe B dépend d'une bascule,
-- les versions vont PAR PAIRES (Renown.IsCurveB) : 19 = économie d'avant la courbe B, 20 = courbe B. Chaînes :
-- 17 -> 19 ; 17 -> 19 -> 20 ; 18 -> 20 ; 19 -> 20 (conversion de l'argent). Un serveur réglé sur 19 refuse un profil 18.
--
-- Schéma v21 / v22 (modèles de station, DEC-098, docs/design/MODELES_STATION.md §7 ; spec de migration :
-- docs/TechnicalArchitecture.md, « Modèles de station : sauvegarde v21 / v22 ») : champs `md` (modèle adopté, 0 = à
-- choisir au premier chargement avec le drapeau StationModels), `mu` (plans annoncés), `dk` (décors par type), `dr`
-- (bases en réserve) ; codage Utilities/StationModelSave. Nouvelle PAIRE : 21 = sans la courbe B, 22 = courbe B.
-- Chaînes : 19 -> 21 ; 20 -> 22 ; 21 -> 22 (conversion de l'argent) ; donc 17 -> 19 -> 21 (-> 22) et 18 -> 20 -> 22.
-- La migration n'ajoute que des champs vides (aucun décor déplacé, aucun argent) : la conversion des décors posés
-- se fait au chargement par StationModelService, seulement drapeau allumé.
local LEGACY_SCHEMA_VERSION = 17 -- économie d'avant la courbe B, collection non protégée (profils d'avant la v19)
local COLLECTION_SCHEMA_VERSION = 19 -- économie d'avant la courbe B, collection v6 protégée
local CURVE_B_SCHEMA_VERSION = 20 -- courbe B, collection v6 protégée
--
-- Schéma v23 / v24 (catalogue v7, DEC-100, docs/design/COFFRES_V7.md §11.2 ; spec de migration :
-- docs/TechnicalArchitecture.md, « Coffres v7 : sauvegarde v23 / v24 ») : l'ordre figé du catalogue est REFAIT une
-- seule fois (113 -> 123 places : 122 du catalogue v7, plus SpyglassBrass ajoutée à la fin par DEC-107 C). La
-- migration convertit la collection (b, st, fr, dm, bg, eq, hi ; objets retirés en éclats), les décors posés (`dk`) et
-- l'album (Utilities/CatalogRemap), puis la collection porte les nouveaux champs `au`, `pc`, `pa`, `tp`, `vp` (absents
-- = défauts). Nouvelle PAIRE : 23 = sans la courbe B, 24 = courbe B. Chaînes :
-- 21 -> 23 ; 22 -> 24 ; 23 -> 24 (conversion de l'argent) ; donc 17 -> 19 -> 21 -> 23 (-> 24) et 18 -> 20 -> 22 -> 24.
-- Un serveur v21 / v22 refuse un profil v23 / v24 (NewerVersion), et l'ordre plus long (`n` = 123) le refuse aussi ; un
-- serveur à 122 places refuse de même un profil écrit avec `n` = 123 (CollectionSave.IsNewerOrder).
local MODELS_SCHEMA_VERSION = 21 -- économie d'avant la courbe B, modèles de station
local MODELS_CURVE_B_SCHEMA_VERSION = 22 -- courbe B, modèles de station
local CATALOG_SCHEMA_VERSION = 23 -- économie d'avant la courbe B, catalogue v7
local CATALOG_CURVE_B_SCHEMA_VERSION = Renown.CurrentSchemaVersion -- 24 : courbe B, catalogue v7
local CURRENT_SCHEMA_VERSION = if RenownRules.Enabled then CATALOG_CURVE_B_SCHEMA_VERSION else CATALOG_SCHEMA_VERSION
-- Longueur de l'ordre figé v6 : un profil d'avant la v23 qui porte déjà un ordre plus long (n > 113) a déjà été
-- converti (enregistrement mal étiqueté) : il n'est PAS converti une seconde fois.
local V6_ORDER_LENGTH = 113

-- Courbe B (schéma v18, MA1) : totalEarned, customerEarned et bonusEarned sont en EUROS entiers (reste en centimes dans
-- rn.rest), addition plafonnée à 2^53 - 1 ; lecture en centimes : RenownRules.EarnedCents(data, champ).
export type Stats = {
	totalEarned: number, -- CENTIMES gagnés auprès des clients et en primes d'objectif (entier) ; v18 : EUROS
	totalSpent: number, -- CENTIMES dépensés (hors outil de debug), entier
	playTimeSeconds: number, -- temps de jeu cumulé, entier
	sessionCount: number,
	skiersWelcomed: number, -- arrivées de skieurs depuis la création (objectif « Accueille 100 skieurs »)
	chocolatesServed: number, -- chocolats servis depuis la création (objectif « Sers 50 chocolats chauds »)
	-- Schéma v7 (GDD v1.4 §11.3, plafonds des trouvailles d'Émile). Absents d'un profil v6 : départ à 0 (le plafond D11
	-- donne alors 0 € tant que les clients n'ont pas reconstitué la marge : prudent, GDD §11.5).
	customerEarned: number, -- CENTIMES gagnés à vie auprès des clients (EconomyService, raison Customer)
	bonusEarned: number, -- CENTIMES gagnés à vie en primes d'objectif et trouvailles (EconomyService, Objective + StoryFind)
	openSeconds: number, -- secondes de station ouverte cumulées (StoryService)
	-- DEC-181 (créateur, 2026-12-15) : record de skieurs/min, en DIXIÈMES entiers (394 = 39,4), lu dans Ma station.
	-- Absent d'un profil plus ancien : 0 sans correction (ajout sans changement de version).
	bestArrivalsTenths: number,
}

-- Ensemble des objectifs réussis : identifiant -> os.time() de réussite. Présence = réussi (prime déjà versée).
-- Clé `string` (et non ObjectiveId) : un identifiant retiré de la Config reste conservé, jamais repayé.
export type ObjectiveSet = { [string]: number }

-- Phase 3 (schéma v5) : cinématiques déjà vues (D12) : identifiant (Config/Cinematics.SeenIds) -> os.time() de la
-- première lecture. Présence = déjà vue (l'arrivée longue n'est jouée qu'une fois). Aucune valeur de jeu.
export type SeenSet = { [string]: number }

-- Phase 3 (schéma v6) : repères offerts (droit de poser gratuitement le repère d'un objectif à récompense objet,
-- GDD v1.3 §10.5) : genre (Config/Buildings, catégorie Landmark) -> os.time() de l'octroi. Présence = droit acquis
-- (permanent : démolir l'arche rend le droit de la reposer, toujours gratuite, 1 par vallée). Champ de
-- ConstructionService ; réparé au chargement à partir des objectifs réussis.
export type GiftSet = { [string]: number }

-- Forme en mémoire (serveur).
export type PlayerData = {
	schemaVersion: number, -- CURRENT_SCHEMA_VERSION (23, ou 24 avec la courbe B)
	cents: number, -- solde en CENTIMES, entier 0..Limits.MaxCents (champ d'EconomyService)
	startingBalanceGranted: boolean, -- solde de départ déjà versé (EconomyService)
	station: Station.StationData,
	stats: Stats,
	objectivesCompleted: ObjectiveSet, -- champ d'ObjectiveService
	-- Jalon 5 (schéma v3) :
	reputation: number, -- 0..100, nombre fini (non entier) ; champ de VisitorService
	stars: number, -- paliers de réputation atteints, entier 0..Limits.SchemaMaxStars ; champ de VisitorService
	giftsPending: number, -- décorations offertes en attente, entier 0..Limits.SchemaMaxGifts ; champ de ConstructionService
	-- Phase 2 (schéma v4) : réglages du joueur (écran Paramètres), forme lisible. Champ de SettingsService. Aucun
	-- effet sur la simulation ni l'économie.
	settings: Settings.Settings,
	-- Phase 3 (schéma v5) : cinématiques déjà vues. Champ de CinematicService. Aucun effet sur la simulation ni l'économie.
	cinematicsSeen: SeenSet,
	-- Phase 3 (schéma v6) : repères offerts. Champ de ConstructionService. La neige, les couleurs et la rotation au
	-- degré sont dans la station (StationCodec, format v6).
	landmarkGifts: GiftSet,
	-- Schéma v7 (D13, DEC-030, GDD v1.4 §11) : état de chaque vestige d'Émile (champ de HeritageService) et progression
	-- de l'histoire avec les trouvailles d'Émile (champ de StoryService). Aucune position sauvegardée.
	heritage: Heritage.SavedStates,
	story: Story.StoryData,
	-- Schéma v8 (alpha, docs/design/PHASE4_ALPHA_SPEC.md, DEC-029, DEC-035) : contrats dans Types/Alpha, codage dans
	-- Utilities/AlphaSave. Lot 1 : valeurs par défaut seulement, aucun service ne les modifie encore (propriétaires
	-- prévus dans Types/Alpha ; d'ici là, PlayerDataService : remise à zéro Studio seulement).
	domain: Alpha.DomainData, -- éclairage nocturne, dernière aube payée (hôtel)
	staff: Alpha.StaffData, -- employés (rôle -> grade, en poste)
	away: Alpha.AwayData, -- référence des gains hors ligne, consommée au chargement suivant
	returnReward: Alpha.ReturnData, -- récompense de retour (repère des tranches de 20 h)
	chalet: Alpha.ChaletData, -- cabane dans les arbres (achat, intérieur, coffre de rangement, point d'apparition)
	collection: Alpha.CollectionData, -- objets de collection, variantes appliquées, coffres, éclats
	discoveries: Alpha.DiscoverySet, -- découvertes cachées trouvées
	guide: Alpha.GuideData, -- Guide des Neiges (note, meilleur niveau, prochaine visite, multiplicateur)
	social: Alpha.SocialData, -- « j'aime » reçus et donnés
	-- Schéma v9 (refonte DEC-040 à DEC-047, contrats Types/Refonte, codage Utilities/RefonteSave). Propriétaires :
	-- onboarding -> PadService ; crew -> CrewService ; upgrades -> UpgradeService ; progress -> ProgressService ;
	-- boosts -> BoostService ; daily -> DailyGiftService.
	onboarding: Refonte.OnboardingData,
	crew: Refonte.CrewData,
	upgrades: Refonte.UpgradeData,
	progress: Refonte.ProgressData,
	boosts: Refonte.BoostData,
	daily: Refonte.DailyData,
	-- Schéma v11 (grand chalet du sommet, DEC-059, docs/design/GRAND_CHALET.md §7.2) : un seul entier (blocs, site,
	-- découverte, jour de la dernière soirée ; Utilities/SummitRules). Champ de SummitService.
	gc: number,
	-- Schéma v12 (village de montagne, DEC-062, DEC-063, docs/design/VILLAGE.md §7) : un seul entier (plaques, sites B,
	-- village ouvert ; Utilities/VillageRules). Champ de VillageService.
	vg: number,
	-- Schéma v13 (contenu de la V1, DEC-066, docs/design/CONTENU_V1.md §3.9) : un seul entier (14 plaques, emplacements,
	-- apparition à la cabane ; Utilities/V1Save). Champ des services des lots V1-2 à V1-6. La référence des gains hors
	-- ligne (« offlineRefCents » de la spec) est `away.refCents` (v8, OfflineService).
	v1: number,
	-- Schéma v14 (lotissements du village, DEC-068, docs/design/VILLAGE_V2_ETOILES.md §4) : un seul entier 0..63 (bit n - 1 =
	-- lotissement n ; Utilities/VillageRules). Champ de VillageService.
	vl: number,
	-- Schéma v15 (niveaux 2 et 3 des commerces du village, DEC-087, docs/design/VILLAGE_NIVEAUX.md §4) : un seul entier
	-- 0..4095 (bit n - 1 = plaque de niveau n de Config/EconomyVillage.Levels ; Utilities/VillageLevelRules). Champ de
	-- VillageService.
	vn: number,
	-- Schéma v17 (chalets 2 et 3 de l'après-chalet, DEC-092) : un seul entier 0..2^29 - 1 (morceaux du Refuge et du
	-- Lac, styles payants possédés, styles choisis ; Utilities/AfterChaletRules). Champ d'AfterChaletService.
	ac: number,
	-- Schéma v18 (courbe B, DEC-093 ; contrats Types/Renown, codage Utilities/RenownRules) : présent SEULEMENT dans un
	-- profil v18 (EconomyRenown.Enabled = true au chargement) ; nil sinon. Copie de migration, restes des cumuls en euros,
	-- palier affiché, niveaux sans fin, boosts gagnés.
	rn: Renown.RenownData?,
	-- Schéma v16 (intégration Gemini V2, DEC-089, docs/gemini/PLAN_INTEGRATION_V2.md §8 ; contrats Types/Chest, Shop,
	-- Quest, Race, Legend ; codage Utilities/LiveSave). Aucun service ne les écrit tant que leur drapeau
	-- Config/Features est éteint. Propriétaires prévus : chestPity, chestStock -> ChestService ; shop -> ShopService ; quests ->
	-- QuestService ; races -> RaceService ; legends -> LegendService.
	chestPity: { number }, -- compteurs de pitié des coffres (règles de Config/EconomyShop.Chests, dans l'ordre)
	chestStock: { number }, -- coffres gagnés en stock (Types/Chest.StockKinds ; le pin reste dans collection.chests)
	shop: Shop.ShopData, -- jour, emplacements achetés ce jour, pages d'album récupérées
	quests: Quest.QuestData, -- quêtes tirées (identifiant, objectif, progression, récupérée), jamais de texte
	races: Race.RaceData, -- records et médailles par piste, descentes valides
	legends: number, -- Album des légendes : 15 bits « venu » + 15 bits « exaucé »
	-- Schéma v21 / v22 (DEC-098 ; Types/StationModels.ModelsData, codage Utilities/StationModelSave) : modèle adopté,
	-- plans annoncés, décors par type, bases en réserve. Champ de StationModelService.
	models: StationModels.ModelsData,
	createdAt: number, -- os.time() serveur
	lastSavedAt: number, -- os.time() de la dernière sauvegarde réussie
	lastLogoutAt: number, -- os.time() de la dernière déconnexion propre, 0 si jamais
	-- Boutique Robux (DEC-118, Services/RobuxShopService ; Utilities/RobuxShopRules) : reçus (PurchaseId -> os.time() de
	-- l'attribution, Monetization.ReceiptHistoryMax au plus : 4 aujourd'hui) et état du pack « Pionnier » sous les clés réservées « ~pk… » (absentes = 0). Même
	-- forme qu'avant (texte -> entier) : aucune version du schéma ; reconcile recopie toute clé texte à valeur entière.
	processedPurchases: { [string]: number },
	-- DEC-148 point 3 (A1, A6, A7 ; Types/Community.ReachData, codage Utilities/CommunityRules) : notifications, groupe,
	-- base du classement de la semaine. Clé disque `rc`, écrite seulement si un champ n'est pas nul. Champ FACULTATIF
	-- ajouté SANS changer de schéma (comme `onboarding.funnel`) : un serveur plus ancien l'ignore (conséquences sans
	-- risque : Types/Community). Propriétaires : flags, notifSent -> CommunityService ; week* -> LeaderboardService.
	reach: Community.ReachData,
	-- DEC-157 point 5 (Utilities/GuideSeenRules) : guides déjà vus, un bit par guide (ordre figé GuideSeenRules.Ids). Clé disque
	-- `gd`, écrite seulement si un guide est vu. Champ FACULTATIF ajouté SANS changer de schéma (comme `reach`) : un
	-- serveur plus ancien l'ignore (un guide revient une fois, sans autre effet). Propriétaire : GuideSeenService.
	guides: GuideSeenRules.Words,
	-- Nouvelle boucle du début, lot 5 (accord du créateur du 2026-12-17 ; Utilities/HandsOnSave) : achats du début
	-- faits au PC, UN entier 0..HandsOnSave.MaxSteps (nombre d'achats dans l'ordre figé). Clé disque `ho`, écrite
	-- seulement si > 0. Champ FACULTATIF ajouté SANS changer de schéma (comme `guides`) : une partie d'avant est relue
	-- à 0 sans correction ; un serveur plus ancien l'ignore. Propriétaire : HandsOnService (interrupteur
	-- Features.HandsOnStart allumé seulement ; éteint : gardé tel quel, lu par personne).
	handsOn: number,
	-- Partie née avec le nouveau début (accord du créateur du 2026-12-18 : parties neuves seulement ; HandsOnSave).
	-- Clé disque `ns`, écrite seulement si vrai. Champ FACULTATIF, même schéma. Propriétaire : PlayerDataService (posée
	-- au premier chargement), lue par FeatureGate.
	handsOnBorn: boolean,
}

-- Forme sur disque : identique sauf la station, codée par StationCodec.
export type EncodedPlayerData = {
	schemaVersion: number,
	cents: number,
	startingBalanceGranted: boolean,
	station: Station.EncodedStation,
	stats: Stats,
	objectivesCompleted: ObjectiveSet,
	reputation: number,
	stars: number,
	giftsPending: number,
	settings: { number }, -- v4 : forme compacte SettingsRules.Encode (~100 octets en JSON)
	cinematicsSeen: SeenSet, -- v5
	landmarkGifts: GiftSet, -- v6
	heritage: Heritage.SavedStates, -- v7 (sans les entrées « ruine »)
	story: Story.EncodedStory, -- v7
	-- v8 (formes compactes, Types/Alpha.Encoded*) :
	domain: Alpha.EncodedDomain,
	staff: Alpha.EncodedStaff,
	away: Alpha.EncodedAway,
	returnReward: Alpha.EncodedReturn,
	chalet: Alpha.EncodedChalet,
	collection: Alpha.EncodedCollection,
	discoveries: Alpha.DiscoverySet,
	guide: Alpha.EncodedGuide,
	social: Alpha.EncodedSocial,
	-- v9 (formes compactes, Utilities/RefonteSave.EncodedRefonteFields) :
	onboarding: { [string]: any },
	crew: { [string]: { number } },
	upgrades: { [string]: { [string]: number } },
	progress: { [string]: any },
	boosts: { [string]: any },
	daily: { [string]: any },
	gc: number, -- v11 : entier 0..2^31 - 1 (SummitRules)
	vg: number, -- v12 : entier 0..2^31 - 1 (VillageRules)
	v1: number, -- v13 : entier 0..2^37 - 1 (V1Save ; bits 21-36 : jour du chocolat d'Émile, lot V1-3 bis)
	vl: number, -- v14 : entier 0..63 (VillageRules, 6 lotissements)
	vn: number, -- v15 : entier 0..4095 (VillageLevelRules, 12 plaques de niveau des commerces du village)
	ac: number, -- v17 : entier 0..2^29 - 1 (AfterChaletRules, chalets 2 et 3 : morceaux et styles)
	rn: { [string]: any }?, -- v18 seulement (RenownRules.Encode) ; absent en v17
	-- v16 (formes compactes, Utilities/LiveSave.EncodedLiveFields) :
	chestPity: { number },
	chestStock: { number },
	shop: { number },
	quests: { [string]: any },
	races: { [string]: any },
	legends: number,
	-- v21 (Utilities/StationModelSave) : écrits seulement à partir du schéma v21 (absents avant = défauts).
	md: number?,
	mu: number?,
	dk: { [string]: string }?,
	dr: { [string]: { number } }?,
	createdAt: number,
	lastSavedAt: number,
	lastLogoutAt: number,
	processedPurchases: { [string]: number },
	rc: { [string]: number }?, -- DEC-148 (CommunityRules.Encode) : absent = valeurs par défaut
	gd: { number }?, -- DEC-157 (GuideSeenRules.Encode) : absent = aucun guide vu
	ho: number?, -- lot 5 de la boucle du début (HandsOnSave.Encode) : absent = rien acheté
	ns: number?, -- partie née avec le nouveau début (HandsOnSave.EncodeMark) : absent = non
}

-- Verrou de session posé par le serveur qui détient le profil.
export type SessionLock = {
	jobId: string,
	sessionId: string, -- GUID propre à un chargement (distingue deux sessions sur le même serveur)
	lockedAt: number, -- os.time() de pose ou de dernier rafraîchissement
}

-- Enveloppe réellement écrite dans le DataStore (clé "player_<UserId>").
export type StoredRecord = {
	data: EncodedPlayerData,
	session: SessionLock?,
}

export type MigrationError = "InvalidRecord" | "UnknownVersion" | "NewerVersion" | "MigrationFailed"

-- Champ corrigé à l'assainissement du chargement (J1-01) : l'appelant le journalise comme anomalie "sanitized".
-- `original` : valeur lue (quelconque) ; `corrected` : valeur retenue. Un champ ABSENT complété par sa valeur
-- par défaut n'est pas une correction (cas normal après une migration qui ajoute un champ), sauf les champs
-- obligatoires dont l'absence peut redonner un avantage : startingBalanceGranted (E2-03) et stars (E5-01).
export type Correction = { field: string, original: unknown, corrected: unknown }

-- Une migration transforme une table de version v en table de version v + 1 (pure, testée).
export type Migration = ({ [string]: any }) -> { [string]: any }

local PlayerData = {}

PlayerData.CURRENT_SCHEMA_VERSION = CURRENT_SCHEMA_VERSION
PlayerData.LEGACY_SCHEMA_VERSION = LEGACY_SCHEMA_VERSION
PlayerData.COLLECTION_SCHEMA_VERSION = COLLECTION_SCHEMA_VERSION
PlayerData.CURVE_B_SCHEMA_VERSION = CURVE_B_SCHEMA_VERSION
PlayerData.MODELS_SCHEMA_VERSION = MODELS_SCHEMA_VERSION
PlayerData.MODELS_CURVE_B_SCHEMA_VERSION = MODELS_CURVE_B_SCHEMA_VERSION
PlayerData.CATALOG_SCHEMA_VERSION = CATALOG_SCHEMA_VERSION
PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION = CATALOG_CURVE_B_SCHEMA_VERSION
-- Versions qu'une conversion peut viser (MigrateTo) : 19 / 20 en jeu ; 17 / 18 pour simuler un serveur d'avant la v19
-- (tests M1 et MET_Debug « SchemaProbe ») ou la bascule d'un profil v17 (tests de la courbe B).
PlayerData.TARGET_VERSIONS = table.freeze({
	17,
	18,
	COLLECTION_SCHEMA_VERSION,
	CURVE_B_SCHEMA_VERSION,
	MODELS_SCHEMA_VERSION,
	MODELS_CURVE_B_SCHEMA_VERSION,
	CATALOG_SCHEMA_VERSION,
	CATALOG_CURVE_B_SCHEMA_VERSION,
})

local INT_MAX = 2 ^ 53

local function isInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

-- Nombre fini (ni NaN ni ±infini).
local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Identifiant d'objectif sauvegardable : lettre puis lettres/chiffres/_, 1..ObjectiveIdMaxLength caractères.
local function isObjectiveKey(value: unknown): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= Limits.ObjectiveIdMaxLength
		and string.match(value, "^%a[%w_]*$") ~= nil
end

-- ===== Migration v1 -> v2 (jalon 2, économie D11) =====
-- v1 : euros entiers, tutorial.step, stats.visitorsServed, objets de station sans niveau ni prix payé.
-- Règles (docs/TechnicalArchitecture.md §5) :
-- - euros -> cents = euros x 100 (valeur non numérique recopiée telle quelle : l'assainissement la traitera).
-- - stats.totalEarned / totalSpent : euros -> centimes (x 100). stats.visitorsServed -> stats.skiersWelcomed
--   (même sens : visiteurs accueillis ; jamais incrémenté en v1). stats.chocolatesServed = 0.
-- - tutorial.step -> objectivesCompleted = {} (ensemble VIDE) : en v1 l'étape n'était qu'un compteur de test
--   (F7 / MET_Debug), sans condition de jeu ni prime. La convertir en objectifs réussis déclarerait réussis des
--   objectifs dont la condition n'a jamais été remplie et priverait le joueur de leurs primes.
-- - startingBalanceGranted = false : aucun profil v1 n'a reçu de solde de départ (Default v1 = 0 €, aucun
--   EconomyService en v1) ; EconomyService le versera au premier chargement en v2.
-- - Station : forme codée v1 -> v2. Niveau 1, non offert, prix payé = prix de niveau 1 de la Config (piste :
--   prix minimal, 150 m) : aucune perte de valeur au remboursement. (En pratique aucun profil v1 ne contient
--   d'objet : aucun service de construction n'existait.) Une entrée de forme inattendue est laissée telle
--   quelle : StationCodec.Decode l'écartera et la comptera.

local SLOPE_MIN_PAID_V1 = Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * Economy.Slope.MinLength

local BUILDING_PAID_V1: { [string]: number } = table.freeze({
	Rental = Economy.Rental.Cost,
	Cafe = Economy.Cafe.Cost,
	Tree = Economy.Decor.Tree,
	Bench = Economy.Decor.Bench,
	Lamp = Economy.Decor.Lamp,
})

local function eurosToCents(value: unknown): unknown
	if isFinite(value) then
		return (value :: number) * 100
	end
	return value
end

local function migrateStationV1(raw: unknown): unknown
	if typeof(raw) ~= "table" then
		return raw
	end
	local station = table.clone(raw :: { [string]: any })
	local function mapList(list: unknown, convert: ({ any }) -> { any }?): unknown
		if typeof(list) ~= "table" then
			return list
		end
		local out = {}
		for index, entry in ipairs(list :: { any }) do
			local converted = if typeof(entry) == "table" then convert(entry :: { any }) else nil
			out[index] = if converted ~= nil then converted else entry
		end
		return out
	end
	station.b = mapList(station.b, function(e: { any }): { any }?
		if #e ~= 5 then
			return nil
		end
		local paid = if typeof(e[2]) == "string" then BUILDING_PAID_V1[e[2]] else nil
		-- Lot 2 : un genre hors du catalogue v1 (fermé) reste à 5 éléments et sera écarté par le décodage (sinon la
		-- garde de publication de StationCodec le garderait comme « genre futur »).
		if paid == nil then
			return nil
		end
		return { e[1], e[2], e[3], e[4], e[5], 1, paid, 0 }
	end)
	station.s = mapList(station.s, function(e: { any }): { any }?
		if #e < 2 then
			return nil
		end
		local out = table.clone(e)
		table.insert(out, 3, SLOPE_MIN_PAID_V1)
		return out
	end)
	station.l = mapList(station.l, function(e: { any }): { any }?
		if #e ~= 6 or e[2] ~= "TBar" then -- v1 : téléski seulement (lot 2 : un autre genre reste écarté)
			return nil
		end
		return { e[1], e[2], e[3], e[4], e[5], e[6], 1, Economy.Lift.Cost }
	end)
	return station
end

-- E2-02 (revue QA jalon 2) : un enregistrement sans champ `euros`, ou qui porte déjà un champ propre au v2
-- (`cents`, `objectivesCompleted`, `startingBalanceGranted`), est un v2 mal étiqueté (restauration maladroite).
-- Le « re-migrer » effacerait le solde et les objectifs et reverserait le solde de départ : la migration
-- ÉCHOUE (RunMigrations -> MigrationFailed -> Kick, aucune écriture). Un champ `euros` présent mais non
-- numérique reste un v1 corrompu, assaini après conversion (comportement J1-01 inchangé).
local V2_ONLY_FIELDS = { "cents", "objectivesCompleted", "startingBalanceGranted" }

local function assertV1Shape(d: { [string]: any })
	if d.euros == nil then
		error("[PlayerData] enregistrement étiqueté v1 sans champ euros (v2 mal étiqueté ?) : migration refusée")
	end
	for _, field in V2_ONLY_FIELDS do
		if d[field] ~= nil then
			error(`[PlayerData] enregistrement étiqueté v1 avec le champ v2 {field} : migration refusée`)
		end
	end
end

local function migrateV1ToV2(d: { [string]: any }): { [string]: any }
	assertV1Shape(d)
	local out = table.clone(d)
	out.schemaVersion = 2
	out.cents = eurosToCents(d.euros)
	out.euros = nil
	out.startingBalanceGranted = false
	if typeof(d.stats) == "table" then
		local stats = table.clone(d.stats)
		stats.totalEarned = eurosToCents(stats.totalEarned)
		stats.totalSpent = eurosToCents(stats.totalSpent)
		stats.skiersWelcomed = stats.visitorsServed
		stats.visitorsServed = nil
		stats.chocolatesServed = 0
		out.stats = stats
	end
	out.tutorial = nil
	out.objectivesCompleted = {}
	out.station = migrateStationV1(d.station)
	return out
end

-- ===== Migration v2 -> v3 (jalon 5 : visiteurs) =====
-- Ajoute réputation (Economy.Reputation.Start = 40), étoiles (0) et décorations offertes en attente (0). Aucun
-- profil v2 n'a pu gagner de réputation (aucun visiteur avant le jalon 5). Même garde que E2-02 : un
-- enregistrement étiqueté v2 qui porte déjà un champ v3 est un v3 mal étiqueté (restauration maladroite) ; le
-- « re-migrer » remettrait la réputation à 40 et les étoiles à 0 (cadeaux reversés) : migration REFUSÉE.
local V3_ONLY_FIELDS = { "reputation", "stars", "giftsPending" }

local function migrateV2ToV3(d: { [string]: any }): { [string]: any }
	for _, field in V3_ONLY_FIELDS do
		if d[field] ~= nil then
			error(`[PlayerData] enregistrement étiqueté v2 avec le champ v3 {field} : migration refusée`)
		end
	end
	local out = table.clone(d)
	out.schemaVersion = 3
	out.reputation = Economy.Reputation.Start
	out.stars = 0
	out.giftsPending = 0
	return out
end

-- ===== Migration v3 -> v4 (phase 2 : écran Paramètres) =====
-- Ajoute les réglages du joueur à leurs valeurs par défaut (forme compacte). Pas de garde « v4 mal étiqueté »
-- (contrairement à E2-02 / v2 -> v3) : les réglages n'ont aucune valeur de jeu ; un v4 réétiqueté v3 perd seulement
-- ses préférences d'affichage, au lieu d'un refus de chargement (Kick).
local function migrateV3ToV4(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = 4
	out.settings = SettingsRules.Encode(SettingsRules.Defaults())
	return out
end

-- ===== Migration v4 -> v5 (phase 3 : cinématiques, D12) =====
-- Ajoute l'ensemble des cinématiques déjà vues. Tout profil v4 a DÉJÀ été chargé au moins une fois : son arrivée est
-- marquée vue (horodatage 0 = « avant le suivi ») et il voit la version courte des retours, pas l'arrivée longue du
-- premier lancement (MET_Debug « Cinematics forget » pour la rejouer en Studio). Pas de garde « v5 mal étiqueté » :
-- aucune valeur de jeu (même raison que v3 -> v4).
local function migrateV4ToV5(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = 5
	out.cinematicsSeen = { Arrival = 0 }
	return out
end

-- ===== Migration v5 -> v6 (phase 3, tranche A : neige, beauté, repère offert) =====
-- Ajoute l'ensemble des repères offerts (vide). La STATION n'est pas réécrite : le format v6 de StationCodec
-- n'ajoute qu'en fin d'entrée (bâtiment 8 -> 12 éléments : couleurs 0 et fineRot 0 ; téléski 8 -> 11 : couleurs 0)
-- et une liste optionnelle `q` (neige) ; une entrée v5 reste lue telle quelle, rien n'est réinterprété. Une piste
-- sans neige sauvegardée reçoit une neige naturelle (0 sur chaque tronçon, SlopeService) : c'est l'état d'une
-- piste jamais damée, le terme Neige vaut 0, l'économie validée (v1.2) est inchangée. Objectifs 11 à 13 : rien à
-- migrer (ensemble ouvert ; ils se valident en jeu). Pas de garde « v6 mal étiqueté » : un v6 réétiqueté v5 perd au
-- pire son droit de repère, que ConstructionService rétablit à partir de l'objectif PostcardStation réussi.
local function migrateV5ToV6(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = 6
	out.landmarkGifts = {}
	return out
end

-- ===== Migration v6 -> v7 (vestiges d'Émile et histoire, D13, DEC-030, GDD v1.4 §11) =====
-- - heritage : vestiges que touche un objet DÉJÀ construit (bâtiment, piste, téléski de la station décodée) = « dégagés »,
--   sans argent ; les autres en ruine (HeritageRules.InitialStates). Jamais de démolition imposée, jamais de réparation
--   supposée. (HeritageService refait la même vérification à chaque chargement : Revalidate.)
-- - story : vide. Les missions dont les objectifs sont déjà réussis sont cochées EN SILENCE au chargement par
--   StoryService (StoryRules.CatchUp) : aucune prime ni trouvaille rétroactive.
-- - stats.customerEarned / bonusEarned / openSeconds : absents -> 0 à l'assainissement (aucune correction).
-- Pas de garde « v7 mal étiqueté » : un v7 réétiqueté v6 perd au pire une buvette réparée (vue « dégagée » sous son
-- café) et ses trouvailles déjà tirées (missions recochées en silence) : aucun gain possible.
local function migrateV6ToV7(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = 7
	local decoded = StationCodec.Decode(d.station)
	out.heritage = HeritageRules.InitialStates(decoded :: any)
	out.story = StoryRules.Encode(StoryRules.Empty())
	return out
end

-- ===== Migration v7 -> v8 (alpha, DEC-035 ; spec phase 4 §3, risque R7) =====
-- Ajoute les champs de l'alpha à leurs valeurs par défaut (AlphaSave.Defaults, forme codée). AUCUN gain rétroactif :
-- away.departedAt = 0 (aucun gain hors ligne au premier chargement de l'alpha), returnReward.anchorAt = 0 (repère posé
-- au premier chargement par le lot 4 : la première récompense vient 20 h plus tard), aucun coffre, aucune découverte,
-- Guide jamais venu. Rien d'autre n'est touché (station, argent, objectifs, histoire identiques).
-- Garde contre la re-migration (même principe que E2-02) : un enregistrement étiqueté v7 qui porte déjà un champ v8 est
-- un v8 mal étiqueté (restauration maladroite) ; le « re-migrer » effacerait la cabane payée 2 400 €, la collection, les
-- coffres, les éclats et le meilleur niveau du Guide (primes reversées) : migration REFUSÉE (MigrationFailed, Kick,
-- aucune écriture ; restauration manuelle par l'historique des versions).
local function migrateV7ToV8(d: { [string]: any }): { [string]: any }
	for _, field in Alpha.V8Fields do
		if d[field] ~= nil then
			error(`[PlayerData] enregistrement étiqueté v7 avec le champ v8 {field} : migration refusée`)
		end
	end
	local out = table.clone(d)
	out.schemaVersion = 8
	local defaults = AlphaSave.Encode(AlphaSave.Defaults()) :: any
	for _, field in Alpha.V8Fields do
		out[field] = defaults[field]
	end
	return out
end

-- ===== Migration v8 -> v9 (refonte des 10 premières minutes, DEC-040 à DEC-047) =====
-- Seuls profils existants : les profils de TEST (_DEV, jamais de production publiée). DEC-047 : construction libre,
-- Léa déjà embauchée au guichet sans débit, niveau 1, XP 0, AUCUNE XP rétroactive (records alignés en silence sur la
-- station au chargement par ProgressService), boosts vides, cadeau du jour 1 prêt, aucune pastille ; objets, argent,
-- objectifs, histoire et niveau des objets inchangés (RefonteSave.MigratedFields).
-- Garde contre la re-migration (comme v8) : un enregistrement étiqueté v8 qui porte déjà un champ v9 est un v9 mal
-- étiqueté ; le re-migrer effacerait niveau, compétences, embauches payées et boosts : migration REFUSÉE
-- (MigrationFailed, Kick, aucune écriture).
local function migrateV8ToV9(d: { [string]: any }): { [string]: any }
	for _, field in RefonteSave.V9Fields do
		if d[field] ~= nil then
			error(`[PlayerData] enregistrement étiqueté v8 avec le champ v9 {field} : migration refusée`)
		end
	end
	local out = table.clone(d)
	out.schemaVersion = 9
	local encoded = RefonteSave.Encode(RefonteSave.MigratedFields()) :: any
	for _, field in RefonteSave.V9Fields do
		out[field] = encoded[field]
	end
	return out
end

-- ===== Migration v9 -> v10 (construction encadrée B6, DEC-048 à DEC-051 ; CONSTRUCTION_ENCADREE §5.3) =====
-- Seul changement de forme : un bâtiment peut porter un 13e élément `spot` (StationCodec v10), qu'un serveur v9
-- écarterait ; la version empêche un serveur v9 de charger (donc d'écraser) un profil v10. La migration ne réécrit
-- RIEN : le rattachement aux emplacements (bâtiments posés librement -> emplacement libre compatible le plus proche,
-- café ramené à la buvette, décors sur un emplacement ou une allée remboursés) est fait à CHAQUE chargement par
-- ConstructionService (SpotRules.Reconcile, idempotent), car il doit aussi suivre un gabarit retouché (point 6) et
-- rembourser par EconomyService. Pas de garde « v10 mal étiqueté » : réétiqueter v10 en v9 ne perd rien (les
-- entrées à 13 éléments restent lisibles par ce code) et ne crée rien.
local function migrateV9ToV10(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = 10
	return out
end

-- ===== Migration v10 -> v11 (grand chalet du sommet, DEC-059 ; GRAND_CHALET §7.2) =====
-- Ajoute `gc = 0` : site non découvert, aucun bloc, aucune soirée (AUCUN gain rétroactif). Rien d'autre n'est touché.
-- Garde contre la re-migration (comme v8 et v9) : un enregistrement étiqueté v10 qui porte déjà `gc` est un v11 mal
-- étiqueté ; le re-migrer effacerait des blocs payés (jusqu'à 255 000 €, jamais remboursés) : migration REFUSÉE
-- (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique des versions).
local function migrateV10ToV11(d: { [string]: any }): { [string]: any }
	if d.gc ~= nil then
		error("[PlayerData] enregistrement étiqueté v10 avec le champ v11 gc : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 11
	out.gc = 0
	return out
end

-- ===== Migration v11 -> v12 (village de montagne, DEC-062, DEC-063 ; VILLAGE.md §7) =====
-- Ajoute `vg = 0` : village fermé, aucune plaque (AUCUN gain rétroactif). Un profil qui a déjà 1 000 clients voit
-- l'ouverture à sa prochaine arrivée (VillageService, stats.skiersWelcomed). Rien d'autre n'est touché.
-- Garde contre la re-migration (comme v10 -> v11) : un enregistrement étiqueté v11 qui porte déjà `vg` est un v12 mal
-- étiqueté ; le re-migrer effacerait des plaques payées (jusqu'à 59 450 €, jamais remboursées) : migration REFUSÉE
-- (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique des versions).
local function migrateV11ToV12(d: { [string]: any }): { [string]: any }
	if d.vg ~= nil then
		error("[PlayerData] enregistrement étiqueté v11 avec le champ v12 vg : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 12
	out.vg = 0
	return out
end

-- ===== Migration v12 -> v13 (contenu de la V1, DEC-066 ; CONTENU_V1 §3.9) =====
-- Ajoute `v1 = 0` : aucune plaque de la V1, emplacements A, apparition inchangée (AUCUN gain rétroactif). Rien d'autre
-- n'est touché (en particulier `away` : son horodatage vaut 0 tant qu'aucun OfflineService ne l'a écrit, donc aucun
-- gain hors ligne au premier chargement après la mise à jour).
-- Garde contre la re-migration (comme v11 -> v12) : un enregistrement étiqueté v12 qui porte déjà `v1` est un v13 mal
-- étiqueté ; le re-migrer effacerait des plaques payées (jusqu'à 111 000 €, jamais remboursées) : migration REFUSÉE
-- (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique des versions).
local function migrateV12ToV13(d: { [string]: any }): { [string]: any }
	if d.v1 ~= nil then
		error("[PlayerData] enregistrement étiqueté v12 avec le champ v13 v1 : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 13
	out.v1 = 0
	return out
end

-- ===== Migration v13 -> v14 (lotissements du village, DEC-068 ; VILLAGE_V2_ETOILES §4) =====
-- Ajoute `vl = 0` : aucun lotissement (AUCUN gain rétroactif). Rien d'autre n'est touché (`vg` ne bouge pas : aucune
-- sauvegarde du village ne casse). Garde contre la re-migration (comme v12 -> v13) : un enregistrement étiqueté v13 qui
-- porte déjà `vl` est un v14 mal étiqueté ; le re-migrer effacerait des lotissements payés (jusqu'à 120 500 €, jamais
-- remboursés) : migration REFUSÉE (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique).
local function migrateV13ToV14(d: { [string]: any }): { [string]: any }
	if d.vl ~= nil then
		error("[PlayerData] enregistrement étiqueté v13 avec le champ v14 vl : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 14
	out.vl = 0
	return out
end

-- ===== Migration v14 -> v15 (niveaux des commerces du village, DEC-087 ; VILLAGE_NIVEAUX §4) =====
-- Ajoute `vn = 0` : aucun niveau 2 ou 3 (AUCUN gain rétroactif). Rien d'autre n'est touché. Garde contre la re-migration
-- (comme v13 -> v14) : un enregistrement étiqueté v14 qui porte déjà `vn` est un v15 mal étiqueté ; le re-migrer
-- effacerait des niveaux payés (jusqu'à 53 500 €, jamais remboursés) : migration REFUSÉE (MigrationFailed, Kick, aucune
-- écriture ; restauration manuelle par l'historique). Un serveur plus ancien (v14) refuse un profil v15 (NewerVersion) :
-- un retour en arrière du jeu ne peut pas effacer ces achats.
local function migrateV14ToV15(d: { [string]: any }): { [string]: any }
	if d.vn ~= nil then
		error("[PlayerData] enregistrement étiqueté v14 avec le champ v15 vn : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 15
	out.vn = 0
	return out
end

-- ===== Migration v15 -> v16 (coffres, boutique, quêtes, courses, Album des légendes ; DEC-089, lot G1) =====
-- Ajoute les 5 champs v16 à leurs valeurs par défaut (forme disque, Utilities/LiveSave) : aucune garantie entamée,
-- aucun achat, aucune quête, aucun record, aucun visiteur venu (AUCUN gain rétroactif). Rien d'autre n'est touché.
-- Garde contre la re-migration (comme v14 -> v15) : un enregistrement étiqueté v15 qui porte déjà un champ v16 est un
-- v16 mal étiqueté ; le re-migrer effacerait des compteurs de garantie, des pages d'album récupérées ou des records :
-- migration REFUSÉE (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique). Un serveur plus
-- ancien (v15) refuse un profil v16 (NewerVersion).
local function migrateV15ToV16(d: { [string]: any }): { [string]: any }
	if LiveSave.HasAnyField(d) then
		error("[PlayerData] enregistrement étiqueté v15 avec un champ v16 : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 16
	local encoded = LiveSave.Encode(LiveSave.Defaults())
	for _, field in LiveSave.V16Fields do
		out[field] = (encoded :: any)[field]
	end
	return out
end

-- ===== Migration v16 -> v17 (chalets 2 et 3 de l'après-chalet, DEC-092) =====
-- Ajoute `ac = 0` : aucun morceau, aucun style payant, styles gratuits choisis (AUCUN gain rétroactif). Rien d'autre
-- n'est touché. Garde contre la re-migration (comme v14 -> v15) : un enregistrement étiqueté v16 qui porte déjà `ac`
-- est un v17 mal étiqueté ; le re-migrer effacerait des morceaux et des styles payés (jamais remboursés) : migration
-- REFUSÉE (MigrationFailed, Kick, aucune écriture ; restauration manuelle par l'historique). Un serveur plus ancien
-- (v16) refuse un profil v17 (NewerVersion) : un retour en arrière du jeu ne peut pas effacer ces achats.
local function migrateV16ToV17(d: { [string]: any }): { [string]: any }
	if d.ac ~= nil then
		error("[PlayerData] enregistrement étiqueté v16 avec le champ v17 ac : migration refusée")
	end
	local out = table.clone(d)
	out.schemaVersion = 17
	out.ac = 0
	return out
end

-- ===== Migration v17 -> v18, puis v19 -> v20 depuis le schéma v19 (courbe B, DEC-093 ; ARGENT_QUI_ACCELERE §23 ;
-- relecture QA MA2 à MA4) =====
-- Appliquée SEULEMENT quand la version visée porte la courbe B (EconomyRenown.Enabled = true, ou MET_Debug
-- « RenownDryRun » en lecture seule), dans le même UpdateAsync que le chargement (PlayerDataService.tryAcquire), une
-- seule fois. La copie rn.b garde la version d'avant (17 ou 19) :
-- - argent : RenownRules.MigrateMoney (t équivalent borné à la table, solde = min(floor(solde × F), max(solde, nouveau
--   cumul), MaxCents) jamais sous l'ancien, cumuls au même rapport, puis en EUROS entiers + restes) ;
-- - prix payé de chaque objet de la station = min(floor(paid × F), plafond B de l'objet : EconomyRules.RenownPaidCeiling) ;
-- - copie des 5 valeurs d'avant (+ F) dans rn.b (RenownRules.Restore) ; rn.m = horodatage ; niveaux sans fin à 0.
-- Idempotence : un profil v18 ne repasse jamais ici (RunMigrations s'arrête à la version visée). Garde contre la
-- re-migration (comme v16 -> v17) : un enregistrement étiqueté v17 qui porte déjà `rn` est un v18 mal étiqueté ; le
-- re-migrer multiplierait encore le solde (jusqu'à × 3 millions) : migration REFUSÉE (MigrationFailed, Kick, aucune
-- écriture ; restauration par RenownRules.Restore ou par l'historique des versions).
-- Non convertis (aucun gain possible ; écrit pour la relecture) : `paid` du personnel (crew), référence hors ligne
-- (away.refCents : ancienne échelle, le premier gain hors ligne après la bascule est donc plus petit), quêtes déjà tirées.
local function migrateToCurveB(d: { [string]: any }, now: number, toVersion: number): { [string]: any }
	local fromVersion = d.schemaVersion
	if d.rn ~= nil then
		error(
			`[PlayerData] enregistrement étiqueté v{fromVersion} avec le champ rn de la courbe B : migration refusée`
		)
	end
	local out = table.clone(d)
	out.schemaVersion = toVersion
	local stats = if typeof(d.stats) == "table" then table.clone(d.stats) else {}
	local function int(value: unknown): number
		return RenownRules.ToInt(value, 0, RenownRules.MaxSafe, 0)
	end
	local before: Renown.MoneyBefore = {
		cents = int(d.cents),
		totalEarned = int(stats.totalEarned),
		customerEarned = int(stats.customerEarned),
		bonusEarned = int(stats.bonusEarned),
	}
	local after = RenownRules.MigrateMoney(before)
	out.cents = after.cents
	stats.totalEarned = after.totalEarned
	stats.customerEarned = after.customerEarned
	stats.bonusEarned = after.bonusEarned
	out.stats = stats
	if typeof(d.station) == "table" then
		out.station = RenownRules.MapStationPaid(
			d.station,
			function(kind: unknown, level: unknown, paid: number): number
				local levelNumber = if typeof(level) == "number" then level else nil
				return RenownRules.MigratePaid(paid, after.factor, EconomyRules.RenownPaidCeiling(kind, levelNumber))
			end
		)
	end
	local rn = RenownRules.Defaults()
	rn.migratedAt = now
	rn.backup = {
		cents = before.cents,
		totalEarned = before.totalEarned,
		customerEarned = before.customerEarned,
		bonusEarned = before.bonusEarned,
		version = fromVersion,
		factor = after.factor,
	}
	rn.rest = after.rest
	out.rn = RenownRules.Encode(rn)
	return out
end

local function migrateV17ToV18(d: { [string]: any }, now: number): { [string]: any }
	return migrateToCurveB(d, now, Renown.SchemaVersion)
end

-- ===== Migration v17 -> v19 (collection v6 protégée, DEC-097 point 29 ; relecture QA M1, M2) =====
-- Change seulement la version : la collection v6 est déjà lue telle quelle (bits, ancienne liste `o` migrée à la
-- lecture), l'historique des coffres absent vaut une liste vide, et `n` (longueur de l'ordre figé) est écrit à la
-- prochaine sauvegarde. AUCUN gain, aucune perte. Idempotente : un v19 réétiqueté v17 garde tout (pas de garde
-- nécessaire, rien n'est remis à zéro). Un serveur d'avant la v19 refuse un profil v19 (NewerVersion).
local function migrateV17ToV19(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = COLLECTION_SCHEMA_VERSION
	return out
end

-- ===== Migration v18 -> v20 (courbe B déjà appliquée, collection v6 protégée) =====
-- Change seulement la version (même règle que v17 -> v19) ; `rn` et l'argent en euros sont gardés tels quels.
local function migrateV18ToV20(d: { [string]: any }): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = CURVE_B_SCHEMA_VERSION
	return out
end

-- ===== Migrations v19 -> v21 et v20 -> v22 (modèles de station, DEC-098 ; MODELES_STATION §7) =====
-- Ajoutent `md` = 0 (« à choisir » : le modèle le plus proche est choisi au premier chargement avec le drapeau
-- StationModels, par StationModelService, d'après les bâtiments et les modèles débloqués), `mu` = 0, `dk` et `dr`
-- vides. Aucun décor déplacé, aucun argent, aucune perte : les champs existants ne changent pas. Idempotentes : un
-- enregistrement mal étiqueté qui porte déjà ces champs les GARDE (rien n'est remis à zéro). Un serveur d'avant la
-- v21 (19 / 20) refuse un profil v21 / v22 (NewerVersion), donc ne réécrit jamais un profil sans ses champs.
-- Point 6.8 (mission 2.1, CHAPITRE_02 §9) : un télésiège posé ailleurs que sur la ligne EmileChair (pose libre d'avant
-- B6, MET_Debug) y est remis (Utilities/ChairLine.MigrateRaw : gares seulement ; niveau, prix payé, couleurs,
-- identifiant et sections gardés ; un télésiège en trop est retiré et remboursé par la reconstruction, plafond 1).
local function addModelsFields(d: { [string]: any }, toVersion: number): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = toVersion
	local station = out.station
	if typeof(station) == "table" and typeof(station.l) == "table" then
		local lifts, changed = ChairLine.MigrateRaw(station.l)
		if changed then
			local copy = table.clone(station)
			copy.l = lifts
			out.station = copy
		end
	end
	if out.md == nil then
		out.md = 0
	end
	if out.mu == nil then
		out.mu = 0
	end
	if out.dk == nil then
		out.dk = {}
	end
	if out.dr == nil then
		out.dr = {}
	end
	return out
end

local function migrateV19ToV21(d: { [string]: any }): { [string]: any }
	return addModelsFields(d, MODELS_SCHEMA_VERSION)
end

local function migrateV20ToV22(d: { [string]: any }): { [string]: any }
	return addModelsFields(d, MODELS_CURVE_B_SCHEMA_VERSION)
end

-- ===== Migrations v21 -> v23 et v22 -> v24 (catalogue v7, COFFRES_V7 §11.2) =====
-- Convertit l'ordre figé v6 -> v7 (Utilities/CatalogRemap) : collection, décors posés, album. Aucun argent ; les objets
-- retirés possédés deviennent des éclats. Le bilan part dans le champ TRANSITOIRE `_catalogV7` (jamais sauvegardé :
-- reconcile ne le recopie pas), journalisé comme anomalie « catalogV7 » (et « removedLimited ») par l'appelant.
-- Garde contre une double conversion : une collection dont l'ordre écrit `n` dépasse 113 est déjà en v7.
local function toCatalogV7(d: { [string]: any }, toVersion: number): { [string]: any }
	local out = table.clone(d)
	out.schemaVersion = toVersion
	local collection = out.collection
	local n = if typeof(collection) == "table" then CollectionSave.OrderLength(collection) else nil
	if typeof(collection) == "table" and (n == nil or n <= V6_ORDER_LENGTH) then
		local remapped, report = CatalogRemap.Collection(collection)
		out.collection = remapped
		out._catalogV7 = report
		local dk, cleared = CatalogRemap.Decor(out.dk)
		if dk ~= nil then
			out.dk = dk
			report.dropped += cleared
		end
		local shop = CatalogRemap.Shop(out.shop)
		if shop ~= nil then
			out.shop = shop
		end
	end
	return out
end

local function migrateV21ToV23(d: { [string]: any }): { [string]: any }
	return toCatalogV7(d, CATALOG_SCHEMA_VERSION)
end

local function migrateV22ToV24(d: { [string]: any }): { [string]: any }
	return toCatalogV7(d, CATALOG_CURVE_B_SCHEMA_VERSION)
end

-- MIGRATIONS[v] : version v -> v + 1. (Le schéma brouillon de la phase 1 vivait dans un autre store : aucune
-- migration depuis lui.) La migration v17 -> v18 dépend de l'horloge : ajoutée par migrationsAt(now).
local MIGRATIONS: { [number]: Migration } = {
	[1] = migrateV1ToV2,
	[2] = migrateV2ToV3,
	[3] = migrateV3ToV4,
	[4] = migrateV4ToV5,
	[5] = migrateV5ToV6,
	[6] = migrateV6ToV7,
	[7] = migrateV7ToV8,
	[8] = migrateV8ToV9,
	[9] = migrateV9ToV10,
	[10] = migrateV10ToV11,
	[11] = migrateV11ToV12,
	[12] = migrateV12ToV13,
	[13] = migrateV13ToV14,
	[14] = migrateV14ToV15,
	[15] = migrateV15ToV16,
	[16] = migrateV16ToV17,
}

-- Chaîne vers une version visée (PlayerData.TARGET_VERSIONS). Les migrations de la courbe B dépendent de l'horloge.
-- 17 : rien après v17 ; 18 : 17 -> 18 ; 19 : 17 -> 19 ; 20 : 17 -> 19 -> 20, 18 -> 20, 19 -> 20 (argent converti une
-- seule fois, copie `rn.b` avec la version d'avant).
local function migrationsFor(now: number, targetVersion: number): { [number]: Migration }
	local list = table.clone(MIGRATIONS)
	if targetVersion == Renown.SchemaVersion then
		list[LEGACY_SCHEMA_VERSION] = function(d: { [string]: any }): { [string]: any }
			return migrateV17ToV18(d, now)
		end
	elseif targetVersion == COLLECTION_SCHEMA_VERSION then
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
	elseif targetVersion == CURVE_B_SCHEMA_VERSION then
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
		list[Renown.SchemaVersion] = migrateV18ToV20
		list[COLLECTION_SCHEMA_VERSION] = function(d: { [string]: any }): { [string]: any }
			return migrateToCurveB(d, now, CURVE_B_SCHEMA_VERSION)
		end
	elseif targetVersion == MODELS_SCHEMA_VERSION then
		-- 17 -> 19 -> 21 (un profil 18 / 20 de la courbe B est refusé avant, par MigrateTo).
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
		list[COLLECTION_SCHEMA_VERSION] = migrateV19ToV21
	elseif targetVersion == MODELS_CURVE_B_SCHEMA_VERSION then
		-- 17 -> 19 -> 21 -> 22 ; 18 -> 20 -> 22 ; 19 -> 21 -> 22 ; 20 -> 22 ; 21 -> 22 (argent converti une seule fois,
		-- copie `rn.b` avec la version d'avant : 21 ou 17).
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
		list[Renown.SchemaVersion] = migrateV18ToV20
		list[COLLECTION_SCHEMA_VERSION] = migrateV19ToV21
		list[CURVE_B_SCHEMA_VERSION] = migrateV20ToV22
		list[MODELS_SCHEMA_VERSION] = function(d: { [string]: any }): { [string]: any }
			return migrateToCurveB(d, now, MODELS_CURVE_B_SCHEMA_VERSION)
		end
	elseif targetVersion == CATALOG_SCHEMA_VERSION then
		-- 17 -> 19 -> 21 -> 23 (un profil 18 / 20 / 22 de la courbe B est refusé avant, par MigrateTo).
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
		list[COLLECTION_SCHEMA_VERSION] = migrateV19ToV21
		list[MODELS_SCHEMA_VERSION] = migrateV21ToV23
	elseif targetVersion == CATALOG_CURVE_B_SCHEMA_VERSION then
		-- 17 -> 19 -> 21 -> 23 -> 24 ; 18 -> 20 -> 22 -> 24 ; 21 -> 23 -> 24 ; 22 -> 24 ; 23 -> 24 (argent converti une
		-- seule fois, copie `rn.b` avec la version d'avant : 23 ou 17).
		list[LEGACY_SCHEMA_VERSION] = migrateV17ToV19
		list[Renown.SchemaVersion] = migrateV18ToV20
		list[COLLECTION_SCHEMA_VERSION] = migrateV19ToV21
		list[CURVE_B_SCHEMA_VERSION] = migrateV20ToV22
		list[MODELS_SCHEMA_VERSION] = migrateV21ToV23
		list[MODELS_CURVE_B_SCHEMA_VERSION] = migrateV22ToV24
		list[CATALOG_SCHEMA_VERSION] = function(d: { [string]: any }): { [string]: any }
			return migrateToCurveB(d, now, CATALOG_CURVE_B_SCHEMA_VERSION)
		end
	end
	return list
end

-- J1-01 : un nombre fini est BORNÉ (partie entière puis clamp dans [min, max]) au lieu d'être remis à zéro ;
-- seule une valeur qui n'est pas un nombre fini prend la valeur de repli. Toute valeur présente et modifiée
-- est ajoutée à `corrections`. countAbsent : un champ ABSENT compte aussi comme correction (E2-03, E5-01).
local function sanitizeInteger(
	value: unknown,
	min: number,
	max: number,
	fallback: number,
	field: string,
	corrections: { Correction },
	countAbsent: boolean?
): number
	local result: number
	if isFinite(value) then
		result = math.clamp(math.floor(value :: number), min, max)
	else
		result = fallback
	end
	if (value ~= nil or countAbsent == true) and value ~= result then
		table.insert(corrections, { field = field, original = value, corrected = result })
	end
	return result
end

-- Nombre fini (non forcément entier) borné dans [min, max] ; valeur non numérique, NaN ou infinie -> repli.
local function sanitizeNumber(
	value: unknown,
	min: number,
	max: number,
	fallback: number,
	field: string,
	corrections: { Correction }
): number
	local result = if isFinite(value) then math.clamp(value :: number, min, max) else fallback
	if value ~= nil and value ~= result then
		table.insert(corrections, { field = field, original = value, corrected = result })
	end
	return result
end

-- countAbsent : un champ ABSENT compte aussi comme correction (champ obligatoire du schéma courant, E2-03).
local function sanitizeBoolean(
	value: unknown,
	fallback: boolean,
	field: string,
	corrections: { Correction },
	countAbsent: boolean?
): boolean
	if typeof(value) == "boolean" then
		return value
	end
	if value ~= nil or countAbsent == true then
		table.insert(corrections, { field = field, original = value, corrected = fallback })
	end
	return fallback
end

function PlayerData.Default(now: number): PlayerData
	local alpha = AlphaSave.Defaults()
	local refonte = RefonteSave.Defaults()
	local live = LiveSave.Defaults()
	return {
		schemaVersion = CURRENT_SCHEMA_VERSION,
		cents = 0,
		startingBalanceGranted = false,
		station = Station.Empty(),
		stats = {
			totalEarned = 0,
			totalSpent = 0,
			playTimeSeconds = 0,
			sessionCount = 0,
			skiersWelcomed = 0,
			chocolatesServed = 0,
			customerEarned = 0,
			bonusEarned = 0,
			openSeconds = 0,
			bestArrivalsTenths = 0,
		},
		objectivesCompleted = {},
		reputation = Economy.Reputation.Start,
		stars = 0,
		giftsPending = 0,
		settings = SettingsRules.Defaults(),
		cinematicsSeen = {},
		landmarkGifts = {},
		heritage = {},
		story = StoryRules.Empty(),
		domain = alpha.domain,
		staff = alpha.staff,
		away = alpha.away,
		returnReward = alpha.returnReward,
		chalet = alpha.chalet,
		collection = alpha.collection,
		discoveries = alpha.discoveries,
		guide = alpha.guide,
		social = alpha.social,
		onboarding = refonte.onboarding,
		crew = refonte.crew,
		upgrades = refonte.upgrades,
		progress = refonte.progress,
		boosts = refonte.boosts,
		daily = refonte.daily,
		gc = 0,
		vg = 0,
		v1 = 0,
		vl = 0,
		vn = 0,
		ac = 0,
		-- v18 : profil NEUF créé directement dans la courbe B (aucune copie : rien à restaurer).
		rn = if Renown.IsCurveB(CURRENT_SCHEMA_VERSION) then RenownRules.Defaults() else nil,
		chestPity = live.chestPity,
		chestStock = live.chestStock,
		shop = live.shop,
		quests = live.quests,
		races = live.races,
		legends = live.legends,
		-- v21 : profil neuf = modèle 1 (le Réveil), rien d'annoncé, aucun décor.
		models = StationModelSave.Defaults(),
		createdAt = now,
		lastSavedAt = now,
		lastLogoutAt = 0,
		processedPurchases = {},
		reach = CommunityRules.Defaults(),
		guides = GuideSeenRules.New(),
		handsOn = 0,
		handsOnBorn = false,
	}
end

-- Applique les migrations chaînées de raw.schemaVersion jusqu'à targetVersion.
-- Exposé pour les tests (migrations factices) ; Migrate l'appelle avec MIGRATIONS et la version courante.
function PlayerData.RunMigrations(
	raw: { [string]: any },
	migrations: { [number]: Migration },
	targetVersion: number
): ({ [string]: any }?, MigrationError?)
	local data = raw
	local version = data.schemaVersion
	if not isInteger(version) or version < 1 then
		return nil, "UnknownVersion"
	end
	if version > targetVersion then
		return nil, "NewerVersion"
	end
	while data.schemaVersion < targetVersion do
		local fromVersion = data.schemaVersion
		local step = migrations[fromVersion]
		if step == nil then
			return nil, "MigrationFailed"
		end
		local ok, result = pcall(step, data)
		-- Une étape avance d'au moins une version sans dépasser la cible (17 -> 19 et 18 -> 20 sautent une version de
		-- l'autre économie, voir CURRENT_SCHEMA_VERSION).
		if
			not ok
			or typeof(result) ~= "table"
			or not isInteger(result.schemaVersion)
			or result.schemaVersion <= fromVersion
			or result.schemaVersion > targetVersion
		then
			return nil, "MigrationFailed"
		end
		data = result
	end
	return data, nil
end

-- Sous-table attendue : une valeur présente mais qui n'est pas une table est une correction (remplacée par {}).
local function subTable(value: unknown, field: string, corrections: { Correction }): { [any]: any }
	if typeof(value) == "table" then
		return value :: any
	end
	if value ~= nil then
		table.insert(corrections, { field = field, original = value, corrected = "{}" })
	end
	return {}
end

-- Ensemble des objectifs réussis : clés au format d'identifiant, valeurs = horodatage entier >= 0. Entrées
-- invalides écartées (une correction globale) ; au-delà de SchemaMaxObjectives, les clés en surplus (ordre
-- alphabétique) sont écartées. Les identifiants inconnus de la Config sont CONSERVÉS (jamais repayés).
local function sanitizeObjectives(value: unknown, corrections: { Correction }): ObjectiveSet
	local raw = subTable(value, "objectivesCompleted", corrections)
	local keys: { string } = {}
	local invalid = 0
	for key, completedAt in raw do
		if isObjectiveKey(key) and isInteger(completedAt) and completedAt >= 0 and completedAt <= INT_MAX then
			table.insert(keys, key)
		else
			invalid += 1
		end
	end
	table.sort(keys)
	local result: ObjectiveSet = {}
	for index, key in keys do
		if index <= Limits.SchemaMaxObjectives then
			result[key] = raw[key]
		else
			invalid += 1
		end
	end
	if invalid > 0 then
		table.insert(corrections, {
			field = "objectivesCompleted",
			original = `{invalid} entrée(s) invalide(s) ou en surplus`,
			corrected = "écartées",
		})
	end
	return result
end

-- Cinématiques déjà vues (v5) : mêmes règles de forme que les objectifs (identifiant, horodatage entier >= 0), au plus
-- SchemaMaxCinematics entrées. Les identifiants inconnus de la Config sont conservés (sans effet).
local function sanitizeSeen(value: unknown, corrections: { Correction }): SeenSet
	local raw = subTable(value, "cinematicsSeen", corrections)
	local keys: { string } = {}
	local invalid = 0
	for key, seenAt in raw do
		-- -1 : aide oubliée par « Revoir les aides » (CinematicRules.Forgotten, QA m8) ; 0 : vue avant le suivi (v5).
		if isObjectiveKey(key) and isInteger(seenAt) and seenAt >= -1 and seenAt <= INT_MAX then
			table.insert(keys, key)
		else
			invalid += 1
		end
	end
	-- QA m4 : en cas de surplus, les identifiants écrits par le serveur (« Heritage » : téléski restauré, accueil fini)
	-- passent en premier ; puis ordre alphabétique (stable).
	table.sort(keys, function(a: string, b: string): boolean
		local serverA = table.find(Cinematics.ServerSeenIds, a) ~= nil
		local serverB = table.find(Cinematics.ServerSeenIds, b) ~= nil
		if serverA ~= serverB then
			return serverA
		end
		return a < b
	end)
	local result: SeenSet = {}
	for index, key in keys do
		if index <= Limits.SchemaMaxCinematics then
			result[key] = raw[key]
		else
			invalid += 1
		end
	end
	if invalid > 0 then
		table.insert(corrections, {
			field = "cinematicsSeen",
			original = `{invalid} entrée(s) invalide(s) ou en surplus`,
			corrected = "écartées",
		})
	end
	return result
end

-- Repères offerts (v6) : clé = genre de bâtiment du catalogue Station, valeur = horodatage entier >= 0, au plus
-- SchemaMaxLandmarkGifts entrées. Un genre inconnu est écarté (un droit de pose n'a de sens que pour un genre posable).
local function sanitizeLandmarkGifts(value: unknown, corrections: { Correction }): GiftSet
	local raw = subTable(value, "landmarkGifts", corrections)
	local keys: { string } = {}
	local invalid = 0
	for key, grantedAt in raw do
		if
			typeof(key) == "string"
			and Station.BuildingKinds[key] == true
			and isInteger(grantedAt)
			and grantedAt >= 0
			and grantedAt <= INT_MAX
		then
			table.insert(keys, key)
		else
			invalid += 1
		end
	end
	table.sort(keys)
	local result: GiftSet = {}
	for index, key in keys do
		if index <= Limits.SchemaMaxLandmarkGifts then
			result[key] = raw[key]
		else
			invalid += 1
		end
	end
	if invalid > 0 then
		table.insert(corrections, {
			field = "landmarkGifts",
			original = `{invalid} entrée(s) invalide(s) ou en surplus`,
			corrected = "écartées",
		})
	end
	return result
end

-- Complète et assainit une table au schéma courant (forme codée) et décode la station.
-- Renvoie aussi le nombre d'objets de station écartés et la liste des champs corrigés (à journaliser par
-- l'appelant).
local function reconcile(
	raw: { [string]: any },
	now: number,
	targetVersion: number
): (PlayerData, number, { Correction })
	local corrections: { Correction } = {}
	-- v18 (courbe B) : solde jusqu'à Guards.MaxCents, cumuls en euros jusqu'à 2^53 - 1.
	local renownProfile = Renown.IsCurveB(targetVersion)
	local statMax = if renownProfile then RenownRules.MaxSafe else INT_MAX
	local rawStats = subTable(raw.stats, "stats", corrections)
	local rawPurchases = subTable(raw.processedPurchases, "processedPurchases", corrections)
	local purchases: { [string]: number } = {}
	local droppedPurchases = 0
	for key, value in rawPurchases do
		if typeof(key) == "string" and isInteger(value) then
			purchases[key] = value
		else
			droppedPurchases += 1
		end
	end
	if droppedPurchases > 0 then
		table.insert(corrections, {
			field = "processedPurchases",
			original = `{droppedPurchases} entrée(s) invalide(s)`,
			corrected = "écartées",
		})
	end
	local station, dropped = StationCodec.Decode(raw.station)
	local createdAt = sanitizeInteger(raw.createdAt, 0, INT_MAX, now, "createdAt", corrections)
	-- v4 : réglages tolérants (valeur invalide -> bornée ou défaut) ; champ absent = défauts sans correction.
	local settings, settingsFixed = SettingsRules.Decode(raw.settings)
	if settingsFixed > 0 then
		table.insert(corrections, {
			field = "settings",
			original = `{settingsFixed} valeur(s) invalide(s)`,
			corrected = "défauts",
		})
	end
	local function stat(field: string): number
		return sanitizeInteger(rawStats[field], 0, statMax, 0, `stats.{field}`, corrections)
	end
	-- v18 : champ `rn` (RenownRules.Decode : absent -> défauts sans correction ; invalides bornés).
	local rn: Renown.RenownData? = nil
	if renownProfile then
		local decoded, rnFixed = RenownRules.Decode(raw.rn)
		rn = decoded
		if rnFixed > 0 then
			table.insert(corrections, {
				field = "rn",
				original = `{rnFixed} valeur(s) invalide(s)`,
				corrected = "bornées",
			})
		end
	end
	-- v7 : vestiges (identifiants du catalogue, états -1 / 0 / id d'objet) et histoire (missions, trouvailles, compteurs).
	local heritage, heritageDropped = HeritageRules.Sanitize(raw.heritage)
	if heritageDropped > 0 then
		table.insert(corrections, {
			field = "heritage",
			original = `{heritageDropped} entrée(s) invalide(s)`,
			corrected = "écartées",
		})
	end
	-- v21 : modèles de station (StationModelSave.Decode : absents -> défauts sans correction ; invalides bornés).
	local models, modelsFixed = StationModelSave.Decode(raw.md, raw.mu, raw.dk, raw.dr)
	if modelsFixed > 0 then
		table.insert(corrections, {
			field = "models",
			original = `{modelsFixed} valeur(s) invalide(s)`,
			corrected = "défauts ou bornées",
		})
	end
	-- DEC-148 : `rc` (absent -> défauts sans correction ; illisible -> 0, compté).
	local reach, reachFixed = CommunityRules.Decode(raw.rc)
	if reachFixed > 0 then
		table.insert(corrections, {
			field = "reach",
			original = `{reachFixed} valeur(s) invalide(s)`,
			corrected = "0",
		})
	end
	-- DEC-157 : `gd` (absent -> rien vu sans correction ; illisible -> rien vu, compté).
	local guides, guidesFixed = GuideSeenRules.Decode(raw.gd)
	if guidesFixed > 0 then
		table.insert(corrections, {
			field = "guides",
			original = `{guidesFixed} valeur(s) invalide(s)`,
			corrected = "écartées",
		})
	end
	-- Lot 5 de la boucle du début : `ho` (absent -> 0 sans correction ; illisible -> 0, hors bornes -> borné, compté).
	local handsOn, handsOnFixed = HandsOnSave.Decode(raw.ho)
	if handsOnFixed > 0 then
		table.insert(corrections, {
			field = "handsOn",
			original = tostring(raw.ho),
			corrected = handsOn,
		})
	end
	local handsOnBorn, handsOnBornFixed = HandsOnSave.DecodeMark(raw.ns)
	if handsOnBornFixed > 0 then
		table.insert(corrections, { field = "handsOnBorn", original = tostring(raw.ns), corrected = handsOnBorn })
	end
	-- v23 / v24 : bilan de la conversion du catalogue v7 (champ transitoire de toCatalogV7, jamais sauvegardé).
	local catalogV7 = raw._catalogV7
	if typeof(catalogV7) == "table" then
		if (catalogV7.removed or 0) > 0 or (catalogV7.dropped or 0) > 0 then
			table.insert(corrections, {
				field = "catalogV7",
				original = `{catalogV7.removed or 0} objet(s) retiré(s), {catalogV7.dropped or 0} entrée(s) écartée(s)`,
				corrected = `{catalogV7.shards or 0} éclat(s)`,
			})
		end
		if catalogV7.removedLimited == true then
			table.insert(corrections, {
				field = "removedLimited",
				original = "LtdCarnivalMask",
				corrected = "retiré sans éclats",
			})
		end
	end
	local story, storyDropped = StoryRules.Sanitize(raw.story)
	if storyDropped > 0 then
		table.insert(corrections, {
			field = "story",
			original = `{storyDropped} entrée(s) invalide(s)`,
			corrected = "écartées ou bornées",
		})
	end
	-- v8 : champs de l'alpha (AlphaSave.Decode : absents -> défauts sans correction ; invalides bornés ou écartés).
	local alpha, alphaFixes = AlphaSave.Decode(raw)
	for _, fix in alphaFixes do
		table.insert(corrections, {
			field = fix.field,
			original = `{fix.fixed} valeur(s) invalide(s) ou en surplus`,
			corrected = "bornées ou écartées",
		})
	end
	-- v9 : champs de la refonte (RefonteSave.Decode : absents -> défauts sans correction ; invalides bornés ou écartés).
	local refonte, refonteFixes = RefonteSave.Decode(raw)
	for _, fix in refonteFixes do
		table.insert(corrections, {
			field = fix.field,
			original = `{fix.fixed} valeur(s) invalide(s) ou en surplus`,
			corrected = "bornées ou écartées",
		})
	end
	-- v11 : grand chalet (SummitRules.Sanitize : absent -> 0 sans correction ; un bloc sans ses prérequis est GARDÉ et
	-- signalé "summitOrphan" ; jamais de remboursement).
	local gc, summitIssues = SummitRules.Sanitize(raw.gc, now)
	for _, issue in summitIssues do
		table.insert(corrections, {
			field = "gc",
			original = if issue == "orphan" then "summitOrphan" else `{issue} ({tostring(raw.gc)})`,
			corrected = if issue == "orphan" then "gardé" else gc,
		})
	end
	-- v12 : village (VillageRules.Sanitize : absent -> 0 sans correction ; une étape sans l'étape précédente est GARDÉE et
	-- signalée "villageOrphan" ; un site B sans 1re étape -> A ; jamais de remboursement).
	local vg, villageIssues = VillageRules.Sanitize(raw.vg)
	for _, issue in villageIssues do
		table.insert(corrections, {
			field = "vg",
			original = if issue == "orphan" then "villageOrphan" else `{issue} ({tostring(raw.vg)})`,
			corrected = if issue == "orphan" then "gardé" else vg,
		})
	end
	-- v13 : contenu de la V1 (V1Save.Sanitize : absent -> 0 sans correction ; une étape sans l'étape précédente est
	-- GARDÉE et signalée "v1Orphan" ; emplacement inexistant -> A ; apparition à la cabane sans cabane -> retirée).
	local v1, v1Issues = V1Save.Sanitize(raw.v1)
	for _, issue in v1Issues do
		table.insert(corrections, {
			field = "v1",
			original = if issue == "orphan" then "v1Orphan" else `{issue} ({tostring(raw.v1)})`,
			corrected = if issue == "orphan" then "gardé" else v1,
		})
	end
	-- v14 : lotissements du village (VillageRules.SanitizeLots : absent -> 0 sans correction ; un lotissement sans le
	-- précédent ou sans village complet est GARDÉ et signalé "lotOrphan" ; jamais de remboursement).
	local vl, lotIssues = VillageRules.SanitizeLots(raw.vl, vg)
	for _, issue in lotIssues do
		table.insert(corrections, {
			field = "vl",
			original = if issue == "orphan" then "lotOrphan" else `{issue} ({tostring(raw.vl)})`,
			corrected = if issue == "orphan" then "gardé" else vl,
		})
	end
	-- v15 : niveaux des commerces du village (VillageLevelRules.Sanitize : absent -> 0 sans correction ; une plaque sans
	-- son prérequis est GARDÉE et signalée "levelOrphan" ; jamais de remboursement).
	local vn, levelIssues = VillageLevelRules.Sanitize(raw.vn, vg)
	for _, issue in levelIssues do
		table.insert(corrections, {
			field = "vn",
			original = if issue == "orphan" then "levelOrphan" else `{issue} ({tostring(raw.vn)})`,
			corrected = if issue == "orphan" then "gardé" else vn,
		})
	end
	-- v17 : chalets 2 et 3 (AfterChaletRules.Sanitize : absent -> 0 sans correction ; un morceau sans le précédent est
	-- GARDÉ et signalé "afterChaletOrphan" ; un style choisi non possédé revient au style gratuit ; jamais de
	-- remboursement).
	local ac, afterIssues = AfterChaletRules.Sanitize(raw.ac)
	for _, issue in afterIssues do
		table.insert(corrections, {
			field = "ac",
			original = if issue == "orphan" then "afterChaletOrphan" else `{issue} ({tostring(raw.ac)})`,
			corrected = if issue == "orphan" then "gardé" else ac,
		})
	end
	-- v16 : coffres, boutique, quêtes, courses, Album des légendes (LiveSave.Decode : absents -> défauts sans correction ;
	-- invalides bornés ou écartés ; jamais de gain).
	local live, liveFixes = LiveSave.Decode(raw)
	for _, fix in liveFixes do
		table.insert(corrections, {
			field = fix.field,
			original = `{fix.fixed} valeur(s) invalide(s) ou en surplus`,
			corrected = "bornées ou écartées",
		})
	end
	-- Point d'apparition « Sommet » sans le rez du grand chalet : front de neige (champ de la cabane, codage AlphaSave).
	if alpha.chalet.spawn == "Summit" and not SummitRules.SpawnAllowed(gc) then
		alpha.chalet.spawn = "Base"
		table.insert(corrections, { field = "chalet.spawn", original = "Summit", corrected = "Base" })
	end
	local reputation = sanitizeNumber(
		raw.reputation,
		Economy.Reputation.Min,
		Economy.Reputation.Max,
		Economy.Reputation.Start,
		"reputation",
		corrections
	)
	local data: PlayerData = {
		schemaVersion = targetVersion,
		cents = sanitizeInteger(raw.cents, 0, RenownRules.MaxCentsFor(targetVersion), 0, "cents", corrections),
		-- E2-03 : repli TRUE (« déjà versé »), champ absent compris et journalisé. Seule la migration v1 -> v2 pose
		-- explicitement false (aucun profil v1 n'a reçu de solde de départ). Un profil v2 dont le drapeau est
		-- absent ou corrompu ne reçoit donc jamais une seconde fois les 180 € (D11 : pas d'argent hors clients).
		startingBalanceGranted = sanitizeBoolean(
			raw.startingBalanceGranted,
			true,
			"startingBalanceGranted",
			corrections,
			true
		),
		station = station,
		stats = {
			totalEarned = stat("totalEarned"),
			totalSpent = stat("totalSpent"),
			playTimeSeconds = stat("playTimeSeconds"),
			sessionCount = stat("sessionCount"),
			skiersWelcomed = stat("skiersWelcomed"),
			chocolatesServed = stat("chocolatesServed"),
			customerEarned = stat("customerEarned"),
			bonusEarned = stat("bonusEarned"),
			openSeconds = stat("openSeconds"),
			bestArrivalsTenths = stat("bestArrivalsTenths"),
		},
		objectivesCompleted = sanitizeObjectives(raw.objectivesCompleted, corrections),
		reputation = reputation,
		-- Correctif QA E5-01 : repli = paliers DÉJÀ atteints par la réputation relue (« déjà récompensés », même
		-- logique qu'E2-03), champ absent compris et journalisé. Un repli à 0 ferait reverser les décorations
		-- offertes des paliers au prochain gain.
		stars = sanitizeInteger(
			raw.stars,
			0,
			Limits.SchemaMaxStars,
			VisitorRules.StarsFor(reputation, 0),
			"stars",
			corrections,
			true
		),
		giftsPending = sanitizeInteger(raw.giftsPending, 0, Limits.SchemaMaxGifts, 0, "giftsPending", corrections),
		settings = settings,
		cinematicsSeen = sanitizeSeen(raw.cinematicsSeen, corrections),
		landmarkGifts = sanitizeLandmarkGifts(raw.landmarkGifts, corrections),
		heritage = heritage,
		story = story,
		domain = alpha.domain,
		staff = alpha.staff,
		away = alpha.away,
		returnReward = alpha.returnReward,
		chalet = alpha.chalet,
		collection = alpha.collection,
		discoveries = alpha.discoveries,
		guide = alpha.guide,
		social = alpha.social,
		onboarding = refonte.onboarding,
		crew = refonte.crew,
		upgrades = refonte.upgrades,
		progress = refonte.progress,
		boosts = refonte.boosts,
		daily = refonte.daily,
		gc = gc,
		vg = vg,
		v1 = v1,
		vl = vl,
		vn = vn,
		ac = ac,
		rn = rn,
		chestPity = live.chestPity,
		chestStock = live.chestStock,
		shop = live.shop,
		quests = live.quests,
		races = live.races,
		legends = live.legends,
		models = models,
		createdAt = createdAt,
		-- Sans lastSavedAt fiable : createdAt.
		lastSavedAt = sanitizeInteger(raw.lastSavedAt, 0, INT_MAX, createdAt, "lastSavedAt", corrections),
		lastLogoutAt = sanitizeInteger(raw.lastLogoutAt, 0, INT_MAX, 0, "lastLogoutAt", corrections),
		processedPurchases = purchases,
		reach = reach,
		guides = guides,
		handsOn = handsOn,
		handsOnBorn = handsOnBorn,
	}
	return data, dropped, corrections
end

-- Convertit la donnée brute lue dans le DataStore (EncodedPlayerData d'une version quelconque) en PlayerData
-- au schéma courant.
--   raw == nil (nouveau joueur)  -> (Default(now), nil, 0, {}, nil)
--   illisible / version inconnue / plus récente / migration en échec -> (nil, raison, 0, {}, nil) :
--   l'appelant NE DOIT PAS écrire (Kick, aucune écriture).
--   Troisième valeur : nombre d'objets de station écartés à l'assainissement.
--   Quatrième valeur : champs corrigés à l'assainissement (J1-01), à journaliser comme anomalies.
--   Cinquième valeur : version lue sur disque si elle était ANTÉRIEURE à la version courante (profil migré),
--   nil sinon (diagnostic).
function PlayerData.Migrate(raw: unknown, now: number): (PlayerData?, MigrationError?, number, { Correction }, number?)
	return PlayerData.MigrateTo(raw, now, CURRENT_SCHEMA_VERSION)
end

-- Comme Migrate, vers une version VISÉE explicite (PlayerData.TARGET_VERSIONS). Le jeu passe toujours
-- CURRENT_SCHEMA_VERSION (Migrate) ; les autres versions ne servent qu'aux tests et au MET_Debug (« RenownDryRun » :
-- bascule simulée en lecture seule ; « SchemaProbe » : lecture par un serveur plus ancien). Un profil neuf
-- (raw == nil) suit la version visée.
-- Refus NewerVersion (Kick, aucune écriture) : version lue plus récente que la cible ; profil de la courbe B lu par une
-- cible sans courbe B (18 lu en 19) ; ordre figé de la collection plus long que celui de ce serveur (M2).
function PlayerData.MigrateTo(
	raw: unknown,
	now: number,
	targetVersion: number
): (PlayerData?, MigrationError?, number, { Correction }, number?)
	assert(table.find(PlayerData.TARGET_VERSIONS, targetVersion) ~= nil, "[PlayerData] version visée : 17 à 24")
	if raw == nil then
		local fresh = PlayerData.Default(now)
		fresh.schemaVersion = targetVersion
		fresh.rn = if Renown.IsCurveB(targetVersion) then RenownRules.Defaults() else nil
		return fresh, nil, 0, {}, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "InvalidRecord", 0, {}, nil
	end
	local fromVersion = (raw :: any).schemaVersion
	if isInteger(fromVersion) and Renown.IsCurveB(fromVersion) and not Renown.IsCurveB(targetVersion) then
		return nil, "NewerVersion", 0, {}, nil
	end
	local migrated, migrationError =
		PlayerData.RunMigrations(raw :: any, migrationsFor(now, targetVersion), targetVersion)
	if migrated == nil then
		return nil, migrationError, 0, {}, nil
	end
	if CollectionSave.IsNewerOrder(migrated.collection) then
		return nil, "NewerVersion", 0, {}, nil
	end
	local data, dropped, corrections = reconcile(migrated, now, targetVersion)
	local migratedFrom = if fromVersion < targetVersion then fromVersion :: number else nil
	return data, nil, dropped, corrections, migratedFrom
end

-- Copie profonde (tables sans cycles ; Vector2 et autres valeurs immuables partagées) : instantané pour l'écriture.
function PlayerData.DeepCopy<T>(value: T): T
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value :: any do
		copy[key] = PlayerData.DeepCopy(item)
	end
	return copy :: any
end

-- Champs numériques recopiés tels quels par Encode (relecture QA SAV-07) : un NaN ou un infini ferait échouer TOUTES
-- les sauvegardes de la session. Remplacement sur le disque seulement (le profil vivant n'est pas touché) : 0 pour
-- un NaN ou -infini, la borne haute pour +infini ; l'appelant (PlayerDataService) préfère la dernière valeur écrite.
local FINITE_FIELDS: { { name: string, high: () -> number } } = {
	{
		name = "cents",
		high = function(): number
			return Limits.MaxCents
		end,
	},
	{
		name = "reputation",
		high = function(): number
			return Economy.Reputation.Max
		end,
	},
}

-- Forme sur disque d'un profil en mémoire (copie indépendante). Deuxième valeur : objets de station écartés
-- au codage (0 en fonctionnement normal ; > 0 = anomalie à journaliser). Troisième valeur (SAV-07) : noms des champs
-- non finis remplacés (vide en fonctionnement normal ; sinon anomalie à journaliser).
function PlayerData.Encode(data: PlayerData): (EncodedPlayerData, number, { string })
	local nonFinite: { string } = {}
	local finite: { [string]: number } = {}
	for _, field in FINITE_FIELDS do
		local value = (data :: any)[field.name]
		if isFinite(value) then
			finite[field.name] = value
		else
			table.insert(nonFinite, field.name)
			finite[field.name] = if value == math.huge then field.high() else 0
		end
	end
	local station, dropped = StationCodec.Encode(data.station)
	local models = StationModelSave.Encode(data.models)
	local alpha = AlphaSave.Encode(data)
	local refonte = RefonteSave.Encode(data)
	local live = LiveSave.Encode({
		chestPity = data.chestPity,
		chestStock = data.chestStock,
		shop = data.shop,
		quests = data.quests,
		races = data.races,
		legends = data.legends,
	})
	return {
		schemaVersion = data.schemaVersion,
		cents = finite.cents,
		startingBalanceGranted = data.startingBalanceGranted,
		station = station,
		stats = table.clone(data.stats),
		objectivesCompleted = table.clone(data.objectivesCompleted),
		reputation = finite.reputation,
		stars = data.stars,
		giftsPending = data.giftsPending,
		settings = SettingsRules.Encode(data.settings),
		cinematicsSeen = table.clone(data.cinematicsSeen),
		landmarkGifts = table.clone(data.landmarkGifts),
		heritage = HeritageRules.Encode(data.heritage),
		story = StoryRules.Encode(data.story),
		domain = alpha.domain,
		staff = alpha.staff,
		away = alpha.away,
		returnReward = alpha.returnReward,
		chalet = alpha.chalet,
		collection = alpha.collection,
		discoveries = alpha.discoveries,
		guide = alpha.guide,
		social = alpha.social,
		onboarding = refonte.onboarding,
		crew = refonte.crew,
		upgrades = refonte.upgrades,
		progress = refonte.progress,
		boosts = refonte.boosts,
		daily = refonte.daily,
		gc = data.gc,
		vg = data.vg,
		v1 = data.v1,
		vl = data.vl,
		vn = data.vn,
		ac = data.ac,
		rn = if data.rn then RenownRules.Encode(data.rn) else nil,
		chestPity = live.chestPity,
		chestStock = live.chestStock,
		shop = live.shop,
		quests = live.quests :: any,
		races = live.races :: any,
		legends = live.legends,
		md = models.md,
		mu = models.mu,
		dk = models.dk,
		dr = models.dr,
		createdAt = data.createdAt,
		lastSavedAt = data.lastSavedAt,
		lastLogoutAt = data.lastLogoutAt,
		processedPurchases = table.clone(data.processedPurchases),
		rc = CommunityRules.Encode(data.reach),
		gd = GuideSeenRules.Encode(data.guides),
		ho = HandsOnSave.Encode(data.handsOn),
		ns = HandsOnSave.EncodeMark(data.handsOnBorn),
	},
		dropped,
		nonFinite
end

return table.freeze(PlayerData)
