--!strict
-- FunnelRules : entonnoir d'arrivée (DEC-107 G) : drapeau sauvegardé (un entier), étapes atteintes, étapes envoyées DANS L'ORDRE, achats comptés, départs précoces, intentions de la boutique ; calcul PUR. Propriétaire : lead-luau-developer.
--
-- Pourquoi l'ordre : Roblox considère comme FAITES les étapes sautées d'un entonnoir (doc « Skipped steps »). Une étape
-- atteinte avant la précédente (ex. 1re remontée avant Léa) est donc gardée, puis envoyée juste après la précédente.
-- Exception : agir (étape 3 et suivantes) prouve que la cinématique d'arrivée est finie (étape 2 impliquée), pour
-- qu'un accusé perdu ne bloque pas tout l'entonnoir.
--
-- Drapeau sauvegardé : onboarding.funnel (clé disque `af`, Utilities/RefonteSave ; absent = 0 = pas encore évalué) :
--   bits 0-5  : étapes 1 à 6 atteintes
--   bits 6-8  : dernière étape ENVOYÉE (0..6)
--   bits 9-11 : achats comptés (0..FifthPurchase)
--   bit 12    : profil d'avant l'entonnoir (« ancien ») : rien n'est jamais envoyé
--   bit 13    : entonnoir évalué (profil neuf ou ancien)
-- Profil NEUF au premier chargement évalué : arrivée jamais vue, aucun bouton acheté, Réveil en cours. Sinon : ancien.
-- Testé : tests/unit/Analytics.spec.

local Analytics = require(script.Parent.Parent.Config.Analytics)

export type FunnelState = {
	achieved: { boolean }, -- 1..StepCount
	sent: number, -- dernière étape envoyée (0 = aucune)
	purchases: number, -- 0..FifthPurchase
	legacy: boolean,
	started: boolean,
}

export type ProfileFacts = {
	arrivalSeen: boolean, -- cinématique d'arrivée déjà vue (cinematicsSeen)
	padsBought: number, -- boutons au sol achetés
	awakening: boolean, -- Réveil en cours (onboarding.phase == "Awakening")
}

export type CinematicEnding = "Finished" | "Skipped" | "Off"

local STEP_COUNT = #Analytics.OnboardingSteps
local SENT_SHIFT, SENT_WIDTH = 6, 3
local BUY_SHIFT, BUY_WIDTH = 9, 3
local LEGACY_BIT = 12
local STARTED_BIT = 13
local MAX_ENCODED = 2 ^ 14 - 1

local FunnelRules = {}

FunnelRules.StepCount = STEP_COUNT
FunnelRules.MaxEncoded = MAX_ENCODED
FunnelRules.Steps = table.freeze({
	Arrival = 1,
	Cinematic = 2,
	FirstPurchase = 3,
	FifthPurchase = 4,
	LeaHired = 5,
	FirstLift = 6,
})
FunnelRules.CinematicEndings = table.freeze({ Finished = true, Skipped = true, Off = true })

local function blank(): FunnelState
	local achieved = table.create(STEP_COUNT, false)
	return { achieved = achieved, sent = 0, purchases = 0, legacy = false, started = false }
end

local function copy(state: FunnelState): FunnelState
	return {
		achieved = table.clone(state.achieved),
		sent = state.sent,
		purchases = state.purchases,
		legacy = state.legacy,
		started = state.started,
	}
end

function FunnelRules.New(): FunnelState
	return blank()
end

-- Entier sauvegardé -> état. Valeur invalide (non entier, hors bornes) : état vierge (pas encore évalué).
function FunnelRules.Decode(value: unknown): FunnelState
	local state = blank()
	if typeof(value) ~= "number" or value ~= value or value < 0 or value > MAX_ENCODED or value % 1 ~= 0 then
		return state
	end
	local n = value :: number
	for step = 1, STEP_COUNT do
		state.achieved[step] = bit32.extract(n, step - 1) == 1
	end
	state.sent = math.min(bit32.extract(n, SENT_SHIFT, SENT_WIDTH), STEP_COUNT)
	state.purchases = math.min(bit32.extract(n, BUY_SHIFT, BUY_WIDTH), Analytics.FifthPurchase)
	state.legacy = bit32.extract(n, LEGACY_BIT) == 1
	state.started = bit32.extract(n, STARTED_BIT) == 1
	return state
end

function FunnelRules.Encode(state: FunnelState): number
	local n = 0
	for step = 1, STEP_COUNT do
		if state.achieved[step] then
			n = bit32.replace(n, 1, step - 1)
		end
	end
	n = bit32.replace(n, math.clamp(state.sent, 0, STEP_COUNT), SENT_SHIFT, SENT_WIDTH)
	n = bit32.replace(n, math.clamp(state.purchases, 0, Analytics.FifthPurchase), BUY_SHIFT, BUY_WIDTH)
	if state.legacy then
		n = bit32.replace(n, 1, LEGACY_BIT)
	end
	if state.started then
		n = bit32.replace(n, 1, STARTED_BIT)
	end
	return n
end

function FunnelRules.IsFreshProfile(facts: ProfileFacts): boolean
	return not facts.arrivalSeen and facts.padsBought == 0 and facts.awakening
end

-- Premier chargement évalué. Profil neuf : étape 1 atteinte. Ancien : tout est marqué fait et envoyé, sans rien
-- envoyer (il n'entre jamais dans l'entonnoir). Déjà évalué : inchangé.
function FunnelRules.Start(state: FunnelState, fresh: boolean): FunnelState
	if state.started then
		return state
	end
	local out = copy(state)
	out.started = true
	if fresh then
		out.achieved[1] = true
		return out
	end
	out.legacy = true
	for step = 1, STEP_COUNT do
		out.achieved[step] = true
	end
	out.sent = STEP_COUNT
	out.purchases = Analytics.FifthPurchase
	return out
end

-- L'entonnoir suit-il encore ce joueur ? (évalué, profil neuf, pas fini d'envoyer)
function FunnelRules.IsActive(state: FunnelState): boolean
	return state.started and not state.legacy and state.sent < STEP_COUNT
end

-- Étape atteinte (copie). Renvoie aussi si elle est NOUVELLE. Étape 3 et suivantes : la cinématique (2) aussi.
function FunnelRules.Achieve(state: FunnelState, step: number): (FunnelState, boolean)
	if not FunnelRules.IsActive(state) or step < 1 or step > STEP_COUNT or step % 1 ~= 0 then
		return state, false
	end
	if state.achieved[step] then
		return state, false
	end
	local out = copy(state)
	out.achieved[step] = true
	if step >= FunnelRules.Steps.FirstPurchase then
		out.achieved[FunnelRules.Steps.Cinematic] = true
	end
	return out, true
end

-- Un achat de plus (copie) : étapes « 1er achat » et « 5e achat » atteintes au bon rang.
function FunnelRules.AddPurchase(state: FunnelState): FunnelState
	if not FunnelRules.IsActive(state) or state.purchases >= Analytics.FifthPurchase then
		return state
	end
	local out = copy(state)
	out.purchases += 1
	if out.purchases >= 1 then
		out = (FunnelRules.Achieve(out, FunnelRules.Steps.FirstPurchase))
	end
	if out.purchases >= Analytics.FifthPurchase then
		out = (FunnelRules.Achieve(out, FunnelRules.Steps.FifthPurchase))
	end
	return out
end

-- Étapes à envoyer maintenant, dans l'ordre (de sent + 1 tant qu'elles sont atteintes).
function FunnelRules.Pending(state: FunnelState): { number }
	local out: { number } = {}
	if not state.started or state.legacy then
		return out
	end
	local step = state.sent + 1
	while step <= STEP_COUNT and state.achieved[step] do
		table.insert(out, step)
		step += 1
	end
	return out
end

-- Étape envoyée (copie) : seulement la suivante dans l'ordre.
function FunnelRules.MarkSent(state: FunnelState, step: number): FunnelState
	if step ~= state.sent + 1 or not state.achieved[step] then
		return state
	end
	local out = copy(state)
	out.sent = step
	return out
end

-- Départ : événement personnalisé selon la durée de la session (secondes), nil au-delà de LateSeconds.
-- 0 à 60 s : « avant 60 s » ; 61 à 180 s : « entre 61 et 180 s » (secondes entières, arrondi vers le bas).
function FunnelRules.DepartureEvent(seconds: number): string?
	if typeof(seconds) ~= "number" or seconds ~= seconds or seconds < 0 then
		return nil
	end
	local s = math.floor(seconds)
	if s <= Analytics.Departure.EarlySeconds then
		return Analytics.Departure.EarlyEvent
	elseif s <= Analytics.Departure.LateSeconds then
		return Analytics.Departure.LateEvent
	end
	return nil
end

-- Façon de finir la cinématique envoyée par le client (2e argument facultatif de CinematicSeen). Absente ou invalide :
-- nil (l'étape 2 est atteinte quand même, sans événement de façon de finir).
function FunnelRules.Ending(value: unknown): CinematicEnding?
	if typeof(value) == "string" and FunnelRules.CinematicEndings[value] == true then
		return value :: CinematicEnding
	end
	return nil
end

local PRODUCT_SET: { [string]: boolean } = {}
for _, product in Analytics.ShopProducts do
	PRODUCT_SET[product] = true
end
table.freeze(PRODUCT_SET)
FunnelRules.ShopProductSet = PRODUCT_SET

-- Validation de la Remote ShopFunnel (nombre EXACT d'arguments) : ("Open") ou ("View", produit de la liste fermée).
function FunnelRules.ValidShopIntent(...: unknown): boolean
	local count = select("#", ...)
	local step = select(1, ...)
	if step == "Open" then
		return count == 1
	elseif step == "View" then
		local product = select(2, ...)
		return count == 2 and typeof(product) == "string" and PRODUCT_SET[product :: string] == true
	end
	return false
end

return table.freeze(FunnelRules)
