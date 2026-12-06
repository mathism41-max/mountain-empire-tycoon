# remodel_rental_l1_v2.py : remodelisation realiste de la location de skis niveau 1 (MET_Building_Rental_L1_V2).
# Proprietaire : art-blender-artist. Procedure "Remodelisation realiste" (DEC-034), premier test.
# Ne remplace rien : la v1 (rental_l1.*) reste intacte ; la v2 est ecrite a cote.
#
# Usage (headless, Blender 5.3) :
#   blender --background --factory-startup --python tools/blender/remodel_rental_l1_v2.py -- <racine_projet> [--no-render]
#
# Produit :
#   assets/blender/buildings/rental_l1_v2.blend        (materiaux PBR de previsualisation, textures en chemins relatifs)
#   assets/models/buildings/rental_l1_v2.fbx           (une MeshPart par matiere, materiaux plats comme le kit)
#   assets/models/buildings/rental_l1_v2_preview.png
#   assets/models/buildings/rental_l1_v2_FICHE.md      (ecrite a partir de la RELECTURE du FBX)
#   docs/reports/chalet-test/blender-avant-apres.png   (v1 a gauche, v2 a droite, meme camera)
#   docs/reports/chalet-test/blender-vs-planche09.png  (vue 3/4 de la planche 09 du createur a gauche, v2 a droite)
#   assets/textures/polyhaven/<id>/<id>_<carte>_1k_met.png (copies 8 bits RVB pour Roblox ; couleur teintee sur la palette)
#
# Textures : Poly Haven, CC0 (voir assets/textures/polyhaven/CREDITS.md). Trois jeux PBR seulement :
#   WoodDark  -> wood_plank_wall      (madriers / planches sombres)  1 repetition = 1,553 m (11 planches de 14,1 cm)
#   WoodLight -> rough_wood           (charpente, cadres, galerie)   1 repetition = 0,50 m (taille reelle du scan)
#   Stone     -> rustic_stone_wall_02 (soubassement, cheminee)       1 repetition = 1,50 m (taille reelle du scan)
# Les UV sont projetees a l'echelle reelle, face par face, en suivant le fil du bois de chaque piece ; elles
# depassent 0-1 : la repetition est portee par les UV (SurfaceAppearance n'a pas de reglage de tuilage).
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

NAME = "MET_Building_Rental_L1_V2"
BUDGET = 10000
FOOT = (20, 14)          # emprise du jeu (studs), Config/Buildings
STUD = K.STUD
R = math.radians

P_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1_v2.blend")
P_FBX = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v2.fbx")
P_PNG = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v2_preview.png")
P_FICHE = os.path.join(ROOT, "assets", "models", "buildings", "rental_l1_v2_FICHE.md")
P_V1_BLEND = os.path.join(ROOT, "assets", "blender", "buildings", "rental_l1.blend")
P_CMP = os.path.join(ROOT, "docs", "reports", "chalet-test", "blender-avant-apres.png")
P_REFCMP = os.path.join(ROOT, "docs", "reports", "chalet-test", "blender-vs-planche09.png")
P_REF09 = os.path.join(ROOT, "assets", "references", "objets", "09_location-skis.png")
TEXDIR = os.path.join(ROOT, "assets", "textures", "polyhaven")

# ---------------------------------------------------------------------------------------------------------
# Jeux de textures. grain = axe de l'image le long duquel court le fil du bois ("U" horizontal, "V" vertical).
# tint = couleur moyenne visee (sRGB) pour la carte couleur derivee ; None = carte d'origine.
TEX = {
    "WoodDark":  dict(id="wood_plank_wall", tile=1.553, grain="U", tint="6A4630",
                      use="murs et pignons en planches horizontales, allèges des vitrines, volets, voligeage sous le toit, boîte de vitrine, cadre de l'enseigne"),
    "WoodLight": dict(id="rough_wood", tile=0.50, grain="V", tint="8A6446",
                      use="charpente (chevrons, pannes, planches de rive et d'égout, jambes de force, consoles), poteaux et linteau de façade, vantaux et dormants, râteliers, étagères"),
    "Stone":     dict(id="rustic_stone_wall_02", tile=1.50, grain="U", tint=None,
                      use="piliers d'angle, plinthe et seuil, murets, cheminée"),
}
PLANK = TEX["WoodDark"]["tile"] / 11.0   # hauteur d'une planche de la texture (11 planches par repetition)

def tex_src(key, kind):
    t = TEX[key]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k.png")

def tex_path(key, kind):
    """Image a envoyer dans Roblox : copie 8 bits RVB (suffixe _met) de la carte Poly Haven (teintee pour diff si tint)."""
    t = TEX[key]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k_met.png")

def make_tinted():
    """Cartes pretes pour Roblox : 8 bits, RVB sans alpha (les originaux Poly Haven sont en 16 bits, parfois RVBA).
    Carte couleur : gain par canal (espace sRGB) pour que la moyenne vaille la teinte visee, si tint."""
    out = {}
    for key, t in TEX.items():
        for kind in ("diff", "nor_gl", "rough"):
            src = tex_src(key, kind)
            if not os.path.exists(src):
                raise SystemExit("texture manquante : " + src)
            im = bpy.data.images.load(src)
            im.colorspace_settings.name = "Non-Color"   # valeurs brutes, sans conversion
            w, h = im.size
            px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
            if kind == "diff" and t["tint"]:
                mean = px[..., :3].reshape(-1, 3).mean(0)
                target = np.array([int(t["tint"][i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)
                gain = target / np.maximum(mean, 1e-4)
                px[..., :3] = np.clip(px[..., :3] * gain, 0.0, 1.0)
                out[key] = dict(src_mean="%02X%02X%02X" % tuple((mean * 255).round().astype(int)),
                                gain=[round(float(g), 3) for g in gain])
            px[..., 3] = 1.0
            dst = tex_path(key, kind)
            new = bpy.data.images.new(os.path.basename(dst), w, h, alpha=False)
            new.colorspace_settings.name = "Non-Color"
            new.pixels[:] = px.ravel()
            new.filepath_raw = dst
            new.file_format = "PNG"
            new.save()
            bpy.data.images.remove(im)
            bpy.data.images.remove(new)
    return out

# ---------------------------------------------------------------------------------------------------------
class V2(K.Asset):
    """Asset du kit + fil du bois et decalage UV memorises par face (projection a l'echelle reelle)."""
    LAYERS = ("gx", "gy", "gz", "uo", "vo")

    def __init__(self, name):
        super().__init__(name)
        self.rng = random.Random(1907)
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
        """Piece de section w x h entre deux points (fil du bois le long de l'axe)."""
        p0, p1 = Vector(p0), Vector(p1)
        ax = p1 - p0
        L = ax.length
        x = ax.normalized()
        upv = Vector(up)
        y = upv.cross(x)
        if y.length < 1e-6:
            y = Vector((0, 1, 0)).cross(x)
        y.normalize()
        z = x.cross(y)
        m = Matrix((x, y, z)).transposed()
        rot = m.to_euler("XYZ")
        return self.box(key, (L, w, h), (p0 + p1) / 2, rot=tuple(rot), bevel=bevel, grain=(1, 0, 0), off=off)

# ---------------------------------------------------------------------------------------------------------
# Dimensions (metres). Parti d'apres la planche 09 du createur : PIGNON EN FACADE (faitage selon Y),
# piliers d'angle en pierre, soubassement et murets en pierre, murs en planches sombres, grosses pannes
# apparentes avec jambes de force, enseigne en bois sous le pignon, vitrines + porte vitree, rateliers de skis,
# fanions rouges. Facade cote +Y.
W, D = 4.30, 2.95            # corps (faces exterieures des murs)
T = 0.18                     # epaisseur des murs
PIL = 0.46                   # piliers d'angle en pierre (carres)
ZB = 0.15                    # dessus de la plinthe / du seuil
ZW0 = 0.70                   # dessus du muret en pierre (cotes, arriere) = depart des planches
NC = 13                      # rangs de planches au-dessus du muret
ZT = ZW0 + NC * PLANK        # haut des murs (2,535 m)
PITCH = 33.0
TANP = math.tan(R(PITCH))
OVE, OVF, OVB = 0.36, 0.60, 0.28   # debords : egouts (cotes X), pignon avant, pignon arriere
yb = 0.0
yF, yB = yb + D / 2, yb - D / 2
ZR0 = ZT + TANP * W / 2      # sous-face des chevrons au faitage
RAF_H, DECK_T, SNOW_T = 0.13, 0.035, 0.22
XE = W / 2 + OVE             # bord d'egout
YR0, YR1 = yB - OVB, yF + OVF  # bords du toit cote pignons
TEX_ALIAS = {"Red": "WoodLight"}   # panneau d'enseigne : piece seule (cible du SurfaceGui), habillee en bois

def zr(x):
    """Sous-face des chevrons au-dessus de l'abscisse x."""
    return ZT + TANP * (W / 2 - abs(x))

def planks_off(a, z0):
    return (a.rng.random(), -z0 / TEX["WoodDark"]["tile"])

def wall_y(a, x_out, inward, y0, y1, z0, z1, openings):
    """Mur en planches parallele a Y (face exterieure en x_out). openings : (ya, yb, za, zb)."""
    xc = x_out + inward * T / 2
    def seg(ya, yb_, za, zb):
        if yb_ - ya > 1e-4 and zb - za > 1e-4:
            a.box("WoodDark", (T, yb_ - ya, zb - za), (xc, (ya + yb_) / 2, (za + zb) / 2), grain=(0, 1, 0), off=planks_off(a, ZW0))
    cur = y0
    for ya, yb_, za, zb in sorted(openings):
        seg(cur, ya, z0, z1); seg(ya, yb_, z0, za); seg(ya, yb_, zb, z1)
        cur = yb_
    seg(cur, y1, z0, z1)

def window(a, axis, s, c, z0, w, h, wall_face, mullions=1, transom=None, shutters=False, snow_sill=True, casing=True, glass="Glass"):
    """Fenetre encastree. axis 'Y' : facade normale +-Y (c = x du centre) ; axis 'X' : facade normale +-X (c = y).
    s = +1/-1 sens de la normale exterieure, wall_face = coordonnee de la face exterieure du mur."""
    def P(u, d, z):
        return (c + u, wall_face + s * d, z) if axis == "Y" else (wall_face + s * d, c + u, z)
    def S(su, sd, sz):
        return (su, sd, sz) if axis == "Y" else (sd, su, sz)
    gu = (1, 0, 0) if axis == "Y" else (0, 1, 0)
    rec = 0.09
    a.box(glass, S(w, 0.02, h), P(0, -rec, z0 + h / 2))
    fw = 0.065
    for su in (-1, 1):
        a.box("WoodLight", S(fw, 0.10, h), P(su * (w / 2 - fw / 2), -rec + 0.02, z0 + h / 2), grain=(0, 0, 1))
    a.box("WoodLight", S(w, 0.10, fw), P(0, -rec + 0.02, z0 + h - fw / 2), grain=gu)
    a.box("WoodLight", S(w, 0.10, fw), P(0, -rec + 0.02, z0 + fw / 2), grain=gu)
    for i in range(1, mullions + 1):
        u = -w / 2 + i * w / (mullions + 1)
        a.box("WoodLight", S(0.045, 0.05, h - 2 * fw), P(u, -rec + 0.015, z0 + h / 2), grain=(0, 0, 1))
    if transom:
        a.box("WoodLight", S(w - 2 * fw, 0.05, 0.045), P(0, -rec + 0.015, z0 + transom), grain=gu)
    cw, ct = 0.10, 0.03
    if casing:
        for su in (-1, 1):
            a.box("WoodLight", S(cw, ct, h + 2 * cw), P(su * (w / 2 + cw / 2), ct / 2, z0 + h / 2), grain=(0, 0, 1))
        a.box("WoodLight", S(w + 2 * cw + 0.08, ct + 0.03, cw + 0.02), P(0, (ct + 0.03) / 2, z0 + h + cw / 2 + 0.01), grain=gu, bevel=0.008)
    a.box("WoodLight", S(w + (2 * cw + 0.06 if casing else 0.0), 0.16, 0.05), P(0, 0.05, z0 - 0.025), grain=gu, bevel=0.008)
    if snow_sill:
        a.box("Snow", S(w + (2 * cw if casing else -0.04), 0.13, 0.05), P(0, 0.065, z0 + 0.02), bevel=0.02, smooth=True)
    if shutters:
        sw = w / 2 + 0.02
        for su in (-1, 1):
            u = su * (w / 2 + cw + 0.01 + sw / 2)
            a.box("WoodDark", S(sw, 0.035, h + 0.06), P(u, 0.03, z0 + h / 2), grain=(0, 0, 1))
            for zz in (0.18, h - 0.18):
                a.box("WoodLight", S(sw - 0.06, 0.025, 0.08), P(u, 0.06, z0 + zz), grain=gu)

def frame_rot(xa, ya, za):
    """Euler d'un repere (axes locaux X, Y, Z donnes en coordonnees monde)."""
    m = Matrix((Vector(xa).normalized(), Vector(ya).normalized(), Vector(za).normalized())).transposed()
    return tuple(m.to_euler("XYZ"))

SKI_PROF = [(0, 0), (1.38, 0), (1.47, 0.012), (1.55, 0.035), (1.60, 0.065), (1.62, 0.09),
            (1.605, 0.095), (1.58, 0.07), (1.53, 0.047), (1.46, 0.03), (1.38, 0.018), (0.04, 0.018), (0, 0.012)]

def ski_front(a, key, x, y, lean_deg, width=0.075, length=1.0):
    """Ski debout contre un ratelier, semelle vers le mur (-Y), spatule recourbee vers l'avant."""
    lam = R(lean_deg)
    xa = (0, -math.sin(lam), math.cos(lam))
    rot = frame_rot(xa, (1, 0, 0), Vector(xa).cross(Vector((1, 0, 0))))
    prof = [(px * length, pz) for px, pz in SKI_PROF]
    a.prism(key, prof, width, (x, y, -0.06), rot=rot)

def cut_board(a, x, y, z, w, h, depth_axis_x=False):
    """Joue de ratelier en planche decoupee (silhouette alpine, d'apres chalet_04)."""
    prof = [(-w / 2, 0), (w / 2, 0), (w / 2, h * 0.55), (w / 2 - 0.03, h * 0.65), (w / 2, h * 0.75), (w / 2 - 0.02, h * 0.92),
            (w / 4, h), (0, h * 0.94), (-w / 4, h), (-w / 2 + 0.02, h * 0.92), (-w / 2, h * 0.75), (-w / 2 + 0.03, h * 0.65), (-w / 2, h * 0.55)]
    rot = (0, 0, R(90)) if not depth_axis_x else (0, 0, 0)
    a.prism("WoodLight", prof, 0.04, (x, y, z), rot=rot, grain=(0, 0, 1))

def ski_rack(a, xc, rng, colors):
    """Ratelier en bois devant une vitrine : deux joues decoupees, lisses, skis appuyes."""
    w = 1.00
    yc = yF + 0.30
    for sx in (-1, 1):
        cut_board(a, xc + sx * (w / 2), yc, 0.0, 0.34, 0.78)
    a.box("WoodLight", (w + 0.04, 0.07, 0.07), (xc, yc - 0.08, 0.74), grain=(1, 0, 0), bevel=0.008)
    a.box("WoodLight", (w + 0.04, 0.10, 0.05), (xc, yc + 0.06, 0.16), grain=(1, 0, 0), bevel=0.006)
    n = len(colors)
    for i, key in enumerate(colors):
        x = xc - w / 2 + 0.10 + i * (w - 0.20) / (n - 1)
        wide = key == "PisteBlue" and i == n // 2
        ski_front(a, key, x, yc + 0.16, 9 + rng.uniform(-1.5, 1.5), width=0.24 if wide else 0.075,
                  length=0.95 if wide else rng.uniform(0.96, 1.04))

def flag(a, x, y, inward):
    """Fanion (oriflamme) rouge sur mat, voile cote interieur."""
    a.cyl("Iron", 0.02, 2.18, (x, y, 0.0), seg=8)
    a.box("Iron", (0.30, 0.04, 0.03), (x, y, 0.015)); a.box("Iron", (0.04, 0.30, 0.03), (x, y, 0.015))
    prof = [(0.0, 0.62), (0.40, 0.62), (0.43, 0.95), (0.40, 1.45), (0.30, 1.85), (0.14, 2.08), (0.0, 2.14)]
    prof = [(x + inward * px, pz) for px, pz in prof]
    if inward < 0:
        prof = list(reversed(prof))
    a.prism("Fabric", prof, 0.012, (0, y, 0))

def lamp(a, x, y, z):
    """Applique a col de cygne au-dessus de l'enseigne."""
    a.box("Iron", (0.12, 0.012, 0.16), (x, y + 0.006, z))
    a.beam("Iron", (x, y, z + 0.02), (x, y + 0.30, z + 0.10), 0.025, 0.025)
    a.beam("Iron", (x, y + 0.30, z + 0.10), (x, y + 0.40, z - 0.02), 0.025, 0.025)
    a.cone("Iron", 0.12, 0.10, (x, y + 0.40, z - 0.12), seg=10, rtop=0.03)
    a.cyl("Light", 0.10, 0.012, (x, y + 0.40, z - 0.13), seg=10)

def wall_lantern(a, x, y, z):
    a.box("Iron", (0.03, 0.22, 0.03), (x, y + 0.11, z + 0.26))
    a.box("Light", (0.12, 0.12, 0.17), (x, y + 0.22, z + 0.09))
    a.cone("Iron", 0.11, 0.09, (x, y + 0.22, z + 0.175), seg=4, twist=R(45), smooth=False)
    a.box("Iron", (0.13, 0.13, 0.02), (x, y + 0.22, z))

def snow_pan(a, s, Ls, rng):
    """Couche de neige d'un pan (coussin arrondi, corniche cote egout), anneaux le long du faitage (Y)."""
    p = R(PITCH)
    d = Vector((s * math.cos(p), 0, -math.sin(p)))
    n = Vector((s * math.sin(p), 0, math.cos(p)))
    t0, te, hb = -0.14, Ls + 0.035, RAF_H + DECK_T
    prof = [(t0, 0.0), (te, 0.0), (te + 0.045, -0.035), (te + 0.08, 0.03), (te + 0.075, 0.13),
            (te + 0.03, 0.20), (te - 0.07, SNOW_T + 0.01), (t0, SNOW_T)]
    y0, y1 = YR0 - 0.02, YR1 + 0.02
    Ly = y1 - y0
    ys = [y0, y0 + 0.05, y0 + 0.16] + [y0 + 0.16 + i * (Ly - 0.32) / 6 for i in range(1, 6)] + [y1 - 0.16, y1 - 0.05, y1]
    fac = [0.45, 0.82, 0.97] + [1.0 + rng.uniform(-0.08, 0.08) for _ in range(5)] + [0.97, 0.82, 0.45]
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
    rng = random.Random(42)
    p = R(PITCH)
    xi = W / 2 - PIL + 0.06          # face interieure des piliers (cote facade)
    # --- plinthe et seuil en pierre ------------------------------------------------------------------------
    a.box("Stone", (W + 0.10, D + 0.05 + 0.30, ZB), (0, yb + 0.30 / 2 - 0.025 + 0.0, ZB / 2), bevel=0.02)
    # --- piliers d'angle en pierre (legere saillie) --------------------------------------------------------
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx = sx * (W / 2 - PIL / 2 + 0.06)
            cy = sy * (D / 2 - PIL / 2 + 0.06)
            a.box("Stone", (PIL, PIL, ZT - 0.02), (cx, cy, (ZT - 0.02) / 2), bevel=0.025)
    # --- murets en pierre (cotes, arriere) et murs en planches au-dessus -----------------------------------
    side_win = (yb - 0.55, yb + 0.55, 1.05, 2.05)
    for sx in (-1, 1):
        y0, y1 = yB + PIL - 0.06, yF - PIL + 0.06
        a.box("Stone", (T + 0.04, y1 - y0, ZW0 - ZB), (sx * (W / 2 - T / 2 + 0.02), (y0 + y1) / 2, (ZB + ZW0) / 2), bevel=0.02)
        a.box("Stone", (T + 0.10, y1 - y0, 0.05), (sx * (W / 2 - T / 2 + 0.03), (y0 + y1) / 2, ZW0 - 0.02), bevel=0.015)
        wall_y(a, sx * W / 2, -sx, y0, y1, ZW0, ZT, [side_win])
    x0, x1 = -xi, xi
    a.box("Stone", (x1 - x0, T + 0.04, ZW0 - ZB), (0, yB + T / 2 - 0.02, (ZB + ZW0) / 2), bevel=0.02)
    a.box("WoodDark", (x1 - x0, T, ZT - ZW0), (0, yB + T / 2, (ZW0 + ZT) / 2), grain=(1, 0, 0), off=planks_off(a, ZW0))

    # --- facade : poteaux, linteau, vitrines, porte vitree a deux vantaux ---------------------------------
    ZL = 2.15                         # dessous du linteau
    dx = 0.65                         # demi-largeur de la porte double
    px = dx + 0.07                    # axe des poteaux
    for sx in (-1, 1):
        a.box("WoodLight", (0.14, 0.18, ZL - ZB), (sx * px, yF - 0.06, (ZB + ZL) / 2), grain=(0, 0, 1), bevel=0.01)
    a.box("WoodLight", (2 * xi + 0.02, 0.22, 0.20), (0, yF - 0.05, ZL + 0.10), grain=(1, 0, 0), bevel=0.012)
    a.box("WoodDark", (2 * xi, T, ZT - ZL - 0.20), (0, yF - T / 2, (ZL + 0.20 + ZT) / 2), grain=(1, 0, 0), off=planks_off(a, ZW0))
    vz0 = 0.62
    for sx in (-1, 1):
        va, vb = sorted((sx * (px + 0.07), sx * xi))
        a.box("WoodDark", (vb - va, T, vz0 - ZB), ((va + vb) / 2, yF - T / 2, (ZB + vz0) / 2), grain=(1, 0, 0), off=planks_off(a, ZW0))
        window(a, "Y", +1, (va + vb) / 2, vz0, vb - va, ZL - vz0, yF, mullions=1, transom=(ZL - vz0) - 0.38,
               snow_sill=False, casing=False, glass="GlassDark")
    # vantaux vitres
    for sx in (-1, 1):
        lc = sx * dx / 2
        lw = dx
        ft = 0.085
        a.box("GlassDark", (lw - 2 * ft, 0.02, ZL - ZB - 0.40), (lc, yF - 0.10, ZB + 0.27 + (ZL - ZB - 0.40) / 2))
        for su in (-1, 1):
            a.box("WoodLight", (ft, 0.06, ZL - ZB), (lc + su * (lw / 2 - ft / 2), yF - 0.10, (ZB + ZL) / 2), grain=(0, 0, 1))
        a.box("WoodLight", (lw, 0.06, 0.26), (lc, yF - 0.10, ZB + 0.13), grain=(1, 0, 0))
        a.box("WoodLight", (lw, 0.06, 0.13), (lc, yF - 0.10, ZL - 0.065), grain=(1, 0, 0))
        a.box("Iron", (0.025, 0.06, 0.55), (sx * 0.08, yF - 0.04, 1.15))
    a.box("WoodDark", (2 * dx + 0.02, T - 0.06, 0.02), (0, yF - 0.12, ZB + 0.01), grain=(1, 0, 0))
    # boite de vitrine : on voit un interieur eclaire (profondeur 0,85 m) au lieu d'un aplat de couleur
    yk = yF - 0.85
    xk = xi - 0.02
    a.box("Glass", (2 * xk, 0.02, ZL - ZB), (0, yk, (ZB + ZL) / 2))
    for sx in (-1, 1):
        a.box("WoodDark", (0.03, yF - 0.18 - yk, ZL - ZB), (sx * xk, (yk + yF - 0.18) / 2, (ZB + ZL) / 2), grain=(0, 1, 0))
    a.box("WoodDark", (2 * xk, yF - 0.12 - yk, 0.03), (0, (yk + yF - 0.12) / 2, ZB + 0.015), grain=(1, 0, 0))
    a.box("WoodDark", (2 * xk, yF - 0.12 - yk, 0.03), (0, (yk + yF - 0.12) / 2, ZL - 0.015), grain=(1, 0, 0))
    a.box("WoodLight", (2 * xk - 0.1, 0.05, 0.06), (0, yk + 0.06, 1.95), grain=(1, 0, 0))
    cols = ["PisteRed", "PisteBlue", "PisteBlack", "PisteGreen", "PisteRed", "PisteBlack", "PisteBlue"]
    for i in range(14):
        x = -0.62 + i * 0.095
        a.box(cols[i % len(cols)], (0.07, 0.02, 1.45), (x, yk + 0.05, 0.55 + 0.725), rot=(0, R(rng.uniform(-2, 2)), 0))
    for sx in (-1, 1):
        for zz in (0.95, 1.45):
            a.box("WoodLight", (0.75, 0.32, 0.03), (sx * (xk - 0.40), yk + 0.18, zz), grain=(1, 0, 0))
            for j in range(3):
                a.box("PisteBlack", (0.11, 0.24, 0.17), (sx * (xk - 0.62 + j * 0.20), yk + 0.18, zz + 0.10))
    a.box("WoodLight", (1.0, 0.40, 0.90), (sx * 0.0, yk + 0.45, ZB + 0.45), grain=(1, 0, 0))

    # --- pignons en planches horizontales (avant et arriere), enseigne, applique ----------------------------
    for y, sy in ((yF, 1), (yB, -1)):
        prof = [(-W / 2 - 0.02, ZT - 0.01), (W / 2 + 0.02, ZT - 0.01), (0, ZR0 + 0.03)]
        a.prism("WoodDark", prof, 0.05, (0, y - sy * 0.025, 0), grain=(1, 0, 0), off=planks_off(a, ZW0))
        a.box("WoodLight", (W + 0.14, 0.08, 0.12), (0, y + sy * 0.03, ZT + 0.03), grain=(1, 0, 0), bevel=0.01)
    sz0, sz1, sw = 2.70, 3.20, 1.62
    a.box("Red", (sw, 0.05, sz1 - sz0), (0, yF + 0.105, (sz0 + sz1) / 2), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.box("WoodDark", (0.09, 0.09, sz1 - sz0 + 0.18), (sx * (sw / 2 + 0.045), yF + 0.10, (sz0 + sz1) / 2), grain=(0, 0, 1), bevel=0.01)
        a.box("Iron", (0.06, 0.02, 0.06), (sx * (sw / 2 + 0.045), yF + 0.15, sz1 - 0.01))
        a.box("Iron", (0.06, 0.02, 0.06), (sx * (sw / 2 + 0.045), yF + 0.15, sz0 + 0.01))
        a.box("WoodLight", (0.10, 0.08, 0.10), (sx * (sw / 2 - 0.15), yF + 0.04, (sz0 + sz1) / 2), grain=(0, 1, 0))
    for zz in (sz0 - 0.045, sz1 + 0.045):
        a.box("WoodDark", (sw + 0.30, 0.09, 0.09), (0, yF + 0.10, zz), grain=(1, 0, 0), bevel=0.01)
    lamp(a, 0, yF + 0.01, sz1 + 0.30)
    for sx in (-1, 1):
        wall_lantern(a, sx * (W / 2 - PIL / 2 + 0.06), yF + 0.06, 1.85)

    # --- charpente : chevrons, voligeage, planches d'egout et de rive, neige ----------------------------------
    for s in (+1, -1):
        Ls = (W / 2 + OVE) / math.cos(p)
        d = Vector((s * math.cos(p), 0, -math.sin(p)))
        n = Vector((s * math.sin(p), 0, math.cos(p)))
        rot = (0, s * p, 0)
        for y in np.linspace(YR0 + 0.10, YR1 - 0.10, 8):
            Rp = Vector((0, y, ZR0))
            a.beam("WoodLight", Rp + d * (-0.08) + n * (RAF_H / 2), Rp + d * Ls + n * (RAF_H / 2), 0.08, RAF_H, up=n, bevel=0.008)
        yc = (YR0 + YR1) / 2
        Rp = Vector((0, yc, ZR0))
        c = Rp + d * ((-0.10 + Ls + 0.035) / 2) + n * (RAF_H + DECK_T / 2)
        a.box("WoodDark", (Ls + 0.135, YR1 - YR0, DECK_T), c, rot=rot, grain=(0, 1, 0))
        c = Rp + d * (Ls + 0.0175) + n * 0.07
        a.box("WoodLight", (0.035, YR1 - YR0, 0.20), c, rot=rot, grain=(0, 1, 0))
        for yy, sy in ((YR1, 1), (YR0, -1)):
            Rq = Vector((0, yy - sy * 0.035, ZR0))
            c = Rq + d * ((Ls + 0.035 - 0.10) / 2) + n * 0.04
            a.box("WoodLight", (Ls + 0.135, 0.07, 0.30), c, rot=rot, grain=(1, 0, 0), bevel=0.01)
        snow_pan(a, s, Ls, rng)
    a.cyl("Snow", 0.17, YR1 - YR0 + 0.04, (0, YR0 - 0.02, ZR0 + 0.38), rot=(R(-90), 0, 0), seg=10)
    # pannes apparentes (faitiere, intermediaires, sablieres) qui traversent le pignon jusqu'a la rive
    for x in (0.0, W / 4, -W / 4, W / 2 - T / 2, -W / 2 + T / 2):
        top = zr(x) + 0.01
        hh = 0.24 if x == 0.0 else 0.20
        a.box("WoodLight", (0.17, YR1 - YR0 - 0.10, hh), (x, (YR0 + YR1) / 2 - 0.0, top - hh / 2), grain=(0, 1, 0), bevel=0.015)
        # jambe de force sous l'about avant de chaque panne
        zb = top - hh
        if abs(x) > W / 2 - T:
            a.beam("WoodLight", (x, yF + 0.04, zb - 0.62), (x, yF + 0.48, zb + 0.02), 0.11, 0.11, up=(1, 0, 0), bevel=0.008)
        else:
            if x != 0.0:
                a.beam("WoodLight", (x, yF + 0.03, zb - 0.40), (x, yF + 0.36, zb + 0.02), 0.09, 0.09, up=(1, 0, 0), bevel=0.008)
            a.box("WoodLight", (0.13, 0.20, 0.08), (x, yF + 0.10, zb - 0.04), grain=(0, 1, 0), bevel=0.008)

    # --- fenetres laterales a volets -----------------------------------------------------------------------
    y0, y1, z0, z1 = side_win
    for sx in (-1, 1):
        window(a, "X", sx, (y0 + y1) / 2, z0, y1 - y0, z1 - z0, sx * W / 2, mullions=1, transom=(z1 - z0) / 2, shutters=True)

    # --- cheminee en pierre (pan gauche, vers l'arriere) ---------------------------------------------------
    cx, cy = -1.05, yb - 0.55
    cz0, cz1 = zr(cx) - 0.2, ZR0 + 0.55
    a.box("Stone", (0.52, 0.52, cz1 - cz0), (cx, cy, (cz0 + cz1) / 2), bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Stone", (0.10, 0.10, 0.13), (cx + sx * 0.20, cy + sy * 0.20, cz1 + 0.065))
    a.box("Stone", (0.66, 0.66, 0.06), (cx, cy, cz1 + 0.16), bevel=0.012)
    a.box("Snow", (0.62, 0.62, 0.09), (cx, cy, cz1 + 0.215), bevel=0.035, smooth=True)

    # --- rateliers de skis devant les vitrines, fanions ----------------------------------------------------
    ski_rack(a, -(px + 0.07 + xi) / 2, rng, ["PisteRed", "PisteBlue", "PisteBlack", "PisteRed", "PisteGreen", "PisteBlack"])
    ski_rack(a, (px + 0.07 + xi) / 2, rng, ["PisteBlack", "PisteRed", "PisteBlue", "PisteGreen", "PisteRed", "PisteBlue"])
    for sx in (-1, 1):
        flag(a, sx * (W / 2 + 0.24), yF + 0.40, -sx)

    # --- neige au sol, glacons -----------------------------------------------------------------------------
    a.box("SnowShade", (W + 0.50, 0.32, 0.26), (0, yB - 0.13, 0.13), bevel=0.09, smooth=True)
    for sx in (-1, 1):
        a.box("SnowShade", (0.32, D - 0.3, 0.26), (sx * (W / 2 + 0.13), yb - 0.10, 0.13), bevel=0.09, smooth=True)
    for sx in (-1, 1):
        a.box("Snow", (0.42, 0.34, 0.09), (sx * (W / 2 - 0.05), yF + 0.30, 0.045), bevel=0.035, smooth=True)
    for sx in (-1, 1):
        xe = sx * (XE + 0.03)
        ze = ZT - TANP * OVE - 0.03
        for i in range(8):
            y = YR0 + 0.25 + i * (YR1 - YR0 - 0.5) / 7 + rng.uniform(-0.08, 0.08)
            L = rng.uniform(0.08, 0.32)
            a.cone("SnowShade", rng.uniform(0.018, 0.03), L, (xe, y, ze), rot=(R(180), 0, 0), seg=6)
    a.meta["porte"] = f"porte vitrée à deux vantaux, centre x = 0, seuil z = {ZB:.2f} m, largeur {2 * dx:.2f} m × hauteur {ZL - ZB:.2f} m (≈ {(ZL - ZB) / STUD:.1f} studs)"
    a.meta["enseigne"] = (f"MeshPart `{NAME}_Red` seule : panneau {sw:.2f} × {sz1 - sz0:.2f} m, face avant (+Y Blender = Face Front Roblox) "
                          f"à z = {sz0:.2f}–{sz1:.2f} m ; cible du SurfaceGui « LOCATION DE SKIS » (texte non modélisé)")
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
    # recentrage XY sur l'emprise (le sol reste en z = 0)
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
            if len(lf) == 2 and lf[0].smooth and lf[1].smooth:
                e.smooth = lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
            else:
                e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and False
        uv = bm.loops.layers.uv.verify()
        L = [bm.faces.layers.float.get(n) for n in V2.LAYERS]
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

def glass_preview():
    m = bpy.data.materials.new("M_GlassDark_Preview")
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*K.hex_rgb("2B3A4F"), 1)
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Alpha"].default_value = 0.22
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    return m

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
    nn = img("nor_gl", "Non-Color", -900)     # convention OpenGL (Y+) = celle de Blender et de Roblox
    nt.links.new(nn.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0
    _PBR[key] = m
    return m

def measure(objs):
    mn, mx = K.world_bbox(objs)
    d = mx - mn
    return dict(triangles=sum(K.tri_count(o) for o in objs), parts={o.name: K.tri_count(o) for o in objs},
                dims_m=[round(d.x, 3), round(d.y, 3), round(d.z, 3)], min=[round(v, 3) for v in mn], max=[round(v, 3) for v in mx])

def append_v1():
    with bpy.data.libraries.load(P_V1_BLEND, link=False) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("MET_Building_Rental_L1_")]
    objs = []
    for ob in dst.objects:
        if ob is not None and ob.type == "MESH":
            bpy.context.scene.collection.objects.link(ob)
            objs.append(ob)
    return objs

def label(scene, cam, text):
    cu = bpy.data.curves.new("Label", type="FONT")
    cu.body = text
    cu.size = 0.026
    ob = bpy.data.objects.new("Label", cu)
    scene.collection.objects.link(ob)
    ob.parent = cam
    ob.location = (-0.345, 0.255, -1.0)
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

def render(objs_bbox, path, text, res=(1000, 800), direction=(0.75, 1.55, 0.7), lens=50, margin=1.08):
    sc = bpy.context.scene
    K.setup_render(sc, res=res, samples=64)
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "None"
    except Exception:
        pass
    mn, mx = objs_bbox
    K.add_ground(sc, 200)
    cam = K.frame_camera(sc, mn, mx, direction=direction, lens=lens, margin=margin, aspect=res[0] / res[1])
    if text:
        label(sc, cam, text)
    K.render_to(sc, path)

def composite(left, right, out, crop_left=None):
    ims = []
    for i, p in enumerate((left, right)):
        im = bpy.data.images.load(p)
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
        if i == 0 and crop_left:
            x0, y0, cw, ch = crop_left          # y0 compte depuis le BAS de l'image
            px = px[y0:y0 + ch, x0:x0 + cw]
        ims.append(px)
    h = ims[0].shape[0]
    gap = np.ones((h, 8, 4), dtype=np.float32)
    canvas = np.concatenate([ims[0], gap, ims[1]], axis=1)
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("cmp", canvas.shape[1], h, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()

# ---------------------------------------------------------------------------------------------------------
def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")

USAGE = {
    "WoodDark": TEX["WoodDark"]["use"], "WoodLight": TEX["WoodLight"]["use"], "Stone": TEX["Stone"]["use"],
    "Snow": "neige des pans (corniche arrondie), faîtière, appuis, chapeau de cheminée",
    "SnowShade": "congères au pied des murs, glaçons",
    "Glass": "fond lumineux de la boîte de vitrine, fenêtres latérales (chaudes ; Neon la nuit)",
    "GlassDark": "vitres des vitrines et de la porte : **Transparency = 0,6 à poser** (l'intérieur éclairé se voit derrière)", "Light": "applique de l'enseigne, deux lanternes",
    "Iron": "applique à col de cygne, lanternes, poignées, mâts et pieds des fanions, ferrures de l'enseigne",
    "Red": "panneau d'enseigne SEUL (cible du SurfaceGui ; habillé en bois, voir SurfaceAppearance)",
    "PisteRed": "skis rouges", "PisteBlue": "skis bleus, snowboard", "PisteBlack": "skis noirs", "PisteGreen": "skis verts",
    "Fabric": "voiles des deux fanions (oriflammes)",
}

def write_fiche(res, src, tint_info, rel):
    d = res["dims_m"]
    st = lambda v: v / STUD
    L = []
    L.append(f"# Fiche d'import — Location de skis, niveau 1, version 2 réaliste (`{NAME}`)\n")
    L.append(f"Lot **P1** · famille `buildings` · généré le {datetime.date.today().isoformat()} par "
             f"`tools/blender/remodel_rental_l1_v2.py` (procédure « Remodélisation réaliste », DEC-034). "
             f"**Ne remplace pas** `MET_Building_Rental_L1` (v1 conservée telle quelle).\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{rel(P_BLEND)}` (matériaux PBR de prévisualisation, textures en chemins relatifs) |")
    L.append(f"| Export | `{rel(P_FBX)}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(P_PNG)}` — comparatif `{rel(P_CMP)}` |")
    L.append("| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l1_v2.py -- .` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget {BUDGET}) — {'OK' if res['triangles'] <= BUDGET else 'DÉPASSÉ'} ; v1 : 1166 |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (largeur X × profondeur Y × hauteur Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(st(d[0]))} × {fr(st(d[1]))} × {fr(st(d[2]))} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z) | **{fr(st(d[0]))} × {fr(st(d[2]))} × {fr(st(d[1]))} studs** (tolérance ± 2 %) |")
    ok = st(d[0]) <= FOOT[0] + 0.05 and st(d[1]) <= FOOT[1] + 0.05
    L.append(f"| Emprise du jeu (`Config/Buildings`) | {FOOT[0]} × {FOOT[1]} studs — {'tient dans l’emprise' if ok else 'DÉBORDE'} |")
    L.append(f"| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | façade (porte vitrée, vitrines, enseigne) côté **+Y Blender = −Z Roblox** (LookVector), comme la v1 |")
    L.append(f"| Maillages | {len(res['parts'])} objets (un par matière), triangulés, pas d'os, pas d'animation ; "
             "UV **à l'échelle réelle**, projetées face par face dans le sens du fil du bois (elles dépassent 0–1 : la texture se répète) |")
    L.append("")
    L.append("## Pièces (une MeshPart par matière)\n")
    L.append("| MeshPart | Triangles | Material Roblox (repli) | Color (repli) | SurfaceAppearance | CanCollide | Usage |\n|---|---|---|---|---|---|---|")
    for pname, t in sorted(res["parts"].items()):
        key = pname.rsplit("_", 1)[1]
        hx, rbx, _, _, coll, _ = K.PALETTE[key]
        tk = TEX_ALIAS.get(key, key)
        sa = (f"oui (`{TEX[tk]['id']}`)" + (" — mêmes images que WoodLight" if tk != key else "")) if tk in TEX else "non (matière Roblox)"
        L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {sa} | {'oui' if coll else 'non'} | {USAGE.get(key, '')} |")
    L.append("")
    L.append("## SurfaceAppearance (à poser par le Studio Director après l'envoi des images)\n")
    L.append("Une SurfaceAppearance par MeshPart texturée, enfant de la MeshPart. Toutes les images sont des PNG 1024 × 1024, "
             "8 bits RVB sans alpha (copies `_met` des cartes Poly Haven CC0, dont les originaux 16 bits restent à côté). **Pas de réglage de tuilage dans Roblox** : la répétition est déjà dans les UV du FBX "
             "(colonne « 1 répétition »). Pas de MetalnessMap : métal = 0 partout (bois et pierre).\n")
    L.append("| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | MetalnessMap | 1 répétition | Densité |\n|---|---|---|---|---|---|---|")
    for part, key in (("WoodDark", "WoodDark"), ("WoodLight", "WoodLight"), ("Stone", "Stone"), ("Red", "WoodLight")):
        t = TEX[key]
        L.append(f"| `{NAME}_{part}` | `{rel(tex_path(key, 'diff'))}` | `{rel(tex_path(key, 'nor_gl'))}` | "
                 f"`{rel(tex_path(key, 'rough'))}` | — (aucune) | {fr(t['tile'], 3)} m = {fr(t['tile'] / STUD)} studs | "
                 f"{round(1024 / t['tile'])} px/m |")
    L.append("")
    L.append("Réglages communs : `AlphaMode = Overlay` (défaut, les PNG n'ont pas d'alpha), `ColorMap` en sRGB (défaut). "
             "Nombre d'images à envoyer : **9** (3 jeux × couleur, normale, rugosité) ; l'enseigne réutilise les 3 images de WoodLight "
             "(aucun envoi de plus). Option Art Bible : enseigne rouge (#C8282E) en retirant sa SurfaceAppearance — au choix du créateur.\n")
    if tint_info:
        L.append("Cartes couleur teintées (teinte calée sur la palette de l'Art Bible, gain par canal sur la moyenne ; source CC0 inchangée à côté) :\n")
        for key, v in tint_info.items():
            L.append(f"- `{rel(tex_path(key, 'diff'))}` : moyenne d'origine #{v['src_mean']} → #{TEX[key]['tint']} (gains R, V, B = {v['gain']}).")
        L.append("")
    L.append("## Collisions\n")
    L.append("- Pièces solides (WoodDark, WoodLight, Stone, Iron, Red, PisteRed, PisteBlue, PisteGreen, PisteBlack) : **CollisionFidelity = Default** "
             "(décomposition convexe : une MeshPart par matière regroupe des éléments éloignés — murs, chevrons, râteliers —, "
             "une boîte englobante bloquerait l'entrée et les abords). Pièces décoratives (Snow, SnowShade, Glass, GlassDark, Light, Fabric) : CanCollide = false.")
    L.append("- **Attention** : `tools/blender/apply_palette_studio.luau` ne connaît pas encore ce modèle et poserait `Box` "
             "sur les pièces solides. Après lui, coller dans la barre de commande (modèle sélectionné) :")
    L.append("  `for _, p in game:GetService(\"Selection\"):Get()[1]:GetDescendants() do if p:IsA(\"MeshPart\") and p.CanCollide then p.CollisionFidelity = Enum.CollisionFidelity.Default end if p.Name:match(\"_GlassDark$\") then p.Transparency = 0.6 end end`")
    L.append("- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.")
    L.append("")
    L.append("## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)\n")
    L.append("1. Importer le `.fbx` (un seul envoi) : unité **Mètre** ; Anchored ; « Fusionner » décoché (une MeshPart par matière) ; pas de rig.")
    L.append(f"2. Vérifier la Size du Model : **{fr(st(d[0]))} × {fr(st(d[2]))} × {fr(st(d[1]))} studs** (± 2 %), et les {len(res['parts'])} MeshParts.")
    L.append("3. Sélectionner le Model, coller `tools/blender/apply_palette_studio.luau` (matières et couleurs de repli, ancrage), puis la ligne de collisions ci-dessus.")
    L.append("4. Envoyer les 9 images du tableau SurfaceAppearance (un envoi par image) et créer les 4 SurfaceAppearance (WoodDark, WoodLight, Stone, Red).")
    L.append("5. Captures `Lighting.LightingStyle = Realistic` en qualité haute **et** basse, à côté de la v1, même angle de trois-quarts avant.")
    L.append("6. Contrôler : sens des normales (le relief des planches doit paraître éclairé du même côté que le soleil ; sinon la carte n'est pas en OpenGL), "
             "taille des planches (≈ 14 cm, environ un demi-stud), joints des planches horizontaux et continus d'un pan de mur à l'autre, pierres de 5 à 20 cm.")
    L.append("7. Ne remplacer la v1 dans le jeu qu'après accord du créateur ; garder la v1.")
    L.append("\n## Notes\n")
    L.append("- Références : planche du créateur `assets/references/objets/09_location-skis.png` (principale : pignon en façade, "
             "piliers et soubassement en pierre, planches sombres, pannes apparentes, enseigne en bois, vitrines, râteliers, fanions) ; "
             "`chalet_01_face.png` à `chalet_04_detail.png` (matières, volets, planches découpées). Images générées par le créateur, "
             "références seulement : rien n'en est copié dans le modèle ni dans les textures.")
    L.append("- Proportions adaptées à l'emprise 20 × 14 studs (la planche montre un bâtiment plus grand) : un pignon en façade, "
             "deux vitrines étroites encadrant une porte vitrée à deux vantaux, l'enseigne sous le pignon, deux râteliers, deux fanions.")
    L.append(f"- Forme : piliers d'angle en pierre, plinthe et murets en pierre, murs en planches horizontales, toit à deux pans de {PITCH:.0f}° "
             "avec chevrons apparents sous les égouts, voligeage, planches d'égout et grosses planches de rive, cinq pannes qui traversent "
             "le pignon avec jambes de force et consoles, neige épaisse en corniche arrondie avec faîtière et glaçons, fenêtres latérales "
             "encastrées à volets, appuis enneigés, cheminée en pierre à chapeau sur piles, applique à col de cygne, lanternes.")
    L.append("- Texte « LOCATION DE SKIS », logo montagne et marque de la planche : **non modélisés** (SurfaceGui côté jeu, aucune marque sur le modèle).")
    L.append("- Balcon : **pas de balcon d'étage**. La planche principale (09) n'en a pas, un balcon sous le pignon cacherait l'enseigne, "
             "et le pignon en façade avec balcon est la signature du niveau 2 (Art Bible §22). Le style des balcons découpés des "
             "chalets 01 à 04 est repris sur les joues des râteliers. À trancher par le créateur (voir rapport).")
    L.append("- Vitrines : boîte de vitrine éclairée de 0,85 m de profondeur derrière des vitres `GlassDark` transparentes "
             "(skis au mur, étagères de chaussures, comptoir) : on voit un intérieur au lieu d'un aplat de couleur. "
             "Le fond `Glass` reste chaud (contraste chaud/froid de l'Art Bible §1).")
    L.append("- Enseigne : la face Front de la MeshPart `_Red` doit correspondre à la façade (FBX exporté en Forward −Z) — à vérifier à l'import avant d'y poser le SurfaceGui.")
    L.append("- Pas de carte d'occlusion (Roblox n'en a pas) ; rien n'a été cuit dans la couleur.")
    L.append("- La couleur de repli (Color) est ignorée par Roblox quand une SurfaceAppearance est présente.")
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

    # A. v1 (lecture seule, ajout depuis le .blend du depot sans l'enregistrer) : boite englobante
    K.reset_scene()
    v1 = append_v1()
    bb1 = K.world_bbox(v1)
    v1_tris = sum(K.tri_count(o) for o in v1)
    print(f"V1 objets={len(v1)} tris={v1_tris}", flush=True)

    # B. v2
    K.reset_scene()
    _PBR.clear()
    tint_info = make_tinted()
    a = V2(NAME)
    build(a)
    objs, shift = build_objects(a, bpy.context.scene.collection)
    for ob in objs:
        key = ob.name.rsplit("_", 1)[1]
        ob.data.materials.append(pbr_material(key) if TEX_ALIAS.get(key, key) in TEX else
                                 (glass_preview() if key == "GlassDark" else K.material(key)))
    src = measure(objs)
    print("V2_SOURCE " + json.dumps({k: src[k] for k in ("triangles", "dims_m", "min", "max")}), flush=True)
    for im in bpy.data.images:
        if im.filepath:
            im.filepath = bpy.path.relpath(bpy.path.abspath(im.filepath), start=os.path.dirname(P_BLEND))
    bpy.context.preferences.filepaths.save_version = 0  # read_factory_settings remet la valeur par defaut
    bpy.ops.wm.save_as_mainfile(filepath=P_BLEND)

    # export FBX avec materiaux plats (comme le kit) : les textures sont posees dans Studio (SurfaceAppearance)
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
    for ob in objs:
        key = ob.name.rsplit("_", 1)[1]
        if key == "GlassDark":
            ob.data.materials[0] = glass_preview()
        elif TEX_ALIAS.get(key, key) in TEX:
            ob.data.materials[0] = pbr_material(key)

    mn2, mx2 = K.world_bbox(objs)
    union = (Vector([min(bb1[0][i], mn2[i]) for i in range(3)]), Vector([max(bb1[1][i], mx2[i]) for i in range(3)]))
    if DO_RENDER:
        render(union, P_PNG, f"APRÈS : v2 réaliste, {src['triangles']} triangles, textures Poly Haven (CC0)")
        # vue proche de la vignette « 3/4 » de la planche 09 (quart bas gauche, 836 x 470 px)
        tmpr = os.path.join(os.path.dirname(P_CMP), "_v2_ref_tmp.png")
        K.reset_scene()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_r = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        mnr, mxr = K.world_bbox(objs_r)
        render((mnr, mxr), tmpr, None, res=(836, 470), direction=(1.05, 1.45, 0.20), lens=28, margin=0.74)
        composite(P_REF09, tmpr, P_REFCMP, crop_left=(0, 0, 836, 470))
        os.remove(tmpr)
        tmp1 = os.path.join(os.path.dirname(P_CMP), "_v1_tmp.png")
        K.reset_scene()
        v1 = append_v1()
        render(union, tmp1, f"AVANT : v1, {v1_tris} triangles, couleurs unies")
        composite(tmp1, P_PNG, P_CMP)
        os.remove(tmp1)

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
    ground_ok = res["min"][2] >= -0.005
    budget_ok = res["triangles"] <= BUDGET and max(res["parts"].values()) <= 20000
    foot_ok = res["dims_m"][0] / STUD <= FOOT[0] + 0.05 and res["dims_m"][1] / STUD <= FOOT[1] + 0.05
    center_ok = abs(res["min"][0] + res["max"][0]) < 0.01 and abs(res["min"][1] + res["max"][1]) < 0.01
    ok = dims_ok and tris_ok and ground_ok and budget_ok and foot_ok and uv_ok and center_ok
    write_fiche(res, src, tint_info, rel)
    print("ASSET_REPORT " + json.dumps({
        "name": NAME, "ok": ok, "tris": res["triangles"], "budget": BUDGET, "parts": len(res["parts"]),
        "parts_tris": res["parts"], "dims_m": res["dims_m"], "dims_studs": [round(x / STUD, 2) for x in res["dims_m"]],
        "min": res["min"], "max": res["max"],
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "footprint": foot_ok,
                   "uv": uv_ok, "centered": center_ok},
        "fbx_kb": res["fbx_bytes"] // 1024, "tint": tint_info, "v1_tris": v1_tris,
    }, ensure_ascii=False), flush=True)
    print(f"BUILD_DONE ok={ok}", flush=True)

main()
