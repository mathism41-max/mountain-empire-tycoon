--!strict
-- Format : mise en forme des montants affichés (centimes -> « 12 450,50 € »). Propriétaire : lead-luau-developer.
-- Module PUR (aucune API Roblox). Utilisé par le HUD et les outils de debug (GDD §8 critère 12 : euros et centimes).

local Format = {}

-- Groupe les chiffres par 3 avec une espace : "12450" -> "12 450".
local function groupThousands(digits: string): string
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	if formatted:sub(1, 1) == " " then
		formatted = formatted:sub(2)
	end
	return formatted
end

-- Montant en CENTIMES entiers -> euros et centimes : 14800 -> "148,00 €", 1245050 -> "12 450,50 €",
-- 5 -> "0,05 €", -300 -> "-3,00 €". Une valeur non entière est arrondie au centime inférieur ; NaN/infini -> "? €".
function Format.Money(cents: number): string
	if cents ~= cents or cents == math.huge or cents == -math.huge then
		return "? €"
	end
	local value = math.floor(cents)
	local negative = value < 0
	local absolute = math.abs(value)
	local euros = absolute // 100
	local rest = absolute % 100
	return `{if negative then "-" else ""}{groupThousands(string.format("%d", euros))},{string.format("%02d", rest)} €`
end

-- DEC-064 : pastilles d'une ligne d'amélioration. Jusqu'à MAX_DOTS pastilles : « ●●○○○ » ; au-delà (lignes de 11 à
-- 30 pastilles), compteur lisible « ● 12 / 20 » (la place des panneaux ne tient pas 30 points). Valeurs bornées.
local MAX_DOTS = 10
Format.MaxStepDots = MAX_DOTS

function Format.Steps(count: number, total: number): string
	local t = if total == total then math.max(0, math.floor(total)) else 0
	local c = if count == count then math.clamp(math.floor(count), 0, t) else 0
	if t <= MAX_DOTS then
		return string.rep("●", c) .. string.rep("○", t - c)
	end
	return `{if c >= t then "●" else "○"} {c} / {t}`
end

return table.freeze(Format)
