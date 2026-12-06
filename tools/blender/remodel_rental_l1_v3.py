# remodel_rental_l1_v3.py : location de skis NIVEAU 1 refaite d'apres la planche 31 (MET_Building_Rental_L1_V3).
# Proprietaire : art-blender-artist. Procedure "Remodelisation realiste" (DEC-034) ; DEC-036 (la planche 31 fixe les
# 3 niveaux : niveau 1 = petite cabane), DEC-037 (enseigne en bois). Ne remplace rien : la v1 (rental_l1.*) et la v2
# (rental_l1_v2.*, future base du niveau 2) restent intactes.
#
# Usage (headless, Blender 5.3) :
#   blender --background --factory-startup --python tools/blender/remodel_rental_l1_v3.py -- <racine_projet> [--no-render]
#
# Produit :
#   assets/blender/buildings/rental_l1_v3.blend
#   assets/models/buildings/rental_l1_v3.fbx            (une MeshPart par matiere)
#   assets/models/buildings/rental_l1_v3_preview.png
#   assets/models/buildings/rental_l1_v3_FICHE.md       (ecrite a partir de la RELECTURE du FBX)
#   tools/blender/finish_rental_l1_v3_studio.luau      (finition Studio : zones recolorables, collisions, SurfaceAppearance)
#   docs/reports/location-n1/blender-vs-planche31.png  (vignette « niveau 1 » de la planche 31 a gauche, rendu a droite)
#   docs/reports/location-n1/blender-avant-apres.png   (v1 | V3 | v2 = future base du niveau 2, meme camera)
#
# Textures : les MEMES images que la v2 (copies _met deja envoyees sur Roblox, IDs dans rental_l1_v2_FICHE.md) ;
# ce script les LIT seulement (il ne les reecrit pas). Seule la taille de repetition change (planches plus larges).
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

NAME = "MET_Building_Rental_L1_V3"
BUDGET = 10000
FOOT = (20, 14)          # emprise du jeu (studs), Config/Buildings.Rental (commune aux niveaux)
STUD = K.STUD
R = math.radians

P_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1_v3.blend")
P_FBX = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v3.fbx")
P_PNG = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v3_preview.png")
P_FICHE = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v3_FICHE.md")
P_LUAU = os.path.join(ROOT, "tools", "blender", "finish_rental_l1_v3_studio.luau")
P_V1_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1.blend")
P_V2_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1_v2.blend")
P_CMP = os.path.join(ROOT, "docs", "reports", "location-n1", "blender-avant-apres.png")
P_REFCMP = os.path.join(ROOT, "docs", "reports", "location-n1", "blender-vs-planche31.png")
P_REF31 = os.path.join(ROOT, "assets", "references", "objets", "31_location-3-niveaux.jpg")
TEXDIR = os.path.join(ROOT, "assets", "textures", "polyhaven")

# ---------------------------------------------------------------------------------------------------------
# Jeux de textures (images de la v2, deja sur Roblox). grain = axe de l'image le long duquel court le fil du bois.
TEX = {
    "WoodDark":  dict(id="wood_plank_wall", tile=2.33, grain="U", ids=("117065670730789", "112264497717864", "74853260293236"),
                      use="murs en planches horizontales larges (≈ 21 cm), pignons en planches verticales, voligeage"),
    "WoodLight": dict(id="rough_wood", tile=0.50, grain="V", ids=("74725062607424", "137362725913208", "76947827820908"),
                      use="poteaux d'angle, sablières, pannes et faîtage apparents, consoles, chevrons, planches d'égout, skis anciens"),
    "Stone":     dict(id="rustic_stone_wall_02", tile=1.50, grain="U", ids=("130650596302026", "133584089845373", "82038028687924"),
                      use="soubassement discret (18 cm) et pierre de seuil"),
}
TEX_ALIAS = {"Red": "WoodLight"}   # enseigne : piece seule (cible du SurfaceGui « Location »), en bois (DEC-037)
PLANK = TEX["WoodDark"]["tile"] / 11.0

# Zones recolorables (Config/Customization : Rental = true) : pieces SANS ColorMap, matiere Roblox Wood.
K.PALETTE["Primary"] = ("5A3B26", "Wood", 0.70, 0.0, True, "vantail de porte (emplacement 1)")
K.PALETTE["Secondary"] = ("8A6446", "Wood", 0.70, 0.0, True, "encadrements de fenetre et de porte (emplacement 2)")
K.PALETTE["Accent"] = ("6A4630", "Wood", 0.75, 0.0, True, "planches de rive des pignons (emplacement 3)")
SLOTS = {"Primary": 1, "Secondary": 2, "Accent": 3}

def tex_path(key, kind):
    t = TEX[key]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k_met.png")

# ---------------------------------------------------------------------------------------------------------
class L1(K.Asset):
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
# Dimensions (metres). D'apres la vignette « NIVEAU 1 (PETITE CABANE) » de la planche 31 : pignon en facade
# (faitage selon Y), planches horizontales larges et sombres, pignon en planches verticales, poteaux d'angle,
# sabliere saillante, faitage et pannes apparents, enseigne en bois sous le faitage, une fenetre a 4 carreaux
# eclairee, une porte en planches, une lanterne, des skis poses contre le mur, soubassement discret.
# Facade cote +Y. Vue de face, la porte est a DROITE (x < 0) et la fenetre a gauche (x > 0), comme la planche.
W, D = 3.30, 2.60            # corps (faces exterieures des murs)
T = 0.15                     # epaisseur des murs
PST = 0.20                   # poteaux d'angle
ZB = 0.18                    # dessus du soubassement (discret)
ZT = 2.25                    # haut des murs
SB = 0.16                    # hauteur des sablieres
ZP = ZT + SB                 # appui des chevrons
PITCH = 35.0
TANP = math.tan(R(PITCH))
OVE, OVF, OVB = 0.38, 0.55, 0.30   # debords : egouts (cotes X), pignon avant, pignon arriere
yF, yB = D / 2, -D / 2
ZR0 = ZP + TANP * W / 2      # sous-face des chevrons au faitage
RAF_H, DECK_T, SNOW_T = 0.12, 0.035, 0.24
XE = W / 2 + OVE
YR0, YR1 = yB - OVB, yF + OVF
WIN = dict(x=0.72, w=0.74, z=1.00, h=0.82)          # fenetre (centre x, largeur, appui, hauteur)
DOOR = dict(x=-0.62, w=0.88, h=1.96)                 # porte (seuil = ZB) : 1,96 m = 7,0 studs (Art Bible : 7)

def zr(x):
    return ZP + TANP * (W / 2 - abs(x))

def planks_off(a, z0):
    return (a.rng.random(), -z0 / TEX["WoodDark"]["tile"])

def wall_segments(a, axis, face, inward, s0, s1, z0, z1, openings):
    """Mur en planches horizontales. axis 'X' : mur parallele a X (facade, arriere), face = y exterieur ;
    axis 'Y' : mur parallele a Y (cotes), face = x exterieur. openings : (sa, sb, za, zb)."""
    c = face + inward * T / 2
    def seg(sa, sb, za, zb):
        if sb - sa > 1e-4 and zb - za > 1e-4:
            if axis == "X":
                a.box("WoodDark", (sb - sa, T, zb - za), ((sa + sb) / 2, c, (za + zb) / 2), grain=(1, 0, 0), off=planks_off(a, ZB))
            else:
                a.box("WoodDark", (T, sb - sa, zb - za), (c, (sa + sb) / 2, (za + zb) / 2), grain=(0, 1, 0), off=planks_off(a, ZB))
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
    a.box("Light", (0.15, 0.15, 0.21), (x, y + 0.24, z + 0.07))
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

# ---------------------------------------------------------------------------------------------------------
def build(a):
    rng = random.Random(31)
    p = R(PITCH)
    # --- soubassement discret en pierre + pierre de seuil -------------------------------------------------
    a.box("Stone", (W + 0.08, D + 0.08, ZB), (0, 0, ZB / 2), bevel=0.02)
    a.box("Stone", (DOOR["w"] + 0.30, 0.42, 0.12), (DOOR["x"], yF + 0.24, 0.06), bevel=0.025)
    # --- poteaux d'angle (bois clair, legere saillie) ------------------------------------------------------
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("WoodLight", (PST, PST, ZT - ZB), (sx * (W / 2 - PST / 2 + 0.03), sy * (D / 2 - PST / 2 + 0.03), (ZB + ZT) / 2),
                  grain=(0, 0, 1), bevel=0.015)
    # --- murs en planches horizontales larges -------------------------------------------------------------
    xi = W / 2 - PST + 0.03
    yi = D / 2 - PST + 0.03
    for sx in (-1, 1):
        wall_segments(a, "Y", sx * W / 2, -sx, -yi, yi, ZB, ZT, [])
    wall_segments(a, "X", yB, +1, -xi, xi, ZB, ZT, [])
    win = (WIN["x"] - WIN["w"] / 2, WIN["x"] + WIN["w"] / 2, WIN["z"], WIN["z"] + WIN["h"])
    door = (DOOR["x"] - DOOR["w"] / 2, DOOR["x"] + DOOR["w"] / 2, ZB, ZB + DOOR["h"])
    wall_segments(a, "X", yF, -1, -xi, xi, ZB, ZT, [win, door])
    # --- sablieres saillantes (avant/arriere) et laterales -------------------------------------------------
    for y, sy in ((yF, 1), (yB, -1)):
        a.box("WoodLight", (W + 0.40, 0.20, SB), (0, y - sy * 0.06, ZT + SB / 2), grain=(1, 0, 0), bevel=0.012)
    for sx in (-1, 1):
        a.box("WoodLight", (0.20, D + 0.10, SB), (sx * (W / 2 - 0.06), 0, ZT + SB / 2), grain=(0, 1, 0), bevel=0.012)
    # --- pignons en planches verticales (avant, arriere) ---------------------------------------------------
    for y, sy in ((yF, 1), (yB, -1)):
        prof = [(-W / 2 - 0.02, ZP - 0.01), (W / 2 + 0.02, ZP - 0.01), (0, ZR0 + 0.03)]
        a.prism("WoodDark", prof, 0.06, (0, y + sy * 0.005, 0), grain=(0, 0, 1), off=(rng.random(), 0.0))
    # --- enseigne en bois (DEC-037), seule dans sa MeshPart : cible du SurfaceGui « Location » -------------
    sz0, sz1, sw = 2.58, 2.92, 1.20
    a.box("Red", (sw, 0.05, sz1 - sz0), (0, yF + 0.06, (sz0 + sz1) / 2), grain=(1, 0, 0))
    for zz in (sz0 - 0.02, sz1 + 0.02):
        a.box("WoodDark", (sw + 0.08, 0.06, 0.04), (0, yF + 0.065, zz), grain=(1, 0, 0), bevel=0.006)
    for sx in (-1, 1):
        a.box("Iron", (0.03, 0.012, 0.03), (sx * (sw / 2 - 0.08), yF + 0.09, sz1 - 0.06))
        a.box("Iron", (0.03, 0.012, 0.03), (sx * (sw / 2 - 0.08), yF + 0.09, sz0 + 0.06))
    # --- charpente : chevrons, voligeage, planches d'egout, rives (emplacement 3), neige ---------------------
    for s in (+1, -1):
        Ls = (W / 2 + OVE) / math.cos(p)
        d = Vector((s * math.cos(p), 0, -math.sin(p)))
        n = Vector((s * math.sin(p), 0, math.cos(p)))
        rot = (0, s * p, 0)
        for y in np.linspace(YR0 + 0.10, YR1 - 0.10, 7):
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
    # faitage et pannes apparents qui traversent le pignon jusqu'a la rive, consoles sous les abouts avant
    for x in (0.0, W / 4, -W / 4):
        top = zr(x) + 0.01
        hh = 0.22 if x == 0.0 else 0.17
        a.box("WoodLight", (0.16, YR1 - YR0 - 0.10, hh), (x, (YR0 + YR1) / 2, top - hh / 2), grain=(0, 1, 0), bevel=0.012)
        zb = top - hh
        a.box("WoodLight", (0.12, 0.22, 0.10), (x, yF + 0.12, zb - 0.05), grain=(0, 1, 0), bevel=0.008)
        if x == 0.0:
            a.beam("WoodLight", (0, yF + 0.07, zb - 0.30), (0, yF + 0.32, zb + 0.01), 0.09, 0.09, up=(1, 0, 0), bevel=0.008)
    # --- fenetre a 4 carreaux, eclairee (emplacement 2 : encadrement) --------------------------------------
    x0, wv, z0, hv = WIN["x"], WIN["w"], WIN["z"], WIN["h"]
    rec = 0.09
    a.box("Glass", (wv, 0.02, hv), (x0, yF - rec, z0 + hv / 2))
    fw = 0.06
    for su in (-1, 1):
        a.box("Secondary", (fw, 0.10, hv), (x0 + su * (wv / 2 - fw / 2), yF - rec + 0.02, z0 + hv / 2))
    for zz in (z0 + fw / 2, z0 + hv - fw / 2):
        a.box("Secondary", (wv, 0.10, fw), (x0, yF - rec + 0.02, zz))
    a.box("Secondary", (0.045, 0.05, hv - 2 * fw), (x0, yF - rec + 0.015, z0 + hv / 2))
    a.box("Secondary", (wv - 2 * fw, 0.05, 0.045), (x0, yF - rec + 0.015, z0 + hv / 2))
    cw = 0.10
    for su in (-1, 1):
        a.box("Secondary", (cw, 0.035, hv + 2 * cw), (x0 + su * (wv / 2 + cw / 2), yF + 0.0175, z0 + hv / 2))
    a.box("Secondary", (wv + 2 * cw + 0.08, 0.06, cw + 0.02), (x0, yF + 0.03, z0 + hv + cw / 2 + 0.01), bevel=0.008)
    a.box("Secondary", (wv + 2 * cw + 0.06, 0.16, 0.05), (x0, yF + 0.05, z0 - 0.025), bevel=0.008)
    a.box("Snow", (wv + 2 * cw, 0.13, 0.05), (x0, yF + 0.065, z0 + 0.02), bevel=0.02, smooth=True)
    # --- porte en planches (emplacement 1 : vantail ; emplacement 2 : chambranle) --------------------------
    dx, dw, dh = DOOR["x"], DOOR["w"], DOOR["h"]
    yl = yF - 0.08
    a.box("Primary", (dw - 0.04, 0.05, dh - 0.02), (dx, yl, ZB + dh / 2))
    for k in range(1, 5):                                       # joints verticaux des planches
        a.box("Primary", (0.012, 0.056, dh - 0.10), (dx - (dw - 0.04) / 2 + k * (dw - 0.04) / 5, yl + 0.003, ZB + dh / 2))
    for zz in (0.18, dh / 2, dh - 0.16):
        a.box("Primary", (dw - 0.10, 0.03, 0.11), (dx, yl + 0.04, ZB + zz))
    a.beam("Primary", (dx - (dw - 0.14) / 2, yl + 0.04, ZB + 0.22), (dx + (dw - 0.14) / 2, yl + 0.04, ZB + dh / 2 - 0.05), 0.09, 0.03, up=(0, 1, 0))
    a.box("Iron", (0.05, 0.02, 0.18), (dx + dw / 2 - 0.12, yl + 0.065, ZB + 1.00))
    a.box("Iron", (0.03, 0.05, 0.03), (dx + dw / 2 - 0.12, yl + 0.09, ZB + 1.04))
    for zz in (0.25, dh - 0.25):
        a.box("Iron", (0.26, 0.012, 0.04), (dx - dw / 2 + 0.15, yl + 0.06, ZB + zz))   # pentures
    for su in (-1, 1):
        a.box("Secondary", (cw, 0.06, dh + 0.06), (dx + su * (dw / 2 + cw / 2), yF + 0.03, ZB + (dh + 0.06) / 2))
    a.box("Secondary", (dw + 2 * cw + 0.06, 0.07, 0.07), (dx, yF + 0.035, ZB + dh + 0.035), bevel=0.006)
    # --- lanterne a droite de la porte, skis poses contre le mur -------------------------------------------
    wall_lantern(a, -1.30, yF + 0.03, 1.60)
    ski_pair(a, "PisteBlue", 1.33, yF + 0.36, (1, 0, 0), (0, 1, 0), 12.5, rng)
    ski_pair(a, "WoodLight", 0.09, yF + 0.36, (1, 0, 0), (0, 1, 0), 12.0, rng, length=1.03)
    ski_pair(a, "PisteRed", -(W / 2 + 0.38), yF - 0.45, (0, 1, 0), (-1, 0, 0), 13.0, rng)
    # --- neige au sol, glacons -------------------------------------------------------------------------------
    a.box("SnowShade", (W + 0.45, 0.30, 0.24), (0, yB - 0.12, 0.12), bevel=0.09, smooth=True)
    for sx in (-1, 1):
        a.box("SnowShade", (0.30, D - 0.5, 0.24), (sx * (W / 2 + 0.12), -0.15, 0.12), bevel=0.09, smooth=True)
    a.box("Snow", (0.55, 0.32, 0.10), (WIN["x"] + 0.35, yF + 0.22, 0.05), bevel=0.04, smooth=True)
    for sx in (-1, 1):
        xe = sx * (XE + 0.03)
        ze = ZP - TANP * OVE - 0.03
        for i in range(7):
            y = YR0 + 0.25 + i * (YR1 - YR0 - 0.5) / 6 + rng.uniform(-0.08, 0.08)
            a.cone("SnowShade", rng.uniform(0.018, 0.03), rng.uniform(0.08, 0.30), (xe, y, ze), rot=(R(180), 0, 0), seg=6)
    a.meta["porte"] = (f"porte en planches, centre x = {DOOR['x']:.2f} m (à droite vue de face), seuil z = {ZB:.2f} m, "
                       f"{DOOR['w']:.2f} × {DOOR['h']:.2f} m (≈ {DOOR['h'] / STUD:.1f} studs)")
    a.meta["enseigne"] = (f"MeshPart `{NAME}_Red` seule : planche {sw:.2f} × {sz1 - sz0:.2f} m sur le pignon, face avant "
                          f"(+Y Blender = façade −Z Roblox) à z = {sz0:.2f}–{sz1:.2f} m ; cible du SurfaceGui « Location » (texte non modélisé)")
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
        L = [bm.faces.layers.float.get(n) for n in L1.LAYERS]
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

USAGE = {
    "WoodDark": TEX["WoodDark"]["use"], "WoodLight": TEX["WoodLight"]["use"], "Stone": TEX["Stone"]["use"],
    "Red": "enseigne SEULE (planche de bois, DEC-037 ; cible du SurfaceGui « Location »)",
    "Primary": "**emplacement 1** (suffixe `_Primary`) : vantail de la porte (planches, traverses, écharpe)",
    "Secondary": "**emplacement 2** (suffixe `_Secondary`) : dormant et croisillon de la fenêtre, chambranles et appui, chambranle et linteau de porte",
    "Accent": "**emplacement 3** (suffixe `_Accent`) : planches de rive des deux pignons (se lisent de face et depuis la caméra de construction)",
    "Glass": "vitre chaude de la fenêtre (#FFB65C ; Neon la nuit, côté jeu)",
    "Light": "lanterne murale",
    "Iron": "potence et cage de la lanterne, poignée, pentures, clous de l'enseigne",
    "Snow": "neige des pans (corniche arrondie), faîtière, appui, linteau, congère devant la façade",
    "SnowShade": "congères au pied des murs, glaçons",
    "PisteBlue": "paire de skis bleus (à gauche de la fenêtre)", "PisteRed": "paire de skis rouges (contre le mur de droite)",
}

def write_luau(parts):
    L = ["--!strict",
         "-- finish_rental_l1_v3_studio.luau : GÉNÉRÉ par tools/blender/remodel_rental_l1_v3.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à",
         "-- ReplicatedStorage.MET_Assets.Buildings.MET_Building_Rental_L1_V3) : sélectionner ce Model, coller ce fichier dans",
         "-- la barre de commande. Pose : matière + couleur d'origine des 3 zones recolorables (ApplyPalette ne connaît pas",
         "-- Primary / Secondary et peindrait `_Accent` en bleu de piste), CollisionFidelity Default sur les pièces solides",
         "-- (ApplyPalette met Box), et les SurfaceAppearance avec les images DÉJÀ envoyées pour la v2 (aucun nouvel envoi).",
         "-- Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "local SLOTS: { [string]: string } = {"]
    for key in ("Primary", "Secondary", "Accent"):
        L.append(f"\t{key} = \"{K.PALETTE[key][0]}\",")
    L.append("}")
    L.append("-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0, envoyées pour la v2.")
    L.append("local MAPS: { [string]: { string } } = {")
    for key in ("WoodDark", "WoodLight", "Stone"):
        ids = TEX[key]["ids"]
        L.append(f"\t{key} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {TEX[key]['id']}")
    L.append(f"\tRed = {{ \"rbxassetid://{TEX['WoodLight']['ids'][0]}\", \"rbxassetid://{TEX['WoodLight']['ids'][1]}\", \"rbxassetid://{TEX['WoodLight']['ids'][2]}\" }}, -- enseigne en bois (DEC-037)")
    L.append("}")
    L += ["",
          "local selected = Selection:Get()[1]",
          "assert(selected and selected:IsA(\"Model\"), \"Sélectionner le Model MET_Building_Rental_L1_V3\")",
          "local model = selected :: Model",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition location niveau 1 V3\")",
          "local done, maps = 0, 0",
          "for _, part in model:GetDescendants() do",
          "\tif part:IsA(\"MeshPart\") then",
          "\t\tlocal key = string.match(part.Name, \"_(%a+)$\") or \"\"",
          "\t\tlocal hex = SLOTS[key]",
          "\t\tif hex then",
          "\t\t\tpart.Material = Enum.Material.Wood",
          "\t\t\tpart.Color = Color3.fromHex(hex)",
          "\t\t\tpart.CanCollide = true",
          "\t\t\tpart.CanQuery = true",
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
          f"print(`[MET] Location niveau 1 V3 : {{done}} MeshPart(s) (attendu {len(parts)}), {{maps}} SurfaceAppearance (attendu 4)`)",
          ""]
    with open(P_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(L))

def write_fiche(res, rel, v1_tris, v2_info):
    d = res["dims_m"]
    st = lambda v: v / STUD
    L = []
    L.append(f"# Fiche d'import — Location de skis, niveau 1, version 3 (`{NAME}`)\n")
    L.append(f"Famille `buildings` · généré le {datetime.date.today().isoformat()} par `tools/blender/remodel_rental_l1_v3.py` "
             "(procédure « Remodélisation réaliste », DEC-034) d'après la vignette « NIVEAU 1 (PETITE CABANE) » de la planche 31 "
             "(DEC-036). **Ne remplace rien** : `MET_Building_Rental_L1` (v1) reste en jeu jusqu'à l'accord du créateur ; "
             "`MET_Building_Rental_L1_V2` devient la base du niveau 2.\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{rel(P_BLEND)}` (matériaux PBR de prévisualisation, textures en chemins relatifs) |")
    L.append(f"| Export | `{rel(P_FBX)}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(P_PNG)}` — comparatifs `{rel(P_REFCMP)}`, `{rel(P_CMP)}` |")
    L.append("| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l1_v3.py -- .` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget bâtiment {BUDGET}) — {'OK' if res['triangles'] <= BUDGET else 'DÉPASSÉ'} ; v1 : {v1_tris} ; v2 (base du niveau 2) : {v2_info['tris']} |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (largeur X × profondeur Y × hauteur Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(st(d[0]))} × {fr(st(d[1]))} × {fr(st(d[2]))} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(st(d[0]))} × {fr(st(d[2]))} × {fr(st(d[1]))} studs** (tolérance ± 2 %) |")
    ok = st(d[0]) <= FOOT[0] + 0.05 and st(d[1]) <= FOOT[1] + 0.05
    L.append(f"| Emprise du jeu (`Config/Buildings.Rental`) | {FOOT[0]} × {FOOT[1]} studs (commune aux niveaux) — {'tient dans l’emprise' if ok else 'DÉBORDE'} |")
    L.append(f"| Hauteur comparée | v2 (base du niveau 2) : {fr(v2_info['h'] / STUD)} studs, soit **{fr((v2_info['h'] / d[2] - 1) * 100, 0)} %** de plus que ce niveau 1 |")
    L.append(f"| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | façade (pignon, enseigne, porte, fenêtre) côté **+Y Blender = −Z Roblox** après `FinishImport`, comme v1 et v2 ; vue de face, la porte est à droite |")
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
    L.append("Les 9 images sont celles de la v2, déjà sur Roblox (envoi en `assetType \"Image\"`, voir `rental_l1_v2_FICHE.md`). "
             "Seule la répétition change, et elle est portée par les UV du FBX : planches de ≈ 21 cm (11 par répétition de "
             f"{fr(TEX['WoodDark']['tile'])} m) au lieu de 14 cm sur la v2, plus rustiques comme sur la planche 31. "
             "`finish_rental_l1_v3_studio.luau` crée les 4 SurfaceAppearance avec ces IDs.\n")
    L.append("| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition | Densité |\n|---|---|---|---|---|---|")
    for part, key in (("WoodDark", "WoodDark"), ("WoodLight", "WoodLight"), ("Stone", "Stone"), ("Red", "WoodLight")):
        t = TEX[key]
        L.append(f"| `{NAME}_{part}` | {t['ids'][0]} | {t['ids'][1]} | {t['ids'][2]} | {fr(t['tile'], 3)} m = {fr(t['tile'] / STUD)} studs | {round(1024 / t['tile'])} px/m |")
    L.append("")
    L.append("Pas de MetalnessMap (bois et pierre, métal = 0), pas de carte d'occlusion (rien de cuit dans la couleur). Fichiers : "
             "`assets/textures/polyhaven/<id>/<id>_<carte>_1k_met.png` (lus, non réécrits par ce script).\n")
    L.append("## Couleurs personnalisables (`Config/Customization.Recolorable.Rental = true`)\n")
    L.append("- Murs, charpente et pierre sont texturés (une ColorMap masque `Color`) : ils ne se recolorent pas. Les 3 emplacements vont donc "
             "sur des pièces **sans texture**, en matière Roblox `Wood`, nommées pour `CustomizeRules.SlotOfName` : "
             "`_Primary` = porte, `_Secondary` = encadrements, `_Accent` = planches de rive.")
    L.append("- Couleurs d'origine (indice 0), bois naturels : porte #5A3B26, encadrements #8A6446, rives #6A4630. Une porte peinte "
             "(rouge, vert sapin, bleu) est un classique des cabanes alpines.")
    L.append("- Greybox actuel : 1 = murs, 2 = porte, 3 = enseigne. Changement pour le joueur : à valider par le créateur (voir rapport).")
    L.append("")
    L.append("## Collisions\n")
    L.append("- Pièces solides (WoodDark, WoodLight, Stone, Red, Primary, Secondary, Accent, Iron, PisteBlue, PisteRed) : **CollisionFidelity = Default** "
             "(une MeshPart par matière regroupe des éléments éloignés ; une boîte englobante bloquerait les abords). "
             "Décor (Snow, SnowShade, Glass, Light) : CanCollide = false. Posé par `finish_rental_l1_v3_studio.luau`.")
    L.append("- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings`, pas sur le maillage.")
    L.append("")
    L.append("## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)\n")
    L.append("1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.")
    L.append(f"2. `FinishImport` avec `{{ name = \"{NAME}\", folder = \"Buildings\", x = {st(d[0]):.2f}, y = {st(d[2]):.2f}, z = {st(d[1]):.2f}, parts = {len(res['parts'])} }}`.")
    L.append("3. Sélectionner le Model rangé, coller `tools/blender/finish_rental_l1_v3_studio.luau` (zones recolorables, collisions, 4 SurfaceAppearance).")
    L.append("4. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, à côté de la v1 et de la v2, même angle 3/4 avant, avec un avatar.")
    L.append("5. Contrôler : planches horizontales larges et continues d'un mur à l'autre, pignon en planches **verticales**, enseigne (face Front "
             "de `_Red` côté façade) prête pour le SurfaceGui « Location », porte à 7 studs, recoloration des 3 zones (`PaletteScreen`).")
    L.append("6. Ne remplacer la v1 dans le jeu qu'après accord du créateur ; garder la v1.")
    L.append("\n## Notes\n")
    L.append("- Référence : planche du créateur `assets/references/objets/31_location-3-niveaux.jpg`, vignette du niveau 1 (image générée, "
             "**référence seulement** : rien n'en est copié). Enseigne : planche de bois nue ; le texte « Location » (jamais « SKI RENTAL », "
             "jamais de marque, DEC-036) est posé par le jeu (SurfaceGui).")
    L.append("- Forme : cabane trapue à pignon en façade, soubassement de pierre discret (18 cm), poteaux d'angle, murs en planches horizontales "
             f"larges, sablières saillantes, pignons en planches verticales, toit à deux pans de {PITCH:.0f}° à chevrons apparents, faîtage et "
             "deux pannes qui traversent le pignon avec consoles et jambe de force, neige épaisse en corniche avec faîtière et glaçons, "
             "fenêtre à 4 carreaux éclairée, porte en planches à traverses et écharpe, lanterne à potence, trois paires de skis "
             "(bleus, anciens en bois, rouges) posées contre les murs, pierre de seuil.")
    L.append("- Proportions : la planche montre une cabane plus grande que l'avatar ne le justifie ; elle est réduite pour laisser la "
             "**montée de niveau se lire** (niveau 2 plus haut et plus large) tout en gardant porte de 7 studs et emprise 20 × 14.")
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

    # A. v1 et v2 (lecture seule, ajout depuis les .blend du depot sans les enregistrer)
    K.reset_scene()
    v1 = append_from(P_V1_BLEND, "MET_Building_Rental_L1_")
    v1_tris = sum(K.tri_count(o) for o in v1)
    bb1 = K.world_bbox(v1)
    K.reset_scene()
    v2 = append_from(P_V2_BLEND, "MET_Building_Rental_L1_V2_")
    bb2 = K.world_bbox(v2)
    v2_info = dict(tris=sum(K.tri_count(o) for o in v2), h=bb2[1].z - bb2[0].z)
    print(f"V1 tris={v1_tris} ; V2 tris={v2_info['tris']} h={v2_info['h']:.3f}", flush=True)

    # B. V3
    K.reset_scene()
    _PBR.clear()
    a = L1(NAME)
    build(a)
    objs, shift = build_objects(a, bpy.context.scene.collection)
    for ob in objs:
        ob.data.materials.append(preview_material(ob.name.rsplit("_", 1)[1]))
    src = measure(objs)
    print("V3_SOURCE " + json.dumps({k: src[k] for k in ("triangles", "dims_m", "min", "max")}), flush=True)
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
        # 1) vignette « niveau 1 » de la planche 31 (1265 x 607, en haut a gauche) contre le rendu, angle proche
        K.reset_scene(); _PBR.clear()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        avatar(bpy.context.scene.collection, 2.45, 1.30)
        allr = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(allr), tmp("ref"), None, res=(1265, 607), direction=(-0.30, 1.0, 0.16), lens=35, margin=0.62)
        composite_row([load_px(P_REF31, (15, 666, 1265, 607)), load_px(tmp("ref"))], P_REFCMP)
        # 2) v1 | V3 | v2 (future base du niveau 2), meme camera, un avatar chacun
        mnv3, mxv3 = K.world_bbox([o for o in allr if o.name.startswith(NAME)])
        union = (Vector([min(bb1[0][i], bb2[0][i], mnv3[i]) for i in range(3)]), Vector([max(bb1[1][i], bb2[1][i], mxv3[i]) for i in range(3)]))
        union = (union[0] - Vector((0.6, 0, 0)), union[1] + Vector((0.6, 0, 0)))
        cam = dict(res=(760, 620), direction=(-0.80, 1.50, 0.55), lens=40, margin=0.80)
        render(union, tmp("v3"), f"APRÈS : niveau 1 V3 (planche 31), {src['triangles']} triangles", **cam)
        K.reset_scene()
        v1 = append_from(P_V1_BLEND, "MET_Building_Rental_L1_")
        v1 = [o for o in v1 if not o.name.startswith("MET_Building_Rental_L1_V")]
        avatar(bpy.context.scene.collection, 2.55, 1.75)
        render(union, tmp("v1"), f"AVANT : niveau 1 v1 (kit), {v1_tris} triangles", **cam)
        K.reset_scene()
        append_from(P_V2_BLEND, "MET_Building_Rental_L1_V2_")
        avatar(bpy.context.scene.collection, 2.55, 1.75)
        render(union, tmp("v2"), f"v2 (planche 09) = future base du niveau 2", **cam)
        composite_row([load_px(tmp("v1")), load_px(tmp("v3")), load_px(tmp("v2"))], P_CMP)
        # 3) apercu seul
        K.reset_scene()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_p = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(objs_p), P_PNG, f"{NAME} : {src['triangles']} triangles", res=(1000, 800), direction=(-0.75, 1.55, 0.7), lens=50, margin=1.0)
        for n in ("ref", "v1", "v2", "v3"):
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
    names_ok = {o.name.rsplit("_", 1)[1] for o in back} >= {"Primary", "Secondary", "Accent", "Red"}
    v2_higher = (v2_info["h"] / res["dims_m"][2] - 1) * 100
    ok = dims_ok and tris_ok and ground_ok and budget_ok and foot_ok and uv_ok and center_ok and names_ok
    write_fiche(res, rel, v1_tris, v2_info)
    write_luau(res["parts"])
    print("ASSET_REPORT " + json.dumps({
        "name": NAME, "ok": ok, "tris": res["triangles"], "budget": BUDGET, "parts": len(res["parts"]),
        "parts_tris": res["parts"], "dims_m": res["dims_m"], "dims_studs": [round(x / STUD, 2) for x in res["dims_m"]],
        "min": res["min"], "max": res["max"], "v1_tris": v1_tris, "v2_tris": v2_info["tris"], "v2_higher_pct": round(v2_higher, 1),
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "footprint": foot_ok,
                   "uv": uv_ok, "centered": center_ok, "slot_names": names_ok},
        "fbx_kb": res["fbx_bytes"] // 1024,
    }, ensure_ascii=False), flush=True)
    print(f"BUILD_DONE ok={ok}", flush=True)

main()
