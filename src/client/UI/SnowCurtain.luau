--!strict
-- SnowCurtain : rideau de neige de 2 s quand la station change de modèle (DEC-098, MODELES_STATION §4.3 : « Adopter » -> rideau de neige, la station se redessine derrière). Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md §2.3.
-- Règles :
-- - Voile de neige plein écran (blanc bleuté, opaque au milieu) : 0,5 s d'arrivée, 1 s couvert, 0,5 s de départ ; des
--   flocons tombent pendant le rideau. `onCovered` est appelé quand l'écran est couvert (le contrôleur y place la caméra
--   sur la station redessinée) ; `onDone` à la fin.
-- - « Réduire les mouvements » (Roblox) ou Confort du joueur : simple fondu, aucun flocon (UI/Motion.IsCalm).
-- - Le rideau ne bloque ni les touches ni le serveur : la recette continue (MODELES_STATION §4.3). Aucun texte.
-- - Un 2e Play pendant un rideau : ignoré (le serveur limite à 1 changement / 20 s).
--
-- API (contrôleur du menu Construire, Lead) :
--   SnowCurtain.Init()                                                       -- plein écran, aucun texte : pas d'UIScale
--   SnowCurtain.Play(onCovered: (() -> ())?, onDone: (() -> ())?): boolean   -- false : un rideau est déjà en cours
--   SnowCurtain.IsPlaying(): boolean
--   SnowCurtain.Seconds                                                      -- 2

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Components = require(script.Parent:WaitForChild("Components"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local make = Components.make

local DISPLAY_ORDER = 30 -- au-dessus de tout le HUD et des menus (une transition, 2 s)
local IN_SECONDS, HOLD_SECONDS, OUT_SECONDS = 0.5, 1, 0.5
local FLAKES = 28
local SNOW = Color3.fromRGB(236, 242, 250)

local player = Players.LocalPlayer

local SnowCurtain = {}
SnowCurtain.Seconds = IN_SECONDS + HOLD_SECONDS + OUT_SECONDS

local gui: ScreenGui? = nil
local veil: Frame
local flakes: { Frame } = {}
local playing = false

local function build(playerGui: Instance)
	local screen = make("ScreenGui", {
		Name = "MET_SnowCurtain",
		ResetOnSpawn = false,
		IgnoreGuiInset = true, -- plein écran, barre de Roblox comprise
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = DISPLAY_ORDER,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(screen :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	veil = make("Frame", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SNOW,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, screen) :: Frame
	for index = 1, FLAKES do
		local size = 6 + (index * 7) % 10
		local flake = make("Frame", {
			Name = `Flake{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, screen) :: Frame
		Components.corner(flake, 0.5)
		flakes[index] = flake
	end
	screen.Parent = playerGui
	gui = screen
end

local function tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local created = TweenService:Create(object, info, goal)
	created:Play()
	return created
end

-- Flocons : chacun tombe en diagonale douce pendant tout le rideau, à partir d'une place régulière (aucun hasard :
-- même rideau à chaque fois, aucun coût).
local function dropFlakes(total: number)
	for index, flake in flakes do
		local x = ((index * 37) % 100) / 100
		local startY = -0.1 - ((index * 13) % 30) / 100
		flake.Position = UDim2.fromScale(x, startY)
		flake.BackgroundTransparency = 0.15
		tween(flake, total, { Position = UDim2.fromScale(x + 0.06, 1.1) }, Enum.EasingStyle.Linear)
	end
end

function SnowCurtain.Play(onCovered: (() -> ())?, onDone: (() -> ())?): boolean
	local screen = gui
	if screen == nil or playing then
		return false
	end
	playing = true
	screen.Enabled = true
	local calm = Motion.IsCalm()
	veil.BackgroundTransparency = 1
	for _, flake in flakes do
		flake.BackgroundTransparency = 1
	end
	if not calm then
		dropFlakes(SnowCurtain.Seconds)
	end
	tween(veil, IN_SECONDS, { BackgroundTransparency = 0 })
	task.delay(IN_SECONDS, function()
		if onCovered then
			local ok, message = pcall(onCovered)
			if not ok then
				warn(`[SnowCurtain] onCovered : {message}`)
			end
		end
		task.wait(HOLD_SECONDS)
		tween(veil, OUT_SECONDS, { BackgroundTransparency = 1 })
		for _, flake in flakes do
			tween(flake, OUT_SECONDS, { BackgroundTransparency = 1 })
		end
		task.wait(OUT_SECONDS)
		screen.Enabled = false
		playing = false
		if onDone then
			local ok, message = pcall(onDone)
			if not ok then
				warn(`[SnowCurtain] onDone : {message}`)
			end
		end
	end)
	return true
end

function SnowCurtain.IsPlaying(): boolean
	return playing
end

function SnowCurtain.Init()
	if gui then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

return SnowCurtain
