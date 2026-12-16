--!strict
-- WelcomeRules : fin de l'accueil (les 10 premières minutes, DEC-108, DEC-110 ; docs/design/ACCUEIL_10_MIN.md §3.5, §5, §6) et ce qui en dépend : patience, apparences, 1er cadeau du jour, niveau affiché, cadence de l'encaissement à la main, clients de l'ouverture. Pur. Propriétaire : lead-luau-developer.
--
-- Fin de l'accueil (§3.5 point 5, §5) : la cinématique de la grande réparation est FINIE (accusé « Heritage » reçu),
-- ou elle a été marquée vue depuis AckGraceSeconds sans accusé (client parti, réglage), ou une session précédente l'a
-- vue ; au plus tard à MaxPlaySeconds de jeu cumulé ; un profil sorti du Réveil (carnet acheté) a fini l'accueil.
-- Tant que l'accueil dure :
-- - patience INFINIE et arrivées en pause à 12, comme avant Léa (même après Léa) ;
-- - une seule apparence proposée : celle du guichet (LookTarget), et seulement après l'embauche de Léa (simulation :
--   Léa 2:30, apparence 2:58). Décision du Studio Director (QA m5, 2026-12-09) : cette limite ne vaut QUE pendant
--   l'accueil (§3.5 point 6 : « toutes les autres attendent la fin de la cinématique ») ; après sa fin, toutes les
--   apparences sont ouvertes, même pendant le Réveil (LookOpen) ;
-- - le tout 1er cadeau du jour (20 €) attend la fin de l'accueil, ou la 2e session (§6) ;
-- - le niveau du joueur n'est affiché qu'après LevelShownSeconds de jeu (DEC-110 C).
--
-- API :
--   WelcomeRules.IsOver(input): boolean
--   WelcomeRules.LevelVisible(playSeconds, over): boolean
--   WelcomeRules.LookAllowed(targetId, welcoming, leaHired): boolean   -- welcoming = Réveil ET accueil pas fini
--   WelcomeRules.LookOpen(awakening, over, leaHired): boolean          -- plaques d'apparence ouvertes pendant le Réveil
--   WelcomeRules.FirstGiftAllowed(firstEver, over, sessionCount): boolean
--   WelcomeRules.HandServe(lastAt, now): (allowed, waitSeconds)
--   WelcomeRules.HandServeDecision(lastAt, now, held): ("Serve" | "Hold" | "Ignore", waitSeconds)
--   WelcomeRules.HandServeSlot(lastAt, now): number    -- créneau à retenir comme `lastAt` après un encaissement
--   WelcomeRules.OpeningSkiers : { number }   -- secondes de marche jusqu'au guichet des 4 clients de l'ouverture
--   WelcomeRules.PadSkiers : { [padId]: { number } }   -- client(s) envoyé(s) par l'achat d'une plaque pendant l'accueil
--   WelcomeRules.PadSkiersFor(padId, welcoming, alreadySent, newStart?): { number }?   -- ceux à envoyer maintenant (nil : aucun)
--   WelcomeRules.OpeningPad(newStart): string            -- plaque qui lance les skieurs de l'ouverture (OpenTBar ; Welcome1)
--   WelcomeRules.OpeningSkiersFor(newStart): { number }  -- leurs secondes de marche (nouveau début : Config/EconomyNewStart)
--   WelcomeRules.OpeningFresh(boughtAt, now, sessionStartedAt?): boolean
--   WelcomeRules.CarouselAllowed(welcomeOver): boolean   -- carrousel « Bienvenue dans ta station » (Play du 2026-12-10)
--   WelcomeRules.ShowBoostTile(available, welcomeOver): boolean  -- tuile de boost du HUD (réserve 0 cachée à l'accueil)

export type OverInput = {
	awakening: boolean, -- phase « Réveil » (PadRules.IsActive)
	playSeconds: number, -- temps de jeu cumulé (PlayerDataService.GetPlayTime)
	heritageSeenAt: number?, -- os.time() du « déjà vu » Heritage (nil : pas encore réparé)
	sessionStartedAt: number, -- os.time() du chargement de cette session
	acked: boolean, -- accusé « Heritage » reçu pendant cette session (fin de la cinématique)
	now: number, -- os.time()
}

export type HandServeDecision = "Serve" | "Hold" | "Ignore"

local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)

local WelcomeRules = {}

WelcomeRules.MaxPlaySeconds = 600 -- 10:00 de jeu : l'accueil finit au plus tard ici (§3.5 point 5)
WelcomeRules.AckGraceSeconds = 90 -- réparé sans accusé de la cinématique (21 s, passable) : fin quand même
WelcomeRules.LevelShownSeconds = 300 -- 5:00 (DEC-190 ; avant 3:30, DEC-110 C)
WelcomeRules.LookTarget = "Counter" -- seule apparence avant la fin de l'accueil (§3.5 point 6)
WelcomeRules.HandServeSeconds = 2.5 -- un client toutes les 2,5 s à la main (§3.5 point 3, DEC-110 B)
WelcomeRules.HandServeSlack = 0.2 -- tolérance réseau (un appui pile à 2,5 s côté client)
-- §3.5 point 2 : skieurs ÉQUIPÉS déjà en route ; ACCUEIL_10_MIN v1.4 (§14) : 4e client à 38 s (attente de 25 s avant
-- Welcome3 ramenée à 14 s ; Welcome2 passe à 17 € dans la Config, les deux vont ensemble).
WelcomeRules.OpeningSkiers = table.freeze({ 6, 14, 22, 38 })
-- ACCUEIL_10_MIN v1.4 (§14) : l'achat de Welcome3 PENDANT l'accueil envoie 1 client équipé à 8 s du guichet (hors du
-- motif « 1 sur 2 sans matériel »), une seule fois. Forme lue par tools/validation/economy_onboarding_sim.py : ne pas
-- la changer sans le simulateur.
WelcomeRules.PadSkiers = table.freeze({ Welcome3 = table.freeze({ 8 }) })
WelcomeRules.OpeningFreshSeconds = 60 -- la plaque OpenTBar achetée il y a moins d'une minute : c'est l'ouverture

-- Nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2) : `newStart` = Utilities/NewStartLayout.IsOn(), passé par le serveur.
-- Éteint : exactement les valeurs ci-dessus. Allumé : la navette (Welcome1) amène les skieurs de l'ouverture
-- (6, 14, 22, 36 s) et la réparation du café envoie un client (20 s), valeurs de Config/EconomyNewStart.
function WelcomeRules.OpeningPad(newStart: boolean): string
	return if newStart then "Welcome1" else "OpenTBar"
end

function WelcomeRules.OpeningSkiersFor(newStart: boolean): { number }
	return if newStart then EconomyNewStart.OpeningSkiers else WelcomeRules.OpeningSkiers
end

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
	-- DEC-190 : niveau, XP et skieurs/min seulement après 5 min de jeu (temps de jeu TOTAL : un joueur qui revient les
	-- voit tout de suite) ; la fin de l'accueil ne les montre plus plus tôt (`over` gardé pour les appelants).
	local _ = over
	return finite(playSeconds) and playSeconds >= WelcomeRules.LevelShownSeconds
end

-- `welcoming` : Réveil en cours ET accueil pas encore fini (QA m5). Sinon : toutes les apparences.
function WelcomeRules.LookAllowed(targetId: string, welcoming: boolean, leaHired: boolean): boolean
	return not welcoming or (leaHired and targetId == WelcomeRules.LookTarget)
end

-- Pendant le Réveil (avant le carnet, LookRules.IsOpen faux) : plaques d'apparence ouvertes dès Léa (le guichet seul,
-- LookAllowed) et, après la fin de l'accueil, toutes (QA m5).
function WelcomeRules.LookOpen(awakening: boolean, over: boolean, leaHired: boolean): boolean
	return awakening and (leaHired or over)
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

-- QA M1 (qa-accueil-2026-12-09) : décision d'un appui. Un appui est déjà GARDÉ (`held`) : celui-ci est ignoré (le
-- gardé prend le prochain créneau ; sinon un 2e appui dans la tolérance passait en plus du gardé : 2 clients en 0,15 s).
-- Sinon : servi tout de suite si la cadence le permet, gardé (servi après `wait` s, cadence revérifiée) sinon.
function WelcomeRules.HandServeDecision(lastAt: number?, now: number, held: boolean): (HandServeDecision, number)
	if held then
		return "Ignore", 0
	end
	local allowed, wait = WelcomeRules.HandServe(lastAt, now)
	if allowed then
		return "Serve", 0
	end
	return "Hold", wait
end

-- Créneau retenu après un encaissement : un appui accepté dans la tolérance (jusqu'à HandServeSlack s en avance) compte
-- pour le créneau prévu (lastAt + HandServeSeconds), pas pour l'instant de l'appui ; la tolérance ne s'accumule donc
-- jamais (au plus 1 client par HandServeSeconds en moyenne ; écart minimal HandServeSeconds - HandServeSlack).
function WelcomeRules.HandServeSlot(lastAt: number?, now: number): number
	if lastAt == nil or not finite(lastAt) then
		return now
	end
	return math.max(now, lastAt + WelcomeRules.HandServeSeconds)
end

-- `sessionStartedAt` (QA m2, facultatif) : la plaque doit avoir été achetée PENDANT cette session ; sinon un retour
-- rapide (moins de OpeningFreshSeconds après l'achat) rejouait les 3 skieurs à chaque reconnexion.
function WelcomeRules.OpeningFresh(boughtAt: number?, now: number, sessionStartedAt: number?): boolean
	return boughtAt ~= nil
		and finite(boughtAt)
		and now >= boughtAt
		and now - boughtAt <= WelcomeRules.OpeningFreshSeconds
		and (sessionStartedAt == nil or (finite(sessionStartedAt) and boughtAt >= sessionStartedAt))
end

-- ACCUEIL_10_MIN v1.4 (§14) : clients envoyés par l'achat de la plaque `padId`. `welcoming` = Réveil en cours ET accueil
-- pas fini ; `alreadySent` = déjà envoyés pour cette plaque (garde du serveur). nil : aucun client (autre plaque,
-- accueil fini, déjà envoyés). Appelé seulement à l'achat validé par le serveur : jamais au chargement d'une sauvegarde.
function WelcomeRules.PadSkiersFor(
	padId: unknown,
	welcoming: boolean,
	alreadySent: boolean,
	newStart: boolean?
): { number }?
	if typeof(padId) ~= "string" or welcoming ~= true or alreadySent ~= false then
		return nil
	end
	-- Table à clés connues (Welcome3) lue par une clé quelconque : vue « par identifiant » (nil = plaque sans client).
	local byPad = (if newStart == true then EconomyNewStart.PadSkiers else WelcomeRules.PadSkiers) :: any
	return byPad[padId] :: { number }?
end

-- Play du 2026-12-10 (partie neuve) : le carrousel de prise en main parle d'améliorer un bâtiment, de pastilles, de
-- l'arbre : hors sujet avant toute construction (DEC-110). Il attend la fin de l'accueil (attribut WelcomeOver posé
-- par WelcomeService ; absent = accueil en cours ou pas encore lu).
function WelcomeRules.CarouselAllowed(welcomeOver: unknown): boolean
	return welcomeOver == true
end

-- Même Play : « Vitesse ×2 » à réserve 0 et « Jour 2 » dès la 1re minute. Pendant l'accueil, une tuile de boost ne
-- se montre que si le boost est utilisable (réserve > 0 ou effet en cours) ; après, toujours (avec « quand il revient »).
function WelcomeRules.ShowBoostTile(available: boolean, welcomeOver: unknown): boolean
	return available == true or welcomeOver == true
end

return table.freeze(WelcomeRules)
