--!strict
-- BeautyService : note de beauté de chaque station (3 lieux et station), recalculée par le serveur à chaque pose, démolition ou reconstruction ; objectif « Station de carte postale ». Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.3 §10.3, §10.5, critères §10.8 n° 6 à 8 et 15 ; DEC-027 point 1) :
-- - AUTORITÉ SERVEUR : la beauté est calculée ici à partir de la station sauvegardée (ConstructionService et
--   LiftService) avec BeautyRules (pur, testé). Aucune Remote : le client ne l'envoie jamais (une valeur forgée
--   n'a aucun point d'entrée) ; il la lit dans les attributs du Player (affichage seulement).
-- - Lieux : "Base" = point de la zone des bâtiments le plus proche de la gare aval du téléski valide (GDD v1.4
--   §10.3, Beauty.BaseAnchor, BeautyRules.BaseAnchorPoint), "Rental" / "Cafe" = centre du bâtiment. Un lieu absent
--   vaut 0. Station en quarantaine de reconstruction (ConstructionService.IsInMaintenance) : bâtiments ignorés.
-- - Tranche B (GDD v1.3 §10.4, critère 10) : « touche personnelle » = +Beauty.CustomColorPoints au lieu dont le
--   bâtiment (location, café) ou la gare aval (téléski) a au moins une couleur de la palette (CustomizeRules.
--   IsCustomized, lu dans la station sauvegardée) ; une fois par lieu. Les couleurs des décorations n'ont aucun effet.
-- - Recalcul sur ConstructionService.BuildingsChanged et LiftService.LiftsChanged (pose, démolition, amélioration,
--   reconstruction, reset), et au chargement du profil. Coût : quelques dizaines de décorations x 3 lieux.
-- - DEC-056 (paliers visuels) : +Looks.BeautyPerVersion par version au-dessus de 1 de chaque objet, au lieu de l'objet
--   (LookRules.BeautyItems, BeautyRules.LookBonus ; un genre de décor une fois par lieu), plafond du lieu inchangé ;
--   versions lues dans le champ `upgrades` du profil (jamais une valeur du client). LookService appelle Recompute
--   après un achat.
-- - Aucune écriture du profil ni d'argent ici. L'objectif StationBeauty (PostcardStation) est validé par
--   ObjectiveService.Complete (récompense OBJET : le droit de repère est accordé par ConstructionService).
--
-- API publique (serveur seulement) :
--   BeautyService.BeautyChanged : Signal<(Player, number stationBeauty)>
--   BeautyService.Get(player): BeautyRules.BeautyResult   -- dernière valeur calculée (zéros si inconnue)
--   BeautyService.GetStation(player): number               -- beauté de la station 0..100
--   BeautyService.GetPlace(player, place): number          -- beauté d'un lieu 0..100
--   BeautyService.Recompute(player): BeautyRules.BeautyResult?
--   BeautyService.SetDecorProvider(fn)                      -- DEC-098 : décors des emplacements (StationModelService)
--   BeautyService.SetVillageBeauty(player, points, level?)  -- VillageService : beauté et meilleur niveau du village
--   BeautyService.GetTiers(player): { [lieu]: PlaceTier }?  -- DEC-087 : paliers (Types/Beauty)
--   BeautyService.GetTierPoints(player): { [lieu]: number }? -- DEC-087 : clients en plus sur 100 (VisitorService)
--   BeautyService.Revision(player): number                  -- QA M4 : compteur de recalculs (cache des plaques Look_*)
--   BeautyService.LookEffect(player, offer): (lieu, palier) -- QA M4 : lieu de l'objet et palier ouvert par l'achat
-- Attributs Player : StationBeauty, BeautyBase, BeautyRental, BeautyCafe, BeautyVillage (ClientContract.PlayerAttributes).
-- Village de montagne (VILLAGE.md §5.3) : BeautyRules.WithVillage ajoute la beauté du village à celle de la station.
-- DEC-087 (paliers de beauté, BEAUTE_QUI_RAPPORTE §2, contrat Types/Beauty) : après chaque recalcul, palier de chaque lieu
--   (Base, Rental, Cafe, Village) : seuils Beauty.Tiers ; Superbe / Carte postale demandent un « bâtiment du lieu » en
--   version 2 / 3 (objet ou installation fixe, LookRules.BeautyItems, rattaché comme une décoration : BeautyRules.
--   PlaceVersions) ; village : un commerce au niveau 2 / 3 (niveau poussé par VillageService.SetVillageBeauty). Rien de
--   sauvegardé (tout se recalcule au chargement). Attributs BeautyTier<Lieu> et BeautyNeed<Lieu> ; ProgressEvent
--   « BeautyTier » (place, count = palier, points) au GAIN d'un palier en jeu seulement (jamais au premier calcul).
--   BeautyService.GetTierPoints(player) : clients en plus sur 100 par lieu, lus par VisitorService chaque seconde.
-- Relecture QA (docs/reports/qa-beaute-village-2026-12-09.md) :
-- - M1 : aucune bannière tant que la station de la session n'est pas restaurée (BeautyRules.TierSettled : 1re beauté du
--   village reçue, remontées mesurées, hors quarantaine, ou TierSettleSeconds après ProfileLoaded) ; le calcul qui
--   pose la base est muet ; un recalcul est programmé à la fin du délai de grâce. L'ordre de démarrage des services
--   (Lifecycle, alphabétique) n'a donc plus d'effet sur les bannières.
-- - m1 : attributs BeautyVersion<Lieu> (PlaceTier.version) pour l'aperçu de pose du client.
-- - M4 : LookEffect (lieu et palier ouvert par une plaque d'apparence, BeautyRules.LookOpens) ; Revision sert de clé
--   de cache à PadService (attributs LookPlace / LookOpensTier relus seulement après un recalcul).
-- - v0.2 M3 / M5 : borne du village dans la station et bâtiments attitrés, dans BeautyRules (WithVillage, PlaceOfLook).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BeautyRules = require(Shared.Utilities.BeautyRules)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Features = require(Shared.Config.Features)
local LookRules = require(Shared.Utilities.LookRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)

local ConstructionService = require(script.Parent.ConstructionService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ValleyService = require(script.Parent.ValleyService)

type BeautyResult = BeautyRules.BeautyResult
type PlaceTier = BeautyRules.PlaceTier

local PATTR = ClientContract.PlayerAttributes
local PLACE_ATTRIBUTES: { [string]: string } = table.freeze({
	Base = PATTR.BeautyBase,
	Rental = PATTR.BeautyRental,
	Cafe = PATTR.BeautyCafe,
})
-- DEC-087 : palier et version manquante de chaque lieu à palier.
local TIER_ATTRIBUTES: { [string]: string } = table.freeze({
	Base = PATTR.BeautyTierBase,
	Rental = PATTR.BeautyTierRental,
	Cafe = PATTR.BeautyTierCafe,
	Village = PATTR.BeautyTierVillage,
})
local NEED_ATTRIBUTES: { [string]: string } = table.freeze({
	Base = PATTR.BeautyNeedBase,
	Rental = PATTR.BeautyNeedRental,
	Cafe = PATTR.BeautyNeedCafe,
	Village = PATTR.BeautyNeedVillage,
})
-- QA m1 : version du meilleur bâtiment de chaque lieu (village : niveau du meilleur commerce).
local VERSION_ATTRIBUTES: { [string]: string } = table.freeze({
	Base = PATTR.BeautyVersionBase,
	Rental = PATTR.BeautyVersionRental,
	Cafe = PATTR.BeautyVersionCafe,
	Village = PATTR.BeautyVersionVillage,
})

local BeautyService = {}

BeautyService.BeautyChanged = Signal.new() :: Signal.Signal<Player, number>

local results: { [Player]: BeautyResult } = {}
local villagePoints: { [Player]: number } = {} -- village de montagne (VillageService.SetVillageBeauty), lot 2
local villageLevels: { [Player]: number } = {} -- DEC-087 : niveau du meilleur commerce du village (0..3)
local tiersOf: { [Player]: { [string]: PlaceTier } } = {} -- DEC-087 : paliers de la dernière valeur calculée
local tierEnvs: { [Player]: { [string]: number } } = {} -- DEC-087 : points par lieu (nil : aucun palier)
local loadedAt: { [Player]: number } = {} -- QA M1 : os.clock() du chargement du profil
local settled: { [Player]: boolean } = {} -- QA M1 : base de la session posée (bannières permises ensuite)
local revisions: { [Player]: number } = {} -- QA M4 : recalculs faits (clé de cache des plaques Look_*)

local function emptyResult(): BeautyResult
	local places: { [string]: number } = {}
	local assigned: { [string]: { string } } = {}
	for _, place in BeautyRules.Places do
		places[place] = 0
		assigned[place] = {}
	end
	return { places = places, station = 0, assigned = assigned }
end

-- Lieux existants et décorations, lus dans l'état serveur (jamais dans une requête du client). 3e valeur (QA M1) :
-- remontées du profil pas encore mesurées (vallée pas encore reconstruite).
-- Modèles de station (DEC-098) : décors posés sur les emplacements du modèle adopté (genre de base, position locale en
-- studs), remis par StationModelService.Start ; nil tant que le drapeau StationModels est éteint pour ce joueur.
local decorProvider: ((player: Player) -> { BeautyRules.DecorInput }?)? = nil

function BeautyService.SetDecorProvider(provider: (player: Player) -> { BeautyRules.DecorInput }?)
	decorProvider = provider
end

local function gather(player: Player): ({ BeautyRules.DecorInput }, { BeautyRules.PlaceAnchor }, number)
	local decorations: { BeautyRules.DecorInput } = {}
	local anchors: { BeautyRules.PlaceAnchor } = {}
	-- Pied des pistes : gare aval du (premier) téléski mesuré, mesurée depuis le point de la zone des bâtiments le
	-- plus proche (GDD v1.4 §10.3, Beauty.BaseAnchor). Lot 2 : le téléski d'abord ; sans téléski valide, la première
	-- remontée valide (télésiège).
	local index = ValleyService.GetValleyIndex(player)
	local zones = if index then ValleyService.GetZones(index, "Building") else nil
	local base: LiftService.LiftSummary? = nil
	local pending = 0
	for _, lift in LiftService.Describe(player) or {} do
		if lift.lengthMeters == nil then
			pending += 1
		end
		if lift.lengthMeters ~= nil and (base == nil or (lift.kind == "TBar" and base.kind ~= "TBar")) then
			base = lift
		end
	end
	if base then
		table.insert(anchors, {
			place = "Base",
			position = BeautyRules.BaseAnchorPoint(base.bottom, zones),
			customized = CustomizeRules.IsCustomized(base.colors),
		})
	end
	if ConstructionService.IsInMaintenance(player) then
		return decorations, anchors, pending
	end
	for _, record in ConstructionService.GetBuildings(player) or {} do
		local spec = Buildings.Specs[record.kind]
		if spec == nil then
			continue
		end
		if record.kind == "Rental" or record.kind == "Cafe" then
			table.insert(anchors, {
				place = record.kind,
				position = Vector2.new(record.x, record.z),
				customized = CustomizeRules.IsCustomized(record.colors),
			})
		elseif spec.category ~= "Service" then
			table.insert(decorations, { kind = record.kind, x = record.x, z = record.z })
		end
	end
	local provider = decorProvider
	local extra = if provider then provider(player) else nil
	for _, decor in extra or {} do
		table.insert(decorations, decor)
	end
	return decorations, anchors, pending
end

local function publish(player: Player, result: BeautyResult)
	player:SetAttribute(PATTR.StationBeauty, result.station)
	for place, attribute in PLACE_ATTRIBUTES do
		player:SetAttribute(attribute, result.places[place] or 0)
	end
	player:SetAttribute(PATTR.BeautyVillage, result.village or 0)
end

local function checkObjectives(player: Player, station: number)
	for _, spec in EconomyRules.ObjectivesWithCondition("StationBeauty") do
		if station >= (spec.threshold or 0) and not ObjectiveService.IsCompleted(player, spec.id) then
			ObjectiveService.Complete(player, spec.id)
		end
	end
end

-- DEC-087 : paliers des lieux, attributs (posés seulement s'ils changent), bannière au GAIN d'un palier. QA M1 : jamais
-- avant que la base de la session soit posée (`announce` faux : chargement en cours, BeautyRules.TierSettled).
local function publishTiers(
	player: Player,
	result: BeautyResult,
	anchors: { BeautyRules.PlaceAnchor },
	looks: { BeautyRules.LookInput },
	announce: boolean
)
	local versions = BeautyRules.PlaceVersions(looks, anchors)
	local tiers = BeautyRules.PlaceTiers(result, versions, villageLevels[player] or 0)
	local before = tiersOf[player]
	tiersOf[player] = tiers
	local env = BeautyRules.TierPointsEnv(tiers)
	local any = false
	for _, points in env do
		any = any or points > 0
	end
	tierEnvs[player] = if any then env else nil
	for place, info in tiers do
		local tierAttribute = TIER_ATTRIBUTES[place]
		if tierAttribute and player:GetAttribute(tierAttribute) ~= info.tier then
			player:SetAttribute(tierAttribute, info.tier)
		end
		local needAttribute = NEED_ATTRIBUTES[place]
		if needAttribute and player:GetAttribute(needAttribute) ~= info.needVersion then
			player:SetAttribute(needAttribute, info.needVersion)
		end
		local versionAttribute = VERSION_ATTRIBUTES[place]
		if versionAttribute and player:GetAttribute(versionAttribute) ~= info.version then
			player:SetAttribute(versionAttribute, info.version)
		end
	end
	for _, info in BeautyRules.TierGains(before, tiers, announce) do
		Net.FireClient(
			Network.Names.ProgressEvent,
			player,
			{ kind = "BeautyTier", place = info.place, count = info.tier, points = info.points }
		)
	end
end

-- Recalcule la beauté de la station du joueur (profil chargé), publie les attributs, valide l'objectif.
function BeautyService.Recompute(player: Player): BeautyResult?
	if PlayerDataService.GetProfile(player) == nil or player.Parent ~= Players then
		return nil
	end
	local decorations, anchors, pending = gather(player)
	local profile = PlayerDataService.GetProfile(player)
	local looks: { BeautyRules.LookInput }? = nil
	local maintenance = ConstructionService.IsInMaintenance(player)
	if profile then
		local data = profile.Data
		local objects = LookRules.ObjectsOf(data.station, maintenance)
		looks = LookRules.BeautyItems(data.upgrades, objects)
	end
	local result = BeautyRules.WithVillage(BeautyRules.Compute(decorations, anchors, nil, looks), villagePoints[player])
	if Features.FinalLooks then
		-- DEC-185 : beauté retirée : 0 partout, aucun palier (aucun achat « en plus », aucun terme Beauté), aucune bannière.
		result = emptyResult()
		looks = {}
	end
	local previous = results[player]
	results[player] = result
	revisions[player] = (revisions[player] or 0) + 1
	publish(player, result)
	-- QA M1 : bannières seulement si la base était posée AVANT ce calcul ; le calcul qui la pose est muet.
	local wasSettled = settled[player] == true
	publishTiers(player, result, anchors, looks or {}, wasSettled)
	if not wasSettled then
		local at = loadedAt[player]
		local elapsed = if at then os.clock() - at else 0
		local ready = BeautyRules.TierSettled({
			villageKnown = villagePoints[player] ~= nil,
			liftsPending = pending,
			maintenance = maintenance,
			elapsed = elapsed,
		})
		if ready then
			settled[player] = true
		end
	end
	if previous == nil or previous.station ~= result.station then
		BeautyService.BeautyChanged:Fire(player, result.station)
	end
	checkObjectives(player, result.station)
	return result
end

-- QA M4 : nombre de recalculs faits pour ce joueur (0 avant le 1er) : clé de cache des attributs des plaques Look_*.
function BeautyService.Revision(player: Player): number
	return revisions[player] or 0
end

-- QA M4 : (lieu de l'objet de la plaque ou "", palier ouvert par l'achat ou 0) pour une plaque d'apparence. Calcul
-- serveur sur la station sauvegardée, avec la version de la plaque en plus (LookRules.WithVersion) ; le profil n'est
-- pas modifié. Affichage seulement (attributs LookPlace / LookOpensTier posés par PadService).
function BeautyService.LookEffect(player: Player, offer: LookRules.LookOffer): (string, number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or player.Parent ~= Players then
		return "", 0
	end
	local data = profile.Data
	local decorations, anchors = gather(player)
	local objects = LookRules.ObjectsOf(data.station, ConstructionService.IsInMaintenance(player))
	local before = LookRules.BeautyItems(data.upgrades, objects)
	local after = LookRules.BeautyItems(LookRules.WithVersion(data.upgrades, offer.key, offer.version), objects)
	local position = LookRules.OfferPosition(offer)
	local home: string? = nil
	if position then
		home = BeautyRules.PlaceOfLook({
			key = offer.key,
			position = position,
			points = 0,
			building = offer.target.scope ~= "Genre",
			target = offer.target.id,
		}, anchors)
	end
	local place, tier = BeautyRules.LookOpens({
		decorations = decorations,
		anchors = anchors,
		before = before,
		after = after,
		village = villagePoints[player],
		villageLevel = villageLevels[player],
		home = home,
	})
	return place or "", tier
end

-- DEC-087 : paliers de chaque lieu (dernière valeur calculée ; nil avant le 1er calcul).
function BeautyService.GetTiers(player: Player): { [string]: PlaceTier }?
	return tiersOf[player]
end

-- DEC-087 : clients en plus sur 100 par lieu (StationEnv.beautyTiers) ; nil sans calcul ou sans aucun palier. Table
-- refaite à chaque recalcul (lecture seule pour VisitorService).
function BeautyService.GetTierPoints(player: Player): { [string]: number }?
	return tierEnvs[player]
end

function BeautyService.Get(player: Player): BeautyResult
	return results[player] or emptyResult()
end

function BeautyService.GetStation(player: Player): number
	local result = results[player]
	return if result then result.station else 0
end

function BeautyService.GetPlace(player: Player, place: string): number
	local result = results[player]
	return if result then result.places[place] or 0 else 0
end

-- ===== Cycle de vie =====

local function safeRecompute(player: Player)
	local ok, err = pcall(BeautyService.Recompute, player)
	if not ok then
		warn(`[Beauty] Recalcul impossible (joueur {player.UserId}) : {err}`)
	end
end

-- Village de montagne (lot 2) : points de beauté du village (VillageRules.Effects(vg).beauty), poussés par
-- VillageService au chargement et à chaque achat (inversion de dépendance : BeautyService ne requiert pas
-- VillageService, qui requiert ProgressService, qui requiert BeautyService). Recalcul seulement si la valeur change.
-- DEC-087 : `level` = niveau du meilleur commerce du village (VillageLevelRules.MaxLevel, 0..3) ; `points` comprend les
-- +5 des plaques de niveau (VillageLevelRules.BeautyPoints).
function BeautyService.SetVillageBeauty(player: Player, points: number, level: number?)
	local value = if typeof(points) == "number" and points == points then math.max(0, points) else 0
	local best = if typeof(level) == "number" and level == level then math.clamp(math.floor(level), 0, 3) else 0
	if villagePoints[player] == value and (villageLevels[player] or 0) == best then
		return
	end
	villagePoints[player] = value
	villageLevels[player] = best
	safeRecompute(player)
end

function BeautyService.Init() end

function BeautyService.Start()
	ConstructionService.BuildingsChanged:Connect(safeRecompute)
	LiftService.LiftsChanged:Connect(safeRecompute)
	-- QA M1 : début de session ; un recalcul à la fin du délai de grâce pose la base (muet) si rien ne l'a posée avant.
	local function beginSession(player: Player)
		loadedAt[player] = os.clock()
		settled[player] = nil
		safeRecompute(player)
		task.delay(BeautyRules.TierSettleSeconds + 0.5, function()
			if player.Parent == Players and settled[player] == nil then
				safeRecompute(player)
			end
		end)
	end
	PlayerDataService.ProfileLoaded:Connect(beginSession)
	Players.PlayerRemoving:Connect(function(player: Player)
		results[player] = nil
		villagePoints[player] = nil
		villageLevels[player] = nil
		tiersOf[player] = nil
		tierEnvs[player] = nil
		loadedAt[player] = nil
		settled[player] = nil
		revisions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) then
			beginSession(player)
		end
	end
end

return BeautyService
