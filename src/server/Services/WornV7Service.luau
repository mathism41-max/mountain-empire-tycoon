--!strict
-- WornV7Service : publie l'aura et l'impact de boule portés par chaque joueur (attributs Player Aura et Impact), derrière Config/Features.ItemsV7 ou la dérogation Studio « ItemsV7On ». Propriétaire : lead-luau-developer.
--
-- Garanties (COFFRES_V7 §4, DEC-097) :
-- - Éteint (drapeau faux et aucune dérogation) : aucun attribut ; un attribut déjà posé est retiré.
-- - Allumé : objet équipé à la place "Aura" / "Impact" de la collection, POSSÉDÉ, de la bonne place au catalogue et
--   connu du rendu (Utilities/WornRules, Config/WornFx) ; ou le choix de MET_Debug « Aura » / « Impact » (Studio + store
--   de test, session seulement, jamais sauvegardé). Lecture seule du profil : aucune Remote, aucun argent, aucune XP.
-- - Purement visuel : les capacités des auras (marche hors piste, escalade, vue dans la tempête, sauts) ne sont PAS
--   branchées ici (à faire avec les gears, COFFRES_V7 §4).
-- - Relecture toutes les REFRESH_SECONDS s (l'équipement n'a pas encore de Remote : son futur service appellera
--   WornV7Service.Refresh) et à chaque dérogation posée ou retirée.
--
-- API publique (serveur) :
--   WornV7Service.Refresh(player)
--   WornV7Service.Register(commands, resolvePlayer, noPlayer) / WornV7Service.Help -- MET_Debug

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local WornFx = require(Shared.Config.WornFx)
local WornRules = require(Shared.Utilities.WornRules)

local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes
local FEATURE: FeatureGate.Feature = "ItemsV7"
local REFRESH_SECONDS = 4

type Slot = { slot: string, attribute: string, known: { [string]: any } }
local SLOTS: { Slot } = {
	{ slot = "Aura", attribute = PATTR.Aura, known = WornFx.Auras },
	{ slot = "Impact", attribute = PATTR.Impact, known = WornFx.Impacts },
}

local WornV7Service = {}

local debugChoice: { [Player]: { [string]: string } } = {}

local function collectionOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	return if typeof(collection) == "table" then collection else nil
end

function WornV7Service.Refresh(player: Player)
	local on = FeatureGate.IsOn(FEATURE, player)
	local collection = if on then collectionOf(player) else nil
	local equip = if collection and typeof(collection.equip) == "table" then collection.equip else nil
	local owned = if collection and typeof(collection.owned) == "table" then collection.owned else nil
	local choices = debugChoice[player]
	for _, entry in SLOTS do
		local value: string? = nil
		if on then
			value = WornRules.Published(
				if equip then equip[entry.slot] else nil,
				owned,
				entry.slot,
				entry.known,
				if choices then choices[entry.slot] else nil
			)
		end
		if player:GetAttribute(entry.attribute) ~= value then
			player:SetAttribute(entry.attribute, value)
		end
	end
end

-- ===== MET_Debug =====

local function sortedKeys(map: { [string]: any }): { string }
	local keys: { string } = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

WornV7Service.Help = table.freeze({
	"Aura <AuraFrost|AuraFlurry|AuraHearth|AuraPolarStar|AuraBlizzard|off> [cible]  (Studio : aura montrée ; ItemsV7On d'abord)",
	"Impact <ImpactAvalanche|ImpactIceStatue|off> [cible]  (Studio : impact de boule montré ; ItemsV7On et SnowballsOn d'abord)",
})

function WornV7Service.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	for _, entry in SLOTS do
		commands[entry.slot] = function(key: unknown, target: unknown): Reply
			local player = resolvePlayer(target)
			if player == nil then
				return noPlayer(target)
			end
			if not FeatureGate.OverridesAllowed() then
				return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
			end
			local choices = debugChoice[player] or {}
			if key == "off" or key == nil then
				choices[entry.slot] = nil
			elseif typeof(key) == "string" and entry.known[key] ~= nil then
				choices[entry.slot] = key
			else
				return { ok = false, error = "clé inconnue", choices = sortedKeys(entry.known) }
			end
			debugChoice[player] = choices
			WornV7Service.Refresh(player)
			return {
				ok = true,
				on = FeatureGate.IsOn(FEATURE, player),
				shown = player:GetAttribute(entry.attribute),
				hint = if FeatureGate.IsOn(FEATURE, player) then nil else "drapeau éteint : lancer d'abord ItemsV7On",
			}
		end
	end
end

-- ===== Cycle de vie =====

function WornV7Service.Init() end

function WornV7Service.Start()
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == FEATURE then
			WornV7Service.Refresh(player)
		end
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		task.defer(WornV7Service.Refresh, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		debugChoice[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(REFRESH_SECONDS)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(WornV7Service.Refresh, player)
				if not ok then
					warn(`[WornV7] Relecture : {err}`)
				end
			end
		end
	end)
end

return WornV7Service
