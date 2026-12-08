--!strict
-- MovementController : course SANS bouton (DEC-071 point 3) : lit l'amplitude du déplacement demandé (stick, joystick tactile, clavier), décide si le joueur veut courir et s'il le peut ici, et envoie l'INTENTION SprintSet au serveur, qui fixe la vitesse. Propriétaire : lead-luau-developer.
--
-- - Course voulue (Utilities/MovementRules.RunWanted) : manette et tactile : stick gauche (ou joystick tactile) poussé
--   au maximum (amplitude >= Config/Movement.RunStartMagnitude 0,9 ; on repasse à la marche sous RunStopMagnitude
--   0,8) ; clavier : déplacement maintenu Config/Movement.KeyboardRunDelay s (0,6). Plus aucune touche ni bouton
--   tactile (DEC-061 L3 / Maj / « Courir » retirés).
-- - Amplitude : vecteur de déplacement du ControlModule de Roblox (PlayerModule:GetControls():GetMoveVector(),
--   analogique pour le stick et le joystick tactile) ; repli : Humanoid.MoveDirection. Appareil :
--   InputController.GetDevice().
-- - Permise seulement à pied (MovementRules.ClientContext) : ni construction (BuildController.IsBuilding, plateau
--   GuidedBuildController.IsOpen), ni menu / gel en exploration (BuildController.IsPaused), ni dameuse
--   (GroomerController.IsDriving), ni assis (Humanoid.Sit), ni cinématique (CinematicController.IsPlaying). Pendant un
--   gel, l'intention envoyée est « pas de course » ; la vitesse du serveur reçue pendant le gel est absorbée par
--   BuildController (le personnage reste figé).
-- - Réseau : seulement les CHANGEMENTS d'état, au plus un envoi toutes les Config/Movement.SprintSendInterval s
--   (MovementRules.ShouldSend) ; l'état voulu le plus récent part dès que l'écart est écoulé (rien n'est perdu).
--   Aucune vitesse n'est envoyée ni écrite ici : Services/MovementService décide (20, course 32, ×2 40) et fait
--   monter la vitesse en douceur.
--
-- API :
--   MovementController.IsSprintWanted(): boolean   -- dernière intention envoyée au serveur (aides, diagnostic)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = require(Shared:WaitForChild("Config"):WaitForChild("Movement"))
local MovementRules = require(Shared:WaitForChild("Utilities"):WaitForChild("MovementRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local CHECK_INTERVAL = 0.05
local PLAYER_MODULE_WAIT_SECONDS = 10

local player = Players.LocalPlayer

local MovementController = {}

local sent = false -- dernière intention envoyée (le serveur part de « pas de course » à chaque personnage)
local lastSentAt = -math.huge
local running = false -- course voulue au pas précédent (hystérésis de RunWanted)
local moveSince: number? = nil -- début du déplacement maintenu (clavier)
-- ControlModule du PlayerModule de Roblox : module du moteur sans type exporté (`any` assumé), lu seulement.
local controls: any = nil

local function loadControls()
	local ok, result = pcall(function(): any
		local scripts = player:WaitForChild("PlayerScripts", PLAYER_MODULE_WAIT_SECONDS)
		local module = if scripts then scripts:WaitForChild("PlayerModule", PLAYER_MODULE_WAIT_SECONDS) else nil
		if module and module:IsA("ModuleScript") then
			return (require(module) :: any):GetControls()
		end
		return nil
	end)
	if ok and result ~= nil then
		controls = result
	else
		warn(`[Movement] ControlModule introuvable : repli sur Humanoid.MoveDirection ({result})`)
	end
end

-- Amplitude du déplacement demandé (0..1).
local function moveMagnitude(humanoid: Humanoid): number
	local module = controls
	if module ~= nil then
		local ok, vector = pcall(function(): any
			return module:GetMoveVector()
		end)
		if ok and typeof(vector) == "Vector3" then
			return math.min(vector.Magnitude, 1)
		end
	end
	return math.min(humanoid.MoveDirection.Magnitude, 1)
end

local function currentContext(humanoid: Humanoid?): MovementRules.MoveContext
	return MovementRules.ClientContext({
		alive = humanoid ~= nil and humanoid.Health > 0,
		cinematic = CinematicController.IsPlaying(),
		groomer = GroomerController.IsDriving(),
		seated = humanoid ~= nil and humanoid.Sit,
		building = BuildController.IsBuilding(),
		tray = GuidedBuildController.IsOpen(),
		paused = BuildController.IsPaused(),
	})
end

local function evaluate()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local now = os.clock()
	local magnitude = if humanoid then moveMagnitude(humanoid) else 0
	if magnitude > Movement.MoveDeadzone then
		moveSince = moveSince or now
	else
		moveSince = nil
	end
	running = MovementRules.RunWanted({
		device = InputController.GetDevice(),
		magnitude = magnitude,
		heldSeconds = if moveSince then now - moveSince else 0,
		running = running,
	})
	local desired = running and MovementRules.CanSprint(currentContext(humanoid))
	if MovementRules.ShouldSend(desired, sent, lastSentAt, now, Movement.SprintSendInterval) then
		sent = desired
		lastSentAt = now
		Net.FireServer(Network.Names.SprintSet, desired)
	end
end

function MovementController.IsSprintWanted(): boolean
	return sent
end

function MovementController.Init() end

function MovementController.Start()
	task.spawn(loadControls)
	player.CharacterAdded:Connect(function()
		-- Le serveur oublie la course à chaque personnage : on repart du même état.
		sent = false
		running = false
		moveSince = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			local ok, err = pcall(evaluate)
			if not ok then
				warn(`[Movement] {err}`)
			end
		end
	end)
end

return MovementController
