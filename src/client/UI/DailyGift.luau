--!strict
-- DailyGift : fenêtre « Cadeau du jour » (7 jours, maquette a) et boosts gratuits (Fête ×2, Vitesse ; maquette c). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §4 et §7 ; ARBRE_COMPETENCES_XP.md §3.1 et §3.2 ; DEC-047 (rien ne repart
-- à zéro si un jour est manqué ; on reprend au jour suivant du cycle, la série ne baisse jamais) ; D11 (boosts
-- GRATUITS seulement, aucune mention de Robux, aucun « passer un jour »).
-- Contrats : PlayerAttributes DailyNextDay, DailyStreak, DailyReadyAt, BoostStock, PartyEndsAt, SpeedEndsAt,
-- PartyLeftToday ; Remotes DailyGiftOpen() et BoostActivate(kind) ; ActionResult.gift (Types/Refonte.DailyGiftResult).
-- Touches : Croix = Récupérer / Utiliser (bouton choisi), croix = changer de bouton, Rond = Plus tard (fermer).
-- Après un cadeau qui donne un boost, la sélection passe sur « Utiliser » de ce boost : l'utiliser tout de suite
-- (Croix) ou le garder (Rond) — même choix que la maquette, sans fenêtre de plus.
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7.1 n° 7, 2026-12-09) : fenêtre de cuir et page de papier
-- (CarnetKit.DressWindow), jours en cartouches de papier bordées de cuir (jour 7 : laiton ; jour du jour : or foncé
-- épais et carte soulevée ; jours pris : papier ombré + coche verte), textes à l'encre, boutons Carnet. Règle pure du
-- style d'un jour : CarnetRules.DayCard (testée par Carnet1.spec).
-- Menus v2 (DEC-113, carnet A, 2026-12-09) : socle commun MenuKit (bouton Fermer en haut à droite, barre d'aides de
-- touches en bas, survol et pression) ; aides : MenuRules.GiftHints (testée par MenusV2.spec).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local D = Strings.Refonte.Daily
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 12

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Card = { frame: Frame, check: TextLabel, label: TextLabel, day: TextLabel, stroke: UIStroke, scale: UIScale }
type BoostRow = { use: TextButton, state: TextLabel }

local player = Players.LocalPlayer

local DailyGift = {}

local deps: Deps
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local cards: { Card } = {}
local claim: TextButton
local later: TextButton
local streak: TextLabel
local countdown: TextLabel
local partyLeft: TextLabel
local boostRows: { [string]: BoostRow } = {}
local pending = false
local hintBar: MenuKit.HintBar? = nil
local closeButton: MenuKit.CloseButton? = nil
local hintKey = ""

-- Aides de touches et glyphe du bouton Fermer selon l'entrée (refaites seulement si quelque chose a changé).
local function refreshHints(ready: boolean)
	local current = MenuKit.Device(deps.input)
	local key = `{current}|{ready}`
	if key == hintKey then
		return
	end
	hintKey = key
	if hintBar then
		hintBar.set(
			MenuRules.GiftHints(ready, { Choose = Strings.MenusV2.Hints.Choose, Later = D.Later, Close = D.Close }),
			current,
			nil,
			Strings.MenusV2.Hints.ClickOr
		)
	end
	if closeButton then
		closeButton.set(current)
	end
end

-- Contenu affiché d'un jour (sans montant : il dépend du revenu de référence, décidé par le serveur à l'ouverture).
local function dayContent(spec: any): (string, string)
	local hasMoney = spec.moneyMinutes ~= nil or spec.moneyMinCents ~= nil
	if spec.decor ~= nil then
		local text = if spec.decor == "Rare" then D.DecorRare else D.Decor
		return "Gift", if hasMoney then `{text} + {D.Money}` else text
	elseif spec.partySeconds ~= nil and hasMoney then
		return "Party", Strings.Fill(D.MoneyPlus, { boost = D.PartyShort })
	elseif spec.partySeconds ~= nil then
		return "Party", Strings.Fill(D.Party, { min = math.floor(spec.partySeconds / 60) })
	elseif spec.speedSeconds ~= nil and hasMoney then
		-- DEC-061 : jour 1 = argent + boost Vitesse. Carte de 110 px : « Argent + Vitesse » (2 lignes au plus) ; la
		-- durée est écrite dans « Tes boosts gratuits » une fois reçu.
		return "Speed", Strings.Fill(D.MoneyPlus, { boost = D.SpeedShort })
	elseif spec.speedSeconds ~= nil then
		return "Speed", Strings.Fill(D.Speed, { min = math.floor(spec.speedSeconds / 60) })
	end
	return "Coin", D.Money
end

local function isReady(): boolean
	if player:GetAttribute(ATTR.DailyReadyAt) == nil then
		return false
	end
	return RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow()
end

local function nextDay(): number
	local value = RefonteView.Number(ATTR.DailyNextDay)
	return if value >= 1 and value <= 7 then math.floor(value) else 1
end

local function refresh()
	if window == nil then
		return
	end
	local known = player:GetAttribute(ATTR.DailyNextDay) ~= nil
	local today = nextDay()
	local ready = isReady()
	for index, card in cards do
		local taken = known and index < today
		local current = index == today
		local style = CarnetRules.DayCard(taken, current, ready, index == 7)
		card.check.Visible = taken
		card.frame.BackgroundColor3 = style.face
		card.stroke.Color = style.edge
		card.stroke.Thickness = style.thickness
		card.scale.Scale = style.scale
	end
	streak.Text = Strings.Fill(D.Streak, { n = math.floor(RefonteView.Number(ATTR.DailyStreak)) })
	if ready then
		countdown.Text = ""
		claim.Visible = true
		claim.Text = D.Claim
		later.Text = D.Later
	else
		claim.Visible = false
		later.Text = D.Close
		local left = RefonteView.Number(ATTR.DailyReadyAt) - RefonteView.ServerNow()
		countdown.Text = if known then Strings.Fill(D.NextIn, { time = RefonteView.Clock(left) }) else ""
	end
	local stock = RefonteView.BoostStock()
	for kind, row in boostRows do
		local left = RefonteView.BoostLeft(kind)
		local count = stock[kind] or 0
		local parts = { Strings.Fill(D.Stock, { n = count }) }
		if left > 0 then
			table.insert(parts, Strings.Fill(D.Active, { time = RefonteView.Clock(left) }))
		end
		row.state.Text = table.concat(parts, " · ")
		row.use.Active = count > 0
		-- Stock vide : papier ombré, texte toujours à l'encre (l'état est écrit : « Stock : 0 »).
		row.use.BackgroundColor3 = if count > 0 then CarnetKit.ButtonColors.Go else CarnetKit.ButtonColors.Off
		row.use.TextColor3 = K.Ink
	end
	refreshHints(ready)
	local leftToday = player:GetAttribute(ATTR.PartyLeftToday)
	partyLeft.Visible = typeof(leftToday) == "number"
	if typeof(leftToday) == "number" then
		partyLeft.Text = Strings.Fill(D.PartyLeft, { time = RefonteView.Clock(leftToday) })
	end
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_RefonteDaily",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local win = RefonteKit.Window(created.root, "Daily", Vector2.new(1040, 604), {})
	window = win
	win.title.Text = D.Title
	CarnetKit.DressWindow(win)
	local body = win.body

	-- 7 cartes : jour du jour soulevé (contour Lanterne), jours pris cochés et assombris, jour 7 en grande carte dorée.
	local days = EconomyProgression.Daily.Days
	local x = 0
	for index = 1, 7 do
		local spec: any = days[index] or {}
		local big = index == 7
		local width = if big then 170 else 122
		local style = CarnetRules.DayCard(false, false, false, big)
		local card = make("Frame", {
			Name = `Day{index}`,
			Position = UDim2.fromOffset(x, 24),
			Size = UDim2.fromOffset(width, 200),
			ZIndex = 22,
		}, body) :: Frame
		x += width + 12
		CarnetKit.Cartouche(card, style.edge, style.face)
		local stroke = card:FindFirstChild("Edge") :: UIStroke
		local scale = make("UIScale", { Scale = 1 }, card) :: UIScale
		local day = Components.label(card, {
			Name = "Day",
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 30),
			FontFace = F.Hand,
			TextColor3 = style.titleInk,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = if big then D.Big else Strings.Fill(D.Day, { day = index }),
			ZIndex = 23,
		}, 22)
		local iconKey, text = dayContent(spec)
		Icons.Make(card, iconKey, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 46),
			Size = UDim2.fromOffset(if big then 84 else 64, if big then 84 else 64),
			ZIndex = 23,
		})
		local label = Components.label(card, {
			Name = "Content",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -12, 0, 48),
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = text,
			ZIndex = 23,
		}, 20)
		local check = Components.label(card, {
			Name = "Check",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(70, 70),
			BackgroundColor3 = K.LevelFillLight, -- coche à l'encre sur le vert clair (6:1)
			BackgroundTransparency = 0,
			FontFace = F.BodyBold,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "✔",
			Visible = false,
			ZIndex = 25,
		}, 48)
		Components.corner(check, 0.5)
		Components.stroke(check, K.ForestInk, 2, "Edge")
		cards[index] = { frame = card, check = check, label = label, day = day, stroke = stroke, scale = scale }
	end

	-- Série et compte à rebours.
	Icons.Make(body, "Lantern", { Position = UDim2.fromOffset(0, 240), Size = UDim2.fromOffset(36, 36), ZIndex = 23 })
	streak = Components.label(body, {
		Name = "Streak",
		Position = UDim2.fromOffset(44, 240),
		Size = UDim2.fromOffset(300, 36),
		FontFace = F.Hand,
		TextColor3 = K.GoldInk,
		ZIndex = 23,
	}, 24)
	countdown = Components.label(body, {
		Name = "Countdown",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 240),
		Size = UDim2.fromOffset(460, 36),
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 22)
	claim = RefonteKit.Button(body, D.Claim, CarnetKit.ButtonColors.Go, {
		Name = "Claim",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -110, 0, 288),
		Size = UDim2.fromOffset(220, 56),
		ZIndex = 24,
	})
	CarnetKit.DressButton(claim, true)
	claim.BackgroundColor3 = CarnetKit.ButtonColors.Go
	later = RefonteKit.Button(body, D.Later, CarnetKit.ButtonColors.Secondary, {
		Name = "Later",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 120, 0, 288),
		Size = UDim2.fromOffset(180, 56),
		ZIndex = 24,
	})
	CarnetKit.DressButton(later)
	claim.Activated:Connect(function()
		if pending or not isReady() then
			return
		end
		pending = true
		Feedback.Play("UiConfirm", { gui = claim })
		if not deps.send("DailyGiftOpen") then
			pending = false
			Feedback.Play("Refuse", { gui = claim })
			Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
		end
		task.delay(3, function()
			pending = false
		end)
	end)
	later.Activated:Connect(function()
		win.close()
	end)

	-- Boosts gratuits (D11 : aucun emplacement payant).
	local boostsTitle = Components.label(body, {
		Name = "BoostsTitle",
		Position = UDim2.fromOffset(0, 360),
		Size = UDim2.fromOffset(500, 30),
		FontFace = F.Hand,
		Text = D.Boosts,
		ZIndex = 23,
	}, 24)
	boostsTitle.TextColor3 = K.Ink
	for index, kind in { "Party", "Speed" } do
		local row = make("Frame", {
			Name = kind,
			Position = UDim2.fromOffset((index - 1) * 504, 398),
			Size = UDim2.fromOffset(492, 96),
			ZIndex = 22,
		}, body) :: Frame
		CarnetKit.Cartouche(row)
		Icons.Make(row, kind, { Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(68, 68), ZIndex = 23 })
		Components.label(row, {
			Name = "Name",
			Position = UDim2.fromOffset(92, 8),
			Size = UDim2.fromOffset(220, 30),
			FontFace = F.Hand,
			TextColor3 = K.Ink,
			Text = (Strings.Refonte.Hud :: any)[kind],
			ZIndex = 23,
		}, 24)
		Components.label(row, {
			Name = "Help",
			Position = UDim2.fromOffset(92, 38),
			Size = UDim2.fromOffset(240, 24),
			TextColor3 = K.InkSoft,
			Text = if kind == "Party" then D.PartyHelp else D.SpeedHelp,
			ZIndex = 23,
		}, 20)
		local state = Components.label(row, {
			Name = "State",
			Position = UDim2.fromOffset(92, 64),
			Size = UDim2.fromOffset(240, 24),
			FontFace = F.BodyBold,
			TextColor3 = K.GoldInk,
			ZIndex = 23,
		}, 20)
		local use = RefonteKit.Button(row, D.Use, CarnetKit.ButtonColors.Go, {
			Name = "Use",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(140, 56),
			ZIndex = 24,
		})
		CarnetKit.DressButton(use, true)
		use.Activated:Connect(function()
			if (RefonteView.BoostStock()[kind] or 0) <= 0 then
				Feedback.Play("Refuse", { gui = use })
				return
			end
			if not deps.send("BoostActivate", kind) then
				Feedback.Play("Refuse", { gui = use })
				Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
			end
		end)
		boostRows[kind] = { use = use, state = state }
	end
	-- Socle des menus v2 : Fermer sur le cuir en haut à droite, aides de touches au pied de la page.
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
	hintBar = MenuKit.HintBar(win.frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -80, 0, 36),
		ZIndex = 26,
	}, K.Ink)
	partyLeft = Components.label(body, {
		Name = "PartyLeft",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 360),
		Size = UDim2.fromOffset(480, 30),
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		ZIndex = 23,
	}, 20)
	MenuKit.InteractiveAll(win.frame)
end

-- ===== API =====

function DailyGift.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	for _, name in
		{
			ATTR.DailyNextDay,
			ATTR.DailyStreak,
			ATTR.DailyReadyAt,
			ATTR.BoostStock,
			ATTR.PartyEndsAt,
			ATTR.SpeedEndsAt,
			ATTR.PartyLeftToday,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Components.connect(dependencies.input, "DeviceChanged", function()
		hintKey = ""
		refresh()
	end)
	-- Minuteurs à 1 Hz, seulement pendant que la fenêtre est ouverte.
	task.spawn(function()
		while screen ~= nil do
			task.wait(1)
			if window and window.isOpen() then
				pcall(refresh)
			end
		end
	end)
end

function DailyGift.Open()
	local win = window
	if win == nil then
		return
	end
	refresh()
	Feedback.Play("DailyOpen")
	win.open(if claim.Visible then claim else later)
end

function DailyGift.Close()
	if window then
		window.close()
	end
end

function DailyGift.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

-- Réponses du serveur : DailyGiftOpen (contenu de la carte) et BoostActivate.
function DailyGift.OnResult(result: any)
	if result.action == "BoostActivate" then
		if result.ok then
			local kind = if typeof(result.boost) == "string" then result.boost else "Party"
			Feedback.Play("BoostOn", { gui = Components.call(deps.hud, "TileGui", kind) })
			local text = (Strings.Refonte.Hud.BoostOn :: any)[kind]
			if typeof(text) == "string" then
				Components.call(deps.hud, "Toast", text)
			end
		else
			Feedback.Play("Refuse")
			Components.call(
				deps.hud,
				"Refuse",
				if result.error == "Cap" then D.BoostCap else Strings.RefonteError(result.error)
			)
		end
		refresh()
		return
	end
	pending = false
	if not result.ok then
		Feedback.Play("Refuse", { gui = claim })
		Components.call(
			deps.hud,
			"Refuse",
			if result.error == "Cap" then D.GiftCap else Strings.RefonteError(result.error)
		)
		refresh()
		return
	end
	local gift = if typeof(result.gift) == "table" then result.gift else {}
	local day = if typeof(gift.day) == "number" then math.clamp(math.floor(gift.day), 1, 7) else nextDay()
	local card = cards[day]
	if card then
		Feedback.Play(if day == 7 then "Star" else "ObjectiveReward", { gui = card.frame })
		card.check.Visible = true
	end
	local cents = if typeof(gift.cents) == "number" then gift.cents else 0
	if cents > 0 and card then
		local center = card.frame.AbsolutePosition + card.frame.AbsoluteSize / 2
		Components.call(deps.hud, "FlyCoin", center, cents, false)
	end
	local boostKind: string? = nil
	if typeof(gift.party) == "number" and gift.party > 0 then
		boostKind = "Party"
	elseif typeof(gift.speed) == "number" and gift.speed > 0 then
		boostKind = "Speed"
	end
	if boostKind then
		Feedback.Play("BoostGet", { gui = boostRows[boostKind].use })
	end
	if typeof(gift.decor) == "string" then
		Components.call(deps.hud, "Toast", D.DecorOwed)
	end
	refresh()
	if window then
		window.select(if boostKind then boostRows[boostKind].use else later)
	end
end

return DailyGift
