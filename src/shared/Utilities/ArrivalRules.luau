--!strict
-- ArrivalRules : règles PURES de l'arrivée au chargement (attente de la station, fondu d'ouverture, titre « Bon retour », neige qui tombe, ligne de diagnostic). Propriétaire : lead-luau-developer.
--
-- Pourquoi (retour PS5/Play du créateur, 2026-12-09) : pendant l'ancienne cinématique de retour à caméra volante
-- (plan ArrivalReturn), des bâtiments buguaient ou disparaissaient (StreamingEnabled : la caméra survolait des zones
-- non chargées, loin du personnage) et la neige « laguait ». Décision du Studio Director : plus de caméra volante au
-- retour. Arrivée simple : écran de chargement façon carnet pendant que la station du joueur est chargée chez le
-- client (au plus Config/Cinematics.Arrival.LoadTimeout s), puis fondu sur la caméra de jeu derrière l'avatar, titre
-- « Bon retour dans ta station » ~3 s par-dessus le jeu, neige légère dont la densité monte progressivement.
-- Le même chargement de la station précède l'ouverture du premier lancement (séquence « Opening »).
--
-- Aucun service, aucune Instance : testé par tests/unit/Arrival.spec. Utilisé par client/Cinematic/ArrivalLoader et
-- client/Cinematic/ArrivalScreen (via Controllers/CinematicController).
--
-- API :
--   ArrivalRules.LoadStatus(state): Status          -- "Waiting" | "Ready" | "Settled" | "Timeout"
--   ArrivalRules.Smooth(u): number                  -- smoothstep borné à [0, 1]
--   ArrivalRules.CoverAlpha(t, fade): number        -- opacité de l'écran de chargement t s après le début du fondu
--   ArrivalRules.TitleAlpha(t, fadeIn, hold, fadeOut): number   -- opacité du titre (trapèze adouci)
--   ArrivalRules.TitleDuration(fadeIn, hold, fadeOut): number
--   ArrivalRules.SnowFactor(t, start, ramp, out, endAt?): number  -- part de la densité de neige (0..1)
--   ArrivalRules.SnowRate(baseRate, percent, factor): number    -- particules / s (réglage « Flocons et météo »)
--   ArrivalRules.ShowTitle(setting): boolean        -- titre sauf si les cinématiques sont désactivées
--   ArrivalRules.ExpectedCount(value): number?      -- attribut de vallée StationModels lu sans confiance
--   ArrivalRules.Summary(report): string            -- ligne « [Arrival] » de la sortie

local Settings = require(script.Parent.Parent.Types.Settings)

export type Status = "Waiting" | "Ready" | "Settled" | "Timeout"

export type LoadState = {
	elapsed: number, -- secondes depuis le début de l'attente
	timeout: number, -- secondes : au-delà, on continue quand même ("Timeout")
	minimum: number, -- secondes : écran gardé au moins ce temps (pas de clignotement)
	streamDone: boolean, -- demandes RequestStreamAroundAsync terminées (ou StreamingEnabled coupé)
	expected: number?, -- modèles de la station annoncés par le serveur ; nil = inconnu
	present: number, -- modèles de la station présents chez le client (au moins une pièce)
	preloaded: boolean, -- préchargement (ContentProvider) des modèles présents terminé
	stableFor: number, -- secondes depuis le dernier changement du nombre de modèles présents
	settle: number, -- secondes de stabilité qui suffisent quand le compte attendu n'est pas atteint ou inconnu
	-- Audit C-02 (2026-12-11) : forêt proche (sapins de MET_Map.Forest près de l'avatar). nil : pas d'attente de forêt.
	forestStableFor: number?, -- secondes depuis le dernier changement du nombre de sapins proches
	forestSettle: number?, -- secondes de stabilité exigées
}

export type Report = {
	kind: string, -- "retour" | "premier lancement"
	seconds: number, -- durée du chargement
	present: number,
	expected: number?,
	status: Status,
	stream: string, -- "ok" | "timeout" | "off"
	forest: number?, -- audit C-02 : sapins proches présents à la fin (nil : pas de forêt suivie)
	timeout: number?, -- délai max appliqué (selon l'appareil, audit C-16)
}

local ENUM = Settings.Enums.Cinematics

local ArrivalRules = {}

local function finite(x: number): boolean
	return x == x and math.abs(x) < math.huge
end

function ArrivalRules.Smooth(u: number): number
	if not finite(u) then
		return if u == math.huge then 1 else 0
	end
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Ordre : délai max d'abord (on n'attend jamais plus), puis écran minimal, puis chargement du flux et préchargement,
-- puis forêt proche stable (si demandée, audit C-02),
-- puis station complète (compte attendu atteint) ou stable depuis `settle` s (modèles hors du rayon de streaming :
-- ils n'arriveront pas tant que le joueur est loin, inutile d'attendre le délai max).
function ArrivalRules.LoadStatus(state: LoadState): Status
	local elapsed = if finite(state.elapsed) then state.elapsed else math.huge
	if elapsed >= state.timeout then
		return "Timeout"
	end
	if elapsed < state.minimum or not state.streamDone or not state.preloaded then
		return "Waiting"
	end
	-- Audit C-02 : la forêt proche doit avoir fini d'arriver (compte stable), dans le même délai max.
	local forestSettle = state.forestSettle
	if forestSettle ~= nil then
		local forestStable = state.forestStableFor
		if forestStable == nil or not finite(forestStable) or forestStable < forestSettle then
			return "Waiting"
		end
	end
	local expected = state.expected
	if expected ~= nil and state.present >= expected then
		return "Ready"
	end
	if state.stableFor >= state.settle then
		return "Settled"
	end
	return "Waiting"
end

-- 1 = écran plein, 0 = jeu visible ; fondu adouci de `fade` s.
function ArrivalRules.CoverAlpha(t: number, fade: number): number
	if fade <= 0 then
		return if t >= 0 then 0 else 1
	end
	return 1 - ArrivalRules.Smooth(t / fade)
end

function ArrivalRules.TitleDuration(fadeIn: number, hold: number, fadeOut: number): number
	return math.max(fadeIn, 0) + math.max(hold, 0) + math.max(fadeOut, 0)
end

-- 0 = invisible, 1 = pleinement visible. t = secondes depuis l'apparition du titre.
function ArrivalRules.TitleAlpha(t: number, fadeIn: number, hold: number, fadeOut: number): number
	if not finite(t) or t < 0 then
		return 0
	end
	local total = ArrivalRules.TitleDuration(fadeIn, hold, fadeOut)
	if t >= total then
		return 0
	end
	local rise = if fadeIn > 0 then ArrivalRules.Smooth(t / fadeIn) else 1
	local fall = if fadeOut > 0 then ArrivalRules.Smooth((total - t) / fadeOut) else 1
	return math.min(rise, fall)
end

-- Densité relative de la neige : part de `start` (réduite, pendant que le moteur finit de charger) et monte jusqu'à 1
-- en `ramp` s ; après `endAt` (fin de l'arrivée), redescend à 0 en `out` s. t = secondes depuis le début du fondu.
function ArrivalRules.SnowFactor(t: number, start: number, ramp: number, out: number, endAt: number?): number
	if not finite(t) or t < 0 then
		return math.clamp(start, 0, 1)
	end
	local low = math.clamp(start, 0, 1)
	local rise = if ramp > 0 then ArrivalRules.Smooth(t / ramp) else 1
	local factor = low + (1 - low) * rise
	if endAt ~= nil and t > endAt then
		local fall = if out > 0 then 1 - ArrivalRules.Smooth((t - endAt) / out) else 0
		factor *= fall
	end
	return math.clamp(factor, 0, 1)
end

-- Particules par seconde : base x réglage « Flocons et météo » (0..100 %, 100 si illisible) x facteur.
function ArrivalRules.SnowRate(baseRate: number, percent: number?, factor: number): number
	local p = if typeof(percent) == "number" and finite(percent) then math.clamp(percent, 0, 100) else 100
	local f = if finite(factor) then math.clamp(factor, 0, 1) else 0
	local base = if finite(baseRate) then math.max(baseRate, 0) else 0
	return base * p / 100 * f
end

-- Titre « Bon retour dans ta station » : montré sauf si le joueur a désactivé les cinématiques (écran Paramètres).
function ArrivalRules.ShowTitle(setting: number?): boolean
	return setting ~= ENUM.Off
end

-- Attribut StationModels de la vallée (posé par ValleyService) : entier positif ou nul, sinon inconnu.
function ArrivalRules.ExpectedCount(value: unknown): number?
	if typeof(value) ~= "number" or not finite(value) or value < 0 then
		return nil
	end
	return math.floor(value)
end

local function seconds(x: number): string
	return string.format("%.2f", if finite(x) then x else -1)
end

function ArrivalRules.Summary(report: Report): string
	local expected = if report.expected ~= nil then tostring(report.expected) else "?"
	local timedOut = if report.status == "Timeout" then "oui" else "non"
	local forest = if report.forest ~= nil then `, sapins proches {report.forest}` else ""
	local limit = if report.timeout ~= nil then ` (délai max {seconds(report.timeout)} s)` else ""
	return `[Arrival] {report.kind} : chargement {seconds(report.seconds)} s, station {report.present}/{expected} modèles prêts, fin {report.status}, délai max atteint : {timedOut}{limit}, flux {report.stream}{forest}`
end

return table.freeze(ArrivalRules)
