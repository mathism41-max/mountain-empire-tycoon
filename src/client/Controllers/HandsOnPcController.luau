--!strict
-- HandsOnPcController : écran de l'ordinateur (PC) de la « nouvelle boucle du début », lot 3 (Features.HandsOnStart éteint par défaut) : la Carte de la vallée vue de dessus, la pose de la piste verte en deux appuis, puis la mini-cinématique de l'ouverture. Version simple et provisoire. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici. Le serveur (Services/HandsOnService) dit si le PC est allumé (attribut HandsOnPc), ce qu'il
--   vend (HandsOnPcOffer), à quel prix (HandsOnPcPrice), si le joueur peut payer (HandsOnPcAfford), et compte les
--   achats réussis (HandsOnBuySeq). « Valider » renvoie l'intention CounterServe déjà existante, sans aucune donnée :
--   le serveur relit la place du joueur (au PC), le prix et le solde, et n'achète jamais deux fois.
-- - UN seul écran : la Carte (dessin : HandsOn/MapSketch, formes : Utilities/MapSketchRules). Une seule chose est
--   sélectionnable : la piste verte, avec son prix. Un appui la choisit, un appui valide (étapes
--   MapSketchRules.Steps : une étape « Forme » s'ajoutera entre les deux). Pas d'onglet, pas de liste, 8 mots au plus.
--   Pas assez d'argent : prix grisé, l'appui est refusé (son), aucun message. Après l'achat : « Bientôt ».
-- - Manette d'abord : la piste est sélectionnée à l'ouverture (Croix ou Carré choisit puis valide, Rond revient puis
--   sort) ; clavier : E / Retour arrière ; souris et tactile : les boutons. Contexte d'entrées à part, prioritaire.
-- - Caméra (skill motion-design) : approche de l'écran en Cubic Out (0,45 s), retour en Sine InOut (0,3 s).
--   Mini-cinématique d'environ 4 s après l'achat, PASSABLE d'un appui : vue sur le bas de la piste, les sapins tombent,
--   des ciseaux coupent un ruban, les premiers skieurs descendent, puis retour à l'écran. Tout est en pièces simples
--   provisoires créées ici puis retirées : aucun modèle sauvegardé n'est touché (la vraie piste est posée par le
--   serveur). « Cinématiques : désactivées » ou « Réduire les mouvements » : aucun mouvement de caméra, effet
--   immédiat (son d'achat, écran mis à jour).
-- - Le « bzzt » de l'allumage : son provisoire (celui d'une plaque qui devient abordable), joué quand le PC s'allume.
--
-- API publique :
--   HandsOnPcController.IsOpen(): boolean
--   HandsOnPcController.Open()      -- appelé par HandsOnController.Activate (invite « Ouvrir » devant le PC)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Format = require(Utilities:WaitForChild("Format"))
local InputActions = require(Config:WaitForChild("InputActions"))
local MapSketchRules = require(Utilities:WaitForChild("MapSketchRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local NewStart = require(Config:WaitForChild("NewStart"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local Settings = require(Types:WaitForChild("Settings"))

local Client = script.Parent.Parent
local CarnetTheme = require(Client:WaitForChild("UI"):WaitForChild("CarnetTheme"))
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local MapSketch = require(Client:WaitForChild("HandsOn"):WaitForChild("MapSketch"))
local SettingsController = require(script.Parent.SettingsController)

local HandsOnPcController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_PC = "HandsOnPc"
local ATTR_OFFER = "HandsOnPcOffer"
local ATTR_PRICE = "HandsOnPcPrice"
local ATTR_AFFORD = "HandsOnPcAfford"
local ATTR_BUY_SEQ = "HandsOnBuySeq"
local PC_TAG = "HandsOnPc"
local FOLDER_NAME = "MET_HandsOn"

-- Textes provisoires (8 mots au plus à l'écran, tous comptés).
local TEXT = table.freeze({
	Slope = "Piste verte",
	Confirm = "Valider",
	Leave = "Sortir",
	Soon = "Bientôt",
})

local C = CarnetTheme.Colors
local F = CarnetTheme.Fonts

local CAM_IN = TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local CAM_OUT = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CAM_SCENE = TweenInfo.new(0.6, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local PRESS_GAP = 0.25 -- s : un appui ne compte qu'une fois (bouton + touche liés au même geste)
local BUY_WAIT = 2.5 -- s : sans réponse du serveur, l'écran se débloque
local CONTEXT_NAME = "HandsOnPc"
local CONTEXT_PRIORITY = 2900

type Screen = {
	gui: ScreenGui,
	map: MapSketch.Handle,
	slopeButton: TextButton,
	title: TextLabel,
	price: TextLabel,
	confirm: TextButton,
	leave: TextButton,
}

local open = false
local screen: Screen? = nil
local step: MapSketchRules.Step = "Choose"
local busy = false -- achat envoyé, réponse attendue
local scene = false -- mini-cinématique en cours
local skip = false
local lastPressAt = 0
local cameraTaken = false
local cameraBack: CFrame? = nil
local screenView: CFrame? = nil
local controls: any = nil -- ControlModule du PlayerModule de Roblox (module du moteur sans type exporté)
local context: InputContext? = nil
local contextTried = false
local lastSeq = 0
local lastLit: boolean? = nil

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function reduced(): boolean
	return Feedback.VisualOptions().reducedMotion
end

local function cinematicsOff(): boolean
	return SettingsController.IsLoaded() and SettingsController.Get().cinematics == Settings.Enums.Cinematics.Off
end

local function ownFolder(): Instance?
	local root = Workspace:FindFirstChild(FOLDER_NAME)
	return if root then root:FindFirstChild(tostring(player.UserId)) else nil
end

local function pcAnchor(): BasePart?
	for _, instance in CollectionService:GetTagged(PC_TAG) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

-- ===== Contrôles du personnage (coupés pendant l'écran) =====

local function getControls(): any
	if controls ~= nil then
		return controls
	end
	local ok, result = pcall(function()
		local scripts = player:FindFirstChild("PlayerScripts")
		local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
		if module and module:IsA("ModuleScript") then
			local api = (require :: any)(module)
			if typeof(api) == "table" and typeof(api.GetControls) == "function" then
				return api:GetControls()
			end
		end
		return nil
	end)
	controls = if ok then result else nil
	return controls
end

local function setControls(on: boolean)
	local module = getControls()
	if module then
		pcall(function()
			if on then
				module:Enable()
			else
				module:Disable()
			end
		end)
	end
end

-- ===== Caméra =====

local function tweenCamera(info: TweenInfo, goal: CFrame)
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local tween = TweenService:Create(camera, info, { CFrame = goal })
	tween:Play()
	tween.Completed:Wait()
	tween:Destroy()
end

local function takeCamera()
	local camera = Workspace.CurrentCamera
	local anchor = pcAnchor()
	if camera == nil or anchor == nil or reduced() or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	cameraBack = camera.CFrame
	cameraTaken = true
	camera.CameraType = Enum.CameraType.Scriptable
	-- Devant l'écran, du côté du tapis (l'ancre regarde le tapis).
	local view = CFrame.lookAt((anchor.CFrame * CFrame.new(0, 0.4, -5.5)).Position, anchor.Position)
	screenView = view
	tweenCamera(CAM_IN, view)
end

local function giveCamera()
	local camera = Workspace.CurrentCamera
	if not cameraTaken then
		return
	end
	cameraTaken = false
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		if cameraBack then
			tweenCamera(CAM_OUT, cameraBack)
		end
		camera.CameraType = Enum.CameraType.Custom
	end
	cameraBack = nil
	screenView = nil
end

-- ===== Écran =====

local function label(parent: Instance, name: string, text: string, font: Font, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Text = text
	l.FontFace = font
	l.TextColor3 = color
	l.TextScaled = true
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 18
	limit.MaxTextSize = 48
	limit.Parent = l
	return l
end

local function button(parent: Instance, name: string, text: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.BackgroundColor3 = C.Leather
	b.BorderSizePixel = 0
	b.Text = text
	b.FontFace = F.BodyBold
	b.TextColor3 = C.Stitch
	b.TextScaled = true
	b.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = b
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 18
	limit.MaxTextSize = 40
	limit.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.15, 0), UDim.new(0.15, 0)
	pad.Parent = b
	return b
end

-- Formes de la Carte, à partir des positions de la Config (les mêmes que le serveur).
local function shapes(): { MapSketchRules.Shape }
	local spots = NewStartLayout.Spots()
	local rentalId = if NewStartLayout.IsOn() then NewStart.Layout.rentalSpot else "Rental_A"
	local rental = NewStartLayout.Emplacement(rentalId)
	if spots.Counter == nil or spots.CounterMat == nil or rental == nil then
		return {}
	end
	local function at(spot: { x: number, z: number }): Vector2
		return Vector2.new(spot.x, spot.z)
	end
	return MapSketchRules.Fit(
		MapSketchRules.StartItems(at(spots.Counter), at(spots.CounterMat), at(rental), NewStartLayout.GuideSlope())
	)
end

local function refresh()
	local view = screen
	if view == nil then
		return
	end
	local offer = attr(ATTR_OFFER)
	local price = attr(ATTR_PRICE)
	local afford = attr(ATTR_AFFORD) == true
	local selling = typeof(offer) == "string"
	view.gui.Enabled = not scene
	view.title.Text = if selling then TEXT.Slope else TEXT.Soon
	view.price.Visible = selling
	view.price.Text = if typeof(price) == "number" then Format.MoneyExact(price) else ""
	-- Pas assez d'argent : le prix est grisé (encre des éléments verrouillés), rien d'autre.
	view.price.TextColor3 = if afford then C.ForestInk else C.LockedInk
	view.slopeButton.Visible = selling
	view.slopeButton.Selectable = selling and step == "Choose"
	view.confirm.Visible = selling and step == "Confirm"
	view.confirm.BackgroundColor3 = if afford then C.LevelFill else C.LockedInk
	view.map.SetState("GreenSlope", if not selling then "Built" elseif step == "Confirm" then "Chosen" else "Plan")
	if not scene then
		local wanted: GuiObject = if not selling
			then view.leave
			elseif step == "Confirm" then view.confirm
			else view.slopeButton
		if GuiService.SelectedObject ~= wanted then
			GuiService.SelectedObject = wanted
		end
	end
end

local function build(): Screen?
	local list = shapes()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil or #list == 0 then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "HandsOnPc"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.86, 0.86)
	panel.BackgroundColor3 = C.Paper
	panel.BorderSizePixel = 0
	panel.SelectionGroup = true
	panel.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	panel.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	panel.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	panel.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	panel.Parent = gui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.45
	ratio.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.04, 0)
	corner.Parent = panel
	local edge = Instance.new("UIStroke")
	edge.Color = C.Leather
	edge.Thickness = 4
	edge.Parent = panel

	-- La Carte : un carré à gauche.
	local canvas = Instance.new("Frame")
	canvas.Name = "Map"
	canvas.AnchorPoint = Vector2.new(0, 0.5)
	canvas.Position = UDim2.fromScale(0.03, 0.5)
	canvas.Size = UDim2.fromScale(0.62, 0.92)
	canvas.BackgroundTransparency = 1
	canvas.Parent = panel
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = canvas
	local map = MapSketch.Draw(canvas, list, 0)

	-- Seul élément sélectionnable de la Carte : la piste verte (bouton invisible sur son tracé).
	local slopeButton = Instance.new("TextButton")
	slopeButton.Name = "GreenSlope"
	slopeButton.Text = ""
	slopeButton.BackgroundTransparency = 1
	slopeButton.ZIndex = 6
	local low, size = map.Bounds("GreenSlope")
	if low and size then
		local grow = Vector2.new(0.05, 0.03)
		slopeButton.Position = UDim2.fromScale(low.X - grow.X, low.Y - grow.Y)
		slopeButton.Size = UDim2.fromScale(size.X + 2 * grow.X, size.Y + 2 * grow.Y)
	end
	slopeButton.Parent = canvas

	-- Colonne de droite : un nom, un prix, un bouton à la fois, et la sortie.
	local title = label(panel, "Title", TEXT.Slope, F.Hand, C.Ink)
	title.Position = UDim2.fromScale(0.68, 0.1)
	title.Size = UDim2.fromScale(0.29, 0.12)
	local price = label(panel, "Price", "", F.Numbers, C.ForestInk)
	price.Position = UDim2.fromScale(0.68, 0.24)
	price.Size = UDim2.fromScale(0.29, 0.12)
	local confirm = button(panel, "Confirm", TEXT.Confirm)
	confirm.Position = UDim2.fromScale(0.68, 0.46)
	confirm.Size = UDim2.fromScale(0.29, 0.14)
	confirm.BackgroundColor3 = C.LevelFill
	local leave = button(panel, "Leave", TEXT.Leave)
	leave.Position = UDim2.fromScale(0.72, 0.8)
	leave.Size = UDim2.fromScale(0.21, 0.11)

	gui.Parent = playerGui
	return {
		gui = gui,
		map = map,
		slopeButton = slopeButton,
		title = title,
		price = price,
		confirm = confirm,
		leave = leave,
	}
end

-- ===== Fermeture =====

local function setContext(on: boolean)
	local input = context
	if input and input.Enabled ~= on then
		input.Enabled = on
	end
end

local function close()
	if not open then
		return
	end
	open = false
	busy = false
	skip = true -- une mini-cinématique en cours s'arrête là
	step = "Choose"
	setContext(false)
	local view = screen
	screen = nil
	if view then
		view.map.Destroy()
		view.gui:Destroy()
	end
	if GuiService.SelectedObject ~= nil then
		GuiService.SelectedObject = nil
	end
	Feedback.Play("UiBack")
	giveCamera()
	setControls(true)
end

-- ===== Mini-cinématique de l'ouverture de la piste (pièces simples provisoires) =====

local function hold(seconds: number)
	local untilAt = os.clock() + seconds
	while not skip and os.clock() < untilAt do
		task.wait()
	end
end

local function prop(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local function playScene()
	local camera = Workspace.CurrentCamera
	local folder = ownFolder()
	local top = if folder then folder:GetAttribute("SlopeA") else nil
	local bottom = if folder then folder:GetAttribute("SlopeB") else nil
	if camera == nil or typeof(top) ~= "Vector3" or typeof(bottom) ~= "Vector3" then
		return
	end
	local flat = Vector3.new(top.X - bottom.X, 0, top.Z - bottom.Z)
	if flat.Magnitude < 1 or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local up = flat.Unit -- vers le haut de la piste
	local side = up:Cross(Vector3.yAxis)
	local stage = Instance.new("Folder")
	stage.Name = "HandsOnPcScene"
	stage.Parent = camera -- local à ce joueur, retiré à la fin quoi qu'il arrive
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { stage, player.Character :: Instance }
	local function ground(at: Vector3): Vector3
		local hit = Workspace:Raycast(at + Vector3.new(0, 150, 0), Vector3.new(0, -400, 0), params)
		return if hit then hit.Position else at
	end
	local ok, err = pcall(function()
		-- Vue : derrière le bas de la piste, un peu en hauteur, tournée vers la pente.
		local eye = ground(bottom - up * 34) + Vector3.new(0, 16, 0)
		tweenCamera(CAM_SCENE, CFrame.lookAt(eye, ground(bottom + up * 45) + Vector3.new(0, 6, 0)))

		-- Les sapins tombent : anticipation nulle, chute qui accélère (Quad In), un par un.
		local fall = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for i = 1, 6 do
			local way = if i % 2 == 0 then 1 else -1
			local base = ground(bottom + up * (16 + i * 9) + side * way * 3)
			local tree = Instance.new("Model")
			tree.Name = "Tree"
			local trunk = prop(
				tree,
				"Trunk",
				Vector3.new(1, 5, 1),
				Color3.fromHex("5A3D25"),
				CFrame.new(base + Vector3.new(0, 2.5, 0))
			)
			prop(tree, "Low", Vector3.new(5, 5, 5), Color3.fromHex("2E5E3A"), CFrame.new(base + Vector3.new(0, 6.5, 0)))
			prop(
				tree,
				"High",
				Vector3.new(3.2, 4, 3.2),
				Color3.fromHex("376E45"),
				CFrame.new(base + Vector3.new(0, 10.5, 0))
			)
			tree.PrimaryPart = trunk
			tree.Parent = stage
			task.delay(0.15 + i * 0.1, function()
				if tree.Parent == nil then
					return
				end
				-- Bascule autour du pied, vers le bord de la piste.
				local pivot = CFrame.new(base)
				local value = Instance.new("NumberValue")
				local start = tree:GetPivot()
				value.Changed:Connect(function(angle)
					if tree.Parent then
						tree:PivotTo(pivot * CFrame.fromAxisAngle(up, way * angle) * pivot:Inverse() * start)
					end
				end)
				local tween = TweenService:Create(value, fall, { Value = math.rad(88) })
				tween:Play()
				tween.Completed:Wait()
				value:Destroy()
				for _, piece in tree:GetChildren() do
					if piece:IsA("BasePart") then
						TweenService:Create(piece, TweenInfo.new(0.3), { Transparency = 1 }):Play()
					end
				end
			end)
		end
		hold(1.5)

		-- Le ruban, et des ciseaux qui le coupent tout seuls.
		local ribbonAt = ground(bottom + up * 8) + Vector3.new(0, 3, 0)
		local across = CFrame.lookAt(ribbonAt, ribbonAt + up)
		local red = Color3.fromHex("C8372D")
		local left = prop(stage, "RibbonL", Vector3.new(9, 0.8, 0.15), red, across * CFrame.new(-4.5, 0, 0))
		local right = prop(stage, "RibbonR", Vector3.new(9, 0.8, 0.15), red, across * CFrame.new(4.5, 0, 0))
		local steel = Color3.fromHex("C9CED3")
		local bladeA = prop(
			stage,
			"BladeA",
			Vector3.new(0.25, 3, 0.1),
			steel,
			across * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, math.rad(35))
		)
		local bladeB = prop(
			stage,
			"BladeB",
			Vector3.new(0.25, 3, 0.1),
			steel,
			across * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, math.rad(-35))
		)
		hold(0.35)
		local snip = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService
			:Create(bladeA, snip, { CFrame = across * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, math.rad(4)) })
			:Play()
		TweenService
			:Create(bladeB, snip, { CFrame = across * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, math.rad(-4)) })
			:Play()
		hold(0.16)
		Feedback.Play("StationOpen")
		local drop = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(
			left,
			drop,
			{ CFrame = across * CFrame.new(-9, -2.5, 0) * CFrame.Angles(0, 0, math.rad(70)), Transparency = 1 }
		):Play()
		TweenService:Create(
			right,
			drop,
			{ CFrame = across * CFrame.new(9, -2.5, 0) * CFrame.Angles(0, 0, math.rad(-70)), Transparency = 1 }
		):Play()
		TweenService:Create(bladeA, drop, { Transparency = 1 }):Play()
		TweenService:Create(bladeB, drop, { Transparency = 1 }):Play()
		hold(0.4)

		-- Les premiers skieurs descendent (silhouettes simples), en décalé.
		local glide = TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local colors = { "D9483B", "2F6FB5", "E8B840" }
		for i, hex in colors do
			local from = ground(bottom + up * (95 + i * 12) + side * (i - 2) * 4) + Vector3.new(0, 2.2, 0)
			local to = ground(bottom + up * (14 - i * 3) + side * (i - 2) * 5) + Vector3.new(0, 2.2, 0)
			local skier = prop(stage, "Skier", Vector3.new(1.6, 3.6, 1.2), Color3.fromHex(hex), CFrame.lookAt(from, to))
			local head = prop(
				skier,
				"Head",
				Vector3.new(1.3, 1.3, 1.3),
				Color3.fromHex("F2D3B1"),
				skier.CFrame * CFrame.new(0, 2.4, 0)
			)
			head.Shape = Enum.PartType.Ball
			local goal = CFrame.lookAt(to, to - up)
			task.delay((i - 1) * 0.18, function()
				if skier.Parent then
					TweenService:Create(skier, glide, { CFrame = goal }):Play()
					TweenService:Create(head, glide, { CFrame = goal * CFrame.new(0, 2.4, 0) }):Play()
				end
			end)
		end
		hold(1.75)
	end)
	stage:Destroy()
	if not ok then
		warn(`[HandsOnPc] mini-cinématique en erreur : {err}`)
	end
	-- Retour à l'écran du PC.
	if screenView and camera.CameraType == Enum.CameraType.Scriptable then
		tweenCamera(if skip then CAM_OUT else CAM_SCENE, screenView)
	end
end

-- Achat réussi (compteur du serveur) : son, vibration, puis la mini-cinématique si elle est permise.
local function onBought()
	local seq = attr(ATTR_BUY_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	if not fresh then
		return
	end
	busy = false
	step = "Choose"
	Feedback.Play("Purchase")
	if open and cameraTaken and not scene and not reduced() and not cinematicsOff() then
		scene = true
		skip = false
		refresh()
		task.spawn(function()
			playScene()
			scene = false
			skip = false
			if open then
				refresh()
			else
				giveCamera()
			end
		end)
	else
		refresh()
	end
end

-- ===== Appuis =====

local function pressed(): boolean
	local now = os.clock()
	if now - lastPressAt < PRESS_GAP then
		return false
	end
	lastPressAt = now
	return true
end

-- Choisir puis valider (Croix / Carré / E, ou les boutons).
local function act(target: string?)
	if not open or not pressed() then
		return
	end
	if scene then
		skip = true -- mini-cinématique : un appui la passe
		return
	end
	if busy then
		return
	end
	if typeof(attr(ATTR_OFFER)) ~= "string" then
		close() -- plus rien à vendre : l'appui sort
		return
	end
	if target == "Slope" and step ~= "Choose" then
		return
	end
	if attr(ATTR_AFFORD) ~= true then
		Feedback.Play("Refuse") -- prix grisé : refus, sans message
		return
	end
	local after = MapSketchRules.NextStep(step)
	if after ~= nil then
		step = after
		Feedback.Play("UiConfirm")
		refresh()
		return
	end
	-- Dernière étape : l'intention part au serveur (aucune donnée), qui décide.
	busy = true
	local seqBefore = lastSeq
	Net.FireServer(Network.Names.CounterServe, "Tickets")
	task.delay(BUY_WAIT, function()
		if busy and lastSeq == seqBefore then
			busy = false
			if open then
				Feedback.Play("Refuse")
				refresh()
			end
		end
	end)
end

-- Rond / Retour arrière : une étape en arrière, puis la sortie.
local function back()
	if not open or not pressed() then
		return
	end
	if scene then
		skip = true
		return
	end
	if busy then
		return
	end
	if step ~= "Choose" then
		step = "Choose"
		Feedback.Play("UiBack")
		refresh()
		return
	end
	close()
end

local BINDINGS: { [string]: { string } } = {
	Act = { "ButtonX", "E" },
	Back = { "ButtonB", "Backspace" },
}

local function buildContext()
	if contextTried then
		return
	end
	contextTried = true
	local ok, err = pcall(function()
		local made = Instance.new("InputContext")
		made.Name = CONTEXT_NAME
		made.Priority = CONTEXT_PRIORITY
		made.Sink = true
		made.Enabled = false
		for name, keys in BINDINGS do
			local action = Instance.new("InputAction")
			action.Name = `HandsOnPc{name}`
			action.Type = Enum.InputActionType.Bool
			for index, keyName in keys do
				local binding = Instance.new("InputBinding")
				binding.Name = `{name}_{index}`
				binding.KeyCode = (Enum.KeyCode :: any)[keyName] -- `any` : énumération indexée par son nom
				binding.Parent = action
			end
			action.Parent = made
			action.Pressed:Connect(function()
				if name == "Act" then
					act(nil)
				else
					back()
				end
			end)
		end
		made.Parent = ReplicatedStorage:FindFirstChild(InputActions.FolderName) or script
		context = made
	end)
	if not ok then
		warn(`[HandsOnPc] contexte d'entrées non créé : {err} (boutons à l'écran seulement)`)
	end
end

-- ===== API =====

function HandsOnPcController.IsOpen(): boolean
	return open
end

function HandsOnPcController.Open()
	if open or attr(ATTR_ON) ~= true or attr(ATTR_PC) ~= true then
		return
	end
	local view = build()
	if view == nil then
		return
	end
	open = true
	screen = view
	step = "Choose"
	busy = false
	lastPressAt = os.clock() -- l'appui qui ouvre ne choisit pas
	view.gui.Enabled = false
	view.slopeButton.Activated:Connect(function()
		act("Slope")
	end)
	view.confirm.Activated:Connect(function()
		act(nil)
	end)
	view.leave.Activated:Connect(function()
		if pressed() and not scene and not busy then
			close()
		end
	end)
	setControls(false)
	buildContext()
	setContext(true)
	Feedback.Play("UiConfirm")
	task.spawn(function()
		takeCamera()
		if open then
			refresh()
		end
	end)
end

function HandsOnPcController.Init() end

function HandsOnPcController.Start()
	player:GetAttributeChangedSignal(ATTR_BUY_SEQ):Connect(onBought)
	for _, name in { ATTR_OFFER, ATTR_PRICE, ATTR_AFFORD } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal(ATTR_PC):Connect(function()
		local lit = attr(ATTR_PC) == true
		if lit and lastLit == false then
			Feedback.Play("PadReady") -- « bzzt » provisoire de l'allumage
		end
		lastLit = if attr(ATTR_PC) == nil then nil else lit
		if not lit then
			close()
		end
	end)
	-- Boucle éteinte ou personnage réapparu : l'écran se ferme, la caméra et les contrôles sont rendus.
	player:GetAttributeChangedSignal(ATTR_ON):Connect(function()
		if attr(ATTR_ON) ~= true then
			close()
		end
	end)
	player.CharacterAdded:Connect(close)
end

return HandsOnPcController
