--!strict
-- ArenaOverlay : écran noir et ligne de glace de la transition vers l'arène des coffres (DEC-133 point 1, storyboard plans 1-2) : l'image se resserre vers le centre (deux volets), une ligne de glace traverse l'écran avec quelques micro-éclats, puis l'image de la grotte s'ouvre depuis la ligne ; voile plein écran du « Passer » ; à la sortie, fondu au noir puis retour au jeu. Propriétaire : lead-luau-developer.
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
	shards: { Frame }, -- micro-éclats de givre qui se détachent de la ligne (6 au plus, storyboard plan 2)
	veil: Frame, -- voile plein écran : fondu de « Passer » (blanc de glace, ou noir si « Réduire les flashs »)
}

local SHARDS = 6

local ArenaOverlay = {}

local overlay: Overlay? = nil
local veilAlpha = 0
local mainVisible = false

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
	local shards: { Frame } = {}
	for index = 1, SHARDS do
		local shard = frame(`Shard{index}`, {
			BackgroundColor3 = Color3.fromHex("DDF4FF"),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.006, 0.006),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Rotation = 45,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, gui)
		table.insert(shards, shard)
	end
	local veil = frame("Veil", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, gui)
	gui.Parent = playerGui
	local created: Overlay =
		{ gui = gui, top = top, bottom = bottom, line = line, glow = glow, shards = shards, veil = veil }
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
	mainVisible = black > 0.001 or lineAlpha > 0.001
	o.gui.Enabled = mainVisible or veilAlpha > 0.001
	local transparency = 1 - math.clamp(black, 0, 1)
	local half = if reduced then 0.5 else 0.5 * (1 - math.clamp(open, 0, 1))
	o.top.Size = UDim2.fromScale(1, half)
	o.bottom.Size = UDim2.fromScale(1, half)
	local fadeOpen = if reduced then math.clamp(open, 0, 1) else 0
	o.top.BackgroundTransparency = if mainVisible then math.max(transparency, fadeOpen) else 1
	o.bottom.BackgroundTransparency = if mainVisible then math.max(transparency, fadeOpen) else 1
	local length = if reduced then 1 else math.clamp(line, 0, 1)
	local alpha = if mainVisible then math.clamp(lineAlpha, 0, 1) else 0
	local thickness = ChestArenaOverlayConfig.Transition.lineThickness
	o.line.Size = UDim2.fromScale(length, thickness)
	o.glow.Size = UDim2.fromScale(length, thickness * 6)
	o.line.BackgroundColor3 = color
	o.glow.BackgroundColor3 = color
	o.line.BackgroundTransparency = 1 - alpha
	o.glow.BackgroundTransparency = 1 - alpha * 0.8
	-- Micro-éclats : se détachent de la ligne en s'éloignant (aucun en mouvements réduits).
	for index, shard in o.shards do
		local side = if index % 2 == 0 then 1 else -1
		local spread = (index + 1) // 2
		local drift = if reduced then 0 else length
		shard.Position =
			UDim2.fromScale(0.5 + side * spread * 0.06 * drift, 0.5 + side * (0.01 + 0.012 * spread) * drift)
		shard.BackgroundTransparency = if reduced then 1 else 1 - alpha * math.clamp(1 - drift * 0.6, 0, 1)
	end
end

-- Voile plein écran (« Passer ») : alpha 0..1 ; couleur blanc de glace, ou noir si « Réduire les flashs ».
function ArenaOverlay.SetVeil(alpha: number, color: Color3)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	veilAlpha = math.clamp(alpha, 0, 1)
	o.veil.BackgroundColor3 = color
	o.veil.BackgroundTransparency = 1 - veilAlpha
	o.gui.Enabled = mainVisible or veilAlpha > 0.001
end

function ArenaOverlay.Hide()
	local o = overlay
	veilAlpha = 0
	mainVisible = false
	if o then
		o.veil.BackgroundTransparency = 1
		o.gui.Enabled = false
	end
end

return ArenaOverlay
