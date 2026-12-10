--!strict
-- World : noms et conventions de la carte (MET_Map, vallées, zones), échelle du monde et constantes géométriques de la piste et du téléski. Propriétaire : lead-luau-developer.
-- Lu par ValleyService, SlopeService, LiftService (serveur) et BuildController (client). La carte elle-même est
-- créée dans la place par tools/studio/BuildMountain.luau (phase 3 ; tools/studio/BuildGreybox.luau = ancienne
-- greybox, échelle 1) : outils autonomes qui RECOPIENT ces noms, à garder alignés.
-- docs/TechnicalArchitecture.md §1, §2, §8 quater, §8 nonies.
--
-- ===== Échelle : UNE seule constante, STUDS_PER_METER (phase 3, §8 nonies) =====
-- Le GDD et Config/Economy expriment les distances en MÈTRES de jeu (pistes 150-400 m, téléskis 150-350 m, liaison
-- aux gares 30 m, pylônes tous les 40 m). Le monde Roblox est en STUDS. Règle unique :
--   studs = mètres x StudsPerMeter        mètres = studs / StudsPerMeter
-- (World.MetersToStuds / World.StudsToMeters). StudsPerMeter = 2,5 (avant : 1). Les modèles du kit de l'Art sont à
-- l'échelle de l'avatar (1 stud = 0,28 m, soit 3,57 studs par mètre) : à 2,5, une distance de jeu paraît à 70 %
-- de sa taille « réelle » à côté des bâtiments (28 % à l'échelle 1), compression habituelle d'un jeu de gestion.
-- Ce qui suit l'échelle (mètres x StudsPerMeter) : le gabarit de la vallée (Config/ValleyTemplate : zones, Spawn,
-- entrée des visiteurs, tracé conseillé), la carte (BuildMountain), la portée de construction (Limits), les pas et
-- marges des tracés (ci-dessous, SlopeRules, LiftRules), la caméra de construction.
-- Ce qui NE suit PAS l'échelle (taille de l'avatar, studs) : emprises des bâtiments (Config/Buildings), gares,
-- pylônes et câbles (TrackModels), marges de collision R1 à R3 (ci-dessous), résolution du terrain (4 studs).
-- La carte enregistre son échelle (attribut StudsPerMeter de MET_Map) : ValleyService refuse une carte dont
-- l'échelle diffère de celle du code (relancer BuildMountain, ou remettre 1 et BuildGreybox pour revenir en arrière).
-- Les longueurs se mesurent en 3D sur le terrain (pente comprise), les distances de liaison et de portée à plat
-- dans le plan local (X, Z).

export type WorldConfig = {
	MapName: string, -- Workspace.<MapName>
	ValleysFolderName: string, -- MET_Map.<ValleysFolderName>.<ValleyPrefix><i>
	ValleyPrefix: string,
	ValleyCount: number,
	OriginName: string, -- Part ancrée invisible : repère local de la vallée (même relief partout, DEC-011)
	SpawnName: string, -- Part : apparition du joueur
	StationName: string, -- Folder : la station reconstruite par le serveur
	ZonesName: string, -- Model (ModelStreamingMode Persistent) : Parts de zone
	DressingName: string, -- Model : décor « station abandonnée » des vallées libres
	ZoneTag: string, -- tag CollectionService des Parts de zone
	DressingStoreName: string, -- ServerStorage.<DressingStoreName> : décors rangés des vallées occupées
	StudsPerMeter: number, -- échelle (voir l'en-tête)
	ScaleAttribute: string, -- attribut de MET_Map portant l'échelle de la carte (contrôlé par ValleyService)
	-- Attribut de MET_Map portant la version du relief écrit par BuildMountain (absent = « relief-1 », avant le relief
	-- modelé). Lu par ValleyTemplate.IsSculptedRelief (SummitService, SilhouetteRules.MaskZones, DistantViewController).
	ReliefVersionAttribute: string,
	ReliefLegacyVersion: string, -- version d'une carte sans attribut
	RaycastHeight: number, -- hauteur (studs) au-dessus de l'Origin d'où part le rayon vertical de ToWorld
	RespawnDelay: number, -- secondes avant la réapparition après une mort (CharacterAutoLoads = false)
	-- Piste et téléski (jalon 4) : constantes géométriques techniques (studs), pas des valeurs de jeu.
	-- Largeur VISUELLE du ruban (Art Bible §28.1, échelle de l'avatar, ne suit pas StudsPerMeter) : sauvegardée avec
	-- le tracé à la pose (SlopeWidthFor(couleur)) ; au rendu, jamais moins de SlopeMinWidth (les anciens tracés
	-- sauvegardés à 16 studs s'affichent à 32, la sauvegarde n'est pas réécrite).
	SlopeWidth: number, -- largeur par défaut (piste bleue)
	SlopeWidths: { [string]: number }, -- par couleur : Green, Blue, Red, Black
	SlopeMinWidth: number,
	SlopeWidthFor: (difficulty: string) -> number,
	TrackSampleStep: number, -- pas d'échantillonnage du terrain le long d'un tracé (studs) : longueur, zone, ruban
	TrackMinSegment: number, -- longueur minimale d'un tronçon de piste à plat (studs) : points confondus refusés
	SlopeMinSegmentDrop: number, -- dénivelé minimal d'un tronçon (studs) pour qu'il « descende » (bruit du terrain)
	LiftMinRise: number, -- dénivelé minimal entre gare aval et gare amont (studs)
	-- DEC-132 : désactivé, gardé pour les courses.
	SlopeStartGate: boolean, -- portique (arche) de départ en haut des pistes posé (TrackModels.CreateSlope)
	-- Gabarit de la vallée (Config/ValleyTemplate, mètres x StudsPerMeter, studs du plan local) : gabarit par défaut
	-- d'une vallée sans attributs BoundsMin / BoundsMax, points d'arrivée et de départ à pied des figurants (jalon 5,
	-- client seulement), tracé conseillé de la première piste (guide, client seulement).
	DefaultBoundsMin: Vector2,
	DefaultBoundsMax: Vector2,
	VisitorEntrance: Vector2,
	VisitorExit: Vector2,
	GuideSlope: { Vector2 },
	-- Critère 19c (collisions, risques QA R1 à R3, 2026-12-06) : constantes techniques en studs.
	SpawnClearRadius: number, -- rayon de la zone interdite à la construction autour du Spawn (R1)
	AvatarClearance: number, -- marge autour d'un avatar : aucune emprise posée à moins de cette distance (R2)
	SpawnSearchStep: number, -- pas des anneaux de la recherche d'un point d'apparition libre (R1, stations anciennes)
	SpawnSearchRadius: number, -- rayon maximal de cette recherche
	MaxFootingDrop: number, -- écart de hauteur maximal du sol sous une emprise (centre + 4 coins) à la pose (R3)
	FootingSink: number, -- enfoncement de la base sous le sol du centre (pas de jour sous les murs)
	TreeSink: number, -- DEC-068 : enfoncement du pivot d'un arbre sous le terrain le plus bas SOUS LE TRONC (marge)
	TrunkRadius: number, -- DEC-068 : demi-côté (studs) de la zone du tronc où l'on mesure le terrain
	FoundationOverlap: number, -- la fondation remonte de N studs DANS la base (aucun joint visible)
	MetersToStuds: (meters: number) -> number,
	StudsToMeters: (studs: number) -> number,
}

local ValleyTemplate = require(script.Parent.ValleyTemplate)

-- LA constante d'échelle (voir l'en-tête). 1 = ancienne greybox (tools/studio/BuildGreybox.luau).
local STUDS_PER_METER = 2.5

local function metersToStuds(meters: number): number
	return meters * STUDS_PER_METER
end

local SLOPE_WIDTHS = table.freeze({ Green = 48, Blue = 40, Red = 36, Black = 32 })
local SLOPE_MIN_WIDTH = 32

local template = ValleyTemplate.Scaled(STUDS_PER_METER)

local World: WorldConfig = table.freeze({
	MapName = "MET_Map",
	ValleysFolderName = "Valleys",
	ValleyPrefix = "Valley_",
	ValleyCount = 6,
	OriginName = "Origin",
	SpawnName = "Spawn",
	StationName = "Station",
	ZonesName = "Zones",
	DressingName = "Dressing_Abandoned",
	ZoneTag = "MET_BuildZone",
	DressingStoreName = "MET_DressingStore",
	StudsPerMeter = STUDS_PER_METER,
	ScaleAttribute = "StudsPerMeter",
	ReliefVersionAttribute = "ReliefVersion",
	ReliefLegacyVersion = "relief-1",
	-- Au-dessus du plus haut point d'un gabarit (crêtes : ~150 m) ; 600 studs au moins (valeur de l'échelle 1).
	RaycastHeight = math.max(600, metersToStuds(240)),
	RespawnDelay = 3,
	SlopeWidth = SLOPE_WIDTHS.Blue,
	SlopeWidths = SLOPE_WIDTHS,
	SlopeMinWidth = SLOPE_MIN_WIDTH,
	SlopeWidthFor = function(difficulty: string): number
		return (SLOPE_WIDTHS :: any)[difficulty] or SLOPE_WIDTHS.Blue
	end,
	-- Pas et seuils du tracé en mètres de jeu (identiques à l'échelle 1) : une piste se mesure de la même façon
	-- quelle que soit l'échelle. SlopeMinSegmentDrop reste en studs (bruit de mesure du terrain, 4 studs par voxel).
	TrackSampleStep = metersToStuds(8),
	TrackMinSegment = metersToStuds(8),
	SlopeMinSegmentDrop = 0.5,
	LiftMinRise = metersToStuds(4),
	-- Décision du créateur (2026-12-10) : portique de départ des pistes RETIRÉ (le panneau de difficulté et sa bâche
	-- restent) ; le portique payant de DEC-078 est abandonné. Aucun paiement, file, course (portes Config/Races en
	-- coordonnées) ni caméra n'en dépend : drapeau coupé = aucun modèle, aucun piquet, aucune collision, rien à payer
	-- (preuve : tests/unit/StartKit.spec, « DEC-132 »).
	-- DEC-132 : désactivé, gardé pour les courses (le créateur pourra le reprendre comme ligne de départ ; la suppression
	-- du code n'est pas validée). Ne pas rallumer sans décision.
	SlopeStartGate = false,
	DefaultBoundsMin = template.boundsMin,
	DefaultBoundsMax = template.boundsMax,
	VisitorEntrance = template.visitorEntrance,
	VisitorExit = template.visitorExit,
	GuideSlope = table.freeze(template.guideSlope),
	-- R1 : le Spawn du gabarit, (8, -78 m) local depuis DEC-053, est DANS la zone Building. Un disque de 12 studs autour de lui
	-- reste libre : l'avatar (2 studs de large) en sort sans toucher un mur, la caméra n'est pas dans un toit.
	SpawnClearRadius = 12,
	-- R2 : un avatar R15 tient dans un cercle de ~1,5 stud ; 3 studs couvrent aussi le léger décalage entre la
	-- position vue par le serveur et celle du client.
	AvatarClearance = 3,
	SpawnSearchStep = 4,
	SpawnSearchRadius = 80,
	-- R1 à R3 : tailles de l'avatar et des bâtiments, en studs, indépendantes de StudsPerMeter.
	-- R3 : au-delà de 3 studs d'écart sous l'emprise, la pose est refusée (TooSteep) ; en deçà, la fondation
	-- visuelle reste courte et le côté amont s'enfonce de 1,5 stud au plus. Front de neige du gabarit : plat.
	MaxFootingDrop = 3,
	FootingSink = 0.2,
	TreeSink = 0.5,
	TrunkRadius = 1.2,
	FoundationOverlap = 0.5,
	MetersToStuds = metersToStuds,
	StudsToMeters = function(studs: number): number
		return studs / STUDS_PER_METER
	end,
})

assert(World.StudsPerMeter > 0, "[Config.World] StudsPerMeter doit être > 0")
-- relief-3 : une hauteur de replat par vallée (ValleyTemplate.Sculpt.PlateauHeights).
assert(
	ValleyTemplate.SculptValleyCount == World.ValleyCount,
	"[Config.World] ValleyTemplate.Sculpt.PlateauHeights : une hauteur par vallée attendue"
)

return World
