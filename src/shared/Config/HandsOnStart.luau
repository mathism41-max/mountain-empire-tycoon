--!strict
-- HandsOnStart (Config) : valeurs de la « nouvelle boucle du début », lots 1 et 2 (clients au guichet : tampon, skis, argent ; file et traitement groupé ; accords du créateur du 2026-12-17). Propriétaire : lead-luau-developer (valeurs d'argent : game-economy-designer).
--
-- PROVISOIRE : toutes ces valeurs (25 €, 35 €, 20 s, distances) seront recalées sur l'économie validée du 15/12
-- (DEC-191 : économie gelée). Rien ici n'est lu tant que Features.HandsOnStart est éteint (et aucune dérogation Studio).
-- Lu par Utilities/HandsOnRules (règles pures), Services/HandsOnService et Controllers/HandsOnController.

-- Point de service : décalage par rapport au CENTRE DU GUICHET (mètres ; `side` > 0 = du côté OPPOSÉ à la location,
-- `back` > 0 = derrière le comptoir, côté employé ; `back` < 0 = devant le comptoir, côté clients).
export type ServicePoint = { sideMeters: number, backMeters: number }

export type HandsOnStartConfig = {
	Provisional: boolean,
	-- Argent, en unités entières du jeu (Config/MoneyDisplay.UnitsPerEuro = 1 : 25 = « 25 € »).
	StampCents: number, -- payé au coup de tampon (forfait)
	SkisCents: number, -- payé quand le joueur donne la paire de skis
	-- Cadence : une arrivée toutes les ArrivalSeconds ; 1 client, puis GroupSize à la fois après GroupAfterSeconds.
	ArrivalSeconds: number,
	GroupAfterSeconds: number, -- durée de boucle à partir de laquelle les clients arrivent par groupes
	GroupSize: number, -- clients par arrivée, une fois ce délai passé
	-- File devant le guichet : QueueMax places, par rangs de QueueColumns ; pleine, les arrivées attendent.
	QueueMax: number,
	QueueColumns: number,
	QueueSideMeters: number, -- écart entre deux voisins d'un rang
	QueueBackMeters: number, -- écart entre deux rangs
	-- Portée : paires de skis que le joueur porte à la fois (un achat au PC l'augmentera plus tard, CarryPairsMax).
	CarryPairs: number,
	CarryPairsMax: number,
	FirstArrivalSeconds: number, -- délai du tout premier client après l'allumage
	WalkInSeconds: number, -- marche d'arrivée jusqu'au guichet
	WalkOutSeconds: number, -- départ vers la piste
	PressMinSeconds: number, -- anti-répétition (skis, PC) : deux appuis acceptés sont séparés d'au moins ce délai
	-- Tampon (décision du créateur du 18/12) : 1 appui = 1 forfait. Les clients déjà tamponnés attendent la fin de leur
	-- lot (ceux qui attendaient au 1er coup) ; sans nouveau coup pendant ce délai, ils sont libérés.
	StampLotIdleSeconds: number,
	-- Portées (studs, à plat, position du personnage vue par le SERVEUR).
	CounterReachStuds: number, -- autour du point « tampon » (StampPoint), DERRIÈRE le comptoir seulement
	GiveReachStuds: number, -- autour du point « remise des skis » (GivePoint) : le groupe de clients qui attendent
	GiveSlotMeters: number, -- écart entre deux clients qui attendent leurs skis (en ligne, puis un 2e rang)
	GiveColumns: number, -- clients par rang
	GiveStandMeters: number, -- place RÉSERVÉE du joueur pour la remise : à cette distance du 1er rang, côté comptoir
	GiveOutMeters: number, -- servi, le client recule d'autant (il s'éloigne du joueur)…
	GiveLeaveSideMeters: number, -- … longe son rang vers la location jusqu'à cette distance du point de remise…
	GiveLeaveBackMeters: number, -- … puis remonte derrière la ligne du comptoir, entre le rang et le râtelier
	CounterHalfWidthMeters: number, -- demi-largeur du comptoir (aucune remise possible de derrière lui)
	TrayInsetStuds: number, -- le forfait est posé à cette distance du bord du plateau, côté employé
	ApproachSeconds: number, -- à l'appui, le joueur est amené contre le comptoir (ou tourné vers le client) en ce temps
	RackReachStuds: number, -- autour du râtelier
	-- Places (mètres du repère de la vallée, calculées à partir du guichet, du tapis et de la location du moment).
	CustomerFrontMeters: number, -- le client se tient à cette distance du centre du guichet, côté clients
	ArrivalBackMeters: number, -- il apparaît à cette distance plus loin, dans l'axe
	LeaveSideMeters: number, -- il contourne le guichet à cette distance de l'axe
	LeavePastMeters: number, -- puis s'éloigne d'autant au-delà du tapis, vers la piste
	RackFrontMeters: number, -- râtelier à cette distance du centre de la location, vers le guichet
	-- Lot 3, ordre décidé par le créateur le 17/12 : le joueur répare le téléski (boulon), le PC s'allume, il y pose
	-- la 1re piste verte, OFFERTE (« Cadeau de Marcel »), par le chemin serveur de la plaque SlopePad ; seulement
	-- alors le 1er client arrive. Un client rapporte StampCents + SkisCents, sans multiplicateur.
	SlopePad: string, -- plaque du Réveil dont l'achat du PC reprend le chemin (PadService)
	SlopePriceCents: number, -- prix de la 1re piste verte au PC : 0 = offerte
	AfterSlopeArrivalSeconds: number, -- 1er client : ce délai après la pose de la piste (la mini-cinématique passe)
	PcReachStuds: number, -- portée autour du PC
	-- Ancienne place du PC (avant la planque du 17/12, PLUS LUE : voir PcRoom) : à cette distance du tapis, du côté de
	-- la location, et d'autant en arrière du tapis (côté joueur).
	PcSideMeters: number,
	PcBackMeters: number,
	LeaveSlopeMaxMeters: number, -- piste ouverte : les clients partent vers elle, sur cette distance au plus
	-- Objectifs de l'ancien début validés SANS prime tant que l'interrupteur est allumé pour le joueur (l'achat au PC
	-- coûte son prix, rien d'autre) : marqués réussis pour toujours, jamais payés ensuite.
	UnpaidObjectives: { string },
	-- Lot 4 : Léa (décisions du créateur du 17/12). Un compteur de clients servis en entier la DÉBLOQUE (jamais
	-- affiché en chiffres) ; on l'EMBAUCHE au PC (gros achat) ; embauchée, elle tamponne seule et il vient plus de
	-- monde ; UN seul trait s'améliore (sa vitesse), LeaLevels fois, chaque niveau × LeaTrainFactor.
	LeaUnlockServed: number, -- clients servis en entier par le joueur avant « Léa veut travailler ici ! »
	LeaHireCents: number, -- prix de l'embauche au PC (lot 5 ; visé : vers 7 à 8 min de jeu)
	LeaTrainPrices: { number }, -- prix de chaque niveau de son trait (LeaLevels prix)
	LeaLevels: number, -- niveaux du trait
	LeaForfaitStepCents: number, -- chaque niveau : le forfait rapporte autant de plus (avant les multiplicateurs)
	LeaStampSeconds: number, -- elle tamponne un client ce délai après son arrivée à la fenêtre (à tous les niveaux)
	LeaGroupSize: number, -- Léa embauchée : clients par arrivée (toutes les ArrivalSeconds)
	LeaPost: string, -- poste de l'équipe existante (champ `crew`, CrewService)
	LeaTrait: string, -- LE trait utilisé, parmi ceux de l'équipe existante
	LeaWaitSideMeters: number, -- débloquée, pas embauchée : elle attend à cette distance du tapis, côté opposé au PC
	-- Lot 5 : les prix du début (note du Studio Director du 17/12, rejoués par
	-- tools/validation/economy_handson_start_sim.py, qui vérifie que ces valeurs sont celles de sa proposition).
	-- Tout s'achète au PC, dans l'ORDRE de ShopOrder (chaque achat débloque le suivant), puis Léa (qui garde en plus
	-- sa condition des LeaUnlockServed clients), puis la verte C après GreenCAfterLeaLevel niveau(x) de Léa.
	-- Arrondi : chaque part (forfait, skis) est arrondie à l'entier le plus proche, par client.
	ShopOrder: { string },
	GreenBCents: number, -- 2e piste verte (B)
	GreenBFactor: number, -- chaque client paie × ce facteur (forfait et skis)
	Carry4Cents: number, -- porter CarryPairsMax paires
	NewSkisCents: number, -- skis neufs au râtelier
	NewSkisFactor: number, -- la part « skis » × ce facteur
	Rack2Cents: number, -- 2e râtelier, près du guichet
	Rack2SideMeters: number, -- sa place : à cette distance du point de remise des skis, du côté de la location…
	Rack2BackMeters: number, -- … et d'autant plus loin du comptoir (côté clients)
	GreenCCents: number, -- 3e piste verte (C)
	GreenCFactor: number, -- chaque client paie encore × ce facteur
	GreenCAfterLeaLevel: number, -- proposée à partir de ce niveau du trait de Léa
	-- Tracés PROVISOIRES des vertes B et C (mètres du plan de la vallée, du haut vers le bas) : neige damée et jalons
	-- (même rendu que la vraie piste, Utilities/TrackModels) et un trait sur la Carte, en session.
	GreenBPath: { Vector2 },
	GreenCPath: { Vector2 },
	-- Personnage du client (gabarit nommé de Config/CharacterRigs.Named) ; absent : pas de corps, le jeu continue.
	CustomerRig: string,
	LeaRig: string,
	-- ===== Passe de finition « servir un client » (2026-12-17) : RENDU seulement, aucune règle d'argent. =====
	-- Les DEUX points du service, nommés et lus à UN seul endroit (HandsOnRules.Places : `stamp` et `give`). Demande
	-- du créateur du 17/12 : le geste est une vraie tâche. On tamponne AU COMPTOIR (côté employé, contre le plateau) ;
	-- on remet les skis AUX CLIENTS, devant le comptoir du côté du râtelier, face à face, jamais par-dessus le guichet.
	-- Un futur guichet à deux côtés les déplacera ICI.
	StampPoint: ServicePoint, -- où le joueur se tient pour tamponner (le forfait est posé sur le plateau, devant lui)
	GivePoint: ServicePoint, -- milieu du 1er rang des clients qui attendent leurs skis
	-- Vrais modèles déjà dans le jeu (chemins sous ReplicatedStorage.MET_Assets), copiés à l'exécution ; absent :
	-- ancien objet provisoire + un avertissement dans le journal.
	Models: {
		Rack: string, -- râtelier garni
		Skis: string, -- paire de skis de location (tenue en main, remise au client)
		SkisDrop: { string }, -- pièces de ce modèle retirées de la copie (fin du nom) : tas de neige, boîte de repère
		SkisDropNames: { string }, -- idem, par nom exact : pièce de collision, repères, dossier des collisions
		SkisHeldScale: number, -- taille de la paire tenue en main (1 = celle du modèle)
		SkisBody: string, -- fin du nom de la pièce des skis eux-mêmes (sans les bâtons) : sa boîte donne la longueur et le plat
		SkisHeldYawDegrees: number, -- réglage : tour de plus autour de la longueur, après l'orientation calculée (0 = plat vers l'arrière)
		SkisHeelStuds: number, -- le talon des skis tenus reste à cette hauteur au-dessus du sol
		SkisHandHeight: number, -- repli (personnage sans bras R15) : hauteur de la main en part de la hauteur du personnage
		SkisHandoverSeconds: number, -- remise : la paire reste debout entre le joueur et le client, puis le client la tient
		Pass: string, -- forfait tenu pendant le coup de tampon
	},
	-- Animations (identifiants publiés ; 0 = pas encore publiée : le geste est joué par le code, jamais rien).
	Animations: { [string]: number },
	PlayerHandoverSpeed: number, -- vitesse de lecture de Staff_TicketHandover sur le joueur (clip de 2,5 s)
	-- Sons du paiement : un « pop » par client, en rafale décalée, un peu plus aigu à chaque fois.
	-- Scène du tampon (objets posés sur le comptoir : le forfait glisse, le tampon se lève et frappe, le forfait
	-- repart) et vue fixe du comptoir pendant cette scène (Utilities/HandsOnCameraRules).
	StampSceneSeconds: number,
	StampSceneImpact: number, -- part de la scène où le tampon frappe (0..1)
	-- Coups suivants du même lot : la frappe vient StampHitLeadSeconds après l'appui, jamais à moins de
	-- StampHitGapSeconds de la précédente (clics rapides : les frappes s'enchaînent, aucune n'est perdue).
	StampHitLeadSeconds: number,
	StampHitGapSeconds: number,
	-- Le « tac » monte à chaque coup du lot (1, puis + StampPitchStep par coup, StampPitchMax au plus).
	StampPitchStep: number,
	StampPitchMax: number,
	-- Vue fixe du tampon, par rapport à l'ancre du plateau (HandsOnTray : sur le dessus, à TrayInsetStuds du bord côté
	-- employé). Réglable en direct par MET_Debug « HandsOnView » (les nombres seulement).
	StampView: {
		EyeHeightStuds: number, -- hauteur de l'œil au-dessus du sol
		BackStuds: number, -- recul de l'œil derrière l'ancre du plateau (vers l'employé)
		SideStuds: number, -- décalage de l'œil le long du comptoir (> 0 : vers le bout du comptoir)
		PitchDegrees: number, -- plongée du regard sous l'horizon
		Fov: number,
		InSeconds: number, -- entrée : fondu au noir, la caméra est posée d'un coup (aucun trajet à travers la cabane)
		OutSeconds: number, -- sortie : pareil, retour à la caméra d'avant
		SettleMaxSeconds: number, -- attente au plus que le joueur soit en place
		MaxSeconds: number, -- délai de sécurité (au moins, à chaque coup) : la caméra est rendue quoi qu'il arrive
		WaitMaxSeconds: number, -- comptoir vide, carré : la vue attend le client ce temps au plus
		LeaveStuds: number, -- en plein lot, le joueur à plus que cela du plateau (à plat) : la vue est rendue
		HideRadiusStuds: number, -- pièces du guichet cachées pour le joueur pendant la vue : autour de l'ancre…
		HideParts: { string }, -- … celles dont le nom finit ainsi (vitre teintée ; montants et traverses)
	},
	-- Objets de la scène, par rapport à l'ancre du plateau. Réglables en direct par MET_Debug « HandsOnView ».
	StampProps: {
		PassFrontStuds: number, -- le forfait est tamponné à cette distance de l'ancre, vers le client
		PassSlideStuds: number, -- il arrive (et repart) d'aussi loin, côté client
		PassWidthStuds: number, -- plus grand côté du forfait posé (le gabarit de l'Art est mis à cette taille)
		LiftStuds: number, -- hauteur du tampon levé au-dessus du forfait
		ToolScale: number, -- taille du tampon et de l'encreur (1 : tampon de 0,6 stud de haut)
		ToolOutStuds: number, -- encreur : le long du comptoir, vers son bout
		ToolFrontStuds: number, -- … et vers le client
		SlateInStuds: number, -- ardoise : le long du comptoir, vers son milieu
		SlateFrontStuds: number, -- … et vers le client
		SlateScale: number,
		FaceTurns: number,
		MarkScale: number,
	},
	LeaIncomeWindowSeconds: number, -- « €/s » : moyenne des encaisses de Léa sur cette durée
	LeaIncomeMinSeconds: number, -- … jamais sur moins que cela (la 1re encaisse ne donne pas un chiffre énorme)
	PopGapSeconds: number,
	PopMax: number, -- pops au plus par paiement
	PopPitchStep: number,
	-- Paiements qui s'enchaînent (créateur, 18/12) : moins de `gap` s d'écart, chaque « bop » monte de `semitones`, `max`
	-- crans au plus ; la caisse s'efface un peu (`soften` par cran, `softenMax` crans).
	PayCombo: { gap: number, max: number, semitones: number, soften: number, softenMax: number, variants: number },
	KachingMinCents: number, -- « ka-ching » : achats du PC à partir de ce prix (embauche de Léa comprise)
	ImpatientSeconds: number, -- un client qui attend plus longtemps tape du pied
	StampSeconds: number, -- durée du geste « coup de tampon » joué par le code
	GiveSeconds: number, -- durée du geste « remise des skis » joué par le code
	HappySeconds: number, -- durée de la joie du client
	PassScale: number, -- taille du forfait tenu (× la taille du gabarit importé)
	-- ===== Storyboard du 17/12 (Utilities/HandsOnTrack ; réglages à l'œil du créateur) =====
	-- Téléski du début : « petite verte ». Part de la ligne fixe (Config/NewStart.Layout.liftLine) gardée depuis la gare
	-- aval (1 = ligne entière) ; jamais plus court que la longueur minimale d'un téléski (Economy.Lift.MinLength + marge).
	LiftTopShare: number,
	-- 1re piste verte (A) posée au PC (mètres du plan de la vallée, du haut vers le bas) : part près de la gare amont
	-- RACCOURCIE, arrive près de la gare aval (à moins d'Economy.Slope.StationReach des deux). Remplace, boucle allumée
	-- seulement, le tracé conseillé de la plaque (Layout.guideSlope).
	GreenAPath: { Vector2 },
	-- Couloir réservé de chaque côté de la ligne du téléski (studs) : aucun point ni segment des vertes A, B et C dedans.
	LiftCorridorStuds: number,
	-- 1er skieur d'une piste achetée = le dernier client servi, s'il a été servi il y a au plus ce délai (sinon : les
	-- skieurs ordinaires de la mini-cinématique). Servi, il attend en bas de la piste jusque-là.
	FirstSkierKeepSeconds: number,
	-- Mini-cinématique après la pose d'une piste (skieurs qui arrivent, sapins, ruban) et client gardé comme 1er skieur.
	-- Éteinte le 2026-12-18 (choix du créateur) : refaite avec le PC, dans la vue 3D du dessus.
	SlopeScene: boolean,
	-- Fête d'un achat de bâtiment au PC (client, HandsOn/BuyJoy) : glissé, rebond, étincelles. Éteinte tant que le
	-- créateur ne l'a pas validée (proposée le 2026-12-19).
	BuyJoy: boolean,
	-- Planque du PC : UNE pièce en bois construite par le serveur, porte ouverte vers le tapis, bureau, écran, lampe.
	-- Place du centre : comme StampPoint / GivePoint (`sideMeters` > 0 = du côté OPPOSÉ à la location, `backMeters` > 0 =
	-- derrière le comptoir, côté employé). Remplace PcSideMeters / PcBackMeters (gardés, plus lus).
	PcRoom: {
		sideMeters: number,
		backMeters: number,
		InsideStuds: number, -- largeur intérieure (pièce carrée)
		HeightStuds: number, -- hauteur sous plafond
		DoorStuds: number, -- largeur de la porte (ouverte, sans battant)
		ScreenBackStuds: number, -- l'écran est à cette distance du centre, vers le mur du fond (bureau contre lui)
		FirstPersonZoom: number, -- zoom de la caméra dans la pièce (min = max : vue 1re personne)
		LampBrightness: number, -- UNE PointLight faible dans la lampe du bureau, allumée avec le PC
		LampRange: number,
	},
	-- Caméra de l'écran du PC (Controllers/HandsOnPcController) : recul derrière l'écran, hauteur, champ. Réglable en
	-- direct par MET_Debug « HandsOnView » (PcBackStuds, PcUpStuds, PcFov), relu à chaque ouverture du PC.
	PcView: { PcBackStuds: number, PcUpStuds: number, PcFov: number },
	-- Pas au sol de la boucle (décision du créateur du 17/12 ; règles pures : Utilities/HandsOnGuide) : la 1re fois de
	-- chaque action, les pas mènent au bon endroit ; une action déjà apprise n'en a plus, SAUF s'il ne la fait pas :
	-- ils reviennent après RemindIdleSeconds sans avancer, ou dès qu'il est à plus de RemindFarStuds de l'endroit
	-- (à plat), et repartent quand il y arrive (ArriveStuds, comme les pas de UI/PadGuide : 3 m = 7,5 studs).
	Guide: { RemindIdleSeconds: number, RemindFarStuds: number, ArriveStuds: number },
}

local Config: HandsOnStartConfig = table.freeze({
	Provisional = true,
	StampCents = 25,
	SkisCents = 35,
	ArrivalSeconds = 20,
	GroupAfterSeconds = 240,
	GroupSize = 2,
	QueueMax = 6,
	QueueColumns = 2,
	QueueSideMeters = 2.4,
	QueueBackMeters = 2.2,
	CarryPairs = 2,
	CarryPairsMax = 4,
	FirstArrivalSeconds = 3,
	WalkInSeconds = 4,
	WalkOutSeconds = 5,
	PressMinSeconds = 0.3,
	StampLotIdleSeconds = 3,
	CounterReachStuds = 8,
	GiveReachStuds = 5,
	-- 4 studs entre deux clients : à 2,5 studs leurs bras se touchaient (Play du studio du 17/12).
	GiveSlotMeters = 1.6,
	GiveColumns = 3,
	GiveStandMeters = 1.2, -- 3 studs : à portée de bras tendus
	GiveOutMeters = 0.8, -- un demi-rang : il passe ENTRE les deux rangs, pas à travers ceux qui attendent
	-- Au-delà du râtelier (à 4,45 m) : 15 studs de la place du joueur (à 3 m, ils passaient près de lui et de sa
	-- caméra, Play du studio du 17/12).
	GiveLeaveSideMeters = 6,
	GiveLeaveBackMeters = 4.4,
	CounterHalfWidthMeters = 1.7, -- plateau de 8,5 studs de large
	TrayInsetStuds = 0.3,
	ApproachSeconds = 0.25,
	RackReachStuds = 10,
	CustomerFrontMeters = 1.6, -- au comptoir (4,5 avant le 17/12 : ils se tenaient loin du guichet)
	ArrivalBackMeters = 12,
	LeaveSideMeters = 8,
	LeavePastMeters = 12,
	RackFrontMeters = 7,
	SlopePad = "OpenSlope",
	SlopePriceCents = 0,
	AfterSlopeArrivalSeconds = 6,
	PcReachStuds = 7,
	PcSideMeters = 6,
	PcBackMeters = 6,
	LeaveSlopeMaxMeters = 20,
	UnpaidObjectives = table.freeze({ "TraceSlope", "OpenStation", "HireFirst" }),
	LeaUnlockServed = 20,
	LeaHireCents = 1_300, -- 2026-12-19 (créateur) : Léa vers 8 min de partie (2 200 avant : 9 min 20)
	LeaTrainPrices = table.freeze({ 920, 1_500, 1_900, 2_100, 2_400 }),
	LeaLevels = 5,
	LeaForfaitStepCents = 10,
	LeaStampSeconds = 2.5,
	LeaGroupSize = 3,
	LeaPost = "Tickets",
	LeaTrait = "Speed",
	LeaWaitSideMeters = 5,
	ShopOrder = table.freeze({ "GreenB", "Carry4", "NewSkis", "Rack2" }),
	GreenBCents = 180,
	GreenBFactor = 1.5,
	Carry4Cents = 250,
	NewSkisCents = 290,
	NewSkisFactor = 1.4,
	Rack2Cents = 360,
	Rack2SideMeters = -0.6, -- derrière le bout du comptoir, à deux pas de la place de remise, hors du passage des clients
	Rack2BackMeters = -3.6,
	GreenCCents = 1_200,
	GreenCFactor = 1.35,
	GreenCAfterLeaLevel = 1,
	-- Storyboard du 17/12 : la fin passe de (20 ; 16) à (44 ; 12). L'ancienne fin était SUR la ligne du téléski (verte
	-- B posée sur le téléski) ; règle HandsOnTrack.ClearOfLift (couloir LiftCorridorStuds), tests/unit/HandsOnTrack.spec.
	GreenBPath = table.freeze({ Vector2.new(70, 270), Vector2.new(78, 170), Vector2.new(52, 80), Vector2.new(44, 12) }),
	GreenCPath = table.freeze({
		Vector2.new(-80, 280),
		Vector2.new(-96, 180),
		Vector2.new(-66, 90),
		Vector2.new(-14, 16),
	}),
	CustomerRig = "Staff",
	LeaRig = "Lea", -- gabarit nommé de Léa (Config/CharacterRigs.Named), celui du guichet
	-- Modèle du guichet (MET_Building_Counter_L1) : plateau de 0,1 à 1,6 stud devant son centre, employé derrière.
	-- À 2 studs du milieu du guichet (3 avant : les bras traversaient la paroi), 0,9 stud derrière le plateau.
	StampPoint = table.freeze({ sideMeters = -0.8, backMeters = 0.36 }),
	-- 3,5 studs devant le comptoir, juste après son bout côté râtelier, hors de la file du tampon.
	GivePoint = table.freeze({ sideMeters = -4.6, backMeters = -1.4 }),
	Models = table.freeze({
		Rack = "Decor/MET_Decor_SkiRack_A",
		-- Paire rouge assortie avec ses bâtons (kit ski de l'Art) : sobre, lisible, 5 studs de haut. Pas
		-- Catalog/MET_Skis_Retro_Kit (lanières et laiton SANS les planches), ni Skis/MET_Skis_Steve_Aurora (surcouche
		-- de rareté Divine, sans planches non plus).
		Skis = "KitSki/MET_KitSki_SkisPlanted_B",
		SkisDrop = table.freeze({ "_Snow", "_Anchor" }),
		SkisDropNames = table.freeze({ "Skis", "Markers", "Colliders" }),
		SkisHeldScale = 1,
		SkisBody = "_Red",
		-- L'orientation est CALCULÉE d'après la boîte des skis (côté le plus long = longueur, le plus fin = épaisseur,
		-- mise dans l'axe du regard : le plat vers l'arrière). Ce réglage ajoute un tour si le rendu le demande.
		SkisHeldYawDegrees = 0,
		SkisHeelStuds = 0.15,
		SkisHandHeight = 0.27,
		SkisHandoverSeconds = 0.45,
		Pass = "Characters/MET_Prop_SkiPass_A",
	}),
	Animations = table.freeze({
		-- Staff_TicketHandover (déjà publiée, 81708244646528) tend le forfait de la main DROITE : or le tampon est dans la
		-- main droite (version de l'Art, Player_StampPass). 0 : pas jouée ; le geste par code reste.
		PlayerHandover = 0,
		PlayerStamp = 126185202917453, -- Player_StampPass (MET_Anim_Player_StampPass, publiée le 17/12) : remplace PlayerHandover
		PlayerCarry = 127109769065328, -- Player_CarrySkis (boucle)
		PlayerGive = 128030395029313, -- Player_GiveSkis
		CustomerHappy = 71793251811309, -- Customer_HappyThumb
		CustomerTapFoot = 134811880697621, -- Customer_TapFoot (boucle)
	}),
	PlayerHandoverSpeed = 1.8,
	StampSceneSeconds = 1.2,
	StampSceneImpact = 0.45,
	StampHitLeadSeconds = 0.15,
	StampHitGapSeconds = 0.18,
	StampPitchStep = 0.08,
	StampPitchMax = 1.4,
	-- Guichet MET_Building_Counter_L1 (mesures du studio, 17/12) : une cabane. Plateau profond de 1,5 stud à 2,85 du
	-- sol ; au-dessus, une fente de 0,75 puis une vitre teintée avec un montant au milieu. L'œil est DANS la cabane,
	-- à hauteur d'yeux, à l'aplomb du joueur ; la vitre et les montants sont cachés pour lui le temps de la vue.
	-- Valeurs RÉGLÉES À L'ŒIL par le studio le 17/12 (MET_Debug HandsOnView, capture docs/reports/
	-- tampon-vue-reglee-2026-12-17.jpg) : plateau en bas du cadre, clients en face, aucun mur.
	StampView = table.freeze({
		EyeHeightStuds = 5.2,
		BackStuds = 2.2,
		SideStuds = 0.1,
		PitchDegrees = 24,
		Fov = 56,
		InSeconds = 0.2,
		OutSeconds = 0.25,
		SettleMaxSeconds = 0.7,
		MaxSeconds = 3,
		WaitMaxSeconds = 90,
		LeaveStuds = 4,
		HideRadiusStuds = 14,
		-- Vitre ; montants, traverses et poteaux ; parois (le mur de côté prenait le tiers de l'image).
		-- Bord du toit (neige), enseigne et lanterne : ils entrent dans le champ si l'œil monte au-dessus de 5,4.
		-- PAS « Counter_L1_BlockLight » : cette pièce contient aussi le PLATEAU (une pièce par matière).
		HideParts = table.freeze({
			"Counter_L1_Pane",
			"Counter_L1_BlockTimber",
			"Counter_L1_BlockDark",
			"Counter_L1_Snow",
			"Counter_L1_Sign_BlockLight",
			"CounterLamp",
		}),
	}),
	-- Tout tient sur le plateau, côté employé de la vitre (à 0,6 stud de l'ancre) ; tampon de 0,6 stud de haut.
	StampProps = table.freeze({
		PassFrontStuds = 0.8,
		PassSlideStuds = 0.9,
		PassWidthStuds = 1.8,
		LiftStuds = 0.6,
		ToolScale = 1,
		ToolOutStuds = 1.15,
		ToolFrontStuds = 0.05,
		-- Ardoise : petite, sur le côté, derrière la zone du forfait (vers les clients).
		SlateInStuds = 2.5,
		SlateFrontStuds = 0.85,
		SlateScale = 0.75,
		-- Face imprimée du forfait : quarts de tour en plus (0 à 3) si le texte ne se lit pas à l'endroit depuis le
		-- joueur ; taille de la marque « VALIDÉ » (× le cadre).
		FaceTurns = 0,
		MarkScale = 1,
	}),
	LeaIncomeWindowSeconds = 60,
	LeaIncomeMinSeconds = 20,
	-- 0,2 s : un seul lecteur joue le pop (0,43 s) ; à 0,08 s chaque pop coupait le précédent avant qu'on l'entende
	-- (Play du studio du 17/12 : un seul pop pour 2 clients).
	PopGapSeconds = 0.2,
	PopMax = 6,
	PopPitchStep = 0.05,
	PayCombo = table.freeze({ gap = 1.2, max = 9, semitones = 0.8, soften = 0.16, softenMax = 4, variants = 5 }),
	KachingMinCents = 1_300, -- = LeaHireCents (contrôlé plus bas)
	ImpatientSeconds = 8,
	StampSeconds = 0.9,
	GiveSeconds = 0.8,
	HappySeconds = 1.2,
	PassScale = 2.2,
	-- Storyboard du 17/12 : valeurs de départ, À RÉGLER À L'ŒIL.
	-- 0,6 : gare amont vers (34,4 ; 173,6) au lieu de (44 ; 300), environ 190 m de ligne au lieu de 317.
	LiftTopShare = 0.6,
	-- Départ à 20,5 m de la gare amont raccourcie, arrivée à 26 m de la gare aval (près de la fin du tracé conseillé,
	-- (4 ; 8), au départ de l'allée N3a) ; environ 177 m à plat.
	GreenAPath = table.freeze({ Vector2.new(14, 176), Vector2.new(-14, 120), Vector2.new(-10, 60), Vector2.new(6, 6) }),
	LiftCorridorStuds = 20, -- 8 m de chaque côté de la ligne
	FirstSkierKeepSeconds = 30,
	SlopeScene = false,
	BuyJoy = false,
	-- Centre en (14,5 ; -30) au nouveau début : entre l'allée N3b (x ≤ 11) et l'allée N2 (x ≥ 17), 2 m derrière Léa
	-- qui attend, à l'écart du chemin des clients servis ; porte vers le tapis.
	PcRoom = table.freeze({
		sideMeters = 5.5,
		backMeters = 8,
		InsideStuds = 10,
		HeightStuds = 9,
		DoorStuds = 4.5,
		ScreenBackStuds = 3.4,
		FirstPersonZoom = 0.5,
		LampBrightness = 0.8,
		LampRange = 10,
	}),
	-- Avant le 17/12 : 5,5 studs devant l'écran, champ du joueur (70). Un peu plus loin et plus serré : la planque se
	-- voit autour de l'écran.
	PcView = table.freeze({ PcBackStuds = 7.5, PcUpStuds = 0.5, PcFov = 60 }),
	-- Valeurs de départ, À RÉGLER au Play : 15 s sans avancer, ou plus de 18 m (45 studs) de l'endroit ; arrivé à 3 m.
	Guide = table.freeze({ RemindIdleSeconds = 15, RemindFarStuds = 45, ArriveStuds = 7.5 }),
})

local function positiveInteger(value: number): boolean
	return value > 0 and value == math.floor(value)
end

assert(positiveInteger(Config.StampCents), "[Config.HandsOnStart] StampCents invalide")
assert(positiveInteger(Config.SkisCents), "[Config.HandsOnStart] SkisCents invalide")
assert(Config.ArrivalSeconds > 0 and Config.FirstArrivalSeconds >= 0, "[Config.HandsOnStart] cadence invalide")
assert(Config.WalkInSeconds > 0 and Config.WalkOutSeconds > 0, "[Config.HandsOnStart] marches invalides")
assert(positiveInteger(Config.GroupSize) and Config.GroupAfterSeconds >= 0, "[Config.HandsOnStart] groupes invalides")
assert(positiveInteger(Config.QueueMax) and positiveInteger(Config.QueueColumns), "[Config.HandsOnStart] file invalide")
assert(Config.GroupSize <= Config.QueueMax, "[Config.HandsOnStart] groupe plus grand que la file")
assert(positiveInteger(Config.LeaUnlockServed), "[Config.HandsOnStart] LeaUnlockServed invalide")
assert(positiveInteger(Config.LeaHireCents), "[Config.HandsOnStart] LeaHireCents invalide")
assert(positiveInteger(Config.LeaLevels), "[Config.HandsOnStart] LeaLevels invalide")
assert(#Config.LeaTrainPrices == Config.LeaLevels, "[Config.HandsOnStart] un prix par niveau du trait de Léa")
for _, price in Config.LeaTrainPrices do
	assert(positiveInteger(price), "[Config.HandsOnStart] prix du trait invalide")
end
assert(positiveInteger(Config.LeaForfaitStepCents), "[Config.HandsOnStart] LeaForfaitStepCents invalide")
assert(Config.LeaStampSeconds > 0, "[Config.HandsOnStart] LeaStampSeconds invalide")
for _, id in Config.ShopOrder do
	assert(positiveInteger((Config :: any)[`{id}Cents`]), `[Config.HandsOnStart] prix de {id} invalide`)
end
assert(
	positiveInteger(Config.GreenCCents) and Config.GreenBFactor >= 1 and Config.GreenCFactor >= 1,
	"[Config.HandsOnStart] pistes B et C invalides"
)
assert(Config.NewSkisFactor >= 1, "[Config.HandsOnStart] NewSkisFactor invalide")
assert(
	Config.GreenCAfterLeaLevel >= 0 and Config.GreenCAfterLeaLevel <= Config.LeaLevels,
	"[Config.HandsOnStart] GreenCAfterLeaLevel invalide"
)
assert(#Config.GreenBPath >= 2 and #Config.GreenCPath >= 2, "[Config.HandsOnStart] tracés B et C invalides")
assert(
	positiveInteger(Config.LeaGroupSize) and Config.LeaGroupSize <= Config.QueueMax,
	"[Config.HandsOnStart] LeaGroupSize invalide"
)
assert(Config.QueueSideMeters > 0 and Config.QueueBackMeters > 0, "[Config.HandsOnStart] écarts de file invalides")
assert(
	positiveInteger(Config.CarryPairs) and Config.CarryPairsMax >= Config.CarryPairs,
	"[Config.HandsOnStart] portée invalide"
)
assert(
	Config.SlopePriceCents >= 0 and Config.SlopePriceCents == math.floor(Config.SlopePriceCents),
	"[Config.HandsOnStart] SlopePriceCents invalide (entier, 0 = offerte)"
)
assert(Config.AfterSlopeArrivalSeconds >= 0, "[Config.HandsOnStart] AfterSlopeArrivalSeconds invalide")
assert(Config.PcReachStuds > 0 and Config.LeaveSlopeMaxMeters > 0, "[Config.HandsOnStart] PC invalide")
assert(Config.PressMinSeconds > 0, "[Config.HandsOnStart] PressMinSeconds invalide")
assert(Config.CounterReachStuds > 0 and Config.RackReachStuds > 0, "[Config.HandsOnStart] portées invalides")
assert(Config.Models.SkisHeldScale > 0, "[Config.HandsOnStart] SkisHeldScale invalide")
assert(Config.GiveReachStuds > 0 and Config.GiveSlotMeters > 0, "[Config.HandsOnStart] remise des skis invalide")
assert(
	Config.StampSceneSeconds > 0 and Config.StampSceneImpact > 0 and Config.StampSceneImpact < 1,
	"[Config.HandsOnStart] scène du tampon invalide"
)
assert(Config.StampLotIdleSeconds > 0, "[Config.HandsOnStart] StampLotIdleSeconds invalide")
assert(
	Config.StampHitLeadSeconds > 0 and Config.StampHitGapSeconds >= Config.StampHitLeadSeconds,
	"[Config.HandsOnStart] coups suivants du tampon invalides (0 < avance <= écart)"
)
assert(
	Config.StampPitchStep >= 0 and Config.StampPitchMax >= 1 and Config.StampPitchMax <= 2,
	"[Config.HandsOnStart] hauteur du tampon invalide"
)
assert(Config.StampView.LeaveStuds > 0, "[Config.HandsOnStart] LeaveStuds invalide")
assert(
	Config.StampView.MaxSeconds
		> Config.StampView.SettleMaxSeconds
			+ Config.StampView.InSeconds
			+ Config.StampSceneSeconds
			+ Config.StampView.OutSeconds,
	"[Config.HandsOnStart] délai de sécurité de la vue plus court que la vue"
)
assert(
	Config.LeaIncomeMinSeconds > 0 and Config.LeaIncomeWindowSeconds >= Config.LeaIncomeMinSeconds,
	"[Config.HandsOnStart] moyenne du « €/s » invalide"
)
assert(Config.GiveColumns >= 1 and Config.GiveStandMeters > 0, "[Config.HandsOnStart] rang de remise invalide")
assert(Config.StampPoint.backMeters > 0, "[Config.HandsOnStart] StampPoint : derrière le comptoir")
assert(Config.GivePoint.backMeters < 0, "[Config.HandsOnStart] GivePoint : devant le comptoir, côté clients")
assert(Config.KachingMinCents == Config.LeaHireCents, "[Config.HandsOnStart] ka-ching : à partir du prix de Léa")
assert(
	Config.PopGapSeconds > 0 and positiveInteger(Config.PopMax) and Config.PopPitchStep >= 0,
	"[Config.HandsOnStart] rafale de pops invalide"
)
assert(Config.ImpatientSeconds > 0, "[Config.HandsOnStart] ImpatientSeconds invalide")
assert(
	Config.StampSeconds > 0 and Config.GiveSeconds > 0 and Config.HappySeconds > 0,
	"[Config.HandsOnStart] durées des gestes invalides"
)
assert(Config.PlayerHandoverSpeed > 0 and Config.PassScale > 0, "[Config.HandsOnStart] réglages du tampon invalides")
assert(
	Config.LiftTopShare > 0 and Config.LiftTopShare <= 1,
	"[Config.HandsOnStart] LiftTopShare invalide (part de la ligne, 0 à 1)"
)
assert(#Config.GreenAPath >= 3, "[Config.HandsOnStart] GreenAPath : 3 points au moins")
assert(
	Config.LiftCorridorStuds > 0 and Config.FirstSkierKeepSeconds >= 0,
	"[Config.HandsOnStart] couloir du téléski ou 1er skieur invalides"
)
assert(
	Config.PcRoom.InsideStuds >= 6
		and Config.PcRoom.HeightStuds >= 7
		and Config.PcRoom.DoorStuds > 0
		and Config.PcRoom.DoorStuds < Config.PcRoom.InsideStuds
		and Config.PcRoom.ScreenBackStuds > 0
		and Config.PcRoom.ScreenBackStuds < Config.PcRoom.InsideStuds / 2,
	"[Config.HandsOnStart] planque du PC invalide"
)
assert(
	Config.PcRoom.FirstPersonZoom >= 0.5 and Config.PcRoom.LampBrightness >= 0 and Config.PcRoom.LampRange >= 0,
	"[Config.HandsOnStart] vue ou lampe de la planque invalides"
)
-- La caméra de l'écran reste dans la pièce (recul compté depuis l'écran, vers la porte).
assert(
	Config.PcView.PcBackStuds > 0
		and Config.PcView.PcBackStuds < Config.PcRoom.InsideStuds / 2 + Config.PcRoom.ScreenBackStuds
		and Config.PcView.PcFov >= 20
		and Config.PcView.PcFov <= 110,
	"[Config.HandsOnStart] caméra du PC invalide"
)
assert(
	Config.Guide.RemindIdleSeconds > 0
		and Config.Guide.ArriveStuds > 0
		and Config.Guide.RemindFarStuds > Config.Guide.ArriveStuds,
	"[Config.HandsOnStart] pas au sol invalides (délai > 0, 0 < arrivée < éloignement)"
)
for name, id in Config.Animations do
	assert(id >= 0 and id == math.floor(id), `[Config.HandsOnStart] animation {name} : identifiant invalide`)
end

return Config
