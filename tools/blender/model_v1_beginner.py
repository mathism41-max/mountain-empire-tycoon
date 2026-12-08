# model_v1_beginner.py : terrain des debutants et tapis roulant de l'ecole de ski (docs/design/CONTENU_V1.md §3.2, plaque 1
# « Terrain des debutants et tapis » : « le terrain se dame d'un coup, le tapis s'allume et se met a tourner, 2 debutants
# montent dessus » ; lot V1-0, DEC-066). Proprietaire : art-blender-artist. Meme pipeline que le village (village_kit).
#   MET_School_Ground_A : butte de neige damee de 100 x 150 studs (40 x 60 m de la carte a 2,5 studs/m) : replat d'arrivee,
#       pente reguliere de 8 % sur 108 studs, replat de depart a 8,64 studs, talus de neige ; stries de damage (groupe
#       `Groomed`), piquets et corde de balisage, slalom d'enfants, 2 arches legeres, panneau d'entree (enseigne vierge et
#       pastille verte = cercle des pistes vertes, Art Bible §24). Repere `Carpet_1` = pivot du tapis.
#   MET_School_Carpet_A : tapis roulant de 120 studs (≈ 48 m de la carte) qui suit la butte : bande `Belt`, bordures,
#       bandeaux lumineux `RailLight`, carters jaunes en bas et en haut, pupitre, barre d'arret, galerie de 7 arceaux.
# Le relief du jeu n'est PAS modifie (D2) : la butte est un modele pose sur le sol plat de la zone Building (proposition de
# zone dans le rapport et la fiche). Aucun texte modelise.
# Usage : blender --background --factory-startup --python tools/blender/model_v1_beginner.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre de la zone, au sol ; bas de la pente (entree) vers +Y Blender = -Z Roblox ;
#   on monte vers -Y Blender (+Z Roblox, vers la montagne si le modele est pose au cran 0).
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

HX, HY = 50.0, 75.0                   # demi-emprise (100 x 150 studs)
Y_FOOT, Y_TOP, Y_BANK = 58.0, -50.0, -63.0
SLOPE = 0.08
HTOP = SLOPE * (Y_FOOT - Y_TOP)       # 8,64 studs
LIFT = 0.25                           # surface damee au-dessus du sol (evite le z-fighting avec le terrain)
BANK = 1.2                            # talus lateral : 1,2 stud horizontal pour 1 stud de haut (≈ 40°)
CARPET_X = 33.0
BELT_Y0, BELT_Y1 = 66.0, -54.0        # bas (entree) et haut (sortie) de la bande
CARPET_C = (CARPET_X, (BELT_Y0 + 8.0 + (BELT_Y1 - 6.0)) / 2)   # centre de la boite du tapis (y de -60 a 74)
ROWS = [75, 70, 64, 62, 60, 58, 56, 54, 52, 30, 10, -10, -30, -44, -46, -48, -50, -52, -54, -58, -61, -63, -65, -68,
        -72, -75]


def h_raw(y):
    if y >= Y_FOOT:
        return 0.0
    if y >= Y_TOP:
        return SLOPE * (Y_FOOT - y)
    if y >= Y_BANK:
        return HTOP
    if y >= -HY:
        return HTOP * (y + HY) / (Y_BANK + HY)
    return 0.0


def h(y, r=4.0, n=32):
    """Profil adouci (moyenne glissante de +-r studs) ; talus arriere exact sous y = -66."""
    if y <= -66.0:
        return h_raw(y)
    return sum(h_raw(y - r + 2 * r * (i + 0.5) / n) for i in range(n)) / n


def bank_w(hh):
    return max(2.0, BANK * hh)


def top_half(y):
    """Demi-largeur du dessus plat (hors talus) a la cote y."""
    return HX - bank_w(h(y)) - 1.5


# ------------------------------------------------------------------------------------------------ outils
def sweep(a, key, x0, x1, pts):
    """Boite balayee le long d'une polyligne (y, z_bas, z_haut), section rectangulaire de x0 a x1 : rubans, bordures."""
    b = a.bm(key)
    ring = []
    for y, zb, zt in pts:
        ring.append([b.verts.new(Vector(v)) for v in ((x0, y, zb), (x1, y, zb), (x1, y, zt), (x0, y, zt))])
    for i in range(len(ring) - 1):
        r0, r1 = ring[i], ring[i + 1]
        for k in range(4):
            j = (k + 1) % 4
            b.faces.new((r0[k], r0[j], r1[j], r1[k]))
    b.faces.new(ring[0])
    b.faces.new(list(reversed(ring[-1])))
    return [v for r in ring for v in r]


def arch(a, cx, cy, half, height, zb, seg=10, tube="White", band="FabricGreen"):
    """Arche legere : tube cintre (demi-ellipse), lests de fer aux pieds, bandeau de toile sous le sommet."""
    pts = [Vector((cx - half * math.cos(math.pi * i / seg), cy, zb + height * math.sin(math.pi * i / seg))) for i in range(seg + 1)]
    for i in range(seg):
        a.beam(tube, tuple(pts[i]), tuple(pts[i + 1]), 0.28, 0.28)
    for sx in (-1, 1):
        a.bx("Iron", (cx + sx * half - 0.5, cy - 0.5, zb), (cx + sx * half + 0.5, cy + 0.5, zb + 0.45), bevel=0.04)
    # bandeau suspendu sous le tube (bords a 0,6 x la demi-largeur, ou le tube est a 0,8 x la hauteur)
    ex, ztube = 0.6 * half, zb + 0.8 * height
    top = ztube - 0.35
    a.bx(band, (cx - ex, cy - 0.06, top - 1.1), (cx + ex, cy + 0.06, top))
    for sx in (-1, 1):
        a.beam("Iron", (cx + sx * ex, cy, top), (cx + sx * ex, cy, ztube + 0.05), 0.07, 0.07)


# ------------------------------------------------------------------------------------------------ terrain
def build_ground(a):
    cols, markers = V.Cols(), {}
    a.keep_normals.update({"SnowPack", "Groomed_SnowShade"})
    # surface damee : rangees (y) x colonnes (bord au sol, epaulement arrondi, bord du dessus, dessus plat)
    b = a.bm("SnowPack")
    grid = []
    for y in ROWS:
        hh = h(y)
        bw = bank_w(hh)
        z = hh + LIFT
        edge = abs(y) >= HY - 1e-6
        prof = [(HX, 0.0), (HX - 0.5 * bw, 0.0 if edge else 0.45 * z), (HX - bw, 0.0 if edge else 0.9 * z),
                (HX - bw - 1.5, 0.0 if edge else z)]
        row = [(-px, y, pz) for px, pz in prof] + [(px, y, pz) for px, pz in reversed(prof)]
        grid.append([b.verts.new(Vector(v)) for v in row])
    for i in range(len(grid) - 1):
        r0, r1 = grid[i], grid[i + 1]
        for k in range(len(r0) - 1):
            b.faces.new((r0[k], r1[k], r1[k + 1], r0[k + 1]))          # normale vers le haut (y decroissant)
    # stries de damage dans le sens de la pente (groupe Groomed : le code peut les cacher puis les reveler)
    a.group = "Groomed"
    g = a.bm("SnowShade")
    xs = [-34.0 + 2.4 * i for i in range(29)]
    for x in xs:
        if abs(x - CARPET_X) < 4.2 or abs(x + CARPET_X) < 0.1:
            continue
        line = []
        for y in ROWS[1:-1]:
            if abs(x) + 0.3 > top_half(y) - 0.5:
                line = None
                break
            z = h(y) + LIFT + 0.05
            line.append((g.verts.new(Vector((x - 0.25, y, z))), g.verts.new(Vector((x + 0.25, y, z)))))
        if not line:
            continue
        for i in range(len(line) - 1):
            (l0, r0), (l1, r1) = line[i], line[i + 1]
            g.faces.new((l0, l1, r1, r0))
    a.group = None
    # piquets et corde de balisage le long des deux bords (tete verte = piste verte)
    for sx in (-1, 1):
        x = sx * 37.0
        prev = None
        for y in [70.0 - 13.0 * k for k in range(11)]:
            z = h(y) + LIFT
            a.cyl("WoodLight", 0.13, 3.6, (x, y, z - 0.3), seg=5)
            a.bx("PisteGreen", (x - 0.17, y - 0.17, z + 2.7), (x + 0.17, y + 0.17, z + 3.3))
            top = (x, y, z + 2.9)
            if prev:
                a.beam("White", prev, top, 0.07, 0.07)
            prev = top
    # slalom d'enfants : 6 petits piquets a boule verte en zigzag sur la pente
    for i, y in enumerate((44.0, 30.0, 16.0, 2.0, -12.0, -26.0)):
        x = -12.0 if i % 2 == 0 else -2.0
        z = h(y) + LIFT
        a.cyl("White", 0.1, 2.3, (x, y, z - 0.2), seg=5)
        a.ico("PisteGreen", 0.34, (x, y, z + 2.25), sub=1)
    # arches legeres : entree (replat d'arrivee) et mi-pente (les enfants passent dessous)
    arch(a, 0.0, 69.0, 7.0, 9.0, LIFT)
    arch(a, -7.0, 14.0, 5.5, 7.0, h(14.0) + LIFT - 0.1)
    # panneau d'entree : deux poteaux, enseigne vierge, pastille verte (cercle des pistes vertes)
    px, py = -22.0, 71.0
    for sx in (-1, 1):
        a.bx("Timber", (px + sx * 3.4 - 0.22, py - 0.22, 0), (px + sx * 3.4 + 0.22, py + 0.22, 6.4), grain=(0, 0, 1))
    sc = V.sign_board(a, (px, py + 0.1, 4.6), 6.2, 2.2, t=0.22, snow=True)
    markers["Sign"] = (sc, (0, 1, 0))
    a.bx("Timber", (px - 3.9, py - 0.35, 6.4), (px + 3.9, py + 0.35, 6.75), grain=(1, 0, 0))
    a.bx("Snow", (px - 3.85, py - 0.4, 6.75), (px + 3.85, py + 0.4, 7.05), bevel=0.08, smooth=True)
    a.cyl("White", 1.05, 0.14, (px, py + 0.26, 2.2), rot=(R(-90), 0, 0), seg=14)
    a.cyl("PisteGreen", 0.8, 0.1, (px, py + 0.4, 2.2), rot=(R(-90), 0, 0), seg=14)
    for c, s in (((-HX + 4.0, -HY + 3.0, 0), (3.0, 2.0, 1.0)), ((HX - 3.5, HY - 3.0, 0), (2.5, 1.6, 0.8)),
                 ((-HX + 2.5, 40.0, 0), (1.5, 4.0, 0.7))):
        V.drift(a, c, s, sub=1)
    # trois petits sapins a l'entree (masse sombre lisible de loin, Art Bible §24)
    for fx, fy, fs in ((-44.0, 68.0, 1.0), (-40.5, 63.0, 0.8), (-45.5, 60.0, 0.7)):
        a.cyl("Bark", 0.35 * fs, 1.2 * fs, (fx, fy, 0.0), seg=6)
        for k, (r, hh, zz) in enumerate(((2.4, 3.6, 1.0), (1.8, 3.0, 2.9), (1.2, 2.6, 4.6))):
            a.cone("Fir", r * fs, hh * fs, (fx, fy, zz * fs), seg=10, star=0.22, twist=k * 0.3)
        a.cone("Snow", 0.6 * fs, 0.8 * fs, (fx, fy, 6.6 * fs), seg=6)
    # reperes
    markers["Carpet_1"] = ((CARPET_C[0], CARPET_C[1], 0.0), (0, 1, 0))
    markers["Carpet_2"] = ((-CARPET_C[0], CARPET_C[1], 0.0), (0, 1, 0))
    markers["Entrance"] = ((0.0, HY - 1.0, LIFT), (0, 1, 0))
    markers["Start"] = ((-10.0, -56.0, HTOP + LIFT), (0, 1, 0))
    markers["Finish"] = ((-6.0, 64.0, LIFT), (0, 1, 0))
    for i, (x, y) in enumerate(((-14.0, 36.0), (0.0, 22.0), (-10.0, -4.0), (4.0, -20.0)), start=1):
        markers[f"Beginner_{i}"] = ((x, y, h(y) + LIFT), (0, 1, 0))
    markers["Instructor"] = ((-4.0, 50.0, h(50.0) + LIFT), (0, -1, 0))
    markers["GroomFrom"] = ((0.0, HY - 2.0, LIFT), (0, -1, 0))
    markers["GroomTo"] = ((0.0, Y_BANK, HTOP + LIFT), (0, -1, 0))
    markers["Lights_1"] = ((px, py + 1.5, 6.0), None)
    V.anchor(a, (-HX, -HY, 0.0), (HX, HY, 14.0))
    # collisions : pente en 6 plaques, replat du haut, talus arriere et lateraux (aucune MeshPart ne collisionne)
    th = 1.0
    ang = math.atan(SLOPE)
    ys = [Y_FOOT - k * (Y_FOOT - Y_TOP) / 6 for k in range(7)]
    for k in range(6):
        y0, y1 = ys[k], ys[k + 1]                        # y0 en bas (plus grand), y1 en haut
        h0, h1 = h_raw(y0), h_raw(y1)
        ln = math.hypot(y0 - y1, h1 - h0)
        mid = Vector((0.0, (y0 + y1) / 2, (h0 + h1) / 2 + LIFT))
        n = Vector((0.0, math.sin(ang), math.cos(ang)))
        width = 2 * (HX - BANK * h0 - 0.5)
        cols.add_c(f"Slope_{k + 1}", tuple(mid - n * th / 2), (width, ln, th), rotx=-ang)
        if h0 > 0.6:
            for sx in (-1, 1):
                wb = BANK * h0
                p_in, p_out = Vector((sx * (HX - wb), 0, h0)), Vector((sx * HX, 0, 0))
                sl = (p_out - p_in).length
                bang = math.atan2(h0, wb)
                nb = Vector((sx * math.sin(bang), 0, math.cos(bang)))
                c = (p_in + p_out) / 2 - nb * th / 2
                cols.add_c(f"Bank{'R' if sx > 0 else 'L'}_{k + 1}", (c.x, (y0 + y1) / 2, c.z + LIFT * 0.5),
                           (sl, y0 - y1, th), roty=sx * bang)
    wtop = 2 * (HX - BANK * HTOP - 0.5)
    cols.add("Top", (-wtop / 2, Y_BANK, HTOP + LIFT - th), (wtop / 2, Y_TOP, HTOP + LIFT))
    for sx in (-1, 1):
        wb = BANK * HTOP
        p_in, p_out = Vector((sx * (HX - wb), 0, HTOP)), Vector((sx * HX, 0, 0))
        bang = math.atan2(HTOP, wb)
        nb = Vector((sx * math.sin(bang), 0, math.cos(bang)))
        c = (p_in + p_out) / 2 - nb * th / 2
        cols.add_c(f"BankR_Top" if sx > 0 else "BankL_Top", (c.x, (Y_BANK + Y_TOP) / 2, c.z + LIFT * 0.5),
                   ((p_out - p_in).length, Y_TOP - Y_BANK, th), roty=sx * bang)
    bang = math.atan2(HTOP, Y_BANK + HY)
    nb = Vector((0, -math.sin(bang), math.cos(bang)))
    c = Vector((0, (Y_BANK - HY) / 2, HTOP / 2 + LIFT * 0.5)) - nb * th / 2
    cols.add_c("BankBack", tuple(c), (wtop, math.hypot(HTOP, Y_BANK + HY), th), rotx=bang)
    for i, (cx, cy, half) in enumerate(((0.0, 69.0, 7.0), (-7.0, 14.0, 5.5)), start=1):
        for sx in (-1, 1):
            z0 = h(cy) + LIFT - 0.1 if i == 2 else LIFT
            cols.add(f"Arch_{i}{'R' if sx > 0 else 'L'}", (cx + sx * half - 0.5, cy - 0.5, 0), (cx + sx * half + 0.5, cy + 0.5, z0 + 0.45))
    cols.add("SignPosts", (px - 3.7, py - 0.3, 0), (px + 3.7, py + 0.3, 6.4))
    return dict(cols=cols, markers=markers, expect=(100.0, 14.0, 150.0), attrs={"Stage": 1},
                groups_doc=["Butte de neige damée `MET_School_Ground_A_SnowPack` (100 × 150 studs, 40 × 60 m de la carte) : "
                            "replat d'arrivée de 17 studs (entrée, côté −Z Roblox), **pente régulière de 8 %** sur 108 "
                            "studs, replat de départ de 13 studs à 8,64 studs de haut, talus de neige à ≈ 40° sur les côtés "
                            "et à l'arrière. Surface à 0,25 stud au-dessus du sol (bord à 0) pour ne pas scintiller avec le "
                            "terrain.",
                            "Stries de damage `MET_School_Ground_A_Groomed_SnowShade` (une pièce) : « le terrain se dame "
                            "d'un coup » = le code cache la pièce à la pose, puis la révèle (fondu ou balayage de `GroomFrom` "
                            "à `GroomTo`).",
                            "Balisage : 22 piquets à tête verte et corde blanche (x = ±37 studs) ; slalom d'enfants (6 "
                            "piquets à boule verte) ; 2 arches légères (tube blanc, lests de fer, bandeau de toile verte) ; "
                            "3 petits sapins à l'entrée ; panneau d'entrée avec enseigne vierge `MET_School_Ground_A_Sign_WoodLight` (6,2 × 2,2 studs, "
                            "repère `Sign`, SurfaceGui « Débutants » ou « Jardin des neiges ») et pastille verte (cercle des "
                            "pistes vertes).",
                            "`Carpet_1` : pivot de `MET_School_Carpet_A` (x = +33 studs) ; `Carpet_2` : place symétrique "
                            "réservée au 2e tapis de l'école niv. 2 (CONTENU_V1 §3.6). `Start` (replat du haut), `Finish` "
                            "(replat du bas), `Beginner_1` à `_4` (élèves sur la pente), `Instructor`, `Entrance`.",
                            "Collisions : la pente est faite de 6 plaques inclinées à 8 % (`Slope_1..6`), plus le replat "
                            "`Top`, le talus `BankBack` et les talus latéraux `BankL_*`/`BankR_*` (Parts inclinées) ; écart "
                            "avec la surface visible ≤ 0,3 stud sur le dessus."])


# ------------------------------------------------------------------------------------------------ tapis
def carpet_rows():
    ys = [y for y in ROWS if BELT_Y1 <= y <= BELT_Y0]
    ys = sorted(set(ys + [BELT_Y0, BELT_Y1]), reverse=True)
    return ys


def build_carpet(a):
    cols, markers = V.Cols(), {}
    ox, oy = CARPET_C

    def P(x, y, z):
        return (x - ox, y - oy, z)

    ys = carpet_rows()
    hw = 1.6                                       # demi-largeur de la bande
    # bande (piece Belt : le code y pose un Beam ou une Texture qui defile)
    a.group = "Belt"
    sweep(a, "Rubber", -hw, hw, [(y - oy, h(y) + LIFT + 0.05, h(y) + LIFT + 0.6) for y in ys])
    a.group = None
    # bordures d'aluminium et bandeaux lumineux
    for sx in (-1, 1):
        x0, x1 = sorted((sx * hw, sx * (hw + 0.5)))
        sweep(a, "Steel", x0, x1, [(y - oy, h(y) + LIFT - 0.1, h(y) + LIFT + 1.0) for y in ys])
        a.group = "RailLight"
        lx0, lx1 = sorted((sx * (hw + 0.08), sx * (hw + 0.3)))
        sweep(a, "Light", lx0, lx1, [(y - oy, h(y) + LIFT + 1.0, h(y) + LIFT + 1.08) for y in ys])
        a.group = None
    # carter d'entrainement (bas) et de renvoi (haut), jaunes (equipement technique)
    zb = h(BELT_Y0) + LIFT
    a.bx("Yellow", (-hw - 0.7 - 0.0, BELT_Y0 - oy, zb - 0.1), (hw + 0.7, BELT_Y0 + 3.4 - oy, zb + 1.3), bevel=0.12)
    a.cyl("Yellow", 0.75, 2 * hw + 1.2, (-hw - 0.6, BELT_Y0 - oy, zb + 0.55), rot=(0, R(90), 0), seg=10)
    a.bx("Rubber", (-hw, BELT_Y0 + 3.4 - oy, zb), (hw, BELT_Y0 + 5.4 - oy, zb + 0.12))       # tapis d'embarquement
    zt = h(BELT_Y1) + LIFT
    a.bx("Yellow", (-hw - 0.7, BELT_Y1 - 3.0 - oy, zt - 0.1), (hw + 0.7, BELT_Y1 - oy, zt + 1.3), bevel=0.12)
    a.cyl("Yellow", 0.75, 2 * hw + 1.2, (-hw - 0.6, BELT_Y1 - oy, zt + 0.55), rot=(0, R(90), 0), seg=10)
    # pupitre de commande (bas) et barre d'arret de securite (haut)
    cx, cy = hw + 3.2, BELT_Y0 + 2.0 - oy
    a.bx("Iron", (cx - 0.45, cy - 0.35, zb - 0.25), (cx + 0.45, cy + 0.35, zb + 3.0), bevel=0.05)
    a.bx("Yellow", (cx - 0.55, cy - 0.45, zb + 3.0), (cx + 0.55, cy + 0.45, zb + 3.25))
    a.bx("Red", (cx - 0.18, cy + 0.35, zb + 2.3), (cx + 0.18, cy + 0.5, zb + 2.66))          # bouton d'arret
    a.bx("Snow", (cx - 0.5, cy - 0.4, zb + 3.25), (cx + 0.5, cy + 0.4, zb + 3.45), bevel=0.06, smooth=True)
    for sx in (-1, 1):
        a.cyl("Iron", 0.12, 3.4, (sx * (hw + 1.0), BELT_Y1 - 1.0 - oy, zt - 0.2), seg=6)
    a.beam("Yellow", (-hw - 1.0, BELT_Y1 - 1.0 - oy, zt + 2.9), (hw + 1.0, BELT_Y1 - 1.0 - oy, zt + 2.9), 0.22, 0.22)
    # galerie de 7 arceaux legers sur le bas du tapis
    hoops = [60.0, 50.0, 40.0, 30.0, 20.0, 10.0, 0.0]
    rr, seg = 3.0, 8
    apex = []
    for y in hoops:
        z0 = h(y) + LIFT + 0.6
        pts = [Vector((-rr * math.cos(math.pi * i / seg), y - oy, z0 + rr * math.sin(math.pi * i / seg))) for i in range(seg + 1)]
        for i in range(seg):
            a.beam("Steel", tuple(pts[i]), tuple(pts[i + 1]), 0.18, 0.18)
        for sx in (-1, 1):
            a.beam("Steel", (sx * rr, y - oy, z0), (sx * (hw + 0.25), y - oy, z0 + 0.35), 0.14, 0.14)
        apex.append(pts[seg // 2])
    for side in (0.0, 0.72):
        for i in range(len(apex) - 1):
            p0, p1 = apex[i], apex[i + 1]
            for sx in ((1,) if side == 0.0 else (-1, 1)):
                d0 = Vector((sx * rr * side, 0, -rr * (1 - math.sqrt(1 - side * side))))
                a.beam("Steel", tuple(p0 + d0), tuple(p1 + d0), 0.12, 0.12)
    # reperes (repere du tapis) : bande, montee des eleves, file d'attente, lumieres
    for i, y in enumerate((BELT_Y0, Y_FOOT - 2.0, Y_TOP + 4.0, BELT_Y1)):
        markers[f"Belt_{i}"] = (P(ox, y, h(y) + LIFT + 0.62), None)
    markers["RideStart"] = (P(ox, BELT_Y0 - 1.0, h(BELT_Y0 - 1.0) + LIFT + 0.6), (0, -1, 0))
    markers["RideEnd"] = (P(ox, BELT_Y1 + 0.5, h(BELT_Y1) + LIFT + 0.6), (0, -1, 0))
    markers["Exit"] = (P(ox - 5.0, BELT_Y1 - 2.0, HTOP + LIFT), (-1, 0, 0))
    for i, y in enumerate((BELT_Y0 + 4.4, BELT_Y0 + 6.2, BELT_Y0 + 7.8), start=1):
        markers[f"Queue_{i}"] = (P(ox, y, LIFT), (0, -1, 0))
    markers["Lights_1"] = (P(ox, BELT_Y0 + 1.6, zb + 2.6), None)
    markers["Lights_2"] = (P(ox, BELT_Y1 - 1.5, zt + 2.6), None)
    V.anchor(a, (-5.5, -67.0, 0.0), (5.5, 67.0, 14.0))
    # collisions : bande en 3 plaques (bas plat, pente, haut plat) ; le code peut y poser AssemblyLinearVelocity
    th = 0.6
    ang = math.atan(SLOPE)
    segs = [(BELT_Y0, Y_FOOT, 0.0), (Y_FOOT, Y_TOP, ang), (Y_TOP, BELT_Y1, 0.0)]
    for i, (y0, y1, an) in enumerate(segs, start=1):
        h0, h1 = h_raw(y0), h_raw(y1)
        ln = math.hypot(y0 - y1, h1 - h0)
        n = Vector((0.0, math.sin(an), math.cos(an)))
        mid = Vector((0.0, (y0 + y1) / 2 - oy, (h0 + h1) / 2 + LIFT + 0.6)) - n * th / 2
        cols.add_c(f"Belt_{i}", tuple(mid), (2 * hw, ln, th), rotx=-an)
        for sx in (-1, 1):
            cols.add_c(f"Kerb{'R' if sx > 0 else 'L'}_{i}", tuple(mid + Vector((sx * (hw + 0.25), 0, 0.2))),
                       (0.5, ln, th + 0.4), rotx=-an)
    cols.add("HousingBottom", (-hw - 0.7, BELT_Y0 - oy, 0), (hw + 0.7, BELT_Y0 + 3.4 - oy, zb + 1.3))
    cols.add("HousingTop", (-hw - 0.7, BELT_Y1 - 3.0 - oy, 0), (hw + 0.7, BELT_Y1 - oy, zt + 1.3))
    cols.add("Console", (cx - 0.55, cy - 0.45, 0), (cx + 0.55, cy + 0.45, zb + 3.25))
    return dict(cols=cols, markers=markers, expect=(11.0, 14.0, 134.0), attrs={"Stage": 1},
                groups_doc=["Bande `MET_School_Carpet_A_Belt_Rubber` (3,2 studs de large, 120 studs à plat, ≈ 48 m de la "
                            "carte) qui suit la butte : 8 studs à plat, la pente de 8 %, 4 studs sur le replat du haut. "
                            "« Le tapis se met à tourner » : le code pose un `Beam` à texture qui défile entre les repères "
                            "`Belt_0` → `Belt_1` → `Belt_2` → `Belt_3` (TextureSpeed), ou une vitesse sur les Parts de "
                            "collision `Belt_1..3` (AssemblyLinearVelocity le long de la plaque).",
                            "Bordures d'aluminium et bandeaux `MET_School_Carpet_A_RailLight_Light` (deux rubans, une "
                            "pièce) : « le tapis s'allume » (le code peut les laisser en SmoothPlastic sombre avant l'achat).",
                            "Carters jaunes d'entraînement (bas, avec tapis d'embarquement) et de renvoi (haut), pupitre de "
                            "commande à bouton d'arrêt rouge, barre d'arrêt de sécurité au sommet ; galerie de 7 arceaux "
                            "d'acier légers sur la moitié basse (pas de bâche).",
                            "`RideStart`, `RideEnd` (LookVector = sens de montée), `Exit` (sortie sur le replat), `Queue_1` "
                            "à `_3` (file d'attente), `Lights_1`, `Lights_2` (PointLight des carters)."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    ground, carpet = built[0]["objs"], built[1]["objs"]
    V.apply_preview_materials(root, ground + carpet)
    for o in carpet:
        o.matrix_world = K.mat4((CARPET_C[0] * V.U, CARPET_C[1] * V.U, 0.0)) @ o.matrix_world
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 33.0, 72.5)
    V.person(extra, -6.0, 60.0)
    V.person(extra, -10.0, -56.0)
    paths = V.render_views(root, sc, (-50, -75, 0), (50, 75, 12),
                           [("vue55", (0.55, 0.9, 1.25), 40), ("profil", (1.0, 0.25, 0.32), 40)],
                           os.path.join(mdir, "beginner_tmp"), res=(900, 640), samples=32, ground=400.0, zoom=1.25)
    paths += V.render_views(root, sc, (22, 40, 0), (44, 78, 8), [("tapis", (0.6, 1.0, 0.55), 40)],
                            os.path.join(mdir, "beginner_tmp"), res=(900, 640), zoom=1.1)
    V.composite_row(paths, os.path.join(mdir, "beginner_sheet.png"))
    return ["assets/models/v1/beginner_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.2 (« Le terrain des débutants et son tapis (≈ 40 × 60 m, tapis de "
           "50 m) sont une zone fixe à côté de chaque emplacement », plaque 1 à 1 500 € : « Le terrain se dame d'un coup, le "
           "tapis s'allume et se met à tourner, 2 débutants montent dessus ») et §7 n° 8 (emplacement `School_A/B` trop petit, "
           "zone absente du gabarit). Lot V1-0. Aucun texte, aucune marque.", "",
           "Deux modèles : la butte damée avec son balisage (`MET_School_Ground_A`) et le tapis (`MET_School_Carpet_A`), posé "
           "par le code au repère `Carpet_1` de la butte (le même tapis resservira pour le 2e tapis de l'école niv. 2, repère "
           "`Carpet_2`). **Le relief du jeu n'est pas modifié (D2)** : la butte est un modèle posé sur le sol plat de la zone "
           "Building, comme la butte de la piste de luge (`MET_Bld_SledRun_A`). La planche montre la vue de la caméra de "
           "construction, le profil (pente de 8 %) et le bas du tapis ; silhouettes rouges = avatars de 5 studs."],
    sections=[("Zone proposée pour le terrain des débutants (à reporter par le Lead dans `Config/ValleyTemplate`)", [
        "- **Rectangle** (repère local de la vallée, mètres, comme `ValleyTemplate`) : **x de −150 à −110, z de −86 à −26** "
        "(40 × 60 m = 100 × 150 studs), centre **(−130 ; −56)**, modèle au **cran 0** (entrée et replat d'arrivée côté −Z, "
        "vers le village ; on monte vers la montagne). Tapis le long du bord est (x ≈ −116,8 m), de z ≈ −82,4 à −34,4.",
        "- Pourquoi là : c'est le seul rectangle libre de 40 × 60 m du front de neige (zone `Building`, déjà plate, sans "
        "bruit) : aucun emplacement, aucune allée, aucun vestige dedans. Voisins : gare historique (−158 ; −60) à 3 m du bord "
        "ouest ; piste de luge `Sled_A` (x −109 à −101) à 1 m du bord est ; hôtel `Hotel_A` (z ≤ −91,2) à 5 m au sud ; "
        "allée A5 (z = −12, vers le télésiège) à 11 m au nord. Entre la gare d'Émile et son télésiège : l'école d'Émile "
        "renaît à côté de ses vestiges.",
        "- Emplacements de l'école conseillés autour de cette zone (choix A/B gardé, DEC-048) : `School_A` **(−75 ; −75) au "
        "cran 6** au lieu de 18 (même place, façade tournée vers le terrain ; sortie à 24 m du bord du terrain, sans croiser "
        "`Sled_A`) ; `School_B` **(−130 ; −101) au cran 12** au lieu de (100 ; −85) (au pied du terrain, façade vers lui ; à "
        "7,6 m de `Hotel_A`). Rien n'est sauvegardé pour l'école aujourd'hui (genre refusé par le serveur) : changer ces "
        "valeurs ne casse aucune sauvegarde. À vérifier par le Lead avec `economy_construction_spots_check.py`.",
        "- Si le créateur préfère garder `School_B` à droite (100 ; −85) : il n'y a pas de rectangle libre de 40 × 60 m de "
        "ce côté (luge `Sled_B`, hôtel `Hotel_B`, garage `Groomer_C`, crête droite dès x = 120 au-dessus de z = 40) ; il "
        "faudrait un terrain partagé (celui-ci) ou une forme `Sculpt` de plus (régénération de la carte, accord du créateur)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates (aucune texture PBR : neige, acier, caoutchouc) ; le défilement du tapis et le damage sont des "
            "effets du code (repères fournis), non vérifiés.",
            "Collisions approchées : 6 plaques pour la pente (la surface visible est adoucie aux deux coudes, écart ≤ 0,3 "
            "stud) ; les talus latéraux sont des plans, un avatar qui marche sur le bord peut s'enfoncer de quelques "
            "dixièmes de stud.",
            "La surface est à 0,25 stud au-dessus du sol plat : si le terrain du jeu n'est pas exactement à 0 sous la zone, "
            "la neige du terrain peut percer par endroits (à voir à l'import)."])


V.run_pipeline(root, "model_v1_beginner.py", "beginner", "Terrain des débutants et tapis (`MET_School_Ground_A`, `MET_School_Carpet_A`)",
               [dict(name="MET_School_Ground_A", builder=build_ground, folder="School", budget=4000, file="beginner_ground"),
                dict(name="MET_School_Carpet_A", builder=build_carpet, folder="School", budget=2500, file="beginner_carpet")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="terrain des débutants et tapis",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
