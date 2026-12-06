--!strict
-- SlopeService : piste tracée par le joueur (poser, démolir, reconstruire au chargement), ruban de Parts et fanions, objectif TraceSlope. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5, D2 ; docs/TechnicalArchitecture.md §3, §4, §8 quater) :
-- - Le client n'envoie que des INTENTIONS (SlopePlace : points de contrôle locaux ; SlopeRemove : id). Hauteurs
--   (rayon vertical sur le terrain fixe), longueur, pentes, couleur, liaison aux gares et prix sont recalculés
--   ici avec SlopeRules (pur, testé). Aucun montant ni aucune métrique venant du client.
-- - Pose, dans un pas SYNCHRONE : profil chargé, vallée occupée par le joueur, SlopeRules.Check (Invalid, Cap :
--   une seule piste, OutOfZone : couloir "Slope" et terrain, NotDownhill, TooShort / TooLong, NotLinked si un
--   téléski existe, TooFar : portée E3-06, Funds), puis StationLedger.InsertThenPay (enregistrée AVANT le
--   débit "Slope", E3-02), modèle, MarkDirty, objectif TraceSlope, StationService.SetValidObjects (ouverture).
-- - Retracer = démolir (remboursement 100 % du prix payé, borné au prix de la piste la plus longue, E3-04) puis
--   tracer à nouveau. Démolition : StationLedger.RemoveThenRefund (retirée AVANT le crédit, E3-01).
-- - Reconstruction (ValleyOccupied) : prix payé borné (E3-04), revalidation (SlopeRules.Evaluate sans liaison
--   ni fonds) ; piste invalide retirée et remboursée, sauf quarantaine (E3-03 : carte en erreur, aucune zone
--   "Slope", terrain manquant) où rien n'est retiré ni écrit.
-- - Seul service qui modifie profile.Data.station.slopes (nextId partagé, StationLedger).
-- - Jalon 5 (corrections QA E4-01, E4-02, E3-03 b) : à la fin de la reconstruction puis après chaque pose et
--   démolition, publie à StationService les pistes VALIDES (avec métriques et modèle) : SetValidObjects remplace
--   les anciens Refresh (aucune ouverture calculée sur une piste brute ou en quarantaine). Pendant une
--   quarantaine, Place et Remove sont refusés ("Maintenance") : rien n'est modifié ni écrit pendant la session.
-- - Attribut Points du modèle (jalon 5) : points de contrôle pour la descente des figurants (client).
--
-- API publique (serveur seulement) :
--   SlopeService.SlopesChanged : Signal<(Player)>
--   SlopeService.Place(player, flat): (boolean, ActionError?, SlopeRecord?, number? cost, SlopeMetrics?)
--   SlopeService.Remove(player, id): (boolean, ActionError?, number? refund, SlopeRecord?)
--   SlopeService.Describe(player): { SlopeSummary }?   -- pistes et métriques (MET_Debug, futurs visiteurs)
--   SlopeService.ResetProfileForDebug(player): boolean  -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   SlopeService.GetAnomalies(): { [string]: number } -- "rebuildRemoved", "rebuildQuarantine", "paidClamped", "modelMissing"
-- Remotes : SlopePlace, SlopeRemove (Net : débit, Guard) -> ActionResult.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Format = require(Shared.Utilities.Format)
local Guard = require(Shared.Utilities.Guard)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local SlopeRules = require(Shared.Utilities.SlopeRules)
local Station = require(Shared.Types.Station)
local StationLedger = require(Shared.Utilities.StationLedger)
local TrackModels = require(Shared.Utilities.TrackModels)
local World = require(Shared.Config.World)

local EconomyService = require(script.Parent.EconomyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type SlopeRecord = Station.SlopeRecord
type SlopeMetrics = SlopeRules.SlopeMetrics

export type SlopeSummary = {
	id: number,
	points: { Vector2 },
	paid: number,
	lengthMeters: number?,
	averageGradient: number?,
	maxGradient: number?,
	difficulty: string?,
	hasModel: boolean,
}

-- quarantine : raison de la quarantaine de reconstruction (E3-03), nil sinon.
type BuiltState = {
	valley: number,
	models: { [number]: Model },
	metrics: { [number]: SlopeMetrics },
	quarantine: string?,
}

local SATTR = ClientContract.SlopeAttributes
local REFUND_KIND = "Slope" -- genre de EconomyRules.MaxPaid / RefundFor

local SlopeService = {}

SlopeService.SlopesChanged = Signal.new() :: Signal.Signal<Player>

local built: { [Player]: BuiltState } = {}
local anomalies: { [string]: number } = {}

local function countAnomaly(kind: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
end

-- Hauteur MONDE du terrain sous un point local de la vallée (rayon vertical de ValleyService).
local function heightFn(index: number): SlopeRules.HeightFn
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

-- E4-01 / E4-02 : pistes valides (mesurées, donc reconstruites ou posées en jeu) publiées à StationService.
local function publishValid(player: Player, state: BuiltState)
	local ids: { [number]: boolean } = {}
	for id in state.metrics do
		ids[id] = true
	end
	StationService.SetValidObjects(player, "Slope", ids)
end

-- Attribut Points : « x1,z1;x2,z2;… » au dixième de stud (repère local).
local function encodePoints(points: { Vector2 }): string
	local parts: { string } = {}
	for _, point in points do
		table.insert(parts, string.format("%.1f,%.1f", point.X, point.Y))
	end
	return table.concat(parts, ";")
end

local function spawnModel(player: Player, index: number, record: SlopeRecord, metrics: SlopeMetrics): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or origin == nil then
		return nil
	end
	local model = TrackModels.CreateSlope(origin, {
		samples = metrics.samples,
		heights = metrics.heights,
		points = metrics.points,
		pointHeights = metrics.pointHeights,
		difficulty = metrics.difficulty,
		width = record.width, -- rendu : au moins World.SlopeMinWidth (anciens tracés à 16 studs)
		heightAt = heightFn(index), -- ruban rééchantillonné et incliné sur le vrai terrain (phase 3)
	})
	local first, last = record.points[1], record.points[#record.points]
	model.Name = `Slope_{record.id}`
	model:SetAttribute(SATTR.SlopeId, record.id)
	model:SetAttribute(SATTR.OwnerUserId, player.UserId)
	model:SetAttribute(SATTR.StartX, first.X)
	model:SetAttribute(SATTR.StartZ, first.Y)
	model:SetAttribute(SATTR.EndX, last.X)
	model:SetAttribute(SATTR.EndZ, last.Y)
	model:SetAttribute(SATTR.LengthMeters, math.round(metrics.lengthMeters * 10) / 10)
	model:SetAttribute(SATTR.Difficulty, metrics.difficulty)
	model:SetAttribute(SATTR.Paid, record.paid)
	model:SetAttribute(SATTR.Points, encodePoints(record.points))
	model.Parent = folder
	return model
end

local function attachModel(player: Player, index: number, state: BuiltState, record: SlopeRecord, metrics: SlopeMetrics)
	state.metrics[record.id] = metrics
	local model = spawnModel(player, index, record, metrics)
	if model then
		state.models[record.id] = model
	else
		countAnomaly("modelMissing")
		warn(`[Slope] Modèle non créé pour la piste #{record.id} (joueur {player.UserId})`)
	end
end

local function refundOf(record: SlopeRecord): number
	return EconomyRules.RefundFor(REFUND_KIND, 1, record.paid, false)
end

-- ===== API publique =====

function SlopeService.Place(
	player: Player,
	flat: unknown
): (boolean, ActionError?, SlopeRecord?, number?, SlopeMetrics?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil, nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil, nil, nil
	end
	local data = profile.Data
	local station = data.station
	local ok, refusal, metrics, cost = SlopeRules.Check({
		zones = ValleyService.GetZones(index, "Slope"),
		slopeCount = #station.slopes,
		lifts = station.lifts :: { any },
		heightAt = heightFn(index),
		balance = data.cents,
		checkReach = true,
		reachFrom = ValleyService.GetCharacterLocal(player),
	}, flat)
	if not ok or metrics == nil or cost == nil then
		return false, refusal or "Invalid", nil, cost, metrics
	end
	local measured: SlopeMetrics = metrics
	local price: number = cost
	-- E3-02 : enregistrée AVANT le débit, retirée si le débit est refusé.
	local placed, record, failure = StationLedger.InsertThenPay(station, station.slopes, function(id: number)
		-- Largeur visuelle selon la couleur (Art Bible §28.1), sauvegardée avec le tracé.
		local width = World.SlopeWidthFor(measured.difficulty)
		local newRecord: SlopeRecord = { id = id, width = width, paid = price, points = measured.points }
		return newRecord
	end, function(): boolean
		return EconomyService.TryDebit(player, price, "Slope")
	end)
	if not placed or record == nil then
		return false, failure or "Funds", nil, price, measured
	end
	if table.find(station.slopes, record) ~= nil then
		attachModel(player, index, state, record, measured)
	end
	PlayerDataService.MarkDirty(player)
	SlopeService.SlopesChanged:Fire(player)
	ObjectiveService.Complete(player, "TraceSlope")
	publishValid(player, state)
	return true, nil, record, price, measured
end

function SlopeService.Remove(player: Player, id: unknown): (boolean, ActionError?, number?, SlopeRecord?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil, nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) then
		return false, "Invalid", nil, nil
	end
	local slopes = profile.Data.station.slopes
	local record: SlopeRecord? = nil
	for _, candidate in slopes do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil then
		return false, "Invalid", nil, nil
	end
	-- E3-01 : retirée AVANT le crédit, remise en place si le crédit est refusé.
	local refund = refundOf(record)
	local removed, failure = StationLedger.RemoveThenRefund(slopes, record, refund, function(amount: number): boolean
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
	SlopeService.SlopesChanged:Fire(player)
	publishValid(player, state)
	return true, nil, refund, record
end

function SlopeService.Describe(player: Player): { SlopeSummary }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local state = built[player]
	local list: { SlopeSummary } = {}
	for _, record in profile.Data.station.slopes do
		local metrics = if state then state.metrics[record.id] else nil
		table.insert(list, {
			id = record.id,
			points = table.clone(record.points),
			paid = record.paid,
			lengthMeters = if metrics then metrics.lengthMeters else nil,
			averageGradient = if metrics then metrics.averageGradient else nil,
			maxGradient = if metrics then metrics.maxGradient else nil,
			difficulty = if metrics then metrics.difficulty else nil,
			hasModel = state ~= nil and state.models[record.id] ~= nil,
		})
	end
	return list
end

function SlopeService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : retire TOUTES
-- les pistes SANS remboursement (solde remis à neuf par EconomyService), détruit leurs modèles, lève une
-- éventuelle quarantaine, puis publie la liste vide à StationService (station fermée). Synchrone.
function SlopeService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not PlayerDataService.CanResetProfile() then
		return false
	end
	table.clear(profile.Data.station.slopes)
	local state = built[player]
	if state then
		for _, model in state.models do
			model:Destroy()
		end
		table.clear(state.models)
		table.clear(state.metrics)
		state.quarantine = nil
	end
	PlayerDataService.MarkDirty(player)
	SlopeService.SlopesChanged:Fire(player)
	if state then
		publishValid(player, state)
	end
	return true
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
	-- E3-04 : prix payé borné au prix de la piste la plus longue.
	for _, record in station.slopes do
		local fixed, corrected = EconomyRules.ClampPaid(REFUND_KIND, 1, record.paid)
		if corrected then
			countAnomaly("paidClamped")
			warn(`[Slope] Prix payé de la piste #{record.id} borné pour {player.UserId} : {record.paid} -> {fixed}`)
			record.paid = fixed
			dirty = true
		end
	end
	local zones = ValleyService.GetZones(index, "Slope")
	local heightAt = heightFn(index)
	local keptRecords: { SlopeRecord } = {}
	local keptMetrics: { SlopeMetrics } = {}
	local removed: { { record: SlopeRecord, reason: ActionError } } = {}
	local groundMissing = 0
	for _, record in station.slopes do
		-- Sans liaison (le téléski peut être revalidé après) ni fonds ni portée : seulement la validité du tracé.
		local ok, reason, metrics = SlopeRules.Evaluate({
			zones = zones,
			slopeCount = #keptRecords,
			lifts = {},
			heightAt = heightAt,
		}, record.points, true)
		if ok and metrics then
			table.insert(keptRecords, record)
			table.insert(keptMetrics, metrics)
		elseif reason == "OutOfZone" and #zones > 0 and SlopeRules.InZone(zones, record.points) then
			groundMissing += 1 -- dans le couloir mais sans terrain : erreur de carte
		else
			table.insert(removed, { record = record, reason = reason or "Invalid" })
		end
	end
	local quarantine, why = ConstructionRules.ShouldQuarantine({
		mapError = ValleyService.GetMapError() ~= nil,
		zoneCount = #zones,
		total = #station.slopes,
		removed = #removed,
		groundMissing = groundMissing,
	})
	if not quarantine then
		station.slopes = keptRecords -- liste mise à jour AVANT tout crédit (E3-01)
	end
	for position, record in keptRecords do
		attachModel(player, index, state, record, keptMetrics[position])
	end
	if quarantine then
		state.quarantine = why or "quarantine"
		countAnomaly("rebuildQuarantine")
		warn(
			`[Slope] QUARANTAINE ({why}) pour {player.UserId} dans la vallée {index} : piste(s) gardée(s) telle(s) `
				.. "quelle(s), rien remboursé ni retiré (vérifier la carte : zone Slope, terrain, Origin)"
		)
	else
		for _, removal in removed do
			local record = removal.record
			local refund = refundOf(record)
			local credited = refund == 0 or EconomyService.Credit(player, refund, "Refund")
			countAnomaly("rebuildRemoved")
			warn(
				`[Slope] Piste #{record.id} retirée au chargement ({removal.reason}) pour {player.UserId} : `
					.. `remboursé {Format.Money(if credited then refund else 0)}`
					.. (if credited then "" else " (crédit refusé)")
			)
		end
		dirty = dirty or #removed > 0
	end
	if dirty then
		PlayerDataService.MarkDirty(player)
	end
	if #keptRecords > 0 and not ObjectiveService.IsCompleted(player, "TraceSlope") then
		ObjectiveService.Complete(player, "TraceSlope")
	end
	-- E4-01 : barrière de reconstruction (StationService n'ouvre qu'après les pistes ET les téléskis).
	publishValid(player, state)
	SlopeService.SlopesChanged:Fire(player)
end

-- ===== Remotes =====

local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function validatePlace(points: unknown): boolean
	return Guard.NumberList(points, Economy.Slope.MinPoints * 2, Economy.Slope.MaxPoints * 2, Limits.CoordinateLimit)
		and #(points :: { number }) % 2 == 0
end

local function validateRemove(id: unknown): boolean
	return Guard.Integer(id, 1, Limits.MaxId)
end

local function onSlopePlace(player: Player, points: unknown)
	local ok, refusal, record, cost, metrics = SlopeService.Place(player, points)
	sendResult(player, {
		action = "SlopePlace",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if record then record.id else nil,
		kind = "Slope",
		lengthMeters = if metrics then math.round(metrics.lengthMeters * 10) / 10 else nil,
		difficulty = if metrics then metrics.difficulty else nil,
	})
end

local function onSlopeRemove(player: Player, id: unknown)
	local ok, refusal, refund, record = SlopeService.Remove(player, id)
	sendResult(player, {
		action = "SlopeRemove",
		ok = ok,
		error = refusal,
		refund = refund,
		id = if record then record.id else nil,
		kind = "Slope",
	})
end

-- ===== Cycle de vie =====

local function forget(player: Player)
	built[player] = nil
end

function SlopeService.Init() end

function SlopeService.Start()
	Net.OnServerEvent(Network.Names.SlopePlace, validatePlace, onSlopePlace)
	Net.OnServerEvent(Network.Names.SlopeRemove, validateRemove, onSlopeRemove)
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

return SlopeService
