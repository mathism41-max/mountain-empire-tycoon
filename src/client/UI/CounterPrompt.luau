--!strict
-- CounterPrompt : guichet tenu par le joueur (maquette f) : bulle du premier client (demande, prix, patience), file « +4 », invite « [Carré] Encaisser » sur le tapis de service, pièce qui saute vers le solde. Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §6 bis ; DEC-042 ; ARBRE §3.5, §3.6 (patience infinie avant la 1re embauche,
-- puis 60 s) ; DEC-046 (Léa). Contrat : ClientContract.CounterAttributes (Model Station/Counter_<Post>).
-- Règles :
-- - Intention seulement : Activate envoie CounterServe(post) par le rappel `send` ; le serveur décide de tout (tapis,
--   client présent, prix, Fête). Personne au comptoir : rien n'est envoyé, aucun son (REFONTE §6 bis).
-- - Une pression = un client. Retour à la réponse du serveur : pièce en arc vers le solde, « +5,00 € » en Or, son de
--   caisse dont la hauteur monte un peu si l'on enchaîne vite, petite vibration.
-- - Patience : anneau animé par UN Tween à chaque changement d'attribut (aucune boucle par image) ; 0 = infinie
--   (barre pleine, fixe). Joueur loin et poste sans employé : la bulle passe en « … ».
-- - Lecture du tapis 5 fois par seconde (distance horizontale au repère MatX / MatZ). Zone d'encaissement élargie et
--   invisible, côté joueur (UI/ServeZoneRules, test PS5 du 2026-12-12) : environ 8,5 studs autour du tapis.
-- - Employés (ProgressEvent « Coin », 2026-12-07) : petite pièce MUETTE depuis le comptoir (relecture ui-ux constat 9 :
--   leur montant est cumulé au solde, un « +x € » au plus toutes les 3 s, RefonteHud) ; l'encaissement du joueur garde
--   son « +5,00 € » immédiat.
-- - Règle n° 9 de l'audit des débuts (2026-12-12, UI/GainFx) : encaisser = volée de 3 à 6 pièces ; les pièces de Léa
--   sont regroupées avec la part automatique des clients (au plus une petite pièce toutes les 1,75 s).
-- - Bulle mise à l'échelle de l'écran (constat 12, Components.worldScale) : lisible sur une télé 1080p.
-- - Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 5) : bulle en papier bordé de cuir, prix en
--   chiffres d'imprimerie à l'encre, file « +4 » en pastille de cuir couleur fil, patience sur rail de papier (vert
--   sapin infinie, or qui se vide sinon). L'invite « [Carré] Encaisser » est celle du HUD (UI/RefonteHud, lot 2).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WelcomeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("WelcomeRules"))
local AutoServeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AutoServeRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local ServeZoneRules = require(script.Parent:WaitForChild("ServeZoneRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.Refonte
local make = Components.make

local TICK = 0.2
local AWAY_DISTANCE = 45 -- studs : au-delà, la bulle passe en « … » (poste sans employé)
local CHAIN_SECONDS = 1.5 -- encaissements enchaînés : la hauteur du son monte
local CHAIN_STEP = 0.03
local CHAIN_MAX = 8
local FOLDER_NAME = "MET_RefonteClient"
local BUBBLE_SIZE = Vector2.new(200, 84) -- pixels de référence 720 (mis à l'échelle de l'écran, constat 12)

export type Deps = {
	send: (name: string, ...any) -> boolean,
	isBlocked: () -> boolean,
	hud: any?, -- RefonteHud : FlyCoin, Explain, BalanceGui, Toast
	getUiScalePreference: (() -> number)?, -- réglage « Taille de l'interface » (bulles flottantes)
}

-- `onMat` : debout sur le tapis (l'invite « Encaisser » passe alors avant tout, même sans client) ; sinon le joueur est
-- dans la zone d'encaissement élargie (UI/ServeZoneRules, test PS5 du 2026-12-12).
export type Offer = { post: string, ready: boolean, position: Vector3, staffed: boolean, onMat: boolean }

type BubbleView = {
	anchor: Part,
	gui: BillboardGui,
	content: Frame,
	icon: Frame,
	price: TextLabel,
	queue: TextLabel,
	fill: Frame,
	shown: string,
	patienceKey: string,
}

local CounterPrompt = {}

local deps: Deps
local started = false
local bubbles: { [string]: BubbleView } = {}
local positions: { [string]: Vector3 } = {}
local offer: Offer? = nil
local inZone: { [string]: boolean } = {} -- zone d'encaissement : dedans au tick précédent (hystérésis)
local chain = 0
local lastServe = 0
local bubbleScale = 1

local function clientFolder(): Folder
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	return created
end

local function createBubble(post: string, position: Vector3): BubbleView
	local anchor = Instance.new("Part")
	anchor.Name = "CounterAnchor_" .. post
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(position)
	anchor.Parent = clientFolder()
	local gui = make("BillboardGui", {
		Name = "Bubble",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 160,
		Size = UDim2.fromOffset(BUBBLE_SIZE.X * bubbleScale, BUBBLE_SIZE.Y * bubbleScale),
		StudsOffsetWorldSpace = Vector3.new(0, 10, 0),
		Enabled = false,
	}, anchor) :: BillboardGui
	-- Cadre dessiné en pixels de référence, mis à l'échelle de l'écran par un UIScale (Components.scaleBillboard).
	local content = make("Frame", {
		Name = "Content",
		Size = UDim2.fromOffset(BUBBLE_SIZE.X, BUBBLE_SIZE.Y),
		BackgroundTransparency = 1,
	}, gui) :: Frame
	Components.scaleBillboard(gui, content, BUBBLE_SIZE, bubbleScale)
	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.new(1, 0, 0, 70),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
	}, content) :: Frame
	Components.corner(panel, 0.3)
	Components.stroke(panel, K.LeatherDark, 2, "Outline")
	local icon = Icons.Make(panel, "Pass", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(46, 46) })
	local price = Components.label(panel, {
		Name = "Price",
		Position = UDim2.fromOffset(62, 6),
		Size = UDim2.fromOffset(100, 50),
		FontFace = F.Numbers,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 32)
	local queue = Components.label(panel, {
		Name = "Queue",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(38, 24),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0,
		FontFace = F.BodyBold,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 18)
	Components.corner(queue, 0.4)
	local track = make("Frame", {
		Name = "Patience",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(0.84, 0, 0, 7),
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, panel) :: Frame
	Components.corner(track, 0.5)
	Components.stroke(track, K.LeatherDark, CarnetTheme.Strokes.Track, "Edge")
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = K.LevelFill,
		BorderSizePixel = 0,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	-- Petite pointe de bulle, vers le client.
	local tip = make("Frame", {
		Name = "Tip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(16, 16),
		Rotation = 45,
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, content)
	tip.ZIndex = 0
	return {
		anchor = anchor,
		gui = gui,
		content = content,
		icon = icon,
		price = price,
		queue = queue,
		fill = fill,
		shown = "",
		patienceKey = "",
	}
end

-- Patience : un Tween de la part restante jusqu'à 0 (relancé seulement si FrontAt ou la patience changent).
local function animatePatience(view: BubbleView, counter: RefonteView.CounterInfo)
	local key = `{counter.frontAt}|{counter.patience}`
	if key == view.patienceKey then
		return
	end
	view.patienceKey = key
	if counter.patience <= 0 or counter.frontAt <= 0 then
		view.fill.Size = UDim2.fromScale(1, 1)
		view.fill.BackgroundColor3 = K.LevelFill
		return
	end
	local left = math.max(0, counter.patience - (RefonteView.ServerNow() - counter.frontAt))
	view.fill.Size = UDim2.fromScale(left / counter.patience, 1)
	view.fill.BackgroundColor3 = K.RepFill
	if left > 0 and not Components.reducedMotion() then
		TweenService:Create(view.fill, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
			:Play()
	end
end

local function render(view: BubbleView, counter: RefonteView.CounterInfo, away: boolean, blocked: boolean)
	local hasClient = counter.frontAt > 0 and counter.frontWant ~= ""
	view.gui.Enabled = hasClient and not blocked
	if not hasClient then
		view.patienceKey = ""
		return
	end
	local waiting = counter.queueLength - 1
	local key = `{counter.frontWant}|{counter.frontPrice}|{waiting}|{away}`
	if key ~= view.shown then
		view.shown = key
		Icons.Set(view.icon, counter.frontWant)
		view.price.Text = if away then S.Counter.Away else RefonteView.MoneyShort(counter.frontPrice)
		view.queue.Visible = waiting > 0
		view.queue.Text = Strings.Fill(S.Counter.Queue, { n = waiting })
	end
	animatePatience(view, counter)
end

local function step()
	local blocked = deps.isBlocked()
	local feet = RefonteView.CharacterPosition()
	local scale = Components.worldScale(deps.getUiScalePreference)
	if math.abs(scale - bubbleScale) >= 0.01 then
		bubbleScale = scale
		for _, view in bubbles do
			Components.scaleBillboard(view.gui, view.content, BUBBLE_SIZE, scale)
		end
	end
	local seen: { [string]: boolean } = {}
	local best: Offer? = nil
	for _, counter in RefonteView.Counters() do
		seen[counter.post] = true
		positions[counter.post] = counter.position
		local view = bubbles[counter.post]
		if view == nil then
			view = createBubble(counter.post, counter.position)
			bubbles[counter.post] = view
		else
			view.anchor.CFrame = CFrame.new(counter.position)
		end
		local distance = if feet then RefonteView.Flat(feet, counter.position) else math.huge
		render(view, counter, not counter.staffed and distance > AWAY_DISTANCE, blocked)
		-- Zone d'encaissement invisible autour de la caisse, côté joueur (test PS5 du créateur, 2026-12-12 : « pas
		-- seulement debout sur la palette ») : UI/ServeZoneRules (8,5 studs, 10 pour en sortir ; le serveur accepte 12,5).
		local mat = counter.mat or counter.position
		local inside = feet ~= nil
			and not blocked
			and ServeZoneRules.Inside(feet, mat, counter.mat and counter.position, inZone[counter.post] == true)
		inZone[counter.post] = inside
		if inside and feet and best == nil then
			best = {
				post = counter.post,
				ready = counter.frontAt > 0,
				position = counter.position,
				staffed = counter.staffed,
				onMat = ServeZoneRules.OnMat(feet, mat),
			}
		end
	end
	for post, view in bubbles do
		if not seen[post] then
			view.anchor:Destroy()
			bubbles[post] = nil
			inZone[post] = nil
		end
	end
	offer = best
end

-- ===== API =====

function CounterPrompt.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	-- Invite au-dessus du guichet (UI/WorldPrompt, 2026-12-10) : elle ne se pose jamais sur la bulle d'un client (elle
	-- repasse en bas de l'écran si elles se toucheraient). Même repère que AbsolutePosition (WorldToScreenPoint).
	WorldPrompt.AddObstacle(function(minPoint: Vector2, maxPoint: Vector2, margin: number): boolean
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return false
		end
		for _, view in bubbles do
			if view.gui.Enabled and view.anchor.Parent then
				local point, visible = camera:WorldToScreenPoint(view.anchor.Position + view.gui.StudsOffsetWorldSpace)
				if visible and point.Z > 0 then
					local half = Vector2.new(view.gui.Size.X.Offset, view.gui.Size.Y.Offset) / 2
					local center = Vector2.new(point.X, point.Y)
					local a, b = center - half, center + half
					if
						maxPoint.X > a.X - margin
						and minPoint.X < b.X + margin
						and maxPoint.Y > a.Y - margin
						and minPoint.Y < b.Y + margin
					then
						return true
					end
				end
			end
		end
		return false
	end)
	task.spawn(function()
		while started do
			local ok, err = pcall(step)
			if not ok then
				warn(`[CounterPrompt] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- Tapis de service sous les pieds (priorité la plus haute de l'invite), nil sinon.
function CounterPrompt.GetOffer(): Offer?
	return offer
end

-- Carré sur le tapis : un client servi. Personne au comptoir : rien, aucun son.
function CounterPrompt.Activate()
	local current = offer
	if current == nil then
		return
	end
	-- DEC-190 : hors du guichet, l'appui y place le personnage même sans client (le serveur décide).
	local docking = AutoServeRules.Enabled and RefonteView.Bool(ClientContract.PlayerAttributes.AtCounter) ~= true
	if not current.ready and not docking then
		return
	end
	if not deps.send("CounterServe", current.post) then
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
end

-- Comptoir `post` à l'écran (pixels AbsolutePosition, au-dessus du comptoir), nil s'il est inconnu ou hors de l'écran.
-- Sert aussi de départ aux petites pièces automatiques (UI/Refonte -> RefonteHud.SetTrickleOrigin, DEC-163).
function CounterPrompt.ScreenPoint(post: string?): Vector2?
	local position = if post then positions[post] else nil
	local camera = Workspace.CurrentCamera
	if position == nil or camera == nil then
		return nil
	end
	local point, onScreen = camera:WorldToViewportPoint(position + Vector3.new(0, 4, 0))
	if not onScreen then
		return nil
	end
	return Vector2.new(point.X, point.Y) - GuiService:GetGuiInset()
end

-- Volée de pièces du comptoir `post` vers le solde (UI/GainFx : 3 à 6 pièces, « +5 € », rebond) ; comptoir hors de
-- l'écran : la volée part du joueur. `small` : argent d'un employé : le comptoir devient le départ de la prochaine
-- petite pièce automatique (regroupée, muette ; hors de l'écran : départ par défaut).
local function flyFromCounter(post: string?, cents: number, small: boolean)
	local from = CounterPrompt.ScreenPoint(post)
	if small then
		if from then
			Components.call(deps.hud, "FlyCoin", from, cents, true)
		end
	elseif from then
		Components.call(deps.hud, "FlyCoin", from, cents, false) -- son de pièce : la caisse a sonné à l'appui (Serve)
	else
		Components.call(deps.hud, "CoinBurst", nil, cents)
	end
end

-- Réponse du serveur à CounterServe (seulement quand un client a été servi).
function CounterPrompt.OnResult(result: any)
	if not result.ok then
		return -- refus silencieux : l'appui trop tôt ne fait rien (REFONTE §6 bis)
	end
	local now = os.clock()
	chain = if now - lastServe <= CHAIN_SECONDS then math.min(chain + 1, CHAIN_MAX) else 0
	lastServe = now
	local paid = if typeof(result.paid) == "number" and result.paid == result.paid then result.paid else 0
	Feedback.Play("Serve", { pitch = 1 + chain * CHAIN_STEP })
	-- DEC-110 B : un client toutes les 2,5 s à la main ; l'anneau de l'invite montre quand le suivant sera servi (un
	-- appui pendant ce temps est gardé par le serveur, jamais perdu).
	Components.call(deps.hud, "ServeRing", WelcomeRules.HandServeSeconds)
	local post = if typeof(result.post) == "string" then result.post else nil
	if paid > 0 then
		flyFromCounter(post, paid, false)
	end
end

-- ProgressEvent « Coin » du serveur (argent encaissé par les employés, regroupé ≈ 1 fois par seconde) : petite pièce
-- depuis le comptoir. Affichage seulement : le solde vient de l'attribut Cents posé par le serveur.
function CounterPrompt.StaffCoin(post: string?, cents: number)
	if cents ~= cents or cents <= 0 or cents == math.huge then
		return
	end
	flyFromCounter(post, cents, true)
end

return CounterPrompt
