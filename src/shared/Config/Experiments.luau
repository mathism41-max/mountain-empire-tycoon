--!strict
-- Experiments (Config) : clés des tests A/B lues par ConfigService (outil Roblox « Configs » et « Experiments », août 2026) et bornes de sécurité de chaque clé (A8, DEC-148 point 3). Propriétaire : lead-luau-developer.
-- ÉTEINT par défaut (Config/Features.Experiments = false) : Services/ExperimentService renvoie alors TOUJOURS la valeur
-- de repli donnée par l'appelant (la valeur actuelle de la Config du jeu). Allumé : la valeur de ConfigService est
-- lue pour le joueur (expériences comprises), puis BORNÉE ici ; une valeur absente, d'un autre type ou hors bornes
-- est refusée (repli). Aucune clé n'est encore branchée dans le jeu : brancher une clé = décision du créateur (argent :
-- simulateurs tools/validation/economy*.py d'abord, skill tycoon-economy-balancing).
--
-- Prix en Robux : ils ne passent PAS par ici (le prix d'un pass ou d'un produit est réglé sur la page du jeu) ; pour
-- les tester, outil Roblox de prix du Creator Hub (Monetization > Price optimization), réglé par le créateur.

export type ExperimentSpec = {
	key: string, -- clé dans le Creator Hub (Configs), identique au caractère près
	kind: "number" | "boolean",
	min: number?, -- nombres : bornes incluses
	max: number?,
	integer: boolean?, -- nombres : arrondi vers le bas
}

export type ExperimentsConfig = {
	RefreshSeconds: number, -- un joueur garde son instantané ; relu au plus à ce rythme
	Specs: { [string]: ExperimentSpec },
}

local Experiments: ExperimentsConfig = table.freeze({
	RefreshSeconds = 600,
	Specs = table.freeze({
		-- Plafond d'achat de coffres par jour (audit A8 : « plafond à relever selon les chiffres »). Non branché.
		ChestDailyCap = table.freeze({
			key = "chest_daily_cap",
			kind = "number",
			min = 3,
			max = 10,
			integer = true,
		} :: ExperimentSpec),
		-- Proposition de notification (A1) : après le 1er cadeau (vrai) ou seulement après le 2e (faux). Non branché.
		NotifAfterFirstGift = table.freeze({ key = "notif_after_first_gift", kind = "boolean" } :: ExperimentSpec),
	}),
})

return Experiments
