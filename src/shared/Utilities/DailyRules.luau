--!strict
-- DailyRules : règles PURES du cadeau du jour sur 7 jours (ARBRE §3.1 ; remplace la récompense de retour de DEC-029 point 6, DEC-047) : prêt ou non, contenu du jour, montant (minutes du revenu de référence, plancher, arrondi à 0,50 € en dessous), jour suivant, revenu de référence. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par DailyGiftService (horloge SERVEUR).
-- Jour manqué : RIEN n'est perdu, rien ne repart à zéro (on reprend au jour suivant du cycle ; la série ne baisse jamais).
-- Aucune XP, aucun achat, aucun « passer un jour » (D11, DEC-009).
-- DEC-146 (CALENDRIER_SEMAINES v2.0, variante A, 2026-12-11) : le contenu se lit au NUMÉRO du cadeau, `streak + 1`
-- (GiftNumber) : 1 à 7 dans Daily.FirstWeek, 8 à 14 dans Daily.SecondWeek, puis Daily.Days (semaine générée) qui boucle
-- (15 = jour 1, 21 = jour 7, 22 = jour 1…). `nextDay` et `cycle` en sont déduits (Migrate) : un joueur déjà en cours
-- de calendrier garde son numéro de cadeau, aucune nouvelle clé de sauvegarde. Un cadeau peut avoir plusieurs coffres
-- gagnés, un boost gagné (×3 à ×5, durée de EconomyRenown.Boosts.Earned) et des chocolats de chance (CocoaMaxCups).
-- DEC-147 (CALENDRIER_SEMAINES v3.0) : cosmétiques « Héritage de Steve » (DailyDaySpec.cosmetics, Utilities/LegacyRules)
-- donnés DANS le nouvel état du cadeau (daily.legacy : même écriture que la série, donc jamais redonnés) ; DEC-148 :
-- cadeaux gratuits, aucune piste payante. Migration : un joueur qui a déjà ouvert un cadeau à cosmétique le reçoit au
-- chargement (RetroLegacy).

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local EconomyRenown = require(script.Parent.Parent.Config.EconomyRenown)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local LegacyRules = require(script.Parent.LegacyRules)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type DailyData = Refonte.DailyData
type DailyGiftResult = Refonte.DailyGiftResult
type DaySpec = Refonte.DailyDaySpec

local DailyRules = {}

local DEFAULT = EconomyProgression
local WEEK = 7
-- Coffres GAGNABLES qu'un cadeau peut ranger dans la réserve (les coffres de glace passent par IceGift).
local CHEST_KINDS: { [string]: boolean } = table.freeze({ Pine = true, Alpine = true, Summit = true, Glow = true })

local function whole(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return nil
	end
	return math.floor(value :: number)
end

-- ===== DEC-146 : numéro du cadeau, semaine, contenu =====

-- Numéro du PROCHAIN cadeau (1 = tout 1er du profil) d'après `openedBefore` = daily.streak (cadeaux déjà ouverts).
-- Valeur illisible : 1 (jamais un numéro au-delà de ce que la série dit).
function DailyRules.GiftNumber(openedBefore: number): number
	return (whole(openedBefore) or 0) + 1
end

-- Semaine du cadeau n° `giftNumber` : (liste des 7 jours, rang du jour 1..7, semaine 1 | 2 | 3 = générée).
function DailyRules.WeekOf(giftNumber: number, config: ProgressionConfig?): ({ DaySpec }, number, number)
	local c = (config or DEFAULT).Daily
	local n = math.max(1, whole(giftNumber) or 1)
	local generated = c.Days
	local first = c.FirstWeek or generated
	local second = c.SecondWeek or generated
	if n <= WEEK and #first > 0 then
		return first, math.min(n, #first), 1
	elseif n <= 2 * WEEK and #second > 0 then
		return second, math.min(n - WEEK, #second), 2
	end
	local count = math.max(1, #generated)
	return generated, (n - 2 * WEEK - 1) % count + 1, 3
end

-- Contenu du cadeau n° `giftNumber`.
function DailyRules.SpecFor(giftNumber: number, config: ProgressionConfig?): DaySpec
	local week, index = DailyRules.WeekOf(giftNumber, config)
	return week[index]
end

-- Coffres gagnables du jour (copie ; nil si aucun). Un genre inconnu (ou de glace) est ignoré.
function DailyRules.ChestsOf(spec: DaySpec): { string }?
	local out: { string } = {}
	for _, kind in spec.chests or {} do
		if typeof(kind) == "string" and CHEST_KINDS[kind] == true then
			table.insert(out, kind)
		end
	end
	return if #out > 0 then out else nil
end

-- Chocolats de chance du jour, bornés à EconomyShop.Surprises.CocoaMaxCups ; nil si aucun.
function DailyRules.CocoaOf(spec: DaySpec): number?
	local count = whole(spec.cocoa)
	if count == nil or count < 1 then
		return nil
	end
	return math.min(count, EconomyShop.Surprises.CocoaMaxCups)
end

-- Boost gagné du jour : (multiplicateur, durée en s) seulement s'il est dans EconomyRenown.Boosts.Earned et au plus
-- Boosts.MaxMultiplier (×5) ; (nil, nil) sinon (jamais un boost inventé ni au-delà de ×5).
function DailyRules.EarnedBoostOf(spec: DaySpec): (number?, number?)
	local multiplier = spec.earnedBoost
	if typeof(multiplier) ~= "number" or multiplier > EconomyRenown.Boosts.MaxMultiplier then
		return nil, nil
	end
	for _, earned in EconomyRenown.Boosts.Earned do
		if earned.multiplier == multiplier then
			return earned.multiplier, earned.seconds
		end
	end
	return nil, nil
end

-- Coffres regroupés par genre, dans l'ordre de la liste : { { kind, count } } (une remise par genre).
function DailyRules.ChestGroups(chests: { string }?): { { kind: string, count: number } }
	local out: { { kind: string, count: number } } = {}
	for _, kind in chests or {} do
		local found = false
		for _, group in out do
			if group.kind == kind then
				group.count += 1
				found = true
				break
			end
		end
		if not found then
			table.insert(out, { kind = kind, count = 1 })
		end
	end
	return out
end

-- Migration (DEC-146) : `nextDay` et `cycle` déduits du numéro du cadeau (streak). Copie et vrai si quelque chose a
-- changé ; l'entrée n'est pas modifiée. Le numéro (streak) n'est JAMAIS changé : le joueur garde son cadeau.
-- DEC-147 : les cosmétiques de la piste gratuite des cadeaux déjà ouverts sont donnés (RetroLegacy ; jamais redonnés).
function DailyRules.Migrate(daily: DailyData, config: ProgressionConfig?): (DailyData, boolean)
	local opened = whole(daily.streak) or 0
	local nextDay = opened % WEEK + 1
	local cycle = opened // WEEK
	local legacy, granted = DailyRules.RetroLegacy(daily.legacy, opened, config)
	if daily.nextDay == nextDay and daily.cycle == cycle and #granted == 0 then
		return daily, false
	end
	local out = table.clone(daily)
	out.decorsOwed = table.clone(daily.decorsOwed)
	out.nextDay = nextDay
	out.cycle = cycle
	out.legacy = legacy
	return out, true
end

-- DEC-147 : cosmétiques des cadeaux 1 à `opened` (déjà ouverts) pas encore possédés : (nouvel état, objets donnés).
-- Lit un tour complet du calendrier au plus (1re semaine, 2e, semaine générée).
function DailyRules.RetroLegacy(
	legacy: Refonte.LegacyData?,
	opened: number,
	config: ProgressionConfig?
): (Refonte.LegacyData?, { string })
	local c = config or DEFAULT
	local last = math.min(whole(opened) or 0, 2 * WEEK + #c.Daily.Days)
	local ids: { string } = {}
	for n = 1, last do
		for _, id in LegacyRules.CosmeticsOf(DailyRules.SpecFor(n, c)) do
			table.insert(ids, id)
		end
	end
	return LegacyRules.Grant(legacy, ids)
end

-- DEC-147 : prochain cosmétique À PARTIR du cadeau n° `fromGift` (inclus) : (numéro du cadeau,
-- identifiant) ; nil si aucun (après le 14e : la semaine générée n'en donne pas). Sert à « Demain : … » (écran du cadeau).
function DailyRules.NextCosmetic(fromGift: number, config: ProgressionConfig?): (number?, string?)
	local c = config or DEFAULT
	local first = math.max(1, whole(fromGift) or 1)
	local last = math.max(first, 2 * WEEK) + #c.Daily.Days
	for n = first, last do
		local free = LegacyRules.CosmeticsOf(DailyRules.SpecFor(n, c))
		if free[1] ~= nil then
			return n, free[1]
		end
	end
	return nil, nil
end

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
	-- DEC-146 : contenu choisi au NUMÉRO du cadeau (streak + 1), jamais au `nextDay` sauvegardé (déduit, Migrate).
	local number = DailyRules.GiftNumber(daily.streak)
	local spec = DailyRules.SpecFor(number, c)
	local firstEver = daily.lastAt <= 0 and daily.streak <= 0
	local boost, boostSeconds = DailyRules.EarnedBoostOf(spec)
	-- DEC-147 : cosmétiques du cadeau, donnés dans le nouvel état (une seule fois).
	local legacy, granted = LegacyRules.Grant(daily.legacy, LegacyRules.CosmeticsOf(spec))
	local result: DailyGiftResult = {
		day = spec.day,
		giftNumber = number,
		cents = DailyRules.MoneyFor(spec, daily.refCentsPerMin, firstEver, c),
		party = if spec.partySeconds then 1 else 0,
		-- CALENDRIER_CADEAUX §11 (option A) : Fête lancée à l'ouverture pendant EXACTEMENT partySeconds (BoostService).
		partyNow = if spec.partySeconds and spec.partyAtOpen == true then spec.partySeconds else nil,
		speed = if spec.speedSeconds then 1 else 0,
		decor = spec.decor,
		chests = DailyRules.ChestsOf(spec),
		earnedBoost = boost,
		earnedBoostSeconds = boostSeconds,
		cocoa = DailyRules.CocoaOf(spec),
		cosmetics = if #granted > 0 then granted else nil,
		-- DEC-155 : objets offerts (lagopède du 1er cadeau), possédés par DailyGiftService juste après l'état du cadeau.
		items = if spec.items and #spec.items > 0 then table.clone(spec.items) else nil,
	}
	local out: DailyData = {
		nextDay = number % WEEK + 1,
		cycle = number // WEEK,
		streak = number,
		lastAt = now,
		refCentsPerMin = daily.refCentsPerMin,
		decorsOwed = table.clone(daily.decorsOwed),
		legacy = legacy,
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

-- DEC-156 (premiers coffres sans doublon, COLLECTION_LANCEMENT §7) : le coffre de glace du cadeau OUVERT numéro
-- `openedBefore + 1` tire-t-il seulement des objets non possédés ? Vrai pour les coffres de EconomyShop.FirstGiftIce
-- (2e et 3e cadeaux) quand EconomyShop.FirstChestsNoDuplicate ; jamais pour la clé du 14e cadeau (IceKeyMilestones).
function DailyRules.IceNoDuplicate(openedBefore: number): boolean
	if EconomyShop.FirstChestsNoDuplicate ~= true then
		return false
	end
	if typeof(openedBefore) ~= "number" or openedBefore ~= openedBefore or openedBefore < 0 then
		return false
	end
	return EconomyShop.FirstGiftIce[math.floor(openedBefore) + 1] ~= nil
end

-- DEC-155 : objets offerts par les cadeaux DÉJÀ ouverts (`opened` = daily.streak), pour les rattraper au chargement
-- (cadeau ouvert avant DEC-156, ou remise en erreur). Lit les deux semaines uniques (la semaine qui boucle n'en a pas).
function DailyRules.GiftItemsDue(opened: number, config: ProgressionConfig?): { string }
	local c = config or DEFAULT
	local out: { string } = {}
	local n = whole(opened) or 0
	local weeks = { c.Daily.FirstWeek, c.Daily.SecondWeek }
	for index, week in weeks do
		for day, spec in week do
			local number = (index - 1) * WEEK + day
			if number <= n then
				for _, item in spec.items or {} do
					if not table.find(out, item) then
						table.insert(out, item)
					end
				end
			end
		end
	end
	return out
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
		-- DEC-146 : le coffre de glace seul (cadeaux 2 et 3) : ni coffres gagnés, ni boost gagné, ni chocolats.
		-- DEC-147 : les cosmétiques restent (déjà écrits avec l'état du cadeau ; les cadeaux 2 et 3 n'en ont pas).
		out.chests = nil
		out.earnedBoost = nil
		out.earnedBoostSeconds = nil
		out.cocoa = nil
	end
	return out
end

-- DEC-146 : coffres éteints pour le joueur (FeatureGate « Chests ») : le cadeau ne range aucun coffre (copie).
function DailyRules.WithoutChests(gift: DailyGiftResult): DailyGiftResult
	local out = table.clone(gift)
	out.chests = nil
	return out
end

-- DEC-146 : réponse après la remise des éléments en plus (copie) : ce qui a RÉELLEMENT été donné. `chestsGiven` :
-- coffres rangés dans la réserve ; `boostGiven` : boosts gagnés rangés (0 ou 1) ; `cocoaGiven` : charges rangées.
function DailyRules.ExtrasReply(
	gift: DailyGiftResult,
	chestsGiven: { string },
	boostGiven: number,
	cocoaGiven: number
): DailyGiftResult
	local out = table.clone(gift)
	out.chests = if #chestsGiven > 0 then table.clone(chestsGiven) else nil
	if gift.earnedBoost ~= nil then
		if (whole(boostGiven) or 0) >= 1 then
			out.earnedBoostMissed = nil
		else
			out.earnedBoostMissed = gift.earnedBoost
			out.earnedBoost = nil
			out.earnedBoostSeconds = nil
		end
	end
	local cocoa = math.min(whole(cocoaGiven) or 0, gift.cocoa or 0)
	out.cocoa = if cocoa > 0 then cocoa else nil
	return out
end

-- Play du 2026-12-11 (DEC-146) : résumé d'une ouverture pour le journal du serveur (`print`), d'après la RÉPONSE (ce
-- qui a vraiment été donné) : « cadeau n° 4 (jour 4) : argent 0 c ; coffres Pine ×1, Alpine ×1 ; chocolats 2 ».
-- Coffres comptés par genre ; boost gagné « rangé » ou « NON rangé » ; Fête lancée, rangée ou gardée pour le carnet.
function DailyRules.Summary(gift: DailyGiftResult): string
	local parts: { string } = { `argent {gift.cents} c` }
	if gift.partyNow ~= nil then
		table.insert(parts, `Fête lancée {gift.partyNow} s`)
	elseif gift.partyAtNotebook ~= nil then
		table.insert(parts, `Fête {gift.partyAtNotebook} s gardée pour le carnet`)
	elseif gift.party > 0 then
		table.insert(parts, `Fête ×{gift.party} en réserve`)
	end
	if gift.speed > 0 then
		table.insert(parts, `Vitesse ×{gift.speed}`)
	end
	local groups: { string } = {}
	for _, group in DailyRules.ChestGroups(gift.chests) do
		table.insert(groups, `{group.kind} ×{group.count}`)
	end
	table.insert(parts, if #groups > 0 then `coffres {table.concat(groups, ", ")}` else "aucun coffre")
	if gift.cocoa ~= nil then
		table.insert(parts, `chocolats {gift.cocoa}`)
	end
	if gift.earnedBoost ~= nil then
		table.insert(parts, `boost ×{gift.earnedBoost} rangé ({gift.earnedBoostSeconds or 0} s)`)
	elseif gift.earnedBoostMissed ~= nil then
		table.insert(parts, `boost ×{gift.earnedBoostMissed} NON rangé`)
	end
	if gift.ice ~= nil then
		table.insert(parts, `coffre de glace {gift.ice}`)
	end
	if gift.decor ~= nil then
		table.insert(parts, `décor {gift.decor}`)
	end
	if gift.cosmetics ~= nil then
		table.insert(parts, `héritage {table.concat(gift.cosmetics, ", ")}`)
	end
	return `cadeau n° {gift.giftNumber or "?"} (jour {gift.day}) : {table.concat(parts, " ; ")}`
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
	-- DEC-146 : le 1er cadeau est le jour 1 de la 1re semaine (Daily.FirstWeek).
	local first = DailyRules.SpecFor(1, c)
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

-- Nombre de cadeaux à ouvrir AVANT celui qui contient le boost `kind` (0 = le prochain cadeau) et le jour (1..7) de ce
-- cadeau ; nil si aucun cadeau ne donne ce boost. Sert à dire quand un boost revient.
-- DEC-146 : lu au numéro du cadeau (`openedBefore` = attribut DailyStreak) sur la 1re semaine, la 2e, puis la semaine
-- générée (un tour complet de chacune suffit).
function DailyRules.GiftsUntilBoost(
	openedBefore: number,
	kind: "Party" | "Speed",
	config: ProgressionConfig?
): (number?, number?)
	local c = config or DEFAULT
	local count = #c.Daily.Days
	if count == 0 then
		return nil, nil
	end
	local first = DailyRules.GiftNumber(openedBefore)
	for offset = 0, 2 * WEEK + count - 1 do
		local spec = DailyRules.SpecFor(first + offset, c)
		local gives = spec ~= nil and (if kind == "Party" then spec.partySeconds ~= nil else spec.speedSeconds ~= nil)
		if gives then
			return offset, spec.day
		end
	end
	return nil, nil
end

return table.freeze(DailyRules)
