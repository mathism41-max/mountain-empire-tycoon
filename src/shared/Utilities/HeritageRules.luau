--!strict
-- HeritageRules : règles PURES des vestiges d'Émile (états, réparer, dégager, chevauchement avec les objets du joueur, état initial d'un profil migré, sauvegarde et attribut). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Le serveur (HeritageService, migration PlayerData v6 -> v7) DÉCIDE avec ces règles ; le
-- client (BuildController) les applique seulement pour l'aperçu (« La clôture d'Émile sera dégagée »).
-- Testé par tests/unit/Heritage.spec. Coordonnées du plan local de la vallée en STUDS (positions de la Config en
-- mètres x World.StudsPerMeter). Références : GDD v1.4 §11.1, DEC-030, DEC-031, docs/TechnicalArchitecture.md §8 terdecies.
--
-- Règles (GDD v1.4 §11.1, E1, E2) :
-- - Dégager (« remplacer ») : vestige dégageable (Config.clearable) et en ruine ; 0 € débité, 0 € remboursé, aucune prime,
--   aucun objectif ; irréversible au chapitre 1. Portée : clearReach (vieux panneaux : 12 m) ou Limits.MaxBuildReach.
-- - Réparer : vestige réparable (la vieille buvette) et en ruine ; la pose de l'objet de remplacement (café niv. 1 à la
--   place fixe) est faite par ConstructionService avec tous ses contrôles (un café existe déjà -> Cap ; Funds...).
-- - Une pose valide qui chevauche un vestige dégageable en ruine le dégage à la même pression (ClearedByPlacement) ;
--   un vestige NON dégageable est hors des zones constructibles (Config, testé) : une pose ne peut jamais le toucher.
-- - Chargement et migration v6 -> v7 (DEC-030) : un vestige en ruine que touche un objet déjà construit (bâtiment,
--   piste, téléski) est « dégagé », sans argent ; une buvette « réparée » dont le café n'existe plus revient en ruine.

local BuildGeometry = require(script.Parent.BuildGeometry)
local Buildings = require(script.Parent.Parent.Config.Buildings)
local CustomizeRules = require(script.Parent.CustomizeRules)
local Heritage = require(script.Parent.Parent.Config.Heritage)
local HeritageTypes = require(script.Parent.Parent.Types.Heritage)
local Limits = require(script.Parent.Parent.Config.Limits)
local NewStartLayout = require(script.Parent.NewStartLayout)
local Station = require(script.Parent.Parent.Types.Station)
local World = require(script.Parent.Parent.Config.World)

type VestigeSpec = Heritage.VestigeSpec
type VestigeState = HeritageTypes.VestigeState
type SavedStates = HeritageTypes.SavedStates
type ActionError = Station.ActionError

-- Forme minimale d'un bâtiment posé (enregistrement serveur ou attributs côté client).
export type PlacedBuilding = { kind: string, x: number, z: number, rot: number, fineRot: number? }

-- Forme minimale de la station (enregistrements serveur, profil décodé) : listes seulement lues.
export type StationLike = {
	buildings: { PlacedBuilding },
	slopes: { { width: number, points: { Vector2 } } },
	lifts: { { bottom: Vector2, top: Vector2 } },
}

-- Changement d'état décidé au chargement (Revalidate), à journaliser par l'appelant.
export type Change = { id: string, from: VestigeState, to: VestigeState, reason: string }

local CLEARED = HeritageTypes.CLEARED
local PATH_STEP = 2 -- studs : pas d'échantillonnage d'une piste ou d'un téléski contre une emprise
local ID_MAX_LENGTH = 32

local HeritageRules = {}

-- ===== Catalogue =====

function HeritageRules.GetSpec(id: unknown): VestigeSpec?
	if typeof(id) ~= "string" or #id < 1 or #id > ID_MAX_LENGTH then
		return nil
	end
	return NewStartLayout.HeritageSpec(id) -- nouveau début (lot 1) : vestige à sa place du moment
end

function HeritageRules.IsVestigeId(id: unknown): boolean
	return HeritageRules.GetSpec(id) ~= nil
end

-- Validateur des Remotes HeritageRepair / HeritageClear : EXACTEMENT un argument, identifiant du catalogue.
function HeritageRules.IsValidRequest(id: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and HeritageRules.IsVestigeId(id)
end

-- Centre de l'emprise dans le plan local (studs, arrondi au demi-stud comme les bâtiments).
function HeritageRules.Center(spec: VestigeSpec): Vector2
	local s = World.StudsPerMeter
	return BuildGeometry.SnapPoint(Vector2.new(spec.x * s, spec.z * s))
end

function HeritageRules.Yaw(spec: VestigeSpec): number
	return math.rad(spec.rotDeg)
end

-- ===== États =====

function HeritageRules.StateOf(states: SavedStates, id: string): (VestigeState, number?)
	local value = states[id]
	if value == nil or value == HeritageTypes.RUIN then
		return "Ruin", nil
	elseif value == CLEARED then
		return "Cleared", nil
	end
	return "Repaired", value
end

-- Écrit l'état d'un vestige dans la table de travail (celle du service propriétaire, ou une copie dans un test).
function HeritageRules.SetState(states: SavedStates, id: string, state: VestigeState, objectId: number?)
	if state == "Ruin" then
		states[id] = nil
	elseif state == "Cleared" then
		states[id] = CLEARED
	else
		assert(objectId ~= nil and objectId >= 1, "[HeritageRules] objet de remplacement attendu")
		states[id] = objectId
	end
end

-- Nombre de vestiges de la liste qui sont dégagés.
function HeritageRules.ClearedCount(states: SavedStates, ids: { string }): number
	local count = 0
	for _, id in ids do
		if states[id] == CLEARED then
			count += 1
		end
	end
	return count
end

-- Vestiges d'une mission (Config.mission), dans l'ordre du catalogue.
function HeritageRules.MissionVestiges(missionId: string): { string }
	local list: { string } = {}
	for _, id in Heritage.Order do
		if (NewStartLayout.HeritageSpec(id) :: VestigeSpec).mission == missionId then
			table.insert(list, id)
		end
	end
	return list
end

-- ===== Géométrie =====

-- L'emprise (centre, taille, yaw ; studs) chevauche-t-elle celle du vestige ?
function HeritageRules.TouchesRect(spec: VestigeSpec, center: Vector2, size: Vector2, yaw: number): boolean
	return BuildGeometry.RectsOverlap(HeritageRules.Center(spec), spec.size, HeritageRules.Yaw(spec), center, size, yaw)
end

function HeritageRules.TouchesBuilding(spec: VestigeSpec, placed: PlacedBuilding): boolean
	local building = Buildings.Specs[placed.kind]
	if building == nil then
		return false
	end
	local turn = CustomizeRules.Turn(placed.rot, placed.fineRot)
	return HeritageRules.TouchesRect(
		spec,
		Vector2.new(placed.x, placed.z),
		building.footprint,
		BuildGeometry.YawOf(turn)
	)
end

-- Une ligne brisée de demi-largeur `halfWidth` (piste, téléski) passe-t-elle sur le vestige ?
function HeritageRules.TouchesPath(spec: VestigeSpec, path: { Vector2 }, halfWidth: number): boolean
	if #path == 0 then
		return false
	end
	local center, yaw = HeritageRules.Center(spec), HeritageRules.Yaw(spec)
	local function near(p: Vector2): boolean
		return BuildGeometry.DistanceToRect(p, center, spec.size, yaw) < halfWidth
	end
	if near(path[1]) then
		return true
	end
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local length = (b - a).Magnitude
		local steps = math.max(1, math.ceil(length / PATH_STEP))
		for step = 1, steps do
			if near(a:Lerp(b, step / steps)) then
				return true
			end
		end
	end
	return false
end

-- Le vestige est-il touché par un objet de la station (bâtiment, piste, téléski) ? ignoreObjectId : l'objet qui
-- REMPLACE ce vestige (la buvette réparée est le café posé à sa place) n'est pas un chevauchement.
function HeritageRules.TouchedByStation(spec: VestigeSpec, station: StationLike, ignoreObjectId: number?): boolean
	for _, placed in station.buildings do
		if (placed :: any).id ~= ignoreObjectId and HeritageRules.TouchesBuilding(spec, placed) then
			return true
		end
	end
	-- DEC-051 : le vieux télésiège est une ligne aérienne (non dégageable) dans le couloir des pistes, sur la ligne
	-- EmileChair : une piste passe dessous, et aucune remontée ne le « dégage » au chargement (il sera réparé au
	-- chapitre 3 sur sa propre ligne).
	local aerial = spec.role == "Chairlift"
	for _, slope in station.slopes do
		local width = math.max(slope.width, World.SlopeMinWidth)
		if not aerial and HeritageRules.TouchesPath(spec, slope.points, width / 2) then
			return true
		end
	end
	for _, lift in station.lifts do
		if not aerial and HeritageRules.TouchesPath(spec, { lift.bottom, lift.top }, Heritage.LiftHalfWidth) then
			return true
		end
	end
	return false
end

-- État initial d'un profil existant (migration v6 -> v7, DEC-030) : vestiges touchés par un objet déjà construit
-- « dégagés » (sans argent), les autres en ruine. Aucune réparation n'est jamais supposée.
function HeritageRules.InitialStates(station: StationLike): SavedStates
	local states: SavedStates = {}
	for _, id in Heritage.Order do
		if HeritageRules.TouchedByStation(NewStartLayout.HeritageSpec(id) :: VestigeSpec, station, nil) then
			states[id] = CLEARED
		end
	end
	return states
end

-- Vestiges dégageables EN RUINE que la pose d'un bâtiment (genre, centre, cran fractionnaire) dégagerait à la même
-- pression (ordre du catalogue). Pour l'aperçu du client et la décision du serveur.
function HeritageRules.ClearedByPlacement(
	states: SavedStates,
	kind: string,
	x: number,
	z: number,
	turn: number
): { string }
	local list: { string } = {}
	local building = Buildings.Specs[kind]
	if building == nil then
		return list
	end
	local center, yaw = Vector2.new(x, z), BuildGeometry.YawOf(turn)
	for _, id in Heritage.Order do
		local spec = NewStartLayout.HeritageSpec(id) :: VestigeSpec
		if
			spec.clearable
			and HeritageRules.StateOf(states, id) == "Ruin"
			and HeritageRules.TouchesRect(spec, center, building.footprint, yaw)
		then
			table.insert(list, id)
		end
	end
	return list
end

-- Vestige NON dégageable (ou dégageable mais réparé : c'est alors un bâtiment, déjà refusé par Overlap) que la pose
-- toucherait. nil en jeu normal (ces vestiges sont hors des zones constructibles : garde-fou).
function HeritageRules.BlockingPlacement(states: SavedStates, kind: string, x: number, z: number, turn: number): string?
	local building = Buildings.Specs[kind]
	if building == nil then
		return nil
	end
	local center, yaw = Vector2.new(x, z), BuildGeometry.YawOf(turn)
	for _, id in Heritage.Order do
		local spec = NewStartLayout.HeritageSpec(id) :: VestigeSpec
		if
			not spec.clearable
			and HeritageRules.StateOf(states, id) == "Ruin"
			and HeritageRules.TouchesRect(spec, center, building.footprint, yaw)
		then
			return id
		end
	end
	return nil
end

-- ===== Actions =====

-- Dégager : (permis, refus). `from` = position locale du personnage (studs ; nil = hors de portée).
-- Refus : Invalid (inconnu, déjà dégagé ou réparé, jamais dégageable), Locked (dégagement prévu à un chapitre
-- ultérieur), TooFar (portée).
function HeritageRules.CheckClear(states: SavedStates, id: unknown, from: Vector2?): (boolean, ActionError?)
	local spec = HeritageRules.GetSpec(id)
	if spec == nil then
		return false, "Invalid"
	end
	if HeritageRules.StateOf(states, spec.id) ~= "Ruin" then
		return false, "Invalid"
	end
	if not spec.clearable then
		return false, if spec.repairFromChapter ~= nil then "Locked" else "Invalid"
	end
	local reach = if spec.clearReach then World.MetersToStuds(spec.clearReach) else Limits.MaxBuildReach
	if from == nil then
		return false, "TooFar"
	end
	local distance = BuildGeometry.DistanceToRect(from, HeritageRules.Center(spec), spec.size, HeritageRules.Yaw(spec))
	if distance > reach then
		return false, "TooFar"
	end
	return true, nil
end

-- Réparer : (permis, refus, réparation). Refus : Invalid (inconnu, pas réparable, pas en ruine), Locked
-- (réparation prévue à un chapitre ultérieur : vieux télésiège). La pose elle-même (zone, café existant, fonds,
-- portée, avatars) est contrôlée ensuite par ConstructionService.
function HeritageRules.CheckRepair(states: SavedStates, id: unknown): (boolean, ActionError?, Heritage.RepairSpec?)
	local spec = HeritageRules.GetSpec(id)
	if spec == nil then
		return false, "Invalid", nil
	end
	if HeritageRules.StateOf(states, spec.id) ~= "Ruin" then
		return false, "Invalid", nil
	end
	local repair = spec.repair
	if repair == nil then
		return false, if spec.repairFromChapter ~= nil then "Locked" else "Invalid", nil
	end
	return true, nil, repair
end

-- Pose de l'objet de remplacement : (genre, x, z, cran, degrés) dans le plan local (studs, demi-stud).
function HeritageRules.RepairPlacement(spec: VestigeSpec): (string?, number, number, number, number)
	local repair = spec.repair
	local center = HeritageRules.Center(spec)
	if repair == nil then
		return nil, center.X, center.Y, 0, 0
	end
	return repair.kind, center.X, center.Y, repair.rot, repair.fineRot
end

-- ===== Chargement =====

-- Identifiant d'un objet de la station du genre de la réparation, posé EXACTEMENT à la place de la réparation
-- (centre et cran) ; nil sinon. Le plus petit identifiant gagne (ordre stable).
function HeritageRules.AdoptableRepair(spec: VestigeSpec, station: StationLike): number?
	local kind, x, z, rot, fineRot = HeritageRules.RepairPlacement(spec)
	if kind == nil then
		return nil
	end
	local best: number? = nil
	for _, placed in station.buildings do
		local id = (placed :: any).id
		if
			placed.kind == kind
			and placed.x == x
			and placed.z == z
			and placed.rot == rot
			and (placed.fineRot or 0) == fineRot
			and typeof(id) == "number"
			and (best == nil or id < best)
		then
			best = id
		end
	end
	return best
end

-- Revalidation au chargement (pure, ne modifie pas `states`) : renvoie les nouveaux états et la liste des changements.
-- - Réparé dont l'objet de remplacement n'existe plus dans la station (démoli, retiré à la reconstruction) -> Ruin.
-- - En ruine et touché par un objet de la station (sauvegarde d'avant v7, carte ou Config modifiée) -> Cleared (0 €).
function HeritageRules.Revalidate(states: SavedStates, station: StationLike): (SavedStates, { Change })
	local out: SavedStates = table.clone(states)
	local changes: { Change } = {}
	local ids: { [number]: boolean } = {}
	for _, placed in station.buildings do
		local id = (placed :: any).id
		if typeof(id) == "number" then
			ids[id] = true
		end
	end
	for _, id in Heritage.Order do
		local spec = NewStartLayout.HeritageSpec(id) :: VestigeSpec
		local state, objectId = HeritageRules.StateOf(out, id)
		if state == "Repaired" and (objectId == nil or not ids[objectId]) then
			HeritageRules.SetState(out, id, "Ruin")
			state = "Ruin"
			table.insert(changes, { id = id, from = "Repaired", to = "Ruin", reason = "replacementMissing" })
		end
		-- Objet de réparation exactement à la place de la réparation (café ramené sur la buvette par
		-- SpotRules.Reconcile, construction encadrée B6) : le vestige est réparé par lui, sans argent.
		local adopted = if state ~= "Repaired" then HeritageRules.AdoptableRepair(spec, station) else nil
		if adopted ~= nil then
			HeritageRules.SetState(out, id, "Repaired", adopted)
			table.insert(changes, { id = id, from = state, to = "Repaired", reason = "adopted" })
			state = "Repaired"
		end
		if state == "Ruin" and HeritageRules.TouchedByStation(spec, station, nil) then
			HeritageRules.SetState(out, id, "Cleared")
			table.insert(changes, { id = id, from = "Ruin", to = "Cleared", reason = "touched" })
		end
	end
	return out, changes
end

-- ===== Sauvegarde et attribut =====

-- Assainissement de la table relue (schéma v7) : clé = identifiant du catalogue, valeur = entier -1, 0 ou
-- 1..Limits.MaxId. Entrée invalide ou identifiant inconnu : écartée (le vestige repart en ruine, ou est dégagé
-- par Revalidate s'il est recouvert). Renvoie (états, nombre d'entrées écartées).
function HeritageRules.Sanitize(raw: unknown): (SavedStates, number)
	local states: SavedStates = {}
	if raw == nil then
		return states, 0
	end
	if typeof(raw) ~= "table" then
		return states, 1
	end
	local invalid = 0
	for key, value in raw :: { [any]: any } do
		local valid = HeritageRules.IsVestigeId(key)
			and typeof(value) == "number"
			and value == value
			and math.floor(value) == value
			and (value == CLEARED or (value >= 0 and value <= Limits.MaxId))
		if valid then
			if value ~= HeritageTypes.RUIN then
				states[key :: string] = value
			end
		else
			invalid += 1
		end
	end
	return states, invalid
end

-- Forme sur disque : copie sans les entrées « ruine » (absentes = ruine).
function HeritageRules.Encode(states: SavedStates): SavedStates
	local out: SavedStates = {}
	for key, value in states do
		if value ~= HeritageTypes.RUIN then
			out[key] = value
		end
	end
	return out
end

-- Attribut Player "Heritage" : « Id=État » dans l'ordre du catalogue, séparés par des virgules.
function HeritageRules.ToAttribute(states: SavedStates): string
	local parts: { string } = {}
	for _, id in Heritage.Order do
		local state = HeritageRules.StateOf(states, id)
		table.insert(parts, `{id}={state}`)
	end
	return table.concat(parts, ",")
end

-- Lecture méfiante de l'attribut (client) : identifiants connus et états connus seulement ; un vestige absent
-- vaut Ruin.
function HeritageRules.FromAttribute(text: unknown): { [string]: VestigeState }
	local out: { [string]: VestigeState } = {}
	for _, id in Heritage.Order do
		out[id] = "Ruin"
	end
	if typeof(text) ~= "string" or #text > 1_024 then
		return out
	end
	for id, state in string.gmatch(text, "([%w_]+)=([%a]+)") do
		if NewStartLayout.HeritageSpec(id) ~= nil and HeritageTypes.States[state] == true then
			out[id] = (state :: any) :: VestigeState
		end
	end
	return out
end

-- États lus depuis l'attribut, sous la forme de sauvegarde (objets de remplacement inconnus : 1 = « réparé »).
function HeritageRules.StatesFromAttribute(text: unknown): SavedStates
	local states: SavedStates = {}
	for id, state in HeritageRules.FromAttribute(text) do
		if state == "Cleared" then
			states[id] = CLEARED
		elseif state == "Repaired" then
			states[id] = 1
		end
	end
	return states
end

return table.freeze(HeritageRules)
