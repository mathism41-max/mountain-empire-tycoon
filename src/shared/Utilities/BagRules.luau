--!strict
-- BagRules : règles PURES du sac d'objets à utiliser (collection v6, point 6 ; docs/ui/SAC_ET_REVELATION.md) : schéma des intentions BagUse et BagAssign, rangement (échange, possession, catégorie), utilisation (place, course, cadence), attribut BagSlots, cadence des annonces du serveur. Propriétaire : lead-luau-developer.
-- Utilisé par Services/BagService (serveur) et Controllers/BagController (client). Tests : tests/unit/BagRules.spec.
-- Aucun effet sur l'argent, l'XP ni la réputation : seules les places du sac et l'objet tenu changent.

local Alpha = require(script.Parent.Parent.Types.Alpha)
local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local CollectionSave = require(script.Parent.CollectionSave)
local Limits = require(script.Parent.Parent.Config.Limits)

type CollectionData = Alpha.CollectionData

export type BagError = "InvalidRequest" | "NotOwned" | "NotGadget" | "SlotLocked" | "Empty" | "Racing" | "TooSoon"
export type UseResult = { kind: "Hold" | "Instant", itemId: string, held: boolean }

local BagRules = {}

BagRules.MaxSlots = CollectionSave.BagSlotsMax
BagRules.UseGap = 0.4 -- s entre deux utilisations d'un même joueur (en plus du seau à jetons de la Remote)
BagRules.AnnounceGap = 60 -- s entre deux annonces sur un même serveur (docs/ui/SAC_ET_REVELATION.md §4)
BagRules.Separator = ","

local function isSlot(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value >= 1
		and value <= BagRules.MaxSlots
		and math.floor(value) == value
end

local function isItemId(value: unknown): boolean
	return typeof(value) == "string"
		and (value == "" or (#value <= Limits.CatalogIdMaxLength and string.match(value, "^%a[%w_]*$") ~= nil))
end

-- Schéma de BagUse : (slot) seulement.
function BagRules.IsUseRequest(...: unknown): boolean
	return select("#", ...) == 1 and isSlot((...))
end

-- Schéma de BagAssign : (itemId ou "", slot) seulement.
function BagRules.IsAssignRequest(...: unknown): boolean
	if select("#", ...) ~= 2 then
		return false
	end
	local itemId, slot = ...
	return isItemId(itemId) and isSlot(slot)
end

-- Objet qui peut aller dans le sac : catégories Gadget, Gear et Potion (v7, Types/Chest.BagCategories ; objets secrets
-- compris). Une potion (« Consumable ») s'utilise comme un objet « Instant » : ItemsV7Service boit une charge.
function BagRules.IsBaggable(itemId: string): boolean
	local entry = Catalog.ById[itemId]
	return entry ~= nil and Chest.BagCategories[entry.category] == true
end

-- Range `itemId` ("" = vider) dans `slot` d'une COPIE du sac. Déjà dans une autre place : échange (l'objet qui était
-- dans `slot` prend sa place). Renvoie le nouveau sac ou une erreur ; le sac d'origine n'est jamais modifié.
function BagRules.Assign(collection: CollectionData, slot: number, itemId: string): ({ string }?, BagError?)
	if not isSlot(slot) or not isItemId(itemId) then
		return nil, "InvalidRequest"
	end
	if slot > CollectionSave.BagSize(collection.equip) then
		return nil, "SlotLocked"
	end
	local bag = table.clone(collection.bag)
	for index = 1, BagRules.MaxSlots do
		bag[index] = bag[index] or ""
	end
	if itemId == "" then
		bag[slot] = ""
		return bag, nil
	end
	if not collection.owned[itemId] then
		return nil, "NotOwned"
	end
	if not BagRules.IsBaggable(itemId) then
		return nil, "NotGadget"
	end
	local previous = bag[slot]
	for index = 1, BagRules.MaxSlots do
		if bag[index] == itemId then
			bag[index] = previous
		end
	end
	bag[slot] = itemId
	return bag, nil
end

-- Utilisation de la place `slot`. `heldSlot` : place tenue en main (0 = rien) ; `lastUseAt` / `now` : horloge du
-- serveur (s). "Hold" : prendre en main (ou ranger si c'était déjà la place tenue) ; "Instant" : effet immédiat.
function BagRules.Use(
	collection: CollectionData,
	slot: number,
	heldSlot: number,
	racing: boolean,
	lastUseAt: number,
	now: number
): (UseResult?, BagError?)
	if not isSlot(slot) then
		return nil, "InvalidRequest"
	end
	if slot > CollectionSave.BagSize(collection.equip) then
		return nil, "SlotLocked"
	end
	if racing then
		return nil, "Racing"
	end
	if now - lastUseAt < BagRules.UseGap then
		return nil, "TooSoon"
	end
	local itemId = collection.bag[slot] or ""
	if itemId == "" then
		return nil, "Empty"
	end
	if not collection.owned[itemId] then
		return nil, "NotOwned"
	end
	local entry = Catalog.ById[itemId]
	if entry == nil or not Chest.BagCategories[entry.category] then
		return nil, "NotGadget"
	end
	local kind: "Hold" | "Instant" = if entry.use == "Hold" then "Hold" else "Instant"
	return { kind = kind, itemId = itemId, held = kind == "Hold" and heldSlot ~= slot }, nil
end

-- Relecture QA m2 : recharge CENTRALE d'un objet « Instant » (BagService la vérifie avant tout effet) :
-- capability.cooldown s'il est plus long, sinon DefaultInstantCooldown (objets à effet visuel seul : Thermos, Pelle).
BagRules.DefaultInstantCooldown = 3 -- s

function BagRules.InstantCooldown(itemId: string): number
	local entry = Catalog.ById[itemId]
	local capability = if entry then entry.capability else nil
	local cooldown = if capability and capability.cooldown then capability.cooldown else 0
	return math.max(cooldown, BagRules.DefaultInstantCooldown)
end

-- Secondes avant de pouvoir réutiliser l'objet (0 = prêt). `lastAt` : horloge du serveur de la dernière utilisation
-- réussie de CET objet par CE joueur (nil = jamais).
function BagRules.CooldownLeft(itemId: string, lastAt: number?, now: number): number
	if lastAt == nil then
		return 0
	end
	return math.max(0, lastAt + BagRules.InstantCooldown(itemId) - now)
end

-- Relecture QA m1 : l'objet tenu en main est-il encore celui de sa place ? Sinon BagService le range (le lanceur de
-- l'ancien objet ne doit pas rester équipé après un rangement).
function BagRules.HeldStillValid(bag: { string }, size: number, slot: number?, heldItem: string?): boolean
	if slot == nil then
		return heldItem == nil
	end
	return slot <= size and (bag[slot] or "") ~= "" and bag[slot] == heldItem
end

-- Lanceur de Config/Snowball.Gadgets pour un objet du sac tenu en main (capacité Launcher : 1 boule -> "Launcher",
-- rafale -> "LauncherBurst") ; nil pour tout autre objet.
function BagRules.SnowballGadget(itemId: string): string?
	local entry = Catalog.ById[itemId]
	local capability = if entry then entry.capability else nil
	if capability == nil or capability.kind ~= "Launcher" then
		return nil
	end
	return if (capability.count or 1) > 1 then "LauncherBurst" else "Launcher"
end

-- Attribut BagSlots : identifiants des places séparés par « , » (toujours MaxSlots champs).
function BagRules.EncodeSlots(bag: { string }): string
	local parts = table.create(BagRules.MaxSlots, "")
	for index = 1, BagRules.MaxSlots do
		local id = bag[index]
		parts[index] = if typeof(id) == "string" and isItemId(id) then id else ""
	end
	return table.concat(parts, BagRules.Separator)
end

-- Lecture de l'attribut (client) : places inconnues ou mal formées -> "".
function BagRules.DecodeSlots(value: unknown): { string }
	local bag = table.create(BagRules.MaxSlots, "")
	if typeof(value) ~= "string" then
		return bag
	end
	local index = 0
	for part in string.gmatch(value .. BagRules.Separator, "([^,]*),") do
		index += 1
		if index > BagRules.MaxSlots then
			break
		end
		bag[index] = if isItemId(part) and (part == "" or Catalog.ById[part] ~= nil) then part else ""
	end
	return bag
end

-- Cadence des annonces du serveur : une par AnnounceGap secondes ; les suivantes sont oubliées (jamais en file : une
-- annonce en retard n'a plus de sens). Diamant sans numéro (en attente) : pas d'annonce.
function BagRules.CanAnnounce(event: Chest.ServerAnnounce, lastAnnounceAt: number, now: number): boolean
	if event.kind ~= "DiamondFrost" and event.kind ~= "GoldenSnow" then
		return false
	end
	if event.kind == "DiamondFrost" and (typeof(event.serial) ~= "number" or (event.serial :: number) < 1) then
		return false
	end
	return now - lastAnnounceAt >= BagRules.AnnounceGap
end

return table.freeze(BagRules)
