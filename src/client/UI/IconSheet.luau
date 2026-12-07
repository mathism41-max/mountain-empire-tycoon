--!strict
-- IconSheet : planche de contrôle de TOUS les pictogrammes d'UI/Icons (clé, pictogramme, points de code), pour vérifier d'une capture sur PS5 / télé quels emoji la police de Roblox affiche. Outil de débogage, jamais en production. Propriétaire : ui-ux (écrit par lead-luau-developer le 2026-12-07, passe PS5).
-- Relecture ui-ux du 2026-12-07, constats 4, 5 et 13.
-- Autorisé seulement en Studio ou dans une place de TEST publiée (Config/Deployment.TestPlaceIds, jamais une place de
-- production) : sinon Bind ne fait rien. Ouverture / fermeture :
--   - attribut LOCAL du joueur « MET_DebugIcons » (barre de commande en mode Client :
--     game.Players.LocalPlayer:SetAttribute("MET_DebugIcons", true)) ;
--   - manette (place de test sur la console) : appuyer sur L3 + R3 ensemble (bascule).
-- Aucune intention envoyée au serveur ; aucune boucle par image (création à l'ouverture, destruction à la fermeture).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Deployment = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Deployment"))

local Icons = require(script.Parent:WaitForChild("Icons"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local ATTRIBUTE = "MET_DebugIcons"
local COLUMNS = 9

local IconSheet = {}

local gui: ScreenGui? = nil
local bound = false

function IconSheet.IsAllowed(): boolean
	if RunService:IsStudio() then
		return true
	end
	local placeId = game.PlaceId
	return Deployment.TestPlaceIds[placeId] == true and Deployment.ProductionPlaceIds[placeId] ~= true
end

-- « U+1F4BA U+FE0F » : points de code d'un pictogramme (diagnostic d'un rectangle vide).
local function codePoints(text: string): string
	local parts: { string } = {}
	local ok = pcall(function()
		for _, code in utf8.codes(text) do
			table.insert(parts, string.format("U+%04X", code))
		end
	end)
	return if ok then table.concat(parts, " ") else "?"
end

local function label(parent: Instance, name: string, text: string, props: { [string]: any }): TextLabel
	local created = Instance.new("TextLabel")
	created.Name = name
	created.BackgroundTransparency = 1
	created.FontFace = Theme.Fonts.Bold
	created.TextColor3 = C.Snow
	created.TextScaled = true
	created.Text = text
	for key, value in props do
		(created :: any)[key] = value
	end
	created.Parent = parent
	return created
end

function IconSheet.Show()
	if gui ~= nil or not IconSheet.IsAllowed() then
		return
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local keys = Icons.Keys()
	local screen = Instance.new("ScreenGui")
	screen.Name = "MET_IconSheet"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 200
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = C.Night
	back.BorderSizePixel = 0
	back.Parent = screen
	label(back, "Title", Strings.Fill(Strings.IconSheet.Title, { count = #keys }), {
		Position = UDim2.fromScale(0.05, 0.02),
		Size = UDim2.fromScale(0.6, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label(back, "Close", Strings.IconSheet.Close, {
		Position = UDim2.fromScale(0.62, 0.025),
		Size = UDim2.fromScale(0.33, 0.04),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0.05, 0.09)
	grid.Size = UDim2.fromScale(0.9, 0.86) -- zone sûre TV (5 %)
	grid.Parent = back
	local rows = math.max(1, math.ceil(#keys / COLUMNS))
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(1 / COLUMNS - 0.006, 1 / rows - 0.01)
	layout.CellPadding = UDim2.fromScale(0.006, 0.01)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for index, key in keys do
		local spec = Icons.Get(key)
		local cell = Instance.new("Frame")
		cell.Name = key
		cell.LayoutOrder = index
		cell.BackgroundColor3 = C.NightDeep
		cell.BorderSizePixel = 0
		cell.Parent = grid
		Icons.Make(cell, key, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.04),
			Size = UDim2.fromScale(0.9, 0.55),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
		})
		label(cell, "Key", key, { Position = UDim2.fromScale(0.03, 0.6), Size = UDim2.fromScale(0.94, 0.2) })
		local detail = if spec.image ~= ""
			then Strings.IconSheet.Image
			elseif spec.drawn ~= nil then Strings.IconSheet.Drawn
			else codePoints(spec.glyph)
		label(cell, "Code", detail, {
			Position = UDim2.fromScale(0.03, 0.8),
			Size = UDim2.fromScale(0.94, 0.17),
			FontFace = Theme.Fonts.Medium,
			TextColor3 = C.Frost,
		})
	end
	screen.Parent = playerGui
	gui = screen
end

function IconSheet.Hide()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function IconSheet.Toggle()
	if gui then
		IconSheet.Hide()
	else
		IconSheet.Show()
	end
end

-- Branche l'attribut MET_DebugIcons et L3 + R3 (une fois). Rien hors de Studio et des places de test.
function IconSheet.Bind()
	if bound or not IconSheet.IsAllowed() then
		return
	end
	bound = true
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
		if player:GetAttribute(ATTRIBUTE) == true then
			IconSheet.Show()
		else
			IconSheet.Hide()
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local other = if input.KeyCode == Enum.KeyCode.ButtonL3
			then Enum.KeyCode.ButtonR3
			elseif input.KeyCode == Enum.KeyCode.ButtonR3 then Enum.KeyCode.ButtonL3
			else nil
		if other and UserInputService:IsGamepadButtonDown(input.UserInputType, other) then
			IconSheet.Toggle()
		end
	end)
end

return table.freeze(IconSheet)
