--!strict
-- Limits : plafonds TECHNIQUES de la station et des intentions client (validation serveur, codage). Propriétaire : lead-luau-developer.
-- Source : docs/TechnicalArchitecture.md §4 et §5. Aucune valeur économique ici (prix, primes : Config/Economy,
-- Game & Economy). Les plafonds de jeu (nombre de bâtiments, de pistes, de téléskis) sont provisoires :
-- À CONFIRMER PAR GAME & ECONOMY.

-- Plafonds de jeu de l'alpha (spec phase 4 §4, validés par DEC-029). Le nombre de visiteurs simulés de l'alpha est dans
-- Config/EconomyAlpha.Visitors.MaxSimulated (clé de la spec), pas ici.
export type AlphaLimits = {
	MaxSlopes: number, -- 3 pistes (2e : objectif Welcome100Skiers ; 3e : télésiège ouvert)
	MaxLifts: number, -- 2 remontées (téléski + télésiège)
	MaxChairlifts: number, -- 1 télésiège par vallée
	MaxTBars: number, -- 1 téléski par vallée (le 2e appareil est le télésiège, 2e couloir : DEC-029 point 3)
	MaxHotels: number, -- 1 hôtel par vallée
	MaxChaletItems: number, -- 30 objets intérieurs dans la cabane
	MaxStoredDecor: number, -- 20 décorations rangées dans le coffre de la cabane (format : SchemaMaxStoredDecor)
	MaxStaffGrade: number, -- 3 niveaux d'employé
	MaxCollabLog: number, -- 50 dernières actions du collaborateur (mémoire, non sauvegardé)
}

export type LimitsConfig = {
	-- Plafonds de jeu vérifiés à chaque action (à confirmer par Game & Economy).
	MaxBuildings: number,
	MaxSlopes: number,
	MaxLifts: number,
	MaxSlopePoints: number,
	MaxLevel: number, -- niveau maximal d'un bâtiment ou d'un téléski (DEC-064 : 4 ; seul le téléski a des niv. 3 et 4)
	-- Plafonds du FORMAT de sauvegarde (StationCodec, PlayerData) : au-delà, l'entrée est écartée au décodage.
	-- Plus larges que les plafonds de jeu pour qu'une baisse de plafond ne détruise pas une sauvegarde.
	SchemaMaxBuildings: number,
	SchemaMaxSlopes: number,
	SchemaMaxLifts: number,
	SchemaMaxLevel: number,
	SchemaMaxObjectives: number, -- taille maximale de l'ensemble des objectifs réussis
	ObjectiveIdMaxLength: number, -- longueur maximale d'un identifiant d'objectif sauvegardé
	SchemaMaxStars: number, -- jalon 5 : étoiles sauvegardées 0..SchemaMaxStars (jeu : #Economy.Reputation.Stars)
	SchemaMaxGifts: number, -- jalon 5 : décorations offertes en attente 0..SchemaMaxGifts
	SchemaMaxCinematics: number, -- phase 3 : taille maximale de l'ensemble des cinématiques déjà vues (schéma v5)
	-- Phase 3, schéma v6 :
	SchemaMaxSnowSections: number, -- tronçons de neige par piste (400 m / 20 m = 20 au jeu)
	SchemaMaxColor: number, -- indice de couleur sauvegardé 0..SchemaMaxColor (jeu : palette de 8, tranche B)
	ColorSlots: number, -- emplacements de couleur par objet (principal, secondaire, accent)
	FineRotationMax: number, -- degrés ajoutés au cran de 15° : 0..FineRotationMax (orientation au degré)
	SchemaMaxLandmarkGifts: number, -- repères offerts (droit de pose gratuite), au plus
	-- Schéma v7 (vestiges et histoire, GDD v1.4 §11) :
	SchemaMaxMissions: number, -- missions de l'histoire sauvegardées (réussies, trouvailles), au plus
	SchemaMaxSouvenirs: number, -- souvenirs d'Émile donnés, au plus
	SchemaMaxPity: number, -- compteur anti-malchance sauvegardé 0..SchemaMaxPity
	-- Schéma v8 (alpha, Types/Alpha, Utilities/AlphaSave) : plafonds du FORMAT, plus larges que ceux du jeu.
	SchemaMaxStaffGrade: number, -- grade d'un employé sauvegardé 1..SchemaMaxStaffGrade (jeu : Alpha.MaxStaffGrade)
	SchemaMaxChaletItems: number, -- objets intérieurs de la cabane (jeu : Alpha.MaxChaletItems)
	SchemaMaxStoredDecor: number, -- décorations rangées dans le coffre de la cabane
	SchemaMaxCosmetics: number, -- objets de collection possédés (alpha : 24)
	SchemaMaxCatalog: number, -- places de l'ordre figé du catalogue (Config/Catalog.Order, bits de la collection)
	SchemaMaxCollectionOverflow: number, -- objets possédés hors de l'ordre figé (liste `o` de la collection)
	SchemaMaxDiamonds: number, -- diamants givrés sauvegardés (Utilities/CollectionSave)
	SchemaMaxApplied: number, -- variantes appliquées à des objets de la station (au plus un par bâtiment)
	SchemaMaxDiscoveries: number, -- découvertes trouvées (alpha : 12)
	SchemaMaxChests: number, -- coffres gagnés non ouverts
	SchemaMaxShards: number, -- éclats
	SchemaMaxFlakes: number, -- note du Guide des Neiges 0..SchemaMaxFlakes
	SchemaMaxGuideSeconds: number, -- secondes ouvertes avant visite / de multiplicateur restantes, au plus
	SchemaMaxBoostPct: number, -- multiplicateur du Guide sauvegardé, points de pourcentage 0..SchemaMaxBoostPct
	SchemaMaxLikesGiven: number, -- « j'aime » donnés mémorisés (1 par station et par jour)
	SchemaMaxLikes: number, -- « j'aime » reçus, au plus
	SchemaMaxReturnStack: number, -- récompenses de retour non montrées, au plus
	-- Schéma v16 (lot G1, DEC-089 ; Utilities/LiveSave) : plafonds du FORMAT des champs chestPity, shop, quests, races,
	-- legends (le pire cas de SaveV8.spec les remplit tous).
	SchemaMaxPityRules: number, -- compteurs de garantie sauvegardés (règles de pitié de Config/EconomyShop.Chests : 7)
	SchemaMaxChestPity: number, -- valeur d'un compteur de garantie 0..SchemaMaxChestPity
	SchemaMaxDay: number, -- jour UTC (os.time() // 86 400) ou semaine sauvegardés 0..SchemaMaxDay
	SchemaMaxQuestCount: number, -- objectif et progression d'une quête 0..SchemaMaxQuestCount (centimes compris)
	SchemaMaxRaceTracks: number, -- pistes chronométrées sauvegardées, au plus
	SchemaMaxRaceMs: number, -- meilleur temps sauvegardé 0..SchemaMaxRaceMs (ms)
	SchemaMaxRaceFinished: number, -- descentes valides terminées, au plus
	CatalogIdMaxLength: number, -- longueur d'un identifiant de catalogue sauvegardé (collection, découverte, mobilier)
	ChaletCoordinateLimit: number, -- |x|, |y|, |z| en studs, repère LOCAL de la cabane
	MaxOfflineRefCents: number, -- revenu de référence hors ligne, centimes PAR MINUTE, au plus
	-- Plafonds de JEU de l'alpha (docs/design/PHASE4_ALPHA_SPEC.md §4, DEC-029). Lus seulement par le code de l'alpha
	-- (lots 2 à 7) : les plafonds du prototype ci-dessus (MaxSlopes = 1, MaxLifts = 1) restent ceux du jeu en cours
	-- tant que le lot 2 n'a pas branché le domaine agrandi.
	Alpha: AlphaLimits,
	-- Bornes techniques de validation.
	CoordinateLimit: number, -- |x|, |z| en studs, repère local de la vallée (gabarit à 2,5 : |z| <= 1 100)
	RotationSteps: number, -- rot entier 0..RotationSteps-1 (pas de 15°)
	SlopeWidthMin: number, -- studs (borne de validation, largeur de jeu à définir)
	SlopeWidthMax: number, -- studs (borne de validation, largeur de jeu à définir)
	MaxId: number, -- identifiants d'objets 1..MaxId
	MaxCents: number, -- solde maximal accepté en centimes (garde-fou, reste << 2^53 : entiers exacts)
	MaxEncodedBytes: number, -- taille JSON d'un profil au-delà de laquelle une anomalie est journalisée
	-- Portée de construction (correctif QA E3-06, GDD §5 « le serveur valide ... distance ») : distance maximale,
	-- À PLAT dans le plan local de la vallée, entre le personnage (HumanoidRootPart) et le point le plus proche
	-- de l'objet posé (centre d'un bâtiment, tracé de piste, ligne du téléski). Sans personnage : refus TooFar.
	MaxBuildReach: number, -- studs (300 m de jeu x World.StudsPerMeter)
	-- SEC-03 (audit anti-triche du 2026-12-11 ; Net, Utilities/FloodGuard) : rejets de Remotes ("rate", "invalid",
	-- "direction" ; jamais "error") tolérés par joueur sur FloodWindowSeconds ; au-delà, expulsion et ligne de journal.
	FloodRejectThreshold: number,
	FloodWindowSeconds: number,
}

local EconomyRenown = require(script.Parent.EconomyRenown)
local World = require(script.Parent.World)

-- Courbe B (DEC-093 ; ARGENT_QUI_ACCELERE §22 et §23.7) : les plafonds d'argent suivent EconomyRenown.Enabled. Avec
-- Enabled = false (aujourd'hui), ils restent EXACTEMENT ceux d'avant ; avec Enabled = true, ils passent aux valeurs de
-- EconomyRenown.Guards dans la MÊME version de schéma que la migration (v18) : un solde migré n'est jamais tronqué.
local RENOWN_ON = EconomyRenown.Enabled == true

local Limits: LimitsConfig = table.freeze({
	MaxBuildings = 60, -- à confirmer par Game & Economy (location, café et décorations)
	MaxSlopes = 1, -- à confirmer par Game & Economy (prototype D3 : 1 piste)
	MaxLifts = 1, -- à confirmer par Game & Economy (prototype D3 : 1 téléski)
	MaxSlopePoints = 32, -- borne technique ; le GDD limite le tracé à 10 points (Config/Economy.Slope.MaxPoints)
	MaxLevel = 4, -- DEC-064 : téléski niv. 3 et 4 (location et buvette : niv. 2 au plus, faute de prix au-delà)

	SchemaMaxBuildings = 60,
	SchemaMaxSlopes = 8,
	SchemaMaxLifts = 4,
	SchemaMaxLevel = 8,
	SchemaMaxObjectives = 64,
	ObjectiveIdMaxLength = 32,
	SchemaMaxStars = 8,
	SchemaMaxGifts = 32,
	SchemaMaxCinematics = 32,
	SchemaMaxSnowSections = 64,
	SchemaMaxColor = 63,
	ColorSlots = 3,
	FineRotationMax = 14,
	SchemaMaxLandmarkGifts = 8,
	SchemaMaxMissions = 64, -- 10 chapitres x ~6 missions (D13)
	SchemaMaxSouvenirs = 256,
	SchemaMaxPity = 16,
	-- Schéma v8 (alpha) :
	SchemaMaxStaffGrade = 8,
	SchemaMaxChaletItems = 40,
	SchemaMaxStoredDecor = 40,
	-- Lot G1 (DEC-089, DEC-091) : 64 -> 96 (55 objets de coffre + ≈ 24 exclusifs : visiteurs, courses, chapitres).
	-- Relèvement seulement : aucune sauvegarde existante n'est tronquée.
	-- Liste v6 (DEC-097 point 22, ECONOMIE_BOUTIQUE_V2 §17.12) : 96 -> 256, AVEC le format compact
	-- (Utilities/CollectionSave : 1 bit par place de l'ordre figé ; 256 identifiants en liste coûteraient ≈ 4,9 Ko).
	SchemaMaxCosmetics = 256,
	SchemaMaxCatalog = 256, -- 256 places de l'ordre figé = 43 caractères en bits
	SchemaMaxCollectionOverflow = 16, -- identifiants possédés hors de l'ordre figé (liste `o`), au plus
	-- Objets en diamant givré sauvegardés (place + numéro de série, 36 bits = 6 caractères chacun), au plus. 40 -> 64 le
	-- 2026-12-09 (QA groupe B) : le catalogue v7 compte 48 objets Légendaires ou mieux (DiamondMinRarity) ; +24 diamants
	-- = +144 octets au pire cas, mesuré par SaveV8.spec (23 547 octets avant, budget DEC-065 de 24 576).
	SchemaMaxDiamonds = 64,
	SchemaMaxApplied = 60, -- = SchemaMaxBuildings
	SchemaMaxDiscoveries = 32,
	SchemaMaxChests = 99,
	SchemaMaxShards = 1_000_000,
	SchemaMaxFlakes = 5,
	SchemaMaxGuideSeconds = 4 * 3600,
	SchemaMaxBoostPct = 100,
	SchemaMaxLikesGiven = 32,
	SchemaMaxLikes = 1_000_000_000,
	SchemaMaxReturnStack = 3,
	SchemaMaxPityRules = 8,
	SchemaMaxChestPity = 1_000,
	SchemaMaxDay = 999_999, -- an 4707 : 6 chiffres
	-- 10 chiffres : couvre 180 min x Limits.MaxOfflineRefCents (2,7e8 centimes). Courbe B : 2^53 - 1 (QH11 au palier 10 :
	-- 10,8 Bn€).
	SchemaMaxQuestCount = if RENOWN_ON then EconomyRenown.Guards.SchemaMaxQuestCount else 9_999_999_999,
	SchemaMaxRaceTracks = 8,
	SchemaMaxRaceMs = 3_600_000, -- 1 h
	SchemaMaxRaceFinished = 999_999_999,
	CatalogIdMaxLength = 16, -- budget de taille v8 (< 16 Ko au pire cas de l'alpha, test SaveV8.spec)
	ChaletCoordinateLimit = 128,
	-- DEC-066 point 8 (CONTENU_V1 §3.7) : 15 000 €/min, jamais atteint avant ≈ 24 h de jeu (courbe validée : 2 323 €/min
	-- à 3 h). Avant : 2 000 €/min, dépassé dès 2 h 33. Borne aussi la suite VIP du grand chalet.
	MaxOfflineRefCents = 1_500_000,
	Alpha = table.freeze({
		MaxSlopes = 3,
		MaxLifts = 2,
		MaxChairlifts = 1,
		MaxTBars = 1,
		MaxHotels = 1,
		MaxChaletItems = 30,
		MaxStoredDecor = 20,
		MaxStaffGrade = 3,
		MaxCollabLog = 50,
	}),

	CoordinateLimit = 4096,
	RotationSteps = 24,
	SlopeWidthMin = 1,
	SlopeWidthMax = 128,
	MaxId = 2 ^ 31 - 1,
	-- = l'ancien MaxEuros (1e12) x 100 : une valeur v1 bornée reste bornée à l'identique. Courbe B : 9e15 (90 Bn€, juste
	-- sous 2^53) ; un crédit qui ferait dépasser est ÉCRÊTÉ (RenownRules.ClipCredit), jamais refusé.
	MaxCents = if RENOWN_ON then EconomyRenown.Guards.MaxCents else 1e14,
	MaxEncodedBytes = 32 * 1024,
	-- 300 m de jeu (750 studs à l'échelle 2,5 ; suit World.StudsPerMeter comme le gabarit) : généreux. Le front de
	-- neige mesure 300 m de large et la caméra de construction se déplace sans le personnage : depuis n'importe quel
	-- point du front de neige, tout le front de neige et le bas de la piste et du téléski restent à portée. Depuis
	-- le haut du versant, il faut
	-- redescendre pour construire en bas (et inversement). Bloque la construction « à distance » (depuis le
	-- massif ou le fond d'une autre vallée). À ajuster en playtest (Game & Economy).
	MaxBuildReach = World.MetersToStuds(300),
	-- SEC-03 : 600 rejets en 60 s = 10 rejets PAR SECONDE pendant une minute entière. Un client honnête n'y arrive pas :
	-- les envois continus sont espacés côté client sous le débit de leur seau (GroomerDrive et SnowmobileDrive au plus
	-- 1/0,15 s pour 8/s, SprintSet 4/s pour 4/s, SnowballBusy 4/s pour 4/s, EarlySpeedSet 2/s pour 2/s) ; restent les
	-- boutons martelés sur un seau serré (ex. 1 jeton puis 1/60 s) : ≈ 1 rejet par pression, il faudrait 10 pressions par
	-- seconde tenues 60 s. Un gel du serveur qui libère d'un coup les appels en file coûte quelques dizaines de rejets.
	FloodRejectThreshold = 600,
	FloodWindowSeconds = 60,
})

return Limits
