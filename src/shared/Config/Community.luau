--!strict
-- Community (Config) : réglages des notifications Roblox (A1) et du cadeau du groupe Roblox (A7) ; audit « revenir, acheter », DEC-148 point 3. Propriétaire : lead-luau-developer.
-- Réglages techniques : aucune valeur d'économie (le cadeau du groupe est un titre, aucun argent). Interrupteurs :
-- Config/Features.Notifications et Config/Features.GroupGift.
--
-- À RENSEIGNER PAR LE CRÉATEUR (rien ne se passe tant que c'est vide) :
-- - Group.GroupId : identifiant du groupe Roblox de la vallée (page du groupe : roblox.com/communities/<id>/...).
-- - Notifications.MessageId : identifiant du texte de notification créé dans le Creator Hub (Engagement >
--   Notifications > « Create a Notification String », puis « Copy Asset ID »). Texte proposé (99 caractères au plus) :
--   « Ton cadeau du jour {day} est prêt ! » ; le paramètre {day} est rempli par le serveur (DayParam).
-- - Le paquet Roblox « Open Cloud » (Creator Store > Packages) doit être posé dans ServerScriptService sous le nom
--   PackageName : c'est lui qui envoie la notification (docs Roblox « Experience notifications »). Sans lui : aucun
--   envoi, aucune écriture.

export type GroupConfig = {
	GroupId: number, -- 0 : aucun groupe (rien n'est proposé, rien n'est vérifié)
	InviteAfterPlaySeconds: number, -- temps de jeu CUMULÉ avant l'invitation (une seule fois par profil)
	MaxChecksPerSession: number, -- vérifications d'appartenance demandées par le client (GroupJoined) par session
	CheckCooldownSeconds: number, -- entre deux vérifications demandées par le client
}

export type NotificationsConfig = {
	MessageId: string, -- "" : aucune notification (ni proposition, ni envoi)
	PackageName: string, -- nom du paquet Open Cloud dans ServerScriptService
	StorePrefix: string, -- OrderedDataStore des envois prévus (+ Deployment.DevSuffix en Studio et en test)
	MinAwaySeconds: number, -- jamais d'envoi moins de ce délai après le départ
	MinGapSeconds: number, -- au plus un envoi par période (règle « un message par jour »)
	PollSeconds: number, -- chaque serveur cherche les envois dus à ce rythme
	PollJitterSeconds: number, -- décalage aléatoire (les serveurs ne lisent pas tous en même temps)
	BatchSize: number, -- envois dus lus par passage (GetSortedAsync)
	MaxLateSeconds: number, -- un envoi plus en retard que ça est abandonné (aucun serveur n'a tourné à l'heure)
	BudgetReserve: number, -- requêtes GetAsync laissées aux sauvegardes des joueurs
	DayParam: string, -- nom du paramètre du texte de notification (numéro du cadeau)
	Category: string, -- catégorie d'analyse de la notification (tableau de bord Roblox)
	LaunchData: string, -- donnée lue par Player:GetJoinData() à l'arrivée par la notification
	CloseBudgetSeconds: number, -- temps maximal des écritures à l'arrêt du serveur
}

export type CommunityConfig = {
	Group: GroupConfig,
	Notifications: NotificationsConfig,
}

local Community: CommunityConfig = table.freeze({
	Group = table.freeze({
		GroupId = 0, -- À RENSEIGNER (créateur)
		InviteAfterPlaySeconds = 20 * 60, -- audit A7 : « après 20 min de jeu, une seule fois »
		MaxChecksPerSession = 3,
		CheckCooldownSeconds = 20,
	}),
	Notifications = table.freeze({
		MessageId = "", -- À RENSEIGNER (créateur)
		PackageName = "OpenCloud",
		StorePrefix = "MET_NotifyDue",
		MinAwaySeconds = 4 * 3600,
		MinGapSeconds = 24 * 3600,
		PollSeconds = 300,
		PollJitterSeconds = 60,
		BatchSize = 20,
		MaxLateSeconds = 3 * 86400,
		BudgetReserve = 10,
		DayParam = "day",
		Category = "DailyGiftReady",
		LaunchData = "gift",
		CloseBudgetSeconds = 8,
	}),
})

return Community
