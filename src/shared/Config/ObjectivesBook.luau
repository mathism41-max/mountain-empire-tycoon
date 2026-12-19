--!strict
-- ObjectivesBook (Config) : menu Objectifs en chapitres et menu Ma station (chiffres un par un), maquettes « carnet
-- cartoon » validées par le créateur le 2026-12-17 (4 « oui » : coffre sur la 3e quête du jour, petit objectif sous
-- l'argent, chiffres de Ma station un par un avec « Nouveau ! », argent + coffre en fin de chapitre ; XP seulement sur
-- les quêtes du jour). Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- PROVISOIRE : découpage des chapitres 2 à 5, minutes de recette et seuils d'apparition sont des PROPOSITIONS du Studio
-- (aucun simulateur passé, économie gelée DEC-191). Rien n'est lu tant que Config/Features.ObjectivesBook est éteint.
-- Règles pures : Utilities/ObjectivesBookRules ; serveur : Services/ObjectiveService (récompense de chapitre) et
-- Services/QuestService (argent des quêtes du jour, ouverture du tableau).

export type Chapter = {
	key: string, -- clé de texte (Strings.ObjectivesBook.Chapters[key], UI)
	objectives: { string }, -- identifiants de Config/Economy.Objectives (ou StartGoalsRules.Ids), dans l'ordre d'affichage (3 à 5)
	rewardMinutes: number, -- argent : minutes de recette en direct, rognées par le plafond des primes (35 %)
	chests: number, -- coffres de la station (EconomyShop.SingleChest.Kind) donnés à la réclamation
}

export type ObjectivesBookConfig = {
	Provisional: boolean,
	Chapters: { Chapter },
	-- Quêtes du jour (drapeau allumé) : argent en minutes de recette en direct, par difficulté du tirage (1 Facile,
	-- 1 Moyenne, 1 Difficile ; la Difficile, 3e de la page, donne déjà le coffre de la station : EconomyShop.Quests).
	DailyRewardMinutes: { Easy: number, Medium: number, Hard: number },
	-- Tableau des quêtes du jour ouvert après ce temps de station ouverte (remplace « chapitre 2 de l'histoire + 25 min »).
	DailyOpenAfterSeconds: number,
	-- « Y aller » : montré seulement après ce temps sans aucun objectif réussi (une seule prochaine étape).
	NudgeAfterSeconds: number,
	-- Ma station : chiffres qui apparaissent un par un (€/s toujours ; puis skieurs/min ; puis total depuis le début),
	-- au nombre de skieurs accueillis (attribut SkiersWelcomed).
	PerMinuteAfterSkiers: number,
	TotalAfterSkiers: number,
}

local function chapter(key: string, objectives: { string }, rewardMinutes: number, chests: number): Chapter
	local spec: Chapter = {
		key = key,
		objectives = table.freeze(objectives),
		rewardMinutes = rewardMinutes,
		chests = chests,
	}
	return table.freeze(spec) :: any -- figé, lu en lecture seule (type d'entrée gardé)
end

local ObjectivesBook: ObjectivesBookConfig = {
	Provisional = true,
	Chapters = {
		-- Chapitre 1 (créateur, 2026-12-19) : 3 objectifs de la boucle du début, jusqu'à l'embauche de Léa. Déduits de la
		-- partie (Utilities/StartGoalsRules), pas dans Config/Economy. 1 min de ce que Léa encaisse : petit coup de pouce.
		chapter("C1", { "LoopCarry4", "LoopServe20", "LoopLea" }, 1, 1),
		-- Chapitres 2 à 5 : PROPOSITION (ordre de Config/Economy.Objectives, 3 à 5 objectifs). UpgradeLift, OpenSkiSchool,
		-- OpenAltBar et OpenHotel peuvent attendre un palier (Utilities/ObjectiveGate) : leur ligne reste un « ? » gris.
		chapter("C2", { "Welcome100Skiers", "Star1", "Serve50Chocolates", "UpgradeLift" }, 3, 1),
		chapter("C3", { "Welcome200Skiers", "Star2", "GroomSlope", "Star3" }, 4, 1),
		chapter("C4", { "ThirdSlope", "OpenSkiSchool", "OpenAltBar" }, 5, 1),
		chapter("C5", { "OpenHotel", "Star4", "PostcardStation", "Star5" }, 6, 1),
	},
	DailyRewardMinutes = { Easy = 1, Medium = 1.5, Hard = 2 },
	DailyOpenAfterSeconds = 300, -- comme le niveau et l'XP à l'écran (DEC-190 point 2)
	NudgeAfterSeconds = 60, -- maquette : « après environ 1 minute sans progrès »
	PerMinuteAfterSkiers = 20, -- maquette : « après le premier guichet » (Léa au 20e client, nouvelle boucle du début)
	TotalAfterSkiers = 100, -- objectif « Accueille 100 skieurs »
}

table.freeze(ObjectivesBook.Chapters)
table.freeze(ObjectivesBook.DailyRewardMinutes)

return table.freeze(ObjectivesBook)
