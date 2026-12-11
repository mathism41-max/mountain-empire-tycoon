--!strict
-- StartupLoadRules : règles PURES du chargement du début (phases pondérées, barre honnête, fenêtre de durée par appareil, décision « prêt à lever », grille de points de la vallée, ligne de diagnostic « [Startup] »). Propriétaire : lead-luau-developer.
--
-- Consigne du créateur (2026-12-11) : « le chargement du début, il faut qu'il soit un tout petit peu plus long et moins
-- rapide... pas 1 minute entière, mais peut-être 20-25 secondes. Il faut que tout ce temps-là soit nécessaire à charger
-- absolument toute la carte. Au mieux, qu'il puisse au moins voir 2 petites astuces défiler. »
-- - Cinq phases mesurées, chacune avec son poids (Config/Streaming.Startup.Weights, somme 1) : Stream
--   (RequestStreamAroundAsync, grille sur toute la vallée + champ de la caméra), Station (modèles du dossier Station),
--   Content (ContentProvider:PreloadAsync : maillages, SurfaceAppearance, textures, sons, animations), Characters
--   (gabarits R15 et clips), Settle (forêt, lointain et station stables). Barre = somme pondérée des parts FINIES.
-- - Fenêtre : comptée depuis la 1re image (attribut MET_LoadStartedAt du voile). Fin au plus tôt MinSeconds quand
--   l'écran de démarrage montre des astuces ; au plus tard MaxSeconds (PS5, PC) ou MaxSecondsTouch (tactile), moins
--   HandOffReserve (fin de l'écran) ; jamais moins de LoaderFloor s de travail.
-- - Décision : délai max -> "Timeout" ; tout fini ET minimum passé -> "Ready" ; sinon "Wait".
-- - Écran (contrat ui-ux, docs/ui/DEMARRAGE.md §16) : attributs locaux ArrivalProgress (ArrivalProgress ci-dessous :
--   l'avant, profil et vallée, déjà fait = ScreenShare ; ce chargement = le reste) et ArrivalStage (ScreenStage).
-- Aucun service, aucune Instance : testé par tests/unit/StartupLoad.spec. Utilisé par client/Cinematic/ArrivalLoader.
--
-- API :
--   StartupLoadRules.Order: { Phase }                                   -- ordre d'affichage des phases
--   StartupLoadRules.Fraction(done, total): number                      -- 0..1 ; total <= 0 : 1 (rien à faire)
--   StartupLoadRules.Progress(parts, weights?): number                  -- 0..1, somme pondérée
--   StartupLoadRules.CurrentPhase(parts): Phase                         -- 1re phase non finie, sinon "Ready"
--   StartupLoadRules.AllDone(parts): boolean
--   StartupLoadRules.Limits(touchOnly, withTips, config?): (number, number)  -- (minimum, maximum) en s
--   StartupLoadRules.MakeWindow(startedAt, loaderAt, touchOnly, withTips, config?): Window
--   StartupLoadRules.Decide(now, window, parts): Decision               -- "Wait" | "Ready" | "Timeout"
--   StartupLoadRules.ArrivalProgress(loader, ready, config?): number   -- valeur de l'attribut ArrivalProgress
--   StartupLoadRules.ScreenStage(phase): string                         -- "Valley" | "Station" | "Ready"
--   StartupLoadRules.ReadState(progress, phase, ready): State           -- attributs lus sans confiance
--   StartupLoadRules.MaxAssets(touchOnly, config?): number
--   StartupLoadRules.GridPoints(boundsMin, boundsMax, columns, rows): { Vector2 }  -- centres des cases (plan local)
--   StartupLoadRules.Summary(report): string                            -- ligne « [Startup] » de la sortie

local Streaming = require(script.Parent.Parent.Config.Streaming)
local ClientContract = require(script.Parent.Parent.Types.ClientContract)

export type Phase = ClientContract.StartupLoadPhase
export type Decision = "Wait" | "Ready" | "Timeout"
export type State = ClientContract.StartupLoadState

-- Part finie de chaque phase, 0..1.
export type Parts = {
	Stream: number,
	Station: number,
	Content: number,
	Characters: number,
	Settle: number,
}

-- Heures os.clock() : fin au plus tôt (minAt) et au plus tard (maxAt) du chargement.
export type Window = {
	startedAt: number, -- 1re image (ou début du chargement si l'heure du voile est illisible)
	loaderAt: number, -- début du chargement (ArrivalLoader)
	minAt: number,
	maxAt: number,
}

export type PhaseTiming = {
	phase: Phase,
	seconds: number?, -- durée de la phase (nil : pas finie au moment de la fin)
	detail: string, -- ce qui a été chargé (« 14/14 points », « 812 objets »…)
}

export type Report = {
	kind: string, -- "retour" | "premier lancement"
	decision: Decision,
	before: number, -- s entre la 1re image et le début du chargement (profil, vallée, personnage)
	loader: number, -- s du chargement lui-même
	minimum: number, -- s depuis la 1re image
	maximum: number,
	progress: number, -- 0..1 à la fin
	phases: { PhaseTiming },
}

local StartupLoadRules = {}

-- Ordre : ce qui se dessine (flux, décors) puis ce qui s'anime (station, personnages, stabilité) ; l'étiquette de
-- l'écran ne revient jamais en arrière (Valley puis Station).
StartupLoadRules.Order = table.freeze({ "Stream", "Content", "Station", "Characters", "Settle" } :: { Phase })

local STAGES: { [string]: string } = {
	Waiting = "Valley",
	Stream = "Valley",
	Content = "Valley",
	Station = "Station",
	Characters = "Station",
	Settle = "Station",
	Ready = "Ready",
}

local PHASES: { [string]: boolean } = {
	Waiting = true,
	Stream = true,
	Station = true,
	Content = true,
	Characters = true,
	Settle = true,
	Ready = true,
}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

local function unit(value: unknown): number
	return if finite(value) then math.clamp(value :: number, 0, 1) else 0
end

function StartupLoadRules.Fraction(done: number, total: number): number
	if not finite(total) or total <= 0 then
		return 1
	end
	return unit((if finite(done) then done else 0) / total)
end

function StartupLoadRules.Progress(parts: Parts, weights: Streaming.StartupWeights?): number
	local w = weights or Streaming.Startup.Weights
	local sum, total = 0, 0
	for _, phase in StartupLoadRules.Order do
		local weight = (w :: any)[phase]
		if finite(weight) and weight > 0 then
			sum += weight
			total += weight * unit((parts :: any)[phase])
		end
	end
	if sum <= 0 then
		return 0
	end
	return math.clamp(total / sum, 0, 1)
end

function StartupLoadRules.CurrentPhase(parts: Parts): Phase
	for _, phase in StartupLoadRules.Order do
		if unit((parts :: any)[phase]) < 1 then
			return phase
		end
	end
	return "Ready"
end

function StartupLoadRules.AllDone(parts: Parts): boolean
	return StartupLoadRules.CurrentPhase(parts) == "Ready"
end

-- Minimum (depuis la 1re image) : MinSeconds seulement quand l'écran de démarrage montre des astuces ; maximum selon
-- l'appareil, moins la réserve de fin d'écran.
function StartupLoadRules.Limits(
	touchOnly: boolean,
	withTips: boolean,
	config: Streaming.StartupConfig?
): (number, number)
	local cfg = config or Streaming.Startup
	local ceiling = if touchOnly then cfg.MaxSecondsTouch else cfg.MaxSeconds
	local maximum = math.max(ceiling - cfg.HandOffReserve, 0)
	local minimum = if withTips then math.min(cfg.MinSeconds, maximum) else 0
	return minimum, maximum
end

-- Heure de départ illisible, dans le futur ou trop ancienne (plus de 2 plafonds) : on compte depuis le chargement.
function StartupLoadRules.MakeWindow(
	startedAt: unknown,
	loaderAt: number,
	touchOnly: boolean,
	withTips: boolean,
	config: Streaming.StartupConfig?
): Window
	local cfg = config or Streaming.Startup
	local minimum, maximum = StartupLoadRules.Limits(touchOnly, withTips, cfg)
	local start = loaderAt
	if finite(startedAt) then
		local at = startedAt :: number
		if at <= loaderAt and loaderAt - at <= 2 * cfg.MaxSecondsTouch then
			start = at
		end
	end
	local maxAt = math.max(start + maximum, loaderAt + cfg.LoaderFloor)
	return {
		startedAt = start,
		loaderAt = loaderAt,
		minAt = math.min(start + minimum, maxAt),
		maxAt = maxAt,
	}
end

-- Délai max d'abord (jamais bloqué, même avec une heure invalide), puis tout fini ET minimum passé.
function StartupLoadRules.Decide(now: number, window: Window, parts: Parts): Decision
	if not finite(now) or not finite(window.maxAt) or now >= window.maxAt then
		return "Timeout"
	end
	if StartupLoadRules.AllDone(parts) and now >= window.minAt then
		return "Ready"
	end
	return "Wait"
end

-- Attribut ArrivalProgress (lu par UI/BootScreen, prioritaire sur sa propre progression) : quand ce chargement
-- commence, l'avant (profil, vallée, personnage) est fini et compte pour ScreenShare ; ce chargement remplit le reste.
-- 1 seulement quand tout est chargé (ready) ; sinon au plus 0,99.
function StartupLoadRules.ArrivalProgress(loader: unknown, ready: boolean, config: Streaming.StartupConfig?): number
	if ready then
		return 1
	end
	local share = (config or Streaming.Startup).ScreenShare
	return math.clamp(share + (1 - share) * unit(loader), 0, 0.99)
end

-- Attribut ArrivalStage : clé de Strings.Boot.Stages (l'écran ignore toute autre valeur).
function StartupLoadRules.ScreenStage(phase: unknown): string
	return if typeof(phase) == "string" and STAGES[phase] then STAGES[phase] else "Valley"
end

-- Attributs du contrat (ClientContract.StartupLoadAttributes) lus sans confiance.
function StartupLoadRules.ReadState(progress: unknown, phase: unknown, ready: unknown): State
	return {
		progress = unit(progress),
		phase = if typeof(phase) == "string" and PHASES[phase] then phase :: Phase else "Waiting",
		ready = ready == true,
	}
end

function StartupLoadRules.MaxAssets(touchOnly: boolean, config: Streaming.StartupConfig?): number
	local cfg = config or Streaming.Startup
	return math.max(0, math.floor(if touchOnly then cfg.MaxAssetsTouch else cfg.MaxAssets))
end

-- Centres des cases d'une grille columns x rows sur le rectangle [boundsMin, boundsMax] du plan local de la vallée.
function StartupLoadRules.GridPoints(boundsMin: Vector2, boundsMax: Vector2, columns: number, rows: number): { Vector2 }
	local points: { Vector2 } = {}
	local cols = if finite(columns) then math.max(1, math.floor(columns)) else 1
	local lines = if finite(rows) then math.max(1, math.floor(rows)) else 1
	local lo = Vector2.new(math.min(boundsMin.X, boundsMax.X), math.min(boundsMin.Y, boundsMax.Y))
	local hi = Vector2.new(math.max(boundsMin.X, boundsMax.X), math.max(boundsMin.Y, boundsMax.Y))
	if not (finite(lo.X) and finite(lo.Y) and finite(hi.X) and finite(hi.Y)) then
		return points
	end
	for row = 1, lines do
		for col = 1, cols do
			local u = (col - 0.5) / cols
			local v = (row - 0.5) / lines
			table.insert(points, Vector2.new(lo.X + (hi.X - lo.X) * u, lo.Y + (hi.Y - lo.Y) * v))
		end
	end
	return points
end

local function seconds(value: number?): string
	if value == nil or not finite(value) then
		return "pas finie"
	end
	return string.format("%.2f s", value :: number)
end

function StartupLoadRules.Summary(report: Report): string
	local parts: { string } = {}
	for _, timing in report.phases do
		table.insert(parts, `{timing.phase} {seconds(timing.seconds)} ({timing.detail})`)
	end
	local total = (if finite(report.before) then report.before else 0)
		+ (if finite(report.loader) then report.loader else 0)
	return string.format(
		"[Startup] %s : %.2f s depuis la 1re image (avant le chargement %.2f s, chargement %.2f s), fin %s (min %.1f s, max %.1f s), barre %d %% | %s",
		report.kind,
		total,
		if finite(report.before) then report.before else -1,
		if finite(report.loader) then report.loader else -1,
		report.decision,
		if finite(report.minimum) then report.minimum else -1,
		if finite(report.maximum) then report.maximum else -1,
		math.floor(unit(report.progress) * 100 + 0.5),
		table.concat(parts, " | ")
	)
end

return table.freeze(StartupLoadRules)
