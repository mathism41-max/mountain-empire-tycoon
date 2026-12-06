--!strict
-- StationLedger : séquences PURES « objet de station <-> argent » dans le bon ordre (corrections QA E3-01 et E3-02), communes aux bâtiments, à la piste et au téléski. Propriétaire : lead-luau-developer.
-- Règle générale (TechnicalArchitecture §3) : tout état qui empêche un second paiement ou un dépassement de
-- plafond est posé AVANT le mouvement d'argent, et défait si le mouvement est refusé. Raison : EconomyService
-- émet BalanceChanged pendant le crédit / débit, et Signal exécute chaque écouteur immédiatement (task.spawn)
-- avant le retour ; un écouteur qui rappellerait Place / Remove doit voir l'état final, pas l'état d'avant.
-- Aucun service ni Instance : l'argent est passé en fonction (pay / credit). Testé par tests/unit/Track.spec.

local Limits = require(script.Parent.Parent.Config.Limits)

export type IdCounter = { nextId: number }

local StationLedger = {}

-- Pose (E3-02) : réserve l'identifiant (station.nextId) et ENREGISTRE l'objet dans `list` AVANT de payer ; si
-- `pay()` refuse, l'objet est retiré et l'identifiant rendu (seulement s'il est toujours le dernier attribué).
-- Un appel réentrant pendant `pay()` voit donc l'objet (plafond, chevauchement). Renvoie (accepté, objet, refus) :
-- refus "Cap" (identifiants épuisés) ou "Funds" (paiement refusé).
function StationLedger.InsertThenPay<T>(
	station: IdCounter,
	list: { T },
	build: (id: number) -> T,
	pay: () -> boolean
): (boolean, T?, ("Cap" | "Funds")?)
	local id = station.nextId
	if id > Limits.MaxId then
		return false, nil, "Cap"
	end
	local record = build(id)
	station.nextId = id + 1
	table.insert(list, record)
	if not pay() then
		local position = table.find(list, record)
		if position then
			table.remove(list, position)
		end
		if station.nextId == id + 1 then
			station.nextId = id
		end
		return false, nil, "Funds"
	end
	return true, record, nil
end

-- Démolition (E3-01) : RETIRE l'objet de `list` AVANT de créditer le remboursement ; si `credit(refund)` refuse
-- (plafond du solde), l'objet est remis à sa place. Un appel réentrant pendant le crédit ne trouve plus l'objet :
-- un seul remboursement. Un remboursement nul ne crédite rien. Renvoie (accepté, refus) : "Invalid" (objet
-- absent de la liste) ou "Cap" (crédit refusé).
function StationLedger.RemoveThenRefund<T>(
	list: { T },
	record: T,
	refund: number,
	credit: (number) -> boolean
): (boolean, ("Invalid" | "Cap")?)
	local position = table.find(list, record)
	if position == nil then
		return false, "Invalid"
	end
	table.remove(list, position)
	if refund > 0 and not credit(refund) then
		table.insert(list, math.min(position, #list + 1), record)
		return false, "Cap"
	end
	return true, nil
end

return table.freeze(StationLedger)
