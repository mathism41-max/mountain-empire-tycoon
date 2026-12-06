--!strict
-- Strings : textes du HUD (français) centralisés pour la future localisation, avec leurs limites de longueur. Propriétaire : ui-ux-designer.
-- Module pur (aucune API Roblox). Le narrative-designer peut reformuler ces textes en respectant les limites
-- (caractères, espaces comprises, après remplacement des montants) indiquées en commentaire et dans docs/ui/HUD.md.

local Strings = {}

-- Panneau du solde.
Strings.Loading = "Chargement…" -- max 14 caractères (ligne du solde)
Strings.LoadingDetail = "Ta station se prépare" -- max 28 caractères (ligne du revenu)
Strings.IncomeSuffix = "/min" -- accolé au montant : « +1 075 €/min »

-- Toasts (titre max 24 caractères, détail max 48 caractères).
Strings.PurchasedTitle = "{cost}" -- montant débité, ex. « -150 € »
Strings.PurchasedDetail = "{element} : niveau {level}" -- « Guichet des forfaits : niveau 1 »
Strings.PurchasedFallback = "Amélioration achetée" -- si l'élément est inconnu du client
Strings.InsufficientTitle = "Il manque {missing}" -- « Il manque 200 € »
Strings.InsufficientEta = "Disponible dans ≈ {duration}" -- « Disponible dans ≈ 1 min 26 s »
Strings.InsufficientNoEta = "Coût : {cost}"

-- Carte de bienvenue (titre max 24, corps max 90, note max 40, bouton max 12 caractères).
Strings.WelcomeTitle = "Bon retour !"
Strings.WelcomeBody = "Pendant ton absence, ta station a gagné {amount}."
Strings.WelcomeNote = "Absence prise en compte : {duration}"
Strings.WelcomeButton = "Continuer"

-- Remplace les champs {nom} d'un modèle. Un champ absent est laissé tel quel (visible en test, jamais d'erreur).
function Strings.Fill(template: string, values: { [string]: string }): string
	return (template:gsub("{(%w+)}", function(key: string): string?
		return values[key]
	end))
end

-- Durée lisible : 45 -> « 45 s », 86 -> « 1 min 26 s », 7200 -> « 2 h », 7500 -> « 2 h 05 min ».
-- Au-delà d'une heure, les secondes sont omises (précision inutile pour une estimation).
function Strings.Duration(seconds: number): string
	if seconds ~= seconds or seconds == math.huge or seconds < 0 then
		return "?"
	end
	local total = math.ceil(seconds)
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local secs = total % 60
	if hours > 0 then
		if minutes == 0 then
			return `{hours} h`
		end
		return string.format("%d h %02d min", hours, minutes)
	end
	if minutes > 0 then
		if secs == 0 then
			return `{minutes} min`
		end
		return `{minutes} min {secs} s`
	end
	return `{secs} s`
end

return table.freeze(Strings)
