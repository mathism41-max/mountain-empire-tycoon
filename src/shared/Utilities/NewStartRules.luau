--!strict
-- NewStartRules : règles PURES du rythme du nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2) : ancien déclencheur de la cinématique « L'héritage » au 2e client encaissé après la réparation du café (désactivé par DEC-145 : réparation jouée du téléski) ; prime HireFirst (lot 2, DEC-143). Propriétaire : lead-luau-developer.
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

-- DEC-145 (2026-12-11, créateur : « je veux que la cinématique se déclenche lorsqu'on appuie sur R2 pour réparer le
-- téléski ») : déclencheur « Bolt » = réparation jouée (HeritageCinematic.Repair). « Served » = ancien déclencheur du
-- lot 1 (2e client après le café, 40 s, 2:10 : CinematicDue), DÉSACTIVÉ et gardé.
NewStartRules.CinematicTrigger = "Bolt" :: "Bolt" | "Served"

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

-- Déclenchement par les CLIENTS (NewStartService, à chaque encaissement et chaque seconde) : CinematicDue seulement si
-- le déclencheur est « Served » ; DEC-145 (« Bolt ») : jamais.
function NewStartRules.ClientTrigger(input: CinematicInput): (boolean, CinematicReason?)
	if NewStartRules.CinematicTrigger ~= "Served" then
		return false, nil
	end
	return NewStartRules.CinematicDue(input)
end

-- Prime HireFirst (DEC-143, « Embauche ta 1re employée ») : relue à chaque CrewChanged, qui part aussi à chaque
-- pastille d'un employé (CrewService.Train), pas seulement à l'embauche.
export type HireFirstInput = {
	awakening: boolean, -- phase « Réveil » (le début n'est pas fini)
	hiredNow: boolean, -- au moins un employé embauché maintenant
	hiredAtLoad: boolean?, -- au moins un employé embauché au chargement du profil ; nil = inconnu (refus prudent)
	completed: boolean, -- HireFirst déjà dans objectivesCompleted
	cafeOldRate: boolean?, -- lot 4 : prime du café versée 4 000 € (NewStartEconomy.CafePaidOldRate) : pas de HireFirst
}

-- QA 2026-12-11 (relecture des lots 1 et 2) : un profil qui avait DÉJÀ un employé au chargement ne reçoit jamais la
-- prime (sinon la 1re pastille de Léa versait +2 500 € à un ancien profil encore au Réveil).
-- Lot 4 (QA 2026-12-11 §3 point 1) : réservé aux nouveaux départs : un profil dont le café a été payé au tarif d'avant
-- (4 000 €) ne touche pas les +2 500 € (le total des primes reste 6 000 €).
function NewStartRules.HireFirstDue(input: HireFirstInput): boolean
	return input.awakening
		and input.hiredNow
		and input.hiredAtLoad == false
		and not input.completed
		and input.cafeOldRate ~= true
end

-- Ligne d'objectif « Embauche ta 1re employée » (attribut HireFirstGoal, lot 4) : "Done" réussi ; "Open" quand la
-- plaque de Léa est la plaque de chantier courante et que la prime est encore possible ; "" sinon.
export type HireFirstGoalInput = {
	completed: boolean,
	awakening: boolean,
	hiredAtLoad: boolean?,
	cafeOldRate: boolean,
	leaPadCurrent: boolean,
}

function NewStartRules.HireFirstGoal(input: HireFirstGoalInput): string
	if input.completed then
		return "Done"
	end
	if input.awakening and input.hiredAtLoad == false and not input.cafeOldRate and input.leaPadCurrent then
		return "Open"
	end
	return ""
end

return table.freeze(NewStartRules)
