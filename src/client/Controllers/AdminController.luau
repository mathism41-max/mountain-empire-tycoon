--!strict
-- AdminController : mini menu admin du créateur (2026-12-08), à la manette d'abord. Propriétaire : lead-luau-developer.
--
-- - Visible seulement si le serveur a posé l'attribut Player « IsAdmin » (AdminService vérifie le UserId ; le client
--   n'envoie que des intentions, ignorées pour les autres joueurs).
-- - R3 maintenu 1 s (manette) ou F6 : ouvre / ferme le panneau (2026-12-10 : R3 court = Carte). Panneau ouvert (contexte Admin, prioritaire) :
--   Carré (1) vitesse x2, Triangle (2) nuit / jour, Rond ou F6 ferme.
-- - DEC-104 : R1 (5) passe au filtre d'image suivant (ImageGradeController ; local, rien n'est envoyé au serveur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local ImageGradeController = require(script.Parent:WaitForChild("ImageGradeController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local player = Players.LocalPlayer

local AdminController = {}

local gui: ScreenGui? = nil
local label: TextLabel? = nil
local open = false

local function text(): string
	local speed = if player:GetAttribute("AdminSpeed") == true then "OUI" else "non"
	local state = DayCycleController.GetState()
	local night = state ~= nil and state.phase == "Night"
	return `ADMIN\n□  Vitesse ×2 : {speed}\n△  {if night then "Passer au jour" else "Passer à la nuit"}\n✕  Lancer une Fête\n`
		.. `R1  Filtre d'image : {ImageGradeController.Current().Label}\n○  Fermer`
end

local function refresh()
	if label then
		label.Text = text()
	end
end

local function ensureGui(): ScreenGui
	if gui then
		return gui
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "MET_Admin"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 50
	screen.Enabled = false
	local box = Instance.new("TextLabel")
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.Position = UDim2.new(0, 24, 0.5, 0)
	box.Size = UDim2.fromOffset(420, 280)
	box.BackgroundColor3 = Color3.fromRGB(16, 24, 40)
	box.BackgroundTransparency = 0.15
	box.TextColor3 = Color3.fromRGB(240, 244, 250)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 24
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextWrapped = true
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.Parent = box
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = box
	box.Parent = screen
	screen.Parent = player:WaitForChild("PlayerGui")
	gui, label = screen, box
	return screen
end

local function setOpen(value: boolean)
	if value and player:GetAttribute("IsAdmin") ~= true then
		return
	end
	open = value
	ensureGui().Enabled = value
	InputController.SetContext("Admin", value)
	refresh()
end

local function onPressed(name: any, callback: () -> ())
	local action = InputController.GetAction(name)
	if action then
		action.Pressed:Connect(callback)
	end
end

function AdminController.Init() end

function AdminController.Start()
	onPressed("AdminMenu", function()
		setOpen(not open)
	end)
	-- 2026-12-10 (créateur) : R3 maintenu 1 s (action ToggleMap) ouvre / ferme le menu ; un appui court reste la Carte
	-- (UiController l'ouvre au relâchement pour le compte admin).
	local mapAction = InputController.GetAction("ToggleMap")
	if mapAction then
		local holdToken = 0
		mapAction.Pressed:Connect(function()
			if player:GetAttribute("IsAdmin") ~= true then
				return
			end
			holdToken += 1
			local mine = holdToken
			task.delay(1, function()
				if holdToken == mine then
					setOpen(not open)
				end
			end)
		end)
		mapAction.Released:Connect(function()
			holdToken += 1
		end)
	end
	onPressed("AdminClose", function()
		setOpen(false)
	end)
	onPressed("AdminSpeed", function()
		if open then
			Net.FireServer(Network.Names.AdminCommand, "Speed")
		end
	end)
	onPressed("AdminParty", function()
		if open then
			Net.FireServer(Network.Names.AdminCommand, "Party")
		end
	end)
	onPressed("AdminMission", function()
		if open then
			Net.FireServer(Network.Names.AdminCommand, "Mission")
		end
	end)
	onPressed("AdminFilter", function()
		if open then
			ImageGradeController.Cycle()
			refresh()
		end
	end)
	onPressed("AdminNight", function()
		if open then
			Net.FireServer(Network.Names.AdminCommand, "Night")
			task.delay(1.2, refresh)
		end
	end)
	player:GetAttributeChangedSignal("AdminSpeed"):Connect(refresh)
	DayCycleController.PhaseChanged:Connect(function()
		refresh()
	end)
end

return AdminController
