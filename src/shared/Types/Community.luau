--!strict
-- Community (types) : contrats des notifications Roblox (A1), du cadeau du groupe Roblox (A7) et du champ de sauvegarde `reach` (A1, A6, A7) ; audit « revenir, acheter » (docs/reports/audit-revenir-acheter-2026-12-11.md), DEC-148 point 3. Propriétaire : lead-luau-developer.
-- Module PUR. Règles : Utilities/CommunityRules ; réglages : Config/Community ; service : Services/CommunityService ;
-- client : Controllers/CommunityController.
--
-- Champ de sauvegarde `reach` (clé disque `rc`, écrite seulement si un champ n'est pas à sa valeur par défaut) :
-- champ FACULTATIF ajouté SANS changer de schéma (même règle que `onboarding.funnel`) : un serveur plus ancien l'ignore
-- et le perd à sa sauvegarde. Conséquences acceptées : la proposition de notification peut revenir une fois (Roblox ne
-- la remontre pas avant 30 jours), le titre du groupe est redonné au chargement suivant si le joueur est toujours
-- membre (aucune valeur payante), la base du classement de la semaine repart du chargement suivant (le score de la
-- semaine BAISSE, il ne monte jamais).
-- Propriétaires : flags, notifSent -> CommunityService ; week, weekEuros, weekSkiers -> LeaderboardService.

export type ReachData = {
	flags: number, -- bits CommunityRules.Flags (proposition de notification faite, invitation au groupe faite, titre donné)
	notifSent: number, -- os.time() du dernier envoi de notification connu (0 : jamais) : au plus un par 24 h
	week: number, -- semaine du classement de la semaine (LeaderboardRules.WeekIndex) de la base ; 0 : aucune
	weekEuros: number, -- base Wealth (euros entiers gagnés à vie) au premier relevé de la semaine
	weekSkiers: number, -- base Skiers (skieurs accueillis à vie) au premier relevé de la semaine
}

-- Intention de la Remote CommunityAck (client -> serveur, un seul argument de cette liste FERMÉE) :
--   NotifShown       : la fenêtre Roblox « activer les notifications » a été proposée (PromptOptIn appelé)
--   NotifUnavailable : CanPromptOptInAsync a répondu non (moins de 13 ans, déjà activées, vue il y a moins de 30 jours)
--   GroupShown       : la fenêtre Roblox « rejoindre le groupe » a été proposée (PromptJoinAsync appelé)
--   GroupJoined      : PromptJoinAsync a répondu Joined ou AlreadyMember : le SERVEUR revérifie l'appartenance
-- Aucune intention ne donne quoi que ce soit par elle-même : le serveur vérifie l'état et l'appartenance au groupe.
export type AckKind = "NotifShown" | "NotifUnavailable" | "GroupShown" | "GroupJoined"

local ACK_KINDS: { [string]: boolean } =
	table.freeze({ NotifShown = true, NotifUnavailable = true, GroupShown = true, GroupJoined = true })

return table.freeze({
	AckKinds = ACK_KINDS,
})
