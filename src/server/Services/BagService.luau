--!strict
-- BagService : sac d'objets à utiliser (4 places, 5 avec le sac de guide) : rangement et utilisation vérifiés par le serveur (Remotes BagUse, BagAssign), objet tenu en main, attributs du sac. Propriétaire : lead-luau-developer.
-- Collection v6, point 6 (docs/ui/SAC_ET_REVELATION.md ; DEC-097 points 18 et 20). Règles pures : Utilities/BagRules.
--
-- Garanties :
-- - ÉTEINT tant que Config/Features.Bag est faux : BagUse et BagAssign répondent "Unavailable", l'attribut BagOn reste
--   absent, rien n'est lu ni écrit.
-- - Le client n'envoie que des intentions (place, identifiant). Le serveur vérifie la possession, la catégorie
--   (Gadget), la taille du sac (5e place : sac de guide équipé), la course (RaceService : rien en course), la motoneige
--   (rien en balade) et la cadence (seau à jetons de Net + BagRules.UseGap).
-- - Seul écrivain de profile.Data.collection.bag (mutation synchrone, puis MarkDirty). L'objet tenu en main est un
--   état de SESSION (jamais sauvegardé) ; un lanceur tenu passe par SnowballService.SetEquipped.
-- - Aucun effet sur l'argent, l'XP ni la réputation : ce service ne requiert aucun service d'économie ni d'XP.
-- - Objets « Instant » : chaque service d'objet s'enregistre par BagService.RegisterUse(genre de capacité, fonction) ;
--   aucun n'est encore branché (réponse "Unavailable").
--
-- API publique :
--   BagService.RegisterUse(kind, handler)       -- handler(player, itemId): boolean (effet d'un objet « Instant »)
--   BagService.GetHeldItem(player): string?     -- objet tenu en main (session)
--   BagService.Refresh(player)                  -- republie les attributs (après un changement d'équipement)
--   BagService.GetRefusals(): { [string]: number }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BagRules = require(Shared.Utilities.BagRules)
local Catalog = require(Shared.Config.Catalog)
local ClientContract = require(Shared.Types.ClientContract)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local Features = require(Shared.Config.Features)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Station = require(Shared.Types.Station)

local PlayerDataService = require(script.Parent.PlayerDataService)
local RaceService = require(script.Parent.RaceService)
local SnowballService = require(script.Parent.SnowballService)
local SnowmobileService = require(script.Parent.SnowmobileService)

type UseHandler = (player: Player, itemId: string) -> boolean

local ATTR = ClientContract.PlayerAttributes
-- Erreur détaillée (comptée) -> erreur publique de ActionResult.
local PUBLIC_ERROR: { [string]: Station.ActionError } = {
	InvalidRequest = "Invalid",
	NotOwned = "Invalid",
	NotGadget = "Invalid",
	Empty = "Invalid",
	SlotLocked = "Locked",
	Racing = "Locked",
	Riding = "Busy",
	TooSoon = "Busy",
}

local BagService = {}

local handlers: { [string]: UseHandler } = {}
local heldSlot: { [Player]: number } = {}
local lastUseAt: { [Player]: number } = {}
local refusals: { [string]: number } = {}

local function count(reason: string)
	refusals[reason] = (refusals[reason] or 0) + 1
end

local function reply(player: Player, action: ClientContract.ActionKind, err: string?)
	if player.Parent ~= Players then
		return
	end
	local result: ClientContract.ActionResult = { action = action, ok = err == nil }
	if err ~= nil then
		result.error = PUBLIC_ERROR[err] or "Invalid"
	end
	Net.FireClient(Network.Names.ActionResult, player, result)
end

function BagService.RegisterUse(kind: string, handler: UseHandler)
	handlers[kind] = handler
end

function BagService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function BagService.GetHeldItem(player: Player): string?
	local slot = heldSlot[player]
	local profile = PlayerDataService.GetProfile(player)
	if slot == nil or profile == nil then
		return nil
	end
	local id = profile.Data.collection.bag[slot]
	return if id ~= nil and id ~= "" then id else nil
end

-- Pose l'objet tenu (0 = rien) et met le lanceur de boules à jour.
local function setHeld(player: Player, slot: number, itemId: string?)
	heldSlot[player] = if slot > 0 then slot else nil
	local gadget = if itemId ~= nil and slot > 0 then BagRules.SnowballGadget(itemId) else nil
	SnowballService.SetEquipped(player, gadget)
	player:SetAttribute(ATTR.BagInHand, slot)
end

function BagService.Refresh(player: Player)
	if not Features.Bag then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local collection = profile.Data.collection
	local size = CollectionSave.BagSize(collection.equip)
	-- Objet tenu qui n'est plus dans le sac (rangement, 5e place perdue) : rangé.
	local slot = heldSlot[player]
	if slot ~= nil and (slot > size or (collection.bag[slot] or "") == "") then
		setHeld(player, 0, nil)
	end
	player:SetAttribute(ATTR.BagOn, true)
	player:SetAttribute(ATTR.BagSlots, BagRules.EncodeSlots(collection.bag))
	player:SetAttribute(ATTR.BagSize, size)
	player:SetAttribute(ATTR.BagInHand, heldSlot[player] or 0)
end

local function onAssign(player: Player, itemId: unknown, slot: unknown)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		count("NotLoaded")
		return
	end
	local bag, err = BagRules.Assign(profile.Data.collection, slot :: number, itemId :: string)
	if bag == nil then
		count(err or "InvalidRequest")
		reply(player, "BagAssign", err or "InvalidRequest")
		return
	end
	profile.Data.collection.bag = bag
	PlayerDataService.MarkDirty(player)
	BagService.Refresh(player)
	reply(player, "BagAssign", nil)
end

local function onUse(player: Player, slot: unknown)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		count("NotLoaded")
		return
	end
	-- En motoneige : L2 et R2 servent à conduire, le sac est inactif (DEC-097 point 27).
	if SnowmobileService.IsRiding(player) then
		count("Riding")
		reply(player, "BagUse", "Riding")
		return
	end
	local now = os.clock()
	local result, err = BagRules.Use(
		profile.Data.collection,
		slot :: number,
		heldSlot[player] or 0,
		RaceService.IsRacing(player),
		lastUseAt[player] or -math.huge,
		now
	)
	if result == nil then
		count(err or "InvalidRequest")
		reply(player, "BagUse", err or "InvalidRequest")
		return
	end
	lastUseAt[player] = now
	if result.kind == "Hold" then
		setHeld(player, if result.held then slot :: number else 0, if result.held then result.itemId else nil)
		reply(player, "BagUse", nil)
		return
	end
	local entry = Catalog.ById[result.itemId]
	local capability = if entry then entry.capability else nil
	local handler = if capability then handlers[capability.kind] else nil
	if handler == nil then
		count("NoHandler")
		Net.FireClient(Network.Names.ActionResult, player, { action = "BagUse", ok = false, error = "Unavailable" })
		return
	end
	local ok, used = pcall(handler, player, result.itemId)
	if not ok then
		warn(`[Bag] Effet de {result.itemId} en erreur : {used}`)
	end
	reply(player, "BagUse", if ok and used == true then nil else "Empty")
end

-- Drapeau éteint : refus propre "Unavailable" (comme AlphaGateService).
local function refuse(player: Player, action: ClientContract.ActionKind)
	count("Disabled")
	if player.Parent == Players then
		Net.FireClient(Network.Names.ActionResult, player, { action = action, ok = false, error = "Unavailable" })
	end
end

function BagService.Init() end

function BagService.Start()
	Net.OnServerEvent(Network.Names.BagUse, BagRules.IsUseRequest, function(player: Player, slot: unknown)
		if not Features.Bag then
			refuse(player, "BagUse")
			return
		end
		onUse(player, slot)
	end)
	Net.OnServerEvent(
		Network.Names.BagAssign,
		BagRules.IsAssignRequest,
		function(player: Player, itemId: unknown, slot: unknown)
			if not Features.Bag then
				refuse(player, "BagAssign")
				return
			end
			onAssign(player, itemId, slot)
		end
	)
	if not Features.Bag then
		return
	end
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		BagService.Refresh(player)
	end)
	for _, player in Players:GetPlayers() do
		BagService.Refresh(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		heldSlot[player] = nil
		lastUseAt[player] = nil
	end)
end

return BagService
