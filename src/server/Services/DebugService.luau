--!strict
-- DebugService : outil de playtest réservé à Studio (BindableFunction ServerScriptService.MET_Debug). Propriétaire : lead-luau-developer.
-- Inactif hors Studio : rien n'est créé si RunService:IsStudio() est faux.
-- Une BindableFunction (et non un require) parce que la barre de commande et execute_luau tournent dans un
-- autre contexte Luau que les scripts du jeu : un require y donnerait une AUTRE copie des services.
-- ServerScriptService n'est pas répliqué : aucun client ne voit ni n'appelle cet objet.
--
-- Usage (contexte Server, partie lancée) : local D = game:GetService("ServerScriptService").MET_Debug
--   D:Invoke("Help")                          -> liste des commandes
--   D:Invoke("Players")                       -> { { name, userId, dataState, tutorialStep } }
--   D:Invoke("GetProfile", cible?)            -> { ok, storeName, sessionId, data = profil codé (forme disque) }
--   D:Invoke("TutorialAdvance", cible?, step?) -> rejoue l'intention client via Net.DebugDispatch (même débit,
--                                                même validation, même handler) ; step par défaut = actuel + 1
--   D:Invoke("Save", cible?)                  -> { ok, storeName } (PlayerDataService.SaveAsync, yield)
--   D:Invoke("Rejections") / D:Invoke("Anomalies") / D:Invoke("StoreName")
-- cible : UserId (number), nom (string), Player, ou nil = premier joueur présent.
-- Chaque réponse est une table { ok: boolean, error: string? , ... } ; aucune erreur n'est levée vers l'appelant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Net = require(ReplicatedStorage.Shared.Net)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)

local PlayerDataService = require(script.Parent.PlayerDataService)

local BINDABLE_NAME = "MET_Debug"

local ATTR = ClientContract.PlayerAttributes

-- Réponses : tables simples (copiées par la BindableFunction). `any` : formes différentes selon la commande.
type Reply = { [string]: any }

local DebugService = {}

local function resolvePlayer(target: unknown): Player?
	if target == nil then
		return Players:GetPlayers()[1]
	end
	if typeof(target) == "number" then
		return Players:GetPlayerByUserId(target)
	end
	if typeof(target) == "string" then
		local found = Players:FindFirstChild(target)
		return if found and found:IsA("Player") then found else nil
	end
	if typeof(target) == "Instance" and target:IsA("Player") then
		return target
	end
	return nil
end

local function noPlayer(target: unknown): Reply
	return { ok = false, error = `joueur introuvable : {tostring(target)}` }
end

local COMMANDS: { [string]: (...unknown) -> Reply } = {}

COMMANDS.Help = function(): Reply
	return {
		ok = true,
		commands = {
			"Help",
			"Players",
			"GetProfile [cible]",
			"TutorialAdvance [cible] [step]",
			"Save [cible]",
			"Rejections",
			"Anomalies",
			"StoreName",
		},
	}
end

COMMANDS.Players = function(): Reply
	local list = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, {
			name = player.Name,
			userId = player.UserId,
			dataState = player:GetAttribute(ATTR.DataState),
			tutorialStep = player:GetAttribute(ATTR.TutorialStep),
		})
	end
	return { ok = true, players = list }
end

COMMANDS.GetProfile = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local encoded = PlayerData.Encode(profile.Data)
	return {
		ok = true,
		storeName = PlayerDataService.GetStoreName(),
		userId = profile.UserId,
		sessionId = profile.SessionId,
		data = encoded,
	}
end

COMMANDS.TutorialAdvance = function(target: unknown, step: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	local before = if profile then profile.Data.tutorial.step else nil
	local sent = step
	if sent == nil then
		sent = (before or 0) + 1
	end
	local admitted, reason = Net.DebugDispatch(Network.Names.TutorialAdvance, player, sent)
	local profileAfter = PlayerDataService.GetProfile(player)
	local after = if profileAfter then profileAfter.Data.tutorial.step else nil
	return {
		ok = admitted and after == sent,
		admitted = admitted, -- false : rejet par Net (débit, validation) ou erreur du handler
		rejection = reason, -- "rate" | "invalid" | "error" | "noHandler" | nil
		stepSent = sent,
		stepBefore = before,
		stepAfter = after,
		attribute = player:GetAttribute(ATTR.TutorialStep),
	}
end

COMMANDS.Save = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = PlayerDataService.SaveAsync(player), storeName = PlayerDataService.GetStoreName() }
end

COMMANDS.Rejections = function(): Reply
	return { ok = true, rejections = Net.GetRejections() }
end

COMMANDS.Anomalies = function(): Reply
	return { ok = true, anomalies = PlayerDataService.GetAnomalies() }
end

COMMANDS.StoreName = function(): Reply
	return { ok = true, storeName = PlayerDataService.GetStoreName() }
end

function DebugService.Init()
	if not RunService:IsStudio() then
		return
	end
	local existing = ServerScriptService:FindFirstChild(BINDABLE_NAME)
	if existing then
		existing:Destroy()
	end
	local bindable = Instance.new("BindableFunction")
	bindable.Name = BINDABLE_NAME
	bindable.OnInvoke = function(command: unknown, ...: unknown): Reply
		local handler = if typeof(command) == "string" then COMMANDS[command] else nil
		if handler == nil then
			return { ok = false, error = `commande inconnue : {tostring(command)} (essayer "Help")` }
		end
		local ok, result = pcall(handler, ...)
		if not ok then
			return { ok = false, error = tostring(result) }
		end
		return result
	end
	bindable.Parent = ServerScriptService
	print(`[Debug] Studio : outil de playtest prêt (ServerScriptService.{BINDABLE_NAME}, commande "Help")`)
end

return DebugService
