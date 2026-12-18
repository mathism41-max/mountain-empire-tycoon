--!strict
-- ArenaOverlay : écran de l'arène des coffres (DEC-133, mise en scène DEC-188) : écran noir et ligne de glace de l'entrée, voile plein écran (« Passer », fausse fin, coupes des mouvements réduits), compteur « 1 sur X » énorme qui grimpe à chaque palier, fissures qui traversent l'écran et éclats quand la grotte se brise (séquence C), choix d'une porte (titre, aide, zones à toucher), bandes du faux bug. Propriétaire : lead-luau-developer.
-- Piloté image par image par client/Controllers/ChestArenaController (aucune boucle ici). Un seul ScreenGui, créé
-- une fois, désactivé entre deux ouvertures. Réduire les mouvements : fondus seulement (ni volets ni éclats qui
-- volent) ; Réduire les flashs : jamais de blanc plein écran (DEC-122), bandes du faux bug immobiles. Textes : Config
-- ChestArena.Texts (le Studio Director tient UI/Strings). Le style final appartient à l'ui-ux.

local Players = game:GetService("Players")

local ChestArenaConfig = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("ChestArena")
)

export type DoorRect = { center: Vector2, size: Vector2 } -- en pixels (écran entier, IgnoreGuiInset)

export type Overlay = {
	gui: ScreenGui,
	top: Frame,
	bottom: Frame,
	line: Frame,
	glow: Frame,
	shards: { Frame }, -- micro-éclats de givre de la ligne d'entrée
	veil: Frame,
	counter: TextLabel,
	counterStroke: UIStroke,
	cracks: { Frame },
	pieces: { Frame }, -- éclats de la grotte qui se brise
	doorTitle: TextLabel,
	doorHint: TextLabel,
	doorButtons: { TextButton },
	bands: { Frame },
}

local SHARDS = 6
local CRACKS = 7
local PIECES = 10
local BANDS = 5
local FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
local FONT_BOLD = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

local ArenaOverlay = {}

local overlay: Overlay? = nil
local visible: { [string]: boolean } = {}
local pickHandler: ((number) -> ())? = nil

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

local function text(class: "TextLabel" | "TextButton", name: string, props: { [string]: any }, parent: Instance): any
	local t = Instance.new(class) :: any
	t.Name = name
	t.BorderSizePixel = 0
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	for key, value in props do
		t[key] = value
	end
	t.Parent = parent
	return t
end

local function refresh(o: Overlay)
	local any = false
	for _, on in visible do
		if on then
			any = true
			break
		end
	end
	o.gui.Enabled = any
end

local function stroke(parent: Instance, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = thickness
	s.Transparency = 0.15
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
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
	gui.DisplayOrder = ChestArenaConfig.DisplayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	-- Deux volets noirs (haut, bas) qui s'écartent depuis la ligne.
	local top = frame("Top", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = 6,
	}, gui)
	local bottom = frame("Bottom", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = 6,
	}, gui)
	local glow = frame("LineGlow", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, ChestArenaConfig.Transition.lineThickness * 6),
		BackgroundTransparency = 1,
		ZIndex = 7,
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
		Size = UDim2.fromScale(0, ChestArenaConfig.Transition.lineThickness),
		BackgroundTransparency = 1,
		ZIndex = 8,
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
		table.insert(
			shards,
			frame(`Shard{index}`, {
				BackgroundColor3 = ChestArenaConfig.Neutral,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.006, 0.006),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Rotation = 45,
				BackgroundTransparency = 1,
				ZIndex = 8,
			}, gui)
		)
	end
	-- Fissures (séquence C) : segments fins partis du centre, deux par fissure (ligne brisée).
	local cracks: { Frame } = {}
	for index = 1, CRACKS * 2 do
		local crack = frame(`Crack{index}`, {
			BackgroundColor3 = ChestArenaConfig.Neutral,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(0, 3),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, gui)
		table.insert(cracks, crack)
	end
	-- Éclats de la grotte qui se brise : plaques de glace qui s'envolent vers les bords.
	local pieces: { Frame } = {}
	for index = 1, PIECES do
		local piece = frame(`Piece{index}`, {
			BackgroundColor3 = ChestArenaConfig.Neutral,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.08, 0.08),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, gui)
		local edge = stroke(piece, 2)
		edge.Name = "Edge"
		table.insert(pieces, piece)
	end
	-- Bandes du faux bug (image figée) : larges, immobiles entre deux pas (aucun clignotement).
	local bands: { Frame } = {}
	for index = 1, BANDS do
		table.insert(
			bands,
			frame(`Band{index}`, {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromScale(1, 0.04),
				BackgroundTransparency = 1,
				ZIndex = 4,
			}, gui)
		)
	end
	-- Compteur « 1 sur X » : énorme, contour noir pour rester lisible sur toutes les couleurs.
	local counter: TextLabel = text("TextLabel", "Counter", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, ChestArenaConfig.Counter.y),
		Size = UDim2.fromScale(0.9, ChestArenaConfig.Counter.height),
		TextTransparency = 1,
		ZIndex = 5,
	}, gui)
	local counterStroke = stroke(counter, 4)
	counterStroke.Transparency = 1
	-- Choix d'une porte : titre, aide (selon l'appareil), zones à toucher posées sur les portes 3D.
	local doorTitle: TextLabel = text("TextLabel", "DoorTitle", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.05),
		Size = UDim2.fromScale(0.8, 0.08),
		Text = ChestArenaConfig.Texts.ChooseDoor,
		Visible = false,
		ZIndex = 5,
	}, gui)
	stroke(doorTitle, 3)
	local doorHint: TextLabel = text("TextLabel", "DoorHint", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.8, 0.045),
		FontFace = FONT_BOLD,
		Visible = false,
		ZIndex = 5,
	}, gui)
	stroke(doorHint, 2)
	local doorButtons: { TextButton } = {}
	for index = 1, 3 do
		local button: TextButton = text("TextButton", `Door{index}`, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Text = "",
			AutoButtonColor = false,
			Selectable = false, -- la croix de la manette passe par l'Input Action System, pas par la sélection
			Visible = false,
			ZIndex = 5,
		}, gui)
		button.Activated:Connect(function()
			local handler = pickHandler
			if handler then
				handler(index)
			end
		end)
		table.insert(doorButtons, button)
	end
	local veil = frame("Veil", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, gui)
	gui.Parent = playerGui
	local created: Overlay = {
		gui = gui,
		top = top,
		bottom = bottom,
		line = line,
		glow = glow,
		shards = shards,
		veil = veil,
		counter = counter,
		counterStroke = counterStroke,
		cracks = cracks,
		pieces = pieces,
		doorTitle = doorTitle,
		doorHint = doorHint,
		doorButtons = doorButtons,
		bands = bands,
	}
	overlay = created
	return created
end

-- Écran d'entrée : black 0..1 (opacité du noir), open 0..1 (volets écartés depuis la ligne ; 0 = fermés), line 0..1
-- (longueur de la ligne), lineAlpha 0..1, color (couleur de la ligne), reduced (fondus seulement).
function ArenaOverlay.Set(black: number, open: number, line: number, lineAlpha: number, color: Color3, reduced: boolean)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local on = black > 0.001 or lineAlpha > 0.001
	visible.main = on
	refresh(o)
	local transparency = 1 - math.clamp(black, 0, 1)
	local half = if reduced then 0.5 else 0.5 * (1 - math.clamp(open, 0, 1))
	o.top.Size = UDim2.fromScale(1, half)
	o.bottom.Size = UDim2.fromScale(1, half)
	local fadeOpen = if reduced then math.clamp(open, 0, 1) else 0
	o.top.BackgroundTransparency = if on then math.max(transparency, fadeOpen) else 1
	o.bottom.BackgroundTransparency = if on then math.max(transparency, fadeOpen) else 1
	local length = if reduced then 1 else math.clamp(line, 0, 1)
	local alpha = if on then math.clamp(lineAlpha, 0, 1) else 0
	local thickness = ChestArenaConfig.Transition.lineThickness
	o.line.Size = UDim2.fromScale(length, thickness)
	o.glow.Size = UDim2.fromScale(length, thickness * 6)
	o.line.BackgroundColor3 = color
	o.glow.BackgroundColor3 = color
	o.line.BackgroundTransparency = 1 - alpha
	o.glow.BackgroundTransparency = 1 - alpha * 0.8
	for index, shard in o.shards do
		local side = if index % 2 == 0 then 1 else -1
		local spread = (index + 1) // 2
		local drift = if reduced then 0 else length
		shard.Position =
			UDim2.fromScale(0.5 + side * spread * 0.06 * drift, 0.5 + side * (0.01 + 0.012 * spread) * drift)
		shard.BackgroundTransparency = if reduced then 1 else 1 - alpha * math.clamp(1 - drift * 0.6, 0, 1)
	end
end

-- Voile plein écran : alpha 0..1, couleur (noir ; jamais blanc si « Réduire les flashs »).
function ArenaOverlay.SetVeil(alpha: number, color: Color3)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local a = math.clamp(alpha, 0, 1)
	o.veil.BackgroundColor3 = color
	o.veil.BackgroundTransparency = 1 - a
	visible.veil = a > 0.001
	refresh(o)
end

-- Compteur « 1 sur X » : texte, couleur, alpha 0..1, place (`y` : haut du texte, part de la hauteur de l'écran),
-- hauteur du texte (part de la hauteur), grossissement `pop` (1 = taille normale).
function ArenaOverlay.SetCounter(label: string, color: Color3, alpha: number, y: number, height: number, pop: number)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local a = math.clamp(alpha, 0, 1)
	visible.counter = a > 0.001
	refresh(o)
	if a <= 0.001 then
		if o.counter.TextTransparency < 1 then
			o.counter.TextTransparency = 1
			o.counterStroke.Transparency = 1
		end
		return
	end
	if o.counter.Text ~= label then
		o.counter.Text = label
	end
	o.counter.TextColor3 = color
	o.counter.TextTransparency = 1 - a
	o.counterStroke.Transparency = 1 - a * 0.85
	local h = height * math.max(pop, 0.1)
	o.counter.Position = UDim2.fromScale(0.5, y - (h - height) / 2)
	o.counter.Size = UDim2.fromScale(0.9, h)
end

-- Fissures qui traversent l'écran depuis le centre (progress 0..1 : longueur), couleur du palier, alpha.
-- thick : grosseur (scénario Divin : on voit le ciel dans les fissures ; elles s'élargissent en avançant).
function ArenaOverlay.SetCracks(progress: number, color: Color3, alpha: number, seed: number, thick: number?)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local a = math.clamp(alpha, 0, 1)
	local on = a > 0.001 and progress > 0
	visible.cracks = on
	refresh(o)
	if not on then
		for _, crack in o.cracks do
			crack.BackgroundTransparency = 1
		end
		return
	end
	local screen = o.gui.AbsoluteSize
	local center = screen / 2
	local reach = screen.Magnitude * 0.55 * math.clamp(progress, 0, 1)
	local rng = Random.new(seed)
	for index = 1, CRACKS do
		local angle = (index / CRACKS) * 2 * math.pi + rng:NextNumber() * 0.5
		local bend = (rng:NextNumber() - 0.5) * 0.7
		local split = 0.35 + rng:NextNumber() * 0.3
		local dir1 = Vector2.new(math.cos(angle), math.sin(angle))
		local dir2 = Vector2.new(math.cos(angle + bend), math.sin(angle + bend))
		local len1 = reach * split
		local len2 = reach * (1 - split)
		local mid = center + dir1 * len1
		local segments = { { from = center, dir = dir1, len = len1 }, { from = mid, dir = dir2, len = len2 } }
		for k, seg in segments do
			local crack = o.cracks[(index - 1) * 2 + k]
			local dir, len = seg.dir, seg.len
			local c = seg.from + dir * (len / 2)
			crack.Position = UDim2.fromOffset(c.X, c.Y)
			crack.Size = UDim2.fromOffset(len + 2, (if k == 1 then 4 else 3) * (1 + ((thick or 1) - 1) * progress))
			crack.Rotation = math.deg(math.atan2(dir.Y, dir.X))
			crack.BackgroundColor3 = color
			crack.BackgroundTransparency = 1 - a
		end
	end
end

-- La grotte se brise : plaques de glace qui s'envolent vers les bords (progress 0..1), bord de la couleur.
-- reduced : elles s'effacent sur place.
-- fall (scénario Divin) : les morceaux tombent vers le bas, on comprend qu'on est en hauteur.
function ArenaOverlay.SetShatter(progress: number, color: Color3, seed: number, reduced: boolean, fall: boolean?)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local k = math.clamp(progress, 0, 1)
	local on = k > 0 and k < 1
	visible.pieces = on
	refresh(o)
	local rng = Random.new(seed + 3)
	for index, piece in o.pieces do
		local angle = (index / PIECES) * 2 * math.pi + rng:NextNumber() * 0.6
		local start = 0.08 + rng:NextNumber() * 0.25
		local travel = if reduced then 0 else (0.5 + rng:NextNumber() * 0.4) * (k ^ 1.5)
		local r = start + travel
		if fall == true and not reduced then
			local spread = start + 0.18
			local drop = (0.9 + rng:NextNumber() * 0.6) * k ^ 2
			piece.Position =
				UDim2.fromScale(0.5 + math.cos(angle) * spread * 1.4, 0.5 + math.sin(angle) * spread + drop)
		else
			piece.Position = UDim2.fromScale(0.5 + math.cos(angle) * r * 0.6, 0.5 + math.sin(angle) * r)
		end
		piece.Rotation = (rng:NextNumber() * 90) + (if reduced then 0 else 220 * k * (index % 2 * 2 - 1))
		local size = 0.05 + rng:NextNumber() * 0.08
		piece.Size = UDim2.fromScale(size, size * (0.6 + rng:NextNumber() * 0.6))
		piece.BackgroundColor3 = ChestArenaConfig.Neutral:Lerp(color, 0.25)
		piece.BackgroundTransparency = if on then 0.35 + 0.65 * k else 1
		local edge = piece:FindFirstChild("Edge") :: UIStroke?
		if edge then
			edge.Color = color
			edge.Transparency = if on then k else 1
		end
	end
end

-- Choix d'une porte : visible, aide (selon l'appareil), zones à toucher (pixels) posées sur les portes, porte
-- sélectionnée (soulignée), fonction appelée au toucher / clic.
function ArenaOverlay.SetDoors(
	on: boolean,
	hint: string,
	rects: { DoorRect },
	selected: number,
	color: Color3,
	onPick: ((number) -> ())?
)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	visible.doors = on
	refresh(o)
	pickHandler = if on then onPick else nil
	o.doorTitle.Visible = on
	o.doorHint.Visible = on
	if on then
		o.doorTitle.TextColor3 = Color3.new(1, 1, 1):Lerp(color, 0.35)
		if o.doorHint.Text ~= hint then
			o.doorHint.Text = hint
		end
	end
	for index, button in o.doorButtons do
		local rect = rects[index]
		local show = on and rect ~= nil
		button.Visible = show
		if show and rect then
			button.Position = UDim2.fromOffset(rect.center.X, rect.center.Y)
			button.Size = UDim2.fromOffset(rect.size.X, rect.size.Y)
			button.BackgroundTransparency = if index == selected then 0.85 else 1
			button.BackgroundColor3 = color
		end
	end
end

-- Bandes du faux bug sur l'image figée : alpha 0..1, `step` (elles changent de place à chaque pas, jamais plus de
-- 2 fois par seconde), couleurs ; « Réduire les flashs » : bandes sombres et pâles.
function ArenaOverlay.SetGlitch(alpha: number, step: number, colors: { Color3 }, soft: boolean)
	local o = ArenaOverlay.Get()
	if o == nil then
		return
	end
	local a = math.clamp(alpha, 0, 1)
	visible.bands = a > 0.001
	refresh(o)
	local rng = Random.new(1000 + step)
	for index, band in o.bands do
		if a <= 0.001 then
			band.BackgroundTransparency = 1
		else
			local color = colors[(index + step) % math.max(#colors, 1) + 1] or Color3.new(1, 1, 1)
			band.BackgroundColor3 = if soft then color:Lerp(Color3.new(0, 0, 0), 0.6) else color
			band.Position = UDim2.fromScale(0, rng:NextNumber() * 0.95)
			band.Size = UDim2.fromScale(1, 0.01 + rng:NextNumber() * 0.05)
			band.BackgroundTransparency = 1 - a * (if soft then 0.35 else 0.55)
		end
	end
end

function ArenaOverlay.Hide()
	local o = overlay
	table.clear(visible)
	pickHandler = nil
	if o then
		o.veil.BackgroundTransparency = 1
		o.counter.TextTransparency = 1
		o.counterStroke.Transparency = 1
		o.doorTitle.Visible = false
		o.doorHint.Visible = false
		for _, button in o.doorButtons do
			button.Visible = false
		end
		for _, f in o.cracks do
			f.BackgroundTransparency = 1
		end
		for _, f in o.pieces do
			f.BackgroundTransparency = 1
		end
		for _, f in o.bands do
			f.BackgroundTransparency = 1
		end
		o.gui.Enabled = false
	end
end

return ArenaOverlay
