--!strict
-- NewStart (types) : contrats du nouveau début (DEC-137, DEC-139, DEC-140) : plan de l'axe droit, étapes des 3 premières minutes, arche belle dès le départ et ses 10 niveaux visibles, taille de la navette, « plaque = poser puis flèche » (UpgradeHint, pastilles), effets « +N ». Propriétaire : lead-luau-developer.
--
-- LOT 2 (2026-12-11) : arche à niveaux (ArchLookSpec, ArchModelSpec : Utilities/ArchRules, Controllers/ArchController,
-- Services/CounterService), décor de la place et du quai (PlaceDecor : Services/NewStartService), « Hint » des plaques
-- Welcome2 à Welcome10 (PadService) et chalet dans l'arbre (TreeChaletSpec, lot 11 : Services/V1Service) BRANCHÉS
-- derrière le même drapeau.
-- LOT 1 (2026-12-11) : plan de l'axe (§1) et navette (ShuttleDisplay) BRANCHÉS derrière le drapeau : Config/NewStart
-- (valeurs provisoires du plan précis), lue par Utilities/NewStartLayout seulement si Features.NewStart = true (ou la
-- dérogation Studio MET_Debug « NewStart ») ; contrôle : tools/studio/check_new_start_plan.py (lit Config/NewStart).
-- Le reste (étapes, arche à niveaux, pastilles, effets « +N ») : types seuls, lots 2 à 4 (CHIFFRAGE_NOUVEAU_DEBUT §2).
--
-- Règles communes (rappel, non négociables) :
-- - Mêmes identifiants SAUVEGARDÉS : OpenSlope, OpenTBar, Welcome1 à Welcome10, CafeCrepes, RentalCabin, lignes Ads /
--   Transport / Partners de Upgrades.WelcomeSign. Aucune nouvelle clé de sauvegarde pour l'arche ni la navette : leur
--   apparence est un état CLIENT déduit des pastilles déjà sauvegardées (comme l'enseigne du kit du début).
-- - L'argent ne bouge pas (D11) : mêmes prix, mêmes gains ; aucune nouvelle Remote d'achat (UpgradeService existant).
-- - DEC-140 : aucune fermeture de zone ; rien ici ne limite la carte.
-- - Repère : MÈTRES du repère local de la vallée (Config/ValleyTemplate) ; +X = à GAUCHE du joueur qui regarde la
--   montagne, +Z = vers la montagne. Tailles d'objets en STUDS (L le long de la façade × P), `rot` = cran 0..23 (façade
--   vers -Z au cran 0, -X au cran 6, +Z au cran 12, +X au cran 18). Durées en SECONDES depuis l'arrivée (1er lancement).

local Refonte = require(script.Parent.Refonte)
local Spots = require(script.Parent.Spots)

type PadId = Refonte.PadId

-- ===== 1. Plan de l'axe droit (lot 1) =====

-- Places nommées du nouveau début (clés de Config/NewStart.Layout, lot 1).
export type NewStartSpotId =
	"ShuttleStop" -- arrêt de la navette (quai, décor client)
	| "Spawn" -- apparition du 1er lancement, face à l'arche
	| "OpenSlopePad" -- plaque « Ouvrir la piste » (Offert), entre l'apparition et l'arche
	| "Arch" -- arche d'entrée (ancien genre WelcomeSign)
	| "SkiersPad" -- plaque skieurs (Welcome1), au pied du pilier côté -X
	| "Plaza" -- petite place ronde
	| "PlazaTree" -- grand sapin, au centre de la place, sur l'axe
	| "Campfire" -- feu et 2 bancs
	| "Cafe" -- café (ancienne buvette d'Émile réparée, CafeCrepes), à gauche (+X)
	| "Buvette" -- buvette (plaque, genre MulledWineStand proposé), à droite (-X)
	| "Counter" -- guichet (sur l'axe)
	| "CounterMat" -- tapis de service du joueur, derrière le comptoir
	| "Rental" -- location collée au guichet (emplacement Rental_N, provisoire)
	| "LiftBottom" -- gare aval du téléski, sur l'axe
	| "LiftTop" -- gare amont du téléski

-- Emprise posée au sol : centre en MÈTRES, taille en STUDS, cran.
export type Footprint = { center: Vector2, size: Vector2, rot: number }

-- Disque au sol (sapin, feu, place) : centre et rayon en MÈTRES.
export type Disc = { center: Vector2, radius: number }

-- Arrêt de la navette : décor CLIENT (hors de la zone Building, sur le sol plat du bas de la vallée). Le véhicule arrive
-- toutes les `intervalSeconds` et dépose les arrivées accumulées : le débit de clients ne change pas (accumulateur des
-- arrivées existant, VisitorService).
export type ShuttleStopSpec = {
	quay: Footprint,
	dropOff: Vector2, -- descente des arrivants = entrée des visiteurs du nouveau début
	pickUp: Vector2, -- montée des partants = sortie des visiteurs
	intervalSeconds: number, -- 45 (affichage seulement)
}

-- Arche : centre, piliers et passage libre entre les piliers (deux voies de skieurs, entrée et sortie).
export type ArchPlacement = {
	center: Vector2,
	rot: number, -- cran 0 : face vers les arrivants (-Z)
	pillars: { Vector2 }, -- 2 piliers (centres, m)
	pillarSize: Vector2, -- m (x, z)
	passageMeters: number, -- largeur libre entre les piliers (>= 13 m : 2 voies de 5 m + marges)
	footprint: Footprint, -- réserve totale (piliers + charpente)
}

-- Ligne FIXE du téléski d'un nouveau départ (remplace LiftRules.Suggest pour ce cas ; les anciens profils gardent la
-- leur). Doit tenir dans les zones Lift (voir ZonePatch) et être reliée à la piste conseillée (StationRules.IsLinked).
export type LiftLineSpec = { bottom: Vector2, top: Vector2 }

-- Changement de zone demandé par la ligne fixe (bloc RELIEF de ValleyTemplate, recopié dans BuildMountain). Sans effet
-- sur les hauteurs : la bande x 20..40 est déjà protégée (reliefProtectedDistance), preuve par le script de contrôle.
export type ZonePatch = {
	kind: "Lift",
	action: "Widen" | "Add", -- Widen : élargir la zone existante `from` ; Add : nouveau rectangle
	from: { min: Vector2, max: Vector2 }?, -- zone existante visée (Widen)
	min: Vector2,
	max: Vector2,
}

-- Plan complet (Config/NewStart.Layout, lot 1). Lu seulement si Config/Features.NewStart.
export type NewStartLayout = {
	axisX: number, -- 20 m (prolongement du guichet actuel ; la Grand-Rue est à x = 0)
	spawn: Vector2,
	spawnYawDeg: number, -- regard vers +Z (l'arche)
	shuttleStop: ShuttleStopSpec,
	openSlopePad: Vector2,
	arch: ArchPlacement,
	skiersPad: Vector2,
	plaza: Disc,
	plazaTree: Disc,
	campfire: Disc,
	cafe: Footprint,
	buvette: Footprint,
	counter: Footprint,
	counterMat: Vector2,
	rentalSpot: string, -- identifiant d'emplacement (Spots.IdPattern), ex. "Rental_N"
	liftLine: LiftLineSpec,
	guideSlope: { Vector2 }, -- piste conseillée du nouveau départ (fin décalée vers -X)
	alleys: { Spots.Alley }, -- allées des skieurs du nouveau début (les anciennes restent pour les anciens profils)
	zonePatches: { ZonePatch },
	-- Désactivés pour un NOUVEAU départ seulement (gardés : identifiants sauvegardés, anciens profils, specs) :
	disabledSpots: { string }, -- emplacements (ex. "Rental_A", "Shop_3")
	disabledHeritage: { string }, -- vestiges d'Émile (ex. "StationSign")
}

-- Lot 1 : demi-largeur (m) des allées étroites (sous l'arche, autour du sapin) ; les autres gardent
-- ValleyTemplate.AlleyHalfWidth (3 m).
export type AlleyWidths = { [string]: number }

-- Lot 1 : vestige d'Émile déplacé pour un nouveau départ (même identifiant, même modèle) : centre (m), orientation du
-- modèle (degrés, comme Heritage.Specs.rotDeg) et cran de la réparation (repair.rot).
export type HeritageMove = { x: number, z: number, rotDeg: number, repairRot: number }

-- Lot 1 : décors FIXES de l'arbre (Config/SkillVisuals, ancrage "Fixed") qui suivent leur objet : un décor à moins de
-- `radius` m de `from` est tourné de `turnSteps` crans (15°) autour de `from` puis posé autour de `to`. Le premier
-- groupe qui contient le décor l'emporte (ordre de la liste).
export type VisualShift = { name: string, from: Vector2, to: Vector2, radius: number, turnSteps: number }

-- Tour du joueur à sens unique (DEC-137 point 1 ; Config/NewStart.PlayerLoop, Utilities/PlazaLoopRules) : points de
-- passage (m, dans le sens du tour, boucle fermée), affichage des empreintes seulement.
export type PlayerLoopSpec = {
	points: { Vector2 },
	nearMeters: number, -- au-delà, joueur ou cible hors du tour : ligne droite
	backwardShare: number, -- 0..1 : à rebours seulement si ce chemin <= part × chemin dans le sens du tour
	reachedMeters: number, -- point de passage atteint en deçà
	foldMeters: number, -- pli du tour : une autre partie du tour à moins de cette distance peut être préférée (0 = non)
}

-- Lot 1 : navette (affichage seulement, client) : véhicule, voie et rythme.
export type ShuttleDisplay = {
	steps: { ShuttleStep }, -- 3 paliers, fromLevel croissant (jamais un RackTrain depuis le 2026-12-12 : car aux niveaux 4 et 9)
	intervalSeconds: number, -- un passage toutes les 45 s
	trackFromLevel: number, -- voie à crémaillère : à ce niveau ET sous un palier RackTrain seulement (aucun : jamais montrée)
	trackFrom: Vector2, -- bout de voie au quai (m)
	trackTo: Vector2,
	laneZ: number, -- m : voie de la navette le long du quai
	approachMeters: number, -- m parcourus avant l'arrêt (depuis +X), puis départ vers -X
	stopSeconds: number, -- arrêt au quai (portes ouvertes)
	speedMetersPerSecond: number,
	-- Test PS5 du 2026-12-12 midi (DEC-165) : passagers en vrais personnages R15 (ShuttleRules.PassengerStep).
	passengersMax: number, -- personnages montrés au plus par passage (budget : autant que les arrivants des cars)
	passengerWalkSeconds: number, -- marche de la porte à la descente (dropOff)
	passengerStaggerSeconds: number, -- écart entre deux passagers qui descendent (resserré pour tenir dans l'arrêt)
	passengerFadeSeconds: number, -- fondu à la porte (sortie) et à la descente (relais aux visiteurs)
}

-- ===== 2. Étapes des 3 premières minutes (lot 4) =====

-- Ordre fixé par le Studio Director (2026-12-11) : piste, plaque skieurs, café, guichet, cinématique, téléski.
export type NewStartStepId =
	"Arrive" -- apparition face à l'arche
	| "OpenSlope" -- plaque « Ouvrir la piste » (Offert)
	| "Welcome1" -- plaque skieurs de l'arche : 1re navette, premiers skieurs
	| "CafeRepair" -- plaque CafeCrepes (réparation du café)
	| "Counter" -- encaisser au guichet (aucune plaque : le guide y mène)
	| "Cinematic" -- « L'héritage » recadrée : Marcel remet le téléski en marche
	| "LiftOpen" -- OpenTBar ACCORDÉ par la fin (ou le saut) de la cinématique

-- Nature d'une étape (comment le serveur la voit passer).
export type NewStartStepKind =
	"Spawn" -- arrivée (déjà vu Arrival)
	| "Pad" -- plaque achetée (PadService, chemin existant)
	| "Counter" -- client encaissé à la main (VisitorService.ServeTicket)
	| "Cinematic" -- cinématique lancée par le serveur (HeritageCinematic)
	| "Grant" -- plaque accordée sans achat (OpenTBar, prix 0, même identifiant sauvegardé)

-- Déclencheur de la cinématique (remplace HeritageLiftRules.RepairPad = "TBar6" pour un nouveau départ) : après la
-- plaque `afterPad`, au `servedAfter`-ième client encaissé, ou au plus tard `latestSecondsAfter` s après l'achat ; jamais
-- lancée après `latestSessionSeconds` de session sans que le café soit réparé (garde-fou : elle part alors à ce moment).
export type CinematicTrigger = {
	afterPad: PadId, -- "CafeCrepes"
	servedAfter: number, -- 2 (2e client encaissé après la réparation ; Config/EconomyNewStart.Cinematic, lot 1)
	latestSecondsAfter: number, -- 40
	latestSessionSeconds: number, -- 130 (lancée à 2:10 au plus tard : fin avant 3:00 avec 3 s de maintien + 44 s)
}

export type NewStartStep = {
	id: NewStartStepId,
	kind: NewStartStepKind,
	pad: PadId?, -- Pad et Grant
	spot: NewStartSpotId,
	plannedSeconds: number, -- heure prévue (simulation) : contrôles et analytics, jamais une condition de jeu
	windowSeconds: { number }, -- { au plus tôt, au plus tard } acceptés par les contrôles de la simulation
	trigger: CinematicTrigger?, -- étape Cinematic seulement
}

-- Avancement VU PAR LE SERVEUR, déduit de ce qui est déjà sauvegardé (plaques achetées, « déjà vu » de la cinématique) :
-- aucune nouvelle clé de sauvegarde. Réplication proposée (lot 4) : attribut Player « NewStartStep » (NewStartStepId de
-- l'étape en cours, absent quand le début est fini).
export type NewStartProgress = {
	step: NewStartStepId,
	finished: boolean, -- vrai dès LiftOpen accordé
	servedSinceCafe: number, -- clients encaissés depuis CafeRepair (déclencheur)
}

-- ===== 3. Arche (DEC-139 : belle dès le début, case 9 -> case 10 de la planche 214) et navette (planche 224) =====

-- Lignes de Upgrades.WelcomeSign (3 × 20 pastilles, mêmes clés de sauvegarde).
export type ArchLine = "Ads" | "Transport" | "Partners"

-- Couches d'habillage ajoutées par les niveaux (cumulatives). "Case9" = l'arche du départ (charpente bois, toit,
-- piliers en pierre, enseigne sculptée, lanternes éteintes) ; "NightGlow" = ambiance de nuit de la case 10.
export type ArchLayer =
	"Case9"
	| "PillarLanterns"
	| "Poster"
	| "Speaker"
	| "PotFirs"
	| "FamilySign"
	| "Garlands"
	| "StopShelter"
	| "LitSign"
	| "DecoratedFirs"
	| "PartnerFlags"
	| "NightGlow"

-- Navette de l'arrêt (planche 224 : livrée crème et rouge, sans texte ni marque), qui grandit avec l'arche. RackTrain
-- reste dans le contrat (modèle importé) mais n'est plus utilisé : plus de train devant l'arche (créateur, 2026-12-12).
export type ShuttleSize = "Minibus" | "Coach" | "RackTrain"

-- Seuil d'une taille de navette : `size` dès que le niveau visible de l'arche atteint `fromLevel`.
export type ShuttleStep = {
	size: ShuttleSize,
	fromLevel: number, -- 0, 4, 9 (provisoire)
	asset: string, -- chemin du modèle (dossier de modèles ; l'Art le fournit, import après le « oui » du créateur)
	fallback: { string }?, -- lot 1 : véhicules existants essayés si `asset` n'est pas importé (dans l'ordre)
	seats: number, -- skieurs visibles qui descendent au plus par passage (affichage ; le surplus arrive à pied)
}

-- Mouvement d'une couche ; « réduire les mouvements » : toujours l'état fixe (lumière allumée, sans scintillement).
export type ArchMotion = "None" | "Flicker" | "Twinkle" | "Sway"

-- Un niveau de l'arche = une plaque « Venir » d'aujourd'hui (même prix, même gain) = une pastille d'une ligne.
-- Règle d'affichage (client) : la couche d'un niveau est visible si la ligne `line` a au moins `step` pastilles
-- (robuste si la fiche laisse acheter les lignes dans un autre ordre) ; le niveau AFFICHÉ = min(10, pastilles achetées).
export type ArchLookStep = {
	level: number, -- 1 à 10
	pad: PadId, -- "Welcome1" à "Welcome10"
	line: ArchLine,
	step: number, -- rang de la pastille dans sa ligne (1..20)
	adds: { ArchLayer }, -- couches ajoutées
	motion: ArchMotion,
	lights: number, -- lumières ajoutées (PointLight / SurfaceLight), comptées dans maxLights
}

export type ArchLookSpec = {
	base: { ArchLayer }, -- { "Case9" } : belle dès le début (DEC-139 ; la planche 213 abîmée est abandonnée)
	levels: { ArchLookStep }, -- 10 niveaux, dans l'ordre Welcome1 à Welcome10
	shuttle: { ShuttleStep }, -- 3 paliers, fromLevel croissant, la 1re à 0
	maxLights: number, -- budget de lumières de l'arche (PS5 et mobile, Art Bible §55.3)
	villageFromStep: number, -- 11 : les pastilles 11 à 60 font pousser le village (lot 5), pas l'arche
}

-- Lot 2 : modèle de l'Art de l'arche (MET_Landmark_WelcomeArch_B, fiche docs/reports/import-debut-arche-2026-12-11.md).
-- Une couche = les MeshParts « <partPrefix><Couche>_<Clé> » (cachées par la finition, Transparency 1), sauf
-- PillarLanterns (vitres `<partPrefix>Glass`, éteintes) et NightGlow (aucune pièce : halo et neige du code). La couche
-- StopShelter est la couche « Decor » de l'abri de l'arrêt (shelterDecorPrefix). Repères : Attachments sous `Markers`.
export type ArchModelSpec = {
	asset: string, -- "Landmarks/MET_Landmark_WelcomeArch_B"
	layersAttribute: string, -- "MET_Layers" (« niveau:couche,couche;… »), recopié sur le Model du jeu par le serveur
	partPrefix: string, -- "MET_Landmark_WelcomeArch_B_"
	glassPart: string, -- vitres des lanternes (couche PillarLanterns)
	familySignCollider: string, -- "Opt_FamilySign" : solide seulement quand le panneau est montré (serveur)
	shelterDecorPrefix: string, -- "MET_Place_ShuttleShelter_A_Decor_"
	growSeconds: number, -- fondu d'une couche à l'achat (scène de croissance, ~2 s ; fixe en « réduire les mouvements »)
}

-- Lumière d'une couche : repère du modèle (ou de l'abri), genre, portée, éclat.
export type ArchLight = {
	layer: ArchLayer,
	marker: string,
	kind: "Point" | "Spot",
	range: number,
	brightness: number,
	inShelter: boolean?, -- repère de l'abri (couche StopShelter)
}

-- Lot 2 : décor FIXE de la place et du quai (posé par le SERVEUR dans Station/NewStartPlaza, vu de tous) : modèle de
-- l'Art, centre (m), cran ; `onMarker` : posé au repère d'un autre décor (l'abri sur le repère `Shelter` du quai).
export type PlaceDecor = {
	id: string,
	asset: string,
	at: Vector2,
	rot: number,
	onMarker: { decor: string, marker: string }?,
	lampKind: boolean?, -- genre "Lamp" (LightingController : ampoules sombres le jour, lumières au budget de la vallée)
	light: { marker: string, range: number, brightness: number }?, -- lumière ajoutée (éteinte, budget)
	-- Pièces du modèle CACHÉES (Transparency 1, sans collision ni requête ; rien n'est détruit), par nom exact.
	hiddenParts: { string }?,
}

-- Lot 11 : chalet dans l'arbre (MET_TreeChalet_*, fiche docs/reports/import-chalet-arbre-2026-12-11.md), nouveau
-- début seulement. Les identifiants de site (Treehouse_A/B/C, sauvegardés) gardent leur rang ; seules leurs
-- coordonnées et leur emprise (47 × 47 studs) changent. `offered` : sites proposés à l'achat (B en réserve : un profil
-- qui l'a déjà le garde).
export type TreeSite = { id: string, x: number, z: number, rot: number, model: "A" | "B" }

export type GroveSpec = {
	clearRadiusStuds: number, -- disque sans sapin de la carte autour du pivot
	ring: { Vector2 }, -- sapins de la couronne : décalages (studs) dans le repère du chalet (façade -Z)
	ringAssets: { string },
	pathLengthStuds: number, -- chemin de neige tassée depuis StairBottom, vers la façade
	pathWidthStuds: number,
	lanternAsset: string, -- lanterne sur poteau (début et milieu du chemin)
}

export type TreeChaletSpec = {
	sites: { TreeSite }, -- rang = site sauvegardé (1 = A, 2 = B, 3 = C)
	offered: { number },
	sizeStuds: Vector2, -- emprise (47 × 47)
	variant: "Light" | "Dark", -- étape 2 (Cabin_Light par défaut, planche 217)
	grove: GroveSpec,
}

-- Lot 4 : emplacement AJOUTÉ par le nouveau début (Rental_N, Shop_N), mètres du repère local ; `size` en studs (L le long
-- de la façade × P), `rot` = cran. Identifiant SAUVEGARDÉ (champ `spot` d'un bâtiment) : ne jamais le renommer.
-- `plaqueAhead` (test PS5 du 2026-12-14, buvette) : plaque d'achat SORTIE de l'emprise, posée devant la façade, son bord
-- à `plaqueAhead` mètres de la façade (le modèle de l'Art remplit l'emprise : la plaque habituelle, 4 studs en retrait
-- de la façade, se retrouvait sous le comptoir, « derrière le stand »). nil : règle du gabarit.
export type ExtraEmplacement = {
	id: string,
	family: string,
	at: Vector2,
	rot: number,
	size: Vector2,
	plaqueAhead: number?,
}

-- Lot 4 : modèle propre à un emplacement ajouté (buvette de la place : MET_Place_Buvette_A pour le genre MulledWineStand).
export type SpotModel = { kind: string, asset: string }

-- État calculé par le client (ArchController, lot 2) à partir des pastilles sauvegardées de WelcomeSign.
export type ArchState = {
	visibleLevel: number, -- 0 à 10
	layers: { [ArchLayer]: boolean },
	shuttle: ShuttleSize,
	totalSteps: number, -- pastilles achetées sur les 3 lignes (0..60)
	nextPad: PadId?, -- prochaine pastille proposée par la fiche (nil au-delà de Welcome10)
}

-- ===== 4. « Plaque = poser l'objet, puis flèche » (lot 3 ; planche 225) =====

-- Présentation d'une plaque de la voie Work dans le nouveau début : au sol seulement si elle POSE un objet ou embauche
-- (Build, Hire, Notebook, plus Welcome1) ; les pastilles (Step, LevelUp, Renfort) deviennent des suggestions sur
-- l'objet. Mêmes identifiants, même prix, même chemin serveur (UpgradeService : portée, ordre, fonds revérifiés).
export type PadPresentation = "Ground" | "Hint"

-- Flèche d'amélioration au-dessus de l'objet (planche 225) :
--   "Normal" : une amélioration abordable existe (flèche verte fixe) ;
--   "Pulse"  : c'est l'amélioration CONSEILLÉE (une seule dans le monde à la fois) : la flèche pulse et l'objet a un
--              contour lumineux (Highlight) ; « réduire les mouvements » : pas de pulsation, contour fixe ;
--   "Grey"   : la prochaine amélioration est trop chère (flèche grise, sans contour).
export type UpgradeHintState = "Normal" | "Pulse" | "Grey"

-- Suggestion calculée par le SERVEUR (prochaine pastille de l'objet dans l'ordre de la voie) et répliquée en attributs
-- du modèle de l'objet (lot 3) : HintPad, HintLine, HintStep, HintCents, HintState. Le client n'envoie que l'intention
-- d'acheter la pastille affichée ; le serveur revérifie tout.
export type UpgradeHint = {
	target: Refonte.UpgradeTargetKind, -- "WelcomeSign" (arche), "Cafe", "Counter", "Rental", "TBar"…
	objectKey: string, -- clé du champ `upgrades` ("o" .. id, ou clé fixe de l'objet)
	pad: PadId?, -- plaque d'origine remplacée (même prix), nil pour une pastille hors voie Work
	line: string,
	step: number, -- rang de la pastille proposée (1..)
	cents: number, -- prix (unités stockées), lu dans la Config par le serveur
	anchor: Vector2, -- pied de l'objet (m) ; la flèche flotte au-dessus du toit
	state: UpgradeHintState,
}

-- Pastille de notification (planche 225 : rouge, chiffre blanc) sur un bouton du HUD ou une fiche : 0 = cachée,
-- 1 à 9 = le chiffre, plus de 9 = « 9+ ».
export type NotificationBadge = { count: number, text: string }

-- ===== 5. Effets « +N » (lot 3 ; planche 225, style carnet) =====

-- "SkiersPerMinute" : « +N skieurs/min » (icône skieur) à l'achat d'une pastille d'arrivées ;
-- "Beauty" : « +N beauté » (icône étincelle) ;
-- "Visitor" : « +1 » qui saute sur le compteur de visiteurs à chaque arrivée vue.
export type GainKind = "SkiersPerMinute" | "Beauty" | "Visitor"

-- Où l'effet s'envole : compteur de visiteurs, jauge de beauté, ou reste dans le monde au-dessus de l'objet.
export type GainTarget = "VisitorCounter" | "Beauty" | "World"

export type GainEffect = {
	kind: GainKind,
	amount: number, -- > 0, différence AVANT / APRÈS calculée par le serveur (jamais par le client)
	decimals: number, -- 0 ou 1 (affichage : « +1,5 skieur/min »)
	from: Vector2?, -- objet acheté (m) ; nil = centre de l'écran
	to: GainTarget,
	pad: PadId?, -- plaque ou pastille à l'origine
}

-- Paquet envoyé avec l'événement de progression existant (Types/ClientContract.ProgressEvent, lot 3) : aucune Remote
-- nouvelle. Le client joue les effets dans l'ordre, au plus 3 à la fois (le reste fusionne en un seul « +N »).
export type GainBurst = { effects: { GainEffect } }

-- ===== Listes du contrat (identifiants seulement ; aucune valeur de jeu) =====

local STEP_ORDER: { NewStartStepId } =
	{ "Arrive", "OpenSlope", "Welcome1", "CafeRepair", "Counter", "Cinematic", "LiftOpen" }
local ARCH_LINES: { ArchLine } = { "Ads", "Transport", "Partners" }
local SHUTTLE_SIZES: { ShuttleSize } = { "Minibus", "Coach", "RackTrain" }
local HINT_STATES: { UpgradeHintState } = { "Normal", "Pulse", "Grey" }
local GAIN_KINDS: { GainKind } = { "SkiersPerMinute", "Beauty", "Visitor" }

return table.freeze({
	StepOrder = table.freeze(STEP_ORDER),
	ArchLines = table.freeze(ARCH_LINES),
	ShuttleSizes = table.freeze(SHUTTLE_SIZES),
	HintStates = table.freeze(HINT_STATES),
	GainKinds = table.freeze(GAIN_KINDS),
	ArchMaxVisibleLevel = 10, -- 10 niveaux = Welcome1 à Welcome10 (DEC-137 point 4)
	BadgeMax = 9, -- au-delà : « 9+ » (DEC-137 point 7)
})
