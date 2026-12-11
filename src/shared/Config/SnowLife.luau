--!strict
-- SnowLife (Config) : réglages d'affichage du « monde vivant » (lot Lead 2, 2026-12-10, DEC-103) : traces de pas et sillons de skis qui restent dans la neige, neige qui tombe des sapins frôlés, fumée des cheminées. Propriétaire : lead-luau-developer.
-- Valeurs d'AFFICHAGE seulement (aucun effet de jeu ; le serveur ne lit rien de ce module). Règles pures :
-- Utilities/SnowLifeRules (tests/unit/SnowLife.spec) ; rendu : Controllers/FootprintController, TreeSnowController,
-- ChimneySmokeController. Drapeaux : Config/Features.Footprints, TreeSnow, ChimneySmoke.
-- Budget PS5 (Art Bible §55.3, skill roblox-performance-review) : au plus Footprints.MaxTotal pièces de traces (pool
-- réutilisé), TreeSnow.MaxPuffEmitters émetteurs posés une fois (bouffées par Emit, aucun débit continu),
-- Smoke.MaxActive émetteurs de fumée allumés ; aucune boucle par image sur tout le monde (mesures à fréquence fixe).

export type FootprintsConfig = {
	CheckHz: number, -- mesures par seconde des personnages suivis
	TrackStuds: number, -- personnages suivis à moins de cette distance de la caméra
	MaxOthers: number, -- autres joueurs suivis au plus (les plus proches), en plus du joueur local
	MaxPerOwner: number, -- pièces au plus par joueur (un pas = 1 pièce, un tronçon de skis = 2)
	MaxTotal: number, -- pièces au plus en tout (pool)
	MinSpeed: number, -- studs/s : en dessous, aucune trace
	StrideStuds: number, -- distance entre deux pas (pied gauche puis pied droit)
	FootSpacing: number, -- studs entre les deux pieds
	BootSize: Vector3, -- largeur, épaisseur, longueur d'une empreinte
	-- Jour entre le point touché par le rayon et le DESSOUS de la trace (studs) : le relief rendu du Terrain Snow passe
	-- au-dessus du sol de collision (Play du 2026-12-10 : traces posées à +0,01 invisibles, cachées par la neige).
	LiftStuds: number,
	SkiSpacing: number, -- studs entre les deux sillons
	SkiWidth: number,
	SkiThickness: number,
	SkiSegmentSeconds: number, -- longueur d'un tronçon = vitesse × ce temps (bornée)
	SkiSegmentMin: number,
	SkiSegmentMax: number,
	RayDepth: number, -- studs sous les pieds pour trouver le sol
	-- Durée de vie selon le réglage « Traces dans la neige » (Paramètres > Graphismes : Off 0, Short 1, Normal 2,
	-- Long 3) : tenue pleine HoldSeconds[n], puis fondu en FadeSeconds (20 à 30 s en tout).
	HoldSeconds: { [number]: number },
	FadeSeconds: number,
	FadeHz: number,
	BaseTransparency: number, -- empreinte pendant la tenue
	SkiTransparency: number, -- sillon pendant la tenue
	-- Trace fraîche plus marquée : transparence de départ = base - FreshBoost, qui rejoint la base en SettleSeconds.
	FreshBoost: number,
	SettleSeconds: number,
	BootColor: Color3,
	SkiColor: Color3,
	MinRobloxQuality: number, -- qualité graphique Roblox réglée à la main en dessous : traces coupées
}

export type TreeSnowConfig = {
	CheckHz: number,
	TrackStuds: number, -- personnages suivis à moins de cette distance de la caméra
	MaxOthers: number,
	CellStuds: number, -- maille de la grille des sapins
	BrushFactor: number, -- part du rayon de la couronne qui compte pour « frôler »
	BodyRadius: number, -- studs : demi-largeur du personnage
	BrushMinStuds: number, -- studs : portée minimale (petit sapin, repli greybox) : frôler à 3-4 studs du tronc suffit
	MinSpeed: number, -- studs/s : il faut bouger (pas de bouffée à l'arrêt contre un tronc)
	CooldownSeconds: number, -- par sapin
	MaxPuffsPerSecond: number, -- tous sapins confondus
	MaxPuffEmitters: number, -- points d'émission réutilisés
	FlakesFull: number, -- flocons par bouffée (effets complets)
	PowderFull: number, -- bouffées de poudre par bouffée
	ReducedFactor: number, -- effets réduits : quantités multipliées
	PuffHeight: number, -- studs au-dessus de la tête du personnage (neige qui tombe des branches)
	ShakeSeconds: number,
	ShakeStuds: number, -- amplitude du tremblement de la neige du sapin
	ShakeHz: number,
	MaxShakes: number,
	FlakeTexture: string,
	PowderTexture: string,
	SnowColor: Color3,
	-- Sapins suivis : enfants de MET_Map.<ForestFolder>, et enfants des dossiers <DressingTreesFolder> sous les vallées.
	ForestFolder: string,
	DressingTreesFolder: string,
	TreePrefix: string,
}

-- Point de cheminée d'un genre de bâtiment SANS repère de l'Art (2026-12-11, SmokeDump « 0/0 cheminées ») : `offset` =
-- position relative au PIVOT du modèle (au sol, au centre de l'emprise ; X à droite, Y vers le haut, Z vers l'arrière,
-- façade = -Z), estimée d'après la taille mesurée du modèle (haut du toit) et, quand elle est connue, d'après la
-- cheminée de pierre du script Blender. Le contrôleur affine sur place (rayons sur le modèle autour de ce point).
export type ChimneyPoint = {
	offset: Vector3,
	source: string, -- d'où vient l'estimation (relecture, demande d'un vrai repère à l'Art)
}

export type SmokeConfig = {
	CheckSeconds: number, -- tri des cheminées par distance, heure du soir
	OnStuds: number, -- au-delà, fumée arrêtée
	MaxActive: number, -- cheminées fumantes au plus (les plus proches)
	ReducedMaxActive: number,
	DayRate: number, -- particules/s en plein jour
	EveningRate: number, -- le soir et la nuit
	ReducedFactor: number,
	DayTransparency: number, -- transparence au départ du panache, le jour
	EveningTransparency: number, -- le soir (plus visible)
	Lifetime: NumberRange,
	Speed: NumberRange,
	SizeStart: number,
	SizeEnd: number,
	Wind: Vector3, -- dérive (accélération)
	Color: Color3,
	EveningColor: Color3, -- teinte un peu chaude le soir (lumière des fenêtres)
	Texture: string,
	-- Sources branchées (seulement les conteneurs sans fumée d'un autre module) : sous Valley_<i>/Station,
	-- le dossier AfterChaletFolder (refuge, chalet du lac, cabanes de pêche : repères Smoke_* de l'Art) et les modèles
	-- dont le nom commence par BuildingPrefix (repères Smoke_* / Chimney*, sinon pièce « Chimney » du greybox).
	AfterChaletFolder: string,
	BuildingPrefix: string,
	MarkersHost: string,
	GreyboxChimney: string,
	-- Repli des bâtiments du joueur sans repère (`Building_<id>`, attribut Kind) : un point par genre de bâtiment.
	BuildingChimneys: { [string]: ChimneyPoint },
	ProbeStuds: number, -- rayons verticaux sur le modèle jusqu'à cette distance (à plat) du point estimé
	ProbeStep: number, -- pas entre deux rayons
	TopTolerance: number, -- rayons à moins de ceci (studs) du plus haut = sommet de la cheminée (centre moyen)
	ChimneyLift: number, -- fumée posée à cette hauteur au-dessus du sommet trouvé
	-- Maisons du village de la vallée du JOUEUR (Valley_<i>/<VillageFolder>/<VillageHouses>/House_<n>, repères Smoke_*),
	-- dans le même budget (MaxActive). VillageAwakeOnly : seulement les maisons réveillées (attribut VillageAwake) ;
	-- celles que VillageLifeController fume déjà (émetteur Life_Smoke sur le repère) sont toujours ignorées.
	VillageFolder: string,
	VillageHouses: string,
	VillageAwakeOnly: boolean,
}

export type SnowLifeConfig = {
	Footprints: FootprintsConfig,
	TreeSnow: TreeSnowConfig,
	Smoke: SmokeConfig,
}

local SnowLife: SnowLifeConfig = {
	Footprints = table.freeze({
		CheckHz = 15,
		TrackStuds = 140,
		MaxOthers = 6,
		MaxPerOwner = 60,
		MaxTotal = 120,
		MinSpeed = 2,
		StrideStuds = 2.3,
		FootSpacing = 0.9,
		-- Play du 2026-12-10 (priorité du créateur : « on doit les voir nettement à 10-15 studs, jour et nuit ») :
		-- empreinte proche d'un pied R15 (≈ 0,8 × 1,2), un peu plus épaisse et posée AU-DESSUS du relief rendu.
		BootSize = Vector3.new(0.72, 0.08, 1.15),
		LiftStuds = 0.12,
		SkiSpacing = 0.95,
		SkiWidth = 0.3,
		SkiThickness = 0.07,
		SkiSegmentSeconds = 0.2,
		SkiSegmentMin = 3,
		SkiSegmentMax = 9,
		RayDepth = 4,
		HoldSeconds = table.freeze({ [1] = 12, [2] = 17, [3] = 22 }),
		FadeSeconds = 8,
		FadeHz = 4,
		-- Creux ombré bleu-gris : la neige du Terrain est #E3EAF4 (tools/studio/BuildMountain) ; l'ancien #C7D4E4 à
		-- 0,35-0,49 de transparence s'y confondait. Même teinte que l'ombre bleutée de la nuit (DEC-082) : ne jure pas.
		BaseTransparency = 0.28,
		SkiTransparency = 0.34,
		FreshBoost = 0.16,
		SettleSeconds = 3,
		BootColor = Color3.fromHex("8B9CB8"),
		SkiColor = Color3.fromHex("9AABC6"),
		MinRobloxQuality = 4,
	}),
	TreeSnow = table.freeze({
		CheckHz = 8,
		TrackStuds = 160,
		MaxOthers = 6,
		CellStuds = 16,
		BrushFactor = 0.75,
		BodyRadius = 1.2,
		-- Finitions du 2026-12-11 : un sapin fin (FirSnow_B, 5,5 studs de large : 0,75 × 2,75 + 1,2 = 3,3) réagit aussi à
		-- 3,5 studs du tronc ; les grands gardent leur portée (sous les branches).
		BrushMinStuds = 3.5,
		MinSpeed = 2.5,
		CooldownSeconds = 8,
		MaxPuffsPerSecond = 4,
		MaxPuffEmitters = 4,
		FlakesFull = 22,
		PowderFull = 5,
		ReducedFactor = 0.45,
		PuffHeight = 2.5,
		ShakeSeconds = 0.5,
		ShakeStuds = 0.12,
		ShakeHz = 9,
		MaxShakes = 3,
		FlakeTexture = "rbxassetid://95975364325778", -- MET_FX_Snowflake6 (même image que Config/SkiFeel.SprayTexture)
		PowderTexture = "rbxasset://textures/particles/smoke_main.dds", -- texture intégrée au moteur Roblox
		SnowColor = Color3.fromHex("F4F7FB"),
		ForestFolder = "Forest",
		DressingTreesFolder = "Trees",
		TreePrefix = "Tree_",
		-- Relecture QA 2, S3-17 : indexation par tranches (GetBoundingBox de jusqu'à 3 500 sapins) : au plus ce temps
		-- par image (ms), au moins IndexMinPerSlice sapins par tranche (avance garantie).
		IndexBudgetMs = 1.5,
		IndexMinPerSlice = 8,
	}),
	Smoke = table.freeze({
		CheckSeconds = 1,
		OnStuds = 280,
		MaxActive = 6,
		ReducedMaxActive = 3,
		DayRate = 1.1,
		EveningRate = 2,
		ReducedFactor = 0.5,
		DayTransparency = 0.78,
		EveningTransparency = 0.55,
		Lifetime = NumberRange.new(5, 7),
		Speed = NumberRange.new(1.6, 2.4),
		SizeStart = 1.2,
		SizeEnd = 5.5,
		Wind = Vector3.new(0.7, 0.25, 0.2),
		Color = Color3.fromRGB(226, 226, 230),
		EveningColor = Color3.fromRGB(236, 226, 216),
		Texture = "rbxasset://textures/particles/smoke_main.dds", -- texture intégrée au moteur Roblox
		AfterChaletFolder = "AfterChalet",
		BuildingPrefix = "Building_",
		MarkersHost = "Markers",
		GreyboxChimney = "Chimney",
		-- Estimations (studs, repère du pivot) ; à remplacer par de vrais repères Smoke_1 de l'Art (rapport du 2026-12-11).
		BuildingChimneys = table.freeze({
			-- Location : cheminée de pierre de MET_Building_Rental_L1 (tools/blender/assets_p1.py : x -1,5 m, y -0,75 m,
			-- à l'arrière à gauche) ; toit des modèles en jeu (Look1 13,22 ; L1_V3 12,46 ; L2_V2 13,90 studs de haut).
			Rental = table.freeze({ offset = Vector3.new(-5.4, 14, 2.7), source = "assets_p1 rental_l1 + tailles" }),
			-- Café : cheminée de MET_Building_Cafe_L2 (x -2,0 m, y -1,2 m) ; hauteur 16,51 (L1) et 15,85 (L2) studs.
			Cafe = table.freeze({ offset = Vector3.new(-7.1, 16, 4.3), source = "assets_p1 cafe_l2 + tailles" }),
			-- Garage de la dameuse : cheminée du poêle (assets_v1.py : x 5,2, y -9,0, sommet 18,9 studs) ; 20 studs de haut.
			Groomer = table.freeze({ offset = Vector3.new(5.2, 19, 9), source = "assets_v1 groomer_garage" }),
			-- Stand de vin chaud : aucune cheminée connue, conduit estimé sur l'arrière du toit (14 x 10,36 x 12,01 studs).
			MulledWineStand = table.freeze({ offset = Vector3.new(3.5, 10.4, 3), source = "estimation (taille)" }),
		}),
		ProbeStuds = 3,
		ProbeStep = 1,
		TopTolerance = 0.4,
		ChimneyLift = 0.4,
		VillageFolder = "Village",
		VillageHouses = "Houses",
		VillageAwakeOnly = true,
	}),
}

local F = SnowLife.Footprints
assert(F.MaxPerOwner >= 2 and F.MaxPerOwner <= F.MaxTotal, "[Config.SnowLife] MaxPerOwner <= MaxTotal")
assert(F.MaxTotal <= 200, "[Config.SnowLife] budget des traces (200 pièces au plus)")
assert(F.SkiSegmentMin > 0 and F.SkiSegmentMin <= F.SkiSegmentMax, "[Config.SnowLife] tronçons de skis")
assert(F.LiftStuds >= 0.05 and F.LiftStuds <= 0.3, "[Config.SnowLife] traces : 0,05 à 0,3 stud au-dessus du sol")
assert(F.FreshBoost >= 0 and F.FreshBoost <= F.BaseTransparency, "[Config.SnowLife] trace fraîche : transparence >= 0")
assert(F.SettleSeconds >= 0 and F.SettleSeconds <= F.HoldSeconds[1], "[Config.SnowLife] tassement dans la tenue")
for _, hold in F.HoldSeconds do
	local total = hold + F.FadeSeconds
	assert(total >= 20 and total <= 30, "[Config.SnowLife] traces : 20 à 30 s en tout")
end
local T = SnowLife.TreeSnow
assert(T.MaxPuffEmitters >= 1 and T.MaxPuffEmitters <= 8, "[Config.SnowLife] émetteurs des sapins bornés")
assert(T.CooldownSeconds > 0 and T.CellStuds > 0, "[Config.SnowLife] sapins : recharge et maille")
local S = SnowLife.Smoke
assert(S.ReducedMaxActive <= S.MaxActive and S.MaxActive <= 10, "[Config.SnowLife] cheminées bornées")
assert(S.ProbeStep > 0 and S.ProbeStuds / S.ProbeStep <= 4, "[Config.SnowLife] cheminées : au plus 9 x 9 rayons")
for kind, point in S.BuildingChimneys do
	assert(point.offset.Y > 0 and point.offset.Y < 40, `[Config.SnowLife] cheminée {kind} : hauteur 0 à 40 studs`)
end
assert(S.DayRate <= S.EveningRate, "[Config.SnowLife] fumée plus dense le soir")

table.freeze(SnowLife)
return SnowLife
