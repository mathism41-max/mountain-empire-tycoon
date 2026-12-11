--!strict
-- PotionsWindow : fenêtres des objets à lancer (DEC-136 point 2, COFFRES_V7 §4, §5) : onglet « Potions » de la Boutique (chocolat, thermos, affiche, aurore, radio) et proposition « Utiliser maintenant / Garder » à la fin de l'ouverture d'un coffre qui en donne. Propriétaire : ui-ux.
-- Contrat : Types/Consumables ; contrôleur Controllers/ConsumablesController (Use, GetView, Now, Changed, Result),
-- retrouvé tard (aucun require croisé). Règles pures : UI/PotionsRules (tests/unit/PotionsUi.spec). Textes :
-- Strings.Potions (12 codes de refus, FR et EN).
--
-- Règles :
-- - Intentions seulement : « Boire », « Afficher », « Lancer » -> ConsumablesController.Use(id) ; le serveur décide
--   (réponse Result). Refus local (Use) ou du serveur : phrase du code sous les lignes (encre rouge + « Refuse »),
--   jamais muet (DEC-018). Réussite : message (file UI/Notices, immédiat), son BoostOn, la fenêtre de proposition
--   passe la ligne en « ✔ Fait » et se ferme quand plus rien n'est à proposer.
-- - ÉTEINT tant que le serveur ne publie pas les charges (vue `available` = false, Features.ItemsV7) : pas d'onglet,
--   aucune proposition.
-- - Onglet de la Boutique (UI/ShopTabs, L1 / R1) : 4 lignes en ordre figé (icône + charges, nom, effet, état, bouton) et
--   la radio si elle est à toi. Le bouton reste sélectionnable même s'il ne peut rien (il dit pourquoi), couleur
--   « Off » + état écrit : jamais la couleur seule. Minuteurs à 1 Hz, seulement fenêtre ouverte.
-- - Proposition après un coffre (ChestController -> PotionsWindow.OfferFromChest à la fermeture de l'ouverture) : objets
--   gagnés (bonus ou objet) qu'on peut lancer maintenant (UI/PotionsRules.Offers) ; un seul : « Utiliser maintenant » ;
--   plusieurs : un bouton par ligne. « Garder » (ou Rond) ferme : l'objet reste dans la Boutique, onglet Potions (dit
--   sur la fenêtre). Rien pendant une cinématique (deps.isBlocked) : l'objet est gardé, un message le dit. Relecture QA
--   (S2) : les boutons « lancer » ne répondent qu'après PotionsRules.OfferArmSeconds (Croix tapée pour passer
--   l'ouverture : rien n'est lancé) ; « Garder » et Rond tout de suite.
-- - Manette PS5 d'abord : RefonteKit.Window (SelectionGroup fermé, Rond ferme, flou MenuBlur), sélection posée à
--   l'ouverture sur la 1re action possible, voisins haut / bas posés à la main. « Réduire les mouvements » : la
--   cascade d'entrée et l'agrandissement sont coupés par MenuKit / RefonteKit.
--
-- API (UI/Refonte, ChestController) :
--   PotionsWindow.Init(deps)                  -- { input?, getUiScalePreference?, uiScaleChanged?, isBlocked? }
--   PotionsWindow.IsOn(): boolean             -- onglet « Potions » à montrer (ItemsV7 publié pour ce joueur)
--   PotionsWindow.Open()                      -- onglet « Potions » de la Boutique
--   PotionsWindow.Close() / CloseAll()        -- l'onglet / l'onglet et la proposition
--   PotionsWindow.IsOpen(): boolean           -- l'une des deux fenêtres est ouverte
--   PotionsWindow.OfferFromChest(bonuses, cards) -- fin d'une ouverture de coffres (Types/Chest.OpenPayload.bonuses,
--                                                --   cartes { id, duplicate? })
--   PotionsWindow.Use(id): boolean            -- lancer depuis un autre écran (minuteur du HUD) ; refus affiché

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ConsumableViewRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ConsumableViewRules"))
local EconomyShop = require(Config:WaitForChild("EconomyShop"))
local ItemCapabilities = require(Config:WaitForChild("ItemCapabilities"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PotionsRules = require(script.Parent:WaitForChild("PotionsRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local ShopTabs = require(script.Parent:WaitForChild("ShopTabs"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local P = Strings.Potions
local make = Components.make

local SHELF_ORDER = 18 -- comme le menu des coffres et le cadeau du jour (jamais ouverts ensemble)
local OFFER_ORDER = 19 -- au-dessus du menu des coffres (18) s'il est resté ouvert sous l'ouverture
local SHELF_SIZE = Vector2.new(860, 560)
local OFFER_WIDTH = 760
local ROW_H = 78
local ROW_STEP = 84
local RESULT_WAIT = 6 -- s : une réponse plus tardive n'est plus attachée à la fenêtre (message seul)

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isBlocked: (() -> boolean)?, -- cinématique : aucune proposition
}

type Row = {
	id: string,
	frame: Frame,
	button: TextButton,
	name: TextLabel,
	status: TextLabel,
	effect: TextLabel,
	badge: TextLabel,
	done: boolean, -- proposition : déjà lancé
	usable: boolean, -- d'après la vue (mêmes règles que le serveur) : bouton « Go », sinon « Off »
}

type Screen = {
	gui: ScreenGui,
	win: RefonteKit.Window,
	rows: { Row },
	message: TextLabel,
	hints: MenuKit.HintBar,
	hintKey: string,
}

local player = Players.LocalPlayer

local PotionsWindow = {}

local deps: Deps = {}
local started = false
local ctrl: any = nil
local shelf: Screen? = nil
local offer: Screen? = nil
local intro: TextLabel? = nil
local radioLine: TextLabel? = nil
local keepButton: TextButton? = nil
local closeButton: MenuKit.CloseButton? = nil
local tabs: ShopTabs.Bar? = nil
local offerLayout: ((count: number) -> ())? = nil
local offerIds: { string } = {}
local lastAsk: { id: string, at: number }? = nil -- dernière demande envoyée d'ici (réponse attendue)
local offerOpenedAt = -math.huge -- os.clock() de la dernière proposition (QA : boutons « lancer » armés après un délai)

local function controller(): any?
	if ctrl == nil then
		local client = script.Parent.Parent
		local folder = if client then client:FindFirstChild("Controllers") else nil
		local module = if folder then folder:FindFirstChild("ConsumablesController") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			if ok then
				ctrl = result
			else
				warn(`[PotionsWindow] ConsumablesController : {result}`)
			end
		end
	end
	return ctrl
end

local function view(): any?
	local value = Components.call(controller(), "GetView")
	return if typeof(value) == "table" then value else nil
end

local function now(): number
	local value = Components.call(controller(), "Now")
	return if typeof(value) == "number" then value else os.time()
end

local function fill(template: string, values: { [string]: string | number }): string
	return Strings.Fill(template, values)
end

local function effectText(id: string): string
	local values = PotionsRules.EffectValues(id, ItemCapabilities.Potions, EconomyShop.Surprises)
	return fill((P.Effects :: any)[id] or "", values)
end

-- Phrase d'un refus (code normalisé) avec le temps d'attente s'il est connu.
local function refusalText(code: unknown, waitSeconds: number?): string
	local key = PotionsRules.RefusalKey(code)
	local waitText = if waitSeconds
			and waitSeconds > 0
			and PotionsRules.RefusalWaits(key)
		then PotionsRules.Wait(waitSeconds, P.Wait :: any)
		else nil
	return Strings.PotionRefusal(key, waitText)
end

local function anyOpen(): boolean
	local a, b = shelf, offer
	return (a ~= nil and a.win.isOpen()) or (b ~= nil and b.win.isOpen())
end

-- ===== Construction =====

local function buildRow(parent: Instance, id: string, order: number): Row
	local frame = make("Frame", {
		Name = id,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, (order - 1) * ROW_STEP),
		Size = UDim2.new(1, 0, 0, ROW_H),
		ZIndex = 22,
	}, parent) :: Frame
	local card = make("Frame", {
		Name = "Card",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 22,
	}, frame) :: Frame
	CarnetKit.Cartouche(card, K.PaperEdge, K.PaperLight)
	Icons.Make(frame, PotionsRules.IconKeys[id], {
		Position = UDim2.fromOffset(12, 13),
		Size = UDim2.fromOffset(52, 52),
		ZIndex = 23,
	})
	local badge = Components.label(frame, {
		Name = "Charges",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(62, 62),
		Size = UDim2.fromOffset(40, 24),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0,
		FontFace = F.BodyBold,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 25,
	}, 18)
	Components.corner(badge, 0.5)
	local name = Components.label(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(84, 6),
		Size = UDim2.fromOffset(250, 34),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = (P.Names :: any)[id] or id,
		ZIndex = 23,
	}, 26)
	local status = Components.label(frame, {
		Name = "Status",
		Position = UDim2.fromOffset(340, 10),
		Size = UDim2.new(1, -530, 0, 28),
		FontFace = F.BodyBold,
		TextColor3 = K.InkSoft,
		ZIndex = 23,
	}, 19)
	local effect = Components.label(frame, {
		Name = "Effect",
		Position = UDim2.fromOffset(84, 42),
		Size = UDim2.new(1, -270, 0, 28),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		Text = effectText(id),
		ZIndex = 23,
	}, 18)
	local button = RefonteKit.Button(frame, (P.Verbs :: any)[id] or "", K.Brass, {
		Name = "Use",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(170, 50),
		ZIndex = 24,
	})
	CarnetKit.DressButton(button, true)
	return {
		id = id,
		frame = frame,
		button = button,
		name = name,
		status = status,
		effect = effect,
		badge = badge,
		done = false,
		usable = false,
	}
end

local function buildScreen(
	name: string,
	order: number,
	size: Vector2,
	callbacks: RefonteKit.WindowCallbacks
): (ScreenGui, RefonteKit.Window)
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local scaled = Components.scaledScreen(playerGui, name, order, deps.getUiScalePreference or function(): number
		return 1
	end, deps.uiScaleChanged)
	scaled.gui.Enabled = true
	local win = RefonteKit.Window(scaled.root, name, size, callbacks)
	CarnetKit.DressWindow(win)
	return scaled.gui, win
end

local function messageLabel(parent: Instance, y: number): TextLabel
	return Components.label(parent, {
		Name = "Message",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 40),
		FontFace = F.BodyBold,
		TextColor3 = K.RedInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 23,
	}, 20)
end

-- ===== Mise à jour des lignes =====

local function setMessage(screen: Screen?, text: string?, good: boolean?)
	if screen == nil then
		return
	end
	screen.message.Text = text or ""
	screen.message.TextColor3 = if good then K.ForestInk else K.RedInk
	screen.message.Visible = text ~= nil and text ~= ""
end

local function paintRow(row: Row, v: any, t: number, offerMode: boolean)
	local state: PotionsRules.RowState
	local charges: number? = nil
	if row.id == PotionsRules.AuroraId then
		state = PotionsRules.AuroraRow(v.aurora, t)
	else
		local potion: any = nil
		for _, item in v.potions do
			if item.id == row.id then
				potion = item
			end
		end
		if potion == nil then
			state = { kind = "Blocked", canUse = false, refusal = "Invalid" }
		else
			state = PotionsRules.PotionRow(potion, t, v.cocoaCups)
			charges = tonumber(potion.charges) or 0
		end
	end
	local S: any = P.Status
	local text, ink = "", K.InkSoft
	local kind = state.kind
	if kind == "Ready" then
		text, ink = S.Ready, K.ForestInk
	elseif kind == "Active" then
		local cups = state.cups or 0
		text = if cups >= 2
			then fill(S.ActiveCups, { n = cups, time = PotionsRules.Clock(state.seconds or 0) })
			else fill(S.Active, { time = PotionsRules.Clock(state.seconds or 0) })
		ink = K.GoldInk
	elseif kind == "None" then
		text, ink = S.None, K.LockedInk
	elseif kind == "Gift" then
		text, ink = S.Gift, K.ForestInk
	elseif kind == "Sky" then
		text, ink = fill(S.Sky, { time = PotionsRules.Clock(state.seconds or 0) }), K.BlueInk
	elseif kind == "Recharging" then
		text, ink = fill(S.Recharging, { time = PotionsRules.Wait(state.seconds or 0, P.Wait :: any) }), K.LockedInk
	elseif kind == "Resting" then
		text, ink = fill(S.Resting, { time = PotionsRules.Wait(state.seconds or 0, P.Wait :: any) }), K.LockedInk
	else
		text, ink = refusalText(state.refusal), K.RedInk
	end
	if row.done then
		text, ink = P.Offer.Used, K.ForestInk
	end
	row.status.Text = text
	row.status.TextColor3 = ink
	row.badge.Visible = charges ~= nil
	if charges ~= nil then
		row.badge.Text = if charges > 0 then fill(P.Charges, { n = charges }) else P.NoCharge
		row.badge.BackgroundColor3 = if charges > 0 then K.LeatherDark else K.LockedInk
	end
	local usable = state.canUse and not row.done
	row.usable = usable
	row.button.BackgroundColor3 = if usable then CarnetKit.ButtonColors.Go else CarnetKit.ButtonColors.Off
	if offerMode then
		row.button.Text = if row.done
			then P.Offer.Used
			elseif #offerIds == 1 then P.Offer.Use
			else (P.Verbs :: any)[row.id] or P.Offer.UseShort
	end
end

-- Voisins haut / bas des boutons visibles, dans l'ordre (« Garder » en dernier pour la proposition).
local function chain(buttons: { GuiObject })
	for index, button in buttons do
		button.NextSelectionUp = buttons[index - 1]
		button.NextSelectionDown = buttons[index + 1]
	end
end

local function refreshHints(screen: Screen, offerMode: boolean)
	local device = MenuKit.Device(deps.input)
	local multi = tabs ~= nil and (tabs :: ShopTabs.Bar).other(1) ~= nil
	local key = `{device}|{offerMode}|{multi}`
	if key == screen.hintKey then
		return
	end
	screen.hintKey = key
	local H: any = P.Hints
	local list = { { pads = { "ButtonA" }, keys = {}, text = H.Use } }
	if not offerMode and multi then
		table.insert(list, { pads = { "ButtonL1", "ButtonR1" }, keys = {}, text = H.Tabs })
	end
	table.insert(list, { pads = { "ButtonB" }, keys = { "Backspace" }, text = if offerMode then H.Keep else H.Close })
	screen.hints.set(list :: any, device, nil, Strings.MenusV2.Hints.ClickOr)
	local close = closeButton
	if close and not offerMode then
		close.set(device)
	end
end

local function refreshShelf()
	local screen = shelf
	local v = view()
	if screen == nil or v == nil then
		return
	end
	local t = now()
	local anything = v.aurora.owned == true or v.aurora.gift == true
	for _, row in screen.rows do
		paintRow(row, v, t, false)
	end
	for _, potion in v.potions do
		if (tonumber(potion.charges) or 0) > 0 or potion.active == true then
			anything = true
		end
	end
	local label = intro
	if label then
		label.Text = if anything then P.Intro else P.Empty
	end
	local radio = radioLine
	if radio then
		radio.Visible = v.radio.owned == true
		radio.Text = fill(P.Radio, { pct = EconomyShop.Radio.ClientPct })
	end
	if tabs then
		(tabs :: ShopTabs.Bar).refresh()
	end
	refreshHints(screen, false)
end

local function refreshOffer()
	local screen = offer
	local v = view()
	if screen == nil or v == nil then
		return
	end
	local t = now()
	for _, row in screen.rows do
		if row.frame.Visible then
			paintRow(row, v, t, true)
		end
	end
	refreshHints(screen, true)
end

local function refresh()
	if shelf and shelf.win.isOpen() then
		refreshShelf()
	end
	if offer and offer.win.isOpen() then
		refreshOffer()
	end
end

-- ===== Lancer =====

local function screenOf(button: GuiObject): Screen?
	for _, screen in { shelf, offer } do
		if screen and button:IsDescendantOf(screen.gui) then
			return screen
		end
	end
	return nil
end

local function firstUsable(screen: Screen): GuiObject?
	for _, row in screen.rows do
		if row.frame.Visible and row.usable then
			return row.button
		end
	end
	return nil
end

local function use(id: string, from: GuiObject?): boolean
	local screen = if from then screenOf(from) else nil
	local c = controller()
	if c == nil then
		Feedback.Play("Refuse", { gui = from })
		setMessage(screen, refusalText("Unavailable"))
		return false
	end
	local ok, sent, refusal, waitSeconds = pcall(c.Use, id)
	if not ok then
		warn(`[PotionsWindow] Use({id}) : {sent}`)
		sent, refusal = false, "Invalid"
	end
	if sent == true then
		lastAsk = { id = id, at = os.clock() }
		Feedback.Play("UiConfirm", { gui = from })
		setMessage(screen, nil)
		return true
	end
	Feedback.Play("Refuse", { gui = from })
	local text = refusalText(refusal, if typeof(waitSeconds) == "number" then waitSeconds else nil)
	if screen then
		setMessage(screen, text)
	else
		Notices.Toast(text, { key = "PotionRefuse", immediate = true, tone = "error", kind = "Error" })
	end
	return false
end

local function onResult(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local ask = lastAsk
	local mine = ask ~= nil and os.clock() - ask.at <= RESULT_WAIT
	local id = if typeof(result.item) == "string" then result.item elseif ask then ask.id else nil
	lastAsk = nil
	local target: Screen? = nil
	if offer and offer.win.isOpen() then
		target = offer
	elseif shelf and shelf.win.isOpen() then
		target = shelf
	end
	if result.ok == true and id ~= nil then
		local values = PotionsRules.EffectValues(id, ItemCapabilities.Potions, EconomyShop.Surprises)
		local done = (P.Done :: any)[id]
		Feedback.Play("BoostOn")
		if typeof(done) == "string" then
			Notices.Toast(fill(done, values), {
				key = `PotionDone:{id}`,
				immediate = true,
				kind = "Success",
				icon = PotionsRules.IconKeys[id],
			})
		end
		local screen = offer
		if screen and screen.win.isOpen() then
			local left = 0
			for _, row in screen.rows do
				if row.id == id then
					row.done = true
				end
				if row.frame.Visible and not row.done then
					left += 1
				end
			end
			refreshOffer()
			if left == 0 then
				task.delay(0.6, function()
					if offer and offer.win.isOpen() then
						offer.win.close()
					end
				end)
			else
				local next = firstUsable(screen) or keepButton
				screen.win.select(next)
			end
		end
		setMessage(target, nil)
		refresh()
		return
	end
	if not mine and target == nil then
		return -- réponse à une demande d'un autre écran (sac, minuteur) : ce module ne dit rien
	end
	local text = refusalText(result.error, if typeof(result.waitSeconds) == "number" then result.waitSeconds else nil)
	Feedback.Play("Refuse")
	if target then
		setMessage(target, text)
	else
		Notices.Toast(text, { key = "PotionRefuse", immediate = true, tone = "error", kind = "Error" })
	end
	refresh()
end

-- ===== Fenêtres =====

-- Autre onglet de la Boutique (L1 / R1 ou intercalaire) : cette fenêtre se ferme, l'autre s'ouvre (UI/ShopTabs).
local function switchTab(target: ShopTabs.Tab?)
	local screen = shelf
	if target == nil or target == "Potions" or screen == nil or not screen.win.isOpen() then
		return
	end
	Feedback.Play("UiConfirm")
	screen.win.close()
	ShopTabs.Open(target)
end

local function buildShelf()
	local gui, win = buildScreen("MET_Potions", SHELF_ORDER, SHELF_SIZE, {
		onClose = function()
			setMessage(shelf, nil)
		end,
		onTab = function(direction: number)
			local bar = tabs
			switchTab(if bar then bar.other(direction) else nil)
		end,
	})
	win.title.Text = P.Title
	local body = win.body
	intro = Components.label(body, {
		Name = "Intro",
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, -180, 0, 28),
		FontFace = F.Hand,
		TextColor3 = K.InkSoft,
		ZIndex = 23,
	}, 22)
	local list = make("Frame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 0, ROW_STEP * #PotionsRules.Order),
		ZIndex = 22,
	}, body) :: Frame
	local rows: { Row } = {}
	local buttons: { GuiObject } = {}
	for index, id in PotionsRules.Order do
		local row = buildRow(list, id, index)
		row.button.Activated:Connect(function()
			use(id, row.button)
		end)
		table.insert(rows, row)
		table.insert(buttons, row.button)
	end
	chain(buttons)
	radioLine = Components.label(body, {
		Name = "Radio",
		Position = UDim2.fromOffset(0, 50 + ROW_STEP * #PotionsRules.Order),
		Size = UDim2.new(1, 0, 0, 28),
		FontFace = F.BodyBold,
		TextColor3 = K.GoldInk,
		Visible = false,
		ZIndex = 23,
	}, 20)
	local message = messageLabel(body, 50 + ROW_STEP * #PotionsRules.Order + 30)
	closeButton = MenuKit.CloseButton(
		win.frame,
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -24, 0, 12),
			ZIndex = 26,
		},
		K.LeatherDark,
		function()
			win.close()
		end
	)
	local hints = MenuKit.HintBar(win.frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -80, 0, 36),
		ZIndex = 26,
	}, K.Ink)
	tabs = ShopTabs.Attach(win, "Potions", {
		input = deps.input,
		hasChests = function(): boolean
			return ShopTabs.IsOn("Chests") -- ouvreur enregistré par UI/Refonte (ChestPicker.IsOn)
		end,
		onSwitch = switchTab,
	})
	MenuKit.InteractiveAll(win.frame)
	shelf = { gui = gui, win = win, rows = rows, message = message, hints = hints, hintKey = "" }
end

local function buildOffer()
	local gui, win = buildScreen("MET_PotionOffer", OFFER_ORDER, Vector2.new(OFFER_WIDTH, 300), {
		onClose = function()
			table.clear(offerIds)
			setMessage(offer, nil)
		end,
	})
	win.title.Text = P.Offer.Title
	local body = win.body
	local list = make("Frame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, ROW_STEP * #PotionsRules.Order),
		ZIndex = 22,
	}, body) :: Frame
	local rows: { Row } = {}
	for index, id in PotionsRules.Order do
		local row = buildRow(list, id, index)
		row.frame.Visible = false
		row.button.Activated:Connect(function()
			-- QA ItemsV7 (S2) : Croix tapée pour passer l'ouverture du coffre ignorée les 0,6 premières secondes.
			if not row.done and PotionsRules.OfferArmed(offerOpenedAt, os.clock()) then
				use(id, row.button)
			end
		end)
		table.insert(rows, row)
	end
	local note = Components.label(body, {
		Name = "Note",
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = P.Offer.Note,
		ZIndex = 23,
	}, 18)
	local keep = RefonteKit.Button(body, P.Offer.Keep, K.PaperLight, {
		Name = "Keep",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(200, 48),
		ZIndex = 24,
	})
	CarnetKit.DressButton(keep, false)
	keep.Activated:Connect(function()
		win.close()
	end)
	keepButton = keep
	local message = messageLabel(body, 0)
	local hints = MenuKit.HintBar(win.frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -80, 0, 36),
		ZIndex = 26,
	}, K.Ink)
	MenuKit.InteractiveAll(win.frame)
	offer = { gui = gui, win = win, rows = rows, message = message, hints = hints, hintKey = "" }
	-- Mise en page selon le nombre de lignes visibles (posée à chaque proposition) : note, message, « Garder », puis
	-- la barre d'aides au pied de la fenêtre.
	local function layout(count: number)
		local rowsBottom = 24 + count * ROW_STEP
		note.Position = UDim2.fromOffset(0, rowsBottom + 2)
		message.Position = UDim2.fromOffset(0, rowsBottom + 30)
		keep.Position = UDim2.new(0.5, 0, 0, rowsBottom + 74)
		win.frame.Size = UDim2.fromOffset(OFFER_WIDTH, 40 + rowsBottom + 74 + 48 + 76)
	end
	offerLayout = layout
	layout(1)
end

local function ensureBuilt()
	if shelf == nil then
		buildShelf()
	end
	if offer == nil then
		buildOffer()
	end
end

-- ===== API =====

function PotionsWindow.Init(dependencies: Deps?)
	if started then
		return
	end
	started = true
	deps = dependencies or {}
	local c = controller()
	if c == nil then
		warn("[PotionsWindow] ConsumablesController introuvable : onglet Potions éteint")
		return
	end
	Components.connect(c, "Changed", function()
		refresh()
	end)
	Components.connect(c, "Result", onResult)
	Components.connect(deps.input, "DeviceChanged", function()
		for _, screen in { shelf, offer } do
			if screen then
				screen.hintKey = ""
			end
		end
		refresh()
	end)
	-- Comptes à rebours à 1 Hz, seulement pendant qu'une fenêtre est ouverte.
	task.spawn(function()
		while true do
			task.wait(1)
			if anyOpen() then
				pcall(refresh)
			end
		end
	end)
end

function PotionsWindow.IsOn(): boolean
	local v = view()
	return v ~= nil and v.available == true
end

function PotionsWindow.Open()
	if not PotionsWindow.IsOn() then
		return
	end
	ensureBuilt()
	local screen = shelf
	if screen == nil then
		return
	end
	if offer and offer.win.isOpen() then
		offer.win.close()
	end
	setMessage(screen, nil)
	refreshShelf()
	local target = firstUsable(screen) or screen.rows[1].button
	screen.win.open(target)
	local items: { GuiObject? } = {}
	for _, row in screen.rows do
		table.insert(items, row.frame)
	end
	MenuKit.Cascade(items, 10)
end

function PotionsWindow.Close()
	if shelf then
		shelf.win.close()
	end
end

function PotionsWindow.CloseAll()
	PotionsWindow.Close()
	if offer then
		offer.win.close()
	end
end

function PotionsWindow.IsOpen(): boolean
	return anyOpen()
end

function PotionsWindow.Use(id: string): boolean
	return use(id, nil)
end

function PotionsWindow.OfferFromChest(bonuses: unknown, cards: unknown)
	local v = view()
	if v == nil or v.available ~= true then
		return
	end
	local candidates = PotionsRules.Candidates(bonuses, cards, EconomyShop.ChestBonus.Bonuses)
	if #candidates == 0 then
		return
	end
	local ids = PotionsRules.Offers(candidates, function(id: string): boolean
		local ok = ConsumableViewRules.Check(v, id)
		return ok
	end)
	if #ids == 0 then
		return
	end
	local blocked = deps.isBlocked
	local busy = false
	if blocked then
		local ok, value = pcall(blocked)
		busy = ok and value == true
	end
	if busy then
		-- Cinématique : rien à l'écran ; l'objet est gardé et le message le dit (il passe après la cinématique).
		Notices.Toast(P.Offer.Note, { key = "PotionKept", priority = Notices.Priority.Progress, kind = "Info" })
		return
	end
	ensureBuilt()
	local screen = offer
	if screen == nil then
		return
	end
	if shelf and shelf.win.isOpen() then
		shelf.win.close()
	end
	table.clear(offerIds)
	for _, id in ids do
		table.insert(offerIds, id)
	end
	local order = 0
	local buttons: { GuiObject } = {}
	for _, row in screen.rows do
		local shown = table.find(ids, row.id) ~= nil
		row.done = false
		row.frame.Visible = shown
		if shown then
			order += 1
			row.frame.Position = UDim2.fromOffset(0, (order - 1) * ROW_STEP)
			table.insert(buttons, row.button)
		end
	end
	if keepButton then
		table.insert(buttons, keepButton :: TextButton)
	end
	chain(buttons)
	local layout = offerLayout
	if layout then
		layout(order)
	end
	setMessage(screen, nil)
	screen.hintKey = ""
	refreshOffer()
	offerOpenedAt = os.clock()
	screen.win.open(firstUsable(screen) or keepButton)
	Feedback.Play("BoostGet", { gui = screen.win.frame })
end

return PotionsWindow
