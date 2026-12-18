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
--   StationService.SetValidObjects (ouverture et objectif OpenStation).
-- - Démolition : remboursement de 100 % du prix payé (borné au catalogue du niveau, E3-04) ;
--   StationLedger.RemoveThenRefund (retiré AVANT le crédit, E3-01). La station se referme si elle était ouverte.
-- - Reconstruction (ValleyOccupied) : prix payé borné, revalidation (LiftRules.Evaluate sans liaison, sans
--   inversion) ; téléski invalide retiré et remboursé, sauf quarantaine (E3-03) où rien n'est retiré ni écrit.
-- - Seul service qui modifie profile.Data.station.lifts (nextId partagé, StationLedger).
-- - Perches : fixes au prototype (animation côté client sur l'horloge serveur : plus tard, §3).
-- - Jalon 5 : amélioration niv. 2 (Upgrade, appelé par ConstructionService pour la Remote BuildUpgrade) : prix
--   Economy.Lift.Level2Cost (DEC-064 : niv. 3 et 4 au prix du panneau, EconomyRules.UpgradeCost, refus "Locked" tant
--   que la barre de pastilles UpgradeRules.NextLevel n'est pas pleine ; même modèle, panneau « NIV. n »),
--   StationLedger.UpgradeThenPay (niveau et prix payé cumulé AVANT le débit "Upgrade"),
--   remboursement borné par EconomyRules.MaxPaid (plafond historique E4-03) ; objectif UpgradeLift (aussi à la
--   reconstruction si le téléski sauvegardé est déjà niv. 2 ET que son prix payé couvre le prix complet actuel
--   des niveaux 1 et 2 : preuve minimale du paiement, correctif QA E5-01). Corrections QA E4-01 / E4-02 / E3-03 b : téléskis VALIDES publiés à
--   StationService.SetValidObjects (fin de reconstruction, pose, démolition) au lieu de Refresh ; pendant une
--   quarantaine, Place, Remove et Upgrade sont refusés ("Maintenance").
-- - Phase 3, tranche B (GDD v1.3 §10.4) : couleurs des gares (SetColors, appelé par ConstructionService.PaintAny
--   pour la Remote BuildPaint) : gratuit, indices de palette seulement (CustomizeRules), record.colors sauvegardé
--   (schéma v6), appliqué au modèle (BuildingModels.ApplyColors), attribut Colors, LiftsChanged (BeautyService : la
--   gare aval personnalisée donne +10 au lieu « Pied des pistes »).
-- - Alpha, lot 2 (spec §3 A1, Utilities/DomainRules) : genre de remontée "TBar" (téléski) ou "Chair" (télésiège 4
--   places, 1 200 €, 150-400 m, greybox TrackModels en attendant l'Art). LiftPlace accepte un 5e argument optionnel
--   (genre validé par Guard.OneOf(Station.LiftKinds), défaut "TBar" : un ancien client reste compris). Pose : plafond
--   et déblocage DomainRules.LiftRefusal (2 remontées dont 1 téléski et 1 télésiège ; télésiège après 2 pistes ;
--   "Locked" ou "Cap" sans débit), séparation des lignes ("Overlap" à moins de LiftRules.MinSeparation), liaison à une
--   piste existante seulement si aucune autre remontée n'existe (DomainRules.LiftNeedsLink). Reconstruction : plafonds
--   DomainRules.RebuildMaxLifts / RebuildMaxOfKind (jamais de destruction si Config/Features repasse à false).
--   Attribut LiftKind du modèle.
--
-- API publique (serveur seulement) :
--   LiftService.LiftsChanged : Signal<(Player)>
--   LiftService.SetColors(player, id, c1, c2, c3): (boolean, ActionError?, { number }? colors)  -- tranche B
--   LiftService.Place(player, bx, bz, tx, tz, kind?): (boolean, ActionError?, LiftRecord?, number? cost, LiftMetrics?)
--   LiftService.PlaceOnLine(player, kind): mêmes retours que Place ; ligne unique du genre (télésiège : EmileChair)
--   LiftService.Remove(player, id): (boolean, ActionError?, number? refund, LiftRecord?)
--   LiftService.Upgrade(player, id): (boolean, ActionError?, number? cost, LiftRecord?)  -- "Invalid" si id inconnu
--   LiftService.Describe(player): { LiftSummary }?
--   LiftService.GetModel(player, id): Model?  -- modèle d'une remontée de SA station (UpgradeService : attribut Steps)
--   LiftService.RefreshLook(player, id): (boolean, ActionError?)  -- DEC-099 : modèle refait à son apparence (LookService)
--   LiftService.RefreshHeritage(player, preview?): boolean  -- téléski de Steve restauré (HeritageLiftRules) ; preview : Studio
-- DEC-099 (télésiège animé) : le télésiège prend le kit MET_KitChair_* de son apparence (LookRules : 1 blocs, 2 bois,
-- 3 réaliste ; greybox si le kit manque), sans aucun siège côté serveur. Le Model porte la ligne (ChairPath, ChairOffset,
-- TrackModels), la vitesse du câble (ChairSpeed, calée sur VisitorRules.ChairRideSeconds) et le tag ChairLiftTag :
-- chaque client fait défiler les sièges sur l'horloge du serveur (ChairLiftController, Utilities/ChairCycle) ;
-- ChairRideService y assoit les joueurs.
--   LiftService.ResetProfileForDebug(player): boolean  -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   LiftService.GetAnomalies(): { [string]: number } -- "rebuildRemoved", "rebuildQuarantine", "paidClamped", "modelMissing"
-- Remotes : LiftPlace, LiftRemove (Net : débit, Guard) -> ActionResult.
-- B6 (DEC-051, CONSTRUCTION_ENCADREE §3.4 et §5.1) : lignes UNIQUES jusqu'à l'alpha. La Remote LiftPlace ne pose plus
-- là où le client vise : le serveur IGNORE les gares envoyées et pose sur la ligne de la Config (téléski : EmileTBar,
-- gares conseillées LiftRules.Suggest depuis la 1re piste, comme le bouton du Réveil ; télésiège : EmileChair, gares
-- fixes de Config/ValleyTemplate.Lines). Un téléski posé librement avant B6 reste où il est jusqu'à sa démolition.
-- MET_Debug (LiftService.Place) garde la pose libre (Studio) pour le téléski ; le télésiège est TOUJOURS posé sur la
-- ligne EmileChair (mission 2.1, DEC-098, point 6.8 : un seul, jamais ailleurs ; Utilities/ChairLine).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local PadRules = require(Shared.Utilities.PadRules)
local CinematicRules = require(Shared.Utilities.CinematicRules)
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local DomainRules = require(Shared.Utilities.DomainRules)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildRequests = require(Shared.Utilities.BuildRequests)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local Format = require(Shared.Utilities.Format)
local Guard = require(Shared.Utilities.Guard)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local ChairCycle = require(Shared.Utilities.ChairCycle)
local ChairLift = require(Shared.Config.ChairLift)
local ChairLine = require(Shared.Utilities.ChairLine)
local LookRules = require(Shared.Utilities.LookRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local LiftRules = require(Shared.Utilities.LiftRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NoSnowZone = require(Shared.Utilities.NoSnowZone)
local Snowball = require(Shared.Config.Snowball)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)
local StationLedger = require(Shared.Utilities.StationLedger)
local TrackModels = require(Shared.Utilities.TrackModels)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)

local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type LiftRecord = Station.LiftRecord
type LiftMetrics = LiftRules.LiftMetrics

export type LiftSummary = {
	id: number,
	kind: string, -- lot 2 : "TBar" | "Chair"
	bottom: Vector2,
	top: Vector2,
	level: number,
	paid: number,
	lengthMeters: number?,
	riseMeters: number?,
	pylons: number?,
	hasModel: boolean,
	colors: { number }, -- tranche B : 3 indices de palette (0 = couleur d'origine)
}

-- quarantine : raison de la quarantaine de reconstruction (E3-03), nil sinon.
type BuiltState = {
	valley: number,
	models: { [number]: Model },
	metrics: { [number]: LiftMetrics },
	quarantine: string?,
}

local LATTR = ClientContract.LiftAttributes

local LiftService = {}

LiftService.LiftsChanged = Signal.new() :: Signal.Signal<Player>

local built: { [Player]: BuiltState } = {}
local anomalies: { [string]: number } = {}
-- Studio seulement (MET_Debug HeritageCinematic sans `real`) : aperçu du téléski restauré pour la session, rien d'écrit.
local heritagePreview: { [Player]: boolean } = {}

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

-- E4-01 / E4-02 : téléskis valides (mesurés : reconstruits ou posés en jeu) publiés à StationService.
local function publishValid(player: Player, state: BuiltState)
	local ids: { [number]: boolean } = {}
	for id in state.metrics do
		ids[id] = true
	end
	StationService.SetValidObjects(player, "Lift", ids)
end

-- Panneau « NIV. 2 » au-dessus de la gare aval (jalon 5).
local function applyLevel(model: Model, index: number, record: LiftRecord, metrics: LiftMetrics)
	model:SetAttribute(LATTR.Level, record.level)
	model:SetAttribute(LATTR.Paid, record.paid)
	local origin = ValleyService.GetOriginCFrame(index)
	local at: Vector3? = nil
	if origin then
		local flat = origin:PointToWorldSpace(Vector3.new(record.bottom.X, 0, record.bottom.Y))
		at = Vector3.new(flat.X, metrics.bottomHeight + 14, flat.Z)
	end
	BuildingModels.AddLevelBadge(model, record.level, at)
end

-- DEC-099 : apparence du télésiège (LookRules : 1 + pastilles « Look » de l'objet ; 1 = blocs, 2 = bois, 3 = réaliste).
local function chairLook(player: Player, record: LiftRecord): number
	local profile = PlayerDataService.GetProfile(player)
	local version = if profile then LookRules.BuildingVersion(profile.Data.upgrades, record.kind, record.id) else nil
	return math.clamp(version or 1, 1, LookRules.MaxVersion)
end

-- DEC-099 : vitesse du câble calée sur la montée des visiteurs (VisitorRules.ChairRideSeconds, même longueur que la
-- simulation) : un visiteur assis arrive en haut quand le serveur le fait descendre. Bornée (Config/ChairLift.SpeedRange).
-- Tag ChairLiftTag : sièges animés (ChairLiftController) et embarquement des joueurs (ChairRideService).
local function publishChair(model: Model, metrics: LiftMetrics)
	local supports = TrackModels.ChairSupports(model)
	local offset = model:GetAttribute(LATTR.ChairOffset)
	local loop = if supports and typeof(offset) == "number"
		then ChairCycle.Build(supports, offset, 1, ChairLift.SeatSpacing, ChairLift.BoardAlong, ChairLift.UnloadAlong)
		else nil
	if loop == nil then
		countAnomaly("chairLineInvalid")
		warn(`[Lift] Ligne du télésiège illisible ({model.Name}) : sièges non animés`)
		return
	end
	local seconds = VisitorRules.ChairRideSeconds(metrics.lengthMeters)
	local range = ChairLift.SpeedRange
	local speed = math.clamp((loop.unloadS - loop.boardS) / math.max(1, seconds), range.min, range.max)
	model:SetAttribute(LATTR.ChairSpeed, math.round(speed * 1000) / 1000)
	CollectionService:AddTag(model, ClientContract.ChairLiftTag)
end

-- 2026-12-09 (retour du créateur sur « L'héritage ») : le téléski de Steve (premier téléski du joueur) est restauré dès
-- la fin de la grande réparation JOUÉE (HeritageLiftRules.IsRestored : plaque TBar6 ET dernier boulon serré, U1) : poulie d'Émile,
-- cabane du levier, lanternes et pylônes de l'Art, PERSISTANTS (reconstruits à chaque chargement).
local function heritageWanted(player: Player, record: LiftRecord): boolean
	if record.kind ~= "TBar" then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data
	if HeritageLiftRules.HeritageLiftId(data.station.lifts) ~= record.id then
		return false
	end
	if heritagePreview[player] == true then
		return true
	end
	local onboarding = (data :: any).onboarding
	if HeritageLiftRules.IsRestored(data.cinematicsSeen, if onboarding then onboarding.pads else nil) then
		return true
	end
	-- Boucle du début (Features.HandsOnStart, 2026-12-18) : le joueur a serré le boulon lui-même AVANT que le téléski lui
	-- soit accordé (aucune plaque TBar6) : son téléski garde l'allure restaurée du décor (Services/RepairLiftService),
	-- sans saut visible. Apparence seulement.
	return NewStartLayout.IsOn()
		and FeatureGate.IsOn("HandsOnStart", player)
		and typeof(data.cinematicsSeen) == "table"
		and CinematicRules.IsSeenValue((data.cinematicsSeen :: any)[HeritageLiftRules.SeenId])
end

-- Modèle d'une ligne (gares, pylônes, câbles, perches), non parenté : celui d'une vraie remontée et celui du décor.
local function buildModel(
	index: number,
	origin: CFrame,
	line: { bottom: Vector2, top: Vector2, kind: string },
	metrics: LiftMetrics,
	heritage: boolean,
	look: number?
): Model
	local heightAt = heightFn(index)
	local pylonHeights: { number } = {}
	for position, pylon in metrics.pylons do
		-- Terrain manquant sous un pylône (improbable : la ligne a été vérifiée) : interpolation des gares.
		local t = position / (#metrics.pylons + 1)
		pylonHeights[position] = heightAt(pylon)
			or (metrics.bottomHeight + (metrics.topHeight - metrics.bottomHeight) * t)
	end
	-- Critère 19c (R3) : sol le plus bas sous les 4 coins de chaque socle -> fondation jusqu'au sol (jamais de
	-- gare qui flotte en pente). Les mesures de jeu (longueur, dénivelé, liaison) restent prises au centre.
	local along = line.top - line.bottom
	local sizes = TrackModels.StationSizesFor(line.kind)
	local bottomLow = BuildGeometry.HeightRange(LiftRules.StationSamples(line.bottom, along, sizes.Bottom), heightAt)
	local topLow = BuildGeometry.HeightRange(LiftRules.StationSamples(line.top, along, sizes.Top), heightAt)
	return TrackModels.CreateLift(origin, {
		bottom = line.bottom,
		top = line.top,
		bottomHeight = metrics.bottomHeight,
		topHeight = metrics.topHeight,
		pylons = metrics.pylons,
		pylonHeights = pylonHeights,
		bottomLow = bottomLow,
		topLow = topLow,
		chair = line.kind == "Chair",
		look = look,
		heritage = heritage,
		heightAt = if heritage then heightAt else nil,
	})
end

local function spawnModel(player: Player, index: number, record: LiftRecord, metrics: LiftMetrics): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or origin == nil then
		return nil
	end
	local heritage = heritageWanted(player, record)
	local look = if record.kind == "Chair" then chairLook(player, record) else nil
	local along = record.top - record.bottom
	local model = buildModel(index, origin, record, metrics, heritage, look)
	model.Name = `Lift_{record.id}`
	if heritage then
		model:SetAttribute(LATTR.HeritageRestored, true)
	end
	model:SetAttribute(LATTR.LiftId, record.id)
	model:SetAttribute(LATTR.LiftKind, record.kind)
	model:SetAttribute(LATTR.OwnerUserId, player.UserId)
	model:SetAttribute(LATTR.BottomX, record.bottom.X)
	model:SetAttribute(LATTR.BottomZ, record.bottom.Y)
	model:SetAttribute(LATTR.TopX, record.top.X)
	model:SetAttribute(LATTR.TopZ, record.top.Y)
	model:SetAttribute(LATTR.LengthMeters, math.round(metrics.lengthMeters * 10) / 10)
	model:SetAttribute(LATTR.Colors, CustomizeRules.ColorsText(record.colors))
	-- Pastilles achetées (panneau d'amélioration) : relues dans `upgrades` à chaque création du modèle.
	local profile = PlayerDataService.GetProfile(player)
	model:SetAttribute(
		ClientContract.BuildingAttributes.Steps,
		UpgradeRules.StepsFor(if profile then profile.Data.upgrades else nil, record.kind, record.id)
	)
	BuildingModels.ApplyColors(model, record.colors)
	applyLevel(model, index, record, metrics)
	if record.kind == "Chair" then
		publishChair(model, metrics)
	end
	-- File d'attente au pied de la remontée : sans boules de neige (QA M4, §16.5.6). Boîte de LiftQueueSize centrée un
	-- peu en aval de la gare de départ, dans l'axe de la ligne (aucune pièce ajoutée au modèle).
	local queue = Snowball.LiftQueueSize
	local alongUnit = if along.Magnitude > 1e-6 then along.Unit else Vector2.new(0, 1)
	local center = record.bottom - alongUnit * (queue.Z / 2 - 8)
	local flat = origin:PointToWorldSpace(Vector3.new(center.X, 0, center.Y))
	local at = Vector3.new(flat.X, metrics.bottomHeight + queue.Y / 2 - 2, flat.Z)
	local worldAlong = origin:VectorToWorldSpace(Vector3.new(alongUnit.X, 0, alongUnit.Y))
	NoSnowZone.Mark(model, CFrame.lookAt(at, at + worldAlong), queue)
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

-- QA R1 (DEC-172) : prix de reconstruction (UpgradeService.ReplacementCents), démolition seulement ; nil drapeau éteint.
local refundCap: ((Player, any) -> number?)? = nil

local function refundOf(record: LiftRecord, replacement: number?): number
	return EconomyRules.RefundFor(record.kind, record.level, record.paid, false, replacement)
end

-- ===== API publique =====

-- `padPrice` (refonte B2, PadService) : prix du bouton au sol (débit "Pad"), sans contrôle de portée.
local function placeLift(
	player: Player,
	bx: unknown,
	bz: unknown,
	tx: unknown,
	tz: unknown,
	kindArg: unknown?,
	padPrice: number?,
	onLine: boolean?
): (boolean, ActionError?, LiftRecord?, number?, LiftMetrics?)
	-- Prix d'une plaque (PadService, Config) : 0 = offert, jamais négatif ni décimal (EconomyRules.IsValidPrice).
	if padPrice ~= nil and not EconomyRules.IsValidPrice(padPrice) then
		return false, "Invalid", nil, nil, nil
	end
	-- Lot 2 : genre optionnel (défaut "TBar"), dans le catalogue fermé Station.LiftKinds.
	local kindValue: unknown = if kindArg == nil then "TBar" else kindArg
	if not Guard.OneOf(kindValue, Station.LiftKinds) then
		return false, "Invalid", nil, nil, nil
	end
	local kind = kindValue :: Station.LiftKind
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
	local tbars, chairs = DomainRules.CountKinds(station.lifts)
	-- Test PS5 du 14/12 (option A cachée) : pose de la PREMIÈRE remontée du genre (« LVL:<genre>#1 ») d'un palier fermé :
	-- refusée (hors bouton au sol, prix propre).
	if
		padPrice == nil
		and not DomainRules.HasLiftOfKind(kind, tbars, chairs)
		and not MultRules.Sellable(data, MultPrices.LevelKey(kind, 1))
	then
		return false, "Locked", nil, nil, nil
	end
	local ok, refusal, metrics, cost = LiftRules.Check({
		zones = ValleyService.GetZones(index, "Lift"),
		liftCount = #station.lifts,
		kind = kind,
		maxLifts = DomainRules.MaxLifts(),
		unlockRefusal = DomainRules.LiftRefusal(kind, #station.slopes, tbars, chairs),
		others = station.lifts :: { any },
		-- DEC-178 : seule la première remontée du genre paie le prix de l'échelle (« LVL:<genre>#1 »).
		secondary = DomainRules.HasLiftOfKind(kind, tbars, chairs),
		-- Liaison exigée seulement pour la première remontée (le télésiège précède souvent sa piste).
		slopes = if DomainRules.LiftNeedsLink(#station.lifts) then station.slopes :: { any } else {},
		heightAt = heightFn(index),
		balance = if padPrice then nil else data.cents,
		allowSwap = true,
		-- Bouton au sol ou ligne prédéfinie (B6) : gares tirées de la Config, pas de la visée du joueur.
		checkReach = padPrice == nil and onLine ~= true,
		reachFrom = ValleyService.GetCharacterLocal(player),
	}, bx, bz, tx, tz)
	if not ok or metrics == nil or cost == nil then
		return false, refusal or "Invalid", nil, cost, metrics
	end
	local measured: LiftMetrics = metrics
	local price: number = padPrice or cost
	if data.cents < price then
		return false, "Funds", nil, price, measured
	end
	-- E3-02 : enregistré AVANT le débit, retiré si le débit est refusé.
	local placed, record, failure = StationLedger.InsertThenPay(station, station.lifts, function(id: number)
		local newRecord: LiftRecord =
			{ id = id, kind = kind, bottom = measured.bottom, top = measured.top, level = 1, paid = price }
		return newRecord
	end, function(): boolean
		-- Plaque « Offert » (ACCUEIL_10_MIN §12) : prix 0 du bouton, aucun débit, prix payé 0 (remboursement 0).
		if padPrice ~= nil then
			return EconomyService.TryPay(player, price, "Pad")
		end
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
	publishValid(player, state)
	return true, nil, record, price, measured
end

function LiftService.Place(
	player: Player,
	bx: unknown,
	bz: unknown,
	tx: unknown,
	tz: unknown,
	kindArg: unknown?
): (boolean, ActionError?, LiftRecord?, number?, LiftMetrics?)
	if kindArg == "Chair" then
		-- Mission 2.1 (DEC-098, point 6.8) : le télésiège ne se pose QUE sur la ligne EmileChair, même par MET_Debug.
		local bottom, top = ChairLine.Bottom(), ChairLine.Top()
		return placeLift(player, bottom.X, bottom.Y, top.X, top.Y, kindArg, nil, true)
	end
	return placeLift(player, bx, bz, tx, tz, kindArg, nil)
end

-- Refonte B2 (PadService seulement) : téléski d'Émile (gares conseillées), au prix du bouton.
function LiftService.PlaceForPad(
	player: Player,
	bottom: Vector2,
	top: Vector2,
	price: number
): (boolean, ActionError?, LiftRecord?)
	local ok, refusal, record = placeLift(player, bottom.X, bottom.Y, top.X, top.Y, "TBar", price)
	return ok, refusal, record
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
	if state.quarantine ~= nil then
		return false, "Maintenance", nil, nil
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
	-- QA R1 : jamais plus que le prix de reconstruction du moment (drapeau allumé ; nil sinon).
	local refund = refundOf(record, if refundCap then refundCap(player, record) else nil)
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
	publishValid(player, state)
	return true, nil, refund, record
end

-- Jalon 5 : amélioration du téléski au niveau suivant (niv. 2 : une perche toutes les 5 s). Synchrone. Refus :
-- NotLoaded, NotOwner, Maintenance, Invalid (identifiant inconnu dans SA station, ou téléski en quarantaine sans
-- métriques), Cap (niveau maximal), Funds. 3e valeur : prix débité (ou refusé).
function LiftService.Upgrade(player: Player, id: unknown): (boolean, ActionError?, number?, LiftRecord?)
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
	local record: LiftRecord? = nil
	for _, candidate in profile.Data.station.lifts do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil or state.metrics[record.id] == nil then
		return false, "Invalid", nil, record
	end
	-- DEC-172 (lot 5, point 1) : 2e remontée du genre : prix d'avant (le bonus « LVL: » ne compte que la première).
	local cost = EconomyRules.UpgradeCost(
		record.kind,
		record.level,
		not MultRules.IsFirstOfKind(profile.Data, record.kind, record.id)
	)
	if cost == nil then
		return false, "Cap", nil, record
	end
	-- Test PS5 du 14/12 (option A cachée) : niveau de l'échelle (« LVL:<genre>#<n> ») d'un palier fermé : refusé, pour
	-- la PREMIÈRE remontée du genre seulement (les autres paient le prix d'avant, hors échelle).
	if
		MultRules.IsFirstOfKind(profile.Data, record.kind, record.id)
		and not MultRules.Sellable(profile.Data, `LVL:{record.kind}#{record.level + 1}`)
	then
		return false, "Locked", nil, record
	end
	local price: number = cost
	-- DEC-064 : niveaux 3 et 4 du téléski (panneau d'amélioration) : barre de pastilles pleine exigée ICI (le client ne
	-- fait qu'afficher). Le niv. 2 garde la règle d'avant (rien ne change avant 25 min).
	local target = UpgradeRules.Target(record.kind)
	if target and record.level + 1 >= 3 then
		local lines = profile.Data.upgrades[UpgradeRules.KeyFor(record.id)] or {}
		local nextLevel, full = UpgradeRules.NextLevel(target, lines, record.level)
		if nextLevel == nil or not full then
			return false, "Locked", price, record
		end
	end
	if profile.Data.cents < price then
		return false, "Funds", price, record
	end
	-- Niveau et prix payé posés AVANT le débit, rétablis si le débit est refusé (StationLedger).
	local upgraded = StationLedger.UpgradeThenPay(record, price, function(): boolean
		return EconomyService.TryDebit(player, price, "Upgrade")
	end)
	if not upgraded then
		return false, "Funds", price, record
	end
	local model = state.models[record.id]
	local metrics = state.metrics[record.id]
	if model and metrics then
		applyLevel(model, index, record, metrics)
	end
	PlayerDataService.MarkDirty(player)
	LiftService.LiftsChanged:Fire(player)
	if record.level >= 2 then
		ObjectiveService.Complete(player, "UpgradeLift")
	end
	return true, nil, price, record
end

-- Tranche B : couleurs des gares de SON téléski (gratuit). Refus : NotLoaded, NotOwner, Invalid (identifiant
-- inconnu dans SA station, couleur hors palette), Maintenance. Mêmes couleurs : accepté sans écriture.
function LiftService.SetColors(
	player: Player,
	id: unknown,
	c1: unknown,
	c2: unknown,
	c3: unknown
): (boolean, ActionError?, { number }?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) or not CustomizeRules.IsValidColors(c1, c2, c3) then
		return false, "Invalid", nil
	end
	local record: LiftRecord? = nil
	for _, candidate in profile.Data.station.lifts do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil or not CustomizeRules.CanRecolor(record.kind) then
		return false, "Invalid", nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil
	end
	local colors = { c1 :: number, c2 :: number, c3 :: number }
	if CustomizeRules.Equal(record.colors, colors) then
		return true, nil, colors
	end
	record.colors = colors
	local model = state.models[record.id]
	if model then
		model:SetAttribute(LATTR.Colors, CustomizeRules.ColorsText(colors))
		BuildingModels.ApplyColors(model, colors)
	end
	PlayerDataService.MarkDirty(player)
	LiftService.LiftsChanged:Fire(player)
	return true, nil, table.clone(colors)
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
			kind = record.kind,
			bottom = record.bottom,
			top = record.top,
			level = record.level,
			paid = record.paid,
			lengthMeters = if metrics then metrics.lengthMeters else nil,
			riseMeters = if metrics then metrics.riseMeters else nil,
			pylons = if metrics then #metrics.pylons else nil,
			hasModel = state ~= nil and state.models[record.id] ~= nil,
			colors = CustomizeRules.Normalize(record.colors),
		})
	end
	return list
end

-- DEC-099 (LookService, plaque d'apparence du télésiège) : modèle refait à sa version actuelle (gares, pylônes, sièges
-- du kit de cette apparence). Refus : NotOwner, Maintenance, Invalid (identifiant inconnu ou sans modèle).
function LiftService.RefreshLook(player: Player, id: number): (boolean, ActionError?)
	local profile = PlayerDataService.GetProfile(player)
	local index, state = ownValley(player)
	if profile == nil or index == nil or state == nil then
		return false, "NotOwner"
	end
	if state.quarantine ~= nil then
		return false, "Maintenance"
	end
	local record: LiftRecord? = nil
	for _, candidate in profile.Data.station.lifts do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	local old = if record then state.models[record.id] else nil
	local metrics = if record then state.metrics[record.id] else nil
	if record == nil or old == nil or metrics == nil then
		return false, "Invalid"
	end
	local fresh = spawnModel(player, index, record, metrics)
	if fresh == nil then
		return false, "Invalid"
	end
	old:Destroy()
	state.models[record.id] = fresh
	LiftService.LiftsChanged:Fire(player)
	return true, nil
end

-- Téléski de Steve : modèle refait s'il doit passer à l'état restauré (ou en sortir). Appelé par HeritageCinematic.Repair
-- et .Play (après « déjà vu ») ; `preview` (Studio seulement, MET_Debug) : restauré pour la session
-- sans rien écrire. Vrai si le modèle est (ou était déjà) dans le bon état ; sinon faux et la raison ("NotLoaded",
-- "NoLift", "Maintenance", "Invalid"...).
-- QA M3 (2026-12-09) : un échec n'est plus silencieux. Il est journalisé (warn « [Lift] téléski de Steve non
-- restauré ») et compté (anomalie "heritageRefresh") ; si la vallée n'était pas prête ou si le modèle n'a pas pu être
-- refait, UNE 2e tentative est faite RETRY_HERITAGE_SECONDS plus tard (les appelants n'ont rien à gérer). Pas de 2e
-- tentative si le joueur n'a aucun téléski (rien à restaurer) ni pendant une quarantaine (Maintenance : la reconstruction
-- de la vallée relira l'état voulu).
local RETRY_HERITAGE_SECONDS = 2

local function refreshHeritageOnce(player: Player): (boolean, string?)
	local profile = PlayerDataService.GetProfile(player)
	local state = built[player]
	if profile == nil or state == nil then
		return false, "NotLoaded"
	end
	local id = HeritageLiftRules.HeritageLiftId(profile.Data.station.lifts)
	if id == nil then
		return false, "NoLift"
	end
	local model = state.models[id]
	if model == nil then
		return false, "NoModel"
	end
	local record: LiftRecord? = nil
	for _, candidate in profile.Data.station.lifts do
		if candidate.id == id then
			record = candidate
		end
	end
	if record == nil then
		return false, "NoLift"
	end
	if (model:GetAttribute(LATTR.HeritageRestored) == true) == heritageWanted(player, record) then
		return true, nil
	end
	local ok, err = LiftService.RefreshLook(player, id)
	return ok, if ok then nil else (err or "Invalid")
end

local function heritageFailed(player: Player, reason: string, attempt: number)
	countAnomaly("heritageRefresh")
	warn(`[Lift] téléski de Steve non restauré pour {player.Name} : {reason} (essai {attempt})`)
end

function LiftService.RefreshHeritage(player: Player, preview: boolean?): (boolean, string?)
	if preview == true and RunService:IsStudio() then
		heritagePreview[player] = true
	end
	local ok, reason = refreshHeritageOnce(player)
	if ok then
		return true, nil
	end
	local why = reason or "Invalid"
	heritageFailed(player, why, 1)
	if why ~= "NoLift" and why ~= "Maintenance" and why ~= "NotOwner" then
		task.delay(RETRY_HERITAGE_SECONDS, function()
			if player.Parent == nil then
				return
			end
			local again, againWhy = refreshHeritageOnce(player)
			if not again then
				heritageFailed(player, againWhy or "Invalid", 2)
			end
		end)
	end
	return false, why
end

-- Décor (boucle du début, Services/RepairLiftService) : le téléski restauré TEL QU'IL SERA posé sur cette ligne (studs,
-- plan local), non parenté. Ni fiche, ni sauvegarde, ni attribut LiftId : aucun système ne le prend pour un téléski.
function LiftService.BuildDecor(index: number, bottom: Vector2, top: Vector2): Model?
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil
	end
	local _, _, metrics = LiftRules.Evaluate({
		zones = ValleyService.GetZones(index, "Lift"),
		liftCount = 0,
		slopes = {},
		heightAt = heightFn(index),
	}, bottom, top, false)
	if metrics == nil then
		return nil
	end
	return buildModel(index, origin, { bottom = metrics.bottom, top = metrics.top, kind = "TBar" }, metrics, true, nil)
end

-- Modèle d'une remontée de SA station (nil si absent ou vallée non reconstruite).
function LiftService.GetModel(player: Player, id: number): Model?
	local state = built[player]
	return if state then state.models[id] else nil
end

function LiftService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : retire TOUS
-- les téléskis SANS remboursement (solde remis à neuf par EconomyService), détruit leurs modèles, lève une
-- éventuelle quarantaine, puis publie la liste vide à StationService (station fermée). Synchrone.
function LiftService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not PlayerDataService.CanResetProfile() then
		return false
	end
	table.clear(profile.Data.station.lifts)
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
	LiftService.LiftsChanged:Fire(player)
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
		-- Lot 2 : plafonds de reconstruction (alpha, quel que soit Config/Features), par genre puis au total.
		local keptTBars, keptChairs = DomainRules.CountKinds(keptRecords)
		local keptOfKind = if record.kind == "Chair" then keptChairs else keptTBars
		local ok, reason, metrics = LiftRules.Evaluate({
			zones = zones,
			liftCount = #keptRecords,
			kind = record.kind,
			maxLifts = DomainRules.RebuildMaxLifts,
			unlockRefusal = if keptOfKind >= DomainRules.RebuildMaxOfKind(record.kind)
				then "Cap" :: ActionError
				else nil,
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
		state.quarantine = why or "quarantine"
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
	-- Objectif UpgradeLift si un téléski valide est déjà niv. 2 (aucune seconde prime). Correctif QA E5-01 : seulement
	-- si son prix payé couvre le prix complet actuel des niveaux 1 et 2 (un niveau 2 injecté dans une sauvegarde
	-- corrompue ne donne pas la prime). Limite : après une HAUSSE du prix du téléski, un ancien niv. 2 ne valide plus
	-- l'objectif à la reconstruction (il l'a normalement déjà validé au moment de l'amélioration).
	local upgradedPrice = EconomyRules.FullPrice("TBar", 2) or math.huge
	for _, record in keptRecords do
		if
			record.kind == "TBar"
			and record.level >= 2
			and record.paid >= upgradedPrice
			and not ObjectiveService.IsCompleted(player, "UpgradeLift")
		then
			ObjectiveService.Complete(player, "UpgradeLift")
		end
	end
	-- E4-01 : barrière de reconstruction (correctif de l'ancien Refresh, qui lisait des pistes pas encore
	-- revalidées quand LiftService passait avant SlopeService).
	publishValid(player, state)
	LiftService.LiftsChanged:Fire(player)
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

-- Lot 2 : 5e argument optionnel = genre de remontée (absent : téléski), rien au-delà.
local function validatePlace(bx: unknown, bz: unknown, tx: unknown, tz: unknown, kind: unknown, ...: unknown): boolean
	local limit = Limits.CoordinateLimit
	return Guard.NumberInRange(bx, -limit, limit)
		and Guard.NumberInRange(bz, -limit, limit)
		and Guard.NumberInRange(tx, -limit, limit)
		and Guard.NumberInRange(tz, -limit, limit)
		and (kind == nil or Guard.OneOf(kind, Station.LiftKinds))
		and select("#", ...) == 0
end

-- SEC-04 (audit anti-triche du 2026-12-11) : LiftRemove passe par BuildRequests.Id (nombre EXACT d'arguments).

-- B6 : gares de la ligne prédéfinie du genre (plan local, studs), calculées par le SERVEUR ; nil + refus sinon.
local function lineFor(player: Player, kind: unknown): (Vector2?, Vector2?, ActionError?)
	local profile = PlayerDataService.GetProfile(player)
	local index = ValleyService.GetValleyIndex(player)
	if profile == nil or index == nil then
		return nil, nil, "NotLoaded"
	end
	if kind == "Chair" then
		return ChairLine.Bottom(), ChairLine.Top(), nil
	end
	local data = profile.Data
	local slope = data.station.slopes[1]
	if slope == nil then
		return nil, nil, "NoSlope"
	end
	-- Nouveau début (lot 1) : ligne FIXE du téléski (Config/NewStart) ; drapeau éteint : LiftRules.Suggest.
	local fixedBottom, fixedTop = NewStartLayout.LiftLine()
	if fixedBottom and fixedTop then
		return fixedBottom * World.StudsPerMeter, fixedTop * World.StudsPerMeter, nil
	end
	local bottom, top = LiftRules.Suggest({
		zones = ValleyService.GetZones(index, "Lift"),
		liftCount = #data.station.lifts,
		slopes = data.station.slopes,
		heightAt = ValleyTemplate.HeightFn(World.StudsPerMeter),
		balance = nil,
		allowSwap = true,
		checkReach = false,
	}, slope.points[1], slope.points[#slope.points])
	if bottom == nil or top == nil then
		return nil, nil, "NotLinked"
	end
	return bottom, top, nil
end

-- B6 / point 6.8 : pose sur la ligne UNIQUE du genre (télésiège : EmileChair ; téléski : EmileTBar conseillée),
-- jamais ailleurs ; "Phase" pendant le Réveil. Chemin de la Remote LiftPlace et de BuildKind("Chair") (StationModelService).
function LiftService.PlaceOnLine(
	player: Player,
	kind: unknown
): (boolean, ActionError?, LiftRecord?, number?, LiftMetrics?)
	if inAwakening(player) then
		return false, "Phase", nil, nil, nil
	end
	local bottom, top, lineRefusal = lineFor(player, kind)
	if bottom == nil or top == nil then
		return false, lineRefusal or "Invalid", nil, nil, nil
	end
	return placeLift(player, bottom.X, bottom.Y, top.X, top.Y, kind, nil, true)
end

local function onLiftPlace(player: Player, _bx: unknown, _bz: unknown, _tx: unknown, _tz: unknown, kind: unknown)
	local ok, refusal, record, cost, metrics = LiftService.PlaceOnLine(player, kind)
	if refusal == "Phase" then
		sendResult(player, { action = "LiftPlace", ok = false, error = refusal })
		return
	end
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
	if inAwakening(player) then
		sendResult(player, { action = "LiftRemove", ok = false, error = "Phase" })
		return
	end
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
	heritagePreview[player] = nil
end

-- QA R1 (DEC-172) : posé par UpgradeService.Start (prix de reconstruction du moment, nil drapeau éteint).
function LiftService.SetRefundCap(cap: (Player, any) -> number?)
	refundCap = cap
end

function LiftService.Init() end

function LiftService.Start()
	Net.OnServerEvent(Network.Names.LiftPlace, validatePlace, onLiftPlace)
	Net.OnServerEvent(Network.Names.LiftRemove, BuildRequests.Id, onLiftRemove)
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
