--!strict
-- SpotPads : plaques d'emplacement de la construction encadrée (B6) côté client : pictogramme de la famille sur le plan d'Émile, invite « [Carré] Construire ici », fenêtre des objets de la famille (1 à 3 cartes, le conseillé en premier) et fenêtre « Déplacer » (emplacements libres numérotés par distance au guichet). Propriétaire : lead-luau-developer (main sur src/client/UI pour B6 ; relecture ui-ux).
-- Spécification : docs/design/CONSTRUCTION_ENCADREE.md §4.2 (2 pressions depuis une plaque), §4.3, §6.2 points 3 et 6.
-- Intentions seulement : BuildAtSpot(kind, spotId) et BuildMove(id, spotId) ; le serveur (ConstructionService,
-- SpotRules) revalide tout. Les plaques (Model Station/SpotPad_<SpotId>, attributs ClientContract.SpotPadAttributes)
-- sont posées par SpotService ; ce module ne crée qu'un SurfaceGui local sur leur pièce « Pictogram ».
-- Performance : une passe à 5 Hz sur les enfants du dossier Station (≤ 70 objets), aucune boucle par image.
-- Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 8) : fenêtres « Construire ici » et
-- « Déplacer » en cuir et papier (CarnetKit.DressWindow), cartes en boutons Carnet à l'encre : abordable = vert clair,
-- trop cher = papier ombré (le prix reste écrit : jamais la couleur seule). L'invite « [Carré] Construire ici » est
-- celle du HUD (UI/RefonteHud, lot 2) ; le pictogramme posé sur la plaque (plan d'Émile) ne change pas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Buildings = require(Shared:WaitForChild("Config"):WaitForChild("Buildings"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local PadRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PadRules"))
local SpotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SpotRules"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local GO = CarnetKit.ButtonColors.Go -- abordable, gratuit
local OFF = CarnetKit.ButtonColors.Off -- trop cher (le prix est écrit)
local T = Strings.Spots
local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local SATTR = ClientContract.SpotPadAttributes
local make = Components.make

local DISPLAY_ORDER = 12
local TICK = 0.2
local MAX_CARDS = 4
local CARD_H = 64
local PICTOGRAM_GUI = "MET_SpotPictogram"

export type Deps = {
	send: (name: string, ...any) -> boolean,
	isBlocked: () -> boolean,
	hud: any?,
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

-- Plaque sous les pieds du joueur.
export type Offer = { spotId: string, family: string, kinds: { string }, price: number, model: Model }

type Card = { button: TextButton, action: (() -> ())? }

local player = Players.LocalPlayer

local SpotPads = {}

local deps: Deps
local started = false
local offer: Offer? = nil
local window: RefonteKit.Window? = nil
local cards: { Card } = {}
local pending = false

-- ===== Lecture de la station =====

local function isOwn(child: Instance): boolean
	local owner = child:GetAttribute(SATTR.OwnerUserId)
	return owner == nil or owner == player.UserId
end

local function livePlaced(): { SpotRules.Placed }
	local placed: { SpotRules.Placed } = {}
	local station = StationView.Folder()
	if station == nil then
		return placed
	end
	for _, child in station:GetChildren() do
		local id, kind, spot =
			child:GetAttribute(BATTR.BuildingId), child:GetAttribute(BATTR.Kind), child:GetAttribute(BATTR.Spot)
		if typeof(id) == "number" and typeof(kind) == "string" and isOwn(child) then
			table.insert(placed, {
				id = id,
				kind = kind,
				x = 0,
				z = 0,
				rot = 0,
				spot = if typeof(spot) == "string" then spot else nil,
			})
		end
	end
	return placed
end

-- Pictogramme de la famille sur la feuille du pupitre (local, une fois par modèle).
local function decorate(model: Model, family: string)
	local part = model:FindFirstChild("Pictogram")
	if part == nil or not part:IsA("BasePart") or part:FindFirstChild(PICTOGRAM_GUI) then
		return
	end
	local gui = make("SurfaceGui", {
		Name = PICTOGRAM_GUI,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60,
		LightInfluence = 0.6,
		Adornee = part,
	}, part) :: SurfaceGui
	Icons.Make(gui, family, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
	})
end

local function kindsOf(model: Instance): { string }
	return RefonteView.ParseList(model:GetAttribute(SATTR.Kinds))
end

-- ===== Fenêtre =====

local function displayName(kind: string): string
	local spec = Buildings.Specs[kind]
	return if spec then spec.displayName else kind
end

local function send(name: string, ...: any)
	if pending then
		return
	end
	pending = true
	task.delay(2, function()
		pending = false
	end)
	if not deps.send(name, ...) then
		pending = false
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
end

-- Remplit les cartes : { texte, couleur, action } ; renvoie la première carte visible.
local function fill(entries: { { text: string, color: Color3, action: () -> () } }): TextButton?
	local first: TextButton? = nil
	for index, card in cards do
		local entry = entries[index]
		card.button.Visible = entry ~= nil
		card.button.Selectable = entry ~= nil
		card.action = if entry then entry.action else nil
		if entry then
			card.button.Text = entry.text
			card.button.BackgroundColor3 = entry.color
			first = first or card.button
		end
	end
	return first
end

local function build(playerGui: Instance)
	local screen = Components.scaledScreen(
		playerGui,
		"MET_SpotPads",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen.gui.Enabled = true
	local win = RefonteKit.Window(screen.root, "SpotPads", Vector2.new(460, 60 + MAX_CARDS * CARD_H), {}, false)
	window = win
	CarnetKit.DressWindow(win)
	for index = 1, MAX_CARDS do
		local button = RefonteKit.Button(win.body, "", GO, {
			Name = `Card{index}`,
			Position = UDim2.fromOffset(0, 16 + (index - 1) * CARD_H),
			Size = UDim2.new(1, 0, 0, CARD_H - 10),
			Visible = false,
			ZIndex = 24,
		})
		CarnetKit.DressButton(button)
		local card: Card = { button = button, action = nil }
		button.Activated:Connect(function()
			local action = card.action
			if action then
				action()
			end
		end)
		cards[index] = card
	end
end

-- ===== Boucle =====

local function step()
	local station = StationView.Folder()
	local feet = RefonteView.CharacterPosition()
	local found: Offer? = nil
	if station then
		for _, child in station:GetChildren() do
			local spotId = child:GetAttribute(SATTR.SpotId)
			if child:IsA("Model") and typeof(spotId) == "string" and isOwn(child) then
				local family = child:GetAttribute(SATTR.Family)
				decorate(child, if typeof(family) == "string" then family else "Star")
				if feet and found == nil and not deps.isBlocked() then
					local p = child:GetPivot():PointToObjectSpace(feet)
					local half = PadRules.HalfSide(child:GetAttribute(SATTR.Size))
					local kinds = kindsOf(child)
					if #kinds > 0 and PadRules.InSquare(p.X, p.Z, half, nil) then
						local price = child:GetAttribute(SATTR.Price)
						found = {
							spotId = spotId,
							family = if typeof(family) == "string" then family else "",
							kinds = kinds,
							price = if typeof(price) == "number" then price else 0,
							model = child,
						}
					end
				end
			end
		end
	end
	offer = found
end

-- ===== API =====

function SpotPads.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	-- Décors rangés au chargement (sur un emplacement ou une allée) : une ligne (§5.3 point 4).
	local function tidied()
		local count = player:GetAttribute(ATTR.DecorTidied)
		if typeof(count) == "number" and count > 0 then
			Components.call(deps.hud, "Toast", Strings.Fill(T.Tidied, { count = count }))
		end
	end
	player:GetAttributeChangedSignal(ATTR.DecorTidied):Connect(tidied)
	task.delay(8, tidied)
	task.spawn(function()
		while started do
			local ok, err = pcall(step)
			if not ok then
				warn(`[SpotPads] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- Plaque sous les pieds (invite « [Carré] Construire ici »), nil sinon.
function SpotPads.GetOffer(): Offer?
	return offer
end

-- Fenêtre « Construire ici » : les objets constructibles de la famille, le conseillé (abordable, ordre du plateau)
-- en premier ; Croix construit tout de suite (rien n'est définitif : déplacer gratuit, démolir remboursé).
function SpotPads.OpenOffer()
	local current = offer
	local win = window
	if current == nil or win == nil then
		return
	end
	local cents = RefonteView.Number(ATTR.Cents)
	local kinds = table.clone(current.kinds)
	-- DEC-172 (point 3) : prix de pose lu par la règle du serveur (SpotRules.BuildPrice : échelle drapeau allumé).
	local function priceOf(kind: string): number
		return if Buildings.Specs[kind] then SpotRules.BuildPrice(kind) else 0
	end
	table.sort(kinds, function(a: string, b: string): boolean
		local okA = priceOf(a) <= cents
		local okB = priceOf(b) <= cents
		if okA ~= okB then
			return okA
		end
		return (table.find(current.kinds, a) or 0) < (table.find(current.kinds, b) or 0)
	end)
	local entries = {}
	for _, kind in kinds do
		local price = priceOf(kind)
		table.insert(entries, {
			text = `{displayName(kind)} · {RefonteView.MoneyShort(price)}`,
			color = if cents >= price then GO else OFF,
			action = function()
				send("BuildAtSpot", kind, current.spotId)
			end,
		})
		if #entries >= MAX_CARDS then
			break
		end
	end
	win.title.Text = T.BuildHere
	win.open(fill(entries))
end

-- Fenêtre « Déplacer » d'un bâtiment de SA station posé sur un emplacement : emplacements libres de la famille,
-- numérotés par distance au guichet (n° 1 présélectionné). Gratuit.
function SpotPads.OpenMove(id: number, kind: string): boolean
	local win = window
	local family = SpotRules.FamilyOfKind(kind)
	if win == nil or family == nil or SpotRules.PlacementOf(kind) ~= "Spot" then
		return false
	end
	local entries = {}
	for index, spot in SpotRules.FreeSpots(livePlaced(), family) do
		table.insert(entries, {
			text = `{Strings.Fill(T.Spot, { n = index })} · {T.Free}`,
			color = GO,
			action = function()
				send("BuildMove", id, spot.id)
			end,
		})
		if #entries >= MAX_CARDS then
			break
		end
	end
	if #entries == 0 then
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.SpotTaken)
		return false
	end
	win.title.Text = `{T.MoveTitle} ({displayName(kind)})`
	win.open(fill(entries))
	return true
end

-- Vrai pour un genre qui se pose sur un emplacement (ligne « Déplacer (gratuit) » de UpgradePanel).
function SpotPads.CanMove(kind: string): boolean
	return SpotRules.PlacementOf(kind) == "Spot"
end

function SpotPads.Close()
	if window then
		window.close()
	end
end

-- Réponses : BuildAtSpot, BuildMove.
function SpotPads.OnResult(result: any)
	pending = false
	if result.ok then
		-- B6, partie 4 : l'objet sort de la neige (BuildRise) ; toast « Point photo construit ! » (REFONTE_UI §9.3).
		local kind = if typeof(result.kind) == "string" then result.kind else nil
		if result.action == "BuildMove" then
			Feedback.Play("Place")
			Components.call(deps.hud, "Toast", T.Moved)
		else
			Feedback.Play("BuildRise")
			Components.call(
				deps.hud,
				"Toast",
				if kind then Strings.Fill(Strings.Refonte.Build.BuiltToast, { name = displayName(kind) }) else T.Built
			)
		end
		SpotPads.Close()
	else
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.RefonteError(result.error))
	end
end

return SpotPads
