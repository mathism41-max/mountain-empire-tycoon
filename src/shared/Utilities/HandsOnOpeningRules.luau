--!strict
-- HandsOnOpeningRules : règles PURES de l'ouverture du nouveau début (« Marcel sur son banc », Config/HandsOnOpening) : quand la jouer, horloge accélérée, neige, barbe, skieurs, musique, vent, pose de Marcel, marche de la copie, clé tendue puis sautée. Propriétaire : lead-luau-developer.
--
-- Aucune Instance, aucun service : tout dépend du temps `t` de la cinématique (secondes depuis son début) et de la
-- Config. Testé par tests/unit/HandsOnOpening.spec. Lu par client/Cinematic/HandsOnOpeningScene et
-- Controllers/CinematicController (choix au premier lancement).
--
-- API :
--   HandsOnOpeningRules.Choose(first, handsOn, setting, offValue): string?   -- "HandsOnOpening" ou nil
--   HandsOnOpeningRules.Concerned(first, handsOn): boolean                   -- premier lancement ET boucle allumée
--   HandsOnOpeningRules.WaitForLoop(first, flagOn): boolean                  -- attendre l'attribut « HandsOn » ?
--   HandsOnOpeningRules.Clock(t, present, reduced): number                   -- ClockTime local (0..24)
--   HandsOnOpeningRules.Dark(t): number                                      -- part de l'étalonnage « nuit » 0..1
--   HandsOnOpeningRules.BenchSnow(t) / MarcelSnow(t): number                 -- part de l'épaisseur 0..1
--   HandsOnOpeningRules.Snowfall(t): (number, boolean)                       -- flocons / s, vent (true = rafales)
--   HandsOnOpeningRules.Beard(t): number                                     -- 0 = couleur d'origine, 0,5 gris, 1 blanc
--   HandsOnOpeningRules.Crowd(t): number                                     -- skieurs visibles (0..count)
--   HandsOnOpeningRules.Music(t): (number, number, number)                   -- volume (part), vitesse, passage (1|2)
--   HandsOnOpeningRules.Wind(t): number                                      -- volume du vent (part 0..1)
--   HandsOnOpeningRules.Walk(t): number                                      -- marche de la copie 0..1 (freinée)
--   HandsOnOpeningRules.Head(t): (number, number)                            -- tête de Marcel : (inclinaison, rotation) en degrés
--   HandsOnOpeningRules.Arm(t): number                                       -- épaule droite (degrés)
--   HandsOnOpeningRules.Key(t): (KeyState, number)                           -- état de la clé, avancement 0..1
--   HandsOnOpeningRules.Glow(t): number                                      -- éclat de la clé 0..1
--   HandsOnOpeningRules.KeyArc(from, to, u, hop): Vector3                    -- trajet en cloche de la clé
--   HandsOnOpeningRules.Lerp3(a, b, c, u): number                            -- mélange en 2 temps (barbe, par canal)

local HandsOnOpening = require(script.Parent.Parent.Config.HandsOnOpening)

export type KeyState = "Hidden" | "Held" | "Flying" | "Landed"

local CFG = HandsOnOpening
local B = HandsOnOpening.Beats

local HandsOnOpeningRules = {}

-- Part de la neige pleine atteinte à la fin du défilement du temps (bien visible dès le plan 1).
local LAPSE_SNOW = 0.75

HandsOnOpeningRules.SequenceId = "HandsOnOpening"

local function clamp01(x: number): number
	if x ~= x then
		return 0
	end
	return math.clamp(x, 0, 1)
end

-- Avancement 0..1 de t entre a et b (b <= a : marche franche en a).
local function progress(t: number, a: number, b: number): number
	if b <= a then
		return if t >= a then 1 else 0
	end
	return clamp01((t - a) / (b - a))
end

local function smooth(u: number): number
	return u * u * (3 - 2 * u)
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- ===== Quand la jouer =====

function HandsOnOpeningRules.Concerned(first: boolean, handsOn: boolean): boolean
	return first == true and handsOn == true
end

-- Premier lancement, boucle allumée pour ce joueur : la nouvelle ouverture, sauf si le réglage « Cinématiques » est
-- « désactivées » (nil : chemin « désactivé » habituel, fondu depuis le noir). « Courtes » : jouée entière (aucune
-- version courte ; elle est passable).
function HandsOnOpeningRules.Choose(first: boolean, handsOn: boolean, setting: number, offValue: number): string?
	if not HandsOnOpeningRules.Concerned(first, handsOn) or setting == offValue then
		return nil
	end
	return HandsOnOpeningRules.SequenceId
end

-- L'attribut « HandsOn » arrive du serveur quelques dixièmes de seconde après la vallée : on ne l'attend qu'au premier
-- lancement ET si le drapeau de la Config est allumé (interrupteur éteint : l'ancien début n'attend rien de plus).
function HandsOnOpeningRules.WaitForLoop(first: boolean, flagOn: boolean): boolean
	return first == true and flagOn == true
end

-- ===== Lumière =====

-- ClockTime local : présent, puis défilement accéléré (jour, nuit, jour…), la nuit qui tombe (plan du ciel), nuit
-- noire (vent seul), retour au présent.
function HandsOnOpeningRules.Clock(t: number, present: number, reduced: boolean): number
	local base = if present == present then present % 24 else 13
	if t < B.LapseFrom or t >= B.PresentAt then
		return base
	end
	if t < B.LapseTo then
		local u = progress(t, B.LapseFrom, B.LapseTo)
		local hours = if reduced then CFG.ReducedLapseHours else CFG.LapseHours
		return (base + hours * u * u) % 24 -- accélère
	end
	if t < B.NightFrom then
		local u = progress(t, B.SkyFrom, B.NightFrom)
		return lerp(CFG.SkyClock.from, CFG.SkyClock.to, u) % 24
	end
	return CFG.NightClock % 24
end

-- Étalonnage « nuit » (Config DarkGrade) : rien jusqu'au plan du ciel, les lumières s'éteignent (jusqu'à SkyDark),
-- presque noir pendant le vent seul, rien au présent.
function HandsOnOpeningRules.Dark(t: number): number
	if t < B.SkyFrom or t >= B.PresentAt then
		return 0
	end
	if t < B.NightFrom then
		return CFG.SkyDark * smooth(progress(t, B.SkyFrom, B.NightFrom))
	end
	return 1
end

-- ===== Neige =====

function HandsOnOpeningRules.BenchSnow(t: number): number
	if t < B.LapseFrom then
		return 0
	end
	if t < B.LapseTo then
		return LAPSE_SNOW * smooth(progress(t, B.LapseFrom, B.LapseTo))
	end
	return lerp(LAPSE_SNOW, 1, smooth(progress(t, B.LapseTo, B.SnowThick)))
end

-- Sur Marcel : comme le banc, puis elle tombe de ses épaules quand il relève la tête (il en reste un peu).
function HandsOnOpeningRules.MarcelSnow(t: number): number
	local thick = HandsOnOpeningRules.BenchSnow(t)
	if t < B.HeadUpFrom then
		return thick
	end
	local u = progress(t, B.HeadUpFrom, B.HeadUpFrom + 0.25)
	return lerp(thick, CFG.MarcelSnowLeft, u)
end

-- Flocons : neige douce pendant le défilement et le plan du ciel, vent (rafales) pendant le plan 3, neige légère au
-- présent, rien avant que le temps défile.
function HandsOnOpeningRules.Snowfall(t: number): (number, boolean)
	if t < B.LapseFrom then
		return 0, false
	end
	if t < B.NightFrom then
		return CFG.SnowfallRate, false
	end
	if t < B.PresentAt then
		return CFG.WindRate, true
	end
	return CFG.SnowfallRate * 0.3, false
end

-- ===== Marcel vieillit, la station se vide =====

function HandsOnOpeningRules.Beard(t: number): number
	return smooth(progress(t, B.LapseFrom, B.BeardTo))
end

-- Mélange en deux temps : a -> b sur la 1re moitié, b -> c sur la 2de (canaux séparés).
function HandsOnOpeningRules.Lerp3(a: number, b: number, c: number, u: number): number
	local v = clamp01(u)
	if v <= 0.5 then
		return lerp(a, b, v * 2)
	end
	return lerp(b, c, (v - 0.5) * 2)
end

function HandsOnOpeningRules.Crowd(t: number): number
	local count = CFG.Skiers.count
	if t >= B.PresentAt then
		return 0 -- au présent : la station est fermée, personne
	end
	return math.clamp(math.ceil(count * (1 - progress(t, B.CrowdFrom, B.CrowdTo)) - 1e-9), 0, count)
end

-- ===== Son =====

-- Volume (part de Music.volume), vitesse de lecture, passage (1 = début du morceau, 2 = passage plus lumineux).
function HandsOnOpeningRules.Music(t: number): (number, number, number)
	local music = CFG.Music
	if t < B.MusicBackAt then
		if t >= B.MusicOffAt then
			return 0, music.slowSpeed, 1
		end
		local fadeIn = if music.fadeIn > 0 then clamp01(t / music.fadeIn) else 1
		local u = progress(t, B.MusicFadeFrom, B.MusicOffAt)
		return fadeIn * (1 - u), lerp(1, music.slowSpeed, u), 1
	end
	local up = smooth(progress(t, B.MusicBackAt, B.MusicBackAt + music.backRamp)) -- monte doucement
	-- Fondu de fin dès que la clé touche la main ; il continue après la scène (HandsOnOpeningScene.cleanup).
	local down = if music.fadeOut > 0 then 1 - clamp01((t - B.KeyJumpTo) / music.fadeOut) else 1
	return music.brightBoost * up * down, 1, 2
end

-- Vent : monte quand la musique s'éteint, au plus fort pendant le vent seul, retombe au présent.
function HandsOnOpeningRules.Wind(t: number): number
	if t < B.MusicFadeFrom then
		return 0
	end
	if t < B.NightFrom then
		return 0.45 * progress(t, B.MusicFadeFrom, B.NightFrom)
	end
	if t < B.PresentAt then
		return 1
	end
	return lerp(1, 0.15, progress(t, B.PresentAt, B.PresentAt + 1.5))
end

-- ===== Gestes =====

function HandsOnOpeningRules.Walk(t: number): number
	local u = progress(t, B.WalkFrom, B.WalkTo)
	return 1 - (1 - u) * (1 - u)
end

-- Tête de Marcel : baissée (il dort sous la neige), relevée vers le joueur, détournée (grincheux), puis de nouveau
-- vers le joueur quand la clé brille.
function HandsOnOpeningRules.Head(t: number): (number, number)
	local pitch = lerp(CFG.HeadDown, CFG.HeadUp, smooth(progress(t, B.HeadUpFrom, B.HeadUpTo)))
	local away = progress(t, B.HeadAwayFrom, B.HeadAwayFrom + 0.3)
	local back = progress(t, B.GlowFrom, B.GlowFrom + 0.4)
	local yaw = CFG.HeadAway * smooth(away) * (1 - smooth(back))
	return pitch, yaw
end

-- Épaule droite : au repos sur les genoux, tendue d'un coup sec (léger dépassement), redescend après le saut de la clé.
function HandsOnOpeningRules.Arm(t: number): number
	local rest, out = CFG.ArmRest, CFG.ArmOut
	if t < B.ArmFrom then
		return rest
	end
	if t < B.KeyJumpFrom then
		local u = progress(t, B.ArmFrom, B.ArmTo)
		-- « back out » : dépasse d'environ 8 % puis se pose (geste brusque).
		local s = 1.70158
		local v = u - 1
		local eased = 1 + (s + 1) * v * v * v + s * v * v
		return lerp(rest, out, eased)
	end
	return lerp(out, rest, smooth(progress(t, B.KeyJumpFrom + 0.2, B.KeyJumpFrom + 0.8)))
end

function HandsOnOpeningRules.Key(t: number): (KeyState, number)
	if t < B.ArmFrom then
		return "Hidden", 0
	end
	if t < B.KeyJumpFrom then
		return "Held", 0
	end
	if t < B.KeyJumpTo then
		return "Flying", progress(t, B.KeyJumpFrom, B.KeyJumpTo)
	end
	return "Landed", 1
end

-- Éclat de la clé : monte avant le saut, au plus fort pendant le vol, s'éteint juste après l'arrivée.
function HandsOnOpeningRules.Glow(t: number): number
	if t < B.GlowFrom then
		return 0
	end
	if t < B.KeyJumpTo then
		return smooth(progress(t, B.GlowFrom, B.KeyJumpFrom))
	end
	return 1 - progress(t, B.KeyJumpTo, B.KeyJumpTo + 0.6)
end

-- Trajet en cloche (hauteur `hop` au milieu), freiné à l'arrivée.
function HandsOnOpeningRules.KeyArc(from: Vector3, to: Vector3, u: number, hop: number): Vector3
	local v = clamp01(u)
	local eased = 1 - (1 - v) * (1 - v)
	return from:Lerp(to, eased) + Vector3.new(0, hop * 4 * v * (1 - v), 0)
end

return HandsOnOpeningRules
