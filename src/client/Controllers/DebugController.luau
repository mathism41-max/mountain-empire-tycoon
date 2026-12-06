--!strict
-- DebugController : raccourcis de test réservés à Studio (F7 = TutorialAdvance) et journal des ActionResult. Propriétaire : lead-luau-developer.
-- Inactif hors Studio. Le client n'envoie qu'une intention (« étape actuelle + 1 ») ; le serveur décide.
-- Chaîne du premier jalon : DebugTutorialAdvance (InputController) -> Net.FireServer("TutorialAdvance")
-- -> serveur (débit, Guard, séquence) -> attribut TutorialStep -> ActionResult (journalisé ici).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local InputController = require(script.Parent:WaitForChild("InputController"))

local DebugController = {}

function DebugController.Start()
	if not RunService:IsStudio() then
		return
	end
	local action = InputController.GetAction("DebugTutorialAdvance")
	if action == nil then
		warn("[Debug] Action DebugTutorialAdvance absente : raccourci F7 inactif")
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
				.. ` ; TutorialStep = {player:GetAttribute(ClientContract.PlayerAttributes.TutorialStep)}`
		)
	end)

	action.Pressed:Connect(function()
		local current = player:GetAttribute(ClientContract.PlayerAttributes.TutorialStep)
		if typeof(current) ~= "number" then
			warn("[Debug] Profil pas encore chargé (attribut TutorialStep absent)")
			return
		end
		Net.FireServer(Network.Names.TutorialAdvance, current + 1)
	end)
	print("[Debug] Studio : F7 = avancer le tutoriel (TutorialAdvance)")
end

return DebugController
