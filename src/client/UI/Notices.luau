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
--   Notices.PlaceToast()                       -- replacer le message sous la carte (carte à hauteur automatique)
--   Notices.Priority                           -- repères de priorité (Info 10, Progress 20, Star 25, Level 30, Story 40,
--                                              --   Action 100)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NoticeRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("NoticeRules"))

export type Slot = NoticeRules.Slot
export type Tone = "info" | "success" | "error"

export type ToastView = {
	show: (text: string, tone: Tone?) -> (),
	hide: () -> (),
	place: (cardBottom: number?) -> (), -- bas de la carte visible en pixels écran (AbsolutePosition), nil : aucune
}

export type ToastOptions = {
	key: string?,
	priority: number?,
	duration: number?,
	immediate: boolean?,
	maxWait: number?,
	tone: Tone?,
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

Notices.Priority = table.freeze({
	Info = 10, -- arrivées, groupes, départs : abandonnés s'ils attendent trop
	Progress = 20, -- palier de recette, boost terminé, cadeau reçu
	Star = 25, -- étoile, construction libre débloquée
	Level = 30, -- passage de niveau
	Story = 40, -- cartes de l'histoire (trouvailles, chapitre)
	Action = 100, -- réponse à une action du joueur (toujours `immediate`)
})

local queue = NoticeRules.New()
local gates: { [Slot]: { () -> boolean } } = { Card = {}, Toast = {} }
local toastView: ToastView? = nil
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
		else
			local view = toastView
			if view then
				if hidden and shown == nil then
					call(view.hide)
				end
				if shown then
					local data = shown.data
					local tone = if typeof(data) == "table" then data.tone else nil
					call(view.show, shown.text, tone)
				end
			end
		end
	end
	placeToast()
end

local function step()
	apply(NoticeRules.Tick(queue, os.clock(), blockedSlots()))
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
	local o: ToastOptions = options or {}
	local data = { tone = o.tone, payload = o.data }
	local result, changes = NoticeRules.Push(queue, {
		slot = "Toast",
		key = o.key,
		text = text,
		priority = o.priority or (if o.immediate then Notices.Priority.Action else Notices.Priority.Progress),
		duration = o.duration,
		immediate = o.immediate,
		maxWait = o.maxWait,
		data = data,
		merge = o.merge,
	}, os.clock())
	apply(changes)
	step()
	ensureLoop()
	return result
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

function Notices.AddGate(slot: Slot, gate: () -> boolean)
	local list = gates[slot]
	if list and typeof(gate) == "function" then
		table.insert(list, gate)
	end
end

function Notices.CardBusy(): boolean
	return NoticeRules.Busy(queue, "Card")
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
