--!strict
-- ObjectiveService : objectifs guidés (ensemble des objectifs réussis, prime versée une seule fois, ordre libre). Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5, critères 7 et 16 ; docs/TechnicalArchitecture.md §3) :
-- - Complete(player, id) est appelé UNIQUEMENT par le serveur (services de jeu, outil MET_Debug en Studio).
--   AUCUNE Remote : un client ne peut ni réclamer un objectif ni déclencher une prime.
-- - Seul service qui modifie profile.Data.objectivesCompleted. Vérification, prime (EconomyService.Credit,
--   raison "Objective") et ajout à l'ensemble dans le même pas SYNCHRONE : impossible de payer deux fois.
-- - Un objectif réussi le reste pour toujours (démolir puis reconstruire ne repaie pas) ; tout objectif peut
--   être validé même s'il n'est pas celui affiché.
-- - Le déclenchement réel (conditions de la Config : piste posée, station ouverte, réputation…) arrive avec
--   la construction et les visiteurs ; ces services appelleront Complete.
--
-- API publique (serveur seulement) :
--   ObjectiveService.ObjectiveCompleted : Signal<(Player, ObjectiveId, number rewardCents)>
--   ObjectiveService.Complete(player, objectiveId): (boolean, ObjectiveRefusal?)
--   ObjectiveService.IsCompleted(player, objectiveId): boolean
--   ObjectiveService.GetCompleted(player): { [string]: number }?   -- copie id -> os.time(), nil si non chargé
--   ObjectiveService.GetCurrent(player): ObjectiveId?               -- objectif affiché, nil si tous réussis
-- Attributs Player : CurrentObjective (string, "" si tous réussis), ObjectivesCompleted (number).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EconomyTypes = require(Shared.Types.Economy)
local Format = require(Shared.Utilities.Format)
local Signal = require(Shared.Utilities.Signal)

local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

type ObjectiveId = EconomyTypes.ObjectiveId
type ObjectiveRefusal = EconomyTypes.ObjectiveRefusal

local ATTR = ClientContract.PlayerAttributes

local ObjectiveService = {}

ObjectiveService.ObjectiveCompleted = Signal.new() :: Signal.Signal<Player, ObjectiveId, number>

local function publish(player: Player, completed: { [string]: number })
	local current = EconomyRules.CurrentObjective(completed)
	player:SetAttribute(ATTR.CurrentObjective, if current then current.id else "")
	player:SetAttribute(ATTR.ObjectivesCompleted, EconomyRules.CompletedCount(completed))
end

-- Valide un objectif et verse sa prime (une seule fois par sauvegarde). Synchrone.
-- Refus : "NotLoaded" (profil absent), "Unknown" (id hors Config), "AlreadyCompleted", "PaymentFailed"
-- (crédit refusé, ex. plafond : l'objectif n'est PAS marqué réussi, il pourra l'être plus tard).
function ObjectiveService.Complete(player: Player, objectiveId: unknown): (boolean, ObjectiveRefusal?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local completed = profile.Data.objectivesCompleted
	local possible, refusal, objective = EconomyRules.CanCompleteObjective(completed, objectiveId)
	if not possible or objective == nil then
		return false, refusal
	end
	if not EconomyService.Credit(player, objective.reward, "Objective") then
		return false, "PaymentFailed"
	end
	completed[objective.id] = os.time()
	publish(player, completed)
	PlayerDataService.MarkDirty(player)
	print(`[Objective] {player.UserId} a réussi {objective.id} : +{Format.Money(objective.reward)}`)
	ObjectiveService.ObjectiveCompleted:Fire(player, objective.id, objective.reward)
	return true, nil
end

function ObjectiveService.IsCompleted(player: Player, objectiveId: ObjectiveId): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and profile.Data.objectivesCompleted[objectiveId] ~= nil
end

function ObjectiveService.GetCompleted(player: Player): { [string]: number }?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then table.clone(profile.Data.objectivesCompleted) else nil
end

function ObjectiveService.GetCurrent(player: Player): ObjectiveId?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local current = EconomyRules.CurrentObjective(profile.Data.objectivesCompleted)
	return if current then current.id else nil
end

-- ===== Cycle de vie =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.objectivesCompleted)
end

function ObjectiveService.Init() end

function ObjectiveService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return ObjectiveService
