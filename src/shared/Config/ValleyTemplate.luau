--!strict
-- ValleyTemplate : gabarit d'une vallée en MÈTRES de jeu (zones, Spawn, entrée des visiteurs, tracé conseillé) et relief local pur (fonction de hauteur déterministe). Propriétaire : lead-luau-developer.
--
-- Source unique du gabarit (phase 3, docs/TechnicalArchitecture.md §8 nonies) :
-- - Config/World en tire les valeurs en studs (x World.StudsPerMeter) : DefaultBounds*, Visitor*, GuideSlope.
-- - tools/studio/BuildMountain.luau RECOPIE tel quel le bloc « RELIEF » ci-dessous (outil autonome, sans
--   require) ; tools/studio/check_relief_sync.py vérifie que les deux copies sont identiques.
-- - tests/unit/Mountain.spec vérifie le gabarit et le relief (zones planes, couloirs réguliers, raccord entre
--   vallées voisines, tracé conseillé accepté par SlopeRules et téléski conseillé trouvé).
--
-- Repère local (comme le repère Origin de chaque vallée) : X en travers, Z vers le haut de la vallée (le versant,
-- puis le massif commun), hauteur 0 = fond plat du front de neige. Toutes les valeurs ci-dessous sont en mètres ;
-- `s` = studs par mètre (World.StudsPerMeter). Le relief est identique pour toute valeur de s (homothétie) : seule
-- la résolution du terrain (voxels de 4 studs) change.
--
-- Relief d'une vallée (D2 : terrain fixe conçu à la main ; DEC-011 : même relief pour les 6 vallées) :
-- - Profil en long (Profile) : front de neige plat jusqu'à z = 40 m, versant 13 % puis 26 % puis 16 % jusqu'à
--   68 m à z = 400 m, replat de la gare amont jusqu'à z = 440 m ; coudes adoucis (moyenne glissante de 20 m).
-- - Couloirs et front de neige (zones + 8 m de marge) : plats EN TRAVERS (hauteur = profil seul) et sans bruit :
--   pente régulière pour les pistes et le téléski, sol plat pour construire.
-- - Crêtes latérales : montent depuis le bord du fond (x = -165 m à gauche ; 160 m puis 120 m à droite) jusqu'au
--   bord du gabarit (x = ±200 m), 30 m au front de neige et 72 m en haut ; même hauteur des deux côtés, donc deux
--   vallées voisines se raccordent sans marche (pavage en X de période 400 m).
-- - Bruit (rochers, bosses) hors des zones seulement : fbm périodique en X (période 400 m), nul dans les zones,
--   croissant sur 30 m.
-- - Au-delà du haut du gabarit : mur de cirque (+55 m sur 130 m) ; au-delà du bas : la vallée descend (-25 m sur
--   170 m). Le raccord au massif commun et aux bords de la carte est fait par l'outil (hors gabarit seulement).
-- - Relief modelé (relief-3 ; DEC-062 ; TEMPLATE.Sculpt) : replat du grand chalet (hauteur PAR VALLÉE, PlateauHeights),
--   rampe du sentier, village de montagne (terrasses, Grand-Rue <= 13 %, voie ferrée à -22 m arrêtée aux portails des
--   tunnels). Hors des zones du gabarit (contrôle : py -I tools/studio/check_relief_footprints.py, écart <= 0,5 stud
--   sur zones, emplacements, entrée, Spawn ; tableau par vallée).

local Spots = require(script.Parent.Parent.Types.Spots)

export type ZoneSpec = { kind: string, min: Vector2, max: Vector2 }

export type ScaledZone = { kind: string, center: Vector2, size: Vector2 }

export type Scaled = {
	studsPerMeter: number,
	boundsMin: Vector2,
	boundsMax: Vector2,
	spawn: Vector2,
	visitorEntrance: Vector2,
	visitorExit: Vector2,
	zones: { ScaledZone },
	guideSlope: { Vector2 },
}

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

local ValleyTemplate = {}

ValleyTemplate.BoundsMin = TEMPLATE.BoundsMin
ValleyTemplate.BoundsMax = TEMPLATE.BoundsMax
ValleyTemplate.Spawn = TEMPLATE.Spawn
ValleyTemplate.VisitorEntrance = TEMPLATE.VisitorEntrance
ValleyTemplate.VisitorExit = TEMPLATE.VisitorExit
ValleyTemplate.Zones = table.freeze(table.clone(TEMPLATE.Zones)) :: { ZoneSpec }
ValleyTemplate.GuideSlope = table.freeze(table.clone(TEMPLATE.GuideSlope))
ValleyTemplate.FlatMargin = TEMPLATE.FlatMargin

-- Refonte B2 (hors bloc RELIEF : BuildMountain n'en a pas besoin) : emplacements FIXES du Réveil de la station, en
-- MÈTRES dans le repère local, `rot` = cran 0..23 (comme les bâtiments). Lus par CounterService (guichet, tapis,
-- panneau d'accueil), PadService (objets posés par les boutons : `spot` des fiches Config/EconomyProgression.Pads)
-- et Utilities/PadPlaces (place de chaque plaque, tirée de ces objets). Tous dans la zone Building, hors du disque du Spawn (12 m) et loin des vestiges
-- d'Émile (Config/Heritage). Le guichet et le panneau ne sont PAS des objets de station (aucun identifiant de
-- StationLedger) : une pose libre ultérieure ne les voit pas (DEC-048 : la construction par emplacements les
-- intégrera). "EmileSlope" = tracé conseillé (GuideSlope) ; "EmileTBar" = téléski conseillé (LiftRules.Suggest) ;
-- "Cafe" = réparation de la vieille buvette (Config/Heritage "Buvette").
export type Spot = { x: number, z: number, rot: number }
ValleyTemplate.Spots = table.freeze({
	Counter = table.freeze({ x = 20, z = -60, rot = 0 }),
	CounterMat = table.freeze({ x = 20, z = -56, rot = 0 }), -- tapis de service, derrière le comptoir
	-- Anciennes places FIXES des deux plaques (DEC-053), plus lues depuis le 2026-12-07 : chaque plaque est à
	-- l'emplacement de l'objet qu'elle achète (Utilities/PadPlaces). Gardées pour les anciens tests et outils.
	PadWork = table.freeze({ x = 12, z = -66, rot = 0 }),
	PadSmall = table.freeze({ x = 28, z = -66, rot = 0 }),
	WelcomeSign = table.freeze({ x = -20, z = -90, rot = 0 }),
	-- B6 : la location et le garage du Réveil se posent sur les EMPLACEMENTS Rental_A et Groomer_A (Emplacements
	-- ci-dessous ; `spot` de leurs boutons dans EconomyProgression.Pads). Anciennes places RentalCabin / Garage retirées.
	Fir1 = table.freeze({ x = -15, z = -75, rot = 0 }),
	-- Coin détente (test PS5 du 2026-12-08 : banc, transat et luge étaient éparpillés) : à l'est de la buvette, sur une
	-- rangée de 4 m, tous au cran 12 (façade vers +Z, donc tournés vers les pistes). Les anciens objets déjà posés
	-- (sauvegardes) gardent leur place : le profil stocke leurs coordonnées, pas le nom de l'emplacement.
	Bench1 = table.freeze({ x = 69, z = -62, rot = 12 }),
	Lantern1 = table.freeze({ x = 10, z = -40, rot = 0 }),
	Bunting1 = table.freeze({ x = 20, z = -48, rot = 0 }),
	Sled1 = table.freeze({ x = 77, z = -62, rot = 12 }),
	FlagPole1 = table.freeze({ x = 0, z = -60, rot = 0 }),
	Deckchair1 = table.freeze({ x = 73, z = -62, rot = 12 }),
}) :: { [string]: Spot }

-- ===== Construction encadrée (B6, DEC-048, DEC-051 ; docs/design/CONSTRUCTION_ENCADREE.md §3, §5.1) =====
-- Hors bloc RELIEF (BuildMountain n'en a pas besoin). Contrats : Types/Spots ; règles : Utilities/SpotRules ; contrôle :
-- tools/validation/economy_construction_spots_check.py (53 contrôles, recopie ces valeurs) et tests/unit/Spots.spec.
-- Gabarit COMMUN des 6 vallées (DEC-011) : mêmes identifiants partout. Positions en MÈTRES, tailles en STUDS
-- (taille max de l'objet, tous niveaux compris), `rot` = cran 0 / 6 / 12 / 18 (façade vers -Z, -X, +Z, +X).
-- Emplacements du front de neige : définitifs pour le prototype. Altitude et sommet : PROVISOIRES (terrasses à
-- modeler pour l'alpha ; familles verrouillées ici).
-- Échelle des tailles (studs par mètre de la carte) : World.StudsPerMeter (vérifié égal par SpotRules au chargement ;
-- World requiert ce module, d'où la valeur locale).
ValleyTemplate.SpotStudsPerMeter = 2.5
local PLAQUE_HALF_STUDS = 4 -- demi-côté de la plaque d'emplacement (8 × 8 studs, MET_Pad_Spot_A)
local EXIT_METERS = 3 -- sortie d'un avatar : 3 m devant la façade (§5.2 point 8)

type SpotSpec = Spots.SpotSpec

-- Façade (vecteur unitaire du plan local) d'un objet posé au cran `rot` : un modèle regarde -Z à rot 0.
local function facadeOf(rot: number): Vector2
	local yaw = math.rad(rot * 15)
	local x, z = -math.sin(yaw), -math.cos(yaw)
	return Vector2.new(math.round(x * 1e6) / 1e6, math.round(z * 1e6) / 1e6)
end
ValleyTemplate.FacadeOf = facadeOf

local function spot(
	id: string,
	family: Spots.SpotFamily,
	x: number,
	z: number,
	rot: number,
	sizeX: number,
	sizeZ: number,
	place: Spots.SpotPlace
): SpotSpec
	local facade = facadeOf(rot)
	local halfDepth = sizeZ / 2 / ValleyTemplate.SpotStudsPerMeter
	local plaqueInset = PLAQUE_HALF_STUDS / ValleyTemplate.SpotStudsPerMeter
	local center = Vector2.new(x, z)
	return table.freeze({
		id = id,
		family = family,
		x = x,
		z = z,
		rot = rot,
		size = Vector2.new(sizeX, sizeZ),
		place = place,
		plaque = center + facade * (halfDepth - plaqueInset),
		exit = center + facade * (halfDepth + EXIT_METERS),
	})
end

-- Liste ordonnée (identifiants stables, SAUVEGARDÉS) : spec §3.3.
local SPOT_LIST: { SpotSpec } = {
	spot("Rental_A", "Rental", -5, -45, 0, 32, 26, "Front"), -- place du bouton RentalCabin (Réveil)
	spot("Rental_B", "Rental", -30, -68, 18, 32, 26, "Front"),
	spot("Rental_C", "Rental", 90, -50, 6, 32, 26, "Front"),
	spot("Groomer_A", "Groomer", -40, -40, 12, 24, 32, "Front"), -- place du bouton Garage, porte vers les pistes
	spot("Groomer_B", "Groomer", -85, -30, 12, 24, 32, "Front"),
	spot("Groomer_C", "Groomer", 125, -30, 12, 24, 32, "Front"),
	spot("Shop_1", "Shop", 0, -25, 0, 16, 16, "Front"),
	spot("Shop_2", "Shop", 72, -30, 6, 16, 16, "Front"),
	spot("Shop_3", "Shop", 25, -95, 12, 16, 16, "Front"),
	spot("Shop_4", "Shop", -25, -45, 18, 16, 16, "Front"),
	spot("Sled_A", "Sled", -104, -50, 0, 20, 60, "Front"),
	spot("Sled_B", "Sled", 140, -60, 0, 20, 60, "Front"),
	spot("School_A", "School", -75, -75, 6, 48, 40, "Front"), -- V1-2 (2026-12-08) : cran 18 -> 6, façade vers le terrain des débutants
	spot("School_B", "School", -130, -101, 12, 48, 40, "Front"), -- V1-2 : (100 ; -85) cran 6 -> (-130 ; -101) cran 12, au pied du terrain
	spot("Hotel_A", "Hotel", -100, -100, 0, 64, 44, "Front"),
	spot("Hotel_B", "Hotel", 125, -98, 0, 64, 44, "Front"),
	spot("AltBar_A", "AltBar", -164, 345, 18, 32, 24, "Altitude"),
	spot("AltBar_B", "AltBar", -164, 310, 18, 32, 24, "Altitude"),
	spot("AltBar_C", "AltBar", -164, 275, 18, 32, 24, "Altitude"),
	spot("Treehouse_A", "Treehouse", -182, 90, 18, 24, 24, "Altitude"),
	spot("Treehouse_B", "Treehouse", -182, 150, 18, 24, 24, "Altitude"),
	spot("Treehouse_C", "Treehouse", 150, 120, 6, 24, 24, "Altitude"),
	spot("Summit_A", "Summit", -60, 520, 0, 64, 48, "Outside"),
	spot("Summit_B", "Summit", 60, 520, 0, 64, 48, "Outside"),
}
local SPOT_MAP: { [string]: SpotSpec } = {}
for _, entry in SPOT_LIST do
	SPOT_MAP[entry.id] = entry
end
ValleyTemplate.EmplacementList = table.freeze(SPOT_LIST)
ValleyTemplate.Emplacements = table.freeze(SPOT_MAP)

-- Terrain des débutants de l'école de ski (lot V1-2, CONTENU_V1 §3.2 et §7 n° 8 ; zone proposée par l'Art,
-- docs/reports/import-v1-beginner-2026-12-08.md, retenue par le Studio Director le 2026-12-08). Zone FIXE (la même
-- pour School_A et School_B) : rectangle x -150 à -110, z -86 à -26 (m), 40 × 60 m = 100 × 150 studs, modèle
-- `MET_School_Ground_A` posé au cran 0 (entrée côté -Z, vers le village ; on monte vers la montagne), tapis au repère
-- `Carpet_1`. Relief du jeu inchangé (D2) : la butte est un modèle posé sur le sol plat de la zone Building. Sortie des
-- avatars présents quand le terrain sort de la neige : devant l'entrée (z -89). Posé par Services/V1Service.
ValleyTemplate.SchoolGround = table.freeze({
	x = -130,
	z = -56,
	rot = 0,
	size = Vector2.new(100, 150), -- studs (L × P)
	plaque = Vector2.new(-130, -84), -- m : non utilisé pour une plaque (la plaque est sur l'emplacement de l'école)
	exit = Vector2.new(-130, -89), -- m
})

-- Familles (spec §3.2) : genres acceptés, plafond, déblocage, ordre d'affichage. Genres de l'alpha (SkiSchool, Hotel,
-- AltitudeBar, Treehouse, SummitChalet) : pas encore dans Types/Station, donc jamais acceptés par le serveur.
ValleyTemplate.EmplacementFamilies = table.freeze({
	Shop = table.freeze({
		accepts = table.freeze({ "PhotoSpot", "SkiLockers", "MulledWineStand" }),
		maxCount = 3,
		stage = "Notebook",
		order = 1,
	}),
	Sled = table.freeze({ accepts = table.freeze({ "KidsSledRun" }), maxCount = 1, stage = "Notebook", order = 2 }),
	Rental = table.freeze({ accepts = table.freeze({ "Rental" }), maxCount = 1, stage = "Awakening", order = 3 }),
	Groomer = table.freeze({ accepts = table.freeze({ "Groomer" }), maxCount = 1, stage = "Awakening", order = 4 }),
	School = table.freeze({ accepts = table.freeze({ "SkiSchool" }), maxCount = 1, stage = "Alpha", order = 5 }),
	Hotel = table.freeze({ accepts = table.freeze({ "Hotel" }), maxCount = 1, stage = "Alpha", order = 6 }),
	AltBar = table.freeze({ accepts = table.freeze({ "AltitudeBar" }), maxCount = 1, stage = "Alpha", order = 7 }),
	Treehouse = table.freeze({ accepts = table.freeze({ "Treehouse" }), maxCount = 1, stage = "Alpha", order = 8 }),
	Summit = table.freeze({
		accepts = table.freeze({ "SummitChalet" }),
		maxCount = 1,
		stage = "AfterAlpha",
		order = 9,
	}),
}) :: { [string]: Spots.FamilySpec }

-- Allées des skieurs (spec §3.1) : 6 m de large ; ni emplacement ni décor.
ValleyTemplate.AlleyHalfWidth = 3
ValleyTemplate.Alleys = table.freeze({
	table.freeze({ id = "A1", a = Vector2.new(-30, -112), b = Vector2.new(20, -78) }), -- entrée -> file du guichet
	table.freeze({ id = "A2", a = Vector2.new(30, -58), b = Vector2.new(42, -3) }), -- guichet -> téléski
	table.freeze({ id = "A3", a = Vector2.new(18, -3), b = Vector2.new(55, -64) }), -- arrivée des pistes -> buvette
	table.freeze({ id = "A4", a = Vector2.new(60, -78), b = Vector2.new(30, -112) }), -- buvette -> sortie
	table.freeze({ id = "A5", a = Vector2.new(0, -12), b = Vector2.new(-125, -12) }), -- pied des pistes -> télésiège
}) :: { Spots.Alley }

-- Lignes des remontées (spec §3.4, DEC-051 : une seule ligne chacune jusqu'à l'alpha). EmileTBar : téléski conseillé
-- calculé par LiftRules.Suggest (bouton OpenTBar) ; EmileChair : gares du vieux télésiège d'Émile (x ≈ -125,
-- Config/Heritage.OldChairlift), réparé sur sa ligne aux chapitres 2 et 3.
ValleyTemplate.Lines = table.freeze({
	EmileTBar = table.freeze({ id = "EmileTBar", kind = "TBar", fixed = true }),
	EmileChair = table.freeze({
		id = "EmileChair",
		kind = "Chair",
		bottom = Vector2.new(-125, 10),
		top = Vector2.new(-125, 330),
		fixed = true,
	}),
}) :: { [string]: Spots.LineSpec }

-- ===== Village de montagne (docs/design/VILLAGE.md v1.1 §2.3, DEC-062, DEC-063) =====
-- Hors bloc RELIEF (BuildMountain n'en a pas besoin ; les terrasses et la voie sont dans Sculpt). Gabarit COMMUN des 6
-- vallées (DEC-011). Positions en MÈTRES du repère local, tailles en STUDS (L le long de la façade × P), `rot` = cran
-- 0 / 6 / 12 / 18 (façade vers -Z, -X, +Z, +X ; crans 6 et 18 : largeur le long de Z). Positions PROVISOIRES (comme
-- l'altitude du B6 ; DEC-068 : tracé regroupé, façades à |x| = 9 m, coordonnées de docs/design/VILLAGE_V2_ETOILES.md §2.2,
-- maisons n° 9 et 10 à 76,1 m (sortie des avatars hors de la gare). Contrôle : py -I -X utf8 tools/studio/check_village_footprints.py (lit ces valeurs ; aucun
-- recouvrement, rien sur la Grand-Rue ni sur la place ronde hors décors prévus, tout dans la zone du village).
-- Plaque d'une étape : au pied de la façade, sur l'emplacement (2e test PS5) ; dalle 8 × 8 (bâtiments) ou 6 × 6
-- (fontaine, sapin, kiosque, lampadaires). Sortie d'un avatar : 3 m devant la façade.
export type VillageSite = {
	x: number,
	z: number,
	rot: number,
	size: Vector2, -- studs (L × P)
	plateSide: number, -- studs : côté de la dalle (8 ou 6)
	plaque: Vector2, -- m : centre de la plaque
	exit: Vector2, -- m : sortie des avatars présents dans l'emprise
}
export type VillageBuilding = { id: string, sites: { VillageSite } }
-- DEC-068 : un lotissement = 6 maisons (3 de chaque côté d'une ruelle de 4 m, façades face à face) et UNE plaque (place
-- fixe, sur la ruelle). `houses` : emprises 24 × 24 studs (rangée nord cran 0, rangée sud cran 12).
export type VillageLot = { id: string, plaque: Vector2, houses: { VillageSite } }

local function villageSite(x: number, z: number, rot: number, w: number, d: number, plateSide: number): VillageSite
	local facade = facadeOf(rot)
	local center = Vector2.new(x, z)
	local halfDepth = d / 2 / ValleyTemplate.SpotStudsPerMeter
	local inset = plateSide / 2 / ValleyTemplate.SpotStudsPerMeter
	return table.freeze({
		x = x,
		z = z,
		rot = rot,
		size = Vector2.new(w, d),
		plateSide = plateSide,
		plaque = center + facade * math.max(0, halfDepth - inset),
		exit = center + facade * (halfDepth + EXIT_METERS),
	})
end

local function villageBuilding(id: string, sites: { VillageSite }): VillageBuilding
	return table.freeze({ id = id, sites = table.freeze(sites) })
end

local VILLAGE_BUILDINGS: { [string]: VillageBuilding } = {
	Gate = villageBuilding("Gate", { villageSite(0, -130, 0, 36, 8, 8) }),
	Station = villageBuilding("Station", {
		villageSite(-55, -349.8, 12, 64, 28, 8),
		villageSite(55, -349.8, 12, 64, 28, 8),
	}),
	Shop1 = villageBuilding("Shop1", { villageSite(-13, -179.4, 18, 24, 20, 8) }),
	Shop2 = villageBuilding("Shop2", { villageSite(13, -193, 6, 24, 20, 8) }),
	Shop3 = villageBuilding("Shop3", { villageSite(-13, -191.4, 18, 24, 20, 8) }),
	Cafe = villageBuilding("Cafe", { villageSite(13.4, -180.2, 6, 28, 22, 8) }),
	Rescue = villageBuilding("Rescue", { villageSite(13, -275.2, 6, 24, 20, 8) }),
	Fountain = villageBuilding("Fountain", { villageSite(0, -218, 0, 16, 16, 6) }),
	Tree = villageBuilding("Tree", { villageSite(-12, -206, 0, 12, 12, 6) }),
	Bandstand = villageBuilding("Bandstand", { villageSite(12, -230, 0, 20, 20, 6) }),
	Resto = villageBuilding("Resto", {
		villageSite(-15.4, -248, 18, 40, 32, 8),
		villageSite(15.4, -248, 6, 40, 32, 8),
	}),
	Rink = villageBuilding("Rink", {
		villageSite(-29.1, -218, 18, 72, 48, 8),
		villageSite(29.1, -218, 6, 72, 48, 8),
	}),
	Lodge1 = villageBuilding("Lodge1", { villageSite(-13.8, -275.2, 18, 24, 24, 8) }),
	Lodge2 = villageBuilding("Lodge2", { villageSite(13.8, -288.8, 6, 24, 24, 8) }),
	Lodge3 = villageBuilding("Lodge3", { villageSite(-13.8, -288.8, 18, 24, 24, 8) }),
	Inn = villageBuilding("Inn", {
		villageSite(-17, -319.2, 18, 56, 40, 8),
		villageSite(17, -319.2, 6, 56, 40, 8),
	}),
	Igloo = villageBuilding("Igloo", {
		villageSite(-112, -282, 18, 48, 40, 8),
		villageSite(112, -282, 6, 48, 40, 8),
	}),
	-- Éclairage : 16 lampadaires (Lamps ci-dessous) ; « site » = plaque en haut de la Grand-Rue, sur la rue.
	Lights = villageBuilding("Lights", { villageSite(0, -145, 0, 6, 6, 6) }),
}

-- 12 maisons endormies (décor fixe, jamais achetées) : façade vers la rue.
local VILLAGE_HOUSES: { VillageSite } = {}
for _, p in
	{
		{ -13.8, -141.8 },
		{ 13.8, -141.8 },
		{ -13.8, -153.8 },
		{ 13.8, -153.8 },
		{ -13.8, -263.2 },
		{ 13.8, -263.2 },
		{ -13.8, -300.8 },
		{ 13.8, -300.8 },
		{ -76.1, -349.8 },
		{ 76.1, -349.8 },
		{ -13.8, -165.8 },
		{ 13.8, -165.8 },
	}
do
	table.insert(VILLAGE_HOUSES, villageSite(p[1], p[2], if p[1] < 0 then 18 else 6, 24, 24, 8))
end

-- Lotissements (DEC-068, docs/design/VILLAGE_V2_ETOILES.md §3.1 ; source : economy_village_v2_sim.py) : ruelles R1
-- (z = -172,6) et R2 (z = -282) perpendiculaires à la Grand-Rue, maisons au pas de 18 m (x en valeur absolue : 32, 50,
-- 68 puis 90, 108, 126), rangée nord à z = R + 6,8 (cran 0), rangée sud à z = R - 6,8 (cran 12). Tout reste sur les
-- terrasses modelées (|x| <= 150) : aucun relief à changer. Chaque ligne : { x, z, cran } en mètres.
local VILLAGE_LOT_DEFS: { { id: string, plaque: { number }, houses: { { number } } } } = {
	{
		id = "Lot1",
		plaque = { -24, -172.6 },
		houses = {
			{ -32, -165.8, 0 },
			{ -50, -165.8, 0 },
			{ -68, -165.8, 0 },
			{ -32, -179.4, 12 },
			{ -50, -179.4, 12 },
			{ -68, -179.4, 12 },
		},
	},
	{
		id = "Lot2",
		plaque = { 24, -172.6 },
		houses = {
			{ 32, -165.8, 0 },
			{ 50, -165.8, 0 },
			{ 68, -165.8, 0 },
			{ 32, -179.4, 12 },
			{ 50, -179.4, 12 },
			{ 68, -179.4, 12 },
		},
	},
	{
		id = "Lot3",
		plaque = { -24, -282 },
		houses = {
			{ -32, -275.2, 0 },
			{ -50, -275.2, 0 },
			{ -68, -275.2, 0 },
			{ -32, -288.8, 12 },
			{ -50, -288.8, 12 },
			{ -68, -288.8, 12 },
		},
	},
	{
		id = "Lot4",
		plaque = { 24, -282 },
		houses = {
			{ 32, -275.2, 0 },
			{ 50, -275.2, 0 },
			{ 68, -275.2, 0 },
			{ 32, -288.8, 12 },
			{ 50, -288.8, 12 },
			{ 68, -288.8, 12 },
		},
	},
	{
		id = "Lot5",
		plaque = { -82, -172.6 },
		houses = {
			{ -90, -165.8, 0 },
			{ -108, -165.8, 0 },
			{ -126, -165.8, 0 },
			{ -90, -179.4, 12 },
			{ -108, -179.4, 12 },
			{ -126, -179.4, 12 },
		},
	},
	{
		id = "Lot6",
		plaque = { 82, -172.6 },
		houses = {
			{ 90, -165.8, 0 },
			{ 108, -165.8, 0 },
			{ 126, -165.8, 0 },
			{ 90, -179.4, 12 },
			{ 108, -179.4, 12 },
			{ 126, -179.4, 12 },
		},
	},
}

local VILLAGE_LOTS: { VillageLot } = {}
for _, def in VILLAGE_LOT_DEFS do
	local houses: { VillageSite } = {}
	for _, h in def.houses do
		table.insert(houses, villageSite(h[1], h[2], h[3], 24, 24, 8))
	end
	table.insert(
		VILLAGE_LOTS,
		table.freeze({
			id = def.id,
			plaque = Vector2.new(def.plaque[1], def.plaque[2]),
			houses = table.freeze(houses),
		})
	)
end

-- 16 lampadaires (2 × 2 studs) en quinconce le long de la Grand-Rue, tous les 12,5 m (25 m de chaque côté), 0,8 m
-- hors du bord de la rue ; les 2 qui tomberaient sur la place ronde sont posés sur son pourtour.
local VILLAGE_LAMPS: { Vector2 } = {}
for k = 0, 15 do
	local side = if k % 2 == 0 then -1 else 1
	local z = -137.5 - 12.5 * k
	local p = Vector2.new(side * 6.8, z)
	if (p - Vector2.new(0, -218)).Magnitude < 18 then
		p = Vector2.new(side * 18.5, z)
	end
	table.insert(VILLAGE_LAMPS, p)
end

ValleyTemplate.Village = table.freeze({
	-- Rectangle du village (VILLAGE.md §2.1) : les 10 m de chaque côté restent aux crêtes entre vallées.
	AreaMin = Vector2.new(-190, -375),
	AreaMax = Vector2.new(190, -125),
	Buildings = table.freeze(VILLAGE_BUILDINGS),
	Houses = table.freeze(VILLAGE_HOUSES),
	Lots = table.freeze(VILLAGE_LOTS),
	Lamps = table.freeze(VILLAGE_LAMPS),
	-- Grand-Rue : 12 m de large sur x = 0, de la porte (z = -125) à la gare ; place ronde de rayon 18 m.
	StreetHalfWidth = 6,
	StreetTop = -125,
	StreetBottom = -375,
	PlazaCenter = Vector2.new(0, -218),
	PlazaRadius = 18,
	-- Décors permis sur la rue ou la place (la porte enjambe la rue ; fontaine, sapin, kiosque au centre de la place).
	OnStreetAllowed = table.freeze({ Gate = true, Lights = true, Fountain = true, Tree = true, Bandstand = true }),
	-- Portails du tunnel : plan de la façade à x = ±185 m (Sculpt.RailFrom / RailTo), sur l'axe du rail.
	PortalX = table.freeze({ -185, 185 }),
})

-- Hauteur locale en mètres (repère de la vallée, mètres).
ValleyTemplate.HeightMeters = reliefHeightMeters
-- Hauteur du fond seul (profil en long, sans crêtes ni bruit) : celle des couloirs et du front de neige.
ValleyTemplate.FloorMeters = reliefFloor
-- Distance (mètres) à la partie protégée (zones + FlatMargin) ; 0 dedans.
ValleyTemplate.ProtectedDistanceMeters = reliefProtectedDistance

-- ===== Relief modelé (relief-2 DEC-062, relief-3) : replat du grand chalet, rampe du sentier, village =====
-- Écrit dans la place par tools/studio/BuildMountain.luau (attribut MET_Map.ReliefVersion). Le jeu s'en sert pour :
-- SummitService (modelage provisoire seulement si la carte n'a aucun replat modelé), SilhouetteRules (zones et
-- planchers), Utilities/SummitGeometry (hauteur du sentier), tests (Relief.spec). Hors du gabarit, la vraie hauteur
-- dépend aussi du massif (BuildMountain) : ces fonctions prennent la hauteur naturelle en entrée.
-- relief-3 : la hauteur du replat (et donc de la rampe) dépend de la VALLÉE (index 1 à 6) ; tout le reste est commun.
local function deepFreeze(t: any)
	for _, value in t do
		if type(value) == "table" and not table.isfrozen(value) then
			deepFreeze(value)
		end
	end
	if not table.isfrozen(t) then
		table.freeze(t)
	end
end
local SCULPT_PUBLIC = table.clone(SCULPT)
deepFreeze(SCULPT_PUBLIC)
ValleyTemplate.ReliefVersion = TEMPLATE.ReliefVersion
-- Versions de carte dont le terrain contient déjà un replat modelé (BuildMountain) : aucun modelage provisoire au
-- démarrage, village creusé. Une carte relief-2 garde son replat à 96 m jusqu'à RELIEF_ONLY (écart <= 2 m : le jeu
-- pose tout par rayon sur le vrai terrain).
ValleyTemplate.SculptedReliefVersions = table.freeze({ "relief-2", "relief-3" })
assert(
	table.find(ValleyTemplate.SculptedReliefVersions, TEMPLATE.ReliefVersion),
	"[ValleyTemplate] ReliefVersion absente de SculptedReliefVersions"
)
-- Vrai si une carte de version `mapRelief` (attribut MET_Map.ReliefVersion, nil = relief-1) contient le relief modelé.
function ValleyTemplate.IsSculptedRelief(mapRelief: unknown): boolean
	return typeof(mapRelief) == "string" and table.find(ValleyTemplate.SculptedReliefVersions, mapRelief) ~= nil
end
-- Formes modelées (lecture seule) : voir TEMPLATE.Sculpt.
ValleyTemplate.Sculpt = SCULPT_PUBLIC
-- Nombre de vallées dont le replat est décrit (= World.ValleyCount, vérifié par World et par Relief.spec).
ValleyTemplate.SculptValleyCount = #SCULPT.PlateauHeights

local function checkValley(valley: number): number
	assert(
		typeof(valley) == "number" and SCULPT.PlateauHeights[valley] ~= nil,
		"[ValleyTemplate] vallée 1 à " .. #SCULPT.PlateauHeights .. " attendue"
	)
	return valley
end

-- Hauteur (m, au-dessus de l'Origin) du replat du grand chalet de la vallée `valley` (1 à 6).
function ValleyTemplate.PlateauHeightMeters(valley: number): number
	return SCULPT.PlateauHeights[checkValley(valley)]
end

local RAMPS = reliefRamps(SCULPT)
-- Axe de la rampe modelée (Sculpt.Ramp + entrée dans le replat), commun aux 6 vallées.
ValleyTemplate.RampPath = table.freeze(table.clone(RAMPS.path))
local RAMP_HEIGHTS: { { number } } = {}
for valley, heights in RAMPS.heights do
	RAMP_HEIGHTS[valley] = table.freeze(table.clone(heights))
end
table.freeze(RAMP_HEIGHTS)
-- Hauteurs (m) des points de RampPath dans la vallée `valley`.
function ValleyTemplate.RampHeightsMeters(valley: number): { number }
	return RAMP_HEIGHTS[checkValley(valley)]
end
-- Fond du village (m) à la cote z (terrasses et Grand-Rue).
function ValleyTemplate.VillageFloorMeters(z: number): number
	return reliefVillageFloor(z)
end

-- Hauteur (m) après modelage au point (x, z) du repère de la vallée `valley`, `h` = hauteur naturelle au même point.
-- Seules les formes de cette vallée comptent (BuildMountain ajoute celles des vallées voisines, sans effet à
-- l'intérieur).
function ValleyTemplate.SculptMeters(x: number, z: number, h: number, valley: number): number
	local env = reliefNewEnvelope()
	reliefSculptInto(SCULPT, env, x, z, checkValley(valley))
	return reliefSculptApply(SCULPT, h, env, reliefZoneDistance(x, z))
end

-- Distance (m, à plat) à la forme modelée la plus proche (replat, rampe, village, voie ferrée, crête des portails) ;
-- 0 dedans, math.huge hors de portée. Même géométrie dans les 6 vallées.
function ValleyTemplate.SculptDistanceMeters(x: number, z: number): number
	local env = reliefNewEnvelope()
	reliefSculptInto(SCULPT, env, x, z, 1)
	return env.near
end

-- Fonction de hauteur en STUDS (point local en studs -> hauteur en studs au-dessus de l'Origin) pour s studs par
-- mètre : forme attendue par SlopeRules / LiftRules (heightAt). Sert aux tests ; le jeu mesure le vrai terrain.
function ValleyTemplate.HeightFn(s: number): (Vector2) -> number?
	return function(p: Vector2): number?
		return reliefHeightMeters(p.X / s, p.Y / s) * s
	end
end

local function snap(p: Vector2): Vector2
	return Vector2.new(math.round(p.X * 2) / 2, math.round(p.Y * 2) / 2)
end

-- Gabarit converti en studs (s studs par mètre), points arrondis au demi-stud.
function ValleyTemplate.Scaled(s: number): Scaled
	assert(typeof(s) == "number" and s > 0, "[ValleyTemplate] studs par mètre > 0 attendu")
	local zones: { ScaledZone } = {}
	for _, zone in TEMPLATE.Zones do
		table.insert(zones, {
			kind = zone.kind,
			center = snap((zone.min + zone.max) / 2 * s),
			size = snap((zone.max - zone.min) * s),
		})
	end
	local guide: { Vector2 } = {}
	for _, point in TEMPLATE.GuideSlope do
		table.insert(guide, snap(point * s))
	end
	return {
		studsPerMeter = s,
		boundsMin = snap(TEMPLATE.BoundsMin * s),
		boundsMax = snap(TEMPLATE.BoundsMax * s),
		spawn = snap(TEMPLATE.Spawn * s),
		visitorEntrance = snap(TEMPLATE.VisitorEntrance * s),
		visitorExit = snap(TEMPLATE.VisitorExit * s),
		zones = zones,
		guideSlope = guide,
	}
end

return table.freeze(ValleyTemplate)
