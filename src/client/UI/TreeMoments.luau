--!strict
-- TreeMoments : moments forts de l'arbre v2 (lot 1) : bannière « Palier ! » / « Signature ! » / « Game changer ! » au style Carnet, son propre à la branche, vue de 2 s sur l'endroit (passable, réglable), repère clignotant sur l'objet des petits achats, message « Game changer disponible ! ». Propriétaire : ui-ux.
-- Spécification : docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3, §2.3 bis, §7.1 ; docs/ui/ARBRE_V2_UI.md §3.
-- Règles :
-- - Affichage seulement : l'achat est déjà accepté par le serveur (ActionResult SkillUnlock). Les objets viennent de
--   Station/Skills (SkillVisualService ; attributs ClientContract.SkillObjectAttributes : SkillId, SkillModel…).
-- - Vue sur l'endroit : seulement pour un palier ◆ ou une signature (SkillSheetRules.MomentKind), jamais pendant une
--   cinématique. Durée selon le réglage « Cinématiques » (2 s, 1 s, aucune : SkillSheetRules.ViewSeconds). Ma station
--   reste ouverte (jeu déjà gelé par UiController, caméra Scriptable) : son écran est caché pendant la vue, la sélection
--   de la manette mise de côté puis rendue. Passable : Croix, Rond, Carré, Espace, Entrée, clic ou toucher.
-- - Mouvements réduits (Components.reducedMotion) : coupe franche au lieu du glissement de caméra, bannière sans pop.
-- - Objet pas encore posé (le serveur le pose au task.defer) : attente de 1,5 s au plus, sinon bannière seule.
-- - Repère clignotant : au-dessus de l'objet, tant que Ma station est ouverte puis 8 s (60 s au plus).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local SkillTreeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillTreeRules"))
local SkillVisuals = require(Shared:WaitForChild("Config"):WaitForChild("SkillVisuals"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SkillSheetRules = require(script.Parent:WaitForChild("SkillSheetRules"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local T = Strings.Refonte.Tree
local M = T.Moment
local SATTR = ClientContract.SkillObjectAttributes
local make = Components.make

local DISPLAY_ORDER = 15 -- au-dessus des fenêtres de la refonte (12) et du HUD (7)
local BANNER_W, BANNER_H = 560, 96
local BANNER_SECONDS = 2.6 -- bannière seule (sans vue)
local FLY_SECONDS = 0.6 -- glissement de la caméra vers l'endroit
local BACK_SECONDS = 0.45
local OBJECT_WAIT = 1.5
local MARKER_AFTER = 8 -- s après la fermeture de Ma station
local MARKER_MAX = 60

export type Deps = {
	input: any?,
	cinematic: any?, -- Controllers/CinematicController (IsPlaying)
	hideMenu: ((hidden: boolean) -> ())?, -- StationMenu.SetHidden
	menuOpen: (() -> boolean)?, -- StationMenu.IsOpen
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local player = Players.LocalPlayer

local TreeMoments = {}

local deps: Deps = {}
local screen: CarnetKit.Screen? = nil
local banner: Frame
local bannerTitle: TextLabel
local bannerName: TextLabel
local bannerIcon: Frame
local skipPill: TextButton
local skipKey: RefonteKit.KeyBadge
local catcher: TextButton
local viewing = false
local skipRequested = false
local bannerToken = 0
local settingsController: any? = nil

-- ===== Réglage « Cinématiques » (SettingsController, retrouvé comme dans UI/Refonte) =====

local function settings(): any?
	if settingsController ~= nil then
		return settingsController
	end
	local client = script.Parent.Parent
	local controllers = if client then client:FindFirstChild("Controllers") else nil
	local module = if controllers then controllers:FindFirstChild("SettingsController") else nil
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			settingsController = result
		end
	end
	return settingsController
end

local function viewSeconds(): number
	local controller = settings()
	local value: number? = nil
	if controller and Components.call(controller, "IsLoaded") == true then
		local current = Components.call(controller, "Get")
		if typeof(current) == "table" and typeof(current.cinematics) == "number" then
			value = current.cinematics
		end
	end
	return SkillSheetRules.ViewSeconds(value)
end

-- ===== Écran : bannière, pastille « Passer », capteur de clic =====

local function layout() end

local function build(playerGui: Instance)
	local created = CarnetKit.Screen(playerGui, "MET_TreeMoments", DISPLAY_ORDER, function(): number
		local fn = deps.getUiScalePreference
		return if fn then fn() else 1
	end, deps.uiScaleChanged, layout)
	created.gui.Enabled = true
	screen = created
	local root = created.root
	-- Capteur plein écran (souris, toucher) : actif seulement pendant la vue.
	catcher = make("TextButton", {
		Name = "SkipCatcher",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Selectable = false,
		Visible = false,
		ZIndex = 1,
	}, root) :: TextButton
	catcher.Activated:Connect(function()
		skipRequested = true
	end)
	-- Bannière : cuir surpiqué, face de papier, coins de laiton ; titre manuscrit doré, nom de la compétence à l'encre.
	banner = make("Frame", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 118),
		Size = UDim2.fromOffset(BANNER_W, BANNER_H),
		Visible = false,
		ZIndex = 5,
	}, root) :: Frame
	CarnetKit.Leather(banner)
	local face = make("Frame", {
		Name = "Face",
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 1, -10),
		ZIndex = 5,
	}, banner) :: Frame
	CarnetKit.Paper(face)
	CarnetKit.BrassCorners(banner)
	make("UIScale", { Name = "Pop", Scale = 1 }, banner)
	bannerIcon = Icons.Make(face, "Star", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(64, 64),
		ZIndex = 6,
	})
	bannerTitle = Components.label(face, {
		Name = "Title",
		Position = UDim2.fromOffset(88, 4),
		Size = UDim2.new(1, -100, 0, 44),
		FontFace = F.Hand,
		TextColor3 = K.GoldInk,
		TextWrapped = false,
		ZIndex = 6,
	}, 36)
	bannerName = Components.label(face, {
		Name = "Name",
		Position = UDim2.fromOffset(88, 46),
		Size = UDim2.new(1, -100, 0, 34),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		ZIndex = 6,
	}, 24)
	-- « [Croix] Passer » en bas au centre pendant la vue (bouton en tactile).
	skipPill = make("TextButton", {
		Name = "Skip",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -48),
		Size = UDim2.fromOffset(180, 52),
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		Visible = false,
		ZIndex = 5,
	}, root) :: TextButton
	CarnetKit.Paper(skipPill, 8)
	Components.stroke(skipPill, K.Leather, 2, "Edge")
	skipKey = RefonteKit.KeyBadge(skipPill, Enum.KeyCode.ButtonA, "␣", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = K.LeatherDark,
		ZIndex = 6,
	})
	Components.label(skipPill, {
		Name = "Text",
		Position = UDim2.fromOffset(52, 6),
		Size = UDim2.new(1, -60, 1, -12),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = M.Skip,
		ZIndex = 6,
	}, 24)
	skipPill.Activated:Connect(function()
		skipRequested = true
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if not viewing then
			return
		end
		local key = input.KeyCode
		if
			key == Enum.KeyCode.ButtonA
			or key == Enum.KeyCode.ButtonB
			or key == Enum.KeyCode.ButtonX
			or key == Enum.KeyCode.Space
			or key == Enum.KeyCode.Return
		then
			skipRequested = true
		end
	end)
end

local function showBanner(kind: string, id: string, seconds: number)
	bannerToken += 1
	local token = bannerToken
	local node = SkillTreeRules.GetNode(id)
	local branch = if node then node.branch else ""
	local name = Strings.SkillText(id)
	local branchName = (T.Branches :: any)[branch] or branch
	bannerTitle.Text = (M :: any)[kind] or M.Milestone
	bannerName.Text = `{name} · {branchName}`
	Icons.Set(bannerIcon, if kind == "Milestone" then branch else "Star")
	banner.Visible = true
	local pop = banner:FindFirstChild("Pop") :: UIScale?
	if pop and not Components.reducedMotion() then
		pop.Scale = 0.85
		Components.tween(pop, 0.18, { Scale = 1 })
	end
	task.delay(seconds, function()
		if bannerToken == token then
			banner.Visible = false
		end
	end)
end

-- ===== Objets de la compétence (Station/Skills) =====

local function skillObjects(id: string): { Model }
	local found: { Model } = {}
	local station = StationView.Folder()
	local folder = if station then station:FindFirstChild(SkillVisuals.Folder) else nil
	if folder == nil then
		return found
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute(SATTR.Skill) == id then
			table.insert(found, child)
		end
	end
	return found
end

-- Objet le plus proche du personnage (remontées : un par gare ; lampadaires : tout le long des pistes).
local function nearestObject(id: string): Model?
	local list = skillObjects(id)
	if #list == 0 then
		return nil
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if root == nil then
		return list[1]
	end
	local best, bestDistance = list[1], math.huge
	for _, model in list do
		local distance = (model:GetPivot().Position - root.Position).Magnitude
		if distance < bestDistance then
			best, bestDistance = model, distance
		end
	end
	return best
end

local function waitObject(id: string): Model?
	local deadline = os.clock() + OBJECT_WAIT
	repeat
		local model = nearestObject(id)
		if model then
			return model
		end
		task.wait(0.15)
	until os.clock() >= deadline
	return nil
end

-- ===== Repère clignotant (petits achats, et après la vue) =====

local function firstPart(model: Model): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	return model:FindFirstChildWhichIsA("BasePart", true)
end

local function marker(model: Model)
	local part = firstPart(model)
	if part == nil then
		return
	end
	local cf, size = model:GetBoundingBox()
	local top = cf.Position + Vector3.new(0, size.Y / 2 + 3, 0)
	local gui = make("BillboardGui", {
		Name = "MET_SkillMarker",
		Adornee = part,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 600,
		Size = UDim2.fromOffset(96, 96),
		StudsOffsetWorldSpace = top - part.Position,
		ResetOnSpawn = false,
	}) :: BillboardGui
	local ring = make("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(60, 60),
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
	}, gui) :: Frame
	Components.corner(ring, 0.5)
	local edge = Components.stroke(ring, K.Brass, 4, "Brass")
	Icons.Make(ring, "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
	})
	local arrow = make("TextLabel", {
		Name = "Arrow",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.fromOffset(40, 24),
		BackgroundTransparency = 1,
		FontFace = F.BodyBold,
		Text = "▼",
		TextColor3 = K.Brass,
		TextScaled = true,
	}, gui) :: TextLabel
	gui.Parent = player:FindFirstChildOfClass("PlayerGui")
	task.spawn(function()
		local started = os.clock()
		local deadline = started + MARKER_AFTER
		local lit = true
		while gui.Parent and os.clock() < deadline and os.clock() - started < MARKER_MAX do
			local open = deps.menuOpen
			if open and open() then
				deadline = os.clock() + MARKER_AFTER
			end
			lit = not lit
			local faded = if lit or Components.reducedMotion() then 0 else 0.65
			ring.BackgroundTransparency = faded
			edge.Transparency = faded
			arrow.TextTransparency = faded
			task.wait(0.4)
		end
		gui:Destroy()
	end)
end

-- ===== Vue sur l'endroit =====

local function viewTarget(model: Model, camera: Camera): CFrame
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local distance = math.clamp(size.Magnitude * 1.6, 18, 70)
	local away = camera.CFrame.Position - center
	local flat = Vector3.new(away.X, 0, away.Z)
	local direction = if flat.Magnitude > 1 then flat.Unit else -cf.LookVector
	local eye = center + direction * distance + Vector3.new(0, distance * 0.45, 0)
	return CFrame.lookAt(eye, center)
end

local function waitOrSkip(seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline and not skipRequested do
		task.wait()
	end
end

local function flyCamera(camera: Camera, goal: CFrame, seconds: number)
	if Components.reducedMotion() or seconds <= 0 then
		camera.CFrame = goal
		return
	end
	local tween = TweenService:Create(camera, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { CFrame = goal })
	tween:Play()
	local deadline = os.clock() + seconds
	while os.clock() < deadline and not skipRequested do
		task.wait()
	end
	tween:Cancel()
	camera.CFrame = goal
end

local function playView(model: Model, seconds: number)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	viewing = true
	skipRequested = false
	local savedType = camera.CameraType
	local savedFrame = camera.CFrame
	local savedSelection = GuiService.SelectedObject
	GuiService.SelectedObject = nil -- la Croix ne doit rien acheter pendant la vue
	if deps.hideMenu then
		deps.hideMenu(true)
	end
	skipKey.set(RefonteKit.Device(deps.input))
	skipPill.Visible = true
	catcher.Visible = true
	camera.CameraType = Enum.CameraType.Scriptable
	local ok, err = pcall(function()
		flyCamera(camera, viewTarget(model, camera), FLY_SECONDS)
		waitOrSkip(seconds)
		skipRequested = false
		flyCamera(camera, savedFrame, BACK_SECONDS)
	end)
	if not ok then
		warn(`[TreeMoments] vue : {err}`)
	end
	camera.CFrame = savedFrame
	local open = deps.menuOpen
	local stillOpen = open == nil or open()
	-- Rond pendant la vue ferme aussi Ma station : le gel est levé (caméra rendue par BuildController) ; ne jamais
	-- laisser la caméra en Scriptable hors fenêtre.
	if stillOpen then
		camera.CameraType = savedType
	elseif savedType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	else
		camera.CameraType = savedType
	end
	skipPill.Visible = false
	catcher.Visible = false
	if deps.hideMenu then
		deps.hideMenu(false)
	end
	if
		savedSelection
		and savedSelection.Parent
		and (open == nil or open())
		and RefonteKit.Device(deps.input) == "Gamepad"
	then
		GuiService.SelectedObject = savedSelection
	end
	viewing = false
	skipRequested = false
end

-- ===== API =====

function TreeMoments.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

function TreeMoments.IsViewing(): boolean
	return viewing
end

-- Achat accepté par le serveur : son et bannière de branche (moment fort), vue sur l'endroit, repère clignotant.
function TreeMoments.OnUnlocked(id: string)
	if screen == nil then
		return
	end
	local node = SkillTreeRules.GetNode(id)
	if node == nil then
		return
	end
	local kind = SkillSheetRules.MomentKind(id)
	task.spawn(function()
		if kind ~= nil then
			local event, pitch = SkillSheetRules.BranchSound(node.branch)
			Feedback.Play(event :: any, { pitch = pitch, strength = 1 })
			local seconds = viewSeconds()
			local cinematic = Components.call(deps.cinematic, "IsPlaying") == true
			local model = if seconds > 0 and not cinematic and not viewing then waitObject(id) else nil
			if model then
				showBanner(kind, id, FLY_SECONDS + seconds + BACK_SECONDS)
				playView(model, seconds)
				marker(model)
			else
				showBanner(kind, id, BANNER_SECONDS)
				local placed = waitObject(id)
				if placed then
					marker(placed)
				end
			end
		else
			local model = waitObject(id)
			if model then
				marker(model)
			end
		end
	end)
end

-- « Game changer disponible ! » (passage de niveau, ou maillon 14 acheté au bon niveau).
function TreeMoments.GameChangersReady(branches: { string })
	for _, branch in branches do
		local id = SkillSheetRules.Summit(branch)
		local name = Strings.SkillText(id)
		Feedback.Play("Star")
		Notices.Toast(Strings.Fill(M.GameChangerReadyDetail, { name = name }), {
			key = `GameChanger:{branch}`,
			priority = Notices.Priority.Star,
			kind = "Success",
			title = M.GameChangerReady,
			icon = "Star",
			maxWait = 30,
		})
	end
end

return TreeMoments
