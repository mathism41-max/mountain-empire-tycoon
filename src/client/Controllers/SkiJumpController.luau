--!strict
-- SkiJumpController : commande de saut sur skis (Croix / Espace) par l'Input Action System (D6), active seulement en mode Skis ; pose Humanoid.Jump quand la porte du saut de SkiController est ouverte. Propriétaire : lead-luau-developer.
--
-- Pourquoi (Play du 2026-12-09) : le place n'a pas de PlayerModule (« ControlModule introuvable ») ; rien ne prouvait
-- que les contrôles du personnage posent Humanoid.Jump sur Croix / Espace. Cette action le fait elle-même, SANS
-- dépendre d'eux. Si les contrôles du personnage sautent aussi, les deux écritures tombent dans la même image : un
-- seul saut (Humanoid.Jump est un drapeau ; SkiController ignore un 2e décollage avant JumpCooldown).
-- - Contexte `SkiJump` créé ICI (pas dans Config/InputActions, fichier tenu ailleurs) : priorité 900 (sous Explore,
--   1 000, sans Sink), Sink = false (ne retire jamais Croix / Espace aux contrôles du personnage). Les contextes
--   prioritaires avec Sink (Build, Tray, Cinematic, Groomer) gardent leurs touches : pas de saut dans un menu.
--   Actif seulement quand SkiController.GetMode() == "Skis" (signal ModeChanged).
-- - Appui : rien si la porte est fermée (SkiController.GetJumpBlock() ~= "Open") : jamais de Humanoid.Jump laissé à
--   vrai qui partirait plus tard (à pied, hors neige). Porte fermée : journal `[Skis] saut refusé (<raison>)` au plus
--   toutes les REFUSAL_LOG_SECONDS s.
-- - Diagnostic : attribut LOCAL du Player SkiFeel.Diag.JumpPresses (SkiFeelJumpPresses) = appuis reçus sur skis.
--   0 alors que la touche est pressée : l'appui n'arrive pas (liaison refusée -> avertissement `[SkiJump]`, contexte
--   prioritaire actif). Raison d'une porte fermée : SkiFeel.Diag.JumpBlock (écrit par SkiController).
-- - Tactile : pas de bouton ici (bouton « Sauter » du HUD à prévoir par l'ui-ux : action `SkiJump`, GetAction).
--
-- API :
--   SkiJumpController.GetAction(): InputAction?   -- action `SkiJump` (Bool), pour un bouton tactile (InputBinding.UIButton)
--   SkiJumpController.GetPresses(): number        -- appuis reçus sur skis depuis le démarrage

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputActions = require(Shared:WaitForChild("Config"):WaitForChild("InputActions"))
local SkiFeel = require(Shared:WaitForChild("Config"):WaitForChild("SkiFeel"))

local SkiController = require(script.Parent:WaitForChild("SkiController"))

local CONTEXT_NAME = "SkiJump"
local ACTION_NAME = "SkiJump"
local CONTEXT_PRIORITY = 900 -- sous Explore (1 000) : n'a rien à disputer, les menus (Sink) passent devant
local BINDINGS: { string } = { "ButtonA", "Space" } -- Croix (PS5 d'abord, D6), puis clavier
local REFUSAL_LOG_SECONDS = 1
local PRESSES_ATTRIBUTE = SkiFeel.Diag.JumpPresses

local player = Players.LocalPlayer

local SkiJumpController = {}

local context: InputContext? = nil
local action: InputAction? = nil
local presses = 0
local lastRefusalLogAt = -math.huge

local function onPressed()
	if SkiController.GetMode() ~= "Skis" then
		return
	end
	presses += 1
	player:SetAttribute(PRESSES_ATTRIBUTE, presses)
	local block = SkiController.GetJumpBlock()
	if block ~= "Open" then
		local now = os.clock()
		if now - lastRefusalLogAt >= REFUSAL_LOG_SECONDS then
			lastRefusalLogAt = now
			print(`[Skis] saut refusé ({block})`)
		end
		return
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then
		humanoid.Jump = true
	end
end

local function build(parent: Instance)
	local newContext = Instance.new("InputContext")
	newContext.Name = CONTEXT_NAME
	newContext.Priority = CONTEXT_PRIORITY
	newContext.Sink = false
	newContext.Enabled = false
	local newAction = Instance.new("InputAction")
	newAction.Name = ACTION_NAME
	newAction.Type = Enum.InputActionType.Bool
	for index, keyName in BINDINGS do
		local ok, err = pcall(function()
			local binding = Instance.new("InputBinding")
			binding.Name = `{ACTION_NAME}_{index}`
			binding.KeyCode = (Enum.KeyCode :: any)[keyName] -- `any` : indexation d'une énumération par son nom
			binding.Parent = newAction
		end)
		if not ok then
			warn(`[SkiJump] liaison {keyName} non créée : {err}`)
		end
	end
	newAction.Parent = newContext
	newContext.Parent = parent
	newAction.Pressed:Connect(onPressed)
	context = newContext
	action = newAction
end

local function onMode(mode: string)
	local current = context
	if current then
		current.Enabled = mode == "Skis"
	end
end

function SkiJumpController.GetAction(): InputAction?
	return action
end

function SkiJumpController.GetPresses(): number
	return presses
end

function SkiJumpController.Init() end

function SkiJumpController.Start()
	-- Dossier local des contextes (créé par InputController.Init, qui passe avant tout Start) ; repli : ce module.
	local parent = ReplicatedStorage:FindFirstChild(InputActions.FolderName) or script
	local ok, err = pcall(build, parent)
	if not ok then
		warn(`[SkiJump] contexte non créé : {err} (saut seulement par les contrôles du personnage)`)
		return
	end
	player:SetAttribute(PRESSES_ATTRIBUTE, presses)
	SkiController.ModeChanged:Connect(onMode)
	onMode(SkiController.GetMode())
end

return SkiJumpController
