--!strict
-- DebugService : outil de playtest réservé à Studio (BindableFunction ServerScriptService.MET_Debug). Propriétaire : lead-luau-developer.
-- Inactif hors Studio : rien n'est créé si RunService:IsStudio() est faux.
-- Une BindableFunction (et non un require) parce que la barre de commande et execute_luau tournent dans un
-- autre contexte Luau que les scripts du jeu : un require y donnerait une AUTRE copie des services.
-- ServerScriptService n'est pas répliqué : aucun client ne voit ni n'appelle cet objet.
-- Les commandes passent par le MÊME chemin que le jeu : EconomyService.Credit / TryDebit (raison "Debug",
-- refusée hors Studio) et ObjectiveService.Complete (prime réelle, une seule fois).
--
-- Usage (contexte Server, partie lancée) : local D = game:GetService("ServerScriptService").MET_Debug
--   D:Invoke("Help")                              -> liste des commandes
--   D:Invoke("Players")                           -> { { name, userId, dataState, cents, currentObjective, ... } }
--   D:Invoke("GetProfile", cible?)                -> { ok, storeName, sessionId, data = profil codé (forme disque) }
--   D:Invoke("Cents", cible?)                     -> { ok, cents, text = "180,00 €", attribute }
--   D:Invoke("Credit", centimes, cible?)          -> EconomyService.Credit(..., "Debug") ; { ok, before, after }
--   D:Invoke("Debit", centimes, cible?)           -> EconomyService.TryDebit(..., "Debug") ; { ok, before, after }
--   D:Invoke("CompleteObjective", id, cible?)     -> ObjectiveService.Complete ; { ok, refusal, before, after }
--   D:Invoke("Objectives", cible?)                -> liste ordonnée { id, reward, done, completedAt } + current
--   D:Invoke("Save", cible?)                      -> { ok, storeName } (PlayerDataService.SaveAsync, yield)
--   D:Invoke("Rejections") / D:Invoke("Anomalies") / D:Invoke("StoreName")
-- cible (TOUJOURS en dernier) : UserId (number), nom (string), Player, ou nil = premier joueur présent.
-- Montants en CENTIMES entiers (18000 = 180,00 €). Chaque réponse est une table { ok: boolean, error: string?, ... } ;
-- aucune erreur n'est levée vers l'appelant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)

local EconomyService = require(script.Parent.EconomyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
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

local function balanceOf(player: Player): number?
	return EconomyService.GetBalance(player)
end

local COMMANDS: { [string]: (...unknown) -> Reply } = {}

COMMANDS.Help = function(): Reply
	return {
		ok = true,
		commands = {
			"Help",
			"Players",
			"GetProfile [cible]",
			"Cents [cible]",
			"Credit <centimes> [cible]",
			"Debit <centimes> [cible]",
			"CompleteObjective <id> [cible]",
			"Objectives [cible]",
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
			cents = player:GetAttribute(ATTR.Cents),
			currentObjective = player:GetAttribute(ATTR.CurrentObjective),
			objectivesCompleted = player:GetAttribute(ATTR.ObjectivesCompleted),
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

COMMANDS.Cents = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local cents = balanceOf(player)
	if cents == nil then
		return { ok = false, error = "profil non chargé" }
	end
	return { ok = true, cents = cents, text = Format.Money(cents), attribute = player:GetAttribute(ATTR.Cents) }
end

COMMANDS.Credit = function(amount: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	-- Montant transmis tel quel : la validation (entier > 0) est celle d'EconomyService.
	local ok = EconomyService.Credit(player, amount :: any, "Debug")
	local after = balanceOf(player)
	return { ok = ok, before = before, after = after, text = if after then Format.Money(after) else nil }
end

COMMANDS.Debit = function(amount: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok = EconomyService.TryDebit(player, amount :: any, "Debug")
	local after = balanceOf(player)
	return { ok = ok, before = before, after = after, text = if after then Format.Money(after) else nil }
end

COMMANDS.CompleteObjective = function(objectiveId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal = ObjectiveService.Complete(player, objectiveId)
	local after = balanceOf(player)
	return {
		ok = ok,
		refusal = refusal, -- "NotLoaded" | "Unknown" | "AlreadyCompleted" | "PaymentFailed" | nil
		objective = objectiveId,
		before = before,
		after = after,
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
		objectivesCompleted = player:GetAttribute(ATTR.ObjectivesCompleted),
	}
end

COMMANDS.Objectives = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local completed = ObjectiveService.GetCompleted(player)
	if completed == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local list = {}
	for index, objective in Economy.Objectives do
		table.insert(list, {
			order = index,
			id = objective.id,
			reward = objective.reward,
			rewardText = Format.Money(objective.reward),
			done = completed[objective.id] ~= nil,
			completedAt = completed[objective.id],
		})
	end
	return { ok = true, current = ObjectiveService.GetCurrent(player), objectives = list, saved = completed }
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
	return {
		ok = true,
		playerData = PlayerDataService.GetAnomalies(),
		economy = EconomyService.GetAnomalies(),
	}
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
