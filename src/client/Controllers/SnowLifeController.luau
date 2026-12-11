--!strict
-- SnowLifeController : contexte commun du « monde vivant » (lot Lead 2, 2026-12-10, DEC-103) : niveau d'effet tiré des Paramètres (effets visuels, mode performance, préréglage, « Traces dans la neige »), qualité basse, « réduire les mouvements », personnages proches de la caméra, diagnostic Studio. Propriétaire : lead-luau-developer.
--
-- - Lu par FootprintController, TreeSnowController et ChimneySmokeController (affichage seulement, aucune Remote).
--   Règles pures : Utilities/SnowLifeRules ; valeurs : Config/SnowLife ; drapeaux : Config/Features.
-- - Niveau (SnowLifeRules.Level) : « Off » si Effets visuels = Coupés ; « Reduced » si Réduits, mode performance ou
--   qualité basse (éclairage en mode bas de LightingController, ou qualité graphique Roblox réglée à la main sous
--   Footprints.MinRobloxQuality) ; sinon « Full ». Relu à chaque changement de Paramètres et une fois par seconde.
-- - Diagnostic (Studio et vue Client de l'Explorer) : attributs de CE ModuleScript `Life*` (niveau, traces, sapins,
--   cheminées), écrits au plus une fois par seconde s'ils changent. Commande Studio : attribut `Command` de ce
--   ModuleScript : "Dump" (imprime l'état des trois effets), "ForceFull" (ignore Paramètres et qualité : niveau Full,
--   traces Normal ; pour un Play en qualité basse), "Auto" (retour aux Paramètres) ; remis à nil après lecture.
--   Commandes enregistrées par les autres contrôleurs (finitions du 2026-12-11, RegisterCommand) : "PuffNearest"
--   (TreeSnowController : neige du sapin suivi le plus proche du joueur, recharge ignorée) et "SmokeDump"
--   (ChimneySmokeController : cheminées allumées, la plus proche, fumées du village). Hors Studio, ignorées.
--
-- API (client) :
--   SnowLifeController.GetLevel(): SnowLifeRules.Level
--   SnowLifeController.GetTracks(): number                 -- réglage « Traces dans la neige » effectif (0..3)
--   SnowLifeController.IsReducedMotion(): boolean
--   SnowLifeController.Changed : Signal<()>                 -- niveau, traces ou mouvements changés
--   SnowLifeController.Nearby(range, maxOthers): { Body }   -- joueur local (s'il a un corps) + autres les plus proches
--   SnowLifeController.SetDiag(name, value)                 -- attribut `Life<name>` (diagnostic)
--   SnowLifeController.RegisterDump(name, fn)               -- état imprimé par la commande "Dump"
--   SnowLifeController.RegisterCommand(name, fn)            -- commande Studio de diagnostic (attribut `Command`)
--   SnowLifeController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local SettingsRules = require(Utilities:WaitForChild("SettingsRules"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SnowLife = require(Config:WaitForChild("SnowLife"))
local SnowLifeRules = require(Utilities:WaitForChild("SnowLifeRules"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local LightingController = require(script.Parent:WaitForChild("LightingController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

export type Body = {
	player: Player,
	character: Model,
	root: BasePart,
	humanoid: Humanoid?,
}

local IS_STUDIO = RunService:IsStudio()

local SnowLifeController = {}

SnowLifeController.Changed = Signal.new() :: Signal.Signal<()>

local level: SnowLifeRules.Level = "Full"
local tracks = 1
local rawTracks = 1 -- réglage lu (avant « ForceFull »)
local reducedMotion = false
local forced = false
local statusAt = 0
local visualEffects: number? = nil
local perf = false
local lowQuality = false
local dumps: { [string]: () -> { [string]: any } } = {}
local commands: { [string]: () -> () } = {}

-- ===== Paramètres et qualité =====

local function robloxQualityLow(): boolean
	local ok, value = pcall(function(): any
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(value) ~= "EnumItem" or value == Enum.SavedQualitySetting.Automatic then
		return false
	end
	return (value :: EnumItem).Value < SnowLife.Footprints.MinRobloxQuality
end

local function readSettings()
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return
	end
	local s = settings :: any
	local okGraphics, graphics = pcall(function(): any
		if s.perf == true then
			return SettingsRules.PresetGraphics(SettingsRules.Enums.Preset.Low, s.graphics)
		end
		return SettingsRules.PresetGraphics(s.preset, s.graphics)
	end)
	local effective = if okGraphics and typeof(graphics) == "table" then graphics else s.graphics
	rawTracks = if typeof(effective) == "table" and typeof(effective.tracks) == "number" then effective.tracks else 1
	visualEffects = if typeof(s.comfort) == "table" and typeof(s.comfort.visualEffects) == "number"
		then s.comfort.visualEffects
		else nil
	perf = s.perf == true
end

local function recompute()
	local okMotion, motion = pcall(CinematicController.IsReducedMotion)
	local okLevel, light = pcall(LightingController.GetLevel)
	lowQuality = (okLevel and light == "Low") or robloxQualityLow()
	local newLevel = if forced then "Full" else SnowLifeRules.Level(visualEffects, perf, lowQuality)
	local newTracks = if forced then math.max(rawTracks, 2) else rawTracks
	local newMotion = okMotion and motion == true
	if newLevel ~= level or newTracks ~= tracks or newMotion ~= reducedMotion then
		level = newLevel
		tracks = newTracks
		reducedMotion = newMotion
		SnowLifeController.SetDiag("Level", level)
		SnowLifeController.SetDiag("Tracks", tracks)
		SnowLifeController.SetDiag("ReducedMotion", reducedMotion)
		SnowLifeController.Changed:Fire()
	end
end

-- ===== API =====

function SnowLifeController.GetLevel(): SnowLifeRules.Level
	return level
end

function SnowLifeController.GetTracks(): number
	return tracks
end

function SnowLifeController.IsReducedMotion(): boolean
	return reducedMotion
end

function SnowLifeController.SetDiag(name: string, value: any)
	local key = "Life" .. name
	if script:GetAttribute(key) ~= value then
		script:SetAttribute(key, value)
	end
end

function SnowLifeController.RegisterDump(name: string, fn: () -> { [string]: any })
	dumps[name] = fn
end

-- Commande Studio de diagnostic d'un autre contrôleur (jouée par l'attribut `Command`, Studio seulement).
function SnowLifeController.RegisterCommand(name: string, fn: () -> ())
	commands[name] = fn
end

local function bodyOf(player: Player): Body?
	local character = player.Character
	if character == nil or character.Parent == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	return {
		player = player,
		character = character,
		root = root,
		humanoid = character:FindFirstChildOfClass("Humanoid"),
	}
end

-- Joueur local (toujours, s'il a un corps et qu'il est dans la portée de la caméra) puis les `maxOthers` autres
-- joueurs les plus proches de la caméra, à moins de `range` studs.
function SnowLifeController.Nearby(range: number, maxOthers: number): { Body }
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local out: { Body } = {}
	if eye == nil then
		return out
	end
	local me = Players.LocalPlayer
	local others: { { item: Body, dist: number } } = {}
	for _, player in Players:GetPlayers() do
		local body = bodyOf(player)
		if body then
			local dist = (body.root.Position - eye).Magnitude
			if player == me then
				if dist <= range then
					table.insert(out, body)
				end
			else
				table.insert(others, { item = body, dist = dist })
			end
		end
	end
	for _, body in SnowLifeRules.RankNearest(others, maxOthers, range) do
		table.insert(out, body)
	end
	return out
end

function SnowLifeController.GetDebug(): { [string]: any }
	local out: { [string]: any } = {
		level = level,
		tracks = tracks,
		reducedMotion = reducedMotion,
		forced = forced,
		visualEffects = visualEffects,
		perf = perf,
		lowQuality = lowQuality,
	}
	for name, fn in dumps do
		local ok, value = pcall(fn)
		out[name] = if ok then value else `erreur : {value}`
	end
	return out
end

-- ===== Commande Studio =====

local function dumpLine(prefix: string, value: any)
	if typeof(value) == "table" then
		local keys: { string } = {}
		for key in value do
			table.insert(keys, tostring(key))
		end
		table.sort(keys)
		local parts: { string } = {}
		for _, key in keys do
			table.insert(parts, `{key}={tostring((value :: any)[key])}`)
		end
		print(`[SnowLife] {prefix} : {table.concat(parts, ", ")}`)
	else
		print(`[SnowLife] {prefix} : {tostring(value)}`)
	end
end

local function onCommand()
	local command = script:GetAttribute("Command")
	if command == nil then
		return
	end
	script:SetAttribute("Command", nil)
	if not IS_STUDIO then
		return
	end
	if command == "Dump" then
		local info = SnowLifeController.GetDebug()
		local names: { string } = {}
		for key in info do
			table.insert(names, key)
		end
		table.sort(names)
		for _, key in names do
			dumpLine(key, info[key])
		end
	elseif command == "ForceFull" then
		forced = true
		recompute()
		print("[SnowLife] niveau forcé : Full, traces Normal (Studio)")
	elseif command == "Auto" then
		forced = false
		readSettings()
		recompute()
		print(`[SnowLife] niveau selon les Paramètres : {level}`)
	elseif typeof(command) == "string" and commands[command] ~= nil then
		local ok, err = pcall(commands[command])
		if not ok then
			warn(`[SnowLife] {command} : {err}`)
		end
	else
		local names = { "Dump", "ForceFull", "Auto" }
		for key in commands do
			table.insert(names, key)
		end
		warn(`[SnowLife] commande inconnue : {tostring(command)} ({table.concat(names, ", ")})`)
	end
end

-- ===== Cycle de vie =====

function SnowLifeController.Init() end

function SnowLifeController.Start()
	readSettings()
	recompute()
	SnowLifeController.SetDiag("Level", level)
	SnowLifeController.SetDiag("Tracks", tracks)
	SettingsController.Changed:Connect(function()
		readSettings()
		recompute()
	end)
	script:GetAttributeChangedSignal("Command"):Connect(onCommand)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < statusAt then
			return
		end
		statusAt = now + 1
		readSettings()
		recompute()
	end)
end

return SnowLifeController
