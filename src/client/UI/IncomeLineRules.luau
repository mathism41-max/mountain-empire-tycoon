--!strict
-- IncomeLineRules : règles PURES de la ligne des gains sous l'argent (DEC-162, test PS5 des cousins ; affichée PAR SECONDE depuis DEC-163, 2026-12-12) : texte « +2,4 €/s », quand fêter une hausse (défilement, rebond, « +Y €/s » qui flotte, éclat vert), regard en « réduire les mouvements », gain « +X €/s » des plaques avant l'achat, badge « ×2 » du coup de pouce de l'ouverture. Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14. Appliqué par UI/IncomeLine et UI/PadGuide. Testé par tests/unit/IncomeLine.spec.luau.
-- Aucun service Roblox, aucune Instance (Format et Strings seulement).
--
-- Valeur lue : attribut serveur IncomePerMinute (ClientContract.PlayerAttributes ; VisitorRules.IncomePerMinute = somme
-- des recettes clients des 60 dernières secondes simulées, en unités d'argent stockées). Le client ne fait que la
-- DIVISER par 60 pour l'affichage (DEC-163) : l'état (sommet, seuil, « +Y ») reste en unités par minute.
--
-- Arrondi lisible (DEC-163) : sous 10 €/s, 1 décimale (« 2,4 €/s » ; « ,0 » retiré : « 2 €/s ») et jamais « 0 » pour un
-- gain réel (0,04 €/s s'écrit « 0,1 €/s ») ; à partir de 10 €/s, euros entiers arrondis au plus proche, format court
-- Format.MoneyShort au-delà (« 850 €/s », « 12,4 K €/s »). Les unités stockées valent des euros (Format.UnitsPerEuro).
--
-- Pourquoi un « sommet » : la valeur est une fenêtre glissante de 60 s. Elle monte à chaque client qui paie et redescend
-- quand un vieux paiement sort de la fenêtre : sans garde-fou, l'effet partirait toutes les secondes. Règles :
-- - On ne fête que le dépassement du dernier sommet fêté (`peak`) d'au moins Threshold(peak) = max(0,1 €/s, 5 % du sommet),
--   au plus une fois toutes les CooldownSeconds. Une petite hausse sous le seuil s'affiche sans effet ; elle s'ajoute
--   aux suivantes (le « +Y » montre toute la hausse depuis le dernier sommet).
-- - Une baisse s'affiche sans effet. Restée sous le sommet pendant RelaxSeconds, la valeur devient le nouveau sommet
--   (après une vraie baisse, la remontée se fête de nouveau).
-- - Première valeur lue (chargement du profil) : affichée telle quelle, sans effet. Au tout début elle vaut 0 : le
--   premier client qui paie fait partir le compteur de zéro, avec l'effet.
--
-- API :
--   IncomeLineRules.Clean(value): number              -- entier >= 0 (NaN, négatif, absent -> 0)
--   IncomeLineRules.Text(value): string               -- unités/min -> « 0 €/s », « +0,5 €/s », « +14 €/s », « +12,4 K €/s »
--   IncomeLineRules.GainText(gain): string            -- unités/min -> « +0,7 €/s » ("" si rien)
--   IncomeLineRules.PerMinuteAmount(units): string    -- unités/min -> « 0,7 € » (par seconde, sans « /s » ; "" si rien)
--   IncomeLineRules.RateAmount(eurosPerSecond): string -- « 0 € », « 2,4 € », « 14 € », « 1,25 K € » (arrondi ci-dessus)
--   IncomeLineRules.PadGain(table, padId): number     -- unités/s d'une plaque (EconomyNewStart.PadIncomePerSecond) ; 0 si absent
--   IncomeLineRules.PadGainText(unitsPerSecond): string -- « +0,5 €/s » ("" si 0 ou invalide : la plaque montre son prix seul)
--   IncomeLineRules.BoostText(factor): string         -- « ×2 », « ×1,8 » ; "" si pas de coup de pouce (<= 1, invalide)
--   IncomeLineRules.PartyText(endsAt, now, factor): string -- « Fête ×2 · 4:32 » pendant une Fête ; "" sinon
--   IncomeLineRules.Threshold(peak): number           -- hausse minimale à fêter
--   IncomeLineRules.New(): State                      -- état vide (rien encore lu)
--   IncomeLineRules.Step(state, value, now): (State, Change) -- nouvel état + ce qu'il faut afficher
--   IncomeLineRules.Look(calm): Look                  -- regard de l'effet (normal ou « réduire les mouvements »)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Format"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local T = Strings.Carnet.Income

local IncomeLineRules = {}

-- Hausse minimale fêtée, en euros PAR MINUTE : 6 €/min = 0,1 €/s, le plus petit pas visible à l'écran (DEC-163).
IncomeLineRules.MinGainEuros = 6
IncomeLineRules.MinShare = 0.05 -- ... ou 5 % du sommet, si c'est plus
IncomeLineRules.CooldownSeconds = 2.5 -- au plus un effet toutes les 2,5 s (les hausses entre deux s'additionnent)
IncomeLineRules.RelaxSeconds = 20 -- sous le sommet pendant 20 s : la valeur devient le nouveau sommet
local MAX_SAFE = 2 ^ 53 - 1

-- `shown` : dernière valeur affichée (nil : rien lu) ; `peak` : dernier sommet fêté ; `riseAt` : heure du dernier effet ;
-- `lowSince` : depuis quand la valeur est sous le sommet.
export type State = { shown: number?, peak: number, riseAt: number?, lowSince: number? }

-- First : 1re valeur (sans effet) ; Rise : hausse fêtée ; Quiet : changement sans effet ; Same : rien ne change.
-- `gain` (Rise seulement) : hausse depuis le sommet précédent (unités par minute ; affiché « +Y €/s »).
export type Change = { kind: "First" | "Rise" | "Quiet" | "Same", from: number, to: number, gain: number }

-- Regard de l'effet : `count` (le chiffre défile), `bounce` (échelle max du rebond, 1 = aucun), `float` (« +Y » qui
-- monte et s'efface), `glow` (éclat vert derrière la ligne), `tintSeconds` (retour de la teinte verte à la normale).
export type Look = {
	count: boolean,
	bounce: number,
	bounceSeconds: number,
	float: boolean,
	floatSeconds: number,
	floatRise: number,
	glow: boolean,
	glowSeconds: number,
	tintSeconds: number,
}

function IncomeLineRules.Clean(value: any): number
	if typeof(value) ~= "number" or value ~= value or value <= 0 then
		return 0
	end
	if value >= MAX_SAFE then
		return MAX_SAFE
	end
	return math.floor(value)
end

local function unitsPerEuro(): number
	return if typeof(Format.UnitsPerEuro) == "number" and Format.UnitsPerEuro > 0 then Format.UnitsPerEuro else 1
end

-- Montant affiché d'un débit en euros par seconde (sans « /s ») ; arrondi lisible de DEC-163 (voir l'en-tête).
function IncomeLineRules.RateAmount(eurosPerSecond: any): string
	local e = eurosPerSecond
	if typeof(e) ~= "number" or e ~= e or e <= 0 then
		return "0 €"
	end
	if e >= MAX_SAFE then
		return Format.MoneyShort(MAX_SAFE)
	end
	local tenths = math.floor(e * 10 + 0.5)
	if tenths < 100 then
		tenths = math.max(1, tenths) -- un vrai gain ne s'écrit jamais « 0 »
		local whole, rest = tenths // 10, tenths % 10
		local digits = if rest == 0 then string.format("%d", whole) else string.format("%d,%d", whole, rest)
		return digits .. " €"
	end
	local euros = math.floor(e + 0.5)
	return Format.MoneyShort(euros * unitsPerEuro())
end

-- Unités stockées par minute -> euros par seconde.
local function perSecond(unitsPerMinute: number): number
	return unitsPerMinute / 60 / unitsPerEuro()
end

function IncomeLineRules.Text(value: any): string
	local amount = IncomeLineRules.Clean(value)
	if amount <= 0 then
		return Strings.Fill(T.Zero, { amount = IncomeLineRules.RateAmount(0) })
	end
	return Strings.Fill(T.Rate, { amount = IncomeLineRules.RateAmount(perSecond(amount)) })
end

-- Montant PAR SECONDE (sans « /s ») d'une valeur serveur en unités par minute (créateur, 2026-12-12 : une seule unité
-- affichée, €/s) : « 0,7 € », « 15 € », « 12,4 K € » ; "" si rien (nul, négatif, invalide). Utilisé par les autres
-- règles d'affichage (UI/BeautyTierRules, UI/PurchaseJoyRules) pour que tout le jeu arrondisse comme le compteur.
function IncomeLineRules.PerMinuteAmount(unitsPerMinute: any): string
	local amount = IncomeLineRules.Clean(unitsPerMinute)
	if amount <= 0 then
		return ""
	end
	return IncomeLineRules.RateAmount(perSecond(amount))
end

function IncomeLineRules.GainText(gain: any): string
	local amount = IncomeLineRules.Clean(gain)
	if amount <= 0 then
		return ""
	end
	return Strings.Fill(T.Gain, { amount = IncomeLineRules.RateAmount(perSecond(amount)) })
end

-- Gain d'une plaque avant l'achat (DEC-163) : `table` = EconomyNewStart.PadIncomePerSecond (unités stockées par
-- seconde, fractions acceptées), lue telle quelle. Table absente, entrée absente, nulle ou invalide : 0.
function IncomeLineRules.PadGain(source: any, padId: any): number
	if typeof(source) ~= "table" or typeof(padId) ~= "string" then
		return 0
	end
	local ok, value = pcall(function()
		return source[padId] -- table gelée : une clé absente rend nil, jamais d'erreur ; pcall par prudence
	end)
	if not ok or typeof(value) ~= "number" or value ~= value or value <= 0 or value >= MAX_SAFE then
		return 0
	end
	return value
end

function IncomeLineRules.PadGainText(unitsPerSecond: any): string
	local units = unitsPerSecond
	if typeof(units) ~= "number" or units ~= units or units <= 0 then
		return ""
	end
	return Strings.Fill(T.PadGain, { amount = IncomeLineRules.RateAmount(units / unitsPerEuro()) })
end

-- Badge du coup de pouce de l'ouverture (DEC-162, WelcomeBoost) collé au compteur : 1 décimale, « ,0 » retiré.
-- Rien sous ×1,05 (arrondi à « ×1 » : pas de badge trompeur) ni au-delà de ×10 (valeur abîmée).
-- Test PS5 du 14/12 : badge de la Fête (attribut PartyEndsAt, heure serveur) : « Fête ×2 · 4:32 », "" si aucune Fête
-- (fin absente, invalide ou passée) ou facteur invalide. Le temps restant est arrondi à la seconde supérieure.
function IncomeLineRules.PartyText(endsAt: any, now: number, factor: any): string
	if typeof(endsAt) ~= "number" or endsAt ~= endsAt or typeof(now) ~= "number" or now ~= now or endsAt <= now then
		return ""
	end
	local boost = IncomeLineRules.BoostText(factor)
	if boost == "" then
		return ""
	end
	local left = math.min(math.ceil(endsAt - now), 99 * 60 + 59)
	local time = string.format("%d:%02d", left // 60, left % 60)
	local text = string.gsub(boost, "^×", "")
	return Strings.Fill(T.Party, { factor = text, time = time })
end

function IncomeLineRules.BoostText(factor: any): string
	if typeof(factor) ~= "number" or factor ~= factor or factor > 10 then
		return ""
	end
	local tenths = math.floor(factor * 10 + 0.5)
	if tenths <= 10 then
		return ""
	end
	local whole, rest = tenths // 10, tenths % 10
	local text = if rest == 0 then string.format("%d", whole) else string.format("%d,%d", whole, rest)
	return Strings.Fill(T.Boost, { factor = text })
end

function IncomeLineRules.Threshold(peak: any): number
	local base = IncomeLineRules.Clean(peak)
	local units = if typeof(Format.UnitsPerEuro) == "number" and Format.UnitsPerEuro > 0 then Format.UnitsPerEuro else 1
	return math.max(IncomeLineRules.MinGainEuros * units, math.ceil(base * IncomeLineRules.MinShare))
end

function IncomeLineRules.New(): State
	return { shown = nil, peak = 0, riseAt = nil, lowSince = nil }
end

function IncomeLineRules.Step(state: State, value: any, now: number): (State, Change)
	local v = IncomeLineRules.Clean(value)
	local clock = if typeof(now) == "number" and now == now then now else 0
	local shown = state.shown
	if shown == nil then
		return { shown = v, peak = v, riseAt = nil, lowSince = nil }, { kind = "First", from = v, to = v, gain = 0 }
	end
	local nextState: State = { shown = v, peak = state.peak, riseAt = state.riseAt, lowSince = state.lowSince }
	if v > state.peak then
		nextState.lowSince = nil
		local gain = v - state.peak
		local rested = state.riseAt == nil or clock - (state.riseAt :: number) >= IncomeLineRules.CooldownSeconds
		if gain >= IncomeLineRules.Threshold(state.peak) and rested then
			nextState.peak = v
			nextState.riseAt = clock
			return nextState, { kind = "Rise", from = shown, to = v, gain = gain }
		end
	elseif v < state.peak then
		local since = state.lowSince or clock
		nextState.lowSince = since
		if clock - since >= IncomeLineRules.RelaxSeconds then
			nextState.peak = v
			nextState.lowSince = nil
		end
	else
		nextState.lowSince = nil
	end
	local kind: "Quiet" | "Same" = if v == shown then "Same" else "Quiet"
	return nextState, { kind = kind, from = shown, to = v, gain = 0 }
end

-- Normal : défilement, rebond « Back Out » de 12 % (gain = registre « Playful » de motion-design), « +Y » qui monte de
-- 10 px et s'efface en 1,2 s, éclat vert de 0,6 s. Calme (« Réduire les mouvements » de Roblox ou Confort du joueur) :
-- rien ne bouge ni ne grandit : la valeur s'affiche tout de suite et seule la teinte verte s'éteint en fondu.
function IncomeLineRules.Look(calm: boolean): Look
	if calm then
		return {
			count = false,
			bounce = 1,
			bounceSeconds = 0,
			float = false,
			floatSeconds = 0,
			floatRise = 0,
			glow = false,
			glowSeconds = 0,
			tintSeconds = 0.8,
		}
	end
	return {
		count = true,
		bounce = 1.12,
		bounceSeconds = 0.3,
		float = true,
		floatSeconds = 1.2,
		floatRise = 10,
		glow = true,
		glowSeconds = 0.6,
		tintSeconds = 0.8,
	}
end

return IncomeLineRules
