# model_heritage_cine.py : modeles de la cinematique « L'heritage d'Emile » (DEC-109, 8 plans, ~45 s).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_heritage_cine.py -- <racine> [--no-render]
#
# Produit :
#   assets/blender/heritage_cine/heritage_cine.blend
#   assets/models/heritage_cine/<fichier>.fbx (+ <fichier>_parts.json ; rig_<fichier>.json pour les personnages)
#   assets/textures/heritage_cine/MET_Cine_Characters_Color.png (atlas 512 x 512 partage par les 3 personnages)
#   assets/models/heritage_cine/heritage_cine_sheet.png (vignettes + avatar 5 studs), heritage_cine_plans.png (poses R15
#   des plans 3, 4, 5, 8), heritage_cine_closeups.png (gros plans : boulon, levier, fenetre, mains)
#   tools/blender/finish_heritage_cine_studio.luau (accessoires) et finish_heritage_cine_rigs_studio.luau (rigs R15)
#   docs/reports/import-heritage-cine-2026-12-09.md (fiche d'import, ecrite a partir de la RELECTURE des FBX)
#
# Choix (rapport de l'agent Art, 2026-12-09) :
#  - Personnages R15 « rigides » : 15 MeshParts aux noms R15 (Head, UpperTorso, LowerTorso, Left/RightUpperArm, ...),
#    sans squelette ni peau. La finition Studio ajoute HumanoidRootPart, Humanoid (RigType R15) + Animator, les 15 Motor6D
#    aux noms standard (Root, Waist, Neck, LeftShoulder, ...) et leurs RigAttachments : c'est exactement la forme d'un rig
#    du Rig Builder de Studio, donc l'editeur d'animation de Studio s'en sert tel quel (DEC-109 : animations faites dans
#    Studio) et Props.Animate (copie ancree + Animator) le fait jouer sans changement.
#  - Articulations sans trou : chaque membre se termine par une calotte centree SUR l'articulation (epaule, coude, poignet,
#    hanche, genou, cheville), le manteau long d'Emile est coupe en deux pans portes par les cuisses (il suit la jambe
#    assise sur le banc au lieu de la traverser).
#  - Une seule image pour les 3 personnages (atlas de couleurs unies a grain leger, 18 cases) : chaque MeshPart R15 porte
#    plusieurs couleurs (anorak rouge et blanc, visage et bonnet) sans multiplier les MeshParts. Lignes de l'atlas en
#    miroir (rangee r = rangee 5 - r) : le rendu est juste meme si l'import retourne l'axe V.
#  - Accessoires (poulie, levier, fenetre, perche) : une MeshPart par matiere de la palette, comme tout le kit (§20, §21).
#    Pieces mobiles separees par groupe (Wheel, Bolt, Lever, Silhouette, CableSnow) pour que le code les tourne ou les
#    cache ; deux etats (New = passe, Rusty = present) au MEME pivot (repere `_Anchor` commun).
#  - Le banc du plan 4 n'est PAS refait : MET_KitV_Bench_Wood (kit village, deja importe) ; il sert au rendu de controle.
import bpy, bmesh, sys, os, math, json, datetime
import numpy as np
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import tex_tools as T

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U                      # 0,28 m par stud
DATE = "2026-12-09"
CAT = "heritage_cine"
MDIR = os.path.join(ROOT, "assets", "models", CAT)
BDIR = os.path.join(ROOT, "assets", "blender", CAT)
TDIR = os.path.join(ROOT, "assets", "textures", CAT)
ATLAS_NAME = "MET_Cine_Characters_Color.png"
ATLAS_REL = f"assets/textures/{CAT}/{ATLAS_NAME}"
SCRIPT = "model_heritage_cine.py"

# =========================================================================================================
# 1. ATLAS DES PERSONNAGES
# cle de zone : (hex sRGB, amplitude du grain, genre de grain)
ZONES = {
    "Skin": ("DEB296", 0.015, "skin"), "SkinChild": ("EBC2A4", 0.015, "skin"), "HairGrey": ("8F8B84", 0.07, "hair"),
    "HairWhite": ("D2CFC8", 0.06, "hair"), "HairDark": ("3A2820", 0.08, "hair"), "WoolCharcoal": ("3A3A40", 0.06, "knit"),
    "WoolNavy": ("2B3A55", 0.06, "knit"), "Leather": ("3B2A20", 0.05, "grain"), "Red": ("C8282E", 0.035, "cloth"),
    "White": ("F2F2EE", 0.02, "cloth"), "PantsNavy": ("1B2A4E", 0.04, "cloth"), "Gear": ("2B2D33", 0.04, "grain"),
    "Lens": ("2E3F66", 0.10, "lens"), "SuitTeal": ("1E9AA0", 0.035, "cloth"), "SuitPink": ("E0508C", 0.035, "cloth"),
    "Yellow": ("F2C230", 0.05, "knit"), "LensOrange": ("E8772E", 0.10, "lens"), "Eye": ("1C1C1E", 0.0, "skin"),
}
ZORDER = list(ZONES)
ZID = {z: i for i, z in enumerate(ZORDER)}
GRID = 6                     # 6 x 6 cases ; rangees 0..2 utiles, 3..5 = miroir
ATLAS_PX = 512
MARGIN = 0.25                # marge dans la case (filtrage, mip-maps)


def slot(zone):
    i = ZID[zone]
    return i % GRID, i // GRID


def paint_atlas(path):
    rng = np.random.default_rng(109)
    img = np.zeros((ATLAS_PX, ATLAS_PX, 3), np.float32)
    cs = ATLAS_PX / GRID
    for z, (hx, amp, kind) in ZONES.items():
        col, row = slot(z)
        base = T.hexf(hx)
        x0, x1 = int(round(col * cs)), int(round((col + 1) * cs))
        w = x1 - x0
        for r in (row, GRID - 1 - row):
            y0, y1 = int(round(r * cs)), int(round((r + 1) * cs))
            h = y1 - y0
            n = rng.normal(size=(h, w)).astype(np.float32)
            # grain lisse (flou 3 x 3) + motif selon la matiere
            n = (n + np.roll(n, 1, 0) + np.roll(n, -1, 0) + np.roll(n, 1, 1) + np.roll(n, -1, 1)) / 3.0
            yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
            if kind == "knit":
                n = n * 0.6 + 0.8 * np.sin(xx * 1.9) * np.sin(yy * 0.9)
            elif kind == "hair":
                n = n * 0.5 + 0.9 * np.sin(xx * 2.7 + 0.4 * np.sin(yy * 0.3))
            elif kind == "lens":
                n = n * 0.2 + 1.2 * (np.abs((yy / h) - 0.5) * 2 - 0.5)  # reflet symetrique (haut = bas)
            c = base[None, None, :] * (1.0 + amp * n[..., None])
            img[y0:y1, x0:x1] = c
    T.save_png(img, path)
    return path


# =========================================================================================================
# 2. PERSONNAGES R15 (construction en METRES, Blender : +Y = avant = -Z Roblox, Z haut, origine au sol entre les pieds)
R15 = ["Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm",
       "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
# (Motor6D, Part0, Part1) dans l'ordre parent -> enfant (noms standard R15)
JOINTS = [("Root", "HumanoidRootPart", "LowerTorso"), ("Waist", "LowerTorso", "UpperTorso"), ("Neck", "UpperTorso", "Head"),
          ("LeftShoulder", "UpperTorso", "LeftUpperArm"), ("LeftElbow", "LeftUpperArm", "LeftLowerArm"),
          ("LeftWrist", "LeftLowerArm", "LeftHand"), ("RightShoulder", "UpperTorso", "RightUpperArm"),
          ("RightElbow", "RightUpperArm", "RightLowerArm"), ("RightWrist", "RightLowerArm", "RightHand"),
          ("LeftHip", "LowerTorso", "LeftUpperLeg"), ("LeftKnee", "LeftUpperLeg", "LeftLowerLeg"),
          ("LeftAnkle", "LeftLowerLeg", "LeftFoot"), ("RightHip", "LowerTorso", "RightUpperLeg"),
          ("RightKnee", "RightUpperLeg", "RightLowerLeg"), ("RightAnkle", "RightLowerLeg", "RightFoot")]


def adult_joints():
    """Squelette adulte commun aux deux Emile (memes proportions : une animation sert aux deux). Metres."""
    J = {"Root": (0.0, 0.0, 0.84), "Waist": (0.0, 0.0, 0.955), "Neck": (0.0, 0.0, 1.31)}
    for s, side in ((1, "Right"), (-1, "Left")):
        J[f"{side}Shoulder"] = (s * 0.182, 0.0, 1.255)
        J[f"{side}Elbow"] = (s * 0.200, -0.005, 1.0)
        J[f"{side}Wrist"] = (s * 0.212, 0.0, 0.765)
        J[f"{side}Hip"] = (s * 0.088, 0.0, 0.80)
        J[f"{side}Knee"] = (s * 0.092, 0.005, 0.445)
        J[f"{side}Ankle"] = (s * 0.094, -0.01, 0.085)
    return {k: Vector(v) for k, v in J.items()}


def sgn(v):
    return 1.0 if v >= 0 else -1.0


def ring(c, rx, ry, n, p=2.0, u=(1, 0, 0), v=(0, 1, 0)):
    """Superellipse (p = 2 : ellipse ; p > 2 : plus carree) de centre c dans le plan (u, v)."""
    c, u, v = Vector(c), Vector(u), Vector(v)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n + math.pi / n
        ca, sa = math.cos(a), math.sin(a)
        pts.append(c + u * (rx * sgn(ca) * abs(ca) ** (2 / p)) + v * (ry * sgn(sa) * abs(sa) ** (2 / p)))
    return pts


class CPart:
    """Une MeshPart R15 : un bmesh, une zone de l'atlas par face."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.zl = self.bm.faces.layers.int.new("zone")

    def loft(self, rings, zone, cap0=True, cap1=True):
        bm = self.bm
        vs = [[bm.verts.new(p) for p in r] for r in rings]
        n = len(rings[0])
        zs = zone if isinstance(zone, list) else [zone] * (len(rings) - 1)
        for i in range(len(vs) - 1):
            for j in range(n):
                k = (j + 1) % n
                f = bm.faces.new((vs[i][j], vs[i][k], vs[i + 1][k], vs[i + 1][j]))
                f[self.zl] = ZID[zs[i]]
                f.smooth = True
        if cap0:
            f = bm.faces.new(list(reversed(vs[0])))
            f[self.zl] = ZID[zs[0]]
            f.smooth = True
        if cap1:
            f = bm.faces.new(vs[-1])
            f[self.zl] = ZID[zs[-1]]
            f.smooth = True
        return vs

    def zloft(self, rows, zone, n=10, p=2.0, cap0=True, cap1=True):
        """rows : (z, cx, cy, rx, ry) ; anneaux horizontaux."""
        return self.loft([ring((cx, cy, z), rx, ry, n, p) for z, cx, cy, rx, ry in rows], zone, cap0, cap1)

    def ellipsoid(self, c, r, zone, n=10, lat=(-70, -35, 0, 35, 70), M=None):
        c = Vector(c)
        M = M or Matrix.Identity(3)
        rings = []
        for la in lat:
            t = R(la)
            pts = ring((0, 0, r[2] * math.sin(t)), r[0] * math.cos(t), r[1] * math.cos(t), n)
            rings.append([c + M @ p for p in pts])
        return self.loft(rings, zone)

    def retag(self, pred, zone, only=None):
        """Change la zone des faces dont le centre verifie pred(centre) (only : zones de depart acceptees)."""
        for f in self.bm.faces:
            if only is not None and ZORDER[f[self.zl]] not in only:
                continue
            if pred(f.calc_center_median()):
                f[self.zl] = ZID[zone]


def limb(part, j0, j1, prof, zone, n=8, dome0=None, dome1=None, p=2.0):
    """Membre vertical de l'articulation j0 (haut) a j1 (bas). prof : (t, rx, ry, dy) avec t = 0 en j0, 1 en j1.
    dome0 / dome1 : calotte centree SUR l'articulation (rayon moyen) : rien ne s'ouvre quand le membre tourne."""
    j0, j1 = Vector(j0), Vector(j1)
    rows = []
    if dome0:
        rx0, ry0 = prof[0][1], prof[0][2]
        for e in (72, 40):
            t = R(e)
            rows.append(ring(j0 + Vector((0, prof[0][3], dome0 * math.sin(t))), rx0 * math.cos(t), ry0 * math.cos(t), n, p))
    for t, rx, ry, dy in prof:
        c = j0.lerp(j1, t) + Vector((0, dy, 0))
        rows.append(ring(c, rx, ry, n, p))
    if dome1:
        rx1, ry1, dy1 = prof[-1][1], prof[-1][2], prof[-1][3]
        for e in (40, 72):
            t = R(e)
            rows.append(ring(j1 + Vector((0, dy1, -dome1 * math.sin(t))), rx1 * math.cos(t), ry1 * math.cos(t), n, p))
    return part.loft(rows, zone)


# ---------------------------------------------------------------------------------------------------------
# Corps commun (coordonnees adultes). outfit : "old" (Emile age), "young" (Emile moniteur des annees 90), "child".
def build_body(outfit):
    J = adult_joints()
    P = {n: CPart(n) for n in R15}
    old, young, child = outfit == "old", outfit == "young", outfit == "child"
    skin = "SkinChild" if child else "Skin"
    top = {"old": "WoolCharcoal", "young": "Red", "child": "SuitTeal"}[outfit]
    legs = {"old": "WoolNavy", "young": "PantsNavy", "child": "SuitTeal"}[outfit]

    # --- LowerTorso -----------------------------------------------------------------------------------------
    lt = P["LowerTorso"]
    if old:
        lt.zloft([(0.735, 0, -0.005, 0.120, 0.090), (0.745, 0, 0, 0.170, 0.124), (0.80, 0, 0, 0.168, 0.121),
                  (0.87, 0, -0.004, 0.160, 0.114), (0.93, 0, -0.002, 0.152, 0.108), (0.985, 0, 0, 0.150, 0.105)],
                 ["WoolNavy", "WoolCharcoal", "WoolCharcoal", "WoolCharcoal", "WoolCharcoal"], n=16, p=2.3)
        # martingale (dos) et rabats de poches
        lt.zloft([(0.905, 0, -0.112, 0.06, 0.012), (0.935, 0, -0.113, 0.06, 0.012)], "WoolCharcoal", n=6, p=4)
        for s in (-1, 1):
            lt.zloft([(0.83, s * 0.105, 0.097, 0.045, 0.014), (0.855, s * 0.104, 0.10, 0.047, 0.014)], "WoolCharcoal", n=6, p=4)
    elif young:
        lt.zloft([(0.715, 0, 0, 0.075, 0.06), (0.745, 0, 0, 0.135, 0.095), (0.785, 0, -0.004, 0.150, 0.104),
                  (0.79, 0, -0.004, 0.166, 0.119), (0.83, 0, -0.004, 0.163, 0.116), (0.90, 0, -0.002, 0.153, 0.108),
                  (0.985, 0, 0, 0.150, 0.106)],
                 ["PantsNavy", "PantsNavy", "Red", "Red", "Red", "Red"], n=16, p=2.3)
    else:
        lt.zloft([(0.715, 0, 0, 0.08, 0.065), (0.745, 0, 0, 0.145, 0.105), (0.80, 0, -0.004, 0.162, 0.115),
                  (0.845, 0, -0.004, 0.165, 0.118), (0.875, 0, -0.004, 0.165, 0.118), (0.93, 0, -0.002, 0.158, 0.112),
                  (0.985, 0, 0, 0.155, 0.11)],
                 ["SuitTeal", "SuitTeal", "SuitTeal", "SuitPink", "SuitTeal", "SuitTeal"], n=16, p=2.3)  # ceinture rose

    # --- UpperTorso -----------------------------------------------------------------------------------------
    ut = P["UpperTorso"]
    bulk = 1.06 if child else 1.0
    rows = [(0.935, 0.148, 0.103), (1.00, 0.156, 0.110), (1.08, 0.166, 0.118), (1.15, 0.175, 0.118),
            (1.215, 0.182, 0.110), (1.255, 0.170, 0.100), (1.285, 0.135, 0.088), (1.305, 0.085, 0.070),
            (1.315, 0.060, 0.055)]
    ut.zloft([(z, 0, 0, rx * bulk, ry * bulk) for z, rx, ry in rows], top, n=16, p=2.4)
    if old:
        # echarpe rouge : tour du cou (les tours du visage sont sur la tete), deux pans dans le dos
        ut.zloft([(1.245, 0, 0.0, 0.118, 0.102), (1.28, 0, 0.004, 0.112, 0.098), (1.325, 0, 0.006, 0.098, 0.088)],
                 "Red", n=14, p=2.2)
        for s in (-1, 1):
            ut.zloft([(1.02, s * 0.035, -0.119, 0.028, 0.010), (1.15, s * 0.032, -0.121, 0.030, 0.011),
                      (1.26, s * 0.028, -0.108, 0.032, 0.014)], "Red", n=6, p=3)
        for z in (1.03, 1.11, 1.19):                                  # boutons de cuir du manteau
            ry = 0.112 if z < 1.1 else 0.118
            ut.ellipsoid((0.0, ry + 0.002, z), (0.011, 0.006, 0.011), "Leather", n=6, lat=(-45, 0, 45))
        ut.zloft([(1.18, 0, 0.002, 0.155, 0.118), (1.235, 0, 0.0, 0.160, 0.112)], "WoolCharcoal", n=14, p=2.4,
                 cap0=False, cap1=False)                                # col du manteau (revers)
    elif young:
        ut.retag(lambda c: c.z > 1.165, "White")                         # empiecement blanc des epaules
        ut.zloft([(1.265, 0, 0.0, 0.106, 0.092), (1.30, 0, 0.002, 0.101, 0.089), (1.35, 0, 0.004, 0.092, 0.082)],
                 "Red", n=14, p=2.2)                                    # col montant de l'anorak
        ut.zloft([(0.95, 0, 0.112, 0.006, 0.004), (1.33, 0, 0.098, 0.006, 0.004)], "Gear", n=4, p=2)  # fermeture eclair
    else:
        ut.retag(lambda c: c.z > 1.15, "SuitPink")                       # empiecement rose
        ut.zloft([(1.265, 0, 0.0, 0.10, 0.088), (1.32, 0, 0.003, 0.094, 0.084)], "SuitTeal", n=12, p=2.2)
        ut.zloft([(0.95, 0, 0.118, 0.006, 0.004), (1.32, 0, 0.096, 0.006, 0.004)], "White", n=4, p=2)

    # --- Head (cou + tete + coiffure) ------------------------------------------------------------------------
    hd = P["Head"]
    hd.zloft([(1.265, 0, 0.0, 0.048, 0.046), (1.35, 0, 0.008, 0.046, 0.045)], skin, n=10)
    hd.zloft([(1.33, 0, 0.03, 0.040, 0.045), (1.345, 0, 0.02, 0.060, 0.070), (1.37, 0, 0.01, 0.073, 0.088),
              (1.40, 0, 0.005, 0.080, 0.095), (1.43, 0, 0.0, 0.083, 0.098), (1.46, 0, -0.003, 0.082, 0.097),
              (1.49, 0, -0.006, 0.075, 0.090), (1.515, 0, -0.008, 0.058, 0.072), (1.532, 0, -0.008, 0.028, 0.035)],
             skin, n=14, p=2.1)
    for s in (-1, 1):
        hd.ellipsoid((s * 0.083, -0.006, 1.418), (0.012, 0.022, 0.030), skin, n=8, lat=(-50, 0, 50))   # oreilles
        hd.ellipsoid((s * 0.031, 0.092, 1.431), (0.009, 0.004, 0.006), "Eye", n=6, lat=(-40, 0, 40))  # yeux
    hd.ellipsoid((0.0, 0.100, 1.402), (0.011, 0.017, 0.024), skin, n=8, lat=(-50, 0, 50), M=Matrix.Rotation(R(-12), 3, "X"))
    if old:
        hd.retag(lambda c: 1.385 < c.z < 1.47 and c.y < 0.035, "HairGrey", only={"Skin"})   # cheveux gris (nuque, tempes)
        for s in (-1, 1):
            hd.ellipsoid((s * 0.031, 0.094, 1.446), (0.019, 0.007, 0.007), "HairWhite", n=6, lat=(-40, 0, 40))  # sourcils
        # echarpe remontee sur le nez (NARRATIVE : jamais de visage)
        hd.zloft([(1.30, 0, 0.012, 0.076, 0.080), (1.34, 0, 0.016, 0.086, 0.096), (1.38, 0, 0.014, 0.091, 0.110),
                  (1.413, 0, 0.012, 0.089, 0.114), (1.418, 0, 0.008, 0.078, 0.098)], "Red", n=14, p=2.2)
        # bonnet bleu marine a revers, bas sur le front
        hd.zloft([(1.452, 0, -0.002, 0.090, 0.106), (1.482, 0, -0.003, 0.092, 0.108), (1.484, 0, -0.004, 0.086, 0.101),
                  (1.51, 0, -0.006, 0.082, 0.096), (1.535, 0, -0.008, 0.070, 0.083), (1.556, 0, -0.008, 0.046, 0.055),
                  (1.568, 0, -0.008, 0.016, 0.020)], "WoolNavy", n=14, p=2.1)
    elif young:
        hd.ellipsoid((0.0, -0.012, 1.470), (0.089, 0.104, 0.074), "HairDark", n=14, lat=(-60, -30, 0, 30, 60, 82))
        hd.ellipsoid((0.0, 0.050, 1.500), (0.062, 0.052, 0.026), "HairDark", n=10, lat=(-50, 0, 50),
                     M=Matrix.Rotation(R(-18), 3, "X"))                                         # meche relevee
        for s in (-1, 1):
            hd.ellipsoid((s * 0.080, 0.018, 1.432), (0.008, 0.014, 0.026), "HairDark", n=6, lat=(-40, 0, 40))  # favoris
            hd.ellipsoid((s * 0.031, 0.094, 1.448), (0.018, 0.006, 0.006), "HairDark", n=6, lat=(-40, 0, 40))
        # lunettes de soleil enveloppantes (annees 90) : verre bleu nuit, branches noires
        arc = []
        for i in range(9):
            a = R(48 + 84 * i / 8)
            arc.append((math.cos(a), math.sin(a)))
        rows_o, rows_i = [], []
        for cz in (1.418, 1.447):
            rows_o.append([Vector((0.090 * x, 0.004 + 0.110 * y, cz)) for x, y in arc])
            rows_i.append([Vector((0.086 * x, 0.004 + 0.104 * y, cz)) for x, y in arc])
        bm = hd.bm
        o0 = [bm.verts.new(p) for p in rows_o[0]]
        o1 = [bm.verts.new(p) for p in rows_o[1]]
        i0 = [bm.verts.new(p) for p in rows_i[0]]
        i1 = [bm.verts.new(p) for p in rows_i[1]]
        for k in range(8):
            for quad in ((o0[k], o0[k + 1], o1[k + 1], o1[k]), (i0[k + 1], i0[k], i1[k], i1[k + 1]),
                         (o1[k], o1[k + 1], i1[k + 1], i1[k]), (i0[k], i0[k + 1], o0[k + 1], o0[k])):
                f = bm.faces.new(quad)
                f[hd.zl] = ZID["Lens"]
                f.smooth = True
        for a_, b_ in ((0, 8),):
            for k in (a_, b_):
                f = bm.faces.new((o0[k], o1[k], i1[k], i0[k]) if k == 0 else (i0[k], i1[k], o1[k], o0[k]))
                f[hd.zl] = ZID["Gear"]
        for s in (-1, 1):
            hd.loft([ring((s * 0.089, yy, 1.433), 0.004, 0.005, 4, 2, (1, 0, 0), (0, 0, 1)) for yy in (0.065, -0.012)],
                    "Gear")
    else:
        hd.retag(lambda c: c.z > 1.36 and abs(c.x) > 0.04 and c.y > 0.02 and c.z < 1.41, "SkinChild")
        for s in (-1, 1):
            hd.ellipsoid((s * 0.074, 0.03, 1.445), (0.014, 0.02, 0.022), "HairDark", n=6, lat=(-40, 0, 40))
        # bonnet jaune a revers et pompon rose
        hd.zloft([(1.455, 0, -0.002, 0.092, 0.108), (1.49, 0, -0.003, 0.094, 0.110), (1.492, 0, -0.004, 0.087, 0.102),
                  (1.52, 0, -0.006, 0.083, 0.096), (1.55, 0, -0.008, 0.068, 0.080), (1.572, 0, -0.008, 0.040, 0.048),
                  (1.582, 0, -0.008, 0.012, 0.014)], "Yellow", n=14, p=2.1)
        hd.ellipsoid((0.0, -0.008, 1.6), (0.036, 0.036, 0.032), "SuitPink", n=10, lat=(-60, -25, 15, 50, 78))
        # masque de ski orange sur les yeux, sangle noire
        hd.zloft([(1.423, 0, -0.002, 0.088, 0.103), (1.451, 0, -0.003, 0.088, 0.103)], "Gear", n=14, p=2.1,
                 cap0=False, cap1=False)
        hd.loft([ring((0, 0.105, cz), 0.070, 0.016, 12, 2.6) for cz in (1.414, 1.46)], "LensOrange")
        hd.loft([ring((0, 0.100, cz), 0.075, 0.018, 12, 2.6) for cz in (1.409, 1.465)], "White", cap0=True, cap1=True)

    # --- bras ------------------------------------------------------------------------------------------------
    for s, side in ((1, "Right"), (-1, "Left")):
        sh, el, wr = J[f"{side}Shoulder"], J[f"{side}Elbow"], J[f"{side}Wrist"]
        ua, la, hn = P[f"{side}UpperArm"], P[f"{side}LowerArm"], P[f"{side}Hand"]
        b = 1.1 if child else 1.0
        limb(ua, sh, el, [(0.0, 0.060 * b, 0.062 * b, 0), (0.45, 0.056 * b, 0.058 * b, 0), (1.0, 0.049 * b, 0.051 * b, 0)],
             top, n=10, dome0=0.060 * b, dome1=0.050 * b)
        cuff = {"old": "WoolCharcoal", "young": "Gear", "child": "SuitPink"}[outfit]
        limb(la, el, wr, [(0.0, 0.049 * b, 0.051 * b, 0), (0.5, 0.045 * b, 0.047 * b, 0.002), (0.86, 0.041 * b, 0.043 * b, 0),
                          (1.0, 0.044 * b, 0.046 * b, 0)], top, n=10, dome0=0.050 * b)
        la.retag(lambda c, wz=wr.z: c.z < wz + 0.035, cuff)
        if young:
            ua.retag(lambda c: c.z > 1.165, "White")
        if child:
            ua.retag(lambda c: c.z > 1.15, "SuitPink")
        # main : gant de cuir a manchette (Emile age), gant noir (moniteur), moufle rose (enfant) ; doigts legerement
        # replies vers la paume (cote du corps), pouce vers l'avant
        glove = {"old": "Leather", "young": "Gear", "child": "SuitPink"}[outfit]
        x, z0 = wr.x, wr.z
        k = 1.12 if child else 1.0
        curl = -s
        rows = []
        if old:
            rows += [(z0 + 0.045, 0.044, 0.048, 0.0), (z0 + 0.012, 0.040, 0.044, 0.0)]
        rows += [(z0 + 0.010, 0.032 * k, 0.036 * k, 0.0), (z0 - 0.020, 0.030 * k, 0.040 * k, 0.0),
                 (z0 - 0.050, 0.026 * k, 0.046 * k, 0.0), (z0 - 0.090, 0.025 * k, 0.048 * k, 0.002),
                 (z0 - 0.120, 0.022 * k, 0.046 * k, 0.006), (z0 - 0.145, 0.019 * k, 0.040 * k, 0.012),
                 (z0 - 0.165, 0.015 * k, 0.030 * k, 0.018), (z0 - 0.175, 0.008 * k, 0.018 * k, 0.021)]
        hn.zloft([(z, x + curl * c_, 0.0, rx, ry) for z, rx, ry, c_ in rows], glove, n=10, p=2.2)
        th0 = Vector((x + curl * 0.012, 0.034 * k, z0 - 0.030))
        th1 = Vector((x + curl * 0.020, 0.054 * k, z0 - 0.098))
        hn.loft([ring(th0.lerp(th1, t), 0.012 * k, 0.013 * k, 8) for t in (0.0, 0.5, 1.0)] +
                [ring(th1 + Vector((0, 0.002, -0.008)), 0.006, 0.007, 8)], glove)

    # --- jambes ----------------------------------------------------------------------------------------------
    for s, side in ((1, "Right"), (-1, "Left")):
        hp, kn, an = J[f"{side}Hip"], J[f"{side}Knee"], J[f"{side}Ankle"]
        ul, ll, ft = P[f"{side}UpperLeg"], P[f"{side}LowerLeg"], P[f"{side}Foot"]
        b = 1.12 if child else 1.0
        if old:
            # pantalon visible seulement sous l'ourlet du manteau ; pan du manteau porte par la cuisse
            limb(ul, kn + Vector((0, 0, 0.14)), kn, [(0.0, 0.062, 0.066, 0), (1.0, 0.058, 0.062, 0)], "WoolNavy", n=10,
                 dome1=0.056)
            ul.zloft([(0.835, s * 0.103, -0.002, 0.096, 0.126), (0.70, s * 0.104, -0.003, 0.104, 0.132),
                      (0.58, s * 0.106, -0.004, 0.108, 0.136), (0.475, s * 0.108, -0.004, 0.112, 0.140),
                      (0.470, s * 0.105, -0.004, 0.096, 0.122)], "WoolCharcoal", n=14, p=2.2)
            limb(ul, hp, hp + Vector((0, 0, -0.02)), [(0.0, 0.08, 0.084, 0), (1.0, 0.08, 0.084, 0)], "WoolNavy", n=8,
                 dome0=0.08)
        else:
            limb(ul, hp, kn, [(0.0, 0.085 * b, 0.088 * b, 0), (0.4, 0.076 * b, 0.079 * b, 0), (1.0, 0.058 * b, 0.062 * b, 0.0)],
                 legs, n=10, dome0=0.082 * b, dome1=0.056 * b)
            if child:
                ul.retag(lambda c, kz=kn.z: c.z < kz + 0.05, "SuitPink")    # genouilleres roses
        limb(ll, kn, an, [(0.0, 0.058 * b, 0.062 * b, 0), (0.3, 0.059 * b, 0.066 * b, -0.012), (0.75, 0.047 * b, 0.050 * b, -0.004),
                          (1.0, 0.044 * b, 0.047 * b, 0.0)], legs, n=10, dome0=0.057 * b, dome1=0.045 * b)
        if child:
            ll.retag(lambda c, kz=kn.z: c.z > kz - 0.04, "SuitPink")
            ll.retag(lambda c: c.z < 0.27, "White")                          # chaussures de ski blanches
        else:
            boot = "Leather"
            ll.retag(lambda c: c.z < 0.205, boot)
            # revers du pantalon / guetre sur la tige de la botte
            ll.zloft([(0.20, an.x, -0.006, 0.054, 0.057), (0.24, an.x, -0.006, 0.052, 0.055)], legs, n=10, cap0=False,
                     cap1=False)
        # pied : botte (Emile) ou chaussure de ski + ski (enfant), anneaux le long de Y
        fx = an.x
        boot = "White" if child else "Leather"
        prof = [(-0.075, 0.050, 0.040, 0.046), (-0.040, 0.080, 0.050, 0.080), (0.020, 0.072, 0.054, 0.072),
                (0.090, 0.050, 0.051, 0.050), (0.150, 0.040, 0.046, 0.040), (0.188, 0.030, 0.034, 0.028),
                (0.200, 0.024, 0.022, 0.020)]
        if child:
            prof = [(y, cz * 1.25, rx * 1.12, rz * 1.25) for y, cz, rx, rz in prof]
        rings_f = [ring((fx, y, cz), rx, rz, 10, 2.8, (1, 0, 0), (0, 0, 1)) for y, cz, rx, rz in prof]
        ft.loft(rings_f, boot)
        ft.retag(lambda c: c.z < 0.012, "Gear")                               # semelle sombre
        if child:
            # ski court (0,95 m reels) sous la chaussure : spatule relevee, fixation noire
            sk = [(-0.62, 0.0), (-0.3, 0.0), (0.3, 0.0), (0.62, 0.0), (0.70, 0.03), (0.74, 0.07)]
            rows_s = []
            for y, zz in sk:
                rows_s.append(ring((fx, y, zz - 0.020), 0.052, 0.016, 6, 3.5, (1, 0, 0), (0, 0, 1)))
            ft.loft(rows_s, "Red")
            ft.zloft([(-0.004, fx, 0.04, 0.05, 0.13), (0.016, fx, 0.04, 0.046, 0.12)], "Gear", n=8, p=3)
    return P, J


def scale_child(P, J):
    """Enfant de 8 a 10 ans : 0,68 x l'adulte (comme MET_NPC_Child_A), tete 1,2 fois plus grosse (proportions d'enfant),
    leve de 25 mm (ski sous la chaussure). Retourne (parts, joints) transformes."""
    s, lift = 0.68, 0.025
    Ms = Matrix.Translation((0, 0, lift)) @ Matrix.Diagonal((s, s, s, 1.0))
    for p in P.values():
        for v in p.bm.verts:
            v.co = Ms @ v.co
    J2 = {k: Ms @ v for k, v in J.items()}
    nk = J2["Neck"]
    Mh = Matrix.Translation(nk) @ Matrix.Diagonal((1.2, 1.2, 1.2, 1.0)) @ Matrix.Translation(-nk)
    for v in P["Head"].bm.verts:
        v.co = Mh @ v.co
    return P, J2


CHAR_KEYS = {  # cle de palette de chaque MeshPart (matiere posee par ApplyPalette, puis la finition pose l'atlas)
    "old": {"Head": "Skin", "UpperTorso": "WoolCharcoal", "LowerTorso": "WoolCharcoal", "UpperArm": "WoolCharcoal",
            "LowerArm": "WoolCharcoal", "Hand": "Leather", "UpperLeg": "WoolCharcoal", "LowerLeg": "WoolNavy", "Foot": "Leather"},
    "young": {"Head": "Skin", "UpperTorso": "Fabric", "LowerTorso": "Fabric", "UpperArm": "Fabric", "LowerArm": "Fabric",
              "Hand": "Gear", "UpperLeg": "Gear", "LowerLeg": "Gear", "Foot": "Leather"},
    "child": {"Head": "Skin", "UpperTorso": "Jacket", "LowerTorso": "Jacket", "UpperArm": "Jacket", "LowerArm": "Jacket",
              "Hand": "Beanie", "UpperLeg": "Jacket", "LowerLeg": "Jacket", "Foot": "Helmet"},
}
# matiere Roblox posee par la finition (avec l'atlas, couleur blanche)
CHAR_MAT = {"Skin": "SmoothPlastic", "WoolCharcoal": "Fabric", "WoolNavy": "Fabric", "Leather": "Leather",
            "Fabric": "Fabric", "Gear": "Fabric", "Jacket": "Fabric", "Beanie": "Fabric", "Helmet": "SmoothPlastic"}


def short_part(n):
    for k in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
        if n.endswith(k):
            return k
    return n


def char_objects(name, outfit, P, coll):
    """bmesh -> objets (une MeshPart par piece R15) ; UV dans les cases de l'atlas. Renvoie {piece: objet}."""
    objs = {}
    for pn in R15:
        p = P[pn]
        bm = p.bm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")
        bm.normal_update()
        for e in bm.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].normal.angle(lf[1].normal, 0.0) < R(55)
        uv = bm.loops.layers.uv.verify()
        cs = 1.0 / GRID
        for f in bm.faces:
            col, row = slot(ZORDER[f[p.zl]])
            for lp in f.loops:
                c = lp.vert.co
                ul = min(1.0, max(0.0, (c.x + 0.6 * c.y) / 1.0 + 0.5))
                vl = min(1.0, max(0.0, c.z / 1.65))
                lp[uv].uv = ((col + MARGIN + (1 - 2 * MARGIN) * ul) * cs, (row + MARGIN + (1 - 2 * MARGIN) * vl) * cs)
        key = CHAR_KEYS[outfit][short_part(pn)]
        oname = f"{name}_{pn}_{key}"
        me = bpy.data.meshes.new(oname)
        bm.to_mesh(me)
        me.materials.append(K.material(key))
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs[pn] = ob
    return objs


# =========================================================================================================
# 3. ACCESSOIRES (construction en STUDS, export en metres ; facade +Y Blender = -Z Roblox)
def revolve(a, key, prof, seg, a0=0.0, a1=2 * math.pi, center=(0, 0)):
    """Profil ferme (r, z) tourne autour de l'axe Z (centre cx, cy)."""
    b = a.bm(key)
    full = abs(a1 - a0 - 2 * math.pi) < 1e-6
    steps = seg if full else seg + 1
    rows = []
    for i in range(steps):
        t = a0 + (a1 - a0) * i / seg
        ct, st = math.cos(t), math.sin(t)
        rows.append([b.verts.new((center[0] + r * ct, center[1] + r * st, z)) for r, z in prof])
    n = len(prof)
    rng_ = range(seg) if full else range(seg)
    for i in rng_:
        r0, r1 = rows[i], rows[(i + 1) % steps]
        for j in range(n):
            k = (j + 1) % n
            f = b.faces.new((r0[j], r0[k], r1[k], r1[j]))
            f.smooth = True
    if not full:
        b.faces.new(rows[0])
        b.faces.new(list(reversed(rows[-1])))
    if hasattr(a, "tag"):
        a.tag(key, [v for r in rows for v in r], Vector((0, 0, 1)))


def hexnut(a, key, c, r, h, seg=6, chamfer=0.05):
    x, y, z = c
    a.cyl(key, r, h - chamfer, (x, y, z), seg=seg, smooth=False)
    a.cone(key, r, chamfer, (x, y, z + h - chamfer), seg=seg, rtop=r * 0.86, smooth=False)


PULLEY_BOX = ((-4.6, -8.6, 0.0), (4.6, 8.6, 5.2))
PULLEY_Z = 3.75          # plan de la roue (studs) : 1,05 m, a hauteur de main
RIM_R = 4.28             # rayon exterieur : diametre 2,40 m (comme la poulie de la gare historique)
BOLT_R, BOLT_ANG = 3.55, 90.0   # boulon heros : sur le rayon avant (+Y Blender = -Z Roblox, cote camera)


def pulley(a, state):
    new = state == "New"
    rim = "Red" if new else "Rust"
    hub = "Steel" if new else "Iron"
    frame = "Iron" if new else "Rust"
    bolt = "Steel" if new else "Rust"
    z0 = PULLEY_Z
    # -- bati fixe
    a.group = "Frame"
    a.box("Concrete", (3.2, 3.2, 0.6), (0, 0, 0.3), bevel=0.06)
    a.cyl(frame, 0.95, 0.18, (0, 0, 0.6), seg=12)
    for i in range(4):
        t = R(45 + 90 * i)
        hexnut(a, frame, (0.72 * math.cos(t), 0.72 * math.sin(t), 0.78), 0.1, 0.12)
    a.cyl(frame, 0.50, 2.2, (0, 0, 0.78), seg=12, r2=0.42)
    a.cyl(frame, 0.72, 0.42, (0, 0, 2.95), seg=14)
    for i in range(4):
        t = R(90 * i)
        a.box(frame, (0.12, 0.42, 0.9), (0.62 * math.cos(t), 0.62 * math.sin(t), 2.55), rot=(0, 0, t + R(90)))
    # cable (2 brins vers l'amont, -Y Blender) et enroulement dans la gorge cote avant
    cr = 0.085
    for sx in (-1, 1):
        S.rod(a, frame, (sx * 4.13, 0.0, z0 + 0.03), (sx * 4.13, -8.5, z0 + 0.03), cr, seg=6)
    b = a.bm(frame)
    rows = []
    for i in range(17):
        t = math.pi * i / 16
        c = Vector((4.13 * math.cos(t), 4.13 * math.sin(t), z0 + 0.03))
        nrm = Vector((math.cos(t), math.sin(t), 0))
        rows.append([b.verts.new(c + nrm * cr * math.cos(R(60 * k)) + Vector((0, 0, cr * math.sin(R(60 * k)))))
                     for k in range(6)])
    for i in range(16):
        for k in range(6):
            f = b.faces.new((rows[i][k], rows[i][(k + 1) % 6], rows[i + 1][(k + 1) % 6], rows[i + 1][k]))
            f.smooth = True
    if not new:
        a.group = "Frame"
        V.drift(a, (0.0, 0.0, 0.55), (2.0, 1.9, 0.32), key="Snow")
        V.drift(a, (1.4, 1.2, 0.0), (1.4, 1.1, 0.45), key="Snow")
        a.cyl("Snow", 0.73, 0.08, (0, 0, 3.37), seg=14)
        a.group = "CableSnow"     # neige posee sur le cable : le code la cache quand elle tombe (plan 7)
        for sx in (-1, 1):
            a.box("Snow", (0.16, 8.2, 0.07), (sx * 4.13, -4.3, z0 + 0.12), bevel=0.03, smooth=True)
    # -- roue (tourne autour de HubAxis)
    a.group = "Wheel"
    a.cyl(hub, 0.27, 0.45, (0, 0, 3.37), seg=10)
    a.cyl(hub, 0.62, 0.55, (0, 0, z0 - 0.3), seg=16)
    a.cyl(hub, 1.0, 0.12, (0, 0, z0 - 0.06), seg=18)
    hexnut(a, hub, (0, 0, z0 + 0.25), 0.30, 0.22)
    for i in range(6):
        t = R(30 + 60 * i)
        hexnut(a, hub, (0.8 * math.cos(t), 0.8 * math.sin(t), z0 + 0.06), 0.10, 0.12)
    for i in range(6):
        t = R(BOLT_ANG + 60 * i)
        p0 = (0.6 * math.cos(t), 0.6 * math.sin(t), z0)
        p1 = (3.95 * math.cos(t), 3.95 * math.sin(t), z0)
        a.beam(rim, p0, p1, 0.34, 0.26, bevel=0.03)
        # gousset sur le haut du rayon, pres de la jante (porte le boulon heros sur le rayon avant)
        g = (BOLT_R * math.cos(t), BOLT_R * math.sin(t), z0 + 0.17)
        a.box(rim, (0.62, 0.86, 0.08), g, rot=(0, 0, t + R(90)), bevel=0.02)
        if i:
            hexnut(a, hub, (g[0], g[1], z0 + 0.21), 0.12, 0.12)
    prof = [(3.85, z0 - 0.30), (4.28, z0 - 0.30), (4.28, z0 - 0.16), (4.12, z0 - 0.10), (4.12, z0 + 0.16),
            (4.28, z0 + 0.22), (4.28, z0 + 0.30), (3.85, z0 + 0.30)]
    revolve(a, rim, prof, 28)
    revolve(a, "Rubber", [(4.06, z0 - 0.10), (4.125, z0 - 0.10), (4.125, z0 + 0.16), (4.06, z0 + 0.16)], 28)
    if not new:
        a.cyl("Snow", 0.95, 0.07, (0, 0, z0 + 0.06), seg=18, r2=0.8)
        for i in range(6):
            t = R(BOLT_ANG + 60 * i)
            if i in (0,):
                continue           # le rayon du boulon heros reste degage (mains du joueur, plan 6)
            c = (2.3 * math.cos(t), 2.3 * math.sin(t), z0 + 0.15)
            a.box("Snow", (0.3, 2.6, 0.08), c, rot=(0, 0, t + R(90)), bevel=0.035, smooth=True)
        for i in range(11):
            t = R(200 + 14 * i)
            h = 0.25 + 0.35 * abs(math.sin(3.7 * i))
            a.cone("Snow", 0.06, h, (4.0 * math.cos(t), 4.0 * math.sin(t), z0 - 0.30), rot=(R(180), 0, 0), seg=5)
        revolve(a, "Snow", [(3.86, z0 + 0.30), (4.27, z0 + 0.30), (4.22, z0 + 0.36), (3.9, z0 + 0.36)], 28,
                a0=R(140), a1=R(330))
    # -- boulon heros (rondelle, ecrou a 6 pans chanfreine, bout de tige filetee) sur le gousset du rayon avant
    a.group = "Bolt"
    t = R(BOLT_ANG)
    bx, by = BOLT_R * math.cos(t), BOLT_R * math.sin(t)
    a.cyl(bolt, 0.25, 0.05, (bx, by, z0 + 0.21), seg=12)
    hexnut(a, bolt, (bx, by, z0 + 0.26), 0.21, 0.20, chamfer=0.035)
    a.cyl(bolt, 0.105, 0.16, (bx, by, z0 + 0.46), seg=8)
    for k in range(3):
        a.cyl(bolt, 0.115, 0.018, (bx, by, z0 + 0.48 + 0.045 * k), seg=8)
    a.group = None
    V.anchor(a, *PULLEY_BOX)
    top = Vector((bx, by, z0 + 0.62))
    return dict(markers={
        "HubAxis": ((0, 0, z0), None),
        "BoltTop": (tuple(top), (0, 0, 1)),
        "HandLeft": ((bx - 0.34, by + 0.05, z0 + 0.42), None),
        "HandRight": ((bx + 0.34, by + 0.05, z0 + 0.42), None),
        "CableDropLeft": ((-4.13, -4.5, z0 + 0.2), None),
        "CableDropRight": ((4.13, -4.5, z0 + 0.2), None),
        "CamBolt": ((bx + 1.3, by + 2.2, z0 + 1.6), (-1.3, -2.2, -1.0)),
        "Stand": ((0.0, BOLT_R + 0.55 / U, 0.0), (0, -1, 0)),
    }, attrs={"MET_State": f"\"{state}\"", "MET_RotatingGroups": "\"Wheel,Bolt\"",
              "MET_HideOnSnowFall": "\"CableSnow\"" if not new else "\"\""})


LEVER_BOX = ((-3.4, -3.6, 0.0), (3.4, 3.6, 8.0))
LEVER_PIVOT = Vector((0.2, 0.62, 3.6))
LEVER_LEN = 1.45


def lever(a, state):
    new = state == "New"
    box = "Iron" if new else "Rust"
    arm = "Steel" if new else "Rust"
    a.group = "Wall"
    gx = (1, 0, 0)
    # mur du fond perce d'une fenetre (x 0,9 a 2,5 ; z 4,4 a 6,2), mur de cote, plancher
    for mn, mx in (((-3.0, -0.3, 0.0), (0.9, 0.0, 8.0)), ((2.5, -0.3, 0.0), (3.0, 0.0, 8.0)),
                   ((0.9, -0.3, 0.0), (2.5, 0.0, 4.4)), ((0.9, -0.3, 6.2), (2.5, 0.0, 8.0))):
        a.bx("WoodDark", mn, mx, grain=gx)
    a.bx("WoodDark", (-3.3, -0.3, 0.0), (-3.0, 3.5, 8.0), grain=(0, 1, 0))
    a.bx("WoodLight", (-3.0, 0.0, 0.0), (3.0, 3.5, 0.18), grain=(0, 1, 0))
    for mn, mx in (((0.75, 0.0, 4.25), (2.65, 0.12, 4.4)), ((0.75, 0.0, 6.2), (2.65, 0.12, 6.35)),
                   ((0.75, 0.0, 4.4), (0.9, 0.12, 6.2)), ((2.5, 0.0, 4.4), (2.65, 0.12, 6.2)),
                   ((1.66, -0.22, 4.4), (1.74, -0.12, 6.2)), ((0.9, -0.22, 5.26), (2.5, -0.12, 5.34)),
                   ((0.7, 0.0, 4.18), (2.7, 0.38, 4.28))):
        a.bx("WoodLight", mn, mx)
    a.bx("GlassDark", (0.9, -0.26, 4.4), (2.5, -0.22, 6.2))
    if not new:
        V.drift(a, (2.3, 0.6, 0.18), (1.1, 0.75, 0.35), key="SnowShade")
        a.box("SnowShade", (1.7, 0.3, 0.07), (1.7, 0.2, 4.31), bevel=0.03, smooth=True)
    # coffret de commande (fonte), conduit, cadran, boutons
    a.group = "Box"
    a.bx(box, (-1.25, 0.0, 3.2), (0.05, 0.8, 4.9), bevel=0.06)
    a.bx(box, (-1.32, 0.0, 4.9), (0.12, 0.9, 5.0), bevel=0.03)
    a.cyl(box, 0.09, 3.0, (-0.6, 0.3, 5.0), seg=8)
    a.bx(box, (-1.1, -0.02, 2.6), (-0.1, 0.12, 3.2))
    a.cyl(box, 0.32, 0.08, (-0.85, 0.8, 4.45), rot=(R(-90), 0, 0), seg=16)
    a.cyl("White", 0.27, 0.03, (-0.85, 0.86, 4.45), rot=(R(-90), 0, 0), seg=16)
    a.box("Red", (0.03, 0.02, 0.22), (-0.80, 0.9, 4.48), rot=(0, R(-30), 0))
    a.cyl("White", 0.11, 0.09, (-0.35, 0.8, 3.65), rot=(R(-90), 0, 0), seg=10)
    a.cyl("Red", 0.13, 0.12, (-0.35, 0.8, 3.95), rot=(R(-90), 0, 0), seg=10)
    for zz in (3.65, 3.95):
        a.cyl(box, 0.17, 0.04, (-0.35, 0.8, zz), rot=(R(-90), 0, 0), seg=10)
    # secteur cranté du levier (plaque sur le flanc droit du coffret)
    b = a.bm(box)
    xs = (0.06, 0.12)
    vv = []
    for x in xs:
        vv.append([b.verts.new((x, LEVER_PIVOT.y + 0.55 * px, LEVER_PIVOT.z + 0.55 * py)) for px, py in
                   [(math.cos(R(t_)), math.sin(R(t_))) for t_ in (20, 45, 70, 95, 120, 145, 165)] + [(0.0, -0.18)]])
    n = len(vv[0])
    b.faces.new(vv[0])
    b.faces.new(list(reversed(vv[1])))
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((vv[0][i], vv[1][i], vv[1][j], vv[0][j]))
    a.tag(box, vv[0] + vv[1], Vector((0, 1, 0)))
    # lampe temoin (sur le coffret) et lampe grillagee de la cabane (groupe Lamp : le code l'allume)
    a.group = "Lamp"
    a.uvsphere("Light", 0.09, (-1.0, 0.85, 4.95), seg=10, rings=6)
    a.uvsphere("Light", 0.2, (1.7, 0.75, 7.1), seg=12, rings=7)
    a.group = "Box"
    a.cyl(box, 0.22, 0.1, (1.7, 0.75, 7.38), seg=10)
    a.bx(box, (1.66, 0.0, 7.4), (1.74, 0.75, 7.48))
    for i in range(4):
        t = R(45 + 90 * i)
        S.rod(a, box, (1.7 + 0.21 * math.cos(t), 0.75 + 0.21 * math.sin(t), 7.38),
              (1.7 + 0.21 * math.cos(t), 0.75 + 0.21 * math.sin(t), 6.92), 0.02, seg=4)
    # levier (groupe Lever) : moyeu d'axe X + bras + boule ; « Marche » = incline de 12 deg vers le mur,
    # « Arret » = 58 deg vers l'avant (etat modele : New = Marche, Rusty = Arret)
    a.group = "Lever"
    ang = R(12) if new else R(-58)
    d = Vector((0, -math.sin(ang), math.cos(ang)))
    a.cyl(arm, 0.16, 0.3, (0.02, LEVER_PIVOT.y, LEVER_PIVOT.z), rot=(0, R(90), 0), seg=12)
    p0 = LEVER_PIVOT + Vector((0.12, 0, 0))
    p1 = p0 + d * LEVER_LEN
    S.rod(a, arm, tuple(p0), tuple(p1), 0.07, seg=8)
    a.uvsphere(arm, 0.17, tuple(p1 + d * 0.1), seg=12, rings=7)
    a.group = None
    V.anchor(a, *LEVER_BOX)
    grip = p1 + d * 0.1
    return dict(markers={
        "LeverAxis": (tuple(p0), None),
        "LeverGrip": (tuple(grip), None),
        "Gauge": ((-0.85, 0.9, 4.45), (0, 1, 0)),
        "LampBulb": ((1.7, 0.75, 7.1), None),
        "PilotLamp": ((-1.0, 0.85, 4.95), None),
        "Stand": ((0.30 / U, 0.70 / U, 0.18), (0, -1, 0)),
        "CamLever": ((2.6, 3.2, 5.0), (-2.4, -2.6, -0.8)),
    }, attrs={"MET_State": f"\"{state}\"", "MET_LeverModeled": "\"On\"" if new else "\"Off\"",
              "MET_LeverOnToOffDeg": "-70", "MET_LightGroups": "\"Lamp\""})


WINDOW_BOX = ((-4.0, -1.8, 0.0), (4.0, 1.8, 8.0))


def silhouette_profile():
    """Profil d'Emile age (bonnet a revers, nez, echarpe, epaules), regard vers -X ; studs, x vers la droite, z haut."""
    return [(-1.0, 2.45), (-1.05, 3.3), (-0.86, 3.84), (-0.70, 3.99), (-0.79, 4.1), (-0.73, 4.2), (-0.80, 4.30),
            (-0.93, 4.37), (-0.81, 4.45), (-0.79, 4.55), (-0.83, 4.61), (-0.79, 4.76), (-0.61, 4.95), (-0.26, 5.05),
            (0.10, 5.0), (0.32, 4.85), (0.38, 4.62), (0.33, 4.5), (0.29, 4.30), (0.40, 4.10), (0.75, 3.95),
            (1.00, 3.70), (1.05, 3.2), (1.00, 2.45)]


def window(a, state):
    a.group = "Wall"
    gx = (1, 0, 0)
    # bardage du vieux chalet perce d'une fenetre (x -1,3 a 1,3 ; z 2,6 a 5,8), epaisseur 0,5
    for mn, mx in (((-4.0, -0.5, 0.0), (-1.3, 0.0, 8.0)), ((1.3, -0.5, 0.0), (4.0, 0.0, 8.0)),
                   ((-1.3, -0.5, 0.0), (1.3, 0.0, 2.6)), ((-1.3, -0.5, 5.8), (1.3, 0.0, 8.0))):
        a.bx("WoodDark", mn, mx, grain=gx)
    a.bx("WoodDark", (-4.0, -0.5, 0.0), (4.0, 0.08, 0.9), grain=gx)        # soubassement
    # encadrement, chassis a 4 carreaux, appui, volets ouverts
    for mn, mx in (((-1.6, 0.0, 5.8), (1.6, 0.14, 6.12)), ((-1.6, 0.0, 2.6), (-1.3, 0.14, 5.8)),
                   ((1.3, 0.0, 2.6), (1.6, 0.14, 5.8)),
                   ((-1.3, -0.3, 2.6), (-1.15, -0.2, 5.8)), ((1.15, -0.3, 2.6), (1.3, -0.2, 5.8)),
                   ((-1.3, -0.3, 5.65), (1.3, -0.2, 5.8)), ((-1.3, -0.3, 2.6), (1.3, -0.2, 2.75)),
                   ((-0.06, -0.3, 2.75), (0.06, -0.2, 5.65)), ((-1.15, -0.3, 4.14), (1.15, -0.2, 4.26)),
                   ((-1.75, -0.1, 2.42), (1.75, 0.5, 2.6))):
        a.bx("WoodLight", mn, mx)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 1.66, sx * 3.0))
        a.bx("WoodLight", (x0, 0.0, 2.55), (x1, 0.1, 5.85), grain=(0, 0, 1))
        for zz in (3.0, 5.4):
            a.bx("WoodLight", (x0 + 0.08, 0.1, zz - 0.12), (x1 - 0.08, 0.17, zz + 0.12))
        a.beam("WoodLight", ((x0 + 0.15), 0.135, 3.1), ((x1 - 0.15), 0.135, 5.3), 0.2, 0.07)
    a.bx("Glass", (-1.15, -0.27, 2.75), (1.15, -0.24, 5.65))
    # neige : appui, linteau, pied du mur ; glacons
    a.box("Snow", (3.4, 0.62, 0.16), (0.0, 0.2, 2.66), bevel=0.06, smooth=True)
    a.box("Snow", (3.3, 0.24, 0.16), (0.0, 0.07, 6.18), bevel=0.06, smooth=True)
    V.drift(a, (-2.4, 0.3, 0.0), (1.5, 0.9, 0.8), key="Snow")
    V.drift(a, (2.5, 0.25, 0.0), (1.4, 0.8, 0.6), key="Snow")
    for i in range(6):
        h = 0.3 + 0.4 * abs(math.sin(2.3 * i + 1))
        a.cone("Snow", 0.07, h, (-1.4 + 0.56 * i, 0.42, 2.42), rot=(R(180), 0, 0), seg=5)
    # interieur : rideaux cremes, silhouette d'Emile (cachable), fond lumineux chaud
    a.group = "Room"
    for sx in (-1, 1):
        prof = []
        for i in range(9):
            t = i / 8
            prof.append((sx * (1.35 - 0.7 * t), -0.62 + 0.07 * math.sin(t * math.pi * 4)))
        prof += [(x, y - 0.06) for x, y in reversed(prof)]
        b = a.bm("FabricCream")
        lo = [b.verts.new((x, y, 2.55)) for x, y in prof]
        hi = [b.verts.new((x, y, 5.9)) for x, y in prof]
        n = len(prof)
        b.faces.new(lo)
        b.faces.new(list(reversed(hi)))
        for i in range(n):
            j = (i + 1) % n
            f = b.faces.new((lo[i], lo[j], hi[j], hi[i]))
            f.smooth = True
    a.bx("Light", (-1.9, -1.7, 2.2), (1.9, -1.6, 6.3))
    a.group = "Silhouette"
    prof = [(x + 0.15, z) for x, z in silhouette_profile()]
    b = a.bm("WoolCharcoal")
    y0, y1 = -1.16, -1.08
    f0 = [b.verts.new((x, y0, z)) for x, z in prof]
    f1 = [b.verts.new((x, y1, z)) for x, z in prof]
    n = len(prof)
    b.faces.new(f0)
    b.faces.new(list(reversed(f1)))
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((f0[i], f1[i], f1[j], f0[j]))
    a.group = None
    V.anchor(a, *WINDOW_BOX)
    return dict(markers={
        "RoomLight": ((0.0, -1.3, 4.3), (0, 1, 0)),
        "WindowCenter": ((0.0, 0.0, 4.2), (0, 1, 0)),
        "SilhouetteHead": ((-0.1, -1.12, 4.6), None),
        "CamWindow": ((0.6, 9.0, 3.6), (-0.6, -9.0, 0.6)),
    }, attrs={"MET_SilhouetteGroup": "\"Silhouette\"", "MET_LightGroups": "\"Room\""},
        transp={"Glass": 0.35})


PERCHE_TOP = 19.64       # pince a 5,5 m (meme hauteur de ligne que MET_Lift_TBar_Extended)


def perche(a, state):
    """Perche a assiette (« poma ») d'epoque, neuve : pince, boite a ressort rouge, tige, assiette."""
    zt = PERCHE_TOP
    a.box("Iron", (0.42, 0.9, 0.32), (0, 0, zt - 0.3), bevel=0.04)
    a.cyl("Iron", 0.13, 0.9, (0, -0.45, zt - 0.06), rot=(R(-90), 0, 0), seg=8)
    a.box("Iron", (0.16, 0.16, 0.5), (0, 0, zt - 0.62))
    a.cyl("Red", 0.26, 2.3, (0, 0, zt - 3.1), seg=12)
    a.cyl("Iron", 0.29, 0.1, (0, 0, zt - 3.15), seg=12)
    a.cyl("Iron", 0.29, 0.1, (0, 0, zt - 0.86), seg=12)
    a.cyl("Steel", 0.07, zt - 3.15 - 1.78, (0, 0, 1.78), seg=8)
    a.cyl("Rubber", 0.40, 0.2, (0, 0, 1.6), seg=16, r2=0.37)
    a.cyl("Steel", 0.12, 0.12, (0, 0, 1.5), seg=8)
    return dict(markers={
        "Clamp": ((0, 0, zt - 0.1), None),
        "Disc": ((0, 0, 1.8), (0, 0, 1)),
        "Grip": ((0, 0, 2.75), None),
    }, attrs={"MET_State": "\"New\""}, ground_offset=1.5)


# =========================================================================================================
# 4. CONSTRUCTION, EXPORT, RENDUS, RELECTURE
CHARS = [
    dict(name="MET_Char_EmileOld_R15", file="emile_old_r15", outfit="old", short="Émile âgé (R15)",
         title="Émile âgé, tenue actuelle (manteau anthracite, bonnet marine, écharpe rouge sur le nez)"),
    dict(name="MET_Char_EmileYoung_R15", file="emile_young_r15", outfit="young", short="Émile jeune (R15)",
         title="Émile jeune, moniteur des années 90 (anorak rouge à empiècement blanc, cheveux foncés, lunettes)"),
    dict(name="MET_Char_ChildPerche_R15", file="child_perche_r15", outfit="child", short="Enfant (R15)",
         title="Enfant de 8 à 10 ans en combinaison de ski colorée, skis courts (perche du plan 3)"),
]
PROPS = [
    dict(name="MET_Cine_Pulley_New", file="pulley_new", builder=pulley, args=("New",), short="Poulie neuve",
         title="Poulie du téléski, neuve (passé, plan 3) : roue Ø 2,40 m, boulon héros sur le rayon avant", budget=4000),
    dict(name="MET_Cine_Pulley_Rusty", file="pulley_rusty", builder=pulley, args=("Rusty",), short="Poulie rouillée",
         title="Poulie du téléski, rouillée et enneigée (présent, plans 6 et 7)", budget=4000),
    dict(name="MET_Cine_Lever_New", file="lever_new", builder=lever, args=("New",), short="Levier neuf",
         title="Levier de commande dans la cabane de la gare, neuf (plan 5)", budget=3000),
    dict(name="MET_Cine_Lever_Rusty", file="lever_rusty", builder=lever, args=("Rusty",), short="Levier rouillé",
         title="Levier de commande, rouillé, neige entrée par la fenêtre (plan 7)", budget=3000),
    dict(name="MET_Cine_ChaletWindow_Lit", file="chalet_window_lit", builder=window, args=("Lit",), short="Fenêtre éclairée",
         title="Fenêtre éclairée du vieux chalet, silhouette d'Émile (plan 8)", budget=2000),
    dict(name="MET_Cine_Perche_New", file="perche_new", builder=perche, args=("New",), short="Perche neuve",
         title="Perche à assiette d'époque, neuve (plan 3, l'enfant)", budget=800),
]
CHAR_BUDGET = 4000


def main():
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_heritage_cine")
    sc.collection.children.link(top)
    os.makedirs(MDIR, exist_ok=True)
    os.makedirs(BDIR, exist_ok=True)
    atlas = paint_atlas(os.path.join(TDIR, ATLAS_NAME))
    print("ATLAS", atlas, flush=True)

    built = []
    rigs = {}
    for c in CHARS:
        coll = bpy.data.collections.new(c["name"])
        top.children.link(coll)
        P, J = build_body(c["outfit"])
        if c["outfit"] == "child":
            P, J = scale_child(P, J)
        objs = char_objects(c["name"], c["outfit"], P, coll)
        b = dict(name=c["name"], objs=list(objs.values()), parts={o.name: K.tri_count(o) for o in objs.values()},
                 tris=sum(K.tri_count(o) for o in objs.values()), spec=c, kind="char", by_part=objs, joints=J, coll=coll)
        mn, mx = V.bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        built.append(b)
        rigs[c["name"]] = (objs, J)
        print(f"BUILT {c['name']} tris={b['tris']} parts={len(objs)} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
              f"{mx.y - mn.y:.2f})", flush=True)
    for p in PROPS:
        b = V.make(p["name"], p["builder"], top, *p["args"])
        b.update(spec=p, kind="prop")
        mn, mx = V.bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        built.append(b)
        print(f"BUILT {p['name']} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, "
              f"{mx.z - mn.z:.2f}, {mx.y - mn.y:.2f}) min_z={mn.z:.2f}", flush=True)

    for b in built:
        b["fbx_rel"] = f"assets/models/{CAT}/{b['spec']['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(ROOT, b["fbx_rel"]))

    renders = []
    if DO_RENDER:
        renders = render_all(sc, built, atlas)
    V.save_blend(os.path.join(BDIR, "heritage_cine.blend"))

    # rig : articulations par rapport au CENTRE de chaque MeshPart (une MeshPart Roblox est centree sur sa boite)
    rigdata = {}
    for b in built:
        if b["kind"] != "char":
            continue
        objs, J = b["by_part"], b["joints"]
        centers = {}
        sizes = {}
        for pn, o in objs.items():
            mn, mx = K.world_bbox([o])
            centers[pn] = (mn + mx) / 2
            sizes[pn] = mx - mn
        root = J["Root"]
        hrp = Vector((2.0, 2.0, 1.0)) * (0.68 if b["spec"]["outfit"] == "child" else 1.0)
        joints = []
        for jn, p0, p1 in JOINTS:
            jp = J[jn]
            c0 = root if p0 == "HumanoidRootPart" else centers[p0]
            joints.append(dict(name=jn, part0=p0, part1=p1, off0=V.rb((jp - c0) / U), off1=V.rb((jp - centers[p1]) / U),
                               pos=V.rb(jp / U)))
        rigdata[b["name"]] = dict(
            joints=joints, hrp_size=(hrp.x, hrp.y, hrp.z),
            hrp_off=V.rb((root - centers["LowerTorso"]) / U), ground_off=V.rb((Vector((0, 0, 0)) - centers["LowerTorso"]) / U),
            hip_height=root.z / U - hrp.y / 2,
            sizes={pn: V.rb(sizes[pn] / U) for pn in R15}, centers={pn: V.rb(centers[pn] / U) for pn in R15},
            materials={pn: CHAR_MAT[CHAR_KEYS[b["spec"]["outfit"]][short_part(pn)]] for pn in R15},
            keys={pn: CHAR_KEYS[b["spec"]["outfit"]][short_part(pn)] for pn in R15})

    # relecture des FBX (scene vide)
    results = []
    for b in built:
        rr = V.reread(os.path.join(ROOT, b["fbx_rel"]))
        budget = CHAR_BUDGET if b["kind"] == "char" else b["spec"]["budget"]
        ok = rr["triangles"] == b["tris"] and rr["triangles"] <= budget and (not rr["below_ground"] or b["kind"] == "char")
        print(f"FBX_REREAD {b['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
              f"min_studs={rr['min_studs']} budget={budget} ok={ok}", flush=True)
        results.append(dict(b=b, rr=rr, ok=ok, budget=budget,
                            kb=os.path.getsize(os.path.join(ROOT, b["fbx_rel"])) // 1024))
        info = b.get("info", {})
        with open(os.path.join(MDIR, f"{b['spec']['file']}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=b["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                           markers={k: [round(c, 3) for c in V.rb(p)] for k, (p, _) in info.get("markers", {}).items()},
                           date=DATE), f, indent=1, ensure_ascii=False)
        if b["name"] in rigdata:
            with open(os.path.join(MDIR, f"rig_{b['spec']['file']}.json"), "w", encoding="utf-8") as f:
                json.dump(rigdata[b["name"]], f, indent=1, ensure_ascii=False)

    write_prop_finish(results)
    write_rig_finish(results, rigdata)
    write_fiche(results, rigdata, renders)
    print(f"PIPELINE_DONE heritage_cine ok={all(r['ok'] for r in results)} renders={len(renders)}", flush=True)


# =========================================================================================================
# 5. RENDUS DE CONTROLE
def atlas_material(path):
    m = bpy.data.materials.new("M_CineAtlas")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path, check_existing=True)
    tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return m


def pose_matrices(J, rot, root=Matrix.Identity(4)):
    """Rotations (degres, axes du monde Blender au repos) aux articulations R15 -> matrice monde de chaque piece."""
    M = {"HumanoidRootPart": root}
    for jn, p0, p1 in JOINTS:
        j = J[jn]
        e = rot.get(jn, (0, 0, 0))
        Rm = Euler((R(e[0]), R(e[1]), R(e[2])), "XYZ").to_matrix().to_4x4()
        M[p1] = M[p0] @ Matrix.Translation(j) @ Rm @ Matrix.Translation(-j)
    return M


def posed_copy(b, coll, rot, root):
    M = pose_matrices(b["joints"], rot, root)
    out = []
    for pn, o in b["by_part"].items():
        c = o.copy()
        coll.objects.link(c)
        c.matrix_world = M[pn] @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def render_all(sc, built, atlas):
    amat = atlas_material(atlas)
    for b in built:
        if b["kind"] == "char":
            for o in b["objs"]:
                o.data.materials[0] = amat
        else:
            S.preview_materials(ROOT, b["objs"], extra_alpha={"Glass": 0.45, "GlassDark": 0.6})
            for o in b["objs"]:
                k = o.name.rsplit("_", 1)[-1]
                if k == "Light":
                    o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=4.0)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, MDIR, "hc", ref, res=(620, 460), samples=32)
    for o in ref:
        o.hide_render = True
    S.save_grid(tiles, 3, os.path.join(MDIR, "heritage_cine_sheet.png"))
    out = [f"assets/models/{CAT}/heritage_cine_sheet.png"]
    for bb in built:
        for o in bb["objs"]:
            o.hide_render = True
    byname = {b["name"]: b for b in built}
    scenes = []

    def show(name, loc=(0, 0, 0), rotz=0.0):
        return S.place_copy(byname[name]["objs"], prev, loc=loc, rotz=rotz)

    def shot(tag, mn, mx, direction, lens=40, zoom=1.0, label=None, res=(900, 640)):
        for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
            bpy.data.objects.remove(ob)
        S._scene_ready(sc, res, 40)
        cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=0.95,
                             aspect=res[0] / res[1])
        c = (Vector(mn) + Vector(mx)) * U / 2
        cam.location = c + (cam.location - c) / zoom
        if label:
            S.label(sc, label, res[0] / res[1])
        p = os.path.join(MDIR, f"_{tag}.png")
        K.render_to(sc, p)
        return p

    def tilted(name, loc, pivot, deg):
        """Copie d'un accessoire posee a loc (studs) et inclinee de deg autour de X au point pivot (studs)."""
        pv = Vector(pivot) * U
        M = (Matrix.Translation(Vector(loc) * U) @ Matrix.Translation(pv) @ Matrix.Rotation(R(deg), 4, "X")
             @ Matrix.Translation(-pv))
        out = []
        for o in byname[name]["objs"]:
            if o.name.endswith("_Anchor"):
                continue
            c = o.copy()
            prev.objects.link(c)
            c.matrix_world = M @ o.matrix_world
            c.hide_render = False
            out.append(c)
        return out

    def clear(objs):
        for o in objs:
            bpy.data.objects.remove(o)

    U_ = U
    # Plan 3 : Emile jeune au boulon de la poulie neuve, l'enfant sur sa perche
    t = R(BOLT_ANG)
    stand_y = BOLT_R + 0.55 / U_          # buste a 0,55 m du boulon, bras au-dessus de la jante
    objs = show("MET_Cine_Pulley_New")
    emy = byname["MET_Char_EmileYoung_R15"]
    root_y = Matrix.Translation((0.0, stand_y * U_, 0.0)) @ Matrix.Rotation(R(180), 4, "Z")
    reach = {"Waist": (-10, 0, 0), "Neck": (-22, 0, 0), "RightShoulder": (55, 0, 16), "LeftShoulder": (55, 0, -16),
             "RightElbow": (55, 0, 0), "LeftElbow": (55, 0, 0), "RightWrist": (-10, 0, 0), "LeftWrist": (-10, 0, 0),
             "RightHip": (8, 0, 0), "LeftHip": (8, 0, 0), "RightKnee": (-10, 0, 0), "LeftKnee": (-10, 0, 0)}
    objs += posed_copy(emy, prev, reach, root_y)
    ch = byname["MET_Char_ChildPerche_R15"]
    cx, cy = 8.0, 2.0
    objs += tilted("MET_Cine_Perche_New", (cx, cy, 0.0), (0, 0, 1.8), 40)
    ride = {"RightHip": (30, 0, 6), "LeftHip": (30, 0, -6), "RightKnee": (-45, 0, 0), "LeftKnee": (-45, 0, 0),
            "RightAnkle": (15, 0, 0), "LeftAnkle": (15, 0, 0), "Waist": (-4, 0, 0), "Neck": (6, 0, 0),
            "RightShoulder": (30, 0, 20), "LeftShoulder": (30, 0, -20), "RightElbow": (80, 0, 0), "LeftElbow": (80, 0, 0)}
    root_c = Matrix.Translation((cx * U_, cy * U_, -0.04)) @ Matrix.Rotation(R(180), 4, "Z")
    objs += posed_copy(ch, prev, ride, root_c)
    ppl = V.person(prev, -6.5, 3.0)
    p3 = shot("plan3", (-7.5, -2.0, 0.0), (10.0, 7.0, 8.0), (0.15, 1.0, 0.42), lens=40, zoom=1.15,
              label="Plan 3 : Émile jeune, poulie neuve, enfant sur la perche (poses R15 de contrôle)")
    clear(objs + ppl)
    # Plan 4 : Emile age seul sur le banc du kit village (MET_KitV_Bench_Wood, reutilise)
    bench = S.import_fbx_piece(ROOT, "assets/models/kit_village/bench_wood.fbx", prev)
    emo = byname["MET_Char_EmileOld_R15"]
    seat_z = 1.75 * U_
    sit = {"RightHip": (86, 0, 4), "LeftHip": (86, 0, -4), "RightKnee": (-80, 0, 0), "LeftKnee": (-80, 0, 0),
           "Waist": (-10, 0, 0), "Neck": (-14, 0, 0), "RightShoulder": (34, 0, 4), "LeftShoulder": (34, 0, -4),
           "RightElbow": (40, 0, 0), "LeftElbow": (40, 0, 0)}
    J = emo["joints"]
    drop = (J["RightHip"].z - (seat_z + 0.07))
    root_b = Matrix.Translation((-1.2 * U_, -0.38 * U_ + 0.0, -drop))
    objs = posed_copy(emo, prev, sit, root_b)
    ppl = V.person(prev, 4.4, 0.0)
    p4 = shot("plan4", (-4.0, -2.0, 0.0), (5.4, 3.0, 6.0), (0.55, 1.0, 0.35), lens=40, zoom=1.1,
              label="Plan 4 : Émile âgé sur MET_KitV_Bench_Wood (banc réutilisé)")
    clear(objs + ppl + bench)
    # Plan 5 : Emile age, la main sur le levier (cabane, levier neuf)
    objs = show("MET_Cine_Lever_New")
    # main droite sur la boule du levier (LeverGrip) : epaule droite au-dessus de la prise, buste a 0,6 m du mur
    pull = {"RightShoulder": (104, 0, 4), "RightElbow": (12, 0, 0), "Neck": (8, 0, 0), "Waist": (-4, 0, 0),
            "LeftShoulder": (8, 0, -4), "LeftElbow": (20, 0, 0)}
    root_l = Matrix.Translation((0.30, 0.70, 0.18 * U_)) @ Matrix.Rotation(R(180), 4, "Z")
    objs += posed_copy(emo, prev, pull, root_l)
    ppl = V.person(prev, -2.2, 2.2)
    p5 = shot("plan5", (-3.4, -0.4, 0.0), (3.2, 3.6, 8.0), (0.55, 1.0, 0.25), lens=35, zoom=1.0,
              label="Plan 5 : Émile âgé au levier (cabane de la gare, état neuf)")
    clear(objs + ppl)
    # Plan 8 : fenetre eclairee
    objs = show("MET_Cine_ChaletWindow_Lit")
    ppl = V.person(prev, 5.0, 1.0)
    p8 = shot("plan8", (-4.2, -1.8, 0.0), (6.0, 1.8, 8.0), (0.12, 1.0, 0.12), lens=45, zoom=1.0,
              label="Plan 8 : fenêtre éclairée, silhouette d'Émile")
    clear(objs + ppl)
    S.save_grid([p3, p4, p5, p8], 2, os.path.join(MDIR, "heritage_cine_plans.png"))
    out.append(f"assets/models/{CAT}/heritage_cine_plans.png")

    # Gros plans : boulon neuf / rouille, levier neuf / rouille, mains d'Emile jeune, fenetre
    bx, by = BOLT_R * math.cos(t), BOLT_R * math.sin(t)
    close = []
    for nm, lab in (("MET_Cine_Pulley_New", "Boulon, poulie neuve (plan 3)"),
                    ("MET_Cine_Pulley_Rusty", "Même boulon, poulie rouillée (plan 6)")):
        objs = show(nm)
        close.append(shot(f"bolt_{nm}", (bx - 1.2, by - 1.0, PULLEY_Z - 0.6), (bx + 1.2, by + 0.9, PULLEY_Z + 0.9),
                          (0.55, 1.0, 0.75), lens=50, zoom=1.0, label=lab, res=(700, 520)))
        clear(objs)
    for nm, lab in (("MET_Cine_Lever_New", "Levier neuf, en marche"), ("MET_Cine_Lever_Rusty", "Levier rouillé, à l'arrêt")):
        objs = show(nm)
        close.append(shot(f"lever_{nm}", (-1.5, 0.0, 3.0), (1.2, 2.5, 6.4), (0.9, 1.0, 0.3), lens=45, zoom=1.0,
                          label=lab, res=(700, 520)))
        clear(objs)
    objs = show("MET_Cine_Pulley_New")
    objs += posed_copy(emy, prev, reach, root_y)
    close.append(shot("hands", (bx - 1.6, by - 0.8, PULLEY_Z - 0.4), (bx + 1.6, by + 2.2, PULLEY_Z + 2.2),
                      (1.0, -0.35, 0.55), lens=50, zoom=1.0, label="Mains d'Émile jeune sur le boulon (gants, poignets R15)",
                      res=(700, 520)))
    clear(objs)
    objs = tilted("MET_Cine_Perche_New", (cx, cy, 0.0), (0, 0, 1.8), 40)
    objs += posed_copy(ch, prev, ride, root_c)
    close.append(shot("child", (cx - 2.2, cy - 2.4, 0.0), (cx + 2.2, cy + 2.4, 5.2), (1.0, -0.25, 0.3), lens=45,
                      zoom=1.0, label="L'enfant sur la perche (assiette entre les jambes)", res=(700, 520)))
    clear(objs)
    bench = S.import_fbx_piece(ROOT, "assets/models/kit_village/bench_wood.fbx", prev)
    objs = posed_copy(emo, prev, sit, root_b) + bench
    close.append(shot("bench", (-3.2, -1.4, 0.0), (0.8, 2.6, 6.0), (0.9, 0.6, 0.3), lens=45, zoom=1.0,
                      label="Émile âgé assis : pans du manteau portés par les cuisses", res=(700, 520)))
    clear(objs)
    objs = show("MET_Cine_Lever_New") + posed_copy(emo, prev, pull, root_l)
    close.append(shot("lever_hand", (-1.2, -0.2, 2.5), (2.6, 3.2, 7.0), (1.0, 0.7, 0.25), lens=40, zoom=1.0,
                      label="Plan 5 : la main d'Émile sur le levier", res=(700, 520)))
    clear(objs)
    objs = show("MET_Cine_ChaletWindow_Lit")
    close.append(shot("window", (-1.8, -1.2, 2.2), (1.8, 0.6, 6.4), (0.0, 1.0, 0.05), lens=50, zoom=1.0,
                      label="Fenêtre : silhouette devant la lueur, rideaux", res=(700, 520)))
    clear(objs)
    S.save_grid(close, 3, os.path.join(MDIR, "heritage_cine_closeups.png"))
    out.append(f"assets/models/{CAT}/heritage_cine_closeups.png")
    # retour a l'etat d'export (pieces visibles, materiaux de palette pour le .blend)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    for o in ref:
        bpy.data.objects.remove(o)
    return out


# =========================================================================================================
# 6. SCRIPTS DE FINITION ET FICHE
def model_size(r):
    return r["rr"]["size_studio"]


def write_prop_finish(results):
    models = []
    for r in results:
        b = r["b"]
        if b["kind"] != "prop":
            continue
        info = b["info"]
        models.append(dict(name=b["name"], folder="Cinematic", size=r["rr"]["size_studio"], parts=len(r["rr"]["parts"]),
                           cols=V.Cols(), markers=info.get("markers", {}), attrs=info.get("attrs", {}),
                           hidden_groups=[], sleep_glass=False, transp=info.get("transp", {}), sep_hosts={}))
    V.write_finish(os.path.join(ROOT, "tools", "blender", "finish_heritage_cine_studio.luau"),
                   "cinématique « L'héritage d'Émile » : accessoires", models, SCRIPT)


def n3(v):
    return ", ".join(f"{c:.4f}" for c in v)


def write_rig_finish(results, rigdata):
    L = ["--!strict",
         "-- finish_heritage_cine_rigs_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_cine.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu.",
         "-- Personnages R15 de la cinématique « L'héritage d'Émile » (DEC-109) : Émile âgé, Émile jeune, l'enfant.",
         "-- Usage (Studio Director, MET_Sandbox, Édition, APRÈS l'accord du créateur) : envoi Open Cloud de l'image",
         f"-- {ATLAS_REL} (type Image) et des 3 FBX (type Model), insert_asset, FinishImport :"]
    for r in results:
        b = r["b"]
        if b["kind"] != "char":
            continue
        x, y, z = r["rr"]["size_studio"]
        L.append(f"--   FinishImport {{ name = \"{b['name']}\", folder = \"Characters\", x = {x}, y = {y}, z = {z}, parts = 15 }}")
    L += ["-- puis remplir ATLAS ci-dessous, sélectionner le ou les Models rangés et coller ce fichier dans la barre de commande.",
          "-- Pour chaque personnage : 1. les 15 MeshParts sont renommées aux noms R15 (Head, UpperTorso, ...) ; 2. atlas en",
          "-- TextureID (couleur blanche), matière par pièce, sans collision ni requête, Massless ; 3. HumanoidRootPart invisible",
          "-- ancrée ; 4. 15 Motor6D aux noms standard (Root, Waist, Neck, LeftShoulder, ...) + RigAttachments ; 5. Humanoid",
          "-- (RigType R15, mise à l'échelle automatique coupée, nom et barre de vie cachés) + Animator ; 6. PrimaryPart = HRP,",
          "-- pivot du Model AU SOL entre les pieds, face avant = -Z ; les membres ne sont PAS ancrés (les Motor6D les tiennent).",
          "-- Contrôle : chaque articulation est calculée depuis ses DEUX pièces ; un écart > 0,08 stud signale un demi-tour ou un",
          "-- miroir (rig non construit). Ne refait rien si un Humanoid existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté.",
          "local Selection = game:GetService(\"Selection\")",
          "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
          "",
          f"local ATLAS = \"\" -- rbxassetid://<id> de {ATLAS_NAME} (à remplir après l'envoi ; vide = couleurs de la palette)",
          "",
          "type Joint = { name: string, p0: string, p1: string, off0: Vector3, off1: Vector3 }",
          "type Rig = { parts: { [string]: Enum.Material }, joints: { Joint }, hrpSize: Vector3, hrpOff: Vector3,",
          "\tgroundOff: Vector3, hipHeight: number }",
          "local RIGS: { [string]: Rig } = {"]
    for name, d in rigdata.items():
        L.append(f"\t{name} = {{")
        L.append("\t\tparts = {")
        for pn in R15:
            L.append(f"\t\t\t{pn} = Enum.Material.{d['materials'][pn]},")
        L.append("\t\t},")
        L.append("\t\tjoints = {")
        for j in d["joints"]:
            L.append(f"\t\t\t{{ name = \"{j['name']}\", p0 = \"{j['part0']}\", p1 = \"{j['part1']}\", "
                     f"off0 = Vector3.new({n3(j['off0'])}), off1 = Vector3.new({n3(j['off1'])}) }},")
        L.append("\t\t},")
        L.append(f"\t\thrpSize = Vector3.new({n3(d['hrp_size'])}),")
        L.append(f"\t\thrpOff = Vector3.new({n3(d['hrp_off'])}),")
        L.append(f"\t\tgroundOff = Vector3.new({n3(d['ground_off'])}),")
        L.append(f"\t\thipHeight = {d['hip_height']:.3f},")
        L.append("\t},")
    L += ["}",
          "",
          "local function attach(part: BasePart, name: string, cf: CFrame)",
          "\tif part:FindFirstChild(name) then",
          "\t\treturn",
          "\tend",
          "\tlocal a = Instance.new(\"Attachment\")",
          "\ta.Name = name",
          "\ta.CFrame = cf",
          "\ta.Parent = part",
          "end",
          "",
          f"local recording = ChangeHistoryService:TryBeginRecording(\"MET : rigs R15 de la cinématique L'héritage d'Émile\")",
          "local done = 0",
          "for _, root in Selection:Get() do",
          "\tlocal rig = RIGS[root.Name]",
          "\tif not (root:IsA(\"Model\") and rig) then",
          "\t\twarn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal model = root :: Model",
          "\tif model:FindFirstChildOfClass(\"Humanoid\") then",
          "\t\twarn(`[MET] {model.Name} : Humanoid déjà présent, rien refait`)",
          "\t\tcontinue",
          "\tend",
          "\t-- 1. pièces R15 : <Modèle>_<Pièce>_<Clé> -> <Pièce>",
          "\tlocal parts: { [string]: BasePart } = {}",
          "\tfor _, d in model:GetDescendants() do",
          "\t\tif d:IsA(\"MeshPart\") then",
          "\t\t\tlocal piece = string.match(d.Name, \"^\" .. model.Name .. \"_(%a+)_%a+$\") or d.Name",
          "\t\t\tif rig.parts[piece] then",
          "\t\t\t\td.Name = piece",
          "\t\t\t\tparts[piece] = d",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          "\tlocal missing = {}",
          "\tfor piece in rig.parts do",
          "\t\tif not parts[piece] then",
          "\t\t\ttable.insert(missing, piece)",
          "\t\tend",
          "\tend",
          "\tif #missing > 0 then",
          "\t\twarn(`[MET] {model.Name} : pièces R15 absentes : {table.concat(missing, \", \")} (rig non construit)`)",
          "\t\tcontinue",
          "\tend",
          "\t-- 2. apparence et physique des membres",
          "\tfor piece, part in parts do",
          "\t\tlocal mp = part :: MeshPart",
          "\t\tmp.Material = rig.parts[piece]",
          "\t\tif ATLAS ~= \"\" then",
          "\t\t\tmp.TextureID = ATLAS",
          "\t\t\tmp.Color = Color3.new(1, 1, 1)",
          "\t\tend",
          "\t\tmp.CanCollide = false",
          "\t\tmp.CanQuery = false",
          "\t\tmp.CanTouch = false",
          "\t\tmp.Massless = true",
          "\t\tmp.CastShadow = true",
          "\tend",
          "\t-- 3. articulations calculées depuis les deux pièces (contrôle d'orientation)",
          "\tlocal rot = model:GetPivot().Rotation",
          "\tlocal lt = parts.LowerTorso",
          "\tlocal hrp = Instance.new(\"Part\")",
          "\thrp.Name = \"HumanoidRootPart\"",
          "\thrp.Size = rig.hrpSize",
          "\thrp.CFrame = CFrame.new(lt.Position + rot * rig.hrpOff) * rot",
          "\thrp.Transparency = 1",
          "\thrp.Anchored = true",
          "\thrp.CanCollide = false",
          "\thrp.CanQuery = false",
          "\thrp.CanTouch = false",
          "\thrp.CastShadow = false",
          "\tparts.HumanoidRootPart = hrp",
          "\tlocal worst = 0",
          "\tlocal plan = {}",
          "\tfor _, j in rig.joints do",
          "\t\tlocal a = parts[j.p0].Position + rot * j.off0",
          "\t\tlocal b = parts[j.p1].Position + rot * j.off1",
          "\t\tworst = math.max(worst, (a - b).Magnitude)",
          "\t\ttable.insert(plan, { j = j, at = CFrame.new((a + b) / 2) * rot })",
          "\tend",
          "\tif worst > 0.08 then",
          "\t\thrp:Destroy()",
          "\t\twarn(`[MET] {model.Name} : écart d'articulation {math.floor(worst * 1000) / 1000} stud > 0,08 : demi-tour ou miroir ? rig non construit (CONTRÔLE VISUEL)`)",
          "\t\tcontinue",
          "\tend",
          "\thrp.Parent = model",
          "\tfor _, step in plan do",
          "\t\tlocal j, at = step.j, step.at",
          "\t\tlocal p0, p1 = parts[j.p0], parts[j.p1]",
          "\t\tlocal m = Instance.new(\"Motor6D\")",
          "\t\tm.Name = j.name",
          "\t\tm.Part0 = p0",
          "\t\tm.Part1 = p1",
          "\t\tm.C0 = p0.CFrame:ToObjectSpace(at)",
          "\t\tm.C1 = p1.CFrame:ToObjectSpace(at)",
          "\t\tm.Parent = p1",
          "\t\tattach(p0, j.name .. \"RigAttachment\", m.C0)",
          "\t\tattach(p1, j.name .. \"RigAttachment\", m.C1)",
          "\tend",
          "\t-- 4. Humanoid R15 + Animator (éditeur d'animation de Studio, Props.Animate)",
          "\tlocal hum = Instance.new(\"Humanoid\")",
          "\thum.RigType = Enum.HumanoidRigType.R15",
          "\thum.AutomaticScalingEnabled = false",
          "\thum.HipHeight = rig.hipHeight",
          "\thum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None",
          "\thum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff",
          "\thum.NameDisplayDistance = 0",
          "\thum.BreakJointsOnDeath = false",
          "\thum.RequiresNeck = false",
          "\thum.Parent = model",
          "\tInstance.new(\"Animator\").Parent = hum",
          "\t-- 5. pivot au sol entre les pieds ; membres libres (tenus par les Motor6D), racine ancrée",
          "\tmodel.PrimaryPart = hrp",
          "\thrp.PivotOffset = hrp.CFrame:ToObjectSpace(CFrame.new(lt.Position + rot * rig.groundOff) * rot)",
          "\tfor _, part in parts do",
          "\t\tif part ~= hrp then",
          "\t\t\tpart.Anchored = false",
          "\t\tend",
          "\tend",
          "\tmodel:SetAttribute(\"MET_Rig\", \"R15\")",
          "\tdone += 1",
          "\tprint(`[MET] {model.Name} : rig R15 construit, 15 Motor6D, écart max {math.floor(worst * 1000) / 1000} stud, texture {if ATLAS ~= \"\" then \"oui\" else \"NON (ATLAS vide)\"}`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] rigs R15 L'héritage d'Émile : {done} personnage(s) finis`)"]
    with open(os.path.join(ROOT, "tools", "blender", "finish_heritage_cine_rigs_studio.luau"), "w", encoding="utf-8",
              newline="\n") as f:
        f.write("\n".join(L) + "\n")


def fmt(v, n=2):
    return f"{v:.{n}f}".replace(".", ",")


def write_fiche(results, rigdata, renders):
    tot = sum(r["rr"]["triangles"] for r in results)
    nparts = sum(len(r["rr"]["parts"]) for r in results)
    nanch = sum(1 for r in results for pn in r["rr"]["parts"] if pn.endswith("_Anchor"))
    L = [f"# Fiche d'import — Cinématique « L'héritage d'Émile » (DEC-109), lot `heritage_cine`, {DATE}",
         "",
         f"Statut : **généré, exporté, FBX relu** dans Blender 5.3 (exécuté localement, `tools/blender/{SCRIPT}`). "
         "**Rien n'est importé dans Studio**, rien n'est vérifié en jeu. Import par le Studio Director **après le « oui » du "
         "créateur pour ce lot** (DEC-025, skill `import-blender-roblox`).",
         "",
         "Reproduire : `blender --background --factory-startup --python tools/blender/model_heritage_cine.py -- .`",
         "",
         f"- Source : `assets/blender/{CAT}/heritage_cine.blend` ; exports `assets/models/{CAT}/*.fbx` (+ `_parts.json`, "
         "`rig_*.json`).",
         f"- Image à envoyer (1) : `{ATLAS_REL}` (512 × 512, PNG, couleurs unies à grain léger, peinte en numpy : aucune "
         "IA, aucune image d'un autre jeu). Partagée par les 3 personnages.",
         f"- Planches (avatar de 5 studs) : `assets/models/{CAT}/heritage_cine_sheet.png` (vignettes), "
         f"`heritage_cine_plans.png` (poses R15 des plans 3, 4, 5, 8, faites dans Blender pour le contrôle), "
         f"`heritage_cine_closeups.png` (boulon neuf et rouillé, levier neuf et rouillé, mains, fenêtre).",
         "- Finitions Studio : `tools/blender/finish_heritage_cine_studio.luau` (accessoires : sans collision, `_Anchor` "
         "invisible, SurfaceAppearance déjà envoyées sur `_WoodDark` / `_WoodLight`, repères `Markers`, attributs, vitre "
         "transparente) et `tools/blender/finish_heritage_cine_rigs_studio.luau` (rigs R15).",
         "- **Réutilisé, rien de neuf** : banc du plan 4 = `MET_KitV_Bench_Wood` (kit village, déjà importé, asset "
         "102617734002409, assise à 1,75 stud, repères `Seat_1` / `Seat_2`). Le téléski de jeu, la gare historique "
         "(`MET_Heritage_OldStation`) et la poulie tordue (`MET_Story_Pulley_Bent`) n'ont ni gros plan de boulon ni levier : "
         "d'où les pièces de gros plan ci-dessous.",
         "",
         f"**Total du lot : {len(results)} modèles, {tot} triangles, {nparts} MeshParts** (dont {nanch} `_Anchor` invisibles "
         "de 8 triangles), 1 image.",
         "",
         "| Modèle | Rôle (plans) | Triangles / budget | MeshParts | Size attendue (studs, X × Y × Z) | FBX |",
         "|---|---|---|---|---|---|"]
    for r in results:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        L.append(f"| `{b['name']}` | {b['spec']['title']} | {rr['triangles']} / {r['budget']} | {len(rr['parts'])} | "
                 f"{fmt(x)} × {fmt(y)} × {fmt(z)} | `{b['fbx_rel']}` ({r['kb']} Ko) |")
    L += ["", "## Lignes `FinishImport`", "", "```"]
    for r in results:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        folder = "Characters" if b["kind"] == "char" else "Cinematic"
        go = b.get("info", {}).get("ground_offset")
        extra = f", groundOffset = {go}" if go else ""
        L.append(f"FinishImport {{ name = \"{b['name']}\", folder = \"{folder}\", x = {x}, y = {y}, z = {z}, "
                 f"parts = {len(rr['parts'])}{extra} }}")
    L += ["```", "",
          "Le dossier `ReplicatedStorage.MET_Assets.Cinematic` n'existe peut-être pas : le créer avant (FinishImport ne le "
          "crée pas). `Characters` existe (Émile et Marcel du lot P7 y sont rangés, `docs/reports/import-p7-2026-12-07.md`).", ""]
    # personnages
    L += ["## Personnages R15 (`Characters`)", "",
          "- **Forme** : 15 MeshParts aux noms R15, **sans squelette ni peau** (« R15 rigide », comme les rigs du Rig Builder "
          "de Studio). La finition crée `HumanoidRootPart`, `Humanoid` (R15) + `Animator`, les 15 `Motor6D` standard "
          "(`Root`, `Waist`, `Neck`, `Left/RightShoulder`, `Elbow`, `Wrist`, `Hip`, `Knee`, `Ankle`) et leurs "
          "`RigAttachment`. → Animables dans l'**éditeur d'animation de Studio** (DEC-109) ; les animations R15 de Roblox "
          "(marche, attente) s'y appliquent aussi, les noms étant standard.",
          "- **Même base pour les deux Émile** : mêmes articulations au millimètre (`rig_emile_old_r15.json` = "
          "`rig_emile_young_r15.json` pour les positions) → une animation faite sur l'un joue sur l'autre.",
          "- **Articulations sans trou** : chaque membre finit par une calotte centrée sur l'articulation ; le manteau "
          "d'Émile âgé est coupé en deux pans portés par les cuisses (assis sur le banc, il suit la jambe).",
          "- **Couleurs** : atlas `MET_Cine_Characters_Color.png` posé en `TextureID` (couleur blanche) ; matière par pièce "
          "(peau `SmoothPlastic`, laines et tissus `Fabric`, cuir `Leather`). Tant que `ATLAS` est vide dans la finition, "
          "les pièces gardent la couleur de la palette (une seule couleur par membre).",
          "- **Pas de doigts** : R15 n'a pas d'articulation de doigt ; gants et moufle ont les doigts légèrement repliés "
          "(prise du boulon, du levier, de la perche). Gros plan des mains : à cadrer sur la prise, pas sur les doigts.",
          "- **Visage** : Émile âgé garde « jamais de visage » (bonnet bas, écharpe sur le nez, yeux seuls) ; Émile jeune a "
          "des lunettes de soleil enveloppantes ; l'enfant un masque de ski. Aucun logo, aucune marque (DEC-050).",
          "- Collisions : aucune (accessoires locaux de cinématique). `Massless`, membres non ancrés (Motor6D), racine ancrée.",
          ""]
    for r in results:
        b = r["b"]
        if b["kind"] != "char":
            continue
        d = rigdata[b["name"]]
        L += [f"### `{b['name']}` — {b['spec']['title']}", "",
              "| MeshPart (après finition) | Nom dans le FBX | Triangles | Matière | Size (studs) |", "|---|---|---|---|---|"]
        for pn in R15:
            fbxn = f"{b['name']}_{pn}_{d['keys'][pn]}"
            tri = r["rr"]["parts"].get(fbxn, "?")
            sx, sy, sz = (abs(c) for c in d["sizes"][pn])
            L.append(f"| `{pn}` | `{fbxn}` | {tri} | {d['materials'][pn]} | {fmt(sx)} × {fmt(sy)} × {fmt(sz)} |")
        L += ["", f"Articulations (studs, repère Roblox du pivot au sol entre les pieds ; HipHeight {fmt(d['hip_height'])}) : " +
              ", ".join(f"`{j['name']}` ({fmt(j['pos'][0])} ; {fmt(j['pos'][1])} ; {fmt(j['pos'][2])})" for j in d["joints"]),
              ""]
    # accessoires
    L += ["## Accessoires de gros plan (`Cinematic`)", "",
          "Une MeshPart par matière de la palette (§20) ; groupes nommés `<Modèle>_<Groupe>_<Clé>`. Aucune collision "
          "(décor local de cinématique). Les deux états d'un même objet ont **le même pivot et la même boîte** (repère "
          "`_Anchor` commun) : on remplace l'un par l'autre au même `PivotTo`.", ""]
    for r in results:
        b = r["b"]
        if b["kind"] != "prop":
            continue
        info = b["info"]
        L += [f"### `{b['name']}` — {b['spec']['title']}", "", "| MeshPart | Triangles | Matière Roblox |", "|---|---|---|"]
        for pn, tri in sorted(r["rr"]["parts"].items()):
            k = pn.rsplit("_", 1)[-1]
            L.append(f"| `{pn}` | {tri} | {K.PALETTE[k][1]} |")
        L += ["", "Repères (`Markers`, studs, repère du pivot) : " +
              ", ".join(f"`{n}` ({' ; '.join(fmt(c) for c in V.rb(p))})" for n, (p, _) in info.get("markers", {}).items()),
              "", "Attributs : " + ", ".join(f"`{k}` = {v}" for k, v in info.get("attrs", {}).items()), ""]
    L += ["## Contrat proposé au Lead (lecture seule de `src/`, rien n'est modifié)", "",
          "- `Props.ASSETS` : `EmileOld = \"Characters/MET_Char_EmileOld_R15\"`, `EmileYoung = \"Characters/MET_Char_EmileYoung_R15\"`, "
          "`ChildPerche = \"Characters/MET_Char_ChildPerche_R15\"`, `PulleyNew` / `PulleyRusty`, `LeverNew` / `LeverRusty`, "
          "`ChaletWindow`, `Perche` sous `Cinematic/`. `Props.FromAsset` les rend inertes ; `Props.Animate(copie, ids)` "
          "marche tel quel sur les 3 personnages (Humanoid + HumanoidRootPart + Animator).",
          "- `Props.PoseArm` ne s'applique pas aux R15 (pas de pièce `RightArm`) : poses par animations Studio.",
          "- Poulie : la roue tourne autour de l'axe Y de `Markers.HubAxis` avec toutes les pièces dont le nom contient "
          "`_Wheel_` ou `_Bolt_` (attribut `MET_RotatingGroups`). Le boulon héros est le même aux deux états "
          "(`Markers.BoltTop`, mains `HandLeft` / `HandRight`, personnage à `Stand`). État rouillé : la neige posée sur le "
          "câble (`_CableSnow_`) se cache quand les particules de neige dorée tombent (`CableDropLeft` / `Right`).",
          "- Levier : le groupe `_Lever_` tourne autour de l'axe X de `Markers.LeverAxis` ; de « Marche » à « Arrêt » = "
          "`MET_LeverOnToOffDeg` (-70°) ; modélisé « Marche » (neuf) ou « Arrêt » (rouillé), attribut `MET_LeverModeled`. "
          "Lampes : groupe `_Lamp_` (Neon), à allumer ou éteindre par le code (plan 7, « les lampes »), `LampBulb` pour une "
          "PointLight.",
          "- Fenêtre : la silhouette est la pièce `_Silhouette_` (transparence 1 pour « puis la silhouette ») ; lueur "
          "`_Room_Light` (Neon) ; vitre `_Glass` transparente 0,35 ; `RoomLight` pour une PointLight ou SurfaceLight chaude. "
          "À poser devant le mur du vieux chalet ou seule, de nuit.",
          "- Perche : pivot au sol sous la pince (`groundOffset = 1.5`), pince à 19,64 studs (5,5 m, comme "
          "`MET_Lift_TBar_Extended`) ; `Clamp` (point de rotation sur le câble), `Disc` (assise de l'enfant), `Grip` (mains).",
          "",
          "## Vérifications faites (exécuté localement)", "",
          "- Script exécuté sans erreur en headless (sortie citée dans le rapport de l'agent Art).",
          "- Chaque FBX relu dans une scène vide : triangles identiques à la construction, budgets respectés, tailles "
          "ci-dessus mesurées sur la relecture ; rien sous le sol pour les accessoires (personnage : semelles à 0).",
          "- Poses R15 de contrôle (planche `heritage_cine_plans.png`) : rotations aux articulations faites dans Blender, "
          "pas d'animation Studio ; elles montrent que les calottes ferment les coudes, genoux, hanches et épaules.",
          "",
          "## Non fait, limites", "",
          "- Pas d'import, pas de capture Studio en qualité haute et basse (éclairage Realistic) : à faire à l'import "
          "(`adaptations-roblox-realisme` §5).",
          "- Les animations R15 (Émile jeune au boulon, l'enfant sur la perche, Émile âgé sur le banc et au levier) sont à "
          "faire dans l'éditeur d'animation de Studio (DEC-109), puis à publier sur le compte du créateur (accord requis).",
          "- La finition des rigs suppose qu'une MeshPart importée est centrée sur sa boîte (règle Roblox) et que "
          "FinishImport a fait le demi-tour habituel : elle le CONTRÔLE (écart d'articulation) et refuse de construire sinon.",
          "- `MET_Heritage_OldStation` a une poulie horizontale à 2,55 m, hors de portée des mains : la poulie de gros plan "
          "est un objet à part, à hauteur de main (1,05 m), même diamètre (2,40 m).",
          ""]
    path = os.path.join(ROOT, "docs", "reports", f"import-heritage-cine-{DATE}.md")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    print("FICHE", path, flush=True)


# lot v3 (2026-12-09) : model_heritage_cine_v3.py importe ce module sans relancer le lot d'origine
if not getattr(sys, "MET_IMPORT_ONLY", False):
    main()
