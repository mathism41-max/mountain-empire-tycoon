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

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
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
		card.check.Visible = taken
		card.frame.BackgroundTransparency = if taken then 0.45 else Components.panelTransparency()
		card.stroke.Color = if current then C.Lantern elseif index == 7 then C.Gold else C.Wood
		card.stroke.Thickness = if current then 4 else 3
		card.scale.Scale = if current and ready then 1.08 else 1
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
		row.use.BackgroundColor3 = if count > 0 then C.Pine else C.Locked
		row.use.TextColor3 = if count > 0 then C.NightDeep else C.Frost
	end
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
	local win = RefonteKit.Window(created.root, "Daily", Vector2.new(1040, 560), {})
	window = win
	win.title.Text = D.Title
	local body = win.body

	-- 7 cartes : jour du jour soulevé (contour Lanterne), jours pris cochés et assombris, jour 7 en grande carte dorée.
	local days = EconomyProgression.Daily.Days
	local x = 0
	for index = 1, 7 do
		local spec: any = days[index] or {}
		local big = index == 7
		local width = if big then 170 else 122
		local card = make("Frame", {
			Name = `Day{index}`,
			Position = UDim2.fromOffset(x, 24),
			Size = UDim2.fromOffset(width, 200),
			BackgroundColor3 = if big then C.Wood else C.NightDeep,
			BackgroundTransparency = Components.panelTransparency(),
			BorderSizePixel = 0,
			ZIndex = 22,
		}, body) :: Frame
		x += width + 12
		Components.corner(card, 0.12)
		local stroke = Components.stroke(card, C.Wood, 3, "Frame")
		local scale = make("UIScale", { Scale = 1 }, card) :: UIScale
		local day = Components.label(card, {
			Name = "Day",
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 30),
			FontFace = Theme.Fonts.Bold,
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
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = text,
			ZIndex = 23,
		}, 20)
		local check = Components.label(card, {
			Name = "Check",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(70, 70),
			BackgroundColor3 = C.Pine,
			BackgroundTransparency = 0,
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.NightDeep,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "✔",
			Visible = false,
			ZIndex = 25,
		}, 48)
		Components.corner(check, 0.5)
		cards[index] = { frame = card, check = check, label = label, day = day, stroke = stroke, scale = scale }
	end

	-- Série et compte à rebours.
	Icons.Make(body, "Lantern", { Position = UDim2.fromOffset(0, 240), Size = UDim2.fromOffset(36, 36), ZIndex = 23 })
	streak = Components.label(body, {
		Name = "Streak",
		Position = UDim2.fromOffset(44, 240),
		Size = UDim2.fromOffset(300, 36),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		ZIndex = 23,
	}, 24)
	countdown = Components.label(body, {
		Name = "Countdown",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 240),
		Size = UDim2.fromOffset(460, 36),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 22)
	claim = RefonteKit.Button(body, D.Claim, C.Pine, {
		Name = "Claim",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -110, 0, 288),
		Size = UDim2.fromOffset(220, 56),
		TextColor3 = C.NightDeep,
		ZIndex = 24,
	})
	later = RefonteKit.Button(body, D.Later, C.NightDeep, {
		Name = "Later",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 120, 0, 288),
		Size = UDim2.fromOffset(180, 56),
		ZIndex = 24,
	})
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
		FontFace = Theme.Fonts.Bold,
		Text = D.Boosts,
		ZIndex = 23,
	}, 24)
	boostsTitle.TextColor3 = C.Snow
	for index, kind in { "Party", "Speed" } do
		local row = make("Frame", {
			Name = kind,
			Position = UDim2.fromOffset((index - 1) * 504, 398),
			Size = UDim2.fromOffset(492, 96),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			ZIndex = 22,
		}, body) :: Frame
		Components.corner(row, 0.15)
		Icons.Make(row, kind, { Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(68, 68), ZIndex = 23 })
		Components.label(row, {
			Name = "Name",
			Position = UDim2.fromOffset(92, 8),
			Size = UDim2.fromOffset(220, 30),
			FontFace = Theme.Fonts.Bold,
			Text = (Strings.Refonte.Hud :: any)[kind],
			ZIndex = 23,
		}, 24)
		Components.label(row, {
			Name = "Help",
			Position = UDim2.fromOffset(92, 38),
			Size = UDim2.fromOffset(240, 24),
			TextColor3 = C.Frost,
			Text = if kind == "Party" then D.PartyHelp else D.SpeedHelp,
			ZIndex = 23,
		}, 20)
		local state = Components.label(row, {
			Name = "State",
			Position = UDim2.fromOffset(92, 64),
			Size = UDim2.fromOffset(240, 24),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Gold,
			ZIndex = 23,
		}, 20)
		local use = RefonteKit.Button(row, D.Use, C.Pine, {
			Name = "Use",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(140, 56),
			TextColor3 = C.NightDeep,
			ZIndex = 24,
		})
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
	partyLeft = Components.label(body, {
		Name = "PartyLeft",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 360),
		Size = UDim2.fromOffset(480, 30),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		ZIndex = 23,
	}, 20)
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
