--!strict
-- EveningService : soirs orangés et violets (DEC-105, docs/design/SOIREES.md) : état du soir du serveur, attributs de Workspace, bonus par joueur (chance, dépense, pourboire), compteur « soirs violets vus », appel du visiteur légendaire. ÉTEINT tant que Config/Features.Evenings = false. Propriétaire : lead-luau-developer.
--
-- - Autorité : horloge du serveur (os.time() + décalage de DayCycleService, le même que le ciel visible) et tirage pur
--   Utilities/EveningRules (même ciel sur tous les serveurs). Aucune Remote : le client lit les attributs de Workspace
--   (ClientContract.WorldAttributes Evening*) pour l'éclairage (Controllers/EveningSkyController) et le HUD (ui-ux).
-- - Drapeau : le CIEL suit le drapeau ou une dérogation Studio d'au moins un joueur (FeatureGate.AnyOverride) ; les
--   BONUS sont lus par joueur (FeatureGate.IsOn("Evenings", joueur)) : un joueur sans dérogation n'a rien.
-- - Argent : ce service ne crédite RIEN. Il fournit des facteurs lus par Services/CustomerSpend (dépense « Customer »),
--   Services/LuckService (chance de variantes) et Services/TipService (pourboire).
-- - Sauvegarde : seul `collection.purpleSeen` (`vp`, borné à CollectionSave.Limits.PurpleSeenMax) augmente d'1 au
--   début de chaque soir violet pour chaque joueur présent dont le drapeau est allumé (une fois par cycle et par session).
-- - Visiteur légendaire : PurpleStarted(cycle) est émis au début d'un soir violet. Le service des légendes (pas encore
--   écrit, Features.Legends éteint) s'y abonne et appelle EveningRules.ShouldCallLegend avec sa dernière visite.
--
-- API :
--   EveningService.Current(): EveningRules.EveningKind?          -- soir en cours sur le serveur (nil hors soir ou éteint)
--   EveningService.KindFor(player): EveningRules.EveningKind?    -- soir qui compte pour CE joueur (drapeau par joueur)
--   EveningService.PurpleStarted: Signal<number>                 -- début d'un soir violet (numéro de cycle)
--   EveningService.Register(commands, resolvePlayer, noPlayer) / Help  -- MET_Debug : EveningsOn, Evening

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local EveningRules = require(Shared.Utilities.EveningRules)
local Features = require(Shared.Config.Features)
local Signal = require(Shared.Utilities.Signal)

local DayCycleService = require(script.Parent.DayCycleService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local WATTR = ClientContract.WorldAttributes
local PATTR = ClientContract.PlayerAttributes
local FEATURE: FeatureGate.Feature = "Evenings"
local TICK_SECONDS = 1

local EveningService = {}

EveningService.PurpleStarted = Signal.new() :: Signal.Signal<number>

local cursor: EveningRules.Cursor? = nil
local current: EveningRules.EveningKind? = nil
local currentCycle = -1
local forced: EveningRules.EveningKind? = nil -- MET_Debug « Evening » (Studio) : soir imposé
-- Dernier cycle violet compté, par UserId, GARDÉ après la sortie du joueur (QA m1 : une reconnexion pendant le même soir
-- ne recompte pas). Un nombre par joueur passé sur ce serveur : coût négligeable.
local counted: { [number]: number } = {}

local function worldOn(): boolean
	return Features.Evenings or FeatureGate.AnyOverride(FEATURE)
end

function EveningService.Current(): EveningRules.EveningKind?
	return current
end

function EveningService.KindFor(player: Player): EveningRules.EveningKind?
	if current == nil or not FeatureGate.IsOn(FEATURE, player) then
		return nil
	end
	return current
end

local function setWorld(name: string, value: any)
	if Workspace:GetAttribute(name) ~= value then
		Workspace:SetAttribute(name, value)
	end
end

local function clearWorld()
	for _, name in { WATTR.Evening, WATTR.EveningEnds, WATTR.EveningNext, WATTR.EveningNextAt, WATTR.EveningAnnounce } do
		setWorld(name, nil)
	end
end

-- Soir violet vu : +1 (borné), une fois par cycle et par joueur sur ce serveur (reconnexion comprise).
local function countPurple(player: Player, cycle: number)
	if counted[player.UserId] == cycle or not FeatureGate.IsOn(FEATURE, player) then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	if typeof(collection) ~= "table" then
		return
	end
	counted[player.UserId] = cycle
	local seen = typeof(collection.purpleSeen) == "number" and collection.purpleSeen or 0
	collection.purpleSeen = math.min(seen + 1, CollectionSave.Limits.PurpleSeenMax)
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.PurpleSeen, collection.purpleSeen)
end

local function tick()
	if not worldOn() then
		if current ~= nil or Workspace:GetAttribute(WATTR.Evening) ~= nil then
			current = nil
			clearWorld()
		end
		return
	end
	local now = os.time() + DayCycleService.GetOffset()
	local state, after = EveningRules.At(now, cursor)
	cursor = after
	local kind = forced or state.kind
	local starting = kind ~= nil and (kind ~= current or state.cycle ~= currentCycle)
	current = kind
	currentCycle = state.cycle
	setWorld(WATTR.Evening, kind or "")
	setWorld(WATTR.EveningEnds, if kind then state.endsAt else 0)
	setWorld(WATTR.EveningNext, state.nextKind)
	setWorld(WATTR.EveningNextAt, state.nextStartsAt)
	setWorld(WATTR.EveningAnnounce, state.announce)
	if kind == "Purple" then
		for _, player in Players:GetPlayers() do
			countPurple(player, state.cycle)
		end
		if starting then
			EveningService.PurpleStarted:Fire(state.cycle)
		end
	end
end

function EveningService.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	commands.EveningsOn = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		tick()
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
			evening = Workspace:GetAttribute(WATTR.Evening),
		}
	end
	-- Evening("Orange" | "Purple" | "off") : impose un soir (Studio, dérogation requise) ; « off » rend le calendrier.
	commands.Evening = function(kind: unknown): Reply
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		if kind == "Orange" or kind == "Purple" then
			forced = kind
		elseif kind == "off" or kind == nil then
			forced = nil
		else
			return { ok = false, error = "Orange, Purple ou off" }
		end
		tick()
		local now = os.time() + DayCycleService.GetOffset()
		local state = EveningRules.At(now, cursor)
		return {
			ok = true,
			evening = Workspace:GetAttribute(WATTR.Evening),
			forced = forced,
			cycle = state.cycle,
			calendar = state.kind,
			nextKind = state.nextKind,
			nextInSeconds = state.nextStartsAt - now,
			hint = if worldOn() then nil else "drapeau éteint : lancer d'abord EveningsOn",
		}
	end
end

EveningService.Help = {
	"EveningsOn(on?, joueur?) : dérogation Studio des soirs (ciel du serveur + bonus de ce joueur)",
	"Evening('Orange' | 'Purple' | 'off') : impose un soir (Studio) ; 'off' rend le calendrier",
}

function EveningService.Init() end

function EveningService.Start()
	-- Rejeu du calendrier depuis SeedCycle une seule fois ici (≈ 72 cycles par jour, un hachage chacun).
	local ok, err = pcall(tick)
	if not ok then
		warn(`[Evening] premier calcul en erreur : {err}`)
	end
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local good, failure = pcall(tick)
			if not good then
				warn(`[Evening] {failure}`)
			end
		end
	end)
end

return EveningService
