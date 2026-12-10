--!strict
-- SkillVisuals : objet visible de chaque compétence du lot 1 de l'arbre v2 (DEC-074 : « que chaque achat se voie » ; ARBRE_COMPETENCES_XP v2 §2.3, §7.1 point 5) : modèle de l'Art ou décor existant réutilisé, emplacement, orientation, mouvement, forme provisoire. Propriétaire : lead-luau-developer.
-- Lu par Services/SkillVisualService (serveur : pose), Controllers/SkillVisualController (client : mouvements, lumières,
-- arrivée des véhicules) et Utilities/SkillVisualRules (règles pures : places, emprises ; tests/unit/SkillVisuals.spec).
--
-- 2026-12-09 (import c554a02, docs/reports/import-arbre-lot1-2026-12-09.md) :
-- - `model` : identifiant STABLE de l'objet (MET_Skill_*, attribut SkillModel lu par l'ui-ux) ; jamais renommé.
-- - `asset` : modèle posé, "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets : les 14 modèles de l'arbre
--   (`Tree/MET_Tree_*`, table explicite ci-dessous) ou un décor DÉJÀ importé (§7.1 : « le reste réutilise les décors
--   existants » ; kit phase 3, P9). nil ou absent du jeu -> forme provisoire en Parts (bois, pierre grise, neige ; DEC-077).
-- - Convention de l'Art : pivot au sol au centre de l'emprise, avant = LookVector (-Z local), MeshParts sans collision.
--
-- Emplacements (MÈTRES ; `rot` = cran de 15° ajouté à l'orientation de base, sens de CFrame.Angles(0, +, 0)) :
-- - "Fixed" : point (x, z) du repère local de la vallée (comme Config/ValleyTemplate) ; base = avant vers -Z.
-- - "LiftBottom" : au pied de CHAQUE remontée posée ; `x` = écart sur le côté (+ = côté `side` = (-dir.Y, dir.X), dir =
--   vers le haut de la ligne), `z` = écart le long de la ligne (négatif = derrière la gare du bas, côté file) ; base =
--   avant vers le haut de la ligne. rot 6 = tourné vers -side, rot 18 = vers +side.
-- - "LiftRoof" : sur le toit de la gare du bas de chaque remontée (hauteur selon le genre : RoofStuds).
-- - "SlopeAt" : le long de la PREMIÈRE piste valide du joueur (sinon le tracé conseillé, ValleyTemplate.GuideSlope),
--   `z` = mètres depuis le haut (bornés à la longueur ; négatif = au-dessus du départ), `x` = écart sur le côté
--   (+ = side de la descente : à l'est sur la piste d'Émile) ; base = avant vers l'aval. rot 6 / 18 comme ci-dessus.
-- - "SlopeLine" : le long de chaque piste valide, tous les `spacing` mètres (le 1er à spacing / 2), à `x` mètres du
--   tracé (au plus Limits.SlopeLineMax objets par station).
-- Les emplacements ne touchent ni plaques, ni emprises, ni allées, ni files, ni couloirs de remontée : contrôlé par
-- tests/unit/SkillVisuals.spec (gabarit, téléski conseillé, télésiège d'Émile, tracé conseillé ; tailles des fiches).
-- `onto` : seul obstacle que l'objet peut toucher (abri AU-DESSUS de la file, saisonnier DANS la cabane du guichet).
--
-- Lumières (relecture QA M2, décision du Studio Director) : AUCUNE PointLight ni SpotLight ; Neon seulement (pièces
-- `_Light`, `_Lamp_Light`, `_Beacon_Orange`, `_Garland_Light`, pièces « Glow » des formes provisoires), posé par le
-- client. `lit` : "Night" (allumé la nuit), "Lever" (pendant l'Heure de pointe).
-- Mouvements (client, `motion`) : "Lever" (levier qui bascule autour de LeverPivot + gyrophare), "Beacon" (gyrophare
-- qui tourne), "Bell" (cloche qui oscille autour de BellPivot), "Cannon" (tête et hélice), "Vehicle" (arrivée animée
-- jusqu'à sa place, skieurs à Door_1 ; `vehicle` = véhicule du groupe, Types/Refonte.GroupVehicle).
-- Lot 2 (docs/reports/import-arbre-lot2-2026-12-09.md, 28 modèles `Tree/MET_Tree_*`) : "Drawer" (tiroir de la caisse
-- rentré puis ressorti vite le long de DrawerSlide), "Wheel" (volant du moteur autour de WheelAxis), "Stamp" (tampon
-- levé puis frappé le long de StampPivot), "Drum" (tambour du treuil autour de DrumAxis), "Flash" (éclair du flash de
-- l'appareil photo, Neon un instant). Particules légères du client sur les repères Smoke_*, Steam_*, Shine_* et notes de
-- musique sur Notes (coupées loin du joueur). `attach` : 2e modèle soudé (figurant P9 sur le repère Stand, plateau du
-- serveur) ; `look` : figurant P9 À PIED (skis et bâtons retirés, abaissé de SoleHeight) et recoloré ; `ground` : effet
-- au sol aligné sur la normale du relief (neige tassée, traces du matin, bosses).

local Refonte = require(script.Parent.Parent.Types.Refonte)

export type Anchor = "Fixed" | "LiftBottom" | "LiftRoof" | "SlopeAt" | "SlopeLine"
export type Shape =
	"Bench"
	| "Sign"
	| "Vehicle"
	| "Bus"
	| "Crate"
	| "Post"
	| "Person"
	| "Kiosk"
	| "Shelter"
	| "Fence"
	| "Table"
	| "Cannon"
	| "Lamp"
	| "Lever"
	| "Beacon"
	| "Mound"
export type Lit = "Night" | "Lever"
export type Motion =
	"Lever"
	| "Beacon"
	| "Bell"
	| "Cannon"
	| "Vehicle"
	| "Drawer"
	| "Wheel"
	| "Stamp"
	| "Drum"
	| "Flash"

-- Figurant P9 à pied (veste `Jacket`, couvre-chef `Helmet` ou `Beanie`) : couleurs posées à la pose (nil = celle du modèle).
export type Look = { coat: Color3?, hat: Color3? }

-- 2e modèle soudé à l'objet : pivot posé sur le repère `marker` du modèle principal (Attachment sous `Markers`) s'il
-- existe, sinon en `at` (studs, repère du pivot ; aussi l'emprise des tests). Seulement avec le modèle de l'Art
-- (jamais sur une forme provisoire) ; absent du jeu -> rien.
export type Attach = { asset: string, marker: string?, at: Vector3 }

export type Visual = {
	model: string, -- identifiant stable (MET_Skill_*), attribut SkillModel
	asset: string?, -- "<Dossier>/<Nom>" sous MET_Assets ; nil = forme provisoire seulement (trou à combler par l'Art)
	anchor: Anchor,
	x: number, -- mètres (voir l'en-tête)
	z: number,
	rot: number, -- cran de 15° ajouté à l'orientation de base
	shape: Shape, -- forme provisoire (modèle absent du jeu)
	lit: Lit?,
	motion: Motion?,
	vehicle: Refonte.GroupVehicle?, -- "Vehicle" : véhicule du groupe qui l'anime
	spacing: number?, -- "SlopeLine" : mètres entre deux objets
	pole: number?, -- studs : poteau de bois sous l'objet (gyrophare de la dameuse)
	onto: string?, -- obstacle que l'objet peut toucher (tests)
	attach: Attach?, -- 2e modèle soudé (figurant, plateau)
	look: Look?, -- figurants P9 de l'objet (modèle principal ou `attach`) à pied et recolorés
	ground: boolean?, -- effet au sol : aligné sur la normale du relief (pose du serveur)
	-- 2026-12-10 (palier 1 « bois », DEC-077) : modèles essayés AVANT `asset` (premier importé posé) ; même contrat de
	-- pièces et de repères que `asset`. Absents de MET_Assets : `asset`, puis la forme provisoire (rien ne casse).
	prefer: { string }?,
}

-- Pièce d'une forme provisoire (mètres ; `at` = centre de la pièce, pied au sol en y = 0) ; `glow` : pièce Neon.
export type Piece = { size: Vector3, at: Vector3, tone: string, glow: boolean? }

export type ParkingConfig = {
	LaneZ: number, -- m : voie d'arrivée des véhicules (le long du bas de la station, au nord du village)
	StartX: number, -- m : départ (derrière l'école et l'hôtel, côté ouest), apparition en fondu
	TurnRadius: number, -- m : virage de la voie vers la place (avant vers +Z)
	SpeedMetersPerSecond: number, -- vitesse sur la voie
	FadeSeconds: number, -- fondu d'apparition au départ
	SkiersShown: number, -- skieurs montrés qui descendent à Door_1 (DEC-073 : environ 10, figurants courts)
	SkierStepStuds: number, -- pas de côté depuis Door_1 (vers l'extérieur du véhicule) avant de tourner
	SkierWalkStuds: number, -- marche ensuite vers l'AVANT du véhicule (vers la station), le long de son flanc
	DoorClearStuds: number, -- espace libre exigé au-delà de cette marche (tests : aucun véhicule dans le couloir)
}

local function v(
	model: string,
	asset: string?,
	anchor: Anchor,
	x: number,
	z: number,
	rot: number,
	shape: Shape,
	extra: {
		lit: Lit?,
		motion: Motion?,
		vehicle: Refonte.GroupVehicle?,
		spacing: number?,
		pole: number?,
		onto: string?,
		attach: Attach?,
		look: Look?,
		ground: boolean?,
		prefer: { string }?,
	}?
): Visual
	return {
		model = model,
		asset = asset,
		anchor = anchor,
		x = x,
		z = z,
		rot = rot,
		shape = shape,
		lit = if extra then extra.lit else nil,
		motion = if extra then extra.motion else nil,
		vehicle = if extra then extra.vehicle else nil,
		spacing = if extra then extra.spacing else nil,
		pole = if extra then extra.pole else nil,
		onto = if extra then extra.onto else nil,
		attach = if extra and extra.attach then table.freeze(extra.attach) else nil,
		look = if extra and extra.look then table.freeze(extra.look) else nil,
		ground = if extra then extra.ground else nil,
		prefer = if extra and extra.prefer then table.freeze(extra.prefer) else nil,
	}
end

local F: Anchor = "Fixed"
local L: Anchor = "LiftBottom"
local S: Anchor = "SlopeAt"

-- ===== Les 14 modèles de l'arbre (import c554a02) : table explicite, AUCUN renommage =====
local TREE = table.freeze({
	MET_Skill_ACCSB_CarRougeEmile = "Tree/MET_Tree_EmileBus",
	MET_Skill_ACCSA_AutocarBleu = "Tree/MET_Tree_Coach",
	MET_Skill_ACC12_BusJauneGare = "Tree/MET_Tree_ShuttleBus",
	MET_Skill_ACC03_MinibusClub = "Tree/MET_Tree_Minibus",
	MET_Skill_REMSB_LevierRouge = "Tree/MET_Tree_RushLever",
	MET_Skill_REMSB_Gyrophare = "Tree/MET_Tree_Beacon",
	MET_Skill_PISSB_LampadairePiste = "Tree/MET_Tree_PisteLamp",
	MET_Skill_ACCSB_ClocheGuichet = "Tree/MET_Tree_CounterBell",
	MET_Skill_ACC09_KiosqueTourisme = "Tree/MET_Tree_TouristKiosk",
	MET_Skill_ACC10_BornesForfaits = "Tree/MET_Tree_TicketKiosks",
	MET_Skill_SERSA_ArdoisePlat = "Tree/MET_Tree_DishBoard",
	MET_Skill_SER09_ChaudronVinChaud = "Tree/MET_Tree_MulledCauldron",
	MET_Skill_PISSA_CanonCulture = "Tree/MET_Tree_SnowCannon",
	MET_Skill_PIS09_TableOrientation = "Tree/MET_Tree_ViewTable",
	-- Même modèle, autres compétences (fiche : « PIS-06 ◆ / PIS-12 ◆ / PIS-SA ★ canons à neige ») :
	MET_Skill_PIS06_CanonsAppoint = "Tree/MET_Tree_SnowCannon",
	MET_Skill_PIS12_CanonsCrete = "Tree/MET_Tree_SnowCannon",
	MET_Skill_PIS03_GyrophareDameuse = "Tree/MET_Tree_Beacon",
	-- Lot 2 (docs/reports/import-arbre-lot2-2026-12-09.md, table « Emplacements -> modèles ») : le 28e modèle,
	-- MET_Tree_WaiterTray, est le plateau soudé au serveur (SER_SB, `attach`).
	MET_Skill_ACC04_CaissePieces = "Tree/MET_Tree_CashRegister",
	MET_Skill_ACC05_ThermosThe = "Tree/MET_Tree_TeaThermos",
	MET_Skill_ACC08_PresentoirForfaits = "Tree/MET_Tree_PassDisplay",
	MET_Skill_REM01_PerchesRepeintes = "Tree/MET_Tree_PaintedPoles",
	MET_Skill_REM02_HautParleur = "Tree/MET_Tree_Loudspeaker",
	MET_Skill_REM04_BidonHuile = "Tree/MET_Tree_OilDrum",
	MET_Skill_REM05_AbriFile = "Tree/MET_Tree_QueueShelter",
	MET_Skill_REM06_MoteurRevise = "Tree/MET_Tree_LiftMotor",
	MET_Skill_REM07_TechnicienPylone = "Tree/MET_Tree_ServicePlatform",
	MET_Skill_REM08_PlansEmile = "Tree/MET_Tree_EmilePlans",
	MET_Skill_REM09_EcranCommande = "Tree/MET_Tree_ControlDesk",
	MET_Skill_REM10_CoussinsRouges = "Tree/MET_Tree_RedCushions",
	MET_Skill_REM11_CaissesPieces = "Tree/MET_Tree_PartsCrates",
	MET_Skill_REM13_ChemineeGare = "Tree/MET_Tree_StoveChimney",
	MET_Skill_SER01_VapeurTasses = "Tree/MET_Tree_CocoaTable",
	MET_Skill_SER04_Crepiere = "Tree/MET_Tree_CrepeStand",
	MET_Skill_SER05_CasiersRanges = "Tree/MET_Tree_Lockers",
	MET_Skill_SER06_Photographe = "Tree/MET_Tree_PhotoTripod",
	MET_Skill_SER07_CamionLivraison = "Tree/MET_Tree_DeliveryTruck",
	MET_Skill_SER08_EtagereCasques = "Tree/MET_Tree_HelmetShelf",
	MET_Skill_SER11_TamponRemise = "Tree/MET_Tree_StampDesk",
	MET_Skill_SER13_CarnetEmile = "Tree/MET_Tree_EmileNotebook",
	MET_Skill_PIS02_NeigeTassee = "Tree/MET_Tree_PackedSnow",
	MET_Skill_PIS07_EchappementDameuse = "Tree/MET_Tree_EngineHeater",
	MET_Skill_PIS10_TracesMatin = "Tree/MET_Tree_GroomTracks",
	MET_Skill_PIS11_TreuilDameuse = "Tree/MET_Tree_GroomerWinch",
	MET_Skill_PIS13_ChampBosses = "Tree/MET_Tree_Moguls",
})

-- Décors déjà importés, réutilisés (kit phase 3 : tools/studio/ImportManifest.luau ; P9 : Characters).
local BENCH = "Decor/MET_Decor_Bench_A"
local BOLLARD = "Decor/MET_Decor_BollardLight_A"
local LAMP = "Decor/MET_Decor_Lamp_A"
local PARASOL = "Decor/MET_Decor_Parasol_A"
local SKI_RACK = "Decor/MET_Decor_SkiRack_A"
local WOODPILE = "Decor/MET_Decor_Woodpile_A"
local SAFETY_NET = "Decor/MET_Decor_SafetyNet_A"
local DIRECTIONS = "Signage/MET_Sign_Directions_A"
local SIGN_BLUE = "Signage/MET_Sign_Piste_Blue"
local PENNANT = "Signage/MET_Sign_Pennant_A"
local MARKER = "Signage/MET_Sign_Marker_A"
local STAKES = "Signage/MET_Sign_Stakes_A"
local QUEUE_BARRIER = "Lift/MET_Lift_QueueBarrier_A"
local PATROL_HUT = "Buildings/MET_Building_PatrolHut_A"
-- 2026-12-10 : canon du palier 1 « bois » (DEC-077, fiche import-palier1-bois) : même contrat que MET_Tree_SnowCannon
-- (Head, Fan, HeadPivot, FanAxis, Nozzle) ; posé au 1er rang des canons (PIS-06), repli sur le canon de l'arbre.
local CANNON_LOOK1 = "Equipment/MET_Equip_SnowCannon_A_Look1"
local PISTEUR = "Characters/MET_NPC_Expert_A" -- visiteur « expert » (veste coque) : pisteur en attendant les PNJ DEC-073
-- Lot 2 : personnel joué par les figurants P9 (fiche import-arbre-lot2, « PNJ proposés »), à pied (`look`).
local TOURIST = "Characters/MET_NPC_Tourist_A"
local WAITER_TRAY = "Tree/MET_Tree_WaiterTray"
local RED = Color3.fromHex("C8282E") -- rouge station (palette)
local CREAM = Color3.fromHex("EDE3CF")
local NIGHT_BLUE = Color3.fromHex("2B3A55")

local function tree(model: string): string
	return (TREE :: any)[model]
end

local VISUALS: { [string]: { Visual } } = {
	-- ===== Accueil : guichet (20 ; -60), file vers -Z en x = 20, plaques à droite (x 22,5 à 33,7) ; parking au sud-ouest
	-- (places avant vers +Z, arrière à z = -110 ; voie d'arrivée z = -118) =====
	ACC_01 = {
		v("MET_Skill_ACC01_BancLanterne", BENCH, F, 17.2, -68.5, 18, "Bench"),
		v("MET_Skill_ACC01_Lanterne", BOLLARD, F, 17.4, -71.2, 0, "Post", { lit = "Night" }),
	},
	ACC_02 = { v("MET_Skill_ACC02_AffichesCol", DIRECTIONS, F, -20.1, -99.9, 22, "Sign") },
	ACC_03 = {
		v("MET_Skill_ACC03_MinibusClub", tree("MET_Skill_ACC03_MinibusClub"), F, -60.5, -106.2, 12, "Vehicle", {
			motion = "Vehicle",
			vehicle = "ClubShuttle",
		}),
	},
	ACC_04 = {
		v("MET_Skill_ACC04_CaissePieces", tree("MET_Skill_ACC04_CaissePieces"), F, 23.8, -58.0, 0, "Crate", {
			motion = "Drawer",
		}),
	},
	ACC_05 = { v("MET_Skill_ACC05_ThermosThe", tree("MET_Skill_ACC05_ThermosThe"), F, 17.4, -66.0, 0, "Post") },
	-- Saisonnier : figurant touriste à pied, doudoune rouge station, bonnet crème, derrière le comptoir à côté de Léa.
	ACC_06 = {
		v("MET_Skill_ACC06_Saisonnier", TOURIST, F, 21.3, -59.05, 0, "Person", {
			onto = "Counter",
			look = { coat = RED, hat = CREAM },
		}),
	},
	ACC_SA = {
		v("MET_Skill_ACCSA_AutocarBleu", tree("MET_Skill_ACCSA_AutocarBleu"), F, -53, -102, 12, "Bus", {
			motion = "Vehicle",
			vehicle = "WeekendBus",
		}),
	},
	ACC_07 = { v("MET_Skill_ACC07_PanneauxRoute", SIGN_BLUE, F, 1.6, -96.1, 10, "Sign") },
	ACC_08 = {
		v("MET_Skill_ACC08_PresentoirForfaits", tree("MET_Skill_ACC08_PresentoirForfaits"), F, 16.2, -58.0, 0, "Crate"),
	},
	-- 2026-12-09 : (-69 ; -104) -> (-60 ; -89). L'ancienne place était DANS l'annexe de l'hôtel niv. 2 sur Hotel_A
	-- (V1Look.HotelL2 : x -84,8 à -65,6, z -107,2 à -92,8) ; ici, devant le parking (façade vers les cars), hors des
	-- annexes de l'école et de l'hôtel.
	ACC_09 = { v("MET_Skill_ACC09_KiosqueTourisme", tree("MET_Skill_ACC09_KiosqueTourisme"), F, -60, -89, 0, "Kiosk") },
	ACC_10 = {
		v("MET_Skill_ACC10_BornesForfaits", tree("MET_Skill_ACC10_BornesForfaits"), F, 13.5, -60.5, 0, "Post", {
			lit = "Night",
		}),
	},
	ACC_11 = { v("MET_Skill_ACC11_DrapeauxLangues", PENNANT, F, 24.5, -61.2, 0, "Post") },
	ACC_12 = {
		v("MET_Skill_ACC12_BusJauneGare", tree("MET_Skill_ACC12_BusJauneGare"), F, -45.5, -103.2, 12, "Bus", {
			motion = "Vehicle",
			vehicle = "TrainShuttle",
		}),
	},
	ACC_13 = { v("MET_Skill_ACC13_DeuxiemeFile", QUEUE_BARRIER, F, 22.3, -70, 6, "Fence") },
	ACC_14 = { v("MET_Skill_ACC14_BancChauffe", BENCH, F, 17.2, -74, 18, "Bench") },
	ACC_SB = {
		-- Play du 2026-12-09 : x -38 -> -35,5. Porte (Door_1) côté -X, vers le bus jaune : le couloir des skieurs
		-- (SkierWalkStuds + DoorClearStuds = 13 studs depuis la porte) reste libre (tests/unit/SkillVisuals.spec) ; à
		-- 1,9 m de l'allée A1 (aucun chevauchement).
		v("MET_Skill_ACCSB_CarRougeEmile", tree("MET_Skill_ACCSB_CarRougeEmile"), F, -35.5, -103.6, 12, "Bus", {
			motion = "Vehicle",
			vehicle = "EmileBus",
		}),
		-- Potence vers la file (avant vers +X) ; l'invite « Sonner » (repère Prompt) tombe au bord de la file.
		v("MET_Skill_ACCSB_ClocheGuichet", tree("MET_Skill_ACCSB_ClocheGuichet"), F, 17.3, -63.5, 18, "Post", {
			motion = "Bell",
		}),
	},
	-- ===== Remontées (au pied de chaque remontée posée ; socle de la gare : 4,8 m téléski, 6,4 m télésiège ; file
	-- derrière la gare ; plaques du téléski à x local -7 à -15, z local -4) =====
	-- Lot 2 (emprises plus grandes que les formes provisoires) : REM_01 (-3,9 ; 1,5) -> (-4,1 ; 2,2), REM_02 (2,4 ; -7,5)
	-- -> (3,9 ; -6,2) tourné vers la file (il était SOUS l'abri de la file), REM_06 x -4,2 -> -4,6, REM_10 (-5,6 ; 2,6) ->
	-- (-5,4 ; 4,0), REM_13 (4,0 ; 2,2) -> (3,9 ; 2,2) dos à la gare (le poêle touchait le socle du télésiège, 6,4 m).
	REM_01 = {
		v("MET_Skill_REM01_PerchesRepeintes", tree("MET_Skill_REM01_PerchesRepeintes"), L, -4.1, 2.2, 0, "Post"),
	},
	REM_02 = { v("MET_Skill_REM02_HautParleur", tree("MET_Skill_REM02_HautParleur"), L, 3.9, -6.2, 6, "Post") },
	REM_03 = { v("MET_Skill_REM03_PisteurDepart", PISTEUR, L, -2.5, -4.6, 18, "Person") },
	REM_04 = { v("MET_Skill_REM04_BidonHuile", tree("MET_Skill_REM04_BidonHuile"), L, -4.2, -6.2, 0, "Crate") },
	-- Abri AU-DESSUS de la file (faîtage le long de la ligne) ; lanterne Neon la nuit.
	REM_05 = {
		v("MET_Skill_REM05_AbriFile", tree("MET_Skill_REM05_AbriFile"), L, 0, -9, 0, "Shelter", {
			onto = "LiftQueue",
			lit = "Night",
		}),
	},
	REM_06 = {
		v("MET_Skill_REM06_MoteurRevise", tree("MET_Skill_REM06_MoteurRevise"), L, -4.6, -1.0, 0, "Crate", {
			motion = "Wheel",
		}),
	},
	REM_SA = { v("MET_Skill_REMSA_PanneauFiles", DIRECTIONS, L, 5.5, -8.5, 6, "Sign") },
	-- Technicien : figurant expert à pied sur le plancher de la plateforme (repère Stand, regard vers la ligne).
	REM_07 = {
		v("MET_Skill_REM07_TechnicienPylone", tree("MET_Skill_REM07_TechnicienPylone"), L, 4.2, 10, 6, "Person", {
			attach = { asset = PISTEUR, marker = "Stand", at = Vector3.new(0, 6.9, -0.2) },
			look = {},
		}),
	},
	REM_08 = { v("MET_Skill_REM08_PlansEmile", tree("MET_Skill_REM08_PlansEmile"), L, 4.2, -1.0, 6, "Sign") },
	REM_09 = {
		v("MET_Skill_REM09_EcranCommande", tree("MET_Skill_REM09_EcranCommande"), L, -4.0, -2.4, 0, "Post", {
			lit = "Night",
		}),
	},
	REM_10 = { v("MET_Skill_REM10_CoussinsRouges", tree("MET_Skill_REM10_CoussinsRouges"), L, -5.4, 4.0, 0, "Crate") },
	REM_11 = { v("MET_Skill_REM11_CaissesPieces", tree("MET_Skill_REM11_CaissesPieces"), L, -5.6, 0.8, 0, "Crate") },
	REM_12 = { v("MET_Skill_REM12_CabaneMecaniciens", PATROL_HUT, L, -9, 4.5, 18, "Kiosk") },
	REM_13 = { v("MET_Skill_REM13_ChemineeGare", tree("MET_Skill_REM13_ChemineeGare"), L, 3.9, 2.2, 18, "Post") },
	REM_14 = { v("MET_Skill_REM14_RatelierPieces", SKI_RACK, L, -6.5, -8.5, 0, "Fence") },
	REM_SB = {
		v("MET_Skill_REMSB_LevierRouge", tree("MET_Skill_REMSB_LevierRouge"), L, 3.8, -4.2, 18, "Lever", {
			lit = "Lever",
			motion = "Lever",
		}),
		v("MET_Skill_REMSB_Gyrophare", tree("MET_Skill_REMSB_Gyrophare"), "LiftRoof", 0, 0, 0, "Beacon", {
			lit = "Lever",
			motion = "Beacon",
		}),
	},
	-- ===== Restauration (buvette 60 ; -70, façade -Z en z -73,2, file en x = 60 ; plaques x 63,4 à 74,6, z -78,4 à
	-- -75,2 ; coin détente z -62 ; location -5 ; -45, file en x = -5 ; boutique 0 ; -25) =====
	SER_01 = { v("MET_Skill_SER01_VapeurTasses", tree("MET_Skill_SER01_VapeurTasses"), F, 56.5, -74.2, 0, "Post") },
	SER_02 = { v("MET_Skill_SER02_RatelierSkis", SKI_RACK, F, -15, -52.5, 0, "Fence") },
	SER_03 = {
		v("MET_Skill_SER03_TerrasseParasols", PARASOL, F, 66, -82.5, 0, "Table"),
		v("MET_Skill_SER03_TerrasseParasols", PARASOL, F, 71, -82.5, 0, "Table"),
	},
	SER_04 = { v("MET_Skill_SER04_Crepiere", tree("MET_Skill_SER04_Crepiere"), F, 63.5, -74.2, 0, "Crate") },
	-- Lot 2 : x 4,5 -> 4,7 (casiers à 0,3 m de la boutique Shop_1).
	SER_05 = { v("MET_Skill_SER05_CasiersRanges", tree("MET_Skill_SER05_CasiersRanges"), F, 4.7, -23, 0, "Crate") },
	-- Photographe : figurant touriste à pied, doudoune bleu nuit, derrière l'appareil (repère Stand) ; flash qui éclaire.
	SER_06 = {
		v("MET_Skill_SER06_Photographe", tree("MET_Skill_SER06_Photographe"), F, -4.5, -23, 0, "Person", {
			motion = "Flash",
			attach = { asset = TOURIST, marker = "Stand", at = Vector3.new(0, 0, 1.7) },
			look = { coat = NIGHT_BLUE },
		}),
	},
	SER_SA = { v("MET_Skill_SERSA_ArdoisePlat", tree("MET_Skill_SERSA_ArdoisePlat"), F, 54, -74.5, 0, "Sign") },
	SER_07 = {
		v("MET_Skill_SER07_CamionLivraison", tree("MET_Skill_SER07_CamionLivraison"), F, 84, -72, 0, "Vehicle", {
			lit = "Night",
		}),
	},
	SER_08 = { v("MET_Skill_SER08_EtagereCasques", tree("MET_Skill_SER08_EtagereCasques"), F, -13, -49, 0, "Crate") },
	SER_09 = {
		v("MET_Skill_SER09_ChaudronVinChaud", tree("MET_Skill_SER09_ChaudronVinChaud"), F, 52, -79, 0, "Crate", {
			lit = "Night",
		}),
	},
	SER_10 = { v("MET_Skill_SER10_BancBraises", BENCH, F, 76.5, -82.5, 0, "Bench") },
	SER_11 = {
		v("MET_Skill_SER11_TamponRemise", tree("MET_Skill_SER11_TamponRemise"), F, 66.5, -73.9, 0, "Crate", {
			motion = "Stamp",
		}),
	},
	SER_12 = { v("MET_Skill_SER12_LanternesLuge", LAMP, F, 80.5, -62.5, 0, "Lamp", { lit = "Night" }) },
	SER_13 = {
		v("MET_Skill_SER13_CarnetEmile", tree("MET_Skill_SER13_CarnetEmile"), F, 66.3, -70.5, 0, "Crate", {
			lit = "Night",
		}),
	},
	SER_14 = { v("MET_Skill_SER14_PalettesCaisses", WOODPILE, F, 61, -64.5, 0, "Crate") },
	-- Serveur : figurant touriste à pied (doudoune crème, bonnet rouge), plateau soudé devant lui (repère Grip à 3,3
	-- studs du sol, 0,9 stud devant le pivot ; fiche : pas de bras séparés, plateau « à la taille »).
	SER_SB = {
		v("MET_Skill_SERSB_ServeurPlateau", TOURIST, F, 68.5, -81, 0, "Person", {
			attach = { asset = WAITER_TRAY, at = Vector3.new(0, 3.3, -0.9) },
			look = { coat = CREAM, hat = RED },
		}),
	},
	-- ===== Pistes (le long de la 1re piste : z = mètres depuis le haut ; lampadaires à l'ouest, x = -11, tous les 40 m
	-- depuis 20 m : les objets sont à 40, 80, 120... m, entre deux lampadaires) ; garage de la dameuse (-40 ; -40) =====
	PIS_01 = { v("MET_Skill_PIS01_JalonsOrange", MARKER, S, 10.5, 160, 6, "Post") },
	-- Lot 2 : effets au sol (avant = aval, alignés sur le relief) au BORD de la piste (la plaque de 4 × 6 m ne touche
	-- pas la piste verte) : PIS_02 (10,5 ; 120, cran 6) -> (12,5 ; 140, cran 0), loin du coude du tracé conseillé.
	PIS_02 = {
		v(
			"MET_Skill_PIS02_NeigeTassee",
			tree("MET_Skill_PIS02_NeigeTassee"),
			S,
			12.5,
			140,
			0,
			"Post",
			{ ground = true }
		),
	},
	PIS_03 = {
		v("MET_Skill_PIS03_GyrophareDameuse", tree("MET_Skill_PIS03_GyrophareDameuse"), F, -34, -35, 0, "Beacon", {
			lit = "Night",
			motion = "Beacon",
			pole = 6,
		}),
	},
	PIS_04 = { v("MET_Skill_PIS04_PanneauPistesDamees", DIRECTIONS, S, 12, 300, 6, "Sign") },
	PIS_05 = { v("MET_Skill_PIS05_FiletsRouges", SAFETY_NET, S, -10.5, 120, 18, "Fence") },
	PIS_06 = {
		v("MET_Skill_PIS06_CanonsAppoint", tree("MET_Skill_PIS06_CanonsAppoint"), S, -12.5, 80, 18, "Cannon", {
			motion = "Cannon",
			prefer = { CANNON_LOOK1 },
		}),
	},
	PIS_SA = {
		v("MET_Skill_PISSA_CanonCulture", tree("MET_Skill_PISSA_CanonCulture"), S, -12.5, 160, 18, "Cannon", {
			motion = "Cannon",
		}),
		v("MET_Skill_PISSA_CanonCulture", tree("MET_Skill_PISSA_CanonCulture"), S, 12, 240, 6, "Cannon", {
			motion = "Cannon",
		}),
	},
	-- Préchauffeur : gaine (avant) tournée vers la dameuse garée (+X) ; x -46,3 -> -46,6.
	PIS_07 = {
		v("MET_Skill_PIS07_EchappementDameuse", tree("MET_Skill_PIS07_EchappementDameuse"), F, -46.6, -40, 18, "Post"),
	},
	PIS_08 = { v("MET_Skill_PIS08_JalonsEcartes", STAKES, S, 10.5, 200, 6, "Post") },
	PIS_09 = { v("MET_Skill_PIS09_TableOrientation", tree("MET_Skill_PIS09_TableOrientation"), S, 0, -12, 0, "Table") },
	-- Traces du matin : (12 ; 80, cran 6) -> (12,5 ; 80, cran 0) : bande de 4 × 6,4 m le long de la pente.
	PIS_10 = {
		v(
			"MET_Skill_PIS10_TracesMatin",
			tree("MET_Skill_PIS10_TracesMatin"),
			S,
			12.5,
			80,
			0,
			"Mound",
			{ ground = true }
		),
	},
	PIS_11 = {
		v("MET_Skill_PIS11_TreuilDameuse", tree("MET_Skill_PIS11_TreuilDameuse"), F, -46.5, -44, 0, "Crate", {
			motion = "Drum",
		}),
	},
	PIS_12 = {
		v("MET_Skill_PIS12_CanonsCrete", tree("MET_Skill_PIS12_CanonsCrete"), S, 12, 40, 6, "Cannon", {
			motion = "Cannon",
		}),
	},
	PIS_13 = {
		-- Lot 2 : cran 18 -> 0 (rangées de bosses dans le sens de la pente, avant = aval).
		v(
			"MET_Skill_PIS13_ChampBosses",
			tree("MET_Skill_PIS13_ChampBosses"),
			S,
			-13,
			200,
			0,
			"Mound",
			{ ground = true }
		),
	},
	PIS_14 = { v("MET_Skill_PIS14_PisteurSecouriste", PISTEUR, S, -11.5, 280, 18, "Person") },
	PIS_SB = {
		v(
			"MET_Skill_PISSB_LampadairePiste",
			tree("MET_Skill_PISSB_LampadairePiste"),
			"SlopeLine",
			-11,
			0,
			18,
			"Lamp",
			{
				lit = "Night",
				spacing = 40,
			}
		),
	},
}

-- Tailles des modèles (studs, X × Y × Z, pivot au centre au sol) : fiches de l'Art (import-arbre-lot1, ImportManifest
-- du kit, fiche npc_expert). Emprises des contrôles (SkillVisualRules.Footprint).
local ASSET_SIZES: { [string]: Vector3 } = {
	["Tree/MET_Tree_EmileBus"] = Vector3.new(9.42, 12.75, 32),
	["Tree/MET_Tree_Coach"] = Vector3.new(10.22, 13.7, 40),
	["Tree/MET_Tree_ShuttleBus"] = Vector3.new(10.32, 11.4, 34),
	["Tree/MET_Tree_Minibus"] = Vector3.new(8.62, 10, 19.04),
	["Tree/MET_Tree_RushLever"] = Vector3.new(1.78, 7.23, 2.95),
	["Tree/MET_Tree_Beacon"] = Vector3.new(1, 1.74, 1),
	["Tree/MET_Tree_PisteLamp"] = Vector3.new(1.9, 17, 6.24),
	["Tree/MET_Tree_CounterBell"] = Vector3.new(1.4, 8.25, 5.62),
	["Tree/MET_Tree_TouristKiosk"] = Vector3.new(9.9, 18.6, 9.1),
	["Tree/MET_Tree_TicketKiosks"] = Vector3.new(5.5, 5.42, 1.74),
	["Tree/MET_Tree_DishBoard"] = Vector3.new(4.7, 7.85, 1.8),
	["Tree/MET_Tree_MulledCauldron"] = Vector3.new(8.4, 7.7, 5.2),
	["Tree/MET_Tree_SnowCannon"] = Vector3.new(7.26, 9.41, 7.49),
	[CANNON_LOOK1] = Vector3.new(5.6, 9.51, 7.47),
	["Tree/MET_Tree_ViewTable"] = Vector3.new(4.27, 4.46, 3.87),
	[BENCH] = Vector3.new(5.57, 2.95, 2.02),
	[BOLLARD] = Vector3.new(0.93, 3.07, 0.93),
	[LAMP] = Vector3.new(1.57, 12.21, 1.57),
	-- Parasol : emprise du PIED seulement (la toile, en hauteur, couvre la terrasse : Config/Buildings.Parasol).
	[PARASOL] = Vector3.new(3, 9.36, 3),
	[SKI_RACK] = Vector3.new(8.93, 5.94, 2.07),
	[WOODPILE] = Vector3.new(7.86, 5.25, 3.18),
	[SAFETY_NET] = Vector3.new(18.21, 7.68, 0.43),
	[DIRECTIONS] = Vector3.new(5.95, 9.36, 4.52),
	[SIGN_BLUE] = Vector3.new(2.07, 6.87, 0.41),
	[PENNANT] = Vector3.new(1.89, 5.59, 0.27),
	[MARKER] = Vector3.new(0.9, 5.96, 0.43),
	[STAKES] = Vector3.new(8.82, 4.43, 0.25),
	[QUEUE_BARRIER] = Vector3.new(8.29, 3.14, 1.14),
	[PATROL_HUT] = Vector3.new(14.14, 19.94, 12.9),
	[PISTEUR] = Vector3.new(2.6, 5.7, 5), -- skis compris (fiche npc_expert : 2,6 de large, skis ≈ 5 studs)
	-- Touriste : seulement À PIED ici (skis retirés, `look`) : 3,03 de large (Art Bible §P9), ≈ 2 studs de profondeur.
	[TOURIST] = Vector3.new(3.03, 5.69, 2),
	-- Lot 2 (fiche import-arbre-lot2-2026-12-09, « Synthèse »).
	["Tree/MET_Tree_CashRegister"] = Vector3.new(3.5, 5.1, 2.7),
	["Tree/MET_Tree_TeaThermos"] = Vector3.new(2, 4.98, 2),
	["Tree/MET_Tree_PassDisplay"] = Vector3.new(2.2, 5.4, 1.4),
	["Tree/MET_Tree_PaintedPoles"] = Vector3.new(3.6, 8.58, 2.18),
	["Tree/MET_Tree_Loudspeaker"] = Vector3.new(4.24, 9.18, 3.38),
	["Tree/MET_Tree_OilDrum"] = Vector3.new(3.6, 4.03, 3.2),
	["Tree/MET_Tree_QueueShelter"] = Vector3.new(14.99, 13.32, 10.6),
	["Tree/MET_Tree_LiftMotor"] = Vector3.new(5.9, 2.97, 4.13),
	["Tree/MET_Tree_ServicePlatform"] = Vector3.new(5.13, 9.4, 7.6),
	["Tree/MET_Tree_EmilePlans"] = Vector3.new(4.9, 7.2, 1.8),
	["Tree/MET_Tree_ControlDesk"] = Vector3.new(2.5, 5.41, 1.9),
	["Tree/MET_Tree_RedCushions"] = Vector3.new(4.12, 2.96, 3.2),
	["Tree/MET_Tree_PartsCrates"] = Vector3.new(4.72, 2.76, 3.4),
	["Tree/MET_Tree_StoveChimney"] = Vector3.new(5.42, 13.04, 2.1),
	["Tree/MET_Tree_CocoaTable"] = Vector3.new(2.7, 3.98, 2.7),
	["Tree/MET_Tree_CrepeStand"] = Vector3.new(6, 9.05, 3.58),
	["Tree/MET_Tree_Lockers"] = Vector3.new(5.9, 6.93, 2.55),
	["Tree/MET_Tree_PhotoTripod"] = Vector3.new(2.54, 6.55, 2.8),
	["Tree/MET_Tree_DeliveryTruck"] = Vector3.new(7.92, 7.4, 17.24),
	["Tree/MET_Tree_HelmetShelf"] = Vector3.new(6.3, 6.33, 2),
	["Tree/MET_Tree_StampDesk"] = Vector3.new(2.6, 4.11, 1.83),
	["Tree/MET_Tree_EmileNotebook"] = Vector3.new(3.29, 4.16, 1.83),
	[WAITER_TRAY] = Vector3.new(1.6, 0.49, 1.6),
	["Tree/MET_Tree_PackedSnow"] = Vector3.new(10.08, 0.09, 14.84),
	["Tree/MET_Tree_GroomTracks"] = Vector3.new(10, 0.32, 16),
	["Tree/MET_Tree_Moguls"] = Vector3.new(13.09, 1.1, 13.4),
	["Tree/MET_Tree_EngineHeater"] = Vector3.new(3.13, 5.78, 6),
	["Tree/MET_Tree_GroomerWinch"] = Vector3.new(4.13, 4.29, 5.7),
}

local function p(w: number, h: number, d: number, x: number, y: number, z: number, tone: string, glow: boolean?): Piece
	return { size = Vector3.new(w, h, d), at = Vector3.new(x, y, z), tone = tone, glow = glow }
end

-- Formes provisoires (mètres ; teintes : Wood, Dark, Stone, Snow ; DEC-077 : aucune couleur vive).
local SHAPES: { [string]: { Piece } } = {
	Bench = { p(2, 0.5, 0.6, 0, 0.45, 0, "Wood"), p(2, 0.6, 0.15, 0, 0.9, 0.3, "Dark") },
	Sign = { p(0.2, 2, 0.2, 0, 1, 0, "Dark"), p(1.6, 1, 0.15, 0, 2, 0, "Wood") },
	Vehicle = { p(2.2, 2, 5, 0, 1.2, 0, "Wood"), p(2.2, 0.8, 1.6, 0, 2.6, -1.6, "Dark") },
	Bus = { p(2.6, 3, 8, 0, 1.7, 0, "Wood"), p(2.6, 0.3, 8, 0, 3.35, 0, "Snow") },
	Crate = { p(1, 0.8, 1, 0, 0.4, 0, "Wood") },
	Post = { p(0.3, 1.6, 0.3, 0, 0.8, 0, "Dark"), p(0.5, 0.3, 0.5, 0, 1.75, 0, "Stone", true) },
	Person = { p(0.6, 1.2, 0.4, 0, 0.9, 0, "Dark"), p(0.45, 0.45, 0.45, 0, 1.75, 0, "Stone") },
	Kiosk = { p(3, 2.6, 3, 0, 1.3, 0, "Wood"), p(3.6, 0.4, 3.6, 0, 2.8, 0, "Dark") },
	Shelter = {
		p(0.3, 2.5, 0.3, -1.8, 1.25, 0, "Dark"),
		p(0.3, 2.5, 0.3, 1.8, 1.25, 0, "Dark"),
		p(4, 0.3, 3, 0, 2.6, 0, "Wood"),
	},
	Fence = { p(3, 1, 0.15, 0, 0.5, 0, "Wood") },
	Table = { p(0.2, 0.8, 0.2, 0, 0.4, 0, "Dark"), p(1.4, 0.1, 1.4, 0, 0.85, 0, "Wood") },
	Cannon = { p(0.8, 1, 0.8, 0, 0.5, 0, "Stone"), p(0.6, 0.6, 1.8, 0, 1.3, 0, "Snow") },
	Lamp = { p(0.2, 3.5, 0.2, 0, 1.75, 0, "Dark"), p(0.5, 0.3, 0.5, 0, 3.65, 0, "Stone", true) },
	Lever = { p(0.6, 0.8, 0.6, 0, 0.4, 0, "Stone"), p(0.15, 1, 0.15, 0, 1.3, 0, "Dark") },
	Beacon = { p(0.3, 2, 0.3, 0, 1, 0, "Dark"), p(0.5, 0.4, 0.5, 0, 2.2, 0, "Stone", true) },
	Mound = { p(3, 0.8, 2.5, 0, 0.4, 0, "Snow") },
}

for _, list in VISUALS do
	for _, visual in list do
		table.freeze(visual)
	end
	table.freeze(list)
end
for _, pieces in SHAPES do
	for _, piece in pieces do
		table.freeze(piece)
	end
	table.freeze(pieces)
end

local PARKING: ParkingConfig = table.freeze({
	LaneZ = -118,
	-- 2026-12-09 : -150 -> -110. L'annexe de l'école niv. 2 sur School_B (x -138 à -122, z -122,6 à -111,4) est SUR la
	-- voie : les véhicules apparaissent (en fondu, derrière l'hôtel du site A) APRÈS elle, quels que soient les sites et
	-- les niveaux (tests/unit/SkillVisuals.spec : 0 obstacle, toutes les annexes comprises ; car de 16 m : arrière à
	-- x -118, 4 m de l'annexe).
	StartX = -110,
	TurnRadius = 6,
	-- ≈ 32 km/h : trajet de 6,5 à 9,6 s (< 15 s, EmileBus.DelaySeconds) ; le serveur fait partir le car d'Émile à
	-- BellArrivesAt moins la durée du trajet, il arrive donc avec son groupe.
	SpeedMetersPerSecond = 9,
	FadeSeconds = 1,
	SkiersShown = 8,
	-- 2026-12-09 : les skieurs ne traversent plus le véhicule voisin (portes côté -X, vers le voisin) : 2 studs de côté,
	-- puis marche vers l'avant du véhicule (la station) le long de son flanc.
	SkierStepStuds = 2,
	SkierWalkStuds = 9,
	DoorClearStuds = 4, -- Play du 2026-12-09 : au moins 4 studs libres pour les skieurs du car d'Émile
})

return table.freeze({
	Visuals = table.freeze(VISUALS),
	TreeAssets = TREE,
	AssetSizes = table.freeze(ASSET_SIZES),
	Shapes = table.freeze(SHAPES),
	Folder = "Skills", -- Station/Skills
	Tag = "MET_SkillObject", -- CollectionService : objets posés (client : SkillVisualController)
	Parking = PARKING,
	-- Hauteur du dessus du toit de la gare du bas (studs au-dessus du sol au centre) : TrackModels, maison + toit.
	RoofStuds = table.freeze({ TBar = 7.6, Chair = 10.6 }),
	Limits = table.freeze({ SlopeLineMax = 24, RebuildSeconds = 1 }),
	-- Règle du créateur (DEC-115, rappelée le 2026-12-10 : tous les PNJ en personnages Roblox) : figurant P9 -> personnage
	-- R15 nommé (Config/CharacterRigs.Named) qui le remplace dès que son gabarit est prêt (Services/SkillVisualService) :
	-- pisteur (veste rouge des secours, sur ses skis sauf `look` = à pied) et personnel à pied (veste de `look.coat`).
	FigureRigs = table.freeze({ [PISTEUR] = "Patrol", [TOURIST] = "Staff" }) :: { [string]: string },
})
