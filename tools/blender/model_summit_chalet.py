# model_summit_chalet.py : grand chalet du sommet (DEC-057, docs/design/GRAND_CHALET.md §6), lot GC1.
# Proprietaire : art-blender-artist.
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- <racine> [--no-render]
# Produit :
#   assets/blender/buildings/summit_chalet.blend            UN SEUL fichier pour tout le chalet (une collection par modele,
#                                                           collection "Plan" : volumes des blocs 4 a 11 et reperes)
#   assets/models/buildings/summit_chalet_<id>.fbx          un export par modele (meme origine pour les blocs)
#   assets/models/buildings/summit_chalet_<id>_FICHE.md     fiche d'import par modele + summit_chalet_COMMUN.md
#   assets/models/buildings/summit_chalet_sheet.png         planche de controle (etats 1, 2, 3, 3/4 avec Lea, interieur, volumes)
#   tools/blender/finish_summit_chalet_studio.luau          finition Studio : textures, Parts de collision, repere invisible
#   tools/blender/apply_palette_studio.luau                 regenere (cle Anchor, blocs du chalet sans collision maillee)
# Repere du chalet (Blender, en STUDS pendant la construction, METRES a l'export) : origine = centre de l'emprise 64 x 48,
# au sol ; +X Blender = +X Roblox ; facade cote +Y Blender = -Z Roblox ; +Z Blender = +Y Roblox.
# Chaque bloc porte un repere `_Anchor` (2 micro-tetraedres en (-32 ; -24 ; 0) et (32 ; 24 ; 48) studs) : la boite
# englobante de TOUS les blocs vaut 64 x 48 x 48 studs, donc FinishImport (pivot au centre de la boite, au sol) donne a
# chaque bloc le meme pivot = l'origine du chalet, et la meme echelle (hauteur attendue 48 pour tous).
import bpy, bmesh, sys, os, math, json, datetime, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
from assets_p8 import beam, dome, lantern
from assets_p5 import triangulate

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = K.STUD
TODAY = datetime.date.today().isoformat()

# =========================================================================================================
# Plan d'ensemble (studs, repere Blender). Corps 44 x 30 : X [-22 ; 22], Y [-20 ; 10] (Roblox Z [-10 ; 20]).
# Niveaux : soubassement de pierre 0 -> 9 (dalle a 1,5) ; plancher du 1er niveau de bois a 10 ; murs en madriers 10 -> 20 ;
# ceinture 20 -> 21 ; etage 21 -> 29 ; ailes : sablieres 29 -> 30, toits des ailes (faitage selon Y a X = +-17,7) ;
# nef centrale X [-13 ; 13] : poutres maitresses 28,6 -> 30, murs de combles 30 -> 33, sablieres 33 -> 34, toit a 32 deg
# (faitage selon Y, pignon en facade : la grande baie du bloc 10 s'y loge). Cheminees en (+-18,5 ; -9), sommet a 48.
BX, YF, YB = 22.0, 10.0, -20.0
TS = 2.0                       # epaisseur des murs de pierre
Z_DALLE, Z_B1, Z_ST, Z_F1 = 1.5, 6.0, 9.0, 10.0
Z_L1, Z_CE = 20.0, 21.0         # haut des murs du 1er niveau de bois, haut de la ceinture
Z_L2, Z_WP = 29.0, 30.0         # haut de l'etage (ailes), dessus des sablieres des ailes
Z_NB0 = 28.6                    # dessous des poutres maitresses de la nef (dessus = 30)
Z_TIE0, Z_NP = 32.0, 34.0       # entraits de la nef 32 -> 33, sablieres de la nef 33 -> 34
PITCH = 32.0
TP = math.tan(R(PITCH))
FRONT_POSTS = (-21.4, -13.0, -9.0, -3.0, 3.0, 9.0, 13.0, 21.4)
SIDE_POSTS = (9.4, 2.0, -5.0, -12.0, -19.4)
TREM = (2.5, 20.0, -18.0, -13.5)        # tremie de l'escalier interieur (x0, x1, y0, y1)
CHIMNEYS = ((-18.5, -9.0), (18.5, -9.0))
WING_RIDGE = 17.7
FOOT = (64.0, 48.0, 48.0)               # emprise et hauteur maximale (studs)


def z_nave(x):
    """Dessous des chevrons de la nef (ligne d'egout prolongee au-dela de 13)."""
    return Z_NP + (13.0 - abs(x)) * TP


def z_wing(x):
    return Z_WP + (4.3 - abs(abs(x) - WING_RIDGE)) * TP


# Ouvertures du soubassement (s = position le long du mur : X pour F/B, Y pour L/R)
WIN = dict(w=3.0, sill=3.4, top=7.0, crown=7.7)
ST_OPEN = {
    "F": [dict(c=-15.0, **WIN), dict(c=0.0, w=5.6, sill=1.5, top=7.4, crown=8.3, door=True), dict(c=15.0, **WIN)],
    "B": [dict(c=-15.0, **WIN), dict(c=-6.0, **WIN)],
    "L": [dict(c=2.0, **WIN), dict(c=-10.0, **WIN)],
    "R": [dict(c=2.0, **WIN), dict(c=-10.0, **WIN)],
}
# Fenetres du 1er niveau de bois (bloc 3) par segment entre poteaux
W1 = dict(w=3.2, sill=12.6, top=18.0)
L1_OPEN = {
    "F": {(-20.8, -13.6): dict(c=-17.2, **W1), (-8.4, -3.6): "panel", (-2.4, 2.4): "panel", (3.6, 8.4): "panel",
          (13.6, 20.8): dict(c=17.2, **W1)},
    "B": {(-20.8, -13.6): dict(c=-17.2, **W1), (-8.4, -3.6): dict(c=-6.0, w=3.0, sill=12.6, top=18.0),
          (-2.4, 2.4): dict(c=0.0, w=3.0, sill=12.6, top=18.0), (3.6, 8.4): dict(c=6.0, w=3.0, sill=12.6, top=18.0),
          (13.6, 20.8): dict(c=17.2, **W1)},
    "L": {(2.6, 8.8): dict(c=5.7, **W1), (-4.4, 1.4): dict(c=-1.5, **W1), (-18.8, -12.6): dict(c=-15.7, **W1)},
    "R": {(2.6, 8.8): dict(c=5.7, **W1), (-4.4, 1.4): dict(c=-1.5, **W1), (-18.8, -12.6): dict(c=-15.7, **W1)},
}
# (-11,4 ; -5,6) reste plein sur les cotes : la cheminee du salon (bloc 9) s'y adosse.

OUT = {"F": Vector((0, 1, 0)), "B": Vector((0, -1, 0)), "L": Vector((-1, 0, 0)), "R": Vector((1, 0, 0))}


def stone_run(side):
    return (-BX, BX) if side in ("F", "B") else (YB + TS, YF - TS)


def wpt(side, s, p, z):
    """Point (s le long du mur, p profondeur depuis la face exterieure vers l'interieur, z) -> monde."""
    if side == "F":
        return Vector((s, YF - p, z))
    if side == "B":
        return Vector((s, YB + p, z))
    if side == "R":
        return Vector((BX - p, s, z))
    return Vector((-BX + p, s, z))


# =========================================================================================================
class GAsset(K.Asset):
    """Asset du kit + fil du bois par face (calques gx, gy, gz) pour orienter les UV des textures PBR."""

    def bm(self, key):
        k = key if not self.group else f"{self.group}_{key}"
        new = k not in self.bms
        b = super().bm(key)
        if new:
            for n in ("gx", "gy", "gz"):
                b.faces.layers.float.new(n)
        return b

    def _tag(self, key, verts, g):
        b = self.bm(key)
        lx, ly, lz = (b.faces.layers.float[n] for n in ("gx", "gy", "gz"))
        for f in {f for v in verts if v.is_valid for f in v.link_faces}:
            if f[lx] == 0.0 and f[ly] == 0.0 and f[lz] == 0.0:
                f[lx], f[ly], f[lz] = g.x, g.y, g.z

    def box(self, key, size, loc, rot=(0, 0, 0), bevel=0.0, smooth=False, grain=None):
        verts = super().box(key, size, loc, rot, bevel, smooth)
        if grain is None:
            i = max(range(3), key=lambda k: size[k])
            ax = [0.0, 0.0, 0.0]
            ax[i] = 1.0
            grain = Euler(rot, "XYZ").to_matrix() @ Vector(ax)
        self._tag(key, verts, Vector(grain))
        return verts


def wbox(a, key, side, s0, s1, p0, p1, z0, z1, bevel=0.0, smooth=False, along=False):
    """Boite dans le repere d'un mur. along=True : fil du bois le long du mur."""
    c0, c1 = wpt(side, s0, p0, z0), wpt(side, s1, p1, z1)
    mn = Vector([min(c0[i], c1[i]) for i in range(3)])
    mx = Vector([max(c0[i], c1[i]) for i in range(3)])
    g = None
    if along:
        g = (1, 0, 0) if side in ("F", "B") else (0, 1, 0)
    return a.box(key, tuple(mx - mn), tuple((mn + mx) / 2), bevel=bevel, smooth=smooth, grain=g)


def wprism(a, key, side, prof, p0, p1):
    """Profil (s, z) extrude sur la profondeur [p0 ; p1] d'un mur."""
    if side in ("F", "B"):
        yc = (wpt(side, 0, p0, 0).y + wpt(side, 0, p1, 0).y) / 2
        a.prism(key, prof, abs(p1 - p0), (0, yc, 0))
    else:
        xc = (wpt(side, 0, p0, 0).x + wpt(side, 0, p1, 0).x) / 2
        a.prism(key, prof, abs(p1 - p0), (xc, 0, 0), rot=(0, 0, R(90)))


def pane(a, key, side, pts, p):
    """Vitre a UNE face tournee vers l'exterieur : chaude vue du dehors, invisible du dedans (on voit la montagne)."""
    b = a.bm(key)
    vs = [b.verts.new(wpt(side, s, p, z)) for s, z in pts]
    f = b.faces.new(vs)
    f.normal_update()
    if f.normal.dot(OUT[side]) < 0:
        f.normal_flip()
    a.keep_normals.add(key)


def arc(c, w, top, crown, n=8):
    """Arc segmentaire de (c - w/2, top) a (c + w/2, top), fleche crown - top."""
    h, r = w / 2, crown - top
    rad = (h * h + r * r) / (2 * r)
    zc = crown - rad
    phi = math.asin(h / rad)
    return [(c + rad * math.sin(-phi + 2 * phi * i / n), zc + rad * math.cos(-phi + 2 * phi * i / n)) for i in range(n + 1)]


def anchor(a):
    s = 0.08
    for (x, y, z), d in (((-32.0, -24.0, 0.0), 1.0), ((32.0, 24.0, 48.0), -1.0)):
        v = [(x, y, z), (x + d * s, y, z), (x, y + d * s, z), (x, y, z + d * s)]
        a.faces("Anchor", v, [(0, 2, 1), (0, 1, 3), (0, 3, 2), (1, 2, 3)])


# --- collisions : Parts simples (centre, taille, angle autour de Y Blender), en studs -----------------------------
class Cols(list):
    def add(self, name, mn, mx, roty=0.0):
        mn, mx = Vector(mn), Vector(mx)
        self.append(dict(name=name, c=(mn + mx) / 2, size=mx - mn, roty=roty))

    def add_c(self, name, c, size, roty=0.0):
        self.append(dict(name=name, c=Vector(c), size=Vector(size), roty=roty))


# =========================================================================================================
# BLOC 1 : fondations en pierre (murs a mi-hauteur, ouvertures, escalier d'entree, dalle)
def stone_band(a, side, z0, z1, openings, tops=None, arches=True):
    s0, s1 = stone_run(side)
    cur = s0
    for o in sorted(openings, key=lambda o: o["c"]):
        l, r = o["c"] - o["w"] / 2, o["c"] + o["w"] / 2
        if l > cur:
            wbox(a, "Stone", side, cur, l, 0, TS, z0, z1)
            if tops is not None:
                tops.append((side, cur, l))
        if o["sill"] > z0:
            wbox(a, "Stone", side, l, r, 0, TS, z0, min(z1, o["sill"]))
        if o["top"] < z1 and o["top"] >= z0:
            pts = arc(o["c"], o["w"], o["top"], o["crown"]) if arches else [(l, o["top"]), (r, o["top"])]
            wprism(a, "Stone", side, pts + [(r, z1), (l, z1)], 0, TS)
            if arches:   # cle de voute legerement saillante
                wbox(a, "Stone", side, o["c"] - 0.38, o["c"] + 0.38, -0.08, TS + 0.08, o["crown"] - 0.15,
                     min(z1, o["crown"] + 0.75))
        cur = r
    if cur < s1:
        wbox(a, "Stone", side, cur, s1, 0, TS, z0, z1)
        if tops is not None:
            tops.append((side, cur, s1))


def quoins(a, z0, z1, n):
    h = (z1 - z0) / n
    for sx in (-1, 1):
        for sy, cy in ((1, YF), (-1, YB)):
            for k in range(n):
                lx, ly = (1.9, 1.05) if (k % 2 == 0) else (1.05, 1.9)
                x0, x1 = sorted((sx * BX - sx * lx, sx * (BX + 0.12)))
                y0, y1 = sorted((cy - sy * ly, cy + sy * 0.12))
                a.box("Stone", (x1 - x0, y1 - y0, h - 0.06), ((x0 + x1) / 2, (y0 + y1) / 2, z0 + k * h + h / 2),
                      bevel=0.05)


def build_foundation(a, cols):
    tops = []
    for side in ("F", "B", "L", "R"):
        stone_band(a, side, 0.0, Z_B1, ST_OPEN[side], tops=tops)
        # appuis de fenetre en pierre + neige
        for o in ST_OPEN[side]:
            if o.get("door"):
                continue
            l, r = o["c"] - o["w"] / 2, o["c"] + o["w"] / 2
            wbox(a, "Stone", side, l - 0.3, r + 0.3, -0.32, 0.6, o["sill"] - 0.26, o["sill"], bevel=0.03)
            wbox(a, "Snow", side, l - 0.2, r + 0.2, -0.3, 0.45, o["sill"], o["sill"] + 0.13, bevel=0.04, smooth=True)
    # socle (premiere assise saillante)
    for side in ("F", "B", "L", "R"):
        if side == "F":
            for s0, s1 in ((-BX - 0.2, -6.8), (6.8, BX + 0.2)):
                wbox(a, "Stone", side, s0, s1, -0.2, 0.4, 0.0, 0.8)
        elif side == "B":
            wbox(a, "Stone", side, -BX - 0.2, BX + 0.2, -0.2, 0.4, 0.0, 0.8)
        else:
            wbox(a, "Stone", side, YB - 0.2, YF + 0.2, -0.2, 0.4, 0.0, 0.8)
    quoins(a, 0.8, Z_B1, 4)
    # dalle interieure, perron et marches
    a.box("Stone", (2 * (BX - TS), (YF - TS) - (YB + TS), Z_DALLE), (0, (YF - TS + YB + TS) / 2, Z_DALLE / 2))   # dalle en pierre
    a.box("Stone", (12.0, 3.6, Z_DALLE), (0, YF + 1.8, Z_DALLE / 2), bevel=0.05)
    a.box("Stone", (12.0, 0.8, 1.0), (0, 14.0, 0.5), bevel=0.05)
    a.box("Stone", (12.0, 0.8, 0.5), (0, 14.8, 0.25), bevel=0.05)
    for sx in (-1, 1):   # murets d'echiffre a couronnement incline
        a.prism("Stone", [(10.0, 0.0), (15.2, 0.0), (15.2, 1.0), (13.6, 2.3), (10.0, 2.3)], 0.8, (sx * 6.4, 0, 0),
                rot=(0, 0, R(90)))
        a.box("Snow", (0.6, 3.4, 0.14), (sx * 6.4, 11.8, 2.36), bevel=0.05, smooth=True)
    a.box("Snow", (1.2, 0.5, 0.1), (-4.6, 14.1, 1.05), bevel=0.04, smooth=True)
    # chantier : pierres d'attente sur l'arase et neige sur les murs (cachees par le bloc 2 ensuite)
    rnd = random.Random(7)
    full = [t for t in tops if t[2] - t[1] > 3.0]
    for side, s0, s1 in full:
        wbox(a, "Snow", side, s0 + 0.15, s1 - 0.15, 0.12, TS - 0.12, Z_B1, Z_B1 + 0.12)   # cachee par le bloc 2
    for k in range(7):
        side, s0, s1 = full[k % len(full)]
        ln = rnd.uniform(1.1, 1.6)
        s = rnd.uniform(s0 + 0.3, s1 - 0.3 - ln)
        p = rnd.uniform(0.15, 0.6)
        wbox(a, "Stone", side, s, s + ln, p, p + rnd.uniform(0.75, 1.15), Z_B1, Z_B1 + rnd.uniform(0.4, 0.58))
    # congeres au pied des murs (cotes et arriere, hors des echafaudages et des tas)
    for x in (-19.5, 17.5):
        dome(a, "SnowShade", (x, YB - 0.55, 0.0), 2.3, 0.95, 0.75, seg=8, rings=2)
    for sx, ys in ((-1, (-6.5, 6.0)), (1, (-6.0, 6.5))):
        for y in ys:
            dome(a, "Snow", (sx * (BX + 0.55), y, 0.0), 0.95, 2.2, 0.7, seg=8, rings=2)
    anchor(a)
    # collisions
    cols.add("WallFrontL", (-BX, YF - TS, 0), (-2.8, YF, Z_B1))
    cols.add("WallFrontR", (2.8, YF - TS, 0), (BX, YF, Z_B1))
    cols.add("WallBack", (-BX, YB, 0), (BX, YB + TS, Z_B1))
    cols.add("WallLeft", (-BX, YB + TS, 0), (-BX + TS, YF - TS, Z_B1))
    cols.add("WallRight", (BX - TS, YB + TS, 0), (BX, YF - TS, Z_B1))
    cols.add("Slab", (-BX + TS, YB + TS, 0), (BX - TS, YF, Z_DALLE))
    cols.add("Landing", (-6.8, YF, 0), (6.8, 13.6, Z_DALLE))
    cols.add("Step1", (-6.0, 13.6, 0), (6.0, 14.4, 1.0))
    cols.add("Step2", (-6.0, 14.4, 0), (6.0, 15.2, 0.5))
    for sx in (-1, 1):
        cols.add(f"Cheek{'L' if sx < 0 else 'R'}", (min(sx * 6.0, sx * 6.8), 13.6, 0), (max(sx * 6.0, sx * 6.8), 15.2, 1.0))
    a.meta["Perron (Roblox, studs)"] = "dessus à y = 1,5 ; x de −6 à 6 ; z de −13,6 à −10 ; 2 marches jusqu'à z = −15,2"


# =========================================================================================================
# BLOC 2 : plancher et charpente (soubassement complete a 9 avec arcs, menuiseries sans vitre, plancher, charpente)
def stone_window_frame(a, side, o):
    l, r = o["c"] - o["w"] / 2, o["c"] + o["w"] / 2
    p0, p1 = 0.5, 0.8
    wbox(a, "WoodLight", side, l, l + 0.3, p0, p1, o["sill"], o["top"])
    wbox(a, "WoodLight", side, r - 0.3, r, p0, p1, o["sill"], o["top"])
    wbox(a, "WoodLight", side, l + 0.3, r - 0.3, p0, p1, o["sill"], o["sill"] + 0.25, along=True)
    wbox(a, "WoodLight", side, l + 0.3, r - 0.3, p0, p1, o["top"] - 0.25, o["top"], along=True)
    zm = (o["sill"] + o["top"]) / 2
    wbox(a, "WoodLight", side, o["c"] - 0.07, o["c"] + 0.07, 0.6, 0.7, o["sill"] + 0.25, o["top"] - 0.25)
    wbox(a, "WoodLight", side, l + 0.3, r - 0.3, 0.6, 0.7, zm - 0.07, zm + 0.07, along=True)


def build_frame(a, cols):
    # soubassement de 6 a 9 : arcs segmentaires, cles de voute, chainages d'angle
    for side in ("F", "B", "L", "R"):
        stone_band(a, side, Z_B1, Z_ST, ST_OPEN[side])
        for o in ST_OPEN[side]:
            if not o.get("door"):
                stone_window_frame(a, side, o)
    quoins(a, Z_B1, Z_ST, 3)
    W = "WoodLight"
    # sablieres basses sur la pierre
    a.box(W, (2 * BX, 1.2, 1.0), (0, YF - 0.6, 9.5))
    a.box(W, (2 * BX, 1.2, 1.0), (0, YB + 0.6, 9.5))
    for sx in (-1, 1):
        a.box(W, (1.2, (YF - 1.2) - (YB + 1.2), 1.0), (sx * (BX - 0.6), -5.0, 9.5))
    # solives (portee selon Y) et chevetre de la tremie
    tx0, tx1, ty0, ty1 = TREM
    for k in range(20):
        x = -19.0 + 2.0 * k
        y0 = -18.8 if not (tx0 < x < tx1) else ty1 + 0.5
        a.box(W, (0.5, 8.8 - y0, 0.7), (x, (y0 + 8.8) / 2, 9.35))
    a.box(W, (tx1 - tx0 + 0.5, 0.5, 0.7), ((tx0 + tx1) / 2, ty1 + 0.25, 9.35))
    # plancher du 1er niveau de bois (dessus a 10) autour de la tremie
    D = "WoodDark"
    for (x0, x1, y0, y1) in ((-21.0, 21.0, ty1, 9.0), (-21.0, tx0, -19.0, ty1), (tx1, 21.0, -19.0, ty1), (tx0, tx1, -19.0, ty0)):
        a.box(D, (x1 - x0, y1 - y0, 0.3), ((x0 + x1) / 2, (y0 + y1) / 2, 9.85), grain=(1, 0, 0))
    # poteaux du 1er niveau (10 -> 20) et de l'etage (21 -> 29 ; nef plus haut)
    def post(x, y, z0, z1, s=1.2):
        a.box(W, (s, s, z1 - z0), (x, y, (z0 + z1) / 2), grain=(0, 0, 1))
    for y in (YF - 0.6, YB + 0.6):
        for x in FRONT_POSTS:
            post(x, y, Z_F1, Z_L1)
            if abs(x) > 20:
                post(x, y, Z_CE, Z_L2)
            elif abs(x) == 13.0:
                post(x, y, Z_CE, Z_TIE0 + 1.0)
            else:   # montants du pignon (bloc 10 : la baie s'y loge en facade)
                post(x, y, Z_CE, z_nave(x) - 1.0 - 0.6)
    for sx in (-1, 1):
        for y in SIDE_POSTS[1:-1]:
            post(sx * 21.4, y, Z_F1, Z_L1)
            post(sx * 21.4, y, Z_CE, Z_L2)
            post(sx * 13.0, y, Z_WP, Z_TIE0 + 1.0)            # murs de combles de la nef
        post(sx * 13.0, -5.0, Z_F1, Z_NB0, s=1.4)             # poteaux du salon sous les poutres maitresses
    # ceinture (20 -> 21)
    a.box(W, (2 * BX, 1.2, 1.0), (0, YF - 0.6, 20.5))
    a.box(W, (2 * BX, 1.2, 1.0), (0, YB + 0.6, 20.5))
    for sx in (-1, 1):
        a.box(W, (1.2, (YF - 1.2) - (YB + 1.2), 1.0), (sx * 21.4, -5.0, 20.5))
    # ailes : sablieres, entraits des pignons des ailes, faitieres, poincons
    for sx in (-1, 1):
        a.box(W, (1.2, 32.8, 1.0), (sx * 21.4, -5.0, 29.5))
        for y in (YF - 0.6, -5.0, YB + 0.6):
            a.box(W, (7.2, 1.0, 1.0), (sx * 17.2, y, 29.5))
            post(sx * WING_RIDGE, y, Z_WP, z_wing(WING_RIDGE) - 1.0, s=0.9)
        a.box(W, (1.0, 32.8, 1.0), (sx * WING_RIDGE, -5.0, z_wing(WING_RIDGE) - 0.5))
        # poutres maitresses de la nef (28,6 -> 30), abouts saillants en facade et a l'arriere
        a.box(W, (1.2, 32.8, Z_WP - Z_NB0), (sx * 13.0, -5.0, (Z_WP + Z_NB0) / 2))
        # sablieres de la nef (33 -> 34), prolongees sous les debords du pignon
        a.box(W, (1.2, 36.8, 1.0), (sx * 13.0, -5.0, 33.5))
        a.box(W, (1.0, 36.8, 1.0), (sx * 6.5, -5.0, z_nave(6.5) - 0.5))      # pannes intermediaires
    a.box(W, (1.0, 36.8, 1.0), (0, -5.0, z_nave(0) - 0.5))                    # panne faitiere
    # fermes de la nef (pignon avant, milieu, pignon arriere) : entrait, arbaletriers, poincon, contrefiches
    for y in (YF - 0.6, -5.0, YB + 0.6):
        a.box(W, (26.0, 1.0, 1.0), (0, y, Z_TIE0 + 0.5))
        for sx in (-1, 1):
            beam(a, W, (sx * 12.6, y, z_nave(12.6) - 1.53), (0, y, z_nave(0) - 1.53), 0.8, 0.9)
            beam(a, W, (sx * 0.3, y, Z_TIE0 + 2.2), (sx * 6.5, y, z_nave(6.5) - 1.6), 0.5, 0.5)
        post(0, y, Z_TIE0 + 1.0, z_nave(0) - 1.0, s=0.9)
    # chevrons de la nef (16 paires, debords de 3,4 en facade et a l'arriere)
    off = 0.4 / math.cos(R(PITCH))
    for k in range(16):
        y = -23.0 + 2.4 * k
        for sx in (-1, 1):
            beam(a, W, (sx * 14.2, y, z_nave(14.2) + off), (0, y, z_nave(0) + off), 0.6, 0.8)
    # chevrons des ailes (15 par pan), tremie des cheminees laissee libre
    for k in range(15):
        y = -21.0 + k * 32.0 / 14
        if abs(y + 9.0) < 2.9:
            continue
        for sx in (-1, 1):
            beam(a, W, (sx * 13.4, y, z_wing(13.4) + off), (sx * WING_RIDGE, y, z_wing(WING_RIDGE) + off), 0.6, 0.8)
            beam(a, W, (sx * WING_RIDGE, y, z_wing(WING_RIDGE) + off), (sx * 23.4, y, z_wing(23.4) + off), 0.6, 0.8)
    # consoles sous les debords du pignon (avant et arriere)
    for sy, y0 in ((1, YF - 0.1), (-1, YB + 0.1)):
        for x, za, zb in ((-13.0, 31.0, 32.95), (13.0, 31.0, 32.95), (-6.5, Z_TIE0 + 0.95, z_nave(6.5) - 1.05),
                          (6.5, Z_TIE0 + 0.95, z_nave(6.5) - 1.05), (0.0, 37.6, z_nave(0) - 1.05)):
            beam(a, W, (x, y0, za), (x, y0 + sy * 2.6, zb), 0.45, 0.45)
    anchor(a)
    # collisions
    cols.add("WallFrontL", (-BX, YF - TS, Z_B1), (-2.8, YF, Z_ST))
    cols.add("WallFrontR", (2.8, YF - TS, Z_B1), (BX, YF, Z_ST))
    cols.add("DoorHead", (-2.8, YF - TS, 8.3), (2.8, YF, Z_ST))
    cols.add("WallBack", (-BX, YB, Z_B1), (BX, YB + TS, Z_ST))
    cols.add("WallLeft", (-BX, YB + TS, Z_B1), (-BX + TS, YF - TS, Z_ST))
    cols.add("WallRight", (BX - TS, YB + TS, Z_B1), (BX, YF - TS, Z_ST))
    cols.add("FloorA", (-BX, ty1, Z_ST), (BX, YF, Z_F1))
    cols.add("FloorB", (-BX, YB, Z_ST), (tx0, ty1, Z_F1))
    cols.add("FloorC", (tx1, YB, Z_ST), (BX, ty1, Z_F1))
    cols.add("FloorD", (tx0, YB, Z_ST), (tx1, ty0, Z_F1))
    for sx in (-1, 1):
        cols.add(f"Post{'L' if sx < 0 else 'R'}", (sx * 13.0 - 0.7, -5.7, Z_F1), (sx * 13.0 + 0.7, -4.3, Z_NB0))
    a.meta["Plancher du 1er niveau de bois (Roblox, studs)"] = "dessus à y = 10 ; trémie de l'escalier x de 2,5 à 20, z de 13,5 à 18"


# =========================================================================================================
# BLOC 3 : murs en madriers du 1er niveau, fenetres, porte, entree monumentale couverte, 2 lanternes, 2 sapins en pot,
# escalier interieur (le chalet se visite), lanterne du hall.
def side_posts(side):
    return FRONT_POSTS if side in ("F", "B") else SIDE_POSTS


def l1_window(a, side, l, r, sill, top):
    c = (l + r) / 2
    wbox(a, "WoodLight", side, l, l + 0.3, -0.1, 1.1, sill, top)
    wbox(a, "WoodLight", side, r - 0.3, r, -0.1, 1.1, sill, top)
    wbox(a, "WoodLight", side, l - 0.35, r + 0.35, -0.15, 1.1, top, top + 0.5, along=True)
    wbox(a, "WoodLight", side, l - 0.35, r + 0.35, -0.45, 1.1, sill - 0.3, sill, along=True)
    wbox(a, "Snow", side, l - 0.25, r + 0.25, -0.42, 0.2, sill, sill + 0.14, bevel=0.04, smooth=True)
    wbox(a, "WoodLight", side, c - 0.07, c + 0.07, 0.25, 0.4, sill, top)
    for f in (1 / 3, 2 / 3):
        z = sill + (top - sill) * f
        wbox(a, "WoodLight", side, l + 0.3, r - 0.3, 0.25, 0.4, z - 0.07, z + 0.07, along=True)
    pane(a, "Glass", side, [(l + 0.3, sill), (r - 0.3, sill), (r - 0.3, top), (l + 0.3, top)], 0.32)


def build_ground(a, cols):
    D = "WoodDark"
    for side in ("F", "B", "L", "R"):
        posts = sorted(side_posts(side))
        for p0, p1 in zip(posts, posts[1:]):
            s0, s1 = p0 + 0.6, p1 - 0.6
            o = L1_OPEN[side].get((round(s0, 1), round(s1, 1)))
            if o is None:
                wbox(a, D, side, s0, s1, 0, 1.0, Z_F1, Z_L1, along=True)
            elif o == "panel":   # bas de la grande baie : allege en madriers, vitrage chaud au-dessus du porche
                wbox(a, D, side, s0, s1, 0, 1.0, Z_F1, 15.6, along=True)
                wbox(a, "WoodLight", side, s0, s1, -0.2, 1.1, 15.3, 15.7, along=True)
                c = (s0 + s1) / 2
                wbox(a, "WoodLight", side, c - 0.08, c + 0.08, 0.25, 0.4, 15.7, Z_L1)
                wbox(a, "WoodLight", side, s0, s1, 0.25, 0.4, 17.78, 17.92, along=True)
                pane(a, "Glass", side, [(s0, 15.7), (s1, 15.7), (s1, Z_L1), (s0, Z_L1)], 0.32)
            else:
                l, r = o["c"] - o["w"] / 2, o["c"] + o["w"] / 2
                wbox(a, D, side, s0, l, 0, 1.0, Z_F1, Z_L1, along=True)
                wbox(a, D, side, r, s1, 0, 1.0, Z_F1, Z_L1, along=True)
                wbox(a, D, side, l, r, 0, 1.0, Z_F1, o["sill"], along=True)
                wbox(a, D, side, l, r, 0, 1.0, o["top"], Z_L1, along=True)
                l1_window(a, side, l, r, o["sill"], o["top"])
    # vitres chaudes des fenetres cintrees du soubassement (cadres du bloc 2)
    for side in ("F", "B", "L", "R"):
        for o in ST_OPEN[side]:
            l, r = o["c"] - o["w"] / 2, o["c"] + o["w"] / 2
            if o.get("door"):   # imposte cintree au-dessus de la porte
                pane(a, "Glass", side, arc(o["c"], o["w"], o["top"], o["crown"]), 1.8)
                continue
            pts = [(l, o["sill"] + 0.25), (r, o["sill"] + 0.25)] + list(reversed(arc(o["c"], o["w"], o["top"], o["crown"])))
            pane(a, "Glass", side, pts, 0.62)
    # porte d'entree : cadre, deux vantaux ouverts a plat contre le mur interieur, pentures
    wbox(a, "WoodLight", "F", -2.8, -2.5, 1.6, 2.0, Z_DALLE, 7.4)
    wbox(a, "WoodLight", "F", 2.5, 2.8, 1.6, 2.0, Z_DALLE, 7.4)
    wbox(a, "WoodLight", "F", -2.8, 2.8, 1.6, 2.0, 7.15, 7.55, along=True)
    for sx in (-1, 1):
        s0, s1 = sorted((sx * 2.85, sx * 5.35))
        wbox(a, "Timber", "F", s0, s1, 2.02, 2.24, Z_DALLE + 0.05, 7.1, along=True)
        for z in (2.6, 4.3, 6.0):
            wbox(a, "Timber", "F", s0 + 0.1, s1 - 0.1, 2.24, 2.34, z - 0.2, z + 0.2, along=True)
        for z in (2.6, 6.0):
            e0, e1 = sorted((sx * 2.9, sx * 4.6))
            wbox(a, "Iron", "F", e0, e1, 2.34, 2.4, z - 0.07, z + 0.07, along=True)
        wbox(a, "Iron", "F", sx * 5.0 - 0.08, sx * 5.0 + 0.08, 2.34, 2.46, 4.2, 4.6)
    # entree monumentale couverte : piliers de pierre, poteaux, poutres, jambes de force, ferme, toit enneige
    PY = 12.9
    for sx in (-1, 1):
        a.box("Stone", (1.3, 1.3, 4.7), (sx * 5.0, PY, Z_DALLE + 2.35), bevel=0.06)
        a.box("Stone", (1.6, 1.6, 0.3), (sx * 5.0, PY, 6.35), bevel=0.04)
        a.box("WoodLight", (0.8, 0.8, 2.1), (sx * 5.0, PY, 7.55), grain=(0, 0, 1))
        a.box("WoodLight", (0.8, PY + 0.4 - YF, 0.8), (sx * 5.0, (PY + 0.4 + YF) / 2, 9.0), grain=(0, 1, 0))
        beam(a, "WoodLight", (sx * 5.0, PY, 7.3), (sx * 3.6, PY, 8.7), 0.35, 0.35)
        beam(a, "WoodLight", (sx * 5.0, PY - 0.1, 7.3), (sx * 5.0, PY - 1.5, 8.7), 0.35, 0.35)
    a.box("WoodLight", (12.0, 0.8, 0.8), (0, PY, 9.0), grain=(1, 0, 0))
    tr = math.tan(R(40))
    zu = lambda x: 9.4 + (6.0 - abs(x)) * tr
    y0, y1 = YF, 14.2
    ln = 6.75 / math.cos(R(40))
    for sx in (-1, 1):
        rot = (0, sx * R(40), 0)
        nrm = Vector((sx * math.sin(R(40)), 0, math.cos(R(40))))
        base = Vector((sx * 3.375, (y0 + y1) / 2, zu(3.375)))
        a.box("WoodLight", (ln, y1 - y0, 0.35), base + nrm * 0.175, rot, grain=(0, 1, 0))
        a.box("Snow", (ln + 0.25, y1 - y0 + 0.2, 0.6), base + nrm * 0.62 + Vector((sx * 0.1, 0.1, 0)), rot, bevel=0.14, smooth=True)
        for y in (10.9,):   # chevron sous le voligeage (la ferme de facade porte l'avant)
            beam(a, "WoodLight", (sx * 6.6, y, zu(6.6) - 0.3), (0, y, zu(0) - 0.3), 0.4, 0.5)
        beam(a, "WoodLight", (sx * 6.9, y1 + 0.12, zu(6.9) + 0.1), (0, y1 + 0.12, zu(0) + 0.45), 0.25, 0.9)   # planches de rive
        beam(a, "WoodLight", (sx * 5.6, PY, 9.85), (0, PY, zu(0) - 0.55), 0.5, 0.6)                           # arbaletriers
        beam(a, "WoodLight", (sx * 0.2, PY, 10.9), (sx * 2.8, PY, zu(2.8) - 0.75), 0.35, 0.35)               # contrefiches
        for k in range(6):   # stalactites sous le bord de neige
            y = 10.7 + k * 0.62 + 0.15 * math.sin(k * 2.3 + sx)
            h = 0.45 + 0.4 * (0.5 + 0.5 * math.sin(k * 1.7 + 1.3 * sx))
            a.cone("SnowShade", 0.1, h, (sx * 7.05, y, zu(7.05) + 0.15), rot=(R(180), 0, 0), seg=4, smooth=False)
    a.box("WoodLight", (0.6, 0.6, zu(0) - 0.6 - 9.4), (0, PY, (9.4 + zu(0) - 0.6) / 2), grain=(0, 0, 1))   # poincon
    a.cyl("Snow", 0.42, y1 - y0 + 0.2, (0, y0, zu(0) + 0.85), rot=(R(-90), 0, 0), seg=8)
    # deux lanternes sur les piliers (potence de fer), deux petits sapins en pot
    for sx in (-1, 1):
        a.box("Iron", (0.12, 0.75, 0.12), (sx * 5.0, PY + 0.95, 5.55))
        a.box("Iron", (0.06, 0.06, 0.3), (sx * 5.0, PY + 1.25, 5.35))
        lantern(a, (sx * 5.0, PY + 1.25, 4.0), 0.85)
        x, y, z = sx * 4.0, 10.9, Z_DALLE
        a.cyl("WoodDark", 0.55, 0.85, (x, y, z), seg=10, r2=0.64, smooth=False)
        a.cyl("Iron", 0.6, 0.08, (x, y, z + 0.6), seg=10, smooth=False)
        a.cyl("Snow", 0.56, 0.08, (x, y, z + 0.82), seg=10, smooth=False)
        a.cone("Fir", 0.72, 1.9, (x, y, z + 0.88), seg=10, star=0.25, smooth=False)
        a.cone("Fir", 0.52, 1.45, (x, y, z + 1.75), seg=10, star=0.25, twist=R(18), smooth=False)
        a.cone("Snow", 0.28, 0.55, (x, y, z + 2.75), seg=8, star=0.2, smooth=False)
    # escalier interieur (bas contre le mur de droite, arrivee au 1er niveau au milieu du mur du fond)
    tx0, tx1, ty0, ty1 = TREM
    n, rise = 17, (Z_F1 - Z_DALLE) / 17
    run = (tx1 - tx0) / n
    zs = lambda x: Z_DALLE + (tx1 - x) / (tx1 - tx0) * (Z_F1 - Z_DALLE)
    for i in range(1, n + 1):   # marches ouvertes (epaisseur 0,35) entre deux limons
        a.box("WoodLight", (run + 0.08, ty1 - ty0 - 0.6, 0.35), (tx1 - (i - 0.5) * run, (ty0 + ty1) / 2, Z_DALLE + i * rise - 0.175),
              grain=(0, 1, 0))
    for y in (ty0 + 0.15, ty1 - 0.15):
        beam(a, "WoodLight", (tx1, y, zs(tx1) - 0.1), (tx0, y, zs(tx0) - 0.1), 0.3, 1.2)
    hy = ty1 - 0.25   # main courante cote vide, au-dessus du bord des marches (sous la tremie, jamais sous le plancher)
    for x in (3.2, 8.5, 14.0):
        a.box("WoodLight", (0.3, 0.3, 3.4), (x, hy, zs(x) + 1.7), grain=(0, 0, 1))
    beam(a, "WoodLight", (2.9, hy, zs(2.9) + 3.3), (14.6, hy, zs(14.6) + 3.3), 0.25, 0.3)
    # garde-corps de la tremie au 1er niveau
    for x in (2.7, 6.2, 9.7, 13.2, 16.7, 19.85):
        a.box("WoodLight", (0.3, 0.3, 3.4), (x, ty1 + 0.2, Z_F1 + 1.7), grain=(0, 0, 1))
    a.box("WoodLight", (tx1 - tx0, 0.25, 0.25), ((tx0 + tx1) / 2, ty1 + 0.2, Z_F1 + 3.3), grain=(1, 0, 0))
    a.box("WoodLight", (tx1 - tx0, 0.2, 0.2), ((tx0 + tx1) / 2, ty1 + 0.2, Z_F1 + 1.7), grain=(1, 0, 0))
    # lanterne du hall (pendue a une solive)
    a.box("Iron", (0.08, 0.08, 1.3), (-7.0, -3.0, Z_ST - 0.65))
    lantern(a, (-7.0, -3.0, 6.2), 1.0)
    anchor(a)
    # collisions
    cols.add("WallFront", (-BX, YF - 1.0, Z_F1), (BX, YF, Z_L1))
    cols.add("WallBack", (-BX, YB, Z_F1), (BX, YB + 1.0, Z_L1))
    cols.add("WallLeft", (-BX, YB + 1.0, Z_F1), (-BX + 1.0, YF - 1.0, Z_L1))
    cols.add("WallRight", (BX - 1.0, YB + 1.0, Z_F1), (BX, YF - 1.0, Z_L1))
    L = math.hypot(tx1 - tx0, Z_F1 - Z_DALLE)
    th = math.atan2(Z_F1 - Z_DALLE, tx1 - tx0)
    mid = Vector(((tx0 + tx1) / 2, (ty0 + ty1) / 2, (Z_DALLE + Z_F1) / 2))
    nrm = Vector((math.sin(th), 0, math.cos(th)))
    cols.add_c("StairRamp", mid - nrm * 0.5, (L, ty1 - ty0, 1.0), roty=th)
    cols.add("Railing", (tx0, ty1, Z_F1), (tx1, ty1 + 0.4, Z_F1 + 3.4))
    for sx in (-1, 1):
        cols.add(f"Pillar{'L' if sx < 0 else 'R'}", (sx * 5.0 - 0.65, PY - 0.65, Z_DALLE), (sx * 5.0 + 0.65, PY + 0.65, 6.5))
        cols.add(f"Pot{'L' if sx < 0 else 'R'}", (sx * 4.0 - 0.6, 10.3, Z_DALLE), (sx * 4.0 + 0.6, 11.5, Z_DALLE + 1.6))
    a.meta["Lanternes (PointLight, Roblox, studs)"] = ("centres des verres `_Light` : (−5 ; 4,4 ; −14,15) et (5 ; 4,4 ; −14,15) "
                                                     "(porche), (−7 ; 6,7 ; 3) (hall)")
    a.meta["Porte (Roblox, studs)"] = "passage libre x de −2,5 à 2,5, sol à y = 1,5, hauteur libre 5,9 (vantaux ouverts contre le mur intérieur)"
    a.meta["Escalier intérieur (Roblox, studs)"] = "bas en (19,5 ; 1,5 ; 15,75), haut en (2,5 ; 10 ; 15,75), largeur 4,5 (z de 13,5 à 18)"


# =========================================================================================================
# Elements temporaires (retires au bloc 10)
def build_scaffold(a, cols):
    """Module d'echafaudage 8 x 3,6 x 20 ; cote mur = +Y Blender (-Z Roblox) ; echelle et diagonales cote exterieur."""
    I, Wd = "Iron", "WoodLight"
    hx, hy = 3.85, 1.65
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box(I, (0.24, 0.24, 20.0), (sx * hx, sy * hy, 10.0), grain=(0, 0, 1))
    lifts = (6.5, 13.0, 19.4)
    for z in lifts:
        for sy in (-1, 1):
            a.box(I, (8.0, 0.2, 0.2), (0, sy * hy, z - 0.3))
        for sx in (-1, 1):
            a.box(I, (0.2, 3.5, 0.2), (sx * hx, 0, z - 0.3))
        for y in (-1.1, 0.0, 1.1):
            a.box(Wd, (8.0, 1.0, 0.15), (0, y, z - 0.075), grain=(1, 0, 0))
    for z in (9.5, 16.0, 19.9):
        a.box(I, (8.0, 0.2, 0.2), (0, -hy - 0.12, z))
    for z0, z1, d in ((0.5, 6.1, 1), (6.9, 12.6, -1), (13.4, 19.0, 1)):
        beam(a, I, (-d * hx, -hy - 0.12, z0), (d * hx, -hy - 0.12, z1), 0.14, 0.14)
    for sx in (-1, 1):
        beam(a, Wd, (2.8 + sx * 0.45, -0.6, 0.0), (2.8 + sx * 0.45, -0.2, 7.0), 0.14, 0.1)
    for k in range(5):
        z = 1.2 + k * 1.2
        a.box(Wd, (0.9, 0.08, 0.1), (2.8, -0.6 + 0.4 * z / 7.0, z), grain=(1, 0, 0))
    a.box("Snow", (7.9, 3.2, 0.12), (0, 0, 19.46))


def build_piles_a(a, cols):
    """Tas de pierres de taille : 2 palettes de bois chargees, quelques blocs poses dans la neige. 8 x 6 x 3."""
    rnd = random.Random(11)
    for px in (-2.05, 2.05):
        for dx in (-1.6, 0.0, 1.6):
            a.box("WoodLight", (0.4, 5.6, 0.35), (px + dx, 0, 0.175), grain=(0, 1, 0))
        a.box("WoodLight", (3.8, 5.6, 0.15), (px, 0, 0.425), grain=(0, 1, 0))
        k = 0
        for layer, (nx, ny) in enumerate(((2, 3), (2, 2))):
            for i in range(nx):
                for j in range(ny):
                    if layer == 1 and (i + j + int(px > 0)) % 3 == 2:
                        continue
                    x = px + (i - (nx - 1) / 2) * 1.75 + rnd.uniform(-0.06, 0.06)
                    y = (j - (ny - 1) / 2) * (1.75 if layer == 0 else 1.8) + rnd.uniform(-0.06, 0.06)
                    a.box("Stone", (1.62, 1.6, 0.95), (x, y, 0.5 + layer * 0.97 + 0.475), rot=(0, 0, R(rnd.uniform(-4, 4))))
                    k += 1
    for x, y, rz in ((-3.4, 2.9, 20), (3.5, -2.85, -12), (0.0, 2.75, 7)):
        a.box("Stone", (1.5, 0.9, 0.7), (x, y * 0.97, 0.35), rot=(0, 0, R(rz)))


def build_piles_b(a, cols):
    """Pile de rondins sur 2 traverses : 6 + 5 + 4 grumes de 7,6. 8 x 6 x 3."""
    rnd = random.Random(5)
    for x in (-2.6, 2.6):
        a.box("Timber", (0.5, 6.0, 0.3), (x, 0, 0.15), grain=(0, 1, 0))
    r = 0.45
    for layer, nlog in enumerate((6, 5, 4)):
        for i in range(nlog):
            y = (i - (nlog - 1) / 2) * 0.92
            z = 0.3 + r + layer * 0.79
            ln = 7.6 - rnd.uniform(0.0, 0.6)
            x0 = rnd.uniform(-0.25, 0.25)
            a.cyl("Bark", r * rnd.uniform(0.92, 1.04), ln, (x0 - ln / 2, y, z), rot=(0, R(90), 0), seg=7, smooth=True)


# =========================================================================================================
ASSETS = [
    dict(id="summit_chalet_01_foundation", name="MET_SummitChalet_01_Foundation", title="Grand chalet, bloc 1 : fondations en pierre",
         fn=build_foundation, budget=2500, parts=8, block=1, spec="44 × 36 × 6"),
    dict(id="summit_chalet_02_frame", name="MET_SummitChalet_02_Frame", title="Grand chalet, bloc 2 : plancher et charpente",
         fn=build_frame, budget=4500, parts=14, block=2, spec="44 × 30 × 40"),
    dict(id="summit_chalet_03_ground", name="MET_SummitChalet_03_Ground", title="Grand chalet, bloc 3 : murs du rez et entrée",
         fn=build_ground, budget=5500, parts=16, block=3, spec="46 × 36 × 18"),
    dict(id="summit_chalet_scaffold_a", name="MET_SummitChalet_Scaffold_A", title="Grand chalet : module d'échafaudage (temporaire)",
         fn=build_scaffold, budget=500, parts=3, block=None, spec="8 × 4 × 20"),
    dict(id="summit_chalet_piles_a", name="MET_SummitChalet_Piles_A", title="Grand chalet : tas de pierres de taille (temporaire)",
         fn=build_piles_a, budget=400, parts=2, block=None, spec="8 × 6 × 3"),
    dict(id="summit_chalet_piles_b", name="MET_SummitChalet_Piles_B", title="Grand chalet : pile de rondins (temporaire)",
         fn=build_piles_b, budget=400, parts=2, block=None, spec="8 × 6 × 3"),
]
# Poses proposees des elements temporaires (studs, repere Blender du chalet ; angle autour de Z Blender)
PLACEMENTS = {
    "summit_chalet_scaffold_a": [("S1, côté gauche, arrière", (-24.2, -14.0), -90), ("S2, côté droit, arrière", (24.2, -14.0), 90),
                                 ("S3, mur du fond, gauche", (-11.0, -22.2), 0), ("S4, mur du fond, droite", (9.0, -22.2), 0)],
    "summit_chalet_piles_a": [("tas de pierres, côté gauche", (-28.0, -3.0), 90)],
    "summit_chalet_piles_b": [("pile de rondins, côté droit", (28.0, -4.0), 90)],
}

# Textures PBR deja envoyees (Poly Haven CC0, copies _met) : taille reelle d'une image (m) et IDs Roblox
TEX = {
    "WoodDark": ("wood_plank_wall", 2.33, ("117065670730789", "112264497717864", "74853260293236")),
    "WoodLight": ("rough_wood", 1.0, ("74725062607424", "137362725913208", "76947827820908")),
    "Stone": ("rustic_stone_wall_02", 1.5, ("130650596302026", "133584089845373", "82038028687924")),
}
GRAIN_U = {"WoodDark"}   # planches de wood_plank_wall le long de U ; fil de rough_wood le long de V


def to_metres(a):
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co * U
    triangulate(a)


def build_objects(a, coll):
    objs = []
    for key in sorted(a.bms):
        b = a.bms[key]
        if any(v.co.z < -1e-4 for v in b.verts):
            geom = list(b.verts) + list(b.edges) + list(b.faces)
            bmesh.ops.bisect_plane(b, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
        if key not in a.keep_normals:
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.normal_update()
        for e in b.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
        uv = b.loops.layers.uv.verify()
        base = key.rsplit("_", 1)[-1]
        tile = TEX[base][1] if base in TEX else 2.0
        lx, ly, lz = (b.faces.layers.float[n] for n in ("gx", "gy", "gz"))
        for f in b.faces:
            n = f.normal
            t = None
            g = Vector((f[lx], f[ly], f[lz]))
            if base in ("WoodDark", "WoodLight") and g.length > 0.5:
                t = g - n * n.dot(g)
                t = t.normalized() if t.length > 0.35 else None
            if t is None:
                ax = max(range(3), key=lambda i: abs(n[i]))
                for loop in f.loops:
                    c = loop.vert.co
                    loop[uv].uv = ((c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y))
                    loop[uv].uv = (loop[uv].uv[0] / tile, loop[uv].uv[1] / tile)
            else:
                bt = n.cross(t)
                for loop in f.loops:
                    c = loop.vert.co
                    s, r = c.dot(t) / tile, c.dot(bt) / tile
                    loop[uv].uv = (s, r) if base in GRAIN_U else (r, s)
        oname = f"{a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        b.to_mesh(me)
        me.materials.append(K.material(base))
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs


def measure(objs, skip_anchor=False):
    use = [o for o in objs if not (skip_anchor and o.name.endswith("_Anchor"))]
    mn, mx = K.world_bbox(use)
    return dict(triangles=sum(K.tri_count(o) for o in objs), parts={o.name: K.tri_count(o) for o in objs},
                dims=[round(x, 3) for x in (mx - mn)], min=[round(x, 3) for x in mn], max=[round(x, 3) for x in mx])


C_RB = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))   # Blender -> Roblox


def rb_cf(c, rot3):
    """Centre (studs Blender) + rotation Blender -> composantes d'un CFrame Roblox (12 nombres)."""
    p = C_RB @ Vector(c)
    m = C_RB @ rot3 @ C_RB.transposed()
    vals = [p.x, p.y, p.z] + [m[i][j] for i in range(3) for j in range(3)]
    return ", ".join(f"{v:.4f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0" for v in vals)


def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")


# =========================================================================================================
def make_pbr(key):
    tex, tile, _ = TEX[key]
    d = os.path.join(root, "assets", "textures", "polyhaven", tex)
    m = bpy.data.materials.new(f"M_{key}_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def img(name, color):
        im = bpy.data.images.load(os.path.join(d, f"{tex}_{name}_1k_met.png"), check_existing=True)
        if not color:
            try:
                im.colorspace_settings.name = "Non-Color"
            except Exception:
                pass
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = im
        return node
    c = img("diff", True)
    nt.links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
    r = img("rough", False)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    nn = img("nor_gl", False)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def emissive(name, hexc, strength=2.0):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*K.hex_rgb(hexc), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Emission Color"].default_value = col
    b.inputs["Emission Strength"].default_value = strength
    return m


def ghost_box(coll, name, mn, mx, mat):
    mn, mx = Vector(mn) * U, Vector(mx) * U
    v = [(x, y, z) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return ghost_mesh(coll, name, v, f, mat)


def ghost_prism_y(coll, name, x0, x1, xa, z0, za, y0, y1, mat):
    """Toit a deux pans : base x0..x1 a z0, faite en xa a za, de y0 a y1 (studs)."""
    pts = [(x0, z0), (x1, z0), (xa, za)]
    v = [(x * U, y * U, z * U) for y in (y0, y1) for x, z in pts]
    f = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    return ghost_mesh(coll, name, v, f, mat)


def ghost_mesh(coll, name, v, f, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    mod = ob.modifiers.new("Wire", "WIREFRAME")
    mod.thickness = 0.06
    return ob


def build_plan(coll):
    trunk = emissive("M_Plan_Tronc", "6FD0FF", 3.0)
    annex = emissive("M_Plan_Amenagement", "FFB65C", 3.0)
    mark = emissive("M_Plan_Repere", "FF3B3B", 4.0)
    ghost_box(coll, "Plan_04_Terrace_L", (-30, 10, 0), (-8.5, 24, 5), annex)
    ghost_box(coll, "Plan_04_Terrace_R", (8.5, 10, 0), (30, 24, 5), annex)
    ghost_box(coll, "Plan_04_Belvedere", (-30, 18, 0), (-22, 24, 7), annex)
    ghost_box(coll, "Plan_05_Floor", (-22, -20, 21), (22, 10, 29), trunk)
    ghost_box(coll, "Plan_05_Attic", (-13, -20, 29), (13, 10, 34), trunk)
    for sx in (-1, 1):
        ghost_box(coll, f"Plan_05_BalconyL1_{sx}", (min(sx * 13.6, sx * 21.4), 10, 10), (max(sx * 13.6, sx * 21.4), 13, 13.5), trunk)
        ghost_box(coll, f"Plan_05_BalconyL2_{sx}", (min(sx * 13.6, sx * 21.4), 10, 21), (max(sx * 13.6, sx * 21.4), 13, 24.5), trunk)
        ghost_box(coll, f"Plan_05_BalconySide_{sx}", (min(sx * 22, sx * 25), 2.6, 10), (max(sx * 22, sx * 25), 8.8, 13.5), trunk)
        ghost_prism_y(coll, f"Plan_06_WingRoof_{sx}", sx * 13.0, sx * 23.8, sx * WING_RIDGE, 28.8, 34.6, -21.8, 11.8, trunk)
        ghost_box(coll, f"Plan_08_Chimney_{sx}", (sx * 18.5 - 2.5, -11.5, 31.0), (sx * 18.5 + 2.5, -6.5, 48.0), trunk)
    ghost_prism_y(coll, "Plan_06_NaveRoof", -14.6, 14.6, 0.0, 33.0, 44.6, -23.6, 13.6, trunk)
    ghost_box(coll, "Plan_07_Spa", (17, 12.5, 1.5), (29, 22.5, 5.0), annex)
    ghost_box(coll, "Plan_09_Lounge", (-20, -18, 10), (20, 8, 31), annex)
    ghost_box(coll, "Plan_10_Glass", (-9, 9.6, 21), (9, 10.4, 42), trunk)
    ghost_box(coll, "Plan_11_Suite", (-20, -18, 21), (20, -4, 33), annex)
    markers = {"Smoke_1": (-18.5, -9.0, 48.0), "Smoke_2": (18.5, -9.0, 48.0), "Steam": (23.0, 17.5, 5.0), "Hearth": (-19.0, -9.0, 11.0)}
    for nm, p in markers.items():
        e = bpy.data.objects.new(nm, None)
        e.empty_display_type = "SPHERE"
        e.empty_display_size = 0.4
        e.location = Vector(p) * U
        coll.objects.link(e)
        me = bpy.data.meshes.new("Mark_" + nm)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.6 * U, matrix=Matrix.Translation(Vector(p) * U))
        bm.to_mesh(me)
        me.materials.append(mark)
        ob = bpy.data.objects.new("Mark_" + nm, me)
        coll.objects.link(ob)
    return markers


# =========================================================================================================
def path_check(objs):
    """Passage d'un avatar : rayons horizontaux le long du chemin d'entree (hors vitres, lumieres, neige, sapins)."""
    solid = [o for o in objs if o.name.rsplit("_", 1)[-1] not in ("Glass", "Light", "Snow", "SnowShade", "Fir", "Anchor")]
    bm = bmesh.new()
    for o in solid:
        tmp = bmesh.new()
        tmp.from_mesh(o.data)
        tmp.transform(o.matrix_world)
        me = bpy.data.meshes.new("tmp")
        tmp.to_mesh(me)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        tmp.free()
    tree = BVHTree.FromBMesh(bm)
    hits, rays = [], 0
    def seg(p0, p1, zs, lat, label):
        nonlocal rays
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0)
        L = d.length
        dn = d.normalized()
        side = dn.cross(Vector((0, 0, 1))).normalized()
        for dz in zs:
            for dl in lat:
                o = (p0 + side * dl + Vector((0, 0, dz))) * U
                h = tree.ray_cast(o, dn, L * U)
                rays += 1
                if h[0] is not None:
                    hits.append(f"{label} (h {dz}, {dl:+}) : {tuple(round(c / U, 2) for c in h[0])}")
    # dehors -> marches -> perron -> porte -> hall (sol a 1,5 ; avatar 2 de large, 5,6 de haut)
    seg((0, 20.0, 0.6), (0, 15.6, 0.6), (0.2, 2.5, 5.0), (-1.0, 0.0, 1.0), "approche")
    seg((0, 13.0, 1.7), (0, -4.0, 1.7), (0.2, 2.5, 5.4), (-1.6, 0.0, 1.6), "porte et hall")
    seg((0, -4.0, 1.7), (18.5, -11.5, 1.7), (0.2, 2.5, 5.4), (-0.8, 0.8), "hall vers le bas de l'escalier")
    # le long de l'escalier (au-dessus des marches) puis sur le plancher du 1er niveau
    tx0, tx1, ty0, ty1 = TREM
    zs = lambda x: Z_DALLE + (tx1 - x) / (tx1 - tx0) * (Z_F1 - Z_DALLE)
    p0, p1 = Vector((19.0, -15.75, zs(19.0) + 0.6)), Vector((3.0, -15.75, zs(3.0) + 0.6))
    seg(p0, p1, (0.0, 2.5, 5.0), (-1.2, 0.0, 1.2), "escalier")
    seg((2.0, -15.75, 10.2), (-8.0, 0.0, 10.2), (0.2, 2.5, 5.4), (-1.0, 0.0, 1.0), "palier vers le 1er niveau")
    bm.free()
    return rays, hits


def closed_check(objs):
    """Ilots fermes : volume signe positif (faces vers l'exterieur). Les vitres a une face (Glass) sont exclues."""
    bad, total = [], 0
    for o in objs:
        if o.name.endswith("_Glass"):
            continue
        b = bmesh.new()
        b.from_mesh(o.data)
        isl = []
        seen = set()
        for f in b.faces:
            if f.index in seen:
                continue
            stack, comp = [f], []
            seen.add(f.index)
            while stack:
                g = stack.pop()
                comp.append(g)
                for e in g.edges:
                    for h in e.link_faces:
                        if h.index not in seen:
                            seen.add(h.index)
                            stack.append(h)
            isl.append(comp)
        for comp in isl:
            total += 1
            vol = sum(f.verts[0].co.dot(f.verts[1].co.cross(f.verts[2].co)) for f in comp if len(f.verts) == 3) / 6
            if vol <= 0:
                bad.append(f"{o.name} (volume {vol:.5f})")
        b.free()
    return total, bad


# =========================================================================================================
def main():
    sc = K.reset_scene()
    blend = os.path.join(root, "assets", "blender", "buildings", "summit_chalet.blend")
    mdir = os.path.join(root, "assets", "models", "buildings")
    os.makedirs(os.path.dirname(blend), exist_ok=True)
    built = {}
    for info in ASSETS:
        coll = bpy.data.collections.new(info["name"])
        sc.collection.children.link(coll)
        a = GAsset(info["name"])
        cols = Cols()
        info["fn"](a, cols)
        to_metres(a)
        objs = build_objects(a, coll)
        built[info["id"]] = dict(objs=objs, cols=cols, meta=a.meta, coll=coll,
                                 src=measure(objs), vis=measure(objs, skip_anchor=True))
        print("BUILT", info["id"], built[info["id"]]["src"]["triangles"], flush=True)
    # exports FBX (materiaux simples du kit : le 3D Importer ne garde pas les couleurs)
    for info in ASSETS:
        fbx = os.path.join(mdir, info["id"] + ".fbx")
        bpy.ops.object.select_all(action="DESELECT")
        for o in built[info["id"]]["objs"]:
            o.select_set(True)
        bpy.context.view_layer.objects.active = built[info["id"]]["objs"][0]
        bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                                 axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                                 use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO")
    # controles dans Blender : passage, faces
    allobjs = [o for i in ("summit_chalet_01_foundation", "summit_chalet_02_frame", "summit_chalet_03_ground") for o in built[i]["objs"]]
    glass_in = 0
    for o in allobjs:
        if o.name.endswith("_Glass"):
            for poly in o.data.polygons:
                c = poly.center / U
                out = Vector((0, 1 if c.y > -5 else -1, 0)) if abs(c.y + 5.0) / 15.0 > abs(c.x) / 22.0 else Vector((1 if c.x > 0 else -1, 0, 0))
                glass_in += poly.normal.dot(out) <= 0
    print(f"GLASS_CHECK faces_vers_l_interieur={glass_in}", flush=True)
    rays, hits = path_check(allobjs)
    print(f"PATH_CHECK rayons={rays} obstacles={len(hits)}", flush=True)
    for h in hits:
        print("  OBSTACLE", h, flush=True)
    faces = {}
    for info in ASSETS:
        faces[info["id"]] = closed_check(built[info["id"]]["objs"])
        print(f"FACES {info['id']} ilots={faces[info['id']][0]} inverses={len(faces[info['id']][1])}", flush=True)
    # materiaux PBR (rendus et .blend seulement), plan d'ensemble, personnage de reference
    pbr = {k: make_pbr(k) for k in TEX}
    for b in built.values():
        for o in b["objs"]:
            k = o.name.rsplit("_", 1)[-1]
            if k in pbr:
                o.data.materials[0] = pbr[k]
            if k in ("Glass", "Anchor"):
                o.visible_shadow = False
            if k == "Glass":
                for m in o.data.materials:
                    m.use_backface_culling = True
    plan = bpy.data.collections.new("Plan_Blocs_04_a_11")
    sc.collection.children.link(plan)
    markers = build_plan(plan)
    ref = bpy.data.collections.new("Reference_Lea_5_6_studs")
    sc.collection.children.link(ref)
    lea = []
    lea_fbx = os.path.join(root, "assets", "models", "characters", "npc_lea.fbx")
    if os.path.exists(lea_fbx):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=lea_fbx, axis_forward="-Z", axis_up="Y")
        lea = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        for o in [o for o in bpy.data.objects if o not in before]:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            ref.objects.link(o)
        mn, mx = K.world_bbox(lea)
        off = Vector((-(mn.x + mx.x) / 2 + 3.2 * U, -(mn.y + mx.y) / 2 + 17.2 * U, -mn.z))
        for o in lea:
            o.matrix_world = Matrix.Translation(off) @ o.matrix_world
        lmn, lmx = K.world_bbox(lea)
        print(f"LEA hauteur {fr((lmx.z - lmn.z) / U)} studs", flush=True)
    # placements des temporaires dans le .blend (copies liees, pour la lecture des etats)
    temp = bpy.data.collections.new("Poses_temporaires")
    sc.collection.children.link(temp)
    for aid, poses in PLACEMENTS.items():
        for k, (label, (x, y), deg) in enumerate(poses):
            for o in built[aid]["objs"]:
                c = o.copy()
                c.name = f"{o.name}_pose{k + 1}"
                c.matrix_world = Matrix.Translation(Vector((x * U, y * U, 0))) @ Matrix.Rotation(R(deg), 4, "Z")
                temp.objects.link(c)
                built[aid].setdefault("poses", []).append(c)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    try:
        bpy.ops.file.make_paths_relative()
        bpy.ops.wm.save_mainfile()
    except Exception as e:
        print("chemins relatifs :", e, flush=True)
    if DO_RENDER:
        render_sheet(sc, built, plan, lea, temp)
    # etat du .blend a l'ouverture : chalet au bloc 3 avec ses temporaires poses ; modules d'origine caches
    for info in ASSETS:
        c = built[info["id"]]["coll"]
        c.hide_render = info["block"] is None
        c.hide_viewport = info["block"] is None
    temp.hide_render = temp.hide_viewport = False
    plan.hide_render = False
    bpy.ops.wm.save_mainfile()
    # relecture des FBX dans une scene vide
    reread = {}
    for info in ASSETS:
        K.reset_scene()
        fbx = os.path.join(mdir, info["id"] + ".fbx")
        bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
        back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        r = measure(back)
        r["vis"] = measure(back, skip_anchor=True)
        r["fbx_kb"] = os.path.getsize(fbx) // 1024
        reread[info["id"]] = r
    write_docs(built, reread, faces, (rays, hits), markers)


# =========================================================================================================
def render_sheet(sc, built, plan, lea, temp):
    import numpy as np
    K.setup_render(sc, res=(720, 540), samples=32)
    K.add_ground(sc, 4000 * U)
    sun = next(o for o in sc.objects if o.type == "LIGHT")
    sun.rotation_euler = (R(52), 0, R(-140))
    tmp = os.path.join(os.environ.get("TEMP", root), "met_summit_sheet")
    os.makedirs(tmp, exist_ok=True)
    B = {k: built[k]["coll"] for k in built}
    order = ["summit_chalet_01_foundation", "summit_chalet_02_frame", "summit_chalet_03_ground"]
    for k in B:
        B[k].hide_render = True
    plan.hide_render = True
    temp.hide_render = False
    ref = bpy.data.collections.get("Reference_Lea_5_6_studs")
    ref.hide_render = True
    # boite de cadrage commune aux etats (sans les reperes Anchor)
    vis = [o for k in order for o in built[k]["objs"] if not o.name.endswith("_Anchor")]
    vis += [o for k in ("summit_chalet_scaffold_a", "summit_chalet_piles_a", "summit_chalet_piles_b") for o in built[k].get("poses", [])]
    mn, mx = K.world_bbox(vis)
    panels = []
    def shot(name, direction, bmn, bmx, lens=40, margin=1.02):
        for o in [o for o in sc.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(o)
        K.frame_camera(sc, bmn, bmx, direction=direction, lens=lens, margin=margin, aspect=720 / 540)
        p = os.path.join(tmp, name + ".png")
        K.render_to(sc, p)
        panels.append(p)
    view = (-0.95, 1.35, 0.62)
    for i in range(3):
        B[order[i]].hide_render = False
        shot(f"etat{i + 1}", view, mn, mx, lens=50, margin=0.74)
    # 3/4 avant droit, Lea (5,6 studs) au pied des marches
    ref.hide_render = False
    shot("lea", (1.0, 1.25, 0.32), Vector((-14, 2, 0)) * U, Vector((16, 20, 22)) * U, lens=45, margin=0.86)
    # interieur : hall, porte, escalier (lumiere de la lanterne du hall)
    ld = bpy.data.lights.new("Lanterne_hall", "POINT")
    ld.energy = 420
    ld.color = K.hex_rgb("FFB65C")
    lo = bpy.data.objects.new("Lanterne_hall", ld)
    lo.location = Vector((-7.0, -3.0, 6.7)) * U
    sc.collection.objects.link(lo)
    for o in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o)
    cam_d = bpy.data.cameras.new("CamInt")
    cam_d.lens = 17
    cam = bpy.data.objects.new("CamInt", cam_d)
    cam.location = Vector((-9.0, 5.5, 6.4)) * U
    d = (Vector((12.0, -16.0, 4.2)) - Vector((-9.0, 5.5, 6.4)))
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    p = os.path.join(tmp, "interieur.png")
    K.render_to(sc, p)
    panels.append(p)
    bpy.data.objects.remove(lo)
    # volume global : etat 3 + volumes des blocs 4 a 11 et reperes
    ref.hide_render = True
    plan.hide_render = False
    shot("volumes", (0.9, 1.3, 0.75), Vector((-32, -24, 0)) * U, Vector((32, 24, 48)) * U, lens=50, margin=0.8)
    cols, rows, PW, PH = 3, 2, 720, 540
    sheet = np.ones((rows * PH, cols * PW, 4), dtype=np.float32)
    for k, p in enumerate(panels):
        img = bpy.data.images.load(p)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
        r, c = divmod(k, cols)
        sheet[(rows - 1 - r) * PH:(rows - r) * PH, c * PW:(c + 1) * PW] = px
        bpy.data.images.remove(img)
    out = os.path.join(root, "assets", "models", "buildings", "summit_chalet_sheet.png")
    im = bpy.data.images.new("summit_sheet", cols * PW, rows * PH)
    im.pixels = sheet.ravel()
    im.filepath_raw = out
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)
    print("SHEET", out, flush=True)


# =========================================================================================================
def write_docs(built, reread, faces, path, markers):
    mdir = os.path.join(root, "assets", "models", "buildings")
    rel = lambda p: os.path.relpath(p, root).replace("\\", "/")
    catalog_path = os.path.join(root, "assets", "models", "catalog.json")
    with open(catalog_path, encoding="utf-8") as f:
        catalog = json.load(f)
    rays, hits = path
    luau_cols = {}
    report = []
    for info in ASSETS:
        aid = info["id"]
        b, r = built[aid], reread[aid]
        src = b["src"]
        is_block = info["block"] is not None
        vis = r["vis"]
        dims_ok = all(abs(x - y) <= 0.005 for x, y in zip(r["dims"], src["dims"]))
        tris_ok = r["triangles"] == src["triangles"]
        ground_ok = r["min"][2] >= -0.005
        npart = len(r["parts"])
        budget_ok = r["triangles"] <= info["budget"] and npart <= info["parts"] and max(r["parts"].values()) <= 20000
        anchor_ok = (not is_block) or all(abs(d / U - e) < 0.02 for d, e in zip(r["dims"], FOOT))
        nfaces, badfaces = faces[aid]
        ok = dims_ok and tris_ok and ground_ok and budget_ok and anchor_ok and not badfaces
        vd = [d / U for d in vis["dims"]]
        report.append(dict(id=aid, ok=ok, tris=r["triangles"], parts=npart, vis_studs=[round(x, 2) for x in vd],
                           checks=dict(dims=dims_ok, tris=tris_ok, ground=ground_ok, budget=budget_ok, anchor=anchor_ok,
                                       faces=not badfaces)))
        fbx_rel = f"assets/models/buildings/{aid}.fbx"
        L = [f"# Fiche d'import — {info['title']} (`{info['name']}`)\n",
             f"Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le {TODAY} par "
             f"`tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : "
             f"[summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).\n",
             "Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous "
             "mesurés sur le FBX relu). **Pas importé dans Studio.**\n",
             "| Élément | Valeur |", "|---|---|",
             "| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection "
             f"`{info['name']}` |",
             f"| Export | `{fbx_rel}` ({r['fbx_kb']} Ko) |",
             "| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |",
             f"| Triangles (FBX relu) | **{r['triangles']}** (budget {info['budget']}) — {'OK' if r['triangles'] <= info['budget'] else 'DÉPASSÉ'} |",
             f"| MeshParts | **{npart}** (plafond {info['parts']}) — {'OK' if npart <= info['parts'] else 'DÉPASSÉ'} |",
             f"| Géométrie visible (studs, L X × P × H) | {fr(vd[0])} × {fr(vd[1])} × {fr(vd[2])} (spec §6.2 : {info['spec']}) |"]
        if is_block:
            vmn = [x / U for x in vis["min"]]
            vmx = [x / U for x in vis["max"]]
            L += [f"| Position dans le repère du chalet (Roblox, studs) | x {fr(vmn[0])} à {fr(vmx[0])} ; y {fr(vmn[2])} à {fr(vmx[2])} ; "
                  f"z {fr(-vmx[1])} à {fr(-vmn[1])} |",
                  f"| Boîte avec le repère `_Anchor` (FBX relu) | {fr(r['dims'][0] / U)} × {fr(r['dims'][2] / U)} × {fr(r['dims'][1] / U)} "
                  f"studs (X × Y × Z Roblox) — {'identique pour tous les blocs' if anchor_ok else 'ÉCART'} |",
                  "| **FinishImport** | `{ name = \"" + info['name'] + "\", folder = \"Buildings\", x = 64, y = 48, z = 48, parts = "
                  f"{npart} }}` : la boîte commune donne à chaque bloc le pivot = origine du chalet (centre de l'emprise 64 × 48, au sol, "
                  "façade vers −Z) et la même échelle |",
                  "| Pose par le code | tous les blocs au **même CFrame** que l'emplacement (`Summit_A` ou `Summit_B`), sans décalage |"]
        else:
            L += [f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(vd[0])} × {fr(vd[2])} × {fr(vd[1])} studs** (± 2 %) |",
                  "| **FinishImport** | `{ name = \"" + info['name'] + "\", folder = \"Buildings\", x = " + f"{vd[0]:.2f}, y = {vd[2]:.2f}, "
                  f"z = {vd[1]:.2f}, parts = {npart} }}` (pivot au centre de la boîte, au sol) |"]
        L += [f"| Faces | {nfaces} îlots contrôlés, {len(badfaces)} inversé(s) (vitres à une face exclues) |", ""]
        L.append("## Pièces (une MeshPart par matière)\n")
        L.append("| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |")
        L.append("|---|---|---|---|---|---|")
        for pname, t in sorted(r["parts"].items()):
            key = pname.rsplit("_", 1)[1]
            hx, rbx, _, _, coll, use = K.PALETTE[key]
            tex = f"`{TEX[key][0]}` ({fr(TEX[key][1])} m)" if key in TEX else "—"
            if is_block:
                cc = "non (Parts de collision)"
            else:
                cc = "oui (Box)" if coll else "non"
            L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {tex} | {cc} |")
        L.append("")
        cols = b["cols"]
        if is_block:
            L.append("## Collisions\n")
            L.append(f"- Aucune MeshPart ne collisionne (`NO_COLLIDE` dans `apply_palette_studio.luau`). "
                     f"`tools/blender/finish_summit_chalet_studio.luau` crée **{len(cols)} Parts invisibles** (dossier `Colliders`) "
                     "calées sur les murs, sols, marches, rampe d'escalier et piliers : passages exacts (porte, escalier), "
                     "pas de décomposition convexe qui boucherait une ouverture.")
            L.append("- Les fenêtres ont des petits bois : un avatar ne passe pas au travers ; les collisions de murs sont donc pleines.")
            L.append("")
            L.append("| Part | Centre (Roblox, studs) | Size (studs) |")
            L.append("|---|---|---|")
            for cdef in cols:
                c = C_RB @ cdef["c"]
                s = cdef["size"]
                rot = f", incliné de {math.degrees(cdef['roty']):.1f}°" if cdef["roty"] else ""
                L.append(f"| {cdef['name']} | ({fr(c.x)} ; {fr(c.y)} ; {fr(c.z)}) | {fr(s.x)} × {fr(s.z)} × {fr(s.y)}{rot} |")
            L.append("")
            luau_cols[info["name"]] = cols
        else:
            L.append("## Poses proposées (repère du chalet, Roblox, studs ; le code pose et retire ces copies, Lead)\n")
            L.append("| Copie | Position (x ; y ; z) | Rotation autour de Y | CFrame (relatif au pivot du chalet) |")
            L.append("|---|---|---|---|")
            for label, (x, y), deg in PLACEMENTS[aid]:
                rot3 = Matrix.Rotation(R(deg), 3, "Z")
                L.append(f"| {label} | ({fr(x)} ; 0 ; {fr(-y)}) | {deg}° | `CFrame.new({rb_cf((x, y, 0), rot3)})` |")
            if aid == "summit_chalet_scaffold_a":
                L.append("\n- Côté mur du module = **−Z Roblox** de son repère (l'échelle et les diagonales sont côté extérieur, +Z).")
                L.append("- Emplacements choisis hors de la terrasse (bloc 4), des balcons latéraux (bloc 5, à l'avant des côtés) et "
                         "des tas : rien ne se chevauche jusqu'au retrait au bloc 10.")
            L.append("")
        L.append("## Import (Studio Director, DEC-025)\n")
        L.append("1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).")
        L.append("2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.")
        L.append("3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.")
        L.append("4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.")
        if b["meta"]:
            L.append("\n## Repères pour le code\n")
            for k, v in b["meta"].items():
                L.append(f"- `{k}` : {v}")
        with open(os.path.join(mdir, aid + "_FICHE.md"), "w", encoding="utf-8") as f:
            f.write("\n".join(L) + "\n")
        catalog[aid] = {"name": info["name"], "title": info["title"], "lot": "GC", "family": "buildings",
                        "triangles": r["triangles"], "budget": info["budget"], "parts": npart,
                        "dims_m": vis["dims"], "dims_studs": [round(x / U, 2) for x in vis["dims"]],
                        "fbx": fbx_rel, "blend": "assets/blender/buildings/summit_chalet.blend",
                        "fiche": f"assets/models/buildings/{aid}_FICHE.md",
                        "preview": "assets/models/buildings/summit_chalet_sheet.png", "check": "OK" if ok else "ECHEC"}
        print("ASSET_REPORT " + json.dumps(report[-1]), flush=True)
    with open(catalog_path, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(catalog.items(), key=lambda kv: (kv[1]["lot"], kv[1]["family"], kv[0]))), f, indent=1, ensure_ascii=False)
    K.write_catalogue(root, catalog)
    write_finish_luau(luau_cols)
    write_common(built, reread, path, markers, report)
    # palette Studio regeneree (cle Anchor, blocs du chalet dans NO_COLLIDE)
    for mod in ("assets_p1", "assets_p2", "assets_p3", "assets_p4", "assets_p5", "assets_p6", "assets_p7", "assets_p8", "assets_p9", "assets_v1"):
        if os.path.exists(os.path.join(HERE, mod + ".py")):
            __import__(mod)
    K.write_luau(os.path.join(HERE, "apply_palette_studio.luau"))
    print(f"GC_DONE echecs={sum(1 for x in report if not x['ok'])}", flush=True)


def write_finish_luau(luau_cols):
    L = ["--!strict",
         "-- finish_summit_chalet_studio.luau : GÉNÉRÉ par tools/blender/model_summit_chalet.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, APRÈS FinishImport avec x = 64, y = 48, z = 48 : le pivot du Model est alors",
         "-- l'origine du chalet) : sélectionner un ou plusieurs blocs du grand chalet rangés dans MET_Assets.Buildings, coller ce",
         "-- fichier dans la barre de commande. Pour chaque bloc : 1. aucune MeshPart ne collisionne, ancrage ; 2. repère `_Anchor`",
         "-- invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées pour la location, aucun nouvel envoi) sur `_WoodDark`,",
         "-- `_WoodLight`, `_Stone` ; 4. dossier `Colliders` de Parts invisibles (murs, sols, marches, rampe d'escalier, piliers).",
         "-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)",
         "local MAPS: { [string]: { string } } = {"]
    for k, (tex, tile, ids) in TEX.items():
        L.append(f"\t{k} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {tex}, 1 image = {tile} m")
    L.append("}")
    L.append("")
    L.append("type Box = { name: string, cf: CFrame, size: Vector3 }")
    L.append("local COLLIDERS: { [string]: { Box } } = {")
    for name, cols in luau_cols.items():
        L.append(f"\t{name} = {{")
        for c in cols:
            rot3 = Matrix.Rotation(c["roty"], 3, "Y")
            s = c["size"]
            L.append(f"\t\t{{ name = \"{c['name']}\", cf = CFrame.new({rb_cf(c['c'], rot3)}), "
                     f"size = Vector3.new({s.x:.3f}, {s.z:.3f}, {s.y:.3f}) }},")
        L.append("\t},")
    L.append("}")
    L += ["",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition du grand chalet\")",
          "local done = 0",
          "for _, root in Selection:Get() do",
          "\tlocal boxes = COLLIDERS[root.Name]",
          "\tif not (root:IsA(\"Model\") and boxes) then",
          "\t\twarn(`[MET] Ignoré (pas un bloc du grand chalet) : {root:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal model = root :: Model",
          "\tlocal maps = 0",
          "\tfor _, part in model:GetDescendants() do",
          "\t\tif part:IsA(\"MeshPart\") then",
          "\t\t\tlocal key = string.match(part.Name, \"_(%a+)$\") or \"\"",
          "\t\t\tpart.Anchored = true",
          "\t\t\tpart.CanCollide = false",
          "\t\t\tpart.CanTouch = false",
          "\t\t\tpart.CanQuery = false",
          "\t\t\tif key == \"Anchor\" then",
          "\t\t\t\tpart.Transparency = 1",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\telseif key == \"Glass\" or key == \"Light\" then",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\tend",
          "\t\t\tlocal ids = MAPS[key]",
          "\t\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
          "\t\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\t\tsa.ColorMap = ids[1]",
          "\t\t\t\t\tsa.NormalMap = ids[2]",
          "\t\t\t\t\tsa.RoughnessMap = ids[3]",
          "\t\t\t\t\tsa.Parent = part",
          "\t\t\t\tend)",
          "\t\t\t\tif ok then",
          "\t\t\t\t\tmaps += 1",
          "\t\t\t\telse",
          "\t\t\t\t\twarn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          "\tif not model:FindFirstChild(\"Colliders\") then",
          "\t\tlocal folder = Instance.new(\"Folder\")",
          "\t\tfolder.Name = \"Colliders\"",
          "\t\tlocal pivot = model:GetPivot()",
          "\t\tfor _, b in boxes do",
          "\t\t\tlocal p = Instance.new(\"Part\")",
          "\t\t\tp.Name = b.name",
          "\t\t\tp.Anchored = true",
          "\t\t\tp.CanCollide = true",
          "\t\t\tp.CanQuery = true",
          "\t\t\tp.CanTouch = false",
          "\t\t\tp.CastShadow = false",
          "\t\t\tp.Transparency = 1",
          "\t\t\tp.Size = b.size",
          "\t\t\tp.CFrame = pivot * b.cf",
          "\t\t\tp.Parent = folder",
          "\t\tend",
          "\t\tfolder.Parent = model",
          "\tend",
          "\tdone += 1",
          "\tprint(`[MET] {model.Name} : {maps} SurfaceAppearance, {#boxes} Parts de collision`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Grand chalet : {done} bloc(s) finis`)",
          ""]
    with open(os.path.join(HERE, "finish_summit_chalet_studio.luau"), "w", encoding="utf-8") as f:
        f.write("\n".join(L))


def write_common(built, reread, path, markers, report):
    rays, hits = path
    L = ["# Grand chalet du sommet — fiche commune du lot GC1 (blocs 1 à 3, échafaudage, tas)\n",
         f"Généré le {TODAY} par `tools/blender/model_summit_chalet.py` (Blender 5.3 headless). Spec : `docs/design/GRAND_CHALET.md` "
         "v1.0 (§1.1, §1.3, §6). Références : planches 74 (version finale), 75 (6 étapes), 76 (intérieur), 55 (mobilier). "
         "Aucun texte ni aucune marque dans les modèles (le nom des planches n'apparaît nulle part).\n",
         "Statut : **généré, exporté, FBX relus dans Blender**. **Rien n'est importé dans Studio.**\n",
         "## Fichiers\n",
         "- Source unique : `assets/blender/buildings/summit_chalet.blend` (une collection par modèle ; `Poses_temporaires` : "
         "copies placées des échafaudages et des tas ; `Plan_Blocs_04_a_11` : volumes des blocs à venir et repères ; "
         "`Reference_Lea_5_6_studs` : Léa pour l'échelle). Les matériaux du `.blend` portent les textures PBR ; les FBX gardent "
         "les matériaux simples du kit (le 3D Importer ne garde pas les couleurs).",
         "- Planche de contrôle : `assets/models/buildings/summit_chalet_sheet.png` (ligne 1 : états 1, 2, 3, même angle ; ligne 2 : "
         "3/4 avec Léa (5,6 studs) au pied des marches, intérieur du hall avec l'escalier, volumes des blocs 4 à 11 en filaire "
         "(bleu : gros œuvre, orange : aménagements, rouge : repères)).",
         "- Finition Studio : `tools/blender/finish_summit_chalet_studio.luau` ; palette : `tools/blender/apply_palette_studio.luau` "
         "(régénéré : clé `Anchor`, blocs du chalet dans `NO_COLLIDE`).", "",
         "## Bilan mesuré (FBX relus)\n",
         "| Modèle | Triangles / budget | MeshParts / plafond | Géométrie visible (studs, X × Z × Y Blender) | Contrôles |",
         "|---|---|---|---|---|"]
    for info, rep in zip(ASSETS, report):
        v = rep["vis_studs"]
        L.append(f"| `{info['name']}` | {rep['tris']} / {info['budget']} | {rep['parts']} / {info['parts']} | "
                 f"{fr(v[0])} × {fr(v[1])} × {fr(v[2])} | {'OK' if rep['ok'] else 'ÉCHEC'} |")
    ext = sum(rep["tris"] for rep in report[:3])
    L.append(f"\nBlocs 1 à 3 : **{ext} triangles** sur les 30 000 de l'extérieur (§6.2). Temporaires : 4 échafaudages + 2 tas = "
             f"{4 * report[3]['tris'] + report[4]['tris'] + report[5]['tris']} triangles (plafond 2 800).\n")
    L += ["## Repère commun et import\n",
          "- Origine de tous les blocs : centre de l'emprise 64 × 48, au sol de la plateforme ; façade vers **−Z Roblox** "
          "(+Y Blender). Le code pose tous les blocs au même CFrame.",
          "- Le 3D Importer et `FinishImport` posent le pivot au centre de la boîte englobante : chaque bloc porte donc un repère "
          "`<Bloc>_Anchor` (2 micro-tétraèdres de 0,08 stud aux coins (−32 ; 0 ; 24) et (32 ; 48 ; −24) en Roblox) qui donne à "
          "**tous les blocs la même boîte, 64 × 48 × 48 studs**. `FinishImport` avec `x = 64, y = 48, z = 48` donne alors le "
          "même pivot (l'origine) et la même échelle à chaque bloc, sans calcul de décalage.",
          "- Le repère est rendu invisible (Transparency 1, sans ombre ni collision) par `finish_summit_chalet_studio.luau`. "
          "Sans la finition, il reste deux points de 2 cm, invisibles en pratique.", "",
          "## Textures (SurfaceAppearance, aucun nouvel envoi)\n",
          "| Pièce | Images (Poly Haven CC0, copies `_met`) | 1 image = | IDs Roblox (couleur / normale / rugosité) |",
          "|---|---|---|---|"]
    for k, (tex, tile, ids) in TEX.items():
        L.append(f"| `_{k}` | `assets/textures/polyhaven/{tex}/{tex}_*_1k_met.png` | {fr(tile)} m = {fr(tile / U)} studs | "
                 f"{ids[0]} / {ids[1]} / {ids[2]} |")
    L += ["\n- UV à l'échelle réelle, **dans le sens du fil** : pour chaque face, l'axe du fil est celui de la pièce (poutre, "
          "chevron, madrier, planche) projeté sur la face ; les planches de `wood_plank_wall` suivent U (madriers horizontaux, "
          "lames du plancher selon X), le fil de `rough_wood` suit V (poteaux, poutres, chevrons, cadres). La pierre est en "
          "projection boîte (1,5 m). Les UV sont en coordonnées du chalet : la pierre et les madriers se raccordent d'un bloc à "
          "l'autre sans couture.",
          "- Le reste garde une matière Roblox (palette §20) : béton de la dalle, neige, fer, vitres, sapins, écorce.", "",
          "## Choix faits (à relire par le Studio Director)\n",
          "- **Niveaux** : soubassement de pierre 0 → 9 (dalle intérieure à 1,5 ; perron et 2 marches) ; plancher du 1er niveau "
          "de bois à 10 (solives apparentes depuis le hall) ; murs en madriers 10 → 20 ; ceinture 20 → 21 ; étage 21 → 29. "
          "Nef centrale de 26 de large (pignon en façade, toit à 32°, faîtage des chevrons à 43) entre deux ailes de 9 plus "
          "basses (toits à 32°, faîtage selon la profondeur) : c'est la silhouette de la planche 74 (grand pignon central à baie, "
          "toits des ailes en contrebas, deux cheminées).",
          "- **Visite dès le bloc 3** : on entre par la porte du porche (vantaux ouverts à plat contre le mur intérieur, passage "
          "de 5 studs), on traverse le hall du soubassement (hauteur libre 7,5) et un escalier droit de 17 marches monte au 1er "
          "niveau de bois, la future pièce du salon (bloc 9, double hauteur 10 → 31). La trémie est prévue dans le plancher du "
          "bloc 2 ; un garde-corps la borde au bloc 3. Intérieur nu : planchers, une lanterne pendue dans le hall.",
          "- **Fenêtres** : cadres et petits bois des fenêtres cintrées du soubassement au bloc 2 (sans vitre : chantier), vitres "
          "chaudes au bloc 3 (« le chalet s'allume »). Les vitres n'ont **qu'une face, tournée vers l'extérieur** : chaudes "
          "(#FFB65C) vues du dehors, transparentes vues du dedans (on voit la montagne). Les petits bois empêchent de passer.",
          "- **Grande baie** : au bloc 3, le bas de la baie (entre les montants ±3 et ±9 posés au bloc 2) est déjà vitré au-dessus "
          "du toit du porche (allège en madriers, vitrage 15,7 → 20) ; le bloc 10 vitrera l'étage et le pignon (21 → 42), "
          "sans rien remplacer. Jusque-là, le pignon reste une charpente ouverte, comme sur la planche 75.",
          "- **Collisions** : Parts simples (voir chaque fiche) plutôt que la décomposition convexe des maillages, qui risque de "
          "boucher la porte ou de rendre l'escalier inégal. La rampe de l'escalier suit le nez des marches (pente 25,9°).",
          "- **Tas** : la spec nomme un seul modèle `Piles_A` pour deux tas de 8 × 6 × 3 ; livrés en **deux** modèles, "
          "`MET_SummitChalet_Piles_A` (pierres de taille sur palettes) et `MET_SummitChalet_Piles_B` (rondins), 2 MeshParts "
          "chacun.", "",
          "## Contrôles réellement faits dans Blender\n",
          f"- Passage d'un avatar (rayons horizontaux de 0,2 à 5,4 studs de haut, à ±1 à 1,6 stud de l'axe) : dehors → marches → "
          f"porte → hall → bas de l'escalier → montée → plancher du 1er niveau : **{rays} rayons, {len(hits)} obstacle(s)**."]
    for h in hits:
        L.append(f"  - obstacle : {h}")
    L += ["- Faces : chaque îlot fermé a un volume signé positif (voir chaque fiche).",
          "- Relecture des FBX : triangles et dimensions identiques à la source, rien sous le sol, boîte de 64 × 48 × 48 studs "
          "pour les 3 blocs.",
          "- **Non vérifié** : import dans Studio, rendu en qualité haute et basse, collisions et marche réelle dans Roblox, "
          "performance.", "",
          "## Plan d'ensemble des blocs 4 à 11 (pour que tout s'emboîte sans reprise)\n",
          "Repère Roblox du chalet, studs (x ; y ; z), façade vers −Z. Volumes posés en filaire dans la collection "
          "`Plan_Blocs_04_a_11` du `.blend` et sur la planche.\n",
          "| Bloc | Volume réservé | Appuis déjà posés |", "|---|---|---|",
          "| 4 Terrasse et belvédère | deux ailes de terrasse x de ±8,5 à ±30, z de −24 à −10, platelage à y = 1,5 (niveau du perron) ; "
          "belvédère à gauche, x de −30 à −22, z de −24 à −18 | perron et marches (bloc 1) au centre : la bande x de −8,5 à 8,5 "
          "devant les marches reste libre (plaques P1 et P2) |",
          "| 5 Étages et balcons | murs de l'étage 21 → 29 entre les poteaux du bloc 2 ; murs de combles de la nef 30 → 33 ; "
          "balcons de façade des ailes à y = 10 et 21 (saillie 3) ; balcons latéraux à l'avant des côtés (z de −8,8 à −2,6) | "
          "poteaux, ceinture, sablières (bloc 2) |",
          "| 6 Toit enneigé | nef : pans de x = ±14,6 (égout ≈ 33) au faîtage ≈ 44,6, débords z de −13,6 à 23,6 ; ailes : "
          "x de ±13 à ±23,8, faîtage ≈ 34,6 à x = ±17,7, z de −11,8 à 21,8 | pannes et chevrons (bloc 2) |",
          "| 7 Bain nordique | x de 17 à 29, z de −22,5 à −12,5, sur la terrasse de droite | — |",
          "| 8 Cheminées | 5 × 5 en (±18,5 ; z = 9), de y ≈ 31 à **48** (haut maximal de la spec) | chevrons des ailes "
          "interrompus autour des souches (bloc 2) |",
          "| 9 Salon | x de −20 à 20, z de −8 à 18, y de 10 à 31 ; cheminées adossées aux murs latéraux (z de 6,5 à 11,5) | "
          "plancher, poteaux du salon en (±13 ; z = 5), murs latéraux pleins au droit des foyers (bloc 3) |",
          "| 10 Baie et lumières | x de −9 à 9, sur la façade z = −10, y de 21 à 42 (étage et pignon) | montants ±3 et ±9 "
          "jusqu'aux arbalétriers, entrait de pignon (bloc 2) ; bas de baie vitré (bloc 3) |",
          "| 11 Mezzanine et suite | x de −20 à 20, z de 4 à 18, plancher à y = 21 | ceinture et poteaux (bloc 2) |", "",
          "Repères nommés prévus (Attachments posés plus tard par la finition des blocs concernés ; aucun ne tombe dans les blocs "
          "1 à 3) :\n"]
    for nm, p in markers.items():
        L.append(f"- `{nm}` : ({fr(p[0])} ; {fr(p[2])} ; {fr(-p[1])})")
    L += ["", "Points proposés au Lead (à confirmer avec la géométrie du terrain) :",
          "- Plaques 8 × 8 : **P1** centrée en (−4 ; 0 ; −20), **P2** en (4 ; 0 ; −20), devant les marches, jamais couvertes par la "
          "terrasse ni par un échafaudage.",
          "- Point d'apparition « Sommet » : (0 ; 0 ; −22), face au porche ; « Intérieur » éventuel : (0 ; 10 ; 0) sur le plancher du 1er niveau.",
          ""]
    with open(os.path.join(root, "assets", "models", "buildings", "summit_chalet_COMMUN.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")


main()
