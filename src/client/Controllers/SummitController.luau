--!strict
-- SummitController : grand chalet du sommet côté client (effet d'apparition des blocs, cinématiques de palier, message de découverte, réplique de Marcel, longue-vue, ambiance de soirée, intentions « Y aller » / « Redescendre », soirée, déplacement, points d'accroche de l'interface). Propriétaire : lead-luau-developer.
--
-- Aucune autorité : l'état vient de l'attribut Player SummitState (SummitService) ; les blocs sont des Models
-- Station/Summit/Block_<id> (attributs ClientContract.SummitAttributes). L'effet d'apparition est LOCAL (le serveur a
-- déjà posé le bloc à sa place) : joué seulement si le bloc vient d'être acheté (AppearAt récent), jamais au
-- chargement. Spec : docs/design/GRAND_CHALET.md v1.1 §2.2, §2.3, §4.2, §5.1. Textes : UI/Strings.Summit.
--
-- Lot 2 (2026-12-07) :
-- - Découverte : ProgressEvent SummitDiscovered -> cinématique « SummitDiscovery » (8 s ; courte 4 s ; désactivée :
--   rien), PUIS le message d'une ligne (4 s) et le signal Discovered (journal « Grand chalet : 0 / 11 », ui-ux).
-- - Chalet achevé : ProgressEvent SummitBlock du bloc « Complete » -> cinématique « SummitComplete ».
--   Le serveur refuse achats et trajets du sommet pendant EconomySummit.CinematicLockSeconds après ces deux événements.
-- - Longue-vue (bloc Terrace, client seul) : EnterSpyglass / ExitSpyglass ; caméra au belvédère, zoom ×3, survol
--   automatique de la station (±35°), 1 s pour entrer et sortir ; sortie aussi par l'action SkipCinematic (Croix ou
--   Rond, Espace, Entrée). Jeu gelé pendant ce temps (BuildController.SetPaused("Spyglass")). Aucune Remote.
-- - Ambiance de soirée : après un SummitParty accepté, teinte chaude et feu qui vacille chez ce client pendant
--   Party.DurationSeconds (Marcel et les deux habitués : pas encore, il faut leurs modèles placés et leurs répliques).
-- - Suite VIP : ProgressEvent SummitVip -> signal VipArrived (message : ui-ux).
-- - Guidage : GuideAllows(padId, position) pour PadGuide (ui-ux) : plaque du sommet seulement après la découverte et
--   près du replat (secret, D9).
--
-- API publique (client) :
--   SummitController.GetState(): number                  -- `gc` publié par le serveur (0 sans profil)
--   SummitController.GetInfo(): Info                      -- carte « Grand chalet », ligne du HUD, journal (ui-ux)
--   SummitController.RequestTravel(dir: "Up" | "Down")    -- intention ; réponse par ActionResult "SummitTravel"
--   SummitController.RequestMove(site: number)
--   SummitController.RequestParty()
--   SummitController.NearSignpost(): boolean              -- poteau « Redescendre » à portée (invite Carré, ui-ux)
--   SummitController.GuideAllows(padId, position): boolean
--   SummitController.CanUseSpyglass() / EnterSpyglass() / ExitSpyglass() / IsSpyglassActive()
--   Signaux : Discovered(), BlockAdded(count, blockId), Completed(), VipArrived(cents), ResultReceived(ActionResult),
--             SpyglassChanged(active), PartyChanged(active)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local EconomySummit = require(Config:WaitForChild("EconomySummit"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local Summit = require(Config:WaitForChild("Summit"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local MarcelLine = require(UI:WaitForChild("MarcelLine"))
local Notices = require(UI:WaitForChild("Notices"))
local StationView = require(UI:WaitForChild("StationView"))
local Strings = require(UI:WaitForChild("Strings"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

export type PlateInfo = { padId: string, block: string, price: number, kind: "Spine" | "Annex" }

export type Info = {
	discovered: boolean,
	trailOpen: boolean,
	count: number, -- blocs possédés
	total: number, -- 11
	site: number, -- 1 = A, 2 = B
	complete: boolean,
	spawnAllowed: boolean, -- point d'apparition « Sommet » proposable
	partyDoneToday: boolean, -- soirée déjà faite ce jour UTC (horloge serveur)
	hasParty: boolean,
	hasSpyglass: boolean,
	hasVip: boolean,
	plates: { PlateInfo }, -- plaques visibles (2 au plus)
	cheapest: PlateInfo?, -- ligne d'objectif du HUD
	vipAt: number, -- GetServerTimeNow() du dernier hôte VIP (0 : aucun)
}

type ActionResult = ClientContract.ActionResult

local PATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SummitAttributes
local RECENT_SECONDS = 2.5 -- au-delà, le bloc est déjà en place (chargement, streaming) : aucun effet
local DROP_STUDS = 8
local RISE_SECONDS = 0.6
local DROP_SECONDS = 0.4
local FADE_SECONDS = 0.6
local POLL_SECONDS = 1
local SIGNPOST_REACH = 8 -- studs à plat
local SPYGLASS_STEP = "MET_Spyglass"
local SPYGLASS_PAUSE = "Spyglass"
local PARTY_EFFECT = "MET_SummitParty"
local SUMMIT_ACTIONS: { [string]: boolean } =
	{ SummitBuy = true, SummitTravel = true, SummitMove = true, SummitParty = true, SpawnChoose = true }

local player = Players.LocalPlayer

local SummitController = {}

SummitController.Discovered = Signal.new() :: Signal.Signal<()>
SummitController.BlockAdded = Signal.new() :: Signal.Signal<number, string>
SummitController.Completed = Signal.new() :: Signal.Signal<()>
SummitController.VipArrived = Signal.new() :: Signal.Signal<number>
SummitController.ResultReceived = Signal.new() :: Signal.Signal<ActionResult>
SummitController.SpyglassChanged = Signal.new() :: Signal.Signal<boolean>
SummitController.PartyChanged = Signal.new() :: Signal.Signal<boolean>

local watched: Instance? = nil
local watchConnection: RBXScriptConnection? = nil

-- ===== Outils =====

local function parts(model: Instance): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(list, descendant)
		end
	end
	return list
end

local function summitFolder(): Instance?
	local station = StationView.Folder()
	return if station then station:FindFirstChild(Summit.FolderName) else nil
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Repère du chalet (monde) : pivot de n'importe quel bloc posé (tous les blocs sont posés au MÊME CFrame).
local function chaletFrame(): CFrame?
	local folder = summitFolder()
	if folder == nil then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and typeof(child:GetAttribute(SATTR.Block)) == "string" then
			return child.WorldPivot
		end
	end
	return nil
end

-- ===== Effet d'apparition des blocs =====

-- Effet local : Rise (sort de la neige), Drop (descend de 8 studs), Fade (intérieur, fondu).
local function animate(model: Model)
	local appear = model:GetAttribute(SATTR.Appear)
	local at = model:GetAttribute(SATTR.AppearAt)
	if typeof(at) ~= "number" or at <= 0 or Workspace:GetServerTimeNow() - at > RECENT_SECONDS then
		return
	end
	local list = parts(model)
	if #list == 0 then
		return
	end
	if appear == "Fade" then
		local info = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, part in list do
			local final = part.Transparency
			part.Transparency = 1
			TweenService:Create(part, info, { Transparency = final }):Play()
		end
		return
	end
	local _, size = model:GetBoundingBox()
	local offset = if appear == "Rise" then -size.Y else DROP_STUDS
	local seconds = if appear == "Rise" then RISE_SECONDS else DROP_SECONDS
	local style = if appear == "Rise" then Enum.EasingStyle.Quad else Enum.EasingStyle.Bounce
	local info = TweenInfo.new(seconds, style, Enum.EasingDirection.Out)
	for _, part in list do
		local final = part.CFrame
		part.CFrame = final + Vector3.new(0, offset, 0)
		TweenService:Create(part, info, { CFrame = final }):Play()
	end
end

local function onChild(child: Instance)
	if child:IsA("Model") and typeof(child:GetAttribute(SATTR.Block)) == "string" then
		-- Atomic : le Model arrive avec ses pièces ; un tour de plus pour les descendants tardifs.
		task.defer(animate, child)
	end
end

-- Suit le dossier Station/Summit de la vallée du joueur (recréé à chaque occupation).
local function watch()
	local folder = summitFolder()
	if folder == watched then
		return
	end
	if watchConnection then
		watchConnection:Disconnect()
		watchConnection = nil
	end
	watched = folder
	if folder then
		watchConnection = folder.ChildAdded:Connect(onChild)
	end
end

-- ===== État et points d'accroche (ui-ux) =====

function SummitController.GetState(): number
	local value = player:GetAttribute(PATTR.SummitState)
	return if typeof(value) == "number" then value else 0
end

function SummitController.GetInfo(): Info
	local gc = SummitController.GetState()
	local plates: { PlateInfo } = {}
	for _, entry in SummitRules.Visible(gc, MultPrices.ClientOpenTier(player)) do
		table.insert(
			plates,
			-- DEC-172 / DEC-173 (lot 3) : prix d'achat (échelle drapeau allumé, Config sinon), comme le serveur.
			{
				padId = entry.padId,
				block = entry.block.id,
				price = SummitRules.BlockPrice(entry.index),
				kind = entry.kind,
			}
		)
	end
	local cheapestPlate = SummitRules.Cheapest(gc, MultPrices.ClientOpenTier(player))
	local vipAt = player:GetAttribute(PATTR.SummitVipAt)
	return {
		discovered = SummitRules.IsDiscovered(gc),
		trailOpen = player:GetAttribute(PATTR.SummitTrailOpen) == true,
		count = SummitRules.Count(gc),
		total = SummitRules.BlockCount,
		site = SummitRules.Site(gc),
		complete = SummitRules.IsComplete(gc),
		spawnAllowed = SummitRules.SpawnAllowed(gc),
		partyDoneToday = SummitRules.PartyDay(gc) == SummitRules.UtcDay(Workspace:GetServerTimeNow()),
		hasParty = SummitRules.HasPerk(gc, "Party"),
		hasSpyglass = SummitRules.HasPerk(gc, "Spyglass"),
		hasVip = SummitRules.HasPerk(gc, "Vip"),
		plates = plates,
		cheapest = if cheapestPlate
			then {
				padId = cheapestPlate.padId,
				block = cheapestPlate.block.id,
				price = SummitRules.BlockPrice(cheapestPlate.index),
				kind = cheapestPlate.kind,
			}
			else nil,
		vipAt = if typeof(vipAt) == "number" then vipAt else 0,
	}
end

function SummitController.RequestTravel(dir: "Up" | "Down")
	Net.FireServer(Network.Names.SummitTravel, dir)
end

function SummitController.RequestMove(site: number)
	Net.FireServer(Network.Names.SummitMove, site)
end

function SummitController.RequestParty()
	Net.FireServer(Network.Names.SummitParty)
end

-- Poteau « Redescendre » (Station/Summit/Signpost, posé après la découverte) à SIGNPOST_REACH studs à plat.
function SummitController.NearSignpost(): boolean
	local folder = summitFolder()
	local post = if folder then folder:FindFirstChild("Signpost") else nil
	local root = rootPart()
	if post == nil or not post:IsA("Model") or root == nil then
		return false
	end
	return flatDistance(post.WorldPivot.Position, root.Position) <= SIGNPOST_REACH
end

-- PadGuide (ui-ux) : la plaque `padId` située en `position` peut-elle être guidée (empreintes, flèche, prochain achat) ?
-- Plaques du sommet : seulement après la découverte et à Summit.GuideRadiusStuds à plat du personnage. Autres : oui.
function SummitController.GuideAllows(padId: string, position: Vector3): boolean
	if not SummitRules.IsPadId(padId) then
		return true
	end
	local root = rootPart()
	local distance = if root then flatDistance(root.Position, position) else math.huge
	return SummitRules.GuideAllowed(padId, SummitRules.IsDiscovered(SummitController.GetState()), distance)
end

-- ===== Longue-vue du belvédère =====

type Spyglass = {
	startedAt: number,
	from: CFrame,
	fromFov: number,
	eye: Vector3,
	forward: Vector3,
	exitAt: number?,
	exitFrom: CFrame?,
	exitFromFov: number?,
}

local spy: Spyglass? = nil

-- Pied de la longue-vue (monde) : pièce « Spyglass » du modèle de la terrasse, sinon Config/Summit.Spyglass.
local function spyglassBase(): (Vector3?, CFrame?)
	local chalet = chaletFrame()
	if chalet == nil then
		return nil, nil
	end
	local folder = summitFolder()
	local terrace = if folder then folder:FindFirstChild("Block_Terrace") else nil
	local piece = if terrace then terrace:FindFirstChild("Spyglass", true) else nil
	if piece and piece:IsA("BasePart") then
		return piece.Position - Vector3.new(0, piece.Size.Y / 2, 0), chalet
	elseif piece and piece:IsA("Model") then
		return piece:GetPivot().Position, chalet
	end
	return (chalet * CFrame.new(Summit.Spyglass)).Position, chalet
end

function SummitController.IsSpyglassActive(): boolean
	return spy ~= nil
end

function SummitController.CanUseSpyglass(): boolean
	if spy ~= nil or CinematicController.IsPlaying() or BuildController.IsPaused() then
		return false
	end
	local base = spyglassBase()
	local root = rootPart()
	if base == nil or root == nil then
		return false
	end
	return SummitRules.SpyglassAllowed(SummitController.GetState(), flatDistance(base, root.Position))
end

local function smooth(u: number): number
	local x = math.clamp(u, 0, 1)
	return x * x * (3 - 2 * x)
end

local function spyTarget(state: Spyglass, now: number): (CFrame, number)
	local config = EconomySummit.Spyglass
	local yaw = math.rad(SummitRules.SpyglassYaw(now - state.startedAt))
	local direction = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(state.forward)
	local frame = CFrame.lookAt(state.eye, state.eye + direction) * CFrame.Angles(math.rad(config.PitchDegrees), 0, 0)
	return frame, SummitRules.ZoomFov(state.fromFov, config.Zoom)
end

local function endSpyglass()
	local state = spy
	if state == nil then
		return
	end
	spy = nil
	RunService:UnbindFromRenderStep(SPYGLASS_STEP)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CFrame = state.from
		camera.FieldOfView = state.fromFov
	end
	InputController.SetContext("Cinematic", false)
	InputController.ResetStates({ "SkipCinematic" })
	BuildController.SetPaused(SPYGLASS_PAUSE, false)
	SummitController.SpyglassChanged:Fire(false)
end

local function stepSpyglass(_dt: number)
	local state = spy
	local camera = Workspace.CurrentCamera
	if state == nil or camera == nil then
		return
	end
	local now = os.clock()
	local transition = EconomySummit.Spyglass.TransitionSeconds
	local target, targetFov = spyTarget(state, now)
	local exitAt = state.exitAt
	if exitAt then
		local u = smooth((now - exitAt) / transition)
		local from = state.exitFrom or target
		local fromFov = state.exitFromFov or targetFov
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = from:Lerp(state.from, u)
		camera.FieldOfView = fromFov + (state.fromFov - fromFov) * u
		if u >= 1 then
			endSpyglass()
		end
		return
	end
	local u = smooth((now - state.startedAt) / transition)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = state.from:Lerp(target, u)
	camera.FieldOfView = state.fromFov + (targetFov - state.fromFov) * u
end

function SummitController.EnterSpyglass(): boolean
	if not SummitController.CanUseSpyglass() then
		return false
	end
	local base, chalet = spyglassBase()
	local camera = Workspace.CurrentCamera
	if base == nil or chalet == nil or camera == nil then
		return false
	end
	local facade = chalet:VectorToWorldSpace(-Vector3.zAxis)
	local forward = Vector3.new(facade.X, 0, facade.Z)
	spy = {
		startedAt = os.clock(),
		from = camera.CFrame,
		fromFov = camera.FieldOfView,
		eye = base + Vector3.new(0, Summit.SpyglassEyeStuds, 0),
		forward = if forward.Magnitude > 1e-4 then forward.Unit else Vector3.zAxis,
		exitAt = nil,
		exitFrom = nil,
		exitFromFov = nil,
	}
	BuildController.SetPaused(SPYGLASS_PAUSE, true)
	InputController.ResetStates({ "SkipCinematic" })
	InputController.SetContext("Cinematic", true)
	RunService:BindToRenderStep(SPYGLASS_STEP, Enum.RenderPriority.Camera.Value + 2, stepSpyglass)
	SummitController.SpyglassChanged:Fire(true)
	return true
end

function SummitController.ExitSpyglass()
	local state = spy
	local camera = Workspace.CurrentCamera
	if state == nil or state.exitAt ~= nil then
		return
	end
	-- Pas de sortie dans la 1re demi-seconde (touche d'entrée encore enfoncée).
	if os.clock() - state.startedAt < 0.5 then
		return
	end
	state.exitAt = os.clock()
	state.exitFrom = if camera then camera.CFrame else nil
	state.exitFromFov = if camera then camera.FieldOfView else nil
end

-- ===== Ambiance de soirée (client seul) =====

local partyToken = 0

local function hearthLights(): { PointLight }
	local list: { PointLight } = {}
	local folder = summitFolder()
	local lounge = if folder then folder:FindFirstChild("Block_Lounge") else nil
	if lounge then
		for _, descendant in lounge:GetDescendants() do
			if descendant:IsA("PointLight") then
				table.insert(list, descendant)
			end
		end
	end
	return list
end

local function startParty()
	partyToken += 1
	local token = partyToken
	local seconds = EconomySummit.Party.DurationSeconds
	local existing = Lighting:FindFirstChild(PARTY_EFFECT)
	local tint: ColorCorrectionEffect
	if existing and existing:IsA("ColorCorrectionEffect") then
		tint = existing
	else
		tint = Instance.new("ColorCorrectionEffect")
		tint.Name = PARTY_EFFECT
		tint.TintColor = Color3.new(1, 1, 1)
		tint.Parent = Lighting
	end
	local fade = TweenInfo.new(1.5, Enum.EasingStyle.Sine)
	TweenService:Create(tint, fade, { TintColor = Color3.fromRGB(255, 232, 205), Saturation = 0.08 }):Play()
	local lights = hearthLights()
	local base: { [PointLight]: number } = {}
	for _, light in lights do
		base[light] = light.Brightness
	end
	SummitController.PartyChanged:Fire(true)
	task.spawn(function()
		local started = os.clock()
		while partyToken == token and os.clock() - started < seconds do
			local t = os.clock() - started
			for light, brightness in base do
				if light.Parent then
					light.Brightness = brightness * (1.25 + 0.2 * math.sin(t * 7.3) + 0.1 * math.sin(t * 13.1))
				end
			end
			task.wait(0.1)
		end
		for light, brightness in base do
			if light.Parent then
				light.Brightness = brightness
			end
		end
		if partyToken == token then
			local out = TweenService:Create(tint, fade, { TintColor = Color3.new(1, 1, 1), Saturation = 0 })
			out:Play()
			out.Completed:Wait()
			if partyToken == token and tint.Parent then
				tint:Destroy()
			end
			SummitController.PartyChanged:Fire(false)
		end
	end)
end

-- ===== Événements du serveur =====

local function onDiscovered()
	CinematicController.PlayMilestone("SummitDiscovery", function()
		Notices.Toast(Strings.Summit.Discovered, { key = "SummitDiscovered", duration = 4, immediate = true })
		SummitController.Discovered:Fire()
	end)
end

local function onBlock(count: number, blockId: string)
	SummitController.BlockAdded:Fire(count, blockId)
	local index = SummitRules.IndexOf(blockId)
	local spec = if index then SummitRules.Block(index) else nil
	if spec and spec.perk == "Complete" then
		CinematicController.PlayMilestone("SummitComplete", function()
			SummitController.Completed:Fire()
		end)
	end
end

local function onProgress(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local event = payload :: any
	local kind = event.kind
	if kind == "SummitDiscovered" then
		onDiscovered()
	elseif kind == "SummitHint" then
		MarcelLine.Show("Summit")
	elseif kind == "SummitBlock" then
		local count = if typeof(event.count) == "number" then event.count else 0
		onBlock(count, if typeof(event.block) == "string" then event.block else "")
	elseif kind == "SummitVip" then
		SummitController.VipArrived:Fire(if typeof(event.cents) == "number" then event.cents else 0)
	end
end

local function onResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: any
	if typeof(result.action) ~= "string" or not SUMMIT_ACTIONS[result.action] then
		return
	end
	if result.action == "SummitParty" and result.ok == true then
		startParty()
	end
	SummitController.ResultReceived:Fire(result :: ActionResult)
end

function SummitController.Init() end

function SummitController.Start()
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, onProgress)
	if not ok then
		warn(`[Summit] ProgressEvent non suivi : {err}`)
	end
	local okResult, errResult = pcall(Net.OnClientEvent, Network.Names.ActionResult, onResult)
	if not okResult then
		warn(`[Summit] ActionResult non suivi : {errResult}`)
	end
	local skip = InputController.GetAction("SkipCinematic")
	if skip then
		skip.Pressed:Connect(function()
			if spy ~= nil then
				SummitController.ExitSpyglass()
			end
		end)
	end
	player.CharacterRemoving:Connect(function()
		if spy ~= nil then
			endSpyglass()
		end
	end)
	task.spawn(function()
		while true do
			local okWatch, errWatch = pcall(watch)
			if not okWatch then
				warn(`[Summit] {errWatch}`)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

return SummitController
