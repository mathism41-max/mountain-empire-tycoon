--!strict
-- Network : catalogue unique des Remotes (nom, type, sens, limite de débit, charge utile). Propriétaire : lead-luau-developer.
-- Toute Remote du jeu DOIT être déclarée ici ; Net.luau refuse tout nom absent du catalogue.
-- Toute nouvelle entrée passe par la relecture sécurité (checklist du QA). docs/TechnicalArchitecture.md §4.

export type RemoteKind = "RemoteEvent" | "UnreliableRemoteEvent" | "RemoteFunction"

-- Seau à jetons : `capacity` appels en rafale, rechargé de `refillPerSecond` jetons par seconde.
export type RateLimit = {
	capacity: number,
	refillPerSecond: number,
}

export type RemoteSpec = {
	kind: RemoteKind,
	-- Sens autorisé : "ToServer" (intention client), "ToClient" (réplication serveur) ou "Both".
	direction: "ToServer" | "ToClient" | "Both",
	rateLimit: RateLimit?, -- obligatoire si direction ~= "ToClient"
	description: string,
}

export type Catalog = { [string]: RemoteSpec }

-- Noms des Remotes déclarées (évite les fautes de frappe : Net.FireClient(Network.Names.ActionResult, ...)).
export type RemoteName =
	"ActionResult"
	| "BuildPlace"
	| "BuildRemove"
	| "SlopePlace"
	| "SlopeRemove"
	| "LiftPlace"
	| "LiftRemove"
	| "BuildUpgrade"
	| "VisitorState"
	| "SettingsSave"
	| "CinematicSeen"
	| "HintsReplay"
	| "BuildPaint"
	| "GroomerStart"
	| "GroomerDrive"
	| "GroomerExit"
	| "AdminCommand"
	| "HeritageRepair"
	| "HeritageClear"
	| "HeritageBolt"
	| "StoryEvent"
	| "StaffHire"
	| "StaffFire"
	| "StaffTrain"
	| "DomainPurchase"
	| "ChaletBuy"
	| "ChaletPlace"
	| "ChaletRemove"
	| "SpawnChoose"
	| "DecorStore"
	| "DecorRestore"
	| "CosmeticApply"
	| "ChestOpen"
	| "ShardCraft"
	| "SoloPlay"
	| "PublicJoin"
	| "VisitTeleport"
	| "StationLike"
	| "CollabGrant"
	| "CollabRespond"
	| "CollabRevoke"
	| "Notice"
	| "PulseState"
	| "PadBuy"
	| "StepBuy"
	| "StepBuyAll"
	| "StationBuyAll"
	| "PostHire"
	| "PostTrain"
	| "CounterServe"
	| "HandsOnShape"
	| "SkillUnlock"
	| "SkillRespec"
	| "MasteryBuy"
	| "BoostActivate"
	| "DailyGiftOpen"
	| "LegacyWear"
	| "SignatureUse"
	| "ProgressEvent"
	| "BuildAtSpot"
	| "BuildMove"
	| "SprintSet"
	| "EarlySpeedSet"
	| "SkisWear"
	| "SkisGift"
	| "SummitBuy"
	| "SummitTravel"
	| "SummitMove"
	| "SummitParty"
	| "VillageMove"
	| "ChaletStyle"
	| "ChestBuy"
	| "ChestOpenKind"
	| "ShopBuy"
	| "AlbumCollect"
	| "QuestCollect"
	| "ChapterCollect"
	| "RaceCancel"
	| "ShopFunnel"
	| "ShopShowcase"
	| "LeaderboardUpdate"
	| "SnowballThrow"
	| "SnowballBusy"
	| "SnowballFlight"
	| "VisitorReply"
	| "SnowmobileStart"
	| "SnowmobileDrive"
	| "SnowmobileExit"
	| "SnowmobileBoard"
	| "SnowmobileSeat"
	| "SnowmobileAbility"
	| "SnowmobileSkinEquip"
	| "ChairRide"
	| "BagUse"
	| "BagAssign"
	| "ServerAnnounce"
	| "ChestResult"
	| "ChestState"
	| "RarityBeam"
	-- Chances par objet (CHANCES_PAR_OBJET.md ; Services/ChestService, Utilities/ChestOddsRules) :
	| "ChestOddsRequest"
	| "ChestSceneDone"
	| "ChestOdds"
	| "ConsumableUse"
	-- Modèles de station (DEC-098, StationModelService ; "Unavailable" tant que Features.StationModels est éteint) :
	| "BuildKind"
	| "ModelAdopt"
	| "DecorSet"
	| "DecorClear"
	| "DecorAuto"
	| "DecorAutoPreview"
	| "ModelsState"
	-- Boutique Robux du lancement (DEC-118, Services/RobuxShopService ; "Unavailable" tant que Features.RobuxShop est éteint) :
	| "RobuxShopBuy"
	| "RobuxShopEvent"
	| "CommunityAck"
	| "GuideSeen"

-- Limite par défaut appliquée si une Remote ToServer/Both n'en déclare pas (ne devrait pas arriver).
local DEFAULT_RATE_LIMIT: RateLimit = table.freeze({ capacity = 10, refillPerSecond = 5 })

-- Catalogue du prototype D3, jalon 4 : ActionResult (ToClient) ; BuildPlace, BuildRemove (jalon 3) ; SlopePlace,
-- SlopeRemove, LiftPlace, LiftRemove (jalon 4) (ToServer).
-- - TutorialAdvance (jalon 1) est SUPPRIMÉE : les objectifs sont validés uniquement par le serveur
--   (ObjectiveService.Complete) ; aucune Remote ne permet au client de réclamer une prime ni de créditer
--   (GDD §8 critère 16).
-- - BuildPlace / BuildRemove : INTENTIONS seulement (genre, position locale 2D, cran de rotation ; identifiant).
--   Aucun prix, aucune hauteur, aucun résultat n'est accepté du client : ConstructionService recalcule tout.
-- - SlopePlace / SlopeRemove / LiftPlace / LiftRemove (jalon 4) : INTENTIONS seulement (points de contrôle locaux,
--   2 gares locales ; identifiant). Longueur, hauteurs, pentes, couleur, prix et pylônes sont recalculés par
--   SlopeService / LiftService. (L'ancien nom prévu « SlopeCommit » est remplacé par SlopePlace.)
-- Jalon 5 : BuildUpgrade (ToServer) et VisitorState (ToClient, UnreliableRemoteEvent).
-- - BuildUpgrade : INTENTION seulement (identifiant d'un objet de SA station : location, café ou téléski). Niveau
--   suivant, prix (Config/Economy Level2Cost) et remboursement sont décidés par le serveur.
-- - VisitorState : affichage seulement (figurants, bulles, pièces) ; l'argent est crédité côté serveur par
--   VisitorService -> EconomyService.Credit("Customer") et répliqué par l'attribut Cents.
-- Phase 2 : SettingsSave (ToServer). Réglages du joueur (écran Paramètres, docs/ui/SETTINGS_SPEC.md §6) : affichage,
-- son, contrôles, confort SEULEMENT. Validés par SettingsRules.Validate (table complète, aucun champ inconnu,
-- types, bornes, énumérations) et enregistrés tels quels par SettingsService ; aucun effet sur la simulation,
-- l'économie ni la construction. Lecture au chargement : attribut Player "Settings" (ClientContract), pas de Remote.
-- Phase 3 : CinematicSeen (ToServer). Indicateur « déjà vu » d'une cinématique (D12) : identifiant de
-- Config/Cinematics.SeenIds seulement (CinematicRules.IsSeenId), enregistré une fois par CinematicService ; aucun effet
-- sur la simulation, l'économie ni la construction. Lecture : attribut Player "CinematicsSeen", pas de réponse.
-- Phase 3, tranche B (GDD v1.3 §10.2, §10.4) : BuildPlace accepte un 5e argument optionnel `fineRot` (degrés ajoutés
-- au cran, entier 0..Limits.FineRotationMax) ; BuildPaint, GroomerStart, GroomerDrive, GroomerExit (ToServer). Toutes
-- portent des INTENTIONS : couleurs = indices de la palette (gratuit, refus hors palette) ; conduite = « j'appuie /
-- je lâche » + décalage latéral visuel. Vitesse, position, tronçons damés, beauté : décidés par le serveur seulement.
-- Vestiges d'Émile et histoire (D13, DEC-030, DEC-031, GDD v1.4 §11) : HeritageRepair, HeritageClear (ToServer) et
-- StoryEvent (ToClient). Les deux intentions ne portent QUE l'identifiant d'un vestige du catalogue Config/Heritage
-- (HeritageRules.IsValidRequest : un seul argument, chaîne connue) : position, prix (Config/Economy.Heritage), portée,
-- état et chapitre sont décidés par HeritageService. Dégager ne débite ni ne crédite jamais rien. StoryEvent :
-- affichage seulement (mission ouverte / réussie, trouvaille) ; les trouvailles sont tirées et créditées par le serveur
-- (StoryService), aucune Remote ne permet d'en réclamer une. La mission 1.3 se termine sur l'accusé « FirstGlow » de
-- la Remote existante CinematicSeen, seulement pendant qu'elle est ouverte (StoryRules.AckTarget).
local REMOTES: Catalog = {
	-- Serveur -> client : résultat d'une intention (au plus un par intention). Charge : ClientContract.ActionResult.
	-- Un FireServer client sur cette Remote est ignoré et compté (Net, rejet "direction").
	ActionResult = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultat d'une intention (ClientContract.ActionResult)",
	},
	-- Client -> serveur : (kind: BuildingKind, x: number, z: number, rot: entier 0..23, fineRot: entier 0..14 ?).
	-- x, z : repère LOCAL de la vallée du joueur, finis, |v| <= Limits.CoordinateLimit. fineRot (phase 3, tranche B,
	-- optionnel, absent = 0) : degrés ajoutés au cran (orientation au degré). Réponse : ActionResult.
	BuildPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : poser un bâtiment (genre, x, z locaux, cran de rotation)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) d'un bâtiment de SA station. Réponse : ActionResult.
	BuildRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : démolir un de ses bâtiments (identifiant)",
	},
	-- Client -> serveur : (points: { number }) tableau PLAT { x1, z1, x2, z2, ... } de 2 x (Economy.Slope.MinPoints
	-- .. MaxPoints) nombres finis, |v| <= Limits.CoordinateLimit, repère LOCAL, du départ (haut) à l'arrivée (bas).
	-- Débit bas : un tracé est une action rare (le client vérifie d'abord l'aperçu). Réponse : ActionResult.
	SlopePlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : tracer la piste (points de contrôle locaux)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) de SA piste. Réponse : ActionResult (remboursement).
	SlopeRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : démolir sa piste (identifiant)",
	},
	-- Client -> serveur : (bx, bz, tx, tz [, kind]) ; kind : "TBar" (défaut) | "Chair", Guard.OneOf(Station.LiftKinds).
	-- Les 4 nombres sont toujours validés (finis, |v| <= CoordinateLimit, repère LOCAL) mais IGNORÉS depuis B6 (DEC-051,
	-- ligne unique) : le serveur pose sur la ligne du genre (LiftService lineFor : EmileTBar, EmileChair) ; un ancien
	-- client reste compatible. Réponse : ActionResult.
	LiftPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : poser une remontée (2 gares locales, genre optionnel TBar | Chair)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) de SON téléski. Réponse : ActionResult (remboursement).
	LiftRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : démolir son téléski (identifiant)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) d'un objet de SA station (location, café, téléski) à
	-- améliorer au niveau suivant. Action rare et payante : débit bas. Réponse : ActionResult (cost, level).
	BuildUpgrade = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : améliorer un de ses objets (identifiant)",
	},
	-- Serveur -> client : instantané compact (buffer, Utilities/VisitorCodec) des visiteurs de la vallée où se
	-- trouve le personnage du joueur, au plus 1 par seconde et par joueur (environ 13 + 6 x visiteurs octets).
	-- Non fiable : un instantané perdu est remplacé par le suivant (cosmétique). Un FireServer client est ignoré.
	VisitorState = {
		kind = "UnreliableRemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : visiteurs de la vallée regardée (figurants, bulles, pièces)",
	},
	-- Client -> serveur : (settings: Types/Settings.Settings) table COMPLÈTE, forme lisible. Au plus une fois toutes
	-- les 5 s par joueur (seau de 1 jeton, recharge 0,2 / s) ; le client envoie au plus toutes les 6 s (marge de
	-- gigue réseau). Pas de réponse : l'attribut Player "Settings" est mis à jour après acceptation.
	SettingsSave = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : enregistrer ses réglages (affichage, son, contrôles ; sans effet de jeu)",
	},
	-- Client -> serveur : (id: string) d'une cinématique jouée, passée ou désactivée (Config/Cinematics.SeenIds, ex.
	-- "Arrival"). Rare : seau de 2 jetons rechargé de 0,1 / s. Déjà vue : rien n'est écrit. Pas de réponse.
	-- DEC-107 G / K : 2e argument FACULTATIF, façon de finir : "Finished" | "Skipped" | "Off" (Utilities/FunnelRules.Ending).
	-- Mesure seulement (TelemetryService : part des joueurs qui passent l'arrivée) ; aucun autre effet.
	CinematicSeen = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.1 }),
		description = "Client -> serveur : cinématique vue (indicateur « déjà vu », sans effet de jeu)",
	},
	-- Client -> serveur : AUCUN argument. Paramètres > Aides > « Revoir les aides » (DEC-108) : CinematicService oublie
	-- les seuls identifiants des aides du projecteur (Utilities/SpotlightRules.Notions) dans le « déjà vu » ; arrivée,
	-- réparation, histoire et Onboarding gardés. Aucun effet sur la simulation, l'économie ni la construction.
	-- 1 jeton rechargé de 1 / 30 s. Pas de réponse : l'attribut Player "CinematicsSeen" est republié.
	HintsReplay = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 1 / 30 }),
		description = "Client -> serveur : revoir les aides du projecteur (oublie leur « déjà vu », sans effet de jeu)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId, c1, c2, c3: entiers 0..#Config/Customization.Palette) d'un
	-- objet recolorable de SA station (bâtiment ou téléski). Gratuit ; hors palette = rejet silencieux (Net,
	-- "invalid"). Réponse : ActionResult (kind, colors).
	BuildPaint = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 2 }),
		description = "Client -> serveur : changer les 3 couleurs d'un de ses objets (indices de palette)",
	},
	-- Client -> serveur : () « Damer la piste » (une pression, depuis le garage ou le panneau de la station). Le
	-- serveur vérifie garage, piste valide, personnage ; réponse : ActionResult. Rare : seau de 2, recharge 0,5 / s.
	GroomerStart = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : monter dans sa dameuse et damer sa piste",
	},
	-- Client -> serveur : (throttle: boolean, lateral: nombre -1..1). Envoyé au changement et toutes les 0,2 s tant que
	-- l'accélérateur est maintenu (GroomerRules.ResendSeconds) ; une intention tient l'accélérateur au plus 0,5 s.
	-- Vitesse et progression décidées par le serveur (horloge serveur, 6 m/s au plus). Pas de réponse.
	GroomerDrive = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 12, refillPerSecond = 8 }),
		description = "Client -> serveur : accélérateur de la dameuse (appuyé / relâché) et décalage latéral visuel",
	},
	-- Client -> serveur : () quitter la dameuse (Rond) : retour au garage, les tronçons damés restent. Réponse :
	-- ActionResult (progress, completed).
	GroomerExit = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 1 }),
		description = "Client -> serveur : quitter la dameuse",
	},
	-- 2026-12-08 : mini menu admin du créateur (AdminService : UserId vérifié par le serveur ; autres joueurs ignorés).
	-- (command: "Speed" | "Night" | "Party" | "Mission", Utilities/AdminRules) : vitesse x2 à pied, passer à la nuit / au
	-- jour, Fête tout de suite, mission ouverte validée. "Party" et "Mission" : Studio et places de test seulement (m5).
	AdminCommand = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : commande du menu admin (créateur seulement)",
	},
	-- Client -> serveur : (id: string) d'un vestige réparable de SA vallée (Config/Heritage : la vieille buvette). Le
	-- serveur pose le café niv. 1 à la place fixe, au prix Config/Economy.Heritage (contrôles de ConstructionService).
	-- Action rare et payante. Réponse : ActionResult (action "HeritageRepair", kind = id, cost, objectId).
	HeritageRepair = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : réparer un vestige d'Émile de sa vallée (identifiant)",
	},
	-- Client -> serveur : (id: string) d'un vestige dégageable de SA vallée. Gratuit, remboursé 0 €, irréversible.
	-- Réponse : ActionResult (action "HeritageClear", kind = id).
	HeritageClear = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : dégager un vestige d'Émile de sa vallée (identifiant)",
	},
	-- U1 (DEC-110 technique 1) : client -> serveur, AUCUN argument (Utilities/HeritageBoltRules.ValidBoltArgs) : « j'ai
	-- serré le dernier boulon » (maintien du grand bouton fini). Services/HeritageCinematic.Repair : profil chargé,
	-- réparation EN ATTENTE (plaque TBar6 payée, « Heritage » pas encore vu : HeritageLiftRules.RepairPending), SA vallée
	-- occupée, pas déjà en cours. Aucun argent ni prix : la plaque est déjà payée ; l'effet est le téléski restauré
	-- (décor), « Heritage » vu et sauvegardé, puis la cinématique. Très rare : seau de 1 jeton rechargé de 0,2 / s.
	-- Pas de réponse ActionResult : l'attribut Player HeritageBoltPending retombe, puis ProgressEvent « HeritageRepaired ».
	HeritageBolt = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : dernier boulon du téléski de Steve serré (intention sans argument)",
	},
	-- Serveur -> client : événement d'histoire (Types/Story.StoryEvent) : mission ouverte, mission réussie et sa
	-- trouvaille. Affichage seulement ; l'état durable est dans les attributs StoryMissions / StoryFinds.
	StoryEvent = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : mission ouverte ou réussie, trouvaille d'Émile (Types/Story.StoryEvent)",
	},
	-- ===== Alpha (phase 4, lot 1 : DEC-035) =====
	-- Intentions seulement (R3) ; schéma des arguments : Utilities/AlphaRequests (validateurs Guard, nombre exact
	-- d'arguments). Tant que le lot d'une fonctionnalité n'est pas branché, Services/AlphaGateService répond
	-- ActionResult { ok = false, error = "Unavailable" } sans rien modifier. AUCUNE Remote pour les primes, les gains hors
	-- ligne, la récompense de retour, les découvertes ni les notes du Guide (décisions serveur seulement).
	-- Client -> serveur : (role: "SnowGroomer" | "Waiter" | "Cashier") embaucher (lot 4). Gratuit ; salaire prélevé par le serveur.
	StaffHire = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : embaucher un employé (rôle)",
	},
	-- Client -> serveur : (role) renvoyer, gratuit, formation gardée (lot 4).
	StaffFire = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : renvoyer un employé (rôle)",
	},
	-- Client -> serveur : (role) former au grade suivant, prix Config/EconomyAlpha.Staff.TrainCost (lot 4).
	StaffTrain = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : former un employé (rôle)",
	},
	-- Client -> serveur : (item: "NightLights") achat unique pour le domaine, prix serveur (lot 3).
	DomainPurchase = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : acheter l'éclairage nocturne des pistes",
	},
	-- Client -> serveur : () acheter la cabane (2 400 €, 1 étoile, une seule fois) (lot 6).
	ChaletBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : acheter sa cabane dans les arbres",
	},
	-- Client -> serveur : (item: id du catalogue de mobilier, x, y, z: locaux à la cabane, |v| <= Limits.ChaletCoordinateLimit, rot: 0..23) (lot 6). Propriétaire seulement.
	ChaletPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : poser un objet dans sa cabane",
	},
	-- Client -> serveur : (id: entier 1..MaxId) d'un objet intérieur de SA cabane (lot 6).
	ChaletRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : retirer un objet de sa cabane",
	},
	-- Client -> serveur : (choice: "Base" | "Chalet") point d'apparition (lot 6).
	SpawnChoose = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.2 }),
		description = "Client -> serveur : choisir son point d'apparition",
	},
	-- Client -> serveur : (id: entier) d'une décoration de SA station rangée dans le coffre de la cabane, prix payé conservé (lot 6).
	DecorStore = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : ranger une décoration dans le coffre de la cabane",
	},
	-- Client -> serveur : (slot: 1..SchemaMaxStoredDecor, x, z: locaux, rot: 0..23, fineRot: 0..14 ?) repose gratuite (lot 6).
	DecorRestore = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : reposer une décoration rangée",
	},
	-- Client -> serveur : (objectId: entier, variant: id possédé ou "") apparence d'un objet de SA station, sans effet de jeu (lot 6).
	CosmeticApply = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : appliquer une variante de collection à un objet",
	},
	-- Client -> serveur : () ouvrir un coffre en stock ; tirage serveur AVANT l'animation, résultat par Notice (lot 6).
	ChestOpen = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : ouvrir un coffre gagné en jouant",
	},
	-- Client -> serveur : (itemId: id du catalogue) atelier : objet manquant contre des éclats (lot 6). Aucun achat.
	ShardCraft = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : obtenir un objet manquant contre des éclats",
	},
	-- Client -> serveur : () « Jouer seul » : sauvegarde, libération du verrou, téléportation vers un serveur réservé (lot 7).
	SoloPlay = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 1 / 60 }),
		description = "Client -> serveur : partir jouer seul sur un serveur privé",
	},
	-- Client -> serveur : () retour vers un serveur public (lot 7).
	PublicJoin = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 1 / 60 }),
		description = "Client -> serveur : rejoindre un serveur public",
	},
	-- Client -> serveur : (valleyIndex: 1..World.ValleyCount) entrée d'une vallée du serveur (lot 7).
	VisitTeleport = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 1 / 30 }),
		description = "Client -> serveur : aller visiter une station du serveur",
	},
	-- Client -> serveur : (valleyIndex) « j'aime » d'une station, 1 par station et par jour, sans argent (lot 7).
	StationLike = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.1 }),
		description = "Client -> serveur : aimer une station",
	},
	-- Client -> serveur : (userId) proposer la collaboration à un joueur présent (lot 7, D8).
	CollabGrant = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.1 }),
		description = "Client -> serveur : proposer à un joueur de collaborer",
	},
	-- Client -> serveur : (ownerUserId, accept: boolean) répondre à une proposition (lot 7).
	CollabRespond = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.2 }),
		description = "Client -> serveur : accepter ou refuser une collaboration",
	},
	-- Client -> serveur : () mettre fin à la collaboration en cours (propriétaire ou collaborateur) (lot 7).
	CollabRevoke = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.2 }),
		description = "Client -> serveur : mettre fin à la collaboration",
	},
	-- Serveur -> client : carte ou bannière de l'alpha (Types/Alpha.Notice : gains hors ligne, récompense de retour,
	-- coffre ouvert, découverte, visite du Guide, employé en pause, collaboration). Affichage seulement.
	Notice = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : carte de l'alpha (Types/Alpha.Notice), affichage seulement",
	},
	-- Serveur -> client : résumé Mountain Pulse (lot 5), toutes les 5 s, <= 200 octets, seulement au joueur présent dans
	-- sa vallée. Non fiable (cosmétique : le résumé suivant remplace un résumé perdu).
	PulseState = {
		kind = "UnreliableRemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résumé Mountain Pulse (lot 5), affichage seulement",
	},
	-- ===== Refonte des 10 premières minutes (DEC-040 à DEC-046, étape B1 : contrats) =====
	-- Intentions seulement ; schéma des arguments et vérifications serveur : Utilities/RefonteRequests. Tant que B2 ne
	-- les a pas branchées, Services/AlphaGateService répond ActionResult { ok = false, error = "Unavailable" }.
	-- Aucune ne transporte de prix, de montant, d'XP, de durée ni de position (Types/Refonte).
	-- Construction encadrée (B6, DEC-048, DEC-051 ; CONSTRUCTION_ENCADREE §5.1, §5.2). INTENTIONS seulement : aucune
	-- position, rotation ni prix. Le serveur (ConstructionService) vérifie : arguments (Utilities/SpotRules.
	-- ValidBuildAtSpot / ValidBuildMove : nombre exact, genre du catalogue, identifiant Famille_X <= 16 caractères),
	-- profil, vallée occupée, quarantaine, phase FreeBuild, placement "Spot", emplacement connu de la famille,
	-- déblocage, plafond, emplacement libre, prix de la Config ; position et cran TIRÉS DU GABARIT.
	-- Client -> serveur : (kind: BuildingKind, spotId: string) construire sur un emplacement libre. Réponse : ActionResult.
	BuildAtSpot = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : construire sur un emplacement (genre, identifiant d'emplacement)",
	},
	-- Client -> serveur : (id: entier 1..MaxId, spotId: string) déplacer un de SES bâtiments vers un emplacement libre
	-- de sa famille. Gratuit (aucun mouvement d'argent). Attente de 1 s par objet en plus du débit. Réponse : ActionResult.
	BuildMove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 1 }),
		description = "Client -> serveur : déplacer un de ses bâtiments vers un emplacement (identifiant, emplacement)",
	},
	-- DEC-061 : client -> serveur : (on: boolean) course voulue (true) ou non (false). INTENTION seulement : la vitesse
	-- (marche 20, course 32 depuis DEC-071, boost 40) est décidée et appliquée par Services/MovementService, qui ignore
	-- la course en conduite de la dameuse ou assis (MovementRules). DEC-071 point 3 : plus de bouton, le client la déduit
	-- du stick poussé au maximum ou du déplacement maintenu au clavier (MovementRules.RunWanted). Le client n'envoie
	-- qu'un CHANGEMENT d'état, au plus toutes les Config/Movement.SprintSendInterval s (4 / s) : le seau (6, 4 / s) ne
	-- rejette jamais un client honnête. Aucune réponse. Aucun effet sur l'économie, la simulation ou la construction.
	SprintSet = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 4 }),
		description = "Client -> serveur : course voulue ou non (intention ; vitesse décidée par le serveur)",
	},
	-- DEC-071 point 3 (lot U0-A) : client -> serveur : (on: boolean) activer / couper la vitesse ×2 du début (gratuite,
	-- aucun argent ni stock). INTENTION seulement : Services/MovementService vérifie la disponibilité
	-- (MovementRules.EarlySpeedAvailable : outil Config/Movement.EarlySpeedUntil pas débloqué), puis décide la vitesse
	-- (même ×2 que le boost Vitesse, borné 1..2). Client (Controllers/SpeedController) : au plus un envoi toutes les
	-- Config/Movement.EarlySpeedSendInterval s (2 / s) ; seau 4, 2 / s. Aucune réponse : état lu sur les attributs
	-- EarlySpeedOn / EarlySpeedAvailable du Player.
	EarlySpeedSet = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : activer ou couper la vitesse ×2 du début (intention ; serveur décide)",
	},
	-- Skis du joueur (DEC-089 point 3, DEC-090 ; Services/SkiService) : client -> serveur : (mode: "Foot" | "Skis" |
	-- "Carry") skis chaussés, à l'épaule en montée raide, ou à pied hors de la neige. INTENTION seulement (schéma
	-- Utilities/SkiRules.IsValidWearRequest : exactement une chaîne connue) : refusée sans possession (mission
	-- Config/Movement.Skis.GrantMission réussie, ou don de debug en Studio) -> "Foot". La vitesse n'est jamais lue du
	-- client : sur skis, WalkSpeed = plafond du sol relu par le SERVEUR (rayon sous le personnage : piste 70 / 80, hors
	-- piste 55, hors neige 36) ; à l'épaule : marche 20 / course 32 ; à pied : vitesses habituelles (×2 du début gardé,
	-- DEC-090). Le contrôle de vitesse réelle (MovementService, Config/Movement.SpeedCheck) ramène un personnage plus
	-- rapide que la WalkSpeed du serveur. Client (Controllers/SkiController) : seulement les changements, au plus un envoi
	-- toutes les Config/Movement.Skis.WearSendInterval s (4 / s) ; seau 6, 4 / s. Aucune réponse : état lu sur les
	-- attributs SkisOwned / SkisMode du Player. Aucun effet sur l'économie.
	SkisWear = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 4 }),
		description = "Client -> serveur : skis chaussés, à l'épaule ou à pied (intention ; vitesse décidée par le serveur)",
	},
	-- Serveur -> client : () les skis d'Émile viennent d'être donnés EN JEU (réussite de la mission 2.3) : scène du
	-- chapitre 2 (skis plantés, invite « Chausser »). Jamais au chargement (possession rattrapée en silence : attribut
	-- SkisOwned seulement). Affichage seulement.
	SkisGift = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : skis d'Émile donnés en jeu (scène du chapitre 2), affichage seulement",
	},
	-- ===== Grand chalet du sommet (DEC-059, docs/design/GRAND_CHALET.md §7.3 ; Services/SummitService) =====
	-- Intentions seulement ; schéma : Utilities/SummitRequests (nombre exact d'arguments, Guard). Aucun prix, aucune
	-- position, aucune distance ne vient du client. Réponse : ActionResult. Pas de Remote pour la découverte (le serveur
	-- regarde la position du personnage) ni pour la longue-vue (caméra du client).
	-- Client -> serveur : (block: entier 1..11, site: entier 1..2, lu seulement pour la fondation) acheter un bloc sur sa
	-- plaque (même achat que PadBuy("Summit_<bloc>_<A|B>")). Serveur : profil, SA vallée, site découvert, bloc non
	-- possédé, prérequis, plaque visible, portée, prix de la Config, état avant argent.
	SummitBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : acheter un bloc du grand chalet (bloc, site)",
	},
	-- Client -> serveur : (dir: "Up" | "Down") « Y aller » / « Redescendre ». Serveur : site découvert, SA vallée, délai
	-- de 10 s, pas pendant un damage ; point d'arrivée fixe (Config/Summit).
	SummitTravel = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.2 }),
		description = "Client -> serveur : aller au sommet ou redescendre (sens)",
	},
	-- Client -> serveur : (site: entier 1..2) déplacer tout le chalet vers l'autre emplacement, gratuitement.
	SummitMove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.1 }),
		description = "Client -> serveur : déplacer le grand chalet (site)",
	},
	-- Client -> serveur : () soirée au salon (une par jour UTC, personnage dans le salon, +3 de réputation).
	SummitParty = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.1 }),
		description = "Client -> serveur : lancer la soirée au salon du grand chalet",
	},
	-- ===== Village de montagne (DEC-062, DEC-063, docs/design/VILLAGE.md §8 ; Services/VillageService) =====
	-- Achat : PadBuy("Village_<n>_<A|B>"), aucune Remote en plus. Déblocage, train, maisons : aucune Remote.
	-- Client -> serveur : (building: entier 1..5, site: entier 1..2) déplacer GRATUITEMENT un grand bâtiment (toutes ses
	-- étapes) vers l'autre emplacement. Schéma : Utilities/VillageRequests. Serveur : profil, SA vallée, quarantaine,
	-- 1re étape possédée, site différent ; avatars présents déplacés à la sortie. Réponse : ActionResult.
	VillageMove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.1 }),
		description = "Client -> serveur : déplacer un grand bâtiment du village (bâtiment, site)",
	},
	-- ===== Chalets 2 et 3 de l'après-chalet (DEC-092 ; Services/AfterChaletService) =====
	-- Achat des morceaux : PadBuy("Refuge_<n>" | "Lake_<n>"), aucune Remote en plus. Sentier rapide : aucune Remote
	-- (le serveur voit le personnage entrer dans l'anneau du poteau).
	-- Client -> serveur : (chalet: "Refuge" | "Lake", side: "Ext" | "Int", style: entier 1..3) choisir un style ; le
	-- 1er est gratuit, un autre s'achète UNE fois (prix de la Config, débit serveur) puis se choisit gratuitement.
	-- Schéma : Utilities/AfterChaletRequests. Serveur : profil, SA vallée, quarantaine, chalet assez construit, prix,
	-- fonds (Utilities/AfterChaletRules.CheckStyle). Réponse : ActionResult (cost = prix débité, 0 pour un choix).
	ChaletStyle = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : choisir (ou acheter une fois) un style d'un chalet 2 ou 3",
	},
	-- Client -> serveur : (padId: identifiant de Config/EconomyProgression.Pads) acheter un bouton au sol visible.
	PadBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : acheter un bouton au sol (identifiant)",
	},
	-- Client -> serveur : (objectId: entier 1..MaxId, line: identifiant de ligne) pastille suivante d'un objet de SA station.
	StepBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 3 }),
		description = "Client -> serveur : acheter la pastille suivante d'une ligne d'amélioration",
	},
	-- DEC-144 point 4 (NOUVEAU_DEBUT_ECONOMIE §11.5) : (objectId, line) même schéma que StepBuy. Le SERVEUR achète les
	-- pastilles suivantes de CETTE ligne seulement, une par une par le chemin de StepBuy (vrais prix, mêmes contrôles),
	-- tant que le solde suffit, au plus 100 (UpgradeRules.BuyAllMax). Une réponse ActionResult (bought, cost total).
	StepBuyAll = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : acheter toutes les pastilles payables d'une ligne d'amélioration",
	},
	-- DEC-172 §4 (lot 4) : AUCUN argument. Le SERVEUR achète les pastilles de TOUTE la station (améliorations seulement,
	-- jamais les plaques de nouveaux bâtiments), de la moins chère à la plus chère, une par une par le chemin de StepBuy
	-- (vrais prix du moment, mêmes contrôles), au plus 200 (UpgradeRules.StationBuyMax), arrêt dès que le solde ne suffit
	-- plus. Après le carnet seulement. 1 jeton, 1 toutes les 3 s. Une réponse ActionResult (bought, cost total, reason).
	StationBuyAll = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 1 / 3 }),
		description = "Client -> serveur : acheter toutes les améliorations payables de la station",
	},
	-- Client -> serveur : (post: "Tickets" | "Rental" | "Bar") embaucher l'employé d'un poste.
	PostHire = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : embaucher l'employé d'un poste",
	},
	-- Client -> serveur : (post, trait: "Speed" | "Kindness" | "Extra") pastille suivante d'une qualité d'employé.
	PostTrain = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : améliorer une qualité d'un employé",
	},
	-- Client -> serveur : (post) « servir » le client au comptoir (une pression = un client). Anti-répétition ≈ 0,25 s.
	-- Réponse : ActionResult seulement si un client a été servi (aucune réponse sur un comptoir vide).
	-- Nouvelle boucle du début (2026-12-17, interrupteur de session MET_Debug « HandsOnShapes ») : client -> serveur,
	-- UN argument : la forme choisie pour la 1re piste verte, "S" | "Soft" (Utilities/HandsOnShapes.ValidArgs). Aucun
	-- point, aucun prix. Services/HandsOnService : boucle et interrupteur allumés, joueur au PC (place vue par le
	-- serveur), piste verte encore à poser ; sinon ignorée. Elle ne pose rien : l'achat reste l'appui CounterServe.
	-- Pas de réponse ActionResult : l'attribut Player HandsOnShapePick répète la forme retenue.
	HandsOnShape = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 1 }),
		description = "Client -> serveur : forme choisie pour la 1re piste verte au PC (liste fermée)",
	},
	-- Seau (18/12, boucle du début : 1 appui = 1 forfait) : une file entière (6 clients, HandsOnStart.QueueMax) tamponnée
	-- à toute vitesse passe ; au-delà, 8 appuis par seconde. Avant (2, puis 4 par seconde), le 3e clic rapide se perdait.
	CounterServe = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 8 }),
		description = "Client -> serveur : encaisser le client au comptoir (poste)",
	},
	-- Client -> serveur : (skillId) acheter une compétence de l'arbre avec des ❄.
	SkillUnlock = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : acheter une compétence (identifiant)",
	},
	-- Client -> serveur : () rendre tous ses ❄ des branches (gratuit, confirmation côté interface ; DEC-136 : 1 / 20 h).
	SkillRespec = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : réattribuer ses points de compétence",
	},
	-- Client -> serveur : (branch) 1 ❄ de maîtrise d'une branche complète (cosmétique).
	MasteryBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : acheter une maîtrise (branche complète, cosmétique)",
	},
	-- Client -> serveur : (kind: "Party" | "Speed") utiliser un boost gratuit du stock.
	BoostActivate = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : utiliser un boost gratuit (genre)",
	},
	-- Client -> serveur : (use: "Bell" | "Lever") arbre v2 (DEC-074) : sonner la cloche du car d'Émile (ACC_SB) ou tirer
	-- le levier de l'Heure de pointe (REM_SB). Serveur : compétence acquise, vallée occupée, station ouverte, recharge.
	SignatureUse = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : geste d'une signature B (cloche, levier)",
	},
	-- Client -> serveur : () ouvrir le cadeau du jour quand le serveur l'a rendu prêt (contenu décidé par le serveur).
	DailyGiftOpen = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : ouvrir le cadeau du jour prêt",
	},
	-- Client -> serveur : (object: Config/SteveLegacy objet, choice: identifiant possédé | "Off" | "Auto") DEC-147 :
	-- choisir le skin « Héritage de Steve » porté (Utilities/LegacyRules.Choose : objet possédé seulement ; rien ne
	-- s'achète). Réponse ActionResult { action = "LegacyWear" }. DailyGiftService (seul écrivain du champ daily).
	LegacyWear = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : choisir le skin Héritage de Steve porté",
	},
	-- Serveur -> client : Types/Refonte.ProgressEvent (niveau, XP regroupée, « Nouveau : X skieurs/min », groupe,
	-- client reparti, fin de boost, palier, boutons). Affichage seulement ; l'état durable est dans les attributs.
	ProgressEvent = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : événement de progression (Types/Refonte.ProgressEvent), affichage seulement",
	},
	-- ===== Lot G1 (DEC-089, docs/gemini/PLAN_INTEGRATION_V2.md) : coffres, boutique, album, quêtes, courses =====
	-- INTENTIONS seulement (Utilities/LiveRequests : nombre exact d'arguments, Guard). Refusées "Unavailable" par
	-- AlphaGateService tant que leur service n'est pas branché (drapeaux Config/Features éteints). Aucun prix, montant,
	-- résultat de tirage, temps ni progression n'est accepté du client. Noms sans les mots interdits de la règle R3
	-- (AlphaRequests.ForbiddenWords : « Claim », « Reward »…) : la récupération d'une quête ou d'une page passe par
	-- « Collect », vérifiée et payée par le serveur seulement (comme DailyGiftOpen).
	-- Client -> serveur : (kind: Types/Chest.ChestKind) acheter un coffre en euros du jeu et l'ouvrir dans le même pas
	-- (ChestService, DEC-123 ; Utilities/ChestBuyRules) : PolicyService d'abord ("RegionRestricted"), prix au palier
	-- du profil, mise en vente, solde ; tirage serveur AVANT l'animation, débit et écriture dans le même pas. Réponse :
	-- ActionResult { action = "ChestBuy", ok, error?, cost, chest, item } puis ChestResult et ChestState.
	ChestBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : acheter et ouvrir un coffre (genre)",
	},
	-- Client -> serveur : (kind: Types/Chest.ChestKind, count: entier 1..10 facultatif, 1 par défaut) ouvrir des coffres
	-- GAGNÉS de ce genre (stock : collection.chests pour le pin, champ v16 chestStock pour les autres ; Services/
	-- ChestService, collection v6). Nombre borné par la réserve ; même tirage, même pitié qu'un coffre acheté. Réponse :
	-- ActionResult (refus) ou ChestResult (résultats) puis ChestState. ChestOpen() (alpha, sans argument) est inchangée.
	ChestOpenKind = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : ouvrir un coffre gagné (genre)",
	},
	-- Client -> serveur : (slot: entier 1..Config/EconomyShop.Shop.SlotCount) acheter l'objet d'un emplacement de la vitrine du jour
	-- (ShopService, G4) : prix relu dans la vitrine du serveur. Réponse : ActionResult.
	ShopBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : acheter un emplacement de la vitrine du jour",
	},
	-- Client -> serveur : (page: entier 1..#Config/EconomyShop.Album) récupérer la récompense d'une page d'album
	-- complète (ShopService, G4) : page complète vérifiée par le serveur ; coffres et éclats, JAMAIS d'argent.
	AlbumCollect = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : récupérer une page d'album complète (indice)",
	},
	-- Client -> serveur : (index: entier 1..6 ; 1-3 quotidiennes, 4-6 hebdomadaires) récupérer une quête finie
	-- (QuestService, G5) : progression comptée par le serveur seulement, payeur réservé "Quest". Réponse : ActionResult.
	QuestCollect = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : récupérer une quête finie (indice)",
	},
	-- Menu Objectifs en chapitres (maquettes validées par le créateur le 2026-12-17 ; Features.ObjectivesBook, ÉTEINT) :
	-- client -> serveur, UN argument : le numéro du chapitre (entier 1..ObjectivesBookRules.MaxChapters) dont le joueur
	-- réclame la récompense. Services/ObjectiveService revérifie tout (drapeau, chapitre en cours, objectifs réussis, pas
	-- déjà réclamé) ; argent et coffre décidés par le serveur. Réponse : ActionResult "ChapterCollect".
	ChapterCollect = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : réclamer la récompense d'un chapitre fini (numéro)",
	},
	-- Client -> serveur : () abandonner la descente chronométrée en cours (RaceService, G7). Le départ, les portes et
	-- l'arrivée sont détectés par le serveur : aucune autre Remote de course.
	RaceCancel = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : abandonner la descente chronométrée",
	},
	-- DEC-107 G : Client -> serveur : ("Open") la boutique Robux s'ouvre, ou ("View", produit) un produit est regardé
	-- (produit de la liste FERMÉE Config/Analytics.ShopProducts ; Utilities/FunnelRules.ValidShopIntent, nombre exact
	-- d'arguments). Mesure SEULEMENT (Services/TelemetryService, entonnoir boutique) : aucun achat, aucun prix, aucun
	-- effet de jeu ; l'identifiant de visite est tiré par le serveur. Pas de réponse. Relecture QA AN-03 : débit bas
	-- (3 appels, puis 1 toutes les 5 s), et quota par joueur dans TelemetryService (AnalyticsRules.ShopAllow).
	ShopFunnel = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.2 }),
		description = "Client -> serveur : boutique ouverte / produit regardé (mesure seulement)",
	},
	-- Serveur -> client : Types/Shop.Showcase (vitrine du jour, identique sur tous les serveurs), à l'arrivée et au
	-- changement de jour UTC. Affichage seulement (ShopService, G4).
	ShopShowcase = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : vitrine du jour (Types/Shop.Showcase), affichage seulement",
	},
	-- Serveur -> client : Types/Leaderboard.LeaderboardUpdate (top d'une catégorie), au plus 1 par catégorie toutes les
	-- Config/Leaderboards.ReadIntervalSeconds (LeaderboardService, G6). Aucune Remote client -> serveur de classement.
	LeaderboardUpdate = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : top d'un classement (Types/Leaderboard.LeaderboardUpdate), affichage seulement",
	},
	-- ===== Boules de neige (liste v5, DEC-097 points 10 et 11 ; ECONOMIE_BOUTIQUE_V2 §16.5.6 ; Services/SnowballService,
	-- ÉTEINT tant que Config/Features.Snowballs = false : intentions ignorées et comptées "Disabled") =====
	-- Client -> serveur : (origin: Vector3, direction: Vector3) « je lance une boule » (schéma exact :
	-- Utilities/SnowballRules.IsThrowRequest). INTENTION seulement : jamais un joueur visé, jamais un objet, jamais un
	-- résultat. Le serveur vérifie : profil chargé, personnage présent, origine à moins de Config/Snowball.OriginMaxOffset
	-- du HumanoidRootPart, zone sans boules (course, construction, cinématique, dialogue, intérieur, file, dameuse),
	-- cadence du lanceur tenu (main 1 / s, lanceurs 1 tir ou 1 rafale / 1,5 s), 40 boules / min, 6 en vol (60 par
	-- serveur) ; il simule le trajet et décide SEUL des touches (réglage de la cible, amis, zone de la cible). Refus
	-- silencieux, comptés. Aucune réponse. Aucun effet sur l'argent, la satisfaction, l'XP ou la sauvegarde.
	SnowballThrow = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 2 }),
		description = "Client -> serveur : lancer une boule de neige (origine, direction ; intention, serveur décide)",
	},
	-- Client -> serveur : (flags: entier 0..Types/Gadget.BusyMax) états du joueur LUI-MÊME que le serveur ne voit pas
	-- (bits Types/Gadget.BusyBits : construction, cinématique, dialogue, écran plein). Ne peut que restreindre ce joueur :
	-- ses lancers sont refusés et les boules le traversent tant qu'un bit est posé. Seulement les changements, au plus
	-- un envoi toutes les Config/Snowball.BusySendInterval s.
	SnowballBusy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 4 }),
		description = "Client -> serveur : états qui interdisent les boules pour ce joueur (construction, cinématique...)",
	},
	-- Serveur -> tous les clients : Types/Gadget.SnowballFlight (trajet et résultat décidés par le serveur), pour
	-- l'affichage seulement (boule, gerbe, son ; réactions des sapins, bonshommes et figurants sans conséquence). Une
	-- perte (événement non fiable) ne change rien au jeu.
	SnowballFlight = {
		kind = "UnreliableRemoteEvent",
		direction = "ToClient",
		description = "Serveur -> clients : trajet d'une boule de neige (Types/Gadget.SnowballFlight), affichage seulement",
	},
	-- Coffres v7 (COFFRES_V7 §8 ; Services/VisitorHitService, ÉTEINT tant que Config/Features.ItemsV7 = false) :
	-- Serveur -> clients de la vallée : (reply: Types/Gadget.VisitorReply) réplique d'un visiteur touché par une boule
	-- et pourboire déjà versé par le serveur (affichage : bulle et pièce). Aucune Remote ToServer : le client ne désigne
	-- jamais un visiteur.
	VisitorReply = {
		kind = "UnreliableRemoteEvent",
		direction = "ToClient",
		description = "Serveur -> clients : réplique d'un visiteur touché par une boule (Types/Gadget.VisitorReply)",
	},
	-- ===== Boutique Robux du lancement (DEC-101, DEC-107, DEC-118 ; Services/RobuxShopService, Types/RobuxShop ; ÉTEINTE
	-- tant que Config/Features.RobuxShop = false : réponse ActionResult "Unavailable", rien d'autre) =====
	-- Client -> serveur : (offerId: "Pack" | "Vip" | "X2") « ouvre-moi l'achat de cette offre ». INTENTION seulement :
	-- aucun prix, aucun montant, aucun identifiant Roblox ne vient du client. Le serveur vérifie : drapeau, profil chargé,
	-- offre créée (identifiant de Config/Monetization non nul), pass pas déjà possédé, pack proposé (après le carnet),
	-- dans sa fenêtre de 24 h réelles et jamais acheté, aucune fenêtre d'achat déjà ouverte ; puis il ouvre LUI-MÊME la
	-- fenêtre Roblox (PromptProductPurchase / PromptGamePassPurchase). L'attribution passe par ProcessReceipt (produit)
	-- ou PromptGamePassPurchaseFinished + UserOwnsGamePassAsync (passes), jamais par cette Remote. Réponse : ActionResult.
	RobuxShopBuy = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : ouvrir la fenêtre d'achat Robux d'une offre (intention seulement)",
	},
	-- Serveur -> client : (event: Types/RobuxShop.ShopEvent) mise en scène du pack (PackCelebration), prime en attente du
	-- carnet (PackDeferred), reste du ×2 du pack converti en € (X2Converted), fenêtre d'achat fermée (PurchaseClosed),
	-- pass reconnu (PassOwned). Affichage seulement : l'argent est déjà versé par le serveur.
	RobuxShopEvent = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : événements de la boutique Robux (Types/RobuxShop.ShopEvent), affichage",
	},
	-- A1 / A7 (DEC-148 point 3) : Client -> serveur : (kind) une fenêtre Roblox a été proposée ou a répondu : "NotifShown",
	-- "NotifUnavailable", "GroupShown", "GroupJoined" (liste FERMÉE Types/Community.AckKinds ; CommunityRules.ValidAck,
	-- nombre EXACT d'arguments). Aucune intention ne donne rien par elle-même : le serveur n'accepte une intention que si
	-- la proposition correspondante est due pour ce joueur, et revérifie l'appartenance au groupe lui-même
	-- (GroupService:GetGroupsAsync, Player:IsInGroupAsync ; 3 vérifications par session, 20 s d'écart). Aucune
	-- réponse ; aucun argent, aucune XP. Débit bas : 4 appels, puis 1 toutes les 10 s.
	CommunityAck = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 0.1 }),
		description = "Client -> serveur : proposition de notification / invitation au groupe montrée ou acceptée",
	},
	-- DEC-157 point 5 : Client -> serveur : (id: string[, ending]) d'un guide vu (passé, réussi, rangé). Identifiant de la
	-- liste FERMÉE Utilities/GuideSeenRules.Ids, 2e argument facultatif "Finished" | "Skipped" | "Off" (mesure
	-- seulement), nombre EXACT d'arguments (GuideSeenRules.ValidSeenArgs). Services/GuideSeenService pose un bit dans
	-- `guides` (clé `gd`) ; déjà vu : rien n'est écrit. AUCUN effet de jeu (ni argent, ni XP, ni objet) : un client qui
	-- ment choisit seulement les guides qu'il ne verra plus. 4 en rafale, puis 1 toutes les 4 s (le client espace ses
	-- envois de 4,5 s). Pas de réponse : l'attribut Player GuidesSeen est republié.
	GuideSeen = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 0.25 }),
		description = "Client -> serveur : guide vu (indicateur « déjà vu » des guides, sans effet de jeu)",
	},
	-- ===== Motoneige du joueur (DEC-097 points 12 et 14 ; Services/SnowmobileService, Utilities/SnowmobileRules ; ÉTEINT
	-- tant que Config/Features.Snowmobile = false : réponse ActionResult "Unavailable", rien d'autre) =====
	-- Client -> serveur : () « je prends ma motoneige ». Le serveur vérifie : drapeau, profil chargé, déblocage
	-- (Config/Snowmobile.Unlock, palier ou objet lu dans le profil), vallée occupée par le joueur, personnage vivant DANS sa vallée,
	-- pas déjà en route ni passager, pas en dameuse ni en course, point d'apparition dans la zone de conduite, sur le
	-- terrain, sans obstacle. La motoneige apparaît DEVANT le personnage (jamais ailleurs). Réponse : ActionResult.
	SnowmobileStart = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : sortir sa motoneige devant soi et monter dessus",
	},
	-- Client -> serveur : (throttle: nombre -1..1, steer: nombre -1..1), au changement et toutes les
	-- Config/Snowmobile.ResendSeconds tant qu'une commande est tenue ; une intention ne tient que IntentHoldSeconds.
	-- Vitesse, position, pente et virage sont calculés par le serveur (SnowmobileRules.Step, horloge serveur, plafond
	-- HardMaxSpeed) : spammer ne fait pas aller plus vite, aucune position n'est lue du client. Pas de réponse.
	SnowmobileDrive = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 12, refillPerSecond = 8 }),
		description = "Client -> serveur : gâchettes et direction de la motoneige (intention seulement)",
	},
	-- Client -> serveur : () descendre (conducteur : la motoneige est rangée, le passager descend aussi ; passager : il
	-- descend seul). Réponse : ActionResult (reason).
	SnowmobileExit = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 1 }),
		description = "Client -> serveur : descendre de la motoneige",
	},
	-- Client -> serveur : (driverUserId: entier) « je monte derrière ce conducteur ». Le serveur vérifie : drapeau,
	-- conducteur en route sur ce serveur, capacité Passager de SON objet de glisse (hors course), place libre, ami du
	-- conducteur (Player:IsFriendsWith sous pcall, mis en cache), passager à moins de BoardDistance studs, pas déjà en
	-- route, pas en dameuse ni en course. Réponse : ActionResult.
	SnowmobileBoard = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : monter derrière un ami sur sa motoneige (capacité Passager)",
	},
	-- Client -> serveur : (open: boolean) le CONDUCTEUR ouvre ou ferme sa place passager (DEC-097 point 27 ; QA m7).
	-- Le serveur vérifie qu'il conduit ; fermer fait descendre le passager. Aucune autre conséquence. Réponse :
	-- ActionResult.
	SnowmobileSeat = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : le conducteur ouvre ou ferme sa place passager",
	},
	-- Client -> serveur : () « j'utilise la capacité de mon habillage » (exception du créateur à DEC-161, 2026-12-11 :
	-- élan des flammes "Dash", klaxon d'appel de la chromée "MountainCall"). AUCUN argument : le serveur lit
	-- l'habillage de la balade en cours (posé par lui au départ, d'après le profil), vérifie qu'il conduit, hors course,
	-- et la recharge sur SON horloge (SnowmobileRules.UseAbility). Vitesse toujours bornée à HardMaxSpeed (aucune
	-- téléportation). Aucun argent, XP ni sauvegarde. Réponse : ActionResult (kind, waitSeconds si "Cooldown").
	SnowmobileAbility = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : capacité de l'habillage de la motoneige (élan, klaxon d'appel)",
	},
	-- Client -> serveur : (skinId: string?) « je choisis cet habillage pour ma motoneige » (écran des habillages,
	-- 2026-12-11). nil = automatique (le plus rare possédé) ; sinon identifiant de la LISTE FERMÉE
	-- Config/Snowmobile.SkinCards ("Origin" = motoneige d'origine) : schéma SnowmobileSkinRules.IsValidRequest (rien
	-- d'autre). Le serveur vérifie la POSSESSION dans le profil (SnowmobileSkinRules.Check : "Locked" sinon), écrit
	-- collection.snowSkin (sous-clé `ms`, comptée dans le budget SaveV8) et publie les attributs SnowmobileSkin*.
	-- Appliqué au PROCHAIN départ (rien ne change sur une motoneige déjà sortie). Aucun argent, XP ni beauté. Seau bas
	-- (3 puis 1 toutes les 2 s). Réponse : ActionResult (item = choix, absent si automatique).
	SnowmobileSkinEquip = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : choisir l'habillage de sa motoneige (liste fermée, ou automatique)",
	},
	-- DEC-099 (télésiège animé, Services/ChairRideService) : (board: boolean) « je monte » (true, le personnage attend au
	-- point d'embarquement d'un télésiège) ou « je descends / je renonce » (false). INTENTION seulement : le serveur
	-- vérifie personnage vivant, ni dameuse ni motoneige, point d'embarquement à moins de Config/ChairLift.BoardReach
	-- studs (position vue par le serveur), puis choisit LUI-MÊME le siège et la place (Utilities/ChairCycle, heure du
	-- serveur) et publie l'attribut Player ChairRide. Aucun argent, aucune XP, aucune sauvegarde. Pas de réponse.
	ChairRide = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : monter sur le télésiège (siège choisi par le serveur) ou en descendre",
	},
	-- ===== Sac et annonces (collection v6, point 6 ; Services/BagService, Utilities/BagRules ; ÉTEINT tant que
	-- Config/Features.Bag = false : réponse ActionResult "Unavailable", rien d'autre) =====
	-- Client -> serveur : (slot: entier 1..5) « j'utilise la place n » (schéma : BagRules.IsUseRequest). INTENTION
	-- seulement. Le serveur vérifie : drapeau, profil chargé, place dans la taille du sac (4, 5 avec le sac de guide),
	-- objet POSSÉDÉ dans cette place, pas en course (RaceService), cadence (BagRules.UseGap par joueur). Objet « Hold » :
	-- pris en main / rangé (lanceurs : SnowballService.SetEquipped) ; « Instant » : effet du service de l'objet (aucun
	-- n'est branché : "Unavailable"). Réponse : ActionResult. Aucun effet sur l'argent, l'XP ni la réputation.
	BagUse = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : utiliser l'objet d'une place du sac (intention)",
	},
	-- Client -> serveur : (itemId: identifiant du catalogue ou "" pour vider, slot: entier 1..5) « je range cet objet
	-- dans cette place » (BagRules.IsAssignRequest). Le serveur vérifie : drapeau, profil chargé, place dans la taille du
	-- sac, objet possédé de la catégorie Gadget (objets secrets compris). Déjà dans une autre place : échange. Réponse :
	-- ActionResult. Rien n'est perdu : l'ancien objet reste dans la Collection.
	BagAssign = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : ranger un objet de la Collection dans une place du sac",
	},
	-- Serveur -> tous les clients : Types/Chest.ServerAnnounce { kind, playerName, userId, itemId?, serial? } (diamant
	-- givré, neige dorée). Cadence limitée par le SERVEUR (BagRules.AnnounceGap : une annonce par minute et par serveur,
	-- les suivantes sont oubliées) ; le client applique en plus UI/ServerBannerRules. Affichage seulement.
	ServerAnnounce = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> clients : annonce sur le serveur (diamant givré, neige dorée), affichage seulement",
	},
	-- Serveur -> client qui a ouvert : Types/Chest.OpenPayload { kind, results = { OpenResult }, pityCounters } (résultats
	-- DÉJÀ tirés et écrits ; UI/ChestOpening.Play les montre). Affichage seulement.
	ChestResult = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultats d'une ouverture de coffres (déjà tirés), affichage seulement",
	},
	-- Serveur -> client propriétaire : Types/Chest.PickerState { stock, pity, frost, diamond, secretOneIn, history }
	-- (UI/ChestPicker.SetData, UI/ChestHistory.SetData) au chargement, après chaque ouverture et quand un numéro de série
	-- arrive. Affichage seulement.
	ChestState = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : réserve de coffres, garanties, chances et historique, affichage seulement",
	},
	-- Serveur -> clients : Types/Chest.BeamEvent { userId, rarity, diamond, delay, at? } (docs/ui/OUVERTURE_COFFRE.md §6,
	-- §12.4). Légendaire ou mieux : aux AUTRES joueurs (le joueur voit le sien par ChestOpening) ; diamant givré : à tous,
	-- joueur compris, rayon au-dessus de sa station (`at`). Un par lot ouvert (cadence de ChestOpenKind). Affichage seul.
	RarityBeam = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> clients : rayon de lumière d'un objet Légendaire ou mieux, affichage seulement",
	},
	-- Client -> serveur : (kind: Types/Chest.OddsViewKind : "Pine" | "Alpine" | "Summit" | "Glow" | "IceEpic" | "IceKey")
	-- demander les chances PAR OBJET de ce coffre (écran « Détails », avant l'achat et avant l'ouverture). Intention
	-- seulement (Utilities/ChestOddsRules.ValidRequest : 1 argument de la liste fermée) ; chances, pitié, chocolat,
	-- objets possédés et PolicyService : serveur (Services/ChestService). Réponse : ChestOdds. Ignorée tant que
	-- Features.Chests est éteint pour le joueur. Lecture seule : rien n'est écrit.
	ChestOddsRequest = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : demander les chances par objet d'un coffre (genre), lecture seule",
	},
	-- Client -> serveur, SANS argument : la scène du coffre est fermée chez ce joueur. Sert seulement à ne pas lancer la
	-- pause de Léa pendant une ouverture (ChestService.SceneOpen, borné dans le temps) : aucun gain, rien n'est écrit.
	ChestSceneDone = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 1 }),
		description = "Client -> serveur : la scène du coffre est fermée (aucun argument)",
	},
	-- Serveur -> client demandeur : Types/Chest.OddsView (chances par objet, total 100, pitié, chocolat, restricted).
	-- Envoyée après ChestOddsRequest, puis de nouveau quand la pitié, le chocolat, les objets possédés ou la réponse de
	-- PolicyService changent (pour le dernier genre demandé, pendant 10 min). Affichage seulement.
	ChestOdds = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : chances par objet d'un coffre (Types/Chest.OddsView), affichage seulement",
	},
	-- Client -> serveur : (itemId: "PotionLuckCocoa" | "PotionSpeed" | "PosterAdvert" | "SkyAurora") DEC-136 point 2 :
	-- lancer une potion gardée ou l'aurore offerte par un coffre HORS du sac (sac éteint, BONUS_COFFRES §4 règle 6 :
	-- « Utiliser maintenant » à la révélation, ou plus tard). Intention seulement (Utilities/PotionRules.ValidUse : 1
	-- argument de la liste fermée) ; charge, effet, plafonds, recharge et ciel du serveur : ItemsV7Service (PotionRules, AuroraRules).
	-- Réponse : ActionResult { action = "ConsumableUse", ok, error?, item, endsAt?, waitSeconds? }. "Unavailable" tant
	-- que FeatureGate « ItemsV7 » est éteint pour le joueur. Rien n'est dépensé sur un refus.
	ConsumableUse = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : lancer une potion gardée ou l'aurore offerte (identifiant)",
	},
	-- ===== Modèles de station (DEC-098, docs/design/MODELES_STATION.md, docs/ui/CONSTRUIRE_MODELES.md §6.3) =====
	-- Services/StationModelService ; arguments : Utilities/StationModelRequests. "Unavailable" tant que
	-- FeatureGate.IsOn("StationModels", joueur) est faux. INTENTIONS seulement : le serveur revérifie modèle débloqué,
	-- emplacement du modèle adopté et ouvert (étape), objet possédé dans la Collection et du bon type, prix et solde.
	-- Client -> serveur : (kind: genre de Types/StationModels.KindToBuilding) poser ce bâtiment sur la place que le
	-- modèle adopté lui donne (ConstructionService.PlaceAtSpot ; prix du serveur), ou "Chair" : rouvrir le télésiège
	-- d'Émile sur sa ligne fixe EmileChair (LiftService.PlaceOnLine ; un seul). Réponse : ActionResult "BuildKind".
	BuildKind = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : poser un bâtiment à la place du modèle adopté (genre)",
	},
	-- Client -> serveur : (id: StationModelSpec.id) adopter un modèle débloqué : bâtiments déplacés, décors reposés
	-- selon les listes ordonnées (§4.2). 1 changement / 20 s (cooldown du serveur, attribut ModelCooldownEnds).
	ModelAdopt = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.05 }),
		description = "Client -> serveur : adopter un modèle de station débloqué (id)",
	},
	-- Client -> serveur : (slotId, objectIndex 0..256, baseKey?) poser un objet de la Collection (index de l'ordre figé,
	-- possédé) ou une base (objectIndex 0 + baseKey : réserve d'abord, sinon achetée au prix du décor).
	DecorSet = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 3 }),
		description = "Client -> serveur : poser un objet ou une base sur un emplacement de décor",
	},
	-- Client -> serveur : (slotId) vider un emplacement (objet de coffre gardé, base rangée en réserve, rien remboursé).
	DecorClear = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 3 }),
		description = "Client -> serveur : vider un emplacement de décor",
	},
	-- Client -> serveur : (scope "Fill" | "Redo") « Décorer pour moi » (§5.1). Réponse : ActionResult "DecorAuto"
	-- (placed, empty, cost).
	DecorAuto = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : décorer automatiquement (portée)",
	},
	-- Client -> serveur, RemoteFunction : (scope) -> { cost, slots, empty } ou nil (calcul pur, rien n'est écrit).
	DecorAutoPreview = {
		kind = "RemoteFunction",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 4, refillPerSecond = 2 }),
		description = "Client -> serveur : aperçu de « Décorer pour moi » (portée), lecture seule",
	},
	-- Serveur -> client : Types/StationModels.ModelsSnapshot (modèle, débloqués, annoncés, attente, étape,
	-- emplacements du modèle adopté, objets par type). Au chargement et après chaque changement. Affichage seulement.
	ModelsState = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : état des modèles de station et des décors (affichage)",
	},
}

local NAMES = table.freeze({
	ActionResult = "ActionResult" :: RemoteName,
	BuildPlace = "BuildPlace" :: RemoteName,
	BuildRemove = "BuildRemove" :: RemoteName,
	SlopePlace = "SlopePlace" :: RemoteName,
	SlopeRemove = "SlopeRemove" :: RemoteName,
	LiftPlace = "LiftPlace" :: RemoteName,
	LiftRemove = "LiftRemove" :: RemoteName,
	BuildUpgrade = "BuildUpgrade" :: RemoteName,
	VisitorState = "VisitorState" :: RemoteName,
	SettingsSave = "SettingsSave" :: RemoteName,
	CinematicSeen = "CinematicSeen" :: RemoteName,
	HintsReplay = "HintsReplay" :: RemoteName,
	BuildPaint = "BuildPaint" :: RemoteName,
	GroomerStart = "GroomerStart" :: RemoteName,
	GroomerDrive = "GroomerDrive" :: RemoteName,
	GroomerExit = "GroomerExit" :: RemoteName,
	AdminCommand = "AdminCommand" :: RemoteName,
	HeritageRepair = "HeritageRepair" :: RemoteName,
	HeritageClear = "HeritageClear" :: RemoteName,
	HeritageBolt = "HeritageBolt" :: RemoteName,
	StoryEvent = "StoryEvent" :: RemoteName,
	StaffHire = "StaffHire" :: RemoteName,
	StaffFire = "StaffFire" :: RemoteName,
	StaffTrain = "StaffTrain" :: RemoteName,
	DomainPurchase = "DomainPurchase" :: RemoteName,
	ChaletBuy = "ChaletBuy" :: RemoteName,
	ChaletPlace = "ChaletPlace" :: RemoteName,
	ChaletRemove = "ChaletRemove" :: RemoteName,
	SpawnChoose = "SpawnChoose" :: RemoteName,
	DecorStore = "DecorStore" :: RemoteName,
	DecorRestore = "DecorRestore" :: RemoteName,
	CosmeticApply = "CosmeticApply" :: RemoteName,
	ChestOpen = "ChestOpen" :: RemoteName,
	ShardCraft = "ShardCraft" :: RemoteName,
	SoloPlay = "SoloPlay" :: RemoteName,
	PublicJoin = "PublicJoin" :: RemoteName,
	VisitTeleport = "VisitTeleport" :: RemoteName,
	StationLike = "StationLike" :: RemoteName,
	CollabGrant = "CollabGrant" :: RemoteName,
	CollabRespond = "CollabRespond" :: RemoteName,
	CollabRevoke = "CollabRevoke" :: RemoteName,
	Notice = "Notice" :: RemoteName,
	PulseState = "PulseState" :: RemoteName,
	PadBuy = "PadBuy" :: RemoteName,
	StepBuy = "StepBuy" :: RemoteName,
	StepBuyAll = "StepBuyAll" :: RemoteName,
	StationBuyAll = "StationBuyAll" :: RemoteName,
	PostHire = "PostHire" :: RemoteName,
	PostTrain = "PostTrain" :: RemoteName,
	CounterServe = "CounterServe" :: RemoteName,
	HandsOnShape = "HandsOnShape" :: RemoteName,
	SkillUnlock = "SkillUnlock" :: RemoteName,
	SkillRespec = "SkillRespec" :: RemoteName,
	MasteryBuy = "MasteryBuy" :: RemoteName,
	BoostActivate = "BoostActivate" :: RemoteName,
	DailyGiftOpen = "DailyGiftOpen" :: RemoteName,
	LegacyWear = "LegacyWear" :: RemoteName,
	SignatureUse = "SignatureUse" :: RemoteName,
	ProgressEvent = "ProgressEvent" :: RemoteName,
	BuildAtSpot = "BuildAtSpot" :: RemoteName,
	BuildMove = "BuildMove" :: RemoteName,
	SprintSet = "SprintSet" :: RemoteName,
	EarlySpeedSet = "EarlySpeedSet" :: RemoteName,
	SkisWear = "SkisWear" :: RemoteName,
	SkisGift = "SkisGift" :: RemoteName,
	SummitBuy = "SummitBuy" :: RemoteName,
	SummitTravel = "SummitTravel" :: RemoteName,
	SummitMove = "SummitMove" :: RemoteName,
	SummitParty = "SummitParty" :: RemoteName,
	VillageMove = "VillageMove" :: RemoteName,
	ChaletStyle = "ChaletStyle" :: RemoteName,
	ChestBuy = "ChestBuy" :: RemoteName,
	ChestOpenKind = "ChestOpenKind" :: RemoteName,
	ShopBuy = "ShopBuy" :: RemoteName,
	AlbumCollect = "AlbumCollect" :: RemoteName,
	QuestCollect = "QuestCollect" :: RemoteName,
	ChapterCollect = "ChapterCollect" :: RemoteName,
	RaceCancel = "RaceCancel" :: RemoteName,
	ShopFunnel = "ShopFunnel" :: RemoteName,
	ShopShowcase = "ShopShowcase" :: RemoteName,
	LeaderboardUpdate = "LeaderboardUpdate" :: RemoteName,
	SnowballThrow = "SnowballThrow" :: RemoteName,
	SnowballBusy = "SnowballBusy" :: RemoteName,
	SnowballFlight = "SnowballFlight" :: RemoteName,
	VisitorReply = "VisitorReply" :: RemoteName,
	SnowmobileStart = "SnowmobileStart" :: RemoteName,
	SnowmobileDrive = "SnowmobileDrive" :: RemoteName,
	SnowmobileExit = "SnowmobileExit" :: RemoteName,
	SnowmobileBoard = "SnowmobileBoard" :: RemoteName,
	SnowmobileSeat = "SnowmobileSeat" :: RemoteName,
	SnowmobileAbility = "SnowmobileAbility" :: RemoteName,
	SnowmobileSkinEquip = "SnowmobileSkinEquip" :: RemoteName,
	ChairRide = "ChairRide" :: RemoteName,
	BagUse = "BagUse" :: RemoteName,
	BagAssign = "BagAssign" :: RemoteName,
	ServerAnnounce = "ServerAnnounce" :: RemoteName,
	ChestResult = "ChestResult" :: RemoteName,
	ChestState = "ChestState" :: RemoteName,
	RarityBeam = "RarityBeam" :: RemoteName,
	ChestOddsRequest = "ChestOddsRequest" :: RemoteName,
	ChestSceneDone = "ChestSceneDone" :: RemoteName,
	ChestOdds = "ChestOdds" :: RemoteName,
	ConsumableUse = "ConsumableUse" :: RemoteName,
	BuildKind = "BuildKind" :: RemoteName,
	ModelAdopt = "ModelAdopt" :: RemoteName,
	DecorSet = "DecorSet" :: RemoteName,
	DecorClear = "DecorClear" :: RemoteName,
	DecorAuto = "DecorAuto" :: RemoteName,
	DecorAutoPreview = "DecorAutoPreview" :: RemoteName,
	ModelsState = "ModelsState" :: RemoteName,
	RobuxShopBuy = "RobuxShopBuy" :: RemoteName,
	RobuxShopEvent = "RobuxShopEvent" :: RemoteName,
	CommunityAck = "CommunityAck" :: RemoteName,
	GuideSeen = "GuideSeen" :: RemoteName,
})

for name in NAMES do
	assert(REMOTES[name] ~= nil, `[Network] Nom {name} absent du catalogue`)
end

return table.freeze({
	Remotes = table.freeze(REMOTES),
	Names = NAMES,
	DefaultRateLimit = DEFAULT_RATE_LIMIT,
})
