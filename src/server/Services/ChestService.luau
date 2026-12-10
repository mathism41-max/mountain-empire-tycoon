--!strict
-- ChestService : ouverture des coffres GAGNÉS de la collection v6 (1 à 10 d'un coup), tirés par le serveur avant l'animation, puis numéros de série et annonce des diamants givrés. Propriétaire : lead-luau-developer.
-- DEC-097 points 23 et 28 ; docs/ui/OUVERTURE_COFFRE.md §7, §11, §12 ; ECONOMIE_BOUTIQUE_V2 §17. Règles pures :
-- Utilities/ChestOpenRules (lot, réserve, sac, historique, état du menu) et Utilities/ChestRules (tirage d'un coffre).
--
-- Garanties :
-- - ÉTEINT tant que Config/Features.Chests est faux, sauf dérogation Studio du joueur (FeatureGate « Chests »,
--   MET_Debug « ChestsOn ») : ChestOpenKind répond "Unavailable", aucune lecture ni écriture, aucun ChestState.
-- - Intention seulement : (genre, nombre 1..10). Réserve, chances, pitié, tirage (Random du serveur) : serveur. Tout est
--   calculé sur des COPIES puis écrit dans le MÊME pas, sans yield (réserve décomptée, collection, éclats, pitié,
--   historique, sac), puis MarkDirty. Les résultats partent APRÈS l'écriture (ChestResult), puis l'état (ChestState).
-- - Aucun effet sur l'argent, l'XP ni la réputation (D11) : ce service ne requiert aucun service d'argent.
-- - Diamant givré : inscrit « n° en attente » (0), puis SerialService.Request ; quand le numéro est écrit
--   (SerialService.Assigned, même à une session suivante), l'historique le reçoit et AnnounceService l'annonce à tout
--   le serveur (« n° X ») : une seule fois, car le passage 0 -> numéro n'a lieu qu'une fois.
-- - Rayon de lumière (B5, Remote RarityBeam) : un par lot, meilleure rareté si Légendaire ou mieux, envoyé aux AUTRES
--   joueurs (le client limite la portée) ; diamant givré : à TOUS, joueur compris, au-dessus de sa vallée.
-- - Plafond des éclats : le lot s'arrête avant le coffre en trop (il reste en réserve) ; aucun coffre perdu.
-- - Neige de la boule à neige : pas encore de service (globe = false : givré à sa chance normale).
-- - v7 (COFFRES_V7 §4, §5 ; SOIREES §4.1) : chance de variantes lue À L'HEURE DU TIRAGE (LuckService : aurore du
--   serveur, tasses de chocolat du joueur, soir orangé ou violet ; plafond ×2,25). Potions : charges (`potions`).
-- - 2026-12-10 (DEC-119, DEC-120) : coffres de glace du cadeau du jour, ouverts TOUT DE SUITE par OpenIce (appelé par
--   DailyGiftService seulement, jamais par une Remote) : plancher "Epic" (1er cadeau) ou "Legendary" (clé de glace,
--   2e et 14e cadeaux) ; aucune pitié, aucun objet secret ; même écriture en un pas que Open, sans réserve.
-- - Chances PAR OBJET (CHANCES_PAR_OBJET.md, Utilities/ChestOddsRules) : Remote ChestOddsRequest(kind) -> ChestOdds
--   (Types/Chest.OddsView), lecture seule ; renvoyées de nouveau, pour le dernier genre demandé (WATCH_SECONDS), après
--   chaque ouverture, pitié forcée, objet donné, et quand le chocolat, l'aurore, le soir ou la réponse de PolicyService
--   changent (contrôle chaque seconde ; ChestState aussi, chances de givré et diamant). `restricted` vient de
--   RegionPolicyService (PolicyService ArePaidRandomItemsRestricted) : l'OUVERTURE des coffres gagnés n'est jamais
--   bloquée ici ; l'achat en € (ChestBuy, encore refusé par AlphaGateService) passe par RegionPolicyService.CheckPaidChest
--   avant tout débit.
-- - Garde-fou du Limited de coffre déjà possédé (CHANCES_PAR_OBJET §7, ChestRules.Apply) : éclats, aucun 2e exemplaire
--   ni numéro ; chaque cas est journalisé (warn « [Chest] ANOMALIE ») et compté (stats.anomalies).
--
-- API publique :
--   ChestService.Open(player, kind, count, rig?): (BatchResult?, string?) -- chemin de la Remote (et de MET_Debug)
--   ChestService.OpenIce(player, floor): (boolean, string?) -- DEC-119 / DEC-120 : coffre de glace du cadeau du jour
--   ChestService.IsOn(player): boolean                -- coffres allumés pour ce joueur (FeatureGate « Chests »)
--   ChestService.PriceFor(player, kind): number?      -- prix en € du jeu (centimes) : ChestRules.PriceCents au palier
--   ChestService.SendOdds(player, kind): boolean      -- ChestOdds (chances par objet) pour ce genre
--   ChestService.SendState(player)                    -- ChestState (menu, historique)
--   ChestService.GrantEarned(player, kind?, count, shards): (number, number) -- lot G5 (quêtes) : coffres en réserve
--                                                      -- et éclats gagnés, bornés au format ; (0, 0) si coffres éteints
--   ChestService.GiveChests(player, kind, n): number?  -- MET_Debug « GiveChests » (Studio, store de test) : réserve
--   ChestService.SetPity(player, kind, counters): boolean -- MET_Debug « ChestPity » (Studio, store de test)
--   ChestService.SetRig(player, rig?): boolean         -- MET_Debug « ChestRig » (Studio ET store de test, CH-1) : prochaine ouverture forcée
--   ChestService.DebugGrant(player, itemId): boolean   -- MET_Debug « GiveItem » (Studio, store de test)
--   ChestService.DebugSetShards(player, n): number?    -- MET_Debug « Shards » (Studio, store de test)
--   ChestService.GetDebugState(player): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local Chest = require(Shared.Types.Chest)
local ChestOddsRules = require(Shared.Utilities.ChestOddsRules)
local ChestOpenRules = require(Shared.Utilities.ChestOpenRules)
local ChestRules = require(Shared.Utilities.ChestRules)
local ClientContract = require(Shared.Types.ClientContract)
local Limits = require(Shared.Config.Limits)
local LiveRequests = require(Shared.Utilities.LiveRequests)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)

local AnnounceService = require(script.Parent.AnnounceService)
local SettingsService = require(script.Parent.SettingsService)
local ValleyService = require(script.Parent.ValleyService)
local BagService = require(script.Parent.BagService)
local FeatureGate = require(script.Parent.FeatureGate)
local LuckService = require(script.Parent.LuckService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RegionPolicyService = require(script.Parent.RegionPolicyService)
local SerialService = require(script.Parent.SerialService)

type BatchResult = ChestOpenRules.BatchResult

local BEAM_MIN_RARITY = "Legendary"
local BEAM_SCENE_DELAY = 2.5 -- s : durée approchée de la scène du coffre (0 en ouverture rapide)
local WATCH_SECONDS = 600 -- chances par objet renvoyées d'office pendant 10 min après la dernière demande

local ChestService = {}

local rng = Random.new()
local rigs: { [Player]: ChestOpenRules.Rig } = {}
local stats = {
	batches = 0,
	chests = 0,
	ice = 0,
	odds = 0,
	anomalies = 0,
	refused = {} :: { [string]: number },
}
-- Dernier genre de chances demandé (ChestOddsRequest) et échéance (os.clock()).
local watches: { [Player]: { kind: string, untilAt: number } } = {}
-- Sources des chances lues à la dernière vérification (chocolat, aurore, soir, PolicyService).
local luckKeys: { [Player]: string } = {}

local function enabled(player: Player): boolean
	return FeatureGate.IsOn("Chests", player)
end

function ChestService.IsOn(player: Player): boolean
	return enabled(player)
end

-- Chances par objet du genre `kind` (Types/Chest.OddsViewKind) envoyées au joueur. false : rien envoyé.
function ChestService.SendOdds(player: Player, kind: string): boolean
	if not enabled(player) or player.Parent ~= Players then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data
	local view = ChestOddsRules.View({
		kind = kind,
		pity = data.chestPity,
		owned = data.collection.owned,
		charges = data.collection.potions,
		luck = LuckService.For(player),
		globe = false,
		restricted = RegionPolicyService.IsPaidRandomRestricted(player),
	})
	if view == nil then
		return false
	end
	stats.odds += 1
	Net.FireClient(Network.Names.ChestOdds, player, view)
	return true
end

-- Chances renvoyées d'office (pitié, objets possédés changés) si le joueur les regarde encore.
local function refreshOdds(player: Player)
	local watch = watches[player]
	if watch == nil then
		return
	end
	if os.clock() > watch.untilAt then
		watches[player] = nil
		return
	end
	ChestService.SendOdds(player, watch.kind)
end

-- Prix d'un coffre en € du jeu (centimes) pour ce joueur : palier de renommée du profil (courbe B) ; prix de la Config
-- tant que la courbe B est éteinte. nil : profil absent ou genre inconnu. Lu par le futur gestionnaire de ChestBuy.
function ChestService.PriceFor(player: Player, kind: Chest.ChestKind): number?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	return ChestRules.PriceCents(kind, RenownTier.TierOf(profile.Data))
end

local function refuse(player: Player, reason: string, err: string)
	stats.refused[reason] = (stats.refused[reason] or 0) + 1
	if player.Parent ~= Players then
		return
	end
	local result: ClientContract.ActionResult = { action = "ChestOpenKind", ok = false, error = err :: any }
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function pickerState(player: Player): Chest.PickerState?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	return ChestOpenRules.PickerState({
		chests = data.collection.chests,
		chestStock = data.chestStock,
		pity = data.chestPity,
		owned = data.collection.owned,
		history = data.collection.history,
		globe = false,
		luck = LuckService.For(player),
	})
end

function ChestService.SendState(player: Player)
	if not enabled(player) or player.Parent ~= Players then
		return
	end
	local state = pickerState(player)
	if state ~= nil then
		Net.FireClient(Network.Names.ChestState, player, state)
	end
end

-- Rayon du lot (B5) : autres joueurs, ou tous pour un diamant givré.
local function sendBeam(player: Player, batch: BatchResult)
	local best = batch.best
	if best == nil then
		return
	end
	local diamond = batch.bestDiamond
	if not diamond and ChestRules.Rank(best) < ChestRules.Rank(BEAM_MIN_RARITY) then
		return
	end
	local settings = SettingsService.Get(player)
	local fast = settings ~= nil and settings.chests.fastOpen
	local event: Chest.BeamEvent = {
		userId = player.UserId,
		rarity = best :: any,
		diamond = diamond,
		delay = if fast then 0 else BEAM_SCENE_DELAY,
	}
	if diamond then
		local index = ValleyService.GetValleyIndex(player)
		local origin = if index then ValleyService.GetOriginCFrame(index) else nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		event.at = if origin then origin.Position elseif root and root:IsA("BasePart") then root.Position else nil
		Net.FireAllClients(Network.Names.RarityBeam, event)
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Net.FireClient(Network.Names.RarityBeam, other, event)
		end
	end
end

-- Écriture d'un lot tiré (collection, éclats, historique, sac, pitié) dans le MÊME pas, sans yield, puis résultats,
-- état, sac, numéros de série, rayon et chances à jour. La réserve est écrite par l'appelant (Open) avant.
-- `data` : profile.Data (type de PlayerDataService, non exporté ici : any, champs écrits listés ci-dessous).
local function commit(
	player: Player,
	data: any,
	kind: Chest.ChestKind,
	batch: BatchResult,
	before: { number },
	ice: string?
)
	local collection = data.collection
	collection.owned = batch.state.owned
	collection.stars = batch.state.stars
	collection.frost = batch.state.frost
	collection.diamonds = batch.state.diamonds
	collection.potions = batch.state.charges or collection.potions
	collection.shards = batch.shards
	collection.history = batch.history
	collection.bag = batch.bag
	data.chestPity = batch.pity
	PlayerDataService.MarkDirty(player)
	stats.batches += 1
	stats.chests += batch.opened
	-- CHANCES_PAR_OBJET §7 : un Limited de coffre déjà possédé ne doit jamais arriver ; journalisé s'il arrive.
	for _, anomaly in batch.anomalies do
		stats.anomalies += 1
		warn(`[Chest] ANOMALIE {anomaly} (joueur {player.UserId}) : éclats donnés, aucun 2e exemplaire ni numéro`)
	end
	-- Après l'écriture : résultats, état, sac, numéros de série.
	local payload: Chest.OpenPayload = { kind = kind, results = batch.results, pityCounters = before, ice = ice }
	Net.FireClient(Network.Names.ChestResult, player, payload)
	ChestService.SendState(player)
	BagService.Refresh(player)
	for _, itemId in batch.newDiamonds do
		SerialService.Request(player, itemId)
	end
	sendBeam(player, batch)
	refreshOdds(player)
end

-- Ouvre `count` coffres gagnés du genre `kind` (sans yield). Renvoie le lot écrit, ou nil et la raison du refus.
function ChestService.Open(
	player: Player,
	kind: Chest.ChestKind,
	count: number,
	rig: ChestOpenRules.Rig?
): (BatchResult?, string?)
	if not enabled(player) then
		return nil, "Unavailable"
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, "NotLoaded"
	end
	local data = profile.Data
	local collection = data.collection
	local before = ChestOpenRules.PitySlice(data.chestPity, kind)
	local stock = ChestOpenRules.StockOf(collection.chests, data.chestStock, kind)
	local batch = ChestOpenRules.Batch({
		kind = kind,
		count = count,
		stock = stock,
		state = {
			owned = collection.owned,
			stars = collection.stars,
			frost = collection.frost,
			diamonds = collection.diamonds,
			charges = collection.potions,
		},
		shards = collection.shards,
		pity = data.chestPity,
		history = collection.history,
		bag = collection.bag,
		equip = collection.equip,
		now = os.time(),
		globe = false,
		luck = LuckService.For(player),
		-- CH-1 (QA security-chests-v19) : forçage seulement en Studio ET sur un store de test (DEC-097 point 30).
		rig = if FeatureGate.OverridesAllowed() then rig else nil,
	}, rng)
	if batch.opened <= 0 then
		-- Réserve vide : "NoStock" (QA m2) ; plafond des éclats : "Cap" ; genre inconnu : "Invalid" (rien n'est écrit).
		return nil, if batch.stopped == "Cap" then "Cap" elseif batch.stopped == "Empty" then "NoStock" else "Invalid"
	end
	-- Écriture : un seul pas, sans yield.
	local chests, chestStock = ChestOpenRules.WithStock(collection.chests, data.chestStock, kind, stock - batch.opened)
	collection.chests = chests
	data.chestStock = chestStock
	commit(player, data, kind, batch, before, nil)
	return batch, nil
end

-- DEC-119 / DEC-120 : ouvre TOUT DE SUITE un coffre de glace de plancher `floor` ("Epic" | "Legendary") donné par le
-- cadeau du jour (DailyGiftService, jamais une Remote). Aucune réserve, aucune pitié, aucun objet secret ; écriture en
-- un pas, sans yield. (false, "Unavailable") si les coffres sont éteints pour le joueur ; "Cap" au plafond des éclats.
function ChestService.OpenIce(player: Player, floor: string): (boolean, string?)
	if not enabled(player) then
		return false, "Unavailable"
	end
	if ChestRules.IceWeights(floor) == nil then
		return false, "Invalid"
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local data = profile.Data
	local collection = data.collection
	local before = ChestOpenRules.PitySlice(data.chestPity, "Glow")
	local batch = ChestOpenRules.Batch({
		kind = "Glow",
		count = 1,
		stock = 1,
		state = {
			owned = collection.owned,
			stars = collection.stars,
			frost = collection.frost,
			diamonds = collection.diamonds,
			charges = collection.potions,
		},
		shards = collection.shards,
		pity = data.chestPity,
		history = collection.history,
		bag = collection.bag,
		equip = collection.equip,
		now = os.time(),
		globe = false,
		luck = LuckService.For(player),
		rig = nil,
		iceFloor = floor,
	}, rng)
	if batch.opened <= 0 then
		return false, if batch.stopped == "Cap" then "Cap" else "Invalid"
	end
	stats.ice += 1
	commit(player, data, "Glow", batch, before, floor)
	return true, nil
end

-- Lot G5 (quêtes, ECONOMIE_BOUTIQUE_V2 §4.1) : coffres GAGNÉS ajoutés à la réserve et éclats, décidés par le serveur
-- (QuestService), jamais par un client. Bornés au format (Limits.SchemaMaxChests, SchemaMaxShards) : le surplus est
-- perdu (le service appelant le sait par les nombres renvoyés). Refusé (0, 0) tant que les coffres sont éteints pour le
-- joueur (FeatureGate « Chests ») : l'appelant verse alors le repli (Config/EconomyShop.Quests.ChestFallback).
-- Renvoie (coffres ajoutés, éclats ajoutés). Écriture synchrone, puis MarkDirty et ChestState.
function ChestService.GrantEarned(
	player: Player,
	kind: Chest.ChestKind?,
	count: number,
	shards: number
): (number, number)
	if not FeatureGate.IsOn("Chests", player) then
		return 0, 0
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 0, 0
	end
	local data = profile.Data
	local added, shardsAdded = 0, 0
	if kind ~= nil and ChestRules.Spec(kind) ~= nil and typeof(count) == "number" and count == count and count >= 1 then
		local current = ChestOpenRules.StockOf(data.collection.chests, data.chestStock, kind)
		local target =
			math.clamp(current + math.floor(math.min(count, Limits.SchemaMaxChests)), 0, Limits.SchemaMaxChests)
		local chests, chestStock = ChestOpenRules.WithStock(data.collection.chests, data.chestStock, kind, target)
		data.collection.chests = chests
		data.chestStock = chestStock
		added = target - current
	end
	if typeof(shards) == "number" and shards == shards and shards >= 1 then
		local current = data.collection.shards
		local value =
			math.clamp(current + math.floor(math.min(shards, Limits.SchemaMaxShards)), 0, Limits.SchemaMaxShards)
		data.collection.shards = value
		shardsAdded = value - current
	end
	if added > 0 or shardsAdded > 0 then
		PlayerDataService.MarkDirty(player)
		ChestService.SendState(player)
	end
	return added, shardsAdded
end

-- Studio ET store de test (mêmes conditions que les dérogations).
local function debugAllowed(): boolean
	return FeatureGate.OverridesAllowed()
end

function ChestService.GiveChests(player: Player, kind: Chest.ChestKind, n: number): number?
	if not debugAllowed() or ChestRules.Spec(kind) == nil then
		return nil
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	local current = ChestOpenRules.StockOf(data.collection.chests, data.chestStock, kind)
	local target = math.clamp(current + math.floor(n), 0, Limits.SchemaMaxChests)
	local chests, chestStock = ChestOpenRules.WithStock(data.collection.chests, data.chestStock, kind, target)
	data.collection.chests = chests
	data.chestStock = chestStock
	PlayerDataService.MarkDirty(player)
	ChestService.SendState(player)
	return target
end

function ChestService.SetPity(player: Player, kind: Chest.ChestKind, counters: { number }): boolean
	if not debugAllowed() or ChestRules.Spec(kind) == nil then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local start, count = ChestRules.PityRange(kind)
	local pity = table.clone(profile.Data.chestPity)
	for index = 1, count do
		local value = counters[index]
		if typeof(value) == "number" and value == value then
			pity[start + index - 1] = math.clamp(math.floor(value), 0, Limits.SchemaMaxChestPity)
		end
	end
	for index = 1, start + count - 1 do
		pity[index] = pity[index] or 0
	end
	profile.Data.chestPity = pity
	PlayerDataService.MarkDirty(player)
	ChestService.SendState(player)
	refreshOdds(player)
	return true
end

-- MET_Debug « GiveItem » (Studio, store de test) : objet du catalogue possédé (rien d'autre : ni étoile, ni givré).
function ChestService.DebugGrant(player: Player, itemId: string): boolean
	if not debugAllowed() or Catalog.ById[itemId] == nil then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local owned = table.clone(profile.Data.collection.owned)
	owned[itemId] = true
	profile.Data.collection.owned = owned
	PlayerDataService.MarkDirty(player)
	BagService.Refresh(player)
	ChestService.SendState(player)
	refreshOdds(player)
	return true
end

-- MET_Debug « Shards » (Studio, store de test) : éclats fixés (bornés au format).
function ChestService.DebugSetShards(player: Player, shards: number): number?
	if not debugAllowed() or shards ~= shards then
		return nil
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local value = math.clamp(math.floor(shards), 0, Limits.SchemaMaxShards)
	profile.Data.collection.shards = value
	PlayerDataService.MarkDirty(player)
	return value
end

function ChestService.SetRig(player: Player, rig: ChestOpenRules.Rig?): boolean
	if not FeatureGate.OverridesAllowed() then
		return false
	end
	rigs[player] = rig
	return true
end

function ChestService.GetDebugState(player: Player): { [string]: any }
	return {
		enabled = enabled(player),
		rig = rigs[player],
		state = pickerState(player),
		batches = stats.batches,
		chests = stats.chests,
		ice = stats.ice,
		odds = stats.odds,
		anomalies = stats.anomalies,
		watching = if watches[player] then watches[player].kind else nil,
		refused = table.clone(stats.refused),
	}
end

-- Clé des sources de chances qui changent sans action du joueur (chocolat qui s'achève, aurore, soir, PolicyService).
local function luckKey(player: Player): string
	local luck = LuckService.For(player)
	local restricted = RegionPolicyService.IsPaidRandomRestricted(player)
	return `{luck.cocoaCups}|{luck.aurora}|{luck.eveningPct}|{restricted}`
end

-- Chaque seconde : si une source a changé, ChestState (givré, diamant) et les chances regardées sont renvoyés.
local function watchTick()
	for _, player in Players:GetPlayers() do
		if not enabled(player) or PlayerDataService.GetProfile(player) == nil then
			continue
		end
		local key = luckKey(player)
		local last = luckKeys[player]
		luckKeys[player] = key
		if last ~= nil and last ~= key then
			ChestService.SendState(player)
			refreshOdds(player)
		end
	end
end

local function onAssigned(player: Player, itemId: string, serial: number)
	local profile = PlayerDataService.GetProfile(player)
	if profile ~= nil then
		local history = ChestOpenRules.WithSerial(profile.Data.collection.history, itemId, serial)
		if history ~= nil then
			profile.Data.collection.history = history
			PlayerDataService.MarkDirty(player)
		end
	end
	AnnounceService.Announce(player, "DiamondFrost", itemId, serial)
	ChestService.SendState(player)
end

function ChestService.Init() end

function ChestService.Start()
	-- Toujours branchée (AlphaGateService ne la refuse plus) : "Unavailable" tant que le drapeau est éteint.
	Net.OnServerEvent(
		Network.Names.ChestOpenKind,
		LiveRequests.Validators.ChestOpenKind,
		function(player: Player, kind: unknown, count: unknown)
			if not enabled(player) then
				refuse(player, "Off", "Unavailable")
				return
			end
			local rig = rigs[player]
			rigs[player] = nil
			local amount = if typeof(count) == "number" then count else 1
			local batch, err = ChestService.Open(player, kind :: Chest.ChestKind, amount, rig)
			if batch == nil then
				refuse(player, err or "Invalid", err or "Invalid")
			end
		end
	)
	-- Chances par objet : lecture seule, débit par seau (Types/Network), schéma fermé (ChestOddsRules.ValidRequest).
	-- Coffres éteints pour le joueur : ignorée (comptée), aucune lecture du profil.
	Net.OnServerEvent(
		Network.Names.ChestOddsRequest,
		ChestOddsRules.ValidRequest,
		function(player: Player, kind: unknown)
			if not enabled(player) then
				stats.refused.OddsOff = (stats.refused.OddsOff or 0) + 1
				return
			end
			local wanted = kind :: string
			watches[player] = { kind = wanted, untilAt = os.clock() + WATCH_SECONDS }
			ChestService.SendOdds(player, wanted)
		end
	)
	SerialService.Assigned:Connect(onAssigned)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		ChestService.SendState(player)
	end)
	FeatureGate.Changed:Connect(function(feature: string, player: Player, on: boolean)
		if feature == "Chests" and on then
			ChestService.SendState(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		rigs[player] = nil
		watches[player] = nil
		luckKeys[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		ChestService.SendState(player)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(watchTick)
			if not ok then
				warn(`[Chest] contrôle des chances : {err}`)
			end
		end
	end)
end

return ChestService
