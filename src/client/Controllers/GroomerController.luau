--!strict
-- GroomerController : côté client du passage de la dameuse (départ près de son garage, accélérateur maintenu, décalage latéral, sortie) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (GDD v1.3 §10.2 ; docs/TechnicalArchitecture.md §8 duodecies) :
-- - Intentions seulement : GroomerStart() (une pression), GroomerDrive(appuyé, latéral -1..1)
--   au changement et toutes les GroomerRules.ResendSeconds tant que l'accélérateur est tenu, GroomerExit(). Le
--   serveur (GroomerService) décide de tout : progression sur SON horloge, 6 m/s au plus, tronçons damés, avatar.
-- - Entrées par l'Input Action System (D6) : GroomerStart (contexte Explore : Carré / E), puis contexte Groomer
--   activé pendant le passage seulement (GroomerThrottle, GroomerSteer, GroomerExit).
-- - État lu dans les attributs du joueur (ClientContract.PlayerAttributes : GroomerState, GroomerProgress,
--   GroomerThrottle). Pendant le passage : construction interdite (BuildController.SetBlocked("Groomer")).
-- - Textes : UI/Strings.Groomer (ui-ux), repli local seulement si une clé manque. Écran de conduite, bouton « Damer la
--   piste » et retours propres à la dameuse : UI/GroomerScreen (ui-ux), initialisé par UiController.
-- - Phase 3 (docs/ui/PHASE3_UI.md §6 point 8 ; GDD v1.3 §10.2 « depuis le garage ou le panneau de la station, une
--   pression ») : GroomerStart (Carré / E) est accepté PARTOUT en exploration dès que le garage existe (le panneau de
--   la station l'affiche, groomAnywhere) ; sans garage, ignoré. Le serveur revalide tout (garage, piste, personnage).
-- - Fin d'un passage complet : le retour « GroomDone » est joué par UI/GroomerScreen ; le retour de repli « Place »
--   n'est joué ici que si l'écran n'est pas chargé (SetScreenAttached), jamais les deux.
--
-- API (pour l'ui-ux : écran de conduite, bouton « Damer la piste », boutons tactiles) :
--   GroomerController.StateChanged : Signal<()>       -- relire GetStatus() (état, avancement, accélérateur, proximité)
--   GroomerController.Ended : Signal<(ActionResult)>   -- fin d'un passage (progress, completed, reason)
--   GroomerController.GetStatus(): Status
--   GroomerController.RequestStart(): boolean          -- bouton « Damer la piste » (tactile, panneau du garage)
--   GroomerController.RequestExit(): boolean           -- bouton « Quitter »
--   GroomerController.SetThrottle(held: boolean)       -- bouton tactile « Avancer » maintenu (repli de BindUIButton)
--   GroomerController.IsDriving(): boolean
--   GroomerController.SetScreenAttached(attached)       -- UiController : UI/GroomerScreen chargé (il joue GroomDone)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local World = require(Config:WaitForChild("World"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

export type Status = {
	state: string, -- "" (à pied) | "Boarding" | "Driving" | "Done"
	progress: number, -- 0..1
	throttle: boolean, -- la dameuse avance (attribut serveur)
	nearGarage: boolean, -- à pied, près de son garage construit : « Damer la piste » possible
	hasGarage: boolean, -- garage construit dans sa station
	pending: boolean, -- un départ attend sa réponse
}

local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local VATTR = ClientContract.ValleyAttributes

local GARAGE_KIND = "Groomer"
local NEAR_GARAGE = 18 * World.StudsPerMeter -- studs : distance au devant du garage pour « Damer la piste »
local NEAR_CHECK = 0.25 -- s entre deux mesures de proximité
local LATERAL_STEP = 0.1 -- latéral arrondi (moins d'envois)
local MIN_SEND = 0.1 -- s entre deux envois provoqués par un changement
local PENDING_TIMEOUT = 3
local BLOCK_REASON = "Groomer"

-- Textes de REPLI (définitifs : UI/Strings.Groomer de l'ui-ux, mêmes clés), si une clé manque.
local FALLBACK: { [string]: string } = table.freeze({
	Done = "Piste damée !",
	Stopped = "Passage terminé : les tronçons déjà damés le restent.",
	Refused = "Impossible de démarrer la dameuse.",
	NoGroomer = "Construis d'abord le garage de la dameuse.",
	NoSlope = "Trace d'abord une piste.",
	Busy = "La dameuse est déjà en route.",
	-- 2026-12-08 : damage de nuit seulement ({minutes} : minutes avant la nuit, heure du serveur recalculée ici).
	Daytime = "La dameuse sort la nuit, comme dans une vraie station. Nuit dans {minutes} min.",
})

local GroomerController = {}

GroomerController.StateChanged = Signal.new() :: Signal.Signal<()>
GroomerController.Ended = Signal.new() :: Signal.Signal<ClientContract.ActionResult>

local player = Players.LocalPlayer
local driving = false
local touchThrottle = false
local lastSent: { throttle: boolean, lateral: number, at: number } = { throttle = false, lateral = 0, at = 0 }
local pendingUntil = 0
local nearGarage = false
local hasGarage = false
local nextNearCheck = 0
local lastSignature = ""
local screenAttached = false

-- Texte de UI/Strings.Groomer (repli local si la table ou la clé manque).
local function text(key: string): string
	local source = (Strings :: any).Groomer
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else FALLBACK[key]
end

local function state(): string
	local value = player:GetAttribute(ATTR.GroomerState)
	return if typeof(value) == "string" then value else ""
end

function GroomerController.GetStatus(): Status
	local progress = player:GetAttribute(ATTR.GroomerProgress)
	return {
		state = state(),
		progress = if typeof(progress) == "number" then math.clamp(progress, 0, 1) else 0,
		throttle = player:GetAttribute(ATTR.GroomerThrottle) == true,
		nearGarage = nearGarage,
		hasGarage = hasGarage,
		pending = os.clock() < pendingUntil,
	}
end

function GroomerController.IsDriving(): boolean
	return driving
end

local function publishIfChanged()
	local status = GroomerController.GetStatus()
	local signature =
		`{status.state}|{status.progress}|{status.throttle}|{status.nearGarage}|{status.hasGarage}|{status.pending}`
	if signature ~= lastSignature then
		lastSignature = signature
		GroomerController.StateChanged:Fire()
	end
end

local function message(text: string, tone: BuildController.Tone)
	BuildController.Message:Fire(text, tone)
end

-- ===== Garage de sa station (attributs répliqués) =====

local function stationFolder(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	return if model then model:FindFirstChild(World.StationName) else nil
end

-- Point devant l'ouverture du garage (monde, à plat), nil sans garage.
local function garageFront(): Vector3?
	local station = stationFolder()
	local valleyModel = if station then station.Parent else nil
	if station == nil or valleyModel == nil then
		return nil
	end
	local origin = valleyModel:GetAttribute(VATTR.OriginCFrame)
	if typeof(origin) ~= "CFrame" then
		return nil
	end
	local spec = Buildings.Specs[GARAGE_KIND]
	for _, child in station:GetChildren() do
		if child:GetAttribute(BATTR.Kind) == GARAGE_KIND then
			local x, z, rot = child:GetAttribute(BATTR.X), child:GetAttribute(BATTR.Z), child:GetAttribute(BATTR.Rot)
			local fine = child:GetAttribute(BATTR.FineRot)
			if typeof(x) == "number" and typeof(z) == "number" and typeof(rot) == "number" then
				local turn = CustomizeRules.Turn(rot, if typeof(fine) == "number" then fine else nil)
				local front = GroomerRules.ExitPoint(Vector2.new(x, z), spec.footprint.Y, turn)
				return origin:PointToWorldSpace(Vector3.new(front.X, 0, front.Y))
			end
		end
	end
	return nil
end

local function updateNearGarage()
	local front = garageFront()
	hasGarage = front ~= nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if front == nil or root == nil or not root:IsA("BasePart") or driving then
		nearGarage = false
		return
	end
	local offset = root.Position - front
	nearGarage = Vector2.new(offset.X, offset.Z).Magnitude <= NEAR_GARAGE
end

-- ===== Intentions =====

function GroomerController.RequestStart(): boolean
	if driving or os.clock() < pendingUntil or BuildController.IsPaused() then
		return false
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.GroomerStart)
	publishIfChanged()
	return true
end

function GroomerController.RequestExit(): boolean
	if not driving then
		return false
	end
	Net.FireServer(Network.Names.GroomerExit)
	return true
end

function GroomerController.SetScreenAttached(attached: boolean)
	screenAttached = attached == true
end

function GroomerController.SetThrottle(held: boolean)
	touchThrottle = held == true
end

local function sendDrive(throttle: boolean, lateral: number, now: number)
	lastSent.throttle, lastSent.lateral, lastSent.at = throttle, lateral, now
	Net.FireServer(Network.Names.GroomerDrive, throttle, lateral)
end

-- Chaque image pendant le passage : intention au changement (au plus toutes les MIN_SEND s) et renvoyée toutes
-- les ResendSeconds tant que l'accélérateur est tenu (le serveur ne le tient que ThrottleHoldSeconds).
local function updateDrive()
	local now = os.clock()
	local paused = BuildController.IsPaused()
	local throttle = not paused and (InputController.GetState("GroomerThrottle") == true or touchThrottle)
	local steer = InputController.GetState("GroomerSteer")
	local rawLateral = if typeof(steer) == "Vector2" and not paused then steer.X else 0
	local lateral = math.clamp(math.round(rawLateral / LATERAL_STEP) * LATERAL_STEP, -1, 1)
	local changed = throttle ~= lastSent.throttle or math.abs(lateral - lastSent.lateral) > 1e-6
	local elapsed = now - lastSent.at
	if (changed and elapsed >= MIN_SEND) or (throttle and elapsed >= GroomerRules.ResendSeconds) then
		sendDrive(throttle, lateral, now)
	end
end

-- ===== Lissage local de la dameuse (2026-12-08, test du créateur : « elle lag lors des déplacements ») =====
-- Le serveur déplace la dameuse ancrée (et l'avatar) à chaque image, mais le client ne reçoit ces positions qu'à la
-- cadence du réseau, sans interpolation : saccades. Le client cache la dameuse du serveur et son propre avatar
-- (LocalTransparencyModifier, affichage seulement), montre une COPIE locale qui rejoint en douceur la position du
-- serveur, et la caméra suit cette copie. Aucune donnée n'est envoyée : le serveur reste seul juge du trajet.
local SMOOTH_RATE = 10 -- 1/s : ~0,1 s de retard visuel
local SMOOTH_SNAP = 40 -- studs : au-delà, la copie se recale d'un coup
local smooth = {
	source = nil :: Model?,
	copy = nil :: Model?,
	focus = nil :: BasePart?,
	pose = nil :: CFrame?,
	hidden = {} :: { BasePart },
	connection = nil :: RBXScriptConnection?,
}

local function hideLocally(root: Instance)
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = 1
			table.insert(smooth.hidden, part)
		elseif part:IsA("Decal") then
			part.LocalTransparencyModifier = 1
		end
	end
end

local function stopSmoothing()
	if smooth.connection then
		smooth.connection:Disconnect()
		smooth.connection = nil
	end
	for _, part in smooth.hidden do
		part.LocalTransparencyModifier = 0
	end
	table.clear(smooth.hidden)
	local character = player.Character
	if character then
		for _, d in character:GetDescendants() do
			if d:IsA("Decal") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	if smooth.copy then
		smooth.copy:Destroy()
	end
	smooth.source, smooth.copy, smooth.focus, smooth.pose = nil, nil, nil, nil
	local camera = Workspace.CurrentCamera
	local humanoid = if player.Character then player.Character:FindFirstChildOfClass("Humanoid") else nil
	if camera and humanoid then
		camera.CameraSubject = humanoid
	end
end

local function startSmoothing()
	stopSmoothing()
	local name = `Groomer_{player.UserId}`
	smooth.connection = RunService.RenderStepped:Connect(function(dt: number)
		local source = smooth.source
		if source == nil or source.Parent == nil then
			local found = Workspace:FindFirstChild(name, true)
			if found == nil or not found:IsA("Model") or found:FindFirstChildWhichIsA("BasePart", true) == nil then
				return
			end
			source = found :: Model
			smooth.source = source
			local ok, copy = pcall(function()
				source.Archivable = true
				return source:Clone()
			end)
			if not ok or copy == nil then
				return
			end
			copy.Name = name .. "_Local"
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				elseif d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			copy.Parent = Workspace.CurrentCamera
			smooth.copy = copy
			smooth.focus = copy:FindFirstChildWhichIsA("BasePart", true)
			hideLocally(source)
			if player.Character then
				hideLocally(player.Character)
			end
			smooth.pose = source:GetPivot()
			local camera = Workspace.CurrentCamera
			if camera and smooth.focus then
				camera.CameraSubject = smooth.focus
			end
		end
		local copy = smooth.copy
		local target = source:GetPivot()
		local pose = smooth.pose or target
		if (pose.Position - target.Position).Magnitude > SMOOTH_SNAP then
			pose = target
		else
			pose = pose:Lerp(target, 1 - math.exp(-SMOOTH_RATE * dt))
		end
		smooth.pose = pose
		if copy then
			copy:PivotTo(pose)
		end
	end)
end

-- ===== État du passage =====

local function setDriving(active: boolean)
	if active == driving then
		return
	end
	driving = active
	touchThrottle = false
	InputController.SetContext("Groomer", active)
	InputController.ResetStates({ "GroomerThrottle", "GroomerSteer", "GroomerExit" })
	BuildController.SetBlocked(BLOCK_REASON, active)
	if active then
		startSmoothing()
	else
		stopSmoothing()
	end
	lastSent.throttle, lastSent.lateral, lastSent.at = false, 0, 0
	nearGarage = false
end

local function onStateChanged()
	setDriving(state() ~= "")
	publishIfChanged()
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	if result.action == "GroomerStart" then
		pendingUntil = 0
		if not result.ok then
			local code = result.error or ""
			local own = if FALLBACK[code] ~= nil then text(code) else nil
			if code == "Daytime" and own then
				local cycle = DayCycleController.GetState()
				local minutes = if cycle and cycle.phase == "Day"
					then math.max(1, math.ceil(cycle.secondsLeft / 60))
					else 1
				own = string.gsub(own, "{minutes}", tostring(minutes))
			end
			message(own or BuildController.ErrorText(code, nil, nil) or text("Refused"), "error")
		end
		publishIfChanged()
	elseif result.action == "GroomerExit" then
		if not result.ok then
			return
		end
		if result.completed then
			message(text("Done"), "success")
			if not screenAttached then
				-- Repli : UI/GroomerScreen absent (il joue « GroomDone » sinon ; jamais deux effets).
				local character = player.Character
				local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
				Feedback.Play("Place", {
					worldPosition = if root and root:IsA("BasePart") then root.Position else nil,
					text = text("Done"),
				})
			end
		elseif result.reason ~= "Exit" then
			message(text("Stopped"), "info")
		end
		GroomerController.Ended:Fire(result)
		publishIfChanged()
	end
end

-- ===== Cycle de vie =====

function GroomerController.Init() end

function GroomerController.Start()
	local startAction = InputController.GetAction("GroomerStart")
	if startAction then
		startAction.Pressed:Connect(function()
			-- Partout dès que le garage existe (GDD §10.2 : depuis le garage ou le panneau de la station) ; sans garage,
			-- ignorée (Carré / E ne servent à rien d'autre en exploration). Gel (menu, nuancier, cinématique) :
			-- RequestStart refuse.
			if (nearGarage or hasGarage) and not driving then
				GroomerController.RequestStart()
			end
		end)
	else
		warn("[Groomer] Action GroomerStart absente")
	end
	local exitAction = InputController.GetAction("GroomerExit")
	if exitAction then
		exitAction.Pressed:Connect(function()
			GroomerController.RequestExit()
		end)
	end
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player:GetAttributeChangedSignal(ATTR.GroomerState):Connect(onStateChanged)
	player:GetAttributeChangedSignal(ATTR.GroomerProgress):Connect(publishIfChanged)
	player:GetAttributeChangedSignal(ATTR.GroomerThrottle):Connect(publishIfChanged)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if driving then
			updateDrive()
		elseif now >= nextNearCheck then
			nextNearCheck = now + NEAR_CHECK
			updateNearGarage()
			publishIfChanged()
		end
	end)
	onStateChanged()
end

return GroomerController
