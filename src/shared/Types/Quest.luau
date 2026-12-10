--!strict
-- Quest (types) : contrats des quêtes quotidiennes et hebdomadaires et des 26 événements de jeu comptés par le serveur (DEC-089, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue : Config/Quests (docs/narrative/QUETES_V2.md, objectifs recalés par ECONOMIE_BOUTIQUE_V2
-- §4.3) ; récompenses : Config/EconomyShop.Quests (§4.1 ; quêtes du jour SANS argent, DEC-090). Point d'entrée des
-- événements : Services/PlayEvents (émis dès maintenant par les services existants ; aucune quête active tant que
-- Config/Features.Quests est éteint). Service prévu : Services/QuestService (lot G5). Plan : PLAN_INTEGRATION_V2 §5.
--
-- Demandes du narrative-designer (QUETES_V2 §6) appliquées au contrat :
-- 1. Le texte n'est JAMAIS sauvegardé : `id` seulement (texte : UI/Strings.Quests.<Id>, ui-ux).
-- 2. Chaque définition porte `requires` (condition lue par le serveur au tirage) et `targets` (P1 à P4) ou
--    `dynamicMinutes` ; l'objectif est calculé AU TIRAGE et enregistré dans la quête (il ne bouge plus jusqu'au reset).
-- 3. Réclamation automatique au reset des quêtes finies non récupérées (Notice "QuestsCollected").
-- 4. Les 26 événements ci-dessous sont émis par les services qui valident déjà l'action (Services/PlayEvents).
-- 5. Ouverture du tableau : chapitre 1 fini ET stats.openSeconds >= Config/Quests.OpenAfterSeconds.

local Chest = require(script.Parent.Chest)

-- Événement de jeu compté (identifiants SAUVEGARDÉS nulle part, mais lus dans la Config : ne jamais renommer).
-- Source (service qui l'émet) entre parenthèses ; « aucune source » = déclaré, jamais émis tant que le système
-- n'existe pas (la quête n'est alors jamais tirée : condition `requires`).
export type QuestEvent =
	"SkierWelcomed" -- arrivée comptée dans stats.skiersWelcomed (VisitorService)
	| "NightSkierWelcomed" -- arrivée pendant la nuit du cycle (VisitorService, DayCycleService)
	| "PartySkierWelcomed" -- arrivée pendant une Fête (VisitorService, boosts.partyEndsAt)
	| "ChocolateServed" -- tasse comptée dans stats.chocolatesServed (VisitorService)
	| "TicketServedByHand" -- forfait encaissé à la main au comptoir (CounterService)
	| "RentalServed" -- location payée (VisitorService)
	| "UpgradeBought" -- pastille, niveau ou apparence achetés (UpgradeService)
	| "GroomerUpgradeBought" -- pastille du garage (dameuse améliorable, UpgradeService)
	| "GroomPassDone" -- passage de dameuse terminé qui a fait monter la neige (GroomerService)
	| "PerfectGroom" -- passage terminé, neige moyenne de la piste >= Config/Quests.PerfectGroomSnow (GroomerService)
	| "DecorPlaced" -- décoration neuve encore en place Config/Quests.DecorHoldSeconds après sa pose (ConstructionService)
	| "RushStarted" -- Coup de feu au guichet lancé (BoostService)
	| "PartyStarted" -- Fête lancée depuis le stock (BoostService)
	| "CabinChocolate" -- chocolat d'Émile du jour dans la cabane (TreehouseService)
	| "PadBought" -- plaque payante achetée par PadBuy, quelle qu'elle soit (PadService)
	| "VillagePadBought" -- plaque du village achetée : étape, lotissement, niveau (VillageService)
	| "ChaletBlockBought" -- bloc du grand chalet acheté (SummitService)
	| "BigStepBought" -- étape d'un grand bâtiment : village, grand chalet, école, bar d'altitude, cabane, hôtel
	| "SchoolPupil" -- élève accueilli à l'école de ski (VisitorService, bilan `students`)
	| "VillageSale" -- achat d'un client dans un commerce du village (VisitorService, bilan `villageSales`)
	| "HotelNight" -- nuit d'hôtel payée à l'aube (V1Service)
	| "GuideVisitDone" -- fin d'une visite du Guide des Neiges, quelle que soit la note (GuideService.Noted)
	| "BreakdownFixed" -- panne réparée (aucune source : pannes U4)
	| "RaceFinished" -- descente chronométrée finie (aucune source : RaceService, lot G7)
	| "VipSatisfied" -- visiteur légendaire reparti satisfait (aucune source : LegendService)
	| "CustomerCents" -- CENTIMES crédités avec la raison "Customer" seulement (EconomyService.BalanceChanged)

export type QuestCadence = "Daily" | "Weekly"
export type QuestDifficulty = "Easy" | "Medium" | "Hard"

-- Condition de tirage (QUETES_V2, colonne « Disponible quand ») lue par le serveur au tirage (QuestRules, lot G5).
-- "Base" = socle (toujours tirable). Les conditions « il reste au moins {n} … » sont évaluées avec l'objectif tiré.
export type QuestRequirement =
	"Base"
	| "Treehouse" -- cabane finie
	| "GroomerStepLeft" -- il reste une pastille de dameuse ouverte
	| "TwoSlopes" -- au moins 2 pistes tracées
	| "PadsLeft" -- il reste au moins {n} plaques ouvertes
	| "UpgradesLeft" -- il reste au moins {n} pastilles achetables
	| "PartyStock1" -- au moins 1 Fête en stock
	| "PartyStock2" -- au moins 2 Fêtes en stock
	| "PartyStock3" -- au moins 3 Fêtes en stock (QH06, QH12 : ECONOMIE_BOUTIQUE_V2 §4.3, la semaine n'a que 2 Fêtes
	-- garanties par le cadeau du jour ; même lecture que PartyStock1 / 2 : boosts.stock.Party >= n au tirage, lot G5)
	| "School" -- école OUVERTE (étape 3, ECONOMIE_BOUTIQUE_V2 §4.3 QJ15)
	| "VillageShop" -- village ouvert et au moins 1 commerce construit
	| "VillagePadsLeft" -- village ouvert et au moins {n} plaques restantes
	| "SummitBlockLeft" -- site du sommet découvert et au moins un bloc restant
	| "BigStepsLeft" -- au moins {n} étapes de grands bâtiments restantes
	| "GroomWidth" -- au moins une pastille « Largeur damée »
	| "Guide" -- Guide des Neiges en jeu (1re visite possible)
	| "Hotel" -- hôtel fini
	| "Breakdowns" -- pannes en jeu (U4) : jamais vrai tant que le système n'existe pas
	| "Races" -- courses en jeu et skis du joueur (lot G7, DEC-089 point 3) : idem
	| "Legends" -- visiteurs légendaires en jeu (drapeau Features.Legends) : idem

-- Récompense d'une quête, par cadence et difficulté (Config/EconomyShop.Quests.Rewards, ECONOMIE_BOUTIQUE_V2 §4.1).
-- refMinutes : minutes du revenu de référence (daily.refCentsPerMin borné [RefFloorCents ; RefCapPerLevelCents ×
-- niveau], arrondi en dessous à RoundDownCents), payées par le payeur réservé "Quest" et rognées par le plafond D11 ;
-- 0 pour les quêtes du jour (DEC-090). xpShare : part du niveau en cours (source XP "Quest", XpRules.PercentXp).
-- shards : éclats. chest : coffre ajouté au stock (nil = aucun).
-- Repli d'une récompense « objet » (éclats ou coffre) quand Config/Features.Chests est éteint pour le joueur (lot G5,
-- consigne du Studio Director du 2026-12-10) : un boost GRATUIT déjà existant (BoostService : Fête ou Vitesse), ajouté à
-- la réserve (activé tout de suite si elle est pleine, BoostService.Grant). Table : Config/EconomyShop.Quests.ChestFallback.
export type QuestBoostKind = "Party" | "Speed"
export type QuestFallback = { boost: QuestBoostKind, count: number }

export type QuestReward = {
	refMinutes: number,
	xpShare: number,
	shards: number,
	chest: Chest.ChestKind?,
}

-- Définition (Config/Quests.Catalog). targets : objectif aux paliers P1 à P4 (0 = non tirée à ce palier ; palier lu
-- au tirage sur stats.skiersWelcomed, Config/Quests.TierSkiers) ; dynamicMinutes : objectif = k minutes du revenu de
-- référence, arrondi à 10 € (CENTIMES). Exactement un des deux est présent (Utilities/LiveChecks.Quests).
export type QuestDef = {
	id: string, -- "QJ01".."QJ27", "QH01".."QH15" : SAUVEGARDÉ, jamais renommé
	cadence: QuestCadence,
	difficulty: QuestDifficulty,
	event: QuestEvent,
	targets: { number }?,
	dynamicMinutes: number?,
	requires: QuestRequirement,
}

-- Quête tirée (sauvegardée). target fixé au tirage ; progress borné à target ; collected : récompense versée.
export type ActiveQuest = {
	id: string,
	target: number,
	progress: number,
	collected: boolean,
}

-- Champ v16 `quests` (propriétaire prévu : QuestService). day : jour UTC du tirage quotidien (0 = jamais tiré) ;
-- week : indice de la semaine (lundi 00:00 UTC) du tirage hebdomadaire ; daily / weekly : 3 quêtes chacune au plus
-- (ordre Facile, Moyen, Difficile) ; flags : bits réservés (bit 0 : relance du jour utilisée, QUETES_V2 §7 question 3,
-- en attente du créateur).
export type QuestData = {
	day: number,
	week: number,
	daily: { ActiveQuest },
	weekly: { ActiveQuest },
	flags: number,
}

-- Refus de QuestCollect (ActionResult.error) : "NotLoaded", "Unavailable" (drapeau éteint, tableau pas ouvert),
-- "Invalid" (indice hors 1..6 ou quête absente), "NotReady" (pas finie), "Owned" (déjà récupérée), "Cap" (crédit
-- refusé : la quête redevient récupérable), "Full" (relecture QA m-5 : réserve du coffre de la quête pleine, rien n'est
-- donné, la quête redevient récupérable ; message « Ouvre tes coffres »).
export type QuestRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "NotReady" | "Owned" | "Cap" | "Full"

-- Relecture QA achat de coffres m-B (2026-12-10) : coffres de quête NON reçus parce que la réserve du genre est pleine
-- (Limits.SchemaMaxChests). Lu par Utilities/QuestRules.ChestsRefusedFrom, relayé par Controllers/QuestController
-- .ChestsRefused ; texte (« Ouvre tes coffres ») : ui-ux, UI/Strings.
--   reason = "Full" : récupération À LA MAIN refusée (ActionResult QuestCollect error "Full") ; rien n'a été donné, la
--                     quête reste récupérable ; `quest` = identifiant, `chest` = genre du coffre de la quête, count = 1.
--   reason = "Lost" : récupération AUTOMATIQUE au changement de période (Notice QuestsCollected.chestsLost) : le reste
--                     a été versé, `count` coffres n'ont pas été donnés (perdus) ; `quest` et `chest` absents.
export type ChestsRefused = {
	reason: "Full" | "Lost",
	quest: string?,
	chest: string?,
	count: number,
}

local EVENT_LIST: { QuestEvent } = table.freeze({
	"SkierWelcomed",
	"NightSkierWelcomed",
	"PartySkierWelcomed",
	"ChocolateServed",
	"TicketServedByHand",
	"RentalServed",
	"UpgradeBought",
	"GroomerUpgradeBought",
	"GroomPassDone",
	"PerfectGroom",
	"DecorPlaced",
	"RushStarted",
	"PartyStarted",
	"CabinChocolate",
	"PadBought",
	"VillagePadBought",
	"ChaletBlockBought",
	"BigStepBought",
	"SchoolPupil",
	"VillageSale",
	"HotelNight",
	"GuideVisitDone",
	"BreakdownFixed",
	"RaceFinished",
	"VipSatisfied",
	"CustomerCents",
} :: { QuestEvent })

local EVENTS: { [string]: boolean } = {}
for _, event in EVENT_LIST do
	EVENTS[event] = true
end
table.freeze(EVENTS)

-- Événements sans source aujourd'hui (déclarés, jamais émis) : la condition `requires` des quêtes qui les lisent
-- reste fausse tant que leur système n'existe pas.
local UNSOURCED: { [string]: boolean } =
	table.freeze({ BreakdownFixed = true, RaceFinished = true, VipSatisfied = true })

local REQUIREMENTS: { [string]: boolean } = table.freeze({
	Base = true,
	Treehouse = true,
	GroomerStepLeft = true,
	TwoSlopes = true,
	PadsLeft = true,
	UpgradesLeft = true,
	PartyStock1 = true,
	PartyStock2 = true,
	PartyStock3 = true,
	School = true,
	VillageShop = true,
	VillagePadsLeft = true,
	SummitBlockLeft = true,
	BigStepsLeft = true,
	GroomWidth = true,
	Guide = true,
	Hotel = true,
	Breakdowns = true,
	Races = true,
	Legends = true,
})

local CADENCES: { [string]: boolean } = table.freeze({ Daily = true, Weekly = true })
local DIFFICULTY_LIST: { QuestDifficulty } = table.freeze({ "Easy", "Medium", "Hard" } :: { QuestDifficulty })
local DIFFICULTIES: { [string]: boolean } = table.freeze({ Easy = true, Medium = true, Hard = true })
-- Quêtes tirées par cadence (1 par difficulté) et indices de QuestCollect : 1..3 = quotidiennes, 4..6 = hebdomadaires.
local PER_CADENCE = 3
local SLOT_COUNT = 2 * PER_CADENCE
-- Paliers P1 à P4 (ECONOMIE_BOUTIQUE_V2 §4.2 : P4 « Station de légende », 30 000 clients et plus).
local TIER_COUNT = 4

return table.freeze({
	EventList = EVENT_LIST,
	Events = EVENTS,
	Unsourced = UNSOURCED,
	Requirements = REQUIREMENTS,
	Cadences = CADENCES,
	DifficultyList = DIFFICULTY_LIST,
	Difficulties = DIFFICULTIES,
	PerCadence = PER_CADENCE,
	SlotCount = SLOT_COUNT,
	TierCount = TIER_COUNT,
})
