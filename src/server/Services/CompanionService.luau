--!strict
-- CompanionService : publie le compagnon qui suit chaque joueur (attribut Player Companion), derrière Config/Features.Companions ou la dérogation Studio « CompanionsOn ». Propriétaire : lead-luau-developer.
--
-- Garanties (DEC-099 ; Features.Companions ÉTEINT par défaut) :
-- - Éteint (drapeau faux et aucune dérogation) : aucun attribut n'est posé ; un attribut déjà posé est retiré.
-- - Allumé : modèle = objet équipé dans la place « Companion » de la collection (lu seulement, jamais écrit ;
--   Utilities/CompanionRules.ModelForItem), ou le choix de MET_Debug « Companion » (Studio + store de test, session
--   seulement, jamais sauvegardé). Aucune Remote, aucun argent, aucune XP, aucune sauvegarde.
-- - Chien de Steve (DEC-147) : porté (attribut LegacyDog, DailyGiftService) = montré avant l'objet équipé ; relu à
--   chaque changement de l'attribut. Toujours derrière le même interrupteur Features.Companions.
-- - Relecture toutes les Config/Companions.CheckSeconds × 4 s (l'équipement n'a pas encore de Remote : quand l'ui-ux la
--   branchera, son service appellera CompanionService.Refresh) et à chaque dérogation posée ou retirée.
--
-- API publique (serveur) :
--   CompanionService.Refresh(player)
--   CompanionService.Register(commands, resolvePlayer, noPlayer) / CompanionService.Help -- MET_Debug

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local CompanionRules = require(Shared.Utilities.CompanionRules)
local Companions = require(Shared.Config.Companions)

local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes
local FEATURE: FeatureGate.Feature = "Companions"

local CompanionService = {}

local debugChoice: { [Player]: string } = {}

local function equippedItem(player: Player): unknown
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	local equip = if typeof(collection) == "table" then collection.equip else nil
	return if typeof(equip) == "table" then equip.Companion else nil
end

function CompanionService.Refresh(player: Player)
	local value: string? = nil
	if FeatureGate.IsOn(FEATURE, player) then
		-- Chien de Steve (DEC-147) : attribut LegacyDog, publié par DailyGiftService (seul écrivain, choix LegacyWear).
		value =
			CompanionRules.Published(equippedItem(player), debugChoice[player], player:GetAttribute(PATTR.LegacyDog))
	end
	if player:GetAttribute(PATTR.Companion) ~= value then
		player:SetAttribute(PATTR.Companion, value)
	end
end

-- ===== MET_Debug =====

CompanionService.Help = table.freeze({
	"CompanionsOn [true|false] [cible]  (Studio + store de test : drapeau Companions ignoré pour ce joueur)",
	"Companion <Ptarmigan|Ermine|Marmot|Owl|Fox|EmberChamois|AuroraWolf|SledDog|SteveDog|off> [cible]  (Studio : compagnon montré)",
})

function CompanionService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.CompanionsOn = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		CompanionService.Refresh(player)
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
			companion = player:GetAttribute(PATTR.Companion),
		}
	end
	commands.Companion = function(key: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		if key == "off" or key == nil then
			debugChoice[player] = nil
		elseif typeof(key) == "string" and Companions.Models[key] ~= nil then
			debugChoice[player] = key
		else
			return { ok = false, error = "clé inconnue", choices = Companions.DebugChoices }
		end
		CompanionService.Refresh(player)
		return {
			ok = true,
			on = FeatureGate.IsOn(FEATURE, player),
			companion = player:GetAttribute(PATTR.Companion),
			hint = if FeatureGate.IsOn(FEATURE, player) then nil else "drapeau éteint : lancer d'abord CompanionsOn",
		}
	end
end

-- ===== Cycle de vie =====

function CompanionService.Init() end

function CompanionService.Start()
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == FEATURE then
			CompanionService.Refresh(player)
		end
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		task.defer(CompanionService.Refresh, player)
	end)
	local dogWatch: { [Player]: RBXScriptConnection } = {}
	local function watchDog(player: Player)
		if dogWatch[player] == nil then
			dogWatch[player] = player:GetAttributeChangedSignal(PATTR.LegacyDog):Connect(function()
				CompanionService.Refresh(player)
			end)
		end
	end
	Players.PlayerAdded:Connect(watchDog)
	for _, player in Players:GetPlayers() do
		watchDog(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		debugChoice[player] = nil
		local connection = dogWatch[player]
		dogWatch[player] = nil
		if connection then
			connection:Disconnect()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Companions.CheckSeconds * 4)
			for _, player in Players:GetPlayers() do
				CompanionService.Refresh(player)
			end
		end
	end)
end

return CompanionService
