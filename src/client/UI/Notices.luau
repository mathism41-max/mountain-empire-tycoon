--!strict
-- Notices : file UNIQUE des messages à l'écran (une carte au centre-haut et un message d'une ligne au plus, à la fois) : seul module qui décide quand une carte ou un message de la file s'affiche ; les écrans fournissent leur vue. Propriétaire : lead-luau-developer (main sur src/client/UI ; relecture ui-ux).
-- Règles pures : Utilities/NoticeRules (testées par tests/unit/Notices.spec). Pourquoi : en Play (2026-12-07, après
-- MET_Debug PadsUntil), carte « Mission réussie / Trouvaille d'Émile », « Niveau 4 ! +3 ❄ », « Casiers construit ! »,
-- bannière de chapitre et cadeau du jour se superposaient au centre-haut.
--
-- Règles :
-- - Affichage seulement : rien n'est envoyé au serveur, aucun montant n'est calculé ici.
-- - Retour d'une action du joueur (achat, construction, refus) : `immediate`, affiché sur-le-champ (jamais retardé) ;
--   le son, la vibration et les effets de Feedback restent joués par l'appelant à l'instant de l'action.
-- - Le message d'une ligne se place SOUS la carte visible (la vue du message reçoit le bas de la carte, en pixels).
-- - Gardes (AddGate) : tant qu'une garde répond vrai, rien de NOUVEAU ne s'affiche dans cet emplacement (cinématique,
--   fenêtre, menu, journal) ; ce qui est à l'écran finit son temps. Une garde en erreur ne bloque pas.
-- - Une boucle à 10 Hz seulement tant que la file n'est pas vide (aucune boucle par image).
--
-- API :
--   Notices.Toast(text, options?)              -- message d'une ligne ; options : key, priority, duration, immediate,
--                                              --   maxWait, tone ("info" | "success" | "error"), data, merge
--   Notices.Card(spec): PushResult             -- carte : spec.key, priority?, duration?, maxWait?,
--                                              --   show: () -> GuiObject? (la carte affichée, pour placer le message
--                                              --   dessous), hide: () -> ()
--   Notices.Dismiss(slot, key?)                -- fermer plus tôt (clic sur la carte)
--   Notices.SetToastView(view)                 -- vue du message : show(text, tone?), hide(), place(cardBottom?)
--   Notices.AddGate(slot, fn)                  -- fn() -> true : l'emplacement attend
--   Notices.CardBusy(): boolean                -- une carte à l'écran ou en attente (cadeau du jour : attendre)
--   Notices.Showing(slot): boolean             -- un message (ou une carte) de cet emplacement est à l'écran
--   Notices.Hold(slot)                         -- une fenêtre modale s'ouvre : le message ordinaire à l'écran
--                                              --   s'efface et repart en file avec son temps restant (jamais perdu)
--   Notices.PlaceToast()                       -- replacer le message sous la carte (carte à hauteur automatique)
--   Notices.Priority                           -- repères de priorité (Info 10, Money 15, Progress 20, Star 25, Level 30,
--                                              --   Objective 35, Story 40, Action 100 ; NoticeRules.Priority)
--   Notices.Voice(text, options?)              -- réplique de personnage (Marcel) : emplacement « Voice », en bas
--   Notices.SetVoiceView(view)                 -- vue des répliques : show(info), hide()
--   Notices.CurrentKey(slot): string?          -- clé du message à l'écran (UI/MarcelLine.Topic)
--   Notices.SetPhoneView(view)                 -- petites notifications (UI/PhoneNotice) : view.push(item)
--   Notices.PhoneBlocked(): boolean            -- les notifications attendent (gardes « Toast », réplique de Marcel)
--
-- Petites notifications (demande du créateur du 2026-12-10, ui-ux) : un message d'une ligne d'une famille
-- d'information (OneCueRules.PhoneNotice : Info, Money, Progress, Success, jamais un refus) ne passe plus par la grande
-- carte du centre-haut mais par UI/PhoneNotice (en haut à droite, deux au plus, file d'attente). Refus, objectifs et
-- histoire restent dans la carte ; Marcel reste dans l'emplacement « Voice ».
--
-- Prise en main Ultra (ui-ux, 2026-12-09, docs/ui/PRISE_EN_MAIN_ULTRA.md §2) : chaque message porte une famille
-- (`kind`, sinon déduite : NoticeRules.KindFor), un titre et une icône facultatifs, transmis à la vue (UI/MessageCard) ;
-- sans durée, un message dure selon sa longueur (NoticeRules.DurationFor). Plus aucun texte transitoire hors de la file :
-- Marcel passe par l'emplacement « Voice » (UI/MarcelLine), les résultats des vestiges par le message (UI/HeritagePrompt).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NoticeRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("NoticeRules"))

local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))

export type Slot = NoticeRules.Slot
export type Kind = NoticeRules.Kind
export type Tone = "info" | "success" | "error"

-- Ce que la vue affiche (UI/MessageCard) : texte, famille, titre et icône facultatifs.
export type MessageInfo = { text: string, kind: Kind, title: string?, icon: string?, tone: Tone?, count: number }

export type ToastView = {
	show: (text: string, tone: Tone?, info: MessageInfo?) -> (),
	hide: () -> (),
	place: (cardBottom: number?) -> (), -- bas de la carte visible en pixels écran (AbsolutePosition), nil : aucune
}

export type VoiceView = {
	show: (info: MessageInfo) -> (),
	hide: () -> (),
}

export type ToastOptions = {
	key: string?,
	priority: number?,
	duration: number?, -- nil : selon la longueur (NoticeRules.DurationFor)
	immediate: boolean?,
	maxWait: number?,
	tone: Tone?,
	kind: Kind?, -- famille (nil : déduite de la priorité, NoticeRules.KindFor)
	title: string?, -- titre court (« Objectif », « Marcel »…) ; nil : aucun
	icon: string?, -- clé d'UI/Icons (nil : icône de la famille)
	data: any?,
	merge: ((old: NoticeRules.Notice, incoming: NoticeRules.Notice) -> ())?,
}

export type CardSpec = {
	key: string,
	priority: number?,
	duration: number?,
	maxWait: number?,
	show: () -> GuiObject?,
	hide: () -> (),
}

type CardData = { show: () -> GuiObject?, hide: () -> (), gui: GuiObject? }

local TICK = 0.1

local Notices = {}

-- Repères de priorité : NoticeRules.Priority (Info 10, Money 15, Progress 20, Star 25, Level 30, Objective 35,
-- Story 40, Action 100).
Notices.Priority = NoticeRules.Priority

local queue = NoticeRules.New()
local gates: { [Slot]: { () -> boolean } } = { Card = {}, Toast = {}, Voice = {} }
local toastView: ToastView? = nil
-- Petites notifications (UI/PhoneNotice) : nil tant qu'elles ne sont pas branchées (tout passe alors par la carte).
export type PhoneView = { push: (item: any) -> string }
local phoneView: PhoneView? = nil
local voiceView: VoiceView? = nil
local running = false

local function call(fn: any, ...: any): any
	if typeof(fn) ~= "function" then
		return nil
	end
	local ok, result = pcall(fn, ...)
	if not ok then
		warn(`[Notices] {result}`)
		return nil
	end
	return result
end

local function blockedSlots(): { [Slot]: boolean }
	local blocked: { [Slot]: boolean } = {}
	for slot, list in gates do
		for _, gate in list do
			local ok, value = pcall(gate)
			if ok and value == true then
				blocked[slot] = true
				break
			end
		end
	end
	return blocked
end

-- Bas de la carte visible (pixels écran), nil sans carte.
local function cardBottom(): number?
	local current = NoticeRules.Current(queue, "Card")
	local data = if current then current.data :: CardData? else nil
	local gui = if data then data.gui else nil
	if gui == nil or gui.Parent == nil or not gui.Visible then
		return nil
	end
	local screen = gui:FindFirstAncestorOfClass("ScreenGui")
	if screen and not screen.Enabled then
		return nil
	end
	return gui.AbsolutePosition.Y + gui.AbsoluteSize.Y
end

local function placeToast()
	local view = toastView
	if view then
		call(view.place, cardBottom())
	end
end

-- Ce que la vue affiche pour un message de la file (famille déduite si l'appelant ne l'a pas donnée).
local function infoOf(notice: NoticeRules.Notice): MessageInfo
	local data = notice.data
	local tone = if typeof(data) == "table" then data.tone else nil
	local title = if typeof(data) == "table" and typeof(data.title) == "string" then data.title else nil
	local icon = if typeof(data) == "table" and typeof(data.icon) == "string" then data.icon else nil
	return {
		text = notice.text,
		kind = notice.kind or NoticeRules.KindFor(notice.priority, notice.immediate, tone),
		title = title,
		icon = icon,
		tone = tone,
		count = notice.count,
	}
end

local function apply(changes: { NoticeRules.Change })
	for _, change in changes do
		local hidden, shown = change.hidden, change.shown
		if change.slot == "Card" then
			if hidden and hidden ~= shown then
				local data = hidden.data :: CardData?
				if data then
					call(data.hide)
					data.gui = nil
				end
			end
			if shown and not change.refreshed then
				local data = shown.data :: CardData?
				if data then
					local gui = call(data.show)
					data.gui = if typeof(gui) == "Instance" and gui:IsA("GuiObject") then gui else nil
				end
			end
		elseif change.slot == "Voice" then
			local view = voiceView
			if view then
				if hidden and shown == nil then
					call(view.hide)
				end
				if shown then
					call(view.show, infoOf(shown))
				end
			end
		else
			local view = toastView
			if view then
				if hidden and shown == nil then
					call(view.hide)
				end
				if shown then
					local info = infoOf(shown)
					call(view.show, shown.text, info.tone, info)
				end
			end
		end
	end
	placeToast()
end

-- Une seule consigne à la fois (2e essai du créateur, 2026-12-10 : bandeau, trouvaille et « Au comptoir » de Marcel
-- en même temps) : la réplique de Marcel (« Voice ») et un message ordinaire (« Toast ») ne sont jamais à l'écran
-- ensemble ; arrivés ensemble, Marcel passe d'abord (1re passe), le message attend la fin de la réplique (2e passe).
-- Les retours immédiats (réponse à une action du joueur) restent affichés sur-le-champ (Push) et ne bloquent rien.
-- Règles pures : UI/OneCueRules.
local function step()
	local blocked = blockedSlots()
	local now = os.clock()
	local toast = NoticeRules.Current(queue, "Toast")
	apply(NoticeRules.Tick(queue, now, OneCueRules.FirstPass(blocked, toast ~= nil and not toast.immediate)))
	local voiceShowing = NoticeRules.Current(queue, "Voice") ~= nil
	apply(NoticeRules.Tick(queue, now, OneCueRules.SecondPass(blocked, voiceShowing)))
end

local function ensureLoop()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while NoticeRules.Busy(queue) do
			local ok, err = pcall(step)
			if not ok then
				warn(`[Notices] {err}`)
			end
			task.wait(TICK)
		end
		running = false
		placeToast()
	end)
end

function Notices.Toast(text: string, options: ToastOptions?): NoticeRules.PushResult
	if typeof(text) ~= "string" or text == "" then
		return "Dropped"
	end
	return Notices.Push("Toast", text, options)
end

-- Message d'un emplacement de texte (« Toast » en haut, « Voice » en bas) : utilisé par Toast et Voice.
function Notices.Push(slot: Slot, text: string, options: ToastOptions?): NoticeRules.PushResult
	if typeof(text) ~= "string" or text == "" or slot == "Card" then
		return "Dropped"
	end
	local o: ToastOptions = options or {}
	local data = { tone = o.tone, title = o.title, icon = o.icon, payload = o.data }
	local priority = o.priority or (if o.immediate then Notices.Priority.Action else Notices.Priority.Progress)
	local phone = phoneView
	if slot == "Toast" and phone then
		local kind = o.kind or NoticeRules.KindFor(priority, o.immediate, o.tone)
		if OneCueRules.PhoneNotice(kind, o.tone) then
			local ok, result = pcall(phone.push, {
				text = text,
				key = o.key,
				kind = kind,
				icon = o.icon,
				tone = o.tone,
				immediate = o.immediate,
				maxWait = o.maxWait,
				duration = o.duration,
			})
			if ok and (result == "Shown" or result == "Queued" or result == "Merged") then
				return result :: NoticeRules.PushResult
			end
			-- Vue absente ou en erreur : la carte prend le message (jamais perdu).
		end
	end
	local result, changes = NoticeRules.Push(queue, {
		slot = slot,
		key = o.key,
		text = text,
		priority = priority,
		duration = o.duration,
		immediate = o.immediate,
		maxWait = o.maxWait,
		-- Famille connue dès l'entrée en file : la durée par défaut en dépend (histoire 4 s, refus 3,5 s au moins).
		kind = o.kind or NoticeRules.KindFor(priority, o.immediate, o.tone),
		data = data,
		merge = o.merge,
	}, os.clock())
	apply(changes)
	step()
	ensureLoop()
	return result
end

-- Réplique d'un personnage (Marcel…) en bas de l'écran : une à la fois, priorité Histoire par défaut.
function Notices.Voice(text: string, options: ToastOptions?): NoticeRules.PushResult
	local o: ToastOptions = if options then table.clone(options) else {}
	o.priority = o.priority or Notices.Priority.Story
	o.kind = o.kind or "Story"
	-- Test PS5 du créateur (2026-12-10) : répliques de Marcel trop rapides (avant : 1,5 s + longueur / 18, entre 4 et
	-- 7 s). Maintenant 2 s + longueur / 14, entre 5 et 10 s, comme les répliques de UI/StoryHud.
	if o.duration == nil and typeof(text) == "string" then
		local length = utf8.len(text) or #text
		o.duration = math.clamp(2 + length / 14, 5, 10)
	end
	return Notices.Push("Voice", text, o)
end

function Notices.Card(spec: CardSpec): NoticeRules.PushResult
	if typeof(spec) ~= "table" or typeof(spec.key) ~= "string" then
		return "Dropped"
	end
	local data: CardData = { show = spec.show, hide = spec.hide, gui = nil }
	local result, changes = NoticeRules.Push(queue, {
		slot = "Card",
		key = spec.key,
		text = spec.key,
		priority = spec.priority or Notices.Priority.Story,
		duration = spec.duration,
		maxWait = spec.maxWait,
		data = data,
		-- Doublon d'une carte : la plus récente garde ses fonctions d'affichage.
		merge = function(old: NoticeRules.Notice, incoming: NoticeRules.Notice)
			local keep = old.data :: CardData?
			local new = incoming.data :: CardData?
			if keep and new then
				keep.show, keep.hide = new.show, new.hide
			end
		end,
	}, os.clock())
	apply(changes)
	step()
	ensureLoop()
	return result
end

function Notices.Dismiss(slot: Slot, key: string?)
	apply(NoticeRules.Dismiss(queue, slot, os.clock(), key))
	step()
	ensureLoop()
end

function Notices.SetToastView(view: ToastView)
	toastView = view
	placeToast()
end

function Notices.SetVoiceView(view: VoiceView)
	voiceView = view
end

function Notices.SetPhoneView(view: PhoneView?)
	phoneView = view
end

-- Les petites notifications attendent : garde « Toast » fermée (cinématique, fenêtre, menu) ou réplique de Marcel à
-- l'écran (Marcel reste prioritaire, règle OneCue). Ce qui est déjà affiché finit son temps.
function Notices.PhoneBlocked(): boolean
	return blockedSlots().Toast == true or NoticeRules.Current(queue, "Voice") ~= nil
end

function Notices.AddGate(slot: Slot, gate: () -> boolean)
	local list = gates[slot]
	if list and typeof(gate) == "function" then
		table.insert(list, gate)
	end
end

-- Clé du message à l'écran dans cet emplacement (« Marcel:M8 »…), nil sinon : UI/MarcelLine.Topic.
function Notices.CurrentKey(slot: Slot): string?
	local current = NoticeRules.Current(queue, slot)
	return if current then current.key else nil
end

function Notices.CardBusy(): boolean
	return NoticeRules.Busy(queue, "Card")
end

-- Un message (ou une carte) de cet emplacement est à l'écran (les attentes ne comptent pas) : une fenêtre modale de
-- démarrage attend qu'il ait fini son temps (UI/Refonte, une seule chose modale à la fois).
function Notices.Showing(slot: Slot): boolean
	return NoticeRules.Current(queue, slot) ~= nil
end

-- Une réplique de l'histoire est à l'écran : réplique de personnage (emplacement « Voice ») ou message de la famille
-- « Story » (répliques des chapitres, trouvailles). Relecture QA M4 (2026-12-09) : pendant ce temps, le joueur ne
-- reçoit pas de boules de neige (UI/Refonte -> SnowballController.SetBusy("Dialogue")).
function Notices.StoryShowing(): boolean
	if NoticeRules.Current(queue, "Voice") ~= nil then
		return true
	end
	local toast = NoticeRules.Current(queue, "Toast")
	if toast == nil then
		return false
	end
	local data = toast.data
	local tone = if typeof(data) == "table" then data.tone else nil
	return (toast.kind or NoticeRules.KindFor(toast.priority, toast.immediate, tone)) == "Story"
end

-- Une fenêtre modale vient de s'ouvrir (Toast, Voice) : le message ordinaire à l'écran ne reste pas derrière elle
-- (Play du 2026-12-09 : il dépassait au-dessus de la carte « Bon retour ! ») ; il s'efface et repart en file avec son
-- temps restant (MinResume au moins) ; il revient quand la garde de l'emplacement s'ouvre. Un retour immédiat (réponse
-- à une action du joueur) reste à l'écran. Les cartes ne sont pas concernées (elles ont leur propre garde).
function Notices.Hold(slot: Slot)
	if slot == "Card" then
		return
	end
	local current = NoticeRules.Current(queue, slot)
	if current == nil or current.immediate then
		return
	end
	local now = os.clock()
	local remaining = math.max((current.endsAt or now) - now, queue.config.MinResume)
	apply(NoticeRules.Dismiss(queue, slot, now, current.key))
	local _, changes = NoticeRules.Push(queue, {
		slot = slot,
		key = current.key,
		text = current.text,
		priority = current.priority,
		duration = remaining,
		maxWait = current.maxWait,
		kind = current.kind,
		data = current.data,
		merge = current.merge,
	}, now)
	apply(changes)
	ensureLoop()
end

-- Bas de la carte visible (pixels écran) : sert aux vues qui doivent se décaler dessous.
function Notices.CardBottom(): number?
	return cardBottom()
end

-- Replace le message sous la carte visible (une carte à hauteur automatique a changé de taille après son affichage).
function Notices.PlaceToast()
	placeToast()
end

-- Relance la file (une garde vient de s'ouvrir : fin de cinématique, fenêtre fermée).
function Notices.Poke()
	step()
	ensureLoop()
end

return Notices
