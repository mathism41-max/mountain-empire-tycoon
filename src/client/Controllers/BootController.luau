--!strict
-- BootController : monte la séquence au démarrage (UI/BootScreen) le plus tôt possible et lui passe les réglages, la file des « déjà vu » et l'appareil d'entrée. Propriétaire : lead-luau-developer (écrit par ui-ux le 2026-12-10, minimal, À RELIRE par le Lead).
-- Le nom commence par « Boot » : Lifecycle l'initialise avant CinematicController (ordre alphabétique), donc l'écran
-- couvre le monde avant le voile de l'arrivée. Init ne bloque pas (l'écran attend PlayerGui dans son propre fil).
-- CinematicController appelle BootScreen.HandOff / Release à la fin du chargement de la station (docs/ui/DEMARRAGE.md).
-- Studio seulement : attribut « MET_SkipBoot » = true sur Workspace (posé en mode édition) pour ne pas monter l'écran.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BootScreen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("BootScreen"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
local SpotlightController = require(script.Parent:WaitForChild("SpotlightController"))

local BootController = {}

function BootController.Init()
	if RunService:IsStudio() and Workspace:GetAttribute("MET_SkipBoot") == true then
		return
	end
	task.spawn(function()
		local ok, err = pcall(BootScreen.Show, {
			settings = SettingsController,
			markSeen = SpotlightController.MarkSeen,
			input = InputController,
		})
		if not ok then
			warn(`[Boot] écran de démarrage : {err}`)
		end
	end)
end

function BootController.Start() end

return BootController
