--!strict
-- LiveRequests : schéma des arguments des Remotes client -> serveur des coffres, de la boutique, de l'album, des quêtes et des courses (validateurs Guard) (lot G1, DEC-089). Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue (débits, descriptions) : Types/Network. Refus tant que le service n'est pas branché :
-- Services/AlphaGateService ("Unavailable"). Testé : tests/unit/LiveContracts.spec.
--
-- Règle R3 (spec phase 4 §9) : INTENTIONS seulement. Aucun prix, montant, résultat de tirage, temps, progression ni
-- clé texte de page n'est accepté du client ; chaque validateur exige le nombre EXACT d'arguments. Les bornes sont
-- celles du FORMAT (et non de la Config du moment) : le service revérifie contre sa Config.

local Chest = require(script.Parent.Parent.Types.Chest)
local Guard = require(script.Parent.Guard)
local Quest = require(script.Parent.Parent.Types.Quest)

export type Validator = (...unknown) -> boolean

local MAX_SLOTS = 8 -- bits du champ shop.bought (LiveSave)
local MAX_PAGES = 30 -- bits du champ shop.album (LiveSave)
local MAX_BATCH = Chest.MaxOpenBatch -- coffres ouverts d'un coup au plus (constante unique, QA m5)

local function count(...: unknown): number
	return select("#", ...)
end

local VALIDATORS: { [string]: Validator } = {
	-- (kind ∈ Pine | Alpine | Summit | Glow). Prix et chances : Config/EconomyShop ; tirage : serveur.
	ChestBuy = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), Chest.ChestKinds)
	end,
	-- (kind, count?) ouvrir 1 à 10 coffres gagnés de ce genre (stock : serveur ; count absent = 1).
	ChestOpenKind = function(...: unknown): boolean
		local n = count(...)
		local kind, amount = ...
		if n == 1 then
			return Guard.OneOf(kind, Chest.ChestKinds)
		end
		return n == 2 and Guard.OneOf(kind, Chest.ChestKinds) and Guard.Integer(amount, 1, MAX_BATCH)
	end,
	-- (slot entier 1..8). Objet et prix : vitrine du serveur.
	ShopBuy = function(...: unknown): boolean
		return count(...) == 1 and Guard.Integer((...), 1, MAX_SLOTS)
	end,
	-- (page entier 1..30). Jamais une clé texte (« Rarete:Rare » de Gemini refusé).
	AlbumCollect = function(...: unknown): boolean
		return count(...) == 1 and Guard.Integer((...), 1, MAX_PAGES)
	end,
	-- (index entier 1..6). Progression et récompense : serveur.
	QuestCollect = function(...: unknown): boolean
		return count(...) == 1 and Guard.Integer((...), 1, Quest.SlotCount)
	end,
	-- () abandon de la descente en cours.
	RaceCancel = function(...: unknown): boolean
		return count(...) == 0
	end,
}

-- Ordre stable (tests, documentation, AlphaGateService).
local NAMES: { string } = {}
for name in VALIDATORS do
	table.insert(NAMES, name)
end
table.sort(NAMES)

local LiveRequests = {}

LiveRequests.Validators = table.freeze(VALIDATORS)
LiveRequests.Names = table.freeze(NAMES)

function LiveRequests.IsLiveRemote(name: string): boolean
	return VALIDATORS[name] ~= nil
end

return table.freeze(LiveRequests)
