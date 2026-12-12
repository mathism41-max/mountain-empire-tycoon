--!strict
-- Cinematics : plans de caméra des cinématiques (D12 ; phase 3 : outil de caméra et arrivée simple) et constantes de l'outil. Propriétaire : lead-luau-developer.
--
-- Origine : DEC-015 (D12), DEC-016 (vallée VIERGE : aucune station abandonnée chez le joueur), audit « Cinématiques ».
-- Lu par Utilities/CinematicRules (pur, testé : tests/unit/Cinematic.spec) et Client/Controllers/CinematicController.
-- Les scénarios et cadrages définitifs viendront de la Narrative et de l'Animation à l'alpha (DEC-016) ; ceux-ci sont
-- une version simple, réglable sans toucher au code.
--
-- Contrainte de rendu (constat du 2026-12-06, TechnicalArchitecture §8 nonies « Rendu lointain ») : en qualité
-- graphique réduite, rien n'est dessiné au-delà d'environ 700 studs de la caméra, et une caméra à plus de ~300 studs
-- du sol ne voit plus le terrain. Donc : caméra au plus MaxAboveGround studs au-dessus du sol (vérifié à chaque image),
-- cibles à moins de ~650 studs de la caméra (le massif est regardé depuis le haut de la vallée), aucun plan « vu du ciel ».
--
-- Points d'un plan (Point) : `anchor` dit dans quel repère lire x, z et above.
--   "Valley"    : x, z en MÈTRES dans le repère local de la vallée du joueur (comme Config/ValleyTemplate : x en travers,
--                 z vers le haut du versant, 0 = front de neige) ; above = STUDS au-dessus du sol en ce point.
--   "Station"   : comme "Valley", décalé du centre de la station du joueur (moyenne des objets posés ; repli : centre de
--                 la zone Building du gabarit).
--   "Character" : STUDS dans le repère à plat du personnage (x à sa droite, z DERRIÈRE lui) ; above = studs au-dessus
--                 du centre du personnage (HumanoidRootPart). Repli : le Spawn de la vallée.
--   "Vestiges"  : comme "Valley", décalé de Config/Heritage.ViewCenter (centre des vestiges d'Émile, en mètres).
--   "Massif"    : STUDS (décalage monde) autour du sommet du massif commun (MET_Map.Massif.Summit) ; repli :
--                 MassifFallbackLocal (repère local de la vallée, droit devant, en haut).
-- Clés (Key) : position de la caméra et point regardé ; `duration` = secondes depuis la clé précédente (0 pour la
-- première) ; `shortDuration` : présente = la clé fait partie de la version COURTE (réglage « courtes »), avec cette
-- durée ; `stop` : la caméra marque l'arrêt sur cette clé (vitesse nulle) au lieu de passer en courbe ; `fov` en degrés.
-- Entre les clés : courbe d'Hermite à vitesses continues (départ et arrivée à vitesse nulle). Mouvements réduits
-- (réglage Roblox « réduire les mouvements » ou confort du joueur) : trajets lents en ligne adoucie, et tout tronçon trop
-- rapide (ReducedMaxSpeed, ReducedMaxTurn) devient un fondu au noir (CutFade) au lieu d'un vol.

export type Anchor = "Valley" | "Station" | "Vestiges" | "Character" | "Massif"

export type Point = {
	anchor: Anchor,
	x: number,
	z: number,
	above: number,
}

export type Key = {
	camera: Point,
	look: Point,
	duration: number,
	shortDuration: number?,
	stop: boolean?,
	fov: number?,
}

export type Plan = {
	id: string,
	seenId: string?, -- indicateur « déjà vu » enregistré dans le profil quand le plan a été joué (CinematicSeen)
	keys: { Key },
}

-- Genre de cinématique demandé par le jeu (CinematicRules.Choose). Paliers (alpha) : à ajouter ici.
-- Arrival : premier lancement -> séquence v2 « Opening » (Config/CinematicShots, B4) ; retour -> "ArrivalReturn", joué
-- depuis le 2026-12-09 comme arrivée simple sans caméra volante (Arrival ci-dessous), plus comme le plan ArrivalReturn.
-- Notebook : carnet d'Émile (séquences v2 « Notebook » / « NotebookShort »).
-- SummitDiscovery / SummitComplete : paliers du grand chalet (GRAND_CHALET §2.2 point 4, §5.1 bloc 10 ; séquences v2
-- « SummitDiscovery(Short) » / « SummitComplete(Short) », 8 s et 4 s, scène client/Cinematic/SummitScene).
-- VillageOpen / VillageComplete : village de montagne (CINEMATIQUES_VILLAGE §5 ; « VillageOpen(Short) » /
-- « VillageComplete(Short) », 8 s et 4 s, scène client/Cinematic/VillageScene).
export type Kind = "Arrival" | "Notebook" | "SummitDiscovery" | "SummitComplete" | "VillageOpen" | "VillageComplete"

export type CinematicsConfig = {
	-- Séquence d'ouverture « Opening » / « OpeningShort » au PREMIER lancement (CinematicRules.ChooseArrival).
	OpeningEnabled: boolean,
	DefaultFov: number, -- degrés
	MaxAboveGround: number, -- studs : plafond de la caméra au-dessus du sol (contrainte de rendu)
	MinClearance: number, -- studs : la caméra ne descend jamais plus près du sol
	FadeIn: number, -- secondes : fondu depuis le noir au début
	SkipFade: number, -- secondes : fondu au noir quand le joueur passe
	CutFade: number, -- secondes : fondu d'un tronçon remplacé par un « cut » (mouvements réduits)
	SkipGrace: number, -- secondes pendant lesquelles un appui ne passe pas encore (touche restée enfoncée)
	ReducedMaxSpeed: number, -- studs/s : vitesse de pointe tolérée en mouvements réduits
	ReducedMaxTurn: number, -- degrés/s : rotation de pointe tolérée en mouvements réduits
	Letterbox: number, -- part de la hauteur de l'écran par bande noire (haut et bas)
	MassifFallbackLocal: Vector3, -- studs, repère local de la vallée : point regardé si le sommet n'est pas chargé
	StreamAheadMeters: { Vector2 }, -- points (mètres locaux) à charger avant l'arrivée (StreamingEnabled)
	StreamTimeout: number, -- secondes d'attente au plus pour ce chargement (écran noir)
	-- Chargement PENDANT la cinématique (2026-12-08, retour PS5 : objets lointains qui disparaissent) : points de la
	-- trajectoire redemandés au moteur avant le passage de la caméra (Utilities/CinematicLoading, client/StreamKeeper).
	StreamPath: {
		Step: number, -- secondes entre deux échantillons de la trajectoire
		LookDistance: number, -- studs : point demandé devant la caméra
		MinSpacing: number, -- studs : point sauté s'il est proche d'une demande récente
		Refresh: number, -- secondes : au-delà, un point proche est redemandé
		MaxPoints: number, -- demandes au plus par cinématique
		Lead: number, -- secondes d'avance sur le passage de la caméra
		MaxInFlight: number, -- demandes simultanées au plus
		RequestTimeout: number, -- secondes passées au moteur pour une demande
	},
	-- Arrivée au chargement (2026-12-09, décision du Studio Director après le retour PS5 « bâtiments qui buguent ou
	-- disparaissent, neige qui lag » pendant ArrivalReturn) : écran carnet pendant le chargement de la station, fondu sur
	-- la caméra de jeu, titre « Bon retour » ~3 s, neige légère (Utilities/ArrivalRules, client/Cinematic/Arrival*).
	Arrival: {
		LoadTimeout: number, -- ancien délai max (gardé, plus lu) : remplacé par Config/Streaming.Arrival (audit C-02, C-16)
		MinCover: number, -- secondes : écran de chargement gardé au moins ce temps
		Settle: number, -- secondes de stabilité du nombre de modèles présents qui suffisent
		StreamTimeout: number, -- secondes passées au moteur pour RequestStreamAroundAsync
		LookAhead: number, -- studs : point demandé devant l'avatar (ce que la caméra de jeu verra)
		CoverFade: number, -- secondes : fondu de l'écran de chargement vers le jeu
		TitleIn: number, -- secondes : apparition du titre
		TitleHold: number, -- secondes : titre pleinement visible
		TitleOut: number, -- secondes : disparition du titre
		SnowBaseRate: number, -- particules / s à pleine densité (réglage « Flocons et météo » à 100 %)
		SnowStart: number, -- part de la densité au début du fondu (densité réduite)
		SnowRamp: number, -- secondes pour revenir à pleine densité
		SnowOut: number, -- secondes : arrêt progressif de la neige après le titre
	},
	MilestoneReadyWait: number, -- secondes d'attente au plus du monde (profil, vallée occupée, personnage, station)
	MilestoneArrivalWait: number, -- secondes d'attente au plus de la fin de l'arrivée avant un palier
	WaitTimeout: number, -- secondes d'attente au plus du profil, de la vallée et du personnage
	SeenIds: { string }, -- identifiants « déjà vu » acceptés par le serveur (Remote CinematicSeen)
	-- QA M2 (2026-12-09) : identifiants de SeenIds écrits par le SERVEUR seulement (CinematicService.MarkSeen) ; l'accusé
	-- CinematicSeen d'un client ne les écrit jamais (mesure et signal seulement s'ils existent déjà).
	ServerSeenIds: { string },
	Plans: { [string]: Plan },
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local function valley(x: number, z: number, above: number): Point
	return { anchor = "Valley", x = x, z = z, above = above }
end

local function station(x: number, z: number, above: number): Point
	return { anchor = "Station", x = x, z = z, above = above }
end

local function vestiges(x: number, z: number, above: number): Point
	return { anchor = "Vestiges", x = x, z = z, above = above }
end

local function character(x: number, z: number, above: number): Point
	return { anchor = "Character", x = x, z = z, above = above }
end

local MASSIF: Point = { anchor = "Massif", x = 0, z = 0, above = 0 }

-- Fin commune des arrivées : derrière le personnage, un peu au-dessus, à la place de la caméra de jeu (~14 studs),
-- regard sur lui : la caméra Roblox reprend la main sans saut.
local LAND_CAMERA = character(0, 14, 5)
local LAND_LOOK = character(0, -8, 1.5)

-- Premier lancement (39 s ; courte 10 s). SA vallée, enneigée, dans la brume ; passage bas sur les vestiges d'Émile
-- (gare historique, panneau « Station fermée », vieille buvette : DEC-030, version simple avant le prologue de 69 s du
-- chapitre 1) ; le massif commun ; puis descente vers le personnage et lancement du guide. Distances parcourues
-- (studs, échelle 2,5) : ≈ 200, 440, 605, 460, 710, 750 ; vitesses moyennes 33 à 120 studs/s. Hauteurs 45 à 210 studs
-- au-dessus du sol (plafond 280).
local ARRIVAL_FIRST: Plan = {
	id = "ArrivalFirst",
	seenId = "Arrival",
	keys = {
		-- Sous le front de neige, regard vers le haut de la vallée vierge.
		{ camera = valley(-60, -170, 120), look = valley(0, 60, 20), duration = 0, fov = 60 },
		-- Les vestiges d'Émile (arrêt) : la gare historique au rideau baissé et le panneau, la vieille buvette au loin.
		-- Pas dans la version courte.
		{ camera = vestiges(-80, -60, 45), look = vestiges(-138, -10, 8), duration = 6, stop = true, fov = 58 },
		-- Survol du couloir de piste (encore vide).
		{
			camera = valley(-70, 60, 150),
			look = valley(-20, 260, 40),
			duration = 7,
			shortDuration = 0,
			fov = 62,
		},
		-- Haut du versant.
		{ camera = valley(-30, 300, 170), look = valley(20, 470, 60), duration = 7, fov = 64 },
		-- Mur du cirque (au-delà du gabarit) : le massif commun apparaît (arrêt). Sommet à ≈ 650-750 studs.
		{ camera = valley(0, 480, 200), look = MASSIF, duration = 6, stop = true, fov = 58 },
		-- Demi-tour : toute la vallée en contrebas, « c'est la tienne ».
		{
			camera = valley(40, 200, 200),
			look = valley(0, -60, 0),
			duration = 6,
			shortDuration = 4.5,
			fov = 66,
		},
		-- Descente vers le personnage.
		{ camera = LAND_CAMERA, look = LAND_LOOK, duration = 7, shortDuration = 5.5, fov = 70 },
	},
}

-- Retours suivants (≈ 6,5 s ; courte ≈ 3 s) : survol de SA station telle qu'elle est aujourd'hui. PLUS JOUÉ depuis le
-- 2026-12-09 (retour PS5 : bâtiments qui disparaissent pendant le survol) : remplacé par l'arrivée simple (Arrival
-- ci-dessous, client/Cinematic/ArrivalScreen) ; gardé pour les tests de l'outil (Cinematic.spec).
local ARRIVAL_RETURN: Plan = {
	id = "ArrivalReturn",
	keys = {
		{ camera = station(-80, 90, 150), look = station(0, 0, 10), duration = 0, fov = 62 },
		{
			camera = station(70, 30, 110),
			look = station(0, 0, 10),
			duration = 3.5,
			shortDuration = 0,
			fov = 66,
		},
		{ camera = LAND_CAMERA, look = LAND_LOOK, duration = 3, shortDuration = 3, fov = 70 },
	},
}

local Cinematics: CinematicsConfig = deepFreeze({
	-- Décision du créateur du 2026-12-10 : « le court plan du tout début » (séquence d'ouverture jouée au premier
	-- lancement, avant la main donnée et la réplique de Marcel) est RETIRÉ. Rien n'est supprimé : false = l'arrivée du
	-- premier lancement se joue comme le réglage « Cinématiques : désactivées » (fondu depuis le noir sur l'avatar tourné
	-- vers la 1re plaque, bannière, accusé « déjà vu » Arrival envoyé avec la fin "Off"). true = ouverture rétablie.
	-- Inchangés : « L'héritage » (~9 min), les autres cinématiques, le réglage joueur, « Revoir l'arrivée » (Paramètres)
	-- et MET_DebugCinematic « Opening » (Studio).
	OpeningEnabled = false,
	DefaultFov = 70,
	MaxAboveGround = 280,
	MinClearance = 4,
	FadeIn = 0.8,
	SkipFade = 0.35,
	CutFade = 0.8,
	SkipGrace = 0.6,
	ReducedMaxSpeed = 45,
	ReducedMaxTurn = 30,
	Letterbox = 0.08,
	-- Vallée du sud : sommet du massif ≈ 670 m devant et ≈ 330 m au-dessus des fronts de neige (BuildMountain).
	MassifFallbackLocal = Vector3.new(0, 800, 1680),
	StreamAheadMeters = { Vector2.new(-40, 150), Vector2.new(0, 400) },
	StreamTimeout = 3,
	-- 21 s d'ouverture : 22 échantillons, au plus 2 points chacun, souvent moins (points proches sautés).
	StreamPath = {
		Step = 1,
		LookDistance = 400,
		MinSpacing = 160,
		Refresh = 6,
		MaxPoints = 48,
		Lead = 3,
		MaxInFlight = 3,
		RequestTimeout = 4,
	},
	Arrival = {
		LoadTimeout = 6,
		MinCover = 0.6,
		Settle = 1.2,
		StreamTimeout = 4,
		LookAhead = 200,
		CoverFade = 0.9,
		TitleIn = 0.5,
		TitleHold = 2.2,
		TitleOut = 0.6,
		SnowBaseRate = 60,
		SnowStart = 0.25,
		SnowRamp = 4,
		SnowOut = 2.5,
	},
	MilestoneReadyWait = 20,
	MilestoneArrivalWait = 90,
	WaitTimeout = 30,
	-- "FirstGlow" : la Lueur de la mission 1.3 (StoryService : l'accusé reçu PENDANT que la mission est ouverte la
	-- termine ; avant, il n'a aucun effet).
	-- "VillageOpen" (2026-12-08) : ouverture du village vue (jouée ou passée) ; sinon rejouée une fois au chargement
	-- suivant tant que le village est ouvert (rattrapage, VillageLifeController). Aucun effet de jeu.
	-- "Onboarding" (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §1.4) : carrousel de prise en main vu ou passé (UI/Onboarding) ;
	-- sinon montré une fois à la connexion suivante. Aucun effet de jeu. (Modification minimale hors zone, à relire : Lead.)
	-- "Heritage" (DEC-109) : écrit par le SERVEUR à la grande réparation (Services/HeritageCinematic.Play) ; l'accusé du
	-- client ne sert qu'à la mesure (façon de finir).
	-- U1 (DEC-108, projecteur) : « Hint… » = aide de la notion déjà vue (Utilities/SpotlightRules.Notions), une fois par
	-- notion, sans aucun effet de jeu (même garantie que les cinématiques : le client choisit seulement ce qu'il voit).
	SeenIds = {
		"Arrival",
		"FirstGlow",
		"VillageOpen",
		"Onboarding",
		"Heritage",
		"HintPad",
		"HintServe",
		"HintHire",
		"HintUpgrade",
		"HintSkill",
		"HintSkillOpen",
		"HintCapacity",
		-- Test PS5 du 2026-12-11 : présentation des boutons du HUD (Quêtes, Carte, Améliorations, Construire). Leur « déjà
		-- vu » passe par GuideSeen (Utilities/GuideSeenRules) ; listés ici comme toute aide du projecteur (« Revoir les
		-- aides », Spotlight.spec), jamais écrits dans cinematicsSeen.
		"HintTileJournal",
		"HintTileMap",
		"HintTileStation",
		"HintTileBuild",
		-- Kit du début (DEC-110 §1 et §5, Controllers/StartKitController) : trouvailles inspectées, aucun effet de jeu.
		-- « Revoir les aides » ne les oublie pas (seules les aides du projecteur le sont).
		"SteveKey",
		"SecretSnowman",
		"SecretCalendar",
		"SecretCarving",
		-- Séquence au démarrage (ui-ux, 2026-12-10, DEC-122 ; UI/BootConfig, docs/ui/DEMARRAGE.md) : avertissement
		-- « flashs lumineux » vu (1re partie) et bandeau « Nouveautés » de la version vu (une fois par version : chaque
		-- nouvelle version ajoute son identifiant « News<n> »). Aucun effet de jeu. (Modification minimale hors zone,
		-- à relire : Lead.)
		"FlashWarning",
		"News1",
	},
	-- "Heritage" : sa présence restaure le téléski de Steve et termine l'accueil (WelcomeService) : jamais écrit par le
	-- client. MarkSeen d'un de ces identifiants passe le plafond Limits.SchemaMaxCinematics (QA m4).
	ServerSeenIds = {
		"Heritage",
	},
	Plans = {
		ArrivalFirst = ARRIVAL_FIRST,
		ArrivalReturn = ARRIVAL_RETURN,
	},
} :: CinematicsConfig)

return Cinematics
