--!strict
-- LoadingVeilRules : règles PURES du voile de chargement plein écran posé dès la 1re image (ReplicatedFirst/MET_LoadingVeil) : quand le lever, délai maximum, durée du fondu, animation douce, passage de main à l'écran de démarrage. Propriétaire : lead-luau-developer.
--
-- Demande du créateur (2026-12-10) : « quand on ouvre le jeu, la map se met à bugger et les décors apparaissent ». Un
-- voile opaque (style Carnet de Steve) couvre l'écran dès la 1re image et ne se lève qu'une fois :
-- - le jeu chargé (game:IsLoaded()) ;
-- - le monde prêt autour du point d'apparition (`worldReady` : CinematicController, à la fin du chargement de la station
--   par ArrivalLoader : vallée occupée, dossier Station, personnage, RequestStreamAroundAsync, modèles préchargés ; ou
--   arrivée impossible / finie) ;
-- - les décors proches préchargés (`nearbyPreloaded` : ContentProvider:PreloadAsync sur les pièces autour de l'avatar,
--   au plus PreloadMaxSeconds s) ;
-- - l'écran de démarrage construit (`bootReady` : BootController, aussi quand il est sauté ou en échec).
-- Chargement du début allongé (consigne du créateur du 2026-12-11, Utilities/StartupLoadRules) : quand l'écran de
-- démarrage (UI/BootScreen, opaque) est construit et actif (`bootCovers`, BootController), le voile se lève dès que le
-- jeu est chargé : c'est l'écran de démarrage, avec ses astuces et sa barre, qui couvre tout le chargement de la carte.
-- Sans écran de démarrage (MET_SkipBoot, échec) : règle d'avant (monde prêt et décors proches préchargés).
-- Jamais bloqué : au-delà de MaxSeconds (20 s, règle < 60 s) le voile se lève quand même. Puis fondu vers l'écran
-- suivant (avertissement des flashs ou chargement / « Jouer » de UI/BootScreen, qui attend le voile : BootMayProceed).
-- Testé par tests/unit/LoadingVeil.spec.
--
-- API :
--   LoadingVeilRules.Decide(input): Decision                 -- "Wait" | "Lift" | "Timeout"
--   LoadingVeilRules.BootMayProceed(state, waited): boolean  -- l'écran de démarrage peut ouvrir l'avertissement
--   LoadingVeilRules.FadeSeconds(reduced): number
--   LoadingVeilRules.Dots(t): number                         -- 1 à 3 points de suspension
--   LoadingVeilRules.Breath(t, reduced): number              -- respiration du logo (échelle ; 1 si mouvements réduits)
--   LoadingVeilRules.DotAlpha(t, index, reduced): number     -- flocons du logo allumés tour à tour (0..1)
--   LoadingVeilRules.Summary(decision, elapsed, input): string  -- ligne « [LoadingVeil] » de la sortie

export type Decision = "Wait" | "Lift" | "Timeout"

export type Input = {
	elapsed: number, -- secondes depuis la pose du voile
	gameLoaded: boolean,
	worldReady: boolean,
	nearbyPreloaded: boolean,
	bootReady: boolean,
	bootCovers: boolean?, -- écran de démarrage construit et actif (opaque) : il prend le relais du voile
}

local LoadingVeilRules = {}

-- Attributs LOCAUX du joueur (posés par le client, jamais répliqués ni lus par le serveur). La valeur de State est
-- recopiée telle quelle dans ReplicatedFirst/MET_LoadingVeil (il pose le voile avant que Shared ne soit répliqué).
LoadingVeilRules.Attributes = table.freeze({
	State = "MET_LoadingVeil", -- "Up" | "Lifting" | "Done" (voile) ; nil = pas de voile (place de test, aperçu)
	WorldReady = "MET_VeilWorldReady", -- true : CinematicController (station chargée, ou arrivée finie / impossible)
	BootReady = "MET_VeilBootReady", -- true : BootController (écran de démarrage construit, sauté ou en échec)
	BootCovers = "MET_VeilBootCovers", -- true : BootController (écran de démarrage construit ET actif : il couvre)
})

LoadingVeilRules.MinSeconds = 0.8 -- voile gardé au moins ce temps (pas de clignement)
LoadingVeilRules.MaxSeconds = 20 -- au-delà, levé quand même (jamais bloqué)
LoadingVeilRules.BootGrace = 3 -- l'écran de démarrage n'attend plus un voile resté levé au-delà de MaxSeconds + ceci
LoadingVeilRules.PreloadMaxSeconds = 4 -- préchargement des décors proches : au plus ce temps
LoadingVeilRules.PreloadRadius = 220 -- studs autour de l'avatar
LoadingVeilRules.PreloadMaxParts = 600 -- pièces envoyées au plus à PreloadAsync
LoadingVeilRules.FadeNormal = 0.6
LoadingVeilRules.FadeReduced = 0.2
LoadingVeilRules.DotsPeriod = 0.45 -- secondes par point de suspension
LoadingVeilRules.BreathPeriod = 3.2 -- secondes par respiration du logo
LoadingVeilRules.BreathAmplitude = 0.025
LoadingVeilRules.FlakeCount = 3
LoadingVeilRules.FlakePeriod = 1.8 -- secondes pour un tour des flocons

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Décision à chaque contrôle. Un temps invalide (NaN, infini) lève le voile : jamais d'écran bloqué.
function LoadingVeilRules.Decide(input: Input): Decision
	local elapsed = input.elapsed
	if typeof(elapsed) ~= "number" or not finite(elapsed) or elapsed >= LoadingVeilRules.MaxSeconds then
		return "Timeout"
	end
	if elapsed < LoadingVeilRules.MinSeconds then
		return "Wait"
	end
	if input.gameLoaded and input.bootReady and input.bootCovers == true then
		return "Lift" -- l'écran de démarrage couvre le chargement (astuces, barre)
	end
	if input.gameLoaded and input.worldReady and input.nearbyPreloaded and input.bootReady then
		return "Lift"
	end
	return "Wait"
end

-- L'écran de démarrage (avertissement des flashs, carte, « Jouer ») attend que le voile soit levé. Pas de voile (nil :
-- place de test, aperçu UI/LaunchUiDemo) ou valeur inconnue : il continue. Garde-fou : un voile resté « Up » au-delà
-- de MaxSeconds + BootGrace (script en échec) n'est plus attendu.
function LoadingVeilRules.BootMayProceed(state: unknown, waited: number): boolean
	if state ~= "Up" and state ~= "Lifting" then
		return true
	end
	if typeof(waited) ~= "number" or not finite(waited) then
		return true
	end
	return waited >= LoadingVeilRules.MaxSeconds + LoadingVeilRules.BootGrace
end

function LoadingVeilRules.FadeSeconds(reduced: boolean): number
	return if reduced then LoadingVeilRules.FadeReduced else LoadingVeilRules.FadeNormal
end

function LoadingVeilRules.Dots(t: number): number
	if typeof(t) ~= "number" or not finite(t) or t < 0 then
		return 1
	end
	return math.floor(t / LoadingVeilRules.DotsPeriod) % 3 + 1
end

function LoadingVeilRules.Breath(t: number, reduced: boolean): number
	if reduced or typeof(t) ~= "number" or not finite(t) then
		return 1
	end
	return 1 + LoadingVeilRules.BreathAmplitude * math.sin(2 * math.pi * t / LoadingVeilRules.BreathPeriod)
end

-- Flocon `index` (1..FlakeCount) : allumé tour à tour, en douceur. Mouvements réduits : tous allumés, fixes.
function LoadingVeilRules.DotAlpha(t: number, index: number, reduced: boolean): number
	if reduced or typeof(t) ~= "number" or not finite(t) then
		return 1
	end
	local count = LoadingVeilRules.FlakeCount
	local phase = (t / LoadingVeilRules.FlakePeriod) % 1 -- 0..1 sur un tour
	local center = (index - 0.5) / count
	local distance = math.abs(phase - center)
	distance = math.min(distance, 1 - distance) -- tour circulaire
	local glow = math.clamp(1 - distance * count, 0, 1)
	return 0.35 + 0.65 * glow
end

local function yes(value: boolean): string
	return if value then "oui" else "non"
end

function LoadingVeilRules.Summary(decision: Decision, elapsed: number, input: Input): string
	local seconds = if typeof(elapsed) == "number" and finite(elapsed) then elapsed else -1
	return string.format(
		"[LoadingVeil] levé après %.2f s (%s) : jeu %s, monde %s, décors %s, démarrage %s, relais de l'écran de démarrage %s",
		seconds,
		if decision == "Timeout" then "délai max" else "prêt",
		yes(input.gameLoaded),
		yes(input.worldReady),
		yes(input.nearbyPreloaded),
		yes(input.bootReady),
		yes(input.bootCovers == true)
	)
end

return table.freeze(LoadingVeilRules)
