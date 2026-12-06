--!strict
-- CinematicService : indicateur « déjà vu » des cinématiques (D12) : publication au chargement, Remote CinematicSeen validée. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 decies) :
-- - Seul service qui écrit profile.Data.cinematicsSeen (ajout synchrone d'une entrée, puis MarkDirty).
-- - CinematicSeen : seau de 2 jetons rechargé de 0,1 / s (Net + RateLimiter), un seul argument, identifiant de
--   Config/Cinematics.SeenIds (CinematicRules.IsSeenId). Déjà vue : rien n'est écrit. Plafond Limits.SchemaMaxCinematics.
-- - AUCUN effet sur la simulation, l'économie, la construction ou les objectifs : seul le client lit cet indicateur
--   (premier lancement : arrivée longue ; ensuite : arrivée courte). Un client qui ment ne gagne rien : il choisit
--   seulement quelle cinématique il voit.
-- - Lecture : attribut Player "CinematicsSeen" (CinematicRules.EncodeSeen), posé au chargement avant
--   DataState = "Loaded" (ProfileLoaded) et après chaque ajout. Aucune Remote ToClient.
--
-- API publique (serveur) :
--   CinematicService.HasSeen(player, id): boolean
--   CinematicService.ResetProfileForDebug(player): boolean   -- Studio seulement (MET_Debug) : oublie tout

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local ClientContract = require(Shared.Types.ClientContract)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local PlayerDataService = require(script.Parent.PlayerDataService)

local ATTR = ClientContract.PlayerAttributes

local CinematicService = {}

local function publish(player: Player, set: { [string]: number })
	player:SetAttribute(ATTR.CinematicsSeen, CinematicRules.EncodeSeen(set))
end

local function countOf(set: { [string]: number }): number
	local count = 0
	for _ in set do
		count += 1
	end
	return count
end

-- Validation Net (sous pcall) : exactement un argument, identifiant déclaré.
local function validateSeen(id: unknown, ...: unknown): boolean
	if select("#", ...) > 0 then
		return false
	end
	return CinematicRules.IsSeenId(id)
end

local function onSeen(player: Player, id: unknown)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not CinematicRules.IsSeenId(id) then
		return
	end
	local key = id :: string
	local set = profile.Data.cinematicsSeen
	if set[key] ~= nil or countOf(set) >= Limits.SchemaMaxCinematics then
		return
	end
	set[key] = os.time()
	publish(player, set)
	PlayerDataService.MarkDirty(player)
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.cinematicsSeen)
end

function CinematicService.HasSeen(player: Player, id: string): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and profile.Data.cinematicsSeen[id] ~= nil
end

-- MET_Debug (Studio seulement) : vide l'ensemble pour rejouer l'arrivée du premier lancement au prochain chargement.
function CinematicService.ResetProfileForDebug(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	table.clear(profile.Data.cinematicsSeen)
	publish(player, profile.Data.cinematicsSeen)
	PlayerDataService.MarkDirty(player)
	return true
end

function CinematicService.Init() end

function CinematicService.Start()
	Net.OnServerEvent(Network.Names.CinematicSeen, validateSeen, onSeen)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return CinematicService
