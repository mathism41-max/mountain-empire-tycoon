--!strict
-- CounterFacingRules : règles PURES du guichet tenu par le joueur (tapis de service, Spots.CounterMat) : « sur le tapis » avec hystérésis, cap à prendre (vers le comptoir et la file), pas de rotation douce et détection de la reprise en main par le joueur. Propriétaire : lead-luau-developer.
--
-- Play du Studio Director (2026-12-10) : sur le tapis, le personnage et la caméra tournaient le dos au comptoir et aux
-- clients. Client : Controllers/CounterFacingController. Tests : tests/unit/U0Guichet.spec.
-- Angles en radians ; cap (yaw) d'un vecteur = math.atan2(-x, -z) (0 = regard vers -Z, comme un CFrame sans rotation).

local CounterFacingRules = {}

CounterFacingRules.ENTER_RADIUS = 5 -- studs : « sur le tapis » (même rayon que l'invite UI/CounterPrompt)
CounterFacingRules.LEAVE_RADIUS = 6.5 -- studs : quitté seulement au-delà (pas de clignotement au bord)
CounterFacingRules.RATE = 7 -- rapprochement exponentiel par seconde (≈ 0,45 s pour un demi-tour)
CounterFacingRules.DONE_RADIANS = math.rad(0.75) -- écart sous lequel la rotation est finie
CounterFacingRules.TAKEOVER_RADIANS = math.rad(2.5) -- caméra tournée par le joueur entre deux images : on lâche
CounterFacingRules.MOVE_THRESHOLD = 0.1 -- Humanoid.MoveDirection : au-delà, le joueur bouge (on rend la main)

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- Angle ramené dans [-pi ; pi].
function CounterFacingRules.Wrap(angle: number): number
	if not finite(angle) then
		return 0
	end
	local wrapped = (angle + math.pi) % (2 * math.pi) - math.pi
	return wrapped
end

-- Cap d'un vecteur (à plat) ; nil si le vecteur est vertical ou illisible.
function CounterFacingRules.Yaw(look: Vector3): number?
	if not finite(look.X) or not finite(look.Z) or look.X * look.X + look.Z * look.Z < 1e-8 then
		return nil
	end
	return math.atan2(-look.X, -look.Z)
end

-- Distance horizontale (le relief ne compte pas).
function CounterFacingRules.Flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Sur le tapis ? `was` : état précédent (hystérésis : on entre à ENTER_RADIUS, on sort au-delà de LEAVE_RADIUS).
function CounterFacingRules.OnMat(character: Vector3, mat: Vector3, was: boolean): boolean
	local distance = CounterFacingRules.Flat(character, mat)
	if not finite(distance) then
		return false
	end
	return distance <= if was then CounterFacingRules.LEAVE_RADIUS else CounterFacingRules.ENTER_RADIUS
end

-- Cap à prendre sur le tapis : du tapis vers le comptoir (la file des clients est de l'autre côté du comptoir).
function CounterFacingRules.TargetYaw(mat: Vector3, counter: Vector3): number?
	return CounterFacingRules.Yaw(counter - mat)
end

-- Un pas de rotation douce de `current` vers `target` pendant `dt` s. « Réduire les mouvements » : d'un coup (pas de
-- balayage). Renvoie (nouveau cap, fini ?).
function CounterFacingRules.Step(current: number, target: number, dt: number, reduced: boolean): (number, boolean)
	local delta = CounterFacingRules.Wrap(target - current)
	if reduced or math.abs(delta) <= CounterFacingRules.DONE_RADIANS then
		return CounterFacingRules.Wrap(target), true
	end
	local seconds = if finite(dt) then math.clamp(dt, 0, 0.1) else 0
	local nextYaw = current + delta * (1 - math.exp(-CounterFacingRules.RATE * seconds))
	return CounterFacingRules.Wrap(nextYaw), false
end

-- La caméra a-t-elle été tournée par quelqu'un d'autre que nous depuis l'image précédente (stick, souris) ?
function CounterFacingRules.TookOver(expected: number, actual: number): boolean
	return math.abs(CounterFacingRules.Wrap(actual - expected)) > CounterFacingRules.TAKEOVER_RADIANS
end

return table.freeze(CounterFacingRules)
