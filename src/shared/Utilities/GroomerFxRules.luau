--!strict
-- GroomerFxRules : règles PURES de l'affichage de la dameuse réaliste (DEC-102) : détail selon la distance, débit de neige devant la lame, marche arrière, phares, gyrophares, son du moteur, anneau et effacement des traces de damage. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/GroomerFx.spec. Appliqué par Controllers/GroomerFxController
-- (affichage seulement : le serveur ne lit rien de ce module). Valeurs : Config/GroomerFx.

local GroomerFx = require(script.Parent.Parent.Config.GroomerFx)

export type Detail = "Near" | "Mid" | "Off"
export type BeaconMode = "Spin" | "Steady" | "Off"
export type Style = "Particles" | "Mesh" | "None" -- GroomerKitRules.SprayStyle

local GroomerFxRules = {}

local function finite(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

-- Détail selon la distance de la caméra : tout (Near), lumières et traces (Mid), rien (Off). Distance invalide : Off.
function GroomerFxRules.Detail(distance: number, config: GroomerFx.GroomerFxConfig?): Detail
	local cfg = config or GroomerFx
	local d = finite(distance)
	if d == nil or d < 0 then
		return "Off"
	end
	if d <= cfg.NearStuds then
		return "Near"
	elseif d <= cfg.FarStuds then
		return "Mid"
	end
	return "Off"
end

-- La dameuse travaille-t-elle (phase de damage) ?
function GroomerFxRules.Working(phase: unknown): boolean
	return phase == "Driving"
end

-- Débit (particules/s) de la neige soulevée devant la lame : seulement en avançant (vitesse vers l'avant), proportionnel
-- à la vitesse entre BladeMinSpeed et BladeMaxSpeed ; `maxRate` = débit plein ; effets réduits : × ReducedRateFactor ;
-- aucun effet, en Mesh (mode performance) ou loin : 0.
function GroomerFxRules.BladeRate(
	forwardSpeed: number,
	maxRate: number,
	style: Style,
	detail: Detail,
	reducedEffects: boolean?,
	config: GroomerFx.GroomerFxConfig?
): number
	local cfg = config or GroomerFx
	local speed = finite(forwardSpeed)
	if speed == nil or style ~= "Particles" or detail ~= "Near" or speed < cfg.BladeMinSpeed then
		return 0
	end
	local ratio = math.clamp((speed - cfg.BladeMinSpeed) / (cfg.BladeMaxSpeed - cfg.BladeMinSpeed), 0, 1)
	-- Un peu de neige dès qu'elle avance (20 %), puis jusqu'au débit plein.
	local rate = maxRate * (0.2 + 0.8 * ratio)
	if reducedEffects then
		rate *= cfg.ReducedRateFactor
	end
	return math.max(0, rate)
end

-- Marche arrière : vitesse vers l'arrière au-delà de ReverseMinSpeed.
function GroomerFxRules.Reversing(forwardSpeed: number, config: GroomerFx.GroomerFxConfig?): boolean
	local cfg = config or GroomerFx
	local speed = finite(forwardSpeed)
	return speed ~= nil and speed <= -cfg.ReverseMinSpeed
end

-- Phares : le soir et la nuit (`lit` : LightingController.IsLitAt), tant que la dameuse est sortie et pas trop loin ;
-- `lowLighting` (éclairage en mode bas) : aucune SpotLight, seulement le verre allumé (renvoie lumière, verre).
function GroomerFxRules.Headlights(lit: boolean, detail: Detail, lowLighting: boolean): (boolean, boolean)
	if not lit or detail == "Off" then
		return false, false
	end
	return not lowLighting, true
end

-- Gyrophares : tournent pendant le damage ; « réduire les mouvements » : lueur fixe ; loin ou au repos : éteints.
function GroomerFxRules.Beacon(phase: unknown, detail: Detail, reducedMotion: boolean): BeaconMode
	if detail == "Off" or not GroomerFxRules.Working(phase) then
		return "Off"
	end
	return if reducedMotion then "Steady" else "Spin"
end

-- Angle (rad, autour de l'axe vertical) du faisceau du gyrophare `index` à l'heure `t` ; deux gyrophares en
-- opposition de phase.
function GroomerFxRules.BeaconAngle(t: number, index: number, config: GroomerFx.GroomerFxConfig?): number
	local cfg = config or GroomerFx
	local time = finite(t) or 0
	local angle = time * cfg.BeaconTurnsPerSecond * 2 * math.pi + (index - 1) * math.pi
	return angle % (2 * math.pi)
end

-- Son du moteur : (hauteur, volume) selon la vitesse absolue (ralenti -> plein régime) ; moteur muet loin.
function GroomerFxRules.Engine(speed: number, detail: Detail, config: GroomerFx.GroomerFxConfig?): (number, number)
	local cfg = config or GroomerFx
	if detail ~= "Near" then
		return cfg.EnginePitchIdle, 0
	end
	local value = math.abs(finite(speed) or 0)
	local ratio = math.clamp(value / cfg.BladeMaxSpeed, 0, 1)
	local pitch = cfg.EnginePitchIdle + (cfg.EnginePitchFull - cfg.EnginePitchIdle) * ratio
	local volume = cfg.EngineVolumeIdle + (cfg.EngineVolumeFull - cfg.EngineVolumeIdle) * ratio
	return pitch, volume
end

-- Segments de trace gardés par dameuse selon le réglage « Traces dans la neige » (Settings Enums.Tracks) et la
-- longueur d'un segment (16 studs pour les bandes de l'Art Tracks_W*, 8 pour le repli) : longueur de trace constante.
function GroomerFxRules.TrailSegments(tracks: unknown, segmentStuds: number, config: GroomerFx.GroomerFxConfig?): number
	local cfg = config or GroomerFx
	local key = if typeof(tracks) == "number" then tracks else 1
	local base = cfg.TrailSegments[key] or cfg.TrailSegments[1]
	local length = finite(segmentStuds)
	local scale = if length and length > 0 then cfg.TrailSegmentStuds / length else 1
	return math.clamp(math.ceil(base * scale), 1, cfg.TrailMaxSegments)
end

-- Case suivante de l'anneau de `count` segments (1..count) : le plus ancien est réutilisé.
function GroomerFxRules.RingNext(index: number, count: number): number
	if count < 1 then
		return 1
	end
	return (math.max(0, math.floor(index)) % count) + 1
end

-- Effacement d'un segment 0 (neuf) .. 1 (disparu) : le plus avancé entre le temps (tenu TrailHoldSeconds, puis fondu sur
-- TrailFadeSeconds) et l'usure de la neige de la piste (qualité perdue depuis la pose, sur TrailWearSpan points).
function GroomerFxRules.TrailFade(
	age: number,
	qualityAtPose: number?,
	qualityNow: number?,
	config: GroomerFx.GroomerFxConfig?
): number
	local cfg = config or GroomerFx
	local a = finite(age) or 0
	local timeFade = math.clamp((a - cfg.TrailHoldSeconds) / cfg.TrailFadeSeconds, 0, 1)
	local wear = 0
	local q0, q1 = finite(qualityAtPose), finite(qualityNow)
	if q0 and q1 then
		wear = math.clamp((q0 - q1) / cfg.TrailWearSpan, 0, 1)
	end
	return math.max(timeFade, wear)
end

-- Transparence d'une pièce de trace de transparence de base `base` à l'effacement `fade` (0..1).
function GroomerFxRules.TrailTransparency(base: number, fade: number): number
	local b = math.clamp(finite(base) or 0, 0, 1)
	local f = math.clamp(finite(fade) or 1, 0, 1)
	return b + (1 - b) * f
end

-- Abscisses (studs, centre = 0) des `count` stries sur une bande de largeur `width`, réparties régulièrement.
function GroomerFxRules.RibOffsets(width: number, count: number): { number }
	local list: { number } = {}
	local w = finite(width)
	if w == nil or w <= 0 or count < 1 then
		return list
	end
	local n = math.floor(count)
	for index = 1, n do
		table.insert(list, -w / 2 + w * (index - 0.5) / n)
	end
	return list
end

-- La trace est-elle posée maintenant ? Pendant le damage seulement, et pas trop loin.
function GroomerFxRules.TrailOn(phase: unknown, detail: Detail): boolean
	return GroomerFxRules.Working(phase) and detail ~= "Off"
end

return table.freeze(GroomerFxRules)
