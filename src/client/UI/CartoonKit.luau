--!strict
-- CartoonKit : pièces d'interface « carnet cartoon » v2 (demande du créateur du 2026-12-19 : plus cartoon que la planche
-- Banana, contours sombres épais, boutons en relief qui s'écrasent, bois et papier de travers, ruban adhésif, tickets).
-- Propriétaire : ui-ux. Style validé par le créateur le 2026-12-19 (DEC-197) ; 1er écran branché : UI/CartoonPc.
-- Tout est en cadres Roblox (aucune image envoyée) ; les pictogrammes viennent de UI/Icons. Tailles en pixels de
-- référence 1280 × 720 (UIScale sur la racine) ; `unit` met à l'échelle les traits dessinés (Path2D ignore UIScale).

local TweenService = game:GetService("TweenService")

local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local CartoonKit = {}

CartoonKit.Title = Font.fromEnum(Enum.Font.FredokaOne)
CartoonKit.Hand = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold)

local hex = Color3.fromHex
CartoonKit.Ink = hex("2B1A12")
CartoonKit.Paper = hex("FFF3D6")
CartoonKit.White = Color3.new(1, 1, 1)
CartoonKit.MoneyGreen = hex("5FE03C")

export type Tone = { light: Color3, base: Color3, dark: Color3 }
CartoonKit.Tones = table.freeze({
	Green = { light = hex("8DF05A"), base = hex("3DB832"), dark = hex("1B6E22") },
	Blue = { light = hex("7DD6FF"), base = hex("2A93E8"), dark = hex("15569B") },
	Red = { light = hex("FF8A72"), base = hex("E23B2E"), dark = hex("8C1B17") },
	Gold = { light = hex("FFE677"), base = hex("FFB81F"), dark = hex("B56A07") },
	Cream = { light = hex("FFFAEA"), base = hex("F6DFAE"), dark = hex("B98A4C") },
	Grey = { light = hex("D9D3C8"), base = hex("A9A196"), dark = hex("6E675E") }, -- pas assez d'argent
	Wood = { light = hex("E9A85C"), base = hex("C47A34"), dark = hex("7C431A") },
}) :: { [string]: Tone }

local INK = 5 -- épaisseur du contour

function CartoonKit.Make(class: string, props: { [string]: any }, parent: Instance?): any
	local object = Instance.new(class) :: any
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end
local make = CartoonKit.Make

function CartoonKit.Round(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

function CartoonKit.Outline(parent: Instance, thickness: number?, color: Color3?)
	make("UIStroke", {
		Color = color or CartoonKit.Ink,
		Thickness = thickness or INK,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, parent)
end

local function gradient(parent: Instance, from: Color3, to: Color3, rotation: number?)
	make("UIGradient", { Color = ColorSequence.new(from, to), Rotation = rotation or 90 }, parent)
end

-- Cadre transparent de pose : centre (x, y), taille (w, h), rotation.
function CartoonKit.Hold(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	angle: number?
): Frame
	return make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Rotation = angle or 0,
		BackgroundTransparency = 1,
	}, parent)
end

-- Texte : blanc cerné d'encre (`ink`), ou encre simple.
function CartoonKit.Text(
	parent: Instance,
	text: string,
	size: number,
	color: Color3?,
	ink: number?,
	font: Font?
): TextLabel
	local label = make("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = font or CartoonKit.Title,
		Text = text,
		TextSize = size,
		TextColor3 = color or CartoonKit.Ink,
		ZIndex = 5,
	}, parent)
	if ink then
		CartoonKit.Outline(label, ink)
	end
	return label
end

export type Chunk = { hold: Frame, face: Frame }

-- Bloc épais : contour d'encre, tranche foncée en bas, face en dégradé et reflet. `depth` : hauteur de la tranche.
function CartoonKit.Chunk(
	parent: Instance,
	name: string,
	tone: Tone,
	box: { x: number, y: number, w: number, h: number, angle: number? },
	radius: number,
	depth: number
): Chunk
	local hold = CartoonKit.Hold(parent, name, box.x, box.y, box.w, box.h, box.angle)
	local side = make("Frame", {
		Name = "Side",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = tone.dark,
	}, hold)
	CartoonKit.Round(side, radius)
	CartoonKit.Outline(side)
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -depth),
		BackgroundColor3 = CartoonKit.White,
		ZIndex = 2,
	}, hold)
	CartoonKit.Round(face, radius)
	gradient(face, tone.light, tone.base)
	-- Reflet : une bande et un point, comme un coup de feutre blanc.
	local shineHeight = math.clamp(box.h * 0.13, 5, 12)
	for _, part in { { 16, 0.46 }, { 0, 0 } } do
		local dot = part[2] == 0
		local shine = make("Frame", {
			Name = if dot then "Dot" else "Shine",
			Position = if dot then UDim2.new(0.46, 26, 0, 8) else UDim2.fromOffset(16, 8),
			Size = if dot then UDim2.fromOffset(shineHeight, shineHeight) else UDim2.new(part[2], 0, 0, shineHeight),
			BackgroundColor3 = CartoonKit.White,
			BackgroundTransparency = 0.35,
			ZIndex = 3,
		}, face)
		CartoonKit.Round(shine, 20)
	end
	return { hold = hold, face = face }
end

-- Bouton : un bloc qui s'écrase (descend, s'aplatit, s'élargit) puis rebondit.
function CartoonKit.Button(
	parent: Instance,
	name: string,
	tone: Tone,
	box: { x: number, y: number, w: number, h: number, angle: number? },
	text: string,
	size: number
): TextButton
	local depth = math.floor(box.h * 0.17)
	local chunk = CartoonKit.Chunk(parent, name, tone, box, math.floor(box.h * 0.3), depth)
	local face = chunk.face
	CartoonKit.Text(face, text, size, CartoonKit.White, 4)
	local button = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 10,
	}, chunk.hold) :: TextButton
	local down = UDim2.new(1, 8, 1, -depth)
	local rest = face.Size
	local function press(on: boolean)
		local still = Components.reducedMotion()
		local info = if on
			then TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			else TweenInfo.new(
				if still then 0.08 else 0.28,
				if still then Enum.EasingStyle.Quad else Enum.EasingStyle.Back
			)
		TweenService:Create(face, info, {
			Position = if on then UDim2.fromOffset(-4, depth) else UDim2.fromOffset(0, 0),
			Size = if on then down else rest,
		}):Play()
	end
	button.MouseButton1Down:Connect(function()
		press(true)
	end)
	button.MouseButton1Up:Connect(function()
		press(false)
	end)
	button.MouseLeave:Connect(function()
		press(false)
	end)
	return button
end

-- Planche de bois : veines, deux clous, contour épais. Posée un peu de travers.
function CartoonKit.Plank(parent: Instance, x: number, y: number, w: number, h: number, angle: number)
	local tone = CartoonKit.Tones.Wood
	local hold = CartoonKit.Hold(parent, "Plank", x, y, w, h, angle)
	hold.BackgroundTransparency = 0
	hold.BackgroundColor3 = CartoonKit.White
	gradient(hold, tone.light, tone.base, if w > h then 90 else 0)
	CartoonKit.Round(hold, 13)
	CartoonKit.Outline(hold)
	local long, across = math.max(w, h), math.min(w, h)
	for i, grain in
		{
			{ 0.05, 0.24, 0.30 },
			{ 0.42, 0.2, 0.62 },
			{ 0.36, 0.14, 0.26 },
			{ 0.68, 0.22, 0.34 },
			{ 0.12, 0.16, 0.72 },
			{ 0.78, 0.13, 0.7 },
		}
	do
		local a, length, side = grain[1] * long, grain[2] * long, grain[3] * across
		local line = make("Frame", {
			Name = `Grain{i}`,
			Position = if w > h then UDim2.fromOffset(a, side) else UDim2.fromOffset(side, a),
			Size = if w > h then UDim2.fromOffset(length, 4) else UDim2.fromOffset(4, length),
			BackgroundColor3 = tone.dark,
			BackgroundTransparency = 0.45,
		}, hold)
		CartoonKit.Round(line, 4)
	end
	for _, at in { 24, long - 24 } do
		local nail = CartoonKit.Hold(hold, "Nail", if w > h then at else w / 2, if w > h then h / 2 else at, 13, 13)
		nail.BackgroundTransparency = 0
		nail.BackgroundColor3 = hex("D9DEE3")
		CartoonKit.Round(nail, 8)
		CartoonKit.Outline(nail, 3)
	end
end

-- Feuille de papier posée de travers (ombre dure dessous).
function CartoonKit.Sheet(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	angle: number,
	color: Color3?
): Frame
	local shadow = CartoonKit.Hold(parent, "SheetShadow", x + 6, y + 9, w, h, angle)
	shadow.BackgroundTransparency = 0.7
	shadow.BackgroundColor3 = CartoonKit.Ink
	CartoonKit.Round(shadow, 12)
	local sheet = CartoonKit.Hold(parent, "Sheet", x, y, w, h, angle)
	sheet.BackgroundTransparency = 0
	sheet.BackgroundColor3 = color or CartoonKit.Paper
	CartoonKit.Round(sheet, 10)
	CartoonKit.Outline(sheet, 4)
	return sheet
end

-- Bout de ruban adhésif.
function CartoonKit.Tape(parent: Instance, x: number, y: number, angle: number, w: number?)
	local tape = CartoonKit.Hold(parent, "Tape", x, y, w or 92, 30, angle)
	tape.BackgroundTransparency = 0.12
	tape.BackgroundColor3 = hex("FFE08A")
	tape.ZIndex = 8
	CartoonKit.Outline(tape, 2.5, hex("A87B2B"))
	for i = 1, 3 do
		make("Frame", {
			Position = UDim2.new(i / 4, 0, 0, 5),
			Size = UDim2.new(0, 3, 1, -10),
			BackgroundColor3 = CartoonKit.White,
			BackgroundTransparency = 0.45,
		}, tape)
	end
end

-- Trait dessiné à la main passant par des points (pixels de référence du parent). Le parent ne doit pas être tourné.
function CartoonKit.Draw(
	parent: Instance,
	points: { Vector2 },
	color: Color3,
	thickness: number,
	unit: number,
	z: number?
): Path2D
	local path = Instance.new("Path2D")
	path.Color3 = color
	path.Thickness = thickness * unit
	path.ZIndex = z or 1
	path.Parent = parent
	local list = {}
	for i, point in points do
		local before, after = points[math.max(i - 1, 1)], points[math.min(i + 1, #points)]
		local tangent = (after - before) / 6
		table.insert(
			list,
			Path2DControlPoint.new(
				UDim2.fromOffset(point.X * unit, point.Y * unit),
				UDim2.fromOffset(-tangent.X * unit, -tangent.Y * unit),
				UDim2.fromOffset(tangent.X * unit, tangent.Y * unit)
			)
		)
	end
	path:SetControlPoints(list)
	return path
end

-- Un point par pixel de la courbe dessinée par CartoonKit.Draw (Path2D ne se mesure qu'après son premier affichage).
function CartoonKit.Sample(points: { Vector2 }): { Vector2 }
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

-- Pointillés le long d'une courbe (points de CartoonKit.Sample).
function CartoonKit.Dashes(parent: Instance, line: { Vector2 }, color: Color3)
	if #line < 2 then
		return
	end
	local count = math.max(math.floor(#line / 34), 2)
	for i = 0, count do
		local index = math.clamp(math.floor(1 + (#line - 1) * (0.03 + 0.94 * i / count)), 1, #line - 1)
		local p, t = line[index], line[index + 1] - line[index]
		local dash = CartoonKit.Hold(parent, "Dash", p.X, p.Y, 18, 9, math.deg(math.atan2(t.Y, t.X)))
		dash.BackgroundTransparency = 0
		dash.BackgroundColor3 = color
		dash.ZIndex = 3
		CartoonKit.Round(dash, 6)
	end
end

-- Flèche au crayon rouge qui arrive sur `tip` par la gauche, avec un mot écrit à la main.
function CartoonKit.Arrow(parent: Instance, tip: Vector2, text: string, unit: number)
	local red = CartoonKit.Tones.Red.base
	for _, list in
		{
			{ tip + Vector2.new(-60, -48), tip + Vector2.new(-30, -38), tip + Vector2.new(-3, 0) },
			{ tip + Vector2.new(2, -26), tip, tip + Vector2.new(-27, -5) },
		}
	do
		CartoonKit.Draw(parent, list, CartoonKit.White, 15, unit, 6)
		CartoonKit.Draw(parent, list, red, 8, unit, 7)
	end
	local hold = CartoonKit.Hold(parent, "Here", tip.X - 106, tip.Y - 52, 130, 50, -8)
	hold.ZIndex = 8
	CartoonKit.Outline(CartoonKit.Text(hold, text, 46, red, nil, CartoonKit.Hand), 5, CartoonKit.White)
end

-- L'argent : liasse qui dépasse d'une plaque crème épaisse, gros chiffres verts cernés. Rend le texte du montant.
function CartoonKit.Money(parent: Instance, x: number, y: number, amount: string, rate: string?): TextLabel
	local tones = CartoonKit.Tones
	local pill = CartoonKit.Chunk(parent, "Money", tones.Cream, { x = x, y = y, w = 270, h = 76, angle = -1.5 }, 26, 10)
	local text = CartoonKit.Text(pill.face, amount, 46, CartoonKit.MoneyGreen, 5)
	text.Position, text.Size = UDim2.fromOffset(62, 6), UDim2.new(1, -76, 1, -12)
	text.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 46 }, text)
	for i, bill in { { 6, 24, 92, -14 }, { 10, 34, 96, 7 } } do
		Icons.Make(pill.hold, "MoneyCoin", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(bill[1], bill[2]),
			Size = UDim2.fromOffset(bill[3], bill[3]),
			Rotation = bill[4],
			ZIndex = 5 + i,
		})
	end
	if rate then
		local tag =
			CartoonKit.Chunk(parent, "Rate", tones.Green, { x = x + 88, y = y + 50, w = 112, h = 36, angle = 3 }, 14, 5)
		CartoonKit.Text(tag.face, rate, 21, CartoonKit.White, 3)
	end
	return text
end

-- Pictogramme « autocollant » : les images rondes du jeu (UI/Icons, cadre de bois fin) sont recadrées sur leur dessin,
-- cernées de blanc puis d'un gros trait d'encre. Aucune nouvelle image. Les pictogrammes sans image restent tels quels.
local RIM = 56 -- pixels du cadre de bois à couper, sur 512
function CartoonKit.IsSticker(spec: Icons.IconSpec): boolean
	return spec.image ~= "" and spec.drawn == nil and spec.fill == Icons.BadgeFill
end

-- L'image ronde recadrée sur son dessin, qui remplit `parent`.
function CartoonKit.Cropped(parent: Instance, image: string, z: number): ImageLabel
	local art = make("ImageLabel", {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = image,
		ImageRectOffset = Vector2.new(RIM, RIM),
		ImageRectSize = Vector2.new(512 - RIM * 2, 512 - RIM * 2),
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, art)
	return art
end

function CartoonKit.Sticker(
	parent: Instance,
	key: string,
	x: number,
	y: number,
	size: number,
	angle: number,
	z: number
): Frame
	local spec = Icons.Get(key)
	if not CartoonKit.IsSticker(spec) then
		return Icons.Make(parent, key, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(size, size),
			Rotation = angle,
			ZIndex = z,
		})
	end
	local hold = CartoonKit.Hold(parent, "Icon", x, y, size, size, angle)
	hold.ZIndex = z
	local edge = math.clamp(size * 0.05, 2.5, 5)
	local rim = make("Frame", {
		Name = "Rim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = CartoonKit.White,
		ZIndex = z,
	}, hold)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rim)
	CartoonKit.Outline(rim, edge)
	local inside = make("Frame", {
		Name = "Inside",
		Position = UDim2.fromOffset(edge, edge),
		Size = UDim2.new(1, -edge * 2, 1, -edge * 2),
		BackgroundTransparency = 1,
		ZIndex = z,
	}, rim)
	CartoonKit.Cropped(inside, spec.image, z + 1)
	return hold
end

-- Cadre de sélection de la manette : un gros trait doré cerné d'encre, autour de l'élément.
function CartoonKit.Selection(radius: number): Frame
	local frame = make("Frame", {
		Name = "CartoonSelection",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-9, -9),
		Size = UDim2.new(1, 18, 1, 18),
	})
	CartoonKit.Round(frame, radius)
	CartoonKit.Outline(frame, 6, CartoonKit.Tones.Gold.base)
	-- Trait d'encre juste dehors : il ne recouvre jamais l'or (constaté en Play : l'or dessous ne se voyait pas).
	local outer = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-6, -6),
		Size = UDim2.new(1, 12, 1, 12),
	}, frame)
	CartoonKit.Round(outer, radius + 6)
	CartoonKit.Outline(outer, 3)
	return frame
end

-- Battement doux et permanent (un seul élément par écran) ; immobile si « Réduire les mouvements ».
function CartoonKit.Pulse(target: GuiObject, amount: number)
	if Components.reducedMotion() then
		return
	end
	local scale = make("UIScale", {}, target)
	local info = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(scale, info, { Scale = 1 + amount }):Play()
end

return CartoonKit
