--!strict
-- ChestLaunchRules : règles PURES des coffres du lancement (DEC-123 : achat en € du jeu dans le menu des coffres et dans « Détails » ; cadeau de glace du cadeau du jour, DEC-119 / DEC-120) : prix affiché, état du bouton d'achat (prêt, solde insuffisant, en cours, restreint), texte d'un refus du serveur, annonce du coffre de glace. Propriétaire : ui-ux.
-- Aucune Instance, aucun service (lisible par tests/unit/ChestLaunchUi.spec). Vues : UI/ChestPicker, UI/ChestOddsView,
-- UI/DailyGift. Spécification : docs/ui/COFFRES_ACHAT_UI.md.
-- Règles :
-- - Le client ne décide RIEN : le prix vient du serveur (ChestState.prices, centimes), le solde de l'attribut Cents ;
--   le serveur revérifie tout (PolicyService, prix, solde) avant le débit. Ces règles ne font que l'affichage.
-- - Prix écrit en entier : « 12 345 € » (groupes séparés par U+202F comme RobuxShopRules.Group, espace insécable avant
--   « € »). DEC-126 : euros entiers (Config/MoneyDisplay.UnitsPerEuro = 1) ; si le réglage revient à 100, centimes
--   seulement s'il y en a (« 12 345,50 € »). Jamais arrondi : le joueur paie ce qu'il lit.
-- - « Il te manque X € » : le manque EXACT (centimes compris s'il y en a), jamais moins que la vérité.
-- - Ton neutre (CHANCES_PAR_OBJET, RELECTURE_COFFRES_LANCEMENT) : aucun compte à rebours, aucun « plus que », aucun
--   point d'exclamation sur l'achat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Format"))
local RobuxShopRules = require(script.Parent:WaitForChild("RobuxShopRules"))

local ChestLaunchRules = {}

export type BuyState = "Hidden" | "Ready" | "Funds" | "Pending" | "Restricted"
export type BuyInput = {
	price: any, -- centimes (ChestState.prices[genre]) ; absent ou invalide : pas en vente pour ce joueur
	balance: any, -- centimes (attribut Cents) ; inconnu : traité comme 0 (le serveur décide de toute façon)
	pending: boolean?, -- un achat de CE coffre attend la réponse du serveur
	restricted: boolean?, -- PolicyService : achat en € interdit à ce joueur
}
export type BuyView = {
	state: BuyState,
	text: string, -- texte du bouton (vide si Hidden ; message bienveillant si Restricted)
	enabled: boolean, -- bouton actif (sinon grisé : couleur Off + raison écrite)
	note: string?, -- « Il te manque 300 € » (Funds)
	price: number?,
}
export type IceGift = {
	kind: string, -- "IceEpic" | "IceKey" (genre de ChestOddsRequest)
	label: string, -- « Coffre de glace » | « Clé de glace »
	alone: boolean, -- le coffre est TOUT le cadeau (2e cadeau : ni argent ni boost)
}

-- Un achat reste « en cours » au plus ce temps sans réponse du serveur (s) : le bouton revient, avec un message.
ChestLaunchRules.PendingTimeout = 10

local NBSP = "\u{00A0}"
local MAX_CENTS = 2 ^ 53

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Prix en centimes affichable : entier fini >= 1 (au plus 2^53), sinon nil (coffre pas en vente pour ce joueur).
function ChestLaunchRules.Price(value: any): number?
	if not finite(value) or value < 1 or value > MAX_CENTS then
		return nil
	end
	return math.floor(value)
end

-- Montant en unités stockées -> « 12 345 € » (DEC-126 : 1 unité = 1 €). Négatif ou invalide : « 0 € ».
-- (Avec 100 unités par euro : « 12 345,50 € », « 0,40 € ».)
function ChestLaunchRules.Euros(cents: any): string
	local value = if finite(cents) then math.clamp(math.floor(cents), 0, MAX_CENTS) else 0
	local perEuro = Format.UnitsPerEuro
	local euros = value // perEuro
	local rest = value % perEuro
	local text = RobuxShopRules.Group(euros)
	if rest > 0 then
		text ..= "," .. string.format(`%0{Format.Decimals}d`, rest)
	end
	return text .. NBSP .. "€"
end

-- Centimes qui manquent pour payer `price` avec `balance` (0 si le solde suffit ou si le prix est inconnu).
function ChestLaunchRules.Missing(price: any, balance: any): number
	local p = ChestLaunchRules.Price(price)
	if p == nil then
		return 0
	end
	local b = if finite(balance) then math.max(0, math.floor(balance)) else 0
	return math.max(0, p - b)
end

-- État du bouton d'achat d'un coffre. `strings` : Strings.Chest.Buy (Label, Pending, Missing) ; `restrictedText` :
-- Strings.Odds.Restricted (message bienveillant déjà écrit).
function ChestLaunchRules.View(input: BuyInput, strings: any, restrictedText: string): BuyView
	local price = ChestLaunchRules.Price(input.price)
	if price == nil then
		return { state = "Hidden", text = "", enabled = false, note = nil, price = nil }
	end
	if input.restricted == true then
		return { state = "Restricted", text = restrictedText, enabled = false, note = nil, price = price }
	end
	local label = string.gsub(strings.Label, "{price}", ChestLaunchRules.Euros(price))
	if input.pending == true then
		return { state = "Pending", text = strings.Pending, enabled = false, note = nil, price = price }
	end
	local missing = ChestLaunchRules.Missing(price, input.balance)
	if missing > 0 then
		local note = string.gsub(strings.Missing, "{amount}", ChestLaunchRules.Euros(missing))
		return { state = "Funds", text = label, enabled = false, note = note, price = price }
	end
	return { state = "Ready", text = label, enabled = true, note = nil, price = price }
end

-- Texte d'un refus du serveur (ActionResult.error de ChestBuy). "Funds" : le manque exact si le prix est connu.
-- `strings` : Strings.Chest.Buy ; `fallback(code)` : Strings.RefonteError (refus communs).
function ChestLaunchRules.RefusalText(
	code: any,
	strings: any,
	restrictedText: string,
	price: any,
	balance: any,
	fallback: (code: string?) -> string
): string
	local key = if typeof(code) == "string" then code else "Unavailable"
	if key == "RegionRestricted" then
		return restrictedText
	end
	if key == "Funds" then
		local missing = ChestLaunchRules.Missing(price, balance)
		if missing > 0 then
			return (string.gsub(strings.Missing, "{amount}", ChestLaunchRules.Euros(missing)))
		end
		return strings.Errors.Funds
	end
	local own = (strings.Errors :: any)[key]
	if typeof(own) == "string" then
		return own
	end
	return fallback(key)
end

-- Coffre de glace annoncé par l'attribut DailyIce ("IceEpic" | "IceKey" | "") pour le PROCHAIN cadeau. `alone` :
-- second retour de DailyRules.IceGift(DailyStreak) (le coffre est tout le cadeau). `strings` : Strings.Refonte.Daily
-- (IceChest, IceKey). nil : aucun coffre de glace (ou coffres éteints pour ce joueur).
function ChestLaunchRules.IceGift(attribute: any, alone: boolean, strings: any): IceGift?
	if attribute == "IceEpic" then
		return { kind = "IceEpic", label = strings.IceChest, alone = alone }
	elseif attribute == "IceKey" then
		return { kind = "IceKey", label = strings.IceKey, alone = alone }
	end
	return nil
end

-- Texte du cadeau montré en grand : le contenu du jour + le coffre de glace, ou le coffre seul (2e cadeau).
function ChestLaunchRules.GiftText(content: string, ice: IceGift?): string
	if ice == nil then
		return content
	end
	if ice.alone or content == "" then
		return ice.label
	end
	return `{content} + {ice.label}`
end

-- Plancher du coffre de glace (ChestResult.ice : "Epic" | "Legendary") -> titre de la scène d'ouverture
-- (`strings` : Strings.Chest.Ice : Epic, Legendary). nil hors coffre de glace.
function ChestLaunchRules.IceTitle(floor: any, strings: any): string?
	if typeof(floor) ~= "string" or floor == "" then
		return nil
	end
	local text = (strings :: any)[floor]
	return if typeof(text) == "string" then text else strings.Other
end

return table.freeze(ChestLaunchRules)
