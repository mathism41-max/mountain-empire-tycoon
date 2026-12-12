--!strict
-- GiftMomentRules : moment où le TOUT 1er cadeau du jour (×2 + lagopède) devient prêt : la 1re « attente d'argent » de plus de WaitSeconds, comptée seulement après le carnet, sans client à encaisser au guichet, et au moins MenuCalmSeconds après un nouveau menu (DEC-155 point 3, DEC-156 point 3 ; Config/EarlyMoments.FirstGift). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance, aucune horloge (le serveur passe `now`, secondes de session ou UNIX).
-- Appliqué chaque seconde par Services/DailyGiftService ; testé par tests/unit/GiftMoment.spec.
--
-- Une seconde compte comme « attente d'argent » si : carnet acheté, aucune dépense pendant cette seconde (le joueur
-- épargne), et aucun client n'attend d'être encaissé par le joueur (file du guichet non vide sans employé). Une
-- dépense, un client qui attend ou un carnet pas encore acheté remettent l'attente à zéro (attente CONTINUE).
-- Prêt quand : attente >= WaitSeconds ET calme du menu tenu ; ou filet : FallbackSeconds depuis le 1er pas vu avec le
-- carnet (même session) ET calme du menu tenu. Une fois prêt, l'état ne revient jamais en arrière (dans la session).
--
-- API :
--   GiftMomentRules.New(): State
--   GiftMomentRules.NoteMenu(state, now): State                     -- un nouveau menu vient d'apparaître
--   GiftMomentRules.Step(state, input, config?): (State, boolean)   -- (nouvel état, vient de devenir prêt)

local EarlyMoments = require(script.Parent.Parent.Config.EarlyMoments)

export type State = {
	waited: number, -- secondes d'attente continue
	notebookSeenAt: number?, -- 1er pas vu avec le carnet (filet)
	menuAt: number?, -- dernier nouveau menu
	ready: boolean,
	lastAt: number?, -- pas précédent (durée du pas)
}

export type Input = {
	now: number,
	notebookOwned: boolean,
	spent: boolean, -- une dépense depuis le pas précédent
	customerWaiting: boolean, -- un client attend d'être encaissé par le joueur
}

local GiftMomentRules = {}

local MAX_STEP = 5 -- un pas plus long (serveur bloqué) ne compte que pour 5 s

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function GiftMomentRules.New(): State
	return { waited = 0, notebookSeenAt = nil, menuAt = nil, ready = false, lastAt = nil }
end

function GiftMomentRules.NoteMenu(state: State, now: number): State
	local out = table.clone(state)
	if finite(now) then
		out.menuAt = now
	end
	return out
end

-- Calme du menu tenu à `now` ?
function GiftMomentRules.MenuCalm(state: State, now: number, config: EarlyMoments.FirstGiftMoment?): boolean
	local c = config or EarlyMoments.FirstGift
	local menuAt = state.menuAt
	return menuAt == nil or (finite(now) and now - menuAt >= c.MenuCalmSeconds)
end

function GiftMomentRules.Step(state: State, input: Input, config: EarlyMoments.FirstGiftMoment?): (State, boolean)
	local c = config or EarlyMoments.FirstGift
	if state.ready then
		return state, false
	end
	local out = table.clone(state)
	local now = input.now
	if not finite(now) then
		return out, false
	end
	local dt = if out.lastAt ~= nil then math.clamp(now - out.lastAt, 0, MAX_STEP) else 0
	out.lastAt = now
	if not input.notebookOwned then
		out.waited = 0
		return out, false
	end
	if out.notebookSeenAt == nil then
		out.notebookSeenAt = now
	end
	if input.spent or input.customerWaiting then
		out.waited = 0
	else
		out.waited += dt
	end
	local calm = GiftMomentRules.MenuCalm(out, now, c)
	local waitedEnough = out.waited >= c.WaitSeconds
	local fallback = now - (out.notebookSeenAt :: number) >= c.FallbackSeconds
	if calm and (waitedEnough or fallback) then
		out.ready = true
		return out, true
	end
	return out, false
end

-- Test PS5 du créateur (2026-12-12 : cadeau du jour ouvert tout seul, « Récupérer » refusé, puis plus moyen de le
-- rouvrir). Cause : tant que le 1er cadeau est retenu, le serveur publiait DailyReadyAt = (heure de publication +
-- FallbackSeconds) UNE fois ; 10 min plus tard (carnet pas encore acheté), cette heure était passée : le client le
-- croyait prêt (DailyRules.ShouldAutoOpen, bouton « Récupérer ») alors que le serveur le retenait encore (« NotReady »).
-- Règle : tant qu'il est retenu, l'heure publiée reste au moins HeldMarginSeconds dans le futur. Renvoie la nouvelle
-- heure à publier (UNIX, `now` + FallbackSeconds), ou nil si l'heure publiée tient encore.
GiftMomentRules.HeldMarginSeconds = 60

function GiftMomentRules.HeldReadyAt(published: unknown, now: number, config: EarlyMoments.FirstGiftMoment?): number?
	local c = config or EarlyMoments.FirstGift
	if not finite(now) then
		return nil
	end
	if finite(published) and (published :: number) - now >= GiftMomentRules.HeldMarginSeconds then
		return nil
	end
	return now + math.max(c.FallbackSeconds, GiftMomentRules.HeldMarginSeconds * 2)
end

return table.freeze(GiftMomentRules)
