--!strict
-- Visitor : contrats de la simulation des visiteurs (étapes du cycle, bulles, état simulé d'une vallée, environnement de la station, bilan d'un pas, instantané répliqué). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Règles : Utilities/VisitorRules ; codage réseau : Utilities/VisitorCodec.
-- Référence : GDD v1.1 §5 (cycle visiteur, arrivées, satisfaction, réputation, bulles) ; docs/TechnicalArchitecture.md
-- §3 (VisitorService) et §8 quinquies. AUCUN objet par visiteur côté serveur : un visiteur simulé est une petite
-- table ; le client anime au plus Economy.Visitors.MaxVisible figurants à partir de l'instantané.

local V1Types = require(script.Parent.V1)

-- Étapes du cycle (codes sur 1 octet dans l'instantané). Ordre du GDD : arrivée à pied -> location si besoin ->
-- forfait à la gare aval -> file -> montée -> descente (x Descents) -> café (si présent et file < QueueSkip) ->
-- départ à pied. LeaveLost : reparti faute de location (bulle « Pas de skis à louer ! »). Terrace (phase 3,
-- DEC-027 point 2) : 2e tasse servie, le client reste Cafe.SecondCupLingerSeconds en terrasse avant de repartir.
-- Alpha, lot 2 (spec §3 A1) : ligne du télésiège (file, montée, descente de SA piste). Le skieur choisit, à chaque
-- passage en gare, la ligne à la plus courte attente estimée (VisitorRules.ChooseLine).
local Stages = table.freeze({
	WalkIn = 1,
	RentalQueue = 2,
	Renting = 3,
	LiftQueue = 4,
	Lift = 5,
	Descent = 6,
	CafeQueue = 7,
	Cafe = 8,
	WalkOut = 9,
	LeaveLost = 10,
	Terrace = 11,
	ChairQueue = 12,
	Chair = 13,
	ChairDescent = 14,
	-- Refonte B2 (DEC-042, mode « guichet » : StationEnv.counter présent) : file du guichet des forfaits. Le client y
	-- attend d'être ENCAISSÉ (par le joueur ou un employé) : il paie alors forfait + location en une fois, puis va
	-- au téléski. Reparti sans payer (patience épuisée après la 1re embauche) : étape LeaveLost, bulle CounterLeft.
	TicketQueue = 15,
})

-- Bulles lisibles en jeu (GDD §5). Textes : client/UI/Strings.Bubbles.
local Bubbles = table.freeze({
	None = 0,
	NoRental = 1, -- « Pas de skis à louer ! »
	Cold = 2, -- « J'ai froid, un chocolat ? »
	TooLong = 3, -- « Trop d'attente… »
	GreatSlope = 4, -- « Super piste ! »
	CounterLeft = 5, -- refonte B2 : « Trop d'attente ! » (reparti du guichet sans payer)
})

export type Stage = number -- une valeur de Stages
export type Bubble = number -- une valeur de Bubbles

-- Visiteur simulé (serveur, en mémoire seulement : jamais sauvegardé, la vallée se repeuple à l'arrivée).
export type VisitorRecord = {
	id: number, -- 1..65535, cyclique (identifiant d'affichage)
	stage: Stage,
	timer: number, -- secondes restantes de l'étape minutée en cours
	duration: number, -- durée totale de l'étape minutée en cours (progression affichée)
	needsRental: boolean, -- arrivé sans matériel
	lapsLeft: number, -- descentes restantes
	wait: number, -- secondes cumulées dans la file du téléski (malus au-delà de WaitFreeSeconds)
	satExtra: number, -- bonus / malus acquis en route (café, location niv. 2, pas de café)
	noCafe: boolean, -- reparti sans chocolat (bulle « J'ai froid »)
	-- Alpha, lot 2 (absents au prototype) : mètres skiés et descentes terminées (bonus de piste = longueur MOYENNE
	-- des pistes réellement descendues, deux lignes possibles).
	skiedMeters: number?,
	runs: number?,
	-- Refonte B2 (mode guichet) : secondes d'attente dans la file du guichet ; reparti du guichet sans payer ;
	-- client « agrégé » (au-delà du plafond simulé, il paie quand même, sans effet sur la réputation). U0-A : il est
	-- d'abord un MARCHEUR visible dans `visitors` (marche, file du guichet) quand il reste de la place
	-- (VisitorRules.CounterWalkersMax), puis quitte `visitors` à l'encaissement ; sinon jamais dans `visitors`.
	counterWait: number?,
	leftCounter: boolean?,
	ghost: boolean?,
	-- Arbre v2, SER_SB (service en terrasse) : a déjà commandé au serveur dans une file de remontée (une fois par visite).
	waiterServed: boolean?,
	-- Gains par minute (2026-12-12, DEC-162) : forfait (+ location) compté dans `recentCents` quand il arrive au guichet
	-- (argent en attente d'encaissement), pas, et case de l'anneau de ce comptage. Absents = rien de compté.
	incomeCents: number?,
	incomeTick: number?,
	incomeSlot: number?,
	-- DEC-163 (part automatique au guichet, StationEnv.counter.autoShare) : centimes DÉJÀ versés (crédit « Customer » du
	-- pas) à son arrivée au guichet ; l'encaissement verse max(0, recette − autoPaid). Absent = rien de versé.
	autoPaid: number?,
}

-- Arbre v2 (DEC-074) : groupe d'arrivées livré pendant un pas (navette, car du week-end, car d'Émile).
export type GroupArrival = { count: number, vehicle: string }

-- État simulé d'UNE vallée (station d'un joueur). Déterministe : mêmes entrées -> mêmes sorties.
export type SimState = {
	tick: number, -- pas simulés depuis la création de l'état
	visitors: { VisitorRecord }, -- ordre d'arrivée (ordre de traitement)
	nextVisitorId: number, -- identifiant du prochain arrivé (cyclique)
	arrivalAcc: number, -- fraction d'arrivée accumulée
	arrivals: number, -- arrivées depuis la création de l'état (motif « 1 sur 2 sans matériel »)
	liftQueue: { VisitorRecord },
	rentalQueue: { VisitorRecord },
	cafeQueue: { VisitorRecord },
	liftClock: number, -- secondes avant la prochaine perche
	rentalBusy: number, -- secondes avant que le guichet de location soit libre
	cafeBusy: number,
	reputation: number, -- 0..100 (copie de travail ; sauvegardée par VisitorService)
	stars: number, -- paliers atteints (ne redescend jamais)
	-- Gains de la station des 60 derniers pas (anneau) : compté quand le client PAIE, et au guichet dès qu'il y arrive
	-- (argent en attente d'encaissement, DEC-162) ; jamais deux fois pour le même client.
	recentCents: { number },
	recentIndex: number,
	incomeShift: number?, -- correction du pas en cours (guichet : + à l'arrivée, − à l'encaissement déjà compté)
	secondCupAcc: number, -- compteur entier de la 2e tasse (BeautyRules.SecondCupNext), déterministe
	recentWaits: { number }, -- attentes au téléski des derniers clients servis (au plus Notes.WaitWindow)
	-- Alpha, lot 2 : file et horloge du télésiège (un siège de Chair.Capacity places toutes les IntervalSeconds).
	chairQueue: { VisitorRecord },
	chairClock: number,
	-- Refonte B2 (mode guichet, StationEnv.counter) : file du guichet (clients simulés ET agrégés, ordre d'arrivée),
	-- crédit de service des employés (fraction de client), crédit de perches du téléski (cadence non entière),
	-- clients agrégés présents (anneau des départs par seconde, GhostStaySeconds).
	ticketQueue: { VisitorRecord },
	staffAcc: number,
	liftCredit: number,
	ghostRing: { number },
	ghostPresent: number,
	-- B6 (CONSTRUCTION_ENCADREE §5.5) : accumulateur d'achats par genre de petit endroit (fraction de client ; un
	-- achat dès qu'il atteint 1). Déterministe : exactement ⌊N × part⌋ achats sur N clients encaissés.
	smallCredit: { [string]: number },
	-- Contenu V1, lot V1-2 (école de ski, StationEnv.school) : part d'élèves accumulée (fraction de client encaissé),
	-- crédit de places du tapis (au plus 1, + studentsPerMinute / 60 par pas), élèves des 60 derniers pas (anneau
	-- indexé par `tick`) et leur somme (jamais plus de studentsPerMinute sur une fenêtre de 60 pas). Absents = 0.
	studentAcc: number?,
	studentCredit: number?,
	studentRing: { number }?,
	studentRecent: number?,
	-- Lot V1-3 (bar d'altitude) : part de client accumulée (un achat dès qu'elle atteint 1). Absent = 0.
	barCredit: number?,
	-- Arbre v2 (DEC-074, lot 1 ; tous absents = 0, rien ne change sans compétence) :
	groupPending: number?, -- skieurs d'un groupe pas encore arrivés (arrivées en pause : ils attendent)
	groupVehicle: string?, -- véhicule du dernier groupe annoncé
	arrivalDebt: number?, -- car d'Émile : skieurs à reprendre sur les arrivées suivantes (regroupement, 0 en moyenne)
	shuttleAcc: number?, -- navette : fraction de skieurs accumulée
	shuttleClock: number?, -- navette : secondes de station ouverte depuis le dernier passage
	shuttleCount: number?, -- navette : passages (alternance minibus / bus jaune)
	weekendClock: number?, -- car du week-end : secondes de station ouverte depuis le dernier car
	chairSeatAcc: number?, -- télésiège : fraction de place en plus (capacité de l'arbre et du levier)
	queueSaleRing: { number }?, -- service en terrasse : ventes dans les files des 60 derniers pas (anneau indexé par tick)
	queueSaleRecent: number?, -- somme de l'anneau (au plus QueueSalesPerMinute sur 60 pas)
	queueSaleAcc: number?, -- part de commande accumulée (déterministe)
	-- DEC-087 (paliers de beauté) : commerce du village servi par le prochain achat « en plus » du lieu Village (tour de
	-- rôle, index 0-basé dans env.village.shops). Les accumulateurs sont dans smallCredit (clés « _Beauty… »). Absent = 0.
	beautyTurn: number?,
}

-- B6 (§5.5) : un petit endroit CONSTRUIT (un seul par genre), calculé par le serveur (VisitorService) à partir des
-- bâtiments vivants, de la ligne commune (UpgradeService) et de l'arbre (ProgressService).
export type SmallSpotEnv = {
	kind: string, -- genre (Config/EconomyProgression.SmallSpots)
	sharePoints: number, -- part en points (0..100), DÉJÀ plafonnée à SmallSpotShareMax
	priceCents: number, -- prix d'un achat (× arbre SmallPrice), AVANT la Fête
}

-- Refonte B2 : réglages du guichet et du débit, CALCULÉS PAR LE SERVEUR (VisitorService, à chaque seconde) à partir
-- de la Config, des employés, des pastilles, de l'arbre et des boosts. Présent = mode guichet (paiement à
-- l'encaissement) ; absent = modèle du prototype (paiement automatique en gare), inchangé.
export type CounterEnv = {
	arrivalsPerMinute: number, -- arrivées (base × pastilles « Faire venir du monde » × arbre × attractivité)
	staffPerMinute: number, -- clients/min encaissés par les employés du guichet (0 = personne)
	patienceSeconds: number, -- patience dans la file du guichet ; 0 = infinie (avant la 1re embauche, ACC_SB)
	pauseAt: number?, -- file à partir de laquelle les arrivées attendent au parking (avant la 1re embauche) ; nil = jamais
	spendMultiplier: number, -- max(Fête 2, Coup de feu 1,5) ; sinon 1 (JAMAIS plus : Config/EconomyProgression.Boosts.Party.Multiplier ; DEC-068)
	rentalPrice: number, -- centimes d'une location (pastilles, niveau, arbre)
	liftPerMinute: number?, -- capacité du téléski (skieurs/min) ; nil = cadence du prototype (LiftInterval)
	ghostStaySeconds: number?, -- présence d'un client agrégé après son encaissement (défaut 270 s)
	smallSpots: { SmallSpotEnv }?, -- B6 (§5.5) : petits endroits construits (nil ou vide : aucun achat)
	-- Arbre v2 (DEC-074, lot 1 ; nil = rien ne change). Calculés par le SERVEUR (VisitorService) :
	shuttlePerMinute: number?, -- arrivées livrées par la NAVETTE (portée "Shuttle"), par groupes (Tree.SignatureRules.Shuttle)
	shuttleVehicles: { string }?, -- véhicules de la navette en alternance ("ClubShuttle", "TrainShuttle")
	weekendBus: boolean?, -- ACC_SA : car de WeekendBus.Skiers skieurs toutes les WeekendBus.IntervalSeconds (en plus)
	arrivalFactor: number?, -- PIS_SB : × 1,20 la nuit (flux et navette ; pas les cars)
	barExtra: SmallSpotEnv?, -- SER : part de la buvette de l'arbre (points) : achats au café à l'encaissement (café requis)
	packExtra: SmallSpotEnv?, -- SER_08 : part du pack casque et bâtons (points, parmi les clients qui louent)
	-- DEC-163 (nouveau début, NOUVEAU_DEBUT_ECONOMIE §13.1 ; nil = comportement d'avant). Calculés par le SERVEUR :
	-- part de la recette (forfait + location, × spendMultiplier) versée à l'ARRIVÉE au guichet, dans [0, 1] ;
	autoShare: number?,
	-- avant la 1re embauche du guichet, à la place de `pauseAt` (qui reste nil) : longueur maximale de la file ; au-delà,
	-- le plus ancien client part skier avec sa seule part automatique (départ normal). Sans effet sans `autoShare`.
	queueCap: number?,
}

-- Village de montagne (DEC-062, docs/design/VILLAGE.md §5, §8 ; VillageService, Utilities/VillageRules.Env) : calculé
-- par le SERVEUR à partir de `vg` et de l'arbre. nil ou absent : aucun effet (rien ne change sans lui).
export type VillageEnv = {
	arrivalsPct: number, -- % de clients en plus : taux d'arrivée × (1 + arrivalsPct / 100)
	shops: { SmallSpotEnv }, -- commerces du village (genre « Village<bâtiment> »), même règle que les petits endroits
	counterPatienceSeconds: number, -- poste de secours : +10 s au guichet, sans faire dépasser 80 s (CrewRules)
	satisfaction: number, -- §5.3 : +1 par patinoire (2 étapes), kiosque, bar de glace (+4 au plus), à chaque départ
}

-- Alpha, lot 2 : ligne du télésiège dans l'environnement (nil = pas de télésiège en service).
export type ChairEnv = {
	lengthMeters: number, -- longueur du télésiège
	slopeLengthMeters: number, -- piste descendue par ses skieurs
	snow: { number }, -- COPIE de travail de la neige de cette piste (peut être la même table que StationEnv.snow si
	-- les deux remontées partagent la piste)
}

-- Environnement de la station lu par la simulation (recalculé par VisitorService à chaque changement).
export type StationEnv = {
	open: boolean, -- StationService.IsOpen (ouverture naturelle sur objets reconstruits, ou forcée en Studio)
	liftLevel: number, -- 0 = aucun téléski
	liftLengthMeters: number,
	slopeLengthMeters: number, -- 0 = aucune piste
	rentalLevel: number, -- 0 = aucune location
	cafeLevel: number, -- 0 = aucun café
	-- Nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §6) : tant qu'il n'y a pas de location, les skieurs arrivent avec leurs
	-- skis (forfait seul). Posé par VisitorService seulement si Utilities/NewStartLayout.IsOn() ; nil : comme aujourd'hui.
	equippedBeforeRental: boolean?,
	-- Phase 3 (GDD v1.3 §10.3) : beauté recalculée par BeautyService (serveur), neige de la piste (SlopeService).
	stationBeauty: number, -- 0..100 (terme Beauté de la satisfaction)
	cafeBeauty: number, -- 0..100, beauté du lieu Café (part de 2e tasse)
	snow: { number }, -- COPIE de travail des tronçons (usée pendant les pas ; VisitorService reporte l'usure)
	-- Alpha, lot 2 (DomainRules ; nil = valeurs du prototype : 40 visiteurs, forfait Prices.LiftPass, aucun bonus) :
	maxSimulated: number?, -- plafond de visiteurs simulés (80 en alpha)
	attract: number?, -- multiplicateur d'arrivées du domaine (1 = aucun bonus)
	passPrice: number?, -- forfait domaine en centimes (5 € : 1 remontée, 8 € : 2)
	chair: ChairEnv?,
	counter: CounterEnv?, -- refonte B2 : mode guichet
	village: VillageEnv?, -- village de montagne (VillageService)
	-- Contenu V1, lot V1-2 : école de ski (V1Service, Utilities/V1Rules.SchoolEnv ; contrat Types/V1.SchoolEnv). nil :
	-- aucune école (rien ne change).
	school: V1Types.SchoolEnv?,
	-- Lot V1-4 : hôtel ouvert (V1Service, V1Rules.HotelEnv) : ses clients skient aussi (taux d'arrivée + arrivalsPct %).
	-- Les nuits payées à l'aube ne passent PAS par la simulation (V1Service). nil : aucun hôtel.
	hotel: V1Types.HotelEnv?,
	-- Lot V1-3 : bar d'altitude ouvert (V1Service, V1Rules.AltBarEnv) : achats au sommet du télésiège. nil : aucun bar.
	altBar: V1Types.AltBarEnv?,
	-- 2026-12-08 (retour PS5 du créateur) : dameuse du joueur en route (GroomerService.IsDriving) : aucune remontée
	-- n'embarque pendant le passage (les skieurs déjà en route finissent ; la file attend).
	liftsPaused: boolean?,
	-- Nouveau début, lot 4 : téléski pas encore accordé (Réveil, piste posée, station fermée) : la station accueille, les
	-- skieurs servis attendent à la gare aval sans monter ni s'impatienter (VisitorRules.CanRun, ChooseLine).
	liftClosed: boolean?,
	-- DEC-064 : satisfaction en plus des niveaux 3 et 4 du téléski (« Satisfaction+1 » chacun, UpgradeRules.LevelBonus),
	-- ajoutée à chaque départ dans le même plafond 0..100 ; nil ou 0 sous le niveau 3.
	liftSatisfaction: number?,
	-- Arbre v2 (DEC-074, lot 1 ; nil = rien ne change). Calculés par le SERVEUR (VisitorService) :
	treeSatisfaction: number?, -- satisfaction de l'arbre (plafond 6), ajoutée à chaque départ (plafond 0..100)
	liftPatience: number?, -- secondes d'attente au téléski / télésiège SANS malus en plus (arbre + Gare chauffée)
	chairCapacityFactor: number?, -- capacité du télésiège × (1 + arbre) × (1 + levier)
	snowWearFactor: number?, -- usure par descente × (1 − SnowWear)
	snowFloor: number?, -- PIS_SA : la neige ne descend jamais sous cette qualité (60)
	cafePriceFactor: number?, -- prix de la buvette × (1 + BarPrice)
	cafeServeAtOnce: number?, -- SER_SB : clients servis à la fois au café (2)
	sharedQueues: boolean?, -- REM_SA : files partagées entre téléski et télésiège
	queueSales: QueueSalesEnv?, -- SER_SB : le serveur vend dans les files des remontées
	-- DEC-087 (Types/Beauty.TierPointsEnv, BeautyService) : clients en plus sur 100 par lieu à palier ("Base", "Rental",
	-- "Cafe", "Village" ; 0..TierCap). nil ou 0 : rien ne change (VisitorRules.BeautyExtras).
	beautyTiers: { [string]: number }?,
}

-- Arbre v2, SER_SB : ventes du serveur d'Émile dans les files des remontées (café requis).
export type QueueSalesEnv = {
	waitSeconds: number, -- attente au-delà de laquelle le skieur commande (20 s), une fois par visite
	sharePoints: number, -- chance (points) : part de base de la buvette + pastilles Cafe/Terrace + arbre BarShare, bornée à 100
	priceCents: number, -- prix du café (× BarPrice), AVANT la Fête
	maxPerMinute: number, -- 12 ventes au plus sur 60 pas
}

-- Bilan cumulé d'un ou plusieurs pas (VisitorService crédite et sauvegarde à partir de ce bilan).
export type StepReport = {
	steps: number,
	earned: number, -- revenu clients total (centimes)
	passes: number, -- forfaits payés
	rentals: number, -- locations payées
	cocoas: number, -- chocolats servis
	cocoaCents: number, -- dont chocolats (prix niv. 1 ou 2)
	arrivals: number, -- skieurs accueillis (statistique et objectif « Accueille 100 skieurs »)
	departures: number,
	lost: number, -- repartis faute de location
	satisfactionSum: number, -- somme des satisfactions au départ
	starsGained: number, -- paliers franchis pendant ces pas
	secondCups: number, -- phase 3 : dont 2es tasses (comprises dans cocoas et cocoaCents)
	descents: number, -- phase 3 : descentes terminées (usure de la neige, une par descente)
	chairDescents: number, -- alpha, lot 2 : dont descentes de la piste du télésiège (usure de SA neige)
	-- Refonte B2 (mode guichet) :
	servedStaff: number, -- clients encaissés par les employés (XP ClientStaff)
	staffCents: number, -- dont l'argent encaissé par les employés (centimes, compris dans earned ; ProgressEvent « Coin »)
	counterLeft: number, -- clients repartis du guichet sans payer
	ghosts: number, -- clients agrégés arrivés (au-delà du plafond simulé)
	-- B6 (§5.5) : achats aux petits endroits par genre (compris dans earned ; « +x € » au-dessus du petit endroit) et
	-- leur recette totale (centimes, comprise dans earned).
	smallSales: { [string]: number },
	smallCents: number,
	-- Village (§5.2) : achats aux commerces du village par genre (compris dans earned) et leur recette (centimes).
	villageSales: { [string]: number },
	villageCents: number,
	-- DEC-087 : achats « en plus » des paliers de beauté, par lieu ("Base", "Rental", "Cafe", "Village") : nombre et
	-- recette (centimes, compris dans earned ET dans les compteurs du lieu : smallSales / cocoas / villageSales).
	-- Absents (nil) dans un bilan construit à la main : rien n'est compté.
	beautySales: { [string]: number }?,
	beautyCents: { [string]: number }?,
	-- Contenu V1, lot V1-2 : élèves de l'école (clients encaissés partis au tapis au lieu des remontées) et recette
	-- des cours (centimes, comprise dans earned, journal « Customer »).
	students: number,
	lessonCents: number,
	-- Lot V1-3 : achats au bar d'altitude (au sommet du télésiège) et leur recette (centimes, comprise dans earned).
	barSales: number,
	barCents: number,
	-- Arbre v2 (DEC-074, lot 1) : groupes arrivés (navette, cars), ventes du serveur dans les files (comprises dans
	-- cocoas, cocoaCents et earned), packs casque et bâtons (compris dans earned).
	groups: { GroupArrival },
	queueSales: number,
	queueSaleCents: number,
	packs: number,
	packCents: number,
	-- DEC-163 : parts automatiques versées à l'arrivée au guichet (centimes, comprises dans earned) et clients partis
	-- skier sans être servis avec leur seule part (file plafonnée avant Léa). Absents (nil) : 0.
	autoCents: number?,
	autoLeft: number?,
}

-- Visiteur dans l'instantané répliqué (6 octets).
export type SnapshotVisitor = {
	id: number,
	stage: Stage,
	progress: number, -- 0..255 : avancement de l'étape minutée, ou rang dans une file (0 = en tête)
	duration: number, -- 0..255 s : durée de l'étape minutée (0 pour une file)
	needsRental: boolean,
	bubble: Bubble,
}

-- Instantané d'une vallée (serveur -> client, UnreliableRemoteEvent VisitorState, au plus 1 par seconde).
export type Snapshot = {
	valley: number, -- 1..6
	open: boolean,
	timeScale: number, -- pas simulés par seconde réelle (1 hors Studio ; 0 = pause en Studio)
	tick: number, -- 0..65535 (cyclique)
	passes: number, -- forfaits / locations / chocolats payés depuis l'instantané précédent (pièces affichées)
	rentals: number,
	cocoas: number,
	cocoaPrice: number, -- centimes d'un chocolat (affichage)
	visitors: { SnapshotVisitor },
}

return table.freeze({
	Stages = Stages,
	Bubbles = Bubbles,
	SnapshotVersion = 1,
})
