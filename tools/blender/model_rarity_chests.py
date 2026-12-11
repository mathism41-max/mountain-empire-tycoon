# model_rarity_chests.py : LES 7 COFFRES PAR RARETE (peau du coffre achete, DEC-160 point 6, 2026-12-11).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_rarity_chests.py -- <racine> [--no-render]
# Produit : assets/blender/rarity_chests/rarity_chests.blend, assets/models/rarity_chests/<coffre>.fbx (+ _parts.json,
#   rarity_chests_summary.json, lid_sweep.json), planche docs/reports/coffres-rarete-planche-2026-12-11.png (fermes et
#   ouverts, avatar de 5 studs), comparaison assets/models/rarity_chests/compare_ref.png,
#   tools/blender/finish_rarity_chests_studio.luau, docs/reports/import-coffres-rarete-2026-12-11.md
#
# Reference de STYLE : les 3 vues generees par le createur (assets/references/coffres-rarete-2026-12-11/vue1..3.png) :
# silhouettes de plus en plus chargees, ferrures epaisses, couvercle bombe, serrure en facade, socle debordant sur les
# plus rares. Modelise de zero (aucun maillage repris), aucun texte, logo ni marque (DEC-050).
#   Commun    : planches vertes, cadre de bois, fer          Rare      : bois, ferrures bleues rivetees, moraillon en 8
#   Epique    : bois, ferrures violettes, piliers en Y, gemme Legendaire : or, panneaux d'or fonce, piliers en Y, fleurons
#   Mythique  : rubis, nervures en ogive, pointes, gemme      Divin     : nacre et or, ailes de plumes, cornes, gemme prisme
#   Limited   : obsidienne, fer noirci, liseres violets, cristal et cimier de cristaux
#
# Contrat (identique aux coffres de tools/blender/model_chests.py, lu par ArenaScene.rig) : PrimaryPart `Base`, Model
# `Lid` (pivot sur la charniere), Attachment `Hinge` (arete arriere, axe X, angle positif = ouverture), piece `Glow`
# (Neon, couleur posee par le code) avec PointLight `LidLight`. Dans le FBX : une MeshPart par (groupe, cle de palette) :
# <Modele>_<Groupe>_<Cle>, groupes Base, Lid, Hinge (metal fixe), Glow. 1 stud = 0,28 m ; facade (serrure) cote +Y Blender
# = -Z Roblox ; pivot au sol, au centre de l'emprise (geometrie recentree en X et Y, pas de `_Anchor`).
# Controle d'ouverture : le couvercle est tourne autour de la charniere de 0 a 115,5 deg (105 deg de
# ChestArenaMotion.LidOpenDeg + depassement de l'OutBack de ChestArenaRules.TrunkPose) et teste contre toutes les pieces
# fixes (arbres BVH) ; seuls les contacts a moins de 0,45 stud de l'axe (noeuds de charniere) sont admis.
import bpy, sys, os, math, json, subprocess
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "rarity_chests"
PFX = "MET_ChestRarity_"
FOLDER = "RarityChests"
DATE = "2026-12-11"
LID_OPEN_DEG = 105                 # = ChestArenaMotion.LidOpenDeg
OUTBACK_MAX = 1.0999               # maximum de Ease("OutBack") (c1 = 1,70158)
SWEEP = [2.5, 5.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0, 105.0, round(LID_OPEN_DEG * OUTBACK_MAX, 1)]
AXIS_TOL = 0.45                    # contacts admis pres de l'axe (noeuds de charniere), studs
GAP = 0.07                         # fente lumineuse entre la caisse et le couvercle (studs)
RIM = 0.32                         # profondeur du lit lumineux sous le rebord
WALL = 0.22                        # epaisseur du rebord interieur
GLOW_REST = "16171D"               # Neon eteint au repos
KEYS = ["WoodGreen", "IronBlue", "IronViolet", "Gilt", "GiltDeep", "Ruby", "RubyLight", "RubyGlow", "Nacre", "Prism",
        "ObsidianDark", "IronNight", "Violet", "Amethyst"]
REFLECT = {"Ruby": 0.15, "Nacre": 0.25, "ObsidianDark": 0.25, "Gilt": 0.1}     # Reflectance posee par la finition
CYCLE = {"Prism": "Divine", "Violet": "Limited"}                                # attribut MET_ColorCycle
LIDLIGHT = {"Common": (1.0, 8), "Rare": (1.5, 9), "Epic": (2.0, 10), "Legendary": (2.5, 12), "Mythic": (3.0, 13),
            "Divine": (4.0, 16), "Limited": (4.0, 16)}                           # = model_chest_arena.LIDLIGHT
RARITY_HEX = {"Common": "60BA60", "Rare": "4682DC", "Epic": "9650C8", "Legendary": "E2B03C", "Mythic": "DC323C",
              "Divine": "F0C85A", "Limited": "9A5CFF"}     # Config/Rarities (Limited : violet de la planche, noir illisible)


# =========================================================================================================
# Outils de forme
def ell(Rr, k, zb, phi, off=0.0):
    """Point (y, z) de la demi-ellipse du couvercle (phi = 0 : bord avant +Y ; pi : charniere), decale de `off` le long de
    la normale sortante."""
    p = Vector((Rr * math.cos(phi), k * Rr * math.sin(phi)))
    n = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
    n.normalize()
    q = p + n * off
    return (q.x, zb + q.y)


def ell_n(Rr, k, phi):
    v = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
    v.normalize()
    return v


def ell_t(Rr, k, phi):
    v = Vector((-Rr * math.sin(phi), k * Rr * math.cos(phi)))
    v.normalize()
    return v


def basis(p, ex, ey, ez):
    M = Matrix.Identity(4)
    for i, e in enumerate((ex, ey, ez)):
        e = Vector(e)
        for r in range(3):
            M[r][i] = e[r]
    M[0][3], M[1][3], M[2][3] = p
    return M


def fr_body(x, z, y):
    """Repere sur une face avant verticale : X local = X, Y local = haut, sortie = +Y (z local = -sortie)."""
    return basis((x, y, z), (1, 0, 0), (0, 0, 1), (0, -1, 0))


def on_lid(c, phi, x=0.0, off=0.0):
    """Repere pose sur la voute a l'angle phi : Y local = tangente vers le haut, sortie = normale (z local = -sortie)."""
    y, z = ell(c.Rr, c.k, c.zb, phi, off)
    t = ell_t(c.Rr, c.k, phi)
    n = ell_n(c.Rr, c.k, phi)
    return basis((x, y, z), (1, 0, 0), (0, t.x, t.y), (0, -n.x, -n.y))


_ARC = {}


def arc_table(c):
    key = (round(c.Rr, 4), round(c.k, 4))
    if key not in _ARC:
        n = 400
        ph = [math.pi * i / n for i in range(n + 1)]
        L = [0.0]
        for i in range(n):
            p0, p1 = Vector(ell(c.Rr, c.k, 0.0, ph[i])), Vector(ell(c.Rr, c.k, 0.0, ph[i + 1]))
            L.append(L[-1] + (p1 - p0).length)
        _ARC[key] = (ph, L)
    return _ARC[key]


def phi_at(c, s):
    ph, L = arc_table(c)
    s = min(max(s, 0.0), L[-1])
    lo, hi = 0, len(L) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if L[mid] <= s:
            lo = mid
        else:
            hi = mid
    u = (s - L[lo]) / max(L[hi] - L[lo], 1e-9)
    return ph[lo] + (ph[hi] - ph[lo]) * u


def wrap(c, x, s, off):
    """Point de la facade du couvercle a l'abscisse curviligne s (0 = bord avant du couvercle, s < 0 : plan vertical sous
    le bord, devant la caisse), decale de `off` vers l'exterieur."""
    if s <= 0.0:
        return Vector((x, c.Rr + off, c.zb + s))
    y, z = ell(c.Rr, c.k, c.zb, phi_at(c, s), off)
    return Vector((x, y, z))


def lid_frame(c, x, s, off=0.0):
    if s <= 0.0:
        return basis(tuple(wrap(c, x, s, off)), (1, 0, 0), (0, 0, 1), (0, -1, 0))
    return on_lid(c, phi_at(c, s), x, off)


def lid_plate(a, key, c, pts, o0, o1, s0, x0=0.0):
    """Plaque 2D (x lateral, y le long de la voute) enroulee sur la facade du couvercle, autour de l'abscisse s0."""
    vs = [tuple(wrap(c, x0 + x, s0 + y, o0)) for x, y in pts] + [tuple(wrap(c, x0 + x, s0 + y, o1)) for x, y in pts]
    n = len(pts)
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return a.faces(key, vs, faces)


def plate(a, key, pts, o0, o1, M):
    """Polygone 2D (repere local XY) extrude entre les decalages sortants o0 et o1, transforme par M."""
    vs = [Vector((x, y, -o0)) for x, y in pts] + [Vector((x, y, -o1)) for x, y in pts]
    vs = [tuple(M @ v) for v in vs]
    n = len(pts)
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return a.faces(key, vs, faces)


def gem(a, key, M, w, h, d, ring=True):
    """Gemme taillee (losange) posee sur une surface : base dans le plan local, pointe vers la sortie."""
    pts = [(0, h, 0), (w, 0, 0), (0, -h, 0), (-w, 0, 0), (0, 0, -d)]
    if ring:
        pts += [(0.55 * w * math.cos(R(45 + 90 * i)), 0.55 * h * math.sin(R(45 + 90 * i)), -0.65 * d) for i in range(4)]
    return a.hull(key, [tuple(M @ Vector(p)) for p in pts])


def feather(L, w, bend=0.0):
    """Plume / lame effilee (base a l'origine, pointe en (0, L))."""
    pts = [(0.0, 0.0), (0.5 * w, 0.22 * L), (0.55 * w, 0.52 * L), (0.32 * w, 0.82 * L), (0.0, L),
           (-0.32 * w, 0.6 * L), (-0.36 * w, 0.22 * L)]
    return [(x + bend * (y / L) ** 2, y) for x, y in pts]


def rot2(pts, ang, dx=0.0, dy=0.0, sx=1.0):
    ca, sa = math.cos(ang), math.sin(ang)
    return [(sx * (x * ca - y * sa) + dx, x * sa + y * ca + dy) for x, y in pts]


def taper(a, key, pts, r0, r1, seg=6):
    """Corne / pointe effilee le long d'une polyligne (rayon r0 -> r1)."""
    n = len(pts) - 1
    for i in range(n):
        p0, p1 = Vector(pts[i]), Vector(pts[i + 1])
        d = p1 - p0
        q = d.normalized().to_track_quat("Z", "Y")
        ra = r0 + (r1 - r0) * i / n
        rb = r0 + (r1 - r0) * (i + 1) / n
        a.cyl(key, ra, d.length * (1.0 if i == n - 1 else 1.02), tuple(p0), rot=tuple(q.to_euler()), seg=seg, r2=max(rb, 0.004),
              smooth=True)


def ring(a, key, c, Rm, r, axis="X", segu=10, segv=4):
    """Anneau (poignee) : tore de rayon Rm, section r, axe `axis`."""
    vs, fs = [], []
    for i in range(segu):
        u = 2 * math.pi * i / segu
        for j in range(segv):
            v = 2 * math.pi * j / segv + math.pi / segv
            rr = Rm + r * math.cos(v)
            p = Vector((rr * math.cos(u), rr * math.sin(u), r * math.sin(v)))
            if axis == "X":
                p = Vector((p.z, p.x, p.y))
            elif axis == "Y":
                p = Vector((p.x, p.z, p.y))
            vs.append(tuple(Vector(c) + p))
    for i in range(segu):
        for j in range(segv):
            i2, j2 = (i + 1) % segu, (j + 1) % segv
            fs.append((i * segv + j, i2 * segv + j, i2 * segv + j2, i * segv + j2))
    return a.faces(key, vs, fs)


def rivet(a, key, p, out, r=0.055, h=0.04):
    """Clou (tronc de pyramide a 4 pans) sur une surface de normale `out` (+X, -X, +Y, -Y, +Z)."""
    rot = {"+Y": (R(-90), 0, 0), "-Y": (R(90), 0, 0), "+X": (0, R(90), 0), "-X": (0, R(-90), 0), "+Z": (0, 0, 0)}[out]
    a.cone(key, r, h, p, rot=rot, seg=4, smooth=False, rtop=r * 0.45, twist=R(45))


# =========================================================================================================
# Caisse, couvercle, ferrures
class Chest:
    def __init__(self, W, D, z0, zt, ov=0.16, k=0.95):
        self.W, self.D, self.z0, self.zt, self.ov, self.k = W, D, z0, zt, ov, k
        self.zb = zt + GAP
        self.Rr = D / 2 + ov
        self.yh = -self.Rr
        self.X0, self.X1 = -W / 2 - ov, W / 2 + ov
        self.markers = {}


def body(a, c, key, rows=3, e=0.08):
    """Caisse : noyau cache, rebord interieur, planches ou panneaux exterieurs a joints, lit lumineux et fente (Glow)."""
    W, D, z0, zt = c.W, c.D, c.z0, c.zt
    a.group = "Base"
    a.bx(key, (-W / 2 + e, -D / 2 + e, z0), (W / 2 - e, D / 2 - e, zt - RIM))
    t = WALL
    a.bx(key, (-W / 2 + e, D / 2 - e - t, zt - RIM), (W / 2 - e, D / 2 - e, zt), grain=(1, 0, 0))
    a.bx(key, (-W / 2 + e, -D / 2 + e, zt - RIM), (W / 2 - e, -D / 2 + e + t, zt), grain=(1, 0, 0))
    a.bx(key, (-W / 2 + e, -D / 2 + e + t, zt - RIM), (-W / 2 + e + t, D / 2 - e - t, zt), grain=(0, 1, 0))
    a.bx(key, (W / 2 - e - t, -D / 2 + e + t, zt - RIM), (W / 2 - e, D / 2 - e - t, zt), grain=(0, 1, 0))
    h = (zt - z0) / rows
    jg = 0.05
    for i in range(rows):
        za = z0 + i * h + (jg / 2 if i else 0.0)
        zb = z0 + (i + 1) * h - (jg / 2 if i < rows - 1 else 0.0)
        a.bx(key, (-W / 2, D / 2 - e, za), (W / 2, D / 2, zb), grain=(1, 0, 0))
        a.bx(key, (-W / 2, -D / 2, za), (W / 2, -D / 2 + e, zb), grain=(1, 0, 0))
        a.bx(key, (-W / 2, -D / 2 + e, za), (-W / 2 + e, D / 2 - e, zb), grain=(0, 1, 0))
        a.bx(key, (W / 2 - e, -D / 2 + e, za), (W / 2, D / 2 - e, zb), grain=(0, 1, 0))
    a.group = "Glow"
    i0 = e + t
    a.bx("Light", (-W / 2 + i0, -D / 2 + i0, zt - RIM), (W / 2 - i0, D / 2 - i0, zt - RIM + 0.1))
    s0, s1 = 0.05, 0.16
    a.bx("Light", (-W / 2 + s0, D / 2 - s1, zt), (W / 2 - s0, D / 2 - s0, c.zb))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s0, zt), (W / 2 - s0, -D / 2 + s1, c.zb))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s1, zt), (-W / 2 + s1, D / 2 - s1, c.zb))
    a.bx("Light", (W / 2 - s1, -D / 2 + s1, zt), (W / 2 - s0, D / 2 - s1, c.zb))
    c.markers["GlowCenter"] = ((0.0, 0.0, zt - RIM + 0.1), None)
    c.markers["BeamOrigin"] = ((0.0, 0.0, zt + 0.35), (0.0, 0.0, 1.0))


def arc_band(a, key, x0, x1, c, off0, off1, n=6, gap=0.012, m=1):
    for i in range(n):
        pa = math.pi * i / n + gap
        pb = math.pi * (i + 1) / n - gap
        prof = [ell(c.Rr, c.k, c.zb, pa + (pb - pa) * j / m, off1) for j in range(m + 1)]
        prof += [ell(c.Rr, c.k, c.zb, pb - (pb - pa) * j / m, off0) for j in range(m + 1)]
        a.prism_x(key, prof, x0, x1)


def strap(a, key, x0, x1, c, off0, off1, m=10, phi0=0.0, phi1=math.pi):
    prof = [ell(c.Rr, c.k, c.zb, phi0 + (phi1 - phi0) * i / m, off1) for i in range(m + 1)]
    prof += [ell(c.Rr, c.k, c.zb, phi1 - (phi1 - phi0) * i / m, off0) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def vault_cap(a, key, x0, x1, c, off=0.0, m=12):
    prof = [ell(c.Rr, c.k, c.zb, math.pi * i / m, off) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def lid(a, c, key, planks=6, cap_key=None, cap=0.16, m=12):
    """Couvercle bombe : noyau, planches courbes (ou coque lisse), joues."""
    a.group = "Lid"
    X0, X1 = c.X0, c.X1
    vault_cap(a, key, X0 + cap, X1 - cap, c, off=-0.07, m=m)
    if planks:
        arc_band(a, key, X0 + cap, X1 - cap, c, -0.09, 0.0, n=planks, m=2)
    else:
        strap(a, key, X0 + cap, X1 - cap, c, -0.09, 0.0, m=m)
    for x0, x1 in ((X0, X0 + cap), (X1 - cap, X1)):
        vault_cap(a, cap_key or key, x0, x1, c, off=0.0, m=m)


def lid_metal(a, c, key, xs, w=0.36, rim=True, inner=True, front=True, th=0.12, m=10):
    """Ferrures du couvercle : cerclages, bordures d'extremite, arc interieur des joues, bandeaux avant et arriere."""
    a.group = "Lid"
    for x in xs:
        strap(a, key, x - w / 2, x + w / 2, c, -0.02, th, m=m)
    if rim:
        for sx in (-1, 1):
            xa = c.X1 if sx > 0 else c.X0
            strap(a, key, min(xa, xa - sx * 0.24), max(xa, xa + sx * 0.03), c, -0.02, th, m=m)
            if inner:
                prof = [ell(c.Rr, c.k, c.zb, math.pi * i / 8, -0.3) for i in range(9)]
                prof += [ell(c.Rr, c.k, c.zb, math.pi * (8 - i) / 8, -0.44) for i in range(9)]
                xo = xa + sx * 0.03
                a.prism_x(key, prof, min(xa, xo), max(xa, xo))
    if front:
        a.bx(key, (c.X0, c.Rr - 0.02, c.zb), (c.X1, c.Rr + 0.07, c.zb + 0.2))
        a.bx(key, (c.X0, -c.Rr - 0.07, c.zb + 0.02), (c.X1, -c.Rr + 0.02, c.zb + 0.2))


def bands(a, c, key, zs, t=0.06):
    a.group = "Hinge"
    W, D = c.W, c.D
    for z, h in zs:
        a.bx(key, (-W / 2 - t, D / 2, z), (W / 2 + t, D / 2 + t, z + h))
        a.bx(key, (-W / 2 - t, -D / 2 - t, z), (W / 2 + t, -D / 2, z + h))
        a.bx(key, (-W / 2 - t, -D / 2, z), (-W / 2, D / 2, z + h))
        a.bx(key, (W / 2, -D / 2, z), (W / 2 + t, D / 2, z + h))


def corners(a, c, key, w=0.3, t=0.07, z0=None, z1=None, bevel=0.0):
    a.group = "Hinge"
    z0 = c.z0 if z0 is None else z0
    z1 = c.zt if z1 is None else z1
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * c.W / 2, sy * c.D / 2
            a.bx(key, (min(x, x - sx * w), min(y, y + sy * t), z0), (max(x, x - sx * w), max(y, y + sy * t), z1), bevel=bevel)
            a.bx(key, (min(x, x + sx * t), min(y, y - sy * w), z0), (max(x, x + sx * t), max(y, y - sy * w), z1), bevel=bevel)


def uprights(a, c, key, xs, w=0.3, t=0.06, back=True, z1=None):
    a.group = "Hinge"
    z1 = c.zt if z1 is None else z1
    for x in xs:
        a.bx(key, (x - w / 2, c.D / 2, c.z0), (x + w / 2, c.D / 2 + t, z1))
        if back:
            a.bx(key, (x - w / 2, -c.D / 2 - t, c.z0), (x + w / 2, -c.D / 2, z1))


def hinges(a, c, key, xs, r=0.1, L=0.5, leaf=0.55):
    a.group = "Hinge"
    for x in xs:
        a.cyl(key, r, L, (x - L / 2, c.yh, c.zb), rot=(0, R(90), 0), seg=8, smooth=True)
        a.bx(key, (x - L / 2 + 0.03, -c.D / 2 - 0.07, c.zt - leaf), (x + L / 2 - 0.03, -c.D / 2, c.zt + 0.02))
        a.bx(key, (x - L / 2 + 0.03, c.yh - 0.02, c.zt - 0.02), (x + L / 2 - 0.03, -c.D / 2, c.zb - 0.01))
    c.markers["LidHinge"] = ((0.0, c.yh, c.zb), None)


def plinth(a, c, key, over=0.3, step=True, feet=True, group="Hinge", bevel=0.04):
    """Socle debordant sous la caisse (0 -> z0), a gradin, pieds d'angle."""
    a.group = group
    W2, D2 = c.W / 2 + over, c.D / 2 + over
    h = c.z0
    a.bx(key, (-W2, -D2, 0.0 if not feet else 0.12), (W2, D2, h * 0.6), bevel=bevel)
    if step:
        a.bx(key, (-W2 + over * 0.6, -D2 + over * 0.6, h * 0.6), (W2 - over * 0.6, D2 - over * 0.6, h), bevel=bevel * 0.6)
    if feet:
        f = 0.55
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * W2, sy * D2
                a.bx(key, (min(x, x - sx * f), min(y, y - sy * f), 0.0), (max(x, x - sx * f), max(y, y - sy * f), 0.14))


def hasp(a, c, key, w=0.42, down=0.5, up=0.3, t=0.08):
    """Moraillon accroche au couvercle (groupe Lid), devant la caisse."""
    a.group = "Lid"
    y = c.Rr
    a.bx(key, (-w / 2, y - 0.02, c.zb - down), (w / 2, y + t, c.zb + up), bevel=0.02)


def lock_body(a, c, key, w=0.62, h=0.75, t=0.07, ring_key=None):
    """Plaque de serrure fixee a la caisse, sous le moraillon, trou de serrure en relief."""
    a.group = "Hinge"
    y = c.D / 2
    z1 = c.zt - 0.1
    a.bx(key, (-w / 2, y, z1 - h), (w / 2, y + t, z1), bevel=0.02)
    a.cyl(ring_key or key, 0.07, 0.04, (0, y + t, z1 - h * 0.72), rot=(R(-90), 0, 0), seg=6, smooth=False)


def handles(a, c, key, zf=0.6, Rm=0.32, r=0.06):
    a.group = "Hinge"
    z = c.z0 + (c.zt - c.z0) * zf
    for sx in (-1, 1):
        x = sx * (c.W / 2 + 0.08)
        a.bx(key, (min(x, x - sx * 0.1), -0.22, z - 0.1), (max(x, x + sx * 0.05), 0.22, z + 0.16))
        ring(a, key, (x + sx * 0.08, 0.0, z - Rm + 0.05), Rm, r, axis="X", segu=10, segv=4)


def y_pillar(a, c, key, x, t=0.07, w=0.24, fork=0.42, z_fork=None, back=False):
    """Pilier en Y sur la face avant : fut vertical, chapiteau, deux branches."""
    a.group = "Hinge"
    zf = c.zt - 0.75 if z_fork is None else z_fork
    for sy in ((1, -1) if back else (1,)):
        y0, y1 = (c.D / 2, c.D / 2 + t) if sy > 0 else (-c.D / 2 - t, -c.D / 2)
        a.bx(key, (x - w / 2, y0, c.z0), (x + w / 2, y1, zf))
        a.bx(key, (x - w * 0.8, y0, zf - 0.12), (x + w * 0.8, y1 + 0.02 * sy, zf + 0.02))
        yy = (y0 + y1) / 2
        for s in (-1, 1):
            a.beam(key, (x, yy, zf), (x + s * fork, yy, c.zt - 0.24), w * 0.75, t)
        a.bx(key, (x - w * 0.55, y0, c.z0), (x + w * 0.55, y1 + 0.03 * sy, c.z0 + 0.22))


def corner_points(a, c, key, size=0.55, o=0.08, top=True, bottom=True):
    """Fleurons pointus aux angles de la face avant (plaques en triangle bombe)."""
    a.group = "Hinge"
    for sx in (-1, 1):
        for zz, sz in (((c.zt - 0.27, -1),) if top else ()) + (((c.z0 + 0.05, 1),) if bottom else ()):
            x = sx * (c.W / 2 - 0.02)
            pts = [(0.0, 0.0), (-sx * size, 0.0), (-sx * size * 0.35, sz * size * 0.3), (0.0, sz * size)]
            plate(a, key, pts, 0.0, o, fr_body(x, zz + (0.22 if sz < 0 else 0.0), c.D / 2 + 0.05))


def hex_medallion(a, c, key, gem_key=None, r=0.4, s0=0.0, gem_r=0.17, o=0.12):
    """Medaillon hexagonal a cheval sur le bord avant du couvercle (groupe Lid), gemme au centre."""
    a.group = "Lid"
    pts = [(r * math.cos(R(90 + 60 * i)) * 0.85, r * math.sin(R(90 + 60 * i))) for i in range(6)]
    lid_plate(a, key, c, pts, -0.02, o, s0)
    pts2 = [(0.62 * x, 0.62 * y) for x, y in pts]
    lid_plate(a, key, c, pts2, o, o + 0.05, s0)
    if gem_key:
        gem(a, gem_key, lid_frame(c, 0.0, s0, o + 0.05), gem_r * 0.8, gem_r * 1.15, 0.13)


# =========================================================================================================
# 1. COMMUN : planches vertes, cadre de bois clair, fer (7 MeshParts)
def b_common(a):
    c = Chest(4.6, 3.0, 0.28, 2.3, k=0.92)
    c.foot = (4.9, 3.3)
    body(a, c, "WoodGreen", rows=4)
    # cadre de bois : bas de caisse, montants d'angle, bandeau haut (groupe Base)
    a.group = "Base"
    t = 0.07
    W, D = c.W, c.D
    a.bx("WoodLight", (-W / 2 - 0.1, -D / 2 - 0.1, 0.0), (W / 2 + 0.1, D / 2 + 0.1, c.z0 + 0.06), bevel=0.03)
    for z, h in ((c.zt - 0.3, 0.26),):
        a.bx("WoodLight", (-W / 2 - t, D / 2, z), (W / 2 + t, D / 2 + t, z + h), grain=(1, 0, 0))
        a.bx("WoodLight", (-W / 2 - t, -D / 2 - t, z), (W / 2 + t, -D / 2, z + h), grain=(1, 0, 0))
        a.bx("WoodLight", (-W / 2 - t, -D / 2, z), (-W / 2, D / 2, z + h), grain=(0, 1, 0))
        a.bx("WoodLight", (W / 2, -D / 2, z), (W / 2 + t, D / 2, z + h), grain=(0, 1, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * W / 2, sy * D / 2
            a.bx("WoodLight", (min(x, x - sx * 0.3), min(y, y + sy * t), c.z0), (max(x, x - sx * 0.3), max(y, y + sy * t), c.zt),
                 grain=(0, 0, 1))
            a.bx("WoodLight", (min(x, x + sx * t), min(y, y - sy * 0.3), c.z0), (max(x, x + sx * t), max(y, y - sy * 0.3), c.zt),
                 grain=(0, 0, 1))
    # couvercle : planches vertes, joues et bordures de bois clair, 2 cerclages de fer, moraillon
    lid(a, c, "WoodGreen", planks=6, cap_key="WoodLight")
    a.group = "Lid"
    for sx in (-1, 1):
        xa = c.X1 if sx > 0 else c.X0
        strap(a, "WoodLight", min(xa, xa - sx * 0.24), max(xa, xa + sx * 0.03), c, -0.02, 0.08)
    a.bx("WoodLight", (c.X0, c.Rr - 0.02, c.zb), (c.X1, c.Rr + 0.06, c.zb + 0.18))
    xs = (-1.2, 1.2)
    for x in xs:
        strap(a, "Iron", x - 0.15, x + 0.15, c, -0.01, 0.1)
    hasp(a, c, "Iron", w=0.36, down=0.46, up=0.26)
    a.cyl("Iron", 0.09, 0.08, (0, c.Rr + 0.08, c.zb - 0.32), rot=(R(-90), 0, 0), seg=6, smooth=False)
    # fer fixe : montants dans le prolongement des cerclages, equerres, serrure, charnieres
    uprights(a, c, "Iron", xs, w=0.3, t=0.075, z1=c.zt - 0.3)
    a.group = "Hinge"
    for x in xs:
        for zz in (c.z0 + 0.35, c.zt - 0.6):
            rivet(a, "Iron", (x, c.D / 2 + 0.075, zz), "+Y")
    corners(a, c, "Iron", w=0.34, t=0.09, z0=c.z0, z1=c.z0 + 0.36)
    lock_body(a, c, "Iron", w=0.5, h=0.62)
    hinges(a, c, "Iron", xs, L=0.46)
    return dict(c=c, base_key="WoodGreen", lid_main="WoodGreen", rarity="Common", title="Commun",
                doc="Petit coffre de **planches peintes en vert** (`WoodGreen`), cadre de **bois clair** (`WoodLight` : bas "
                    "de caisse, montants d'angle, bandeau haut, joues et bordures du couvercle), **fer** simple (`Iron` : 2 "
                    "cerclages sur le couvercle prolongés par 2 montants rivetés, équerres basses, moraillon, serrure, "
                    "charnières). Couvercle bombé à 6 planches.")


# =========================================================================================================
# 2. RARE : bois, ferrures bleues rivetees, moraillon en 8, poignees (6 MeshParts)
def b_rare(a):
    c = Chest(4.8, 3.1, 0.32, 2.42, k=0.95)
    c.foot = (5.2, 3.5)
    body(a, c, "WoodLight", rows=4)
    t = 0.1
    a.group = "Hinge"
    W, D = c.W, c.D
    a.bx("IronBlue", (-W / 2 - 0.14, -D / 2 - 0.14, 0.0), (W / 2 + 0.14, D / 2 + 0.14, c.z0), bevel=0.03)
    bands(a, c, "IronBlue", ((c.z0, 0.2), (c.zt - 0.26, 0.24)), t=t)
    corners(a, c, "IronBlue", w=0.32, t=t + 0.01)
    xs = (-1.05, 1.05)
    uprights(a, c, "IronBlue", xs, w=0.28, t=t)
    # clous sur les bandes et les montants (face avant)
    for z in (c.z0 + 0.1, c.zt - 0.14):
        for x in (-2.0, -1.5, -0.6, 0.6, 1.5, 2.0):
            rivet(a, "Iron", (x, D / 2 + t, z), "+Y")
    for x in xs:
        for zz in (c.z0 + 0.6, c.z0 + 1.1, c.z0 + 1.6):
            rivet(a, "Iron", (x, D / 2 + t, zz), "+Y")
    lock_body(a, c, "IronBlue", w=0.56, h=0.7, ring_key="Iron")
    handles(a, c, "IronBlue")
    # couvercle : planches, 2 cerclages, bordures, moraillon haut a deux anneaux (en 8)
    lid(a, c, "WoodLight", planks=6, cap_key="WoodLight")
    lid_metal(a, c, "IronBlue", xs, w=0.28, inner=False)
    hasp(a, c, "IronBlue", w=0.4, down=0.62, up=0.42)
    a.group = "Lid"
    for zz in (c.zb - 0.36, c.zb + 0.14):
        ring(a, "IronBlue", (0.0, c.Rr + 0.1, zz), 0.13, 0.045, axis="Y", segu=8, segv=4)
    hinges(a, c, "IronBlue", xs, L=0.5)
    return dict(c=c, base_key="WoodLight", lid_main="WoodLight", rarity="Rare", title="Rare",
                doc="Coffre de **bois** (`WoodLight`, texture `rough_wood` déjà envoyée) aux **ferrures bleues** épaisses "
                    "(`IronBlue` : socle plat, 2 bandes, cornières, 2 montants, 2 cerclages, bordures du couvercle, "
                    "**moraillon haut à deux anneaux** « en 8 », poignées latérales en anneau), **clous de fer** sombres "
                    "(`Iron`) sur les bandes et les montants.")


# =========================================================================================================
# 3. EPIQUE : bois, ferrures violettes, piliers en Y, fleurons, medaillon a gemme, socle (6 MeshParts)
def b_epic(a):
    c = Chest(5.1, 3.3, 0.5, 2.7, k=0.97)
    c.foot = (5.8, 4.0)
    plinth(a, c, "IronViolet", over=0.32)
    body(a, c, "WoodLight", rows=4)
    t = 0.11
    bands(a, c, "IronViolet", ((c.z0, 0.22), (c.zt - 0.3, 0.28)), t=t)
    corners(a, c, "IronViolet", w=0.36, t=t + 0.01, bevel=0.02)
    for x in (-1.0, 1.0):
        y_pillar(a, c, "IronViolet", x, t=t, back=True)
    corner_points(a, c, "IronViolet", size=0.6)
    lock_body(a, c, "IronViolet", w=0.5, h=0.62)
    handles(a, c, "IronViolet")
    lid(a, c, "WoodLight", planks=7, cap_key="WoodLight")
    lid_metal(a, c, "IronViolet", (-1.0, 1.0), w=0.32)
    hex_medallion(a, c, "IronViolet", gem_key="Amethyst", r=0.56, gem_r=0.22)
    hasp(a, c, "IronViolet", w=0.34, down=0.55, up=0.0)
    hinges(a, c, "IronViolet", (-1.0, 1.0), L=0.52)
    return dict(c=c, base_key="WoodLight", lid_main="WoodLight", rarity="Epic", title="Épique",
                doc="Coffre de **bois** sur **socle débordant** à gradin et pieds, **ferrures violettes** épaisses "
                    "(`IronViolet` : 2 bandes, cornières biseautées, **2 piliers en Y** devant et derrière, **fleurons "
                    "pointus** aux 4 angles de la façade, poignées en anneau, 2 cerclages, arcs intérieurs des joues), "
                    "**médaillon hexagonal** à gemme violette (`Amethyst`, Neon) au bord du couvercle.")


# =========================================================================================================
# 4. LEGENDAIRE : or brillant, panneaux d'or fonce, piliers en Y, fleurons, medaillon, pommeaux (5 MeshParts)
def b_legendary(a):
    c = Chest(5.4, 3.4, 0.55, 2.85, k=0.98)
    c.foot = (6.2, 4.2)
    plinth(a, c, "Gilt", over=0.38)
    body(a, c, "GiltDeep", rows=4)
    t = 0.12
    bands(a, c, "Gilt", ((c.z0, 0.24), (c.zt - 0.32, 0.3), (c.z0 + (c.zt - c.z0) * 0.5 - 0.06, 0.12)), t=t)
    corners(a, c, "Gilt", w=0.4, t=t + 0.01, bevel=0.025)
    for x in (-1.05, 1.05):
        y_pillar(a, c, "Gilt", x, t=t, w=0.26, back=True)
    corner_points(a, c, "Gilt", size=0.7)
    lock_body(a, c, "Gilt", w=0.56, h=0.7, ring_key="GiltDeep")
    handles(a, c, "Gilt", Rm=0.34)
    lid(a, c, "GiltDeep", planks=7, cap_key="GiltDeep")
    lid_metal(a, c, "Gilt", (-1.05, 0.0, 1.05), w=0.3)
    hex_medallion(a, c, "Gilt", gem_key=None, r=0.6)
    a.group = "Lid"
    gem(a, "GiltDeep", lid_frame(c, 0.0, 0.0, 0.17), 0.2, 0.27, 0.14)
    hasp(a, c, "Gilt", w=0.36, down=0.58, up=0.0)
    # pommeaux au sommet des joues
    for sx in (-1, 1):
        y, z = ell(c.Rr, c.k, c.zb, math.pi / 2, 0.05)
        x = sx * (c.X1 - 0.1)
        a.cyl("Gilt", 0.16, 0.12, (x, y, z), seg=8, smooth=False)
        a.ico("Gilt", 0.2, (x, y, z + 0.28), sub=1)
    hinges(a, c, "Gilt", (-1.05, 1.05), L=0.55)
    return dict(c=c, base_key="GiltDeep", lid_main="GiltDeep", rarity="Legendary", title="Légendaire",
                doc="Coffre **tout en or** : panneaux et planches d'**or foncé** (`GiltDeep`), cadre d'**or brillant** "
                    "(`Gilt` : socle débordant à gradin, 3 bandes, cornières biseautées, **piliers en Y**, **fleurons** "
                    "d'angle, poignées, 3 cerclages, arcs des joues, médaillon hexagonal à gemme d'or foncé, **2 pommeaux** "
                    "au sommet des joues).")


# =========================================================================================================
# 5. MYTHIQUE : rubis, cadre rouge clair, ogives, chevrons, pointes, rubis lumineux (6 MeshParts)
def b_mythic(a):
    c = Chest(5.6, 3.5, 0.58, 2.95, k=0.98)
    c.foot = (6.5, 4.4)
    plinth(a, c, "RubyLight", over=0.4, feet=False)
    body(a, c, "Ruby", rows=3)
    t = 0.12
    bands(a, c, "RubyLight", ((c.z0, 0.24), (c.zt - 0.32, 0.3)), t=t)
    corners(a, c, "RubyLight", w=0.42, t=t + 0.01, bevel=0.025)
    a.group = "Hinge"
    # ogives (arcs brises) sur la face avant : 2 baies
    y = c.D / 2 + 0.04
    for xc in (-1.35, 1.35):
        hw = 0.85
        zs, za = c.z0 + 0.25, c.zt - 0.95
        apex = (xc, y, c.zt - 0.38)
        for s in (-1, 1):
            a.beam("RubyLight", (xc + s * hw, y, zs), (xc + s * hw, y, za), 0.16, 0.1)
            mid = (xc + s * hw * 0.8, y, za + 0.35)
            a.beam("RubyLight", (xc + s * hw, y, za - 0.04), mid, 0.16, 0.1)
            a.beam("RubyLight", mid, apex, 0.16, 0.1)
        gem(a, "RubyGlow", fr_body(xc, c.z0 + 0.12, c.D / 2 + 0.09), 0.13, 0.17, 0.1, ring=False)
    # pointes : pieds en diamant aux angles du socle, pointes d'angle sous le couvercle
    W2, D2 = c.W / 2 + 0.4, c.D / 2 + 0.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            p0 = Vector((sx * (W2 - 0.12), sy * (D2 - 0.12), 0.18))
            d = Vector((sx * 0.55, sy * 0.55, -0.12))
            taper(a, "RubyLight", [tuple(p0), tuple(p0 + d)], 0.16, 0.0, seg=4)
            p1 = Vector((sx * (c.W / 2 + 0.06), sy * (c.D / 2 + 0.06), c.zt - 0.55))
            taper(a, "RubyLight", [tuple(p1), tuple(p1 + Vector((sx * 0.32, sy * 0.32, 0.16)))], 0.1, 0.0, seg=4)
            if sy > 0:
                gem(a, "RubyGlow", fr_body(sx * (c.W / 2 - 0.21), c.z0 + 1.05, c.D / 2 + 0.1), 0.08, 0.13, 0.07, ring=False)
    lock_body(a, c, "RubyLight", w=0.5, h=0.52)
    handles(a, c, "RubyLight", Rm=0.34)
    # couvercle : coque rubis, 3 nervures, bordures, gros rubis et chevrons, cornes d'extremite
    lid(a, c, "Ruby", planks=0, cap_key="Ruby")
    lid_metal(a, c, "RubyLight", (-1.35, 0.0, 1.35), w=0.26, th=0.1)
    a.group = "Lid"
    s0 = 0.12
    lid_plate(a, "RubyLight", c, [(0, 0.62), (0.4, 0.05), (0, -0.62), (-0.4, 0.05)], -0.02, 0.12, s0)
    gem(a, "RubyGlow", lid_frame(c, 0.0, s0, 0.12), 0.27, 0.45, 0.2)
    for s in (-1, 1):
        for (ang, L, dx, dy) in ((R(-62), 1.25, 0.3, -0.05), (R(-100), 0.9, 0.28, -0.32)):
            pts = rot2(feather(L, 0.34), s * ang, dx=s * dx, dy=dy, sx=1)
            lid_plate(a, "RubyLight", c, pts, -0.02, 0.1, s0)
    for sx in (-1, 1):
        y0, z0 = ell(c.Rr, c.k, c.zb, math.pi / 2, 0.0)
        x0 = sx * (c.X1 - 0.12)
        taper(a, "RubyLight", [(x0, y0, z0 - 0.1), (x0 + sx * 0.12, y0 + 0.05, z0 + 0.45), (x0 + sx * 0.3, y0 + 0.15, z0 + 0.85)],
              0.22, 0.0, seg=5)
        yf, zf = ell(c.Rr, c.k, c.zb, R(38), 0.0)
        xf = sx * (c.W / 2 - 0.25)
        taper(a, "RubyLight", [(xf, yf - 0.05, zf - 0.05), (xf + sx * 0.08, yf + 0.18, zf + 0.42)], 0.13, 0.0, seg=4)
    hinges(a, c, "RubyLight", (-1.35, 1.35), L=0.55)
    return dict(c=c, base_key="Ruby", lid_main="Ruby", rarity="Mythic", title="Mythique",
                doc="Coffre **rouge rubis** (`Ruby`, matière Glass opaque brillante) à cadre **rouge clair** métallique "
                    "(`RubyLight` : socle débordant, 2 bandes, cornières, **ogives** sur la façade, 3 nervures du "
                    "couvercle, **losange à chevrons** autour du rubis, **pointes** : 2 cornes au sommet des joues, 2 "
                    "pointes avant du couvercle, 4 pointes d'angle, 4 pieds en diamant), **rubis lumineux** (`RubyGlow`, "
                    "Neon : gros rubis du couvercle, 4 clous en losange).")


# =========================================================================================================
# 6. DIVIN : nacre et or, ailes de plumes, cornes, gemme prisme, socle (6 MeshParts)
def b_divine(a):
    c = Chest(5.8, 3.6, 0.62, 3.05, k=0.95)
    c.foot = (6.8, 4.6)
    plinth(a, c, "Gilt", over=0.42)
    body(a, c, "Nacre", rows=3)
    t = 0.13
    bands(a, c, "Gilt", ((c.z0, 0.24), (c.zt - 0.32, 0.3)), t=t)
    corners(a, c, "Gilt", w=0.44, t=t + 0.01, bevel=0.03)
    corner_points(a, c, "Gilt", size=0.75, o=0.1)
    a.group = "Hinge"
    # eventail de plumes d'or sous le medaillon (facade de la caisse), pointes vers le bas
    Mb = fr_body(0.0, c.zt - 0.32, c.D / 2 + 0.05)
    for ang, L in ((R(180), 1.25), (R(150), 1.15), (R(-150), 1.15), (R(125), 0.95), (R(-125), 0.95)):
        plate(a, "Gilt", rot2(feather(L, 0.36), ang), -0.02, 0.08, Mb)
    handles(a, c, "Gilt", Rm=0.36)
    # couvercle : coque de nacre, 2 nervures d'or, bordures, eventail montant, gemme prisme, ailes, cornes
    lid(a, c, "Nacre", planks=0, cap_key="Nacre")
    lid_metal(a, c, "Gilt", (-1.55, 1.55), w=0.3, th=0.1)
    a.group = "Lid"
    s0 = 0.05
    for ang, L in ((0.0, 1.35), (R(28), 1.2), (R(-28), 1.2), (R(55), 1.0), (R(-55), 1.0), (R(80), 0.75), (R(-80), 0.75)):
        lid_plate(a, "Gilt", c, rot2(feather(L, 0.36), ang), -0.02, 0.1, s0)
    lid_plate(a, "Gilt", c, [(0, 0.5), (0.36, 0.0), (0, -0.5), (-0.36, 0.0)], 0.1, 0.16, s0)
    gem(a, "Prism", lid_frame(c, 0.0, s0, 0.16), 0.25, 0.4, 0.2)
    # ailes : plumes d'or (arriere) et de nacre (avant) qui jaillissent des joues vers le haut et l'exterieur
    for sx in (-1, 1):
        y0, z0 = ell(c.Rr, c.k, c.zb, math.pi / 2, -0.25)
        base = Vector((sx * (c.X1 - 0.12), y0 - 0.25, z0 - 0.45))
        Mw = basis(tuple(base), (sx, 0, 0), (0, 0, 1), (0, -1, 0))
        for i, (ang, L) in enumerate(((R(-8), 2.15), (R(-26), 1.95), (R(-44), 1.65), (R(-62), 1.3), (R(-80), 0.95))):
            plate(a, "Gilt", rot2(feather(L, 0.5, bend=0.18), ang), -0.05, 0.05, Mw)
        for ang, L in ((R(-16), 1.45), (R(-36), 1.25), (R(-56), 0.95)):
            plate(a, "Nacre", rot2(feather(L, 0.34, bend=0.12), ang, dx=0.05), 0.05, 0.11, Mw)
        # cornes de nacre au-dessus de l'avant du couvercle
        yf, zf = ell(c.Rr, c.k, c.zb, R(52), -0.02)
        xf = sx * (c.W / 2 - 0.55)
        taper(a, "Nacre", [(xf, yf, zf), (xf + sx * 0.08, yf + 0.12, zf + 0.42), (xf + sx * 0.28, yf + 0.05, zf + 0.78),
                           (xf + sx * 0.5, yf - 0.15, zf + 1.05)], 0.19, 0.0, seg=6)
    hinges(a, c, "Gilt", (-1.55, 1.55), L=0.6, r=0.11)
    return dict(c=c, base_key="Nacre", lid_main="Nacre", rarity="Divine", title="Divin",
                doc="Coffre de **nacre** (`Nacre`, matière Glass opaque, Reflectance 0,25 ; l'irisation de la référence "
                    "n'est pas reproductible sans texture) et d'**or** (`Gilt` : socle débordant, bandes, cornières, "
                    "fleurons, éventail de plumes sur la façade et sur le couvercle, nervures, poignées), **2 ailes** de "
                    "plumes d'or et de nacre qui jaillissent des joues, **2 cornes** de nacre, **gemme prisme** (`Prism`, "
                    "Neon, teinte animée par le code : `MET_ColorCycle = \"Divine\"`).")


# =========================================================================================================
# 7. LIMITED : obsidienne, fer noirci, liseres violets, cristal, cimier de cristaux (8 MeshParts)
def b_limited(a):
    c = Chest(6.0, 3.7, 0.62, 3.05, k=0.95)
    c.foot = (7.0, 4.7)
    plinth(a, c, "IronNight", over=0.42)
    body(a, c, "ObsidianDark", rows=3)
    t = 0.13
    bands(a, c, "IronNight", ((c.z0, 0.26), (c.zt - 0.34, 0.32)), t=t)
    corners(a, c, "IronNight", w=0.46, t=t + 0.01, bevel=0.03)
    corner_points(a, c, "IronNight", size=0.8, o=0.1)
    # liseres violets : filets sur les bandes de facade et sur le gradin du socle, aretes verticales
    a.group = "Hinge"
    W, D = c.W, c.D
    for z in (c.z0 + 0.11, c.zt - 0.19):
        a.bx("Violet", (-W / 2 + 0.5, D / 2 + t, z), (W / 2 - 0.5, D / 2 + t + 0.02, z + 0.05))
    W2 = W / 2 + 0.42 * 0.4
    a.bx("Violet", (-W2, D / 2 + 0.42 * 0.4, c.z0 * 0.62), (W2, D / 2 + 0.42 * 0.4 + 0.02, c.z0 * 0.62 + 0.05))
    for sx in (-1, 1):
        a.bx("Violet", (sx * (W / 2 + t + 0.005) - 0.025, D / 2 - 0.2, c.z0 + 0.3), (sx * (W / 2 + t + 0.005) + 0.025, D / 2 - 0.14,
             c.zt - 0.4))
    # chevron d'eclats sombres sur la facade de la caisse, pointes vers le bas
    Mb = fr_body(0.0, c.zt - 0.32, c.D / 2 + 0.05)
    for ang, L in ((R(180), 1.3), (R(152), 1.05), (R(-152), 1.05), (R(130), 0.8), (R(-130), 0.8)):
        plate(a, "IronNight", rot2([(0, 0), (0.2, 0.3 * L), (0.07, 0.62 * L), (0, L), (-0.12, 0.5 * L), (-0.18, 0.2 * L)], ang),
              -0.02, 0.08, Mb)
    handles(a, c, "IronNight", Rm=0.36)
    # couvercle : coque d'obsidienne, 2 nervures de fer a filet violet, bordures, chevron, cristal, cimier
    lid(a, c, "ObsidianDark", planks=0, cap_key="ObsidianDark")
    xs = (-1.6, 1.6)
    lid_metal(a, c, "IronNight", xs, w=0.32, th=0.1)
    a.group = "Lid"
    for x in xs:
        strap(a, "Violet", x - 0.04, x + 0.04, c, 0.09, 0.12, m=10, phi0=R(4), phi1=R(176))
    s0 = 0.05
    for ang, L in ((0.0, 1.4), (R(30), 1.2), (R(-30), 1.2), (R(58), 0.95), (R(-58), 0.95)):
        lid_plate(a, "IronNight", c, rot2([(0, 0), (0.22, 0.3 * L), (0.08, 0.6 * L), (0, L), (-0.12, 0.55 * L),
                                           (-0.2, 0.25 * L)], ang), -0.02, 0.1, s0)
    lid_plate(a, "Violet", c, [(0, 0.78), (0.52, 0.0), (0, -0.78), (-0.52, 0.0)], 0.1, 0.12, s0)
    lid_plate(a, "IronNight", c, [(0, 0.7), (0.46, 0.0), (0, -0.7), (-0.46, 0.0)], 0.12, 0.17, s0)
    gem(a, "Amethyst", lid_frame(c, 0.0, s0, 0.17), 0.34, 0.58, 0.3)
    # cimier : 3 cristaux sur le sommet de la voute, 2 petits sur chaque joue
    yy, zz = ell(c.Rr, c.k, c.zb, math.pi / 2, -0.05)
    for dx, r, h, tilt in ((0.0, 0.3, 1.1, 0), (-0.45, 0.21, 0.72, -20), (0.45, 0.21, 0.78, 18)):
        a.cone("Amethyst", r, h, (dx, yy, zz), rot=(0, R(tilt), 0), seg=5, smooth=False)
    for sx in (-1, 1):
        x = sx * (c.X1 - 0.1)
        a.cone("Amethyst", 0.15, 0.5, (x, yy, zz), rot=(R(-8), R(sx * 22), 0), seg=5, smooth=False)
    hinges(a, c, "IronNight", xs, L=0.6, r=0.11)
    return dict(c=c, base_key="ObsidianDark", lid_main="ObsidianDark", rarity="Limited", title="Limited",
                doc="Coffre d'**obsidienne** noire brillante (`ObsidianDark`, matière Glass opaque, Reflectance 0,25), "
                    "**fer noirci** (`IronNight` : socle débordant, bandes, cornières, fleurons, chevrons d'éclats sur la "
                    "caisse et le couvercle, nervures, poignées), **liserés violets** (`Violet`, Neon, teinte animée : "
                    "`MET_ColorCycle = \"Limited\"`), **cristal** central et **cimier de 3 cristaux** + 2 cristaux sur les "
                    "joues (`Amethyst`, Neon).")


SPECS = [("Common", b_common), ("Rare", b_rare), ("Epic", b_epic), ("Legendary", b_legendary), ("Mythic", b_mythic),
         ("Divine", b_divine), ("Limited", b_limited)]
BUDGET = {"Common": 3000, "Rare": 3000, "Epic": 3000, "Legendary": 3000, "Mythic": 3000, "Divine": 4500, "Limited": 4500}


# =========================================================================================================
def recenter(a, info):
    c = info["c"]
    mn = Vector((1e9, 1e9, 1e9))
    mx = -mn
    for b in a.bms.values():
        for v in b.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i])
                mx[i] = max(mx[i], v.co[i])
    d = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, 0.0))
    for b in a.bms.values():
        for v in b.verts:
            v.co += d
    c.markers = {k: (tuple(Vector(p) + d), look) for k, (p, look) in c.markers.items()}
    c.shift = d
    cols = V.Cols()
    hw = max(c.W / 2 + 0.12, c.foot[0] / 2)
    hd = max(c.D / 2 + 0.12, c.foot[1] / 2)
    top = c.zb + c.k * c.Rr + 0.1
    cols.add("Body", (-hw + d.x, -hd + d.y, 0.0), (hw + d.x, hd + d.y, top))
    info["cols"] = cols


def make_builder(fn, store):
    def builder(a):
        info = fn(a)
        a.group = None
        recenter(a, info)
        store.update(info)
        return info
    return builder


# =========================================================================================================
# Controle d'ouverture : le couvercle balaye 0 -> 115,5 deg, rien ne doit traverser les pieces fixes
def tris_world(objs, M=None):
    verts, polys, cents = [], [], []
    for o in objs:
        mw = (M @ o.matrix_world) if M is not None else o.matrix_world
        base = len(verts)
        vs = [mw @ v.co for v in o.data.vertices]
        verts += vs
        for p in o.data.polygons:
            idx = [base + i for i in p.vertices]
            polys.append(idx)
            cents.append(sum((verts[i] for i in idx), Vector()) / len(idx))
    return verts, polys, cents


def lid_sweep(b):
    c = b["store"]["c"]
    lid_objs = [o for o in b["objs"] if "_Lid_" in o.name]
    fixed = [o for o in b["objs"] if "_Lid_" not in o.name]
    fv, fp, fc = tris_world(fixed)
    tf = BVHTree.FromPolygons(fv, fp)
    h = Vector(c.markers["LidHinge"][0]) * U

    def d_axis(p):
        return math.hypot(p.y - h.y, p.z - h.z) / U
    out = []
    for ang in SWEEP:
        M = Matrix.Translation(h) @ Matrix.Rotation(R(ang), 4, "X") @ Matrix.Translation(-h)
        lv, lp, lc = tris_world(lid_objs, M)
        tl = BVHTree.FromPolygons(lv, lp)
        pairs = tl.overlap(tf)
        bad = 0
        worst = 0.0
        for il, jf in pairs:
            # contact admis : l'une des deux faces est a la charniere (noeuds, pattes, dessous du couvercle sur l'axe)
            near = min(d_axis(lc[il]), d_axis(fc[jf]), min(d_axis(lv[i]) for i in lp[il]))
            if near > AXIS_TOL:
                bad += 1
                worst = max(worst, d_axis(lc[il]))
        out.append(dict(angle=ang, contacts=len(pairs), outside_axis=bad, farthest=round(worst, 2)))
    # point le plus bas du couvercle grand ouvert (au-dessus du sol ?)
    M = Matrix.Translation(h) @ Matrix.Rotation(R(SWEEP[-1]), 4, "X") @ Matrix.Translation(-h)
    lv, _, _ = tris_world(lid_objs, M)
    low = min(v.z for v in lv) / U
    back = min(v.y for v in lv) / U
    return out, round(low, 2), round(back, 2)


# =========================================================================================================
# Rendus
def preview(objs, rarity=None):
    S.preview_materials(root, objs)
    for o in objs:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k == "Light":
            if rarity:
                o.data.materials[0] = V.simple_mat(f"M_Glow_{rarity}", RARITY_HEX[rarity], 0.3, emit=4.0)
            else:
                o.data.materials[0] = V.simple_mat("M_Glow_rest", GLOW_REST, 0.6)
        elif k in K.PALETTE and K.PALETTE[k][1] == "Neon":
            o.data.materials[0] = V.simple_mat(f"M_{k}_neon", K.PALETTE[k][0], 0.3, emit=2.5)
        elif k in K.PALETTE and K.PALETTE[k][1] == "Glass":
            m = V.simple_mat(f"M_{k}_gloss", K.PALETTE[k][0], 0.08)
            bb = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            try:
                bb.inputs["Coat Weight"].default_value = 0.6
            except Exception:
                pass
            o.data.materials[0] = m


def copies(b, coll, loc, angle=0.0, rarity=None):
    out = []
    c = b["store"]["c"]
    h = Vector(c.markers["LidHinge"][0]) * U
    Mopen = Matrix.Translation(h) @ Matrix.Rotation(R(angle), 4, "X") @ Matrix.Translation(-h)
    M = Matrix.Translation(Vector(loc) * U)
    for o in b["objs"]:
        cp = o.copy()
        cp.data = o.data.copy() if (rarity and o.name.endswith("_Light")) else o.data
        coll.objects.link(cp)
        cp.matrix_world = (M @ Mopen @ o.matrix_world) if "_Lid_" in o.name else (M @ o.matrix_world)
        cp.hide_render = False
        if rarity and o.name.endswith("_Light"):
            cp.data.materials[0] = V.simple_mat(f"M_Glow_{rarity}", RARITY_HEX[rarity], 0.3, emit=4.0)
        out.append(cp)
    return out


def label(coll, text, x, y):
    cu = bpy.data.curves.new("Lbl_" + text, "FONT")
    cu.body = text
    cu.size = 0.75 * U
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("Tag_" + text, cu)
    ob.location = (x * U, y * U, 0.02 * U)
    ob.rotation_euler = (0.0, 0.0, math.pi)       # lisible depuis +Y (camera devant les facades)
    ob.data.materials.append(V.simple_mat("M_Label", "2A2D33", 0.8))
    coll.objects.link(ob)
    return ob


def row(sc, built, out, angle, lit, res, title_y=3.3):
    """Rangee : avatar de 5 studs puis les 7 coffres. Vue de +Y, +X est a GAUCHE de l'image : la rangee part vers -X
    pour se lire de gauche a droite (avatar, Commun ... Limited)."""
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Row")
    sc.collection.children.link(coll)
    made = []
    x = 0.0
    made += V.person(coll, x, 0.0)
    x -= 2.0
    for b in built:
        W = b["bbox"][1].x - b["bbox"][0].x
        made += copies(b, coll, (x - W / 2, 0.0, 0.0), angle, rarity=b["store"]["rarity"] if lit else None)
        made.append(label(coll, b["store"]["title"], x - W / 2, title_y))
        x -= W + 1.3
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, 40)
    x0, x1 = x + 0.5, 1.6
    c = Vector(((x0 + x1) / 2, 0.0, 2.6)) * U
    cam_d = bpy.data.cameras.new("RowCam")
    cam_d.lens = 50
    fov_h = 2 * math.atan(18 / 50)
    d = Vector((0.18, 1.0, 0.36)).normalized()
    dist = ((x1 - x0) / 2 * 1.04 * U) / math.tan(fov_h / 2) + 3.0 * U
    cam = bpy.data.objects.new("RowCam", cam_d)
    cam.location = c + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    K.render_to(sc, out)
    for o in made:
        bpy.data.objects.remove(o)
    bpy.data.collections.remove(coll)


def ffmpeg():
    p = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
    return p if os.path.exists(p) else None


def render(sc, built, mdir):
    for b in built:
        preview(b["objs"])
    tmp = os.path.join(mdir, "_tmp")
    os.makedirs(tmp, exist_ok=True)
    closed = os.path.join(tmp, "row_closed.png")
    opened = os.path.join(tmp, "row_open.png")
    row(sc, built, closed, 0.0, False, (2400, 620))
    row(sc, built, opened, LID_OPEN_DEG, True, (2400, 620))
    sheet = os.path.join(root, "docs", "reports", f"coffres-rarete-planche-{DATE}.png")
    outs = []
    ff = ffmpeg()
    if ff:
        subprocess.run([ff, "-y", "-loglevel", "error", "-i", closed, "-i", opened, "-filter_complex", "vstack=inputs=2", sheet],
                       check=True)
        outs.append(f"docs/reports/coffres-rarete-planche-{DATE}.png")
        ref = os.path.join(root, "assets", "references", "coffres-rarete-2026-12-11", "vue1.png")
        cmp_ = os.path.join(mdir, "compare_ref.png")
        subprocess.run([ff, "-y", "-loglevel", "error", "-i", ref, "-i", closed, "-filter_complex",
                        "[0:v]crop=1060:160:110:120,scale=2400:-2[r];[r][1:v]vstack=inputs=2", cmp_], check=True)
        outs.append(f"assets/models/{CAT}/compare_ref.png")
        for p in (closed, opened):
            os.remove(p)
        os.rmdir(tmp)
    else:
        print("WARN ffmpeg absent : rangees laissees dans assets/models/rarity_chests/_tmp", flush=True)
    print(f"SHEET {outs}", flush=True)
    return outs


# =========================================================================================================
# Script de finition Studio (genere)
def cf_marker(p, look):
    q = V.rb(p)
    if look is None:
        return f"CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])})"
    d = V.rb(look)
    return (f"CFrame.lookAt(Vector3.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}), "
            f"Vector3.new({V.num(q[0] + d[0])}, {V.num(q[1] + d[1])}, {V.num(q[2] + d[2])}))")


def write_finish(path, models):
    L = ["--!strict",
         f"-- {os.path.basename(path)} : GÉNÉRÉ par tools/blender/model_rarity_chests.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Les 7 coffres par rareté (peau du coffre acheté, DEC-160 point 6), même contrat que finish_chests_studio.luau.",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :",
         f"--   0. créer le dossier ReplicatedStorage.MET_Assets.{FOLDER} s'il n'existe pas ;",
         "--   1. envoi Open Cloud (un envoi par FBX), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :"]
    for m in models:
        x, y, z = m["size"]
        L.append(f"--      FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
                 f"z = {V.num(z, 2)}, parts = {m['parts']} }}")
    L += [f"--   2. sélectionner les Models rangés dans ReplicatedStorage.MET_Assets.{FOLDER} et coller ce fichier dans la",
          "--      barre de commande.",
          "-- Pour chaque coffre : MeshParts ancrées, sans collision ; couleur, matière et Reflectance des clés du lot (EXTRA,",
          "-- absentes de la copie Studio d'ApplyPalette) ; SurfaceAppearance (images DÉJÀ envoyées) sur WoodLight ; pièces",
          "-- renommées ; PrimaryPart `Base` (pivot inchangé : au sol, au centre, façade vers -Z) ; Attachment `Hinge` sous",
          "-- `Base` (charnière, axe X, angle positif = ouverture) ; Model `Lid` (pivot sur la charnière) ; `Glow` en Neon",
          "-- éteint + PointLight `LidLight` (Brightness 0, MET_OpenBrightness et Range par rareté) ; attribut MET_ColorCycle",
          "-- sur Prism (Divine) et Violet (Limited) ; Part invisible `Markers` (LidHinge, GlowCenter, BeamOrigin) ; dossier",
          "-- `Colliders`. Le Model prend le nom de sa rareté (Common … Limited), comme ArenaScene.Chest le cherche ;",
          "-- nom d'origine dans `MET_AssetName`. Ne refait rien sur un coffre déjà fini. Annulable (Ctrl+Z).",
          "-- Statut : généré, NON exécuté.",
          "local Selection = game:GetService(\"Selection\")",
          "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
          "",
          "local RENAME_TO_RARITY = true",
          f"local GLOW_REST = Color3.fromHex(\"{GLOW_REST}\")",
          f"local LID_OPEN_DEG = {LID_OPEN_DEG}",
          "",
          "local MAPS: { [string]: { string } } = {"]
    for k, (tex, tile, ids) in V.TEX.items():
        if k == "WoodLight":
            L.append(f"\t{k} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {tex}, 1 image = {tile} m")
    L += ["}",
          "type Extra = { color: string, material: Enum.Material, reflectance: number }",
          "local EXTRA: { [string]: Extra } = {"]
    for k in KEYS:
        hx, mat = K.PALETTE[k][0], K.PALETTE[k][1]
        L.append(f"\t{k} = {{ color = \"{hx}\", material = Enum.Material.{mat}, reflectance = {REFLECT.get(k, 0)} }},")
    L += ["}",
          "local CYCLE: { [string]: string } = {"]
    L += [f"\t{k} = \"{v}\"," for k, v in CYCLE.items()]
    L += ["}",
          "",
          "type Box = { name: string, cf: CFrame, size: Vector3 }",
          "type Spec = { rarity: string, baseKey: string, lidKey: string, bright: number, range: number, hinge: CFrame, "
          "markers: { [string]: CFrame }, colliders: { Box } }",
          "local SPECS: { [string]: Spec } = {"]
    for m in models:
        L.append(f"\t{m['name']} = {{")
        L.append(f"\t\trarity = \"{m['rarity']}\",")
        L.append(f"\t\tbaseKey = \"{m['base_key']}\",")
        L.append(f"\t\tlidKey = \"{m['lid_main']}\",")
        L.append(f"\t\tbright = {LIDLIGHT[m['rarity']][0]},")
        L.append(f"\t\trange = {LIDLIGHT[m['rarity']][1]},")
        hp, _ = m["markers"]["LidHinge"]
        L.append(f"\t\thinge = {cf_marker(hp, None)},")
        L.append("\t\tmarkers = {")
        for nm in ("LidHinge", "GlowCenter", "BeamOrigin"):
            p, look = m["markers"][nm]
            L.append(f"\t\t\t{nm} = {cf_marker(p, look)},")
        L.append("\t\t},")
        L.append("\t\tcolliders = {")
        for name, cfv, s, truss in m["cols"].luau():
            L.append(f"\t\t\t{{ name = \"{name}\", cf = CFrame.new({cfv}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}) }},")
        L.append("\t\t},")
        L.append("\t},")
    L += ["}",
          "",
          "local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part",
          "\tlocal p = Instance.new(\"Part\")",
          "\tp.Name = name",
          "\tp.Anchored = true",
          "\tp.CanCollide = collide",
          "\tp.CanQuery = collide",
          "\tp.CanTouch = false",
          "\tp.CastShadow = false",
          "\tp.Transparency = 1",
          "\tp.Size = size",
          "\tp.CFrame = cf",
          "\treturn p",
          "end",
          "",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition des coffres de rareté\")",
          "local done = 0",
          "for _, root in Selection:Get() do",
          "\tif not root:IsA(\"Model\") then",
          "\t\twarn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal model = root :: Model",
          "\tlocal stored = model:GetAttribute(\"MET_AssetName\")",
          "\tlocal assetName = if typeof(stored) == \"string\" then stored else model.Name",
          "\tlocal spec = SPECS[assetName]",
          "\tif spec == nil then",
          "\t\twarn(`[MET] Ignoré (coffre inconnu) : {model:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tif model:FindFirstChild(\"Markers\") then",
          "\t\twarn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal pivot = model:GetPivot()",
          "\tlocal meshes: { MeshPart } = {}",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"MeshPart\") then",
          "\t\t\ttable.insert(meshes, d)",
          "\t\tend",
          "\tend",
          "\tlocal base: MeshPart? = nil",
          "\tlocal lidMain: MeshPart? = nil",
          "\tlocal glow: MeshPart? = nil",
          "\tlocal lidParts: { MeshPart } = {}",
          "\tlocal maps = 0",
          "\tfor _, part in meshes do",
          "\t\tlocal group, key = string.match(part.Name, \"_(%a+)_(%a+)$\")",
          "\t\tpart.Anchored = true",
          "\t\tpart.CanCollide = false",
          "\t\tpart.CanTouch = false",
          "\t\tpart.CanQuery = false",
          "\t\tif group == nil or key == nil then",
          "\t\t\twarn(`[MET] Pièce sans groupe ni clé : {part:GetFullName()}`)",
          "\t\t\tcontinue",
          "\t\tend",
          "\t\tpart:SetAttribute(\"MET_Group\", group)",
          "\t\tpart:SetAttribute(\"MET_Key\", key)",
          "\t\tlocal extra = EXTRA[key]",
          "\t\tif extra then",
          "\t\t\tpart.Color = Color3.fromHex(extra.color)",
          "\t\t\tpart.Material = extra.material",
          "\t\t\tpart.Reflectance = extra.reflectance",
          "\t\t\tif extra.material == Enum.Material.Neon then",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\tend",
          "\t\tend",
          "\t\tlocal cycle = CYCLE[key]",
          "\t\tif cycle then",
          "\t\t\tpart:SetAttribute(\"MET_ColorCycle\", cycle)",
          "\t\tend",
          "\t\tlocal ids = MAPS[key]",
          "\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
          "\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\tsa.ColorMap = ids[1]",
          "\t\t\t\tsa.NormalMap = ids[2]",
          "\t\t\t\tsa.RoughnessMap = ids[3]",
          "\t\t\t\tsa.Parent = part",
          "\t\t\tend)",
          "\t\t\tif ok then",
          "\t\t\t\tmaps += 1",
          "\t\t\telse",
          "\t\t\t\twarn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)",
          "\t\t\tend",
          "\t\tend",
          "\t\tif group == \"Glow\" then",
          "\t\t\tpart.Name = \"Glow\"",
          "\t\t\tpart.Material = Enum.Material.Neon",
          "\t\t\tpart.Color = GLOW_REST",
          "\t\t\tpart.CastShadow = false",
          "\t\t\tglow = part",
          "\t\telseif group == \"Base\" and key == spec.baseKey then",
          "\t\t\tpart.Name = \"Base\"",
          "\t\t\tbase = part",
          "\t\telseif group == \"Lid\" then",
          "\t\t\tpart.Name = \"Lid\" .. key",
          "\t\t\ttable.insert(lidParts, part)",
          "\t\t\tif key == spec.lidKey then",
          "\t\t\t\tlidMain = part",
          "\t\t\tend",
          "\t\telse",
          "\t\t\tpart.Name = group .. key",
          "\t\tend",
          "\tend",
          "\tif base == nil or lidMain == nil or glow == nil then",
          "\t\twarn(`[MET] {assetName} : Base, couvercle ou Glow introuvable, coffre non fini`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal basePart = base :: MeshPart",
          "\tlocal lidPart = lidMain :: MeshPart",
          "\tlocal glowPart = glow :: MeshPart",
          "\tmodel.PrimaryPart = basePart",
          "\tbasePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)",
          "\tlocal hingeWorld = pivot * spec.hinge",
          "\tlocal hinge = Instance.new(\"Attachment\")",
          "\thinge.Name = \"Hinge\"",
          "\thinge.Parent = basePart",
          "\thinge.WorldCFrame = hingeWorld",
          "\tlocal lid = Instance.new(\"Model\")",
          "\tlid.Name = \"Lid\"",
          "\tfor _, p in lidParts do",
          "\t\tp.Parent = lid",
          "\tend",
          "\tlid.PrimaryPart = lidPart",
          "\tlidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)",
          "\tlid.Parent = model",
          "\tlocal light = Instance.new(\"PointLight\")",
          "\tlight.Name = \"LidLight\"",
          "\tlight.Brightness = 0",
          "\tlight.Range = spec.range",
          "\tlight.Shadows = false",
          "\tlight:SetAttribute(\"MET_OpenBrightness\", spec.bright)",
          "\tlight.Parent = glowPart",
          "\tlocal folder = Instance.new(\"Folder\")",
          "\tfolder.Name = \"Colliders\"",
          "\tfor _, b in spec.colliders do",
          "\t\tinvisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder",
          "\tend",
          "\tfolder.Parent = model",
          "\tlocal host = invisiblePart(\"Markers\", pivot, Vector3.new(0.2, 0.2, 0.2), false)",
          "\tlocal nMarkers = 0",
          "\tfor nm, cf in spec.markers do",
          "\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\tatt.Name = nm",
          "\t\tatt.CFrame = cf",
          "\t\tatt.Parent = host",
          "\t\tnMarkers += 1",
          "\tend",
          "\thost.Parent = model",
          "\tmodel:SetAttribute(\"ChestRarity\", spec.rarity)",
          "\tmodel:SetAttribute(\"MET_AssetName\", assetName)",
          "\tmodel:SetAttribute(\"LidOpenDeg\", LID_OPEN_DEG)",
          "\tif RENAME_TO_RARITY then",
          "\t\tlocal parent = model.Parent",
          "\t\tif parent and parent:FindFirstChild(spec.rarity) == nil then",
          "\t\t\tmodel.Name = spec.rarity",
          "\t\telse",
          "\t\t\twarn(`[MET] {assetName} : un « {spec.rarity} » existe déjà dans {if parent then parent:GetFullName() else \"?\"}, nom gardé`)",
          "\t\tend",
          "\tend",
          "\tdone += 1",
          "\tprint(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), "
          "{#spec.colliders} Part(s) de collision, {nMarkers} repères`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Coffres de rareté : {done} modèle(s) finis`)"]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
# Fiche d'import
def write_fiche(path, models, renders, blend_rel):
    fr = V.fr
    L = [f"# Import — Coffres par rareté (peau du coffre acheté, DEC-160 point 6) — {DATE}", "",
         "Statut : **généré, exporté, FBX relu** (exécuté localement dans Blender 5.3). **Rien n'est envoyé sur Roblox "
         "ni importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).", "",
         "Commande : Studio Director, 2026-12-11. Référence de **style** : les 3 vues générées par le créateur "
         "(`assets/references/coffres-rarete-2026-12-11/vue1.png`, `vue2.png`, `vue3.png`) ; modèles faits de zéro dans "
         "Blender (aucun maillage de la référence repris), aucun texte, logo ni marque (DEC-050). Contrat identique aux "
         "coffres de `tools/blender/model_chests.py` (lu par `ArenaScene.rig`).", "",
         "## Fichiers", "",
         "- Script : `tools/blender/model_rarity_chests.py` (régénérable, rien à la main) : "
         "`blender --background --factory-startup --python tools/blender/model_rarity_chests.py -- . [--no-render]`",
         f"- Source : `{blend_rel}`"]
    for m in models:
        L.append(f"- Export : `{m['fbx']}` ({m['fbx_kb']} Ko) → `{m['name']}`")
    for r in renders:
        L.append(f"- Image : `{r}`")
    L += ["- Finition Studio : `tools/blender/finish_rarity_chests_studio.luau` (généré, non exécuté)",
          "- Nouvelles clés de palette (`tools/blender/met_kit.py`, `PALETTE`) : " + ", ".join(f"`{k}`" for k in KEYS) + ".",
          "", "## Synthèse (mesurée sur les FBX relus)", "",
          "| Modèle | Rareté | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Ouverture 0 → "
          f"{SWEEP[-1]:.1f}° |".replace(".", ","),
          "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        sw = "rien ne traverse" if m["sweep_ok"] else "**contact à revoir**"
        L.append(f"| `{m['name']}` | {m['title']} | {fr(x)} × {fr(y)} × {fr(z)} | {m['rr']['triangles']} / {BUDGET[m['rarity']]} | "
                 f"{len(m['rr']['parts'])} | {sw} |")
    L += ["", f"**7 coffres** : {sum(m['rr']['triangles'] for m in models)} triangles en tout ; hauteur de "
          f"{fr(min(m['rr']['size_studio'][1] for m in models))} à {fr(max(m['rr']['size_studio'][1] for m in models))} "
          "studs (avatar : 5 studs) ; les coffres actuels de l'arène font 4,0 à 5,4 studs de haut : le Divin (ailes) et le Limited (cimier) les dépassent, le Divin fait 8,4 studs de large avec ses ailes (cadrage de la caméra à vérifier).",
          "", "## Contrôle de l'ouverture (fait dans Blender)", "",
          f"Le couvercle est tourné autour de la charnière aux angles {', '.join(fr(a, 1) for a in SWEEP)}° "
          f"({LID_OPEN_DEG}° de `ChestArenaMotion.LidOpenDeg` × 1,0999, dépassement maximal de l'`OutBack` de "
          "`ChestArenaRules.TrunkPose` ; 2,5° et 5° = tremblements) et testé contre toutes les pièces fixes (caisse, "
          f"socle, ferrures, lueur) par arbres BVH. Contacts admis : quand l'une des deux faces est à moins de "
          f"{fr(AXIS_TOL)} stud de l'axe (nœuds et pattes de charnière, dessous du couvercle posé sur l'axe : ils se "
          "touchent par construction).", "",
          "| Coffre | Contacts hors de l'axe (tous angles) | Point le plus bas du couvercle ouvert (z, studs) | Recul maximal (y, studs) |",
          "|---|---|---|---|"]
    for m in models:
        n = sum(s["outside_axis"] for s in m["sweep"])
        L.append(f"| {m['title']} | {n} | {fr(m['sweep_low'])} | {fr(m['sweep_back'])} |")
    for m in models:
        rr = m["rr"]
        cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
        cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
        L += ["", f"## `{m['name']}` — {m['title']}", "",
              "| Mesure (FBX relu) | Valeur |", "|---|---|",
              f"| Triangles | **{rr['triangles']}** (budget {BUDGET[m['rarity']]}) |",
              f"| MeshParts | {len(rr['parts'])} |",
              f"| Size dans Studio (X × Y × Z) | **{fr(rr['size_studio'][0])} × {fr(rr['size_studio'][1])} × {fr(rr['size_studio'][2])} "
              f"studs** ({fr(rr['size_studio'][0] * U)} × {fr(rr['size_studio'][1] * U)} × {fr(rr['size_studio'][2] * U)} m) |",
              f"| Centre de la boîte (X ; Y Blender, studs) | {fr(cx, 3)} ; {fr(cy, 3)} |",
              f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} |",
              "", "| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |", "|---|---|---|---|---|"]
        for pn in sorted(rr["parts"]):
            grp, key = pn.rsplit("_", 2)[-2:]
            hx, mat = K.PALETTE[key][0], K.PALETTE[key][1]
            if grp == "Glow":
                after, mat, hx = "`Glow` (+ PointLight `LidLight`)", "Neon", GLOW_REST + " au repos"
            elif grp == "Base" and key == m["base_key"]:
                after = "`Base` (PrimaryPart, Attachment `Hinge`)"
            elif grp == "Lid":
                after = f"`Lid.Lid{key}`" + (" (PrimaryPart du couvercle)" if key == m["lid_main"] else "")
            else:
                after = f"`{grp}{key}`"
            extra = []
            if key == "WoodLight":
                extra.append("SurfaceAppearance `rough_wood`")
            if key in REFLECT:
                extra.append(f"Reflectance {fr(REFLECT[key])}")
            if key in CYCLE:
                extra.append(f"`MET_ColorCycle = \"{CYCLE[key]}\"`")
            L.append(f"| `{pn}` | {rr['parts'][pn]} | {mat}{(' + ' + ', '.join(extra)) if extra else ''} | #{hx} | {after} |")
        L += ["", m["doc"], "",
              "Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :", "",
              "| Repère | Position (x ; y ; z) | Orientation |", "|---|---|---|"]
        for nm in ("LidHinge", "GlowCenter", "BeamOrigin"):
            p, look = m["markers"][nm]
            o = "axes du modèle (rotation autour de X)" if nm == "LidHinge" else ("—" if look is None else
                                                                                 "LookVector " + V.frv(V.rb(look), 0))
            L.append(f"| `{nm}` | {V.frv(V.rb(p))} | {o} |")
        L += ["", f"LidLight : `MET_OpenBrightness` = {LIDLIGHT[m['rarity']][0]}, Range = {LIDLIGHT[m['rarity']][1]}. "
              "Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé)."]
    L += ["", "## Contrat pour le code (Lead Luau)", "",
          f"- Rangement : `ReplicatedStorage.MET_Assets.{FOLDER}.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>` : "
          "`FinishImport` range `MET_ChestRarity_<Rareté>_A`, puis la finition **renomme le Model en sa rareté** "
          "(attribut `MET_AssetName` = nom d'origine, `ChestRarity`, `LidOpenDeg` = 105).",
          f"- **Dossier distinct** des coffres actuels de l'arène (`MET_Assets.ChestArena.Chests`) : rien n'est remplacé. "
          f"Pour s'en servir, le Lead fait pointer `ArenaScene.Chest` vers `MET_Assets.{FOLDER}` avec la rareté **achetée** "
          "(DEC-160 point 6) ; mêmes noms (`Hinge`, `Lid`, `Glow`, `LidLight`, `MET_OpenBrightness`, `MET_ColorCycle`, "
          "`GlowCenter`) : aucun autre changement de code attendu.",
          "- `PrimaryPart` = `Base` ; pivot au sol, au centre, façade (serrure) vers −Z.",
          "- `Hinge` : Attachment sous `Base`, sur l'axe des charnières ; `CFrame.Angles(angle, 0, 0)`, angle **positif** = "
          "le bord avant se lève (vérifié dans Blender : planche, rangée du bas à 105°).",
          "- `Lid` : Model (pièces `Lid<Clé>`), PrimaryPart = coque principale, pivot sur la charnière. Les ailes et cornes "
          "(Divin), cornes et chevrons (Mythique), cimier (Limited) sont dans `Lid` : ils partent avec le couvercle.",
          "- `Glow` : lit lumineux + fente de 0,07 stud sous le couvercle ; Neon éteint au repos.",
          "", "## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)", "",
          f"1. Créer `ReplicatedStorage.MET_Assets.{FOLDER}` (FinishImport ne crée pas le dossier).",
          "2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, 7 envois), `insert_asset` dans "
          "`Workspace.MET_ImportStaging`. **Aucune image nouvelle** (SurfaceAppearance `rough_wood` déjà envoyée).",
          "3. `FinishImport` (contrôle ± 2 %) :"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        L.append(f"   - `FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
                 f"z = {V.num(z, 2)}, parts = {len(m['rr']['parts'])} }}`")
    L += ["4. Sélectionner les 7 Models, coller `tools/blender/finish_rarity_chests_studio.luau` ; sortie attendue : une "
          "ligne `[MET] MET_ChestRarity_<Rareté>_A -> <Rareté> : n MeshParts, …, 1 Part(s) de collision, 3 repères` par "
          "coffre, puis `7 modèle(s) finis`.",
          "5. ApplyPalette peut signaler « clé inconnue » pour les 14 nouvelles clés (sa copie Studio n'est pas régénérée) : "
          "sans conséquence, la finition pose couleur, matière et Reflectance (table `EXTRA`).",
          "6. Contrôle : ouvrir un coffre de chaque rareté dans l'arène (après branchement par le Lead) : le couvercle "
          "bascule vers l'arrière sur sa charnière, rien ne traverse, la fente prend la couleur.",
          "7. Captures en qualité **haute et basse**, éclairage Realistic, à côté d'un avatar ; image "
          f"`docs/reports/import-coffres-rarete-studio-{DATE}.jpg`.", "",
          "## Écarts avec la référence et limites", "",
          "- **Irisation** (nacre du Divin, reflets caméléon de Limited) : impossible sans texture ; rendue par la matière "
          "Glass opaque + Reflectance, et par les pièces Neon à teinte animée (`Prism`, `Violet`). À juger dans Studio.",
          "- **Ornements gravés** (volutes en relief, gravures des panneaux d'or, filigranes) : remplacés par des plaques "
          "simples (fleurons, chevrons, plumes) et des joints de panneaux ; pas de sculpture fine ni de carte de normales.",
          "- **Bois peint** du Commun : couleur unie sur matière Wood (pas de texture peinte usée).",
          "- La planche est un rendu Blender (EEVEE) ; les matières Glass, Metal et Neon de Roblox rendront différemment, "
          "surtout en qualité basse : captures Studio obligatoires (point 7).",
          "- Rien n'est importé : orientation, sens d'ouverture et tailles restent à confirmer dans Studio."]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
def main():
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_rarity_chests")
    sc.collection.children.link(top)
    built = []
    for rarity, fn in SPECS:
        name = f"{PFX}{rarity}_A"
        store = {}
        b = V.make(name, make_builder(fn, store), top)
        b["store"] = store
        b["file"] = f"chest_{rarity.lower()}_a"
        mn, mx = V.bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        sw, low, back = lid_sweep(b)
        b["sweep"], b["sweep_low"], b["sweep_back"] = sw, low, back
        print(f"BUILT {name} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
              f"{mx.y - mn.y:.2f})", flush=True)
        for s in sw:
            if s["outside_axis"]:
                print(f"  SWEEP {name} angle={s['angle']} contacts={s['contacts']} hors_axe={s['outside_axis']} "
                      f"dist_max={s['farthest']}", flush=True)
        print(f"  SWEEP {name} hors_axe_total={sum(s['outside_axis'] for s in sw)} bas_ouvert={low} recul={back}", flush=True)
        built.append(b)
    mdir = os.path.join(root, "assets", "models", CAT)
    os.makedirs(mdir, exist_ok=True)
    for b in built:
        b["fbx_rel"] = f"assets/models/{CAT}/{b['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(root, b["fbx_rel"]))
    renders = render(sc, built, mdir) if DO_RENDER else []
    blend_rel = f"assets/blender/{CAT}/{CAT}.blend"
    V.save_blend(os.path.join(root, blend_rel))
    models, oks = [], []
    for b in built:
        st = b["store"]
        rr = V.reread(os.path.join(root, b["fbx_rel"]))
        cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
        cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
        n = len(rr["parts"])
        sweep_ok = all(s["outside_axis"] == 0 for s in b["sweep"]) and b["sweep_low"] > 0.0
        ok = (rr["triangles"] == b["tris"] and rr["triangles"] <= BUDGET[st["rarity"]] and not rr["below_ground"]
              and 4 <= n <= 8 and abs(cx) < 0.01 and abs(cy) < 0.01 and sweep_ok)
        print(f"FBX_REREAD {b['name']} tris={rr['triangles']} parts={n} size_studio={rr['size_studio']} centre=({cx:.3f}, {cy:.3f}) "
              f"below={rr['below_ground']} sweep_ok={sweep_ok} ok={ok}", flush=True)
        oks.append(ok)
        c = st["c"]
        models.append(dict(name=b["name"], rarity=st["rarity"], title=st["title"], fbx=b["fbx_rel"],
                           fbx_kb=os.path.getsize(os.path.join(root, b["fbx_rel"])) // 1024, rr=rr, size=rr["size_studio"],
                           parts=n, cols=st["cols"], markers=c.markers, base_key=st["base_key"], lid_main=st["lid_main"],
                           doc=st["doc"], sweep=b["sweep"], sweep_low=b["sweep_low"], sweep_back=b["sweep_back"],
                           sweep_ok=sweep_ok))
        with open(os.path.join(mdir, f"{b['file']}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=b["name"], rarity=st["rarity"], triangles=rr["triangles"], parts=rr["parts"],
                           size_studio=rr["size_studio"],
                           markers={k: [round(v, 3) for v in V.rb(p)] for k, (p, _) in c.markers.items()},
                           colliders=[x["name"] for x in st["cols"]], date=DATE), f, indent=1, ensure_ascii=False)
    with open(os.path.join(mdir, "rarity_chests_summary.json"), "w", encoding="utf-8") as f:
        json.dump({m["name"]: dict(rarity=m["rarity"], tris=m["rr"]["triangles"], parts=m["parts"], size=m["size"],
                                   kb=m["fbx_kb"], ok=o) for m, o in zip(models, oks)}, f, indent=1, ensure_ascii=False)
    with open(os.path.join(mdir, "lid_sweep.json"), "w", encoding="utf-8") as f:
        json.dump({m["name"]: dict(angles=m["sweep"], lowest_open_z=m["sweep_low"], farthest_back_y=m["sweep_back"])
                   for m in models}, f, indent=1, ensure_ascii=False)
    write_finish(os.path.join(root, "tools", "blender", "finish_rarity_chests_studio.luau"), models)
    write_fiche(os.path.join(root, "docs", "reports", f"import-coffres-rarete-{DATE}.md"), models, renders, blend_rel)
    print(f"RARITY_CHESTS_DONE ok={all(oks)} tris={sum(m['rr']['triangles'] for m in models)} renders={len(renders)}", flush=True)


main()
