--!strict
-- UpgradeArrows : flèche verte au-dessus des objets améliorables (nouveau début, lot 3 ; DEC-141 point 4 ; planche 225) : Normale (une pastille payable), Qui pulse (amélioration conseillée par le serveur, contour lumineux de l'objet), Grise (conseillée mais trop chère) ; pastille rouge « 1 » à « 9+ » ; toucher ou cliquer la flèche ouvre la fiche sur la ligne conseillée. Propriétaire : ui-ux.
-- Spécification : docs/ui/NOUVEAU_DEBUT_FLECHE.md. Règles pures : UI/UpgradeHintRules. Contrats : Types/NewStart
-- (UpgradeHintState, NotificationBadge), attributs Hint* du modèle (PadService.ArchHint, CounterService : l'arche).
--
-- Règles :
-- - Drapeau Features.NewStart éteint (Utilities/NewStartLayout.IsOn) : rien n'est créé (tout ce qui existe est retiré).
-- - DEC-179 (test du 14/12 matin ; modification du Lead à la demande du Studio Director, à relire : ui-ux) : flèches,
--   pastilles rouges et contour RETIRÉS (UpgradeArrows.Enabled = false : rien n'est créé, comme drapeau éteint). Les
--   hologrammes des futurs emplacements (UI/SpotPads) et l'invite « [Carré] Améliorer » ne sont pas touchés.
-- - Affichage et intention seulement : la flèche dit ce que le serveur suggère (Hint*) ou ce que la fiche affiche déjà
--   (pastilles payables, UpgradePanel.AffordableCount) ; l'achat passe par la fiche (StepBuy), le serveur décide.
-- - Une seule consigne au Réveil : seules les flèches suggérées par le serveur (l'arche de Welcome2 à Welcome10).
--   Après le Réveil : flèche verte fixe sur les 3 objets les plus proches qui ont au moins une pastille payable (sans
--   contour ; peu à l'écran, DEC-141 point 2).
-- - Une seule flèche « qui pulse » à la fois (la plus proche si le serveur en suggérait plusieurs) ; contour Highlight
--   de son objet. « Réduire les mouvements » (Motion.IsCalm) : ni pulsation ni respiration, contour et halo fixes.
-- - Cachées quand l'interface est bloquée (fenêtre, cinématique, construction, conduite : deps.isBlocked) et quand
--   l'invite flottante « [Carré] Améliorer » (UI/WorldPrompt) les couvrirait.
-- - Une seule invite à la fois (test PS5 des 2 joueurs, 2026-12-11) : une plaque à acheter proche, au moins aussi proche
--   que l'objet, passe d'abord (deps.buyDistance = PadGuide.NearestBuyDistance, UpgradeHintRules.YieldToBuy,
--   Config/GuideUi.BuyFirstStuds) : la flèche de cet objet se tait (et son contour s'il pulse).
-- - Manette : la flèche n'est pas sélectionnable (monde 3D) ; Carré devant l'objet ouvre la fiche (invite Améliorer).
--   Souris et tactile : toucher la flèche ouvre la fiche (UpgradePanel.OpenModel).
-- - Contour lumineux (nouveau début, point 3 du 2026-12-11 ; docs/ui/NOUVEAU_DEBUT_INTERFACE.md §3) : cliquer ou
--   toucher l'objet entouré ouvre aussi la fiche (rayon depuis la caméra, objet du contour seulement, jamais quand
--   l'interface est bloquée ni quand Roblox a déjà pris l'entrée : bouton, chat).
-- - Boucle à 2 Hz, aucune boucle par image ; une BillboardGui par objet, réutilisée.
--
-- API :
--   UpgradeArrows.Init(deps)
--   UpgradeArrows.StateOf(model): UpgradeHintState?   -- état affiché (diagnostic, tests en Play)
--   UpgradeArrows.HintShown(): boolean                 -- une flèche suggérée par le serveur (HintPad : l'arche) est
--                                                         à l'écran (réplique N8 de Marcel, UI/Refonte)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideUi = require(Shared:WaitForChild("Config"):WaitForChild("GuideUi"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CloseLabelRules = require(script.Parent:WaitForChild("CloseLabelRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UpgradeHintRules = require(script.Parent:WaitForChild("UpgradeHintRules"))
local UpgradePanel = require(script.Parent:WaitForChild("UpgradePanel"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local A = Strings.NewStartUi.Arrow
local make = Components.make

local TICK = 0.5 -- s (la fiche relit déjà la station à 4 Hz)
local SIZE = Vector2.new(64, 80) -- pixels de référence 720 (Components.worldScale)
local SHRINK = 0.85 -- même ordre que les panneaux des plaques (UI/PadGuide CARD_SHRINK = 0,75), un peu plus visible
local ABOVE = 3 -- studs au-dessus du haut de l'objet
local WIDE = 120 -- studs : au-delà (téléski), la flèche se pose au-dessus du pivot
local PIVOT_ABOVE = 16 -- studs au-dessus du pivot d'un très grand objet
local MAX_NORMAL = 3 -- flèches normales (sans suggestion du serveur) montrées en même temps, les plus proches
local MAX_DISTANCE = 320 -- studs (~90 m) : au-delà, la flèche n'est plus dessinée
local MOVED = 1 -- studs : l'objet a bougé (déplacement gratuit), le haut est recalculé
local PULSE_SCALE = 1.12
local PULSE_SECONDS = 0.7 -- demi-période (InOut Sine)
local OUTLINE_LOW, OUTLINE_HIGH, OUTLINE_CALM = 0.1, 0.55, 0.2
local CLICK_RANGE = 400 -- studs : portée du rayon du clic sur l'objet entouré
local CLICK_SLOP = 12 -- px : au-delà, le doigt ou la souris a tourné la caméra, ce n'est pas un clic
local HALO_LOW, HALO_HIGH = 0.55, 0.8
local FOLDER = "MET_UpgradeArrowsClient"
local GREEN = Color3.fromHex("5BC96A") -- flèche (planche 225), contour de l'objet : vert Sapin des plaques
local GREEN_LIGHT = Color3.fromHex("8FE39B")
local OUTLINE = Color3.fromHex("6EE09A")
local GREY = Color3.fromHex("A39E95")
local GREY_DARK = Color3.fromHex("5E5A54")
local BADGE_RED = Color3.fromHex("D2402F")
local BADGE_TEXT = Color3.fromHex("FFFFFF")

export type Deps = {
	isBlocked: () -> boolean,
	getUiScalePreference: (() -> number)?,
	-- Distance (studs, à plat) de la plaque à acheter la plus proche, nil : aucune (UI/PadGuide.NearestBuyDistance).
	buyDistance: (() -> number?)?,
}

type Piece = { frame: Frame, color: "Fill" | "Edge" }

-- État voulu d'une flèche à ce tick : état, pastilles payables, distance au joueur (studs, plan).
type Want = { state: string, count: number, distance: number }

type View = {
	model: Model,
	anchor: Part,
	gui: BillboardGui,
	panel: Frame,
	art: Frame,
	artScale: UIScale,
	halo: Frame,
	badge: Frame,
	badgeText: TextLabel,
	button: TextButton,
	pieces: { Piece },
	pivot: Vector3,
	state: string,
	calm: boolean,
	pulse: Tween?,
	haloTween: Tween?,
}

local player = Players.LocalPlayer

local UpgradeArrows = {}

UpgradeArrows.Enabled = false -- DEC-179 : flèches d'amélioration retirées (voir l'en-tête)

local deps: Deps
local started = false
local worldFolder: Folder? = nil
local guiFolder: Folder? = nil
local views: { [Model]: View } = {}
local highlight: Highlight? = nil
local outlineTween: Tween? = nil
local highlightModel: Model? = nil
local highlightCalm: boolean? = nil
local scale = 1
local firstPass = true

-- ===== Monde =====

local function folders(): (Folder, Folder)
	if worldFolder == nil or worldFolder.Parent == nil then
		worldFolder = make("Folder", { Name = FOLDER }, Workspace)
	end
	if guiFolder == nil or guiFolder.Parent == nil then
		local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
		guiFolder = make("Folder", { Name = FOLDER }, playerGui)
	end
	return worldFolder :: Folder, guiFolder :: Folder
end

-- Haut de l'objet (boîte englobante), au centre : la flèche flotte au-dessus du toit.
local function topOf(model: Model): Vector3
	local ok, cf, size = pcall(function(): (CFrame, Vector3)
		return model:GetBoundingBox()
	end)
	-- Très grand objet (téléski : gares, pylônes et câble dans le même modèle) : au-dessus de son pivot (gare aval).
	if ok and typeof(cf) == "CFrame" and typeof(size) == "Vector3" and math.max(size.X, size.Z) <= WIDE then
		return cf.Position + Vector3.new(0, size.Y / 2 + ABOVE, 0)
	end
	return model:GetPivot().Position + Vector3.new(0, PIVOT_ABOVE, 0)
end

-- Flèche « qui monte » (planche 225) dessinée en cadres : 3 barres de croissance, tige et pointe en chevron, tournées
-- de 30° ; chaque pièce est posée deux fois (bord doré un peu plus gros, puis remplissage) pour un contour net.
local function drawArrow(art: Frame): { Piece }
	local pieces: { Piece } = {}
	local function piece(color: "Fill" | "Edge", parent: Instance, props: { [string]: any })
		local frame = make("Frame", props, parent) :: Frame
		frame.BorderSizePixel = 0
		Components.corner(frame, 0.35)
		table.insert(pieces, { frame = frame, color = color })
	end
	local order: { "Fill" | "Edge" } = { "Edge", "Fill" }
	for _, color in order do
		local grow = if color == "Edge" then 4 else 0
		-- Barres de croissance (bas à gauche).
		for index, height in { 10, 16, 22 } do
			piece(color, art, {
				Name = `Bar{index}{color}`,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromOffset(8 + (index - 1) * 10, 58 + grow / 2),
				Size = UDim2.fromOffset(7 + grow, height + grow),
				ZIndex = if color == "Edge" then 1 else 2,
			})
		end
		-- Tige et pointe, dans un cadre tourné (la flèche monte vers la droite).
		local arrow = make("Frame", {
			Name = `Arrow{color}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(40, 28),
			Size = UDim2.fromOffset(28, 50),
			Rotation = 30,
			ZIndex = if color == "Edge" then 3 else 4,
		}, art)
		piece(color, arrow, {
			Name = "Shaft",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12 - grow / 2),
			Size = UDim2.fromOffset(10 + grow, 38 + grow),
			ZIndex = if color == "Edge" then 3 else 4,
		})
		for side, rotation in { 45, -45 } do -- pointe « ^ » : gauche penchée à droite, droite penchée à gauche
			piece(color, arrow, {
				Name = `Head{side}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, if side == 1 then -7 else 7, 0, 10),
				Size = UDim2.fromOffset(10 + grow, 24 + grow),
				Rotation = rotation,
				ZIndex = if color == "Edge" then 3 else 4,
			})
		end
	end
	return pieces
end

local function stopTweens(view: View)
	if view.pulse then
		view.pulse:Cancel()
		view.pulse = nil
	end
	if view.haloTween then
		view.haloTween:Cancel()
		view.haloTween = nil
	end
	view.artScale.Scale = 1
end

local function createView(model: Model): View
	local world, guis = folders()
	local top = topOf(model)
	local anchor = make("Part", {
		Name = "Arrow_" .. model.Name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = CFrame.new(top),
	}, world) :: Part
	local gui = make("BillboardGui", {
		Name = "Arrow_" .. model.Name,
		Adornee = anchor,
		Size = UDim2.fromOffset(SIZE.X, SIZE.Y),
		LightInfluence = 0,
		ZIndexBehavior = Enum.ZIndexBehavior.Global, -- ZIndex des pièces sur toute la flèche
		AlwaysOnTop = false,
		MaxDistance = MAX_DISTANCE,
		ResetOnSpawn = false,
		Active = true,
		Enabled = false,
	}, guis) :: BillboardGui
	local panel = make("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(SIZE.X, SIZE.Y),
	}, gui) :: Frame
	local halo = make("Frame", {
		Name = "Halo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SIZE.X / 2, 34),
		Size = UDim2.fromOffset(72, 72),
		BackgroundColor3 = GREEN_LIGHT,
		BackgroundTransparency = HALO_LOW,
		Visible = false,
		ZIndex = 0,
	}, panel) :: Frame
	Components.corner(halo, 0.5)
	local art = make("Frame", {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SIZE.X / 2, 34),
		Size = UDim2.fromOffset(64, 64),
		BackgroundTransparency = 1,
	}, panel) :: Frame
	local artScale = make("UIScale", { Scale = 1 }, art) :: UIScale
	local pieces = drawArrow(art)
	-- Pastille rouge en haut à droite (planche 225 : rouge, chiffre blanc ; « 9+ » au plus).
	local badge = make("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(SIZE.X - 8, 8),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = BADGE_RED,
		Visible = false,
		ZIndex = 6,
	}, panel) :: Frame
	Components.corner(badge, 0.5)
	Components.stroke(badge, BADGE_TEXT, 2)
	local badgeText = make("TextLabel", {
		Name = "Count",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = F.BodyBold,
		TextColor3 = BADGE_TEXT,
		TextScaled = true,
		Text = "",
		ZIndex = 7,
	}, badge) :: TextLabel
	make("UIPadding", {
		PaddingLeft = UDim.new(0.12, 0),
		PaddingRight = UDim.new(0.12, 0),
		PaddingTop = UDim.new(0.14, 0),
		PaddingBottom = UDim.new(0.14, 0),
	}, badgeText)
	-- Toucher / cliquer la flèche : ouvre la fiche (la manette passe par Carré devant l'objet).
	local button = make("TextButton", {
		Name = "Open",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		ZIndex = 8,
	}, panel) :: TextButton
	-- Lecteur d'écran / survol : le nom de l'action (jamais la couleur seule).
	pcall(function()
		(button :: any).AccessibleName = A.Open
	end)
	button.Activated:Connect(function()
		if UpgradePanel.OpenModel(model) then
			Feedback.Play("UiConfirm")
		end
	end)
	return {
		model = model,
		anchor = anchor,
		gui = gui,
		panel = panel,
		art = art,
		artScale = artScale,
		halo = halo,
		badge = badge,
		badgeText = badgeText,
		button = button,
		pieces = pieces,
		pivot = model:GetPivot().Position,
		state = "",
		calm = false,
	}
end

local function destroyView(view: View)
	stopTweens(view)
	view.gui:Destroy()
	view.anchor:Destroy()
end

local function paint(view: View, state: string, calm: boolean)
	if view.state == state and view.calm == calm then
		return
	end
	view.state, view.calm = state, calm
	local look = UpgradeHintRules.ArrowLook(state :: UpgradeHintRules.HintState, calm)
	for _, entry in view.pieces do
		entry.frame.BackgroundColor3 = if entry.color == "Edge"
			then (if look.green then K.Gold else GREY_DARK)
			else (if look.green then GREEN else GREY)
	end
	stopTweens(view)
	pcall(function()
		(view.button :: any).AccessibleName = if state == "Pulse"
			then A.Advised
			elseif state == "Grey" then A.TooExpensive
			else A.Open
	end)
	view.halo.Visible = look.halo
	view.halo.BackgroundTransparency = HALO_LOW
	if look.pulse then
		local info = TweenInfo.new(PULSE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local pulse = TweenService:Create(view.artScale, info, { Scale = PULSE_SCALE })
		pulse:Play()
		view.pulse = pulse
		local halo = TweenService:Create(view.halo, info, { BackgroundTransparency = HALO_HIGH })
		halo:Play()
		view.haloTween = halo
	end
end

-- Contour de l'objet conseillé (un seul Highlight dans le monde : la limite de Roblox est de 31).
local function setOutline(model: Model?, calm: boolean)
	if model == highlightModel and calm == highlightCalm then
		return
	end
	highlightModel, highlightCalm = model, calm
	if outlineTween then
		outlineTween:Cancel()
		outlineTween = nil
	end
	if model == nil then
		if highlight then
			highlight.Enabled = false
			highlight.Adornee = nil
		end
		return
	end
	local world = folders()
	if highlight == nil or highlight.Parent == nil then
		highlight = make("Highlight", {
			Name = "UpgradeOutline",
			FillTransparency = 1,
			OutlineColor = OUTLINE,
			DepthMode = Enum.HighlightDepthMode.Occluded,
		}, world)
	end
	local current = highlight :: Highlight
	current.Adornee = model
	current.Enabled = true
	current.OutlineTransparency = if calm then OUTLINE_CALM else OUTLINE_LOW
	if not calm then
		local info = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		outlineTween = TweenService:Create(current, info, { OutlineTransparency = OUTLINE_HIGH });
		(outlineTween :: Tween):Play()
	end
end

local function clearAll()
	for model, view in views do
		destroyView(view)
		views[model] = nil
	end
	setOutline(nil, false)
end

-- L'invite flottante « [Carré] Améliorer » couvre la flèche : elle redit le verbe et le prix, la flèche s'efface.
local function coveredByPrompt(view: View): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return false
	end
	local point, onScreen = camera:WorldToScreenPoint(view.anchor.Position)
	if not onScreen or point.Z <= 0 then
		return false
	end
	local half = Vector2.new(view.gui.Size.X.Offset, view.gui.Size.Y.Offset) / 2
	local center = Vector2.new(point.X, point.Y)
	return WorldPrompt.Covers(center - half, center + half, 4)
end

local function step()
	if not UpgradeArrows.Enabled or not NewStartLayout.IsOn() then
		if next(views) ~= nil or highlightModel ~= nil then
			clearAll()
		end
		firstPass = true
		return
	end
	local blocked = deps.isBlocked()
	local awakening = RefonteView.Phase() == "Awakening"
	local buyDistance: number? = nil
	if deps.buyDistance then
		local ok, value = pcall(deps.buyDistance)
		buyDistance = if ok and typeof(value) == "number" then value else nil
	end
	local calm = Motion.IsCalm()
	local feet = RefonteView.CharacterPosition()
	local newScale = Components.worldScale(deps.getUiScalePreference) * SHRINK
	local rescale = math.abs(newScale - scale) >= 0.01
	scale = newScale

	-- États voulus (même liste que la fiche : objets du joueur).
	local wanted: { [Model]: Want } = {}
	local pulseModel: Model? = nil
	local pulseDistance = math.huge
	for _, target in UpgradePanel.Targets() do
		local model = target.model
		if not model:IsA("Model") then
			continue
		end
		local hint = UpgradeHintRules.Read(function(name: string): any
			return model:GetAttribute(name)
		end)
		local count = if hint == nil and awakening then 0 else UpgradePanel.AffordableCount(target)
		local state = UpgradeHintRules.ArrowState(hint, count, awakening)
		local distance = if feet then RefonteView.Flat(feet, target.position) else 0
		-- Test PS5 du 2026-12-12 midi (« trop de choses à l'écran ») : casiers et autres genres « de près » : flèche
		-- seulement à CloseLabelRules.Studs du joueur (à plat).
		if state and not CloseLabelRules.Shown(target.kind, if feet then distance else nil) then
			state = nil
		end
		if state then
			wanted[model :: Model] = { state = state, count = count, distance = distance }
			if state == "Pulse" and distance < pulseDistance then
				pulseModel, pulseDistance = model :: Model, distance
			end
		end
	end
	-- Une seule flèche qui pulse : les autres suggestions passent en Normale. Peu à l'écran (DEC-141 point 2) : les
	-- MAX_NORMAL flèches normales les plus proches seulement (les flèches suggérées par le serveur restent toujours).
	local normals: { Model } = {}
	for model, want in wanted do
		if want.state == "Pulse" and model ~= pulseModel then
			want.state = "Normal"
		end
		if want.state == "Normal" and model:GetAttribute("HintPad") == nil then
			table.insert(normals, model)
		end
	end
	table.sort(normals, function(a: Model, b: Model): boolean
		return wanted[a].distance < wanted[b].distance
	end)
	for index = MAX_NORMAL + 1, #normals do
		wanted[normals[index]] = nil
	end

	local pulseHidden = false
	for model, view in views do
		if wanted[model] == nil or model.Parent == nil then
			destroyView(view)
			views[model] = nil
		end
	end
	for model, want in wanted do
		local view = views[model]
		if view == nil then
			view = createView(model)
			views[model] = view
			Components.scaleBillboard(view.gui, view.panel, SIZE, scale)
			if want.state == "Pulse" and not firstPass then
				Feedback.Play("PadAppear", { worldPosition = view.anchor.Position })
			end
		elseif rescale then
			Components.scaleBillboard(view.gui, view.panel, SIZE, scale)
		end
		local current = view :: View
		local pivot = model:GetPivot().Position
		if (pivot - current.pivot).Magnitude > MOVED then
			current.pivot = pivot
			current.anchor.CFrame = CFrame.new(topOf(model))
		end
		paint(current, want.state, calm)
		local text = UpgradeHintRules.BadgeText(want.count)
		current.badge.Visible = text ~= ""
		current.badgeText.Text = text
		local yield = UpgradeHintRules.YieldToBuy(buyDistance, want.distance, GuideUi.BuyFirstStuds)
		current.gui.Enabled = not blocked and not yield and not coveredByPrompt(current)
		if yield and model == pulseModel then
			pulseHidden = true
		end
	end
	setOutline(if blocked or pulseHidden then nil else pulseModel, calm)
	firstPass = false
end

-- Clic ou toucher sur l'objet entouré (contour lumineux) : ouvre la fiche, comme la flèche.
local pressedAt: { [InputObject]: Vector3 } = {}

local function isPointer(input: InputObject): boolean
	local kind = input.UserInputType
	return kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
end

local function onPress(input: InputObject, processed: boolean)
	if not processed and isPointer(input) then
		pressedAt[input] = input.Position
	end
end

-- Le rayon (origine, direction de longueur la portée) traverse-t-il la boîte englobante du modèle ? Pièces en
-- CanQuery = false (décor allégé, checklist de performance) : invisibles aux rayons, mais le clic sur l'objet compte.
local function rayHitsBox(model: Model, origin: Vector3, direction: Vector3): boolean
	local ok, frame, size = pcall(model.GetBoundingBox, model)
	if not ok then
		return false
	end
	local cf, half = frame :: CFrame, (size :: Vector3) / 2
	local o = cf:PointToObjectSpace(origin)
	local d = cf:VectorToObjectSpace(direction)
	local enter, leave = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local start, step, limit = (o :: any)[axis], (d :: any)[axis], (half :: any)[axis]
		if math.abs(step) < 1e-9 then
			if math.abs(start) > limit then
				return false
			end
		else
			local t1, t2 = (-limit - start) / step, (limit - start) / step
			enter = math.max(enter, math.min(t1, t2))
			leave = math.min(leave, math.max(t1, t2))
			if enter > leave then
				return false
			end
		end
	end
	return true
end

local function onPointer(input: InputObject, processed: boolean)
	local from = pressedAt[input]
	pressedAt[input] = nil
	if processed or not isPointer(input) or from == nil or (input.Position - from).Magnitude > CLICK_SLOP then
		return
	end
	local model = highlightModel
	local camera = Workspace.CurrentCamera
	if model == nil or model.Parent == nil or camera == nil or not NewStartLayout.IsOn() or deps.isBlocked() then
		return
	end
	local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
	local direction = ray.Direction * CLICK_RANGE
	-- QA m-7 (2026-12-12) : rayon limité à l'objet entouré (une pièce invisible devant ne l'arrête plus), puis, si ses
	-- pièces ne répondent pas aux rayons (CanQuery = false), sa boîte englobante.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local hit = Workspace:Raycast(ray.Origin, direction, params)
	local touched = hit ~= nil or rayHitsBox(model, ray.Origin, direction)
	if touched and UpgradePanel.OpenModel(model) then
		Feedback.Play("UiConfirm")
	end
end

-- ===== API =====

function UpgradeArrows.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	UserInputService.InputBegan:Connect(onPress)
	UserInputService.InputEnded:Connect(onPointer)
	task.spawn(function()
		local lastWarn = -math.huge
		while started do
			local ok, err = pcall(step)
			if not ok and os.clock() - lastWarn >= 10 then
				lastWarn = os.clock()
				warn(`[UpgradeArrows] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

function UpgradeArrows.HintShown(): boolean
	for model, view in views do
		if view.gui.Enabled and model:GetAttribute("HintPad") ~= nil then
			return true
		end
	end
	return false
end

function UpgradeArrows.StateOf(model: Instance): string?
	local view = if model:IsA("Model") then views[model :: Model] else nil
	return if view and view.state ~= "" then view.state else nil
end

return UpgradeArrows
