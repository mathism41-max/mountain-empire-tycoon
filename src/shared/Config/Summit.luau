--!strict
-- Summit (Config) : géométrie du grand chalet du sommet (emplacements, plaques, modèles et blocs de secours, échafaudages, pierre d'Émile, sentier balisé, portillon, relief du replat). Propriétaire : lead-luau-developer.
--
-- Valeurs économiques (prix, prérequis, délais, avantages) : Config/EconomySummit. Règles pures : Utilities/SummitRules
-- (sauvegarde `gc`, plaques, achat, découverte) et Utilities/SummitGeometry (sentier, jalons, relief). Service :
-- Services/SummitService. Spec : docs/design/GRAND_CHALET.md v1.1 §1.3, §2.2, §4.1, §6 ; fiches de l'Art
-- assets/models/buildings/summit_chalet_COMMUN.md (repère du chalet, plan des blocs 4 à 11, poses des temporaires).
--
-- Deux repères :
-- - VALLÉE (mètres, comme Config/ValleyTemplate) : X en travers, Z vers le haut de la vallée, hauteur au-dessus de
--   l'Origin de la vallée (mètres). Studs = mètres × World.StudsPerMeter.
-- - CHALET (studs, comme les fiches de l'Art) : origine = centre de l'emprise 64 × 48 de l'emplacement Summit_A ou
--   Summit_B, au sol du replat ; façade vers −Z ; tous les blocs sont posés au MÊME CFrame (pivot = origine).
--
-- Relief (D2 : terrain fixe fait main ; hors du gabarit de la vallée, CONSTRUCTION_ENCADREE §8 point 4) : depuis
-- DEC-062, le replat et la rampe du sentier sont INTÉGRÉS À LA CARTE (relief modelé du bloc RELIEF,
-- ValleyTemplate.Sculpt, écrit par tools/studio/BuildMountain.luau, talus naturels) dans les 6 vallées (DEC-011).
-- Sculpt reprend ces valeurs (replat, hauteurs, Trail[RampFrom..]) : test Relief.spec. relief-3 : la hauteur du replat
-- dépend de la VALLÉE (Relief.PlateauHeightsMeters = ValleyTemplate.Sculpt.PlateauHeights, index 1 à 6 ; lire
-- SummitGeometry.PlateauHeight(valley)) ; replat, rampe, emplacements et sentier sont les mêmes partout (équité).
-- `Relief.Enabled` dit que le replat existe (zones du masque de la silhouette, visiteurs vus depuis le sommet).
-- `Relief.RuntimeFallback` : sur une carte SANS relief modelé (attribut MET_Map.ReliefVersion absent ou « relief-1 »,
-- ValleyTemplate.IsSculptedRelief), le serveur modèle encore le replat et la rampe AU DÉMARRAGE (Terrain:FillBlock /
-- FillCylinder, neige dessous, air dessus, parois verticales), sans rien écrire dans la place ; sur une carte relief-2
-- ou relief-3, il ne touche plus au terrain (SummitGeometry.NeedsRuntimeRelief). Le relief ne touche AUCUNE zone du gabarit (pistes, remontées, front de neige) :
-- la rampe commence au-dessus du gabarit (z >= 436 m, test SummitGeometry ; carte : check_relief_footprints.py).

export type SummitBox = { center: Vector3, size: Vector3 } -- repère du chalet, studs
export type SummitAppear = "Rise" | "Drop" | "Fade" -- sort de la neige / descend en place / fondu (intérieur)

export type SummitBlockGeometry = {
	asset: string, -- « Dossier/Nom » sous ReplicatedStorage.MET_Assets
	appear: SummitAppear,
	interior: boolean, -- intérieur (salon, suite) : Model séparé, chargé à proximité
	plate: Vector3, -- centre de la plaque (repère du chalet, y = hauteur du sol de la plaque)
	clear: { SummitBox }, -- personnages déplacés à la sortie avant l'apparition (emprise au sol), vide : aucun
	placeholder: { SummitBox }, -- bloc de secours (gris, sans collision) si le modèle de l'Art manque
}

export type SummitTemporary = { asset: string, cframe: CFrame, size: Vector3 }

export type SummitReliefConfig = {
	Enabled: boolean, -- le replat existe (carte relief-2 ou relief-3, ou modelage provisoire)
	RuntimeFallback: boolean, -- carte sans relief modelé (relief-1) : modelage provisoire au démarrage du serveur
	PlateauHeightsMeters: { number }, -- hauteur du replat au-dessus de l'Origin, PAR VALLÉE (index 1 à 6)
	PlateauMin: Vector2, -- rectangle du replat (mètres, repère de la vallée)
	PlateauMax: Vector2,
	FillDepthMeters: number, -- neige ajoutée sous la surface (remblai)
	AirHeightMeters: number, -- air au-dessus de la surface (déblai ; assez haut pour ne laisser aucun surplomb)
	TrailWidthStuds: number, -- largeur praticable de la rampe (>= 10, spec §2.2)
	BermStuds: number, -- neige douce de chaque côté de la rampe (bord qui ramène vers le sentier)
	MaxGrade: number, -- pente maximale tolérée de la rampe (contrôle)
}

export type SummitConfig = {
	Sites: { string }, -- index de site (1 = A, 2 = B) -> identifiant d'emplacement (ValleyTemplate.Emplacements)
	Blocks: { [string]: SummitBlockGeometry }, -- par identifiant de bloc (Config/EconomySummit)
	Temporaries: { SummitTemporary }, -- échafaudages et tas : du 1er bloc au bloc qui achève le chalet
	ExitPoint: Vector3, -- repère du chalet : sortie des personnages déplacés
	LoungeBox: SummitBox, -- salon (repère du chalet) : soirée au coin du feu
	Emitters: { [string]: Vector3 }, -- repères Smoke_1, Smoke_2, Steam, Hearth (repli si le modèle n'en a pas)
	Cairn: Vector2, -- pierre d'Émile (mètres, vallée), entre les deux emplacements
	CairnAsset: string,
	CairnSize: Vector3, -- repli greybox (studs)
	Trail: { Vector2 }, -- sentier (mètres, vallée), de la gare du haut du télésiège d'Émile au replat
	RampFrom: number, -- index du premier point du sentier où le relief est modelé (avant : terrain existant)
	PoleAsset: string,
	PoleSize: Vector3,
	PoleSpacingMeters: number,
	PoleSideStuds: number, -- décalage des jalons vers la droite du sentier (bord)
	PoleFirstIndex: number, -- jalons posés à partir de ce point du sentier (le 1er tronçon traverse le couloir)
	Gate: Vector2, -- portillon (mètres, vallée), au départ du sentier
	GateAsset: string,
	GateSize: Vector3,
	Arrival: Vector2, -- « Y aller » : point d'arrivée sur le replat (mètres, vallée)
	ArrivalFacing: Vector2, -- direction du regard à l'arrivée (repère de la vallée)
	SignpostOffset: Vector2, -- poteau « Redescendre » (mètres, à côté de l'arrivée)
	Relief: SummitReliefConfig,
	FolderName: string, -- dossier du sommet dans Station
	-- Lot 2 (repère du chalet, studs) :
	Spyglass: Vector3, -- pied de la longue-vue du belvédère (repli : la pièce « Spyglass » du modèle Terrace)
	SpyglassEyeStuds: number, -- hauteur de l'œil au-dessus du pied
	VipGuest: Vector3, -- place de l'hôte de la suite VIP (sur la terrasse, devant la baie)
	VipGuestSize: Vector3, -- repli greybox de l'hôte (studs)
	GuideRadiusStuds: number, -- PadGuide : une plaque du sommet n'est guidée qu'à cette distance à plat (secret, D9)
}

local ValleyTemplate = require(script.Parent.ValleyTemplate)

local function box(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number): SummitBox
	return table.freeze({ center = Vector3.new(cx, cy, cz), size = Vector3.new(sx, sy, sz) })
end

-- Plaques (spec §4.1 ; plan de l'Art : la bande x de −8,5 à 8,5 devant les marches reste libre pour P1 et P2).
local P1 = Vector3.new(-4.25, 0, -20) -- gros œuvre (pied de l'escalier, à gauche)
local P2 = Vector3.new(4.25, 0, -20) -- aménagements extérieurs (à droite)
local P2_LOUNGE = Vector3.new(-6, 10, 0) -- salon : sur le plancher du 1er niveau de bois (y = 10)
local P2_SUITE = Vector3.new(6, 10, 0) -- suite : au pied de la mezzanine, dans le salon

local CORE_CLEAR = { box(0, 3, 2.5, 48, 6, 40) }

local Summit: SummitConfig = {
	Sites = { "Summit_A", "Summit_B" },
	-- Volumes de secours : plan de l'Art (summit_chalet_COMMUN.md) et tailles de la spec §6.2.
	Blocks = {
		Found = {
			asset = "Buildings/MET_SummitChalet_01_Foundation",
			appear = "Rise",
			interior = false,
			plate = P1,
			clear = CORE_CLEAR,
			placeholder = { box(0, 3, 2.5, 44, 6, 36) },
		},
		Frame = {
			asset = "Buildings/MET_SummitChalet_02_Frame",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = CORE_CLEAR,
			placeholder = { box(0, 20, 5, 44, 40, 30) },
		},
		Ground = {
			asset = "Buildings/MET_SummitChalet_03_Ground",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = CORE_CLEAR,
			placeholder = { box(0, 15, 2.5, 46, 12, 36) },
		},
		Terrace = {
			asset = "Buildings/MET_SummitChalet_04_Terrace",
			appear = "Rise",
			interior = false,
			plate = P2,
			clear = { box(-19.25, 1, -17, 21.5, 2, 14), box(19.25, 1, -17, 21.5, 2, 14) },
			placeholder = { box(-19.25, 1, -17, 21.5, 2, 14), box(19.25, 1, -17, 21.5, 2, 14) },
		},
		Floors = {
			asset = "Buildings/MET_SummitChalet_05_Floors",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = {},
			placeholder = { box(0, 29, 4, 50, 16, 36) },
		},
		Roof = {
			asset = "Buildings/MET_SummitChalet_06_Roof",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = {},
			placeholder = { box(0, 40, 5, 54, 10, 38) },
		},
		Spa = {
			asset = "Buildings/MET_SummitChalet_07_Spa",
			appear = "Rise",
			interior = false,
			plate = P2,
			clear = { box(23, 3, -17.5, 12, 5, 10) },
			placeholder = { box(23, 4, -17.5, 12, 5, 10) },
		},
		Chimneys = {
			asset = "Buildings/MET_SummitChalet_08_Chimneys",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = {},
			placeholder = { box(-18.5, 39.5, 9, 5, 17, 5), box(18.5, 39.5, 9, 5, 17, 5) },
		},
		Lounge = {
			asset = "Buildings/MET_SummitChalet_09_Lounge",
			appear = "Fade",
			interior = true,
			plate = P2_LOUNGE,
			clear = {},
			placeholder = { box(0, 20.5, 5, 40, 21, 26) },
		},
		Glass = {
			asset = "Buildings/MET_SummitChalet_10_Glass",
			appear = "Drop",
			interior = false,
			plate = P1,
			clear = {},
			placeholder = { box(0, 31.5, -10, 18, 21, 2) },
		},
		Suite = {
			asset = "Buildings/MET_SummitChalet_11_Suite",
			appear = "Fade",
			interior = true,
			plate = P2_SUITE,
			clear = {},
			placeholder = { box(0, 27, 11, 40, 12, 14) },
		},
	},
	-- Poses de l'Art (fiches scaffold_a, piles_a, piles_b) : repère du chalet, pivot au sol.
	Temporaries = {
		{
			asset = "Buildings/MET_SummitChalet_Scaffold_A",
			cframe = CFrame.new(-24.2, 0, 14) * CFrame.Angles(0, math.rad(-90), 0),
			size = Vector3.new(8, 20, 3.64),
		},
		{
			asset = "Buildings/MET_SummitChalet_Scaffold_A",
			cframe = CFrame.new(24.2, 0, 14) * CFrame.Angles(0, math.rad(90), 0),
			size = Vector3.new(8, 20, 3.64),
		},
		{
			asset = "Buildings/MET_SummitChalet_Scaffold_A",
			cframe = CFrame.new(-11, 0, 22.2),
			size = Vector3.new(8, 20, 3.64),
		},
		{
			asset = "Buildings/MET_SummitChalet_Scaffold_A",
			cframe = CFrame.new(9, 0, 22.2),
			size = Vector3.new(8, 20, 3.64),
		},
		{
			asset = "Buildings/MET_SummitChalet_Piles_A",
			cframe = CFrame.new(-28, 0, 3) * CFrame.Angles(0, math.rad(90), 0),
			size = Vector3.new(8.6, 2.4, 6.9),
		},
		{
			asset = "Buildings/MET_SummitChalet_Piles_B",
			cframe = CFrame.new(28, 0, 4) * CFrame.Angles(0, math.rad(90), 0),
			size = Vector3.new(7.8, 2.8, 6),
		},
	},
	ExitPoint = Vector3.new(0, 0, -30),
	LoungeBox = box(0, 20.5, 5, 40, 21, 26),
	Emitters = {
		Smoke_1 = Vector3.new(-18.5, 48, 9),
		Smoke_2 = Vector3.new(18.5, 48, 9),
		Steam = Vector3.new(23, 5, -17.5),
		Hearth = Vector3.new(-19, 11, 9),
	},
	Cairn = Vector2.new(0, 514),
	CairnAsset = "Props/MET_Summit_Cairn_A",
	CairnSize = Vector3.new(4, 5, 4),
	-- Sentier (≈ 260 m depuis le portillon, ≈ 35 s de marche) : la gare du haut du télésiège d'Émile
	-- (ValleyTemplate.Lines.EmileChair, -125 ; 330), le long du bord gauche du couloir (x = -156 m : marge plate du
	-- gabarit, hors de toute zone, sans bruit), puis une rampe en deux tronçons (virage ouvert, pente ≈ 18 %, la même
	-- dans les 6 vallées) dans le mur du cirque jusqu'au bord avant du replat, devant la pierre d'Émile.
	Trail = {
		Vector2.new(-132, 338), -- portillon, à côté de la gare du haut
		Vector2.new(-156, 346),
		Vector2.new(-156, 442), -- pied du mur du cirque (au-dessus du gabarit : début du relief modelé)
		Vector2.new(-30, 470),
		Vector2.new(-10, 500), -- bord avant du replat
	},
	RampFrom = 3,
	PoleAsset = "Props/MET_Summit_TrailPole_A",
	PoleSize = Vector3.new(0.6, 6, 0.6),
	PoleSpacingMeters = 13,
	PoleSideStuds = 9,
	PoleFirstIndex = 2,
	Gate = Vector2.new(-132, 338),
	GateAsset = "Props/MET_Summit_TrailGate_A",
	GateSize = Vector3.new(8, 5, 1),
	Arrival = Vector2.new(0, 504),
	ArrivalFacing = Vector2.new(0, 1),
	SignpostOffset = Vector2.new(4, 0),
	Relief = {
		Enabled = true,
		RuntimeFallback = true,
		PlateauHeightsMeters = ValleyTemplate.Sculpt.PlateauHeights, -- relief-3 : une par vallée (gelée)
		PlateauMin = Vector2.new(-84, 498),
		PlateauMax = Vector2.new(84, 538),
		FillDepthMeters = 40,
		AirHeightMeters = 250,
		TrailWidthStuds = 15,
		BermStuds = 4,
		MaxGrade = 0.2,
	},
	FolderName = "Summit",
	-- Belvédère : à gauche de la terrasse (60 × 15, z de -24 à -9), au bord avant (spec §1.1 bloc 4, plan §1.3).
	Spyglass = Vector3.new(-27, 2, -21),
	SpyglassEyeStuds = 5.5,
	VipGuest = Vector3.new(8, 2, -15),
	VipGuestSize = Vector3.new(2, 5.5, 1.2),
	-- ≈ le replat et son abord (plateau de 420 × 100 studs) : le guidage ne montre jamais le chantier depuis la vallée.
	GuideRadiusStuds = 260,
}

-- ===== Gel =====
for _, geometry in Summit.Blocks do
	-- clear et placeholder viennent souvent de box(), déjà gelés : ne geler que ce qui ne l'est pas.
	for _, key in { "clear", "placeholder" } do
		local t = (geometry :: any)[key]
		if type(t) == "table" and not table.isfrozen(t) then
			table.freeze(t)
		end
	end
	table.freeze(geometry)
end
for _, temporary in Summit.Temporaries do
	table.freeze(temporary)
end
table.freeze(Summit.Sites)
table.freeze(Summit.Blocks)
table.freeze(Summit.Temporaries)
table.freeze(Summit.Emitters)
table.freeze(Summit.Trail)
table.freeze(Summit.Relief)

assert(#Summit.Sites == 2, "[Config.Summit] deux emplacements (A et B)")
assert(Summit.RampFrom >= 2 and Summit.RampFrom < #Summit.Trail, "[Config.Summit] RampFrom")
assert(Summit.Relief.TrailWidthStuds >= 10, "[Config.Summit] sentier de 10 studs de large au moins (spec §2.2)")

return table.freeze(Summit)
