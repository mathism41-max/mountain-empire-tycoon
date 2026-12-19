--!strict
-- CartoonPc : écran du PC en style « cartoon » (style validé par le créateur le 2026-12-19 : « c'est pile ce que je
-- veux »). Propriétaire : ui-ux. DESSIN seulement : Controllers/HandsOnPcController garde les étapes, les appuis, la
-- caméra et les intentions envoyées au serveur ; il donne un état (State), ce module le montre.
--
-- - Onglet Carte : la VRAIE station vue d'en haut. La caméra du joueur monte (View), un cadre de bois l'entoure ; les
--   pistes sont dessinées dessus, l'étiquette de prix se pose sur ce qui se vend. Aucun second rendu 3D.
-- - La fiche (forfait de papier) n'apparaît QUE quand un achat est choisi, petite, du côté opposé à l'achat (retour du
--   créateur du 19/12 : « s'il y a toujours en gros affiché piste verte, ça fait bizarre »).
-- - Onglet Équipe : la fiche de Léa, sur une feuille posée dans le même cadre.
-- - Tailles en pixels de référence 1280 × 720 (UIScale). Une couche n'est refaite que si ce qu'elle montre change.
--
-- API : CartoonPc.View(a, b), CartoonPc.Near(view, point), CartoonPc.Open(parent, world, on) -> Handle

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local HandsOnShapes = require(Utilities:WaitForChild("HandsOnShapes"))
local HandsOnStart = require(Config:WaitForChild("HandsOnStart"))
local HandsOnTrack = require(Utilities:WaitForChild("HandsOnTrack"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Components = require(script.Parent:WaitForChild("Components"))

local CartoonPc = {}

local make = CartoonKit.Make
local T = CartoonKit.Tones
local INK, WHITE = CartoonKit.Ink, CartoonKit.White
local hex = Color3.fromHex
local MONEY = hex("5FE03C")
local SOFT_INK = hex("7A5430")

local W, H = 1280, 720
local FOV = 47 -- champ vertical de la vue d'en haut, pour 720 pixels de référence
local LEFT, TOP, WIDE, HIGH = 92, 114, 1096, 530 -- l'intérieur du cadre de bois

-- Ce que le monde donne : les deux bouts de la piste (attributs SlopeA et SlopeB du serveur) et les repères nommés.
export type World = { a: Vector3, b: Vector3, counter: Vector3?, rack: Vector3?, pc: Vector3? }

export type Lea = {
	hired: boolean,
	locked: boolean,
	selling: boolean,
	afford: boolean,
	level: number,
	levels: number,
	count: string?, -- « 12 / 20 clients servis », avant l'embauche
	mood: string,
	price: string,
	button: string,
	hint: string,
}

export type State = {
	tab: "Map" | "Team",
	money: string,
	offer: string?, -- achat proposé (nil : plus rien à vendre)
	building: boolean, -- achat de la Location (au râtelier), sinon une piste
	price: string,
	afford: boolean,
	advised: boolean, -- flèche « Ici ! »
	confirming: boolean, -- achat choisi : la fiche est montrée
	title: string,
	hint: string?,
	icon: string?,
	button: string,
	shape: string?, -- étape « Forme » : bouton qui passe d'une forme à l'autre
	owned: { string }, -- pistes posées
	soft: boolean, -- la 1re piste a été posée en « droite douce »
	soon: string?, -- « Bientôt », quand il n'y a plus rien à vendre
	badge: string?, -- « Nouveau ! » sur l'onglet Équipe
	teamOn: boolean, -- Léa est achetable ou embauchée
	lea: Lea,
}

export type Callbacks = {
	offer: () -> (),
	buy: () -> (),
	shape: () -> (),
	leave: () -> (),
	map: () -> (),
	team: () -> (),
	teamAct: () -> (),
}

export type Handle = {
	gui: ScreenGui,
	Refresh: (state: State) -> (),
	Focus: () -> GuiObject?,
	ShowLabels: (shown: boolean) -> (),
	Destroy: () -> (),
}

-- ===== Place à l'écran =====

-- Échelle et coin haut gauche du dessin : sous la barre de Roblox, avec une petite marge (télé).
local function place(): (number, Vector2)
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(W, H)
	local top = GuiService:GetGuiInset().Y
	local unit = math.max(math.min(size.X / W, (size.Y - top) / H) * 0.97, 0.2)
	return unit, Vector2.new((size.X - W * unit) / 2, top + (size.Y - top - H * unit) / 2)
end

-- Vue d'en haut : derrière le village, tournée vers la montagne. Le champ suit l'échelle du dessin, pour que la
-- station remplisse le cadre pareil sur une télé, un téléphone ou une tablette.
function CartoonPc.View(a: Vector3, b: Vector3): (CFrame, number)
	local flat = (a - b) * Vector3.new(1, 0, 1)
	local up = if flat.Magnitude > 1 then flat.Unit else Vector3.zAxis
	local ground = Vector3.new(b.X, b.Y, b.Z)
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else H
	local unit = place()
	local fov = 2 * math.deg(math.atan(math.tan(math.rad(FOV / 2)) * height / (H * unit)))
	return CFrame.lookAt(ground - up * 268 + Vector3.new(0, 159, 0), ground - up * 30), math.clamp(fov, 20, 100)
end

-- Vue rapprochée d'un point, dans le même sens que la vue d'en haut (un achat qu'on vient de faire).
function CartoonPc.Near(view: CFrame, point: Vector3): CFrame
	return CFrame.lookAt(point - view.LookVector * 62, point)
end

-- Tracés de la Config (mètres) -> monde, par les deux bouts de la 1re piste.
local function planOf(world: World): (Vector2) -> Vector3
	local guide = HandsOnTrack.GreenA()
	local a, b = world.a, world.b
	local from = guide[1]
	local u, v = guide[#guide] - from, Vector2.new(b.X - a.X, b.Z - a.Z)
	local square = math.max(u:Dot(u), 1e-6)
	local re, im = (v.X * u.X + v.Y * u.Y) / square, (v.Y * u.X - v.X * u.Y) / square
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	return function(point: Vector2): Vector3
		local d = point - from
		local x, z = a.X + d.X * re - d.Y * im, a.Z + d.X * im + d.Y * re
		local hit = Workspace:Raycast(Vector3.new(x, a.Y + 500, z), Vector3.new(0, -1200, 0), params)
		return Vector3.new(x, if hit then hit.Position.Y else a.Y, z)
	end
end

local function pathOf(id: string, soft: boolean): { Vector2 }
	if id == "GreenB" then
		return HandsOnStart.GreenBPath
	elseif id == "GreenC" then
		return HandsOnStart.GreenCPath
	end
	return if soft then HandsOnShapes.Points(HandsOnTrack.GreenA(), "Soft") else HandsOnTrack.GreenA()
end

-- ===== Petites pièces =====

local picture = CartoonKit.Sticker

local function clear(layer: Instance)
	for _, child in layer:GetChildren() do
		if not child:IsA("UIBase") then
			child:Destroy()
		end
	end
end

-- Glyphe de manette (rien au clavier ni au doigt).
local function glyph(parent: Instance, key: Enum.KeyCode, x: number, y: number, size: number)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		return
	end
	local image = Components.gamepadImage(key)
	if image then
		local hold = CartoonKit.Hold(parent, "Glyph", x, y, size, size)
		hold.ZIndex = 12
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 12,
		}, hold)
	end
end

-- Texte dans une zone d'une feuille (rétréci seulement si la phrase est trop longue).
local function line(
	parent: Instance,
	text: string,
	size: number,
	color: Color3,
	ink: number?,
	hand: boolean,
	box: { number }
): TextLabel
	local label = CartoonKit.Text(parent, text, size, color, ink, if hand then CartoonKit.Hand else nil)
	label.Position, label.Size = UDim2.fromOffset(box[1], box[2]), UDim2.fromOffset(box[3], box[4])
	label.TextWrapped = true
	label.TextScaled = true
	make("UITextSizeConstraint", { MinTextSize = 16, MaxTextSize = size }, label)
	return label
end

local function tag(parent: Instance, text: string, at: Vector2, width: number, angle: number)
	local chunk =
		CartoonKit.Chunk(parent, "Tag", T.Cream, { x = at.X, y = at.Y, w = width, h = 42, angle = angle }, 13, 6)
	chunk.hold.ZIndex = 4
	CartoonKit.Text(chunk.face, text, 23, INK)
end

-- ===== L'écran =====

function CartoonPc.Open(parent: Instance, world: World, view: CFrame, on: Callbacks): Handle
	local unit, corner = place()
	local camera = Workspace.CurrentCamera :: Camera
	local toWorld = planOf(world)
	local function screenAt(point: Vector3): Vector2
		local seen = camera:WorldToViewportPoint(point)
		return (Vector2.new(seen.X, seen.Y) - corner) / unit
	end

	local gui = make("ScreenGui", {
		Name = "HandsOnPc",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	local root = make("Frame", {
		Name = "Panel",
		Position = UDim2.fromOffset(corner.X, corner.Y),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		SelectionGroup = true,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
	}, gui) :: Frame
	make("UIScale", { Scale = unit }, root)
	-- Autour du cadre seulement : la station reste claire au milieu.
	for _, side in
		{
			{ -3000, -3000, 3090, 7000 },
			{ 1190, -3000, 3000, 7000 },
			{ 90, -3000, 1100, 3114 },
			{ 90, 646, 1100, 3000 },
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
	local function layer(name: string, z: number, under: Instance): Frame
		return make("Frame", {
			Name = name,
			Size = UDim2.fromOffset(W, H),
			BackgroundTransparency = 1,
			ZIndex = z,
		}, under)
	end
	local window = make("Frame", {
		Name = "Window",
		Position = UDim2.fromOffset(LEFT, TOP),
		Size = UDim2.fromOffset(WIDE, HIGH),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 1,
	}, root)
	local mapLayer = layer("Map", 1, window)
	mapLayer.Position = UDim2.fromOffset(-LEFT, -TOP)
	local tabLayer = layer("Tabs", 2, root)
	local frame = layer("Frame", 3, root)
	CartoonKit.Plank(frame, 90, 376, 44, 560, 0.6)
	CartoonKit.Plank(frame, 1190, 376, 44, 560, -0.5)
	CartoonKit.Plank(frame, 640, 114, 1160, 46, -0.5)
	CartoonKit.Plank(frame, 640, 646, 1160, 50, 0.6)
	local sheetLayer = layer("Sheet", 4, root)
	local top = layer("Top", 5, root)
	local money = CartoonKit.Money(top, 210, 78, "", nil)
	local leave = CartoonKit.Button(top, "Leave", T.Red, { x = 1186, y = 92, w = 84, h = 84, angle = 5 }, "X", 46)
	leave.SelectionImageObject = CartoonKit.Selection(26)
	leave.Activated:Connect(on.leave)
	glyph(top, Enum.KeyCode.ButtonB, 1232, 136, 40)

	local state: State? = nil
	local keys: { [string]: string } = {}
	local offerHit: TextButton? = nil
	local buyHit: TextButton? = nil
	local spotX = W / 2 -- où se trouve l'achat : la fiche se met de l'autre côté
	local teamHit: TextButton? = nil
	local teamSheet: Frame? = nil
	local teamTab: TextButton? = nil

	-- Vrai si cette couche doit être refaite (ce qu'elle montre a changé).
	local function changed(name: string, parts: { any }): boolean
		local texts = {}
		for _, part in parts do
			table.insert(texts, tostring(part))
		end
		local key = table.concat(texts, "|")
		if keys[name] == key then
			return false
		end
		keys[name] = key
		return true
	end

	-- Les deux onglets : celui qui est ouvert est grand et bleu, l'autre petit et crème.
	local function drawTabs(now: State)
		if not changed("tabs", { now.tab, now.badge, now.offer == nil }) then
			return
		end
		clear(tabLayer)
		local function oneTab(name: string, text: string, icon: string, x: number, active: boolean, act: () -> ())
			local box = if active
				then { x = x, y = 68, w = 232, h = 116, angle = -2 }
				else { x = x, y = 80, w = 206, h = 92, angle = 2.5 }
			local chunk = CartoonKit.Chunk(tabLayer, name, if active then T.Blue else T.Cream, box, 22, 8)
			local label = CartoonKit.Text(
				chunk.face,
				text,
				if active then 36 else 30,
				if active then WHITE else SOFT_INK,
				if active then 5 else nil
			)
			label.Position, label.Size = UDim2.fromOffset(74, 0), UDim2.new(1, -82, 1, -24)
			picture(
				chunk.hold,
				icon,
				if active then 46 else 42,
				if active then 42 else 34,
				if active then 84 else 60,
				-7,
				6
			)
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Text = "",
				Selectable = name == "TabTeam" and now.offer == nil, -- à la manette : L1 / R1
				SelectionImageObject = CartoonKit.Selection(26),
				ZIndex = 10,
			}, chunk.hold)
			hit.Activated:Connect(act)
			if name == "TabTeam" then
				teamTab = hit
			end
		end
		local onMap = now.tab == "Map"
		oneTab("TabMap", "Carte", "Map", if onMap then 516 else 520, onMap, on.map)
		oneTab("TabTeam", "Équipe", "Lea", 742, not onMap, on.team)
		glyph(
			tabLayer,
			if onMap then Enum.KeyCode.ButtonR1 else Enum.KeyCode.ButtonL1,
			if onMap then 870 else 392,
			64,
			44
		)
		if now.badge then
			local note =
				CartoonKit.Chunk(tabLayer, "New", T.Red, { x = 868, y = 24, w = 148, h = 40, angle = 5 }, 14, 5)
			note.hold.ZIndex = 11
			CartoonKit.Text(note.face, now.badge, 22, WHITE, 3)
			CartoonKit.Pulse(note.hold, 0.08)
		end
	end

	local function ribbon(id: string, soft: boolean, tone: CartoonKit.Tone): { Vector2 }
		local points = {}
		for _, point in pathOf(id, soft) do
			table.insert(points, screenAt(toWorld(point)))
		end
		CartoonKit.Draw(mapLayer, points, INK, 34, unit, 2)
		CartoonKit.Draw(mapLayer, points, tone.light, 25, unit, 2)
		return points
	end

	local function drawMap(now: State)
		local onMap = now.tab == "Map"
		mapLayer.Visible = onMap
		if
			not onMap
			or not changed("map", {
				now.offer,
				now.price,
				now.afford,
				now.advised,
				now.confirming,
				now.soft,
				now.badge,
				now.soon,
				table.concat(now.owned, ","),
			})
		then
			return
		end
		clear(mapLayer)
		offerHit = nil
		for _, id in now.owned do
			CartoonKit.Draw(mapLayer, ribbon(id, id == "GreenSlope" and now.soft, T.Green), WHITE, 4, unit, 2)
		end
		-- Ce qui se vend : la piste en pointillés dorés, ou le râtelier de la Location.
		local spot: Vector2? = nil
		if now.offer and now.building then
			spot = if world.rack then screenAt(world.rack + Vector3.new(0, 5, 0)) - Vector2.new(0, 44) else nil
		elseif now.offer then
			local path = CartoonKit.Sample(ribbon(now.offer, now.soft, T.Gold))
			CartoonKit.Dashes(mapLayer, path, T.Gold.dark)
			spot = path[#path]
			for _, p in path do
				if p.Y >= 285 then
					spot = p -- sur la partie visible de la piste, sous le bord haut du cadre
					break
				end
			end
		end
		-- Les noms, à côté des bâtiments (jamais dessus).
		if world.counter then
			tag(mapLayer, "Guichet", screenAt(world.counter) + Vector2.new(104, 20), 124, -3)
			-- La poulie du téléski : à 54 studs du guichet, vers la montagne.
			local flat = (world.a - world.b) * Vector3.new(1, 0, 1)
			tag(mapLayer, "Téléski", screenAt(world.counter + flat.Unit * 54) + Vector2.new(-98, -18), 124, -4)
		end
		if world.rack and not now.building then
			tag(mapLayer, "Skis", screenAt(world.rack) + Vector2.new(-76, -4), 84, 4)
		end
		if world.pc then
			tag(mapLayer, "Mon PC", screenAt(world.pc + Vector3.new(0, 6, 0)) + Vector2.new(108, 0), 118, 3)
		end
		spotX = if spot then spot.X else W / 2
		if spot and not now.confirming then
			local at = Vector2.new(math.clamp(spot.X, LEFT + 110, LEFT + WIDE - 110), math.clamp(spot.Y, TOP + 70, 590))
			local tone = if now.afford then T.Gold else T.Grey
			local width = math.clamp(52 + utf8.len(now.price) :: number * 22, 130, 260)
			local label =
				CartoonKit.Chunk(mapLayer, "Offer", tone, { x = at.X, y = at.Y, w = width, h = 72, angle = -5 }, 22, 10)
			label.hold.ZIndex = 8
			local text = CartoonKit.Text(label.face, now.price, 40, WHITE, 5)
			text.TextScaled = true
			make("UITextSizeConstraint", { MaxTextSize = 40 }, text)
			make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, text)
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Text = "",
				Selectable = true,
				SelectionImageObject = CartoonKit.Selection(26),
				ZIndex = 10,
			}, label.hold) :: TextButton
			hit.Activated:Connect(on.offer)
			offerHit = hit
			-- Une seule chose bouge à l'écran : la pastille « Nouveau ! » si elle est là, sinon le prix.
			if now.afford and now.badge == nil then
				CartoonKit.Pulse(label.hold, 0.09)
			end
			if now.advised then
				CartoonKit.Arrow(mapLayer, at - Vector2.new(width / 2 + 28, 6), "Ici !", unit)
			end
		elseif now.soon then
			tag(mapLayer, now.soon, Vector2.new(1030, 200), 150, -3)
		end
	end

	-- La fiche d'un achat : un petit forfait de papier, du côté opposé à l'achat.
	local function drawTicket(now: State)
		local shown = now.tab == "Map" and now.confirming and now.offer ~= nil
		local right = spotX < 660
		if
			not changed("sheet", {
				shown,
				right,
				now.title,
				now.hint,
				now.icon,
				now.price,
				now.afford,
				now.button,
				now.shape,
				now.tab,
				if now.tab == "Team"
					then `{now.lea.hired}{now.lea.level}{now.lea.count}{now.lea.mood}{now.lea.price}{now.lea.button}{now.lea.afford}{now.lea.hint}{now.lea.selling}`
					else "",
			})
		then
			return
		end
		clear(sheetLayer)
		buyHit, teamHit, teamSheet = nil, nil, nil
		if not shown then
			return
		end
		local w, h = 252, 330
		local sheet = CartoonKit.Sheet(sheetLayer, if right then 1014 else 266, 392, w, h, if right then 1.6 else -1.6)
		CartoonKit.Tape(sheetLayer, if right then 1014 else 266, 230, -4)
		if now.icon then
			picture(sheet, now.icon, 58, 66, 84, -6, 4)
		end
		local title = line(sheet, now.title, 28, INK, nil, false, { 106, 30, w - 118, 72 })
		title.TextXAlignment = Enum.TextXAlignment.Left
		if now.hint then
			line(sheet, now.hint, 27, INK, nil, true, { 10, 110, w - 20, 62 })
		end
		line(sheet, now.price, 46, if now.afford then MONEY else T.Grey.light, 5, false, { 14, 174, w - 28, 54 })
		local hit = CartoonKit.Button(
			sheet,
			"Buy",
			if now.afford then T.Green else T.Grey,
			{ x = w / 2, y = 280, w = 214, h = 72, angle = -2 },
			now.button,
			34
		)
		hit.SelectionImageObject = CartoonKit.Selection(26)
		hit.Activated:Connect(on.buy)
		glyph(sheet, Enum.KeyCode.ButtonA, w - 22, 248, 42)
		buyHit = hit
		if now.shape then
			local other = CartoonKit.Button(
				sheet,
				"Shape",
				T.Cream,
				{ x = w / 2, y = 364, w = 190, h = 52, angle = 1 },
				now.shape,
				24
			)
			other.Selectable = false -- à la manette : L1 / R1
			other.Activated:Connect(on.shape)
		end
	end

	-- L'équipe : la fiche de Léa sur une grande feuille.
	local function drawTeam(now: State)
		if now.tab ~= "Team" or teamSheet ~= nil then
			return
		end
		local lea = now.lea
		local sheet = CartoonKit.Sheet(sheetLayer, 640, 384, 900, 420, -0.8)
		CartoonKit.Tape(sheetLayer, 250, 186, -8, 110)
		CartoonKit.Tape(sheetLayer, 1030, 178, 7, 110)
		picture(sheet, "Lea", 142, 138, 204, -3, 3)
		local name = line(sheet, "Léa", 58, T.Gold.light, 6, false, { 268, 26, 180, 70 })
		name.TextXAlignment = Enum.TextXAlignment.Left
		local job = line(sheet, "Guichet", 36, SOFT_INK, nil, true, { 270, 92, 220, 44 })
		job.TextXAlignment = Enum.TextXAlignment.Left
		if lea.count then
			local count = line(
				sheet,
				lea.count,
				28,
				if lea.selling then T.Green.dark else hex("E23B2E"),
				nil,
				false,
				{ 270, 142, 250, 66 }
			)
			count.TextXAlignment = Enum.TextXAlignment.Left
		end
		if lea.hired then
			for index = 1, lea.levels do
				local dot = CartoonKit.Hold(sheet, `Level{index}`, 286 + (index - 1) * 42, 168, 30, 30)
				dot.BackgroundTransparency = 0
				dot.BackgroundColor3 = if index <= lea.level then T.Gold.base else WHITE
				CartoonKit.Round(dot, 15)
				CartoonKit.Outline(dot, 4)
			end
		end
		line(sheet, `« {lea.mood} »`, 36, SOFT_INK, nil, true, { 34, 266, 480, 116 })
		make("Frame", {
			Position = UDim2.fromOffset(548, 34),
			Size = UDim2.fromOffset(4, 350),
			BackgroundColor3 = T.Cream.dark,
			BackgroundTransparency = 0.5,
		}, sheet)
		line(sheet, lea.hint, 36, INK, nil, true, { 572, 36, 306, 104 })
		line(sheet, lea.price, 58, if lea.afford then MONEY else T.Grey.light, 6, false, { 580, 148, 290, 74 })
		local hit = CartoonKit.Button(
			sheet,
			"TeamButton",
			if lea.afford then T.Green else T.Grey,
			{ x = 725, y = 312, w = 270, h = 92, angle = -2 },
			lea.button,
			34
		)
		hit.SelectionImageObject = CartoonKit.Selection(30)
		hit.Selectable = lea.selling
		hit.Activated:Connect(on.teamAct)
		if lea.selling then
			glyph(sheet, Enum.KeyCode.ButtonA, 858, 268, 46)
		end
		teamHit = hit
		teamSheet = sheet
	end

	gui.Parent = parent
	local handle = {} :: Handle
	handle.gui = gui

	function handle.Refresh(now: State)
		state = now
		-- Les repères se calculent depuis la vue d'en haut, même si la caméra bouge encore.
		local at, fov = camera.CFrame, camera.FieldOfView
		local _, wanted = CartoonPc.View(world.a, world.b)
		camera.CFrame, camera.FieldOfView = view, wanted
		money.Text = now.money
		drawTabs(now)
		drawMap(now)
		drawTicket(now)
		drawTeam(now)
		camera.CFrame, camera.FieldOfView = at, fov
	end

	function handle.Focus(): GuiObject?
		local now = state
		if now == nil then
			return nil
		elseif now.tab == "Team" then
			return if now.lea.selling and teamHit then teamHit else leave
		end
		return if now.confirming and buyHit
			then buyHit
			elseif offerHit then offerHit
			elseif now.teamOn and teamTab then teamTab
			else leave
	end

	function handle.ShowLabels(shown: boolean)
		mapLayer.Visible = shown and state ~= nil and (state :: State).tab == "Map"
		sheetLayer.Visible = shown
	end

	function handle.Destroy()
		gui:Destroy()
	end

	return handle
end

return CartoonPc
