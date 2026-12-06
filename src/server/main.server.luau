--!strict
-- main.server : point d'entrée serveur unique ; crée les Remotes puis lance le cycle Init/Start des Services. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Côté serveur, le contenu de ReplicatedStorage (synchronisé par Rojo) est présent dès le démarrage.
local Lifecycle = require(ReplicatedStorage.Shared.Utilities.Lifecycle)
local Net = require(ReplicatedStorage.Shared.Net)

-- Les Remotes existent avant tout Init : les services peuvent s'y abonner dès leur Init/Start.
Net.CreateRemotes()

Lifecycle.Run(script.Parent:WaitForChild("Services"), "Server")
