--!strict
-- MovementService : SEUL écrivain serveur de Humanoid.WalkSpeed : marche de base, sprint maintenu (intention SprintSet) et boost Vitesse (DEC-061). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md ; skill roblox-security-review) :
-- - Le serveur décide la vitesse : MovementRules.WalkSpeed (marche Config/Movement.BaseWalkSpeed = 20, sprint 28 à
--   pied seulement, boost Vitesse = base × Multiplier borné 1..2 = 40, le sprint n'ajoute rien pendant le boost).
-- - SprintSet(on) : INTENTION seulement (un booléen, schéma MovementRules.IsValidSprintRequest, seau 6 / 4 par s de
--   Types/Network, rejet silencieux compté par Net). Aucune vitesse n'est lue du client. Le sprint est ignoré pendant la
--   conduite de la dameuse (GroomerService.IsDriving) et assis (Humanoid.Sit) ; construction, menu et cinématique
--   sont des états du client, qui n'envoie alors pas de sprint (et fige son personnage localement).
-- - Écriture seulement si la valeur change : une écriture répliquée écraserait le gel local du client
--   (BuildController le rétablit, voir freezeCharacter). Réapparition : vitesse de marche posée dès le Humanoid présent,
--   sprint oublié (le client renvoie son état).
-- - Limite connue (Roblox) : le personnage est simulé par son client ; un client modifié peut changer sa WalkSpeed
--   localement. Aucun gain d'argent ni d'XP n'en dépend (pas d'anti-triche de vitesse ici).
--
-- API publique (serveur) :
--   MovementService.SetSpeedBoost(player, active)   -- BoostService (état du boost Vitesse) ; recalcule la vitesse
--   MovementService.Refresh(player)                  -- recalcule et applique (sans effet si rien ne change)
--   MovementService.IsSprinting(player): boolean     -- intention reçue (pas forcément appliquée : dameuse, assis)
-- Remote : SprintSet (ToServer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MovementRules = require(Shared.Utilities.MovementRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local GroomerService = require(script.Parent.GroomerService)

local HUMANOID_WAIT_SECONDS = 10

local MovementService = {}

local sprinting: { [Player]: boolean } = {}
local boosted: { [Player]: boolean } = {}

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function contextOf(player: Player, humanoid: Humanoid): MovementRules.MoveContext
	if humanoid.Health <= 0 then
		return "Absent"
	elseif GroomerService.IsDriving(player) then
		return "Groomer"
	elseif humanoid.Sit then
		return "Seated"
	end
	return "OnFoot"
end

function MovementService.Refresh(player: Player)
	local humanoid = humanoidOf(player)
	if humanoid == nil then
		return
	end
	local speed = MovementRules.WalkSpeed({
		sprint = sprinting[player] == true,
		speedBoost = boosted[player] == true,
		context = contextOf(player, humanoid),
	})
	-- 2026-12-08 : vitesse x2 du menu admin (AdminService, créateur seulement ; attribut posé par le serveur).
	if player:GetAttribute("AdminSpeed") == true then
		speed *= 2
	end
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end
end

function MovementService.SetSpeedBoost(player: Player, active: boolean)
	boosted[player] = active
	MovementService.Refresh(player)
end

function MovementService.IsSprinting(player: Player): boolean
	return sprinting[player] == true
end

local function onSprintSet(player: Player, onArg: unknown)
	sprinting[player] = onArg == true -- schéma déjà vérifié par Net (un booléen)
	MovementService.Refresh(player)
end

local function onCharacterAdded(player: Player, character: Model)
	sprinting[player] = false
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
		if humanoid and humanoid:IsA("Humanoid") and player.Character == character then
			MovementService.Refresh(player)
		end
	end)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

function MovementService.Init() end

function MovementService.Start()
	Net.OnServerEvent(Network.Names.SprintSet, MovementRules.IsValidSprintRequest, onSprintSet)
	GroomerService.DriveEnded:Connect(function(player: Player, _info)
		MovementService.Refresh(player)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		sprinting[player] = nil
		boosted[player] = nil
	end)
end

return MovementService
