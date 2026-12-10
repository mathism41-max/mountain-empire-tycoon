--!strict
-- NotebookScene : scène du carnet d'Émile (8 s ; courte 3,5 s ; désactivée) : Marcel dénoue le cordon, pages tournées en stop motion, plan de la vallée et ses cercles au crayon, emplacements surlignés dans la vraie vallée (contours tracés en 4 images, silhouettes fantômes), gardés au sol après la cinématique. Propriétaire : lead-luau-developer.
--
-- Planche : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 §2.1 à §2.3 (DEC-048) ; temps : Config/CinematicShots
-- (Notebook, NotebookShort : beats). Déclencheur : ProgressEvent « FreeBuildUnlocked » (PadService, plaque Notebook).
-- EMPLACEMENTS (B6) : groupes de SpotRules.NotebookGroups (gabarit Config/ValleyTemplate.Emplacements), avec la
-- station vivante du joueur par NotebookScene.SetSpotsProvider (branché par CinematicController) ; sans fournisseur :
-- gabarit avec la location sur Rental_A (elle y est toujours au carnet).
-- Tout est LOCAL ; Marcel n'existe pas encore dans le monde : un remplaçant apparaît à côté de l'avatar au début (K1)
-- et disparaît à la coupe vers la vallée (K3). La vraie station continue de tourner (rien n'est ralenti côté serveur).
-- Après la cinématique : les contours restent au sol (pulsation lente) jusqu'au mode construction, au plus
-- CinematicShots.NotebookSpotsSeconds s.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Buildings = require(Config:WaitForChild("Buildings"))
local CinematicShots = require(Config:WaitForChild("CinematicShots"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local ShotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ShotRules"))
local SpotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SpotRules"))

local MarcelPose = require(script.Parent:WaitForChild("MarcelPose"))
local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

export type Spot = { id: string?, kind: string, x: number, z: number, size: Vector2, height: number? }

local SPOTS_FOLDER = "MET_NotebookSpots"
local CANVAS = Vector2.new(600, 400) -- pixels de la double page (12 x 8 studs à 50 px par stud)
local PAGE_FONT = Enum.Font.IndieFlower
local PAGE_TEXT_SIZE = 24
local PENCIL = Color3.fromHex("5A5A66")
local GLACIER = Color3.fromHex("8FD3FF")
local PAGES = 6

local NotebookScene = {}

local spotsProvider: (() -> { { Spot } })? = nil
local buildModeCheck: (() -> boolean)? = nil
local keeperToken = 0

-- B6 : fournisseur des groupes d'emplacements (un groupe = les places d'un même bâtiment, allumées ensemble).
function NotebookScene.SetSpotsProvider(provider: (() -> { { Spot } })?)
	spotsProvider = provider
end

-- Vrai quand le joueur est en mode construction (les contours s'effacent alors).
function NotebookScene.SetBuildModeCheck(check: (() -> boolean)?)
	buildModeCheck = check
end

local function groups(): { { Spot } }
	local provider = spotsProvider
	if provider then
		local ok, result = pcall(provider)
		if ok and typeof(result) == "table" and #result > 0 then
			return result
		end
	end
	return SpotRules.NotebookGroups({ { id = 1, kind = "Rental", x = 0, z = 0, rot = 0, spot = "Rental_A" } }) :: any
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zAxis
end

local function onGround(ctx: SceneContext, p: Vector3): Vector3
	local y = ctx.world.groundAt(p.X, p.Z)
	return Vector3.new(p.X, if typeof(y) == "number" then y else p.Y, p.Z)
end

-- Centre du cadre de K3 : milieu des emplacements surlignés (repli : centre de la zone Building).
local function frontCenter(ctx: SceneContext): Vector3
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, group in groups() do
		for _, spot in group do
			minX, maxX = math.min(minX, spot.x), math.max(maxX, spot.x)
			minZ, maxZ = math.min(minZ, spot.z), math.max(maxZ, spot.z)
		end
	end
	if minX <= maxX then
		return ctx.toWorld((minX + maxX) / 2, (minZ + maxZ) / 2)
	end
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == "Building" then
			local center = (zone.min + zone.max) / 2
			return ctx.toWorld(center.X, center.Y)
		end
	end
	return ctx.toWorld(0, -57)
end

function NotebookScene.StreamPoints(ctx: SceneContext): { Vector3 }
	return { frontCenter(ctx) }
end

-- ===== Emplacements (contours au sol) =====

type Outline = { sides: { BasePart }, ghost: BasePart }

local function spotsFolder(): Folder
	local existing = Workspace:FindFirstChild(SPOTS_FOLDER)
	if existing and existing:IsA("Folder") then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = SPOTS_FOLDER
	folder.Parent = Workspace
	return folder
end

local function buildOutlines(ctx: SceneContext, folder: Folder): { { Outline } }
	local out: { { Outline } } = {}
	local rotation = ctx.world.origin.Rotation
	for _, group in groups() do
		local outlines: { Outline } = {}
		for _, spot in group do
			local spec = Buildings.Specs[spot.kind]
			local height = if spec then spec.height else (spot.height or 8)
			local at = CFrame.new(ctx.toWorld(spot.x, spot.z)) * rotation
			table.insert(outlines, Props.SpotOutline(folder, at, spot.size, height))
		end
		table.insert(out, outlines)
	end
	return out
end

-- Contour tracé en 4 images (un côté par image), silhouette à la 4e ; mouvements réduits : fondu en 2 images.
local function drawOutline(outline: Outline, frame: number, reduced: boolean, glow: number)
	for index, side in outline.sides do
		local shown = if reduced then frame >= 0 else frame >= index - 1
		local base = if reduced and frame == 0 then 0.55 else 0.1
		side.Transparency = if shown then math.max(0, base - glow) else 1
	end
	outline.ghost.Transparency = if frame >= (if reduced then 1 else 3) then 0.8 - glow * 0.3 else 1
end

local function hideOutline(outline: Outline)
	for _, side in outline.sides do
		side.Transparency = 1
	end
	outline.ghost.Transparency = 1
end

-- Garde les contours au sol après la cinématique : pulsation lente, effacés au mode construction ou après le délai.
local function keepOutlines(folder: Folder, all: { { Outline } })
	keeperToken += 1
	local token = keeperToken
	local started = os.clock()
	local connection: RBXScriptConnection? = nil
	local function stop()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		folder:Destroy()
	end
	connection = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - started
		local check = buildModeCheck
		if token ~= keeperToken or elapsed > CinematicShots.NotebookSpotsSeconds or (check ~= nil and check()) then
			stop()
			return
		end
		local glow = 0.08 * (1 + math.sin(elapsed * 2.4))
		for _, group in all do
			for _, outline in group do
				drawOutline(outline, 99, false, glow)
			end
		end
	end)
end

-- ===== Carnet (double page en SurfaceGui) =====

local function makeLine(parent: Instance, a: Vector2, b: Vector2, thickness: number, color: Color3)
	local delta = b - a
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = color
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	line.Size = UDim2.fromOffset(delta.Magnitude, thickness)
	line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	line.Parent = parent
end

local function polyline(parent: Instance, points: { Vector2 })
	for index = 2, #points do
		makeLine(parent, points[index - 1], points[index], 3, PENCIL)
	end
end

local function makeCircle(parent: Instance, center: Vector2, radius: number): (Frame, UIStroke)
	local circle = Instance.new("Frame")
	circle.BackgroundTransparency = 1
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromOffset(center.X, center.Y)
	circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Color = PENCIL
	stroke.Thickness = 2
	stroke.Parent = circle
	circle.Parent = parent
	return circle, stroke
end

local function pageFrame(parent: Instance, name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Visible = false
	frame.Parent = parent
	makeLine(
		frame,
		Vector2.new(CANVAS.X / 2, 10),
		Vector2.new(CANVAS.X / 2, CANVAS.Y - 10),
		2,
		Color3.fromHex("B9A98A")
	)
	return frame
end

-- Six croquis au crayon (piste, télésiège en trois morceaux, terrasse, chalet, téléski, restaurant), sans texte.
local function sketchPages(surface: Instance): { Frame }
	local pages: { Frame } = {}
	local v = Vector2.new
	local sketches: { (Frame) -> () } = {
		function(f)
			polyline(f, { v(380, 60), v(470, 140), v(400, 220), v(500, 330) })
			polyline(f, { v(380, 60), v(380, 30), v(410, 40), v(380, 50) })
		end,
		function(f)
			for _, segment in { { 330, 420 }, { 440, 500 }, { 520, 580 } } do
				makeLine(
					f,
					v(segment[1], 300 - (segment[1] - 330) * 0.8),
					v(segment[2], 300 - (segment[2] - 330) * 0.8),
					3,
					PENCIL
				)
				makeLine(f, v(segment[1] + 10, 300 - (segment[1] - 320) * 0.8), v(segment[1] + 10, 340), 3, PENCIL)
			end
		end,
		function(f)
			polyline(f, { v(340, 280), v(560, 280), v(560, 330), v(340, 330), v(340, 280) })
			for _, x in { 380, 450, 520 } do
				polyline(f, { v(x - 25, 240), v(x, 210), v(x + 25, 240), v(x - 25, 240) })
				makeLine(f, v(x, 240), v(x, 280), 2, PENCIL)
			end
		end,
		function(f)
			polyline(f, { v(380, 200), v(520, 200), v(520, 320), v(380, 320), v(380, 200) })
			polyline(f, { v(360, 210), v(450, 120), v(540, 210) })
		end,
		function(f)
			makeLine(f, v(340, 340), v(570, 80), 3, PENCIL)
			for _, x in { 380, 440, 500 } do
				makeLine(f, v(x, 340 - (x - 340) * 1.13), v(x, 360 - (x - 340) * 1.13), 2, PENCIL)
			end
		end,
		function(f)
			polyline(f, { v(360, 220), v(560, 220), v(560, 330), v(360, 330), v(360, 220) })
			polyline(f, { v(520, 220), v(520, 170), v(540, 170), v(540, 220) })
		end,
	}
	for index, draw in sketches do
		local frame = pageFrame(surface, `Page{index}`)
		-- Lignes d'écriture factices sur la page de gauche.
		for row = 1, 5 do
			makeLine(frame, v(40, 60 + row * 50), v(250, 60 + row * 50), 2, Color3.fromHex("A9A9B4"))
		end
		draw(frame)
		table.insert(pages, frame)
	end
	return pages
end

type Circle = { frame: Frame, stroke: UIStroke, radius: number }

-- Plan de la vallée : zones du gabarit et petits cercles au crayon (un groupe par bâtiment) ; texte d'Émile en bas.
local function valleyPage(surface: Instance, all: { { Spot } }): (Frame, { { Circle } })
	local frame = pageFrame(surface, "ValleyPlan")
	local function map(x: number, z: number): Vector2
		return Vector2.new(30 + (x + 200) / 400 * (CANVAS.X - 60), 330 - (z + 130) / 570 * 300)
	end
	for _, zone in ValleyTemplate.Zones do
		local a, b = map(zone.min.X, zone.min.Y), map(zone.max.X, zone.max.Y)
		polyline(frame, {
			Vector2.new(a.X, a.Y),
			Vector2.new(b.X, a.Y),
			Vector2.new(b.X, b.Y),
			Vector2.new(a.X, b.Y),
			Vector2.new(a.X, a.Y),
		})
	end
	local circles: { { Circle } } = {}
	for _, group in all do
		local list: { Circle } = {}
		for _, spot in group do
			local center = map(spot.x, spot.z)
			local radius = 14
			local circle, stroke = makeCircle(frame, center, radius)
			local mark = Instance.new("TextLabel")
			mark.BackgroundTransparency = 1
			mark.Position = UDim2.fromOffset(center.X + radius, center.Y - radius * 2)
			mark.Size = UDim2.fromOffset(20, 24)
			mark.Font = PAGE_FONT
			mark.TextSize = 22
			mark.TextColor3 = PENCIL
			mark.Text = "?"
			mark.Parent = frame
			table.insert(list, { frame = circle, stroke = stroke, radius = radius })
		end
		table.insert(circles, list)
	end
	return frame, circles
end

type PageWord = { label: TextLabel, scale: UIScale }

local function pageText(frame: Frame, text: string): { PageWord }
	local words = string.split(text, " ")
	local widths: { number } = {}
	local total = 0
	local space = 6
	for _, word in words do
		local ok, size = pcall(function(): Vector2
			return TextService:GetTextSize(word, PAGE_TEXT_SIZE, PAGE_FONT, Vector2.new(2000, 200))
		end)
		local width = if ok then size.X else #word * 11
		table.insert(widths, width)
		total += width + space
	end
	local out: { PageWord } = {}
	local x = (CANVAS.X - total) / 2
	for index, word in words do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromOffset(x + widths[index] / 2, CANVAS.Y - 34)
		label.Size = UDim2.fromOffset(widths[index] + 6, 30)
		label.Font = PAGE_FONT
		label.TextSize = PAGE_TEXT_SIZE
		label.TextColor3 = Color3.fromHex("1E2A4A")
		label.Text = word
		label.Visible = false
		label.Parent = frame
		local scale = Instance.new("UIScale")
		scale.Parent = label
		table.insert(out, { label = label, scale = scale })
		x += widths[index] + space
	end
	return out
end

-- ===== Construction =====

function NotebookScene.Build(ctx: SceneContext): Scene
	local seq = ctx.sequence
	local beats = seq.beats
	local slows = seq.slows
	local up = Vector3.yAxis
	local focus = ctx.gameFocus
	local forward = flat(ctx.gameCamera.LookVector)
	local right = forward:Cross(up)
	local origin = ctx.world.origin
	local uphill = flat(origin:VectorToWorldSpace(Vector3.zAxis))
	local front = frontCenter(ctx)
	local hasIntro = beats.PagesFrom ~= nil

	local marcelPos = onGround(ctx, focus + forward * 14 + right * 6)
	local bookCenter = onGround(ctx, focus) + up * 150
	local subjects: { [string]: CFrame } = {
		Land = CFrame.lookAt(focus, focus + forward),
		Marcel = CFrame.lookAt(marcelPos, marcelPos + flat(focus - marcelPos)),
		Book = CFrame.lookAt(bookCenter, bookCenter + forward),
		Front = CFrame.lookAt(front, front + uphill),
	}

	-- Emplacements (dossier gardé après la cinématique).
	local folder = spotsFolder()
	local spotGroups = groups()
	local outlines = buildOutlines(ctx, folder)

	-- K1 et K2 : Marcel, cordon, carnet ouvert sur un pupitre (hors de la vallée, au-dessus du front de neige).
	local marcel: Props.Rig? = nil
	local pages: { Frame } = {}
	local plan: Frame? = nil
	local circles: { { Circle } } = {}
	local words: { PageWord } = {}
	local desk: Instance? = nil
	-- DEC-115 (règle du créateur rappelée le 2026-12-10) : Marcel en vrai personnage Roblox R15 (MarcelPose, gabarit
	-- nommé « Marcel ») qui tend le carnet ficelé de son cordon rouge (Parts suivant la main droite) ; repli : mannequin.
	local marcelR15: MarcelPose.Pose? = nil
	local heldBook: BasePart? = nil
	local heldCord: BasePart? = nil
	if hasIntro then
		marcelR15 = MarcelPose.New()
	end
	local marcelPose = marcelR15
	if marcelPose then
		local holder = marcelPose.rig.holder
		holder.Name = "Prop_MarcelR15"
		MarcelPose.Place(marcelPose, marcelPos, focus)
		heldBook = Props.Part(
			holder,
			"Notebook",
			Vector3.new(1.5, 1.9, 0.25),
			holder:GetPivot(),
			Props.Colors.Brown,
			Enum.Material.Fabric
		)
		heldCord = Props.Part(
			holder,
			"Cord",
			Vector3.new(1.55, 0.12, 0.3),
			holder:GetPivot(),
			Props.Colors.Red,
			Enum.Material.Fabric
		)
		holder.Parent = Props.Folder()
	end
	if hasIntro and marcelPose == nil then
		local rig = Props.Mannequin("Marcel", {
			skin = Props.Colors.SkinOld,
			coat = Props.Colors.Brown,
			pants = Props.Colors.Charcoal,
			hat = Props.Colors.Charcoal,
			moustache = true,
			notebook = true,
		})
		Props.Place(rig, subjects.Marcel)
		marcel = rig
	end
	if hasIntro then
		local book = Instance.new("Model")
		book.Name = "Prop_NotebookDesk"
		Props.Part(
			book,
			"Desk",
			Vector3.new(40, 1, 40),
			subjects.Book * CFrame.new(0, -0.7, 0),
			Props.Colors.Brown,
			Enum.Material.WoodPlanks
		)
		local pageCF = CFrame.lookAt(bookCenter + up * 0.1, bookCenter + up * 1.1, forward)
		Props.Part(
			book,
			"Cover",
			Vector3.new(12.8, 8.6, 0.15),
			pageCF * CFrame.new(0, 0, 0.12),
			Props.Colors.Brown,
			Enum.Material.Fabric
		)
		local sheet =
			Props.Part(book, "Pages", Vector3.new(12, 8, 0.1), pageCF, Props.Colors.Paper, Enum.Material.SmoothPlastic)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = CANVAS
		surface.LightInfluence = 0.4
		surface.Parent = sheet
		pages = sketchPages(surface)
		local valleyFrame, valleyCircles = valleyPage(surface, spotGroups)
		plan = valleyFrame
		circles = valleyCircles
		words = pageText(valleyFrame, ctx.text("Page"))
		book.Parent = Props.Folder()
		desk = book
	end
	local pageEvent: ShotRules.TextEvent =
		{ id = "Page", key = "Page", style = "Words", slot = "Low", at = beats.PageText or 1e9, out = 1e9 }
	local cord = if marcel then marcel.parts.Cord else nil
	local cordRest = if cord then cord.CFrame else CFrame.identity

	local function groupFrame(index: number, t: number): number?
		local at = beats[`Group{index}`]
		if at == nil or t < at then
			return nil
		end
		return ShotRules.Frame(t - at)
	end

	local function update(t: number)
		-- K1 (personnage R15) : Marcel tend le carnet de la main droite, le cordon glisse au ralenti.
		if marcelPose and hasIntro then
			local holder = marcelPose.rig.holder
			if t < beats.ValleyFrom then
				local open = math.clamp((t - beats.OpenFrom) / 0.5, 0, 1)
				local arm = 10 + 65 * (1 - (1 - open) ^ 3)
				local hand = MarcelPose.Pose(marcelPose, arm, t, focus + up * 3, ctx.reduced)
				local toward = flat(focus - marcelPos)
				local bookFrame = CFrame.lookAt(hand, hand + toward) * CFrame.new(0, 0.2, -0.35)
				if heldBook then
					heldBook.CFrame = bookFrame
				end
				if heldCord then
					local u = ShotRules.PropProgress(slows, t, beats.CordFrom, beats.CordTo)
					heldCord.CFrame = bookFrame * CFrame.new(0, -2.6 * u * u, 0) * CFrame.Angles(u * 1.2, 0, 0)
				end
			elseif holder.Parent then
				holder:Destroy()
				if desk then
					desk:Destroy()
				end
			end
		end
		-- K1 (repli mannequin) : le cordon glisse au ralenti, Marcel tend le carnet.
		local rig = marcel
		if rig and hasIntro then
			if t < beats.ValleyFrom then
				if cord then
					local u = ShotRules.PropProgress(slows, t, beats.CordFrom, beats.CordTo)
					if u > 0 then
						cord:SetAttribute("HeldBy", nil)
						cord.CFrame = cordRest * CFrame.new(0, -2.6 * u * u, 0) * CFrame.Angles(u * 1.2, 0, 0)
					end
				end
				local open = math.clamp((t - beats.OpenFrom) / 0.5, 0, 1)
				Props.PoseArm(rig, "Left", 75 * (1 - (1 - open) ^ 3))
			elseif rig.model.Parent then
				rig.model:Destroy()
				if desk then
					desk:Destroy()
				end
			end
		end
		-- K2 : pages en stop motion (une toutes les 2 images), arrêt sur le plan ; cercles colorés en 4 images.
		if hasIntro and t >= beats.PagesFrom and t < beats.ValleyFrom then
			local frame = ShotRules.Frame(t - beats.PagesFrom)
			local page = math.floor(frame / 2) + 1
			for index, sheetPage in pages do
				sheetPage.Visible = page <= PAGES and index == page
			end
			if plan then
				plan.Visible = t >= beats.PagesTo
			end
			for index, list in circles do
				local at = beats[`Circle{index}`]
				local k = if at and t >= at then ShotRules.Frame(t - at) else -1
				for _, circle in list do
					if k >= 0 then
						local step = math.min(k, 3)
						circle.stroke.Color = GLACIER
						circle.stroke.Thickness = 2 + step
						local grow = if ctx.reduced then 1 else ({ 0.5, 0.8, 1.1, 1 })[step + 1]
						circle.frame.Size = UDim2.fromOffset(circle.radius * 2 * grow, circle.radius * 2 * grow)
						circle.stroke.Transparency = if ctx.reduced and k == 0 then 0.5 else 0
					end
				end
			end
			local states = ShotRules.TextFrame(pageEvent, t, #words, ctx.reduced)
			for index, word in words do
				local state = if states then states[index] else nil
				word.label.Visible = state ~= nil and state.alpha > 0
				if state then
					word.scale.Scale = math.max(state.scale, 0.01)
					word.label.Rotation = state.rotation
					word.label.TextTransparency = 1 - state.alpha
				end
			end
		end
		-- K3 : contours par groupes sur les temps ; tous pulsent une fois ensemble.
		local pulseAt = beats.Pulse
		local glow = if pulseAt
				and t >= pulseAt
				and t < pulseAt + 0.3
			then 0.1 * math.sin(math.pi * (t - pulseAt) / 0.3)
			else 0
		for index, group in outlines do
			local frame = groupFrame(index, t)
			for _, outline in group do
				if frame then
					drawOutline(outline, frame, ctx.reduced, glow)
				else
					hideOutline(outline)
				end
			end
		end
	end

	return {
		subjects = subjects,
		gameCamera = nil,
		gameFocus = nil,
		update = update,
		finish = function(_skipped: boolean)
			keepOutlines(folder, outlines)
		end,
		cleanup = function() end,
	}
end

-- Réglage « désactivées » : aucune prise de caméra ; contours surlignés en fondu, bannière, gardés au sol.
function NotebookScene.Disabled(ctx: SceneContext)
	local folder = spotsFolder()
	local outlines = buildOutlines(ctx, folder)
	SequencePlayer.ShowBanner(ctx.text("Banner"), 3, false)
	task.spawn(function()
		local started = os.clock()
		while os.clock() - started < 0.5 and folder.Parent do
			local k = if os.clock() - started < 0.25 then 0 else 1
			for _, group in outlines do
				for _, outline in group do
					drawOutline(outline, k, true, 0)
				end
			end
			task.wait()
		end
		if folder.Parent then
			keepOutlines(folder, outlines)
		end
	end)
end

return NotebookScene
