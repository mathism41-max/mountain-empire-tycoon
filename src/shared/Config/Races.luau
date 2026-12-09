--!strict
-- Races (Config) : pistes chronométrées, portes, médailles et primes (DEC-089 point 3, lot G1). Propriétaire : lead-luau-developer (forme et anti-triche) ; primes et temps : game-economy-designer.
--
-- ⚠ PROVISOIRE : AUCUNE piste. Les courses attendent les skis du joueur (DEC-089 point 3 : avancés avant les courses)
-- et les pistes rouges et noires dessinées du haut (DEC-073, U3) ; portes posées dans le gabarit de vallée par l'Art
-- et le level design, en coordonnées LOCALES. Primes de médaille (0,5 / 1 / 2 min, 1re médaille de chaque niveau) et
-- facteurs des temps à battre : Config/EconomyShop.Races (ECONOMIE_BOUTIQUE_V2 §7) ; temps de référence de chaque piste
-- et pas maximal : à mesurer en Play avec les skis du joueur (Config/Movement.Skis).
-- Tant que Provisional = true, Utilities/LiveChecks refuse d'allumer Config/Features.Races.

local Race = require(script.Parent.Parent.Types.Race)

export type RacesConfig = {
	Provisional: boolean,
	MaxSessionSeconds: number, -- abandon automatique (PLAN_INTEGRATION_V2 §7 point 5)
	MaxStepStuds: number, -- distance maximale entre deux positions d'un pas serveur (au-delà : "Teleport") ; à mesurer
	Tracks: { Race.RaceTrackSpec },
}

local Races: RacesConfig = {
	Provisional = true,
	MaxSessionSeconds = 180,
	MaxStepStuds = 0, -- à mesurer en Play avec les skis du joueur (0 = non défini : refusé par LiveChecks)
	Tracks = {},
}

table.freeze(Races.Tracks)

return table.freeze(Races)
