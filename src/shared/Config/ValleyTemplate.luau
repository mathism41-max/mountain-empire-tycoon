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
}

local function reliefSmooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Primitive du profil linéaire par morceaux (prolongé par des constantes), pour l'adoucir par moyenne glissante.
local function profilePrimitive(z: number): number
	local profile = TEMPLATE.Profile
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
	local h = (profilePrimitive(z + r) - profilePrimitive(z - r)) / (2 * r)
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
	Bench1 = table.freeze({ x = 40, z = -50, rot = 0 }),
	Lantern1 = table.freeze({ x = 10, z = -40, rot = 0 }),
	Bunting1 = table.freeze({ x = 20, z = -48, rot = 0 }),
	Sled1 = table.freeze({ x = 35, z = -80, rot = 0 }),
	FlagPole1 = table.freeze({ x = 0, z = -60, rot = 0 }),
	Deckchair1 = table.freeze({ x = 45, z = -58, rot = 0 }),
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
	spot("Sled_A", "Sled", -105, -50, 0, 20, 60, "Front"),
	spot("Sled_B", "Sled", 140, -60, 0, 20, 60, "Front"),
	spot("School_A", "School", -75, -75, 18, 48, 40, "Front"),
	spot("School_B", "School", 100, -85, 6, 48, 40, "Front"),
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

-- Hauteur locale en mètres (repère de la vallée, mètres).
ValleyTemplate.HeightMeters = reliefHeightMeters
-- Hauteur du fond seul (profil en long, sans crêtes ni bruit) : celle des couloirs et du front de neige.
ValleyTemplate.FloorMeters = reliefFloor
-- Distance (mètres) à la partie protégée (zones + FlatMargin) ; 0 dedans.
ValleyTemplate.ProtectedDistanceMeters = reliefProtectedDistance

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
