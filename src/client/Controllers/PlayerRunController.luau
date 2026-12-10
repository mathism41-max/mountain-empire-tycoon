--!strict
-- PlayerRunController : course du personnage du joueur avec l'animation Blender de l'Art (DEC-115, Run_R15 : Config/CharacterRigs.Clips.Run) à la place du clip de course du script Animate de Roblox ; identifiant 0 : rien ne change (clip de course d'Animate). Propriétaire : lead-luau-developer.
--
-- Le script Animate (R15) lit ses clips dans des StringValue (« run ») qui contiennent des Animation (« RunAnim ») et se
-- recharge quand l'une d'elles change. On remplace seulement l'AnimationId des Animation de « run », puis on le
-- réimpose si le chargement de l'avatar (pack d'animations du joueur) le réécrit. Aucune Remote : affichage local, la
-- course est répliquée par l'Animator du personnage comme toute animation du joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))

local PlayerRunController = {}

local WAIT_SECONDS = 10

local player = Players.LocalPlayer
local connections: { RBXScriptConnection } = {}

local function clear()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function enforce(slot: Instance, id: string)
	for _, child in slot:GetChildren() do
		if child:IsA("Animation") and child.AnimationId ~= id then
			child.AnimationId = id
		end
	end
end

local function watch(animation: Animation, slot: Instance, id: string)
	table.insert(
		connections,
		animation:GetPropertyChangedSignal("AnimationId"):Connect(function()
			if animation.AnimationId ~= id then
				enforce(slot, id) -- pack d'animations appliqué après coup : la course de l'Art reste
			end
		end)
	)
end

local function onCharacter(character: Model)
	clear()
	local id = R15Rules.ClipAsset((CharacterRigs.Clips :: { [string]: number }).Run)
	if id == nil then
		return
	end
	local animate = character:WaitForChild("Animate", WAIT_SECONDS)
	local slot = if animate then animate:WaitForChild("run", WAIT_SECONDS) else nil
	if slot == nil or player.Character ~= character then -- personnage remplacé pendant l'attente
		return
	end
	local target = id :: string
	enforce(slot, target)
	for _, child in slot:GetChildren() do
		if child:IsA("Animation") then
			watch(child, slot, target)
		end
	end
	table.insert(
		connections,
		slot.ChildAdded:Connect(function(child: Instance)
			if child:IsA("Animation") then
				child.AnimationId = target
				watch(child, slot, target)
			end
		end)
	)
end

function PlayerRunController.Start()
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(clear)
	local current = player.Character
	if current then
		task.spawn(onCharacter, current)
	end
end

return PlayerRunController
