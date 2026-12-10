--!strict
-- RobuxShopRules : règles PURES de la boutique Robux (reçus idempotents, état du pack dans la sauvegarde, fenêtre de 24 h, versement, ×2 du pack dans le groupe des temporaires, conversion au pass ×2, budget des multiplicateurs). Propriétaire : lead-luau-developer.
--
-- Aucun service, aucune Instance, aucune horloge : `now` est toujours passé par l'appelant (Services/RobuxShopService).
-- Testé par tests/unit/RobuxShop.spec. Valeurs : Config/Monetization (COFFRES_V7 §17, §18).
--
-- Sauvegarde (sans nouvelle version du schéma, voir docs/TechnicalArchitecture.md « Boutique Robux ») : le champ
-- existant `processedPurchases` ({ [string]: entier }, réservé à la boutique depuis la v1, recopié tel quel par
-- tous les serveurs depuis) porte :
--   - les reçus : clé = PurchaseId de Roblox, valeur = os.time() de l'attribution (au plus ReceiptHistoryMax, les plus
--     anciens sortent d'abord : un reçu accordé n'est jamais renvoyé par Roblox) ;
--   - l'état du pack sous des clés RÉSERVÉES qui commencent par « ~ » (jamais un PurchaseId) : ~pkOffer, ~pkBuy,
--     ~pkPaid, ~pkX2, ~pkTh (absentes = 0).
-- Un serveur d'avant ce lot garde ces clés telles quelles (Types/PlayerData.reconcile recopie toute clé texte à
-- valeur entière) : aucun retour en arrière ne peut effacer un achat.

local Monetization = require(script.Parent.Parent.Config.Monetization)
local RobuxShop = require(script.Parent.Parent.Types.RobuxShop)

type PackSave = RobuxShop.PackSave
type PackStatus = RobuxShop.PackStatus
type ReceiptDecision = RobuxShop.ReceiptDecision
type Purchases = { [string]: number }

local RobuxShopRules = {}

local KEY_OFFER = "~pkOffer"
local KEY_BUY = "~pkBuy"
local KEY_PAID = "~pkPaid"
local KEY_X2 = "~pkX2"
local KEY_THERMOS = "~pkTh"
RobuxShopRules.ReservedPrefix = "~"
RobuxShopRules.Keys =
	table.freeze({ Offer = KEY_OFFER, Buy = KEY_BUY, Paid = KEY_PAID, X2 = KEY_X2, Thermos = KEY_THERMOS })

local PURCHASE_ID_MAX = 64
-- Horloge du serveur reculée ou valeur sauvegardée dans le futur : tolérance avant de la ramener à `now`.
local CLOCK_SKEW_SECONDS = 300

local function isInt(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

local function finite(value: unknown, fallback: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

function RobuxShopRules.BoostSecondsMax(): number
	return Monetization.Pack.BoostPlayMinutes * 60
end

function RobuxShopRules.WindowSeconds(): number
	return Monetization.Pack.WindowHours * 3600
end

-- ===== Reçus =====

-- PurchaseId de Roblox acceptable comme clé : texte de 1 à 64 caractères, sans le préfixe réservé.
function RobuxShopRules.IsValidPurchaseId(id: unknown): boolean
	return typeof(id) == "string"
		and #id >= 1
		and #id <= PURCHASE_ID_MAX
		and string.sub(id, 1, 1) ~= RobuxShopRules.ReservedPrefix
end

function RobuxShopRules.HasReceipt(purchases: Purchases, purchaseId: string): boolean
	return RobuxShopRules.IsValidPurchaseId(purchaseId) and purchases[purchaseId] ~= nil
end

-- Reçus gardés (clés non réservées), du plus ancien au plus récent (égalité : ordre des clés).
function RobuxShopRules.Receipts(purchases: Purchases): { { id: string, at: number } }
	local list = {}
	for key, at in purchases do
		if typeof(key) == "string" and string.sub(key, 1, 1) ~= RobuxShopRules.ReservedPrefix then
			table.insert(list, { id = key, at = finite(at, 0) })
		end
	end
	table.sort(list, function(a, b)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.id < b.id
	end)
	return list
end

-- Inscrit un reçu (MUTE `purchases`), puis retire les plus anciens au-delà de `max` (jamais celui qu'on vient d'inscrire).
function RobuxShopRules.AddReceipt(purchases: Purchases, purchaseId: string, now: number, max: number?)
	local limit = math.max(1, math.floor(max or Monetization.ReceiptHistoryMax))
	purchases[purchaseId] = math.max(0, math.floor(finite(now, 0)))
	local list = RobuxShopRules.Receipts(purchases)
	local extra = #list - limit
	local index = 1
	while extra > 0 and index <= #list do
		local entry = list[index]
		if entry.id ~= purchaseId then
			purchases[entry.id] = nil
			extra -= 1
		end
		index += 1
	end
end

export type ReceiptContext = {
	purchases: Purchases?, -- profile.Data.processedPurchases ; nil = profil non chargé (ou en cours de départ)
	purchaseId: unknown, -- ReceiptInfo.PurchaseId
	now: number,
	-- Reçus inscrits en mémoire mais pas encore confirmés sur disque pendant CETTE session (table du service).
	pending: { [string]: boolean },
	-- Attribue l'achat. SYNCHRONE (aucun yield) : l'attribution et l'inscription du reçu partent donc dans le MÊME
	-- instantané de sauvegarde. Renvoie false (+ raison) si l'achat est refusé SANS rien avoir modifié.
	grant: () -> (boolean, string?),
	save: () -> boolean, -- sauvegarde immédiate (yield) ; false = écriture non confirmée
	max: number?,
}

-- ProcessReceipt idempotent (skills roblox-security-review §2, roblox-data) :
--   - profil non chargé -> NotProcessedYet (Roblox renverra le reçu) ;
--   - reçu déjà inscrit : déjà confirmé sur disque -> Granted (jamais de double crédit) ; inscrit mais pas encore
--     confirmé -> nouvelle sauvegarde : Granted seulement si elle réussit ;
--   - sinon : attribution + inscription dans le même pas synchrone, puis sauvegarde ; Granted seulement si elle
--     réussit. Écriture ratée -> NotProcessedYet : l'attribution reste en mémoire AVEC son reçu (elles partiront
--     ensemble à la prochaine écriture), et le reçu renvoyé ne sera pas attribué une seconde fois. Si aucune écriture ne
--     réussit jamais (serveur planté), rien n'a été persisté : le reçu renvoyé est attribué ailleurs, une fois.
-- Deuxième valeur : détail pour le journal ("NotLoaded" | "InvalidId" | "Duplicate" | "Saved" | "SaveFailed" |
-- "Refused:<raison>" | "GrantError").
function RobuxShopRules.ProcessReceipt(ctx: ReceiptContext): (ReceiptDecision, string)
	local purchases = ctx.purchases
	if purchases == nil then
		return "NotProcessedYet", "NotLoaded"
	end
	if not RobuxShopRules.IsValidPurchaseId(ctx.purchaseId) then
		return "NotProcessedYet", "InvalidId"
	end
	local purchaseId = ctx.purchaseId :: string
	if purchases[purchaseId] ~= nil then
		if not ctx.pending[purchaseId] then
			return "Granted", "Duplicate"
		end
		if ctx.save() then
			ctx.pending[purchaseId] = nil
			return "Granted", "Saved"
		end
		return "NotProcessedYet", "SaveFailed"
	end
	local okCall, granted, refusal = pcall(ctx.grant)
	if not okCall then
		return "NotProcessedYet", "GrantError"
	end
	if granted ~= true then
		return "NotProcessedYet", `Refused:{refusal or "?"}`
	end
	-- Même pas synchrone que l'attribution (aucun yield entre les deux).
	RobuxShopRules.AddReceipt(purchases, purchaseId, ctx.now, ctx.max)
	ctx.pending[purchaseId] = true
	if ctx.save() then
		ctx.pending[purchaseId] = nil
		return "Granted", "Saved"
	end
	return "NotProcessedYet", "SaveFailed"
end

-- ===== État du pack (clés réservées de processedPurchases) =====

-- Lecture défensive : valeurs absentes, négatives ou non entières -> 0 ; ×2 et thermos bornés à la Config.
function RobuxShopRules.ReadPack(purchases: Purchases): PackSave
	local function get(key: string, max: number): number
		local value = purchases[key]
		if not isInt(value) then
			return 0
		end
		return math.clamp(value :: number, 0, max)
	end
	return {
		offeredAt = get(KEY_OFFER, 2 ^ 53),
		boughtAt = get(KEY_BUY, 2 ^ 53),
		deliveredAt = get(KEY_PAID, 2 ^ 53),
		boostLeft = get(KEY_X2, RobuxShopRules.BoostSecondsMax()),
		thermosOwed = get(KEY_THERMOS, Monetization.Pack.Thermos),
	}
end

-- Écrit l'état (MUTE `purchases`) ; une valeur nulle retire la clé (sauvegarde plus courte).
function RobuxShopRules.WritePack(purchases: Purchases, pack: PackSave)
	local function put(key: string, value: number)
		local v = math.max(0, math.floor(finite(value, 0)))
		purchases[key] = if v > 0 then v else nil
	end
	put(KEY_OFFER, pack.offeredAt)
	put(KEY_BUY, pack.boughtAt)
	put(KEY_PAID, pack.deliveredAt)
	put(KEY_X2, pack.boostLeft)
	put(KEY_THERMOS, pack.thermosOwed)
end

-- ===== Fenêtre de l'offre (24 h réelles depuis la 1re proposition, une seule fois) =====

function RobuxShopRules.OfferEndsAt(pack: PackSave): number?
	if pack.offeredAt <= 0 then
		return nil
	end
	return pack.offeredAt + RobuxShopRules.WindowSeconds()
end

function RobuxShopRules.Status(pack: PackSave, now: number): PackStatus
	if pack.boughtAt > 0 then
		return "Bought"
	end
	local endsAt = RobuxShopRules.OfferEndsAt(pack)
	if endsAt == nil then
		return "Hidden"
	end
	if now >= endsAt then
		return "Expired"
	end
	return "Offered"
end

-- Peut-on proposer le pack maintenant ? (drapeau, produit créé et carnet atteint : décidés par l'appelant)
-- Renvoie le nouvel état : offeredAt posé à `now` s'il ne l'était pas. Une date sauvegardée dans le futur (horloge
-- reculée) est ramenée à `now` (la fenêtre ne s'allonge jamais au-delà de 24 h).
function RobuxShopRules.StartOffer(pack: PackSave, now: number): (PackSave, boolean)
	local out = table.clone(pack)
	if out.offeredAt <= 0 then
		out.offeredAt = now
		return out, true
	end
	if out.offeredAt > now + CLOCK_SKEW_SECONDS then
		out.offeredAt = now
		return out, true
	end
	return out, false
end

-- Intention d'achat du pack : refusée si déjà acheté ("Owned"), pas encore proposé ("Phase") ou fenêtre passée
-- ("Unavailable"). Un REÇU arrivé après la fin de la fenêtre (fenêtre d'achat ouverte à 23:59) est quand même accordé
-- (MarkBought ne regarde pas la fenêtre) : le joueur a payé.
function RobuxShopRules.CanBuyPack(pack: PackSave, now: number): (boolean, string?)
	local status = RobuxShopRules.Status(pack, now)
	if status == "Bought" then
		return false, "Owned"
	elseif status == "Hidden" then
		return false, "Phase"
	elseif status == "Expired" then
		return false, "Unavailable"
	end
	return true, nil
end

-- Attribution du reçu du pack (le versement de l'argent et du ×2 suit, au carnet : Deliver). "Owned" si déjà acheté.
function RobuxShopRules.MarkBought(pack: PackSave, now: number): (boolean, PackSave, string?)
	if pack.boughtAt > 0 then
		return false, pack, "Owned"
	end
	local out = table.clone(pack)
	out.boughtAt = math.max(1, now)
	if out.offeredAt <= 0 then
		out.offeredAt = out.boughtAt
	end
	out.thermosOwed = Monetization.Pack.Thermos
	return true, out, nil
end

-- ===== Versement (argent, ×2, compensation du pass) =====

-- Recette de BASE par minute (centimes) : R_ref du joueur SANS pass ×2, VIP, soirs, potions ni boosts (radio et
-- quartiers compris, ils sont gagnés), divisée par RefDivisor (CAP_MARGIN). Entrée invalide -> 0.
function RobuxShopRules.BaseCentsPerMinute(refCentsPerMinute: number): number
	local ref = finite(refCentsPerMinute, 0)
	if ref <= 0 then
		return 0
	end
	return ref / Monetization.Pack.RefDivisor
end

-- Montant versé au carnet : max(MinCents, RefMinutes × base) ; propriétaire du pass ×2 : + PassCompMinutes × base (ses
-- 30 min de ×2 deviennent des €, jamais 40 + ×2 ; COFFRES_V7 §17.1, contrôle P6).
function RobuxShopRules.PackCents(baseCentsPerMinute: number, ownsX2: boolean): number
	local base = math.max(0, finite(baseCentsPerMinute, 0))
	local spec = Monetization.Pack
	local cents = math.max(spec.MinCents, math.floor(spec.RefMinutes * base))
	if ownsX2 then
		cents += math.floor(spec.PassCompMinutes * base)
	end
	return cents
end

-- Versement (une seule fois) : renvoie (versé ?, nouvel état, centimes, secondes de ×2). Refus : pas acheté, déjà versé.
function RobuxShopRules.Deliver(
	pack: PackSave,
	now: number,
	baseCentsPerMinute: number,
	ownsX2: boolean
): (boolean, PackSave, number, number)
	if pack.boughtAt <= 0 or pack.deliveredAt > 0 then
		return false, pack, 0, 0
	end
	local out = table.clone(pack)
	out.deliveredAt = math.max(1, now)
	local boost = if ownsX2 then 0 else RobuxShopRules.BoostSecondsMax()
	out.boostLeft = boost
	return true, out, RobuxShopRules.PackCents(baseCentsPerMinute, ownsX2), boost
end

-- Pass ×2 acquis pendant le ×2 du pack : les secondes restantes deviennent autant de recette de base en € (au prorata :
-- 12 min restantes = 12 min de recette), et le ×2 du pack s'arrête. Renvoie (nouvel état, centimes, secondes converties).
function RobuxShopRules.ConvertBoost(pack: PackSave, baseCentsPerMinute: number): (PackSave, number, number)
	local left = pack.boostLeft
	if left <= 0 or pack.deliveredAt <= 0 then
		return pack, 0, 0
	end
	local out = table.clone(pack)
	out.boostLeft = 0
	local base = math.max(0, finite(baseCentsPerMinute, 0))
	return out, math.floor(left / 60 * base), left
end

-- ===== ×2 du pack dans le groupe des temporaires (Fête, boost gagné, ×2 du pack : le plus fort seulement) =====

-- Le ×2 du pack s'applique-t-il maintenant ? Il ATTEND (sans perdre de secondes) quand un autre temporaire du groupe
-- vaut autant ou plus (Fête ×2, boost gagné ×3 à ×5).
function RobuxShopRules.BoostApplies(pack: PackSave, otherMultiplier: number): boolean
	return pack.deliveredAt > 0 and pack.boostLeft > 0 and finite(otherMultiplier, 1) < Monetization.Pack.BoostMult
end

-- Multiplicateur du groupe : max(autres, ×2 du pack s'il s'applique), jamais le produit, au plus TempGroupCap.
function RobuxShopRules.GroupMultiplier(pack: PackSave, otherMultiplier: number): number
	local other = math.max(1, finite(otherMultiplier, 1))
	local applied = if RobuxShopRules.BoostApplies(pack, other) then Monetization.Pack.BoostMult else 1
	return math.min(math.max(other, applied), Monetization.Budget.TempGroupCap)
end

-- Une seconde (ou `seconds`) de jeu en ligne : le ×2 du pack ne s'use que s'il s'applique.
function RobuxShopRules.TickBoost(pack: PackSave, otherMultiplier: number, seconds: number): PackSave
	local step = math.max(0, math.floor(finite(seconds, 0)))
	if step <= 0 or not RobuxShopRules.BoostApplies(pack, otherMultiplier) then
		return pack
	end
	local out = table.clone(pack)
	out.boostLeft = math.max(0, out.boostLeft - step)
	return out
end

-- ===== Budget des multiplicateurs permanents (COFFRES_V7 §18) =====

-- Facteur PERMANENT des passes (pass ×2 × VIP) ; borné pour que (radio × passes) ne dépasse jamais Budget.Permanent.
function RobuxShopRules.PassFactor(ownsX2: boolean, ownsVip: boolean, radioFactor: number?): number
	local passes = (if ownsX2 then Monetization.X2.Multiplier else 1)
		* (if ownsVip then Monetization.Vip.MoneyFactor else 1)
	local radio = math.max(1, finite(radioFactor or 1, 1))
	return math.max(1, math.min(passes, Monetization.Budget.Permanent / radio))
end

-- Offre visible ? (identifiant Roblox créé)
function RobuxShopRules.OfferVisible(id: unknown): boolean
	return isInt(id) and (id :: number) > 0
end

return table.freeze(RobuxShopRules)
