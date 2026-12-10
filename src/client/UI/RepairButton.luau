--!strict
-- RepairButton : grand bouton rond « Maintiens pour réparer » de la réparation jouée du téléski de Steve (anneau de crans, clé au ruban rouge, aide de touche) et repère discret au-dessus de la gare aval quand le joueur est loin. Propriétaire : ui-ux (créé par le Lead Luau, relu et repris par ui-ux le 2026-12-09 ; textes dans Strings.HeritageBolt).
--
-- U1 (DEC-110 technique 1, point-techniques-debut §2) : un grand bouton rond au centre-bas de l'écran, la clé de Steve
-- (ruban rouge, le rouge de son écharpe) au centre, la touche en dessous (R2 manette, F clavier ; rien en tactile : on
-- maintient le bouton lui-même), le seul texte « Maintiens pour réparer ». L'anneau de 24 points se remplit pendant le
-- maintien ; la clé tourne d'un cran à chaque « clac ». Affichage seulement : aucune autorité, rien n'est envoyé ici
-- (Controllers/HeritageBoltController décide et envoie l'intention).
-- Charte « Carnet d'Émile » (DEC-076) : médaillon de cuir à cœur de papier, points d'or, cartouche de papier bordé de cuir.
-- « Réduire les mouvements » : pas de rebond ni de pulsation du repère.
-- « Appui simple au lieu de maintenir » (Paramètres, accessibilité) : SetSimplePress(true) change la consigne ; le
-- contrôleur (HeritageBoltController, Lead) décide comment un appui fait avancer la réparation.
--
-- API :
--   RepairButton.Init(deps)
--   RepairButton.SetMode(mode: "Hidden" | "Button" | "Done")
--   RepairButton.SetProgress(progress: number, notch: number)   -- 0..1 ; crans atteints (rotation de la clé)
--   RepairButton.SetDevice(device: "Gamepad" | "KeyboardMouse" | "Touch")
--   RepairButton.Pop()                                          -- petit rebond (cran franchi)
--   RepairButton.SetMarker(position: Vector3?)                  -- repère au-dessus de la gare aval (nil : caché)
--   RepairButton.SetSimplePress(on: boolean)                    -- consigne « Appuie » au lieu de « Maintiens »
--   RepairButton.HoldChanged : Signal<(boolean)>                -- souris / tactile : appui maintenu sur le bouton

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 13
local DOTS = 24
local BUTTON = 156 -- px de référence (1280 × 720)
local RIBBON_RED = Color3.fromHex("B23A2E") -- le rouge de l'écharpe de Steve (même rouge que la poulie restaurée)
local MARKER_NAME = "MET_RepairMarker"

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

export type Mode = "Hidden" | "Button" | "Done"

local player = Players.LocalPlayer

local RepairButton = {}

RepairButton.HoldChanged = Signal.new() :: Signal.Signal<boolean>

local screen: Components.ScaledScreen? = nil
local holder: Frame
local button: TextButton
local keyFrame: Frame
local dots: { Frame } = {}
local caption: TextLabel
local badge: RefonteKit.KeyBadge? = nil
local scale: UIScale
local mode: Mode = "Hidden"
-- Retour PS5 du créateur (2026-12-10) : « Serré ! » restait à l'écran pendant et après la cinématique « L'héritage »
-- quand le serveur répondait avant le masquage du contrôleur (HeritageBoltController.finish, 0,6 s, qui ne cache plus
-- si sentAt est déjà remis à nil). Garde-fou ici : l'état « Done » se cache tout seul après DONE_HIDE_SECONDS.
local DONE_HIDE_SECONDS = 1.2
local doneToken = 0
local pointerDown = false
local markerAttachment: Attachment? = nil
local markerGui: BillboardGui? = nil
local markerTween: Tween? = nil
local simplePress = false

local function text(key: string): string
	local value = (Strings.HeritageBolt :: any)[key]
	return if typeof(value) == "string" then value else ""
end

local function holdText(): string
	return text(if simplePress then "Tap" else "Hold")
end

local function reduced(): boolean
	return Components.reducedMotion()
end

-- Clé à molette dessinée (anneau, manche, mâchoire) et son ruban rouge noué au manche.
local function drawKey(parent: Instance): Frame
	local key = make("Frame", {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, parent) :: Frame
	local brass = K.BrassDark
	-- Manche en biais (la clé « tourne » par la rotation du cadre entier).
	local shaft = make("Frame", {
		Name = "Shaft",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromScale(0.16, 0.62),
		BackgroundColor3 = brass,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, key) :: Frame
	Components.corner(shaft, 0.5)
	-- Tête : anneau ouvert (mâchoire) en haut.
	local head = make("Frame", {
		Name = "Head",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromScale(0.42, 0.42),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, key) :: Frame
	Components.corner(head, 0.5)
	Components.stroke(head, brass, 7, "Ring")
	make("Frame", {
		Name = "Jaw",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, -0.12),
		Size = UDim2.fromScale(0.36, 0.5),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, head)
	-- Ruban rouge noué au manche (deux pans).
	for index, offset in { -0.16, 0.16 } do
		local tail = make("Frame", {
			Name = `Ribbon{index}`,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5 + offset * 0.6, 0.66),
			Size = UDim2.fromScale(0.1, 0.24),
			Rotation = offset * 140,
			BackgroundColor3 = RIBBON_RED,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, key) :: Frame
		Components.corner(tail, 0.3)
	end
	local knot = make("Frame", {
		Name = "Knot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.66),
		Size = UDim2.fromScale(0.2, 0.1),
		BackgroundColor3 = RIBBON_RED,
		BorderSizePixel = 0,
		ZIndex = 8,
	}, key) :: Frame
	Components.corner(knot, 0.5)
	return key
end

local function build(playerGui: Instance, deps: Deps)
	local created = Components.scaledScreen(
		playerGui,
		"MET_RepairButton",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = created
	holder = make("Frame", {
		Name = "Repair",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -36),
		Size = UDim2.fromOffset(340, BUTTON + 92),
		BackgroundTransparency = 1,
	}, created.root) :: Frame
	holder:SetAttribute(Components.BlocksPointer, true)
	scale = make("UIScale", { Scale = 1 }, holder) :: UIScale

	-- Médaillon de cuir (le bouton lui-même : souris et tactile le maintiennent).
	button = make("TextButton", {
		Name = "Hold",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(BUTTON, BUTTON),
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
		ZIndex = 3,
	}, holder) :: TextButton
	CarnetKit.Leather(button, BUTTON / 2, nil, true)
	button:SetAttribute(Components.BlocksPointer, true)
	local core = make("Frame", {
		Name = "Core",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		ZIndex = 5,
	}, button) :: Frame
	CarnetKit.Paper(core, BUTTON * 0.31, true)
	keyFrame = drawKey(core)

	-- Anneau de points (crans) autour du cœur : or quand atteint.
	local radius = BUTTON * 0.4
	for index = 1, DOTS do
		local angle = (index - 1) / DOTS * math.pi * 2 - math.pi / 2
		local dot = make("Frame", {
			Name = `Dot{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(angle) * radius, 0.5, math.sin(angle) * radius),
			Size = UDim2.fromOffset(9, 9),
			BackgroundColor3 = K.LeatherDark,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, button) :: Frame
		Components.corner(dot, 0.5)
		dots[index] = dot
	end

	-- Aide de touche (R2 / F) sous le médaillon, et la consigne sur un cartouche de papier.
	local key = RefonteKit.KeyBadge(holder, Enum.KeyCode.ButtonR2, "F", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, BUTTON - 4),
		Size = UDim2.fromOffset(40, 40),
		ZIndex = 9,
	})
	CarnetKit.DressKeyBadge(key)
	badge = key
	local strip = make("Frame", {
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.fromOffset(320, 52),
		ZIndex = 3,
	}, holder) :: Frame
	CarnetKit.Cartouche(strip, K.Leather)
	caption = Components.label(strip, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = holdText(),
		ZIndex = 4,
	}, 30)

	-- Souris et tactile : maintenir le bouton. Relâcher n'importe où compte (le doigt peut glisser).
	button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			if not pointerDown then
				pointerDown = true
				RepairButton.HoldChanged:Fire(true)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if pointerDown and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			pointerDown = false
			RepairButton.HoldChanged:Fire(false)
		end
	end)
	created.gui.Enabled = false
end

-- ===== Repère au-dessus de la gare aval (joueur loin) =====

local function ensureMarker(): (Attachment, BillboardGui)
	local attachment = markerAttachment
	local gui = markerGui
	if attachment and gui then
		return attachment, gui
	end
	local newAttachment = Instance.new("Attachment")
	newAttachment.Name = MARKER_NAME
	newAttachment.Parent = Workspace.Terrain
	local newGui = make("BillboardGui", {
		Name = MARKER_NAME,
		Size = UDim2.fromOffset(64, 64),
		StudsOffsetWorldSpace = Vector3.new(0, 14, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 600,
		Enabled = false,
		ResetOnSpawn = false,
	}) :: BillboardGui
	newGui.Adornee = newAttachment
	local medal = make("Frame", {
		Name = "Medal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
	}, newGui) :: Frame
	CarnetKit.Leather(medal, 28, nil, true)
	local inner = make("Frame", {
		Name = "Core",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
	}, medal) :: Frame
	CarnetKit.Paper(inner, 20, true)
	drawKey(inner)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	newGui.Parent = playerGui
	markerAttachment, markerGui = newAttachment, newGui
	return newAttachment, newGui
end

function RepairButton.SetMarker(position: Vector3?)
	if position == nil then
		if markerGui then
			markerGui.Enabled = false
		end
		if markerTween then
			markerTween:Cancel()
			markerTween = nil
		end
		return
	end
	local attachment, gui = ensureMarker()
	attachment.WorldPosition = position
	if not gui.Enabled then
		gui.Enabled = true
		gui.StudsOffsetWorldSpace = Vector3.new(0, 14, 0)
		if not reduced() and markerTween == nil then
			-- Lente respiration verticale (1,6 s), coupée par « Réduire les mouvements ».
			local tween = TweenService:Create(
				gui,
				TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ StudsOffsetWorldSpace = Vector3.new(0, 15.5, 0) }
			)
			tween:Play()
			markerTween = tween
		end
	end
end

-- ===== API =====

function RepairButton.Init(deps: Deps)
	if screen then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, deps)
end

function RepairButton.SetMode(nextMode: Mode)
	local created = screen
	if created == nil or nextMode == mode then
		return
	end
	mode = nextMode
	doneToken += 1
	if nextMode == "Done" then
		local mine = doneToken
		task.delay(DONE_HIDE_SECONDS, function()
			if doneToken == mine and mode == "Done" then
				RepairButton.SetMode("Hidden")
			end
		end)
	end
	if nextMode == "Hidden" then
		created.gui.Enabled = false
		if pointerDown then
			pointerDown = false
			RepairButton.HoldChanged:Fire(false)
		end
		return
	end
	caption.Text = if nextMode == "Done" then text("Done") else holdText()
	created.gui.Enabled = true
	if nextMode == "Button" and not reduced() then
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	else
		scale.Scale = 1
	end
end

function RepairButton.SetProgress(progress: number, notch: number)
	if screen == nil then
		return
	end
	local p = if typeof(progress) == "number" and progress == progress then math.clamp(progress, 0, 1) else 0
	local lit = math.floor(p * DOTS + 1e-6)
	for index, dot in dots do
		local on = index <= lit
		dot.BackgroundColor3 = if on then K.Gold else K.LeatherDark
		dot.BackgroundTransparency = if on then 0 else 0.2
	end
	keyFrame.Rotation = math.clamp(notch, 0, 12) * 15
end

function RepairButton.SetDevice(device: "Gamepad" | "KeyboardMouse" | "Touch")
	local key = badge
	if key then
		key.set(device)
	end
end

function RepairButton.SetSimplePress(on: boolean)
	simplePress = on == true
	if screen and mode == "Button" then
		caption.Text = holdText()
	end
end

-- Bouton à l'écran (lecture seule : obstacle des sous-titres et de l'invite flottante, qui vérifient elles-mêmes
-- qu'il est affiché ; docs/ui/SOUS_TITRES_ET_INVITES.md), nil s'il n'est pas monté ou caché.
function RepairButton.Gui(): GuiObject?
	if screen == nil or mode == "Hidden" then
		return nil
	end
	return holder
end

function RepairButton.Pop()
	if screen == nil or reduced() then
		return
	end
	scale.Scale = 1.06
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

return RepairButton
