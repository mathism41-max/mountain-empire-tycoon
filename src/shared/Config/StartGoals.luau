--!strict
-- StartGoals (Config) : les premières minutes de la « nouvelle boucle du début », entre la 1re piste et Léa (plan validé par le créateur le 2026-12-19) : menu Objectifs vers 3 min, petite tâche facultative du boulon vers 4 min. Propriétaire : lead-luau-developer.
--
-- Temps comptés depuis l'arrivée dans la partie (PlayerDataService.GetPlayTime). Rien avant la 1re piste posée.
-- Règles pures : Utilities/StartGoalsRules ; serveur : Services/StartGoalsService.

local Config = {
	ObjectivesAfterSeconds = 180, -- chapitre 1 du menu Objectifs (Config/ObjectivesBook, 3 objectifs jusqu'à Léa)
	BoltAfterSeconds = 240, -- un boulon du téléski s'est desserré : facultatif, une seule fois par partie
	ChapterMinCents = 200, -- récompense du chapitre 1 si Léa n'a pas encore encaissé seule
	ChapterRoundCents = 10, -- arrondi à l'échelle du début (celui des quêtes, 1 000, donnait 0)
	BoltBonusCents = 60, -- petit bonus : environ un client servi (économie gelée, DEC-191)
}

assert(Config.BoltAfterSeconds > Config.ObjectivesAfterSeconds, "[Config.StartGoals] une nouveauté à la fois")
assert(Config.BoltBonusCents > 0 and Config.BoltBonusCents % 1 == 0, "[Config.StartGoals] bonus entier")

return table.freeze(Config)
