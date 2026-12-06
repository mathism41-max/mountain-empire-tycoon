--!strict
-- World : noms et conventions de la carte (MET_Map, vallées, zones), échelle du monde et constantes géométriques de la piste et du téléski. Propriétaire : lead-luau-developer.
-- Lu par ValleyService, SlopeService, LiftService (serveur) et BuildController (client). La carte elle-même est
-- créée dans la place par tools/studio/BuildGreybox.luau (outil autonome : il RECOPIE ces noms, à garder alignés).
-- docs/TechnicalArchitecture.md §1, §2, §8 quater.
--
-- ===== Conversion mètres <-> studs (jalon 4) =====
-- Le GDD et Config/Economy expriment les distances en MÈTRES (longueurs de piste 150-400 m, de téléski 150-350 m,
-- liaison aux gares 30 m, pylônes tous les 40 m). Le monde Roblox est en STUDS. Règle unique :
--   studs = mètres x StudsPerMeter        mètres = studs / StudsPerMeter
-- (World.MetersToStuds / World.StudsToMeters). Échelle PROVISOIRE StudsPerMeter = 1 (1 m de jeu = 1 stud,
-- échelle compressée : un avatar de 5 studs « mesure » 5 m), choisie pour que 6 vallées de pistes de 150 à
-- 400 m tiennent dans le budget mémoire mobile ; à confirmer par l'Art. Changer cette valeur change toutes
-- les longueurs mesurées : la greybox (gabarit en studs) devrait alors être agrandie du même facteur.
-- Les longueurs se mesurent en 3D sur le terrain (pente comprise), les distances de liaison et de portée à
-- plat dans le plan local (X, Z).

export type WorldConfig = {
	MapName: string, -- Workspace.<MapName>
	ValleysFolderName: string, -- MET_Map.<ValleysFolderName>.<ValleyPrefix><i>
	ValleyPrefix: string,
	ValleyCount: number,
	OriginName: string, -- Part ancrée invisible : repère local de la vallée (translation seule, DEC-011)
	SpawnName: string, -- Part : apparition du joueur
	StationName: string, -- Folder : la station reconstruite par le serveur
	ZonesName: string, -- Model (ModelStreamingMode Persistent) : Parts de zone
	DressingName: string, -- Model : décor « station abandonnée » des vallées libres
	ZoneTag: string, -- tag CollectionService des Parts de zone
	DressingStoreName: string, -- ServerStorage.<DressingStoreName> : décors rangés des vallées occupées
	StudsPerMeter: number, -- échelle (voir l'en-tête)
	RaycastHeight: number, -- hauteur (studs) au-dessus de l'Origin d'où part le rayon vertical de ToWorld
	RespawnDelay: number, -- secondes avant la réapparition après une mort (CharacterAutoLoads = false)
	-- Piste et téléski (jalon 4) : constantes géométriques techniques (studs), pas des valeurs de jeu.
	SlopeWidth: number, -- largeur du ruban de piste (studs), sauvegardée avec le tracé
	TrackSampleStep: number, -- pas d'échantillonnage du terrain le long d'un tracé (studs) : longueur, zone, ruban
	TrackMinSegment: number, -- longueur minimale d'un tronçon de piste à plat (studs) : points confondus refusés
	SlopeMinSegmentDrop: number, -- dénivelé minimal d'un tronçon (studs) pour qu'il « descende » (bruit du terrain)
	LiftMinRise: number, -- dénivelé minimal entre gare aval et gare amont (studs)
	-- Visiteurs (jalon 5, affichage client seulement ; PROVISOIRE, à placer avec l'Art) : points du repère local
	-- par lesquels les figurants arrivent à pied et repartent (bord bas du front de neige du gabarit greybox).
	DefaultBoundsMin: Vector2,
	DefaultBoundsMax: Vector2,
	VisitorEntrance: Vector2,
	VisitorExit: Vector2,
	-- Critère 19c (collisions, risques QA R1 à R3, 2026-12-06) : constantes techniques en studs.
	SpawnClearRadius: number, -- rayon de la zone interdite à la construction autour du Spawn (R1)
	AvatarClearance: number, -- marge autour d'un avatar : aucune emprise posée à moins de cette distance (R2)
	SpawnSearchStep: number, -- pas des anneaux de la recherche d'un point d'apparition libre (R1, stations anciennes)
	SpawnSearchRadius: number, -- rayon maximal de cette recherche
	MaxFootingDrop: number, -- écart de hauteur maximal du sol sous une emprise (centre + 4 coins) à la pose (R3)
	FootingSink: number, -- enfoncement de la base sous le sol du centre (pas de jour sous les murs)
	FoundationOverlap: number, -- la fondation remonte de N studs DANS la base (aucun joint visible)
	MetersToStuds: (meters: number) -> number,
	StudsToMeters: (studs: number) -> number,
}

local STUDS_PER_METER = 1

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
	RaycastHeight = 600,
	RespawnDelay = 3,
	SlopeWidth = 16,
	TrackSampleStep = 8,
	TrackMinSegment = 8,
	SlopeMinSegmentDrop = 0.5,
	LiftMinRise = 4,
	-- Gabarit (plan local X, Z) d'une vallée sans attributs BoundsMin / BoundsMax (mêmes valeurs que l'outil greybox) :
	-- contrôle minimal des zones (E3-03 c) et recherche de la vallée d'un personnage (réplication des visiteurs).
	DefaultBoundsMin = Vector2.new(-200, -120),
	DefaultBoundsMax = Vector2.new(200, 440),
	VisitorEntrance = Vector2.new(-30, -116),
	VisitorExit = Vector2.new(30, -116),
	-- R1 : le Spawn de la greybox, (0, -100) local, est DANS la zone Building. Un disque de 12 studs autour de lui
	-- reste libre : l'avatar (2 studs de large) en sort sans toucher un mur, la caméra n'est pas dans un toit.
	SpawnClearRadius = 12,
	-- R2 : un avatar R15 tient dans un cercle de ~1,5 stud ; 3 studs couvrent aussi le léger décalage entre la
	-- position vue par le serveur et celle du client.
	AvatarClearance = 3,
	SpawnSearchStep = 4,
	SpawnSearchRadius = 80,
	-- R3 : au-delà de 3 studs d'écart sous l'emprise, la pose est refusée (TooSteep) ; en deçà, la fondation
	-- visuelle reste courte et le côté amont s'enfonce de 1,5 stud au plus. Front de neige de la greybox : plat.
	MaxFootingDrop = 3,
	FootingSink = 0.2,
	FoundationOverlap = 0.5,
	MetersToStuds = function(meters: number): number
		return meters * STUDS_PER_METER
	end,
	StudsToMeters = function(studs: number): number
		return studs / STUDS_PER_METER
	end,
})

assert(World.StudsPerMeter > 0, "[Config.World] StudsPerMeter doit être > 0")

return World
