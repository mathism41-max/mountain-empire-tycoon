--!strict
-- LegacyController : montre, chez CHAQUE client, le skin « Héritage de Steve » des skis portés par chaque joueur (DEC-147) avec l'échelle d'effets de rareté (DEC-149, style DEC-150), et démarre le pas commun des effets de rareté (Utilities/RarityFx). Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Source : attribut Player LegacySkis (rareté portée, publié par DailyGiftService) : le skin d'un joueur se voit chez
--   tous les autres. Aucune Remote, rien d'envoyé.
-- - Skis : le modèle porté (Utilities/SkiModels.WornName, posé par le serveur) reçoit localement le skin de l'Art
--   (Utilities/LegacyModels.ApplySkiSkin : SurfaceAppearance ou image du dessus, bande, surcouche Divine) puis ses
--   effets (LegacyModels.SkiFxHost + RarityFx.Attach : liseré, éclats, lueur, étincelles, flammes, aurore) ; refait à
--   chaque nouveau modèle (changement de mode) et à chaque changement d'attribut.
-- - Traînée de poudreuse : Controllers/SkiFeelController (Utilities/LegacyTrailFx), avec la gerbe.
-- - Budget, distance, « réduire les mouvements », effets réduits ou coupés : Utilities/RarityFx (contexte lu ici :
--   Controllers/SnowLifeController.GetLevel / IsReducedMotion).
--
-- API : LegacyController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local LegacyModels = require(Utilities:WaitForChild("LegacyModels"))
local RarityFx = require(Utilities:WaitForChild("RarityFx"))
local SkiModels = require(Utilities:WaitForChild("SkiModels"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local ATTR = ClientContract.PlayerAttributes

type Tracked = {
	character: Model?,
	connections: { RBXScriptConnection },
	skisRarity: string,
	skisModel: Instance?,
	handle: RarityFx.Handle?,
	art: boolean,
}

local LegacyController = {}

local tracked: { [Player]: Tracked } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}

local function context(): (string, boolean)
	local okLevel, level = pcall(SnowLifeController.GetLevel)
	local okMotion, motion = pcall(SnowLifeController.IsReducedMotion)
	return if okLevel and typeof(level) == "string" then level else "Full", okMotion and motion == true
end

local function wornSkis(character: Model?): Instance?
	return if character then character:FindFirstChild(SkiModels.WornName) else nil
end

local function applySkis(player: Player, entry: Tracked)
	RarityFx.Detach(entry.handle)
	entry.handle = nil
	if tracked[player] ~= entry then
		return -- QA 2026-12-11 : appel différé (ChildAdded) arrivé après le départ du joueur : aucun handle orphelin
	end
	local model = wornSkis(entry.character)
	entry.skisModel = model
	if model == nil then
		return
	end
	local ok, skin = pcall(LegacyModels.ApplySkiSkin, model, entry.skisRarity, ReplicatedStorage)
	if not ok then
		warn(`[Legacy] Skin des skis : {skin}`)
		return
	end
	entry.art = skin.art
	local okHost, host = pcall(LegacyModels.SkiFxHost, model, skin, player == Players.LocalPlayer)
	if okHost and host then
		entry.handle = RarityFx.Attach(host, skin.rarity)
	elseif not okHost then
		warn(`[Legacy] Effets des skis : {host}`)
	end
end

local function readAttributes(player: Player, entry: Tracked)
	local skis = player:GetAttribute(ATTR.LegacySkis)
	entry.skisRarity = if typeof(skis) == "string" then skis else ""
end

local function attachCharacter(player: Player, character: Model)
	local entry = tracked[player]
	if entry == nil then
		return
	end
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	entry.connections = {}
	entry.character = character
	table.insert(
		entry.connections,
		character.ChildAdded:Connect(function(child: Instance)
			if child.Name == SkiModels.WornName then
				task.defer(applySkis, player, entry) -- pièces du modèle soudées au même pas
			end
		end)
	)
	table.insert(
		entry.connections,
		character.ChildRemoved:Connect(function(child: Instance)
			if child == entry.skisModel then
				RarityFx.Detach(entry.handle)
				entry.handle = nil
				entry.skisModel = nil
			end
		end)
	)
	applySkis(player, entry)
end

local function track(player: Player)
	if tracked[player] then
		return
	end
	local entry: Tracked = {
		character = nil,
		connections = {},
		skisRarity = "",
		skisModel = nil,
		handle = nil,
		art = false,
	}
	tracked[player] = entry
	readAttributes(player, entry)
	local list: { RBXScriptConnection } = {}
	table.insert(
		list,
		player:GetAttributeChangedSignal(ATTR.LegacySkis):Connect(function()
			readAttributes(player, entry)
			applySkis(player, entry)
		end)
	)
	table.insert(
		list,
		player.CharacterAdded:Connect(function(character: Model)
			attachCharacter(player, character)
		end)
	)
	playerConnections[player] = list
	if player.Character then
		attachCharacter(player, player.Character)
	end
end

local function untrack(player: Player)
	local entry = tracked[player]
	tracked[player] = nil
	if entry then
		for _, connection in entry.connections do
			connection:Disconnect()
		end
		RarityFx.Detach(entry.handle)
		entry.handle = nil
	end
	for _, connection in playerConnections[player] or {} do
		connection:Disconnect()
	end
	playerConnections[player] = nil
end

-- MET_Debug / Studio : skin et effets de chaque joueur.
function LegacyController.GetDebug(): { [string]: any }
	local list = {}
	for player, entry in tracked do
		table.insert(list, {
			player = player.Name,
			skis = entry.skisRarity,
			art = entry.art,
			fx = entry.handle ~= nil,
		})
	end
	local level, reduced = context()
	return { players = list, fxObjects = RarityFx.Count(), level = level, reducedMotion = reduced }
end

function LegacyController.Init() end

function LegacyController.Start()
	RarityFx.Start(context)
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end
end

return LegacyController
