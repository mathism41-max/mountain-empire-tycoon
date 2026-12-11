--!strict
-- Leaderboard (types) : contrats des classements mondiaux (OrderedDataStore, poussés par le serveur, rien dans le profil) (lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Réglages : Config/Leaderboards (noms des stores, intervalles, taille du top). Service :
-- Services/LeaderboardService (lot G6, drapeau Config/Features.Leaderboards) ; règles : Utilities/LeaderboardRules ;
-- client : Controllers/LeaderboardController (vue-modèle). Plan : PLAN_INTEGRATION_V2 §6.
-- Échelle FIXÉE à vie (le nom du store n'a pas de version) : Wealth = EUROS entiers (floor(centimes / 100)).
--
-- Règles (rappel) :
-- - Aucune Remote client -> serveur : le serveur pousse le top (Remote ToClient LeaderboardUpdate).
-- - Stores « fermés par défaut » (Config/Deployment) : Studio et places de test -> suffixe "_DEV" ; place inconnue ->
--   AUCUN store (classement du serveur seulement) ; production seulement sur une place de ProductionPlaceIds.
-- - Écriture par UpdateAsync qui garde le meilleur score (max, ou min pour un chrono), après
--   GetRequestBudgetForRequestType, dans une tâche à part (jamais dans un gestionnaire de Remote).
-- - Valeurs ENTIÈRES >= 0 ; aucun nom de joueur sauvegardé (Players:GetNameFromUserIdAsync en pcall, mis en cache).

-- Catégorie (identifiant publié au client ; le nom du store en dérive : ne jamais renommer).
--   Wealth : stats.totalEarned en EUROS entiers (lot G6 ; la source est en centimes) ; Skiers : stats.skiersWelcomed ;
--   Level : niveau du joueur ;
--   RaceTime : meilleur chrono (ms, plus petit = meilleur) d'une piste, hors classement mondial tant que l'anti-triche
--   des courses n'est pas mesuré (Config/Leaderboards).
export type LeaderboardCategory = "Wealth" | "Skiers" | "Level" | "RaceTime"

export type LeaderboardEntry = {
	userId: number,
	name: string, -- nom affiché (cache serveur ; "" si inconnu : l'interface montre un repli)
	value: number, -- entier >= 0
	rank: number, -- 1..TopSize
}

-- A6 (DEC-148) : période d'un classement : "All" = à vie (classement général), "Week" = semaine en cours
-- (Config/Leaderboards.Weekly, remis à zéro le samedi ; valeur = gain de la semaine).
export type LeaderboardPeriod = "All" | "Week"

-- Charge de la Remote ToClient LeaderboardUpdate (au plus 1 par catégorie et par période toutes les
-- ReadIntervalSeconds).
export type LeaderboardUpdate = {
	category: LeaderboardCategory,
	entries: { LeaderboardEntry },
	at: number, -- os.time() du serveur à la lecture
	scope: "World" | "Server", -- "Server" : aucun store accessible (place inconnue, budget épuisé)
	period: LeaderboardPeriod?, -- absent = "All" (charges d'avant A6)
	resetsAt: number?, -- "Week" seulement : os.time() de la prochaine remise à zéro
}

local CATEGORY_LIST: { LeaderboardCategory } =
	table.freeze({ "Wealth", "Skiers", "Level", "RaceTime" } :: { LeaderboardCategory })
local CATEGORIES: { [string]: boolean } = table.freeze({ Wealth = true, Skiers = true, Level = true, RaceTime = true })

return table.freeze({
	CategoryList = CATEGORY_LIST,
	Categories = CATEGORIES,
})
