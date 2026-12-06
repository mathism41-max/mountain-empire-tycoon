# remodel_rental_l2.py : location de skis NIVEAU 2 (chalet moyen bois et pierre) d'apres la planche 31
# (MET_Building_Rental_L2_V2). Proprietaire : art-blender-artist. Procedure "Remodelisation realiste" (DEC-034) ;
# DEC-036 (la planche 31 fixe les 3 niveaux ; la v2 de la planche 09 devient la base du niveau 2), DEC-037 (enseigne en
# bois). Ne remplace rien : MET_Building_Rental_L2 (kit, deja importe) et la v2 (rental_l1_v2.*) restent intacts.
#
# Base reprise de la v2 : corps 4,30 x 2,95 m, debords 0,36 / 0,60 / 0,28 m, pignon en facade (faitage selon Y),
# charpente a pannes apparentes et consoles, cheminee en pierre, memes textures (planches de 14 cm), meme profil de ski.
# Refait d'apres la vignette « NIVEAU 2 (CHALET MOYEN) » : rez-de-chaussee entier en pierre, etage et pignon en bois,
# guichet ouvert avec comptoir sur le mur +X, deux enseignes en bois (texte pose par le jeu), skis croises et fenetres
# chaudes au pignon, couronnes, gouttieres et descentes, deux rateliers de skis. Les fanions de la v2 sont retires
# (absents de la planche 31) ; les vitrines et la porte vitree double de la v2 sont remplacees.
#
# Usage (headless, Blender 5.3) :
#   blender --background --factory-startup --python tools/blender/remodel_rental_l2.py -- <racine_projet> [--no-render]
#
# Produit :
#   assets/blender/buildings/rental_l2_v2.blend
#   assets/models/buildings/rental_l2_v2.fbx            (une MeshPart par matiere)
#   assets/models/buildings/rental_l2_v2_preview.png
#   assets/models/buildings/rental_l2_v2_FICHE.md       (ecrite a partir de la RELECTURE du FBX)
#   tools/blender/finish_rental_l2_v2_studio.luau      (finition Studio : zones recolorables, collisions, SurfaceAppearance)
#   docs/reports/location-n2/blender-vs-planche31.png  (vignette « niveau 2 » de la planche 31 a gauche, rendu a droite)
#   docs/reports/location-n2/blender-niveaux-1-2.png   (niveau 1 V3 | niveau 2 | v2 d'origine, meme camera)
#
# Textures : les MEMES images que la v2 (copies _met deja envoyees sur Roblox, IDs dans rental_l1_v2_FICHE.md) ;
# ce script les LIT seulement. Aucun nouvel envoi d'image.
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

NAME = "MET_Building_Rental_L2_V2"
BUDGET = 10000
FOOT = (20, 14)          # emprise du jeu (studs), Config/Buildings.Rental (commune aux niveaux)
STUD = K.STUD
R = math.radians

P_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l2_v2.blend")
P_FBX = os.path.join(ROOT, "assets", "models", "buildings", "rental_l2_v2.fbx")
P_PNG = os.path.join(ROOT, "assets", "models", "buildings", "rental_l2_v2_preview.png")
P_FICHE = os.path.join(ROOT, "assets", "models", "buildings", "rental_l2_v2_FICHE.md")
P_LUAU = os.path.join(ROOT, "tools", "blender", "finish_rental_l2_v2_studio.luau")
P_V3_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1_v3.blend")
P_V2_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1_v2.blend")
P_CMP = os.path.join(ROOT, "docs", "reports", "location-n2", "blender-niveaux-1-2.png")
P_REFCMP = os.path.join(ROOT, "docs", "reports", "location-n2", "blender-vs-planche31.png")
P_REF31 = os.path.join(ROOT, "assets", "references", "objets", "31_location-3-niveaux.jpg")
REF_CROP = (1296, 666, 1265, 607)   # vignette « niveau 2 » (x, y depuis le BAS, largeur, hauteur) dans 2576 x 1438
TEXDIR = os.path.join(ROOT, "assets", "textures", "polyhaven")

# ---------------------------------------------------------------------------------------------------------
# Jeux de textures (images de la v2, deja sur Roblox). grain = axe de l'image le long duquel court le fil du bois.
TEX = {
    "WoodDark":  dict(id="wood_plank_wall", tile=1.553, grain="U", ids=("117065670730789", "112264497717864", "74853260293236"),
                      use="murets de l'étage en planches horizontales (≈ 14 cm, comme la v2), pignons en planches verticales, voligeage, habillage sous le comptoir, intérieur du guichet, plaques du guichet"),
    "WoodLight": dict(id="rough_wood", tile=0.50, grain="V", ids=("74725062607424", "137362725913208", "76947827820908"),
                      use="ceinture sur la pierre, sablières, faîtage et pannes, chevrons, consoles, linteaux, comptoir et étagères, râteliers, skis anciens croisés, cadres des ardoises"),
    "Stone":     dict(id="rustic_stone_wall_02", tile=1.50, grain="U", ids=("130650596302026", "133584089845373", "82038028687924"),
                      use="rez-de-chaussée entier en pierre (murs de 30 cm), marche, cheminée"),
}
TEX_ALIAS = {"Red": "WoodLight", "SignSide": "WoodLight"}   # enseignes en bois (DEC-037), chacune seule dans sa MeshPart

# Zones recolorables (Config/Customization : Rental = true) : pieces SANS ColorMap, matiere Roblox Wood (comme la V3).
K.PALETTE["Primary"] = ("5A3B26", "Wood", 0.70, 0.0, True, "vantail de porte (emplacement 1)")
K.PALETTE["Secondary"] = ("8A6446", "Wood", 0.70, 0.0, True, "encadrements (emplacement 2)")
K.PALETTE["Accent"] = ("6A4630", "Wood", 0.75, 0.0, True, "planches de rive des pignons (emplacement 3)")
# Enseignes : repli bois (si la SurfaceAppearance manque) au lieu du rouge du kit.
K.PALETTE["Red"] = ("8A6446", "Wood", 0.70, 0.0, True, "enseigne principale en bois (DEC-037)")
K.PALETTE["SignSide"] = ("8A6446", "Wood", 0.70, 0.0, True, "seconde enseigne en bois, au-dessus du guichet")
SLOTS = {"Primary": 1, "Secondary": 2, "Accent": 3}

def tex_path(key, kind):
    t = TEX[key]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k_met.png")

# ---------------------------------------------------------------------------------------------------------
class L2(K.Asset):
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


# ---------------------------------------------------------------------------------------------------------
# Dimensions (metres). Facade (pignon) cote +Y ; vue de face, la GAUCHE est +X (cote guichet, comme la planche),
# la porte est a droite du centre (x < 0).
W, D = 4.30, 3.10            # corps (faces exterieures) : largeur de la v2, profondeur +15 cm (debords reduits)
TS = 0.30                    # murs de pierre du rez-de-chaussee
T = 0.16                     # murets en bois de l'etage (cotes)
ZS = 2.30                    # haut de la pierre
ZW = ZS + 0.16               # haut de la ceinture en bois = depart du bois
ZT = 3.05                    # haut des murets lateraux (egout au-dessus de la seconde enseigne, comme la planche)
SB = 0.16                    # sablieres
ZP = ZT + SB                 # appui des chevrons
PITCH = 30.0
TANP = math.tan(R(PITCH))
OVE, OVF, OVB = 0.34, 0.50, 0.22   # debords (v2 : 0,36 / 0,60 / 0,28) : egouts (cotes X), pignon avant, pignon arriere
yF, yB = D / 2, -D / 2
ZR0 = ZP + TANP * W / 2      # sous-face des chevrons au faitage
RAF_H, DECK_T, SNOW_T = 0.13, 0.035, 0.24
XE = W / 2 + OVE
YR0, YR1 = yB - OVB, yF + OVF
ZD = 0.12                    # seuil de la porte
WIN_A = dict(x=1.30, w=0.80, z=0.80, h=1.05, cols=3, rows=3)    # fenetre gauche (vue de face)
WIN_B = dict(x=-1.50, w=0.62, z=0.85, h=1.00, cols=2, rows=3)   # fenetre droite
DOOR = dict(x=-0.20, w=0.90, h=1.96)                             # 1,96 m = 7,0 studs (Art Bible : 7)
GWIN = dict(x=0.43, w=0.50, z=3.05, h=0.68)                      # deux fenetres de pignon (x = +-)
GUI = dict(y0=-0.58, y1=1.00, zc=1.02, zt=2.05)                  # guichet sur le mur +X (comptoir zc, haut zt)
SWIN = dict(y=0.0, w=0.60, z=1.00, h=0.75)                       # petite fenetre du mur -X

def zr(x):
    return ZP + TANP * (W / 2 - abs(x))

def planks_off(a, z0):
    return (a.rng.random(), -z0 / TEX["WoodDark"]["tile"])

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

def gable_poly(x0, x1, z0, z1, ext=0.02):
    """Rectangle [x0, x1] x [z0, z1] coupe par les deux rampants (sous-face des chevrons)."""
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

def gable(a, y, sy, holes):
    """Pignon en planches verticales au-dessus de la ceinture (z = ZW), troue pour les fenetres (x0, x1, z0, z1)."""
    u0 = a.rng.random()
    X = W / 2 + 0.02
    pieces = []
    if holes:
        hz0 = min(h[2] for h in holes)
        hz1 = max(h[3] for h in holes)
        pieces.append((-X, X, ZW, hz0))
        cur = -X
        for x0, x1, _, _ in sorted(holes):
            pieces.append((cur, x0, hz0, hz1))
            cur = x1
        pieces.append((cur, X, hz0, hz1))
        pieces.append((-X, X, hz1, ZR0 + 1.0))
    else:
        pieces.append((-X, X, ZW, ZR0 + 1.0))
    for x0, x1, z0, z1 in pieces:
        poly = gable_poly(x0, x1, z0, z1)
        if poly:
            a.prism("WoodDark", poly, 0.06, (0, y - sy * 0.03, 0), grain=(0, 0, 1), off=(u0, 0.0))

def window(a, axis, s, c, z0, w, h, face, cols=2, rows=2, rec=0.14, lintel=True):
    """Fenetre a petits carreaux eclairee. axis 'Y' : facade normale +-Y (c = x du centre) ; 'X' : normale +-X (c = y).
    s = sens de la normale exterieure ; face = coordonnee de la face exterieure du mur. Dormant, petits bois,
    chambranles et appui = emplacement 2 (Secondary) ; linteau en bois clair (pierre) ou chapeau (pignon)."""
    def P(u, d, z):
        return (c + u, face + s * d, z) if axis == "Y" else (face + s * d, c + u, z)
    def S(su, sd, sz):
        return (su, sd, sz) if axis == "Y" else (sd, su, sz)
    gu = (1, 0, 0) if axis == "Y" else (0, 1, 0)
    a.box("Glass", S(w, 0.02, h), P(0, -rec, z0 + h / 2))
    fw = 0.06
    for su in (-1, 1):
        a.box("Secondary", S(fw, 0.10, h), P(su * (w / 2 - fw / 2), -rec + 0.03, z0 + h / 2))
    for zz in (z0 + fw / 2, z0 + h - fw / 2):
        a.box("Secondary", S(w, 0.10, fw), P(0, -rec + 0.03, zz))
    for i in range(1, cols):
        a.box("Secondary", S(0.035, 0.05, h - 2 * fw), P(-w / 2 + i * w / cols, -rec + 0.02, z0 + h / 2))
    for j in range(1, rows):
        a.box("Secondary", S(w - 2 * fw, 0.05, 0.035), P(0, -rec + 0.02, z0 + j * h / rows))
    cw = 0.09
    for su in (-1, 1):
        a.box("Secondary", S(cw, 0.04, h + 0.05), P(su * (w / 2 + cw / 2), 0.02, z0 + h / 2 + 0.025))
    a.box("Secondary", S(w + 2 * cw + 0.08, 0.18, 0.05), P(0, 0.06, z0 - 0.025), bevel=0.008)
    a.box("Snow", S(w + 2 * cw, 0.14, 0.05), P(0, 0.07, z0 + 0.02), bevel=0.02, smooth=True)
    if lintel:
        a.box("WoodLight", S(w + 2 * cw + 0.16, 0.07, 0.15), P(0, 0.025, z0 + h + 0.095), grain=gu, bevel=0.01)
        a.box("Snow", S(w + 2 * cw + 0.12, 0.08, 0.035), P(0, 0.03, z0 + h + 0.18), bevel=0.012, smooth=True)
    else:
        a.box("Secondary", S(w + 2 * cw + 0.06, 0.06, cw), P(0, 0.03, z0 + h + cw / 2 + 0.02), bevel=0.008)

def frame_rot(xa, ya, za):
    m = Matrix((Vector(xa).normalized(), Vector(ya).normalized(), Vector(za).normalized())).transposed()
    return tuple(m.to_euler("XYZ"))

SKI_PROF = [(0, 0), (1.38, 0), (1.47, 0.012), (1.55, 0.035), (1.60, 0.065), (1.62, 0.09),
            (1.605, 0.095), (1.58, 0.07), (1.53, 0.047), (1.46, 0.03), (1.38, 0.018), (0.04, 0.018), (0, 0.012)]

def ski(a, key, p, along, out, lean_deg, width=0.075, length=1.0):
    """Ski debout appuye contre un mur (normale exterieure `out`), spatule recourbee vers l'exterieur."""
    lam = R(lean_deg)
    xa = -Vector(out) * math.sin(lam) + Vector((0, 0, 1)) * math.cos(lam)
    za = xa.cross(Vector(along))
    rot = frame_rot(xa, along, za)
    prof = [(px * length, pz) for px, pz in SKI_PROF]
    a.prism(key, prof, width, p, rot=rot, grain=(1, 0, 0) if key == "WoodLight" else None)

def ski_pair(a, key, x, y, along, out, lean, rng, length=1.0):
    d = Vector(along)
    for k in (-1, 1):
        p = Vector((x, y, 0.0)) + d * (k * 0.06)
        ski(a, key, tuple(p), along, out, lean + rng.uniform(-0.8, 0.8), length=length * rng.uniform(0.98, 1.01))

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

def snow_pan(a, s, Ls, rng):
    """Couche de neige d'un pan (coussin arrondi, corniche cote egout), anneaux le long du faitage (Y)."""
    p = R(PITCH)
    d = Vector((s * math.cos(p), 0, -math.sin(p)))
    n = Vector((s * math.sin(p), 0, math.cos(p)))
    t0, te, hb = -0.14, Ls + 0.035, RAF_H + DECK_T
    prof = [(t0, 0.0), (te, 0.0), (te + 0.045, -0.035), (te + 0.09, 0.03), (te + 0.085, 0.14),
            (te + 0.035, 0.22), (te - 0.08, SNOW_T + 0.01), (t0, SNOW_T)]
    y0, y1 = YR0 - 0.02, YR1 + 0.02
    Ly = y1 - y0
    ys = [y0, y0 + 0.05, y0 + 0.16] + [y0 + 0.16 + i * (Ly - 0.32) / 5 for i in range(1, 5)] + [y1 - 0.16, y1 - 0.05, y1]
    fac = [0.45, 0.82, 0.97] + [1.0 + rng.uniform(-0.08, 0.08) for _ in range(4)] + [0.97, 0.82, 0.45]
    bm = a.bm("Snow")
    rings = []
    for y, f in zip(ys, fac):
        ring = []
        for (t, h) in prof:
            tt = t if t <= te else te + (t - te) * f
            hh = h * f if h > 0 else h
            Pt = Vector((0, 0, ZR0)) + d * tt + n * (hb + hh)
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

def crossed_skis(a, x, y, z, L=0.85):
    """Paire de skis anciens croises a plat sur le pignon (normale +Y), spatules vers l'exterieur."""
    for k, th in enumerate((58.0, 122.0)):
        t = R(th)
        xa = Vector((math.cos(t), 0, math.sin(t)))
        al = Vector((math.sin(t), 0, -math.cos(t)))
        rot = frame_rot(xa, al, xa.cross(al))
        sc = L / 1.62
        prof = [(px * sc, pz * 0.6) for px, pz in SKI_PROF]
        p0 = Vector((x, y + 0.005 + 0.02 * k, z)) - xa * (L / 2)
        a.prism("WoodLight", prof, 0.07, tuple(p0), rot=rot, grain=(1, 0, 0))
    a.box("Iron", (0.07, 0.02, 0.07), (x, y + 0.05, z), rot=(0, R(45), 0))

def wreath(a, c, n, r=0.11, t=0.03, seed=0):
    """Couronne de sapin (tore irregulier) et noeud rouge, accrochee a un mur de normale n (axe X ou Y)."""
    c, n = Vector(c), Vector(n).normalized()
    ez = Vector((0, 0, 1))
    eu = ez.cross(n).normalized()
    rng = random.Random(seed)
    bm = a.bm("Fir")
    nu, nv = 10, 4
    rings = []
    for i in range(nu):
        th = 2 * math.pi * i / nu
        radial = eu * math.cos(th) + ez * math.sin(th)
        cc = c + radial * r
        ring = []
        for j in range(nv):
            ph = 2 * math.pi * j / nv + math.pi / 4
            k = t * rng.uniform(0.85, 1.25)
            ring.append(bm.verts.new(cc + radial * (k * math.cos(ph)) + n * (k * 1.1 * math.sin(ph) + t)))
        rings.append(ring)
    for i in range(nu):
        r0, r1 = rings[i], rings[(i + 1) % nu]
        for j in range(nv):
            jj = (j + 1) % nv
            bm.faces.new((r0[j], r1[j], r1[jj], r0[jj]))
    a._clear()
    a._piece(bm, [v for rr in rings for v in rr], False, 0)
    b = c - ez * r + n * (2 * t + 0.012)
    big = abs(n.y) > 0.5
    a.box("PisteRed", (0.08, 0.025, 0.05) if big else (0.025, 0.08, 0.05), tuple(b))
    for su in (-1, 1):
        q = b + eu * (su * 0.022) - ez * 0.06
        a.box("PisteRed", (0.022, 0.015, 0.08) if big else (0.015, 0.022, 0.08), tuple(q))

def rack(a, xc, yc, w, colors, rng):
    """Ratelier en bois a treteaux (pieds en A), skis colores appuyes sur la lisse, devant la facade."""
    for sx in (-1, 1):
        x = xc + sx * w / 2
        for sy in (-1, 1):
            a.beam("WoodLight", (x, yc + sy * 0.24, 0.0), (x, yc + sy * 0.02, 0.88), 0.07, 0.045, up=(1, 0, 0), bevel=0.006)
    a.box("WoodLight", (w + 0.14, 0.07, 0.07), (xc, yc, 0.86), grain=(1, 0, 0), bevel=0.008)
    for sy in (-1, 1):
        a.box("WoodLight", (w, 0.05, 0.05), (xc, yc + sy * 0.13, 0.36), grain=(1, 0, 0))
    n = len(colors)
    for i, key in enumerate(colors):
        x = xc - w / 2 + 0.10 + i * (w - 0.20) / (n - 1)
        ski(a, key, (x, yc + 0.25, 0.0), (1, 0, 0), (0, 1, 0), 12.0 + rng.uniform(-2.0, 2.0), length=rng.uniform(0.96, 1.04))

def slate(a, axis, c, face, z, w=0.34, h=0.58):
    """Ardoise (tarifs, ecrits par le jeu si besoin) dans un cadre en bois clair."""
    if axis == "Y":
        a.box("WoodLight", (w + 0.06, 0.04, h + 0.06), (c, face + 0.02, z), grain=(0, 0, 1))
        a.box("PisteBlack", (w, 0.02, h), (c, face + 0.045, z))
    else:
        a.box("WoodLight", (0.04, w + 0.06, h + 0.06), (face + 0.02, c, z), grain=(0, 0, 1))
        a.box("PisteBlack", (0.02, w, h), (face + 0.045, c, z))

def door(a):
    """Porte d'entree a petits carreaux en partie haute (emplacement 1), chambranle (emplacement 2), marche."""
    dx, dw, dh = DOOR["x"], DOOR["w"], DOOR["h"]
    z0 = ZD
    yl = yF - 0.13
    lw = dw - 0.04
    st = 0.10
    iw = lw - 2 * st
    for su in (-1, 1):
        a.box("Primary", (st, 0.05, dh - 0.02), (dx + su * (lw / 2 - st / 2), yl, z0 + dh / 2))
    zg0 = z0 + 0.98
    a.box("Primary", (iw, 0.05, zg0 - z0 - 0.02), (dx, yl, (z0 + zg0) / 2))
    a.box("Primary", (iw, 0.05, 0.12), (dx, yl, z0 + dh - 0.08))
    a.box("Primary", (iw, 0.05, 0.08), (dx, yl, zg0 + 0.03))
    gz0, gz1 = zg0 + 0.07, z0 + dh - 0.14
    a.box("Glass", (iw, 0.02, gz1 - gz0), (dx, yl - 0.005, (gz0 + gz1) / 2))
    a.box("Primary", (0.03, 0.04, gz1 - gz0), (dx, yl + 0.005, (gz0 + gz1) / 2))
    for k in (1, 2):
        a.box("Primary", (iw, 0.04, 0.03), (dx, yl + 0.005, gz0 + k * (gz1 - gz0) / 3))
    for su in (-1, 1):
        a.box("Primary", (iw / 2 - 0.06, 0.02, 0.62), (dx + su * iw / 4, yl + 0.03, z0 + 0.50))
    a.box("Iron", (0.04, 0.02, 0.16), (dx - lw / 2 + 0.12, yl + 0.035, z0 + 1.00))
    a.box("Iron", (0.03, 0.06, 0.03), (dx - lw / 2 + 0.12, yl + 0.06, z0 + 1.04))
    cw = 0.10
    for su in (-1, 1):
        a.box("Secondary", (cw, 0.06, dh + 0.06), (dx + su * (dw / 2 + cw / 2), yF + 0.03, z0 + (dh + 0.06) / 2))
    a.box("Secondary", (dw + 2 * cw + 0.06, 0.07, 0.08), (dx, yF + 0.035, z0 + dh + 0.10), bevel=0.006)
    a.box("Snow", (dw + 2 * cw + 0.02, 0.07, 0.03), (dx, yF + 0.04, z0 + dh + 0.155), bevel=0.01, smooth=True)
    a.box("Stone", (dw + 0.30, 0.40, ZD), (dx, yF + 0.20, ZD / 2), bevel=0.02)

def guichet(a, rng):
    """Guichet ouvert sur le mur +X : habillage en planches sous le comptoir, comptoir sur consoles, interieur
    eclaire (etageres, chaussures, skis), chambranle (emplacement 2), linteau a trois plaques, ardoise a cote."""
    y0, y1, zc, zt = GUI["y0"], GUI["y1"], GUI["zc"], GUI["zt"]
    xf = W / 2
    xi = xf - TS
    xb = xi - 0.55
    ym, L = (y0 + y1) / 2, y1 - y0
    a.box("WoodDark", (0.05, L, zc - 0.02), (xf - 0.10, ym, (zc - 0.02) / 2), grain=(0, 0, 1), off=(rng.random(), 0.0))
    a.box("WoodLight", (0.46, L + 0.18, 0.06), (xf + 0.05, ym, zc + 0.03), grain=(0, 1, 0), bevel=0.01)
    for yy in (y0 + 0.18, y1 - 0.18):
        a.beam("WoodLight", (xf - 0.04, yy, zc - 0.34), (xf + 0.22, yy, zc - 0.005), 0.06, 0.06, up=(0, 1, 0), bevel=0.006)
    # interieur
    a.box("WoodDark", (0.04, L, zt - zc), (xb, ym, (zc + zt) / 2), grain=(0, 1, 0), off=planks_off(a, zc))
    for yy, s in ((y0, 1), (y1, -1)):
        a.box("WoodDark", (xi - xb + 0.02, 0.04, zt - zc), ((xb + xi) / 2, yy + s * 0.02, (zc + zt) / 2), grain=(1, 0, 0))
    a.box("WoodDark", (xf - xb, L, 0.04), ((xb + xf) / 2, ym, zt + 0.02), grain=(0, 1, 0))
    a.box("WoodLight", (xi - xb, L, 0.04), ((xb + xi) / 2, ym, zc + 0.02), grain=(0, 1, 0))
    ys0, ys1 = y0 + 0.05, y1 - 0.45
    for zz in (1.42, 1.74):
        a.box("WoodLight", (0.24, ys1 - ys0, 0.03), (xb + 0.14, (ys0 + ys1) / 2, zz), grain=(0, 1, 0))
        for j in range(4):
            yj = ys0 + 0.12 + j * (ys1 - ys0 - 0.24) / 3
            a.box("PisteBlack", (0.20, 0.11, 0.15), (xb + 0.13, yj, zz + 0.09))
    for j, key in enumerate(("PisteRed", "PisteBlue", "PisteRed", "PisteBlack")):
        a.box(key, (0.02, 0.07, zt - zc - 0.10), (xb + 0.04 + 0.012 * j, y1 - 0.38 + j * 0.085, (zc + zt) / 2),
              rot=(R(rng.uniform(-3, 3)), 0, 0))
    a.box("Glass", (0.30, L - 0.20, 0.015), (xi - 0.25, ym, zt - 0.006))     # plafonnier chaud
    # chambranle, linteau, plaques, ardoise
    for yy, s in ((y0, -1), (y1, 1)):
        a.box("Secondary", (0.05, 0.10, zt - zc + 0.04), (xf + 0.025, yy + s * 0.05, (zc + zt) / 2 + 0.02))
    a.box("WoodLight", (0.08, L + 0.34, 0.20), (xf + 0.03, ym, zt + 0.12), grain=(0, 1, 0), bevel=0.01)
    for j in range(3):
        a.box("WoodDark", (0.025, 0.40, 0.11), (xf + 0.08, y0 + 0.25 + j * 0.50, zt + 0.12), grain=(0, 1, 0))
    slate(a, "X", -1.03, xf, 1.38)

# ---------------------------------------------------------------------------------------------------------
def build(a):
    rng = random.Random(32)
    p = R(PITCH)
    STONE_OFF = (0.0, 0.0)          # UV continues d'un bloc de pierre a l'autre (projection a l'echelle reelle)
    # --- rez-de-chaussee en pierre (murs de 30 cm), baies ---------------------------------------------------
    op = lambda d: (d["x"] - d["w"] / 2, d["x"] + d["w"] / 2, d["z"], d["z"] + d["h"])
    door_op = (DOOR["x"] - DOOR["w"] / 2, DOOR["x"] + DOOR["w"] / 2, ZD, ZD + DOOR["h"])
    wall_segments(a, "Stone", "X", yF, -1, TS, -W / 2, W / 2, 0.0, ZS, [op(WIN_A), op(WIN_B), door_op], off=STONE_OFF)
    wall_segments(a, "Stone", "X", yB, +1, TS, -W / 2, W / 2, 0.0, ZS, [], off=STONE_OFF)
    yi = D / 2 - TS
    wall_segments(a, "Stone", "Y", W / 2, -1, TS, -yi, yi, 0.0, ZS, [(GUI["y0"], GUI["y1"], 0.0, GUI["zt"])], off=STONE_OFF)
    sw_ = (SWIN["y"] - SWIN["w"] / 2, SWIN["y"] + SWIN["w"] / 2, SWIN["z"], SWIN["z"] + SWIN["h"])
    wall_segments(a, "Stone", "Y", -W / 2, +1, TS, -yi, yi, 0.0, ZS, [sw_], off=STONE_OFF)
    # --- ceinture en bois sur la pierre, neige sur le rebord ------------------------------------------------
    for y, sy in ((yF, 1), (yB, -1)):
        a.box("WoodLight", (W + 0.10, 0.12, ZW - ZS), (0, y - sy * 0.01, (ZS + ZW) / 2), grain=(1, 0, 0), bevel=0.01)
        a.box("Snow", (W + 0.06, 0.07, 0.035), (0, y + sy * 0.025, ZW + 0.012), bevel=0.012, smooth=True)
    for sx in (-1, 1):
        a.box("WoodLight", (0.12, D + 0.10, ZW - ZS), (sx * (W / 2 - 0.01), 0, (ZS + ZW) / 2), grain=(0, 1, 0), bevel=0.01)
        a.box("Snow", (0.07, D + 0.06, 0.035), (sx * (W / 2 + 0.025), 0, ZW + 0.012), bevel=0.012, smooth=True)
    # --- etage : murets lateraux en planches, sablieres dont les abouts traversent les pignons --------------
    for sx in (-1, 1):
        a.box("WoodDark", (T, D, ZT - ZW), (sx * (W / 2 - T / 2), 0, (ZW + ZT) / 2), grain=(0, 1, 0), off=planks_off(a, ZW))
        a.box("WoodLight", (0.20, D + 0.30, SB), (sx * (W / 2 - 0.06), 0, ZT + SB / 2), grain=(0, 1, 0), bevel=0.012)
    holes = [(sx * GWIN["x"] - GWIN["w"] / 2, sx * GWIN["x"] + GWIN["w"] / 2, GWIN["z"], GWIN["z"] + GWIN["h"]) for sx in (-1, 1)]
    gable(a, yF, 1, holes)
    gable(a, yB, -1, [])
    # --- baies du rez-de-chaussee, porte, fenetres de pignon ------------------------------------------------
    for d in (WIN_A, WIN_B):
        window(a, "Y", +1, d["x"], d["z"], d["w"], d["h"], yF, cols=d["cols"], rows=d["rows"])
    window(a, "X", -1, SWIN["y"], SWIN["z"], SWIN["w"], SWIN["h"], -W / 2, cols=2, rows=2)
    door(a)
    for sx in (-1, 1):
        window(a, "Y", +1, sx * GWIN["x"], GWIN["z"], GWIN["w"], GWIN["h"], yF, cols=2, rows=2, rec=0.05, lintel=False)
    # --- enseigne principale en bois (DEC-037), seule dans sa MeshPart : cible du SurfaceGui « Location » ---
    sz0, sz1, sw = 2.52, 2.86, 1.80
    fb = 0.05                                   # cadre sombre : l'enseigne se detache du bardage
    a.box("Red", (sw, 0.05, sz1 - sz0), (0, yF + 0.045, (sz0 + sz1) / 2), grain=(1, 0, 0))
    for zz in (sz0 - fb / 2, sz1 + fb / 2):
        a.box("WoodDark", (sw + 2 * fb, 0.08, fb), (0, yF + 0.05, zz), grain=(1, 0, 0), bevel=0.008)
    for sx in (-1, 1):
        a.box("WoodDark", (fb, 0.08, sz1 - sz0), (sx * (sw / 2 + fb / 2), yF + 0.05, (sz0 + sz1) / 2), grain=(0, 0, 1), bevel=0.008)
        for zz in (sz0 + 0.07, sz1 - 0.07):
            a.box("Iron", (0.03, 0.012, 0.03), (sx * (sw / 2 - 0.08), yF + 0.075, zz))
    a.box("Snow", (sw + 2 * fb, 0.08, 0.03), (0, yF + 0.05, sz1 + fb + 0.012), bevel=0.012, smooth=True)
    # --- seconde enseigne (SignSide, seule) au-dessus du guichet, sur le muret +X ----------------------------
    gy0, gy1 = GUI["y0"], GUI["y1"]
    gl = gy1 - gy0 - 0.10
    gm = (gy0 + gy1) / 2
    a.box("SignSide", (0.05, gl, 0.30), (W / 2 + 0.045, gm, 2.67), grain=(0, 1, 0))
    for zz in (2.50, 2.84):
        a.box("WoodDark", (0.08, gl + 0.10, 0.04), (W / 2 + 0.05, gm, zz), grain=(0, 1, 0), bevel=0.008)
    for sy in (-1, 1):
        a.box("WoodDark", (0.08, 0.05, 0.30), (W / 2 + 0.05, gm + sy * (gl / 2 + 0.025), 2.67), grain=(0, 0, 1), bevel=0.008)
        for zz in (2.59, 2.75):
            a.box("Iron", (0.012, 0.03, 0.03), (W / 2 + 0.075, gm + sy * (gl / 2 - 0.08), zz))
    guichet(a, rng)
    # --- pignon : skis anciens croises, couronnes ; facade : ardoise, lanterne, couronnes --------------------
    for sx in (-1, 1):
        crossed_skis(a, sx * 1.40, yF, 3.00)
    wreath(a, (0, yF + 0.02, 3.34), (0, 1, 0), r=0.10, t=0.028, seed=1)
    for sx in (-1, 1):
        wreath(a, (sx * 0.95, yF + 0.01, 2.20), (0, 1, 0), seed=2 + sx)
    wreath(a, (W / 2 + 0.01, 1.28, 2.12), (1, 0, 0), seed=7)
    slate(a, "Y", 0.60, yF, 1.30)
    wall_lantern(a, -0.92, yF + 0.03, 1.50)
    # --- charpente : chevrons, voligeage, planches d'egout, rives (emplacement 3), neige ---------------------
    for s in (+1, -1):
        Ls = (W / 2 + OVE) / math.cos(p)
        d = Vector((s * math.cos(p), 0, -math.sin(p)))
        n = Vector((s * math.sin(p), 0, math.cos(p)))
        rot = (0, s * p, 0)
        for y in np.linspace(YR0 + 0.10, YR1 - 0.10, 8):
            Rp = Vector((0, y, ZR0))
            a.beam("WoodLight", Rp + d * (-0.08) + n * (RAF_H / 2), Rp + d * Ls + n * (RAF_H / 2), 0.08, RAF_H, up=n, bevel=0.008)
        Rp = Vector((0, (YR0 + YR1) / 2, ZR0))
        c = Rp + d * ((-0.10 + Ls + 0.035) / 2) + n * (RAF_H + DECK_T / 2)
        a.box("WoodDark", (Ls + 0.135, YR1 - YR0, DECK_T), c, rot=rot, grain=(0, 1, 0))
        c = Rp + d * (Ls + 0.0175) + n * 0.07
        a.box("WoodLight", (0.035, YR1 - YR0, 0.20), c, rot=rot, grain=(0, 1, 0))
        for yy, sy in ((YR1, 1), (YR0, -1)):
            Rq = Vector((0, yy - sy * 0.035, ZR0))
            c = Rq + d * ((Ls + 0.035 - 0.10) / 2) + n * 0.03
            a.box("Accent", (Ls + 0.135, 0.07, 0.30), c, rot=rot, bevel=0.01)
        snow_pan(a, s, Ls, rng)
    a.cyl("Snow", 0.17, YR1 - YR0 + 0.04, (0, YR0 - 0.02, ZR0 + 0.37), rot=(R(-90), 0, 0), seg=10)
    for x in (0.0, W / 4, -W / 4):
        top = zr(x) + 0.01
        hh = 0.24 if x == 0.0 else 0.18
        a.box("WoodLight", (0.17, YR1 - YR0 - 0.10, hh), (x, (YR0 + YR1) / 2, top - hh / 2), grain=(0, 1, 0), bevel=0.012)
        zb = top - hh
        a.box("WoodLight", (0.13, 0.22, 0.10), (x, yF + 0.12, zb - 0.05), grain=(0, 1, 0), bevel=0.008)
        if x != 0.0:
            a.beam("WoodLight", (x, yF + 0.03, zb - 0.36), (x, yF + 0.33, zb + 0.01), 0.09, 0.09, up=(1, 0, 0), bevel=0.008)
    # --- gouttieres, descentes (avant -X, arriere +X) ---------------------------------------------------------
    zg = ZP - TANP * OVE - 0.12
    for sx in (-1, 1):
        a.cyl("Iron", 0.055, YR1 - YR0 + 0.04, (sx * (XE + 0.05), YR0 - 0.02, zg), rot=(R(-90), 0, 0), seg=8)
    for sx, yy in ((1, -1.42), (-1, 1.42)):
        xg, xw = sx * (XE + 0.05), sx * (W / 2 + 0.10)
        a.beam("Iron", (xg, yy, zg), (xw, yy, zg - 0.26), 0.07, 0.07, up=(0, 1, 0))
        a.beam("Iron", (xw, yy, zg - 0.23), (xw, yy, 0.20), 0.07, 0.07, up=(0, 1, 0))
        a.beam("Iron", (xw, yy, 0.23), (xw + sx * 0.16, yy, 0.06), 0.07, 0.07, up=(0, 1, 0))
        for zz in (0.90, 1.90):
            a.box("Iron", (0.10, 0.02, 0.03), (sx * (W / 2 + 0.05), yy, zz))
    # --- cheminee en pierre (pan -X, vers l'arriere, comme la v2) ----------------------------------------------
    cx, cy = -1.05, -0.70
    cz0, cz1 = zr(cx) - 0.2, zr(cx) + 0.80
    a.box("Stone", (0.52, 0.52, cz1 - cz0), (cx, cy, (cz0 + cz1) / 2), bevel=0.02, off=STONE_OFF)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Stone", (0.10, 0.10, 0.13), (cx + sx * 0.20, cy + sy * 0.20, cz1 + 0.065))
    a.box("Stone", (0.66, 0.66, 0.06), (cx, cy, cz1 + 0.16), bevel=0.012)
    a.box("Snow", (0.62, 0.62, 0.09), (cx, cy, cz1 + 0.215), bevel=0.035, smooth=True)
    # --- rateliers de skis colores devant la facade ------------------------------------------------------------
    rack(a, 0.92, yF + 0.25, 1.00, ["PisteRed", "PisteBlue", "PisteRed", "PisteBlack", "PisteBlue", "WoodLight", "PisteRed"], rng)
    rack(a, -2.05, yF + 0.25, 0.85, ["PisteBlue", "PisteRed", "PisteBlack", "PisteRed", "PisteBlue"], rng)
    # --- neige au sol, glacons ----------------------------------------------------------------------------------
    a.box("SnowShade", (W + 0.45, 0.30, 0.24), (0, yB - 0.12, 0.12), bevel=0.09, smooth=True)
    a.box("SnowShade", (0.30, D - 0.4, 0.24), (-(W / 2 + 0.12), -0.10, 0.12), bevel=0.09, smooth=True)
    a.box("SnowShade", (0.30, GUI["y0"] + D / 2 - 0.15, 0.22), (W / 2 + 0.12, (GUI["y0"] - D / 2) / 2 - 0.05, 0.11), bevel=0.08, smooth=True)
    a.box("Snow", (0.55, 0.32, 0.10), (WIN_B["x"] - 0.10, yF + 0.20, 0.05), bevel=0.04, smooth=True)
    a.box("Snow", (0.45, 0.30, 0.09), (W / 2 + 0.20, GUI["y1"] + 0.30, 0.045), bevel=0.035, smooth=True)
    for sx in (-1, 1):
        xe = sx * (XE + 0.05)
        for i in range(8):
            y = YR0 + 0.25 + i * (YR1 - YR0 - 0.5) / 7 + rng.uniform(-0.08, 0.08)
            a.cone("SnowShade", rng.uniform(0.018, 0.03), rng.uniform(0.08, 0.30), (xe, y, zg - 0.04), rot=(R(180), 0, 0), seg=6)
    a.meta["porte"] = (f"porte à petits carreaux, centre x = {DOOR['x']:.2f} m (à droite du centre vue de face), seuil z = {ZD:.2f} m, "
                       f"{DOOR['w']:.2f} × {DOOR['h']:.2f} m (≈ {DOOR['h'] / STUD:.1f} studs)")
    a.meta["enseigne"] = (f"MeshPart `{NAME}_Red` seule : planche {sw:.2f} × {sz1 - sz0:.2f} m sur le pignon, face avant "
                          f"(+Y Blender = façade −Z Roblox) à z = {sz0:.2f}–{sz1:.2f} m ; cible du SurfaceGui « Location » (texte non modélisé)")
    a.meta["enseigne_2"] = (f"MeshPart `{NAME}_SignSide` seule : planche {fr(gl)} × 0,30 m sur le muret +X Blender "
                            "(= face Left du modèle dans Roblox après le demi-tour de FinishImport, à vérifier à l'import), "
                            "z = 2,52–2,82 m, au-dessus du guichet ; second SurfaceGui « Location » possible")
    a.meta["guichet"] = (f"mur +X Blender, ouverture y = {gy0:.2f} à {gy1:.2f} m, comptoir à z = {GUI['zc']:.2f} m "
                         f"(≈ {GUI['zc'] / STUD:.1f} studs), haut {GUI['zt']:.2f} m")
    a.meta["toit"] = f"deux pans de {PITCH:.0f}°, faîtage selon la profondeur (pignon en façade), débords : égouts {OVE:.2f} m, pignon avant {OVF:.2f} m, arrière {OVB:.2f} m"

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
        L = [bm.faces.layers.float.get(n) for n in L2.LAYERS]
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
def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")

MAPPED = ("WoodDark", "WoodLight", "Stone", "Red", "SignSide")
USAGE = {
    "WoodDark": TEX["WoodDark"]["use"], "WoodLight": TEX["WoodLight"]["use"], "Stone": TEX["Stone"]["use"],
    "Red": "enseigne principale SEULE (planche de bois sur le pignon, DEC-037 ; cible du SurfaceGui « Location »)",
    "SignSide": "seconde enseigne SEULE (planche de bois au-dessus du guichet ; second SurfaceGui « Location » possible)",
    "Primary": "**emplacement 1** (suffixe `_Primary`) : vantail de la porte (montants, traverses, panneaux, petits bois)",
    "Secondary": "**emplacement 2** (suffixe `_Secondary`) : dormants, petits bois, chambranles et appuis des 5 fenêtres, chambranle de porte, chambranle du guichet",
    "Accent": "**emplacement 3** (suffixe `_Accent`) : planches de rive des deux pignons",
    "Glass": "vitres chaudes (#FFB65C), lanterne, plafonnier du guichet (Neon la nuit, côté jeu)",
    "Iron": "gouttières, descentes et colliers, lanterne, poignée, clous des enseignes, attache des skis croisés",
    "Fir": "4 couronnes de sapin",
    "Snow": "neige des pans (corniche arrondie), faîtière, rebords de la ceinture, appuis, linteaux, enseigne, cheminée, plaques au sol",
    "SnowShade": "congères au pied des murs, glaçons sous les gouttières",
    "PisteRed": "skis rouges (râteliers, guichet), nœuds des couronnes",
    "PisteBlue": "skis bleus (râteliers, guichet)",
    "PisteBlack": "skis noirs, chaussures sur les étagères du guichet, deux ardoises",
}

def write_luau(parts):
    L = ["--!strict",
         "-- finish_rental_l2_v2_studio.luau : GÉNÉRÉ par tools/blender/remodel_rental_l2.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à",
         f"-- ReplicatedStorage.MET_Assets.Buildings.{NAME}) : sélectionner ce Model, coller ce fichier dans la barre",
         "-- de commande. Pose : matière + couleur d'origine des 3 zones recolorables et des 2 enseignes (ApplyPalette ne",
         "-- connaît ni Primary, ni Secondary, ni SignSide, et peindrait `_Accent` en bleu de piste), CollisionFidelity",
         "-- Default sur les pièces solides (ApplyPalette met Box), et 5 SurfaceAppearance avec les images DÉJÀ envoyées",
         "-- pour la v2 (aucun nouvel envoi). Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "-- Pièces en matière Roblox Wood : 3 zones recolorables (sans texture) et repli des 2 enseignes texturées.",
         "local WOOD: { [string]: string } = {"]
    for key in ("Primary", "Secondary", "Accent", "Red", "SignSide"):
        L.append(f"\t{key} = \"{K.PALETTE[key][0]}\",")
    L.append("}")
    L.append("-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0, envoyées pour la v2.")
    L.append("local MAPS: { [string]: { string } } = {")
    for key in MAPPED:
        t = TEX[TEX_ALIAS.get(key, key)]
        ids = t["ids"]
        note = t["id"] + (" (enseigne en bois, DEC-037)" if key in TEX_ALIAS else "")
        L.append(f"\t{key} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {note}")
    L.append("}")
    L.append("-- Décor sans collision (ApplyPalette les règle déjà ; rappel pour Fir, clé du kit non solide).")
    L.append("local DECOR: { [string]: boolean } = { Snow = true, SnowShade = true, Glass = true, Fir = true }")
    L += ["",
          "local selected = Selection:Get()[1]",
          f"assert(selected and selected:IsA(\"Model\"), \"Sélectionner le Model {NAME}\")",
          "local model = selected :: Model",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition location niveau 2\")",
          "local done, maps = 0, 0",
          "for _, part in model:GetDescendants() do",
          "\tif part:IsA(\"MeshPart\") then",
          "\t\tlocal key = string.match(part.Name, \"_(%a+)$\") or \"\"",
          "\t\tlocal hex = WOOD[key]",
          "\t\tif hex then",
          "\t\t\tpart.Material = Enum.Material.Wood",
          "\t\t\tpart.Color = Color3.fromHex(hex)",
          "\t\t\tpart.CanCollide = true",
          "\t\t\tpart.CanQuery = true",
          "\t\telseif DECOR[key] then",
          "\t\t\tpart.CanCollide = false",
          "\t\t\tpart.CanQuery = false",
          "\t\tend",
          "\t\tpart.Anchored = true",
          "\t\tpart.CanTouch = false",
          "\t\tif part.CanCollide then",
          "\t\t\tpart.CollisionFidelity = Enum.CollisionFidelity.Default",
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
          "\t\t\t\twarn(`[MET] SurfaceAppearance non posée sur {part.Name} : {err}`)",
          "\t\t\tend",
          "\t\tend",
          "\t\tdone += 1",
          "\tend",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          f"print(`[MET] Location niveau 2 : {{done}} MeshPart(s) (attendu {len(parts)}), {{maps}} SurfaceAppearance (attendu {len(MAPPED)})`)",
          ""]
    with open(P_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(L))

def write_fiche(res, rel, v3_info, v2_info):
    d = res["dims_m"]
    st = lambda v: v / STUD
    L = []
    L.append(f"# Fiche d'import — Location de skis, niveau 2 (`{NAME}`)\n")
    L.append(f"Famille `buildings` · généré le {datetime.date.today().isoformat()} par `tools/blender/remodel_rental_l2.py` "
             "(procédure « Remodélisation réaliste », DEC-034) d'après la vignette « NIVEAU 2 (CHALET MOYEN) » de la planche 31 "
             "(DEC-036), sur la base de la v2 (`MET_Building_Rental_L1_V2`, planche 09). **Ne remplace rien** : "
             "`MET_Building_Rental_L2` (kit, déjà importé, ID 79679771754229) reste en place ; d'où le suffixe `_V2` ; "
             "la v2 d'origine reste intacte.\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{rel(P_BLEND)}` (matériaux PBR de prévisualisation, textures en chemins relatifs) |")
    L.append(f"| Export | `{rel(P_FBX)}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(P_PNG)}` — comparatifs `{rel(P_REFCMP)}`, `{rel(P_CMP)}` |")
    L.append("| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l2.py -- .` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget bâtiment {BUDGET}) — {'OK' if res['triangles'] <= BUDGET else 'DÉPASSÉ'} ; niveau 1 V3 : {v3_info['tris']} ; v2 d'origine : {v2_info['tris']} |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (largeur X × profondeur Y × hauteur Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(st(d[0]))} × {fr(st(d[1]))} × {fr(st(d[2]))} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(st(d[0]))} × {fr(st(d[2]))} × {fr(st(d[1]))} studs** (tolérance ± 2 %) |")
    ok = st(d[0]) <= FOOT[0] + 0.05 and st(d[1]) <= FOOT[1] + 0.05
    L.append(f"| Emprise du jeu (`Config/Buildings.Rental`) | {FOOT[0]} × {FOOT[1]} studs (commune aux niveaux) — {'tient dans l’emprise' if ok else 'DÉBORDE'} ; v2 d'origine : {fr(st(v2_info['w']))} × {fr(st(v2_info['d']))} |")
    L.append(f"| Hauteur comparée | niveau 1 V3 : {fr(st(v3_info['h']))} studs, soit **+{fr((d[2] / v3_info['h'] - 1) * 100, 0)} %** pour ce niveau 2 (Art Bible §22 : 15 à 25 %) ; v2 d'origine : {fr(st(v2_info['h']))} studs |")
    L.append(f"| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | façade (pignon, enseigne, porte) côté **+Y Blender = −Z Roblox** après `FinishImport`, comme v1, v2 et V3 ; vue de face, le guichet est sur le mur de gauche |")
    L.append(f"| Maillages | {len(res['parts'])} objets (un par matière), triangulés, pas d'os ; UV **à l'échelle réelle** dans le sens du fil du bois (elles dépassent 0–1) |")
    L.append("")
    L.append("## Pièces (une MeshPart par matière)\n")
    L.append("| MeshPart | Triangles | Material Roblox (repli) | Color (repli) | SurfaceAppearance | CanCollide | Usage |\n|---|---|---|---|---|---|---|")
    for pname, t in sorted(res["parts"].items()):
        key = pname.rsplit("_", 1)[1]
        hx, rbx, _, _, coll, _ = K.PALETTE[key]
        tk = TEX_ALIAS.get(key, key)
        sa = (f"oui (`{TEX[tk]['id']}`)" + (" — images de WoodLight" if tk != key else "")) if tk in TEX else "non (matière Roblox)"
        L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {sa} | {'oui' if coll else 'non'} | {USAGE.get(key, '')} |")
    L.append("")
    L.append("## SurfaceAppearance : **aucun nouvel envoi d'image**\n")
    L.append("Les 9 images sont celles de la v2, déjà sur Roblox (envoi en `assetType \"Image\"`, voir `rental_l1_v2_FICHE.md`), "
             "avec la même répétition que la v2 (planches de 14 cm). `finish_rental_l2_v2_studio.luau` crée les 5 SurfaceAppearance.\n")
    L.append("| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition | Densité |\n|---|---|---|---|---|---|")
    for part in MAPPED:
        t = TEX[TEX_ALIAS.get(part, part)]
        L.append(f"| `{NAME}_{part}` | {t['ids'][0]} | {t['ids'][1]} | {t['ids'][2]} | {fr(t['tile'], 3)} m = {fr(t['tile'] / STUD)} studs | {round(1024 / t['tile'])} px/m |")
    L.append("")
    L.append("Pas de MetalnessMap (bois et pierre, métal = 0), pas de carte d'occlusion (rien de cuit dans la couleur). Fichiers : "
             "`assets/textures/polyhaven/<id>/<id>_<carte>_1k_met.png` (lus, non réécrits par ce script).\n")
    L.append("## Couleurs personnalisables (`Config/Customization.Recolorable.Rental = true`)\n")
    L.append("- Même principe que le niveau 1 V3 (à confirmer par le créateur) : murs, charpente et pierre sont texturés et ne se "
             "recolorent pas ; les 3 emplacements vont sur des pièces **sans texture**, en matière Roblox `Wood` : "
             "`_Primary` = porte, `_Secondary` = encadrements (fenêtres, porte, guichet), `_Accent` = planches de rive.")
    L.append("- Couleurs d'origine (indice 0) : porte #5A3B26, encadrements #8A6446, rives #6A4630.")
    L.append("")
    L.append("## Collisions\n")
    L.append("- Pièces solides (WoodDark, WoodLight, Stone, Red, SignSide, Primary, Secondary, Accent, Iron, skis) : **CollisionFidelity = Default**. "
             "Décor (Snow, SnowShade, Glass, Fir) : CanCollide = false. Posé par `finish_rental_l2_v2_studio.luau`.")
    L.append("- Le guichet est une niche de 55 cm (pas d'intérieur praticable) ; le jeu teste les chevauchements sur l'emprise de `Config/Buildings`.")
    L.append("")
    L.append("## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)\n")
    L.append("1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.")
    L.append(f"2. `FinishImport` avec `{{ name = \"{NAME}\", folder = \"Buildings\", x = {st(d[0]):.2f}, y = {st(d[2]):.2f}, z = {st(d[1]):.2f}, parts = {len(res['parts'])} }}`.")
    L.append("3. Sélectionner le Model rangé, coller `tools/blender/finish_rental_l2_v2_studio.luau` (zones recolorables, enseignes, collisions, 5 SurfaceAppearance).")
    L.append("4. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, à côté du niveau 1 V3 et de la v2, même angle 3/4 avant côté guichet, avec un avatar.")
    L.append("5. Contrôler : pierre continue d'un bloc à l'autre, planches verticales au pignon, enseigne principale (face Front de `_Red`) et seconde "
             "enseigne (`_SignSide`, face à confirmer, Left attendue) prêtes pour le SurfaceGui « Location », porte à 7 studs, comptoir à hauteur "
             "d'avatar, recoloration des 3 zones (`PaletteScreen`).")
    L.append("6. Ne brancher ce modèle sur le niveau 2 du jeu qu'après accord du créateur ; garder `MET_Building_Rental_L2` (kit) et la v2.")
    L.append("\n## Notes\n")
    L.append("- Référence : planche du créateur `assets/references/objets/31_location-3-niveaux.jpg`, vignette du niveau 2 (image générée, "
             "**référence seulement** : rien n'en est copié). Enseignes : planches de bois nues ; « ALPIKA LOCATION » de la planche n'est **pas** "
             "reproduit (DEC-036 : « Location », jamais de marque), le texte est posé par le jeu (SurfaceGui).")
    L.append("- Repris de la v2 : corps 4,30 × 2,95 m, débords, pignon en façade, charpente à pannes et consoles, cheminée en pierre, "
             "textures et densité des planches, profil des skis. Retiré : fanions (absents de la planche 31), vitrines et porte vitrée double. "
             "Ajouté d'après la planche 31 : rez-de-chaussée en pierre, ceinture en bois enneigée, guichet ouvert avec comptoir, seconde enseigne, "
             "skis croisés et deux fenêtres chaudes au pignon, couronnes, gouttières et descentes, deux râteliers à tréteaux, ardoises.")
    L.append(f"- Toit à {PITCH:.0f}° (33° sur la v2, pente de la planche 31) sur des murets d'étage plus hauts, pour loger les fenêtres de pignon et dégager la seconde enseigne sous l'égout ; profondeur du corps portée à {fr(D)} m "
             "(2,95 sur la v2) en réduisant les débords, pour allonger le mur du guichet comme sur la planche, dans la même emprise.")
    if res.get("meta"):
        L.append("\n## Repères (mètres, repère Blender ; studs = m / 0,28)\n")
        for k, v in res["meta"].items():
            L.append(f"- `{k}` : {v}")
    with open(P_FICHE, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")

# ---------------------------------------------------------------------------------------------------------
def main():
    for p in (P_BLEND, P_FBX, P_CMP):
        os.makedirs(os.path.dirname(p), exist_ok=True)
    rel = lambda p: os.path.relpath(p, ROOT).replace("\\", "/")
    bpy.context.preferences.filepaths.save_version = 0
    for key in TEX:
        for kind in ("diff", "nor_gl", "rough"):
            if not os.path.exists(tex_path(key, kind)):
                raise SystemExit("texture manquante (lancer d'abord remodel_rental_l1_v2.py) : " + tex_path(key, kind))

    # A. niveau 1 V3 et v2 d'origine (lecture seule, ajout depuis les .blend du depot sans les enregistrer)
    def info(path, prefix):
        K.reset_scene()
        objs = append_from(path, prefix)
        mn, mx = K.world_bbox(objs)
        return dict(tris=sum(K.tri_count(o) for o in objs), h=mx.z - mn.z, w=mx.x - mn.x, d=mx.y - mn.y, bb=(mn, mx))
    v3_info = info(P_V3_BLEND, "MET_Building_Rental_L1_V3_")
    v2_info = info(P_V2_BLEND, "MET_Building_Rental_L1_V2_")
    print(f"V3 tris={v3_info['tris']} h={v3_info['h']:.3f} ; V2 tris={v2_info['tris']} h={v2_info['h']:.3f}", flush=True)

    # B. niveau 2
    K.reset_scene()
    _PBR.clear()
    a = L2(NAME)
    build(a)
    objs, shift = build_objects(a, bpy.context.scene.collection)
    for ob in objs:
        ob.data.materials.append(preview_material(ob.name.rsplit("_", 1)[1]))
    src = measure(objs)
    print("L2_SOURCE " + json.dumps({k: src[k] for k in ("triangles", "dims_m", "min", "max")}), flush=True)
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
        # 1) vignette « niveau 2 » de la planche 31 (en haut a droite) contre le rendu, angle proche (3/4 cote guichet)
        K.reset_scene(); _PBR.clear()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        avatar(bpy.context.scene.collection, -2.95, 1.05)
        allr = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(allr), tmp("ref"), None, res=(REF_CROP[2], REF_CROP[3]), direction=(0.88, 0.50, 0.05), lens=50, margin=0.68)
        composite_row([load_px(P_REF31, REF_CROP), load_px(tmp("ref"))], P_REFCMP)
        # 2) niveau 1 V3 | niveau 2 | v2 d'origine, meme camera (cote guichet), un avatar chacun
        mnl2, mxl2 = K.world_bbox([o for o in allr if o.name.startswith(NAME)])
        bbs = [v3_info["bb"], v2_info["bb"], (mnl2, mxl2)]
        union = (Vector([min(b[0][i] for b in bbs) for i in range(3)]), Vector([max(b[1][i] for b in bbs) for i in range(3)]))
        union = (union[0] - Vector((0.9, 0, 0)), union[1] + Vector((0.3, 0, 0)))
        cam = dict(res=(760, 620), direction=(0.80, 1.50, 0.55), lens=40, margin=0.80)
        render(union, tmp("l2"), f"APRÈS : niveau 2 (planche 31), {src['triangles']} triangles", **cam)
        K.reset_scene()
        append_from(P_V3_BLEND, "MET_Building_Rental_L1_V3_")
        avatar(bpy.context.scene.collection, -2.95, 1.05)
        render(union, tmp("v3"), f"Niveau 1 V3 (planche 31), {v3_info['tris']} triangles", **cam)
        K.reset_scene()
        append_from(P_V2_BLEND, "MET_Building_Rental_L1_V2_")
        avatar(bpy.context.scene.collection, -2.95, 1.05)
        render(union, tmp("v2"), f"v2 d'origine (planche 09), {v2_info['tris']} triangles", **cam)
        composite_row([load_px(tmp("v3")), load_px(tmp("l2")), load_px(tmp("v2"))], P_CMP)
        # 3) apercu seul
        K.reset_scene()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_p = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(objs_p), P_PNG, f"{NAME} : {src['triangles']} triangles", res=(1000, 800), direction=(0.75, 1.55, 0.7), lens=50, margin=1.0)
        for n in ("ref", "v2", "v3", "l2"):
            os.remove(tmp(n))

    # C. relecture du FBX dans une scene vide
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
    names_ok = {o.name.rsplit("_", 1)[1] for o in back} >= {"Primary", "Secondary", "Accent", "Red", "SignSide"}
    higher = (res["dims_m"][2] / v3_info["h"] - 1) * 100
    level_ok = 15.0 <= higher <= 25.0
    ok = dims_ok and tris_ok and ground_ok and budget_ok and foot_ok and uv_ok and center_ok and names_ok and level_ok
    write_fiche(res, rel, v3_info, v2_info)
    write_luau(res["parts"])
    print("ASSET_REPORT " + json.dumps({
        "name": NAME, "ok": ok, "tris": res["triangles"], "budget": BUDGET, "parts": len(res["parts"]),
        "parts_tris": res["parts"], "dims_m": res["dims_m"], "dims_studs": [round(x / STUD, 2) for x in res["dims_m"]],
        "min": res["min"], "max": res["max"], "v3_tris": v3_info["tris"], "v2_tris": v2_info["tris"],
        "higher_than_v3_pct": round(higher, 1),
        "v2_dims_studs": [round(v2_info[k] / STUD, 2) for k in ("w", "d", "h")],
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "footprint": foot_ok,
                   "uv": uv_ok, "centered": center_ok, "slot_names": names_ok, "level_height": level_ok},
        "fbx_kb": res["fbx_bytes"] // 1024,
    }, ensure_ascii=False), flush=True)
    print(f"BUILD_DONE ok={ok}", flush=True)

main()
