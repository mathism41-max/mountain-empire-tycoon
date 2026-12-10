--!strict
-- ChestBuyRules : règles PURES de l'achat d'un coffre en euros du jeu (Remote ChestBuy, DEC-123) : ordre des refus, mise en vente, et achat « tirage puis débit » en un seul pas (pas de coffre sans débit, pas de débit sans coffre). Propriétaire : lead-luau-developer.
--
-- Décisions : DEC-107 E (PolicyService : achat refusé dans un pays restreint), DEC-118 / DEC-119 / DEC-120 (prix,
-- coffres du lancement), DEC-123 (coffres ouverts au lancement, achat compris). Service : Services/ChestService
-- (gestionnaire de ChestBuy). Tests : tests/unit/ChestOpen.spec.
--
-- Ordre des contrôles (Check) : drapeau ("Unavailable") -> PolicyService ("RegionRestricted", AVANT le prix et le débit,
-- condition de DEC-123) -> profil ("NotLoaded") -> genre et prix ("Invalid") -> mise en vente ("Locked") -> solde
-- ("Funds"). Puis Purchase : tirage sur des COPIES (ChestOpenRules.Batch, aucune écriture) ; lot vide ("Cap" : éclats
-- au plafond) -> refus SANS débit ; débit refusé -> refus "Funds" SANS écriture ; sinon le lot est renvoyé et
-- l'appelant l'écrit dans le MÊME pas synchrone que le débit (aucun yield entre les deux).

local Chest = require(script.Parent.Parent.Types.Chest)
local ChestOpenRules = require(script.Parent.ChestOpenRules)
local ChestRules = require(script.Parent.ChestRules)
local EconomyRules = require(script.Parent.EconomyRules)

export type BuyRefusal = "Unavailable" | "RegionRestricted" | "NotLoaded" | "Invalid" | "Locked" | "Funds" | "Cap"

export type CheckInput = {
	kind: unknown, -- genre demandé (déjà validé par le schéma de Net ; revérifié ici)
	enabled: boolean, -- drapeau Chests pour ce joueur (FeatureGate)
	paidAllowed: boolean, -- RegionPolicyService.CheckPaidChest (faux : restreint OU réponse inconnue)
	loaded: boolean, -- profil chargé
	price: number?, -- ChestService.PriceFor (centimes) ; nil = genre inconnu
	balance: number, -- solde (centimes)
	skiers: number, -- stats.skiersWelcomed
	hotelDone: boolean, -- hôtel fini (V1Rules.IsDone(v1, "Hotel"))
}

local ChestBuyRules = {}

local function isCount(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Genre en vente ? (Types/Chest.ChestUnlock : N-ième client ET hôtel fini, 0 / false = sans condition). Un coffre peut
-- être REÇU (quête, album) avant d'être en vente.
function ChestBuyRules.ForSale(kind: unknown, skiers: unknown, hotelDone: unknown): boolean
	if typeof(kind) ~= "string" then
		return false
	end
	local spec = ChestRules.Spec(kind :: Chest.ChestKind)
	if spec == nil then
		return false
	end
	local welcomed = if isCount(skiers) then skiers :: number else 0
	if welcomed < spec.unlock.skiers then
		return false
	end
	return not spec.unlock.hotelDone or hotelDone == true
end

-- Tous les contrôles AVANT le tirage, dans l'ordre fixé ci-dessus. Renvoie (permis ?, refus).
function ChestBuyRules.Check(input: CheckInput): (boolean, BuyRefusal?)
	if not input.enabled then
		return false, "Unavailable"
	end
	if not input.paidAllowed then
		return false, "RegionRestricted"
	end
	if not input.loaded then
		return false, "NotLoaded"
	end
	if typeof(input.kind) ~= "string" or Chest.ChestKinds[input.kind :: string] ~= true then
		return false, "Invalid"
	end
	local price = input.price
	if price == nil or not EconomyRules.IsValidAmount(price) then
		return false, "Invalid"
	end
	if not ChestBuyRules.ForSale(input.kind, input.skiers, input.hotelDone) then
		return false, "Locked"
	end
	if not isCount(input.balance) or input.balance < price then
		return false, "Funds"
	end
	return true, nil
end

-- Achat d'UN coffre : tirage sur des copies (`batchInput` : stock = 1, count = 1, aucun forçage), puis débit par
-- `debit(price)` (EconomyService.TryPay, synchrone). Le débit n'est appelé que si le tirage a produit un coffre ; le
-- lot n'est renvoyé que si le débit a réussi. L'appelant écrit le lot tout de suite, sans yield.
function ChestBuyRules.Purchase(
	batchInput: ChestOpenRules.BatchInput,
	price: number,
	rng: Random,
	debit: (cents: number) -> boolean
): (ChestOpenRules.BatchResult?, BuyRefusal?)
	if not EconomyRules.IsValidAmount(price) then
		return nil, "Invalid"
	end
	local input = table.clone(batchInput)
	input.count = 1
	input.stock = 1
	input.rig = nil
	input.iceFloor = nil
	local batch = ChestOpenRules.Batch(input, rng)
	if batch.opened ~= 1 then
		return nil, if batch.stopped == "Cap" then "Cap" else "Invalid"
	end
	local ok, paid = pcall(debit, price)
	if not ok or paid ~= true then
		return nil, "Funds"
	end
	return batch, nil
end

return table.freeze(ChestBuyRules)
