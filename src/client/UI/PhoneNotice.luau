--!strict
-- PhoneNotice : petites notifications « comme sur un téléphone » en haut à droite (icône + texte court, 3 à 4 s, deux à la fois au plus, file d'attente) pour les messages d'information non bloquants. Propriétaire : ui-ux.
-- Demande du créateur (3e essai, 2026-12-10) : « skieurs par minute » et les autres messages d'information prenaient
-- beaucoup de place au centre-haut ; on ne retire rien, ils arrivent en petit. Spécification :
-- docs/ui/PRISE_EN_MAIN_ULTRA.md §2.6 ; règles pures : UI/OneCueRules (PhoneNotice, PhoneDuration, PhoneTop).
--
-- Règles :
-- - Affichage seulement : rien n'est envoyé au serveur. Reçoit les messages de UI/Notices (Notices.SetPhoneView) :
--   familles Info, Argent, Progrès, Réussite. Restent dans la grande carte : refus, objectifs (la consigne), histoire ;
--   Marcel reste en bas (emplacement « Voice »). Aucun texte n'est coupé : le texte passe à la ligne (3 lignes au plus).
-- - Place : colonne de 260 px de référence collée au bord droit (marge TV de 64 px), sous la barre de Roblox
--   (CoreUISafeInsets) ; si un élément du haut (plaques, planche, objectif, prochain achat : `deps.avoid`) croise la
--   colonne, la pile passe dessous. Jamais sur l'argent ni sur l'objectif.
-- - 4e essai du créateur (2026-12-10) : réputation et niveau sont en haut à droite, la pile passe sous eux et se
--   rapproche de la colonne des boosts (`deps.below`) : une 2e notification n'entre que si elle tient au-dessus
--   (OneCueRules.PhoneRoom, hauteur prévue 60) ; sinon elle attend, et une réponse immédiate remplace la plus ancienne.
-- - Deux au plus à l'écran, la plus récente en haut ; les suivantes attendent (file de 6, abandon après `maxWait`).
--   Même clé : le texte à l'écran ou en attente est remplacé (« 2,4 skieurs/min » remplace « 2,1 skieurs/min »).
-- - Attend pendant une cinématique, une fenêtre (gardes « Toast » de Notices) et pendant une réplique de Marcel
--   (Notices.PhoneBlocked : Marcel reste prioritaire). Une réponse immédiate à une action passe tout de suite (la plus
--   ancienne s'efface si deux sont déjà là).
-- - « Réduire les mouvements » (Components.reducedMotion) : fondu court, sans glissement. Pas de sélection manette
--   (rien à presser). Texte 20 de référence (30 px à 1080p), plancher 18 px écran (UI/TextCaps, comme l'avertissement).
--
-- API :
--   PhoneNotice.Init(deps)                 -- crée l'écran et se branche sur Notices (Notices.SetPhoneView)
--   PhoneNotice.Push(item): string         -- "Shown" | "Queued" | "Merged" | "Dropped"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MessageCard = require(script.Parent:WaitForChild("MessageCard"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local TextCaps = require(script.Parent:WaitForChild("TextCaps"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 9 -- au-dessus du HUD (7), sous les fenêtres modales (12)
local WIDTH = 260 -- pixels de référence 1280 × 720
local MARGIN_RIGHT = 64 -- zone sûre TV (HudLayout.MarginX)
local TOP = 8 -- sous la barre de Roblox (l'écran est déjà en CoreUISafeInsets)
local GAP = 8
local ICON = 30
local TEXT_SIZE = 20
local TEXT_FLOOR = 18 -- pixels écran (même plancher que le texte de l'avertissement)
local MAX_VISIBLE = 2
local MAX_QUEUE = 6
local NEED = 60 -- hauteur prévue d'une notification de 2 lignes (référence), pour la place au-dessus des boosts
local TICK = 0.1
local ENTER = 0.22
local EXIT = 0.3
local REDUCED = 0.12
local SLIDE = 16

export type Item = {
	text: string,
	key: string?,
	kind: string?,
	icon: string?,
	tone: string?,
	immediate: boolean?,
	maxWait: number?,
	duration: number?,
}

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	avoid: (() -> { GuiObject })?, -- éléments du haut à ne jamais recouvrir (plaques, bandeaux)
	below: (() -> { GuiObject })?, -- éléments sous la pile (boosts) : pas de 2e notification qui les toucherait
}

type Entry = {
	item: Item,
	key: string,
	queuedAt: number,
	endsAt: number,
	frame: Frame?,
	label: TextLabel?,
	scale: UIScale?,
}

local PhoneNotice = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local stack: Frame? = nil
local visible: { Entry } = {} -- la plus récente en premier
local waiting: { Entry } = {}
local running = false
local seq = 0

local function now(): number
	return os.clock()
end

-- Haut de la pile : sous les éléments du haut qui croisent la colonne (UI/OneCueRules.PhoneTop).
local function place()
	local current, column = screen, stack
	if current == nil or column == nil then
		return
	end
	local scale = math.max(current.scale.Scale, 0.01)
	local origin = current.root.AbsolutePosition
	local refWidth = current.root.AbsoluteSize.X / scale
	local left = refWidth - MARGIN_RIGHT - WIDTH
	local boxes: { OneCueRules.Band } = {}
	local reader = deps.avoid
	if reader then
		local ok, list = pcall(reader)
		if ok and typeof(list) == "table" then
			for _, object in list do
				if typeof(object) == "Instance" and object:IsA("GuiObject") and object.Visible then
					local position = (object.AbsolutePosition - origin) / scale
					local size = object.AbsoluteSize / scale
					table.insert(
						boxes,
						{ left = position.X, right = position.X + size.X, bottom = position.Y + size.Y }
					)
				end
			end
		end
	end
	column.Position = UDim2.new(1, -MARGIN_RIGHT, 0, OneCueRules.PhoneTop(TOP, left, left + WIDTH, boxes, GAP))
end

-- Vrai si une notification de plus tient au-dessus des éléments `deps.below` (pile vide : toujours vrai).
local function room(): boolean
	local current, column = screen, stack
	local reader = deps.below
	if current == nil or column == nil or reader == nil or #visible == 0 then
		return true
	end
	local ok, list = pcall(reader)
	if not ok or typeof(list) ~= "table" then
		return true
	end
	local scale = math.max(current.scale.Scale, 0.01)
	local origin = current.root.AbsolutePosition
	local top = (column.AbsolutePosition.Y - origin.Y) / scale
	local bottom = top + column.AbsoluteSize.Y / scale
	local left = (column.AbsolutePosition.X - origin.X) / scale
	local boxes: { OneCueRules.Below } = {}
	for _, object in list do
		if typeof(object) == "Instance" and object:IsA("GuiObject") and object.Visible then
			local position = (object.AbsolutePosition - origin) / scale
			table.insert(
				boxes,
				{ left = position.X, right = position.X + object.AbsoluteSize.X / scale, top = position.Y }
			)
		end
	end
	return OneCueRules.PhoneRoom(top, bottom, NEED, GAP, left, left + WIDTH, boxes)
end

local function build(item: Item, order: number): (Frame, TextLabel, UIScale)
	local color, icon = MessageCard.Style(item.kind)
	local _, ink = MessageCard.Ink(item.kind, item.tone)
	local frame = make("Frame", {
		Name = "Notice",
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
	}) :: Frame
	CarnetKit.Cartouche(frame, color)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, frame)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, frame)
	local iconFrame = Icons.Make(frame, item.icon or icon, {
		Name = "Icon",
		Size = UDim2.fromOffset(ICON, ICON),
		LayoutOrder = 1,
		ZIndex = 3,
	})
	iconFrame.BackgroundTransparency = 1
	local label = make("TextLabel", {
		Name = "Text",
		LayoutOrder = 2,
		Size = UDim2.new(1, -(ICON + 8), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = F.BodyBold,
		TextSize = TEXT_SIZE,
		TextColor3 = ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = item.text,
		ZIndex = 3,
	}, frame) :: TextLabel
	TextCaps.Floor(label, TEXT_FLOOR)
	local scale = make("UIScale", { Name = "Enter", Scale = 1 }, frame) :: UIScale
	return frame, label, scale
end

-- Fondu du cadre, du texte et du contour ; les images de l'icône seulement à la sortie (`images`).
local function fade(frame: Frame, target: number, seconds: number, images: boolean)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, object in frame:GetDescendants() do
		if object:IsA("TextLabel") then
			TweenService:Create(object, info, { TextTransparency = target }):Play()
		elseif images and object:IsA("ImageLabel") then
			TweenService:Create(object, info, { ImageTransparency = target }):Play()
		elseif object:IsA("UIStroke") then
			TweenService:Create(object, info, { Transparency = target }):Play()
		end
	end
	TweenService:Create(frame, info, { BackgroundTransparency = target }):Play()
end

local function show(entry: Entry)
	local column = stack
	if column == nil then
		return
	end
	seq += 1
	local frame, label, scale = build(entry.item, -seq) -- la plus récente en haut
	entry.frame, entry.label, entry.scale = frame, label, scale
	entry.endsAt = now() + (entry.item.duration or OneCueRules.PhoneDuration(entry.item.text))
	table.insert(visible, 1, entry)
	local calm = Components.reducedMotion()
	if calm then
		frame.BackgroundTransparency = 1
		frame.Parent = column
		fade(frame, 0, REDUCED, false)
	else
		-- Glisse du haut : petite entrée (échelle 0,92 -> 1) et fondu, comme une notification de téléphone.
		scale.Scale = 0.92
		frame.BackgroundTransparency = 1
		for _, object in frame:GetDescendants() do
			if object:IsA("TextLabel") then
				object.TextTransparency = 1
			end
		end
		frame.Parent = column
		fade(frame, 0, ENTER, false)
		TweenService:Create(scale, TweenInfo.new(ENTER, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
		local padding = column:FindFirstChildOfClass("UIPadding")
		if padding then
			padding.PaddingTop = UDim.new(0, -SLIDE)
			TweenService:Create(padding, TweenInfo.new(ENTER, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				PaddingTop = UDim.new(0, 0),
			}):Play()
		end
	end
	place()
end

local function hide(entry: Entry)
	local index = table.find(visible, entry)
	if index then
		table.remove(visible, index)
	end
	local frame = entry.frame
	entry.frame = nil
	if frame == nil then
		return
	end
	local seconds = if Components.reducedMotion() then REDUCED else EXIT
	fade(frame, 1, seconds, true)
	task.delay(seconds + 0.05, function()
		frame:Destroy()
	end)
end

local function blocked(): boolean
	local ok, value = pcall(Notices.PhoneBlocked)
	return ok and value == true
end

local function step()
	local t = now()
	if #visible > 0 then
		place() -- un bandeau du haut a pu apparaître : la pile reste dessous
	end
	for index = #visible, 1, -1 do
		local entry = visible[index]
		if t >= entry.endsAt then
			hide(entry)
		end
	end
	for index = #waiting, 1, -1 do
		local entry = waiting[index]
		local wait = entry.item.maxWait
		if typeof(wait) == "number" and t - entry.queuedAt > wait then
			table.remove(waiting, index)
		end
	end
	if #waiting > 0 and #visible < MAX_VISIBLE and not blocked() and room() then
		show(table.remove(waiting, 1) :: Entry)
	end
end

local function ensureLoop()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #visible > 0 or #waiting > 0 do
			local ok, err = pcall(step)
			if not ok then
				warn(`[PhoneNotice] {err}`)
			end
			task.wait(TICK)
		end
		running = false
	end)
end

local function sameKey(list: { Entry }, key: string): Entry?
	for _, entry in list do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

function PhoneNotice.Push(item: Item): string
	if typeof(item) ~= "table" or typeof(item.text) ~= "string" or item.text == "" or stack == nil then
		return "Dropped"
	end
	local key = if typeof(item.key) == "string" and item.key ~= "" then item.key else `#{seq + #waiting + 1}`
	-- Même clé à l'écran : texte remplacé, minuteur relancé ; en attente : texte remplacé.
	local shown = sameKey(visible, key)
	if shown and shown.label then
		shown.item = item
		shown.label.Text = item.text
		shown.endsAt = now() + (item.duration or OneCueRules.PhoneDuration(item.text))
		return "Merged"
	end
	local queued = sameKey(waiting, key)
	if queued then
		queued.item = item
		return "Merged"
	end
	local entry: Entry = { item = item, key = key, queuedAt = now(), endsAt = 0 }
	if item.immediate == true then
		-- Réponse à une action : tout de suite ; la plus ancienne s'efface s'il y en a déjà deux.
		if #visible >= MAX_VISIBLE or not room() then
			hide(visible[#visible])
		end
		show(entry)
		ensureLoop()
		return "Shown"
	end
	table.insert(waiting, entry)
	while #waiting > MAX_QUEUE do
		table.remove(waiting, 1) -- la plus ancienne attente part (information de passage)
	end
	step()
	ensureLoop()
	return if entry.frame then "Shown" else "Queued"
end

function PhoneNotice.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_PhoneNotice",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local column = make("Frame", {
		Name = "Stack",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -MARGIN_RIGHT, 0, TOP),
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, created.root) :: Frame
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, GAP),
	}, column)
	make("UIPadding", { PaddingTop = UDim.new(0, 0) }, column)
	stack = column
	TextCaps.Follow(created.root, created.scale)
	created.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	created.scale:GetPropertyChangedSignal("Scale"):Connect(place)
	place()
	Notices.SetPhoneView({ push = PhoneNotice.Push })
end

return PhoneNotice
