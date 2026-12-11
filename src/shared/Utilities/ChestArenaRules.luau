--!strict
-- ChestArenaRules : règles PURES de l'arène 3D d'ouverture des coffres (DEC-133) : déroulé et durées par rareté (complet, court, rapide, mouvements réduits), angle d'arrêt de la roue, place qui passe devant la caméra, ordre des objets dans le cercle, leurres, coffre et look de la grotte, lecture des mouvements du coffre, éclair, particules, teintes animées. Propriétaire : lead-luau-developer.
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
type PhaseSpan = Types.PhaseSpan
type RarityTiming = Types.RarityTiming
type SlotEntry = Types.SlotEntry
type Timeline = Types.Timeline
type WheelPlan = Types.WheelPlan

export type TimelineMode = {
	reduced: boolean?,
	fast: boolean?,
	short: boolean?,
	special: number?,
}

export type Pose = { px: number, py: number, pz: number, rx: number, ry: number, rz: number, lid: number }

export type FlashProfile = { peak: number, rise: number, fall: number, white: boolean }

local TAU = 2 * math.pi

local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

local ChestArenaRules = {}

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

function ChestArenaRules.MotionFor(rarity: string?): ChestArenaMotion.RarityMotion
	return (if rarity then ChestArenaMotion.ByRarity[rarity] else nil) or ChestArenaMotion.ByRarity.Common
end

-- ===== Déroulé =====

local ORDER: { ArenaPhase } = { "Enter", "Land", "Idle", "Open", "Rise", "Spin", "Zoom", "Burst", "Special" }

-- Déroulé d'une ouverture. Règles :
-- - complet : durées de Config.Timings ; land et open = durées des mouvements de l'Art ;
-- - short (« Cinématiques courtes ») : phases hors mouvements × ShortFactor ;
-- - reduced (« Réduire les mouvements ») : Config.Reduced, roue immobile (turns = 0), open sans secousses plus vite ;
-- - fast (lot ou « Ouverture rapide », DEC-122) : tout ce qui précède la révélation tient dans
--   FastMaxSeconds - FastRevealHold (mouvements accélérés d'autant), pas d'animation spéciale.
function ChestArenaRules.Timeline(rarity: string?, mode: TimelineMode?): Timeline
	local m: TimelineMode = mode or {}
	local id = if ChestArenaRules.IsRarity(rarity) then rarity :: string else "Common"
	local t = ChestArenaRules.TimingFor(id)
	local motion = ChestArenaRules.MotionFor(id)
	local reduced = m.reduced == true
	local fast = m.fast == true
	local specialRaw = m.special
	local special = 0
	if typeof(specialRaw) == "number" and specialRaw == specialRaw then
		special = math.clamp(specialRaw, 0, ChestArena.SpecialMaxSeconds)
	end
	local durations: { [string]: number }
	local clipSpeed = 1
	local turns = t.turns
	if reduced then
		local r = ChestArena.Reduced
		clipSpeed = r.openSpeed
		turns = 0
		durations = {
			Enter = r.enter,
			Land = r.land,
			Idle = r.idle,
			Open = motion.open.duration / r.openSpeed,
			Rise = r.rise,
			Spin = r.focus,
			Zoom = r.zoom,
			Burst = r.burst,
			Special = math.min(special, 2),
		}
	else
		local k = if m.short == true then ChestArena.ShortFactor else 1
		durations = {
			Enter = t.enter * k,
			Land = motion.land.duration,
			Idle = t.idle * k,
			Open = motion.open.duration,
			Rise = t.rise * k,
			Spin = t.spin * k,
			Zoom = t.zoom * k,
			Burst = t.burst * k,
			Special = special,
		}
	end
	local hold = t.revealHold
	if fast then
		durations.Special = 0
		local before = 0
		for _, phase in ORDER do
			before += durations[phase]
		end
		local budget = ChestArena.FastMaxSeconds - ChestArena.FastRevealHold
		local factor = if before > budget then budget / before else 1
		for _, phase in ORDER do
			durations[phase] *= factor
		end
		clipSpeed /= factor
		hold = ChestArena.FastRevealHold
		if turns > 1 then
			turns -= 1
		end
	end
	local phases: { PhaseSpan } = {}
	local clock = 0
	for _, phase in ORDER do
		local duration = durations[phase]
		if phase ~= "Special" or duration > 0 then
			table.insert(phases, { phase = phase, start = clock, duration = duration })
			clock += duration
		end
	end
	local revealAt = clock
	table.insert(phases, { phase = "Reveal", start = revealAt, duration = hold })
	return {
		rarity = id,
		phases = phases,
		revealAt = revealAt,
		total = revealAt + hold,
		clipSpeed = clipSpeed,
		turns = turns,
		reduced = reduced,
		fast = fast,
	}
end

-- Phase en cours à l'instant t (secondes depuis le début) et avancement 0..1 dans cette phase. Au-delà de la fin :
-- la dernière phase ("Reveal"), avancement 1.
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

-- ===== Roue =====

function ChestArenaRules.SlotAngle(index: number, count: number): number
	return TAU * (index - 1) / count
end

-- Position de la place i dans le repère de RingCenter (roue à l'angle `wheel`, 0 par défaut).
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

-- Courbe de la roue : départ doux, vitesse max au quart, longue décélération (dérivée 20 a (1 - a)^3, nulle aux deux
-- bouts : aucun à-coup).
function ChestArenaRules.WheelEase(alpha: number): number
	local a = math.clamp(alpha, 0, 1)
	return 1 - (1 - a) ^ 4 * (1 + 4 * a)
end

function ChestArenaRules.WheelAngle(plan: WheelPlan, alpha: number): number
	return plan.startAngle + plan.totalAngle * ChestArenaRules.WheelEase(alpha)
end

-- Place qui passe devant la caméra quand la roue est à l'angle `angle` (la plus proche).
function ChestArenaRules.FrontSlot(angle: number, count: number): number
	local step = TAU / count
	local k = math.floor((-angle % TAU) / step + 0.5) % count
	return k + 1
end

-- ===== Objets du cercle =====

-- Chances affichées du coffre ouvert (leurres). Coffre de glace : "Epic" -> IceChestEpicOdds, "Legendary" ->
-- IceChestOdds. Genre inconnu : nil (leurres à chances égales parmi le catalogue de coffre).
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
	-- Répartition gloutonne : à chaque place, un leurre d'une autre rareté que la place précédente, pris dans la
	-- rareté qui a le plus de leurres restants (égalité : le premier dans l'ordre mélangé). Évite deux voisins de
	-- même rareté chaque fois que c'est possible.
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
			local n = remaining[item.rarity]
			if item.rarity ~= previous and n > best then
				best = n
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

-- Rareté du coffre posé au centre : demandée, sinon selon Config.ChestLookFrom (ou `from`) : "Winner" = rareté de
-- l'objet gagné ; "Kind" = plancher du coffre de glace, ou Config.KindChest[genre].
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
		if mapped then
			return mapped
		end
	end
	local winner = request.winner
	return if winner and ChestArenaRules.IsRarity(winner.rarity) then winner.rarity else "Common"
end

-- Look de la grotte : demandé, sinon obsidienne pour un coffre ou un objet Limited (DEC-133 point 6).
function ChestArenaRules.Look(request: ArenaRequest, chestRarity: string): ArenaLook
	if request.look == "Ice" or request.look == "Obsidian" then
		return request.look :: ArenaLook
	end
	local winner = request.winner
	if chestRarity == "Limited" or (winner ~= nil and winner.rarity == "Limited") then
		return "Obsidian"
	end
	return "Ice"
end

-- ===== Look des pièces (attributs de la finition de l'Art) =====

-- Apparence d'une pièce ou d'une lumière dans un look (glace / obsidienne). Champ absent = inchangé.
export type LookState = { color: Color3?, material: Enum.Material?, transparency: number?, reflectance: number? }

-- Couleur d'un attribut de look : Color3 (greybox), ou texte hexadécimal « 1A1622 » / « #1A1622 » (la finition de
-- l'Art, finish_arene_coffres_studio.luau, écrit MET_Obsidian_Color, MET_IceColor et MET_ObsidianColor en texte).
-- Correctif du 2026-12-10 : seule la forme Color3 était lue, l'arène de l'Art restait en glace pour un Limited.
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

-- Look obsidienne d'une pièce d'après ses attributs MET_Obsidian_* (nil si la couleur manque ou est illisible).
-- material : nom d'Enum.Material (texte) ou EnumItem ; inconnu = matière inchangée.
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

-- ===== Mouvements du coffre =====

-- Pose du coffre à l'instant t d'un clip (interpolation linéaire des échantillons à 30 Hz ; boucle pour idle).
-- reduced : secousses et roulis retirés (rx, ry, rz, px, pz à 0 ; py et lid gardés), comme le prévoit la fiche.
-- `out` : table réutilisée (aucune allocation par image).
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

-- Événements d'un clip franchis entre t0 (exclu) et t1 (inclus), dans l'ordre (clip non bouclé).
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

-- Éclair de l'explosion : une montée puis une descente (jamais de clignotement). Réduire les flashs : montée lente,
-- pic bas, jamais blanc (DEC-122).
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

-- Particules de l'explosion : budget de la rareté, × reducedFactor (effets Réduits), 0 (effets Désactivés),
-- × lowFactor (mode performance), au plus maxBurst.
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

-- Teinte animée (Divin arc-en-ciel, Limited caméléon) à l'instant t ; couleur fixe si pas de cycle.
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

-- ===== Cadrage de la révélation (Play du 2026-12-10 : objet gagné trop gros, il cachait le coffre) =====

local function positiveFinite(x: unknown): boolean
	return typeof(x) == "number" and x == x and x > 0 and x < math.huge
end

-- Taille (studs) de l'objet gagné à la révélation : Reveal.ScreenHeight de la hauteur de l'image à `distance` studs de
-- la caméra (champ vertical `fovDeg`), bornée à [Reveal.MinItemStuds, ItemSize]. Entrée invalide : ItemSize.
function ChestArenaRules.RevealItemSize(distance: number, fovDeg: number): number
	local cfg = ChestArena.Reveal
	if not positiveFinite(distance) or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return ChestArena.ItemSize
	end
	local visible = 2 * distance * math.tan(math.rad(fovDeg) / 2)
	local low = math.min(cfg.MinItemStuds, ChestArena.ItemSize)
	return math.clamp(cfg.ScreenHeight * visible, low, ChestArena.ItemSize)
end

-- Caméra de la révélation : à `eye` (repère CameraZoom de l'Art), elle vise un peu SOUS l'objet gagné `item`, qui
-- apparaît Reveal.AboveCenter (part de la hauteur de l'image) au-dessus du centre. Objet sur l'œil : regard inchangé.
function ChestArenaRules.RevealFrame(eye: Vector3, item: Vector3, fovDeg: number): CFrame
	local distance = (item - eye).Magnitude
	if distance < 1e-3 or not positiveFinite(fovDeg) or fovDeg >= 179 then
		return CFrame.new(eye)
	end
	local straight = CFrame.lookAt(eye, item)
	local drop = ChestArena.Reveal.AboveCenter * 2 * distance * math.tan(math.rad(fovDeg) / 2)
	return CFrame.lookAt(eye, item - straight.UpVector * drop)
end

-- Relecture QA 2, S3-14 (2026-12-10) : écriture de `Enabled` d'un effet d'image du monde (ArenaLight.WriteEffect).
-- Pendant l'arène (`holding`), un effet du monde suivi (`tracked`) reste éteint : le souhait est NOTÉ et rendu à la
-- sortie (« Record »), qu'il soit d'allumer OU d'éteindre (une écriture `false` sur un effet déjà éteint ne déclenche
-- aucun signal : elle était perdue). Un effet du monde pas encore suivi est d'abord éteint puis noté (« SilenceRecord ») ;
-- hors arène, ou effet propre de l'arène (`own`) : écriture directe (« Write »).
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
