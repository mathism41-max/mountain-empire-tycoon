--!strict
-- ChaletStylesView : onglet « Chalets » de Ma station : tableau des 12 styles des chalets 2 et 3 (DEC-092 ; relecture QA M3 du 2026-12-09 : la Remote ChaletStyle n'avait aucun envoyeur). Propriétaire : ui-ux.
-- Style « Carnet d'Émile » (DEC-076) : lignes Extérieur / Intérieur par chalet, 3 cartes par ligne (nom, état écrit :
-- « ✔ Choisi », « Choisir », « Acheter · 90 000 € », « 🔒 Après : Refuge : toit »). Jamais la couleur seule.
-- Règles :
-- - Affichage et intention seulement : ChaletStyle(chalet, side, style) (Types/Network, schéma
--   Utilities/AfterChaletRequests) ; le serveur décide (AfterChaletRules.CheckStyle, débit, sauvegarde). L'état est relu
--   dans l'attribut Player AfterChaletState (`ac`) avec les règles PURES partagées (Utilities/AfterChaletRules).
-- - Pas assez d'argent : refus expliqué tout de suite (« Il manque 12 000 € »), rien n'est envoyé ; verrou : la raison.
-- - Manette : chaque carte est sélectionnable (Croix) ; la 1re carte possible est choisie à l'ouverture.
--
-- API (UI/StationMenu) :
--   ChaletStylesView.Build(page, deps)
--   ChaletStylesView.Refresh()
--   ChaletStylesView.FirstSelectable(): GuiObject?
--   ChaletStylesView.IsAvailable(): boolean        -- au moins un chalet a le morceau d'un style (onglet affiché)
--   ChaletStylesView.OnResult(result)              -- ActionResult « ChaletStyle »

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AfterChaletModels = require(Shared:WaitForChild("Config"):WaitForChild("AfterChaletModels"))
local AfterChaletRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AfterChaletRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local PurchaseJoyRules = require(script.Parent:WaitForChild("PurchaseJoyRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.Chalets
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

export type Deps = { send: (name: string, ...any) -> boolean, hud: any? }

type Slot = { chalet: number, side: number, style: number, button: TextButton }

local CHALETS = { "Refuge", "Lake" } -- ordre AfterChaletRules (1, 2)
local SIDES = { "Ext", "Int" } -- 1 = extérieur, 2 = intérieur (AfterChaletRules.SideIndex)
local CARD_W, CARD_H, ROW_GAP = 290, 64, 8

local player = Players.LocalPlayer

local ChaletStylesView = {}

local deps: Deps
local holder: Frame? = nil
local emptyLabel: TextLabel? = nil
local blocks: { Frame } = {}
local slots: { Slot } = {}
local pending = false

local function ac(): number
	local value = player:GetAttribute(ATTR.AfterChaletState)
	return if typeof(value) == "number" and value == value then value else 0
end

local function cents(): number
	local value = player:GetAttribute(ATTR.Cents)
	return if typeof(value) == "number" and value == value then value else 0
end

local function styleSpec(chalet: number, side: number, style: number): any
	local models = (AfterChaletModels :: any)[CHALETS[chalet]]
	local list = if models then (if side == 1 then models.exterior else models.interior) else nil
	return if list then list[style] else nil
end

local function sideOpen(state: number, chalet: number, side: number): boolean
	return AfterChaletRules.Has(state, chalet, AfterChaletRules.StylePiece(chalet, side))
end

function ChaletStylesView.IsAvailable(): boolean
	local state = ac()
	for chalet = 1, #CHALETS do
		for side = 1, 2 do
			if sideOpen(state, chalet, side) then
				return true
			end
		end
	end
	return false
end

local function pieceName(chalet: number, piece: number): string
	local names = (S.Pieces :: any)[CHALETS[chalet]]
	local name = if names then names[piece] else nil
	return if typeof(name) == "string" then name else ""
end

-- Texte et fond d'une carte de style (jamais la couleur seule : l'état est écrit).
local function cardState(state: number, chalet: number, side: number, style: number): (string, Color3, boolean)
	local spec = styleSpec(chalet, side, style)
	local name = if spec and typeof(spec.name) == "string" then spec.name else tostring(style)
	if not sideOpen(state, chalet, side) then
		local piece = pieceName(chalet, AfterChaletRules.StylePiece(chalet, side))
		return `{name}\n{Strings.Fill(S.Locked, { piece = piece })}`, CarnetKit.ButtonColors.Off, false
	end
	if AfterChaletRules.Selected(state, chalet, side) == style then
		return `{name}\n{S.Chosen}`, CarnetKit.ButtonColors.Primary, false
	end
	if AfterChaletRules.OwnsStyle(state, chalet, side, style) then
		return `{name}\n{if style == 1 then S.Free else S.Owned}`, CarnetKit.ButtonColors.Secondary, true
	end
	local price = AfterChaletRules.StylePrice(chalet, side, style) or 0
	local priceText = PurchaseJoyRules.MoneyShort(price)
	if cents() < price then
		return `{name}\n{Strings.Fill(S.Funds, { price = PurchaseJoyRules.MoneyShort(price - cents()) })}`,
			CarnetKit.ButtonColors.Off,
			true
	end
	return `{name}\n{Strings.Fill(S.Buy, { price = priceText })}`, CarnetKit.ButtonColors.Go, true
end

local function onPick(slot: Slot)
	if pending then
		return
	end
	local state = ac()
	local chalet, side, style = slot.chalet, slot.side, slot.style
	if not sideOpen(state, chalet, side) then
		Feedback.Play("Refuse", { gui = slot.button })
		Components.call(deps.hud, "Refuse", S.Errors.Locked)
		return
	end
	if AfterChaletRules.Selected(state, chalet, side) == style then
		Feedback.Play("UiBack")
		return
	end
	if not AfterChaletRules.OwnsStyle(state, chalet, side, style) then
		local price = AfterChaletRules.StylePrice(chalet, side, style) or 0
		if cents() < price then
			Feedback.Play("Refuse", { gui = slot.button })
			Components.call(
				deps.hud,
				"Refuse",
				Strings.Fill(S.Funds, { price = PurchaseJoyRules.MoneyShort(price - cents()) })
			)
			return
		end
	end
	pending = deps.send("ChaletStyle", CHALETS[chalet], SIDES[side], style) == true
	if pending then
		Feedback.Play("UiConfirm")
		task.delay(3, function()
			pending = false -- filet : réponse perdue
		end)
	end
end

local function build(page: Frame)
	local frame = make("Frame", {
		Name = "ChaletStyles",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 22,
	}, page) :: Frame
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, ROW_GAP),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, frame)
	holder = frame
	emptyLabel = Components.label(frame, {
		Name = "Empty",
		LayoutOrder = 0,
		Size = UDim2.new(1, -40, 0, 60),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = S.Empty,
		ZIndex = 22,
	}, 22)
	for chalet, id in CHALETS do
		local block = make("Frame", {
			Name = id,
			LayoutOrder = chalet,
			Size = UDim2.new(1, -40, 0, 36 + 2 * (CARD_H + ROW_GAP)),
			ZIndex = 22,
		}, frame) :: Frame
		CarnetKit.Cartouche(block, K.Leather, K.PaperLight)
		Components.label(block, {
			Name = "Title",
			Position = UDim2.fromOffset(12, 2),
			Size = UDim2.new(1, -24, 0, 32),
			FontFace = F.Hand,
			TextColor3 = K.GoldInk,
			Text = (S.Names :: any)[id] or id,
			ZIndex = 23,
		}, 26)
		for side = 1, 2 do
			local y = 36 + (side - 1) * (CARD_H + ROW_GAP)
			Components.label(block, {
				Name = "Side" .. SIDES[side],
				Position = UDim2.fromOffset(12, y),
				Size = UDim2.fromOffset(110, CARD_H),
				FontFace = F.Hand,
				TextColor3 = K.Ink,
				Text = (S.Sides :: any)[SIDES[side]],
				ZIndex = 23,
			}, 22)
			for style = 1, 3 do
				local button = RefonteKit.Button(block, "", CarnetKit.ButtonColors.Secondary, {
					Name = `Style{SIDES[side]}{style}`,
					Position = UDim2.fromOffset(130 + (style - 1) * (CARD_W + 10), y),
					Size = UDim2.fromOffset(CARD_W, CARD_H),
					ZIndex = 23,
				})
				CarnetKit.DressButton(button)
				button.FontFace = F.Body
				local slot: Slot = { chalet = chalet, side = side, style = style, button = button }
				button.Activated:Connect(function()
					onPick(slot)
				end)
				table.insert(slots, slot)
			end
		end
		blocks[chalet] = block
	end
	Components.label(frame, {
		Name = "Help",
		LayoutOrder = 10,
		Size = UDim2.new(1, -40, 0, 30),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = S.Help,
		ZIndex = 22,
	}, 20)
end

function ChaletStylesView.Build(page: Frame, dependencies: Deps)
	deps = dependencies
	if holder == nil then
		build(page)
	end
	ChaletStylesView.Refresh()
end

function ChaletStylesView.Refresh()
	if holder == nil then
		return
	end
	local state = ac()
	local any = false
	for chalet, block in blocks do
		local shown = sideOpen(state, chalet, 1) or sideOpen(state, chalet, 2)
		block.Visible = shown
		any = any or shown
	end
	if emptyLabel then
		emptyLabel.Visible = not any
	end
	for _, slot in slots do
		local text, color, active = cardState(state, slot.chalet, slot.side, slot.style)
		slot.button.Text = text
		slot.button.BackgroundColor3 = color
		slot.button.TextColor3 = if active or color == CarnetKit.ButtonColors.Primary then K.Ink else K.InkSoft
		slot.button.Selectable = blocks[slot.chalet].Visible
	end
end

function ChaletStylesView.FirstSelectable(): GuiObject?
	for _, slot in slots do
		if slot.button.Selectable and slot.button.Visible and blocks[slot.chalet].Visible then
			local _, _, active = cardState(ac(), slot.chalet, slot.side, slot.style)
			if active then
				return slot.button
			end
		end
	end
	for _, slot in slots do
		if slot.button.Selectable and blocks[slot.chalet].Visible then
			return slot.button
		end
	end
	return nil
end

function ChaletStylesView.OnResult(result: any)
	pending = false
	local chaletId = if typeof(result.chalet) == "string" then result.chalet else nil
	local chalet = if chaletId then table.find(CHALETS, chaletId) else nil
	local side = if typeof(result.side) == "string" then table.find(SIDES, result.side) else nil
	local style = if typeof(result.style) == "number" then result.style else nil
	if result.ok then
		local spec = if chalet and side and style then styleSpec(chalet, side, style) else nil
		local name = if chaletId then (S.Names :: any)[chaletId] else nil
		local paid = typeof(result.cost) == "number" and result.cost > 0
		Feedback.Play(if paid then "Upgrade" else "UiConfirm")
		if spec and typeof(name) == "string" then
			Components.call(
				deps.hud,
				"Toast",
				Strings.Fill(if paid then S.Bought else S.Changed, { chalet = name, style = spec.name })
			)
		end
	else
		Feedback.Play("Refuse")
		local code = if typeof(result.error) == "string" then result.error else "Default"
		local text = (S.Errors :: any)[code]
		Components.call(deps.hud, "Refuse", if typeof(text) == "string" then text else S.Errors.Default)
	end
	task.delay(0.15, ChaletStylesView.Refresh)
end

return ChaletStylesView
