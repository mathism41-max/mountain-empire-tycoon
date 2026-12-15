--!strict
-- EconomyOffline : gains hors ligne de l'économie multiplicative (DEC-185, liste de nuit validée par Mathis le 2026-12-15).
-- Propriétaire : game-economy-designer (valeurs), lu par OfflineService. Remplace, quand MultPrices est allumé, le taux
-- 15 % + 5 % par poste et les 2 h à 8 h de DEC-107 J (EconomyAlpha.Offline, gardé pour l'ancienne courbe).
-- Gain = Rate x recette de base mesurée (sans temporaire ni pass x2 Robux) x secondes d'absence, taux plein, sans « heures
-- de nuit ». Absence comptée : BaseSeconds au début, + PerTierSeconds à chaque palier d'achats à partir de FromTier,
-- jamais plus de MaxSeconds.

return table.freeze({
	Rate = 0.10, -- 10 % des €/s
	BaseSeconds = 2 * 3600, -- 2 h au début
	PerTierSeconds = 30 * 60, -- +30 min aux paliers 4, 5, 6 et 7
	FromTier = 4,
	MaxSeconds = 4 * 3600, -- 4 h au plus
})
