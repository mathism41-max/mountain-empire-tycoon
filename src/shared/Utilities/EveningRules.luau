--!strict
-- EveningRules : soirs orangés et violets (DEC-105, docs/design/SOIREES.md), calcul PUR : fenêtre du soir dans le cycle, tirage déterministe du soir violet, bonus. Propriétaire : lead-luau-developer.
-- Même résultat sur tous les serveurs (horloge os.time(), repère Config/EconomyAlpha.DayCycle.AnchorOffset) : rien à
-- sauvegarder, aucun intérêt à changer de serveur. Testé : tests/unit/Evenings.spec.
--
-- Tirage du cycle c (rejoué dans l'ordre depuis Config/Evenings.SeedCycle, état neutre) :
--   base(c)   = Hash32(PurpleSalt .. c) % PurpleOneIn == 0              (1 chance sur 6)
--   violet(c) = (orangés d'affilée >= PurpleMaxOrangeRun)               (jamais plus de 8 orangés de suite)
--               ou (base(c) et pas violet(c - 1))                       (jamais deux violets de suite)
-- Le curseur (Cursor) garde l'état après le dernier cycle décidé : avancer d'un cycle coûte un hachage. Le service le
-- garde en mémoire et ne rejoue depuis SeedCycle qu'au démarrage (≈ 72 cycles par jour depuis le 2026-12-01).

local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local Evenings = require(script.Parent.Parent.Config.Evenings)

export type EveningKind = "Orange" | "Purple"
export type Cursor = { cycle: number, purple: boolean, orangeRun: number, prevPurple: boolean }
export type EveningState = {
	kind: EveningKind?, -- nil hors de la fenêtre du soir
	cycle: number,
	startsAt: number, -- début du soir de ce cycle (secondes Unix)
	endsAt: number,
	nextKind: EveningKind, -- soir du cycle en cours s'il n'a pas commencé, sinon du cycle suivant
	nextStartsAt: number,
	announce: boolean, -- soir violet dans moins de AnnounceSeconds (« Le ciel rosit… »)
}

type Config = Evenings.EveningsConfig
type DayConfig = EconomyAlpha.DayCycleConfig

local EveningRules = {}

local TWO32 = 4_294_967_296

-- Produit modulo 2^32 sans perte (a, b < 2^32 ; chaque produit partiel < 2^48, exact en double).
local function mul32(a: number, b: number): number
	local low = b % 65_536
	local high = b // 65_536
	return (a * low + ((a * high) % 65_536) * 65_536) % TWO32
end

-- FNV-1a 32 bits puis mélange final (murmur3 fmix32) : bits bas bien répartis pour le modulo.
function EveningRules.Hash32(text: string): number
	local h = 2_166_136_261
	for index = 1, #text do
		h = bit32.bxor(h, string.byte(text, index))
		h = mul32(h, 16_777_619)
	end
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = mul32(h, 0x85EBCA6B)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = mul32(h, 0xC2B2AE35)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h
end

function EveningRules.BaseRoll(cycle: number, config: Config?): boolean
	local c = config or Evenings
	return EveningRules.Hash32(c.PurpleSalt .. tostring(cycle)) % c.PurpleOneIn == 0
end

-- Curseur neutre : juste avant le 1er cycle rejoué.
function EveningRules.NewCursor(fromCycle: number?, config: Config?): Cursor
	local c = config or Evenings
	return { cycle = (fromCycle or c.SeedCycle) - 1, purple = false, orangeRun = 0, prevPurple = false }
end

-- Décide le cycle suivant le curseur (COPIE renvoyée).
function EveningRules.Step(cursor: Cursor, config: Config?): (Cursor, EveningKind)
	local c = config or Evenings
	local cycle = cursor.cycle + 1
	local purple = false
	if cursor.orangeRun >= c.PurpleMaxOrangeRun then
		purple = true
	elseif EveningRules.BaseRoll(cycle, c) and not (c.PurpleNeverTwice and cursor.purple) then
		purple = true
	end
	local nextCursor: Cursor = {
		cycle = cycle,
		purple = purple,
		orangeRun = if purple then 0 else cursor.orangeRun + 1,
		prevPurple = cursor.purple,
	}
	return nextCursor, if purple then "Purple" else "Orange"
end

-- Soir du cycle `cycle`. `cursor` (facultatif) : état déjà calculé (avancé si cycle > cursor.cycle ; rejoué depuis le
-- début sinon). Renvoie aussi le curseur après ce cycle (à garder pour la prochaine fois). Cycle d'avant SeedCycle :
-- orangé. Garde : au plus MaxReplayCycles cycles rejoués (au-delà, le rejeu part de cycle - MaxReplayCycles).
function EveningRules.KindOf(cycle: number, cursor: Cursor?, config: Config?): (EveningKind, Cursor)
	local c = config or Evenings
	local target = math.floor(cycle)
	if target < c.SeedCycle then
		return "Orange", EveningRules.NewCursor(nil, c)
	end
	-- Déjà décidé par le curseur (cycle courant ou précédent) : aucun rejeu.
	if cursor ~= nil and cursor.cycle == target then
		return if cursor.purple then "Purple" else "Orange", cursor
	elseif cursor ~= nil and cursor.cycle == target + 1 and target >= c.SeedCycle then
		return if cursor.prevPurple then "Purple" else "Orange", cursor
	end
	local current: Cursor
	if cursor ~= nil and cursor.cycle < target and cursor.cycle >= c.SeedCycle - 1 then
		current = cursor
	else
		current = EveningRules.NewCursor(math.max(c.SeedCycle, target - c.MaxReplayCycles), c)
	end
	local kind: EveningKind = "Orange"
	while current.cycle < target do
		current, kind = EveningRules.Step(current, c)
	end
	return kind, current
end

-- Fenêtre du soir du cycle (début, fin en secondes Unix) : FromClock dans le jour, ToClock dans le jour ou la nuit.
local function offsetOf(clock: number, day: DayConfig): number
	if clock >= day.DawnClock and clock <= day.DuskClock then
		return (clock - day.DawnClock) / (day.DuskClock - day.DawnClock) * day.DaySeconds
	end
	local nightHours = 24 - day.DuskClock + day.DawnClock
	local into = (clock - day.DuskClock) % 24
	return day.DaySeconds + into / nightHours * day.NightSeconds
end

function EveningRules.Window(cycle: number, config: Config?, dayConfig: DayConfig?): (number, number)
	local c = config or Evenings
	local day = dayConfig or EconomyAlpha.DayCycle
	local base = day.AnchorOffset + cycle * (day.DaySeconds + day.NightSeconds)
	return base + offsetOf(c.FromClock, day), base + offsetOf(c.ToClock, day)
end

function EveningRules.CycleOf(now: number, dayConfig: DayConfig?): number
	local day = dayConfig or EconomyAlpha.DayCycle
	if now ~= now or now == math.huge or now == -math.huge then
		return 0
	end
	return math.floor((now - day.AnchorOffset) / (day.DaySeconds + day.NightSeconds))
end

-- État à l'instant `now` (et curseur avancé). Le curseur renvoyé couvre au moins le cycle suivant.
function EveningRules.At(now: number, cursor: Cursor?, config: Config?, dayConfig: DayConfig?): (EveningState, Cursor)
	local c = config or Evenings
	local cycle = EveningRules.CycleOf(now, dayConfig)
	local startsAt, endsAt = EveningRules.Window(cycle, c, dayConfig)
	local kindNow, after = EveningRules.KindOf(cycle, cursor, c)
	local nextKind, nextStartsAt
	if now < startsAt then
		nextKind, nextStartsAt = kindNow, startsAt
	else
		local following
		nextKind, following = EveningRules.KindOf(cycle + 1, after, c)
		after = following
		nextStartsAt = EveningRules.Window(cycle + 1, c, dayConfig)
	end
	local inside = now >= startsAt and now < endsAt
	return {
		kind = if inside then kindNow else nil,
		cycle = cycle,
		startsAt = startsAt,
		endsAt = endsAt,
		nextKind = nextKind,
		nextStartsAt = nextStartsAt,
		announce = nextKind == "Purple" and nextStartsAt - now <= c.AnnounceSeconds and nextStartsAt > now,
	},
		after
end

function EveningRules.Bonus(kind: EveningKind?, config: Config?): Evenings.EveningBonus?
	local c = config or Evenings
	if kind == "Orange" then
		return c.Orange
	elseif kind == "Purple" then
		return c.Purple
	end
	return nil
end

function EveningRules.LuckPct(kind: EveningKind?): number
	local bonus = EveningRules.Bonus(kind)
	return if bonus then bonus.LuckPct else 0
end

function EveningRules.SpendFactor(kind: EveningKind?): number
	local bonus = EveningRules.Bonus(kind)
	return if bonus then 1 + bonus.SpendPct / 100 else 1
end

function EveningRules.TipMult(kind: EveningKind?): number
	local bonus = EveningRules.Bonus(kind)
	return if bonus then bonus.TipMult else 1
end

-- Visiteur légendaire au début d'un soir violet : seulement si le dernier date de LegendMinGapSeconds ou plus.
function EveningRules.ShouldCallLegend(kind: EveningKind?, lastLegendAt: number?, now: number, config: Config?): boolean
	local c = config or Evenings
	local bonus = EveningRules.Bonus(kind, c)
	if bonus == nil or not bonus.LegendCall then
		return false
	end
	return lastLegendAt == nil or now - lastLegendAt >= c.LegendMinGapSeconds
end

return table.freeze(EveningRules)
