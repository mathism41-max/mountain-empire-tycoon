--!strict
-- CartoonPreview : essai du HUD (argent, niveau, petit objectif) en style « cartoon » (DEC-197). Propriétaire : ui-ux.
-- Jamais ouvert par le jeu : seulement depuis Studio (`CartoonPreview.Show("Hud")`). Les chiffres sont des EXEMPLES.
-- L'onglet Carte du PC, essayé ici d'abord, est devenu un vrai écran : UI/CartoonPc.

local Players = game:GetService("Players")

local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CartoonPreview = {}

local make = CartoonKit.Make
local T = CartoonKit.Tones
local INK, WHITE = CartoonKit.Ink, CartoonKit.White
local hex = Color3.fromHex

local gui: ScreenGui? = nil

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

-- `view` : "Hud", ou nil pour fermer.
function CartoonPreview.Show(view: string?)
	if gui then
		gui:Destroy()
		gui = nil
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
	CartoonKit.Money(root, 640, 70, "410 €", "+ 2 €/s")
	level(root, 96, 150, "2", 0.6)
	objective(root, 1080, 104)
end

return CartoonPreview
