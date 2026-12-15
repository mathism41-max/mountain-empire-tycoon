--!strict
-- Format : mise en forme des montants affichés (« 7 000 € » ; format court « 1,23 M € » de la courbe B). Propriétaire : lead-luau-developer.
-- Module PUR (aucune API Roblox). SEUL formateur d'argent du jeu : les autres modules l'appellent (HUD, plaques, bulles,
-- boutique, coffres, classements, gains flottants…) ; ne jamais relire un texte formaté comme un nombre.
--
-- DEC-126 (2026-12-10) : l'argent est stocké en ENTIERS (champs « ...Cents ») ; Config/MoneyDisplay.UnitsPerEuro dit
-- combien d'unités font 1 € à l'écran. Aujourd'hui 1 : 7 000 stockés = « 7 000 € », plus jamais de centimes ni de
-- « ,00 ». Retour en arrière (100) : l'écriture « euros,centimes » d'avant revient sans toucher à ce module.
--
-- API :
--   Format.UnitsPerEuro                -- réglage lu dans Config/MoneyDisplay (1)
--   Format.Decimals                    -- chiffres après la virgule à l'écran (0 ; 2 avec 100 unités par euro)
--   Format.Group(n): string            -- entier groupé par 3 avec une espace : 12450 -> « 12 450 » (sans €)
--   Format.MoneyExact(units): string   -- montant EXACT : « 7 000 € », « 1 234 567 € », « -300 € » (jamais abrégé)
--   Format.MoneyShort(units): string   -- court (15/12) : une décimale au plus : « 650 € », « 2,5 K € », « 125 K € »,
--                                         « 1,4 M € », « 3,2 Md € », puis Bn, Bd
--   Format.MoneyShortEn(units): string -- même règle en anglais (K, M, B, T, Qa) : « €12.4K », « €1.2B »
--   Format.Money / MoneyCompact / MoneyPrecise(units): string -- = MoneyShort (15/12 : tout montant affiché est abrégé)
--   Format.Steps(count, total): string -- pastilles d'une ligne d'amélioration (DEC-064)

local MoneyDisplay = require(script.Parent.Parent.Config.MoneyDisplay)

local Format = {}

local UNITS_PER_EURO = MoneyDisplay.UnitsPerEuro
local DECIMALS = MoneyDisplay.Decimals
-- Au-delà de 2^53, un double n'est plus un entier exact (et « %d » refuserait un nombre trop grand) : borne d'affichage.
local MAX_SAFE = 2 ^ 53

Format.UnitsPerEuro = UNITS_PER_EURO
Format.Decimals = DECIMALS -- 0 avec DEC-126 (2 si UnitsPerEuro revient à 100)

-- Groupe les chiffres par 3 avec une espace : "12450" -> "12 450".
local function groupThousands(digits: string): string
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	if formatted:sub(1, 1) == " " then
		formatted = formatted:sub(2)
	end
	return formatted
end

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- (signe, valeur absolue entière bornée à 2^53) ; arrondi VERS LE BAS (jamais plus que ce que le joueur possède).
local function split(units: number): (string, number)
	local value = math.floor(units)
	local sign = if value < 0 then "-" else ""
	return sign, math.min(math.abs(value), MAX_SAFE)
end

-- Entier >= 0 groupé : 0 -> « 0 », 1234567 -> « 1 234 567 ». Négatif : « -1 234 ». Non fini : « ? ».
function Format.Group(value: number): string
	if typeof(value) ~= "number" or not isFinite(value) then
		return "?"
	end
	local sign, absolute = split(value)
	return sign .. groupThousands(string.format("%d", absolute))
end

-- Montant exact (sans le signe). `dropZero` : pas de « ,00 » quand la partie décimale est nulle.
local function exact(absolute: number, dropZero: boolean): string
	local euros = absolute // UNITS_PER_EURO
	local text = groupThousands(string.format("%d", euros))
	if DECIMALS > 0 then
		local rest = absolute % UNITS_PER_EURO
		if not (dropZero and rest == 0) then
			text ..= "," .. string.format("%0" .. DECIMALS .. "d", rest)
		end
	end
	return text .. " €"
end

-- Montant EXACT en unités stockées. UnitsPerEuro = 1 (DEC-126) : 7000 -> « 7 000 € », 0 -> « 0 € », -300 -> « -300 € »,
-- 2^53 - 1 -> « 9 007 199 254 740 991 € ». Une valeur non entière est arrondie vers le bas ; NaN/infini -> « ? € ».
-- (UnitsPerEuro = 100, avant DEC-126 : 14800 -> « 148,00 € ».)
function Format.MoneyExact(units: number): string
	if typeof(units) ~= "number" or not isFinite(units) then
		return "? €"
	end
	local sign, absolute = split(units)
	return sign .. exact(absolute, false)
end

-- Demande du créateur (15/12) : TOUS les montants affichés sont abrégés (« 2,5 K € », « 1,4 M € ») ; Money passe par
-- MoneyShort (défini plus bas). Le montant exact reste disponible : MoneyExact.
local shortK: (units: number, english: boolean) -> string

function Format.Money(units: number): string
	return shortK(units, false)
end

-- Comme Money, sans « ,00 » pour un montant rond (plaques au sol, guichets). Avec UnitsPerEuro = 1 : identique à Money.
function Format.MoneyCompact(units: number): string
	return shortK(units, false)
end

-- Division entière exacte : `a // b` passe par un flottant, qui peut arrondir VERS LE HAUT près d'un entier (ex. 9 006 999…
-- / 10^12) ; on corrige pour rester vers le bas. Produits < 2^53 : exacts.
local function idiv(a: number, b: number): number
	local q = a // b
	if q * b > a then
		q -= 1
	end
	return q
end

-- DEC-144 point 2 (NOUVEAU_DEBUT_ECONOMIE §11.5 ; référence `money_short_k` de tools/validation/economy_curve_b_sim.py,
-- contrôle 11b) : K dès 1 000 €, puis M, Md (milliard), Bn (billion = 10^12), Bd (billiard = 10^15). TOUJOURS 3 chiffres
-- (zéros gardés : « 1,00 K € », « 4,20 Bn € »), arrondi VERS LE BAS (jamais plus que ce que le joueur a), jamais « e+ ».
-- Sous 1 000 € : « 650 € ». Anglais : K, M, B, T, Qa, « €12.4K ». Calcul ENTIER (aucun flottant au-delà de 2^53).
-- Remplace l'ancien court (sans K, zéros finaux retirés) ; MoneyPrecise garde l'ancienne règle (4 chiffres dès 1 M €).
local SHORT_K_FR: { { euros: number, suffix: string } } = {
	{ euros = 1e15, suffix = "Bd" },
	{ euros = 1e12, suffix = "Bn" },
	{ euros = 1e9, suffix = "Md" },
	{ euros = 1e6, suffix = "M" },
	{ euros = 1e3, suffix = "K" },
}
local SHORT_K_EN: { { euros: number, suffix: string } } = {
	{ euros = 1e15, suffix = "Qa" },
	{ euros = 1e12, suffix = "T" },
	{ euros = 1e9, suffix = "B" },
	{ euros = 1e6, suffix = "M" },
	{ euros = 1e3, suffix = "K" },
}

shortK = function(units: number, english: boolean): string
	if typeof(units) ~= "number" or not isFinite(units) then
		return if english then "€?" else "? €"
	end
	local sign, absolute = split(units)
	local euros = idiv(absolute, UNITS_PER_EURO)
	for _, entry in if english then SHORT_K_EN else SHORT_K_FR do
		if euros >= entry.euros then
			local whole = idiv(euros, entry.euros)
			-- Demande du créateur (15/12) : UNE décimale au plus, et seulement sous 100 (« 2,5 K », « 12,4 K »,
			-- « 125 K ») ; décimale nulle retirée (« 2 K », jamais « 2,0 K »).
			local decimals = if whole < 100 then 1 else 0
			local step = entry.euros // (10 ^ decimals) -- entier exact (entry.euros >= 1 000)
			local v = idiv(euros, step) -- unités du suffixe × 10^decimals, vers le bas
			local text = string.format("%d", v // (10 ^ decimals))
			if decimals > 0 and v % (10 ^ decimals) ~= 0 then
				text ..= (if english then "." else ",") .. string.format("%0" .. decimals .. "d", v % (10 ^ decimals))
			end
			return if english then `{sign}€{text}{entry.suffix}` else `{sign}{text} {entry.suffix} €`
		end
	end
	if english then
		return `{sign}€{string.format("%d", euros)}`
	end
	if DECIMALS > 0 then
		return sign .. exact(absolute, false)
	end
	return `{sign}{string.format("%d", euros)} €`
end

function Format.MoneyShort(units: number): string
	return shortK(units, false)
end

function Format.MoneyShortEn(units: number): string
	return shortK(units, true)
end

function Format.MoneyPrecise(units: number): string
	return shortK(units, false) -- 15/12 : même règle partout (l'ancienne écriture à 4 chiffres n'est plus affichée)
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
