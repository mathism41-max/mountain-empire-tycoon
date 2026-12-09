--!strict
-- BagController : branche le sac d'objets à utiliser (collection v6, point 6) : attributs du serveur -> UI/GadgetBag.SetSlots, touches (L2 maintenu + croix, L2 + R2, clavier 1 à 5) -> UseSlot, intentions BagUse / BagAssign, et annonces du serveur (Remote ServerAnnounce) -> UI/ServerBanner.Show. Propriétaire : lead-luau-developer.
-- Spécification : docs/ui/SAC_ET_REVELATION.md §1 et §4 (mode Hold de UI/GadgetBagRules). Serveur : Services/BagService,
-- Services/AnnounceService. Touches : Config/InputActions (contextes BagHold et Bag).
--
-- ÉTEINT tant que le serveur ne pose pas l'attribut BagOn (Config/Features.Bag) : contextes BagHold et Bag inactifs,
-- aucune intention envoyée. Les annonces sont affichées dès qu'elles arrivent (le serveur limite leur cadence).
-- Le client n'envoie que des intentions (place ; objet et place) : possession, taille, course et cadence sont vérifiées
-- par le serveur. Aucun état de jeu n'est décidé ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BagRules = require(Utilities:WaitForChild("BagRules"))
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))

local UI = script.Parent.Parent:WaitForChild("UI")
local GadgetBag = require(UI:WaitForChild("GadgetBag"))
local ServerBanner = require(UI:WaitForChild("ServerBanner"))
local Strings = require(UI:WaitForChild("Strings"))

local InputController = require(script.Parent:WaitForChild("InputController"))

local ATTR = ClientContract.PlayerAttributes
local SLOT_ACTIONS = { "BagSlot1", "BagSlot2", "BagSlot3", "BagSlot4", "BagSlot5" }

local player = Players.LocalPlayer

local BagController = {}

local modifierHeld = false

-- Pendant une balade en motoneige, le sac est inactif : L2 et R2 servent à conduire (DEC-097 point 27, QA m11 ; le
-- serveur refuse aussi BagUse). Le masquage du sac à l'écran est fait par l'ui-ux (GadgetBag / Refonte).
local function riding(): boolean
	local value = player:GetAttribute(ATTR.SnowmobileState)
	return typeof(value) == "string" and value ~= ""
end

local function isOn(): boolean
	return player:GetAttribute(ATTR.BagOn) == true and not riding()
end

-- Nom affiché d'un objet : Strings.Collection.Items[id] quand l'ui-ux l'aura écrit ; sinon le nom de repli de la Config
-- (Catalog.FallbackNames, relecture QA m5) ; sinon l'identifiant.
local function itemName(itemId: string): string
	local collection = (Strings :: any).Collection
	local items = if typeof(collection) == "table" then collection.Items else nil
	local name = if typeof(items) == "table" then items[itemId] else nil
	if typeof(name) == "table" then
		name = name.Name
	end
	if typeof(name) == "string" then
		return name
	end
	return Catalog.FallbackNames[itemId] or itemId
end

-- Attributs du serveur -> vues des places.
local function refreshSlots()
	local ids = BagRules.DecodeSlots(player:GetAttribute(ATTR.BagSlots))
	local size = player:GetAttribute(ATTR.BagSize)
	local count = if typeof(size) == "number" then math.clamp(math.floor(size), 4, BagRules.MaxSlots) else 4
	local views = {}
	for slot = 1, BagRules.MaxSlots do
		local id = ids[slot]
		local entry = if id ~= "" then Catalog.ById[id] else nil
		views[slot] = if entry
			then {
				item = {
					id = id,
					name = itemName(id),
					rarity = entry.rarity,
					use = entry.use or "Instant",
				},
			}
			else {}
	end
	GadgetBag.SetSlots(views :: any, count)
	local inHand = player:GetAttribute(ATTR.BagInHand)
	GadgetBag.SetInHand(if typeof(inHand) == "number" and inHand >= 1 then inHand else nil)
end

-- Contextes : BagHold quand le sac est proposé ; Bag pendant L2 maintenu (manette) ou hors manette (clavier 1 à 5).
local function refreshContexts()
	local on = isOn()
	InputController.SetContext("BagHold", on)
	local gamepad = InputController.GetDevice() == "Gamepad"
	InputController.SetContext("Bag", on and (modifierHeld or not gamepad))
	if not on and modifierHeld then
		modifierHeld = false
		GadgetBag.SetModifierHeld(false)
	end
end

local function setModifier(value: boolean)
	modifierHeld = value and isOn()
	GadgetBag.SetModifierHeld(modifierHeld)
	refreshContexts()
end

-- Annonce du serveur -> bannière (le nom de l'objet est écrit ici, jamais envoyé en texte libre).
local function onAnnounce(event: unknown)
	if typeof(event) ~= "table" then
		return
	end
	local raw = event :: { [string]: any }
	if typeof(raw.kind) ~= "string" or typeof(raw.playerName) ~= "string" then
		return
	end
	local itemId = raw.itemId
	ServerBanner.Show({
		kind = raw.kind,
		playerName = raw.playerName,
		userId = if typeof(raw.userId) == "number" then raw.userId else nil,
		itemName = if typeof(itemId) == "string" and Catalog.ById[itemId] then itemName(itemId) else nil,
		serial = if typeof(raw.serial) == "number" then raw.serial else nil,
	})
end

function BagController.Init() end

function BagController.Start()
	GadgetBag.SetHandlers({
		use = function(slot: number)
			if isOn() then
				Net.FireServer(Network.Names.BagUse, slot)
			end
		end,
		assign = function(itemId: string, slot: number)
			if isOn() then
				Net.FireServer(Network.Names.BagAssign, itemId, slot)
			end
		end,
	})
	local modifier = InputController.GetAction("BagModifier")
	if modifier then
		modifier.Pressed:Connect(function()
			setModifier(true)
		end)
		modifier.Released:Connect(function()
			setModifier(false)
		end)
	end
	for slot, name in SLOT_ACTIONS do
		local action = InputController.GetAction(name :: any)
		if action then
			action.Pressed:Connect(function()
				-- Manette sans L2 maintenu (contexte resté actif d'un passage au clavier) : la touche est ignorée.
				if InputController.GetDevice() == "Gamepad" and not modifierHeld then
					return
				end
				GadgetBag.UseSlot(slot)
			end)
		end
	end
	for _, attribute in { ATTR.BagSlots, ATTR.BagSize, ATTR.BagInHand } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshSlots)
	end
	player:GetAttributeChangedSignal(ATTR.BagOn):Connect(function()
		refreshContexts()
		refreshSlots()
	end)
	player:GetAttributeChangedSignal(ATTR.SnowmobileState):Connect(refreshContexts)
	InputController.DeviceChanged:Connect(refreshContexts)
	Net.OnClientEvent(Network.Names.ServerAnnounce, onAnnounce)
	refreshContexts()
	if isOn() then
		refreshSlots()
	end
end

return BagController
