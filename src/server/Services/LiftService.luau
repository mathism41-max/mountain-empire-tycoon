--!strict
-- LiftService : téléski du joueur (2 gares en ligne droite, pylônes automatiques ; poser, démolir, reconstruire au chargement). Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5 ; docs/TechnicalArchitecture.md §3, §4, §8 quater) :
-- - Le client n'envoie que des INTENTIONS (LiftPlace : 2 gares locales ; LiftRemove : id). Hauteurs (rayon
--   vertical), longueur, sens, pylônes et prix (Economy.Lift.Cost) sont recalculés ici avec LiftRules (pur, testé).
-- - Pose, dans un pas SYNCHRONE : profil chargé, vallée occupée par le joueur, LiftRules.Check (Invalid, Cap : un
--   seul téléski, OutOfZone : couloir "Lift" et terrain, NotDownhill : la ligne doit monter (gares inversées
--   remises dans l'ordre), TooShort / TooLong, NotLinked si une piste existe, TooFar : portée E3-06, Funds),
--   puis StationLedger.InsertThenPay (enregistré AVANT le débit "Lift", E3-02), modèle, MarkDirty,
--   StationService.Refresh (ouverture et objectif OpenStation).
-- - Démolition : remboursement de 100 % du prix payé (borné au catalogue du niveau, E3-04) ;
--   StationLedger.RemoveThenRefund (retiré AVANT le crédit, E3-01). La station se referme si elle était ouverte.
-- - Reconstruction (ValleyOccupied) : prix payé borné, revalidation (LiftRules.Evaluate sans liaison, sans
--   inversion) ; téléski invalide retiré et remboursé, sauf quarantaine (E3-03) où rien n'est retiré ni écrit.
-- - Seul service qui modifie profile.Data.station.lifts (nextId partagé, StationLedger).
-- - Perches : fixes au prototype (animation côté client sur l'horloge serveur : plus tard, §3).
--
-- API publique (serveur seulement) :
--   LiftService.LiftsChanged : Signal<(Player)>
--   LiftService.Place(player, bx, bz, tx, tz): (boolean, ActionError?, LiftRecord?, number? cost, LiftMetrics?)
--   LiftService.Remove(player, id): (boolean, ActionError?, number? refund, LiftRecord?)
--   LiftService.Describe(player): { LiftSummary }?
--   LiftService.GetAnomalies(): { [string]: number } -- "rebuildRemoved", "rebuildQuarantine", "paidClamped", "modelMissing"
-- Remotes : LiftPlace, LiftRemove (Net : débit, Guard) -> ActionResult.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Format = require(Shared.Utilities.Format)
local Guard = require(Shared.Utilities.Guard)
local LiftRules = require(Shared.Utilities.LiftRules)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)
local StationLedger = require(Shared.Utilities.StationLedger)
local TrackModels = require(Shared.Utilities.TrackModels)

local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type LiftRecord = Station.LiftRecord
type LiftMetrics = LiftRules.LiftMetrics

export type LiftSummary = {
	id: number,
	bottom: Vector2,
	top: Vector2,
	level: number,
	paid: number,
	lengthMeters: number?,
	riseMeters: number?,
	pylons: number?,
	hasModel: boolean,
}

type BuiltState = { valley: number, models: { [number]: Model }, metrics: { [number]: LiftMetrics } }

local LATTR = ClientContract.LiftAttributes

local LiftService = {}

LiftService.LiftsChanged = Signal.new() :: Signal.Signal<Player>

local built: { [Player]: BuiltState } = {}
local anomalies: { [string]: number } = {}

local function countAnomaly(kind: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
end

local function heightFn(index: number): LiftRules.HeightFn
	return function(p: Vector2): number?
		local ground = ValleyService.ToWorld(index, p)
		return if ground then ground.Y else nil
	end
end

local function ownValley(player: Player): (number?, BuiltState?)
	local index = ValleyService.GetValleyIndex(player)
	local state = built[player]
	if index == nil or state == nil or state.valley ~= index or not ValleyService.IsOccupiedBy(player) then
		return nil, nil
	end
	return index, state
end

local function spawnModel(player: Player, index: number, record: LiftRecord, metrics: LiftMetrics): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or origin == nil then
		return nil
	end
	local heightAt = heightFn(index)
	local pylonHeights: { number } = {}
	for position, pylon in metrics.pylons do
		-- Terrain manquant sous un pylône (improbable : la ligne a été vérifiée) : interpolation des gares.
		local t = position / (#metrics.pylons + 1)
		pylonHeights[position] = heightAt(pylon)
			or (metrics.bottomHeight + (metrics.topHeight - metrics.bottomHeight) * t)
	end
	local model = TrackModels.CreateLift(origin, {
		bottom = record.bottom,
		top = record.top,
		bottomHeight = metrics.bottomHeight,
		topHeight = metrics.topHeight,
		pylons = metrics.pylons,
		pylonHeights = pylonHeights,
	})
	model.Name = `Lift_{record.id}`
	model:SetAttribute(LATTR.LiftId, record.id)
	model:SetAttribute(LATTR.OwnerUserId, player.UserId)
	model:SetAttribute(LATTR.BottomX, record.bottom.X)
	model:SetAttribute(LATTR.BottomZ, record.bottom.Y)
	model:SetAttribute(LATTR.TopX, record.top.X)
	model:SetAttribute(LATTR.TopZ, record.top.Y)
	model:SetAttribute(LATTR.LengthMeters, math.round(metrics.lengthMeters * 10) / 10)
	model:SetAttribute(LATTR.Paid, record.paid)
	model.Parent = folder
	return model
end

local function attachModel(player: Player, index: number, state: BuiltState, record: LiftRecord, metrics: LiftMetrics)
	state.metrics[record.id] = metrics
	local model = spawnModel(player, index, record, metrics)
	if model then
		state.models[record.id] = model
	else
		countAnomaly("modelMissing")
		warn(`[Lift] Modèle non créé pour le téléski #{record.id} (joueur {player.UserId})`)
	end
end

local function refundOf(record: LiftRecord): number
	return EconomyRules.RefundFor(record.kind, record.level, record.paid, false)
end

-- ===== API publique =====

function LiftService.Place(
	player: Player,
	bx: unknown,
	bz: unknown,
	tx: unknown,
	tz: unknown
): (boolean, ActionError?, LiftRecord?, number?, LiftMetrics?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil, nil
	end
	local data = profile.Data
	local station = data.station
	local ok, refusal, metrics, cost = LiftRules.Check({
		zones = ValleyService.GetZones(index, "Lift"),
		liftCount = #station.lifts,
		slopes = station.slopes :: { any },
		heightAt = heightFn(index),
		balance = data.cents,
		allowSwap = true,
		checkReach = true,
		reachFrom = ValleyService.GetCharacterLocal(player),
	}, bx, bz, tx, tz)
	if not ok or metrics == nil or cost == nil then
		return false, refusal or "Invalid", nil, cost, metrics
	end
	local measured: LiftMetrics = metrics
	local price: number = cost
	-- E3-02 : enregistré AVANT le débit, retiré si le débit est refusé.
	local placed, record, failure = StationLedger.InsertThenPay(station, station.lifts, function(id: number)
		local newRecord: LiftRecord =
			{ id = id, kind = "TBar", bottom = measured.bottom, top = measured.top, level = 1, paid = price }
		return newRecord
	end, function(): boolean
		return EconomyService.TryDebit(player, price, "Lift")
	end)
	if not placed or record == nil then
		return false, failure or "Funds", nil, price, measured
	end
	if table.find(station.lifts, record) ~= nil then
		attachModel(player, index, state, record, measured)
	end
	PlayerDataService.MarkDirty(player)
	LiftService.LiftsChanged:Fire(player)
	StationService.Refresh(player)
	return true, nil, record, price, measured
end

function LiftService.Remove(player: Player, id: unknown): (boolean, ActionError?, number?, LiftRecord?)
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
	local lifts = profile.Data.station.lifts
	local record: LiftRecord? = nil
	for _, candidate in lifts do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil then
		return false, "Invalid", nil, nil
	end
	-- E3-01 : retiré AVANT le crédit, remis en place si le crédit est refusé.
	local refund = refundOf(record)
	local removed, failure = StationLedger.RemoveThenRefund(lifts, record, refund, function(amount: number): boolean
		return EconomyService.Credit(player, amount, "Refund")
	end)
	if not removed then
		return false, failure, nil, record
	end
	local model = state.models[record.id]
	state.models[record.id] = nil
	state.metrics[record.id] = nil
	if model then
		model:Destroy()
	end
	PlayerDataService.MarkDirty(player)
	LiftService.LiftsChanged:Fire(player)
	StationService.Refresh(player)
	return true, nil, refund, record
end

function LiftService.Describe(player: Player): { LiftSummary }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local state = built[player]
	local list: { LiftSummary } = {}
	for _, record in profile.Data.station.lifts do
		local metrics = if state then state.metrics[record.id] else nil
		table.insert(list, {
			id = record.id,
			bottom = record.bottom,
			top = record.top,
			level = record.level,
			paid = record.paid,
			lengthMeters = if metrics then metrics.lengthMeters else nil,
			riseMeters = if metrics then metrics.riseMeters else nil,
			pylons = if metrics then #metrics.pylons else nil,
			hasModel = state ~= nil and state.models[record.id] ~= nil,
		})
	end
	return list
end

function LiftService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- ===== Reconstruction au chargement =====

local function rebuild(player: Player, index: number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or built[player] ~= nil then
		return
	end
	local state: BuiltState = { valley = index, models = {}, metrics = {} }
	built[player] = state
	local station = profile.Data.station
	local dirty = false
	for _, record in station.lifts do
		local fixed, corrected = EconomyRules.ClampPaid(record.kind, record.level, record.paid)
		if corrected then
			countAnomaly("paidClamped")
			warn(`[Lift] Prix payé du téléski #{record.id} borné pour {player.UserId} : {record.paid} -> {fixed}`)
			record.paid = fixed
			dirty = true
		end
	end
	local zones = ValleyService.GetZones(index, "Lift")
	local heightAt = heightFn(index)
	local keptRecords: { LiftRecord } = {}
	local keptMetrics: { LiftMetrics } = {}
	local removed: { { record: LiftRecord, reason: ActionError } } = {}
	local groundMissing = 0
	for _, record in station.lifts do
		local ok, reason, metrics = LiftRules.Evaluate({
			zones = zones,
			liftCount = #keptRecords,
			slopes = {},
			heightAt = heightAt,
			allowSwap = false,
		}, record.bottom, record.top, true)
		if ok and metrics then
			table.insert(keptRecords, record)
			table.insert(keptMetrics, metrics)
		elseif reason == "OutOfZone" and #zones > 0 and LiftRules.LineInZone(zones, record.bottom, record.top) then
			groundMissing += 1 -- dans le couloir mais sans terrain : erreur de carte
		else
			table.insert(removed, { record = record, reason = reason or "Invalid" })
		end
	end
	local quarantine, why = ConstructionRules.ShouldQuarantine({
		mapError = ValleyService.GetMapError() ~= nil,
		zoneCount = #zones,
		total = #station.lifts,
		removed = #removed,
		groundMissing = groundMissing,
	})
	if not quarantine then
		station.lifts = keptRecords -- liste mise à jour AVANT tout crédit (E3-01)
	end
	for position, record in keptRecords do
		attachModel(player, index, state, record, keptMetrics[position])
	end
	if quarantine then
		countAnomaly("rebuildQuarantine")
		warn(
			`[Lift] QUARANTAINE ({why}) pour {player.UserId} dans la vallée {index} : téléski(s) gardé(s) tel(s) `
				.. "quel(s), rien remboursé ni retiré (vérifier la carte : zone Lift, terrain, Origin)"
		)
	else
		for _, removal in removed do
			local record = removal.record
			local refund = refundOf(record)
			local credited = refund == 0 or EconomyService.Credit(player, refund, "Refund")
			countAnomaly("rebuildRemoved")
			warn(
				`[Lift] Téléski #{record.id} retiré au chargement ({removal.reason}) pour {player.UserId} : `
					.. `remboursé {Format.Money(if credited then refund else 0)}`
					.. (if credited then "" else " (crédit refusé)")
			)
		end
		dirty = dirty or #removed > 0
	end
	if dirty then
		PlayerDataService.MarkDirty(player)
	end
	StationService.Refresh(player)
	LiftService.LiftsChanged:Fire(player)
end

-- ===== Remotes =====

local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function validatePlace(bx: unknown, bz: unknown, tx: unknown, tz: unknown): boolean
	local limit = Limits.CoordinateLimit
	return Guard.NumberInRange(bx, -limit, limit)
		and Guard.NumberInRange(bz, -limit, limit)
		and Guard.NumberInRange(tx, -limit, limit)
		and Guard.NumberInRange(tz, -limit, limit)
end

local function validateRemove(id: unknown): boolean
	return Guard.Integer(id, 1, Limits.MaxId)
end

local function onLiftPlace(player: Player, bx: unknown, bz: unknown, tx: unknown, tz: unknown)
	local ok, refusal, record, cost, metrics = LiftService.Place(player, bx, bz, tx, tz)
	sendResult(player, {
		action = "LiftPlace",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if record then record.id else nil,
		kind = "Lift",
		lengthMeters = if metrics then math.round(metrics.lengthMeters * 10) / 10 else nil,
	})
end

local function onLiftRemove(player: Player, id: unknown)
	local ok, refusal, refund, record = LiftService.Remove(player, id)
	sendResult(player, {
		action = "LiftRemove",
		ok = ok,
		error = refusal,
		refund = refund,
		id = if record then record.id else nil,
		kind = "Lift",
	})
end

-- ===== Cycle de vie =====

local function forget(player: Player)
	built[player] = nil
end

function LiftService.Init() end

function LiftService.Start()
	Net.OnServerEvent(Network.Names.LiftPlace, validatePlace, onLiftPlace)
	Net.OnServerEvent(Network.Names.LiftRemove, validateRemove, onLiftRemove)
	ValleyService.ValleyOccupied:Connect(rebuild)
	ValleyService.ValleyReleased:Connect(forget)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			rebuild(player, index)
		end
	end
end

return LiftService
