--!strict
-- PadService : Réveil de la station (boutons au sol, « plaques d'Émile ») : phase du joueur, deux plaques visibles (un chantier, un petit plus), achat d'un bouton et son effet, fin du Réveil par le carnet d'Émile (refonte B2, étude §4.1 à §4.3, DEC-040, DEC-048). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - SEUL écrivain du champ `onboarding` (table neuve). Phase effective : PadRules.EffectivePhase (Réveil seulement
--   si la Config a des boutons).
-- - PadBuy(padId) : profil chargé ; vallée OCCUPÉE ; Réveil en cours ("Phase") ; bouton de la Config visible et
--   ouvert ("Locked"), pas déjà acheté ("Owned") ; personnage à portée de la plaque de sa voie (distance SERVEUR,
--   "TooFar") ; prix de la Config ("Funds") ; aucun prix ni position ne vient du client. Deux achats acceptés
--   sont séparés d'au moins 0,4 s (le second, trop tôt, est ignoré sans réponse ni compteur de triche).
-- - « État avant argent » : le bouton est inscrit AVANT l'effet (qui débite), désinscrit si l'effet échoue.
-- - Effets (fiche Config) : Build / Decor -> pose à l'emplacement fixe (Config/ValleyTemplate.Spots ; bâtiment :
--   emplacement Rental_A / Groomer_A du gabarit, B6, ConstructionService.PlaceAtSpotForPad ; piste =
--   tracé conseillé, téléski = gares conseillées, buvette = réparation du vestige) par les services propriétaires,
--   au prix du bouton (débit "Pad") ; Step -> UpgradeService.BuyStep ; LevelUp -> ConstructionService.UpgradeForPad ;
--   Hire / Renfort -> CrewService ; Notebook -> phase "FreeBuild". Genre sans modèle ni catalogue (GroomerMachine,
--   Bunting, SledWood, FlagPole, Deckchair, vestiges OldSign* / OldStation) : bouton inscrit et payé (débit "Pad"),
--   aucun objet posé (à brancher quand l'Art et la construction par emplacements, DEC-048, les fourniront).
-- - XP : SmallPad pour un petit plus (une fois par bouton, ensemble onboarding.pads) ; les autres par la règle du
--   record (ProgressService.Refresh, appelé par les services des effets).
-- - Bug du 2026-12-08 (« Navette de la gare » refusée « Au maximum pour aujourd'hui ») : un bouton Step / LevelUp /
--   Renfort est une pastille PRÉCISE (PadRules.Rank) ; déjà obtenue par le panneau d'amélioration ou le menu Équipe,
--   il est marqué fait gratuitement (syncDonePads : à chaque publication, après chaque StepsChanged, et avant le
--   contrôle d'un achat, qui répond alors « Owned »).
--
-- - Premier lancement (Play du 2026-12-10) : ValleyService.SetArrivalPlate(arrivalPlate) : tant que l'ouverture n'est
--   pas vue, le personnage apparaît près de la plaque de chantier courante (Config/StartKit.ArrivalSpawnStuds).
-- - ACCUEIL_10_MIN v1.4 (§14) : après un achat VALIDÉ d'une plaque du Réveil, VisitorService.SendPadSkiers envoie le
--   client de la plaque (WelcomeRules.PadSkiers : Welcome3, 1 client équipé à 8 s) si l'accueil dure encore. Décidé
--   par le serveur seul (aucune valeur du client), une fois par plaque ; rien au chargement d'une sauvegarde.
--
-- API publique (serveur) :
--   PadService.IsAwakening(player): boolean
--   PadService.CountServedByHand(player)          -- CounterService : client encaissé par le joueur
--   PadService.ArchHint(player): { pad, line, step, cents, state }?  -- lot 2 : suggestion de l'arche (CounterService)
--   PadService.NextForDebug(player): (PadSpec?, string?)   -- Studio : prochain bouton du parcours (ordre de la Config)
--   PadService.BuyForDebug(player, padId): (ok, refus, prix) -- Studio : achat SANS contrôle de portée (MET_Debug PadsUntil)
-- Remote : PadBuy. Attributs Player : Phase, PadsVisible, PadsBought, PadsTotal. Modèles Station/Pad_<PadId> : copie de
-- MET_Assets.Pads.MET_Pad_Small ou MET_Pad_Work (PadRules.ModelKind, attribut PadSize = côté en studs), repli greybox
-- carré si l'Art est absent ; pivot au centre de la dalle, au sol (PadModels.CreatePad). Aucun texte ALPIKA (DEC-050).
-- Décision du créateur (test PS5 du 2026-12-07) :
-- - chaque plaque est À L'EMPLACEMENT de l'objet qu'elle achète, ou juste devant le bâtiment concerné pour une
--   amélioration (Utilities/PadPlaces, positions tirées du gabarit ; la portée de 6 m se mesure à cette place) ; avant
--   qu'un objet sorte de la neige sous la plaque, les personnages sont déplacés hors de son emprise (`exit`) ;
-- - plaques montrées : la courante (panneau normal) + les suivantes du parcours, 3 au plus (PadRules.Shown) ; les
--   suivantes sont des APERÇUS Station/PadPreview_<PadId> (ClientContract.PadPreviewAttributes, sans PadId : ni achat
--   ni guidage), anneau éteint et petit prix au-dessus (PadModels.CreatePreviewPad).
-- DEC-056 (paliers visuels) : après le carnet d'Émile, 3e voie de plaques « Look » (LookService.Shown, construite à
-- partir des cibles d'apparence, sans toucher à `Pads`) : mêmes modèles Station/Pad_<PadId> (PadId
-- « Look_<cible>_<version>[_<id>] »), même Remote PadBuy ; un identifiant de ce format est acheté par LookService.Buy
-- (aucune inscription dans `onboarding`). Relecture QA M4 : attributs LookPlace / LookOpensTier de chaque plaque
-- d'apparence (BeautyService.LookEffect), relus seulement après un recalcul de la beauté (BeautyService.Revision).
-- Grand chalet (DEC-059) : plaques « Summit_<bloc>_<A|B> » posées par SummitService (Station/Pad_Summit_…), même Remote
-- PadBuy : un identifiant de ce format est acheté par SummitService.BuyPad (aucune inscription dans `onboarding`).
-- Village de montagne (DEC-062) : plaques « Village_<n>_<A|B> » posées par VillageService (Station/Pad_Village_…), même
-- Remote PadBuy : un identifiant de ce format est acheté par VillageService.BuyPad (tous les contrôles de VILLAGE.md §8,
-- aucune inscription dans `onboarding`).
-- Contenu V1 (DEC-066, lot V1-2) : plaques « V1_<plaque>_<A|B|C> » posées par V1Service (Station/Pad_V1_…), même
-- Remote PadBuy : un identifiant de ce format est acheté par V1Service.BuyPad (aucune inscription dans `onboarding`).
-- Chalets 2 et 3 (DEC-092) : plaques « Refuge_<n> » / « Lake_<n> » posées par AfterChaletService (Station/Pad_…),
-- même Remote PadBuy : achetées par AfterChaletService.BuyPad (aucune inscription dans `onboarding`).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local ArchRules = require(Shared.Utilities.ArchRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local CinematicRules = require(Shared.Utilities.CinematicRules)
local CrewRules = require(Shared.Utilities.CrewRules)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local HandsOnTrack = require(Shared.Utilities.HandsOnTrack)
local LiftRules = require(Shared.Utilities.LiftRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local PadModels = require(Shared.Utilities.PadModels)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local LookRules = require(Shared.Utilities.LookRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local PadRules = require(Shared.Utilities.PadRules)
local QuestRules = require(Shared.Utilities.QuestRules)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local SlopeRules = require(Shared.Utilities.SlopeRules)
local SummitRules = require(Shared.Utilities.SummitRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local V1Rules = require(Shared.Utilities.V1Rules)
local VillageRules = require(Shared.Utilities.VillageRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local AfterChaletService = require(script.Parent.AfterChaletService)
local BeautyService = require(script.Parent.BeautyService)
local ConstructionService = require(script.Parent.ConstructionService)
local CrewService = require(script.Parent.CrewService)
local DailyGiftService = require(script.Parent.DailyGiftService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local NewStartService = require(script.Parent.NewStartService)
local HeritageService = require(script.Parent.HeritageService)
local LiftService = require(script.Parent.LiftService)
local LookService = require(script.Parent.LookService)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local SlopeService = require(script.Parent.SlopeService)
local SummitService = require(script.Parent.SummitService)
local UpgradeService = require(script.Parent.UpgradeService)
local V1Service = require(script.Parent.V1Service)
local ValleyService = require(script.Parent.ValleyService)
local VillageService = require(script.Parent.VillageService)
local VisitorService = require(script.Parent.VisitorService)

type PadSpec = Refonte.PadSpec
type OnboardingData = Refonte.OnboardingData

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local PREVIEWATTR = ClientContract.PadPreviewAttributes
local PAD_REACH = World.MetersToStuds(6) -- personnage -> centre de la plaque (studs, plan local)
local ARRIVAL_SEEN_ID = "Arrival" -- « déjà vu » de l'ouverture (CinematicShots.Opening.seenId, CinematicController)
-- Achats en chaîne (vu en Play le 2026-12-07 : le bouton suivant apparaît sous les pieds) : un 2e achat accepté moins
-- de MIN_BUY_INTERVAL s après le précédent est ignoré sans réponse. Ce n'est pas une triche (aucun compteur).
local MIN_BUY_INTERVAL = 0.4
local lastBuyAt: { [Player]: number } = {}
-- Forme de la 1re piste choisie au PC (BuyForPc) : points plats, le temps d'un seul achat.
local pcSlopeFlat: { [Player]: { number } } = {}
local buying: { [Player]: boolean } = {} -- effet d'une plaque en cours (QA O1 : aucune désinscription pendant ce temps)
-- Genre du catalogue Config/Buildings posé pour un genre de bouton (noms de la Config économique) : table unique
-- d'EconomyRules (aussi lue par le plafond calculé du prix payé, DEC-054).
local KIND_ALIAS: { [string]: string } = EconomyRules.PadKindAlias

local PadService = {}

-- Nouveau début, lot 4 : parcours des plaques (ordre conseillé, OpenTBar accordé, Rental_N, buvette) ; drapeau éteint :
-- Config/EconomyProgression telle quelle (NewStartProgression.Config).
local function progression(): EconomyProgression.ProgressionConfig
	return NewStartProgression.Config(NewStartLayout.IsOn())
end

-- Plaques posées d'un joueur, par bouton : modèle, aperçu ou non, et clé de place (recréée si la place change).
-- `beautyRevision` (QA M4, plaques d'apparence) : recalcul de la beauté dont les attributs LookPlace / LookOpensTier
-- sont tirés.
type Plaque = { model: Model, preview: boolean, key: string, beautyRevision: number? }
local plaques: { [Player]: { [string]: Plaque } } = {}

local function studs(spot: ValleyTemplate.Spot): Vector2
	return Vector2.new(World.MetersToStuds(spot.x), World.MetersToStuds(spot.z))
end

local function setOnboarding(data: any, changes: { [string]: any }): OnboardingData
	local current: OnboardingData = data.onboarding
	local out: OnboardingData = {
		phase = changes.phase or current.phase,
		pads = changes.pads or current.pads,
		servedByHand = changes.servedByHand or current.servedByHand,
		funnel = current.funnel, -- DEC-107 G : drapeau de l'entonnoir (TelemetryService), jamais perdu ici
		moments = current.moments, -- U1 : moments uniques (EarlyMomentService), jamais perdus ici
	}
	data.onboarding = out
	return out
end

function PadService.IsAwakening(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and PadRules.IsActive(profile.Data.onboarding)
end

-- Nouvelle boucle du début, lot 4 : le compteur existant des clients servis par le joueur débloque Léa (lecture).
function PadService.GetServedByHand(player: Player): number
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.onboarding.servedByHand else 0
end

-- MET_Debug « HandsOnServed » (Studio + store de test seulement : FeatureGate.OverridesAllowed) : règle ce compteur
-- sur un profil d'essai (sauter à 19 clients servis). false si refusé.
function PadService.SetServedByHandForDebug(player: Player, count: number): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not FeatureGate.OverridesAllowed() then
		return false
	end
	if typeof(count) ~= "number" or count ~= count or count < 0 or count > 1e6 then
		return false
	end
	setOnboarding(profile.Data, { servedByHand = math.floor(count) })
	PlayerDataService.MarkDirty(player)
	return true
end

function PadService.CountServedByHand(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile then
		setOnboarding(profile.Data, { servedByHand = profile.Data.onboarding.servedByHand + 1 })
	end
end

-- ===== Plaques (modèles P5 de l'Art, repli greybox carré : PadModels) =====

local function clearPlaques(player: Player)
	for _, plaque in plaques[player] or {} do
		plaque.model:Destroy()
	end
	plaques[player] = nil
end

-- Gare aval du téléski du joueur (mètres), nil sans téléski : la place conseillée du gabarit sert alors.
local function liftBottomOf(data: any): Vector2?
	for _, lift in data.station.lifts do
		if lift.kind == "TBar" then
			return lift.bottom / World.StudsPerMeter
		end
	end
	return nil
end

local function placeOf(data: any, spec: PadSpec): PadPlaces.PadPlace?
	return PadPlaces.Place(spec, { liftBottom = liftBottomOf(data) })
end

local function placeKey(place: PadPlaces.PadPlace): string
	return `{math.round(place.at.X * 10)},{math.round(place.at.Y * 10)},{place.rot}`
end

-- Plaque courante (achetable, attribut PadId) ou aperçu (PadPreviewId, anneau éteint, petit prix).
local function makePlaque(
	player: Player,
	index: number,
	spec: PadSpec,
	place: PadPlaces.PadPlace,
	preview: boolean
): Model?
	local folder = ValleyService.GetStationFolder(index)
	local at = PadPlaces.Studs(place)
	local ground = ValleyService.ToWorld(index, at)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or ground == nil or origin == nil then
		return nil
	end
	-- Plaque carrée de l'Art (DEC-050) : petit plus 6 × 6 ou chantier 8 × 8, une seule copie par plaque, centre de la
	-- dalle au sol, orientée comme l'objet concerné ; repli greybox carré si l'Art est absent (PadModels).
	local kind = PadRules.ModelKind(spec)
	local cframe = BuildGeometry.ObjectCFrame(origin, at, place.rot, ground.Y)
	if preview then
		-- QA m2 : 0 € -> « Offert » (PadModels.PriceText, miroir de Strings.Refonte.Prompt.Offered, PadPlaces.spec).
		local model = PadModels.CreatePreviewPad(kind, cframe, PadModels.PriceText(spec.price))
		model.Name = `PadPreview_{spec.id}`
		model:SetAttribute(PREVIEWATTR.PreviewId, spec.id)
		model:SetAttribute(PREVIEWATTR.OwnerUserId, player.UserId)
		model:SetAttribute(PREVIEWATTR.Lane, spec.lane)
		model:SetAttribute(PREVIEWATTR.Price, spec.price)
		model:SetAttribute(PREVIEWATTR.Size, PadRules.Side[kind])
		model.Parent = folder
		return model
	end
	local model = PadModels.CreatePad(kind, cframe)
	model.Name = `Pad_{spec.id}`
	model:SetAttribute(PADATTR.PadId, spec.id)
	model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
	model:SetAttribute(PADATTR.Lane, spec.lane)
	model:SetAttribute(PADATTR.Price, MultPrices.Floored(spec.price)) -- DEC-183 (relu à chaque publish)
	model:SetAttribute(PADATTR.HoldSeconds, spec.holdSeconds)
	model:SetAttribute(PADATTR.Icon, spec.target or spec.post or spec.effect)
	model:SetAttribute(PADATTR.Size, PadRules.Side[kind])
	model.Parent = folder
	return model
end

-- DEC-056 : plaque d'apparence (achetable, attribut PadId « Look_… »), orientée comme l'objet concerné.
local function makeLookPlaque(player: Player, index: number, shown: LookService.ShownLook): Model?
	local offer, place = shown.offer, shown.place
	local folder = ValleyService.GetStationFolder(index)
	local at = PadPlaces.Studs(place)
	local ground = ValleyService.ToWorld(index, at)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or ground == nil or origin == nil then
		return nil
	end
	local kind = LookRules.ModelKind(offer)
	local model = PadModels.CreatePad(kind, BuildGeometry.ObjectCFrame(origin, at, place.rot, ground.Y))
	model.Name = `Pad_{offer.padId}`
	model:SetAttribute(PADATTR.PadId, offer.padId)
	model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
	model:SetAttribute(PADATTR.Lane, kind)
	model:SetAttribute(PADATTR.Price, offer.price)
	model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(offer.price))
	local anchor = offer.anchor
	model:SetAttribute(PADATTR.Icon, if anchor then anchor.kind else offer.target.id)
	model:SetAttribute(PADATTR.State, "Open")
	model:SetAttribute(PADATTR.Condition, "")
	model:SetAttribute(PADATTR.Size, PadRules.Side[kind])
	model.Parent = folder
	return model
end

-- QA M4 : lieu de l'objet et palier ouvert par une plaque d'apparence, relus seulement après un recalcul de la beauté
-- (au plus 3 plaques par joueur ; attributs posés seulement s'ils changent).
local function updateLookEffect(player: Player, plaque: Plaque, offer: LookRules.LookOffer)
	local revision = BeautyService.Revision(player)
	if plaque.beautyRevision == revision then
		return
	end
	plaque.beautyRevision = revision
	local ok, place, tier = pcall(BeautyService.LookEffect, player, offer)
	if not ok then
		warn(`[Pad] Effet de beauté de {offer.padId} impossible : {place}`)
		return
	end
	local model = plaque.model
	if model:GetAttribute(PADATTR.LookPlace) ~= place then
		model:SetAttribute(PADATTR.LookPlace, place)
	end
	if model:GetAttribute(PADATTR.LookOpensTier) ~= tier then
		model:SetAttribute(PADATTR.LookOpensTier, tier)
	end
end

-- Poste embauché par le menu Équipe : son bouton d'embauche est marqué fait, gratuitement (PadRules.MarkHiredPads).
local function syncHiredPads(data: any): boolean
	local crew = data.crew
	if typeof(crew) ~= "table" then
		return false
	end
	local pads = PadRules.MarkHiredPads(data.onboarding, function(post: string): boolean
		return CrewRules.IsHired(crew[post])
	end, os.time(), progression())
	if pads == nil then
		return false
	end
	setOnboarding(data, { pads = pads })
	return true
end

-- Niveau d'un objet de station (bâtiment ou remontée) par identifiant, nil s'il n'existe pas.
local function levelOf(data: any, id: number): number?
	for _, list in { data.station.buildings, data.station.lifts } :: { { any } } do
		for _, object in list do
			if object.id == id then
				return if typeof(object.level) == "number" then object.level else 1
			end
		end
	end
	return nil
end

-- Bug du 2026-12-08 (« Navette de la gare » refusée « Au maximum pour aujourd'hui ») : un bouton Step / LevelUp /
-- Renfort dont la pastille a déjà été achetée par le panneau d'amélioration ou le menu Équipe est marqué fait,
-- gratuitement (PadRules.MarkDonePads, rang du bouton sur sa ligne). Réveil seulement.
local function syncDonePads(player: Player, data: any): boolean
	-- DEC-166 : après le carnet, seule la plaque du 2e guichet (NewStartProgression.TailPad) est encore relue.
	local tail = NewStartProgression.TailPad(data.onboarding, NewStartLayout.IsOn())
	if not PadRules.IsActive(data.onboarding) and tail == nil then
		return false
	end
	local crew = if typeof(data.crew) == "table" then data.crew else {}
	local pads = PadRules.MarkDonePads(data.onboarding, function(spec: PadSpec): number?
		local target = spec.target or ""
		if spec.effect == "Step" and spec.line ~= nil then
			local id = UpgradeRules.FixtureIds[target] or UpgradeService.FirstOfKind(player, target)
			if id == nil then
				return nil
			end
			local lines = data.upgrades[UpgradeRules.KeyFor(id)]
			local steps = if typeof(lines) == "table" then lines[spec.line] else nil
			return if typeof(steps) == "number" then steps else 0
		elseif spec.effect == "LevelUp" then
			local id = UpgradeService.FirstOfKind(player, target)
			local level = if id then levelOf(data, id) else nil
			return if level then level - 1 else nil
		elseif spec.effect == "Renfort" and spec.post ~= nil then
			local record = crew[spec.post]
			if not CrewRules.IsHired(record) then
				return nil
			end
			return math.max(0, math.floor(record.traits.Extra or 0))
		end
		return nil
	end, os.time(), progression())
	if pads ~= nil and tail ~= nil then
		-- Réveil fini : rien d'autre que la plaque d'après le carnet n'est inscrit.
		local only = table.clone(data.onboarding.pads)
		only[tail.id] = pads[tail.id]
		pads = if only[tail.id] ~= nil then only else nil
	end
	if pads == nil then
		return false
	end
	local before = data.onboarding.pads
	setOnboarding(data, { pads = pads })
	-- Nouveau début, lot 2 : une pastille de l'arche achetée par la fiche (Welcome3) envoie ses clients comme la
	-- plaque l'aurait fait (VisitorService.SendPadSkiers : accueil en cours, une fois par plaque et par session ;
	-- différé : jamais au milieu d'un achat). QA 2026-12-11 : déplacé depuis syncHiredPads (plaques Hire seulement,
	-- et `player` hors de portée) où il ne partait jamais.
	for _, id in ArchRules.NewHintPads(before, pads, NewStartLayout.IsOn()) do
		task.defer(VisitorService.SendPadSkiers, player, id)
	end
	return true
end

-- Attributs du joueur et plaques montrées (PadRules.Shown : la courante + les suivantes, 3 au plus). Une plaque n'est
-- recréée que si son bouton, son rôle (courante / aperçu) ou sa place change.
-- QA O1 : pendant le Réveil, une plaque « Offert » dont l'objet a disparu est désinscrite (PadRules.LostGifts) ; jamais
-- pendant un achat en cours (l'inscription précède l'effet).
local function dropLostGifts(player: Player, data: any): boolean
	if buying[player] or not PadRules.IsActive(data.onboarding) then
		return false
	end
	local lost = PadRules.LostGifts(data.onboarding.pads, #data.station.slopes, #data.station.lifts)
	if #lost == 0 then
		return false
	end
	local pads = table.clone(data.onboarding.pads)
	for _, id in lost do
		pads[id] = nil
	end
	setOnboarding(data, { pads = pads })
	warn(`[Pad] {player.UserId} : plaque(s) offerte(s) sans objet, à reprendre : {table.concat(lost, ", ")}`)
	return true
end

local function publish(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data
	local lostChanged = dropLostGifts(player, data)
	local hiredChanged = syncHiredPads(data) or lostChanged
	if syncDonePads(player, data) or hiredChanged then
		PlayerDataService.MarkDirty(player)
		ProgressService.Refresh(player)
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
	end
	local onboarding = data.onboarding
	local config = progression()
	local visible = PadRules.Visible(onboarding, config)
	-- DEC-166 : après le carnet, la plaque du 2e guichet (NewStartProgression.TailPad) reste posée jusqu'à son achat.
	local tail = NewStartProgression.TailPad(onboarding, NewStartLayout.IsOn())
	if tail then
		visible = { Work = tail }
	end
	-- Nouvelle boucle du début, lot 1 (Features.HandsOnStart, éteint par défaut ; Play du 2026-12-17 : « impossible de
	-- prendre la première plaque ») : allumée pour ce joueur pendant le Réveil, AUCUNE plaque du Réveil ne lui est
	-- proposée (ni modèle au sol, ni aperçu, ni attribut PadsVisible : le client n'a ni invite ni consigne). Rien n'est
	-- acheté, effacé ni sauvegardé ; éteindre l'interrupteur les repose au prochain passage (2 s au plus).
	local handsOn = FeatureGate.IsOn("HandsOnStart", player) and PadRules.IsActive(onboarding)
	if handsOn then
		visible = {}
		tail = nil
	end
	player:SetAttribute(PATTR.Phase, PadRules.EffectivePhase(onboarding))
	player:SetAttribute(PATTR.PadsVisible, PadRules.VisibleAttribute(visible))
	-- Lot 3 (test Studio du 17/12 : la barre « Réveil 1 / 25 » apparaissait après l'achat de la piste au PC) : boucle
	-- à la main allumée, le compte AFFICHÉ reste 0 (aucune barre, aucun réveil d'un affichage de l'ancien début) ;
	-- la sauvegarde garde le vrai compte.
	player:SetAttribute(PATTR.PadsBought, if handsOn then 0 else PadRules.BoughtCount(onboarding, config))
	player:SetAttribute(PATTR.PadsTotal, PadRules.Total(config)) -- QA S1 (2026-12-10) : sans les plaques coupées
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		clearPlaques(player)
		return
	end
	local current = plaques[player] or {}
	plaques[player] = current
	local wanted: { [string]: { spec: PadSpec?, look: LookService.ShownLook?, preview: boolean, place: PadPlaces.PadPlace } } =
		{}
	-- Nouveau début, lot 2 (DEC-141 point 1) : Welcome2 à Welcome10 ne sont jamais posées au sol (suggestion sur
	-- l'arche : PadService.ArchHint, CounterService).
	local archHints = NewStartLayout.IsOn()
	for _, shown in if handsOn then {} else PadRules.Shown(onboarding, config) do
		if archHints and ArchRules.IsHintPad(shown.spec.id, true) then
			continue
		end
		-- Lot 4 : OpenTBar n'est jamais une plaque (accordé par la fin de la cinématique) ; avant lui, seules les
		-- plaques de EconomyNewStart.BeforeLift (piste, arche, café) existent.
		if not NewStartProgression.Placeable(shown.spec.id, onboarding.pads, archHints) then
			continue
		end
		local place = placeOf(data, shown.spec)
		if place then
			wanted[shown.spec.id] = { spec = shown.spec, preview = shown.preview, place = place }
		else
			warn(`[Pad] Place introuvable pour le bouton {shown.spec.id}`)
		end
	end
	if tail then
		local place = placeOf(data, tail)
		if place then
			wanted[tail.id] = { spec = tail, preview = false, place = place }
		else
			warn(`[Pad] Place introuvable pour le bouton {tail.id}`)
		end
	end
	-- DEC-056 : plaques d'apparence (vide pendant le Réveil et juste après le carnet, LookRules.IsOpen).
	for _, look in LookService.Shown(player) do
		wanted[look.offer.padId] = { look = look, preview = false, place = look.place }
	end
	for id, plaque in current do
		local want = wanted[id]
		if
			want == nil
			or want.preview ~= plaque.preview
			or placeKey(want.place) ~= plaque.key
			or plaque.model.Parent == nil
		then
			plaque.model:Destroy()
			current[id] = nil
		end
	end
	for id, want in wanted do
		local plaque = current[id]
		local spec, look = want.spec, want.look
		if plaque == nil then
			local model = if look
				then makeLookPlaque(player, index, look)
				elseif spec then makePlaque(player, index, spec, want.place, want.preview)
				else nil
			if model then
				plaque = { model = model, preview = want.preview, key = placeKey(want.place) }
				current[id] = plaque
			end
		end
		if plaque and not plaque.preview and spec then
			plaque.model:SetAttribute(PADATTR.Price, MultPrices.Floored(spec.price)) -- DEC-183 : plancher qui monte
			local condition = PadRules.Condition(spec, onboarding, data.stars)
			plaque.model:SetAttribute(PADATTR.Condition, condition)
			plaque.model:SetAttribute(PADATTR.State, if condition == "" then "Open" else "Locked")
		end
		if plaque and look then
			plaque.model:SetAttribute(PADATTR.Price, look.offer.price) -- DEC-183 : prix d'apparence au plancher (LookRules)
			updateLookEffect(player, plaque, look.offer)
		end
	end
end

-- Avant qu'un objet sorte de la neige SOUS la plaque (place "On" avec `exit`) : tout personnage à moins de `clear`
-- de la plaque est déplacé à la sortie, tourné vers l'extérieur (jamais coincé dans l'objet, ni refus OnAvatar).
-- Bâtiments sur emplacement : ConstructionService dégage lui-même l'emplacement (sortie du gabarit).
local function clearPlace(index: number, place: PadPlaces.PadPlace)
	local exit, clear = place.exit, place.clear
	local origin = ValleyService.GetOriginCFrame(index)
	if place.mode ~= "On" or exit == nil or clear == nil or origin == nil then
		return
	end
	local s = World.StudsPerMeter
	local ground = ValleyService.ToWorld(index, exit * s)
	if ground == nil then
		return
	end
	local away = exit - place.at
	local facing = origin:VectorToWorldSpace(Vector3.new(away.X, 0, away.Y))
	facing = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.new(0, 0, -1)
	local center = PadPlaces.Studs(place)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if character and root and root:IsA("BasePart") then
			local p = BuildGeometry.ToLocal(origin, root.Position)
			if (p - center).Magnitude < clear * s then
				local lift = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2 + 0.5
				local to = ground + Vector3.new(0, lift, 0)
				character:PivotTo(CFrame.lookAt(to, to + facing))
				MovementService.NoteTeleport(other) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
			end
		end
	end
end

-- ===== Effets =====

local function recordOnly(player: Player, price: number): (boolean, any)
	if price <= 0 then
		return true, nil
	end
	if EconomyService.TryDebit(player, price, "Pad") then
		return true, nil
	end
	return false, "Funds"
end

local function placeBuilding(player: Player, kind: string, spotName: string, price: number): (boolean, any)
	local spec = Buildings.Specs[kind]
	if spec and spec.placement == "Spot" then
		-- B6 : `spot` du bouton = identifiant d'emplacement (Rental_A, Groomer_A ; anciennes places retirées).
		local placed, refused = ConstructionService.PlaceAtSpotForPad(player, kind, spotName, price)
		return placed, refused
	end
	local spot = NewStartLayout.Spot(spotName)
	if spot == nil then
		warn(`[Pad] Emplacement inconnu : {spotName}`)
		return false, "Invalid"
	end
	local p = studs(spot)
	local ok, refusal = ConstructionService.PlaceForPad(player, kind, p.X, p.Y, spot.rot, price)
	return ok, refusal
end

local function build(player: Player, data: any, spec: PadSpec): (boolean, any)
	local target = spec.target or ""
	local price = spec.price
	if target == "Slope" then
		-- Nouveau début (lot 1) : fin de la piste conseillée en (4 ; 8) au lieu de (18 ; 15) (croisait la ligne du téléski).
		local guide = NewStartLayout.GuideSlopeStuds(World.StudsPerMeter)
		-- Forme choisie au PC (BuyForPc seulement, points reconstruits par le serveur) : lue une fois, puis oubliée.
		local shaped = pcSlopeFlat[player]
		pcSlopeFlat[player] = nil
		local ok, refusal = SlopeService.PlaceForPad(player, shaped or SlopeRules.ToFlat(guide), price)
		return ok, refusal
	elseif target == "TBar" then
		local index = ValleyService.GetValleyIndex(player)
		local slope = data.station.slopes[1]
		if index == nil or slope == nil then
			return false, "NoSlope"
		end
		local bottom, top
		local fixedBottom, fixedTop = NewStartLayout.LiftLine()
		if fixedBottom and fixedTop then
			-- Nouveau début (lot 1) : ligne FIXE de Config/NewStart (gare aval sur l'axe), contrôlée comme toute pose par
			-- LiftService.PlaceForPad (zones Lift du nouveau début, liaison à la piste, longueur).
			if FeatureGate.IsOn("HandsOnStart", player) then
				-- Storyboard du 17/12, boucle du début seulement : « petite verte », ligne raccourcie (Config
				-- HandsOnStart.LiftTopShare) si la 1re piste y est reliée ; sinon la ligne entière, comme avant.
				local s = World.StudsPerMeter
				local inMeters = table.create(#slope.points)
				for index, point in slope.points do
					inMeters[index] = point / s
				end
				fixedTop = HandsOnTrack.LiftTop(
					inMeters,
					fixedBottom,
					fixedTop,
					HandsOnStart.LiftTopShare,
					Economy.Lift.MinLength,
					Economy.Slope.StationReach - 1 -- 1 m de marge : les gares sont arrondies à la pose
				)
			end
			bottom, top = fixedBottom * World.StudsPerMeter, fixedTop * World.StudsPerMeter
		else
			bottom, top = LiftRules.Suggest({
				zones = ValleyService.GetZones(index, "Lift"),
				liftCount = #data.station.lifts,
				slopes = data.station.slopes,
				heightAt = ValleyTemplate.HeightFn(World.StudsPerMeter),
				balance = nil,
				allowSwap = true,
				checkReach = false,
			}, slope.points[1], slope.points[#slope.points])
		end
		if bottom == nil or top == nil then
			return false, "NotLinked"
		end
		local ok, refusal = LiftService.PlaceForPad(player, bottom, top, price)
		return ok, refusal
	elseif target == "Cafe" then
		local ok, refusal = HeritageService.RepairForPad(player, "Buvette", price)
		return ok, refusal
	end
	local kind = KIND_ALIAS[target] or target
	if Buildings.Specs[kind] ~= nil then
		return placeBuilding(player, kind, spec.spot, price)
	end
	return recordOnly(player, price)
end

local function objectIdFor(player: Player, kind: string): number?
	return UpgradeRules.FixtureIds[kind] or UpgradeService.FirstOfKind(player, kind)
end

local function applyEffect(player: Player, data: any, spec: PadSpec): (boolean, any)
	local effect = spec.effect
	if effect == "Build" or effect == "Decor" then
		return build(player, data, spec)
	elseif effect == "Step" then
		local id = objectIdFor(player, spec.target or "")
		if id == nil or spec.line == nil then
			return false, "Invalid"
		end
		local ok, refusal = UpgradeService.BuyStep(player, id, spec.line :: string, spec.price)
		return ok, refusal
	elseif effect == "LevelUp" then
		local id = UpgradeService.FirstOfKind(player, spec.target or "")
		if id == nil then
			return false, "Invalid"
		end
		local ok, refusal = ConstructionService.UpgradeForPad(player, id, spec.price)
		return ok, refusal
	elseif effect == "Hire" and spec.post then
		local ok, refusal = CrewService.Hire(player, spec.post, spec.price)
		return ok, refusal
	elseif effect == "Renfort" and spec.post then
		local ok, refusal = CrewService.Train(player, spec.post, "Extra", spec.price)
		return ok, refusal
	elseif effect == "Notebook" then
		return recordOnly(player, spec.price)
	end
	return false, "Invalid"
end

-- ===== Remote =====

-- `priceOverride` : prix imposé par le SERVEUR à la place de celui de la plaque (PadService.BuyForPc seulement).
local function buy(
	player: Player,
	padId: string,
	skipReach: boolean?,
	priceOverride: number?
): (boolean, any, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil
	end
	local data = profile.Data
	-- DEC-056 : plaque d'apparence (identifiant « Look_… », jamais un bouton du Réveil).
	if LookRules.IsPadId(padId) then
		local bought, failure, price, lookXp = LookService.Buy(player, padId, skipReach)
		if bought then
			publish(player)
			Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
		end
		return bought, failure, price, lookXp
	end
	-- Grand chalet : plaque « Summit_<bloc>_<A|B> » (SummitService : mêmes contrôles que la Remote SummitBuy).
	if SummitRules.IsPadId(padId) then
		local bought, failure, price, summitXp = SummitService.BuyPad(player, padId, skipReach)
		return bought, failure, price, summitXp
	end
	-- Village : plaque « Village_<n>_<A|B> » (VillageService : état avant argent, distance mesurée par le serveur).
	if VillageRules.IsPadId(padId) then
		local bought, failure, price, villageXp = VillageService.BuyPad(player, padId, skipReach)
		return bought, failure, price, villageXp
	end
	-- Chalets 2 et 3 (DEC-092) : plaque « Refuge_<n> » / « Lake_<n> » (AfterChaletService : état avant argent, distance
	-- serveur, ordre et déblocage par AfterChaletRules.CheckBuy).
	if AfterChaletRules.IsPadId(padId) then
		local bought, failure, price, afterXp = AfterChaletService.BuyPad(player, padId, skipReach)
		return bought, failure, price, afterXp
	end
	-- Contenu V1 (lot V1-2) : plaque « V1_<plaque>_<A|B|C> » (V1Service : état avant argent, distance serveur).
	if V1Rules.IsPadId(padId) then
		local bought, failure, price, v1Xp = V1Service.BuyPad(player, padId, skipReach)
		return bought, failure, price, v1Xp
	end
	-- Pastille déjà achetée par le panneau d'amélioration : bouton marqué fait (gratuit) AVANT le contrôle, réponse
	-- « Owned » au lieu de « Cap » (bug du 2026-12-08) ; la plaque suivante apparaît.
	if syncDonePads(player, data) then
		PlayerDataService.MarkDirty(player)
		ProgressService.Refresh(player)
		publish(player)
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
	end
	-- DEC-166 : PadRules.CanBuy, plus la plaque du 2e guichet après le carnet (NewStartProgression.CanBuy).
	local ok, refusal, listedSpec =
		NewStartProgression.CanBuy(padId, data.onboarding, data.stars, NewStartLayout.IsOn())
	if not ok or listedSpec == nil then
		return false, refusal, if listedSpec then MultPrices.Floored(listedSpec.price) else nil, nil
	end
	-- DEC-183 : plaque restée derrière (2e guichet...) : jamais sous le prix du niveau actuel (plancher du joueur).
	local spec = table.clone(listedSpec)
	spec.price = MultPrices.Floored(listedSpec.price)
	if priceOverride ~= nil then
		spec.price = priceOverride
	end
	-- Lot 4 : OpenTBar est ACCORDÉ par la fin de la cinématique (PadService.GrantLift), jamais acheté, même en Studio ;
	-- avant lui, seules les plaques d'avant le téléski s'achètent (la voie Small attend aussi).
	if not NewStartProgression.Placeable(padId, data.onboarding.pads, NewStartLayout.IsOn()) then
		return false, "Locked", spec.price, nil
	end
	-- Lot 2 : plaque Hint de l'arche (aucune plaque au sol) achetée par la fiche, pas par PadBuy ; MET_Debug
	-- (skipReach) garde le raccourci « PadsUntil » pour les essais.
	if skipReach ~= true and ArchRules.IsHintPad(padId, NewStartLayout.IsOn()) then
		return false, "Locked", spec.price, nil
	end
	local place = placeOf(data, spec)
	if place == nil then
		return false, "Invalid", spec.price, nil
	end
	local here = ValleyService.GetCharacterLocal(player)
	local plate = PadPlaces.Studs(place)
	if skipReach ~= true and (here == nil or (here - plate).Magnitude > PAD_REACH) then
		return false, "TooFar", spec.price, nil
	end
	if data.cents < spec.price then
		return false, "Funds", spec.price, nil
	end
	-- L'objet va sortir de la neige sous la plaque : personnages déplacés hors de son emprise d'abord.
	local index = ValleyService.GetValleyIndex(player)
	if index ~= nil and (spec.effect == "Build" or spec.effect == "Decor") then
		clearPlace(index, place)
	end
	-- État avant argent : bouton inscrit, retiré si l'effet (qui débite) échoue.
	local pads = table.clone(data.onboarding.pads)
	pads[padId] = os.time()
	local marked = setOnboarding(data, { pads = pads })
	buying[player] = true
	local okEffect, applied, failure = pcall(applyEffect, player, data, spec)
	buying[player] = nil
	if not okEffect then
		warn(`[Pad] effet de {padId} en erreur : {applied}`)
		applied, failure = false, "Invalid"
	end
	if not applied then
		if data.onboarding == marked then
			local restored = table.clone(pads)
			restored[padId] = nil
			setOnboarding(data, { pads = restored })
		end
		return false, failure or "Invalid", spec.price, nil
	end
	local xp = 0
	if spec.lane == "Small" then
		xp += ProgressService.AwardFixed(player, "SmallPad")
	end
	xp += ProgressService.Refresh(player)
	if spec.effect == "Notebook" then
		setOnboarding(data, { phase = "FreeBuild" })
		-- Créateur, 2026-12-11 (CALENDRIER_CADEAUX §11.2 option C) : Fête du 1er cadeau lancée à l'achat du carnet, si
		-- elle attendait (DailyGiftService). Sous pcall : le carnet reste acheté quoi qu'il arrive.
		local partyOk, partyErr = pcall(DailyGiftService.OnNotebookBought, player)
		if not partyOk then
			warn(`[Pad] Fête du carnet en erreur : {partyErr}`)
		end
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "FreeBuildUnlocked" })
		print(`[Pad] {player.UserId} ouvre le carnet d'Émile : construction par emplacements (DEC-048)`)
	end
	PlayerDataService.MarkDirty(player)
	publish(player)
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
	-- v1.4 (§14) : client envoyé par la plaque (Welcome3) pendant l'accueil ; achat déjà payé et inscrit ici.
	VisitorService.SendPadSkiers(player, padId)
	NewStartService.OnPadBought(player, padId) -- nouveau début (lot 1) : café réparé
	-- Lot 4 / DEC-145 : nouveau début : la cinématique a déjà joué (réparation du téléski proposée après le café, avant
	-- OpenTBar) : TBar6 / TBar8 ne sont que des pastilles du téléski (aucune réparation en attente, aucun préchargement).
	if NewStartLayout.IsOn() then
		HeritageCinematic.RefreshPending(player) -- café acheté : grand bouton de la réparation proposé tout de suite
	end
	if
		(padId == HeritageLiftRules.RepairPad or padId == HeritageLiftRules.PreparePad) and not NewStartLayout.IsOn()
	then
		-- U1 (DEC-110 technique 1) : la plaque 3/3 « Gare » met la réparation EN ATTENTE (le joueur serre le dernier
		-- boulon : HeritageCinematic.Repair restaure alors le téléski, puis la cinématique) ; la 2/3 précharge.
		HeritageCinematic.OnPadBought(player, padId)
	elseif padId == HeritageLiftRules.RepairPad then
		-- Lot 4 : « L'héritage » déjà vue : la plaque 3/3 suffit à restaurer le téléski de Steve (HeritageLiftRules).
		LiftService.RefreshHeritage(player)
	end
	return true, nil, spec.price, xp
end

-- Nouveau début, lot 4 : téléski ACCORDÉ (OpenTBar, 0 €) à la fin de la cinématique « L'héritage » (décision du
-- serveur : NewStartService.LiftGrantDue). Même effet que la plaque (ligne fixe, LiftService.PlaceForPad), même
-- inscription « état avant argent » ; jamais par la Remote. Refus : "Off", "NotLoaded", "NotOwner", "Phase", "Owned",
-- "Busy", ou celui de l'effet ("NoSlope"… : nouvel essai par NewStartService).
function PadService.GrantLift(player: Player): (boolean, string?)
	if not NewStartLayout.IsOn() then
		return false, "Off"
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner"
	end
	local data = profile.Data
	if not PadRules.IsActive(data.onboarding) then
		return false, "Phase"
	end
	local padId = NewStartProgression.GrantPad
	if data.onboarding.pads[padId] ~= nil then
		return false, "Owned"
	end
	if buying[player] then
		return false, "Busy"
	end
	local spec = PadRules.Spec(padId, progression())
	if spec == nil then
		return false, "Invalid"
	end
	local pads = table.clone(data.onboarding.pads)
	pads[padId] = os.time()
	if #data.station.lifts > 0 then
		-- Remontée déjà posée (profil d'avant le drapeau, menu Construire) : bouton marqué fait, aucune 2e ligne.
		setOnboarding(data, { pads = pads })
		PlayerDataService.MarkDirty(player)
		publish(player)
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
		return true, nil
	end
	local place = placeOf(data, spec)
	if place then
		clearPlace(index, place) -- la gare aval sort de la neige : personne coincé dedans
	end
	local marked = setOnboarding(data, { pads = pads })
	buying[player] = true
	local okEffect, applied, failure = pcall(applyEffect, player, data, spec)
	buying[player] = nil
	if not okEffect then
		warn(`[Pad] téléski accordé en erreur : {applied}`)
		applied, failure = false, "Invalid"
	end
	if not applied then
		if data.onboarding == marked then
			local restored = table.clone(data.onboarding.pads)
			restored[padId] = nil
			setOnboarding(data, { pads = restored })
		end
		return false, if typeof(failure) == "string" then failure else "Invalid"
	end
	ProgressService.Refresh(player)
	PlayerDataService.MarkDirty(player)
	publish(player)
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
	print(`[Pad] {player.UserId} : téléski accordé à la fin de « L'héritage » (OpenTBar)`)
	HeritageCinematic.RefreshPending(player)
	return true, nil
end

local function onPadBuy(player: Player, padIdArg: unknown)
	local padId = padIdArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	-- Nouvelle boucle du début, lot 1 (2026-12-17, Features.HandsOnStart, éteint par défaut) : allumée pour ce joueur,
	-- les plaques du Réveil ne sont plus proposées (publish) ; une demande qui arriverait quand même est ignorée, sans
	-- message (rien n'est acheté ni supprimé).
	if FeatureGate.IsOn("HandsOnStart", player) and PadService.IsAwakening(player) then
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : toutes les plaques (Réveil, apparence, grand chalet, village, chalets 2 et 3, V1)
	-- mesurent la distance sur une position fiable ; attente courte après un déplacement, AVANT la cadence.
	if not MovementService.WaitPositionTrusted(player) then
		Net.FireClient(
			Network.Names.ActionResult,
			player,
			{ action = "PadBuy", ok = false, error = "TooFar", padId = padId } :: ClientContract.ActionResult
		)
		return
	end
	local now = os.clock()
	local last = lastBuyAt[player]
	if last ~= nil and now - last < MIN_BUY_INTERVAL then
		return -- trop tôt après un achat : ignoré, sans réponse (le client relâche son attente après 2,5 s)
	end
	local freshBefore = ProgressService.FreshCount(player)
	local ok, refusal, cost, xp = buy(player, padId)
	if ok then
		lastBuyAt[player] = now
		-- Lot G1 : plaque payante, quelle qu'elle soit (QUETES_V2 QJ13). QA G1 M1 : seule la plaque d'apparence d'un OBJET
		-- est remboursée (avec l'objet démoli) ; elle ne compte que si elle a fait monter un record. Les boutons du Réveil
		-- (achetés une fois), le village, le grand chalet, V1 et les chalets 2 et 3 ne sont jamais remboursés.
		local _, _, lookObject = LookRules.ParsePadId(padId)
		PlayEvents.PadBought(
			player,
			cost,
			QuestRules.CountsPurchase(lookObject ~= nil, freshBefore, ProgressService.FreshCount(player))
		)
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "PadBuy",
			ok = ok,
			error = refusal,
			cost = cost,
			padId = padId,
			xp = xp,
		} :: ClientContract.ActionResult
	)
end

-- Nouvelle boucle du début, lot 3 (2026-12-17, Features.HandsOnStart éteint par défaut) : l'achat de l'ordinateur
-- (Services/HandsOnService) passe par le MÊME chemin que la plaque `padId` (mêmes contrôles, même inscription « état
-- avant argent », même effet, mêmes champs sauvegardés par le code existant), avec le prix du PC, décidé par le
-- serveur (Config/HandsOnStart), à la place de celui de la plaque. Jamais par une Remote ; la distance à la plaque
-- n'est pas mesurée (HandsOnService a déjà mesuré la distance au PC). Refusé "Off" si l'interrupteur est éteint pour
-- ce joueur ou si le prix n'est pas un entier positif ou nul (0 = offert : la 1re piste, « Cadeau de Marcel »).
function PadService.BuyForPc(
	player: Player,
	padId: string,
	price: number,
	slopeFlat: { number }?
): (boolean, any, number?)
	if not FeatureGate.IsOn("HandsOnStart", player) then
		return false, "Off", nil
	end
	if typeof(price) ~= "number" or price ~= price or price < 0 or price ~= math.floor(price) or price > 1e9 then
		return false, "Off", nil
	end
	local freshBefore = ProgressService.FreshCount(player)
	-- `slopeFlat` (HandsOnService, interrupteur « HandsOnShapes ») : points de la forme choisie, construits par le
	-- serveur ; SlopeService les contrôle comme tout tracé (SlopeRules.Check). Absent : tracé conseillé, comme avant.
	pcSlopeFlat[player] = slopeFlat
	local ok, refusal, cost = buy(player, padId, true, price)
	pcSlopeFlat[player] = nil
	if ok then
		lastBuyAt[player] = os.clock()
		PlayEvents.PadBought(
			player,
			cost,
			QuestRules.CountsPurchase(false, freshBefore, ProgressService.FreshCount(player))
		)
	end
	return ok, refusal, cost
end

-- ===== Studio (MET_Debug PadsUntil) =====

-- Prochain bouton du parcours : parmi les boutons visibles et ouverts, le premier dans l'ordre de la Config (l'ordre
-- du parcours conseillé). Sinon (nil, raison) : "Phase" (Réveil fini), "NotLoaded", ou la condition du premier
-- bouton visible ("Stars2", "Requires"), "None" s'il n'y a plus rien.
-- Lot 2 (contrat Types/NewStart.UpgradeHint) : suggestion de l'arche quand la plaque COURANTE de la voie Work est
-- une plaque Hint (Welcome2 à Welcome10, nouveau début allumé, Réveil) ; nil sinon. Lu par CounterService (attributs
-- Hint* du modèle de l'arche, 1 fois par seconde).
function PadService.ArchHint(player: Player): { pad: string, line: string, step: number, cents: number, state: string }?
	if not NewStartLayout.IsOn() then
		return nil
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	if not PadRules.IsActive(data.onboarding) then
		return nil
	end
	local work = PadRules.Visible(data.onboarding, progression()).Work
	if work == nil or not ArchRules.IsHintPad(work.id, true) then
		return nil
	end
	local level = ArchRules.LevelOfPad(work.id)
	local step: number? = nil
	for _, entry in NewStart.Arch.levels do
		if entry.level == level then
			step = entry.step
		end
	end
	if step == nil or work.line == nil then
		return nil
	end
	return {
		pad = work.id,
		line = work.line,
		step = step,
		cents = work.price,
		state = ArchRules.HintState(work.price, data.cents),
	}
end

function PadService.NextForDebug(player: Player): (PadSpec?, string?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, "NotLoaded"
	end
	local data = profile.Data
	if not PadRules.IsActive(data.onboarding) then
		-- DEC-166 : après le carnet, le 2e guichet (MET_Debug PadsUntil SecondCounter).
		local tail = NewStartProgression.TailPad(data.onboarding, NewStartLayout.IsOn())
		if tail == nil then
			return nil, "Phase"
		end
		local condition = PadRules.Condition(tail, data.onboarding, data.stars)
		return if condition == "" then tail else nil, if condition == "" then nil else condition
	end
	local config = progression()
	local on = NewStartLayout.IsOn()
	local visible = PadRules.Visible(data.onboarding, config)
	local blocked: string? = nil
	for _, spec in config.Pads do
		-- Lot 4 : OpenTBar reste proposé (BuyForDebug l'accorde) ; les autres plaques attendent le téléski.
		local allowed = NewStartProgression.Placeable(spec.id, data.onboarding.pads, on)
			or NewStartProgression.IsGrantPad(spec.id, on)
		if allowed and (visible :: any)[spec.lane] == spec then
			local condition = PadRules.Condition(spec, data.onboarding, data.stars)
			if condition == "" then
				return spec, nil
			end
			blocked = blocked or condition
		end
	end
	return nil, blocked or "None"
end

-- Achat d'un bouton comme PadBuy, SANS contrôle de portée ni intervalle (Studio seulement : refus "Studio" ailleurs).
-- Mêmes règles sinon (Réveil, bouton visible et ouvert, prix de la Config, état avant argent, XP, événements).
function PadService.BuyForDebug(player: Player, padId: string): (boolean, any, number?)
	if not RunService:IsStudio() then
		return false, "Studio", nil
	end
	local ok: boolean, refusal: any, cost: number?
	if NewStartProgression.IsGrantPad(padId, NewStartLayout.IsOn()) then
		-- Lot 4 : raccourci d'essai (PadsUntil) : téléski accordé sans attendre la fin de la cinématique.
		ok, refusal = PadService.GrantLift(player)
		cost = 0
	else
		ok, refusal, cost = buy(player, padId, true)
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{ action = "PadBuy", ok = ok, error = refusal, cost = cost, padId = padId } :: ClientContract.ActionResult
	)
	return ok, refusal, cost
end

function PadService.Init() end

-- Premier lancement (Play du 2026-12-10 : 232 studs de neige vide jusqu'à la 1re plaque) : tant que l'ouverture n'est
-- pas vue (« déjà vu » Arrival absent), ValleyService fait apparaître le personnage près de la plaque de chantier
-- courante (Config/StartKit.ArrivalSpawnStuds). Lecture seule du profil.
local function arrivalPlate(player: Player, _index: number): Vector2?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	local seen = data.cinematicsSeen
	if typeof(seen) ~= "table" or CinematicRules.IsSeenValue(seen[ARRIVAL_SEEN_ID]) then
		return nil
	end
	local work = (PadRules.Visible(data.onboarding, progression()) :: any).Work :: PadSpec?
	if work == nil then
		return nil
	end
	local place = placeOf(data, work)
	return if place then PadPlaces.Studs(place) else nil
end

local liftWaitSaid: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function PadService.Start()
	Net.OnServerEvent(Network.Names.PadBuy, RefonteRequests.Validators.PadBuy, onPadBuy)
	ValleyService.SetArrivalPlate(arrivalPlate)
	-- Lot 4 : téléski accordé à la fin de la cinématique (NewStartService décide, PadService pose).
	NewStartService.LiftGrantDue:Connect(function(player: Player)
		local ok, granted, why = pcall(PadService.GrantLift, player)
		if not ok then
			warn(`[Pad] accord du téléski : {granted}`)
		elseif not granted and why == "NoSlope" and FeatureGate.IsOn("HandsOnStart", player) then
			-- Nouvelle boucle du début : le téléski attend NORMALEMENT la piste (posée au PC après la réparation).
			-- Une ligne d'information au plus par joueur, pas un avertissement toutes les 2 s.
			if not liftWaitSaid[player] then
				liftWaitSaid[player] = true
				print(`[Pad] {player.UserId} : téléski réparé, accordé dès que la piste sera posée`)
			end
		elseif not granted and why ~= "Owned" and why ~= "Off" then
			warn(`[Pad] {player.UserId} : téléski pas encore accordé ({why}), nouvel essai`)
		end
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
	end)
	-- Nouvelle boucle du début, lot 1 : interrupteur allumé ou éteint pour un joueur (MET_Debug) -> plaques revues tout de suite.
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == "HandsOnStart" and player.Parent ~= nil then
			local ok, err = pcall(publish, player)
			if not ok then
				warn(`[Pad] {err}`)
			end
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		clearPlaques(player)
		publish(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		clearPlaques(player)
	end)
	-- Pastille achetée par le panneau d'amélioration pendant le Réveil : son bouton est marqué fait tout de suite
	-- (syncDonePads dans publish), sans attendre la relecture de 2 s. Différé : jamais au milieu d'un achat.
	UpgradeService.StepsChanged:Connect(function(player: Player)
		task.defer(function()
			local ok, err = pcall(publish, player)
			if not ok then
				warn(`[Pad] {err}`)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		clearPlaques(player)
		lastBuyAt[player] = nil
		buying[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player)
		end
	end
	-- Conditions (étoiles) : relues toutes les 2 s (attributs écrits seulement s'ils changent : Roblox l'ignore sinon).
	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(publish, player)
				if not ok then
					warn(`[Pad] {err}`)
				end
			end
		end
	end)
end

return PadService
