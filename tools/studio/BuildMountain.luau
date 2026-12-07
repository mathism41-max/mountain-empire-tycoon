--!strict
-- BuildMountain : outil Studio (mode Édition) qui crée la carte de la phase 3, Workspace.MET_Map (massif commun, 6 vallées, contreforts, horizon) et son terrain, puis règle la lumière. Propriétaire : lead-luau-developer.
--
-- USAGE (accord du propriétaire requis : modification de la place, .claude/rules/safety-and-permissions.md) :
--   place de test MET_Sandbox ouverte en mode Édition (pas en Play), coller TOUT ce fichier dans execute_luau
--   (contexte plugin). Par défaut l'outil travaille en arrière-plan (RUN_IN_BACKGROUND) : l'appel rend la main
--   tout de suite, la progression et le résumé final sont dans la Sortie (« [BuildMountain] ») et dans l'attribut
--   Workspace.MET_BuildMountainStatus. Quand il vaut « terminé : … », ENREGISTRER la place (Ctrl + S).
--   Contrôle : execute_luau `return workspace:GetAttribute("MET_BuildMountainStatus")`.
-- Retour arrière : remettre Config/World.StudsPerMeter = 1 puis lancer tools/studio/BuildGreybox.luau (il efface
--   cette carte grâce aux attributs TerrainMin / TerrainMax). La lumière d'origine est gardée en attributs
--   MET_Backup_<Propriété> sur Lighting (voir docs/TechnicalArchitecture.md §8 nonies pour la restaurer).
--
-- Autonome : aucun require des modules du jeu. Les noms recopient src/shared/Config/World.luau et
-- src/shared/Types/ClientContract.luau ; le bloc « RELIEF » recopie src/shared/Config/ValleyTemplate.luau à
-- l'identique (contrôle : py -I tools/studio/check_relief_sync.py). Si ReplicatedStorage.Shared.Config.World
-- existe (Rojo connecté), son StudsPerMeter est comparé à SCALE et l'outil s'arrête s'ils diffèrent.
-- Sûreté : refuse de tourner en Play ; refuse si une Station de l'ancienne carte contient quelque chose (les
-- stations des joueurs ne sont jamais touchées) ; aucun DataStore. Seuls MET_Map, la région de terrain de
-- TERRAIN_MIN..TERRAIN_MAX (et celle de l'ancienne MET_Map), la lumière (si APPLY_LIGHTING) et les couleurs des
-- matières du terrain sont modifiés. Tout terrain qui se trouvait dans ces régions est remplacé.
-- Déterministe : aucun hasard (bruit math.noise et graines fixes) ; deux exécutions donnent la même carte.
--
-- ===== Disposition (mètres de jeu ; studs = mètres x SCALE, 2,5 : docs/TechnicalArchitecture.md §8 nonies) =====
-- - Massif commun au centre : arête est-ouest décalée de 40 m vers le nord, face nord raide et rocheuse, face sud
--   plus douce ; sommet principal (≈ 330 m au-dessus des fronts de neige, x ≈ -150 m) asymétrique (face ouest
--   raide), sommet secondaire (≈ 275 m), épaule ouest, deux cols ; côtes et couloirs sur les faces (Art §27.2).
-- - 6 vallées identiques (gabarit ValleyTemplate, DEC-011) en 2 rangées de 3 (colonnes x = -400, 0, 400 m) :
--   vallées 1 à 3 au sud (Origin z ≈ -621 m), 4 à 6 au nord (z ≈ +621 m) TOURNÉES DE 180° : chaque versant monte
--   vers le massif. Relief identique au voxel près (origines sur la grille de 4 studs, demi-tour exact).
-- - Hors des gabarits : raccord doux (60 m) au massif (maximum adouci), bruit de relief ; au bord de la carte,
--   contreforts qui remontent (+45 m environ) et cachent le bord du terrain (Art §27.2.7).
-- - Horizon (Model Persistent, sans collision ni ombre) : un anneau proche (14 sommets, 250 à 450 m au-delà du
--   bord) et un anneau lointain (18 chaînes, 1 300 à 1 900 m au-delà) ; modèles de l'Art
--   ReplicatedStorage.MET_Assets.Horizon.<Nom> s'ils sont importés (MeshParts en RenderFidelity Precise, chaque
--   Model en LevelOfDetail Disabled), sinon formes simples (blocs tournés). La silhouette maillée du massif
--   (Horizon.MassifSilhouetteMesh, posée par l'Art) est conservée telle quelle à chaque reconstruction.
-- - Terrain : voxels de 4 studs, PLEIN de la surface jusqu'au bas de la région (correctif du 2026-12-06 : une
--   croûte creuse disparaissait aux niveaux de détail lointains du moteur, massif troué et caméra de construction
--   face au vide) ; dans chaque bloc, WriteVoxels de CRUST studs sous la colonne la plus basse jusqu'au sommet,
--   puis FillRegion en roche en dessous (intérieur uniforme, bien compressé par le moteur). Matières selon la pente et l'altitude (Art §27.3) : Snow, Slate (taches
--   30-42°), Rock (42-55°), Basalt (> 55°), Glacier (> 75 % de la hauteur du massif, < 30°) ; fronts de neige et
--   couloirs toujours en Snow.
-- - Forêt (VEGETATION, phase 3) : sapins sur les versants, règles du bloc « FOREST » recopié à l'identique de
--   src/shared/Utilities/ForestRules.luau (testé par tests/unit/Forest.spec) : densité selon l'altitude et la pente,
--   limite des arbres à 57,5 % de la hauteur du massif (Art §27.2.6) avec une bande de sapins couchés par le vent,
--   jamais dans les fronts de neige, les couloirs de piste et de téléski (zones + marge) ni à moins de 70 m d'un Spawn.
--   Modèles de l'Art ReplicatedStorage.MET_Assets.Vegetation.MET_Tree_<Genre> s'ils sont importés, sinon repli léger
--   (3 pièces : tronc, étage, pointe). Un Model par sapin en ModelStreamingMode Atomic (pas Persistent : chargé avec le
--   rayon de streaming, jamais à moitié), dans MET_Map.Forest. Collisions : seul le tronc (pièces *_Bark du kit, tronc
--   du repli) bloque l'avatar (TREE_TRUNK_COLLISION) ; aiguilles et neige sans collision ni requête (critère 19).
--   Budget : au plus MAX_TREES sapins (3 pièces chacun), compte, pièces et triangles estimés dans le résumé.
--   Décor des vallées libres (Dressing_Abandoned) : 6 sapins enneigés autour de la cabane et du panneau.
-- - Relancer SANS refaire le terrain : VEGETATION_ONLY = true remplace seulement MET_Map.Forest et les sapins des
--   décors (la carte, le terrain, l'horizon et la lumière ne sont pas touchés ; carte de même échelle exigée).
-- - Relief modelé (RELIEF_VERSION « relief-3 », DEC-062, bloc RELIEF : TEMPLATE.Sculpt) : replat du grand chalet
--   (hauteur PAR VALLÉE, Sculpt.PlateauHeights[place.index]), rampe du sentier, village de montagne (terrasses,
--   Grand-Rue <= 13 %, voie ferrée à -22 m arrêtée aux façades des portails, parvis, crête au-dessus des tunnels). Appliqué EN
--   DERNIER (après le massif et les contreforts) avec les formes des 6 vallées (raccord continu entre vallées et entre
--   rangées) ; le terrain naturel n'est que borné par les talus (rien ne bouge ailleurs ; contrôle des emprises :
--   py -I tools/studio/check_relief_footprints.py). Dans les formes : toujours Snow ; forêt écartée (ZoneClearance).
--   Attribut MET_Map.ReliefVersion (absent = « relief-1 ») : lu par SummitService (modelage provisoire au démarrage
--   seulement si la carte est plus ancienne).
-- - RELIEF_ONLY = true : sur la carte existante (mountain-1, relief-1, relief-2 ou relief-3), réécrit SEULEMENT les blocs
--   de terrain qui changent (relief de la version de la carte, naturel ou PREVIOUS_SCULPTS, contre relief du code,
--   bordure comprise), puis la forêt et les
--   sapins des décors. Vallées, Stations, décors, horizon (dont MassifSilhouetteMesh), lumière, rayon de streaming :
--   intacts. Procédure : docs/TechnicalArchitecture.md §8 octovicies (« Relief intégré à la carte »).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

-- ===== Réglages =====
local SCALE = 2.5 -- = Config/World.StudsPerMeter (STUDS_PER_METER), à garder aligné
local RUN_IN_BACKGROUND = true -- false : l'appel attend la fin et renvoie le résumé
local APPLY_LIGHTING = true -- lumière, atmosphère, ciel et effets de l'Art Bible §27.4 (propriétés seulement)
-- Rayon de streaming (Workspace.StreamingTargetRadius) ; nil = ne pas toucher. 3 072 depuis le 2026-12-07 (mesures du
-- Studio Director, MET_Sandbox, Play, vallée 1, docs/reports/rendu-lointain/) : au défaut de 1 024, le terrain
-- manquait au-delà de ≈ 1 400 studs du Spawn (rayons : 4/8 à 1 400, 0/8 à 2 000) et 529 sapins étaient chargés ;
-- à 3 072, terrain jusqu'au sommet du massif, 1 889 sapins, mémoire client +18 Mo TerrainVoxels, +10 Mo
-- GraphicsTerrain, +9 Mo PhysicsParts, instances 3 750 -> 9 461 (PC). StreamingMinRadius 64, IntegrityMode
-- PauseOutsideLoadedArea et StreamOutBehavior Opportunistic : inchangés. Mobile : à mesurer par le QA (§6).
-- Le moteur ne DESSINE pas le terrain au-delà de ≈ 1 400-1 500 studs (qualité max) / ≈ 700 (qualité basse), quel que
-- soit ce rayon : la brume par préréglage (Controllers/DistantViewController) cache cette coupure.
local STREAMING_TARGET_RADIUS: number? = 3072
-- Silhouette du massif en Parts (WedgePart) juste SOUS le terrain : invisible quand le terrain est affiché, elle
-- garde le massif visible quand le client n'affiche pas le terrain lointain (distance de rendu du terrain limitée
-- selon la qualité graphique, constat du 2026-12-06). false : pas de silhouette.
-- false depuis le 2026-12-07 (DEC-044) : remplacée par la silhouette MAILLÉE de l'Art, Model
-- MET_Map.Horizon.MassifSilhouetteMesh (20 MeshParts, asset 125932037538758, posée par
-- tools/blender/finish_massif_silhouette_studio.luau puis pièces tournées de 180° autour de Y dans Studio). Ce Model
-- n'est PAS construit par l'outil : une reconstruction de la carte le met de côté et le replace tel quel (même
-- position) dans le nouvel Horizon (voir run()). Remettre true seulement si ce Model est retiré de la place.
local MASSIF_SILHOUETTE = false
local MASSIF_SILHOUETTE_MESH = "MassifSilhouetteMesh" -- Model de l'Art conservé à chaque reconstruction
-- Forêt de sapins (règles FOREST). VEGETATION_ONLY : ne refait QUE la forêt et les sapins des décors, sur la carte
-- existante (même échelle) ; le terrain n'est pas réécrit.
local VEGETATION = true
local VEGETATION_ONLY = false
-- Relief modelé seul (voir l'en-tête) : blocs de terrain changés + forêt ; prioritaire sur VEGETATION_ONLY.
local RELIEF_ONLY = false
local MAX_TREES = 3500 -- budget : 3 pièces par sapin (kit ou repli), ≤ 10 500 pièces
local TREE_TRUNK_COLLISION = true -- le tronc bloque l'avatar ; false : aucun sapin ne bloque

-- ===== Noms (alignés sur Config/World et ClientContract) =====
local MAP_NAME = "MET_Map"
local VALLEYS_FOLDER = "Valleys"
local VALLEY_PREFIX = "Valley_"
local ZONE_TAG = "MET_BuildZone"
local SCALE_ATTRIBUTE = "StudsPerMeter"
local STATUS_ATTRIBUTE = "MET_BuildMountainStatus"
local VERSION = "mountain-1" -- structure de la carte (vallées, horizon) ; le relief a sa propre version (RELIEF_VERSION)
local RELIEF_ATTRIBUTE = "ReliefVersion" -- = Config/World.ReliefVersionAttribute
local RELIEF_LEGACY = "relief-1" -- carte sans l'attribut
local ASSETS_FOLDER, HORIZON_FOLDER = "MET_Assets", "Horizon"
local VEGETATION_FOLDER, FOREST_NAME, DRESSING_TREES_NAME = "Vegetation", "Forest", "Trees"
local FOREST_VERSION = "forest-1"

-- ===== Terrain =====
local GROUND_Y = 4 -- hauteur monde des fronts de neige (au-dessus d'une Baseplate par défaut)
local RES = 4 -- studs par voxel
local CHUNK = 32 -- voxels par côté d'un bloc d'écriture (128 studs)
local CRUST = 20 -- studs écrits par WriteVoxels sous la colonne la plus basse d'un bloc (en dessous : FillRegion)
local INTERIOR = Enum.Material.Rock -- intérieur plein, jamais visible
local YIELD_BUDGET = 0.03 -- secondes de calcul entre deux task.wait()

-- >>> RELIEF (bloc recopié à l'identique dans tools/studio/BuildMountain.luau ; tools/studio/check_relief_sync.py)
local TEMPLATE = {
	BoundsMin = Vector2.new(-200, -120),
	BoundsMax = Vector2.new(200, 440),
	-- DEC-053 : 12,6 m de la 1re plaque (PadWork, 12, -66) au lieu de 36 m (ancien Spawn : 0, -100).
	Spawn = Vector2.new(8, -78),
	VisitorEntrance = Vector2.new(-30, -116),
	VisitorExit = Vector2.new(30, -116),
	-- Rectangles du plan local (min, max). Building : contient l'ancien front de neige de la greybox (studs à
	-- l'échelle 1) pour qu'une ancienne sauvegarde de test ne parte pas en quarantaine.
	Zones = {
		{ kind = "Building", min = Vector2.new(-150, -112), max = Vector2.new(150, -3) },
		{ kind = "Slope", min = Vector2.new(-150, 0), max = Vector2.new(20, 432) },
		{ kind = "Lift", min = Vector2.new(40, 0), max = Vector2.new(100, 432) },
		-- Alpha, lot 2 (DEC-029 point 3) : 2e couloir de remontée (télésiège), côté gauche, ENTIÈREMENT dans la zone
		-- Slope (déjà plate en travers et sans bruit) : le relief ne change pas (terrain déjà généré inchangé). Le
		-- télésiège passe au-dessus des pistes ; une piste peut y être tracée.
		{ kind = "Lift", min = Vector2.new(-150, 0), max = Vector2.new(-100, 432) },
	},
	-- Profil en long du fond (z, hauteur) en mètres, interpolé linéairement puis adouci (ProfileFillet).
	Profile = { { -120, 0 }, { 40, 0 }, { 160, 16 }, { 300, 52 }, { 400, 68 }, { 440, 68 } },
	ProfileFillet = 20,
	-- Tracé conseillé de la première piste (≈ 316 m, bleue) : celui de la greybox, vérifié en jeu (§8 quater).
	GuideSlope = { Vector2.new(18, 300), Vector2.new(-40, 200), Vector2.new(-20, 100), Vector2.new(18, 15) },
	FlatMargin = 8,
	NoiseRamp = 30,
	NoiseAmplitude = 9,
	CrestLeftInner = -165,
	CrestRightInnerFront = 160,
	CrestRightInnerSlope = 120,
	CrestRightBlendFrom = 0,
	CrestRightBlendTo = 40,
	CrestHeightFront = 30,
	CrestHeightTop = 72,
	HeadwallHeight = 55,
	HeadwallRun = 130,
	SkirtDrop = 25,
	SkirtRun = 170,
	NoiseSeed = 17.31,
	-- Version du relief (attribut ReliefVersion de MET_Map, posé par BuildMountain). « relief-1 » (ou absent) : carte
	-- d'origine ; « relief-2 » (DEC-062) : replat du grand chalet à 96 m, rampe du sentier et village modelés ;
	-- « relief-3 » : hauteur du replat PAR VALLÉE, talus du sommet <= 50°, tranchée de la voie arrêtée aux portails.
	ReliefVersion = "relief-3",
	-- Relief MODELÉ hors du gabarit (mètres, repère de la vallée). Chaque forme impose sa hauteur dedans ; autour, le
	-- terrain naturel est seulement BORNÉ par deux talus (déblai au-dessus, remblai au-dessous) : rien ne bouge là où il
	-- est déjà entre les deux. Talus = liste { début (m depuis le bord de la forme), pente (m/m) } : la pente change à
	-- chaque début avec un raccord arrondi de Shoulder m (pied du talus arrondi, jamais de marche). Rugosité : la
	-- hauteur d'un talus varie de ±Roughness (bruit de RoughScale m) pour casser les plans. Au-delà de Reach m, une
	-- forme ne borne plus rien (remontée de ReachRise m sur ReachRun m, puis ignorée).
	Sculpt = {
		-- Grand chalet (= Config/Summit.Relief et Config/Summit.Trail[RampFrom..], test Relief.spec).
		PlateauMin = Vector2.new(-84, 498),
		PlateauMax = Vector2.new(84, 538),
		-- relief-3 : hauteur du replat (m) de CHAQUE vallée (index de MET_Map.Valleys.Valley_<i>, 1 à 3 au sud, 4 à 6 au
		-- nord tournées de 180°). Équité entre vallées : même replat, même rampe (même axe, même longueur), pente de la
		-- rampe à ±1 point de celle de relief-2 (17,15 %) ; dans cette fenêtre, la hauteur qui réduit le plus le déblai et
		-- le remblai de la vallée (choix : py -I tools/studio/choose_plateau_heights.py).
		PlateauHeights = { 97.6, 97.6, 97.6, 97.6, 97.6, 97.6 },
		Ramp = { Vector2.new(-156, 442), Vector2.new(-30, 470), Vector2.new(-10, 500) },
		RampHalfWidth = 3, -- m : 15 studs praticables (Summit.Relief.TrailWidthStuds) à 2,5 studs/m
		BermWidth = 3, -- m : bourrelet de neige douce de chaque côté du sentier
		BermHeight = 0.8,
		BermFade = 6, -- m : bourrelet nul aux deux bouts d'un tronçon (aucune bosse en travers du sentier)
		-- Village de montagne (docs/design/VILLAGE.md v1.0 §2.2) : terrasses le long de la Grand-Rue (x = 0), pente
		-- <= 13 % (profil adouci par moyenne glissante : jamais plus raide que son tronçon le plus raide, 12,8 %).
		VillageMin = Vector2.new(-150, -375),
		VillageMax = Vector2.new(150, -120),
		VillageProfile = { { -375, -22 }, { -330, -22 }, { -236, -10 }, { -200, -10 }, { -122, 0 } },
		VillageFillet = 4,
		-- Voie ferrée (VILLAGE.md §2.2) : tranchée à -22 m entre les plans des façades des portails de tunnel
		-- (RailFrom.X et RailTo.X, ±185 m) ; RailEnds = "Portal" : rien au-delà de ces plans (relief-2 : "Round", bouts
		-- arrondis qui rejoignaient la tranchée de la vallée voisine). Fiche de l'Art :
		-- assets/models/village/tunnel_portal_FICHE.md (parvis entre les murs en aile, 12,4 m de haut).
		RailFrom = Vector2.new(-185, -358),
		RailTo = Vector2.new(185, -358),
		RailHalfWidth = 4,
		RailHeight = -22,
		RailEnds = "Portal",
		-- Parvis plat au niveau du rail devant chaque façade : demi-largeur PortalApronHalf contre la façade,
		-- PortalApronHalfFront à PortalApronDepth m devant (faces intérieures des murs en aile).
		PortalApronDepth = 8.8,
		PortalApronHalf = 8.4,
		PortalApronHalfFront = 11.9,
		-- Derrière chaque façade : remblai seul (jamais de déblai) à PortalCover m au-dessus du rail sur PortalBackDepth m
		-- de profondeur et PortalBackHalf m de part et d'autre du rail (crête d'environ 15 m, VILLAGE.md §2.2) ; sans
		-- effet à plus de PortalBackLimit m derrière la façade (milieu de la crête entre deux vallées voisines : le
		-- remblai d'une vallée ne déborde jamais dans la tranchée de sa voisine).
		PortalBackDepth = 10,
		PortalBackHalf = 13.4,
		PortalBackLimit = 15,
		PortalCover = 15,
		Shoulder = 8,
		-- Sommet (relief-3) : tablier de neige à 27° (15 m), 42° jusqu'à 30 m, 58° jusqu'à 45 m, puis roche à 70° : avec la
		-- rugosité, aucune paroi de déblai au-dessus de ≈ 73° (roche naturelle du massif : 72 à 78°) ; relief-2 : 81°.
		-- Des parois <= 50° partout ({ { 0, 0.5 }, { 15, 0.8 } }) creusent l'arête de 120 à 175 m et rasent le sommet
		-- principal (357 -> 208 m) : arbitrage du créateur (check_relief_footprints.py donne les chiffres).
		SummitCut = { { 0, 0.5 }, { 15, 0.9 }, { 30, 1.6 }, { 45, 2.75 } },
		SummitFill = { { 0, 0.5 }, { 20, 0.9 } },
		VillageCut = { { 0, 0.5 }, { 40, 1 } },
		VillageFill = { { 0, 0.5 }, { 20, 0.9 } },
		RailCut = { { 0, 1 } },
		Roughness = 0.1,
		RoughScale = 35,
		RoughSeed = 5.43,
		-- Garde (sommet seulement) : l'effet des formes du sommet s'efface de GuardStart à GuardStart + GuardRun m des
		-- zones du gabarit (remblai de la rampe qui déborderait sur le haut des pistes) ; nul à moins de GuardStart m.
		GuardStart = 1,
		GuardRun = 8,
		Reach = 300,
		ReachRun = 40,
		ReachRise = 600,
	},
}

local function reliefSmooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Primitive d'un profil { z, h } linéaire par morceaux, z croissant (prolongé par des constantes), pour l'adoucir par
-- moyenne glissante.
local function reliefPrimitive(profile: { { number } }, z: number): number
	local first, last = profile[1], profile[#profile]
	if z <= first[1] then
		return first[2] * (z - first[1])
	end
	local total = 0
	for index = 2, #profile do
		local z0, h0 = profile[index - 1][1], profile[index - 1][2]
		local z1, h1 = profile[index][1], profile[index][2]
		if z <= z1 then
			local t = z - z0
			return total + h0 * t + (h1 - h0) * t * t / (2 * (z1 - z0))
		end
		total += (h0 + h1) * (z1 - z0) / 2
	end
	return total + last[2] * (z - last[1])
end

-- Hauteur du fond (mètres) à la cote z (mètres) : profil adouci + mur de cirque en haut + descente en bas.
local function reliefFloor(z: number): number
	local r = TEMPLATE.ProfileFillet
	local h = (reliefPrimitive(TEMPLATE.Profile, z + r) - reliefPrimitive(TEMPLATE.Profile, z - r)) / (2 * r)
	local top, bottom = TEMPLATE.BoundsMax.Y, TEMPLATE.BoundsMin.Y
	if z > top then
		h += TEMPLATE.HeadwallHeight * reliefSmooth((z - top) / TEMPLATE.HeadwallRun)
	elseif z < bottom then
		h -= TEMPLATE.SkirtDrop * reliefSmooth((bottom - z) / TEMPLATE.SkirtRun)
	end
	return h
end

-- Crêtes latérales (mètres) : 0 dans le fond, hauteur pleine au bord du gabarit (et au-delà).
local function reliefCrest(x: number, z: number): number
	local minX, maxX = TEMPLATE.BoundsMin.X, TEMPLATE.BoundsMax.X
	local bottom, top = TEMPLATE.BoundsMin.Y, TEMPLATE.BoundsMax.Y
	local height = TEMPLATE.CrestHeightFront
		+ (TEMPLATE.CrestHeightTop - TEMPLATE.CrestHeightFront) * math.clamp((z - bottom) / (top - bottom), 0, 1)
	if z < bottom then
		height *= 1 - 0.5 * reliefSmooth((bottom - z) / 200)
	end
	local left = TEMPLATE.CrestLeftInner
	local blend =
		reliefSmooth((z - TEMPLATE.CrestRightBlendFrom) / (TEMPLATE.CrestRightBlendTo - TEMPLATE.CrestRightBlendFrom))
	local right = TEMPLATE.CrestRightInnerFront
		+ (TEMPLATE.CrestRightInnerSlope - TEMPLATE.CrestRightInnerFront) * blend
	if x < left then
		return height * reliefSmooth((left - x) / (left - minX))
	elseif x > right then
		return height * reliefSmooth((x - right) / (maxX - right))
	end
	return 0
end

-- Distance (mètres, à plat) au rectangle [min, max] ; 0 dedans.
local function reliefRectDistance(x: number, z: number, min: Vector2, max: Vector2): number
	local dx = math.max(min.X - x, 0, x - max.X)
	local dz = math.max(min.Y - z, 0, z - max.Y)
	return math.sqrt(dx * dx + dz * dz)
end

-- Distance à la partie protégée (zones + FlatMargin) : plate en travers et sans bruit.
local function reliefProtectedDistance(x: number, z: number): number
	local best = math.huge
	local margin = TEMPLATE.FlatMargin
	for _, zone in TEMPLATE.Zones do
		local d = reliefRectDistance(x, z, zone.min, zone.max) - margin
		if d < best then
			best = d
		end
	end
	-- Bande entre le couloir de piste et celui de remontée (même profil que les couloirs).
	local gap = reliefRectDistance(x, z, Vector2.new(20, 0), Vector2.new(40, 432)) - margin
	return math.max(0, math.min(best, gap))
end

local function reliefFbm(x: number, z: number): number
	local total, amplitude, frequency = 0, 1, 1 / 70
	for octave = 1, 3 do
		total += amplitude * math.noise(
			x * frequency + 0.37 * octave,
			z * frequency - 0.71 * octave,
			TEMPLATE.NoiseSeed
		)
		amplitude *= 0.5
		frequency *= 2.1
	end
	return total
end

-- Bruit périodique en X (période = largeur du gabarit) : deux vallées voisines se raccordent exactement.
local function reliefTiledNoise(x: number, z: number): number
	local width = TEMPLATE.BoundsMax.X - TEMPLATE.BoundsMin.X
	local u = math.clamp(x - TEMPLATE.BoundsMin.X, 0, width)
	return ((width - u) * reliefFbm(u, z) + u * reliefFbm(u - width, z)) / width
end

-- Hauteur locale (mètres) au point (x, z) du repère de la vallée (mètres), définie partout (gabarit et au-delà).
local function reliefHeightMeters(x: number, z: number): number
	local mask = reliefSmooth(reliefProtectedDistance(x, z) / TEMPLATE.NoiseRamp)
	local noise = if mask > 0 then TEMPLATE.NoiseAmplitude * mask * reliefTiledNoise(x, z) else 0
	return reliefFloor(z) + reliefCrest(x, z) + noise
end

-- ----- Relief modelé : replat du grand chalet, rampe du sentier, village (TEMPLATE.Sculpt) -----
-- Toutes les fonctions prennent le jeu de formes `sculpt` (TEMPLATE.Sculpt, ou une version plus ancienne recopiée
-- par BuildMountain pour comparer la carte existante au relief du code : RELIEF_ONLY).

type ReliefSculpt = typeof(TEMPLATE.Sculpt)
local SCULPT: ReliefSculpt = TEMPLATE.Sculpt

-- Enveloppe des talus en un point : la hauteur finale est bornée par cut (au-dessus) et fill (au-dessous) ; near =
-- distance (m) à la forme la plus proche (0 dedans, math.huge si aucune n'agit ici) ; guard : une forme du sommet agit
-- ici (garde des zones du gabarit) ; pin / pinRank : hauteur exacte imposée DANS une forme prioritaire (replat 2,
-- couloir de la rampe 1 ; 0 = aucune), jamais déplacée par les talus d'une forme voisine.
type ReliefEnvelope = { cut: number, fill: number, near: number, guard: boolean, pin: number, pinRank: number }

-- Fond du village (m) à la cote z : VillageProfile adouci (moyenne glissante sur 2 × VillageFillet m).
local function reliefVillageFloor(z: number, sculpt: ReliefSculpt?): number
	local sc = sculpt or SCULPT
	local r = sc.VillageFillet
	return (reliefPrimitive(sc.VillageProfile, z + r) - reliefPrimitive(sc.VillageProfile, z - r)) / (2 * r)
end

local function reliefInRect(p: Vector2, min: Vector2, max: Vector2): boolean
	local e = 1e-9
	return p.X >= min.X - e and p.X <= max.X + e and p.Y >= min.Y - e and p.Y <= max.Y + e
end

-- Position 0..1 où le segment [a, b] entre dans le rectangle [min, max] (a dehors, b dedans), nil sinon.
local function reliefRectEntry(a: Vector2, b: Vector2, min: Vector2, max: Vector2): number?
	if reliefInRect(a, min, max) or not reliefInRect(b, min, max) then
		return nil
	end
	local best = 1
	for _, bound in { { a.X, b.X, min.X }, { a.X, b.X, max.X }, { a.Y, b.Y, min.Y }, { a.Y, b.Y, max.Y } } do
		if bound[2] ~= bound[1] then
			local t = (bound[3] - bound[1]) / (bound[2] - bound[1])
			if t >= 0 and t <= best and reliefInRect(a:Lerp(b, t), min, max) then
				best = t
			end
		end
	end
	return best
end

-- Axe de la rampe (Sculpt.Ramp + le point où il entre dans le replat) et hauteurs (m) de ses points pour un replat à
-- `plateauHeight` : départ sur le relief du gabarit, pente constante sur la longueur à plat jusqu'au BORD du replat,
-- puis plateauHeight (la règle de Utilities/SummitGeometry.TrailHeights, qui atteint le replat au dernier point du
-- sentier, 2,4 m plus loin : écart <= 0,5 m, test Relief.spec). Même axe dans les 6 vallées.
local function reliefRampPath(sculpt: ReliefSculpt, plateauHeight: number): ({ Vector2 }, { number })
	local points = sculpt.Ramp
	local path = { points[1] }
	for index = 2, #points do
		local entry = reliefRectEntry(points[index - 1], points[index], sculpt.PlateauMin, sculpt.PlateauMax)
		if entry and entry > 0 and entry < 1 then
			table.insert(path, points[index - 1]:Lerp(points[index], entry))
		end
		table.insert(path, points[index])
	end
	local lengths = { 0 }
	local toPlateau: number? = nil
	for index = 2, #path do
		lengths[index] = lengths[index - 1] + (path[index] - path[index - 1]).Magnitude
		if toPlateau == nil and reliefInRect(path[index], sculpt.PlateauMin, sculpt.PlateauMax) then
			toPlateau = lengths[index]
		end
	end
	local run = toPlateau or lengths[#path]
	local h0 = reliefHeightMeters(points[1].X, points[1].Y)
	local heights: { number } = {}
	for index = 1, #path do
		heights[index] = h0 + (plateauHeight - h0) * math.min(lengths[index] / run, 1)
	end
	return path, heights
end

-- Rampes d'un jeu de formes : axe commun et hauteurs de ses points par vallée (calculées une fois par jeu).
type ReliefRamps = { path: { Vector2 }, heights: { { number } } }
local reliefRampCache: { [ReliefSculpt]: ReliefRamps } = {}
local function reliefRamps(sculpt: ReliefSculpt): ReliefRamps
	local cached = reliefRampCache[sculpt]
	if cached then
		return cached
	end
	local path: { Vector2 } = {}
	local heights: { { number } } = {}
	for valley, plateauHeight in sculpt.PlateauHeights do
		path, heights[valley] = reliefRampPath(sculpt, plateauHeight)
	end
	local ramps = { path = path, heights = heights }
	reliefRampCache[sculpt] = ramps
	return ramps
end

-- Montée (m) d'un changement de pente `grade` qui commence à la distance 0 : raccord parabolique sur Shoulder m.
local function reliefShoulder(sculpt: ReliefSculpt, d: number, grade: number): number
	local a = sculpt.Shoulder
	if d <= 0 then
		return 0
	elseif d < a then
		return grade * d * d / (2 * a)
	end
	return grade * (d - a / 2)
end

-- Hauteur (m) d'un talus à la distance d (m) du bord de sa forme.
local function reliefTalus(sculpt: ReliefSculpt, d: number, talus: { { number } }): number
	local rise, previous = 0, 0
	for _, step in talus do
		rise += reliefShoulder(sculpt, d - step[1], step[2] - previous)
		previous = step[2]
	end
	if d > sculpt.Reach then
		rise += sculpt.ReachRise * reliefSmooth((d - sculpt.Reach) / sculpt.ReachRun)
	end
	return rise
end

-- Distance (m, à plat) au segment [a, b] et position u du point projeté (0 en a, 1 en b, non bornée).
local function reliefSegment(x: number, z: number, a: Vector2, b: Vector2): (number, number)
	local abx, abz = b.X - a.X, b.Y - a.Y
	local length2 = abx * abx + abz * abz
	local u = if length2 > 0 then ((x - a.X) * abx + (z - a.Y) * abz) / length2 else 0
	local t = math.clamp(u, 0, 1)
	local dx, dz = x - (a.X + abx * t), z - (a.Y + abz * t)
	return math.sqrt(dx * dx + dz * dz), u
end

-- Une forme : hauteur imposée `target` (+ `bump`) à la distance d, talus `cut` (nil : remblai seul, jamais de déblai)
-- et `fill` (× `rough`) ; `rank` > 0 : hauteur exacte dedans (d = 0), prioritaire selon le rang (à rang égal, la plus
-- haute).
local function reliefShape(
	sculpt: ReliefSculpt,
	env: ReliefEnvelope,
	d: number,
	target: number,
	cut: { { number } }?,
	fill: { { number } },
	bump: number,
	rough: number,
	rank: number
)
	if d > sculpt.Reach + sculpt.ReachRun then
		return
	end
	if cut then
		env.cut = math.min(env.cut, target + bump + reliefTalus(sculpt, d, cut) * rough)
	end
	env.fill = math.max(env.fill, target + bump - reliefTalus(sculpt, d, fill) * rough)
	env.near = math.min(env.near, d)
	if rank > 0 and d <= 0 then
		if rank > env.pinRank then
			env.pin, env.pinRank = target + bump, rank
		elseif rank == env.pinRank then
			env.pin = math.max(env.pin, target + bump)
		end
	end
end

local function reliefNewEnvelope(): ReliefEnvelope
	return { cut = math.huge, fill = -math.huge, near = math.huge, guard = false, pin = -math.huge, pinRank = 0 }
end

-- Distance (m, à plat) aux zones du gabarit elles-mêmes (sans marge) ; 0 dedans.
local function reliefZoneDistance(x: number, z: number): number
	local best = math.huge
	for _, zone in TEMPLATE.Zones do
		best = math.min(best, reliefRectDistance(x, z, zone.min, zone.max))
	end
	return best
end

-- Distance (m) au parvis d'un portail dans le repère du rail : `t` = distance au plan de la façade vers l'intérieur
-- (>= 0), `lateral` = distance à l'axe du rail (>= 0). Parvis : trapèze de demi-largeur PortalApronHalf (t = 0) à
-- PortalApronHalfFront (t = PortalApronDepth).
local function reliefApronDistance(sculpt: ReliefSculpt, t: number, lateral: number): number
	local depth, near, far = sculpt.PortalApronDepth, sculpt.PortalApronHalf, sculpt.PortalApronHalfFront
	if t <= depth and lateral <= near + (far - near) * t / depth then
		return 0
	end
	local p = Vector2.new(t, lateral)
	local slanted = reliefSegment(p.X, p.Y, Vector2.new(0, near), Vector2.new(depth, far))
	local front = reliefSegment(p.X, p.Y, Vector2.new(depth, 0), Vector2.new(depth, far))
	return math.min(slanted, front)
end

-- Voie ferrée : tranchée (bande + parvis) entre les plans des façades ; derrière chaque façade, remblai seul (crête au-
-- dessus du tunnel). RailEnds = "Round" (relief-2) : bouts arrondis, ni parvis ni remblai.
local function reliefRailInto(sculpt: ReliefSculpt, env: ReliefEnvelope, x: number, z: number, rough: number)
	local from, to = sculpt.RailFrom, sculpt.RailTo
	local distance, u = reliefSegment(x, z, from, to)
	if sculpt.RailEnds ~= "Portal" then
		local d = math.max(0, distance - sculpt.RailHalfWidth)
		reliefShape(sculpt, env, d, sculpt.RailHeight, sculpt.RailCut, sculpt.VillageFill, 0, rough, 0)
		return
	end
	local length = (to - from).Magnitude
	local axis = (to - from) / length
	local lateral = math.abs((x - from.X) * axis.Y - (z - from.Y) * axis.X) -- distance à la droite du rail
	if u >= 0 and u <= 1 then
		local d = math.max(0, lateral - sculpt.RailHalfWidth)
		d = math.min(d, reliefApronDistance(sculpt, u * length, lateral))
		d = math.min(d, reliefApronDistance(sculpt, (1 - u) * length, lateral))
		reliefShape(sculpt, env, d, sculpt.RailHeight, sculpt.RailCut, sculpt.VillageFill, 0, rough, 0)
	else
		local behind = if u < 0 then -u * length else (u - 1) * length
		if behind > sculpt.PortalBackLimit then
			return
		end
		local dx = math.max(0, behind - sculpt.PortalBackDepth)
		local dz = math.max(0, lateral - sculpt.PortalBackHalf)
		local d = math.sqrt(dx * dx + dz * dz)
		reliefShape(sculpt, env, d, sculpt.RailHeight + sculpt.PortalCover, nil, sculpt.VillageFill, 0, rough, 0)
	end
end

-- Ajoute à `env` les formes modelées de la vallée `valley` (1 à 6) au point (x, z) de son repère (mètres).
local function reliefSculptInto(sculpt: ReliefSculpt, env: ReliefEnvelope, x: number, z: number, valley: number)
	local reach = sculpt.Reach + sculpt.ReachRun
	local rough = 1 + sculpt.Roughness * math.noise(x / sculpt.RoughScale, z / sculpt.RoughScale, sculpt.RoughSeed)
	local ramps = reliefRamps(sculpt)
	local pMin, pMax, ramp = sculpt.PlateauMin, sculpt.PlateauMax, ramps.path
	local sMinX, sMaxX, sMinZ = pMin.X, pMax.X, pMin.Y
	for _, point in ramp do
		sMinX, sMaxX, sMinZ = math.min(sMinX, point.X), math.max(sMaxX, point.X), math.min(sMinZ, point.Y)
	end
	if x >= sMinX - reach and x <= sMaxX + reach and z >= sMinZ - reach and z <= pMax.Y + reach then
		env.guard = true
		local plateau = reliefRectDistance(x, z, pMin, pMax)
		local plateauHeight = sculpt.PlateauHeights[valley]
		reliefShape(sculpt, env, plateau, plateauHeight, sculpt.SummitCut, sculpt.SummitFill, 0, rough, 2)
		local rampHeights = ramps.heights[valley]
		for index = 2, #ramp do
			local a, b = ramp[index - 1], ramp[index]
			local distance, u = reliefSegment(x, z, a, b)
			local h0, h1 = rampHeights[index - 1], rampHeights[index]
			local target = h0 + (h1 - h0) * math.clamp(u, 0, 1)
			local lateral = distance - sculpt.RampHalfWidth
			local berm = 0
			if u > 0 and u < 1 and lateral > 0 and lateral < sculpt.BermWidth then
				local fade = reliefSmooth(math.min(u, 1 - u) * (b - a).Magnitude / sculpt.BermFade)
				berm = sculpt.BermHeight * fade * math.sin(math.pi * lateral / sculpt.BermWidth) ^ 2
			end
			-- Hauteur exacte seulement en face du tronçon (pas dans les bouts arrondis : aucune marche aux virages).
			local rank = if u >= 0 and u <= 1 then 1 else 0
			reliefShape(
				sculpt,
				env,
				math.max(0, lateral),
				target,
				sculpt.SummitCut,
				sculpt.SummitFill,
				berm,
				rough,
				rank
			)
		end
	end
	local vMin, vMax = sculpt.VillageMin, sculpt.VillageMax
	local rFrom, rTo = sculpt.RailFrom, sculpt.RailTo
	local vMinX, vMaxX = math.min(vMin.X, rFrom.X, rTo.X), math.max(vMax.X, rFrom.X, rTo.X)
	local vMinZ, vMaxZ = math.min(vMin.Y, rFrom.Y, rTo.Y), math.max(vMax.Y, rFrom.Y, rTo.Y)
	if x >= vMinX - reach and x <= vMaxX + reach and z >= vMinZ - reach and z <= vMaxZ + reach then
		local floor = reliefVillageFloor(math.clamp(z, vMin.Y, vMax.Y), sculpt)
		local village = reliefRectDistance(x, z, vMin, vMax)
		reliefShape(sculpt, env, village, floor, sculpt.VillageCut, sculpt.VillageFill, 0, rough, 0)
		reliefRailInto(sculpt, env, x, z, rough)
	end
end

-- Hauteur finale (m) : dans une forme prioritaire, sa hauteur exacte ; sinon `h` (relief naturel) bornée par
-- l'enveloppe, le remblai l'emportant en cas de conflit. `zoneDistance` : reliefZoneDistance dans le repère de la
-- vallée la plus proche (garde des formes du sommet).
local function reliefSculptApply(sculpt: ReliefSculpt, h: number, env: ReliefEnvelope, zoneDistance: number): number
	if env.near == math.huge then
		return h
	end
	local sculpted = if env.pinRank > 0 then env.pin else math.max(math.min(h, env.cut), env.fill)
	if env.guard then
		sculpted = h + (sculpted - h) * reliefSmooth((zoneDistance - sculpt.GuardStart) / sculpt.GuardRun)
	end
	return sculpted
end
-- <<< RELIEF

-- >>> FOREST (bloc recopié à l'identique dans tools/studio/BuildMountain.luau ; tools/studio/check_relief_sync.py)
local FOREST = {
	Cell = 13,
	Jitter = 0.85,
	MassifHeight = 330,
	TreeLineFraction = 0.575,
	FadeBelowLine = 20,
	TreelineBand = 16,
	ForestDensity = 0.85,
	TreelineDensity = 0.16,
	SlopeFull = 32,
	SlopeMax = 44,
	ZoneClearance = 6,
	ZoneFade = 14,
	SpawnClearance = 70,
	FarStart = 100,
	FarRun = 120,
	FarDensity = 0.15,
	ClumpScale = 85,
	ClumpLow = -0.2,
	ClumpHigh = 0.25,
	SlopeStep = 2,
	NoiseSeed = 7.77,
	Salt = 1913,
}

-- Échantillonneur : (x, z) mètres monde -> hauteur (m au-dessus des fronts de neige), distance (m) à la partie protégée
-- de la vallée la plus proche (0 dedans), distance (m) au Spawn le plus proche, distance (m) hors du gabarit de la
-- vallée la plus proche (0 dedans).
type ForestSampler = (x: number, z: number) -> (number, number, number, number)

type ForestTreeData = {
	x: number, -- mètres, monde
	z: number,
	height: number, -- mètres au-dessus des fronts de neige (indicatif : l'outil pose le pied sur le vrai terrain)
	kind: string, -- "Fir_S" | "Fir_M" | "Fir_L" | "FirSnow_A" | "FirSnow_B" | "Treeline"
	scale: number,
	yaw: number, -- radians
	rank: number, -- 0..1, ordre de garde quand le budget est dépassé
}

local function forestSmooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Produit modulo 2^32 sans perte de précision (nombres Luau = doubles, exacts jusqu'à 2^53).
local function forestMul(a: number, b: number): number
	local lo = a % 65536
	local hi = (a - lo) / 65536
	return ((hi * b) % 65536 * 65536 + lo * b) % 4294967296
end

-- Hachage entier de (i, j, sel) -> [0, 1[, identique sur toutes les machines.
local function forestHash(i: number, j: number, salt: number): number
	local h = (i * 73856093 + j * 19349663 + salt * 83492791) % 4294967296
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = forestMul(h, 0x045D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = forestMul(h, 0x045D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / 4294967296
end

local function forestTreeLine(): number
	return FOREST.TreeLineFraction * FOREST.MassifHeight
end

-- Densité 0..1 d'un candidat et sa bande ("Forest" | "Treeline" | nil = jamais d'arbre ici).
local function forestDensity(
	height: number,
	slope: number,
	protected: number,
	spawn: number,
	clump: number,
	outside: number
): (number, string?)
	if spawn < FOREST.SpawnClearance or protected < FOREST.ZoneClearance or slope >= FOREST.SlopeMax then
		return 0, nil
	end
	local line = forestTreeLine()
	if height > line + FOREST.TreelineBand then
		return 0, nil
	end
	local slopeFactor = 1 - forestSmooth((slope - FOREST.SlopeFull) / (FOREST.SlopeMax - FOREST.SlopeFull))
	local edge = forestSmooth((protected - FOREST.ZoneClearance) / FOREST.ZoneFade)
	if height > line then
		return FOREST.TreelineDensity * slopeFactor * edge, "Treeline"
	end
	local below = forestSmooth((line - height) / FOREST.FadeBelowLine)
	local base = FOREST.TreelineDensity + (FOREST.ForestDensity - FOREST.TreelineDensity) * below
	local clumpFactor = forestSmooth((clump - FOREST.ClumpLow) / (FOREST.ClumpHigh - FOREST.ClumpLow))
	local far = 1 - (1 - FOREST.FarDensity) * forestSmooth((outside - FOREST.FarStart) / FOREST.FarRun)
	return base * slopeFactor * edge * clumpFactor * far, "Forest"
end

-- Genre d'un sapin selon sa bande et son altitude (r : tirage 0..1).
local function forestKind(band: string, height: number, r: number): string
	if band == "Treeline" then
		return "Treeline"
	end
	local f = math.clamp(height / forestTreeLine(), 0, 1)
	local large = 0.35 * (1 - f)
	local snowA = large + 0.1 + 0.25 * f
	local small = snowA + 0.15 + 0.15 * f
	local snowB = small + 0.05 * f
	if r < large then
		return "Fir_L"
	elseif r < snowA then
		return "FirSnow_A"
	elseif r < small then
		return "Fir_S"
	elseif r < snowB then
		return "FirSnow_B"
	end
	return "Fir_M"
end

-- Pente (degrés) au point (x, z) par différences centrées.
local function forestSlope(sampler: ForestSampler, x: number, z: number): number
	local d = FOREST.SlopeStep
	local hx1 = sampler(x + d, z)
	local hx0 = sampler(x - d, z)
	local hz1 = sampler(x, z + d)
	local hz0 = sampler(x, z - d)
	local gx, gz = (hx1 - hx0) / (2 * d), (hz1 - hz0) / (2 * d)
	return math.deg(math.atan(math.sqrt(gx * gx + gz * gz)))
end

-- Sapins du rectangle [minX, maxX] x [minZ, maxZ] (mètres monde). Renvoie la liste et le nombre de candidats.
local function forestPlan(
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number,
	sampler: ForestSampler,
	maxTrees: number,
	onCell: (() -> ())?
): ({ ForestTreeData }, number)
	local cell = FOREST.Cell
	local line = forestTreeLine()
	local trees: { ForestTreeData } = {}
	local candidates = 0
	for i = math.floor(minX / cell), math.ceil(maxX / cell) - 1 do
		for j = math.floor(minZ / cell), math.ceil(maxZ / cell) - 1 do
			candidates += 1
			local x = (i + 0.5 + (forestHash(i, j, FOREST.Salt) - 0.5) * FOREST.Jitter) * cell
			local z = (j + 0.5 + (forestHash(i, j, FOREST.Salt + 1) - 0.5) * FOREST.Jitter) * cell
			if x >= minX and x <= maxX and z >= minZ and z <= maxZ then
				local height, protected, spawn, outside = sampler(x, z)
				if
					spawn >= FOREST.SpawnClearance
					and protected >= FOREST.ZoneClearance
					and height <= line + FOREST.TreelineBand
				then
					local slope = forestSlope(sampler, x, z)
					local clump = math.noise(x / FOREST.ClumpScale, z / FOREST.ClumpScale, FOREST.NoiseSeed)
					local density, band = forestDensity(height, slope, protected, spawn, clump, outside)
					if band ~= nil and forestHash(i, j, FOREST.Salt + 2) < density then
						local r = forestHash(i, j, FOREST.Salt + 4)
						table.insert(trees, {
							x = x,
							z = z,
							height = height,
							kind = forestKind(band, height, forestHash(i, j, FOREST.Salt + 3)),
							scale = if band == "Treeline" then 0.9 + 0.3 * r else 1 + 0.5 * r,
							yaw = forestHash(i, j, FOREST.Salt + 5) * 2 * math.pi,
							rank = forestHash(i, j, FOREST.Salt + 6),
						})
					end
				end
			end
			if onCell then
				onCell()
			end
		end
	end
	if #trees > maxTrees then
		table.sort(trees, function(a, b)
			return a.rank < b.rank
		end)
		for index = #trees, maxTrees + 1, -1 do
			trees[index] = nil
		end
	end
	return trees, candidates
end
-- <<< FOREST

-- ===== Disposition du monde (mètres) =====
local VALLEY_WIDTH = TEMPLATE.BoundsMax.X - TEMPLATE.BoundsMin.X -- 400 m : pas des colonnes
local MASSIF_HALF = 180 -- m entre le haut d'un gabarit et l'axe z = 0
local SIDE_MARGIN = 260 -- m au-delà des colonnes extérieures
local END_MARGIN = 400 -- m au-delà du bas des vallées
local BLEND = 60 -- m : raccord gabarit -> massif
local SMAX_K = 25 -- m : adoucissement du maximum vallée / massif
local WORLD_NOISE = 10 -- m
local EDGE_BAND = 150 -- m : contreforts au bord de la carte
local RIM_HEIGHT = 45 -- m au-dessus des fronts de neige
local MASSIF_REF = 330 -- m : hauteur de référence du massif (matières par altitude)

local function toGrid(studs: number): number
	return math.floor(studs / RES + 0.5) * RES
end

local COLUMN_X: { number } = {} -- studs, sur la grille de 4
for k = -1, 1 do
	table.insert(COLUMN_X, toGrid(k * VALLEY_WIDTH * SCALE))
end
local ROW_Z = toGrid((TEMPLATE.BoundsMax.Y + MASSIF_HALF) * SCALE) -- studs ; sud : -ROW_Z, nord : +ROW_Z
local EXTENT_X = COLUMN_X[3] / SCALE + VALLEY_WIDTH / 2 + SIDE_MARGIN -- m
local EXTENT_Z = ROW_Z / SCALE - TEMPLATE.BoundsMin.Y + END_MARGIN -- m

local function alignUp(studs: number, step: number): number
	return math.ceil(studs / step) * step
end
local BLOCK = RES * CHUNK
local TERRAIN_HALF_X = alignUp(EXTENT_X * SCALE, BLOCK)
local TERRAIN_HALF_Z = alignUp(EXTENT_Z * SCALE, BLOCK)
local TERRAIN_MIN = Vector3.new(-TERRAIN_HALF_X, GROUND_Y - alignUp(60 * SCALE, RES), -TERRAIN_HALF_Z)
local TERRAIN_MAX = Vector3.new(TERRAIN_HALF_X, GROUND_Y + alignUp(460 * SCALE, RES), TERRAIN_HALF_Z)

-- Les 6 vallées : 1-3 au sud (versant vers +Z, le massif), 4-6 au nord tournées de 180° (versant vers -Z).
type ValleyPlace = { index: number, origin: Vector3, north: boolean }
local VALLEYS: { ValleyPlace } = {}
for k = 1, 3 do
	table.insert(VALLEYS, { index = k, origin = Vector3.new(COLUMN_X[k], GROUND_Y, -ROW_Z), north = false })
end
for k = 1, 3 do
	table.insert(VALLEYS, { index = 3 + k, origin = Vector3.new(COLUMN_X[k], GROUND_Y, ROW_Z), north = true })
end

local function originCFrameOf(place: ValleyPlace): CFrame
	return CFrame.new(place.origin) * (if place.north then CFrame.Angles(0, math.pi, 0) else CFrame.identity)
end

local function bump(x: number, center: number, width: number): number
	local u = (x - center) / width
	return math.exp(-u * u)
end

local function smoothMax(a: number, b: number, k: number): number
	local h = math.clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
	return a + (b - a) * h + k * h * (1 - h)
end

local function worldFbm(x: number, z: number): number
	local total, amplitude, frequency = 0, 1, 1 / 120
	for octave = 1, 3 do
		total += amplitude * math.noise(x * frequency - 0.53 * octave, z * frequency + 0.29 * octave, 29.17)
		amplitude *= 0.5
		frequency *= 2.2
	end
	return total
end

-- Massif commun (mètres, monde) : arête est-ouest décalée vers le nord, crête brisée (sommets, épaule, cols).
local function massifCrest(x: number): number
	local westSide = if x < -150 then 95 else 230 -- sommet principal asymétrique : face ouest raide
	local crest = 190
		+ 140 * bump(x, -150, westSide)
		+ 85 * bump(x, 260, 120)
		+ 55 * bump(x, -520, 110)
		- 45 * bump(x, 70, 70)
		- 30 * bump(x, -360, 60)
	return crest * (1 - 0.5 * reliefSmooth((math.abs(x) - 620) / 260))
end

local function massifHeight(x: number, z: number): number
	local ridge = 40 + 25 * math.sin(x / 170 + 0.6)
	local crest = massifCrest(x)
	local dz = z - ridge
	local half = if dz > 0 then 260 else 400
	local u = math.abs(dz) / half
	if u >= 1 then
		return 0
	end
	local base = crest * (1 - u) ^ (if dz > 0 then 1.15 else 1.6)
	local f = base / math.max(crest, 1)
	-- Côtes et couloirs : bruit « en arêtes » allongé dans le sens de la pente ; bosses ; aiguilles près des crêtes.
	local ribs = 1 - 2 * math.abs(math.noise(x / 14 + 3.1, z / 55 - 1.7, 7.9))
	local bumps = math.noise(x / 90 + 0.4, z / 90 + 0.8, 11.3)
	local spires = math.max(0, math.noise(x / 40 - 2.2, z / 40 + 5.1, 19.7))
	return base + f * (12 * ribs + 20 * bumps) + f ^ 3 * 40 * spires
end

-- Coordonnées (mètres) du point monde (x, z) dans le repère local de la vallée la plus proche (colonne la plus
-- proche, rangée selon le signe de z ; vallées du nord tournées de 180°).
local function nearestValleyLocal(x: number, z: number): (number, number)
	local north = z >= 0
	local bestX, bestGap = COLUMN_X[1], math.huge
	for _, columnX in COLUMN_X do
		local gap = math.abs(x * SCALE - columnX)
		if gap < bestGap then
			bestX, bestGap = columnX, gap
		end
	end
	local ox, oz = bestX / SCALE, (if north then ROW_Z else -ROW_Z) / SCALE
	local lx, lz = x - ox, z - oz
	if north then
		lx, lz = -lx, -lz
	end
	return lx, lz
end

local RELIEF_VERSION: string = TEMPLATE.ReliefVersion

-- Jeux de formes des versions PRÉCÉDENTES du relief modelé, recopiés ici (hors bloc RELIEF) : RELIEF_ONLY compare la
-- carte existante (attribut ReliefVersion) au relief du code et ne réécrit que les blocs qui changent. Seules les
-- valeurs différentes de TEMPLATE.Sculpt sont données (contrôle : py -I tools/studio/check_relief_footprints.py, qui
-- relit cette table et la compare au miroir Python de relief-2, commit dd46f14).
local function previousSculpt(overrides: { [string]: any }): ReliefSculpt
	local sculpt = table.clone(SCULPT) :: any
	for key, value in overrides do
		sculpt[key] = value
	end
	return sculpt :: ReliefSculpt
end
local PREVIOUS_SCULPTS: { [string]: ReliefSculpt } = {
	-- >>> PREVIOUS relief-2
	["relief-2"] = previousSculpt({
		PlateauHeights = { 96, 96, 96, 96, 96, 96 },
		SummitCut = { { 0, 0.5 }, { 18, 1.2 }, { 32, 2.75 }, { 60, 5 } },
		RailEnds = "Round",
		Roughness = 0.2,
		Reach = 170,
	}),
	-- <<< PREVIOUS relief-2
}

-- Enveloppe du relief modelé au point monde (x, z) en mètres : formes des 6 vallées (chacune dans son repère, avec la
-- hauteur de replat de SA vallée) pour le jeu de formes `sculpt` (nil : celui du code).
local function worldSculpt(x: number, z: number, sculpt: ReliefSculpt?): ReliefEnvelope
	local sc = sculpt or SCULPT
	local env = reliefNewEnvelope()
	for _, place in VALLEYS do
		local lx, lz = x - place.origin.X / SCALE, z - place.origin.Z / SCALE
		if place.north then
			lx, lz = -lx, -lz
		end
		reliefSculptInto(sc, env, lx, lz, place.index)
	end
	return env
end

-- Relief naturel (relief-1 : gabarit, massif, contreforts), sans le relief modelé.
local function worldHeightNatural(x: number, z: number): (number, boolean)
	local lx, lz = nearestValleyLocal(x, z)
	local height = reliefHeightMeters(lx, lz)
	local outside = reliefRectDistance(lx, lz, TEMPLATE.BoundsMin, TEMPLATE.BoundsMax)
	local protected = false
	if outside <= 0 then
		protected = reliefProtectedDistance(lx, lz) <= 0
	else
		local t = reliefSmooth(outside / BLEND)
		local target = smoothMax(height, massifHeight(x, z), SMAX_K) + WORLD_NOISE * worldFbm(x, z)
		height += (target - height) * t
	end
	local edge = math.min(EXTENT_X - math.abs(x), EXTENT_Z - math.abs(z))
	if edge < EDGE_BAND then
		local rise = RIM_HEIGHT * (0.7 + 0.6 * (0.5 + math.noise(x / 160 + 4.4, z / 160 - 2.6, 41.7)))
		local w = reliefSmooth(1 - edge / EDGE_BAND)
		height += math.max(0, rise - height) * w
	end
	return height, protected
end

-- Hauteur (mètres au-dessus des fronts de neige) au point monde (x, z) en mètres, et « zone protégée » (zones de
-- construction + marge, formes du relief modelé : toujours Snow). natural = true : relief d'avant le modelage
-- (relief-1), pour RELIEF_ONLY. `sculpt` : jeu de formes (nil : celui du code ; PREVIOUS_SCULPTS pour RELIEF_ONLY).
local function worldHeight(x: number, z: number, natural: boolean?, sculpt: ReliefSculpt?): (number, boolean)
	local height, protected = worldHeightNatural(x, z)
	if natural then
		return height, protected
	end
	local sc = sculpt or SCULPT
	local env = worldSculpt(x, z, sc)
	if env.near < math.huge then
		local lx, lz = nearestValleyLocal(x, z)
		height = reliefSculptApply(sc, height, env, reliefZoneDistance(lx, lz))
		protected = protected or env.near <= 0
	end
	return height, protected
end

-- Matière d'une colonne (Art §27.3) selon la pente (degrés) et l'altitude (mètres au-dessus des fronts de neige).
local function materialAt(slope: number, altitude: number, protected: boolean, x: number, z: number): Enum.Material
	if protected then
		return Enum.Material.Snow
	end
	local jitter = 4 * math.noise(x / 18 + 0.7, z / 18 - 0.9, 13.1)
	local s = slope + jitter
	if s > 55 then
		return Enum.Material.Basalt
	elseif s > 42 then
		return Enum.Material.Rock
	elseif s > 30 then
		return if math.noise(x / 22 - 1.3, z / 22 + 2.9, 23.3) > 0.12 then Enum.Material.Slate else Enum.Material.Snow
	elseif altitude > 0.9 * MASSIF_REF and s > 18 then
		return Enum.Material.Slate
	elseif altitude > 0.75 * MASSIF_REF then
		return Enum.Material.Glacier
	end
	return Enum.Material.Snow
end

local MATERIAL_COLORS: { [Enum.Material]: Color3 } = {
	[Enum.Material.Snow] = Color3.fromHex("E3EAF4"),
	[Enum.Material.Slate] = Color3.fromHex("69707C"),
	[Enum.Material.Rock] = Color3.fromHex("7A7D84"),
	[Enum.Material.Basalt] = Color3.fromHex("4E535C"),
	[Enum.Material.Glacier] = Color3.fromHex("CFE0F2"),
}

-- ===== Écriture du terrain =====

local lastYield = os.clock()
local function maybeYield()
	if os.clock() - lastYield > YIELD_BUDGET then
		task.wait()
		lastYield = os.clock()
	end
end

local function setStatus(text: string)
	Workspace:SetAttribute(STATUS_ATTRIBUTE, text)
end

local function clearRegion(terrain: Terrain, min: Vector3, max: Vector3)
	local step = 256
	local x = min.X
	while x < max.X do
		local z = min.Z
		while z < max.Z do
			local region = Region3.new(
				Vector3.new(x, min.Y, z),
				Vector3.new(math.min(x + step, max.X), max.Y, math.min(z + step, max.Z))
			)
			terrain:FillRegion(region:ExpandToGrid(RES), RES, Enum.Material.Air)
			maybeYield()
			z += step
		end
		x += step
	end
end

type ChunkStats = { filled: number, interior: number, rock: number, columns: number }

-- Un bloc de CHUNK x CHUNK colonnes : hauteurs (avec une bordure pour la pente), plage verticale utile, voxels.
-- onlyIfChanged (RELIEF_ONLY) : rien n'est écrit si aucune colonne (bordure comprise) n'a une hauteur ou une
-- protection différente entre le relief de la carte existante (`previous` : jeu de formes de sa version, nil = relief
-- naturel) et le relief du code ; sinon la colonne entière du bloc est d'abord vidée (le terrain abaissé ne garde aucun
-- voxel au-dessus). Renvoie true si le bloc a été écrit.
local function writeChunk(
	terrain: Terrain,
	x0: number,
	z0: number,
	stats: ChunkStats,
	onlyIfChanged: boolean?,
	previous: ReliefSculpt?
): boolean
	local size = CHUNK + 2
	local heights: { { number } } = table.create(size)
	local protectedGrid: { { boolean } } = table.create(size)
	local changed = not onlyIfChanged
	for i = 1, size do
		local row: { number } = table.create(size)
		local prow: { boolean } = table.create(size)
		local cx = (x0 + (i - 1.5) * RES) / SCALE
		for j = 1, size do
			local cz = (z0 + (j - 1.5) * RES) / SCALE
			local h, protected = worldHeight(cx, cz)
			row[j] = GROUND_Y + h * SCALE
			prow[j] = protected
			if not changed then
				local h0, protected0 = worldHeight(cx, cz, previous == nil, previous)
				changed = math.abs(h - h0) * SCALE > 1e-3 or protected ~= protected0
			end
		end
		heights[i] = row
		protectedGrid[i] = prow
	end
	if not changed then
		return false
	end
	if onlyIfChanged then
		local column = Region3.new(
			Vector3.new(x0, TERRAIN_MIN.Y, z0),
			Vector3.new(x0 + CHUNK * RES, TERRAIN_MAX.Y, z0 + CHUNK * RES)
		)
		terrain:FillRegion(column, RES, Enum.Material.Air)
	end
	-- Plage verticale écrite voxel par voxel : de CRUST sous la colonne la plus basse (bordure comprise) au sommet.
	local low, high = math.huge, -math.huge
	for i = 1, size do
		for j = 1, size do
			low = math.min(low, heights[i][j])
			if i > 1 and i < size and j > 1 and j < size then
				high = math.max(high, heights[i][j])
			end
		end
	end
	local yMin = math.max(TERRAIN_MIN.Y, math.floor((low - CRUST - RES) / RES) * RES)
	local yMax = math.min(TERRAIN_MAX.Y, math.ceil((high + RES) / RES) * RES)
	local sy = math.floor((yMax - yMin) / RES + 0.5)
	if sy <= 0 then
		return true
	end
	local materials: { { { Enum.Material } } } = table.create(CHUNK)
	local occupancy: { { { number } } } = table.create(CHUNK)
	for ix = 1, CHUNK do
		local matX: { { Enum.Material } } = table.create(sy)
		local occX: { { number } } = table.create(sy)
		for iy = 1, sy do
			matX[iy] = table.create(CHUNK, Enum.Material.Air)
			occX[iy] = table.create(CHUNK, 0)
		end
		for iz = 1, CHUNK do
			local i, j = ix + 1, iz + 1
			local surface = heights[i][j]
			local gx = (heights[i + 1][j] - heights[i - 1][j]) / (2 * RES)
			local gz = (heights[i][j + 1] - heights[i][j - 1]) / (2 * RES)
			local slope = math.deg(math.atan(math.sqrt(gx * gx + gz * gz)))
			local wx, wz = (x0 + (ix - 0.5) * RES) / SCALE, (z0 + (iz - 0.5) * RES) / SCALE
			local material = materialAt(slope, (surface - GROUND_Y) / SCALE, protectedGrid[i][j], wx, wz)
			stats.columns += 1
			if material ~= Enum.Material.Snow and material ~= Enum.Material.Glacier then
				stats.rock += 1
			end
			for iy = 1, sy do
				local y0 = yMin + (iy - 1) * RES
				local value = math.clamp((surface - y0) / RES, 0, 1)
				if value > 0 then
					occX[iy][iz] = value
					matX[iy][iz] = material
					stats.filled += 1
				end
			end
		end
		materials[ix] = matX
		occupancy[ix] = occX
	end
	local region = Region3.new(Vector3.new(x0, yMin, z0), Vector3.new(x0 + CHUNK * RES, yMax, z0 + CHUNK * RES))
	terrain:WriteVoxels(region, RES, materials, occupancy)
	-- Intérieur plein sous la plage écrite (yMin et TERRAIN_MIN.Y sont sur la grille de 4 studs).
	if yMin > TERRAIN_MIN.Y then
		local below =
			Region3.new(Vector3.new(x0, TERRAIN_MIN.Y, z0), Vector3.new(x0 + CHUNK * RES, yMin, z0 + CHUNK * RES))
		terrain:FillRegion(below, RES, INTERIOR)
		stats.interior += CHUNK * CHUNK * math.floor((yMin - TERRAIN_MIN.Y) / RES + 0.5)
	end
	return true
end

-- ===== Instances =====

local function newPart(name: string, size: Vector3, cframe: CFrame, parent: Instance, props: { [string]: any }?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	if props then
		for key, value in props do
			(part :: any)[key] = value
		end
	end
	part.Parent = parent
	return part
end

local INVISIBLE = { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }

-- ===== Forêt (règles du bloc FOREST ; MET_Map.Forest et sapins des décors) =====

-- Kit de l'Art (assets/models/catalog.json) : hauteur et largeur (studs), triangles par sapin (résumé).
type TreeSpec = { asset: string, height: number, width: number, triangles: number, snow: boolean }
local TREE_SPECS: { [string]: TreeSpec } = {
	Fir_S = { asset = "MET_Tree_Fir_S", height = 10.96, width = 5.9, triangles = 270, snow = false },
	Fir_M = { asset = "MET_Tree_Fir_M", height = 18.11, width = 10.4, triangles = 336, snow = false },
	Fir_L = { asset = "MET_Tree_Fir_L", height = 28.82, width = 14.5, triangles = 468, snow = false },
	FirSnow_A = { asset = "MET_Tree_FirSnow_A", height = 16.32, width = 9.2, triangles = 356, snow = true },
	FirSnow_B = { asset = "MET_Tree_FirSnow_B", height = 5.96, width = 5.5, triangles = 244, snow = true },
	Treeline = { asset = "MET_Tree_FirTreeline_A", height = 21.68, width = 6.9, triangles = 402, snow = false },
}
local FALLBACK_TREE_PARTS, FALLBACK_TREE_TRIANGLES = 3, 36 -- tronc, étage, pointe : 3 blocs de 12 triangles
local TREE_SINK = 0.08 -- part de la hauteur enfoncée dans la neige (pied jamais en l'air sur une pente < 44°)
local FIR_COLOR, BARK_COLOR, SNOW_COLOR = Color3.fromHex("1F3B2D"), Color3.fromHex("4A3222"), Color3.fromHex("F4F7FB")
-- Pointe du repli : cube dont la grande diagonale est verticale (même procédé que les sommets de repli).
local DIAMOND = (function(): CFrame
	local diagonal = Vector3.new(1, 1, 1).Unit
	local axis = diagonal:Cross(Vector3.yAxis).Unit
	return CFrame.fromAxisAngle(axis, math.acos(diagonal:Dot(Vector3.yAxis)))
end)()

-- Sapins du décor des vallées libres (mètres locaux) : autour de la cabane (60, -70) et du panneau (-20, -100),
-- à plus de 35 studs du Spawn (0, -100).
local DRESSING_TREES = {
	{ x = 52, z = -76, kind = "FirSnow_A", scale = 1.1 },
	{ x = 69, z = -78, kind = "FirSnow_B", scale = 1 },
	{ x = 54, z = -61, kind = "Fir_S", scale = 1.2 },
	{ x = 71, z = -62, kind = "FirSnow_A", scale = 0.9 },
	{ x = -27, z = -97, kind = "FirSnow_B", scale = 1 },
	{ x = -15, z = -96, kind = "Fir_S", scale = 1 },
}

type TreeStats = {
	trees: number,
	parts: number,
	assets: number,
	fallbacks: number,
	triangles: number,
	missed: number, -- pied posé sur le relief calculé (rayon sans terrain)
	candidates: number,
	byKind: { [string]: number },
}

local function newTreeStats(): TreeStats
	return { trees = 0, parts = 0, assets = 0, fallbacks = 0, triangles = 0, missed = 0, candidates = 0, byKind = {} }
end

local function vegetationAssets(): Instance?
	local root = ReplicatedStorage:FindFirstChild(ASSETS_FOLDER)
	return if root then root:FindFirstChild(VEGETATION_FOLDER) else nil
end

local treeRayParams = RaycastParams.new()
treeRayParams.FilterType = Enum.RaycastFilterType.Include

-- Sol sous (x, z) studs monde : rayon sur le terrain écrit ; repli : relief calculé (même fonction que le terrain).
local function groundStuds(x: number, z: number): (number, boolean)
	treeRayParams.FilterDescendantsInstances = { Workspace.Terrain }
	local top = TERRAIN_MAX.Y + 20
	local hit = Workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, TERRAIN_MIN.Y - top - 20, 0), treeRayParams)
	if hit then
		return hit.Position.Y, true
	end
	return GROUND_Y + worldHeight(x / SCALE, z / SCALE) * SCALE, false
end

local function treePartProps(part: BasePart)
	part.Anchored = true
	part.CanTouch = false
	part.CanQuery = false
	local isBark = string.sub(part.Name, -5) == "_Bark" or part.Name == "Bark"
	part.CanCollide = TREE_TRUNK_COLLISION and isBark
	if isBark then
		part.CastShadow = false
	end
	if part:IsA("MeshPart") then
		pcall(function()
			part.RenderFidelity = Enum.RenderFidelity.Automatic
		end)
	end
end

-- Un sapin (Model Atomic) au point (x, z) studs monde, pied enfoncé de TREE_SINK x hauteur.
local function placeTree(
	parent: Instance,
	kind: string,
	x: number,
	z: number,
	scale: number,
	yaw: number,
	stats: TreeStats,
	assets: Instance?
)
	local spec = TREE_SPECS[kind] or TREE_SPECS.Fir_M
	local groundY, onTerrain = groundStuds(x, z)
	if not onTerrain then
		stats.missed += 1
	end
	local height = spec.height * scale
	local baseY = groundY - TREE_SINK * height
	local asset = if assets then assets:FindFirstChild(spec.asset) else nil
	local model: Model
	if asset and asset:IsA("Model") then
		model = asset:Clone()
		if math.abs(scale - 1) > 1e-3 then
			model:ScaleTo(model:GetScale() * scale)
		end
		model:PivotTo(CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0))
		local box, size = model:GetBoundingBox()
		model:TranslateBy(Vector3.new(x - box.Position.X, baseY - (box.Position.Y - size.Y / 2), z - box.Position.Z))
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				treePartProps(descendant)
				stats.parts += 1
			end
		end
		stats.assets += 1
		stats.triangles += spec.triangles
	else
		model = Instance.new("Model")
		local width = spec.width * scale * (if kind == "Treeline" then 0.75 else 1)
		local frame = CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0)
		local trunk = newPart(
			"Bark",
			Vector3.new(width * 0.14, height * 0.32, width * 0.14),
			frame * CFrame.new(0, height * 0.16, 0),
			model,
			{ Color = BARK_COLOR, Material = Enum.Material.Wood }
		)
		treePartProps(trunk)
		local tier = newPart(
			"Fir",
			Vector3.new(width * 0.72, height * 0.42, width * 0.72),
			frame * CFrame.new(0, height * 0.41, 0) * CFrame.Angles(0, math.rad(45), 0),
			model,
			{ Color = FIR_COLOR, Material = Enum.Material.Grass }
		)
		treePartProps(tier)
		local side = height * 0.5 / math.sqrt(3)
		local top =
			newPart("Top", Vector3.new(side, side, side), frame * CFrame.new(0, height * 0.75, 0) * DIAMOND, model, {
				Color = if spec.snow then SNOW_COLOR else FIR_COLOR,
				Material = if spec.snow then Enum.Material.Snow else Enum.Material.Grass,
			})
		treePartProps(top)
		stats.parts += FALLBACK_TREE_PARTS
		stats.fallbacks += 1
		stats.triangles += FALLBACK_TREE_TRIANGLES
	end
	model.Name = "Tree_" .. kind
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- jamais un tronc sans aiguilles
	model.Parent = parent
	stats.trees += 1
	stats.byKind[kind] = (stats.byKind[kind] or 0) + 1
end

-- Sapins du décor d'une vallée libre (remplace ceux d'une exécution précédente).
local function addDressingTrees(dressing: Instance, origin: CFrame, stats: TreeStats)
	local old = dressing:FindFirstChild(DRESSING_TREES_NAME)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = DRESSING_TREES_NAME
	local assets = vegetationAssets()
	for index, tree in DRESSING_TREES do
		local p = (origin * CFrame.new(tree.x * SCALE, 0, tree.z * SCALE)).Position
		placeTree(folder, tree.kind, p.X, p.Z, tree.scale, index * 1.37, stats, assets)
	end
	folder.Parent = dressing
end

-- Échantillonneur des règles FOREST : hauteur (m), distance à la partie protégée de la vallée la plus proche ou à une
-- forme du relief modelé (m : replat, rampe, village, voie ferrée ; jamais de sapin dessus), distance à son Spawn (m),
-- distance hors de son gabarit (m).
local function forestSampler(x: number, z: number): (number, number, number, number)
	local height = worldHeight(x, z)
	local lx, lz = nearestValleyLocal(x, z)
	return height,
		math.min(reliefProtectedDistance(lx, lz), worldSculpt(x, z).near),
		(Vector2.new(lx, lz) - TEMPLATE.Spawn).Magnitude,
		reliefRectDistance(lx, lz, TEMPLATE.BoundsMin, TEMPLATE.BoundsMax)
end

-- Forêt de toute la carte (remplace MET_Map.Forest).
local function buildForest(map: Instance): TreeStats
	local old = map:FindFirstChild(FOREST_NAME)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOREST_NAME
	local margin = 8 -- m : pas de sapin coupé par le bord du terrain
	local trees, candidates = forestPlan(
		-EXTENT_X + margin,
		-EXTENT_Z + margin,
		EXTENT_X - margin,
		EXTENT_Z - margin,
		forestSampler,
		MAX_TREES,
		maybeYield
	)
	local stats = newTreeStats()
	stats.candidates = candidates
	local assets = vegetationAssets()
	for _, tree in trees do
		placeTree(folder, tree.kind, tree.x * SCALE, tree.z * SCALE, tree.scale, tree.yaw, stats, assets)
		maybeYield()
	end
	folder:SetAttribute("Version", FOREST_VERSION)
	folder:SetAttribute("Trees", stats.trees)
	folder.Parent = map
	return stats
end

local function treeSummary(label: string, stats: TreeStats): string
	local kinds: { string } = {}
	for kind, count in stats.byKind do
		table.insert(kinds, `{kind} {count}`)
	end
	table.sort(kinds)
	return string.format(
		"%s : %d sapins (%d candidats ; %d modèles de l'Art, %d replis), %d pièces, ≈ %d triangles, %d pied(s) hors terrain [%s]",
		label,
		stats.trees,
		stats.candidates,
		stats.assets,
		stats.fallbacks,
		stats.parts,
		stats.triangles,
		stats.missed,
		table.concat(kinds, ", ")
	)
end

-- Sapins des décors de l'exécution en cours (remis à zéro au début de run / runVegetationOnly).
local dressingTreeStats: TreeStats = newTreeStats()

-- Décor « station abandonnée » (vallées libres) : celui de la greybox, positions x SCALE (tailles de l'avatar).
local function buildDressing(parent: Model, origin: CFrame)
	local dressing = Instance.new("Model")
	dressing.Name = "Dressing_Abandoned"
	local wood = { Color = Color3.fromHex("5A4A3C"), Material = Enum.Material.WoodPlanks }
	local metal = { Color = Color3.fromHex("6E6A66"), Material = Enum.Material.CorrodedMetal }
	local function at(x: number, y: number, z: number): CFrame
		return origin * CFrame.new(x * SCALE, y, z * SCALE)
	end
	newPart("HutFloor", Vector3.new(16, 1, 12), at(60, 0.5, -70), dressing, wood)
	newPart("HutBack", Vector3.new(16, 8, 1), at(60, 4, -70) * CFrame.new(0, 0, 5.5), dressing, wood)
	newPart("HutSide", Vector3.new(1, 8, 12), at(60, 4, -70) * CFrame.new(-7.5, 0, 0), dressing, wood)
	newPart("HutBroken", Vector3.new(1, 4, 6), at(60, 2, -70) * CFrame.new(7.5, 0, 3), dressing, wood)
	newPart(
		"HutRoof",
		Vector3.new(18, 0.8, 9),
		at(60, 5.5, -70) * CFrame.new(0, 0, -1) * CFrame.Angles(0.15, 0, 0.35),
		dressing,
		wood
	)
	newPart("OldPylon", Vector3.new(2, 28, 2), at(70, 14, 60) * CFrame.Angles(0, 0, math.rad(8)), dressing, metal)
	newPart(
		"OldPylonArm",
		Vector3.new(10, 1, 1),
		at(70, 27.5, 60) * CFrame.new(-2, 0, 0) * CFrame.Angles(0, 0, math.rad(8)),
		dressing,
		metal
	)
	for i = 0, 4 do
		local tilt = if i % 2 == 0 then 0 else math.rad(25)
		newPart(
			`FencePost{i + 1}`,
			Vector3.new(0.6, 3, 0.6),
			at(-60, 1.5, -20) * CFrame.new((i - 2) * 10, 0, 0) * CFrame.Angles(tilt, 0, 0),
			dressing,
			wood
		)
	end
	newPart("FenceRail", Vector3.new(42, 0.4, 0.4), at(-60, 2.2, -20), dressing, wood)
	newPart("SignPost", Vector3.new(0.6, 5, 0.6), at(-20, 2.5, -100), dressing, wood)
	local board = newPart("SignBoard", Vector3.new(9, 3, 0.4), at(-20, 5.5, -100) * CFrame.new(0, 0, -0.4), dressing, {
		Color = Color3.fromHex("8E3B3B"),
		Material = Enum.Material.WoodPlanks,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(300, 100)
	surface.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "STATION FERMÉE"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromHex("F4F7FB")
	label.Parent = surface
	if VEGETATION then
		addDressingTrees(dressing, origin, dressingTreeStats)
	end
	dressing.Parent = parent
end

-- Zones : hauteur (studs) de la boîte, au centre et en taille (le jeu ne lit que le plan X, Z).
local ZONE_HEIGHTS: { [string]: { center: number, size: number } } = {
	Building = { center = 8, size = 30 },
	Slope = { center = 40, size = 110 },
	Lift = { center = 40, size = 110 },
}

local function buildValley(place: ValleyPlace, parent: Folder)
	local valley = Instance.new("Model")
	valley.Name = VALLEY_PREFIX .. place.index
	local originCFrame = originCFrameOf(place)
	local origin = newPart("Origin", Vector3.new(2, 2, 2), originCFrame, valley, INVISIBLE)
	local spawnLocal = TEMPLATE.Spawn * SCALE
	-- Spawn : regard vers +Z local (le versant), comme la greybox.
	newPart(
		"Spawn",
		Vector3.new(6, 1, 6),
		originCFrame * CFrame.new(spawnLocal.X, 3, spawnLocal.Y) * CFrame.Angles(0, math.pi, 0),
		valley,
		INVISIBLE
	)
	local station = Instance.new("Folder")
	station.Name = "Station"
	station.Parent = valley
	local zones = Instance.new("Model")
	zones.Name = "Zones"
	zones.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- le client lit les zones (aperçu)
	local zoneCounts: { [string]: number } = {}
	for _, zone in TEMPLATE.Zones do
		local heights = ZONE_HEIGHTS[zone.kind]
		local center = (zone.min + zone.max) / 2 * SCALE
		local size = (zone.max - zone.min) * SCALE
		-- Alpha, lot 2 : plusieurs zones d'un même genre (2e couloir de remontée) : Lift_1, Lift_2.
		zoneCounts[zone.kind] = (zoneCounts[zone.kind] or 0) + 1
		local part = newPart(
			`{zone.kind}_{zoneCounts[zone.kind]}`,
			Vector3.new(size.X, heights.size * SCALE, size.Y),
			originCFrame * CFrame.new(center.X, heights.center * SCALE, center.Y),
			zones,
			INVISIBLE
		)
		part:SetAttribute("ZoneKind", zone.kind)
		part:SetAttribute("ValleyIndex", place.index)
		CollectionService:AddTag(part, ZONE_TAG)
	end
	zones.Parent = valley
	buildDressing(valley, originCFrame)
	valley.PrimaryPart = origin
	valley:SetAttribute("ValleyIndex", place.index)
	valley:SetAttribute("OriginCFrame", originCFrame)
	local boundsMin, boundsMax = TEMPLATE.BoundsMin * SCALE, TEMPLATE.BoundsMax * SCALE
	valley:SetAttribute("BoundsMin", Vector3.new(boundsMin.X, 0, boundsMin.Y))
	valley:SetAttribute("BoundsMax", Vector3.new(boundsMax.X, 0, boundsMax.Y))
	valley:SetAttribute("State", "Free")
	valley:SetAttribute("OwnerUserId", 0)
	valley:SetAttribute("OwnerName", "")
	valley.Parent = parent
end

-- ===== Horizon =====

local ROCK_FAR, SNOW_FAR = Color3.fromHex("4E596B"), Color3.fromHex("DCE6F3") -- RockFar #4E596B (DEC-046, Art Bible §27.5)
local FAR_PROPS: { [string]: any } = {
	Material = Enum.Material.SmoothPlastic,
	CanCollide = false,
	CanQuery = false,
	CastShadow = false,
}
local MAX_PART = 2040
local LOWEST_CENTER = -480 -- au-dessus de FallenPartsDestroyHeight (-500 par défaut)

local function hash(i: number, salt: number): number
	local v = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453
	return v - math.floor(v)
end

-- Sommet de repli : bloc (s, 0,6 s, s) dont la grande diagonale est verticale (un coin en haut), enterré ; calotte
-- de neige = même bloc réduit, coin 0,5 % plus haut. Renvoie le nombre de pièces.
local function fallbackPeak(parent: Instance, base: Vector3, height: number, yaw: number): number
	local sink = 0.35 * height
	local halfDiagonal = height + sink
	local dims = Vector3.new(1, 0.6, 1)
	local s = math.min(MAX_PART, 2 * halfDiagonal / dims.Magnitude)
	halfDiagonal = s * dims.Magnitude / 2
	local top = base + Vector3.new(0, height, 0)
	if top.Y - halfDiagonal < LOWEST_CENTER then
		top = Vector3.new(top.X, LOWEST_CENTER + halfDiagonal, top.Z)
	end
	local diagonal = dims.Unit
	local axis = diagonal:Cross(Vector3.yAxis)
	local angle = math.acos(math.clamp(diagonal:Dot(Vector3.yAxis), -1, 1))
	local rotation = CFrame.Angles(0, yaw, 0) * CFrame.fromAxisAngle(axis.Unit, angle)
	local rock = table.clone(FAR_PROPS)
	rock.Color = ROCK_FAR
	newPart("Peak", dims * s, rotation + (top - Vector3.new(0, halfDiagonal, 0)), parent, rock)
	local capScale = 0.42
	local capHalf = halfDiagonal * capScale
	local snow = table.clone(FAR_PROPS)
	snow.Color = SNOW_FAR
	local capTop = top + Vector3.new(0, height * 0.005 + 0.5, 0)
	newPart("PeakSnow", dims * s * capScale, rotation + (capTop - Vector3.new(0, capHalf, 0)), parent, snow)
	return 2
end

-- Chaîne de repli : prisme (bloc tourné de 45° autour de sa longueur), arête horizontale en haut, + 2 sommets.
local function fallbackRange(parent: Instance, base: Vector3, height: number, yaw: number, salt: number): number
	local section = math.min(MAX_PART, (height * 0.75 + 0.3 * height) * math.sqrt(2))
	local halfDiagonal = section / math.sqrt(2)
	local ridgeTop = math.max(base.Y + height * 0.75, LOWEST_CENTER + halfDiagonal)
	local frame = CFrame.new(base.X, ridgeTop - halfDiagonal, base.Z) * CFrame.Angles(0, yaw, 0)
	local rock = table.clone(FAR_PROPS)
	rock.Color = ROCK_FAR
	newPart("Range", Vector3.new(MAX_PART, section, section), frame * CFrame.Angles(math.rad(45), 0, 0), parent, rock)
	local count = 1
	for k = -1, 1, 2 do
		local offset = (frame * CFrame.new(k * (300 + 300 * hash(salt, k)), 0, 0)).Position
		count += fallbackPeak(
			parent,
			Vector3.new(offset.X, base.Y, offset.Z),
			height * (0.85 + 0.15 * hash(salt, k + 5)),
			yaw + k
		)
	end
	return count
end

-- LevelOfDetail Disabled sur le Model ET sur chaque Model descendant (2026-12-07, DEC-044, capture 10 de
-- docs/reports/rendu-lointain/) : le réglage du seul parent Horizon ne suffit pas, le moteur simplifiait les
-- sous-modèles copiés (trous du sommet C) ; après réglage des 33 Models de MET_Map.Horizon, plus aucun trou.
local function disableLevelOfDetail(model: Model)
	local models: { Model } = { model }
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Model") then
			table.insert(models, descendant)
		end
	end
	for _, each in models do
		pcall(function()
			each.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
		end)
	end
end

-- Modèle de l'Art : copie, échelle (hauteur visée, pièces <= 2 040 studs), pied à `base`, face vers le centre.
local function placeHorizonAsset(asset: Model, parent: Instance, base: Vector3, height: number, yaw: number): number
	local copy = asset:Clone()
	disableLevelOfDetail(copy)
	local extents = copy:GetExtentsSize()
	local factor = height / math.max(extents.Y, 1)
	local largest = 0
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			largest = math.max(largest, descendant.Size.X, descendant.Size.Y, descendant.Size.Z)
		end
	end
	if largest > 0 then
		factor = math.min(factor, MAX_PART / largest)
	end
	if math.abs(factor - 1) > 1e-3 then
		copy:ScaleTo(copy:GetScale() * factor)
	end
	local count = 0
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			if descendant:IsA("MeshPart") then
				pcall(function()
					-- Precise (2026-12-07, réglé dans MET_Sandbox par le Studio Director) : jamais de maillage simplifié
					-- par le moteur pour les 64 MeshParts d'horizon ; les trous restants viennent du maillage (Art).
					descendant.RenderFidelity = Enum.RenderFidelity.Precise
				end)
			end
			count += 1
		end
	end
	copy:PivotTo(CFrame.new(base) * CFrame.Angles(0, yaw, 0))
	copy.Parent = parent
	return count
end

type HorizonStats = { parts: number, assets: number, fallbacks: number }

local function buildHorizon(parent: Instance): HorizonStats
	local stats: HorizonStats = { parts = 0, assets = 0, fallbacks = 0 }
	local root = ReplicatedStorage:FindFirstChild(ASSETS_FOLDER)
	local folder = if root then root:FindFirstChild(HORIZON_FOLDER) else nil
	local function asset(name: string): Model?
		local found = if folder then folder:FindFirstChild(name) else nil
		return if found and found:IsA("Model") then found else nil
	end
	local baseY = GROUND_Y - 40 * SCALE -- pieds cachés derrière les contreforts
	local rings = {
		{
			count = 14,
			gap = 250,
			spread = 200,
			height = 230,
			heightSpread = 90,
			names = {
				"MET_Horizon_Peak_A",
				"MET_Horizon_Peak_B",
				"MET_Horizon_Peak_C",
				"MET_Horizon_Peak_D",
				"MET_Horizon_Peak_E",
			},
		},
		{
			count = 18,
			gap = 1300,
			spread = 600,
			height = 340,
			heightSpread = 110,
			names = {
				"MET_Horizon_FarRange_A",
				"MET_Horizon_Curtain_A",
				"MET_Horizon_FarRange_B",
				"MET_Horizon_Curtain_B",
			},
		},
	}
	for ringIndex, ring in rings do
		for i = 1, ring.count do
			local salt = ringIndex * 100 + i
			local angle = (i - 1 + 0.4 * hash(salt, 1)) / ring.count * 2 * math.pi
			local dx, dz = math.sin(angle), math.cos(angle)
			local gap = ring.gap + ring.spread * hash(salt, 2)
			local t = math.min(
				(EXTENT_X + gap) / math.max(math.abs(dx), 1e-6),
				(EXTENT_Z + gap) / math.max(math.abs(dz), 1e-6)
			)
			local base = Vector3.new(dx * t * SCALE, baseY, dz * t * SCALE)
			local height = (ring.height + ring.heightSpread * hash(salt, 3)) * SCALE + (GROUND_Y - baseY)
			local yaw = math.atan2(dx, dz) + (hash(salt, 4) - 0.5) * 0.6 -- face avant (-Z) tournée vers le centre
			local name = ring.names[(i - 1) % #ring.names + 1]
			local model = asset(name)
			if model then
				stats.parts += placeHorizonAsset(model, parent, base, height, yaw)
				stats.assets += 1
			elseif ringIndex == 1 then
				stats.parts += fallbackPeak(parent, base, height, yaw)
				stats.fallbacks += 1
			else
				stats.parts += fallbackRange(parent, base, height, yaw, salt)
				stats.fallbacks += 1
			end
		end
		maybeYield()
	end
	return stats
end

-- ===== Silhouette du massif (rendu lointain) =====

local SILHOUETTE_CELL = 80 -- m : maille de la silhouette
local SILHOUETTE_MIN = Vector2.new(-680, -200) -- m : massif commun et murs de cirque des 6 vallées
local SILHOUETTE_MAX = Vector2.new(680, 200)
local SILHOUETTE_SINK = 8 -- studs sous le terrain aux sommets de la maille
local SILHOUETTE_MARGIN = 4 -- studs : marge sous chaque point échantillonné (lissage des voxels)
local SILHOUETTE_SAMPLES = 16 -- subdivisions par triangle pour le contrôle « toujours sous le terrain » (5 m)
local SILHOUETTE_THICKNESS = 1
local SILHOUETTE_ROCK_SLOPE = math.cos(math.rad(42)) -- normale plus couchée : couleur de roche

local function terrainY(x: number, z: number): number
	local h = worldHeight(x, z)
	return GROUND_Y + h * SCALE
end

-- Triangle 3D en deux WedgePart (méthode classique : sommet `a` opposé au plus long côté).
local function addTriangle(a: Vector3, b: Vector3, c: Vector3, parent: Instance, color: Color3): number
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 1e-6 then
		return 0
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local count = 0
	for k = 1, 2 do
		local depth = if k == 1 then math.abs(ab:Dot(back)) else math.abs(ac:Dot(back))
		if height > 0.05 and depth > 0.05 then
			local wedge = Instance.new("WedgePart")
			wedge.Name = "Silhouette"
			wedge.Anchored = true
			wedge.CanCollide = false
			wedge.CanQuery = false
			wedge.CanTouch = false
			wedge.CastShadow = false
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Color = color
			wedge.Size = Vector3.new(SILHOUETTE_THICKNESS, height, depth)
			wedge.CFrame = if k == 1
				then CFrame.fromMatrix((a + b) / 2, right, up, back)
				else CFrame.fromMatrix((a + c) / 2, -right, up, -back)
			wedge.Parent = parent
			count += 1
		end
	end
	return count
end

-- Maillage grossier du massif. Garantie « toujours sous le terrain » : chaque triangle est échantillonné (pas de
-- 5 m) ; son déficit (plan au-dessus du terrain - marge) abaisse ses 3 sommets ; un sommet prend le plus grand
-- déficit de ses triangles, donc chaque plan descend d'au moins son déficit partout (combinaison convexe).
type Corner = { number }

local function buildSilhouette(parent: Instance): number
	local nx = math.floor((SILHOUETTE_MAX.X - SILHOUETTE_MIN.X) / SILHOUETTE_CELL + 0.5)
	local nz = math.floor((SILHOUETTE_MAX.Y - SILHOUETTE_MIN.Y) / SILHOUETTE_CELL + 0.5)
	local vertices: { { Vector3 } } = {}
	for i = 0, nx do
		local column: { Vector3 } = {}
		for j = 0, nz do
			local x = SILHOUETTE_MIN.X + i * SILHOUETTE_CELL
			local z = SILHOUETTE_MIN.Y + j * SILHOUETTE_CELL
			column[j + 1] = Vector3.new(x * SCALE, terrainY(x, z) - SILHOUETTE_SINK, z * SCALE)
		end
		vertices[i + 1] = column
		maybeYield()
	end
	-- Triangles : chaque maille coupée en deux (indices de sommets {i, j}).
	local triangles: { { Corner } } = {}
	for i = 1, nx do
		for j = 1, nz do
			table.insert(triangles, { { i, j }, { i + 1, j }, { i + 1, j + 1 } })
			table.insert(triangles, { { i, j }, { i + 1, j + 1 }, { i, j + 1 } })
		end
	end
	local lower: { [number]: number } = {}
	local function key(corner: Corner): number
		return corner[1] * 1000 + corner[2]
	end
	for _, tri in triangles do
		local a, b, c = vertices[tri[1][1]][tri[1][2]], vertices[tri[2][1]][tri[2][2]], vertices[tri[3][1]][tri[3][2]]
		local deficit = 0
		for u = 0, SILHOUETTE_SAMPLES do
			for v = 0, SILHOUETTE_SAMPLES - u do
				local wa, wb = u / SILHOUETTE_SAMPLES, v / SILHOUETTE_SAMPLES
				local p = a * wa + b * wb + c * (1 - wa - wb)
				local ground = terrainY(p.X / SCALE, p.Z / SCALE) - SILHOUETTE_MARGIN
				deficit = math.max(deficit, p.Y - ground)
			end
		end
		for _, corner in tri do
			lower[key(corner)] = math.max(lower[key(corner)] or 0, deficit)
		end
		maybeYield()
	end
	local count = 0
	for _, tri in triangles do
		local points: { Vector3 } = {}
		for index, corner in tri do
			points[index] = vertices[corner[1]][corner[2]] - Vector3.new(0, lower[key(corner)] or 0, 0)
		end
		local normal = (points[2] - points[1]):Cross(points[3] - points[1])
		local steep = normal.Magnitude > 0 and math.abs(normal.Unit.Y) < SILHOUETTE_ROCK_SLOPE
		local color = if steep then MATERIAL_COLORS[Enum.Material.Rock] else MATERIAL_COLORS[Enum.Material.Snow]
		count += addTriangle(points[1], points[2], points[3], parent, color)
	end
	return count
end

-- ===== Lumière (Art Bible §27.4, jour de référence ; propriétés seulement, aucune image importée) =====

local function backup(instance: Instance, property: string)
	local key = "MET_Backup_" .. property
	if instance:GetAttribute(key) == nil then
		local ok, value = pcall(function()
			return (instance :: any)[property]
		end)
		if ok and value ~= nil then
			pcall(function()
				instance:SetAttribute(key, if typeof(value) == "EnumItem" then value.Name else value)
			end)
		end
	end
end

local function setProps(instance: Instance, props: { [string]: any }, notes: { string })
	for property, value in props do
		backup(instance, property)
		local ok = pcall(function()
			(instance :: any)[property] = value
		end)
		if not ok then
			table.insert(notes, `{instance.ClassName}.{property} non modifiable`)
		end
	end
end

local function findOrCreate(className: string, name: string): Instance
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = Lighting
	return created
end

local function applyLighting(notes: { string })
	setProps(Lighting, {
		Technology = Enum.Technology.Future,
		ClockTime = 13.5,
		GeographicLatitude = 46,
		Brightness = 2.6,
		ExposureCompensation = -0.2,
		Ambient = Color3.fromHex("4B5568"),
		OutdoorAmbient = Color3.fromHex("8E9CB4"),
		ColorShift_Top = Color3.fromHex("FFE6C4"),
		ColorShift_Bottom = Color3.fromHex("9DB4D6"),
		EnvironmentDiffuseScale = 0.7,
		EnvironmentSpecularScale = 0.6,
		GlobalShadows = true,
		ShadowSoftness = 0.15,
	}, notes)
	setProps(findOrCreate("Atmosphere", "MET_Atmosphere"), {
		Density = 0.32,
		Offset = 0.3,
		Color = Color3.fromHex("C9D6EA"),
		Decay = Color3.fromHex("7F93B0"),
		Glare = 0.25,
		Haze = 1,
	}, notes)
	setProps(findOrCreate("Sky", "MET_Sky"), {
		CelestialBodiesShown = true,
		SunAngularSize = 14,
		MoonAngularSize = 9,
		StarCount = 3000,
	}, notes)
	setProps(findOrCreate("ColorCorrectionEffect", "MET_ColorCorrection"), {
		Contrast = 0.08,
		Saturation = 0.06,
		TintColor = Color3.fromHex("F6F9FF"),
	}, notes)
	setProps(findOrCreate("BloomEffect", "MET_Bloom"), { Intensity = 0.35, Size = 24, Threshold = 1.8 }, notes)
	setProps(findOrCreate("SunRaysEffect", "MET_SunRays"), { Intensity = 0.04, Spread = 0.5 }, notes)
end

-- ===== Exécution =====

local function checkScale(): string?
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local config = if shared then shared:FindFirstChild("Config") else nil
	local worldModule = if config then config:FindFirstChild("World") else nil
	if worldModule == nil or not worldModule:IsA("ModuleScript") then
		return nil
	end
	local ok, world = pcall(require, worldModule)
	if ok and typeof(world) == "table" and typeof((world :: any).StudsPerMeter) == "number" then
		local codeScale = (world :: any).StudsPerMeter
		if math.abs(codeScale - SCALE) > 1e-6 then
			return `Config/World.StudsPerMeter = {codeScale} mais SCALE = {SCALE} dans l'outil : aligner les deux`
		end
	end
	return nil
end

-- Carte existante de cette structure et de cette échelle (modes partiels), sinon erreur (rien n'est modifié).
local function existingMap(mode: string): Instance
	local map = Workspace:FindFirstChild(MAP_NAME)
	if map == nil then
		error(`[BuildMountain] {mode} : MET_Map absente, lancer d'abord l'outil complet : rien n'a été modifié`)
	end
	local mapScale = map:GetAttribute(SCALE_ATTRIBUTE)
	if typeof(mapScale) ~= "number" or math.abs(mapScale - SCALE) > 1e-6 then
		error(`[BuildMountain] {mode} : carte à l'échelle {mapScale}, outil à {SCALE} : rien n'a été modifié`)
	end
	local mapVersion = map:GetAttribute("Version")
	if mapVersion ~= VERSION then
		error(
			`[BuildMountain] {mode} : carte {mapVersion}, outil {VERSION} (relief peut-être différent) : relancer l'outil complet`
		)
	end
	return map
end

local function mapReliefVersion(map: Instance): string
	local value = map:GetAttribute(RELIEF_ATTRIBUTE)
	return if typeof(value) == "string" then value else RELIEF_LEGACY
end

-- Forêt et sapins des décors (remplacés) sur une carte existante.
local function replaceVegetation(map: Instance): TreeStats
	dressingTreeStats = newTreeStats()
	local stats = buildForest(map)
	local valleysFolder = map:FindFirstChild(VALLEYS_FOLDER)
	for _, valley in (if valleysFolder then valleysFolder:GetChildren() else {}) do
		local dressing = valley:FindFirstChild("Dressing_Abandoned")
		local origin = valley:GetAttribute("OriginCFrame")
		if dressing and typeof(origin) == "CFrame" then
			addDressingTrees(dressing, origin, dressingTreeStats)
		end
	end
	return stats
end

-- VEGETATION_ONLY : remplace seulement la forêt et les sapins des décors sur la carte existante (terrain, vallées,
-- horizon et lumière intacts). Exige une carte de cette version, de cette échelle et de ce relief.
local function runVegetationOnly(startedAt: number): string
	local map = existingMap("VEGETATION_ONLY")
	local relief = mapReliefVersion(map)
	if relief ~= RELIEF_VERSION then
		error(
			`[BuildMountain] VEGETATION_ONLY : relief de la carte {relief}, outil {RELIEF_VERSION} : lancer RELIEF_ONLY (il refait aussi la forêt) : rien n'a été modifié`
		)
	end
	setStatus("en cours : forêt (carte conservée)")
	local stats = replaceVegetation(map)
	local summary = string.format(
		"forêt %s remplacée sur MET_Map %s %s (terrain non modifié) ; %s ; %s ; %.1f s",
		FOREST_VERSION,
		VERSION,
		RELIEF_VERSION,
		treeSummary("forêt", stats),
		treeSummary("décors", dressingTreeStats),
		os.clock() - startedAt
	)
	setStatus("terminé : " .. summary)
	print("[BuildMountain] " .. summary)
	return summary
end

-- RELIEF_ONLY : réécrit les blocs de terrain que le relief modelé change puis la forêt. Carte relief-1 (ou sans
-- attribut) ou déjà RELIEF_VERSION (idempotent) : comparaison relief naturel / relief du code. Carte d'une version
-- précédente connue (PREVIOUS_SCULPTS, relief-2) : comparaison relief de cette version / relief du code (les blocs
-- modelés autrefois et rendus au naturel sont aussi réécrits). Autre version : refusé (lancer l'outil complet).
local function runReliefOnly(startedAt: number): string
	local map = existingMap("RELIEF_ONLY")
	local before = mapReliefVersion(map)
	local previous: ReliefSculpt? = if before == RELIEF_VERSION then nil else PREVIOUS_SCULPTS[before]
	if before ~= RELIEF_LEGACY and before ~= RELIEF_VERSION and previous == nil then
		error(
			`[BuildMountain] RELIEF_ONLY : relief de la carte {before}, outil {RELIEF_VERSION} : lancer l'outil complet : rien n'a été modifié`
		)
	end
	local terrain = Workspace.Terrain
	local stats: ChunkStats = { filled = 0, interior = 0, rock = 0, columns = 0 }
	local blocksX = math.floor((TERRAIN_MAX.X - TERRAIN_MIN.X) / BLOCK + 0.5)
	local blocksZ = math.floor((TERRAIN_MAX.Z - TERRAIN_MIN.Z) / BLOCK + 0.5)
	local total = blocksX * blocksZ
	local done, written, lastReport = 0, 0, 0
	for bx = 0, blocksX - 1 do
		for bz = 0, blocksZ - 1 do
			if writeChunk(terrain, TERRAIN_MIN.X + bx * BLOCK, TERRAIN_MIN.Z + bz * BLOCK, stats, true, previous) then
				written += 1
			end
			done += 1
			maybeYield()
		end
		local percent = math.floor(done / total * 100)
		if percent >= lastReport + 10 then
			lastReport = percent
			setStatus(`en cours : relief {percent} % ({written} blocs réécrits)`)
			print(
				`[BuildMountain] relief {percent} % ({done}/{total} blocs lus, {written} réécrits, {os.clock() - startedAt} s)`
			)
		end
	end
	-- Attribut posé dès que le terrain est écrit : si la forêt échoue, la carte est déjà au bon relief.
	map:SetAttribute(RELIEF_ATTRIBUTE, RELIEF_VERSION)
	setStatus("en cours : forêt (relief modelé)")
	local forest = replaceVegetation(map)
	local summary = string.format(
		"relief %s -> %s sur MET_Map %s : %d blocs de terrain réécrits sur %d (%d colonnes, %d voxels, roche %.0f %%) ; %s ; %s ; vallées, horizon (silhouette comprise), lumière intacts ; %.1f s",
		before,
		RELIEF_VERSION,
		VERSION,
		written,
		total,
		stats.columns,
		stats.filled,
		stats.rock / math.max(stats.columns, 1) * 100,
		treeSummary("forêt", forest),
		treeSummary("décors", dressingTreeStats),
		os.clock() - startedAt
	)
	setStatus("terminé : " .. summary)
	print("[BuildMountain] " .. summary)
	return summary
end

local function run(): string
	local startedAt = os.clock()
	if RunService:IsRunning() then
		error("[BuildMountain] à lancer en mode Édition seulement (pas en Play) : rien n'a été modifié")
	end
	local scaleProblem = checkScale()
	if scaleProblem then
		error(`[BuildMountain] {scaleProblem} : rien n'a été modifié`)
	end
	if RELIEF_ONLY then
		return runReliefOnly(startedAt)
	elseif VEGETATION_ONLY then
		return runVegetationOnly(startedAt)
	end
	dressingTreeStats = newTreeStats()
	local old = Workspace:FindFirstChild(MAP_NAME)
	if old then
		local valleysFolder = old:FindFirstChild(VALLEYS_FOLDER)
		for _, valley in (if valleysFolder then valleysFolder:GetChildren() else {}) do
			local station = valley:FindFirstChild("Station")
			if station and #station:GetChildren() > 0 then
				error(
					`[BuildMountain] {valley.Name}.Station n'est pas vide (station de joueur ?) : rien n'a été modifié`
				)
			end
		end
	end

	local terrain = Workspace.Terrain
	local notes: { string } = {}
	setStatus("en cours : effacement")
	-- Silhouette maillée de l'Art (MASSIF_SILHOUETTE_MESH) : mise de côté AVANT la destruction de l'ancienne carte,
	-- garée dans Workspace (même position monde, toujours visible) puis replacée dans le nouvel Horizon. Si l'outil
	-- échoue entre-temps, elle reste dans Workspace.MassifSilhouetteMesh (à replacer à la main dans MET_Map.Horizon).
	-- Cherchée aussi dans Workspace (reste d'une exécution interrompue).
	local silhouetteMesh: Model? = nil
	do
		local oldHorizon = if old then old:FindFirstChild("Horizon") else nil
		local found = if oldHorizon then oldHorizon:FindFirstChild(MASSIF_SILHOUETTE_MESH) else nil
		if found == nil then
			found = Workspace:FindFirstChild(MASSIF_SILHOUETTE_MESH)
		end
		if found and found:IsA("Model") then
			silhouetteMesh = found
			found.Parent = Workspace
		end
	end
	if old then
		local oldMin, oldMax = old:GetAttribute("TerrainMin"), old:GetAttribute("TerrainMax")
		if typeof(oldMin) == "Vector3" and typeof(oldMax) == "Vector3" then
			clearRegion(terrain, oldMin, oldMax)
			table.insert(notes, `ancienne carte {old:GetAttribute("Version") or "?"} remplacée`)
		end
		old:Destroy()
	end
	clearRegion(terrain, TERRAIN_MIN, TERRAIN_MAX)

	for material, color in MATERIAL_COLORS do
		terrain:SetMaterialColor(material, color)
	end

	local stats: ChunkStats = { filled = 0, interior = 0, rock = 0, columns = 0 }
	local blocksX = math.floor((TERRAIN_MAX.X - TERRAIN_MIN.X) / BLOCK + 0.5)
	local blocksZ = math.floor((TERRAIN_MAX.Z - TERRAIN_MIN.Z) / BLOCK + 0.5)
	local total = blocksX * blocksZ
	local done = 0
	local lastReport = 0
	for bx = 0, blocksX - 1 do
		for bz = 0, blocksZ - 1 do
			writeChunk(terrain, TERRAIN_MIN.X + bx * BLOCK, TERRAIN_MIN.Z + bz * BLOCK, stats)
			done += 1
			maybeYield()
		end
		local percent = math.floor(done / total * 100)
		if percent >= lastReport + 10 then
			lastReport = percent
			setStatus(`en cours : terrain {percent} %`)
			print(`[BuildMountain] terrain {percent} % ({done}/{total} blocs, {os.clock() - startedAt} s)`)
		end
	end

	setStatus("en cours : vallées et horizon")
	local map = Instance.new("Model")
	map.Name = MAP_NAME
	map:SetAttribute("Version", VERSION)
	map:SetAttribute(RELIEF_ATTRIBUTE, RELIEF_VERSION)
	map:SetAttribute("TerrainMin", TERRAIN_MIN)
	map:SetAttribute("TerrainMax", TERRAIN_MAX)
	map:SetAttribute(SCALE_ATTRIBUTE, SCALE)
	map:SetAttribute("GroundY", GROUND_Y)
	map:SetAttribute("Layout", "2x3, nord tourné de 180°")

	local massif = Instance.new("Model")
	massif.Name = "Massif"
	local summit, summitHeight = Vector3.zero, -math.huge
	for x = -700, 700, 10 do
		for z = -200, 280, 10 do
			local h = worldHeight(x, z)
			if h > summitHeight then
				summit, summitHeight = Vector3.new(x, h, z), h
			end
		end
		maybeYield()
	end
	newPart(
		"Summit",
		Vector3.new(4, 4, 4),
		CFrame.new(summit.X * SCALE, GROUND_Y + summitHeight * SCALE, summit.Z * SCALE),
		massif,
		INVISIBLE
	)
	massif:SetAttribute("SummitMeters", math.floor(summitHeight + 0.5))
	massif.Parent = map

	local valleysFolder = Instance.new("Folder")
	valleysFolder.Name = VALLEYS_FOLDER
	valleysFolder.Parent = map
	for _, place in VALLEYS do
		buildValley(place, valleysFolder)
		maybeYield()
	end

	local horizon = Instance.new("Model")
	horizon.Name = "Horizon"
	horizon.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- toujours visible sous streaming
	pcall(function()
		horizon.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled -- jamais remplacé par un maillage simplifié
	end)
	local horizonStats = buildHorizon(horizon)
	if MASSIF_SILHOUETTE then
		setStatus("en cours : silhouette du massif")
		local silhouette = Instance.new("Model")
		silhouette.Name = "MassifSilhouette"
		local silhouetteParts = buildSilhouette(silhouette)
		silhouette.Parent = horizon
		horizonStats.parts += silhouetteParts
		table.insert(notes, `silhouette du massif : {silhouetteParts} pièces sous le terrain`)
	end
	if silhouetteMesh then
		-- Replacée telle quelle (pièces déjà tournées de 180° dans Studio : ne pas la déplacer ni la re-pivoter).
		disableLevelOfDetail(silhouetteMesh)
		silhouetteMesh.Parent = horizon
		table.insert(notes, `{MASSIF_SILHOUETTE_MESH} conservée dans Horizon`)
	else
		table.insert(
			notes,
			`{MASSIF_SILHOUETTE_MESH} absente : la poser avec tools/blender/finish_massif_silhouette_studio.luau`
		)
	end
	horizon.Parent = map
	if VEGETATION then
		setStatus("en cours : forêt")
		local forestStats = buildForest(map)
		table.insert(notes, treeSummary("forêt", forestStats))
		table.insert(notes, treeSummary("décors", dressingTreeStats))
	end
	map.Parent = Workspace

	if APPLY_LIGHTING then
		applyLighting(notes)
	end
	if STREAMING_TARGET_RADIUS ~= nil then
		local ok = pcall(function()
			Workspace.StreamingTargetRadius = STREAMING_TARGET_RADIUS :: number
		end)
		table.insert(
			notes,
			if ok then `StreamingTargetRadius = {STREAMING_TARGET_RADIUS}` else "rayon de streaming non modifiable"
		)
	end
	-- Baseplate du modèle de place vide : utilisée nulle part (code, tests, outils), cachée sous le massif.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate:Destroy()
		table.insert(notes, "Baseplate supprimée (inutilisée)")
	end
	-- Mesures réelles du moteur (indicatives en mode Édition).
	local okCells, cells = pcall(function()
		return terrain:CountCells()
	end)
	if okCells then
		table.insert(notes, `cellules de terrain non vides : {cells}`)
	end
	local okMemory, memory = pcall(function()
		return Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.TerrainVoxels)
	end)
	if okMemory then
		table.insert(notes, string.format("mémoire TerrainVoxels (Studio) : %.0f Mo", memory))
	end
	local okStreaming, streaming = pcall(function()
		return Workspace.StreamingEnabled
	end)
	if okStreaming then
		if streaming then
			table.insert(
				notes,
				`StreamingEnabled, rayon cible {Workspace.StreamingTargetRadius} (3072 attendu ; mémoire mobile à mesurer par le QA)`
			)
		else
			table.insert(notes, "StreamingEnabled désactivé (§6 : à activer, avec un rayon couvrant le massif)")
		end
	end

	local summary = string.format(
		"MET_Map %s (%s) créée (échelle %g studs/m) : 6 vallées %dx%d studs + massif (sommet %d m = %d studs) ; terrain X[%d,%d] Z[%d,%d] Y[%d,%d], %d blocs, %d colonnes, %d voxels écrits + %d d'intérieur plein, roche %.0f %% ; horizon %d pièces (%d modèles de l'Art, %d replis) ; %.1f s%s",
		VERSION,
		RELIEF_VERSION,
		SCALE,
		VALLEY_WIDTH * SCALE,
		(TEMPLATE.BoundsMax.Y - TEMPLATE.BoundsMin.Y) * SCALE,
		math.floor(summitHeight + 0.5),
		math.floor(summitHeight * SCALE + 0.5),
		TERRAIN_MIN.X,
		TERRAIN_MAX.X,
		TERRAIN_MIN.Z,
		TERRAIN_MAX.Z,
		TERRAIN_MIN.Y,
		TERRAIN_MAX.Y,
		total,
		stats.columns,
		stats.filled,
		stats.interior,
		stats.rock / math.max(stats.columns, 1) * 100,
		horizonStats.parts,
		horizonStats.assets,
		horizonStats.fallbacks,
		os.clock() - startedAt,
		if #notes > 0 then " ; " .. table.concat(notes, " ; ") else ""
	)
	setStatus("terminé : " .. summary)
	print("[BuildMountain] " .. summary)
	return summary
end

if RUN_IN_BACKGROUND then
	setStatus("en cours : démarrage")
	task.spawn(function()
		local ok, result = pcall(run)
		if not ok then
			setStatus("échec : " .. tostring(result))
			warn("[BuildMountain] échec : " .. tostring(result))
		end
	end)
	return "BuildMountain lancé en arrière-plan : suivre Workspace.MET_BuildMountainStatus (puis enregistrer la place)"
end
return run()
