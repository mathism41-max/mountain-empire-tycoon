# model_chest_station.py : LE COFFRE DE LA STATION (un seul coffre pour toutes les raretes, demande de Mathis du 17/12).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_chest_station.py -- <racine> [--no-render]
# Produit : assets/blender/rarity_chests/chest_station_a.blend, assets/models/rarity_chests/chest_station_a.fbx
#   (+ chest_station_a_parts.json, chest_station_lid_sweep.json), captures docs/reports/coffres-2026-12-16/coffre3d-*.jpg,
#   tools/blender/finish_chest_station_studio.luau, docs/reports/import-coffre-station-2026-12-17.md
#
# Remplace le coffre Commun de l'arene (planches vertes plates, « pas tres beau ») : coffre de bois brun chaud et de fer
# forge sombre, realiste stylise premium. Modelise de zero, aucun texte, logo ni marque (DEC-050) ; l'embleme du
# couvercle est une montagne a deux pics inventee pour le jeu.
#   Caisse : 4 rangees de planches biseautees (epaisseurs legerement inegales), socle et bandeau haut en bois sombre.
#   Fer : cornieres pleine hauteur rivetees, sabots d'angle du socle, 2 montants dans le prolongement des cerclages,
#         plaque de serrure en ecusson avec entree de cle, poignees laterales a anneau, 2 charnieres a l'arriere.
#   Couvercle : voute de 7 planches, joues de bois, 2 cerclages et 2 bordures rivetes, cornieres avant et arriere,
#         moraillon (plaque pendante a bouton) et medaillon a la montagne.
#
# Contrat (identique a MET_ChestRarity_Common_A, lu par ArenaScene.rig) : PrimaryPart `Base` (Base_WoodLight), Model
# `Lid` (pivot sur la charniere), Attachment `Hinge` (axe X, angle positif = ouverture), piece `Glow` (Neon, couleur posee
# par le code) avec PointLight `LidLight`, Part `Markers` (LidHinge, GlowCenter, BeamOrigin), dossier `Colliders` (Body).
# Une MeshPart par (groupe, cle) : <Modele>_<Groupe>_<Cle>. 1 stud = 0,28 m ; facade (serrure) cote +Y Blender = -Z
# Roblox ; pivot au sol, au centre de l'emprise.
# Controle d'ouverture : couvercle tourne de 0 a 115,5 deg autour de la charniere, teste contre les pieces fixes (BVH).
import bpy, sys, os, math, json, subprocess
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

# Laiton patine : accents du couvercle (embleme, entree de cle, bouton). Cle ajoutee a l'execution seulement (absente de la
# copie Studio d'ApplyPalette : couleur et matiere posees par la finition, table EXTRA).
K.PALETTE.setdefault("Brass", ("B08840", "Metal", 0.35, 1.0, False, "laiton patine : embleme et serrure du coffre de la station"))
WOOD_TINT = "E8A86A"               # teinte chaude posee sur la ColorMap rough_wood (SurfaceAppearance.Color)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "rarity_chests"
NAME = "MET_ChestStation_A"
FILE = "chest_station_a"
FOLDER = "RarityChests"
TARGET = "Common"                  # nom pris apres finition (place du coffre Commun actuel)
DATE = "2026-12-17"
BUDGET = 3000                      # meme budget que les coffres de rarete (objet heros vu en gros plan)
LID_OPEN_DEG = 105
OUTBACK_MAX = 1.0999
SWEEP = [2.5, 5.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0, 105.0, round(LID_OPEN_DEG * OUTBACK_MAX, 1)]
AXIS_TOL = 0.45
GAP = 0.07
RIM = 0.32
WALL = 0.22
GLOW_REST = "16171D"
LIDLIGHT = (1.0, 8)                # = Common actuel (MET_OpenBrightness, Range) ; le code multiplie par rarete
OLD_FBX = os.path.join(root, "assets", "models", CAT, "chest_common_a.fbx")
OUT_DIR = os.path.join(root, "docs", "reports", "coffres-2026-12-16")


# =========================================================================================================
# Outils de forme (voute du couvercle : demi-ellipse de rayon Rr en Y, k*Rr en Z, posee a z = zb)
def ell(Rr, k, zb, phi, off=0.0):
    p = Vector((Rr * math.cos(phi), k * Rr * math.sin(phi)))
    n = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
    n.normalize()
    q = p + n * off
    return (q.x, zb + q.y)


def ell_n(Rr, k, phi):
    v = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi)))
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


def plate(a, key, pts, o0, o1, M):
    """Polygone convexe 2D (repere local XY) extrude entre les decalages sortants o0 et o1, transforme par M."""
    vs = [Vector((x, y, -o0)) for x, y in pts] + [Vector((x, y, -o1)) for x, y in pts]
    vs = [tuple(M @ v) for v in vs]
    n = len(pts)
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return a.faces(key, vs, faces)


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
    """Point de la voute a l'abscisse curviligne s (0 = bord avant), decale de `off` vers l'exterieur."""
    if s <= 0.0:
        return Vector((x, c.Rr + off, c.zb + s))
    y, z = ell(c.Rr, c.k, c.zb, phi_at(c, s), off)
    return Vector((x, y, z))


def lid_plate(a, key, c, pts, o0, o1, s0, x0=0.0):
    """Plaque convexe 2D (x lateral, y le long de la voute) enroulee sur le couvercle, autour de l'abscisse s0."""
    vs = [tuple(wrap(c, x0 + x, s0 + y, o0)) for x, y in pts] + [tuple(wrap(c, x0 + x, s0 + y, o1)) for x, y in pts]
    n = len(pts)
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return a.faces(key, vs, faces)


def ngon(r, n, rot=0.0, sy=1.0):
    return [(r * math.cos(rot + 2 * math.pi * i / n), sy * r * math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]


def rivet(a, key, p, n, r=0.055, h=0.04):
    """Clou forge : tronc de pyramide a 4 pans, sans fond (10 triangles), pose sur une surface de normale n."""
    n = Vector(n).normalized()
    t = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))
    u = n.cross(t).normalized()
    w = n.cross(u)
    p = Vector(p)
    low = [p + (u * math.cos(R(45 + 90 * i)) + w * math.sin(R(45 + 90 * i))) * r - n * 0.01 for i in range(4)]
    top = [p + n * h + (u * math.cos(R(45 + 90 * i)) + w * math.sin(R(45 + 90 * i))) * r * 0.45 for i in range(4)]
    vs = [tuple(v) for v in low + top]
    faces = [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)] + [(4, 5, 6, 7)]
    a.faces(key, vs, faces)
    a.keep_normals.discard(key)


def ring(a, key, c, Rm, r, axis="X", segu=12, segv=4):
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
    return a.faces(key, vs, fs, smooth=True)


def strap(a, key, x0, x1, c, off0, off1, m=12, phi0=0.0, phi1=math.pi, grain=None):
    prof = [ell(c.Rr, c.k, c.zb, phi0 + (phi1 - phi0) * i / m, off1) for i in range(m + 1)]
    prof += [ell(c.Rr, c.k, c.zb, phi1 - (phi1 - phi0) * i / m, off0) for i in range(m + 1)]
    vs = a.prism_x(key, prof, x0, x1)
    if grain is not None:
        a.tag(key, vs, Vector(grain))
    return vs


class Chest:
    def __init__(self, W, D, z0, zt, ov=0.17, k=0.93):
        self.W, self.D, self.z0, self.zt, self.ov, self.k = W, D, z0, zt, ov, k
        self.zb = zt + GAP
        self.Rr = D / 2 + ov
        self.yh = -self.Rr
        self.X0, self.X1 = -W / 2 - ov, W / 2 + ov
        self.markers = {}


# Epaisseurs des planches : legerement inegales (bois travaille a la main), deterministes
JIT = [0.0, 0.012, 0.004, 0.016, 0.008, 0.002, 0.014, 0.006]


# =========================================================================================================
def build(a):
    c = Chest(4.5, 2.9, 0.32, 2.28)
    W, D, z0, zt = c.W, c.D, c.z0, c.zt
    e = 0.085                       # epaisseur des planches
    PB = 0.022                      # biseau des planches
    XS = (-1.2, 1.2)                # cerclages, montants et charnieres

    # ---- Caisse (Base) : noyau cache, rebord interieur, planches biseautees ----------------------------------
    a.group = "Base"
    a.bx("WoodLight", (-W / 2 + e, -D / 2 + e, z0), (W / 2 - e, D / 2 - e, zt - RIM))
    t = WALL
    a.bx("WoodLight", (-W / 2 + e, D / 2 - e - t, zt - RIM), (W / 2 - e, D / 2 - e, zt), grain=(1, 0, 0))
    a.bx("WoodLight", (-W / 2 + e, -D / 2 + e, zt - RIM), (W / 2 - e, -D / 2 + e + t, zt), grain=(1, 0, 0))
    a.bx("WoodLight", (-W / 2 + e, -D / 2 + e + t, zt - RIM), (-W / 2 + e + t, D / 2 - e - t, zt), grain=(0, 1, 0))
    a.bx("WoodLight", (W / 2 - e - t, -D / 2 + e + t, zt - RIM), (W / 2 - e, D / 2 - e - t, zt), grain=(0, 1, 0))
    rows = 4
    zr0, zr1 = z0, zt - 0.2          # le bandeau haut (bois sombre) couvre le reste
    h = (zr1 - zr0) / rows
    jg = 0.045
    j = 0
    for i in range(rows):
        za = zr0 + i * h + (jg / 2 if i else 0.0)
        zb_ = zr0 + (i + 1) * h - jg / 2 + (0.03 if i == rows - 1 else 0.0)
        for face in ("F", "B", "L", "Rt"):
            q = JIT[j % len(JIT)]
            j += 1
            if face == "F":
                a.bx("WoodLight", (-W / 2, D / 2 - e, za), (W / 2, D / 2 + q, zb_), grain=(1, 0, 0), bevel=PB)
            elif face == "B":
                a.bx("WoodLight", (-W / 2, -D / 2 - q, za), (W / 2, -D / 2 + e, zb_), grain=(1, 0, 0), bevel=PB)
            elif face == "L":
                a.bx("WoodLight", (-W / 2 - q, -D / 2 + e, za), (-W / 2 + e, D / 2 - e, zb_), grain=(0, 1, 0), bevel=PB)
            else:
                a.bx("WoodLight", (W / 2 - e, -D / 2 + e, za), (W / 2 + q, D / 2 - e, zb_), grain=(0, 1, 0), bevel=PB)

    # ---- Socle et bandeau haut en bois sombre (Base_Timber) -------------------------------------------------
    pw = 0.13
    a.bx("Timber", (-W / 2 - pw, -D / 2 - pw, 0.0), (W / 2 + pw, D / 2 + pw, 0.2), bevel=0.04, grain=(1, 0, 0))
    a.bx("Timber", (-W / 2 - 0.06, -D / 2 - 0.06, 0.18), (W / 2 + 0.06, D / 2 + 0.06, z0 + 0.04), bevel=0.025, grain=(1, 0, 0))
    rt = 0.065
    zr = zt - 0.2
    a.bx("Timber", (-W / 2 - rt, D / 2 - 0.01, zr), (W / 2 + rt, D / 2 + rt, zt), bevel=0.018, grain=(1, 0, 0))
    a.bx("Timber", (-W / 2 - rt, -D / 2 - rt, zr), (W / 2 + rt, -D / 2 + 0.01, zt), bevel=0.018, grain=(1, 0, 0))
    a.bx("Timber", (-W / 2 - rt, -D / 2 + 0.01, zr), (-W / 2 + 0.01, D / 2 - 0.01, zt), bevel=0.018, grain=(0, 1, 0))
    a.bx("Timber", (W / 2 - 0.01, -D / 2 + 0.01, zr), (W / 2 + rt, D / 2 - 0.01, zt), bevel=0.018, grain=(0, 1, 0))

    # ---- Lueur (Glow) : lit sous le rebord + fente de 0,07 stud sous le couvercle ---------------------------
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

    # ---- Fer forge fixe (Hinge_Iron) -------------------------------------------------------------------------
    a.group = "Hinge"
    ti = 0.085                      # epaisseur des cornieres (depasse le bandeau de 0,02)
    lw = 0.34                       # largeur d'une aile de corniere
    zc0 = z0 + 0.04
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * W / 2, sy * D / 2
            # corniere pleine hauteur (2 ailes)
            a.bx("Iron", (min(x, x - sx * lw), min(y, y + sy * ti), zc0), (max(x, x - sx * lw), max(y, y + sy * ti), zt))
            a.bx("Iron", (min(x, x + sx * ti), min(y, y - sy * lw), zc0), (max(x, x + sx * ti), max(y, y - sy * lw), zt))
            # sabot d'angle du socle
            X, Y = sx * (W / 2 + pw), sy * (D / 2 + pw)
            a.bx("Iron", (min(X, X - sx * 0.42), min(Y, Y + sy * 0.05), 0.0), (max(X, X - sx * 0.42), max(Y, Y + sy * 0.05), 0.24))
            a.bx("Iron", (min(X, X + sx * 0.05), min(Y, Y - sy * 0.42), 0.0), (max(X, X + sx * 0.05), max(Y, Y - sy * 0.42), 0.24))
            # clous : 3 par aile visible (faces avant et cotes ; ailes arriere : 2)
            zs = (zc0 + 0.22, (zc0 + zt) / 2, zt - 0.1)
            for zz in (zs if sy > 0 else zs[::2]):
                if sy > 0:
                    rivet(a, "Iron", (x - sx * lw * 0.5, y + sy * ti, zz), (0, sy, 0))
                rivet(a, "Iron", (x + sx * ti, y - sy * lw * 0.5, zz), (sx, 0, 0))
    # montants avant et arriere (prolongent les cerclages du couvercle), extremite basse en pointe
    sw = 0.3
    ts = 0.09
    for x in XS:
        for sy in (1, -1):
            y0, y1 = (D / 2, D / 2 + ts) if sy > 0 else (-D / 2 - ts, -D / 2)
            a.bx("Iron", (x - sw / 2, y0, zc0 + 0.22), (x + sw / 2, y1, zt))
            plate(a, "Iron", [(-sw / 2, 0.0), (sw / 2, 0.0), (0.0, -0.22)], 0.0, ts,
                  fr_body(x, zc0 + 0.22, D / 2) if sy > 0 else
                  basis((x, -D / 2, zc0 + 0.22), (-1, 0, 0), (0, 0, 1), (0, 1, 0)))
            if sy > 0:
                for zz in (zc0 + 0.35, (zc0 + zt) / 2 + 0.05, zt - 0.1):
                    rivet(a, "Iron", (x, D / 2 + ts, zz), (0, 1, 0))
    # gache de la serrure (plaque fixe sous l'ecusson du couvercle), 2 clous visibles sous la pointe
    zl = zt - 0.04
    Mf = fr_body(0.0, zl, D / 2)
    plate(a, "Iron", [(-0.3, 0.0), (0.3, 0.0), (0.3, -1.08), (-0.3, -1.08)], 0.0, 0.1, Mf)
    # poignees laterales : platine, 2 pattes, anneau pendant
    zh = zt - 0.62
    for sx in (-1, 1):
        x = sx * W / 2
        a.bx("Iron", (min(x, x + sx * 0.055), -0.34, zh - 0.13), (max(x, x + sx * 0.055), 0.34, zh + 0.13))
        for yy in (-0.24, 0.24):
            a.bx("Iron", (min(x, x + sx * 0.16), yy - 0.05, zh - 0.05), (max(x, x + sx * 0.16), yy + 0.05, zh + 0.05))
        ring(a, "Iron", (x + sx * 0.15, 0.0, zh - 0.2), 0.26, 0.05, axis="X", segu=12, segv=4)
    # charnieres : noeuds sur l'axe, pattes vers la caisse
    for x in XS:
        L = 0.5
        a.cyl("Iron", 0.1, L, (x - L / 2, c.yh, c.zb), rot=(0, R(90), 0), seg=8, smooth=True)
        a.bx("Iron", (x - L / 2 + 0.03, c.yh - 0.02, zt - 0.02), (x + L / 2 - 0.03, -D / 2, c.zb - 0.01))
    c.markers["LidHinge"] = ((0.0, c.yh, c.zb), None)

    # ---- Couvercle (Lid) : voute de 7 planches, joues ---------------------------------------------------------
    a.group = "Lid"
    cap = 0.17
    X0, X1 = c.X0, c.X1
    m = 14
    prof = [ell(c.Rr, c.k, c.zb, math.pi * i / m, -0.07) for i in range(m + 1)]
    a.tag("WoodLight", a.prism_x("WoodLight", prof, X0 + cap, X1 - cap), Vector((1, 0, 0)))
    n = 7
    gap = 0.022
    for i in range(n):
        pa = math.pi * i / n + gap
        pb = math.pi * (i + 1) / n - gap
        o1 = -0.0 - (0.012 if i % 2 else 0.0)
        pr = [ell(c.Rr, c.k, c.zb, pa + (pb - pa) * q / 2, o1) for q in range(3)]
        pr += [ell(c.Rr, c.k, c.zb, pb - (pb - pa) * q / 2, -0.1) for q in range(3)]
        a.tag("WoodLight", a.prism_x("WoodLight", pr, X0 + cap, X1 - cap), Vector((1, 0, 0)))
    for x0, x1 in ((X0, X0 + cap), (X1 - cap, X1)):
        prof = [ell(c.Rr, c.k, c.zb, math.pi * i / m, 0.0) for i in range(m + 1)]
        a.tag("WoodLight", a.prism_x("WoodLight", prof, x0, x1), Vector((0, 0, 1)))

    # ---- Fer du couvercle (Lid_Iron) ---------------------------------------------------------------------------
    th = 0.1
    for x in XS:
        strap(a, "Iron", x - sw / 2, x + sw / 2, c, -0.02, th, m=12)
        for ph in (0.12, 0.3, 0.5, 0.7, 0.88):
            p = math.pi * ph
            y, z = ell(c.Rr, c.k, c.zb, p, th)
            nn = ell_n(c.Rr, c.k, p)
            rivet(a, "Iron", (x, y, z), (0, nn.x, nn.y))
    for sx in (-1, 1):
        xa = X1 if sx > 0 else X0
        strap(a, "Iron", min(xa, xa - sx * 0.22), max(xa, xa + sx * 0.03), c, -0.02, 0.085, m=10)
        for ph in (0.2, 0.5, 0.8):
            p = math.pi * ph
            y, z = ell(c.Rr, c.k, c.zb, p, 0.085)
            nn = ell_n(c.Rr, c.k, p)
            rivet(a, "Iron", (xa - sx * 0.1, y, z), (0, nn.x, nn.y), r=0.045)
    # cornieres le long des bords avant et arriere du couvercle
    a.bx("Iron", (X0, c.Rr - 0.02, c.zb), (X1, c.Rr + 0.07, c.zb + 0.2))
    a.bx("Iron", (X0, -c.Rr - 0.07, c.zb + 0.02), (X1, -c.Rr + 0.02, c.zb + 0.2))
    # ecusson de serrure pendant (fixe au couvercle, devant la gache : jeu de 0,05 stud), entree de cle en laiton
    yH = c.Rr + 0.0
    top, bot = c.zb + 0.2, zt - 0.95
    Mh = fr_body(0.0, 0.0, yH)
    shield = [(-0.4, top), (0.4, top), (0.4, bot + 0.32), (0.1, bot), (-0.1, bot), (-0.4, bot + 0.32)]
    plate(a, "Iron", shield, 0.0, 0.08, Mh)
    plate(a, "Iron", [(0.8 * x, (y - top) * 0.8 + top - 0.08) for x, y in shield], 0.08, 0.105, Mh)
    for x, y in ((-0.3, top - 0.12), (0.3, top - 0.12), (-0.3, bot + 0.36), (0.3, bot + 0.36)):
        rivet(a, "Iron", (x, yH + 0.105, y), (0, 1, 0), r=0.045)
    zk = bot + 0.42
    plate(a, "Brass", ngon(0.17, 8, R(22.5), 1.25), 0.105, 0.13, Mh @ Matrix.Translation((0, zk, 0)))
    # entree de cle : trou figure par du fer sombre pose sur le laiton
    plate(a, "Iron", [(x, y + zk + 0.06) for x, y in ngon(0.055, 8, R(22.5))], 0.13, 0.14, Mh)
    plate(a, "Iron", [(-0.022, zk + 0.04), (0.022, zk + 0.04), (0.04, zk - 0.11), (-0.04, zk - 0.11)], 0.13, 0.14, Mh)
    a.cyl("Brass", 0.075, 0.07, (0.0, yH + 0.105, top - 0.28), rot=(R(-90), 0, 0), seg=8, smooth=True, r2=0.045)
    # medaillon a la montagne (embleme invente pour la station, pas de texte ni de marque) : disque de fer, pics de laiton
    sm = 0.74
    lid_plate(a, "Iron", c, ngon(0.42, 12, R(15)), -0.02, 0.06, sm)
    lid_plate(a, "Brass", c, [(-0.31, -0.16), (-0.09, 0.17), (0.13, -0.16)], 0.06, 0.1, sm)
    lid_plate(a, "Brass", c, [(-0.05, -0.16), (0.1, 0.25), (0.31, -0.16)], 0.06, 0.1, sm)
    lid_plate(a, "Brass", c, [(-0.32, -0.245), (0.32, -0.245), (0.32, -0.205), (-0.32, -0.205)], 0.06, 0.09, sm)
    a.group = None
    c.foot = (W + 2 * pw, D + 2 * pw)
    return c


# =========================================================================================================
def recenter(a, c):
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
    cols = V.Cols()
    hw = max(c.W / 2 + 0.12, c.foot[0] / 2)
    hd = max(c.D / 2 + 0.12, c.foot[1] / 2)
    top = c.zb + c.k * c.Rr + 0.1
    cols.add("Body", (-hw + d.x, -hd + d.y, 0.0), (hw + d.x, hd + d.y, top))
    c.cols = cols


def builder(a, store):
    c = build(a)
    recenter(a, c)
    store["c"] = c
    return {}


# =========================================================================================================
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


def lid_sweep(objs, c):
    lid_objs = [o for o in objs if "_Lid_" in o.name]
    fixed = [o for o in objs if "_Lid_" not in o.name]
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
        bad, worst = 0, 0.0
        pairs = tl.overlap(tf)
        for il, jf in pairs:
            near = min(d_axis(lc[il]), d_axis(fc[jf]), min(d_axis(lv[i]) for i in lp[il]))
            if near > AXIS_TOL:
                bad += 1
                worst = max(worst, d_axis(lc[il]))
        out.append(dict(angle=ang, contacts=len(pairs), outside_axis=bad, farthest=round(worst, 2)))
    M = Matrix.Translation(h) @ Matrix.Rotation(R(SWEEP[-1]), 4, "X") @ Matrix.Translation(-h)
    lv, _, _ = tris_world(lid_objs, M)
    return out, round(min(v.z for v in lv) / U, 2), round(min(v.y for v in lv) / U, 2)


# =========================================================================================================
# Captures (EEVEE, rendu leger)
def ffmpeg():
    p = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "WinGet", "Links", "ffmpeg.exe")
    return p if os.path.exists(p) else None


def to_jpg(png, jpg):
    ff = ffmpeg()
    if ff:
        subprocess.run([ff, "-y", "-loglevel", "error", "-i", png, "-q:v", "3", jpg], check=True)
        os.remove(png)
        return jpg
    print(f"WARN ffmpeg absent : capture laissee en PNG {png}", flush=True)
    return png


def tint_wood():
    """Apercu de SurfaceAppearance.Color : ColorMap rough_wood multipliee par WOOD_TINT."""
    for m in bpy.data.materials:
        if not m.name.startswith("M_WoodLight_PBR"):
            continue
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        link = next(l for l in nt.links if l.to_socket == bsdf.inputs["Base Color"])
        src = link.from_socket
        nt.links.remove(link)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        a_in = next(i for i in mix.inputs if i.identifier == "A_Color")
        b_in = next(i for i in mix.inputs if i.identifier == "B_Color")
        out = next(o for o in mix.outputs if o.identifier == "Result_Color")
        nt.links.new(src, a_in)
        b_in.default_value = (*K.hex_rgb(WOOD_TINT), 1.0)
        nt.links.new(out, bsdf.inputs["Base Color"])


def set_lid(objs, c, angle):
    h = Vector(c.markers["LidHinge"][0]) * U
    M = Matrix.Translation(h) @ Matrix.Rotation(R(angle), 4, "X") @ Matrix.Translation(-h)
    for o in objs:
        if "_Lid_" in o.name:
            o.matrix_world = M


def shoot(sc, mn, mx, direction, lens, out_png, res, zoom=1.0):
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    sc.render.resolution_x, sc.render.resolution_y = res
    cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=1.0,
                         aspect=res[0] / res[1])
    cc = (Vector(mn) + Vector(mx)) * U / 2
    cam.location = cc + (cam.location - cc) / zoom
    K.render_to(sc, out_png)


def render(sc, objs, c):
    os.makedirs(OUT_DIR, exist_ok=True)
    tmp = os.path.join(root, "assets", "models", CAT, "_tmp_station")
    os.makedirs(tmp, exist_ok=True)
    V.apply_preview_materials(root, objs)
    tint_wood()
    glow = [o for o in objs if o.name.endswith("_Light")][0]
    rest = V.simple_mat("M_Glow_rest", GLOW_REST, 0.6)
    lit = V.simple_mat("M_Glow_open", "FFC36A", 0.3, emit=2.0)
    glow.data.materials[0] = rest
    K.add_ground(sc, 300 * U)
    K.setup_render(sc, res=(1280, 860), samples=32)
    mn, mx = V.bbox_studs(objs)
    outs = []
    # 1. trois-quarts avant, ferme
    p = os.path.join(tmp, "face.png")
    shoot(sc, mn, mx, (0.62, 1.45, 0.62), 60, p, (1280, 860), zoom=1.12)
    outs.append(to_jpg(p, os.path.join(OUT_DIR, "coffre3d-face.jpg")))
    # 2. ouvert a 105 deg, lueur allumee, avatar de 5 studs a cote
    set_lid(objs, c, LID_OPEN_DEG)
    glow.data.materials[0] = lit
    coll = bpy.data.collections.new("Ref")
    sc.collection.children.link(coll)
    av = V.person(coll, mn.x - 1.8, 0.0)
    pl = bpy.data.lights.new("GlowLamp", "POINT")
    pl.energy = 60.0
    pl.color = K.hex_rgb("FFC36A")
    plo = bpy.data.objects.new("GlowLamp", pl)
    plo.location = Vector(c.markers["GlowCenter"][0]) * U + Vector((0, 0, 0.25))
    sc.collection.objects.link(plo)
    mn2, mx2 = V.bbox_studs(objs + av)
    p = os.path.join(tmp, "ouvert.png")
    shoot(sc, mn2, mx2, (-0.55, 1.5, 0.75), 50, p, (1280, 860), zoom=1.05)
    outs.append(to_jpg(p, os.path.join(OUT_DIR, "coffre3d-ouvert.jpg")))
    for o in av:
        bpy.data.objects.remove(o)
    bpy.data.objects.remove(plo)
    set_lid(objs, c, 0.0)
    glow.data.materials[0] = rest
    # 3. avant / apres : ancien coffre Commun (planches vertes repeintes en bois fonce par le jeu, SkinOverrides) a
    #    gauche, nouveau a droite, meme angle
    if os.path.exists(OLD_FBX):
        before = set(sc.objects)
        bpy.ops.import_scene.fbx(filepath=OLD_FBX, axis_forward="-Z", axis_up="Y")
        old = [o for o in sc.objects if o not in before and o.type == "MESH"]
        dx = (mx.x - mn.x) + 1.6
        T = Matrix.Translation(Vector((dx, 0, 0)) * U)
        pbr_old = V.make_pbr(root, "WoodLight")      # rough_wood non teinte, comme l'ancien coffre en jeu
        for o in old:
            o.matrix_world = T @ o.matrix_world
            k = o.name.split(".")[0].rsplit("_", 1)[-1]
            if k == "WoodGreen":
                o.data.materials[0] = V.simple_mat("M_OldWoodGreen_game", "5A3820", 0.8)
            elif k == "WoodLight":
                o.data.materials[0] = pbr_old
            elif k == "Iron":
                o.data.materials[0] = K.material("Iron")
            elif k == "Light":
                o.data.materials[0] = rest
        mn3, mx3 = V.bbox_studs(objs + old)
        p = os.path.join(tmp, "avant_apres.png")
        shoot(sc, mn3, mx3, (0.18, 1.5, 0.5), 50, p, (1400, 700), zoom=1.55)
        outs.append(to_jpg(p, os.path.join(OUT_DIR, "coffre3d-avant-apres.jpg")))
        for o in old:
            bpy.data.objects.remove(o)
    try:
        os.rmdir(tmp)
    except OSError:
        pass
    return [os.path.relpath(o, root).replace("\\", "/") for o in outs]


# =========================================================================================================
def cf_marker(p, look):
    q = V.rb(p)
    if look is None:
        return f"CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])})"
    d = V.rb(look)
    return (f"CFrame.lookAt(Vector3.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}), "
            f"Vector3.new({V.num(q[0] + d[0])}, {V.num(q[1] + d[1])}, {V.num(q[2] + d[2])}))")


FINISH = r'''--!strict
-- finish_chest_station_studio.luau : GÉNÉRÉ par tools/blender/model_chest_station.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Coffre de la station (un seul coffre pour toutes les raretés, demande du créateur du 17/12), même contrat que
-- finish_rarity_chests_studio.luau (Base, Hinge, Lid, Glow + LidLight, Markers, Colliders).
-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :
--   1. envoi Open Cloud (1 envoi), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :
--      FinishImport { name = "@NAME@", folder = "@FOLDER@", x = @X@, y = @Y@, z = @Z@, parts = @PARTS@ }
--   2. (retour arrière) renommer l'ancien ReplicatedStorage.MET_Assets.@FOLDER@.@TARGET@ en « @TARGET@_Old » ;
--   3. sélectionner ReplicatedStorage.MET_Assets.@FOLDER@.@NAME@ et coller ce fichier dans la barre de commande.
-- MeshParts ancrées, sans collision ; couleur et matière des clés (EXTRA) ; SurfaceAppearance `rough_wood` (images
-- DÉJÀ envoyées) sur WoodLight ; attributs MET_Group / MET_Key ; PrimaryPart `Base` ; Attachment `Hinge` sous `Base` ;
-- Model `Lid` (pivot sur la charnière) ; `Glow` en Neon éteint + PointLight `LidLight` ; Part invisible `Markers` ;
-- dossier `Colliders`. Le Model prend le nom « @TARGET@ » s'il est libre (sinon nom gardé + avertissement).
-- Ne refait rien sur un coffre déjà fini. Annulable (Ctrl+Z). Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local ASSET_NAME = "@NAME@"
local TARGET = "@TARGET@"
local RARITY = "@TARGET@"
local GLOW_REST = Color3.fromHex("@GLOW@")
local LID_OPEN_DEG = @LIDDEG@
local BASE_KEY = "WoodLight"
local LID_KEY = "WoodLight"
local OPEN_BRIGHTNESS = @BRIGHT@
local LIGHT_RANGE = @RANGE@
local WOOD_MAPS = { "rbxassetid://@T1@", "rbxassetid://@T2@", "rbxassetid://@T3@" } -- rough_wood, 1 image = 1 m
-- Teinte chaude de la ColorMap (SurfaceAppearance.Color). Si la propriété est refusée, le bois reste en rough_wood
-- brut (plus pâle) : passer USE_WOOD_TEXTURE à false donne un bois brun uni (matière Wood, couleur EXTRA.WoodLight).
local WOOD_TINT = Color3.fromHex("@TINT@")
local USE_WOOD_TEXTURE = true

type Extra = { color: string, material: Enum.Material }
local EXTRA: { [string]: Extra } = {
@EXTRA@
}
local HINGE = @HINGE@
local MARKERS: { [string]: CFrame } = {
@MARKERS@
}
type Box = { name: string, cf: CFrame, size: Vector3 }
local COLLIDERS: { Box } = {
@COLS@
}

local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	return p
end

local recording = ChangeHistoryService:TryBeginRecording("MET : finition du coffre de la station")
local done = 0
for _, root in Selection:Get() do
	if not root:IsA("Model") then
		warn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local stored = model:GetAttribute("MET_AssetName")
	local assetName = if typeof(stored) == "string" then stored else model.Name
	if assetName ~= ASSET_NAME then
		warn(`[MET] Ignoré (pas le coffre de la station) : {model:GetFullName()}`)
		continue
	end
	if model:FindFirstChild("Markers") then
		warn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)
		continue
	end
	local pivot = model:GetPivot()
	local meshes: { MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(meshes, d)
		end
	end
	local base: MeshPart? = nil
	local lidMain: MeshPart? = nil
	local glow: MeshPart? = nil
	local lidParts: { MeshPart } = {}
	local maps = 0
	for _, part in meshes do
		local group, key = string.match(part.Name, "_(%a+)_(%a+)$")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		if group == nil or key == nil then
			warn(`[MET] Pièce sans groupe ni clé : {part:GetFullName()}`)
			continue
		end
		part:SetAttribute("MET_Group", group)
		part:SetAttribute("MET_Key", key)
		local extra = EXTRA[key]
		if extra then
			part.Color = Color3.fromHex(extra.color)
			part.Material = extra.material
			part.Reflectance = 0
		end
		if USE_WOOD_TEXTURE and key == "WoodLight" and not part:FindFirstChildOfClass("SurfaceAppearance") then
			local sa = Instance.new("SurfaceAppearance")
			local ok, err = pcall(function()
				sa.ColorMap = WOOD_MAPS[1]
				sa.NormalMap = WOOD_MAPS[2]
				sa.RoughnessMap = WOOD_MAPS[3]
			end)
			if ok then
				local tinted = pcall(function()
					(sa :: any).Color = WOOD_TINT
				end)
				if not tinted then
					warn("[MET] SurfaceAppearance.Color refusée : bois rough_wood non teinté (voir USE_WOOD_TEXTURE)")
				end
				sa.Parent = part
				maps += 1
			else
				sa:Destroy()
				warn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)
			end
		end
		if group == "Glow" then
			part.Name = "Glow"
			part.Material = Enum.Material.Neon
			part.Color = GLOW_REST
			part.CastShadow = false
			glow = part
		elseif group == "Base" and key == BASE_KEY then
			part.Name = "Base"
			base = part
		elseif group == "Lid" then
			part.Name = "Lid" .. key
			table.insert(lidParts, part)
			if key == LID_KEY then
				lidMain = part
			end
		else
			part.Name = group .. key
		end
	end
	if base == nil or lidMain == nil or glow == nil then
		warn(`[MET] {assetName} : Base, couvercle ou Glow introuvable, coffre non fini`)
		continue
	end
	local basePart = base :: MeshPart
	local lidPart = lidMain :: MeshPart
	local glowPart = glow :: MeshPart
	model.PrimaryPart = basePart
	basePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)
	local hingeWorld = pivot * HINGE
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Parent = basePart
	hinge.WorldCFrame = hingeWorld
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	for _, p in lidParts do
		p.Parent = lid
	end
	lid.PrimaryPart = lidPart
	lidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)
	lid.Parent = model
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = LIGHT_RANGE
	light.Shadows = false
	light:SetAttribute("MET_OpenBrightness", OPEN_BRIGHTNESS)
	light.Parent = glowPart
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, b in COLLIDERS do
		invisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder
	end
	folder.Parent = model
	local host = invisiblePart("Markers", pivot, Vector3.new(0.2, 0.2, 0.2), false)
	local nMarkers = 0
	for nm, cf in MARKERS do
		local att = Instance.new("Attachment")
		att.Name = nm
		att.CFrame = cf
		att.Parent = host
		nMarkers += 1
	end
	host.Parent = model
	model:SetAttribute("ChestRarity", RARITY)
	model:SetAttribute("MET_AssetName", assetName)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	local parent = model.Parent
	if parent and parent:FindFirstChild(TARGET) == nil then
		model.Name = TARGET
	else
		warn(`[MET] {assetName} : un « {TARGET} » existe déjà dans {if parent then parent:GetFullName() else "?"}, nom gardé`)
	end
	done += 1
	print(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), {#COLLIDERS} Part(s) de collision, {nMarkers} repères`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Coffre de la station : {done} modèle(s) fini(s)`)
'''


def write_finish(path, rr, c, nparts):
    ids = V.TEX["WoodLight"][2]
    extra = []
    for k in ("WoodLight", "Timber", "Iron", "Brass"):
        hx, mat = K.PALETTE[k][0], K.PALETTE[k][1]
        extra.append(f"\t{k} = {{ color = \"{hx}\", material = Enum.Material.{mat} }},")
    marks = [f"\t{nm} = {cf_marker(*c.markers[nm])}," for nm in ("LidHinge", "GlowCenter", "BeamOrigin")]
    cols = [f"\t{{ name = \"{nm}\", cf = CFrame.new({cfv}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}) }},"
            for nm, cfv, s, _ in c.cols.luau()]
    x, y, z = rr["size_studio"]
    txt = FINISH
    for k, v in {"@NAME@": NAME, "@FOLDER@": FOLDER, "@TARGET@": TARGET, "@X@": V.num(x, 2), "@Y@": V.num(y, 2),
                 "@Z@": V.num(z, 2), "@PARTS@": str(nparts), "@GLOW@": GLOW_REST, "@LIDDEG@": str(LID_OPEN_DEG),
                 "@BRIGHT@": str(LIDLIGHT[0]), "@RANGE@": str(LIDLIGHT[1]), "@TINT@": WOOD_TINT, "@T1@": ids[0], "@T2@": ids[1], "@T3@": ids[2],
                 "@EXTRA@": "\n".join(extra), "@HINGE@": cf_marker(c.markers["LidHinge"][0], None),
                 "@MARKERS@": "\n".join(marks), "@COLS@": "\n".join(cols)}.items():
        txt = txt.replace(k, v)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)


def write_fiche(path, rr, c, sweep, low, back, renders, fbx_kb):
    fr = V.fr
    x, y, z = rr["size_studio"]
    n_out = sum(s["outside_axis"] for s in sweep)
    L = [f"# Import — Coffre de la station (un seul coffre pour toutes les raretés) — {DATE}", "",
         "Statut : **généré, exporté, FBX relu** (exécuté localement, Blender 5.3 headless). **Rien n'est envoyé sur "
         "Roblox ni importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » de Mathis pour ce lot "
         "(DEC-025).", "",
         "Demande : Mathis, 17/12 (le coffre actuel de l'arène, planches vertes plates, « pas très beau »). Modèle fait de "
         "zéro (aucun maillage repris), aucun texte, logo ni marque (DEC-050) ; l'emblème du couvercle est une montagne à "
         "deux pics inventée pour le jeu.", "",
         "## Fichiers", "",
         "- Script : `tools/blender/model_chest_station.py` (régénérable) : `blender --background --factory-startup "
         "--python tools/blender/model_chest_station.py -- . [--no-render]`",
         f"- Source : `assets/blender/{CAT}/{FILE}.blend`",
         f"- Export : `assets/models/{CAT}/{FILE}.fbx` ({fbx_kb} Ko) → `{NAME}`",
         f"- Mesures : `assets/models/{CAT}/{FILE}_parts.json`, `assets/models/{CAT}/chest_station_lid_sweep.json`",
         "- Finition Studio : `tools/blender/finish_chest_station_studio.luau` (généré, non exécuté)"]
    L += [f"- Capture : `{r}`" for r in renders]
    L += ["", "## Mesures (FBX relu dans une scène vide)", "",
          "| Mesure | Valeur | Coffre Commun actuel |", "|---|---|---|",
          f"| Triangles | **{rr['triangles']}** (budget {BUDGET}) | 1 474 |",
          f"| MeshParts | {len(rr['parts'])} | 7 |",
          f"| Size Studio X × Y × Z | **{fr(x)} × {fr(y)} × {fr(z)} studs** ({fr(x * U)} × {fr(y * U)} × {fr(z * U)} m) | 4,95 × 4,00 × 3,58 |",
          f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} | non |",
          "| Textures | aucune nouvelle image : `rough_wood` (Poly Haven CC0) déjà envoyée, posée sur WoodLight | idem |", "",
          "| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |", "|---|---|---|---|---|"]
    for pn in sorted(rr["parts"]):
        grp, key = pn.rsplit("_", 2)[-2:]
        hx, mat = K.PALETTE[key][0], K.PALETTE[key][1]
        if grp == "Glow":
            after, mat, hx = "`Glow` (+ PointLight `LidLight`)", "Neon", GLOW_REST + " au repos"
        elif grp == "Base" and key == "WoodLight":
            after = "`Base` (PrimaryPart, Attachment `Hinge`)"
        elif grp == "Lid":
            after = f"`Lid.Lid{key}`" + (" (PrimaryPart du couvercle)" if key == "WoodLight" else "")
        else:
            after = f"`{grp}{key}`"
        sa = " + SurfaceAppearance `rough_wood`" if key == "WoodLight" else ""
        L.append(f"| `{pn}` | {rr['parts'][pn]} | {mat}{sa} | #{hx} | {after} |")
    L += ["", "Description : caisse de **4 rangées de planches biseautées** (épaisseurs légèrement inégales), **socle** et "
          "**bandeau haut** en bois sombre (`Timber`), **fer forgé** sombre (`Iron`) : cornières pleine hauteur rivetées, "
          "sabots d'angle du socle (socle à gradin), 2 montants à pointe dans le prolongement des cerclages, gâche de "
          "serrure, poignées latérales à anneau, 2 charnières. **Couvercle bombé** de 7 planches, joues de bois, 2 "
          "cerclages et 2 bordures rivetés, cornières avant et arrière, **écusson de serrure** pendant (part avec le "
          "couvercle) à entrée de clé et bouton de **laiton patiné** (`Brass`), **médaillon à la montagne** (disque de "
          "fer, deux pics de laiton) sur l'avant du couvercle. Bois `WoodLight` : `rough_wood` teinté chaud "
          f"(`SurfaceAppearance.Color` = #{WOOD_TINT}). Pas de vert, pas de couleur de rareté : "
          "la rareté passe par la lueur (`Glow`, couleur posée par le code) et l'arène.", "",
          "## Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs)", "",
          "| Repère | Position (x ; y ; z) | Coffre Commun actuel |", "|---|---|---|"]
    old = {"LidHinge": "(-0,01 ; 2,37 ; 1,69)", "GlowCenter": "(-0,01 ; 2,08 ; 0,03)", "BeamOrigin": "(-0,01 ; 2,65 ; 0,03)"}
    for nm in ("LidHinge", "GlowCenter", "BeamOrigin"):
        p, look = c.markers[nm]
        L.append(f"| `{nm}` | {V.frv(V.rb(p))}{' LookVector (0 ; 1 ; 0)' if look else ''} | {old[nm]} |")
    L += ["", f"LidLight : `MET_OpenBrightness` = {LIDLIGHT[0]}, Range = {LIDLIGHT[1]} (valeurs du Commun actuel). "
          "Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).", "",
          "## Contrôle de l'ouverture (fait dans Blender)", "",
          f"Couvercle tourné autour de la charnière aux angles {', '.join(fr(s, 1) for s in SWEEP)}° (105° × 1,0999 de "
          "l'`OutBack`) et testé contre toutes les pièces fixes (arbres BVH) ; contacts admis à moins de "
          f"{fr(AXIS_TOL)} stud de l'axe (nœuds de charnière). Résultat : **{n_out} contact hors de l'axe**, point le "
          f"plus bas du couvercle grand ouvert z = {fr(low)} stud, recul maximal y = {fr(back)} stud (Commun actuel : "
          "2,14 et -4,04).", "",
          "## Contrat pour le code (Lead Luau)", "",
          f"- Mêmes noms que `MET_ChestRarity_Common_A` : `Base` (PrimaryPart), `Hinge`, `Lid` (Model), `Glow` + "
          "`LidLight` (`MET_OpenBrightness`), `Markers` (`LidHinge`, `GlowCenter`, `BeamOrigin`), `Colliders.Body` ; "
          f"attributs `ChestRarity` = \"{TARGET}\", `LidOpenDeg` = 105, `MET_AssetName` = \"{NAME}\", `MET_FacadeFix` "
          "(posé par `FinishImport`). `MET_Key` sur chaque pièce : `WoodLight`, `Timber`, `Iron`, `Brass`, `Light`. "
          "Nouvelle clé `Brass` (#B08840, Metal) : absente de la copie Studio d'ApplyPalette (avertissement « clé "
          "inconnue » sans conséquence), couleur et matière posées par la finition (table `EXTRA`).",
          f"- Rangé à `ReplicatedStorage.MET_Assets.{FOLDER}.{TARGET}` : l'arène l'utilise tel quel pour le Commun. "
          "**Pour toutes les raretés** (demande de Mathis), il faut un petit changement de code (Lead) : "
          "`ArenaScene.chestTemplate` prend ce coffre quelle que soit la rareté (ou les 6 autres peaux sont retirées). "
          "Aucune autre modification attendue.",
          "- `Config.ChestArena.SkinOverrides` : aucune des clés de ce coffre n'y figure (WoodGreen ne sert plus).",
          "", "## Checklist d'import (Studio Director, DEC-025, après le « oui » de Mathis)", "",
          "1. Place de test **MET_Sandbox**. Open Cloud `POST /assets/v1/assets` : **1 envoi** (type Model), "
          "`insert_asset` dans `Workspace.MET_ImportStaging`. Aucune image nouvelle.",
          f"2. `FinishImport {{ name = \"{NAME}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
          f"z = {V.num(z, 2)}, parts = {len(rr['parts'])} }}`",
          f"3. Retour arrière : renommer l'ancien `MET_Assets.{FOLDER}.{TARGET}` en `{TARGET}_Old` (ne pas le supprimer).",
          f"4. Sélectionner `MET_Assets.{FOLDER}.{NAME}`, coller `tools/blender/finish_chest_station_studio.luau` ; sortie "
          f"attendue : `[MET] {NAME} -> {TARGET} : {len(rr['parts'])} MeshParts, 2 SurfaceAppearance, couvercle 2 "
          "pièce(s), 1 Part(s) de collision, 3 repères`.",
          "5. Contrôle dans l'arène (coffre Commun) : façade (serrure) vers la caméra, le couvercle bascule vers "
          "l'arrière, rien ne traverse, la fente prend la couleur ; avertissement `[ChestArena] ... échelle` absent.",
          "6. Captures en qualité **haute et basse**, éclairage Realistic, à côté de l'ancien ; "
          f"`docs/reports/import-coffre-station-studio-{DATE}.jpg`.", "",
          "## Limites", "",
          "- Captures = rendus Blender (EEVEE) : le bois `rough_wood` et le fer `Metal` de Roblox rendront différemment, "
          "surtout en qualité basse et sous la lumière bleue de l'arène. À juger dans Studio.",
          "- **Teinte du bois** : la finition pose `SurfaceAppearance.Color` (teinte de la ColorMap) dans un `pcall`. Si "
          "Studio la refuse (avertissement dans la sortie), le bois reste en `rough_wood` brut, plus pâle et gris que sur "
          "les captures : mettre `USE_WOOD_TEXTURE = false` dans le script (bois brun uni, matière Wood) ou demander une "
          "ColorMap teintée (1 nouvelle image à envoyer, accord de Mathis).",
          "- L'entrée de clé est du fer sombre posé sur le laiton (pas un vrai trou) : une seule matière par pièce.",
          "- Le bois sombre (`Timber`) n'a pas de texture : matière Wood procédurale de Roblox.",
          "- Rien n'est importé : orientation, ouverture et taille restent à confirmer dans Studio."]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
def main():
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_chest_station")
    sc.collection.children.link(top)
    store = {}
    b = V.make(NAME, builder, top, store)
    c = store["c"]
    objs = b["objs"]
    mn, mx = V.bbox_studs(objs)
    print(f"BUILT {NAME} tris={b['tris']} parts={len(objs)} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
          f"{mx.y - mn.y:.2f})", flush=True)
    for pn, n in sorted(b["parts"].items()):
        print(f"  PART {pn} tris={n}", flush=True)
    sweep, low, back = lid_sweep(objs, c)
    for s in sweep:
        print(f"  SWEEP angle={s['angle']} contacts={s['contacts']} hors_axe={s['outside_axis']} dist_max={s['farthest']}",
              flush=True)
    print(f"  SWEEP total_hors_axe={sum(s['outside_axis'] for s in sweep)} bas_ouvert={low} recul={back}", flush=True)
    mdir = os.path.join(root, "assets", "models", CAT)
    fbx = os.path.join(mdir, f"{FILE}.fbx")
    V.export_fbx(objs, fbx)
    blend = os.path.join(root, "assets", "blender", CAT, f"{FILE}.blend")
    V.save_blend(blend)
    renders = render(sc, objs, c) if DO_RENDER else []
    print(f"RENDERS {renders}", flush=True)
    rr = V.reread(fbx)
    cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
    cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
    n = len(rr["parts"])
    sweep_ok = all(s["outside_axis"] == 0 for s in sweep) and low > 0.0
    ok = (rr["triangles"] == b["tris"] and rr["triangles"] <= BUDGET and not rr["below_ground"] and abs(cx) < 0.01
          and abs(cy) < 0.01 and sweep_ok)
    print(f"FBX_REREAD {NAME} tris={rr['triangles']} parts={n} size_studio={rr['size_studio']} centre=({cx:.3f}, {cy:.3f}) "
          f"below={rr['below_ground']} sweep_ok={sweep_ok} ok={ok}", flush=True)
    kb = os.path.getsize(fbx) // 1024
    with open(os.path.join(mdir, f"{FILE}_parts.json"), "w", encoding="utf-8") as f:
        json.dump(dict(name=NAME, target=f"{FOLDER}.{TARGET}", triangles=rr["triangles"], parts=rr["parts"],
                       size_studio=rr["size_studio"],
                       markers={k: [round(v, 3) for v in V.rb(p)] for k, (p, _) in c.markers.items()},
                       colliders=[x["name"] for x in c.cols], date=DATE), f, indent=1, ensure_ascii=False)
    with open(os.path.join(mdir, "chest_station_lid_sweep.json"), "w", encoding="utf-8") as f:
        json.dump(dict(angles=sweep, lowest_open_z=low, farthest_back_y=back), f, indent=1, ensure_ascii=False)
    write_finish(os.path.join(root, "tools", "blender", "finish_chest_station_studio.luau"), rr, c, n)
    write_fiche(os.path.join(root, "docs", "reports", f"import-coffre-station-{DATE}.md"), rr, c, sweep, low, back,
                renders, kb)
    print(f"CHEST_STATION_DONE ok={ok} tris={rr['triangles']} kb={kb}", flush=True)


main()
