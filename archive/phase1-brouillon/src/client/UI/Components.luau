--!strict
-- Components : fabriques d'éléments d'interface au style du jeu (panneau, texte, bouton, animations). Propriétaire : ui-ux-designer.
-- Purement visuel : aucune lecture de données joueur, aucun appel réseau.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local Components = {}

export type LabelOptions = {
	name: string,
	text: string?,
	font: Font?,
	color: Color3?,
	maxTextSize: number,
	alignX: Enum.TextXAlignment?,
	wrapped: boolean?,
	size: UDim2,
	position: UDim2?,
	layoutOrder: number?,
}

function Components.Corner(parent: Instance, radius: UDim): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
	return corner
end

function Components.Stroke(parent: Instance, color: Color3, transparency: number, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Transparency = transparency
	stroke.Thickness = thickness or 1
	stroke.Parent = parent
	return stroke
end

function Components.Padding(parent: Instance, x: number, y: number): UIPadding
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, x)
	padding.PaddingRight = UDim.new(0, x)
	padding.PaddingTop = UDim.new(0, y)
	padding.PaddingBottom = UDim.new(0, y)
	padding.Parent = parent
	return padding
end

-- Contrainte de taille en pixels pour un élément dimensionné en Scale.
function Components.SizeConstraint(parent: Instance, minSize: Vector2, maxSize: Vector2): UISizeConstraint
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = minSize
	constraint.MaxSize = maxSize
	constraint.Parent = parent
	return constraint
end

-- Panneau bleu nuit translucide à coins arrondis (Art Bible §15).
function Components.Panel(name: string, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.BackgroundColor3 = Theme.Colors.PanelBackground
	frame.BackgroundTransparency = Theme.Transparency.Panel
	frame.BorderSizePixel = 0
	Components.Corner(frame, Theme.Corner.Panel)
	Components.Stroke(frame, Theme.Colors.PanelStroke, Theme.Transparency.Stroke)
	return frame
end

-- Texte auto-dimensionné (TextScaled) borné entre Theme.TextSize.Min (14 px) et maxTextSize.
function Components.Label(options: LabelOptions): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = options.name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = options.size
	label.Position = options.position or UDim2.new()
	label.LayoutOrder = options.layoutOrder or 0
	label.FontFace = options.font or Theme.Fonts.Regular
	label.TextColor3 = options.color or Theme.Colors.TextPrimary
	label.Text = options.text or ""
	label.TextScaled = true
	label.TextWrapped = options.wrapped == true
	label.TextXAlignment = options.alignX or Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = if options.wrapped then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = Theme.TextSize.Min
	constraint.MaxTextSize = options.maxTextSize
	constraint.Parent = label
	return label
end

-- Bouton principal (validation). Hauteur >= cible tactile minimale ; sélectionnable à la manette.
function Components.PrimaryButton(name: string, text: string): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.Selectable = true
	button.BackgroundColor3 = Theme.Colors.ButtonBackground
	button.BorderSizePixel = 0
	button.FontFace = Theme.Fonts.Bold
	button.TextColor3 = Theme.Colors.ButtonText
	button.Text = text
	button.TextScaled = true
	Components.Corner(button, Theme.Corner.Button)
	Components.Padding(button, 10, 8)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = Theme.TextSize.Min
	constraint.MaxTextSize = Theme.TextSize.ButtonMax
	constraint.Parent = button
	Components.SizeConstraint(
		button,
		Vector2.new(Theme.MinTouchTarget * 2.5, Theme.MinTouchTarget),
		Vector2.new(math.huge, math.huge)
	)
	return button
end

-- Option d'accessibilité Roblox « Réduire les animations » : on remplace alors les animations par un affichage direct.
function Components.ReducedMotion(): boolean
	local ok, reduced = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and reduced == true
end

-- Anime une propriété numérique ou Color3 ; applique directement la valeur si les animations sont réduites.
function Components.Tween(instance: Instance, duration: number, goals: { [string]: any }): Tween?
	-- `any` : les valeurs cibles d'un tween sont hétérogènes (number, Color3, UDim2) par nature.
	if Components.ReducedMotion() then
		for property, value in goals do
			(instance :: any)[property] = value
		end
		return nil
	end
	local tween =
		TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
	tween:Play()
	return tween
end

-- Échelle d'apparition / disparition d'un bloc (UIScale ajouté à la demande).
function Components.ScaleOf(guiObject: GuiObject): UIScale
	local existing = guiObject:FindFirstChildOfClass("UIScale")
	if existing then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Parent = guiObject
	return scale
end

return table.freeze(Components)
