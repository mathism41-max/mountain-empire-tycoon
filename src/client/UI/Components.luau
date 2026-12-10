--!strict
-- Components : petites briques d'interface partagées par les écrans de la phase 3 (panneau de la station, catalogue, palette, dameuse). Propriétaire : ui-ux.
-- Charte « Nuit de chalet » (docs/ui/STYLE_GUIDE.md, UI/Theme). Affichage seulement : aucune donnée de jeu, aucun
-- appel réseau. Tailles relatives (Scale) + TextScaled borné par UITextSizeConstraint (plancher 18 en 1280 x 720).
-- Accessibilité : GuiService.PreferredTransparency (opacité des panneaux), ReducedMotionEnabled (aucune animation).

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors

local Components = {}

Components.BlocksPointer = "MET_BlocksPointer" -- même attribut que le HUD : la souris au-dessus ne pose rien
Components.MinText = 14 -- plancher absolu en pixels écran (le plancher 18 vaut en référence 720)

function Components.make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local make = Components.make

-- Appel protégé d'une fonction d'un contrôleur passé en dépendance ; nil si absente ou en erreur.
function Components.call(target: any, name: string, ...: any): any
	if typeof(target) ~= "table" or typeof(target[name]) ~= "function" then
		return nil
	end
	local ok, result = pcall(target[name], ...)
	return if ok then result else nil
end

-- Connexion protégée à un signal (Signal maison ou RBXScriptSignal) ; `owner` + `name`, ou le signal lui-même
-- (name absent). Sans effet si le signal manque.
function Components.connect(owner: any, nameOrCallback: any, maybeCallback: ((...any) -> ())?)
	local event = owner
	local callback = maybeCallback
	if typeof(nameOrCallback) == "string" then
		event = if typeof(owner) == "table" then owner[nameOrCallback] else nil
	else
		callback = nameOrCallback
	end
	if callback == nil or (typeof(event) ~= "table" and typeof(event) ~= "RBXScriptSignal") then
		return
	end
	pcall(function()
		event:Connect(callback)
	end)
end

-- Coin arrondi : `scale` en fraction de la hauteur (0,5 = pilule).
function Components.corner(parent: Instance, scale: number?)
	make("UICorner", { CornerRadius = UDim.new(scale or 0.12, 0) }, parent)
end

function Components.stroke(parent: Instance, color: Color3, thickness: number?, name: string?): UIStroke
	return make("UIStroke", {
		Name = name or "Stroke",
		Color = color,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent) :: UIStroke
end

function Components.reducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- Curseur virtuel de la manette (rond sombre de Roblox, GamepadService) : le jeu ne l'allume jamais (navigation par
-- sélection, GuiService.SelectedObject) ; retour PS5 du créateur (2026-12-10) : il restait bloqué à l'écran. Éteint
-- s'il est allumé (UI/Refonte l'appelle quand aucune fenêtre ni menu n'est ouvert). Sans effet ailleurs.
function Components.releaseGamepadCursor()
	pcall(function()
		local service = game:GetService("GamepadService") :: any
		if service.GamepadCursorEnabled == true then
			service:DisableGamepadCursor()
		end
	end)
end

-- Transparence des panneaux, réduite selon GuiService.PreferredTransparency (réglage d'accessibilité de Roblox).
function Components.panelTransparency(): number
	local ok, value = pcall(function(): any
		return (GuiService :: any).PreferredTransparency
	end)
	local factor = if ok and typeof(value) == "number" then math.clamp(value, 0, 1) else 1
	return Theme.PanelTransparency * factor
end

-- Texte mis à l'échelle de son cadre, borné (maxSize en pixels écran).
function Components.label(parent: Instance, props: { [string]: any }, maxSize: number): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Snow,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, parent) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = maxSize }, label)
	return label
end

-- Panneau Nuit translucide qui bloque la visée de la souris.
function Components.panel(parent: Instance, props: { [string]: any }): Frame
	local frame = make("Frame", {
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
	}, parent) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	Components.corner(frame)
	frame:SetAttribute(Components.BlocksPointer, true)
	return frame
end

function Components.padding(parent: Instance, x: number, y: number)
	make("UIPadding", {
		PaddingLeft = UDim.new(x, 0),
		PaddingRight = UDim.new(x, 0),
		PaddingTop = UDim.new(y, 0),
		PaddingBottom = UDim.new(y, 0),
	}, parent)
end

-- Fondu ou valeur directe (mouvements réduits : pas d'animation).
function Components.tween(instance: Instance, seconds: number, goal: { [string]: any }): Tween?
	if Components.reducedMotion() or seconds <= 0 then
		for key, value in goal do
			(instance :: any)[key] = value
		end
		return nil
	end
	local tween =
		TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- ===== Jauge 0..100 (beauté d'un lieu, critère de service, avancement) =====

export type Gauge = {
	frame: Frame,
	name: TextLabel,
	value: TextLabel,
	track: Frame,
	fill: Frame,
	ghost: Frame, -- aperçu (gain indicatif) : partie claire au bout du remplissage
	focus: UIStroke, -- contour Lanterne : jauge concernée (lieu visé, critère le plus faible)
	current: number,
}

-- Ligne « Nom [=====-----] 46 » ; nameWidth : part de la largeur pour le nom (0..1).
function Components.gauge(parent: Instance, name: string, order: number, nameWidth: number?): Gauge
	local split = nameWidth or 0.42
	local frame = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0.1),
	}, parent) :: Frame
	local nameLabel = Components.label(frame, {
		Name = "Name",
		Size = UDim2.fromScale(split - 0.02, 1),
		TextColor3 = C.Frost,
	}, 22)
	local track = make("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(split, 0.5),
		Size = UDim2.fromScale(0.86 - split, 0.46),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, frame) :: Frame
	Components.corner(track, 0.5)
	local ghost = make("Frame", {
		Name = "Ghost",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Glacier,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Visible = false,
	}, track) :: Frame
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Pine,
		BorderSizePixel = 0,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	local value = Components.label(frame, {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.13, 1),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, 22)
	local focus = Components.stroke(track, C.Lantern, 2, "Focus")
	focus.Enabled = false
	return {
		frame = frame,
		name = nameLabel,
		value = value,
		track = track,
		fill = fill,
		ghost = ghost,
		focus = focus,
		current = -1,
	}
end

-- Valeur 0..100 ; `preview` : gain indicatif affiché en clair au bout ; `text` : remplace le nombre affiché.
function Components.setGauge(gauge: Gauge, value: number, preview: number?, text: string?, fillColor: Color3?)
	local clamped = math.clamp(value, 0, 100)
	if gauge.current < 0 then
		gauge.fill.Size = UDim2.fromScale(clamped / 100, 1)
	elseif math.abs(gauge.current - clamped) > 0.01 then
		Components.tween(gauge.fill, 0.35, { Size = UDim2.fromScale(clamped / 100, 1) })
	end
	gauge.current = clamped
	gauge.fill.BackgroundColor3 = fillColor or C.Pine
	local gain = if preview and preview > 0 then math.min(preview, 100 - clamped) else 0
	gauge.ghost.Visible = gain > 0
	gauge.ghost.Size = UDim2.fromScale((clamped + gain) / 100, 1)
	gauge.value.Text = text or tostring(math.floor(clamped + 0.5))
end

-- ===== Flèche de tendance dessinée (aucun glyphe : certaines polices n'ont pas ↗ ↘) =====

export type Arrow = { frame: Frame }

function Components.arrow(parent: Instance, props: { [string]: any }): Arrow
	local frame = make("Frame", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	}, parent) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	-- Corps horizontal (flèche vers la droite) ; la rotation du cadre donne la tendance.
	local shaft = make("Frame", {
		Name = "Shaft",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.45, 0.5),
		Size = UDim2.fromScale(0.7, 0.16),
		BackgroundColor3 = C.Snow,
		BorderSizePixel = 0,
	}, frame)
	Components.corner(shaft, 0.5)
	for index, angle in { 40, -40 } do
		local head = make("Frame", {
			Name = `Head{index}`,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.86, 0.5 + (if angle > 0 then 0.13 else -0.13)),
			Size = UDim2.fromScale(0.42, 0.16),
			Rotation = angle,
			BackgroundColor3 = C.Snow,
			BorderSizePixel = 0,
		}, frame)
		Components.corner(head, 0.5)
	end
	return { frame = frame }
end

-- trend : "Up" (vers le haut à droite), "Down" (vers le bas à droite), "Flat" (droite).
function Components.setArrow(arrow: Arrow, trend: string, color: Color3)
	arrow.frame.Rotation = if trend == "Up" then -40 elseif trend == "Down" then 40 else 0
	for _, child in arrow.frame:GetChildren() do
		if child:IsA("Frame") then
			child.BackgroundColor3 = color
		end
	end
end

-- ===== Aide de touche : icône de manette (GetImageForKeyCode) ou texte de la touche =====

export type KeyHint = { frame: Frame, icon: ImageLabel, text: TextLabel }

function Components.keyHint(parent: Instance, props: { [string]: any }, maxSize: number): KeyHint
	local frame = make("Frame", {
		Name = "KeyHint",
		BackgroundTransparency = 1,
	}, parent) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	local icon = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, frame) :: ImageLabel
	local text = Components.label(frame, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, maxSize)
	return { frame = frame, icon = icon, text = text }
end

-- image : icône de manette (nil : texte seul, décalé si l'icône est absente).
function Components.setKeyHint(hint: KeyHint, image: string?, text: string)
	local hasIcon = image ~= nil and image ~= ""
	hint.icon.Image = image or ""
	hint.icon.Visible = hasIcon
	hint.text.Text = text
	if hasIcon then
		local height = hint.frame.AbsoluteSize.Y
		local width = math.max(hint.frame.AbsoluteSize.X, 1)
		local share = math.clamp((height * 1.15) / width, 0, 0.4)
		hint.text.Position = UDim2.fromScale(share, 0)
		hint.text.Size = UDim2.fromScale(1 - share, 1)
	else
		hint.text.Position = UDim2.fromScale(0, 0)
		hint.text.Size = UDim2.fromScale(1, 1)
	end
end

-- Icône d'un bouton de manette par KeyCode (PS5 ou Xbox selon la manette branchée) ; nil si indisponible.
function Components.gamepadImage(keyCode: Enum.KeyCode): string?
	local ok, image = pcall(function(): string
		return UserInputService:GetImageForKeyCode(keyCode)
	end)
	return if ok and typeof(image) == "string" and image ~= "" then image else nil
end

-- ===== Écran plein (ScreenGui propre à un module) dessiné en 1280 x 720 puis mis à l'échelle =====

local REF_W, REF_H = 1280, 720

export type ScaledScreen = { gui: ScreenGui, root: Frame, scale: UIScale, refresh: () -> () }

-- Facteur des panneaux flottants (BillboardGui dessinés en pixels de référence 720) : hauteur de l'écran / 720 ×
-- réglage « Taille de l'interface ». Relecture ui-ux du 2026-12-07 (constat 12) : sans lui, 18 px fixes ne font que
-- 12 px de référence sur une télé 1080p ; avec lui, 18 px de référence = 27 px réels à 1080p (nom ≥ 24 px, prix
-- ≥ 40 px). Le panneau garde une taille fixe à l'écran jusqu'à 40 m (REFONTE_UI §6), à l'échelle de l'écran.
function Components.worldScale(preference: (() -> number)?): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else REF_H
	local factor = 1
	if preference then
		local ok, value = pcall(preference)
		if ok and typeof(value) == "number" and value == value then
			factor = math.clamp(value, 0.5, 2)
		end
	end
	return math.clamp(height / REF_H * factor, 0.75, 3)
end

-- Met un BillboardGui à l'échelle `scale` : taille (`base` en pixels de référence) × scale, et UIScale du cadre
-- intérieur `content` (dessiné en pixels de référence, Position 0,0). Ne touche à rien si l'échelle n'a pas changé.
function Components.scaleBillboard(gui: BillboardGui, content: GuiObject, base: Vector2, scale: number)
	local uiScale = content:FindFirstChildOfClass("UIScale")
	if uiScale == nil then
		uiScale = make("UIScale", { Name = "WorldScale", Scale = 0 }, content)
	end
	local current = uiScale :: UIScale
	if math.abs(current.Scale - scale) < 0.01 then
		return
	end
	current.Scale = scale
	gui.Size = UDim2.fromOffset(base.X * scale, base.Y * scale)
end

-- `preference` : facteur du réglage « Taille de l'interface » (1 = 100 %), relu à chaque mise en page : changement
-- de taille de l'écran, à chaque affichage de l'écran (Enabled passe à vrai) et, si `changed` est donné (signal
-- MenuController.UiScaleChanged ou équivalent), dès que le réglage change en cours de partie.
function Components.scaledScreen(
	playerGui: Instance,
	name: string,
	displayOrder: number,
	preference: () -> number,
	changed: any?
): ScaledScreen
	local gui = make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	local root = make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, gui) :: Frame
	local scale = make("UIScale", { Scale = 1 }, root) :: UIScale
	local function refresh()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local okPref, pref = pcall(preference)
		local factor = if okPref and typeof(pref) == "number" and pref == pref then math.clamp(pref, 0.5, 2) else 1
		local value = math.clamp(math.min(size.X / REF_W, size.Y / REF_H) * factor, 0.4, 3)
		scale.Scale = value
		root.Size = UDim2.fromScale(1 / value, 1 / value)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)
	Components.connect(changed, function()
		refresh()
	end)
	gui.Parent = playerGui
	refresh()
	return { gui = gui, root = root, scale = scale, refresh = refresh }
end

return table.freeze(Components)
