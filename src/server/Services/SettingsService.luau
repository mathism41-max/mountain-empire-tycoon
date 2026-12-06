--!strict
-- SettingsService : réglages du joueur (écran Paramètres) : publication au chargement, Remote SettingsSave validée. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/ui/SETTINGS_SPEC.md §1 et §6 ; docs/TechnicalArchitecture.md §8 septies) :
-- - Seul service qui écrit profile.Data.settings (remplacement par une copie validée, synchrone, puis MarkDirty).
-- - SettingsSave : seau de 1 jeton rechargé de 0,2 / s (une fois toutes les 5 s par joueur, Net + RateLimiter),
--   puis SettingsRules.Validate (table complète, aucun champ inconnu, types, bornes, énumérations). Rejet
--   silencieux compté par Net ("rate" | "invalid").
-- - AUCUN effet sur la simulation, l'économie, la construction ou les objectifs : aucun autre service ne lit ce
--   champ côté serveur. Le client applique ses réglages lui-même (SettingsController).
-- - Lecture : attribut Player "Settings" (forme compacte), posé au chargement avant DataState = "Loaded" et
--   après chaque enregistrement accepté. Aucune Remote ToClient.
--
-- API publique (serveur) :
--   SettingsService.Get(player): Settings?   -- copie validée, nil si profil non chargé (diagnostic, MET_Debug)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local SettingsRules = require(Shared.Utilities.SettingsRules)

local PlayerDataService = require(script.Parent.PlayerDataService)

type Settings = SettingsRules.Settings

local ATTR = ClientContract.PlayerAttributes

local SettingsService = {}

local function publish(player: Player, settings: Settings)
	player:SetAttribute(ATTR.Settings, SettingsRules.ToAttribute(settings))
end

-- Validation Net (sous pcall) : un seul argument, la table complète des réglages.
local function validateSave(raw: unknown, ...: unknown): boolean
	if select("#", ...) > 0 then
		return false
	end
	local ok = SettingsRules.Validate(raw)
	return ok
end

local function onSettingsSave(player: Player, raw: unknown)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local ok, result = SettingsRules.Validate(raw)
	if not ok then
		return
	end
	local settings = result :: Settings
	if SettingsRules.Equal(settings, profile.Data.settings) then
		return
	end
	profile.Data.settings = settings
	publish(player, settings)
	PlayerDataService.MarkDirty(player)
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.settings)
end

function SettingsService.Get(player: Player): Settings?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local ok, copy = SettingsRules.Validate(profile.Data.settings)
	return if ok then copy :: Settings else nil
end

function SettingsService.Init() end

function SettingsService.Start()
	Net.OnServerEvent(Network.Names.SettingsSave, validateSave, onSettingsSave)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return SettingsService
