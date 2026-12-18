--!strict
-- HandsOnOpeningRules : règles PURES de l'ouverture du nouveau début (« Marcel sur son banc », Config/HandsOnOpening) : quand la jouer, horloge accélérée, neige, barbe, skieurs, phrases, sons, plan large (cadre, figurants), pose de Marcel, marche de la copie, clé tendue puis sautée. Propriétaire : lead-luau-developer.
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
--   HandsOnOpeningRules.Envelope(points, t): number                          -- volume d'un son tenu (part 0..1)
--   HandsOnOpeningRules.PhraseAlpha(phrase, t): number                       -- opacité d'une phrase 0..1
--   HandsOnOpeningRules.InStation(t): boolean                                -- plan large en cours
--   HandsOnOpeningRules.PathAt(path, distance): (Vector2, Vector2)           -- point et direction le long d'un tracé
--   HandsOnOpeningRules.PathLength(path): number
--   HandsOnOpeningRules.Figure(group, index, count, clock): (Vector2, Vector2) -- place et sens d'un figurant (mètres)
--   HandsOnOpeningRules.ViewKeys, ViewAttribute(key), ViewValue(key, value): number? -- réglage en direct du cadre
--   HandsOnOpeningRules.ViewAt(view, t): (Vector3, Vector3, number)          -- caméra, point regardé (studs), angle
--   HandsOnOpeningRules.Walk(t): number                                      -- marche de la copie 0..1 (freinée)
--   HandsOnOpeningRules.Head(t): (number, number)                            -- tête de Marcel : (inclinaison, rotation) en degrés
--   HandsOnOpeningRules.Arm(t): number                                       -- épaule droite (degrés)
--   HandsOnOpeningRules.Key(t): (KeyState, number)                           -- état de la clé, avancement 0..1
--   HandsOnOpeningRules.Glow(t): number                                      -- éclat de la clé 0..1
--   HandsOnOpeningRules.KeyArc(from, to, u, hop): Vector3                    -- trajet en cloche de la clé
--   HandsOnOpeningRules.Lerp3(a, b, c, u): number                            -- mélange en 2 temps (barbe, par canal)

local HandsOnOpening = require(script.Parent.Parent.Config.HandsOnOpening)

-- Figurants le long d'un tracé (Config/HandsOnOpeningStation : Slope, Front ; remontée : sans virages).
export type FigureGroup = {
	path: { Vector2 },
	speed: number,
	from: number,
	to: number,
	weave: number?,
	wave: number?,
}

export type KeyState = "Hidden" | "Held" | "Flying" | "Landed"

local CFG = HandsOnOpening
local B = HandsOnOpening.Beats

local HandsOnOpeningRules = {}

-- Part de la neige pleine atteinte à la fin du défilement du temps (bien visible dès le plan 1).
local LAPSE_SNOW = 0.75

HandsOnOpeningRules.SequenceId = "HandsOnOpening"

-- Réglages du cadre du plan large (MET_Debug « HandsOnStation »), dans l'ordre de Config StationView.
HandsOnOpeningRules.ViewKeys = table.freeze({
	"FromX",
	"FromY",
	"FromZ",
	"ToX",
	"ToY",
	"ToZ",
	"LookX",
	"LookY",
	"LookZ",
	"Fov",
	"HoldAt",
})
HandsOnOpeningRules.HoldAttribute = "MET_OpeningStationHold" -- attribut Player : plan large figé (Studio)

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

-- ===== Plan large de la station vivante =====

function HandsOnOpeningRules.InStation(t: number): boolean
	return t < B.StationTo
end

function HandsOnOpeningRules.ViewAttribute(key: string): string
	return `MET_OpeningView{key}`
end

-- Valeur d'un réglage : `value` bornée si c'est un nombre sain, sinon celle de la Config. nil : réglage inconnu.
function HandsOnOpeningRules.ViewValue(key: string, value: unknown): number?
	local default = (CFG.StationView :: any)[key]
	if typeof(default) ~= "number" then
		return nil
	end
	if typeof(value) ~= "number" or value ~= value then
		return default
	end
	if key == "Fov" then
		return math.clamp(value, 15, 100)
	elseif key == "HoldAt" then
		return math.clamp(value, 0, B.StationTo - 0.05)
	end
	return math.clamp(value, -1500, 1500)
end

-- Cadre à l'instant t, studs du repère « Station » : même trajet que le plan de la séquence (vitesse constante).
function HandsOnOpeningRules.ViewAt(view: HandsOnOpening.StationView, t: number): (Vector3, Vector3, number)
	local u = progress(t, 0, B.StationTo)
	local from = Vector3.new(view.FromX, view.FromY, view.FromZ)
	local to = Vector3.new(view.ToX, view.ToY, view.ToZ)
	return from:Lerp(to, u), Vector3.new(view.LookX, view.LookY, view.LookZ), view.Fov
end

function HandsOnOpeningRules.PathLength(path: { Vector2 }): number
	local total = 0
	for index = 2, #path do
		total += (path[index] - path[index - 1]).Magnitude
	end
	return total
end

-- Point et direction (unitaire) à `distance` du début d'un tracé ; borné à ses deux bouts.
function HandsOnOpeningRules.PathAt(path: { Vector2 }, distance: number): (Vector2, Vector2)
	local left = math.max(distance, 0)
	local direction = Vector2.new(0, 1)
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local length = (b - a).Magnitude
		if length > 1e-6 then
			direction = (b - a) / length
			if left <= length then
				return a + direction * left, direction
			end
			left -= length
		end
	end
	return path[#path] or Vector2.zero, direction
end

-- Figurant `index` sur `count` : il avance le long du tracé en virages, et repart du haut au bout (jamais pendant le
-- plan : Config from / to).
function HandsOnOpeningRules.Figure(group: FigureGroup, index: number, count: number, clock: number): (Vector2, Vector2)
	local share = if count > 1 then (index - 1) / (count - 1) else 0
	local length = math.max(HandsOnOpeningRules.PathLength(group.path), 1)
	local distance = (lerp(group.from, group.to, share) + group.speed * clock) % length
	local point, direction = HandsOnOpeningRules.PathAt(group.path, distance)
	local weave, wave = group.weave or 0, group.wave or 0
	if weave == 0 or wave <= 0 then
		return point, direction
	end
	local phase = 2 * math.pi * distance / wave + index * 2.4
	local side = Vector2.new(-direction.Y, direction.X)
	local slope = weave / 2 * (2 * math.pi / wave) * math.cos(phase) -- pente du virage : il regarde où il va
	return point + side * (weave / 2 * math.sin(phase)), (direction + side * slope).Unit
end

-- ===== Phrases =====

-- Fondus doux à l'entrée (freinée) et à la sortie (accélérée), 0 hors de la phrase.
function HandsOnOpeningRules.PhraseAlpha(phrase: HandsOnOpening.Phrase, t: number): number
	if t <= phrase.from or t >= phrase.to then
		return 0
	end
	local fade = CFG.PhraseFade
	local enter = 1 - progress(t, phrase.from, phrase.from + fade)
	local leave = progress(t, phrase.to - fade, phrase.to)
	return math.min(1 - enter * enter, 1 - leave * leave)
end

-- ===== Lumière =====

-- Cubique d'Hermite : de (t0, h0) à (t1, h1), vitesses v0 et v1 (heures / s) aux deux bouts.
local function glide(t: number, t0: number, t1: number, h0: number, h1: number, v0: number, v1: number): number
	local u = progress(t, t0, t1)
	local u2, u3 = u * u, u * u * u
	local span = t1 - t0
	return (2 * u3 - 3 * u2 + 1) * h0 + (u3 - 2 * u2 + u) * span * v0 + (-2 * u3 + 3 * u2) * h1 + (u3 - u2) * span * v1
end

local DUSK_SPEED, DEEP_SPEED, DAWN_SPEED = 1.2, 1.6, 2.2 -- heures par seconde

-- ClockTime local : heure du joueur, puis les jours défilent (accélère, puis ralentit dans la dernière nuit), la lune
-- passe, l'aube se lève à l'arrivée du joueur et l'horloge se pose sur l'heure du joueur. Une seule course, toujours
-- vers l'avant, sans saut : la lumière de la fin est celle du jeu.
function HandsOnOpeningRules.Clock(t: number, present: number, reduced: boolean): number
	if HandsOnOpeningRules.InStation(t) then
		return CFG.StationClock % 24 -- plan large : toujours en plein jour
	end
	local base = if present == present then present % 24 else 13
	local dawnTo = B.PresentAt + CFG.DawnSeconds
	if t < B.LapseFrom or t >= dawnTo then
		return base
	end
	local midnight = 24 * (if reduced then CFG.ReducedLapseDays else CFG.LapseDays)
	local hours = CFG.NightHours
	local dusk, deep, dawn = midnight + hours.dusk, midnight + hours.deep, midnight + hours.dawn
	local deepAt = (B.LapseTo + B.PresentAt) / 2
	-- Heure du joueur avant l'aube : le jour passe encore une fois (jamais en arrière).
	local goal = midnight + base + (if base <= hours.dawn then 24 else 0)
	local dawnSpeed = math.min(DAWN_SPEED, 2.5 * (goal - dawn) / CFG.DawnSeconds)
	local clock
	if t < B.LapseTo then
		clock = glide(t, B.LapseFrom, B.LapseTo, base, dusk, 0, DUSK_SPEED)
	elseif t < deepAt then
		clock = glide(t, B.LapseTo, deepAt, dusk, deep, DUSK_SPEED, DEEP_SPEED)
	elseif t < B.PresentAt then
		clock = glide(t, deepAt, B.PresentAt, deep, dawn, DEEP_SPEED, dawnSpeed)
	else
		clock = glide(t, B.PresentAt, dawnTo, dawn, goal, dawnSpeed, 0)
	end
	return clock % 24
end

-- Part de nuit (0 à 1) d'une heure : le crépuscule et l'aube sont des fondus (lumière ambiante, lumière sur Marcel).
function HandsOnOpeningRules.Nightness(clock: number): number
	return math.max(1 - smooth(progress(clock, 5.5, 7.5)), smooth(progress(clock, 17, 19)))
end

-- Étalonnage « nuit » (Config DarkGrade) : monte avec la dernière nuit, presque noir pendant le vent seul, puis
-- s'efface avec l'aube (fini une seconde après l'arrivée du joueur).
function HandsOnOpeningRules.Dark(t: number): number
	local rise = smooth(progress(t, B.LapseTo - 0.5, B.NightFrom + 0.5))
	local fall = smooth(progress(t, B.PresentAt - 1.5, B.PresentAt + 1))
	return rise * (1 - fall)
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

-- Part 0..1 du volume d'un son tenu : linéaire entre les points { instant, part }, constante avant et après.
function HandsOnOpeningRules.Envelope(points: { { number } }, t: number): number
	local first = points[1]
	if first == nil then
		return 0
	end
	if t <= first[1] then
		return clamp01(first[2])
	end
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		if t < b[1] then
			return clamp01(lerp(a[2], b[2], progress(t, a[1], b[1])))
		end
	end
	return clamp01(points[#points][2])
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
