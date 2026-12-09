--!strict
-- WelcomeRules : fin de l'accueil (les 10 premières minutes, DEC-108, DEC-110 ; docs/design/ACCUEIL_10_MIN.md §3.5, §5, §6) et ce qui en dépend : patience, apparences, 1er cadeau du jour, niveau affiché, cadence de l'encaissement à la main, clients de l'ouverture. Pur. Propriétaire : lead-luau-developer.
--
-- Fin de l'accueil (§3.5 point 5, §5) : la cinématique de la grande réparation est FINIE (accusé « Heritage » reçu),
-- ou elle a été marquée vue depuis AckGraceSeconds sans accusé (client parti, réglage), ou une session précédente l'a
-- vue ; au plus tard à MaxPlaySeconds de jeu cumulé ; un profil sorti du Réveil (carnet acheté) a fini l'accueil.
-- Tant que l'accueil dure :
-- - patience INFINIE et arrivées en pause à 12, comme avant Léa (même après Léa) ;
-- - une seule apparence proposée : celle du guichet (LookTarget), et seulement après l'embauche de Léa (simulation :
--   Léa 2:30, apparence 2:58). Choix prudent du Lead : pendant TOUT le Réveil (même après la fin de l'accueil), seule
--   celle du guichet ; les autres gardent leur ouverture d'avant (carnet acheté, LookRules.IsOpen) ;
-- - le tout 1er cadeau du jour (20 €) attend la fin de l'accueil, ou la 2e session (§6) ;
-- - le niveau du joueur n'est affiché qu'après LevelShownSeconds de jeu (DEC-110 C).
--
-- API :
--   WelcomeRules.IsOver(input): boolean
--   WelcomeRules.LevelVisible(playSeconds, over): boolean
--   WelcomeRules.LookAllowed(targetId, awakening, leaHired): boolean
--   WelcomeRules.FirstGiftAllowed(firstEver, over, sessionCount): boolean
--   WelcomeRules.HandServe(lastAt, now): (allowed, waitSeconds)
--   WelcomeRules.OpeningSkiers : { number }   -- secondes de marche jusqu'au guichet des 3 clients de l'ouverture
--   WelcomeRules.OpeningFresh(boughtAt, now): boolean

export type OverInput = {
	awakening: boolean, -- phase « Réveil » (PadRules.IsActive)
	playSeconds: number, -- temps de jeu cumulé (PlayerDataService.GetPlayTime)
	heritageSeenAt: number?, -- os.time() du « déjà vu » Heritage (nil : pas encore réparé)
	sessionStartedAt: number, -- os.time() du chargement de cette session
	acked: boolean, -- accusé « Heritage » reçu pendant cette session (fin de la cinématique)
	now: number, -- os.time()
}

local WelcomeRules = {}

WelcomeRules.MaxPlaySeconds = 600 -- 10:00 de jeu : l'accueil finit au plus tard ici (§3.5 point 5)
WelcomeRules.AckGraceSeconds = 90 -- réparé sans accusé de la cinématique (21 s, passable) : fin quand même
WelcomeRules.LevelShownSeconds = 210 -- 3:30 (DEC-110 C)
WelcomeRules.LookTarget = "Counter" -- seule apparence avant la fin de l'accueil (§3.5 point 6)
WelcomeRules.HandServeSeconds = 2.5 -- un client toutes les 2,5 s à la main (§3.5 point 3, DEC-110 B)
WelcomeRules.HandServeSlack = 0.2 -- tolérance réseau (un appui pile à 2,5 s côté client)
WelcomeRules.OpeningSkiers = table.freeze({ 6, 14, 22 }) -- §3.5 point 2 : 3 skieurs ÉQUIPÉS déjà en route
WelcomeRules.OpeningFreshSeconds = 60 -- la plaque OpenTBar achetée il y a moins d'une minute : c'est l'ouverture

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function WelcomeRules.IsOver(input: OverInput): boolean
	if not input.awakening then
		return true
	end
	if finite(input.playSeconds) and input.playSeconds >= WelcomeRules.MaxPlaySeconds then
		return true
	end
	local seenAt = input.heritageSeenAt
	if seenAt == nil or not finite(seenAt) then
		return false
	end
	if input.acked or seenAt < input.sessionStartedAt then
		return true
	end
	return input.now - seenAt >= WelcomeRules.AckGraceSeconds
end

function WelcomeRules.LevelVisible(playSeconds: number, over: boolean): boolean
	return over or (finite(playSeconds) and playSeconds >= WelcomeRules.LevelShownSeconds)
end

function WelcomeRules.LookAllowed(targetId: string, awakening: boolean, leaHired: boolean): boolean
	return not awakening or (leaHired and targetId == WelcomeRules.LookTarget)
end

-- Le tout 1er cadeau (cagnotte de Steve) : à la fin de l'accueil, ou dès la 2e session (le joueur parti avant la fin
-- le reçoit en revenant). Les cadeaux suivants ne dépendent pas de l'accueil.
function WelcomeRules.FirstGiftAllowed(firstEver: boolean, over: boolean, sessionCount: number): boolean
	return not firstEver or over or (finite(sessionCount) and sessionCount >= 2)
end

-- Encaissement à la main : (permis maintenant, secondes à attendre sinon). `lastAt` nil = aucun encaissement encore.
function WelcomeRules.HandServe(lastAt: number?, now: number): (boolean, number)
	if lastAt == nil or not finite(lastAt) or not finite(now) then
		return true, 0
	end
	local wait = lastAt + WelcomeRules.HandServeSeconds - now
	if wait <= WelcomeRules.HandServeSlack then
		return true, 0
	end
	return false, wait
end

function WelcomeRules.OpeningFresh(boughtAt: number?, now: number): boolean
	return boughtAt ~= nil
		and finite(boughtAt)
		and now >= boughtAt
		and now - boughtAt <= WelcomeRules.OpeningFreshSeconds
end

return table.freeze(WelcomeRules)
