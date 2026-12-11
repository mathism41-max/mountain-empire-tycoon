--!strict
-- BootController : monte la séquence au démarrage (UI/BootScreen) le plus tôt possible et lui passe les réglages, la file des « déjà vu » et l'appareil d'entrée. Propriétaire : lead-luau-developer (écrit par ui-ux le 2026-12-10, minimal, À RELIRE par le Lead).
-- Le nom commence par « Boot » : Lifecycle l'initialise avant CinematicController (ordre alphabétique), donc l'écran
-- couvre le monde avant le voile de l'arrivée. Init ne bloque pas (l'écran attend PlayerGui dans son propre fil).
-- CinematicController appelle BootScreen.HandOff / Release à la fin du chargement de la station (docs/ui/DEMARRAGE.md).
-- Studio seulement : attribut « MET_SkipBoot » = true sur Workspace (posé en mode édition) pour ne pas monter l'écran.
-- Voile de chargement (ReplicatedFirst/MET_LoadingVeil, 2026-12-10) : attribut LOCAL MET_VeilBootReady posé quand
-- l'écran est construit, sauté ou en échec (le voile ne se lève qu'après, Utilities/LoadingVeilRules).
-- Chargement du début allongé (consigne du créateur du 2026-12-11) : attribut LOCAL MET_VeilBootCovers posé quand l'écran
-- est construit ET actif (il couvre, opaque : le voile se lève tout de suite et les astuces se lisent pendant tout le
-- chargement de la carte, client/Cinematic/ArrivalLoader).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LoadingVeilRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("LoadingVeilRules"))

local BootScreen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("BootScreen"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
local SpotlightController = require(script.Parent:WaitForChild("SpotlightController"))

local BootController = {}

local function markBootReady()
	Players.LocalPlayer:SetAttribute(LoadingVeilRules.Attributes.BootReady, true)
end

function BootController.Init()
	if RunService:IsStudio() and Workspace:GetAttribute("MET_SkipBoot") == true then
		markBootReady()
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
		elseif BootScreen.IsActive() then
			Players.LocalPlayer:SetAttribute(LoadingVeilRules.Attributes.BootCovers, true)
		end
		markBootReady()
	end)
end

function BootController.Start() end

return BootController
