--!strict
-- CollectionDebug : commandes MET_Debug de la collection v6 (dérogations ChestsOn / BagOn / RenownOn, coffres, objets, éclats, pitié, tirage forcé, numéros de série). Propriétaire : lead-luau-developer.
-- Enregistrées par Services/DebugService (Studio seulement : la BindableFunction MET_Debug n'existe qu'en Studio).
-- DEC-097 point 30 : chaque commande qui ÉCRIT exige Studio ET un store de test (« _DEV » ou mémoire,
-- PlayerDataService.CanResetProfile) ; jamais sur un profil de production. Aucune Remote.
--
-- Commandes (D = ServerScriptService.MET_Debug) :
--   D:Invoke("ChestsOn", on?, cible?)                 -> dérogation « Chests » du joueur (coffres, numéros de série)
--   D:Invoke("BagOn", on?, cible?)                    -> dérogation « Bag » (sac, objets à utiliser)
--   D:Invoke("RenownOn", on?, cible?)                 -> dérogation « Renown » (paliers 6 à 10 pour les quartiers ;
--                                                        ni l'argent ni le schéma ne changent)
--   D:Invoke("Collection", cible?)                    -> possédés, étoiles, givrés, diamants, éclats, réserve, pitié,
--                                                        sac, équipement, historique
--   D:Invoke("GiveChests", genre, n, cible?)          -> réserve du genre + n (bornée 0..99)
--   D:Invoke("GiveItem", id, cible?)                  -> objet du catalogue possédé
--   D:Invoke("Shards", n, cible?)                     -> éclats fixés à n
--   D:Invoke("ChestPity", genre, { c1, c2 } | c1, cible?) -> compteurs de garantie du genre
--   D:Invoke("ChestRig", "Frost" | "DiamondFrost" | "Off", cible?) -> prochaine ouverture forcée (Studio)
--   D:Invoke("ChestOpen", genre, n?, cible?)          -> ouverture par le chemin du serveur (même que la Remote)
--   D:Invoke("ChestBuy", genre, cible?)               -> DEC-123 : achat par le chemin du serveur (ChestService.Buy :
--                                                        PolicyService, prix, mise en vente, débit réel) ; store de test
--   D:Invoke("Serials", id | cible?, cible?)          -> état de SerialService (+ lecture SEULE du compteur d'un objet)
--   D:Invoke("SerialsOffline", on?)                   -> compteur injoignable simulé (Studio)
--   D:Invoke("SerialRetry", cible?)                   -> nouvel essai immédiat des diamants en attente
--   D:Invoke("LaunchPool")                            -> DEC-156 : contrôle « 100 % fini » de la liste de lancement
--                                                        (Utilities/LaunchPool.Complete), LECTURE seule
--
-- API publique :
--   CollectionDebug.Register(commands, resolvePlayer, noPlayer)
--   CollectionDebug.Help: { string }

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local Chest = require(Shared.Types.Chest)
local ChestOpenRules = require(Shared.Utilities.ChestOpenRules)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local Companions = require(Shared.Config.Companions)
local LaunchPool = require(Shared.Utilities.LaunchPool)
local RaritySkinRules = require(Shared.Utilities.RaritySkinRules)
local RaritySkins = require(Shared.Config.RaritySkins)
local WiredCapabilities = require(Shared.Utilities.WiredCapabilities)
local WornFx = require(Shared.Config.WornFx)

local ChestService = require(script.Parent.ChestService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SerialService = require(script.Parent.SerialService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local CollectionDebug = {}

CollectionDebug.Help = table.freeze({
	"ChestsOn [true|false] [cible]  (Studio + store de test : drapeau Chests ignoré pour ce joueur)",
	"BagOn [true|false] [cible]  (Studio + store de test : drapeau Bag ignoré pour ce joueur)",
	"RenownOn [true|false] [cible]  (Studio + store de test : paliers 6 à 10 pour les quartiers, argent inchangé)",
	"Collection [cible]",
	"GiveChests <Pine|Alpine|Summit|Glow> <n> [cible]  (store de test)",
	"GiveItem <id du catalogue> [cible]  (store de test)",
	"Shards <n> [cible]  (store de test)",
	"ChestPity <genre> <{c1, c2}|c1> [cible]  (store de test)",
	"ChestRig <Frost|DiamondFrost|Off> [cible]  (Studio : prochaine ouverture forcée)",
	"ChestOpen <genre> [n 1..10] [cible]  (chemin du serveur, comme la Remote)",
	"ChestBuy <genre> [cible]  (store de test : achat réel en € du jeu, chemin de la Remote ChestBuy)",
	"Serials [id|cible] [cible]  (état ; avec un id : lecture SEULE du compteur)",
	"SerialsOffline [true|false]  (Studio : compteur injoignable simulé)",
	"SerialRetry [cible]",
	"LaunchPool  (DEC-161 : contrôle « 100 % fini » des 43 objets et des Limited de coffre, lecture seule)",
})

-- DEC-156 : sonde du contrôle « 100 % fini » d'après ce qui EXISTE aujourd'hui dans le jeu. Modèle : un modèle du
-- même nom sous ReplicatedStorage.MET_Assets, ou le modèle du compagnon (Config/Companions). Hôte d'effet : une entrée
-- de Config/WornFx. Capacité branchée : registre Utilities/WiredCapabilities (2026-12-11 : motoneige). Son propre,
-- animation, hôte RarityFx par catégorie : AUCUN registre par objet n'existe encore (COLLECTION_LANCEMENT §1) : la
-- sonde répond « absent » et le contrôle le dit.
local function worldProbe(): LaunchPool.Probe
	local assets = ReplicatedStorage:FindFirstChild("MET_Assets")
	local function assetNamed(name: string?): boolean
		return assets ~= nil and name ~= nil and assets:FindFirstChild(name, true) ~= nil
	end
	local function inWornFx(id: string): boolean
		for _, group in WornFx :: any do
			if typeof(group) == "table" and group[id] ~= nil then
				return true
			end
		end
		return false
	end
	return {
		hasModel = function(id: string): boolean
			local key = (Companions.Items :: any)[id]
			local spec = if key then (Companions.Models :: any)[key] else nil
			-- 2026-12-11 : habillage de rareté d'une glisse (Config/RaritySkins) = son modèle de base, déjà importé.
			local family = RaritySkinRules.LookFor(id)
			local base = if family then RaritySkins.Families[family].model else nil
			return assetNamed(id) or (spec ~= nil and assetNamed(spec.model)) or assetNamed(base)
		end,
		hasFxHost = inWornFx,
		soundId = function(_id: string): string?
			return nil
		end,
		hasAnimation = function(_id: string): boolean
			return false
		end,
		rarityFxHost = function(_id: string): boolean
			return false
		end,
		capabilityWired = WiredCapabilities.IsWired,
	}
end

local function count(map: { [string]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local function isKind(value: unknown): boolean
	return typeof(value) == "string" and Chest.ChestKinds[value :: any] == true
end

function CollectionDebug.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	local function override(feature: FeatureGate.Feature)
		return function(on: unknown, target: unknown): Reply
			local player = resolvePlayer(target)
			if player == nil then
				return noPlayer(target)
			end
			local done = FeatureGate.SetOverride(feature, player, on ~= false)
			return {
				ok = done,
				error = if done then nil else "Studio + store _DEV ou mémoire seulement",
				feature = feature,
				on = FeatureGate.IsOn(feature, player),
				override = FeatureGate.HasOverride(feature, player),
			}
		end
	end
	commands.ChestsOn = override("Chests")
	commands.BagOn = override("Bag")
	commands.RenownOn = override("Renown")

	commands.Collection = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			return { ok = false, error = "profil non chargé" }
		end
		local data = profile.Data
		local collection = data.collection
		local stock: { [string]: number } = {}
		local pity: { [string]: { number } } = {}
		for _, kind in Chest.ChestKindList do
			stock[kind] = ChestOpenRules.StockOf(collection.chests, data.chestStock, kind)
			pity[kind] = ChestOpenRules.PitySlice(data.chestPity, kind)
		end
		return {
			ok = true,
			chestsOn = FeatureGate.IsOn("Chests", player),
			bagOn = FeatureGate.IsOn("Bag", player),
			owned = count(collection.owned),
			catalog = #Catalog.Order,
			stars = count(collection.stars),
			frost = count(collection.frost),
			diamonds = table.clone(collection.diamonds),
			shards = collection.shards,
			stock = stock,
			pity = pity,
			bag = table.clone(collection.bag),
			bagSize = CollectionSave.BagSize(collection.equip),
			equip = table.clone(collection.equip),
			history = #collection.history,
			lastOpened = collection.history[#collection.history],
		}
	end

	commands.GiveChests = function(kind: unknown, n: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not isKind(kind) or typeof(n) ~= "number" or n ~= n then
			return { ok = false, error = "GiveChests <Pine|Alpine|Summit|Glow> <n>" }
		end
		local stock = ChestService.GiveChests(player, kind :: Chest.ChestKind, n :: number)
		return {
			ok = stock ~= nil,
			stock = stock,
			error = if stock then nil else "Studio + store de test, profil chargé",
		}
	end

	commands.LaunchPool = function(): Reply
		local problems = LaunchPool.Complete(worldProbe())
		local listProblems = LaunchPool.ListProblems()
		print(`[Collection] LaunchPool : {#problems} objet(s) incomplet(s), liste : {#listProblems} problème(s)`)
		for _, problem in problems do
			print(`[Collection]   {problem}`)
		end
		return {
			ok = #problems == 0 and #listProblems == 0,
			on = LaunchPool.IsOn(),
			pool = #Catalog.LaunchPool,
			incomplete = problems,
			list = listProblems,
		}
	end
	commands.GiveItem = function(itemId: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if typeof(itemId) ~= "string" or Catalog.ById[itemId] == nil then
			return { ok = false, error = `objet inconnu du catalogue : {tostring(itemId)}` }
		end
		local done = ChestService.DebugGrant(player, itemId)
		return { ok = done, item = itemId, error = if done then nil else "Studio + store de test, profil chargé" }
	end

	commands.Shards = function(n: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if typeof(n) ~= "number" then
			return { ok = false, error = "Shards <n>" }
		end
		local value = ChestService.DebugSetShards(player, n)
		return { ok = value ~= nil, shards = value, error = if value then nil else "Studio + store de test" }
	end

	commands.ChestPity = function(kind: unknown, counters: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local list: { number } = {}
		if typeof(counters) == "number" then
			list = { counters }
		elseif typeof(counters) == "table" then
			for index, value in counters :: { any } do
				if typeof(index) == "number" and typeof(value) == "number" then
					list[index] = value
				end
			end
		end
		if not isKind(kind) or #list == 0 then
			return { ok = false, error = "ChestPity <genre> <{c1, c2}|c1>" }
		end
		local done = ChestService.SetPity(player, kind :: Chest.ChestKind, list)
		local reply: Reply = ChestService.GetDebugState(player)
		reply.ok = done
		reply.error = if done then nil else "Studio + store de test, profil chargé"
		return reply
	end

	commands.ChestRig = function(variant: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local rig: ChestOpenRules.Rig? = if variant == "Frost"
			then "Frost"
			elseif variant == "DiamondFrost" then "DiamondFrost"
			else nil
		if rig == nil and variant ~= "Off" and variant ~= nil then
			return { ok = false, error = "ChestRig <Frost|DiamondFrost|Off>" }
		end
		local done = ChestService.SetRig(player, rig)
		return { ok = done, rig = rig, error = if done then nil else "Studio et store de test seulement" }
	end

	commands.ChestOpen = function(kind: unknown, n: unknown, target: unknown): Reply
		-- ChestOpen <genre> <cible> : le nombre est facultatif.
		if typeof(n) ~= "number" and n ~= nil and target == nil then
			target, n = n, nil
		end
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not isKind(kind) then
			return { ok = false, error = "ChestOpen <Pine|Alpine|Summit|Glow> [n 1..10]" }
		end
		local amount = if typeof(n) == "number" and n == n then math.clamp(math.floor(n), 1, Chest.MaxOpenBatch) else 1
		local state = ChestService.GetDebugState(player)
		local rig = state.rig
		ChestService.SetRig(player, nil)
		local batch, err = ChestService.Open(player, kind :: Chest.ChestKind, amount, rig)
		if batch == nil then
			return { ok = false, error = err }
		end
		local lines: { string } = {}
		for _, result in batch.results do
			local serial = if result.serial ~= nil then ` n°{result.serial}` else ""
			local extra = if result.secret then ` + secret {result.secret}` else ""
			local dup = if result.duplicate then ` (doublon, +{result.shards} éclats)` else ""
			table.insert(lines, `{result.rarity} {result.id} {result.variant}{serial}{dup}{extra}`)
		end
		return {
			ok = true,
			opened = batch.opened,
			stopped = batch.stopped,
			results = lines,
			newDiamonds = batch.newDiamonds,
			shards = batch.shards,
		}
	end

	commands.ChestBuy = function(kind: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio et store de test seulement" }
		end
		if not isKind(kind) then
			return { ok = false, error = "ChestBuy <Pine|Alpine|Summit|Glow>" }
		end
		local price = ChestService.PriceFor(player, kind :: Chest.ChestKind)
		local batch, err, paid = ChestService.Buy(player, kind :: Chest.ChestKind)
		local state = ChestService.GetDebugState(player)
		if batch == nil then
			return { ok = false, error = err, price = price, refused = state.refused }
		end
		local first = batch.results[1]
		return {
			ok = true,
			price = paid or price, -- m-F : prix réellement débité
			item = if first then `{first.rarity} {first.id} {first.variant}` else nil,
			bought = state.bought,
			spent = state.spent,
		}
	end

	commands.Serials = function(first: unknown, second: unknown): Reply
		local itemId = if typeof(first) == "string" and Catalog.ById[first] ~= nil then first else nil
		local target = if itemId then second else first
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local reply: Reply = SerialService.GetDebugState(player)
		reply.ok = true
		if itemId ~= nil then
			reply.counter = SerialService.ReadCounter(itemId)
		end
		return reply
	end

	commands.SerialsOffline = function(on: unknown): Reply
		local done = SerialService.SetOffline(on ~= false)
		local reply: Reply = SerialService.GetDebugState(nil)
		reply.ok = done
		reply.error = if done then nil else "Studio seulement"
		return reply
	end

	commands.SerialRetry = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		SerialService.RetryNow(player)
		local reply: Reply = SerialService.GetDebugState(player)
		reply.ok = true
		return reply
	end
end

return CollectionDebug
