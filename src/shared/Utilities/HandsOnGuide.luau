--!strict
-- HandsOnGuide : règles pures des pas au sol de la « nouvelle boucle du début » (décision du créateur du 17/12) : la 1re fois de chaque action, des pas mènent au bon endroit ; une action déjà apprise n'en a plus, sauf si le joueur ne la fait pas (trop longtemps sans avancer, ou trop loin) : les pas reviennent. Aucune Instance, aucun service : appliquées par le SERVEUR (Services/HandsOnService), affichées par le client (Controllers/HandsOnGuideController, par UI/PadGuide). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Étapes (Goal) : "Slope" (poser la 1re piste au PC), "Stamp" (tamponner au guichet), "Give" (donner les skis aux
--   clients), "Take" (prendre des skis au râtelier), "Hire" (embaucher Léa au PC), "Shop" (acheter au PC : la Carte
--   ou le trait de Léa). La réparation du téléski n'en est pas une : le guidage existant vers le boulon
--   (HeritageBoltController.GetBoltSpot, lu par UI/PadGuide) la couvre déjà, sans rien changer.
-- - Étapes possibles (Available), dans l'ordre de priorité : pas de piste -> "Slope" seule ; ensuite "Stamp" (un client
--   attend son tampon), "Give" (un client attend ses skis et le joueur en porte), "Take" (il manque des paires et la
--   portée le permet), "Hire" (Léa débloquée, embauche payable), "Shop" (un achat du PC payable).
--   Lot de tampons commencé, pas fini (18/12 : 1 appui = 1 forfait) -> "Stamp" seule : les pas restent au comptoir
--   jusqu'au dernier client du lot. L'action est apprise au dernier coup (Services/HandsOnService).
-- - Étape guidée (Pick) : la 1re étape possible PAS ENCORE APPRISE (la 1re fois de chaque action passe devant) ;
--   toutes apprises : la 1re étape possible (celle que rappellent les pas qui reviennent).
-- - Mémo des actions apprises : celles faites dans la session (Learn, gardé par le serveur jusqu'au départ du joueur),
--   plus celles qui se DÉDUISENT de la sauvegarde existante (Derive : piste ouverte, au moins un client servi à la main,
--   un achat de la boucle, Léa embauchée). Aucun champ de sauvegarde nouveau.
-- - Affichage (Step) : étape pas apprise -> pas montrés (UI/PadGuide les efface seul à moins de 3 m). Étape apprise
--   -> pas cachés, sauf s'il reste Config.Guide.RemindIdleSeconds sans avancer (depuis le changement d'étape ou sa
--   dernière action réussie, Progress) ou s'il est à plus de RemindFarStuds de l'endroit ; une fois revenus, ils
--   restent jusqu'à ce qu'il arrive à ArriveStuds (le délai repart alors de zéro), ou que l'étape change.
-- Tests : tests/unit/HandsOnGuide.spec.
--
-- API :
--   HandsOnGuide.Order: { Goal }
--   HandsOnGuide.Available(view): { Goal }
--   HandsOnGuide.Pick(available, learned): Goal?
--   HandsOnGuide.Derive(facts): Learned
--   HandsOnGuide.Learn(learned, goal?): Learned          -- même table si rien ne change
--   HandsOnGuide.Merge(a, b): Learned
--   HandsOnGuide.ForOutcome(kind, item?): Goal?          -- action réussie d'un appui -> étape apprise
--   HandsOnGuide.ForTeam(action): Goal?                  -- embauche ("Hire") ou trait de Léa ("Shop")
--   HandsOnGuide.NewTrack(now): Track
--   HandsOnGuide.Step(track, goal?, learned, distance?, now): Track   -- même table si rien ne change
--   HandsOnGuide.Progress(track, now): Track             -- action réussie : le délai repart, pas cachés
--   HandsOnGuide.List(learned): string                   -- "Give,Slope,…" (journal, diagnostic)

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnGuide = {}

export type Goal = "Slope" | "Stamp" | "Give" | "Take" | "Hire" | "Shop"
export type Learned = { [string]: boolean }

-- Ce que le serveur lit pour savoir quelles étapes sont possibles maintenant.
export type View = {
	stage: string, -- HandsOnRules.Stage : "Repair" | "Pc" | "Customers"
	stamp: number, -- clients qui attendent leur tampon
	lotLeft: number?, -- coups qui restent dans le lot de tampons en cours (HandsOnRules.LotLeft ; absent = 0)
	skis: number, -- clients qui attendent leurs skis
	carrying: number, -- paires portées
	carryMax: number, -- portée
	hireReady: boolean, -- Léa débloquée ET le solde couvre l'embauche
	shopReady: boolean, -- un achat du PC (Carte ou trait de Léa) ET le solde le couvre
}

-- Ce qui se déduit de la sauvegarde existante (rien de nouveau n'est stocké).
export type Facts = {
	slopeOpen: boolean,
	servedByHand: number, -- compteur existant (PadService) : clients servis en entier à la main
	shopSteps: number, -- achats de la boucle sauvegardés (champ `handsOn`, Utilities/HandsOnSave)
	leaHired: boolean,
}

-- `since` : changement d'étape ou dernière action réussie ; `showing` : pas montrés.
export type Track = { goal: Goal?, since: number, showing: boolean }

local ORDER: { Goal } = { "Slope", "Stamp", "Give", "Take", "Hire", "Shop" }
HandsOnGuide.Order = table.freeze(ORDER)

local function count(value: unknown): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.max(0, math.floor(value))
end

function HandsOnGuide.Available(view: View): { Goal }
	local list: { Goal } = {}
	if view.stage == "Repair" then
		return list -- guidage existant vers le boulon
	end
	if view.stage ~= "Customers" then
		table.insert(list, "Slope")
		return list
	end
	if count(view.lotLeft) > 0 then
		table.insert(list, "Stamp")
		return list
	end
	local stamp, skis = count(view.stamp), count(view.skis)
	local carrying, carryMax = count(view.carrying), count(view.carryMax)
	if stamp > 0 then
		table.insert(list, "Stamp")
	end
	if skis > 0 and carrying > 0 then
		table.insert(list, "Give")
	end
	if skis > carrying and carrying < carryMax then
		table.insert(list, "Take")
	end
	if view.hireReady then
		table.insert(list, "Hire")
	end
	if view.shopReady then
		table.insert(list, "Shop")
	end
	return list
end

function HandsOnGuide.Pick(available: { Goal }, learned: Learned): Goal?
	for _, goal in available do
		if not learned[goal] then
			return goal
		end
	end
	return available[1]
end

function HandsOnGuide.Derive(facts: Facts): Learned
	local served = count(facts.servedByHand) > 0
	return {
		Slope = facts.slopeOpen == true,
		Stamp = served,
		Take = served,
		Give = served,
		Shop = count(facts.shopSteps) > 0,
		Hire = facts.leaHired == true,
	}
end

function HandsOnGuide.Learn(learned: Learned, goal: Goal?): Learned
	if goal == nil or learned[goal] then
		return learned
	end
	local after = table.clone(learned)
	after[goal] = true
	return after
end

function HandsOnGuide.Merge(a: Learned, b: Learned): Learned
	local merged: Learned = {}
	for goal, on in a do
		if on then
			merged[goal] = true
		end
	end
	for goal, on in b do
		if on then
			merged[goal] = true
		end
	end
	return merged
end

-- Appui réussi (HandsOnRules.Outcome) -> étape apprise. "None" (refus) : rien.
function HandsOnGuide.ForOutcome(kind: unknown, item: unknown): Goal?
	if kind == "Stamp" or kind == "Take" or kind == "Give" then
		return kind :: Goal
	elseif kind == "Buy" then
		return if item == "GreenSlope" then "Slope" else "Shop"
	end
	return nil
end

-- Demande d'équipe réussie au PC : l'embauche de Léa, ou un niveau de son trait (un achat du PC comme un autre).
function HandsOnGuide.ForTeam(action: unknown): Goal?
	if action == "Hire" then
		return "Hire"
	elseif action == "Train" then
		return "Shop"
	end
	return nil
end

function HandsOnGuide.NewTrack(now: number): Track
	return { goal = nil, since = now, showing = false }
end

local function with(track: Track, goal: Goal?, since: number, showing: boolean): Track
	if track.goal == goal and track.since == since and track.showing == showing then
		return track
	end
	return { goal = goal, since = since, showing = showing }
end

-- `distance` : à plat, en studs, des pieds du joueur à l'endroit de l'étape (nil : inconnue, seul le délai compte).
function HandsOnGuide.Step(track: Track, goal: Goal?, learned: boolean, distance: number?, now: number): Track
	local cfg = HandsOnStart.Guide
	local since, wasShowing = track.since, track.showing
	if goal ~= track.goal then
		since, wasShowing = now, false
	end
	if goal == nil then
		return with(track, nil, since, false)
	end
	if not learned then
		return with(track, goal, since, true)
	end
	local known = distance ~= nil and distance == distance
	if wasShowing then
		if known and (distance :: number) <= cfg.ArriveStuds then
			return with(track, goal, now, false) -- arrivé : pas effacés, le délai repart
		end
		return with(track, goal, since, true)
	end
	local idle = now - since >= cfg.RemindIdleSeconds
	local far = known and (distance :: number) > cfg.RemindFarStuds
	return with(track, goal, since, idle or far)
end

function HandsOnGuide.Progress(track: Track, now: number): Track
	return { goal = track.goal, since = now, showing = false }
end

function HandsOnGuide.List(learned: Learned): string
	local ids: { string } = {}
	for _, goal in HandsOnGuide.Order do
		if learned[goal] then
			table.insert(ids, goal)
		end
	end
	return table.concat(ids, ",")
end

return HandsOnGuide
