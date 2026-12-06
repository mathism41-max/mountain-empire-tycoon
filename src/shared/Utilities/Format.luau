--!strict
-- Format : mise en forme des montants affichés (euros « 12 450 € »). Propriétaire : lead-luau-developer.
-- Module PUR (aucune API Roblox). Utilisé par les textes d'invite serveur et réutilisable par le HUD.

local Format = {}

-- Entier avec espace comme séparateur de milliers et symbole après : 12450 -> "12 450 €", -150 -> "-150 €".
-- Les valeurs non entières sont arrondies à l'entier inférieur (les soldes sont toujours entiers).
function Format.Euros(amount: number): string
	if amount ~= amount or amount == math.huge or amount == -math.huge then
		return "? €"
	end
	local value = math.floor(amount)
	local negative = value < 0
	local digits = tostring(math.abs(value))
	-- Insère une espace toutes les 3 positions en partant de la droite.
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	if formatted:sub(1, 1) == " " then
		formatted = formatted:sub(2)
	end
	return `{if negative then "-" else ""}{formatted} €`
end

return table.freeze(Format)
