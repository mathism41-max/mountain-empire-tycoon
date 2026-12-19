--!strict
-- CartoonPreview : écran d'essai du style « carnet cartoon » v2, À FAIRE JUGER par le créateur avant de refaire les vrais
-- écrans (2026-12-19). Deux morceaux : le HUD (argent, niveau, petit objectif) et l'onglet Carte du PC. Propriétaire : ui-ux.
-- Jamais ouvert par le jeu : seulement depuis Studio (`CartoonPreview.Show(view)`). Les chiffres sont des EXEMPLES ; les
-- tracés, les prix et les noms viennent de la Config (mêmes formes que Controllers/HandsOnPcController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local HandsOnStart = require(Config:WaitForChild("HandsOnStart"))
local HandsOnTrack = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnTrack"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CartoonPreview = {}

local make = CartoonKit.Make
local T = CartoonKit.Tones
local INK, WHITE = CartoonKit.Ink, CartoonKit.White
local hex = Color3.fromHex

local gui: ScreenGui? = nil

-- Réglage de la vue d'en haut et noms posés sur les bâtiments.
export type Place = { text: string, at: Vector3, offset: Vector2, width: number, angle: number, tone: string }
export type View = { eye: Vector3, look: Vector3, fov: number, places: { Place } }

local function picture(
	parent: Instance,
	key: string,
	x: number,
	y: number,
	size: number,
	angle: number?,
	z: number?
): Frame
	return Icons.Make(parent, key, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		Rotation = angle or 0,
		ZIndex = z or 4,
	})
end

-- ===== HUD =====

-- L'argent : liasse qui dépasse d'une plaque crème épaisse, gros chiffres verts cernés.
local function money(parent: Instance, x: number, y: number, amount: string, rate: string?)
	local pill = CartoonKit.Chunk(parent, "Money", T.Cream, { x = x, y = y, w = 270, h = 76, angle = -1.5 }, 26, 10)
	local text = CartoonKit.Text(pill.face, amount, 46, hex("5FE03C"), 5)
	text.Position = UDim2.fromOffset(34, 0)
	text.Size = UDim2.new(1, -34, 1, 0)
	picture(pill.hold, "MoneyCoin", 6, 24, 92, -14, 6)
	picture(pill.hold, "MoneyCoin", 10, 34, 96, 7, 7)
	if rate then
		local tag =
			CartoonKit.Chunk(parent, "Rate", T.Green, { x = x + 88, y = y + 50, w = 112, h = 36, angle = 3 }, 14, 5)
		CartoonKit.Text(tag.face, rate, 21, WHITE, 3)
	end
end

local function level(parent: Instance, x: number, y: number, number: string, share: number)
	local bar =
		CartoonKit.Chunk(parent, "LevelBar", T.Wood, { x = x + 84, y = y + 4, w = 170, h = 42, angle = 1.5 }, 16, 7)
	local rail = make("Frame", {
		Position = UDim2.fromOffset(34, 8),
		Size = UDim2.new(1, -46, 1, -16),
		BackgroundColor3 = hex("5B3012"),
		ZIndex = 4,
	}, bar.face)
	CartoonKit.Round(rail, 10)
	local fill = make("Frame", { Size = UDim2.fromScale(share, 1), BackgroundColor3 = T.Gold.base, ZIndex = 5 }, rail)
	CartoonKit.Round(fill, 10)
	local badge = CartoonKit.Chunk(parent, "Level", T.Blue, { x = x, y = y, w = 78, h = 82, angle = -6 }, 39, 8)
	CartoonKit.Text(badge.face, number, 46, WHITE, 5)
end

-- L'objectif : un bout de carnet scotché, une case à cocher, une phrase, un compteur.
local function objective(parent: Instance, x: number, y: number)
	local sheet = CartoonKit.Sheet(parent, x, y, 300, 108, 2)
	for i = 1, 2 do
		make("Frame", {
			Position = UDim2.fromOffset(12, 16 + 33 * i),
			Size = UDim2.new(1, -24, 0, 2),
			BackgroundColor3 = hex("9CC4E4"),
			BackgroundTransparency = 0.4,
		}, sheet)
	end
	CartoonKit.Tape(parent, x + 92, y - 52, 8)
	local box = CartoonKit.Hold(sheet, "Box", 40, 56, 42, 42, -5)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = WHITE
	CartoonKit.Round(box, 8)
	CartoonKit.Outline(box, 4)
	local line = CartoonKit.Text(sheet, "Sers tes clients", 34, INK, nil, CartoonKit.Hand)
	line.Position, line.Size = UDim2.fromOffset(74, 12), UDim2.new(1, -80, 0, 40)
	line.TextXAlignment = Enum.TextXAlignment.Left
	local count = CartoonKit.Text(sheet, "3 / 8", 34, hex("E23B2E"))
	count.Position, count.Size = UDim2.fromOffset(74, 54), UDim2.new(1, -80, 0, 40)
	count.TextXAlignment = Enum.TextXAlignment.Left
end

-- ===== Onglet Carte du PC =====

-- La carte est la VRAIE station vue d'en haut (demande du créateur, 2026-12-19 : « vue du dessus », maquette) : la caméra
-- du joueur monte, le tableau de bois l'encadre. Aucun second rendu 3D, donc aucun coût en plus.
local cameraBefore: { type: Enum.CameraType, cframe: CFrame, fov: number }? = nil

-- Tracés de la Config (mètres) -> monde, par les deux bouts de la piste posée (attributs SlopeA et SlopeB du serveur).
local function worldPlan(): ((Vector2) -> Vector3)?
	local player = Players.LocalPlayer
	local all = workspace:FindFirstChild("MET_HandsOn")
	local folder = if all then all:FindFirstChild(tostring(player.UserId)) else nil
	local a = if folder then folder:GetAttribute("SlopeA") else nil
	local b = if folder then folder:GetAttribute("SlopeB") else nil
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return nil
	end
	local guide = HandsOnTrack.GreenA()
	local from, to = guide[1], guide[#guide]
	local u, v = to - from, Vector2.new(b.X - a.X, b.Z - a.Z)
	local square = u:Dot(u)
	local re, im = (v.X * u.X + v.Y * u.Y) / square, (v.Y * u.X - v.X * u.Y) / square
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	return function(point: Vector2): Vector3
		local d = point - from
		local x, z = a.X + d.X * re - d.Y * im, a.Z + d.X * im + d.Y * re
		local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), params)
		return Vector3.new(x, if hit then hit.Position.Y else a.Y, z)
	end
end

local function tag(parent: Instance, text: string, point: Vector2, width: number, angle: number, tone: CartoonKit.Tone)
	local chunk =
		CartoonKit.Chunk(parent, "Tag", tone, { x = point.X, y = point.Y, w = width, h = 42, angle = angle }, 13, 6)
	chunk.hold.ZIndex = 4
	local light = tone == T.Cream
	CartoonKit.Text(chunk.face, text, 23, if light then INK else WHITE, if light then nil else 3)
end

-- Un point par pixel de la courbe dessinée par CartoonKit.Draw (Path2D ne se mesure qu'après son premier affichage).
local function sample(points: { Vector2 }): { Vector2 }
	local out: { Vector2 } = {}
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local before, after = points[math.max(i - 1, 1)], points[math.min(i + 2, #points)]
		local c, d = a + (b - before) / 6, b - (after - a) / 6
		local steps = math.clamp(math.ceil((b - a).Magnitude), 1, 2000)
		for k = 1, steps do
			local t = k / steps
			local u = 1 - t
			table.insert(out, a * (u * u * u) + c * (3 * u * u * t) + d * (3 * u * t * t) + b * (t * t * t))
		end
	end
	return out
end

local function drawMap(board: Instance, unit: number, view: View)
	local camera = workspace.CurrentCamera :: Camera
	local plan = worldPlan()
	if plan == nil then
		return
	end
	cameraBefore = { type = camera.CameraType, cframe = camera.CFrame, fov = camera.FieldOfView }
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = view.fov
	camera.CFrame = CFrame.lookAt(view.eye, view.look)
	local size = camera.ViewportSize
	local corner = Vector2.new((size.X - 1280 * unit) / 2, (size.Y - 720 * unit) / 2)
	local function screenAt(point: Vector3): Vector2
		local seen = camera:WorldToViewportPoint(point)
		return (Vector2.new(seen.X, seen.Y) - corner) / unit
	end
	local window = make("Frame", {
		Name = "Window",
		Position = UDim2.fromOffset(92, 114),
		Size = UDim2.fromOffset(1096, 530),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, board)
	local map = make("Frame", {
		Name = "Map",
		Position = UDim2.fromOffset(-92, -114),
		Size = UDim2.fromOffset(1280, 720),
		BackgroundTransparency = 1,
	}, window)
	-- La piste déjà posée : un ruban vert plein.
	local owned = {}
	for _, point in HandsOnTrack.GreenA() do
		table.insert(owned, screenAt(plan(point)))
	end
	CartoonKit.Draw(map, owned, INK, 34, unit, 2)
	CartoonKit.Draw(map, owned, T.Green.light, 25, unit, 2)
	CartoonKit.Draw(map, owned, WHITE, 4, unit, 2)
	-- La prochaine piste : un ruban doré en pointillés, posé sur la vraie neige.
	local points = {}
	for _, point in HandsOnStart.GreenBPath do
		table.insert(points, screenAt(plan(point)))
	end
	CartoonKit.Draw(map, points, INK, 34, unit, 2)
	CartoonKit.Draw(map, points, T.Gold.light, 25, unit, 2)
	local line = sample(points)
	local count = math.max(math.floor(#line / 34), 2)
	for i = 0, count do
		local index = math.clamp(math.floor(1 + (#line - 1) * (0.03 + 0.94 * i / count)), 1, #line - 1)
		local p, t = line[index], line[index + 1] - line[index]
		local dash = CartoonKit.Hold(map, "Dash", p.X, p.Y, 18, 9, math.deg(math.atan2(t.Y, t.X)))
		dash.BackgroundTransparency = 0
		dash.BackgroundColor3 = T.Gold.dark
		dash.ZIndex = 3
		CartoonKit.Round(dash, 6)
	end
	for _, place in view.places do
		tag(map, place.text, screenAt(place.at) + place.offset, place.width, place.angle, T[place.tone])
	end
	-- Ce qui se vend : l'étiquette de prix bat, seule chose qui bouge sur la carte ; flèche au crayon rouge.
	-- L'étiquette se pose sur la partie visible de la piste, sous le bord haut du cadre.
	local spot = line[#line]
	for _, p in line do
		if p.Y >= 285 then
			spot = p
			break
		end
	end
	local price =
		CartoonKit.Chunk(map, "Offer", T.Gold, { x = spot.X, y = spot.Y, w = 160, h = 72, angle = -5 }, 22, 10)
	price.hold.ZIndex = 8
	CartoonKit.Text(price.face, `{HandsOnStart.GreenBCents} €`, 40, WHITE, 5)
	CartoonKit.Pulse(price.hold, 0.09)
	local red = hex("E23B2E")
	local tip = spot + Vector2.new(-92, -6)
	local function mark(list: { Vector2 })
		CartoonKit.Draw(map, list, WHITE, 15, unit, 6)
		CartoonKit.Draw(map, list, red, 8, unit, 7)
	end
	mark({ tip + Vector2.new(-108, -54), tip + Vector2.new(-62, -46), tip + Vector2.new(-4, 0) })
	mark({ tip + Vector2.new(-6, -28), tip, tip + Vector2.new(-32, 4) })
	local here = CartoonKit.Hold(map, "Here", tip.X - 148, tip.Y - 62, 130, 50, -8)
	here.ZIndex = 8
	local word = CartoonKit.Text(here, "Ici !", 46, red, nil, CartoonKit.Hand)
	CartoonKit.Outline(word, 5, WHITE)
end

-- La fiche : un grand forfait de ski (talon détachable avec le bouton).
local function drawTicket(board: Instance)
	local x, y, w, h = 980, 366, 308, 470
	local sheet = CartoonKit.Sheet(board, x, y, w, h, 1.6)
	local head = make("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 92),
		BackgroundColor3 = T.Green.base,
		ZIndex = 2,
	}, sheet)
	CartoonKit.Round(head, 10)
	make("Frame", {
		Position = UDim2.new(0, 0, 0, 78),
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = T.Green.base,
		ZIndex = 2,
	}, sheet)
	make(
		"Frame",
		{ Position = UDim2.new(0, 0, 0, 90), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = INK, ZIndex = 3 },
		sheet
	)
	CartoonKit.Text(head, "PISTE VERTE", 37, WHITE, 5)
	-- Trou du cordon du forfait.
	local hole = CartoonKit.Hold(sheet, "Hole", w / 2, -2, 46, 24)
	hole.BackgroundTransparency = 0
	hole.BackgroundColor3 = hex("8A4F22")
	hole.ZIndex = 6
	CartoonKit.Round(hole, 12)
	CartoonKit.Outline(hole, 4)
	picture(sheet, "Slope", w / 2, 172, 148, -5, 4)
	local effect = CartoonKit.Text(sheet, "Chaque client paie plus !", 24, INK, nil, CartoonKit.Hand)
	effect.Position, effect.Size = UDim2.fromOffset(0, 246), UDim2.new(1, 0, 0, 34)
	local price = CartoonKit.Text(sheet, `{HandsOnStart.GreenBCents} €`, 56, hex("5FE03C"), 6)
	price.Position, price.Size = UDim2.fromOffset(0, 282), UDim2.new(1, 0, 0, 62)
	-- Perforations.
	for i = 0, 12 do
		local dot = make("Frame", {
			Position = UDim2.fromOffset(14 + i * 22, 358),
			Size = UDim2.fromOffset(12, 5),
			BackgroundColor3 = hex("B98A4C"),
			ZIndex = 3,
		}, sheet)
		CartoonKit.Round(dot, 3)
	end
	CartoonKit.Button(sheet, "Buy", T.Green, { x = w / 2, y = 420, w = 262, h = 88, angle = -2.5 }, "POSER", 42)
end

local function drawPc(root: Instance, unit: number, amount: string, view: View)
	-- Autour du tableau seulement : la station reste claire dans le cadre.
	for _, side in
		{
			{ -2000, -2000, 2090, 5000 },
			{ 1190, -2000, 3000, 5000 },
			{ 90, -2000, 1100, 2114 },
			{ 90, 646, 1100, 2000 },
		}
	do
		make("Frame", {
			Name = "Dim",
			Position = UDim2.fromOffset(side[1], side[2]),
			Size = UDim2.fromOffset(side[3], side[4]),
			BackgroundColor3 = hex("0F1C2B"),
			BackgroundTransparency = 0.4,
		}, root)
	end
	local board = CartoonKit.Hold(root, "Board", 640, 360, 1280, 720)
	drawMap(board, unit, view)
	local team = CartoonKit.Chunk(board, "TabTeam", T.Cream, { x = 742, y = 80, w = 206, h = 92, angle = 2.5 }, 20, 8)
	local teamText = CartoonKit.Text(team.face, "Équipe", 30, hex("7A5430"))
	teamText.Position, teamText.Size = UDim2.fromOffset(64, 0), UDim2.new(1, -70, 1, -20)
	picture(team.hold, "Lea", 42, 34, 60, -6, 6)
	local tab = CartoonKit.Chunk(board, "TabMap", T.Blue, { x = 516, y = 68, w = 232, h = 116, angle = -2 }, 24, 10)
	local tabText = CartoonKit.Text(tab.face, "Carte", 40, WHITE, 5)
	tabText.Position, tabText.Size = UDim2.fromOffset(78, 0), UDim2.new(1, -88, 1, -26)
	picture(tab.hold, "Map", 46, 42, 84, -8, 6)
	CartoonKit.Plank(board, 90, 376, 44, 560, 0.6)
	CartoonKit.Plank(board, 1190, 376, 44, 560, -0.5)
	CartoonKit.Plank(board, 640, 114, 1160, 46, -0.5)
	CartoonKit.Plank(board, 640, 646, 1160, 50, 0.6)
	drawTicket(board)
	money(board, 210, 78, amount, nil)
	CartoonKit.Button(board, "Close", T.Red, { x = 1186, y = 92, w = 84, h = 84, angle = 5 }, "X", 46)
end

-- `view` : "Hud", "Pc", ou nil pour tout fermer.
function CartoonPreview.Show(view: string?, options: View?)
	if gui then
		gui:Destroy()
		gui = nil
	end
	local before = cameraBefore
	if before and workspace.CurrentCamera then
		workspace.CurrentCamera.CameraType = before.type
		workspace.CurrentCamera.CFrame = before.cframe
		workspace.CurrentCamera.FieldOfView = before.fov
		cameraBefore = nil
	end
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	if view == nil or player == nil or camera == nil then
		return
	end
	local screen = make("ScreenGui", {
		Name = "MET_CartoonPreview",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 900,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui")) :: ScreenGui
	gui = screen
	local size = camera.ViewportSize
	local unit = math.min(size.X / 1280, size.Y / 720)
	local root = make("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1280, 720),
		BackgroundTransparency = 1,
	}, screen)
	make("UIScale", { Scale = unit }, root)
	if view == "Pc" and options then
		drawPc(root, unit, "410 €", options)
	else
		money(root, 640, 70, "410 €", "+ 2 €/s")
		level(root, 96, 150, "2", 0.6)
		objective(root, 1080, 104)
	end
end

return CartoonPreview
