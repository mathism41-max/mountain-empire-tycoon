--!strict
-- Streaming (Config) : réglages des correctifs du chargement par morceaux (audit docs/reports/perf-chargement-fable-2026-12-11.md : C-01 à C-06, C-14, C-16) : valeurs attendues du place, compteur d'instances par station, hauteur des visiteurs, foule R15, téléports serveur, arrivée élargie, apparitions étalées. Propriétaire : lead-luau-developer.
--
-- Valeurs d'AFFICHAGE et de diagnostic seulement : aucun effet sur l'argent, la progression ou la sauvegarde.
-- Règles pures : Utilities/StreamingRules (tests/unit/Streaming.spec). Utilisé par Services/StreamingGuardService,
-- Services/TeleportStream, Controllers/VisitorController, Characters/R15Rig, Cinematic/ArrivalLoader,
-- Controllers/CinematicController, Controllers/QuarterController.
-- Réglages du place (rayon, SLIM) : NON modifiés ici. `Expected` décrit seulement ce que le code attend (DEC-044 ;
-- docs/TechnicalArchitecture.md §6) ; un écart est signalé par la ligne `[Streaming]`, jamais corrigé par le code.

export type ExpectedValue = string | number | boolean

export type GroundConfig = {
	RetrySeconds: number, -- rayon raté (terrain pas encore chargé) : nouvel essai au plus tôt après ce temps
	MissGraceSeconds: number, -- figurant rangé tant que le sol manque, au plus ce temps ; ensuite hauteur de repli
}

export type CrowdConfig = {
	HoldSeconds: number, -- au démarrage, foule cachée au plus ce temps en attendant les gabarits R15
	TemplatePreloadSeconds: number, -- préchargement (ContentProvider) des gabarits R15 : au plus ce temps
}

export type TeleportConfig = {
	MinStuds: number, -- en deçà, déplacement direct (la destination est déjà dans le rayon chargé)
	RequestTimeout: number, -- secondes passées à Player:RequestStreamAroundAsync (serveur)
	MaxWaitSeconds: number, -- depuis l'acceptation : le personnage est déplacé au plus tard à ce moment
}

export type ArrivalConfig = {
	FocusDistances: { number }, -- studs devant l'avatar (champ de la caméra) : points demandés au moteur
	FocusAnglesDeg: { number }, -- écarts horizontaux autour du regard, pour chaque distance
	ForestStuds: number, -- sapins (MET_Map.Forest) comptés à moins de cette distance à plat de l'avatar
	ForestSettle: number, -- secondes : compte des sapins proches stable depuis ce temps = forêt arrivée
	ForestCheckSeconds: number, -- cadence du compte des sapins proches
	LoadTimeout: number, -- délai max de l'arrivée (PS5, PC) ; remplace Cinematics.Arrival.LoadTimeout
	LoadTimeoutTouch: number, -- délai max sur un appareil tactile sans clavier ni manette (téléphone, tablette)
}

export type AppearConfig = {
	BudgetMs: number, -- clonage des maisons de quartier : temps au plus par image (PS5, PC)
	BudgetMsTouch: number, -- idem sur tactile
	FadeSeconds: number, -- fondu d'apparition et fondu croisé proche / lointain
	FadeReducedSeconds: number, -- « Réduire les mouvements » : fondu gardé, plus court, sans mouvement
	MaxFading: number, -- maisons en fondu à la fois ; au-delà, affichage direct
}

export type StreamingConfig = {
	Expected: { [string]: ExpectedValue }, -- propriétés de Workspace attendues (lues sous pcall, comparées par nom)
	Logged: { string }, -- propriétés de Workspace lues et écrites dans la ligne `[Streaming]`, dans cet ordre
	StationInstanceWarn: number, -- instances du dossier Station d'une vallée : avertissement au-delà
	StationCountSeconds: number, -- cadence du compte (serveur)
	StationInstancesAttribute: string, -- attribut de vallée posé par le serveur (diagnostic seulement)
	Ground: GroundConfig,
	Crowd: CrowdConfig,
	Teleport: TeleportConfig,
	Arrival: ArrivalConfig,
	Appear: AppearConfig,
}

local Streaming: StreamingConfig = {
	-- Valeurs notées dans docs/TechnicalArchitecture.md §6 et tools/studio/BuildMountain.luau (DEC-044). Enum : par nom.
	Expected = table.freeze({
		StreamingEnabled = true,
		StreamingTargetRadius = 3072,
		StreamingMinRadius = 64,
		StreamingIntegrityMode = "PauseOutsideLoadedArea",
		StreamOutBehavior = "Opportunistic",
	}),
	Logged = table.freeze({
		"StreamingEnabled",
		"StreamingTargetRadius",
		"StreamingMinRadius",
		"StreamingIntegrityMode",
		"StreamOutBehavior",
		"ModelStreamingBehavior",
	}),
	StationInstanceWarn = 2000, -- même plafond que StationModels.DecorInstanceBudget (audit C-14)
	StationCountSeconds = 60,
	StationInstancesAttribute = "StationInstances",
	Ground = table.freeze({
		RetrySeconds = 0.5,
		MissGraceSeconds = 6,
	}),
	Crowd = table.freeze({
		HoldSeconds = 5,
		TemplatePreloadSeconds = 3,
	}),
	Teleport = table.freeze({
		MinStuds = 300,
		RequestTimeout = 3,
		-- Sous UI/SummitUi MOVE_TIMEOUT (2,5 s après la réponse) : le noir du client est encore tenu quand le personnage
		-- bouge, puis SETTLE (0,25 s) avant le retour de l'image.
		MaxWaitSeconds = 2,
	}),
	Arrival = table.freeze({
		FocusDistances = table.freeze({ 400, 800 }),
		FocusAnglesDeg = table.freeze({ -30, 0, 30 }),
		ForestStuds = 600,
		ForestSettle = 1,
		ForestCheckSeconds = 0.25,
		LoadTimeout = 8,
		LoadTimeoutTouch = 10,
	}),
	Appear = table.freeze({
		BudgetMs = 2,
		BudgetMsTouch = 3,
		FadeSeconds = 0.3,
		FadeReducedSeconds = 0.15,
		MaxFading = 8,
	}),
}

assert(Streaming.StationInstanceWarn > 0 and Streaming.StationCountSeconds >= 5, "[Config.Streaming] compteur")
assert(
	Streaming.Ground.RetrySeconds > 0 and Streaming.Ground.MissGraceSeconds >= Streaming.Ground.RetrySeconds,
	"[Config.Streaming] sol : nouvel essai <= délai de grâce"
)
assert(
	Streaming.Crowd.TemplatePreloadSeconds <= Streaming.Crowd.HoldSeconds,
	"[Config.Streaming] foule : préchargement <= attente"
)
assert(
	Streaming.Teleport.MaxWaitSeconds > 0 and Streaming.Teleport.MaxWaitSeconds < 2.5,
	"[Config.Streaming] téléport : attente sous le délai du client (2,5 s)"
)
assert(
	Streaming.Arrival.LoadTimeout <= Streaming.Arrival.LoadTimeoutTouch and Streaming.Arrival.LoadTimeoutTouch < 20,
	"[Config.Streaming] arrivée : délai tactile >= délai PS5, et sous le délai max du voile (20 s)"
)
assert(
	Streaming.Appear.FadeReducedSeconds <= Streaming.Appear.FadeSeconds and Streaming.Appear.BudgetMs > 0,
	"[Config.Streaming] apparitions"
)

return table.freeze(Streaming)
