--!strict
-- Alpha (types) : contrats de la phase 4 (alpha) : tout ce que l'alpha sauvegarde (schéma v8) ou échange entre client et serveur. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit AVANT tout code de gameplay de l'alpha (DEC-035, lot 1 « Socle technique »).
-- Références : docs/design/PHASE4_ALPHA_SPEC.md §3 et §4 (valeurs validées par DEC-029), docs/TechnicalArchitecture.md
-- §8 quindecies. Valeurs chiffrées : Config/EconomyAlpha. Plafonds : Config/Limits (SchemaMax* et Limits.Alpha).
-- Codage disque et assainissement : Utilities/AlphaSave. Intentions client : Utilities/AlphaRequests.
--
-- Règles communes :
-- - Montants en CENTIMES entiers (D11). Horodatages = os.time() du SERVEUR (R4 : jamais une heure du client).
-- - Identifiants SAUVEGARDÉS (rôles, objets de collection, découvertes, objets de cabane) : ne jamais renommer.
-- - Lot 1 : ces champs existent dans la sauvegarde avec leurs valeurs par défaut ; AUCUN service ne les modifie
--   encore (propriétaires prévus indiqués pour chaque champ, à confirmer lot par lot).

local Rarities = require(script.Parent.Parent.Config.Rarities)

-- ===== Domaine agrandi (bloc A1, A2 ; lots 2 et 3) =====

-- Remontée de l'alpha : télésiège 4 places (1 par vallée). Le téléski reste "TBar" (Types/Station.LiftKind).
-- Lot 2 : ajouter "Chair" à Station.LiftKind / Station.LiftKinds (format StationCodec inchangé : le genre est déjà
-- une chaîne dans l'entrée codée).
export type AlphaLiftKind = "Chair"

-- Lot 2 (spec §3 A1) : domaine vu par les règles PURES Utilities/DomainRules (déblocages, attractivité, forfait,
-- lignes des visiteurs). Construit par le serveur (VisitorService, à chaque seconde) à partir des objets VALIDES
-- (mesurés à la pose ou à la reconstruction) ; le client le construit à l'identique depuis les modèles posés (aperçu,
-- grisés : indicatif, le serveur revalide). Rien n'est sauvegardé ni envoyé par le client.
export type DomainSlope = {
	id: number,
	points: { Vector2 }, -- tracé (repère local), du départ (haut) à l'arrivée (bas) : liaison aux gares
	lengthMeters: number,
	difficulty: string, -- "Green" | "Blue" | "Red" | "Black" (couleur : terme « autre couleur » de l'attractivité)
}
export type DomainLift = {
	id: number,
	kind: string, -- Station.LiftKind
	bottom: Vector2,
	top: Vector2,
	level: number,
	lengthMeters: number,
}
export type DomainState = { slopes: { DomainSlope }, lifts: { DomainLift } }

-- Ligne de ski : une remontée et la piste reliée que ses skieurs descendent (la plus longue ; pour le télésiège, une
-- autre piste que celle du téléski s'il en a une). Calculée par DomainRules.Lines.
export type DomainLine = { lift: DomainLift, slope: DomainSlope }
export type DomainLines = { tbar: DomainLine?, chair: DomainLine? }

-- Condition qui manque pour poser (refus "Locked", affichée grisée par l'interface) :
--   "Welcome100Skiers" : 2e piste, objectif 10 du prototype (« Accueille 100 skieurs ») ;
--   "SecondSlope"      : télésiège, 2 pistes posées ;
--   "Chairlift"        : 3e piste, télésiège construit ;
--   "AlphaOff"         : télésiège avec Config/Features.AlphaDomain = false.
export type DomainNeed = "Welcome100Skiers" | "SecondSlope" | "Chairlift" | "AlphaOff"

-- Bâtiments de service de l'alpha (lot 3, Config/Buildings + Station.BuildingKind) : école de ski (front de neige),
-- bar d'altitude (zone « Altitude »), hôtel (front de neige, 1 par vallée). Niveau 2 = BuildingRecord.level.
export type AlphaBuildingKind = "School" | "AltitudeBar" | "Hotel"

-- Achat « une fois pour le domaine » (Remote DomainPurchase) : éclairage nocturne des pistes.
export type DomainItem = "NightLights"

-- Champ v8 `domain` (propriétaire prévu : ConstructionService ou service du lot 3).
export type DomainData = {
	nightLightsPaid: number, -- centimes payés pour l'éclairage, 0 = non acheté (remboursement à 100 % de ce prix)
	lastDawnPaid: number, -- indice du dernier jour de jeu (DayCycleRules.DayIndex) dont les nuitées d'hôtel ont été
	-- payées ; 0 = jamais. Empêche un second paiement de la même aube après un changement de serveur (R4).
}

-- ===== Employés (bloc A3 ; lot 4) =====

-- Rôles (1 employé par rôle) : dameur, serveur (café et bar), guichetier (location).
export type StaffRole = "SnowGroomer" | "Waiter" | "Cashier"

-- grade : 1..Limits.Alpha.MaxStaffGrade (3) ; formation gardée si l'employé est renvoyé puis réembauché.
-- hired : employé en poste. « En pause » (solde insuffisant) n'est PAS sauvegardé : recalculé chaque minute.
export type StaffRecord = { grade: number, hired: boolean }

-- Champ v8 `staff` (propriétaire prévu : StaffService) : rôle -> fiche ; absent = jamais embauché.
export type StaffData = { [string]: StaffRecord }

-- ===== Gains hors ligne (bloc B1 ; lot 4) =====

-- Champ v8 `away` (propriétaire prévu : service du lot 4 ; écrit au départ, CONSOMMÉ au chargement suivant).
-- departedAt = 0 : rien à verser (déjà versé, téléportation, ou profil migré : aucun gain rétroactif).
export type AwayData = {
	departedAt: number, -- os.time() serveur du départ ; date future au chargement = 0 € (R4)
	refCents: number, -- revenu clients de référence, CENTIMES PAR MINUTE (10 dernières min ouvertes), borné
	roles: number, -- rôles d'employé occupés au départ (0..3) : +5 % chacun, au plus 25 %
	wasOpen: boolean, -- station ouverte au départ (sinon 0 €)
	teleport: boolean, -- départ par téléportation (« Jouer seul ») : ce n'est pas une absence (0 €)
}

-- ===== Récompense de retour (bloc B2 ; lot 4) =====

-- Champ v8 `returnReward`. anchorAt = 0 : pas encore démarrée (posée à os.time() au premier chargement de l'alpha :
-- aucune récompense rétroactive). Une récompense par tranche de 20 h depuis anchorAt, cumul 3, jamais perdue.
-- unseen : récompenses versées dont la carte n'a pas encore été montrée (0..MaxStack), pour l'afficher après une
-- cinématique ou une reconnexion.
export type ReturnData = { anchorAt: number, unseen: number }

-- ===== Cabane dans les arbres (bloc B3 ; lot 6) =====

-- Point d'apparition choisi : front de neige (défaut), cabane (si possédée) ou sommet (grand chalet : rez construit,
-- GRAND_CHALET §7.3 ; même champ, valeur de plus, 0 octet de plus).
export type SpawnChoice = "Base" | "Chalet" | "Summit"

-- Objet intérieur (mobilier cosmétique, sans effet de simulation). Coordonnées LOCALES à la cabane (studs, demi-stud),
-- y = hauteur (étages) ; rot 0..23 (15°). item : identifiant du catalogue de mobilier (format Limits.CatalogIdMaxLength).
-- variant : objet de collection appliqué ("" = apparence d'origine).
export type ChaletItem = {
	id: number,
	item: string,
	x: number,
	y: number,
	z: number,
	rot: number,
	paid: number, -- centimes payés (remboursement de la démolition)
	variant: string,
}

-- Décoration de la station rangée dans le coffre de la cabane (prix payé conservé, repose gratuite, ni argent créé ni
-- détruit). kind : BuildingKind d'une décoration. colors : 3 indices de palette (0 = origine).
export type StoredDecor = { kind: string, paid: number, gifted: boolean, variant: string, colors: { number } }

-- Champ v8 `chalet` (propriétaire prévu : ChaletService). ownedAt = 0 : non achetée (non démolissable une fois
-- achetée ; jamais en Robux). nextId : identifiants des objets intérieurs (indépendants de la station).
export type ChaletData = {
	ownedAt: number,
	paid: number, -- centimes payés (2 400 € ; jamais remboursés : non démolissable)
	spawn: SpawnChoice,
	nextId: number,
	items: { ChaletItem },
	stored: { StoredDecor },
}

-- ===== Collection : coffres, éclats, variantes (bloc B4 ; lot 6) =====

-- Rareté d'un objet de collection : IDENTIFIANT d'une entrée de Config/Rarities.List (seule source de la liste, de
-- l'ordre de rang, du nom affiché et du style ; DEC-089, DEC-090). Aucun type ne fige leur nombre : passer de 8 à 7
-- raretés ne touche ni aux types ni au codec (la sauvegarde ne contient jamais une rareté). Alpha (DEC-029) : 4 raretés
-- de Config/EconomyAlpha.Chests (remplacé par Config/EconomyShop).
export type CosmeticRarity = string

-- Variante appliquée à un objet de la station (identifiant d'objet de Station ; une variante a exactement l'effet et
-- le plafond de l'objet gratuit). Liste et non table indexée par nombre (le DataStore refuse les clés numériques
-- creuses).
export type AppliedVariant = { objectId: number, variant: string }

-- Champ v8 `collection` (propriétaire prévu : ChestService). owned : identifiants possédés (ensemble). chests : coffres
-- gagnés non ouverts. shards : éclats. coopDay : indice du jour (os.time() // 86 400) du dernier coffre de
-- coopération (au plus 1 par jour, D1). Aucun achat (DEC-009).
-- Liste v6 (DEC-097 points 21 et 22, ECONOMIE_BOUTIQUE_V2 §17.12) : champs ajoutés au MÊME champ `collection`, codés
-- en bits sur l'ordre figé de Config/Catalog.Order par Utilities/CollectionSave (sous-clés b, o, st, fr, dm, bg, eq, ln,
-- ky, kf, gb, bx, ee, cn). Propriétaires prévus : ChestService (owned, stars, frost, diamonds, shards), SerialService
-- (numéros de série), BagService (bag, equip), services des objets secrets (lantern, key, friendWeek, globeNext),
-- boussole et easter eggs (compass, eggs, notebook). Aucun n'écrit tant que Config/Features.Chests est éteint.
export type KeyState = { week: number, summit: number, ice: number }
export type CompassState = { week: number, bits: number }
-- Schéma v19 : une ouverture de coffre gardée dans l'historique (docs/ui/OUVERTURE_COFFRE.md §12.9 ; recopié dans
-- Types/Chest.HistoryEntry). Le nom affiché vient de l'identifiant côté client (UI/Strings) : rien de textuel n'est
-- sauvegardé. serial : numéro du diamant (0 = en attente, mis à jour quand SerialService l'attribue).
export type HistoryEntry = {
	at: number, -- os.time() du serveur
	kind: "Pine" | "Alpine" | "Summit" | "Glow",
	item: string, -- identifiant du catalogue (objet gagné, ou objet secret si secret = true)
	variant: "Normal" | "Frost" | "DiamondFrost",
	serial: number,
	duplicate: boolean,
	secret: boolean,
}
export type CollectionData = {
	owned: { [string]: boolean },
	applied: { AppliedVariant },
	chests: number,
	shards: number,
	coopDay: number,
	stars: { [string]: number }, -- étoiles des doublons 1..3 (absent = 0)
	frost: { [string]: boolean }, -- version givrée débloquée
	diamonds: { [string]: number }, -- diamant givré : numéro de série ; 0 = « n° en attente » (SerialService)
	bag: { string }, -- sac : 6 places (v7 : 4, +1 pass « Plus de place », +1 train de luges), "" = vide
	equip: { [string]: string }, -- Types/Chest.EquipSlotList -> identifiant possédé (compagnon, glisse, tenue…)
	lantern: number, -- lanterne d'Émile : étape 0..3 (bits 0-1) + 4 gravures (bits 2-5)
	key: KeyState, -- clé de glace : semaine du dernier remplissage, coffres qui attendent dans la Salle de glace
	friendWeek: number, -- semaine du dernier coffre d'ami reçu (1 par semaine au plus)
	globeNext: number, -- boule à neige : os.time() du serveur de la prochaine charge (0 = prête)
	compass: CompassState, -- boussole des sommets : semaine, 3 bits des coffres cachés pris
	eggs: number, -- 5 easter eggs (bits)
	notebook: number, -- carnet de nature : 6 animaux photographiés (bits)
	-- Schéma v19 (DEC-097 point 28.2) : 20 dernières ouvertures de coffres, la plus ancienne d'abord (ChestService).
	history: { HistoryEntry },
	-- Schéma v23 / v24 (catalogue v7, COFFRES_V7 §4, §5.4, §8 ; DEC-105) : codés par Utilities/CollectionSave (au, pc,
	-- pa, tp, vp). Propriétaires : ItemsV7Service (auroraNext, potions, potionEnds), TipService (tip),
	-- EveningService (purpleSeen). Aucun n'écrit tant que son drapeau est éteint.
	auroraNext: number, -- os.time() du serveur du retour de la charge d'aurore (0 = prête)
	potions: { [string]: number }, -- charges par potion (1..PotionStackMax, 15 au plus après un bonus ; absent = 0)
	potionEnds: { cocoa1: number, cocoa2: number, speed: number, poster: number }, -- fins des effets (os.time())
	tip: { start: number, count: number }, -- fenêtre de 60 min des pourboires
	purpleSeen: number, -- soirs violets vus (souvenir d'album « Vu 10 soirs violets »)
	-- DEC-136 point 2 (`cb`, Utilities/CollectionSave) : état des bonus de coffre (argent du jour, bon, aurore offerte).
	-- Seul écrivain : ChestBonusService. Absent sur disque = défauts.
	chestBonus: { day: number, moneyTenths: number, couponLeft: number, aurora: number },
	-- 2026-12-11 (`ms`, Utilities/CollectionSave ; écran des habillages, Utilities/SnowmobileSkinRules) : habillage de la
	-- motoneige CHOISI : "" automatique (le plus rare possédé), "Origin", ou identifiant peint possédé. Seul écrivain :
	-- SnowmobileService (Remote SnowmobileSkinEquip). Absent sur disque = "".
	snowSkin: string,
}

-- Découverte cachée (12 en alpha, positions fixes : Config du lot 6). Champ v8 `discoveries` : identifiant ->
-- os.time() de la découverte (présence = trouvée, coffre déjà donné). Propriétaire prévu : DiscoveryService.
-- Détection SERVEUR seulement : aucune Remote de réclamation (R3).
export type DiscoverySet = { [string]: number }

-- ===== Guide des Neiges (bloc A5 ; lot 5) =====

-- Champ v8 `guide` (écrivain unique : GuideService, lot V1-G ; aucune Remote). flakes : note actuelle 0..5 (0 = jamais
-- visité) ; best : meilleur niveau atteint (prime une seule fois par niveau) ; nextVisitIn : secondes de station
-- OUVERTE avant la prochaine visite (0 avec flakes = 0 : 1re visite pas encore programmée ; 1 pendant une visite, qui
-- recommence à la session suivante) ; boostLeft, boostPct : sans usage en V1, toujours 0 (CONTENU_V1 §3.10 : plus de
-- minuterie ; l'effet du Guide passe par l'attractivité, Utilities/SnowGuideRules).
export type GuideData = { flakes: number, best: number, nextVisitIn: number, boostLeft: number, boostPct: number }

-- ===== Social : « j'aime » (bloc C2 ; lot 7) =====

-- Champ v8 `social` (propriétaire prévu : service du lot 7). likesGiven : "u" .. UserId de la station aimée -> indice
-- du jour (os.time() // 86 400) ; 1 par station et par jour ; au plus Limits.SchemaMaxLikesGiven entrées (les plus
-- anciennes oubliées). Sans effet d'argent.
export type SocialData = { likesReceived: number, likesGiven: { [string]: number } }

-- ===== Cycle jour / nuit (bloc A2 ; lot 1 : état seulement) =====

-- Commun à tous les serveurs (horloge os.time() du serveur, repère Config/EconomyAlpha.DayCycle.AnchorOffset). Rien
-- n'est sauvegardé.
export type DayPhase = "Day" | "Night"

-- État calculé par Utilities/DayCycleRules (serveur et client, même formule).
export type DayCycleState = {
	dayIndex: number, -- numéro du jour de jeu (une aube par jour) ; sert à payer les nuitées une seule fois
	phase: DayPhase,
	secondsIntoPhase: number,
	secondsLeft: number, -- avant la fin de la phase
	progress: number, -- 0..1 dans le jour de jeu complet (jour puis nuit)
	clockTime: number, -- heure affichable 0..24 (point d'accroche Lighting.ClockTime côté client)
}

-- ===== Permissions de visite et de collaborateur (bloc C2, D8 ; lot 7) =====
-- RIEN n'est sauvegardé (DEC-029 point 10 : la permission cesse quand l'un des deux part).

-- Rôle d'un joueur dans la vallée d'un autre (module serveur unique src/server/Permissions au lot 7).
export type ValleyRole = "Owner" | "Collaborator" | "Visitor"

-- Action soumise à permission. Collaborateur : Build, Upgrade seulement (ni démolition, ni employés, ni cabane, ni
-- inventaire). Visiteur : aucune (il peut skier et regarder).
export type PermissionAction = "Build" | "Upgrade" | "Remove" | "Staff" | "Chalet" | "Inventory" | "Finance"

-- Une ligne du journal du collaborateur (50 dernières, visible par le propriétaire).
export type CollabLogEntry = {
	at: number, -- os.time()
	userId: number, -- collaborateur
	action: string, -- ActionKind
	kind: string?, -- genre posé ou amélioré
	cents: number, -- montant débité au PROPRIÉTAIRE (centimes)
}

-- Accord en cours (mémoire du serveur seulement).
export type CollabGrant = {
	ownerUserId: number,
	collaboratorUserId: number,
	grantedAt: number,
	spendCapCents: number, -- min(10 % du solde au moment de l'accord, 5 000 €)
	spentCents: number,
	actions: number, -- actions faites (bonus de coopération après 5)
	log: { CollabLogEntry },
}

-- Demande en attente de réponse du collaborateur (Remote CollabRespond).
export type CollabRequest = { ownerUserId: number, collaboratorUserId: number, requestedAt: number }

-- ===== Messages serveur -> client (Remote Notice, affichage seulement) =====

-- Carte ou bannière à montrer (UI/UX). Aucune autorité : l'état durable est dans les attributs et la sauvegarde.
export type NoticeKind =
	"OfflineIncome" -- « Pendant ton absence, tes skieurs ont rapporté X € » (cents, minutes)
	| "ReturnReward" -- récompense de retour (cents, count = récompenses, chests)
	| "ChestOpened" -- résultat tiré AVANT l'animation (item, rarity, duplicate, shards)
	| "ShardCraft" -- objet obtenu à l'atelier (item, shards = coût)
	| "Discovery" -- découverte trouvée (item = identifiant, chests = 1)
	| "GuideVisit" -- visite du Guide terminée (lot V1-G : flakes, previous, best, bestRaised, cents = prime versée,
	--               score, criteria, lowest ; contrat : Types/V1.GuideVisitNotice)
	| "StaffPaused" -- employé en pause faute de fonds (role)
	| "CollabRequest" -- un propriétaire propose de collaborer (fromUserId)
	| "CollabChanged" -- accord accepté, refusé ou terminé (fromUserId, accepted)
	| "Teleport" -- « Jouer seul » / retour public : étape ou échec (reason)
	-- Lot G1 (DEC-089, contrats ; aucun service ne les envoie tant que leur drapeau Config/Features est éteint) :
	| "ChestBought" -- coffre acheté en euros du jeu et ouvert dans le même pas (chest, item, rarity, duplicate, shards,
	--               cents = prix débité, pity = vrai si la garantie a joué)
	| "AlbumPage" -- page d'album récupérée (page, chests = coffres en stock donnés, shards ; jamais d'argent)
	| "QuestsCollected" -- quêtes finies récupérées automatiquement au changement de jour / semaine (count, cents, chests ;
	--                   chestsLost : coffres NON donnés car la réserve du genre était pleine, relecture QA m-5)
	| "RaceResult" -- fin de descente chronométrée (Types/Race.RaceResult : track, ms, medal, best, cents, reason)

export type Notice = {
	kind: NoticeKind,
	cents: number?,
	minutes: number?,
	count: number?,
	chests: number?,
	item: string?,
	rarity: CosmeticRarity?,
	duplicate: boolean?,
	shards: number?,
	flakes: number?,
	-- Lot V1-G (GuideVisit, Types/V1.GuideVisitNotice) :
	previous: number?,
	best: number?,
	bestRaised: boolean?,
	score: number?,
	criteria: string?,
	lowest: string?,
	role: StaffRole?,
	fromUserId: number?,
	accepted: boolean?,
	reason: string?,
	-- Lot G1 (DEC-089) : coffres achetés, album, quêtes, courses.
	chest: string?, -- "ChestBought" : Types/Chest.ChestKind
	pity: boolean?, -- "ChestBought" / "ChestOpened" : la garantie (pity) a choisi la rareté
	page: number?, -- "AlbumPage" : indice de page (Config/EconomyShop.Album)
	track: string?, -- "RaceResult" : identifiant de la piste (Config/Races)
	ms: number?, -- "RaceResult" : temps final en millisecondes (pénalités comprises)
	medal: number?, -- "RaceResult" : médaille 0..3 (Types/Race.MedalList)
	chestsLost: number?, -- "QuestsCollected" (QA m-5) : coffres de quête non donnés, réserve pleine (absent = 0)
}

-- ===== Données v8 regroupées (forme en mémoire, champs de PlayerData) =====

export type AlphaFields = {
	domain: DomainData,
	staff: StaffData,
	away: AwayData,
	returnReward: ReturnData,
	chalet: ChaletData,
	collection: CollectionData,
	discoveries: DiscoverySet,
	guide: GuideData,
	social: SocialData,
}

-- ===== Formes codées sur disque (Utilities/AlphaSave) =====
-- Clés courtes ; listes en tableaux positionnels ; aucune clé numérique creuse (limite du DataStore).
export type EncodedDomain = { l: number, d: number } -- nightLightsPaid, lastDawnPaid
export type EncodedStaff = { [string]: number } -- +grade = en poste ; -grade = renvoyé (formation gardée)
export type EncodedAway = { t: number, r: number, n: number, o: number, p: number } -- departedAt, refCents, roles, wasOpen 0|1, teleport 0|1
export type EncodedReturn = { a: number, u: number }
-- Objet intérieur : { id, item, x2, y2, z2, rot, paid, variant } ; décoration rangée : { kind, paid, gifted 0|1, variant, c1, c2, c3 }.
export type EncodedChalet = {
	o: number,
	p: number,
	s: number, -- 0 = Base, 1 = Chalet
	n: number,
	i: { { number | string } },
	r: { { number | string } },
}
export type EncodedCollection = {
	o: { string }, -- identifiants possédés HORS de l'ordre figé, triés (v8 : tous les identifiants ; migrés à la lecture)
	a: { [string]: { number } }, -- variante -> identifiants des objets de la station qui la portent
	c: number,
	s: number,
	k: number,
	-- Liste v6 (Utilities/CollectionSave ; absents d'un profil d'avant la v6 : défauts) :
	b: string?, -- possédés, 1 bit par place de l'ordre figé
	st: string?,
	fr: string?,
	dm: string?,
	bg: string?,
	eq: string?,
	ln: number?,
	ky: { number }?,
	kf: number?,
	gb: number?,
	bx: { number }?,
	ee: number?,
	cn: number?,
	hi: string?, -- v19 : historique des coffres (CollectionSave.DecodeHistory)
	n: number?, -- v19 : longueur de l'ordre figé du serveur qui a écrit (refus si plus long que le nôtre)
	-- v23 / v24 (catalogue v7) :
	au: number?, -- aurore : os.time() du retour de la charge
	pc: { number }?, -- charges des potions (ordre figé)
	pa: { number }?, -- fins des effets : tasse 1, tasse 2, thermos, affiche
	tp: { number }?, -- pourboires : début de la fenêtre, nombre
	vp: number?, -- soirs violets vus
	cb: { number }?, -- DEC-136 point 2 : bonus des coffres { jour UTC, dixièmes de minute d'argent, bon (s), aurore offerte }
}
export type EncodedGuide = { f: number, b: number, v: number, l: number, p: number }
export type EncodedSocial = { r: number, g: { [string]: number } }

export type EncodedAlphaFields = {
	domain: EncodedDomain,
	staff: EncodedStaff,
	away: EncodedAway,
	returnReward: EncodedReturn,
	chalet: EncodedChalet,
	collection: EncodedCollection,
	discoveries: DiscoverySet,
	guide: EncodedGuide,
	social: EncodedSocial,
}

-- ===== Ensembles fermés (Guard.OneOf, décodage) =====

local STAFF_ROLES: { [string]: boolean } = table.freeze({ SnowGroomer = true, Waiter = true, Cashier = true })
local STAFF_ROLE_LIST: { StaffRole } = table.freeze({ "SnowGroomer", "Waiter", "Cashier" } :: { StaffRole })
local DOMAIN_ITEMS: { [string]: boolean } = table.freeze({ NightLights = true })
local SPAWN_CHOICES: { [string]: boolean } = table.freeze({ Base = true, Chalet = true, Summit = true })
-- Raretés dérivées de Config/Rarities (ordre de RANG : index 1 = la plus courante).
local RARITY_LIST: { CosmeticRarity } = {}
local RARITIES: { [string]: boolean } = {}
for _, spec in Rarities.List do
	table.insert(RARITY_LIST, spec.id)
	RARITIES[spec.id] = true
end
table.freeze(RARITY_LIST)
table.freeze(RARITIES)
local ALPHA_LIFT_KINDS: { [string]: boolean } = table.freeze({ Chair = true })
local ALPHA_BUILDING_KINDS: { [string]: boolean } = table.freeze({ School = true, AltitudeBar = true, Hotel = true })
-- Champs ajoutés par le schéma v8 (garde contre la re-migration : PlayerData.migrateV7ToV8).
local V8_FIELDS: { string } = table.freeze({
	"domain",
	"staff",
	"away",
	"returnReward",
	"chalet",
	"collection",
	"discoveries",
	"guide",
	"social",
})

return table.freeze({
	StaffRoles = STAFF_ROLES,
	StaffRoleList = STAFF_ROLE_LIST,
	DomainItems = DOMAIN_ITEMS,
	SpawnChoices = SPAWN_CHOICES,
	Rarities = RARITIES,
	RarityList = RARITY_LIST,
	AlphaLiftKinds = ALPHA_LIFT_KINDS,
	AlphaBuildingKinds = ALPHA_BUILDING_KINDS,
	V8Fields = V8_FIELDS,
})
