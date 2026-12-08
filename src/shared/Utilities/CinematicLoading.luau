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

return table.freeze(CinematicLoading)
