--!strict
-- IncomeLineRules : règles PURES de la ligne des gains par minute sous l'argent (DEC-162, test PS5 des cousins, 2026-12-12) : texte « +12 €/min », quand fêter une hausse (défilement, rebond, « +Y €/min » qui flotte, éclat vert), regard en « réduire les mouvements ». Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14. Appliqué par UI/IncomeLine. Testé par tests/unit/IncomeLine.spec.luau.
-- Aucun service Roblox, aucune Instance (Format et Strings seulement).
--
-- Valeur lue : attribut serveur IncomePerMinute (ClientContract.PlayerAttributes ; VisitorRules.IncomePerMinute = somme
-- des recettes clients des 60 dernières secondes simulées, en unités d'argent stockées). Aucun calcul côté client.
--
-- Pourquoi un « sommet » : la valeur est une fenêtre glissante de 60 s. Elle monte à chaque client qui paie et redescend
-- quand un vieux paiement sort de la fenêtre : sans garde-fou, l'effet partirait toutes les secondes. Règles :
-- - On ne fête que le dépassement du dernier sommet fêté (`peak`) d'au moins Threshold(peak) = max(1 €, 5 % du sommet),
--   au plus une fois toutes les CooldownSeconds. Une petite hausse sous le seuil s'affiche sans effet ; elle s'ajoute
--   aux suivantes (le « +Y » montre toute la hausse depuis le dernier sommet).
-- - Une baisse s'affiche sans effet. Restée sous le sommet pendant RelaxSeconds, la valeur devient le nouveau sommet
--   (après une vraie baisse, la remontée se fête de nouveau).
-- - Première valeur lue (chargement du profil) : affichée telle quelle, sans effet. Au tout début elle vaut 0 : le
--   premier client qui paie fait partir le compteur de zéro, avec l'effet.
--
-- API :
--   IncomeLineRules.Clean(value): number              -- entier >= 0 (NaN, négatif, absent -> 0)
--   IncomeLineRules.Text(value): string               -- « 0 €/min », « +850 €/min », « +12,4 K €/min », « +1,25 M €/min »
--   IncomeLineRules.GainText(gain): string            -- « +40 €/min » ("" si rien)
--   IncomeLineRules.Threshold(peak): number           -- hausse minimale à fêter
--   IncomeLineRules.New(): State                      -- état vide (rien encore lu)
--   IncomeLineRules.Step(state, value, now): (State, Change) -- nouvel état + ce qu'il faut afficher
--   IncomeLineRules.Look(calm): Look                  -- regard de l'effet (normal ou « réduire les mouvements »)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Format"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local T = Strings.Carnet.Income

local IncomeLineRules = {}

IncomeLineRules.MinGainEuros = 1 -- hausse minimale fêtée, en euros affichés (1 € / min)
IncomeLineRules.MinShare = 0.05 -- ... ou 5 % du sommet, si c'est plus
IncomeLineRules.CooldownSeconds = 2.5 -- au plus un effet toutes les 2,5 s (les hausses entre deux s'additionnent)
IncomeLineRules.RelaxSeconds = 20 -- sous le sommet pendant 20 s : la valeur devient le nouveau sommet
local MAX_SAFE = 2 ^ 53 - 1

-- `shown` : dernière valeur affichée (nil : rien lu) ; `peak` : dernier sommet fêté ; `riseAt` : heure du dernier effet ;
-- `lowSince` : depuis quand la valeur est sous le sommet.
export type State = { shown: number?, peak: number, riseAt: number?, lowSince: number? }

-- First : 1re valeur (sans effet) ; Rise : hausse fêtée ; Quiet : changement sans effet ; Same : rien ne change.
-- `gain` (Rise seulement) : hausse depuis le sommet précédent (« +Y €/min »).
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

function IncomeLineRules.Text(value: any): string
	local amount = IncomeLineRules.Clean(value)
	local template = if amount > 0 then T.Rate else T.Zero
	return Strings.Fill(template, { amount = Format.MoneyShort(amount) })
end

function IncomeLineRules.GainText(gain: any): string
	local amount = IncomeLineRules.Clean(gain)
	if amount <= 0 then
		return ""
	end
	return Strings.Fill(T.Gain, { amount = Format.MoneyShort(amount) })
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
