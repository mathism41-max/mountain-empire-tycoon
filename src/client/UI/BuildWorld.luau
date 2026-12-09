--!strict
-- BuildWorld : repères LOCAUX dans la vallée pour le menu « Construire » encadré : contours Lueur des emplacements libres, pastilles numérotées, objet fantôme, « Ici » du mode Déplacer, rubans des 3 tracés de piste et leurs étiquettes, virages numérotés du mode Modifier, zone permise du décor (allées en pointillés, emplacements en gris). Propriétaire : lead-luau-developer (main sur src/client/UI pour B6, partie 4 ; relecture ui-ux).
-- Spécification : docs/ui/REFONTE_UI.md §9.3 à §9.6 et §16.3 points 4, 5 et 7 ; CONSTRUCTION_ENCADREE.md §6.2.
-- Règles :
-- - Tout est créé par le client dans Workspace.MET_GuidedBuild (jamais répliqué, aucun réseau) et détruit à la sortie
--   de l'écran : rien ne reste dans la vallée (pas de marquage permanent, §6.1 point 2).
-- - Pièces Neon sans collision ni requête ni contact ni ombre ; pastilles en BillboardGui à taille fixe à l'écran
--   (Components.worldScale, constat 12 de la relecture) parentées au PlayerGui (clic et toucher possibles).
-- - Aucune boucle par image : la respiration du contour choisi est UN Tween en boucle.
-- - Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 10) : pastilles et étiquettes (BillboardGui)
--   en papier OPAQUE bordé de cuir, encre ; choisie : laiton (pastille) ou papier clair cerclé d'or. Les pièces Neon au sol
--   (contours, rubans, pointillés, fantôme) gardent leurs couleurs lumineuses : les repères au sol ne changent pas.
-- - Le repère local (studs) et la hauteur du sol sont fournis par l'appelant (`Frame`), comme BuildController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildGeometry = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildGeometry"))
local BuildingModels = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildingModels"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors -- pièces Neon au sol (inchangées)
local K = CarnetTheme.Colors -- pastilles et étiquettes (carnet)
local make = Components.make

local FOLDER_NAME = "MET_GuidedBuild"
local GUI_NAME = "MET_GuidedBuildLabels"
local CONTOUR = 1.4 -- studs (0,5 m)
local CONTOUR_SELECTED = 2.4
local CONTOUR_HEIGHT = 0.4
local LIFT = 0.35 -- au-dessus du sol
local BADGE = 72 -- px de référence (pastille d'emplacement, taille fixe à l'écran)
local BADGE_SELECTED = 92
local BEND_BADGE = 48
local RIBBON_STEP = 24 -- studs entre deux points d'échantillonnage du ruban
local RIBBON_WIDTH = 9
local DASH, DASH_GAP = 3, 3
local GHOST_TINT = Color3.fromHex("8FD3FF") -- bleu glacier
local GREY = Color3.fromHex("7C879B")
local ZONE_TINT = Color3.fromHex("BFE6FF")

local DIFFICULTY_COLORS: { [string]: Color3 } = {
	Green = Color3.fromRGB(70, 190, 100),
	Blue = Color3.fromRGB(60, 130, 230),
	Red = Color3.fromRGB(220, 60, 60),
	Black = Color3.fromRGB(30, 30, 36),
}

-- Repère de la vallée (fourni par GuidedBuildController depuis BuildController.GetPlan).
export type Frame = { origin: CFrame, heightAt: (Vector2) -> number? }

export type SpotMark = {
	id: string,
	center: Vector2, -- studs, plan local
	size: Vector2, -- studs (taille max de l'emplacement)
	rot: number, -- cran 0..23
	number: number?, -- pastille (nil : pas de pastille)
}

export type RouteMark = {
	points: { Vector2 },
	difficulty: string, -- Green | Blue | Red | Black
	label: string,
	gray: boolean?, -- tracé « Actuel »
}

export type Deps = {
	getUiScalePreference: (() -> number)?,
	onSpotClick: ((index: number) -> ())?,
	onRouteClick: ((index: number) -> ())?,
	onBendClick: ((index: number) -> ())?,
}

local player = Players.LocalPlayer

local BuildWorld = {}

local deps: Deps = {}
local folder: Folder? = nil
local gui: Folder? = nil
local breathing: Tween? = nil
local ghost: Model? = nil
local ghostKind: string? = nil

-- ===== Conteneurs =====

local function container(): Folder
	local current = folder
	if current == nil or current.Parent == nil then
		current = make("Folder", { Name = FOLDER_NAME }, Workspace) :: Folder
		folder = current
	end
	return current :: Folder
end

-- Dossier (et NON ScreenGui) du PlayerGui qui porte les BillboardGui : un LayerCollector rangé dans un autre
-- LayerCollector n'est pas dessiné (pastilles numérotées invisibles, capture b6-choix-emplacement du 2026-12-07).
local function labels(): Folder
	local current = gui
	if current == nil or current.Parent == nil then
		local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
		current = make("Folder", { Name = GUI_NAME }, playerGui) :: Folder
		gui = current
	end
	return current :: Folder
end

local function group(name: string): Folder
	local parent = container()
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	return make("Folder", { Name = name }, parent) :: Folder
end

local function clearGroup(name: string)
	local parent = folder
	local existing = if parent then parent:FindFirstChild(name) else nil
	if existing then
		existing:Destroy()
	end
	local screen = gui
	if screen then
		for _, child in screen:GetChildren() do
			if child:GetAttribute("Group") == name then
				child:Destroy()
			end
		end
	end
end

local function part(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part
	return make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = color,
		Transparency = transparency,
		Size = size,
		CFrame = cframe,
	}, parent) :: Part
end

local function ground(frame: Frame, p: Vector2): Vector3
	local flat = BuildGeometry.ToWorldFlat(frame.origin, p)
	local y = frame.heightAt(p) or frame.origin.Y
	return Vector3.new(flat.X, y, flat.Z)
end

-- Repère monde d'un point local (orientation de la vallée), au sol.
local function frameAt(frame: Frame, p: Vector2, rot: number): CFrame
	local at = ground(frame, p)
	return BuildGeometry.ObjectCFrame(frame.origin, p, rot, at.Y)
end

-- Ancre invisible (pièce transparente) d'une pastille : la BillboardGui la suit.
local function anchor(parent: Instance, position: Vector3): Part
	return make("Part", {
		Name = "Anchor",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = CFrame.new(position),
	}, parent) :: Part
end

-- Pastille ronde à taille fixe à l'écran (px de référence × Components.worldScale), cliquable.
local function badge(
	groupName: string,
	adornee: BasePart,
	text: string,
	px: number,
	fill: Color3,
	textColor: Color3,
	onClick: (() -> ())?
): BillboardGui
	local scale = Components.worldScale(deps.getUiScalePreference)
	local board = make("BillboardGui", {
		Name = "Badge",
		Adornee = adornee,
		AlwaysOnTop = true,
		Active = onClick ~= nil,
		LightInfluence = 0,
		Size = UDim2.fromOffset(px * scale, px * scale),
		StudsOffsetWorldSpace = Vector3.new(0, 4, 0),
		MaxDistance = 2000,
		ResetOnSpawn = false,
	}) :: BillboardGui
	board:SetAttribute("Group", groupName)
	local button = make("TextButton", {
		Name = "Disc",
		AutoButtonColor = onClick ~= nil,
		BackgroundColor3 = fill,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextColor3 = textColor,
		FontFace = Theme.Fonts.Bold,
		TextScaled = true,
		Selectable = false,
	}, board) :: TextButton
	Components.corner(button, 0.5)
	Components.stroke(button, K.Leather, 2)
	make("UIPadding", {
		PaddingTop = UDim.new(0.18, 0),
		PaddingBottom = UDim.new(0.18, 0),
	}, button)
	if onClick then
		button.Activated:Connect(onClick)
	end
	board.Parent = labels()
	return board
end

-- Rectangle de contour (4 pièces) autour d'un emplacement, au sol.
local function contour(
	parent: Instance,
	frame: Frame,
	mark: SpotMark,
	thickness: number,
	color: Color3,
	dashed: boolean
)
	local base = frameAt(frame, mark.center, mark.rot) * CFrame.new(0, LIFT, 0)
	local hx, hz = mark.size.X / 2, mark.size.Y / 2
	local sides = {
		{ offset = Vector3.new(0, 0, -hz), length = mark.size.X, alongX = true },
		{ offset = Vector3.new(0, 0, hz), length = mark.size.X, alongX = true },
		{ offset = Vector3.new(-hx, 0, 0), length = mark.size.Y, alongX = false },
		{ offset = Vector3.new(hx, 0, 0), length = mark.size.Y, alongX = false },
	}
	for _, side in sides do
		if dashed then
			local count = math.max(1, math.floor(side.length / (DASH + DASH_GAP)))
			for k = 0, count - 1 do
				local t = -side.length / 2 + (k + 0.5) * (DASH + DASH_GAP)
				local along = if side.alongX then Vector3.new(t, 0, 0) else Vector3.new(0, 0, t)
				local size = if side.alongX
					then Vector3.new(DASH, CONTOUR_HEIGHT, thickness)
					else Vector3.new(thickness, CONTOUR_HEIGHT, DASH)
				part(parent, size, base * CFrame.new(side.offset + along), color, 0.1)
			end
		else
			local size = if side.alongX
				then Vector3.new(side.length + thickness, CONTOUR_HEIGHT, thickness)
				else Vector3.new(thickness, CONTOUR_HEIGHT, side.length + thickness)
			part(parent, size, base * CFrame.new(side.offset), color, 0)
		end
	end
end

local function stopBreathing()
	if breathing then
		breathing:Cancel()
		breathing = nil
	end
end

local function destroyGhost()
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostKind = nil, nil
end

-- ===== Emplacements (écran 2) =====

-- Emplacements libres numérotés, le choisi (`selected`) épaissi qui respire avec le fantôme de `ghostKind` dedans ;
-- `here` : emplacement actuel en mode Déplacer (gris en pointillés + « Ici », non sélectionnable).
function BuildWorld.ShowSpots(
	frame: Frame,
	marks: { SpotMark },
	selected: number,
	ghostOf: string?,
	here: SpotMark?,
	hereText: string?
)
	BuildWorld.ClearSpots()
	local parent = group("Spots")
	for index, mark in marks do
		local chosen = index == selected
		local holder = make("Model", { Name = mark.id }, parent) :: Model
		contour(holder, frame, mark, if chosen then CONTOUR_SELECTED else CONTOUR, C.Glow, false)
		if chosen and not Components.reducedMotion() then
			-- Respiration du contour choisi : UN Tween sur un NumberValue, recopié sur ses 4 pièces (une connexion).
			local value = make("NumberValue", { Name = "Breath", Value = 0 }, holder) :: NumberValue
			value.Changed:Connect(function(alpha: number)
				for _, child in holder:GetChildren() do
					if child:IsA("BasePart") then
						child.Transparency = alpha
					end
				end
			end)
			stopBreathing()
			local tween = TweenService:Create(
				value,
				TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Value = 0.45 }
			)
			breathing = tween
			tween:Play()
		end
		if mark.number then
			local at = anchor(holder, ground(frame, mark.center) + Vector3.new(0, LIFT, 0))
			local onClick = deps.onSpotClick
			badge(
				"Spots",
				at,
				tostring(mark.number),
				if chosen then BADGE_SELECTED else BADGE,
				if chosen then K.Brass else K.Paper,
				K.Ink,
				if onClick
					then function()
						onClick(index)
					end
					else nil
			)
		end
	end
	if here then
		local holder = make("Model", { Name = "Here" }, parent) :: Model
		contour(holder, frame, here, CONTOUR, GREY, true)
		local at = anchor(holder, ground(frame, here.center) + Vector3.new(0, LIFT, 0))
		badge("Spots", at, hereText or "", BADGE, K.PaperShade, K.InkSoft, nil)
	end
	-- Fantôme (bleu glacier) dans l'emplacement choisi, orienté comme lui.
	local target = marks[selected]
	if ghostOf and target then
		if ghost == nil or ghostKind ~= ghostOf then
			destroyGhost()
			local model = BuildingModels.Create(ghostOf)
			if model then
				BuildingModels.MakeGhost(model)
				model.Name = "MET_SpotGhost"
				make("Highlight", {
					FillColor = GHOST_TINT,
					OutlineColor = GHOST_TINT,
					FillTransparency = 0.5,
					OutlineTransparency = 0.2,
					DepthMode = Enum.HighlightDepthMode.Occluded,
				}, model)
				ghost, ghostKind = model, ghostOf
			end
		end
		local model = ghost
		if model then
			model:PivotTo(frameAt(frame, target.center, target.rot))
			model.Parent = container()
		end
	else
		destroyGhost()
	end
end

function BuildWorld.ClearSpots()
	stopBreathing()
	clearGroup("Spots")
	destroyGhost()
end

-- ===== Tracés de piste (rubans) =====

local function sampled(points: { Vector2 }): { Vector2 }
	local out: { Vector2 } = { points[1] }
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local steps = math.max(1, math.ceil((b - a).Magnitude / RIBBON_STEP))
		for k = 1, steps do
			table.insert(out, a:Lerp(b, k / steps))
		end
	end
	return out
end

-- Pictogramme de difficulté dessiné (rond vert, carré bleu, losange rouge, double losange noir) : jamais la couleur seule.
local function difficultyIcon(parent: Instance, difficulty: string)
	local color = DIFFICULTY_COLORS[difficulty] or DIFFICULTY_COLORS.Blue
	local holder = make("Frame", {
		Name = "Difficulty",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(34, 34),
		LayoutOrder = 1,
	}, parent) :: Frame
	local count = if difficulty == "Black" then 2 else 1
	for k = 1, count do
		local shape = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(if count == 2 then 0.3 + 0.4 * (k - 1) else 0.5, 0.5),
			Size = UDim2.fromOffset(if count == 2 then 16 else 22, if count == 2 then 16 else 22),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Rotation = if difficulty == "Red" or difficulty == "Black" then 45 else 0,
		}, holder) :: Frame
		Components.stroke(shape, K.LeatherDark, 2)
		if difficulty == "Green" then
			Components.corner(shape, 0.5)
		end
	end
end

local function routeLabel(groupName: string, adornee: BasePart, mark: RouteMark, chosen: boolean, onClick: (() -> ())?)
	local scale = Components.worldScale(deps.getUiScalePreference)
	local board = make("BillboardGui", {
		Name = "RouteLabel",
		Adornee = adornee,
		AlwaysOnTop = true,
		Active = onClick ~= nil,
		LightInfluence = 0,
		Size = UDim2.fromOffset(420 * scale, 46 * scale),
		StudsOffsetWorldSpace = Vector3.new(0, 8, 0),
		MaxDistance = 3000,
		ResetOnSpawn = false,
	}) :: BillboardGui
	board:SetAttribute("Group", groupName)
	local button = make("TextButton", {
		Name = "Plate",
		AutoButtonColor = onClick ~= nil,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = if chosen then K.PaperLight else K.Paper,
		BackgroundTransparency = 0, -- papier opaque sur la neige
		BorderSizePixel = 0,
		Text = "",
		Selectable = false,
	}, board) :: TextButton
	Components.corner(button, 0.3)
	Components.stroke(button, if chosen then K.GoldDeep else K.Leather, if chosen then 3 else 2)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, button)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, button)
	make("UIScale", { Scale = scale }, button)
	difficultyIcon(button, mark.difficulty)
	make("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		FontFace = Theme.Fonts.Bold,
		TextSize = 24,
		TextColor3 = if chosen then K.Ink else K.InkSoft,
		Text = mark.label,
		LayoutOrder = 2,
	}, button)
	if onClick then
		button.Activated:Connect(onClick)
	end
	board.Parent = labels()
end

-- Rubans fantômes : le choisi opaque, de sa couleur, bordé de Lanterne ; les autres à 60 % de transparence.
function BuildWorld.ShowRoutes(frame: Frame, marks: { RouteMark }, selected: number)
	BuildWorld.ClearRoutes()
	local parent = group("Routes")
	for index, mark in marks do
		local chosen = index == selected
		local color = if mark.gray then GREY else DIFFICULTY_COLORS[mark.difficulty] or DIFFICULTY_COLORS.Blue
		local transparency = if chosen then 0 elseif mark.gray then 0.3 else 0.6
		local samples = sampled(mark.points)
		local holder = make("Model", { Name = `Route{index}` }, parent) :: Model
		for i = 1, #samples - 1 do
			local a = ground(frame, samples[i]) + Vector3.new(0, LIFT + (if chosen then 0.2 else 0), 0)
			local b = ground(frame, samples[i + 1]) + Vector3.new(0, LIFT + (if chosen then 0.2 else 0), 0)
			local length = (b - a).Magnitude
			if length > 0.05 then
				local cframe = CFrame.lookAt((a + b) / 2, b)
				local skip = mark.gray and i % 2 == 0 -- « Actuel » en pointillés
				if not skip then
					part(holder, Vector3.new(RIBBON_WIDTH, 0.3, length + 0.5), cframe, color, transparency)
				end
				if chosen then
					part(
						holder,
						Vector3.new(RIBBON_WIDTH + 2, 0.2, length + 0.5),
						cframe * CFrame.new(0, -0.15, 0),
						C.Lantern,
						0
					)
				end
			end
		end
		local middle = samples[math.max(1, math.floor(#samples / 2))]
		local at = anchor(holder, ground(frame, middle) + Vector3.new(0, LIFT, 0))
		local onClick = deps.onRouteClick
		routeLabel(
			"Routes",
			at,
			mark,
			chosen,
			if onClick and not mark.gray
				then function()
					onClick(index)
				end
				else nil
		)
	end
end

function BuildWorld.ClearRoutes()
	clearGroup("Routes")
end

-- Virages numérotés du mode Modifier (pastilles 48 px ; le choisi en Lanterne).
function BuildWorld.ShowBends(frame: Frame, points: { Vector2 }, selected: number)
	BuildWorld.ClearBends()
	local parent = group("Bends")
	for i = 2, #points - 1 do
		local number = i - 1
		local chosen = number == selected
		local at = anchor(parent, ground(frame, points[i]) + Vector3.new(0, LIFT, 0))
		if chosen then
			-- Anneau Lanterne au sol sous le virage choisi (disque plat).
			local ring = part(
				parent,
				Vector3.new(0.4, 7, 7),
				CFrame.new(at.Position) * CFrame.Angles(0, 0, math.pi / 2),
				C.Lantern,
				0.3
			)
			ring.Shape = Enum.PartType.Cylinder
		end
		local onClick = deps.onBendClick
		badge(
			"Bends",
			at,
			tostring(number),
			BEND_BADGE,
			if chosen then K.Brass else K.Paper,
			K.Ink,
			if onClick
				then function()
					onClick(number)
				end
				else nil
		)
	end
end

function BuildWorld.ClearBends()
	clearGroup("Bends")
end

-- ===== Zone du décor (§9.6) =====

-- Zone permise en bleu pâle (zones Building de la vallée), allées en pointillés blancs, emplacements en gris.
-- `alleys` : segments en studs, `halfWidth` en studs ; `spots` : emplacements (libres ou pris).
function BuildWorld.ShowDecorZone(
	frame: Frame,
	zones: { BuildGeometry.Zone },
	alleys: { { a: Vector2, b: Vector2 } },
	halfWidth: number,
	spots: { SpotMark }
)
	BuildWorld.ClearDecorZone()
	local parent = group("DecorZone")
	for _, zone in zones do
		local center = ground(frame, zone.center)
		local cframe = frame.origin * CFrame.new(zone.center.X, 0, zone.center.Y) * CFrame.Angles(0, zone.yaw, 0)
		local tile = part(
			parent,
			Vector3.new(zone.half.X * 2, 0.2, zone.half.Y * 2),
			cframe + Vector3.new(0, center.Y + 0.15 - cframe.Y, 0),
			ZONE_TINT,
			0.8
		)
		tile.Material = Enum.Material.SmoothPlastic
	end
	for _, alley in alleys do
		local length = (alley.b - alley.a).Magnitude
		local count = math.max(1, math.floor(length / (DASH * 2 + DASH_GAP)))
		for k = 0, count - 1 do
			local t = (k + 0.5) / count
			local p = alley.a:Lerp(alley.b, t)
			local q = alley.a:Lerp(alley.b, math.min(1, t + DASH / math.max(length, 1)))
			local a, b = ground(frame, p), ground(frame, q)
			if (b - a).Magnitude > 0.05 then
				for _, side in { -halfWidth, halfWidth } do
					local cframe = CFrame.lookAt((a + b) / 2, b) * CFrame.new(side, LIFT, 0)
					part(parent, Vector3.new(0.8, 0.2, DASH * 2), cframe, C.Snow, 0.1)
				end
			end
		end
	end
	for _, mark in spots do
		local holder = make("Model", { Name = mark.id }, parent) :: Model
		contour(holder, frame, mark, CONTOUR, GREY, false)
	end
end

function BuildWorld.ClearDecorZone()
	clearGroup("DecorZone")
end

-- Tout retirer (sortie du menu).
function BuildWorld.Clear()
	BuildWorld.ClearSpots()
	BuildWorld.ClearRoutes()
	BuildWorld.ClearBends()
	BuildWorld.ClearDecorZone()
	if folder then
		folder:Destroy()
		folder = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function BuildWorld.Init(dependencies: Deps)
	deps = dependencies
end

return BuildWorld
