--!strict
-- StationService : état « station ouverte » de chaque joueur, calculé en un point unique (StationRules), plus l'ouverture forcée de test (Studio). Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5 ; docs/TechnicalArchitecture.md §3) :
-- - IsOpen(player) est la SEULE source de « station ouverte » côté serveur : ConstructionService (déblocage de
--   la location, du café et des décorations) et, aux jalons suivants, VisitorService la lisent.
-- - Calcul : StationRules.IsOpen(profile.Data.station) (piste reliée au téléski) OU ouverture forcée.
--   SlopeService et LiftService (jalon 4) appellent Refresh(player) après chaque pose, démolition et reconstruction.
-- - Ouverture forcée : Studio SEULEMENT (MET_Debug "ForceOpen"), jamais sauvegardée, refusée hors Studio. Elle
--   ne valide PAS l'objectif « OpenStation » (aucune prime pour une ouverture de test).
-- - Passage naturel à « ouverte » : ObjectiveService.Complete(player, "OpenStation") (une seule prime).
-- - Attribut Player StationOpen (boolean, répliqué) : grise ou débloque le catalogue du HUD.
-- - Aucune Remote. Rien de sauvegardé (état recalculé au chargement).
--
-- API publique (serveur seulement) :
--   StationService.OpenChanged : Signal<(Player, boolean)>
--   StationService.IsOpen(player): boolean
--   StationService.IsForced(player): boolean
--   StationService.SetForceOpen(player, on): boolean  -- Studio seulement ; false hors Studio ou profil absent
--   StationService.Refresh(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Signal = require(Shared.Utilities.Signal)
local StationRules = require(Shared.Utilities.StationRules)

local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local ATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()

local StationService = {}

StationService.OpenChanged = Signal.new() :: Signal.Signal<Player, boolean>

local openStates: { [Player]: boolean } = {}
local forced: { [Player]: boolean } = {}

function StationService.IsOpen(player: Player): boolean
	return openStates[player] == true
end

function StationService.IsForced(player: Player): boolean
	return forced[player] == true
end

-- Recalcule l'état d'un joueur (synchrone). Sans profil chargé : fermée.
function StationService.Refresh(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local natural = profile ~= nil and StationRules.IsOpen(profile.Data.station)
	local open = natural or (profile ~= nil and forced[player] == true)
	if natural then
		-- Idempotent : "AlreadyCompleted" ensuite (une seule prime par sauvegarde).
		ObjectiveService.Complete(player, "OpenStation")
	end
	local previous = openStates[player] == true
	openStates[player] = open
	player:SetAttribute(ATTR.StationOpen, open)
	if previous ~= open then
		StationService.OpenChanged:Fire(player, open)
	end
end

-- Studio seulement : force l'ouverture (test de la construction avant que piste et téléski existent).
function StationService.SetForceOpen(player: Player, on: boolean): boolean
	if not IS_STUDIO then
		warn(`[Station] Ouverture forcée refusée hors Studio (joueur {player.UserId})`)
		return false
	end
	if PlayerDataService.GetProfile(player) == nil then
		return false
	end
	forced[player] = if on then true else nil
	StationService.Refresh(player)
	print(`[Station] Studio : ouverture forcée {if on then "activée" else "désactivée"} pour {player.UserId}`)
	return true
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	StationService.Refresh(player)
end

function StationService.Init() end

function StationService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		openStates[player] = nil
		forced[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return StationService
