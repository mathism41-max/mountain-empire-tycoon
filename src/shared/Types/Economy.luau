--!strict
-- Economy (types) : contrats de l'argent et des objectifs (raisons de mouvement, identifiants d'objectif). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs chiffrées : Config/Economy (Game & Economy). Règles : Utilities/EconomyRules.
-- Monnaie (D11, GDD §5) : TOUS les montants sont des CENTIMES ENTIERS (5,00 € = 500). docs/TechnicalArchitecture.md §3.

-- Raison d'un crédit (EconomyService.Credit). Seules "Customer", "Objective" et "StoryFind" comptent dans
-- stats.totalEarned (et dans la garde « gains par minute »).
--   Starting  : solde de départ, versé une seule fois par sauvegarde (PlayerData.startingBalanceGranted)
--   Customer  : paiement d'un client (forfait, location, chocolat) — VisitorService (stats.customerEarned, v7)
--   Objective : prime d'objectif — ObjectiveService uniquement (stats.bonusEarned, v7)
--   StoryFind : trouvaille d'Émile (GDD v1.4 §11.3) — StoryService uniquement, une fois par mission (stats.bonusEarned)
--   Refund    : remboursement d'une démolition (prix payé, 0 pour un objet offert) — Construction/Slope/Lift
--   Debug     : outil de playtest MET_Debug, refusé hors Studio
--   DailyGift : cadeau du jour (refonte B2, ARBRE §3.1) — DailyGiftService uniquement, par un payeur RÉSERVÉ ; compté
--               comme prime (stats.bonusEarned, plafond D11)
--   Offline   : gains hors ligne (lot V1-1, DEC-066) — OfflineService uniquement, par un payeur RÉSERVÉ, une fois par
--               chargement ; ni recette client ni prime (hors stats.totalEarned, customerEarned et bonusEarned)
--   Guide     : prime du Guide des Neiges (lot V1-G, DEC-067), une fois par niveau atteint — GuideService uniquement,
--               par un payeur RÉSERVÉ ; comptée comme prime (bonusEarned), jamais comme recette client (hors revenu
--               de référence du hors ligne, qui ne lit que "Customer")
-- Lot G1 (DEC-089, ECONOMIE_BOUTIQUE_V2 §9) : trois primes, chacune par un payeur RÉSERVÉ, comptées comme primes
-- (stats.bonusEarned, plafond D11), jamais comme recette client, exclues des gardes largeCredit / earnRate comme la
-- prime du Guide (montants lus dans Config/EconomyShop) :
--   Quest     : quête de la SEMAINE récupérée (QuestService uniquement, IssueQuestPayer), quête marquée AVANT ; les
--               quêtes du jour ne versent pas d'argent (ECONOMIE_BOUTIQUE_V2 §4.1, en attente du créateur)
--   Vip       : 1re demande exaucée d'un visiteur légendaire (LegendService uniquement, IssueVipPayer), tampon AVANT
--   Race      : prime de la 1re médaille d'un niveau sur une piste (RaceService uniquement, IssueRacePayer)
-- L'album ne verse JAMAIS d'argent (coffres et éclats seulement, ECONOMIE_BOUTIQUE_V2 §3.3) : aucune raison "Album".
-- "Refund" sert aussi au remboursement technique d'un achat de coffre ou de boutique dont l'écriture a échoué APRÈS le
-- débit (payeur réservé IssuePurchaseRefundPayer : il retire aussi le montant de stats.totalSpent).
export type CreditReason =
	"Starting"
	| "Customer"
	| "Objective"
	| "StoryFind"
	| "Refund"
	| "Debug"
	| "DailyGift"
	| "Offline"
	| "Guide"
	| "Quest"
	| "Vip"
	| "Race"
	| "Tip" -- v7 (COFFRES_V7 §8) : pourboire du visiteur touché par une boule de neige ; prime (BonusCap), TipService
	-- Boutique Robux (DEC-107, COFFRES_V7 §17.1) : prime du pack « Pionnier » et minutes de ×2 converties en € (pass ×2).
	-- Payeur RÉSERVÉ (RobuxShopService, IssuePackPayer) : ni recette client ni prime (hors totalEarned, customerEarned,
	-- bonusEarned, donc hors BonusCap et hors revenu de référence du cadeau du jour), ni largeCredit ni earnRate.
	| "Pack"

-- Raison d'un débit (EconomyService.TryDebit). Toutes sauf "Debug" comptent dans stats.totalSpent.
-- Refonte B2 : "Pad" (bouton au sol sans objet propre : carnet, petits plus), "Step" (pastille d'amélioration ou de
-- qualité d'employé), "Hire" (embauche d'un employé).
-- Grand chalet (DEC-059) : "Summit" (bloc du grand chalet, jamais remboursé). Village (DEC-062) : "Village" (plaque du
-- village, jamais remboursée). Contenu V1 (lot V1-2, DEC-066) : "V1" (plaque d'un bâtiment par étapes de la V1,
-- jamais remboursée). Lot G1 (DEC-089) : "Chest" (coffre acheté en euros du jeu, ChestService), "Shop" (objet de la
-- boutique du jour, ShopService) ; jamais remboursés, sauf échec technique après le débit (IssuePurchaseRefundPayer).
-- Chalets 2 et 3 (DEC-092) : "AfterChalet" (morceau ou style d'un chalet de l'après-chalet, AfterChaletService, jamais
-- remboursé).
export type DebitReason =
	"Slope"
	| "Lift"
	| "Building"
	| "Decor"
	| "Upgrade"
	| "Debug"
	| "Pad"
	| "Step"
	| "Hire"
	| "Summit"
	| "Village"
	| "V1"
	| "Chest"
	| "Shop"
	| "AfterChalet"

export type MoneyReason = CreditReason | DebitReason

-- Objectifs guidés (GDD §5 ; phase 3 : GDD v1.3 §10.5, 13 objectifs ; ordre d'affichage dans Config/Economy.Objectives).
-- Les identifiants sont SAUVEGARDÉS (objectivesCompleted) : ne jamais renommer un identifiant existant.
export type ObjectiveId =
	"TraceSlope"
	| "OpenStation"
	| "BuildRental"
	| "BuildCafe"
	| "Star1"
	| "UpgradeLift"
	| "Serve50Chocolates"
	| "Star2"
	| "GroomSlope" -- phase 3 : « Dame ta piste » (qualité moyenne de la neige >= 90)
	| "Star3"
	| "PostcardStation" -- phase 3 : « Station de carte postale » (beauté de la station >= 90), récompense en OBJET
	| "Welcome100Skiers"
	| "Welcome200Skiers" -- phase 3 : « Accueille 200 skieurs »
	| "ThirdSlope" -- V1-2 (CONTENU_V1 §3.1) : « Trace une 3e piste depuis le télésiège » (condition SlopeCount 3)
	| "OpenSkiSchool" -- V1-2 (CONTENU_V1 §3.2) : « Ouvre ton école de ski » (condition SchoolOpen, V1Service)
	| "OpenAltBar" -- V1-3 (CONTENU_V1 §3.3) : « Ouvre le bar d'altitude » (condition AltBarOpen, V1Service)
	| "OpenHotel" -- V1-4 (CONTENU_V1 §3.5) : « Ouvre ton hôtel » (condition HotelOpen, V1Service)
	| "Star4" -- DEC-068 : 4 étoiles (réputation 88), prime 200 €
	| "Star5" -- DEC-068 : 5 étoiles (réputation 95), prime 400 €
	| "HireFirst" -- DEC-143 : « Embauche ta 1re employée », NOUVEAU DÉBUT seulement (Utilities/NewStartEconomy)

-- Condition de réussite (évaluée par le serveur ; le branchement réel arrive avec construction et visiteurs).
--   threshold : réputation minimale (Reputation), niveau (LiftLevel), compteur (ChocolatesServed, SkiersWelcomed).
export type ObjectiveConditionKind =
	"SlopePlaced"
	| "StationOpen"
	| "RentalPlaced"
	| "CafePlaced"
	| "Reputation"
	| "LiftLevel"
	| "ChocolatesServed"
	| "SkiersWelcomed"
	| "SnowQuality" -- phase 3 : qualité moyenne de la neige de la piste (0..100), évaluée par SlopeService
	| "StationBeauty" -- phase 3 : beauté de la station (0..100), évaluée par BeautyService
	-- Alpha, lot 2 (accroche des objectifs 11 et 13 de la spec, DomainRules.ObjectiveMet, évaluée par VisitorService) :
	-- AUCUN objectif de la Config ne les utilise encore (valeurs et numérotation : game-economy-designer).
	| "SlopeCount" -- pistes valides reliées à une remontée >= threshold
	| "SlopeColors" -- couleurs différentes parmi ces pistes >= threshold (« 2e piste d'une autre couleur » : 2)
	| "ChairOpen" -- télésiège valide relié à au moins une piste valide
	-- Contenu V1 (lot V1-2) : école ouverte (3e étape achetée). Validé par V1Service seulement (achat, chargement).
	| "SchoolOpen"
	-- Lot V1-4 : hôtel ouvert (3e étape achetée). Validé par V1Service seulement.
	| "HotelOpen"
	-- Lot V1-3 : bar d'altitude ouvert (2e étape achetée). Validé par V1Service seulement.
	| "AltBarOpen"
	-- Nouveau début (DEC-143) : 1er employé embauché. Validé par NewStartService seulement (drapeau NewStart).
	| "StaffHired"

-- reward : prime en centimes, entier > 0, versée une seule fois par sauvegarde ; OU 0 avec `gift` (phase 3,
-- DEC-027 point 3 : récompense en OBJET, AUCUN argent). gift : genre de bâtiment « repère » (catégorie Landmark de
-- Config/Buildings) dont la pose gratuite devient permise (1 par vallée, remboursement 0 €, ConstructionService).
export type ObjectiveSpec = {
	id: ObjectiveId,
	text: string, -- texte affiché (une ligne)
	reward: number,
	condition: ObjectiveConditionKind,
	threshold: number?,
	gift: string?,
}

-- Refus de ObjectiveService.Complete.
export type ObjectiveRefusal = "NotLoaded" | "Unknown" | "AlreadyCompleted" | "PaymentFailed"

-- Refus d'un mouvement de solde (EconomyRules).
export type MoneyRefusal = "InvalidAmount" | "Insufficient" | "Cap"

local CREDIT_REASONS: { [string]: boolean } = table.freeze({
	Starting = true,
	Customer = true,
	Objective = true,
	StoryFind = true,
	Refund = true,
	Debug = true,
	DailyGift = true,
	Offline = true,
	Guide = true,
	Quest = true,
	Vip = true,
	Race = true,
	Tip = true,
	Pack = true,
})
local DEBIT_REASONS: { [string]: boolean } = table.freeze({
	Slope = true,
	Lift = true,
	Building = true,
	Decor = true,
	Upgrade = true,
	Debug = true,
	Pad = true,
	Step = true,
	Hire = true,
	Summit = true,
	Village = true,
	V1 = true,
	Chest = true,
	Shop = true,
	AfterChalet = true,
})

return table.freeze({
	CreditReasons = CREDIT_REASONS,
	DebitReasons = DEBIT_REASONS,
})
