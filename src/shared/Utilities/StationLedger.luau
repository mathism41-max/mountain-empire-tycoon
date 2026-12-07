--!strict
-- StationLedger : séquences PURES « objet de station <-> argent » dans le bon ordre (corrections QA E3-01 et E3-02), communes aux bâtiments, à la piste et au téléski. Propriétaire : lead-luau-developer.
-- Règle générale (TechnicalArchitecture §3) : tout état qui empêche un second paiement ou un dépassement de
-- plafond est posé AVANT le mouvement d'argent, et défait si le mouvement est refusé. Raison : EconomyService
-- émet BalanceChanged pendant le crédit / débit, et Signal exécute chaque écouteur immédiatement (task.spawn)
-- avant le retour ; un écouteur qui rappellerait Place / Remove doit voir l'état final, pas l'état d'avant.
-- Aucun service ni Instance : l'argent est passé en fonction (pay / credit). Testé par tests/unit/Track.spec (RefundRemoved : B6Fixes.spec).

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

-- Retraits au chargement (S6-04, même règle que RemoveThenRefund) : les objets de `removed` sont DÉJÀ hors de
-- `list` ; `refund(record)` crédite chacun (vrai : rendu ou rien à rendre ; faux : crédit refusé, plafond du solde,
-- ou cadeau qu'on ne peut pas rendre). Un objet refusé est REMIS dans `list` (gardé pour un prochain chargement).
-- Renvoie la liste des objets remis.
function StationLedger.RefundRemoved<T>(list: { T }, removed: { T }, refund: (record: T) -> boolean): { T }
	local kept: { T } = {}
	for _, record in removed do
		if not refund(record) then
			if table.find(list, record) == nil then
				table.insert(list, record)
			end
			table.insert(kept, record)
		end
	end
	return kept
end

-- Amélioration (jalon 5, même règle « état avant argent ») : passe l'objet au niveau suivant et ajoute `cost` à
-- son prix payé AVANT de payer ; si `pay()` refuse, niveau et prix payé sont rétablis (seulement s'ils n'ont pas
-- été changés entre-temps). Un appel réentrant pendant le débit voit déjà le niveau suivant (pas de double
-- amélioration) ; une démolition réentrante rembourse le prix payé amélioration comprise, qui vient d'être
-- débité. Renvoie (accepté, refus "Funds").
function StationLedger.UpgradeThenPay(
	record: { level: number, paid: number },
	cost: number,
	pay: () -> boolean
): (boolean, "Funds"?)
	local level, paid = record.level, record.paid
	record.level = level + 1
	record.paid = paid + cost
	if not pay() then
		if record.level == level + 1 and record.paid == paid + cost then
			record.level = level
			record.paid = paid
		end
		return false, "Funds"
	end
	return true, nil
end

-- Pastille d'un objet de station (refonte B2, UpgradeService) : ajoute `cost` au prix payé de l'objet (base du
-- remboursement à la démolition) AVANT de payer ; rétabli si `pay()` refuse (seulement s'il n'a pas changé
-- entre-temps). Le niveau ne change pas. Renvoie (accepté, refus "Funds").
function StationLedger.AddPaidThenPay(record: { paid: number }, cost: number, pay: () -> boolean): (boolean, "Funds"?)
	local paid = record.paid
	record.paid = paid + cost
	if not pay() then
		if record.paid == paid + cost then
			record.paid = paid
		end
		return false, "Funds"
	end
	return true, nil
end

return table.freeze(StationLedger)
