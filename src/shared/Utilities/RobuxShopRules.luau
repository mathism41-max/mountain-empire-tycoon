--!strict
-- RobuxShopRules : règles PURES de la boutique Robux (reçus idempotents, état du pack dans la sauvegarde, fenêtre de 7 jours (DEC-135), versement, ×2 du pack dans le groupe des temporaires, conversion au pass ×2, budget des multiplicateurs). Propriétaire : lead-luau-developer.
--
-- Aucun service, aucune Instance, aucune horloge : `now` est toujours passé par l'appelant (Services/RobuxShopService).
-- Testé par tests/unit/RobuxShop.spec. Valeurs : Config/Monetization (COFFRES_V7 §17, §18).
--
-- Sauvegarde (sans nouvelle version du schéma, voir docs/TechnicalArchitecture.md « Boutique Robux ») : le champ
-- existant `processedPurchases` ({ [string]: entier }, réservé à la boutique depuis la v1, recopié tel quel par
-- tous les serveurs depuis) porte :
--   - les reçus : clé = PurchaseId de Roblox, valeur = os.time() de l'attribution (au plus ReceiptHistoryMax, les plus
--     anciens sortent d'abord). Relecture QA SAV-08 : Roblox RENVOIE un reçu accordé si la réponse PurchaseGranted
--     s'est perdue ; l'historique doit donc couvrir les achats récents (voir Config/Monetization.ReceiptHistoryMax) ;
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

-- ===== Intention du client =====

-- Remote RobuxShopBuy(offerId) : offre connue (RobuxShop.OfferSet), rien d'autre (SEC-04, audit anti-triche du
-- 2026-12-11 : nombre EXACT d'arguments).
function RobuxShopRules.IsValidBuy(offerId: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and typeof(offerId) == "string" and RobuxShop.OfferSet[offerId] == true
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
-- Relecture QA m-2 (2026-12-10) : jamais non plus un reçu de `pending` (inscrit en mémoire, écriture pas encore
-- confirmée) : l'évincer ferait accorder une 2e fois le reçu que Roblox renverra. L'historique peut alors dépasser `max`
-- de façon passagère (autant de reçus que d'écritures ratées en vol) ; il redescend au reçu suivant.
function RobuxShopRules.AddReceipt(
	purchases: Purchases,
	purchaseId: string,
	now: number,
	max: number?,
	pending: { [string]: boolean }?
)
	local limit = math.max(1, math.floor(max or Monetization.ReceiptHistoryMax))
	purchases[purchaseId] = math.max(0, math.floor(finite(now, 0)))
	local list = RobuxShopRules.Receipts(purchases)
	local extra = #list - limit
	local index = 1
	while extra > 0 and index <= #list do
		local entry = list[index]
		if entry.id ~= purchaseId and not (pending ~= nil and pending[entry.id] == true) then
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
	RobuxShopRules.AddReceipt(purchases, purchaseId, ctx.now, ctx.max, ctx.pending)
	ctx.pending[purchaseId] = true
	if ctx.save() then
		ctx.pending[purchaseId] = nil
		return "Granted", "Saved"
	end
	return "NotProcessedYet", "SaveFailed"
end

-- ===== Reçu présenté avant la fin du chargement (relecture QA SAV-01, 2026-12-11) =====

-- Roblox rappelle ProcessReceipt dès l'arrivée du joueur pour un reçu en attente ; le chargement du profil prend au
-- moins un aller-retour DataStore (jusqu'à 30 s si le verrou est encore pris ailleurs). Avant : NotProcessedYet
-- immédiat, sans nouvel appel dans la session (pack payé, non livré). Maintenant : attente du profil tant que le joueur
-- est là, au plus ReceiptLoadWaitSeconds, puis ProcessReceipt habituel.
RobuxShopRules.ReceiptLoadWaitSeconds = 60
RobuxShopRules.ReceiptLoadPollSeconds = 0.5

export type ProfileWait = {
	loaded: () -> boolean, -- profil chargé (PlayerDataService.GetProfile ~= nil)
	present: () -> boolean, -- joueur toujours sur le serveur
	clock: () -> number, -- horloge monotone (os.clock)
	sleep: (seconds: number) -> (), -- attente (task.wait) ; les specs l'avancent à la main
	timeout: number?, -- défaut ReceiptLoadWaitSeconds
}

-- Attend le profil. Renvoie (chargé ?, détail) : (true, "Loaded") déjà chargé ; (true, "Waited") chargé pendant
-- l'attente ; (false, "NoPlayer") joueur parti ; (false, "NotLoaded") toujours pas chargé après `timeout` s.
-- Dans les deux cas « false », l'appelant renvoie NotProcessedYet SANS rien attribuer ni écrire (Roblox renverra le reçu).
function RobuxShopRules.AwaitProfile(w: ProfileWait): (boolean, string)
	if w.loaded() then
		return true, "Loaded"
	end
	local timeout = math.max(0, finite(w.timeout or RobuxShopRules.ReceiptLoadWaitSeconds, 0))
	local start = w.clock()
	while true do
		if not w.present() then
			return false, "NoPlayer"
		end
		if w.clock() - start >= timeout then
			return false, "NotLoaded"
		end
		w.sleep(RobuxShopRules.ReceiptLoadPollSeconds)
		if w.loaded() then
			return true, "Waited"
		end
	end
end

-- ===== Achat de pass confirmé par Roblox (relecture QA SAV-03, 2026-12-11) =====

-- PromptGamePassPurchaseFinished(« acheté ») ne suffit plus : le pass n'est accordé qu'après un « oui » de
-- UserOwnsGamePassAsync, interrogé toutes les PassConfirmEverySeconds pendant PassConfirmSeconds au plus.
RobuxShopRules.PassConfirmSeconds = 60
RobuxShopRules.PassConfirmEverySeconds = 3

export type PassConfirm = {
	owns: () -> boolean?, -- réponse de UserOwnsGamePassAsync : true, false, ou nil (appel en échec)
	present: () -> boolean,
	clock: () -> number,
	sleep: (seconds: number) -> (),
	timeout: number?, -- défaut PassConfirmSeconds
}

-- Renvoie (accorder ?, détail) : (true, "Owned") sur le premier « oui » ; (false, "NoPlayer") joueur parti ;
-- (false, "NotOwned") toujours « non » à l'échéance ; (false, "Unknown") aucune réponse valide à l'échéance. Le pass
-- n'est JAMAIS accordé sans « oui » (un « acheté » falsifié ne donne rien ; un vrai acheteur attend quelques secondes).
function RobuxShopRules.ConfirmPass(c: PassConfirm): (boolean, string)
	local timeout = math.max(0, finite(c.timeout or RobuxShopRules.PassConfirmSeconds, 0))
	local start = c.clock()
	local lastAnswer: boolean? = nil
	while true do
		if not c.present() then
			return false, "NoPlayer"
		end
		local answer = c.owns()
		if answer == true then
			return true, "Owned"
		end
		if answer == false then
			lastAnswer = false
		end
		if c.clock() - start >= timeout then
			return false, if lastAnswer == false then "NotOwned" else "Unknown"
		end
		c.sleep(RobuxShopRules.PassConfirmEverySeconds)
	end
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

-- ===== Fenêtre de l'offre (Monetization.Pack.WindowHours = 168 h réelles depuis la 1re proposition, une seule fois) =====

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
-- reculée) est ramenée à `now` (la fenêtre ne s'allonge jamais au-delà de WindowHours).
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

-- Intention d'achat du pack : refusée si déjà acheté ("Owned"), si un reçu du pack est attendu ("Busy" : relecture QA
-- M2, `awaitingReceipt` = fenêtre Roblox fermée sur « acheté » sans reçu traité, ou reçu inscrit pas encore écrit), pas
-- encore proposé ("Phase") ou fenêtre passée ("Unavailable"). Un REÇU arrivé après la fin de la fenêtre (fenêtre
-- d'achat ouverte à 23:59) est quand même accordé (MarkBought ne regarde pas la fenêtre) : le joueur a payé.
function RobuxShopRules.CanBuyPack(pack: PackSave, now: number, awaitingReceipt: boolean?): (boolean, string?)
	local status = RobuxShopRules.Status(pack, now)
	if status == "Bought" then
		return false, "Owned"
	elseif awaitingReceipt == true then
		return false, "Busy"
	elseif status == "Hidden" then
		return false, "Phase"
	elseif status == "Expired" then
		return false, "Unavailable"
	end
	return true, nil
end

-- Relecture QA M2 : un reçu du pack est-il encore attendu ? `since` = os.clock() de la fermeture de la fenêtre Roblox
-- sur « acheté » (nil : rien d'attendu) ; au plus Monetization.PackReceiptWaitSeconds (filet : reçu jamais arrivé dans
-- cette session, Roblox le renverra à la prochaine).
function RobuxShopRules.ReceiptAwaited(since: number?, clock: number): boolean
	if since == nil or since ~= since then
		return false
	end
	local age = finite(clock, 0) - since
	return age >= 0 and age < Monetization.PackReceiptWaitSeconds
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
-- vaut autant ou plus (Fête ×2, boost gagné ×3 à ×5). Relecture QA m1 : JAMAIS pour un propriétaire du pass ×2
-- (`ownsX2`) : ses secondes restantes sont converties en € (ConvertBoost) ; si la conversion a été refusée, le ×2 du
-- pack reste ignoré (jamais ×4) et le service retente la conversion.
function RobuxShopRules.BoostApplies(pack: PackSave, otherMultiplier: number, ownsX2: boolean?): boolean
	return ownsX2 ~= true
		and pack.deliveredAt > 0
		and pack.boostLeft > 0
		and finite(otherMultiplier, 1) < Monetization.Pack.BoostMult
end

-- Multiplicateur du groupe : max(autres, ×2 du pack s'il s'applique), jamais le produit, au plus TempGroupCap.
function RobuxShopRules.GroupMultiplier(pack: PackSave, otherMultiplier: number, ownsX2: boolean?): number
	local other = math.max(1, finite(otherMultiplier, 1))
	local applied = if RobuxShopRules.BoostApplies(pack, other, ownsX2) then Monetization.Pack.BoostMult else 1
	return math.min(math.max(other, applied), Monetization.Budget.TempGroupCap)
end

-- Une seconde (ou `seconds`) de jeu en ligne : le ×2 du pack ne s'use que s'il s'applique.
function RobuxShopRules.TickBoost(pack: PackSave, otherMultiplier: number, seconds: number, ownsX2: boolean?): PackSave
	local step = math.max(0, math.floor(finite(seconds, 0)))
	if step <= 0 or not RobuxShopRules.BoostApplies(pack, otherMultiplier, ownsX2) then
		return pack
	end
	local out = table.clone(pack)
	out.boostLeft = math.max(0, out.boostLeft - step)
	return out
end

-- Relecture QA m7 : faut-il demander une sauvegarde (MarkDirty) après ce pas du ×2 ? Oui à chaque tranche de
-- Monetization.BoostSaveEverySeconds consommée et à la fin : un plantage rend au plus une tranche (+ délai d'écriture).
function RobuxShopRules.BoostCheckpoint(before: number, after: number): boolean
	local b = math.max(0, math.floor(finite(before, 0)))
	local a = math.max(0, math.floor(finite(after, 0)))
	if a >= b then
		return false
	end
	if a == 0 then
		return true
	end
	local every = math.max(1, math.floor(Monetization.BoostSaveEverySeconds))
	return (b - 1) // every ~= (a - 1) // every
end

-- ===== Budget des multiplicateurs permanents (COFFRES_V7 §18) =====

-- Facteur PERMANENT des passes (pass ×2 × VIP) ; borné pour que (radio × passes) ne dépasse jamais Budget.Permanent.
function RobuxShopRules.PassFactor(ownsX2: boolean, ownsVip: boolean, radioFactor: number?): number
	local passes = (if ownsX2 then Monetization.X2.Multiplier else 1)
		* (if ownsVip then Monetization.Vip.MoneyFactor else 1)
	local radio = math.max(1, finite(radioFactor or 1, 1))
	return math.max(1, math.min(passes, Monetization.Budget.Permanent / radio))
end

-- Relecture QA M4 : délai avant le n-ième nouvel essai de UserOwnsGamePassAsync (n >= 1) : recul exponentiel borné,
-- OwnershipRetrySeconds × 2^(n-1), au plus OwnershipRetryMaxSeconds. Jamais d'abandon (le service réessaie tant que la
-- possession est inconnue et que le joueur est là).
function RobuxShopRules.OwnershipRetryDelay(attempt: number): number
	local n = math.clamp(math.floor(finite(attempt, 1)), 1, 30)
	local base = math.max(1, Monetization.OwnershipRetrySeconds)
	return math.min(base * 2 ^ (n - 1), math.max(base, Monetization.OwnershipRetryMaxSeconds))
end

-- Offre visible ? (identifiant Roblox créé)
function RobuxShopRules.OfferVisible(id: unknown): boolean
	return isInt(id) and (id :: number) > 0
end

-- ===== Attribution du pack (reçu) et versement : chemin RÉEL du service, effets injectés =====

-- DEC-120 (relecture QA B1) : motoneige « Pionnier » (Monetization.Pack.SledItemId) inscrite dans la collection
-- (`collection.owned`, copie puis écriture : la table d'origine peut être partagée). MUTE `collection`. Renvoie true si
-- elle vient d'être ajoutée ; false si déjà possédée ou collection illisible.
function RobuxShopRules.GiveSled(collection: unknown): boolean
	if typeof(collection) ~= "table" then
		return false
	end
	local holder = collection :: any
	local owned = holder.owned
	if typeof(owned) ~= "table" then
		return false
	end
	local id = Monetization.Pack.SledItemId
	if owned[id] == true then
		return false
	end
	local copy = table.clone(owned)
	copy[id] = true
	holder.owned = copy
	return true
end

-- Motoneige « Pionnier » possédée ? (lecture de profile.Data.collection)
function RobuxShopRules.OwnsSled(collection: unknown): boolean
	if typeof(collection) ~= "table" then
		return false
	end
	local owned = (collection :: any).owned
	return typeof(owned) == "table" and owned[Monetization.Pack.SledItemId] == true
end

-- Effets du serveur pour l'attribution et le versement (tous SYNCHRONES, aucun yield).
export type PackGrantContext = {
	purchases: Purchases, -- profile.Data.processedPurchases (MUTÉ)
	collection: unknown, -- profile.Data.collection (MUTÉ : motoneige « Pionnier »)
	now: number,
	carnet: boolean, -- carnet d'Émile atteint (RenownTier.OwnsOpener "CARNET")
	x2Known: boolean, -- possession du pass ×2 connue (RobuxPasses.IsKnown)
	ownsX2: boolean,
	baseCentsPerMinute: number, -- recette de BASE (BaseCentsPerMinute)
	pay: (cents: number) -> boolean, -- payeur RÉSERVÉ "Pack" (EconomyService.IssuePackPayer) ; false = refusé
	giveThermos: (charges: number) -> number, -- charges de thermos réellement données (réserve pleine : moins)
	duplicate: Monetization.DuplicatePackPolicy?, -- défaut : Monetization.DuplicatePackReceipt (DEC-121)
}

export type PackGrantResult = {
	kind: "Bought" | "Compensated",
	sled: boolean, -- motoneige « Pionnier » ajoutée à la collection dans ce pas
	thermos: number, -- charges de thermos données dans ce pas
	delivered: boolean, -- argent (et ×2) versés dans ce pas
	cents: number, -- centimes réellement versés dans ce pas (prime, ou argent du pack pour un 2e reçu)
	boostSeconds: number,
	creditRefused: boolean, -- versement tenté mais refusé par le payeur (nouvel essai plus tard)
}

local function safePay(pay: (number) -> boolean, cents: number): boolean
	local ok, paid = pcall(pay, cents)
	return ok and paid == true
end

-- Versement (une seule fois) : acheté, pas versé, carnet atteint, possession du pass ×2 connue. État « versé » écrit
-- AVANT le crédit, défait si le crédit est refusé (ou lève une erreur). MUTE `ctx.purchases`. Renvoie
-- (versé ?, centimes, secondes de ×2, crédit refusé ?).
function RobuxShopRules.DeliverPack(ctx: PackGrantContext): (boolean, number, number, boolean)
	local purchases = ctx.purchases
	local pack = RobuxShopRules.ReadPack(purchases)
	if pack.boughtAt <= 0 or pack.deliveredAt > 0 or not ctx.carnet or not ctx.x2Known then
		return false, 0, 0, false
	end
	local ok, out, cents, boost = RobuxShopRules.Deliver(pack, ctx.now, ctx.baseCentsPerMinute, ctx.ownsX2)
	if not ok then
		return false, 0, 0, false
	end
	RobuxShopRules.WritePack(purchases, out)
	if not safePay(ctx.pay, cents) then
		if RobuxShopRules.ReadPack(purchases).deliveredAt == out.deliveredAt then
			RobuxShopRules.WritePack(purchases, pack)
		end
		return false, 0, 0, true
	end
	return true, cents, boost, false
end

-- Thermos en attente (réserve de potions pleine : ils arrivent dès qu'il y a de la place). MUTE `ctx.purchases`.
-- Renvoie les charges données.
function RobuxShopRules.GiveOwedThermos(ctx: PackGrantContext): number
	local pack = RobuxShopRules.ReadPack(ctx.purchases)
	if pack.thermosOwed <= 0 then
		return 0
	end
	local ok, added = pcall(ctx.giveThermos, pack.thermosOwed)
	local given = if ok
			and typeof(added) == "number"
			and added == added
		then math.clamp(math.floor(added), 0, pack.thermosOwed)
		else 0
	if given > 0 then
		local out = table.clone(pack)
		out.thermosOwed -= given
		RobuxShopRules.WritePack(ctx.purchases, out)
	end
	return given
end

-- Attribution d'un reçu du pack (fonction `grant` de ProcessReceipt : SYNCHRONE). Dans le MÊME pas : achat noté,
-- motoneige « Pionnier » dans la collection (DEC-120), thermos, versement si le carnet est atteint et la possession du
-- pass ×2 connue. Pack déjà acheté (2e reçu, PurchaseId différent) : DEC-121, politique `duplicate` :
--   "Compensate" : l'argent du pack (PackCents, sans la compensation du pass ×2) est versé, reçu accordé ; payeur
--                  refusé -> refus "CompensateFailed" (rien d'écrit, Roblox renverra le reçu) ;
--   "Refuse"     : refus "Owned" (rien d'écrit).
-- Renvoie (accordé ?, raison du refus, résultat).
function RobuxShopRules.GrantPack(ctx: PackGrantContext): (boolean, string?, PackGrantResult?)
	local ok, out, refusal = RobuxShopRules.MarkBought(RobuxShopRules.ReadPack(ctx.purchases), ctx.now)
	if not ok then
		local policy = ctx.duplicate or Monetization.DuplicatePackReceipt
		if policy ~= "Compensate" then
			return false, refusal, nil
		end
		local cents = RobuxShopRules.PackCents(ctx.baseCentsPerMinute, false)
		if not safePay(ctx.pay, cents) then
			return false, "CompensateFailed", nil
		end
		return true,
			nil,
			{
				kind = "Compensated",
				sled = false,
				thermos = 0,
				delivered = false,
				cents = cents,
				boostSeconds = 0,
				creditRefused = false,
			}
	end
	RobuxShopRules.WritePack(ctx.purchases, out)
	local sled = RobuxShopRules.GiveSled(ctx.collection)
	local thermos = RobuxShopRules.GiveOwedThermos(ctx)
	local delivered, cents, boost, refused = RobuxShopRules.DeliverPack(ctx)
	return true,
		nil,
		{
			kind = "Bought",
			sled = sled,
			thermos = thermos,
			delivered = delivered,
			cents = cents,
			boostSeconds = boost,
			creditRefused = refused,
		}
end

return table.freeze(RobuxShopRules)
