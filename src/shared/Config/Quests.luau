--!strict
-- Quests (Config) : catalogue des 42 quêtes (27 quotidiennes, 15 hebdomadaires), paliers P1 à P4 et réglages du tableau (DEC-089, DEC-090, lot G1). Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- Sources : docs/narrative/QUETES_V2.md §2 à §4 (identifiants, événements, conditions « Disponible quand ») ;
-- objectifs recalés et palier P4 : docs/design/ECONOMIE_BOUTIQUE_V2.md §4.2 et §4.3 (« — » = 0 = non tirée à ce
-- palier ; QJ24 et QH14 passent en Moyenne ; QJ20 / QH08 / QH11 : 30 / 100 / 200 min ; v2 du 2026-12-09 : QH06 et
-- QH12 sous condition « au moins 3 Fêtes en stock » (PartyStock3), QH02 passe en Difficile, objectifs ×3,5, pour garder
-- 2 quêtes socle de la semaine en Difficile). Récompenses par cadence et
-- difficulté : Config/EconomyShop.Quests (quêtes du jour sans argent, DEC-090). Ouverture du tableau (25 min) :
-- QUETES_V2 §2 (proposition). CONTRAT : aucun service ne lit ce module tant que Config/Features.Quests est éteint.

local Quest = require(script.Parent.Parent.Types.Quest)

export type QuestsConfig = {
	Provisional: boolean,
	OpenAfterSeconds: number, -- tableau ouvert : chapitre 1 fini ET stats.openSeconds >= cette valeur
	TierSkiers: { number }, -- seuils de stats.skiersWelcomed des paliers P2, P3, P4 (P1 en dessous du premier)
	DynamicRoundCents: number, -- arrondi des objectifs d'argent (10 €)
	PerfectGroomSnow: number, -- neige moyenne de la piste en fin de passage pour PerfectGroom (QJ24, QH14)
	DecorHoldSeconds: number, -- une décoration compte si elle est encore en place après ce délai (QJ06)
	WeekAnchorDay: number, -- jour UTC (os.time() // 86 400) d'un lundi : début des semaines (1970-01-05 = 4)
	-- Quêtes jamais tirées (lot G5), avec la raison : la quête reste au catalogue (identifiant gardé), mais QuestRules
	-- ne la propose pas. Retirer une entrée quand sa raison disparaît.
	Disabled: { [string]: string },
	Catalog: { Quest.QuestDef },
}

local function q(
	id: string,
	cadence: Quest.QuestCadence,
	difficulty: Quest.QuestDifficulty,
	event: Quest.QuestEvent,
	targets: { number }?,
	dynamicMinutes: number?,
	requires: Quest.QuestRequirement
): Quest.QuestDef
	return table.freeze({
		id = id,
		cadence = cadence,
		difficulty = difficulty,
		event = event,
		targets = if targets then table.freeze(targets) else nil,
		dynamicMinutes = dynamicMinutes,
		requires = requires,
	})
end

local Quests: QuestsConfig = {
	Provisional = false, -- ECONOMIE_BOUTIQUE_V2 §4.3 recopié le 2026-12-09
	OpenAfterSeconds = 1_500, -- QUETES_V2 §2
	TierSkiers = { 1_000, 6_000, 30_000 }, -- ECONOMIE_BOUTIQUE_V2 §4.2
	DynamicRoundCents = 1_000,
	PerfectGroomSnow = 95, -- QJ24 : une piste damée en entier est à 100 (Snow.Groomed)
	DecorHoldSeconds = 120, -- QUETES_V2 QJ06
	WeekAnchorDay = 4,
	Disabled = {
		-- QA G1 M1 : une décoration se démolit remboursée à 100 % ; la tenir 2 min puis la démolir rendrait la quête
		-- gratuite. Pas de record de décoration dans la sauvegarde aujourd'hui (proposition : rapport du Lead, lot G5).
		QJ06 = "RefundLoop",
	},
	Catalog = {
		-- Quotidiennes (tableau de Léa), ECONOMIE_BOUTIQUE_V2 §4.3 : P1 / P2 / P3 / P4.
		q("QJ01", "Daily", "Easy", "SkierWelcomed", { 150, 180, 300, 450 }, nil, "Base"),
		q("QJ02", "Daily", "Easy", "ChocolateServed", { 30, 35, 60, 90 }, nil, "Base"),
		q("QJ03", "Daily", "Easy", "TicketServedByHand", { 10, 12, 15, 15 }, nil, "Base"),
		q("QJ04", "Daily", "Easy", "UpgradeBought", { 2, 2, 3, 3 }, nil, "UpgradesLeft"),
		q("QJ05", "Daily", "Easy", "GroomPassDone", { 1, 1, 1, 1 }, nil, "Base"),
		q("QJ06", "Daily", "Easy", "DecorPlaced", { 3, 3, 4, 4 }, nil, "Base"),
		q("QJ07", "Daily", "Easy", "RushStarted", { 1, 1, 1, 1 }, nil, "Base"),
		q("QJ08", "Daily", "Easy", "CabinChocolate", { 1, 1, 1, 1 }, nil, "Treehouse"),
		q("QJ09", "Daily", "Easy", "GroomerUpgradeBought", { 1, 1, 1, 1 }, nil, "GroomerStepLeft"),
		q("QJ10", "Daily", "Medium", "NightSkierWelcomed", { 50, 60, 100, 160 }, nil, "Base"),
		q("QJ11", "Daily", "Medium", "RentalServed", { 200, 250, 400, 650 }, nil, "Base"),
		q("QJ12", "Daily", "Medium", "GroomPassDone", { 2, 2, 3, 3 }, nil, "TwoSlopes"),
		q("QJ13", "Daily", "Medium", "PadBought", { 2, 2, 2, 2 }, nil, "PadsLeft"),
		q("QJ14", "Daily", "Medium", "PartySkierWelcomed", { 75, 90, 150, 230 }, nil, "PartyStock1"),
		q("QJ15", "Daily", "Medium", "SchoolPupil", { 0, 200, 250, 320 }, nil, "School"),
		q("QJ16", "Daily", "Medium", "VillageSale", { 0, 120, 200, 320 }, nil, "VillageShop"),
		q("QJ17", "Daily", "Medium", "BreakdownFixed", { 1, 1, 1, 1 }, nil, "Breakdowns"),
		q("QJ18", "Daily", "Medium", "RaceFinished", { 0, 2, 3, 3 }, nil, "Races"),
		q("QJ19", "Daily", "Hard", "SkierWelcomed", { 1_000, 1_200, 2_000, 3_000 }, nil, "Base"),
		q("QJ20", "Daily", "Hard", "CustomerCents", nil, 30, "Base"),
		q("QJ21", "Daily", "Hard", "GuideVisitDone", { 1, 1, 1, 1 }, nil, "Guide"),
		q("QJ22", "Daily", "Hard", "VillagePadBought", { 0, 2, 2, 2 }, nil, "VillagePadsLeft"),
		q("QJ23", "Daily", "Hard", "ChaletBlockBought", { 0, 1, 1, 1 }, nil, "SummitBlockLeft"),
		q("QJ24", "Daily", "Medium", "PerfectGroom", { 0, 1, 2, 2 }, nil, "GroomWidth"),
		q("QJ25", "Daily", "Hard", "VipSatisfied", { 0, 1, 1, 1 }, nil, "Legends"),
		q("QJ26", "Daily", "Hard", "HotelNight", { 0, 0, 40, 80 }, nil, "Hotel"),
		q("QJ27", "Daily", "Hard", "PartySkierWelcomed", { 150, 180, 300, 460 }, nil, "PartyStock2"),
		-- Hebdomadaires (carnet de Marcel), ECONOMIE_BOUTIQUE_V2 §4.3.
		q("QH01", "Weekly", "Easy", "SkierWelcomed", { 1_800, 2_000, 3_500, 5_500 }, nil, "Base"),
		q("QH02", "Weekly", "Hard", "ChocolateServed", { 1_200, 1_400, 2_450, 3_850 }, nil, "Base"), -- v2 : Difficile
		q("QH03", "Weekly", "Easy", "GroomPassDone", { 6, 6, 8, 8 }, nil, "Base"),
		q("QH04", "Weekly", "Easy", "UpgradeBought", { 8, 10, 12, 12 }, nil, "UpgradesLeft"),
		q("QH05", "Weekly", "Easy", "CabinChocolate", { 3, 3, 3, 3 }, nil, "Treehouse"),
		q("QH06", "Weekly", "Medium", "PartyStarted", { 2, 2, 3, 3 }, nil, "PartyStock3"),
		q("QH07", "Weekly", "Medium", "NightSkierWelcomed", { 450, 500, 850, 1_300 }, nil, "Base"),
		q("QH08", "Weekly", "Medium", "CustomerCents", nil, 100, "Base"),
		q("QH09", "Weekly", "Medium", "GuideVisitDone", { 0, 3, 3, 3 }, nil, "Guide"),
		q("QH10", "Weekly", "Medium", "BreakdownFixed", { 3, 4, 4, 4 }, nil, "Breakdowns"),
		q("QH11", "Weekly", "Hard", "CustomerCents", nil, 200, "Base"),
		q("QH12", "Weekly", "Hard", "PartySkierWelcomed", { 225, 270, 450, 700 }, nil, "PartyStock3"),
		q("QH13", "Weekly", "Hard", "BigStepBought", { 0, 5, 5, 4 }, nil, "BigStepsLeft"),
		q("QH14", "Weekly", "Medium", "PerfectGroom", { 0, 4, 5, 6 }, nil, "GroomWidth"),
		q("QH15", "Weekly", "Hard", "VipSatisfied", { 0, 3, 4, 4 }, nil, "Legends"),
	},
}

table.freeze(Quests.TierSkiers)
table.freeze(Quests.Catalog)
table.freeze(Quests.Disabled)

return table.freeze(Quests)
