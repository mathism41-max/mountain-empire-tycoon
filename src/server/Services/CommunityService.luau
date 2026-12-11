--!strict
-- CommunityService : notifications Roblox « ton cadeau est prêt » (A1) et cadeau du groupe Roblox (A7) de l'audit « revenir, acheter » (DEC-148 point 3) : moment de la proposition, envoi prévu au départ, envoi par n'importe quel serveur à l'heure dite, invitation au groupe, titre « Habitant de la vallée ». Propriétaire : lead-luau-developer.
--
-- Garanties (skills roblox-security-review, roblox-data ; docs Roblox « Experience notifications », GroupService,
-- lues le 2026-12-11) :
-- - Le SERVEUR décide : la proposition de notification n'est due qu'après le 1er cadeau du jour ouvert (attribut
--   DailyStreak >= 1, jamais au début), une fois par profil ; l'invitation au groupe après InviteAfterPlaySeconds de
--   jeu cumulé, une fois par profil, seulement si le joueur n'est PAS déjà membre (vérifié). Le client ne fait que
--   montrer les fenêtres Roblox et répondre CommunityAck (liste fermée, débit bas) ; une réponse non due est ignorée.
-- - Titre du groupe : donné une seule fois (bit GroupGift de `reach.flags`), APRÈS vérification par le serveur
--   (Player:IsInGroupAsync au chargement ; GroupService:GetGroupsAsync après la fenêtre, le cache du serveur
--   d'IsInGroupAsync pouvant être périmé), au plus MaxChecksPerSession vérifications demandées par le client, espacées
--   de CheckCooldownSeconds. Aucun argent, aucune XP : un titre affiché (attribut ValleyResident).
-- - Notifications (au plus une par MinGapSeconds = 24 h) : rien n'est prévu tant que Config/Community.Notifications
--   .MessageId est vide ou que le paquet Open Cloud n'est pas dans ServerScriptService. Au départ d'un joueur qui a vu
--   la proposition : UpdateAsync dans l'OrderedDataStore « MET_NotifyDue » (+ _DEV en Studio et en test ; clé
--   `player_<UserId>`, droit à l'oubli) : envoi prévu = max(cadeau prêt, départ + 4 h, dernier envoi + 24 h).
--   À l'arrivée : l'envoi prévu est ANNULÉ (le joueur est revenu) et l'heure du dernier envoi relue dans le profil.
--   Toutes les PollSeconds (+ décalage), chaque serveur lit les envois dus (GetSortedAsync, au plus BatchSize), en
--   RÉSERVE chacun par UpdateAsync (un seul serveur gagne, valeur -now = « envoyé à now ») puis envoie. Joueur présent
--   sur ce serveur : rien (son arrivée a annulé). Envoi trop en retard (MaxLateSeconds) : abandonné.
--   Budget : GetAsync > BudgetReserve (les sauvegardes passent d'abord) et SetIncrementSortedAsync > 0 avant chaque
--   écriture ; GetSortedAsync > 0 avant chaque lecture. Toute API réseau sous pcall.
-- - Studio : les stores _DEV seulement (PlayerDataService.GetStoreKind) ; « Memory » / « None » : rien.
-- - Analyse (Features.GiftAnalytics) : TelemetryService.Gift (cadeau du jour ouvert, proposition, invitation, titre).
--   Le cadeau du jour est suivi par l'attribut Player DailyStreak écrit par DailyGiftService (aucune modification de
--   ce service : simple écoute).
--
-- API publique (serveur) :
--   CommunityService.Register(commands, resolvePlayer, noPlayer) / Help  -- MET_Debug (Studio)
-- Attributs Player : NotifPromptDue, GroupInviteDue, ValleyResident. Remote : CommunityAck (client -> serveur).

local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Community = require(Shared.Config.Community)
local CommunityRules = require(Shared.Utilities.CommunityRules)
local CommunityTypes = require(Shared.Types.Community)
local Deployment = require(Shared.Config.Deployment)
local Features = require(Shared.Config.Features)
local LeaderboardRules = require(Shared.Utilities.LeaderboardRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)

local PlayerDataService = require(script.Parent.PlayerDataService)
local TelemetryService = require(script.Parent.TelemetryService)

type Reply = { [string]: any }
type AckKind = CommunityTypes.AckKind
type Session = {
	flags: number, -- copie de reach.flags (lisible au départ, quand le profil est déjà libéré)
	notifSent: number, -- copie de reach.notifSent
	lastStreak: number?, -- dernier DailyStreak vu (nil : pas encore publié)
	notifDue: boolean,
	groupDue: boolean,
	member: boolean?, -- appartenance vérifiée (nil : inconnue)
	checks: number,
	lastCheckAt: number,
	scheduled: boolean, -- envoi prévu au départ déjà fait
	testNotif: boolean, -- MET_Debug : proposition de notification permise sans MessageId
	testGroupId: number?, -- MET_Debug : groupe de test (sinon Config)
	testGroupNow: boolean, -- MET_Debug : invitation sans attendre 20 min
	connections: { RBXScriptConnection },
}

local G = Community.Group
local N = Community.Notifications
local F = CommunityRules.Flags
local PATTR = ClientContract.PlayerAttributes
local INVITE_TICK = 10

local CommunityService = {}

local sessions: { [Player]: Session } = {}
local notifyStore: OrderedDataStore? = nil
local notifyResolved = false
-- Fonction createUserNotification du paquet Open Cloud ; any : module tiers posé par le créateur dans Studio (forme
-- documentée par Roblox, non typée ici).
local sender: any = nil
local senderSearched = 0
local stopping = false
local counters = {
	scheduled = 0,
	cancelled = 0,
	claimed = 0,
	sent = 0,
	sendFailed = 0,
	stale = 0,
	budget = 0,
	storeErrors = 0,
	ackIgnored = 0,
	groupChecks = 0,
	groupGranted = 0,
	lastError = "",
	lastPollAt = 0,
}

local function debugAllowed(): boolean
	return RunService:IsStudio() and PlayerDataService.CanResetProfile()
end

local function budget(requestType: Enum.DataStoreRequestType): number
	local ok, value = pcall(function()
		return DataStoreService:GetRequestBudgetForRequestType(requestType)
	end)
	return if ok and typeof(value) == "number" then value else 0
end

local function canWrite(): boolean
	return LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.GetAsync), N.BudgetReserve)
		and LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.SetIncrementSortedAsync), 0)
end

-- Store des envois prévus (genre "Dev" ou "Production" seulement).
local function getNotifyStore(): OrderedDataStore?
	if notifyResolved then
		return notifyStore
	end
	notifyResolved = true
	local name = LeaderboardRules.StoreName(N.StorePrefix, "", PlayerDataService.GetStoreKind(), Deployment.DevSuffix)
	if name == nil then
		return nil
	end
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	if ok then
		notifyStore = result
	else
		warn(`[Community] Store {name} indisponible : {result}`)
	end
	return notifyStore
end

-- Paquet Open Cloud (ServerScriptService.<PackageName>.V2.UserNotification), cherché au plus une fois par minute.
local function getSender(): any
	if sender ~= nil or os.clock() - senderSearched < 60 and senderSearched > 0 then
		return sender
	end
	senderSearched = os.clock()
	local root = ServerScriptService:FindFirstChild(N.PackageName)
	local v2 = if root then root:FindFirstChild("V2") else nil
	local module = if v2 then v2:FindFirstChild("UserNotification") else nil
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, lib = pcall(require, module)
	if ok and typeof(lib) == "table" and typeof((lib :: any).createUserNotification) == "function" then
		sender = (lib :: any).createUserNotification
	else
		warn(`[Community] Paquet Open Cloud illisible : {lib}`)
	end
	return sender
end

local function notificationsReady(): boolean
	return Features.Notifications and N.MessageId ~= "" and getSender() ~= nil
end

local function groupIdOf(session: Session): number
	return session.testGroupId or G.GroupId
end

local function streakOf(player: Player): number?
	local value = player:GetAttribute(PATTR.DailyStreak)
	return if typeof(value) == "number" and value == value then value else nil
end

-- Écrit un drapeau dans le profil (et dans la copie de session).
local function setFlag(player: Player, session: Session, bit: number): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or profile.Data.reach == nil then
		return false
	end
	local reach = profile.Data.reach
	reach.flags = CommunityRules.With(reach.flags, bit)
	session.flags = reach.flags
	PlayerDataService.MarkDirty(player)
	return true
end

-- ===== A1 : proposition de notification =====

local function publishNotif(player: Player, session: Session)
	local due = CommunityRules.NotifPromptDue({
		on = Features.Notifications,
		ready = session.testNotif or notificationsReady(),
		flags = session.flags,
		giftsOpened = streakOf(player),
	})
	session.notifDue = due
	player:SetAttribute(PATTR.NotifPromptDue, if due then true else nil)
end

local function onStreakChanged(player: Player, session: Session)
	local streak = streakOf(player)
	local before = session.lastStreak
	session.lastStreak = streak
	if streak ~= nil and before ~= nil and streak > before then
		TelemetryService.Gift(player, "DailyGiftOpened", streak, if streak <= 1 then "First" else "Next")
	end
	publishNotif(player, session)
end

-- Arrivée : l'envoi prévu est annulé ; l'heure du dernier envoi trouvée est gardée dans le profil (un par 24 h).
local function cancelPending(player: Player, profile: PlayerDataService.Profile)
	local store = getNotifyStore()
	if store == nil or not canWrite() then
		return
	end
	local sentSeen: number? = nil
	local ok, err = pcall(function()
		store:UpdateAsync(LeaderboardRules.Key(player.UserId), function(current: any): any
			local value, sent = CommunityRules.CancelValue(current)
			sentSeen = sent
			return value
		end)
	end)
	if not ok then
		counters.storeErrors += 1
		counters.lastError = tostring(err)
		return
	end
	counters.cancelled += 1
	local session = sessions[player]
	local seen = sentSeen
	if seen ~= nil and session ~= nil and PlayerDataService.GetProfile(player) == profile then
		local reach = profile.Data.reach
		if reach ~= nil and seen > reach.notifSent then
			reach.notifSent = seen
			session.notifSent = seen
			PlayerDataService.MarkDirty(player)
		end
	end
end

-- Départ : envoi prévu quand le cadeau sera prêt (jamais avant départ + 4 h, ni moins de 24 h après le dernier).
local function schedule(player: Player, session: Session)
	if session.scheduled then
		return
	end
	session.scheduled = true
	if not notificationsReady() or not CommunityRules.Has(session.flags, F.NotifAsked) then
		return
	end
	local store = getNotifyStore()
	if store == nil then
		return
	end
	if not canWrite() then
		counters.budget += 1
		return
	end
	local readyAt = player:GetAttribute(PATTR.DailyReadyAt)
	local due = CommunityRules.DueAt(
		if typeof(readyAt) == "number" then readyAt else nil,
		os.time(),
		session.notifSent,
		N.MinAwaySeconds,
		N.MinGapSeconds
	)
	local day = (streakOf(player) or 0) + 1
	local ok, err = pcall(function()
		store:UpdateAsync(LeaderboardRules.Key(player.UserId), function(current: any): any
			return CommunityRules.ScheduleValue(current, due, day, N.MinGapSeconds)
		end)
	end)
	if ok then
		counters.scheduled += 1
	else
		counters.storeErrors += 1
		counters.lastError = tostring(err)
	end
end

local function send(userId: number, day: number): boolean
	local create = getSender()
	if create == nil then
		return false
	end
	local payload = {
		payload = {
			messageId = N.MessageId,
			type = "MOMENT",
			parameters = { [N.DayParam] = { stringValue = string.format("%d", day) } },
			joinExperience = { launchData = N.LaunchData },
			analyticsData = { category = N.Category },
		},
	}
	local ok, result = pcall(create, userId, payload)
	local status = if ok and typeof(result) == "table" then (result :: any).statusCode else nil
	if ok and status == 200 then
		counters.sent += 1
		return true
	end
	counters.sendFailed += 1
	counters.lastError = if ok then `statut {tostring(status)}` else tostring(result)
	return false
end

-- Un passage : envois dus, réservés un par un (un seul serveur gagne), puis envoyés.
local function pollOnce(): number
	local store = getNotifyStore()
	if store == nil or not notificationsReady() then
		return 0
	end
	if not LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.GetSortedAsync), 0) then
		counters.budget += 1
		return 0
	end
	local now = os.time()
	local ok, page = pcall(function()
		return store:GetSortedAsync(true, N.BatchSize, 1, CommunityRules.QueryMax(now)):GetCurrentPage()
	end)
	counters.lastPollAt = now
	if not ok or typeof(page) ~= "table" then
		counters.storeErrors += 1
		counters.lastError = tostring(page)
		return 0
	end
	local done = 0
	for _, entry in page :: { any } do
		if stopping then
			break
		end
		local userId = LeaderboardRules.UserIdFromKey(entry.key)
		local value = entry.value
		local dueAt, day = CommunityRules.DecodeDue(value)
		if userId == nil or dueAt == nil or day == nil or dueAt > now then
			continue
		end
		if Players:GetPlayerByUserId(userId) ~= nil then
			continue -- présent ici : son arrivée a annulé l'envoi
		end
		if not canWrite() then
			counters.budget += 1
			break
		end
		local claimed = false
		local claimOk, err = pcall(function()
			store:UpdateAsync(entry.key, function(current: any): any
				local nextValue = CommunityRules.ClaimValue(current, value, now)
				claimed = nextValue ~= nil
				return nextValue
			end)
		end)
		if not claimOk then
			counters.storeErrors += 1
			counters.lastError = tostring(err)
		elseif claimed then
			counters.claimed += 1
			if CommunityRules.Sendable(dueAt, now, N.MaxLateSeconds) then
				if send(userId, day) then
					done += 1
				end
			else
				counters.stale += 1
			end
		end
	end
	return done
end

-- ===== A7 : groupe Roblox =====

local function grantTitle(player: Player, session: Session, source: string)
	if CommunityRules.Has(session.flags, F.GroupGift) then
		return
	end
	if not setFlag(player, session, F.GroupGift) then
		return
	end
	setFlag(player, session, F.GroupInvited)
	counters.groupGranted += 1
	player:SetAttribute(PATTR.ValleyResident, true)
	session.groupDue = false
	player:SetAttribute(PATTR.GroupInviteDue, nil)
	local played = PlayerDataService.GetPlayTime(player) or 0
	TelemetryService.Gift(player, "GroupGiftGiven", played // 60, source)
	print(`[Community] {player.UserId} : titre « Habitant de la vallée » donné ({source})`)
end

-- Appartenance vérifiée par le serveur. `fresh` : après la fenêtre du client (liste des groupes, sans le cache
-- d'IsInGroupAsync du serveur).
local function isMember(player: Player, groupId: number, fresh: boolean): boolean?
	counters.groupChecks += 1
	if fresh then
		local ok, groups = pcall(function()
			return GroupService:GetGroupsAsync(player.UserId :: any) -- any : paramètre « User » (2026) ; UserId accepté
		end)
		if ok then
			return CommunityRules.InGroupList(groups, groupId)
		end
	end
	local ok, member = pcall(function()
		return player:IsInGroupAsync(groupId)
	end)
	if ok and typeof(member) == "boolean" then
		return member
	end
	counters.lastError = tostring(member)
	return nil
end

local function checkGroup(player: Player, session: Session, source: string, fresh: boolean)
	local groupId = groupIdOf(session)
	if groupId <= 0 or not Features.GroupGift or CommunityRules.Has(session.flags, F.GroupGift) then
		return
	end
	local member = isMember(player, groupId, fresh)
	if sessions[player] ~= session then
		return -- parti pendant l'appel
	end
	if member == true then
		session.member = true
		grantTitle(player, session, source)
	elseif member == false then
		session.member = false
	end
end

local function inviteTick()
	for player, session in sessions do
		if session.groupDue or player.Parent ~= Players then
			continue
		end
		local groupId = groupIdOf(session)
		local due = CommunityRules.GroupInviteDue({
			on = Features.GroupGift,
			groupId = groupId,
			flags = session.flags,
			playSeconds = if session.testGroupNow then math.huge else PlayerDataService.GetPlayTime(player),
			member = session.member,
			afterSeconds = G.InviteAfterPlaySeconds,
		})
		if due then
			session.groupDue = true
			player:SetAttribute(PATTR.GroupInviteDue, groupId)
		end
	end
end

-- ===== Intentions du client =====

local function onAck(player: Player, kind: AckKind)
	local session = sessions[player]
	if session == nil or PlayerDataService.GetProfile(player) == nil then
		counters.ackIgnored += 1
		return
	end
	if kind == "NotifShown" or kind == "NotifUnavailable" then
		if not session.notifDue then
			counters.ackIgnored += 1
			return
		end
		setFlag(player, session, F.NotifAsked)
		session.notifDue = false
		player:SetAttribute(PATTR.NotifPromptDue, nil)
		local event = if kind == "NotifShown" then "NotifPromptShown" else "NotifPromptUnavailable"
		TelemetryService.Gift(player, event, streakOf(player) or 0, nil)
	elseif kind == "GroupShown" then
		if not session.groupDue then
			counters.ackIgnored += 1
			return
		end
		setFlag(player, session, F.GroupInvited)
		session.groupDue = false
		player:SetAttribute(PATTR.GroupInviteDue, nil)
		TelemetryService.Gift(player, "GroupInviteShown", (PlayerDataService.GetPlayTime(player) or 0) // 60, nil)
	elseif kind == "GroupJoined" then
		local now = os.clock()
		if
			CommunityRules.Has(session.flags, F.GroupGift)
			or session.checks >= G.MaxChecksPerSession
			or now - session.lastCheckAt < G.CheckCooldownSeconds
		then
			counters.ackIgnored += 1
			return
		end
		session.checks += 1
		session.lastCheckAt = now
		task.spawn(checkGroup, player, session, "Invite", true)
	end
end

-- ===== Joueurs =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if sessions[player] ~= nil or PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	local reach = profile.Data.reach or CommunityRules.Defaults()
	local session: Session = {
		flags = reach.flags,
		notifSent = reach.notifSent,
		lastStreak = streakOf(player),
		notifDue = false,
		groupDue = false,
		member = nil,
		checks = 0,
		lastCheckAt = -math.huge,
		scheduled = false,
		testNotif = false,
		testGroupId = nil,
		testGroupNow = false,
		connections = {},
	}
	sessions[player] = session
	table.insert(
		session.connections,
		player:GetAttributeChangedSignal(PATTR.DailyStreak):Connect(function()
			onStreakChanged(player, session)
		end)
	)
	if CommunityRules.Has(session.flags, F.GroupGift) then
		player:SetAttribute(PATTR.ValleyResident, true) -- cadeau déjà donné : gardé
	elseif Features.GroupGift and groupIdOf(session) > 0 then
		task.spawn(checkGroup, player, session, "Load", false)
	end
	publishNotif(player, session)
	if Features.Notifications and CommunityRules.Has(session.flags, F.NotifAsked) and notificationsReady() then
		task.spawn(cancelPending, player, profile)
	end
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	for _, connection in session.connections do
		connection:Disconnect()
	end
	task.spawn(function()
		-- QA 2026-12-11 : une erreur de schedule ne doit pas laisser la session en mémoire.
		local ok, err = pcall(schedule, player, session)
		if sessions[player] == session then
			sessions[player] = nil
		end
		if not ok then
			counters.lastError = tostring(err)
			warn(`[Community] Envoi prévu au départ : {err}`)
		end
	end)
end

-- ===== MET_Debug =====

local function describe(player: Player?): Reply
	local state: Reply = {
		ok = true,
		notificationsOn = Features.Notifications,
		messageId = if N.MessageId ~= "" then "renseigné" else "VIDE (Config/Community)",
		package = if getSender() ~= nil then "trouvé" else `absent (ServerScriptService.{N.PackageName})`,
		store = if getNotifyStore() ~= nil then "ouvert" else "aucun (Studio sans API ou données désactivées)",
		groupGiftOn = Features.GroupGift,
		groupId = G.GroupId,
		counters = table.clone(counters),
	}
	local session = if player then sessions[player] else nil
	if player ~= nil and session ~= nil then
		state.player = {
			flags = session.flags,
			notifAsked = CommunityRules.Has(session.flags, F.NotifAsked),
			groupInvited = CommunityRules.Has(session.flags, F.GroupInvited),
			groupGift = CommunityRules.Has(session.flags, F.GroupGift),
			notifSent = session.notifSent,
			notifDue = session.notifDue,
			groupDue = session.groupDue,
			member = session.member,
			streak = streakOf(player),
			playSeconds = PlayerDataService.GetPlayTime(player),
			testGroupId = session.testGroupId,
		}
	end
	return state
end

function CommunityService.Register(
	commands: { [string]: (...unknown) -> Reply },
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	local refused = { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
	commands.Community = function(target: unknown): Reply
		return describe(resolvePlayer(target))
	end
	-- CommunityTest("Notif" | "Group" | "Reset", joueur?, groupId?) : Studio + store de test, session seulement.
	commands.CommunityTest = function(what: unknown, target: unknown, groupId: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local session = sessions[player]
		if not debugAllowed() or session == nil then
			return refused
		end
		if what == "Notif" then
			session.testNotif = true
			publishNotif(player, session)
		elseif what == "Group" then
			if typeof(groupId) == "number" and groupId == math.floor(groupId) and groupId > 0 then
				session.testGroupId = groupId
			end
			if groupIdOf(session) <= 0 then
				return { ok = false, error = "groupe : Config/Community.Group.GroupId ou 3e argument (id du groupe)" }
			end
			session.testGroupNow = true
			session.member = isMember(player, groupIdOf(session), true)
			if session.member == true then
				grantTitle(player, session, "Load")
			else
				inviteTick()
			end
		elseif what == "Reset" then
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil or profile.Data.reach == nil then
				return { ok = false, error = "profil non chargé" }
			end
			profile.Data.reach.flags = 0
			profile.Data.reach.notifSent = 0
			session.flags = 0
			session.notifSent = 0
			session.groupDue = false
			player:SetAttribute(PATTR.ValleyResident, nil)
			player:SetAttribute(PATTR.GroupInviteDue, nil)
			PlayerDataService.MarkDirty(player)
			publishNotif(player, session)
		else
			return { ok = false, error = 'what : "Notif" | "Group" | "Reset"' }
		end
		return describe(player)
	end
	-- CommunityPoll() : passage d'envoi tout de suite (Studio + store de test).
	commands.CommunityPoll = function(): Reply
		if not debugAllowed() then
			return refused
		end
		local done = pollOnce()
		local state = describe(nil)
		state.sentNow = done
		return state
	end
end

CommunityService.Help = table.freeze({
	'D:Invoke("Community", cible?)                    -> notifications (texte, paquet, store), groupe, drapeaux du joueur, compteurs',
	'D:Invoke("CommunityTest", "Notif", cible?)       -> proposition de notification permise sans MessageId (session ; après le 1er cadeau)',
	'D:Invoke("CommunityTest", "Group", cible?, id?)  -> invitation au groupe tout de suite (groupe de la Config ou id donné)',
	'D:Invoke("CommunityTest", "Reset", cible?)       -> drapeaux remis à zéro (proposition, invitation, titre) : Studio + store de test',
	'D:Invoke("CommunityPoll")                        -> cherche et envoie les notifications dues maintenant',
})

-- ===== Cycle de vie =====

function CommunityService.Init() end

function CommunityService.Start()
	Net.OnServerEvent(Network.Names.CommunityAck, CommunityRules.ValidAck, function(player: Player, kind: unknown)
		onAck(player, kind :: AckKind)
	end)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	game:BindToClose(function()
		stopping = true
		local deadline = os.clock() + N.CloseBudgetSeconds
		local pending = 0
		for player, session in sessions do
			if not session.scheduled then
				pending += 1
				task.spawn(function()
					-- QA 2026-12-11 : compteur rendu même en cas d'erreur (sinon attente jusqu'à l'échéance).
					local ok, err = pcall(schedule, player, session)
					pending -= 1
					if not ok then
						counters.lastError = tostring(err)
					end
				end)
			end
		end
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	-- Invitation au groupe (temps de jeu cumulé).
	task.spawn(function()
		while not stopping do
			task.wait(INVITE_TICK)
			local ok, err = pcall(inviteTick)
			if not ok then
				warn(`[Community] {err}`)
			end
		end
	end)
	-- Envois dus (tous les serveurs, décalés).
	task.spawn(function()
		local random = Random.new()
		while not stopping do
			task.wait(N.PollSeconds + random:NextNumber(0, N.PollJitterSeconds))
			if not stopping and notificationsReady() then
				local ok, err = pcall(pollOnce)
				if not ok then
					counters.lastError = tostring(err)
					warn(`[Community] Envoi des notifications interrompu : {err}`)
				end
			end
		end
	end)
end

return CommunityService
