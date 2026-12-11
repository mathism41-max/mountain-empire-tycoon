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
-- - Écart au-delà de FollowReach : un raté ; FollowMisses ratés DE SUITE -> "Off" (le service retire l'attribution et
--   l'exemption, et ramène le joueur). Un écart correct remet les ratés à zéro.
--
-- API :
--   ChairFollowRules.RootTarget(loop, boardAt, place, t): CFrame
--   ChairFollowRules.Gap(loop, ride, position, t, settings?): number         -- math.huge si la position n'est pas finie
--   ChairFollowRules.Step(misses, ride, gap, t, settings?): (Verdict, number) -- verdict, ratés de suite
--   ChairFollowRules.Settings(): Settings                                    -- réglages de Config/ChairLift
--   ChairFollowRules.BoardWait(offAt?, now, cooldown?): number               -- SEC-A2 : attente après un décrochage
--   ChairFollowRules.NeedsRepivot(position, standAt, tolerance?): boolean    -- SEC-A1 : pas au point d'embarquement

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

export type Settings = {
	start: number, -- s après l'attribution
	reach: number, -- studs
	lag: number, -- s de cibles passées acceptées
	step: number, -- s entre deux cibles passées
	misses: number, -- ratés de suite avant "Off"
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

-- Verdict d'un contrôle (une fois par seconde) et nouveau nombre de ratés de suite.
function ChairFollowRules.Step(
	misses: number,
	ride: Ride,
	gap: number,
	t: number,
	settings: Settings?
): (Verdict, number)
	local c = settings or ChairFollowRules.Settings()
	if not real(t) or t < ride.from + c.start or t > ride.arriveAt then
		return "Skip", 0
	end
	if gap == gap and gap <= c.reach then
		return "Ok", 0
	end
	local count = (if real(misses) then math.max(0, math.floor(misses)) else 0) + 1
	if count >= c.misses then
		return "Off", count
	end
	return "Miss", count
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

return table.freeze(ChairFollowRules)
