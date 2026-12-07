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
	Spawn = Vector2.new(0, -100),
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
-- panneau d'accueil) et PadService (plaques des deux voies ; objets posés par les boutons : `spot` des fiches
-- Config/EconomyProgression.Pads). Tous dans la zone Building, hors du disque du Spawn (12 m) et loin des vestiges
-- d'Émile (Config/Heritage). Le guichet et le panneau ne sont PAS des objets de station (aucun identifiant de
-- StationLedger) : une pose libre ultérieure ne les voit pas (DEC-048 : la construction par emplacements les
-- intégrera). "EmileSlope" = tracé conseillé (GuideSlope) ; "EmileTBar" = téléski conseillé (LiftRules.Suggest) ;
-- "Cafe" = réparation de la vieille buvette (Config/Heritage "Buvette").
export type Spot = { x: number, z: number, rot: number }
ValleyTemplate.Spots = table.freeze({
	Counter = table.freeze({ x = 20, z = -60, rot = 0 }),
	CounterMat = table.freeze({ x = 20, z = -56, rot = 0 }), -- tapis de service, derrière le comptoir
	PadWork = table.freeze({ x = 12, z = -66, rot = 0 }), -- plaque du chantier visible
	PadSmall = table.freeze({ x = 28, z = -66, rot = 0 }), -- plaque du petit plus visible
	WelcomeSign = table.freeze({ x = -20, z = -90, rot = 0 }),
	RentalCabin = table.freeze({ x = -5, z = -45, rot = 0 }),
	Garage = table.freeze({ x = -40, z = -40, rot = 0 }),
	Fir1 = table.freeze({ x = -15, z = -75, rot = 0 }),
	Bench1 = table.freeze({ x = 40, z = -50, rot = 0 }),
	Lantern1 = table.freeze({ x = 10, z = -40, rot = 0 }),
	Bunting1 = table.freeze({ x = 20, z = -48, rot = 0 }),
	Sled1 = table.freeze({ x = 35, z = -80, rot = 0 }),
	FlagPole1 = table.freeze({ x = 0, z = -60, rot = 0 }),
	Deckchair1 = table.freeze({ x = 45, z = -58, rot = 0 }),
}) :: { [string]: Spot }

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
