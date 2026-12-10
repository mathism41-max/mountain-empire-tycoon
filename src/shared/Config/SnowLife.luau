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
	BaseTransparency: number, -- empreinte fraîche
	SkiTransparency: number, -- sillon frais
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
		BootSize = Vector3.new(0.55, 0.06, 1.05),
		SkiSpacing = 0.95,
		SkiWidth = 0.28,
		SkiThickness = 0.05,
		SkiSegmentSeconds = 0.2,
		SkiSegmentMin = 3,
		SkiSegmentMax = 9,
		RayDepth = 4,
		HoldSeconds = table.freeze({ [1] = 12, [2] = 17, [3] = 22 }),
		FadeSeconds = 8,
		FadeHz = 4,
		BaseTransparency = 0.35,
		SkiTransparency = 0.45,
		BootColor = Color3.fromHex("C7D4E4"), -- creux bleuté à l'ombre (neige tassée)
		SkiColor = Color3.fromHex("D2DDEA"),
		MinRobloxQuality = 4,
	}),
	TreeSnow = table.freeze({
		CheckHz = 8,
		TrackStuds = 160,
		MaxOthers = 6,
		CellStuds = 16,
		BrushFactor = 0.75,
		BodyRadius = 1.2,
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
	}),
}

local F = SnowLife.Footprints
assert(F.MaxPerOwner >= 2 and F.MaxPerOwner <= F.MaxTotal, "[Config.SnowLife] MaxPerOwner <= MaxTotal")
assert(F.MaxTotal <= 200, "[Config.SnowLife] budget des traces (200 pièces au plus)")
assert(F.SkiSegmentMin > 0 and F.SkiSegmentMin <= F.SkiSegmentMax, "[Config.SnowLife] tronçons de skis")
for _, hold in F.HoldSeconds do
	local total = hold + F.FadeSeconds
	assert(total >= 20 and total <= 30, "[Config.SnowLife] traces : 20 à 30 s en tout")
end
local T = SnowLife.TreeSnow
assert(T.MaxPuffEmitters >= 1 and T.MaxPuffEmitters <= 8, "[Config.SnowLife] émetteurs des sapins bornés")
assert(T.CooldownSeconds > 0 and T.CellStuds > 0, "[Config.SnowLife] sapins : recharge et maille")
local S = SnowLife.Smoke
assert(S.ReducedMaxActive <= S.MaxActive and S.MaxActive <= 10, "[Config.SnowLife] cheminées bornées")
assert(S.DayRate <= S.EveningRate, "[Config.SnowLife] fumée plus dense le soir")

table.freeze(SnowLife)
return SnowLife
