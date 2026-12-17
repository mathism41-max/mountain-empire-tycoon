--!strict
-- NextActionService : « une amélioration à faire » de la carte « Bon retour » (DEC-111 point 18 corrigé) : au chargement d'un joueur qui REVIENT, choisit la prochaine action conseillée (réparation, plaque, embauche, pastille, mission) et la publie dans l'attribut Player NextAction. Lecture seule : rien n'est acheté ni débité ici. Propriétaire : lead-luau-developer.
--
-- Règle pure : Utilities/NextActionRules (tests/unit/NextAction.spec). Affichage : UI/OfflineCard (ligne sous les gains,
-- texte par UI/NextActionLine). Aucun pas au sol, aucun guidage (le joueur décide).
-- - Après le règlement de l'absence (OfflineService : gains déjà versés, l'argent en poche les comprend), une seule fois
--   par session, seulement si l'absence réelle >= NextActionRules.MinAbsenceSeconds (5 min).
-- - Candidates : réparation en attente (HeritageLiftRules.RepairPending) ; pendant le Réveil, les plaques visibles et
--   ouvertes (PadRules.Visible + Condition "") ; après le carnet, les embauches ouvertes (CrewService.HireOptions) et
--   les pastilles achetables (UpgradeService.StepOptions) ; la mission principale ouverte (StoryService.GetStates).
-- - Attribut ClientContract.PlayerAttributes.NextAction = NextActionRules.Encode(...) (« genre|identifiant|prix »),
--   absent si rien à conseiller ou si ce n'est pas un retour.
--
-- API :
--   NextActionService.Compute(player): NextActionRules.Candidate?   -- choix actuel (aussi pour MET_Debug)
--   NextActionService.Publish(player, force?): string?               -- pose l'attribut ; force = même sans absence

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local NextActionRules = require(Shared.Utilities.NextActionRules)
local PadRules = require(Shared.Utilities.PadRules)
local Story = require(Shared.Config.Story)

local CrewService = require(script.Parent.CrewService)
local FeatureGate = require(script.Parent.FeatureGate)
local OfflineService = require(script.Parent.OfflineService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StoryService = require(script.Parent.StoryService)
local UpgradeService = require(script.Parent.UpgradeService)

type Candidate = NextActionRules.Candidate

local PATTR = ClientContract.PlayerAttributes
local SETTLE_TRIES = 60 -- × 0,2 s : le règlement de l'absence attend au plus 10 s la possession du pass ×2 (QA M3)
local SETTLE_STEP = 0.2

local NextActionService = {}

local done: { [Player]: boolean } = {}

function NextActionService.Compute(player: Player): Candidate?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	local onboarding = data.onboarding
	local candidates: { Candidate } = {}
	if HeritageLiftRules.RepairPending(data.cinematicsSeen, if onboarding then onboarding.pads else nil) then
		table.insert(candidates, { kind = "Repair", id = "", cost = 0 })
	end
	local awakening = onboarding ~= nil and PadRules.IsActive(onboarding)
	-- Nouvelle boucle du début, lot 1 (Features.HandsOnStart, éteint par défaut) : allumée pour ce joueur, aucune plaque
	-- du Réveil n'est proposée comme prochaine action (PadService ne les pose plus).
	local padsHidden = awakening and FeatureGate.IsOn("HandsOnStart", player)
	if padsHidden then
		-- rien : ni plaque (cachée), ni embauche ou pastille d'après le carnet
	elseif awakening then
		-- Nouveau début, lot 4 : parcours du nouveau début ; le téléski accordé (OpenTBar) n'est jamais une action.
		local on = NewStartLayout.IsOn()
		local visible = PadRules.Visible(onboarding, NewStartProgression.Config(on))
		for _, lane in { "Work", "Small" } do
			local spec = (visible :: any)[lane]
			if
				spec
				and NewStartProgression.Placeable(spec.id, onboarding.pads, on)
				and PadRules.Condition(spec, onboarding, data.stars or 0) == ""
			then
				table.insert(candidates, { kind = "Pad", id = spec.id, cost = spec.price })
			end
		end
	else
		for _, option in CrewService.HireOptions(player) do
			table.insert(candidates, { kind = "Hire", id = option.post, cost = option.price })
		end
		for _, option in UpgradeService.StepOptions(player) do
			table.insert(candidates, { kind = "Step", id = `{option.kind}.{option.line}`, cost = option.price })
		end
	end
	local states = StoryService.GetStates(player)
	if states then
		for id, state in states do
			local spec = (Story.Missions :: any)[id]
			if state == "Open" and spec and not spec.secret and spec.optional ~= true then
				table.insert(candidates, { kind = "Mission", id = id, cost = 0 })
			end
		end
	end
	return NextActionRules.Pick(candidates, data.cents)
end

function NextActionService.Publish(player: Player, force: boolean?): string?
	local candidate: Candidate? = nil
	if force then
		candidate = NextActionService.Compute(player)
	else
		local settlement = OfflineService.GetLastSettlement(player)
		if settlement and NextActionRules.IsReturn(settlement.absenceSeconds) then
			candidate = NextActionService.Compute(player)
		end
	end
	local text = if candidate then NextActionRules.Encode(candidate) else nil
	if player.Parent then
		player:SetAttribute(PATTR.NextAction, text)
	end
	return text
end

local function onProfileLoaded(player: Player)
	if done[player] then
		return
	end
	done[player] = true
	task.spawn(function()
		for _ = 1, SETTLE_TRIES do
			if player.Parent == nil or OfflineService.GetLastSettlement(player) ~= nil then
				break
			end
			task.wait(SETTLE_STEP)
		end
		if player.Parent == nil then
			return
		end
		local ok, err = pcall(NextActionService.Publish, player)
		if not ok then
			warn(`[NextAction] {player.UserId} : {err}`)
		end
	end)
end

function NextActionService.Init() end

function NextActionService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			onProfileLoaded(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		done[player] = nil
	end)
end

return NextActionService
