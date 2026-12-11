--!strict
-- Leaderboards (Config) : noms des OrderedDataStore, intervalles d'écriture et de lecture, taille du top (lot G1). Propriétaire : lead-luau-developer.
-- Réglages techniques (aucune valeur d'économie). Règle « fermé par défaut » : le nom réel du store est
-- StorePrefix .. catégorie, suivi de Config/Deployment.DevSuffix en Studio et sur les places de test ; place inconnue :
-- aucun store (classement du serveur seulement). PLAN_INTEGRATION_V2 §6. Classement de la semaine : bloc Weekly (A6).

local Leaderboard = require(script.Parent.Parent.Types.Leaderboard)

export type CategorySpec = {
	category: Leaderboard.LeaderboardCategory,
	ascending: boolean, -- vrai : plus petit = meilleur (chrono)
	world: boolean, -- faux : jamais écrit dans un store mondial (classement du serveur seulement)
}

export type LeaderboardsConfig = {
	StorePrefix: string,
	WriteIntervalSeconds: number, -- au plus une écriture par joueur et par catégorie dans cet intervalle (+ départ)
	ReadIntervalSeconds: number, -- lecture du top de chaque catégorie, puis Remote LeaderboardUpdate
	TopSize: number,
	CloseBudgetSeconds: number, -- temps maximal des écritures de BindToClose
	-- Lot G6 (LeaderboardService) :
	SampleSeconds: number, -- relevé des valeurs des joueurs présents (lecture du profil, aucun appel réseau)
	FirstReadDelaySeconds: number, -- première lecture du top après le démarrage du service
	BudgetReserve: number, -- requêtes GetAsync / SetIncrementSortedAsync / GetSortedAsync laissées aux sauvegardes
	NameCacheSize: number, -- noms gardés en mémoire (Players:GetNameFromUserIdAsync)
	NameTtlSeconds: number, -- durée de vie d'un nom en cache (un pseudo peut changer)
	NameRetrySeconds: number, -- attente avant de redemander un nom après un échec
	MaxNameLookupsPerRead: number, -- appels GetNameFromUserIdAsync au plus par lecture du top (toutes catégories)
	MaxDepartedTracked: number, -- joueurs partis dont l'écriture de départ reste en attente (budget épuisé)
	Categories: { CategorySpec },
	-- A6 (DEC-148 point 3) : classement de la semaine, à côté du classement à vie (drapeau Config/Features
	-- .WeeklyLeaderboard, et seulement si les classements sont allumés). Un store par semaine et par catégorie :
	-- WeekStorePrefix .. catégorie .. "_" .. numéro de semaine (+ Deployment.DevSuffix en Studio et en test).
	Weekly: {
		WeekStorePrefix: string,
		Categories: { Leaderboard.LeaderboardCategory }, -- catégories décroissantes seulement (gains de la semaine)
		ResetWeekday: number, -- 0 = dimanche … 6 = samedi
		ResetHourUtc: number, -- heure UTC de la remise à zéro
	},
}

local Leaderboards: LeaderboardsConfig = {
	StorePrefix = "MET_Top_",
	WriteIntervalSeconds = 180,
	ReadIntervalSeconds = 300,
	TopSize = 10,
	CloseBudgetSeconds = 15,
	SampleSeconds = 15,
	FirstReadDelaySeconds = 10,
	BudgetReserve = 10,
	NameCacheSize = 200,
	NameTtlSeconds = 3600,
	NameRetrySeconds = 120,
	MaxNameLookupsPerRead = 30,
	MaxDepartedTracked = 60,
	Categories = {
		table.freeze({ category = "Wealth", ascending = false, world = true }) :: CategorySpec,
		table.freeze({ category = "Skiers", ascending = false, world = true }) :: CategorySpec,
		table.freeze({ category = "Level", ascending = false, world = true }) :: CategorySpec,
		-- Hors classement mondial tant que l'anti-triche des courses n'est pas mesuré (PLAN §6 point 7).
		table.freeze({ category = "RaceTime", ascending = true, world = false }) :: CategorySpec,
	},
	-- Samedi 16 h UTC = 17 h à Paris en hiver : aligné sur la proposition du rendez-vous du samedi (A4, choix du
	-- créateur en attente). Changer ces deux nombres déplace la remise à zéro (aucune donnée à migrer : chaque semaine
	-- a son store).
	Weekly = table.freeze({
		WeekStorePrefix = "MET_TopWeek_",
		Categories = table.freeze({ "Wealth", "Skiers" } :: { Leaderboard.LeaderboardCategory }),
		ResetWeekday = 6,
		ResetHourUtc = 16,
	}),
}

table.freeze(Leaderboards.Categories)

return table.freeze(Leaderboards)
