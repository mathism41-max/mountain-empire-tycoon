--!strict
-- NoticeRules : file d'attente PURE des messages à l'écran, une par emplacement (« Card » : carte au centre-haut ; « Toast » : message d'une ligne) : priorités, durées, fusion des doublons, retours immédiats qui passent devant sans attendre, attente pendant un moment occupé, place du message sous la carte. Propriétaire : lead-luau-developer.
--
-- Pourquoi (Play du 2026-12-07 après MET_Debug PadsUntil) : carte « Mission réussie / Trouvaille d'Émile », « Niveau 4 !
-- +3 ❄ », « Casiers construit ! », bannière de chapitre et cadeau du jour arrivaient ensemble et se superposaient au
-- centre-haut. Présentation : UI/Notices (seul module qui affiche ou cache une carte ou un message de la file).
-- Testé par tests/unit/Notices.spec. Aucune Instance, aucun service, horloge injectée (`now`, en secondes).
--
-- Règles :
-- - au plus UNE carte et UN message visibles à la fois (un « courant » par emplacement) ;
-- - ordre d'attente : priorité la plus haute d'abord, puis ordre d'arrivée ;
-- - doublons (même `key`) : fusionnés (texte et données du plus récent, `count` + 1, priorité la plus haute) ; si le
--   doublon est déjà affiché, son minuteur repart ;
-- - `immediate` (réponse à une action du joueur : achat, construction, refus) : affiché DANS Push, jamais retardé ni
--   bloqué ; il remplace un autre retour immédiat ; un message ordinaire affiché est repoussé en tête de file avec son
--   temps restant (au moins MinResume) ;
-- - `blocked[slot]` (cinématique, menu, fenêtre) : rien de nouveau ne s'affiche dans cet emplacement (sauf immédiat) ;
--   ce qui est déjà affiché finit son temps ;
-- - `maxWait` : un message qui attend plus longtemps est abandonné (informations périmées) ; nil = jamais abandonné
--   (trouvailles, chapitre : l'histoire n'est jamais perdue) ;
-- - file bornée (MaxQueued par emplacement) : au-delà, le moins prioritaire (le plus ancien à égalité) est abandonné.
--
-- API :
--   NoticeRules.New(config?): Queue
--   NoticeRules.Push(queue, spec, now): (PushResult, { Change })
--   NoticeRules.Tick(queue, now, blocked?): { Change }       -- fins de minuteur, abandons, message suivant
--   NoticeRules.Dismiss(queue, slot, now, key?): { Change }  -- fermer le courant plus tôt (clic sur la carte)
--   NoticeRules.Current(queue, slot): Notice?
--   NoticeRules.Waiting(queue, slot): number
--   NoticeRules.Busy(queue, slot?): boolean                  -- un courant ou une attente (tous emplacements si nil)
--   NoticeRules.ToastTop(baseTop, cardBottom?, gap?): number  -- haut du message : sous la carte visible
--   NoticeRules.DurationFor(text, kind?, reading?): number    -- durée de lecture selon la longueur
--   NoticeRules.KindFor(priority, immediate?, tone?): Kind     -- famille par défaut d'un message
--   NoticeRules.Priority                                      -- repères de priorité (repris par UI/Notices.Priority)
--
-- Prise en main Ultra (ui-ux, 2026-12-09, docs/ui/PRISE_EN_MAIN_ULTRA.md §2 ; modification minimale demandée par le
-- Studio Director, relecture Lead) : 3e emplacement « Voice » (répliques de Marcel, en bas, une à la fois) ; familles
-- de messages (`kind` : Success, Error, Story, Objective, Progress, Money, Info) ; priorités Objective 35 et Money 15
-- (ordre histoire > objectif > argent) ; durée par défaut d'un message (Toast, Voice) selon sa longueur :
-- 1,5 s + caractères / 18, bornée entre 2,5 et 7 s (histoire : 4 s au moins ; refus : 3,5 s au moins).

export type Slot = "Card" | "Toast" | "Voice"

-- Famille d'un message (couleur + icône + mot dans UI/MessageCard ; jamais la couleur seule).
export type Kind = "Success" | "Error" | "Story" | "Objective" | "Progress" | "Money" | "Info"

export type Notice = {
	slot: Slot,
	key: string,
	text: string,
	priority: number,
	duration: number, -- secondes d'affichage
	immediate: boolean,
	maxWait: number?,
	kind: Kind?, -- famille (nil : déduite à l'affichage, NoticeRules.KindFor)
	count: number, -- 1 + nombre de doublons fusionnés
	data: any?, -- charge de l'appelant (vue, ton, montant…), jamais lue ici
	merge: ((old: Notice, incoming: Notice) -> ())?, -- fusion propre (sinon : règle par défaut)
	-- Tenu par la file :
	seq: number, -- ordre d'arrivée
	queuedAt: number,
	shownAt: number?,
	endsAt: number?,
	remaining: number?, -- temps restant d'un message repoussé par un retour immédiat
}

export type Spec = {
	slot: Slot,
	key: string?, -- défaut : le texte
	text: string?,
	priority: number?,
	duration: number?,
	immediate: boolean?,
	maxWait: number?,
	kind: Kind?,
	data: any?,
	merge: ((old: Notice, incoming: Notice) -> ())?,
}

export type Change = { slot: Slot, shown: Notice?, hidden: Notice?, refreshed: boolean? }

export type PushResult = "Shown" | "Queued" | "Merged" | "Refreshed" | "Dropped"

-- Durée de lecture d'un message : Base + caractères / CharsPerSecond, bornée [Min, Max] ; plancher par famille.
export type Reading = {
	Base: number,
	CharsPerSecond: number,
	Min: number,
	Max: number,
	StoryMin: number,
	ErrorMin: number,
}

export type Config = {
	MaxQueued: number, -- par emplacement
	MinResume: number, -- secondes données au moins à un message repoussé
	MinDuration: number,
	MaxDuration: number,
	DefaultDuration: { Card: number, Toast: number },
	Reading: Reading?, -- nil : durée de lecture par défaut (READING)
}

export type Queue = {
	config: Config,
	seq: number,
	current: { [Slot]: Notice? },
	waiting: { [Slot]: { Notice } },
}

local NoticeRules = {}

local SLOTS: { Slot } = { "Card", "Toast", "Voice" }
NoticeRules.Slots = table.freeze(SLOTS)

local READING: Reading = table.freeze({
	Base = 1.5,
	CharsPerSecond = 18, -- un enfant qui lit sur la télé (l'ancien rythme de Marcel, 28/s, était trop rapide)
	Min = 2.5,
	Max = 7,
	StoryMin = 4,
	ErrorMin = 3.5,
})

NoticeRules.Defaults = table.freeze({
	MaxQueued = 4,
	MinResume = 1,
	MinDuration = 0.5,
	MaxDuration = 30,
	DefaultDuration = table.freeze({ Card = 6, Toast = 2.5 }),
	Reading = READING,
}) :: Config

-- Repères de priorité (plus haut = passe avant). Ordre : histoire > objectif > argent ; une réponse à une action du
-- joueur passe toujours tout de suite (`immediate`).
NoticeRules.Priority = table.freeze({
	Info = 10, -- arrivées, groupes, départs : abandonnés s'ils attendent trop
	Money = 15, -- argent gagné hors action du joueur (palier de recette, nuit d'hôtel, suite VIP)
	Progress = 20, -- boost terminé, cadeau reçu
	Star = 25, -- étoile, construction libre débloquée, plaque finie
	Level = 30, -- passage de niveau
	Objective = 35, -- objectif réussi, nouvel objectif
	Story = 40, -- histoire (trouvailles, chapitre, Marcel)
	Action = 100, -- réponse à une action du joueur (toujours `immediate`)
})

local KINDS: { [string]: boolean } = {
	Success = true,
	Error = true,
	Story = true,
	Objective = true,
	Progress = true,
	Money = true,
	Info = true,
}

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function isSlot(value: any): boolean
	return value == "Card" or value == "Toast" or value == "Voice"
end

local function isKind(value: any): boolean
	return typeof(value) == "string" and KINDS[value] == true
end

-- Durée de lecture d'un message selon sa longueur (caractères UTF-8) et sa famille. Ex. : « +6 skieurs ! » 2,5 s ;
-- 80 caractères 5,9 s ; 99 caractères et plus 7 s ; histoire 4 s au moins ; refus 3,5 s au moins.
function NoticeRules.DurationFor(text: string?, kind: Kind?, reading: Reading?): number
	local r = reading or READING
	local length = 0
	if typeof(text) == "string" then
		length = utf8.len(text) or #text
	end
	local speed = if finite(r.CharsPerSecond) and r.CharsPerSecond > 0 then r.CharsPerSecond else 18
	local seconds = math.clamp(r.Base + length / speed, r.Min, r.Max)
	if kind == "Story" then
		seconds = math.max(seconds, r.StoryMin)
	elseif kind == "Error" then
		seconds = math.max(seconds, r.ErrorMin)
	end
	return seconds
end

-- Famille par défaut : refus (ton « error »), réponse à une action (`immediate`), sinon selon la priorité.
function NoticeRules.KindFor(priority: number?, immediate: boolean?, tone: string?): Kind
	if tone == "error" then
		return "Error"
	end
	if immediate == true then
		return "Success"
	end
	local p = if finite(priority) then priority :: number else 0
	local P = NoticeRules.Priority
	if p >= P.Action then
		return "Success"
	elseif p >= P.Story then
		return "Story"
	elseif p >= P.Objective then
		return "Objective"
	elseif p >= P.Progress then
		return "Progress"
	elseif p >= P.Money then
		return "Money"
	end
	return "Info"
end

function NoticeRules.New(config: Config?): Queue
	return {
		config = config or NoticeRules.Defaults,
		seq = 0,
		current = {},
		waiting = { Card = {}, Toast = {}, Voice = {} },
	}
end

-- Copie normalisée d'une demande (valeurs absurdes : défauts sûrs).
local function normalize(queue: Queue, spec: Spec, now: number): Notice
	local config = queue.config
	local text = if typeof(spec.text) == "string" then spec.text else ""
	local key = if typeof(spec.key) == "string" and spec.key ~= "" then spec.key else text
	local kind: Kind? = if isKind(spec.kind) then spec.kind else nil
	-- Sans durée : une carte garde sa durée fixe ; un message (Toast, Voice) dure selon sa longueur et sa famille.
	local fallback = if spec.slot == "Card"
		then config.DefaultDuration.Card
		else NoticeRules.DurationFor(text, kind, config.Reading)
	local duration = if finite(spec.duration) then spec.duration :: number else fallback
	local maxWait = spec.maxWait
	queue.seq += 1
	return {
		slot = spec.slot,
		key = key,
		text = text,
		priority = if finite(spec.priority) then spec.priority :: number else 0,
		duration = math.clamp(duration, config.MinDuration, config.MaxDuration),
		immediate = spec.immediate == true,
		maxWait = if finite(maxWait) and (maxWait :: number) >= 0 then maxWait else nil,
		kind = kind,
		count = 1,
		data = spec.data,
		merge = spec.merge,
		seq = queue.seq,
		queuedAt = now,
		shownAt = nil,
		endsAt = nil,
		remaining = nil,
	}
end

-- Fusion d'un doublon dans `old` (le plus récent l'emporte pour le texte et les données).
local function mergeInto(old: Notice, incoming: Notice)
	local custom = incoming.merge or old.merge
	local count = old.count
	if custom then
		custom(old, incoming)
	else
		old.text = incoming.text
		old.data = incoming.data
	end
	old.count = count + incoming.count
	old.priority = math.max(old.priority, incoming.priority)
	old.duration = incoming.duration
	old.immediate = old.immediate or incoming.immediate
	old.maxWait = incoming.maxWait
	old.kind = incoming.kind or old.kind
	old.queuedAt = incoming.queuedAt
end

-- Meilleur message en attente : priorité la plus haute, puis le plus ancien (seq).
local function bestIndex(list: { Notice }): number?
	local best: number? = nil
	for index, notice in list do
		local current = if best then list[best] else nil
		if
			current == nil
			or notice.priority > current.priority
			or (notice.priority == current.priority and notice.seq < current.seq)
		then
			best = index
		end
	end
	return best
end

-- Moins important (plus basse priorité, le plus ancien à égalité) : abandonné quand la file déborde.
local function worstIndex(list: { Notice }): number?
	local worst: number? = nil
	for index, notice in list do
		local current = if worst then list[worst] else nil
		if
			current == nil
			or notice.priority < current.priority
			or (notice.priority == current.priority and notice.seq < current.seq)
		then
			worst = index
		end
	end
	return worst
end

local function show(queue: Queue, notice: Notice, now: number)
	notice.shownAt = now
	notice.endsAt = now + (notice.remaining or notice.duration)
	notice.remaining = nil
	queue.current[notice.slot] = notice
end

-- Retour immédiat : affiché tout de suite ; un message ordinaire affiché repart en file avec son temps restant.
local function showImmediate(queue: Queue, notice: Notice, now: number, changes: { Change })
	local slot = notice.slot
	local previous = queue.current[slot]
	if previous then
		if not previous.immediate then
			previous.remaining = math.max((previous.endsAt or now) - now, queue.config.MinResume)
			previous.queuedAt = now -- l'attente repart : il était à l'écran jusqu'ici
			previous.shownAt = nil
			previous.endsAt = nil
			table.insert(queue.waiting[slot], previous)
		end
		queue.current[slot] = nil
	end
	show(queue, notice, now)
	table.insert(changes, { slot = slot, hidden = previous, shown = notice })
end

function NoticeRules.Push(queue: Queue, spec: Spec, now: number): (PushResult, { Change })
	local changes: { Change } = {}
	if typeof(spec) ~= "table" or not isSlot(spec.slot) or not finite(now) then
		return "Dropped", changes
	end
	local notice = normalize(queue, spec, now)
	local slot = notice.slot
	local list = queue.waiting[slot]
	-- Doublon déjà à l'écran : fusion et minuteur relancé.
	local current = queue.current[slot]
	if current and current.key == notice.key then
		mergeInto(current, notice)
		current.endsAt = now + current.duration
		table.insert(changes, { slot = slot, shown = current, refreshed = true })
		return "Refreshed", changes
	end
	-- Doublon en attente : fusion (un immédiat sort aussitôt de la file).
	for index, waiting in list do
		if waiting.key == notice.key then
			mergeInto(waiting, notice)
			if waiting.immediate then
				table.remove(list, index)
				waiting.remaining = nil
				showImmediate(queue, waiting, now, changes)
				return "Shown", changes
			end
			return "Merged", changes
		end
	end
	if notice.immediate then
		showImmediate(queue, notice, now, changes)
		return "Shown", changes
	end
	table.insert(list, notice)
	local result: PushResult = "Queued"
	while #list > queue.config.MaxQueued do
		local index = worstIndex(list) :: number
		if list[index] == notice then
			result = "Dropped"
		end
		table.remove(list, index)
	end
	return result, changes
end

function NoticeRules.Tick(queue: Queue, now: number, blocked: { [Slot]: boolean }?): { Change }
	local changes: { Change } = {}
	if not finite(now) then
		return changes
	end
	for _, slot in NoticeRules.Slots do
		local change: Change = { slot = slot }
		local current = queue.current[slot]
		if current and now >= (current.endsAt or now) then
			queue.current[slot] = nil
			change.hidden = current
		end
		-- Informations périmées : abandonnées.
		local list = queue.waiting[slot]
		for index = #list, 1, -1 do
			local notice = list[index]
			if notice.maxWait ~= nil and now - notice.queuedAt > notice.maxWait then
				table.remove(list, index)
			end
		end
		local isBlocked = blocked ~= nil and blocked[slot] == true
		if queue.current[slot] == nil and not isBlocked then
			local index = bestIndex(list)
			if index then
				local notice = table.remove(list, index) :: Notice
				show(queue, notice, now)
				change.shown = notice
			end
		end
		if change.hidden or change.shown then
			table.insert(changes, change)
		end
	end
	return changes
end

-- Ferme le message courant de l'emplacement (seulement s'il porte `key`, quand elle est donnée) ; le suivant attend
-- le prochain Tick (gardes respectées).
function NoticeRules.Dismiss(queue: Queue, slot: Slot, now: number, key: string?): { Change }
	local changes: { Change } = {}
	local current = queue.current[slot]
	if current == nil or (key ~= nil and current.key ~= key) then
		return changes
	end
	queue.current[slot] = nil
	table.insert(changes, { slot = slot, hidden = current })
	return changes
end

function NoticeRules.Current(queue: Queue, slot: Slot): Notice?
	return queue.current[slot]
end

function NoticeRules.Waiting(queue: Queue, slot: Slot): number
	local list = queue.waiting[slot]
	return if list then #list else 0
end

function NoticeRules.Busy(queue: Queue, slot: Slot?): boolean
	for _, each in NoticeRules.Slots do
		if slot == nil or slot == each then
			if queue.current[each] ~= nil or #queue.waiting[each] > 0 then
				return true
			end
		end
	end
	return false
end

-- Haut du message d'une ligne : sa place habituelle, ou juste sous la carte visible (même repère, pixels).
function NoticeRules.ToastTop(baseTop: number, cardBottom: number?, gap: number?): number
	if cardBottom == nil or not finite(cardBottom) then
		return baseTop
	end
	local margin = if finite(gap) then gap :: number else 12
	return math.max(baseTop, cardBottom + margin)
end

return table.freeze(NoticeRules)
