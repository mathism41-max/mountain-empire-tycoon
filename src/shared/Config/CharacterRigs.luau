--!strict
-- CharacterRigs (Config) : personnages Roblox R15 (DEC-115) : réglage des visiteurs (R15 ou ancien système), apparences des gabarits (couleurs du corps et proportions, pièces de corps gratuites de Roblox, tenues de foule simples : DEC-117), animations Blender de l'Art (repli : celles par défaut de Roblox), priorités, gestes de Marcel, budget d'animation par distance. Propriétaire : lead-luau-developer.
--
-- Gabarits : construits par le SERVEUR au démarrage (Services/CharacterRigService, Players:
-- CreateHumanoidModelFromDescriptionAsync, rig R15) dans ReplicatedStorage.<TemplateFolder>, répliqués UNE fois ; chaque
-- client en fait des copies locales (Characters/R15Rig : pool, AnimationController + Animator, aucune réplication).
-- Plan : docs/reports/plan-personnages-r15-2026-12-10.md.

export type RigMode = "R15" | "Legacy"

-- Une apparence = un gabarit. Couleurs du corps (BodyColors de la HumanoidDescription) : peau = tête ; « veste » =
-- torse et bras (les mains R15 font partie des bras pour les couleurs) ; jambes = pantalon. Couleurs CUITES dans le
-- gabarit : aucune recoloration à chaque visiteur (la doc Roblox conseille d'éviter les changements de propriétés sur
-- un avatar déjà créé : reconstruction des FastClusters).
-- Proportions : échelles de la HumanoidDescription (bornes de Roblox : Height 0,9..1,05 ; Width 0,7..1 ; Head 0,95..1 ;
-- BodyType 0..1 ; Proportion 0..1). Pièces de corps : identifiants de pièces GRATUITES du catalogue (0 = pièce par défaut
-- de Roblox).
-- Tenues de foule (décision du créateur du 2026-12-10, DEC-117 : remplace DEC-100 pour les visiteurs) : Shirt et Pants
-- CLASSIQUES et 0 à 1 accessoire RIGIDE (Hat, Face, Neck ; jamais de vêtement « layered », coût PS5), articles publiés
-- par Roblox d'abord, cohérents avec une station de ski ; 0 = pas d'article (corps coloré). Ce qui manque (vraies
-- combinaisons de ski classiques) est à fabriquer par l'Art. Article qui ne se charge pas : visiteur sans cet article
-- (Services/CharacterRigService, journal en Studio). Identifiants vérifiés le 2026-12-10 (economy.roblox.com/v2/assets/
-- <id>/details, mêmes données que MarketplaceService:GetProductInfo ; contrôle répété en Studio au démarrage) :
-- créateur Roblox (id 1), type 11 Shirt, 12 Pants, 8 Hat, 43 Neck. Belles tenues des PNJ essentiels : plus tard.
-- Cheveux (décision du créateur du 2026-12-17) : tous les PNJ ont une coiffure (1 ou 2 restent chauves), toujours ni
-- bonnet ni casque ni masque. Accessoire « Hair » RIGIDE, GRATUIT, publié par le compte Roblox (créateur id 1, type 41
-- HairAccessory, prix 0 : vérifiés le 2026-12-17 sur economy.roblox.com/v2/assets/<id>/details). La couleur est celle
-- de l'article (un accessoire classique ne se recolore pas). Liste : Config.HairStyles. Léa : Config.LeaHair, à elle.
export type OutfitKind = "Hat" | "Face" | "Neck" | "Hair"
export type OutfitItem = { id: number, kind: OutfitKind, name: string }

export type Appearance = {
	skin: Color3, -- tête
	jacket: Color3, -- torse et bras
	pants: Color3, -- jambes
	height: number,
	width: number,
	bodyType: number,
	proportion: number,
	head: number, -- identifiant de pièce (0 = tête par défaut)
	torso: number,
	leftArm: number,
	rightArm: number,
	leftLeg: number,
	rightLeg: number,
	shirtId: number, -- Shirt classique (0 : aucun)
	pantsId: number, -- Pants classique (0 : aucun)
	accessories: { OutfitItem }, -- 0 à MaxAccessories accessoires rigides
	-- Échelle du gabarit entier (Model:ScaleTo, une fois, sur le SERVEUR, à la construction du gabarit) : enfants de
	-- l'école (DEC-115, 2026-12-10). nil = 1. Bornes : 0,5..1,2 (contrôle ci-dessous).
	scale: number?,
}

-- Clips des personnages (clé -> identifiant NUMÉRIQUE de l'animation Blender publiée). 0 = pas encore publiée : repli
-- sur l'animation R15 par défaut de Roblox (DefaultClips, mêmes pour tous les joueurs), puis sur ClipFallback / Idle.
-- Lot 2 (2026-12-10, fiche import-animations-r15-2026-12-10.md « Lot 2 ») : FallGetUp, TBarRide, ColdRubHands,
-- DrinkCocoa, TicketHandover.
export type ClipKey =
	"Idle"
	| "Walk"
	| "Run"
	| "Sit"
	| "Ski"
	| "Wave"
	| "Queue"
	| "FallGetUp"
	| "TBarRide"
	| "ColdRubHands"
	| "DrinkCocoa"
	| "TicketHandover"

-- Priorité de lecture d'un clip (Enum.AnimationPriority du même nom), celle écrite dans le fichier de l'Art
-- (docs/reports/import-animations-r15-2026-12-10.md §1) : la piste n'écrase plus tout en Core.
export type ClipPriority = "Core" | "Idle" | "Movement" | "Action"

-- Geste nommé d'un personnage de l'histoire (Marcel ; DEC-115, fiche import-animations-r15-2026-12-10 §2), joué
-- par-dessus son clip courant (Characters/R15Rig.NamedGesture), priorité Action. `hold` : pose tenue à ce temps
-- (secondes du clip, AdjustSpeed(0)) ; `maxSeconds` : arrêt (fondu 0,2 s) au bout de ce temps (geste en boucle).
export type GestureSpec = { id: number, length: number, looped: boolean, hold: number?, maxSeconds: number? }

-- Point de la courbe DEC-117 : `visible` figurants montrés quand la station a `skiers` skieurs (linéaire entre deux
-- points, constant après le dernier ; jamais plus que les skieurs ni que VisibleMax).
export type VisiblePoint = { skiers: number, visible: number }

-- Lot 2 : mise en scène des 5 clips (fiche import-animations-r15-2026-12-10.md § 2 « Lot 2 »). Repères mesurés par
-- l'Art ; durées en secondes du clip ; distances en studs.
export type Lot2Config = {
	OneShots: { [string]: number }, -- clips joués une fois (Action) -> durée
	Fall: {
		ChanceShare: number, -- part des descentes avec une chute (rare)
		FromProgress: number, -- avancement de la descente où une chute peut commencer
		ToProgress: number,
		RecoverSeconds: number, -- après s'être relevé : rattrape sa place sur la piste
		MarginSeconds: number, -- temps de descente restant au moins après la chute et le rattrapage
		PuffAt: { number }, -- bouffées de neige (bassin à 0,47 s, cuisses à 2,2 et 2,45 s)
		PuffHeight: { number }, -- hauteur de chaque bouffée au-dessus du sol
	},
	Cold: { BreathAt: number, BreathAhead: number, BreathHeight: number }, -- buée devant les mains (Cold_RubHands)
	TBar: {
		PivotOffset: CFrame, -- bas de la barre dans le repère de la racine (HumanoidRootPart)
		TiltDegrees: number, -- tige inclinée vers l'avant (l'amont)
		StationCable: number, -- hauteur du câble au-dessus de la neige aux gares
		PylonCable: number, -- entre les pylônes
		RampStuds: number, -- passage de la gare au pylône le long de la ligne
		MinStem: number,
		MaxStem: number,
		BarSize: Vector3,
		StemWidth: number,
		BarColor: Color3,
		StemColor: Color3,
	},
	Cup: { Grip: CFrame, Size: Vector3, Color: Color3, SteamHeight: number },
	Ticket: { Grip: CFrame, Size: Vector3, Color: Color3, ShowFrom: number, ShowTo: number },
	StaffPost: string, -- figurant du guichet (StaffFigure_<poste>, CounterService) qui tend le forfait
}

export type CharacterRigsConfig = {
	VisitorRigs: RigMode,
	TemplateFolder: string, -- ReplicatedStorage.<TemplateFolder>.R15_<i>
	Appearances: { Appearance },
	-- Personnages NOMMÉS des cinématiques (gabarits ReplicatedStorage.<TemplateFolder>.Named_<clé>, jamais tirés pour un
	-- visiteur : Count ne les compte pas). Client : Characters/R15Rig.NewNamed(clé).
	Named: { [string]: Appearance },
	-- Ordre de construction (serveur) : ces personnages nommés AVANT la foule (cinématiques), les autres APRÈS.
	NamedFirst: { string },
	Clips: { [string]: number },
	ClipPriority: { [string]: ClipPriority },
	Gestures: { [string]: GestureSpec },
	-- Clip Blender toujours sans durée (asset non chargé) ou refusé par le préchargement : animation par défaut de
	-- Roblox (DefaultClips) après ce délai, sinon ClipFallback (Characters/R15Rig).
	LoadTimeoutSeconds: number,
	-- Relecture QA S2-2 (2026-12-10) : préchargement d'un clip de l'Art trop long (TimedOut) ou piste toujours vide :
	-- repli TEMPORAIRE, puis nouveaux essais après ces délais (s) ; un essai réussi rétablit le clip de l'Art.
	PreloadRetrySeconds: { number },
	Lot2: Lot2Config,
	-- Animations R15 par défaut publiées par Roblox (créateur Roblox, type Animation), vérifiées le 2026-12-10.
	DefaultClips: { [string]: string },
	-- Repli de chaque clip quand il n'a ni animation Blender ni animation par défaut.
	ClipFallback: { [string]: string },
	FaceTexture: string, -- visage par défaut du moteur, posé si le gabarit n'en a pas
	-- Budget des visiteurs R15 (réglable sans toucher au code ; à confirmer par la mesure PS5, MicroProfiler) :
	VisibleMax: number, -- plafond de figurants montrés (DEC-117 : objectif 30 à 40, plus si la PS5 tient)
	VisibleCurve: { VisiblePoint }, -- DEC-117 : figurants montrés selon le nombre de skieurs (la station grandit)
	AnimateStuds: number, -- au-delà : plus d'animation (pose figée, aucune piste), figurant toujours montré
	MaxAnimated: number, -- figurants animés en même temps au plus (les plus proches de la caméra)
	DetailStuds: number, -- au-delà : skis et accessoires cachés (figurant lointain simplifié)
	DetailHysteresis: number, -- détail remontré en deçà de DetailStuds * DetailHysteresis
	HideStuds: number, -- au-delà : figurant rangé (hors du Workspace)
	WalkClipSpeed: number, -- studs/s pour lesquels le clip Walk joue à vitesse 1
	RunSpeedMin: number, -- studs/s à pied au-delà desquels un visiteur pressé court (clip Run)
	RunClipSpeed: number, -- studs/s pour lesquels le clip Run joue à vitesse 1
	SkiClipSpeed: number, -- studs/s pour lesquels le clip Ski joue à vitesse 1 (rythme des virages)
	SkiThickness: number, -- studs : hauteur des skis sous les pieds
	SkiSize: Vector3,
	SkiColors: { Color3 },
	MaxAccessories: number, -- tenues de foule simples : une coiffure et, au plus, une écharpe
	-- Coiffures permises (les seules utilisables dans Appearances et Named). `checked` faux : identifiant vérifié
	-- (créateur, type, prix) mais accessoire récent, à confirmer en Studio (rigide, sans WrapLayer ; sinon le serveur
	-- le retire du gabarit).
	HairStyles: { { id: number, name: string, style: string, checked: boolean } },
	LeaHair: number, -- la coiffure de Léa, portée par elle seule
	MaxRigidHairId: number, -- au-dessus : coiffures récentes « layered », interdites (retirées en jeu)
	LogSeconds: number, -- Studio seulement : bilan « [R15Rig] n animés / n visibles » toutes les LogSeconds secondes
}

local Config: CharacterRigsConfig = {
	-- DEC-115 : vrais personnages R15. "Legacy" = ancien système (modèles P9 soudés, blocs en secours).
	VisitorRigs = "R15",
	TemplateFolder = "MET_RigTemplates",
	-- 8 apparences (gabarits). PROVISOIRES : à valider en Play par le Studio Director et l'Art (DEC-115 : pièces de corps
	-- gratuites de Roblox ou les nôtres ; identifiants à choisir dans le catalogue, 0 en attendant).
	Appearances = {
		{
			skin = Color3.fromHex("EAC09E"),
			jacket = Color3.fromHex("C8282E"),
			pants = Color3.fromHex("2A2F3A"),
			height = 1,
			width = 0.95,
			bodyType = 0.3,
			proportion = 0.2,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			-- combinaison de ski couleur du corps (à fabriquer)
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 62234425, kind = "Hair", name = "Brown Hair" } }, -- White Helmet with Goggles (113326416) retiré : pas de bonnet ni de masque (créateur, 2026-12-10)
		},
		{
			skin = Color3.fromHex("C68E64"),
			jacket = Color3.fromHex("1F6FB2"),
			pants = Color3.fromHex("33363D"),
			height = 1.03,
			width = 1,
			bodyType = 0.4,
			proportion = 0.3,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 144076358, -- Blue and Black Motorcycle Shirt
			pantsId = 382537569, -- Black Jeans
			accessories = { { id = 376548738, kind = "Hair", name = "Brown Charmer Hair" } }, -- Snow Patrol Beanie (99855766) retiré : pas de bonnet ni de masque (créateur, 2026-12-10)
		},
		{
			skin = Color3.fromHex("F3D2B7"),
			jacket = Color3.fromHex("E8B840"),
			pants = Color3.fromHex("1B2A4E"),
			height = 0.95,
			width = 0.85,
			bodyType = 0.2,
			proportion = 0.5,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			-- combinaison de ski couleur du corps (à fabriquer)
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376526888, kind = "Hair", name = "Straight Blonde Hair" } }, -- Super Ski Goggles (151313133) retiré : pas de bonnet ni de masque (créateur, 2026-12-10)
		},
		{
			skin = Color3.fromHex("8D5A3B"),
			jacket = Color3.fromHex("2F6B2A"),
			pants = Color3.fromHex("3B3F46"),
			height = 1.05,
			width = 1,
			bodyType = 0.5,
			proportion = 0.1,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 144076436, -- Grey Striped Shirt with Denim Jacket
			pantsId = 144076760, -- Dark Green Jeans
			accessories = {
				{ id = 63690008, kind = "Hair", name = "Pal Hair" },
				{ id = 99860652, kind = "Neck", name = "Crimson Winter Scarf" },
			},
		},
		{
			skin = Color3.fromHex("E0B08C"),
			jacket = Color3.fromHex("7C3E8C"),
			pants = Color3.fromHex("2A2F3A"),
			height = 0.97,
			width = 0.9,
			bodyType = 0.25,
			proportion = 0.6,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			-- combinaison de ski couleur du corps (à fabriquer)
			shirtId = 0,
			pantsId = 0,
			accessories = {
				{ id = 2956239660, kind = "Hair", name = "Belle Of Belfast Long Red Hair" },
				{ id = 323420663, kind = "Neck", name = "Purple Winter Scarf" },
			},
		},
		{
			skin = Color3.fromHex("5E3A26"),
			jacket = Color3.fromHex("E8772E"),
			pants = Color3.fromHex("1B2A4E"),
			height = 1.02,
			width = 0.95,
			bodyType = 0.35,
			proportion = 0.4,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 398633584, -- Denim Jacket with White Hoodie
			pantsId = 382538503, -- Black Jeans with Sneakers
			accessories = {}, -- Snowboarding Beanie (100930416) retiré : pas de bonnet ni de masque (créateur, 2026-12-10) ; chauve (naturel)
		},
		{
			skin = Color3.fromHex("F1C9A5"),
			jacket = Color3.fromHex("F2F2EE"),
			pants = Color3.fromHex("C8282E"),
			height = 0.92,
			width = 0.8,
			bodyType = 0.1,
			proportion = 0.7,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			-- combinaison de ski couleur du corps (à fabriquer)
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376524487, kind = "Hair", name = "Blonde Spiked Hair" } }, -- Winter Ski Cap (17614431) retiré : pas de bonnet ni de masque (créateur, 2026-12-10)
		},
		{
			skin = Color3.fromHex("B97A56"),
			jacket = Color3.fromHex("245A86"),
			pants = Color3.fromHex("6E4326"),
			height = 1,
			width = 1,
			bodyType = 0.45,
			proportion = 0.25,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 398635081, -- Blue Plaid Shirt
			pantsId = 129459077, -- Black Slacks
			accessories = { { id = 62234425, kind = "Hair", name = "Brown Hair" } },
		},
	},
	-- Play du Studio Director (2026-12-10) : le personnage qui tend la lettre à l'ouverture (Marcel le gardien,
	-- client/Cinematic/OpeningScene, plan 5) était en blocs (modèle P7) : vrai R15, allure de notaire demandée (manteau
	-- marron, sans bonnet ni masque, aucun accessoire), teint d'un homme âgé. PROVISOIRE : vrai modèle de
	-- Marcel à fabriquer par l'Art (fiche narrative) ; vêtements classiques à choisir (0 = corps coloré).
	Named = {
		Marcel = {
			skin = Color3.fromHex("DEB296"),
			jacket = Color3.fromHex("6B4528"), -- manteau marron (Props.Colors.Brown, comme le modèle P7)
			pants = Color3.fromHex("3A3A40"),
			height = 1,
			width = 0.95,
			bodyType = 0.35,
			proportion = 0.2,
			-- Paquet « Homme » de Roblox (gratuit, créé par Roblox ; vérifié dans Studio le 18/12) : vrai corps et Tête
			-- d'homme maillée à la place des blocs (créateur : vieux, barbe blanche, grincheux, ni bonnet ni masque).
			head = 86498048,
			torso = 86500008,
			leftArm = 86500054,
			rightArm = 86500036,
			leftLeg = 86500064,
			rightLeg = 86500078,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 63690008, kind = "Hair", name = "Pal Hair" } }, -- ni bonnet ni masque (créateur, 2026-12-10)
		},
		-- Steve (DEC-112 : nom affiché Steve, identifiants EmileYoung / EmileOld inchangés), « L'héritage » (plans 2 à 6).
		-- Retour du créateur (test PS5 du 2026-12-10) : « notre Steve actuel n'est pas un personnage Roblox » (rigs de
		-- MeshParts de l'Art, lot heritage_cine) : vrai R15 par HumanoidDescription, comme Marcel (DEC-115). Proportions
		-- CLASSIQUES (BodyType 0, Proportion 0, échelle 1) : celles du rig Blender des animations (Rig Builder R15, relevé
		-- de docs/reports/anim-r15-pipeline-2026-12-10.md), pour que la main de l'animation du boulon tombe au bon endroit.
		-- Tenue (DEC-117 : PNJ essentiel) : manteau anthracite, écharpe rouge d'Émile (accessoire Neck rigide publié par
		-- Roblox, le même que l'apparence 4 des visiteurs, contrôlé au démarrage en Studio) ; ni bonnet ni masque.
		-- PROVISOIRE : vraie tenue de Steve à fabriquer par l'Art (Shirt / Pants classiques à choisir, 0 = corps coloré).
		EmileYoung = {
			skin = Color3.fromHex("EAC0A0"),
			jacket = Color3.fromHex("3A3A40"),
			pants = Color3.fromHex("2B3A55"),
			height = 1,
			width = 1,
			bodyType = 0,
			proportion = 0,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = {
				{ id = 376548738, kind = "Hair", name = "Brown Charmer Hair" },
				{ id = 99860652, kind = "Neck", name = "Crimson Winter Scarf" },
			},
		},
		EmileOld = {
			skin = Color3.fromHex("DEB296"),
			jacket = Color3.fromHex("3A3A40"),
			pants = Color3.fromHex("2A2F3A"),
			height = 1,
			width = 1,
			bodyType = 0,
			proportion = 0,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 99860652, kind = "Neck", name = "Crimson Winter Scarf" } }, -- chauve (naturel)
		},
		-- ===== PNJ du monde (règle du créateur, DEC-115 rappelée le 2026-12-10 : « Steve, comme tous les PNJ, devront être
		-- des personnages Roblox »). Couleurs unies des fiches (assets/models/characters/*_FICHE.md, Art Bible §29 : une
		-- couleur vive par métier), ni bonnet ni masque (créateur, 2026-12-10), 0 à 1 accessoire rigide publié par Roblox
		-- (le foulard déjà vérifié des visiteurs). PROVISOIRES : vraies tenues à fabriquer par l'Art.
		-- Léa, l'accueil (DEC-046, fiche npc_lea) : doudoune Nuit, pantalon de laine anthracite, accent rouge (foulard à la
		-- place du bonnet). Serveur : CounterService (derrière le comptoir) ; animée côté client (NpcRigController).
		Lea = {
			skin = Color3.fromHex("DEB296"),
			jacket = Color3.fromHex("1B2A4E"),
			pants = Color3.fromHex("3A3A40"),
			height = 0.97,
			width = 0.85,
			bodyType = 0.2,
			proportion = 0.4,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = {
				{ id = 376527350, kind = "Hair", name = "Black Ponytail" },
				{ id = 99860652, kind = "Neck", name = "Crimson Winter Scarf" },
			},
		},
		-- Lina, au volant de la dameuse (Config/GroomerFx.LinaColors) : veste rouge station, pantalon bleu nuit. ASSISE
		-- (clip Sit ; client : GroomerFxController).
		Lina = {
			skin = Color3.fromHex("EAC0A0"),
			jacket = Color3.fromHex("C8282E"),
			pants = Color3.fromHex("2B3A55"),
			height = 0.97,
			width = 0.85,
			bodyType = 0.2,
			proportion = 0.4,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376526888, kind = "Hair", name = "Straight Blonde Hair" } },
		},
		-- Inspecteur du Guide des Neiges (Config/Characters.Inspector, fiche npc_inspector) : manteau bleu nuit, pantalon
		-- sombre, teint d'un ancien ; carnet rouge dans la main gauche (pièce ajoutée par VisitorController).
		Inspector = {
			skin = Color3.fromHex("DEB296"),
			jacket = Color3.fromHex("2B3A55"),
			pants = Color3.fromHex("2B2D33"),
			height = 1.02,
			width = 0.9,
			bodyType = 0.3,
			proportion = 0.2,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 62234425, kind = "Hair", name = "Brown Hair" } },
		},
		-- Moniteur de l'école (Art Bible §29 : moniteurs en bleu PisteBlue, V1Look.Life.InstructorColor).
		Instructor = {
			skin = Color3.fromHex("F1C9A5"),
			jacket = Color3.fromHex("2F6FD6"),
			pants = Color3.fromHex("2B2D33"),
			height = 1.02,
			width = 0.95,
			bodyType = 0.4,
			proportion = 0.3,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376524487, kind = "Hair", name = "Blonde Spiked Hair" } },
		},
		-- Enfant de l'école (élèves, file derrière le moniteur) : gabarit réduit (`scale`), veste repeinte par copie aux
		-- couleurs des élèves (V1Look.Life.StudentColors ; client : R15Rig.NewNamed(clé, couleurs)).
		Child = {
			skin = Color3.fromHex("EAC09E"),
			jacket = Color3.fromHex("F2C230"),
			pants = Color3.fromHex("1B2A4E"),
			height = 0.9,
			width = 0.8,
			bodyType = 0,
			proportion = 0,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 63690008, kind = "Hair", name = "Pal Hair" } },
			scale = 0.75,
		},
		-- Pisteur (arbre v2 : REM_03, PIS_14, technicien REM_07) : veste rouge des secours, pantalon sombre.
		Patrol = {
			skin = Color3.fromHex("C68E64"),
			jacket = Color3.fromHex("C8282E"),
			pants = Color3.fromHex("2B2D33"),
			height = 1.03,
			width = 1,
			bodyType = 0.45,
			proportion = 0.25,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376548738, kind = "Hair", name = "Brown Charmer Hair" } },
		},
		-- Personnel à pied de l'arbre v2 (saisonnier, photographe, serveur : figurants « touriste » des fiches) : veste
		-- repeinte par figurant (`look.coat` de Config/SkillVisuals), crème par défaut.
		Staff = {
			skin = Color3.fromHex("E0B08C"),
			jacket = Color3.fromHex("EDE3CF"),
			pants = Color3.fromHex("3A3A40"),
			height = 1,
			width = 0.9,
			bodyType = 0.3,
			proportion = 0.4,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
			shirtId = 0,
			pantsId = 0,
			accessories = { { id = 376548738, kind = "Hair", name = "Brown Charmer Hair" } },
		},
	},
	-- Cinématiques d'abord (Marcel, Steve) ; PNJ du monde ensuite, après la foule (aucun n'est vu dans la 1re minute).
	NamedFirst = { "Marcel", "EmileYoung", "EmileOld" },
	-- Animations Blender publiées (DEC-115, DEC-117) : publiées par le Studio Director (Open Cloud, 2026-12-10,
	-- « Approved » ; fiche docs/reports/import-animations-r15-2026-12-10.md, fichiers de l'Art dans
	-- assets/animations/r15). 0 : DefaultClips, puis ClipFallback. Chargement raté : DefaultClips (R15Rig).
	Clips = {
		Idle = 77464981577201, -- Idle_R15 (4 s, boucle, Idle)
		Walk = 81640905982415, -- Walk_R15 (0,867 s, boucle, Movement ; 3,98 studs/s à vitesse 1)
		-- Run_R15 v2 (pied à plat, 2026-12-10 soir) ; v1 : 139197620090947. Movement, 0,667 s, ~9 studs/s : visiteurs
		-- pressés ET course du personnage du joueur.
		Run = 130293876439351,
		Sit = 96784273433210, -- Sit_R15 (4 s, boucle, Idle ; bassin non déplacé, hanche à 2,0 studs debout)
		Ski = 120861174343907, -- Ski_R15 (2 s, boucle, Movement ; un balancement des hanches par boucle)
		Wave = 81336351163413, -- Wave_R15 (2 s, une fois, Action ; jambes au repos : à jouer à l'arrêt)
		Queue = 129782280033901, -- Queue_R15 (3 s, boucle, Idle ; piétinement dans la file, pieds tapés)
		-- Lot 2 (2026-12-10 soir, publiés et approuvés) :
		FallGetUp = 81192712841358, -- Skier_FallGetUp (3,2 s, une fois, Action) : chute sur la piste, se relève
		TBarRide = 72677962707352, -- TBar_Ride (4 s, boucle, Movement) : à la perche du téléski
		ColdRubHands = 122655637224481, -- Cold_RubHands (3 s, une fois, Action) : mains froides à l'arrêt
		DrinkCocoa = 85313865656269, -- Drink_Cocoa (4 s, boucle, Idle : remplace Idle) : chocolat à la buvette
		TicketHandover = 81708244646528, -- Staff_TicketHandover (2,5 s, une fois, Action) : guichetier
	},
	ClipPriority = {
		Idle = "Idle",
		Walk = "Movement",
		Run = "Movement",
		Sit = "Idle",
		Ski = "Movement",
		Wave = "Action",
		Queue = "Idle",
		FallGetUp = "Action",
		TBarRide = "Movement",
		ColdRubHands = "Action",
		DrinkCocoa = "Idle",
		TicketHandover = "Action",
	},
	-- Gestes de Marcel (Action, sans clé dans Clips). Pas encore de Marcel dans le monde aux moments prévus (coffre
	-- de bienvenue, navette, 1re plaque : réplique sur la ligne du bas, Utilities/MarcelRules) : prêts pour le jour
	-- où il y sera. Point : il montre ~25° à droite de son avant et 10° vers le haut (l'orienter en conséquence).
	-- OfferChest : coffre de 1,6 stud tenu à deux mains, pose tenue à 1,8 s. Clap : 3 claquements par seconde.
	Gestures = {
		Marcel_Point = { id = 90148651370417, length = 2.4, looped = false },
		Marcel_OfferChest = { id = 70921049691564, length = 3, looped = false, hold = 1.8 },
		Marcel_Clap = { id = 83298561386070, length = 0.667, looped = true, maxSeconds = 2.5 },
	},
	LoadTimeoutSeconds = 8,
	PreloadRetrySeconds = { 15, 30, 60, 120, 240 },
	Lot2 = {
		OneShots = { Wave = 2, FallGetUp = 3.2, ColdRubHands = 3, TicketHandover = 2.5 },
		Fall = {
			ChanceShare = 0.08, -- environ une descente sur 12 (rare)
			FromProgress = 0.15,
			ToProgress = 0.55,
			RecoverSeconds = 4,
			MarginSeconds = 2,
			PuffAt = { 0.47, 2.2, 2.45 },
			PuffHeight = { 0.6, 1.2, 1.2 },
		},
		-- Mains froides : chaque geste « frotter » de la file (VisitorMotion.QueueGesture) joue Cold_RubHands.
		Cold = { BreathAt = 1.95, BreathAhead = 1.1, BreathHeight = 4.3 },
		TBar = {
			PivotOffset = CFrame.new(0, -1.841, 0.633),
			TiltDegrees = 36,
			StationCable = 8,
			PylonCable = 12,
			RampStuds = 14,
			MinStem = 1.5,
			MaxStem = 16,
			BarSize = Vector3.new(1.8, 0.25, 0.25),
			StemWidth = 0.2,
			BarColor = Color3.fromHex("3A3F47"),
			StemColor = Color3.fromHex("8A9099"),
		},
		Cup = {
			Grip = CFrame.new(-0.72, 0, -0.05) * CFrame.Angles(-math.pi / 2, 0, 0),
			Size = Vector3.new(0.55, 0.65, 0.55),
			Color = Color3.fromHex("C8402E"),
			SteamHeight = 0.45,
		},
		Ticket = {
			Grip = CFrame.new(0, -0.5, 0),
			Size = Vector3.new(0.6, 0.9, 0.03),
			Color = Color3.fromHex("F2F4F8"),
			ShowFrom = 1.0,
			ShowTo = 1.75,
		},
		StaffPost = "Tickets",
	},
	-- Vérifiés le 2026-12-10 (economy.roblox.com/v2/assets/<id>/details, mêmes données que
	-- MarketplaceService:GetProductInfo) : créateur Roblox (id 1), AssetTypeId 24 (Animation). Ne dépend plus du script
	-- Animate du joueur (ni de son pack d'animations, ni de son personnage pas encore chargé).
	DefaultClips = {
		Idle = "rbxassetid://507766666", -- R15IdleLookAround
		Walk = "rbxassetid://913402848", -- Mocap Walk (marche par défaut actuelle)
		Sit = "rbxassetid://2506281703", -- SitV2
		Wave = "rbxassetid://507770239", -- R15Wave
	},
	-- Ski et Queue n'ont pas d'animation par défaut de Roblox : leur repli sert si le clip Blender ne se charge pas.
	ClipFallback = {
		Run = "Walk",
		Ski = "Idle",
		Queue = "Idle",
		Wave = "Idle",
		-- Lot 2 : sans le clip de l'Art, la scène d'avant (glisse à la perche, attente) ; les gestes ne sont pas joués.
		TBarRide = "Ski",
		DrinkCocoa = "Idle",
		FallGetUp = "Idle",
		ColdRubHands = "Idle",
		TicketHandover = "Idle",
	},
	FaceTexture = "rbxasset://textures/face.png",
	-- PROVISOIRE (DEC-117) : 30 montrés au plus en attendant la mesure PS5 (stepAnimation < 1 ms, aucun
	-- updateInvalidatedFastClusters > 1 ms) ; monter à 40 (Economy.Visitors.MaxSimulated) si elle le permet.
	VisibleMax = 30,
	VisibleCurve = {
		{ skiers = 0, visible = 0 },
		{ skiers = 15, visible = 15 }, -- petite station : tout le monde est montré
		{ skiers = 25, visible = 22 },
		{ skiers = 40, visible = 30 },
	},
	AnimateStuds = 140,
	MaxAnimated = 12,
	DetailStuds = 160,
	DetailHysteresis = 0.9,
	HideStuds = 650,
	-- Walk_R15 avance à 3,98 studs/s à vitesse 1 (fiche de l'Art §2) : 4 (l'ancienne marche par défaut : 8).
	WalkClipSpeed = 4,
	RunSpeedMin = 11,
	RunClipSpeed = 9,
	-- Ski_R15 : glisse sur place (pieds fixes), un balancement des hanches par boucle de 2 s. Vitesse 1 quand le skieur
	-- fait un virage complet en 2 s : VisitorMotion.CarveWavelength (34 studs) / 2 = 17 studs/s ; un skieur de la piste
	-- (Economy.Visitors.SkiSpeed 8 m/s x 2,5 studs/m = 20 studs/s) joue le clip à ~1,2 (R15Rules.SkiSpeed, borné).
	SkiClipSpeed = 17,
	SkiThickness = 0.15,
	SkiSize = Vector3.new(0.35, 0.12, 5.2),
	SkiColors = { Color3.fromHex("1B2A4E"), Color3.fromHex("C8282E"), Color3.fromHex("F2F2EE") },
	MaxAccessories = 2,
	HairStyles = {
		{ id = 62234425, name = "Brown Hair", style = "court, brun", checked = true },
		{ id = 63690008, name = "Pal Hair", style = "court, châtain", checked = true },
		{ id = 376524487, name = "Blonde Spiked Hair", style = "court en pointes, blond", checked = true },
		{ id = 376548738, name = "Brown Charmer Hair", style = "mi-long, brun", checked = true },
		{ id = 376526888, name = "Straight Blonde Hair", style = "long, blond", checked = true },
		{ id = 2956239660, name = "Belle Of Belfast Long Red Hair", style = "long, roux", checked = true },
		-- Décision du créateur (carte du 17/12) : queue de cheval noire pour Léa SEULE ; sa natte châtain sera faite
		-- plus tard par l'Art (import avec son oui).
		{ id = 376527350, name = "Black Ponytail", style = "attaché, noir (Léa)", checked = true },
		-- 17/12, vérif du studio : les coiffures gratuites récentes du compte Roblox (séries de 2021-2022, ids
		-- 6993…, 7193…, 9243…, 9244…) sont « layered » (WrapLayer) : retirées par CharacterRigService, le PNJ
		-- restait chauve. Seules les coiffures RIGIDES d'avant 2021 sont permises (id < MaxRigidHairId).
	},
	LeaHair = 376527350,
	MaxRigidHairId = 6000000000,
	LogSeconds = 10,
}

-- `any` : parcours générique d'une table de configuration imbriquée.
local function deepFreeze(value: any)
	if typeof(value) == "table" and not table.isfrozen(value) then
		for _, item in value do
			deepFreeze(item)
		end
		table.freeze(value)
	end
end
deepFreeze(Config)

do
	local curve = Config.VisibleCurve
	assert(#curve >= 1, "[Config.CharacterRigs] VisibleCurve vide")
	for index = 2, #curve do
		assert(
			curve[index].skiers > curve[index - 1].skiers,
			"[Config.CharacterRigs] VisibleCurve : skieurs croissants"
		)
		assert(
			curve[index].visible >= curve[index - 1].visible,
			"[Config.CharacterRigs] VisibleCurve : jamais moins de figurants dans une station plus grande"
		)
	end
	assert(Config.MaxAnimated <= Config.VisibleMax, "[Config.CharacterRigs] MaxAnimated <= VisibleMax")
	assert(Config.AnimateStuds <= Config.DetailStuds, "[Config.CharacterRigs] AnimateStuds <= DetailStuds")
	assert(Config.DetailStuds <= Config.HideStuds, "[Config.CharacterRigs] DetailStuds <= HideStuds")
	local looks: { [string]: Appearance } = {}
	for index, look in Config.Appearances do
		looks[tostring(index)] = look
	end
	for key, look in Config.Named do
		looks[`Named_{key}`] = look
	end
	for index, look in looks do
		assert(
			#look.accessories <= Config.MaxAccessories,
			`[Config.CharacterRigs] apparence {index} : trop d'accessoires`
		)
		for _, item in look.accessories do
			-- Ni bonnet, ni casque, ni masque (créateur, 2026-12-10 et 2026-12-17) : cheveux et écharpe seulement.
			assert(
				item.kind == "Hair" or item.kind == "Neck",
				`[Config.CharacterRigs] apparence {index} : cheveux ou écharpe seulement`
			)
		end
		local hairs = 0
		for _, item in look.accessories do
			if item.kind == "Hair" then
				hairs += 1
				local known = false
				for _, style in Config.HairStyles do
					known = known or style.id == item.id
				end
				assert(known, `[Config.CharacterRigs] apparence {index} : coiffure {item.id} hors de HairStyles`)
				assert(
					item.id < Config.MaxRigidHairId,
					`[Config.CharacterRigs] apparence {index} : coiffure {item.id} récente (layered), interdite`
				)
				assert(
					(item.id == Config.LeaHair) == (index == "Named_Lea"),
					`[Config.CharacterRigs] apparence {index} : la coiffure de Léa est à elle seule`
				)
			end
		end
		assert(hairs <= 1, `[Config.CharacterRigs] apparence {index} : une coiffure au plus`)
		local scale = look.scale
		assert(
			scale == nil or (scale >= 0.5 and scale <= 1.2),
			`[Config.CharacterRigs] apparence {index} : échelle 0,5..1,2`
		)
	end
	for _, key in Config.NamedFirst do
		assert(Config.Named[key] ~= nil, `[Config.CharacterRigs] NamedFirst : {key} absent de Named`)
	end
	for clip in Config.Clips do
		assert(Config.ClipPriority[clip] ~= nil, `[Config.CharacterRigs] ClipPriority : {clip} sans priorité`)
	end
	local lot2 = Config.Lot2
	assert(#lot2.Fall.PuffAt == #lot2.Fall.PuffHeight, "[Config.CharacterRigs] Lot2.Fall : une hauteur par bouffée")
	assert(lot2.Fall.ChanceShare >= 0 and lot2.Fall.ChanceShare <= 0.25, "[Config.CharacterRigs] chute : rare")
	assert(lot2.Ticket.ShowFrom < lot2.Ticket.ShowTo, "[Config.CharacterRigs] forfait : fenêtre")
	assert(lot2.TBar.MinStem <= lot2.TBar.MaxStem, "[Config.CharacterRigs] perche : bornes de la tige")
	for clip in lot2.OneShots do
		assert(Config.ClipPriority[clip] == "Action", `[Config.CharacterRigs] geste {clip} : priorité Action`)
	end
	for name, gesture in Config.Gestures do
		assert(gesture.id > 0 and gesture.id % 1 == 0, `[Config.CharacterRigs] geste {name} : identifiant`)
		assert(gesture.length > 0, `[Config.CharacterRigs] geste {name} : durée`)
		local hold = gesture.hold
		assert(hold == nil or (hold >= 0 and hold <= gesture.length), `[Config.CharacterRigs] geste {name} : hold`)
		assert(
			not gesture.looped or (gesture.maxSeconds ~= nil and gesture.maxSeconds > 0),
			`[Config.CharacterRigs] geste {name} : une boucle s'arrête (maxSeconds)`
		)
	end
end

return Config
