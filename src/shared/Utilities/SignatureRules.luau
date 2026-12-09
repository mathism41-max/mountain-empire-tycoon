--!strict
-- SignatureRules : règles PURES des gestes des signatures B du lot 1 de l'arbre v2 (DEC-074, DEC-080) : levier de l'Heure de pointe (REM_SB, Marcel), cloche du car d'Émile (ACC_SB), facteur de la nocturne (PIS_SB), attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance, horloge INJECTÉE (`now` = os.time() du serveur) : testé par tests/unit/ArbreV2.spec.
-- Appliqué par Services/SignatureService (autorité serveur, Remote SignatureUse). Référence :
-- docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3 bis ; réglages : Config/EconomyProgression.Tree.SignatureRules.
-- États en MÉMOIRE de session (jamais sauvegardés, comme le Coup de feu : ARBRE §2.3 bis « Les recharges ne sont pas
-- sauvegardées »). AUCUNE règle ne verse d'argent ni d'XP (D11) ; la Fête reste ×2.
--
-- Levier (Heure de pointe) : tiré -> `DurationSeconds` (60 s) de +`Bonus` (+20 %) sur TOUTES les remontées, puis
--   `RestSeconds` (240 s) de repos comptés depuis la FIN. Refus : "Busy" (en cours : jamais deux Heures de pointe en même
--   temps), "NotReady" (repos). Marcel le tire (`AutoDurationSeconds`, 40 s) si une file DÉPASSE `AutoQueue` (12)
--   pendant `AutoAfterSeconds` (30 s) d'affilée ALORS QUE le levier est disponible.
-- Cloche (car d'Émile) : sonnée -> le car arrive `DelaySeconds` (15 s) plus tard avec `Skiers` (30) skieurs REGROUPÉS
--   (VisitorRules.AddGroup : pris sur les arrivées suivantes) ; recharge `CooldownSeconds` (480 s) depuis la pression.
--   Refus : "Unavailable" (station fermée), "Busy" (un car déjà en route), "NotReady" (recharge, ou arrivées du car
--   précédent pas encore toutes « rendues » : au plus un car d'avance, critère « ± 1 car »), "Full" (cloche prête mais
--   la file des groupes ne peut pas recevoir le car : QA m9).
-- Arrivée sur un autre serveur (QA M4, 2026-12-09) : ArrivalGuard suppose, au pire, cloche et levier utilisés au départ.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type SignatureRulesConfig = Refonte.SignatureRulesConfig
type LeverState = Refonte.LeverState
type BellState = Refonte.BellState

local SignatureRules = {}

local function cfg(config: SignatureRulesConfig?): SignatureRulesConfig
	return config or EconomyProgression.Tree.SignatureRules
end

local function validNow(now: unknown): boolean
	return typeof(now) == "number" and now == now and now >= 0 and now < math.huge
end

-- ===== Levier de l'Heure de pointe (REM_SB) =====

function SignatureRules.NewLever(): LeverState
	return { endsAt = 0, readyAt = 0, by = "" }
end

function SignatureRules.LeverActive(state: LeverState?, now: number): boolean
	return state ~= nil and state.endsAt > now
end

-- Tirer le levier : (accepté, refus, nouvel état). `by` : "Player" (60 s) ou "Marcel" (40 s). L'état d'entrée n'est
-- pas modifié.
function SignatureRules.PullLever(
	state: LeverState?,
	now: number,
	by: "Player" | "Marcel",
	config: SignatureRulesConfig?
): (boolean, string?, LeverState?)
	if not validNow(now) then
		return false, "Invalid", nil
	end
	local rush = cfg(config).RushHour
	if SignatureRules.LeverActive(state, now) then
		return false, "Busy", nil
	end
	if state ~= nil and state.readyAt > now then
		return false, "NotReady", nil
	end
	local duration = if by == "Marcel" then rush.AutoDurationSeconds else rush.DurationSeconds
	local endsAt = now + duration
	return true, nil, { endsAt = endsAt, readyAt = endsAt + rush.RestSeconds, by = by }
end

-- Bonus de capacité de TOUTES les remontées à l'instant `now` (0 hors Heure de pointe), toujours <= +20 % (Config).
function SignatureRules.LeverBonus(state: LeverState?, now: number, config: SignatureRulesConfig?): number
	if not SignatureRules.LeverActive(state, now) then
		return 0
	end
	return math.clamp(cfg(config).RushHour.Bonus, 0, 0.20)
end

-- Suivi de la file pour Marcel : renvoie le nouvel instant « file > AutoQueue depuis » (nil = file normale, ou levier
-- indisponible : le joueur a toujours ses 30 s une fois le levier prêt).
function SignatureRules.TrackQueue(
	overSince: number?,
	state: LeverState?,
	maxQueue: number,
	now: number,
	config: SignatureRulesConfig?
): number?
	local rush = cfg(config).RushHour
	local ready = not SignatureRules.LeverActive(state, now) and (state == nil or state.readyAt <= now)
	if not ready or maxQueue ~= maxQueue or maxQueue <= rush.AutoQueue then
		return nil
	end
	return overSince or now
end

-- Marcel doit-il tirer le levier maintenant ?
function SignatureRules.MarcelShouldPull(
	state: LeverState?,
	overSince: number?,
	now: number,
	config: SignatureRulesConfig?
): boolean
	if overSince == nil or not validNow(now) then
		return false
	end
	local ready = not SignatureRules.LeverActive(state, now) and (state == nil or state.readyAt <= now)
	return ready and now - overSince >= cfg(config).RushHour.AutoAfterSeconds
end

-- Attributs : fin de l'Heure de pointe (0 = aucune), instant où le levier se retire (0 = prêt), qui l'a tiré.
function SignatureRules.LeverEndsAtAttribute(state: LeverState?, now: number): number
	return if SignatureRules.LeverActive(state, now) then (state :: LeverState).endsAt else 0
end

function SignatureRules.LeverReadyAtAttribute(state: LeverState?, now: number): number
	return if state ~= nil and state.readyAt > now then state.readyAt else 0
end

-- ===== Cloche du car d'Émile (ACC_SB) =====

function SignatureRules.NewBell(): BellState
	return { readyAt = 0, arrivesAt = 0 }
end

-- Sonner la cloche : (accepté, refus, nouvel état). `open` : station ouverte ; `debt` : skieurs du car précédent pas
-- encore « rendus » par les arrivées suivantes (VisitorRules, state.arrivalDebt).
-- QA m9 (2026-12-09) : `room` = places libres dans la file des groupes (VisitorRules.GroupRoom ; nil = sans limite).
-- Testée EN DERNIER, seulement si la cloche est prête : refus distinct "Full" (aucune recharge consommée), jamais
-- confondu avec "Busy" (car en route) ni "NotReady" (recharge).
function SignatureRules.RingBell(
	state: BellState?,
	now: number,
	open: boolean,
	debt: number,
	config: SignatureRulesConfig?,
	room: number?
): (boolean, string?, BellState?)
	if not validNow(now) then
		return false, "Invalid", nil
	end
	if not open then
		return false, "Unavailable", nil
	end
	if state ~= nil and state.arrivesAt > now then
		return false, "Busy", nil
	end
	if (state ~= nil and state.readyAt > now) or (debt == debt and debt > 0) then
		return false, "NotReady", nil
	end
	local bus = cfg(config).EmileBus
	if room ~= nil and not (room >= bus.Skiers) then
		return false, "Full", nil -- NaN compris : jamais de car qui ne tiendrait pas dans la file
	end
	return true, nil, { readyAt = now + bus.CooldownSeconds, arrivesAt = now + bus.DelaySeconds }
end

-- Le car en route arrive-t-il (instant dépassé) ? Renvoie (skieurs à livrer, nouvel état) ; (0, état) sinon. Le car
-- déjà en route arrive même après une réattribution des ❄ (ARBRE §2.3 bis) : l'appelant ne vérifie pas la compétence.
-- QA m4 (2026-12-09) : `room` = places libres dans la file des groupes (VisitorRules.GroupRoom) ; s'il en manque, le car
-- attend une seconde de plus (état inchangé) : la recharge n'est jamais consommée pour un car perdu.
function SignatureRules.BellArrival(
	state: BellState?,
	now: number,
	config: SignatureRulesConfig?,
	room: number?
): (number, BellState?)
	if state == nil or state.arrivesAt <= 0 or state.arrivesAt > now then
		return 0, state
	end
	local skiers = cfg(config).EmileBus.Skiers
	if room ~= nil and not (room >= skiers) then
		return 0, state
	end
	return skiers, { readyAt = state.readyAt, arrivesAt = 0 }
end

-- Skieurs du car d'Émile (Config) : refus « Full » de la cloche quand la file des groupes ne peut pas les recevoir.
function SignatureRules.BusSkiers(config: SignatureRulesConfig?): number
	return cfg(config).EmileBus.Skiers
end

-- ===== Compétence rendue, départ et retour (relecture QA du 2026-12-09) =====

-- QA m1 : compétence REM_SB rendue : l'Heure de pointe en cours s'arrête, mais le repos reste (racheter la branche ne
-- relance pas le levier avant son readyAt). Nouvel état (l'entrée n'est pas modifiée).
function SignatureRules.StopLever(state: LeverState?, now: number): LeverState
	if state == nil then
		return SignatureRules.NewLever()
	end
	return { endsAt = math.min(state.endsAt, now), readyAt = state.readyAt, by = state.by }
end

-- QA M1 : instant (os.time) jusqu'auquel l'état d'un joueur parti est gardé en mémoire du serveur : fin du repos du
-- levier, de la recharge de la cloche, arrivée d'un car en route, et au moins `keepSeconds` après le départ (skieurs
-- du car à reprendre). Rien n'est sauvegardé (DEC-065).
function SignatureRules.CarryUntil(lever: LeverState, bell: BellState, leftAt: number, keepSeconds: number): number
	local keep = if keepSeconds == keepSeconds and keepSeconds > 0 then keepSeconds else 0
	return math.max(lever.readyAt, lever.endsAt, bell.readyAt, bell.arrivesAt, leftAt + keep)
end

-- QA M4 (décision du Studio Director, 2026-12-09, correctif (a), RIEN de plus sauvegardé) : arrivée d'un joueur SANS
-- état gardé en mémoire de CE serveur (« Jouer seul » / « Retour public », ou retour sur un autre serveur). `departedAt`
-- = `away.departedAt` LU AU CHARGEMENT du profil (dernier instant de présence sur l'ancien serveur, horloge serveur ;
-- 0 = inconnu). S'il date de moins de `EmileBus.CooldownSeconds` (480 s), on suppose le pire : cloche sonnée et levier
-- tiré à cet instant. Cloche prête au plus tôt à departedAt + CooldownSeconds ; levier à departedAt + DurationSeconds +
-- RestSeconds (300 s). Ne fait qu'AVANCER les recharges (max avec l'état reçu) ; aucune Heure de pointe ni aucun car
-- n'est créé. Un `departedAt` dans le futur (horloges de deux serveurs) compte comme « maintenant ». Nouveaux états.
function SignatureRules.ArrivalGuard(
	lever: LeverState,
	bell: BellState,
	departedAt: number?,
	now: number,
	config: SignatureRulesConfig?
): (LeverState, BellState)
	local leverOut: LeverState = { endsAt = lever.endsAt, readyAt = lever.readyAt, by = lever.by }
	local bellOut: BellState = { readyAt = bell.readyAt, arrivesAt = bell.arrivesAt }
	if not validNow(now) or not validNow(departedAt) or (departedAt :: number) <= 0 then
		return leverOut, bellOut
	end
	local c = cfg(config)
	local at = math.min(departedAt :: number, now)
	if now - at >= c.EmileBus.CooldownSeconds then
		return leverOut, bellOut
	end
	local bellReady = at + c.EmileBus.CooldownSeconds
	local leverReady = at + c.RushHour.DurationSeconds + c.RushHour.RestSeconds
	if bellReady > now then
		bellOut.readyAt = math.max(bellOut.readyAt, bellReady)
	end
	if leverReady > now then
		leverOut.readyAt = math.max(leverOut.readyAt, leverReady)
	end
	return leverOut, bellOut
end

-- QA m13 (décision du Studio Director, 2026-12-09) : quand ArrivalGuard s'applique (départ de moins de
-- `EmileBus.CooldownSeconds`), le car supposé sonné au départ a peut-être déjà amené ses `Skiers` skieurs sur l'ancien
-- serveur, dont la dette est perdue : dette de PIRE CAS = taille du car (reprise sur les arrivées suivantes,
-- VisitorRules.SetArrivalDebt), 0 sinon. Mêmes entrées défensives qu'ArrivalGuard.
function SignatureRules.ArrivalGuardDebt(departedAt: number?, now: number, config: SignatureRulesConfig?): number
	if not validNow(now) or not validNow(departedAt) or (departedAt :: number) <= 0 then
		return 0
	end
	local c = cfg(config)
	local at = math.min(departedAt :: number, now)
	return if now - at < c.EmileBus.CooldownSeconds then c.EmileBus.Skiers else 0
end

-- Revue QA éclairage / arbre lot 2 du 2026-12-09 (m10) : la dette de pire cas ne dépend plus de la cloche possédée AU
-- CHARGEMENT (contournable : « Rendre mes ❄ » sur l'ancien serveur, changement de serveur, rachat de la cloche). Elle
-- reste EN ATTENTE jusqu'à `departedAt + CooldownSeconds` (`untilAt`) et se pose dès que le joueur a la cloche dans
-- cette fenêtre (à l'arrivée ou plus tard), une seule fois. nil : aucune dette (garde non applicable).
export type GuardDebt = { amount: number, untilAt: number }

function SignatureRules.GuardDebtWindow(departedAt: number?, now: number, config: SignatureRulesConfig?): GuardDebt?
	local amount = SignatureRules.ArrivalGuardDebt(departedAt, now, config)
	if amount <= 0 then
		return nil
	end
	local at = math.min(departedAt :: number, now)
	return { amount = amount, untilAt = at + cfg(config).EmileBus.CooldownSeconds }
end

-- Dette à poser maintenant (0 sinon) et attente restante (nil : réglée ou expirée). `hasBell` : le joueur a la règle
-- EmileBus à cet instant (lu par l'appelant, serveur). Expirée à `untilAt` (le car supposé sonné au départ est
-- rechargé : plus rien à reprendre). Horloge invalide : rien ne change.
function SignatureRules.ResolveGuardDebt(pending: GuardDebt?, hasBell: boolean, now: number): (number, GuardDebt?)
	if pending == nil then
		return 0, nil
	end
	if not validNow(now) then
		return 0, pending
	end
	if now >= pending.untilAt then
		return 0, nil
	end
	if hasBell then
		local amount = pending.amount
		return if amount == amount and amount > 0 then amount else 0, nil
	end
	return 0, pending
end

-- QA m12 : état gardé en mémoire de CE serveur (départ à `leftAt`) repris au retour. Il est EXACT si le joueur n'a joué
-- nulle part entre-temps : le dernier instant de présence lu au chargement (`departedAt`, sauvegardé par le serveur
-- quitté en dernier) ne dépasse pas `leftAt` de plus de 2 s (OfflineService s'arrête au départ). Sinon (« Jouer seul »
-- puis retour sur ce serveur), ArrivalGuard s'applique AUSSI à l'état repris. Entrées absentes ou invalides : exact
-- (ArrivalGuard les ignorerait de toute façon).
SignatureRules.CarriedSlackSeconds = 2

function SignatureRules.CarriedStateExact(leftAt: number, departedAt: number?): boolean
	if not validNow(leftAt) or not validNow(departedAt) or (departedAt :: number) <= 0 then
		return true
	end
	return (departedAt :: number) <= leftAt + SignatureRules.CarriedSlackSeconds
end

function SignatureRules.BellReadyAtAttribute(state: BellState?, now: number): number
	return if state ~= nil and state.readyAt > now then state.readyAt else 0
end

function SignatureRules.BellArrivesAtAttribute(state: BellState?, now: number): number
	return if state ~= nil and state.arrivesAt > now then state.arrivesAt else 0
end

-- ===== Station fermée : la recharge attend (ARBRE §2.3 bis, « rien n'est perdu ») =====

-- Décale de `seconds` les instants encore à venir (fin, repos) : appelé chaque seconde de station fermée. Nouvel état.
function SignatureRules.HoldLever(state: LeverState?, now: number, seconds: number): LeverState?
	if state == nil or seconds ~= seconds or seconds <= 0 or seconds == math.huge then
		return state
	end
	return {
		endsAt = if state.endsAt > now then state.endsAt + seconds else state.endsAt,
		readyAt = if state.readyAt > now then state.readyAt + seconds else state.readyAt,
		by = state.by,
	}
end

function SignatureRules.HoldBell(state: BellState?, now: number, seconds: number): BellState?
	if state == nil or seconds ~= seconds or seconds <= 0 or seconds == math.huge then
		return state
	end
	return {
		readyAt = if state.readyAt > now then state.readyAt + seconds else state.readyAt,
		arrivesAt = if state.arrivesAt > now then state.arrivesAt + seconds else state.arrivesAt,
	}
end

-- ===== Nocturne (PIS_SB) =====

-- Facteur des arrivées : 1 + NightArrivals la nuit avec la compétence, 1 sinon (le jour : aucun changement).
function SignatureRules.NightArrivalFactor(owned: boolean, isNight: boolean, config: SignatureRulesConfig?): number
	if owned and isNight then
		return 1 + math.clamp(cfg(config).NightSkiing.NightArrivals, 0, 0.20)
	end
	return 1
end

return table.freeze(SignatureRules)
