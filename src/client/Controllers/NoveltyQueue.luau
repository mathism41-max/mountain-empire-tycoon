--!strict
-- NoveltyQueue : file d'attente UNIQUE des nouveautés du début côté client (DEC-157 point 5, DEC-158) : guides du projecteur, carrousel, répliques de Marcel, cadeau ×2, coffre de Marcel, boutons révélés, clé et secrets de Steve, aides futures. Une seule à l'écran, une nouveauté par minute au plus, calme après les grands moments, rien pendant la réparation ni la cinématique, pause si le joueur est absent. Propriétaire : lead-luau-developer.
--
-- Règles pures et valeurs : Utilities/NoveltyQueueRules, Config/NoveltyQueue (tests/unit/NoveltyQueue.spec).
-- Affichage seulement : rien n'est envoyé au serveur. L'argent, les prix et les achats n'y passent JAMAIS (DEC-158) ;
-- une nouveauté qui attend ne bloque jamais le jeu (le bouton reste utilisable, la plaque achetable).
--
-- Contexte lu à chaque demande :
-- - bloqué : cinématique (CinematicController.IsPlaying), réparation (attribut HeritageBoltPending, puis
--   RepairTailSeconds après le ProgressEvent « HeritageRepaired » tant que la cinématique n'a pas commencé), blocage
--   déclaré par un autre module (SetBlocked : aides de niveau 2 et 3 à venir, PLAN_AIDES §7.1) ;
-- - absent : aucune entrée (touche, bouton, stick hors zone morte, souris, toucher) depuis AbsentSeconds, ou fenêtre du
--   jeu en arrière-plan (WindowFocusReleased). Au retour, la file repart (calmes et écarts déjà écoulés comptent).
-- Calmes (Config/NoveltyQueue.Calm) : fin de la cinématique « Heritage » ; carnet (ProgressEvent « FreeBuildUnlocked »,
-- puis fin de la cinématique « Notebook* ») ; coffre de Marcel (calmAfter de l'entrée « MarcelChest », au Finish).
--
-- Aucun require de contrôleur au chargement (UI/Refonte et HeritageBoltController se requièrent l'un l'autre) :
-- CinematicController est requis dans Start (déjà chargé par Lifecycle).
--
-- API (les écrans de l'interface la trouvent par Controllers/NoveltyQueue, sans la requérir au chargement) :
--   NoveltyQueue.Ask(id): boolean      -- à appeler À CHAQUE TOUR tant que la nouveauté veut s'afficher ; vrai = à toi
--   NoveltyQueue.Peek(id): boolean     -- passerait maintenant (répliques opportunistes), sans faire la queue
--   NoveltyQueue.Begin(id)             -- à l'écran (après Peek)
--   NoveltyQueue.Finish(id)            -- partie de l'écran
--   NoveltyQueue.Withdraw(id)          -- n'est plus voulue (cible disparue)
--   NoveltyQueue.IsCurrent(id): boolean, NoveltyQueue.Current(): string?
--   NoveltyQueue.Calm(source)          -- grand moment (« Heritage », « Chest », « Notebook »)
--   NoveltyQueue.SetBlocked(reason, on)  -- point d'entrée des aides futures (lueur, manette dessinée)
--   NoveltyQueue.IsAbsent(): boolean, NoveltyQueue.IsBlocked(): boolean, NoveltyQueue.IdleSeconds(): number
--     (points d'entrée du futur détecteur « bloqué », PLAN_AIDES §7.3 : il lira l'absence ici)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local NoveltyQueueConfig = require(Shared:WaitForChild("Config"):WaitForChild("NoveltyQueue"))
local NoveltyQueueRules = require(Shared:WaitForChild("Utilities"):WaitForChild("NoveltyQueueRules"))

local ATTR = ClientContract.PlayerAttributes
local DEAD_ZONE = 0.2 -- stick : en deçà, ce n'est pas une entrée (dérive)
local TICK = 0.5 -- s : places libérées (hold) même si personne ne demande

local player = Players.LocalPlayer

local NoveltyQueue = {}

local state = NoveltyQueueRules.New()
local lastInputAt = os.clock()
local focused = true
local repairTailUntil = 0
local blockers: { [string]: boolean } = {}
local cinematic: any = nil -- Controllers/CinematicController (Start)

local function now(): number
	return os.clock()
end

local function cinematicPlaying(): boolean
	local controller = cinematic
	if controller == nil then
		return false
	end
	local ok, playing = pcall(controller.IsPlaying)
	return ok and playing == true
end

local function repairing(): boolean
	if player:GetAttribute(ATTR.HeritageBoltPending) == true then
		return true
	end
	return now() < repairTailUntil and not cinematicPlaying()
end

function NoveltyQueue.IsBlocked(): boolean
	if next(blockers) ~= nil then
		return true
	end
	return cinematicPlaying() or repairing()
end

function NoveltyQueue.IdleSeconds(): number
	return now() - lastInputAt
end

function NoveltyQueue.IsAbsent(): boolean
	return not focused or NoveltyQueue.IdleSeconds() >= NoveltyQueueConfig.AbsentSeconds
end

local function context(): NoveltyQueueRules.Context
	return { now = now(), blocked = NoveltyQueue.IsBlocked(), absent = NoveltyQueue.IsAbsent() }
end

function NoveltyQueue.Ask(id: string): boolean
	return NoveltyQueueRules.Ask(state, NoveltyQueueConfig, id, context())
end

function NoveltyQueue.Peek(id: string): boolean
	return NoveltyQueueRules.Peek(state, NoveltyQueueConfig, id, context())
end

function NoveltyQueue.Begin(id: string)
	if typeof(id) == "string" and id ~= "" then
		NoveltyQueueRules.Begin(state, NoveltyQueueConfig, id, now())
	end
end

function NoveltyQueue.Finish(id: string)
	NoveltyQueueRules.Finish(state, NoveltyQueueConfig, id, now())
end

function NoveltyQueue.Withdraw(id: string)
	NoveltyQueueRules.Withdraw(state, NoveltyQueueConfig, id, now())
end

function NoveltyQueue.IsCurrent(id: string): boolean
	return state.current == id
end

function NoveltyQueue.Current(): string?
	return state.current
end

function NoveltyQueue.Calm(source: string)
	NoveltyQueueRules.Calm(state, NoveltyQueueConfig, source, now())
end

function NoveltyQueue.InCalm(): boolean
	return NoveltyQueueRules.InCalm(state, now())
end

function NoveltyQueue.SetBlocked(reason: string, on: boolean)
	if typeof(reason) ~= "string" or reason == "" then
		return
	end
	blockers[reason] = if on then true else nil
end

-- ===== Entrées du joueur (absence) =====

local function touch()
	lastInputAt = now()
end

local function onInputChanged(input: InputObject)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
		touch()
	elseif kind.Name:sub(1, 7) == "Gamepad" then
		if input.Position.Magnitude > DEAD_ZONE then
			touch()
		end
	end
end

-- ===== Cycle de vie =====

function NoveltyQueue.Init() end

function NoveltyQueue.Start()
	local folder = script.Parent
	local module = folder:FindFirstChild("CinematicController")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			cinematic = result
		else
			warn(`[NoveltyQueue] CinematicController non chargé : {result}`)
		end
	end
	UserInputService.InputBegan:Connect(touch)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
	end)
	UserInputService.WindowFocused:Connect(function()
		focused = true
		touch()
	end)
	-- Menu de Roblox ouvert : le joueur n'est pas « absent » (il lit), mais rien de nouveau ne s'ouvre dessous.
	GuiService.MenuOpened:Connect(function()
		NoveltyQueue.SetBlocked("RobloxMenu", true)
	end)
	GuiService.MenuClosed:Connect(function()
		NoveltyQueue.SetBlocked("RobloxMenu", false)
		touch()
	end)
	if cinematic and cinematic.Ended then
		cinematic.Ended:Connect(function(info: any)
			local id = if typeof(info) == "table" then info.id else nil
			if id == "Heritage" then
				NoveltyQueue.Calm("Heritage")
			elseif typeof(id) == "string" and string.sub(id, 1, 8) == "Notebook" then
				NoveltyQueue.Calm("Notebook")
			end
		end)
	end
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		local kind = if typeof(payload) == "table" then (payload :: any).kind else nil
		if kind == "HeritageRepaired" then
			repairTailUntil = now() + NoveltyQueueConfig.RepairTailSeconds
		elseif kind == "FreeBuildUnlocked" then
			NoveltyQueue.Calm("Notebook") -- cinématique désactivée : le calme part quand même ; sinon prolongé à sa fin
		end
	end)
	if not ok then
		warn(`[NoveltyQueue] ProgressEvent non suivi : {err}`)
	end
	task.spawn(function()
		while true do
			task.wait(TICK)
			local okTick, errTick = pcall(NoveltyQueueRules.Tick, state, NoveltyQueueConfig, now())
			if not okTick then
				warn(`[NoveltyQueue] {errTick}`)
			end
		end
	end)
end

return NoveltyQueue
