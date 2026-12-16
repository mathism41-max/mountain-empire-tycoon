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
--
-- Relecture QA du 2026-12-10 (docs/reports/qa-achat-coffres-2026-12-10.md) :
-- - m-A : MIN_GAP_SECONDS (2 s) entre deux achats d'un joueur, au rythme du seau de Net (1 jeton toutes les 2 s) ;
--   le client attend aussi ce délai avant d'envoyer (Controllers/ChestController), et le serveur répond "Busy" quand le
--   seau rejette ChestBuy (Net.OnServerEvent, `onRateLimited`). GapOk : règle commune.
-- - m-C : un débit qui lève une erreur APRÈS avoir retiré l'argent : Purchase relit le solde (`balance`) avant et
--   après ; le manque (LostOnFailure, borné au prix) est renvoyé à l'appelant, qui le rembourse (payeur "Chest").
-- - m-D : Commit écrit le lot (fonction `write` de l'appelant) ; si l'écriture échoue en cours de route, les champs
--   sont remis tels qu'avant puis RELUS : "RolledBack" (rien n'a changé : rembourser) ou "Partial" (un champ n'a pas pu
--   être remis : NE PAS rembourser, journaliser). Jamais un objet donné ET le prix rendu.

local Chest = require(script.Parent.Parent.Types.Chest)
local ChestOpenRules = require(script.Parent.ChestOpenRules)
local ChestRules = require(script.Parent.ChestRules)
local EconomyRules = require(script.Parent.EconomyRules)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)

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

-- Issue de Commit : "Written" (lot écrit), "RolledBack" (écriture ratée, état d'avant rétabli et relu : rembourser),
-- "Partial" (écriture ratée et état d'avant PAS rétabli : ne pas rembourser, anomalie).
export type CommitOutcome = "Written" | "RolledBack" | "Partial"

local ChestBuyRules = {}

-- m-A : écart minimal entre deux achats d'un joueur (serveur : refus "Busy" ; client : pas d'envoi). Égal à 1 / recharge
-- du seau de ChestBuy (Types/Network : capacité 2, 0,5 jeton par seconde) : un client qui respecte l'écart ne vide
-- jamais le seau.
ChestBuyRules.MIN_GAP_SECONDS = 2

-- Champs écrits par un lot (ChestService.write) : collection.<champ> et data.chestPity. Commit les photographie.
local COLLECTION_FIELDS = table.freeze({ "owned", "stars", "frost", "diamonds", "potions", "shards", "history", "bag" })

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
	-- DEC-188 / DEC-189 : un seul coffre en vente.
	if kind ~= EconomyShop.SingleChest.Kind then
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

-- m-A : un nouvel achat est-il permis à `now` (secondes, même horloge que `last`) ? `last` nil : premier achat.
function ChestBuyRules.GapOk(last: number?, now: number): boolean
	if last == nil then
		return true
	end
	if typeof(now) ~= "number" or now ~= now or typeof(last) ~= "number" or last ~= last then
		return false
	end
	-- Horloge qui recule (ne doit pas arriver avec os.clock) : refusé jusqu'à ce que l'écart soit de nouveau positif.
	return now - last >= ChestBuyRules.MIN_GAP_SECONDS
end

-- m-C : argent réellement sorti quand le débit a échoué (erreur ou refus) : baisse du solde, bornée au prix. 0 si le
-- solde n'a pas baissé ou si une des lectures est illisible (rien n'est remboursé sur un nombre douteux).
function ChestBuyRules.LostOnFailure(before: unknown, after: unknown, price: number): number
	if not isCount(before) or not isCount(after) or not EconomyRules.IsValidAmount(price) then
		return 0
	end
	local lost = (before :: number) - (after :: number)
	if lost <= 0 then
		return 0
	end
	return math.min(math.floor(lost), price)
end

-- Achat d'UN coffre : tirage sur des copies (`batchInput` : stock = 1, count = 1, aucun forçage), puis débit par
-- `debit(price)` (EconomyService.TryPay, synchrone). Le débit n'est appelé que si le tirage a produit un coffre ; le
-- lot n'est renvoyé que si le débit a réussi. L'appelant écrit le lot tout de suite, sans yield.
-- m-C : `balance` (facultatif) relit le solde ; si le débit échoue (erreur ou refus) alors que le solde a baissé, le
-- 3e retour est le montant sorti (à rembourser par l'appelant), et le refus est "Invalid" (panne, pas un manque de
-- fonds). Sinon le 3e retour vaut 0.
function ChestBuyRules.Purchase(
	batchInput: ChestOpenRules.BatchInput,
	price: number,
	rng: Random,
	debit: (cents: number) -> boolean,
	balance: (() -> number)?
): (ChestOpenRules.BatchResult?, BuyRefusal?, number)
	if not EconomyRules.IsValidAmount(price) then
		return nil, "Invalid", 0
	end
	local input = table.clone(batchInput)
	input.count = 1
	input.stock = 1
	input.rig = nil
	input.iceFloor = nil
	local batch = ChestOpenRules.Batch(input, rng)
	if batch.opened ~= 1 then
		return nil, if batch.stopped == "Cap" then "Cap" else "Invalid", 0
	end
	local readOk: boolean, before: unknown = true, nil
	if balance ~= nil then
		readOk, before = pcall(balance)
	end
	local ok, paid = pcall(debit, price)
	if not ok or paid ~= true then
		local lost = 0
		if balance ~= nil and readOk then
			local afterOk, after = pcall(balance)
			if afterOk then
				lost = ChestBuyRules.LostOnFailure(before, after, price)
			end
		end
		return nil, if lost > 0 then "Invalid" else "Funds", lost
	end
	return batch, nil, 0
end

-- m-D : écrit le lot par `write(data, batch)` (aucun yield). En cas d'erreur, remet les champs d'avant puis vérifie
-- qu'ils sont tous revenus (rawequal : les lots remplacent les tables, ils ne les modifient pas). Renvoie (issue,
-- erreur?). `data` : profil (any : type de PlayerDataService non exporté ; seuls les champs ci-dessus sont touchés).
function ChestBuyRules.Commit(
	data: any,
	batch: ChestOpenRules.BatchResult,
	write: (data: any, batch: ChestOpenRules.BatchResult) -> ()
): (CommitOutcome, string?)
	local snapOk, snapshot = pcall(function()
		local fields: { [string]: any } = {}
		for _, name in COLLECTION_FIELDS do
			fields[name] = data.collection[name]
		end
		return { collection = data.collection, fields = fields, pity = data.chestPity }
	end)
	if not snapOk then
		-- Profil illisible : rien n'est tenté, donc rien n'a changé.
		return "RolledBack", tostring(snapshot)
	end
	local written, err = pcall(write, data, batch)
	if written then
		return "Written", nil
	end
	local function same(): boolean
		if not rawequal(data.collection, snapshot.collection) or not rawequal(data.chestPity, snapshot.pity) then
			return false
		end
		for _, name in COLLECTION_FIELDS do
			if not rawequal(data.collection[name], snapshot.fields[name]) then
				return false
			end
		end
		return true
	end
	pcall(function()
		data.collection = snapshot.collection
		for _, name in COLLECTION_FIELDS do
			snapshot.collection[name] = snapshot.fields[name]
		end
		data.chestPity = snapshot.pity
	end)
	local checked, restored = pcall(same)
	if checked and restored == true then
		return "RolledBack", tostring(err)
	end
	return "Partial", tostring(err)
end

return table.freeze(ChestBuyRules)
