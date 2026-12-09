--!strict
-- DayLightingRules : règles pures de l'éclairage du cycle jour / nuit (rendu interpolé entre étapes clés, allumage une à une des lumières, sauts d'horloge, budget des lumières, mode bas). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Color3 et Vector3 seulement) : testé par tests/unit/DayLighting.spec.
-- Réglages : Config/DayLighting (DEC-082). Appliqué côté client seulement par Controllers/LightingController ; aucun
-- effet de jeu, aucun coût serveur.
--
-- API :
--   DayLightingRules.Sample(clock, config?): LightingLook          -- rendu à l'heure du cycle (0..24, bouclé)
--   DayLightingRules.Stage(clock, config?): string                 -- nom de l'étape en cours (Matin, Jour, ...)
--   DayLightingRules.LerpLook(a, b, alpha): LightingLook           -- fondu d'un saut ; le soleil avance vers l'avant
--   DayLightingRules.Smooth(alpha): number                         -- adoucissement 0..1 (smoothstep)
--   DayLightingRules.Seed(position): number                        -- graine stable dans [0, 1[ tirée d'une position
--   DayLightingRules.GroupSeed(group, own, jitter): number         -- graine d'un bâtiment + petit écart par fenêtre
--   DayLightingRules.OnAt(seed, config?) / OffAt(seed, config?)    -- heures d'allumage et d'extinction d'une graine
--   DayLightingRules.IsLit(clock, seed, config?): boolean          -- lumière allumée à cette heure (écoulement normal)
--   DayLightingRules.IsJump(previous?, current, config?): boolean  -- saut d'horloge (bouton admin, DayCycleSkip)
--   DayLightingRules.LitDuring(clock, before?, since?, seed, config?): boolean -- IsLit, rattrapage une à une après un saut
--   DayLightingRules.GlowState(on, lit): "Off" | "Day" | "Night"   -- aspect d'une vitre ou d'une ampoule
--   DayLightingRules.Allowance(budget, othersOn): number           -- lumières encore permises dans une vallée
--   DayLightingRules.PickLights(candidates, allowance): { boolean } -- les plus proches parmi celles qui le veulent
--   DayLightingRules.Level(settings, quality?): "Full" | "Low"     -- mode bas d'après les Paramètres
--   DayLightingRules.WelcomeClock(clock, welcomeOver, config?): number -- heure montrée : journée pendant l'accueil

local DayLighting = require(script.Parent.Parent.Config.DayLighting)
local DistantViewRules = require(script.Parent.DistantViewRules)
local SettingsRules = require(script.Parent.SettingsRules)

type Config = DayLighting.DayLightingConfig
type LightingLook = DayLighting.LightingLook
type Keyframe = DayLighting.Keyframe
type Settings = SettingsRules.Settings

export type GlowState = "Off" | "Day" | "Night"
export type LevelName = "Full" | "Low"
export type LightCandidate = { distance: number, wanted: boolean }

local Enums = SettingsRules.Enums

local DayLightingRules = {}

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function wrap(clock: number): number
	return clock % 24
end

function DayLightingRules.Smooth(alpha: number): number
	local t = if finite(alpha) then math.clamp(alpha, 0, 1) else 0
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Soleil : avance vers l'avant de `from` à `to` (passage de minuit compris) ; un petit retour (< 4 h) reste un retour.
local function lerpSun(from: number, to: number, t: number): number
	local delta = (to - from) % 24
	if delta > 20 then
		delta -= 24
	end
	return wrap(from + delta * t)
end

local function mix(a: LightingLook, b: LightingLook, t: number, sun: number): LightingLook
	return {
		Sun = sun,
		Brightness = lerp(a.Brightness, b.Brightness, t),
		Exposure = lerp(a.Exposure, b.Exposure, t),
		Ambient = a.Ambient:Lerp(b.Ambient, t),
		OutdoorAmbient = a.OutdoorAmbient:Lerp(b.OutdoorAmbient, t),
		ShiftTop = a.ShiftTop:Lerp(b.ShiftTop, t),
		ShiftBottom = a.ShiftBottom:Lerp(b.ShiftBottom, t),
		FogColor = a.FogColor:Lerp(b.FogColor, t),
		FogDecay = a.FogDecay:Lerp(b.FogDecay, t),
		BloomThreshold = lerp(a.BloomThreshold, b.BloomThreshold, t),
		BloomIntensity = lerp(a.BloomIntensity, b.BloomIntensity, t),
		SunRays = lerp(a.SunRays, b.SunRays, t),
		Tint = a.Tint:Lerp(b.Tint, t),
		Stars = math.floor(lerp(a.Stars, b.Stars, t) + 0.5),
	}
end

-- Étape en cours (la dernière dont At <= clock, en boucle) et la suivante ; `into` = heures écoulées depuis l'étape,
-- `span` = heures jusqu'à la suivante.
local function bracket(clock: number, frames: { Keyframe }): (Keyframe, Keyframe, number, number)
	local count = #frames
	local index = count -- avant la première étape : la dernière de la veille
	for k, frame in frames do
		if frame.At <= clock then
			index = k
		end
	end
	local current = frames[index]
	local following = frames[index % count + 1]
	local span = (following.At - current.At) % 24
	if span <= 0 then
		span = 24
	end
	local into = (clock - current.At) % 24
	return current, following, into, span
end

function DayLightingRules.Sample(clock: number, config: Config?): LightingLook
	local c = config or DayLighting
	local h = if finite(clock) then wrap(clock) else 13
	local current, following, into, span = bracket(h, c.Keyframes)
	local linear = math.clamp(into / span, 0, 1)
	-- Couleurs adoucies aux étapes ; soleil linéaire (pas d'arrêt du soleil à chaque étape).
	return mix(current, following, DayLightingRules.Smooth(linear), lerpSun(current.Sun, following.Sun, linear))
end

function DayLightingRules.Stage(clock: number, config: Config?): string
	local c = config or DayLighting
	local h = if finite(clock) then wrap(clock) else 13
	local current = bracket(h, c.Keyframes)
	return current.Name
end

function DayLightingRules.LerpLook(a: LightingLook, b: LightingLook, alpha: number): LightingLook
	local t = if finite(alpha) then math.clamp(alpha, 0, 1) else 1
	return mix(a, b, t, lerpSun(a.Sun, b.Sun, t))
end

-- ===== Graines stables (même lumière -> même moment, sur tous les clients et à chaque session) =====

local TWO32 = 4294967296

-- Produit modulo 2^32 sans perte de précision des nombres flottants (découpe en moitiés de 16 bits).
local function mul32(a: number, b: number): number
	local lo = bit32.band(a, 0xFFFF)
	local hi = bit32.rshift(a, 16)
	return (lo * b + ((hi * b) % 0x10000) * 0x10000) % TWO32
end

function DayLightingRules.Seed(position: Vector3): number
	local x, y, z = position.X, position.Y, position.Z
	if not (finite(x) and finite(y) and finite(z)) then
		return 0.5
	end
	-- Grille d'un demi-stud : une pièce qui ne bouge pas garde sa graine ; deux fenêtres voisines en ont deux.
	local qx = math.floor(x * 2 + 0.5) % TWO32
	local qy = math.floor(y * 2 + 0.5) % TWO32
	local qz = math.floor(z * 2 + 0.5) % TWO32
	local h = bit32.bxor(mul32(qx, 73856093), mul32(qy, 19349663), mul32(qz, 83492791))
	-- Mélange final (murmur3 fmix32).
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = mul32(h, 0x85EBCA6B)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = mul32(h, 0xC2B2AE35)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / TWO32
end

function DayLightingRules.GroupSeed(group: number, own: number, jitter: number): number
	local g = if finite(group) then group else 0.5
	local o = if finite(own) then own else 0.5
	local j = if finite(jitter) then math.max(0, jitter) else 0
	return math.clamp(g + (o - 0.5) * j, 0, 0.999999)
end

local function safeSeed(seed: number): number
	return if finite(seed) then math.clamp(seed, 0, 1) else 0.5
end

function DayLightingRules.OnAt(seed: number, config: Config?): number
	local s = (config or DayLighting).Schedule
	return s.OnFrom + safeSeed(seed) * (s.OnTo - s.OnFrom)
end

function DayLightingRules.OffAt(seed: number, config: Config?): number
	local s = (config or DayLighting).Schedule
	return s.OffFrom + safeSeed(seed) * (s.OffTo - s.OffFrom)
end

function DayLightingRules.IsLit(clock: number, seed: number, config: Config?): boolean
	if not finite(clock) then
		return false
	end
	local h = wrap(clock)
	local on = DayLightingRules.OnAt(seed, config)
	local off = DayLightingRules.OffAt(seed, config)
	if on > off then
		return h >= on or h < off -- allumée le soir, éteinte le matin (cas normal)
	end
	return h >= on and h < off
end

function DayLightingRules.IsJump(previous: number?, current: number, config: Config?): boolean
	if previous == nil or not finite(previous) or not finite(current) then
		return false
	end
	local limit = (config or DayLighting).JumpHours
	local delta = (current - previous) % 24
	return delta > limit and (24 - delta) > limit
end

-- Après un saut (`before` = heure juste avant, `since` = secondes écoulées depuis), une lumière garde son ancien état
-- jusqu'à son tour (graine x CatchUpSeconds) : elles changent une à une. Sans saut récent : IsLit.
function DayLightingRules.LitDuring(
	clock: number,
	before: number?,
	since: number?,
	seed: number,
	config: Config?
): boolean
	local c = config or DayLighting
	local catchUp = c.Schedule.CatchUpSeconds
	if before ~= nil and since ~= nil and finite(since) and since >= 0 and since < catchUp then
		if since < safeSeed(seed) * catchUp then
			return DayLightingRules.IsLit(before, seed, c)
		end
	end
	return DayLightingRules.IsLit(clock, seed, c)
end

function DayLightingRules.GlowState(on: boolean, lit: boolean): GlowState
	if not on then
		return "Off"
	end
	return if lit then "Night" else "Day"
end

-- ===== Budget des lumières (TechnicalArchitecture §6 : ≤ 24 par vallée, toutes sources comprises) =====

function DayLightingRules.Allowance(budget: number, othersOn: number): number
	if not finite(budget) or not finite(othersOn) then
		return 0
	end
	return math.max(0, math.floor(budget) - math.max(0, math.floor(othersOn)))
end

-- Indique pour chaque candidat s'il s'allume : ceux qui le veulent, les plus proches d'abord, `allowance` au plus.
function DayLightingRules.PickLights(candidates: { LightCandidate }, allowance: number): { boolean }
	local out: { boolean } = table.create(#candidates, false)
	local order: { number } = {}
	for index, candidate in candidates do
		if candidate.wanted and finite(candidate.distance) then
			table.insert(order, index)
		end
	end
	table.sort(order, function(a: number, b: number): boolean
		local da, db = candidates[a].distance, candidates[b].distance
		if da ~= db then
			return da < db
		end
		return a < b
	end)
	local room = if finite(allowance) then math.max(0, math.floor(allowance)) else 0
	for rank, index in order do
		if rank > room then
			break
		end
		out[index] = true
	end
	return out
end

-- ===== Mode bas (Paramètres existants, SETTINGS_SPEC §2) =====

-- Bas : Mode performance, préréglage Bas, préréglage Proposé quand le niveau Roblox est bas (1 à 3), ou Personnalisé
-- sans effets d'image (graphics.post = None). Sinon complet (PS5 en Automatique -> Moyen -> complet).
function DayLightingRules.Level(settings: Settings, quality: number?): LevelName
	if settings.perf then
		return "Low"
	end
	local preset = settings.preset
	if preset == Enums.Preset.Proposed then
		preset = DistantViewRules.SuggestedPreset(quality)
	end
	if preset == Enums.Preset.Low then
		return "Low"
	end
	if preset == Enums.Preset.Custom and settings.graphics.post == Enums.Post.None then
		return "Low"
	end
	return "Full"
end

-- Play du 2026-12-10 : nuit vers 2 min de jeu sur une partie neuve (horloge commune du serveur, 15 min de jour). Tant
-- que l'accueil n'est pas fini (WelcomeOver), la lumière MONTRÉE reste dans la journée (première impression) :
-- l'heure du cycle si elle est dans [From, To], sinon le bord le plus proche dans le sens du temps (après To et
-- jusqu'à minuit : To ; après minuit et avant From : From). Le serveur garde son horloge (rien n'est décidé ici) ; à la
-- fin de l'accueil, l'écart est un saut fondu (IsJump, TransitionSeconds). NaN : From.
function DayLightingRules.WelcomeClock(clock: number, welcomeOver: unknown, config: Config?): number
	if welcomeOver == true then
		return clock
	end
	local window = (config or DayLighting).WelcomeDay
	if clock ~= clock then
		return window.From
	end
	local c = clock % 24
	if c >= window.From and c <= window.To then
		return c
	end
	return if c > window.To then window.To else window.From
end

return table.freeze(DayLightingRules)
