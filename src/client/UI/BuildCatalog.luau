--!strict
-- BuildCatalog : catalogue défilant du mode construction (piste, téléski, bâtiments, garage de la dameuse, décorations du kit, arche offerte) et bulle d'aperçu de la pose (« +22 Beauté (Café) » / « Hors des lieux : 0 », orientation au degré, couleurs). Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI.md §3 ; GDD v1.3 §10.3 (aperçu de pose), §10.4 (rotation fine, palette), §10.6
-- (kit), Buildings.KitOrder ; DEC-018 (une prochaine chose claire), DEC-020.
--
-- Règles :
-- - Affichage seulement : la sélection passe par BuildController.SelectKind(kind) (clic, toucher) ; la manette garde
--   SelectPrev / SelectNext (croix gauche / droite) gérés par BuildController ; le catalogue suit la sélection et
--   fait défiler l'entrée choisie au centre. Aucun élément sélectionnable par GuiService (le HUD n'en a aucun).
-- - Entrées : BuildController.AllEntries (Entries + Buildings.ServiceOrder + Buildings.KitOrder), regroupées par
--   catégorie (piste et remontée, bâtiments, décorations, repères). États : prix (rouge si le solde manque), « À
--   l'ouverture », « 2 étoiles », « Construit », « Offert » (décoration offerte), « Offerte » / « Objectif carte
--   postale » (arche, attribut LandmarkGifts). Chaque décoration affiche ses points de beauté (Economy.Beauty.Points).
-- - Bulle d'aperçu (au-dessus de la barre, à droite) pendant la pose d'un bâtiment : gain de beauté indicatif
--   (Status.beautyApplies / beautyPlace / beautyGain), orientation au degré (Status.degrees) et, si un objet
--   recolorable est visé, l'aide « couleurs » (action Customize, si le Lead l'a créée).
--
-- API (branchement par le Lead Luau dans HudController.buildBuildBar ; voir docs/ui/PHASE3_UI.md §6) :
--   BuildCatalog.Mount(bar: Frame, deps: Deps): Frame   -- remplace l'ancien cadre « Catalog » de la barre (caché)
--   BuildCatalog.Refresh()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local CustomizeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CustomizeRules"))
local Economy = require(Config:WaitForChild("Economy"))
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local Components = require(script.Parent:WaitForChild("Components"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local ATTR = ClientContract.PlayerAttributes
local SLOPE_MIN_COST = EconomyRules.SlopeCost(Economy.Slope.MinLength)
local CELL_WIDTH = 0.135 -- part de la largeur de la barre (≈ 7 entrées visibles, comme l'ancien catalogue)
local HEADER_WIDTH = 0.085
local POLL_SECONDS = 1
local CUSTOMIZE_ACTION = "Customize" -- action proposée au Lead (manette R3, clavier C)

export type Deps = {
	build: any, -- BuildController : AllEntries, GetStatus(), SelectKind(kind), DisplayName(kind), StateChanged
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name)
}

type Cell = { button: TextButton, name: TextLabel, price: TextLabel, beauty: TextLabel, selection: UIStroke }

local BuildCatalog = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local scroll: ScrollingFrame? = nil
local chip: Frame? = nil
local chipBeauty: TextLabel? = nil
local chipRotation: TextLabel? = nil
local chipCustomize: Components.KeyHint? = nil
local cells: { [string]: Cell } = {}
local lastSelected = ""
local summary: StationView.Summary = StationView.Summarize()

local function call(target: any, name: string, ...: any): any
	if typeof(target) ~= "table" or typeof(target[name]) ~= "function" then
		return nil
	end
	local ok, result = pcall(target[name], ...)
	return if ok then result else nil
end

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

local function categoryOf(kind: string): string
	if kind == "Slope" or kind == "Lift" then
		return "Track"
	end
	local spec = Buildings.Specs[kind]
	return if spec then spec.category else "Decor"
end

local function landmarkReady(kind: string): boolean
	local text = player:GetAttribute(ATTR.LandmarkGifts)
	if typeof(text) ~= "string" then
		return false
	end
	for _, item in string.split(text, ",") do
		if item == kind then
			return true
		end
	end
	return false
end

-- État affiché d'une entrée : texte du prix ou de l'état, couleur, grisée.
local function entryState(kind: string, open: boolean, cents: number?): (string, Color3, boolean)
	if kind == "Slope" then
		if summary.slopeCount > 0 then
			return Strings.Track.SlopeDone, C.Frost, true
		end
		local affordable = cents ~= nil and cents >= SLOPE_MIN_COST
		return Strings.Track.PriceFrom .. Format.Money(SLOPE_MIN_COST),
			if affordable then C.Snow else C.SignalText,
			false
	elseif kind == "Lift" then
		if summary.liftCount > 0 then
			return Strings.Track.LiftDone, C.Frost, true
		end
		local affordable = cents ~= nil and cents >= Economy.Lift.Cost
		return Format.Money(Economy.Lift.Cost), if affordable then C.Snow else C.SignalText, false
	end
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return "?", C.Frost, true
	end
	local count = summary.counts[kind] or 0
	if spec.requiresOpen and not open then
		return Strings.Hud.Locked, C.Frost, true
	end
	if spec.category == "Landmark" then
		if count >= spec.maxCount then
			return Strings.Catalog.Built, C.Frost, true
		end
		if landmarkReady(kind) then
			return Strings.Catalog.ArchReady, C.Gold, false
		end
		return Strings.Catalog.ArchLocked, C.Frost, true
	end
	local stars = spec.unlockStars
	if stars and num(ATTR.Stars) < stars then
		return Strings.CatalogStars(stars), C.Frost, true
	end
	if count >= spec.maxCount then
		return Strings.Catalog.Built, C.Frost, true
	end
	if spec.category == "Decor" and num(ATTR.GiftsPending) > 0 then
		return Strings.Visitors.Gift, C.Gold, false
	end
	local affordable = cents ~= nil and cents >= spec.cost
	return Format.Money(spec.cost), if affordable then C.Snow else C.SignalText, false
end

-- Fait défiler pour garder l'entrée choisie au centre.
local function scrollTo(kind: string)
	local frame, cell = scroll, cells[kind]
	if frame == nil or cell == nil then
		return
	end
	local offset = cell.button.AbsolutePosition.X - frame.AbsolutePosition.X + frame.CanvasPosition.X
	local target = offset - (frame.AbsoluteSize.X - cell.button.AbsoluteSize.X) / 2
	local maxX = math.max(0, frame.AbsoluteCanvasSize.X - frame.AbsoluteSize.X)
	Components.tween(frame, 0.2, { CanvasPosition = Vector2.new(math.clamp(target, 0, maxX), 0) })
end

local function refreshChip(status: any)
	local bubble = chip
	if bubble == nil then
		return
	end
	local building = typeof(status) == "table" and status.mode == "Build" and status.category == "Building"
	if not building then
		bubble.Visible = false
		return
	end
	-- Ligne 1 : beauté de la pose (décoration) ou objet visé recolorable.
	local beautyLine = chipBeauty
	if beautyLine then
		if status.beautyApplies and status.beautyPlace and (status.beautyGain or 0) > 0 then
			beautyLine.Text = Strings.BeautyPreview(status.beautyGain, status.beautyPlace)
			beautyLine.TextColor3 = C.Pine
		elseif status.beautyApplies then
			beautyLine.Text = Strings.Beauty.OutOfPlaces
			beautyLine.TextColor3 = C.Frost
		else
			beautyLine.Text = ""
		end
	end
	-- Ligne 2 : orientation au degré + aide de rotation.
	local rotation = chipRotation
	local input = if deps then deps.input else nil
	local device = call(input, "GetDevice") or "KeyboardMouse"
	if rotation then
		local degrees = if typeof(status.degrees) == "number" then status.degrees else 0
		local label = if device ~= "Touch"
			then call(input, "GetPairLabel", "RotateLeft", "RotateRight", device)
			else nil
		local hint = if typeof(label) == "string" and label ~= "?"
			then ` · {label} : 15° · {Strings.Actions.RotateFine}`
			else ""
		rotation.Text = Strings.Orientation(degrees) .. hint
	end
	-- Ligne 3 : couleurs de l'objet visé (si l'action Customize existe).
	local customize = chipCustomize
	local hoverKind = status.hoverKind
	local recolorable = typeof(hoverKind) == "string"
		and CustomizeRules.CanRecolor(if hoverKind == "Lift" then "TBar" else hoverKind)
	local label = call(input, "GetLabel", CUSTOMIZE_ACTION, device)
	local available = recolorable and typeof(label) == "string" and label ~= "?" and device ~= "Touch"
	if customize then
		customize.frame.Visible = available
		if available then
			local image = if device == "Gamepad" then call(input, "GetKeyImage", CUSTOMIZE_ACTION) else nil
			Components.setKeyHint(
				customize,
				image,
				if image then Strings.Actions.Customize else `{label} : {Strings.Actions.Customize}`
			)
		end
	end
	local lines = (if beautyLine and beautyLine.Text ~= "" then 1 else 0) + 1 + (if available then 1 else 0)
	bubble.Size = UDim2.fromScale(0.36, 0.16 * lines + 0.04)
	bubble.Visible = true
end

function BuildCatalog.Refresh()
	local current = deps
	if current == nil or scroll == nil then
		return
	end
	local status = call(current.build, "GetStatus")
	if typeof(status) ~= "table" or status.mode ~= "Build" then
		refreshChip(nil)
		return
	end
	local open = player:GetAttribute(ATTR.StationOpen) == true
	local centsValue = player:GetAttribute(ATTR.Cents)
	local cents = if typeof(centsValue) == "number" then centsValue else nil
	for kind, cell in cells do
		local text, color, dimmed = entryState(kind, open, cents)
		cell.price.Text = text
		cell.price.TextColor3 = color
		cell.button.BackgroundTransparency = if dimmed then 0.55 else Components.panelTransparency()
		cell.name.TextTransparency = if dimmed then 0.3 else 0
		local selected = kind == status.kind
		cell.selection.Enabled = selected
		cell.button.BackgroundColor3 = if selected then C.NightDeep else C.Night
	end
	if status.kind ~= lastSelected then
		lastSelected = status.kind
		task.defer(scrollTo, status.kind)
	end
	refreshChip(status)
end

-- ===== Construction =====

local function headerCell(parent: Instance, category: string, order: number)
	local cell = Components.make("Frame", {
		Name = "Header_" .. category,
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.fromScale(HEADER_WIDTH, 0.95),
	}, parent)
	Components.label(cell, {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = (Strings.Catalog.Categories :: any)[category] or category,
	}, 20)
	Components.make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 2, 0.7, 0),
		BackgroundColor3 = C.Frost,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, cell)
end

local function entryCell(parent: Instance, kind: string, order: number, build: any): Cell
	local button = Components.make("TextButton", {
		Name = kind,
		LayoutOrder = order,
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		Size = UDim2.fromScale(CELL_WIDTH, 0.95),
	}, parent) :: TextButton
	button:SetAttribute(Components.BlocksPointer, true)
	Components.corner(button)
	local selection = Components.stroke(button, C.Lantern, 3, "Selection")
	selection.Enabled = false
	local displayName = call(build, "DisplayName", kind)
	local name = Components.label(button, {
		Name = "Name",
		Position = UDim2.fromScale(0.05, 0.05),
		Size = UDim2.fromScale(0.9, 0.42),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = if typeof(displayName) == "string" then displayName else kind,
	}, 24)
	local price = Components.label(button, {
		Name = "Price",
		Position = UDim2.fromScale(0.05, 0.48),
		Size = UDim2.fromScale(0.9, 0.27),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 22)
	local points = Economy.Beauty.Points[kind]
	local beauty = Components.label(button, {
		Name = "Beauty",
		Position = UDim2.fromScale(0.05, 0.75),
		Size = UDim2.fromScale(0.9, 0.22),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = C.Glacier,
		Text = if points then `+{points}{Strings.Beauty.PointsSuffix}` else "",
	}, 18)
	button.Activated:Connect(function()
		call(build, "SelectKind", kind)
	end)
	return { button = button, name = name, price = price, beauty = beauty, selection = selection }
end

local function buildChip(bar: Frame): Frame
	local bubble = Components.panel(bar, {
		Name = "PlacementChip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 0, -6),
		Size = UDim2.fromScale(0.36, 0.36),
		Visible = false,
	})
	Components.padding(bubble, 0.03, 0.06)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, bubble)
	chipBeauty = Components.label(bubble, {
		Name = "Beauty",
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0.34),
		FontFace = Theme.Fonts.Bold,
		AutomaticSize = Enum.AutomaticSize.None,
	}, 24)
	chipRotation = Components.label(bubble, {
		Name = "Rotation",
		LayoutOrder = 2,
		Size = UDim2.fromScale(1, 0.3),
		TextColor3 = C.Frost,
	}, 20)
	chipCustomize = Components.keyHint(bubble, { LayoutOrder = 3, Size = UDim2.fromScale(1, 0.3) }, 20)
	local hint = chipCustomize :: Components.KeyHint
	hint.text.TextXAlignment = Enum.TextXAlignment.Left
	return bubble
end

function BuildCatalog.Mount(bar: Frame, dependencies: Deps): Frame
	if scroll then
		return scroll :: ScrollingFrame
	end
	deps = dependencies
	-- L'ancien catalogue à 7 cases du HUD (si présent) laisse la place.
	local old = bar:FindFirstChild("Catalog")
	if old and old:IsA("GuiObject") then
		old.Visible = false
	end
	local frame = Components.make("ScrollingFrame", {
		Name = "CatalogScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0.22),
		Size = UDim2.fromScale(1, 0.5),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Frost,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Selectable = false,
	}, bar) :: ScrollingFrame
	frame:SetAttribute(Components.BlocksPointer, true)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.008, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	Components.make("UIPadding", { PaddingLeft = UDim.new(0.01, 0), PaddingRight = UDim.new(0.01, 0) }, frame)
	scroll = frame
	local entries = if typeof(dependencies.build) == "table"
			and typeof(dependencies.build.AllEntries) == "table"
		then dependencies.build.AllEntries
		else {}
	local order = 0
	local lastCategory = ""
	for _, kind in entries do
		local category = categoryOf(kind)
		if category ~= lastCategory then
			lastCategory = category
			order += 1
			headerCell(frame, category, order)
		end
		order += 1
		cells[kind] = entryCell(frame, kind, order, dependencies.build)
	end
	chip = buildChip(bar)

	local build = dependencies.build
	if typeof(build) == "table" and typeof(build.StateChanged) == "table" then
		build.StateChanged:Connect(BuildCatalog.Refresh)
	end
	local input = dependencies.input
	if typeof(input) == "table" and typeof(input.DeviceChanged) == "table" then
		input.DeviceChanged:Connect(BuildCatalog.Refresh)
	end
	for _, name in { ATTR.Cents, ATTR.StationOpen, ATTR.Stars, ATTR.GiftsPending, ATTR.LandmarkGifts } do
		player:GetAttributeChangedSignal(name):Connect(BuildCatalog.Refresh)
	end
	task.spawn(function()
		while scroll ~= nil do
			if bar.Visible then
				summary = StationView.Summarize()
				BuildCatalog.Refresh()
			end
			task.wait(POLL_SECONDS)
		end
	end)
	BuildCatalog.Refresh()
	return frame
end

return BuildCatalog
