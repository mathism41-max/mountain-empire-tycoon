--!strict
-- KidPassView : VUE MINIMALE du forfait de l'enfant (prénom, « Forfait journée », station du joueur, date du jour), ouverte par « Voir son forfait » ; à reprendre par ui-ux. Propriétaire : lead-luau-developer (vue provisoire, écrite dans src/client/UI avec accord du Studio Director ; à transmettre à ui-ux).
--
-- Contrat : Types/KidPass (données, interface attendue). Branché par Controllers/KidPassController.
-- À FAIRE par ui-ux : charte Carnet de Steve complète, textes dans UI/Strings (ici en local, marqués « Strings »),
-- invite du bas de l'écran quand WorldPrompt.IsScreen("KidPass"), son d'ouverture, mise en forme de la date.
--
-- Règles :
-- - Affichage seulement : aucune intention envoyée, aucune donnée de jeu (tout est local).
-- - Fermeture : 2e appui sur Carré / E (KidPassController), toucher ou cliquer la carte, ou ViewMaxSeconds (contrôleur).
-- - Mouvement : la carte monte de 24 px et apparaît en 0,2 s ; « Réduire les mouvements » : apparition sans mouvement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local KidPassTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("KidPass"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts

-- Textes provisoires (à déplacer dans UI/Strings par ui-ux).
local TEXT = table.freeze({
	Verb = "Voir son forfait",
	Title = "Forfait journée",
	Close = "Touche la carte pour la fermer",
	Months = {
		"janvier",
		"février",
		"mars",
		"avril",
		"mai",
		"juin",
		"juillet",
		"août",
		"septembre",
		"octobre",
		"novembre",
		"décembre",
	},
})

local KidPassView = {}

local gui: ScreenGui? = nil
local card: TextButton? = nil
local labels: { [string]: TextLabel } = {}
local closeHandler: (() -> ())? = nil

local function stationText(ownerName: string): string
	local ok, text = pcall(function(): string
		local t = (Strings :: any).Return
		if ownerName ~= "" and t and typeof(t.Station) == "string" then
			return Strings.Fill(t.Station, { name = ownerName })
		end
		return if t and typeof(t.StationNoName) == "string" then t.StationNoName else "Ta station"
	end)
	return if ok then text else "Ta station"
end

local function dateText(data: KidPassTypes.PassData): string
	local month = TEXT.Months[data.month] or ""
	return `{data.day} {month} {data.year}`
end

local function label(
	parent: Instance,
	name: string,
	font: Font,
	size: number,
	color: Color3,
	y: number,
	h: number
): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Size = UDim2.new(1, -40, 0, h)
	made.Position = UDim2.fromOffset(20, y)
	made.FontFace = font
	made.TextSize = size
	made.TextColor3 = color
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.TextScaled = false
	made.Text = ""
	made.Parent = parent
	labels[name] = made
	return made
end

local function close()
	local g = gui
	if g then
		g.Enabled = false
	end
	local handler = closeHandler
	closeHandler = nil
	if handler then
		task.spawn(handler)
	end
end

local function build(): ScreenGui?
	if gui then
		return gui
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "MET_KidPassView"
	screen.DisplayOrder = 14
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.Enabled = false
	local button = Instance.new("TextButton")
	button.Name = "Card"
	button.Text = ""
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.42)
	button.Size = UDim2.fromOffset(420, 250)
	button.BackgroundColor3 = Color3.fromHex("FBFBF7") -- carte plastifiée blanche (fiche §3.2)
	button.Parent = screen
	Components.corner(button, 0.08)
	Components.stroke(button, K.Brass, 3)
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = Color3.fromHex("F2701D") -- pochette orange, comme la veste de l'enfant
	band.Size = UDim2.new(1, 0, 0, 54)
	band.Parent = button
	Components.corner(band, 0.25)
	label(button, "Title", F.Hand, 32, K.Paper, 6, 44)
	label(button, "Name", F.Hand, 40, K.Ink, 70, 52)
	label(button, "Station", F.Body, 24, K.InkSoft, 128, 32)
	label(button, "Date", F.Numbers, 24, K.Ink, 164, 32)
	local hint = label(button, "Hint", F.Body, 18, K.InkSoft, 206, 26)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.Activated:Connect(close)
	screen.Parent = playerGui
	gui = screen
	card = button
	return screen
end

-- ===== API (contrat Types/KidPass) =====

function KidPassView.CardTexts(data: KidPassTypes.PassData): KidPassTypes.CardTexts
	return { title = TEXT.Title, sub = data.kidName }
end

function KidPassView.PromptVerb(): string
	return TEXT.Verb
end

function KidPassView.Show(data: KidPassTypes.PassData, onClose: () -> ())
	local screen = build()
	local button = card
	if screen == nil or button == nil then
		task.spawn(onClose)
		return
	end
	closeHandler = onClose
	labels.Title.Text = TEXT.Title
	labels.Name.Text = data.kidName
	labels.Station.Text = stationText(data.ownerName)
	labels.Date.Text = dateText(data)
	labels.Hint.Text = TEXT.Close
	screen.Enabled = true
	if Components.reducedMotion() then
		button.Position = UDim2.fromScale(0.5, 0.42)
		return
	end
	button.Position = UDim2.new(0.5, 0, 0.42, 24)
	TweenService:Create(button, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.42),
	}):Play()
end

function KidPassView.Hide()
	if gui and gui.Enabled then
		close()
	end
end

function KidPassView.IsOpen(): boolean
	return gui ~= nil and (gui :: ScreenGui).Enabled
end

return KidPassView
