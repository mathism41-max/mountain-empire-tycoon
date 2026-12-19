--!strict
-- GreenMockupController : F4 en Studio = entrer dans la maquette grise du palier vert (Services/GreenMockupService) ou en sortir ; petit panneau de comparaison (PC A/B, hôtel A/B, retour au départ). Propriétaire : lead-luau-developer.
-- Rien hors de Studio, rien à l'écran avant F4. Panneau d'outil : volontairement sans le style du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GreenMockup = require(Shared:WaitForChild("Config"):WaitForChild("GreenMockup"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local ORDER: { GreenMockup.ChoiceId } = { "Pc", "Hotel" }
local ON = Color3.fromRGB(232, 168, 74)
local OFF = Color3.fromRGB(70, 74, 84)

local GreenMockupController = {}

local panel: ScreenGui? = nil

local function button(parent: Instance, order: number, text: string, color: Color3, onPress: () -> ())
	local made = Instance.new("TextButton")
	made.Name = `Button{order}`
	made.LayoutOrder = order
	made.Size = UDim2.new(1, 0, 0, 34)
	made.BackgroundColor3 = color
	made.TextColor3 = Color3.new(1, 1, 1)
	made.Font = Enum.Font.GothamBold
	made.TextSize = 15
	made.Text = text
	made.Parent = parent
	made.Activated:Connect(onPress)
end

local function show(remote: RemoteEvent, picked: { [string]: string })
	if panel then
		panel:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MET_GreenMockupPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 90
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.Position = UDim2.new(0, 12, 0.5, 0)
	box.Size = UDim2.fromOffset(340, 0)
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
	box.BackgroundTransparency = 0.15
	box.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = box
	local order = 0
	for _, id in ORDER do
		local choice = GreenMockup.Choices[id]
		for _, variant in { "A", "B" } :: { GreenMockup.Variant } do
			order += 1
			local chosen = picked[id] == variant
			button(
				box,
				order,
				`{choice.name} {variant} : {choice.places[variant]}`,
				if chosen then ON else OFF,
				function()
					remote:FireServer(id, variant)
				end
			)
		end
	end
	button(box, order + 1, "Revenir au départ", OFF, function()
		remote:FireServer("Spawn")
	end)
	button(box, order + 2, "Quitter la maquette (F4)", OFF, function()
		remote:FireServer("Toggle")
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	panel = gui
end

function GreenMockupController.Start()
	if not RunService:IsStudio() then
		return
	end
	local remote = ReplicatedStorage:WaitForChild("MET_GreenMockup", 30)
	local action = InputController.GetAction("DebugGreenMockup")
	if action == nil or remote == nil or not remote:IsA("RemoteEvent") then
		warn("[GreenMockup] raccourci F4 inactif")
		return
	end
	action.Pressed:Connect(function()
		remote:FireServer("Toggle")
	end)
	remote.OnClientEvent:Connect(function(picked: { [string]: string }?, arrival: CFrame?)
		if picked == nil then
			if panel then
				panel:Destroy()
				panel = nil
			end
			return
		end
		if panel == nil and arrival == nil then
			return -- un autre joueur compare : rien à l'écran ici
		end
		show(remote, picked)
		local camera = Workspace.CurrentCamera
		if arrival and camera then -- regard vers les pistes, comme à l'apparition
			camera.CFrame = CFrame.lookAt(arrival * Vector3.new(0, 6, 13), arrival * Vector3.new(0, 2, -20))
		end
	end)
end

return GreenMockupController
