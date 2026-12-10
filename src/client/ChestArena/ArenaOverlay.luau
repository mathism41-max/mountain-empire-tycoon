--!strict
-- ArenaOverlay : écran noir et ligne de lumière de la transition vers l'arène des coffres (DEC-133 point 1) : le noir monte, une ligne de lumière traverse l'écran, puis l'image s'ouvre depuis la ligne (deux volets) ; à la sortie, fondu au noir puis retour au jeu. Propriétaire : lead-luau-developer.
-- Piloté image par image par client/Controllers/ChestArenaController (aucune boucle ici). Un seul ScreenGui, créé
-- une fois, désactivé entre deux ouvertures. Réduire les mouvements : fondus seulement (pas de volets ni de ligne
-- qui s'étire) ; Réduire les flashs : ligne pâle, jamais blanche (DEC-122). Le style final appartient à l'ui-ux (qui
-- peut demander `transition = false` et dessiner la sienne).

local Players = game:GetService("Players")

local ChestArenaOverlayConfig = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("ChestArena")
)

export type Overlay = {
	gui: ScreenGui,
	top: Frame,
	bottom: Frame,
	line: Frame,
	glow: Frame,
}

local ArenaOverlay = {}

local overlay: Overlay? = nil

local function frame(name: string, props: { [string]: any }, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	for key, value in props do
		(f :: any)[key] = value
	end
	f.Parent = parent
	return f
end

function ArenaOverlay.Get(): Overlay?
	local existing = overlay
	if existing and existing.gui.Parent ~= nil then
		return existing
	end
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if playerGui == nil then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MET_ChestArenaOverlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = ChestArenaOverlayConfig.DisplayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	-- Deux volets noirs (haut, bas) qui s'écartent depuis la ligne.
	local top = frame("Top", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = 1,
	}, gui)
	local bottom = frame("Bottom", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = 1,
	}, gui)
	local glow = frame("LineGlow", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, ChestArenaOverlayConfig.Transition.lineThickness * 6),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, gui)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Rotation = 90
	gradient.Parent = glow
	local line = frame("Line", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, ChestArenaOverlayConfig.Transition.lineThickness),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, gui)
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = line
	gui.Parent = playerGui
	local created: Overlay = { gui = gui, top = top, bottom = bottom, line = line, glow = glow }
	overlay = created
	return created
end

-- État de l'écran : black 0..1 (opacité du noir), open 0..1 (volets écartés depuis la ligne ; 0 = fermés),
-- line 0..1 (longueur de la ligne), lineAlpha 0..1, color (couleur de la ligne), reduced (fondus seulement).
function ArenaOverlay.Set(black: number, open: number, line: number, lineAlpha: number, color: Color3, reduced: boolean)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local visible = black > 0.001 or lineAlpha > 0.001
	o.gui.Enabled = visible
	if not visible then
		return
	end
	local transparency = 1 - math.clamp(black, 0, 1)
	local half = if reduced then 0.5 else 0.5 * (1 - math.clamp(open, 0, 1))
	o.top.Size = UDim2.fromScale(1, half)
	o.bottom.Size = UDim2.fromScale(1, half)
	local fadeOpen = if reduced then math.clamp(open, 0, 1) else 0
	o.top.BackgroundTransparency = math.max(transparency, fadeOpen)
	o.bottom.BackgroundTransparency = math.max(transparency, fadeOpen)
	local length = if reduced then 1 else math.clamp(line, 0, 1)
	local alpha = math.clamp(lineAlpha, 0, 1)
	local thickness = ChestArenaOverlayConfig.Transition.lineThickness
	o.line.Size = UDim2.fromScale(length, thickness)
	o.glow.Size = UDim2.fromScale(length, thickness * 6)
	o.line.BackgroundColor3 = color
	o.glow.BackgroundColor3 = color
	o.line.BackgroundTransparency = 1 - alpha
	o.glow.BackgroundTransparency = 1 - alpha * 0.8
end

function ArenaOverlay.Hide()
	local o = overlay
	if o then
		o.gui.Enabled = false
	end
end

return ArenaOverlay
