--!strict
-- MovementController : sprint maintenu (DEC-061) : lit la touche (L3, Maj gauche, bouton tactile), décide s'il est permis ici, et envoie l'INTENTION SprintSet au serveur, qui fixe la vitesse. Propriétaire : lead-luau-developer.
--
-- - Touches : action Sprint de Config/InputActions (contexte Explore : manette ButtonL3, clavier LeftShift).
--   Tactile : bouton créé par ContextActionService (BindAction avec bouton tactile, sans touche), seulement quand le sprint
--   est permis ; exception à la règle D6 (Input Action System) demandée par le Studio Director pour éviter un nouvel
--   écran de l'ui-ux. Libellé : Strings.Actions.Sprint si l'ui-ux l'ajoute, sinon « Courir ».
-- - Permis seulement à pied (Utilities/MovementRules.ClientContext) : ni construction (BuildController.IsBuilding,
--   plateau GuidedBuildController.IsOpen), ni menu / gel en exploration (BuildController.IsPaused), ni dameuse
--   (GroomerController.IsDriving), ni assis (Humanoid.Sit), ni cinématique (CinematicController.IsPlaying).
-- - Réseau : seulement les CHANGEMENTS d'état, au plus un envoi toutes les Config/Movement.SprintSendInterval s
--   (MovementRules.ShouldSend) ; l'état voulu le plus récent part dès que l'écart est écoulé (rien n'est perdu).
--   Aucune vitesse n'est envoyée ni écrite ici : Services/MovementService décide (20, sprint 28, boost 40).
-- - Vérification à chaque changement de la touche et toutes les CHECK_INTERVAL s (contexte qui change sans touche).
--
-- API :
--   MovementController.IsSprintWanted(): boolean   -- dernière intention envoyée au serveur (aides, diagnostic)

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = require(Shared:WaitForChild("Config"):WaitForChild("Movement"))
local MovementRules = require(Shared:WaitForChild("Utilities"):WaitForChild("MovementRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local CHECK_INTERVAL = 0.1
local TOUCH_LABEL_FALLBACK = "Courir"

local player = Players.LocalPlayer

local MovementController = {}

local sent = false -- dernière intention envoyée (le serveur part de « pas de sprint » à chaque personnage)
local lastSentAt = -math.huge
local touchHeld = false
local touchBound = false

local function touchLabel(): string
	local value = (Strings.Actions :: any).Sprint
	return if typeof(value) == "string" then value else TOUCH_LABEL_FALLBACK
end

local function currentContext(): MovementRules.MoveContext
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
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

local function onTouch(_name: string, inputState: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	touchHeld = inputState == Enum.UserInputState.Begin or inputState == Enum.UserInputState.Change
	return Enum.ContextActionResult.Sink
end

-- Bouton tactile visible seulement quand le sprint est permis (sinon il encombrerait la construction ou la dameuse).
local function setTouchButton(wanted: boolean)
	if wanted == touchBound then
		return
	end
	touchBound = wanted
	touchHeld = false
	local name = Movement.SprintTouchAction
	if wanted then
		local ok, err = pcall(function()
			ContextActionService:BindAction(name, onTouch, true)
			ContextActionService:SetTitle(name, touchLabel())
		end)
		if not ok then
			warn(`[Movement] Bouton tactile du sprint non créé : {err}`)
		end
	else
		pcall(function()
			ContextActionService:UnbindAction(name)
		end)
	end
end

local function evaluate()
	local allowed = MovementRules.CanSprint(currentContext())
	setTouchButton(allowed and UserInputService.TouchEnabled)
	local held = InputController.GetState("Sprint") == true or touchHeld
	local desired = allowed and held
	local now = os.clock()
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
	local action = InputController.GetAction("Sprint")
	if action then
		action.StateChanged:Connect(function()
			-- Après la mise à jour du cache d'InputController (connecté avant nous, à son Init).
			task.defer(evaluate)
		end)
	else
		warn("[Movement] Action Sprint absente : sprint désactivé au clavier et à la manette")
	end
	player.CharacterAdded:Connect(function()
		-- Le serveur oublie le sprint à chaque personnage : on repart du même état.
		sent = false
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
