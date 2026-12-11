--!strict
-- SlopeService : piste tracée par le joueur (poser, démolir, reconstruire au chargement), ruban de Parts et fanions, objectif TraceSlope. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5, D2 ; docs/TechnicalArchitecture.md §3, §4, §8 quater) :
-- - Le client n'envoie que des INTENTIONS (SlopePlace : points de contrôle locaux ; SlopeRemove : id). Hauteurs
--   (rayon vertical sur le terrain fixe), longueur, pentes, couleur, liaison aux gares et prix sont recalculés
--   ici avec SlopeRules (pur, testé). Aucun montant ni aucune métrique venant du client.
-- - Pose, dans un pas SYNCHRONE : profil chargé, vallée occupée par le joueur, SlopeRules.Check (Invalid, Cap :
--   plafond de pistes, OutOfZone : couloir "Slope" et terrain, NotDownhill, TooShort / TooLong, NotLinked si un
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
-- - Phase 3, tranche A (GDD v1.3 §10.2, critères §10.8 n° 1 et 13) : NEIGE de chaque piste (record.snow, seul
--   service qui l'écrit) : tronçons de Economy.Snow.SectionLength (SnowRules). Piste posée ou retracée : neige
--   neuve (Snow.Start = 0, « Tracée »). Reconstruction : neige relue recalée sur le nombre de tronçons de la piste
--   mesurée (SnowRules.Resize). Usure : ApplyWear(player, id, descentes), appelée par VisitorService avec le
--   nombre de descentes terminées (station fermée : aucune descente, aucune usure). Objectif SnowQuality
--   (« Dame ta piste ») évalué quand la neige MONTE (damage en tranche B, SetSnowForDebug en Studio) et à la
--   reconstruction. Aucune Remote : le client ne modifie jamais la neige.
-- - Phase 3, tranche B (GDD v1.3 §10.2, critères §10.8 n° 3, 13, 15) : damage par GroomSections (appelé par
--   GroomerService avec les tronçons que la dameuse a traversés, décidés par le serveur) : chaque indice passe par
--   SnowRules.Groom (hors piste = refusé, rien changé) ; MarkDirty (tronçons damés gardés même si le joueur quitte
--   à mi-chemin), objectif « Dame ta piste ». Rendu des états de neige sur le ruban (TrackModels.ApplySnow) à chaque
--   changement de neige. GetDriveInfo : trajet de la dameuse (échantillons mesurés par le serveur).
-- - Alpha, lot 2 (spec §3 A1, Utilities/DomainRules) : jusqu'à 3 pistes. Plafond et déblocage à la pose
--   (DomainRules.SlopeRefusal : 2e piste après l'objectif Welcome100Skiers, 3e après la pose du télésiège ; refus
--   "Locked" ou "Cap" sans débit). Reconstruction : plafond DomainRules.RebuildMaxSlopes (3, quel que soit
--   Config/Features). Chaque piste se relie à une remontée existante (téléski ou télésiège). GetValidSlopes : pistes
--   valides et COPIES de leur neige (lignes des visiteurs, VisitorService).
--
-- API publique (serveur seulement) :
--   SlopeService.SlopesChanged : Signal<(Player)>
--   SlopeService.Place(player, flat): (boolean, ActionError?, SlopeRecord?, number? cost, SlopeMetrics?)
--   SlopeService.Remove(player, id): (boolean, ActionError?, number? refund, SlopeRecord?)
--   SlopeService.Describe(player): { SlopeSummary }?   -- pistes et métriques (MET_Debug, futurs visiteurs)
--   SlopeService.ResetProfileForDebug(player): boolean  -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   SlopeService.GetMainSlope(player): (number? id, number lengthMeters, { number } snow)  -- piste des visiteurs (copie)
--   SlopeService.GetValidSlopes(player): { ValidSlope }    -- lot 2 : pistes valides, ordre de la station (copies)
--   SlopeService.ApplyWear(player, id, descents): boolean  -- usure de la neige (VisitorService)
--   SlopeService.SetSnowForDebug(player, quality): boolean  -- Studio : toute la neige de la piste à `quality`
--   SlopeService.GetDriveInfo(player): DriveInfo?          -- tranche B : piste des visiteurs pour la dameuse
--   SlopeService.GroomSections(player, id, indices): number -- tranche B : tronçons damés (refus hors piste)
--   SlopeService.GetGroomCandidates(player): { SlopeCandidate } -- DEC-085 : pistes de l'enchaînement (copies)
--   SlopeService.GetAnomalies(): { [string]: number } -- "rebuildRemoved", "rebuildQuarantine", "paidClamped", "modelMissing"
-- Remotes : SlopePlace, SlopeRemove (Net : débit, Guard) -> ActionResult.
-- Attributs : SnowQuality et Snow du modèle de piste, SnowQuality du Player (piste des visiteurs). U0-B (P3) : Player
-- SlopesGroomed / SlopesTotal (avancement de la mission 7.2) et GroomerNextSlope / GroomerNextColor (piste de la
-- prochaine sortie de la dameuse, GroomerRules.PickSlope), republiés à chaque changement de neige ou de pistes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local PadRules = require(Shared.Utilities.PadRules)
local ClientContract = require(Shared.Types.ClientContract)
local BuildRequests = require(Shared.Utilities.BuildRequests)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local DomainRules = require(Shared.Utilities.DomainRules)
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Format = require(Shared.Utilities.Format)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local Guard = require(Shared.Utilities.Guard)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local SlopeRules = require(Shared.Utilities.SlopeRules)
local SnowRules = require(Shared.Utilities.SnowRules)
local Station = require(Shared.Types.Station)
local StationLedger = require(Shared.Utilities.StationLedger)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local TrackModels = require(Shared.Utilities.TrackModels)
local World = require(Shared.Config.World)

local EconomyService = require(script.Parent.EconomyService)
local MovementService = require(script.Parent.MovementService)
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

-- Tranche B : piste suivie par la dameuse (copies ; hauteurs MONDE mesurées par le serveur).
export type DriveInfo = {
	id: number,
	samples: { Vector2 }, -- du départ (haut) à l'arrivée (bas), repère local
	heights: { number },
	lengthMeters: number,
	ribbonWidth: number, -- studs (largeur affichée du ruban)
	sectionCount: number,
	difficulty: Station.Difficulty, -- U0-B : couleur de la piste (attribut GroomerColor pendant le passage)
}

-- Lot 2 : piste valide (mesurée) avec une COPIE de sa neige (VisitorService : lignes de ski, usure).
export type ValidSlope = {
	id: number,
	points: { Vector2 },
	lengthMeters: number,
	difficulty: string,
	snow: { number },
}

-- quarantine : raison de la quarantaine de reconstruction (E3-03), nil sinon.
type BuiltState = {
	valley: number,
	models: { [number]: Model },
	metrics: { [number]: SlopeMetrics },
	quarantine: string?,
}

local SATTR = ClientContract.SlopeAttributes
local PATTR = ClientContract.PlayerAttributes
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

-- ===== Neige (phase 3) =====

-- Piste des visiteurs : la plus longue piste VALIDE (même règle que VisitorService.computeEnv). nil sans piste.
local function mainRecord(player: Player): (SlopeRecord?, number)
	local profile = PlayerDataService.GetProfile(player)
	local state = built[player]
	if profile == nil or state == nil then
		return nil, 0
	end
	local best: SlopeRecord? = nil
	local bestLength = 0
	for _, record in profile.Data.station.slopes do
		local metrics = state.metrics[record.id]
		if metrics and metrics.lengthMeters > bestLength then
			best, bestLength = record, metrics.lengthMeters
		end
	end
	return best, bestLength
end

-- Attribut Snow : qualité de chaque tronçon arrondie à l'entier, séparée par des virgules.
local function snowText(snow: { number }): string
	local parts = table.create(#snow, "0")
	for index, quality in snow do
		parts[index] = tostring(math.round(quality))
	end
	return table.concat(parts, ",")
end

-- Pistes que la dameuse peut prendre : VALIDES (mesurées), avec neige et modèle, dans l'ordre de la station.
local function groomCandidates(profile: PlayerDataService.Profile, state: BuiltState): { GroomerRules.SlopeCandidate }
	local list: { GroomerRules.SlopeCandidate } = {}
	for _, record in profile.Data.station.slopes do
		local metrics = state.metrics[record.id]
		if metrics and record.snow and state.models[record.id] then
			table.insert(list, { id = record.id, mean = SnowRules.Mean(record.snow), length = metrics.lengthMeters })
		end
	end
	return list
end

-- U0-B (P3) : avancement de la 7.2 (SlopesGroomed / SlopesTotal, mêmes pistes que le fait MinSnow) et piste que la
-- prochaine sortie de la dameuse prendra (GroomerNextSlope / GroomerNextColor, même choix que GetDriveInfo).
-- Affichage seulement ; un attribut inchangé n'est pas répliqué.
local function publishGroomInfo(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local state = built[player]
	if profile == nil then
		return
	end
	local groomed, total = StoryFacts.GroomedSlopes(profile.Data.station.slopes)
	player:SetAttribute(PATTR.SlopesGroomed, groomed)
	player:SetAttribute(PATTR.SlopesTotal, total)
	local nextId = if state and state.quarantine == nil
		then GroomerRules.PickSlope(groomCandidates(profile, state))
		else nil
	local metrics = if nextId and state then state.metrics[nextId] else nil
	player:SetAttribute(PATTR.GroomerNextSlope, if metrics then nextId else 0)
	player:SetAttribute(PATTR.GroomerNextColor, if metrics then metrics.difficulty else "")
end

local function publishSnow(player: Player, record: SlopeRecord?)
	local state = built[player]
	if record and record.snow and state then
		local model = state.models[record.id]
		if model then
			model:SetAttribute(SATTR.SnowQuality, math.round(SnowRules.Mean(record.snow) * 10) / 10)
			model:SetAttribute(SATTR.Snow, snowText(record.snow))
			TrackModels.ApplySnow(model, record.snow) -- tranche B : Damée / Marquée / Tracée sur le ruban
		end
	end
	local main = mainRecord(player)
	local mean = if main and main.snow then SnowRules.Mean(main.snow) else 0
	player:SetAttribute(PATTR.SnowQuality, math.round(mean * 10) / 10)
	publishGroomInfo(player)
end

-- Objectif SnowQuality (« Dame ta piste ») : qualité moyenne de la piste des visiteurs >= seuil.
local function checkSnowObjectives(player: Player)
	local main = mainRecord(player)
	if main == nil or main.snow == nil then
		return
	end
	local mean = SnowRules.Mean(main.snow)
	for _, spec in EconomyRules.ObjectivesWithCondition("SnowQuality") do
		if mean >= (spec.threshold or 0) and not ObjectiveService.IsCompleted(player, spec.id) then
			ObjectiveService.Complete(player, spec.id)
		end
	end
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

-- `padPrice` (refonte B2, PadService) : prix du bouton au sol (débit "Pad"), sans contrôle de portée.
local function placeSlope(
	player: Player,
	flat: unknown,
	padPrice: number?
): (boolean, ActionError?, SlopeRecord?, number?, SlopeMetrics?)
	if padPrice ~= nil and not EconomyRules.IsValidPrice(padPrice) then
		return false, "Invalid", nil, nil, nil
	end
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
	-- Lot 2 : plafond et déblocage du domaine (2e piste : objectif 10 ; 3e : télésiège posé).
	local _, chairs = DomainRules.CountKinds(station.lifts)
	local unlockRefusal = DomainRules.SlopeRefusal(#station.slopes, chairs, function(id: string): boolean
		return ObjectiveService.IsCompleted(player, id)
	end)
	local ok, refusal, metrics, cost = SlopeRules.Check({
		zones = ValleyService.GetZones(index, "Slope"),
		slopeCount = #station.slopes,
		maxSlopes = DomainRules.MaxSlopes(),
		unlockRefusal = unlockRefusal,
		lifts = station.lifts :: { any },
		heightAt = heightFn(index),
		balance = if padPrice then nil else data.cents,
		checkReach = padPrice == nil,
		reachFrom = ValleyService.GetCharacterLocal(player),
	}, flat)
	if not ok or metrics == nil or cost == nil then
		return false, refusal or "Invalid", nil, cost, metrics
	end
	local measured: SlopeMetrics = metrics
	local price: number = padPrice or cost
	if data.cents < price then
		return false, "Funds", nil, price, measured
	end
	-- E3-02 : enregistrée AVANT le débit, retirée si le débit est refusé.
	local placed, record, failure = StationLedger.InsertThenPay(station, station.slopes, function(id: number)
		-- Largeur visuelle selon la couleur (Art Bible §28.1), sauvegardée avec le tracé.
		local width = World.SlopeWidthFor(measured.difficulty)
		local newRecord: SlopeRecord = {
			id = id,
			width = width,
			paid = price,
			points = measured.points,
			snow = SnowRules.Fresh(measured.lengthMeters), -- phase 3 : piste neuve ou retracée -> neige à 0
		}
		return newRecord
	end, function(): boolean
		-- Plaque « Offert » (ACCUEIL_10_MIN §12) : prix 0 du bouton, aucun débit, prix payé 0 (remboursement 0).
		if padPrice ~= nil then
			return EconomyService.TryPay(player, price, "Pad")
		end
		return EconomyService.TryDebit(player, price, "Slope")
	end)
	if not placed or record == nil then
		return false, failure or "Funds", nil, price, measured
	end
	if table.find(station.slopes, record) ~= nil then
		attachModel(player, index, state, record, measured)
	end
	publishSnow(player, record)
	PlayerDataService.MarkDirty(player)
	SlopeService.SlopesChanged:Fire(player)
	ObjectiveService.Complete(player, "TraceSlope")
	publishValid(player, state)
	return true, nil, record, price, measured
end

function SlopeService.Place(
	player: Player,
	flat: unknown
): (boolean, ActionError?, SlopeRecord?, number?, SlopeMetrics?)
	return placeSlope(player, flat, nil)
end

-- Refonte B2 (PadService seulement) : piste d'Émile au tracé conseillé, au prix du bouton.
function SlopeService.PlaceForPad(
	player: Player,
	flat: { number },
	price: number
): (boolean, ActionError?, SlopeRecord?)
	local ok, refusal, record = placeSlope(player, flat, price)
	return ok, refusal, record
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
	publishSnow(player, nil)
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

-- Piste des visiteurs (la plus longue piste valide) : (identifiant, longueur en m, COPIE de la neige). Sans piste
-- valide : (nil, 0, {}).
function SlopeService.GetMainSlope(player: Player): (number?, number, { number })
	local record, length = mainRecord(player)
	if record == nil then
		return nil, 0, {}
	end
	return record.id, length, if record.snow then table.clone(record.snow) else SnowRules.Fresh(length)
end

-- Lot 2 : pistes VALIDES (mesurées), dans l'ordre de la station, avec une COPIE de leur neige. Liste vide sans
-- profil ou avant la reconstruction.
function SlopeService.GetValidSlopes(player: Player): { ValidSlope }
	local profile = PlayerDataService.GetProfile(player)
	local state = built[player]
	local list: { ValidSlope } = {}
	if profile == nil or state == nil then
		return list
	end
	for _, record in profile.Data.station.slopes do
		local metrics = state.metrics[record.id]
		if metrics then
			table.insert(list, {
				id = record.id,
				points = table.clone(record.points),
				lengthMeters = metrics.lengthMeters,
				difficulty = metrics.difficulty,
				snow = if record.snow then table.clone(record.snow) else SnowRules.Fresh(metrics.lengthMeters),
			})
		end
	end
	return list
end

-- Usure de la neige de la piste `id` après `descents` descentes terminées (VisitorService, une fois par seconde
-- réelle). Synchrone. Aucune sauvegarde anticipée : autosauvegarde ou départ (la neige n'a aucune valeur d'argent).
-- Arbre v2 (DEC-074, PIS) : `wearFactor` (1 − SnowWear, borné à [0,5 ; 1]) et `floor` (neige de culture PIS_SA : 60),
-- calculés par VisitorService à partir des compétences ; absents = usure d'avant.
function SlopeService.ApplyWear(
	player: Player,
	id: unknown,
	descents: unknown,
	wearFactor: number?,
	floor: number?
): boolean
	if not Guard.Integer(descents, 1, 100_000) or not Guard.Integer(id, 1, Limits.MaxId) then
		return false
	end
	local factor = if wearFactor ~= nil and wearFactor == wearFactor then math.clamp(wearFactor, 0.5, 1) else 1
	local minimum = if floor ~= nil and floor == floor then math.clamp(floor, 0, 100) else nil
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	for _, record in profile.Data.station.slopes do
		if record.id == id then
			if record.snow == nil then
				return false
			end
			SnowRules.WearInPlace(record.snow, (descents :: number) * factor, minimum)
			publishSnow(player, record)
			return true
		end
	end
	return false
end

-- Studio seulement (MET_Debug "SetSnow") : toute la neige de la piste des visiteurs à `quality` (0..100, demi-point).
-- Sert aux tests du terme Neige (critère 4) et de l'objectif « Dame ta piste » avant la dameuse (tranche B).
function SlopeService.SetSnowForDebug(player: Player, quality: unknown): boolean
	if not RunService:IsStudio() or not Guard.NumberInRange(quality, 0, 100) then
		return false
	end
	local record = mainRecord(player)
	if record == nil or record.snow == nil then
		return false
	end
	local value = math.clamp(math.round((quality :: number) * 2) / 2, 0, 100)
	for index in record.snow do
		record.snow[index] = value
	end
	publishSnow(player, record)
	PlayerDataService.MarkDirty(player)
	checkSnowObjectives(player)
	return true
end

-- Tranche B : piste des visiteurs telle que la dameuse la suit (mesure serveur). nil sans piste valide, pendant une
-- quarantaine ou sans neige.
-- 2026-12-08 (test du créateur, mission 7.2 « toutes les pistes damées ») : la dameuse ne suivait que la plus
-- longue piste, les autres restaient à 0. `id` donné : cette piste ; sinon la piste la MOINS damée (neige moyenne la
-- plus basse, à égalité la plus longue) : chaque sortie de la dameuse prend la piste suivante à damer.
function SlopeService.GetDriveInfo(player: Player, id: number?): DriveInfo?
	local state = built[player]
	local profile = PlayerDataService.GetProfile(player)
	if state == nil or state.quarantine ~= nil or profile == nil then
		return nil
	end
	-- U0-B : choix extrait dans GroomerRules.PickSlope (testé ; même règle pour l'attribut GroomerNextSlope).
	local target = if id ~= nil then id else GroomerRules.PickSlope(groomCandidates(profile, state))
	local record: SlopeRecord? = nil
	for _, candidate in profile.Data.station.slopes do
		if candidate.id == target then
			record = candidate
			break
		end
	end
	if record == nil or record.snow == nil then
		return nil
	end
	local metrics = state.metrics[record.id]
	if metrics == nil or state.models[record.id] == nil then
		return nil
	end
	return {
		id = record.id,
		samples = table.clone(metrics.samples),
		heights = table.clone(metrics.heights),
		lengthMeters = metrics.lengthMeters,
		ribbonWidth = math.max(record.width, World.SlopeMinWidth),
		sectionCount = #record.snow,
		difficulty = metrics.difficulty,
	}
end

-- DEC-085 (enchaînement des pistes) : pistes que la dameuse peut prendre (mêmes que GetDriveInfo : valides, avec
-- neige et modèle, ordre de la station) ; vide sans état construit ou pendant une quarantaine. Copies.
function SlopeService.GetGroomCandidates(player: Player): { GroomerRules.SlopeCandidate }
	local state = built[player]
	local profile = PlayerDataService.GetProfile(player)
	if state == nil or state.quarantine ~= nil or profile == nil then
		return {}
	end
	return groomCandidates(profile, state)
end

-- Tranche B : damage des tronçons `indices` (1 = départ en haut) de SA piste `id`, décidés par GroomerService.
-- Chaque indice passe par SnowRules.Groom : un indice hors piste (ou mal formé) est refusé sans effet (critère 15).
-- Renvoie le nombre de tronçons damés. Synchrone ; MarkDirty si au moins un ; objectif « Dame ta piste ».
function SlopeService.GroomSections(player: Player, id: unknown, indices: { unknown }): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not Guard.Integer(id, 1, Limits.MaxId) or typeof(indices) ~= "table" then
		return 0
	end
	local state = built[player]
	if state == nil or state.quarantine ~= nil then
		return 0
	end
	local record: SlopeRecord? = nil
	for _, candidate in profile.Data.station.slopes do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	local snow = if record then record.snow else nil
	if record == nil or snow == nil or state.metrics[record.id] == nil then
		return 0
	end
	local groomed = 0
	for _, index in indices do
		if SnowRules.Groom(snow, index) then
			groomed += 1
		end
	end
	if groomed > 0 then
		publishSnow(player, record)
		PlayerDataService.MarkDirty(player)
		checkSnowObjectives(player)
	end
	return groomed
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
	publishSnow(player, nil)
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
			maxSlopes = DomainRules.RebuildMaxSlopes, -- lot 2 : jamais de destruction si l'interrupteur repasse à false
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
		-- Phase 3 : neige recalée sur les tronçons de la piste mesurée (absente : neige neuve, profil v5).
		local snow, resized = SnowRules.Resize(record.snow, keptMetrics[position].lengthMeters)
		if resized and record.snow ~= nil then
			warn(
				`[Slope] Neige de la piste #{record.id} recalée ({#record.snow} -> {#snow} tronçons) pour {player.UserId}`
			)
			dirty = true
		end
		record.snow = snow
		attachModel(player, index, state, record, keptMetrics[position])
		publishSnow(player, record)
	end
	publishSnow(player, nil)
	if quarantine then
		state.quarantine = why or "quarantine"
		publishGroomInfo(player) -- U0-B : aucune piste pour la dameuse pendant une quarantaine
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
	checkSnowObjectives(player)
	-- E4-01 : barrière de reconstruction (StationService n'ouvre qu'après les pistes ET les téléskis).
	publishValid(player, state)
	SlopeService.SlopesChanged:Fire(player)
end

-- ===== Remotes =====

-- Refonte B2 (DEC-040, DEC-048) : pendant le Réveil (boutons au sol), aucune construction par menu : refus "Phase".
local function inAwakening(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and PadRules.IsActive(profile.Data.onboarding)
end
local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- SEC-04 (audit anti-triche du 2026-12-11) : SlopePlace et SlopeRemove passent par Utilities/BuildRequests (types,
-- bornes et nombre EXACT d'arguments).

local function onSlopePlace(player: Player, points: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "SlopePlace", ok = false, error = "Phase" })
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : portée mesurée sur une position fiable (attente courte après un déplacement).
	if not MovementService.WaitPositionTrusted(player) then
		sendResult(player, { action = "SlopePlace", ok = false, error = "TooFar" })
		return
	end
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
	if inAwakening(player) then
		sendResult(player, { action = "SlopeRemove", ok = false, error = "Phase" })
		return
	end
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
	Net.OnServerEvent(Network.Names.SlopePlace, BuildRequests.SlopePlace, onSlopePlace)
	Net.OnServerEvent(Network.Names.SlopeRemove, BuildRequests.Id, onSlopeRemove)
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
