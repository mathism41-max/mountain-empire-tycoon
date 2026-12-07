# model_heritage_oldstation.py : gare historique d'Emile (1962) en ruine, vestige du chapitre 1 (MET_Heritage_OldStation).
# Proprietaire : art-blender-artist. Procedure "Remodelisation realiste" (DEC-034) d'apres la planche 30 du createur
# (ruines de la station d'Emile : gare, poulie rouillee, panneau d'epoque, lanterne) et la planche 14b (usure).
# Remplace (apres accord) le greybox de src/shared/Utilities/HeritageModels.luau (buildStation), sans rien modifier
# dans src/ : HeritageModels copie ReplicatedStorage.MET_Assets.Heritage.MET_Heritage_OldStation s'il existe.
#
# Contrat repris du code (lecture seule) :
#   Config/Heritage.Specs.OldStation : emprise 24 x 36 studs (X, Z locaux), hauteur greybox 18 studs, rotDeg 0,
#   non degageable ; face +X locale = rideau (tournee vers le front de neige) ; poulie sur la face amont +Z.
#   HeritageModels.SetOpen : une BasePart nommee exactement "Curtain" devient invisible quand la station ouvre.
#   Pivot du Model = centre de l'emprise au sol ; toutes les pieces sans collision, contact ni requete.
# Axes : Blender +X = Roblox +X (rideau), Blender -Y = Roblox +Z (poulie), Blender +Y = Roblox -Z (pignon a la porte),
# apres l'insertion et le demi-tour de tools/studio/FinishImport.luau.
#
# Usage (headless, Blender 5.3) :
#   blender --background --factory-startup --python tools/blender/model_heritage_oldstation.py -- <racine_projet> [--no-render]
#
# Produit :
#   assets/blender/heritage/oldstation.blend
#   assets/models/heritage/oldstation.fbx               (une MeshPart par matiere)
#   assets/models/heritage/oldstation_preview.png
#   assets/models/heritage/oldstation_FICHE.md          (ecrite a partir de la RELECTURE du FBX)
#   tools/blender/finish_heritage_oldstation_studio.luau (finition Studio : Curtain, matieres, SurfaceAppearance, attaches)
#   docs/reports/vestiges/gare-vs-planche30.png         (planche 30 face et 3/4 a gauche, rendus a droite)
#   docs/reports/vestiges/gare-avant-apres.png          (greybox actuel | modele, meme camera, emprise dessinee)
#
# Textures : les MEMES images que la location (copies _met deja envoyees sur Roblox, IDs dans rental_l1_v2_FICHE.md) ;
# ce script les LIT seulement. Metal rouille : matiere Roblox CorrodedMetal (aucune image).
import bpy, bmesh, sys, os, math, json, random, datetime
import numpy as np
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

NAME = "MET_Heritage_OldStation"
BUDGET = 10000
FOOT = (24, 36)          # emprise (studs) X, Z locaux : Config/Heritage.Specs.OldStation.size
GREY_H = 18              # hauteur du greybox (studs)
STUD = K.STUD
R = math.radians

P_BLEND = os.path.join(ROOT, "assets", "blender", "heritage", "oldstation.blend")
P_FBX = os.path.join(ROOT, "assets", "models", "heritage", "oldstation.fbx")
P_PNG = os.path.join(ROOT, "assets", "models", "heritage", "oldstation_preview.png")
P_FICHE = os.path.join(ROOT, "assets", "models", "heritage", "oldstation_FICHE.md")
P_LUAU = os.path.join(ROOT, "tools", "blender", "finish_heritage_oldstation_studio.luau")
P_CMP = os.path.join(ROOT, "docs", "reports", "vestiges", "gare-avant-apres.png")
P_REFCMP = os.path.join(ROOT, "docs", "reports", "vestiges", "gare-vs-planche30.png")
P_REF30 = os.path.join(ROOT, "assets", "references", "objets", "30_ruines-station-emile.jpg")
CROP_FACE = (15, 666, 1265, 607)     # vignette « FACE » (x, y depuis le BAS, largeur, hauteur) dans 2576 x 1438
CROP_34 = (15, 10, 1265, 607)        # vignette « 3/4 »
TEXDIR = os.path.join(ROOT, "assets", "textures", "polyhaven")

# ---------------------------------------------------------------------------------------------------------
TEX = {
    "WoodDark":  dict(id="wood_plank_wall", tile=2.33, grain="U", ids=("117065670730789", "112264497717864", "74853260293236"),
                      use="bardage en planches larges (≈ 21 cm, comme la location niveau 1), pignons en planches verticales, voligeage, plancher, planches arrachées et tombées"),
    "WoodLight": dict(id="rough_wood", tile=0.50, grain="V", ids=("74725062607424", "137362725913208", "76947827820908"),
                      use="poteaux, sablières, pannes, chevrons (entiers et cassés), rives, porte, encadrements, quai, comptoir"),
    "Stone":     dict(id="rustic_stone_wall_02", tile=1.50, grain="U", ids=("130650596302026", "133584089845373", "82038028687924"),
                      use="soubassement de 80 cm, marches, pierres tombées, socle de la potence"),
}
TEX_ALIAS = {"Sign": "WoodLight"}   # panneau d'epoque : piece seule (cible d'un SurfaceGui), en bois

K.PALETTE["Rust"] = ("7A4A2E", "CorrodedMetal", 0.80, 0.6, True, "poulie, potence, glissieres et coffre du rideau, cable")
K.PALETTE["Curtain"] = ("6B5A4A", "CorrodedMetal", 0.80, 0.5, True, "rideau metallique (renomme Curtain dans Studio)")
K.PALETTE["Sign"] = ("8A6446", "Wood", 0.75, 0.0, True, "panneau d'epoque en bois (texte pose par le jeu)")
# Greybox reconstruit d'apres HeritageModels.buildStation (couleurs COLORS du code), pour le comparatif seulement.
for k, hx, mat in (("GbStone", "7D7B76", "Cobblestone"), ("GbOldWood", "6E5E4E", "WoodPlanks"), ("GbGreyWood", "857A6C", "WoodPlanks"),
                   ("GbShutter", "5C4A3A", "CorrodedMetal"), ("GbRoof", "3F3A36", "Slate"), ("GbRust", "7A4A2E", "CorrodedMetal")):
    K.PALETTE[k] = (hx, mat, 0.85, 0.0, False, "greybox (comparatif)")

def tex_path(key, kind):
    t = TEX[key]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k_met.png")

# ---------------------------------------------------------------------------------------------------------
class OS(K.Asset):
    """Asset du kit + fil du bois et decalage UV memorises par face (projection a l'echelle reelle)."""
    LAYERS = ("gx", "gy", "gz", "uo", "vo")

    def __init__(self, name):
        super().__init__(name)
        self.rng = random.Random(1931)
        self._g = Vector((0, 0, 0))
        self._off = None

    def bm(self, key):
        b = super().bm(key)
        if b.faces.layers.float.get("gx") is None:
            for n in self.LAYERS:
                b.faces.layers.float.new(n)
        return b

    def _piece(self, bm, verts, smooth, bevel):
        out = super()._piece(bm, verts, smooth, bevel)
        L = [bm.faces.layers.float.get(n) for n in self.LAYERS]
        off = self._off if self._off is not None else (self.rng.random(), self.rng.random())
        vals = (self._g.x, self._g.y, self._g.z, off[0], off[1])
        for f in {f for v in out if v.is_valid for f in v.link_faces}:
            for lay, val in zip(L, vals):
                f[lay] = val
        return out

    def _set(self, rot, grain, off):
        self._g = (Euler(rot, "XYZ").to_matrix() @ Vector(grain)).normalized() if grain else Vector((0, 0, 0))
        self._off = off

    def _clear(self):
        self._g = Vector((0, 0, 0))
        self._off = None

    def box(self, key, size, loc, rot=(0, 0, 0), bevel=0.0, smooth=False, grain=None, off=None):
        self._set(rot, grain, off)
        r = super().box(key, size, loc, rot, bevel, smooth)
        self._clear()
        return r

    def prism(self, key, profile, depth, loc, rot=(0, 0, 0), bevel=0.0, smooth=False, grain=None, off=None):
        self._set(rot, grain, off)
        r = super().prism(key, profile, depth, loc, rot, bevel, smooth)
        self._clear()
        return r

    def beam(self, key, p0, p1, w, h, up=(0, 0, 1), bevel=0.0, off=None):
        p0, p1 = Vector(p0), Vector(p1)
        ax = p1 - p0
        L = ax.length
        x = ax.normalized()
        y = Vector(up).cross(x)
        if y.length < 1e-6:
            y = Vector((0, 1, 0)).cross(x)
        y.normalize()
        z = x.cross(y)
        rot = Matrix((x, y, z)).transposed().to_euler("XYZ")
        return self.box(key, (L, w, h), (p0 + p1) / 2, rot=tuple(rot), bevel=bevel, grain=(1, 0, 0), off=off)


def wall_segments(a, key, axis, face, inward, thick, s0, s1, z0, z1, openings, grain=None, off=None):
    """Mur plein troue. axis 'X' : mur parallele a X (face = y exterieur) ; 'Y' : parallele a Y (face = x exterieur).
    openings : (sa, sb, za, zb). Les tableaux des baies sont les faces des blocs voisins."""
    c = face + inward * thick / 2
    def seg(sa, sb, za, zb):
        if sb - sa > 1e-4 and zb - za > 1e-4:
            if axis == "X":
                a.box(key, (sb - sa, thick, zb - za), ((sa + sb) / 2, c, (za + zb) / 2), grain=grain, off=off)
            else:
                a.box(key, (thick, sb - sa, zb - za), (c, (sa + sb) / 2, (za + zb) / 2), grain=grain, off=off)
    cur = s0
    for sa, sb, za, zb in sorted(openings):
        seg(cur, sa, z0, z1); seg(sa, sb, z0, za); seg(sa, sb, zb, z1)
        cur = sb
    seg(cur, s1, z0, z1)
def frame_rot(xa, ya, za):
    m = Matrix((Vector(xa).normalized(), Vector(ya).normalized(), Vector(za).normalized())).transposed()
    return tuple(m.to_euler("XYZ"))

SKI_PROF = [(0, 0), (1.38, 0), (1.47, 0.012), (1.55, 0.035), (1.60, 0.065), (1.62, 0.09),
            (1.605, 0.095), (1.58, 0.07), (1.53, 0.047), (1.46, 0.03), (1.38, 0.018), (0.04, 0.018), (0, 0.012)]
def wall_lantern(a, x, y, z):
    """Lanterne murale a potence (bras, lanterne vitree chaude, chapeau)."""
    a.box("Iron", (0.10, 0.02, 0.18), (x, y + 0.01, z + 0.20))
    a.beam("Iron", (x, y, z + 0.26), (x, y + 0.26, z + 0.26), 0.025, 0.025)
    a.beam("Iron", (x, y + 0.05, z + 0.12), (x, y + 0.22, z + 0.25), 0.02, 0.02)
    a.box("Iron", (0.005, 0.005, 0.06), (x, y + 0.24, z + 0.23))
    a.box("Glass", (0.15, 0.15, 0.21), (x, y + 0.24, z + 0.07))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Iron", (0.02, 0.02, 0.23), (x + sx * 0.075, y + 0.24 + sy * 0.075, z + 0.07))
    a.cone("Iron", 0.13, 0.09, (x, y + 0.24, z + 0.18), seg=4, twist=R(45), smooth=False)
    a.box("Iron", (0.17, 0.17, 0.025), (x, y + 0.24, z - 0.045))


# ---------------------------------------------------------------------------------------------------------
# Dimensions (metres, repere de construction ; build_objects recentre ensuite la boite englobante sur l'emprise).
# Corps 4,50 x 6,20 m (faitage selon Y), soubassement de pierre de 80 cm, bardage use, toit a 32 deg dont le pan +X
# s'est effondre cote poulie (planche 30, vues « cote » et « toit et poutres »). Porte et panneau sur le pignon +Y.
W, D = 4.50, 6.20
T = 0.12                     # bardage
TSB = 0.40                   # soubassement de pierre
ZB = 0.80                    # haut de la pierre
ZD = 0.45                    # seuil de la porte, plancher interieur, quai
ZT = 2.95                    # haut des murs
SB = 0.12
ZP = ZT + SB
PITCH = 32.0
TANP = math.tan(R(PITCH))
OVE, OVF, OVB = 0.38, 0.45, 0.40
yF, yB = D / 2, -D / 2
WF = 0.04                    # retrait du bardage sur la pierre
ZR0 = ZP + TANP * W / 2
RAF_H, DECK_T, SNOW_T = 0.12, 0.035, 0.22
XE = W / 2 + OVE
YR0, YR1 = yB - OVB, yF + OVF
YC = -0.40                   # bord de l'effondrement : pan +X ouvert entre YR0 et YC
PLANK = TEX["WoodDark"]["tile"] / 11.0
DOOR = dict(x=-0.95, w=0.88, h=1.95)                  # pignon +Y, a droite vue de face
WINF = dict(x=0.95, w=0.90, z=1.25, h=0.95)           # fenetre cassee du pignon +Y (gauche vue de face)
CURT = dict(y0=0.55, y1=2.65, z1=2.55)                # baie a rideau sur la face +X (de ZB a z1)
HOLE = dict(y0=-2.45, y1=-0.75, z0=1.25, z1=2.80)     # bardage arrache sur la face +X
WINW = dict(y=0.40, w=0.70, z=1.35, h=0.75)           # petite fenetre condamnee, face -X
QUAI = dict(x0=W / 2, x1=W / 2 + 1.42, y0=-2.60, y1=2.95)
WHEEL = dict(x=W / 2 + 0.25, y=yB - 1.40, z=2.55, r=1.20)

def zr(x):
    return ZP + TANP * (W / 2 - abs(x))

def planks_off(a, z0):
    return (a.rng.random(), -z0 / TEX["WoodDark"]["tile"])

def gable_poly(x0, x1, z0, z1, ext=0.02):
    top = ZP - 0.01 + TANP * (W / 2 + ext)
    poly = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    for s in (1, -1):
        f = lambda p, s=s: top - (p[1] + s * TANP * p[0])
        out = []
        n = len(poly)
        for i in range(n):
            P, Q = poly[i], poly[(i + 1) % n]
            fp, fq = f(P), f(Q)
            if fp >= -1e-9:
                out.append(P)
            if (fp >= -1e-9) != (fq >= -1e-9):
                t = fp / (fp - fq)
                out.append((P[0] + t * (Q[0] - P[0]), P[1] + t * (Q[1] - P[1])))
        poly = out
        if len(poly) < 3:
            return None
    clean = []
    for p in poly:
        if not clean or abs(p[0] - clean[-1][0]) + abs(p[1] - clean[-1][1]) > 1e-5:
            clean.append(p)
    if len(clean) > 1 and abs(clean[0][0] - clean[-1][0]) + abs(clean[0][1] - clean[-1][1]) <= 1e-5:
        clean.pop()
    return clean if len(clean) >= 3 else None

def jagged(a, axis, face, inward, s0, s1, z0, z1, rng, keep=0.75):
    """Bouts de planches cassees qui depassent dans un trou du bardage (de chaque cote), alignes sur les rangs."""
    c = face + inward * T / 2
    k = math.ceil((z0 - ZB) / PLANK - 0.5)
    while True:
        zc = ZB + (k + 0.5) * PLANK
        if zc > z1 - PLANK * 0.4:
            break
        if zc > z0 + PLANK * 0.4:
            for side in (0, 1):
                if rng.random() > keep:
                    continue
                L = rng.uniform(0.10, 0.42) * (s1 - s0)
                sa = s0 if side == 0 else s1 - L
                tilt = rng.uniform(-7, 7) if rng.random() < 0.45 else 0.0
                if axis == "X":
                    a.box("WoodDark", (L, T * 0.85, PLANK * 0.9), (sa + L / 2, c, zc), rot=(0, R(tilt), 0), grain=(1, 0, 0), off=planks_off(a, ZB))
                else:
                    a.box("WoodDark", (T * 0.85, L, PLANK * 0.9), (c, sa + L / 2, zc), rot=(R(tilt), 0, 0), grain=(0, 1, 0), off=planks_off(a, ZB))
        k += 1

def snow_pan(a, s, Ls, rng, y0=None, y1=None, n=5):
    """Couche de neige d'un pan (coussin arrondi, corniche cote egout) entre y0 et y1."""
    p = R(PITCH)
    d = Vector((s * math.cos(p), 0, -math.sin(p)))
    nn = Vector((s * math.sin(p), 0, math.cos(p)))
    t0, te, hb = -0.14, Ls + 0.035, RAF_H + DECK_T
    prof = [(t0, 0.0), (te, 0.0), (te + 0.045, -0.035), (te + 0.08, 0.03), (te + 0.075, 0.12),
            (te + 0.03, 0.19), (te - 0.07, SNOW_T + 0.01), (t0, SNOW_T)]
    y0 = YR0 - 0.02 if y0 is None else y0
    y1 = YR1 + 0.02 if y1 is None else y1
    Ly = y1 - y0
    ys = [y0, y0 + 0.05, y0 + 0.16] + [y0 + 0.16 + i * (Ly - 0.32) / n for i in range(1, n)] + [y1 - 0.16, y1 - 0.05, y1]
    fac = [0.45, 0.82, 0.97] + [1.0 + rng.uniform(-0.10, 0.10) for _ in range(n - 1)] + [0.97, 0.82, 0.45]
    bm = a.bm("Snow")
    rings = []
    for y, f in zip(ys, fac):
        ring = []
        for (t, h) in prof:
            tt = t if t <= te else te + (t - te) * f
            hh = h * f if h > 0 else h
            Pt = Vector((0, 0, ZR0)) + d * tt + nn * (hb + hh)
            ring.append(bm.verts.new((Pt.x, y, Pt.z)))
        rings.append(ring)
    m = len(prof)
    for r0, r1 in zip(rings[:-1], rings[1:]):
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    a._clear()
    a._piece(bm, [v for r in rings for v in r], True, 0)

def bullwheel(a):
    """Grande poulie horizontale rouillee (jante, 8 rayons, moyeu) sur sa potence, cable casse qui pend."""
    cx, cy, cz, r = WHEEL["x"], WHEEL["y"], WHEEL["z"], WHEEL["r"]
    bm = a.bm("Rust")
    seg = 24
    sec = [(r - 0.10, -0.08), (r + 0.02, -0.08), (r + 0.02, -0.03), (r - 0.03, 0.0), (r + 0.02, 0.03), (r + 0.02, 0.08), (r - 0.10, 0.08)]
    rings = []
    for i in range(seg):
        th = 2 * math.pi * i / seg
        rings.append([bm.verts.new((cx + rr * math.cos(th), cy + rr * math.sin(th), cz + hz)) for rr, hz in sec])
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for j in range(len(sec)):
            jj = (j + 1) % len(sec)
            bm.faces.new((r0[j], r1[j], r1[jj], r0[jj]))
    a._clear()
    a._piece(bm, [v for rr in rings for v in rr], True, 0)
    for k in range(8):
        th = 2 * math.pi * k / 8 + R(11)
        rr = (0.16 + r - 0.10) / 2
        a.box("Rust", (r - 0.26, 0.07, 0.05), (cx + rr * math.cos(th), cy + rr * math.sin(th), cz), rot=(0, 0, th))
    a.cyl("Rust", 0.19, 0.24, (cx, cy, cz - 0.12), seg=12)
    a.cyl("Rust", 0.07, 0.95, (cx, cy, cz - 0.55), seg=8)
    # potence : poteau, console vers le pignon arriere, poutre haute, jambe de force, socle
    a.box("Rust", (0.20, 0.20, cz - 0.55), (cx, cy, (cz - 0.55) / 2))
    a.box("Rust", (0.32, 0.32, 0.06), (cx, cy, cz - 0.55 + 0.03))
    a.box("Stone", (0.70, 0.70, 0.30), (cx, cy, 0.15), bevel=0.03)
    a.beam("Rust", (cx, cy, cz + 0.45), (W / 2 - 0.30, yB - 0.02, cz + 0.45), 0.16, 0.22, up=(0, 0, 1))
    a.beam("Rust", (cx, cy, cz + 0.30), (cx, cy, cz + 0.62), 0.12, 0.12, up=(0, 1, 0))
    a.beam("Rust", (cx, cy + 0.05, 1.10), (W / 2 - 0.30, yB - 0.02, 1.75), 0.10, 0.10, up=(0, 0, 1))
    a.box("Rust", (0.30, 0.04, 0.40), (W / 2 - 0.30, yB - 0.02, cz + 0.45))
    a.box("Snow", (0.24, 0.30, 0.05), (cx + 0.35, cy + 0.25, cz + 0.58), rot=(0, 0, math.atan2(yB - cy, W / 2 - 0.30 - cx)), bevel=0.02, smooth=True)
    # cable casse : de la jante jusqu'a la neige
    th = R(-62)
    p0 = Vector((cx + (r + 0.02) * math.cos(th), cy + (r + 0.02) * math.sin(th), cz))
    pts = [p0, p0 + Vector((0.18, -0.12, -1.20)), Vector((p0.x + 0.30, p0.y - 0.05, 0.04)), Vector((p0.x + 0.30, p0.y + 0.85, 0.04))]
    for q0, q1 in zip(pts[:-1], pts[1:]):
        a.beam("Iron", q0, q1, 0.035, 0.035, up=(0, 0, 1) if abs((q1 - q0).normalized().z) < 0.9 else (1, 0, 0))

def front_door(a):
    dx, dw, dh = DOOR["x"], DOOR["w"], DOOR["h"]
    yl = yF - WF - 0.10
    z0 = ZD
    for k in range(5):                                    # planches verticales, une plus courte (usure)
        bw = (dw - 0.04) / 5
        x = dx - (dw - 0.04) / 2 + bw * (k + 0.5)
        h = dh - 0.02 - (0.05 if k == 3 else 0.0)
        a.box("WoodLight", (bw - 0.008, 0.045, h), (x, yl, z0 + h / 2), grain=(0, 0, 1))
    gz0, gz1, gw = z0 + 1.20, z0 + 1.75, dw - 0.30
    a.box("GlassDark", (gw, 0.02, gz1 - gz0), (dx, yl + 0.03, (gz0 + gz1) / 2))
    a.box("WoodLight", (0.03, 0.03, gz1 - gz0), (dx, yl + 0.045, (gz0 + gz1) / 2))
    for zz in (gz0, (gz0 + gz1) / 2, gz1):
        a.box("WoodLight", (gw + 0.04, 0.035, 0.03), (dx, yl + 0.045, zz))
    for xx in (dx - gw / 2, dx + gw / 2):
        a.box("WoodLight", (0.03, 0.035, gz1 - gz0), (xx, yl + 0.045, (gz0 + gz1) / 2))
    for zz in (0.22, 0.95):
        a.box("WoodLight", (dw - 0.10, 0.03, 0.10), (dx, yl + 0.035, z0 + zz))
    for zz in (0.28, dh - 0.30):
        a.box("Iron", (0.30, 0.012, 0.04), (dx + dw / 2 - 0.20, yl + 0.05, z0 + zz))
    a.box("Iron", (0.04, 0.05, 0.12), (dx - dw / 2 + 0.12, yl + 0.06, z0 + 1.00))
    for su in (-1, 1):
        a.box("WoodLight", (0.10, 0.07, dh + 0.08), (dx + su * (dw / 2 + 0.05), yF - WF + 0.02, z0 + (dh + 0.08) / 2), grain=(0, 0, 1))
    a.box("WoodLight", (dw + 0.30, 0.08, 0.12), (dx, yF - WF + 0.025, z0 + dh + 0.10), grain=(1, 0, 0), bevel=0.008)
    a.box("Snow", (dw + 0.26, 0.08, 0.035), (dx, yF - WF + 0.03, z0 + dh + 0.175), bevel=0.012, smooth=True)
    # marches de pierre
    a.box("Stone", (dw + 0.36, 0.26, ZD), (dx, yF + 0.13, ZD / 2), bevel=0.02, rot=(0, 0, R(1.5)))
    a.box("Stone", (dw + 0.50, 0.34, 0.22), (dx + 0.05, yF + 0.42, 0.11), bevel=0.025, rot=(0, 0, R(-2.5)))
    a.box("Snow", (0.40, 0.22, 0.04), (dx - 0.20, yF + 0.45, 0.235), bevel=0.015, smooth=True)

def broken_window(a, rng):
    """Fenetre du pignon : dormant incomplet, petits bois casses, eclats de vitre, planche clouee en travers."""
    x0, w, z0, h = WINF["x"], WINF["w"], WINF["z"], WINF["h"]
    yf = yF - WF
    a.box("WoodLight", (w + 0.20, 0.16, 0.05), (x0, yf + 0.04, z0 - 0.025), grain=(1, 0, 0), bevel=0.008)
    a.box("Snow", (w + 0.12, 0.12, 0.04), (x0 + 0.04, yf + 0.06, z0 + 0.015), bevel=0.015, smooth=True)
    a.box("WoodLight", (0.07, 0.08, h), (x0 + w / 2 - 0.035, yf - 0.03, z0 + h / 2), grain=(0, 0, 1))
    a.box("WoodLight", (w * 0.70, 0.08, 0.07), (x0 + w * 0.15, yf - 0.03, z0 + h - 0.035), grain=(1, 0, 0))
    a.box("WoodLight", (0.035, 0.04, h * 0.62), (x0 + 0.05, yf - 0.04, z0 + h * 0.31), grain=(0, 0, 1), rot=(0, R(9), 0))
    a.box("WoodLight", (w * 0.45, 0.04, 0.035), (x0 + w * 0.22, yf - 0.04, z0 + h * 0.5), grain=(1, 0, 0))
    a.prism("GlassDark", [(0, 0), (0.26, 0), (0, 0.30)], 0.01, (x0 + w / 2 - 0.33, yf - 0.05, z0 + h - 0.36))
    a.prism("GlassDark", [(0, 0), (0.22, 0), (0.22, 0.18)], 0.01, (x0 - w / 2 + 0.05, yf - 0.05, z0 + 0.05))
    a.beam("WoodDark", (x0 - w / 2 - 0.12, yf + 0.03, z0 + 0.12), (x0 + w / 2 + 0.10, yf + 0.03, z0 + h - 0.05), 0.18, 0.03, up=(0, 1, 0))
    a.box("Iron", (0.02, 0.02, 0.02), (x0 - w / 2 - 0.04, yf + 0.05, z0 + 0.16))

def curtain(a):
    """Baie du guichet sur la face +X, fermee par un rideau metallique a lames (MeshPart renommee Curtain dans Studio).
    Derriere : comptoir et etagere (visibles quand le rideau est leve)."""
    y0, y1, z1 = CURT["y0"], CURT["y1"], CURT["z1"]
    xf = W / 2 - WF
    a.box("Curtain", (0.025, y1 - y0, z1 - ZB), (xf + 0.03, (y0 + y1) / 2, (ZB + z1) / 2))
    n = int((z1 - ZB - 0.10) / 0.085)
    for i in range(n):
        a.box("Curtain", (0.018, y1 - y0 - 0.02, 0.022), (xf + 0.05, (y0 + y1) / 2, ZB + 0.12 + i * 0.085))
    a.box("Curtain", (0.06, y1 - y0, 0.07), (xf + 0.05, (y0 + y1) / 2, ZB + 0.035))
    a.box("Iron", (0.03, 0.04, 0.05), (xf + 0.08, (y0 + y1) / 2, ZB + 0.06))
    for yy in (y0 - 0.03, y1 + 0.03):
        a.box("Rust", (0.08, 0.05, z1 - ZB + 0.05), (xf + 0.04, yy, (ZB + z1) / 2))
    a.box("Rust", (0.24, y1 - y0 + 0.20, 0.24), (xf + 0.10, (y0 + y1) / 2, z1 + 0.12), bevel=0.02)
    a.box("Snow", (0.20, y1 - y0 + 0.16, 0.04), (xf + 0.12, (y0 + y1) / 2, z1 + 0.255), bevel=0.015, smooth=True)
    a.box("WoodLight", (0.12, y1 - y0 + 0.50, 0.16), (xf + 0.02, (y0 + y1) / 2, z1 + 0.33), grain=(0, 1, 0), bevel=0.01)
    xi = xf - T
    a.box("WoodLight", (0.42, y1 - y0 - 0.10, 0.06), (xi - 0.22, (y0 + y1) / 2, 1.08), grain=(0, 1, 0))
    a.box("WoodDark", (0.04, y1 - y0 - 0.10, 1.05 - ZD), (xi - 0.41, (y0 + y1) / 2, (ZD + 1.05) / 2), grain=(0, 0, 1))
    a.box("WoodLight", (0.25, y1 - y0 - 0.30, 0.03), (xi - 1.10, (y0 + y1) / 2, 1.75), grain=(0, 1, 0))
    a.box("WoodDark", (0.40, 0.45, 0.35), (xi - 0.80, y0 + 0.40, ZD + 0.175), rot=(0, 0, R(12)), grain=(1, 0, 0))

def quai(a, rng):
    """Quai en planches le long de la face +X (sous le rideau), use : une planche manque, une autre est cassee."""
    x0, x1, y0, y1 = QUAI["x0"], QUAI["x1"], QUAI["y0"], QUAI["y1"]
    for yy in np.linspace(y0 + 0.15, y1 - 0.15, 5):
        a.box("WoodLight", (0.14, 0.14, ZD - 0.06), (x1 - 0.10, yy, (ZD - 0.06) / 2), grain=(0, 0, 1))
    for xx in (x0 + 0.20, x1 - 0.10):
        a.box("WoodLight", (0.10, y1 - y0, 0.12), (xx, (y0 + y1) / 2, ZD - 0.11), grain=(0, 1, 0))
    nb = 8
    bw = (x1 - x0) / nb
    for i in range(nb):
        if i == 5:
            continue
        x = x0 + bw * (i + 0.5)
        ya, yb = y0, y1
        if i == 2:
            yb = y0 + (y1 - y0) * 0.62
            a.box("WoodLight", (bw - 0.015, (y1 - y0) * 0.30, 0.045), (x + 0.05, y1 - (y1 - y0) * 0.17, ZD - 0.07),
                  rot=(R(-6), R(4), R(5)), grain=(0, 1, 0))
        a.box("WoodLight", (bw - 0.015, yb - ya, 0.045), (x, (ya + yb) / 2, ZD - 0.0225), grain=(0, 1, 0), off=(rng.random(), rng.random()))
    a.box("Snow", (x1 - x0 - 0.30, 1.10, 0.05), (x0 + (x1 - x0) / 2 + 0.10, y0 + 0.75, ZD + 0.02), bevel=0.02, smooth=True)
    a.box("Snow", (0.55, 0.90, 0.04), (x1 - 0.35, y1 - 0.70, ZD + 0.015), bevel=0.015, smooth=True)
    a.box("WoodLight", (0.95, 0.30, 0.20), (x0 + 0.85, y1 + 0.15, 0.10), grain=(1, 0, 0))

# ---------------------------------------------------------------------------------------------------------
def build(a):
    rng = random.Random(1962)
    p = R(PITCH)
    STONE_OFF = (0.0, 0.0)
    # --- soubassement de pierre ------------------------------------------------------------------------------
    door_op = (DOOR["x"] - DOOR["w"] / 2, DOOR["x"] + DOOR["w"] / 2, ZD, ZB + 1.0)
    wall_segments(a, "Stone", "X", yF, -1, TSB, -W / 2, W / 2, 0.0, ZB, [door_op], off=STONE_OFF)
    wall_segments(a, "Stone", "X", yB, +1, TSB, -W / 2, W / 2, 0.0, ZB, [], off=STONE_OFF)
    yi = D / 2 - TSB
    for sx in (-1, 1):
        wall_segments(a, "Stone", "Y", sx * W / 2, -sx, TSB, -yi, yi, 0.0, ZB, [], off=STONE_OFF)
    for y, sy in ((yF, 1), (yB, -1)):
        a.box("Snow", (W + 0.02, 0.07, 0.035), (0, y - sy * 0.005, ZB + 0.012), bevel=0.012, smooth=True)
    a.box("Snow", (0.07, D, 0.035), (-W / 2 + 0.005, 0, ZB + 0.012), bevel=0.012, smooth=True)
    a.box("WoodDark", (W - 2 * TSB, D - 2 * TSB, 0.04), (0, 0, ZD - 0.02), grain=(1, 0, 0))     # plancher
    # --- bardage use (planches horizontales larges), trous, bouts casses ------------------------------------------
    xo, yo = W / 2 - WF, D / 2 - WF
    win_op = (WINF["x"] - WINF["w"] / 2 - 0.16, WINF["x"] + WINF["w"] / 2 + 0.08, WINF["z"] - 0.10, WINF["z"] + WINF["h"] + 0.20)
    door_w = (DOOR["x"] - DOOR["w"] / 2, DOOR["x"] + DOOR["w"] / 2, ZB - 0.01, ZD + DOOR["h"])
    wall_segments(a, "WoodDark", "X", yo, -1, T, -xo, xo, ZB, ZT, [door_w, win_op], grain=(1, 0, 0), off=planks_off(a, ZB))
    wall_segments(a, "WoodDark", "X", -yo, +1, T, -xo, xo, ZB, ZT, [], grain=(1, 0, 0), off=planks_off(a, ZB))
    yw = yo - T
    curt_op = (CURT["y0"], CURT["y1"], ZB - 0.01, CURT["z1"])
    hole_op = (HOLE["y0"], HOLE["y1"], HOLE["z0"], HOLE["z1"])
    wall_segments(a, "WoodDark", "Y", xo, -1, T, -yw, yw, ZB, ZT, [curt_op, hole_op], grain=(0, 1, 0), off=planks_off(a, ZB))
    ww_op = (WINW["y"] - WINW["w"] / 2, WINW["y"] + WINW["w"] / 2, WINW["z"], WINW["z"] + WINW["h"])
    wall_segments(a, "WoodDark", "Y", -xo, +1, T, -yw, yw, ZB, ZT, [ww_op], grain=(0, 1, 0), off=planks_off(a, ZB))
    jagged(a, "X", yo, -1, win_op[0], win_op[1], win_op[2], win_op[3], rng, keep=0.55)
    jagged(a, "Y", xo, -1, HOLE["y0"], HOLE["y1"], HOLE["z0"], HOLE["z1"], rng, keep=0.85)
    # ossature visible derriere le bardage arrache : montant et grande echarpe (planche 30, vue de cote)
    xs = xo - T - 0.05
    a.box("WoodLight", (0.10, 0.12, ZT - ZB), (xs, (HOLE["y0"] + HOLE["y1"]) / 2 + 0.15, (ZB + ZT) / 2), grain=(0, 0, 1))
    a.beam("WoodLight", (xs, HOLE["y0"] - 0.10, ZB + 0.15), (xs, HOLE["y1"] + 0.05, ZT - 0.10), 0.12, 0.09, up=(1, 0, 0))
    a.box("Snow", (0.30, 1.20, 0.10), (xo - 0.75, (HOLE["y0"] + HOLE["y1"]) / 2, ZD + 0.05), bevel=0.04, smooth=True)
    # petite fenetre condamnee (face -X)
    xw = -xo
    a.box("GlassDark", (0.02, WINW["w"], WINW["h"]), (xw + 0.06, WINW["y"], WINW["z"] + WINW["h"] / 2))
    for ang in (35, -35):
        a.box("WoodDark", (0.03, WINW["w"] + 0.30, 0.16), (xw - 0.02, WINW["y"], WINW["z"] + WINW["h"] / 2), rot=(R(ang), 0, 0), grain=(0, 1, 0))
    a.box("WoodLight", (0.16, WINW["w"] + 0.20, 0.05), (xw - 0.04, WINW["y"], WINW["z"] - 0.025), grain=(0, 1, 0))
    # poteaux d'angle, sablieres
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("WoodLight", (0.16, 0.16, ZT - ZB), (sx * (xo - 0.05), sy * (yo - 0.05), (ZB + ZT) / 2), grain=(0, 0, 1), bevel=0.012)
        a.box("WoodLight", (0.18, D + 0.25, SB), (sx * (xo - 0.06), 0, ZT + SB / 2), grain=(0, 1, 0), bevel=0.01)
    # pignons en planches verticales
    for y, sy in ((yo, 1), (-yo, -1)):
        poly = gable_poly(-xo - 0.02, xo + 0.02, ZT, ZR0 + 1.0)
        a.prism("WoodDark", poly, 0.06, (0, y - sy * 0.03, 0), grain=(0, 0, 1), off=(rng.random(), 0.0))
    # --- porte, fenetre cassee, rideau, quai, lanterne, panneau d'epoque -----------------------------------------
    front_door(a)
    broken_window(a, rng)
    curtain(a)
    quai(a, rng)
    wall_lantern(a, DOOR["x"] - DOOR["w"] / 2 - 0.32, yo, 1.70)
    sw, sz0, sz1 = 1.55, 3.22, 3.70
    a.box("Sign", (sw, 0.05, sz1 - sz0), (0, yo + 0.035, (sz0 + sz1) / 2), rot=(0, R(-2.5), 0), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.box("Iron", (0.03, 0.012, 0.03), (sx * (sw / 2 - 0.08), yo + 0.065, (sz0 + sz1) / 2 + sx * 0.03))
    a.box("Snow", (sw - 0.10, 0.06, 0.03), (0, yo + 0.035, sz1 + 0.05), rot=(0, R(-2.5), 0), bevel=0.012, smooth=True)
    # --- charpente : pan -X entier ; pan +X effondre cote poulie (entre YR0 et YC) ----------------------------------
    for s in (-1, +1):
        Ls = (W / 2 + OVE) / math.cos(p)
        d = Vector((s * math.cos(p), 0, -math.sin(p)))
        n = Vector((s * math.sin(p), 0, math.cos(p)))
        rot = (0, s * p, 0)
        ys = np.linspace(YR0 + 0.10, YR1 - 0.10, 10)
        for i, y in enumerate(ys):
            Rp = Vector((0, y, ZR0))
            if s > 0 and y < YC:
                if i == 2:
                    continue                                   # chevron tombe (pose plus bas)
                f = rng.uniform(0.32, 0.62)
                end = Rp + d * (Ls * f) + n * (RAF_H / 2) - Vector((0, 0, rng.uniform(0.04, 0.22)))
                a.beam("WoodLight", Rp + d * (-0.08) + n * (RAF_H / 2), end, 0.08, RAF_H, up=n, bevel=0.006)
                continue
            a.beam("WoodLight", Rp + d * (-0.08) + n * (RAF_H / 2), Rp + d * Ls + n * (RAF_H / 2), 0.08, RAF_H, up=n, bevel=0.008)
        ya = YC if s > 0 else YR0
        Rp = Vector((0, (ya + YR1) / 2, ZR0))
        c = Rp + d * ((-0.10 + Ls + 0.035) / 2) + n * (RAF_H + DECK_T / 2)
        a.box("WoodDark", (Ls + 0.135, YR1 - ya, DECK_T), c, rot=rot, grain=(0, 1, 0))
        c = Rp + d * (Ls + 0.0175) + n * 0.07
        a.box("WoodLight", (0.035, YR1 - ya, 0.20), c, rot=rot, grain=(0, 1, 0))
        rakes = ((YR1, 1),) if s > 0 else ((YR1, 1), (YR0, -1))
        for yy, sy in rakes:
            Rq = Vector((0, yy - sy * 0.035, ZR0))
            c = Rq + d * ((Ls + 0.035 - 0.10) / 2) + n * 0.03
            a.box("WoodLight", (Ls + 0.135, 0.07, 0.30), c, rot=rot, bevel=0.01, grain=(1, 0, 0))
        snow_pan(a, s, Ls, rng, y0=(YC - 0.06) if s > 0 else None)
    a.cyl("Snow", 0.15, YR1 - YR0 + 0.04, (0, YR0 - 0.02, ZR0 + 0.34), rot=(R(-90), 0, 0), seg=10)
    # bord casse du voligeage : planches qui pendent dans le trou, neige dessus
    sp = Vector((math.cos(p), 0, -math.sin(p)))
    npl = Vector((math.sin(p), 0, math.cos(p)))
    for k, t in enumerate((0.55, 1.20, 1.85)):
        top = Vector((0, YC + 0.02, ZR0)) + sp * t + npl * (RAF_H + DECK_T)
        bot = top + Vector((0.12 * (k - 1), -rng.uniform(0.75, 1.15), -rng.uniform(0.45, 0.80)))
        a.beam("WoodDark", top, bot, 0.20, 0.03, up=(0, 0, 1))
        a.box("Snow", (0.18, 0.35, 0.04), tuple(top + (bot - top) * 0.25 + Vector((0, 0, 0.035))), bevel=0.012, smooth=True)
    # pans de voligeage affaisses sur les chevrons casses, encore enneiges (planche 30, « toit et poutres »)
    for t, yy, sag, tw, size in ((0.95, YC - 0.75, 0.30, 9.0, (1.00, 0.85)), (1.55, YC - 2.05, 0.55, -12.0, (0.90, 0.95))):
        c = Vector((0, yy, ZR0)) + sp * t + npl * (RAF_H + DECK_T / 2) - Vector((0, 0, sag))
        rot = (R(tw), p + R(14), 0)
        a.box("WoodDark", (size[0], size[1], DECK_T), tuple(c), rot=rot, grain=(0, 1, 0))
        m = Euler(rot, "XYZ").to_matrix()
        a.box("Snow", (size[0] - 0.12, size[1] - 0.10, 0.10), tuple(c + m @ Vector((0, 0, 0.06))), rot=rot, bevel=0.035, smooth=True)
    # chevron et panne tombes dans la piece, planche de rive arriere tombee au sol
    ys = np.linspace(YR0 + 0.10, YR1 - 0.10, 10)
    a.beam("WoodLight", (W / 2 - 0.15, ys[2], ZT + 0.05), (W / 2 - 1.75, ys[2] + 0.35, ZD + 0.06), 0.08, RAF_H, up=(0, 1, 0))
    a.beam("WoodLight", (W / 4, YC - 0.25, zr(W / 4) - 0.12), (W / 4 + 0.35, YR0 + 0.70, ZD + 0.12), 0.15, 0.17, up=(1, 0, 0))
    a.box("Snow", (0.45, 0.40, 0.06), (W / 4 + 0.20, (YC + YR0) / 2, (zr(W / 4) + ZD) / 2 + 0.12), rot=(R(-28), 0, 0), bevel=0.02, smooth=True)
    a.box("WoodLight", (1.70, 0.07, 0.28), (W / 2 + 0.75, yB - 0.75, 0.10), rot=(R(4), R(-8), R(-25)), grain=(1, 0, 0))
    # faitage et pannes (la panne +X est cassee au bord de l'effondrement), consoles sous les abouts avant
    for x in (0.0, -W / 4, W / 4):
        top = zr(x) + 0.01
        hh = 0.20 if x == 0.0 else 0.16
        y0 = (YC - 0.25) if x > 0 else YR0 + 0.05
        a.box("WoodLight", (0.15, YR1 - 0.05 - y0, hh), (x, (y0 + YR1 - 0.05) / 2, top - hh / 2), grain=(0, 1, 0), bevel=0.012)
        a.box("WoodLight", (0.12, 0.20, 0.09), (x, yo + 0.11, top - hh - 0.045), grain=(0, 1, 0), bevel=0.008)
    # --- poulie et potence (cote amont), pierres tombees, neige au sol, glacons -----------------------------------
    bullwheel(a)
    for (x, y, sz, rz) in ((W / 2 + 0.25, yB + 0.30, (0.42, 0.30, 0.22), 18), (W / 2 + 0.55, yB - 0.20, (0.34, 0.28, 0.18), -24),
                           (-W / 2 - 0.30, yF - 0.40, (0.40, 0.30, 0.20), 33), (-W / 2 - 0.15, yF + 0.10, (0.30, 0.26, 0.16), -12)):
        a.box("Stone", sz, (x, y, sz[2] / 2 - 0.03), rot=(R(rng.uniform(-8, 8)), R(rng.uniform(-8, 8)), R(rz)), bevel=0.03, off=STONE_OFF)
    a.box("SnowShade", (W + 0.40, 0.30, 0.26), (0, yB - 0.12, 0.12), bevel=0.09, smooth=True)
    a.box("SnowShade", (0.30, D - 0.30, 0.26), (-(W / 2 + 0.12), 0, 0.12), bevel=0.09, smooth=True)
    a.box("SnowShade", (0.28, 0.80, 0.22), (W / 2 + 0.12, yB + 0.30, 0.10), bevel=0.08, smooth=True)
    a.box("Snow", (0.70, 0.40, 0.12), (WINF["x"] + 0.10, yF + 0.22, 0.05), bevel=0.05, smooth=True)
    for s in (-1, 1):
        xe = s * (XE + 0.03)
        ze = ZP - TANP * OVE - 0.03
        y_lo = YR0 + 0.25 if s < 0 else YC + 0.20
        for i in range(6):
            y = y_lo + i * (YR1 - 0.25 - y_lo) / 5 + rng.uniform(-0.08, 0.08)
            a.cone("SnowShade", rng.uniform(0.018, 0.03), rng.uniform(0.08, 0.30), (xe, y, ze), rot=(R(180), 0, 0), seg=6)
    a.meta["rideau"] = (f"MeshPart `{NAME}_Curtain` (à renommer « Curtain » pour HeritageModels.SetOpen) : rideau à lames sur la face +X, "
                        f"baie y = {CURT['y0']:.2f} à {CURT['y1']:.2f} m, z = {ZB:.2f} à {CURT['z1']:.2f} m ; coffre et glissières restent quand il est levé")
    a.meta["panneau"] = (f"MeshPart `{NAME}_Sign` seule : planche {sw:.2f} × {sz1 - sz0:.2f} m sur le pignon de la porte (face −Z Roblox), "
                         f"z = {sz0:.2f}–{sz1:.2f} m ; cible d'un SurfaceGui (texte non modélisé)")
    a.meta["porte"] = f"pignon +Y Blender (−Z Roblox), centre x = {DOOR['x']:.2f} m, seuil {ZD:.2f} m, {DOOR['w']:.2f} × {DOOR['h']:.2f} m (≈ {DOOR['h'] / STUD:.1f} studs)"
    a.meta["poulie"] = f"horizontale, Ø {2 * WHEEL['r']:.2f} m, axe à z = {WHEEL['z']:.2f} m, côté amont (+Z Roblox), au coin de la face +X"
    a.meta["toit"] = f"deux pans de {PITCH:.0f}°, faîtage selon Z Roblox ; pan +X effondré sur {YC - YR0:.2f} m côté poulie"

# ---------------------------------------------------------------------------------------------------------
def uv_basis(n, g):
    Z = Vector((0, 0, 1))
    if g.length > 0.5:
        u = g - n * g.dot(n)
        if u.length > 0.35:
            u.normalize()
            v = n.cross(u)
            if v.z < -1e-6:
                u, v = -u, -v
            return u, v
    if abs(n.z) < 0.7:
        u = Z.cross(n).normalized()
        v = n.cross(u)
    else:
        u = Vector((1, 0, 0))
        u = (u - n * u.dot(n)).normalized()
        v = n.cross(u)
    return u, v

def build_objects(a, coll):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for bm in a.bms.values():
        for v in bm.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i]); mx[i] = max(mx[i], v.co[i])
    shift = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, 0))
    objs = []
    for key in sorted(a.bms):
        bm = a.bms[key]
        for v in bm.verts:
            v.co += shift
        if any(v.co.z < -1e-4 for v in bm.verts):
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
        bm.normal_update()
        for e in bm.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
        uv = bm.loops.layers.uv.verify()
        L = [bm.faces.layers.float.get(n) for n in OS.LAYERS]
        tex = TEX.get(TEX_ALIAS.get(key, key))
        tile = tex["tile"] if tex else 2.0
        for f in bm.faces:
            g = Vector((f[L[0]], f[L[1]], f[L[2]]))
            uo, vo = f[L[3]], f[L[4]]
            u_dir, v_dir = uv_basis(f.normal, g)
            for loop in f.loops:
                c = loop.vert.co
                cu, cv = c.dot(u_dir) / tile, c.dot(v_dir) / tile
                if tex and tex["grain"] == "V":
                    loop[uv].uv = (-cv + uo, cu + vo)
                else:
                    loop[uv].uv = (cu + uo, cv + vo)
        oname = f"{a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        bm.to_mesh(me)
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs, shift

_PBR = {}
def pbr_material(key):
    key = TEX_ALIAS.get(key, key)
    if key in _PBR and _PBR[key].name in bpy.data.materials:
        return _PBR[key]
    m = bpy.data.materials.new("M_" + key + "_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    def img(kind, cs, x):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(tex_path(key, kind), check_existing=True)
        node.image.colorspace_settings.name = cs
        node.location = (x, 0)
        return node
    c = img("diff", "sRGB", -700)
    nt.links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
    r = img("rough", "Non-Color", -700)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nn = img("nor_gl", "Non-Color", -900)
    nt.links.new(nn.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0
    _PBR[key] = m
    return m

def preview_material(key):
    return pbr_material(key) if TEX_ALIAS.get(key, key) in TEX else K.material(key)

def measure(objs):
    mn, mx = K.world_bbox(objs)
    d = mx - mn
    return dict(triangles=sum(K.tri_count(o) for o in objs), parts={o.name: K.tri_count(o) for o in objs},
                dims_m=[round(d.x, 3), round(d.y, 3), round(d.z, 3)], min=[round(v, 3) for v in mn], max=[round(v, 3) for v in mx])

def append_from(path, prefix):
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(prefix)]
    objs = []
    for ob in dst.objects:
        if ob is not None and ob.type == "MESH":
            bpy.context.scene.collection.objects.link(ob)
            objs.append(ob)
    return objs

def avatar(coll, x, y, name="Avatar"):
    """Avatar Roblox R15 schematique debout (5,2 studs), pour l'echelle. Rendu seulement, jamais exporte."""
    a = K.Asset(name)
    s = STUD
    z = 3 * s
    a.box("Concrete", (2 * s, 1 * s, 2 * s), (x, y, z))
    a.box("Plaster", (1.2 * s, 1.2 * s, 1.2 * s), (x, y, z + 1.6 * s), bevel=0.03)
    for sx in (-1, 1):
        a.box("Concrete", (1 * s, 1 * s, 2 * s), (x + sx * 1.5 * s, y, z))
        a.box("Roof", (1 * s, 1 * s, 2 * s), (x + sx * 0.5 * s, y, z - 2 * s))
    return a.build_objects(coll, clip_ground=False)

# ---------------------------------------------------------------------------------------------------------
def label(scene, cam, text, lens, aspect):
    hw = 18.0 / lens
    hh = hw / aspect
    cu = bpy.data.curves.new("Label", type="FONT")
    cu.body = text
    cu.size = hw * 0.055
    ob = bpy.data.objects.new("Label", cu)
    scene.collection.objects.link(ob)
    ob.parent = cam
    ob.location = (-hw * 0.95, hh * 0.84, -1.0)
    m = bpy.data.materials.new("M_Label")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*K.hex_rgb("1B2A4E"), 1)
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(em.outputs["Emission"], nt.nodes.get("Material Output").inputs["Surface"])
    cu.materials.append(m)

def render(bbox, path, text, res=(900, 650), direction=(-0.75, 1.55, 0.55), lens=40, margin=0.9):
    sc = bpy.context.scene
    K.setup_render(sc, res=res, samples=32)
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "None"
        sc.view_settings.exposure = 0.3
    except Exception:
        pass
    mn, mx = bbox
    K.add_ground(sc, 200)
    cam = K.frame_camera(sc, mn, mx, direction=direction, lens=lens, margin=margin, aspect=res[0] / res[1])
    if text:
        label(sc, cam, text, lens, res[0] / res[1])
    K.render_to(sc, path)
    for ob in [o for o in sc.objects if o.type in ("CAMERA", "FONT", "LIGHT") or o.name == "Ground"]:
        bpy.data.objects.remove(ob, do_unlink=True)

def load_px(p, crop=None):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    if crop:
        x0, y0, cw, ch = crop          # y0 compte depuis le BAS de l'image
        px = px[y0:y0 + ch, x0:x0 + cw]
    return px

def composite_row(parts, out, gap=8):
    h = parts[0].shape[0]
    row = []
    for i, px in enumerate(parts):
        if i:
            row.append(np.ones((h, gap, 4), dtype=np.float32))
        row.append(px)
    canvas = np.concatenate(row, axis=1)
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("cmp", canvas.shape[1], h, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)

# ---------------------------------------------------------------------------------------------------------
def rb(X, Y, Z):
    """Point Roblox local (studs) -> Blender (metres)."""
    return (X * STUD, -Z * STUD, Y * STUD)

def greybox(coll):
    """Greybox actuel de la gare, reconstruit d'apres HeritageModels.buildStation (rendu seulement, jamais exporte)."""
    g = K.Asset("Greybox")
    w, d, height = FOOT[0], FOOT[1], GREY_H
    wallTop = height * 0.62
    s = STUD
    def box(key, size, pos):
        g.box(key, (size[0] * s, size[2] * s, size[1] * s), rb(*pos))
    box("GbStone", (w + 1, 1.2, d + 1), (0, 0.6, 0))
    box("GbOldWood", (0.8, wallTop, d), (-w / 2 + 0.4, 1.2 + wallTop / 2, 0))
    for sign in (-1, 1):
        box("GbOldWood", (w, wallTop, 0.8), (0, 1.2 + wallTop / 2, sign * (d / 2 - 0.4)))
        box("GbGreyWood", (0.8, wallTop, d * 0.2), (w / 2 - 0.4, 1.2 + wallTop / 2, sign * d * 0.4))
    box("GbShutter", (0.4, wallTop - 0.4, d * 0.6), (w / 2 - 0.4, 1.2 + (wallTop - 0.4) / 2, 0))
    top, rise, half = 1.2 + wallTop, height - wallTop - 1.2, w / 2 + 0.6
    for sx in (-1, 1):
        prof = [(sx * half * s, top * s), (0, top * s), (0, (top + rise) * s)]
        g.prism("GbRoof", prof, (d + 1.2) * s, (0, 0, 0))
    box("Snow", (w * 0.8, 0.3, d * 0.9), (0, top + rise * 0.55, 0))
    g.cyl("GbRust", 4.5 * s, 0.8 * s, rb(0, wallTop * 0.7 - 0.4, d / 2 + 2.5), seg=24)
    return g.build_objects(coll, clip_ground=False)

def footprint(coll):
    """Contour de l'emprise de Config/Heritage (24 x 36 studs) dessine au sol (rendu seulement)."""
    f = K.Asset("Footprint")
    hx, hy, t = FOOT[0] * STUD / 2, FOOT[1] * STUD / 2, 0.05
    for sy in (-1, 1):
        f.box("Iron", (2 * hx, t, 0.01), (0, sy * hy, 0.005))
    for sx in (-1, 1):
        f.box("Iron", (t, 2 * hy, 0.01), (sx * hx, 0, 0.005))
    return f.build_objects(coll, clip_ground=False)

def composite_grid(rows, out, gap=8):
    """rows : liste de lignes (haut en premier), chaque ligne = liste d'images de meme hauteur."""
    lines = []
    for parts in rows:
        h = parts[0].shape[0]
        row = []
        for i, px in enumerate(parts):
            if i:
                row.append(np.ones((h, gap, 4), dtype=np.float32))
            row.append(px)
        lines.append(np.concatenate(row, axis=1))
    wmax = max(l.shape[1] for l in lines)
    stack = []
    for i, l in enumerate(reversed(lines)):            # Blender : ligne 0 = bas de l'image
        if i:
            stack.append(np.ones((gap, wmax, 4), dtype=np.float32))
        stack.append(l)
    canvas = np.concatenate(stack, axis=0)
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("grid", canvas.shape[1], canvas.shape[0], alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)

# ---------------------------------------------------------------------------------------------------------
def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")

MAPPED = ("WoodDark", "WoodLight", "Stone", "Sign")
USAGE = {
    "WoodDark": TEX["WoodDark"]["use"], "WoodLight": TEX["WoodLight"]["use"], "Stone": TEX["Stone"]["use"],
    "Sign": "panneau d'époque SEUL (planche de bois sur le pignon de la porte ; cible d'un SurfaceGui, texte non modélisé)",
    "Curtain": "rideau métallique à lames SEUL ; **renommé « Curtain »** par le script de finition (HeritageModels.SetOpen le rend invisible à l'ouverture)",
    "Rust": "grande poulie horizontale, potence, coffre et glissières du rideau (métal rouillé, matière Roblox CorrodedMetal)",
    "Iron": "câble cassé, pentures, poignée, clous, lanterne",
    "Glass": "lanterne de Marcel, allumée (Neon)",
    "GlassDark": "petits carreaux de la porte, éclats de vitre, fenêtre condamnée",
    "Snow": "neige des pans (le pan effondré n'en a plus), faîtière, rebords, débris, quai, appuis",
    "SnowShade": "congères au pied des murs, glaçons",
}
ATTACH = {}   # rempli par main() : attaches (coordonnees Roblox locales, studs) creees par le script de finition

def write_luau(parts):
    L = ["--!strict",
         "-- finish_heritage_oldstation_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_oldstation.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à",
         f"-- ReplicatedStorage.MET_Assets.Heritage.{NAME}) : sélectionner ce Model, coller ce fichier dans la barre de",
         "-- commande. Pose : nom exact « Curtain » sur le rideau (contrat de HeritageModels.SetOpen), matières des clés",
         "-- inconnues d'ApplyPalette (Rust, Curtain, Sign), lanterne en Neon, 4 SurfaceAppearance avec les images DÉJÀ",
         "-- envoyées pour la location (aucun nouvel envoi), aucune collision ni requête (contrat des vestiges), et des",
         "-- Attachments de repère (quai, guichet, lanterne, panneau). Annulable (Ctrl+Z). Statut : généré, NON exécuté.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "type Look = { material: Enum.Material, color: string }",
         "local LOOKS: { [string]: Look } = {"]
    for key in ("Rust", "Curtain", "Sign"):
        hx, rbx = K.PALETTE[key][0], K.PALETTE[key][1]
        L.append(f"\t{key} = {{ material = Enum.Material.{rbx}, color = \"{hx}\" }},")
    L.append(f"\tGlass = {{ material = Enum.Material.Neon, color = \"{K.PALETTE['Glass'][0]}\" }}, -- lanterne de Marcel, toujours allumée")
    L.append("}")
    L.append("-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0, envoyées pour la location v2.")
    L.append("local MAPS: { [string]: { string } } = {")
    for key in MAPPED:
        t = TEX[TEX_ALIAS.get(key, key)]
        L.append(f"\t{key} = {{ \"rbxassetid://{t['ids'][0]}\", \"rbxassetid://{t['ids'][1]}\", \"rbxassetid://{t['ids'][2]}\" }}, -- {t['id']}")
    L.append("}")
    L.append("-- Repères (studs, repère local du Model : pivot au sol au centre de l'emprise, +X = rideau, +Z = poulie).")
    L.append("local ATTACH: { [string]: Vector3 } = {")
    for k, v in ATTACH.items():
        L.append(f"\t{k} = Vector3.new({v[0]:.2f}, {v[1]:.2f}, {v[2]:.2f}),")
    L.append("}")
    L += ["",
          "local selected = Selection:Get()[1]",
          f"assert(selected and selected:IsA(\"Model\"), \"Sélectionner le Model {NAME}\")",
          "local model = selected :: Model",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition gare historique\")",
          "local done, maps = 0, 0",
          "local anchor: BasePart? = nil",
          "for _, part in model:GetDescendants() do",
          "\tif part:IsA(\"MeshPart\") then",
          "\t\tlocal key = string.match(part.Name, \"_(%a+)$\") or part.Name",
          "\t\tlocal look = LOOKS[key]",
          "\t\tif look then",
          "\t\t\tpart.Material = look.material",
          "\t\t\tpart.Color = Color3.fromHex(look.color)",
          "\t\tend",
          "\t\tpart.Anchored = true",
          "\t\tpart.CanCollide = false",
          "\t\tpart.CanTouch = false",
          "\t\tpart.CanQuery = false",
          "\t\tpart.CollisionFidelity = Enum.CollisionFidelity.Box -- jamais de collision : forme la moins coûteuse",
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
          "\t\t\t\twarn(`[MET] SurfaceAppearance non posée sur {part.Name} : {err}`)",
          "\t\t\tend",
          "\t\tend",
          "\t\tif key == \"Curtain\" then",
          "\t\t\tpart.Name = \"Curtain\" -- contrat HeritageModels.SetOpen (nom exact)",
          "\t\tend",
          "\t\tif key == \"Stone\" then",
          "\t\t\tanchor = part",
          "\t\tend",
          "\t\tdone += 1",
          "\tend",
          "end",
          "local pivot = model:GetPivot()",
          "if anchor then",
          "\tfor name, offset in ATTACH do",
          "\t\tif not anchor:FindFirstChild(name) then",
          "\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\tatt.Name = name",
          "\t\t\tatt.Parent = anchor",
          "\t\t\tatt.WorldCFrame = pivot * CFrame.new(offset)",
          "\t\tend",
          "\tend",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          f"print(`[MET] Gare historique : {{done}} MeshPart(s) (attendu {len(parts)}), {{maps}} SurfaceAppearance (attendu {len(MAPPED)}), Curtain = {{model:FindFirstChild(\"Curtain\", true) ~= nil}}`)",
          ""]
    with open(P_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(L))

def write_fiche(res, rel):
    d = res["dims_m"]
    st = lambda v: v / STUD
    L = []
    L.append(f"# Fiche d'import — Gare historique d'Émile, en ruine (`{NAME}`)\n")
    L.append(f"Famille `heritage` · généré le {datetime.date.today().isoformat()} par `tools/blender/model_heritage_oldstation.py` "
             "(procédure « Remodélisation réaliste », DEC-034) d'après la planche 30 du créateur (ruines de la station d'Émile, 1962) "
             "et la planche 14b (usure). Remplace, après accord du créateur, le greybox de `HeritageModels` (gare historique, "
             "chapitre 1 : prologue, accueil de Marcel, rideau levé à l'ouverture). **Ne modifie rien dans `src/`.**\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{rel(P_BLEND)}` (matériaux PBR de prévisualisation, textures en chemins relatifs) |")
    L.append(f"| Export | `{rel(P_FBX)}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(P_PNG)}` — comparatifs `{rel(P_REFCMP)}`, `{rel(P_CMP)}` |")
    L.append("| Reproduire | `blender --background --factory-startup --python tools/blender/model_heritage_oldstation.py -- .` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget bâtiment {BUDGET}) — {'OK' if res['triangles'] <= BUDGET else 'DÉPASSÉ'} ; greybox : 11 pièces |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (X × Y × Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(st(d[0]))} × {fr(st(d[1]))} × {fr(st(d[2]))} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(st(d[0]))} × {fr(st(d[2]))} × {fr(st(d[1]))} studs** (tolérance ± 2 %) |")
    ok = st(d[0]) <= FOOT[0] + 0.05 and st(d[1]) <= FOOT[1] + 0.05
    L.append(f"| Emprise (`Config/Heritage.Specs.OldStation.size`) | {FOOT[0]} × {FOOT[1]} studs (X, Z) — {'tient dans l’emprise' if ok else 'DÉBORDE'} ; hauteur du greybox : {GREY_H} studs |")
    L.append(f"| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | **+X Blender = +X Roblox = rideau** (face vers le front de neige, comme le greybox) ; **−Y Blender = +Z Roblox = poulie** (amont) ; "
             "+Y Blender = −Z Roblox = pignon de la porte et du panneau ; après l'insertion et le demi-tour de `FinishImport` |")
    L.append(f"| Maillages | {len(res['parts'])} objets (un par matière), triangulés, pas d'os ; UV **à l'échelle réelle** dans le sens du fil du bois |")
    L.append("")
    L.append("## Pièces (une MeshPart par matière)\n")
    L.append("| MeshPart | Triangles | Material Roblox | Color | SurfaceAppearance | Usage |\n|---|---|---|---|---|---|")
    for pname, t in sorted(res["parts"].items()):
        key = pname.rsplit("_", 1)[1]
        hx, rbx, _, _, _, _ = K.PALETTE[key]
        if key == "Glass":
            rbx = "Neon"
        tk = TEX_ALIAS.get(key, key)
        sa = (f"oui (`{TEX[tk]['id']}`)" + (" — images de WoodLight" if tk != key else "")) if tk in TEX else "non (matière Roblox)"
        L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {sa} | {USAGE.get(key, '')} |")
    L.append("")
    L.append("## SurfaceAppearance : **aucun nouvel envoi d'image**\n")
    L.append("Les images sont celles de la location (v2, V3, niveau 2), déjà sur Roblox (envoi en `assetType \"Image\"`, IDs dans `rental_l1_v2_FICHE.md`). "
             "Planches larges comme la location niveau 1 V3. Le métal rouillé utilise la matière Roblox `CorrodedMetal` (aucune image).\n")
    L.append("| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition |\n|---|---|---|---|---|")
    for part in MAPPED:
        t = TEX[TEX_ALIAS.get(part, part)]
        L.append(f"| `{NAME}_{part}` | {t['ids'][0]} | {t['ids'][1]} | {t['ids'][2]} | {fr(t['tile'], 3)} m |")
    L.append("")
    L.append("### Textures Poly Haven proposées (NON téléchargées, NON envoyées ; décision du créateur)\n")
    L.append("| Usage | Proposition Poly Haven (CC0) | Pourquoi |\n|---|---|---|")
    for row in PROPOSED:
        L.append(f"| {row[0]} | `{row[1]}` | {row[2]} |")
    L.append("")
    L.append("## Contrat avec le code (lecture seule de `src/`)\n")
    L.append("- `HeritageModels.Create` copie `ReplicatedStorage.MET_Assets.Heritage.MET_Heritage_OldStation` s'il existe, le pose pivot au "
             "centre de l'emprise, et met toutes ses pièces ancrées, sans collision ni contact.")
    L.append("- `HeritageModels.SetOpen` rend invisible toute BasePart nommée exactement **`Curtain`** : le script de finition renomme "
             f"`{NAME}_Curtain` en `Curtain`. Le coffre, les glissières et le comptoir restent visibles (station ouverte = guichet levé).")
    L.append("- Le script de finition met aussi `CanQuery = false` (contrat « sans requête » des vestiges, que `fromAsset` ne pose pas) et "
             "`CollisionFidelity = Box`.")
    L.append("- Attachments de repère créés sous la pièce `_Stone` (aucun code ne les lit aujourd'hui ; proposés au Lead) :")
    for k, v in ATTACH.items():
        L.append(f"  - `{k}` : ({v[0]:.2f}, {v[1]:.2f}, {v[2]:.2f}) studs dans le repère du Model")
    L.append("")
    L.append("## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)\n")
    L.append("1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.")
    L.append(f"2. `FinishImport` avec `{{ name = \"{NAME}\", folder = \"Heritage\", x = {st(d[0]):.2f}, y = {st(d[2]):.2f}, z = {st(d[1]):.2f}, parts = {len(res['parts'])} }}` "
             "(crée le dossier `MET_Assets.Heritage` s'il manque : à vérifier).")
    L.append("3. Sélectionner le Model rangé, coller `tools/blender/finish_heritage_oldstation_studio.luau` (Curtain, matières, 4 SurfaceAppearance, attaches).")
    L.append("4. Dans une vallée de test : vérifier la pose par `HeritageService` (pivot, orientation : rideau vers le front de neige), puis "
             "`SetOpen(true)` : seul le rideau disparaît.")
    L.append("5. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, avec le greybox à côté, de jour et de nuit (lanterne).")
    L.append("6. Ne garder ce modèle dans `MET_Assets.Heritage` qu'après accord du créateur (sa présence remplace le greybox pour tous).")
    L.append("\n## Notes\n")
    L.append("- Référence : planche du créateur `assets/references/objets/30_ruines-station-emile.jpg` (image générée, **référence seulement**). "
             "Le panneau est une planche nue : « STATION ÉMILE – 1962 » n'est pas modélisé ; le texte viendra d'un SurfaceGui (proposition au Lead / UI). "
             "Aucun logo ni marque (le bandeau « ALPIKA » de la planche est ignoré).")
    L.append("- Différences avec la planche : la face qui donne sur le front de neige (+X, imposée par `Config/Heritage`) porte le rideau du "
             "guichet et le quai demandés par l'histoire (« Émile baisse le rideau de la gare », « le quai de la gare ») ; l'effondrement du "
             "toit et la poulie y sont placés pour être vus en arrivant, alors que la planche les montre de l'autre côté. Pas de pylône "
             "à côté de la gare : les pylônes sont le vestige `OldChairlift`, posé ailleurs.")
    if res.get("meta"):
        L.append("\n## Repères (mètres, repère Blender ; studs = m / 0,28)\n")
        for k, v in res["meta"].items():
            L.append(f"- `{k}` : {v}")
    with open(P_FICHE, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")

PROPOSED = [
    ("Bardage plus gris et plus usé (planche 14b)", "weathered_planks", "bois grisé et fendu ; à confirmer dans le catalogue Poly Haven avant tout téléchargement"),
    ("Soubassement en gros blocs gris (planches 30 et 31)", "castle_brick_broken_06 ou stone_brick_wall_001", "blocs de granit plus gros que `rustic_stone_wall_02` ; idem, à confirmer"),
    ("Poulie et potence rouillées", "rusty_metal_02", "rouille plus riche que `CorrodedMetal` ; seulement si la qualité basse le justifie"),
]

# ---------------------------------------------------------------------------------------------------------
def main():
    for p in (P_BLEND, P_FBX, P_CMP):
        os.makedirs(os.path.dirname(p), exist_ok=True)
    rel = lambda p: os.path.relpath(p, ROOT).replace("\\", "/")
    bpy.context.preferences.filepaths.save_version = 0
    for key in TEX:
        for kind in ("diff", "nor_gl", "rough"):
            if not os.path.exists(tex_path(key, kind)):
                raise SystemExit("texture manquante : " + tex_path(key, kind))
    K.reset_scene()
    _PBR.clear()
    a = OS(NAME)
    build(a)
    objs, shift = build_objects(a, bpy.context.scene.collection)
    # reperes (construction -> repere final recentre -> Roblox local en studs : (x, z, -y) / 0,28)
    def to_rbx(x, y, z):
        return ((x + shift.x) / STUD, z / STUD, -(y + shift.y) / STUD)
    ATTACH["MET_Quai"] = to_rbx((QUAI["x0"] + QUAI["x1"]) / 2, 1.6, ZD)
    ATTACH["MET_Guichet"] = to_rbx(W / 2 - WF - T - 0.60, (CURT["y0"] + CURT["y1"]) / 2, ZD)
    ATTACH["MET_Lantern"] = to_rbx(DOOR["x"] - DOOR["w"] / 2 - 0.32, D / 2 - WF + 0.24, 1.77)
    ATTACH["MET_Sign"] = to_rbx(0, D / 2 - WF + 0.06, 3.46)
    for ob in objs:
        ob.data.materials.append(preview_material(ob.name.rsplit("_", 1)[1]))
    src = measure(objs)
    print("OS_SOURCE " + json.dumps({k: src[k] for k in ("triangles", "dims_m", "min", "max")}), flush=True)
    for im in bpy.data.images:
        if im.filepath:
            im.filepath = bpy.path.relpath(bpy.path.abspath(im.filepath), start=os.path.dirname(P_BLEND))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=P_BLEND)

    for ob in objs:
        ob.data.materials[0] = K.material(ob.name.rsplit("_", 1)[1])
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(
        filepath=P_FBX, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
        use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO",
    )

    if DO_RENDER:
        D_ = os.path.dirname(P_CMP)
        tmp = lambda n: os.path.join(D_, f"_tmp_{n}.png")
        av = ((-1.75 + shift.x), (D / 2 + 1.10 + shift.y))
        K.reset_scene(); _PBR.clear()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        avatar(bpy.context.scene.collection, av[0], av[1])
        allr = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        bb = K.world_bbox(allr)
        res_ = (CROP_FACE[2], CROP_FACE[3])
        render(bb, tmp("face"), "Rendu : face (pignon de la porte)", res=res_, direction=(-0.22, 1.0, 0.10), lens=45, margin=0.62)
        render(bb, tmp("34"), "Rendu : 3/4 côté front de neige (+X), côtés inversés / planche", res=res_, direction=(0.95, 0.80, 0.22), lens=45, margin=0.62)
        composite_grid([[load_px(P_REF30, CROP_FACE), load_px(tmp("face"))], [load_px(P_REF30, CROP_34), load_px(tmp("34"))]], P_REFCMP)
        # avant (greybox du code) | apres, meme camera, emprise dessinee
        footprint(bpy.context.scene.collection)
        cam = dict(res=(900, 700), direction=(1.0, 0.85, 0.65), lens=40, margin=0.80)
        hx, hy = FOOT[0] * STUD / 2 + 1.6, FOOT[1] * STUD / 2 + 1.6
        union = (Vector((-hx, -hy, 0)), Vector((hx, hy, 5.2)))
        render(union, tmp("apres"), f"APRÈS : gare en ruine (planche 30), {src['triangles']} triangles", **cam)
        K.reset_scene()
        greybox(bpy.context.scene.collection)
        footprint(bpy.context.scene.collection)
        avatar(bpy.context.scene.collection, av[0], av[1])
        render(union, tmp("avant"), "AVANT : greybox actuel (HeritageModels)", **cam)
        composite_row([load_px(tmp("avant")), load_px(tmp("apres"))], P_CMP)
        K.reset_scene()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_p = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(objs_p), P_PNG, f"{NAME} : {src['triangles']} triangles", res=(1000, 800), direction=(0.9, 0.9, 0.7), lens=50, margin=1.0)
        for n in ("face", "34", "avant", "apres"):
            os.remove(tmp(n))

    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=P_FBX, axis_forward="-Z", axis_up="Y")
    back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    res = measure(back)
    res["fbx_bytes"] = os.path.getsize(P_FBX)
    res["meta"] = a.meta
    uv_ok = all(len(o.data.uv_layers) >= 1 for o in back)
    dims_ok = all(abs(x - y) <= max(0.01, 0.01 * abs(y)) for x, y in zip(res["dims_m"], src["dims_m"]))
    tris_ok = res["triangles"] == src["triangles"]
    ground_ok = abs(res["min"][2]) < 0.005
    budget_ok = res["triangles"] <= BUDGET and max(res["parts"].values()) <= 20000
    foot_ok = res["dims_m"][0] / STUD <= FOOT[0] + 0.05 and res["dims_m"][1] / STUD <= FOOT[1] + 0.05
    center_ok = abs(res["min"][0] + res["max"][0]) < 0.01 and abs(res["min"][1] + res["max"][1]) < 0.01
    names_ok = {o.name.rsplit("_", 1)[1] for o in back} >= {"Curtain", "Sign"}
    height_ok = abs(res["dims_m"][2] / STUD - GREY_H) <= 0.10 * GREY_H
    ok = dims_ok and tris_ok and ground_ok and budget_ok and foot_ok and uv_ok and center_ok and names_ok and height_ok
    write_fiche(res, rel)
    write_luau(res["parts"])
    print("ASSET_REPORT " + json.dumps({
        "name": NAME, "ok": ok, "tris": res["triangles"], "budget": BUDGET, "parts": len(res["parts"]),
        "parts_tris": res["parts"], "dims_m": res["dims_m"], "dims_studs": [round(x / STUD, 2) for x in res["dims_m"]],
        "min": res["min"], "max": res["max"], "attach": {k: [round(c, 2) for c in v] for k, v in ATTACH.items()},
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "footprint": foot_ok,
                   "uv": uv_ok, "centered": center_ok, "names": names_ok, "height_vs_greybox": height_ok},
        "fbx_kb": res["fbx_bytes"] // 1024,
    }, ensure_ascii=False), flush=True)
    print(f"BUILD_DONE ok={ok}", flush=True)

main()
