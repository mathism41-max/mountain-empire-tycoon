--!strict
-- MapSketch : dessin du plan schématique de la vallée (formes simples d'interface, aucun rendu 3D), réutilisable par la Carte de l'ordinateur et, plus tard, par la carte de poche. Nouvelle boucle du début, lot 3 (2026-12-17), version simple et provisoire. Propriétaire : lead-luau-developer.
--
-- - Entrée : les formes déjà mises à l'échelle par Utilities/MapSketchRules.Fit (carré [0 ; 1]). Ce module ne sait
--   rien du jeu : ni prix, ni achat, ni sélection (c'est l'écran qui l'utilise qui pose ses boutons par-dessus).
-- - Couleur ou brouillard : MapSketchRules.Lit(shape, stage). Jamais la couleur seule : une piste est un trait, un
--   bâtiment un carré, la place un grand carré arrondi.
-- - `SetState(id, state)` : "Plan" (à acheter : trait clair), "Chosen" (mis en avant), "Built" (trait plein).
--
-- API publique :
--   MapSketch.Draw(canvas, shapes, stage): Handle
--   Handle.SetState(id, state) / Handle.Show(id, on) / Handle.Bounds(id): (Vector2, Vector2)? / Handle.Destroy()
--   Handle.Label(key, at, text?, side, color?)   -- petit nom posé à côté d'un point (nil = retiré)
--   Handle.Marker(at?)                           -- point « toi » (un rond cerclé ; nil = caché)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapSketchRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("MapSketchRules"))

local MapSketch = {}

export type State = "Plan" | "Chosen" | "Built"

export type Handle = {
	SetState: (id: string, state: State) -> (),
	Bounds: (id: string) -> (Vector2?, Vector2?), -- coin haut-gauche et taille, dans [0 ; 1]
	Show: (id: string, on: boolean) -> (), -- forme montrée ou cachée (révélation progressive)
	Label: (key: string, at: Vector2, text: string?, side: "Left" | "Right", color: Color3?) -> (),
	Marker: (at: Vector2?) -> (),
	Destroy: () -> (),
}

local SNOW = Color3.fromHex("EEF4F8")
local FOG = Color3.fromHex("C9D3DA")
local PLACE = Color3.fromHex("D8C7A0")
local BUILDING = Color3.fromHex("6E4326")
local SLOPE = Color3.fromHex("2F8A3A")
local SLOPE_CHOSEN = Color3.fromHex("FFD27A")

local INK = Color3.fromHex("2F2216")
local ME = Color3.fromHex("245A86")
local LABEL_HEIGHT = 0.055
local LABEL_WIDTH = 0.34
local LABEL_GAP = 0.03
local ME_SIZE = 0.035
local SLOPE_WIDTH = 0.022 -- épaisseur du trait, part du carré
local BUILDING_SIZE = 0.035
local PLACE_SIZE = 0.11

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radius, 0)
	c.Parent = parent
end

local function block(parent: Instance, name: string, center: Vector2, size: Vector2, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(center.X, center.Y)
	f.Size = UDim2.fromScale(size.X, size.Y)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

function MapSketch.Draw(canvas: GuiObject, shapes: { MapSketchRules.Shape }, stage: number): Handle
	local root = Instance.new("Frame")
	root.Name = "MapSketch"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = SNOW
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = canvas
	corner(root, 0.03)

	local parts: { [string]: { Frame } } = {}
	local lit: { [string]: boolean } = {}
	local bounds: { [string]: { min: Vector2, max: Vector2 } } = {}

	for _, shape in shapes do
		local on = MapSketchRules.Lit(shape, stage)
		lit[shape.id] = on
		local list: { Frame } = {}
		local low, high = Vector2.new(1, 1), Vector2.zero
		for _, p in shape.points do
			low, high = low:Min(p), high:Max(p)
		end
		bounds[shape.id] = { min = low, max = high }
		if shape.kind == "Slope" then
			-- Un trait par tronçon, bouts arrondis (le carré garde les angles vrais).
			for i = 1, #shape.points - 1 do
				local a, b = shape.points[i], shape.points[i + 1]
				local delta = b - a
				local seg = block(
					root,
					`{shape.id}_{i}`,
					(a + b) / 2,
					Vector2.new(delta.Magnitude + SLOPE_WIDTH, SLOPE_WIDTH),
					if on then SLOPE else FOG,
					3
				)
				seg.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				corner(seg, 0.5)
				table.insert(list, seg)
			end
		elseif shape.kind == "Building" then
			local f =
				block(root, shape.id, shape.points[1], Vector2.one * BUILDING_SIZE, if on then BUILDING else FOG, 4)
			corner(f, 0.15)
			table.insert(list, f)
		else
			local f = block(root, shape.id, shape.points[1], Vector2.one * PLACE_SIZE, if on then PLACE else FOG, 2)
			corner(f, 0.25)
			table.insert(list, f)
		end
		if not on then
			for _, f in list do
				f.BackgroundTransparency = 0.45
			end
		end
		parts[shape.id] = list
	end

	local handle = {} :: Handle

	function handle.SetState(id: string, state: State)
		local list = parts[id]
		if list == nil or not lit[id] then
			return
		end
		for _, f in list do
			f.BackgroundColor3 = if state == "Chosen" then SLOPE_CHOSEN else SLOPE
			f.BackgroundTransparency = if state == "Plan" then 0.5 else 0
		end
	end

	function handle.Show(id: string, on: boolean)
		for _, f in parts[id] or {} do
			f.Visible = on
		end
	end

	function handle.Bounds(id: string): (Vector2?, Vector2?)
		local b = bounds[id]
		if b == nil then
			return nil, nil
		end
		return b.min, b.max - b.min
	end

	local labels: { [string]: TextLabel } = {}

	function handle.Label(key: string, at: Vector2, text: string?, side: "Left" | "Right", color: Color3?)
		local found = labels[key]
		if text == nil then
			if found then
				found:Destroy()
				labels[key] = nil
			end
			return
		end
		local l = found or Instance.new("TextLabel")
		if found == nil then
			l.Name = `Label_{key}`
			l.BackgroundTransparency = 1
			l.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
			l.TextScaled = true
			l.ZIndex = 7
			l.Size = UDim2.fromScale(LABEL_WIDTH, LABEL_HEIGHT)
			local limit = Instance.new("UITextSizeConstraint")
			limit.MinTextSize = 14
			limit.MaxTextSize = 40
			limit.Parent = l
			l.Parent = root
			labels[key] = l
		end
		local left = side == "Left"
		l.AnchorPoint = Vector2.new(if left then 1 else 0, 0.5)
		l.TextXAlignment = if left then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		l.Position = UDim2.fromScale(at.X + (if left then -LABEL_GAP else LABEL_GAP), at.Y)
		l.Text = text
		l.TextColor3 = color or INK
	end

	local marker: Frame? = nil

	function handle.Marker(at: Vector2?)
		if at == nil then
			if marker then
				marker.Visible = false
			end
			return
		end
		local dot = marker
		if dot == nil then
			dot = block(root, "Me", at, Vector2.one * ME_SIZE, ME, 8)
			corner(dot, 0.5)
			local ring = Instance.new("UIStroke")
			ring.Color = Color3.new(1, 1, 1)
			ring.Thickness = 3
			ring.Parent = dot
			marker = dot
		end
		dot.Position = UDim2.fromScale(at.X, at.Y)
		dot.Visible = true
	end

	function handle.Destroy()
		root:Destroy()
	end

	return handle
end

return MapSketch
