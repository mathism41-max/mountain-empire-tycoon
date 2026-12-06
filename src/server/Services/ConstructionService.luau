--!strict
-- ConstructionService : construction de base (poser, démolir, reconstruire au chargement) de la location, du café et des décorations. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5, critères 1, 7, 10, 16 ; docs/TechnicalArchitecture.md §3, §4) :
-- - Le client n'envoie que des INTENTIONS (BuildPlace : genre, x, z locaux, cran 0..23 ; BuildRemove : id).
--   Prix (Config/Economy via Config/Buildings), hauteur (rayon sur le terrain), zone, chevauchement et plafonds
--   sont recalculés ici. Aucun montant venant du client.
-- - Pose, dans le même pas SYNCHRONE (aucun yield entre contrôle et écriture) : profil chargé, vallée occupée
--   par le joueur (on ne construit que dans SA vallée), intention valide, déblocage (StationService.IsOpen :
--   GDD « à l'ouverture »), plafonds, emprise dans la zone "Building", terrain sous l'emprise, chevauchement
--   2D, puis EconomyService.TryDebit (refus sans débit partiel) ; enregistrement (position arrondie au
--   demi-stud = ce que la sauvegarde garde), modèle, MarkDirty ; objectif BuildRental / BuildCafe
--   (ObjectiveService.Complete, une seule prime par sauvegarde).
-- - Démolition : remboursement de 100 % du prix payé (améliorations comprises), 0 € pour un objet offert
--   (ConstructionRules.RefundFor) ; crédit d'abord (raison "Refund"), retrait ensuite ; refus si le crédit est
--   refusé (plafond) : l'objet reste.
-- - Reconstruction (vallée occupée après le chargement) : revalidation de chaque objet sauvegardé
--   (ConstructionRules.Revalidate + terrain) ; un objet invalide (hors zone, chevauchement, plafond) est
--   retiré, remboursé de son prix payé et journalisé.
-- - Seul service qui modifie profile.Data.station.buildings et station.nextId (les pistes et téléskis des
--   jalons suivants partageront nextId : ils l'incrémenteront de la même façon).
--
-- API publique (serveur seulement) :
--   ConstructionService.BuildingsChanged : Signal<(Player)>
--   ConstructionService.Place(player, kind, x, z, rot): (boolean, ActionError?, BuildingRecord?, number?)
--       4e valeur : prix en centimes (débité si accepté ; prix refusé sinon, si le genre est connu)
--   ConstructionService.Remove(player, id): (boolean, ActionError?, number?, BuildingRecord?)
--       3e valeur : remboursement en centimes
--   ConstructionService.GetBuildings(player): { BuildingRecord }?   -- copie
--   ConstructionService.GetAnomalies(): { [string]: number }       -- "rebuildRemoved", "modelMissing"
-- Remotes : BuildPlace, BuildRemove (Net : débit 5 / 2 par s, validation Guard) -> ActionResult.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local Format = require(Shared.Utilities.Format)
local Guard = require(Shared.Utilities.Guard)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)

local EconomyService = require(script.Parent.EconomyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

-- Station construite d'un joueur : vallée et modèles par identifiant.
type BuiltState = { valley: number, models: { [number]: Model } }

local BATTR = ClientContract.BuildingAttributes

local ConstructionService = {}

ConstructionService.BuildingsChanged = Signal.new() :: Signal.Signal<Player>

local built: { [Player]: BuiltState } = {}
local anomalies: { [string]: number } = {}

local function countAnomaly(kind: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
end

-- ===== Modèles =====

local function spawnModel(player: Player, index: number, record: BuildingRecord): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	local p = Vector2.new(record.x, record.z)
	local ground = ValleyService.ToWorld(index, p)
	if folder == nil or origin == nil or ground == nil then
		return nil
	end
	local model = BuildingModels.Create(record.kind)
	if model == nil then
		return nil
	end
	model.Name = `Building_{record.id}`
	model:SetAttribute(BATTR.BuildingId, record.id)
	model:SetAttribute(BATTR.Kind, record.kind)
	model:SetAttribute(BATTR.X, record.x)
	model:SetAttribute(BATTR.Z, record.z)
	model:SetAttribute(BATTR.Rot, record.rot)
	model:SetAttribute(BATTR.OwnerUserId, player.UserId)
	model:SetAttribute(BATTR.Gifted, record.gifted)
	model:SetAttribute(BATTR.Paid, record.paid)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Base légèrement enfoncée (0,2 stud) : pas de jour sous les murs sur une neige à peine inégale.
	model:PivotTo(BuildGeometry.ObjectCFrame(origin, p, record.rot, ground.Y - 0.2))
	model.Parent = folder
	return model
end

-- Terrain présent sous le centre et les quatre coins de l'emprise (sinon : hors zone).
local function hasGround(index: number, kind: string, p: Vector2, rot: number): boolean
	local spec = Buildings.Specs[kind]
	if spec == nil or ValleyService.ToWorld(index, p) == nil then
		return false
	end
	for _, corner in BuildGeometry.Corners(p, spec.footprint, BuildGeometry.YawOf(rot)) do
		if ValleyService.ToWorld(index, corner) == nil then
			return false
		end
	end
	return true
end

-- Vallée du joueur, occupée par lui et reconstruite ; nil sinon.
local function ownValley(player: Player): (number?, BuiltState?)
	local index = ValleyService.GetValleyIndex(player)
	local state = built[player]
	if index == nil or state == nil or state.valley ~= index or not ValleyService.IsOccupiedBy(player) then
		return nil, nil
	end
	return index, state
end

-- ===== API publique =====

function ConstructionService.Place(
	player: Player,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown
): (boolean, ActionError?, BuildingRecord?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil
	end
	if not ConstructionRules.IsValidIntent(kind, x, z, rot) then
		return false, "Invalid", nil, nil
	end
	local spec = Buildings.Specs[kind :: string]
	local r = rot :: number
	local p = BuildGeometry.SnapPoint(Vector2.new(x :: number, z :: number))
	local data = profile.Data
	local station = data.station
	local ok, refusal = ConstructionRules.CheckPlacement({
		zones = ValleyService.GetZones(index, "Building"),
		buildings = station.buildings :: { any },
		stationOpen = StationService.IsOpen(player),
		balance = data.cents,
	}, spec.kind, p.X, p.Y, r)
	if not ok then
		return false, refusal, nil, spec.cost
	end
	if not hasGround(index, spec.kind, p, r) then
		return false, "OutOfZone", nil, spec.cost
	end
	if station.nextId > Limits.MaxId then
		return false, "Cap", nil, spec.cost
	end
	if not EconomyService.TryDebit(player, spec.cost, spec.debitReason) then
		return false, "Funds", nil, spec.cost
	end
	local record: BuildingRecord = {
		id = station.nextId,
		kind = spec.kind,
		x = p.X,
		z = p.Y,
		rot = r,
		level = 1,
		paid = spec.cost,
		gifted = false,
	}
	station.nextId += 1
	table.insert(station.buildings, record)
	local model = spawnModel(player, index, record)
	if model then
		state.models[record.id] = model
	else
		countAnomaly("modelMissing")
		warn(`[Construction] Modèle non créé pour {record.kind} #{record.id} (joueur {player.UserId})`)
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	if spec.objective then
		ObjectiveService.Complete(player, spec.objective)
	end
	return true, nil, record, spec.cost
end

function ConstructionService.Remove(player: Player, id: unknown): (boolean, ActionError?, number?, BuildingRecord?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) then
		return false, "Invalid", nil, nil
	end
	-- Recherche dans SA station seulement : l'identifiant d'un objet d'un autre joueur n'y est jamais.
	local buildings = profile.Data.station.buildings
	local position: number? = nil
	for i, record in buildings do
		if record.id == id then
			position = i
			break
		end
	end
	if position == nil then
		return false, "Invalid", nil, nil
	end
	local record = buildings[position]
	local refund = ConstructionRules.RefundFor(record)
	if refund > 0 and not EconomyService.Credit(player, refund, "Refund") then
		return false, "Cap", nil, record
	end
	table.remove(buildings, position)
	local model = state.models[record.id]
	state.models[record.id] = nil
	if model then
		model:Destroy()
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	return true, nil, refund, record
end

function ConstructionService.GetBuildings(player: Player): { BuildingRecord }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local copy = {}
	for _, record in profile.Data.station.buildings do
		table.insert(copy, table.clone(record))
	end
	return copy
end

function ConstructionService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- ===== Reconstruction au chargement =====

local function rebuild(player: Player, index: number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or built[player] ~= nil then
		return
	end
	local state: BuiltState = { valley = index, models = {} }
	built[player] = state
	local station = profile.Data.station
	local kept, removed = ConstructionRules.Revalidate(station.buildings, ValleyService.GetZones(index, "Building"))
	local final: { BuildingRecord } = {}
	for _, record in kept do
		local model = if hasGround(index, record.kind, Vector2.new(record.x, record.z), record.rot)
			then spawnModel(player, index, record)
			else nil
		if model then
			state.models[record.id] = model
			table.insert(final, record)
		else
			table.insert(removed, { record = record, reason = "OutOfZone" })
		end
	end
	station.buildings = final
	for _, removal in removed do
		local record = removal.record
		local refund = ConstructionRules.RefundFor(record)
		local credited = refund == 0 or EconomyService.Credit(player, refund, "Refund")
		countAnomaly("rebuildRemoved")
		warn(
			`[Construction] {record.kind} #{record.id} ({record.x}, {record.z}) retiré au chargement `
				.. `({removal.reason}) pour {player.UserId} : remboursé {Format.Money(if credited then refund else 0)}`
				.. (if credited then "" else " (crédit refusé)")
		)
	end
	if #removed > 0 then
		PlayerDataService.MarkDirty(player)
	end
	-- Objectifs dont la condition est remplie (GDD §5 : validés dès que la condition l'est). Sans effet si
	-- déjà réussis (aucune seconde prime).
	for _, record in final do
		local spec = Buildings.Specs[record.kind]
		if spec and spec.objective and not ObjectiveService.IsCompleted(player, spec.objective) then
			ObjectiveService.Complete(player, spec.objective)
		end
	end
	print(`[Construction] Station de {player.UserId} reconstruite dans la vallée {index} : {#final} objet(s)`)
	ConstructionService.BuildingsChanged:Fire(player)
end

-- ===== Remotes =====

local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function validatePlace(kind: unknown, x: unknown, z: unknown, rot: unknown): boolean
	return Guard.OneOf(kind, Station.BuildingKinds)
		and Guard.NumberInRange(x, -Limits.CoordinateLimit, Limits.CoordinateLimit)
		and Guard.NumberInRange(z, -Limits.CoordinateLimit, Limits.CoordinateLimit)
		and Guard.Integer(rot, 0, Limits.RotationSteps - 1)
end

local function validateRemove(id: unknown): boolean
	return Guard.Integer(id, 1, Limits.MaxId)
end

local function onBuildPlace(player: Player, kind: unknown, x: unknown, z: unknown, rot: unknown)
	local ok, refusal, record, cost = ConstructionService.Place(player, kind, x, z, rot)
	sendResult(player, {
		action = "BuildPlace",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if record then record.id else nil,
		kind = if typeof(kind) == "string" then kind else nil,
	})
end

local function onBuildRemove(player: Player, id: unknown)
	local ok, refusal, refund, record = ConstructionService.Remove(player, id)
	sendResult(player, {
		action = "BuildRemove",
		ok = ok,
		error = refusal,
		refund = refund,
		id = if record then record.id else nil,
		kind = if record then record.kind else nil,
	})
end

-- ===== Cycle de vie =====

local function forget(player: Player)
	built[player] = nil
end

function ConstructionService.Init() end

function ConstructionService.Start()
	Net.OnServerEvent(Network.Names.BuildPlace, validatePlace, onBuildPlace)
	Net.OnServerEvent(Network.Names.BuildRemove, validateRemove, onBuildRemove)
	ValleyService.ValleyOccupied:Connect(rebuild)
	ValleyService.ValleyReleased:Connect(forget)
	Players.PlayerRemoving:Connect(forget)
	-- Rattrapage : vallées déjà occupées avant cette connexion.
	for _, player in Players:GetPlayers() do
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			rebuild(player, index)
		end
	end
end

return ConstructionService
