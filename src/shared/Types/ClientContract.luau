--!strict
-- ClientContract : noms des attributs répliqués et types des messages serveur -> client. Propriétaire : lead-luau-developer.
-- Le client LIT ces attributs et ÉCOUTE ces messages ; il n'écrit jamais rien qui fasse autorité.
-- Référence : docs/TechnicalArchitecture.md §3 et §4.

local Station = require(script.Parent.Station)

-- Attributs posés par le serveur sur l'objet Player (répliqués à tous les clients).
local PlayerAttributes = table.freeze({
	DataState = "DataState", -- string : "Loading" | "Loaded" (PlayerDataService)
	Cents = "Cents", -- number : solde en CENTIMES entiers (EconomyService, au chargement et à chaque mouvement)
	CurrentObjective = "CurrentObjective", -- string : ObjectiveId affiché, "" si tous réussis (ObjectiveService)
	ObjectivesCompleted = "ObjectivesCompleted", -- number : objectifs de la Config réussis (ObjectiveService)
	-- string : identifiants des objectifs de la Config réussis, ordre de la Config, « a,b » ; "" si aucun
	-- (ObjectiveService ; lecture : EconomyRules.ParseCompletedList). Journal de l'histoire exact dans l'ordre libre.
	ObjectivesDone = "ObjectivesDone",
	ValleyIndex = "ValleyIndex", -- number : 1..6, vallée du joueur, 0 si aucune (ValleyService)
	StationOpen = "StationOpen", -- boolean : station ouverte (StationService ; ouverture forcée Studio comprise)
	-- Jalon 5 (VisitorService, au plus 1 fois par seconde, seulement si la valeur change) :
	Reputation = "Reputation", -- number : réputation 0..100, arrondie au dixième
	Stars = "Stars", -- number : paliers de réputation atteints 0..3 (ne redescend jamais)
	IncomePerMinute = "IncomePerMinute", -- number : CENTIMES encaissés auprès des clients sur les 60 dernières s simulées
	VisitorCount = "VisitorCount", -- number : visiteurs simulés dans la vallée du joueur
	-- Jalon 5 (ConstructionService) :
	GiftsPending = "GiftsPending", -- number : décorations offertes en attente (la prochaine décoration est gratuite)
	-- Phase 2 (SettingsService) : réglages du joueur, forme compacte SettingsRules.ToAttribute (entiers séparés par
	-- des virgules, ~100 caractères). Posé au chargement AVANT DataState = "Loaded", puis après chaque SettingsSave
	-- accepté. Lu par SettingsController (SettingsRules.FromAttribute). Répliqué à tous les clients comme tout
	-- attribut de Player : contenu sans enjeu (préférences d'affichage), jamais lu par le jeu des autres.
	Settings = "Settings",
	-- Phase 3 (CinematicService) : cinématiques déjà vues (D12), identifiants triés séparés par des virgules
	-- (CinematicRules.EncodeSeen ; "" si aucune). Posé au chargement AVANT DataState = "Loaded", puis à chaque ajout.
	-- Lu par CinematicController (arrivée longue au premier lancement, courte ensuite). Sans enjeu (aucune valeur de jeu).
	CinematicsSeen = "CinematicsSeen",
	-- Phase 3, tranche A (GDD v1.3 §10.3). Calculés par le SERVEUR seulement (le client ne les envoie jamais) ;
	-- posés au chargement puis seulement si la valeur change.
	StationBeauty = "StationBeauty", -- number : beauté de la station 0..100 (BeautyService)
	BeautyBase = "BeautyBase", -- number : beauté du lieu « Pied des pistes » 0..100 (BeautyService)
	BeautyRental = "BeautyRental", -- number : beauté du lieu « Location » 0..100 (BeautyService)
	BeautyCafe = "BeautyCafe", -- number : beauté du lieu « Café » 0..100 (BeautyService)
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
	-- Vestiges d'Émile et histoire (schéma v7, GDD v1.4 §11). Posés au chargement AVANT DataState = "Loaded", puis à
	-- chaque changement. Lecture par l'interface seulement (aucune autorité).
	Heritage = "Heritage", -- string : « Id=Ruin|Repaired|Cleared » dans l'ordre de Config/Heritage (HeritageRules.ToAttribute)
	StoryChapter = "StoryChapter", -- number : chapitre en cours (1 au prototype)
	StoryMissions = "StoryMissions", -- string : « Mission=Locked|Open|Done » dans l'ordre de Config/Story (StoryService)
	StoryFinds = "StoryFinds", -- string : « Mission=m<centimes> » ou « Mission=s<rang du souvenir> » (StoryRules.FindsAttribute)
	StorySouvenirs = "StorySouvenirs", -- number : souvenirs d'Émile reçus (rangs 1..n de Config/Story.Souvenirs)
	-- Alpha (Types/Alpha) : NOMS réservés au lot 1 (contrat pour l'ui-ux), posés par le service de chaque lot à partir
	-- de son branchement ; absents tant que la fonctionnalité n'existe pas (l'interface doit tolérer nil).
	Flakes = "Flakes", -- number : note du Guide des Neiges 0..5 (lot 5, GuideService)
	BestFlakes = "BestFlakes", -- number : meilleur niveau du Guide atteint (lot 5)
	GuideVisitUntil = "GuideVisitUntil", -- number : os.time() de fin de la visite en cours, 0 sinon (lot 5)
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
})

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
	objectId: number?, -- HeritageRepair accepté : identifiant de l'objet de station qui remplace le vestige (le café)
	cleared: { string }?, -- BuildPlace accepté : vestiges dégagés à la même pression (GDD v1.4 §11.1, 0 €)
	reason: string?, -- GroomerExit envoyé par le serveur : "Exit" (demande du joueur), "Completed", "GarageRemoved",
	-- "SlopeChanged", "Character" (personnage perdu ou mort), "Maintenance"
}

return table.freeze({
	PlayerAttributes = PlayerAttributes,
	ValleyAttributes = ValleyAttributes,
	ZoneAttributes = ZoneAttributes,
	BuildingAttributes = BuildingAttributes,
	SlopeAttributes = SlopeAttributes,
	LiftAttributes = LiftAttributes,
	GroomerAttributes = GroomerAttributes,
	HeritageAttributes = HeritageAttributes,
	WorldAttributes = WorldAttributes,
})
