--!strict
-- Features (Config) : interrupteurs des fonctionnalités de l'alpha branchées lot par lot (phase 4). Propriétaire : lead-luau-developer.
-- Lu par les règles pures (Utilities/DomainRules) et les services. Chaque règle accepte aussi le drapeau en paramètre
-- (tests : les deux modes sont vérifiés). Remettre un drapeau à false rend le comportement du prototype (plafonds
-- Limits.MaxSlopes / MaxLifts, 40 visiteurs, forfait unique) ; les objets déjà construits restent sauvegardés et
-- reconstruits (plafonds de reconstruction = plafonds de l'alpha), seule la pose est de nouveau limitée.
--
-- AlphaDomain (lot 2, spec phase 4 §3 A1, DEC-029 point 3) : 2e et 3e piste, télésiège dans le 2e couloir de
-- remontée, forfait domaine (5 € / 8 €), attractivité, 80 visiteurs simulés par vallée.

export type FeaturesConfig = {
	AlphaDomain: boolean,
}

local Features: FeaturesConfig = table.freeze({
	AlphaDomain = true,
})

return Features
