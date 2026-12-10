--!strict
-- SignatureUi : gestes des signatures B du lot 1 de l'arbre v2 : cloche du car d'Émile (ACC_SB, anneau de recharge) et levier de l'Heure de pointe (REM_SB, état et chrono), invite « [Carré] Sonner la cloche / Tirer le levier » près des objets, refus clairs, cartes d'arrivée par groupes, toasts « Nocturne ! », « Marcel a tiré le levier », « Game changer disponible ! », panneau des files partagées. Propriétaire : ui-ux.
-- Spécification : docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3 bis, §7.1 ; docs/ui/ARBRE_V2_UI.md §4.
-- Contrat (Lead Luau, ClientContract) : attributs du joueur BellReadyAt, BellArrivesAt, BellRegrouping, LeverEndsAt,
-- LeverReadyAt, LeverBy, NightSkiing, LiftWaitTBar, LiftWaitChair (heure serveur : workspace:GetServerTimeNow()) ;
-- Remote SignatureUse("Bell" | "Lever") ; ActionResult « SignatureUse » (use, endsAt ; refus NotLoaded, NotOwner,
-- Locked, Unavailable, Busy, NotReady) ; ProgressEvent « Group » (count, vehicle).
-- Règles :
-- - Intentions seulement (`send`) ; l'état affiché vient des attributs (SkillSheetRules.Bell / Lever, règles pures).
-- - Médaillons Carnet (cuir, laiton, papier) dans la colonne droite, sous les boosts ; cachés tant que la signature
--   n'est pas acquise. Anneau de 20 grains de laiton : recharge de la cloche, repos du levier, temps restant de l'Heure
--   de pointe. Jamais la couleur seule : étiquette « PRÊTE » / « 7:42 » / « POINTE 0:47 » + pastille « ! » si prêt.
-- - Toucher ou cliquer le médaillon = le geste (comme Carré près de l'objet). Aucun élément sélectionnable.
-- - Pas de boucle par image : minuteur à 4 Hz.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local HudLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("HudLayout"))
local SkillVisuals = require(Shared:WaitForChild("Config"):WaitForChild("SkillVisuals"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SkillSheetRules = require(script.Parent:WaitForChild("SkillSheetRules"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TreeMoments = require(script.Parent:WaitForChild("TreeMoments"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local ATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SkillObjectAttributes
local SIG = Strings.Refonte.Tree.Signatures
local GROUPS = Strings.Refonte.Tree.Groups
local make = Components.make

local DISPLAY_ORDER = 7 -- même plan que le HUD de la refonte
local MEDALLION = 64
local RING_DOTS = 20
local OFFER_STUDS = 9 -- invite à moins de 9 studs de la cloche ou du levier
local TICK = 0.25
local SEND_GUARD = 1 -- s entre deux envois du même geste

export type Deps = {
	send: ((name: string, ...any) -> boolean)?,
	hud: any?, -- UI/RefonteHud (Refuse, Info)
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

-- `model` : la cloche ou le levier (invite au-dessus de l'objet, UI/WorldPrompt, 2026-12-10).
export type Offer = { use: "Bell" | "Lever", verb: string, ready: boolean, detail: string?, model: Model? }

type Widget = {
	medallion: CarnetKit.Medallion,
	dots: { Frame },
}

local player = Players.LocalPlayer

local SignatureUi = {}

local deps: Deps = {}
local started = false
local screen: any = nil
local bell: Widget
local lever: Widget
local queuesLabel: TextLabel
local lastSent: { [string]: number } = {}
local lastLevel = 0
local lastNight = false
local lastLeverEnds = 0
local lastLeverState = "Locked"

-- Modèles de l'Art des deux gestes (Config/SkillVisuals) : la cloche du guichet, le levier rouge.
local BELL_MODEL = (function(): string
	for _, visual in SkillVisuals.Visuals.ACC_SB or {} do
		if string.find(visual.model, "Cloche", 1, true) then
			return visual.model
		end
	end
	return "MET_Skill_ACCSB_ClocheGuichet"
end)()
local LEVER_MODEL = (function(): string
	for _, visual in SkillVisuals.Visuals.REM_SB or {} do
		if visual.shape == "Lever" then
			return visual.model
		end
	end
	return "MET_Skill_REMSB_LevierRouge"
end)()

-- ===== Lecture de l'état =====

local function owned(id: string): boolean
	return RefonteView.Skills()[id] == true
end

local function bellView(): SkillSheetRules.BellView
	return SkillSheetRules.Bell(
		owned("ACC_SB"),
		player:GetAttribute(ATTR.BellReadyAt),
		player:GetAttribute(ATTR.BellArrivesAt),
		player:GetAttribute(ATTR.BellRegrouping),
		RefonteView.ServerNow()
	)
end

local function leverView(): SkillSheetRules.LeverView
	return SkillSheetRules.Lever(
		owned("REM_SB"),
		player:GetAttribute(ATTR.LeverEndsAt),
		player:GetAttribute(ATTR.LeverReadyAt),
		player:GetAttribute(ATTR.LeverBy),
		RefonteView.ServerNow()
	)
end

local function refuse(text: string)
	Feedback.Play("Refuse")
	if deps.hud and typeof(deps.hud.Refuse) == "function" then
		deps.hud.Refuse(text)
	else
		Notices.Toast(text, { immediate = true, tone = "error" })
	end
end

-- ===== Geste =====

-- Envoie le geste (cloche ou levier) ; refus local immédiat si l'état dit déjà non (le serveur décide quand même).
function SignatureUi.Use(use: "Bell" | "Lever")
	local now = os.clock()
	if now - (lastSent[use] or -math.huge) < SEND_GUARD then
		return
	end
	if use == "Bell" then
		local view = bellView()
		if view.state == "Locked" then
			return refuse(SkillSheetRules.RefusalText(use, "Locked"))
		elseif view.state == "Coming" then
			return refuse(SkillSheetRules.RefusalText(use, "Busy"))
		elseif view.state == "Cooldown" then
			return refuse(SkillSheetRules.RefusalText(use, "NotReady", view.left))
		elseif view.state == "Regrouping" then
			return refuse(SkillSheetRules.RefusalText(use, "NotReady", 0))
		end
	else
		local view = leverView()
		if view.state == "Locked" then
			return refuse(SkillSheetRules.RefusalText(use, "Locked"))
		elseif view.state == "Active" then
			return refuse(SkillSheetRules.RefusalText(use, "Busy"))
		elseif view.state == "Rest" then
			return refuse(SkillSheetRules.RefusalText(use, "NotReady", view.left))
		end
	end
	lastSent[use] = now
	local send = deps.send
	if send == nil or not send("SignatureUse", use) then
		refuse(Strings.Errors.Unavailable)
	end
end

-- ===== Médaillons et anneau de recharge =====

local function widget(parent: Instance, key: string, iconKey: string, label: string, x: number, y: number): Widget
	local medallion = CarnetKit.Medallion(parent, key, iconKey, nil, nil, label)
	CarnetKit.SizeMedallion(medallion, MEDALLION)
	medallion.button.AnchorPoint = Vector2.new(1, 0)
	medallion.button.Position = UDim2.new(1, x, 0, y)
	medallion.button.Visible = false
	-- Étiquette alignée à droite sous le médaillon (zone sûre TV).
	medallion.name.AnchorPoint = Vector2.new(1, 0)
	medallion.name.Position = UDim2.new(1, 18, 1, 6)
	medallion.name.Size = UDim2.fromOffset(124, 26)
	local dots: { Frame } = {}
	local radius = MEDALLION / 2 + 6
	for index = 1, RING_DOTS do
		local angle = (index - 1) / RING_DOTS * 2 * math.pi - math.pi / 2
		local dot = make("Frame", {
			Name = `Ring{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(angle) * radius, 0.5, math.sin(angle) * radius),
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = K.PaperShade,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, medallion.button) :: Frame
		Components.corner(dot, 0.5)
		local edge = Components.stroke(dot, K.LeatherDark, 1, "Edge")
		edge.Transparency = 0.2
		table.insert(dots, dot)
	end
	return { medallion = medallion, dots = dots }
end

local function paintRing(w: Widget, share: number, color: Color3)
	local lit = math.floor(math.clamp(share, 0, 1) * RING_DOTS + 0.5)
	for index, dot in w.dots do
		local on = index <= lit
		dot.BackgroundColor3 = if on then color else K.PaperShade
		dot.BackgroundTransparency = if on then 0 else 0.35
	end
end

local function paint(w: Widget, visible: boolean, text: string, share: number, color: Color3, ready: boolean)
	local m = w.medallion
	m.button.Visible = visible
	if not visible then
		return
	end
	m.name.Text = text
	m.name.TextColor3 = if ready then K.ForestInk else K.Ink
	m.dot.Visible = ready
	m.dot.Text = "!"
	for _, child in m.icon:GetDescendants() do
		if child:IsA("TextLabel") then
			child.TextTransparency = if ready then 0 else 0.35
		elseif child:IsA("ImageLabel") then
			child.ImageTransparency = if ready then 0 else 0.35
		end
	end
	paintRing(w, share, color)
end

local function waitText(seconds: number): string
	if seconds >= 90 then
		return Strings.Fill(SIG.WaitLong, { n = math.floor(seconds / 60 + 0.5) })
	end
	return Strings.Fill(SIG.WaitShort, { n = math.max(0, math.floor(seconds + 0.5)) })
end

local function refresh()
	local b = bellView()
	paint(
		bell,
		b.state ~= "Locked",
		SkillSheetRules.BellLabel(b),
		b.share,
		if b.state == "Ready" then K.ForestInk else K.Brass,
		b.state == "Ready"
	)
	local l = leverView()
	paint(
		lever,
		l.state ~= "Locked",
		SkillSheetRules.LeverLabel(l),
		l.share,
		if l.state == "Active" then K.RedInk elseif l.state == "Ready" then K.ForestInk else K.Brass,
		l.state == "Ready"
	)
	-- Heure de pointe : Marcel a tiré le levier (nouvelle fin, LeverBy = "Marcel") ; fin : le levier remonte.
	local ends = RefonteView.Number(ATTR.LeverEndsAt)
	if l.state == "Active" and ends > lastLeverEnds + 0.5 and l.by == "Marcel" then
		Feedback.Play("BoostOn")
		Notices.Toast(Strings.Fill(SIG.MarcelPulled, { seconds = math.ceil(l.left) }), {
			key = "MarcelLever",
			priority = Notices.Priority.Progress,
			kind = "Progress",
			icon = "Marcel",
		})
	elseif lastLeverState == "Active" and l.state == "Rest" then
		Feedback.Play("BoostOff")
		Notices.Toast(SIG.RushOver, { key = "RushOver", priority = Notices.Priority.Info, kind = "Info", maxWait = 6 })
	end
	if ends > 0 then
		lastLeverEnds = math.max(lastLeverEnds, ends)
	end
	lastLeverState = l.state
	-- Files partagées (REM_SA) : attentes estimées des deux remontées, seulement s'il y a un télésiège.
	local tbar = RefonteView.Number(ATTR.LiftWaitTBar)
	local chair = RefonteView.Number(ATTR.LiftWaitChair)
	local showQueues = owned("REM_SA") and chair > 0
	queuesLabel.Visible = showQueues
	if showQueues then
		queuesLabel.Text = Strings.Fill(SIG.SharedQueues, { tbar = waitText(tbar), chair = waitText(chair) })
	end
end

-- ===== Invite près de la cloche ou du levier =====

local function nearestUse(): (("Bell" | "Lever")?, number, Model?)
	local feet = RefonteView.CharacterPosition()
	local station = StationView.Folder()
	local folder = if station then station:FindFirstChild(SkillVisuals.Folder) else nil
	if feet == nil or folder == nil then
		return nil, math.huge, nil
	end
	local best: ("Bell" | "Lever")? = nil
	local bestModel: Model? = nil
	local bestDistance = OFFER_STUDS
	for _, child in folder:GetChildren() do
		local model = child:GetAttribute(SATTR.Model)
		local use: ("Bell" | "Lever")? = if model == BELL_MODEL
			then "Bell"
			elseif model == LEVER_MODEL then "Lever"
			else nil
		if use and child:IsA("Model") then
			local distance = RefonteView.Flat(feet, child:GetPivot().Position)
			if distance <= bestDistance then
				best, bestDistance, bestModel = use, distance, child
			end
		end
	end
	return best, bestDistance, bestModel
end

-- Offre de l'invite contextuelle (UI/Refonte.chooseKind) : nil si aucun geste à portée.
function SignatureUi.GetOffer(): Offer?
	if not started then
		return nil
	end
	local use, _, model = nearestUse()
	if use == "Bell" then
		local view = bellView()
		if view.state == "Locked" then
			return nil
		end
		local ready = view.state == "Ready"
		return {
			use = "Bell",
			verb = SIG.RingBell,
			ready = ready,
			detail = if ready then nil else SkillSheetRules.BellLabel(view),
			model = model,
		}
	elseif use == "Lever" then
		local view = leverView()
		if view.state == "Locked" then
			return nil
		end
		local ready = view.state == "Ready"
		return {
			use = "Lever",
			verb = SIG.PullLever,
			ready = ready,
			detail = if ready then nil else SkillSheetRules.LeverLabel(view),
			model = model,
		}
	end
	return nil
end

function SignatureUi.Activate()
	local offer = SignatureUi.GetOffer()
	if offer then
		SignatureUi.Use(offer.use)
	end
end

-- ===== Réponses et événements =====

-- ActionResult « SignatureUse ».
function SignatureUi.OnResult(result: any)
	if typeof(result) ~= "table" or result.action ~= "SignatureUse" then
		return
	end
	local use = if result.use == "Lever" then "Lever" else "Bell"
	local now = RefonteView.ServerNow()
	if result.ok then
		local endsAt = if typeof(result.endsAt) == "number" then result.endsAt else now
		local seconds = math.max(0, math.ceil(endsAt - now))
		if use == "Bell" then
			Feedback.Play("StationOpen", { gui = bell.medallion.button })
			Notices.Toast(Strings.Fill(SIG.BellSent, { seconds = seconds }), {
				key = "BellSent",
				immediate = true,
				kind = "Success",
				icon = "Bell",
			})
		else
			Feedback.Play("BoostOn", { gui = lever.medallion.button })
			lastLeverEnds = math.max(lastLeverEnds, endsAt)
			Notices.Toast(Strings.Fill(SIG.LeverPulled, { seconds = seconds }), {
				key = "LeverPulled",
				immediate = true,
				kind = "Success",
				icon = "Beacon",
			})
		end
	else
		local left = 0
		if result.error == "NotReady" then
			local name = if use == "Bell" then ATTR.BellReadyAt else ATTR.LeverReadyAt
			left = math.max(0, RefonteView.Number(name) - now)
		end
		refuse(SkillSheetRules.RefusalText(use, result.error, left))
	end
	task.delay(0.15, refresh)
end

-- ProgressEvent « Group » : petite carte selon le véhicule. Renvoie vrai si traité (sinon : message générique).
function SignatureUi.OnGroup(event: any): boolean
	if typeof(event) ~= "table" or typeof(event.count) ~= "number" then
		return false
	end
	local vehicle = event.vehicle
	local template = if typeof(vehicle) == "string" then (GROUPS :: any)[vehicle] else nil
	if typeof(template) ~= "string" then
		return false
	end
	local title = if vehicle == "EmileBus"
		then GROUPS.EmileBusTitle
		elseif vehicle == "WeekendBus" then GROUPS.WeekendBusTitle
		else GROUPS.ShuttleTitle
	if vehicle == "EmileBus" then
		Feedback.Play("StationOpen")
	end
	Notices.Toast(Strings.Fill(template, { count = math.floor(event.count) }), {
		key = `Group:{vehicle}`,
		priority = if vehicle == "EmileBus" then Notices.Priority.Progress else Notices.Priority.Info,
		kind = "Progress",
		title = title,
		icon = "Bus",
		maxWait = 8,
	})
	return true
end

-- ProgressEvent « LevelUp » : game changers qui deviennent achetables (14 maillons acquis, niveau atteint).
function SignatureUi.OnLevel(level: number)
	if typeof(level) ~= "number" then
		return
	end
	local before = if lastLevel > 0 then lastLevel else level - 1
	lastLevel = math.max(lastLevel, level)
	local set: { [string]: number } = {}
	for id in RefonteView.Skills() do
		set[id] = 1
	end
	local ready = SkillSheetRules.GameChangersReady(set, before, level)
	if #ready > 0 then
		TreeMoments.GameChangersReady(ready)
	end
end

local function onNight()
	local night = player:GetAttribute(ATTR.NightSkiing) == true
	if night and not lastNight then
		Feedback.Play("StationOpen")
		Notices.Toast(SIG.NightSkiing, {
			key = "NightSkiing",
			priority = Notices.Priority.Progress,
			kind = "Progress",
			icon = "Moon",
			maxWait = 20,
		})
	end
	lastNight = night
end

-- ===== API =====

function SignatureUi.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_SignatureHud",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local root = created.root
	-- Colonne droite, sous les boosts et le Coup de feu : cloche à droite, levier à sa gauche.
	local y = HudLayout.BoostY(3) + 40
	bell = widget(root, "Bell", "Bell", SIG.BellLabel, -HudLayout.MarginX, y)
	lever = widget(root, "Lever", "Beacon", SIG.LeverLabel, -(HudLayout.MarginX + MEDALLION + 86), y)
	bell.medallion.button.Activated:Connect(function()
		SignatureUi.Use("Bell")
	end)
	lever.medallion.button.Activated:Connect(function()
		SignatureUi.Use("Lever")
	end)
	queuesLabel = Components.label(root, {
		Name = "SharedQueues",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -HudLayout.MarginX, 0, y + MEDALLION + 40),
		Size = UDim2.fromOffset(300, 28),
		BackgroundColor3 = K.Paper,
		BackgroundTransparency = 0,
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	}, 18)
	Components.corner(queuesLabel, 0.3)
	Components.stroke(queuesLabel, K.Leather, 1.5, "Edge")
	lastLevel = RefonteView.Number(ATTR.Level)
	lastNight = player:GetAttribute(ATTR.NightSkiing) == true
	lastLeverEnds = RefonteView.Number(ATTR.LeverEndsAt)
	player:GetAttributeChangedSignal(ATTR.NightSkiing):Connect(onNight)
	task.spawn(function()
		while started do
			local ok, err = pcall(refresh)
			if not ok then
				warn(`[SignatureUi] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- HUD caché (cinématique) : comme RefonteHud.SetVisible.
function SignatureUi.SetVisible(value: boolean)
	if screen then
		screen.gui.Enabled = value
	end
end

return SignatureUi
