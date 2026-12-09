--!strict
-- SnowballController : boules de neige côté client : intention de lancer (action ThrowSnowball), états qui interdisent les boules (construction, cinématique, dialogue, écran plein), affichage des trajets décidés par le serveur. Propriétaire : lead-luau-developer.
--
-- Spécification : ECONOMIE_BOUTIQUE_V2 §16.5.6 (DEC-097 points 10 et 11). Serveur : Services/SnowballService (ÉTEINT
-- tant que Config/Features.Snowballs = false : l'attribut SnowballsOn reste absent et ce module ne fait rien).
-- - Lancer : origine = tête du personnage, direction = regard de la caméra (légèrement relevé). Le client ne choisit
--   jamais une cible ; le serveur vérifie tout et décide des touches. Attente locale = cadence du lanceur tenu
--   (attribut SnowballGadget), simple confort : le serveur tranche de toute façon.
-- - États : construction (BuildController.IsBuilding, GuidedBuildController.IsOpen) et cinématique
--   (CinematicController.IsPlaying) relevés ici 4 fois par seconde ; dialogues et écrans pleins signalés par
--   l'interface (ui-ux) avec SetBusy(motif, actif). Seuls les changements partent,
--   au plus un envoi toutes les Config/Snowball.BusySendInterval s. Un état posé grise le lancer ET rend ce joueur
--   intouchable (le serveur fait traverser les boules).
-- - Affichage : petite sphère de neige qui suit le trajet du serveur, puis petite gerbe. Signal Flight pour les sons et
--   les effets de rareté (ui-ux, Art), et pour les réactions des sapins, bonshommes et figurants (sans conséquence).
--
-- API :
--   SnowballController.Throw(): boolean                -- false si refusé localement (éteint, occupé, trop tôt)
--   SnowballController.IsAvailable(): boolean          -- lancer proposé par le serveur ET aucun état posé
--   SnowballController.SetBusy(reason, active)         -- reason : "Build" | "Cinematic" | "Dialogue" | "Screen"
--   SnowballController.SetInputGate(gate: (() -> boolean)?)  -- porte de la touche (menus qui lisent R1, ui-ux)
--   SnowballController.Flight : Signal<(Types/Gadget.SnowballFlight)>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Gadget = require(Shared:WaitForChild("Types"):WaitForChild("Gadget"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local Snowball = require(Shared:WaitForChild("Config"):WaitForChild("Snowball"))
local SnowballRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SnowballRules"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

export type BusyReason = "Build" | "Cinematic" | "Dialogue" | "Screen"

local ATTR = ClientContract.PlayerAttributes
local BUSY = Gadget.BusyBits
local BUSY_BY_REASON: { [string]: number } = {
	Build = BUSY.Build,
	Cinematic = BUSY.Cinematic,
	Dialogue = BUSY.Dialogue,
	Screen = BUSY.Screen,
}
local AIM_LIFT = 0.12 -- relève un peu le regard de la caméra (une boule part en cloche)
local HEAD_OFFSET = Vector3.new(0, 1.5, 0)
local MAX_VISUALS = 40 -- sphères affichées à la fois au plus (au-delà : la boule n'est pas dessinée)
local PUFF_SECONDS = 0.35
-- QA m9 : marge locale sur la cadence (gigue du réseau) ; le serveur garde la cadence exacte.
local CADENCE_MARGIN = 0.08
local SNOW_COLOR = Color3.fromRGB(244, 247, 251)

local player = Players.LocalPlayer

local SnowballController = {}

SnowballController.Flight = Signal.new() :: Signal.Signal<Gadget.SnowballFlight>

local busy = 0 -- bits posés par SetBusy (dialogue, écran plein, ou tout autre motif signalé par l'interface)
local polled = 0 -- bits relevés ici : construction (BuildController, GuidedBuildController), cinématique
local sentBusy = 0
local lastBusySentAt = -math.huge
local busyFlushScheduled = false
local lastThrowAt = -math.huge
local inputGate: (() -> boolean)? = nil
local visuals = 0
local folder: Folder? = nil

local function isOn(): boolean
	return player:GetAttribute(ATTR.SnowballsOn) == true
end

local function currentGadget(): Gadget.GadgetSpec
	local id = player:GetAttribute(ATTR.SnowballGadget)
	local spec = if typeof(id) == "string" then Snowball.Gadgets[id] else nil
	return spec or Snowball.Gadgets[Snowball.HandGadget]
end

function SnowballController.SetInputGate(gate: (() -> boolean)?)
	inputGate = gate
end

local function allBusy(): number
	return bit32.bor(busy, polled)
end

-- En motoneige (conducteur ou passager), pas de boules (DEC-097 point 27 ; le serveur refuse aussi : "Riding").
local function riding(): boolean
	local value = player:GetAttribute(ATTR.SnowmobileState)
	return typeof(value) == "string" and value ~= ""
end

function SnowballController.IsAvailable(): boolean
	return isOn() and allBusy() == 0 and not riding()
end

local function flushBusy()
	busyFlushScheduled = false
	local flags = allBusy()
	if flags == sentBusy or not isOn() then
		return
	end
	local wait = Snowball.BusySendInterval - (os.clock() - lastBusySentAt)
	if wait > 0 then
		busyFlushScheduled = true
		task.delay(wait, flushBusy)
		return
	end
	lastBusySentAt = os.clock()
	sentBusy = flags
	Net.FireServer(Network.Names.SnowballBusy, flags)
end

-- États que ce module relève lui-même (construction, cinématique) ; appelé avant un lancer et 4 fois par seconde.
local function poll()
	local flags = 0
	if BuildController.IsBuilding() or GuidedBuildController.IsOpen() then
		flags = bit32.bor(flags, BUSY.Build)
	end
	if CinematicController.IsPlaying() then
		flags = bit32.bor(flags, BUSY.Cinematic)
	end
	if flags ~= polled then
		polled = flags
		if not busyFlushScheduled then
			flushBusy()
		end
	end
end

function SnowballController.SetBusy(reason: BusyReason, active: boolean)
	local bit = BUSY_BY_REASON[reason]
	if bit == nil then
		return
	end
	busy = if active then bit32.bor(busy, bit) else bit32.band(busy, bit32.bnot(bit))
	if not busyFlushScheduled then
		flushBusy()
	end
end

function SnowballController.Throw(): boolean
	if not isOn() then
		return false
	end
	poll()
	if not SnowballController.IsAvailable() then
		return false
	end
	local gate = inputGate
	if gate ~= nil and not gate() then
		return false
	end
	local now = os.clock()
	if now - lastThrowAt < currentGadget().interval + CADENCE_MARGIN then
		return false
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = Workspace.CurrentCamera
	if root == nil or not root:IsA("BasePart") or camera == nil then
		return false
	end
	local look = camera.CFrame.LookVector
	local direction = (look + Vector3.new(0, AIM_LIFT, 0)).Unit
	lastThrowAt = now
	Net.FireServer(Network.Names.SnowballThrow, (root :: BasePart).Position + HEAD_OFFSET, direction)
	return true
end

local function visualFolder(): Folder
	local existing = folder
	if existing ~= nil and existing.Parent ~= nil then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "MET_Snowballs"
	created.Parent = Workspace
	folder = created
	return created
end

local function snowPart(size: number): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * size
	part.Material = Enum.Material.Snow
	part.Color = SNOW_COLOR
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Petite gerbe : sphère qui grossit et s'efface (aucun effet de jeu).
local function puff(at: Vector3)
	local part = snowPart(0.8)
	part.Position = at
	part.Parent = visualFolder()
	local started = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function()
		local alpha = math.clamp((os.clock() - started) / PUFF_SECONDS, 0, 1)
		part.Size = Vector3.one * (0.8 + 2.2 * alpha)
		part.Transparency = alpha
		if alpha >= 1 then
			if connection then
				connection:Disconnect()
			end
			part:Destroy()
		end
	end)
end

local function drawBall(origin: Vector3, ball: Gadget.FlightBall)
	if visuals >= MAX_VISUALS then
		return
	end
	visuals += 1
	local part = snowPart(Snowball.BallRadius * 2)
	part.Position = origin
	part.Parent = visualFolder()
	local started = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		if t >= ball.time then
			if connection then
				connection:Disconnect()
			end
			part:Destroy()
			visuals -= 1
			if ball.kind ~= "None" then
				puff(ball.point)
			end
			return
		end
		part.Position = SnowballRules.PositionAt(origin, ball.velocity, Snowball.Gravity, t)
	end)
end

local function isFlight(payload: unknown): boolean
	if typeof(payload) ~= "table" then
		return false
	end
	local flight = payload :: any
	return typeof(flight.origin) == "Vector3" and typeof(flight.balls) == "table" and #flight.balls <= 3
end

local function onFlight(payload: unknown)
	if not isFlight(payload) then
		return
	end
	local flight = payload :: Gadget.SnowballFlight
	for _, ball in flight.balls do
		if typeof(ball) == "table" and typeof(ball.velocity) == "Vector3" and typeof(ball.time) == "number" then
			task.delay(math.clamp(ball.delay or 0, 0, 1), drawBall, flight.origin, ball)
		end
	end
	SnowballController.Flight:Fire(flight)
end

function SnowballController.Init() end

function SnowballController.Start()
	Net.OnClientEvent(Network.Names.SnowballFlight, onFlight)
	player:GetAttributeChangedSignal(ATTR.SnowballsOn):Connect(function()
		sentBusy = -1 -- renvoie l'état actuel au serveur quand le lancer est (re)proposé
		flushBusy()
	end)
	-- Relevé des états 4 fois par seconde, seulement quand le lancer est proposé (éteint : aucun travail).
	task.spawn(function()
		while true do
			task.wait(Snowball.BusySendInterval)
			if isOn() then
				poll()
			end
		end
	end)
	local action = InputController.GetAction("ThrowSnowball")
	if action then
		action.Pressed:Connect(function()
			SnowballController.Throw()
		end)
	end
end

return SnowballController
