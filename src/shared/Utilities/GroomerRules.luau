--!strict
-- GroomerRules : règles PURES de la conduite de la dameuse (trajet le long de la piste, intention « avancer » à durée limitée, vitesse plafonnée, tronçons damés, sortie du garage, point de descente du joueur). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement), testé par tests/unit/Groomer.spec.
-- Référence : GDD v1.3 §10.2, critères §10.8 n° 2, 3, 14 et 15. Valeurs : Config/Economy.Groomer, Economy.Snow.
-- Appliqué par GroomerService (serveur, AUTORITÉ) : le client n'envoie que « j'appuie / je lâche l'accélérateur » et
-- un décalage latéral visuel (-1..1). Aucune vitesse, position ni tronçon venant du client n'est lu.
--
-- Déroulé d'un passage (GDD : « 10 s (monter, sortir du garage) + longueur / 6 m/s ») :
--   Boarding : Economy.Groomer.BoardSeconds ; la dameuse sort du garage et rejoint le bas de la piste (automatique,
--              l'accélérateur n'a pas d'effet) ;
--   Driving  : tant que l'intention « avancer » est valide (renouvelée au plus tard toutes les ThrottleHoldSeconds),
--              la dameuse MONTE le long du tracé à Economy.Groomer.SpeedMps, sur rails (sans physique) ; relâcher =
--              arrêt immédiat. La progression d'un pas est bornée par la durée RÉELLE écoulée côté serveur (et par
--              MaxStepSeconds) : spammer l'intention ne fait jamais aller plus vite (critère 15) ;
--   Done     : en haut de la piste, tous les tronçons sont damés ; retour au garage après FinishSeconds.
-- Tronçons : ceux de SnowRules (Economy.Snow.SectionLength, indice 1 = départ de la piste, en HAUT). La dameuse part
-- du BAS : un tronçon passe à Snow.Groomed quand elle l'a entièrement traversé (son bord amont atteint). Quitter à
-- mi-chemin garde les tronçons déjà damés (ils sont écrits au fur et à mesure par SlopeService).

local BuildGeometry = require(script.Parent.BuildGeometry)
local Economy = require(script.Parent.Parent.Config.Economy)
local SnowRules = require(script.Parent.SnowRules)
local World = require(script.Parent.Parent.Config.World)

local GROOMER = Economy.Groomer
local SECTION = Economy.Snow.SectionLength
local EPSILON = 1e-9

export type Phase = "Boarding" | "Driving" | "Done"

-- Trajet de la dameuse : du BAS de la piste (index 1) vers le HAUT, repère local de la vallée.
export type Path = {
	points: { Vector2 },
	heights: { number }, -- hauteur MONDE mesurée par le serveur sous chaque point
	cumulative: { number }, -- distance le long du trajet depuis le bas (m), cumulative[#points] = total
	total: number, -- m (= longueur de la piste mesurée par SlopeRules)
}

-- État d'un passage (serveur). Temps en secondes (horloge serveur, os.clock()).
export type Drive = {
	phase: Phase,
	startedAt: number,
	boardEnd: number,
	progress: number, -- m parcourus depuis le bas (0..total)
	total: number,
	sectionCount: number,
	passed: number, -- tronçons entièrement traversés depuis le bas (0..sectionCount)
	throttleUntil: number, -- l'accélérateur est tenu jusqu'à cet instant (0 = relâché)
	lateral: number, -- -1..1, décalage latéral visuel
	lastStep: number,
	doneAt: number?,
	speedBonus: number?, -- 2026-12-08 : arbre « GroomerSpeed » (0..0,25), +x % de vitesse
}

local GroomerRules = {}

GroomerRules.ThrottleHoldSeconds = 0.5 -- une intention « avancer » tient l'accélérateur au plus 0,5 s
GroomerRules.ResendSeconds = 0.2 -- le client renvoie l'intention toutes les 0,2 s tant qu'il maintient
GroomerRules.MaxStepSeconds = 0.25 -- un pas serveur n'avance jamais de plus de 0,25 s de conduite (saccade)
GroomerRules.FinishSeconds = 2.5 -- pause en haut de la piste (« Piste damée ! ») avant le retour au garage
GroomerRules.ExitClearance = 6 -- studs devant l'ouverture du garage où le joueur est reposé
GroomerRules.HalfWidth = 6.5 -- demi-largeur de la dameuse greybox (studs, échelle du kit)
GroomerRules.SpeedMps = GROOMER.SpeedMps
GroomerRules.BoardSeconds = GROOMER.BoardSeconds

local function unitOr(v: Vector2, fallback: Vector2): Vector2
	if v.Magnitude < 1e-6 or v.X ~= v.X or v.Y ~= v.Y then
		return fallback
	end
	return v.Unit
end

-- ===== Intention du client =====

-- Arguments de la Remote GroomerDrive : (throttle: boolean, lateral: nombre fini dans -1..1). Rien d'autre.
function GroomerRules.IsValidDrive(throttle: unknown, lateral: unknown): boolean
	return typeof(throttle) == "boolean"
		and typeof(lateral) == "number"
		and lateral == lateral
		and lateral >= -1
		and lateral <= 1
end

-- ===== Damage de nuit (retour PS5 du créateur, 2026-12-08 : « on dame pendant qu'il y a les skieurs, pas RP ») =====
-- Comme dans une vraie station, la dameuse ne sort que la NUIT (phase "Night" de DayCycleRules, 5 min sur 20) ; refus
-- "Daytime" le jour. Pendant le passage, les remontées de la station du joueur cessent d'embarquer
-- (VisitorRules : env.liftsPaused) : la piste se vide derrière les derniers skieurs, aucun nouveau ne monte.

-- La dameuse peut-elle partir dans la phase `phase` du cycle (Types/Alpha.DayPhase) ?
function GroomerRules.CanStartIn(phase: string): boolean
	return phase == "Night"
end

-- ===== Choix de la piste (2026-12-08, mission 7.2 « toutes les pistes damées » ; extrait en U0-B) =====

-- Piste candidate (SlopeService : pistes VALIDES avec neige et modèle). mean = neige moyenne 0..100, length en m.
export type SlopeCandidate = { id: number, mean: number, length: number }

GroomerRules.PickTolerance = 0.01 -- écart de neige moyenne en dessous duquel deux pistes sont à égalité

-- Piste que la prochaine sortie de la dameuse prend : la MOINS damée (neige moyenne la plus basse) ; à égalité
-- (PickTolerance), la plus longue ; à égalité encore, la première de la liste (ordre de la station). nil si vide.
-- Chaque sortie dame donc une piste différente, jusqu'à ce que toutes soient au même niveau.
function GroomerRules.PickSlope(candidates: { SlopeCandidate }): number?
	local bestId: number? = nil
	local bestMean, bestLength = math.huge, 0
	for _, candidate in candidates do
		local mean = if candidate.mean == candidate.mean then candidate.mean else 0
		local length = if candidate.length == candidate.length then candidate.length else 0
		local tied = math.abs(mean - bestMean) <= GroomerRules.PickTolerance
		if bestId == nil or (mean < bestMean and not tied) or (tied and length > bestLength) then
			bestId, bestMean, bestLength = candidate.id, mean, length
		end
	end
	return bestId
end

-- ===== Trajet =====

-- Trajet du bas vers le haut à partir des échantillons de la mesure serveur (SlopeRules : du départ en haut à
-- l'arrivée en bas, hauteurs monde). Distances 3D converties en mètres puis recalées sur `lengthMeters` (même
-- découpage en tronçons que SnowRules). nil si moins de 2 échantillons ou longueur invalide.
function GroomerRules.BuildPath(samples: { Vector2 }, heights: { number }, lengthMeters: number): Path?
	local count = #samples
	if count < 2 or #heights < count or not (lengthMeters > 0) then
		return nil
	end
	local points: { Vector2 } = table.create(count)
	local ys: { number } = table.create(count)
	for index = 1, count do
		points[index] = samples[count - index + 1]
		ys[index] = heights[count - index + 1]
	end
	local raw: { number } = table.create(count, 0)
	for index = 2, count do
		local flat = (points[index] - points[index - 1]).Magnitude
		local rise = ys[index] - ys[index - 1]
		raw[index] = raw[index - 1] + math.sqrt(flat * flat + rise * rise) / World.StudsPerMeter
	end
	local scale = if raw[count] > EPSILON then lengthMeters / raw[count] else 0
	local cumulative: { number } = table.create(count, 0)
	for index = 2, count do
		cumulative[index] = if scale > 0 then raw[index] * scale else lengthMeters * (index - 1) / (count - 1)
	end
	cumulative[count] = lengthMeters
	return { points = points, heights = ys, cumulative = cumulative, total = lengthMeters }
end

-- Position (plan local), hauteur interpolée et direction de montée (unitaire) à `meters` du bas.
function GroomerRules.PoseAt(path: Path, meters: number): (Vector2, number, Vector2)
	local points, cumulative = path.points, path.cumulative
	local s = math.clamp(if meters == meters then meters else 0, 0, path.total)
	local index = 2
	while index < #points and cumulative[index] < s do
		index += 1
	end
	local a, b = points[index - 1], points[index]
	local span = cumulative[index] - cumulative[index - 1]
	local t = if span > EPSILON then math.clamp((s - cumulative[index - 1]) / span, 0, 1) else 0
	local height = path.heights[index - 1] + (path.heights[index] - path.heights[index - 1]) * t
	return a:Lerp(b, t), height, unitOr(b - a, Vector2.new(0, 1))
end

-- ===== Passage =====

function GroomerRules.SectionCount(lengthMeters: number): number
	return SnowRules.SectionCount(lengthMeters)
end

function GroomerRules.NewDrive(lengthMeters: number, now: number, speedBonus: number?): Drive
	return {
		speedBonus = math.clamp(speedBonus or 0, 0, 0.25),
		phase = "Boarding",
		startedAt = now,
		boardEnd = now + GROOMER.BoardSeconds,
		progress = 0,
		total = lengthMeters,
		sectionCount = SnowRules.SectionCount(lengthMeters),
		passed = 0,
		throttleUntil = 0,
		lateral = 0,
		lastStep = now,
		doneAt = nil,
	}
end

-- Intention du client (déjà validée par IsValidDrive) : maintenir (renouvelle l'accélérateur pour
-- ThrottleHoldSeconds) ou relâcher (arrêt immédiat). Ne fait JAMAIS avancer la dameuse : seul Step le fait.
function GroomerRules.Intent(drive: Drive, now: number, throttle: boolean, lateral: number)
	drive.throttleUntil = if throttle then now + GroomerRules.ThrottleHoldSeconds else 0
	drive.lateral = math.clamp(lateral, -1, 1)
end

-- Tronçons entièrement traversés depuis le bas quand la dameuse est à `progress` m du bas.
function GroomerRules.PassedCount(sectionCount: number, total: number, progress: number): number
	local fromTop = math.max(0, total - progress)
	local ahead = math.clamp(math.ceil(fromTop / SECTION - EPSILON), 0, sectionCount)
	return sectionCount - ahead
end

-- Indices (1 = haut) des tronçons passés de `fromPassed` à `toPassed` tronçons traversés depuis le bas.
function GroomerRules.NewSections(sectionCount: number, fromPassed: number, toPassed: number): { number }
	local list: { number } = {}
	for passed = fromPassed + 1, toPassed do
		table.insert(list, sectionCount - passed + 1)
	end
	return list
end

-- Avance le passage jusqu'à `now` (horloge serveur). Renvoie les indices des tronçons nouvellement damés.
-- Vitesse plafonnée : progression <= SpeedMps x durée pendant laquelle l'accélérateur était tenu, bornée par
-- MaxStepSeconds par pas ; rien pendant Boarding ni après Done.
function GroomerRules.Step(drive: Drive, now: number): { number }
	if drive.phase == "Done" then
		drive.lastStep = now
		return {}
	end
	if drive.phase == "Boarding" then
		if now < drive.boardEnd then
			drive.lastStep = now
			return {}
		end
		drive.phase = "Driving"
		drive.lastStep = drive.boardEnd
	end
	local from = math.max(drive.lastStep, drive.boardEnd)
	local to = math.min(now, drive.throttleUntil)
	local dt = math.clamp(to - from, 0, GroomerRules.MaxStepSeconds)
	drive.lastStep = math.max(drive.lastStep, now)
	if dt > 0 then
		local speed = GROOMER.SpeedMps * (1 + (drive.speedBonus or 0))
		drive.progress = math.min(drive.total, drive.progress + dt * speed)
	end
	local passed = GroomerRules.PassedCount(drive.sectionCount, drive.total, drive.progress)
	local groomed = GroomerRules.NewSections(drive.sectionCount, drive.passed, passed)
	drive.passed = passed
	if drive.progress >= drive.total - EPSILON then
		drive.progress = drive.total
		drive.phase = "Done"
		drive.doneAt = now
	end
	return groomed
end

-- Accélérateur tenu à cet instant ?
function GroomerRules.IsThrottling(drive: Drive, now: number): boolean
	return drive.phase == "Driving" and now < drive.throttleUntil
end

-- Avancement affiché (« Piste damée 45 % ») : 0..1.
function GroomerRules.Progress(drive: Drive): number
	return if drive.total > 0 then math.clamp(drive.progress / drive.total, 0, 1) else 0
end

-- Fin du passage (pause « Piste damée ! » écoulée) ?
function GroomerRules.IsFinished(drive: Drive, now: number): boolean
	return drive.phase == "Done" and now >= (drive.doneAt or now) + GroomerRules.FinishSeconds
end

-- ===== Lissage côté client (2026-12-08 ; U0-B : aussi pour les dameuses des autres joueurs) =====

GroomerRules.SmoothRate = 10 -- 1/s : ~0,1 s de retard visuel de la copie locale
GroomerRules.SmoothSnap = 40 -- studs : au-delà, la copie se recale d'un coup (téléportation, 1re image)

-- Pose suivante de la copie locale : rejoint `target` (pose reçue du serveur) en douceur, indépendamment de la
-- cadence d'images ; recalée d'un coup sans pose précédente, au-delà de SmoothSnap ou si `dt` est absurde.
function GroomerRules.SmoothPose(pose: CFrame?, target: CFrame, dt: number): CFrame
	if pose == nil or dt ~= dt or dt < 0 or (pose.Position - target.Position).Magnitude > GroomerRules.SmoothSnap then
		return target
	end
	return pose:Lerp(target, 1 - math.exp(-GroomerRules.SmoothRate * math.min(dt, 1)))
end

-- Durée d'un passage complet, accélérateur tenu (GDD : 63 s pour 316 m). U0-B (P10) : `speedBonus` = bonus de vitesse
-- de l'arbre (GroomerSpeed), borné comme NewDrive (0..0,25) ; absent : 0.
function GroomerRules.ExpectedSeconds(lengthMeters: number, speedBonus: number?): number
	local bonus = math.clamp(if speedBonus == speedBonus then speedBonus or 0 else 0, 0, 0.25)
	return GROOMER.BoardSeconds + lengthMeters / (GROOMER.SpeedMps * (1 + bonus))
end

-- ===== Sortie du garage et descente du joueur =====

-- Direction « avant » (ouverture) d'un objet posé : -Z local du modèle, tournée de son orientation.
function GroomerRules.FrontDirection(turn: number): Vector2
	return BuildGeometry.Rotate(Vector2.new(0, -1), BuildGeometry.YawOf(turn))
end

-- Pose pendant la sortie du garage (t = 0..1 de Boarding) : de la place de parking (`from`, regard `fromDir`) au
-- bas de la piste (`to`, regard vers l'amont `toDir`), mouvement adouci ; le regard suit le trajet puis s'aligne.
function GroomerRules.BoardingPose(
	from: Vector2,
	fromDir: Vector2,
	to: Vector2,
	toDir: Vector2,
	t: number
): (Vector2, Vector2)
	local clamped = math.clamp(if t == t then t else 1, 0, 1)
	local eased = clamped * clamped * (3 - 2 * clamped)
	local travel = unitOr(to - from, toDir)
	local function blend(a: Vector2, b: Vector2, w: number): Vector2
		return unitOr(a:Lerp(b, math.clamp(w, 0, 1)), b)
	end
	local direction = blend(unitOr(fromDir, travel), travel, clamped / 0.15)
	direction = blend(direction, unitOr(toDir, travel), (clamped - 0.7) / 0.3)
	return from:Lerp(to, eased), direction
end

-- Point où le joueur est reposé en quittant la dameuse : ExitClearance studs devant l'ouverture du garage (hors de
-- son emprise). Le serveur le passe ensuite à ConstructionRules.FindSpawnPoint (aucun objet à moins de
-- World.AvatarClearance, terrain présent) : aucun avatar coincé dans le garage (critère 14).
function GroomerRules.ExitPoint(center: Vector2, depth: number, turn: number): Vector2
	return center + GroomerRules.FrontDirection(turn) * (depth / 2 + GroomerRules.ExitClearance)
end

-- Décalage latéral visuel (stick gauche) en studs, borné pour que la dameuse reste sur le ruban de `ribbonWidth`.
function GroomerRules.LateralOffset(lateral: number, ribbonWidth: number): number
	local room = math.max(0, ribbonWidth / 2 - GroomerRules.HalfWidth - 1)
	return math.clamp(if lateral == lateral then lateral else 0, -1, 1) * room
end

return table.freeze(GroomerRules)
