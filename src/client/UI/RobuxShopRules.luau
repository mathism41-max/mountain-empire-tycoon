--!strict
-- RobuxShopRules : règles PURES de la boutique Robux du lancement (DEC-118 : pack « Pionnier », pass VIP, pass ×2) : état affiché de chaque offre, offre mise en avant, compte à rebours honnête, prix lu, aides de touches. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par les tests (tests/unit/LaunchShopUi.spec.luau). Vue : UI/RobuxShopView.
-- Règles (DEC-101, DEC-107, point-boutique-robux-lancement §5 E) :
-- - Une offre `available = false` et non possédée est MASQUÉE (produit à 0, interrupteur éteint, région) : jamais de
--   bouton grisé « bientôt » qui fait envie sans pouvoir acheter.
-- - Une offre dont la fin (`endsAt`, temps réel du serveur, secondes) est passée est masquée, même possédée (le pack
--   de bienvenue disparaît au bout de ses 7 jours, DEC-135).
-- - Le compte à rebours affiche le temps RÉEL restant (jamais un temps de jeu ni une durée inventée), sans couleur
--   d'alerte ni clignotement (aucun motif trompeur).
-- - Le prix n'est montré que s'il est fourni (lu par GetProductInfo côté Lead) : jamais de prix écrit en dur.

local RobuxShopRules = {}

export type OfferId = "Pack" | "Vip" | "X2"
export type OfferState = "Hidden" | "Available" | "Owned" | "Pending"
export type Shown = { id: OfferId, state: OfferState, price: number?, endsAt: number? }
export type Layout = { focal: Shown?, others: { Shown } }
export type Hint = { pads: { string }, keys: { string }, text: string }

-- Ordre d'affichage (le pack en premier : c'est l'offre du début de partie).
RobuxShopRules.Order = table.freeze({ "Pack", "Vip", "X2" } :: { OfferId })
-- Un achat reste « en cours » au plus ce temps sans réponse du Lead (fenêtre d'achat de Roblox laissée ouverte).
RobuxShopRules.PendingTimeout = 60
-- Compte à rebours affiché au plus 999:59:59 (une valeur absurde du serveur ne casse pas la ligne). DEC-135 (2026-12-11,
-- Lead, strict nécessaire) : 99:59:59 -> 999:59:59, le pack étant proposé 7 jours (168 h) : avec 99 h, le compte à
-- rebours aurait affiché moins que le vrai temps restant les 3 premiers jours. Présentation en jours à revoir par l'ui-ux.
RobuxShopRules.MaxCountdown = 999 * 3600 + 59 * 60 + 59

local KNOWN: { [string]: boolean } = { Pack = true, Vip = true, X2 = true }

function RobuxShopRules.IsKnown(id: any): boolean
	return typeof(id) == "string" and KNOWN[id] == true
end

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Prix en Robux affichable : entier fini >= 1, sinon nil (prix pas encore lu : le bouton dit seulement « Acheter »).
function RobuxShopRules.Price(value: any): number?
	if not finite(value) or value < 1 then
		return nil
	end
	return math.floor(value)
end

-- Chiffres groupés par 3 avec une espace fine insécable (« 1 200 ») ; même règle que Format.Money.
function RobuxShopRules.Group(value: number): string
	-- Groupes de 3 chiffres séparés par une espace fine insécable (U+202F, 3 octets), découpés de gauche à droite :
	-- string.reverse inverserait aussi les octets du séparateur (corrigé le 2026-12-10, LaunchShopUi.spec).
	local digits = string.format("%d", math.max(0, math.floor(value)))
	local head = #digits % 3
	local parts = {}
	if head > 0 then
		table.insert(parts, string.sub(digits, 1, head))
	end
	for i = head + 1, #digits, 3 do
		table.insert(parts, string.sub(digits, i, i + 2))
	end
	return table.concat(parts, "\u{202F}")
end

-- État d'une offre à l'instant `now` (secondes, horloge du serveur). `pendingId` : offre dont l'achat est en cours.
function RobuxShopRules.State(offer: any, now: number, pendingId: string?): OfferState
	if typeof(offer) ~= "table" or not RobuxShopRules.IsKnown(offer.id) then
		return "Hidden"
	end
	if finite(offer.endsAt) and offer.endsAt <= now then
		return "Hidden"
	end
	if offer.owned == true then
		return "Owned"
	end
	if offer.available ~= true then
		return "Hidden"
	end
	if pendingId ~= nil and pendingId == offer.id then
		return "Pending"
	end
	return "Available"
end

-- Offres visibles dans l'ordre (une seule par identifiant : la 1re reçue) ; la mise en avant est la 1re offre qu'on
-- peut acheter (ou en cours d'achat), sinon la 1re visible. `model.offers` mal formé : rien.
function RobuxShopRules.Layout(model: any, now: number, pendingId: string?): Layout
	local byId: { [string]: any } = {}
	local offers = if typeof(model) == "table" and typeof(model.offers) == "table" then model.offers else {}
	for _, offer in offers do
		if typeof(offer) == "table" and RobuxShopRules.IsKnown(offer.id) and byId[offer.id] == nil then
			byId[offer.id] = offer
		end
	end
	local visible: { Shown } = {}
	for _, id in RobuxShopRules.Order do
		local offer = byId[id]
		if offer ~= nil then
			local state = RobuxShopRules.State(offer, now, pendingId)
			if state ~= "Hidden" then
				table.insert(visible, {
					id = id,
					state = state,
					price = RobuxShopRules.Price(offer.priceRobux),
					endsAt = if finite(offer.endsAt) then offer.endsAt else nil,
				})
			end
		end
	end
	local focalIndex: number? = nil
	for index, shown in visible do
		if shown.state == "Available" or shown.state == "Pending" then
			focalIndex = index
			break
		end
	end
	if focalIndex == nil and #visible > 0 then
		focalIndex = 1
	end
	local others: { Shown } = {}
	for index, shown in visible do
		if index ~= focalIndex then
			table.insert(others, shown)
		end
	end
	return { focal = if focalIndex then visible[focalIndex] else nil, others = others }
end

-- Clé de mise en page : la vue ne reconstruit ses cartes que si elle change (prix, état, offre mise en avant).
function RobuxShopRules.LayoutKey(layout: Layout): string
	local parts: { string } = {}
	local function add(shown: Shown, role: string)
		table.insert(parts, `{role}:{shown.id}:{shown.state}:{shown.price or 0}:{if shown.endsAt then 1 else 0}`)
	end
	if layout.focal then
		add(layout.focal, "F")
	end
	for _, shown in layout.others do
		add(shown, "O")
	end
	return table.concat(parts, "|")
end

-- Secondes réelles restantes avant `endsAt` (0 si passé ou absent), bornées à MaxCountdown.
function RobuxShopRules.Remaining(endsAt: number?, now: number): number
	if endsAt == nil or not finite(endsAt) or not finite(now) then
		return 0
	end
	return math.clamp(math.floor(endsAt - now), 0, RobuxShopRules.MaxCountdown)
end

-- Compte à rebours « 23:41:08 » (heures sur 2 chiffres au moins) ; nil s'il ne reste rien.
function RobuxShopRules.Countdown(endsAt: number?, now: number): string?
	local left = RobuxShopRules.Remaining(endsAt, now)
	if left <= 0 then
		return nil
	end
	local hours = left // 3600
	local minutes = (left % 3600) // 60
	local seconds = left % 60
	return string.format("%02d:%02d:%02d", hours, minutes, seconds)
end

-- Faut-il un minuteur d'une seconde ? (une offre visible a une fin)
function RobuxShopRules.NeedsTicker(layout: Layout): boolean
	if layout.focal and layout.focal.endsAt ~= nil then
		return true
	end
	for _, shown in layout.others do
		if shown.endsAt ~= nil then
			return true
		end
	end
	return false
end

-- Offre à sélectionner à l'ouverture (manette) : l'offre mise en avant si on peut l'acheter, sinon la 1re autre
-- offre achetable, sinon nil (la vue sélectionne alors « Fermer »).
function RobuxShopRules.FirstChoice(layout: Layout): OfferId?
	if layout.focal and (layout.focal.state == "Available" or layout.focal.state == "Pending") then
		return layout.focal.id
	end
	for _, shown in layout.others do
		if shown.state == "Available" or shown.state == "Pending" then
			return shown.id
		end
	end
	return nil
end

-- Vrai si l'offre `id` vient de passer à « possédée » entre deux modèles (fin d'un achat : son et tampon).
function RobuxShopRules.JustOwned(before: { [string]: boolean }, layout: Layout, id: string): boolean
	if before[id] == true then
		return false
	end
	if layout.focal and layout.focal.id == id then
		return layout.focal.state == "Owned"
	end
	for _, shown in layout.others do
		if shown.id == id then
			return shown.state == "Owned"
		end
	end
	return false
end

-- Offres possédées d'un modèle (pour JustOwned).
function RobuxShopRules.OwnedSet(layout: Layout): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if layout.focal and layout.focal.state == "Owned" then
		set[layout.focal.id] = true
	end
	for _, shown in layout.others do
		if shown.state == "Owned" then
			set[shown.id] = true
		end
	end
	return set
end

-- Aides de touches : Croix achète (s'il y a quelque chose à acheter), croix directionnelle change d'offre (s'il y en
-- a plusieurs), Rond / Retour arrière ferme. `words` : Buy, Choose, Close.
function RobuxShopRules.Hints(canBuy: boolean, several: boolean, words: { [string]: string }): { Hint }
	local hints: { Hint } = {}
	if several then
		table.insert(hints, { pads = { "DPadLeft", "DPadRight" }, keys = {}, text = words.Choose })
	end
	if canBuy then
		table.insert(hints, { pads = { "ButtonA" }, keys = { words.Click }, text = words.Buy })
	end
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close })
	return hints
end

return table.freeze(RobuxShopRules)
