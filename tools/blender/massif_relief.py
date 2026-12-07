# massif_relief.py : miroir Python du relief de la carte phase 3 (pour le maillage silhouette du massif).
# Proprietaire : art-blender-artist. Python pur (aucun import de Blender) : utilisable dans Blender et avec `py -I`.
#
# SOURCE (a garder alignee a la main, le Lead reste proprietaire du relief) :
#   - bloc RELIEF de src/shared/Config/ValleyTemplate.luau (recopie dans tools/studio/BuildMountain.luau) ;
#   - disposition du monde et massif de tools/studio/BuildMountain.luau (VALLEY_WIDTH ... worldHeight).
# Unites : comme dans le Luau, x et z en "metres de jeu" (studs = metres x SCALE, SCALE = 2,5) ; hauteurs en metres
# au-dessus des fronts de neige (y monde en studs = GROUND_Y + h x SCALE).
#
# math.noise de Luau : porte ici comme le bruit de Perlin "ameliore" de reference (K. Perlin, 2002, table de
# permutation d'origine). HYPOTHESE A VERIFIER dans Studio (voir NOISE_PROBES et
# tools/blender/probe_massif_relief_studio.luau) : si les valeurs different, le maillage n'est PAS garanti sous le
# terrain et ne doit pas etre importe.
import math

# ---------------------------------------------------------------------------------------------------------------
# Bruit de Perlin ameliore (reference)
_PERM = [151, 160, 137, 91, 90, 15, 131, 13, 201, 95, 96, 53, 194, 233, 7, 225, 140, 36, 103, 30, 69, 142, 8, 99, 37,
         240, 21, 10, 23, 190, 6, 148, 247, 120, 234, 75, 0, 26, 197, 62, 94, 252, 219, 203, 117, 35, 11, 32, 57, 177,
         33, 88, 237, 149, 56, 87, 174, 20, 125, 136, 171, 168, 68, 175, 74, 165, 71, 134, 139, 48, 27, 166, 77, 146,
         158, 231, 83, 111, 229, 122, 60, 211, 133, 230, 220, 105, 92, 41, 55, 46, 245, 40, 244, 102, 143, 54, 65, 25,
         63, 161, 1, 216, 80, 73, 209, 76, 132, 187, 208, 89, 18, 169, 200, 196, 135, 130, 116, 188, 159, 86, 164, 100,
         109, 198, 173, 186, 3, 64, 52, 217, 226, 250, 124, 123, 5, 202, 38, 147, 118, 126, 255, 82, 85, 212, 207, 206,
         59, 227, 47, 16, 58, 17, 182, 189, 28, 42, 223, 183, 170, 213, 119, 248, 152, 2, 44, 154, 163, 70, 221, 153,
         101, 155, 167, 43, 172, 9, 129, 22, 39, 253, 19, 98, 108, 110, 79, 113, 224, 232, 178, 185, 112, 104, 218, 246,
         97, 228, 251, 34, 242, 193, 238, 210, 144, 12, 191, 179, 162, 241, 81, 51, 145, 235, 249, 14, 239, 107, 49, 192,
         214, 31, 181, 199, 106, 157, 184, 84, 204, 176, 115, 121, 50, 45, 127, 4, 150, 254, 138, 236, 205, 93, 222, 114,
         67, 29, 24, 72, 243, 141, 128, 195, 78, 66, 215, 61, 156, 180]
assert len(_PERM) == 256 and sorted(_PERM) == list(range(256)), "table de permutation invalide"
_P = _PERM * 2


def _fade(t):
    return t * t * t * (t * (t * 6 - 15) + 10)


def _grad(h, x, y, z):
    h &= 15
    u = x if h < 8 else y
    v = y if h < 4 else (x if h in (12, 14) else z)
    return (u if h & 1 == 0 else -u) + (v if h & 2 == 0 else -v)


def noise(x, y=0.0, z=0.0):
    """math.noise(x, y, z) de Luau (hypothese : Perlin ameliore de reference)."""
    fx, fy, fz = math.floor(x), math.floor(y), math.floor(z)
    X, Y, Z = int(fx) & 255, int(fy) & 255, int(fz) & 255
    x -= fx
    y -= fy
    z -= fz
    u, v, w = _fade(x), _fade(y), _fade(z)
    P = _P
    A = P[X] + Y
    AA = P[A] + Z
    AB = P[A + 1] + Z
    B = P[X + 1] + Y
    BA = P[B] + Z
    BB = P[B + 1] + Z

    def lerp(t, a, b):
        return a + t * (b - a)

    return lerp(w,
                lerp(v, lerp(u, _grad(P[AA], x, y, z), _grad(P[BA], x - 1, y, z)),
                     lerp(u, _grad(P[AB], x, y - 1, z), _grad(P[BB], x - 1, y - 1, z))),
                lerp(v, lerp(u, _grad(P[AA + 1], x, y, z - 1), _grad(P[BA + 1], x - 1, y, z - 1)),
                     lerp(u, _grad(P[AB + 1], x, y - 1, z - 1), _grad(P[BB + 1], x - 1, y - 1, z - 1))))


# Points de controle : a comparer avec math.noise dans Studio (barre de commande, lecture seule).
NOISE_PROBES = [(0.37, -0.71, 17.31), (1.3, 2.7, 7.9), (-3.25, 0.5, 29.17), (10.1, -4.6, 41.7), (0.5, 0.5, 0.5)]


def clamp(v, a, b):
    return a if v < a else (b if v > b else v)


# ---------------------------------------------------------------------------------------------------------------
# >>> RELIEF (miroir de src/shared/Config/ValleyTemplate.luau ; relief-3)
TEMPLATE = dict(
    BoundsMin=(-200.0, -120.0), BoundsMax=(200.0, 440.0), Spawn=(8.0, -78.0),
    Zones=[((-150.0, -112.0), (150.0, -3.0)), ((-150.0, 0.0), (20.0, 432.0)), ((40.0, 0.0), (100.0, 432.0)),
           ((-150.0, 0.0), (-100.0, 432.0))],
    Profile=[(-120.0, 0.0), (40.0, 0.0), (160.0, 16.0), (300.0, 52.0), (400.0, 68.0), (440.0, 68.0)],
    ProfileFillet=20.0, FlatMargin=8.0, NoiseRamp=30.0, NoiseAmplitude=9.0,
    CrestLeftInner=-165.0, CrestRightInnerFront=160.0, CrestRightInnerSlope=120.0,
    CrestRightBlendFrom=0.0, CrestRightBlendTo=40.0, CrestHeightFront=30.0, CrestHeightTop=72.0,
    HeadwallHeight=55.0, HeadwallRun=130.0, SkirtDrop=25.0, SkirtRun=170.0, NoiseSeed=17.31,
    # Relief modele hors du gabarit (relief-2, DEC-062) : replat du grand chalet, rampe du sentier, village de montagne.
    # MEME ORDRE et MEMES VALEURS que TEMPLATE.Sculpt du Luau (controle : py -I tools/studio/check_relief_sync.py).
    ReliefVersion="relief-3",
    Sculpt=dict(
        PlateauMin=(-84.0, 498.0), PlateauMax=(84.0, 538.0),
        PlateauHeights=[97.6, 97.6, 97.6, 97.6, 97.6, 97.6],  # relief-3 : une hauteur par vallee (1 a 6)
        Ramp=[(-156.0, 442.0), (-30.0, 470.0), (-10.0, 500.0)],
        RampHalfWidth=3.0, BermWidth=3.0, BermHeight=0.8, BermFade=6.0,
        VillageMin=(-150.0, -375.0), VillageMax=(150.0, -120.0),
        VillageProfile=[(-375.0, -22.0), (-330.0, -22.0), (-236.0, -10.0), (-200.0, -10.0), (-122.0, 0.0)],
        VillageFillet=4.0,
        RailFrom=(-185.0, -358.0), RailTo=(185.0, -358.0), RailHalfWidth=4.0, RailHeight=-22.0,
        RailEnds="Portal",  # relief-3 : tranchee arretee aux facades des portails (relief-2 : "Round")
        PortalApronDepth=8.8, PortalApronHalf=8.4, PortalApronHalfFront=11.9,
        PortalBackDepth=10.0, PortalBackHalf=13.4, PortalBackLimit=15.0, PortalCover=15.0,
        Shoulder=8.0,
        SummitCut=[(0.0, 0.5), (15.0, 0.9), (30.0, 1.6), (45.0, 2.75)],
        SummitFill=[(0.0, 0.5), (20.0, 0.9)],
        VillageCut=[(0.0, 0.5), (40.0, 1.0)],
        VillageFill=[(0.0, 0.5), (20.0, 0.9)],
        RailCut=[(0.0, 1.0)],
        Roughness=0.1, RoughScale=35.0, RoughSeed=5.43, GuardStart=1.0, GuardRun=8.0,
        Reach=300.0, ReachRun=40.0, ReachRise=600.0,
    ),
)
T = TEMPLATE
SC = T["Sculpt"]


def relief_smooth(t):
    t = clamp(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def relief_primitive(profile, z):
    first, last = profile[0], profile[-1]
    if z <= first[0]:
        return first[1] * (z - first[0])
    total = 0.0
    for index in range(1, len(profile)):
        z0, h0 = profile[index - 1]
        z1, h1 = profile[index]
        if z <= z1:
            t = z - z0
            return total + h0 * t + (h1 - h0) * t * t / (2 * (z1 - z0))
        total += (h0 + h1) * (z1 - z0) / 2
    return total + last[1] * (z - last[0])


def relief_floor(z):
    r = T["ProfileFillet"]
    h = (relief_primitive(T["Profile"], z + r) - relief_primitive(T["Profile"], z - r)) / (2 * r)
    top, bottom = T["BoundsMax"][1], T["BoundsMin"][1]
    if z > top:
        h += T["HeadwallHeight"] * relief_smooth((z - top) / T["HeadwallRun"])
    elif z < bottom:
        h -= T["SkirtDrop"] * relief_smooth((bottom - z) / T["SkirtRun"])
    return h


def relief_crest(x, z):
    minX, maxX = T["BoundsMin"][0], T["BoundsMax"][0]
    bottom, top = T["BoundsMin"][1], T["BoundsMax"][1]
    height = T["CrestHeightFront"] + (T["CrestHeightTop"] - T["CrestHeightFront"]) * clamp((z - bottom) / (top - bottom), 0, 1)
    if z < bottom:
        height *= 1 - 0.5 * relief_smooth((bottom - z) / 200)
    left = T["CrestLeftInner"]
    blend = relief_smooth((z - T["CrestRightBlendFrom"]) / (T["CrestRightBlendTo"] - T["CrestRightBlendFrom"]))
    right = T["CrestRightInnerFront"] + (T["CrestRightInnerSlope"] - T["CrestRightInnerFront"]) * blend
    if x < left:
        return height * relief_smooth((left - x) / (left - minX))
    elif x > right:
        return height * relief_smooth((x - right) / (maxX - right))
    return 0.0


def rect_distance(x, z, mn, mx):
    dx = max(mn[0] - x, 0.0, x - mx[0])
    dz = max(mn[1] - z, 0.0, z - mx[1])
    return math.sqrt(dx * dx + dz * dz)


def protected_distance(x, z):
    best = math.inf
    margin = T["FlatMargin"]
    for mn, mx in T["Zones"]:
        d = rect_distance(x, z, mn, mx) - margin
        if d < best:
            best = d
    gap = rect_distance(x, z, (20.0, 0.0), (40.0, 432.0)) - margin
    return max(0.0, min(best, gap))


def relief_fbm(x, z):
    total, amplitude, frequency = 0.0, 1.0, 1 / 70
    for octave in (1, 2, 3):
        total += amplitude * noise(x * frequency + 0.37 * octave, z * frequency - 0.71 * octave, T["NoiseSeed"])
        amplitude *= 0.5
        frequency *= 2.1
    return total


def relief_tiled_noise(x, z):
    width = T["BoundsMax"][0] - T["BoundsMin"][0]
    u = clamp(x - T["BoundsMin"][0], 0, width)
    return ((width - u) * relief_fbm(u, z) + u * relief_fbm(u - width, z)) / width


def relief_height_meters(x, z):
    mask = relief_smooth(protected_distance(x, z) / T["NoiseRamp"])
    n = T["NoiseAmplitude"] * mask * relief_tiled_noise(x, z) if mask > 0 else 0.0
    return relief_floor(z) + relief_crest(x, z) + n


# --- Relief modele (relief-2) : replat, rampe du sentier, village (miroir de reliefSculpt* du Luau) ---
def relief_village_floor(z):
    r = SC["VillageFillet"]
    prof = SC["VillageProfile"]
    return (relief_primitive(prof, z + r) - relief_primitive(prof, z - r)) / (2 * r)


def relief_in_rect(p, mn, mx):
    e = 1e-9
    return mn[0] - e <= p[0] <= mx[0] + e and mn[1] - e <= p[1] <= mx[1] + e


def relief_rect_entry(a, b, mn, mx):
    if relief_in_rect(a, mn, mx) or not relief_in_rect(b, mn, mx):
        return None
    best = 1.0
    for a1, b1, bound in ((a[0], b[0], mn[0]), (a[0], b[0], mx[0]), (a[1], b[1], mn[1]), (a[1], b[1], mx[1])):
        if b1 != a1:
            t = (bound - a1) / (b1 - a1)
            if 0 <= t <= best and relief_in_rect((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), mn, mx):
                best = t
    return best


def relief_ramp_path(plateau_height):
    """Axe de la rampe (Ramp + entree dans le replat) et hauteurs : pente constante jusqu'au BORD du replat, a la
    hauteur du replat de la vallee (relief-3 : une hauteur par vallee, meme axe et meme longueur partout)."""
    pts = SC["Ramp"]
    path = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        entry = relief_rect_entry(a, b, SC["PlateauMin"], SC["PlateauMax"])
        if entry is not None and 0 < entry < 1:
            path.append((a[0] + (b[0] - a[0]) * entry, a[1] + (b[1] - a[1]) * entry))
        path.append(b)
    lengths, to_plateau = [0.0], None
    for i in range(1, len(path)):
        lengths.append(lengths[-1] + math.dist(path[i - 1], path[i]))
        if to_plateau is None and relief_in_rect(path[i], SC["PlateauMin"], SC["PlateauMax"]):
            to_plateau = lengths[i]
    run = to_plateau if to_plateau is not None else lengths[-1]
    h0 = relief_height_meters(*pts[0])
    return path, [h0 + (plateau_height - h0) * min(length / run, 1.0) for length in lengths]


# Hauteur du replat de la vallee k (1 a 6) et hauteurs de sa rampe (meme axe RAMP_PATH partout).
def plateau_height(valley):
    return SC["PlateauHeights"][valley - 1]


RAMP_PATH = relief_ramp_path(SC["PlateauHeights"][0])[0]
RAMP_HEIGHTS_BY_VALLEY = [relief_ramp_path(h)[1] for h in SC["PlateauHeights"]]
RAMP_HEIGHTS = RAMP_HEIGHTS_BY_VALLEY[0]  # vallee 1 (compatibilite)


def relief_shoulder(d, grade):
    a = SC["Shoulder"]
    if d <= 0:
        return 0.0
    if d < a:
        return grade * d * d / (2 * a)
    return grade * (d - a / 2)


def relief_talus(d, talus):
    rise, previous = 0.0, 0.0
    for start, grade in talus:
        rise += relief_shoulder(d - start, grade - previous)
        previous = grade
    if d > SC["Reach"]:
        rise += SC["ReachRise"] * relief_smooth((d - SC["Reach"]) / SC["ReachRun"])
    return rise


def relief_segment(x, z, a, b):
    abx, abz = b[0] - a[0], b[1] - a[1]
    len2 = abx * abx + abz * abz
    u = ((x - a[0]) * abx + (z - a[1]) * abz) / len2 if len2 > 0 else 0.0
    t = clamp(u, 0.0, 1.0)
    dx, dz = x - (a[0] + abx * t), z - (a[1] + abz * t)
    return math.sqrt(dx * dx + dz * dz), u


def relief_shape(env, d, target, cut, fill, bump_h, rough, rank):
    """env = [cut, fill, near, guard, pin, pin_rank] ; cut = None : remblai seul (jamais de deblai)."""
    if d > SC["Reach"] + SC["ReachRun"]:
        return
    if cut is not None:
        env[0] = min(env[0], target + bump_h + relief_talus(d, cut) * rough)
    env[1] = max(env[1], target + bump_h - relief_talus(d, fill) * rough)
    env[2] = min(env[2], d)
    if rank > 0 and d <= 0:
        if rank > env[5]:
            env[4], env[5] = target + bump_h, rank
        elif rank == env[5]:
            env[4] = max(env[4], target + bump_h)


def relief_sculpt_into(env, x, z, valley):
    """Ajoute a env = [cut, fill, near] les formes modelees de la vallee `valley` (1 a 6 ; x, z : metres, repere local)."""
    reach = SC["Reach"] + SC["ReachRun"]
    pmin, pmax, ramp = SC["PlateauMin"], SC["PlateauMax"], RAMP_PATH
    ramp_heights = RAMP_HEIGHTS_BY_VALLEY[valley - 1]
    sminx = min(pmin[0], min(p[0] for p in ramp))
    smaxx = max(pmax[0], max(p[0] for p in ramp))
    sminz = min(pmin[1], min(p[1] for p in ramp))
    rough = 1 + SC["Roughness"] * noise(x / SC["RoughScale"], z / SC["RoughScale"], SC["RoughSeed"])
    if sminx - reach <= x <= smaxx + reach and sminz - reach <= z <= pmax[1] + reach:
        env[3] = True
        relief_shape(env, rect_distance(x, z, pmin, pmax), plateau_height(valley), SC["SummitCut"], SC["SummitFill"],
                     0.0, rough, 2)
        for i in range(1, len(ramp)):
            a, b = ramp[i - 1], ramp[i]
            dist, u = relief_segment(x, z, a, b)
            t = clamp(u, 0.0, 1.0)
            target = ramp_heights[i - 1] + (ramp_heights[i] - ramp_heights[i - 1]) * t
            lateral = dist - SC["RampHalfWidth"]
            berm = 0.0
            if 0 < u < 1 and 0 < lateral < SC["BermWidth"]:
                length = math.dist(a, b)
                fade = relief_smooth(min(u, 1 - u) * length / SC["BermFade"])
                berm = SC["BermHeight"] * fade * math.sin(math.pi * lateral / SC["BermWidth"]) ** 2
            relief_shape(env, max(0.0, lateral), target, SC["SummitCut"], SC["SummitFill"], berm, rough,
                         1 if 0 <= u <= 1 else 0)
    vmin, vmax = SC["VillageMin"], SC["VillageMax"]
    rf, rt = SC["RailFrom"], SC["RailTo"]
    vminx, vmaxx = min(vmin[0], rf[0], rt[0]), max(vmax[0], rf[0], rt[0])
    vminz, vmaxz = min(vmin[1], rf[1], rt[1]), max(vmax[1], rf[1], rt[1])
    if vminx - reach <= x <= vmaxx + reach and vminz - reach <= z <= vmaxz + reach:
        target = relief_village_floor(clamp(z, vmin[1], vmax[1]))
        relief_shape(env, rect_distance(x, z, vmin, vmax), target, SC["VillageCut"], SC["VillageFill"], 0.0, rough, 0)
        relief_rail_into(env, x, z, rough)


def relief_apron_distance(t, lateral):
    """Distance (m) au parvis d'un portail : t = distance au plan de la facade vers l'interieur, lateral = a l'axe."""
    depth, near, far = SC["PortalApronDepth"], SC["PortalApronHalf"], SC["PortalApronHalfFront"]
    if t <= depth and lateral <= near + (far - near) * t / depth:
        return 0.0
    slanted, _ = relief_segment(t, lateral, (0.0, near), (depth, far))
    front, _ = relief_segment(t, lateral, (depth, 0.0), (depth, far))
    return min(slanted, front)


def relief_rail_into(env, x, z, rough):
    """Voie ferree : tranchee (bande + parvis) entre les plans des facades ; derriere, remblai seul (crete du tunnel)."""
    rf, rt = SC["RailFrom"], SC["RailTo"]
    dist, u = relief_segment(x, z, rf, rt)
    if SC["RailEnds"] != "Portal":
        relief_shape(env, max(0.0, dist - SC["RailHalfWidth"]), SC["RailHeight"], SC["RailCut"], SC["VillageFill"],
                     0.0, rough, 0)
        return
    length = math.dist(rf, rt)
    ax, az = (rt[0] - rf[0]) / length, (rt[1] - rf[1]) / length
    lateral = abs((x - rf[0]) * az - (z - rf[1]) * ax)
    if 0 <= u <= 1:
        d = max(0.0, lateral - SC["RailHalfWidth"])
        d = min(d, relief_apron_distance(u * length, lateral), relief_apron_distance((1 - u) * length, lateral))
        relief_shape(env, d, SC["RailHeight"], SC["RailCut"], SC["VillageFill"], 0.0, rough, 0)
    else:
        behind = -u * length if u < 0 else (u - 1) * length
        if behind > SC["PortalBackLimit"]:
            return
        dx = max(0.0, behind - SC["PortalBackDepth"])
        dz = max(0.0, lateral - SC["PortalBackHalf"])
        relief_shape(env, math.sqrt(dx * dx + dz * dz), SC["RailHeight"] + SC["PortalCover"], None, SC["VillageFill"],
                     0.0, rough, 0)


def relief_zone_distance(x, z):
    return min(rect_distance(x, z, mn, mx) for mn, mx in T["Zones"])


def relief_sculpt_apply(h, env, zone_distance):
    """env = [cut, fill, near, guard] ; le remblai l'emporte en cas de conflit ; garde des zones pour le sommet."""
    if env[2] == math.inf:
        return h
    sculpted = env[4] if env[5] > 0 else max(min(h, env[0]), env[1])
    if env[3]:
        sculpted = h + (sculpted - h) * relief_smooth((zone_distance - SC["GuardStart"]) / SC["GuardRun"])
    return sculpted


def relief_sculpt_meters(x, z, h, valley):
    env = [math.inf, -math.inf, math.inf, False, -math.inf, 0]
    relief_sculpt_into(env, x, z, valley)
    return relief_sculpt_apply(h, env, relief_zone_distance(x, z))
# <<< RELIEF

# ---------------------------------------------------------------------------------------------------------------
# Disposition du monde (miroir de tools/studio/BuildMountain.luau)
SCALE = 2.5
GROUND_Y = 4.0
RES = 4.0
VALLEY_WIDTH = T["BoundsMax"][0] - T["BoundsMin"][0]
MASSIF_HALF = 180.0
SIDE_MARGIN = 260.0
END_MARGIN = 400.0
BLEND = 60.0
SMAX_K = 25.0
WORLD_NOISE = 10.0
EDGE_BAND = 150.0
RIM_HEIGHT = 45.0


def to_grid(studs):
    return math.floor(studs / RES + 0.5) * RES


COLUMN_X = [to_grid(k * VALLEY_WIDTH * SCALE) for k in (-1, 0, 1)]
ROW_Z = to_grid((T["BoundsMax"][1] + MASSIF_HALF) * SCALE)
EXTENT_X = COLUMN_X[2] / SCALE + VALLEY_WIDTH / 2 + SIDE_MARGIN
EXTENT_Z = ROW_Z / SCALE - T["BoundsMin"][1] + END_MARGIN


def align_up(studs, step):
    return math.ceil(studs / step) * step


TERRAIN_HALF_X = align_up(EXTENT_X * SCALE, RES * 32)
TERRAIN_HALF_Z = align_up(EXTENT_Z * SCALE, RES * 32)
TERRAIN_MIN_Y = GROUND_Y - align_up(60 * SCALE, RES)


def bump(x, center, width):
    u = (x - center) / width
    return math.exp(-u * u)


def smooth_max(a, b, k):
    h = clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
    return a + (b - a) * h + k * h * (1 - h)


def world_fbm(x, z):
    total, amplitude, frequency = 0.0, 1.0, 1 / 120
    for octave in (1, 2, 3):
        total += amplitude * noise(x * frequency - 0.53 * octave, z * frequency + 0.29 * octave, 29.17)
        amplitude *= 0.5
        frequency *= 2.2
    return total


def massif_crest(x):
    west_side = 95 if x < -150 else 230
    crest = (190 + 140 * bump(x, -150, west_side) + 85 * bump(x, 260, 120) + 55 * bump(x, -520, 110)
             - 45 * bump(x, 70, 70) - 30 * bump(x, -360, 60))
    return crest * (1 - 0.5 * relief_smooth((abs(x) - 620) / 260))


def massif_height(x, z):
    ridge = 40 + 25 * math.sin(x / 170 + 0.6)
    crest = massif_crest(x)
    dz = z - ridge
    half = 260 if dz > 0 else 400
    u = abs(dz) / half
    if u >= 1:
        return 0.0
    base = crest * (1 - u) ** (1.15 if dz > 0 else 1.6)
    f = base / max(crest, 1)
    ribs = 1 - 2 * abs(noise(x / 14 + 3.1, z / 55 - 1.7, 7.9))
    bumps = noise(x / 90 + 0.4, z / 90 + 0.8, 11.3)
    spires = max(0.0, noise(x / 40 - 2.2, z / 40 + 5.1, 19.7))
    return base + f * (12 * ribs + 20 * bumps) + f ** 3 * 40 * spires


def nearest_valley_local(x, z):
    north = z >= 0
    best_x, best_gap = COLUMN_X[0], math.inf
    for column_x in COLUMN_X:
        gap = abs(x * SCALE - column_x)
        if gap < best_gap:
            best_x, best_gap = column_x, gap
    ox, oz = best_x / SCALE, (ROW_Z if north else -ROW_Z) / SCALE
    lx, lz = x - ox, z - oz
    if north:
        lx, lz = -lx, -lz
    return lx, lz


# Origines des 6 vallees (metres) : 1-3 au sud, 4-6 au nord tournees de 180 degres (comme VALLEYS du Luau).
VALLEY_ORIGINS = [(c / SCALE, -ROW_Z / SCALE, False) for c in COLUMN_X] + [(c / SCALE, ROW_Z / SCALE, True) for c in COLUMN_X]


def valley_local(origin, x, z):
    ox, oz, north = origin
    lx, lz = x - ox, z - oz
    return (-lx, -lz) if north else (lx, lz)


def world_sculpt_env(x, z):
    """Enveloppe [cut, fill, near] des formes modelees des 6 vallees au point monde (x, z) en metres."""
    env = [math.inf, -math.inf, math.inf, False, -math.inf, 0]
    for valley, origin in enumerate(VALLEY_ORIGINS, 1):
        relief_sculpt_into(env, *valley_local(origin, x, z), valley)
    return env


def world_height(x, z, natural=False):
    """Hauteur (metres au-dessus des fronts de neige) au point monde (x, z) en metres de jeu.
    natural=True : relief d'avant le modelage (relief-1, carte "mountain-1" d'origine)."""
    height = world_height_natural(x, z)
    if natural:
        return height
    return relief_sculpt_apply(height, world_sculpt_env(x, z), relief_zone_distance(*nearest_valley_local(x, z)))


def world_height_natural(x, z):
    lx, lz = nearest_valley_local(x, z)
    height = relief_height_meters(lx, lz)
    outside = rect_distance(lx, lz, T["BoundsMin"], T["BoundsMax"])
    if outside > 0:
        t = relief_smooth(outside / BLEND)
        target = smooth_max(height, massif_height(x, z), SMAX_K) + WORLD_NOISE * world_fbm(x, z)
        height += (target - height) * t
    edge = min(EXTENT_X - abs(x), EXTENT_Z - abs(z))
    if edge < EDGE_BAND:
        rise = RIM_HEIGHT * (0.7 + 0.6 * (0.5 + noise(x / 160 + 4.4, z / 160 - 2.6, 41.7)))
        w = relief_smooth(1 - edge / EDGE_BAND)
        height += max(0.0, rise - height) * w
    return height


def surface_studs(xs, zs, natural=False):
    """Y monde (studs) de la surface du terrain au point monde (xs, zs) en studs."""
    return GROUND_Y + world_height(xs / SCALE, zs / SCALE, natural) * SCALE


# Points de controle du relief (studs monde) : spawn de la vallee 1, sommet, cols, cretes, bords.
HEIGHT_PROBES = [(-1000, -1802), (-425, 75), (0, 0), (650, 100), (-1300, -400), (1000, -1000), (-250, 1200),
                 (1500, 300), (-2000, -2700), (300, -500), (-700, 450), (2100, 0)]

# ---------------------------------------------------------------------------------------------------------------
# Versions vectorisees (numpy) des memes fonctions, pour echantillonner des millions de points. Controle :
# check_numpy() compare a la version scalaire ci-dessus (ecart attendu < 1e-9 m).
try:
    import numpy as np
except ImportError:  # py -I sans numpy : seule la version scalaire est disponible
    np = None


def noise_np(x, y, z):
    x, y, z = np.broadcast_arrays(np.asarray(x, dtype=np.float64), np.asarray(y, dtype=np.float64),
                                  np.asarray(z, dtype=np.float64))
    P = np.array(_P, dtype=np.int64)
    fx, fy, fz = np.floor(x), np.floor(y), np.floor(z)
    X, Y, Z = fx.astype(np.int64) & 255, fy.astype(np.int64) & 255, fz.astype(np.int64) & 255
    x, y, z = x - fx, y - fy, z - fz
    u, v, w = _fade(x), _fade(y), _fade(z)
    A = P[X] + Y
    AA, AB = P[A] + Z, P[A + 1] + Z
    B = P[X + 1] + Y
    BA, BB = P[B] + Z, P[B + 1] + Z

    def g(h, gx, gy, gz):
        h = h & 15
        uu = np.where(h < 8, gx, gy)
        vv = np.where(h < 4, gy, np.where((h == 12) | (h == 14), gx, gz))
        return np.where((h & 1) == 0, uu, -uu) + np.where((h & 2) == 0, vv, -vv)

    def lerp(t, a, b):
        return a + t * (b - a)

    return lerp(w,
                lerp(v, lerp(u, g(P[AA], x, y, z), g(P[BA], x - 1, y, z)),
                     lerp(u, g(P[AB], x, y - 1, z), g(P[BB], x - 1, y - 1, z))),
                lerp(v, lerp(u, g(P[AA + 1], x, y, z - 1), g(P[BA + 1], x - 1, y, z - 1)),
                     lerp(u, g(P[AB + 1], x, y - 1, z - 1), g(P[BB + 1], x - 1, y - 1, z - 1))))


def _smooth_np(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _profile_primitive_np(z, profile=None):
    profile = T["Profile"] if profile is None else profile
    first, last = profile[0], profile[-1]
    out = np.where(z <= first[0], first[1] * (z - first[0]), np.nan)
    total = 0.0
    done = z <= first[0]
    for index in range(1, len(profile)):
        z0, h0 = profile[index - 1]
        z1, h1 = profile[index]
        sel = (~done) & (z <= z1)
        t = z - z0
        out = np.where(sel, total + h0 * t + (h1 - h0) * t * t / (2 * (z1 - z0)), out)
        done = done | sel
        total += (h0 + h1) * (z1 - z0) / 2
    return np.where(done, out, total + last[1] * (z - last[0]))


def _relief_floor_np(z):
    r = T["ProfileFillet"]
    h = (_profile_primitive_np(z + r) - _profile_primitive_np(z - r)) / (2 * r)
    top, bottom = T["BoundsMax"][1], T["BoundsMin"][1]
    h = h + np.where(z > top, T["HeadwallHeight"] * _smooth_np((z - top) / T["HeadwallRun"]), 0.0)
    h = h - np.where(z < bottom, T["SkirtDrop"] * _smooth_np((bottom - z) / T["SkirtRun"]), 0.0)
    return h


def _relief_crest_np(x, z):
    minX, maxX = T["BoundsMin"][0], T["BoundsMax"][0]
    bottom, top = T["BoundsMin"][1], T["BoundsMax"][1]
    height = T["CrestHeightFront"] + (T["CrestHeightTop"] - T["CrestHeightFront"]) * np.clip((z - bottom) / (top - bottom), 0, 1)
    height = np.where(z < bottom, height * (1 - 0.5 * _smooth_np((bottom - z) / 200)), height)
    left = T["CrestLeftInner"]
    blend = _smooth_np((z - T["CrestRightBlendFrom"]) / (T["CrestRightBlendTo"] - T["CrestRightBlendFrom"]))
    right = T["CrestRightInnerFront"] + (T["CrestRightInnerSlope"] - T["CrestRightInnerFront"]) * blend
    return np.where(x < left, height * _smooth_np((left - x) / (left - minX)),
                    np.where(x > right, height * _smooth_np((x - right) / (maxX - right)), 0.0))


def _rect_distance_np(x, z, mn, mx):
    dx = np.maximum(np.maximum(mn[0] - x, 0.0), x - mx[0])
    dz = np.maximum(np.maximum(mn[1] - z, 0.0), z - mx[1])
    return np.sqrt(dx * dx + dz * dz)


def _protected_distance_np(x, z):
    margin = T["FlatMargin"]
    best = np.full(np.shape(x), np.inf)
    for mn, mx in T["Zones"]:
        best = np.minimum(best, _rect_distance_np(x, z, mn, mx) - margin)
    gap = _rect_distance_np(x, z, (20.0, 0.0), (40.0, 432.0)) - margin
    return np.maximum(0.0, np.minimum(best, gap))


def _relief_fbm_np(x, z):
    total, amplitude, frequency = 0.0, 1.0, 1 / 70
    for octave in (1, 2, 3):
        total = total + amplitude * noise_np(x * frequency + 0.37 * octave, z * frequency - 0.71 * octave, T["NoiseSeed"])
        amplitude *= 0.5
        frequency *= 2.1
    return total


def _relief_height_np(x, z):
    width = T["BoundsMax"][0] - T["BoundsMin"][0]
    mask = _smooth_np(_protected_distance_np(x, z) / T["NoiseRamp"])
    u = np.clip(x - T["BoundsMin"][0], 0, width)
    tiled = ((width - u) * _relief_fbm_np(u, z) + u * _relief_fbm_np(u - width, z)) / width
    n = np.where(mask > 0, T["NoiseAmplitude"] * mask * tiled, 0.0)
    return _relief_floor_np(z) + _relief_crest_np(x, z) + n


def _massif_height_np(x, z):
    ridge = 40 + 25 * np.sin(x / 170 + 0.6)
    west = np.where(x < -150, 95.0, 230.0)
    crest = (190 + 140 * np.exp(-((x + 150) / west) ** 2) + 85 * np.exp(-((x - 260) / 120) ** 2)
             + 55 * np.exp(-((x + 520) / 110) ** 2) - 45 * np.exp(-((x - 70) / 70) ** 2) - 30 * np.exp(-((x + 360) / 60) ** 2))
    crest = crest * (1 - 0.5 * _smooth_np((np.abs(x) - 620) / 260))
    dz = z - ridge
    half = np.where(dz > 0, 260.0, 400.0)
    u = np.abs(dz) / half
    base = crest * np.clip(1 - u, 0, None) ** np.where(dz > 0, 1.15, 1.6)
    f = base / np.maximum(crest, 1)
    ribs = 1 - 2 * np.abs(noise_np(x / 14 + 3.1, z / 55 - 1.7, 7.9))
    bumps = noise_np(x / 90 + 0.4, z / 90 + 0.8, 11.3)
    spires = np.maximum(0.0, noise_np(x / 40 - 2.2, z / 40 + 5.1, 19.7))
    return np.where(u >= 1, 0.0, base + f * (12 * ribs + 20 * bumps) + f ** 3 * 40 * spires)


def _world_fbm_np(x, z):
    total, amplitude, frequency = 0.0, 1.0, 1 / 120
    for octave in (1, 2, 3):
        total = total + amplitude * noise_np(x * frequency - 0.53 * octave, z * frequency + 0.29 * octave, 29.17)
        amplitude *= 0.5
        frequency *= 2.2
    return total


def world_height_np(x, z):
    x = np.asarray(x, dtype=np.float64)
    z = np.asarray(z, dtype=np.float64)
    north = z >= 0
    cols = np.array(COLUMN_X, dtype=np.float64)
    best = np.argmin(np.abs(x[..., None] * SCALE - cols), axis=-1)
    ox = cols[best] / SCALE
    oz = np.where(north, ROW_Z, -ROW_Z) / SCALE
    lx, lz = x - ox, z - oz
    lx, lz = np.where(north, -lx, lx), np.where(north, -lz, lz)
    height = _relief_height_np(lx, lz)
    outside = _rect_distance_np(lx, lz, T["BoundsMin"], T["BoundsMax"])
    t = _smooth_np(outside / BLEND)
    a, b = height, _massif_height_np(x, z)
    hh = np.clip(0.5 + 0.5 * (b - a) / SMAX_K, 0, 1)
    target = a + (b - a) * hh + SMAX_K * hh * (1 - hh) + WORLD_NOISE * _world_fbm_np(x, z)
    height = np.where(outside > 0, height + (target - height) * t, height)
    edge = np.minimum(EXTENT_X - np.abs(x), EXTENT_Z - np.abs(z))
    rise = RIM_HEIGHT * (0.7 + 0.6 * (0.5 + noise_np(x / 160 + 4.4, z / 160 - 2.6, 41.7)))
    w = _smooth_np(1 - edge / EDGE_BAND)
    return np.where(edge < EDGE_BAND, height + np.maximum(0.0, rise - height) * w, height)


def _segment_np(x, z, a, b):
    abx, abz = b[0] - a[0], b[1] - a[1]
    len2 = abx * abx + abz * abz
    u = ((x - a[0]) * abx + (z - a[1]) * abz) / len2
    t = np.clip(u, 0.0, 1.0)
    dx, dz = x - (a[0] + abx * t), z - (a[1] + abz * t)
    return np.sqrt(dx * dx + dz * dz), u


def _shoulder_np(d, grade):
    a = SC["Shoulder"]
    return np.where(d <= 0, 0.0, np.where(d < a, grade * d * d / (2 * a), grade * (d - a / 2)))


def _talus_np(d, talus):
    rise, previous = 0.0, 0.0
    for start, grade in talus:
        rise = rise + _shoulder_np(d - start, grade - previous)
        previous = grade
    return rise + np.where(d > SC["Reach"], SC["ReachRise"] * _smooth_np((d - SC["Reach"]) / SC["ReachRun"]), 0.0)


def _shape_np(env, d, target, cut, fill, bump_h, rough, rank, pinnable=True):
    live = d <= SC["Reach"] + SC["ReachRun"]
    if cut is not None:
        env[0] = np.where(live, np.minimum(env[0], target + bump_h + _talus_np(d, cut) * rough), env[0])
    env[1] = np.where(live, np.maximum(env[1], target + bump_h - _talus_np(d, fill) * rough), env[1])
    env[2] = np.where(live, np.minimum(env[2], d), env[2])
    if rank > 0:
        value = target + bump_h
        inside = (d <= 0) & pinnable
        higher = inside & (rank > env[5])
        same = inside & (rank == env[5])
        env[4] = np.where(higher, value, np.where(same, np.maximum(env[4], value), env[4]))
        env[5] = np.where(higher, rank, env[5])


def _sculpt_into_np(env, x, z, valley):
    reach = SC["Reach"] + SC["ReachRun"]
    pmin, pmax, ramp = SC["PlateauMin"], SC["PlateauMax"], RAMP_PATH
    ramp_heights = RAMP_HEIGHTS_BY_VALLEY[valley - 1]
    sminx = min(pmin[0], min(p[0] for p in ramp))
    smaxx = max(pmax[0], max(p[0] for p in ramp))
    sminz = min(pmin[1], min(p[1] for p in ramp))
    env[3] = env[3] | ((x >= sminx - reach) & (x <= smaxx + reach) & (z >= sminz - reach) & (z <= pmax[1] + reach))
    rough = 1 + SC["Roughness"] * noise_np(x / SC["RoughScale"], z / SC["RoughScale"], SC["RoughSeed"])
    _shape_np(env, _rect_distance_np(x, z, SC["PlateauMin"], SC["PlateauMax"]), plateau_height(valley),
              SC["SummitCut"], SC["SummitFill"], 0.0, rough, 2)
    for i in range(1, len(ramp)):
        a, b = ramp[i - 1], ramp[i]
        dist, u = _segment_np(x, z, a, b)
        t = np.clip(u, 0.0, 1.0)
        target = ramp_heights[i - 1] + (ramp_heights[i] - ramp_heights[i - 1]) * t
        lateral = dist - SC["RampHalfWidth"]
        length = math.dist(a, b)
        fade = _smooth_np(np.minimum(u, 1 - u) * length / SC["BermFade"])
        on = (u > 0) & (u < 1) & (lateral > 0) & (lateral < SC["BermWidth"])
        berm = np.where(on, SC["BermHeight"] * fade * np.sin(math.pi * lateral / SC["BermWidth"]) ** 2, 0.0)
        _shape_np(env, np.maximum(0.0, lateral), target, SC["SummitCut"],
                  SC["SummitFill"], berm, rough, 1, (u >= 0) & (u <= 1))
    vmin, vmax = SC["VillageMin"], SC["VillageMax"]
    r = SC["VillageFillet"]
    zc = np.clip(z, vmin[1], vmax[1])
    prof = SC["VillageProfile"]
    floor = (_profile_primitive_np(zc + r, prof) - _profile_primitive_np(zc - r, prof)) / (2 * r)
    _shape_np(env, _rect_distance_np(x, z, vmin, vmax), floor, SC["VillageCut"], SC["VillageFill"], 0.0, rough, 0)
    _rail_into_np(env, x, z, rough)


def _apron_distance_np(t, lateral):
    depth, near, far = SC["PortalApronDepth"], SC["PortalApronHalf"], SC["PortalApronHalfFront"]
    inside = (t <= depth) & (lateral <= near + (far - near) * t / depth)
    slanted, _ = _segment_np(t, lateral, (0.0, near), (depth, far))
    front, _ = _segment_np(t, lateral, (depth, 0.0), (depth, far))
    return np.where(inside, 0.0, np.minimum(slanted, front))


def _rail_into_np(env, x, z, rough):
    rf, rt = SC["RailFrom"], SC["RailTo"]
    dist, u = _segment_np(x, z, rf, rt)
    if SC["RailEnds"] != "Portal":
        _shape_np(env, np.maximum(0.0, dist - SC["RailHalfWidth"]), SC["RailHeight"], SC["RailCut"], SC["VillageFill"],
                  0.0, rough, 0)
        return
    length = math.dist(rf, rt)
    ax, az = (rt[0] - rf[0]) / length, (rt[1] - rf[1]) / length
    lateral = np.abs((x - rf[0]) * az - (z - rf[1]) * ax)
    between = (u >= 0) & (u <= 1)
    d = np.maximum(0.0, lateral - SC["RailHalfWidth"])
    d = np.minimum(d, np.minimum(_apron_distance_np(u * length, lateral), _apron_distance_np((1 - u) * length, lateral)))
    _shape_np(env, np.where(between, d, 1e9), SC["RailHeight"], SC["RailCut"], SC["VillageFill"], 0.0, rough, 0)
    behind = np.where(u < 0, -u * length, (u - 1) * length)
    dx = np.maximum(0.0, behind - SC["PortalBackDepth"])
    dz = np.maximum(0.0, lateral - SC["PortalBackHalf"])
    back = np.where(between | (behind > SC["PortalBackLimit"]), 1e9, np.sqrt(dx * dx + dz * dz))
    _shape_np(env, back, SC["RailHeight"] + SC["PortalCover"], None, SC["VillageFill"], 0.0, rough, 0)


def world_sculpt_env_np(x, z):
    x = np.asarray(x, dtype=np.float64)
    z = np.asarray(z, dtype=np.float64)
    env = [np.full(x.shape, np.inf), np.full(x.shape, -np.inf), np.full(x.shape, np.inf), np.zeros(x.shape, dtype=bool),
           np.full(x.shape, -np.inf), np.zeros(x.shape)]
    for valley, origin in enumerate(VALLEY_ORIGINS, 1):
        lx, lz = valley_local(origin, x, z)
        _sculpt_into_np(env, lx, lz, valley)
    return env


def _nearest_local_np(x, z):
    north = z >= 0
    cols = np.array(COLUMN_X, dtype=np.float64)
    best = np.argmin(np.abs(x[..., None] * SCALE - cols), axis=-1)
    lx = x - cols[best] / SCALE
    lz = z - np.where(north, ROW_Z, -ROW_Z) / SCALE
    return np.where(north, -lx, lx), np.where(north, -lz, lz)


def world_height_sculpted_np(x, z):
    x = np.asarray(x, dtype=np.float64)
    z = np.asarray(z, dtype=np.float64)
    h = world_height_np(x, z)
    cut, fill, near, guard, pin, rank = world_sculpt_env_np(x, z)
    sculpted = np.where(rank > 0, pin, np.maximum(np.minimum(h, cut), fill))
    lx, lz = _nearest_local_np(x, z)
    zone = np.min([_rect_distance_np(lx, lz, mn, mx) for mn, mx in T["Zones"]], axis=0)
    w = np.where(guard, _smooth_np((zone - SC["GuardStart"]) / SC["GuardRun"]), 1.0)
    return np.where(np.isinf(near), h, h + (sculpted - h) * w)


def surface_studs_np(xs, zs, natural=False):
    fn = world_height_np if natural else world_height_sculpted_np
    return GROUND_Y + fn(np.asarray(xs) / SCALE, np.asarray(zs) / SCALE) * SCALE


def check_numpy(n=3000, seed=5):
    import random
    rnd = random.Random(seed)
    pts = [(rnd.uniform(-TERRAIN_HALF_X, TERRAIN_HALF_X), rnd.uniform(-TERRAIN_HALF_Z, TERRAIN_HALF_Z)) for _ in range(n)]
    ref = np.array([surface_studs(x, z) for x, z in pts])
    got = surface_studs_np(np.array([p[0] for p in pts]), np.array([p[1] for p in pts]))
    return float(np.max(np.abs(ref - got)))


if __name__ == "__main__":
    for p in NOISE_PROBES:
        print("noise", p, round(noise(*p), 6))
    for xs, zs in HEIGHT_PROBES:
        print("surface", (xs, zs), round(surface_studs(xs, zs), 2))
    if np is not None:
        print("ecart numpy / scalaire (studs) :", check_numpy())
