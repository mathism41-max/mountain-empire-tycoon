--!strict
-- AnnounceService : annonces sur le serveur (diamant givré, neige dorée de la boule à neige) envoyées à tous les joueurs par la Remote ServerAnnounce, à cadence limitée par le serveur. Propriétaire : lead-luau-developer.
-- Collection v6, point 6 (docs/ui/SAC_ET_REVELATION.md §4 ; affichage : UI/ServerBanner par Controllers/BagController).
--
-- Garanties :
-- - Une annonce par BagRules.AnnounceGap (60 s) et par serveur ; les suivantes sont OUBLIÉES (comptées) : aucun joueur
--   ne peut inonder les écrans, même en ouvrant beaucoup de coffres.
-- - Contenu décidé par le serveur seulement (appelants : ChestService pour un diamant numéroté, service de la boule à
--   neige pour la neige dorée ; aucun n'existe encore). Aucune Remote client -> serveur.
-- - Nom affiché : DisplayName du joueur (déjà filtré par Roblox) ; aucun texte libre.
--
-- API publique :
--   AnnounceService.Announce(player, kind, itemId?, serial?): boolean  -- false : cadence, genre ou numéro refusés
--   AnnounceService.GetStats(): { sent: number, dropped: number }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BagRules = require(Shared.Utilities.BagRules)
local Catalog = require(Shared.Config.Catalog)
local Chest = require(Shared.Types.Chest)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local AnnounceService = {}

local lastAnnounceAt = -math.huge
local stats = { sent = 0, dropped = 0 }

function AnnounceService.GetStats(): { sent: number, dropped: number }
	return table.clone(stats)
end

function AnnounceService.Announce(player: Player, kind: Chest.AnnounceKind, itemId: string?, serial: number?): boolean
	if player.Parent ~= Players or (itemId ~= nil and Catalog.ById[itemId] == nil) then
		stats.dropped += 1
		return false
	end
	local event: Chest.ServerAnnounce = {
		kind = kind,
		playerName = player.DisplayName,
		userId = player.UserId,
		itemId = itemId,
		serial = serial,
	}
	local now = os.clock()
	if not BagRules.CanAnnounce(event, lastAnnounceAt, now) then
		stats.dropped += 1
		return false
	end
	lastAnnounceAt = now
	stats.sent += 1
	Net.FireAllClients(Network.Names.ServerAnnounce, event)
	return true
end

function AnnounceService.Init() end

return AnnounceService
