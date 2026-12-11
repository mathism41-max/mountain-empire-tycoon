--!strict
-- SpeedGuardRules : décisions PURES du contrôle serveur de la vitesse réelle du personnage (excès cumulé, montée, saut non annoncé, rattrapage après un gel réseau, expulsion, exemptions des balades connues du serveur). Propriétaire : lead-luau-developer.
--
-- SEC-01 (audit anti-triche du 2026-12-11, docs/reports/security-remotes-fable-2026-12-11.md). MovementService mesure la
-- racine du personnage toutes les Config/Movement.SpeedCheck.WindowSeconds et applique le verdict :
-- - "Ok" : dans la marge. La marge NON utilisée est gardée (au plus CarrySeconds de déplacement permis) : après un gel
--   du réseau, le rattrapage d'un client honnête tient dans cette réserve. La vitesse MOYENNE reste bornée.
-- - "Over" : excès (à plat au-delà de la marge + réserve, ou montée au-delà de ClimbFactor × la vitesse permise + un
--   saut). Durée comptée dans un budget CUMULÉ sur BudgetWindowSeconds (remplace « Strikes fenêtres de suite »).
-- - "Pull" : budget épuisé (OverBudgetSeconds) -> retour forcé à la dernière position correcte.
-- - "Jump" : saut de plus de TeleportStuds au-delà de toute marge, que le serveur n'a pas annoncé -> retour forcé si
--   PullOnJump (sinon : base reprise, comme avant SEC-01).
-- - "Settle" : excès ou saut pendant PullSettleSeconds après un retour forcé (le client n'a pas encore reçu sa position)
--   -> recalage à la même position, SANS compter un nouveau retour.
-- Chaque retour forcé ("Pull", "Jump" ramené) passe par AfterPull : KickAfterPulls retours en KickWindowSeconds -> expulsion.
-- SEC-A4 (QA du lot 161f876) : après un retour forcé d'une balade (télésiège : décroché), le 1er retour du contrôle dans
-- ReturnPardonSeconds passe par Pardon au lieu d'AfterPull (ramené et recalé, NON compté) : le saut d'un client qui
-- reprend après un gel n'est pas compté une 2e fois.
-- QA du lot 8a37d72 (S3-2) : pardon seulement pour un verdict "Jump", au plus ReturnPardonMax par KickWindowSeconds
-- (TakePardon).
-- QA du lot 8a37d72 (S2-1) : pendant un délai (téléportation du serveur, apparition, fin de balade), la base n'est plus
-- reprise du client. À la fin du délai, UNE mesure part du point posé par le serveur (WithinGrace : vitesse permise ×
-- durée + SlackStuds, montée + un saut) ; au-delà, le joueur est ramené à ce point SANS être compté.
-- Exemptions (IsExempt) : balades connues du SERVEUR seulement (télésiège, dameuse, motoneige : SetRideExempt), délai
-- après une téléportation du serveur (NoteTeleport) et après l'apparition. Humanoid.Sit et PlatformStand, posés par le
-- client, n'exemptent plus.
--
-- Aucun service, aucune horloge : `now` (os.clock) est passé par l'appelant. Les fonctions ne modifient pas la table
-- reçue (copie rendue).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Movement = require(ReplicatedStorage.Shared.Config.Movement)

local SpeedGuardRules = {}

local CHECK = Movement.SpeedCheck
local EPSILON = 1e-9
local REASON_MAX = 32

type Config = Movement.SpeedCheckConfig

export type OverEntry = { at: number, seconds: number }

export type Guard = {
	reserve: number, -- studs de marge à plat non utilisée (rattrapage après un gel réseau)
	climbReserve: number, -- studs de marge de montée non utilisée (saut, rattrapage), au plus un saut + ClimbCarrySeconds
	over: { OverEntry }, -- fenêtres en excès encore dans la fenêtre du budget
	pulls: { number }, -- instants des retours forcés (fenêtre de l'expulsion)
	settleUntil: number, -- jusqu'à cet instant, un excès est un recalage (pas un nouveau retour)
}

export type Sample = {
	horizontal: number, -- studs à plat depuis la mesure précédente
	rise: number, -- studs de montée depuis la mesure précédente (négatif = descente, jamais limitée)
	seconds: number, -- durée de la fenêtre
	allowedSpeed: number, -- plus haute WalkSpeed écrite par le serveur pendant la fenêtre
	now: number,
}

export type Verdict = "Ok" | "Over" | "Pull" | "Jump" | "Settle"

-- Mesure de fin de délai (S2-1) : déplacement depuis le point posé par le serveur.
export type GraceSample = {
	horizontal: number, -- studs à plat depuis le point posé par le serveur
	rise: number, -- studs de montée depuis ce point (négatif = descente, jamais limitée)
	seconds: number, -- durée depuis la pose
	allowedSpeed: number, -- plus haute WalkSpeed écrite par le serveur depuis la pose
}

-- Point de descente d'une balade connu du serveur (télésiège : cible assise à l'arrivée), posé `age` s plus tôt.
export type Landing = { position: Vector3, age: number }

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function SpeedGuardRules.New(): Guard
	return { reserve = 0, climbReserve = 0, over = {}, pulls = {}, settleUntil = -math.huge }
end

local function copy(guard: Guard): Guard
	return {
		reserve = guard.reserve,
		climbReserve = guard.climbReserve,
		over = table.clone(guard.over),
		pulls = table.clone(guard.pulls),
		settleUntil = guard.settleUntil,
	}
end

-- Fenêtres en excès encore dans la fenêtre du budget (les plus anciennes sont retirées).
local function prune(over: { OverEntry }, now: number, span: number): { OverEntry }
	local kept: { OverEntry } = {}
	for _, entry in over do
		if now - entry.at < span then
			table.insert(kept, entry)
		end
	end
	return kept
end

local function overSeconds(over: { OverEntry }): number
	local total = 0
	for _, entry in over do
		total += entry.seconds
	end
	return total
end

-- Marges d'une fenêtre (studs), sans les réserves : à plat et en montée.
function SpeedGuardRules.Allowances(allowedSpeed: number, seconds: number, config: Config?): (number, number)
	local c = config or CHECK
	local speed = if finite(allowedSpeed) then math.max(allowedSpeed, 0) else 0
	local rate = speed * c.Tolerance
	local flat = rate * seconds + c.SlackStuds
	local climb = rate * c.ClimbFactor * seconds + c.SlackStuds
	return flat, climb
end

-- Plafonds des réserves (studs) : à plat CarrySeconds de déplacement permis ; en montée un saut + ClimbCarrySeconds.
function SpeedGuardRules.ReserveCaps(allowedSpeed: number, config: Config?): (number, number)
	local c = config or CHECK
	local speed = if finite(allowedSpeed) then math.max(allowedSpeed, 0) else 0
	local rate = speed * c.Tolerance
	return rate * c.CarrySeconds, c.JumpRiseStuds + rate * c.ClimbFactor * c.ClimbCarrySeconds
end

-- Une mesure : verdict et nouvel état (la table reçue n'est pas modifiée).
function SpeedGuardRules.Step(guard: Guard, sample: Sample, config: Config?): (Verdict, Guard)
	local c = config or CHECK
	local seconds, horizontal, now = sample.seconds, sample.horizontal, sample.now
	if not finite(seconds) or seconds <= 0 or not finite(horizontal) or not finite(now) then
		return "Ok", guard -- mesure absurde : ignorée
	end
	horizontal = math.max(horizontal, 0)
	local rise = if finite(sample.rise) then math.max(sample.rise, 0) else 0
	local speed = if finite(sample.allowedSpeed) then math.max(sample.allowedSpeed, 0) else 0
	local flat, climb = SpeedGuardRules.Allowances(speed, seconds, c)
	local flatCap, climbCap = SpeedGuardRules.ReserveCaps(speed, c)
	local available = flat + math.max(guard.reserve, 0)
	local climbAvailable = climb + math.max(guard.climbReserve, 0)
	local flatOver = horizontal > available
	local climbOver = c.MeasureClimb and rise > climbAvailable
	local nextGuard = copy(guard)
	nextGuard.over = prune(guard.over, now, c.BudgetWindowSeconds)
	-- Réserves : marge non utilisée gardée (bornée) ; vidée dans la direction en excès.
	nextGuard.reserve = if flatOver then 0 else math.clamp(available - horizontal, 0, flatCap)
	nextGuard.climbReserve = if climbOver then 0 else math.clamp(climbAvailable - rise, 0, climbCap)

	if not flatOver and not climbOver then
		return "Ok", nextGuard
	end
	if now < guard.settleUntil then
		return "Settle", nextGuard -- le client n'a pas encore reçu le retour forcé : recalage, rien de compté
	end
	local jump = (flatOver and horizontal > c.TeleportStuds) or (climbOver and rise > c.TeleportStuds)
	if jump then
		nextGuard.over = {}
		return "Jump", nextGuard
	end
	table.insert(nextGuard.over, { at = now, seconds = seconds })
	if overSeconds(nextGuard.over) >= c.OverBudgetSeconds - EPSILON then
		nextGuard.over = {}
		return "Pull", nextGuard
	end
	return "Over", nextGuard
end

-- Le verdict ramène-t-il le personnage ? ("Jump" seulement si PullOnJump ; "Settle" = recalage sans compter.)
function SpeedGuardRules.PullsBack(verdict: Verdict, config: Config?): boolean
	local c = config or CHECK
	return verdict == "Pull" or verdict == "Settle" or (verdict == "Jump" and c.PullOnJump)
end

-- Après un retour forcé (pas un recalage) : instant noté, recalages permis pendant PullSettleSeconds. Renvoie (expulser ?,
-- nouvel état). KickAfterPulls retours en moins de KickWindowSeconds -> expulsion (si KickEnabled).
function SpeedGuardRules.AfterPull(guard: Guard, now: number, config: Config?): (boolean, Guard)
	local c = config or CHECK
	local nextGuard = copy(guard)
	local kept: { number } = {}
	for _, at in guard.pulls do
		if now - at < c.KickWindowSeconds then
			table.insert(kept, at)
		end
	end
	table.insert(kept, now)
	nextGuard.pulls = kept
	nextGuard.over = {}
	nextGuard.reserve = 0
	nextGuard.climbReserve = 0
	nextGuard.settleUntil = now + c.PullSettleSeconds
	return c.KickEnabled and #kept >= c.KickAfterPulls, nextGuard
end

-- SEC-A4 : fin du pardon ouvert par un retour forcé d'une balade à `now`.
function SpeedGuardRules.PardonUntil(now: number, config: Config?): number
	return now + (config or CHECK).ReturnPardonSeconds
end

-- SEC-A4 : un pardon est-il ouvert ? (`pardonUntil` nil ou non fini : non.)
function SpeedGuardRules.IsPardoned(pardonUntil: number?, now: number): boolean
	return pardonUntil ~= nil and finite(pardonUntil) and finite(now) and now < pardonUntil
end

-- SEC-A4 : retour pardonné. Mêmes effets qu'AfterPull (excès oubliés, réserves vidées, recalage pendant
-- PullSettleSeconds), mais AUCUN retour noté : l'expulsion n'avance pas. Ne modifie pas la table reçue.
function SpeedGuardRules.Pardon(guard: Guard, now: number, config: Config?): Guard
	local c = config or CHECK
	local nextGuard = copy(guard)
	nextGuard.over = {}
	nextGuard.reserve = 0
	nextGuard.climbReserve = 0
	nextGuard.settleUntil = now + c.PullSettleSeconds
	return nextGuard
end

-- S3-2 (QA du lot 8a37d72) : ce retour forcé est-il pardonné ? Seulement un verdict "Jump" (le saut d'un client qui
-- reprend après un gel), pendant un pardon ouvert, et au plus ReturnPardonMax pardons sur les KickWindowSeconds
-- dernières secondes. Renvoie (pardonné ?, pardons gardés dans la fenêtre, `now` ajouté si pardonné). Ne modifie pas la
-- table reçue.
function SpeedGuardRules.TakePardon(
	verdict: Verdict,
	pardonUntil: number?,
	pardons: { number }?,
	now: number,
	config: Config?
): (boolean, { number })
	local c = config or CHECK
	local kept: { number } = {}
	if finite(now) then
		for _, at in pardons or {} do
			if finite(at) and now - at < c.KickWindowSeconds then
				table.insert(kept, at)
			end
		end
	end
	if verdict ~= "Jump" or not SpeedGuardRules.IsPardoned(pardonUntil, now) or #kept >= c.ReturnPardonMax then
		return false, kept
	end
	table.insert(kept, now)
	return true, kept
end

-- S2-1 (QA du lot 8a37d72) : mesure de fin de délai. Vrai si le déplacement depuis le point posé par le serveur tient
-- dans la marge : à plat, vitesse permise × Tolerance × durée + SlackStuds ; en montée, la même marge × ClimbFactor +
-- un saut (JumpRiseStuds). Aucune réserve (le serveur sait où il a posé le joueur). Mesure absurde (non finie) : faux.
function SpeedGuardRules.WithinGrace(sample: GraceSample, config: Config?): boolean
	local c = config or CHECK
	local horizontal, seconds = sample.horizontal, sample.seconds
	if not finite(horizontal) or not finite(seconds) or not finite(sample.rise) then
		return false
	end
	local flat, climb = SpeedGuardRules.Allowances(sample.allowedSpeed, math.max(seconds, 0), c)
	if horizontal > flat then
		return false
	end
	return not c.MeasureClimb or sample.rise <= climb + c.JumpRiseStuds
end

-- Motif d'exemption valide (SetRideExempt) : texte court non vide.
function SpeedGuardRules.IsValidReason(reason: unknown): boolean
	return typeof(reason) == "string" and #reason >= 1 and #reason <= REASON_MAX
end

-- Fin d'exemption d'une balade (instant jusqu'auquel elle reste exemptée) : maintenant + RideGraceSeconds.
function SpeedGuardRules.RideReleasedUntil(now: number, config: Config?): number
	return now + (config or CHECK).RideGraceSeconds
end

-- Exempté maintenant ? `rides` : motif -> instant de fin (math.huge pendant la balade) ; `graceUntil` : fin du délai
-- après une téléportation du serveur ou l'apparition.
function SpeedGuardRules.IsExempt(rides: { [string]: number }?, graceUntil: number?, now: number): boolean
	if graceUntil ~= nil and now < graceUntil then
		return true
	end
	if rides ~= nil then
		for _, untilAt in rides do
			if now < untilAt then
				return true
			end
		end
	end
	return false
end

-- Motifs encore actifs ou dans leur délai (les autres sont retirés) ; nil si plus aucun.
function SpeedGuardRules.PruneRides(rides: { [string]: number }?, now: number): { [string]: number }?
	if rides == nil then
		return nil
	end
	local kept: { [string]: number } = {}
	local any = false
	for reason, untilAt in rides do
		if now < untilAt then
			kept[reason] = untilAt
			any = true
		end
	end
	return if any then kept else nil
end

return table.freeze(SpeedGuardRules)
