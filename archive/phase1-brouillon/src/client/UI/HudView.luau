--!strict
-- HudView : construit et anime le HUD de phase 1 (solde, revenu, toasts, carte de bienvenue). Propriétaire : ui-ux-designer.
-- Vue « bête » : elle affiche les textes que lui passe HudController et signale la fermeture de la carte.
-- Aucune donnée lue, aucun calcul d'argent, aucun appel réseau. Maquette et règles : docs/ui/HUD.md.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local UI = script.Parent
local Components = require(UI:WaitForChild("Components"))
local Theme = require(UI:WaitForChild("Theme"))

export type ToastKind = "Success" | "Error"

export type HudView = {
	Gui: ScreenGui,
	SetLoading: (self: HudView, title: string, detail: string) -> (),
	SetBalanceText: (self: HudView, text: string) -> (),
	SetIncomeText: (self: HudView, text: string, highlight: boolean) -> (),
	ShowToast: (self: HudView, kind: ToastKind, title: string, detail: string?) -> (),
	ShowWelcome: (
		self: HudView,
		title: string,
		body: string,
		note: string?,
		buttonText: string,
		onClosed: (() -> ())?
	) -> (),
	Destroy: (self: HudView) -> (),
}

local CLOSE_ACTION = "MET_CloseWelcome"
local TOAST_HEIGHT = 56

local HudView = {}

local function isGamepadInput(): boolean
	return UserInputService:GetLastInputType().Name:sub(1, 7) == "Gamepad"
end

-- Panneau du haut : solde (ligne 1) et revenu (ligne 2).
local function buildBalancePanel(parent: Instance): (Frame, TextLabel, TextLabel)
	local panel = Components.Panel("BalancePanel", UDim2.fromScale(0.28, 0.1))
	panel.LayoutOrder = 1
	Components.SizeConstraint(panel, Vector2.new(200, 58), Vector2.new(320, 84))
	Components.Padding(panel, Theme.Spacing.PaddingX, Theme.Spacing.PaddingY)

	local balance = Components.Label({
		name = "Balance",
		font = Theme.Fonts.Bold,
		maxTextSize = Theme.TextSize.BalanceMax,
		alignX = Enum.TextXAlignment.Center,
		size = UDim2.fromScale(1, 0.58),
	})
	balance.Parent = panel

	local income = Components.Label({
		name = "Income",
		font = Theme.Fonts.SemiBold,
		color = Theme.Colors.Success,
		maxTextSize = Theme.TextSize.IncomeMax,
		alignX = Enum.TextXAlignment.Center,
		size = UDim2.fromScale(1, 0.42),
		position = UDim2.fromScale(0, 0.58),
	})
	income.Parent = panel

	panel.Parent = parent
	return panel, balance, income
end

-- Zone des toasts, empilés sous le panneau du solde (le plus récent en haut).
local function buildToastArea(parent: Instance): Frame
	local area = Instance.new("Frame")
	area.Name = "ToastArea"
	area.BackgroundTransparency = 1
	area.Size = UDim2.fromScale(0.36, 0)
	area.AutomaticSize = Enum.AutomaticSize.Y
	area.LayoutOrder = 2
	Components.SizeConstraint(area, Vector2.new(240, 0), Vector2.new(380, math.huge))

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = area

	area.Parent = parent
	return area
end

local function buildToast(kind: ToastKind, title: string, detail: string?): Frame
	local toast = Components.Panel("Toast", UDim2.new(1, 0, 0, TOAST_HEIGHT))
	local corner = toast:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = Theme.Corner.Toast
	end
	local accentColor = if kind == "Success" then Theme.Colors.Success else Theme.Colors.Error

	-- Barre d'état à gauche : la couleur renforce le message, le texte reste porteur du sens.
	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BorderSizePixel = 0
	accent.BackgroundColor3 = accentColor
	accent.Size = UDim2.new(0, Theme.Spacing.AccentBar, 1, -12)
	accent.Position = UDim2.new(0, 6, 0, 6)
	Components.Corner(accent, UDim.new(1, 0))
	accent.Parent = toast

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.new(1, -(Theme.Spacing.AccentBar + 18), 1, 0)
	content.Position = UDim2.new(0, Theme.Spacing.AccentBar + 14, 0, 0)
	Components.Padding(content, 0, Theme.Spacing.PaddingY)
	content.Parent = toast

	local hasDetail = detail ~= nil and detail ~= ""
	local titleLabel = Components.Label({
		name = "Title",
		text = title,
		font = Theme.Fonts.Bold,
		color = if kind == "Success" then Theme.Colors.Success else Theme.Colors.TextPrimary,
		maxTextSize = Theme.TextSize.ToastTitleMax,
		size = if hasDetail then UDim2.fromScale(1, 0.55) else UDim2.fromScale(1, 1),
	})
	titleLabel.Parent = content

	if hasDetail then
		local detailLabel = Components.Label({
			name = "Detail",
			text = detail,
			color = Theme.Colors.TextSecondary,
			maxTextSize = Theme.TextSize.ToastBodyMax,
			size = UDim2.fromScale(1, 0.45),
			position = UDim2.fromScale(0, 0.55),
		})
		detailLabel.Parent = content
	end
	return toast
end

type WelcomeCard = {
	frame: Frame,
	title: TextLabel,
	body: TextLabel,
	note: TextLabel,
	button: TextButton,
}

-- Carte de bienvenue centrée (non bloquante : pas de voile plein écran, la caméra reste utilisable).
local function buildWelcomeCard(parent: Instance): WelcomeCard
	local frame = Components.Panel("WelcomeCard", UDim2.fromScale(0.42, 0.42))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Visible = false
	frame.ZIndex = 5
	Components.SizeConstraint(frame, Vector2.new(270, 190), Vector2.new(440, 260))
	Components.Padding(frame, 14, 12)
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = Theme.Colors.Reward
		stroke.Transparency = 0.2
		stroke.Thickness = 2
	end

	local title = Components.Label({
		name = "Title",
		font = Theme.Fonts.Bold,
		color = Theme.Colors.Reward,
		maxTextSize = Theme.TextSize.CardTitleMax,
		alignX = Enum.TextXAlignment.Center,
		size = UDim2.fromScale(1, 0.2),
	})
	title.Parent = frame

	local body = Components.Label({
		name = "Body",
		font = Theme.Fonts.SemiBold,
		maxTextSize = Theme.TextSize.CardBodyMax,
		alignX = Enum.TextXAlignment.Center,
		wrapped = true,
		size = UDim2.fromScale(1, 0.36),
		position = UDim2.fromScale(0, 0.22),
	})
	body.Parent = frame

	local note = Components.Label({
		name = "Note",
		color = Theme.Colors.TextSecondary,
		maxTextSize = Theme.TextSize.ToastBodyMax,
		alignX = Enum.TextXAlignment.Center,
		size = UDim2.fromScale(1, 0.14),
		position = UDim2.fromScale(0, 0.59),
	})
	note.Parent = frame

	local button = Components.PrimaryButton("ContinueButton", "")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.fromScale(0.5, 1)
	button.Size = UDim2.fromScale(0.6, 0.25)
	button.Parent = frame

	frame.Parent = parent
	return { frame = frame, title = title, body = body, note = note, button = button }
end

function HudView.new(playerGui: PlayerGui): HudView
	local gui = Instance.new("ScreenGui")
	gui.Name = "MET_Hud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10

	-- Pile du haut, centrée horizontalement : panneau du solde puis toasts.
	local topStack = Instance.new("Frame")
	topStack.Name = "TopStack"
	topStack.BackgroundTransparency = 1
	topStack.Size = UDim2.fromScale(1, 1)
	local stackLayout = Instance.new("UIListLayout")
	stackLayout.FillDirection = Enum.FillDirection.Vertical
	stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stackLayout.Padding = UDim.new(0, Theme.Spacing.Gap)
	stackLayout.Parent = topStack
	local stackPadding = Instance.new("UIPadding")
	stackPadding.PaddingTop = UDim.new(0, Theme.Spacing.ScreenMargin)
	stackPadding.Parent = topStack
	topStack.Parent = gui

	local _, balanceLabel, incomeLabel = buildBalancePanel(topStack)
	local toastArea = buildToastArea(topStack)
	local card = buildWelcomeCard(gui)

	local toasts: { Frame } = {}
	local toastCounter = 0
	local incomeTweens: { Tween } = {}
	local welcomeOpen = false
	local welcomeOpenId = 0
	local welcomeOnClosed: (() -> ())? = nil
	local welcomeConnections: { RBXScriptConnection } = {}

	local self = {} :: HudView
	self.Gui = gui

	local function removeToast(toast: Frame, animated: boolean)
		local index = table.find(toasts, toast)
		if index then
			table.remove(toasts, index)
		end
		if not animated or Components.ReducedMotion() then
			toast:Destroy()
			return
		end
		local tween = Components.Tween(Components.ScaleOf(toast), Theme.Durations.ToastOut, { Scale = 0 })
		if tween then
			tween.Completed:Once(function()
				toast:Destroy()
			end)
		else
			toast:Destroy()
		end
	end

	local function closeWelcome()
		if not welcomeOpen then
			return
		end
		welcomeOpen = false
		ContextActionService:UnbindAction(CLOSE_ACTION)
		for _, connection in welcomeConnections do
			connection:Disconnect()
		end
		table.clear(welcomeConnections)
		if GuiService.SelectedObject == card.button then
			GuiService.SelectedObject = nil
		end
		card.frame.Visible = false
		local onClosed = welcomeOnClosed
		welcomeOnClosed = nil
		if onClosed then
			task.spawn(onClosed)
		end
	end

	function self.SetLoading(_self: HudView, title: string, detail: string)
		balanceLabel.Text = title
		incomeLabel.Text = detail
		incomeLabel.TextColor3 = Theme.Colors.TextSecondary
	end

	function self.SetBalanceText(_self: HudView, text: string)
		balanceLabel.Text = text
	end

	-- `highlight` : bref éclat vert quand le revenu augmente (tutoriel étape 3 : « le HUD €/min s'illumine »).
	function self.SetIncomeText(_self: HudView, text: string, highlight: boolean)
		incomeLabel.Text = text
		for _, tween in incomeTweens do
			tween:Cancel()
		end
		table.clear(incomeTweens)
		local scale = Components.ScaleOf(incomeLabel)
		if not highlight or Components.ReducedMotion() then
			incomeLabel.TextColor3 = Theme.Colors.Success
			scale.Scale = 1
			return
		end
		incomeLabel.TextColor3 = Theme.Colors.SuccessFlash
		scale.Scale = 1.12
		local scaleTween = Components.Tween(scale, Theme.Durations.IncomeFlash, { Scale = 1 })
		local colorTween =
			Components.Tween(incomeLabel, Theme.Durations.IncomeFlash, { TextColor3 = Theme.Colors.Success })
		if scaleTween then
			table.insert(incomeTweens, scaleTween)
		end
		if colorTween then
			table.insert(incomeTweens, colorTween)
		end
	end

	function self.ShowToast(_self: HudView, kind: ToastKind, title: string, detail: string?)
		while #toasts >= Theme.MaxToasts do
			removeToast(toasts[1], false)
		end
		toastCounter += 1
		local toast = buildToast(kind, title, detail)
		toast.LayoutOrder = -toastCounter -- le plus récent en haut, au plus près du solde
		table.insert(toasts, toast)
		local scale = Components.ScaleOf(toast)
		if not Components.ReducedMotion() then
			scale.Scale = 0.85
		end
		toast.Parent = toastArea
		Components.Tween(scale, Theme.Durations.ToastIn, { Scale = 1 })

		local lifetime = if kind == "Success" then Theme.Durations.ToastSuccess else Theme.Durations.ToastError
		task.delay(lifetime, function()
			if table.find(toasts, toast) then
				removeToast(toast, true)
			end
		end)
	end

	function self.ShowWelcome(
		_self: HudView,
		title: string,
		body: string,
		note: string?,
		buttonText: string,
		onClosed: (() -> ())?
	)
		if welcomeOpen then
			closeWelcome()
		end
		welcomeOpen = true
		welcomeOpenId += 1
		local openId = welcomeOpenId
		welcomeOnClosed = onClosed
		card.title.Text = title
		card.body.Text = body
		card.note.Text = note or ""
		card.note.Visible = note ~= nil and note ~= ""
		card.button.Text = buttonText
		card.frame.Visible = true

		local scale = Components.ScaleOf(card.frame)
		if not Components.ReducedMotion() then
			scale.Scale = 0.9
		end
		Components.Tween(scale, Theme.Durations.CardIn, { Scale = 1 })

		table.insert(welcomeConnections, card.button.Activated:Connect(closeWelcome))
		-- Manette : B ferme la carte ; le bouton reçoit la sélection si la manette est l'entrée active.
		ContextActionService:BindAction(CLOSE_ACTION, function(_name, state, _input)
			if state == Enum.UserInputState.Begin then
				closeWelcome()
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.ButtonB)
		if isGamepadInput() then
			GuiService.SelectedObject = card.button
		end

		task.delay(Theme.Durations.WelcomeAutoClose, function()
			-- Fermeture automatique seulement si c'est toujours la même ouverture.
			if welcomeOpen and welcomeOpenId == openId then
				closeWelcome()
			end
		end)
	end

	function self.Destroy(_self: HudView)
		closeWelcome()
		gui:Destroy()
	end

	self:SetLoading("", "")
	gui.Parent = playerGui
	return self
end

return table.freeze(HudView)
