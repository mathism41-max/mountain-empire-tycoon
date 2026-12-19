--!strict
-- StartGoalsService : premières minutes de la boucle du début (plan validé par le créateur le 2026-12-19, Config/StartGoals) : objectifs du chapitre 1 déduits de la partie, et petite tâche facultative « resserrer un boulon du téléski ». Propriétaire : lead-luau-developer.
--
-- - Parties neuves seulement (FeatureGate « HandsOnStart »). Aucune Remote nouvelle : le boulon arrive par HeritageBolt
--   (Services/HeritageCinematic vérifie la distance, puis appelle la tâche enregistrée ici).
-- - Attributs Player posés par le serveur, affichage seulement : StartGoalsRules.LoopAttribute, BoltAttribute.
-- - Tâche du boulon : le repère « fait » est noté AVANT le paiement, une seule fois par partie.
--
-- API (serveur) :
--   StartGoalsService.Done(player): { [string]: boolean }   -- objectifs du chapitre 1 réussis
--   StartGoalsService.InLoop(player): boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HandsOnSave = require(Shared.Utilities.HandsOnSave)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local StartGoals = require(Shared.Config.StartGoals)
local StartGoalsRules = require(Shared.Utilities.StartGoalsRules)

local CrewService = require(script.Parent.CrewService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PadService = require(script.Parent.PadService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)

local TICK = 1

local StartGoalsService = {}

function StartGoalsService.InLoop(player: Player): boolean
	return FeatureGate.IsOn("HandsOnStart", player)
end

function StartGoalsService.Done(player: Player): { [string]: boolean }
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not StartGoalsService.InLoop(player) then
		return {}
	end
	local crew = CrewService.GetCrew(player)
	local lea = if crew then crew[HandsOnStart.LeaPost] else nil
	return StartGoalsRules.Done({
		carry4 = HandsOnSave.Bought(profile.Data.handsOn).Carry4 == true,
		served = PadService.GetServedByHand(player),
		lea = lea ~= nil and lea.hired == true,
	})
end

local function refresh(player: Player)
	local menu: string? = nil
	local bolt: boolean? = nil
	local profile = PlayerDataService.GetProfile(player)
	if profile and StartGoalsService.InLoop(player) then
		local open = #SlopeService.GetValidSlopes(player) > 0
		local playTime = PlayerDataService.GetPlayTime(player)
		if StartGoalsRules.MenuReady(open, playTime) then
			menu = StartGoalsRules.Encode(StartGoalsService.Done(player))
		end
		local done = profile.Data.objectivesCompleted[StartGoalsRules.BoltMarker] ~= nil
		if StartGoalsRules.BoltReady(open, playTime, done) then
			bolt = true
		end
	end
	player:SetAttribute(StartGoalsRules.LoopAttribute, menu)
	player:SetAttribute(StartGoalsRules.BoltAttribute, bolt)
end

-- Boulon resserré (distance déjà vérifiée par HeritageCinematic). Synchrone : repère, puis argent.
local function onBolt(player: Player)
	if player:GetAttribute(StartGoalsRules.BoltAttribute) ~= true or not StartGoalsService.InLoop(player) then
		return
	end
	if not ObjectiveService.Mark(player, StartGoalsRules.BoltMarker) then
		return
	end
	local paid = EconomyService.Credit(player, StartGoals.BoltBonusCents, "Customer")
	player:SetAttribute(StartGoalsRules.BoltAttribute, nil)
	print(`[StartGoals] {player.UserId} a resserré le boulon : +{StartGoals.BoltBonusCents} € (payé : {paid})`)
end

function StartGoalsService.Init() end

function StartGoalsService.Start()
	HeritageCinematic.SetBoltTask(onBolt)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(refresh, player)
				if not ok then
					warn(`[StartGoals] {player.UserId} : {err}`)
				end
			end
			task.wait(TICK)
		end
	end)
end

return StartGoalsService
