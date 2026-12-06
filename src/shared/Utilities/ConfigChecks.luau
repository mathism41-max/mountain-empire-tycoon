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

return table.freeze(ConfigChecks)
