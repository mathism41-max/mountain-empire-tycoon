--!strict
-- SceneKit : petits outils communs aux mises en scène courtes de la « nouvelle boucle du début » (écran du PC, plan de la réparation) : contrôles du personnage coupés puis rendus, contexte d'entrées à part, caméra interpolée, attente passable. Propriétaire : lead-luau-developer.
--
-- - Contrôles : ControlModule du PlayerModule de Roblox s'il existe (sinon rien : la scène reste jouable).
-- - Entrées : un InputContext prioritaire et « Sink » par scène (Input Action System), éteint par défaut ; touches
--   données par leur nom (Enum.KeyCode). Sans lui (erreur de création), la scène garde ses boutons à l'écran.
-- - Caméra : seulement si elle est Scriptable (un autre script qui la reprend n'est jamais contrarié).
--
-- API publique :
--   SceneKit.SetControls(on)
--   SceneKit.NewInput(name, priority, bindings, onAction): Input   -- Input.Enable(on)
--   SceneKit.TweenCamera(info, goal)                                -- attend la fin
--   SceneKit.Part(parent, name, size, color, cframe): Part          -- pièce de décor, sans collision ni ombre

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local InputActions =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("InputActions"))

local SceneKit = {}

export type Input = { Enable: (on: boolean) -> () }

local player = Players.LocalPlayer
local controls: any = nil -- ControlModule du PlayerModule de Roblox (module du moteur sans type exporté)

local function getControls(): any
	if controls ~= nil then
		return controls
	end
	local ok, result = pcall(function()
		local scripts = player:FindFirstChild("PlayerScripts")
		local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
		if module and module:IsA("ModuleScript") then
			local api = (require :: any)(module)
			if typeof(api) == "table" and typeof(api.GetControls) == "function" then
				return api:GetControls()
			end
		end
		return nil
	end)
	controls = if ok then result else nil
	return controls
end

function SceneKit.SetControls(on: boolean)
	local module = getControls()
	if module then
		pcall(function()
			if on then
				module:Enable()
			else
				module:Disable()
			end
		end)
	end
end

function SceneKit.NewInput(
	name: string,
	priority: number,
	bindings: { [string]: { string } },
	onAction: (action: string) -> ()
): Input
	local context: InputContext? = nil
	local ok, err = pcall(function()
		local made = Instance.new("InputContext")
		made.Name = name
		made.Priority = priority
		made.Sink = true
		made.Enabled = false
		for actionName, keys in bindings do
			local action = Instance.new("InputAction")
			action.Name = `{name}{actionName}`
			action.Type = Enum.InputActionType.Bool
			for index, keyName in keys do
				local binding = Instance.new("InputBinding")
				binding.Name = `{actionName}_{index}`
				binding.KeyCode = (Enum.KeyCode :: any)[keyName] -- `any` : énumération indexée par son nom
				binding.Parent = action
			end
			action.Parent = made
			action.Pressed:Connect(function()
				onAction(actionName)
			end)
		end
		made.Parent = ReplicatedStorage:FindFirstChild(InputActions.FolderName) or script
		context = made
	end)
	if not ok then
		warn(`[SceneKit] contexte d'entrées {name} non créé : {err}`)
	end
	return {
		Enable = function(on: boolean)
			local input = context
			if input and input.Enabled ~= on then
				input.Enabled = on
			end
		end,
	}
end

function SceneKit.TweenCamera(info: TweenInfo, goal: CFrame)
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local tween = TweenService:Create(camera, info, { CFrame = goal })
	tween:Play()
	tween.Completed:Wait()
	tween:Destroy()
end

function SceneKit.Part(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Parent = parent
	return p
end

return SceneKit
