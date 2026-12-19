--!strict
-- LeaBreak (Config) : pause café de Léa au guichet, boucle du début (décision du créateur du 2026-12-18 au soir, option B). Propriétaire : lead-luau-developer.
-- Interrupteur : Features.LeaBreak (allumé le 2026-12-19, oui du créateur). Règles pures : Utilities/LeaBreakRules. Pas de machine à café pour l'instant.

export type LeaBreakConfig = {
	FirstPlaySeconds: number, -- temps de jeu CUMULÉ avant la 1re pause
	EverySeconds: number, -- d'un début de pause au suivant
	LastSeconds: number, -- durée d'une pause
	ServeOneIn: number, -- pendant la pause, elle encaisse un client sur … (« à moitié » = 2) ; les autres attendent
	-- Bonus versé à son retour si le joueur a tamponné au moins un client pendant la pause. Montant décidé par
	-- le créateur ; 0 = aucun versement (contrôlé par tests/unit/LeaBreak.spec).
	BonusCents: number,
	AfterChestSeconds: number, -- un coffre est ouvert à l'heure de la pause : elle part ce temps après sa fermeture
	WalkSeconds: number, -- aller ou retour entre le guichet et l'endroit où elle attendait avant son embauche
	ThanksSeconds: number, -- durée de sa bulle de retour
	BreakWord: string, -- au-dessus d'elle pendant la pause
	ThanksWord: string, -- à son retour, seulement si le joueur l'a remplacée (mots du créateur)
}

local Config: LeaBreakConfig = table.freeze({
	FirstPlaySeconds = 600,
	EverySeconds = 300,
	LastSeconds = 15,
	ServeOneIn = 2,
	BonusCents = 75, -- 3 forfaits du début (25 € chacun) : oui du créateur, 2026-12-19
	AfterChestSeconds = 5,
	WalkSeconds = 2,
	ThanksSeconds = 4,
	BreakWord = "Pause café",
	ThanksWord = "Merci patron !",
})

assert(Config.FirstPlaySeconds >= 0, "[Config.LeaBreak] FirstPlaySeconds invalide")
assert(Config.LastSeconds > 0 and Config.EverySeconds > Config.LastSeconds, "[Config.LeaBreak] durées invalides")
assert(Config.ServeOneIn >= 1 and Config.ServeOneIn % 1 == 0, "[Config.LeaBreak] ServeOneIn invalide")
assert(Config.BonusCents >= 0 and Config.BonusCents % 1 == 0, "[Config.LeaBreak] BonusCents invalide")
assert(Config.AfterChestSeconds > 0, "[Config.LeaBreak] AfterChestSeconds invalide")
assert(Config.WalkSeconds > 0 and Config.WalkSeconds < Config.LastSeconds, "[Config.LeaBreak] WalkSeconds invalide")
assert(Config.ThanksSeconds > 0, "[Config.LeaBreak] ThanksSeconds invalide")

return Config
