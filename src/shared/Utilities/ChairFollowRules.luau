--!strict
-- ChairFollowRules : suivi du siège du télésiège par un joueur exempté du contrôle de vitesse (SEC-A, QA du 2026-12-11) : cible de la racine assise, écart toléré à la latence, verdict une fois par seconde. Propriétaire : lead-luau-developer.
-- Module PUR (Vector3 / CFrame, Config, ChairCycle ; aucun service ni Instance) : partagé par le serveur
-- (ChairRideService vérifie que la racine suit son siège) et le client (ChairRideController vise la même cible).
-- Testé par tests/unit/ChairFollow.spec.
--
-- Pourquoi (docs/reports/qa-sauvegarde-sec01-2026-12-11.md, SEC-A) : ChairRide(true) près d'un départ exempte le joueur
-- du contrôle de vitesse (MovementService.SetRideExempt "ChairRide") pendant toute la montée. Sans ce suivi, un tricheur
-- embarquait puis filait où il voulait jusqu'à l'arrivée.
--
-- Règles (réglages Config/ChairLift.Follow*) :
-- - Cible = RootTarget(loop, boardAt, place, t) : siège à ChairCycle.RideDistance(boardAt, t) (avant le passage : la
--   place en gare ; après le débarquement : la place en gare amont), place SeatPlaces[place], racine RootAboveSeat
--   au-dessus. C'est exactement la cible de l'AlignPosition du client.
-- - Écart = le plus petit écart entre la position vue par le serveur et les cibles des FollowLagSeconds précédentes
--   (pas FollowLagStep) : la position d'un client honnête arrive en retard, l'écart ne grandit pas avec la latence.
-- - Contrôle de FollowStartSeconds après l'attribution (positions en route, marche jusqu'à la place) jusqu'à l'arrivée
--   (après : descente du siège, sortie de la gare ; l'attribution est retirée RideGrace s plus tard).
-- - Écart au-delà de FollowReach : un raté ; FollowMisses ratés parmi les FollowWindow derniers contrôles -> "Off" (le
--   service retire l'attribution et l'exemption, et ramène le joueur). QA du lot 8a37d72 (S2-2) : fenêtre glissante au
--   lieu de « de suite » : un écart correct n'efface plus un raté récent, et des absences de moins d'une seconde
--   espacées d'une seconde (aller-retour éclair) sont décrochées. Absence possible sans décrochage : 1 contrôle sur
--   FollowWindow (~20 %) au lieu de ~50 %.
--
-- API :
--   ChairFollowRules.RootTarget(loop, boardAt, place, t): CFrame
--   ChairFollowRules.Gap(loop, ride, position, t, settings?): number         -- math.huge si la position n'est pas finie
--   ChairFollowRules.Step(recent, ride, gap, t, settings?): (Verdict, { boolean }) -- verdict, derniers contrôles
--                                                                            (true = raté, le plus récent en dernier)
--   ChairFollowRules.MissCount(recent): number                               -- ratés dans la fenêtre (MET_Debug)
--   ChairFollowRules.Settings(): Settings                                    -- réglages de Config/ChairLift
--   ChairFollowRules.BoardWait(offAt?, now, cooldown?): number               -- SEC-A2 : attente après un décrochage
--   ChairFollowRules.NeedsRepivot(position, standAt, tolerance?): boolean    -- SEC-A1 : pas au point d'embarquement
--   ChairFollowRules.Stall(loop, ride, position, previous?, standAt, t, settings?): Stall? -- SEC-A4 / SEC-A5 : décrochage
--                                                                            NON compté (gel, client resté en gare)

local ChairCycle = require(script.Parent.ChairCycle)
local ChairLift = require(script.Parent.Parent.Config.ChairLift)

export type Ride = {
	from: number, -- heure du serveur de l'attribution (Board)
	boardAt: number, -- passage du siège à l'embarquement
	arriveAt: number, -- passage au débarquement
	place: number, -- 1..4 (Config/ChairLift.SeatPlaces)
}

-- "Skip" : hors de la période contrôlée ; "Ok" : suit son siège ; "Miss" : un raté ; "Off" : décroché.
export type Verdict = "Skip" | "Ok" | "Miss" | "Off"

-- Décrochage qui n'est pas une fuite (SEC-A4 / SEC-A5) : "Station" (jamais parti du point d'embarquement), "Frozen"
-- (gel du réseau sur la ligne). nil : décrochage compté pour l'expulsion.
export type Stall = "Station" | "Frozen"

export type Settings = {
	start: number, -- s après l'attribution
	reach: number, -- studs
	lag: number, -- s de cibles passées acceptées
	step: number, -- s entre deux cibles passées
	misses: number, -- ratés dans la fenêtre avant "Off"
	window: number, -- contrôles de la fenêtre glissante
	stationStuds: number, -- studs : racine encore près du point où il a demandé à monter -> "Station"
	frozenStuds: number, -- studs : déplacement au plus entre les 2 derniers contrôles ratés -> immobile
	frozenLookback: number, -- s de cibles passées où la racine immobile doit se trouver -> "Frozen"
}

local COORD_LIMIT = 1e6
local MAX_SAMPLES = 64

local ChairFollowRules = {}

-- Coordonnée utilisable (bornée comme ChairCycle).
local function finite(x: number): boolean
	return x == x and x > -COORD_LIMIT and x < COORD_LIMIT
end

-- Nombre réel (ni NaN ni infini) : les heures du serveur (~1,8e9 s) dépassent COORD_LIMIT.
local function real(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

function ChairFollowRules.Settings(): Settings
	return {
		start = ChairLift.FollowStartSeconds,
		reach = ChairLift.FollowReach,
		lag = ChairLift.FollowLagSeconds,
		step = ChairLift.FollowLagStep,
		misses = ChairLift.FollowMisses,
		window = ChairLift.FollowWindow,
		stationStuds = ChairLift.OffSeatStationStuds,
		frozenStuds = ChairLift.OffSeatFrozenStuds,
		frozenLookback = ChairLift.OffSeatFrozenLookback,
	}
end

-- Cible de la racine du personnage assis à sa place, à l'heure t (même calcul que le client).
function ChairFollowRules.RootTarget(loop: ChairCycle.Loop, boardAt: number, place: number, t: number): CFrame
	local s = ChairCycle.RideDistance(loop, boardAt, t)
	local seat = ChairCycle.SeatCFrame(loop, s, ChairLift.GripDrop)
	local index = math.clamp(math.floor(if finite(place) then place else 1), 1, #ChairLift.SeatPlaces)
	return seat * CFrame.new(ChairLift.SeatPlaces[index]) * CFrame.new(0, ChairLift.RootAboveSeat, 0)
end

-- Plus petit écart (studs) entre `position` et les cibles des `lag` secondes précédant t (t compris).
function ChairFollowRules.Gap(
	loop: ChairCycle.Loop,
	ride: Ride,
	position: Vector3,
	t: number,
	settings: Settings?
): number
	local c = settings or ChairFollowRules.Settings()
	if not (finite(position.X) and finite(position.Y) and finite(position.Z) and real(t)) then
		return math.huge
	end
	local samples = if c.step > 0 then math.clamp(math.floor(c.lag / c.step + 1e-6), 0, MAX_SAMPLES) else 0
	local best = math.huge
	for k = 0, samples do
		local target = ChairFollowRules.RootTarget(loop, ride.boardAt, ride.place, t - k * c.step).Position
		local gap = (position - target).Magnitude
		if gap < best then
			best = gap
		end
	end
	return best
end

-- Ratés (true) parmi les contrôles gardés.
function ChairFollowRules.MissCount(recent: { boolean }): number
	local count = 0
	for _, missed in recent do
		if missed == true then
			count += 1
		end
	end
	return count
end

-- Verdict d'un contrôle (une fois par seconde) et nouvelle fenêtre des derniers contrôles (true = raté, le plus récent
-- en dernier, au plus `window` contrôles). Hors période : "Skip", fenêtre vidée. La table reçue n'est pas modifiée.
function ChairFollowRules.Step(
	recent: { boolean },
	ride: Ride,
	gap: number,
	t: number,
	settings: Settings?
): (Verdict, { boolean })
	local c = settings or ChairFollowRules.Settings()
	if not real(t) or t < ride.from + c.start or t > ride.arriveAt then
		return "Skip", {}
	end
	local missed = not (gap == gap and gap <= c.reach)
	local window = math.max(1, math.floor(if real(c.window) then c.window else 1))
	local nextRecent: { boolean } = {}
	for index = math.max(1, #recent - window + 2), #recent do
		table.insert(nextRecent, recent[index] == true)
	end
	table.insert(nextRecent, missed)
	if not missed then
		return "Ok", nextRecent
	end
	if ChairFollowRules.MissCount(nextRecent) >= c.misses then
		return "Off", nextRecent
	end
	return "Miss", nextRecent
end

-- SEC-A2 (QA du 2026-12-11) : secondes avant de pouvoir réembarquer après un décrochage à `offAt` (0 = permis).
-- `offAt` nil ou non fini : jamais décroché. `now` non fini : attente complète (prudent). Jamais plus de `cooldown`.
function ChairFollowRules.BoardWait(offAt: number?, now: number, cooldown: number?): number
	local c = math.max(0, cooldown or ChairLift.OffSeatBoardCooldown)
	if offAt == nil or not real(offAt) then
		return 0
	end
	if not real(now) then
		return c
	end
	return math.clamp(offAt + c - now, 0, c)
end

-- SEC-A1 (QA du 2026-12-11) : après un décrochage, la racine n'est pas au point d'embarquement `standAt` (encore sur
-- le siège, ou lâchée en l'air) : le service refait le PivotTo. Position non finie : à refaire.
function ChairFollowRules.NeedsRepivot(position: Vector3, standAt: Vector3, tolerance: number?): boolean
	if not (finite(position.X) and finite(position.Y) and finite(position.Z)) then
		return true
	end
	return (position - standAt).Magnitude > (tolerance or ChairLift.OffSeatRepivotStuds)
end

-- SEC-A4 / SEC-A5 (QA du lot 161f876) : un décrochage ("Off" au contrôle de l'heure t, racine vue par le serveur à
-- `position`) est-il une fuite ? Non compté pour l'expulsion (le joueur est ramené quand même) si :
-- - "Station" : la racine est à moins de stationStuds de `standAt` (point vérifié par le serveur où il a demandé à
--   monter) : client qui n'a pas trouvé sa ligne et reste debout (SEC-A5), gel avant le passage du siège. Il n'a rien
--   gagné : il est déjà là où le retour le pose.
-- - "Frozen" : la racine n'a pas bougé de plus de frozenStuds depuis le contrôle précédent (`previous` ; QA du lot
--   8a37d72 : avec la fenêtre glissante, le contrôle précédent peut être correct, gelé mais encore à portée) ET elle
--   est sur une cible passée de son siège (écart <= reach sur les frozenLookback s précédentes). C'est la marque d'un
--   gel du réseau : le serveur garde la dernière position reçue, prise sur le siège. Les 2 conditions sont nécessaires :
--   un tricheur qui file puis s'arrête loin de la ligne avant le 2e contrôle reste compté ; un tricheur qui s'arrête
--   sur la ligne, là où son siège est déjà passé, ne gagne rien (il est ramené en gare).
-- Position, `previous` ou `t` non finis : compté (nil).
function ChairFollowRules.Stall(
	loop: ChairCycle.Loop,
	ride: Ride,
	position: Vector3,
	previous: Vector3?,
	standAt: Vector3,
	t: number,
	settings: Settings?
): Stall?
	local c = settings or ChairFollowRules.Settings()
	if not (finite(position.X) and finite(position.Y) and finite(position.Z) and real(t)) then
		return nil
	end
	if finite(standAt.X) and finite(standAt.Y) and finite(standAt.Z) then
		if (position - standAt).Magnitude <= c.stationStuds then
			return "Station"
		end
	end
	if previous == nil or not (finite(previous.X) and finite(previous.Y) and finite(previous.Z)) then
		return nil
	end
	if (position - previous).Magnitude > c.frozenStuds then
		return nil
	end
	local wide = table.clone(c)
	wide.lag = c.frozenLookback
	if ChairFollowRules.Gap(loop, ride, position, t, wide) <= c.reach then
		return "Frozen"
	end
	return nil
end

return table.freeze(ChairFollowRules)
