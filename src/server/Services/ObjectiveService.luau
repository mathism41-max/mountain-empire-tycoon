--!strict
-- ObjectiveService : objectifs guidés (ensemble des objectifs réussis, prime versée une seule fois, ordre libre). Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5, critères 7 et 16 ; docs/TechnicalArchitecture.md §3) :
-- - Complete(player, id) est appelé UNIQUEMENT par le serveur (services de jeu, outil MET_Debug en Studio).
--   AUCUNE Remote : un client ne peut ni réclamer un objectif ni déclencher une prime.
-- - Seul service qui modifie profile.Data.objectivesCompleted. Vérification, marquage puis prime, dans le même
--   pas SYNCHRONE (EconomyRules.CompleteObjective). E2-01 : l'objectif est marqué réussi AVANT le crédit et
--   démarqué si le crédit échoue : un écouteur réentrant (signal émis pendant le crédit) reçoit
--   "AlreadyCompleted", la prime ne peut pas être versée deux fois.
-- - E2-04 : la prime passe par la fonction remise une seule fois par EconomyService.IssueObjectivePayer (Init) ;
--   EconomyService.Credit public refuse la raison "Objective".
-- - Un objectif réussi le reste pour toujours (démolir puis reconstruire ne repaie pas) ; tout objectif peut
--   être validé même s'il n'est pas celui affiché.
-- - Le déclenchement réel (conditions de la Config : piste posée, station ouverte, réputation…) arrive avec
--   la construction et les visiteurs ; ces services appelleront Complete.
--
-- API publique (serveur seulement) :
--   ObjectiveService.ObjectiveCompleted : Signal<(Player, ObjectiveId, number rewardCents)>
--   ObjectiveService.Complete(player, objectiveId): (boolean, ObjectiveRefusal?)
--     Nouveau début (DEC-143) : primes de Utilities/NewStartEconomy (café 1 500 €, HireFirst 2 500 € par NewStartService).
--   ObjectiveService.IsCompleted(player, objectiveId): boolean
--   ObjectiveService.GetCompleted(player): { [string]: number }?   -- copie id -> os.time(), nil si non chargé
--   ObjectiveService.GetCurrent(player): ObjectiveId?               -- objectif affiché (hors attente ObjectiveGate), nil si aucun
--   ObjectiveService.ResetProfileForDebug(player): boolean          -- MET_Debug "ResetProfile" (Studio, store _DEV)
-- Attributs Player : CurrentObjective (string, "" si tous réussis), ObjectivesCompleted (number), ObjectivesDone
-- (string « a,b » : objectifs réussis dans l'ordre de la Config, PHASE3_UI_HISTOIRE §7 point 7).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EconomyTypes = require(Shared.Types.Economy)
local Format = require(Shared.Utilities.Format)
local NewStartEconomy = require(Shared.Utilities.NewStartEconomy)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local ObjectiveGate = require(Shared.Utilities.ObjectiveGate)
local Signal = require(Shared.Utilities.Signal)

local HandsOnRules = require(Shared.Utilities.HandsOnRules)

local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

type ObjectiveId = EconomyTypes.ObjectiveId
type ObjectiveRefusal = EconomyTypes.ObjectiveRefusal

local ATTR = ClientContract.PlayerAttributes

local ObjectiveService = {}

-- Versement d'une prime (raison "Objective"), obtenu dans Init (E2-04).
local payObjective: ((Player, number) -> boolean)? = nil

ObjectiveService.ObjectiveCompleted = Signal.new() :: Signal.Signal<Player, ObjectiveId, number>

-- Objectifs en attente (achat encore caché, ObjectiveGate) : jamais affichés tant que leur palier est fermé.
local function deferredOf(player: Player): { [string]: boolean }
	local profile = PlayerDataService.GetProfile(player)
	return ObjectiveGate.Deferred(if profile then profile.Data else nil)
end

local function publish(player: Player, completed: { [string]: number })
	local current = EconomyRules.CurrentObjective(completed, deferredOf(player))
	player:SetAttribute(ATTR.CurrentObjective, if current then current.id else "")
	player:SetAttribute(ATTR.ObjectivesCompleted, EconomyRules.CompletedCount(completed))
	player:SetAttribute(ATTR.ObjectivesDone, EconomyRules.CompletedList(completed))
end

-- Valide un objectif et verse sa prime (une seule fois par sauvegarde). Synchrone.
-- Refus : "NotLoaded" (profil absent), "Unknown" (id hors Config), "AlreadyCompleted", "PaymentFailed"
-- (crédit refusé, ex. plafond : l'objectif n'est PAS marqué réussi, il pourra l'être plus tard).
function ObjectiveService.Complete(player: Player, objectiveId: unknown): (boolean, ObjectiveRefusal?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local pay = payObjective
	if pay == nil then
		return false, "PaymentFailed"
	end
	local completed = profile.Data.objectivesCompleted
	-- Nouveau début (DEC-143, drapeau NewStart) : prime du café 1 500 € et objectif HireFirst (+2 500 €), lus dans
	-- Config/EconomyNewStart par Utilities/NewStartEconomy ; éteint : Config/Economy seule.
	local on = NewStartLayout.IsOn()
	local override = if on
		then function(id: unknown): EconomyTypes.ObjectiveSpec?
			return NewStartEconomy.Objective(id, true)
		end
		else nil
	-- Nouvelle boucle du début, lot 3 (Features.HandsOnStart éteint par défaut ; test Studio du 17/12) : allumée pour
	-- ce joueur, un objectif de Config/HandsOnStart.UnpaidObjectives (TraceSlope) est marqué réussi SANS prime (prime
	-- 0 : `pay` n'est pas appelé). Marqué pour toujours : il ne paiera ni plus tard, ni à l'extinction, ni au
	-- rechargement. Éteint : rien ne change.
	if FeatureGate.IsOn("HandsOnStart", player) and HandsOnRules.UnpaidObjective(objectiveId) then
		local base = override
		override = function(id: unknown): EconomyTypes.ObjectiveSpec?
			local spec = (if base then base(id) else nil) or EconomyRules.GetObjective(id)
			if spec == nil then
				return nil
			end
			local unpaid = table.clone(spec)
			unpaid.reward = 0
			return unpaid
		end
	end
	local ok, refusal, objective = EconomyRules.CompleteObjective(completed, objectiveId, os.time(), function(spec)
		return pay(player, spec.reward)
	end, override)
	if not ok or objective == nil then
		return false, refusal
	end
	-- Lot 4 : café payé au tarif du nouveau départ -> repère sauvegardé (NewStartEconomy.CafeMarkerId), lu par
	-- NewStartService pour réserver HireFirst aux nouveaux départs (jamais payé, jamais affiché).
	local marker = NewStartEconomy.MarkerAfter(objective.id, on)
	if marker and completed[marker] == nil then
		completed[marker] = os.time()
	end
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
	local current =
		EconomyRules.CurrentObjective(profile.Data.objectivesCompleted, ObjectiveGate.Deferred(profile.Data))
	return if current then current.id else nil
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : vide
-- l'ensemble des objectifs réussis (profil neuf : toutes les primes redeviennent gagnables une fois). Synchrone.
function ObjectiveService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not PlayerDataService.CanResetProfile() then
		return false
	end
	local completed = profile.Data.objectivesCompleted
	table.clear(completed)
	publish(player, completed)
	PlayerDataService.MarkDirty(player)
	return true
end

-- ===== Cycle de vie =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.objectivesCompleted)
end

function ObjectiveService.Init()
	payObjective = EconomyService.IssueObjectivePayer()
end

function ObjectiveService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	-- Palier ouvert : un objectif en attente (ObjectiveGate) peut redevenir l'objectif affiché.
	EconomyService.MultTierChanged:Connect(function(player: Player)
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.objectivesCompleted)
		end
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return ObjectiveService
