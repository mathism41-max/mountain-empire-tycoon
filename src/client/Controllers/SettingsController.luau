--!strict
-- SettingsController : réglages du joueur côté client (lecture au chargement, modification, envoi groupé, retours d'action). Propriétaire : lead-luau-developer.
--
-- Rôle (docs/ui/SETTINGS_SPEC.md §6 ; docs/TechnicalArchitecture.md §8 septies) :
-- - Lit l'attribut Player "Settings" (forme compacte, SettingsService) UNE fois, au chargement. Les mises à jour
--   suivantes de l'attribut sont l'écho des envois de ce client : ignorées.
-- - Set(patch) : fusion + validation locale (SettingsRules.Merge), application immédiate, signal Changed, puis
--   envoi de la table COMPLÈTE par la Remote SettingsSave, regroupé : au plus un envoi toutes les SEND_INTERVAL s
--   (serveur : une fois toutes les 5 s ; marge de 1 s pour la gigue réseau). Le dernier état part toujours.
-- - Applique déjà les réglages de sensation de jeu à UI/Feedback (Feedback.SetSettings) : vibrations, intensité,
--   sons d'action, volumes Effets et Interface, effets visuels d'action (Réduits au moins en Mode performance),
--   réduire les secousses et les flashs. Le reste (graphismes, interface, caméra, musique) est appliqué par
--   l'écran Paramètres et les modules concernés (ui-ux), via Get() et Changed.
-- - Aucun réglage n'a d'effet de jeu : le serveur les enregistre seulement.
--
-- API publique (client) :
--   SettingsController.Changed : Signal<(Settings)>   -- copie ; émis au chargement puis à chaque Set accepté
--   SettingsController.Get(): Settings                -- copie (défauts tant que IsLoaded() est faux)
--   SettingsController.IsLoaded(): boolean
--   SettingsController.Set(patch): (boolean, string?) -- patch partiel, ex. { controls = { vibration = false } } ;
--                                                     -- refus : "NotLoaded" ou raison de SettingsRules.Validate

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local SettingsRules = require(Utilities:WaitForChild("SettingsRules"))
local Signal = require(Utilities:WaitForChild("Signal"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))

type Settings = SettingsRules.Settings

local ATTR = ClientContract.PlayerAttributes
local ENUMS = SettingsRules.Enums
-- Serveur : 1 jeton rechargé de 0,2 / s (5 s). Client : 6 s, pour qu'une gigue réseau ne fasse pas rejeter un envoi.
local SEND_INTERVAL = 6

local SettingsController = {}

SettingsController.Changed = Signal.new() :: Signal.Signal<Settings>

local player = Players.LocalPlayer
local current: Settings = SettingsRules.Defaults()
local loaded = false
local sendScheduled = false
local lastSentAt = -math.huge

-- Valeurs de Feedback.VisualLevel (type de l'ui-ux, non résolu par le vérificateur à travers WaitForChild).
type VisualLevel = "Full" | "Reduced" | "Off"

local VISUAL_LEVELS: { [number]: VisualLevel } = {
	[ENUMS.VisualEffects.Full] = "Full",
	[ENUMS.VisualEffects.Reduced] = "Reduced",
	[ENUMS.VisualEffects.Off] = "Off",
}

local function copy(settings: Settings): Settings
	local ok, result = SettingsRules.Validate(settings)
	return if ok then result :: Settings else SettingsRules.Defaults()
end

-- Réglages de sensation de jeu -> UI/Feedback (API SetSettings de l'ui-ux).
local function applyFeedback(settings: Settings)
	local visual = settings.comfort.visualEffects
	if settings.perf and visual == ENUMS.VisualEffects.Full then
		visual = ENUMS.VisualEffects.Reduced -- Mode performance : effets d'action Réduits (SETTINGS_SPEC §2)
	end
	local ok, err = pcall(Feedback.SetSettings, {
		vibration = settings.controls.vibration,
		vibrationIntensity = settings.controls.vibrationIntensity / 100,
		sounds = settings.audio.actionSounds,
		effectsVolume = settings.audio.effects / 100,
		interfaceVolume = settings.audio.interface / 100,
		visualEffects = VISUAL_LEVELS[visual] or "Full",
		reduceFlashes = settings.comfort.reduceFlashes,
		reduceShake = settings.comfort.reduceShake,
	})
	if not ok then
		warn(`[Settings] Feedback.SetSettings : {err}`)
	end
end

local function send()
	sendScheduled = false
	lastSentAt = os.clock()
	Net.FireServer(Network.Names.SettingsSave, copy(current))
end

-- Envoi groupé : les Set d'une même image partent ensemble ; jamais deux envois à moins de SEND_INTERVAL s.
local function scheduleSend()
	if sendScheduled then
		return
	end
	sendScheduled = true
	local delaySeconds = math.max(0, lastSentAt + SEND_INTERVAL - os.clock())
	if delaySeconds <= 0 then
		task.defer(send)
	else
		task.delay(delaySeconds, send)
	end
end

local function adopt(settings: Settings)
	current = settings
	loaded = true
	applyFeedback(current)
	SettingsController.Changed:Fire(copy(current))
end

-- Première lecture de l'attribut Settings.
local function tryLoad()
	if loaded then
		return
	end
	local raw = player:GetAttribute(ATTR.Settings)
	if typeof(raw) == "string" then
		local settings, corrections = SettingsRules.FromAttribute(raw)
		if corrections > 0 then
			warn(`[Settings] Attribut Settings : {corrections} valeur(s) invalide(s) remplacée(s)`)
		end
		adopt(settings)
	end
end

-- Repli : profil chargé mais attribut toujours absent après FALLBACK_SECONDS (ne devrait pas arriver : le serveur
-- le pose avant DataState = "Loaded") -> valeurs par défaut, pour que l'écran Paramètres reste utilisable.
local FALLBACK_SECONDS = 5

local function onDataState()
	if loaded or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return
	end
	task.delay(FALLBACK_SECONDS, function()
		tryLoad()
		if not loaded then
			warn("[Settings] Profil chargé sans attribut Settings : valeurs par défaut")
			adopt(SettingsRules.Defaults())
		end
	end)
end

function SettingsController.Get(): Settings
	return copy(current)
end

function SettingsController.IsLoaded(): boolean
	return loaded
end

function SettingsController.Set(patch: unknown): (boolean, string?)
	if not loaded then
		return false, "NotLoaded"
	end
	local ok, result = SettingsRules.Merge(current, patch)
	if not ok then
		return false, result :: string
	end
	local merged = result :: Settings
	if SettingsRules.Equal(merged, current) then
		return true, nil
	end
	current = merged
	applyFeedback(current)
	SettingsController.Changed:Fire(copy(current))
	scheduleSend()
	return true, nil
end

function SettingsController.Init() end

function SettingsController.Start()
	player:GetAttributeChangedSignal(ATTR.Settings):Connect(tryLoad)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(onDataState)
	tryLoad()
	onDataState()
end

return SettingsController
