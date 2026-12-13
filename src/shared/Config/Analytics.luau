--!strict
-- Analytics (Config) : entonnoirs, événements personnalisés, sources d'argent et budget d'envoi vers AnalyticsService (DEC-107 G). Propriétaire : lead-luau-developer.
-- Aucune valeur de jeu : ces réglages ne changent ni l'argent, ni la progression, ni la sauvegarde (sauf le drapeau
-- de l'entonnoir, Utilities/FunnelRules). Envoi par Services/TelemetryService seulement (serveur).
--
-- Limites Roblox (docs « Event tracking limitations », lues le 2026-12-09) : 120 + 20 × CCU requêtes par minute ;
-- 10 entonnoirs ; 100 étapes par entonnoir ; 100 noms d'événements personnalisés ; 10 monnaies ; 20 types de
-- transaction ; 100 SKU ; 3 champs personnalisés (8 000 combinaisons). Rien n'est envoyé depuis Studio (journal
-- MET_Debug « Analytics » à la place).

export type ShopProduct = string

export type AnalyticsConfig = {
	Enabled: boolean, -- false : aucun appel à AnalyticsService (journal seulement)
	SendInStudio: boolean, -- Roblox n'envoie rien depuis Studio : false (journal seulement)
	Currency: string, -- une seule monnaie
	-- Entonnoir d'arrivée (LogOnboardingFunnelStepEvent) : noms des étapes 1..n, dans l'ordre.
	OnboardingSteps: { string },
	FifthPurchase: number, -- rang de l'achat de l'étape « 5e achat »
	ArrivalCinematicId: string, -- identifiant « déjà vu » de la cinématique d'arrivée (Config/Cinematics.SeenIds)
	-- Fin de la cinématique d'arrivée : événement personnalisé par façon de finir (DEC-107 K : part des joueurs qui la
	-- passent ; au-delà de 40 %, on la raccourcit).
	CinematicEvents: { Finished: string, Skipped: string, Off: string },
	-- Départs précoces (LogCustomEvent, valeur = secondes) : <= EarlySeconds, puis <= LateSeconds.
	Departure: { EarlySeconds: number, LateSeconds: number, EarlyEvent: string, LateEvent: string },
	-- Sources et dépenses d'argent (LogEconomyEvent), regroupées par joueur et par minute.
	FlushSeconds: number,
	MaxEconomyEventsPerFlush: number, -- par joueur ; le reste est regroupé dans le SKU « Other »
	-- Entonnoir boutique (LogFunnelStepEvent, répétable, identifiant de visite).
	ShopFunnelName: string,
	ShopSteps: { string }, -- 1 ouverture, 2 produit vu, 3 achat lancé, 4 achat crédité
	ShopProducts: { ShopProduct }, -- produits que le client peut déclarer « vus » (liste fermée)
	ShopVisitSeconds: number, -- une visite sans activité expire après ce délai
	-- Quota PAR JOUEUR des envois de la boutique déclarés par le client (relecture QA AN-03) : au plus une nouvelle
	-- visite toutes les NewVisitSeconds s (une ouverture plus rapprochée continue la visite en cours), et au plus
	-- EventsPerMinute envois (ouvertures et produits vus) par minute. Le reste est compté (« shopQuota »), jamais envoyé.
	ShopQuota: { NewVisitSeconds: number, EventsPerMinute: number },
	-- Budget d'envoi du serveur (seau à jetons, par minute) : BaseShare + PerPlayer × joueurs présents. L'argent ne
	-- prend jamais les EconomyReserve derniers pour cent, la boutique jamais les ShopReserve derniers pour cent :
	-- l'entonnoir d'arrivée, la fin de la cinématique et les départs gardent toujours leur part (relecture QA AN-03).
	Budget: { BaseShare: number, PerPlayer: number, EconomyReserve: number, ShopReserve: number },
	JournalSize: number, -- lignes gardées pour MET_Debug « Analytics »
	-- A8 (DEC-148 point 3, drapeau Features.GiftAnalytics) : événements personnalisés des cadeaux et des moments de
	-- retour (LogCustomEvent, TelemetryService.Gift ; liste FERMÉE : un nom absent n'est jamais envoyé). Valeur et
	-- champ CustomField01 par événement :
	--   DailyGiftOpened        : numéro du cadeau ouvert ; « First » (1er) ou « Next »
	--   NotifPromptShown       : cadeaux ouverts au moment de la proposition (fenêtre Roblox ouverte)
	--   NotifPromptUnavailable : idem (moins de 13 ans, notifications déjà activées, ou vues il y a moins de 30 jours)
	--   GroupInviteShown       : minutes de jeu cumulées à l'invitation
	--   GroupGiftGiven         : minutes de jeu cumulées ; « Invite » (après l'invitation) ou « Load » (déjà membre)
	--   OfflineReturn          : minutes comptées ; « Full » (caisse pleine) ou « Partial »
	--   ExperimentSeen         : 1 ; « <clé>=<valeur> » (1re lecture d'une clé de test A/B dans la session)
	-- Les notifications envoyées ne sont pas mesurées ici (le joueur est absent) : tableau de bord Roblox des notifications.
	GiftEvents: { string },
}

local Analytics: AnalyticsConfig = table.freeze({
	Enabled = true,
	SendInStudio = false,
	Currency = "Euros",
	OnboardingSteps = table.freeze({
		"Arrivée",
		"Fin de la cinématique",
		"1er achat",
		"5e achat",
		"Léa embauchée",
		"1re remontée",
	}),
	FifthPurchase = 5,
	ArrivalCinematicId = "Arrival",
	CinematicEvents = table.freeze({
		Finished = "ArrivalCinematicFinished",
		Skipped = "ArrivalCinematicSkipped",
		Off = "ArrivalCinematicOff",
	}),
	Departure = table.freeze({
		EarlySeconds = 60,
		LateSeconds = 180,
		EarlyEvent = "LeftUnder60s",
		LateEvent = "Left61To180s",
	}),
	FlushSeconds = 60,
	MaxEconomyEventsPerFlush = 10,
	ShopFunnelName = "RobuxShop",
	ShopSteps = table.freeze({ "Ouverture", "Produit vu", "Achat lancé", "Achat crédité" }),
	-- DEC-107 B (boutique du lancement) : identifiants PROVISOIRES, alignés sur les produits quand ils seront créés.
	ShopProducts = table.freeze({
		"Vip",
		"MoreSpace",
		"Money2x",
		"PackPioneer",
		"Vehicle1",
		"Vehicle2",
		"Vehicle3",
		"Vehicle4",
	}),
	ShopVisitSeconds = 600,
	ShopQuota = table.freeze({ NewVisitSeconds = 30, EventsPerMinute = 12 }),
	Budget = table.freeze({ BaseShare = 20, PerPlayer = 20, EconomyReserve = 0.3, ShopReserve = 0.5 }),
	JournalSize = 200,
	GiftEvents = table.freeze({
		"DailyGiftOpened",
		"NotifPromptShown",
		"NotifPromptUnavailable",
		"GroupInviteShown",
		"GroupGiftGiven",
		"OfflineReturn",
		"ExperimentSeen",
		-- DEC-172 §4 (lot 4) : « Tout acheter » de la station ; valeur = pastilles achetées, champ = raison de l'arrêt.
		"StationBuyAll",
	}),
})

return Analytics
