--!strict
-- ExperimentService : lecture des tests A/B (outil Roblox « Configs » et « Experiments », ConfigService, août 2026) pour un joueur, avec bornes de sécurité ; ÉTEINT par défaut (A8, DEC-148 point 3). Propriétaire : lead-luau-developer.
--
-- Garanties (docs Roblox « Experience configs », classes ConfigService et ConfigSnapshot, lues le 2026-12-11) :
-- - Features.Experiments = false (aujourd'hui) : AUCUN appel à ConfigService ; Get renvoie toujours la valeur de repli
--   de l'appelant (la valeur actuelle de la Config du jeu). Rien n'est encore branché : brancher une clé = décision du
--   créateur (argent : simulateurs d'abord).
-- - Allumé : un instantané par joueur (ConfigService:GetConfigForPlayerAsync, expériences comprises), demandé en tâche
--   de fond au chargement du profil (jamais dans un gestionnaire de Remote), sous pcall ; Refresh au plus toutes les
--   Experiments.RefreshSeconds. Tant qu'il n'est pas là, ou si la valeur est absente, d'un autre type ou hors bornes
--   (Utilities/ExperimentRules.Pick) : valeur de repli. ConfigService n'existe que sur le serveur.
-- - Analyse : 1re valeur distante lue par clé et par session -> TelemetryService.Gift("ExperimentSeen", 1, "clé=valeur").
--
-- API publique (serveur) :
--   ExperimentService.Get(player, name, fallback): any  -- name : clé de Config/Experiments.Specs
--   ExperimentService.Register(commands, resolvePlayer, noPlayer) / Help  -- MET_Debug « Experiments »

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ExperimentRules = require(Shared.Utilities.ExperimentRules)
local Experiments = require(Shared.Config.Experiments)
local Features = require(Shared.Config.Features)

local PlayerDataService = require(script.Parent.PlayerDataService)
local TelemetryService = require(script.Parent.TelemetryService)

type Reply = { [string]: any }
-- any : ConfigSnapshot (classe de 2026) lue sous pcall, sans dépendre des définitions de types de l'outil.
type Entry = { snapshot: any, refreshedAt: number, seen: { [string]: boolean }, error: string? }

local ExperimentService = {}

local entries: { [Player]: Entry } = {}

local function load(player: Player, entry: Entry)
	-- Service obtenu ici (et non en tête) : un moteur sans ConfigService ne casse pas le chargement du module.
	local ok, result = pcall(function()
		return (game:GetService("ConfigService") :: any):GetConfigForPlayerAsync(player)
	end)
	if entries[player] ~= entry then
		return
	end
	if ok then
		entry.snapshot = result
		entry.refreshedAt = os.clock()
	else
		entry.error = tostring(result)
	end
end

local function refreshIfOld(entry: Entry)
	local snapshot = entry.snapshot
	if snapshot == nil or os.clock() - entry.refreshedAt < Experiments.RefreshSeconds then
		return
	end
	entry.refreshedAt = os.clock()
	task.spawn(function()
		pcall(function()
			snapshot:Refresh()
		end)
	end)
end

function ExperimentService.Get(player: Player, name: string, fallback: any): any
	local spec = Experiments.Specs[name]
	if not Features.Experiments or spec == nil then
		return fallback
	end
	local entry = entries[player]
	local snapshot = if entry then entry.snapshot else nil
	if entry == nil or snapshot == nil then
		return fallback
	end
	refreshIfOld(entry)
	local okRead, raw = pcall(function()
		return snapshot:GetValue(spec.key)
	end)
	local value, remote = ExperimentRules.Pick(spec, if okRead then raw else nil, fallback)
	if remote and not entry.seen[name] then
		entry.seen[name] = true
		TelemetryService.Gift(player, "ExperimentSeen", 1, `{name}={ExperimentRules.Label(value)}`)
	end
	return value
end

ExperimentService.Help = table.freeze({
	'D:Invoke("Experiments", cible?) -> tests A/B : drapeau, instantané du joueur, valeur retenue de chaque clé',
})

function ExperimentService.Register(
	commands: { [string]: (...unknown) -> Reply },
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.Experiments = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local entry = entries[player]
		local values: { [string]: any } = {}
		for name in Experiments.Specs do
			values[name] = ExperimentService.Get(player, name, "(repli)")
		end
		return {
			ok = true,
			on = Features.Experiments,
			snapshot = entry ~= nil and entry.snapshot ~= nil,
			error = if entry then entry.error else nil,
			values = values,
		}
	end
end

function ExperimentService.Init() end

function ExperimentService.Start()
	if not Features.Experiments then
		return -- éteint : aucun appel à ConfigService
	end
	local function track(player: Player)
		if entries[player] ~= nil then
			return
		end
		local entry: Entry = { snapshot = nil, refreshedAt = 0, seen = {}, error = nil }
		entries[player] = entry
		task.spawn(load, player, entry)
	end
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		track(player)
	end)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			track(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		entries[player] = nil
	end)
end

return ExperimentService
