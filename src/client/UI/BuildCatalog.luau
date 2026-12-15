--!strict
-- BuildCatalog : catalogue défilant du mode construction (piste, téléski, télésiège, bâtiments, garage de la dameuse, décorations du kit, arche offerte) et bulle d'aperçu de la pose (« +22 Beauté (Café) » / « Hors des lieux : 0 », orientation au degré, couleurs). Propriétaire : ui-ux.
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
-- - Vestiges d'Émile (GDD v1.4 §11.1) : pour toute pose qui dégagerait un vestige (Status.heritageClears), la bulle
--   l'annonce avant la pression (« La clôture d'Émile sera dégagée »), en Lanterne avec le mot « dégagé ».
-- - Alpha, lot 2 (domaine agrandi, DomainRules) : entrée « Télésiège » ("Chair", catégorie piste et remontée). Les
--   grisés des pistes et remontées suivent Status.slopeRefusal/slopeNeed, tbarRefusal, chairRefusal/chairNeed
--   (BuildController.GetStatus, indicatif) : « Cap » -> « Tracée(s) » / « Posé », « Locked » -> condition courte
--   (Strings.DomainNeedsShort) et, si l'entrée est choisie, la phrase complète dans la bulle (Strings.DomainNeeds).
--   Ancien BuildController sans ces champs : repli sur le nombre d'objets posés (1 piste, 1 téléski).
-- - Défilement (corrigé le 2026-12-07, vu en jeu : l'arche restait coupée au bord droit) : toile calculée à la main,
--   cases placées en fractions de la toile, marge en fin de toile.
-- - Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 10) : cases en papier opaque bordé de cuir
--   (case choisie : papier clair cerclé d'or d'encre), prix à l'encre (rouge d'encre si le solde manque), bulle d'aperçu
--   en papier ; la barre qui porte le catalogue est habillée aussi (CarnetKit.DressLive) ; palette CarnetTheme.FromNight.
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
local DomainRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DomainRules"))
local Economy = require(Config:WaitForChild("Economy"))
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Features = require(Config:WaitForChild("Features"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local SpotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SpotRules"))

local BeautyTierRules = require(script.Parent:WaitForChild("BeautyTierRules"))
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local ATTR = ClientContract.PlayerAttributes
local SLOPE_MIN_COST = EconomyRules.SlopeCost(Economy.Slope.MinLength)
local CELL_WIDTH = 0.135 -- part de la largeur de la barre (≈ 7 entrées visibles, comme l'ancien catalogue)
local HEADER_WIDTH = 0.085
local GAP = 0.008 -- écart entre deux cases (part de la fenêtre)
local EDGE = 0.012 -- marge au début et à la fin de la toile (la dernière case n'est jamais collée au bord)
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
local chipHeritage: TextLabel? = nil
local chipNeed: TextLabel? = nil
local cells: { [string]: Cell } = {}
local lastSelected = ""
-- Test PS5 du 14/12 (option A cachée, Lead) : cases dans l'ordre (en-têtes compris) et entrées cachées par
-- BuildController.IsHidden (palier fermé de l'échelle) ; la toile est recalculée quand cet ensemble change.
type Placed = { item: GuiObject, width: number, kind: string?, category: string }
local placed: { Placed } = {}
local hiddenKey = ""
local relayout: (build: any) -> ()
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
	if kind == "Slope" or kind == "Lift" or kind == "Chair" then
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

-- Refus de pose (lot 2) d'une entrée piste ou remontée lu dans le statut de BuildController : (refus, condition,
-- champs présents). Champs absents (ancien contrôleur) : known = false, le catalogue garde la règle du prototype.
local function trackRefusal(kind: string, status: any): (string?, string?, boolean)
	if typeof(status) ~= "table" then
		return nil, nil, false
	end
	local refusalKey, needKey = "slopeRefusal", "slopeNeed"
	if kind == "Lift" then
		refusalKey, needKey = "tbarRefusal", "tbarNeed"
	elseif kind == "Chair" then
		refusalKey, needKey = "chairRefusal", "chairNeed"
	end
	-- Le contrôleur du lot 2 expose toujours chairCount ; ses refus valent nil quand la pose est permise.
	local known = typeof(status.chairCount) == "number"
	local refusal = status[refusalKey]
	local need = status[needKey]
	return if typeof(refusal) == "string" then refusal else nil, if typeof(need) == "string" then need else nil, known
end

-- Texte court d'une condition de déblocage (case du catalogue).
local function needShort(need: string?): string
	local value = if need then (Strings.DomainNeedsShort :: any)[need] else nil
	return if typeof(value) == "string" then value else Strings.Hud.Locked
end

-- État affiché d'une entrée : texte du prix ou de l'état, couleur, grisée.
local function entryState(kind: string, open: boolean, cents: number?, status: any): (string, Color3, boolean)
	if kind == "Slope" or kind == "Lift" or kind == "Chair" then
		local refusal, need, known = trackRefusal(kind, status)
		if not known then
			-- Prototype (BuildController sans champs du lot 2) : 1 piste, 1 téléski, pas de télésiège.
			local count = if kind == "Slope" then summary.slopeCount else summary.liftCount
			refusal = if kind == "Chair" then "Locked" elseif count > 0 then "Cap" else nil
		end
		if refusal == "Cap" then
			if kind == "Slope" then
				return if summary.slopeCount > 1 then Strings.Track.SlopesDone else Strings.Track.SlopeDone,
					C.Frost,
					true
			end
			return Strings.Track.LiftDone, C.Frost, true
		elseif refusal ~= nil then
			return needShort(need), C.Frost, true
		end
		-- DEC-178 : prix de pose du serveur (DomainRules.LiftPlaceCost : échelle « LVL:<genre>#1 » pour la première
		-- remontée du genre, drapeau allumé ; sinon prix d'avant).
		local liftKind = if kind == "Chair" then "Chair" else "TBar"
		local chairs = if status and typeof(status.chairCount) == "number" then status.chairCount else 0
		local lifts = if status and typeof(status.liftCount) == "number" then status.liftCount else summary.liftCount
		local secondary = DomainRules.HasLiftOfKind(liftKind, math.max(0, lifts - chairs), chairs)
		local cost = if kind == "Slope"
			then SLOPE_MIN_COST
			else DomainRules.LiftPlaceCost(liftKind, secondary) or Economy.Lift.Cost
		local affordable = cents ~= nil and cents >= cost
		local text = if kind == "Slope" then Strings.Track.PriceFrom .. Format.Money(cost) else Format.Money(cost)
		return text, if affordable then C.Snow else C.SignalText, false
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
	-- DEC-172 (point 3) : prix de pose du serveur (SpotRules.BuildPrice = ConstructionRules : échelle drapeau allumé).
	local price = SpotRules.BuildPrice(kind)
	local affordable = cents ~= nil and cents >= price
	return Format.Money(price), if affordable then C.Snow else C.SignalText, false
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
	local inBuild = typeof(status) == "table" and status.mode == "Build"
	local building = inBuild and status.category == "Building"
	-- Vestiges d'Émile que la pose visée dégagerait à la même pression (Status.heritageClears, indicatif ;
	-- GDD v1.4 §11.1 : l'aperçu le dit avant). Montré pour toute pose (bâtiment, piste, téléski).
	local clears = if inBuild and typeof(status.heritageClears) == "table" then status.heritageClears else {}
	local warning = chipHeritage
	if warning then
		local texts: { string } = {}
		for _, id in clears do
			if typeof(id) == "string" then
				table.insert(texts, Strings.HeritageWillClear(id))
			end
		end
		warning.Text = table.concat(texts, " · ")
		warning.Visible = #texts > 0
	end
	local warns = warning ~= nil and warning.Visible
	-- Lot 2 : entrée piste ou remontée verrouillée -> ce qu'il faut faire pour la débloquer (DEC-018).
	local needLine = chipNeed
	local needs = false
	if needLine then
		local text = ""
		if inBuild and typeof(status.kind) == "string" and categoryOf(status.kind) == "Track" then
			local refusal, need = trackRefusal(status.kind, status)
			local sentence = if refusal == "Locked" and need then (Strings.DomainNeeds :: any)[need] else nil
			text = if typeof(sentence) == "string" then sentence else ""
		end
		needLine.Text = text
		needLine.Visible = text ~= ""
		needs = needLine.Visible
	end
	if not building then
		if needs then
			bubble.Size = UDim2.fromScale(0.36, if warns then 0.36 else 0.2)
			bubble.Visible = true
			if chipBeauty then
				chipBeauty.Visible = false
			end
			if chipRotation then
				chipRotation.Visible = false
			end
			if chipCustomize then
				chipCustomize.frame.Visible = false
			end
		elseif warns then
			if chipBeauty then
				chipBeauty.Visible = false
			end
			if chipRotation then
				chipRotation.Visible = false
			end
			if chipCustomize then
				chipCustomize.frame.Visible = false
			end
			bubble.Size = UDim2.fromScale(0.36, 0.2)
			bubble.Visible = true
		else
			bubble.Visible = false
		end
		return
	end
	if chipBeauty then
		chipBeauty.Visible = not Features.FinalLooks -- DEC-185 : beauté retirée
	end
	if chipRotation then
		chipRotation.Visible = true
	end
	-- Ligne 1 : beauté de la pose (décoration) ou objet visé recolorable.
	local beautyLine = chipBeauty
	if beautyLine then
		if status.beautyApplies and status.beautyPlace and (status.beautyGain or 0) > 0 then
			-- DEC-087 : suite « · Charmant ! » / « · encore 5 pour Superbe » (paliers lus dans les attributs du serveur ;
			-- rien de plus si le serveur ne les publie pas).
			local place = status.beautyPlace
			local beautyNow = player:GetAttribute(`Beauty{place}`)
			local suffix = BeautyTierRules.PreviewSuffix(
				beautyNow,
				status.beautyGain,
				player:GetAttribute(`BeautyTier{place}`),
				player:GetAttribute(`BeautyNeed{place}`),
				place,
				player:GetAttribute(`BeautyVersion{place}`) -- QA m1 : version déjà là -> « · Superbe ! »
			)
			beautyLine.Text = Strings.BeautyPreview(status.beautyGain, place) .. suffix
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
	-- DEC-166 : couleurs des bâtiments désactivées (Config/Features.BuildingColors) : plus d'aide « R3 : Couleurs ».
	local recolorable = Features.BuildingColors
		and typeof(hoverKind) == "string"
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
	local lines = (if beautyLine and beautyLine.Text ~= "" then 1 else 0)
		+ 1
		+ (if available then 1 else 0)
		+ (if warns then 1 else 0)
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
	relayout(current.build)
	for kind, cell in cells do
		local text, color, dimmed = entryState(kind, open, cents, status)
		cell.price.Text = text
		cell.price.TextColor3 = color
		cell.button.BackgroundTransparency = if dimmed then 0.35 else 0 -- carnet : papier opaque (grisé : voilé)
		cell.name.TextTransparency = if dimmed then 0.3 else 0
		local selected = kind == status.kind
		cell.selection.Enabled = selected
		cell.button.BackgroundColor3 = if selected then C.NightDeep else CarnetTheme.Colors.PaperShade
	end
	if status.kind ~= lastSelected then
		lastSelected = status.kind
		task.defer(scrollTo, status.kind)
	end
	refreshChip(status)
end

-- Place les cases visibles (entrées non cachées, en-têtes d'une catégorie qui en a encore une) en fractions de la toile.
-- Test PS5 du 14/12 : une entrée d'un palier fermé n'est ni montrée ni grisée (BuildController.IsHidden).
relayout = function(build: any)
	local frame = scroll
	if frame == nil then
		return
	end
	local hidden: { [string]: boolean } = {}
	local keys: { string } = {}
	local shownIn: { [string]: boolean } = {}
	for _, entry in placed do
		if entry.kind ~= nil then
			local isHidden = call(build, "IsHidden", entry.kind) == true
			hidden[entry.kind] = isHidden
			if isHidden then
				table.insert(keys, entry.kind)
			else
				shownIn[entry.category] = true
			end
		end
	end
	local key = table.concat(keys, ",")
	if key == hiddenKey and frame.CanvasSize.X.Scale > 0 then
		return
	end
	hiddenKey = key
	local visible: { Placed } = {}
	for _, entry in placed do
		local show = if entry.kind ~= nil then not hidden[entry.kind] else shownIn[entry.category] == true
		entry.item.Visible = show
		if show then
			table.insert(visible, entry)
		end
	end
	local total = EDGE * 2 + math.max(#visible - 1, 0) * GAP
	for _, entry in visible do
		total += entry.width
	end
	total = math.max(total, 1)
	local x = EDGE
	for _, entry in visible do
		entry.item.AnchorPoint = Vector2.new(0, 0.5)
		entry.item.Position = UDim2.fromScale(x / total, 0.5)
		entry.item.Size = UDim2.fromScale(entry.width / total, 0.95)
		x += entry.width + GAP
	end
	frame.CanvasSize = UDim2.fromScale(total, 1)
end

-- ===== Construction =====

local function headerCell(parent: Instance, category: string, order: number): Frame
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
	return cell
end

local function entryCell(parent: Instance, kind: string, order: number, build: any): Cell
	local button = Components.make("TextButton", {
		Name = kind,
		LayoutOrder = order,
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = 0,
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
		Text = if points and not Features.FinalLooks then `+{points}{Strings.Beauty.PointsSuffix}` else "", -- DEC-185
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
	-- Avertissement « … sera dégagé » (Lanterne + mot « dégagé » : jamais la couleur seule).
	chipHeritage = Components.label(bubble, {
		Name = "Heritage",
		LayoutOrder = 0,
		Size = UDim2.fromScale(1, 0.3),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Lantern,
		Visible = false,
	}, 22)
	-- Lot 2 : condition de déblocage de la piste ou de la remontée choisie (Lanterne + phrase, jamais la couleur seule).
	chipNeed = Components.label(bubble, {
		Name = "DomainNeed",
		LayoutOrder = -1,
		Size = UDim2.fromScale(1, 0.4),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Lantern,
		Visible = false,
	}, 22)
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
	-- Défilement : la toile (CanvasSize) est calculée ici, sans AutomaticCanvasSize, UIListLayout ni UIPadding.
	-- Vu en jeu le 2026-12-06 : avec la taille automatique, la marge droite et les écarts en Scale n'étaient pas
	-- comptés et l'arche (dernière entrée) restait coupée au bord droit. Chaque case est placée à la main, en
	-- fractions de la toile (les enfants d'un ScrollingFrame se mesurent sur la toile, pas sur la fenêtre) : toutes
	-- les tailles restent relatives (UIScale du HUD compris) et la dernière case finit à EDGE de la fin de la toile.
	local frame = Components.make("ScrollingFrame", {
		Name = "CatalogScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0.22),
		Size = UDim2.fromScale(1, 0.5),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		CanvasSize = UDim2.fromScale(1, 1),
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Frost,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Selectable = false,
	}, bar) :: ScrollingFrame
	frame:SetAttribute(Components.BlocksPointer, true)
	scroll = frame
	local entries = if typeof(dependencies.build) == "table"
			and typeof(dependencies.build.AllEntries) == "table"
		then dependencies.build.AllEntries
		else {}
	-- Cases dans l'ordre, avec leur largeur en part de la fenêtre (placées par relayout).
	table.clear(placed)
	hiddenKey = ""
	local order = 0
	local lastCategory = ""
	for _, kind in entries do
		local category = categoryOf(kind)
		if category ~= lastCategory then
			lastCategory = category
			order += 1
			table.insert(
				placed,
				{ item = headerCell(frame, category, order), width = HEADER_WIDTH, kind = nil, category = category }
			)
		end
		order += 1
		local cell = entryCell(frame, kind, order, dependencies.build)
		cells[kind] = cell
		table.insert(placed, { item = cell.button, width = CELL_WIDTH, kind = kind, category = category })
	end
	frame.CanvasSize = UDim2.fromScale(0, 1) -- 0 : relayout place tout au premier passage
	relayout(dependencies.build)
	chip = buildChip(bar)
	CarnetKit.DressLive(bar) -- carnet : barre, cases et bulle en papier et cuir (défauts de l'ancienne charte)

	local build = dependencies.build
	if typeof(build) == "table" and typeof(build.StateChanged) == "table" then
		build.StateChanged:Connect(BuildCatalog.Refresh)
	end
	local input = dependencies.input
	if typeof(input) == "table" and typeof(input.DeviceChanged) == "table" then
		input.DeviceChanged:Connect(BuildCatalog.Refresh)
	end
	for _, name in
		{ ATTR.Cents, ATTR.StationOpen, ATTR.Stars, ATTR.GiftsPending, ATTR.LandmarkGifts, ATTR.ObjectivesDone }
	do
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
