--!strict
-- main.client : point d'entrée client unique ; lance le cycle Init/Start des Controllers. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Lifecycle = require(Shared:WaitForChild("Utilities"):WaitForChild("Lifecycle"))

Lifecycle.Run(script.Parent:WaitForChild("Controllers"), "Client")
