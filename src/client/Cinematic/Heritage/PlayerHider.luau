--!strict
-- PlayerHider : pendant « L'héritage d'Émile », cache CHEZ CE JOUEUR SEULEMENT tous les personnages (le sien compris), leurs étiquettes et les véhicules (motoneiges, dameuses), puis rétablit tout à l'identique (risque 2). Propriétaire : lead-luau-developer.
--
-- - LocalTransparencyModifier = 1 sur les pièces et décalques (propriété locale : le serveur et les autres joueurs ne
--   voient rien changer). Étiquettes : BillboardGui / SurfaceGui coupés, Humanoid.DisplayDistanceType = None ; lumières,
--   particules et traînées des véhicules coupées. Chaque valeur d'origine est notée puis rendue à la fin.
-- - Un joueur qui arrive, un personnage qui réapparaît, une pièce ajoutée pendant la cinématique sont cachés aussi
--   (connexions retirées à la fin). Le contrôleur de transparence de la caméra Roblox peut remettre la transparence de
--   son propre personnage : StepOwn la réapplique à chaque image (une vingtaine de pièces).
-- - Les mains du joueur à l'écran (plans 6 et 7) viennent d'une COPIE de son avatar (HeritageScene), jamais du vrai.
--
-- API :
--   PlayerHider.Begin(): Hider ; PlayerHider.StepOwn(hider) ; PlayerHider.Refresh(hider) ; PlayerHider.End(hider)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

export type Hider = {
	parts: { [Instance]: boolean }, -- pièces et décalques passés à 1 (rendus à 0)
	toggles: { [Instance]: boolean }, -- Enabled d'origine (étiquettes, lumières, particules)
	humanoids: { [Humanoid]: Enum.HumanoidDisplayDistanceType },
	roots: { Instance },
	connections: { RBXScriptConnection },
	ownParts: { Instance },
	active: boolean,
}

local PlayerHider = {}

local VEHICLE_TAGS = { "MET_Snowmobile", ClientContract.GroomerTag }

local function hideOne(hider: Hider, instance: Instance)
	if not hider.active then
		return
	end
	if instance:IsA("BasePart") or instance:IsA("Decal") then
		(instance :: any).LocalTransparencyModifier = 1
		hider.parts[instance] = true
	elseif instance:IsA("LayerCollector") then
		if hider.toggles[instance] == nil then
			hider.toggles[instance] = (instance :: any).Enabled
		end
		(instance :: any).Enabled = false
	elseif
		instance:IsA("Light")
		or instance:IsA("ParticleEmitter")
		or instance:IsA("Trail")
		or instance:IsA("Beam")
	then
		if hider.toggles[instance] == nil then
			hider.toggles[instance] = (instance :: any).Enabled
		end
		(instance :: any).Enabled = false
	elseif instance:IsA("Humanoid") then
		if hider.humanoids[instance] == nil then
			hider.humanoids[instance] = instance.DisplayDistanceType
		end
		instance.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

local function hideTree(hider: Hider, root: Instance)
	table.insert(hider.roots, root)
	hideOne(hider, root)
	for _, descendant in root:GetDescendants() do
		hideOne(hider, descendant)
	end
	table.insert(
		hider.connections,
		root.DescendantAdded:Connect(function(descendant: Instance)
			hideOne(hider, descendant)
		end)
	)
end

local function watchPlayer(hider: Hider, player: Player)
	if player.Character then
		hideTree(hider, player.Character)
	end
	table.insert(
		hider.connections,
		player.CharacterAdded:Connect(function(character: Model)
			hideTree(hider, character)
			if player == Players.LocalPlayer then
				hider.ownParts = character:GetDescendants()
			end
		end)
	)
end

function PlayerHider.Begin(): Hider
	local hider: Hider = {
		parts = {},
		toggles = {},
		humanoids = {},
		roots = {},
		connections = {},
		ownParts = {},
		active = true,
	}
	for _, player in Players:GetPlayers() do
		watchPlayer(hider, player)
	end
	table.insert(
		hider.connections,
		Players.PlayerAdded:Connect(function(player: Player)
			watchPlayer(hider, player)
		end)
	)
	for _, tag in VEHICLE_TAGS do
		for _, vehicle in CollectionService:GetTagged(tag) do
			hideTree(hider, vehicle)
		end
		table.insert(
			hider.connections,
			CollectionService:GetInstanceAddedSignal(tag):Connect(function(vehicle: Instance)
				hideTree(hider, vehicle)
			end)
		)
	end
	local own = Players.LocalPlayer.Character
	hider.ownParts = if own then own:GetDescendants() else {}
	return hider
end

-- Son propre personnage : le contrôleur de transparence de la caméra peut le rendre visible ; réappliqué à chaque image.
function PlayerHider.StepOwn(hider: Hider)
	if not hider.active then
		return
	end
	for _, instance in hider.ownParts do
		if (instance:IsA("BasePart") or instance:IsA("Decal")) and (instance :: any).LocalTransparencyModifier < 1 then
			(instance :: any).LocalTransparencyModifier = 1
			hider.parts[instance] = true
		end
	end
end

-- Contrôle lent (4 fois par seconde) : une pièce remise visible par un autre script est recachée.
function PlayerHider.Refresh(hider: Hider)
	if not hider.active then
		return
	end
	for instance in hider.parts do
		if instance.Parent and (instance :: any).LocalTransparencyModifier < 1 then
			(instance :: any).LocalTransparencyModifier = 1
		end
	end
end

function PlayerHider.End(hider: Hider)
	if not hider.active then
		return
	end
	hider.active = false
	for _, connection in hider.connections do
		connection:Disconnect()
	end
	table.clear(hider.connections)
	for instance in hider.parts do
		pcall(function()
			(instance :: any).LocalTransparencyModifier = 0
		end)
	end
	for instance, enabled in hider.toggles do
		pcall(function()
			(instance :: any).Enabled = enabled
		end)
	end
	for humanoid, mode in hider.humanoids do
		pcall(function()
			humanoid.DisplayDistanceType = mode
		end)
	end
	table.clear(hider.parts)
	table.clear(hider.toggles)
	table.clear(hider.humanoids)
	table.clear(hider.roots)
	table.clear(hider.ownParts)
end

return PlayerHider
