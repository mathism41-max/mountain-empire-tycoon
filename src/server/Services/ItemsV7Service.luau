--!strict
-- ItemsV7Service : effets serveur des nouveaux objets du catalogue v7 (COFFRES_V7 §4 et §5) : potions (chocolat, thermos, affiche), aurore du serveur (SkyAurora), attributs d'affichage, commandes MET_Debug. ÉTEINT tant que Config/Features.ItemsV7 = false. Propriétaire : lead-luau-developer.
--
-- - Entrées : objets « Instant » / « Consumable » du sac, par BagService.RegisterUse(genre de capacité) : VariantLuck
--   (chocolat), SpeedBoost (thermos), Affluence (affiche), AuroraBiome (aurore). Le client n'envoie que « utiliser la
--   place N » (Remote BagUse, déjà validée par BagService : possession, catégorie, cadence, course, motoneige).
-- - Règles pures : Utilities/PotionRules (charges, minuteurs, refus sans dépense), Utilities/AuroraRules (recharge du
--   propriétaire, une aurore par serveur, ciel calme). Calculer sur des COPIES -> écrire le profil -> MarkDirty.
-- - Sauvegarde : collection.potions (`pc`), collection.potionEnds (`pa`), collection.auroraNext (`au`).
-- - Argent : AUCUN crédit ici. L'affiche est lue par Services/CustomerSpend, le chocolat et l'aurore par
--   Services/LuckService (tirage des coffres), le thermos par SpeedBonus (source posée dans MovementService au Start ;
--   course lue par RaceService : bonus 0).
-- - DEC-136 point 2 (bonus des coffres, sac éteint) : Remote ConsumableUse(identifiant) : lancer une potion gardée
--   (chocolat, thermos, affiche) ou l'aurore HORS du sac (« Utiliser maintenant » à la révélation, ou plus tard).
--   Intention seulement (PotionRules.ValidUse) ; mêmes règles que le sac (PotionRules.Drink, AuroraRules) ; refus sans
--   rien dépenser. Aurore : d'abord l'aurore OFFERTE par un coffre (ChestBonusService.TakeAuroraGift : ciel libre
--   seulement, la recharge `au` du propriétaire n'est pas touchée), sinon l'aurore du catalogue possédée (`au`).
--   Réponse : ActionResult { action = "ConsumableUse", ok, error?, item, endsAt?, waitSeconds? }. QA-B4 : un appel
--   rejeté par le seau de Net reçoit aussi sa réponse, error = "Busy" (sans item : le schéma n'a pas été lu).
--   Client : Controllers/ConsumablesController (intention Use, vue des potions, minuteurs, aurore, radio).
-- - Drapeau éteint : chaque utilisation est refusée (false -> BagService répond « Empty ») sans rien dépenser ;
--   aucun attribut publié. Dérogation Studio par joueur : MET_Debug « ItemsV7On » (FeatureGate, store _DEV).
--
-- API :
--   ItemsV7Service.AuroraActive(): boolean
--   ItemsV7Service.CocoaCups(player): number
--   ItemsV7Service.SpeedBonus(player, racing): number      -- fraction (0,10) hors course, 0 sinon
--   ItemsV7Service.Refresh(player)                         -- republie les attributs du joueur
--   ItemsV7Service.AddCharges(player, itemId, n): number   -- charges de potion données (pack « Pionnier », RobuxShopService)
--   ItemsV7Service.Register(commands, resolvePlayer, noPlayer) / Help

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AuroraRules = require(Shared.Utilities.AuroraRules)
local ClientContract = require(Shared.Types.ClientContract)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local EconomyShop = require(Shared.Config.EconomyShop)
local Features = require(Shared.Config.Features)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PotionRules = require(Shared.Utilities.PotionRules)
local RenownTier = require(Shared.Utilities.RenownTier)
local SpendRules = require(Shared.Utilities.SpendRules)

local BagService = require(script.Parent.BagService)
local ChestBonusService = require(script.Parent.ChestBonusService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local FeatureGate = require(script.Parent.FeatureGate)
local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RaceService = require(script.Parent.RaceService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes
local WATTR = ClientContract.WorldAttributes
local FEATURE: FeatureGate.Feature = "ItemsV7"
local REFRESH_SECONDS = 2

local ItemsV7Service = {}

local sky: AuroraRules.SkyState = AuroraRules.NewSky()
local refusals: { [string]: number } = {}
local radioGrants = 0 -- radios données par la progression depuis le démarrage (DEC-107 C, diagnostic)

local function count(reason: string)
	refusals[reason] = (refusals[reason] or 0) + 1
end

local function collectionOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	return if typeof(collection) == "table" then collection else nil
end

local function endsOf(collection: any): PotionRules.PotionEnds
	local ends = collection.potionEnds
	if typeof(ends) ~= "table" then
		return { cocoa1 = 0, cocoa2 = 0, speed = 0, poster = 0 }
	end
	return ends
end

function ItemsV7Service.AuroraActive(): boolean
	return (Features.ItemsV7 or FeatureGate.AnyOverride(FEATURE)) and AuroraRules.IsActive(sky, os.time())
end

function ItemsV7Service.CocoaCups(player: Player): number
	if not FeatureGate.IsOn(FEATURE, player) then
		return 0
	end
	local collection = collectionOf(player)
	return if collection then PotionRules.CocoaCups(endsOf(collection), os.time()) else 0
end

function ItemsV7Service.SpeedBonus(player: Player, racing: boolean): number
	if not FeatureGate.IsOn(FEATURE, player) then
		return 0
	end
	local collection = collectionOf(player)
	return if collection then PotionRules.SpeedBonus(endsOf(collection), os.time(), racing) else 0
end

local function setAttr(instance: Instance, name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

-- DEC-107 C : radio DONNÉE par la progression (palier de renommée Config/EconomyShop.Radio.GrantTier, calculé d'après
-- les ouvreurs possédés : Utilities/RenownTier.TierOf). Une seule écriture : bit de possession (copie puis écriture),
-- MarkDirty, attribut RadioGiftAt (célébration côté client). Un joueur qui la possède déjà (coffre d'avant DEC-107)
-- la garde : rien n'est écrit. Drapeau ItemsV7 éteint : jamais appelée (Refresh sort avant).
local function grantRadioIfDue(player: Player, collection: any)
	local radioId = EconomyShop.Radio.ItemId
	local owned = collection.owned
	if typeof(owned) ~= "table" or owned[radioId] == true then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or (profile.Data :: any).collection ~= collection then
		return
	end
	if not SpendRules.RadioDue(false, RenownTier.TierOf(profile.Data)) then
		return
	end
	local copy = table.clone(owned)
	copy[radioId] = true
	collection.owned = copy
	PlayerDataService.MarkDirty(player)
	radioGrants += 1
	setAttr(player, PATTR.RadioGiftAt, os.time())
	print(`[ItemsV7] {player.UserId} reçoit la radio de la station (palier {EconomyShop.Radio.GrantTier}, DEC-107 C)`)
end

function ItemsV7Service.Refresh(player: Player)
	local on = FeatureGate.IsOn(FEATURE, player)
	local collection = if on then collectionOf(player) else nil
	if collection ~= nil then
		grantRadioIfDue(player, collection)
	end
	if collection == nil then
		for _, name in
			{
				PATTR.CocoaCups,
				PATTR.CocoaEnds,
				PATTR.SpeedPotionEnds,
				PATTR.PosterEnds,
				PATTR.PotionCharges,
				PATTR.AuroraNext,
				PATTR.AuroraOwned,
				PATTR.RadioOwned,
				PATTR.SpendFactor,
			}
		do
			setAttr(player, name, nil)
		end
		return
	end
	local now = os.time()
	local ends = endsOf(collection)
	local potions = if typeof(collection.potions) == "table" then collection.potions else {}
	local charges: { string } = {}
	for index, id in CollectionSave.PotionIds do
		charges[index] = tostring(potions[id] or 0)
	end
	setAttr(player, PATTR.CocoaCups, PotionRules.CocoaCups(ends, now))
	setAttr(player, PATTR.CocoaEnds, `{ends.cocoa1}|{ends.cocoa2}`)
	setAttr(player, PATTR.SpeedPotionEnds, ends.speed)
	setAttr(player, PATTR.PosterEnds, ends.poster)
	setAttr(player, PATTR.PotionCharges, table.concat(charges, "|"))
	setAttr(player, PATTR.AuroraNext, if typeof(collection.auroraNext) == "number" then collection.auroraNext else 0)
	local owned = collection.owned
	setAttr(player, PATTR.AuroraOwned, typeof(owned) == "table" and owned[PotionRules.AuroraId] == true)
	setAttr(player, PATTR.RadioOwned, CustomerSpend.OwnsRadio(player))
	setAttr(player, PATTR.SpendFactor, math.round(CustomerSpend.Factor(player) * 1000) / 1000)
end

local function publishSky()
	local on = Features.ItemsV7 or FeatureGate.AnyOverride(FEATURE)
	local now = os.time()
	local active = on and AuroraRules.IsActive(sky, now)
	setAttr(Workspace, WATTR.AuroraUntil, if on then (if active then sky.activeUntil else 0) else nil)
	setAttr(Workspace, WATTR.AuroraCalmUntil, if on then sky.calmUntil else nil)
	local owner = if active then Players:GetPlayerByUserId(sky.ownerUserId) else nil
	setAttr(
		Workspace,
		WATTR.AuroraOwner,
		if on then (if owner then owner.DisplayName elseif active then "?" else "") else nil
	)
end

-- Boire une potion (chocolat, thermos, affiche) : charge dépensée seulement si l'effet est appliqué. Renvoie (bu,
-- refus?, fin de l'effet?).
local function drinkCore(player: Player, itemId: string): (boolean, string?, number?)
	if not FeatureGate.IsOn(FEATURE, player) then
		count("Disabled")
		return false, "Unavailable", nil
	end
	local collection = collectionOf(player)
	if collection == nil then
		count("NotLoaded")
		return false, "NotLoaded", nil
	end
	local potions = if typeof(collection.potions) == "table" then collection.potions else {}
	local result, err = PotionRules.Drink(potions, endsOf(collection), itemId, os.time())
	if result == nil then
		count(err or "Refused")
		return false, err or "Empty", nil
	end
	collection.potions = result.potions
	collection.potionEnds = result.ends
	PlayerDataService.MarkDirty(player)
	ItemsV7Service.Refresh(player)
	local ends = result.ends
	local endsAt = if result.effect == "Speed"
		then ends.speed
		elseif result.effect == "Poster" then ends.poster
		else math.max(ends.cocoa1, ends.cocoa2)
	return true, nil, endsAt
end

-- Sac : même chose, refus transmis au sac (QA m2 : vraie raison jusqu'au client).
local function drink(player: Player, itemId: string): boolean
	local ok, err = drinkCore(player, itemId)
	if not ok and err ~= "Unavailable" and err ~= "NotLoaded" then
		BagService.NoteRefusal(player, err or "Empty")
	end
	return ok
end

-- Lancer l'aurore (SkyAurora) : une charge par propriétaire toutes les 4 h, une aurore par serveur, puis 20 min de calme.
-- `gift` (DEC-136 point 2) : aurore OFFERTE par un coffre : seul le ciel du serveur compte, la recharge `au` n'est ni
-- lue ni écrite ; la charge offerte est consommée dans le même pas. Renvoie (lancée, refus?, secondes d'attente, fin).
local function auroraCore(player: Player, gift: boolean): (boolean, string?, number, number?)
	if not FeatureGate.IsOn(FEATURE, player) then
		count("Disabled")
		return false, "Unavailable", 0, nil
	end
	local collection = collectionOf(player)
	if collection == nil then
		count("NotLoaded")
		return false, "NotLoaded", 0, nil
	end
	local now = os.time()
	local ownerNext = if gift then 0 elseif typeof(collection.auroraNext) == "number" then collection.auroraNext else 0
	local ok, refusal, seconds = AuroraRules.CanStart(sky, ownerNext, now)
	if not ok then
		count(refusal or "Refused")
		return false, refusal or "Empty", seconds, nil
	end
	if gift and not ChestBonusService.TakeAuroraGift(player) then
		return false, "Empty", 0, nil
	end
	local nextSky, nextCharge = AuroraRules.Start(player.UserId, now)
	sky = nextSky
	if not gift then
		collection.auroraNext = nextCharge
		PlayerDataService.MarkDirty(player)
	end
	publishSky()
	ItemsV7Service.Refresh(player)
	return true, nil, 0, sky.activeUntil
end

local function startAurora(player: Player, _itemId: string): boolean
	local ok, refusal, seconds = auroraCore(player, false)
	if not ok and refusal ~= "Unavailable" and refusal ~= "NotLoaded" then
		BagService.NoteRefusal(player, refusal or "Empty", seconds) -- QA m2 : « Le ciel se repose : encore X min »
	end
	return ok
end

-- DEC-136 point 2 : Remote ConsumableUse (sac éteint). Aurore : offerte d'abord, sinon celle du catalogue possédée.
local function onConsumableUse(player: Player, itemArg: unknown)
	local itemId = itemArg :: string -- schéma déjà vérifié par Net (PotionRules.ValidUse)
	local ok: boolean, refusal: string?, wait: number, endsAt: number? = false, nil, 0, nil
	if itemId == PotionRules.AuroraId then
		local collection = collectionOf(player)
		if ChestBonusService.HasAuroraGift(player) then
			ok, refusal, wait, endsAt = auroraCore(player, true)
		elseif collection and typeof(collection.owned) == "table" and collection.owned[itemId] == true then
			ok, refusal, wait, endsAt = auroraCore(player, false)
		else
			refusal = if FeatureGate.IsOn(FEATURE, player) then "Empty" else "Unavailable"
		end
	else
		ok, refusal, endsAt = drinkCore(player, itemId)
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "ConsumableUse",
			ok = ok,
			error = refusal :: any,
			item = itemId,
			endsAt = endsAt,
			waitSeconds = if wait > 0 then wait else nil,
		} :: ClientContract.ActionResult
	)
end

-- Boutique Robux (pack « Pionnier », DEC-107) : ajoute `charges` charges d'une potion du catalogue (thermos), au plus
-- EconomyShop.Surprises.PotionStackMax ; la potion devient possédée (utilisable par le sac). Fonctionne drapeau ItemsV7
-- éteint (la sauvegarde des potions est toujours active ; boire reste refusé tant que le drapeau est éteint).
-- Synchrone. Renvoie le nombre de charges réellement ajoutées (0 : profil absent, potion inconnue, réserve pleine) ;
-- l'appelant garde le reste en attente.
function ItemsV7Service.AddCharges(player: Player, itemId: string, charges: number): number
	local collection = collectionOf(player)
	if collection == nil or table.find(CollectionSave.PotionIds, itemId) == nil then
		return 0
	end
	local wanted = if typeof(charges) == "number" and charges == charges then math.max(0, math.floor(charges)) else 0
	local potions = if typeof(collection.potions) == "table" then table.clone(collection.potions) else {}
	local current = potions[itemId] or 0
	local added = math.clamp(EconomyShop.Surprises.PotionStackMax - current, 0, wanted)
	if added <= 0 then
		return 0
	end
	potions[itemId] = current + added
	collection.potions = potions
	if typeof(collection.owned) == "table" then
		collection.owned[itemId] = true
	end
	PlayerDataService.MarkDirty(player)
	ItemsV7Service.Refresh(player)
	return added
end

function ItemsV7Service.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function ItemsV7Service.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	commands.ItemsV7On = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		ItemsV7Service.Refresh(player)
		publishSky()
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
		}
	end
	-- Potion(id, charges, joueur?) : fixe les charges d'une potion (Studio, dérogation requise).
	commands.Potion = function(itemId: unknown, charges: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() or not FeatureGate.IsOn(FEATURE, player) then
			return { ok = false, error = "Studio + store _DEV + ItemsV7On requis" }
		end
		if typeof(itemId) ~= "string" or table.find(CollectionSave.PotionIds, itemId) == nil then
			return { ok = false, error = "potion inconnue", choices = CollectionSave.PotionIds }
		end
		local collection = collectionOf(player)
		if collection == nil then
			return { ok = false, error = "profil non chargé" }
		end
		local n = if typeof(charges) == "number" then math.clamp(math.floor(charges), 0, 10) else 1
		local potions = if typeof(collection.potions) == "table" then table.clone(collection.potions) else {}
		potions[itemId] = n
		collection.potions = potions
		collection.owned[itemId] = true
		PlayerDataService.MarkDirty(player)
		ItemsV7Service.Refresh(player)
		return { ok = true, potions = potions }
	end
	-- AuroraReset(joueur?) : recharge prête et ciel du serveur libre (Studio).
	commands.AuroraReset = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local collection = collectionOf(player)
		if collection then
			collection.auroraNext = 0
			PlayerDataService.MarkDirty(player)
		end
		sky = AuroraRules.NewSky()
		publishSky()
		ItemsV7Service.Refresh(player)
		return { ok = true }
	end
	commands.ItemsV7 = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local collection = collectionOf(player)
		local profile = PlayerDataService.GetProfile(player)
		return {
			ok = true,
			on = FeatureGate.IsOn(FEATURE, player),
			potions = if collection then collection.potions else nil,
			potionEnds = if collection then collection.potionEnds else nil,
			auroraNext = if collection then collection.auroraNext else nil,
			sky = table.clone(sky),
			now = os.time(),
			cocoaCups = ItemsV7Service.CocoaCups(player),
			radio = CustomerSpend.OwnsRadio(player),
			radioGrantTier = EconomyShop.Radio.GrantTier,
			renownTier = if profile then RenownTier.TierOf(profile.Data) else nil,
			radioGrants = radioGrants,
			spendPermanent = CustomerSpend.Permanent(player),
			spendTemporary = CustomerSpend.Temporary(player),
			refusals = ItemsV7Service.GetRefusals(),
		}
	end
end

ItemsV7Service.Help = {
	"ItemsV7On(on?, joueur?) : dérogation Studio des objets v7 (potions, aurore, radio, pourboires)",
	"Potion(id, charges, joueur?) : fixe les charges (PotionLuckCocoa, PotionSpeed, PosterAdvert)",
	"AuroraReset(joueur?) : charge d'aurore prête et ciel du serveur libre",
	"ItemsV7(joueur?) : état (charges, fins, aurore, radio, facteurs de dépense, refus)",
}

function ItemsV7Service.Init()
	BagService.RegisterUse("VariantLuck", drink)
	BagService.RegisterUse("SpeedBoost", drink)
	BagService.RegisterUse("Affluence", drink)
	BagService.RegisterUse("AuroraBiome", startAurora)
end

function ItemsV7Service.Start()
	-- QA-B4 : seau vide -> réponse "Busy" (le client ne reste pas sans réponse ; Net borne la cadence des réponses).
	Net.OnServerEvent(Network.Names.ConsumableUse, PotionRules.ValidUse, onConsumableUse, function(player: Player)
		count("Busy")
		Net.FireClient(
			Network.Names.ActionResult,
			player,
			{ action = "ConsumableUse", ok = false, error = "Busy" } :: ClientContract.ActionResult
		)
	end)
	-- Thermos de vitesse (COFFRES_V7 §5.2) : MovementService relit ce bonus une fois par seconde ; 0 en course.
	MovementService.SetSpeedBonusSource(function(player: Player): number
		return ItemsV7Service.SpeedBonus(player, RaceService.IsRacing(player))
	end)
	task.spawn(function()
		while true do
			task.wait(REFRESH_SECONDS)
			publishSky()
			for _, player in Players:GetPlayers() do
				ItemsV7Service.Refresh(player)
			end
		end
	end)
end

return ItemsV7Service
