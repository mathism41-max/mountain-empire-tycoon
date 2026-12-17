--!strict
-- HandsOnSave : sauvegarde des achats du début de la « nouvelle boucle du début » (lot 5 ; accord du créateur du 2026-12-17). Champ FACULTATIF `handsOn` de Types/PlayerData, clé disque `ho`, ajouté SANS changer de schéma (comme `guides` / `gd`). Module PUR. Propriétaire : lead-luau-developer.
--
-- Forme : UN entier 0..MaxSteps = le nombre d'achats faits, dans l'ordre FIGÉ `Order` (chaque achat débloque le
-- suivant : 2 = verte B et porter 4 paires). L'ordre de déblocage est donc toujours cohérent, quelle que soit la
-- valeur lue (jamais de verte C sans verte B). 0 = rien acheté = aucune clé écrite.
--
-- Règles :
-- - Order : ordre FIGÉ, ajout à la FIN seulement (le rang d'un achat est écrit dans des sauvegardes).
-- - Lecture défensive (jamais une erreur de chargement) : absent -> 0, sans correction (toute partie d'avant ce
--   champ) ; pas un nombre, NaN, infini, négatif, non entier -> 0, corrigé ; plus grand que MaxSteps (serveur plus
--   récent, ou valeur abîmée) -> MaxSteps, corrigé.
-- - Aucun argent ici : relire ce champ ne crédite ni ne débite rien. Seul Services/HandsOnService l'écrit, et
--   seulement interrupteur Features.HandsOnStart allumé ; éteint, le champ reste tel quel et personne ne le lit.
--
-- API :
--   HandsOnSave.Order, HandsOnSave.MaxSteps
--   HandsOnSave.Decode(raw): (number, number)        -- (étapes, nombre de corrections)
--   HandsOnSave.Encode(steps): number?               -- forme disque ; nil si rien acheté
--   HandsOnSave.Steps(bought): number                -- achats faits dans l'ordre, depuis le début de la liste
--   HandsOnSave.Bought(steps): { [string]: boolean } -- table neuve

local HandsOnSave = {}

-- ORDRE FIGÉ : ajouter à la fin seulement.
HandsOnSave.Order = table.freeze({ "GreenB", "Carry4", "NewSkis", "Rack2", "GreenC" })
HandsOnSave.MaxSteps = #HandsOnSave.Order

local function clean(steps: unknown): number?
	if typeof(steps) ~= "number" or steps ~= steps or steps < 0 or steps == math.huge then
		return nil
	end
	if math.floor(steps) ~= steps then
		return nil
	end
	return steps
end

function HandsOnSave.Decode(raw: unknown): (number, number)
	if raw == nil then
		return 0, 0
	end
	local steps = clean(raw)
	if steps == nil then
		return 0, 1
	end
	if steps > HandsOnSave.MaxSteps then
		return HandsOnSave.MaxSteps, 1
	end
	return steps, 0
end

function HandsOnSave.Encode(steps: unknown): number?
	local value = clean(steps)
	if value == nil or value == 0 then
		return nil
	end
	return math.min(value, HandsOnSave.MaxSteps)
end

-- Nombre d'achats faits dans l'ordre, depuis le début de la liste : s'arrête au premier achat manquant (un achat
-- « plus loin » sans les précédents ne compte pas).
function HandsOnSave.Steps(bought: { [string]: boolean }): number
	local steps = 0
	for _, id in HandsOnSave.Order do
		if bought[id] ~= true then
			break
		end
		steps += 1
	end
	return steps
end

function HandsOnSave.Bought(steps: unknown): { [string]: boolean }
	local count = HandsOnSave.Decode(steps)
	local bought: { [string]: boolean } = {}
	for index = 1, count do
		bought[HandsOnSave.Order[index]] = true
	end
	return bought
end

return table.freeze(HandsOnSave)
