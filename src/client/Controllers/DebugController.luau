--!strict
-- DebugController : raccourci de test réservé à Studio (F7 = afficher le solde et l'objectif répliqués), journal des ActionResult et planche des icônes (UI/IconSheet, aussi en place de test). Propriétaire : lead-luau-developer.
-- Inactif hors Studio. AUCUNE intention envoyée au serveur : le client lit seulement les attributs posés par
-- EconomyService (Cents) et ObjectiveService (CurrentObjective, ObjectivesCompleted). Les primes et le solde
-- se pilotent côté serveur (MET_Debug), jamais depuis le client (GDD §8 critère 16).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EconomyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local IconSheet = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("IconSheet"))
local InputController = require(script.Parent:WaitForChild("InputController"))

local ATTR = ClientContract.PlayerAttributes

local DebugController = {}

local function describeEconomy(player: Player): string
	local cents = player:GetAttribute(ATTR.Cents)
	local current = player:GetAttribute(ATTR.CurrentObjective)
	local done = player:GetAttribute(ATTR.ObjectivesCompleted)
	local balance = if typeof(cents) == "number" then Format.Money(cents) else "(absent)"
	local objective = EconomyRules.GetObjective(current)
	local objectiveText = if objective
		then `{objective.id} « {objective.text} » (+{Format.Money(objective.reward)})`
		elseif current == "" then "tous réussis"
		else "(absent)"
	local reputation = tostring(player:GetAttribute(ATTR.Reputation))
	local stars = tostring(player:GetAttribute(ATTR.Stars))
	local income = Format.Money(tonumber(player:GetAttribute(ATTR.IncomePerMinute)) or 0)
	local visitors = tostring(player:GetAttribute(ATTR.VisitorCount))
	return `solde {balance} ; objectif affiché : {objectiveText} ; réussis : {tostring(done)} ; `
		.. `réputation {reputation}, étoiles {stars}, revenu {income}/min, visiteurs {visitors}`
end

function DebugController.Start()
	-- Planche des icônes (constat 4 de la relecture ui-ux) : Studio ET places de test publiées (capture sur PS5) ;
	-- IconSheet.Bind ne fait rien ailleurs.
	IconSheet.Bind()
	if not RunService:IsStudio() then
		return
	end
	local player = Players.LocalPlayer

	Net.OnClientEvent(Network.Names.ActionResult, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local result = payload :: ClientContract.ActionResult
		print(
			`[Debug] ActionResult {result.action} : {if result.ok then "accepté" else "refusé"}`
				.. (if result.error then ` ({result.error})` else "")
		)
	end)

	-- Journal de réplication : chaque changement d'objectif vu par le client. Jalon 5 : plus de ligne à chaque
	-- changement du solde (les recettes des visiteurs arrivent chaque seconde) ; F7 pour le solde.
	player:GetAttributeChangedSignal(ATTR.CurrentObjective):Connect(function()
		print(`[Debug] Client : {describeEconomy(player)}`)
	end)

	local action = InputController.GetAction("DebugShowEconomy")
	if action == nil then
		warn("[Debug] Action DebugShowEconomy absente : raccourci F7 inactif")
		return
	end
	action.Pressed:Connect(function()
		print(`[Debug] Client (F7) : {describeEconomy(player)}`)
	end)
	print("[Debug] Studio : F7 = afficher le solde et l'objectif vus par le client")
end

return DebugController
