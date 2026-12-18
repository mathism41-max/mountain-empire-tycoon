--!strict
-- ChestArenaRules : règles PURES de l'arène 3D d'ouverture des coffres (DEC-133 ; mise en scène DEC-188 et DEC-189) : déroulé par rareté (chute, tension, montée des couleurs, fausse fin, sommet au-dessus des nuages et portes, faux bug), versions enchaînée (lot) et « Passer », calage du son de l'objet sur son impact mesuré, repères ponctuels (sons, vibrations, particules), couleur, lumière et baisse de lumière de la grotte, compteur « 1 sur X » (chances affichées du coffre), choix d'une porte, pose du coffre, caméra, peau du coffre acheté (balayage du couvercle, mise à l'échelle de sécurité, recul de CameraChest, teintes) et sa brillance. Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance (seulement des valeurs : CFrame, Vector3, Color3, Random, Enum). Appelé par
-- client/Controllers/ChestArenaController et client/ChestArena/* ; testé par tests/unit/ChestArena.spec.
-- Le RÉSULTAT vient du serveur : ces règles ne tirent jamais l'objet gagné, seulement la mise en scène. La montée
-- s'arrête toujours à la rareté gagnée ; la porte choisie ne change rien à l'objet.

local Catalog = require(script.Parent.Parent.Config.Catalog)
local ChestArena = require(script.Parent.Parent.Config.ChestArena)
local ChestArenaMotion = require(script.Parent.Parent.Config.ChestArenaMotion)
local ChestRules = require(script.Parent.ChestRules)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local LaunchPool = require(script.Parent.LaunchPool)
local Rarities = require(script.Parent.Parent.Config.Rarities)
local Types = require(script.Parent.Parent.Types.ChestArena)

type ArenaLook = Types.ArenaLook
type ArenaPhase = Types.ArenaPhase
type ArenaRequest = Types.ArenaRequest
type BurstSoundPlan = Types.BurstSoundPlan
type CounterState = Types.CounterState
type Palier = Types.Palier
type PhaseSpan = Types.PhaseSpan
type Timeline = Types.Timeline
type TrunkTimes = Types.TrunkTimes

export type TimelineOptions = {
	fast: boolean?, -- « Ouverture rapide » : version enchaînée
	short: boolean?, -- « Cinématiques courtes » : version enchaînée
	chain: boolean?, -- coffre d'un lot
	first: boolean?, -- premier coffre du lot (écran noir raccourci) ; sinon le coffre redescend (Swap)
	reduced: boolean?, -- ignoré (« Réduire les mouvements » garde l'horaire, sans secousse : contrôleur)
}

export type Pose = { px: number, py: number, pz: number, rx: number, ry: number, rz: number, lid: number }

-- Repère ponctuel du déroulé (son, vibration, particules) : `at` en secondes de la scène ; `index` : n° du tremblement
-- ou du palier ; `rarity` : couleur du palier.
export type TimedEvent = { at: number, name: string, index: number?, rarity: string? }

-- Chances « 1 sur X » d'un coffre : une valeur par palier (croissantes), et la vraie chance de l'objet.
-- `paliers` : vraie chance de la rareté de chaque palier (2026-12-18 : le compteur nomme le palier ATTEINT, jamais la
-- rareté d'après, qui promettait plus que l'objet) ; `final` : vraie chance de l'objet.
-- base : chance de l'objet toutes versions ; final : chance de l'objet EXACT (version comprise) ; variant : version
-- tirée quand elle change le chiffre (palier de la version, juste avant la révélation).
export type CounterValues = {
	paliers: { number },
	base: number,
	final: number,
	variant: string?,
}

local INF = math.huge
local TAU = 2 * math.pi
local LID_OPEN = ChestArenaMotion.LidOpenDeg
local OPEN_SPAN = 0.3 -- phase « Open » : le couvercle saute, éclats ; puis « Rise »
local DOOR_LATE = 0.05 -- s : un choix arrivé moins de 50 ms avant l'ouverture automatique ne la décale plus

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

local function window(t: number, a: number, b: number): number
	return math.clamp((t - a) / math.max(b - a, 1e-6), 0, 1)
end

ChestArenaRules.Window = window

-- ===== Raretés =====

function ChestArenaRules.Rank(rarity: string?): number
	return if rarity ~= nil then RANK[rarity] or 0 else 0
end

function ChestArenaRules.IsRarity(rarity: unknown): boolean
	return typeof(rarity) == "string" and RANK[rarity] ~= nil
end

-- Horaire de la rareté (Config.Story), Commun par défaut.
function ChestArenaRules.StoryFor(rarity: string?): ChestArena.StorySpec
	return (if rarity then ChestArena.Story[rarity] else nil) or ChestArena.Story.Common
end

-- Paliers montés jusqu'à la rareté gagnée (jamais au-dessus).
function ChestArenaRules.ClimbOf(rarity: string?): { string }
	return (if rarity then ChestArena.Climb[rarity] else nil) or ChestArena.Climb.Common
end

-- Mouvements de l'Art par rareté (Config/ChestArenaMotion) : gardés pour le jour où l'Art livre un clip commun.
function ChestArenaRules.MotionFor(rarity: string?): ChestArenaMotion.RarityMotion
	return (if rarity then ChestArenaMotion.ByRarity[rarity] else nil) or ChestArenaMotion.ByRarity.Common
end

-- ===== Son de l'objet =====

-- Le son démarre `impact` s avant l'ouverture pour que son impact tombe pile dessus ; s'il devait démarrer avant
-- `notBefore` (rareté pas encore connue à l'écran), il démarre à `notBefore`, lu plus loin dans le fichier.
function ChestArenaRules.BurstSound(rarity: string, openAt: number, notBefore: number): BurstSoundPlan
	local key = ChestArena.BurstSoundFor[rarity] or ChestArena.BurstSoundFor.Common
	local spec = ChestArena.BurstSounds[key]
	local impact = if spec then spec.impact else 0
	local startAt = openAt - impact
	local timePosition = 0
	if startAt < notBefore then
		timePosition = math.min(notBefore - startAt, impact)
		startAt = openAt - impact + timePosition
	end
	return { key = key, startAt = startAt, timePosition = timePosition, impact = impact }
end

-- ===== Déroulé =====

local function trunkWith(base: TrunkTimes, lid: number): TrunkTimes
	local out = table.clone(base) :: TrunkTimes
	out.lid = lid
	out.squash = if lid < INF then lid - 0.12 else INF
	return out
end

local function blank(rarity: string, mode: Types.TimelineMode, trunk: TrunkTimes, paliers: { Palier }): Timeline
	local first = paliers[1]
	local last = paliers[#paliers]
	return {
		rarity = rarity :: any,
		mode = mode,
		sequence = "A",
		phases = {},
		trunk = trunk,
		paliers = paliers,
		tensionEnd = if first then first.start else trunk.impact,
		climbEnd = if last then last.start else trunk.impact,
		falseEnd = INF,
		falseEndUntil = INF,
		shatterAt = INF,
		summitAt = INF,
		doorsAt = INF,
		doorPick = INF,
		bugAt = INF,
		blackAt = INF,
		openAt = INF,
		riseEnd = INF,
		revealAt = INF,
		total = INF,
		sound = { key = "", startAt = INF, timePosition = 0, impact = 0 },
		fast = mode == "Chain",
	}
end

-- Phases dans l'ordre, sans trou ; la révélation dure `hold`.
local function phasesOf(tl: Timeline, hold: number): { PhaseSpan }
	local tr = tl.trunk
	local bounds: { { any } } = {}
	local function add(phase: ArenaPhase, at: number)
		if at < INF then
			table.insert(bounds, { phase, at })
		end
	end
	if tl.mode == "Skip" then
		add("Open", 0)
		add("Rise", math.min(OPEN_SPAN / 2, tl.riseEnd))
	else
		add(if tr.swap > 0 then "Swap" else "Enter", 0)
		add("Land", tr.dropStart)
		add("Tension", tr.impact)
		if tl.mode == "Bug" then
			add("Glitch", tl.bugAt)
			add("Blackout", tl.blackAt)
		else
			add("Climb", tl.tensionEnd)
			add("FalseEnd", tl.falseEnd)
			add("Surge", tl.falseEndUntil)
			add("Shatter", tl.shatterAt)
			add("Summit", tl.summitAt)
			add("Doors", tl.doorsAt)
		end
		add("Open", tl.openAt)
		add("Rise", math.min(tl.openAt + OPEN_SPAN, tl.riseEnd))
	end
	local phases: { PhaseSpan } = {}
	for index, entry in bounds do
		local start = entry[2] :: number
		local nextStart = if index < #bounds then bounds[index + 1][2] :: number else tl.revealAt
		if nextStart - start > 1e-9 then
			table.insert(phases, { phase = entry[1] :: ArenaPhase, start = start, duration = nextStart - start })
		end
	end
	table.insert(phases, { phase = "Reveal", start = tl.revealAt, duration = hold })
	return phases
end

local function finish(tl: Timeline, hold: number, notBefore: number): Timeline
	tl.phases = phasesOf(tl, hold)
	tl.total = tl.revealAt + hold
	tl.sound = ChestArenaRules.BurstSound(tl.rarity, tl.openAt, notBefore)
	return tl
end

local function rarityOr(rarity: string?): string
	return if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
end

-- Coffre d'un lot, « Ouverture rapide » ou « Cinématiques courtes » (3 s par coffre, objet lisible Chain.hold s) :
-- palier Commun, puis directement la rareté gagnée. `first` : écran noir raccourci ; sinon le coffre redescend (Swap).
function ChestArenaRules.ChainTimeline(rarity: string?, first: boolean?): Timeline
	local id = rarityOr(rarity)
	local c = ChestArena.Chain
	local trunk = trunkWith(if first == false then c.next else c.first, c.open)
	local paliers: { Palier } = { { rarity = "Common" :: any, start = c.paliers[1], hold = 0 } }
	if id ~= "Common" then
		table.insert(paliers, { rarity = id :: any, start = c.paliers[2], hold = 0 })
	end
	local tl = blank(id, "Chain", trunk, paliers)
	tl.openAt = c.open
	tl.riseEnd = c.rise
	tl.revealAt = c.reveal
	return finish(tl, c.hold, tl.climbEnd)
end

-- « Passer » : la fin seule, comptée depuis la fin du fondu (t = 0) : le couvercle saute dans la couleur gagnée, l'objet
-- monte, objet montré à Skip.reveal. Tout ce qui précède est déjà « passé » (instants négatifs, jamais joués).
function ChestArenaRules.SkipTimeline(rarity: string?): Timeline
	local id = rarityOr(rarity)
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
		lid = 0,
	}
	local tl = blank(id, "Skip", trunk, { { rarity = id :: any, start = -3, hold = 0 } })
	tl.openAt = 0
	tl.riseEnd = ChestArena.Skip.rise
	tl.revealAt = ChestArena.Skip.reveal
	return finish(tl, ChestArena.RevealHold, 0)
end

-- Faux bug (coffre gratuit seulement) : tout commence pareil, l'image se fige pendant la tension, écran noir, puis la
-- couleur gagnée éclate d'un coup (un seul palier) et l'objet sort.
function ChestArenaRules.BugTimeline(rarity: string?): Timeline
	local id = rarityOr(rarity)
	local f = ChestArena.FakeBug
	local base = ChestArena.Trunk
	local bugAt = base.dropStart + f.at
	local blackAt = bugAt + f.freeze
	local openAt = blackAt + f.black
	local tl = blank(id, "Bug", trunkWith(base, openAt), { { rarity = id :: any, start = openAt, hold = 0 } })
	tl.bugAt = bugAt
	tl.blackAt = blackAt
	tl.openAt = openAt
	tl.riseEnd = openAt + f.rise
	tl.revealAt = openAt + f.reveal
	return finish(tl, ChestArena.RevealHold, openAt)
end

-- Déroulé d'une ouverture (t = 0 : l'appui ; transition comprise). Complet : horaire de Config.Story (séquence A, B ou
-- C), compté depuis la chute (Trunk.dropStart) ; fast / short / chain : ChainTimeline.
function ChestArenaRules.Timeline(rarity: string?, mode: TimelineOptions?): Timeline
	local m: TimelineOptions = mode or {}
	local id = rarityOr(rarity)
	if m.fast == true or m.short == true or m.chain == true then
		return ChestArenaRules.ChainTimeline(id, m.first ~= false)
	end
	local s = ChestArenaRules.StoryFor(id)
	local d = ChestArena.Trunk.dropStart
	local function at(x: number?): number
		return if x then d + x else INF
	end
	local paliers: { Palier } = {}
	for index, r in ChestArenaRules.ClimbOf(id) do
		table.insert(paliers, { rarity = r :: any, start = d + s.paliers[index], hold = s.holds[index] })
	end
	-- 2026-12-18 (retour du créateur : « zéro suspense ») : Divin et Limité ne se montrent qu'à l'ouverture de la porte.
	if s.sequence == "C" and #paliers > 1 then
		paliers[#paliers].secret = true
	end
	local openAt = d + s.open
	-- C : le coffre reste fermé (il s'enfonce dans les nuages quand les portes sortent) ; c'est la porte qui s'ouvre.
	local lid = if s.sequence == "C" then INF else openAt
	local tl = blank(id, "Full", trunkWith(ChestArena.Trunk, lid), paliers)
	tl.sequence = s.sequence
	tl.falseEnd = at(s.falseEnd)
	tl.falseEndUntil = at(s.restart)
	tl.shatterAt = at(s.shatter)
	tl.summitAt = at(s.summit)
	tl.doorsAt = at(s.doors)
	tl.doorPick = at(s.doorPick)
	tl.openAt = openAt
	tl.riseEnd = d + s.rise
	tl.revealAt = d + s.reveal
	return finish(tl, ChestArena.RevealHold, tl.climbEnd)
end

-- Phase en cours à l'instant t et avancement 0..1 dans cette phase.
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
function ChestArenaRules.Events(timeline: Timeline): { TimedEvent }
	local tl = timeline
	local tr = tl.trunk
	local events: { TimedEvent } = {}
	local function add(at: number, name: string, index: number?, rarity: string?)
		if at < INF then
			table.insert(events, { at = at, name = name, index = index, rarity = rarity })
		end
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
		if at < tl.bugAt and at < tl.openAt then
			add(at, "Rattle", index)
		end
	end
	for index, p in tl.paliers do
		if p.hold > 0 then
			add(p.start - p.hold, "Hold", index, p.rarity)
		end
		add(p.start, "Palier", index, ChestArenaRules.ShownRarity(tl, index, p.start))
	end
	if tl.falseEnd < INF then
		local last = tl.paliers[#tl.paliers]
		add(tl.falseEnd, "FalseEnd")
		add(
			tl.falseEndUntil,
			"Restart",
			#tl.paliers,
			if last then ChestArenaRules.ShownRarity(tl, #tl.paliers, tl.falseEndUntil) else nil
		)
	end
	if tl.shatterAt < INF then
		add(tl.shatterAt - ChestArena.Shatter.crackSeconds, "Cracks")
		add(tl.shatterAt, "Shatter")
		add(tl.summitAt, "Summit")
		add(tl.doorsAt, "Doors")
		add(tl.doorPick, "DoorAuto")
	end
	add(tl.bugAt, "Bug")
	add(tl.blackAt, "Black")
	add(tl.sound.startAt, "BurstSound")
	add(tl.openAt, "Open")
	add(tl.riseEnd, "RiseEnd")
	add(tl.revealAt, "Reveal")
	table.sort(events, function(a, b)
		if a.at == b.at then
			return a.name < b.name
		end
		return a.at < b.at
	end)
	return events
end

-- Piste mixée à jouer à l'instant t et position dans cette piste (Config.Tracks). Déroulés courts : seulement l'ouverture.
-- Un choix de porte rapide saute à la porte : sa piste part de son début, celle du sommet s'efface.
function ChestArenaRules.TrackAt(timeline: Timeline, t: number): (("climb" | "summit" | "open")?, number)
	local tl = timeline
	local doors = ChestArenaRules.StoryFor(tl.rarity).sequence == "C"
	if tl.mode == "Full" then
		local first = if doors then tl.shatterAt else tl.openAt
		local last = if doors then tl.doorPick else tl.openAt
		if t < first then
			return "climb", math.max(0, t)
		elseif t < last then
			return "summit", t - first
		end
		return "open", t - last
	end
	if t < tl.openAt then
		return nil, 0
	end
	-- Piste de la porte : elle commence au choix, un peu avant que la porte s'ouvre.
	local story = ChestArenaRules.StoryFor(tl.rarity)
	local lead = if doors and story.doorPick then story.open - story.doorPick else 0
	return "open", t - tl.openAt + lead
end

-- ===== « Passer », faux bug, portes =====

export type SkipState = {
	t: number, -- secondes depuis l'appui (premier coffre) ou depuis le début du coffre (suivants d'un lot)
	first: boolean, -- premier coffre de l'ouverture
	revealed: boolean, -- l'objet de ce coffre est montré
	revealedFor: number, -- depuis combien de secondes (0 si pas montré)
	more: boolean, -- d'autres coffres suivent dans le lot
	mode: Types.TimelineMode,
	locked: boolean?, -- faux bug : on ne passe pas (DEC-188 point 2)
}

-- Que fait un « Passer » ? "Ignore" : trop tôt (avant Skip.availableAt au 1er coffre ; pendant les Chain.hold s de
-- lecture d'un objet du lot), pendant le faux bug, ou déjà en fin ; "Fade" : fondu puis la fin seule ; "Next" : coffre
-- suivant du lot ; "Close" : l'objet du dernier coffre est montré, la scène se ferme.
function ChestArenaRules.SkipAction(state: SkipState): "Ignore" | "Fade" | "Next" | "Close"
	if state.locked == true and not state.revealed then
		return "Ignore"
	end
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

-- Faux bug pour ce coffre ? Seulement si le SERVEUR l'a marqué gratuit (request.free), que le réglage est allumé
-- (Config.FakeBug.enabled, coupé tant que le serveur ne l'envoie pas) et 1 fois sur FakeBug.oneIn (graine). `force` :
-- essai Studio (MET_DebugArena « :bug »).
function ChestArenaRules.ShouldBug(request: ArenaRequest, seed: number, force: boolean?): boolean
	if force == true then
		return true
	end
	local f = ChestArena.FakeBug
	if not f.enabled or request.free ~= true then
		return false
	end
	return Random.new(seed):NextInteger(1, math.max(1, math.floor(f.oneIn))) == 1
end

-- Porte qui s'ouvre seule si le joueur ne choisit pas (graine) : 1..count.
function ChestArenaRules.AutoDoor(seed: number, count: number): number
	return Random.new(seed + 7):NextInteger(1, math.max(1, count))
end

-- Porte voisine (croix gauche / droite) : bornée, sans boucle.
function ChestArenaRules.StepDoor(index: number, delta: number, count: number): number
	return math.clamp(index + (if delta < 0 then -1 elseif delta > 0 then 1 else 0), 1, math.max(1, count))
end

-- Choix possible à l'instant t : les portes sont sorties de la neige, la porte ne s'est pas encore ouverte seule.
function ChestArenaRules.CanPickDoor(timeline: Timeline, t: number): boolean
	return t >= timeline.doorsAt + ChestArena.Summit.doorRise and t < timeline.doorPick - DOOR_LATE
end

-- Choix fait à l'instant t : de combien la scène avance (elle saute à l'ouverture prévue : un choix rapide raccourcit
-- l'attente, jamais la suite). 0 si le choix n'est pas possible.
function ChestArenaRules.DoorJump(timeline: Timeline, t: number): number
	if not ChestArenaRules.CanPickDoor(timeline, t) then
		return 0
	end
	return timeline.doorPick - t
end

-- ===== Montée des couleurs =====

-- Palier atteint à l'instant t (0 = aucun) et avancement 0..1 du passage de couleur (« Réduire les flashs » : plus lent).
function ChestArenaRules.PalierAt(timeline: Timeline, t: number, soft: boolean?): (number, number)
	local index = 0
	for i, p in timeline.paliers do
		if t >= p.start then
			index = i
		end
	end
	if index == 0 then
		return 0, 1
	end
	local c = ChestArena.ClimbLight
	local blend = if soft == true then c.softBlend else c.blend
	return index, math.clamp((t - timeline.paliers[index].start) / math.max(blend, 1e-3), 0, 1)
end

-- Couleur d'une rareté (Divin et Limited : teinte animée à l'instant `clock`, figée si mouvements réduits).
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

-- Rareté MONTRÉE pour le palier `index` à l'instant t (couleur, nom, finition du coffre) : un palier secret garde celle
-- du palier d'avant jusqu'à l'ouverture de la porte. 0 : aucune (nil).
function ChestArenaRules.ShownRarity(timeline: Timeline, index: number, t: number): string?
	local p = timeline.paliers[index]
	if p == nil then
		return nil
	end
	local before = timeline.paliers[index - 1]
	return if p.secret == true and before ~= nil and t < timeline.openAt then before.rarity else p.rarity
end

-- Blanchiment de la grotte qui se fissure (0..1), quand le dernier palier est secret : 0 pour les autres raretés.
function ChestArenaRules.SecretWhite(timeline: Timeline, t: number): number
	local last = timeline.paliers[#timeline.paliers]
	if last == nil or last.secret ~= true or t >= timeline.openAt then
		return 0
	end
	return window(t, timeline.shatterAt - ChestArena.Shatter.crackSeconds, timeline.shatterAt)
end

-- Couleur de la grotte : blanc de glace avant le 1er palier, puis la couleur de chaque palier (fondu court ;
-- « Réduire les flashs » : fondu lent).
function ChestArenaRules.PalierColor(
	timeline: Timeline,
	t: number,
	clock: number,
	soft: boolean?,
	reduced: boolean?
): Color3
	local index, blend = ChestArenaRules.PalierAt(timeline, t, soft)
	if index == 0 then
		return ChestArena.Neutral
	end
	local p = timeline.paliers
	if p[index].secret == true then
		-- Palier secret : la couleur d'avant, puis un blanc de glace neutre quand la grotte se fissure (sommet, portes) ; la
		-- vraie couleur arrive avec l'ouverture de la porte.
		local shown = ChestArenaRules.CycleColor(ChestArenaRules.ShownRarity(timeline, index, t), clock, reduced)
		if t < timeline.openAt then
			return shown:Lerp(
				ChestArena.Neutral,
				ChestArenaRules.Ease("Smooth", ChestArenaRules.SecretWhite(timeline, t))
			)
		end
		local c = ChestArena.ClimbLight
		local opened = window(t, timeline.openAt, timeline.openAt + (if soft == true then c.softBlend else c.blend))
		return ChestArena.Neutral:Lerp(shown, ChestArenaRules.Ease("Smooth", opened))
	end
	local current = ChestArenaRules.CycleColor(p[index].rarity, clock, reduced)
	local previous = if index > 1
		then ChestArenaRules.CycleColor(p[index - 1].rarity, clock, reduced)
		else ChestArena.Neutral
	return previous:Lerp(current, ChestArenaRules.Ease("Smooth", blend))
end

local function levelOf(rarity: string?): number
	local c = ChestArena.ClimbLight
	return math.clamp(c.levelStart + c.levelStep * (ChestArenaRules.Rank(rarity) - 1), 0, 1)
end

local function tintOf(rarity: string?): number
	local c = ChestArena.ClimbLight
	return math.clamp(c.tintStart + c.tintStep * (ChestArenaRules.Rank(rarity) - 1), 0, c.tintMax)
end

-- Niveau de lumière de la grotte (0..1, avant baisse) : sombre pendant la tension (noir autour), plus haut à chaque
-- palier (selon son rang : un palier Mythique est toujours plus lumineux qu'un Rare), puis la lumière monte jusqu'à
-- l'ouverture.
function ChestArenaRules.LightLevel(timeline: Timeline, t: number, soft: boolean?): number
	local c = ChestArena.ClimbLight
	local index, blend = ChestArenaRules.PalierAt(timeline, t, soft)
	if index == 0 then
		return c.dark
	end
	local p = timeline.paliers
	local previous = if index > 1 then levelOf(p[index - 1].rarity) else c.dark
	local level = previous + (levelOf(p[index].rarity) - previous) * ChestArenaRules.Ease("Smooth", blend)
	if timeline.openAt > timeline.climbEnd and timeline.openAt < INF then
		level += c.surge * ChestArenaRules.Ease("InOutSine", window(t, timeline.climbEnd, timeline.openAt))
	end
	return math.clamp(level, 0, 1)
end

-- Part de la couleur du palier dans l'étalonnage et l'ambiance (la couleur domine l'écran) : 0 avant le 1er palier.
function ChestArenaRules.TintLevel(timeline: Timeline, t: number, soft: boolean?): number
	local index, blend = ChestArenaRules.PalierAt(timeline, t, soft)
	if index == 0 then
		return 0
	end
	local p = timeline.paliers
	local previous = if index > 1 then tintOf(p[index - 1].rarity) else 0
	return previous + (tintOf(p[index].rarity) - previous) * ChestArenaRules.Ease("Smooth", blend)
end

-- Baisse des lumières (0 = aucune) : souffle retenu avant un palier, fausse fin (presque noir). « Réduire les flashs » :
-- baisses lentes, et la reprise après la fausse fin remonte en fondu.
function ChestArenaRules.DimLevel(timeline: Timeline, t: number, soft: boolean?): number
	local c = ChestArena.ClimbLight
	local tl = timeline
	if t >= tl.falseEnd and t < tl.falseEndUntil then
		local fade = if soft == true then c.softFalseEndFade else c.falseEndFade
		return c.falseEndDim * ChestArenaRules.Ease("Smooth", (t - tl.falseEnd) / math.max(fade, 1e-3))
	end
	if soft == true and t >= tl.falseEndUntil and t < tl.falseEndUntil + c.softBlend then
		return c.falseEndDim * (1 - ChestArenaRules.Ease("Smooth", (t - tl.falseEndUntil) / c.softBlend))
	end
	local index = ChestArenaRules.PalierAt(tl, t, soft)
	local nextPalier = tl.paliers[index + 1]
	if nextPalier and nextPalier.hold > 0 then
		local from = nextPalier.start - nextPalier.hold
		if t >= from and t < nextPalier.start then
			local fade = if soft == true then nextPalier.hold else math.min(0.12, nextPalier.hold)
			return c.holdDim * ChestArenaRules.Ease("Smooth", (t - from) / math.max(fade, 1e-3))
		end
	end
	return 0
end

-- ===== Compteur « 1 sur X » =====

-- Chances affichées du coffre (sur 10 000) : glace du cadeau du jour, coffre unique au palier de la vallée (DEC-189,
-- ChestRules.TierOdds), sinon le genre (anciens coffres). nil : genre inconnu.
function ChestArenaRules.OddsFor(kind: string?, ice: string?, tier: number?): { [string]: number }?
	if ice == "Epic" then
		return EconomyShop.IceChestEpicOdds
	elseif ice == "Legendary" then
		return EconomyShop.IceChestOdds
	end
	if kind == EconomyShop.SingleChest.Kind then
		return ChestRules.TierOdds(tier) :: any
	end
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec.odds
		end
	end
	return nil
end

-- « 1 sur X » d'une rareté (toute la rareté) ; nil si elle ne sort pas de ce coffre.
function ChestArenaRules.RarityOneIn(odds: { [string]: number }?, rarity: string): number?
	if odds == nil then
		return nil
	end
	local total, weight = 0, 0
	for key, w in odds do
		if typeof(w) == "number" and w > 0 then
			total += w
			if key == rarity then
				weight = w
			end
		end
	end
	if weight <= 0 or total <= 0 then
		return nil
	end
	return total / weight
end

local drawableCounts: { [string]: number }? = nil

-- Objets tirables par rareté (Utilities/LaunchPool, liste de lancement), calculés une fois.
function ChestArenaRules.DrawableCount(rarity: string): number
	local counts = drawableCounts
	if counts == nil then
		local made = LaunchPool.Counts(Catalog.Items)
		drawableCounts = made
		counts = made
	end
	return math.max(1, (counts :: { [string]: number })[rarity] or 1)
end

local function limitedOneIn(kind: string?): number
	local by = EconomyShop.ChestLimitedOneIn :: { [string]: number }
	return (if kind then by[kind] else nil) or by[EconomyShop.SingleChest.Kind] or 25_000
end

-- Vraie chance de l'objet (« 1 sur N ») : donnée par l'appelant (request.oneIn, résultat du serveur), sinon chance de
-- sa rareté × objets tirables de cette rareté (même chance pour chaque objet d'une rareté, ChestOddsRules) ; Limited :
-- EconomyShop.ChestLimitedOneIn du genre. nil : rareté absente des chances affichées.
function ChestArenaRules.ItemOneIn(request: ArenaRequest): number?
	local raw: unknown = request.oneIn
	if typeof(raw) == "number" and raw == raw and raw >= 1 and raw < INF then
		return raw
	end
	local rarity = request.winner.rarity
	if rarity == "Limited" then
		return limitedOneIn(request.kind)
	end
	local odds = ChestArenaRules.OddsFor(request.kind, request.ice, request.tier)
		or ChestArenaRules.OddsFor(EconomyShop.SingleChest.Kind, nil, request.tier)
	local oneIn = ChestArenaRules.RarityOneIn(odds, rarity)
	if oneIn == nil then
		return nil
	end
	return oneIn * ChestArenaRules.DrawableCount(rarity)
end

-- Valeurs du compteur pour un déroulé : une par palier (jamais en baisse : un palier absent des chances garde la
-- valeur d'avant), puis la vraie chance de l'objet (au moins la dernière).
function ChestArenaRules.CounterValues(timeline: Timeline, request: ArenaRequest): CounterValues
	local odds = ChestArenaRules.OddsFor(request.kind, request.ice, request.tier)
		or ChestArenaRules.OddsFor(EconomyShop.SingleChest.Kind, nil, request.tier)
	local by = request.oneInBy
	-- Décision du 17/12 : chiffres au niveau de l'OBJET (un objet de la rareté), comme la fenêtre « ? ». Ceux du serveur
	-- d'abord (chances de CETTE ouverture : garantie, palier, sans doublon) ; sinon les chances affichées du coffre.
	-- Table du serveur présente : elle seule fait foi (une rareté absente, ex. sous le plancher d'une garantie due, est
	-- IMPOSSIBLE à cette ouverture : le palier garde la valeur d'avant, jamais les chances affichées du coffre).
	local function objectOneIn(rarity: string): number?
		if by ~= nil then
			local served = by[rarity]
			return if typeof(served) == "number" and served >= 1 then served else nil
		end
		if rarity == "Limited" then
			return limitedOneIn(request.kind)
		end
		local one = ChestArenaRules.RarityOneIn(odds, rarity)
		return if one then one * ChestArenaRules.DrawableCount(rarity) else nil
	end
	local values: { number } = {}
	local previous = 1
	for _, p in timeline.paliers do
		local v = objectOneIn(p.rarity)
		previous = math.max(previous, v or previous)
		table.insert(values, previous)
	end
	local base = objectOneIn(request.winner.rarity) or previous
	local final = ChestArenaRules.ItemOneIn(request) or base
	local variant = request.variant
	local hasVariant = (variant == "Frost" or variant == "DiamondFrost") and final > base
	return {
		paliers = values,
		base = if hasVariant then base else final,
		final = final,
		variant = if hasVariant then variant else nil,
	}
end

local function logLerp(a: number, b: number, k: number): number
	local lo = math.max(a, 1)
	local hi = math.max(b, 1)
	return lo * (hi / lo) ^ math.clamp(k, 0, 1)
end

-- Compteur à l'instant t : caché avant le 1er palier (personne ne devine rien), pendant le changement de monde et le
-- faux bug ; il GRIMPE à chaque palier (Counter.climb s) et se fige pendant la fausse fin ; après l'ouverture (C : quand
-- l'objet est sorti de la porte) il grimpe jusqu'à la vraie chance de l'objet, atteinte à la révélation.
function ChestArenaRules.CounterAt(timeline: Timeline, t: number, values: CounterValues): CounterState
	local tl = timeline
	local index = ChestArenaRules.PalierAt(tl, t)
	if index == 0 then
		return { value = 1, rarity = nil, visible = false, final = false }
	end
	local p = tl.paliers
	local shown = ChestArenaRules.ShownRarity(tl, index, t) :: string
	-- Palier secret : le chiffre reste celui du palier d'avant.
	local current = values.paliers[if shown ~= p[index].rarity then index - 1 else index] or 1
	local from = if tl.sequence == "C" and tl.mode == "Full" then tl.riseEnd else tl.openAt
	-- 2026-12-18 : le 1er palier grimpe depuis 1 (il restait figé) et le dernier finit de grimper avant l'ouverture.
	local previous = if index > 1 then values.paliers[index - 1] or 1 else 1
	local nextStart = if p[index + 1] then p[index + 1].start else from
	local climb = math.min(ChestArena.Counter.climb, (nextStart - p[index].start) * 0.8)
	local value =
		logLerp(previous, current, ChestArenaRules.Ease("OutCubic", (t - p[index].start) / math.max(climb, 1e-3)))
	local climbing: string? = shown
	local progress = ChestArenaRules.Ease("OutCubic", math.clamp((t - p[index].start) / math.max(climb, 1e-3), 0, 1))
	local variant: string? = nil
	if t >= from then
		-- L'objet sort : on quitte le nom du palier pour la vraie chance de l'objet. Version
		-- givrée ou diamant (décision du 17/12) : 1re moitié jusqu'à la chance de l'objet, 2e moitié jusqu'à celle de
		-- l'objet EXACT, le nom de la version écrit devant (dernier palier).
		climbing = nil
		-- 2026-12-18 (retour du créateur) : le compteur retombait d'un coup (« Rare : 1 sur 40 ? » puis « 1 sur 10 »). Il
		-- repart de 1 et grimpe jusqu'à la vraie chance : un nouveau compte, jamais une chute.
		local start = 1
		local k = window(t, from, tl.revealAt)
		progress = ChestArenaRules.Ease("InOutSine", k)
		if values.variant ~= nil then
			if k < 0.5 then
				value = logLerp(start, values.base, ChestArenaRules.Ease("InOutSine", k * 2))
			else
				variant = values.variant
				value = logLerp(values.base, values.final, ChestArenaRules.Ease("InOutSine", k * 2 - 1))
			end
		else
			value = logLerp(start, values.final, ChestArenaRules.Ease("InOutSine", k))
		end
	end
	if t >= tl.revealAt then
		variant = values.variant
	end
	local hidden = (t >= tl.shatterAt and t < tl.riseEnd) or (t >= tl.bugAt and t < tl.openAt)
	return {
		value = if t >= tl.revealAt then values.final else value,
		rarity = shown,
		visible = not hidden,
		final = t >= tl.revealAt,
		climbing = climbing,
		variant = variant,
		progress = progress,
	}
end

-- « 1 sur 1 234 » : entier arrondi, milliers séparés par une espace.
function ChestArenaRules.FormatOneIn(n: number): string
	local texts = ChestArena.Texts
	if typeof(n) ~= "number" or n ~= n or n >= INF then
		return texts.OneInUnknown
	end
	-- Nombres ronds seulement (décision du 17/12 : « 1 sur 1,4 » faisait petit et peu lisible).
	local v = math.max(1, n)
	local digits = tostring(math.floor(v + 0.5))
	local text = ""
	local count = 0
	for k = #digits, 1, -1 do
		text = string.sub(digits, k, k) .. text
		count += 1
		if count % 3 == 0 and k > 1 then
			text = " " .. text
		end
	end
	return (string.gsub(texts.OneIn, "{n}", text))
end

-- Texte du compteur : « Légendaire : 1 sur 375 » pendant la montée (palier atteint), « 1 sur 375 » pour l'objet.
function ChestArenaRules.CounterLabel(state: CounterState): string
	local base = ChestArenaRules.FormatOneIn(state.value)
	local variant = state.variant
	if variant ~= nil then
		-- « Diamant givré : 1 sur 1 200 000 » (décision du 17/12 : palier de la version, chiffre de l'objet exact).
		local texts = ChestArena.Texts
		local name = if variant == "DiamondFrost" then texts.VariantDiamond else texts.VariantFrost
		local text = string.gsub(texts.VariantOneIn, "{variant}", function()
			return name
		end)
		text = string.gsub(text, "{oneIn}", function()
			return base
		end)
		return text
	end
	local climbing = state.climbing
	if climbing == nil then
		return base
	end
	local name: string = climbing
	for _, spec in Rarities.List do
		if spec.id == climbing then
			name = spec.name
			break
		end
	end
	local text = string.gsub(ChestArena.Texts.OneInClimb, "{rarity}", function()
		return name
	end)
	text = string.gsub(text, "{oneIn}", function()
		return base
	end)
	return text
end

-- ===== Mouvements réduits, vibrations, sons =====

-- « Réduire les mouvements » : la caméra change de plan derrière un fondu au noir (0..1) de Config.ReducedCut.fade s de
-- part et d'autre de chaque changement (ouverture, portes) ; jamais de coupe sèche. Hors mode réduit : 0.
function ChestArenaRules.ReducedVeil(timeline: Timeline, t: number, reduced: boolean): number
	if not reduced then
		return 0
	end
	local fade = ChestArena.ReducedCut.fade
	if fade <= 0 then
		return 0
	end
	local level = 0
	for _, at in { timeline.openAt, timeline.doorsAt } do
		if at < INF then
			local x = math.abs(t - at)
			if x < fade then
				level = math.max(level, 1 - ChestArenaRules.Ease("Smooth", x / fade))
			end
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

-- ===== Coffre, objet, caméra =====

-- Pose du coffre à l'instant t (même mouvement pour toutes les raretés) : chute accélérée, tassement à l'impact,
-- tremblements de plus en plus forts (couvercle soulevé d'un cheveu), tassement, couvercle qui saute (rebond Back Out).
-- Lot : l'ancien coffre s'envole d'abord (Swap). reduced : sans secousse ni roulis. `out` : table réutilisée.
function ChestArenaRules.TrunkPose(trunk: TrunkTimes, t: number, reduced: boolean?, out: Pose?): Pose
	local pose: Pose = out or { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0, lid = 0 }
	pose.px, pose.py, pose.pz, pose.rx, pose.ry, pose.rz, pose.lid = 0, 0, 0, 0, 0, 0, 0
	local height = ChestArena.DropHeight
	if trunk.swap > 0 and t < trunk.swap then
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
	local since = t - trunk.impact
	if not calm and since < 0.4 then
		local decay = math.exp(-10 * since)
		pose.py = -0.1 * decay * math.cos(28 * since)
		pose.rx = 1.5 * decay * math.sin(26 * since)
	end
	if not calm then
		local rattles = trunk.rattles
		for index, at in rattles do
			local nextAt = if index < #rattles then rattles[index + 1] else trunk.squash
			local span = math.min(0.18, math.max(0.05, nextAt - at))
			local x = t - at
			if x >= 0 and x < span then
				local env = math.sin(math.pi * x / span)
				local amp = 1.0 * index ^ 0.75
				pose.rz += amp * math.sin(TAU * 16 * x) * env
				pose.py += 0.025 * index * env
				pose.lid += math.min(index - 1, 3) * 2 * env
			end
		end
	end
	if t >= trunk.squash and t < trunk.lid then
		local k = math.clamp((t - trunk.squash) / math.max(trunk.lid - trunk.squash, 1e-6), 0, 1)
		pose.py -= (if calm then 0 else 0.12) * ChestArenaRules.Ease("Smooth", k)
	end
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

-- Petit saut du coffre à chaque palier (plus haut pour les rangs élevés) et lévitation pendant la lumière qui monte
-- (B, C) : hauteur en studs à ajouter à la pose. Mouvements réduits : 0.
function ChestArenaRules.ChestLift(timeline: Timeline, t: number, reduced: boolean?): number
	if reduced == true then
		return 0
	end
	local lift = 0
	for _, p in timeline.paliers do
		local x = t - p.start
		if x >= 0 and x < 0.3 then
			lift += 0.05 * ChestArenaRules.Rank(p.rarity) * math.sin(math.pi * x / 0.3)
		end
	end
	if timeline.sequence ~= "A" and timeline.falseEndUntil < INF and t >= timeline.falseEndUntil then
		local stop = math.min(timeline.openAt, timeline.shatterAt)
		local k = ChestArenaRules.Ease("InOutSine", window(t, timeline.falseEndUntil, stop))
		lift += 0.6 * k + 0.08 * k * math.sin(TAU * t / 1.4)
	end
	return lift
end

-- Montée de l'objet 0..1 (de l'ouverture à `riseEnd`) : sort du coffre (ou de la porte) et ralentit en arrivant.
function ChestArenaRules.RiseAt(timeline: Timeline, t: number): number
	if t < timeline.openAt then
		return 0
	end
	return ChestArenaRules.Ease("OutCubic", window(t, timeline.openAt + 0.05, timeline.riseEnd))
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

-- Point où l'objet est montré : au-dessus du coffre OUVERT (couvercle compris), de Camera.heroLift studs : le coffre
-- sort du cadre, l'objet reste seul.
function ChestArenaRules.HeroPoint(spot: CFrame, metrics: Types.ChestMetrics): Vector3
	return spot.Position + Vector3.new(0, math.max(metrics.top, metrics.size.Y) + ChestArena.Camera.heroLift, 0)
end

-- Œil du gros plan : devant l'objet, du côté de `toward` (repère de l'Art), à `distance` studs à l'horizontale et
-- `below` studs SOUS l'objet (légère contre-plongée).
function ChestArenaRules.HeroEye(item: Vector3, toward: Vector3, distance: number, below: number): Vector3
	local flat = Vector3.new(toward.X - item.X, 0, toward.Z - item.Z)
	local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	return item + dir * distance - Vector3.new(0, below, 0)
end

local function positiveFinite(x: unknown): boolean
	return typeof(x) == "number" and x == x and x > 0 and x < INF
end

-- Taille de l'objet montré (studs) pour qu'il occupe Reveal.ScreenHeight de la hauteur de l'image à cette distance.
function ChestArenaRules.RevealItemSize(distance: number, fovDeg: number): number
	local cfg = ChestArena.Reveal
	if not positiveFinite(distance) or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return ChestArena.ItemSize
	end
	local visible = 2 * distance * math.tan(math.rad(fovDeg) / 2)
	local low = math.min(cfg.MinItemStuds, ChestArena.ItemSize)
	return math.clamp(cfg.ScreenHeight * visible, low, ChestArena.ItemSize)
end

-- Cadrage de l'objet montré : la caméra reste en `eye` et vise un peu sous l'objet (il est un peu au-dessus du centre).
function ChestArenaRules.RevealFrame(eye: Vector3, item: Vector3, fovDeg: number): CFrame
	local distance = (item - eye).Magnitude
	if distance < 1e-3 or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return CFrame.new(eye)
	end
	local straight = CFrame.lookAt(eye, item)
	local drop = ChestArena.Reveal.AboveCenter * 2 * distance * math.tan(math.rad(fovDeg) / 2)
	return CFrame.lookAt(eye, item - straight.UpVector * drop)
end

-- Révélation (lumière d'appoint de la peau, ChestAura) : 0 avant l'ouverture, monte en RevealLight.ramp s.
function ChestArenaRules.RevealLevel(timeline: Timeline, t: number): number
	if t < timeline.openAt then
		return 0
	end
	local ramp = ChestArena.RevealLight.ramp
	if ramp <= 0 then
		return 1
	end
	return ChestArenaRules.Ease("OutCubic", math.clamp((t - timeline.openAt) / ramp, 0, 1))
end

-- Pièce Neon de la peau pendant la révélation : couleur assombrie de RevealLight.neonDim au plus.
function ChestArenaRules.RevealDim(color: Color3, level: number): Color3
	local k = ChestArena.RevealLight.neonDim * math.clamp(level, 0, 1)
	return Color3.new(color.R * (1 - k), color.G * (1 - k), color.B * (1 - k))
end

-- ===== Coffre et grotte =====

-- Rareté du coffre posé : demandée, sinon selon Config.ChestLookFrom (ou `from`). "Common" : toujours le coffre Commun. "Kind" : plancher du coffre de glace,
-- ou Config.KindChest[genre], sinon KindChestDefault : JAMAIS la rareté gagnée (le coffre n'annonce rien).
function ChestArenaRules.ChestRarity(request: ArenaRequest, from: ("Common" | "Winner" | "Kind")?): string
	if ChestArenaRules.IsRarity(request.chestRarity) then
		return request.chestRarity :: string
	end
	local mode = from or ChestArena.ChestLookFrom
	if mode == "Common" then
		return "Common"
	end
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

-- Look de la grotte : demandé, sinon obsidienne pour une peau Limited, sinon glace (même pour un objet Limited).
function ChestArenaRules.Look(request: ArenaRequest, chestRarity: string): ArenaLook
	if request.look == "Ice" or request.look == "Obsidian" then
		return request.look :: ArenaLook
	end
	return if chestRarity == "Limited" then "Obsidian" else "Ice"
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

-- Couleur posée sur les pièces Neon de rareté : même teinte, luminance retenue (le Bloom ne la brûle pas en blanc).
function ChestArenaRules.NeonColor(color: Color3): Color3
	local k = math.clamp(ChestArena.Lighting.RarityNeonScale, 0, 1)
	return Color3.new(color.R * k, color.G * k, color.B * k)
end

-- Contenu d'une face de médaillon (objet sans modèle 3D) : image de l'objet, sinon son icône CONNUE (clé `icon`, puis
-- catégorie), sinon rien (le cœur lumineux teinté de la rareté ; jamais le paquet cadeau générique).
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

-- Particules d'une émission après réglages (effets Réduits, mode performance, Désactivés), plafonnées au budget.
function ChestArenaRules.Budget(count: number, visualEffects: number?, low: boolean?): number
	if visualEffects == 2 or not (count > 0) then
		return 0
	end
	local p = ChestArena.Particles
	local n = count
	if visualEffects == 1 then
		n *= p.reducedFactor
	end
	if low == true then
		n *= p.lowFactor
	end
	return math.clamp(math.floor(n + 0.5), 0, p.maxBurst)
end

-- Étincelles et éclats de l'ouverture (Config.Story.particles), après réglages.
function ChestArenaRules.ParticleCount(rarity: string?, visualEffects: number?, low: boolean?): number
	return ChestArenaRules.Budget(ChestArenaRules.StoryFor(rarity).particles, visualEffects, low)
end

-- ===== Peau du coffre acheté (DEC-160 point 6) : teintes, pose, cadrage, brillance =====

-- Teinte irisée d'une pièce MET_ColorCycle (clé = valeur de l'attribut) : Config.SkinCycles, sinon Config.Cycles ;
-- fondu InOut Sine ; « Réduire les mouvements » : première couleur, figée. nil : clé inconnue.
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
-- = charnière dans le repère du pivot du coffre. Rend la plus grande distance horizontale à l'axe du coffre, le point
-- le plus haut, le plus bas et le plus en arrière (+Z ; repère du pivot, studs).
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
	local reach, top, bottom, back = 0, -INF, INF, -INF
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
-- dans sa place et sous le cadre de la caméra ; sinon le facteur qui l'y ramène (jamais sous minScale).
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

-- Emprise du coffre (caisse fermée et couvercle sur toute son ouverture) dans le repère de son pivot.
function ChestArenaRules.ChestBounds(metrics: Types.ChestMetrics): (Vector3, Vector3)
	local size = metrics.size
	local lo = Vector3.new(-size.X / 2, 0, -size.Z / 2)
	local hi = Vector3.new(size.X / 2, math.max(metrics.top, size.Y), math.max(metrics.back, size.Z / 2))
	return lo, hi
end

-- Vue CameraChest adaptée au coffre posé sur `spot` : même direction de visée que `base`, la caméra vise le centre de
-- l'emprise du coffre et recule jusqu'à ce que ses 8 coins tiennent dans `fill` du demi-champ, au champ le plus serré
-- du plan (Camera.approachFov - lidKick) et au format `aspect` (borné). Jamais plus près que `base`.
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
-- (openRamp ; « Réduire les flashs » : softRamp). Rien pendant la chute ni pendant l'envol d'un lot.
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

-- Débits des couches (particules / s, dans l'ordre de spec.layers) : posé -> ouvert, réglages, plafond de particules
-- vivantes (Config.AuraBudget.maxAlive). « Réduire les mouvements » ou effets Désactivés : aucune particule.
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
	local strength = posed
		* (1 + boost)
		* ChestArenaRules.AuraPulse(glow.period, glow.depth, clock, soft, reducedMotion)
	local fill = math.clamp(1 - (1 - glow.fillTransparency) * posed, glow.fillTransparency, 1)
	local outline = math.clamp(1 - (1 - glow.outlineTransparency) * strength, 0, 1)
	return fill, outline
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
