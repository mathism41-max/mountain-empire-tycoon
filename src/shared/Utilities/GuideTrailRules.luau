--!strict
-- GuideTrailRules : chemin de pas de la Lueur jusqu'à la cible (test PS5 du 2026-12-11) : chemin complet par les points de passage du tour, pas posés à intervalle fixe depuis la cible (immobiles quand le joueur marche), vague lumineuse, fondu au lieu d'un saut. Pur. Propriétaire : lead-luau-developer.
-- Valeurs : Config/GuideUi.Trail ; rendu : UI/PadGuide ; tests : tests/unit/PlayTest1211.spec.
--
-- Causes du défaut (« visibles sur 2-3 m puis invisibles, ils laguent, se téléportent ») :
-- - PadGuide posait les pas DEPUIS LES PIEDS, recalculés 2 fois par seconde : tous les pas sautaient vers l'avant ;
-- - le chemin s'arrêtait au prochain point de passage du tour (PlazaLoopRules.Route rend UN point) : près d'un coin,
--   1 ou 2 pas seulement ;
-- - les pas étaient posés 0,05 stud au-dessus du sol de collision : le relief RENDU du Terrain (plus grossier au loin)
--   passe au-dessus et les cache au-delà de quelques mètres (même constat que les traces, Config/SnowLife.LiftStuds).
--
-- Règles :
-- - Chain : enchaîne le routage pas à pas (fonction `step`, ici PlazaLoopRules.Route) depuis les pieds jusqu'à la
--   cible : chemin complet, coins compris. Garde-fous : MaxLegs points, point répété ou immobile = fin.
-- - Stations : pas n° k à `EndGap + k × Spacing` de la CIBLE le long du chemin (k = 0 : la flèche), seulement ceux à au
--   moins StartGap devant les pieds, les `TrailMax` plus proches du joueur. Le numéro d'un pas ne dépend que de sa
--   distance à la cible : quand le joueur avance, les pas restent où ils sont.
-- - Follow : un pas qui garde son numéro et bouge peu glisse (FollowShare du reste par tick, posé si < SnapStuds) ; s'il
--   change de numéro ou doit bouger de plus de RelocateStuds, il s'efface d'abord (FadeStep par tick) puis réapparaît.
-- - Wave : vague qui avance vers la cible (0..1), zéro hors de la crête.
--
-- API :
--   GuideTrailRules.Chain(step, feet, target, maxLegs): { Vector2 }
--   GuideTrailRules.Length(points): number
--   GuideTrailRules.Stations(points, cfg): { Station }
--   GuideTrailRules.Follow(slot, want, cfg): Action
--   GuideTrailRules.Wave(fromEnd, clock, cfg): number
--   GuideTrailRules.Lift(fromStart, cfg): number

export type Station = {
	key: number, -- 0 = la flèche (au plus près de la cible)
	position: Vector2,
	direction: Vector2, -- unitaire, vers la cible
	fromEnd: number, -- distance à la cible le long du chemin
	fromStart: number, -- distance aux pieds le long du chemin
}

export type TrailOptions = {
	SpacingStuds: number,
	EndGapStuds: number,
	StartGapStuds: number,
	TrailMax: number,
}

-- État d'un emplacement du pool : numéro et position posés (nil : libre), opacité 0..1.
export type Slot = { key: number?, position: Vector2?, alpha: number }
-- "Follow" : même pas, il glisse vers `want` et se montre ; "FadeOut" : il s'efface avant de changer ; "Place" : effacé,
-- il prend sa nouvelle place et commence à se montrer ; "Release" : plus rien à montrer, l'emplacement est libéré ;
-- "Idle" : rien à faire.
export type Action = "Follow" | "FadeOut" | "Place" | "Release" | "Idle"

local GuideTrailRules = {}

local EPSILON = 1e-3

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function finite2(point: Vector2): boolean
	return finite(point.X) and finite(point.Y)
end

-- `step(from)` : (point à viser, vrai si c'est la cible elle-même). Rend { feet, points de passage..., target }.
function GuideTrailRules.Chain(
	step: (from: Vector2) -> (Vector2, boolean),
	feet: Vector2,
	target: Vector2,
	maxLegs: number
): { Vector2 }
	local points = { feet }
	if not finite2(feet) or not finite2(target) then
		return { feet, target }
	end
	local current = feet
	for _ = 1, math.max(0, math.floor(maxLegs)) do
		local point, direct = step(current)
		if direct or not finite2(point) or (point - target).Magnitude < EPSILON then
			break
		end
		if (point - current).Magnitude < EPSILON then
			break
		end
		local repeated = false
		for _, previous in points do
			if (previous - point).Magnitude < EPSILON then
				repeated = true
				break
			end
		end
		if repeated then
			break
		end
		table.insert(points, point)
		current = point
	end
	table.insert(points, target)
	return points
end

function GuideTrailRules.Length(points: { Vector2 }): number
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	return total
end

-- Point du chemin à `distance` de la fin, et direction (unitaire, vers la fin) du segment qui le porte.
local function fromEndPoint(points: { Vector2 }, distance: number): (Vector2, Vector2)
	local remaining = distance
	for index = #points, 2, -1 do
		local a, b = points[index - 1], points[index]
		local segment = b - a
		local length = segment.Magnitude
		if length > EPSILON then
			if remaining <= length then
				return b - segment * (remaining / length), segment / length
			end
			remaining -= length
		end
	end
	-- Au-delà du début : le 1er point, direction du 1er segment non nul.
	for index = 2, #points do
		local segment = points[index] - points[index - 1]
		if segment.Magnitude > EPSILON then
			return points[1], segment.Unit
		end
	end
	return points[1], Vector2.new(0, 1)
end

function GuideTrailRules.Stations(points: { Vector2 }, cfg: TrailOptions): { Station }
	local list: { Station } = {}
	if #points < 2 or cfg.SpacingStuds <= 0 then
		return list
	end
	local total = GuideTrailRules.Length(points)
	if not finite(total) then
		return list
	end
	local room = total - cfg.StartGapStuds - cfg.EndGapStuds
	if room < 0 then
		return list
	end
	local last = math.floor(room / cfg.SpacingStuds + EPSILON)
	local first = math.max(0, last - math.max(1, math.floor(cfg.TrailMax)) + 1)
	for key = first, last do
		local fromEnd = cfg.EndGapStuds + key * cfg.SpacingStuds
		local position, direction = fromEndPoint(points, fromEnd)
		table.insert(list, {
			key = key,
			position = position,
			direction = direction,
			fromEnd = fromEnd,
			fromStart = total - fromEnd,
		})
	end
	return list
end

-- Que faire de l'emplacement `slot` pour montrer `want` (nil : rien) à ce tick ? (cfg : RelocateStuds.)
function GuideTrailRules.Follow(slot: Slot, want: Station?, cfg: { RelocateStuds: number }): Action
	local placed = slot.position
	if want and slot.key == want.key and placed ~= nil and (want.position - placed).Magnitude <= cfg.RelocateStuds then
		return "Follow"
	end
	if slot.alpha > 0 then
		return "FadeOut"
	end
	if want then
		return "Place"
	end
	return if slot.key ~= nil then "Release" else "Idle"
end

-- Vague vers la cible : 0..1 (sommet au milieu de la crête). `fromEnd` : distance du pas à la cible.
function GuideTrailRules.Wave(
	fromEnd: number,
	clock: number,
	cfg: { WaveSpeedStuds: number, WavePeriodStuds: number, WaveWidth: number }
): number
	if cfg.WavePeriodStuds <= 0 or cfg.WaveWidth <= 0 or not finite(fromEnd) or not finite(clock) then
		return 0
	end
	local x = ((fromEnd + clock * cfg.WaveSpeedStuds) % cfg.WavePeriodStuds) / cfg.WavePeriodStuds
	if x >= cfg.WaveWidth then
		return 0
	end
	return math.sin(math.pi * x / cfg.WaveWidth)
end

-- Hauteur du dessous du pas au-dessus du sol touché (studs), selon sa distance aux pieds.
function GuideTrailRules.Lift(
	fromStart: number,
	cfg: { LiftStuds: number, LiftPerStud: number, LiftMax: number }
): number
	local away = if finite(fromStart) then math.max(0, fromStart) else 0
	return math.min(cfg.LiftMax, cfg.LiftStuds + away * cfg.LiftPerStud)
end

return table.freeze(GuideTrailRules)
