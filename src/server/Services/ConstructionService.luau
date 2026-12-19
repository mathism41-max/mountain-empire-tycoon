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
--   2D, portée depuis le personnage (E3-06, Limits.MaxBuildReach), puis StationLedger.InsertThenPay :
--   enregistrement (position arrondie au demi-stud = ce que la sauvegarde garde) AVANT EconomyService.TryDebit,
--   retiré si le débit est refusé (E3-02 : un appel réentrant pendant le débit voit l'objet : plafond et
--   chevauchement respectés) ; modèle, MarkDirty ; objectif BuildRental / BuildCafe (une seule prime).
-- - Démolition : remboursement de 100 % du prix payé (améliorations comprises), 0 € pour un objet offert,
--   prix payé borné au catalogue (E3-04, ConstructionRules.RefundFor) ; StationLedger.RemoveThenRefund : objet
--   RETIRÉ d'abord, remboursement ensuite (raison "Refund"), remis en place si le crédit est refusé (E3-01 : un
--   appel réentrant pendant le crédit ne trouve plus l'objet, un seul remboursement).
-- - Reconstruction (vallée occupée après le chargement) : prix payés bornés (E3-04, anomalie "paidClamped"),
--   revalidation de chaque objet sauvegardé (ConstructionRules.Revalidate + terrain) ; un objet invalide (hors
--   zone, chevauchement, plafond) est retiré, remboursé de son prix payé et journalisé. Quarantaine (E3-03,
--   ConstructionRules.ShouldQuarantine) : carte en erreur, aucune zone, terrain manquant ou démolition en masse
--   -> rien n'est retiré, remboursé ni écrit ; anomalie "rebuildQuarantine".
-- - Seul service qui modifie profile.Data.station.buildings. station.nextId est partagé avec SlopeService et
--   LiftService (même séquence StationLedger, dans un pas synchrone).
-- - Jalon 5 :
--   * Amélioration (Remote BuildUpgrade(id), Upgrade / UpgradeAny) de la location et du café au niv. 2 (le
--     téléski est délégué à LiftService.Upgrade) : prix Config Level2Cost (EconomyRules.UpgradeCost), refus Cap
--     au niveau maximal ou pour une décoration, StationLedger.UpgradeThenPay (niveau et prix payé cumulé AVANT
--     le débit "Upgrade") ; le remboursement reste borné par EconomyRules.MaxPaid du niveau (E3-04).
--   * Décorations offertes (palier de réputation, VisitorService -> GrantGift) : champ profile.Data.giftsPending
--     (seul propriétaire : ce service). Tant qu'il est > 0, la prochaine décoration posée est GRATUITE, marquée
--     gifted (remboursement 0 €), et consomme un cadeau dans le même pas (InsertThenPay : objet inscrit avant).
--   * Correctif QA E3-03 b : pendant une quarantaine de reconstruction, Place, Remove et Upgrade sont refusés
--     ("Maintenance") : rien n'est modifié ni écrit pendant la session.
-- - Critère 19c (risques QA R1 à R3, 2026-12-06), décidés ici par les règles pures (ConstructionRules) :
--   * R1 : pose refusée "SpawnArea" si l'emprise touche le disque World.SpawnClearRadius autour du Spawn ; à
--     chaque apparition, résolveur ValleyService.SetSpawnResolver -> ConstructionRules.FindSpawnPoint : si un
--     bâtiment sauvegardé AVANT cette règle recouvre le Spawn, l'avatar apparaît au point libre le plus proche
--     (le bâtiment est gardé, jamais supprimé ni remboursé d'office).
--   * R2 : pose refusée "OnAvatar" si l'emprise passe à moins de World.AvatarClearance d'un personnage (le sien
--     ou celui d'un visiteur : ValleyService.GetAvatarsLocal). Refus plutôt que déplacement de l'avatar : aucune
--     téléportation (qui pourrait elle-même tomber dans un objet ou hors du terrain), règle pure et testable.
--   * R3 : sol mesuré sous le centre et les 4 coins (ConstructionRules.MeasureFooting) ; pose refusée
--     "OutOfZone" sans terrain, "TooSteep" au-delà de World.MaxFootingDrop. Modèle : base au sol du centre et
--     fondation de pierre jusqu'au coin le plus bas (location, café), ou base au point le plus bas (décorations).
-- - Phase 3, tranche A (GDD v1.3 §10.5, §10.6 ; DEC-027 point 3) :
--   * Décorations du kit (catégorie Decor) : mêmes règles que sapin, banc et lampadaire (prix, cadeaux, plafond).
--     Modèle : copie de ReplicatedStorage.MET_Assets (BuildingModels, repli greybox).
--   * Repère offert (catégorie Landmark : WelcomeArch). Droit de pose = profile.Data.landmarkGifts[genre] (seul
--     propriétaire : ce service), accordé quand un objectif à récompense objet (spec.gift) est réussi
--     (ObjectiveService.ObjectiveCompleted) et RÉPARÉ à la reconstruction à partir des objectifs réussis. Sans le
--     droit : refus "Locked". Avec : pose gratuite (aucun débit, aucun cadeau consommé), marquée gifted,
--     remboursement 0 € (EconomyRules.MaxPaid = 0), maxCount 1 par vallée ; le droit reste acquis (démolir puis
--     reposer reste gratuit).
--   * Chaque pose ou démolition émet BuildingsChanged : BeautyService recalcule la beauté (jamais le client).
-- - Phase 3, tranche B (GDD v1.3 §10.2, §10.4 ; critères §10.8 n° 2, 10, 13, 15) :
--   * Garage de la dameuse ("Groomer", catégorie Service) : 120 € (Economy.Groomer.Cost, dameuse comprise), 1 par
--     vallée, refus "Locked" sous Economy.Groomer.UnlockStars étoiles (profile.Data.stars, jamais le client),
--     remboursé à 100 % du prix payé (EconomyRules : plafond RefundCeilings.Groomer). La conduite est à
--     GroomerService (qui écoute BuildingsChanged : démolir le garage termine le passage en cours).
--   * Orientation au degré : BuildPlace accepte fineRot (0..14, CustomizeRules.IsFineRot, refus "Invalid" sinon) ;
--     emprises, règles et modèle tournés de rot x 15 + fineRot degrés ; fineRot sauvegardé (schéma v6).
--   * Couleurs (Remote BuildPaint, Paint / PaintAny) : GRATUIT, 3 indices de palette (CustomizeRules.IsValidColors :
--     hors palette = refus, déjà au validateur Net), seulement pour un genre recolorable (CustomizeRules.CanRecolor),
--     sinon "Invalid" ; téléski délégué à LiftService.SetColors. Écrit record.colors, applique les couleurs au
--     modèle (BuildingModels.ApplyColors), MarkDirty, BuildingsChanged (la « touche personnelle » de +10 est calculée
--     par BeautyService à partir des couleurs sauvegardées, une fois par lieu).
-- - Vestiges d'Émile (GDD v1.4 §11.1, DEC-030, DEC-031 ; état possédé par HeritageService) :
--   * Crochets remis UNE fois par HeritageService (SetHeritageHooks, dans son Init) : `blocking` refuse ("Overlap")
--     une pose qui toucherait un vestige non dégageable (garde-fou : ils sont hors des zones) ; `placed` est appelé
--     dans le même pas synchrone qu'une pose acceptée, AVANT MarkDirty et BuildingsChanged : il dégage les vestiges
--     dégageables recouverts (0 €) et renvoie leur liste (ActionResult.cleared) ; pour une réparation, il inscrit
--     l'objet de remplacement (`replaces`).
--   * PlaceHeritage : réparation de la vieille buvette = pose NORMALE d'un café niv. 1 à la place fixe du vestige
--     (tous les contrôles : zone, plafond, fonds, portée, avatars), au prix Config/Economy.Heritage (payé, donc
--     remboursé à la démolition : la buvette revient alors en ruine). Objectif BuildCafe comme une pose.
-- - Construction encadrée (B6, DEC-048 à DEC-051 ; docs/design/CONSTRUCTION_ENCADREE.md §5) :
--   * Bâtiments (placement "Spot") : Remote BuildAtSpot(kind, spotId) -> PlaceAtSpot ; le client n'envoie NI
--     position, NI rotation, NI prix. SpotRules.CheckBuild décide (Phase, SpotInvalid, Locked, Cap, SpotTaken,
--     Funds) ; x, z, rot tirés du gabarit (Config/ValleyTemplate.Emplacements), StationLedger.InsertThenPay. Zone,
--     chevauchement, sol, Spawn et portée ne sont plus contrôlés pour un bâtiment : garantis par le gabarit (tests
--     Spots.spec et tools/validation/economy_construction_spots_check.py). Avatars dans l'emplacement : déplacés au
--     point de sortie (plus de refus OnAvatar pour un bâtiment : personne ne bloque un emplacement, D1).
--   * Déplacer (Remote BuildMove(id, spotId) -> Move) : GRATUIT (aucun mouvement d'argent ; niveau, prix payé,
--     cadeau et couleurs gardés), SpotRules.CheckMove, 1 s d'attente par objet ("Busy"), modèle remonté ; "Busy"
--     aussi pour le garage pendant un damage (S6-03 : contrôle remis par GroomerService, SetMoveBusyCheck).
--   * BuildPlace (Place) : réservé aux décors (placement "Decor", sinon "SpotInvalid"), cran multiple de 3 (45°,
--     CustomizeRules.IsDecorRot) et fineRot absent ou 0 (sinon "Invalid"), refus "OnSpot" / "OnAlley"
--     (SpotRules.DecorProblem) avant les contrôles habituels.
--   * Boutons du Réveil (PadService) : PlaceAtSpotForPad (location sur Rental_A, garage sur Groomer_A).
--   * Chargement : SpotRules.Reconcile AVANT la revalidation (bâtiments rattachés à un emplacement, café ramené à
--     la buvette, décors sur un emplacement ou une allée remboursés : anomalies "spotMigrationRefund",
--     "decorMigrationRefund", décor offert -> cadeau rendu). Rien n'est retiré si la carte est en erreur.
--     S6-04 : Reconcile calculé sur une COPIE, appliqué seulement si la quarantaine n'est pas décidée (E3-03 :
--     quarantaine = rien retiré, remboursé ni déplacé) ; un objet dont le crédit est refusé (solde au plafond) ou
--     dont le cadeau ne peut être rendu est GARDÉ dans la sauvegarde, sans modèle (anomalie "loadRefundRefused"),
--     pour Reconcile comme pour Revalidate (StationLedger.RefundRemoved).
--
-- API publique (serveur seulement) :
--   ConstructionService.BuildingsChanged : Signal<(Player)>
--   ConstructionService.Place(player, kind, x, z, rot, fineRot?): (boolean, ActionError?, BuildingRecord?, number?)
--       4e valeur : prix en centimes (débité si accepté ; prix refusé sinon, si le genre est connu)
--   ConstructionService.Paint(player, id, c1, c2, c3): (boolean, ActionError?, string? kind, { number }? colors)
--   ConstructionService.PaintAny(player, id, c1, c2, c3): idem, bâtiment de SA station sinon téléski (LiftService)
--   ConstructionService.GetModel(player, id): Model?                 -- modèle d'un de ses bâtiments (GroomerService)
--   ConstructionService.PlaceLegacyForDebug(player, kind, x, z, rot)  -- Studio : sans SpawnArea ni OnAvatar (QA C7/C8)
--   ConstructionService.PlaceHeritage(player, vestigeId, kind, x, z, rot, fineRot, price)  -- HeritageService seulement
--       mêmes retours que Place, plus la liste des vestiges dégagés à la même pression
--   ConstructionService.SetHeritageHooks(hooks)                       -- une seule fois (HeritageService.Init)
--   ConstructionService.SetMoveBusyCheck(check)                       -- une seule fois (GroomerService.Init, S6-03)
--   ConstructionService.Remove(player, id): (boolean, ActionError?, number?, BuildingRecord?)
--       3e valeur : remboursement en centimes
--   ConstructionService.DetachDecor(player, id): (boolean, ActionError?, BuildingRecord?)   -- TreehouseService seulement
--       coffre de la cabane (V1-3 bis) : décoration RETIRÉE sans remboursement (objet et modèle ; le prix payé part dans le
--       coffre avec l'enregistrement renvoyé) ; refus "Invalid" si ce n'est pas une décoration de SA station
--   ConstructionService.PlaceStoredDecor(player, stored, x, z, rot, fineRot): (boolean, ActionError?, BuildingRecord?)
--       TreehouseService seulement : repose GRATUITE d'une décoration rangée (aucun débit ni cadeau consommé, prix payé,
--       cadeau et couleurs d'origine gardés) ; mêmes contrôles de pose qu'une décoration (zone, emplacement, allée,
--       chevauchement, plafond, avatars, sol) ; le client ne fournit jamais de prix
--   ConstructionService.GetBuildings(player): { BuildingRecord }?   -- copie
--   ConstructionService.Upgrade(player, id): (boolean, ActionError?, number? cost, BuildingRecord?)
--   ConstructionService.UpgradeAny(player, id): (boolean, ActionError?, number? cost, string? kind, number? level)
--       bâtiment de SA station, sinon téléski (LiftService.Upgrade) ; chemin de la Remote BuildUpgrade et de MET_Debug
--   ConstructionService.GrantGift(player): boolean                  -- une décoration offerte de plus (VisitorService)
--   ConstructionService.GetGiftsPending(player): number?
--   ConstructionService.GrantLandmark(player, kind): boolean        -- droit de pose d'un repère (objectif à récompense objet)
--   ConstructionService.HasLandmarkGift(player, kind): boolean
--   ConstructionService.IsInMaintenance(player): boolean            -- quarantaine de reconstruction (E3-03)
--   ConstructionService.ResetProfileForDebug(player): boolean       -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   ConstructionService.PlaceAtSpot(player, kind, spotId): (boolean, ActionError?, BuildingRecord?, number?)
--   ConstructionService.PlaceAtSpotForPad(player, kind, spotId, price)   -- PadService seulement (bouton du Réveil)
--   ConstructionService.Move(player, id, spotId): (boolean, ActionError?, BuildingRecord?)   -- gratuit
--   ConstructionService.IsReady(player): boolean   -- station reconstruite dans sa vallée (DEC-098)
--   ConstructionService.ApplySpots(player, { [id]: spotId }): (boolean, ActionError?, number)   -- modèles (DEC-098), atomique
--   ConstructionService.RefreshLook(player, id): (boolean, ActionError?)  -- DEC-056 : modèle refait à sa version (LookService)
--   ConstructionService.IsLookBusy(player, id): boolean                  -- DEC-056 : objet occupé (garage pendant un damage)
--   ConstructionService.GetAnomalies(): { [string]: number }
--       "rebuildRemoved", "rebuildQuarantine", "paidClamped", "modelMissing", "spotAttached", "spotMigrationRefund",
--       "decorMigrationRefund", "loadRefundRefused"
-- Remotes : BuildPlace, BuildRemove (Net : débit 5 / 2 par s), BuildUpgrade (3 / 0,5 par s), BuildPaint (6 / 2 par
-- s, tranche B), BuildAtSpot (3 / 1 par s), BuildMove (2 / 1 par s) ; validation Guard / SpotRules -> ActionResult.
-- Attributs Player GiftsPending, LandmarkGifts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local PadRules = require(Shared.Utilities.PadRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildRequests = require(Shared.Utilities.BuildRequests)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local Economy = require(Shared.Config.Economy)
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Footings = require(Shared.Utilities.Footings)
local LookRules = require(Shared.Utilities.LookRules)
local Format = require(Shared.Utilities.Format)
local Guard = require(Shared.Utilities.Guard)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local SpotRules = require(Shared.Utilities.SpotRules)
local Spots = require(Shared.Types.Spots)
local Station = require(Shared.Types.Station)
local StationLedger = require(Shared.Utilities.StationLedger)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local World = require(Shared.Config.World)

local EconomyService = require(script.Parent.EconomyService)
local LiftService = require(script.Parent.LiftService)
local MovementService = require(script.Parent.MovementService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

-- Station construite d'un joueur : vallée, modèles par identifiant, raison de la quarantaine (E3-03) ou nil.
type BuiltState = { valley: number, models: { [number]: Model }, quarantine: string? }

local BATTR = ClientContract.BuildingAttributes
local PATTR = ClientContract.PlayerAttributes
-- Cadeaux en attente au plus (une décoration par palier et par cadeau ; bornée aussi par le format).
local MAX_GIFTS = math.min(Limits.SchemaMaxGifts, #Economy.Reputation.Stars * Economy.Reputation.GiftsPerStar)

local ConstructionService = {}

ConstructionService.BuildingsChanged = Signal.new() :: Signal.Signal<Player>

local built: { [Player]: BuiltState } = {}

-- Vestiges d'Émile : crochets remis par HeritageService (une seule fois).
export type HeritageHooks = {
	-- Vestige non dégageable que la pose toucherait (nil : aucun). Lecture seule.
	blocking: (player: Player, kind: string, x: number, z: number, turn: number) -> string?,
	-- Pose acceptée (objet inscrit, payé) : dégage les vestiges recouverts, inscrit `replaces` réparé par `record`.
	placed: (player: Player, record: BuildingRecord, replaces: string?) -> { string },
}
local heritageHooks: HeritageHooks? = nil
-- S6-03 : objet « occupé » qu'on ne déplace pas (garage pendant un damage) ; remis par GroomerService.Init.
local moveBusy: ((player: Player, record: BuildingRecord) -> boolean)? = nil
local anomalies: { [string]: number } = {}

local function countAnomaly(kind: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
end

-- ===== Modèles =====

-- Hauteur du terrain (rayon vertical de ValleyService) sous un point local de la vallée, nil sans terrain.
local function heightFn(index: number): ConstructionRules.HeightFn
	return function(p: Vector2): number?
		local ground = ValleyService.ToWorld(index, p)
		return if ground then ground.Y else nil
	end
end

-- DEC-056 : version du modèle d'un objet (ligne « Look » du champ `upgrades`, LookRules) ; nil : genre sans versions.
local function lookVersion(player: Player, record: BuildingRecord): number?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	return LookRules.BuildingVersion(profile.Data.upgrades, record.kind, record.id)
end

-- 2026-12-19 : planche vierge de la buvette de la place (fiche import-guichet-buvette-2026-12-19).
local SPOT_BOARDS = {
	{ part = "MET_Place_Buvette_A_Sign_WoodLight", text = "Buvette", facing = Vector3.new(0, 0, -1) },
}

-- `bought` : vient d'être acheté ou amélioré ; les clients le font sortir de la neige (BATTR.AppearAt).
local function spawnModel(player: Player, index: number, record: BuildingRecord, bought: boolean?): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	local p = Vector2.new(record.x, record.z)
	local ground = ValleyService.ToWorld(index, p)
	if folder == nil or origin == nil or ground == nil then
		return nil
	end
	local version = lookVersion(player, record)
	-- Nouveau début, lot 4 : buvette de la place (emplacement Shop_N, genre MulledWineStand) : modèle de l'Art
	-- MET_Place_Buvette_A (NewStartLayout.SpotModel ; enseigne « Buvette » écrite par le jeu) ; absent ou drapeau éteint : modèle du genre.
	local spotAsset = NewStartLayout.SpotModel(record.spot, record.kind)
	local model = if spotAsset then BuildingModels.CreateFromAsset(record.kind, { spotAsset }, SPOT_BOARDS) else nil
	model = model or BuildingModels.Create(record.kind, record.level, version)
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
	model:SetAttribute(BATTR.Level, record.level)
	-- Pastilles achetées : relues dans `upgrades` à chaque création (chargement, niveau, version d'apparence).
	local profile = PlayerDataService.GetProfile(player)
	model:SetAttribute(
		BATTR.Steps,
		UpgradeRules.StepsFor(if profile then profile.Data.upgrades else nil, record.kind, record.id)
	)
	model:SetAttribute(BATTR.Colors, CustomizeRules.ColorsText(record.colors))
	model:SetAttribute(BATTR.FineRot, record.fineRot or 0)
	model:SetAttribute(BATTR.Spot, record.spot)
	model:SetAttribute(BATTR.LookVersion, version)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- R3 : sol sous le centre et les 4 coins. Bâtiment : base au centre (enfoncée de World.FootingSink) et
	-- fondation jusqu'au coin le plus bas ; décoration : base au point le plus bas. Sans mesure complète (coin
	-- hors terrain, improbable après la revalidation) : base au centre, comme avant.
	-- Tranche B : orientation au degré (rot x 15 + fineRot).
	local turn = CustomizeRules.TurnOf(record)
	local footing = ConstructionRules.MeasureFooting(record.kind, p, turn, heightFn(index))
	local baseY = if footing then footing.baseY else ground.Y - World.FootingSink
	model:PivotTo(BuildGeometry.ObjectCFrame(origin, p, turn, baseY))
	if footing and footing.foundationDepth > 0 then
		BuildingModels.AddFoundation(model, record.kind, footing.foundationDepth)
	end
	-- Retour PS5 du 2026-12-08 : fondation mesurée sur le modèle réel (terrasse, perron), colonnes de pierre jusqu'au
	-- terrain là où le bas du modèle est dans le vide (rien sur terrain plat ; ni décors ni repères).
	local spec = Buildings.Specs[record.kind]
	if spec ~= nil and spec.category == "Service" then
		Footings.TryApply(model)
	end
	BuildingModels.AddLevelBadge(model, record.level)
	BuildingModels.ApplyColors(model, record.colors)
	if bought then
		model:SetAttribute(BATTR.AppearAt, Workspace:GetServerTimeNow())
	end
	model.Parent = folder
	return model
end

-- 2026-12-07 : modèle propre au nouveau niveau (location niv. 2, Config/Buildings `levelAssets`) : nouveau modèle
-- monté, attributs et tags posés par d'autres services (HeritageId…) recopiés, puis l'ancien détruit. Échec : on
-- garde l'ancien (niveau et badge mis à jour par l'appelant).
local function replaceModel(player: Player, index: number, record: BuildingRecord, old: Model, bought: boolean?): Model
	local fresh = spawnModel(player, index, record, bought)
	if fresh == nil then
		return old
	end
	for name, value in old:GetAttributes() do
		if fresh:GetAttribute(name) == nil and name ~= BATTR.AppearAt then
			fresh:SetAttribute(name, value)
		end
	end
	for _, tag in old:GetTags() do
		fresh:AddTag(tag)
	end
	old:Destroy()
	return fresh
end

-- Terrain présent sous le centre et les quatre coins de l'emprise (sinon : hors zone). `rot` : cran fractionnaire.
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

-- Décoration du coffre de la cabane qu'on repose (Types/Alpha.StoredDecor).
type StoredDecor = { kind: string, paid: number, gifted: boolean, colors: { number } }

-- Options d'une pose particulière (nil : pose normale).
type PlaceOptions = {
	legacyClearance: boolean?, -- MET_Debug "PlaceLegacy" : sans SpawnArea ni OnAvatar
	price: number?, -- réparation d'un vestige : prix (centimes) de Config/Economy.Heritage au lieu du catalogue
	replaces: string?, -- réparation : vestige remplacé par l'objet posé
	pad: boolean?, -- refonte B2 : pose d'un bouton au sol (prix du bouton, débit "Pad", sans portée ni étoiles)
	stored: StoredDecor?, -- V1-3 bis : repose gratuite d'une décoration du coffre (prix payé, cadeau, couleurs gardés)
}

-- Pose. `legacyClearance` (MET_Debug "PlaceLegacy", Studio seulement) : SANS les contrôles SpawnArea et
-- OnAvatar, pour reproduire une station sauvegardée avant le critère 19c (tests QA C7 / C8).
-- 5e valeur : vestiges d'Émile dégagés à la même pression (liste vide si aucun).
local function place(
	player: Player,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown,
	options: PlaceOptions?
): (boolean, ActionError?, BuildingRecord?, number?, { string }?)
	local legacyClearance = options ~= nil and options.legacyClearance == true
	local fromPad = options ~= nil and options.pad == true
	local priceOverride = if options then options.price else nil
	local replaces = if options then options.replaces else nil
	local restored = if options then options.stored else nil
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
	if not ConstructionRules.IsValidIntent(kind, x, z, rot) or not CustomizeRules.IsFineRot(fineRot) then
		return false, "Invalid", nil, nil
	end
	local spec = Buildings.Specs[kind :: string]
	if restored ~= nil and spec.category ~= "Decor" then
		return false, "Invalid", nil, nil -- le coffre ne garde que des décorations
	end
	local r = rot :: number
	local fine: number = if typeof(fineRot) == "number" then fineRot else 0
	local p = BuildGeometry.SnapPoint(Vector2.new(x :: number, z :: number))
	-- B6 : la pose libre (Remote BuildPlace, options nil) est réservée aux décors, au pas de 45°, hors des
	-- emplacements et des allées. Bâtiments : BuildAtSpot. (Réparation, MET_Debug "PlaceLegacy" : inchangés.)
	if options == nil or restored ~= nil then
		if spec.placement ~= "Decor" then
			return false, "SpotInvalid", nil, spec.cost
		end
		if not CustomizeRules.IsDecorRot(r) or fine ~= 0 then
			return false, "Invalid", nil, spec.cost
		end
		local decorProblem = SpotRules.DecorProblem(spec.kind, p.X, p.Y, r)
		if decorProblem ~= nil then
			return false, decorProblem, nil, spec.cost
		end
	end
	local data = profile.Data
	local station = data.station
	-- Phase 3 : repère offert (Landmark) -> seulement avec le droit acquis (objectif réussi), toujours gratuit.
	local landmark = spec.category == "Landmark"
	if landmark and data.landmarkGifts[spec.kind] == nil then
		return false, "Locked", nil, 0
	end
	-- Jalon 5 : décoration offerte en attente -> pose gratuite (fonds non vérifiés), marquée gifted.
	local useGift = priceOverride == nil and restored == nil and spec.category == "Decor" and data.giftsPending > 0
	-- DEC-172 / DEC-173 (lot 3) : prix catalogue de l'échelle (« BUILD:<genre> ») drapeau allumé ; éteint : fiche.
	local price = if priceOverride ~= nil
		then priceOverride
		elseif useGift or landmark or restored ~= nil then 0
		else MultPrices.PriceOr(MultPrices.BuildKey(spec.kind), spec.cost)
	-- Test PS5 du 14/12 (option A cachée) : bâtiment de l'échelle (« BUILD:<genre> ») d'un palier fermé : refusé (hors
	-- bouton au sol, cadeau, repère et réparation, qui ont leur propre prix).
	if
		priceOverride == nil
		and not useGift
		and not landmark
		and restored == nil
		and not MultRules.Sellable(data, MultPrices.BuildKey(spec.kind))
	then
		return false, "Locked", nil, nil
	end
	-- Réparation d'un vestige : fonds contrôlés au prix de la réparation (CheckPlacement lit le prix du catalogue).
	if priceOverride ~= nil and data.cents < priceOverride then
		return false, "Funds", nil, priceOverride
	end
	local ok, refusal = ConstructionRules.CheckPlacement({
		zones = ValleyService.GetZones(index, "Building"),
		buildings = station.buildings :: { any },
		stationOpen = StationService.IsOpen(player),
		fromPad = fromPad, -- bouton au sol : station fermée permise (café du nouveau début, avant le téléski)
		-- tranche B : garage de la dameuse débloqué à Economy.Groomer.UnlockStars (bouton au sol : ordre du Réveil)
		stars = if fromPad then math.huge else data.stars,
		balance = if useGift or landmark or priceOverride ~= nil or restored ~= nil then nil else data.cents,
		checkReach = not fromPad, -- bouton au sol : le joueur est sur la plaque, l'objet à son emplacement fixe
		reachFrom = ValleyService.GetCharacterLocal(player),
		-- Critère 19c : zone d'apparition (R1), avatars présents (R2), sol sous le centre et les 4 coins (R3).
		spawnPoint = if legacyClearance then nil else ValleyService.GetSpawnLocal(index),
		avatars = if legacyClearance then nil else ValleyService.GetAvatarsLocal(index),
		heightAt = heightFn(index),
	}, spec.kind, p.X, p.Y, r, fine)
	if not ok then
		return false, refusal, nil, price
	end
	-- Vestige d'Émile non dégageable sous l'emprise (garde-fou : hors des zones en jeu normal).
	local hooks = heritageHooks
	if hooks and hooks.blocking(player, spec.kind, p.X, p.Y, CustomizeRules.Turn(r, fine)) ~= nil then
		return false, "Overlap", nil, price
	end
	-- E3-02 : enregistré AVANT le débit (ou la consommation du cadeau), retiré si refusé (StationLedger).
	local placed, record, failure = StationLedger.InsertThenPay(station, station.buildings, function(id: number)
		local newRecord: BuildingRecord = {
			id = id,
			kind = spec.kind,
			x = p.X,
			z = p.Y,
			rot = r,
			level = 1,
			paid = if restored then restored.paid else price,
			gifted = useGift or landmark or (restored ~= nil and restored.gifted),
			colors = if restored then table.clone(restored.colors) else table.create(Limits.ColorSlots, 0),
			fineRot = fine,
		}
		return newRecord
	end, function(): boolean
		if restored ~= nil then
			return true -- repose gratuite depuis le coffre : l'argent a déjà été payé (ni créé, ni détruit)
		end
		if landmark then
			return true -- repère offert : aucun débit (droit permanent, non consommé)
		end
		if useGift then
			-- Cadeau consommé dans le même pas synchrone (aucun signal émis : pas de réentrance possible).
			if data.giftsPending <= 0 then
				return false
			end
			data.giftsPending -= 1
			return true
		end
		if fromPad then
			return EconomyService.TryPay(player, price, "Pad") -- plaque « Offert » : 0, aucun débit
		end
		return EconomyService.TryDebit(player, price, spec.debitReason)
	end)
	if not placed or record == nil then
		return false, failure or "Funds", nil, price
	end
	if useGift then
		player:SetAttribute(PATTR.GiftsPending, data.giftsPending)
	end
	-- Un écouteur réentrant a pu démolir l'objet pendant le débit (remboursé) : pas de modèle dans ce cas.
	local present = table.find(station.buildings, record) ~= nil
	-- Vestiges : dégagés (0 €) ou réparés dans le même pas, avant la sauvegarde et le signal.
	local cleared: { string } = {}
	if present and hooks then
		cleared = hooks.placed(player, record, replaces)
	end
	if present then
		local model = spawnModel(player, index, record, spec.category == "Service")
		if model then
			state.models[record.id] = model
		else
			countAnomaly("modelMissing")
			warn(`[Construction] Modèle non créé pour {record.kind} #{record.id} (joueur {player.UserId})`)
		end
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	if spec.objective then
		ObjectiveService.Complete(player, spec.objective)
	end
	-- Lot G1 : décoration NEUVE (jamais sortie du coffre de la cabane), comptée si elle est encore là 2 min plus tard
	-- (QUETES_V2 QJ06 : la boucle poser / démolir ne compte pas).
	if present and spec.category == "Decor" and restored == nil then
		PlayEvents.DecorPlaced(player, record.id)
	end
	return true, nil, record, price, cleared
end

function ConstructionService.Place(
	player: Player,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown?
): (boolean, ActionError?, BuildingRecord?, number?, { string }?)
	return place(player, kind, x, z, rot, fineRot, nil)
end

-- MET_Debug "PlaceLegacy" (Studio seulement, refusé "Invalid" ailleurs) : pose comme une ancienne version, sans
-- zone d'apparition ni contrôle d'avatar (tout le reste est vérifié, prix débité). Sert à tester R1 au retour.
function ConstructionService.PlaceLegacyForDebug(
	player: Player,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown
): (boolean, ActionError?, BuildingRecord?, number?)
	if not RunService:IsStudio() then
		return false, "Invalid", nil, nil
	end
	local ok, refusal, record, cost = place(player, kind, x, z, rot, nil, { legacyClearance = true })
	return ok, refusal, record, cost
end

-- Coffre de la cabane (V1-3 bis ; TreehouseService, qui a vérifié la cabane, la capacité et la propriété) : retire une
-- décoration de SA station SANS la rembourser (le prix payé voyage avec l'enregistrement renvoyé). Synchrone : objet
-- retiré puis modèle détruit ; sauvegarde demandée ; BuildingsChanged (beauté recalculée).
function ConstructionService.DetachDecor(player: Player, id: unknown): (boolean, ActionError?, BuildingRecord?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) then
		return false, "Invalid", nil
	end
	local buildings = profile.Data.station.buildings
	for position, candidate in buildings do
		if candidate.id == id then
			local spec = Buildings.Specs[candidate.kind]
			if spec == nil or spec.category ~= "Decor" then
				return false, "Invalid", nil
			end
			table.remove(buildings, position)
			local model = state.models[candidate.id]
			state.models[candidate.id] = nil
			if model then
				model:Destroy()
			end
			PlayerDataService.MarkDirty(player)
			ConstructionService.BuildingsChanged:Fire(player)
			return true, nil, candidate
		end
	end
	return false, "Invalid", nil
end

-- Coffre de la cabane : repose gratuite (voir l'en-tête). `stored` : copie de l'entrée du coffre déjà retirée de la liste
-- par l'appelant (remise si le refus est renvoyé).
function ConstructionService.PlaceStoredDecor(
	player: Player,
	stored: StoredDecor,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown
): (boolean, ActionError?, BuildingRecord?)
	local ok, refusal, record = place(player, stored.kind, x, z, rot, fineRot, { stored = stored })
	return ok, refusal, record
end

-- Réparation d'un vestige d'Émile (HeritageService seulement, qui a vérifié le vestige avec HeritageRules) : pose
-- normale de `kind` à la place fixe, au prix `price` (centimes > 0, Config/Economy.Heritage).
function ConstructionService.PlaceHeritage(
	player: Player,
	vestigeId: string,
	kind: string,
	x: number,
	z: number,
	rot: number,
	fineRot: number,
	price: number,
	fromPad: boolean?
): (boolean, ActionError?, BuildingRecord?, number?, { string }?)
	if not EconomyRules.IsValidAmount(price) then
		return false, "Invalid", nil, nil, nil
	end
	-- fromPad (refonte B2) : réparation par un bouton au sol (débit "Pad", sans portée).
	return place(player, kind, x, z, rot, fineRot, { price = price, replaces = vestigeId, pad = fromPad })
end

-- Refonte B2 (PadService seulement, qui a vérifié le bouton avec PadRules) : pose de `kind` à l'emplacement fixe
-- du bouton (Config/ValleyTemplate.Spots, studs locaux), au prix du bouton (débit "Pad"), sans contrôle de portée
-- ni d'étoiles ; tous les autres contrôles d'une pose restent (zone, chevauchement, Spawn, avatars, sol).
function ConstructionService.PlaceForPad(
	player: Player,
	kind: string,
	x: number,
	z: number,
	rot: number,
	price: number
): (boolean, ActionError?, BuildingRecord?, number?)
	if not EconomyRules.IsValidPrice(price) then -- 0 = plaque « Offert »
		return false, "Invalid", nil, nil
	end
	local ok, refusal, record, cost = place(player, kind, x, z, rot, 0, { price = price, pad = true })
	return ok, refusal, record, cost
end

-- ===== Construction encadrée (B6, CONSTRUCTION_ENCADREE §5.2) =====

-- Attente entre deux déplacements du même objet (s), en plus du débit réseau (§5.2).
local MOVE_COOLDOWN = 1
local lastMove: { [Player]: { [number]: number } } = {}

-- Contexte des règles d'emplacement : valeurs du SERVEUR seulement.
local function spotContext(player: Player, data: any, fromPad: boolean, price: number?): SpotRules.BuildContext
	return {
		buildings = data.station.buildings,
		phase = PadRules.EffectivePhase(data.onboarding),
		stationOpen = StationService.IsOpen(player),
		stars = data.stars,
		balance = data.cents,
		fromPad = fromPad,
		price = price,
	}
end

-- §5.2 point 8 : tout avatar (le joueur ou un visiteur) dans l'emplacement agrandi de World.AvatarClearance est
-- déplacé au point de sortie (devant la façade, sur l'allée), tourné vers l'extérieur. Jamais une cause de refus.
local function clearAvatars(index: number, spot: Spots.SpotSpec)
	local origin = ValleyService.GetOriginCFrame(index)
	local exitGround = ValleyService.ToWorld(index, SpotRules.Exit(spot))
	if origin == nil or exitGround == nil then
		return
	end
	local away = SpotRules.Exit(spot) - SpotRules.Center(spot)
	local facing = origin:VectorToWorldSpace(Vector3.new(away.X, 0, away.Y))
	facing = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.new(0, 0, -1)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if character and root and root:IsA("BasePart") then
			local p = BuildGeometry.ToLocal(origin, root.Position)
			if SpotRules.InSpot(spot, p, World.AvatarClearance) then
				local lift = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2 + 0.5
				local at = exitGround + Vector3.new(0, lift, 0)
				character:PivotTo(CFrame.lookAt(at, at + facing))
				MovementService.NoteTeleport(other) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
			end
		end
	end
end

-- Construction sur un emplacement. `padPrice` : bouton du Réveil (prix du bouton, débit "Pad", phase et étoiles
-- non vérifiées). Synchrone. Renvoie (accepté, refus, enregistrement, prix en centimes).
local function placeAtSpot(
	player: Player,
	kind: unknown,
	spotId: unknown,
	padPrice: number?
): (boolean, ActionError?, BuildingRecord?, number?)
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
	local data = profile.Data
	local ok, refusal, price = SpotRules.CheckBuild(spotContext(player, data, padPrice ~= nil, padPrice), kind, spotId)
	local spot = SpotRules.GetSpot(spotId)
	if not ok or spot == nil or price == nil then
		return false, refusal or "Invalid", nil, price
	end
	local spec = Buildings.Specs[kind :: string]
	local cost: number = price
	local center = SpotRules.Center(spot)
	local station = data.station
	-- E3-02 : inscrit AVANT le débit (position et cran tirés du gabarit), retiré si le débit est refusé.
	local placed, record, failure = StationLedger.InsertThenPay(station, station.buildings, function(id: number)
		local newRecord: BuildingRecord = {
			id = id,
			kind = spec.kind,
			x = center.X,
			z = center.Y,
			rot = spot.rot,
			level = 1,
			paid = cost,
			gifted = false,
			colors = table.create(Limits.ColorSlots, 0),
			fineRot = 0,
			spot = spot.id,
		}
		return newRecord
	end, function(): boolean
		if padPrice ~= nil then
			return EconomyService.TryPay(player, cost, "Pad") -- plaque « Offert » : 0, aucun débit
		end
		return EconomyService.TryDebit(player, cost, spec.debitReason)
	end)
	if not placed or record == nil then
		return false, failure or "Funds", nil, cost
	end
	local present = table.find(station.buildings, record) ~= nil
	if present then
		local hooks = heritageHooks
		if hooks then
			hooks.placed(player, record, nil)
		end
		clearAvatars(index, spot)
		local model = spawnModel(player, index, record, true)
		if model then
			state.models[record.id] = model
		else
			countAnomaly("modelMissing")
			warn(`[Construction] Modèle non créé pour {record.kind} #{record.id} (joueur {player.UserId})`)
		end
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	if spec.objective then
		ObjectiveService.Complete(player, spec.objective)
	end
	return true, nil, record, cost
end

function ConstructionService.PlaceAtSpot(
	player: Player,
	kind: unknown,
	spotId: unknown
): (boolean, ActionError?, BuildingRecord?, number?)
	return placeAtSpot(player, kind, spotId, nil)
end

-- Bouton du Réveil (PadService seulement, qui a vérifié le bouton avec PadRules) : `kind` sur l'emplacement
-- `spotId` au prix du bouton (débit "Pad").
function ConstructionService.PlaceAtSpotForPad(
	player: Player,
	kind: string,
	spotId: string,
	price: number
): (boolean, ActionError?, BuildingRecord?, number?)
	if not EconomyRules.IsValidPrice(price) then -- 0 = plaque « Offert »
		return false, "Invalid", nil, nil
	end
	return placeAtSpot(player, kind, spotId, price)
end

-- Pose `record` (déjà vérifié) sur `spot` : enregistrement, avatars écartés, modèle refait (ou recalé). Sans écriture
-- du profil ni signal (l'appelant le fait une fois). Move et ApplySpots.
local function relocate(player: Player, index: number, state: BuiltState, record: BuildingRecord, spot: Spots.SpotSpec)
	local center = SpotRules.Center(spot)
	record.x, record.z, record.rot, record.fineRot, record.spot = center.X, center.Y, spot.rot, 0, spot.id
	clearAvatars(index, spot)
	local old = state.models[record.id]
	if old then
		local fresh = replaceModel(player, index, record, old)
		if fresh == old then
			-- Modèle neuf impossible (terrain absent ?) : l'ancien est recalé sur la nouvelle place.
			local origin = ValleyService.GetOriginCFrame(index)
			local ground = ValleyService.ToWorld(index, center)
			if origin and ground then
				old:PivotTo(BuildGeometry.ObjectCFrame(origin, center, spot.rot, ground.Y - World.FootingSink))
			end
			old:SetAttribute(BATTR.X, record.x)
			old:SetAttribute(BATTR.Z, record.z)
			old:SetAttribute(BATTR.Rot, record.rot)
			old:SetAttribute(BATTR.FineRot, 0)
			old:SetAttribute(BATTR.Spot, record.spot)
		end
		state.models[record.id] = fresh
	else
		local model = spawnModel(player, index, record)
		if model then
			state.models[record.id] = model
		end
	end
end

-- Déplacement GRATUIT d'un bâtiment de SA station vers un emplacement libre de sa famille. Synchrone. Refus :
-- NotLoaded, NotOwner, Maintenance, Invalid, Phase, SpotInvalid, SpotTaken, Busy (moins de 1 s depuis le dernier
-- déplacement de cet objet). Renvoie (accepté, refus, enregistrement).
function ConstructionService.Move(
	player: Player,
	id: unknown,
	spotId: unknown
): (boolean, ActionError?, BuildingRecord?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil
	end
	local data = profile.Data
	local ok, refusal, placed = SpotRules.CheckMove(spotContext(player, data, false, nil), id, spotId)
	local spot = SpotRules.GetSpot(spotId)
	if not ok or placed == nil or spot == nil then
		return false, refusal or "Invalid", placed :: any
	end
	local record = placed :: BuildingRecord
	local moves = lastMove[player]
	if moves == nil then
		moves = {}
		lastMove[player] = moves
	end
	local now = os.clock()
	local last = moves[record.id]
	if last ~= nil and now - last < MOVE_COOLDOWN then
		return false, "Busy", record
	end
	local busy = moveBusy
	if busy and busy(player, record) then
		return false, "Busy", record -- S6-03 : garage pendant un damage (sa dameuse garée est dans l'ancien modèle)
	end
	moves[record.id] = now
	relocate(player, index, state, record, spot)
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	return true, nil, record
end

-- Modèles de station (DEC-098, StationModelService.Adopt) : déplace d'UN COUP plusieurs bâtiments de SA station
-- (`moves` : id -> identifiant d'emplacement). Tout est vérifié AVANT d'écrire (genre accepté par l'emplacement, aucune
-- place prise à la fin par deux objets, ni par un objet qui ne bouge pas, aucun objet occupé : garage pendant un
-- damage) ; échanges de places permis. Gratuit, sans l'attente de 1 s de Move (le modèle a sa propre attente de 20 s).
-- Refus : NotLoaded, NotOwner, Maintenance, Phase, Invalid, SpotInvalid, SpotTaken, Busy. Renvoie (accepté, refus,
-- nombre d'objets déplacés).
function ConstructionService.ApplySpots(player: Player, moves: { [number]: string }): (boolean, ActionError?, number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", 0
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", 0
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", 0
	end
	local data = profile.Data
	if PadRules.EffectivePhase(data.onboarding) ~= "FreeBuild" then
		return false, "Phase", 0
	end
	local byId: { [number]: BuildingRecord } = {}
	for _, record in data.station.buildings do
		byId[record.id] = record
	end
	-- Place finale de chaque objet posé sur un emplacement.
	local final: { [string]: number } = {}
	local plan: { { record: BuildingRecord, spot: Spots.SpotSpec } } = {}
	for id, spotId in moves do
		local record = byId[id]
		local spot = SpotRules.GetSpot(spotId)
		if record == nil then
			return false, "Invalid", 0
		end
		if spot == nil or SpotRules.PlacementOf(record.kind) ~= "Spot" or not SpotRules.Accepts(spot, record.kind) then
			return false, "SpotInvalid", 0
		end
		if record.spot ~= spot.id then
			if moveBusy and moveBusy(player, record) then
				return false, "Busy", 0
			end
			table.insert(plan, { record = record, spot = spot })
		end
		if final[spot.id] ~= nil then
			return false, "SpotTaken", 0
		end
		final[spot.id] = id
	end
	for _, record in data.station.buildings do
		local spotId = record.spot
		if moves[record.id] == nil and spotId ~= nil and final[spotId] ~= nil then
			return false, "SpotTaken", 0 -- un objet qui ne bouge pas occupe une place visée
		end
	end
	table.sort(plan, function(a, b)
		return a.record.id < b.record.id
	end)
	for _, step in plan do
		relocate(player, index, state, step.record, step.spot)
	end
	if #plan > 0 then
		PlayerDataService.MarkDirty(player)
		ConstructionService.BuildingsChanged:Fire(player)
	end
	return true, nil, #plan
end

-- S6-03 : contrôle « objet occupé » de Move (GroomerService.Init, une seule fois).
function ConstructionService.SetMoveBusyCheck(check: (player: Player, record: BuildingRecord) -> boolean)
	assert(moveBusy == nil, "[Construction] SetMoveBusyCheck déjà appelé : réservé à GroomerService")
	moveBusy = check
end

-- Crochets des vestiges d'Émile (HeritageService.Init, une seule fois : un second appel lève une erreur).
function ConstructionService.SetHeritageHooks(hooks: HeritageHooks)
	assert(heritageHooks == nil, "[Construction] SetHeritageHooks déjà appelé : réservé à HeritageService")
	heritageHooks = hooks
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
	if state.quarantine ~= nil then
		return false, "Maintenance", nil, nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) then
		return false, "Invalid", nil, nil
	end
	-- Recherche dans SA station seulement : l'identifiant d'un objet d'un autre joueur n'y est jamais.
	local buildings = profile.Data.station.buildings
	local record: BuildingRecord? = nil
	for _, candidate in buildings do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil then
		return false, "Invalid", nil, nil
	end
	-- E3-01 : retiré AVANT le crédit, remis en place si le crédit est refusé (StationLedger).
	-- QA R1 : jamais plus que le prix de reconstruction du moment (drapeau allumé ; nil sinon).
	local refund = ConstructionRules.RefundFor(record, if refundCap then refundCap(player, record) else nil)
	local removed, failure = StationLedger.RemoveThenRefund(buildings, record, refund, function(amount: number): boolean
		return EconomyService.Credit(player, amount, "Refund")
	end)
	if not removed then
		return false, failure, nil, record
	end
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

-- Jalon 5 : amélioration d'un bâtiment de SA station au niveau suivant (location, café). Synchrone. Refus :
-- NotLoaded, NotOwner, Maintenance, Invalid (identifiant absent de SES bâtiments), Cap (décoration, objet offert
-- ou niveau maximal), Funds. 3e valeur : prix (débité si accepté).
local function upgrade(
	player: Player,
	id: unknown,
	padPrice: number?
): (boolean, ActionError?, number?, BuildingRecord?)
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
	local record: BuildingRecord? = nil
	for _, candidate in profile.Data.station.buildings do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	-- Remarque QA E5-03 : identifiant absent des bâtiments -> "Invalid" AVANT le contrôle de quarantaine, pour
	-- que UpgradeAny essaie le téléski (sain) même si les bâtiments sont en maintenance.
	if record == nil then
		return false, "Invalid", nil, nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", nil, record
	end
	-- DEC-172 (lot 5, point 1) : 2e bâtiment du genre : prix d'avant (le bonus « LVL: » ne compte que le premier).
	local cost = if record.gifted
		then nil
		else EconomyRules.UpgradeCost(
			record.kind,
			record.level,
			not MultRules.IsFirstOfKind(profile.Data, record.kind, record.id)
		)
	-- Refonte B2 : bouton au sol (« Agrandir la location », « Poêle ») : prix du bouton, même niveau suivant.
	if cost ~= nil and padPrice ~= nil then
		cost = padPrice
	end
	if cost == nil then
		return false, "Cap", nil, record
	end
	-- Test PS5 du 14/12 (option A cachée) : niveau de l'échelle d'un palier fermé (premier bâtiment du genre, hors
	-- bouton au sol) : refusé.
	if
		padPrice == nil
		and MultRules.IsFirstOfKind(profile.Data, record.kind, record.id)
		and not MultRules.Sellable(profile.Data, `LVL:{record.kind}#{record.level + 1}`)
	then
		return false, "Locked", nil, record
	end
	local price: number = cost
	if profile.Data.cents < price then
		return false, "Funds", price, record
	end
	local version = lookVersion(player, record)
	local assetBefore = BuildingModels.AssetPathFor(record.kind, record.level, version)
	-- Niveau et prix payé posés AVANT le débit, rétablis si le débit est refusé (StationLedger).
	local upgraded = StationLedger.UpgradeThenPay(record, price, function(): boolean
		return EconomyService.TryDebit(player, price, "Upgrade")
	end)
	if not upgraded then
		return false, "Funds", price, record
	end
	local model = state.models[record.id]
	if model and BuildingModels.AssetPathFor(record.kind, record.level, version) ~= assetBefore then
		model = replaceModel(player, index, record, model, true)
		state.models[record.id] = model
	end
	if model then
		model:SetAttribute(BATTR.Level, record.level)
		model:SetAttribute(BATTR.Paid, record.paid)
		BuildingModels.AddLevelBadge(model, record.level)
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	return true, nil, price, record
end

function ConstructionService.Upgrade(player: Player, id: unknown): (boolean, ActionError?, number?, BuildingRecord?)
	return upgrade(player, id, nil)
end

-- Refonte B2 (PadService seulement) : niveau suivant au prix du bouton au sol.
function ConstructionService.UpgradeForPad(
	player: Player,
	id: number,
	price: number
): (boolean, ActionError?, number?, BuildingRecord?)
	if not EconomyRules.IsValidAmount(price) then
		return false, "Invalid", nil, nil
	end
	return upgrade(player, id, price)
end

-- Tranche B : couleurs d'un bâtiment de SA station (gratuit). Refus : NotLoaded, NotOwner, Invalid (identifiant
-- absent de SES bâtiments : PaintAny essaie alors le téléski ; couleur hors palette ; genre non recolorable),
-- Maintenance. Mêmes couleurs qu'avant : accepté sans écriture. Renvoie (accepté, refus, genre, couleurs enregistrées).
function ConstructionService.Paint(
	player: Player,
	id: unknown,
	c1: unknown,
	c2: unknown,
	c3: unknown
): (boolean, ActionError?, string?, { number }?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	local index, state = ownValley(player)
	if index == nil or state == nil then
		return false, "NotOwner", nil, nil
	end
	if not Guard.Integer(id, 1, Limits.MaxId) or not CustomizeRules.IsValidColors(c1, c2, c3) then
		return false, "Invalid", nil, nil
	end
	local record: BuildingRecord? = nil
	for _, candidate in profile.Data.station.buildings do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	if record == nil then
		return false, "Invalid", nil, nil
	end
	if state.quarantine ~= nil then
		return false, "Maintenance", record.kind, nil
	end
	if not CustomizeRules.CanRecolor(record.kind) then
		return false, "Invalid", record.kind, nil
	end
	local colors = { c1 :: number, c2 :: number, c3 :: number }
	if CustomizeRules.Equal(record.colors, colors) then
		return true, nil, record.kind, colors
	end
	record.colors = colors
	local model = state.models[record.id]
	if model then
		model:SetAttribute(BATTR.Colors, CustomizeRules.ColorsText(colors))
		BuildingModels.ApplyColors(model, colors)
	end
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	return true, nil, record.kind, table.clone(colors)
end

-- Chemin unique de la Remote BuildPaint (et de MET_Debug "Paint") : bâtiment de SA station, sinon téléski.
function ConstructionService.PaintAny(
	player: Player,
	id: unknown,
	c1: unknown,
	c2: unknown,
	c3: unknown
): (boolean, ActionError?, string?, { number }?)
	local ok, refusal, kind, colors = ConstructionService.Paint(player, id, c1, c2, c3)
	if kind ~= nil or refusal ~= "Invalid" or not CustomizeRules.IsValidColors(c1, c2, c3) then
		return ok, refusal, kind, colors
	end
	local liftOk, liftRefusal, liftColors = LiftService.SetColors(player, id, c1, c2, c3)
	return liftOk, liftRefusal, if liftColors then "Lift" else nil, liftColors
end

-- DEC-056 : objet « occupé » dont le modèle ne doit pas être refait maintenant (garage pendant un damage : sa dameuse
-- garée est dans le modèle, S6-03). Faux si l'objet est absent.
function ConstructionService.IsLookBusy(player: Player, id: number): boolean
	local profile = PlayerDataService.GetProfile(player)
	local busy = moveBusy
	if profile == nil or busy == nil then
		return false
	end
	for _, record in profile.Data.station.buildings do
		if record.id == id then
			return busy(player, record)
		end
	end
	return false
end

-- DEC-056 (LookService seulement, après l'achat d'une version) : modèle de l'objet `id` de SA station refait à sa
-- version (même place, même emprise ; attributs et tags d'autres services recopiés : replaceModel). Refus : NotOwner
-- (vallée), Maintenance, Invalid (objet absent ou sans modèle), Busy (garage pendant un damage).
function ConstructionService.RefreshLook(player: Player, id: number): (boolean, ActionError?)
	local profile = PlayerDataService.GetProfile(player)
	local index, state = ownValley(player)
	if profile == nil or index == nil or state == nil then
		return false, "NotOwner"
	end
	if state.quarantine ~= nil then
		return false, "Maintenance"
	end
	local record: BuildingRecord? = nil
	for _, candidate in profile.Data.station.buildings do
		if candidate.id == id then
			record = candidate
			break
		end
	end
	local old = state.models[id]
	if record == nil or old == nil or old.Parent == nil then
		return false, "Invalid"
	end
	if ConstructionService.IsLookBusy(player, id) then
		return false, "Busy"
	end
	local fresh = replaceModel(player, index, record, old, true)
	state.models[id] = fresh
	fresh:SetAttribute(BATTR.LookVersion, lookVersion(player, record))
	return fresh ~= old, nil
end

-- Modèle d'un bâtiment de SA station (nil si absent, en quarantaine sans modèle ou vallée non reconstruite).
function ConstructionService.GetModel(player: Player, id: number): Model?
	local state = built[player]
	return if state then state.models[id] else nil
end

-- DEC-068 : niveaux d'une installation fixe (guichet d'Émile). UpgradeService (qui requiert ce module) enregistre sa
-- fonction au démarrage : évite la dépendance circulaire. Renvoie (accepté, refus, prix, genre, niveau atteint ou actuel).
type FixtureUpgrade = (Player, unknown) -> (boolean, ActionError?, number?, string?, number?)

local fixtureUpgrade: FixtureUpgrade? = nil
local refundCap: ((Player, any) -> number?)? = nil

function ConstructionService.SetFixtureUpgrade(handler: FixtureUpgrade)
	fixtureUpgrade = handler
end

-- QA R1 (DEC-172) : prix de reconstruction d'un objet (UpgradeService.ReplacementCents, posé à son Start : il connaît
-- les pastilles et la remise de l'arbre) ; nil drapeau éteint. Borne le remboursement d'une DÉMOLITION seulement.
function ConstructionService.SetRefundCap(cap: (Player, any) -> number?)
	refundCap = cap
end

-- Chemin unique de la Remote BuildUpgrade (et de MET_Debug "Upgrade") : bâtiment de SA station, sinon téléski.
-- Renvoie (accepté, refus, prix, genre "Rental" | "Cafe" | "Lift", niveau atteint ou actuel).
function ConstructionService.UpgradeAny(player: Player, id: unknown): (boolean, ActionError?, number?, string?, number?)
	local ok, refusal, cost, record = ConstructionService.Upgrade(player, id)
	if record ~= nil or refusal ~= "Invalid" then
		return ok, refusal, cost, if record then record.kind else nil, if record then record.level else nil
	end
	local liftOk, liftRefusal, liftCost, lift = LiftService.Upgrade(player, id)
	if lift == nil and liftRefusal == "Invalid" and fixtureUpgrade ~= nil then
		-- DEC-068 : ni bâtiment ni téléski -> installation fixe (niveaux du guichet d'Émile, UpgradeService).
		return fixtureUpgrade(player, id)
	end
	return liftOk, liftRefusal, liftCost, if lift then "Lift" else nil, if lift then lift.level else nil
end

-- Jalon 5 : une décoration offerte de plus (palier de réputation, appelé par VisitorService après avoir
-- enregistré le palier). Bornée à MAX_GIFTS en attente. false si profil absent ou borne atteinte.
function ConstructionService.GrantGift(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data
	if data.giftsPending >= MAX_GIFTS then
		warn(`[Construction] Cadeau non ajouté pour {player.UserId} : {data.giftsPending} déjà en attente`)
		return false
	end
	data.giftsPending += 1
	player:SetAttribute(PATTR.GiftsPending, data.giftsPending)
	PlayerDataService.MarkDirty(player)
	print(`[Construction] {player.UserId} reçoit une décoration offerte ({data.giftsPending} en attente)`)
	return true
end

-- Phase 3 : repères offerts, attribut « genres triés séparés par des virgules ».
local function publishLandmarkGifts(player: Player, gifts: { [string]: number })
	local kinds: { string } = {}
	for kind in gifts do
		table.insert(kinds, kind)
	end
	table.sort(kinds)
	player:SetAttribute(PATTR.LandmarkGifts, table.concat(kinds, ","))
end

-- Phase 3 : droit de poser gratuitement le repère `kind` (catégorie Landmark), accordé une fois pour toutes.
-- Appelé à la réussite d'un objectif à récompense objet et à la réparation de la reconstruction. Idempotent :
-- true si le droit est (déjà) acquis, false si profil absent ou genre qui n'est pas un repère.
function ConstructionService.GrantLandmark(player: Player, kind: unknown): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or typeof(kind) ~= "string" then
		return false
	end
	local spec = Buildings.Specs[kind]
	if spec == nil or spec.category ~= "Landmark" then
		warn(`[Construction] Repère offert inconnu : {kind}`)
		return false
	end
	local gifts = profile.Data.landmarkGifts
	if gifts[kind] ~= nil then
		return true
	end
	gifts[kind] = os.time()
	publishLandmarkGifts(player, gifts)
	PlayerDataService.MarkDirty(player)
	print(`[Construction] {player.UserId} reçoit le droit de poser {kind} (gratuit, 1 par vallée)`)
	return true
end

function ConstructionService.HasLandmarkGift(player: Player, kind: string): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and profile.Data.landmarkGifts[kind] ~= nil
end

-- Réparation : chaque objectif réussi à récompense objet a son droit de repère (profil migré, mal étiqueté, ou
-- cadeau non accordé pendant une session interrompue).
local function repairLandmarkGifts(player: Player, completed: { [string]: number })
	for _, objective in Economy.Objectives do
		if objective.gift ~= nil and completed[objective.id] ~= nil then
			ConstructionService.GrantLandmark(player, objective.gift)
		end
	end
end

local function onObjectiveCompleted(player: Player, objectiveId: string)
	local spec = EconomyRules.GetObjective(objectiveId)
	if spec and spec.gift ~= nil then
		ConstructionService.GrantLandmark(player, spec.gift)
	end
end

-- Bâtiments en quarantaine de reconstruction (E3-03) : leurs modèles n'existent pas (VisitorService ne compte
-- alors ni location, ni café, ni décoration).
-- Station du joueur reconstruite dans sa vallée (modèles posés) : les déplacements et retraits sont possibles.
function ConstructionService.IsReady(player: Player): boolean
	return ownValley(player) ~= nil
end

function ConstructionService.IsInMaintenance(player: Player): boolean
	local state = built[player]
	return state ~= nil and state.quarantine ~= nil
end

function ConstructionService.GetGiftsPending(player: Player): number?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.giftsPending else nil
end

function ConstructionService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : retire TOUS
-- les bâtiments de la station SANS remboursement (le solde est remis à neuf par EconomyService), détruit leurs
-- modèles, lève une éventuelle quarantaine (liste vide : plus rien à protéger) et remet les décorations offertes
-- en attente à 0. station.nextId n'est PAS remis à 1 : les identifiants restent uniques dans la session (une
-- intention en vol vers un ancien identifiant reçoit "Invalid"). Synchrone. false si refusé ou profil absent.
function ConstructionService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not PlayerDataService.CanResetProfile() then
		return false
	end
	local data = profile.Data
	table.clear(data.station.buildings)
	data.giftsPending = 0
	table.clear(data.landmarkGifts)
	publishLandmarkGifts(player, data.landmarkGifts)
	local state = built[player]
	if state then
		for _, model in state.models do
			model:Destroy()
		end
		table.clear(state.models)
		state.quarantine = nil
	end
	player:SetAttribute(PATTR.GiftsPending, 0)
	PlayerDataService.MarkDirty(player)
	ConstructionService.BuildingsChanged:Fire(player)
	return true
end

-- ===== Reconstruction au chargement =====

-- E3-04 : borne le prix payé de chaque bâtiment relu au prix catalogue de son genre et de son niveau.
-- Renvoie true si au moins une valeur a été corrigée (journalisée, à réécrire sur disque).
local function clampPaid(player: Player, records: { BuildingRecord }): boolean
	local changed = false
	for _, record in records do
		local fixed, corrected = EconomyRules.ClampPaid(record.kind, record.level, record.paid)
		if corrected then
			countAnomaly("paidClamped")
			warn(
				`[Construction] Prix payé de {record.kind} #{record.id} borné pour {player.UserId} : `
					.. `{record.paid} -> {fixed} centimes (sauvegarde corrompue ?)`
			)
			record.paid = fixed
			changed = true
		end
	end
	return changed
end

-- Copie profonde d'une liste de bâtiments (S6-04 : SpotRules.Reconcile travaille sur un brouillon).
local function cloneRecords(records: { BuildingRecord }): { BuildingRecord }
	local copy: { BuildingRecord } = table.create(#records)
	for _, record in records do
		local clone = table.clone(record)
		local colors = record.colors
		if colors then
			clone.colors = table.clone(colors)
		end
		table.insert(copy, clone)
	end
	return copy
end

-- B6 (CONSTRUCTION_ENCADREE §5.3) : rattachement des bâtiments aux emplacements, café à la buvette, décors sur un
-- emplacement ou une allée à retirer. S6-04 : calculé sur une COPIE (`draft`) ; rien n'est appliqué ni remboursé
-- ici : rebuild l'applique seulement hors quarantaine (E3-03). Carte en erreur : brouillon identique, aucun retrait.
-- Renvoie (brouillon, objets à rembourser, changements).
local function reconcileDraft(
	player: Player,
	buildings: { BuildingRecord }
): ({ BuildingRecord }, { BuildingRecord }, { Spots.ReconcileChange })
	local draft = cloneRecords(buildings)
	if ValleyService.GetMapError() ~= nil then
		return draft, {}, {}
	end
	local result = SpotRules.Reconcile(draft)
	for _, change in result.changes do
		print(`[Construction] {change.kind} #{change.id} : {change.reason} {change.spot or ""} ({player.UserId})`)
	end
	return draft, result.refunds, result.changes
end

-- Rembourse un objet retiré au chargement (Reconcile ou Revalidate). Faux = objet GARDÉ (S6-04) : crédit refusé
-- (solde au plafond MaxCents) ou décor offert dont le cadeau ne peut pas être rendu (giftsPending au maximum).
local function refundOnLoad(player: Player, data: any, record: BuildingRecord, why: string): boolean
	local spec = Buildings.Specs[record.kind]
	local giftBack = record.gifted and spec ~= nil and spec.category == "Decor"
	if giftBack and data.giftsPending >= MAX_GIFTS then
		countAnomaly("loadRefundRefused")
		warn(
			`[Construction] {record.kind} #{record.id} gardé ({why}) pour {player.UserId} : cadeau non rendu (maximum)`
		)
		return false
	end
	local refund = ConstructionRules.RefundFor(record)
	if refund > 0 and not EconomyService.Credit(player, refund, "Refund") then
		countAnomaly("loadRefundRefused")
		warn(`[Construction] {record.kind} #{record.id} gardé ({why}) pour {player.UserId} : crédit refusé`)
		return false
	end
	if giftBack then
		data.giftsPending += 1 -- décoration offerte rangée : le cadeau est rendu
	end
	warn(
		`[Construction] {record.kind} #{record.id} ({record.x}, {record.z}) retiré au chargement ({why}) pour `
			.. `{player.UserId} : remboursé {Format.Money(refund)}`
	)
	return true
end

local function rebuild(player: Player, index: number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or built[player] ~= nil then
		return
	end
	local state: BuiltState = { valley = index, models = {} }
	built[player] = state
	local data = profile.Data
	local station = data.station
	local dirty = clampPaid(player, station.buildings) -- E3-04 avant toute copie : le brouillon hérite des bornes
	-- S6-04 : Reconcile sur une copie ; la décision de quarantaine porte sur le brouillon, appliqué seulement après.
	local draft, toRefund, changes = reconcileDraft(player, station.buildings)
	local zones = ValleyService.GetZones(index, "Building")
	local kept, removed = ConstructionRules.Revalidate(draft, zones)
	local grounded: { BuildingRecord } = {}
	local groundMissing = 0
	for _, record in kept do
		if hasGround(index, record.kind, Vector2.new(record.x, record.z), CustomizeRules.TurnOf(record)) then
			table.insert(grounded, record)
		else
			groundMissing += 1
		end
	end
	-- E3-03 : quarantaine -> aucun retrait, aucun remboursement, AUCUN rattachement (la sauvegarde reste telle
	-- quelle) ; seuls les objets valides du brouillon ont un modèle (affichage, toute action est refusée).
	local quarantine, why = ConstructionRules.ShouldQuarantine({
		mapError = ValleyService.GetMapError() ~= nil,
		zoneCount = #zones,
		total = #draft,
		removed = #removed,
		groundMissing = groundMissing,
	})
	if not quarantine then
		-- Liste mise à jour AVANT tout crédit (E3-01) ; un objet dont le remboursement est refusé y est remis.
		station.buildings = grounded
		for _, change in changes do
			if change.reason == "Attached" then
				countAnomaly("spotAttached")
			end
		end
		local tidied = 0
		for _, record in toRefund do
			local decor = SpotRules.PlacementOf(record.kind) == "Decor"
			countAnomaly(if decor then "decorMigrationRefund" else "spotMigrationRefund")
			if decor then
				tidied += 1
			end
		end
		local keptBack = StationLedger.RefundRemoved(grounded, toRefund, function(record: BuildingRecord): boolean
			return refundOnLoad(player, data, record, "construction encadrée")
		end)
		local revalidated: { BuildingRecord } = {}
		local reasons: { [BuildingRecord]: string } = {}
		for _, removal in removed do
			countAnomaly("rebuildRemoved")
			table.insert(revalidated, removal.record)
			reasons[removal.record] = removal.reason
		end
		local keptInvalid = StationLedger.RefundRemoved(grounded, revalidated, function(record: BuildingRecord): boolean
			return refundOnLoad(player, data, record, reasons[record] or "invalide")
		end)
		for _, record in keptBack do
			if SpotRules.PlacementOf(record.kind) == "Decor" then
				tidied -= 1
			end
		end
		if tidied > 0 then
			player:SetAttribute(PATTR.DecorTidied, tidied)
		end
		-- Objets gardés faute de remboursement : dans la sauvegarde, sans modèle (repris au prochain chargement).
		local skipModel: { [BuildingRecord]: boolean } = {}
		for _, record in keptBack do
			skipModel[record] = true
		end
		for _, record in keptInvalid do
			skipModel[record] = true
		end
		for _, record in station.buildings do
			if not skipModel[record] then
				local model = spawnModel(player, index, record)
				if model then
					state.models[record.id] = model
				else
					countAnomaly("modelMissing")
				end
			end
		end
		dirty = dirty or #changes > 0 or #removed > 0
	else
		for _, record in grounded do
			local model = spawnModel(player, index, record)
			if model then
				state.models[record.id] = model
			else
				countAnomaly("modelMissing")
			end
		end
		state.quarantine = why or "quarantine"
		countAnomaly("rebuildQuarantine")
		warn(
			`[Construction] QUARANTAINE ({why}) pour {player.UserId} dans la vallée {index} : `
				.. `{#removed + groundMissing + #toRefund} objet(s) invalide(s) ou à rattacher gardé(s) tels quels, `
				.. "rien remboursé, retiré ni déplacé (vérifier la carte : zones, terrain, Origin)"
		)
	end
	if dirty then
		PlayerDataService.MarkDirty(player)
	end
	-- Objectifs dont la condition est remplie (GDD §5 : validés dès que la condition l'est). Sans effet si
	-- déjà réussis (aucune seconde prime).
	for _, record in grounded do
		local spec = Buildings.Specs[record.kind]
		if spec and spec.objective and not ObjectiveService.IsCompleted(player, spec.objective) then
			ObjectiveService.Complete(player, spec.objective)
		end
	end
	player:SetAttribute(PATTR.GiftsPending, profile.Data.giftsPending)
	repairLandmarkGifts(player, profile.Data.objectivesCompleted)
	publishLandmarkGifts(player, profile.Data.landmarkGifts)
	print(`[Construction] Station de {player.UserId} reconstruite dans la vallée {index} : {#grounded} objet(s)`)
	ConstructionService.BuildingsChanged:Fire(player)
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

-- SEC-04 (audit anti-triche du 2026-12-11) : BuildPlace, BuildRemove, BuildUpgrade et BuildPaint passent par
-- Utilities/BuildRequests (types, bornes et nombre EXACT d'arguments).

-- B6 : nombre EXACT d'arguments et types (SpotRules) ; tout le reste est décidé par PlaceAtSpot / Move.
local function validateBuildAtSpot(...: unknown): boolean
	return SpotRules.ValidBuildAtSpot(...)
end

local function validateBuildMove(...: unknown): boolean
	return SpotRules.ValidBuildMove(...)
end

local function onBuildPlace(player: Player, kind: unknown, x: unknown, z: unknown, rot: unknown, fineRot: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "BuildPlace", ok = false, error = "Phase" })
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : portée mesurée sur une position fiable (attente courte après un déplacement).
	if not MovementService.WaitPositionTrusted(player) then
		sendResult(player, { action = "BuildPlace", ok = false, error = "TooFar" })
		return
	end
	local ok, refusal, record, cost, cleared = ConstructionService.Place(player, kind, x, z, rot, fineRot)
	sendResult(player, {
		action = "BuildPlace",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if record then record.id else nil,
		kind = if typeof(kind) == "string" then kind else nil,
		gifted = if record then record.gifted else nil,
		fineRot = if record then record.fineRot else nil,
		cleared = if cleared and #cleared > 0 then cleared else nil,
	})
end

local function onBuildAtSpot(player: Player, kind: unknown, spotId: unknown)
	local ok, refusal, record, cost = ConstructionService.PlaceAtSpot(player, kind, spotId)
	sendResult(player, {
		action = "BuildAtSpot",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if record then record.id else nil,
		kind = if typeof(kind) == "string" then kind else nil,
		spot = if typeof(spotId) == "string" then spotId else nil,
	})
end

local function onBuildMove(player: Player, id: unknown, spotId: unknown)
	local ok, refusal, record = ConstructionService.Move(player, id, spotId)
	sendResult(player, {
		action = "BuildMove",
		ok = ok,
		error = refusal,
		cost = if ok then 0 else nil,
		id = if record then record.id else nil,
		kind = if record then record.kind else nil,
		spot = if typeof(spotId) == "string" then spotId else nil,
	})
end

local function onBuildPaint(player: Player, id: unknown, c1: unknown, c2: unknown, c3: unknown)
	local ok, refusal, paintedKind, colors = ConstructionService.PaintAny(player, id, c1, c2, c3)
	sendResult(player, {
		action = "BuildPaint",
		ok = ok,
		error = refusal,
		id = if typeof(id) == "number" then id else nil,
		kind = paintedKind,
		colors = colors,
	})
end

local function onBuildUpgrade(player: Player, id: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "BuildUpgrade", ok = false, error = "Phase" })
		return
	end
	local ok, refusal, cost, upgradedKind, level = ConstructionService.UpgradeAny(player, id)
	sendResult(player, {
		action = "BuildUpgrade",
		ok = ok,
		error = refusal,
		cost = cost,
		id = if typeof(id) == "number" then id else nil,
		kind = upgradedKind,
		level = level,
	})
end

local function onBuildRemove(player: Player, id: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "BuildRemove", ok = false, error = "Phase" })
		return
	end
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
	lastMove[player] = nil
end

-- R1 : point d'apparition libre si un bâtiment sauvegardé recouvre le Spawn (ConstructionRules.FindSpawnPoint) ;
-- candidat seulement s'il a du terrain. nil -> ValleyService garde le Spawn.
local function resolveSpawn(player: Player, index: number, spawnLocal: Vector2): Vector2?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or ValleyService.GetValleyIndex(player) ~= index then
		return nil
	end
	return ConstructionRules.FindSpawnPoint(spawnLocal, profile.Data.station.buildings :: { any }, function(p: Vector2)
		return ValleyService.ToWorld(index, p) ~= nil
	end)
end

function ConstructionService.Init() end

function ConstructionService.Start()
	Net.OnServerEvent(Network.Names.BuildPlace, BuildRequests.BuildPlace, onBuildPlace)
	Net.OnServerEvent(Network.Names.BuildRemove, BuildRequests.Id, onBuildRemove)
	Net.OnServerEvent(Network.Names.BuildUpgrade, BuildRequests.Id, onBuildUpgrade)
	Net.OnServerEvent(Network.Names.BuildPaint, BuildRequests.BuildPaint, onBuildPaint)
	Net.OnServerEvent(Network.Names.BuildAtSpot, validateBuildAtSpot, onBuildAtSpot)
	Net.OnServerEvent(Network.Names.BuildMove, validateBuildMove, onBuildMove)
	ValleyService.SetSpawnResolver(resolveSpawn)
	ObjectiveService.ObjectiveCompleted:Connect(onObjectiveCompleted)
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
