--!strict
-- GainFxRules : règles PURES des pièces qui volent vers l'argent à chaque gain (règle n° 9 de l'audit des débuts de 20 jeux, validée par le créateur le 2026-12-12). Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §15. Module avec état : UI/GainFx. Testé par tests/unit/GainFx.spec.luau.
-- Aucun service, aucune Instance (Vector2 est un type de valeur).
--
-- API :
--   GainFxRules.Classify(fresh, incomePerSecond, unitsPerEuro?): "None" | "Small" | "Big"
--   GainFxRules.BurstCount(amount, unitsPerEuro?): number           -- 3 à 6 pièces selon le montant
--   GainFxRules.Take(wanted, active, max?): number                  -- pièces accordées sous le plafond
--   GainFxRules.TrickleAllowed(active, max?): boolean               -- petite pièce automatique : place libre
--   GainFxRules.TrickleWait(now, lastAt, interval?): number         -- secondes avant la prochaine petite pièce
--   GainFxRules.Mode(hudVisible, calm): "Full" | "Calm" | "Off"
--   GainFxRules.BurstPlan(count, seed): { Coin }                     -- départ décalé, arc, durée, taille de chaque pièce
--
-- Règles :
-- - Gros gain (encaisser, prime, cadeau, bilan) : une volée de 3 à 6 pièces, le son de caisse, le solde qui rebondit.
-- - Petits gains automatiques fréquents (part automatique du client à son arrivée DEC-163, Léa, café, buvette) :
--   REGROUPÉS, au plus une petite pièce toutes les TrickleSeconds (1,75 s), sans son ni message.
-- - Gain sans source connue (aucun Explain) : « Big » s'il vaut au moins BigSeconds de revenu ET BigMinEuros, sinon
--   « Small ». Filet de sécurité : primes, quêtes, pourboires, médailles… ont leur volée sans être branchés un à un.
-- - Plafond : MaxCoins pièces à l'écran (réserve fixe d'UI/GainFx, aucune Instance créée par gain). La petite pièce
--   laisse toujours la place d'une volée minimale (TrickleReserve).
-- - « Réduire les mouvements » (UI/Motion.IsCalm) : « Calm » = aucune pièce, seulement la teinte et le chiffre au solde.
-- - HUD caché (cinématique, fenêtre plein écran) : « Off » = rien (le bilan de fin de scène s'en charge).

export type Kind = "None" | "Small" | "Big"
export type Mode = "Full" | "Calm" | "Off"
export type Coin = {
	delay: number, -- secondes avant le départ (cascade < 0,35 s au total)
	offset: Vector2, -- décalage du point de départ (pixels de référence)
	arc: number, -- hauteur de l'arc (pixels)
	duration: number, -- secondes de vol
	size: number, -- côté de la pièce (pixels de référence)
}

local GainFxRules = {}

GainFxRules.MaxCoins = 12 -- pièces visibles en même temps, au plus
GainFxRules.MinBurst = 3
GainFxRules.MaxBurst = 6
GainFxRules.TrickleReserve = 3 -- la petite pièce laisse la place d'une volée minimale
GainFxRules.TrickleSeconds = 1.75 -- au plus une petite pièce automatique toutes les 1,75 s
GainFxRules.SettleSeconds = 0.5 -- le solde arrive souvent AVANT l'événement qui l'explique (Explain)
GainFxRules.BigSeconds = 20 -- gain inconnu « gros » : au moins 20 s de revenu…
GainFxRules.BigMinEuros = 100 -- … et au moins 100 € affichés
GainFxRules.StaggerSeconds = 0.06 -- écart entre deux pièces d'une volée (6 pièces : 0,3 s)

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function units(unitsPerEuro: number?): number
	return if finite(unitsPerEuro) and (unitsPerEuro :: number) > 0 then unitsPerEuro :: number else 1
end

-- Gain non expliqué d'une fenêtre (unités stockées) -> genre d'effet. `incomePerSecond` : revenu actuel (unités/s).
function GainFxRules.Classify(fresh: number, incomePerSecond: number, unitsPerEuro: number?): Kind
	if not finite(fresh) or fresh < 1 then
		return "None"
	end
	local rate = if finite(incomePerSecond) and incomePerSecond > 0 then incomePerSecond else 0
	local threshold = math.max(GainFxRules.BigMinEuros * units(unitsPerEuro), GainFxRules.BigSeconds * rate)
	return if fresh >= threshold then "Big" else "Small"
end

-- Pièces d'une volée : 3 sous 1 000 €, 4 sous 10 000 €, 5 sous 100 000 €, 6 au-delà.
function GainFxRules.BurstCount(amount: number, unitsPerEuro: number?): number
	if not finite(amount) or amount <= 0 then
		return GainFxRules.MinBurst
	end
	local euros = amount / units(unitsPerEuro)
	local extra = if euros >= 1000 then math.floor(math.log10(euros)) - 2 else 0
	return math.clamp(GainFxRules.MinBurst + extra, GainFxRules.MinBurst, GainFxRules.MaxBurst)
end

-- Pièces accordées sous le plafond (0 : plus de place, l'effet se joue sans pièce).
function GainFxRules.Take(wanted: number, active: number, max: number?): number
	local cap = if finite(max) then math.max(0, math.floor(max :: number)) else GainFxRules.MaxCoins
	local want = if finite(wanted) then math.max(0, math.floor(wanted)) else 0
	local busy = if finite(active) then math.max(0, math.floor(active)) else cap
	return math.clamp(cap - busy, 0, want)
end

function GainFxRules.TrickleAllowed(active: number, max: number?): boolean
	local cap = if finite(max) then max :: number else GainFxRules.MaxCoins
	return GainFxRules.Take(1, active, cap - GainFxRules.TrickleReserve) == 1
end

-- Secondes à attendre avant la prochaine petite pièce (0 : tout de suite). `lastAt` nil : jamais encore.
function GainFxRules.TrickleWait(now: number, lastAt: number?, interval: number?): number
	if lastAt == nil or not finite(lastAt) or not finite(now) then
		return 0
	end
	local gap = if finite(interval) and (interval :: number) > 0 then interval :: number else GainFxRules.TrickleSeconds
	return math.max(0, (lastAt :: number) + gap - now)
end

function GainFxRules.Mode(hudVisible: boolean, calm: boolean): Mode
	if not hudVisible then
		return "Off"
	end
	return if calm then "Calm" else "Full"
end

-- Plan d'une volée : pièces réparties en couronne autour du départ, arcs et durées un peu différents (jamais une
-- file de pièces identiques), première pièce la plus grosse. Déterministe pour un `seed` donné.
function GainFxRules.BurstPlan(count: number, seed: number): { Coin }
	local n = math.clamp(if finite(count) then math.floor(count) else 0, 0, GainFxRules.MaxBurst)
	local base = if finite(seed) then seed else 0
	local plan: { Coin } = {}
	for i = 1, n do
		local angle = base + (i - 1) / math.max(n, 1) * math.pi * 2
		local radius = if i == 1 then 0 else 18 + (i % 2) * 8
		table.insert(plan, {
			delay = (i - 1) * GainFxRules.StaggerSeconds,
			offset = Vector2.new(math.cos(angle) * radius, math.sin(angle) * radius),
			arc = 130 + (i % 3) * 25,
			duration = 0.46 + (i % 2) * 0.06,
			size = if i == 1 then 40 else 32,
		})
	end
	return plan
end

return GainFxRules
