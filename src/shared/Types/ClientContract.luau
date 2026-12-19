--!strict
-- ClientContract : noms des attributs répliqués et types des messages serveur -> client. Propriétaire : lead-luau-developer.
-- Le client LIT ces attributs et ÉCOUTE ces messages ; il n'écrit jamais rien qui fasse autorité.
-- Référence : docs/TechnicalArchitecture.md §3 et §4.

local Refonte = require(script.Parent.Refonte)
local Station = require(script.Parent.Station)

-- Attributs posés par le serveur sur l'objet Player (répliqués à tous les clients).
local PlayerAttributes = table.freeze({
	DataState = "DataState", -- string : "Loading" | "Loaded" (PlayerDataService)
	-- boolean (relecture QA SAV-02, 2026-12-11 ; PlayerDataService) : true = la sauvegarde est EN ATTENTE (au moins
	-- SessionLock.PendingAfterFailures écritures ratées de suite, panne DataStore) ; false = rétablie (première écriture
	-- réussie) ; absent = jamais en attente pendant la session. Affichage seulement (bandeau ui-ux « Sauvegarde en
	-- attente, ne quitte pas tout de suite ») ; le client ne décide rien. Même valeur que le signal serveur
	-- PlayerDataService.SaveHealthChanged.
	SavePending = "SavePending",
	-- Chargement du début (consigne du créateur du 2026-12-11 ; contrat ui-ux docs/ui/DEMARRAGE.md §16). EXCEPTION à
	-- l'en-tête : attributs LOCAUX posés par le CLIENT (client/Cinematic/ArrivalLoader), jamais répliqués ni lus par le
	-- serveur, affichage seulement. Lus par UI/BootScreen (barre et étiquette). Absents : l'écran garde sa progression.
	-- number 0..1 : avancement du chargement (Utilities/StartupLoadRules.ArrivalProgress) ; 1 = tout est chargé.
	ArrivalProgress = "ArrivalProgress",
	-- string : "Valley" | "Station" | "Ready" (clés de Strings.Boot.Stages ; StartupLoadRules.ScreenStage).
	ArrivalStage = "ArrivalStage",
	Cents = "Cents", -- number : solde en CENTIMES entiers (EconomyService, au chargement et à chaque mouvement)
	-- Courbe B (DEC-093 ; posés SEULEMENT pour un profil v18, EconomyRenown.Enabled = true ; absents sinon : l'interface
	-- tolère nil). Lecture seule côté client, aucune autorité.
	-- boolean : solde au plafond (Limits.MaxCents, 90 Bn€) : un crédit a été ÉCRÊTÉ (MA1) ; message « Réserve pleine »
	-- (ui-ux). Remis à false dès que le solde repasse sous le plafond.
	ReserveFull = "ReserveFull",
	RenownTier = "RenownTier", -- number : palier de renommée 0..10 (EconomyRenown.Tiers ; nom : Tiers[n + 1].name)
	-- number : facteur de recette client (renommée × (1 + Q / 100) × affluence × après-chalet, RenownTier.Compute ;
	-- quartiers compris, DEC-098 option A), affichage « ×n clients par skieur »
	RenownFactor = "RenownFactor",
	-- number : Q, % de visiteurs des quartiers ouverts par l'arche (DEC-143, DEC-144 : RenownTier.QuarterPct, 0 avant le
	-- niveau 48 de l'arche),
	-- fiche du palier et annonce « s'éveillent » (ui-ux). Déjà compris dans RenownFactor : affichage seulement.
	RenownQuarterPct = "RenownQuarterPct",
	-- DEC-172 / DEC-173 (lot 2, EconomyService.RefreshMult ; posés SEULEMENT drapeau Features.MultiplicativeBuys allumé) :
	-- palier des achats multiplicatifs (0..7, MultRules.TierOf) et facteur de recette (>= 1 : produit des sauts et des
	-- bonus possédés, MultRules.Compute). IncomePerMinute reste AVANT ce facteur : € par seconde réels affichés =
	-- IncomePerMinute / 60 × MultFactor (ui-ux, lot 5). Affichage seulement.
	MultTier = "MultTier",
	MultFactor = "MultFactor",
	-- DEC-187 (Q3) : number ou nil, achats faits / achats qu'il faut pour ouvrir le palier suivant (part OpenShare,
	-- MultRules.NextShare) ; nil si le palier suivant a un ouvreur. Plaque « 🔒 72 / 90 achats » (UpgradePanel).
	MultNextOwned = "MultNextOwned",
	-- DEC-190 : boolean, joueur placé au guichet (« mode guichet », CounterService) : E / Carré encaisse plus vite.
	AtCounter = "AtCounter",
	MultNextNeed = "MultNextNeed",
	MultFloor = "MultFloor", -- number : DEC-183, plancher de prix du joueur (MultRules.Compute().floor), lu par MultPrices
	EarnedBoostStock = "EarnedBoostStock", -- string : réserve des boosts gagnés « n×3,n×4,n×5 » (BoostService)
	EarnedBoostActive = "EarnedBoostActive", -- number : multiplicateur du boost gagné en cours (0 = aucun)
	EarnedBoostEndsAt = "EarnedBoostEndsAt", -- number : os.time() serveur de fin du boost gagné en cours (0 = aucun)
	-- DEC-162 / DEC-163 (BoostService, au chargement puis à chaque seconde SEULEMENT si la valeur change : achat d'une
	-- plaque de l'arche, carnet) : number, coup de pouce de l'ouverture du profil (NewStartRules.WelcomeBoostOf : 2,0
	-- au départ … 1 au carnet ou drapeau NewStart éteint). Affichage seulement : badge « ×2 » du HUD (UI/IncomeLine).
	WelcomeBoost = "WelcomeBoost",
	CurrentObjective = "CurrentObjective", -- string : ObjectiveId affiché, "" si tous réussis (ObjectiveService)
	ObjectivesCompleted = "ObjectivesCompleted", -- number : objectifs de la Config réussis (ObjectiveService)
	-- string : identifiants des objectifs de la Config réussis, ordre de la Config, « a,b » ; "" si aucun
	-- (ObjectiveService ; lecture : EconomyRules.ParseCompletedList). Journal de l'histoire exact dans l'ordre libre.
	ObjectivesDone = "ObjectivesDone",
	-- Menu Objectifs en chapitres (2026-12-17, Features.ObjectivesBook ; ObjectiveService) : boolean, vrai quand le menu
	-- est allumé pour ce joueur (drapeau ou dérogation Studio) ; absent sinon. Affichage seulement.
	ObjectivesBook = "ObjectivesBook",
	-- string : numéros des chapitres dont la récompense a été réclamée, « 1,2 » ; "" si aucun (ObjectiveService ;
	-- lecture : Utilities/ObjectivesBookRules.ParseClaimed). Posé seulement quand le menu est allumé.
	ChaptersClaimed = "ChaptersClaimed",
	ValleyIndex = "ValleyIndex", -- number : 1..6, vallée du joueur, 0 si aucune (ValleyService)
	StationOpen = "StationOpen", -- boolean : station ouverte (StationService ; ouverture forcée Studio comprise)
	-- Jalon 5 (VisitorService, au plus 1 fois par seconde, seulement si la valeur change) :
	Reputation = "Reputation", -- number : réputation 0..100, arrondie au dixième
	Stars = "Stars", -- number : paliers de réputation atteints 0..5 (DEC-068 : seuils 50, 65, 80, 88, 95) (ne redescend jamais)
	IncomePerMinute = "IncomePerMinute", -- number : CENTIMES gagnés par la station sur les 60 dernières s simulées (DEC-162 : client compté à son arrivée au guichet, encaissé ou non, une seule fois ; DEC-163, part automatique allumée : seulement l'argent versé, part à l'arrivée puis reste au service ; avant facteurs de renommée et de dépense, SAUF le facteur permanent du nouveau début EconomyNewStart.SpendFactor, compris depuis le 2026-12-12 soir)
	VisitorCount = "VisitorCount", -- number : visiteurs simulés dans la vallée du joueur
	-- Jalon 5 (ConstructionService) :
	GiftsPending = "GiftsPending", -- number : décorations offertes en attente (la prochaine décoration est gratuite)
	-- Construction encadrée (B6, ConstructionService au chargement) : décors rangés et remboursés parce qu'ils
	-- étaient sur un emplacement ou une allée (« Émile a rangé N décorations (remboursées) ») ; absent si aucun.
	DecorTidied = "DecorTidied",
	-- Phase 2 (SettingsService) : réglages du joueur, forme compacte SettingsRules.ToAttribute (entiers séparés par
	-- des virgules, ~100 caractères). Posé au chargement AVANT DataState = "Loaded", puis après chaque SettingsSave
	-- accepté. Lu par SettingsController (SettingsRules.FromAttribute). Répliqué à tous les clients comme tout
	-- attribut de Player : contenu sans enjeu (préférences d'affichage), jamais lu par le jeu des autres.
	Settings = "Settings",
	-- Phase 3 (CinematicService) : cinématiques déjà vues (D12), identifiants triés séparés par des virgules
	-- (CinematicRules.EncodeSeen ; "" si aucune). Posé au chargement AVANT DataState = "Loaded", puis à chaque ajout.
	-- Lu par CinematicController (arrivée longue au premier lancement, courte ensuite). Sans enjeu (aucune valeur de jeu).
	CinematicsSeen = "CinematicsSeen",
	-- DEC-157 point 5 (Services/GuideSeenService, Utilities/GuideSeenRules) : guides déjà vus, entiers de bits séparés par
	-- des virgules (« 5,0 ») ; "" si aucun. Posé au chargement avant DataState = "Loaded", puis après chaque guide vu.
	-- Lecture seule (GuideSeenRules.FromAttribute).
	GuidesSeen = "GuidesSeen",
	-- Phase 3, tranche A (GDD v1.3 §10.3). Calculés par le SERVEUR seulement (le client ne les envoie jamais) ;
	-- posés au chargement puis seulement si la valeur change.
	StationBeauty = "StationBeauty", -- number : beauté de la station 0..100 (BeautyService)
	BeautyBase = "BeautyBase", -- number : beauté du lieu « Pied des pistes » 0..100 (BeautyService)
	BeautyRental = "BeautyRental", -- number : beauté du lieu « Location » 0..100 (BeautyService)
	BeautyCafe = "BeautyCafe", -- number : beauté du lieu « Café » 0..100 (BeautyService)
	BeautyVillage = "BeautyVillage", -- number : beauté du village 0..100, ajoutée à StationBeauty (BeautyService, lot 2)
	-- DEC-087 (paliers de beauté par lieu, contrat Types/Beauty ; BeautyService, lecture seule côté client). Lieux :
	-- Base, Rental, Cafe, Village. Palier 0..4 (★ Coquet, ★★ Charmant, ★★★ Superbe, ★★★★ Carte postale).
	BeautyTierBase = "BeautyTierBase", -- number : palier du pied des pistes 0..4
	BeautyTierRental = "BeautyTierRental", -- number : palier de la location 0..4
	BeautyTierCafe = "BeautyTierCafe", -- number : palier de la buvette 0..4
	BeautyTierVillage = "BeautyTierVillage", -- number : palier du village 0..4
	-- number : version de bâtiment qui manque pour le palier suivant alors que la beauté suffit (2 ou 3 ; village : niveau
	-- d'un commerce), 0 sinon (« encore la version réaliste de la buvette pour Carte postale »).
	BeautyNeedBase = "BeautyNeedBase",
	BeautyNeedRental = "BeautyNeedRental",
	BeautyNeedCafe = "BeautyNeedCafe",
	BeautyNeedVillage = "BeautyNeedVillage",
	-- number : recette des achats « en plus » des paliers, en CENTIMES PAR MINUTE, moyenne des 5 dernières minutes
	-- (VisitorService, posée au plus une fois par seconde et seulement si elle change) : « ≈ +6 €/min ».
	BeautyEarnBase = "BeautyEarnBase",
	BeautyEarnRental = "BeautyEarnRental",
	BeautyEarnCafe = "BeautyEarnCafe",
	BeautyEarnVillage = "BeautyEarnVillage",
	-- Relecture QA m1 : number, version du meilleur bâtiment du lieu (1..3 ; village : niveau du meilleur commerce 0..3)
	-- = PlaceTier.version (Types/Beauty) ; l'aperçu de pose la compare à Economy.Beauty.TierVersion.
	BeautyVersionBase = "BeautyVersionBase",
	BeautyVersionRental = "BeautyVersionRental",
	BeautyVersionCafe = "BeautyVersionCafe",
	BeautyVersionVillage = "BeautyVersionVillage",
	-- BEAUTE v0.2 §3 (conseil du village) : number, beauté encore à gagner par les plaques du village non achetées
	-- (VillageService ; 0 = toutes achetées) et par les plaques de niveau des commerces non achetées (0 = toutes).
	BeautyVillagePlatesLeft = "BeautyVillagePlatesLeft",
	BeautyVillageLevelsLeft = "BeautyVillageLevelsLeft",
	SnowQuality = "SnowQuality", -- number : qualité moyenne de la neige de la piste 0..100, au dixième (SlopeService)
	ServiceNote = "ServiceNote", -- number : note de service 0..100 (VisitorService, NoteRules ; affichage seulement)
	-- string : les 4 critères de la note de service en entiers 0..100, « attente,accueil,restauration,entretien »
	-- (VisitorService, NoteRules.ServiceDetailAttribute ; posé avec ServiceNote ; affichage seulement : UI/StationPanel).
	ServiceDetail = "ServiceDetail",
	GlobalNote = "GlobalNote", -- number : note globale 0..100, vers laquelle tend la réputation (VisitorService)
	LandmarkGifts = "LandmarkGifts", -- string : repères offerts posables, genres triés séparés par des virgules (ConstructionService)
	-- Phase 3, tranche B (GroomerService) : passage de la dameuse du joueur.
	GroomerState = "GroomerState", -- string : "" (à pied) | "Boarding" (sortie du garage) | "Driving" | "Done" (en haut)
	GroomerProgress = "GroomerProgress", -- number : avancement du passage 0..1 au centième (« Piste damée 45 % »)
	GroomerThrottle = "GroomerThrottle", -- boolean : la dameuse avance (moteur, vibration douce : effets du client)
	-- U0-B (P3, mission 7.2 « toutes les pistes damées ») : lecture seule pour l'interface, posés par le serveur au
	-- chargement puis à chaque changement de neige ou de pistes (Roblox ne réplique pas une valeur inchangée).
	SlopesGroomed = "SlopesGroomed", -- number : pistes « Damées » (neige moyenne >= seuil de la 7.2) (SlopeService)
	SlopesTotal = "SlopesTotal", -- number : pistes tracées, celles que compte la 7.2 (SlopeService)
	GroomerNextSlope = "GroomerNextSlope", -- number : identifiant de la piste que la PROCHAINE sortie prendra, 0 = aucune
	GroomerNextColor = "GroomerNextColor", -- string : couleur de cette piste ("Green" | "Blue" | "Red" | "Black"), "" = aucune
	GroomerSlope = "GroomerSlope", -- number : piste du passage EN COURS (GroomerService), 0 à pied
	GroomerColor = "GroomerColor", -- string : couleur de la piste du passage en cours, "" à pied
	-- DEC-085 (dameuse améliorable, GroomerService) : posés au départ de la session, remis à false / 0 à pied.
	GroomerCruiseReady = "GroomerCruiseReady", -- boolean : régulateur disponible pour cette session (Confort 1)
	GroomerCruise = "GroomerCruise", -- boolean : régulateur ENGAGÉ (voyant vert « Régulateur » de l'écran de conduite)
	GroomerLeg = "GroomerLeg", -- number : piste en cours dans la session (« Piste 2 / 5 »), 0 à pied
	GroomerLegs = "GroomerLegs", -- number : pistes prévues dans la session (1 sans enchaînement), 0 à pied
	-- Vestiges d'Émile et histoire (schéma v7, GDD v1.4 §11). Posés au chargement AVANT DataState = "Loaded", puis à
	-- chaque changement. Lecture par l'interface seulement (aucune autorité).
	Heritage = "Heritage", -- string : « Id=Ruin|Repaired|Cleared » dans l'ordre de Config/Heritage (HeritageRules.ToAttribute)
	StoryChapter = "StoryChapter", -- number : chapitre en cours (1 au prototype)
	StoryMissions = "StoryMissions", -- string : « Mission=Locked|Open|Done » dans l'ordre de Config/Story (StoryService)
	StoryFinds = "StoryFinds", -- string : « Mission=m<centimes> » ou « Mission=s<rang du souvenir> » (StoryRules.FindsAttribute)
	StorySouvenirs = "StorySouvenirs", -- number : souvenirs d'Émile reçus (rangs 1..n de Config/Story.Souvenirs)
	-- Alpha (Types/Alpha) : NOMS réservés au lot 1 (contrat pour l'ui-ux), posés par le service de chaque lot à partir
	-- de son branchement ; absents tant que la fonctionnalité n'existe pas (l'interface doit tolérer nil).
	-- Guide des Neiges (GuideService, lot V1-G ; contrat complet : Types/V1, « CONTRAT pour ui-ux » du Guide). Posés au
	-- chargement puis seulement s'ils changent ; lecture seule.
	Flakes = "Flakes", -- number : note du Guide des Neiges 0..5 (0 = jamais visité)
	BestFlakes = "BestFlakes", -- number : meilleur niveau du Guide atteint 0..5
	-- number : workspace:GetServerTimeNow() estimé de la fin de la visite en cours (recalé après une fermeture), 0 sinon
	GuideVisitUntil = "GuideVisitUntil",
	GuideVisitLeft = "GuideVisitLeft", -- number : secondes de station ouverte restantes de la visite en cours, 0 sinon
	GuideScore = "GuideScore", -- number : dernière note sur 100 de la session (0 avant la 1re note de la session)
	-- string : « pistes,remontees,accueil,restauration,beaute » (entiers 0..20) de la dernière note de la session, ""
	GuideCriteria = "GuideCriteria",
	GuideLowest = "GuideLowest", -- string : critère le plus bas (Types/V1.GuideCriterion) de la dernière note, ""
	ArrivalBoost = "ArrivalBoost", -- number : multiplicateur temporaire d'arrivées en points de % (plafond 50) (lot 5)
	Staff = "Staff", -- string : « Rôle=grade:Hired|Fired|Paused » (lot 4, StaffService)
	ChaletOwned = "ChaletOwned", -- boolean : cabane achetée (lot 6, ChaletService)
	SpawnChoice = "SpawnChoice", -- string : "Base" | "Chalet" (lot 6)
	Chests = "Chests", -- number : coffres non ouverts (lot 6, ChestService)
	Shards = "Shards", -- number : éclats (lot 6)
	Collection = "Collection", -- string : identifiants possédés, triés, séparés par des virgules (lot 6)
	Discoveries = "Discoveries", -- number : découvertes trouvées (lot 6, DiscoveryService)
	NightLights = "NightLights", -- boolean : éclairage nocturne acheté (lot 3)
	Collaborator = "Collaborator", -- number : UserId du collaborateur actuel (propriétaire) ou du propriétaire aidé, 0 sinon (lot 7)
	Solo = "Solo", -- boolean : serveur « Jouer seul » (lot 7)
	-- Alpha, lot 2 (VisitorService, DomainRules ; posés au chargement puis seulement si la valeur change) :
	LiftPassPrice = "LiftPassPrice", -- number : CENTIMES du forfait domaine en vigueur (500 : 1 remontée, 800 : 2)
	Attractiveness = "Attractiveness", -- number : multiplicateur d'arrivées du domaine (1 = aucun bonus), au centième
	OperatingLifts = "OperatingLifts", -- number : remontées en service (valides et reliées à une piste valide)
	-- Refonte des 10 premières minutes (DEC-040 à DEC-046, Types/Refonte ; posés par les services de B2 au chargement
	-- AVANT DataState = "Loaded", puis seulement si la valeur change ; absents avant B2 : l'interface tolère nil).
	Phase = "Phase", -- string : "Awakening" (boutons au sol) | "FreeBuild" (carnet d'Émile acheté)
	PadsVisible = "PadsVisible", -- string : « idChantier,idPetitPlus » (Work puis Small ; "" pour une voie vide)
	PadsBought = "PadsBought", -- number : boutons achetés (planche d'avancement « 9 / 43 »)
	PadsTotal = "PadsTotal", -- number : boutons de la phase du Réveil (Config)
	ArrivalsPerMinute = "ArrivalsPerMinute", -- number : skieurs/min qui arrivent, au dixième (calcul serveur)
	SkiersPresent = "SkiersPresent", -- number : skieurs présents (servis récents + files), affichage du HUD
	SkiersWelcomed = "SkiersWelcomed", -- number : skieurs accueillis depuis le début (stats.skiersWelcomed ; Ma station, DEC-181)
	SkiersPerMinuteBest = "SkiersPerMinuteBest", -- number : record de skieurs/min, au dixième (stats.bestArrivalsTenths ; DEC-181)
	CoinFactor = "CoinFactor", -- number : facteur des « +x € » au-dessus des skieurs (nouveau début × achats ; DEC-181, affichage)
	Level = "Level", -- number : niveau du joueur (1..)
	Xp = "Xp", -- number : XP dans le niveau en cours
	XpNeeded = "XpNeeded", -- number : R(niveau), XP du niveau en cours (barre fine)
	SkillPoints = "SkillPoints", -- number : ❄ disponibles (dérivés, SkillTreeRules.AvailablePoints)
	Skills = "Skills", -- string : compétences acquises, identifiants triés séparés par des virgules
	Mastery = "Mastery", -- string : « BRANCHE=n » séparés par des virgules (maîtrises, cosmétique)
	-- DEC-136 point 3 (SEC-06) : secondes UNIX serveur où la prochaine réattribution sera permise (0 ou passé = permise ;
	-- comparer à workspace:GetServerTimeNow()). Affichage seulement : le serveur revérifie (SkillTreeRules.RespecWait).
	RespecReadyAt = "RespecReadyAt", -- number
	Crew = "Crew", -- string : « Poste=embauché(0|1):Speed:Kindness:Extra » séparés par des virgules (ex. « Tickets=1:2:1:0 »)
	BoostStock = "BoostStock", -- string : « Party=n,Speed=n » (boosts gratuits en réserve)
	PartyEndsAt = "PartyEndsAt", -- number : fin de la Fête (secondes UNIX serveur ; comparer à workspace:GetServerTimeNow()), 0 = aucune
	SpeedEndsAt = "SpeedEndsAt", -- number : fin du boost Vitesse, 0 = aucun
	-- DEC-071 point 3 (lot U0-A, MovementService ; lecture : Controllers/SpeedController, bouton du HUD de l'ui-ux) :
	EarlySpeedOn = "EarlySpeedOn", -- boolean : vitesse ×2 du début activée (état du serveur)
	EarlySpeedAvailable = "EarlySpeedAvailable", -- boolean : ×2 du début encore disponible (outil pas débloqué)
	-- Skis du joueur (DEC-089 point 3, DEC-090 ; Services/SkiService ; lecture : Controllers/SkiController, ui-ux) :
	SkisOwned = "SkisOwned", -- boolean : skis d'Émile possédés (mission 2.3 réussie)
	SkisMode = "SkisMode", -- string : "Foot" | "Skis" | "Carry" (état accepté par le serveur)
	-- Boules de neige (DEC-097 point 10, ECONOMIE_BOUTIQUE_V2 §16.5.6 ; Services/SnowballService ; lecture :
	-- Controllers/SnowballController, ui-ux). ABSENTS tant que Config/Features.Snowballs = false.
	SnowballsOn = "SnowballsOn", -- boolean : le lancer est proposé (drapeau allumé ET skis du joueur possédés)
	SnowballGadget = "SnowballGadget", -- string : lanceur tenu (Config/Snowball.Gadgets ; "Snowball" = à la main)
	PartyLeftToday = "PartyLeftToday", -- number : secondes de Fête encore activables ce jour réel
	-- DEC-068 « Coup de feu au guichet » (BoostService ; horloge du serveur, comparer à workspace:GetServerTimeNow()) :
	RushEndsAt = "RushEndsAt", -- number : fin du Coup de feu (secondes UNIX serveur), 0 = inactif
	RushReadyAt = "RushReadyAt", -- number : instant où on peut le relancer (attente de 600 s après la fin), 0 = prêt
	-- Arbre v2, signatures B du lot 1 (SignatureService, DEC-074 / DEC-080 ; horloge du serveur, comparer à
	-- workspace:GetServerTimeNow() ; posés au chargement puis seulement s'ils changent ; affichage seulement) :
	LeverEndsAt = "LeverEndsAt", -- number : fin de l'Heure de pointe en cours (chrono « 0:47 »), 0 = aucune
	LeverReadyAt = "LeverReadyAt", -- number : le levier se tire de nouveau à cet instant (il remonte lentement), 0 = prêt
	LeverBy = "LeverBy", -- string : "Player" | "Marcel" (dernière Heure de pointe) | "" (jamais)
	BellReadyAt = "BellReadyAt", -- number : fin de la recharge de la cloche (anneau de recharge, 480 s), 0 = prête
	BellArrivesAt = "BellArrivesAt", -- number : arrivée du car d'Émile en route (15 s), 0 = aucun car en route
	BellRegrouping = "BellRegrouping", -- number : skieurs du dernier car encore à reprendre (> 0 : cloche pas prête)
	NightSkiing = "NightSkiing", -- boolean : nocturne en cours (PIS_SB acquise et nuit) : toast « Nocturne ! » au front montant
	LiftWaitTBar = "LiftWaitTBar", -- number : attente estimée au téléski (s), panneau « Files partagées » (REM_SA)
	LiftWaitChair = "LiftWaitChair", -- number : attente estimée au télésiège (s), 0 sans télésiège
	-- U1 (DEC-108) : au moins 3 skieurs attendent au téléski depuis 10 s sans interruption (VisitorRules.QueueFull) ;
	-- aide « + capacité » du projecteur (HintCapacity). Mis à jour au changement seulement ; affichage seulement.
	LiftQueueFull = "LiftQueueFull", -- boolean
	DailyNextDay = "DailyNextDay", -- number : prochain jour du cadeau (1..7)
	DailyStreak = "DailyStreak", -- number : jours récupérés au total (« Série : 12 jours »)
	DailyReadyAt = "DailyReadyAt", -- number : secondes UNIX serveur où le cadeau sera prêt (0 ou passé = prêt)
	-- Relecture QA du 2026-12-12 (DailyGiftService) : boolean, vrai tant que le serveur RETIENT le tout 1er cadeau
	-- (DEC-155, moment du besoin pas encore venu) ; DailyReadyAt est alors repoussée sans fin et n'est pas un vrai
	-- minuteur : le client affiche « Bientôt » sans compte à rebours. Faux sinon. Affichage seulement.
	DailyHeld = "DailyHeld",
	DecorsOwed = "DecorsOwed", -- string : décorations offertes à poser (genres séparés par des virgules)
	-- DEC-119 / DEC-120 : string : coffre de glace du PROCHAIN cadeau ("IceEpic" | "IceKey", genre de ChestOddsRequest),
	-- "" sinon ou si les coffres sont éteints pour le joueur. Sert à montrer « Détails » avant l'ouverture du cadeau.
	DailyIce = "DailyIce",
	-- DEC-147 (DailyGiftService, Utilities/LegacyRules.Publish) : famille « Héritage de Steve » ; posés au chargement et
	-- à chaque changement ; lus par TOUS les clients (Controllers/LegacyController : skin des skis et traînée des autres
	-- joueurs) et par l'écran du cadeau (UI/DailyGift). Affichage seulement.
	LegacyOwned = "LegacyOwned", -- string : identifiants possédés (Config/SteveLegacy.Items), séparés par des virgules
	LegacySkis = "LegacySkis", -- string : rareté du skin des skis de Steve porté (Config/Rarities), "" = aucun
	LegacyTrail = "LegacyTrail", -- string : rareté de la traînée de poudreuse portée, "" = aucune
	LegacyDog = "LegacyDog", -- string : rareté du chien de Steve porté (compagnon SteveDog, CompanionService), "" = aucun
	LegacyCabin = "LegacyCabin", -- boolean : cabine-œuf possédée (posée à sa place fixe par LegacyService)
	-- DEC-058 : plus d'attribut VisitorLook (les visiteurs n'ont pas de version d'apparence : modèles P9 dès le départ).
	-- Grand chalet du sommet (SummitService, DEC-059 ; posé au chargement puis à chaque changement) : `gc` de la
	-- sauvegarde (Utilities/SummitRules.Decode : blocs, site, découverte, jour de soirée). Lecture seule côté client.
	SummitState = "SummitState",
	-- boolean : sentier du sommet ouvert (télésiège d'Émile réparé), aucune indication du site (D9).
	SummitTrailOpen = "SummitTrailOpen",
	-- number : workspace:GetServerTimeNow() de l'arrivée du dernier hôte de la suite VIP (0 = aucun dans la session).
	-- Lot 2 : l'hôte est posé par le serveur (Station/Summit/VipGuest) pendant EconomySummit.Vip.GuestSeconds.
	SummitVipAt = "SummitVipAt",
	-- Village de montagne (VillageService, DEC-062 ; posé au chargement puis à chaque changement) : `vg` de la sauvegarde
	-- (Utilities/VillageRules.Decode : plaques, sites B, village ouvert). Lecture seule côté client (train, maisons).
	VillageState = "VillageState",
	-- DEC-068 : `vl` (lotissements possédés, entier 0..63, bit n - 1 = Lot<n> ; VillageRules.HasLot), posé avec VillageState.
	VillageLots = "VillageLots",
	-- DEC-087 : `vn` (niveaux 2 et 3 des commerces du village, entier 0..4095, bit n - 1 = Config/EconomyVillage.Levels[n] ;
	-- Utilities/VillageLevelRules.Has / LevelOf), posé avec VillageState. Lecture seule (fiche « Village » : « Niveaux 3 / 12 »).
	VillageLevels = "VillageLevels",
	-- Chalets 2 et 3 de l'après-chalet (AfterChaletService, DEC-092 ; posé au chargement puis à chaque changement) :
	-- `ac` de la sauvegarde (entier 0..2^29 - 1 ; Utilities/AfterChaletRules : Has, Selected, OwnsStyle, Posts). Lecture
	-- seule côté client (tableau « Styles » de l'ui-ux).
	AfterChaletState = "AfterChaletState",
	-- Gains hors ligne (OfflineService, lot V1-1, DEC-066 ; contrat complet : Types/V1.OfflineIncomeNotice). Posés UNE fois
	-- au chargement, en même temps que la Remote Notice { kind = "OfflineIncome", cents, minutes } ; 0 sinon. Lecture
	-- seule : repli pour montrer la carte « Pendant ton absence… » après une cinématique.
	OfflineIncomeCents = "OfflineIncomeCents", -- number : CENTIMES versés au chargement de cette session (0 = rien)
	OfflineIncomeMinutes = "OfflineIncomeMinutes", -- number : minutes d'absence comptées (DEC-107 J : 120 à 480)
	-- DEC-107 J : boolean, vrai si le crédit a été réduit au plafond du palier (« coffre du veilleur plein » : texte
	-- ui-ux). Posé en même temps que les deux attributs ci-dessus.
	OfflineIncomeCapped = "OfflineIncomeCapped",
	-- DEC-111 point 18 corrigé (Services/NextActionService) : prochaine action conseillée de la carte « Bon retour »,
	-- posée UNE fois au chargement d'un joueur qui REVIENT (absence d'au moins NextActionRules.MinAbsenceSeconds) ;
	-- absente sinon. Chaîne « genre|identifiant|prix » (Utilities/NextActionRules.Encode / Decode). Lecture seule.
	NextAction = "NextAction",
	-- U1 (DEC-110 technique 1, Services/HeritageCinematic) : true tant que la grande réparation est payée (plaque TBar6)
	-- et que le dernier boulon n'est pas serré (grand bouton « Maintiens pour réparer ») ; absent sinon.
	HeritageBoltPending = "HeritageBoltPending",
	-- U1 (ACCUEIL_10_MIN §3.5, DEC-110 C ; Services/WelcomeService, Utilities/WelcomeRules) : true quand l'accueil est fini
	-- (cinématique de la grande réparation finie, ou 10:00 de jeu) ; absent pendant l'accueil. Lecture seule.
	WelcomeOver = "WelcomeOver",
	-- U1 (DEC-110 C) : true quand le niveau du joueur peut s'afficher au HUD (3:30 de jeu, ou accueil fini) ; absent
	-- avant. Affichage seulement (ui-ux : masquer la jauge de niveau tant qu'il est absent).
	LevelVisible = "LevelVisible",
	-- Contenu V1, lot V1-2 (V1Service, VisitorService ; contrat : Types/V1). Lecture seule côté client.
	V1State = "V1State", -- number : entier `v1` du profil (Utilities/V1Save.Decode : plaques V1, sites)
	SchoolStudents = "SchoolStudents", -- number : élèves passés au tapis de l'école sur les 60 dernières secondes
	ThirdSlopeGoal = "ThirdSlopeGoal", -- string : "" | "Open" (télésiège posé, objectif 3e piste) | "Done"
	-- Nouveau début, lot 4 (DEC-143) : objectif « Embauche ta 1re employée » ; string "" | "Open" (plaque de Léa courante,
	-- prime encore possible) | "Done" ; absent drapeau éteint (Services/NewStartService ; affichage : UI/NewStartGoalUi).
	HireFirstGoal = "HireFirstGoal",
	-- Cabane, lot V1-3 bis (TreehouseService ; contrat : Types/V1). Lecture seule côté client.
	ChocolateReady = "ChocolateReady", -- boolean : cabane finie ET chocolat d'Émile du jour pas encore reçu
	-- « Jouer seul », lot V1-5 (SoloService ; contrat : Types/V1). Lecture seule côté client.
	ServerKind = "ServerKind", -- string : "Public" | "Solo" (serveur réservé : « Rejoindre un serveur public » à la place de « Jouer seul »)
	ChestContents = "ChestContents", -- string : genres rangés dans le coffre de la cabane, séparés par « , » (ordre des places) ; "" = vide
	-- Lot G1 (DEC-089 ; contrats seulement : posés par les services des lots G3 à G7 quand leur drapeau s'allume, absents
	-- avant ; l'interface tolère nil). Lecture seule côté client.
	-- string : compteurs de pitié « n1,…,n7 » (ordre des genres de Config/EconomyShop.Chests puis de leurs règles),
	-- affichés « Garanti : Épique ou mieux au plus tard au 10e coffre (encore 4) »
	ChestPity = "ChestPity",
	ChestStock = "ChestStock", -- string : coffres gagnés en stock « pin,alpin,sommet,aurore » (genres ChestKindList)
	ShopBought = "ShopBought", -- number : bits des emplacements de la vitrine achetés aujourd'hui (bit index - 1)
	AlbumCollected = "AlbumCollected", -- number : bits des pages d'album récupérées (bit index - 1)
	-- string : quêtes « id:objectif:progression:récupérée(0|1) » séparées par « , » (3 quotidiennes puis 3 hebdomadaires ;
	-- "" = tableau pas encore ouvert)
	Quests = "Quests",
	QuestsResetAt = "QuestsResetAt", -- number : secondes UNIX serveur du prochain tirage quotidien
	QuestsWeekResetAt = "QuestsWeekResetAt", -- number : secondes UNIX serveur du prochain tirage hebdomadaire (lot G5)
	Legends = "Legends", -- number : Album des légendes (15 bits « venu » + 15 bits « exaucé », Utilities/LiveSave)
	LegendHere = "LegendHere", -- string : visiteur légendaire présent ("V01".."V15") ou ""
	LegendProgress = "LegendProgress", -- string : « progression/objectif » de sa demande, "" sans visiteur
	RaceTrack = "RaceTrack", -- string : piste de la descente en cours, "" sinon
	RaceStartedAt = "RaceStartedAt", -- number : workspace:GetServerTimeNow() du départ (chrono affiché), 0 sinon
	RaceBests = "RaceBests", -- string : « piste:meilleurMs:médaille » séparés par « , »
	-- Motoneige du joueur (DEC-097 points 12 et 14 ; Services/SnowmobileService ; lecture : Controllers/
	-- SnowmobileController, écran de conduite de l'ui-ux). Lecture seule côté client.
	SnowmobileReady = "SnowmobileReady", -- boolean : « Prendre la motoneige » possible (drapeau allumé ET débloquée)
	SnowmobileState = "SnowmobileState", -- string : "" (à pied) | "Driving" | "Passenger" (Types/Ride.RideState)
	SnowmobileSpeed = "SnowmobileSpeed", -- number : vitesse du serveur (studs/s, entier, signée) pendant la conduite
	-- string : dernier arrêt forcé du conducteur, "Climb" (pente trop raide) | "Edge" (bord de la zone) | "Obstacle",
	-- "" quand elle roule (2026-12-13, tests du 12/12 « elle s'arrête toute seule » ; SnowmobileRules.BlockedAfterStep)
	SnowmobileBlocked = "SnowmobileBlocked",
	-- Écran des habillages (2026-12-11, Utilities/SnowmobileSkinRules.Publish ; lecture : UI/SnowmobileUi) :
	SnowmobileSkinChoice = "SnowmobileSkinChoice", -- string : choix sauvegardé ("" automatique, "Origin", identifiant)
	SnowmobileSkinActive = "SnowmobileSkinActive", -- string : habillage posé au PROCHAIN départ ("Origin" si aucun)
	SnowmobileSkinsOwned = "SnowmobileSkinsOwned", -- string : cartes possédées (origine comprise), séparées par « , »
	-- Sac (collection v6, Services/BagService ; lecture : Controllers/BagController -> UI/GadgetBag). Lecture seule.
	BagOn = "BagOn", -- boolean : le sac est proposé (Config/Features.Bag allumé ET profil chargé)
	BagSlots = "BagSlots", -- string : identifiants des 5 places séparés par « , » ("" = place vide)
	BagSize = "BagSize", -- number : 4, ou 5 avec le sac de guide équipé (Utilities/CollectionSave.BagSize)
	BagInHand = "BagInHand", -- number : place tenue en main (objet « Hold »), 0 = rien
	-- Modèles de station (DEC-098, StationModelService ; absents tant que Features.StationModels est éteint pour ce
	-- joueur ; contrat docs/ui/CONSTRUIRE_MODELES.md §6.2). Le détail (emplacements, objets) : Remote ModelsState.
	StationModel = "StationModel", -- string : id du modèle adopté (Config/StationModels)
	ModelsUnlocked = "ModelsUnlocked", -- string : ids débloqués séparés par « , »
	ModelsSeen = "ModelsSeen", -- string : ids déjà annoncés (champ `mu`) séparés par « , »
	ModelCooldownEnds = "ModelCooldownEnds", -- number : Workspace:GetServerTimeNow() de fin d'attente (0 = aucune)
	-- DEC-099 (télésiège animé, Services/ChairRideService ; lecture : Controllers/ChairRideController et, pour les places
	-- prises, ChairLiftController / VisitorController). string : siège attribué au joueur,
	-- « <OwnerUserId>|<LiftId>|<siège k>|<place 1..4>|<heure d'embarquement (serveur)>|<heure d'arrivée> » ; absent :
	-- pas sur le télésiège. Lecture seule : le serveur décide, le client ne fait qu'asseoir son personnage.
	ChairRide = "ChairRide",
	-- DEC-099, compagnons (Services/CompanionService ; lecture : Controllers/CompanionController). string : nom du modèle
	-- du compagnon qui suit ce joueur (Config/Companions.Models) ; absent : aucun. Posé seulement si Features.Companions
	-- est allumé, ou par la dérogation Studio « CompanionsOn » de MET_Debug.
	Companion = "Companion",
	-- Coffres v7 (Features.ItemsV7 ou dérogation « ItemsV7On » ; Services/ItemsV7Service, LuckService).
	-- Lecture seule, affichage seulement (écran du coffre, HUD) ; le serveur décide de tout.
	CocoaCups = "CocoaCups", -- number : tasses de chocolat actives (0..2)
	CocoaEnds = "CocoaEnds", -- string : « <fin tasse 1>|<fin tasse 2> » (os.time(), 0 = vide)
	SpeedPotionEnds = "SpeedPotionEnds", -- number : fin du thermos (os.time(), 0 = aucun)
	PosterEnds = "PosterEnds", -- number : fin de l'affiche (os.time(), 0 = aucune)
	PotionCharges = "PotionCharges", -- string : « <chocolat>|<thermos>|<affiche> » charges restantes
	AuroraNext = "AuroraNext", -- number : os.time() du retour de la charge d'aurore (0 = prête ; propriétaire seulement)
	AuroraOwned = "AuroraOwned", -- boolean : aurore du catalogue (SkyAurora) possédée (Controllers/ConsumablesController)
	RadioOwned = "RadioOwned", -- boolean : radio possédée (clients +10 %)
	-- DEC-136 point 2 (bonus des coffres ; Services/ChestBonusService). Affichage seulement ; le serveur décide de tout.
	-- number : dixièmes de minute de recette encore permis aujourd'hui aux bonus d'argent des coffres (plafond du jour) ;
	-- toujours posé dès le profil chargé, coffres allumés.
	ChestBonusMoneyLeft = "ChestBonusMoneyLeft",
	-- number : secondes de jeu en ligne restantes au bon de −20 % (0 = aucun bon ; posé seulement si le bon est allumé
	-- par la Config). Le client peut barrer le prix d'une étape de bâtiment (prix remisé : Utilities/ChestBonusRules
	-- .DiscountedPrice) ; le serveur applique la remise lui-même.
	ChestCoupon = "ChestCoupon",
	-- boolean : une aurore boréale offerte par un coffre est prête (lancement : Remote ConsumableUse("SkyAurora")).
	AuroraGift = "AuroraGift",
	-- DEC-107 C : number : os.time() serveur du DON de la radio par la progression (palier EconomyShop.Radio.GrantTier),
	-- posé UNE fois, pendant la session du don (absent sinon). Le client peut fêter le don (« La radio de la station est
	-- à toi : les clients paient +10 % ») ; affichage seulement.
	RadioGiftAt = "RadioGiftAt",
	-- DEC-107 E (Services/RegionPolicyService) : boolean : true = coffres PAYANTS interdits pour ce joueur
	-- (PolicyService ArePaidRandomItemsRestricted, ou réponse inconnue / en échec : prudence). Posé dès l'arrivée (true
	-- tant que la réponse n'est pas arrivée). Le client grise l'achat de coffre en € (« Indisponible dans ta région ») ;
	-- le serveur refuse de toute façon (ActionResult error = "RegionRestricted"). Les coffres GAGNÉS (cadeau du jour,
	-- quêtes, récompenses) restent ouvrables.
	PaidRandomRestricted = "PaidRandomRestricted",
	SpendFactor = "SpendFactor", -- number : facteur de la recette « Customer » (radio × affiche × soir), affichage
	PurpleSeen = "PurpleSeen", -- number : soirs violets vus (souvenir d'album à Config/Evenings.PurpleSeenGoal)
	-- Coffres v7, objets portés (Services/WornV7Service ; lecture : Controllers/WornFxController). string : id du
	-- catalogue équipé ET possédé à la place "Aura" / "Impact" (Config/WornFx) ; absent : aucun ou drapeau éteint.
	Aura = "Aura",
	Impact = "Impact",
	-- Boutique Robux du lancement (Services/RobuxShopService, Types/RobuxShop ; absents tant que Features.RobuxShop est
	-- éteint). Écrits par le SERVEUR seulement ; affichage seulement (le serveur revérifie tout à l'achat).
	RobuxShopOn = "RobuxShopOn", -- boolean : boutique active pour ce joueur
	RobuxVip = "RobuxVip", -- boolean : pass VIP possédé (répliqué à tous : titre doré, tag de chat)
	RobuxX2 = "RobuxX2", -- boolean : pass ×2 argent possédé
	PackState = "PackState", -- string : Types/RobuxShop.PackStatus ("Hidden" | "Offered" | "Expired" | "Bought")
	PackEndsAt = "PackEndsAt", -- number : fin de la fenêtre de 24 h du pack (os.time() du serveur ; 0 = aucune)
	PackX2Left = "PackX2Left", -- number : secondes de ×2 du pack restantes (temps en ligne)
	PackX2Active = "PackX2Active", -- boolean : le ×2 du pack s'applique (false : il attend un temporaire plus fort)
	PioneerSign = "PioneerSign", -- boolean : enseigne dorée du guichet (pack ; répliqué à tous)
	PioneerSled = "PioneerSled", -- boolean : motoneige « Pionnier » dans l'inventaire (pack)
	RobuxPricePack = "RobuxPricePack", -- number : prix en Robux lu par GetProductInfo (0 = inconnu : ne rien afficher)
	RobuxPriceVip = "RobuxPriceVip",
	RobuxPriceX2 = "RobuxPriceX2",
	-- Classements mondiaux (lot G6, Services/LeaderboardService ; absent tant que Features.Leaderboards est éteint).
	-- boolean : classements actifs (l'entrée du menu peut s'afficher) ; le top arrive par la Remote LeaderboardUpdate.
	LeaderboardsOn = "LeaderboardsOn",
	-- Audit « revenir, acheter » (DEC-148 point 3 ; Services/CommunityService, Services/OfflineService). Écrits par le
	-- SERVEUR seulement ; le client ne décide rien.
	-- A1 : boolean, vrai quand la proposition « Me prévenir quand mon cadeau est prêt » est due (après le 1er cadeau,
	-- une fois par profil) ; absent sinon. Le client montre la fenêtre Roblox puis répond CommunityAck.
	NotifPromptDue = "NotifPromptDue",
	-- A7 : number, identifiant du groupe Roblox à proposer (invitation due : 20 min de jeu, une fois par profil) ;
	-- absent sinon. Le client appelle GroupService:PromptJoinAsync(id) puis répond CommunityAck.
	GroupInviteDue = "GroupInviteDue",
	-- A7 : boolean, titre « Habitant de la vallée » (cadeau du groupe, donné une fois) ; répliqué à tous (titre au-dessus
	-- de la tête, Controllers/VipTitleController ; le titre VIP passe devant).
	ValleyResident = "ValleyResident",
	-- A3 : number, secondes pour remplir la caisse hors ligne si le joueur part maintenant (OfflineRules.BoxSeconds :
	-- 0 avant le carnet, station fermée ou sans référence). Mis à jour toutes les 10 s.
	OfflineBoxSeconds = "OfflineBoxSeconds",
	-- A3 : boolean, la caisse était pleine au retour (posé au chargement avec OfflineIncomeCents).
	OfflineBoxFull = "OfflineBoxFull",
})

-- Refonte : bouton au sol (Model Station/Pad_<PadId>, PadService, B2). Lecture seule côté client : l'état « trop cher /
-- disponible », le remplissage de l'anneau et « encore 18 s » se calculent avec Cents et IncomePerMinute ; l'achat
-- n'envoie que l'identifiant (PadBuy). La position vient du gabarit (Utilities/PadPlaces : à l'emplacement de l'objet
-- acheté), jamais du client.
-- Construction encadrée (B6) : plaque d'emplacement (Model Station/SpotPad_<SpotId>, SpotService). Posée seulement
-- sur un emplacement LIBRE où un objet de la famille peut être construit maintenant (CONSTRUCTION_ENCADREE §4.3).
-- Marcher dessus n'achète rien : le client propose « [Carré] Construire ici » et envoie BuildAtSpot(kind, spotId).
local SpotPadAttributes = table.freeze({
	SpotId = "SpotId", -- string : identifiant de Config/ValleyTemplate.Emplacements
	Family = "SpotFamily", -- string : famille (Types/Spots.SpotFamily)
	OwnerUserId = "OwnerUserId", -- number
	Kinds = "SpotKinds", -- string : genres constructibles ici maintenant, séparés par des virgules (ordre du plateau)
	Price = "Price", -- number : CENTIMES, prix du moins cher de `Kinds` (« dès 40 € »)
	Size = "PadSize", -- number : côté de la dalle en studs (8)
})

local PadAttributes = table.freeze({
	PadId = "PadId", -- string : identifiant de Config/EconomyProgression.Pads
	OwnerUserId = "OwnerUserId", -- number
	Lane = "Lane", -- string : "Work" | "Small"
	Price = "Price", -- number : CENTIMES (prix serveur)
	State = "PadState", -- string : "Locked" | "Open" (Types/Refonte.PadServerState)
	Condition = "Condition", -- string : condition affichée si Locked (ex. "Stars2"), "" sinon
	HoldSeconds = "HoldSeconds", -- number : 0 ou 0,5 (confort client au-delà de 50 €)
	Icon = "Icon", -- string : clé d'icône pour l'ui-ux (genre de l'objet construit)
	Size = "PadSize", -- number : côté de la dalle carrée en studs (6 petit plus, 8 chantier ; PadRules.ModelKind)
	-- Relecture QA M4 (plaques d'apparence « Look_* » seulement ; BeautyService.LookEffect, affichage) :
	LookPlace = "LookPlace", -- string : lieu de l'objet "Base" | "Rental" | "Cafe" ("" : hors des lieux)
	LookOpensTier = "LookOpensTier", -- number : palier ouvert par l'achat 1..4 (au lieu LookPlace), 0 = look seulement
})
-- DEC-056 : PLAQUES D'APPARENCE (après le carnet d'Émile, 3 au plus) = mêmes Model Station/Pad_<PadId> et mêmes
-- attributs, PadId « Look_<cible>_<version>[_<id d'objet>] » (Utilities/LookRules.ParsePadId : cible, version 2 ou 3) ;
-- Lane "Work" (8 × 8, bâtiment ou remontée) ou "Small" (6 × 6) ; Icon = genre de l'objet ou identifiant de la cible ;
-- State toujours "Open". Achat par la même Remote PadBuy(padId). QA M4 : LookPlace et LookOpensTier (mis à jour à
-- chaque recalcul de la beauté) : « +4 Beauté → Superbe : +2 clients sur 100 » ou « Look seulement ».

-- Aperçu d'une plaque à venir (Model Station/PadPreview_<PadId>, PadService ; décision du créateur du 2026-12-07) : les
-- 2 boutons suivants du parcours (PadRules.Shown), posés à l'emplacement de leur objet (Utilities/PadPlaces), anneau
-- éteint et petit prix au-dessus (BillboardGui « PreviewTag » posé par le serveur, PadModels.CreatePreviewPad). PAS
-- d'attribut PadId : RefonteView.Pads et PadGuide ne les voient pas (ni achat, ni empreintes, ni panneau normal).
local PadPreviewAttributes = table.freeze({
	PreviewId = "PadPreviewId", -- string : identifiant de Config/EconomyProgression.Pads
	OwnerUserId = "OwnerUserId", -- number
	Lane = "Lane", -- string : "Work" | "Small"
	Price = "Price", -- number : CENTIMES (prix serveur)
	Size = "PadSize", -- number : côté de la dalle carrée en studs
})

-- Refonte : comptoir d'un poste (Model Station/Counter_<Post>, CounterService, B2). Mis à jour au changement seulement
-- (arrivée ou départ d'un client, embauche) : le client anime l'anneau de patience avec FrontAt + PatienceSeconds.
local CounterAttributes = table.freeze({
	Post = "Post", -- string : "Tickets" | "Rental" | "Bar"
	OwnerUserId = "OwnerUserId", -- number
	QueueLength = "QueueLength", -- number : clients dans la file (le 1er compris)
	FrontAt = "FrontAt", -- number : secondes UNIX serveur où le 1er client est arrivé au comptoir, 0 = personne
	FrontWant = "FrontWant", -- string : "Pass" | "Pack" | "Snack" (bulle), "" = personne
	FrontPrice = "FrontPrice", -- number : CENTIMES que paiera le 1er client (Fête comprise), 0 = personne
	PatienceSeconds = "PatienceSeconds", -- number : patience du 1er client, 0 = infinie (avant la 1re embauche, ACC_SB)
	Staffed = "Staffed", -- boolean : un employé tient le poste
	StaffCount = "StaffCount", -- number : employés au poste (1 + Renfort)
	MatX = "MatX", -- number : tapis de service, repère local (studs) : invite « [Carré] Encaisser »
	MatZ = "MatZ",
})

-- Attributs de Workspace (cycle jour / nuit de l'alpha, DayCycleService). Le client recalcule l'heure exacte avec
-- Utilities/DayCycleRules à partir de workspace:GetServerTimeNow() + DayCycleOffset : aucune réplication par seconde.
local WorldAttributes = table.freeze({
	DayCycleAnchor = "DayCycleAnchor", -- number : repère du cycle (os.time() de l'aube du jour 0)
	DayLengthSeconds = "DayLengthSeconds", -- number : durée du jour (900)
	NightLengthSeconds = "NightLengthSeconds", -- number : durée de la nuit (300)
	DayCycleOffset = "DayCycleOffset", -- number : décalage d'horloge (0 ; Studio : MET_Debug DayCycleSkip)
	DayPhase = "DayPhase", -- string : "Day" | "Night" (mis à jour au changement de phase)
	DayIndex = "DayIndex", -- number : numéro du jour de jeu
	-- DEC-105 (Services/EveningService ; lecture : Controllers/EveningSkyController et HUD de ui-ux). Absents quand
	-- Features.Evenings est éteint (et sans dérogation Studio « EveningsOn »).
	Evening = "Evening", -- string : "Orange" | "Purple" pendant le soir, "" sinon
	EveningEnds = "EveningEnds", -- number : os.time() de fin du soir en cours (0 hors soir)
	EveningNext = "EveningNext", -- string : soir suivant ("Orange" | "Purple")
	EveningNextAt = "EveningNextAt", -- number : os.time() de son début
	EveningAnnounce = "EveningAnnounce", -- boolean : soir violet dans moins d'une minute (« Le ciel rosit… »)
	-- Coffres v7, aurore (Services/ItemsV7Service ; lecture : Controllers/EveningSkyController). Absents drapeau éteint.
	AuroraUntil = "AuroraUntil", -- number : os.time() de fin de l'aurore du serveur (0 = aucune)
	AuroraCalmUntil = "AuroraCalmUntil", -- number : fin du ciel calme (aucune nouvelle aurore avant)
	AuroraOwner = "AuroraOwner", -- string : DisplayName de qui a lancé l'aurore ("" = aucune)
})

-- Attributs du Model de vallée Workspace.MET_Map.Valleys.Valley_<i> (ValleyService ; OriginCFrame, BoundsMin et
-- BoundsMax sont aussi posés par l'outil greybox).
local ValleyAttributes = table.freeze({
	ValleyIndex = "ValleyIndex", -- number : 1..6
	OwnerUserId = "OwnerUserId", -- number : UserId du propriétaire, 0 si libre
	OwnerName = "OwnerName", -- string : DisplayName du propriétaire, "" si libre
	State = "State", -- string : "Free" | "Reserved" | "Occupied"
	OriginCFrame = "OriginCFrame", -- CFrame : repère local de la vallée (= Origin.CFrame)
	BoundsMin = "BoundsMin", -- Vector3 : coin min du gabarit, repère local (caméra de construction)
	BoundsMax = "BoundsMax", -- Vector3 : coin max du gabarit, repère local
	SpawnLocal = "SpawnLocal", -- Vector2 : Spawn dans le plan local (zone interdite à la construction, R1)
	-- number : Models du dossier Station juste après la reconstruction au chargement (écouteurs de ValleyOccupied),
	-- 0 si libre. Pas mis à jour ensuite (constructions, démolitions) : sert seulement à l'arrivée du joueur
	-- (client/Cinematic/ArrivalLoader, 2026-12-09). Absent : l'arrivée attend la stabilité du compte.
	StationModels = "StationModels",
	-- Quartiers de renommée (DEC-098 §9 bis, point 6.6 ; Services/QuarterService, lu par Controllers/QuarterController) :
	-- number : palier dont les quartiers sont ouverts (6..10 ; 0 ou absent : aucun quartier). Changé PENDANT la
	-- session (achat de l'ouvreur) : les nouvelles maisons sortent de la neige en 3 s ; au chargement : posées tout de suite.
	QuarterTier = "QuarterTier",
	-- number : n° (StationModelSpec.order, 1..10) du plan dont les quartiers donnent les places des maisons.
	QuarterModel = "QuarterModel",
})

-- Attributs d'une Part de zone (Zones/*, tag World.ZoneTag), posés par l'outil greybox.
local ZoneAttributes = table.freeze({
	ZoneKind = "ZoneKind", -- string : "Building" | "Slope" | "Lift"
	ValleyIndex = "ValleyIndex", -- number : vallée à laquelle la zone appartient
})

-- Attributs du Model d'un bâtiment posé (Station/Building_<id>, ConstructionService). Lecture seule côté
-- client : aperçu indicatif (chevauchement) et cible de la démolition (BuildRemove envoie seulement l'id).
local BuildingAttributes = table.freeze({
	BuildingId = "BuildingId", -- number
	Kind = "Kind", -- string : BuildingKind
	X = "X", -- number : position locale (studs)
	Z = "Z", -- number
	Rot = "Rot", -- number : 0..23 (pas de 15°)
	OwnerUserId = "OwnerUserId", -- number
	Gifted = "Gifted", -- boolean : objet offert (démolition remboursée 0 €)
	Paid = "Paid", -- number : centimes payés (remboursement affiché)
	Level = "Level", -- number : niveau 1..Limits.MaxLevel (jalon 5 : amélioration de la location et du café)
	-- Phase 3 (tranche B : palette et rotation fine, CustomizeRules) :
	Colors = "Colors", -- string : « c1,c2,c3 », indices de palette (0 = couleur d'origine)
	FineRot = "FineRot", -- number : degrés ajoutés au cran (0..Limits.FineRotationMax) ; orientation = Rot x 15 + FineRot
	-- Refonte (UpgradeService, B2) : pastilles achetées, « ligne=n » séparés par des virgules (ex. « Poles=2,Motor=1 ») ;
	-- aussi posé sur le Model d'une remontée. Absent = aucune pastille.
	Steps = "Steps",
	-- Construction encadrée (B6) : emplacement occupé (Types/Spots), absent pour un décor ou le café.
	Spot = "Spot",
	-- DEC-056 (paliers visuels) : version du modèle 1..3 (1 blocs, 2 bois et détails, 3 réaliste) ; absent pour un genre
	-- sans versions (location). Affichage seulement (« Ma station »).
	LookVersion = "LookVersion",
	-- Sortie de neige (RiseRules) : workspace:GetServerTimeNow() de l'achat ou du nouveau modèle ; absent au chargement.
	AppearAt = "AppearAt", -- number
})

-- Attributs du Model de la piste posée (Station/Slope_<id>, SlopeService, jalon 4). Lecture seule côté client :
-- aperçu du téléski (liaison aux extrémités), cible de la démolition (SlopeRemove envoie seulement l'id), HUD.
local SlopeAttributes = table.freeze({
	SlopeId = "SlopeId", -- number
	OwnerUserId = "OwnerUserId", -- number
	StartX = "StartX", -- number : départ (premier point, en haut), repère local
	StartZ = "StartZ",
	EndX = "EndX", -- number : arrivée (dernier point, en bas), repère local
	EndZ = "EndZ",
	LengthMeters = "LengthMeters", -- number : longueur calculée par le serveur (m)
	Difficulty = "Difficulty", -- string : "Green" | "Blue" | "Red" | "Black"
	Paid = "Paid", -- number : centimes payés (remboursement affiché)
	-- Jalon 5 : points de contrôle du tracé (repère local), « x1,z1;x2,z2;… » au dixième de stud, du départ (haut)
	-- à l'arrivée (bas). Lu par VisitorController (descente des figurants). Au plus Economy.Slope.MaxPoints points.
	Points = "Points",
	-- Phase 3 : neige (SlopeService). SnowQuality : qualité moyenne 0..100 au dixième ; Snow : qualité de chaque
	-- tronçon de 20 m, du départ à l'arrivée, entiers 0..100 séparés par des virgules (rendu des états de neige).
	SnowQuality = "SnowQuality",
	Snow = "Snow",
})

-- Attributs du Model du téléski posé (Station/Lift_<id>, LiftService, jalon 4).
local LiftAttributes = table.freeze({
	LiftId = "LiftId", -- number
	OwnerUserId = "OwnerUserId", -- number
	BottomX = "BottomX", -- number : gare aval, repère local
	BottomZ = "BottomZ",
	TopX = "TopX", -- number : gare amont, repère local
	TopZ = "TopZ",
	LengthMeters = "LengthMeters", -- number
	Paid = "Paid", -- number : centimes payés
	Level = "Level", -- number : niveau 1..Limits.MaxLevel (jalon 5 : niv. 2 = une perche toutes les 5 s)
	Colors = "Colors", -- string : « c1,c2,c3 » (phase 3, tranche B : couleurs des gares, CustomizeRules)
	-- Alpha, lot 2 : genre de remontée, "TBar" (téléski) | "Chair" (télésiège). Absent sur un ancien serveur : "TBar".
	LiftKind = "LiftKind",
	-- DEC-099, télésiège animé (TrackModels.CreateLift, LiftService ; lu par Utilities/ChairCycle côté client et serveur).
	-- Aucune position de siège n'est répliquée : chaque client calcule la boucle depuis ces attributs et l'heure du serveur.
	ChairPath = "ChairPath", -- string : appuis du câble (monde, « x,y,z;… », ChairCycle.EncodePath), gare aval d'abord
	ChairOffset = "ChairOffset", -- number : demi-écart des câbles (studs) = rayon des poulies
	ChairSpeed = "ChairSpeed", -- number : vitesse du câble (studs/s), calée sur la montée des visiteurs
	LookVersion = "LookVersion", -- number : apparence 1..3 (LookRules : blocs, bois, réaliste) des gares et des sièges
	-- 2026-12-09 (retour du créateur sur « L'héritage ») : true sur le téléski de Steve restauré (poulie d'Émile, cabane
	-- du levier, lanternes, pylônes de l'Art ; Utilities/HeritageLiftRules, TrackModels.CreateLift). Absent sinon.
	HeritageRestored = "HeritageRestored",
})

-- Vestiges d'Émile : Model Station/Heritage/Heritage_<Id> (HeritageService), un par vestige non dégagé. Lecture seule
-- côté client (aperçu « sera dégagé », cible des actions Réparer / Dégager : l'intention n'envoie que l'identifiant).
local HeritageAttributes = table.freeze({
	HeritageId = "HeritageId", -- string : identifiant du vestige (Config/Heritage)
	State = "HeritageState", -- string : "Ruin" | "Repaired"
	OwnerUserId = "OwnerUserId", -- number
	X = "X", -- number : centre de l'emprise, repère local (studs)
	Z = "Z", -- number
	Clearable = "Clearable", -- boolean : « Dégager » possible au chapitre en cours
	Repairable = "Repairable", -- boolean : « Réparer » possible au chapitre en cours
	RepairCost = "RepairCost", -- number : centimes (Config/Economy.Heritage), 0 si non réparable
	Open = "Open", -- boolean : gare (rideau levé) et panneau (« STATION OUVERTE ») quand la station est ouverte
})

-- Phase 3, tranche B : Model de la dameuse en route (Station/Groomer_<UserId>, GroomerService). Visuel seulement.
local GroomerAttributes = table.freeze({
	OwnerUserId = "OwnerUserId", -- number
	Phase = "Phase", -- string : "Boarding" | "Driving" | "Done"
	-- DEC-085 : machine de la session (visuel : bande de stries, pièces de l'Art).
	BandStuds = "BandStuds", -- number : largeur de la bande de stries derrière la dameuse (13,6 / 16 / 19 / 22 / 25)
	Kit = "Kit", -- string : pastilles de la dameuse « Comfort=n,Speed=n,Width=n » (UpgradeRules.StepsAttribute)
	-- QA M2 (2026-12-09) : couleurs du garage « c1,c2,c3 » (CustomizeRules.ColorsText) : le client recolore les pièces
	-- du kit de l'Art qu'il pose sur sa copie lissée (Controllers/GroomerKitController).
	Colors = "Colors",
	-- 2026-12-09 (mouvement continu, diagnostics lisibles en Play, toutes les 0,5 s ; GroomerRules.Motion) :
	DiagSnaps = "DiagSnaps", -- number : images de conduite où la pose serveur a sauté (attendu : 0)
	DiagLateralJump = "DiagLateralJump", -- number : plus grand déplacement de côté en une image (studs, attendu < 1)
	DiagYawRate = "DiagYawRate", -- number : plus grande vitesse de rotation (degrés/s, plafond 60)
	DiagOffset = "DiagOffset", -- number : décalage latéral actuel par rapport à l'axe de la piste (studs)
})
-- U0-B (P2) : tag CollectionService de ce Model (posé par GroomerService) ; chaque client en montre une copie lissée
-- (GroomerController), pour le conducteur comme pour les autres joueurs. Model en diffusion atomique (Atomic).
local GROOMER_TAG = "MET_Groomer"
-- DEC-099 : tag CollectionService du Model d'un télésiège (LiftService) : sièges animés et embarquement des joueurs.
local CHAIR_LIFT_TAG = "MET_ChairLift"

-- Motoneige en route (Model Station/Rides/Snowmobile_<UserId>, SnowmobileService ; tag Types/Ride.Tag, diffusion
-- atomique). Visuel seulement : chaque client en montre une copie lissée (SnowmobileController).
local SnowmobileAttributes = table.freeze({
	OwnerUserId = "OwnerUserId", -- number : conducteur
	PassengerUserId = "PassengerUserId", -- number : passager, 0 si aucun
	-- boolean : un ami peut monter derrière (capacité Passager de l'objet du conducteur, hors course, place libre)
	PassengerOpen = "PassengerOpen",
	-- boolean : le conducteur accepte un passager (DEC-097 point 27 ; SnowmobileSeat). Fausse : place fermée.
	SeatOpen = "SeatOpen",
	-- string : habillage posé par le serveur (Config/Snowmobile.Skins, SnowmobileRules.SkinOf) ; absent = d'origine
	Skin = "Skin",
	-- Capacité active de l'habillage (2026-12-11 ; Types/Ride.ActiveAbility) : string "Dash" | "MountainCall", absent =
	-- aucune. Heures en temps du SERVEUR (Workspace:GetServerTimeNow) : AbilityReadyAt = de nouveau utilisable,
	-- AbilityUntil = fin de l'effet en cours (0 : aucun). Affichage et effets seulement (le serveur décide de tout).
	Ability = "Ability",
	AbilityReadyAt = "AbilityReadyAt",
	AbilityUntil = "AbilityUntil",
})

-- Chargement du début (consigne du créateur du 2026-12-11) : attributs LOCAUX du joueur, posés par le CLIENT
-- (ReplicatedFirst/MET_LoadingVeil, client/Cinematic/ArrivalLoader), jamais répliqués ni lus par le serveur (affichage
-- et diagnostic seulement). La barre de l'écran lit PlayerAttributes.ArrivalProgress / ArrivalStage (ci-dessus).
local StartupLoadAttributes = table.freeze({
	StartedAt = "MET_LoadStartedAt", -- number : os.clock() de la 1re image (voile de ReplicatedFirst)
	Phase = "MET_LoadPhase", -- string : StartupLoadPhase en cours (détail, plus fin que ArrivalStage)
	-- boolean : true = chargement fini (tout prêt et minimum passé, ou délai max) ; l'arrivée appelle ensuite
	-- BootScreen.HandOff, qui lève l'écran. Règle « prêt à lever » : Utilities/StartupLoadRules.Decide.
	Ready = "MET_LoadReady",
})

-- "Waiting" : avant le chargement (profil, vallée, personnage) ; "Ready" : tout est fini.
-- Étiquette de l'écran : StartupLoadRules.ScreenStage (Valley, Station, Ready).
export type StartupLoadPhase = "Waiting" | "Stream" | "Station" | "Content" | "Characters" | "Settle" | "Ready"

export type StartupLoadState = {
	progress: number, -- 0..1
	phase: StartupLoadPhase,
	ready: boolean, -- prêt à lever
}

export type DataState = "Loading" | "Loaded"
export type ValleyState = "Free" | "Reserved" | "Occupied"

-- Intention à laquelle répond un ActionResult (une valeur par Remote ToServer).
export type ActionKind =
	"BuildPlace"
	| "BuildRemove"
	| "SlopePlace"
	| "SlopeRemove"
	| "LiftPlace"
	| "LiftRemove"
	| "BuildUpgrade"
	| "BuildPaint"
	| "GroomerStart"
	| "GroomerExit"
	| "HeritageRepair"
	| "HeritageClear"
	-- Alpha (Utilities/AlphaRequests ; refusées "Unavailable" tant que leur lot n'est pas branché) :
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
	-- Refonte (Utilities/RefonteRequests ; refusées "Unavailable" tant que B2 ne les a pas branchées) :
	| "PadBuy"
	| "StepBuy"
	| "StepBuyAll" -- DEC-144 point 4 : « Tout acheter » sur une ligne (une intention, UpgradeService.BuyAll)
	| "StationBuyAll" -- DEC-172 §4 (lot 4) : « Tout acheter » de la station (UpgradeService.BuyAllStation)
	| "PostHire"
	| "PostTrain"
	| "CounterServe"
	| "SkillUnlock"
	| "SkillRespec"
	| "MasteryBuy"
	| "BoostActivate"
	| "DailyGiftOpen"
	| "LegacyWear" -- DEC-147 : choix du skin porté (skis, traînée, chien de Steve) ; DailyGiftService
	| "SignatureUse" -- arbre v2 (DEC-074) : cloche du car d'Émile, levier de l'Heure de pointe
	-- Construction encadrée (B6) :
	| "BuildAtSpot"
	| "BuildMove"
	-- Grand chalet du sommet (SummitService, DEC-059) :
	| "SummitBuy"
	| "SummitTravel"
	| "SummitMove"
	| "SummitParty"
	-- Village de montagne (VillageService) :
	| "VillageMove"
	-- Chalets 2 et 3 de l'après-chalet (AfterChaletService, DEC-092) :
	| "ChaletStyle"
	-- Lot G1 (DEC-089, Utilities/LiveRequests ; refusées "Unavailable" tant que les lots G3 à G7 ne les ont pas branchées) :
	| "ChestBuy" -- DEC-123 : branchée par ChestService (cost, chest, item ; refus Types/Chest.ChestRefusal)
	| "ChestOpenKind"
	| "ChestOddsRequest" -- QA m-8 : seulement un REFUS ("Unavailable", coffres éteints) ; la réponse normale est ChestOdds
	| "ShopBuy"
	| "AlbumCollect"
	| "QuestCollect"
	| "ChapterCollect" -- 2026-12-17 : chapter, cents, chest, chests (ObjectiveService)
	| "RaceCancel"
	-- Motoneige du joueur (SnowmobileService ; refusées "Unavailable" tant que Config/Features.Snowmobile est éteint) :
	| "SnowmobileStart"
	| "SnowmobileBoard"
	| "SnowmobileExit"
	| "SnowmobileSeat"
	| "SnowmobileAbility" -- 2026-12-11 : kind = capacité, waitSeconds si "Cooldown"
	| "SnowmobileSkinEquip" -- 2026-12-11 : item = habillage choisi (absent : automatique) ; refus "Invalid" | "Locked"
	-- Sac (collection v6, BagService ; refusées "Unavailable" tant que Config/Features.Bag est éteint) :
	| "BagUse"
	| "BagAssign"
	-- DEC-136 point 2 : potion ou aurore lancée HORS du sac (ItemsV7Service ; "Unavailable" tant que ItemsV7 est éteint).
	| "ConsumableUse"
	-- Modèles de station (StationModelService ; "Unavailable" tant que Features.StationModels est éteint) :
	| "BuildKind"
	| "ModelAdopt"
	| "DecorSet"
	| "DecorClear"
	| "DecorAuto"
	-- Boutique Robux du lancement (RobuxShopService ; "Unavailable" tant que Features.RobuxShop est éteint) :
	| "RobuxShopBuy"

-- Charge unique du Remote "ActionResult" (ToClient, RemoteEvent). Une réponse par intention admise.
export type ActionResult = {
	action: ActionKind,
	ok: boolean,
	error: Station.ActionError?, -- présent si ok == false
	cost: number?, -- CENTIMES débités (actions payantes) ou prix refusé (error = "Funds"), entier
	refund: number?, -- CENTIMES remboursés (démolition), entier >= 0
	id: number?, -- identifiant de l'objet posé ou retiré
	kind: string?, -- BuildingKind concerné (BuildPlace / BuildRemove) ; "Slope" ou "Lift" (jalon 4)
	lengthMeters: number?, -- longueur calculée par le serveur (SlopePlace / LiftPlace acceptés), m
	difficulty: string?, -- couleur de la piste posée ("Green" | "Blue" | "Red" | "Black"), SlopePlace
	level: number?, -- niveau atteint (BuildUpgrade accepté)
	gifted: boolean?, -- décoration offerte posée gratuitement (BuildPlace, jalon 5)
	-- Phase 3, tranche B :
	colors: { number }?, -- BuildPaint accepté : les 3 indices de palette enregistrés
	fineRot: number?, -- BuildPlace accepté : degrés ajoutés au cran enregistrés
	progress: number?, -- GroomerExit : avancement du passage 0..1 au moment de la sortie
	completed: boolean?, -- GroomerExit : piste entièrement damée pendant ce passage
	slopes: number?, -- GroomerExit (DEC-085) : pistes entièrement damées pendant la session (enchaînement : 1..n)
	objectId: number?, -- HeritageRepair accepté : identifiant de l'objet de station qui remplace le vestige (le café)
	cleared: { string }?, -- BuildPlace accepté : vestiges dégagés à la même pression (GDD v1.4 §11.1, 0 €)
	reason: string?, -- GroomerExit envoyé par le serveur : "Exit" (demande du joueur), "Completed", "GarageRemoved",
	-- "SlopeChanged", "Character" (personnage perdu ou mort), "Maintenance" ; SnowmobileExit : Types/Ride.EndReason ;
	-- BagUse refusé (QA m2) : raison exacte ("CupsFull", "AtMax", "NoCharge", "Recharging", "Active", "SkyResting",
	-- "Cooldown", "Empty"…)
	waitSeconds: number?, -- BagUse refusé (QA m2) : secondes avant de réessayer (« Le ciel se repose : encore X min »)
	-- SkillRespec refusé "Cooldown" (DEC-136 point 3) : secondes avant la prochaine réattribution (20 h au plus) ;
	-- SkillRespec refusé "Current" : aucune compétence à rendre (la réattribution n'est pas consommée).
	-- Refonte (B2) : valeurs CALCULÉES PAR LE SERVEUR, affichage seulement.
	xp: number?, -- XP gagnée par cette action (0 si record déjà atteint)
	padId: string?, -- PadBuy : bouton acheté
	line: string?, -- StepBuy : ligne ; PostTrain : qualité
	steps: number?, -- StepBuy / PostTrain : pastilles de la ligne après l'achat
	-- StepBuyAll (DEC-144 point 4) : pastilles achetées par cette intention (0 si refus) ; `cost` = total débité ;
	-- `reason` = raison de l'arrêt ("Funds", "Cap", "Locked", "Max" = borne de 100, …) ; `xp` = XP cumulée.
	-- StationBuyAll (DEC-172 §4, lot 4) : UNE réponse par pression. `bought` = pastilles achetées sur toute la station ;
	-- ok = bought > 0 ; `cost` = total débité (ok) ou prix de la pastille la moins chère refusée (error = "Funds") ;
	-- `xp` = XP cumulée ; `reason` = arrêt : "Funds" (solde), "Max" (200, UpgradeRules.StationBuyMax), "Done" (tout ce
	-- qui était ouvert est acheté). Refus (bought = 0) : error = "NotLoaded" | "NotOwner" | "Phase" (Réveil, avant le
	-- carnet) | "Busy" (cinématique) | "Maintenance" | "Funds" | "Cap" (rien à acheter) | "Cooldown" (1 pression / 3 s).
	bought: number?,
	post: Refonte.StaffPost?, -- PostHire, PostTrain, CounterServe
	paid: number?, -- CounterServe : CENTIMES payés par le client servi (Fête comprise)
	skill: string?, -- SkillUnlock : compétence acquise
	points: number?, -- SkillUnlock / SkillRespec / MasteryBuy : ❄ disponibles après l'action
	boost: (Refonte.BoostKind | "Rush")?, -- BoostActivate ("Rush" : Coup de feu au guichet, DEC-068 ; refus "Busy" | "NotReady")
	endsAt: number?, -- BoostActivate : nouvelle fin du boost ; SignatureUse "Lever" : fin de l'Heure de pointe ; "Bell" :
	-- arrivée du car d'Émile (secondes UNIX serveur)
	use: Refonte.SignatureUseKind?, -- SignatureUse : geste demandé ("Bell" | "Lever"), refus "NotLoaded" | "NotOwner" |
	-- "Invalid" | "Locked" | "Unavailable" | "Busy" (car en route / Heure de pointe en cours) | "NotReady" (recharge) |
	-- "Full" (cloche seulement, QA m9 : file des groupes pleine ; texte Strings…Signatures.Refusals.Full, ui-ux)
	gift: Refonte.DailyGiftResult?, -- DailyGiftOpen : contenu de la carte qui s'ouvre
	refusal: Refonte.SkillRefusal?, -- SkillUnlock refusé : raison précise (error = "Locked" | "Points")
	spot: string?, -- BuildAtSpot / BuildMove : emplacement visé (accepté ou refusé)
	block: string?, -- SummitBuy : identifiant du bloc (Config/EconomySummit)
	site: number?, -- SummitBuy / SummitMove : site du chalet (1 = A, 2 = B) ; VillageMove : site visé
	building: number?, -- VillageMove : rang du grand bâtiment (Config/EconomyVillage.TwoSiteBuildings)
	-- Coffre de la cabane (lot V1-3 bis, TreehouseService) : DecorStore / DecorRestore.
	slot: number?, -- place du coffre (rangement : la nouvelle place ; repose : la place demandée)
	stored: number?, -- décorations dans le coffre après l'action (sur Limits.Alpha.MaxStoredDecor)
	-- Lot G1 (DEC-089) : valeurs CALCULÉES PAR LE SERVEUR, affichage seulement. ChestBuy : cost, chest, item (détail du
	-- tirage par Notice "ChestBought") ; ChestOpenKind : chest, item ; ShopBuy : cost, slot, item ; AlbumCollect :
	-- page, chests, shards (jamais d'argent) ; QuestCollect : quest, cents (quêtes de la semaine seulement), chests, xp.
	chest: string?, -- Types/Chest.ChestKind
	item: string?, -- identifiant du catalogue de collection obtenu
	page: number?, -- indice de page d'album
	quest: string?, -- identifiant de quête (Config/Quests)
	chapter: number?, -- ChapterCollect : numéro du chapitre réclamé (Config/ObjectivesBook.Chapters)
	cents: number?, -- CENTIMES versés (prime d'une quête de la semaine)
	chests: number?, -- coffres ajoutés au stock (genre : `chest`)
	shards: number?, -- éclats donnés (page d'album, quête du jour)
	boosts: number?, -- QuestCollect (lot G5) : boosts `boost` donnés à la place de l'objet quand les coffres sont éteints
	-- Chalets 2 et 3 (DEC-092) : ChaletStyle (cost = prix débité, 0 pour un style déjà possédé).
	chalet: string?, -- "Refuge" | "Lake"
	side: string?, -- "Ext" | "Int"
	style: number?, -- 1..3
}

-- Grand chalet du sommet (SummitService) : Models posés dans Station/Summit. Bloc : Model « Block_<id> » (pivot =
-- origine du chalet) ; plaque : Model Station/Pad_Summit_<bloc>_<A|B> (mêmes attributs que PadAttributes, achat par
-- PadBuy ou SummitBuy). Lecture seule côté client (effet d'apparition : Controllers/SummitController).
local SummitAttributes = table.freeze({
	Block = "SummitBlock", -- string : identifiant du bloc (Config/EconomySummit)
	Appear = "SummitAppear", -- string : "Rise" | "Drop" | "Fade" (Config/Summit)
	AppearAt = "SummitAppearAt", -- number : workspace:GetServerTimeNow() de l'achat (0 = reconstruction : pas d'effet)
	Placeholder = "SummitPlaceholder", -- boolean : bloc de secours (modèle de l'Art absent)
	VipGuest = "SummitVipGuest", -- boolean : Model Station/Summit/VipGuest (hôte de la suite VIP, lot 2)
	OwnerUserId = "OwnerUserId", -- number
})

-- Village de montagne (VillageService) : bâtiments du joueur dans Station/Village (Model « Plate_<id> » par étape) ;
-- plaques Station/Pad_Village_<n>_<A|B> (mêmes attributs que PadAttributes, achat par PadBuy) ; décor fixe de la vallée
-- dans Valley_<i>/Village (portails, voie, maisons endormies). Lecture seule côté client.
local VillageAttributes = table.freeze({
	Plate = "VillagePlate", -- string : identifiant de la plaque (Config/EconomyVillage)
	Building = "VillageBuilding", -- string : bâtiment (Config/ValleyTemplate.Village.Buildings)
	Appear = "VillageAppear", -- string : "Rise" | "Drop" (Config/Village)
	AppearAt = "VillageAppearAt", -- number : workspace:GetServerTimeNow() de l'achat (0 = reconstruction : pas d'effet)
	Placeholder = "VillagePlaceholder", -- boolean : bloc de secours (modèle de l'Art absent)
	Awake = "VillageAwake", -- boolean : maison endormie réveillée (Valley_<i>/Village/Houses/House_<k>)
	HousesAwake = "VillageHousesAwake", -- number : maisons réveillées (dossier Valley_<i>/Village)
	RailLocalY = "VillageRailLocalY", -- number : hauteur du rail (studs, repère Origin) mesurée par le serveur
	-- DEC-087 : niveau d'un commerce (Types/VillageLevels). Posé sur la plaque Station/Pad_Village_N<n> ET sur les pièces
	-- posées Station/Village/Level_<id> (identifiant de Config/EconomyVillage.Levels). Les pièces de niveau n'ont PAS
	-- l'attribut VillagePlate : ni lumière ni effet vivant du village (budget de lumières inchangé, néon seulement).
	Level = "VillageLevel",
})
-- Arbre v2 (DEC-074, lot 1 ; SkillVisualService) : objet visible de chaque compétence acquise, Model posé dans
-- Station/Skills (nom du Model = "<compétence>_<n° d'objet>_<n° de place>", Config/SkillVisuals ; tag
-- Config/SkillVisuals.Tag). Lecture seule côté client (repère clignotant des petits achats, vue de 2 s des paliers :
-- interface de l'ui-ux ; mouvements et lumières : Controllers/SkillVisualController).
local SkillObjectAttributes = table.freeze({
	Skill = "SkillId", -- string : compétence (ex. "ACC_03")
	Model = "SkillModel", -- string : identifiant stable de l'objet (ex. "MET_Skill_ACC03_MinibusClub", jamais renommé)
	Placeholder = "SkillPlaceholder", -- boolean : blocs provisoires couleur bois (modèle de l'Art absent, DEC-077)
	-- boolean (seulement les objets qui s'allument) : Neon allumé (lampadaires la nuit, gyrophares pendant l'Heure de
	-- pointe) ; AUCUNE PointLight (relecture QA M2).
	Lit = "SkillLit",
	AppearAt = "SkillAppearAt", -- number : workspace:GetServerTimeNow() de l'achat (0 = reconstruction : pas d'effet)
	-- 2026-12-09 (Controllers/SkillVisualController, mouvements côté client, aucun coût serveur) :
	Motion = "SkillMotion", -- string : Config/SkillVisuals.Motion ("Lever", "Beacon", "Bell", "Cannon", "Vehicle")
	Vehicle = "SkillVehicle", -- string : véhicule du groupe (Types/Refonte.GroupVehicle) pour Motion "Vehicle"
	ArriveAt = "SkillArriveAt", -- number : heure serveur où le véhicule est garé (arrivée animée avant ; 0 = garé)
	Slot = "SkillSlot", -- Vector3 : place du véhicule (mètres, repère local de la vallée ; y = 0)
	Yaw = "SkillYaw", -- number : cap de la place (radians, repère local de la vallée)
	PulseAt = "SkillPulseAt", -- number : heure serveur du dernier coup de cloche (Motion "Bell")
})

-- Contenu V1 (lot V1-2, V1Service) : les étapes posées dans Station/V1 (Model « Plate_<V1PlateId> », et
-- « Plate_SchoolGround » pour le terrain des débutants et son tapis) portent les MÊMES attributs VillagePlate,
-- VillageBuilding, VillageAppear, VillageAppearAt et VillagePlaceholder que le village : la « sortie de neige »
-- (VillageController) et les effets vivants (VillageLifeController : enseigne, lumières, fumée) leur sont appliqués.

return table.freeze({
	PlayerAttributes = PlayerAttributes,
	ValleyAttributes = ValleyAttributes,
	ZoneAttributes = ZoneAttributes,
	BuildingAttributes = BuildingAttributes,
	SlopeAttributes = SlopeAttributes,
	LiftAttributes = LiftAttributes,
	GroomerAttributes = GroomerAttributes,
	SnowmobileAttributes = SnowmobileAttributes,
	HeritageAttributes = HeritageAttributes,
	WorldAttributes = WorldAttributes,
	PadAttributes = PadAttributes,
	PadPreviewAttributes = PadPreviewAttributes,
	SpotPadAttributes = SpotPadAttributes,
	CounterAttributes = CounterAttributes,
	SummitAttributes = SummitAttributes,
	VillageAttributes = VillageAttributes,
	SkillObjectAttributes = SkillObjectAttributes,
	StartupLoadAttributes = StartupLoadAttributes,
	GroomerTag = GROOMER_TAG,
	ChairLiftTag = CHAIR_LIFT_TAG,
})
