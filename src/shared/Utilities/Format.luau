--!strict
-- Format : mise en forme des montants affichés (centimes -> « 12 450,50 € » ; format court « 1,23 M € » de la courbe B). Propriétaire : lead-luau-developer.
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

-- Courbe B (DEC-093, ARGENT_QUI_ACCELERE §6 ; référence exécutable `money_short` de tools/validation/economy_accel_sim.py,
-- contrôle 11 de economy_curve_b_sim.py) : montant COURT, arrondi VERS LE BAS (on n'affiche jamais plus que ce que le
-- joueur possède), jamais « e+ », au plus 9 caractères avant « € » :
--   moins de 1 000 €          -> euros et centimes            « 6,50 € », « 999,99 € »
--   1 000 € à moins de 1 M€    -> euros entiers groupés        « 12 450 € », « 999 999 € »
--   1 M€ et plus               -> 3 chiffres significatifs + M (million), Md (milliard), Bn (billion = 10^12 €) :
--                                 « 1,23 M € », « 12,5 Md € », « 987 M € », « 89,9 Bn € »
-- La spec écrit « k » dans la liste du Lead (§24.5) mais le format validé (§6, contrôle 11 : 99 999 999 centimes ->
-- « 999 999 € ») n'en a pas : c'est lui qui est suivi. Calcul ENTIER (aucun flottant au-delà de 2^53).
local SHORT_SUFFIXES: { { euros: number, suffix: string } } = {
	{ euros = 1e12, suffix = "Bn" },
	{ euros = 1e9, suffix = "Md" },
	{ euros = 1e6, suffix = "M" },
}

function Format.MoneyShort(cents: number): string
	if cents ~= cents or cents == math.huge or cents == -math.huge then
		return "? €"
	end
	local value = math.floor(cents)
	local sign = if value < 0 then "-" else ""
	local absolute = math.abs(value)
	if absolute < 100_000 then
		return Format.Money(value)
	end
	local euros = absolute // 100
	if euros < 1_000_000 then
		return `{sign}{groupThousands(string.format("%d", euros))} €`
	end
	for _, entry in SHORT_SUFFIXES do
		if euros >= entry.euros then
			local whole = euros // entry.euros
			local decimals = if whole < 10 then 2 elseif whole < 100 then 1 else 0
			local scale = 10 ^ decimals
			local scaled = euros // (entry.euros // scale)
			local integer = scaled // scale
			local text = if decimals > 0
				then `{string.format("%d", integer)},{string.format("%0" .. decimals .. "d", scaled % scale)}`
				else groupThousands(string.format("%d", integer))
			return `{sign}{text} {entry.suffix} €`
		end
	end
	return Format.Money(value)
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
