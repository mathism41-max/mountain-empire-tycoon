--!strict
-- CommunityController : côté client des notifications Roblox (A1), de l'invitation au groupe (A7) et du rappel de la caisse hors ligne (A3) de l'audit « revenir, acheter » (DEC-148 point 3). Ne décide rien : suit les attributs écrits par le serveur (CommunityService, OfflineService), montre un message court puis la fenêtre native de Roblox, et répond par la Remote CommunityAck. Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Moment : jamais pendant l'arrivée, une cinématique, une fenêtre, la construction ou une carte (cadeau du jour) :
--   joueur « libre » (CinematicController.IsArrivalDone, HeritageBoltController.IsFree, Notices.CardBusy), puis
--   QUIET_SECONDS de calme. Une seule proposition à la fois, au plus une par GAP_SECONDS.
-- - A1 : attribut NotifPromptDue (posé par le serveur APRÈS le 1er cadeau du jour ouvert) : message
--   Strings.Community.NotifAsk, puis ExperienceNotificationService:PromptOptIn() si CanPromptOptInAsync() est vrai.
--   Réponse : "NotifShown" ou "NotifUnavailable" (moins de 13 ans, déjà activé, déjà vu il y a moins de 30 jours).
--   Erreur de l'API : rien n'est répondu, nouvel essai à la session suivante.
-- - A7 : attribut GroupInviteDue (= id du groupe, après 20 min de jeu, joueur pas encore membre) : message
--   Strings.Community.GroupAsk, "GroupShown", puis GroupService:PromptJoinAsync(id) ; rejoint (ou déjà membre) :
--   "GroupJoined" (le serveur VÉRIFIE l'appartenance avant de donner le titre). Titre donné pendant la session
--   (attribut ValleyResident) : message Strings.Community.GroupThanks.
-- - A3 : ouverture du menu Roblox (GuiService.MenuOpened, le joueur s'apprête peut-être à partir), une fois par
--   session : « Ta caisse sera pleine dans 3 h » (attribut OfflineBoxSeconds, 1 min au moins).
-- - Léger : une boucle à 1 Hz, aucune image par seconde ; aucun texte en dur (UI/Strings).
--
-- API publique : aucune.

local GroupService = game:GetService("GroupService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Notices = require(UI:WaitForChild("Notices"))
local Strings = require(UI:WaitForChild("Strings"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))

local PATTR = ClientContract.PlayerAttributes
local TICK_SECONDS = 1
local QUIET_SECONDS = 8 -- joueur libre depuis 8 s au moins (pas au milieu d'un geste)
local GAP_SECONDS = 90 -- entre deux propositions de ce module
local TOAST_LEAD_SECONDS = 2.5 -- le message court passe avant la fenêtre Roblox
local TOAST_SECONDS = 6

local CommunityController = {}

local player = Players.LocalPlayer
local busy = false
local freeSince: number? = nil
local lastPromptAt = -math.huge
local notifDone = false -- proposé (ou API en erreur) : plus rien pendant la session
local groupDone = false
local boxShown = false
local loadedResident = false -- titre déjà là à l'arrivée : pas de « bienvenue »

local function ack(kind: string)
	pcall(Net.FireServer, Network.Names.CommunityAck, kind)
end

local function isFree(): boolean
	if player:GetAttribute(PATTR.DataState) ~= "Loaded" then
		return false
	end
	local okA, arrived = pcall(CinematicController.IsArrivalDone)
	if not okA or arrived ~= true or not HeritageBoltController.IsFree() then
		return false
	end
	local okC, cardBusy = pcall(Notices.CardBusy)
	return okC and cardBusy == false
end

local function toast(text: string)
	pcall(Notices.Toast, text, { duration = TOAST_SECONDS, tone = "info" })
end

local function promptNotifications()
	toast(Strings.Community.NotifAsk)
	task.wait(TOAST_LEAD_SECONDS)
	local service = game:GetService("ExperienceNotificationService")
	local ok, can = pcall(function()
		return service:CanPromptOptInAsync()
	end)
	notifDone = true
	if not ok then
		warn(`[Community] Notifications indisponibles : {can}`)
		return
	end
	if can == true then
		ack("NotifShown")
		pcall(function()
			service:PromptOptIn()
		end)
	else
		ack("NotifUnavailable")
	end
end

local function promptGroup(groupId: number)
	toast(Strings.Community.GroupAsk)
	task.wait(TOAST_LEAD_SECONDS)
	groupDone = true
	ack("GroupShown")
	local ok, status = pcall(function()
		return GroupService:PromptJoinAsync(groupId)
	end)
	if ok and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember) then
		ack("GroupJoined")
	end
end

local function tick()
	if busy then
		return
	end
	if not isFree() then
		freeSince = nil
		return
	end
	local now = os.clock()
	local since = freeSince
	if since == nil then
		freeSince = now
		return
	end
	if now - since < QUIET_SECONDS or now - lastPromptAt < GAP_SECONDS then
		return
	end
	local groupId = player:GetAttribute(PATTR.GroupInviteDue)
	if not notifDone and player:GetAttribute(PATTR.NotifPromptDue) == true then
		busy = true
		lastPromptAt = now
		task.spawn(function()
			-- QA 2026-12-11 : une erreur ici laissait `busy` vrai pour toute la session (plus aucune proposition).
			local ok, err = pcall(promptNotifications)
			busy = false
			if not ok then
				warn(`[Community] {err}`)
			end
		end)
	elseif not groupDone and typeof(groupId) == "number" and groupId > 0 and groupId == math.floor(groupId) then
		busy = true
		lastPromptAt = now
		task.spawn(function()
			local ok, err = pcall(promptGroup, groupId)
			busy = false
			if not ok then
				warn(`[Community] {err}`)
			end
		end)
	end
end

local function onMenuOpened()
	if boxShown then
		return
	end
	local seconds = player:GetAttribute(PATTR.OfflineBoxSeconds)
	if typeof(seconds) ~= "number" or seconds ~= seconds or seconds < 60 then
		return
	end
	boxShown = true
	toast(Strings.Fill(Strings.Community.BoxLeaving, { duration = Strings.AbsenceDuration(math.floor(seconds / 60)) }))
end

function CommunityController.Init() end

function CommunityController.Start()
	loadedResident = player:GetAttribute(PATTR.ValleyResident) == true
	player:GetAttributeChangedSignal(PATTR.ValleyResident):Connect(function()
		if player:GetAttribute(PATTR.ValleyResident) == true and not loadedResident then
			loadedResident = true
			-- Titre donné pendant la session (après la vérification du serveur) ; arrivée : déjà membre, pas de message.
			if player:GetAttribute(PATTR.DataState) == "Loaded" and groupDone then
				toast(Strings.Community.GroupThanks)
			end
		end
	end)
	GuiService.MenuOpened:Connect(onMenuOpened)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local ok, err = pcall(tick)
			if not ok then
				busy = false
				warn(`[Community] {err}`)
			end
		end
	end)
end

return CommunityController
