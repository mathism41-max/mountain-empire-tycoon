--!strict
-- PartyMomentRules : moment « Fête ×2 » (docs/design/SCENARIO_FETE_X2.md, réponses du créateur du 2026-12-18) : déroulé du lancement (5 s, 2 s ensuite), sauts des skieurs, confettis, compte à rebours et part exacte de la Fête dans une recette. Propriétaire : lead-luau-developer.
--
-- Règles PURES (aucun service, aucune Instance). L'argent ne change pas : GainPart ne fait que MESURER ce qu'une recette
-- déjà versée doit à la Fête. Testées par tests/unit/PartyMoment.spec.luau.

local PartyMomentRules = {}

export type Plan = {
	dimFrom: number, -- la lumière baisse
	boomAt: number, -- impact : lumière chaude, titre
	hopFrom: number, -- les skieurs sautent
	hopTo: number,
	confettiAt: number, -- -1 : aucun jet
	shrinkAt: number, -- le titre glisse vers la plaque d'argent
	badgeAt: number, -- le badge apparaît
	endAt: number,
}

PartyMomentRules.Full = table.freeze({
	dimFrom = 0,
	boomAt = 0.8,
	hopFrom = 1.2,
	hopTo = 2.5,
	confettiAt = 2,
	shrinkAt = 2.5,
	badgeAt = 3.2,
	endAt = 5,
} :: Plan)
PartyMomentRules.Short = table.freeze({
	dimFrom = 0,
	boomAt = 0.1,
	hopFrom = 0.3,
	hopTo = 1.3,
	confettiAt = -1,
	shrinkAt = 1.1,
	badgeAt = 1.6,
	endAt = 2,
} :: Plan)

PartyMomentRules.WaitSeconds = 20 -- attente d'un joueur libre au-delà de laquelle on joue la version courte
PartyMomentRules.HopSeconds = 0.55
PartyMomentRules.HopStuds = 2.2
PartyMomentRules.HopShare = 5 -- 1 skieur servi sur 5 saute pendant la Fête
PartyMomentRules.ConfettiSeconds = 20
PartyMomentRules.ConfettiStuds = 60
PartyMomentRules.CountdownSeconds = 10

local MAX_SAFE = 2 ^ 53 - 1
local DIM = 0.16

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

function PartyMomentRules.PlanFor(playedBefore: boolean, waited: number): Plan
	return if playedBefore or waited > PartyMomentRules.WaitSeconds
		then PartyMomentRules.Short
		else PartyMomentRules.Full
end

-- Que faire quand la fin de la Fête change ? `before` nil : 1re valeur reçue (reconnexion), aucun lancement rejoué.
function PartyMomentRules.Change(before: any, after: any, now: number): "None" | "Launch" | "Extend" | "Resume"
	if not finite(after) or after <= now then
		return "None"
	end
	if before == nil then
		return "Resume"
	end
	if finite(before) and before > now then
		return if after > before then "Extend" else "None"
	end
	return "Launch"
end

-- Luminosité ajoutée à l'image (<= 0) : baisse, arrêt, puis retour sec à l'impact (fondu de 0,6 s en flashs réduits).
function PartyMomentRules.Dim(plan: Plan, t: number, soft: boolean): number
	if plan.boomAt <= 0.2 or t < plan.dimFrom then
		return 0
	end
	local length = math.max((plan.boomAt - plan.dimFrom) * 0.75, 0.01)
	local down = math.clamp((t - plan.dimFrom) / length, 0, 1)
	local back = math.clamp((t - plan.boomAt) / (if soft then 0.6 else 0.12), 0, 1)
	return -DIM * down * (1 - back)
end

-- Ton chaud de la station (0..1) : monte à l'impact, reste pendant la Fête.
function PartyMomentRules.Warm(plan: Plan, t: number, soft: boolean): number
	return math.clamp((t - plan.boomAt) / (if soft then 0.6 else 0.25), 0, 1)
end

-- Taille du titre : arrive en grand, dépasse une fois, se pose (calme : 1 tout de suite).
function PartyMomentRules.TitleScale(plan: Plan, t: number, calm: boolean): number
	local since = t - plan.boomAt
	if since < 0 then
		return 0
	elseif calm or since >= 0.5 then
		return 1
	elseif since < 0.16 then
		return 0.3 + 0.9 * (since / 0.16)
	end
	local k = (since - 0.16) / 0.34
	return 1 + 0.2 * (1 - k) * math.cos(k * math.pi * 1.5)
end

-- Décalage stable d'un skieur (0..1), pour qu'ils ne sautent pas tous ensemble.
function PartyMomentRules.Offset(id: number): number
	return (id * 0.618034) % 1
end

-- Hauteur d'un saut commencé il y a `since` secondes (0 hors du saut).
function PartyMomentRules.Hop(since: number): number
	if since <= 0 or since >= PartyMomentRules.HopSeconds then
		return 0
	end
	return PartyMomentRules.HopStuds * math.sin(math.pi * since / PartyMomentRules.HopSeconds)
end

-- Saut du lancement : `t` secondes depuis le début du moment.
function PartyMomentRules.LaunchHop(plan: Plan, id: number, t: number): number
	local room = math.max(plan.hopTo - plan.hopFrom - PartyMomentRules.HopSeconds, 0)
	return PartyMomentRules.Hop(t - plan.hopFrom - PartyMomentRules.Offset(id) * room)
end

function PartyMomentRules.Celebrates(id: number): boolean
	return id % PartyMomentRules.HopShare == 0
end

-- Secondes du compte à rebours rouge (1..10), nil sinon.
function PartyMomentRules.Countdown(endsAt: any, now: number): number?
	if not finite(endsAt) or endsAt <= now then
		return nil
	end
	local left = math.ceil(endsAt - now)
	return if left <= PartyMomentRules.CountdownSeconds then left else nil
end

-- Part d'une recette versée qui vient de la Fête : recette × (1 − sans / avec) ; `share` = avec / sans (>= 1).
function PartyMomentRules.GainPart(cents: any, share: any): number
	if not finite(cents) or cents <= 0 or not finite(share) or share <= 1 then
		return 0
	end
	return math.min(cents * (1 - 1 / share), MAX_SAFE)
end

return table.freeze(PartyMomentRules)
