--!strict
-- NewStartRules : règles PURES du rythme du nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2) : déclencheur de la cinématique « L'héritage » au 2e client encaissé après la réparation du café. Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/EconomyNewStart.Cinematic (ServedAfter = 2, LatestSecondsAfter = 40, LatestSessionSeconds = 130).
-- Utilisé par Services/NewStartService seulement si Utilities/NewStartLayout.IsOn() ; testé par tests/unit/NewStart.spec.
-- Aucune Instance, aucune horloge lue ici (l'appelant passe `now`).

local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)

export type CinematicInput = {
	seen: boolean, -- « L'héritage » déjà vue (profil) : jamais relancée
	awakening: boolean, -- phase « Réveil » (le début n'est pas fini)
	cafeAt: number?, -- secondes (horloge de l'appelant) de la réparation du café pendant cette session ; nil = pas encore
	servedSinceCafe: number, -- clients encaissés au guichet depuis la réparation
	now: number, -- même horloge que cafeAt
	playSeconds: number, -- temps de jeu cumulé (PlayerDataService.GetPlayTime)
}

export type CinematicReason = "Served" | "AfterCafe" | "Session"

local NewStartRules = {}

local CINE = EconomyNewStart.Cinematic

-- Faut-il lancer la cinématique maintenant ? (oui, raison) : au `ServedAfter`-ième client après le café ; au plus tard
-- `LatestSecondsAfter` s après le café ; et dans tous les cas à `LatestSessionSeconds` de jeu (garde-fou : 2:10).
function NewStartRules.CinematicDue(input: CinematicInput): (boolean, CinematicReason?)
	if input.seen or not input.awakening then
		return false, nil
	end
	local cafeAt = input.cafeAt
	if cafeAt ~= nil then
		if input.servedSinceCafe >= CINE.ServedAfter then
			return true, "Served"
		end
		if input.now - cafeAt >= CINE.LatestSecondsAfter then
			return true, "AfterCafe"
		end
	end
	if input.playSeconds >= CINE.LatestSessionSeconds then
		return true, "Session"
	end
	return false, nil
end

return table.freeze(NewStartRules)
