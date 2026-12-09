--!strict
-- WildlifeRules : règles PURES des animaux sauvages animés (présence, réveil et sommeil avec hystérésis, choix du geste et de son délai, visibilité de nuit, enfoncement dans la pente). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 / Vector3 seulement), testé par tests/unit/Wildlife.spec.
-- Valeurs : Config/Wildlife. Appliqué par Controllers/WildlifeController (client seulement).
--
-- États d'un animal (Mode) :
--   "Absent" : pas posé (drapeau éteint, trop loin, terrain pas encore diffusé, ou chouette en plein jour) ;
--   "Asleep" : posé mais immobile, AUCUNE piste d'animation jouée (caméra et personnage au-delà de SleepStuds) ;
--   "Idle"   : Idle en boucle seulement (« Réduire les mouvements » : ni geste, ni envol) ;
--   "Lively" : Idle en boucle + un geste au hasard toutes les GestureMinSeconds à GestureMaxSeconds s.
-- Hystérésis : réveil à moins de WakeStuds (caméra OU personnage), sommeil au-delà de SleepStuds (caméra ET personnage) ;
-- posé à moins de SpawnStuds de la caméra, retiré au-delà de DespawnStuds.

local Wildlife = require(script.Parent.Parent.Config.Wildlife)

export type Mode = "Absent" | "Asleep" | "Idle" | "Lively"

local WildlifeRules = {}

local function finite(value: number?): number
	if value == nil or value ~= value then
		return math.huge
	end
	return value
end

-- Position LOCALE (studs) d'un emplacement donné en mètres.
function WildlifeRules.SpotLocal(spot: Wildlife.AnimalSpot, studsPerMeter: number): Vector2
	return Vector2.new(spot.x, spot.z) * studsPerMeter
end

-- Distance la plus courte entre l'animal et la caméra ou le personnage (nil ou NaN = absent, ignoré).
function WildlifeRules.NearestDistance(cameraDistance: number?, characterDistance: number?): number
	return math.min(finite(cameraDistance), finite(characterDistance))
end

-- L'animal doit-il être posé ? `present` = déjà posé (hystérésis SpawnStuds / DespawnStuds, distance à la caméra).
function WildlifeRules.ShouldBePresent(
	present: boolean,
	cameraDistance: number?,
	config: Wildlife.WildlifeConfig?
): boolean
	local c = config or Wildlife
	local distance = finite(cameraDistance)
	if present then
		return distance <= c.DespawnStuds
	end
	return distance <= c.SpawnStuds
end

-- L'animal doit-il être éveillé ? `awake` = déjà éveillé (hystérésis WakeStuds / SleepStuds).
function WildlifeRules.ShouldBeAwake(
	awake: boolean,
	cameraDistance: number?,
	characterDistance: number?,
	config: Wildlife.WildlifeConfig?
): boolean
	local c = config or Wildlife
	local distance = WildlifeRules.NearestDistance(cameraDistance, characterDistance)
	if awake then
		return distance <= c.SleepStuds
	end
	return distance <= c.WakeStuds
end

-- Visible maintenant ? Un animal de nuit (chouette) n'est posé que la nuit du cycle ; `phase` inconnue (cycle pas encore
-- publié) : de jour.
function WildlifeRules.IsVisible(spec: Wildlife.AnimalSpec, phase: string?): boolean
	if spec.nightOnly then
		return phase == "Night"
	end
	return true
end

-- Mode d'un animal à partir de ses états (posé, éveillé) et de « Réduire les mouvements ».
function WildlifeRules.ModeOf(present: boolean, awake: boolean, reducedMotion: boolean): Mode
	if not present then
		return "Absent"
	elseif not awake then
		return "Asleep"
	elseif reducedMotion then
		return "Idle"
	end
	return "Lively"
end

-- Le hasard est INJECTÉ : `roll` = nombre de [0, 1[ (Random:NextNumber() côté client, valeurs fixes dans les tests).
local function unit(roll: number): number
	if roll ~= roll then
		return 0
	end
	return math.clamp(roll, 0, 1)
end

-- Délai avant le prochain geste : [GestureMinSeconds, GestureMaxSeconds] selon `roll` (0 -> min, 1 -> max).
function WildlifeRules.GestureDelay(roll: number, config: Wildlife.WildlifeConfig?): number
	local c = config or Wildlife
	return c.GestureMinSeconds + (c.GestureMaxSeconds - c.GestureMinSeconds) * unit(roll)
end

-- Geste suivant parmi `available` (noms des animations chargées, hors Idle), choisi par `roll` ; jamais deux fois de
-- suite le même s'il y en a au moins deux. nil si aucun geste.
function WildlifeRules.PickGesture(available: { string }, roll: number, last: string?): string?
	local count = #available
	if count == 0 then
		return nil
	elseif count == 1 then
		return available[1]
	end
	local choices: { string } = {}
	for _, name in available do
		if name ~= last then
			table.insert(choices, name)
		end
	end
	if #choices == 0 then
		choices = table.clone(available)
	end
	local index = math.clamp(math.floor(unit(roll) * #choices) + 1, 1, #choices)
	return choices[index]
end

-- Gestes réellement disponibles : ceux de la Config présents dans le modèle (ordre de la Config).
function WildlifeRules.AvailableGestures(wanted: { string }, loaded: { [string]: boolean }): { string }
	local list: { string } = {}
	for _, name in wanted do
		if loaded[name] then
			table.insert(list, name)
		end
	end
	return list
end

-- Enfoncement (studs) d'un animal posé sur un sol de normale `normal` (unitaire) : BaseSinkStuds + rayon × tangente
-- de la pente, borné à MaxSinkStuds (le côté aval ne flotte pas). Normale absente ou absurde : BaseSinkStuds.
function WildlifeRules.SinkFor(normal: Vector3?, radius: number, config: Wildlife.WildlifeConfig?): number
	local c = config or Wildlife
	if normal == nil or normal.Y ~= normal.Y or normal.Y <= 0 then
		return c.BaseSinkStuds
	end
	local up = math.clamp(normal.Y / math.max(normal.Magnitude, 1e-6), 1e-3, 1)
	local tangent = math.sqrt(math.max(0, 1 - up * up)) / up
	return math.clamp(c.BaseSinkStuds + math.max(0, radius) * tangent, c.BaseSinkStuds, c.MaxSinkStuds)
end

return table.freeze(WildlifeRules)
