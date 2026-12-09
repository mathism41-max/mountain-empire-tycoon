--!strict
-- TipRules : pourboire du visiteur touché par une boule de neige (COFFRES_V7 §8, soirs : SOIREES §4.3), calcul PUR : montant, plafonds par visiteur, par minute et par fenêtre de 60 min (sauvegardée). Propriétaire : lead-luau-developer.
-- Valeurs : Config/EconomyShop.Tip. Le montant est une PRIME (raison "Tip", CountsAsBonus, dans BonusCap) versée par
-- Services/TipService (payeur réservé). Le client n'envoie jamais de montant. Testé : tests/unit/ItemsV7.spec.

local CollectionSave = require(script.Parent.CollectionSave)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)

export type TipWindow = CollectionSave.TipWindow
export type TipSession = {
	visitorAt: { [string]: number }, -- clé du visiteur -> dernier pourboire (horloge du serveur)
	minute: { number }, -- pourboires des 60 dernières secondes
}
export type TipRefusal = "VisitorCooldown" | "PerMinute" | "PerWindow" | "Amount"

local TipRules = {}

function TipRules.NewSession(): TipSession
	return { visitorAt = {}, minute = {} }
end

-- Montant (centimes) : RefSeconds de R_ref (centimes / min) × multiplicateur du soir, arrondi vers le bas à
-- RoundDownCents, MinCents au moins. Entrée invalide -> MinCents.
function TipRules.Amount(refPerMinuteCents: number, tipMult: number?): number
	local T = EconomyShop.Tip
	local ref = if refPerMinuteCents == refPerMinuteCents
			and refPerMinuteCents > 0
			and refPerMinuteCents < math.huge
		then refPerMinuteCents
		else 0
	local mult = if tipMult and tipMult == tipMult then math.clamp(tipMult, 1, 2) else 1
	local raw = ref * T.RefSeconds / 60 * mult
	local rounded = math.floor(raw / T.RoundDownCents) * T.RoundDownCents
	return math.max(T.MinCents, rounded)
end

-- Un pourboire est-il permis maintenant ? Renvoie la NOUVELLE fenêtre (à sauvegarder) et la session mise à jour (COPIES)
-- si oui. Les refus ne changent rien.
function TipRules.Check(
	session: TipSession,
	window: TipWindow,
	visitorKey: string,
	now: number
): (TipWindow?, TipSession?, TipRefusal?)
	local T = EconomyShop.Tip
	local last = session.visitorAt[visitorKey]
	if last ~= nil and now - last < T.VisitorCooldownSeconds then
		return nil, nil, "VisitorCooldown"
	end
	local minute: { number } = {}
	for _, at in session.minute do
		if now - at < 60 then
			table.insert(minute, at)
		end
	end
	if #minute >= T.PerMinute then
		return nil, nil, "PerMinute"
	end
	local start, count = window.start, window.count
	if start <= 0 or now - start >= T.WindowSeconds or now < start then
		start, count = now, 0
	end
	if count >= T.PerWindow then
		return nil, nil, "PerWindow"
	end
	table.insert(minute, now)
	local visitorAt = table.clone(session.visitorAt)
	visitorAt[visitorKey] = now
	-- Ménage : visiteurs hors délai oubliés (session bornée).
	for key, at in visitorAt do
		if now - at >= T.VisitorCooldownSeconds then
			visitorAt[key] = nil
		end
	end
	return { start = math.floor(start), count = math.min(count + 1, CollectionSave.Limits.TipCountMax) },
		{ visitorAt = visitorAt, minute = minute },
		nil
end

return table.freeze(TipRules)
