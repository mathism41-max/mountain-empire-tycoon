--!strict
-- HeritageCinematic (serveur) : ordre de lancement de la cinématique « L'héritage d'Émile » (DEC-109) après la grande réparation du téléski (DEC-108) ; « déjà vu » écrit et sauvegardé AVANT l'ordre (risques 8 et 9). Propriétaire : lead-luau-developer.
--
-- Contrat (à appeler par la quête de la grande réparation, PAS encore codée) :
--   1. le service de la quête RÉPARE le téléski (état du monde, argent, sauvegarde de ses propres données) ;
--   2. puis appelle HeritageCinematic.Play(player) : ici, « déjà vu » est écrit (CinematicService.MarkSeen), la
--      sauvegarde est demandée et ATTENDUE (PlayerDataService.SaveAsync), et seulement ensuite l'ordre part au client
--      (ProgressEvent { kind = "HeritageCinematic" }). Passer, fermer le jeu ou perdre la connexion pendant la
--      cinématique ne change rien : tout est déjà réparé et sauvegardé, et elle n'est jamais relancée au retour (on la
--      revoit depuis le journal, côté client : CinematicController.ReplayHeritage).
--   Prepare(player) : à l'étape 2 de la quête (préchargement de la musique, des gestes et du décor chez le client).
-- Aucune Remote nouvelle : ProgressEvent existant (Types/Refonte : HeritagePrepare, HeritageCinematic, HeritageProbe).
-- La cinématique ne décide de rien : le client ne renvoie qu'un accusé de mesure (CinematicSeen, TelemetryService).
--
-- API publique (serveur) :
--   HeritageCinematic.Play(player, force?): boolean   -- yield (sauvegarde) ; faux si profil absent ou déjà vue (sauf force)
--   HeritageCinematic.Prepare(player)
--   HeritageCinematic.DebugPlay(player, options): boolean  -- Studio seulement (MET_Debug « HeritageCinematic »)
--   HeritageCinematic.DebugProbe(player): boolean          -- Studio seulement (MET_Debug « HeritageProbe »)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local CinematicService = require(script.Parent.CinematicService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local HeritageCinematic = {}

function HeritageCinematic.Init() end
function HeritageCinematic.Start() end

local function fire(player: Player, event: { [string]: any })
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

function HeritageCinematic.Prepare(player: Player)
	if PlayerDataService.GetProfile(player) ~= nil then
		fire(player, { kind = "HeritagePrepare" })
	end
end

function HeritageCinematic.Play(player: Player, force: boolean?): boolean
	if PlayerDataService.GetProfile(player) == nil then
		return false
	end
	if CinematicService.HasSeen(player, HeritageConfig.SeenId) and force ~= true then
		return false
	end
	CinematicService.MarkSeen(player, HeritageConfig.SeenId)
	local saved = PlayerDataService.SaveAsync(player)
	if not saved then
		-- La sauvegarde automatique reprendra « déjà vu » (MarkDirty) ; la cinématique se joue quand même.
		warn(`[HeritageCinematic] sauvegarde avant lancement non confirmée pour {player.UserId}`)
	end
	if player.Parent == nil then
		return false
	end
	fire(player, { kind = "HeritageCinematic" })
	return true
end

-- Studio seulement : lance la cinématique sans la quête et sans rien écrire (options : skipAt 1..6, slowAudio,
-- aspect "4:3" | "16:9" | "19.5:9", short, anims). Le client ne lit ces options qu'en Studio.
function HeritageCinematic.DebugPlay(player: Player, options: { [string]: any }?): boolean
	if not RunService:IsStudio() then
		return false
	end
	local raw = options or {}
	fire(player, {
		kind = "HeritageCinematic",
		heritage = {
			skipAt = if typeof(raw.skipAt) == "number" then raw.skipAt else nil,
			slowAudio = raw.slowAudio == true,
			aspect = if typeof(raw.aspect) == "string" then raw.aspect else nil,
			short = raw.short == true,
			anims = raw.anims == true,
			debug = true,
		},
	})
	return true
end

function HeritageCinematic.DebugProbe(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	fire(player, { kind = "HeritageProbe" })
	return true
end

return HeritageCinematic
