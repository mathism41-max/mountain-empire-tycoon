--!strict
-- HeritageCinematicRules : règles PURES de la cinématique « L'héritage d'Émile » v2 (DEC-109) : horloge calée sur la musique avec repli, pistes et volumes, transitions (noir ou voile), plans fixes et avancée lente, étalonnages, gestes (aller-retour, pose tenue), coup de clé et respiration, bandes noires et format simulé, sous-titres tapés à la machine, niveau de particules, indication « passer », maintien pour passer, options de débogage. Propriétaire : lead-luau-developer.
--
-- Aucune Instance, aucun service : tout est testé par tests/unit/HeritageCinematic.spec. Données : Config/HeritageCinematic.
-- Lecteur : client/Cinematic/HeritagePlayer (et ses modules client/Cinematic/Heritage).
--
-- Horloge (risque 1) : la caméra suit la musique (TimePosition), jamais l'inverse.
-- - Son prêt et qui avance : temps de la cinématique = temps de la piste active (jamais en arrière : une image tenue).
-- - Son en avance sur l'image (saccade du jeu) : l'image le rattrape.
-- - Son en retard de plus de ResyncSeconds : l'image continue sur l'horloge interne et demande le recalage du son.
-- - Son absent, pas prêt, fini, ou bloqué plus de StallSeconds : horloge interne (pas plafonné à MaxStep).
--
-- API :
--   Rules.ClockNew(now, t0?) ; Rules.ClockStep(state, now, audioT?, cfg): (t, source, resync)
--   Rules.TrackAt(tracks, t) ; Rules.TrackTime(track, timePosition) ; Rules.TrackEnvelope(track, t, joinedAt?)
--   Rules.DuckFactor(ducks, t) ; Rules.FirstTrackFrom(tracks, t)
--   Rules.CoverAt(transitions, t): (alpha, index?)       -- noir ou voile 0..1 et la transition en cours
--   Rules.ShotIndexAt(shots, t) ; Rules.ShotStart(shots, code) ; Rules.PushU(shot, t)
--   Rules.GradeAt(keys, t) ; Rules.LerpGrade(a, b, alpha) ; Rules.LerpClock(a, b, alpha) ; Rules.Ramp(t, a, b)
--   Rules.GesturePose(entries, animations, t): (index?, animTime) ; Rules.PlaysOf(plays, actor)
--   Rules.Published(animations, gesture): boolean      -- animation Blender publiée (assetId entier > 0)
--   Rules.BoltPlays(bolt, animations): { Play }?       -- Steve jeune, serrage Blender puis geste After (s'il est publié)
--   Rules.FoleyMuted(foley, bolt, animations): { [number]: boolean } -- cliquets tus pendant le geste After
--   Rules.StrokeAngle(stroke, t) ; Rules.BreathAngle(t, amplitude, period)
--   Rules.Letterbox(aspect, framing) ; Rules.SimulatedFov(fov, screenAspect, targetAspect)
--   Rules.AspectBars(screenAspect, targetAspect?): (side, top) -- part de la largeur / hauteur de chaque bande
--   Rules.TypeSchedule(text, rate, pause): Schedule ; Rules.TypeVisible(schedule, elapsed): number
--   Rules.TypeClicksBetween(schedule, a, b): number ; Rules.SubtitleAlpha(t, at, out, fade): (band, text)
--   Rules.Tier(preset?, perf, post?, quality?) ; Rules.HintAlpha(now, lastInput, seconds, fade)
--   Rules.TextAlpha(t, at, out, fade) ; Rules.HoldStep(heldSince?, down, now, hold)
--   Rules.ParseOptions(raw, aspects, shotCount): Options
--   Rules.FoleyHitState(at, t, late): ("Wait" | "Play" | "Missed", offset) ; Rules.FoleyTail(elapsed, length?, fadeOut?)
--   Rules.FoleyEnvelope(keys, t): number ; Rules.FoleyBusFactor(bus, effects, ambience): number
--   Rules.BoltFacing(rootLook, head, bolt): (facing, corrected) ; Rules.BoltCamera(head, bolt, facing, yaw, cfg, aspect,
--   safeWidth): (CFrame, fov) ; Rules.QueueSlot(queue, index, templates): (offset, appearance, phase)

local HeritageCinematic = require(script.Parent.Parent.Config.HeritageCinematic)

type Track = HeritageCinematic.Track
type Duck = HeritageCinematic.Duck
type Grade = HeritageCinematic.Grade
type GradeKey = HeritageCinematic.GradeKey
type Transition = HeritageCinematic.Transition
type Shot = HeritageCinematic.Shot
type FramingConfig = HeritageCinematic.FramingConfig
type Play = HeritageCinematic.Play
type Animation = HeritageCinematic.Animation
type Stroke = HeritageCinematic.Stroke
type TierName = HeritageCinematic.TierName
type FoleyKey = HeritageCinematic.FoleyKey
type FoleyBus = HeritageCinematic.FoleyBus

export type ClockSource = "Music" | "Internal"
export type ClockState = {
	t: number,
	lastNow: number,
	lastAudio: number?,
	lastAudioChange: number,
}
export type ClockConfig = { ResyncSeconds: number, StallSeconds: number, MaxStep: number }

export type Options = {
	skipAt: number?, -- plan 1..6 : « passer » demandé au début de ce plan (+0,5 s)
	slowAudio: boolean, -- la musique n'est déclarée prête qu'après SlowAudioDelay s
	aspect: number?, -- format simulé (bandes noires) : largeur / hauteur
	aspectName: string?,
	replay: boolean, -- revoir (journal d'Émile) : rien n'est envoyé au serveur
	short: boolean, -- version courte (plans 5 et 6)
	anims: boolean, -- débogage : animations publiées au lieu des poses tenues
	-- débogage (2026-12-12) : copie locale du téléski restauré sur la ligne fixe (celle du nouveau début, avant que le
	-- téléski soit accordé), même si le joueur a déjà son téléski (caché pendant toute la cinématique)
	standIn: boolean,
}

-- Lettres d'un sous-titre : times[i] = instant (depuis le début de la frappe) où la i-e lettre apparaît ;
-- clicks[i] = vrai si elle fait un clic (pas les espaces ni la ponctuation).
export type Schedule = { count: number, times: { number }, clicks: { boolean }, duration: number }

local Rules = {}

local EPS = 1e-6
local LATE_FADE = 0.5 -- secondes : fondu d'entrée d'une musique arrivée en retard

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- ===== Horloge (risque 1) =====

function Rules.ClockNew(now: number, t0: number?): ClockState
	return { t = t0 or 0, lastNow = now, lastAudio = nil, lastAudioChange = now }
end

function Rules.ClockStep(
	state: ClockState,
	now: number,
	audioT: number?,
	cfg: ClockConfig
): (number, ClockSource, boolean)
	local dt = math.clamp(now - state.lastNow, 0, cfg.MaxStep)
	state.lastNow = now
	local internal = state.t + dt
	if audioT == nil or audioT ~= audioT then
		state.lastAudio = nil
		state.t = internal
		return internal, "Internal", false
	end
	if state.lastAudio == nil or math.abs(audioT - (state.lastAudio :: number)) > EPS then
		state.lastAudio = audioT
		state.lastAudioChange = now
	elseif now - state.lastAudioChange > cfg.StallSeconds then
		state.t = internal
		return internal, "Internal", true
	end
	if audioT < internal - cfg.ResyncSeconds then
		state.t = internal
		return internal, "Internal", true
	end
	local t = math.max(audioT, state.t)
	state.t = t
	return t, "Music", false
end

function Rules.TrackAt(tracks: { Track }, t: number): (number?, number?)
	for index, track in tracks do
		if t >= track.from - EPS and t < track.to then
			return index, track.startAt + (t - track.from)
		end
	end
	return nil, nil
end

function Rules.TrackTime(track: Track, timePosition: number): number
	return track.from + (timePosition - track.startAt)
end

function Rules.DuckFactor(ducks: { Duck }, t: number): number
	local factor = 1
	for _, duck in ducks do
		if t >= duck.from and t < duck.to + duck.up then
			local down = if duck.down > 0 then smooth((t - duck.from) / duck.down) else 1
			local up = if t > duck.to then (if duck.up > 0 then smooth((t - duck.to) / duck.up) else 1) else 0
			local depth = (1 - duck.level) * down * (1 - up)
			factor = math.min(factor, 1 - depth)
		end
	end
	return factor
end

function Rules.TrackEnvelope(track: Track, t: number, joinedAt: number?): number
	if t < track.from - EPS or t >= track.to then
		return 0
	end
	local start = math.max(track.from, joinedAt or track.from)
	local span = if start > track.from + EPS then math.max(track.fadeIn, LATE_FADE) else track.fadeIn
	local fadeIn = if span > 0 then math.clamp((t - start) / span, 0, 1) else 1
	local outSpan = track.to - track.fadeOutAt
	local fadeOut = if outSpan > 0 then math.clamp((track.to - t) / outSpan, 0, 1) else 1
	return fadeIn * fadeOut * Rules.DuckFactor(track.ducks, t)
end

function Rules.FirstTrackFrom(tracks: { Track }, t: number): number?
	for index, track in tracks do
		if t < track.to then
			return index
		end
	end
	return nil
end

-- ===== Transitions et plans =====

-- Opacité du noir ou du voile à l'instant t (0..1) et l'indice de la transition qui couvre. Plein pendant la tenue
-- [at - hold/2, at + hold/2] : c'est là que la scène, la caméra et l'étalonnage changent.
function Rules.CoverAt(transitions: { Transition }, t: number): (number, number?)
	for index, tr in transitions do
		local h = tr.hold / 2
		local rise = tr.at - h - tr.out
		local fall = tr.at + h + tr.inn
		if t >= tr.at - h - EPS and t <= tr.at + h + EPS then
			return 1, index
		end
		if t < tr.at - h then
			if tr.out <= 0 then
				-- Ouverture : plein avant.
				if t <= tr.at then
					return 1, index
				end
			elseif t > rise then
				return smooth((t - rise) / tr.out), index
			end
		elseif t > tr.at + h then
			if tr.inn <= 0 then
				return 1, index -- fin : plein après
			elseif t < fall then
				return 1 - smooth((t - (tr.at + h)) / tr.inn), index
			end
		end
	end
	return 0, nil
end

-- Plan à l'instant t : le dernier dont `from` est passé (bornes : la coupe tombe au milieu de la tenue).
function Rules.ShotIndexAt(shots: { Shot }, t: number): number
	local index = 1
	for i, shot in shots do
		if shot.from <= t + EPS then
			index = i
		end
	end
	return index
end

function Rules.ShotStart(shots: { Shot }, code: number): number?
	for _, shot in shots do
		if shot.code == code then
			return shot.from
		end
	end
	return nil
end

-- Avancée lente de la caméra : 0 au début du plan, 1 à sa fin (vitesse constante, sans à-coup).
function Rules.PushU(shot: Shot, t: number): number
	local span = math.max(shot.to - shot.from, EPS)
	return math.clamp((t - shot.from) / span, 0, 1)
end

function Rules.GradeAt(keys: { GradeKey }, t: number): (string, string, number)
	local current = keys[1].grade
	for index, key in keys do
		if index == 1 then
			continue
		end
		local blendFrom = key.at - key.blend
		if t >= key.at then
			current = key.grade
		elseif t >= blendFrom and key.blend > 0 then
			return current, key.grade, smooth((t - blendFrom) / key.blend)
		else
			break
		end
	end
	return current, current, 0
end

function Rules.LerpClock(a: number, b: number, alpha: number): number
	local delta = ((b - a + 12) % 24) - 12
	return (a + delta * alpha) % 24
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

function Rules.LerpGrade(a: Grade, b: Grade, alpha: number): Grade
	if alpha <= 0 then
		return a
	elseif alpha >= 1 then
		return b
	end
	return {
		clock = Rules.LerpClock(a.clock, b.clock, alpha),
		brightness = lerp(a.brightness, b.brightness, alpha),
		exposure = lerp(a.exposure, b.exposure, alpha),
		ambient = a.ambient:Lerp(b.ambient, alpha),
		outdoor = a.outdoor:Lerp(b.outdoor, alpha),
		ccBrightness = lerp(a.ccBrightness, b.ccBrightness, alpha),
		contrast = lerp(a.contrast, b.contrast, alpha),
		saturation = lerp(a.saturation, b.saturation, alpha),
		tint = a.tint:Lerp(b.tint, alpha),
		bloomIntensity = lerp(a.bloomIntensity, b.bloomIntensity, alpha),
		bloomSize = lerp(a.bloomSize, b.bloomSize, alpha),
		bloomThreshold = lerp(a.bloomThreshold, b.bloomThreshold, alpha),
		sunRays = lerp(a.sunRays, b.sunRays, alpha),
		sunSpread = lerp(a.sunSpread, b.sunSpread, alpha),
		atmDensity = lerp(a.atmDensity, b.atmDensity, alpha),
		atmOffset = lerp(a.atmOffset, b.atmOffset, alpha),
		atmHaze = lerp(a.atmHaze, b.atmHaze, alpha),
		atmGlare = lerp(a.atmGlare, b.atmGlare, alpha),
		atmColor = a.atmColor:Lerp(b.atmColor, alpha),
		atmDecay = a.atmDecay:Lerp(b.atmDecay, alpha),
		vignette = lerp(a.vignette, b.vignette, alpha),
	}
end

function Rules.Ramp(t: number, a: number, b: number): number
	if b <= a then
		return if t >= a then 1 else 0
	end
	return smooth((t - a) / (b - a))
end

-- ===== Gestes =====

-- Pose d'un acteur à l'instant t : (indice de l'entrée, temps dans l'animation). Avant la 1re entrée : sa 1re pose ;
-- entre deux : la dernière pose de la précédente. `hold` : pose tenue ; `pingpong` : aller-retour à vitesse naturelle ;
-- `loop` : boucle ; sinon la fenêtre est étirée sur [from, to] (vitesse naturelle si to - from = sa longueur).
function Rules.GesturePose(entries: { Play }, animations: { [string]: Animation }, t: number): (number?, number)
	local chosen: number? = nil
	for index, entry in entries do
		if t >= entry.from then
			chosen = index
		end
	end
	if chosen == nil then
		if #entries == 0 then
			return nil, 0
		end
		local first = entries[1]
		if first.hold then
			return 1, first.hold :: number
		end
		local animation = animations[first.gesture]
		return 1, if animation then animation.from else 0
	end
	local index = chosen :: number
	local entry = entries[index]
	if entry.hold then
		return index, entry.hold :: number
	end
	local animation = animations[entry.gesture]
	if animation == nil then
		return index, 0
	end
	local span = math.max(animation.to - animation.from, EPS)
	local elapsed = t - entry.from
	if entry.pingpong then
		local phase = elapsed % (2 * span)
		return index, animation.from + (if phase <= span then phase else 2 * span - phase)
	end
	if entry.loop then
		return index, animation.from + (elapsed % span)
	end
	local u = math.clamp(elapsed / math.max(entry.to - entry.from, EPS), 0, 1)
	return index, animation.from + u * span
end

function Rules.PlaysOf(plays: { Play }, actor: string): { Play }
	local out: { Play } = {}
	for _, play in plays do
		if play.actor == actor then
			table.insert(out, play)
		end
	end
	table.sort(out, function(a, b)
		return a.from < b.from
	end)
	return out
end

function Rules.Published(animations: { [string]: Animation }, gesture: string): boolean
	local entry = animations[gesture]
	local asset = if entry then entry.assetId else nil
	return typeof(asset) == "number" and asset > 0 and asset % 1 == 0
end

-- Calendrier de Steve jeune au boulon avec les animations Blender (nil : serrage Blender pas publié, poses calculées).
-- Serrage en boucle depuis From ; geste After (se penche, regarde la ligne) de AfterFrom à AfterTo s'il est publié.
function Rules.BoltPlays(bolt: HeritageCinematic.BoltR15Config, animations: { [string]: Animation }): { Play }?
	if not Rules.Published(animations, bolt.Gesture) then
		return nil
	end
	local plays: { Play } = {
		{ actor = "EmileBolt", gesture = bolt.Gesture, from = bolt.From, to = bolt.To, loop = true },
	}
	if Rules.Published(animations, bolt.After) and bolt.AfterTo > bolt.AfterFrom and bolt.AfterFrom > bolt.From then
		table.insert(plays, { actor = "EmileBolt", gesture = bolt.After, from = bolt.AfterFrom, to = bolt.AfterTo })
	end
	return plays
end

-- Calendrier de Steve âgé assis sur le banc (plan 3, 2026-12-12) : animation Sit_R15 de l'Art en boucle de From à To
-- (avant From : 1re image, déjà assise). nil : geste pas publié (pose assise calculée).
function Rules.BenchPlays(bench: HeritageCinematic.BenchR15Config, animations: { [string]: Animation }): { Play }?
	if not Rules.Published(animations, bench.Gesture) or bench.To <= bench.From then
		return nil
	end
	return { { actor = "EmileBench", gesture = bench.Gesture, from = bench.From, to = bench.To, loop = true } }
end

-- Angle (degrés) entre l'axe du buste (UpVector du bas du torse) et celui d'une cuisse (UpVector du haut de la jambe) :
-- 0 debout, environ 85 assis. Sert à vérifier qu'un personnage est VRAIMENT assis (pose animée ou calculée).
function Rules.ThighAngle(torsoUp: Vector3, thighUp: Vector3): number
	local a, b = torsoUp.Magnitude, thighUp.Magnitude
	if a < EPS or b < EPS then
		return 0
	end
	return math.deg(math.acos(math.clamp(torsoUp:Dot(thighUp) / (a * b), -1, 1)))
end

-- Cliquets (son « Ratchet ») qui tomberaient pendant le geste After de Steve (il ne serre plus) : indices tus.
function Rules.FoleyMuted(
	foley: { HeritageCinematic.FoleyHit },
	bolt: HeritageCinematic.BoltR15Config,
	animations: { [string]: Animation }
): { [number]: boolean }
	local muted: { [number]: boolean } = {}
	local plays = Rules.BoltPlays(bolt, animations)
	if plays == nil or #plays < 2 then
		return muted
	end
	local after = plays[2]
	for index, hit in foley do
		if hit.sound == "Ratchet" and hit.at >= after.from and hit.at < after.to then
			muted[index] = true
		end
	end
	return muted
end

-- Coup de clé (degrés) : A·cos(2π(t − origin)/period), monté de `from` à from + 0,4 s, éteint en 0,4 s après `to`.
-- Continu : jamais de saut.
function Rules.StrokeAngle(stroke: Stroke, t: number): number
	if t <= stroke.from or t >= stroke.to + 0.4 then
		return 0
	end
	local envelope = smooth((t - stroke.from) / 0.4) * (1 - smooth((t - stroke.to) / 0.4))
	local phase = 2 * math.pi * (t - stroke.origin) / math.max(stroke.period, EPS)
	return stroke.amplitude * math.cos(phase) * envelope
end

-- Respiration (degrés) : sinus lent du buste, continu.
function Rules.BreathAngle(t: number, amplitude: number, period: number): number
	return amplitude * math.sin(2 * math.pi * t / math.max(period, EPS))
end

-- ===== Format d'écran =====

local function halfTan(degrees: number): number
	return math.tan(math.rad(degrees) / 2)
end

local function fovOf(half: number): number
	return math.deg(2 * math.atan(half))
end

-- Bandes noires : 10 % en 16/9 et en 4/3, 3 % sur les écrans de 2:1 et plus.
function Rules.Letterbox(aspect: number, framing: FramingConfig): number
	return if aspect >= framing.WideAspect - EPS then framing.LetterboxWide else framing.Letterbox
end

-- Format simulé plus large que l'écran : bandes en haut et en bas, le champ réglé est plus grand pour que la bande
-- visible couvre `fov`. Plus étroit : bandes sur les côtés, champ vertical inchangé.
function Rules.SimulatedFov(fov: number, screenAspect: number, targetAspect: number): number
	if not (screenAspect > 0) or not (targetAspect > 0) or targetAspect <= screenAspect then
		return fov
	end
	local visibleShare = screenAspect / targetAspect
	return math.clamp(fovOf(halfTan(fov) / visibleShare), 1, 120)
end

-- Bandes du format simulé : (part de la largeur de CHAQUE bande latérale, part de la hauteur de CHAQUE bande haute).
function Rules.AspectBars(screenAspect: number, targetAspect: number?): (number, number)
	if targetAspect == nil or not (screenAspect > 0) or not (targetAspect > 0) then
		return 0, 0
	end
	if targetAspect < screenAspect then
		return (1 - targetAspect / screenAspect) / 2, 0
	end
	return 0, (1 - screenAspect / targetAspect) / 2
end

-- ===== Sous-titres (machine à écrire) =====

local SILENT: { [string]: boolean } = {
	[" "] = true,
	[","] = true,
	["."] = true,
	["…"] = true,
	["'"] = true,
	["’"] = true,
	["!"] = true,
	["?"] = true,
	[";"] = true,
	[":"] = true,
	["«"] = true,
	["»"] = true,
	["-"] = true,
	["\u{00A0}"] = true,
}
local PAUSE_AFTER: { [string]: boolean } = { [","] = true, ["…"] = true }

-- Une lettre (point de code UTF-8 ; les textes sont en NFC : une lettre accentuée = un point de code = un graphème,
-- comme TextLabel.MaxVisibleGraphemes) toutes les 1/rate s, pause de `pause` s après « , » et « … ».
function Rules.TypeSchedule(text: string, rate: number, pause: number): Schedule
	local times: { number } = {}
	local clicks: { boolean } = {}
	local step = 1 / math.max(rate, EPS)
	local clock = 0
	local ok = pcall(function()
		for _, code in utf8.codes(text) do
			local char = utf8.char(code)
			table.insert(times, clock)
			table.insert(clicks, not SILENT[char])
			clock += step
			if PAUSE_AFTER[char] then
				clock += pause
			end
		end
	end)
	if not ok then
		-- Texte qui n'est pas de l'UTF-8 valide : affiché d'un coup, sans clic.
		return { count = 0, times = {}, clicks = {}, duration = 0 }
	end
	return { count = #times, times = times, clicks = clicks, duration = if #times > 0 then times[#times] else 0 }
end

-- Nombre de lettres visibles `elapsed` s après le début de la frappe.
function Rules.TypeVisible(schedule: Schedule, elapsed: number): number
	if elapsed < 0 then
		return 0
	end
	local visible = 0
	for index, at in schedule.times do
		if at <= elapsed + EPS then
			visible = index
		else
			break
		end
	end
	return visible
end

-- Nombre de clics dus entre deux instants de frappe ]a, b].
function Rules.TypeClicksBetween(schedule: Schedule, a: number, b: number): number
	local count = 0
	for index, at in schedule.times do
		if at > a + EPS and at <= b + EPS and schedule.clicks[index] then
			count += 1
		end
	end
	return count
end

-- Sous-titre : (opacité de la bande 0..1 : fondu d'entrée à `at` et de sortie à `out` ; opacité du texte : pas de
-- fondu d'entrée, il se tape, fondu de sortie avec la bande).
function Rules.SubtitleAlpha(t: number, at: number, out: number, fade: number): (number, number)
	if t < at or t > out + fade then
		return 0, 0
	end
	local fadeIn = if fade > 0 then smooth((t - at) / fade) else 1
	local fadeOut = if fade > 0 then 1 - smooth((t - out) / fade) else (if t <= out then 1 else 0)
	return math.min(fadeIn, fadeOut), fadeOut
end

-- ===== Bruitages (calés sur l'horloge de la musique) =====

export type FoleyState = "Wait" | "Play" | "Missed"

-- Coup prévu à `at`, temps de la cinématique `t` : pas encore ; à jouer, avec `offset` s de retard rattrapées en
-- démarrant le son plus loin (jamais en retard à l'oreille) ; ou manqué (saut, reprise : plus de `late` s de retard).
function Rules.FoleyHitState(at: number, t: number, late: number): (FoleyState, number)
	if t ~= t or t < at then
		return "Wait", 0
	end
	local offset = t - at
	if offset > math.max(late, 0) then
		return "Missed", offset
	end
	return "Play", offset
end

-- Gain de fin d'un coup joué depuis `elapsed` s : 1, puis fondu linéaire sur les `fadeOut` dernières secondes de
-- `length` ; 0 au-delà. Sans `length` : 1 (le fichier va au bout).
function Rules.FoleyTail(elapsed: number, length: number?, fadeOut: number?): number
	if length == nil then
		return 1
	end
	if elapsed ~= elapsed or elapsed >= length then
		return 0
	end
	local fade = math.clamp(fadeOut or 0, 0, length)
	if fade <= EPS or elapsed <= length - fade then
		return 1
	end
	return math.clamp((length - elapsed) / fade, 0, 1)
end

-- Gain d'une nappe : interpolation linéaire entre les clés (triées), 0 avant la 1re et après la dernière.
function Rules.FoleyEnvelope(keys: { FoleyKey }, t: number): number
	local count = #keys
	if count == 0 or t ~= t or t < keys[1].at or t > keys[count].at then
		return 0
	end
	for index = 2, count do
		local a, b = keys[index - 1], keys[index]
		if t <= b.at then
			local span = b.at - a.at
			local u = if span > EPS then (t - a.at) / span else 1
			return math.clamp(a.gain + (b.gain - a.gain) * u, 0, 1)
		end
	end
	return math.clamp(keys[count].gain, 0, 1)
end

-- Part du volume d'un bus selon les réglages (0..1) : « Effets » coupe tous les bruitages, « Ambiance » la nappe.
function Rules.FoleyBusFactor(bus: FoleyBus, effects: number, ambience: number): number
	local e = if effects == effects then math.clamp(effects, 0, 1) else 0
	if bus == "Ambience" then
		local a = if ambience == ambience then math.clamp(ambience, 0, 1) else 0
		return if e > 0 then a else 0
	end
	return e
end

-- ===== Particules =====

function Rules.Tier(preset: number?, perf: boolean, post: number?, quality: number?): TierName
	if perf then
		return "Low"
	end
	if preset == 1 then
		return "Low"
	elseif preset == 2 then
		return "Medium"
	elseif preset == 3 or preset == 4 then
		return "High"
	elseif preset == 5 then
		if post == 0 then
			return "Low"
		end
		return "Medium"
	end
	if quality == nil then
		return "Medium"
	elseif quality <= 3 then
		return "Low"
	elseif quality <= 7 then
		return "Medium"
	end
	return "High"
end

-- ===== Interface =====

function Rules.HintAlpha(now: number, lastInput: number, seconds: number, fade: number): number
	local since = now - lastInput
	if since <= seconds then
		return 1
	end
	if fade <= 0 then
		return 0
	end
	return 1 - smooth((since - seconds) / fade)
end

function Rules.TextAlpha(t: number, at: number, out: number, fade: number): number
	if t < at or t > out + fade then
		return 0
	end
	local fadeIn = if fade > 0 then smooth((t - at) / fade) else 1
	local fadeOut = if fade > 0 then 1 - smooth((t - out) / fade) else (if t <= out then 1 else 0)
	return math.min(fadeIn, fadeOut)
end

function Rules.HoldStep(heldSince: number?, down: boolean, now: number, hold: number): (number?, boolean)
	if not down then
		return nil, false
	end
	local since = heldSince or now
	return since, now - since >= hold - EPS
end

-- ===== Débogage =====

-- Options du lancement de débogage (MET_Debug « HeritageCinematic ») : tout ce qui est invalide est ignoré.
function Rules.ParseOptions(raw: unknown, aspects: { [string]: number }, shotCount: number): Options
	local options: Options = {
		skipAt = nil,
		slowAudio = false,
		aspect = nil,
		aspectName = nil,
		replay = false,
		short = false,
		anims = false,
		standIn = false,
	}
	if typeof(raw) ~= "table" then
		return options
	end
	local source = raw :: { [any]: any }
	local skipAt = source.skipAt
	if typeof(skipAt) == "number" and skipAt == skipAt and skipAt >= 1 and skipAt <= shotCount and skipAt % 1 == 0 then
		options.skipAt = skipAt
	end
	options.slowAudio = source.slowAudio == true
	options.replay = source.replay == true
	options.short = source.short == true
	options.anims = source.anims == true
	options.standIn = source.standIn == true
	local aspect = source.aspect
	if typeof(aspect) == "string" and aspects[aspect] ~= nil then
		options.aspect = aspects[aspect]
		options.aspectName = aspect
	end
	return options
end

-- Plan 5 : regard qui suit les lanternes. `along` (0 à 1) va de la 1re à la dernière lanterne au rythme des allumages ;
-- `weight` (0 à LampFollowMax) mélange le regard de base et la lanterne visée, lissé (Ramp), tenu jusqu'à la fin du plan.
Rules.LampFollowMax = 0.4
function Rules.LampFollow(
	t: number,
	lamps: { from: number, interval: number },
	count: number
): { along: number, weight: number }
	if count <= 0 then
		return { along = 0, weight = 0 }
	end
	local lastAt = lamps.from + (count - 1) * lamps.interval
	local alongU = if count > 1 then Rules.Ramp(t, lamps.from, lastAt) else 0
	local weightU = Rules.Ramp(t, lamps.from - 0.3, lastAt + 0.6)
	return { along = alongU, weight = Rules.LampFollowMax * weightU }
end

-- ===== Plan 2 : caméra calculée sur Steve réel (Play du 2026-12-10) =====

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end

-- Avant de Steve (à plat) : celui de sa racine (HumanoidRootPart) ; si elle tourne le dos au boulon (modèle retourné à
-- l'import), l'axe tête -> boulon. Deuxième valeur : vrai si l'avant de la racine a été remplacé.
function Rules.BoltFacing(rootLook: Vector3, head: Vector3, bolt: Vector3): (Vector3, boolean)
	local toBolt = flatUnit(bolt - head)
	local look = flatUnit(rootLook)
	if look and (toBolt == nil or look:Dot(toBolt) >= 0) then
		return look, false
	end
	return toBolt or Vector3.new(0, 0, -1), true
end

-- Caméra du plan 2 pour un essai `yawDeg` (degrés depuis l'avant de Steve, + : son côté droit) : position, regard sur le
-- point visé (tête -> boulon selon cfg.Aim), angle de vue vertical (degrés) qui garde tête, mains et regard dans la
-- zone sûre (`safeWidth` de la largeur à `aspect`, cfg.SafeHeight de la hauteur).
function Rules.BoltCamera(
	head: Vector3,
	bolt: Vector3,
	facing: Vector3,
	yawDeg: number,
	cfg: HeritageCinematic.BoltCameraConfig,
	aspect: number,
	safeWidth: number
): (CFrame, number)
	local forward = flatUnit(facing) or Vector3.new(0, 0, -1)
	local right = forward:Cross(Vector3.yAxis)
	local yaw = math.rad(yawDeg)
	local away = forward * math.cos(yaw) + right * math.sin(yaw)
	local aim = head:Lerp(bolt, cfg.Aim)
	local base = aim + away * cfg.Distance
	local frame = CFrame.lookAt(Vector3.new(base.X, head.Y + cfg.Rise, base.Z), aim)
	local gaze = bolt - head
	local lead = if gaze.Magnitude > 1e-3 then bolt + gaze.Unit * cfg.GazeLead else bolt
	local need = 0
	for _, point in { head + Vector3.new(0, cfg.HeadRoom, 0), bolt - Vector3.new(0, cfg.HandRoom, 0), lead, head, bolt } do
		local p = frame:PointToObjectSpace(point)
		local depth = math.max(-p.Z, 0.5)
		-- tan(vfov/2) au moins : hauteur dans la zone sûre ; largeur ramenée à la hauteur par le format.
		need = math.max(need, math.abs(p.Y) / depth / cfg.SafeHeight, math.abs(p.X) / depth / safeWidth / aspect)
	end
	return frame, math.clamp(math.deg(2 * math.atan(need)), cfg.MinFov, cfg.MaxFov)
end

-- ===== Plan 1 : file d'attente de skieurs R15 =====

-- Place (repère du kit), apparence (gabarit 1..templates, bouclée) et décalage d'animation (s) du i-e skieur.
function Rules.QueueSlot(
	queue: HeritageCinematic.QueueConfig,
	index: number,
	templates: number
): (Vector3, number, number)
	local offset = queue.First + Vector3.new(if index % 2 == 0 then queue.Stagger else 0, 0, -(index - 1) * queue.Step)
	local wanted = queue.Appearances[(index - 1) % math.max(#queue.Appearances, 1) + 1] or index
	local appearance = (wanted - 1) % math.max(templates, 1) + 1
	return offset, appearance, (index - 1) * queue.Phase
end

return table.freeze(Rules)
