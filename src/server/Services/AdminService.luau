--!strict
-- AdminService : mini menu admin du créateur (2026-12-08, demande du créateur pour ses tests sur PS5). Propriétaire : lead-luau-developer.
--
-- - Seul le compte du créateur (UserId vérifié ICI, jamais une valeur du client) peut s'en servir ; l'attribut
--   Player « IsAdmin » ne fait qu'afficher le menu chez lui. Les commandes des autres joueurs sont ignorées.
-- - Commandes (Remote AdminCommand) : "Speed" (vitesse x2 à pied, bascule ; MovementService lit l'attribut
--   « AdminSpeed ») et "Night" (passe tout de suite à la nuit ou au jour : DayCycleService.SkipPhaseForAdmin ; le
--   gameplay de nuit suit, et le ciel du client devient nuit par DayCycleController).
-- - "Party" (Fête sans plafond) et "Mission" (valide la mission ouverte) : SEULEMENT en Studio et sur les places de
--   test (store "Dev" ou "Memory", PlayerDataService.GetStoreKind : règle « fermé par défaut » de Config.Deployment).
--   Sur la place de production (store "Production") ou sans store, elles sont refusées (audit QA du 2026-12-10, m5 :
--   chiffres d'analyse et classements du créateur faussés). "Speed" et "Night" restent partout. L'attribut Player
--   « AdminTestCommands » (booléen) dit au menu si ces deux commandes sont permises (affichage seulement).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AdminRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local BoostService = require(script.Parent.BoostService)
local DayCycleService = require(script.Parent.DayCycleService)
local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StoryService = require(script.Parent.StoryService)

local ADMIN_USER_IDS: { [number]: boolean } = {
	[12118595570] = true, -- créateur du jeu
}

local AdminService = {}

local function isAdmin(player: Player): boolean
	if ADMIN_USER_IDS[player.UserId] then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and game.CreatorId ~= 0 and player.UserId == game.CreatorId
end

-- m5 : commandes de test (Fête sans plafond, mission validée) permises seulement en Studio et sur les places de test.
local function testCommandsAllowed(): boolean
	return AdminRules.TestCommandsAllowed(PlayerDataService.GetStoreKind())
end

local function onCommand(player: Player, command: unknown)
	if not isAdmin(player) then
		return
	end
	local kind = PlayerDataService.GetStoreKind()
	if not AdminRules.Allowed(command, kind) then
		print(`[Admin] {player.UserId} : {tostring(command)} refusée hors Studio et places de test (store {kind})`)
		return
	end
	if command == "Speed" then
		player:SetAttribute("AdminSpeed", player:GetAttribute("AdminSpeed") ~= true)
		MovementService.Refresh(player)
	elseif command == "Party" then
		-- Fête lancée tout de suite (sans réserve ni plafond quotidien : BoostService.StartPartyForAdmin).
		print(`[Admin] {player.UserId} : Fête jusqu'à {tostring(BoostService.StartPartyForAdmin(player))}`)
	elseif command == "Mission" then
		print(`[Admin] {player.UserId} : mission validée {tostring(StoryService.CompleteOpenForAdmin(player))}`)
	elseif command == "Night" then
		-- 2026-12-10 : la nuit vaut pour tout le serveur ; refusée dès qu'un autre joueur est là.
		if #Players:GetPlayers() > 1 then
			print(`[Admin] {player.UserId} : Nuit refusée (autres joueurs sur le serveur)`)
			return
		end
		local state = DayCycleService.SkipPhaseForAdmin()
		print(`[Admin] {player.UserId} : passage à la phase {state.phase}`)
	end
end

local function onPlayer(player: Player)
	if isAdmin(player) then
		player:SetAttribute("IsAdmin", true)
		player:SetAttribute("AdminTestCommands", testCommandsAllowed())
	end
	player.CharacterAdded:Connect(function()
		task.defer(MovementService.Refresh, player)
	end)
end

function AdminService.Init() end

function AdminService.Start()
	Net.OnServerEvent(Network.Names.AdminCommand, AdminRules.IsValidCommand, onCommand)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return AdminService
