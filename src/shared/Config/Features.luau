--!strict
-- Features (Config) : interrupteurs des fonctionnalités de l'alpha branchées lot par lot (phase 4). Propriétaire : lead-luau-developer.
-- Lu par les règles pures (Utilities/DomainRules) et les services. Chaque règle accepte aussi le drapeau en paramètre
-- (tests : les deux modes sont vérifiés). Remettre un drapeau à false rend le comportement du prototype (plafonds
-- Limits.MaxSlopes / MaxLifts, 40 visiteurs, forfait unique) ; les objets déjà construits restent sauvegardés et
-- reconstruits (plafonds de reconstruction = plafonds de l'alpha), seule la pose est de nouveau limitée.
--
-- AlphaDomain (lot 2, spec phase 4 §3 A1, DEC-029 point 3) : 2e et 3e piste, télésiège dans le 2e couloir de
-- remontée, forfait domaine (5 € / 8 €), attractivité, 80 visiteurs simulés par vallée.
--
-- Intégration Gemini V2 (lot G1, DEC-089, docs/gemini/PLAN_INTEGRATION_V2.md) : un drapeau par système, ÉTEINT par
-- défaut. Éteint = la Remote du système est refusée "Unavailable" (AlphaGateService), aucune donnée n'est lue ni
-- écrite (les champs v16 gardent leurs valeurs par défaut), Services/PlayEvents compte les événements sans rien
-- en faire. Un drapeau ne s'allume qu'après : le lot du service (G3 à G7), sa relecture QA (argent, sauvegarde,
-- missions, boutique : DEC-071 point 5), une Config NON provisoire (Utilities/LiveChecks) et un Play.
--   Chests       : coffres achetés en euros du jeu, pity, éclats (ChestService, lot G3)
--   Shop         : boutique du jour et album (ShopService, lot G4 ; dépend du catalogue de G3)
--   Quests       : quêtes quotidiennes et hebdomadaires (QuestService, lot G5)
--   Legends      : visiteurs légendaires et Album des légendes (LegendService)
--   Leaderboards : classements mondiaux (LeaderboardService, lot G6)
--   Races        : descentes chronométrées (RaceService, lot G7 ; après les skis du joueur, DEC-089 point 3)
-- Objets à utiliser (DEC-097 point 10 ; parties génériques gardées après le refus de la liste v5, 2026-12-09) :
--   Snowballs    : boules de neige (boule à la main et lance-boules, Services/SnowballService, ECONOMIE_BOUTIQUE_V2
--                  §16.5.6). Éteint : la Remote SnowballThrow est ignorée (refus "Disabled" compté), aucun trajet publié,
--                  l'attribut Player SnowballsOn reste absent (le client ne propose pas le lancer). À allumer après :
--                  textes et écran du réglage (ui-ux), relecture sécurité du QA, Play à 2 joueurs (critères §16.5.6).
-- Lancement (2026-12-09, Studio Director) :
--   Wildlife     : animaux sauvages animés de la planche 163 (Controllers/WildlifeController, client seulement, aucune
--                  Remote ; emplacements Config/Wildlife). Éteint : aucun animal n'est posé. À allumer après un Play
--                  (placement vu dans les 6 vallées, animations, coût nul loin des animaux).
--   Snowmobile   : motoneige que le joueur conduit (DEC-097 points 12 et 14 ; Services/SnowmobileService,
--                  Controllers/SnowmobileController). Éteint : les Remotes Snowmobile* répondent "Unavailable" et
--                  l'attribut Player SnowmobileReady reste faux (le client ne propose rien). Déblocage
--                  (Config/Snowmobile.Unlock, 2026-12-10) : palier 3 ou objet de motoneige possédé (pack Pionnier).
--                  À allumer après : textes et écran de conduite (ui-ux), relecture sécurité du QA, Play à 2 joueurs
--                  (passager). DEC-118 : allumée au lancement (le pack Pionnier la contient).

-- Collection v6 (point 6, docs/ui/SAC_ET_REVELATION.md) :
--   Bag          : sac de 4 ou 5 objets à utiliser (Services/BagService, Controllers/BagController ; Remotes BagUse,
--                  BagAssign). Éteint : les Remotes répondent "Unavailable", l'attribut Player BagOn reste absent (la
--                  barre ne s'affiche pas, aucune touche du sac ne fait rien). À allumer après : Features.Chests (les
--                  objets du sac viennent des coffres), noms des objets (ui-ux), relecture sécurité du QA, Play.

-- Modèles de station (DEC-098, point 6 du Studio Director ; docs/design/MODELES_STATION.md) :
--   StationModels : 10 modèles, décors par emplacements (objets de la Collection et bases), « Décorer pour moi »,
--                  quartiers de renommée (Services/StationModelService ; Remotes BuildKind, ModelAdopt, Decor*).
--                  Éteint : Remotes refusées "Unavailable", aucun état envoyé, aucun décor ni quartier posé ; les
--                  champs v21 (md, mu, dk, dr) restent à leurs valeurs. À allumer après : relecture QA (sauvegarde,
--                  argent), onglets de l'interface (ui-ux), Play (adoption, décor, quartiers, 2 joueurs).

-- Animation (DEC-099, 2026-12-09) :
--   Companions   : compagnons qui suivent leur joueur (Services/CompanionService : attribut Player Companion ;
--                  Controllers/CompanionController : copie locale, Idle / Walk / Run selon la vitesse, détail par
--                  distance). Éteint : aucun attribut, aucun compagnon. Dérogation Studio par joueur : MET_Debug
--                  « CompanionsOn » (FeatureGate, store _DEV). À allumer après : l'équipement d'un compagnon par le menu
--                  de la collection (ui-ux), relecture QA, Play à 2 joueurs (compagnon de l'autre joueur visible).

-- Coffres v7 et soirs (2026-12-09, DEC-100, DEC-101, DEC-105 ; docs/design/COFFRES_V7.md, docs/design/SOIREES.md) :
--   ItemsV7      : nouveaux objets du catalogue v7 : aurore (SkyAurora), potions (chocolat, thermos, affiche), radio,
--                  pourboires, chance de variantes (Services/LuckService, ItemsV7Service, TipService,
--                  CustomerSpend). Éteint : aucun effet, aucune charge dépensée, recette inchangée ; le catalogue et la
--                  sauvegarde v23 / v24 restent actifs (ils ne dépendent d'aucun drapeau). Dérogation Studio : MET_Debug
--                  « ItemsV7On ». À allumer après : relecture QA (argent, sauvegarde), textes (ui-ux), Play à 2 joueurs.
--   Evenings     : soirs orangés et violets (Services/EveningService, Controllers/EveningSkyController). Éteint : aucun
--                  attribut de soir, aucun bonus, ciel inchangé. Dérogation Studio : MET_Debug « EveningsOn » (le ciel
--                  du serveur passe en soir pour tous ; les bonus seulement pour le joueur qui a la dérogation).
--                  À allumer après : relecture QA (argent), bandeau et icône du HUD (ui-ux), Play.

-- Boutique Robux du lancement (DEC-101, DEC-107, DEC-118 ; Config/Monetization) :
--   RobuxShop    : pack « Pionnier » (produit de développeur, une fois, 24 h réelles depuis le carnet), pass VIP, pass
--                  ×2 argent (Services/RobuxShopService, RobuxPasses ; Controllers/RobuxShopController). Éteint : la
--                  Remote RobuxShopBuy répond "Unavailable", ProcessReceipt n'accorde rien (NotProcessedYet : Roblox
--                  renverra le reçu quand le drapeau sera allumé), aucun effet (ni ×2, ni VIP, ni pack), aucune écriture.
--                  Dérogation Studio : MET_Debug « RobuxShopOn ». À allumer après : création des produits par le Studio
--                  (accord du créateur), écran de l'ui-ux, relecture QA (argent, sauvegarde, achats), Play.

-- Monde vivant (lot Lead 2, 2026-12-10, validé par le créateur pour la sortie ; DEC-103) : effets CLIENT seulement,
-- aucune Remote, rien de sauvegardé (Config/SnowLife, Utilities/SnowLifeRules). Éteint : le contrôleur ne démarre pas.
--   Footprints   : traces de pas et sillons de skis qui restent 20 à 30 s dans la neige (Controllers/FootprintController).
--   TreeSnow     : neige qui tombe d'un sapin frôlé (Controllers/TreeSnowController).
--   ChimneySmoke : fumée des cheminées du refuge, du chalet du lac et des bâtiments de la station
--                  (Controllers/ChimneySmokeController).
-- Monde vivant 2 (lot Lead, 2026-12-10, approuvé par le créateur ; DEC-103) : CLIENT seulement, aucune Remote.
--   Chamois      : groupe de 4 chamois sur leur crête dans la vallée du joueur : broutent, alerte à 35 studs, fuite à
--                  18 studs ou si le joueur court, retour ~60 s plus tard (Controllers/ChamoisController, Config/Chamois).
--   KidPass      : enfant qui court RAREMENT vers le joueur (au plus une fois toutes les 10 à 15 min, jamais dans les
--                  10 premières minutes) pour lui montrer son forfait (Controllers/KidPassController, Config/KidPass).

-- Nouveau début (DEC-137, DEC-139 ; docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md, lot 0) :
--   NewStart     : axe droit (navette, arche, place, café, buvette, guichet, téléski), arche à une plaque skieurs,
--                  « plaque = poser puis flèche », effets « +N ». Lu par Utilities/NewStartLayout.IsOn (lot 1 branché : positions
--                  de Config/NewStart, zones Lift, ligne fixe, navette affichée, skieurs de l'ouverture à Welcome1,
--                  client du café, skieurs équipés avant la location, cinématique au 2e client après le café). Éteint :
--                  rien ne change. En Studio, MET_Debug « NewStart true|false » l'allume ou l'éteint pour UNE session
--                  (attribut, jamais sauvegardé). ALLUMÉ le 2026-12-11 (lots 1 à 4 et 11 branchés, cinématique à la
--                  réparation DEC-145, chocard retiré DEC-157, file des nouveautés DEC-158) pour le test du créateur sur
--                  une partie neuve ; restent : relecture QA (argent, sauvegarde), migration des anciens profils (lot 13).

-- Audit « revenir, acheter » (DEC-148 point 3, oui du créateur à A1-A8 avant la sortie ; Lead, 2026-12-11) :
--   Notifications     : A1, « Me prévenir quand mon cadeau est prêt » proposé UNE fois juste après le 1er cadeau du
--                       jour, puis au plus une notification Roblox par 24 h quand le cadeau est prêt
--                       (Services/CommunityService, Controllers/CommunityController, Config/Community). Inerte tant que
--                       Community.Notifications.MessageId est vide et que le paquet Open Cloud n'est pas posé.
--   GroupGift         : A7, invitation douce au groupe Roblox après 20 min de jeu (une fois), titre « Habitant de la
--                       vallée » donné une fois aux membres (vérifié par le serveur). Inerte tant que
--                       Community.Group.GroupId vaut 0.
--   WeeklyLeaderboard : A6, classement de la semaine (Wealth, Skiers) à côté du classement à vie, remis à zéro le
--                       samedi (Config/Leaderboards.Weekly). Ne fait rien tant que Leaderboards est éteint.
--   OfflineBox        : A3, caisse hors ligne visible : ligne de la carte « Bon retour » et petit message à
--                       l'ouverture du menu Roblox (« Ta caisse sera pleine dans 3 h »). Affichage seulement.
--   GiftAnalytics     : A8, événements d'analyse des cadeaux et du parcours d'achat (TelemetryService.Gift ; rien
--                       n'est envoyé depuis Studio).
--   Experiments       : A8, lecture des tests A/B par ConfigService (Services/ExperimentService, Config/Experiments).
--                       ÉTEINT : toujours la valeur de repli ; aucune clé n'est encore branchée dans le jeu.

-- Nouvelle boucle du début (accord du créateur du 2026-12-17, lot 1 ; Config/HandsOnStart, PROVISOIRE) :
--   HandsOnStart : un client seul arrive au guichet, coup de tampon (25 €), paire de skis prise au râtelier et donnée
--                  (35 €), départ vers la piste (Services/HandsOnService, Utilities/HandsOnRules,
--                  Controllers/HandsOnController). Allumé pour un joueur : encaissement automatique du guichet et
--                  plaques du Réveil inactifs pour lui (rien n'est supprimé). ÉTEINT : strictement rien ne change.
--                  Dérogation Studio par joueur et par session : MET_Debug « HandsOnStart true|false » (FeatureGate,
--                  store _DEV). À allumer après : les lots suivants, relecture QA (argent), valeurs recalées, Play.

export type FeaturesConfig = {
	AlphaDomain: boolean,
	Chests: boolean,
	Shop: boolean,
	Quests: boolean,
	Legends: boolean,
	Leaderboards: boolean,
	Races: boolean,
	Snowballs: boolean,
	Wildlife: boolean,
	Snowmobile: boolean,
	Bag: boolean,
	StationModels: boolean,
	Companions: boolean,
	ItemsV7: boolean,
	Evenings: boolean,
	RobuxShop: boolean,
	Footprints: boolean,
	TreeSnow: boolean,
	ChimneySmoke: boolean,
	Chamois: boolean,
	KidPass: boolean,
	NewStart: boolean,
	LaunchPool: boolean,
	Notifications: boolean,
	GroupGift: boolean,
	WeeklyLeaderboard: boolean,
	OfflineBox: boolean,
	GiftAnalytics: boolean,
	Experiments: boolean,
	InviteFriend: boolean,
	BuildingColors: boolean,
	MultiplicativeBuys: boolean,
	FinalLooks: boolean,
	HandsOnStart: boolean,
	ChestStories: boolean,
	PartyMoment: boolean,
	LeaBreak: boolean,
	ObjectivesBook: boolean,
}

local Features: FeaturesConfig = table.freeze({
	AlphaDomain = true,
	Chests = true, -- 2026-12-10 : allumé pour la soirée de test (créateur : « Je voudrais faire un test »), DEC-123
	Shop = false,
	Quests = true, -- 2026-12-11 : allumé (créateur, revue de la carte des 6 heures : « OUI quêtes du jour au lancement »)
	Legends = false,
	Leaderboards = false,
	Races = false,
	Snowballs = false,
	Wildlife = true,
	-- 2026-12-11 : ALLUMÉ, exception du créateur à DEC-161 (la motoneige sort : véhicule de base au palier 3, ou tout
	-- de suite avec le pack Pionnier ou un habillage gagné, Config/Snowmobile.Unlock). Play du Studio Director à faire.
	Snowmobile = true,
	Bag = false,
	-- 2026-12-11 : ALLUMÉ, DEC-161 (suite) point 3 : 8 objets posés de la liste de lancement (lanterne d'arche, banc,
	-- transat, parasol, bonhomme skieur, igloo lanterne, carrousel, statue). Play du Studio Director à faire.
	StationModels = true,
	Companions = false,
	ItemsV7 = false,
	Evenings = true, -- 2026-12-11 : allumé (créateur, revue de la carte des 6 heures : « OUI soirées »)
	RobuxShop = false,
	Footprints = true, -- 2026-12-10 : lot « monde vivant » validé par le créateur pour la sortie (Play à faire)
	TreeSnow = true,
	ChimneySmoke = true,
	Chamois = true, -- 2026-12-10 : monde vivant 2 approuvé par le créateur (Play à faire ; animations pas encore publiées)
	KidPass = true,
	-- 2026-12-11 (soir, Studio Director) : ALLUMÉ par défaut pour le test du créateur sur une partie neuve (lots 1 à 4 et
	-- 11, file des nouveautés, guides vus, liste de lancement ; chocard retiré du début, DEC-157). Studio : MET_Debug
	-- « NewStart false » rend l'ancien début pour la session. Remettre à false rend exactement l'ancien début.
	NewStart = true,
	-- DEC-156 puis DEC-161 (2026-12-11, créateur) : liste de lancement (Config/Catalog.LaunchPool, Utilities/LaunchPool) :
	-- seuls ses 44 objets sont tirés ; les autres sont « à venir » (gardés par qui les possède). Éteint (mise à jour
	-- « trésors ») : tout Items redevient tirable (EconomyShop.ItemsPerRarity à revoir : LiveChecks le contrôle).
	LaunchPool = true,
	-- 2026-12-11 (DEC-148, A1-A8) : allumés mais inertes tant que le créateur n'a pas renseigné Config/Community.
	Notifications = false, -- 2026-12-11 Studio Director : éteint jusqu'au Play de vérification (QA P1)
	GroupGift = false, -- 2026-12-11 Studio Director : éteint jusqu'au Play de vérification (QA P1)
	WeeklyLeaderboard = false, -- DEC-161 point 5 : après la sortie (éteint explicitement, même si Leaderboards s'allume)
	OfflineBox = false, -- 2026-12-11 Studio Director : éteint jusqu'au Play de vérification (QA P1)
	GiftAnalytics = false, -- 2026-12-11 Studio Director : éteint jusqu'au Play de vérification (QA P1)
	Experiments = false, -- tests A/B : éteints par défaut (demande du Studio Director)
	-- DEC-161 point 5 et (suite) point 4 : « inviter un ami » GARDÉ pour la sortie, avec le bonus « jouer à deux »
	-- (1 coffre Commun par jour pour les deux, jamais exigé pour jouer, D1). AUCUN code encore : éteint jusqu'à ce que
	-- le bouton (fenêtre Roblox d'invitation) et le bonus soient codés, relus (argent, sauvegarde) et vus en Play.
	InviteFriend = false,
	-- DEC-166 (créateur, 2026-12-12) : choix des couleurs des bâtiments DÉSACTIVÉ sur tous les bâtiments, code gardé.
	-- Éteint : la ligne « Couleurs » du menu Améliorer, l'aide « R3 : Couleurs » de la construction et le nuancier
	-- (UI/PaletteScreen.Open refuse) disparaissent côté client. Les couleurs déjà choisies par d'anciens profils restent
	-- appliquées (le serveur relit `colors` à chaque création de modèle, rien n'est effacé). true rend l'ancien menu.
	BuildingColors = false,
	-- DEC-172 / DEC-173 (lot 1 de docs/design/BRANCHEMENT_DEC172.md, 2026-12-13) : achats qui multiplient la recette
	-- (Utilities/MultRules, Config/EconomyMult). Éteint : économie d'avant, au centime près (MultPrices.Enabled).
	-- ALLUMÉ le 2026-12-14 (DEC-178, demande du Studio Director pour le test du soir), après les lots 2 à 5, la relecture QA
	-- (argent) et un Play (carnet -> palier 1 x1,5608, pose du télésiège 129 000) ; sur le place publié : accord du créateur.
	MultiplicativeBuys = true,
	-- DEC-185 (liste de nuit du 2026-12-15, validée par le créateur) : plus de beauté à acheter. Allumé : chaque bâtiment
	-- et chaque remontée a DIRECTEMENT son aspect final (LookRules.Version = MaxVersion), aucune plaque d'apparence n'est
	-- proposée ni vendue, la beauté disparaît de l'écran (carte d'accueil, bannières de palier, colonne de Ma station,
	-- points du catalogue). Les achats d'apparence déjà faits restent sauvegardés ; rien n'est effacé. false : DEC-056.
	FinalLooks = true,
	-- 2026-12-17 : nouvelle boucle du début, lot 1 (un client seul). ALLUMÉ le
	-- 2026-12-18 (accord du créateur) pour les PARTIES NEUVES seulement (PlayerData.handsOnBorn, Services/FeatureGate) :
	-- une partie d'avant garde l'ancien début. Studio, partie d'avant : MET_Debug « HandsOnStart true ».
	HandsOnStart = true,
	-- 2026-12-18 (nuit) : scénarios validés par le créateur (SCENARIO_MYTHIQUE_DIVIN), ÉTEINTS jusqu'à ce qu'il les ait
	-- vus en vidéo puis en Play. Essai Studio sans les allumer : MET_DebugArena « Mythic:story » ou « Divine:story ».
	-- ALLUMÉ le 2026-12-19 (oui du créateur) pour la version de test.
	ChestStories = true,
	-- 2026-12-18 (nuit) : moment Fête ×2 validé sur papier (SCENARIO_FETE_X2), ÉTEINT jusqu'à ce que le créateur l'ait vu.
	-- L'argent est le même dans les deux cas. Essai Studio : attribut MET_DebugParty = true sur le joueur.
	-- ALLUMÉ le 2026-12-19 (oui du créateur) pour la version de test.
	PartyMoment = true,
	-- 2026-12-19 : pause café de Léa (Config/LeaBreak), dans la boucle du début seulement. ALLUMÉE le 2026-12-19, bonus de
	-- 75 € (oui du créateur).
	LeaBreak = true,
	-- 2026-12-17 : menus Objectifs (chapitres + quêtes du jour) et Ma station (chiffres un par un), maquettes validées
	-- par le créateur (4 « oui »). ALLUMÉ le 2026-12-19 (plan validé par le créateur) pour les PARTIES NEUVES
	-- seulement (Services/FeatureGate) : chapitre 1 jusqu'à Léa (Config/StartGoals) ; Studio : MET_Debug
	-- « ObjectivesBook true ». Éteint : récompenses de chapitre refusées, quêtes du jour comme avant (sans argent).
	ObjectivesBook = true,
})

return Features
