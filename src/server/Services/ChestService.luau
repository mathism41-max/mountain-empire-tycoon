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
-- - Coffres GAGNÉS : aucun effet sur l'argent, l'XP ni la réputation (D11). Seul l'ACHAT (ChestBuy, DEC-123) débite :
--   EconomyService.TryPay(prix, "Chest"), jamais de crédit (sauf remboursement technique, payeur réservé "Chest").
-- - ACHAT (Remote ChestBuy, DEC-123 ; règles pures Utilities/ChestBuyRules) : intention (genre) seulement ; contrôles
--   dans l'ordre drapeau -> RegionPolicyService.CheckPaidChest ("RegionRestricted", AVANT le prix et le débit) ->
--   profil -> prix (PriceFor, palier du profil) -> mise en vente (ChestUnlock) -> solde ; puis tirage sur des COPIES,
--   débit, et écriture du lot dans le MÊME pas synchrone (pas de coffre sans débit, pas de débit sans coffre).
--   Débit : seau de Types/Network (2, puis 1 toutes les 2 s) + ChestBuyRules.MIN_GAP_SECONDS (2 s) par joueur ; chaque
--   achat et chaque refus sont journalisés et comptés (GetDebugState).
--   Relecture QA achat de coffres (2026-12-10) : m-A appel rejeté par le seau -> ActionResult "Busy" (Net,
--   onRateLimited) ; m-C débit qui lève une erreur après avoir retiré l'argent -> montant remboursé (payeur "Chest") ;
--   m-D écriture ratée en cours de route -> ChestBuyRules.Commit remet l'état d'avant : remboursé SEULEMENT si l'état
--   relu est celui d'avant ("RolledBack"), sinon ("Partial") rien n'est rendu, anomalie journalisée ; m-F `cost` de la
--   réponse = prix réellement débité (3e retour de Buy).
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
--   DailyGiftService seulement, jamais par une Remote) : plancher "Epic" (2e cadeau depuis le 2026-12-10 soir) ou "Legendary" (clé de glace,
--   2e et 14e cadeaux) ; aucune pitié, aucun objet secret ; même écriture en un pas que Open, sans réserve.
-- - Chances PAR OBJET (CHANCES_PAR_OBJET.md, Utilities/ChestOddsRules) : Remote ChestOddsRequest(kind) -> ChestOdds
--   (Types/Chest.OddsView), lecture seule ; renvoyées de nouveau, pour le dernier genre demandé (WATCH_SECONDS), après
--   chaque ouverture, pitié forcée, objet donné, et quand le chocolat, l'aurore, le soir ou la réponse de PolicyService
--   changent (contrôle chaque seconde ; ChestState aussi, chances de givré et diamant). `restricted` vient de
--   RegionPolicyService (PolicyService ArePaidRandomItemsRestricted) : l'OUVERTURE des coffres gagnés n'est jamais
--   bloquée ici ; l'achat en € (ChestBuy, branché ici depuis DEC-123) passe par RegionPolicyService.CheckPaidChest
--   avant le prix et tout débit. Relecture QA m-8 : ChestOddsRequest coffres éteints -> ActionResult
--   { action = "ChestOddsRequest", ok = false, error = "Unavailable" } (la fenêtre « Détails » n'attend pas en vain).
-- - DEC-136 point 2 (bonus des coffres, docs/design/BONUS_COFFRES.md) : chaque coffre ouvert (gagné, acheté, coffre de
--   glace) donne AUSSI un bonus, tiré par ChestBonusService.Grant juste après l'écriture de l'objet, avec le contexte
--   pris AVANT l'objet (ChestBonusService.Snapshot, QA-B1 : afficher = tirer), dans le même pas
--   synchrone ; ChestResult.bonuses en porte un par coffre. Table : genre du coffre ; coffre de glace "Epic" -> "IceEpic",
--   "Legendary" -> "IceKey". La fenêtre « Détails » reçoit la liste DU joueur (ChestOdds.bonus), renvoyée quand elle
--   change (ChestBonusService.ViewKey dans le contrôle de chaque seconde).
-- - Garde-fou du Limited de coffre déjà possédé (CHANCES_PAR_OBJET §7, ChestRules.Apply) : éclats, aucun 2e exemplaire
--   ni numéro ; chaque cas est journalisé (warn « [Chest] ANOMALIE ») et compté (stats.anomalies).
--
-- API publique :
--   ChestService.Open(player, kind, count, rig?): (BatchResult?, string?) -- chemin de la Remote (et de MET_Debug)
--   ChestService.OpenIce(player, floor, noDuplicate?): (boolean, string?) -- DEC-119 / DEC-120 : coffre de glace du
--                                                      -- cadeau du jour ; DEC-156 : noDuplicate = premiers coffres
--                                                      -- sans doublon (Marcel, 2e et 3e cadeaux)
--   ChestService.GrantGiftItem(player, itemId, equip): boolean -- DEC-155 : objet OFFERT (lagopède du 1er cadeau)
--   ChestService.IsOn(player): boolean                -- coffres allumés pour ce joueur (FeatureGate « Chests »)
--   ChestService.PriceFor(player, kind): number?      -- prix en € du jeu (centimes) : ChestRules.PriceCents au palier
--   ChestService.Buy(player, kind): (BatchResult?, string?, number?) -- DEC-123 : achat d'un coffre (chemin de la
--                                                      -- Remote ChestBuy) ; 3e retour : prix débité (centimes, m-F)
--   ChestService.SendOdds(player, kind): boolean      -- ChestOdds (chances par objet) pour ce genre
--   ChestService.SendState(player)                    -- ChestState (menu, historique)
--   ChestService.GrantEarned(player, kind?, count, shards): (number, number, string?) -- lot G5 (quêtes) : coffres
--                                                      -- en réserve et éclats gagnés ; (0, 0, "Unavailable") si coffres
--                                                      -- éteints ; (0, 0, "Full") si la réserve du genre est pleine (QA m-5)
--   ChestService.HasRoom(player, kind, count): boolean -- QA m-5 : place dans la réserve (avant de verser une prime)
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
local ChestBonus = require(Shared.Types.ChestBonus)
local ChestBuyRules = require(Shared.Utilities.ChestBuyRules)
local ChestOddsRules = require(Shared.Utilities.ChestOddsRules)
local ChestOpenRules = require(Shared.Utilities.ChestOpenRules)
local ChestRules = require(Shared.Utilities.ChestRules)
local EconomyShop = require(Shared.Config.EconomyShop)
local ClientContract = require(Shared.Types.ClientContract)
local ATTR = ClientContract.PlayerAttributes
local Limits = require(Shared.Config.Limits)
local LiveRequests = require(Shared.Utilities.LiveRequests)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local DailyRules = require(Shared.Utilities.DailyRules)
local RenownTier = require(Shared.Utilities.RenownTier)
local V1Rules = require(Shared.Utilities.V1Rules)

local AnnounceService = require(script.Parent.AnnounceService)
local SettingsService = require(script.Parent.SettingsService)
local ValleyService = require(script.Parent.ValleyService)
local BagService = require(script.Parent.BagService)
local ChestBonusService = require(script.Parent.ChestBonusService)
local EconomyService = require(script.Parent.EconomyService)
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
	bought = 0, -- DEC-123 : coffres achetés (ChestBuy)
	spent = 0, -- centimes débités par ChestBuy
	refunds = 0, -- remboursements techniques (débit en erreur après retrait, écriture ratée et annulée)
	partial = 0, -- m-D : écritures ratées et NON annulées (rien remboursé), doit rester à 0
}
local lastBuyAt: { [Player]: number } = {}
local refundPayer: ((Player, number) -> boolean)? = nil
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
	-- DEC-156 : la fenêtre « Détails » du coffre de glace du PROCHAIN cadeau suit la règle de ce cadeau (2e et 3e
	-- cadeaux : sans doublon), exactement comme son tirage (DailyGiftService -> OpenIce).
	local noDuplicate = (kind == "IceEpic" or kind == "IceKey") and DailyRules.IceNoDuplicate(data.daily.streak)
	local view = ChestOddsRules.View({
		kind = kind,
		pity = data.chestPity,
		owned = data.collection.owned,
		charges = data.collection.potions,
		luck = LuckService.For(player),
		globe = false,
		restricted = RegionPolicyService.IsPaidRandomRestricted(player),
		noDuplicate = noDuplicate,
		tier = RenownTier.TierOf(data), -- DEC-189
	})
	if view == nil then
		return false
	end
	-- DEC-136 point 2 : 2e liste « Le bonus (en plus) », celle du tirage pour CE joueur.
	view.bonus = ChestBonusService.View(player, kind)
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
-- tant que la courbe B est éteinte. nil : profil absent ou genre inconnu. Lu par Buy (ChestBuy) et la vitrine.
-- 15/12 : recette actuelle (centimes / min) multiplicateur compris, d'après les attributs posés par le SERVEUR
-- (VisitorService : IncomePerMinute, avant le multiplicateur ; EconomyService : MultFactor). nil : rien de lisible.
-- Audit du 17/12 (point A) : jamais moins que la référence SAUVEGARDÉE (data.away.refCents, centimes / min, écrite
-- par OfflineService) : juste après une reconnexion, ou station à l'arrêt, IncomePerMinute n'est pas encore publié et
-- le coffre retombait au prix minimum. `data` : profil.Data du joueur.
local function currentIncome(player: Player, data: any): number?
	local live: number? = nil
	local base = player:GetAttribute(ATTR.IncomePerMinute)
	if typeof(base) == "number" and base == base and base > 0 then
		local factor = player:GetAttribute(ATTR.MultFactor)
		local f = if typeof(factor) == "number" and factor == factor and factor >= 1 then factor else 1
		live = math.min(base * f, 2 ^ 53 - 1)
	end
	local away = if typeof(data) == "table" then data.away else nil
	return ChestRules.PriceIncome(live, if typeof(away) == "table" then away.refCents else nil)
end

function ChestService.PriceFor(player: Player, kind: Chest.ChestKind): number?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	return ChestRules.PriceCents(kind, RenownTier.TierOf(profile.Data), currentIncome(player, profile.Data))
end

local function refuse(player: Player, reason: string, err: string, action: ClientContract.ActionKind?)
	stats.refused[reason] = (stats.refused[reason] or 0) + 1
	if player.Parent ~= Players then
		return
	end
	local result: ClientContract.ActionResult = { action = action or "ChestOpenKind", ok = false, error = err :: any }
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- DEC-123 : prix des coffres EN VENTE pour ce joueur (palier du profil, ChestUnlock atteint). Affichage seulement.
local function shopPrices(data: any, income: number?): { [string]: number }
	local prices: { [string]: number } = {}
	local tier = RenownTier.TierOf(data)
	local skiers = data.stats.skiersWelcomed
	local hotelDone = V1Rules.IsDone(data.v1, "Hotel")
	for _, kind in Chest.ChestKindList do
		local cents = ChestRules.PriceCents(kind, tier, income)
		if cents ~= nil and ChestBuyRules.ForSale(kind, skiers, hotelDone) then
			prices[kind] = cents
		end
	end
	return prices
end

local function pickerState(player: Player): Chest.PickerState?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	local state = ChestOpenRules.PickerState({
		chests = data.collection.chests,
		chestStock = data.chestStock,
		pity = data.chestPity,
		owned = data.collection.owned,
		history = data.collection.history,
		globe = false,
		luck = LuckService.For(player),
		tier = RenownTier.TierOf(data), -- DEC-189
	})
	state.prices = shopPrices(data, currentIncome(player, data))
	state.restricted = RegionPolicyService.IsPaidRandomRestricted(player)
	-- DEC-189 (Play du 16/12) : coffre unique pas encore en vente : dire quand (« 786 / 1 000 clients »).
	local single = ChestRules.Spec(EconomyShop.SingleChest.Kind)
	local skiers = data.stats.skiersWelcomed
	if single ~= nil and typeof(skiers) == "number" and skiers < single.unlock.skiers then
		state.saleAt = { skiers = single.unlock.skiers, now = math.floor(skiers) }
	end
	-- DEC-189 : ce que le prochain palier de la vallée apporte au coffre unique (chance Légendaire).
	local tier = RenownTier.TierOf(data)
	if tier < EconomyShop.SingleChest.LastTier then
		state.upgrade = {
			now = (ChestRules.TierOdds(tier) :: any).Legendary or 0,
			next = (ChestRules.TierOdds(tier + 1) :: any).Legendary or 0,
		}
	end
	return state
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
local function write(data: any, batch: BatchResult)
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
end

-- Relecture QA S3-21 (2026-12-11) : chaque étape APRÈS l'écriture tourne sous pcall ; une erreur (ex. BagService) est
-- journalisée et comptée (stats.refused.AnnounceError) mais n'empêche ni les étapes suivantes (numéros de série) ni la
-- réponse de l'appelant (ActionResult, cadeau du jour) : l'objet est déjà écrit et la sauvegarde demandée.
local function step(player: Player, name: string, fn: (...any) -> ...any, ...: any)
	local ok, err = pcall(fn, ...)
	if not ok then
		stats.refused.AnnounceError = (stats.refused.AnnounceError or 0) + 1
		warn(`[Chest] ANOMALIE après l'écriture ({name}, joueur {player.UserId}) : {err}`)
	end
end

-- QA-B1 (2026-12-11) : contexte des bonus pris AVANT l'écriture de l'objet (même pas, sans yield) : l'objet tiré ne
-- change jamais le bonus affiché (afficher = tirer). Une erreur rend nil : Grant prend alors le contexte après l'objet.
local function bonusSnapshot(player: Player): ChestBonus.BonusContext?
	local ok, result = pcall(ChestBonusService.Snapshot, player)
	if not ok then
		stats.anomalies += 1
		warn(`[Chest] ANOMALIE contexte des bonus (joueur {player.UserId}) : {result}`)
		return nil
	end
	return result
end

-- DEC-136 point 2 : bonus du lot, juste après l'écriture de l'objet (même pas, sans yield), résolus avec le contexte
-- `before` pris avant l'objet. Une erreur est journalisée et comptée : l'objet reste écrit (jamais un objet repris),
-- le bonus manquant se voit dans le journal.
local function grantBonuses(player: Player, viewKind: string, count: number, before: ChestBonus.BonusContext?): { any }
	local ok, result = pcall(ChestBonusService.Grant, player, viewKind, count, before)
	if not ok then
		stats.anomalies += 1
		warn(`[Chest] ANOMALIE bonus du coffre ({viewKind}, joueur {player.UserId}) : {result}`)
		return {}
	end
	return result
end

-- Scène du coffre à l'écran du joueur : du résultat envoyé jusqu'à ChestSceneDone, SCENE_MAX s au plus (client muet).
local SCENE_MAX = 180
local sceneSince: { [Player]: number } = {}

function ChestService.SceneOpen(player: Player): boolean
	local since = sceneSince[player]
	return since ~= nil and os.clock() - since < SCENE_MAX
end

-- Après l'écriture : compteurs, résultats, état, sac, numéros de série, rayon, chances.
local function announce(
	player: Player,
	kind: Chest.ChestKind,
	batch: BatchResult,
	before: { number },
	ice: string?,
	bonuses: { any }?
)
	PlayerDataService.MarkDirty(player)
	stats.batches += 1
	stats.chests += batch.opened
	-- CHANCES_PAR_OBJET §7 : un Limited de coffre déjà possédé ne doit jamais arriver ; journalisé s'il arrive.
	for _, anomaly in batch.anomalies do
		stats.anomalies += 1
		warn(`[Chest] ANOMALIE {anomaly} (joueur {player.UserId}) : éclats donnés, aucun 2e exemplaire ni numéro`)
	end
	-- Après l'écriture : résultats, état, sac, numéros de série.
	local payload: Chest.OpenPayload = {
		kind = kind,
		results = batch.results,
		pityCounters = before,
		ice = ice,
		bonuses = bonuses,
	}
	sceneSince[player] = os.clock()
	step(player, "ChestResult", Net.FireClient, Network.Names.ChestResult, player, payload)
	step(player, "SendState", ChestService.SendState, player)
	step(player, "BagService.Refresh", BagService.Refresh, player)
	for _, itemId in batch.newDiamonds do
		step(player, "SerialService.Request", SerialService.Request, player, itemId)
	end
	step(player, "sendBeam", sendBeam, player, batch)
	step(player, "refreshOdds", refreshOdds, player)
end

local function commit(
	player: Player,
	data: any,
	kind: Chest.ChestKind,
	batch: BatchResult,
	before: { number },
	ice: string?,
	viewKind: string
)
	local bonusBefore = bonusSnapshot(player) -- QA-B1 : avant l'objet
	write(data, batch)
	local bonuses = grantBonuses(player, viewKind, batch.opened, bonusBefore)
	announce(player, kind, batch, before, ice, bonuses)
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
		tier = RenownTier.TierOf(data), -- DEC-189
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
	commit(player, data, kind, batch, before, nil, kind)
	return batch, nil
end

-- Remboursement technique d'un achat (payeur réservé "Chest") ; compté. Renvoie vrai si l'argent est rendu.
local function refund(player: Player, cents: number): boolean
	local pay = refundPayer
	stats.refunds += 1
	if pay == nil then
		return false
	end
	local ok, paid = pcall(pay, player, cents)
	return ok and paid == true
end

-- DEC-123 : achat d'UN coffre en euros du jeu, ouvert dans le même pas (chemin de la Remote ChestBuy). Voir l'en-tête et
-- Utilities/ChestBuyRules (ordre des refus, tirage puis débit). Renvoie (lot écrit, nil, prix débité en centimes), ou
-- (nil, raison du refus).
function ChestService.Buy(player: Player, kind: Chest.ChestKind): (BatchResult?, string?, number?)
	-- PolicyService d'abord (après le drapeau), AVANT toute lecture du prix et tout débit (DEC-107 E, DEC-123).
	local paidAllowed = false
	if enabled(player) then
		paidAllowed = RegionPolicyService.CheckPaidChest(player)
	end
	local profile = if paidAllowed then PlayerDataService.GetProfile(player) else nil
	local data = if profile then profile.Data else nil
	local ok, refusal = ChestBuyRules.Check({
		kind = kind,
		enabled = enabled(player),
		paidAllowed = paidAllowed,
		loaded = data ~= nil,
		price = if data then ChestService.PriceFor(player, kind) else nil,
		balance = if data then data.cents else 0,
		skiers = if data then data.stats.skiersWelcomed else 0,
		hotelDone = if data then V1Rules.IsDone(data.v1, "Hotel") else false,
	})
	if not ok or data == nil then
		return nil, refusal or "NotLoaded"
	end
	local price = ChestService.PriceFor(player, kind) :: number
	local wallet = data -- profil non nil (lu par le contrôle du solde, m-C)
	local collection = data.collection
	local before = ChestOpenRules.PitySlice(data.chestPity, kind)
	local bonusBefore = bonusSnapshot(player) -- QA-B1 : avant l'objet (et avant le débit, qui ne le change pas)
	-- Tirage sur des copies, puis débit, puis écriture : un seul pas synchrone (aucun yield).
	local batch, buyRefusal, lost = ChestBuyRules.Purchase(
		{
			kind = kind,
			tier = RenownTier.TierOf(data), -- DEC-189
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
		},
		price,
		rng,
		function(cents: number): boolean
			return EconomyService.TryPay(player, cents, "Chest")
		end,
		function(): number
			return wallet.cents
		end
	)
	if batch == nil then
		if lost > 0 then
			-- m-C : le débit a levé une erreur APRÈS avoir retiré l'argent : aucun coffre, l'argent est rendu.
			local refunded = refund(player, lost)
			warn(
				`[Chest] ANOMALIE achat {kind} de {player.UserId} : débit en erreur, {lost} centimes rendus : {refunded}`
			)
		end
		return nil, buyRefusal or "Invalid"
	end
	local outcome, err = ChestBuyRules.Commit(data, batch, write)
	if outcome ~= "Written" then
		if outcome == "RolledBack" then
			-- État relu identique à celui d'avant : l'achat n'a pas eu lieu, le prix est rendu.
			local refunded = refund(player, price)
			warn(
				`[Chest] ANOMALIE achat {kind} de {player.UserId} : écriture ratée ({err}), annulée, remboursé : {refunded}`
			)
		else
			-- m-D : une partie du lot est restée écrite : jamais un objet donné ET le prix rendu. Rien n'est remboursé.
			stats.partial += 1
			PlayerDataService.MarkDirty(player)
			warn(`[Chest] ANOMALIE achat {kind} de {player.UserId} : écriture partielle ({err}), NON remboursé`)
		end
		return nil, "Invalid"
	end
	stats.bought += 1
	stats.spent += price
	local first = batch.results[1]
	print(
		`[Chest] {player.UserId} achète un coffre {kind} : {price} centimes, {if first then first.id else "?"} `
			.. `({if first then first.rarity else "?"}{if first and first.pity then ", pitié" else ""})`
	)
	local bonuses = grantBonuses(player, kind, batch.opened, bonusBefore)
	announce(player, kind, batch, before, nil, bonuses)
	return batch, nil, price
end

-- DEC-119 / DEC-120 : ouvre TOUT DE SUITE un coffre de glace de plancher `floor` ("Epic" | "Legendary") donné par le
-- cadeau du jour (DailyGiftService, jamais une Remote). Aucune réserve, aucune pitié, aucun objet secret ; écriture en
-- un pas, sans yield. (false, "Unavailable") si les coffres sont éteints pour le joueur. Relecture QA m-6 : éclats au
-- plafond -> l'objet est donné, les éclats en trop sont perdus et journalisés (jamais "Cap" pour un coffre de glace).
function ChestService.OpenIce(player: Player, floor: string, noDuplicate: boolean?): (boolean, string?)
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
		-- Relecture QA m-6 : éclats au plafond -> le coffre s'ouvre quand même, le surplus d'éclats est perdu (journal).
		clipShards = true,
		noDuplicate = noDuplicate == true,
	}, rng)
	if batch.opened <= 0 then
		return false, if batch.stopped == "Cap" then "Cap" else "Invalid"
	end
	if batch.shardsLost > 0 then
		stats.refused.IceShardsLost = (stats.refused.IceShardsLost or 0) + 1
		warn(`[Chest] {player.UserId} : coffre de glace au plafond des éclats, {batch.shardsLost} éclat(s) perdu(s)`)
	end
	stats.ice += 1
	commit(player, data, "Glow", batch, before, floor, if floor == "Epic" then "IceEpic" else "IceKey")
	return true, nil
end

-- DEC-155 point 2 : objet OFFERT par le jeu (Catalog.GiftIds : le lagopède du 1er cadeau du jour), appelé par
-- DailyGiftService seulement (jamais une Remote). Possédé tout de suite, sans tirage ni éclats ; `equip` : posé dans sa
-- place d'équipement si elle est libre (le compagnon suit le joueur dès que Features.Companions est allumé). Déjà
-- possédé : rien ne change (vrai). Ne dépend PAS de Features.Chests (la collection est toujours sauvegardée).
-- Écriture en un pas, sans yield, puis MarkDirty. false : objet non offert ou profil absent.
function ChestService.GrantGiftItem(player: Player, itemId: string, equip: boolean): boolean
	local entry = Catalog.ById[itemId]
	if entry == nil or not Catalog.GiftIds[itemId] then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local collection = profile.Data.collection
	local changed = false
	if collection.owned[itemId] ~= true then
		local owned = table.clone(collection.owned)
		owned[itemId] = true
		collection.owned = owned
		changed = true
	end
	local slot = entry.equip
	if
		equip
		and slot ~= nil
		and slot ~= "Emote"
		and (collection.equip[slot] == nil or collection.equip[slot] == "")
	then
		local equipped = table.clone(collection.equip)
		equipped[slot] = itemId
		collection.equip = equipped
		changed = true
	end
	if changed then
		PlayerDataService.MarkDirty(player)
		if enabled(player) then
			ChestService.SendState(player)
			refreshOdds(player)
		end
	end
	return true
end

-- Lot G5 (quêtes, ECONOMIE_BOUTIQUE_V2 §4.1) : coffres GAGNÉS ajoutés à la réserve et éclats, décidés par le serveur
-- (QuestService), jamais par un client. Refusé (0, 0, "Unavailable") tant que les coffres sont éteints pour le joueur
-- (FeatureGate « Chests ») : l'appelant verse alors le repli (Config/EconomyShop.Quests.ChestFallback).
-- Relecture QA m-5 (2026-12-10) : réserve du genre pleine (Limits.SchemaMaxChests) -> (0, 0, "Full") et RIEN n'est
-- écrit (ni coffre, ni éclats) : l'appelant garde la quête récupérable et le dit au joueur (« Ouvre tes coffres »).
-- Les éclats restent bornés au format (le surplus d'éclats est perdu, l'appelant le voit au nombre renvoyé).
-- Renvoie (coffres ajoutés, éclats ajoutés, refus?). Écriture synchrone, puis MarkDirty et ChestState.
function ChestService.GrantEarned(
	player: Player,
	kind: Chest.ChestKind?,
	count: number,
	shards: number
): (number, number, string?)
	if not FeatureGate.IsOn("Chests", player) then
		return 0, 0, "Unavailable"
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 0, 0, "NotLoaded"
	end
	local data = profile.Data
	local wantsChest = kind ~= nil
		and ChestRules.Spec(kind) ~= nil
		and typeof(count) == "number"
		and count == count
		and count >= 1
	local amount = if wantsChest then math.floor(math.min(count, Limits.SchemaMaxChests)) else 0
	local current = if wantsChest
		then ChestOpenRules.StockOf(data.collection.chests, data.chestStock, kind :: Chest.ChestKind)
		else 0
	if wantsChest and not ChestOpenRules.CanStore(current, amount) then
		stats.refused.EarnedFull = (stats.refused.EarnedFull or 0) + 1
		print(`[Chest] {player.UserId} : réserve {kind} pleine ({current}), {amount} coffre(s) gagné(s) refusé(s)`)
		return 0, 0, "Full"
	end
	local added, shardsAdded = 0, 0
	if wantsChest then
		local chests, chestStock =
			ChestOpenRules.WithStock(data.collection.chests, data.chestStock, kind :: Chest.ChestKind, current + amount)
		data.collection.chests = chests
		data.chestStock = chestStock
		added = amount
	end
	if typeof(shards) == "number" and shards == shards and shards >= 1 then
		local currentShards = data.collection.shards
		local value =
			math.clamp(currentShards + math.floor(math.min(shards, Limits.SchemaMaxShards)), 0, Limits.SchemaMaxShards)
		data.collection.shards = value
		shardsAdded = value - currentShards
	end
	if added > 0 or shardsAdded > 0 then
		PlayerDataService.MarkDirty(player)
		ChestService.SendState(player)
	end
	return added, shardsAdded, nil
end

-- Relecture QA m-5 : la réserve du genre `kind` peut-elle recevoir `count` coffres gagnés ? (lu AVANT de verser une
-- prime, pour refuser la récupération d'une quête sans rien avoir donné). false si coffres éteints ou profil absent.
function ChestService.HasRoom(player: Player, kind: Chest.ChestKind, count: number): boolean
	if not FeatureGate.IsOn("Chests", player) or ChestRules.Spec(kind) == nil then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data
	return ChestOpenRules.CanStore(ChestOpenRules.StockOf(data.collection.chests, data.chestStock, kind), count)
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
		bought = stats.bought,
		spent = stats.spent,
		refunds = stats.refunds,
		partial = stats.partial,
	}
end

-- Clé des sources de chances qui changent sans action du joueur (chocolat qui s'achève, aurore, soir, PolicyService).
local function luckKey(player: Player): string
	local luck = LuckService.For(player)
	local restricted = RegionPolicyService.IsPaidRandomRestricted(player)
	-- DEC-123 : vitrine (prix au palier, mise en vente) : ChestState renvoyé quand un genre passe en vente ou que le
	-- palier change le prix.
	local profile = PlayerDataService.GetProfile(player)
	local shop = ""
	if profile ~= nil then
		local data = profile.Data
		local skiers = data.stats.skiersWelcomed
		local hotelDone = V1Rules.IsDone(data.v1, "Hotel")
		shop = tostring(RenownTier.TierOf(data))
		for _, kind in Chest.ChestKindList do
			shop ..= if ChestBuyRules.ForSale(kind, skiers, hotelDone) then "1" else "0"
		end
	end
	return `{luck.cocoaCups}|{luck.aurora}|{luck.eveningPct}|{restricted}|{shop}|{ChestBonusService.ViewKey(player)}`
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

function ChestService.Init()
	-- Remboursement technique d'un achat dont l'écriture aurait échoué après le débit (une seule fois, réservé).
	refundPayer = EconomyService.IssuePurchaseRefundPayer("Chest")
end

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
	-- DEC-123 : achat d'un coffre (genre). Schéma LiveRequests (1 argument, genre de la liste fermée), seau de Net, écart
	-- minimal par joueur ; réponse ActionResult (refus, ou ok avec cost, chest, item) puis ChestResult et ChestState.
	-- m-A : appel rejeté par le seau -> "Busy" aussi (le client ne reste pas sans réponse).
	Net.OnServerEvent(Network.Names.ChestBuy, LiveRequests.Validators.ChestBuy, function(player: Player, kind: unknown)
		local now = os.clock()
		if not ChestBuyRules.GapOk(lastBuyAt[player], now) then
			refuse(player, "BuyTooFast", "Busy", "ChestBuy")
			return
		end
		lastBuyAt[player] = now
		local wanted = kind :: Chest.ChestKind
		local batch, err, paid = ChestService.Buy(player, wanted)
		if batch == nil then
			refuse(player, `Buy{err or "Invalid"}`, err or "Invalid", "ChestBuy")
			return
		end
		local first = batch.results[1]
		local result: ClientContract.ActionResult = {
			action = "ChestBuy",
			ok = true,
			cost = paid, -- m-F : prix réellement débité
			chest = wanted,
			item = if first then first.id else nil,
		}
		Net.FireClient(Network.Names.ActionResult, player, result)
	end, function(player: Player)
		refuse(player, "BuyRate", "Busy", "ChestBuy")
	end)
	-- Chances par objet : lecture seule, débit par seau (Types/Network), schéma fermé (ChestOddsRules.ValidRequest).
	-- Coffres éteints pour le joueur : refus "Unavailable" (QA m-8, compté), aucune lecture du profil.
	Net.OnServerEvent(
		Network.Names.ChestOddsRequest,
		ChestOddsRules.ValidRequest,
		function(player: Player, kind: unknown)
			if not enabled(player) then
				refuse(player, "OddsOff", "Unavailable", "ChestOddsRequest")
				return
			end
			local wanted = kind :: string
			watches[player] = { kind = wanted, untilAt = os.clock() + WATCH_SECONDS }
			ChestService.SendOdds(player, wanted)
		end
	)
	Net.OnServerEvent(Network.Names.ChestSceneDone, function(...: any): boolean
		return select("#", ...) == 0
	end, function(player: Player)
		sceneSince[player] = nil
	end)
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
		lastBuyAt[player] = nil
		sceneSince[player] = nil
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
