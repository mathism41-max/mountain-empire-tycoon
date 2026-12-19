--!strict
-- HandsOnService : « nouvelle boucle du début », lots 1 et 2 (accords du créateur du 2026-12-17) : des clients arrivent au guichet et font la file ; UN appui du joueur tamponne UN forfait (25 € chacun, décision du créateur du 18/12) et, tout le lot tamponné, les clients partent ensemble attendre leurs skis ; il va chercher des paires de skis au râtelier (2 à la fois au début) et UN appui en donne une à chacun (35 € chacun) ; ils partent vers la piste. Derrière Features.HandsOnStart, ÉTEINT par défaut. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review) :
-- - Éteint (drapeau à false et aucune dérogation Studio) : ce service ne crée rien, n'écoute rien d'utile, ne crédite
--   rien. Dérogation Studio pour UN joueur et UNE session : MET_Debug « HandsOnStart true|false » (FeatureGate, store
--   _DEV ou mémoire seulement ; jamais sur le place publié).
-- - Le SERVEUR décide de tout : cadence des arrivées, phase du client, paire portée, montants (Config/HandsOnStart),
--   place du joueur (position vue par le serveur, MovementService.IsPositionTrusted, portées de la Config). Règles
--   pures : Utilities/HandsOnRules (tests/unit/HandsOnStart.spec).
-- - Un appui n'apporte AUCUNE donnée du client : Remote CounterServe déjà existante, relayée par CounterService
--   (signal HandsOnPress) vers `press`. L'invite est celle du jeu (UI/Refonte, offre de Controllers/HandsOnController ;
--   le jeu n'a aucun ProximityPrompt). Débit : seau de la Remote (Types/Network, 6 puis 8 par seconde), plus
--   PressMinSeconds entre deux appuis hors du tampon (HandsOnRules.Press). Chaque client ne paie qu'une fois : un appui
--   de trop ne paie rien. La place est celle que le SERVEUR voit, sans ligne de vue : la distance au tapis suffit.
-- - Lot de tampons (18/12 : 1 appui = 1 forfait, « 3 clients = 3 clics, puis les 3 prennent leurs forfaits d'un coup ») :
--   les clients qui attendaient au 1er coup. Chaque coup crédite SA part tout de suite ; les tamponnés restent au
--   guichet, puis partent tous ensemble au dernier coup, avec leurs « Merci ! » (`depart`). Joueur parti, mort ou arrêté
--   en plein lot : libérés après StampLotIdleSeconds (HandsOnRules.Tick, événement "Release") ; Léa qui tamponne le
--   reste les libère aussi. Attributs Player HandsOnLotStep / HandsOnLotLeft (posés AVANT le compteur de paiements).
-- - Lot 3, ordre du créateur (17/12) : le joueur RÉPARE le téléski (boulon : Services/HeritageCinematic, chemin
--   existant, sans la cinématique « L'héritage » tant que l'interrupteur est allumé), le PC s'allume, il y pose la
--   1re piste verte, OFFERTE, et seulement alors les clients arrivent. Les étapes se déduisent de l'état existant
--   (« L'héritage » marquée = réparé ; une piste valide = ouverte) : rien de stocké, un profil qui revient reprend à
--   la bonne étape. Piste posée : le téléski est accordé tout de suite (PadService.GrantLift, 0 €, chemin existant).
-- - Lot 4, Léa (décisions du créateur du 17/12) : le compteur EXISTANT des clients servis par le joueur
--   (onboarding.servedByHand, écrit par PadService) la DÉBLOQUE à LeaUnlockServed : elle vient attendre près du
--   guichet (« Léa veut travailler ici ! », une fois). On l'EMBAUCHE au PC : demande PostHire existante relayée par
--   CrewService (HandsOnTeam), place et prix jugés ici, puis CrewService.Hire (champ `crew` existant, inscription
--   avant l'argent ; figurant du guichet posé par CounterService). Embauchée, elle tamponne seule (LeaStamp, crédit
--   "Customer") et il vient LeaGroupSize clients par arrivée ; le joueur garde son appui au guichet. Son seul trait
--   (LeaTrait) s'améliore au PC par CrewService.Train, au prix de la boucle. Aucune clé de sauvegarde nouvelle.
-- - Lot 5, les prix du début (note du 17/12) : après la verte A, le PC vend UN achat à la fois, dans l'ordre de la
--   Config (verte B, porter 4 paires, skis neufs, 2e râtelier), puis Léa, puis la verte C après son niveau 1. Même
--   appui (CounterServe, aucune donnée du client) : HandsOnRules.Press dit l'achat et son prix (Config), l'achat est
--   inscrit dans l'état de la session (HandsOnRules.Buy) ET dans la sauvegarde AVANT le débit
--   (EconomyService.TryDebit, raison "Step"), les deux défaits si le débit est refusé. Sauvegarde (accord du
--   créateur du 2026-12-17) : champ FACULTATIF `handsOn` de Types/PlayerData (UN entier = nombre d'achats dans
--   l'ordre figé, Utilities/HandsOnSave), écrit ici seulement, par le profil chargé (PlayerDataService.GetProfile,
--   MarkDirty) ; sans profil chargé, aucun achat. À la reconnexion (interrupteur allumé), `restore` remet les achats
--   et leurs effets (prix par client, portée, 2e râtelier, tracés B et C) sans cinématique, sans annonce d'achat et
--   sans aucun mouvement d'argent. Interrupteur éteint : ce service ne démarre pas, le champ reste tel quel. Effets : ce que paie chaque client
--   (StampEach, SkisEach), la portée, un 2e râtelier posé près du tapis, les skis du râtelier qui changent de
--   couleur. Le trait de Léa (stocké comme avant par CrewService.Train) rend le forfait plus cher.
--   L'ordinateur (PC) : objet du décor en pièces simples près du tapis (place : HandsOnRules.Places), éteint au
--   départ, allumé par le serveur (un projecteur, écran clair ; le « bzzt » est joué par le client). Un appui au PC (même Remote CounterServe, place lue par le serveur) = l'achat de la piste
--   verte, par le chemin de la 1re plaque du Réveil (PadService.BuyForPc : inscription avant l'argent, débit par le
--   code existant, mêmes champs sauvegardés, AUCUNE clé nouvelle). « Piste ouverte » se déduit de SlopeService ;
--   ouverte, les clients repartent vers elle. Écran et mise en scène : Controllers/HandsOnPcController.
-- - Essai de caméra du geste (lot 2 D) : MET_Debug « HandsOnCamera » pose un attribut de session lu par
--   Controllers/HandsOnCameraController (affichage seulement).
-- - Journal : une ligne « [HandsOn] » à chaque étape (session, arrivée, client prêt, parti) et à chaque appui
--   (action, ou refus avec sa raison). Preuve sans joueur humain : MET_Debug « HandsOnProof » (Studio + store de test).
-- - « État avant argent » : la phase avance AVANT le crédit, sans yield entre les deux ; crédit par
--   EconomyService.Credit (raison "Customer"), montants entiers de la Config.
-- - Tant que l'interrupteur est allumé pour un joueur : encaissement automatique du guichet et plaques du Réveil
--   inactifs pour lui (gardes dans CounterService et PadService ; rien n'est supprimé).
-- - AUCUNE sauvegarde : état de session seulement (table `sessions`), effacé au départ du joueur. Seul le solde change,
--   par EconomyService.
-- - Affichage (objets provisoires en pièces simples) : clients = vrais personnages R15 aux TENUES des visiteurs
--   (CharacterRigService.NewVisitorFigure, à tour de rôle ; repli : gabarit du personnel coloré, puis pièce simple si
--   aucun gabarit n'est prêt), Léa qui attend = son gabarit « Lea » (le même qu'au guichet), mot au-dessus de chaque tête (« Forfait », « Skis »), râtelier en pièces simples, paires
--   empilées dans le dos du joueur, « +50 € » flottant, plus gros quand plusieurs clients paient d'un coup. Aucun
--   chiffre ni compteur à l'écran. Dossier Workspace.MET_HandsOn/<UserId>, créé à l'allumage.
--   Sons, vibration et mouvement du « +€ » : Controllers/HandsOnController (attributs Player HandsOn*).
-- - Passe de finition « servir un client » (2026-12-17, RENDU seulement : aucune règle, aucun montant, aucune
--   sauvegarde ne change) : les deux points du service (tampon, remise des skis) viennent de HandsOnRules.Places
--   (Config StampPoint / GivePoint) ; le râtelier est le modèle de l'Art (Config Models.Rack), les paires sont de vrais
--   skis (Models.Skis) TENUS DANS LA MAIN droite (soudés à RightHand ; R6 : Right Arm) : une paire debout contre
--   l'épaule, 2 à 4 en fagot sous le bras ; chaque client servi repart avec sa paire. Modèle absent : ancien objet
--   provisoire et UN avertissement. Ardoise « Clients servis : n / 20 » près du guichet jusqu'à l'embauche de Léa
--   (elle brille à 20, puis elle est retirée). Attributs en plus : Player HandsOnServed, HandsOnLeaCashed,
--   HandsOnIncomeNew ; chaque client (tag HandsOnCustomer) : HandsOnPhase, HandsOnCarry. Gestes et sons :
--   Controllers/HandsOnGestureController et Controllers/HandsOnController.
-- - Storyboard du 17/12 (règles pures : Utilities/HandsOnTrack, tests/unit/HandsOnTrack.spec) : la verte A posée au
--   PC suit le tracé Config GreenAPath (il suit le téléski raccourci, posé ensuite par PadService : LiftTopShare) ; les
--   vertes B et C restent hors du couloir du téléski ; le 1er skieur d'une piste achetée (B, C) est le dernier client
--   servi (gardé en bas de la piste au plus FirstSkierKeepSeconds, attribut SceneSkier du dossier : la
--   mini-cinématique ne montre pas son propre 1er skieur) ; le PC est sur le bureau de sa planque (UNE pièce en bois
--   construite ici, Config PcRoom ; vue 1re personne dedans : Controllers/HandsOnCameraController).
-- - Pas au sol (décision du créateur du 17/12 ; règles pures : Utilities/HandsOnGuide, tests/unit/HandsOnGuide.spec) :
--   à chaque pas de la boucle, le serveur choisit l'étape guidée (poser la piste, tamponner, prendre ou donner les skis,
--   embaucher Léa, acheter au PC) et dit si les pas sont à montrer : la 1re fois de chaque action, puis seulement s'il
--   ne la fait pas (Config Guide : délai sans avancer, éloignement). Attributs Player HandsOnGuide / HandsOnGuideAt,
--   dessinés par Controllers/HandsOnGuideController (UI/PadGuide). Actions apprises : mémo du joueur (`learnedBy`,
--   jusqu'à son départ ; remis à zéro par MET_Debug « HandsOnStart » et par un profil remis à neuf) + déduction de la
--   sauvegarde existante (piste ouverte, servedByHand, `handsOn`, Léa embauchée). Aucune Remote, aucun champ nouveau.
--   La réparation reste guidée comme avant (HeritageBoltController.GetBoltSpot).
--
-- API publique (serveur) :
--   HandsOnService.IsActive(player): boolean
--   HandsOnService.GetDebug(player): { [string]: any }?
-- - Ouverture « Marcel sur son banc » (2026-12-17) : jouée par le CLIENT au premier lancement quand l'attribut « HandsOn »
--   est posé (Controllers/CinematicController, Config/HandsOnOpening) ; « déjà vu » = accusé Arrival existant
--   (CinematicService). Ici : seulement MET_Debug « HandsOnOpening » (Studio) qui demande au client de la rejouer.
--   HandsOnService.Register(commands, resolvePlayer, noPlayer) / HandsOnService.Help   -- MET_Debug

local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Format = require(Shared.Utilities.Format)
local HandsOnCameraRules = require(Shared.Utilities.HandsOnCameraRules)
local HandsOnGuide = require(Shared.Utilities.HandsOnGuide)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnSave = require(Shared.Utilities.HandsOnSave)
local HandsOnShapes = require(Shared.Utilities.HandsOnShapes)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local HandsOnTrack = require(Shared.Utilities.HandsOnTrack)
local LeaBreak = require(Shared.Config.LeaBreak)
local LeaBreakRules = require(Shared.Utilities.LeaBreakRules)
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local PlayerData = require(Shared.Types.PlayerData)
local R15Rules = require(Shared.Utilities.R15Rules)
local SlopeRules = require(Shared.Utilities.SlopeRules)
local TrackModels = require(Shared.Utilities.TrackModels)
local World = require(Shared.Config.World)

local CharacterRigService = require(script.Parent.CharacterRigService)
local CounterService = require(script.Parent.CounterService)
local CrewService = require(script.Parent.CrewService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local ChestService = require(script.Parent.ChestService)
local CinematicService = require(script.Parent.CinematicService)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local LiftService = require(script.Parent.LiftService)
local MovementService = require(script.Parent.MovementService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PadService = require(script.Parent.PadService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)
local ValleyService = require(script.Parent.ValleyService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local FEATURE: FeatureGate.Feature = "HandsOnStart"
local TICK = 0.1 -- s : pas de la boucle du serveur
local FOLDER_NAME = "MET_HandsOn"
local GAIN_TAG = "HandsOnGain" -- BillboardGui « +25 € » (le client l'anime)
local RACK_TAG = "HandsOnRack" -- pièce d'ancrage du râtelier (le client y lit la place)
local COUNTER_TAG = "HandsOnCounter" -- pièce d'ancrage du tapis du guichet (idem)
local PC_TAG = "HandsOnPc" -- pièce d'ancrage devant l'écran du PC (invite et caméra du client)
local ROOM_TAG = "HandsOnRoom" -- boîte de l'intérieur de la planque du PC (vue 1re personne du client)
local SCENE_SKIER_ATTR = "SceneSkier" -- dossier : le 1er skieur de la piste achetée est le dernier client servi
local SKIER_START = 2.2 -- s après l'achat : départ des skieurs de la mini-cinématique (HandsOnPcController)
local SKIER_GLIDE = 1.2 -- s : descente jusqu'au bas de la piste (même durée que la mini-cinématique)
local STAND_TAG = "HandsOnStand" -- pièce d'ancrage au milieu du 1er rang des clients (caméra d'essai du client)
local GIVE_TAG = "HandsOnGive" -- pièce d'ancrage du point de remise des skis
local TRAY_TAG = "HandsOnTray" -- pièce d'ancrage du plateau du comptoir : le forfait y est posé (LookVector = vers le client)
-- Skis dans la main : soudure à place FIXE sur la pièce RightHand (elle suit la main quelle que soit l'animation, avec
-- Motor6D comme avec AnimationConstraint). La place est calculée pour le bras le long du corps (les axes de la main
-- sont alors ceux du personnage) : paire VERTICALE, épaisseur dans l'axe du regard (le plat vers l'arrière), talon
-- au-dessus du sol. Le bras est tenu le long du corps par le client du jeu (HandsOnPoses.Carry).
local PAIR_OUT = 0.3 -- studs : la paire est tenue juste à l'extérieur de la main
local PAIR_STACK = 0.4 -- fagot : écart entre deux paires, d'avant en arrière
local FIGURE_CARRY_ATTR = "HandsOnCarry" -- sur le modèle d'un client : "Pair" quand il tient sa paire
local CUSTOMER_TAG = "HandsOnCustomer" -- chaque client (gestes joués par le client du jeu)
local VIEW_HIDE_TAG = "HandsOnViewHide" -- pièces du guichet que le client cache à son joueur pendant la vue du tampon
local HOLD_ATTR = "HandsOnViewHold" -- essai MET_Debug « HandsOnView » : vue du tampon figée
local STAMP_TOOL_TAG = "HandsOnStampTool" -- le tampon posé sur le comptoir (modèle ; animé par le client du jeu)
local SLATE_TAG = "HandsOnSlate" -- ardoise « Clients servis : n / 20 »
local PHASE_ATTR = "HandsOnPhase" -- sur le modèle d'un client : sa phase (HandsOnRules.Phase)
local THANKS = table.freeze({ "Merci !", "Trop bien !", "Super !" }) -- bulle du client tamponné (provisoire)
local HANDOVER_REACH = 1.6 -- studs : la paire tendue est à cette distance du joueur (à bout de bras)
local HANDOVER_HEEL = 1.6 -- studs : hauteur de son talon pendant la remise (mains à hauteur d'épaule)
local GAIN_SIDE = 4.5 -- studs : écart entre les « +€ » de deux coups de tampon qui se suivent
local RELEASE_PAUSE = 0.7 -- s : lot fini sans dernier coup : « Merci ! », un instant, puis ils partent
local GIVE_WALK_SPEED = 9 -- studs/s : marche du client tamponné vers sa place d'attente des skis
local HAPPY_PAUSE = 0.9 -- s : le client reste sur place (joie) avant de partir ; pris sur son temps de départ
local CAMERA_ATTR = "HandsOnCamera" -- caméra du tampon, essais de session : "Off" | "Fov" | "Plongee" | "C" | "A" ; absent = vue du comptoir
local SHAPE_TOLERANCE = 1 -- studs : écart admis pour reconnaître la forme d'une piste posée (points sauvegardés)
local PROOF_WAIT = 45 -- s : attente la plus longue d'un client prêt, pour la preuve

-- Attributs Player lus par Controllers/HandsOnController (session seulement, jamais sauvegardés).
local ATTR = table.freeze({
	On = "HandsOn", -- boolean : boucle active pour ce joueur
	Stamp = "HandsOnStamp", -- number : clients qui attendent leur tampon
	Skis = "HandsOnSkis", -- number : clients qui attendent leurs skis
	Carry = "HandsOnCarry", -- number : paires sur le dos
	CarryMax = "HandsOnCarryMax", -- number : portée (paires)
	PaidSeq = "HandsOnPaidSeq", -- number : +1 à chaque paiement
	PaidCents = "HandsOnPaidCents", -- number : montant du dernier paiement
	PaidCount = "HandsOnPaidCount", -- number : clients payés par ce paiement (effet plus fort)
	PaidKind = "HandsOnPaidKind", -- string : "Stamp" | "Give" | "Lea"
	LeaBonus = "HandsOnLeaBonus", -- number : bonus versé au retour de pause de Léa (posé AVANT LeaBonusSeq)
	LeaBonusSeq = "HandsOnLeaBonusSeq", -- number : +1 à chaque bonus (message « Léa te remercie »)
	LotStep = "HandsOnLotStep", -- number : rang du dernier coup de tampon dans son lot (1, 2, 3…)
	LotLeft = "HandsOnLotLeft", -- number : coups qui restent dans le lot en cours (0 : aucun lot)
	Pc = "HandsOnPc", -- boolean : le PC est allumé
	PcOffer = "HandsOnPcOffer", -- string? : seul achat proposé ("GreenSlope"), absent = rien à vendre
	PcPrice = "HandsOnPcPrice", -- number : prix de cet achat
	BuySeq = "HandsOnBuySeq", -- number : +1 à chaque achat réussi au PC (mise en scène du client)
	PcAfford = "HandsOnPcAfford", -- boolean : le solde couvre le prix (affichage : prix grisé sinon)
	Lea = "HandsOnLea", -- string : "Locked" | "Ready" (débloquée) | "Hired"
	LeaLevel = "HandsOnLeaLevel", -- number : niveau de son trait (0..LeaLevels)
	LeaPrice = "HandsOnLeaPrice", -- number? : prix du seul bouton (embauche, ou niveau suivant) ; absent : plus rien
	LeaAfford = "HandsOnLeaAfford", -- boolean : le solde couvre ce prix
	LeaSeq = "HandsOnLeaSeq", -- number : +1 au moment où elle se débloque (« Léa veut travailler ici ! »)
	Shapes = "HandsOnShapes", -- boolean : interrupteur de session du choix de forme (MET_Debug « HandsOnShapes »)
	ShapePick = "HandsOnShapePick", -- string : forme retenue par le serveur pour la pose à venir ("S" | "Soft")
	Shape = "HandsOnShape", -- string : forme de la verte A posée ("S" | "Soft"), retrouvée par ses points
	Bought = "HandsOnBought", -- string : achats du PC faits dans la session, séparés par des virgules ("" : aucun)
	BuyItem = "HandsOnBuyItem", -- string : dernier achat réussi au PC (posé AVANT BuySeq)
	Advised = "HandsOnAdvised", -- string? : où est l'achat « conseillé » ("Map" | "Team"), absent = aucun
	TeamSeq = "HandsOnTeamSeq", -- number : +1 à chaque embauche ou amélioration réussie
	Served = "HandsOnServed", -- number : clients servis en entier (0..LeaUnlockServed), pour « n / 20 »
	LeaCashed = "HandsOnLeaCashed", -- boolean : Léa a encaissé seule au moins une fois dans la session (« €/s »)
	-- number : ce que Léa encaisse seule, en centimes par minute (moyenne glissante, HandsOnRules.LeaIncome) : c'est
	-- le « €/s » du HUD sous la boucle (UI/IncomeLine). Affichage seulement.
	Income = "HandsOnIncomePerMinute",
	IncomeNew = "HandsOnIncomeNew", -- boolean : elle a été embauchée dans CETTE session (« Nouveau ! » du « €/s »)
	-- Pas au sol (décision du créateur du 17/12, Utilities/HandsOnGuide) : étape guidée et endroit où mènent les pas,
	-- posés seulement quand les pas sont à montrer (absents sinon). Lus par Controllers/HandsOnGuideController.
	Guide = "HandsOnGuide", -- string? : "Slope" | "Stamp" | "Give" | "Take" | "Hire" | "Shop"
	GuideAt = "HandsOnGuideAt", -- Vector3? : endroit dans le monde (tampon, remise, râtelier, PC)
})

local WOOD = Color3.fromHex("7A5433")
local PC_OFF = Color3.fromHex("1C1F26")
local PC_ON = Color3.fromHex("BFE3F2")
local SKI_COLORS = { Color3.fromHex("C8372D"), Color3.fromHex("1B2A4E"), Color3.fromHex("E8B23A") }
-- Skis neufs (achat du PC) : les paires du râtelier changent de couleur.
local NEW_SKI_COLORS = { Color3.fromHex("19C3B1"), Color3.fromHex("F5F7FA"), Color3.fromHex("FF7A1A") }
local TRACK_STEP = 12 -- studs : échantillonnage du tracé des vertes B et C
local LEA_LOOK = table.freeze({
	skin = Color3.fromHex("E8BE9E"),
	jacket = Color3.fromHex("2F8F6B"),
	pants = Color3.fromHex("2B2118"),
})
local TEAM_MIN_SECONDS = 0.6 -- deux demandes d'équipe sont séparées d'au moins ce délai (double appui)
local CUSTOMER_LOOK = table.freeze({
	skin = Color3.fromHex("E0B08C"),
	jacket = Color3.fromHex("C8372D"),
	pants = Color3.fromHex("2B3A55"),
})

-- Forme d'une paire : `align` la met debout (longueur verticale, épaisseur d'avant en arrière) ; `center` = milieu
-- des skis une fois alignés ; `length` = leur longueur.
type PairShape = { align: CFrame, center: Vector3, length: number }

type Figure = { model: Model, bubble: TextLabel?, tween: Tween?, skis: Model? }

type Session = {
	state: HandsOnRules.State,
	index: number,
	layoutOn: boolean,
	folder: Folder,
	stampStuds: Vector2, -- plan local, studs : point « tampon »
	line: HandsOnRules.CounterLine, -- plan local, studs : ligne du comptoir (tampon derrière, remise devant)
	giveSlots: { Vector3 }, -- monde : places d'attente des skis, dans l'ordre (1 = la plus proche du comptoir)
	giveOrder: { number }, -- clients qui attendent leurs skis, dans l'ordre d'arrivée : le n-ième tient la place n
	tray: BasePart?, -- ancre du plateau du comptoir
	trayExact: boolean, -- l'ancre a été posée d'après la vraie pièce du plateau
	giveStuds: Vector2, -- plan local, studs : point « remise des skis »
	slate: BasePart?, -- ardoise « n / 20 » (retirée à l'embauche de Léa)
	slateLabels: { TextLabel }, -- le chiffre, une étiquette par face
	slateShown: string, -- dernier texte écrit sur l'ardoise
	leaCashed: boolean, -- Léa a encaissé seule dans cette session
	leaSince: number?, -- heure de sa 1re encaisse (« €/s »)
	leaIncome: { HandsOnRules.IncomeSample }, -- ses encaisses récentes (« €/s », affichage seulement)
	thanks: { [number]: string }, -- bulle des clients d'un lot fini (par id) : "" (rien) jusqu'à la frappe, puis « Merci ! »
	stampPlan: HandsOnCameraRules.Plan?, -- instants du lot chez le joueur, au plus tard (bulles et départ des clients)
	incomeNew: boolean, -- Léa embauchée dans cette session
	rackStuds: Vector2,
	points: { [string]: Vector3 }, -- monde : stand, leaveSide, leaveEnd, rack, mat, counter
	slots: { Vector3 }, -- monde : place de chaque rang de la file
	pcStuds: Vector2, -- plan local, studs
	rack2Studs: Vector2, -- plan local, studs : place du 2e râtelier (compte seulement une fois acheté)
	offerPrice: number, -- prix de l'achat proposé sur la Carte (0 : rien ou offert)
	restored: boolean, -- achats sauvegardés relus (une fois, dès que le profil est chargé)
	leaveSideStuds: Vector2, -- plan local, studs : 1er point du départ (bout du comptoir, côté location)
	slopeEnds: { Vector2 }, -- plan local, studs : les deux bouts du tracé de la piste verte
	pcScreen: BasePart?,
	pcLight: Light?,
	-- Storyboard du 17/12 : dernier client servi (numéro, heure) et son personnage, gardé en bas de la piste après son
	-- départ ; il sera le 1er skieur de la prochaine piste achetée (HandsOnTrack.FirstSkier).
	lastServed: HandsOnTrack.Served?,
	parked: { id: number, figure: Figure }?,
	pcShown: boolean, -- le PC est montré allumé
	buySeq: number,
	leaShown: string, -- dernier état de Léa montré ("" : rien encore)
	leaFigure: Model?, -- Léa qui attend près du guichet (débloquée, pas embauchée)
	leaSeq: number,
	leaBreak: LeaBreakRules.Break, -- pause café (Features.LeaBreak)
	leaAway: { figure: Figure, home: CFrame }?, -- Léa partie en pause : son figurant du guichet et sa place
	teamSeq: number,
	lastTeamAt: number,
	arrivals: { Vector3 }, -- monde : où apparaît le client de chaque place
	figures: { [number]: Figure }, -- par numéro de client
	carry: Model?,
	carryCount: number, -- paires montrées dans la main
	carryFresh: boolean, -- paires montrées aux couleurs des skis neufs
	paidSeq: number,
	creditRefused: boolean,
	shape: HandsOnShapes.Id, -- forme choisie pour la pose de la verte A (session ; "S" = tracé actuel)
	shapeRead: boolean, -- forme de la piste posée déjà lue
	guide: HandsOnGuide.Track, -- pas au sol : étape guidée, depuis quand, montrés ou non
	guideShown: string, -- dernière étape publiée ("" : aucun pas)
	guideAt: Vector3?, -- dernier endroit publié
}

local HandsOnService = {}

local sessions: { [Player]: Session } = {}
local proving: { [Player]: boolean } = {}
-- Interrupteur de session du choix de forme (MET_Debug « HandsOnShapes », Studio + store de test) : éteint par défaut.
local shapesOn: { [Player]: boolean } = {}
-- Pas au sol : actions déjà faites par le joueur (Utilities/HandsOnGuide), gardées jusqu'à son départ, même si la session
-- repart (vallée changée, sauvegarde relue). Le reste se déduit de la sauvegarde existante (HandsOnGuide.Derive).
local learnedBy: { [Player]: HandsOnGuide.Learned } = {}

local function log(player: Player, text: string)
	print(`[HandsOn] {player.UserId} : {text}`)
end

-- Tracé de la verte A de la boucle (storyboard du 17/12 : il suit le téléski raccourci), studs du plan local. Il
-- remplace ici le tracé conseillé de la plaque (NewStartLayout.GuideSlopeStuds), qui reste celui du jeu sans la boucle.
local function greenAGuide(): { Vector2 }
	return HandsOnTrack.GreenAStuds(World.StudsPerMeter)
end

-- ===== Pièces simples =====

local function part(parent: Instance, name: string, cframe: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local function anchor(parent: Instance, name: string, at: Vector3): Part
	local p = part(parent, name, CFrame.new(at), Vector3.new(1, 1, 1), Color3.new(1, 1, 1))
	p.Transparency = 1
	return p
end

-- Modèle de l'Art absent : UN avertissement par chemin, puis l'appelant garde son objet provisoire.
local missing: { [string]: boolean } = {}

local function warnMissing(path: string)
	if not missing[path] then
		missing[path] = true
		warn(`[HandsOn] modèle {path} absent de MET_Assets : objet provisoire gardé`)
	end
end

local function endsWith(name: string, suffix: string): boolean
	return string.sub(name, -#suffix) == suffix
end

-- Pièces colorées du râtelier de l'Art (une pièce par couleur de skis), dans un ordre fixe : « skis neufs » les
-- repeint (attribut Pair, comme les skis provisoires).
local RACK_SKI_PIECES = { "_Red", "_PisteBlue", "_Yellow", "_Orange", "_PisteGreen", "_PisteBlack" }

-- Râtelier de l'Art (Config Models.Rack) : pivot au sol au centre, façade (-Z) tournée vers `face`. Seul le bois
-- garde sa collision (comme les poteaux de l'ancien) ; aucune pièce ne répond aux rayons ni aux contacts. nil : absent.
local function artRack(frame: CFrame, colors: { Color3 }?): Model?
	local path = HandsOnStart.Models.Rack
	local ok, made = pcall(BuildingModels.CreateFromAsset, "Rack", { path })
	if not ok or made == nil then
		warnMissing(path)
		return nil
	end
	local model = made :: Model
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = item.CanCollide and endsWith(item.Name, "_WoodDark")
			item.CanQuery = false
			item.CanTouch = false
			for index, suffix in RACK_SKI_PIECES do
				if endsWith(item.Name, suffix) then
					item:SetAttribute("Pair", index)
					if colors then
						item.Color = colors[(index - 1) % #colors + 1]
					end
				end
			end
		end
	end
	model:PivotTo(frame)
	return model
end

-- Râtelier : le modèle de l'Art ; absent, l'ancien provisoire (deux poteaux, une barre, trois paires debout).
local function buildRack(folder: Folder, at: Vector3, face: Vector3, colors: { Color3 }?): Part
	local flat = Vector3.new(face.X, 0, face.Z)
	local frame = if flat.Magnitude > 0.05 then CFrame.lookAt(at, at + flat) else CFrame.new(at)
	local art = artRack(frame, colors)
	if art then
		art.Parent = folder
		local artHold = anchor(folder, "RackAnchor", at + Vector3.new(0, 3, 0))
		artHold:AddTag(RACK_TAG)
		return artHold
	end
	local model = Instance.new("Model")
	model.Name = "Rack"
	for _, x in { -3, 3 } do
		local post = part(model, "Post", frame * CFrame.new(x, 2, 0), Vector3.new(0.5, 4, 0.5), WOOD)
		post.CanCollide = true
	end
	part(model, "Bar", frame * CFrame.new(0, 3.6, 0), Vector3.new(6.5, 0.4, 0.4), WOOD)
	for i, color in colors or SKI_COLORS do
		local x = (i - 2) * 1.7
		for _, dx in { -0.25, 0.25 } do
			local ski = part(
				model,
				"Ski",
				frame * CFrame.new(x + dx, 2.7, -0.35) * CFrame.Angles(math.rad(8), 0, 0),
				Vector3.new(0.35, 5.4, 0.1),
				color
			)
			ski:SetAttribute("Pair", i)
		end
	end
	model.Parent = folder
	local hold = anchor(folder, "RackAnchor", at + Vector3.new(0, 3, 0))
	hold:AddTag(RACK_TAG)
	return hold
end

-- Mobilier de la planque (nuit du 18/12) : modèles de l'Art copiés depuis MET_Assets (6 au plus, budget mobile),
-- 1er chemin présent de chaque liste. Absent : l'ancien bloc reste (bureau, lampe) ou rien (les autres).
local ROOM_FURNITURE = table.freeze({
	-- Table longue d'abord (10 × 3,72 × 3,5 : tassée en largeur, vrai bureau) ; ControlDesk faisait petite console.
	Desk = { "KitInterior/MET_KitIn_TableLong", "Tree/MET_Tree_StampDesk", "Tree/MET_Tree_ControlDesk" },
	Chair = { "KitInterior/MET_KitIn_Chair_Inn" },
	Shelf = { "KitInterior/MET_KitIn_HelmetShelf" },
	Lamp = { "KitInterior/MET_KitIn_FloorLamp", "KitInterior/MET_KitIn_Nightstand_Lamp" },
	Rug = { "KitInterior/MET_KitIn_Rug_8" },
	Stove = { "KitInterior/MET_KitIn_Stove_Iron" },
})

type Furnish = {
	paths: { string },
	fit: Vector3, -- largeur, hauteur, profondeur au plus (axes du modèle, avant rotation), en studs
	exactHeight: boolean, -- vrai : hauteur visée exactement (agrandi si besoin), plafonnée par largeur et profondeur
	turn: number, -- degrés autour de Y ; 0 : façade (-Z) vers la porte
	place: (Vector3) -> Vector3, -- taille tournée -> centre de l'emprise au sol, repère de la pièce
	solid: boolean, -- collision gardée (telle qu'importée)
	squashX: boolean?, -- vrai : échelle par hauteur et profondeur seulement, puis largeur ramenée à fit.X sur X seul
}

-- Tasse un modèle sur son axe X (repère de sa boîte englobante) : positions et tailles des pièces alignées multipliées
-- par k (< 1). Une pièce penchée garde sa taille, seule sa place se resserre.
local function squashModelX(model: Model, k: number)
	local box = model:GetBoundingBox()
	local axis = box.RightVector
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local rel = box:ToObjectSpace(item.CFrame)
			local size = item.Size
			if math.abs(item.CFrame.RightVector:Dot(axis)) > 0.99 then
				size = Vector3.new(size.X * k, size.Y, size.Z)
			elseif math.abs(item.CFrame.UpVector:Dot(axis)) > 0.99 then
				size = Vector3.new(size.X, size.Y * k, size.Z)
			elseif math.abs(item.CFrame.LookVector:Dot(axis)) > 0.99 then
				size = Vector3.new(size.X, size.Y, size.Z * k)
			end
			item.Size = size
			item.CFrame = box * CFrame.new(rel.X * k, rel.Y, rel.Z) * rel.Rotation
		end
	end
end

-- Meuble de l'Art : COPIE du modèle (la source n'est jamais touchée), lumières et scripts retirés, pièces ancrées sans
-- contact ni rayon, réduit par ScaleTo pour tenir dans `fit`, posé sur le sol de la pièce. nil : absent.
local function furnish(parent: Instance, frame: CFrame, spec: Furnish): (Model?, Vector3)
	local source: Instance? = nil
	for _, path in spec.paths do
		source = BuildingModels.FindAsset(path)
		if source then
			break
		end
	end
	if source == nil or not source:IsA("Model") then
		warnMissing(spec.paths[1])
		return nil, Vector3.zero
	end
	local model = source:Clone() :: Model
	for _, item in model:GetDescendants() do
		if item:IsA("Light") or item:IsA("BaseScript") then
			item:Destroy() -- UNE seule lumière dans la planque : celle de la lampe, posée par buildRoom
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = spec.solid and item.CanCollide
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local _, size = model:GetBoundingBox()
	if size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
		model:Destroy()
		return nil, Vector3.zero
	end
	local scale = math.min(spec.fit.X / size.X, spec.fit.Y / size.Y, spec.fit.Z / size.Z)
	if spec.squashX then
		scale = math.min(spec.fit.Y / size.Y, spec.fit.Z / size.Z) -- la largeur est tassée ensuite
	end
	if not spec.exactHeight then
		scale = math.min(scale, 1) -- seulement réduit
	end
	if math.abs(scale - 1) > 1e-3 then
		model:ScaleTo(model:GetScale() * scale)
	end
	size *= scale
	if spec.squashX and size.X > spec.fit.X then
		squashModelX(model, spec.fit.X / size.X)
		size = Vector3.new(spec.fit.X, size.Y, size.Z)
	end
	local c, s = math.abs(math.cos(math.rad(spec.turn))), math.abs(math.sin(math.rad(spec.turn)))
	local turned = Vector3.new(c * size.X + s * size.Z, size.Y, s * size.X + c * size.Z)
	local spot = spec.place(turned)
	model:PivotTo(frame * CFrame.new(spot) * CFrame.Angles(0, math.rad(spec.turn), 0))
	-- Le pivot de l'Art n'est pas toujours au sol au centre : on recale la boîte englobante sur le point visé.
	local box, boxSize = model:GetBoundingBox()
	local bottom = box.Position - Vector3.new(0, boxSize.Y / 2, 0)
	model:PivotTo(model:GetPivot() + ((frame * spot) - bottom))
	model.Parent = parent
	return model, turned
end

-- Planque du PC (storyboard du 17/12) : UNE pièce en bois (murs, sol, toit en pièces simples), meublée de modèles de
-- l'Art (ROOM_FURNITURE : bureau, chaise, étagère, lampe, tapis, poêle ; blocs d'avant si absents), UNE PointLight
-- faible dans la lampe, allumée avec le PC. `center` : centre du sol ; `door` : sens de la porte (vers le tapis).
-- Repère : -Z = porte, +Z = mur du fond (bureau contre lui).
-- Murs, sol, toit et bureau ont une collision ; les petits objets n'en ont pas. Ancres : PcAnchor sur l'écran (son
-- LookVector regarde la porte : invite et caméra du client, place du PC lue par le serveur à l'appui) ; RoomAnchor,
-- boîte de l'intérieur (tag HandsOnRoom : vue 1re personne, Controllers/HandsOnCameraController).
local function buildRoom(folder: Folder, center: Vector3, door: Vector3): (BasePart, PointLight)
	local spec = HandsOnStart.PcRoom
	local flat = Vector3.new(door.X, 0, door.Z)
	local frame = if flat.Magnitude > 0.05 then CFrame.lookAt(center, center + flat) else CFrame.new(center)
	local w, h, t, d = spec.InsideStuds, spec.HeightStuds, 0.4, spec.DoorStuds
	local doorHeight = math.min(7.5, h - 1)
	local model = Instance.new("Model")
	model.Name = "PcRoom"
	local plank = Color3.fromHex("8A5F3C")
	local function solid(name: string, at: CFrame, size: Vector3, color: Color3, material: Enum.Material): Part
		local made = part(model, name, frame * at, size, color)
		made.Material = material
		made.CanCollide = true
		made.CastShadow = true
		return made
	end
	-- Pièce : sol, 3 murs pleins, mur de la porte en 2 morceaux et un linteau, toit enneigé (8 pièces).
	local outer = w + 2 * t
	solid(
		"Floor",
		CFrame.new(0, 0.1, 0),
		Vector3.new(outer, 0.2, outer),
		Color3.fromHex("6B4A2E"),
		Enum.Material.WoodPlanks
	)
	solid("WallBack", CFrame.new(0, h / 2, w / 2 + t / 2), Vector3.new(outer, h, t), plank, Enum.Material.WoodPlanks)
	solid("WallLeft", CFrame.new(-(w / 2 + t / 2), h / 2, 0), Vector3.new(t, h, w), plank, Enum.Material.WoodPlanks)
	solid("WallRight", CFrame.new(w / 2 + t / 2, h / 2, 0), Vector3.new(t, h, w), plank, Enum.Material.WoodPlanks)
	local piece = (outer - d) / 2
	for _, way in { -1, 1 } do
		solid(
			if way < 0 then "WallFrontL" else "WallFrontR",
			CFrame.new(way * (d / 2 + piece / 2), h / 2, -(w / 2 + t / 2)),
			Vector3.new(piece, h, t),
			plank,
			Enum.Material.WoodPlanks
		)
	end
	solid(
		"Lintel",
		CFrame.new(0, doorHeight + (h - doorHeight) / 2, -(w / 2 + t / 2)),
		Vector3.new(d, h - doorHeight, t),
		plank,
		Enum.Material.WoodPlanks
	)
	solid(
		"Roof",
		CFrame.new(0, h + 0.25, 0),
		Vector3.new(outer + 1, 0.5, outer + 1),
		Color3.fromHex("F2F5F8"),
		Enum.Material.Snow
	)
	-- Bureau contre le mur du fond, sous l'écran (PcAnchor ne bouge pas) : table de l'Art à hauteur d'avatar (dessus à
	-- ~3 studs, plateau ~5,8 × 2,8, tassée en largeur) ; absent, plateau et deux pieds (3 pièces).
	local deskZ = spec.ScreenBackStuds + 0.4 -- milieu du plateau, un peu derrière l'écran
	local deskTop = 2.9 -- plateau du bloc de secours (dessous) ; fixe aussi la hauteur de l'écran et de PcAnchor
	local floorY = 0.2 -- dessus du plancher
	local back = w / 2 - 0.05
	local desk, deskSize = furnish(model, frame, {
		paths = ROOM_FURNITURE.Desk,
		fit = Vector3.new(5.8, 3 - floorY, 2.9),
		exactHeight = true,
		turn = 0,
		place = function(size: Vector3): Vector3
			return Vector3.new(0, floorY, back - size.Z / 2)
		end,
		solid = true,
		squashX = true,
	})
	if desk == nil then
		solid("DeskTop", CFrame.new(0, deskTop, deskZ), Vector3.new(5, 0.3, 2.4), WOOD, Enum.Material.Wood)
		for _, x in { -2.2, 2.2 } do
			solid(
				"DeskLeg",
				CFrame.new(x, (deskTop - 0.15) / 2, deskZ),
				Vector3.new(0.3, deskTop - 0.15, 2.2),
				WOOD,
				Enum.Material.Wood
			)
		end
	end
	local deskFront = if desk then back - deskSize.Z else deskZ - 1.2
	-- Dessus RÉEL du bureau (boîte englobante, repère de la pièce) : clavier, tasse, photo, casque et pied de l'écran
	-- y sont posés.
	local top = deskTop + 0.15
	if desk then
		local box, boxSize = desk:GetBoundingBox()
		top = frame:PointToObjectSpace(box.Position).Y + boxSize.Y / 2
	end
	-- Chaise face au bureau, centrée devant, un peu glissée dessous (dossier bas : l'écran reste visible de la porte).
	furnish(model, frame, {
		paths = ROOM_FURNITURE.Chair,
		fit = Vector3.new(2.2, 3.5, 2.2),
		exactHeight = false,
		turn = 180,
		place = function(size: Vector3): Vector3
			return Vector3.new(0, floorY, deskFront - size.Z / 2 + 0.4)
		end,
		solid = false,
	})
	-- Étagère à casques contre le mur de gauche, tournée vers la pièce.
	furnish(model, frame, {
		paths = ROOM_FURNITURE.Shelf,
		fit = Vector3.new(4, 6.5, 1.6),
		exactHeight = false,
		turn = -90,
		place = function(size: Vector3): Vector3
			return Vector3.new(-w / 2 + size.X / 2 + 0.05, floorY, 0.3)
		end,
		solid = false,
	})
	-- Tapis au milieu, entre la porte et le bureau.
	furnish(model, frame, {
		paths = ROOM_FURNITURE.Rug,
		fit = Vector3.new(6, 0.6, 4.5),
		exactHeight = false,
		turn = 0,
		place = function(_size: Vector3): Vector3
			return Vector3.new(0, floorY, -0.4)
		end,
		solid = false,
	})
	-- Petit poêle contre le mur de droite, côté porte, tourné vers la pièce.
	furnish(model, frame, {
		paths = ROOM_FURNITURE.Stove,
		fit = Vector3.new(2.5, 4.5, 2.5),
		exactHeight = false,
		turn = 90,
		place = function(size: Vector3): Vector3
			return Vector3.new(w / 2 - size.X / 2 - 0.4, floorY, -1.8)
		end,
		solid = false,
	})
	-- Lampe sur pied dans le coin du fond à droite (à côté du bureau).
	local lamp = furnish(model, frame, {
		paths = ROOM_FURNITURE.Lamp,
		fit = Vector3.new(1.6, 5.5, 1.6),
		exactHeight = false,
		turn = 0,
		place = function(size: Vector3): Vector3
			return Vector3.new(w / 2 - size.X / 2 - 0.3, floorY, back - size.Z / 2 - 0.25)
		end,
		solid = false,
	})
	-- Écran à bords bois posé sur le bureau (4 pièces) : cadre, dalle (sombre, claire quand le PC s'allume), cou et
	-- pied. Son centre reste celui de PcAnchor (caméra et invite E) : seul le cadre rétrécit.
	local screenZ = spec.ScreenBackStuds
	local screenY = deskTop + 0.15 + 1.3
	local frameHeight = 2.1
	part(
		model,
		"ScreenFrame",
		frame * CFrame.new(0, screenY, screenZ + 0.12),
		Vector3.new(3.2, frameHeight, 0.22),
		WOOD
	).Material =
		Enum.Material.Wood
	local screen = part(model, "Screen", frame * CFrame.new(0, screenY, screenZ), Vector3.new(2.9, 1.8, 0.06), PC_OFF)
	local neckHeight = math.max(screenY - frameHeight / 2 - top, 0.1) + 0.1 -- du plateau au bas du cadre
	part(
		model,
		"ScreenNeck",
		frame * CFrame.new(0, top + neckHeight / 2, screenZ + 0.3),
		Vector3.new(0.35, neckHeight, 0.15),
		WOOD
	).Material =
		Enum.Material.Wood
	part(model, "ScreenFoot", frame * CFrame.new(0, top + 0.04, screenZ + 0.35), Vector3.new(1.2, 0.08, 0.5), WOOD).Material =
		Enum.Material.Wood
	-- UNE PointLight chaude et faible, allumée avec le PC : sous l'abat-jour de la lampe de l'Art (pièce invisible
	-- près du haut) ; absente, lampe de bureau d'avant (1 pièce, abat-jour lumineux).
	local shade: Part
	if lamp then
		local box, boxSize = lamp:GetBoundingBox()
		shade = anchor(model, "LampGlow", box.Position + Vector3.new(0, boxSize.Y / 2 - 0.6, 0))
		shade.Size = Vector3.new(0.4, 0.4, 0.4)
	else
		shade = part(
			model,
			"LampShade",
			frame * CFrame.new(2, deskTop + 0.55, deskZ + 0.5),
			Vector3.new(0.8, 0.9, 0.8),
			Color3.fromHex("FFD58A")
		)
		shade.Shape = Enum.PartType.Cylinder
		shade.CFrame = frame * CFrame.new(2, deskTop + 0.55, deskZ + 0.5) * CFrame.Angles(0, 0, math.rad(90))
		shade.Material = Enum.Material.Neon
	end
	local light = Instance.new("PointLight")
	light.Brightness = spec.LampBrightness
	light.Range = spec.LampRange
	light.Color = Color3.fromHex("FFE2A8")
	light.Shadows = false
	light.Enabled = false
	light.Parent = shade
	-- Petits objets (6 pièces, sans collision) posés sur le dessus réel (`top`) : clavier, tasse, photo, casque.
	part(
		model,
		"Keyboard",
		frame * CFrame.new(0, top + 0.05, deskZ - 0.85),
		Vector3.new(2.2, 0.1, 0.6),
		Color3.fromHex("3A3A3A")
	)
	local mug = part(
		model,
		"Mug",
		frame * CFrame.new(-2, top + 0.3, deskZ - 0.8) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(0.6, 0.5, 0.5),
		Color3.fromHex("C8372D")
	)
	mug.Shape = Enum.PartType.Cylinder
	part(
		model,
		"Photo",
		frame * CFrame.new(-2.1, top + 0.45, deskZ + 0.6) * CFrame.Angles(math.rad(-12), math.rad(20), 0),
		Vector3.new(0.8, 0.9, 0.08),
		Color3.fromHex("E8D9B5")
	).Material =
		Enum.Material.Wood
	local headset = frame * CFrame.new(1.9, top + 0.35, deskZ - 0.8)
	part(model, "HeadsetBand", headset, Vector3.new(1, 0.12, 0.16), Color3.fromHex("1B2A4E"))
	for _, x in { -0.5, 0.5 } do
		local ear = part(
			model,
			"HeadsetEar",
			headset * CFrame.new(x, -0.25, 0),
			Vector3.new(0.4, 0.4, 0.4),
			Color3.fromHex("1B2A4E")
		)
		ear.Shape = Enum.PartType.Ball
	end
	model.Parent = folder
	local hold = anchor(folder, "PcAnchor", center)
	hold.CFrame = frame * CFrame.new(0, screenY, screenZ) -- LookVector du repère : vers la porte (le joueur)
	hold:AddTag(PC_TAG)
	local inside = anchor(folder, "RoomAnchor", center)
	inside.Size = Vector3.new(w, h, w)
	inside.CFrame = frame * CFrame.new(0, h / 2, 0)
	inside:AddTag(ROOM_TAG)
	return screen, light
end

-- ===== Clients (figurants) =====

local function setClip(model: Model?, clip: string)
	if model then
		model:SetAttribute(R15Rules.NpcClipAttribute, clip)
	end
end

local figureSerial = 0 -- tenues des visiteurs à tour de rôle (un client sur l'autre change de tenue)

-- Bulle au-dessus d'un personnage (cachée au départ).
local function newBubble(root: BasePart): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Ask"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(5, 1.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 160
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Word"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromHex("FFF8E7")
	label.BackgroundTransparency = 0.1
	label.TextColor3 = Color3.fromHex("2B2118")
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = label
	label.Parent = gui
	gui.Parent = root
	return label
end

local function newFigure(): Figure
	figureSerial += 1
	-- Règle du créateur : un PNJ est un vrai personnage Roblox. Tenue d'un visiteur d'abord ; sinon le gabarit du
	-- personnel coloré (R15 aussi).
	local model = CharacterRigService.NewVisitorFigure(figureSerial, { clip = "Walk" })
		or CharacterRigService.NewFigure(HandsOnStart.CustomerRig, { paint = CUSTOMER_LOOK, clip = "Walk" })
	if model == nil then
		-- AUCUN gabarit prêt (serveur qui démarre) : pièce simple, pour que la boucle reste jouable.
		local fallback = Instance.new("Model")
		local body = part(fallback, "Body", CFrame.new(), Vector3.new(2, 5, 1.2), CUSTOMER_LOOK.jacket)
		body.PivotOffset = CFrame.new(0, -2.5, 0)
		fallback.PrimaryPart = body
		model = fallback
	end
	local figure = model :: Model
	figure.Name = "Customer"
	figure:AddTag(CUSTOMER_TAG)
	local root = figure.PrimaryPart :: BasePart
	local label = newBubble(root)
	return { model = figure, bubble = label, tween = nil, skis = nil }
end

local function pivotAt(at: Vector3, toward: Vector3): CFrame
	local flat = Vector3.new(toward.X - at.X, 0, toward.Z - at.Z)
	if flat.Magnitude < 0.05 then
		return CFrame.new(at)
	end
	return CFrame.lookAt(at, at + flat)
end

local function stopTween(figure: Figure)
	local tween = figure.tween
	if tween then
		tween:Cancel()
		tween:Destroy()
		figure.tween = nil
	end
end

-- Marche en ligne droite de la place actuelle vers `to`, en `seconds` (racine ancrée : une seule écriture répliquée).
local function walk(figure: Figure, to: Vector3, seconds: number, after: (() -> ())?)
	local model = figure.model
	local root = model.PrimaryPart
	if root == nil or model.Parent == nil then
		return
	end
	stopTween(figure)
	local from = model:GetPivot().Position
	model:PivotTo(pivotAt(from, to))
	local goal = pivotAt(to, to + (to - from)) * root.PivotOffset:Inverse()
	local tween = TweenService:Create(root, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = goal })
	figure.tween = tween
	if after then
		tween.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed and figure.tween == tween then
				after()
			end
		end)
	end
	tween:Play()
end

-- ===== Pause café de Léa (décision du créateur du 2026-12-18, Config/LeaBreak) =====

-- Son figurant du guichet retrouve sa place tout de suite (retour fini, session arrêtée).
local function leaHome(session: Session)
	local away = session.leaAway
	if away == nil then
		return
	end
	session.leaAway = nil
	stopTween(away.figure)
	if away.figure.model.Parent ~= nil then
		away.figure.model:PivotTo(away.home)
		setClip(away.figure.model, "Idle")
	end
end

local function leaSays(figure: Figure, word: string?)
	local label = figure.bubble
	local gui = if label then label.Parent else nil
	if label and gui and gui:IsA("BillboardGui") then
		label.Text = word or ""
		gui.Enabled = word ~= nil
	end
end

-- Elle va où elle attendait avant son embauche (points.lea), puis revient. Guichet refait entre-temps : le nouveau
-- figurant est déjà à sa place, rien à ramener.
local function leaLeaves(player: Player, session: Session)
	leaHome(session)
	local model = CounterService.GetLea(player)
	local root = if model then model.PrimaryPart else nil
	local at = session.points.lea
	if model == nil or root == nil or at == nil then
		return
	end
	local old = root:FindFirstChild("Ask")
	if old then
		old:Destroy()
	end
	local figure: Figure = { model = model, bubble = newBubble(root), tween = nil, skis = nil }
	session.leaAway = { figure = figure, home = model:GetPivot() }
	leaSays(figure, LeaBreak.BreakWord)
	setClip(model, "Walk")
	walk(figure, at, LeaBreak.WalkSeconds, function()
		model:PivotTo(pivotAt(at, session.points.mat))
		setClip(model, "Idle")
	end)
end

local function leaReturns(session: Session, thanks: boolean)
	local away = session.leaAway
	if away == nil then
		return
	end
	local figure = away.figure
	leaSays(figure, if thanks then LeaBreak.ThanksWord else nil)
	setClip(figure.model, "Walk")
	walk(figure, away.home.Position, LeaBreak.WalkSeconds, function()
		if session.leaAway == away then
			leaHome(session)
		end
	end)
	local label = figure.bubble
	local gui = if label then label.Parent else nil
	if gui then
		Debris:AddItem(gui, LeaBreak.ThanksSeconds)
	end
end

-- ===== Clients qui partent =====

local function removeFigure(session: Session, id: number)
	local figure = session.figures[id]
	if figure then
		session.figures[id] = nil
		stopTween(figure)
		figure.model:Destroy()
	end
	local waiting = table.find(session.giveOrder, id)
	if waiting then
		table.remove(session.giveOrder, waiting)
	end
end

local function removeFigures(session: Session)
	for id in table.clone(session.figures) do
		removeFigure(session, id)
	end
end

-- ===== 1er skieur d'une piste achetée = le dernier client servi (storyboard du 17/12) =====

-- Le client garé en bas de la piste s'en va (un seul garé à la fois).
local function dropParked(session: Session)
	local parked = session.parked
	if parked then
		session.parked = nil
		stopTween(parked.figure)
		parked.figure.model:Destroy()
	end
end

-- Client servi en entier : il devient le « dernier client servi ». Celui d'avant, s'il attendait en bas, s'en va.
local function noteServed(session: Session, id: number)
	dropParked(session)
	session.lastServed = { id = id, at = os.clock() }
end

-- Fin du départ du dernier client servi : au lieu de disparaître, il attend en bas de la piste (repos), au plus
-- FirstSkierKeepSeconds après avoir été servi. Rend vrai s'il est gardé.
local function parkLastServed(session: Session, id: number): boolean
	local last = session.lastServed
	local figure = session.figures[id]
	if
		not HandsOnStart.SlopeScene
		or last == nil
		or figure == nil
		or HandsOnTrack.FirstSkier(last, os.clock(), HandsOnStart.FirstSkierKeepSeconds) ~= id
	then
		return false
	end
	session.figures[id] = nil -- hors des figurants : aucun événement de la file ne le touchera plus
	local waiting = table.find(session.giveOrder, id)
	if waiting then
		table.remove(session.giveOrder, waiting)
	end
	stopTween(figure)
	setClip(figure.model, "Idle")
	figure.model:SetAttribute(PHASE_ATTR, nil)
	dropParked(session)
	local parked = { id = id, figure = figure }
	session.parked = parked
	task.delay(math.max(HandsOnStart.FirstSkierKeepSeconds - (os.clock() - last.at), 0), function()
		if session.parked == parked then
			dropParked(session)
		end
	end)
	return true
end

-- Prend le dernier client servi pour la piste achetée (garé en bas, ou encore en train de partir) ; nil : aucun
-- (servi depuis trop longtemps, ou personne). Il n'est plus le « dernier client servi » : jamais pris deux fois.
local function takeFirstSkier(session: Session): Figure?
	local id = HandsOnTrack.FirstSkier(session.lastServed, os.clock(), HandsOnStart.FirstSkierKeepSeconds)
	session.lastServed = nil
	if id == nil then
		return nil
	end
	local parked = session.parked
	if parked and parked.id == id then
		session.parked = nil
		return parked.figure
	end
	local figure = session.figures[id]
	if figure == nil or figure.model.Parent == nil then
		return nil
	end
	session.figures[id] = nil -- son départ s'arrête là (leave relit session.figures à chaque tronçon)
	local waiting = table.find(session.giveOrder, id)
	if waiting then
		table.remove(session.giveOrder, waiting)
	end
	stopTween(figure)
	figure.model:SetAttribute(PHASE_ATTR, nil)
	return figure
end

local function groundAt(at: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = {}
	local root = Workspace:FindFirstChild(FOLDER_NAME)
	if root then
		table.insert(ignored, root)
	end
	local map = Workspace:FindFirstChild("MET_Map")
	local forest = if map then map:FindFirstChild("Forest") else nil
	if forest then
		table.insert(ignored, forest) -- le sol, pas la cime des sapins
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignored, other.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	local hit = Workspace:Raycast(at + Vector3.new(0, 150, 0), Vector3.new(0, -400, 0), params)
	return if hit then hit.Position else at
end

-- Le 1er skieur s'élance sur la piste achetée (`top`, `bottom` : ses bouts dans le monde), au même moment et au même
-- endroit que le 1er skieur de la mini-cinématique du client (qui ne montre alors pas le sien : aucun double), puis
-- s'en va. Visible de tous (posé par le serveur), sans cinématique aussi (« Réduire les mouvements »).
local function sendFirstSkier(session: Session, figure: Figure, top: Vector3, bottom: Vector3)
	local flat = (top - bottom) * Vector3.new(1, 0, 1)
	if flat.Magnitude < 1 then
		figure.model:Destroy()
		return
	end
	local up = flat.Unit
	local side = up:Cross(Vector3.yAxis)
	local from = groundAt(bottom + up * 42 - side * 3)
	local to = groundAt(bottom + up * 7 - side * 5)
	task.delay(SKIER_START, function()
		if session.folder.Parent == nil or figure.model.Parent == nil then
			return
		end
		if figure.skis then
			figure.skis:Destroy() -- la paire tenue en main : il la chausse
			figure.skis = nil
			figure.model:SetAttribute(FIGURE_CARRY_ATTR, nil)
		end
		local bubble = figure.bubble
		local gui = if bubble then bubble.Parent else nil
		if gui and gui:IsA("BillboardGui") then
			gui.Enabled = false
		end
		figure.model:PivotTo(pivotAt(from, to))
		setClip(figure.model, "Ski")
		walk(figure, to, SKIER_GLIDE, function()
			setClip(figure.model, "Idle")
			task.delay(2.5, function()
				figure.model:Destroy()
			end)
		end)
	end)
end

-- ===== Paires portées =====

local function removeCarry(session: Session)
	if session.carry then
		session.carry:Destroy()
		session.carry = nil
	end
	session.carryCount = 0
end

-- Une paire de skis à tenir : copie du modèle de l'Art (Config Models.Skis) sans son tas de neige ni ses repères,
-- pièces libres, sans masse ni collision, soudées entre elles. Absent : deux planches simples (ancien provisoire).
-- Renvoie le modèle (pivot au pied de la paire, debout, à l'origine) et sa pièce de prise.
local function newPair(fresh: boolean, tint: number): (Model, BasePart, PairShape)
	local path = HandsOnStart.Models.Skis
	local asset = BuildingModels.FindAsset(path)
	local model: Model
	local hold: BasePart? = nil
	if asset and asset:IsA("Model") then
		model = asset:Clone()
		-- Tout ce qui n'est pas la paire s'en va (par nom, sans rien exiger : une pièce absente ne gêne pas) : tas de
		-- neige, boîte de repère, pièce de collision grise, repères.
		for _, item in model:GetDescendants() do
			local drop = table.find(HandsOnStart.Models.SkisDropNames, item.Name) ~= nil
			for _, suffix in HandsOnStart.Models.SkisDrop do
				drop = drop or endsWith(item.Name, suffix)
			end
			if drop then
				item:Destroy()
			end
		end
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and fresh and endsWith(item.Name, "_Red") then
				item.Color = NEW_SKI_COLORS[1] -- skis neufs (achat du PC) : la paire change de couleur
			end
		end
		model:ScaleTo(model:GetScale() * HandsOnStart.Models.SkisHeldScale)
	else
		warnMissing(path)
		model = Instance.new("Model")
		local colors = if fresh then NEW_SKI_COLORS else SKI_COLORS
		local color = colors[(tint - 1) % #colors + 1]
		for _, dz in { -0.22, 0.22 } do -- plat sur le côté, comme le modèle de l'Art
			part(model, "Ski", CFrame.new(0, 2.5, dz), Vector3.new(0.1, 5, 0.3), color)
		end
	end
	model.Name = "Pair"
	local scale = HandsOnStart.Models.SkisHeldScale
	local grip = hold or part(model, "Hold", CFrame.new(0, 2.5 * scale, 0), Vector3.new(0.4, 1, 0.4), WOOD)
	if hold == nil then
		grip.Transparency = 1
	end
	-- Boîte des skis eux-mêmes (sans les bâtons) : côté le plus long = longueur, le plus fin = épaisseur.
	local body: BasePart? = nil
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= grip then
			if endsWith(item.Name, HandsOnStart.Models.SkisBody) then
				body = item
				break
			end
			body = body or item
		end
	end
	local shape: PairShape = { align = CFrame.identity, center = Vector3.new(0, 2.5 * scale, 0), length = 5 * scale }
	if body then
		local size = body.Size
		local axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
		local sizes = { size.X, size.Y, size.Z }
		local long, thin = 1, 1
		for i = 2, 3 do
			if sizes[i] > sizes[long] then
				long = i
			end
			if sizes[i] < sizes[thin] then
				thin = i
			end
		end
		if long ~= thin then
			local up = body.CFrame:VectorToWorldSpace(axes[long])
			local depth = body.CFrame:VectorToWorldSpace(axes[thin])
			-- Rotation qui met la longueur à la verticale et l'épaisseur dans l'axe avant-arrière.
			local align = CFrame.Angles(0, math.rad(HandsOnStart.Models.SkisHeldYawDegrees), 0)
				* CFrame.fromMatrix(Vector3.zero, up:Cross(depth), up, depth):Inverse()
			shape = { align = align, center = align * body.Position, length = sizes[long] }
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = false
			item.Massless = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			if item ~= grip then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = grip
				weld.Part1 = item
				weld.Parent = item
			end
		end
	end
	return model, grip, shape
end

-- Repère « pied de la paire » (modèle à l'origine) pour que les skis soient debout, leur milieu en (x, z) et leur
-- talon à la hauteur `heel`, dans le repère donné par l'appelant.
local function standing(shape: PairShape, x: number, heel: number, z: number): CFrame
	local c = shape.center
	return CFrame.new(x - c.X, heel - (c.Y - shape.length / 2), z - c.Z) * shape.align
end

local function findPart(model: Model, name: string): BasePart?
	local found = model:FindFirstChild(name, true)
	return if found and found:IsA("BasePart") then found else nil
end

-- Hauteur de la main au-dessus du sol quand le bras est LE LONG DU CORPS (pas sa hauteur à cet instant : le bras
-- peut être levé par un geste). R15 : haut du buste moins la longueur du bras (les pièces se recouvrent un peu : la
-- vraie main est un rien plus haut, donc le talon des skis aussi). Sinon : part de la hauteur du personnage (Config).
local function handHeight(character: Model, hand: BasePart): number
	local box, size = character:GetBoundingBox()
	local ground = box.Position.Y - size.Y / 2
	local torso = findPart(character, "UpperTorso")
	local upper, lower = findPart(character, "RightUpperArm"), findPart(character, "RightLowerArm")
	local resting = size.Y * HandsOnStart.Models.SkisHandHeight
	if torso and upper and lower then
		local shoulder = torso.Position.Y + torso.Size.Y / 2
		resting = shoulder - ground - (upper.Size.Y + lower.Size.Y + hand.Size.Y / 2)
	end
	return math.clamp(resting, 0.6, 4)
end

-- `count` paires dans la main droite de `character` (modèle « HandsOnSkis » rangé dans le personnage). nil : pas de main.
-- Debout, le plat vers l'arrière, talon à SkisHeelStuds du sol ; plusieurs paires : rangées d'avant en arrière.
local function holdPairs(character: Model, count: number, fresh: boolean, shadows: boolean): Model?
	local look = HandsOnRules.CarryLook(count)
	local hand = findPart(character, "RightHand") or findPart(character, "Right Arm")
	if hand == nil or look == "None" then
		return nil
	end
	local heel = HandsOnStart.Models.SkisHeelStuds - handHeight(character, hand)
	local model = Instance.new("Model")
	model.Name = "HandsOnSkis"
	for index = 1, count do
		local pair, grip, shape = newPair(fresh, index)
		local weld = Instance.new("Weld")
		weld.Name = "HandGrip"
		weld.Part0 = hand
		weld.Part1 = grip
		-- main -> pied de la paire -> pièce de prise (la copie est encore à l'origine : CFrame de la pièce = son écart).
		weld.C0 = standing(shape, PAIR_OUT, heel, (index - (count + 1) / 2) * PAIR_STACK) * grip.CFrame
		weld.Parent = grip
		if not shadows then
			for _, item in pair:GetDescendants() do
				if item:IsA("BasePart") then
					item.CastShadow = false
				end
			end
		end
		pair.Parent = model
	end
	model.Parent = character
	return model
end

-- `count` paires dans la main droite du joueur, debout le long du corps (visible de tous : posées par le serveur).
local function attachCarry(player: Player, session: Session, count: number)
	removeCarry(session)
	local character = player.Character
	if character == nil then
		return
	end
	local fresh = session.state.bought.NewSkis == true
	local model = holdPairs(character, count, fresh, true)
	if model == nil then
		return
	end
	session.carry = model
	session.carryCount = count
	session.carryFresh = fresh
end

-- Le client servi repart avec sa paire dans la main (une fois).
local function giveFigureSkis(session: Session, figure: Figure)
	if figure.skis ~= nil then
		return
	end
	figure.skis = holdPairs(figure.model, 1, session.state.bought.NewSkis == true, false)
	if figure.skis then
		figure.model:SetAttribute(FIGURE_CARRY_ATTR, "Pair")
	end
end

-- ===== Ardoise « Clients servis : n / 20 » =====

-- Petite ardoise sur un piquet, à côté du guichet, tournée vers le joueur. Le chiffre est écrit par le serveur ; le
-- client du jeu le fait sauter (tag HandsOnSlate, attribut Served).
-- Réglage des objets du plateau : la Config (StampProps), ou l'essai du studio (MET_Debug « HandsOnView »).
local function tuned(player: Player?, key: string): number
	local override = if player then player:GetAttribute(HandsOnCameraRules.TuneAttribute(key)) else nil
	return HandsOnCameraRules.Value(key, override)
end

-- Une face de l'ardoise : titre + « n / 20 ». Rend l'étiquette du chiffre.
local function slateFace(board: BasePart, face: Enum.NormalId): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = `Face{face.Name}`
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 0.4
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.34)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.PatrickHand
	title.TextScaled = true
	title.TextColor3 = Color3.fromHex("E9E4D6")
	title.Text = "Clients servis"
	title.Parent = gui
	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.Position = UDim2.fromScale(0, 0.32)
	count.Size = UDim2.fromScale(1, 0.66)
	count.BackgroundTransparency = 1
	count.Font = Enum.Font.PatrickHand
	count.TextScaled = true
	count.TextColor3 = Color3.fromHex("FFFFFF")
	count.Text = ""
	count.Parent = gui
	gui.Parent = board
	return count
end

-- Sens « vers le bout du comptoir » le long du plateau, vu de la place du tampon (unitaire) ; `toPlayer` : du
-- comptoir vers l'employé.
local function trayOut(session: Session): (Vector3?, Vector3?)
	local points = session.points
	local toPlayer = (points.mat - points.counter) * Vector3.new(1, 0, 1)
	if toPlayer.Magnitude < 0.05 then
		return nil, nil
	end
	toPlayer = toPlayer.Unit
	local toStamp = (points.stamp - points.counter) * Vector3.new(1, 0, 1)
	local along = toStamp - toPlayer * toStamp:Dot(toPlayer)
	return if along.Magnitude > 0.05 then along.Unit else toPlayer:Cross(Vector3.yAxis), toPlayer
end

-- Tampon et encreur posés EN PERMANENCE sur le plateau (visibles de tous). Le tampon (modèle « StampTool », tag
-- HandsOnStampTool) repose sur l'encreur ; le client du jeu le fait frapper pendant la scène (pour le joueur seul).
local function buildStampSet(player: Player, session: Session)
	local tray = session.tray
	local out, toPlayer = trayOut(session)
	if tray == nil or out == nil or toPlayer == nil or session.folder:FindFirstChild("StampSet") then
		return
	end
	-- Taille 1 : tampon de 0,6 stud de haut (pied, col, pommeau), encreur de 0,6 × 0,45.
	local k = tuned(player, "ToolScale")
	local at = tray.Position + out * tuned(player, "ToolOutStuds") - toPlayer * tuned(player, "ToolFrontStuds")
	local frame = CFrame.lookAt(at, at - toPlayer)
	local set = Instance.new("Model")
	set.Name = "StampSet"
	local function piece(parent: Instance, name: string, y: number, size: Vector3, color: Color3): Part
		local made = part(parent, name, frame * CFrame.new(0, y * k, 0), size * k, color)
		made.Material = Enum.Material.Wood
		return made
	end
	piece(set, "Pad", 0.05, Vector3.new(0.6, 0.1, 0.45), Color3.fromHex("3A2A1E"))
	piece(set, "Ink", 0.105, Vector3.new(0.5, 0.01, 0.34), Color3.fromHex("B3261E")).Material =
		Enum.Material.SmoothPlastic
	local tool = Instance.new("Model")
	tool.Name = "StampTool"
	local base = piece(tool, "Base", 0.19, Vector3.new(0.42, 0.16, 0.3), WOOD)
	piece(tool, "Neck", 0.36, Vector3.new(0.14, 0.18, 0.14), WOOD)
	piece(tool, "Knob", 0.58, Vector3.new(0.26, 0.26, 0.26), WOOD).Shape = Enum.PartType.Ball
	tool.PrimaryPart = base
	-- Dessous du tampon sous son pivot : le client du jeu le pose sur le forfait d'après cet attribut.
	tool:SetAttribute("Bottom", 0.08 * k)
	tool.Parent = set
	set.Parent = session.folder
	tool:AddTag(STAMP_TOOL_TAG)
end

-- Petite ardoise de comptoir, posée SUR le plateau, à côté de la place du tampon vers le milieu du comptoir, près du
-- bord côté clients : dans le cadre de la vue du tampon (sur le côté), lisible du joueur (une face) et des clients
-- (l'autre face). Sans plateau connu : rien (elle sera posée au prochain affichage).
local function buildSlate(player: Player, session: Session)
	local tray = session.tray
	local out, toPlayer = trayOut(session)
	if tray == nil or out == nil or toPlayer == nil then
		return
	end
	local k = tuned(player, "SlateScale")
	local at = tray.Position - out * tuned(player, "SlateInStuds") - toPlayer * tuned(player, "SlateFrontStuds")
	local frame = CFrame.lookAt(at, at + toPlayer)
	local model = Instance.new("Model")
	model.Name = "Slate"
	for _, dx in { -0.55, 0.55 } do
		part(model, "Foot", frame * CFrame.new(dx * k, 0.08 * k, 0), Vector3.new(0.14, 0.16, 0.5) * k, WOOD).Material =
			Enum.Material.WoodPlanks
	end
	local board = part(
		model,
		"Board",
		frame * CFrame.new(0, 0.63 * k, 0),
		Vector3.new(1.4, 0.95, 0.12) * k,
		Color3.fromHex("2B2F33")
	)
	board.Material = Enum.Material.Slate
	local front = slateFace(board, Enum.NormalId.Front) -- vers le joueur
	local back = slateFace(board, Enum.NormalId.Back) -- vers les clients
	board:AddTag(SLATE_TAG)
	model.Parent = session.folder
	session.slate = board
	session.slateLabels = { front, back }
end

-- Ardoise à jour : chiffre, éclat doré à 20, retirée à l'embauche de Léa.
local function showSlate(player: Player, session: Session, served: number, lea: HandsOnRules.LeaState)
	local slate = HandsOnRules.Slate(served, lea)
	if not slate.shown then
		local board = session.slate
		if board then
			local model = board.Parent
			session.slate = nil
			session.slateLabels = {}
			if model then
				model:Destroy()
			end
		end
		return
	end
	if session.slate == nil then
		buildSlate(player, session)
		session.slateShown = ""
	end
	local board = session.slate
	local text = `{slate.served} / {slate.goal}`
	if board == nil or session.slateShown == text then
		return
	end
	session.slateShown = text
	for _, label in session.slateLabels do
		label.Text = text
		label.TextColor3 = if slate.glow then Color3.fromHex("FFD66B") else Color3.fromHex("FFFFFF")
	end
	board:SetAttribute("Glow", slate.glow)
	board:SetAttribute("Served", slate.served) -- en dernier : le client du jeu anime à ce signal
end

-- ===== Affichage de l'état =====

-- « +50 € » au-dessus de la file ; plus gros quand plusieurs clients paient d'un coup (aucun compteur).
-- `step` : rang du coup de tampon dans son lot ; les « +€ » de coups rapprochés se montrent côte à côte (milieu, un
-- côté, l'autre), jamais l'un sur l'autre.
local function showGain(session: Session, cents: number, count: number, step: number?)
	local at = session.points.stand + Vector3.new(0, 6, 0)
	local toStaff = (session.points.mat - session.points.counter) * Vector3.new(1, 0, 1)
	if step and toStaff.Magnitude > 1e-3 then
		local place = (step - 1) % 3 -- 0, 1, 2 -> 0, 1, -1
		at += toStaff.Unit:Cross(Vector3.yAxis) * (if place == 2 then -1 else place) * GAIN_SIDE
	end
	local hold = anchor(session.folder, "Gain", at)
	local scale = math.min(1 + 0.3 * (count - 1), 2.2)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Gain"
	gui.Adornee = hold
	gui.Size = UDim2.fromScale(6 * scale, 2 * scale)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("4CD26B") -- gains en vert (DEC-112)
	label.TextStrokeColor3 = Color3.fromHex("123A1C")
	label.TextStrokeTransparency = 0.2
	label.Text = `+{Format.MoneyExact(cents)}`
	label.Parent = gui
	gui:AddTag(GAIN_TAG)
	gui.Parent = hold
	Debris:AddItem(hold, 1.6)
end

-- « Piste ouverte » : déduit de l'état existant (une piste valide dans la station), jamais stocké ici.
local function slopeOpen(player: Player): boolean
	return #SlopeService.GetValidSlopes(player) > 0
end

-- « Téléski réparé » : déduit de l'état existant (« L'héritage » marquée par la réparation, ou une remontée déjà
-- posée). Ancien plan (drapeau NewStart éteint) : pas de réparation jouée au départ, l'étape est sautée.
local function repaired(player: Player): boolean
	if not NewStartLayout.IsOn() or CinematicService.HasSeen(player, HeritageConfig.SeenId) then
		return true
	end
	local lifts = LiftService.Describe(player)
	return lifts ~= nil and #lifts > 0
end

-- Léa : état et niveau du trait, déduits de l'existant (compteur servedByHand, champ `crew`), jamais stockés ici.
-- 17/12 (décision du créateur) : achetable au 20e client servi, seule condition. Le niveau rendu vaut 0 tant qu'elle
-- n'est pas embauchée.
local function leaInfo(player: Player): (HandsOnRules.LeaState, number)
	local crew = CrewService.GetCrew(player)
	local record = if crew then crew[HandsOnStart.LeaPost] else nil
	local hired = record ~= nil and record.hired == true
	local level = if record and hired then HandsOnRules.LeaLevel(record.traits[HandsOnStart.LeaTrait]) else 0
	return HandsOnRules.LeaState(PadService.GetServedByHand(player), hired), level
end

-- Place du joueur vue par le serveur ; le 2e râtelier ne compte qu'une fois acheté.
local function whereOf(player: Player, session: Session): HandsOnRules.Where
	local feet = if MovementService.IsPositionTrusted(player) then ValleyService.GetCharacterLocal(player) else nil
	return HandsOnRules.Where(
		feet,
		session.stampStuds,
		session.rackStuds,
		session.pcStuds,
		if session.state.bought.Rack2 then session.rack2Studs else nil,
		session.giveStuds,
		session.line
	)
end

-- Pas au sol : l'action `goal` vient de réussir. Elle est apprise (mémo du joueur) et le délai du rappel repart : il
-- avance, les pas se cachent.
local function learn(player: Player, goal: HandsOnGuide.Goal?)
	if goal == nil then
		return
	end
	local before = learnedBy[player] or {}
	local after = HandsOnGuide.Learn(before, goal)
	if after ~= before then
		learnedBy[player] = after
		log(player, `pas au sol : {goal} appris ({HandsOnGuide.List(after)})`)
	end
	local session = sessions[player]
	if session then
		session.guide = HandsOnGuide.Progress(session.guide, os.clock())
	end
end

local function boughtList(bought: HandsOnRules.Bought): string
	local ids: { string } = {}
	for id, on in bought do
		if on then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

-- Prix du seul bouton de la carte de Léa : l'embauche, puis le niveau suivant ; nil : rien à vendre.
local function leaPrice(lea: HandsOnRules.LeaState, level: number): number?
	if lea == "Ready" then
		return HandsOnStart.LeaHireCents
	elseif lea == "Hired" then
		return HandsOnRules.LeaTrainPrice(level)
	end
	return nil
end

-- Léa débloquée, pas encore embauchée : elle attend près du guichet (visible en ville). Embauchée : le figurant du
-- guichet est posé par CounterService (chemin existant), celui-ci s'en va.
local function showLea(player: Player, session: Session, lea: HandsOnRules.LeaState)
	if lea == session.leaShown then
		return
	end
	local was = session.leaShown
	session.leaShown = lea
	if session.leaFigure then
		session.leaFigure:Destroy()
		session.leaFigure = nil
	end
	if lea == "Ready" then
		-- Le vrai personnage de Léa (gabarit « Lea », celui du guichet) ; repli : personnel coloré.
		local model = CharacterRigService.NewFigure(HandsOnStart.LeaRig, { clip = "Queue" })
			or CharacterRigService.NewFigure(HandsOnStart.CustomerRig, { paint = LEA_LOOK, clip = "Queue" })
		local at = session.points.lea
		if model and at then
			model.Name = "LeaWaiting"
			model:PivotTo(pivotAt(at, session.points.mat))
			model.Parent = session.folder
			session.leaFigure = model
		end
		if was == "Locked" then
			-- Le moment, une seule fois : le compteur ne redescend jamais, et un profil qui revient déjà débloqué
			-- (was = "") retrouve Léa à sa place sans annonce.
			session.leaSeq += 1
			player:SetAttribute(ATTR.LeaSeq, session.leaSeq)
			log(player, "Léa débloquée : elle attend près du guichet")
		end
	end
end

-- Ancre du plateau du comptoir : là où le forfait est posé pour le tampon, devant le joueur (point « tampon »), à
-- TrayInsetStuds du bord côté employé. Lue sur la vraie pièce du plateau (« Desk » du guichet posé par
-- CounterService) ; tant qu'elle n'est pas là : place estimée d'après le modèle de l'Art (refait au pas suivant).
-- LookVector de l'ancre = de l'employé vers le client.
local function placeTray(player: Player, session: Session)
	if session.trayExact then
		return
	end
	local points = session.points
	local toStaff = (points.mat - points.counter) * Vector3.new(1, 0, 1)
	if toStaff.Magnitude < 1e-3 then
		return
	end
	toStaff = toStaff.Unit
	local offset = (points.stamp - points.counter) * Vector3.new(1, 0, 1)
	local lateral = offset - toStaff * offset:Dot(toStaff)
	local at = points.counter + lateral - toStaff * 0.55 + Vector3.new(0, 2.85, 0)
	local model = CounterService.GetModel(player)
	local desk = if model then model:FindFirstChild("Desk", true) else nil
	if desk and desk:IsA("BasePart") then
		local size = desk.Size
		local depth = math.min(size.X, size.Z) -- le plateau est plus large que profond
		local top = desk.Position + Vector3.new(0, size.Y / 2, 0)
		at = top + lateral + toStaff * math.max(depth / 2 - HandsOnStart.TrayInsetStuds, 0)
		session.trayExact = true
		-- Tampon, encreur et ardoise posés avant à la place estimée : reposés d'après la vraie pièce (publish les
		-- reconstruit juste après).
		local set = session.folder:FindFirstChild("StampSet")
		if set then
			set:Destroy()
		end
		local board = session.slate
		if board then
			local slateModel = board.Parent
			session.slate = nil
			session.slateLabels = {}
			session.slateShown = ""
			if slateModel then
				slateModel:Destroy()
			end
		end
		-- Vitre et montants du guichet : marqués pour que le client du jeu les cache à SON joueur pendant la vue du
		-- tampon (rien n'est changé pour les autres ; le marquage seul ne cache rien).
		for _, item in (model :: Instance):GetDescendants() do
			if item:IsA("BasePart") and not item:HasTag(VIEW_HIDE_TAG) then
				for _, ending in HandsOnStart.StampView.HideParts do
					-- Par le nom de la pièce, ou celui de son parent (lanterne : un modèle à plusieurs pièces).
					local owner = item.Parent
					local named = string.sub(item.Name, -#ending) == ending
						or (owner ~= nil and owner ~= model and string.sub(owner.Name, -#ending) == ending)
					if named then
						item:AddTag(VIEW_HIDE_TAG)
						break
					end
				end
			end
		end
	end
	local tray = session.tray
	if tray == nil then
		tray = anchor(session.folder, "TrayAnchor", at)
		tray:AddTag(TRAY_TAG)
		session.tray = tray
	end
	tray.CFrame = CFrame.lookAt(at, at - toStaff)
	tray:SetAttribute("GroundY", points.counter.Y) -- hauteur du sol au comptoir (vue du tampon, client du jeu)
end

-- « €/s » de la boucle : moyenne de ce que Léa encaisse seule. Posé AVANT l'attribut HandsOnLeaCashed (publish) :
-- la ligne du HUD apparaît avec sa valeur. Les encaisses plus vieilles que la fenêtre sont oubliées.
local function publishIncome(player: Player, session: Session, now: number)
	local samples = session.leaIncome
	while #samples > 0 and now - samples[1].at > HandsOnStart.LeaIncomeWindowSeconds do
		table.remove(samples, 1)
	end
	-- Une fois apparue, la ligne ne retombe jamais à « 0 €/s » : elle garde la dernière valeur au-dessus de zéro
	-- (Léa est en poste ; un creux sans encaisse n'est pas un revenu nul).
	local income = HandsOnRules.LeaIncome(samples, session.leaSince, now)
	if income > 0 then
		player:SetAttribute(ATTR.Income, income)
	end
end

local function publish(player: Player, session: Session)
	placeTray(player, session)
	buildStampSet(player, session)
	local state = session.state
	local counts = HandsOnRules.Count(state)
	local open = slopeOpen(player)
	local lea, leaLevel = leaInfo(player)
	showLea(player, session, lea)
	local teamPrice = leaPrice(lea, leaLevel)
	player:SetAttribute(ATTR.Lea, lea)
	player:SetAttribute(ATTR.LeaLevel, leaLevel)
	player:SetAttribute(ATTR.LeaPrice, teamPrice)
	player:SetAttribute(ATTR.LeaAfford, teamPrice ~= nil and (EconomyService.GetBalance(player) or 0) >= teamPrice)
	-- Finition : « n / 20 » (carte de Léa au PC, ardoise du guichet) et « €/s » du HUD (caché jusqu'à ce que Léa
	-- encaisse seule). Affichage seulement : le compteur reste celui de PadService.
	local served = PadService.GetServedByHand(player)
	player:SetAttribute(ATTR.Served, HandsOnRules.Slate(served, lea).served)
	player:SetAttribute(ATTR.LeaCashed, session.leaCashed)
	player:SetAttribute(ATTR.IncomeNew, session.incomeNew)
	showSlate(player, session, served, lea)
	local lit = HandsOnRules.PcLit(repaired(player), open)
	if lit ~= session.pcShown then
		session.pcShown = lit
		if session.pcScreen then
			session.pcScreen.Color = if lit then PC_ON else PC_OFF
			session.pcScreen.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		if session.pcLight then
			session.pcLight.Enabled = lit
		end
		if lit then
			log(player, "PC allumé")
		end
	end
	-- Forme de la verte A posée : retrouvée une fois par ses points sauvegardés (aucun champ de plus).
	if open and not session.shapeRead then
		session.shapeRead = true
		local guide = greenAGuide()
		for _, slope in SlopeService.GetValidSlopes(player) do
			local found = HandsOnShapes.Identify(guide, slope.points, SHAPE_TOLERANCE)
			if found then
				player:SetAttribute(ATTR.Shape, found)
				break
			end
		end
	end
	player:SetAttribute(ATTR.Shapes, shapesOn[player] == true)
	local offer = HandsOnRules.PcOffer(open, state.bought, leaLevel)
	session.offerPrice = HandsOnRules.ShopPrice(offer) or 0
	player:SetAttribute(ATTR.Pc, lit)
	player:SetAttribute(ATTR.Bought, boughtList(state.bought))
	player:SetAttribute(ATTR.PcPrice, session.offerPrice)
	player:SetAttribute(ATTR.PcAfford, (EconomyService.GetBalance(player) or 0) >= session.offerPrice)
	player:SetAttribute(ATTR.PcOffer, offer)
	player:SetAttribute(ATTR.Advised, HandsOnRules.Advised(offer, teamPrice ~= nil))
	player:SetAttribute(ATTR.On, true)
	player:SetAttribute(ATTR.Stamp, counts.stamp)
	player:SetAttribute(ATTR.LotLeft, HandsOnRules.LotLeft(state))
	player:SetAttribute(ATTR.Skis, counts.skis)
	player:SetAttribute(ATTR.Carry, state.carrying)
	player:SetAttribute(ATTR.CarryMax, state.carryMax)
	for _, customer in state.customers do
		local figure = session.figures[customer.id]
		if figure then
			figure.model:SetAttribute(PHASE_ATTR, customer.phase) -- gestes du client (pointe, joie, pied qui tape)
		end
		local bubble = if figure then figure.bubble else nil
		local gui = if bubble then bubble.Parent else nil
		if bubble and gui and gui:IsA("BillboardGui") then
			if customer.phase == "WaitStamp" then
				bubble.Text = "Forfait"
				gui.Enabled = true
			elseif customer.phase == "WaitSkis" then
				local said = session.thanks[customer.id] or "Skis"
				bubble.Text = said
				gui.Enabled = said ~= ""
			else
				gui.Enabled = false -- "Stamped" compris : il ne reste une bulle « Forfait » que sur ceux à tamponner
			end
		end
	end
	if state.carrying > 0 then
		if
			session.carry == nil
			or session.carry.Parent == nil
			or session.carryCount ~= state.carrying
			or session.carryFresh ~= (state.bought.NewSkis == true)
		then
			attachCarry(player, session, state.carrying) -- aussi après une réapparition du personnage
		end
	else
		removeCarry(session)
	end
end

-- ===== Session =====

local function metersToStuds(p: Vector2): Vector2
	return Vector2.new(World.MetersToStuds(p.X), World.MetersToStuds(p.Y))
end

local function meters(spot: { x: number, z: number }): Vector2
	return Vector2.new(spot.x, spot.z)
end

local function getFolder(player: Player): Folder
	local root = Workspace:FindFirstChild(FOLDER_NAME)
	if root == nil then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = Workspace
		root = created
	end
	local folder = Instance.new("Folder")
	folder.Name = tostring(player.UserId)
	folder.Parent = root
	return folder
end

local function stop(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	sessions[player] = nil
	removeFigures(session)
	removeCarry(session)
	leaHome(session)
	session.folder:Destroy()
	log(player, "session arrêtée")
	if player.Parent ~= nil then
		for _, name in ATTR do
			player:SetAttribute(name, nil)
		end
		player:SetAttribute(HOLD_ATTR, nil) -- une vue figée par le studio est rendue
	end
end

local function start(player: Player, index: number): Session?
	local spots = NewStartLayout.Spots()
	local rentalId = if NewStartLayout.IsOn() then NewStart.Layout.rentalSpot else "Rental_A"
	local rental = NewStartLayout.Emplacement(rentalId)
	if spots.Counter == nil or spots.CounterMat == nil or rental == nil then
		return nil
	end
	local counter, mat = meters(spots.Counter), meters(spots.CounterMat)
	local places = HandsOnRules.Places(counter, mat, meters(rental))
	local function world(local2: Vector2): Vector3?
		return ValleyService.ToWorld(index, metersToStuds(local2))
	end
	local points: { [string]: Vector3 } = {}
	local wanted: { [string]: Vector2 } = {
		stand = places.stand,
		leaveSide = places.leaveSide,
		leaveEnd = places.leaveEnd,
		leaveGive = places.leaveGive,
		giveStand = places.giveStand,
		rack = places.rack,
		rack2 = places.rack2,
		pc = places.pc,
		room = places.room,
		roomDoor = places.room + places.roomDoor, -- un mètre devant le centre, vers la porte (sens dans le monde)
		lea = places.lea,
		stamp = places.stamp,
		give = places.give,
		mat = mat,
		counter = counter,
	}
	for name, local2 in wanted do
		local at = world(local2)
		if at == nil then
			return nil -- terrain pas encore là : nouvel essai au pas suivant
		end
		points[name] = at
	end
	local slots: { Vector3 } = {}
	local arrivals: { Vector3 } = {}
	for slot, place in places.slots do
		local at, from = world(place), world(places.arrivals[slot])
		if at == nil or from == nil then
			return nil
		end
		slots[slot] = at
		arrivals[slot] = from
	end
	local giveSlots: { Vector3 } = {}
	for slot, place in places.giveSlots do
		local at = world(place)
		if at == nil then
			return nil
		end
		giveSlots[slot] = at
	end
	local folder = getFolder(player)
	-- Les deux points du service (Config StampPoint / GivePoint, par HandsOnRules.Places) : ancres lues par le client.
	-- CounterAnchor : où le joueur se tient pour tamponner. Ses attributs donnent la ligne du comptoir en positions du
	-- monde (le client applique la même règle que le serveur : tampon derrière, remise devant).
	local counterAnchor = anchor(folder, "CounterAnchor", points.stamp + Vector3.new(0, 3.5, 0))
	counterAnchor:SetAttribute("LineOrigin", points.counter)
	counterAnchor:SetAttribute("LineAxis", (points.mat - points.counter) * Vector3.new(1, 0, 1))
	counterAnchor:AddTag(COUNTER_TAG)
	-- GiveAnchor : sur le 1er rang des clients qui attendent. Attribut Stand : place réservée du joueur, face à eux.
	local giveAnchor = anchor(folder, "GiveAnchor", points.give + Vector3.new(0, 3.5, 0))
	giveAnchor:SetAttribute("Stand", points.giveStand)
	giveAnchor:AddTag(GIVE_TAG)
	anchor(folder, "StandAnchor", points.stand + Vector3.new(0, 3, 0)):AddTag(STAND_TAG)
	buildRack(folder, points.rack, points.counter - points.rack)
	-- Storyboard du 17/12 : le PC est sur le bureau de sa planque (remplace l'ancien bureau près du tapis).
	local pcScreen, pcLight = buildRoom(folder, points.room, points.roomDoor - points.room)
	-- Tracé de la verte A de la boucle (celui que pose le PC, HandsOnTrack.GreenA) : ses deux bouts, pour le départ
	-- des clients et pour la mise en scène du client (attributs du dossier, positions du monde).
	local guide = greenAGuide()
	local slopeEnds: { Vector2 } = {}
	if #guide >= 2 then
		slopeEnds = { guide[1], guide[#guide] }
		for i, name in { "SlopeA", "SlopeB" } do
			local at = ValleyService.ToWorld(index, slopeEnds[i])
			if at then
				folder:SetAttribute(name, at)
			end
		end
	end
	local session: Session = {
		state = HandsOnRules.New(os.clock()),
		index = index,
		layoutOn = NewStartLayout.IsOn(),
		folder = folder,
		stampStuds = metersToStuds(places.stamp),
		line = { origin = metersToStuds(counter), axis = places.axis },
		giveSlots = giveSlots,
		giveOrder = {},
		tray = nil,
		trayExact = false,
		giveStuds = metersToStuds(places.give),
		slate = nil,
		slateLabels = {},
		slateShown = "",
		leaCashed = false,
		leaSince = nil,
		leaIncome = {},
		thanks = {},
		stampPlan = nil,
		incomeNew = false,
		rackStuds = metersToStuds(places.rack),
		points = points,
		slots = slots,
		arrivals = arrivals,
		pcStuds = metersToStuds(places.pc),
		rack2Studs = metersToStuds(places.rack2),
		offerPrice = 0,
		restored = false,
		leaveSideStuds = metersToStuds(places.leaveGive), -- 17/12 : ils partent du point de remise des skis
		slopeEnds = slopeEnds,
		pcScreen = pcScreen,
		pcLight = pcLight,
		lastServed = nil,
		parked = nil,
		pcShown = false,
		buySeq = 0,
		leaShown = "",
		leaFigure = nil,
		leaSeq = 0,
		leaBreak = LeaBreakRules.New(),
		leaAway = nil,
		teamSeq = 0,
		lastTeamAt = 0,
		figures = {},
		carry = nil,
		carryCount = 0,
		carryFresh = false,
		paidSeq = 0,
		creditRefused = false,
		shape = HandsOnShapes.Default,
		shapeRead = false,
		guide = HandsOnGuide.NewTrack(os.clock()),
		guideShown = "",
		guideAt = nil,
	}
	sessions[player] = session
	placeTray(player, session)
	log(player, `session démarrée (place {if session.layoutOn then "nouveau début" else "ancien début"})`)
	publish(player, session)
	return session
end

local function onEvent(session: Session, event: HandsOnRules.Event)
	local points = session.points
	local place = session.slots[event.slot] or points.stand
	if event.kind == "Arrive" then
		removeFigure(session, event.id)
		local figure = newFigure()
		figure.model:PivotTo(pivotAt(session.arrivals[event.slot] or points.stand, place))
		figure.model.Parent = session.folder
		session.figures[event.id] = figure
		setClip(figure.model, "Walk")
		walk(figure, place, HandsOnStart.WalkInSeconds, nil)
	elseif event.kind == "Ready" then
		local figure = session.figures[event.id]
		if figure then
			stopTween(figure)
			figure.model:PivotTo(pivotAt(place, place + (points.counter - points.stand)))
			setClip(figure.model, "Idle") -- repos normal des visiteurs (demande du 17/12)
		end
	elseif event.kind == "Gone" then
		-- Le dernier client servi attend en bas de la piste (1er skieur de la prochaine piste achetée) ; les autres
		-- disparaissent comme avant.
		if not parkLastServed(session, event.id) then
			removeFigure(session, event.id)
		end
	end
end

-- Fin du départ : vers le bout le plus proche de la piste si elle est ouverte (sur LeaveSlopeMaxMeters au plus),
-- sinon comme avant (au-delà du tapis).
local function leaveTarget(session: Session, toSlope: boolean): Vector3
	local fallback = session.points.leaveEnd
	if not toSlope or #session.slopeEnds < 2 then
		return fallback
	end
	local from = session.leaveSideStuds
	local a, b = session.slopeEnds[1], session.slopeEnds[2]
	local near = if (a - from).Magnitude <= (b - from).Magnitude then a else b
	local path = near - from
	local reach = HandsOnStart.LeaveSlopeMaxMeters * World.StudsPerMeter
	if path.Magnitude > reach then
		path = path.Unit * reach
	end
	return ValleyService.ToWorld(session.index, from + path) or fallback
end

-- Chaque client qui attend ses skis va à SA place (rang de session.giveOrder), tourné vers la place du joueur.
-- Rendu seulement. Sans effet pour celui qui y est déjà.
local function lineUp(session: Session)
	for index, id in session.giveOrder do
		local figure = session.figures[id]
		local spot = session.giveSlots[index]
		if figure and spot then
			local gap = (spot - figure.model:GetPivot().Position).Magnitude
			if gap > 0.2 then
				setClip(figure.model, "Walk")
				walk(figure, spot, math.clamp(gap / GIVE_WALK_SPEED, 0.3, 2.5), function()
					if session.figures[id] == figure and figure.model.Parent ~= nil then
						-- Immobile à SA place, tourné droit vers le comptoir (tous parallèles : aucun ne se penche sur
						-- son voisin).
						local toCounter = (session.points.mat - session.points.counter) * Vector3.new(1, 0, 1)
						figure.model:PivotTo(pivotAt(spot, spot + toCounter))
						setClip(figure.model, "Idle") -- repos normal des visiteurs (demande du 17/12)
					end
				end)
			end
		end
	end
end

-- Tamponnés, les clients quittent la file et vont attendre leurs skis DEVANT le comptoir, après son bout côté
-- râtelier : en ligne, une place chacun dans l'ordre d'arrivée, face à la place réservée du joueur. Rendu seulement :
-- les règles ne changent pas (ils attendent déjà leurs skis).
local function toGiveSpot(session: Session, state: HandsOnRules.State, ids: { number })
	for _, customer in state.customers do
		if
			table.find(ids, customer.id)
			and customer.phase == "WaitSkis"
			and session.figures[customer.id] ~= nil
			and not table.find(session.giveOrder, customer.id)
		then
			table.insert(session.giveOrder, customer.id)
		end
	end
	lineUp(session)
end

-- Un lot de tampons est fini : ses clients (`ids`, déjà payés, déjà en attente de leurs skis dans les règles) disent
-- merci ensemble `thanksIn` s plus tard, puis vont ensemble attendre leurs skis `walkIn` s plus tard. Rendu seulement.
local function depart(player: Player, session: Session, ids: { number }, thanksIn: number, walkIn: number)
	for _, id in ids do
		session.thanks[id] = "" -- rien jusqu'à la frappe (publié par l'appelant)
	end
	task.delay(thanksIn, function()
		if sessions[player] ~= session then
			return
		end
		for index, id in ids do
			session.thanks[id] = THANKS[(id + index) % #THANKS + 1]
		end
		publish(player, session)
	end)
	task.delay(walkIn, function()
		if sessions[player] ~= session then
			return
		end
		for _, id in ids do
			session.thanks[id] = nil
		end
		toGiveSpot(session, session.state, ids)
		publish(player, session)
	end)
end

-- Remise : la paire est tendue DEBOUT entre le joueur et le client (à bout de bras, le plat face à eux), un court
-- instant ; ensuite le client la tient. Sans place du joueur connue : le client la tient tout de suite.
local function handOver(session: Session, figure: Figure, giver: Vector3?)
	local feet = figure.model:GetPivot().Position
	local toward = if giver then (feet - giver) * Vector3.new(1, 0, 1) else Vector3.zero
	if giver == nil or toward.Magnitude < 1 then
		giveFigureSkis(session, figure)
		return
	end
	local pair, grip, shape = newPair(session.state.bought.NewSkis == true, 1)
	local reach = math.min(HANDOVER_REACH, toward.Magnitude / 2)
	local base = Vector3.new(giver.X, feet.Y, giver.Z) + toward.Unit * reach
	-- La pièce de prise est ancrée et posée ; les autres pièces lui sont soudées et la suivent.
	local offset = grip.CFrame -- la copie est encore à l'origine
	grip.Anchored = true
	pair.Parent = session.folder
	grip.CFrame = CFrame.lookAt(base, base + toward.Unit) * standing(shape, 0, HANDOVER_HEEL, 0) * offset
	task.delay(HandsOnStart.Models.SkisHandoverSeconds, function()
		pair:Destroy()
		if figure.model.Parent ~= nil then
			giveFigureSkis(session, figure)
		end
	end)
end

-- Départ d'un client servi. `giver` : place du joueur qui lui tend sa paire (absent : aucune mise en scène).
local function leave(session: Session, id: number, toSlope: boolean, giver: Vector3?)
	local figure = session.figures[id]
	if figure == nil then
		return
	end
	local points = session.points
	-- Il reçoit sa paire (tendue debout, puis dans sa main), reste un instant sur place (joie, jouée par le client du
	-- jeu), puis part : il recule (il s'éloigne du joueur), contourne par le passage entre le comptoir et le râtelier,
	-- et va vers la piste. La pause est prise sur son temps de départ : la durée totale (règles) ne change pas.
	handOver(session, figure, giver)
	figure.model:SetAttribute(PHASE_ATTR, "Leaving")
	local pause = math.min(HAPPY_PAUSE, HandsOnStart.WalkOutSeconds * 0.3)
	local walking = HandsOnStart.WalkOutSeconds - pause
	local last = leaveTarget(session, toSlope)
	task.delay(pause, function()
		if session.figures[id] ~= figure or figure.model.Parent == nil then
			return
		end
		-- Il libère sa place d'attente seulement en partant (personne ne vient s'y mettre pendant sa joie).
		local waiting = table.find(session.giveOrder, id)
		if waiting then
			table.remove(session.giveOrder, waiting)
		end
		local from = figure.model:GetPivot().Position
		local away = (points.counter - points.mat) * Vector3.new(1, 0, 1)
		local out = if away.Magnitude > 1e-3
			then from + away.Unit * World.MetersToStuds(HandsOnStart.GiveOutMeters)
			else from
		-- Temps de chaque tronçon : au prorata de sa longueur.
		-- … puis il longe son rang jusqu'à la hauteur du point de sortie (jamais à travers ceux qui attendent).
		local across = points.leaveGive - out
		local sideways = if away.Magnitude > 1e-3 then away.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		local lane = out + sideways * across:Dot(sideways)
		local stops = { out, lane, points.leaveGive, last }
		local total = 0
		local at = from
		for _, stop in stops do
			total += (stop - at).Magnitude
			at = stop
		end
		setClip(figure.model, "Walk")
		local function go(index: number, start: Vector3)
			local stop = stops[index]
			if stop == nil or session.figures[id] ~= figure or figure.model.Parent == nil then
				return
			end
			local share = if total > 0 then (stop - start).Magnitude / total else 1 / #stops
			walk(figure, stop, math.max(walking * share, 0.05), function()
				go(index + 1, stop)
			end)
		end
		go(1, from)
		lineUp(session) -- ceux qui attendent encore avancent d'une place
	end)
end

local function describe(state: HandsOnRules.State): string
	local counts = HandsOnRules.Count(state)
	return `file : {counts.arriving} en marche, {counts.stamp} tampon, {counts.stamped} tamponné(s) du lot, {counts.skis} skis, {counts.leaving} en départ ; {state.carrying} paire(s)`
end

function HandsOnService.IsActive(player: Player): boolean
	return sessions[player] ~= nil
end

local function placeName(where: HandsOnRules.Where): string
	return if where.atCounter
		then "comptoir"
		elseif where.atGive then "devant les clients"
		elseif where.atRack then "râtelier"
		elseif where.atPc then "PC"
		else "loin"
end

-- Piste achetée au PC (vertes B et C), du haut vers le bas : même rendu que la vraie piste (neige damée, bourrelets,
-- jalons verts ; Utilities/TrackModels), en session. Remplace le bloc vert (retour du créateur, 2026-12-18). Rend ses
-- deux bouts (monde) pour la mini-cinématique du client.
local function buildTrack(session: Session, name: string, path: { Vector2 }): (Vector3?, Vector3?)
	local index = session.index
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil, nil
	end
	local function heightAt(p: Vector2): number?
		local ground = ValleyService.ToWorld(index, p)
		return if ground then ground.Y else nil
	end
	local function heightsOf(list: { Vector2 }): { number }
		local out: { number } = {}
		local last = origin.Position.Y
		for i, p in list do
			last = heightAt(p) or last -- trou de terrain : la hauteur d'avant
			out[i] = last
		end
		return out
	end
	local points: { Vector2 } = {}
	for i, p in path do
		points[i] = metersToStuds(p)
	end
	local samples = BuildGeometry.SamplePath(points, TRACK_STEP)
	local model = TrackModels.CreateSlope(origin, {
		samples = samples,
		heights = heightsOf(samples),
		points = points,
		pointHeights = heightsOf(points),
		difficulty = "Green",
		width = World.SlopeMinWidth,
		heightAt = heightAt,
	})
	model.Name = name
	model.Parent = session.folder
	return ValleyService.ToWorld(index, points[1]), ValleyService.ToWorld(index, points[#points])
end

-- L'achat se voit en ville (pièces simples provisoires, session seulement).
-- `quiet` (reprise à la reconnexion) : rien n'est préparé pour la mini-cinématique du client.
local function showPurchase(player: Player, session: Session, item: string, quiet: boolean?)
	local folder = session.folder
	if item == "GreenB" or item == "GreenC" then
		local path = if item == "GreenB" then HandsOnStart.GreenBPath else HandsOnStart.GreenCPath
		local top, bottom = buildTrack(session, item, path)
		if not quiet and HandsOnStart.SlopeScene then
			-- Bouts de la piste achetée, pour la mini-cinématique du client (posés avant le compteur d'achats).
			folder:SetAttribute("SceneTop", top)
			folder:SetAttribute("SceneBottom", bottom)
			-- Storyboard du 17/12 : le 1er skieur est le dernier client servi (s'il est encore là). Attribut posé
			-- AVANT le compteur d'achats : la mini-cinématique ne montre alors pas son 1er skieur (aucun double).
			local skier = takeFirstSkier(session)
			if skier and top and bottom then
				folder:SetAttribute(SCENE_SKIER_ATTR, true)
				sendFirstSkier(session, skier, top, bottom)
				log(player, `1er skieur de {item} : le dernier client servi`)
			else
				folder:SetAttribute(SCENE_SKIER_ATTR, nil)
				if skier then
					skier.model:Destroy()
				end
			end
		end
	elseif item == "Rack2" then
		local at = session.points.rack2
		if at then
			local colors = if session.state.bought.NewSkis then NEW_SKI_COLORS else nil
			buildRack(folder, at, session.points.mat - at, colors)
		end
	elseif item == "NewSkis" then
		for _, instance in folder:GetDescendants() do
			local pair = instance:GetAttribute("Pair")
			if instance:IsA("BasePart") and typeof(pair) == "number" then
				instance.Color = NEW_SKI_COLORS[(pair - 1) % #NEW_SKI_COLORS + 1]
				if not instance:IsA("MeshPart") then
					instance.Material = Enum.Material.Neon -- ancien râtelier provisoire seulement
				end
			end
		end
	end
	log(player, `achat montré en ville : {item}{if quiet then " (retrouvé)" else ""}`)
end

-- Achats sauvegardés (champ `handsOn`) : lus UNE fois par session, dès que le profil est chargé. Les achats et leurs
-- effets sont remis (état, portée, 2e râtelier, skis, tracés) ; aucun argent, aucun compteur d'achat, aucune scène.
local function restore(player: Player, session: Session)
	if session.restored then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return -- profil pas encore chargé : nouvel essai au pas suivant (aucun achat possible d'ici là)
	end
	session.restored = true
	local steps = HandsOnSave.Decode(profile.Data.handsOn)
	if steps <= 0 then
		return
	end
	session.state = HandsOnRules.Restore(session.state, steps)
	for index = 1, steps do
		showPurchase(player, session, HandsOnSave.Order[index], true)
	end
	log(player, `achats retrouvés : {steps} ({table.concat(HandsOnSave.Order, ", ", 1, steps)})`)
	publish(player, session)
end

-- UN seul crédit pour tout le groupe : tout ou rien, jamais un client payé deux fois (l'état a déjà avancé).
-- `step` (tampon seulement) : rang du coup dans son lot. Rend vrai si le crédit a été accepté.
local function pay(player: Player, session: Session, cents: number, count: number, kind: string, step: number?): boolean
	if EconomyService.Credit(player, cents, "Customer") then
		session.paidSeq += 1
		player:SetAttribute(ATTR.PaidCents, cents)
		player:SetAttribute(ATTR.PaidCount, count)
		player:SetAttribute(ATTR.PaidKind, kind)
		if step then
			-- Posés avant le compteur : le client les lit quand il change.
			player:SetAttribute(ATTR.LotStep, step)
			player:SetAttribute(ATTR.LotLeft, HandsOnRules.LotLeft(session.state))
		end
		player:SetAttribute(ATTR.PaidSeq, session.paidSeq)
		showGain(session, cents, count, step)
		return true
	elseif not session.creditRefused then
		session.creditRefused = true
		warn(`[HandsOn] {player.UserId} : crédit de {cents} refusé (profil ou plafond)`)
	end
	return false
end

-- Un appui du joueur (CounterServe relayée). Aucune donnée du client. `forced` : place imposée par la preuve
-- (MET_Debug « HandsOnProof », Studio + store de test seulement) ; un vrai appui est ignoré pendant la preuve.
-- `forcedBalance` (preuve seulement) : solde présenté aux règles, pour prouver le refus « Funds » sans toucher à l'argent.
local function press(player: Player, forced: HandsOnRules.Where?, forcedBalance: number?): HandsOnRules.Outcome?
	local session = sessions[player]
	if session == nil or not FeatureGate.IsOn(FEATURE, player) or not ValleyService.IsOccupiedBy(player) then
		return nil
	end
	if forced == nil and proving[player] then
		return nil
	end
	local where: HandsOnRules.Where = forced or whereOf(player, session)
	local open = slopeOpen(player)
	local _, leaLevel = leaInfo(player)
	local context: HandsOnRules.Context = {
		slopeOpen = open,
		balance = forcedBalance or EconomyService.GetBalance(player) or 0,
		repaired = repaired(player),
		leaLevel = leaLevel,
	}
	local after, outcome = HandsOnRules.Press(session.state, os.clock(), where, context)
	session.state = after -- état AVANT argent ; aucun yield jusqu'au crédit
	if outcome.kind == "Buy" and outcome.item ~= nil and outcome.item ~= "GreenSlope" then
		-- Lot 5 : achat de la liste (état de session). Inscrit AVANT le débit, défait si le débit est refusé.
		local item, price = outcome.item, outcome.price or 0
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil or not session.restored then
			log(player, `achat au PC refusé ({item} : profil pas chargé)`)
			return { kind = "None", cents = 0, count = 0, ids = {}, reason = "NoProfile" }
		end
		local owned = HandsOnRules.Buy(after, item)
		local steps = HandsOnSave.Steps(owned.bought)
		local stepsBefore = HandsOnSave.Decode(profile.Data.handsOn)
		if owned == after or steps <= stepsBefore then
			log(player, `achat au PC refusé ({item} : déjà fait, inconnu ou hors de l'ordre)`)
			return { kind = "None", cents = 0, count = 0, ids = {}, reason = "Owned" }
		end
		-- État AVANT argent, sans rien qui cède la main : session et sauvegarde notées, puis le débit ; refusé : défait.
		session.state = owned
		profile.Data.handsOn = steps
		if not EconomyService.TryDebit(player, price, "Step") then
			session.state = after
			profile.Data.handsOn = stepsBefore
			log(player, `achat au PC refusé ({item} : débit de {price} refusé)`)
			return { kind = "None", cents = 0, count = 0, ids = {}, reason = "Funds" }
		end
		PlayerDataService.MarkDirty(player)
		log(player, `achat au PC : {item}, -{price} (sauvegardé : {steps} achat(s))`)
		showPurchase(player, session, item)
		player:SetAttribute(ATTR.BuyItem, item)
		publish(player, session) -- l'offre suivante est publiée AVANT le compteur d'achats
		session.buySeq += 1
		player:SetAttribute(ATTR.BuySeq, session.buySeq)
		learn(player, HandsOnGuide.ForOutcome(outcome.kind, item))
		return outcome
	end
	if outcome.kind == "Buy" then
		-- Achat du PC : même chemin serveur que la plaque (inscription avant l'argent, débit par le code existant).
		local price = outcome.price or HandsOnStart.SlopePriceCents
		-- Forme choisie (interrupteur « HandsOnShapes ») : points reconstruits ICI depuis la Config, jamais reçus du
		-- client ; SlopeService les contrôle comme tout tracé.
		local shape: HandsOnShapes.Id = if shapesOn[player] then session.shape else HandsOnShapes.Default
		-- Storyboard du 17/12 : la verte A de la boucle (HandsOnTrack.GreenA, elle suit le téléski raccourci) est TOUJOURS
		-- envoyée, forme comprise. Refusée : la forme par défaut du même tracé, puis, en dernier recours, le tracé
		-- conseillé de la plaque (le téléski posé ensuite reprend alors la ligne entière : HandsOnTrack.LiftTop).
		local guide = greenAGuide()
		local okCall, bought, refusal = pcall(
			PadService.BuyForPc,
			player,
			HandsOnStart.SlopePad,
			price,
			SlopeRules.ToFlat(HandsOnShapes.Points(guide, shape))
		)
		if shape ~= HandsOnShapes.Default and not (okCall and bought == true) then
			log(
				player,
				`forme {shape} refusée ({if okCall then tostring(refusal) else tostring(bought)}) : forme par défaut`
			)
			shape = HandsOnShapes.Default
			okCall, bought, refusal = pcall(
				PadService.BuyForPc,
				player,
				HandsOnStart.SlopePad,
				price,
				SlopeRules.ToFlat(HandsOnShapes.Points(guide, shape))
			)
		end
		if not (okCall and bought == true) then
			log(
				player,
				`verte A de la boucle refusée ({if okCall then tostring(refusal) else tostring(bought)}) : tracé conseillé de la plaque`
			)
			okCall, bought, refusal = pcall(PadService.BuyForPc, player, HandsOnStart.SlopePad, price)
		end
		if okCall and bought == true then
			log(player, `piste posée au PC : {outcome.item}, forme {shape}, prix {price} ; les clients vont arriver`)
			session.shapeRead = true
			player:SetAttribute(ATTR.Shape, shape)
			-- Téléski réparé : accordé maintenant que la piste existe (chemin existant, 0 €). Refusé : NewStartService
			-- réessaie toutes les 2 s (son signal LiftGrantDue).
			if NewStartLayout.IsOn() and CinematicService.HasSeen(player, HeritageConfig.SeenId) then
				local okGrant, granted, whyNot = pcall(PadService.GrantLift, player)
				if okGrant and granted then
					log(player, "téléski accordé (0 €)")
				else
					local reason = if okGrant then tostring(whyNot) else tostring(granted)
					log(player, `téléski pas encore accordé ({reason})`)
				end
			end
			local current = sessions[player]
			if current then
				-- 1er client : peu après la pose (la mini-cinématique passe). Pendant la preuve : arrivées bloquées.
				local opened = HandsOnRules.OpenArrivals(current.state, os.clock())
				if proving[player] then
					opened.nextArrivalAt = os.clock() + 3600
				end
				current.state = opened
				current.folder:SetAttribute("SceneTop", nil) -- la mini-cinématique reprend les bouts de la verte A
				current.folder:SetAttribute("SceneBottom", nil)
				current.folder:SetAttribute(SCENE_SKIER_ATTR, nil) -- verte A : aucun client servi avant elle
				player:SetAttribute(ATTR.BuyItem, "GreenSlope")
				publish(player, current)
				current.buySeq += 1
				player:SetAttribute(ATTR.BuySeq, current.buySeq)
			end
			learn(player, HandsOnGuide.ForOutcome(outcome.kind, outcome.item or "GreenSlope"))
			return outcome
		end
		local why = if okCall then tostring(refusal) else `erreur : {bought}`
		log(player, `achat au PC refusé par la plaque ({why})`)
		return { kind = "None", cents = 0, count = 0, ids = {}, reason = why }
	end
	if outcome.kind == "None" then
		log(player, `appui refusé ({outcome.reason or "?"}) ; place {placeName(where)} ; {describe(after)}`)
		return outcome
	end
	log(player, `appui {outcome.kind} x{outcome.count}, +{outcome.cents} ; {describe(after)}`)
	if outcome.cents > 0 then
		pay(player, session, outcome.cents, outcome.count, outcome.kind, outcome.step)
	end
	if outcome.kind == "Stamp" then
		LeaBreakRules.Served(session.leaBreak) -- pause de Léa : un client que le joueur a pris à sa place
		-- Instants de la scène chez le joueur, au plus tard (il se place, la vue s'ouvre) : mêmes règles que son client.
		local now = os.clock()
		local left = outcome.left or 0
		local before = session.stampPlan
		local plan = if before
				and before.open
				and (outcome.step or 1) > 1
			then HandsOnCameraRules.Hit(before, now, 1, left)
			else HandsOnCameraRules.Plan(now, now + HandsOnStart.StampView.SettleMaxSeconds, true, left)
		session.stampPlan = plan
		local released = outcome.released
		if released and forced ~= nil then
			toGiveSpot(session, after, released) -- preuve : pas de mise en scène
		elseif released then
			-- Dernier coup du lot : les clients restent en face, disent merci à la frappe, puis partent tous ensemble.
			depart(player, session, released, plan.impactAt - now, plan.backAt - now)
		end
	end
	if outcome.kind == "Give" then
		-- Le joueur tend les paires depuis sa place réservée (son client du jeu l'y amène au même instant). Aucune
		-- mise en scène pendant la preuve : la place y est forcée.
		local giverSpot = if forced == nil then session.points.giveStand else nil
		for _, id in outcome.ids do
			leave(session, id, open, giverSpot)
			-- Client servi en entier par le joueur : compteur existant (il débloque Léa), écrit par son propriétaire.
			PadService.CountServedByHand(player)
			noteServed(session, id) -- le dernier de l'appui sera le 1er skieur de la prochaine piste achetée
		end
	end
	-- Tampon : appris au dernier coup du lot (d'ici là, les pas au sol restent au comptoir).
	if outcome.kind ~= "Stamp" or outcome.released ~= nil then
		learn(player, HandsOnGuide.ForOutcome(outcome.kind, outcome.item))
	end
	publish(player, session)
	return outcome
end

-- Forme choisie au PC (Remote HandsOnShape ; argument déjà validé : "S" | "Soft"). Elle ne pose rien et ne coûte
-- rien : elle note la forme de la pose à venir. Ignorée hors de la boucle, interrupteur éteint, pendant la preuve,
-- hors du PC (place vue par le serveur), PC éteint, ou piste verte déjà posée.
local function chooseShape(player: Player, id: HandsOnShapes.Id): boolean
	local session = sessions[player]
	if session == nil or not FeatureGate.IsOn(FEATURE, player) or not ValleyService.IsOccupiedBy(player) then
		return false
	end
	if shapesOn[player] ~= true or proving[player] or not HandsOnShapes.Valid(id) then
		return false
	end
	if whereOf(player, session).atPc ~= true or not session.pcShown or slopeOpen(player) then
		return false
	end
	session.shape = id
	player:SetAttribute(ATTR.ShapePick, id)
	log(player, `forme choisie au PC : {id}`)
	return true
end

-- Demande d'équipe venue du PC (PostHire / PostTrain existants, relayés par CrewService) : "Hire" ou "Train".
-- Le client n'envoie ni prix ni niveau : place vue par le serveur, Léa débloquée, prix de la Config, puis le chemin
-- existant de l'équipe (inscription avant l'argent, refus sans débit). Renvoie (accepté, refus, prix).
local function team(
	player: Player,
	action: string,
	trait: string?,
	forced: HandsOnRules.Where?,
	forcedBalance: number?
): (boolean, string?, number?)
	local session = sessions[player]
	if session == nil or not FeatureGate.IsOn(FEATURE, player) or not ValleyService.IsOccupiedBy(player) then
		return false, "Off", nil
	end
	if forced == nil and proving[player] then
		return false, "Off", nil
	end
	if action == "Train" and trait ~= HandsOnStart.LeaTrait then
		return false, "Invalid", nil -- un seul trait dans la boucle
	end
	local now = os.clock()
	if now - session.lastTeamAt < TEAM_MIN_SECONDS then
		return false, "TooSoon", nil
	end
	session.lastTeamAt = now
	local where: HandsOnRules.Where = forced or whereOf(player, session)
	local lea, level = leaInfo(player)
	local input: HandsOnRules.TeamInput = {
		lea = lea,
		level = level,
		balance = forcedBalance or EconomyService.GetBalance(player) or 0,
		atPc = where.atPc == true and not where.atCounter and not where.atRack,
		lit = HandsOnRules.PcLit(repaired(player), slopeOpen(player)),
	}
	local allowed: boolean, refusal: string?, price: number?
	if action == "Hire" then
		allowed, refusal, price = HandsOnRules.CheckHire(input)
	elseif action == "Train" then
		allowed, refusal, price = HandsOnRules.CheckTrain(input)
	else
		return false, "Invalid", nil
	end
	if not allowed or price == nil then
		log(player, `équipe : {action} refusé ({refusal or "?"})`)
		return false, refusal, price
	end
	local okCall, done, why: any
	if action == "Hire" then
		okCall, done, why = pcall(CrewService.Hire, player, HandsOnStart.LeaPost, price)
	else
		okCall, done, why = pcall(CrewService.Train, player, HandsOnStart.LeaPost, HandsOnStart.LeaTrait, price)
	end
	if not okCall or done ~= true then
		local reason = if okCall then tostring(why) else `erreur : {done}`
		log(player, `équipe : {action} refusé par l'équipe ({reason})`)
		return false, reason, price
	end
	log(player, `équipe : {action} fait, -{price}`)
	learn(player, HandsOnGuide.ForTeam(action))
	local current = sessions[player]
	if current then
		if action == "Hire" then
			current.incomeNew = true -- embauchée dans cette session : « Nouveau ! » quand le « €/s » apparaît
		end
		-- L'état de Léa est publié AVANT le compteur d'achats : le client le lit quand le compteur change.
		publish(player, current)
		current.teamSeq += 1
		player:SetAttribute(ATTR.TeamSeq, current.teamSeq)
	end
	return true, nil, price
end

local function apply(player: Player, session: Session, after: HandsOnRules.State, events: { HandsOnRules.Event })
	session.state = after
	local released: { number } = {}
	for _, event in events do
		log(player, `{event.kind} client {event.id} (place {event.slot})`)
		onEvent(session, event)
		if event.kind == "Release" then
			table.insert(released, event.id)
		end
	end
	if #released > 0 then
		depart(player, session, released, 0, RELEASE_PAUSE) -- lot abandonné : les tamponnés partent quand même
	end
	publish(player, session)
end

-- Preuve de la boucle entière sans joueur humain : mêmes règles, même `press`, même crédit ; seules la place du
-- joueur et les arrivées sont imposées (la file est vidée d'abord, les arrivées normales reprennent à la fin).
-- Ordre du 17/12 : PC éteint, réparation du téléski (VRAIE réparation sur ce profil d'essai, chemin existant, sans
-- cinématique), PC allumé, pose de la piste offerte (VRAIE pose, chemin de la plaque), téléski accordé, aucun argent
-- jusque-là ; puis 2 clients, puis 3 clients avec une portée de 2 (un appui par forfait, départ groupé), puis un lot
-- abandonné après 1 coup sur 2. Étapes déjà faites sur le profil : sautées.
-- Rend { ok, steps } et écrit une ligne « [HandsOn][Proof] » par étape.
local function prove(player: Player): Reply
	if sessions[player] == nil then
		return { ok = false, error = "Aucune session : HandsOnStart true d'abord" }
	end
	if proving[player] then
		return { ok = false, error = "Preuve déjà en cours" }
	end
	proving[player] = true
	local steps: { string } = {}
	local allOk = true
	local function note(ok: boolean, text: string)
		allOk = allOk and ok
		local line = `{if ok then "ok" else "ÉCHEC"} : {text}`
		table.insert(steps, line)
		print(`[HandsOn][Proof] {line}`)
	end
	local COUNTER: HandsOnRules.Where = { atCounter = true, atRack = false }
	local RACK: HandsOnRules.Where = { atCounter = false, atRack = true }
	local GIVE: HandsOnRules.Where = { atCounter = false, atRack = false, atGive = true } -- devant les clients
	local FAR: HandsOnRules.Where = { atCounter = false, atRack = false }
	local PC: HandsOnRules.Where = { atCounter = false, atRack = false, atPc = true }
	local gap = HandsOnStart.PressMinSeconds + 0.1
	local function balance(): number
		return EconomyService.GetBalance(player) or 0
	end
	local function name(kind: string, count: number, reason: string?): string
		return if reason then `{kind} ({reason})` else `{kind} x{count}`
	end
	-- Un appui, puis la comparaison : action, nombre, raison du refus, argent gagné.
	local function expect(
		label: string,
		where: HandsOnRules.Where,
		kind: string,
		count: number,
		reason: string?,
		cents: number,
		forcedBalance: number?
	)
		local had = balance()
		local outcome = press(player, where, forcedBalance)
		local gained = balance() - had
		local ok = outcome ~= nil
			and outcome.kind == kind
			and outcome.count == count
			and outcome.reason == reason
			and gained == cents
		local got = if outcome then name(outcome.kind, outcome.count, outcome.reason) else "rien"
		note(ok, `{label} -> {got}, {gained} (attendu {name(kind, count, reason)}, {cents})`)
	end
	-- Attend que `test` soit vrai sur l'état de la session (qui avance dans la boucle du serveur).
	local function waitFor(seconds: number, test: (HandsOnRules.State) -> boolean): boolean
		local deadline = os.clock() + seconds
		while os.clock() < deadline do
			local session = sessions[player]
			if session == nil then
				return false
			end
			if test(session.state) then
				return true
			end
			task.wait(0.1)
		end
		return false
	end
	-- État du lot : coups qui restent, clients tamponnés encore au guichet, clients qui attendent leurs skis (et, si
	-- donné, clients qui attendent leur tampon) ; l'attribut lu par le client dit la même chose.
	local function lot(label: string, left: number, held: number, waiting: number, unstamped: number?)
		local current = sessions[player]
		if current == nil then
			note(false, `{label} : aucune session`)
			return
		end
		local counts = HandsOnRules.Count(current.state)
		local now = HandsOnRules.LotLeft(current.state)
		note(
			now == left
				and counts.stamped == held
				and counts.skis == waiting
				and counts.stamp == (unstamped or left)
				and player:GetAttribute(ATTR.LotLeft) == left,
			`{label} : {now} à tamponner dans le lot, {counts.stamped} au guichet, {counts.skis} aux skis (attendu {left}, {held}, {waiting})`
		)
	end
	-- Fait arriver `count` clients et attend qu'ils soient tous prêts pour le tampon.
	local function arrive(count: number): boolean
		local session = sessions[player]
		if session == nil then
			return false
		end
		local after, events = HandsOnRules.Spawn(session.state, os.clock(), count)
		if events == nil or #events ~= count then
			return false
		end
		apply(player, session, after, events)
		return waitFor(HandsOnStart.WalkInSeconds + 3, function(state: HandsOnRules.State): boolean
			return HandsOnRules.Count(state).stamp == count
		end)
	end
	local function empty(): boolean
		return waitFor(HandsOnStart.WalkOutSeconds + 3, function(state: HandsOnRules.State): boolean
			return #state.customers == 0
		end)
	end

	local session = sessions[player] :: Session
	local openAtStart = slopeOpen(player)
	local repairedAtStart = repaired(player)
	if not openAtStart then
		note(#session.state.customers == 0, "aucun client avant la piste")
	end
	-- File vidée, aucune arrivée normale pendant la preuve.
	removeFigures(session)
	local fresh = HandsOnRules.New(os.clock(), session.state.carryMax)
	fresh.nextArrivalAt = os.clock() + 3600
	fresh.bought = session.state.bought -- les achats de la session restent (preuve relancée)
	session.state = fresh
	publish(player, session)
	-- Ce que paie un client MAINTENANT (achats de la session, niveau de Léa) : relu après chaque achat.
	local stamp, skis = HandsOnStart.StampCents, HandsOnStart.SkisCents
	local function reprice()
		local current = sessions[player]
		local bought = if current then current.state.bought else {}
		local _, level = leaInfo(player)
		stamp, skis = HandsOnRules.StampEach(bought, level), HandsOnRules.SkisEach(bought)
	end
	reprice()
	-- Piste ouverte, appui au PC SANS argent : s'il reste un achat à proposer (verte B dès le lot 5), le refus est
	-- « Funds » ; liste finie, « Owned ». Solde forcé à 0 : la réponse ne dépend pas de l'argent du profil d'essai.
	local function idleReason(): string
		local current = sessions[player]
		local _, level = leaInfo(player)
		local offer = if current then HandsOnRules.ShopOffer(current.state.bought, level) else nil
		return if offer ~= nil then "Funds" else "Owned"
	end
	local price = HandsOnStart.SlopePriceCents
	local start = balance()
	local wanted = 0
	-- Argent d'essai (raison "Debug", Studio seulement) pour atteindre un prix : compté dans le total attendu.
	local function fund(cost: number)
		local missing = cost - balance()
		if missing > 0 and EconomyService.Credit(player, missing, "Debug") then
			wanted += missing
			note(true, `argent d'essai +{missing} (Debug) pour atteindre {cost}`)
		end
	end

	-- 1. Réparer le téléski : le PC est éteint avant, allumé après ; aucun argent.
	if openAtStart then
		note(session.pcShown, "piste déjà ouverte sur ce profil : PC allumé, réparation et pose sautées")
	elseif repairedAtStart then
		note(session.pcShown, "téléski déjà réparé sur ce profil : PC allumé, réparation sautée")
	else
		note(not session.pcShown, "PC éteint avant la réparation du téléski")
		expect("appui au PC éteint", PC, "None", 0, "PcOff", 0)
		task.wait(gap)
		local had = balance()
		local okRepair, done, why = pcall(HeritageCinematic.Repair, player)
		local repairResult = if okRepair then tostring(why or "faite") else tostring(done)
		note(okRepair and done == true, `réparation du téléski (boulon) -> {repairResult}`)
		note(repaired(player), "téléski réparé (« L'héritage » marquée, sans cinématique lancée)")
		note(balance() == had, `réparation : aucun argent ({balance() - had})`)
		local current = sessions[player]
		if current then
			publish(player, current)
		end
		note(current ~= nil and current.pcShown, "PC allumé après la réparation")
	end

	-- 2. La 1re piste verte, offerte, au PC ; puis le téléski accordé ; toujours aucun argent.
	if openAtStart then
		expect("PC, piste déjà ouverte, sans argent", PC, "None", 0, idleReason(), 0, 0)
	else
		task.wait(gap)
		-- Interrupteur « HandsOnShapes » allumé : la preuve pose « droite douce » par le vrai chemin.
		local shaping = shapesOn[player] == true
		if shaping then
			local current = sessions[player]
			note(player:GetAttribute(ATTR.Shapes) == true, "choix de forme allumé pour cette session")
			note(not chooseShape(player, "Soft"), "forme refusée pendant la preuve et hors du PC (Remote ignorée)")
			if current then
				current.shape = "Soft"
			end
		end
		expect("pose de la piste verte offerte", PC, "Buy", 1, nil, -price)
		wanted -= price
		if shaping then
			local guide = greenAGuide()
			local posed: string? = nil
			for _, slope in SlopeService.GetValidSlopes(player) do
				posed = posed or HandsOnShapes.Identify(guide, slope.points, SHAPE_TOLERANCE)
			end
			note(
				posed == "Soft",
				`piste posée en « droite douce », retrouvée par ses points ({posed or "inconnue"})`
			)
			note(
				player:GetAttribute(ATTR.Shape) == posed,
				`forme publiée : {tostring(player:GetAttribute(ATTR.Shape))}`
			)
			note(not chooseShape(player, "S"), "forme refusée une fois la piste posée")
		end
		note(slopeOpen(player), "piste ouverte dans la station (état existant, chemin de la plaque)")
		note(ObjectiveService.IsCompleted(player, "TraceSlope"), "objectif TraceSlope marqué réussi, sans prime")
		task.wait(gap)
		expect("2e appui au PC, sans argent", PC, "None", 0, idleReason(), 0, 0)
		if NewStartLayout.IsOn() then
			local deadline = os.clock() + 6
			local lifts = LiftService.Describe(player)
			while (lifts == nil or #lifts == 0) and os.clock() < deadline do
				task.wait(0.5)
				lifts = LiftService.Describe(player)
			end
			note(lifts ~= nil and #lifts > 0, "téléski accordé après la pose de la piste (0 €)")
		end
		note(
			balance() - start == wanted,
			`avant le 1er client : solde changé de {balance() - start} (attendu {wanted})`
		)
	end
	task.wait(gap)

	-- 3. Les deux points du service (17/12) : tampon derrière le comptoir, remise devant, jamais l'un pour l'autre.
	do
		local s = sessions[player]
		if s then
			local function at(feet: Vector2): HandsOnRules.Where
				return HandsOnRules.Where(feet, s.stampStuds, s.rackStuds, s.pcStuds, nil, s.giveStuds, s.line)
			end
			local desk, front = at(s.stampStuds), at(s.giveStuds)
			note(desk.atCounter and desk.atGive ~= true, "au point tampon : le comptoir seulement")
			note(front.atGive == true and not front.atCounter, "au point de remise : les clients seulement")
			local across = at(s.stampStuds - s.line.axis * 2 * (s.stampStuds - s.line.origin):Dot(s.line.axis))
			note(not across.atCounter, "en face, côté clients : pas de tampon")
			note(#s.giveSlots == HandsOnStart.QueueMax, "une place d'attente des skis par client possible")
			local frontStuds = (s.line.origin - s.giveStuds):Dot(s.line.axis)
			note(frontStuds >= 3 and frontStuds <= 4, `attente des skis à {frontStuds} studs devant le comptoir`)
			note(s.tray ~= nil, `ancre du plateau posée ({if s.trayExact then "vraie pièce" else "place estimée"})`)
		end
	end

	-- 3 bis. Les clients : 2, puis 3 avec une portée de 2.
	if not arrive(2) then
		note(false, "cas 1 : les 2 clients ne sont pas arrivés devant le guichet")
	else
		note(true, "cas 1 : 2 clients devant le guichet, chacun sa place, ils attendent leur tampon")
		expect("appui de loin", FAR, "None", 0, "TooFar", 0)
		task.wait(gap)
		expect("1er coup : 1 forfait", COUNTER, "Stamp", 1, nil, stamp)
		lot("après le 1er coup", 1, 1, 0)
		expect("2e coup tout de suite (clic rapide) : accepté", COUNTER, "Stamp", 1, nil, stamp)
		lot("après le 2e coup : partis ensemble", 0, 0, 2)
		expect("3e coup : plus personne, rien payé", COUNTER, "None", 0, "NeedSkis", 0)
		task.wait(gap)
		expect("devant les clients sans les skis", GIVE, "None", 0, "NeedSkis", 0)
		task.wait(gap)
		expect("UN passage au râtelier", RACK, "Take", 2, nil, 0)
		task.wait(gap)
		expect("2e passage au râtelier", RACK, "None", 0, "Carrying", 0)
		task.wait(gap)
		expect("skis en main AU COMPTOIR : aucune remise", COUNTER, "None", 0, "NeedSkis", 0)
		task.wait(gap)
		expect("UN appui donne les 2 paires", GIVE, "Give", 2, nil, 2 * skis)
		task.wait(gap)
		expect("guichet, clients partis", COUNTER, "None", 0, "NoCustomer", 0)
		wanted += 2 * (stamp + skis)
		note(empty(), "cas 1 : les 2 clients sont partis vers la piste")
	end
	task.wait(gap)
	if not arrive(3) then
		note(false, "cas 2 : les 3 clients ne sont pas arrivés devant le guichet")
	else
		note(true, "cas 2 : 3 clients devant le guichet")
		for hit = 1, 3 do
			expect(`coup {hit} sur 3 : 1 forfait`, COUNTER, "Stamp", 1, nil, stamp)
			lot(`après le coup {hit}`, 3 - hit, if hit < 3 then hit else 0, if hit < 3 then 0 else 3)
		end
		task.wait(gap)
		-- Mesure (17/12) : une fois arrivés, les clients qui attendent leurs skis ne se touchent pas et laissent
		-- sa place au joueur.
		do
			task.wait(3)
			local s = sessions[player]
			local spots: { Vector3 } = {}
			if s then
				for _, id in s.giveOrder do
					local figure = s.figures[id]
					if figure then
						table.insert(spots, figure.model:GetPivot().Position * Vector3.new(1, 0, 1))
					end
				end
			end
			local between, toPlayer = math.huge, math.huge
			local stand = if s then s.points.giveStand * Vector3.new(1, 0, 1) else Vector3.zero
			for i, spot in spots do
				toPlayer = math.min(toPlayer, (spot - stand).Magnitude)
				for j = i + 1, #spots do
					between = math.min(between, (spot - spots[j]).Magnitude)
				end
			end
			note(#spots == 3, `attente des skis : {#spots} clients à leur place (3 attendus)`)
			note(between >= 3.5, `attente des skis : {between} studs au plus près entre deux clients (3,5 au moins)`)
			note(toPlayer >= 2.5, `attente des skis : {toPlayer} studs du client le plus proche à la place du joueur`)
		end
		-- Portée de 2 au départ (4 si « porter 4 paires » est déjà acheté dans cette session).
		local carried = sessions[player]
		local reach = math.min(3, if carried then carried.state.carryMax else HandsOnStart.CarryPairs)
		expect(`râtelier, portée de {reach}`, RACK, "Take", reach, nil, 0)
		task.wait(gap)
		expect(`UN appui donne {reach} paires`, GIVE, "Give", reach, nil, reach * skis)
		if reach < 3 then
			task.wait(gap)
			expect("il en reste un, sans paire", GIVE, "None", 0, "NeedSkis", 0)
			task.wait(gap)
			expect("râtelier pour le dernier", RACK, "Take", 1, nil, 0)
			task.wait(gap)
			expect("la dernière paire", GIVE, "Give", 1, nil, skis)
		end
		wanted += 3 * (stamp + skis)
		note(empty(), "cas 2 : les 3 clients sont partis vers la piste")
	end
	task.wait(gap)
	-- Lot abandonné (18/12) : 1 coup sur 2, puis plus rien. Le tamponné est libéré, l'autre attend toujours son tampon.
	if not arrive(2) then
		note(false, "lot abandonné : les 2 clients ne sont pas arrivés")
	else
		expect("lot abandonné : 1 coup sur 2", COUNTER, "Stamp", 1, nil, stamp)
		lot("en plein lot", 1, 1, 0)
		local idle = HandsOnStart.StampLotIdleSeconds
		local freed = waitFor(idle + 1, function(state: HandsOnRules.State): boolean
			return state.lot == nil and HandsOnRules.Count(state).skis == 1
		end)
		note(freed, `lot abandonné : le client tamponné est libéré au bout de {idle} s`)
		lot("lot abandonné", 0, 0, 1, 1)
		expect("le dernier : un nouveau lot", COUNTER, "Stamp", 1, nil, stamp)
		task.wait(gap)
		expect("râtelier pour les 2", RACK, "Take", 2, nil, 0)
		task.wait(gap)
		expect("les 2 paires", GIVE, "Give", 2, nil, 2 * skis)
		wanted += 2 * (stamp + skis)
		note(empty(), "lot abandonné : les 2 clients sont partis vers la piste")
	end

	-- 3 bis. Lot 5 : la liste d'achats du PC, dans l'ordre de déblocage. Pour chacun : il est proposé, refusé sans
	-- assez d'argent, débité au prix exact, inscrit, et n'est plus proposé ensuite (jamais deux fois).
	local function offerNow(): string?
		local current = sessions[player]
		local _, level = leaInfo(player)
		return if current then HandsOnRules.PcOffer(slopeOpen(player), current.state.bought, level) else nil
	end
	local function owns(id: string): boolean
		local current = sessions[player]
		return current ~= nil and current.state.bought[id] == true
	end
	local function buy(id: string)
		local cost = HandsOnRules.ShopPrice(id) or 0
		note(offerNow() == id, `le PC propose {id} ({cost}) ; proposé : {tostring(offerNow())}`)
		task.wait(gap)
		expect(`{id} sans assez d'argent`, PC, "None", 0, "Funds", 0, cost - 1)
		note(not owns(id), `{id} pas inscrit après le refus`)
		fund(cost)
		task.wait(gap)
		expect(`achat de {id}`, PC, "Buy", 1, nil, -cost)
		wanted -= cost
		note(owns(id), `{id} inscrit (session)`)
		note(offerNow() ~= id, `{id} n'est plus proposé (jamais deux fois) ; proposé : {tostring(offerNow())}`)
		reprice()
		task.wait(gap)
	end
	-- Un client servi en entier par le joueur, aux prix du moment.
	local function serveOne(label: string)
		if not arrive(1) then
			note(false, `{label} : le client n'est pas arrivé`)
			return
		end
		expect(`{label} : tampon ({stamp})`, COUNTER, "Stamp", 1, nil, stamp)
		task.wait(gap)
		expect(`{label} : sa paire`, RACK, "Take", 1, nil, 0)
		task.wait(gap)
		expect(`{label} : skis ({skis})`, GIVE, "Give", 1, nil, skis)
		wanted += stamp + skis
		note(empty(), `{label} : le client est parti`)
		task.wait(gap)
	end
	local function shown(name: string): number
		local current = sessions[player]
		local count = 0
		if current then
			for _, child in current.folder:GetChildren() do
				if child.Name == name then
					count += 1
				end
			end
		end
		return count
	end
	for _, id in HandsOnStart.ShopOrder do
		if owns(id) then
			note(true, `{id} déjà acheté dans cette session : sauté`)
			continue
		end
		local stampBefore, skisBefore = stamp, skis
		buy(id)
		if id == "GreenB" then
			note(
				stamp > stampBefore and skis > skisBefore,
				`verte B : un client paie {stamp} + {skis} (avant {stampBefore} + {skisBefore})`
			)
			note(shown("GreenB") == 1, "verte B : tracé provisoire posé en ville")
			serveOne("client après la verte B")
		elseif id == "Carry4" then
			local current = sessions[player]
			note(
				current ~= nil and current.state.carryMax == HandsOnStart.CarryPairsMax,
				`portée de {HandsOnStart.CarryPairsMax} paires`
			)
			note(stamp == stampBefore and skis == skisBefore, "porter 4 paires : le prix payé ne change pas")
		elseif id == "NewSkis" then
			note(
				stamp == stampBefore and skis > skisBefore,
				`skis neufs : la part « skis » passe de {skisBefore} à {skis}, le forfait reste à {stamp}`
			)
			serveOne("client après les skis neufs")
		elseif id == "Rack2" then
			note(shown("Rack") == 2, `2e râtelier posé près du tapis ({shown("Rack")} râteliers)`)
			note(stamp == stampBefore and skis == skisBefore, "2e râtelier : le prix payé ne change pas")
		end
	end
	local _, levelBeforeLea = leaInfo(player)
	if levelBeforeLea < HandsOnStart.GreenCAfterLeaLevel then
		note(offerNow() == nil, "liste finie : plus rien sur la Carte avant le niveau 1 de Léa")
		expect("appui au PC, rien à vendre", PC, "None", 0, "Owned", 0)
		task.wait(gap)
	end

	-- 4. Léa (lot 4) : verrouillée, débloquée au 20e client servi, embauchée au PC, tampon automatique, trait.
	local teamGap = TEAM_MIN_SECONDS + 0.1
	local function expectTeam(label: string, action: string, reason: string?, cents: number, forcedBalance: number?)
		task.wait(teamGap)
		local had = balance()
		local done, why = team(player, action, HandsOnStart.LeaTrait, PC, forcedBalance)
		local gained = balance() - had
		local ok = (reason == nil and done or reason ~= nil and not done and why == reason) and gained == cents
		note(ok, `{label} -> {if done then "fait" else tostring(why)}, {gained} (attendu {reason or "fait"}, {cents})`)
	end
	local unlock = HandsOnStart.LeaUnlockServed
	local leaNow, levelNow = leaInfo(player)
	if leaNow == "Locked" then
		note(true, `Léa verrouillée ({PadService.GetServedByHand(player)} clients servis, il en faut {unlock})`)
		expectTeam("embauche avant le déblocage", "Hire", "Locked", 0)
		note(
			PadService.SetServedByHandForDebug(player, unlock - 1),
			`compteur réglé à {unlock - 1} (profil d'essai)`
		)
		note((leaInfo(player)) == "Locked", `toujours verrouillée à {unlock - 1}`)
		if not arrive(1) then
			note(false, "Léa : le client du déblocage n'est pas arrivé")
		else
			expect("tampon du 20e client", COUNTER, "Stamp", 1, nil, stamp)
			task.wait(gap)
			expect("sa paire", RACK, "Take", 1, nil, 0)
			task.wait(gap)
			expect("20e client servi en entier", GIVE, "Give", 1, nil, skis)
			wanted += stamp + skis
		end
		leaNow = leaInfo(player)
		note(leaNow == "Ready", `Léa débloquée au {unlock}e client ({PadService.GetServedByHand(player)} servis)`)
		local shown = sessions[player]
		note(shown ~= nil and shown.leaFigure ~= nil, "Léa attend près du guichet (figurant visible)")
		note(shown ~= nil and shown.leaSeq >= 1, "moment « Léa veut travailler ici ! » annoncé une fois")
		note(empty(), "le 20e client est parti")
	end
	if leaNow == "Ready" then
		local hire = HandsOnStart.LeaHireCents
		expectTeam("embauche sans assez d'argent", "Hire", "Funds", 0, hire - 1)
		fund(hire)
		expectTeam("embauche de Léa au PC", "Hire", nil, -hire)
		wanted -= hire
		leaNow, levelNow = leaInfo(player)
		note(leaNow == "Hired", "Léa embauchée (champ crew existant, poste Tickets)")
		expectTeam("2e embauche", "Hire", "Owned", 0)
	elseif leaNow == "Hired" then
		note(true, "Léa déjà embauchée sur ce profil : déblocage et embauche sautés")
	end
	if leaNow == "Hired" then
		-- Tampon automatique : 2 clients arrivent, aucun appui ; ils attendent leurs skis.
		reprice()
		local had = balance()
		if not arrive(2) then
			note(false, "Léa : les 2 clients ne sont pas arrivés")
		else
			local waited = waitFor(HandsOnStart.LeaStampSeconds + 2, function(state: HandsOnRules.State): boolean
				return HandsOnRules.Count(state).skis == 2
			end)
			note(waited, "Léa tamponne les 2 clients sans appui du joueur")
			note(balance() - had == 2 * stamp, `tampon de Léa : +{balance() - had} (attendu {2 * stamp})`)
			wanted += 2 * stamp
			task.wait(gap)
			expect("le joueur ne fait plus que les skis", RACK, "Take", 2, nil, 0)
			task.wait(gap)
			expect("il donne les 2 paires", GIVE, "Give", 2, nil, 2 * skis)
			wanted += 2 * skis
			note(empty(), "les 2 clients de Léa sont partis")
		end
		-- Son seul trait : un niveau de plus, débit exact, cadence plus courte.
		local nextPrice = HandsOnRules.LeaTrainPrice(levelNow)
		if nextPrice == nil then
			expectTeam("amélioration au dernier niveau", "Train", "Cap", 0)
		else
			expectTeam("amélioration sans assez d'argent", "Train", "Funds", 0, nextPrice - 1)
			fund(nextPrice)
			expectTeam("amélioration du trait de Léa", "Train", nil, -nextPrice)
			wanted -= nextPrice
			local _, levelAfter = leaInfo(player)
			note(levelAfter == levelNow + 1, `niveau du trait {levelAfter} (attendu {levelNow + 1})`)
			local stampBefore = stamp
			reprice()
			local step = HandsOnRules.StampEach({}, levelAfter) - HandsOnRules.StampEach({}, levelNow)
			note(
				step == HandsOnStart.LeaForfaitStepCents and stamp > stampBefore,
				`forfait plus cher : +{step} avant les multiplicateurs ; un client paie {stamp} au tampon (avant {stampBefore})`
			)
		end
		-- La verte C : proposée après le niveau 1 de Léa.
		reprice()
		if owns("GreenC") then
			note(true, "verte C déjà achetée dans cette session : sautée")
		elseif offerNow() == "GreenC" then
			local stampBefore, skisBefore = stamp, skis
			buy("GreenC")
			note(
				stamp > stampBefore and skis > skisBefore,
				`verte C : un client paie {stamp} + {skis} (avant {stampBefore} + {skisBefore})`
			)
			note(shown("GreenC") == 1, "verte C : tracé provisoire posé en ville")
			local had = balance()
			if not arrive(1) then
				note(false, "verte C : le client n'est pas arrivé")
			else
				local waited = waitFor(HandsOnStart.LeaStampSeconds + 2, function(state: HandsOnRules.State): boolean
					return HandsOnRules.Count(state).skis == 1
				end)
				note(
					waited and balance() - had == stamp,
					`tampon de Léa au nouveau prix : +{balance() - had} (attendu {stamp})`
				)
				wanted += stamp
				task.wait(gap)
				expect("sa paire", RACK, "Take", 1, nil, 0)
				task.wait(gap)
				expect(`skis au nouveau prix ({skis})`, GIVE, "Give", 1, nil, skis)
				wanted += skis
				note(empty(), "le client de la verte C est parti")
			end
		else
			note(false, `verte C pas proposée après le niveau 1 de Léa (proposé : {tostring(offerNow())})`)
		end
	end

	-- 5. Sauvegarde des achats (champ `handsOn`) : ce qui est noté dans le profil, puis une relecture COMME AU
	-- CHARGEMENT (forme disque, aller-retour JSON, PlayerData.Migrate, HandsOnRules.Restore) sur une COPIE : rien n'est
	-- écrit, aucun DataStore n'est touché, aucun argent ne bouge.
	do
		local profile = PlayerDataService.GetProfile(player)
		local current = sessions[player]
		if profile == nil or current == nil then
			note(false, "sauvegarde : profil ou session absents")
		else
			local had = balance()
			local steps = HandsOnSave.Steps(current.state.bought)
			note(
				profile.Data.handsOn == steps,
				`sauvegarde : handsOn = {tostring(profile.Data.handsOn)} (attendu {steps})`
			)
			local ok, why = pcall(function()
				local disk = HttpService:JSONDecode(HttpService:JSONEncode((PlayerData.Encode(profile.Data))))
				note(disk.ho == (if steps > 0 then steps else nil), `forme disque : ho = {tostring(disk.ho)}`)
				local back, err, _, corrections = PlayerData.Migrate(disk, os.time())
				assert(back, `relecture refusée ({tostring(err)})`)
				note(back.handsOn == steps, `relu comme au chargement : handsOn = {back.handsOn}`)
				local fixed = 0
				for _, correction in corrections do
					if correction.field == "handsOn" then
						fixed += 1
					end
				end
				note(fixed == 0, "relecture sans correction du champ")
				local again = HandsOnRules.Restore(HandsOnRules.New(os.clock()), back.handsOn)
				local _, level = leaInfo(player)
				note(
					boughtList(again.bought) == boughtList(current.state.bought)
						and again.carryMax == current.state.carryMax
						and HandsOnRules.StampEach(again.bought, level) == stamp
						and HandsOnRules.SkisEach(again.bought) == skis,
					`reprise : mêmes achats ({boughtList(again.bought)}), portée {again.carryMax}, un client paie {stamp} + {skis}`
				)
			end)
			note(ok, `relecture comme au chargement sans erreur{if ok then "" else ` : {tostring(why)}`}`)
			note(balance() == had, "la relecture ne crédite ni ne débite rien")
		end
	end

	local total = balance() - start
	note(total == wanted, `total de la preuve {total} (attendu {wanted}) : aucune prime, aucun argent parasite`)

	-- Les arrivées normales reprennent.
	local last = sessions[player]
	if last then
		local resumed = table.clone(last.state)
		resumed.nextArrivalAt = os.clock() + HandsOnStart.FirstArrivalSeconds
		last.state = resumed
	end
	proving[player] = nil
	print(`[HandsOn][Proof] {if allOk then "RÉUSSIE" else "ÉCHOUÉE"} ({#steps} étapes)`)
	return { ok = allOk, steps = steps }
end

-- ===== Pas au sol (décision du créateur du 17/12, Utilities/HandsOnGuide) =====
-- Le SERVEUR choisit l'étape guidée et dit si les pas sont à montrer (attributs Player HandsOnGuide / HandsOnGuideAt) ;
-- le client ne fait que les dessiner (Controllers/HandsOnGuideController, par UI/PadGuide). Aucune Remote, aucun champ
-- de sauvegarde : les actions apprises viennent du mémo du joueur (learnedBy) et de l'état sauvegardé existant.

local function feetOf(player: Player): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Où mènent les pas de l'étape : place du tampon, place réservée de la remise, râtelier (le plus proche une fois le 2e
-- acheté), PC dans sa planque (pose de la piste, embauche, achats).
local function guideSpot(session: Session, goal: HandsOnGuide.Goal, feet: Vector3?): Vector3?
	local points = session.points
	if goal == "Stamp" then
		return points.stamp
	elseif goal == "Give" then
		return points.giveStand
	elseif goal == "Take" then
		local rack = points.rack
		local rack2 = if session.state.bought.Rack2 then points.rack2 else nil
		if rack2 and feet and flatDistance(feet, rack2) < flatDistance(feet, rack) then
			return rack2
		end
		return rack
	end
	return points.pc
end

local function updateGuide(
	player: Player,
	session: Session,
	fixed: boolean,
	open: boolean,
	lea: HandsOnRules.LeaState,
	leaLevel: number,
	now: number
)
	local state = session.state
	local counts = HandsOnRules.Count(state)
	local balance = EconomyService.GetBalance(player) or 0
	local offerPrice = HandsOnRules.ShopPrice(HandsOnRules.PcOffer(open, state.bought, leaLevel))
	local trainPrice = if lea == "Hired" then HandsOnRules.LeaTrainPrice(leaLevel) else nil
	local view: HandsOnGuide.View = {
		stage = HandsOnRules.Stage(fixed, open),
		stamp = counts.stamp,
		lotLeft = HandsOnRules.LotLeft(state),
		skis = counts.skis,
		carrying = state.carrying,
		carryMax = state.carryMax,
		hireReady = lea == "Ready" and balance >= HandsOnStart.LeaHireCents,
		shopReady = (open and offerPrice ~= nil and balance >= offerPrice)
			or (trainPrice ~= nil and balance >= trainPrice),
	}
	local profile = PlayerDataService.GetProfile(player)
	local derived = HandsOnGuide.Derive({
		slopeOpen = open,
		servedByHand = PadService.GetServedByHand(player),
		shopSteps = if profile then (HandsOnSave.Decode(profile.Data.handsOn)) else 0,
		leaHired = lea == "Hired",
	})
	local learned = HandsOnGuide.Merge(learnedBy[player] or {}, derived)
	local goal = HandsOnGuide.Pick(HandsOnGuide.Available(view), learned)
	local feet = feetOf(player)
	local spot = if goal then guideSpot(session, goal, feet) else nil
	local distance = if spot and feet then flatDistance(feet, spot) else nil
	local known = goal ~= nil and learned[goal] == true
	session.guide = HandsOnGuide.Step(session.guide, if spot then goal else nil, known, distance, now)
	local shown = if session.guide.showing and spot and goal then goal :: string else ""
	local at = if shown ~= "" then spot else nil
	if shown ~= session.guideShown then
		log(
			player,
			if shown == ""
				then "pas au sol : cachés"
				else `pas au sol : {shown} ({if known then "rappel" else "1re fois"})`
		)
	end
	if shown ~= session.guideShown or at ~= session.guideAt then
		session.guideShown, session.guideAt = shown, at
		player:SetAttribute(ATTR.Guide, if shown ~= "" then shown else nil)
		player:SetAttribute(ATTR.GuideAt, at)
	end
end

local function step(player: Player, now: number)
	local session = sessions[player]
	local wanted = FeatureGate.IsOn(FEATURE, player)
		and ValleyService.IsOccupiedBy(player)
		and EconomyService.GetBalance(player) ~= nil
	if not wanted then
		if session then
			stop(player)
		end
		return
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return
	end
	if session and (session.index ~= index or session.layoutOn ~= NewStartLayout.IsOn()) then
		stop(player) -- vallée ou place changée : la boucle repart sur les nouvelles places
		session = nil
	end
	if session == nil then
		session = start(player, index)
		if session == nil then
			return
		end
	end
	-- Achats sauvegardés : relus une fois. Ensuite, si la sauvegarde ne dit plus la même chose que la session (profil
	-- d'essai remis à neuf en Studio), la session repart de la sauvegarde au pas suivant.
	restore(player, session)
	local profile = PlayerDataService.GetProfile(player)
	if
		session.restored
		and profile ~= nil
		and HandsOnSave.Decode(profile.Data.handsOn) ~= HandsOnSave.Steps(session.state.bought)
	then
		log(player, "achats de la session différents de la sauvegarde : la session repart")
		learnedBy[player] = nil -- profil remis à neuf : les pas au sol repartent de la 1re fois
		stop(player)
		return
	end
	-- Affichage seulement (prix grisé au PC) : l'achat relit le solde. Sans effet si la valeur ne change pas.
	player:SetAttribute(ATTR.PcAfford, (EconomyService.GetBalance(player) or 0) >= session.offerPrice)
	local open = slopeOpen(player)
	local fixed = repaired(player)
	if HandsOnRules.PcLit(fixed, open) ~= session.pcShown then
		publish(player, session) -- téléski réparé (ou piste posée ailleurs) : le PC s'allume
	end
	local lea, leaLevel = leaInfo(player)
	local teamPrice = leaPrice(lea, leaLevel)
	player:SetAttribute(ATTR.LeaAfford, teamPrice ~= nil and (EconomyService.GetBalance(player) or 0) >= teamPrice)
	if lea ~= session.leaShown then
		publish(player, session) -- Léa débloquée, ou embauchée par un autre chemin
	end
	local pause = session.leaBreak
	local moment = LeaBreakRules.Step(
		pause,
		now,
		PlayerDataService.GetPlayTime(player),
		lea == "Hired" and open and FeatureGate.IsOn("LeaBreak", player),
		ChestService.SceneOpen(player)
	)
	if moment == "Start" then
		log(player, "Léa part en pause café")
		leaLeaves(player, session)
	elseif moment == "End" then
		local bonus = LeaBreakRules.Bonus(pause)
		log(player, `Léa revient de pause : {pause.byHand} client(s) tamponné(s) par le joueur, bonus {bonus}`)
		leaReturns(session, pause.byHand > 0)
		if bonus > 0 and pay(player, session, bonus, 1, "Lea") then
			-- Attributs à part : un encaissement de Léa dans le même pas écrase PaidKind / PaidCents avant que le
			-- client les lise (le bonus passait alors inaperçu, test PS5 du 19/12).
			player:SetAttribute(ATTR.LeaBonus, bonus)
			player:SetAttribute(ATTR.LeaBonusSeq, ((player:GetAttribute(ATTR.LeaBonusSeq) :: number?) or 0) + 1)
		end
	end
	if lea == "Hired" then
		local ready: { number } = {}
		for _, customer in session.state.customers do
			if customer.phase == "WaitStamp" then
				table.insert(ready, customer.id)
			end
		end
		-- Léa tamponne : état avancé d'abord, puis UN crédit, sans appui du joueur.
		local stamped, ids, cents, released =
			HandsOnRules.LeaStamp(session.state, now, leaLevel, LeaBreakRules.Kept(pause, ready))
		if cents > 0 then
			session.state = stamped
			log(player, `Léa tamponne x{#ids}, +{cents}`)
			-- Le « €/s » ne compte que l'argent vraiment reçu (crédit accepté) ; posé avant HandsOnLeaCashed (publié
			-- juste après) : la ligne du HUD apparaît avec une valeur.
			if pay(player, session, cents, #ids, "Lea") then
				session.leaCashed = true
				session.leaSince = session.leaSince or now
				table.insert(session.leaIncome, { at = now, cents = cents })
				publishIncome(player, session, now)
			end
			toGiveSpot(session, stamped, ids)
			if #released > 0 then
				depart(player, session, released, 0, RELEASE_PAUSE) -- elle a fini le lot commencé par le joueur
			end
			publish(player, session)
		end
	end
	if session.leaSince then
		publishIncome(player, session, now) -- la moyenne suit le temps (sans effet si la valeur ne change pas)
	end
	-- Aucun client tant que la piste n'est pas ouverte. Léa embauchée : plus de monde par arrivée.
	local after, events = HandsOnRules.Tick(session.state, now, open, lea == "Hired")
	if events then
		apply(player, session, after, events)
	elseif session.state.carrying > 0 and (session.carry == nil or session.carry.Parent == nil) then
		publish(player, session) -- personnage réapparu : les paires reviennent sur son dos
	end
	if sessions[player] == session then
		updateGuide(player, session, fixed, open, lea, leaLevel, now)
	end
end

function HandsOnService.GetDebug(player: Player): { [string]: any }?
	local session = sessions[player]
	if session == nil then
		return nil
	end
	local state = session.state
	local counts = HandsOnRules.Count(state)
	local figures = 0
	for _ in session.figures do
		figures += 1
	end
	return {
		customers = #state.customers,
		arriving = counts.arriving,
		stamp = counts.stamp,
		stamped = counts.stamped,
		lotLeft = HandsOnRules.LotLeft(state),
		skis = counts.skis,
		leaving = counts.leaving,
		carrying = state.carrying,
		carryMax = state.carryMax,
		paidCents = state.paidCents,
		served = state.served,
		pcLit = session.pcShown,
		slopeOpen = slopeOpen(player),
		stage = HandsOnRules.Stage(repaired(player), slopeOpen(player)),
		groupSize = HandsOnRules.GroupSize(os.clock() - state.startedAt, session.leaShown == "Hired"),
		lea = session.leaShown,
		bought = boughtList(state.bought),
		offer = HandsOnRules.PcOffer(slopeOpen(player), state.bought, select(2, leaInfo(player))),
		stampEach = HandsOnRules.StampEach(state.bought, select(2, leaInfo(player))),
		skisEach = HandsOnRules.SkisEach(state.bought),
		servedByHand = PadService.GetServedByHand(player),
		nextArrivalIn = math.max(0, state.nextArrivalAt - os.clock()),
		figures = figures,
		guide = session.guide.goal,
		guideShown = session.guideShown,
		learned = HandsOnGuide.List(learnedBy[player] or {}),
		leaBreakIn = if session.leaBreak.nextAt then session.leaBreak.nextAt - os.clock() else nil,
		leaOnBreak = session.leaBreak.endsAt ~= nil,
		leaByHand = session.leaBreak.byHand,
	}
end

-- ===== MET_Debug =====

HandsOnService.Help = table.freeze({
	"HandsOnStart [true|false] [cible]  (Studio + store de test : nouvelle boucle du début, pour ce joueur et cette session)",
	"HandsOnShapes [true|false] [cible]  (Studio + store de test, session : étape « Forme » de la 1re piste verte au PC, 2 formes ; éteint par défaut)",
	"HandsOnPress [cible]  (Studio : rejoue un appui du joueur là où il se tient)",
	'HandsOnView true|false | "Reset" | "<réglage>", nombre | (rien) [cible]  (Studio : fige la vue du tampon pour la régler à l\'œil ; réglages : EyeHeightStuds, BackStuds, SideStuds, PitchDegrees, Fov, PassFrontStuds, PassSlideStuds, PassWidthStuds, LiftStuds, ToolScale, ToolOutStuds, ToolFrontStuds, SlateInStuds, SlateFrontStuds, SlateScale, FaceTurns (0 à 3 : quarts de tour de la face du forfait), MarkScale (taille de la marque), PcBackStuds, PcUpStuds, PcFov (caméra de l\'écran du PC : recul, hauteur, champ ; relus à l\'ouverture du PC) ; sans argument : imprime les valeurs à recopier dans la Config)',
	'HandsOnCamera "Vue"|"Off"|"Fov"|"Plongee"|"C"|"A" [cible]  (Studio : caméra du tampon ; Vue = par défaut, vue fixe du comptoir ; Off = caméra libre, rien ne bouge ; essais : Fov = champ resserré un instant, Plongee = au-dessus du plateau, C = par-dessus l\'épaule, A = ancienne première personne)',
	"HandsOnProof [cible]  (Studio, environ 3 min : joue le début sans joueur : réparation, piste offerte, 2 puis 3 clients (un appui par forfait), un lot abandonné, les 4 achats du PC dans l'ordre, puis Léa : déblocage au 20e client, embauche, tampon automatique, 1 niveau du trait ; ≈ 90 s ; RÉPARE, POSE, EMBAUCHE et règle le compteur vraiment sur le profil d'essai, avec de l'argent Debug ; lignes [HandsOn][Proof], rend { ok, steps })",
	"HandsOnOpening [cible]  (Studio, boucle du début allumée pour ce joueur : rejoue l'ouverture « Marcel sur son banc » chez lui, ≈ 21 s ; rien n'est écrit dans le profil)",
	"HandsOnLeaBreak [true|false] [cible]  (Studio + store de test, session : pause café de Léa ; true = la prochaine part 3 s après si Léa est embauchée)",
	"HandsOnServed <nombre> [cible]  (Studio : règle le compteur de clients servis à la main du profil d'essai, par exemple 19 pour débloquer Léa au client suivant)",
})

function HandsOnService.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	commands.HandsOnStart = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = true
		if on ~= nil then
			done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
			if done then
				learnedBy[player] = nil -- pas au sol : mémo de session remis à zéro (le reste se déduit du profil)
			end
		end
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
			provisional = HandsOnStart.Provisional,
			session = HandsOnService.GetDebug(player),
		}
	end
	commands.HandsOnLeaBreak = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = on == nil or FeatureGate.SetOverride("LeaBreak", player, on ~= false)
		local session = sessions[player]
		if done and session and on == true and session.leaBreak.endsAt == nil then
			session.leaBreak.nextAt = os.clock() + 3
		end
		return { ok = done, on = FeatureGate.IsOn("LeaBreak", player), session = HandsOnService.GetDebug(player) }
	end
	-- Ouverture du nouveau début (Config/HandsOnOpening, scène client) : le serveur dit seulement de la rejouer
	-- (ProgressEvent existant, kind « HandsOnOpening », lu en Studio seulement par CinematicController).
	commands.HandsOnOpening = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not RunService:IsStudio() then
			return { ok = false, error = "Studio seulement" }
		end
		if not FeatureGate.IsOn(FEATURE, player) then
			return {
				ok = false,
				error = "boucle du début éteinte pour ce joueur (MET_Debug « HandsOnStart true » d'abord)",
			}
		end
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "HandsOnOpening" })
		log(player, "ouverture « Marcel sur son banc » rejouée (MET_Debug)")
		return {
			ok = true,
			note = "≈ 21 s, passable ; lignes [Arrival] / [HandsOn] / [Cinematic] dans la sortie du client",
		}
	end
	commands.HandsOnShapes = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		if on ~= nil then
			shapesOn[player] = if on ~= false then true else nil
			local session = sessions[player]
			if session then
				session.shape = HandsOnShapes.Default
				player:SetAttribute(ATTR.ShapePick, nil)
				publish(player, session)
			end
			log(player, `choix de forme de la piste : {if shapesOn[player] then "allumé" else "éteint"}`)
		end
		return {
			ok = true,
			on = shapesOn[player] == true,
			shapes = HandsOnShapes.Ids,
			posed = player:GetAttribute(ATTR.Shape),
		}
	end
	commands.HandsOnPress = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local outcome = press(player)
		return { ok = true, outcome = outcome, session = HandsOnService.GetDebug(player) }
	end
	-- Réglage À L'ŒIL de la vue du tampon par le studio (17/12 : trois réglages à l'aveugle ont raté).
	--   HandsOnView(true|false)        : fige (ou rend) la vue du tampon, objets posés, tampon levé ;
	--   HandsOnView("Réglage", nombre) : remplace un réglage de Config StampView / StampProps pour la session ;
	--   HandsOnView("Reset")           : revient à la Config ;
	--   HandsOnView()                  : rend les valeurs en cours, à recopier dans la Config.
	commands.HandsOnView = function(what: unknown, value: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local session = sessions[player]
		local function rebuild()
			-- Les objets du plateau (tampon, encreur, ardoise) sont reposés d'après les réglages.
			if session then
				local set = session.folder:FindFirstChild("StampSet")
				if set then
					set:Destroy()
				end
				local board = session.slate
				local model = if board then board.Parent else nil
				session.slate = nil
				session.slateLabels = {}
				session.slateShown = ""
				if model then
					model:Destroy()
				end
				publish(player, session)
			end
		end
		if typeof(what) == "boolean" then
			player:SetAttribute(HOLD_ATTR, if what then true else nil)
			log(player, `vue du tampon figée : {what}`)
		elseif what == "Reset" then
			for _, key in HandsOnCameraRules.TuneKeys do
				player:SetAttribute(HandsOnCameraRules.TuneAttribute(key), nil)
			end
			rebuild()
		elseif typeof(what) == "string" then
			if HandsOnCameraRules.Default(what) == nil or typeof(value) ~= "number" or value ~= value then
				return {
					ok = false,
					error = 'Attendu : true|false, "Reset", ou un réglage et un nombre',
					keys = HandsOnCameraRules.TuneKeys,
				}
			end
			player:SetAttribute(HandsOnCameraRules.TuneAttribute(what), HandsOnCameraRules.Value(what, value))
			rebuild()
		elseif what ~= nil then
			return { ok = false, error = 'Attendu : true|false, "Reset", ou un réglage et un nombre' }
		end
		-- Valeurs en cours, dans l'ordre de la Config : à recopier telles quelles (StampView puis StampProps).
		local values: { [string]: number } = {}
		local lines: { string } = {}
		for _, key in HandsOnCameraRules.TuneKeys do
			local current = HandsOnCameraRules.Value(key, player:GetAttribute(HandsOnCameraRules.TuneAttribute(key)))
			values[key] = current
			local changed = current ~= HandsOnCameraRules.Default(key)
			table.insert(lines, `{key} = {current},{if changed then "  -- réglé" else ""}`)
		end
		print("[HandsOnView] réglages en cours :\n\t" .. table.concat(lines, "\n\t"))
		return { ok = true, hold = player:GetAttribute(HOLD_ATTR) == true, values = values, lines = lines }
	end
	commands.HandsOnCamera = function(mode: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		if mode ~= "Vue" and mode ~= "Fov" and mode ~= "Plongee" and mode ~= "A" and mode ~= "C" and mode ~= "Off" then
			return {
				ok = false,
				error = 'Mode attendu : "Vue" (par défaut), "Off", "Fov", "Plongee", "C" ou "A"',
				mode = player:GetAttribute(CAMERA_ATTR),
			}
		end
		-- Absent = par défaut : vue fixe du comptoir pendant le tampon. Les autres : essais.
		player:SetAttribute(CAMERA_ATTR, if mode == "Vue" then nil else mode)
		log(player, `caméra du geste : {mode}`)
		return { ok = true, mode = mode }
	end
	commands.HandsOnServed = function(count: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if typeof(count) ~= "number" or not PadService.SetServedByHandForDebug(player, count) then
			return { ok = false, error = "Nombre attendu ; Studio + store _DEV ou mémoire seulement" }
		end
		log(player, `compteur de clients servis réglé à {PadService.GetServedByHand(player)}`)
		return {
			ok = true,
			servedByHand = PadService.GetServedByHand(player),
			session = HandsOnService.GetDebug(player),
		}
	end
	commands.HandsOnProof = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local ok, reply = pcall(prove, player)
		if not ok then
			proving[player] = nil
			warn(`[HandsOn][Proof] erreur : {reply}`)
			return { ok = false, error = tostring(reply) }
		end
		return reply
	end
end

function HandsOnService.Init() end

function HandsOnService.Start()
	CounterService.HandsOnPress:Connect(function(player: Player)
		press(player)
	end)
	Net.OnServerEvent(Network.Names.HandsOnShape, HandsOnShapes.ValidArgs, function(player: Player, id: unknown)
		chooseShape(player, id :: HandsOnShapes.Id) -- schéma déjà vérifié par Net (une des deux chaînes)
	end)
	CrewService.HandsOnTeam:Connect(function(player: Player, action: string, trait: string?)
		team(player, action, trait)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		proving[player] = nil
		shapesOn[player] = nil
		learnedBy[player] = nil
		stop(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		stop(player)
	end)
	task.spawn(function()
		local warned = 0
		while true do
			task.wait(TICK)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(step, player, now)
				if not ok and warned < 5 then
					warned += 1
					warn(`[HandsOn] {err}`)
				end
			end
		end
	end)
end

return HandsOnService
