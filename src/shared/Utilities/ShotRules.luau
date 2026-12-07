--!strict
-- ShotRules : moteur PUR des plans des cinématiques v2 (courbes Coup / Glisse / Dérive / Fixe, plans et coupes franches sur une grille de 0,25 s, ligne et orbite ou spirale autour d'une cible, roulis, angle de vue, secousse, horloge des accessoires avec ralenti et retour de temps, calques à 12 images par seconde, mouvements réduits, contrôles de sécurité des yeux). Propriétaire : lead-luau-developer.
--
-- Origine : DEC-043, DEC-049 ; docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 §1.1 (vocabulaire), §1.5 (règles),
-- §1.6 (besoins) ; docs/reports/point-style-cinematique-2026-12-07.md. Données : Config/CinematicShots. Lecteur :
-- client/Cinematic/SequencePlayer. Testé par tests/unit/CinematicV2.spec. Aucun service, aucune Instance.
--
-- Repères des points (Point) :
--   sujet nommé (ex. "Emile", "Marcel", "Land") : STUDS dans le repère du sujet de la scène (Stage.subjects) :
--     x à sa droite, y vers le haut, z DERRIÈRE lui (z négatif = devant). Position du sujet = ses pieds, au sol.
--   "Valley" : x et z en MÈTRES dans le repère de la vallée (comme Config/ValleyTemplate), y = studs au-dessus du sol.
--   "GameCamera" : caméra de jeu de fin (Stage.gameCamera ; x, y, z = décalage dans son repère, z derrière).
--   "GameFocus" : point regardé par la caméra de jeu (Stage.gameFocus ; x, y, z = décalage monde).
-- Orbite : angle en degrés dans le repère du centre (0 = derrière, 90 = à droite, 180 = devant), rayon et hauteur en
-- studs ; `startPoint` / `endPoint` tirent angle, rayon et hauteur d'un point (l'arrivée garde le sens et l'amplitude
-- demandés : un tour de spirale ne se « raccourcit » jamais).
-- Courbes : Coup = exponentielle sortante, `share` du trajet dans la première fraction `at` de la durée (0,8 en 0,25
-- par défaut) ; Glisse = départ doux (`soft`, 0,2 par défaut) puis freinage quartique, vitesse continue ; Dérive =
-- vitesse constante ; Fixe = immobile.
-- Mouvements réduits (§1.5) : chaque plan devient une image fixe prise à `restAt` (sans roulis, secousse ni poussée
-- d'angle de vue au-delà de cet instant), avec un fondu depuis le noir `reducedFade` si le plan le demande ; le flash
-- devient un fondu de 0,3 s à 40 % ; les textes apparaissent en 2 images (fondu), sans rebond ni rotation. Les coupes
-- franches et les ralentis restent (ce ne sont pas des mouvements de caméra).
--
-- API :
--   ShotRules.Ease(curve, u): number                 -- progression 0..1 du trajet
--   ShotRules.CoupRate(share, at): number            -- raideur k de l'exponentielle (mise en cache)
--   ShotRules.OnGrid(t): boolean ; ShotRules.Frame(t): number (indice d'image à 12 i/s)
--   ShotRules.Resolve(point, stage): Vector3
--   ShotRules.Build(sequence, stage): Built ; ShotRules.Sample(built, t, reduced): CameraFrame
--   ShotRules.CameraCFrame(frame): CFrame ; ShotRules.ClampHeight(position, ground?, minClear, maxAbove): Vector3
--   ShotRules.PropRate(slows, t) ; PropTime(slows, t) ; PropProgress(slows, t, a, b)
--   ShotRules.Overlay(sequence, t, reduced): OverlayState
--   ShotRules.TextFrame(event, t, wordCount, reduced): { WordState }?
--   ShotRules.CutTimes(sequence): { number } ; ShotRules.Check(sequence): { string } (vide = conforme)

export type CurveName = "Coup" | "Glisse" | "Derive" | "Fixe"
export type Curve = { name: CurveName, share: number?, at: number?, soft: number? }
export type Point = { anchor: string, x: number, y: number, z: number }
export type Key = { p: number, v: number } -- valeur v à la progression p (0..1) du mouvement

export type Move = {
	from: number, -- secondes (temps de la cinématique)
	to: number,
	curve: Curve,
	kind: "Line" | "Orbit",
	-- Ligne : points de passage (Catmull-Rom) et points regardés ; `continues` = départ à la fin du mouvement précédent.
	path: { Point }?,
	look: { Point }?,
	continues: boolean?,
	-- Orbite (spirale si le rayon ou la hauteur changent).
	center: Point?,
	lookAt: Point?, -- regard (défaut : le centre)
	fromAngle: number?,
	toAngle: number?,
	fromRadius: number?,
	toRadius: number?,
	fromHeight: number?,
	toHeight: number?,
	startPoint: Point?,
	endPoint: Point?,
	sweep: number?, -- degrés (avec startPoint) ; signe = sens
	roll: { Key }?, -- degrés
	fov: { Key }?, -- degrés ; absent = angle de vue du jeu (Stage.defaultFov)
}

export type Shake = { at: number, duration: number, amplitude: number }

export type Shot = {
	name: string,
	start: number, -- secondes, sur la grille de 0,25 s
	cut: boolean, -- coupe franche au début du plan
	restAt: number, -- mouvements réduits : image fixe prise à cet instant
	reducedFade: number?, -- mouvements réduits : fondu depuis le noir au début du plan (secondes)
	moves: { Move },
	shakes: { Shake }?,
}

export type Slow = { from: number, to: number, rate: number } -- puis retour de temps (ReturnTime) après `to`
export type Flash = { at: number, color: Color3, alpha: number }
export type Gust = { from: number, peak: number, to: number, alpha: number, rise: boolean? }
export type TextStyle = "Words" | "Bounce" -- Mots 12 / Rebond 12
export type TextSlot = "Low" | "High" | "Logo" | "Hint"
export type TextEvent = {
	id: string,
	key: string, -- clé de texte (Strings.Cinematic.<Opening|Notebook>)
	style: TextStyle,
	slot: TextSlot,
	at: number,
	out: number, -- début de la sortie (2 images) ou disparition sèche si cutOut
	cutOut: boolean?,
}
export type BoxKey = { at: number, value: number, glide: boolean? } -- bandes noires (part de l'écran)
export type Cue = { at: number, sound: string }

export type Sequence = {
	id: string,
	seenId: string?,
	duration: number,
	shots: { Shot },
	slows: { Slow },
	flashes: { Flash },
	gusts: { Gust },
	texts: { TextEvent },
	letterbox: { BoxKey },
	cues: { Cue },
	beats: { [string]: number }, -- instants nommés des accessoires (scènes client)
}

export type Stage = {
	subjects: { [string]: CFrame },
	origin: CFrame,
	studsPerMeter: number,
	groundAt: (x: number, z: number) -> number?,
	gameCamera: CFrame,
	gameFocus: Vector3,
	defaultFov: number,
}

export type BuiltMove = {
	move: Move,
	points: { Vector3 },
	looks: { Vector3 },
	center: Vector3,
	frame: CFrame, -- rotation du centre (orbite)
	a0: number,
	a1: number,
	r0: number,
	r1: number,
	h0: number,
	h1: number,
	lookAt: Vector3?,
}

export type BuiltShot = { shot: Shot, moves: { BuiltMove } }

export type Built = {
	sequence: Sequence,
	shots: { BuiltShot },
	defaultFov: number,
}

export type CameraFrame = {
	position: Vector3,
	look: Vector3,
	roll: number, -- degrés
	fov: number,
	shake: Vector3, -- décalage dans le repère de la caméra (studs)
	shotIndex: number,
}

export type OverlayState = {
	letterbox: number,
	flashAlpha: number,
	flashColor: Color3,
	gustAlpha: number,
	gustPhase: number,
	gustRise: boolean,
	fade: number, -- noir 0..1 (fondus des mouvements réduits)
}

export type WordState = { scale: number, rotation: number, alpha: number }

local ShotRules = {}

ShotRules.Fps = 12
ShotRules.Grid = 0.25
ShotRules.ReturnTime = 0.1 -- retour de temps : de la vitesse du ralenti à 100 %
ShotRules.MinRate = 0.25
ShotRules.FlashHold = 1 / 12
ShotRules.FlashFade = 0.15
ShotRules.ReducedFlashTime = 0.3
ShotRules.ReducedFlashAlpha = 0.4
ShotRules.MaxOverlayAlpha = 0.7 -- sécurité des yeux : aucun calque plein écran au-dessus
ShotRules.MaxFlashAlpha = 0.6
ShotRules.MinCutGap = 0.5 -- au plus 2 coupes par seconde
ShotRules.MaxLetterbox = 0.12
-- Rebond 12 : images d'entrée (taille, rotation en degrés), puis 100 % et 0°. Sortie : une image à 70 %, puis rien.
ShotRules.BounceEntry = table.freeze({
	table.freeze({ 1.2, 4 }),
	table.freeze({ 0.92, -2 }),
	table.freeze({ 1.0, 1 }),
})
ShotRules.ExitScale = 0.7

local EPS = 1e-6

-- ===== Courbes =====

local coupCache: { [string]: number } = {}

local function coupShare(k: number, at: number): number
	return (1 - 2 ^ (-k * at)) / (1 - 2 ^ -k)
end

-- Raideur k telle que l'exponentielle sortante (1 - 2^(-k u)) / (1 - 2^(-k)) vaille `share` en u = `at`.
function ShotRules.CoupRate(share: number, at: number): number
	local cacheKey = `{share}|{at}`
	local cached = coupCache[cacheKey]
	if cached then
		return cached
	end
	local low, high = 1e-3, 200
	if share <= at then
		coupCache[cacheKey] = low
		return low
	end
	for _ = 1, 80 do
		local mid = (low + high) / 2
		if coupShare(mid, at) < share then
			low = mid
		else
			high = mid
		end
	end
	local k = (low + high) / 2
	coupCache[cacheKey] = k
	return k
end

function ShotRules.Ease(curve: Curve, u: number): number
	u = math.clamp(u, 0, 1)
	local name = curve.name
	if name == "Fixe" then
		return 0
	elseif name == "Derive" then
		return u
	elseif name == "Glisse" then
		local a = math.clamp(curve.soft or 0.2, 0, 0.9)
		if a <= EPS then
			return 1 - (1 - u) ^ 4
		end
		local d = 1 / ((1 - a) ^ 3 * (1 + a))
		local c = 2 * d * (1 - a) ^ 3 / a
		if u < a then
			return c * u * u
		end
		return 1 - d * (1 - u) ^ 4
	end
	-- Coup
	local k = ShotRules.CoupRate(curve.share or 0.8, curve.at or 0.25)
	return (1 - 2 ^ (-k * u)) / (1 - 2 ^ -k)
end

-- ===== Grille de temps =====

function ShotRules.OnGrid(t: number): boolean
	local steps = t / ShotRules.Grid
	return math.abs(steps - math.floor(steps + 0.5)) < 1e-4
end

-- Indice de l'image à 12 i/s depuis le début d'une animation (0 pour t dans [0, 1/12[).
function ShotRules.Frame(t: number): number
	return math.floor(t * ShotRules.Fps + 1e-4)
end

-- ===== Points =====

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > EPS then f.Unit else Vector3.zAxis
end

local function groundY(stage: Stage, position: Vector3): number
	local y = stage.groundAt(position.X, position.Z)
	return if typeof(y) == "number" and y == y then y else stage.origin.Y
end

-- Repère d'un point (position et rotation) : sujet, vallée (regard vers le haut du versant), caméra de jeu.
local function frameOf(point: Point, stage: Stage): CFrame
	local anchor = point.anchor
	if anchor == "Valley" then
		local s = stage.studsPerMeter
		local p = (stage.origin * CFrame.new(point.x * s, 0, point.z * s)).Position
		local position = Vector3.new(p.X, groundY(stage, p), p.Z)
		local uphill = flat(stage.origin:VectorToWorldSpace(Vector3.zAxis))
		return CFrame.lookAt(position, position + uphill)
	elseif anchor == "GameCamera" then
		return stage.gameCamera
	elseif anchor == "GameFocus" then
		local forward = flat(stage.gameCamera.LookVector)
		return CFrame.lookAt(stage.gameFocus, stage.gameFocus + forward)
	end
	local subject = stage.subjects[anchor]
	if subject == nil then
		-- Sujet absent : repli sur le repère de la vallée (la scène doit fournir tous ses sujets ; voir les tests).
		return CFrame.lookAt(stage.origin.Position, stage.origin.Position + flat(stage.origin.LookVector))
	end
	return subject
end

function ShotRules.Resolve(point: Point, stage: Stage): Vector3
	local anchor = point.anchor
	if anchor == "Valley" then
		return frameOf(point, stage).Position + Vector3.new(0, point.y, 0)
	elseif anchor == "GameFocus" then
		return stage.gameFocus + Vector3.new(point.x, point.y, point.z)
	end
	local cf = frameOf(point, stage)
	return cf.Position + cf.RightVector * point.x + cf.UpVector * point.y - cf.LookVector * point.z
end

-- ===== Construction =====

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- Angle (degrés), rayon et hauteur d'une position dans le repère d'orbite.
local function polar(frame: CFrame, center: Vector3, position: Vector3): (number, number, number)
	local rel = position - center
	local right = flat(frame.RightVector)
	local back = -flat(frame.LookVector)
	local x, z = rel:Dot(right), rel:Dot(back)
	return math.deg(math.atan2(x, z)), math.sqrt(x * x + z * z), rel.Y
end

local function orbitPosition(built: BuiltMove, p: number): Vector3
	local a = math.rad(lerp(built.a0, built.a1, p))
	local r = lerp(built.r0, built.r1, p)
	local h = lerp(built.h0, built.h1, p)
	local right = flat(built.frame.RightVector)
	local back = -flat(built.frame.LookVector)
	return built.center + right * (math.sin(a) * r) + back * (math.cos(a) * r) + Vector3.yAxis * h
end

local function catmull(points: { Vector3 }, p: number): Vector3
	local n = #points
	if n == 0 then
		return Vector3.zero
	elseif n == 1 then
		return points[1]
	elseif n == 2 then
		return points[1]:Lerp(points[2], p)
	end
	local segments = n - 1
	local s = math.clamp(p, 0, 1) * segments
	local i = math.clamp(math.floor(s) + 1, 1, segments)
	local u = s - (i - 1)
	local p1, p2 = points[i], points[i + 1]
	local p0 = points[i - 1] or p1
	local p3 = points[i + 2] or p2
	local u2, u3 = u * u, u * u * u
	return (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u2 + (p1 * 3 - p0 - p2 * 3 + p3) * u3) * 0.5
end

local function poseOf(built: BuiltMove, p: number): (Vector3, Vector3)
	if built.move.kind == "Orbit" then
		return orbitPosition(built, p), built.lookAt or built.center
	end
	return catmull(built.points, p), catmull(built.looks, p)
end

local function buildMove(move: Move, stage: Stage, previous: { position: Vector3, look: Vector3 }?): BuiltMove
	local built: BuiltMove = {
		move = move,
		points = {},
		looks = {},
		center = Vector3.zero,
		frame = CFrame.identity,
		a0 = 0,
		a1 = 0,
		r0 = 0,
		r1 = 0,
		h0 = 0,
		h1 = 0,
		lookAt = nil,
	}
	if move.kind == "Orbit" then
		local centerPoint = move.center or { anchor = "GameFocus", x = 0, y = 0, z = 0 }
		local frame = frameOf(centerPoint, stage)
		local center = ShotRules.Resolve(centerPoint, stage)
		built.frame = frame.Rotation
		built.center = center
		built.lookAt = if move.lookAt then ShotRules.Resolve(move.lookAt, stage) else nil
		local a0, r0, h0 = move.fromAngle or 0, move.fromRadius or 10, move.fromHeight or 5
		if move.startPoint then
			a0, r0, h0 = polar(frame, center, ShotRules.Resolve(move.startPoint, stage))
		end
		local nominal = if move.sweep then a0 + move.sweep else (move.toAngle or a0)
		local a1, r1, h1 = nominal, move.toRadius or r0, move.toHeight or h0
		if move.endPoint then
			local ae, re, he = polar(frame, center, ShotRules.Resolve(move.endPoint, stage))
			-- Même tour que l'angle nominal (sens et amplitude gardés).
			a1 = ae + 360 * math.floor((nominal - ae) / 360 + 0.5)
			r1, h1 = re, he
		end
		built.a0, built.r0, built.h0, built.a1, built.r1, built.h1 = a0, r0, h0, a1, r1, h1
		return built
	end
	if move.continues and previous then
		table.insert(built.points, previous.position)
		table.insert(built.looks, previous.look)
	end
	for _, point in move.path or {} do
		table.insert(built.points, ShotRules.Resolve(point, stage))
	end
	for _, point in move.look or {} do
		table.insert(built.looks, ShotRules.Resolve(point, stage))
	end
	if #built.points == 0 then
		table.insert(built.points, if previous then previous.position else stage.gameCamera.Position)
	end
	if #built.looks == 0 then
		table.insert(built.looks, if previous then previous.look else stage.gameFocus)
	end
	return built
end

function ShotRules.Build(sequence: Sequence, stage: Stage): Built
	local shots: { BuiltShot } = {}
	local previous: { position: Vector3, look: Vector3 }? = nil
	for _, shot in sequence.shots do
		local moves: { BuiltMove } = {}
		for _, move in shot.moves do
			local built = buildMove(move, stage, previous)
			table.insert(moves, built)
			local endP = if move.curve.name == "Fixe" then 0 else 1
			local position, look = poseOf(built, endP)
			previous = { position = position, look = look }
		end
		table.insert(shots, { shot = shot, moves = moves })
	end
	return { sequence = sequence, shots = shots, defaultFov = stage.defaultFov }
end

-- ===== Échantillonnage =====

local function keyValue(keys: { Key }?, p: number, default: number): number
	if keys == nil or #keys == 0 then
		return default
	end
	if p <= keys[1].p then
		return keys[1].v
	end
	for index = 2, #keys do
		local a, b = keys[index - 1], keys[index]
		if p <= b.p then
			local span = math.max(b.p - a.p, EPS)
			local u = math.clamp((p - a.p) / span, 0, 1)
			return lerp(a.v, b.v, u * u * (3 - 2 * u))
		end
	end
	return keys[#keys].v
end

local function shotIndexAt(built: Built, t: number): number
	local index = 1
	for i, entry in built.shots do
		if entry.shot.start <= t + EPS then
			index = i
		end
	end
	return index
end

-- Mouvement actif et sa progression (avant le 1er : départ ; après le dernier : arrivée).
local function moveAt(entry: BuiltShot, t: number): (BuiltMove?, number)
	local moves = entry.moves
	if #moves == 0 then
		return nil, 0
	end
	for _, built in moves do
		local move = built.move
		if t < move.from then
			return built, ShotRules.Ease(move.curve, 0)
		elseif t <= move.to then
			local u = (t - move.from) / math.max(move.to - move.from, EPS)
			return built, ShotRules.Ease(move.curve, u)
		end
	end
	local last = moves[#moves]
	return last, ShotRules.Ease(last.move.curve, 1)
end

local function shakeAt(shakes: { Shake }?, t: number): Vector3
	local total = Vector3.zero
	for _, shake in shakes or {} do
		local u = (t - shake.at) / math.max(shake.duration, EPS)
		if u >= 0 and u <= 1 then
			local amplitude = shake.amplitude * (1 - u)
			total += Vector3.new(math.sin(t * 97) * amplitude, math.sin(t * 71 + 1.3) * amplitude, 0)
		end
	end
	return total
end

function ShotRules.Sample(built: Built, t: number, reduced: boolean): CameraFrame
	local duration = built.sequence.duration
	t = math.clamp(t, 0, duration)
	local index = shotIndexAt(built, t)
	local entry = built.shots[index]
	if entry == nil then
		return {
			position = Vector3.zero,
			look = -Vector3.zAxis,
			roll = 0,
			fov = built.defaultFov,
			shake = Vector3.zero,
			shotIndex = 0,
		}
	end
	local at = if reduced then entry.shot.restAt else t
	local move, p = moveAt(entry, at)
	if move == nil then
		return {
			position = Vector3.zero,
			look = -Vector3.zAxis,
			roll = 0,
			fov = built.defaultFov,
			shake = Vector3.zero,
			shotIndex = index,
		}
	end
	local position, look = poseOf(move, p)
	return {
		position = position,
		look = look,
		roll = if reduced then 0 else keyValue(move.move.roll, p, 0),
		fov = keyValue(move.move.fov, p, built.defaultFov),
		shake = if reduced then Vector3.zero else shakeAt(entry.shot.shakes, t),
		shotIndex = index,
	}
end

-- Repère de la caméra : regard, secousse (repère caméra), puis roulis. Regard vertical : axe « haut » de repli.
function ShotRules.CameraCFrame(frame: CameraFrame): CFrame
	local direction = frame.look - frame.position
	if direction.Magnitude < EPS then
		direction = -Vector3.zAxis
	end
	local unit = direction.Unit
	local up = if math.abs(unit.Y) > 0.9999 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(frame.position, frame.position + unit, up)
		* CFrame.new(frame.shake)
		* CFrame.Angles(0, 0, math.rad(frame.roll))
end

-- Caméra entre sol + minClear et sol + maxAbove (sol inconnu : inchangée).
function ShotRules.ClampHeight(position: Vector3, ground: number?, minClear: number, maxAbove: number): Vector3
	if ground == nil or ground ~= ground then
		return position
	end
	return Vector3.new(position.X, math.clamp(position.Y, ground + minClear, ground + maxAbove), position.Z)
end

-- ===== Horloge des accessoires (ralenti, retour de temps) =====

function ShotRules.PropRate(slows: { Slow }, t: number): number
	for _, slow in slows do
		if t >= slow.from and t < slow.to then
			return slow.rate
		end
		local back = t - slow.to
		if back >= 0 and back < ShotRules.ReturnTime then
			return slow.rate + (1 - slow.rate) * back / ShotRules.ReturnTime
		end
	end
	return 1
end

-- Temps des accessoires : intégrale de la vitesse depuis 0 (fenêtres sans chevauchement : Check).
function ShotRules.PropTime(slows: { Slow }, t: number): number
	local deficit = 0
	local r = ShotRules.ReturnTime
	for _, slow in slows do
		local inside = math.clamp(t, slow.from, slow.to) - slow.from
		deficit += (1 - slow.rate) * inside
		local x = math.clamp(t - slow.to, 0, r)
		deficit += (1 - slow.rate) * (x - x * x / (2 * r))
	end
	return t - deficit
end

-- Progression 0..1 d'une action d'accessoire calée entre deux instants RÉELS a et b (ralentie à l'intérieur).
function ShotRules.PropProgress(slows: { Slow }, t: number, a: number, b: number): number
	local pa, pb = ShotRules.PropTime(slows, a), ShotRules.PropTime(slows, b)
	if pb - pa <= EPS then
		return if t >= b then 1 else 0
	end
	return math.clamp((ShotRules.PropTime(slows, t) - pa) / (pb - pa), 0, 1)
end

-- ===== Calques =====

local function letterboxAt(keys: { BoxKey }, t: number): number
	local value = 0
	for index, key in keys do
		if t >= key.at then
			value = key.value
		else
			if key.glide and index > 1 then
				local previous = keys[index - 1]
				local span = math.max(key.at - previous.at, EPS)
				local u = math.clamp((t - previous.at) / span, 0, 1)
				return lerp(previous.value, key.value, u * u * (3 - 2 * u))
			end
			return value
		end
	end
	return value
end

function ShotRules.Overlay(sequence: Sequence, t: number, reduced: boolean): OverlayState
	local state: OverlayState = {
		letterbox = letterboxAt(sequence.letterbox, t),
		flashAlpha = 0,
		flashColor = Color3.new(0, 0, 0),
		gustAlpha = 0,
		gustPhase = 0,
		gustRise = false,
		fade = 0,
	}
	for _, flash in sequence.flashes do
		local dt = t - flash.at
		local alpha = 0
		if reduced then
			local half = ShotRules.ReducedFlashTime / 2
			if dt >= 0 and dt <= 2 * half then
				alpha = math.min(flash.alpha, ShotRules.ReducedFlashAlpha) * (1 - math.abs(dt - half) / half)
			end
		elseif dt >= 0 and dt < ShotRules.FlashHold then
			alpha = flash.alpha
		elseif dt >= ShotRules.FlashHold and dt < ShotRules.FlashHold + ShotRules.FlashFade then
			alpha = flash.alpha * (1 - (dt - ShotRules.FlashHold) / ShotRules.FlashFade)
		end
		if alpha > state.flashAlpha then
			state.flashAlpha = math.min(alpha, ShotRules.MaxOverlayAlpha)
			state.flashColor = flash.color
		end
	end
	for _, gust in sequence.gusts do
		if t >= gust.from and t <= gust.to then
			local alpha = if t <= gust.peak
				then gust.alpha * (t - gust.from) / math.max(gust.peak - gust.from, EPS)
				else gust.alpha * (gust.to - t) / math.max(gust.to - gust.peak, EPS)
			if alpha > state.gustAlpha then
				state.gustAlpha = math.clamp(alpha, 0, ShotRules.MaxOverlayAlpha)
				state.gustPhase = (t - gust.from) / math.max(gust.to - gust.from, EPS)
				state.gustRise = gust.rise == true
			end
		end
	end
	if reduced then
		for _, shot in sequence.shots do
			local fade = shot.reducedFade
			if fade and fade > 0 and t >= shot.start and t < shot.start + fade then
				state.fade = math.max(state.fade, 1 - (t - shot.start) / fade)
			end
		end
	end
	return state
end

local HIDDEN: WordState = table.freeze({ scale = 0, rotation = 0, alpha = 0 })

-- États des mots d'un texte à l'instant t (nil = rien à l'écran). Rebond 12 : un seul bloc ; Mots 12 : un mot par image.
function ShotRules.TextFrame(event: TextEvent, t: number, wordCount: number, reduced: boolean): { WordState }?
	if t < event.at then
		return nil
	end
	local count = math.max(wordCount, 1)
	local words: { WordState } = {}
	if t >= event.out then
		if event.cutOut then
			return nil
		end
		if ShotRules.Frame(t - event.out) >= 1 then
			return nil
		end
		for _ = 1, count do
			table.insert(
				words,
				if reduced
					then { scale = 1, rotation = 0, alpha = 0.5 }
					else { scale = ShotRules.ExitScale, rotation = 0, alpha = 1 }
			)
		end
		return words
	end
	for index = 1, count do
		local start = event.at
		if event.style == "Words" and not reduced then
			start += (index - 1) / ShotRules.Fps
		end
		if t < start then
			table.insert(words, HIDDEN)
		else
			local frame = ShotRules.Frame(t - start)
			if reduced then
				table.insert(words, { scale = 1, rotation = 0, alpha = if frame == 0 then 0.5 else 1 })
			else
				local entry = ShotRules.BounceEntry[frame + 1]
				if entry then
					table.insert(words, { scale = entry[1], rotation = entry[2], alpha = 1 })
				else
					table.insert(words, { scale = 1, rotation = 0, alpha = 1 })
				end
			end
		end
	end
	return words
end

-- ===== Contrôles (tests ; aucune exécution en jeu) =====

function ShotRules.CutTimes(sequence: Sequence): { number }
	local cuts: { number } = {}
	for _, shot in sequence.shots do
		if shot.cut and shot.start > EPS then
			table.insert(cuts, shot.start)
		end
	end
	table.sort(cuts)
	return cuts
end

local function isWhitish(color: Color3): boolean
	local low = math.min(color.R, color.G, color.B)
	local high = math.max(color.R, color.G, color.B)
	return low > 0.85 or high - low < 0.15
end

function ShotRules.Check(sequence: Sequence): { string }
	local problems: { string } = {}
	local function problem(text: string)
		table.insert(problems, `[{sequence.id}] {text}`)
	end
	if not (sequence.duration > 0) then
		problem("durée nulle")
	end
	local shots = sequence.shots
	if #shots == 0 or math.abs(shots[1].start) > EPS then
		problem("le premier plan doit commencer à 0")
	end
	for index, shot in shots do
		local stop = if shots[index + 1] then shots[index + 1].start else sequence.duration
		if not ShotRules.OnGrid(shot.start) then
			problem(`plan {shot.name} hors de la grille de 0,25 s ({shot.start})`)
		end
		if stop <= shot.start then
			problem(`plan {shot.name} vide ou mal ordonné`)
		end
		if shot.restAt < shot.start - EPS or shot.restAt > stop + EPS then
			problem(`plan {shot.name} : restAt hors du plan`)
		end
		if #shot.moves == 0 then
			problem(`plan {shot.name} sans mouvement`)
		end
		local last = shot.start
		for _, move in shot.moves do
			if move.from < last - EPS or move.to < move.from or move.to > stop + EPS then
				problem(`plan {shot.name} : mouvement {move.from}-{move.to} hors du plan ou chevauchant`)
			end
			last = move.to
			if move.kind == "Line" and not move.continues and #(move.path or {}) == 0 then
				problem(`plan {shot.name} : ligne sans point`)
			end
		end
	end
	local cuts = ShotRules.CutTimes(sequence)
	for index = 2, #cuts do
		if cuts[index] - cuts[index - 1] < ShotRules.MinCutGap - EPS then
			problem(`plus de 2 coupes par seconde ({cuts[index - 1]} et {cuts[index]})`)
		end
	end
	if #sequence.flashes > 1 then
		problem("plus d'un flash coloré")
	end
	for _, flash in sequence.flashes do
		if flash.alpha > ShotRules.MaxFlashAlpha + EPS then
			problem(`flash au-dessus de {ShotRules.MaxFlashAlpha * 100} %`)
		end
		if isWhitish(flash.color) then
			problem("flash blanc ou sans couleur")
		end
	end
	for _, gust in sequence.gusts do
		if gust.alpha > ShotRules.MaxOverlayAlpha + EPS then
			problem("rafale au-dessus de 70 %")
		end
		if not (gust.from <= gust.peak and gust.peak <= gust.to) then
			problem("rafale mal ordonnée")
		end
	end
	local sorted = table.clone(sequence.slows)
	table.sort(sorted, function(a, b)
		return a.from < b.from
	end)
	for index, slow in sorted do
		if slow.rate < ShotRules.MinRate - EPS or slow.rate > 1 then
			problem(`ralenti hors de 25-100 % ({slow.rate})`)
		end
		if slow.to <= slow.from then
			problem("ralenti vide")
		end
		local nextSlow = sorted[index + 1]
		if nextSlow and nextSlow.from < slow.to + ShotRules.ReturnTime - EPS then
			problem(`ralentis qui se chevauchent ({slow.from} et {nextSlow.from})`)
		end
	end
	-- Une seule ligne de texte à la fois ; l'indice de touche (slot Hint) est à part.
	local texts: { TextEvent } = {}
	for _, text in sequence.texts do
		if text.out <= text.at then
			problem(`texte {text.id} : sortie avant l'entrée`)
		end
		if text.slot ~= "Hint" then
			table.insert(texts, text)
		end
	end
	table.sort(texts, function(a, b)
		return a.at < b.at
	end)
	for index, text in texts do
		local following = texts[index + 1]
		local exitEnd = text.out + (if text.cutOut then 0 else 1 / ShotRules.Fps)
		if following and following.at < exitEnd - EPS then
			problem(`deux lignes de texte à l'écran ({text.id}, {following.id})`)
		end
	end
	for _, key in sequence.letterbox do
		if key.value < 0 or key.value > ShotRules.MaxLetterbox + EPS then
			problem("bandes noires hors de 0-12 %")
		end
	end
	return problems
end

return table.freeze(ShotRules)
