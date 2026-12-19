--!strict
-- MotionRules : règles PURES des animations d'interface d'UI/Motion (compteur qui défile, objet qui vole, panneau qui glisse). Propriétaire : ui-ux.
-- Origine : TweenUtils de Gemini V2 (docs/gemini/TOUS_LES_SCRIPTS_V2.txt, fichier 1/7), FUSIONNÉ selon
-- docs/gemini/PLAN_INTEGRATION_V2.md §1 (lot G2) : seuls CountUp, FlyTo et Slide sont gardés, corrigés.
-- Aucun service, aucune Instance (Vector2 est un type de valeur) : testé par tests/unit/Motion.spec.luau.
--
-- API :
--   MotionRules.QuadOut(alpha) / MotionRules.SineIn(alpha)               -- courbes d'accélération, alpha borné à [0,1]
--   MotionRules.CountValue(from, to, alpha): number                      -- valeur entière affichée à l'instant alpha
--   MotionRules.CountText(from, to, alpha, format): string               -- formateur INJECTÉ (Format.Money au solde)
--   MotionRules.CountDuration(from, to, base?, max?): number             -- durée du défilement selon l'écart
--   MotionRules.ArcControl(start, target, lift): Vector2                 -- sommet de l'arc (au-dessus du point le plus haut)
--   MotionRules.Bezier(start, control, target, t): Vector2               -- courbe de Bézier quadratique
--   MotionRules.ToLocal(point, origin, scale): Vector2                   -- pixels écran -> repère d'un cadre sous UIScale
--   MotionRules.SlideOffset(direction, distance): (number, number)       -- décalage de départ du glissement
--   MotionRules.SlideMode(underLayout, canFade, calm): SlideMode          -- glissement, fondu ou rien
--   MotionRules.IsCalm(robloxReducedMotion, reduceShake, visualEffects): boolean
--
-- Règles :
-- - Pas de 2e formateur d'argent : l'appelant passe son formateur (Format.Money pour le solde, DEC-081).
-- - « Réduire les mouvements » : réglage de Roblox, OU confort « réduire les secousses », OU effets d'action
--   « Désactivés » (écran Paramètres) = calme : rien ne bouge (valeur finale tout de suite, fondu au plus).
-- - Un cadre rangé par un UIListLayout / UIGridLayout ne peut pas glisser (le rangement réécrit Position) : fondu
--   s'il s'agit d'un CanvasGroup, sinon apparition directe.

export type SlideDirection = "Up" | "Down" | "Left" | "Right"
export type SlideMode = "Offset" | "Fade" | "None"

local MotionRules = {}

MotionRules.CountBase = 0.45 -- secondes (valeur du solde avant la fusion, RefonteHud)
MotionRules.CountMax = 0.9 -- un gros achat défile un peu plus longtemps, jamais plus

local function clamp01(alpha: number): number
	if alpha ~= alpha then
		return 1 -- NaN : on termine (jamais une valeur folle à l'écran)
	end
	return math.clamp(alpha, 0, 1)
end

-- Décélération (départ vif, arrivée douce) : compteur, glissement.
function MotionRules.QuadOut(alpha: number): number
	local a = clamp01(alpha)
	return 1 - (1 - a) * (1 - a)
end

-- Accélération (départ doux, arrivée vive) : objet qui « tombe » dans le solde.
function MotionRules.SineIn(alpha: number): number
	local a = clamp01(alpha)
	return 1 - math.cos(a * math.pi / 2)
end

-- Valeur entière affichée à l'instant alpha (0 = départ, 1 = arrivée exacte), dans les deux sens.
function MotionRules.CountValue(from: number, to: number, alpha: number, linear: boolean?): number
	local a = clamp01(alpha)
	if a >= 1 then
		return math.floor(to + 0.5)
	end
	return math.floor(from + (to - from) * (if linear then a else MotionRules.QuadOut(a)) + 0.5)
end

function MotionRules.CountText(from: number, to: number, alpha: number, format: (number) -> string): string
	return format(MotionRules.CountValue(from, to, alpha))
end

-- Durée selon l'écart (en unités affichées, centimes pour l'argent) : base jusqu'à 100 €, puis +0,15 s par facteur 10,
-- bornée à `max`. Écart nul : 0 (rien à faire défiler).
function MotionRules.CountDuration(from: number, to: number, base: number?, max: number?): number
	local low = base or MotionRules.CountBase
	local high = math.max(low, max or MotionRules.CountMax)
	local gap = math.abs(to - from)
	if gap ~= gap or gap < 0.5 then
		return 0
	end
	if gap == math.huge then
		return high
	end
	local extra = math.max(0, math.log10(gap) - 4) * 0.15 -- 10 000 centimes = 100 €
	return math.clamp(low + extra, low, high)
end

function MotionRules.ArcControl(start: Vector2, target: Vector2, lift: number): Vector2
	return Vector2.new((start.X + target.X) / 2, math.min(start.Y, target.Y) - math.max(0, lift))
end

function MotionRules.Bezier(start: Vector2, control: Vector2, target: Vector2, t: number): Vector2
	local u = clamp01(t)
	local a = start:Lerp(control, u)
	local b = control:Lerp(target, u)
	return a:Lerp(b, u)
end

-- Point en pixels écran (AbsolutePosition) vers le repère d'un cadre dont l'origine est `origin`, sous un UIScale
-- `scale` (échelle PS5 / taille d'interface) : la position écrite reste juste quelle que soit l'échelle.
function MotionRules.ToLocal(point: Vector2, origin: Vector2, scale: number): Vector2
	local s = if scale ~= scale then 1 else math.max(scale, 0.01)
	return (point - origin) / s
end

-- Décalage de DÉPART (pixels) d'un panneau qui glisse vers sa place dans la direction donnée : « Up » part d'en
-- dessous (+Y) et monte.
function MotionRules.SlideOffset(direction: SlideDirection, distance: number): (number, number)
	local d = math.max(0, distance)
	if direction == "Up" then
		return 0, d
	elseif direction == "Down" then
		return 0, -d
	elseif direction == "Left" then
		return d, 0
	elseif direction == "Right" then
		return -d, 0
	end
	return 0, 0
end

-- underLayout : le parent range ses enfants (UIListLayout, UIGridLayout…). canFade : l'objet est un CanvasGroup.
function MotionRules.SlideMode(underLayout: boolean, canFade: boolean, calm: boolean): SlideMode
	if calm or underLayout then
		return if canFade then "Fade" else "None"
	end
	return "Offset"
end

function MotionRules.IsCalm(robloxReducedMotion: boolean, reduceShake: boolean, visualEffects: string?): boolean
	return robloxReducedMotion or reduceShake or visualEffects == "Off"
end

return MotionRules
