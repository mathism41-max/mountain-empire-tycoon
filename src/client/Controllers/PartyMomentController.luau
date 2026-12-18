--!strict
-- PartyMomentController : le moment « Fête ×2 » (lancement, ambiance, compte à rebours, total à la fin), d'après docs/design/SCENARIO_FETE_X2.md. Affichage seulement : rien n'est envoyé au serveur. Propriétaire : lead-luau-developer.
--
-- - Drapeau Features.PartyMoment (essai Studio : attribut MET_DebugParty du joueur).
-- - Lancement : la fin de la Fête (attribut PartyEndsAt) passe de 0 à une heure future. On attend un joueur libre (ni
--   fenêtre, ni cinématique, ni coffre) ; plus de 20 s d'attente ou 2e Fête de la session : version de 2 s. Temps ajouté
--   pendant une Fête : le badge rebondit et « +3:00 » monte. Reconnexion : ambiance seulement.
-- - Caméra jamais touchée (réponse A du créateur). Musique : aucune (à lui faire écouter d'abord).
-- - Son : BoostOn seul, à l'impact (déjà validé) ; fin : BoostOff (déjà joué par UI/Refonte).
-- - Confort : flashs réduits = fondu et pas d'éclat ; mouvements réduits = ni rebond, ni sauts, ni confettis.
-- - Confettis : 60 papiers au plus (Parts locales réutilisées), détruits à la fin de la Fête.
-- - Vague de guirlandes : à poser avec la nouvelle vallée (§6 point 7).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local PartyMoment = require(Shared:WaitForChild("Config"):WaitForChild("PartyMoment"))
local PartyMomentRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PartyMomentRules"))

local Client = script.Parent.Parent
local UI = Client:WaitForChild("UI")
local CarnetTheme = require(UI:WaitForChild("CarnetTheme"))
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local IncomeLine = require(UI:WaitForChild("IncomeLine"))
local Motion = require(UI:WaitForChild("Motion"))
local RefonteHud = require(UI:WaitForChild("RefonteHud"))
local Spotlight = require(UI:WaitForChild("Spotlight"))
local Strings = require(UI:WaitForChild("Strings"))
local ArenaLight = require(Client:WaitForChild("ChestArena"):WaitForChild("ArenaLight"))
local PartyState = require(Client:WaitForChild("World"):WaitForChild("PartyState"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local MusicController = require(script.Parent:WaitForChild("MusicController"))

local ATTR = ClientContract.PlayerAttributes
local K = CarnetTheme.Colors
local T = Strings.PartyMoment
local make = Components.make

local WARM = Color3.fromHex("FFF1DA")
local GLOW = Color3.fromHex("FFC56B")
local WHITE = Color3.new(1, 1, 1)
local PAPERS = 60
local JET = 30 -- papiers par pilier
local PAPER_SECONDS = 3.8
local GRAVITY = 16
local FREE_SECONDS = 0.8
local EARNED_WAIT = 60
local PAPER_COLORS = { K.Gold, K.LevelFillLight, Color3.fromHex("E2574C"), Color3.fromHex("6FB7E8"), K.PaperLight }
local BOOM = { { motor = "Large", intensity = 0.8, ms = 150 } }
local SMALL = { { motor = "Small", intensity = 0.4, ms = 60 } }

type Paper = {
	part: Part,
	from: Vector3,
	velocity: Vector3,
	spin: Vector3,
	at: number,
	live: boolean,
}

local player = Players.LocalPlayer
local lastEnd: number? = nil
local pendingAt: number? = nil -- lancement demandé, pas encore joué
local played = false
local grade: ColorCorrectionEffect? = nil
local glow: PointLight? = nil
local screen: Components.ScaledScreen? = nil
local title: TextLabel? = nil
local titleScale: UIScale? = nil
local papers: { Paper } = {}
local folder: Folder? = nil
local nextConfetti = 0
local freeSince = 0
local fired: { [string]: boolean } = {}

local PartyMomentController = {}

local function calm(): boolean
	return Motion.IsCalm()
end

local function canPlay(): boolean
	return HeritageBoltController.IsFree()
		and not ArenaLight.IsHolding()
		and not RefonteHud.IsHidden()
		and not Spotlight.IsOpen()
end

-- ===== Titre =====

local function ensureTitle(): (TextLabel, UIScale)
	if title and titleScale then
		return title, titleScale
	end
	local scaled = Components.scaledScreen(player:WaitForChild("PlayerGui"), "MET_PartyMoment", 17, function(): number
		return 1
	end)
	screen = scaled
	scaled.gui.Enabled = true
	local label = make("TextLabel", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(900, 170),
		BackgroundTransparency = 1,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = 100,
		TextColor3 = K.Gold,
		Text = T.Title,
		Visible = false,
	}, scaled.root) :: TextLabel
	make("UIStroke", { Name = "Edge", Color = K.LeatherDark, Thickness = 7 }, label)
	local scale = make("UIScale", { Name = "Pop", Scale = 1 }, label) :: UIScale
	title, titleScale = label, scale
	return label, scale
end

local function badgeCenter(): Vector2?
	local line = IncomeLine.Gui() or RefonteHud.BalanceGui()
	local scaled = screen
	if line == nil or scaled == nil or line.AbsoluteSize.X <= 0 then
		return nil
	end
	local center = line.AbsolutePosition + Vector2.new(line.AbsoluteSize.X, line.AbsoluteSize.Y / 2)
	return Motion.ToLocal(center, scaled.root.AbsolutePosition, scaled.scale.Scale)
end

local function drawTitle(plan: PartyMomentRules.Plan, t: number)
	local label, scale = ensureTitle()
	local visible = t >= plan.boomAt and t < plan.badgeAt
	label.Visible = visible
	local scaled = screen
	if not visible or scaled == nil then
		return
	end
	local size = scaled.root.AbsoluteSize / math.max(scaled.scale.Scale, 0.01)
	local from = Vector2.new(size.X / 2, size.Y * 0.36)
	local k = math.clamp((t - plan.shrinkAt) / (plan.badgeAt - plan.shrinkAt), 0, 1)
	k = k * k * (3 - 2 * k)
	local goal = badgeCenter() or Vector2.new(size.X / 2, 60)
	local quiet = calm()
	local at = if quiet then from else from:Lerp(goal, k)
	label.Position = UDim2.fromOffset(at.X, at.Y)
	scale.Scale = PartyMomentRules.TitleScale(plan, t, quiet) * (if quiet then 1 else 1 - 0.8 * k)
	label.TextTransparency = if quiet then k else 0
	local edge = label:FindFirstChild("Edge") :: UIStroke?
	if edge then
		edge.Transparency = label.TextTransparency
	end
end

-- « +3:00 » qui s'efface à côté du badge.
local function showAdded(seconds: number)
	ensureTitle()
	local scaled, at = screen, badgeCenter()
	if scaled == nil or at == nil or seconds < 1 then
		return
	end
	local whole = math.floor(seconds + 0.5)
	local label = make("TextLabel", {
		Name = "Added",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(at.X + 60, at.Y + 34),
		Size = UDim2.fromOffset(200, 44),
		BackgroundTransparency = 1,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = 34,
		TextColor3 = K.Gold,
		Text = Strings.Fill(T.Added, { time = string.format("%d:%02d", whole // 60, whole % 60) }),
	}, scaled.root) :: TextLabel
	make("UIStroke", { Color = K.LeatherDark, Thickness = 3 }, label)
	task.delay(1.4, function()
		Components.tween(label, 0.5, { TextTransparency = 1 })
		task.wait(0.5)
		label:Destroy()
	end)
	IncomeLine.BounceBadge()
end

-- Fin : « La Fête t'a rapporté 12 400 € » sous la plaque d'argent, dès que le joueur est libre (60 s au plus).
local function showEarned(cents: number)
	local asked = os.clock()
	while not canPlay() do
		if os.clock() - asked > EARNED_WAIT then
			return
		end
		task.wait(0.25)
	end
	ensureTitle()
	local scaled = screen
	if scaled == nil then
		return
	end
	local label = make("TextLabel", {
		Name = "Earned",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(1000, 70),
		BackgroundTransparency = 1,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = 46,
		TextColor3 = K.Gold,
		Text = Strings.Fill(T.Earned, { amount = Format.Money(cents) }),
	}, scaled.root) :: TextLabel
	local edge = make("UIStroke", { Color = K.LeatherDark, Thickness = 4 }, label)
	if not calm() then
		local pop = make("UIScale", { Scale = 0.7 }, label)
		Components.tween(pop, 0.25, { Scale = 1 })
	end
	task.wait(3.5)
	Components.tween(label, 0.5, { TextTransparency = 1 })
	Components.tween(edge, 0.5, { Transparency = 1 })
	task.wait(0.55)
	label:Destroy()
end

-- ===== Confettis en papier =====

local function ensurePapers()
	if #papers > 0 then
		return
	end
	local container = Instance.new("Folder")
	container.Name = "MET_PartyConfetti"
	container.Parent = Workspace
	folder = container
	for index = 1, PAPERS do
		local part = Instance.new("Part")
		part.Name = "Paper"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = PAPER_COLORS[(index - 1) % #PAPER_COLORS + 1]
		part.Size = if index % 3 == 0 then Vector3.new(0.4, 0.06, 1.1) else Vector3.new(0.75, 0.06, 0.75)
		papers[index] =
			{ part = part, from = Vector3.zero, velocity = Vector3.zero, spin = Vector3.zero, at = 0, live = false }
	end
end

local function clearPapers()
	for _, paper in papers do
		paper.part:Destroy()
	end
	table.clear(papers)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- Haut des deux piliers de l'arche du joueur.
local function pillars(): (Vector3?, Vector3?)
	local station = HeritageBoltController.GetStation()
	local sign = if station then station:FindFirstChild("WelcomeSign") else nil
	if sign == nil or not sign:IsA("Model") then
		return nil, nil
	end
	local frame, size = sign:GetBoundingBox()
	local side = if size.X >= size.Z then frame.RightVector * (size.X * 0.28) else frame.LookVector * (size.Z * 0.28)
	local top = frame.Position - Vector3.yAxis * (size.Y * 0.1)
	return top - side, top + side
end

local function burst(count: number)
	if calm() or Feedback.VisualOptions().visualEffects == "Off" then
		return
	end
	local a, b = pillars()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if a == nil or b == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local middle = (a + b) / 2
	if (root.Position - middle).Magnitude > PartyMomentRules.ConfettiStuds then
		return
	end
	ensurePapers()
	-- Les jets partent devant l'arche, du côté du joueur : jamais cachés par la charpente.
	local toward = (root.Position - middle) * Vector3.new(1, 0, 1)
	toward = if toward.Magnitude > 1 then toward.Unit else Vector3.zAxis
	local now = os.clock()
	local left = count * 2
	for index, paper in papers do
		if left <= 0 then
			break
		end
		if not paper.live then
			local from = (if left % 2 == 0 then a else b) + toward * 7
			local inward = (middle - from) * Vector3.new(1, 0, 1)
			local dir = if inward.Magnitude > 0.1 then inward.Unit else Vector3.zero
			paper.from = from
			paper.velocity = Vector3.new(math.random() * 16 - 8, 12 + math.random() * 16, math.random() * 16 - 8)
				+ dir * (4 + math.random() * 30)
				+ toward * (6 + math.random() * 26)
			paper.spin = Vector3.new(math.random() * 9 - 4.5, math.random() * 6 - 3, math.random() * 9 - 4.5)
			paper.at = now + (index % 6) * 0.02
			paper.live = true
			left -= 1
		end
	end
end

local function stepPapers(now: number)
	for _, paper in papers do
		if not paper.live then
			continue
		end
		local t = now - paper.at
		if t > PAPER_SECONDS then
			paper.live = false
			paper.part.Parent = nil
		elseif t >= 0 then
			-- Papier : freiné vite, puis chute lente qui ondule.
			local slowed = (1 - math.exp(-2.2 * t)) / 2.2
			local fall = GRAVITY * (t - slowed) / 2.2
			local sway = math.sin(t * 5 + paper.spin.X) * 0.35 * math.min(t, 1)
			local at = paper.from + paper.velocity * slowed + Vector3.new(sway, -fall, sway)
			paper.part.CFrame = CFrame.new(at) * CFrame.Angles(paper.spin.X * t, paper.spin.Y * t, paper.spin.Z * t)
			paper.part.Transparency = math.clamp((t - PAPER_SECONDS + 0.5) / 0.5, 0, 1)
			if paper.part.Parent == nil then
				paper.part.Parent = folder
			end
		end
	end
end

-- ===== Lumière =====

local function setLight(dim: number, warm: number, flash: number)
	local effect = grade
	if effect == nil then
		effect = make("ColorCorrectionEffect", { Name = "MET_PartyGrade" }, Lighting) :: ColorCorrectionEffect
		grade = effect
	end
	local grading = effect :: ColorCorrectionEffect
	grading.Enabled = not ArenaLight.IsHolding() and not CinematicController.IsPlaying()
	grading.Brightness = dim + 0.015 * warm
	grading.Saturation = 0.06 * warm
	grading.TintColor = WHITE:Lerp(WARM, warm)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if flash > 0 and root and root:IsA("BasePart") then
		local light = glow
		if light == nil or light.Parent ~= root then
			light = make("PointLight", { Name = "MET_PartyGlow", Color = GLOW, Range = 45, Shadows = false }, root)
			glow = light
		end
		(light :: PointLight).Brightness = flash
	elseif glow then
		glow:Destroy()
		glow = nil
	end
end

local function clearLight()
	if grade then
		grade:Destroy()
		grade = nil
	end
	if glow then
		glow:Destroy()
		glow = nil
	end
end

-- ===== Déroulé =====

local function once(key: string, reached: boolean, run: () -> ())
	if reached and not fired[key] then
		fired[key] = true
		run()
	end
end

local function finishLaunch()
	PartyState.plan = nil
	PartyState.holdBadge = false
	pendingAt = nil
	if title then
		title.Visible = false
	end
end

local function stepLaunch(plan: PartyMomentRules.Plan, t: number, soft: boolean)
	drawTitle(plan, t)
	once("boom", t >= plan.boomAt, function()
		Feedback.PlayTone("BoostOn", 0.8, nil, "Effects")
		MusicController.PlayParty(PartyMoment.Music)
		Feedback.PlayPulses(BOOM)
	end)
	once("confetti", plan.confettiAt >= 0 and t >= plan.confettiAt, function()
		burst(JET)
	end)
	once("badge", t >= plan.badgeAt, function()
		PartyState.holdBadge = false
		IncomeLine.RefreshBadge()
		Feedback.PlayPulses(SMALL)
	end)
	local since = t - plan.boomAt
	local flash = if soft or since < 0 then 0 else 1.5 * math.exp(-2.4 * since)
	setLight(
		PartyMomentRules.Dim(plan, t, soft),
		PartyMomentRules.Warm(plan, t, soft),
		if flash > 0.05 then flash else 0
	)
	if t >= plan.endAt then
		finishLaunch()
	end
end

local function step()
	local now = os.clock()
	if #papers > 0 then
		stepPapers(now)
	end
	if not PartyState.IsActive() then
		MusicController.StopParty()
		if grade then
			clearLight()
			finishLaunch()
			task.delay(PAPER_SECONDS, function()
				if not PartyState.IsActive() then
					clearPapers()
				end
			end)
		elseif pendingAt then
			finishLaunch()
		end
		return
	end
	local soft = Feedback.VisualOptions().reduceFlashes
	local asked = pendingAt
	if asked and PartyState.plan == nil and not canPlay() then
		freeSince = now -- une fenêtre peut en suivre une autre : le moment attend une vraie pause
	elseif asked and PartyState.plan == nil and now - freeSince >= FREE_SECONDS then
		table.clear(fired)
		PartyState.plan = PartyMomentRules.PlanFor(played, now - asked)
		PartyState.startedAt = now
		played = true
		pendingAt = nil
		MusicController.PrepareParty(PartyMoment.Music)
		nextConfetti = now + PartyMomentRules.ConfettiSeconds
	end
	local plan = PartyState.plan
	if plan then
		stepLaunch(plan, now - PartyState.startedAt, soft)
		return
	end
	if pendingAt then
		return -- l'ambiance commence avec le lancement
	end
	setLight(0, 1, 0)
	MusicController.PlayParty(PartyMoment.Music) -- reconnexion pendant une Fête : sans lancement
	if now >= nextConfetti then
		nextConfetti = now + PartyMomentRules.ConfettiSeconds
		if canPlay() then
			burst(4)
		end
	end
end

local function onChanged()
	local value = player:GetAttribute(ATTR.PartyEndsAt)
	local before = lastEnd
	lastEnd = if typeof(value) == "number" then value else nil
	if not PartyState.IsOn() then
		return
	end
	local change = PartyMomentRules.Change(before, value, Workspace:GetServerTimeNow())
	if change == "Launch" then
		pendingAt = os.clock()
		PartyState.holdBadge = true
		IncomeLine.RefreshBadge()
	elseif change == "Extend" and pendingAt == nil and PartyState.plan == nil then
		showAdded((value :: number) - (before :: number))
	end
end

function PartyMomentController.Init() end

function PartyMomentController.Start()
	PartyState.showEarned = function(cents: number)
		task.spawn(showEarned, cents)
	end
	onChanged()
	player:GetAttributeChangedSignal(ATTR.PartyEndsAt):Connect(onChanged)
	local failed = false
	RunService.Heartbeat:Connect(function()
		if failed then
			return
		end
		local ok, err = pcall(step)
		if not ok then
			failed = true
			warn(`[PartyMoment] {err}`)
			clearLight()
			clearPapers()
			finishLaunch()
			MusicController.StopParty()
		end
	end)
end

return PartyMomentController
