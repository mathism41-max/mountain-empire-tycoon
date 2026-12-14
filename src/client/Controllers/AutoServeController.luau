--!strict
-- AutoServeController : geste de l'encaissement automatique (DEC-179) : à chaque client servi par le serveur derrière le guichet (ActionResult « CounterServe »), le personnage LOCAL donne un coup de bras dans le vide (bras levé vers l'avant puis rabattu, ≈ 0,35 s). Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est envoyé au serveur : la zone, l'immobilité (150 s -> 5 s) et la cadence (2,5 s) sont décidées par
--   Services/CounterService (Utilities/AutoServeRules).
-- - Son et vibration légère : déjà joués à chaque client servi par UI/CounterPrompt.OnResult (Feedback « Serve » :
--   son de caisse gardé en attendant celui d'ElevenLabs, impulsion Small 0,22 pendant 40 ms par HapticEffect, repli
--   HapticService, réglages du joueur) ; rien de doublé ici.
-- - Pose : Transform de l'épaule droite écrit en RunService.PreSimulation (après l'Animator, avant la physique), sans
--   accumulation (SkiFeelRules.BaseTransform, comme SkiFeelController) ; connexion seulement pendant le geste.
--   Transform n'est pas répliqué : seul ce joueur voit le geste. « Réduire les mouvements » : geste deux fois plus petit.
-- - Aucun geste pendant une cinématique, en mode construction, assis ou en véhicule.
--
-- API publique : aucune.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AutoServeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AutoServeRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local SkiFeelRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkiFeelRules"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

local AutoServeController = {}

local player = Players.LocalPlayer

type Swing = {
	joint: any, -- Motor6D ou AnimationConstraint (propriété Transform commune)
	startedAt: number,
	reduced: boolean,
	lastWritten: CFrame?,
	lastBase: CFrame?,
}

local swing: Swing? = nil
local connection: RBXScriptConnection? = nil

local function readTransform(joint: any): CFrame?
	local ok, value = pcall(function()
		return joint.Transform
	end)
	return if ok and typeof(value) == "CFrame" then value else nil
end

local function flag(fn: () -> boolean): boolean
	local ok, value = pcall(fn)
	return ok and value == true
end

-- Épaule droite du personnage R15 (un AnimationConstraint passe avant un Motor6D du même nom).
local function shoulder(character: Model): any
	local found: any = nil
	for _, descendant in character:GetDescendants() do
		if descendant.Name == "RightShoulder" and readTransform(descendant) ~= nil then
			if found == nil or descendant:IsA("AnimationConstraint") then
				found = descendant
			end
		end
	end
	return found
end

local function stop()
	local current = swing
	swing = nil
	if connection then
		connection:Disconnect()
		connection = nil
	end
	-- Pose animée rendue là où l'Animator ne l'a pas réécrite.
	if current and current.lastWritten and current.lastBase and current.joint.Parent then
		if readTransform(current.joint) == current.lastWritten then
			current.joint.Transform = current.lastBase
		end
	end
end

local function step()
	local current = swing
	if current == nil or current.joint.Parent == nil then
		stop()
		return
	end
	local t = os.clock() - current.startedAt
	if t >= AutoServeRules.SwingSeconds then
		stop()
		return
	end
	local transform = readTransform(current.joint)
	if transform == nil then
		stop()
		return
	end
	local base = SkiFeelRules.BaseTransform(transform, current.lastWritten, current.lastBase)
	local lift, inward = AutoServeRules.SwingAngles(t, current.reduced)
	local value = base * CFrame.Angles(lift, inward, 0)
	current.joint.Transform = value
	current.lastWritten = value
	current.lastBase = base
end

local function play()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or humanoid == nil or humanoid.Sit or humanoid.Health <= 0 then
		return
	end
	if flag(CinematicController.IsPlaying) or flag(BuildController.IsBuilding) then
		return
	end
	local joint = shoulder(character)
	if joint == nil then
		return
	end
	stop()
	swing = {
		joint = joint,
		startedAt = os.clock(),
		reduced = flag(CinematicController.IsReducedMotion),
		lastWritten = nil,
		lastBase = nil,
	}
	connection = RunService.PreSimulation:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn(`[AutoServe] {err}`)
			stop()
		end
	end)
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: any
	if result.action == "CounterServe" and result.ok == true and AutoServeRules.Enabled then
		play()
	end
end

function AutoServeController.Init() end

function AutoServeController.Start()
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player.CharacterRemoving:Connect(function()
		stop()
	end)
end

return AutoServeController
