--!strict
-- PadGuide : boutons d'achat au sol (« plaques d'Émile ») et guidage par la Lueur (empreintes, chevron, flèche au bord de l'écran, prochain achat). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §5 et §6 (maquettes b et b bis) ; DEC-040, DEC-041 ; retour du créateur du
-- 2026-12-07 (guidage permanent et évident dès la 1re seconde). Contrats : ClientContract.PadAttributes (Model
-- Station/Pad_<PadId>), PlayerAttributes (Cents, IncomePerMinute, Phase, PadsVisible), Types/Refonte (PadClientState).
-- Règles :
-- - Affichage et intention seulement : l'état « trop cher / disponible », le remplissage et « encore 18 s » sont
--   calculés ici pour l'affichage ; l'achat n'envoie que l'identifiant (PadBuy) par le rappel `send` de Refonte. Le
--   serveur revérifie tout (portée, prix, ordre).
-- - Achat en marchant : ≤ 50 € immédiat ; au-delà, rester HoldSeconds (0,5 s) sur le bouton (anneau Lanterne). Une
--   seule tentative par passage sur le bouton (il faut en ressortir). Carré face au bouton (Refonte.Interact) : immédiat.
--   Correctif du 2026-12-07 (achats en chaîne : le bouton suivant apparaît sous les pieds) : après TOUTE tentative,
--   il faut quitter la zone (aucune plaque sous les pieds et loin de l'endroit acheté) pour racheter en marchant, et
--   relâcher Carré / E pour racheter à la touche (PadRules.NewArming / UpdateArming / Disarm). Le serveur ignore en
--   plus un 2e achat à moins de 0,4 s (PadService).
-- - Guidage : cible = bouton abordable (chantier d'abord), sinon guichet où un client attend depuis 10 s sans
--   personne pour le servir, sinon le bouton abordable le plus tôt (empreintes plus pâles). Recalcul 2 fois par
--   seconde ; boucle à 10 Hz (maintien, flèche de bord) ; aucune boucle par image.
-- - Caché pendant une fenêtre, une cinématique, la construction ou la conduite (deps.isBlocked). Mouvements réduits :
--   chevron fixe, pièces sans animation.
-- - Rien n'existe (attributs ou boutons absents, serveur B2 pas branché) : rien n'est affiché, aucune erreur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local InputActions = require(Shared:WaitForChild("Config"):WaitForChild("InputActions"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local PadRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PadRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local S = Strings.Refonte
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local TICK = 0.1 -- s : maintien, flèche de bord
local GUIDE_EVERY = 5 -- ticks : recalcul du guidage (2 fois par seconde)
local PAD_RADIUS = 5 -- studs : « sur le bouton » (plaque ≈ 3 m de diamètre, 2,5 studs par mètre)
local PAD_HEIGHT = 8 -- studs : écart vertical toléré
local OFFER_RADIUS = 14 -- studs : invite « [Carré] Acheter » face au bouton
local CARD_MAX_DISTANCE = 100 -- studs : panneau visible jusqu'à 40 m (REFONTE §6)
local FOOT_STEP = 3.5 -- studs entre deux empreintes
local FOOT_MAX = 18
local CLOSE_ENOUGH = 7.5 -- studs (3 m) : les empreintes s'effacent, le bouton suffit
local HINT_SECONDS = 10 -- sans achat alors qu'un bouton est abordable : indice (REFONTE §5)
local PENDING_SECONDS = 2.5 -- attente de la réponse du serveur
local EDGE_MARGIN = 0.07 -- part de l'écran : flèche de bord dans la zone sûre de la télévision
local FOLDER_NAME = "MET_RefonteClient"

export type Deps = {
	send: (name: string, ...any) -> boolean, -- intention vers le serveur ; faux si la Remote n'est pas branchée
	isBlocked: () -> boolean, -- fenêtre, cinématique, construction, conduite
	hud: any?, -- RefonteHud : SetNext, Toast, ShakePrompt
	guideToCounterSeconds: number?,
}

export type Offer = { id: string, price: number, ready: boolean, position: Vector3 }

type PadView = {
	info: RefonteView.PadInfo,
	anchor: Part,
	card: BillboardGui,
	panel: Frame,
	icon: Frame,
	price: TextLabel,
	name: TextLabel,
	status: TextLabel,
	fill: Frame,
	stroke: UIStroke,
	state: string,
	shown: string,
}

local player = Players.LocalPlayer

local PadGuide = {}

local deps: Deps
local started = false
local folder: Folder? = nil
local views: { [string]: PadView } = {}
local firstSync = true
local pending: { [string]: number } = {}
local standingOn: string? = nil
local holdTime = 0
-- Réarmement (PadRules.UpdateArming) : sortir de la zone après une tentative pour acheter en marchant, relâcher la
-- touche pour acheter par Carré / E. Un nouveau bouton apparu sous les pieds ne se réarme plus tout seul.
local arming = PadRules.NewArming()
local attemptAt: Vector3? = nil -- position du bouton de la dernière tentative
local holdSoundPlayed = false
local lastPurchase = os.clock()
local hintPlayed = false
local offer: Offer? = nil
local tickCount = 0

-- Guidage
local guideTarget: Vector3? = nil
local guideIcon = "Star"
local guidePale = false
local chevron: BillboardGui? = nil
local chevronAnchor: Part? = nil
local footprints: { Part } = {}
local edgeGui: ScreenGui? = nil
local edgeArrow: Frame? = nil
local edgeIcon: Frame? = nil

-- ===== Monde =====

local function clientFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function invisiblePart(name: string, position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(position)
	part.Parent = clientFolder()
	return part
end

local function iconFor(info: RefonteView.PadInfo): string
	if info.icon ~= "" then
		return info.icon
	end
	local spec = PadRules.Spec(info.id)
	if spec then
		if spec.effect == "Hire" or spec.effect == "Renfort" then
			return "Hire"
		elseif spec.effect == "Notebook" then
			return "Notebook"
		end
		return spec.target or "Star"
	end
	return "Star"
end

-- ===== Panneau flottant d'un bouton (BillboardGui à taille fixe à l'écran) =====

local function createView(info: RefonteView.PadInfo): PadView
	local anchor = invisiblePart("PadAnchor_" .. info.id, info.position)
	local card = make("BillboardGui", {
		Name = "PadCard",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = CARD_MAX_DISTANCE,
		Size = UDim2.fromOffset(240, 96),
		StudsOffsetWorldSpace = Vector3.new(0, 8, 0),
		ResetOnSpawn = false,
	}, anchor) :: BillboardGui
	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
	}, card) :: Frame
	Components.corner(panel, 0.16)
	local stroke = Components.stroke(panel, C.Pine, 3, "State")
	local iconBox = make("Frame", {
		Name = "IconBox",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
	}, panel) :: Frame
	Components.corner(iconBox, 0.2)
	local icon = Icons.Make(iconBox, iconFor(info), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
	})
	local price = Components.label(panel, {
		Name = "Price",
		Position = UDim2.fromOffset(80, 6),
		Size = UDim2.fromOffset(150, 42),
		FontFace = Theme.Fonts.Bold,
		BackgroundColor3 = C.Pine,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 36)
	Components.corner(price, 0.25)
	local name = Components.label(panel, {
		Name = "Name",
		Position = UDim2.fromOffset(80, 50),
		Size = UDim2.fromOffset(150, 20),
		TextColor3 = C.Snow,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 18)
	local status = Components.label(panel, {
		Name = "Status",
		Position = UDim2.fromOffset(80, 70),
		Size = UDim2.fromOffset(150, 20),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 18)
	local track = make("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -4),
		Size = UDim2.new(0, 64, 0, 6),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, panel) :: Frame
	local fill = make("Frame", {
		Name = "Bar",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Gold,
		BorderSizePixel = 0,
	}, track) :: Frame
	name.Text = Strings.PadName(info.id)
	return {
		info = info,
		anchor = anchor,
		card = card,
		panel = panel,
		icon = icon,
		price = price,
		name = name,
		status = status,
		fill = fill,
		stroke = stroke,
		state = "",
		shown = "",
	}
end

local function conditionText(condition: string): string
	local value = (S.Pads.Condition :: any)[condition]
	return if typeof(value) == "string" then value else S.Pads.Condition.Requires
end

-- Met à jour un panneau ; renvoie l'état d'affichage (Locked, TooExpensive, Ready, Holding).
local function renderView(view: PadView, cents: number, income: number, holding: number?): string
	local info = view.info
	local state: string = RefonteView.PadClientState(info.serverState, info.price, cents)
	if holding and state == "Ready" then
		state = "Holding"
	end
	local priceText = if info.price <= 0 then S.Prompt.Free else RefonteView.MoneyShort(info.price)
	local status = ""
	if state == "Locked" then
		status = conditionText(info.condition)
	elseif state == "TooExpensive" then
		local eta = RefonteView.EtaSeconds(info.price, cents, income)
		status = if eta then Strings.Fill(S.Pads.Eta, { time = RefonteView.Clock(eta) }) else S.Pads.EtaUnknown
	elseif state == "Ready" then
		status = S.Pads.Ready
	else
		status = S.Pads.Hold
	end
	local key = `{state}|{priceText}|{status}|{holding or 0}`
	if key == view.shown then
		return state
	end
	view.shown = key
	view.price.Text = priceText
	view.status.Text = status
	view.price.BackgroundTransparency = if state == "Ready" or state == "Holding" then 0 else 1
	view.price.TextColor3 = if state == "Locked" or state == "TooExpensive" then C.Frost else C.Snow
	view.name.TextColor3 = if state == "Locked" then C.Frost else C.Snow
	view.stroke.Color = if state == "Ready"
		then C.Pine
		elseif state == "Holding" then C.Lantern
		elseif state == "TooExpensive" then C.Gold
		else C.Locked
	view.status.TextColor3 = if state == "Ready" then C.Pine elseif state == "Locked" then C.Frost else C.Gold
	if state == "Locked" then
		Icons.Set(view.icon, "Lock")
	else
		Icons.Set(view.icon, iconFor(info))
	end
	local share = if state == "Holding"
		then math.clamp(holding or 0, 0, 1)
		elseif info.price > 0 then math.clamp(cents / info.price, 0, 1)
		else 1
	view.fill.Size = UDim2.fromScale(share, 1)
	view.fill.BackgroundColor3 = if state == "Holding" then C.Lantern elseif state == "Ready" then C.Pine else C.Gold
	return state
end

-- ===== Achat =====

local function buy(id: string): boolean
	local now = os.clock()
	local since = pending[id]
	if since and now - since < PENDING_SECONDS then
		return false
	end
	pending[id] = now
	local sent = deps.send("PadBuy", id)
	if not sent then
		pending[id] = nil
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Toast", Strings.Errors.Unavailable)
	end
	return sent
end

-- Tentative d'achat (marche, maintien ou touche) : désarme les deux voies jusqu'à la sortie de la zone et au
-- relâchement de la touche.
local function attempt(id: string, position: Vector3)
	PadRules.Disarm(arming)
	attemptAt = position
	holdTime = 0
	buy(id)
end

-- Touches de l'action Interact (Config/InputActions : Carré, E), lues une fois.
local keyboardKeys: { Enum.KeyCode } = {}
local gamepadKeys: { Enum.KeyCode } = {}
for _, context in InputActions.Contexts do
	for _, action in context.actions do
		if action.name == "Interact" then
			for _, binding in action.bindings do
				local key = binding.key
				local ok, code = pcall(function(): any
					return (Enum.KeyCode :: any)[key :: string]
				end)
				if key and ok and typeof(code) == "EnumItem" then
					table.insert(
						if binding.device == "Gamepad" then gamepadKeys else keyboardKeys,
						code :: Enum.KeyCode
					)
				end
			end
		end
	end
end

local function interactKeyHeld(): boolean
	for _, code in keyboardKeys do
		if UserInputService:IsKeyDown(code) then
			return true
		end
	end
	for _, gamepad in UserInputService:GetConnectedGamepads() do
		for _, code in gamepadKeys do
			if UserInputService:IsGamepadButtonDown(gamepad, code) then
				return true
			end
		end
	end
	return false
end

-- ===== Guidage : empreintes, chevron, flèche de bord =====

local function groundY(x: number, z: number, fallback: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { clientFolder() }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	params.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(Vector3.new(x, fallback + 25, z), Vector3.new(0, -80, 0), params)
	return if result then result.Position.Y else fallback
end

local function footprint(index: number): Part
	local existing = footprints[index]
	if existing then
		return existing
	end
	local part = Instance.new("Part")
	part.Name = "Footprint"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = C.Glow
	part.Size = Vector3.new(0.9, 0.08, 1.5)
	part.Parent = clientFolder()
	footprints[index] = part
	return part
end

local function hideFootprints(from: number)
	for index = from, #footprints do
		footprints[index].Transparency = 1
	end
end

local function drawFootprints(target: Vector3?, hint: boolean)
	local feet = RefonteView.CharacterPosition()
	if target == nil or feet == nil then
		hideFootprints(1)
		return
	end
	local flat = Vector3.new(target.X - feet.X, 0, target.Z - feet.Z)
	local distance = flat.Magnitude
	if distance < CLOSE_ENOUGH then
		hideFootprints(1)
		return
	end
	local direction = flat.Unit
	local side = direction:Cross(Vector3.yAxis)
	local count = math.min(FOOT_MAX, math.floor((distance - CLOSE_ENOUGH * 0.5) / FOOT_STEP))
	local transparency = if hint then 0.05 elseif guidePale then 0.65 else 0.3
	for index = 1, count do
		local along = 2.5 + (index - 1) * FOOT_STEP
		local offset = side * (if index % 2 == 0 then 0.6 else -0.6)
		local point = feet + direction * along + offset
		local y = groundY(point.X, point.Z, feet.Y - 2.5)
		local part = footprint(index)
		part.CFrame =
			CFrame.lookAt(Vector3.new(point.X, y + 0.05, point.Z), Vector3.new(point.X, y + 0.05, point.Z) + direction)
		part.Transparency = transparency
	end
	hideFootprints(count + 1)
end

local function ensureChevron(): BillboardGui
	if chevron and chevron.Parent and chevronAnchor and chevronAnchor.Parent then
		return chevron
	end
	local anchor = invisiblePart("GuideChevron", Vector3.zero)
	chevronAnchor = anchor
	local gui = make("BillboardGui", {
		Name = "Chevron",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(60, 60),
		StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
		Enabled = false,
	}, anchor) :: BillboardGui
	local label = Components.label(gui, {
		Name = "Arrow",
		Size = UDim2.fromScale(1, 1),
		FontFace = Theme.Fonts.Bold,
		Text = "⌄",
		TextColor3 = C.Glow,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 60)
	Components.stroke(label, C.NightDeep, 2, "Outline").ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	if not Components.reducedMotion() then
		TweenService:Create(gui, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			StudsOffsetWorldSpace = Vector3.new(0, 5, 0),
		}):Play()
	end
	chevron = gui
	return gui
end

local function ensureEdge(): (Frame, Frame)
	if edgeGui and edgeGui.Parent and edgeArrow and edgeIcon then
		return edgeArrow, edgeIcon
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	local gui = make("ScreenGui", {
		Name = "MET_RefonteGuide",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui) :: ScreenGui
	local holder = make("Frame", {
		Name = "Edge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(84, 84),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
	}, gui) :: Frame
	Components.corner(holder, 0.5)
	Components.stroke(holder, C.Glow, 3, "Glow")
	local arrowHolder = make("Frame", {
		Name = "ArrowHolder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.7, 1.7),
	}, holder) :: Frame
	local arrow = Components.arrow(arrowHolder, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1.02, 0.5),
		Size = UDim2.fromScale(0.3, 0.3),
	})
	Components.setArrow(arrow, "Flat", C.Glow)
	local icon = Icons.Make(holder, "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.6),
	})
	edgeGui = gui
	edgeArrow = holder
	edgeIcon = icon
	return holder, icon
end

-- Flèche au bord de l'écran quand la cible est hors champ (bornée à la zone sûre).
local function updateEdge(target: Vector3?)
	local holder, icon = ensureEdge()
	local camera = Workspace.CurrentCamera
	if target == nil or camera == nil then
		holder.Visible = false
		return
	end
	local viewport = camera.ViewportSize
	local point, onScreen = camera:WorldToViewportPoint(target + Vector3.new(0, 4, 0))
	local marginX, marginY = viewport.X * EDGE_MARGIN, viewport.Y * EDGE_MARGIN
	local inside = onScreen
		and point.Z > 0
		and point.X > marginX
		and point.X < viewport.X - marginX
		and point.Y > marginY
		and point.Y < viewport.Y - marginY
	if inside then
		holder.Visible = false
		return
	end
	local center = viewport / 2
	local direction = Vector2.new(point.X - center.X, point.Y - center.Y)
	if point.Z < 0 then
		direction = -direction
	end
	if direction.Magnitude < 1 then
		direction = Vector2.new(0, 1)
	end
	local halfW, halfH = center.X - marginX, center.Y - marginY
	local t = math.min(halfW / math.max(math.abs(direction.X), 1e-3), halfH / math.max(math.abs(direction.Y), 1e-3))
	local position = center + direction * t
	Icons.Set(icon, guideIcon)
	local arrowHolder = holder:FindFirstChild("ArrowHolder") :: Frame
	arrowHolder.Rotation = math.deg(math.atan2(direction.Y, direction.X))
	local goal = UDim2.fromOffset(position.X, position.Y)
	if holder.Visible and not Components.reducedMotion() then
		TweenService:Create(holder, TweenInfo.new(TICK, Enum.EasingStyle.Linear), { Position = goal }):Play()
	else
		holder.Position = goal
	end
	holder.Visible = true
end

local function hideGuide()
	guideTarget = nil
	hideFootprints(1)
	if chevron then
		chevron.Enabled = false
	end
	if edgeArrow then
		edgeArrow.Visible = false
	end
	Components.call(deps.hud, "SetNext", nil)
end

-- Choix de la cible : bouton abordable (chantier d'abord) > client qui attend au guichet > bouton le plus tôt abordable.
local function chooseTarget(states: { [string]: string }, cents: number, income: number)
	local ready: PadView? = nil
	local soonest: PadView? = nil
	local soonestEta = math.huge
	for id, view in views do
		local state = states[id]
		if state == "Ready" or state == "Holding" then
			if ready == nil or view.info.lane == "Work" then
				ready = view
			end
		elseif state == "TooExpensive" then
			local eta = RefonteView.EtaSeconds(view.info.price, cents, income) or (math.huge / 2)
			if eta < soonestEta or (eta == soonestEta and view.info.lane == "Work") then
				soonest, soonestEta = view, eta
			end
		end
	end
	local chosen: PadView? = ready
	local counterTarget: Vector3? = nil
	if chosen == nil then
		local wait = deps.guideToCounterSeconds or EconomyProgression.Patience.GuideToCounterSeconds
		local now = RefonteView.ServerNow()
		local feet = RefonteView.CharacterPosition()
		for _, counter in RefonteView.Counters() do
			local mat = counter.mat or counter.position
			local onMat = feet ~= nil and RefonteView.Flat(feet, mat) < PAD_RADIUS
			if counter.frontAt > 0 and not counter.staffed and not onMat and now - counter.frontAt >= wait then
				counterTarget = mat
				break
			end
		end
	end
	if chosen == nil and counterTarget == nil then
		chosen = soonest
	end
	if counterTarget then
		guideTarget, guideIcon, guidePale = counterTarget, "Counter", false
		Components.call(deps.hud, "SetNext", { icon = "Counter", name = S.Prompt.Serve, ready = true })
	elseif chosen then
		local info = chosen.info
		guideTarget, guideIcon, guidePale = info.position, iconFor(info), chosen ~= ready
		Components.call(deps.hud, "SetNext", {
			icon = guideIcon,
			name = Strings.PadName(info.id),
			price = info.price,
			ready = chosen == ready,
		})
	else
		guideTarget = nil
		Components.call(deps.hud, "SetNext", nil)
	end
	-- Indice temporisé : 10 s sans achat alors qu'un bouton est abordable.
	local idle = os.clock() - lastPurchase
	local hint = ready ~= nil and idle >= HINT_SECONDS
	if hint and not hintPlayed then
		hintPlayed = true
		Feedback.Play("GuideHint")
	end
	drawFootprints(guideTarget, hint)
	local gui = ensureChevron()
	if guideTarget and chevronAnchor then
		chevronAnchor.CFrame = CFrame.new(guideTarget + Vector3.new(0, if counterTarget then 6 else 12, 0))
		gui.Enabled = true
	else
		gui.Enabled = false
	end
end

-- ===== Boucle (10 Hz) =====

local function sync(): { RefonteView.PadInfo }
	local list = RefonteView.Pads()
	local seen: { [string]: boolean } = {}
	for _, info in list do
		seen[info.id] = true
		local view = views[info.id]
		if view == nil then
			view = createView(info)
			views[info.id] = view
			if not firstSync then
				Feedback.Play("PadAppear", { worldPosition = info.position })
			end
		else
			view.info = info
			view.anchor.CFrame = CFrame.new(info.position)
		end
	end
	for id, view in views do
		if not seen[id] then
			view.anchor:Destroy()
			views[id] = nil
			pending[id] = nil
		end
	end
	firstSync = false
	return list
end

local function step()
	tickCount += 1
	sync()
	local blocked = deps.isBlocked()
	local cents = RefonteView.Number(ATTR.Cents)
	local income = RefonteView.Income()
	local feet = RefonteView.CharacterPosition()

	-- Bouton sous les pieds (même quand l'interface bloque : la sortie de zone se mesure toujours) et maintien.
	local underRaw: PadView? = nil
	local nearest: PadView? = nil
	local nearestDistance = OFFER_RADIUS
	if feet then
		for _, view in views do
			local distance = RefonteView.Flat(feet, view.info.position)
			if distance < PAD_RADIUS and math.abs(feet.Y - view.info.position.Y) < PAD_HEIGHT then
				underRaw = view
			end
			if not blocked and distance < nearestDistance and view.info.serverState == "Open" then
				nearest, nearestDistance = view, distance
			end
		end
	end
	local under = if blocked then nil else underRaw
	-- Réarmement : hors de toute plaque ET loin de l'endroit de la dernière tentative (le bouton acheté peut
	-- disparaître une image avant que le suivant apparaisse au même endroit) ; touche relâchée.
	local lastSpot = attemptAt
	local inZone = feet == nil or underRaw ~= nil or (lastSpot ~= nil and RefonteView.Flat(feet, lastSpot) < PAD_RADIUS)
	PadRules.UpdateArming(arming, inZone, interactKeyHeld())
	local underId = if under then under.info.id else nil
	if underId ~= standingOn then
		standingOn = underId
		holdTime = 0
		holdSoundPlayed = false
	end
	local states: { [string]: string } = {}
	for id, view in views do
		local holding: number? = nil
		if under == view and arming.walk then
			local info = view.info
			if RefonteView.PadClientState(info.serverState, info.price, cents) == "Ready" then
				if info.holdSeconds <= 0 then
					attempt(id, info.position)
				else
					holdTime += TICK
					if not holdSoundPlayed then
						holdSoundPlayed = true
						Feedback.Play("PadHold")
					end
					holding = holdTime / info.holdSeconds
					if holdTime >= info.holdSeconds then
						attempt(id, info.position)
					end
				end
			end
		end
		local previous = view.state
		local state = renderView(view, cents, income, holding)
		if previous == "TooExpensive" and state == "Ready" then
			Feedback.Play("PadReady", { worldPosition = view.info.position })
		end
		view.state = state
		states[id] = state
		view.card.Enabled = not blocked
	end

	-- Invite « [Carré] Acheter » face au bouton le plus proche.
	if nearest then
		local info = nearest.info
		offer = {
			id = info.id,
			price = info.price,
			ready = states[info.id] == "Ready" or states[info.id] == "Holding",
			position = info.position,
		}
	else
		offer = nil
	end

	-- Guidage (pendant le Réveil seulement ; DEC-048 : après le carnet, le menu de construction prend le relais).
	if blocked or RefonteView.Phase() ~= "Awakening" then
		hideGuide()
		return
	end
	if tickCount % GUIDE_EVERY == 0 then
		chooseTarget(states, cents, income)
	end
	updateEdge(guideTarget)
end

-- ===== API =====

function PadGuide.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	task.spawn(function()
		while started do
			local ok, err = pcall(step)
			if not ok then
				warn(`[PadGuide] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- Bouton proposé à l'invite (le plus proche, ouvert), nil sinon.
function PadGuide.GetOffer(): Offer?
	return offer
end

-- Carré face au bouton : achat immédiat, ou refus clair si trop cher (« Encore 12,40 € »).
function PadGuide.Activate()
	local current = offer
	if current == nil then
		return
	end
	if current.ready then
		-- Une pression = un achat : la touche doit être relâchée avant le suivant (PadRules.UpdateArming).
		if arming.key then
			attempt(current.id, current.position)
		end
		return
	end
	local missing = current.price - RefonteView.Number(ATTR.Cents)
	Feedback.Play("Refuse")
	Components.call(deps.hud, "ShakePrompt")
	Components.call(deps.hud, "Toast", Strings.Fill(S.Prompt.Missing, { amount = Format.Money(missing) }))
end

-- Réponse du serveur à PadBuy.
function PadGuide.OnResult(result: any)
	local id = if typeof(result.padId) == "string" then result.padId else nil
	if id then
		pending[id] = nil
	else
		table.clear(pending)
	end
	local view = if id then views[id] else nil
	local position = if view then view.info.position else RefonteView.CharacterPosition()
	if result.ok then
		lastPurchase = os.clock()
		hintPlayed = false
		local cost = if typeof(result.cost) == "number" then result.cost else 0
		Feedback.Play("Purchase", {
			worldPosition = position,
			text = if cost > 0 then `-{Format.Money(cost)}` else nil,
		})
		task.delay(0.4, function()
			Feedback.Play("BuildRise", { worldPosition = position })
		end)
	else
		Feedback.Play("Refuse")
		if result.error == "Funds" then
			Components.call(deps.hud, "ShakePrompt")
		end
		Components.call(deps.hud, "Toast", Strings.RefonteError(result.error))
	end
end

return PadGuide
