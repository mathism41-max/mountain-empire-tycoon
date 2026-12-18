--!strict
-- FrostScreen : l'écran qui gèle (givré) ou la glace qui couvre tout l'écran puis éclate (diamant givré), DEC-097 point 23.4. Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §5. Plan (durées, fissures, éclats, éclair) : UI/ChestOpeningRules.FrostPlan.
-- - Affichage seulement, par-dessus la révélation (UI/RarityReveal) et le résumé (UI/ChestStrips) ; rien d'interactif
--   (aucun bouton, aucune sélection, les clics passent dessous).
-- - Matière provisoire en UI (dégradés bleu glacier, traits blancs) en attendant une texture de givre de l'Art.
-- - Réglages : Réduire les mouvements (pas d'éclats qui volent : fondu), Effets visuels, Confort (pas d'éclair),
--   Cinématiques courtes et Ouverture rapide (plus court) ; sons par UI/Feedback (réglages respectés).
-- - Une seule instance : un nouvel appel remplace l'effet en cours.
--
-- API :
--   FrostScreen.Play(level, options?): ChestOpeningRules.FrostPlan?  -- 1 givré, 2 diamant givré
--   FrostScreen.Finish()                                              -- fondu rapide (on a passé l'animation)
--   FrostScreen.IsPlaying(): boolean

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))

local make = Components.make

local DISPLAY_ORDER = 33 -- au-dessus de la révélation (30, 31) et des bandes (30, 31)
local ICE = Color3.fromHex("BFE6FF") -- bleu glacier
local ICE_DEEP = Color3.fromHex("8CC8EE")
local WHITE = Color3.fromHex("F4FBFF")

local FrostScreen = {}

local gui: ScreenGui? = nil
local root: Frame
local edges: { Frame } = {}
local sheet: Frame -- glace pleine (diamant)
local cracks: Frame
local shards: Frame
local flash: Frame
local token = 0
local playing = false

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService
		:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
		:Play()
end

local function edge(name: string, anchor: Vector2, position: UDim2, rotation: number): Frame
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = anchor,
		Position = position,
		BackgroundColor3 = ICE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, root) :: Frame
	make("UIGradient", {
		Rotation = rotation,
		Color = ColorSequence.new(WHITE, ICE_DEEP),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.45, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, frame)
	return frame
end

local function build(): boolean
	if gui ~= nil then
		return true
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return false
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("MET_FrostScreen")
	if old then
		old:Destroy()
	end
	local screen = make("ScreenGui", {
		Name = "MET_FrostScreen",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = DISPLAY_ORDER,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(screen :: any).ScreenInsets = Enum.ScreenInsets.None -- tout l'écran (rien d'interactif)
	end)
	root = make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Active = false,
	}, screen) :: Frame
	-- Givre qui gagne les quatre bords (dégradé du bord vers le centre).
	edges = {
		edge("Top", Vector2.new(0, 0), UDim2.fromScale(0, 0), 90),
		edge("Bottom", Vector2.new(0, 1), UDim2.fromScale(0, 1), -90),
		edge("Left", Vector2.new(0, 0), UDim2.fromScale(0, 0), 0),
		edge("Right", Vector2.new(1, 0), UDim2.fromScale(1, 0), 180),
	}
	sheet = make("Frame", {
		Name = "Sheet",
		BackgroundColor3 = ICE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, root) :: Frame
	make("UIGradient", {
		Rotation = 120,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.5, ICE),
			ColorSequenceKeypoint.new(1, ICE_DEEP),
		}),
	}, sheet)
	cracks = make(
		"Frame",
		{ Name = "Cracks", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 },
		root
	) :: Frame
	shards = make(
		"Frame",
		{ Name = "Shards", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 },
		root
	) :: Frame
	flash = make("Frame", {
		Name = "Flash",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
	}, root) :: Frame
	screen.Parent = playerGui
	gui = screen
	return true
end

local function clear()
	for _, child in cracks:GetChildren() do
		child:Destroy()
	end
	for _, child in shards:GetChildren() do
		child:Destroy()
	end
	for _, frame in edges do
		frame.BackgroundTransparency = 1
	end
	sheet.BackgroundTransparency = 1
	flash.BackgroundTransparency = 1
end

-- Fissure : un trait blanc qui part d'un point d'impact, dans une direction, et s'allonge.
local function crack(random: Random, origin: Vector2, seconds: number)
	local angle = random:NextNumber(0, 360)
	local length = random:NextNumber(0.12, 0.34)
	local line = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(origin.X, origin.Y),
		Size = UDim2.new(0, 0, 0, 3),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Rotation = angle,
		ZIndex = 3,
	}, cracks) :: Frame
	tween(line, seconds, { Size = UDim2.new(length, 0, 0, 2) }, Enum.EasingStyle.Quart)
end

-- Éclats : losanges de glace posés sur l'écran, qui partent du centre et tombent en s'effaçant.
local function shatter(random: Random, count: number, seconds: number)
	for _ = 1, count do
		local x, y = random:NextNumber(0.05, 0.95), random:NextNumber(0.05, 0.95)
		local size = random:NextInteger(26, 64)
		local piece = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = if random:NextNumber() < 0.5 then ICE else WHITE,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Rotation = random:NextNumber(0, 90),
			ZIndex = 4,
		}, shards) :: Frame
		local dx, dy = (x - 0.5) * random:NextNumber(0.4, 0.9), (y - 0.5) * 0.3 + random:NextNumber(0.35, 0.7)
		tween(piece, seconds, {
			Position = UDim2.fromScale(x + dx, y + dy),
			Rotation = piece.Rotation + random:NextNumber(-220, 220),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad)
	end
end

-- `silent` (2026-12-18) : dans l'arène des coffres, l'image seule ; l'ancien craquement passait par-dessus les sons
-- choisis (l'arène joue déjà FrostReveal / DiamondReveal).
function FrostScreen.Play(
	level: number,
	options: ChestOpeningRules.Options?,
	silent: boolean?
): ChestOpeningRules.FrostPlan?
	local function tone(key: string, volume: number, pitch: number)
		if silent ~= true then
			Feedback.PlayTone(key, volume, pitch)
		end
	end
	local plan = ChestOpeningRules.FrostPlan(level, options)
	if plan == nil or not build() then
		return plan
	end
	local p: ChestOpeningRules.FrostPlan = plan
	local screen = gui :: ScreenGui
	token += 1
	local mine = token
	playing = true
	clear()
	screen.Enabled = true
	local random = Random.new()
	-- 1. La glace gagne l'écran (bords pour le givré, tout l'écran pour le diamant).
	local depth = p.cover * 0.5
	for index, frame in edges do
		frame.Size = if index <= 2 then UDim2.fromScale(1, 0) else UDim2.fromScale(0, 1)
		frame.BackgroundTransparency = 0.1
		tween(frame, p.freeze, {
			Size = if index <= 2 then UDim2.fromScale(1, depth) else UDim2.fromScale(depth, 1),
		})
	end
	if p.cover >= 1 then
		tween(sheet, p.freeze, { BackgroundTransparency = 0.35 })
	end
	tone(p.sound, if p.level == 2 then 0.8 else 0.6, 0.95)
	-- 2. Craquements : les fissures partent d'un point d'impact près du centre.
	if p.cracks > 0 then
		local origin = Vector2.new(random:NextNumber(0.4, 0.6), random:NextNumber(0.4, 0.6))
		for index = 1, p.cracks do
			task.delay(p.freeze * 0.6 + (index - 1) * (p.hold / math.max(1, p.cracks)), function()
				if token == mine then
					crack(random, origin, 0.12)
					if index % 2 == 1 then
						tone(p.sound, 0.45, 1 + index * 0.05)
					end
				end
			end)
		end
	end
	-- 3. Diamant : la glace éclate (éclair, éclats) ; givré : elle fond.
	task.delay(p.freeze + p.hold, function()
		if token ~= mine then
			return
		end
		if p.shatter then
			local breakSound = p.breakSound
			if breakSound then
				tone(breakSound, 1, 1)
			end
			if p.flash > 0 then
				flash.BackgroundTransparency = 1 - p.flash
				tween(flash, 0.3, { BackgroundTransparency = 1 })
			end
			for _, child in cracks:GetChildren() do
				child:Destroy()
			end
			shatter(random, p.shards, p.thaw + 0.4)
			-- Sans éclats (mouvements réduits ou effets désactivés) : la glace s'efface en fondu.
			sheet.BackgroundTransparency = if p.shards > 0 then 1 else sheet.BackgroundTransparency
			tween(sheet, p.thaw, { BackgroundTransparency = 1 })
			for _, frame in edges do
				tween(frame, p.thaw, { BackgroundTransparency = 1 })
			end
		else
			for _, frame in edges do
				tween(frame, p.thaw, { BackgroundTransparency = 1 })
			end
			for _, line in cracks:GetChildren() do
				if line:IsA("Frame") then
					tween(line, p.thaw, { BackgroundTransparency = 1 })
				end
			end
		end
	end)
	task.delay(p.total + 0.45, function()
		if token == mine then
			playing = false
			screen.Enabled = false
			clear()
		end
	end)
	return p
end

-- On a passé l'animation : la glace s'efface vite (les sons déjà joués restent).
function FrostScreen.Finish()
	local screen = gui
	if screen == nil or not playing then
		return
	end
	token += 1
	local mine = token
	for _, frame in edges do
		tween(frame, 0.2, { BackgroundTransparency = 1 })
	end
	tween(sheet, 0.2, { BackgroundTransparency = 1 })
	for _, child in cracks:GetChildren() do
		child:Destroy()
	end
	task.delay(0.25, function()
		if token == mine then
			playing = false
			screen.Enabled = false
			clear()
		end
	end)
end

function FrostScreen.IsPlaying(): boolean
	return playing
end

return FrostScreen
