--!strict
-- SceneEarningsRules : bilan « +X € pendant la scène » de « L'héritage » (DEC-163, audit des débuts : la scène ne coupe pas l'argent) : somme des crédits réellement versés entre l'ordre de la cinématique et l'accusé de fin, comptée une seule fois. Propriétaire : lead-luau-developer.
--
-- Règles PURES (aucun service, aucune Instance) ; appliquées par Services/HeritageCinematic (serveur, autorité) et
-- Controllers/SceneEarningsController (client, affichage). Testées par tests/unit/SceneEarnings.spec.luau.
-- - Fenêtre ouverte à l'ordre de la cinématique (Open), fermée à l'accusé de fin (Close : finie, passée, désactivée).
-- - Seuls les crédits comptent (delta > 0, fini) : un débit ne retire rien du bilan (aucun achat possible pendant la
--   scène ; par prudence il n'est pas soustrait, le bilan dit « ce qui est entré »).
-- - Fenêtre trop vieille (MaxSeconds : accusé jamais reçu, cinématique non jouée) : plus rien n'y entre et Close rend 0
--   (jamais un bilan de plusieurs minutes affiché au mauvais moment).
-- - Close vide la fenêtre : un 2e Close rend 0 (aucun double compte, même si deux accusés arrivent).
-- - Montants en unités stockées du jeu (euros entiers, DEC-126) ; total arrondi à l'unité inférieure.
--
-- API :
--   SceneEarningsRules.MaxSeconds: number
--   SceneEarningsRules.Open(now): Window
--   SceneEarningsRules.Add(window, delta, now): boolean   -- vrai si le crédit est compté
--   SceneEarningsRules.Close(window, now): number         -- total crédité (0 si expirée ou déjà fermée)
--   SceneEarningsRules.ShouldShow(cents): boolean         -- bilan à montrer (nombre fini >= 1)

local SceneEarningsRules = {}

-- Scène complète ≈ 44 s, plus le chargement (noir, ≤ 2 s), l'attente du monde (≤ 10 s) et la sortie : 180 s laissent
-- une large marge sans garder ouverte une fenêtre oubliée.
SceneEarningsRules.MaxSeconds = 180

local MAX_SAFE = 2 ^ 53 - 1

export type Window = { openedAt: number, cents: number, closed: boolean }

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function expired(window: Window, now: number): boolean
	return not finite(now) or now - window.openedAt > SceneEarningsRules.MaxSeconds or now < window.openedAt
end

function SceneEarningsRules.Open(now: number): Window
	return { openedAt = if finite(now) then now else 0, cents = 0, closed = false }
end

function SceneEarningsRules.Add(window: Window, delta: any, now: number): boolean
	if window.closed or not finite(delta) or delta <= 0 or expired(window, now) then
		return false
	end
	window.cents = math.min(window.cents + delta, MAX_SAFE)
	return true
end

function SceneEarningsRules.Close(window: Window, now: number): number
	if window.closed then
		return 0
	end
	window.closed = true
	local total = if expired(window, now) then 0 else math.floor(window.cents)
	window.cents = 0
	return total
end

function SceneEarningsRules.ShouldShow(cents: any): boolean
	return finite(cents) and cents >= 1 and cents <= MAX_SAFE
end

return table.freeze(SceneEarningsRules)
