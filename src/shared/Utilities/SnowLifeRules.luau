--!strict
-- SnowLifeRules : règles PURES du « monde vivant » (lot Lead 2, 2026-12-10, DEC-103) : niveau d'effet selon les Paramètres, surfaces qui gardent une trace, pool des traces (plafonds par joueur et au total), effacement, sapins frôlés (grille, recharge, tremblement), fumée des cheminées (soir, débit, sélection des plus proches). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/SnowLife.spec. Appliqué par Controllers/FootprintController,
-- TreeSnowController et ChimneySmokeController (affichage seulement). Valeurs : Config/SnowLife.

local SnowLife = require(script.Parent.Parent.Config.SnowLife)

export type Level = "Full" | "Reduced" | "Off"
export type HitVerdict = "Accept" | "Retry" | "Reject"
export type TrackKind = "Boot" | "Skis"

-- Pool de traces sans Instance : chaque emplacement (slot) a un propriétaire (UserId) ou est libre (nil).
export type Pool = {
	maxTotal: number,
	maxPerOwner: number,
	size: number, -- emplacements créés (<= maxTotal)
	owners: { [number]: number? }, -- slot -> propriétaire (nil : libre)
	placedAt: { [number]: number }, -- slot -> heure de pose
	counts: { [number]: number }, -- propriétaire -> emplacements occupés
}

local SnowLifeRules = {}

local function finite(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

-- ===== Niveau d'effet (Paramètres) =====

-- visualEffects : Paramètres > Confort « Effets visuels » (Full 0, Reduced 1, Off 2) ; perf : mode performance ;
-- lowQuality : qualité basse (préréglage Bas, éclairage en mode bas, qualité Roblox réglée bas à la main).
function SnowLifeRules.Level(visualEffects: unknown, perf: unknown, lowQuality: unknown): Level
	if visualEffects == 2 then
		return "Off"
	end
	if visualEffects == 1 or perf == true or lowQuality == true then
		return "Reduced"
	end
	return "Full"
end

-- Traces dans la neige : seulement en effets complets et si le réglage « Traces dans la neige » n'est pas coupé.
-- « Réduire les effets » et la qualité basse les coupent (demande du créateur, 2026-12-10).
function SnowLifeRules.FootprintsOn(level: Level, tracks: unknown): boolean
	local t = finite(tracks)
	return level == "Full" and t ~= nil and t >= 1
end

-- Tenue pleine et fondu (s) selon le réglage « Traces dans la neige » (1 Short, 2 Normal, 3 Long ; hors bornes : Short).
function SnowLifeRules.PrintLife(tracks: unknown, config: SnowLife.FootprintsConfig?): (number, number)
	local cfg = config or SnowLife.Footprints
	local t = finite(tracks)
	local key = if t == nil then 1 else math.clamp(math.floor(t), 1, 3)
	return cfg.HoldSeconds[key] or cfg.HoldSeconds[1], cfg.FadeSeconds
end

-- Transparence d'une trace d'âge `age` (s) : `base` pendant `hold`, puis montée linéaire jusqu'à 1 en `fade`.
-- Trace fraîche plus marquée (Play du 2026-12-10) : si `fresh` et `settle` > 0 sont donnés, départ à `fresh`, qui
-- rejoint `base` en `settle` s (pendant la tenue). Âge invalide ou négatif : 1 (rien d'affiché).
function SnowLifeRules.PrintTransparency(
	age: number,
	hold: number,
	fade: number,
	base: number,
	fresh: number?,
	settle: number?
): number
	local a = finite(age)
	if a == nil or a < 0 then
		return 1
	end
	if a <= hold then
		local f, s = finite(fresh), finite(settle)
		if f ~= nil and s ~= nil and s > 0 and a < s then
			return f + (base - f) * (a / s)
		end
		return base
	end
	if fade <= 0 or a >= hold + fade then
		return 1
	end
	return base + (1 - base) * (a - hold) / fade
end

function SnowLifeRules.PrintExpired(age: number, hold: number, fade: number): boolean
	local a = finite(age)
	return a == nil or a >= hold + math.max(fade, 0)
end

-- ===== Surfaces =====

function SnowLifeRules.IsSnowMaterial(materialName: unknown): boolean
	return materialName == "Snow" or materialName == "Glacier"
end

-- Verdict d'un rayon vers le sol : neige (Terrain ou pièce en Snow / Glacier) -> Accept ; pièce SANS collision d'une
-- autre matière (feuillage, effets, décor) -> Retry (relancer en ignorant les pièces sans collision) ; tout le reste
-- (route, dalle, plancher, bâtiment, roche) -> Reject.
function SnowLifeRules.HitVerdict(materialName: unknown, isTerrain: boolean, canCollide: boolean): HitVerdict
	if SnowLifeRules.IsSnowMaterial(materialName) then
		return "Accept"
	end
	if not isTerrain and not canCollide then
		return "Retry"
	end
	return "Reject"
end

-- Genre de trace : sillons sur les skis (attribut Player SkisMode = "Skis"), empreintes à pied (y compris skis portés),
-- rien assis (télésiège, motoneige) ou trop lent.
function SnowLifeRules.TrackKind(
	skisMode: unknown,
	sitting: boolean,
	speed: number,
	config: SnowLife.FootprintsConfig?
): TrackKind?
	local cfg = config or SnowLife.Footprints
	local s = finite(speed)
	if sitting or s == nil or s < cfg.MinSpeed then
		return nil
	end
	return if skisMode == "Skis" then "Skis" else "Boot"
end

-- Longueur (studs) d'un tronçon de sillons : vitesse × SkiSegmentSeconds, bornée.
function SnowLifeRules.SkiSegment(speed: number, config: SnowLife.FootprintsConfig?): number
	local cfg = config or SnowLife.Footprints
	local s = finite(speed) or 0
	return math.clamp(math.max(s, 0) * cfg.SkiSegmentSeconds, cfg.SkiSegmentMin, cfg.SkiSegmentMax)
end

-- ===== Pool des traces =====

function SnowLifeRules.NewPool(maxTotal: number, maxPerOwner: number): Pool
	return {
		maxTotal = math.max(1, math.floor(maxTotal)),
		maxPerOwner = math.clamp(math.floor(maxPerOwner), 1, math.max(1, math.floor(maxTotal))),
		size = 0,
		owners = {},
		placedAt = {},
		counts = {},
	}
end

local function oldestOf(pool: Pool, owner: number): number?
	local best: number? = nil
	local bestAt = math.huge
	for slot = 1, pool.size do
		if pool.owners[slot] == owner and pool.placedAt[slot] < bestAt then
			best, bestAt = slot, pool.placedAt[slot]
		end
	end
	return best
end

local function release(pool: Pool, slot: number)
	local owner = pool.owners[slot]
	if owner ~= nil then
		pool.counts[owner] = math.max(0, (pool.counts[owner] or 1) - 1)
		if pool.counts[owner] == 0 then
			pool.counts[owner] = nil
		end
		pool.owners[slot] = nil
	end
end

-- Prend un emplacement pour `owner` : son plus ancien s'il est à son plafond ; sinon un emplacement libre ; sinon un
-- nouveau (sous maxTotal) ; sinon le plus ancien du joueur qui en a le plus (égalité : la trace la plus ancienne).
-- Renvoie (slot, nouveau, ancien propriétaire recyclé ou nil).
function SnowLifeRules.Take(pool: Pool, owner: number, now: number): (number, boolean, number?)
	local slot: number? = nil
	local fresh = false
	if (pool.counts[owner] or 0) >= pool.maxPerOwner then
		slot = oldestOf(pool, owner)
	end
	if slot == nil then
		for index = 1, pool.size do
			if pool.owners[index] == nil then
				slot = index
				break
			end
		end
	end
	if slot == nil and pool.size < pool.maxTotal then
		pool.size += 1
		slot = pool.size
		pool.placedAt[pool.size] = now
		fresh = true
	end
	if slot == nil then
		local victim: number? = nil
		local most = -1
		local victimAt = math.huge
		for other, count in pool.counts do
			local oldest = oldestOf(pool, other)
			local at = if oldest then pool.placedAt[oldest] else math.huge
			if count > most or (count == most and at < victimAt) then
				victim, most, victimAt = other, count, at
			end
		end
		slot = if victim ~= nil then oldestOf(pool, victim) else 1
	end
	local chosen = slot :: number
	local previous = pool.owners[chosen]
	release(pool, chosen)
	pool.owners[chosen] = owner
	pool.placedAt[chosen] = now
	pool.counts[owner] = (pool.counts[owner] or 0) + 1
	return chosen, fresh, previous
end

-- Libère un emplacement (trace effacée).
function SnowLifeRules.Release(pool: Pool, slot: number)
	if slot >= 1 and slot <= pool.size then
		release(pool, slot)
	end
end

-- Emplacements occupés (d'un joueur, ou de tous).
function SnowLifeRules.Count(pool: Pool, owner: number?): number
	if owner ~= nil then
		return pool.counts[owner] or 0
	end
	local total = 0
	for _, count in pool.counts do
		total += count
	end
	return total
end

-- ===== Sélection des plus proches =====

-- Les `maxCount` éléments les plus proches à moins de `range` (distances invalides ignorées), du plus proche au plus loin.
function SnowLifeRules.RankNearest<T>(items: { { item: T, dist: number } }, maxCount: number, range: number): { T }
	local kept: { { item: T, dist: number } } = {}
	for _, entry in items do
		local d = finite(entry.dist)
		if d ~= nil and d >= 0 and d <= range then
			table.insert(kept, entry)
		end
	end
	table.sort(kept, function(a, b)
		return a.dist < b.dist
	end)
	local out: { T } = {}
	for index = 1, math.min(#kept, math.max(0, math.floor(maxCount))) do
		table.insert(out, kept[index].item)
	end
	return out
end

-- ===== Sapins =====

local CELL_OFFSET = 32768

-- Relecture QA 2, S3-17 : la tranche d'indexation des sapins continue-t-elle ? Oui tant qu'il en reste ET (moins de
-- `minPerSlice` faits, ou temps écoulé sous le budget). Durée illisible : on s'arrête après le minimum.
function SnowLifeRules.IndexContinue(
	done: number,
	remaining: number,
	elapsedMs: number,
	budgetMs: number,
	minPerSlice: number
): boolean
	if remaining <= 0 then
		return false
	end
	if done < minPerSlice then
		return true
	end
	if elapsedMs ~= elapsedMs or budgetMs ~= budgetMs then
		return false
	end
	return elapsedMs < budgetMs
end

-- Clé entière de la maille de (x, z) (studs monde). Exacte tant que |x|, |z| < 32 768 mailles.
function SnowLifeRules.CellKey(x: number, z: number, cellStuds: number): number
	local cx = math.floor((finite(x) or 0) / cellStuds) + CELL_OFFSET
	local cz = math.floor((finite(z) or 0) / cellStuds) + CELL_OFFSET
	return cx * 65536 + cz
end

-- Clés des 9 mailles autour de (x, z).
function SnowLifeRules.CellsAround(x: number, z: number, cellStuds: number): { number }
	local keys: { number } = {}
	for dx = -1, 1 do
		for dz = -1, 1 do
			table.insert(keys, SnowLifeRules.CellKey(x + dx * cellStuds, z + dz * cellStuds, cellStuds))
		end
	end
	return keys
end

-- Le personnage frôle-t-il le sapin ? `horizontal` : distance à plat du centre du sapin (studs) ; `above` : hauteur
-- du personnage au-dessus du pied du sapin ; `radius` : demi-largeur de la couronne ; il faut bouger.
-- Portée (finitions du 2026-12-11) : max(BrushMinStuds, radius × BrushFactor + BodyRadius) : 3,5 studs au moins.
function SnowLifeRules.BrushReach(radius: number, config: SnowLife.TreeSnowConfig?): number
	local cfg = config or SnowLife.TreeSnow
	local r = finite(radius) or 0
	return math.max(cfg.BrushMinStuds, math.max(r, 0) * cfg.BrushFactor + cfg.BodyRadius)
end

function SnowLifeRules.Brushes(
	horizontal: number,
	above: number,
	radius: number,
	height: number,
	speed: number,
	config: SnowLife.TreeSnowConfig?
): boolean
	local cfg = config or SnowLife.TreeSnow
	local d, y, r, h, s = finite(horizontal), finite(above), finite(radius), finite(height), finite(speed)
	if d == nil or y == nil or r == nil or h == nil or s == nil then
		return false
	end
	if d < 0 or r <= 0 or h <= 0 or s < cfg.MinSpeed then
		return false
	end
	return d <= SnowLifeRules.BrushReach(r, cfg) and y >= -2 and y <= h * 0.9
end

function SnowLifeRules.CooldownReady(now: number, readyAt: number?): boolean
	return readyAt == nil or now >= readyAt
end

-- Quantités d'une bouffée (flocons, poudre) selon le niveau.
function SnowLifeRules.PuffCounts(level: Level, config: SnowLife.TreeSnowConfig?): (number, number)
	local cfg = config or SnowLife.TreeSnow
	if level == "Off" then
		return 0, 0
	end
	local factor = if level == "Reduced" then cfg.ReducedFactor else 1
	return math.max(1, math.floor(cfg.FlakesFull * factor + 0.5)), math.floor(cfg.PowderFull * factor + 0.5)
end

-- Décalage (studs) du tremblement à l'instant `t` (s) : sinusoïde amortie, nulle après `duration`, si les mouvements
-- sont réduits ou en dehors de [0, duration].
function SnowLifeRules.ShakeOffset(t: number, reducedMotion: boolean, config: SnowLife.TreeSnowConfig?): number
	local cfg = config or SnowLife.TreeSnow
	local time = finite(t)
	if reducedMotion or time == nil or time < 0 or time >= cfg.ShakeSeconds then
		return 0
	end
	local decay = 1 - time / cfg.ShakeSeconds
	return cfg.ShakeStuds * decay * math.sin(2 * math.pi * cfg.ShakeHz * time)
end

-- ===== Fumée =====

-- Repère de cheminée de l'Art : `Smoke_<n>` (convention Art Bible §11) ou `Chimney*`.
function SnowLifeRules.IsChimneyMarker(name: unknown): boolean
	if typeof(name) ~= "string" then
		return false
	end
	return string.match(name, "^Smoke_%d+$") ~= nil or string.sub(name, 1, 7) == "Chimney"
end

-- Pièce de cheminée d'un modèle de l'Art SANS repère `Smoke_*` (finitions du 2026-12-11) : nom contenant « chimney »,
-- « cheminee » / « cheminée » ou « stovepipe » (casse ignorée). Le contrôleur pose la fumée au sommet de la plus haute.
function SnowLifeRules.IsChimneyPartName(name: unknown): boolean
	if typeof(name) ~= "string" then
		return false
	end
	local lower = string.lower(name)
	return string.find(lower, "chimney", 1, true) ~= nil
		or string.find(lower, "cheminee", 1, true) ~= nil
		or string.find(lower, "chemin\u{e9}e", 1, true) ~= nil
		or string.find(lower, "stovepipe", 1, true) ~= nil
end

-- Cheminée d'un bâtiment sans repère (2026-12-11) : `hits` = points touchés par des rayons verticaux sur le modèle
-- autour du point estimé (Config SnowLife.Smoke.BuildingChimneys). Sommet = le plus haut ; centre = moyenne (X, Z) des
-- points à moins de `tolerance` de ce sommet (le dessus de la cheminée) ; fumée `lift` studs au-dessus. Aucun point
-- touché : le point estimé (`fallback`), relevé de `lift`. Valeurs non finies ignorées.
function SnowLifeRules.ChimneyPoint(hits: { Vector3 }, fallback: Vector3, lift: number, tolerance: number): Vector3
	local top = -math.huge
	for _, hit in hits do
		if finite(hit.Y) and finite(hit.X) and finite(hit.Z) and hit.Y > top then
			top = hit.Y
		end
	end
	local up = finite(lift) or 0
	if top == -math.huge then
		return fallback + Vector3.new(0, up, 0)
	end
	local sumX, sumZ, n = 0, 0, 0
	for _, hit in hits do
		if finite(hit.Y) and finite(hit.X) and finite(hit.Z) and hit.Y >= top - math.max(tolerance, 0) then
			sumX += hit.X
			sumZ += hit.Z
			n += 1
		end
	end
	return Vector3.new(sumX / n, top + up, sumZ / n)
end

-- Grille de décalages (studs, à plat) autour du point estimé : de -radius à +radius par pas de `step` (au plus 9 x 9).
function SnowLifeRules.ProbeOffsets(radius: number, step: number): { Vector2 }
	local list: { Vector2 } = {}
	if not finite(radius) or not finite(step) or step <= 0 or radius < 0 then
		return { Vector2.zero }
	end
	local n = math.min(math.floor(radius / step), 4)
	for i = -n, n do
		for j = -n, n do
			table.insert(list, Vector2.new(i * step, j * step))
		end
	end
	return list
end

-- Maison du village candidate à la fumée de ChimneySmokeController : vallée du joueur local, réveillée si exigé, et pas
-- déjà fumée par VillageLifeController (`foreign`).
function SnowLifeRules.VillageSmokeEligible(
	ownValley: boolean,
	awake: boolean,
	awakeOnly: boolean,
	foreign: boolean
): boolean
	return ownValley and not foreign and (awake or not awakeOnly)
end

-- Part du « soir » (0 plein jour .. 1 soir et nuit) selon l'heure 0..24 : 0 de 9 h à 16 h, montée de 16 h à 19 h,
-- 1 de 19 h à 6 h, descente de 6 h à 9 h. Heure invalide : 0.
function SnowLifeRules.EveningFactor(clock: number): number
	local c = finite(clock)
	if c == nil then
		return 0
	end
	c = c % 24
	if c >= 9 and c <= 16 then
		return 0
	elseif c > 16 and c < 19 then
		return (c - 16) / 3
	elseif c > 6 and c < 9 then
		return (9 - c) / 3
	end
	return 1
end

-- Débit (particules/s) d'une cheminée allumée.
function SnowLifeRules.SmokeRate(level: Level, evening: number, config: SnowLife.SmokeConfig?): number
	local cfg = config or SnowLife.Smoke
	if level == "Off" then
		return 0
	end
	local e = math.clamp(finite(evening) or 0, 0, 1)
	local rate = cfg.DayRate + (cfg.EveningRate - cfg.DayRate) * e
	return if level == "Reduced" then rate * cfg.ReducedFactor else rate
end

-- Transparence au départ du panache (plus visible le soir).
function SnowLifeRules.SmokeTransparency(evening: number, config: SnowLife.SmokeConfig?): number
	local cfg = config or SnowLife.Smoke
	local e = math.clamp(finite(evening) or 0, 0, 1)
	return cfg.DayTransparency + (cfg.EveningTransparency - cfg.DayTransparency) * e
end

-- Cheminées fumantes au plus selon le niveau.
function SnowLifeRules.SmokeSlots(level: Level, config: SnowLife.SmokeConfig?): number
	local cfg = config or SnowLife.Smoke
	if level == "Off" then
		return 0
	end
	return if level == "Reduced" then cfg.ReducedMaxActive else cfg.MaxActive
end

return table.freeze(SnowLifeRules)
