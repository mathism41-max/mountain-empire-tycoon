--!strict
-- GuideSeenService : guides déjà vus (DEC-157 point 5) : seul service qui écrit profile.Data.guides (un bit par guide, Utilities/GuideSeenRules), Remote GuideSeen validée et limitée, attribut Player GuidesSeen. Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - GuideSeen : (id[, ending]) ; identifiant de la liste FERMÉE GuideSeenRules.Ids, façon de finir facultative
--   (FunnelRules.Ending), nombre exact d'arguments (GuideSeenRules.ValidSeenArgs, appliqué par Net AVANT le handler) ;
--   seau de 4 jetons rechargé de 0,25 / s (Types/Network). Déjà vu : rien n'est écrit.
-- - AUCUN effet sur la simulation, l'économie, la construction, l'XP ou les objectifs : seul le client lit ce champ
--   (un guide vu ne revient pas). Un client qui ment ne gagne rien : il choisit seulement les guides qu'il ne voit plus.
-- - Sauvegarde : champ FACULTATIF `guides` (clé `gd`, écrite seulement si un guide est vu), sans changer de schéma
--   (Types/PlayerData). Au plus GuideSeenRules.MaxWords entiers (~40 octets au pire).
-- - « Revoir les aides » (Remote HintsReplay, CinematicService) : GuideSeenService.Forget oublie TOUS les guides.
-- - Lecture : attribut Player GuidesSeen (GuideSeenRules.ToAttribute), posé au chargement (ProfileLoaded, avant
--   DataState = "Loaded") et après chaque ajout. Aucune Remote vers le client.
-- - Mesure : guide du projecteur réussi ou passé -> TelemetryService.HintEnded (une fois par joueur et par guide ;
--   TelemetryService ignore les identifiants qui ne sont pas des notions du projecteur).
--
-- API publique (serveur) :
--   GuideSeenService.HasSeen(player, id): boolean
--   GuideSeenService.Forget(player): number          -- « Revoir les aides » : rend le nombre de guides oubliés
--   GuideSeenService.ResetForDebug(player): boolean  -- Studio seulement (MET_Debug « HintsReset »)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local FunnelRules = require(Shared.Utilities.FunnelRules)
local GuideSeenRules = require(Shared.Utilities.GuideSeenRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local PlayerDataService = require(script.Parent.PlayerDataService)
local TelemetryService = require(script.Parent.TelemetryService)

local ATTR = ClientContract.PlayerAttributes

local GuideSeenService = {}

-- Les mots de la sauvegarde (créés s'ils manquent : profil chargé par un serveur plus ancien, puis migré en mémoire).
local function wordsOf(player: Player): GuideSeenRules.Words?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	if typeof(data.guides) ~= "table" then
		data.guides = GuideSeenRules.New()
	end
	return data.guides
end

local function publish(player: Player, words: GuideSeenRules.Words)
	player:SetAttribute(ATTR.GuidesSeen, GuideSeenRules.ToAttribute(words))
end

local function onSeen(player: Player, id: unknown, ending: unknown)
	local words = wordsOf(player)
	if words == nil or not GuideSeenRules.IsGuide(id) then
		return
	end
	local key = id :: string
	if GuideSeenRules.Set(words, key) then
		publish(player, words)
		PlayerDataService.MarkDirty(player)
		TelemetryService.HintEnded(player, key, FunnelRules.Ending(ending))
	end
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	local words = wordsOf(player)
	if words then
		publish(player, words)
	end
end

function GuideSeenService.HasSeen(player: Player, id: string): boolean
	local words = wordsOf(player)
	return words ~= nil and GuideSeenRules.Has(words, id)
end

-- « Revoir les aides » (appelé par CinematicService, seul handler de HintsReplay) : tout est oublié et republié.
function GuideSeenService.Forget(player: Player): number
	local words = wordsOf(player)
	if words == nil then
		return 0
	end
	local count = GuideSeenRules.Clear(words)
	if count > 0 then
		PlayerDataService.MarkDirty(player)
	end
	publish(player, words)
	return count
end

function GuideSeenService.ResetForDebug(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	return GuideSeenService.Forget(player) >= 0 and PlayerDataService.GetProfile(player) ~= nil
end

function GuideSeenService.Init() end

function GuideSeenService.Start()
	Net.OnServerEvent(Network.Names.GuideSeen, GuideSeenRules.ValidSeenArgs, onSeen)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return GuideSeenService
