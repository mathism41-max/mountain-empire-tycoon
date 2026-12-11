--!strict
-- PromptGate : coupe les invites de proximité (ProximityPromptService.Enabled) avec des raisons CUMULÉES, pour que deux systèmes ne s'écrasent pas. Propriétaire : lead-luau-developer.
--
-- Relecture QA S3-27 (2026-12-11). Règle : tout code client qui veut couper les invites passe par
-- PromptGate.Set(raison, true / false) et n'écrit JAMAIS ProximityPromptService.Enabled lui-même. Les invites reviennent
-- quand la dernière raison est levée. Logique : Utilities/ReasonGate (testée). Aucun Init ni Start nécessaire.
--
-- API (client) :
--   PromptGate.Set(reason: string, off: boolean)
--   PromptGate.IsOff(): boolean

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReasonGate =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("ReasonGate"))

local PromptGate = {}

local gate = ReasonGate.new(function(blocked: boolean)
	local ok, err = pcall(function()
		ProximityPromptService.Enabled = not blocked
	end)
	if not ok then
		warn(`[PromptGate] invites {if blocked then "coupées" else "rendues"} : {err}`)
	end
end)

function PromptGate.Set(reason: string, off: boolean)
	gate:Set(reason, off)
end

function PromptGate.IsOff(): boolean
	return gate:IsBlocked()
end

return PromptGate
