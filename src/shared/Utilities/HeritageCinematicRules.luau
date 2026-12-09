--!strict
-- HeritageCinematicRules : règles PURES de la cinématique « L'héritage d'Émile » (DEC-109) : horloge calée sur la musique avec repli, pistes et volumes, noirs, étalonnages et fondus enchaînés, champ de vision selon le format d'écran, correction du cadre, niveau de particules, indication « passer », maintien pour passer, options de débogage. Propriétaire : lead-luau-developer.
--
-- Aucune Instance, aucun service : tout est testé par tests/unit/HeritageCinematic.spec. Données : Config/HeritageCinematic
-- et Config/CinematicShots.Heritage. Lecteur : client/Cinematic/HeritagePlayer (et ses modules client/Cinematic/Heritage).
--
-- Horloge (risque 1) : la caméra suit la musique (TimePosition), jamais l'inverse.
-- - Son prêt et qui avance : temps de la cinématique = temps de la piste active (jamais en arrière : une image tenue).
-- - Son en avance sur l'image (saccade du jeu) : l'image le rattrape (elle saute, le son ne s'arrête jamais).
-- - Son en retard de plus de ResyncSeconds sur l'image (piste lancée en retard, mauvais départ) : l'image continue sur
--   l'horloge interne et demande le recalage du son (`resync`) ; elle ne recule jamais.
-- - Son absent, pas prêt, fini, ou bloqué plus de StallSeconds : horloge interne (pas plafonné à MaxStep).
--
-- API :
--   Rules.ClockNew(now): ClockState ; Rules.ClockStep(state, now, audioT?, cfg): (t, source, resync)
--   Rules.TrackAt(tracks, t): (index?, position?)  -- piste qui doit jouer à t et sa position dans le morceau
--   Rules.TrackTime(track, timePosition): number   -- temps de la cinématique d'après la position du morceau
--   Rules.TrackEnvelope(track, t, joinedAt?): number -- 0..1 (entrée, sortie, abaissements M11)
--   Rules.DuckFactor(ducks, t): number ; Rules.FirstTrackFrom(tracks, t): number?
--   Rules.BlackAt(keys, t): number ; Rules.BlurAt(keys, t): number ; Rules.FocusAt(keys, t): Focus
--   Rules.GradeAt(keys, t): (from, to, alpha) ; Rules.LerpGrade(a, b, alpha): Grade ; Rules.LerpClock(a, b, alpha)
--   Rules.Ramp(t, a, b): number ; Rules.GesturePose(entries, animations, t): (index?, animTime) ; Rules.PlaysOf
--   Rules.ZoomFactor(zoom?, aspect, framing) ; Rules.Letterbox(aspect, framing) ; Rules.SafeTangents(fov, aspect, framing)
--   Rules.SimulatedFov(fov, screenAspect, targetAspect) ; Rules.TightenFov(fov, share, minShare, step, minFov)
--   Rules.Correction(tx, ty, inFront, allowX, allowY, maxDeg): (yawDeg, pitchDeg, outside)
--   Rules.Tier(preset?, perf, post?, quality?): TierName
--   Rules.HintAlpha(now, lastInput, seconds, fade): number ; Rules.TextAlpha(t, at, out, fade): number
--   Rules.HoldStep(heldSince?, down, now, hold): (heldSince?, fire)
--   Rules.PlanOf(shotName): number? ; Rules.ShotCode(shotName): string ; Rules.PlanStart(sequence, plan): number? ; Rules.ShotIndexAt(sequence, t)
--   Rules.ParseOptions(raw, aspects): Options

local HeritageCinematic = require(script.Parent.Parent.Config.HeritageCinematic)

type Track = HeritageCinematic.Track
type Duck = HeritageCinematic.Duck
type Grade = HeritageCinematic.Grade
type GradeKey = HeritageCinematic.GradeKey
type BlackKey = HeritageCinematic.BlackKey
type BlurKey = HeritageCinematic.BlurKey
type Focus = HeritageCinematic.Focus
type FocusKey = HeritageCinematic.FocusKey
type FramingConfig = HeritageCinematic.FramingConfig
type Zoom = HeritageCinematic.Zoom
type Play = HeritageCinematic.Play
type Animation = HeritageCinematic.Animation
type TierName = HeritageCinematic.TierName

export type ClockSource = "Music" | "Internal"
export type ClockState = {
	t: number,
	lastNow: number,
	lastAudio: number?,
	lastAudioChange: number,
}
export type ClockConfig = { ResyncSeconds: number, StallSeconds: number, MaxStep: number }

export type Options = {
	skipAt: number?, -- plan 1..8 : « passer » demandé au début de ce plan (+0,5 s)
	slowAudio: boolean, -- la musique n'est déclarée prête qu'après SlowAudioDelay s
	aspect: number?, -- format simulé (bandes noires) : largeur / hauteur
	aspectName: string?,
	replay: boolean, -- revoir (journal d'Émile) : rien n'est envoyé au serveur
	short: boolean, -- version courte (plans 6 à 8)
}

type ShotLike = { name: string, start: number }
type SequenceLike = { shots: { ShotLike }, duration: number }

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

-- Un pas d'horloge. `audioT` = temps de la cinématique lu sur la piste active (nil : pas de son utilisable).
-- Renvoie le temps de l'image, la source suivie et `resync` = recaler le son sur l'image.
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
	-- Son bloqué : TimePosition immobile alors que le temps passe.
	if state.lastAudio == nil or math.abs(audioT - (state.lastAudio :: number)) > EPS then
		state.lastAudio = audioT
		state.lastAudioChange = now
	elseif now - state.lastAudioChange > cfg.StallSeconds then
		state.t = internal
		return internal, "Internal", true
	end
	if audioT < internal - cfg.ResyncSeconds then
		-- Son en retard : l'image ne recule jamais, le son est recalé.
		state.t = internal
		return internal, "Internal", true
	end
	-- Son en avance ou à l'heure : l'image le suit (tenue d'une image si le son recule à peine).
	local t = math.max(audioT, state.t)
	state.t = t
	return t, "Music", false
end

-- Piste qui doit jouer à l'instant t (bornes : [from, to[) et sa position dans le morceau.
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

-- Abaissement de volume (M11) : 1 hors des abaissements, `level` pendant, rampes douces de `down` / `up` secondes.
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

-- Enveloppe de volume 0..1 : fondu d'entrée depuis `from` (ou depuis l'arrivée tardive du son, `joinedAt`), fondu de
-- sortie de `fadeOutAt` à `to`, abaissements (ducks).
function Rules.TrackEnvelope(track: Track, t: number, joinedAt: number?): number
	if t < track.from - EPS or t >= track.to then
		return 0
	end
	local start = math.max(track.from, joinedAt or track.from)
	-- Arrivée tardive : toujours un fondu d'entrée (au moins LATE_FADE s), jamais un son qui claque au milieu.
	local span = if start > track.from + EPS then math.max(track.fadeIn, LATE_FADE) else track.fadeIn
	local fadeIn = if span > 0 then math.clamp((t - start) / span, 0, 1) else 1
	local outSpan = track.to - track.fadeOutAt
	local fadeOut = if outSpan > 0 then math.clamp((track.to - t) / outSpan, 0, 1) else 1
	return fadeIn * fadeOut * Rules.DuckFactor(track.ducks, t)
end

-- Première piste qui joue à partir de t (départ de la version courte : la piste 2).
function Rules.FirstTrackFrom(tracks: { Track }, t: number): number?
	for index, track in tracks do
		if t < track.to then
			return index
		end
	end
	return nil
end

-- ===== Noirs, fondus flous, étalonnages, mise au point =====

function Rules.BlackAt(keys: { BlackKey }, t: number): number
	local count = #keys
	if count == 0 then
		return 0
	end
	if t <= keys[1].at then
		return keys[1].value
	end
	for index = 2, count do
		local a, b = keys[index - 1], keys[index]
		if t <= b.at then
			local span = math.max(b.at - a.at, EPS)
			return a.value + (b.value - a.value) * smooth((t - a.at) / span)
		end
	end
	return keys[count].value
end

-- Fondu flou : 0..1 (1 au milieu, là où tombe la coupe).
function Rules.BlurAt(keys: { BlurKey }, t: number): number
	for _, key in keys do
		if t > key.from and t < key.to then
			local mid = (key.from + key.to) / 2
			if t <= mid then
				return smooth((t - key.from) / math.max(mid - key.from, EPS))
			end
			return 1 - smooth((t - mid) / math.max(key.to - mid, EPS))
		end
	end
	return 0
end

-- Étalonnages à mélanger à l'instant t : (départ, arrivée, part de l'arrivée 0..1).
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

-- Heure (ClockTime) interpolée par le plus court chemin autour de minuit.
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

-- Mise au point à l'instant t (glissée pendant `blend` s avant chaque clé, sinon sautée à la coupe).
function Rules.FocusAt(keys: { FocusKey }, t: number): Focus
	local current = keys[1]
	for index = 2, #keys do
		local key = keys[index]
		if t >= key.at then
			current = key
		elseif key.blend > 0 and t >= key.at - key.blend then
			local u = smooth((t - (key.at - key.blend)) / key.blend)
			return {
				focus = lerp(current.focus, key.focus, u),
				radius = lerp(current.radius, key.radius, u),
				far = lerp(current.far, key.far, u),
				near = lerp(current.near, key.near, u),
			}
		else
			break
		end
	end
	return { focus = current.focus, radius = current.radius, far = current.far, near = current.near }
end

-- Rampe douce 0..1 entre a et b (fondus sur place des accessoires, lampes, poulie).
function Rules.Ramp(t: number, a: number, b: number): number
	if b <= a then
		return if t >= a then 1 else 0
	end
	return smooth((t - a) / (b - a))
end

-- ===== Gestes animés (risque 6) =====

-- Pose d'un acteur à l'instant t : (indice de l'entrée, temps dans l'animation). `entries` = les entrées de CET acteur,
-- triées par `from` (Rules.PlaysOf). Avant la 1re : sa 1re pose ; entre deux : la dernière pose de la précédente.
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
		local first = animations[entries[1].gesture]
		return 1, if first then first.from else 0
	end
	local index = chosen :: number
	local entry = entries[index]
	local animation = animations[entry.gesture]
	if animation == nil then
		return index, 0
	end
	local span = math.max(animation.to - animation.from, EPS)
	local elapsed = t - entry.from
	if entry.loop then
		return index, animation.from + (elapsed % span)
	end
	local u = math.clamp(elapsed / math.max(entry.to - entry.from, EPS), 0, 1)
	return index, animation.from + u * span
end

-- Entrées du calendrier d'un acteur, triées.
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

-- ===== Format d'écran (risque 7) =====

local function halfTan(degrees: number): number
	return math.tan(math.rad(degrees) / 2)
end

local function fovOf(half: number): number
	return math.deg(2 * math.atan(half))
end

-- Pas d'élargissement en 4/3 (§1.4) : seuls deux plans ont un léger zoom selon le format.
function Rules.ZoomFactor(zoom: Zoom?, aspect: number, framing: FramingConfig): number
	if zoom == nil then
		return 1
	end
	if aspect >= framing.WideAspect - EPS then
		return zoom.wide or 1
	elseif aspect <= framing.NarrowAspect + EPS then
		return zoom.narrow or 1
	end
	return 1
end

-- Bandes noires selon le format : 10 % en 16/9 et en 4/3, 3 % sur les écrans de 2:1 et plus.
function Rules.Letterbox(aspect: number, framing: FramingConfig): number
	return if aspect >= framing.WideAspect - EPS then framing.LetterboxWide else framing.Letterbox
end

-- Simulation d'un format sur l'écran réel (débogage « aspect » : bandes noires). Écran plus large que le format voulu :
-- bandes sur les côtés, le champ vertical ne change pas. Plus étroit : bandes en haut et en bas, le champ réglé doit
-- être plus grand pour que la bande visible couvre `fov`.
function Rules.SimulatedFov(fov: number, screenAspect: number, targetAspect: number): number
	if not (screenAspect > 0) or not (targetAspect > 0) or targetAspect <= screenAspect then
		return fov
	end
	local visibleShare = screenAspect / targetAspect -- part de la hauteur visible
	return math.clamp(fovOf(halfTan(fov) / visibleShare), 1, 120)
end

-- Zone sûre (tangentes) pour un angle de vue vertical `fov` : demi-largeur = SafeWidth de la largeur du 16/9 (bornée
-- par la largeur réelle de l'écran), demi-hauteur = SafeHeight de la hauteur visible.
function Rules.SafeTangents(fov: number, aspect: number, framing: FramingConfig): (number, number)
	local tanY = halfTan(fov)
	local x = math.min(framing.SafeWidth * tanY * framing.DesignAspect, tanY * aspect)
	return x, framing.SafeHeight * tanY
end

-- Correction du cadre : position du sujet en tangentes (tx à droite, ty en haut) par rapport à l'axe de la caméra.
-- Hors de la zone sûre (allowX, allowY) : rotation minimale (degrés) qui ramène le sujet au bord de la zone, bornée à
-- maxDeg. Sujet derrière la caméra : rotation maximale vers lui. Renvoie (lacet à droite, tangage en haut, hors zone).
function Rules.Correction(
	tx: number,
	ty: number,
	inFront: boolean,
	allowX: number,
	allowY: number,
	maxDeg: number
): (number, number, boolean)
	if not inFront then
		return (if tx >= 0 then 1 else -1) * maxDeg, 0, true
	end
	local yaw, pitch = 0, 0
	if math.abs(tx) > allowX then
		yaw = (if tx > 0 then 1 else -1) * (math.deg(math.atan(math.abs(tx))) - math.deg(math.atan(allowX)))
	end
	if math.abs(ty) > allowY then
		pitch = (if ty > 0 then 1 else -1) * (math.deg(math.atan(math.abs(ty))) - math.deg(math.atan(allowY)))
	end
	local outside = yaw ~= 0 or pitch ~= 0
	return math.clamp(yaw, -maxDeg, maxDeg), math.clamp(pitch, -maxDeg, maxDeg), outside
end

-- Sujet trop petit (part de la hauteur visible < minShare) : angle de vue resserré par pas de `step` degrés, jusqu'à
-- `minFov` au plus serré. La part est inversement proportionnelle à tan(fov / 2).
function Rules.TightenFov(fov: number, share: number, minShare: number, step: number, minFov: number): number
	if share >= minShare or share <= 0 or fov <= minFov then
		return fov
	end
	local wanted = fovOf(halfTan(fov) * share / minShare)
	local steps = math.ceil((fov - wanted) / step - EPS)
	return math.max(fov - steps * step, minFov)
end

-- ===== Particules (risque 10) =====

-- Préréglage graphique du joueur (Types/Settings.Enums.Preset : 0 proposé, 1 bas, 2 moyen, 3 haut, 4 ultra,
-- 5 personnalisé), mode performance, post-traitement (0 = aucun), niveau de qualité de Roblox (1..10, nil inconnu).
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
	-- Proposé ou inconnu : d'après le niveau de qualité de Roblox.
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

-- Indication « passer » : pleine pendant `seconds` après la dernière action, puis fondu de `fade` secondes.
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

-- Texte doux (« Il y a 30 ans… ») : fondu d'entrée à `at`, de sortie à `out`.
function Rules.TextAlpha(t: number, at: number, out: number, fade: number): number
	if t < at or t > out + fade then
		return 0
	end
	local fadeIn = if fade > 0 then smooth((t - at) / fade) else 1
	local fadeOut = if fade > 0 then 1 - smooth((t - out) / fade) else (if t <= out then 1 else 0)
	return math.min(fadeIn, fadeOut)
end

-- Maintien pour passer : renvoie le nouvel instant de début d'appui et `fire` quand la durée est atteinte.
function Rules.HoldStep(heldSince: number?, down: boolean, now: number, hold: number): (number?, boolean)
	if not down then
		return nil, false
	end
	local since = heldSince or now
	return since, now - since >= hold - EPS
end

-- ===== Plans =====

-- Numéro du plan du découpage (1..8) d'après le nom du plan de la séquence (« 3b L'enfant » -> 3).
function Rules.PlanOf(shotName: string): number?
	local digits = string.match(shotName, "^(%d+)")
	return if digits then tonumber(digits) else nil
end

-- Code du plan ShotRules (« 3c L'enfant » -> "3c").
function Rules.ShotCode(shotName: string): string
	return string.match(shotName, "^(%S+)") or shotName
end

function Rules.PlanStart(sequence: SequenceLike, plan: number): number?
	for _, shot in sequence.shots do
		if Rules.PlanOf(shot.name) == plan then
			return shot.start
		end
	end
	return nil
end

function Rules.ShotIndexAt(sequence: SequenceLike, t: number): number
	local index = 1
	for i, shot in sequence.shots do
		if shot.start <= t + EPS then
			index = i
		end
	end
	return index
end

-- ===== Débogage =====

-- Options du lancement de débogage (MET_Debug « HeritageCinematic ») : tout ce qui est invalide est ignoré.
function Rules.ParseOptions(raw: unknown, aspects: { [string]: number }): Options
	local options: Options =
		{ skipAt = nil, slowAudio = false, aspect = nil, aspectName = nil, replay = false, short = false }
	if typeof(raw) ~= "table" then
		return options
	end
	local source = raw :: { [any]: any }
	local skipAt = source.skipAt
	if typeof(skipAt) == "number" and skipAt == skipAt and skipAt >= 1 and skipAt <= 8 and skipAt % 1 == 0 then
		options.skipAt = skipAt
	end
	options.slowAudio = source.slowAudio == true
	options.replay = source.replay == true
	options.short = source.short == true
	local aspect = source.aspect
	if typeof(aspect) == "string" and aspects[aspect] ~= nil then
		options.aspect = aspects[aspect]
		options.aspectName = aspect
	end
	return options
end

return table.freeze(Rules)
