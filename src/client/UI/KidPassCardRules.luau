--!strict
-- KidPassCardRules : règles PURES de la carte du forfait de l'enfant (UI/KidPassView) : textes (prénom, station, date), aide de fermeture selon l'appareil, touches de retour, valeurs du mouvement. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par tests/unit/KidPassCard.spec. Spécification : docs/ui/FORFAIT_ENFANT.md.
-- Règles :
-- - Affichage seulement : les données viennent de Controllers/KidPassController (contrat Types/KidPass) ; une donnée
--   absente ou absurde donne un texte de repli, jamais une erreur ni « nil ».
-- - Pas de marque ni de nom de station réelle (DEC-050) : la station est TOUJOURS « La station de {DisplayName} ».
-- - Date en français : « 1er décembre 2026 », « 10 décembre 2026 » ; date impossible : texte vide (la ligne se cache).

local KidPassCardRules = {}

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

-- Carte tenue à la main, un peu de travers (degrés, sens des aiguilles d'une montre négatif = penchée à gauche).
KidPassCardRules.Tilt = -4
-- Entrée (skill motion-design, matière papier : dépassement léger) : la carte monte de `Rise` px de référence en
-- tournant depuis `TiltFrom` ; échelle 0,92 -> 1. Sortie 45 % plus courte, accélérée, vers le bas.
KidPassCardRules.EnterSeconds = 0.3
KidPassCardRules.ExitSeconds = 0.14
KidPassCardRules.Rise = 40
KidPassCardRules.Drop = 24
KidPassCardRules.TiltFrom = -12
KidPassCardRules.ScaleFrom = 0.92
-- Seul élément ambiant : la main de l'enfant n'est pas parfaitement immobile (±0,8°, Sine aller-retour).
KidPassCardRules.SwayDegrees = 0.8
KidPassCardRules.SwaySeconds = 1.7
-- « Réduire les mouvements » : simple fondu du voile, rien ne bouge.
KidPassCardRules.FadeSeconds = 0.15
KidPassCardRules.VeilTransparency = 0.6 -- l'enfant reste visible derrière
KidPassCardRules.NameMax = 14 -- caractères (prénoms de Config/KidPass.Names : 3 à 8)

local function count(text: string): number
	local ok, n = pcall(utf8.len, text)
	return if ok and typeof(n) == "number" then n else #text
end

-- Coupe `text` à `max` caractères UTF-8 (jamais au milieu d'un caractère accentué).
local function cut(text: string, max: number): string
	if count(text) <= max then
		return text
	end
	local ok, stop = pcall(utf8.offset, text, max + 1)
	if ok and typeof(stop) == "number" then
		return string.sub(text, 1, stop - 1)
	end
	return string.sub(text, 1, max)
end

local function trim(value: any): string
	if typeof(value) ~= "string" then
		return ""
	end
	local trimmed = string.match(value, "^%s*(.-)%s*$")
	return trimmed or ""
end

-- Prénom écrit sur la carte : nettoyé, borné à NameMax ; vide ou absurde : `fallback`.
function KidPassCardRules.KidName(raw: any, fallback: string): string
	local name = trim(raw)
	if name == "" then
		return fallback
	end
	return cut(name, KidPassCardRules.NameMax)
end

local VOWELS = table.freeze({
	a = true,
	e = true,
	i = true,
	o = true,
	u = true,
	y = true,
	["à"] = true,
	["â"] = true,
	["é"] = true,
	["è"] = true,
	["ê"] = true,
	["î"] = true,
	["ï"] = true,
	["ô"] = true,
	["û"] = true,
	["ü"] = true,
})
local UPPER_ACCENTS = table.freeze({
	["À"] = "à",
	["Â"] = "â",
	["É"] = "é",
	["È"] = "è",
	["Ê"] = "ê",
	["Î"] = "î",
	["Ï"] = "ï",
	["Ô"] = "ô",
	["Û"] = "û",
	["Ü"] = "ü",
})

-- Vrai si le nom commence par une voyelle (élision : « d'Alex », « d'Émilie ») ; « h » laissé tel quel.
function KidPassCardRules.StartsWithVowel(name: string): boolean
	local ok, first = pcall(function(): string?
		for _, code in utf8.codes(name) do
			return utf8.char(code)
		end
		return nil
	end)
	if not ok or first == nil then
		return false
	end
	local letter = UPPER_ACCENTS[first] or string.lower(first)
	return VOWELS[letter] == true
end

-- « La station de {name} » (DisplayName du joueur), élidé devant une voyelle (« La station d'Alex ») ; sans nom :
-- `noName` (« Ta station »).
function KidPassCardRules.StationText(ownerName: any, template: string, noName: string): string
	local name = trim(ownerName)
	if name == "" then
		return noName
	end
	if KidPassCardRules.StartsWithVowel(name) then
		template = string.gsub(template, "de {name}", "d'{name}")
	end
	local result = string.gsub(template, "{name}", function(): string
		return name
	end)
	return result
end

local function whole(value: any, low: number, high: number): number?
	if typeof(value) ~= "number" or value ~= value or value % 1 ~= 0 or value < low or value > high then
		return nil
	end
	return value
end

-- « 10 décembre 2026 » ; le 1er du mois : `first` (« 1er »). Date impossible : "".
function KidPassCardRules.DateText(day: any, month: any, year: any, months: { string }, first: string): string
	local d = whole(day, 1, 31)
	local m = whole(month, 1, 12)
	local y = whole(year, 2000, 2999)
	if d == nil or m == nil or y == nil then
		return ""
	end
	local monthName = months[m]
	if typeof(monthName) ~= "string" or monthName == "" then
		return ""
	end
	local dayText = if d == 1 then first else tostring(d)
	return `{dayText} {monthName} {y}`
end

-- Aide de fermeture sous la carte. `texts` : Strings.KidPass.Close (une phrase par appareil).
function KidPassCardRules.CloseHint(device: Device, texts: { [string]: string }): string
	local text = texts[device]
	return if typeof(text) == "string" then text else ""
end

-- Touche qui ferme la carte : Rond (ButtonB) et Échap toujours (Échap ouvre aussi le menu de Roblox, qui ferme la carte
-- de son côté) ; Retour arrière seulement si aucune zone de texte ne l'a prise (`processed`).
function KidPassCardRules.IsBack(keyName: string, processed: boolean): boolean
	if keyName == "ButtonB" or keyName == "Escape" then
		return true
	end
	return keyName == "Backspace" and not processed
end

-- Code-barres décoratif : largeurs (px de référence) de `bars` barres, toujours le même dessin pour un même prénom
-- (le forfait d'un enfant ne change pas pendant qu'on le regarde). Somme bornée par `width`.
function KidPassCardRules.Barcode(seedText: string, bars: number, width: number): { number }
	local seed = 7
	for index = 1, #seedText do
		seed = (seed * 31 + string.byte(seedText, index)) % 2147483647
	end
	local widths: { number } = {}
	local total = 0
	for _ = 1, bars do
		seed = (seed * 16807) % 2147483647 -- Park-Miller : produits < 2^53, exacts en double précision
		if seed == 0 then
			seed = 7
		end
		local w = 2 + seed % 3 -- 2, 3 ou 4 px (barre) ; l'espace suit la même largeur
		if total + 2 * w > width then
			break
		end
		table.insert(widths, w)
		total += 2 * w
	end
	return widths
end

return table.freeze(KidPassCardRules)
