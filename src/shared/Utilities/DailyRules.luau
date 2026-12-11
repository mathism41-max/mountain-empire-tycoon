--!strict
-- DailyRules : règles PURES du cadeau du jour sur 7 jours (ARBRE §3.1 ; remplace la récompense de retour de DEC-029 point 6, DEC-047) : prêt ou non, contenu du jour, montant (minutes du revenu de référence, plancher, arrondi à 0,50 € en dessous), jour suivant, revenu de référence. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par DailyGiftService (horloge SERVEUR).
-- Jour manqué : RIEN n'est perdu, rien ne repart à zéro (on reprend au jour suivant du cycle ; la série ne baisse jamais).
-- Aucune XP, aucun achat, aucun « passer un jour » (D11, DEC-009).

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type DailyData = Refonte.DailyData
type DailyGiftResult = Refonte.DailyGiftResult

local DailyRules = {}

local DEFAULT = EconomyProgression

-- Secondes UNIX serveur où le cadeau sera prêt (0 = prêt : jamais ouvert).
function DailyRules.ReadyAt(daily: DailyData, config: ProgressionConfig?): number
	if daily.lastAt <= 0 then
		return 0
	end
	return daily.lastAt + (config or DEFAULT).Daily.CooldownSeconds
end

function DailyRules.IsReady(daily: DailyData, now: number, config: ProgressionConfig?): boolean
	return now >= DailyRules.ReadyAt(daily, config)
end

-- Argent d'un jour : minutes × revenu de référence, au moins le plancher, arrondi à RoundDownCents en dessous.
-- Le TOUT PREMIER jour 1 du profil (jamais rien ouvert) vaut FirstEverDay1Cents (cagnotte d'Émile).
function DailyRules.MoneyFor(
	spec: Refonte.DailyDaySpec,
	refCentsPerMin: number,
	firstEver: boolean,
	config: ProgressionConfig?
): number
	local c = (config or DEFAULT).Daily
	if firstEver and spec.day == 1 then
		return c.FirstEverDay1Cents
	end
	local minutes = spec.moneyMinutes
	if minutes == nil then
		return 0
	end
	local ref = if refCentsPerMin == refCentsPerMin then math.max(0, refCentsPerMin) else 0
	local raw = math.max(ref * minutes, spec.moneyMinCents or 0)
	local step = math.max(1, c.RoundDownCents)
	return math.floor(raw / step) * step
end

-- Ouverture : (accepté, refus "NotReady", nouvel état, contenu). L'état d'entrée n'est pas modifié.
function DailyRules.Open(
	daily: DailyData,
	now: number,
	config: ProgressionConfig?
): (boolean, string?, DailyData?, DailyGiftResult?)
	local c = config or DEFAULT
	if not DailyRules.IsReady(daily, now, c) then
		return false, "NotReady", nil, nil
	end
	local dayIndex = math.clamp(math.floor(daily.nextDay), 1, #c.Daily.Days)
	local spec = c.Daily.Days[dayIndex]
	local firstEver = daily.lastAt <= 0 and daily.streak <= 0
	local result: DailyGiftResult = {
		day = dayIndex,
		cents = DailyRules.MoneyFor(spec, daily.refCentsPerMin, firstEver, c),
		party = if spec.partySeconds then 1 else 0,
		-- CALENDRIER_CADEAUX §11 (option A) : Fête lancée à l'ouverture pendant EXACTEMENT partySeconds (BoostService).
		partyNow = if spec.partySeconds and spec.partyAtOpen == true then spec.partySeconds else nil,
		speed = if spec.speedSeconds then 1 else 0,
		decor = spec.decor,
	}
	local wraps = dayIndex >= #c.Daily.Days
	local out: DailyData = {
		nextDay = if wraps then 1 else dayIndex + 1,
		cycle = daily.cycle + (if wraps then 1 else 0),
		streak = daily.streak + 1,
		lastAt = now,
		refCentsPerMin = daily.refCentsPerMin,
		decorsOwed = table.clone(daily.decorsOwed),
	}
	return true, nil, out, result
end

-- DEC-119 / DEC-120 (CALENDRIER_CADEAUX §10, COFFRES_V7 §3.5) : coffre de glace du cadeau OUVERT numéro
-- `openedBefore + 1` (openedBefore = daily.streak AVANT l'ouverture : la série ne baisse jamais, chaque numéro n'arrive
-- qu'une fois dans la vie du profil). Renvoie (plancher, seul) :
-- - EconomyShop.FirstGiftIce[N] (depuis le 2026-12-10 soir, CALENDRIER_CADEAUX §11 : 2e cadeau "Epic", 3e "Legendary",
--   1er sans coffre de glace) : il REMPLACE le coffre du cycle ; à partir du 2e cadeau, il est donné SEUL (ni Fête, ni
--   argent, ni vitesse, ni décor : `seul` = true). Un plancher au 1er cadeau (N = 1) laisserait ses 20 € de Steve ;
-- - N dans EconomyShop.IceKeyMilestones (14e, DEC-120) : clé de glace ("Legendary") EN PLUS du cadeau du cycle.
-- (nil, false) sinon.
function DailyRules.IceGift(openedBefore: number): (string?, boolean)
	if typeof(openedBefore) ~= "number" or openedBefore ~= openedBefore or openedBefore < 0 then
		return nil, false
	end
	local n = math.floor(openedBefore) + 1
	local first = EconomyShop.FirstGiftIce[n]
	if first ~= nil then
		return first, n >= 2
	end
	for _, milestone in EconomyShop.IceKeyMilestones do
		if milestone == n then
			return "Legendary", false
		end
	end
	return nil, false
end

-- Contenu du cadeau avec son coffre de glace (copie). `alone` : seul le coffre est donné.
function DailyRules.WithIce(gift: DailyGiftResult, floor: string, alone: boolean): DailyGiftResult
	local out = table.clone(gift)
	out.ice = floor
	if alone then
		out.cents = 0
		out.party = 0
		out.partyNow = nil
		out.speed = 0
		out.decor = nil
	end
	return out
end

-- ===== Fête du 1er cadeau lancée au carnet (créateur, 2026-12-11 ; CARTE_6_HEURES §5.B, CALENDRIER_CADEAUX §11.2 C) =====
-- Règle (aucune nouvelle clé de sauvegarde) : le TOUT 1er cadeau (`openedBefore` = daily.streak AVANT l'ouverture = 0)
-- ouvert AVANT l'achat du carnet garde sa Fête ; elle démarre à l'achat du carnet. Le carnet ne s'achète qu'une fois et le
-- cadeau n° 1 qu'une fois : « au moins 1 cadeau ouvert au moment du carnet » équivaut à « Fête du 1er cadeau en attente ».
-- Ouvert après le carnet : Fête à l'ouverture (partyAtOpen), comme avant. Interrupteur : Daily.FirstPartyAtNotebook.

-- La Fête de ce cadeau attend-elle le carnet ? (`gift` = contenu de DailyRules.Open, avant BoostReply.)
function DailyRules.PartyWaitsForNotebook(
	gift: DailyGiftResult,
	openedBefore: number,
	notebookOwned: boolean,
	config: ProgressionConfig?
): boolean
	local c = config or DEFAULT
	return c.Daily.FirstPartyAtNotebook == true
		and openedBefore == 0
		and not notebookOwned
		and gift.party > 0
		and gift.partyNow ~= nil
end

-- Contenu du cadeau dont la Fête attend le carnet (copie) : rien lancé ni rangé maintenant (party 0, partyNow nil :
-- le client ne montre ni « Fête ! » ni la réserve) ; `partyAtNotebook` = secondes promises à l'achat du carnet.
function DailyRules.DeferPartyToNotebook(gift: DailyGiftResult): DailyGiftResult
	local out = table.clone(gift)
	out.partyAtNotebook = gift.partyNow
	out.party = 0
	out.partyNow = nil
	return out
end

-- Secondes de Fête à lancer à l'achat du carnet : `openedAtNotebook` = daily.streak au moment de l'achat. nil si aucun
-- cadeau n'a été ouvert avant (la Fête du 1er cadeau sera lancée à son ouverture), si l'interrupteur est éteint ou si
-- le jour 1 n'a pas de Fête lancée à l'ouverture.
function DailyRules.NotebookParty(openedAtNotebook: number, config: ProgressionConfig?): number?
	local c = config or DEFAULT
	if c.Daily.FirstPartyAtNotebook ~= true then
		return nil
	end
	if typeof(openedAtNotebook) ~= "number" or openedAtNotebook ~= openedAtNotebook or openedAtNotebook < 1 then
		return nil
	end
	local first = c.Daily.Days[1]
	if first == nil or first.partyAtOpen ~= true then
		return nil
	end
	local seconds = first.partySeconds
	if seconds == nil or seconds <= 0 then
		return nil
	end
	return seconds
end

-- Réponse envoyée au client après la remise des boosts (relecture QA S3-1, 2026-12-10) : ce qui a RÉELLEMENT été donné.
-- `started` : secondes de Fête lancées tout de suite (jour à Fête lancée à l'ouverture) ; `storedParty` / `storedSpeed` :
-- boosts réellement DONNÉS par BoostService.Grant (rangés dans la réserve, ou activés tout de suite si elle était
-- pleine ; 0 = réserve pleine ET activation refusée). `activatedParty` / `activatedSpeed` (QA 2, S3-12) : parmi eux,
-- ceux activés tout de suite (réponse : partyActivated / speedActivated, absents si 0). Copie ; `gift` intact.
function DailyRules.BoostReply(
	gift: DailyGiftResult,
	started: number,
	storedParty: number,
	storedSpeed: number,
	activatedParty: number?,
	activatedSpeed: number?
): DailyGiftResult
	local out = table.clone(gift)
	local function count(x: number): number
		return if typeof(x) == "number" and x == x and x > 0 then math.floor(x) else 0
	end
	if gift.party > 0 and gift.partyNow ~= nil then
		local seconds = count(started)
		out.partyStarted = seconds
		if seconds > 0 then
			out.partyNow = seconds
		else
			out.partyNow = nil -- rien lancé : Fête dans la réserve (party = 1) ou perdue (party = 0)
			out.party = math.min(count(storedParty), gift.party)
		end
	elseif gift.party > 0 then
		out.party = math.min(count(storedParty), gift.party)
	end
	if gift.speed > 0 then
		out.speed = math.min(count(storedSpeed), gift.speed)
		local active = math.min(count(activatedSpeed or 0), out.speed)
		out.speedActivated = if active > 0 then active else nil
	end
	if out.party > 0 and out.partyNow == nil then
		local active = math.min(count(activatedParty or 0), out.party)
		out.partyActivated = if active > 0 then active else nil
	end
	return out
end

-- Revenu de référence (centimes/min) d'une fenêtre : `cents` payés par les clients pendant `seconds` secondes de
-- station ouverte hors Fête. nil si la fenêtre est trop courte (moins d'une minute : on garde l'ancienne valeur).
function DailyRules.RefFromWindow(cents: number, seconds: number): number?
	if seconds < 60 or cents ~= cents or cents < 0 then
		return nil
	end
	return math.floor(cents * 60 / seconds)
end

-- ===== Côté client (affichage seulement, aucune autorité) : retour du Studio Director du 2026-12-07 =====

-- Secondes d'attente après un achat avant d'ouvrir le cadeau tout seul (effet d'achat de 2 à 3 s, REFONTE_UI §5).
DailyRules.AutoOpenSettleSeconds = 4

export type AutoOpenInput = {
	shown: boolean, -- déjà ouvert automatiquement pendant cette session
	loaded: boolean, -- profil chargé (attribut DataState)
	ready: boolean, -- cadeau prêt (DailyReadyAt connu et passé)
	arrivalDone: boolean, -- cinématique d'arrivée finie (jouée, passée, désactivée ou impossible)
	playing: boolean, -- une cinématique joue
	busy: boolean, -- fenêtre, menu, construction, dameuse : on attend que le joueur soit libre
	awakening: boolean, -- phase « Réveil de la station » (boutons au sol)
	padsBought: number, -- boutons achetés (attribut PadsBought)
	sinceLastPurchase: number?, -- s depuis le dernier achat de la session (nil : aucun achat pendant la session)
}

-- Ouverture automatique du cadeau du jour : une fois par session, jamais pendant l'accroche. Au tout premier
-- lancement (Réveil, aucun bouton acheté), on attend le 1er achat ; toujours après la cinématique d'arrivée, hors
-- fenêtre ou menu, et quelques secondes après un achat (son effet n'est pas coupé). Ensuite : badge seulement.
function DailyRules.ShouldAutoOpen(input: AutoOpenInput): boolean
	if input.shown or not input.loaded or not input.ready then
		return false
	end
	if not input.arrivalDone or input.playing or input.busy then
		return false
	end
	if input.awakening and input.padsBought < 1 then
		return false
	end
	local since = input.sinceLastPurchase
	if since ~= nil and since < DailyRules.AutoOpenSettleSeconds then
		return false
	end
	return true
end

-- Nombre de cadeaux à ouvrir AVANT celui qui contient le boost `kind` (0 = le prochain cadeau, celui de `nextDay`) et
-- le jour (1..7) de ce cadeau ; nil si aucun jour du cycle ne donne ce boost. Sert à dire quand un boost revient.
function DailyRules.GiftsUntilBoost(
	nextDay: number,
	kind: "Party" | "Speed",
	config: ProgressionConfig?
): (number?, number?)
	local days = (config or DEFAULT).Daily.Days
	local count = #days
	if count == 0 then
		return nil, nil
	end
	local start = if nextDay == nextDay then math.clamp(math.floor(nextDay), 1, count) else 1
	for offset = 0, count - 1 do
		local index = (start - 1 + offset) % count + 1
		local spec = days[index]
		local gives = if kind == "Party" then spec.partySeconds ~= nil else spec.speedSeconds ~= nil
		if gives then
			return offset, index
		end
	end
	return nil, nil
end

return table.freeze(DailyRules)
