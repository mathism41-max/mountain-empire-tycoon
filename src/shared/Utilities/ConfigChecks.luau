--!strict
-- ConfigChecks : contrôles PURS de cohérence de la configuration, appelés au chargement de Config/Economy et testés avec de mauvaises valeurs. Propriétaire : lead-luau-developer.
-- Aucun require (Config/Economy l'utilise : pas de cycle). Chaque fonction renvoie nil si tout va bien, sinon un
-- message d'erreur clair (Config/Economy le passe à error() : un require cassé se voit tout de suite).

local ConfigChecks = {}

local function isPercent(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value <= 100
end

-- Correctif QA E3-05 : pourcentages de remboursement d'une démolition (DemolishRefundPercent, GiftedRefundPercent).
-- Chacun dans [0, 100] (fraction 0..1 du prix payé) et un objet offert ne rembourse jamais plus qu'un objet payé.
-- Au-delà de 100 %, chaque cycle poser / démolir créerait de l'argent (D11).
function ConfigChecks.RefundPercents(demolish: unknown, gifted: unknown): string?
	if not isPercent(demolish) then
		return `[Config.Economy] DemolishRefundPercent doit être un nombre entre 0 et 100 (reçu {tostring(demolish)})`
	end
	if not isPercent(gifted) then
		return `[Config.Economy] GiftedRefundPercent doit être un nombre entre 0 et 100 (reçu {tostring(gifted)})`
	end
	if (gifted :: number) > (demolish :: number) then
		return `[Config.Economy] GiftedRefundPercent ({gifted}) ne peut pas dépasser DemolishRefundPercent ({demolish})`
	end
	return nil
end

local function isPositiveInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value > 0
		and value ~= math.huge
		and math.floor(value) == value
end

-- Règle E4-03 (GDD v1.2 §5) : plafonds historiques du prix payé par genre (Economy.RefundCeilings). Chaque genre
-- de `fullPrices` (prix complet ACTUEL : pose + améliorations) doit avoir un plafond entier > 0 et >= ce prix.
-- Sinon, une hausse de prix non reportée dans le plafond ferait borner (et perdre) un prix payé légitime.
function ConfigChecks.RefundCeilings(ceilings: { [string]: unknown }, fullPrices: { [string]: number }): string?
	if typeof(ceilings) ~= "table" then
		return "[Config.Economy] RefundCeilings manquant"
	end
	local kinds: { string } = {}
	for kind in fullPrices do
		table.insert(kinds, kind)
	end
	table.sort(kinds)
	for _, kind in kinds do
		local ceiling = ceilings[kind]
		if not isPositiveInteger(ceiling) then
			return `[Config.Economy] RefundCeilings.{kind} doit être un entier > 0 (reçu {tostring(ceiling)})`
		end
		if (ceiling :: number) < fullPrices[kind] then
			return `[Config.Economy] RefundCeilings.{kind} ({ceiling}) < prix complet actuel ({fullPrices[kind]}) : `
				.. "relever le plafond (il ne peut que monter, règle E4-03)"
		end
	end
	return nil
end

-- Correctif QA E5-02 : un instantané VisitorState (en-tête + visiteurs simulés au plus) doit tenir dans la limite
-- d'un UnreliableRemoteEvent, sinon Roblox le jette sans erreur côté jeu (plus aucun figurant).
function ConfigChecks.SnapshotSize(
	maxSimulated: unknown,
	headerBytes: number,
	visitorBytes: number,
	maxBytes: number
): string?
	if not isPositiveInteger(maxSimulated) then
		return `[Config.Economy] Visitors.MaxSimulated doit être un entier > 0 (reçu {tostring(maxSimulated)})`
	end
	local size = headerBytes + visitorBytes * (maxSimulated :: number)
	if size > maxBytes then
		return `[Config.Economy] Visitors.MaxSimulated = {maxSimulated} : instantané de {size} octets > {maxBytes} `
			.. "(limite d'un UnreliableRemoteEvent, VisitorCodec.MaxBytes)"
	end
	return nil
end

return table.freeze(ConfigChecks)
