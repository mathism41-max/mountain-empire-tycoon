--!strict
-- CinematicLoading : règles pures du chargement des cinématiques : points de streaming le long de la trajectoire de la caméra (échéancier), « monde prêt » avant un palier, rattrapage de l'ouverture du village. Propriétaire : lead-luau-developer.
--
-- Pourquoi (retour PS5 du 2026-12-08 : « des objets au loin disparaissent pendant la cinématique ») : sous
-- StreamingEnabled, le client ne garde que ce qui est autour de son point de réplication (le personnage), dans un rayon
-- que le moteur peut réduire selon la mémoire de l'appareil, et StreamOutBehavior « Opportunistic » décharge le reste.
-- Une demande unique avant le départ ne suffit pas : la zone demandée peut être déchargée pendant le vol. On redemande
-- donc, quelques secondes AVANT que la caméra y passe, le chargement autour de sa position et d'un point devant elle
-- (sur son axe de regard). Les points proches d'une demande récente sont sautés (coût borné).
--
-- API :
--   CinematicLoading.Plan(duration, sample, options): { Entry }
--     sample(t) -> (position caméra, direction du regard) ; points triés par instant, au plus options.maxPoints.
--   CinematicLoading.Due(plan, cursor, t, lead): (cursor, { Vector3 })   -- points à demander maintenant
--   CinematicLoading.WorldReady(state): boolean   -- palier : profil, vallée occupée par le joueur, personnage, station
--   CinematicLoading.NeedsCatchUp(done, seen, seenId): boolean   -- événement passé mais cinématique jamais vue
--   CinematicLoading.Prune(queue, t, grace): ({ Entry }, number)  -- file sans les points déjà dépassés (+ nombre retiré)
--   CinematicLoading.NewStats(): Stats                            -- bilan vide
--   CinematicLoading.Summary(label, stats): string                -- ligne « [StreamKeeper] » de la sortie
--
-- Vérification du 2026-12-09 (demande du Studio Director : « StreamKeeper charge-t-il vraiment devant la caméra ? ») :
-- une demande ne sert que si le moteur a fini de charger AVANT que la caméra passe au point (`at`). Les demandes
-- encore en file quand la caméra est déjà passée sont abandonnées (Prune : la file ne prend plus de retard sur les
-- points suivants), et chaque demande est classée « à temps » ou « en retard » (Stats, résumé à la fin).

export type Entry = { at: number, point: Vector3 }

export type Options = {
	step: number, -- secondes entre deux échantillons de la trajectoire
	lookDistance: number, -- studs : point demandé devant la caméra, sur son axe de regard
	minSpacing: number, -- studs : un point plus proche qu'une demande récente est sauté
	refresh: number, -- secondes : au-delà, un point proche est redemandé (la zone a pu être déchargée)
	maxPoints: number, -- plafond de demandes par cinématique
}

export type Sampler = (t: number) -> (Vector3, Vector3)

export type WorldState = {
	loaded: boolean, -- DataState == "Loaded"
	hasValley: boolean, -- modèle de la vallée et son repère présents chez le client
	occupiedByMe: boolean, -- vallée "Occupied" et OwnerUserId == ce joueur (station reconstruite par le serveur)
	hasRoot: boolean, -- personnage et HumanoidRootPart présents
	hasStation: boolean, -- dossier Station de la vallée présent chez le client
}

-- Bilan des demandes d'une cinématique (client/Cinematic/StreamKeeper).
export type Stats = {
	requested: number, -- demandes envoyées au moteur
	onTime: number, -- terminées avant le passage de la caméra au point
	late: number, -- terminées après son passage (zone peut-être vue vide)
	failed: number, -- erreur du moteur (pcall)
	dropped: number, -- abandonnées dans la file : la caméra était déjà passée
	pending: number, -- encore en cours à la fin de la cinématique
	maxWait: number, -- secondes : attente la plus longue d'une demande
}

local CinematicLoading = {}

local EPS = 1e-3

local function finite(v: Vector3): boolean
	return v.X == v.X
		and v.Y == v.Y
		and v.Z == v.Z
		and math.abs(v.X) < math.huge
		and math.abs(v.Y) < math.huge
		and math.abs(v.Z) < math.huge
end

local function tryAdd(plan: { Entry }, at: number, point: Vector3, options: Options)
	if #plan >= options.maxPoints or not finite(point) then
		return
	end
	for index = #plan, 1, -1 do
		local entry = plan[index]
		if at - entry.at >= options.refresh then
			break
		end
		if (entry.point - point).Magnitude < options.minSpacing then
			return
		end
	end
	table.insert(plan, { at = at, point = point })
end

function CinematicLoading.Plan(duration: number, sample: Sampler, options: Options): { Entry }
	local plan: { Entry } = {}
	if not (duration == duration) or duration < 0 or options.step <= 0 then
		return plan
	end
	local count = math.ceil(duration / options.step - EPS)
	for index = 0, count do
		local t = math.min(index * options.step, duration)
		local position, direction = sample(t)
		tryAdd(plan, t, position, options)
		if direction.Magnitude > EPS and options.lookDistance > 0 then
			tryAdd(plan, t, position + direction.Unit * options.lookDistance, options)
		end
	end
	return plan
end

-- Points dont l'instant est atteint dans `lead` secondes ; `cursor` = index de la prochaine entrée (1 au départ).
function CinematicLoading.Due(plan: { Entry }, cursor: number, t: number, lead: number): (number, { Vector3 })
	local due: { Vector3 } = {}
	while cursor <= #plan and plan[cursor].at <= t + lead do
		table.insert(due, plan[cursor].point)
		cursor += 1
	end
	return cursor, due
end

function CinematicLoading.WorldReady(state: WorldState): boolean
	return state.loaded and state.hasValley and state.occupiedByMe and state.hasRoot and state.hasStation
end

-- Rattrapage (2026-12-08) : l'événement a eu lieu (ex. village ouvert) mais la cinématique n'a jamais été vue.
function CinematicLoading.NeedsCatchUp(done: boolean, seen: { [string]: true }, seenId: string): boolean
	return done and seen[seenId] == nil
end

-- File d'attente : garde l'ordre, retire les points dont la caméra est passée depuis plus de `grace` s.
function CinematicLoading.Prune(queue: { Entry }, t: number, grace: number): ({ Entry }, number)
	local kept: { Entry } = {}
	local dropped = 0
	for _, entry in queue do
		if entry.at + grace < t then
			dropped += 1
		else
			table.insert(kept, entry)
		end
	end
	return kept, dropped
end

function CinematicLoading.NewStats(): Stats
	return { requested = 0, onTime = 0, late = 0, failed = 0, dropped = 0, pending = 0, maxWait = 0 }
end

function CinematicLoading.Summary(label: string, stats: Stats): string
	local wait = if stats.maxWait == stats.maxWait then stats.maxWait else -1
	return `[StreamKeeper] {label} : {stats.requested} demandes, {stats.onTime} à temps, {stats.late} en retard, {stats.failed} échecs, {stats.dropped} abandonnées (caméra déjà passée), {stats.pending} en cours à la fin, attente max {string.format(
		"%.2f",
		wait
	)} s`
end

return table.freeze(CinematicLoading)
