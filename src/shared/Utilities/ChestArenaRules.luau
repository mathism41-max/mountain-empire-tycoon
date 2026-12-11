--!strict
-- ChestArenaRules : règles PURES de l'arène 3D d'ouverture des coffres (DEC-133, DEC-160 : storyboard validé) : déroulé (tronc commun identique, escalier des couleurs, roue en 3 parties, plongée, explosion, ralenti, séquence spéciale), versions enchaînée (lot), réduite et « Passer », calage du son d'explosion sur son impact mesuré, repères ponctuels (sons, vibrations), pose du coffre, vol des objets, caméra (secousses, arc de la plongée, repli de CameraHero), leurres, coffre et look de la grotte, éclair, particules, teintes animées, peau du coffre acheté (balayage du couvercle, mise à l'échelle de sécurité, recul de CameraChest, teintes nacre et caméléon) et sa brillance (phases, débits plafonnés, aura qui pulse). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance (seulement des valeurs : CFrame, Vector3, Color3, Random, Enum). Appelé par
-- client/Controllers/ChestArenaController et client/ChestArena/* ; testé par tests/unit/ChestArena.spec.
-- Le RÉSULTAT vient du serveur : ces règles ne tirent jamais l'objet gagné, seulement la mise en scène (leurres
-- d'après les chances AFFICHÉES du coffre, sans biais « presque gagné »).
--
-- Repère du cercle (fiche de l'Art) : vu de dessus, la caméra est côté -Z ; la place i (1..N) est à l'angle
-- θi = 2π (i - 1) / N, position RingCenter * CFrame.Angles(0, θi, 0) * (0, 0, -R) ; i = 1 devant la caméra. La roue
-- tourne de φ autour de l'axe vertical de RingCenter : la place i est devant quand θi + φ ≡ 0 (mod 2π).

local Catalog = require(script.Parent.Parent.Config.Catalog)
local ChestArena = require(script.Parent.Parent.Config.ChestArena)
local ChestArenaMotion = require(script.Parent.Parent.Config.ChestArenaMotion)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local LaunchPool = require(script.Parent.LaunchPool)
local Rarities = require(script.Parent.Parent.Config.Rarities)
local Types = require(script.Parent.Parent.Types.ChestArena)

type ArenaItem = Types.ArenaItem
type ArenaLook = Types.ArenaLook
type ArenaPhase = Types.ArenaPhase
type ArenaRequest = Types.ArenaRequest
type BurstSoundPlan = Types.BurstSoundPlan
type ClimbStep = Types.ClimbStep
type PhaseSpan = Types.PhaseSpan
type RarityTiming = Types.RarityTiming
type SlotEntry = Types.SlotEntry
type Timeline = Types.Timeline
type TrunkTimes = Types.TrunkTimes
type WheelPlan = Types.WheelPlan
type WheelProfile = Types.WheelProfile

export type TimelineMode = {
	reduced: boolean?,
	fast: boolean?, -- « Ouverture rapide » : version enchaînée, sans séquence spéciale
	short: boolean?, -- « Cinématiques courtes » : version enchaînée, séquence spéciale raccourcie
	chain: boolean?, -- coffre d'un lot
	first: boolean?, -- premier coffre du lot (écran noir raccourci) ; sinon le coffre redescend (Swap)
	special: number?, -- ignoré (durée fixe par rareté, DEC-160)
}

export type Pose = { px: number, py: number, pz: number, rx: number, ry: number, rz: number, lid: number }

export type FlashProfile = { peak: number, rise: number, fall: number, white: boolean }

-- Repère ponctuel du déroulé (son, vibration, particules) : `at` en secondes de la scène ; `index` : n° du tremblement,
-- de la marche, de l'objet ou de l'éclat ; `rarity` : couleur de la marche.
export type TimedEvent = { at: number, name: string, index: number?, rarity: string? }

-- État de l'escalier à l'instant t : marche courante (0 = lumière neutre), avancement du fondu, baisse des lumières
-- (0..1, souffle retenu) et la marche qui suit (0 = aucune).
export type ClimbState = { step: number, blend: number, dim: number, next: number }

local TAU = 2 * math.pi
local LID_OPEN = ChestArenaMotion.LidOpenDeg

local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

local ChestArenaRules = {}

-- ===== Courbes =====

-- Courbes de la skill motion-design (entrée Out, sortie In, à l'écran InOut Sine, rebond Back Out ≈ 10 %).
function ChestArenaRules.Ease(name: string, x: number): number
	local a = math.clamp(x, 0, 1)
	if name == "OutQuint" then
		return 1 - (1 - a) ^ 5
	elseif name == "OutCubic" then
		return 1 - (1 - a) ^ 3
	elseif name == "InQuad" then
		return a * a
	elseif name == "InOutSine" then
		return -(math.cos(math.pi * a) - 1) / 2
	elseif name == "OutBack" then
		local c1 = 1.70158 -- dépassement ≈ 10 %
		local c3 = c1 + 1
		return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
	elseif name == "Smooth" then
		return a * a * (3 - 2 * a)
	end
	return a
end

-- ===== Raretés =====

function ChestArenaRules.Rank(rarity: string?): number
	return if rarity ~= nil then RANK[rarity] or 0 else 0
end

function ChestArenaRules.IsRarity(rarity: unknown): boolean
	return typeof(rarity) == "string" and RANK[rarity] ~= nil
end

function ChestArenaRules.TimingFor(rarity: string?): RarityTiming
	return (if rarity then ChestArena.Timings[rarity] else nil) or ChestArena.Timings.Common
end

-- Mouvements de l'Art par rareté (Config/ChestArenaMotion). Depuis DEC-160, le tronc commun utilise TrunkPose (même
-- mouvement pour tous) ; gardé pour le jour où l'Art livre un clip commun.
function ChestArenaRules.MotionFor(rarity: string?): ChestArenaMotion.RarityMotion
	return (if rarity then ChestArenaMotion.ByRarity[rarity] else nil) or ChestArenaMotion.ByRarity.Common
end

-- ===== Escalier des couleurs =====

-- Marches jusqu'à la rareté gagnée (version complète) : horaire de Config.Steps, souffle retenu = écart avec la marche
-- précédente. Jamais de marche au-dessus de la rareté gagnée (aucune fausse marche).
function ChestArenaRules.Steps(rarity: string): { ClimbStep }
	local rank = math.max(1, ChestArenaRules.Rank(rarity))
	local out: { ClimbStep } = {}
	local previousEnd = ChestArena.Steps[1].start
	for index = 1, math.min(rank, #ChestArena.Steps) do
		local spec = ChestArena.Steps[index]
		table.insert(out, {
			rarity = spec.rarity :: any,
			start = spec.start,
			duration = spec.duration,
			hold = math.max(0, spec.start - previousEnd),
		})
		previousEnd = spec.start + spec.duration
	end
	return out
end

-- Instant où la rareté devient connue à l'écran : fin de sa marche (la suivante ne vient pas) ; pour la plus haute,
-- début de son long souffle retenu (fin de la marche d'avant). Le son de l'explosion ne démarre jamais avant.
function ChestArenaRules.KnownAt(steps: { ClimbStep }): number
	local count = #steps
	if count == 0 then
		return 0
	end
	local last = steps[count]
	if count >= #ChestArena.Steps and count > 1 then
		local before = steps[count - 1]
		return before.start + before.duration
	end
	return last.start + last.duration
end

-- Plan du son de l'explosion : il démarre `impact` s avant l'explosion pour que l'impact tombe pile dessus ; s'il
-- devait démarrer avant `notBefore`, il démarre à `notBefore`, lu plus loin dans le fichier (timePosition).
function ChestArenaRules.BurstSound(rarity: string, burstAt: number, notBefore: number): BurstSoundPlan
	local key = ChestArena.BurstSoundFor[rarity] or ChestArena.BurstSoundFor.Common
	local spec = ChestArena.BurstSounds[key]
	local impact = if spec then spec.impact else 0
	local startAt = burstAt - impact
	local timePosition = 0
	if startAt < notBefore then
		timePosition = math.min(notBefore - startAt, impact)
		startAt = burstAt - impact + timePosition
	end
	return { key = key, startAt = startAt, timePosition = timePosition, impact = impact }
end

-- ===== Déroulé =====

local function phasesFrom(bounds: { { any } }, revealAt: number, hold: number): { PhaseSpan }
	local phases: { PhaseSpan } = {}
	for index, entry in bounds do
		local phase = entry[1] :: ArenaPhase
		local start = entry[2] :: number
		local nextStart = if index < #bounds then bounds[index + 1][2] :: number else revealAt
		local duration = nextStart - start
		if duration > 1e-9 then
			table.insert(phases, { phase = phase, start = start, duration = duration })
		end
	end
	table.insert(phases, { phase = "Reveal", start = revealAt, duration = hold })
	return phases
end

local function build(
	rarity: string,
	mode: Types.TimelineMode,
	trunk: TrunkTimes,
	steps: { ClimbStep },
	stopAt: number,
	burstAt: number,
	revealAt: number,
	special: number,
	slowmo: number,
	hold: number,
	notBefore: number
): Timeline
	local climbStart = if #steps > 0 then steps[1].start else trunk.climb
	local last = steps[#steps]
	local climbEnd = if last then last.start + last.duration else climbStart
	local specialAt = revealAt - special
	-- Présentation (storyboard du 2026-12-11) : sans séquence spéciale, la fin du ralenti jusqu'à l'objet montré.
	local showcaseAt = revealAt
	if mode == "Full" and special <= 0 then
		local from = burstAt + slowmo
		if revealAt - from >= ChestArena.Showcase.minSeconds - 1e-9 then
			showcaseAt = from
		end
	end
	local first: ArenaPhase = if trunk.swap > 0 then "Swap" else "Enter"
	local idleAt = if #trunk.rattles > 0 then trunk.rattles[1] else trunk.squash
	local bounds: { { any } } = {
		{ first, 0 },
		{ "Land", trunk.dropStart },
		{ "Idle", idleAt },
		{ "Open", trunk.lid },
		{ "Rise", trunk.itemsOut },
		{ "Spin", trunk.wheel },
		{ "Climb", climbStart },
		{ "Settle", climbEnd },
		{ "Zoom", stopAt },
		{ "Burst", burstAt },
	}
	if special > 0 then
		table.insert(bounds, { "Special", specialAt })
	end
	if showcaseAt < revealAt then
		table.insert(bounds, { "Showcase", showcaseAt })
	end
	if mode == "Skip" then
		bounds = { { "Burst", 0 } }
	end
	return {
		rarity = rarity :: any,
		mode = mode,
		phases = phasesFrom(bounds, revealAt, hold),
		trunk = trunk,
		steps = steps,
		climbStart = climbStart,
		climbEnd = climbEnd,
		stopAt = stopAt,
		burstAt = burstAt,
		specialAt = specialAt,
		special = special,
		showcaseAt = showcaseAt,
		slowmo = slowmo,
		revealAt = revealAt,
		total = revealAt + hold,
		sound = ChestArenaRules.BurstSound(rarity, burstAt, notBefore),
		clipSpeed = 1,
		turns = 0,
		reduced = mode == "Reduced",
		fast = mode == "Chain",
	}
end

local function oneStep(rarity: string, start: number, duration: number): { ClimbStep }
	return { { rarity = rarity :: any, start = start, duration = duration, hold = 0 } }
end

-- Coffre d'un lot, « Ouverture rapide » ou « Cinématiques courtes » : 3 s par coffre, révélation comprise (storyboard
-- §5). `first` : écran noir et ligne raccourcis ; sinon le coffre redescend à la place de l'ancien (Swap). Un seul
-- changement de couleur, directement à la rareté gagnée ; pas de ralenti ; séquence spéciale seulement si `special`.
function ChestArenaRules.ChainTimeline(rarity: string?, first: boolean?, special: number?): Timeline
	local id = if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
	local c = ChestArena.Chain
	local trunk = if first == false then c.next else c.first
	local extra = 0
	if typeof(special) == "number" and special == special and ChestArenaRules.TimingFor(id).special > 0 then
		extra = math.clamp(special, 0, c.shortSpecial)
	end
	local steps = oneStep(id, trunk.climb, c.stepSeconds)
	return build(id, "Chain", trunk, steps, c.stop, c.burst, c.reveal + extra, extra, 0, c.hold, trunk.climb)
end

-- « Passer » : déroulé de la fin seule, compté depuis la fin du fondu (t = 0) : explosion courte sans ralenti, objet
-- montré après Config.Skip.burst. Tout ce qui précède est déjà « passé » (instants négatifs) : la grotte est dans
-- son état final (couleur gagnée, obsidienne, roue arrêtée, caméra de la révélation).
function ChestArenaRules.SkipTimeline(rarity: string?): Timeline
	local id = if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
	local past = -10
	local trunk: TrunkTimes = {
		closeStart = past,
		closeEnd = past,
		lineEnd = past,
		openEnd = past,
		swap = 0,
		dropStart = past,
		impact = past,
		rattles = {},
		squash = past,
		lid = past,
		itemsOut = past,
		itemsLand = past,
		itemsDone = past,
		wheel = past,
		climb = past,
	}
	local steps = oneStep(id, -3, 0.1)
	local burst = ChestArena.Skip.burst
	return build(id, "Skip", trunk, steps, -1, 0, burst, 0, 0, ChestArenaRules.TimingFor(id).revealHold, 0)
end

-- Déroulé d'une ouverture (t = 0 : l'appui qui ouvre le coffre ; transition comprise). Règles :
-- - complet : tronc commun de Config.Trunk (0 à 3,6 s, identique pour tous), escalier jusqu'à la rareté gagnée, puis
--   la roue qui ralentit, plongée, explosion, ralenti, et présentation (Commun à Épique) ou séquence spéciale
--   (Légendaire et plus) de Config.Timings ; objet montré à la durée voulue (storyboard du 2026-12-11 : 8 à 15 s) ;
-- - reduced (« Réduire les mouvements ») : Config.Reduced, ≈ 4 s, un seul fondu de couleur, sans ralenti ni spécial ;
-- - fast / short / chain : ChainTimeline (3 s par coffre).
function ChestArenaRules.Timeline(rarity: string?, mode: TimelineMode?): Timeline
	local m: TimelineMode = mode or {}
	local id = if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
	local t = ChestArenaRules.TimingFor(id)
	if m.reduced == true then
		local r = ChestArena.Reduced
		local steps = oneStep(id, r.trunk.climb, r.stepSeconds)
		return build(id, "Reduced", r.trunk, steps, r.stop, r.burst, r.reveal, 0, 0, t.revealHold, r.trunk.climb)
	end
	if m.fast == true or m.short == true or m.chain == true then
		local special = if m.short == true and m.fast ~= true then ChestArena.Chain.shortSpecial else 0
		return ChestArenaRules.ChainTimeline(id, m.first ~= false, special)
	end
	local steps = ChestArenaRules.Steps(id)
	return build(
		id,
		"Full",
		ChestArena.Trunk,
		steps,
		t.stop,
		t.burst,
		t.reveal,
		t.special,
		t.slowmo,
		t.revealHold,
		ChestArenaRules.KnownAt(steps)
	)
end

-- Phase en cours à l'instant t et avancement 0..1 dans cette phase. Avant la première : la première, avancement 0 ;
-- au-delà de la fin : la dernière ("Reveal"), avancement 1.
function ChestArenaRules.PhaseAt(timeline: Timeline, t: number): (PhaseSpan, number)
	local phases = timeline.phases
	for index = #phases, 1, -1 do
		local span = phases[index]
		if t >= span.start or index == 1 then
			local alpha = if span.duration > 0 then math.clamp((t - span.start) / span.duration, 0, 1) else 1
			return span, alpha
		end
	end
	return phases[#phases], 1
end

function ChestArenaRules.SpanOf(timeline: Timeline, phase: ArenaPhase): PhaseSpan?
	for _, span in timeline.phases do
		if span.phase == phase then
			return span
		end
	end
	return nil
end

-- ===== Repères ponctuels =====

-- Repères du déroulé, triés : le contrôleur joue ceux qu'il franchit (instant dans ]précédent, t]). Les instants
-- négatifs (déroulé « Passer ») ne sont jamais joués.
function ChestArenaRules.Events(timeline: Timeline, count: number?): { TimedEvent }
	local tr = timeline.trunk
	local events: { TimedEvent } = {}
	local function add(at: number, name: string, index: number?, rarity: string?)
		table.insert(events, { at = at, name = name, index = index, rarity = rarity })
	end
	if tr.closeEnd > tr.closeStart then
		add(tr.closeStart, "WhooshIn")
		add(tr.closeEnd, "IceCrack")
		add(tr.lineEnd, "CaveIn")
	end
	if tr.swap > 0 then
		add(0, "SwapOut")
	end
	if tr.impact > tr.dropStart then
		add(tr.dropStart, "ChestDrop")
	end
	add(tr.impact, "Impact")
	for index, at in tr.rattles do
		add(at, "Rattle", index)
	end
	add(tr.squash, "Squash")
	add(tr.lid, "LidBurst")
	add(tr.itemsOut, "ItemsOut")
	local n = count or ChestArena.SlotCount
	local stagger = if timeline.mode == "Chain" then ChestArena.Chain.itemStagger else ChestArena.Items.stagger
	local flight = tr.itemsLand - tr.itemsOut
	for index = 1, n do
		add(tr.itemsOut + flight + (index - 1) * stagger, "ItemLand", index)
	end
	add(tr.wheel, "WheelStart")
	for index, step in timeline.steps do
		if step.hold > 0 then
			add(step.start - step.hold, "Hold", index, step.rarity)
		end
		add(step.start, "Step", index, step.rarity)
	end
	add(timeline.climbEnd, "Settle")
	add(timeline.stopAt, "Stop")
	local recipe = ChestArenaRules.TimingFor(timeline.rarity).recipe
	if recipe == "Eclipse" and timeline.mode ~= "Skip" then
		add(timeline.burstAt - 0.2, "Implode")
	end
	add(timeline.burstAt, "Burst")
	local sound = timeline.sound
	add(sound.startAt, "BurstSound")
	local spec = ChestArena.BurstSounds[sound.key]
	if spec then
		for index, hit in spec.hits do
			-- Attaques audibles (après le point de départ dans le fichier), sauf l'impact lui-même (= Burst).
			if hit > sound.timePosition + 1e-6 and math.abs(hit - spec.impact) > 1e-6 then
				add(sound.startAt + hit - sound.timePosition, "SoundHit", index)
			end
		end
	end
	if timeline.special > 0 then
		add(timeline.specialAt, "SpecialIn")
		add(ChestArenaRules.SpecialHitAt(timeline), "SpecialHit")
	end
	if timeline.showcaseAt < timeline.revealAt then
		add(timeline.showcaseAt, "Showcase")
	end
	add(timeline.revealAt, "Reveal")
	table.sort(events, function(a, b)
		if a.at == b.at then
			return a.name < b.name
		end
		return a.at < b.at
	end)
	return events
end

-- ===== « Passer », mouvements réduits, vibrations, sons =====

export type SkipState = {
	t: number, -- secondes depuis l'appui (premier coffre) ou depuis le début du coffre (suivants d'un lot)
	first: boolean, -- premier coffre de l'ouverture
	revealed: boolean, -- l'objet de ce coffre est montré
	revealedFor: number, -- depuis combien de secondes (0 si pas montré)
	more: boolean, -- d'autres coffres suivent dans le lot
	mode: Types.TimelineMode,
}

-- Que fait un « Passer » ? "Ignore" : trop tôt (avant Skip.availableAt au 1er coffre ; ou pendant les 1,2 s de
-- lecture d'un objet du lot), ou déjà en fin ; "Fade" : fondu puis la fin seule ; "Next" : coffre suivant du lot ;
-- "Close" : l'objet du dernier coffre est montré, la scène se ferme.
function ChestArenaRules.SkipAction(state: SkipState): "Ignore" | "Fade" | "Next" | "Close"
	if state.revealed then
		if not state.more then
			return "Close"
		end
		return if state.revealedFor >= ChestArena.Chain.hold - 1e-9 then "Next" else "Ignore"
	end
	if state.first and state.t < ChestArena.Skip.availableAt then
		return "Ignore"
	end
	if state.mode == "Skip" then
		return "Ignore"
	end
	return "Fade"
end

-- « Réduire les mouvements » : la caméra change de plan (coffre -> plan large à la sortie des objets ; plan large ->
-- objet à l'arrêt de la roue) derrière un fondu au noir (0..1) de Config.ReducedCut.fade s de part et d'autre, au lieu
-- d'une coupe sèche. Hors mode réduit : 0.
function ChestArenaRules.ReducedVeil(timeline: Timeline, t: number): number
	if not timeline.reduced then
		return 0
	end
	local fade = ChestArena.ReducedCut.fade
	if fade <= 0 then
		return 0
	end
	local level = 0
	for _, at in { timeline.trunk.itemsOut, timeline.stopAt } do
		local x = math.abs(t - at)
		if x < fade then
			level = math.max(level, 1 - ChestArenaRules.Ease("Smooth", x / fade))
		end
	end
	return level
end

-- Rampe de vibration (impulsions de 100 ms) de Config.HapticRamps[name], recalée sur `seconds` (durée réelle du plan,
-- bornée). Clé inconnue : aucune impulsion.
function ChestArenaRules.HapticRamp(name: string, seconds: number): { ChestArena.Pulse }
	local spec = ChestArena.HapticRamps[name]
	if spec == nil then
		return {}
	end
	local span = if seconds == seconds then math.clamp(seconds, spec.minSeconds, spec.maxSeconds) else spec.minSeconds
	local steps = math.max(1, math.floor(span * 10 + 0.5))
	local out: { ChestArena.Pulse } = {}
	for index = 1, steps do
		local k = if steps > 1 then (index - 1) / (steps - 1) else 1
		local pulse: ChestArena.Pulse = { motor = "Large", intensity = spec.from + (spec.to - spec.from) * k, ms = 100 }
		table.insert(out, pulse)
	end
	return out
end

-- Fichier d'un moment : son propre `id`, sinon celui de son emplacement (Config.SoundSlots) ; "" = silence.
function ChestArenaRules.SoundId(key: string): string
	local spec = ChestArena.Sounds[key]
	if spec == nil then
		return ""
	end
	if spec.id ~= "" then
		return spec.id
	end
	local slotName = spec.slot
	local slot = if slotName then ChestArena.SoundSlots[slotName] else nil
	return if slot then slot.id else ""
end

-- Coup final de la séquence spéciale : 0,5 s avant l'objet montré (arrêt sur image 0,2 s, puis sortie 0,3 s).
function ChestArenaRules.SpecialHitAt(timeline: Timeline): number
	return timeline.revealAt - math.min(0.5, timeline.special * 0.5)
end

-- ===== Escalier : état et couleur =====

function ChestArenaRules.ClimbAt(timeline: Timeline, t: number): ClimbState
	local steps = timeline.steps
	local current = 0
	for index, step in steps do
		if t >= step.start then
			current = index
		end
	end
	local blend = 1
	if current > 0 then
		local step = steps[current]
		blend = math.clamp((t - step.start) / math.max(ChestArena.Climb.blend, 1e-3), 0, 1)
	end
	local dim = 0
	local nextIndex = if current < #steps then current + 1 else 0
	if nextIndex > 0 then
		local nextStep = steps[nextIndex]
		local from = nextStep.start - nextStep.hold
		if nextStep.hold > 0 and t >= from and t < nextStep.start then
			dim = math.clamp((t - from) / math.max(ChestArena.Climb.dimFade, 1e-3), 0, 1)
		end
	end
	return { step = current, blend = blend, dim = dim, next = nextIndex }
end

-- Couleur d'une marche (Divin et Limited : teinte animée à l'instant `clock`).
function ChestArenaRules.StepColor(rarity: string?, clock: number, reducedMotion: boolean?): Color3
	if rarity == nil then
		return ChestArena.Neutral
	end
	return ChestArenaRules.CycleColor(rarity, clock, reducedMotion)
end

-- Couleur de la grotte à l'instant t : blanc de glace avant la 1re marche, puis fondu court vers chaque marche.
-- « Réduire les flashs » : fondu sur toute la marche (aucun saut de luminosité).
function ChestArenaRules.ClimbColor(
	timeline: Timeline,
	t: number,
	clock: number,
	soft: boolean?,
	reduced: boolean?
): Color3
	local state = ChestArenaRules.ClimbAt(timeline, t)
	if state.step == 0 then
		return ChestArena.Neutral
	end
	local steps = timeline.steps
	local step = steps[state.step]
	local current = ChestArenaRules.StepColor(step.rarity, clock, reduced)
	local previous = if state.step > 1
		then ChestArenaRules.StepColor(steps[state.step - 1].rarity, clock, reduced)
		else ChestArena.Neutral
	local k = state.blend
	if soft == true then
		k = math.clamp((t - step.start) / math.max(step.duration, 1e-3), 0, 1)
	end
	return previous:Lerp(current, ChestArenaRules.Ease("Smooth", k))
end

-- Baisse des lumières pendant un souffle retenu (0 = aucune) : -40 %, -60 % avant l'obsidienne ; « Réduire les
-- flashs » : baisse douce et lente.
function ChestArenaRules.DimLevel(timeline: Timeline, t: number, soft: boolean?): number
	local state = ChestArenaRules.ClimbAt(timeline, t)
	if state.next == 0 then
		return 0
	end
	local nextStep = timeline.steps[state.next]
	if nextStep.hold <= 0 or t < nextStep.start - nextStep.hold then
		return 0
	end
	local c = ChestArena.Climb
	if soft == true then
		local k = math.clamp((t - (nextStep.start - nextStep.hold)) / c.reducedDimFade, 0, 1)
		return c.reducedDim * k
	end
	local level = if nextStep.rarity == "Limited" then c.longHoldDim else c.holdDim
	return level * state.dim
end

-- ===== Roue =====

function ChestArenaRules.SlotAngle(index: number, count: number): number
	return TAU * (index - 1) / count
end

function ChestArenaRules.SlotOffset(index: number, count: number, radius: number, wheel: number?): Vector3
	local theta = ChestArenaRules.SlotAngle(index, count) + (wheel or 0)
	return Vector3.new(-radius * math.sin(theta), 0, -radius * math.cos(theta))
end

-- Rotation totale qui amène winIndex devant la caméra après `turns` tours complets, dans le sens `direction`
-- (+1 ou -1), depuis startAngle. La part en plus des tours est dans [0, 2π).
function ChestArenaRules.WheelPlan(
	winIndex: number,
	count: number,
	turns: number,
	direction: number?,
	startAngle: number?
): WheelPlan
	local dir = if direction ~= nil and direction < 0 then -1 else 1
	local start = startAngle or 0
	local target = -ChestArenaRules.SlotAngle(winIndex, count)
	local extra = ((target - start) * dir) % TAU
	if extra > TAU - 1e-9 then
		extra = 0
	end
	return {
		count = count,
		winIndex = winIndex,
		startAngle = start,
		totalAngle = dir * (TAU * math.max(0, math.floor(turns)) + extra),
	}
end

-- Courbe d'un seul élan (ancienne roue) : gardée pour la compatibilité des appelants.
function ChestArenaRules.WheelEase(alpha: number): number
	local a = math.clamp(alpha, 0, 1)
	return 1 - (1 - a) ^ 4 * (1 + 4 * a)
end

function ChestArenaRules.WheelAngle(plan: WheelPlan, alpha: number): number
	return plan.startAngle + plan.totalAngle * ChestArenaRules.WheelEase(alpha)
end

-- Roue en 3 parties : accélère (t0 -> t1, montée linéaire de la vitesse), pleine vitesse (t1 -> t2), ralentit
-- (t2 -> t3, courbe cubique, vitesse nulle à l'arrêt). La vitesse est réglée pour que l'arrêt tombe PILE sur l'objet
-- gagné après un nombre entier de tours proche de Config.Wheel.turnsPerSecond. `static` : roue immobile (mouvements
-- réduits), déjà arrêtée sur l'objet gagné.
function ChestArenaRules.WheelProfile(
	timeline: Timeline,
	winIndex: number,
	count: number,
	direction: number?,
	startAngle: number?,
	static: boolean?
): WheelProfile
	local start = startAngle or 0
	local t0 = timeline.trunk.wheel
	local t1 = math.max(t0, timeline.climbStart)
	local t2 = math.max(t1, timeline.climbEnd)
	local t3 = math.max(t2, timeline.stopAt)
	if static == true or t3 <= t0 then
		local stop = -ChestArenaRules.SlotAngle(winIndex, count)
		return {
			plan = { count = count, winIndex = winIndex, startAngle = stop, totalAngle = 0 },
			t0 = t0,
			t1 = t0,
			t2 = t0,
			t3 = t0,
			omega = 0,
		}
	end
	local dir = if direction ~= nil and direction < 0 then -1 else 1
	local length = (t1 - t0) / 2 + (t2 - t1) + (t3 - t2) / 3
	local base = ChestArenaRules.WheelPlan(winIndex, count, 0, dir, start)
	local extra = math.abs(base.totalAngle)
	local nominal = TAU * ChestArena.Wheel.turnsPerSecond * length
	local turns = math.max(ChestArena.Wheel.minTurns, math.floor((nominal - extra) / TAU + 0.5))
	local plan = ChestArenaRules.WheelPlan(winIndex, count, turns, dir, start)
	local omega = if length > 0 then plan.totalAngle / length else 0
	return { plan = plan, t0 = t0, t1 = t1, t2 = t2, t3 = t3, omega = omega }
end

function ChestArenaRules.WheelAngleAt(profile: WheelProfile, t: number): number
	local plan = profile.plan
	local w = profile.omega
	local a0 = plan.startAngle
	if w == 0 or t <= profile.t0 then
		return if w == 0 then a0 + plan.totalAngle else a0
	end
	if t >= profile.t3 then
		return a0 + plan.totalAngle
	end
	local ta = profile.t1 - profile.t0
	if t < profile.t1 then
		local x = t - profile.t0
		return a0 + w * x * x / (2 * math.max(ta, 1e-6))
	end
	local angle = a0 + w * ta / 2
	if t < profile.t2 then
		return angle + w * (t - profile.t1)
	end
	angle += w * (profile.t2 - profile.t1)
	local td = profile.t3 - profile.t2
	local u = math.clamp((t - profile.t2) / math.max(td, 1e-6), 0, 1)
	return angle + w * td * (1 - (1 - u) ^ 3) / 3
end

-- Vitesse de la roue (rad/s, valeur absolue) : halo, tics, grondement.
function ChestArenaRules.WheelSpeedAt(profile: WheelProfile, t: number): number
	local w = math.abs(profile.omega)
	if w == 0 or t <= profile.t0 or t >= profile.t3 then
		return 0
	end
	if t < profile.t1 then
		return w * (t - profile.t0) / math.max(profile.t1 - profile.t0, 1e-6)
	elseif t < profile.t2 then
		return w
	end
	local u = (t - profile.t2) / math.max(profile.t3 - profile.t2, 1e-6)
	return w * (1 - u) ^ 2
end

-- Place qui passe devant la caméra quand la roue est à l'angle `angle` (la plus proche).
function ChestArenaRules.FrontSlot(angle: number, count: number): number
	local step = TAU / count
	local k = math.floor((-angle % TAU) / step + 0.5) % count
	return k + 1
end

-- ===== Coffre et objets : mouvements procéduraux du tronc commun =====

-- Pose du coffre à l'instant t (même mouvement pour toutes les raretés, storyboard plans 3 à 5) : chute accélérée,
-- tassement à l'impact, 3 tremblements qui accélèrent (couvercle soulevé d'un cheveu), tassement, couvercle qui saute
-- (rebond Back Out), petit saut. Lot : l'ancien coffre s'envole d'abord (Swap). reduced : sans secousse ni roulis.
-- Repli du « mouvement d'ouverture commun » demandé à l'Art. `out` : table réutilisée (aucune allocation par image).
function ChestArenaRules.TrunkPose(trunk: TrunkTimes, t: number, reduced: boolean?, out: Pose?): Pose
	local pose: Pose = out or { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0, lid = 0 }
	pose.px, pose.py, pose.pz, pose.rx, pose.ry, pose.rz, pose.lid = 0, 0, 0, 0, 0, 0, 0
	local height = ChestArena.DropHeight
	if trunk.swap > 0 and t < trunk.swap then
		-- L'ancien coffre (ouvert) s'envole hors du cadre.
		local k = math.clamp(t / trunk.swap, 0, 1)
		pose.py = height * k * k
		pose.lid = LID_OPEN
		return pose
	end
	if t < trunk.dropStart then
		pose.py = if trunk.impact > trunk.dropStart then height else 0
		return pose
	end
	if t < trunk.impact then
		local k = (t - trunk.dropStart) / math.max(trunk.impact - trunk.dropStart, 1e-6)
		pose.py = height * (1 - k * k)
		return pose
	end
	local calm = reduced == true
	-- Tassement de l'impact (amorti).
	local since = t - trunk.impact
	if not calm and since < 0.4 then
		local decay = math.exp(-10 * since)
		pose.py = -0.1 * decay * math.cos(28 * since)
		pose.rx = 1.5 * decay * math.sin(26 * since)
	end
	-- Tremblements : chacun plus fort que le précédent.
	if not calm then
		local rattles = trunk.rattles
		for index, at in rattles do
			local nextAt = if index < #rattles then rattles[index + 1] else trunk.squash
			local span = math.min(0.18, math.max(0.05, nextAt - at))
			local x = t - at
			if x >= 0 and x < span then
				local env = math.sin(math.pi * x / span)
				local amp = 1.2 * index ^ 0.75
				pose.rz += amp * math.sin(TAU * 16 * x) * env
				pose.py += 0.03 * index * env
				pose.lid += (index - 1) * 2.5 * env
			end
		end
	end
	-- Tassement avant l'ouverture (anticipation).
	if t >= trunk.squash and t < trunk.lid then
		local k = math.clamp((t - trunk.squash) / math.max(trunk.lid - trunk.squash, 1e-6), 0, 1)
		pose.py -= (if calm then 0 else 0.12) * ChestArenaRules.Ease("Smooth", k)
	end
	-- Le couvercle saute, le coffre fait un petit saut.
	if t >= trunk.lid then
		local x = t - trunk.lid
		local open = if calm then ChestArenaRules.Ease("Smooth", x / 0.3) else ChestArenaRules.Ease("OutBack", x / 0.12)
		pose.lid = LID_OPEN * open
		if not calm then
			local squash = 0.12 * (1 - math.clamp(x / 0.06, 0, 1))
			pose.py += 0.15 * math.sin(math.pi * math.clamp(x / 0.3, 0, 1)) - squash
		end
	end
	return pose
end

-- Vol de l'objet `index` du coffre vers son socle : avancement 0..1 (nil avant le départ), et échelle du rebond à
-- l'arrivée (Back Out, dépassement ≈ 10 %).
function ChestArenaRules.ItemFlight(trunk: TrunkTimes, index: number, t: number, stagger: number): (number?, number)
	local leave = trunk.itemsOut + (index - 1) * stagger
	if t < leave then
		return nil, 0
	end
	local flight = trunk.itemsLand - trunk.itemsOut
	if flight <= 1e-6 then
		return 1, 1
	end
	local u = math.clamp((t - leave) / flight, 0, 1)
	if u < 1 then
		return u, 0.4 + 0.6 * u
	end
	local after = t - (leave + flight)
	return 1, ChestArenaRules.Ease("OutBack", after / ChestArena.Items.landBounce)
end

-- Position sur un arc (parabole) de `from` à `to`, sommet `arc` studs au-dessus du milieu.
function ChestArenaRules.Arc(from: Vector3, to: Vector3, u: number, arc: number): Vector3
	local k = math.clamp(u, 0, 1)
	return from:Lerp(to, k) + Vector3.new(0, 4 * arc * k * (1 - k), 0)
end

-- ===== Ralenti, secousses, caméra =====

-- Vitesse de l'horloge des effets (1 = normale) : chute à Config.SlowmoScale juste après l'explosion, tenue, puis
-- reprise douce (InOut Sine). Les durées validées restent du temps réel.
function ChestArenaRules.Slowmo(timeline: Timeline, t: number): number
	local s = timeline.slowmo
	local x = t - timeline.burstAt
	if s <= 0 or x < 0 or x >= s then
		return 1
	end
	local low = ChestArena.SlowmoScale
	local fall = math.min(0.06, s * 0.2)
	if x < fall then
		return 1 + (low - 1) * (x / fall)
	end
	local holdUntil = s * 0.5
	if x < holdUntil then
		return low
	end
	return low + (1 - low) * ChestArenaRules.Ease("InOutSine", (x - holdUntil) / (s - holdUntil))
end

-- Secousse (studs, repère de la caméra) : `oscillations` allers-retours sur `duration`, amortie ; 0 hors fenêtre.
function ChestArenaRules.Shake(since: number, duration: number, amplitude: number, oscillations: number): Vector3
	if since < 0 or since >= duration or amplitude <= 0 then
		return Vector3.zero
	end
	local env = (1 - since / duration) ^ 2
	local f = oscillations / duration
	local x = amplitude * env * math.sin(TAU * f * since)
	local y = amplitude * env * 0.7 * math.sin(TAU * f * since * 1.37 + 1.1)
	return Vector3.new(x, y, 0)
end

-- Repli du repère CameraHero (demandé à l'Art) : devant l'objet gagné, du côté du repère de révélation de l'Art
-- (CameraZoom), à `distance` studs à l'horizontale et `below` studs SOUS l'objet (légère contre-plongée).
function ChestArenaRules.HeroEye(item: Vector3, zoomEye: Vector3, distance: number, below: number): Vector3
	local flat = Vector3.new(zoomEye.X - item.X, 0, zoomEye.Z - item.Z)
	local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	return item + dir * distance - Vector3.new(0, below, 0)
end

-- Repère CameraHero de l'Art trop loin de l'objet (gros plan demandé, planche du 2026-12-11) : on garde sa direction
-- et on le ramène à `maxDistance` studs au plus. Œil sur l'objet ou valeur invalide : œil inchangé.
function ChestArenaRules.ClampEye(item: Vector3, eye: Vector3, maxDistance: number): Vector3
	local offset = eye - item
	local distance = offset.Magnitude
	if distance ~= distance or distance <= maxDistance or distance < 1e-3 or not (maxDistance > 0) then
		return eye
	end
	return item + offset.Unit * maxDistance
end

-- Plongée en arc (pas en ligne droite) : de `from` à l'œil `toEye`, sommet `arc` studs au-dessus du milieu ; le
-- regard glisse du point visé au départ vers `aim` ; inclinaison `rollDeg` qui se redresse à l'arrivée.
function ChestArenaRules.DiveFrame(
	from: CFrame,
	toEye: Vector3,
	aim: Vector3,
	alpha: number,
	arc: number,
	rollDeg: number
): CFrame
	local k = math.clamp(alpha, 0, 1)
	local p0 = from.Position
	local mid = p0:Lerp(toEye, 0.5) + Vector3.new(0, arc, 0)
	local a = p0:Lerp(mid, k)
	local b = mid:Lerp(toEye, k)
	local position = a:Lerp(b, k)
	local startAim = p0 + from.LookVector * math.max((aim - p0).Magnitude, 1)
	local look = startAim:Lerp(aim, ChestArenaRules.Ease("Smooth", k))
	if (look - position).Magnitude < 1e-3 then
		return CFrame.new(position)
	end
	return CFrame.lookAt(position, look) * CFrame.Angles(0, 0, math.rad(rollDeg * (1 - k)))
end

-- ===== Objets du cercle =====

function ChestArenaRules.OddsFor(kind: string?, ice: string?): { [string]: number }?
	if ice == "Epic" then
		return EconomyShop.IceChestEpicOdds
	elseif ice == "Legendary" then
		return EconomyShop.IceChestOdds
	end
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec.odds
		end
	end
	return nil
end

-- Objets de coffre (Config/Catalog.Items) qui peuvent sortir de ce coffre, sauf `excludeId` (l'objet gagné). DEC-156 :
-- seulement les objets tirables (Utilities/LaunchPool) : jamais un objet « à venir » ni un objet offert en leurre.
function ChestArenaRules.DecoyPool(odds: { [string]: number }?, excludeId: string?): { ArenaItem }
	local pool: { ArenaItem } = {}
	for _, item in LaunchPool.Drawable(Catalog.Items) do
		local weight = 0
		if odds then
			weight = odds[item.rarity] or 0
		else
			local rank = RANK[item.rarity]
			weight = if rank and Rarities.List[rank].inChests then 1 else 0
		end
		if weight > 0 and item.id ~= excludeId then
			table.insert(pool, { id = item.id, rarity = item.rarity, category = item.category })
		end
	end
	return pool
end

-- `count` leurres : rareté tirée selon les chances affichées (parmi les raretés qui ont encore des objets), puis un
-- objet de cette rareté au hasard, sans répétition. Pool vide : objets sans identifiant (rareté seule). Déterministe
-- pour une graine donnée. Aucun biais vers les raretés au-dessus de l'objet gagné.
function ChestArenaRules.PickDecoys(
	pool: { ArenaItem },
	odds: { [string]: number }?,
	count: number,
	seed: number
): { ArenaItem }
	local rng = Random.new(seed)
	local groups: { [string]: { ArenaItem } } = {}
	for _, item in pool do
		local list = groups[item.rarity]
		if list == nil then
			list = {}
			groups[item.rarity] = list
		end
		table.insert(list, item)
	end
	local function weightOf(rarity: string): number
		if odds then
			local w = odds[rarity]
			return if typeof(w) == "number" and w > 0 then w else 0
		end
		return 1
	end
	local out: { ArenaItem } = {}
	local placeholders = #pool == 0
	for _ = 1, math.max(0, math.floor(count)) do
		local total = 0
		for _, spec in Rarities.List do
			local list = groups[spec.id]
			if placeholders or (list ~= nil and #list > 0) then
				total += weightOf(spec.id)
			end
		end
		if total <= 0 then
			break
		end
		local roll = rng:NextNumber() * total
		local chosen: string? = nil
		for _, spec in Rarities.List do
			local list = groups[spec.id]
			if placeholders or (list ~= nil and #list > 0) then
				local w = weightOf(spec.id)
				if w > 0 then
					chosen = spec.id
					if roll < w then
						break
					end
					roll -= w
				end
			end
		end
		if chosen == nil then
			break
		end
		if placeholders then
			table.insert(out, { rarity = chosen })
		else
			local list = groups[chosen] :: { ArenaItem }
			local pick = rng:NextInteger(1, #list)
			table.insert(out, table.remove(list, pick) :: ArenaItem)
		end
	end
	return out
end

-- Ordre du cercle : `count` places, l'objet gagné à une place tirée entre 2 et count (jamais devant au départ :
-- la roue doit l'amener), les leurres mélangés puis répartis pour que deux voisins n'aient pas la même rareté
-- quand c'est possible. Moins de leurres que de places : les leurres sont répétés ; aucun : rareté de l'objet gagné.
function ChestArenaRules.Layout(
	winner: ArenaItem,
	decoys: { ArenaItem },
	count: number,
	seed: number
): ({ SlotEntry }, number)
	local n = math.max(2, math.floor(count))
	local rng = Random.new(seed)
	local list: { ArenaItem } = {}
	for index = 1, n - 1 do
		if #decoys > 0 then
			table.insert(list, decoys[(index - 1) % #decoys + 1])
		else
			table.insert(list, { rarity = winner.rarity })
		end
	end
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	local spread: { ArenaItem } = {}
	local previous: string? = nil
	while #list > 0 do
		local remaining: { [string]: number } = {}
		for _, item in list do
			remaining[item.rarity] = (remaining[item.rarity] or 0) + 1
		end
		local take = 1
		local best = -1
		for k, item in list do
			local n2 = remaining[item.rarity]
			if item.rarity ~= previous and n2 > best then
				best = n2
				take = k
			end
		end
		local item = table.remove(list, take) :: ArenaItem
		table.insert(spread, item)
		previous = item.rarity
	end
	local winIndex = rng:NextInteger(2, n)
	local slots: { SlotEntry } = {}
	local d = 0
	for index = 1, n do
		if index == winIndex then
			table.insert(slots, { item = winner, winner = true })
		else
			d += 1
			table.insert(slots, { item = spread[d], winner = false })
		end
	end
	return slots, winIndex
end

-- ===== Coffre et grotte =====

-- Rareté du coffre posé au centre : demandée, sinon selon Config.ChestLookFrom (ou `from`). "Kind" (DEC-160 point 2) :
-- plancher du coffre de glace, ou Config.KindChest[genre], sinon KindChestDefault : JAMAIS la rareté gagnée (le coffre
-- n'annonce rien). "Winner" (ancien réglage) : rareté de l'objet gagné.
function ChestArenaRules.ChestRarity(request: ArenaRequest, from: ("Winner" | "Kind")?): string
	if ChestArenaRules.IsRarity(request.chestRarity) then
		return request.chestRarity :: string
	end
	local mode = from or ChestArena.ChestLookFrom
	if mode == "Kind" then
		if ChestArenaRules.IsRarity(request.ice) then
			return request.ice :: string
		end
		local mapped = if request.kind then ChestArena.KindChest[request.kind] else nil
		return mapped or ChestArena.KindChestDefault
	end
	local winner = request.winner
	return if winner and ChestArenaRules.IsRarity(winner.rarity) then winner.rarity else "Common"
end

-- Look de DÉPART de la grotte : demandé, sinon obsidienne pour un coffre Limited (DEC-133 point 6), sinon glace, même
-- pour un objet Limited (même début pour tous, DEC-160 point 2 : l'obsidienne vient à la 7e marche).
function ChestArenaRules.Look(request: ArenaRequest, chestRarity: string): ArenaLook
	if request.look == "Ice" or request.look == "Obsidian" then
		return request.look :: ArenaLook
	end
	return if chestRarity == "Limited" then "Obsidian" else "Ice"
end

-- Look de FIN : obsidienne si la grotte l'est déjà ou si l'objet gagné est Limited.
function ChestArenaRules.EndLook(request: ArenaRequest, chestRarity: string): ArenaLook
	local winner = request.winner
	if winner ~= nil and winner.rarity == "Limited" then
		return "Obsidian"
	end
	return ChestArenaRules.Look(request, chestRarity)
end

-- ===== Look des pièces (attributs de la finition de l'Art) =====

export type LookState = { color: Color3?, material: Enum.Material?, transparency: number?, reflectance: number? }

function ChestArenaRules.LookColor(value: unknown): Color3?
	if typeof(value) == "Color3" then
		return value :: Color3
	end
	if typeof(value) ~= "string" then
		return nil
	end
	local hex = string.match(value :: string, "^%s*#?(%x%x%x%x%x%x)%s*$")
	if hex == nil then
		return nil
	end
	local ok, color = pcall(Color3.fromHex, hex)
	return if ok then color else nil
end

local function unit(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(value :: number, 0, 1)
end

function ChestArenaRules.LookFromAttributes(
	color: unknown,
	material: unknown,
	transparency: unknown,
	reflectance: unknown
): LookState?
	local c = ChestArenaRules.LookColor(color)
	if c == nil then
		return nil
	end
	local mat: Enum.Material? = nil
	if typeof(material) == "EnumItem" and (material :: any).EnumType == Enum.Material then
		mat = material :: any
	elseif typeof(material) == "string" then
		local ok, item = pcall(function(): any
			return (Enum.Material :: any)[material]
		end)
		if ok and typeof(item) == "EnumItem" then
			mat = item :: any
		end
	end
	return { color = c, material = mat, transparency = unit(transparency), reflectance = unit(reflectance) }
end

-- ===== Mouvements de l'Art (clips) =====

function ChestArenaRules.SampleClip(clip: ChestArenaMotion.Clip, t: number, reduced: boolean?, out: Pose?): Pose
	local pose: Pose = out or { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0, lid = 0 }
	local samples = clip.samples
	local count = #samples
	if count == 0 then
		pose.px, pose.py, pose.pz, pose.rx, pose.ry, pose.rz, pose.lid = 0, 0, 0, 0, 0, 0, 0
		return pose
	end
	local last = samples[count][1]
	local time = t
	if clip.loop and last > 0 then
		time = time % last
	end
	time = math.clamp(time, 0, last)
	local i = math.clamp(math.floor(time * ChestArenaMotion.Fps) + 1, 1, count)
	while i > 1 and samples[i][1] > time do
		i -= 1
	end
	while i < count and samples[i + 1][1] <= time do
		i += 1
	end
	local a = samples[i]
	local b = samples[math.min(i + 1, count)]
	local span = b[1] - a[1]
	local k = if span > 0 then math.clamp((time - a[1]) / span, 0, 1) else 0
	local function lerp(column: number): number
		return a[column] + (b[column] - a[column]) * k
	end
	pose.px, pose.py, pose.pz = lerp(2), lerp(3), lerp(4)
	pose.rx, pose.ry, pose.rz = lerp(5), lerp(6), lerp(7)
	pose.lid = lerp(8)
	if reduced == true then
		pose.px, pose.pz, pose.rx, pose.ry, pose.rz = 0, 0, 0, 0, 0
	end
	return pose
end

function ChestArenaRules.EventsBetween(clip: ChestArenaMotion.Clip, t0: number, t1: number): { string }
	local found: { { name: string, t: number } } = {}
	for name, at in clip.events do
		if at > t0 and at <= t1 then
			table.insert(found, { name = name, t = at })
		end
	end
	table.sort(found, function(x, y)
		return if x.t == y.t then x.name < y.name else x.t < y.t
	end)
	local names: { string } = {}
	for _, entry in found do
		table.insert(names, entry.name)
	end
	return names
end

-- ===== Lumière, particules, teintes =====

function ChestArenaRules.FlashProfile(rarity: string?, reduceFlashes: boolean?): FlashProfile
	local f = ChestArena.Flash
	if reduceFlashes == true then
		return { peak = f.reducedPeak, rise = f.reducedRise, fall = f.reducedFall, white = false }
	end
	local id = if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
	return {
		peak = f.peak[id] or f.peak.Common,
		rise = f.rise,
		fall = f.fall,
		white = ChestArenaRules.Rank(id) >= f.whiteFromRank,
	}
end

function ChestArenaRules.FlashAt(profile: FlashProfile, t: number): number
	if t <= 0 then
		return 0
	end
	local function smooth(x: number): number
		local c = math.clamp(x, 0, 1)
		return c * c * (3 - 2 * c)
	end
	if t < profile.rise then
		return profile.peak * smooth(t / profile.rise)
	end
	local down = t - profile.rise
	if down < profile.fall then
		return profile.peak * (1 - smooth(down / profile.fall))
	end
	return 0
end

-- Planche du 2026-12-11 : le blanc ne domine qu'au flash de l'explosion, quelques images au plus (`since` = secondes
-- depuis l'explosion) ; ensuite l'éclair prend la couleur de la rareté.
function ChestArenaRules.FlashWhite(profile: FlashProfile, since: number): boolean
	return profile.white and since >= 0 and since < ChestArena.Flash.whiteSeconds
end

-- Lumière de rareté retenue (planche du 2026-12-11) : intensité d'origine × part de Config × (1 - souffle retenu).
function ChestArenaRules.RarityLightLevel(base: number, dim: number): number
	return math.max(0, base) * ChestArena.Lighting.RarityLightScale * (1 - math.clamp(dim, 0, 1))
end

-- Couleur posée sur les pièces Neon de rareté : même teinte, luminance retenue (le Bloom ne la brûle pas en blanc).
function ChestArenaRules.NeonColor(color: Color3): Color3
	local k = math.clamp(ChestArena.Lighting.RarityNeonScale, 0, 1)
	return Color3.new(color.R * k, color.G * k, color.B * k)
end

-- Contenu d'une face de médaillon : image de l'objet, sinon son icône CONNUE (clé `icon`, puis catégorie), sinon rien
-- (le cœur lumineux teinté de la rareté se voit à travers la glace ; jamais le paquet cadeau générique).
function ChestArenaRules.MedallionFace(
	item: unknown,
	hasIcon: (string?) -> boolean
): ("Image" | "Icon" | "Core", string?)
	if typeof(item) ~= "table" then
		return "Core", nil
	end
	local image = (item :: any).image
	if typeof(image) == "string" and image ~= "" then
		return "Image", image
	end
	local function usable(key: unknown): boolean
		return typeof(key) == "string" and key ~= "" and key ~= "Gift" and hasIcon(key)
	end
	local icon, category = (item :: any).icon, (item :: any).category
	if usable(icon) then
		return "Icon", icon
	elseif usable(category) then
		return "Icon", category
	end
	return "Core", nil
end

function ChestArenaRules.ParticleCount(rarity: string?, visualEffects: number?, low: boolean?): number
	if visualEffects == 2 then
		return 0
	end
	local p = ChestArena.Particles
	local count = ChestArenaRules.TimingFor(rarity).burstParticles
	if visualEffects == 1 then
		count *= p.reducedFactor
	end
	if low == true then
		count *= p.lowFactor
	end
	return math.clamp(math.floor(count), 0, p.maxBurst)
end

function ChestArenaRules.CycleColor(rarity: string?, t: number, reducedMotion: boolean?): Color3
	local base = (if rarity then ChestArena.RarityGlow[rarity] else nil) or ChestArena.RarityGlow.Common
	local cycle = if rarity then ChestArena.Cycles[rarity] else nil
	if cycle == nil or #cycle.colors == 0 then
		return base
	end
	local colors = cycle.colors
	if reducedMotion == true then
		return colors[1]
	end
	local n = #colors
	local x = ((t % cycle.period) / cycle.period) * n
	local i = math.floor(x) % n + 1
	local j = i % n + 1
	return colors[i]:Lerp(colors[j], x - math.floor(x))
end

-- ===== Peau du coffre acheté (DEC-160 point 6) : teintes, pose, cadrage, brillance =====

-- Teinte irisée d'une pièce MET_ColorCycle (clé = valeur de l'attribut) : Config.SkinCycles, sinon Config.Cycles
-- (anciens coffres) ; fondu InOut Sine d'une couleur à la suivante (effet nacre ou caméléon) ; « Réduire les
-- mouvements » : première couleur, figée. nil : clé inconnue (la pièce garde sa couleur).
function ChestArenaRules.SkinCycleColor(key: unknown, t: number, reducedMotion: boolean?): Color3?
	if typeof(key) ~= "string" then
		return nil
	end
	local cycle = ChestArena.SkinCycles[key] or ChestArena.Cycles[key]
	if cycle == nil or #cycle.colors == 0 then
		return nil
	end
	local colors = cycle.colors
	if reducedMotion == true or #colors == 1 or not (cycle.period > 0) then
		return colors[1]
	end
	local n = #colors
	local x = ((t % cycle.period) / cycle.period) * n
	local i = math.floor(x) % n + 1
	local j = i % n + 1
	return colors[i]:Lerp(colors[j], ChestArenaRules.Ease("InOutSine", x - math.floor(x)))
end

-- Balayage du couvercle : `corners` = coins des pièces du couvercle dans le repère de la charnière AU REPOS ; `hinge`
-- = charnière dans le repère du pivot du coffre. Le couvercle tourne de 0 à `maxDeg` (angle positif : le bord avant
-- se lève, contrat de l'Art) en `steps` pas. Rend la plus grande distance horizontale à l'axe du coffre, le point le
-- plus haut, le plus bas et le plus en arrière (+Z ; repère du pivot, studs).
function ChestArenaRules.LidSweep(
	hinge: CFrame,
	corners: { Vector3 },
	maxDeg: number,
	steps: number
): (number, number, number, number)
	if #corners == 0 then
		return 0, 0, 0, 0
	end
	local n = math.max(1, math.floor(steps))
	local reach, top, bottom, back = 0, -math.huge, math.huge, -math.huge
	for index = 0, n do
		local turned = hinge * CFrame.Angles(math.rad(maxDeg * index / n), 0, 0)
		for _, corner in corners do
			local p = turned:PointToWorldSpace(corner)
			reach = math.max(reach, math.sqrt(p.X * p.X + p.Z * p.Z))
			top = math.max(top, p.Y)
			bottom = math.min(bottom, p.Y)
			back = math.max(back, p.Z)
		end
	end
	return reach, top, bottom, back
end

-- Mise à l'échelle de sécurité (Config.ChestFit) : 1 si le coffre (caisse et couvercle sur toute son ouverture) reste
-- loin des socles du cercle et sous le cadre de la caméra ; sinon le facteur qui l'y ramène (jamais sous minScale).
function ChestArenaRules.ChestFitScale(size: Vector3, reach: number, top: number): number
	local cfg = ChestArena.ChestFit
	local body = math.sqrt((size.X / 2) ^ 2 + (size.Z / 2) ^ 2)
	local r = math.max(reach, body)
	local h = math.max(top, size.Y)
	local k = 1
	if r > cfg.maxReach and r > 0 then
		k = math.min(k, cfg.maxReach / r)
	end
	if h > cfg.maxTop and h > 0 then
		k = math.min(k, cfg.maxTop / h)
	end
	return math.max(cfg.minScale, k)
end

-- Vue CameraChest adaptée au coffre posé sur `spot` (Play du 2026-12-11 : coffre qui remplissait l'image, bas de la
-- caisse coupé). Même direction de visée que `base` ; la caméra vise le CENTRE de l'emprise du coffre (caisse fermée
-- et couvercle sur toute son ouverture, ChestArenaRules.ChestBounds) et recule jusqu'à ce que les 8 coins tiennent
-- dans `fill` du demi-champ, au champ le plus serré du plan (Camera.approachFov - lidKick) et au format `aspect`
-- (borné à Config.ChestFit.minAspect .. maxAspect : une fenêtre plus large que 16:9 est cadrée comme du 16:9).
-- Jamais plus près que `base`, au plus maxPull studs plus loin.
function ChestArenaRules.ChestBounds(metrics: Types.ChestMetrics): (Vector3, Vector3)
	local size = metrics.size
	local lo = Vector3.new(-size.X / 2, 0, -size.Z / 2)
	local hi = Vector3.new(size.X / 2, math.max(metrics.top, size.Y), math.max(metrics.back, size.Z / 2))
	return lo, hi
end

function ChestArenaRules.ChestView(base: CFrame, spot: CFrame, metrics: Types.ChestMetrics, aspect: number?): CFrame
	local cfg = ChestArena.ChestFit
	local cam = ChestArena.Camera
	local lo, hi = ChestArenaRules.ChestBounds(metrics)
	local center = spot:PointToWorldSpace((lo + hi) / 2)
	local corners: { Vector3 } = {}
	for _, x in { lo.X, hi.X } do
		for _, y in { lo.Y, hi.Y } do
			for _, z in { lo.Z, hi.Z } do
				table.insert(corners, spot:PointToWorldSpace(Vector3.new(x, y, z)))
			end
		end
	end
	local ratio = if typeof(aspect) == "number" and aspect == aspect and aspect > 0 then aspect else cfg.maxAspect
	ratio = math.clamp(ratio, cfg.minAspect, cfg.maxAspect)
	local half = math.rad(cam.approachFov - cam.lidKick) / 2
	local tanV = math.tan(half) * cfg.fill
	local tanH = math.tan(half) * ratio * cfg.fill
	local dir = base.LookVector
	local start = (base.Position - center):Dot(-dir)
	start = math.max(start, (base.Position - spot.Position).Magnitude * 0.5)
	local view = CFrame.lookAt(center - dir * start, center)
	local d = start
	while d <= start + cfg.maxPull + 1e-6 do
		view = CFrame.lookAt(center - dir * d, center)
		local fits = true
		for _, c in corners do
			local p = view:PointToObjectSpace(c)
			local depth = -p.Z
			if depth <= 0.1 or math.abs(p.Y) / depth > tanV or math.abs(p.X) / depth > tanH then
				fits = false
				break
			end
		end
		if fits then
			return view
		end
		d += cfg.pullStep
	end
	return view
end

-- Éclat du coffre à l'instant t : `posed` monte après l'impact (Config.AuraBudget.settle), `open` à l'ouverture
-- (openRamp ; « Réduire les flashs » : softRamp, plus douce). Rien pendant la chute ni pendant l'envol d'un lot.
function ChestArenaRules.AuraPhase(trunk: TrunkTimes, t: number, soft: boolean?): Types.AuraPhase
	if trunk.swap > 0 and t < trunk.swap then
		return { posed = 0, open = 0 }
	end
	local b = ChestArena.AuraBudget
	local posed = if t >= trunk.impact
		then ChestArenaRules.Ease("Smooth", (t - trunk.impact) / math.max(b.settle, 1e-3))
		else 0
	local open = 0
	if t >= trunk.lid then
		local ramp = if soft == true then b.softRamp else b.openRamp
		open =
			ChestArenaRules.Ease(if soft == true then "Smooth" else "OutCubic", (t - trunk.lid) / math.max(ramp, 1e-3))
	end
	return { posed = posed, open = open }
end

-- Débits des couches (particules / s, dans l'ordre de spec.layers) : posé -> ouvert, réglages (effets Réduits ×
-- reducedFactor, qualité basse × lowFactor), plafond de particules vivantes (Config.AuraBudget.maxAlive). « Réduire
-- les mouvements » ou effets Désactivés : aucune particule.
function ChestArenaRules.AuraRates(
	spec: ChestArena.AuraSpec,
	phase: Types.AuraPhase,
	visualEffects: number?,
	low: boolean?,
	reducedMotion: boolean?
): { number }
	local rates: { number } = table.create(#spec.layers, 0)
	if reducedMotion == true or visualEffects == 2 or phase.posed <= 0 then
		return rates
	end
	local p = ChestArena.Particles
	local factor = (if visualEffects == 1 then p.reducedFactor else 1) * (if low == true then p.lowFactor else 1)
	local open = math.clamp(phase.open, 0, 1)
	local posed = math.clamp(phase.posed, 0, 1)
	local alive = 0
	for index, l in spec.layers do
		local rate = (l.idle + (l.open - l.idle) * open) * posed * factor
		rates[index] = rate
		alive += rate * (l.lifeMin + l.lifeMax) / 2
	end
	local cap = ChestArena.AuraBudget.maxAlive
	if alive > cap then
		local k = cap / alive
		for index, rate in rates do
			rates[index] = rate * k
		end
	end
	return rates
end

-- Pulsation (InOut Sine) : facteur de 1 - depth à 1 ; « Réduire les flashs » : softDepth de l'amplitude ;
-- « Réduire les mouvements » : 1 (fixe).
function ChestArenaRules.AuraPulse(
	period: number,
	depth: number,
	clock: number,
	soft: boolean?,
	reducedMotion: boolean?
): number
	if reducedMotion == true or not (period > 0) or depth <= 0 then
		return 1
	end
	local d = math.clamp(depth * (if soft == true then ChestArena.AuraBudget.softDepth else 1), 0, 1)
	local wave = 0.5 - 0.5 * math.cos(2 * math.pi * clock / period)
	return 1 - d + d * wave
end

-- Transparences de l'aura (Highlight) : voile, contour. 1 = invisible (avant l'impact).
function ChestArenaRules.AuraGlow(
	glow: ChestArena.AuraGlow,
	phase: Types.AuraPhase,
	clock: number,
	soft: boolean?,
	reducedMotion: boolean?
): (number, number)
	local posed = math.clamp(phase.posed, 0, 1)
	if posed <= 0 then
		return 1, 1
	end
	local b = ChestArena.AuraBudget
	local boost = glow.openBoost * (if soft == true then b.softBoost else 1) * math.clamp(phase.open, 0, 1)
	-- Play du 2026-12-11 (couleurs aplaties) : le VOILE ne dépasse jamais fillTransparency (ni pulsation ni montée
	-- d'ouverture : matières et ferrures restent lisibles) ; seul le CONTOUR pulse et monte à l'ouverture.
	local strength = posed
		* (1 + boost)
		* ChestArenaRules.AuraPulse(glow.period, glow.depth, clock, soft, reducedMotion)
	local fill = math.clamp(1 - (1 - glow.fillTransparency) * posed, glow.fillTransparency, 1)
	local outline = math.clamp(1 - (1 - glow.outlineTransparency) * strength, 0, 1)
	return fill, outline
end

-- ===== Cadrage de la révélation =====

local function positiveFinite(x: unknown): boolean
	return typeof(x) == "number" and x == x and x > 0 and x < math.huge
end

function ChestArenaRules.RevealItemSize(distance: number, fovDeg: number): number
	local cfg = ChestArena.Reveal
	if not positiveFinite(distance) or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return ChestArena.ItemSize
	end
	local visible = 2 * distance * math.tan(math.rad(fovDeg) / 2)
	local low = math.min(cfg.MinItemStuds, ChestArena.ItemSize)
	return math.clamp(cfg.ScreenHeight * visible, low, ChestArena.ItemSize)
end

function ChestArenaRules.RevealFrame(eye: Vector3, item: Vector3, fovDeg: number): CFrame
	local distance = (item - eye).Magnitude
	if distance < 1e-3 or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return CFrame.new(eye)
	end
	local straight = CFrame.lookAt(eye, item)
	local drop = ChestArena.Reveal.AboveCenter * 2 * distance * math.tan(math.rad(fovDeg) / 2)
	return CFrame.lookAt(eye, item - straight.UpVector * drop)
end

-- Part de l'image (-0,5..0,5 de la hauteur ; largeur ramenée au même repère par le format) la plus éloignée du
-- centre parmi les 8 coins de la caisse (socle -> couvercle ouvert, ChestBounds), vue depuis `frame` au champ
-- `fovDeg`. Un coin derrière la caméra : math.huge.
function ChestArenaRules.ChestSpread(
	frame: CFrame,
	spot: CFrame,
	metrics: Types.ChestMetrics,
	fovDeg: number,
	aspect: number
): number
	local lo, hi = ChestArenaRules.ChestBounds(metrics)
	local tanV = math.tan(math.rad(fovDeg) / 2)
	local worst = 0
	for _, x in { lo.X, hi.X } do
		for _, y in { lo.Y, hi.Y } do
			for _, z in { lo.Z, hi.Z } do
				local p = frame:PointToObjectSpace(spot:PointToWorldSpace(Vector3.new(x, y, z)))
				local depth = -p.Z
				if depth <= 0.1 then
					return math.huge
				end
				local v = math.abs(p.Y) / depth / (2 * tanV)
				local h = math.abs(p.X) / depth / (2 * tanV * aspect)
				worst = math.max(worst, v, h)
			end
		end
	end
	return worst
end

-- Œil du gros plan : l'objet garde sa place (RevealFrame : un peu au-dessus du centre, RevealItemSize : même part de
-- l'image), la caisse entière tient dans Reveal.ChestFill de l'image, derrière et sous l'objet. Plus petite distance
-- qui y arrive (Camera.heroDistance au moins), contre-plongée la mieux centrée ; sinon le meilleur essai. Format
-- `aspect` borné à Config.ChestFit.minAspect .. maxAspect (absent : 16:9). Rend (distance, below).
function ChestArenaRules.HeroFit(
	item: Vector3,
	toward: Vector3,
	spot: CFrame,
	metrics: Types.ChestMetrics,
	fovDeg: number,
	aspect: number?
): (number, number)
	local cfg = ChestArena.Reveal
	local cam = ChestArena.Camera
	local fit = ChestArena.ChestFit
	local ratio = if typeof(aspect) == "number" and aspect == aspect and aspect > 0 then aspect else fit.maxAspect
	ratio = math.clamp(ratio, fit.minAspect, fit.maxAspect)
	local limit = cfg.ChestFill / 2
	local bestD, bestB, bestSpread = cam.heroDistance, cam.heroBelow, math.huge
	local maxBelow = math.min(cfg.MaxBelow, item.Y - (spot.Position.Y + cfg.MinEyeAboveSpot))
	local d = cam.heroDistance
	while d <= cfg.MaxDistance + 1e-6 do
		local foundB, foundSpread = nil :: number?, math.huge
		local b = 0
		while b <= math.max(0, maxBelow) + 1e-6 do
			local eye = ChestArenaRules.HeroEye(item, toward, d, b)
			local spread = ChestArenaRules.ChestSpread(
				ChestArenaRules.RevealFrame(eye, item, fovDeg),
				spot,
				metrics,
				fovDeg,
				ratio
			)
			if spread < foundSpread then
				foundB, foundSpread = b, spread
			end
			b += cfg.BelowStep
		end
		if foundB and foundSpread < bestSpread then
			bestD, bestB, bestSpread = d, foundB, foundSpread
		end
		if foundB and foundSpread <= limit then
			return d, foundB
		end
		d += cfg.DistanceStep
	end
	return bestD, bestB
end

-- Révélation : 0 avant l'arrêt de la roue, monte en RevealLight.ramp s (OutCubic), 1 ensuite.
function ChestArenaRules.RevealLevel(timeline: Timeline, t: number): number
	local ramp = ChestArena.RevealLight.ramp
	if t < timeline.stopAt then
		return 0
	end
	if ramp <= 0 then
		return 1
	end
	return ChestArenaRules.Ease("OutCubic", math.clamp((t - timeline.stopAt) / ramp, 0, 1))
end

-- Pièce Neon de la peau pendant la révélation : couleur assombrie de RevealLight.neonDim au plus.
function ChestArenaRules.RevealDim(color: Color3, level: number): Color3
	local k = ChestArena.RevealLight.neonDim * math.clamp(level, 0, 1)
	return Color3.new(color.R * (1 - k), color.G * (1 - k), color.B * (1 - k))
end

function ChestArenaRules.EffectWrite(
	holding: boolean,
	tracked: boolean,
	own: boolean
): "Write" | "Record" | "SilenceRecord"
	if not holding or own then
		return "Write"
	end
	return if tracked then "Record" else "SilenceRecord"
end

return ChestArenaRules
