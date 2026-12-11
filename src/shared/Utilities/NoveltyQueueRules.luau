--!strict
-- NoveltyQueueRules : règles PURES de la file d'attente unique des nouveautés du début (DEC-157 point 5, DEC-158) : une seule à l'écran, une nouveauté rythmée par minute au plus, calme après les grands moments, pause si le joueur est absent ou pendant la réparation et la cinématique, priorités ; plus une simulation du garde-fou « joueur rapide ». Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/NoveltyQueue. Branchement : Controllers/NoveltyQueue (client). Tests : tests/unit/NoveltyQueue.spec.
-- Aucune autorité : affichage seulement, rien n'est envoyé au serveur ; l'argent, les prix et les achats n'y passent
-- jamais (DEC-158).
--
-- Modèle « à la demande » : chaque écran demande (Ask) À CHAQUE TOUR tant qu'il veut montrer sa nouveauté ; la file
-- répond vrai au tour où c'est la sienne (elle est alors « à l'écran »), et l'écran dit quand elle part (Finish). Une
-- demande non renouvelée depuis StaleSeconds est oubliée (la cible a disparu). Entre deux demandes du même instant, la
-- plus prioritaire passe (SettleSeconds : chaque écran a eu le temps de demander), puis la plus ancienne.
-- Les écrans opportunistes (répliques de Marcel) utilisent Peek + Begin : ils ne font jamais la queue.
--
-- API :
--   NoveltyQueueRules.New(): State
--   NoveltyQueueRules.EntryFor(config, id): Entry
--   NoveltyQueueRules.Ask(state, config, id, ctx): boolean       -- demande ; vrai = à l'écran maintenant
--   NoveltyQueueRules.Peek(state, config, id, ctx): boolean      -- passerait maintenant (sans faire la queue)
--   NoveltyQueueRules.Begin(state, config, id, now)              -- à l'écran (après Peek)
--   NoveltyQueueRules.Finish(state, config, id, now)             -- partie de l'écran (calmAfter lancé)
--   NoveltyQueueRules.Withdraw(state, config, id, now)           -- n'est plus voulue (à l'écran : comme Finish)
--   NoveltyQueueRules.Calm(state, config, source, now)           -- calme après un grand moment
--   NoveltyQueueRules.Tick(state, config, now)                   -- demandes périmées, places libérées
--   NoveltyQueueRules.InCalm(state, now): boolean
--   NoveltyQueueRules.Simulate(config, scenario, useQueue): SimResult  -- garde-fou DEC-158 (joueur rapide)

local NoveltyQueueConfig = require(script.Parent.Parent.Config.NoveltyQueue)

export type Config = NoveltyQueueConfig.Config
export type Entry = NoveltyQueueConfig.Entry

export type Request = { since: number, last: number }

export type State = {
	current: string?, -- nouveauté à l'écran
	currentSince: number,
	lastId: string?, -- dernière nouveauté partie de l'écran
	lastEndedAt: number,
	lastPacedAt: number, -- dernière apparition d'une nouveauté rythmée
	calm: { [string]: number }, -- source -> fin du calme
	waiting: { [string]: Request },
}

-- Contexte du tour : `blocked` (cinématique, réparation, blocage déclaré), `absent` (aucune entrée depuis
-- AbsentSeconds, fenêtre en arrière-plan).
export type Context = { now: number, blocked: boolean, absent: boolean }

local NoveltyQueueRules = {}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function NoveltyQueueRules.New(): State
	return {
		current = nil,
		currentSince = 0,
		lastId = nil,
		lastEndedAt = -math.huge,
		lastPacedAt = -math.huge,
		calm = {},
		waiting = {},
	}
end

function NoveltyQueueRules.EntryFor(config: Config, id: string): Entry
	local exact = config.Entries[id]
	if exact then
		return exact
	end
	local family = string.match(id, "^([^:]+):")
	if family then
		local byFamily = config.Families[family]
		if byFamily then
			return byFamily
		end
	end
	return config.Default
end

function NoveltyQueueRules.InCalm(state: State, now: number): boolean
	for _, untilAt in state.calm do
		if now < untilAt then
			return true
		end
	end
	return false
end

function NoveltyQueueRules.Calm(state: State, config: Config, source: string, now: number)
	local seconds = config.Calm[source]
	if not finite(seconds) or (seconds :: number) <= 0 or not finite(now) then
		return
	end
	local untilAt = now + (seconds :: number)
	local previous = state.calm[source]
	if previous == nil or previous < untilAt then
		state.calm[source] = untilAt
	end
end

local function release(state: State, config: Config, id: string, now: number)
	state.current = nil
	state.lastId = id
	state.lastEndedAt = now
	local source = NoveltyQueueRules.EntryFor(config, id).calmAfter
	if source then
		NoveltyQueueRules.Calm(state, config, source, now)
	end
end

-- Demandes périmées oubliées ; nouveauté à l'écran trop longtemps (hold, MaxHoldSeconds) : place libérée.
function NoveltyQueueRules.Tick(state: State, config: Config, now: number)
	for id, request in state.waiting do
		if now - request.last > config.StaleSeconds then
			state.waiting[id] = nil
		end
	end
	local current = state.current
	if current then
		local held = now - state.currentSince
		local hold = NoveltyQueueRules.EntryFor(config, current).hold
		if (hold ~= nil and held >= hold) or held >= config.MaxHoldSeconds then
			release(state, config, current, now)
		end
	end
	for source, untilAt in state.calm do
		if now >= untilAt then
			state.calm[source] = nil
		end
	end
end

-- La nouveauté `id` a-t-elle le droit d'apparaître à `now` (écart, calme), après `waited` s d'attente ?
local function allowed(state: State, config: Config, id: string, now: number, waited: number): boolean
	local spec = NoveltyQueueRules.EntryFor(config, id)
	for source, untilAt in state.calm do
		if now < untilAt and not (spec.calmExempt and spec.calmExempt[source]) then
			return false
		end
	end
	if spec.paced then
		local follows = spec.follows
		local isNext = follows ~= nil
			and state.lastId == follows
			and now - state.lastEndedAt <= config.FollowWindowSeconds
		local waivedByWait = spec.maxWait ~= nil and waited >= (spec.maxWait :: number)
		if not isNext and not waivedByWait and now - state.lastPacedAt < config.MinGapSeconds then
			return false
		end
	end
	return true
end

-- Meilleure demande à servir maintenant (nil : aucune).
local function pick(state: State, config: Config, ctx: Context): string?
	if state.current ~= nil or ctx.blocked or ctx.absent then
		return nil
	end
	local now = ctx.now
	local best: string? = nil
	local bestPriority, bestSince = -math.huge, math.huge
	for id, request in state.waiting do
		local waited = now - request.since
		if waited >= config.SettleSeconds and allowed(state, config, id, now, waited) then
			local priority = NoveltyQueueRules.EntryFor(config, id).priority
			local better = priority > bestPriority
				or (priority == bestPriority and request.since < bestSince)
				or (priority == bestPriority and request.since == bestSince and best ~= nil and id < (best :: string))
			if better then
				best, bestPriority, bestSince = id, priority, request.since
			end
		end
	end
	return best
end

function NoveltyQueueRules.Begin(state: State, config: Config, id: string, now: number)
	state.current = id
	state.currentSince = now
	state.waiting[id] = nil
	if NoveltyQueueRules.EntryFor(config, id).paced then
		state.lastPacedAt = now
	end
end

function NoveltyQueueRules.Ask(state: State, config: Config, id: string, ctx: Context): boolean
	if typeof(id) ~= "string" or id == "" or not finite(ctx.now) then
		return false
	end
	local now = ctx.now
	NoveltyQueueRules.Tick(state, config, now)
	if state.current == id then
		return true
	end
	local request = state.waiting[id]
	if request then
		request.last = now
	else
		state.waiting[id] = { since = now, last = now }
	end
	if pick(state, config, ctx) == id then
		NoveltyQueueRules.Begin(state, config, id, now)
		return true
	end
	return false
end

-- Passerait maintenant, sans faire la queue : place libre, ni blocage ni absence, écart et calme respectés, et
-- aucune demande en attente au moins aussi prioritaire qui pourrait passer.
function NoveltyQueueRules.Peek(state: State, config: Config, id: string, ctx: Context): boolean
	if typeof(id) ~= "string" or id == "" or not finite(ctx.now) then
		return false
	end
	local now = ctx.now
	NoveltyQueueRules.Tick(state, config, now)
	if state.current == id then
		return true
	end
	if state.current ~= nil or ctx.blocked or ctx.absent or not allowed(state, config, id, now, 0) then
		return false
	end
	local priority = NoveltyQueueRules.EntryFor(config, id).priority
	for otherId, request in state.waiting do
		if
			otherId ~= id
			and NoveltyQueueRules.EntryFor(config, otherId).priority >= priority
			and allowed(state, config, otherId, now, now - request.since)
		then
			return false
		end
	end
	return true
end

function NoveltyQueueRules.Finish(state: State, config: Config, id: string, now: number)
	state.waiting[id] = nil
	if state.current == id then
		release(state, config, id, now)
	end
end

function NoveltyQueueRules.Withdraw(state: State, config: Config, id: string, now: number)
	NoveltyQueueRules.Finish(state, config, id, now)
end

-- ===== Garde-fou DEC-158 : le joueur rapide n'atteint pas le télésiège plus d'1 min plus tard =====

-- Scénario d'un joueur, sur SON temps « sans file » (secondes de jeu) :
-- - `novelties` : nouveautés demandées à `at` ; `stops` = secondes pendant lesquelles elle arrête le joueur une fois
--   montrée (scène de coffre, fenêtre) ; `onScreen` = secondes à l'écran ; `gate` = le joueur ne peut PAS avancer tant
--   qu'elle n'est pas montrée (doit rester faux dans le jeu : « une nouveauté qui attend ne bloque jamais le jeu ») ;
-- - `blocks` : moments où la file est retenue (réparation, cinématique), sur le temps sans file ;
-- - `calms` : grands moments (source de calme) ;
-- - `target` : instant (temps sans file) où le joueur atteint le télésiège.
export type SimNovelty = { id: string, at: number, stops: number?, onScreen: number?, gate: boolean? }
export type SimScenario = {
	novelties: { SimNovelty },
	blocks: { { from: number, to: number } },
	calms: { { at: number, source: string } },
	target: number,
	step: number?, -- pas de la simulation (s), 1 par défaut
	limit: number?, -- durée maximale simulée (s), 3 h par défaut
}
export type SimResult = {
	arrival: number, -- temps RÉEL (avec les arrêts) où le joueur atteint `target`
	shownAt: { [string]: number }, -- temps réel d'apparition de chaque nouveauté montrée
	minPacedGap: number, -- plus petit écart observé entre deux nouveautés rythmées (contrôle de la règle), math.huge si < 2
}

-- `useQueue` faux : chaque nouveauté apparaît dès qu'elle est demandée (le jeu d'avant la file) ; vrai : la file.
function NoveltyQueueRules.Simulate(config: Config, scenario: SimScenario, useQueue: boolean): SimResult
	local step = scenario.step or 1
	local limit = scenario.limit or 3 * 3600
	local state = NoveltyQueueRules.New()
	local base = 0 -- temps « sans file » du joueur (progression)
	local real = 0
	local stoppedUntil = 0 -- réel : arrêté par une nouveauté montrée
	local shownAt: { [string]: number } = {}
	local endsAt: { [string]: number } = {}
	local pending: { SimNovelty } = {}
	local requested: { [number]: boolean } = {}
	local calmed: { [number]: boolean } = {}
	local pacedTimes: { number } = {}
	local arrival = -1
	while real <= limit do
		-- Demandes et grands moments atteints sur le temps sans file.
		for index, novelty in scenario.novelties do
			if not requested[index] and base >= novelty.at then
				requested[index] = true
				table.insert(pending, novelty)
			end
		end
		for index, moment in scenario.calms do
			if not calmed[index] and base >= moment.at then
				calmed[index] = true
				NoveltyQueueRules.Calm(state, config, moment.source, real)
			end
		end
		local blocked = false
		for _, block in scenario.blocks do
			if base >= block.from and base < block.to then
				blocked = true
			end
		end
		-- Fin d'affichage.
		for id, endAt in endsAt do
			if real >= endAt then
				endsAt[id] = nil
				NoveltyQueueRules.Finish(state, config, id, real)
			end
		end
		-- Affichage.
		local ctx = { now = real, blocked = blocked, absent = false }
		local gateWaiting = false
		for index = #pending, 1, -1 do
			local novelty = pending[index]
			local show = if useQueue then NoveltyQueueRules.Ask(state, config, novelty.id, ctx) else true
			if show then
				table.remove(pending, index)
				shownAt[novelty.id] = real
				if NoveltyQueueRules.EntryFor(config, novelty.id).paced then
					table.insert(pacedTimes, real)
				end
				local stops = novelty.stops or 0
				if stops > 0 then
					stoppedUntil = math.max(stoppedUntil, real + stops)
				end
				if useQueue then
					endsAt[novelty.id] = real + math.max(novelty.onScreen or stops, step)
				end
			elseif novelty.gate then
				gateWaiting = true
			end
		end
		if arrival < 0 and base >= scenario.target then
			arrival = real
			break
		end
		-- Le joueur avance (sauf arrêté par une nouveauté montrée, ou devant une nouveauté « porte » pas montrée).
		if real >= stoppedUntil and not gateWaiting then
			base += step
		end
		real += step
	end
	table.sort(pacedTimes)
	local minGap = math.huge
	for index = 2, #pacedTimes do
		minGap = math.min(minGap, pacedTimes[index] - pacedTimes[index - 1])
	end
	return { arrival = if arrival < 0 then math.huge else arrival, shownAt = shownAt, minPacedGap = minGap }
end

return table.freeze(NoveltyQueueRules)
