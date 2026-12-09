# model_glisse.py : ECHELLE DE LA GLISSE, lot A (DEC-097 points 15 et 20) : luge en bois (Rare), snowboard artisan (Epique),
# traineau a chiens (Mythique) + chien de traineau anime pour l'attelage.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_glisse.py -- <racine> [--no-render]
# Produit : assets/blender/glisse/glisse.blend + glisse_dog.blend, assets/models/glisse/<objet>.fbx (+ _parts.json),
#   assets/models/animals/sled_dog_run.fbx + anim_sled_dog_<action>.fbx, assets/textures/glisse/MET_BoardTop_Artisan.png
#   (512 x 128, dessine ici), planches assets/models/glisse/glisse_sheet.png, glisse_attelage.png, glisse_board_top.png,
#   tools/blender/finish_glisse_studio.luau, docs/reports/import-glisse-<date>.md
#
# Deja au projet, NON refaits : skis (Legendaire, skis d'Emile + kit dore), motoneige (Divine, MET_Vehicle_Snowmobile),
# chiens de traineau statiques (MET_Animal_SledDog_*, model_sled_dogs.py : AUCUNE animation, aucun os).
# Le chien de l'attelage reprend EXACTEMENT la geometrie de MET_Animal_SledDog_Standing (dog_kit, harnais visible) et lui
# ajoute un squelette de 17 os et 3 animations (Idle, Walk, Run) : MET_Animal_SledDog_Run.
# Regles : 1 stud = 0,28 m ; avant = +Y Blender = -Z Roblox ; une MeshPart par cle ; aucune marque ni logo (DEC-050) ;
# collisions = Parts simples du script de finition ; reperes pour le code = Attachments sous `Markers`.
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import kit_lot_common as L
import tex_tools as T
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "glisse"
PFX = "MET_Glisse_"
MDIR = os.path.join(root, "assets", "models", CAT)
TEXDIR = os.path.join(root, "assets", "textures", "glisse")
os.makedirs(MDIR, exist_ok=True)

KEYS = {
    # luge (recolorable : 2 variantes par le code, sans nouveau maillage)
    "Primary": ("C9A574", "Wood", 0.55, 0.0, False, "luge : bois de frene verni (recolorable, variante noyer #6B4528)"),
    "Secondary": ("B3262E", "Fabric", 0.95, 0.0, False, "luge : sangles tissees et plaid roule (recolorable, variante #2F5A3E)"),
    "Rope": ("9C8560", "Fabric", 0.95, 0.0, False, "corde de chanvre : cordon de la luge, trait et lignes de l'attelage"),
    # snowboard artisan (Epique : bois sculpte, fer forge, cuir, laiton, filet ambre)
    "BoardTop": ("7A5234", "SmoothPlastic", 0.45, 0.0, False, "dessus du snowboard : recoit MET_BoardTop_Artisan.png"),
    "BoardBase": ("1E1B1A", "SmoothPlastic", 0.35, 0.0, False, "semelle et chants du snowboard (noir)"),
    "LeatherDark": ("3E2C22", "Leather", 0.70, 0.0, False, "cuir brun fonce (reprise du lot Epique)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : boucles, viroles, pommeaux (reprise)"),
    # traineau (Mythique : liseré braise, fourrure)
    "Fur": ("6E5A46", "Fabric", 0.95, 0.0, False, "fourrure brune : peau jetee dans la caisse du traineau"),
    "Ember": ("E8343F", "Neon", 0.30, 0.0, False, "liseré braise Mythique (Neon rouge brillant, Art Bible §55.2)"),
}
S.register_keys(KEYS)


# =========================================================================================================
# Outils de forme (studs)
def catmull(ctrl, n):
    P = [Vector(p) for p in ctrl]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    segs = len(P) - 3
    for k in range(n):
        u = k / (n - 1) * segs
        i = min(int(u), segs - 1)
        t = u - i
        p0, p1, p2, p3 = P[i:i + 4]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def frames(pts, lat):
    out = []
    for i in range(len(pts)):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        Lv = Vector(lat) - t * Vector(lat).dot(t)
        if Lv.length < 1e-4:
            Lv = Vector((0, 0, 1)) - t * t.z
        Lv.normalize()
        u = Lv.cross(t).normalized()
        out.append((t, Lv, u))
    return out


def sweep_rect(a, key, pts, w, h, lat=(1, 0, 0), caps=True, off_u=0.0):
    """Barre de section rectangulaire w (lateral) x h le long d'une polyligne ; off_u : decalage le long de « u »."""
    pts = [Vector(p) for p in pts]
    F = frames(pts, lat)
    ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
    verts, faces = [], []
    for p, (t, Lv, u), wi in zip(pts, F, ws):
        c = p + u * off_u
        for sl, su in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            verts.append(tuple(c + Lv * sl * wi / 2 + u * su * h / 2))
    n = len(pts)
    for i in range(n - 1):
        for k in range(4):
            faces.append((i * 4 + k, i * 4 + (k + 1) % 4, (i + 1) * 4 + (k + 1) % 4, (i + 1) * 4 + k))
    if caps:
        faces.append((3, 2, 1, 0))
        faces.append(tuple((n - 1) * 4 + k for k in range(4)))
    return a.faces(key, verts, faces)


def tube(a, key, pts, r, seg=6, lat=(0, 0, 1), caps=True):
    pts = [Vector(p) for p in pts]
    F = frames(pts, lat)
    rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    verts, faces = [], []
    for p, (t, Lv, u), ri in zip(pts, F, rs):
        for k in range(seg):
            th = 2 * math.pi * k / seg
            verts.append(tuple(p + Lv * ri * math.cos(th) + u * ri * math.sin(th)))
    n = len(pts)
    for i in range(n - 1):
        for k in range(seg):
            faces.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    if caps:
        faces.append(tuple(range(seg))[::-1])
        faces.append(tuple((n - 1) * seg + k for k in range(seg)))
    return a.faces(key, verts, faces, smooth=True)


def bbox_of(a, skip=("Anchor",)):
    mn = Vector((1e9, 1e9, 1e9))
    mx = -mn
    for k, b in a.bms.items():
        if k.rsplit("_", 1)[-1] in skip:
            continue
        for v in b.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i])
                mx[i] = max(mx[i], v.co[i])
    return mn, mx


# =========================================================================================================
# 1. Luge en bois (Rare) : luge alpine a patins de frene cintres, ferrures, assise en sangles tissees, cordon, plaid roule
LUGE_X = 0.62


def runner_path(x, y0=-1.85, y1=1.0, tip=((1.40, 0.33), (1.64, 0.58), (1.72, 0.82), (1.63, 0.98), (1.48, 1.0)), zc=0.15, n=18):
    ctrl = [(x, y0, zc + 0.05), (x, y0 + 0.16, zc), (x, (y0 + y1) / 2, zc), (x, y1, zc), (x, y1 + 0.2, zc + 0.04)]
    ctrl += [(x, yy, zz) for yy, zz in tip]
    return catmull(ctrl, n)


def b_luge(a):
    for s in (-1, 1):
        x = s * LUGE_X
        path = runner_path(x)
        sweep_rect(a, "Primary", path, 0.16, 0.24)
        # ferrure d'acier sous le patin, jusqu'au debut de la crosse
        shoe = [p for p in path if p.z < 0.62]
        sweep_rect(a, "Iron", shoe, 0.11, 0.05, off_u=-0.135)
        # montants (2 par cote) et contrefiche
        for y0, y1 in ((0.55, 0.62), (-1.36, -1.28)):
            a.beam("Primary", (x, y0, 0.24), (x * 0.98, y1, 1.0), 0.13, 0.13)
        a.beam("Primary", (x, -1.2, 0.30), (x, 0.42, 0.72), 0.07, 0.07)
        # longeron d'assise
        a.beam("Primary", (s * 0.60, -1.66, 1.0), (s * 0.60, 0.92, 1.0), 0.14, 0.14, bevel=0.02)
    # traverses (haut et bas) et barre de traction entre les crosses
    for y in (0.62, -1.32):
        a.beam("Primary", (-0.62, y, 0.97), (0.62, y, 0.97), 0.12, 0.12)
        a.beam("Iron", (-0.62, y - 0.02, 0.50), (0.62, y - 0.02, 0.50), 0.06, 0.06)
    tube(a, "Primary", [(-0.66, 1.52, 0.97), (0.66, 1.52, 0.97)], 0.07, seg=6, lat=(0, 1, 0))
    # assise en sangles tissees (3 en long, 5 en travers ; pattes repliees sous les longerons)
    for x in (-0.32, 0.0, 0.32):
        a.bx("Secondary", (x - 0.11, -1.55, 1.07), (x + 0.11, 0.80, 1.10))
    for y in (-1.30, -0.82, -0.34, 0.14, 0.60):
        a.bx("Secondary", (-0.68, y - 0.10, 1.10), (0.68, y + 0.10, 1.13))
        for s in (-1, 1):
            a.bx("Secondary", (s * 0.68 - 0.03, y - 0.10, 0.92), (s * 0.68 + 0.03, y + 0.10, 1.13))
    # plaid roule a l'arriere, tenu par 2 liens de corde
    a.cyl("Secondary", 0.20, 1.12, (-0.56, -1.47, 1.32), rot=(0, R(90), 0), seg=10)
    for x in (-0.32, 0.32):
        a.cyl("Rope", 0.215, 0.06, (x - 0.03, -1.47, 1.32), rot=(0, R(90), 0), seg=10)
    # cordon de traction noue aux crosses, qui retombe sur la neige devant la luge
    for s in (-1, 1):
        tube(a, "Rope", catmull([(s * 0.62, 1.50, 1.02), (s * 0.52, 1.75, 0.70), (s * 0.34, 2.02, 0.22),
                                  (s * 0.12, 2.18, 0.05), (0.0, 2.22, 0.04)], 8), 0.035, seg=5)
    S.center_box(a)
    mn, mx = bbox_of(a)
    cols = V.Cols()
    cols.add("Hull", (-0.72, -1.88, 0.0), (0.72, 1.75, 1.14))
    return dict(cols=cols, markers={
        "Seat": ((0, -0.40, 1.14), (0, 1, 0)),
        "Runner_FL": ((-LUGE_X, 0.95, 0.0), (0, 1, 0)), "Runner_FR": ((LUGE_X, 0.95, 0.0), (0, 1, 0)),
        "Runner_BL": ((-LUGE_X, -1.70, 0.0), (0, 1, 0)), "Runner_BR": ((LUGE_X, -1.70, 0.0), (0, 1, 0)),
        "Rope": ((0, 2.22, 0.05), (0, 1, 0)), "Trail": ((0, -1.85, 0.05), (0, -1, 0))},
        attrs={"RidePose": '"Sit"', "Rarity": '"Rare"', "SpeedBonus": "0.05"},
        groups_doc=[
        "Luge alpine traditionnelle : 2 patins de **frêne cintré** à crosse relevée (`Primary`), ferrures d'acier sous les "
        "patins (`Iron`), 4 montants, longerons et traverses, barre de traction entre les crosses ; **assise en sangles "
        "tissées** (3 en long, 5 en travers, pattes repliées) et **plaid roulé** à l'arrière (`Secondary`), cordon de chanvre "
        "noué aux crosses (`Rope`). Rare = accessoire textile (Art Bible §55.2).",
        "**2 variantes par le code, sans nouveau maillage** : A « frêne et rouge » (`Primary` #C9A574 Wood, `Secondary` "
        "#B3262E Fabric, couleurs de la finition) ; B « noyer et sapin » (`Primary` #6B4528, `Secondary` #2F5A3E).",
        "Repères : `Seat` (hanches de l'avatar assis, regard vers l'avant, attribut `RidePose` = \"Sit\"), `Runner_FL`, "
        "`Runner_FR`, `Runner_BL`, `Runner_BR` (contact des patins au sol), `Rope` (bout du cordon), `Trail` (gerbe de neige, "
        "arrière). Collision : `Hull` (luge posée ; le code la coupe pendant la descente)."])


# =========================================================================================================
# 2. Snowboard artisan (Epique) : planche twin, dessus en bois peint a la main (image), carres et protections de fer forge,
#    filet ambre Neon sur les chants, fixations a dossier de bois sculpte, sangles de cuir, boucles de laiton
B_LC, B_LT, B_HW, B_HT, B_TH = 2.00, 2.68, 0.445, 0.52, 0.06


def board_hw(y):
    ay = abs(y)
    if ay <= B_LC:
        return B_HW + (B_HT - B_HW) * (ay / B_LC) ** 2
    u = min(1.0, (ay - B_LC) / (B_LT - B_LC))
    return max(0.035, B_HT * (1 - u ** 2.2) ** 0.5)


def board_z(y):
    ay = abs(y)
    if ay <= B_LC:
        return 0.0
    u = min(1.0, (ay - B_LC) / (B_LT - B_LC))
    return 0.20 * u ** 1.7


def board_stations():
    ys = list(np.linspace(-B_LC, B_LC, 13))
    for k in range(1, 9):
        u = 1 - math.cos(k / 8 * math.pi / 2)
        ys.append(B_LC + u * (B_LT - B_LC) * 0.995)
        ys.append(-(B_LC + u * (B_LT - B_LC) * 0.995))
    return sorted(ys)


def b_snowboard(a):
    ys = board_stations()
    lat_top = (-1, -0.55, 0, 0.55, 1)
    top, base = [], []
    for y in ys:
        hw, z = board_hw(y), board_z(y)
        top.append([(f * hw, y, z + B_TH) for f in lat_top])
        base.append([(f * hw, y, z) for f in (-1, 0, 1)])
    n = len(ys)
    # dessus (image), faces vers le haut
    verts = [p for row in top for p in row]
    m = len(lat_top)
    faces = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n - 1) for j in range(m - 1)]
    a.keep_normals.add("BoardTop")
    a.faces("BoardTop", verts, faces)
    # semelle + chants (+ bouts) en une piece, faces vers l'exterieur
    vb = [p for row in base for p in row] + [row[0] for row in top] + [row[-1] for row in top]
    o_tl, o_tr = 3 * n, 4 * n
    fb = []
    for i in range(n - 1):
        for j in range(2):
            fb.append(((i + 1) * 3 + j, (i + 1) * 3 + j + 1, i * 3 + j + 1, i * 3 + j))     # vers le bas
        fb.append((i * 3, o_tl + i, o_tl + i + 1, (i + 1) * 3))                            # chant gauche
        fb.append((i * 3 + 2, (i + 1) * 3 + 2, o_tr + i + 1, o_tr + i))                    # chant droit
    for i, sgn in ((0, -1), (n - 1, 1)):                                                   # bouts
        q = [i * 3, i * 3 + 2, o_tr + i, o_tl + i]
        fb.append(tuple(q) if sgn > 0 else tuple(q[::-1]))
    a.keep_normals.add("BoardBase")
    a.faces("BoardBase", vb, fb)
    # filet ambre Neon sur les deux chants (bande fine un peu en saillie)
    for s in (-1, 1):
        vv, ff = [], []
        sel = [y for y in ys if abs(y) <= B_LT - 0.12]
        for y in sel:
            hw, z = board_hw(y) + 0.008, board_z(y)
            vv += [(s * hw, y, z + 0.018), (s * hw, y, z + 0.040)]
        for i in range(len(sel) - 1):
            q = (2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1)
            ff.append(q if s > 0 else q[::-1])
        a.keep_normals.add("Light")
        a.faces("Light", vv, ff)
    # protections de spatule et de talon en fer forge (plaque qui suit le dessus, bord interieur festonne)
    for sgn in (-1, 1):
        sel = [y for y in ys if abs(y) >= B_LT - 0.55]
        sel = sorted(sel, key=lambda y: abs(y))
        vv, ff = [], []
        for k, y in enumerate(sel):
            hw, z = board_hw(y) * 1.004, board_z(y) + B_TH + 0.012
            yy = sgn * abs(y)
            inner = 0.0 if k else 0.0
            vv += [(-hw, yy, z), (hw, yy, z)]
        for i in range(len(sel) - 1):
            q = (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)
            ff.append(q if sgn > 0 else q[::-1])
        a.keep_normals.add("Iron")
        a.faces("Iron", vv, ff)
        # festons de fer (3 petites pointes vers le centre) et 2 rivets de laiton
        y0 = sgn * (B_LT - 0.55)
        for x in (-0.28, 0.0, 0.28):
            a.hull("Iron", [(x - 0.1, y0, B_TH + 0.005), (x + 0.1, y0, B_TH + 0.005), (x, y0 - sgn * 0.16, B_TH + 0.005),
                            (x, y0, B_TH + 0.03)])
        for x in (-0.22, 0.22):
            a.cyl("Brass", 0.035, 0.03, (x, y0 + sgn * 0.12, board_z(y0 + sgn * 0.12) + B_TH + 0.008), seg=6)
    # fixations (avant +15 deg, arriere -6 deg ; pointe du pied vers +X = carre de pointe)
    for yc, ang in ((0.93, 15), (-0.93, -6)):
        binding(a, yc, ang)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Board", (-0.52, -2.68, 0.0), (0.52, 2.68, 0.26))
    return dict(cols=cols, markers={
        "Seat": ((0, 0, B_TH), (1, 0, 0)),
        "Foot_Front": ((0, 0.93, B_TH + 0.06), (1, 0, 0)), "Foot_Back": ((0, -0.93, B_TH + 0.06), (1, 0, 0)),
        "Nose": ((0, 2.6, 0.12), (0, 1, 0)), "Trail": ((0, -2.4, 0.05), (0, -1, 0))},
        attrs={"RidePose": '"Board"', "Rarity": '"Epic"', "SpeedBonus": "0.10"},
        groups_doc=[
        "Snowboard twin de 5,36 studs (1,50 m), taille de 0,89 stud : **dessus en bois peint à la main** (`BoardTop`, UV "
        "dédiées : image `MET_BoardTop_Artisan.png` 512 × 128 en `TextureID` ou `SurfaceAppearance.ColorMap`), semelle et "
        "chants noirs (`BoardBase`), **filet ambre Neon** sur les deux chants (`Light`), **protections de spatule et de talon "
        "en fer forgé** à festons, rivets de laiton (`Iron`, `Brass`).",
        "Fixations « artisan » : embase et contrefort de fer, **dossier en lattes de bois sculpté** (`WoodLight`, texture "
        "déjà envoyée) cerclé de fer, sangles de cuir (`LeatherDark`), boucles de laiton. Angles 15° (avant) et −6° (arrière).",
        "Aucune marque, aucun logo, aucun texte (DEC-050) : motif peint (montagne, edelweiss, volutes de fer forgé, filets de "
        "laiton) dessiné par le script.",
        "Repères : `Seat` (centre du dessus ; l'avatar se tient de profil, regard vers +X Roblox = côté des orteils, attribut "
        "`RidePose` = \"Board\"), `Foot_Front`, `Foot_Back` (centres des fixations), `Nose` (spatule, sens de la glisse = "
        "−Z Roblox), `Trail` (gerbe de neige)."])


def binding(a, yc, ang):
    M = Matrix.Translation((0, yc, B_TH)) @ Matrix.Rotation(R(ang), 4, "Z")
    keys_before = {k: set(b.verts) for k, b in a.bms.items()}
    # embase et chassis de fer
    a.cyl("Iron", 0.27, 0.04, (0, 0, 0), seg=8)
    for s in (-1, 1):
        a.bx("Iron", (-0.42, s * 0.25 - 0.03, 0.0), (0.36, s * 0.25 + 0.03, 0.15))
    # contrefort (demi-anneau au talon)
    pts = [(-0.16 - 0.25 * math.cos(R(t)), 0.25 * math.sin(R(t)), 0.0) for t in range(-90, 91, 30)]
    sweep_rect(a, "Iron", [Vector(p) + Vector((0, 0, 0.10)) for p in pts], 0.05, 0.20, lat=(0, 0, 1), caps=True)
    # dossier : 5 lattes de bois sculpte sur l'arc, inclinees vers l'arriere, cerclees de fer
    for k, t in enumerate(range(-60, 61, 30)):
        th = R(t)
        c = Vector((-0.16 - 0.27 * math.cos(th), 0.27 * math.sin(th), 0.0))
        h = 0.70 - 0.07 * abs(k - 2)
        a.box("WoodLight", (0.06, 0.14, h), tuple(c + Vector((-0.05, 0, 0.20 + h / 2))), rot=(0, R(-10), th))
    arc = [(-0.16 - 0.29 * math.cos(R(t)) - 0.13, 0.29 * math.sin(R(t)), 0.80) for t in range(-70, 71, 35)]
    tube(a, "Iron", arc, 0.035, seg=5, lat=(0, 0, 1))
    # sangles de cuir (cheville, orteils) et boucles de laiton
    for x, hgt, w in ((-0.06, 0.44, 0.19), (0.25, 0.30, 0.13)):
        strap = catmull([(x, -0.28, 0.14), (x, -0.24, hgt * 0.8), (x, 0.0, hgt), (x, 0.24, hgt * 0.8), (x, 0.28, 0.14)], 7)
        sweep_rect(a, "LeatherDark", strap, w, 0.05, lat=(1, 0, 0))
        a.bx("Brass", (x - w / 2 - 0.01, 0.19, hgt * 0.76), (x + w / 2 + 0.01, 0.25, hgt * 0.76 + 0.08))
    # placer la fixation : tous les sommets ajoutes depuis keys_before
    for k, b in a.bms.items():
        old = keys_before.get(k, set())
        for v in b.verts:
            if v not in old:
                v.co = M @ v.co


# =========================================================================================================
# 3. Traineau a chiens (Mythique) : traineau a ridelles de frene, cuir et fourrure, liseré braise, 4 chiens en 2 paires
SL_X = 1.10                     # patins
DOG_X = 0.85                    # ecart lateral des chiens a la ligne de trait
Y_BRIDLE = 5.6
Y_WHEEL, Y_LEAD = 8.3, 12.6     # pivots des chiens (paire de timon, paire de tete)
TUG = Vector((0, -0.45, 1.84))  # anneau de trait du harnais, repere du chien (Blender, studs) : fiche sled-dogs
COLLAR = Vector((0, 0.90, 1.74))


def b_dogsled(a):
    # patins : longue lame de frene, crosse avant en volute, talon releve sous les marchepieds
    for s in (-1, 1):
        x = s * SL_X
        ctrl = [(x, -4.55, 0.42), (x, -4.30, 0.17), (x, -3.6, 0.15), (x, 0.0, 0.15), (x, 3.0, 0.15), (x, 3.9, 0.30),
                (x, 4.55, 0.75), (x, 4.85, 1.30), (x, 4.75, 1.72), (x, 4.45, 1.86), (x, 4.25, 1.70), (x, 4.36, 1.52)]
        path = catmull(ctrl, 22)
        sweep_rect(a, "WoodLight", path, 0.17, 0.24)
        shoe = [p for p in path if p.z < 0.5 and p.y > -4.35]
        sweep_rect(a, "Iron", shoe, 0.12, 0.05, off_u=-0.135)
        # liseré braise le long de la face exterieure du patin (Mythique)
        line = [p + Vector((s * 0.095, 0, 0.02)) for p in path[2:-3:2]]
        sweep_rect(a, "Ember", line, 0.02, 0.06, lat=(1, 0, 0), caps=True)
        # pommeau de laiton au bout de la volute et au talon
        a.ico("Brass", 0.13, tuple(path[-1]), sub=1)
        a.ico("Brass", 0.10, tuple(path[0]), sub=1)
        # marchepied (lattes) sur le talon des patins
        a.bx("Timber", (x - 0.16, -4.25, 0.27), (x + 0.16, -2.75, 0.33))
        for y in (-4.0, -3.5, -3.0):
            a.bx("LeatherDark", (x - 0.17, y - 0.06, 0.33), (x + 0.17, y + 0.06, 0.36))
        # montants : de la lame au plancher puis a la ridelle haute
        for y in (-2.45, -0.65, 1.15, 2.85):
            a.beam("WoodLight", (x, y, 0.27), (x * 0.93, y, 1.78), 0.14, 0.14)
            a.bx("LeatherDark", (x * 0.96 - 0.1, y - 0.1, 0.86), (x * 0.96 + 0.1, y + 0.1, 1.02))   # ligatures
            a.bx("LeatherDark", (x * 0.94 - 0.1, y - 0.1, 1.64), (x * 0.94 + 0.1, y + 0.1, 1.78))
        # ridelles : haute (cintree, qui rejoint la crosse) et basse
        top = catmull([(x * 0.93, -2.75, 1.74), (x * 0.93, 0.0, 1.72), (x * 0.93, 2.9, 1.66), (x * 0.95, 3.9, 1.70),
                       (x, 4.30, 1.66)], 10)
        sweep_rect(a, "WoodLight", top, 0.12, 0.12)
        line2 = [p + Vector((0, 0, 0.075)) for p in top[:-2:2]]
        sweep_rect(a, "Ember", line2, 0.05, 0.025, caps=True)                                  # liseré sur la ridelle
        a.beam("WoodLight", (x * 0.95, -2.6, 1.30), (x * 0.95, 3.0, 1.30), 0.08, 0.08)
    # plancher a lattes, traverses
    for x in np.linspace(-0.88, 0.88, 6):
        a.bx("WoodLight", (x - 0.12, -2.65, 0.90), (x + 0.12, 3.15, 0.97))
    for y in (-2.45, -0.65, 1.15, 2.85):
        a.beam("Timber", (-SL_X, y, 0.84), (SL_X, y, 0.84), 0.12, 0.12)
    # dossier du passager (planches) et fourrure jetee dans la caisse
    for z in (1.15, 1.45, 1.75):
        a.bx("WoodLight", (-0.98, -2.62, z - 0.12), (0.98, -2.50, z + 0.12))
    a.box("Fur", (1.86, 4.2, 0.22), (0, -0.35, 1.06), bevel=0.08, smooth=True)
    a.box("Fur", (1.80, 0.32, 0.95), (0, -2.33, 1.47), rot=(R(-8), 0, 0), bevel=0.1, smooth=True)
    a.box("Fur", (1.70, 0.9, 0.30), (0, 2.3, 1.11), bevel=0.1, smooth=True)                 # sac a l'avant
    # guidon (arceau du meneur) : 2 montants inclines vers l'arriere + arc ; poignee de cuir ; lanternes de braise
    for s in (-1, 1):
        tube(a, "WoodLight", catmull([(s * SL_X * 0.93, -2.55, 0.90), (s * 0.98, -2.95, 2.2), (s * 0.90, -3.20, 3.25)], 6),
             0.085, seg=6, lat=(1, 0, 0))
    bow = catmull([(-0.90, -3.20, 3.25), (-0.62, -3.30, 3.52), (0.0, -3.34, 3.62), (0.62, -3.30, 3.52), (0.90, -3.20, 3.25)], 11)
    tube(a, "WoodLight", bow, 0.09, seg=6, lat=(0, 1, 0))
    tube(a, "LeatherDark", catmull([(-0.42, -3.32, 3.58), (0.0, -3.35, 3.65), (0.42, -3.32, 3.58)], 5), 0.115, seg=6, lat=(0, 1, 0))
    sweep_rect(a, "Ember", [p + Vector((0, 0.0, 0.10)) for p in bow[1:-1:2]], 0.06, 0.025, lat=(0, 1, 0))
    for s in (-1, 1):
        lan = Vector((s * 1.02, -3.05, 2.55))
        a.cyl("Iron", 0.15, 0.06, tuple(lan + Vector((0, 0, -0.28))), seg=6)
        a.cyl("Ember", 0.10, 0.36, tuple(lan + Vector((0, 0, -0.22))), seg=6)
        for k in range(4):
            th = R(45 + 90 * k)
            a.beam("Iron", tuple(lan + Vector((0.13 * math.cos(th), 0.13 * math.sin(th), -0.24))),
                   tuple(lan + Vector((0.13 * math.cos(th), 0.13 * math.sin(th), 0.16))), 0.03, 0.03)
        a.cone("Iron", 0.17, 0.20, tuple(lan + Vector((0, 0, 0.14))), seg=6)
        a.beam("Iron", tuple(lan + Vector((-s * 0.12, 0, 0.30))), (s * 0.90, -3.05, 2.75), 0.04, 0.04)
    # etrave (pare-chocs) devant les crosses
    brush = catmull([(-SL_X, 4.45, 0.62), (-0.85, 5.05, 0.60), (0.0, 5.30, 0.60), (0.85, 5.05, 0.60), (SL_X, 4.45, 0.62)], 11)
    tube(a, "WoodLight", brush, 0.085, seg=6, lat=(0, 0, 1))
    # bride : 2 cordes du plancher a l'anneau de laiton, ligne de trait, traits et colliers des 4 chiens (groupe Gangline)
    a.group = "Gangline"
    ring = Vector((0, Y_BRIDLE, 1.05))
    for s in (-1, 1):
        tube(a, "Rope", [(s * 0.80, 3.05, 0.95), (s * 0.4, 4.4, 1.0), tuple(ring + Vector((s * 0.06, -0.08, 0)))], 0.045, seg=5)
    a.cyl("Brass", 0.13, 0.05, tuple(ring), rot=(R(90), 0, 0), seg=8)
    y_end = Y_LEAD + COLLAR.y
    gl = [ring + Vector((0, 0.1, 0)), Vector((0, Y_WHEEL - 2.3, 1.15)), Vector((0, Y_WHEEL + COLLAR.y, 1.30)),
          Vector((0, Y_LEAD - 2.3, 1.20)), Vector((0, y_end, 1.40))]
    tube(a, "Rope", catmull(gl, 14), 0.05, seg=5)
    for yp in (Y_WHEEL, Y_LEAD):
        for s in (-1, 1):
            tug = Vector((s * DOG_X, yp, 0)) + TUG
            col = Vector((s * DOG_X, yp, 0)) + COLLAR
            tube(a, "Rope", catmull([(0, yp - 2.25, 1.17), (s * 0.45, yp - 1.4, 1.45), tuple(tug + Vector((-s * 0.04, -0.06, 0)))], 5),
                 0.04, seg=5)
            tube(a, "Rope", [(0, yp + COLLAR.y, 1.33 if yp == Y_WHEEL else 1.40), tuple(col + Vector((-s * 0.22, 0, -0.05)))], 0.035, seg=5)
    a.group = None
    S.center_box(a)
    cols = V.Cols()
    cols.add("Hull", (-1.25, -4.55, 0.0), (1.25, 5.35, 1.8))
    cols.add("Bow", (-1.05, -3.4, 1.8), (1.05, -2.9, 3.7))
    marks = {"Seat": ((0, -3.55, 0.36), (0, 1, 0)), "Passenger": ((0, -1.3, 1.18), (0, 1, 0)),
             "Runner_FL": ((-SL_X, 3.0, 0.0), (0, 1, 0)), "Runner_FR": ((SL_X, 3.0, 0.0), (0, 1, 0)),
             "Runner_BL": ((-SL_X, -4.2, 0.0), (0, 1, 0)), "Runner_BR": ((SL_X, -4.2, 0.0), (0, 1, 0)),
             "Bridle": (tuple(ring), (0, 1, 0)),
             "Embers_L": ((-SL_X, -4.5, 0.25), (0, -1, 0)), "Embers_R": ((SL_X, -4.5, 0.25), (0, -1, 0)),
             "Embers_Lantern": ((0, -3.05, 2.6), None)}
    for tag, yp in (("W", Y_WHEEL), ("L", Y_LEAD)):
        for sd, s in (("L", -1), ("R", 1)):
            marks[f"Dog_{tag}{sd}"] = ((s * DOG_X, yp, 0.0), (0, 1, 0))
            marks[f"Tug_{tag}{sd}"] = (tuple(Vector((s * DOG_X, yp, 0)) + TUG), (0, -1, 0))
    return dict(cols=cols, markers=marks, sep_hosts={"Embers_": "Embers"},
                attrs={"RidePose": '"Stand"', "Rarity": '"Mythic"', "SpeedBonus": "0.20", "DogModel": '"MET_Animal_SledDog_Run"'},
                groups_doc=[
        "Traîneau à ridelles (toboggan nordique) de 2,8 m de long sans l'attelage : **patins de frêne** à crosse avant en "
        "volute et pommeaux de **laiton**, ferrures (`Iron`), 8 montants à **ligatures de cuir** (`LeatherDark`), ridelles "
        "haute (cintrée jusqu'à la crosse) et basse, plancher à 6 lattes, dossier du passager, **peau de fourrure** jetée "
        "dans la caisse et sac à l'avant (`Fur`), marchepieds du meneur, arceau de conduite à poignée de cuir, étrave.",
        "**Signature Mythique** (Art Bible §55.2) : **liseré braise Neon #E8343F** (`Ember`) le long des patins, des "
        "ridelles et de l'arceau, **2 lanternes de fer à cœur de braise** sur l'arceau ; braises (particules, code) aux "
        "repères `Embers_L`, `Embers_R` (talons des patins) et `Embers_Lantern`, sous une Part **séparée** `Embers`.",
        "Groupe `Gangline` (`MET_Glisse_DogSled_A_Gangline_Rope`, `_Gangline_Brass`) : bride, anneau de laiton, ligne de trait, "
        "4 traits et 4 lignes de cou, **à la place exacte** des harnais de 4 chiens `MET_Animal_SledDog_Run` posés aux repères "
        "`Dog_WL`, `Dog_WR` (paire de timon) et `Dog_LL`, `Dog_LR` (paire de tête) : `chien:PivotTo(traineau.Markers.Dog_WL.WorldCFrame)`. "
        "Le code peut cacher le groupe quand le traîneau est exposé sans chiens.",
        "Repères : `Seat` (meneur debout sur les marchepieds, attribut `RidePose` = \"Stand\"), `Passenger` (hanches du "
        "passager assis dans la caisse, capacité *Passager*), `Runner_FL/FR/BL/BR` (contact des patins), `Bridle` (anneau), "
        "`Dog_*` (pivot de chaque chien, regard vers l'avant), `Tug_*` (anneau de trait du harnais de chaque chien). "
        "Collisions : `Hull` (caisse et patins, sans l'attelage) et `Bow` (arceau)."])


SPECS = [
    dict(name=PFX + "Luge_A", builder=b_luge, folder="Glisse", budget=1300, file="luge_a", short="Luge en bois (Rare)"),
    dict(name=PFX + "Snowboard_A", builder=b_snowboard, folder="Glisse", budget=1500, file="snowboard_a",
         short="Snowboard artisan (Épique)"),
    dict(name=PFX + "DogSled_A", builder=b_dogsled, folder="Glisse", budget=3600, file="dogsled_a",
         short="Traîneau à chiens (Mythique)"),
]
ROLE = {PFX + "Luge_A": "Luge en bois (Rare, +5 %) : frêne cintré, sangles tissées, plaid",
        PFX + "Snowboard_A": "Snowboard artisan (Épique, +10 %) : bois peint, fer forgé, cuir, laiton, filet ambre",
        PFX + "DogSled_A": "Traîneau à chiens (Mythique, +20 %, *Passager*) : liseré braise, attelage de 4 chiens"}


# =========================================================================================================
# Image du dessus du snowboard (512 x 128) : bois de noyer, motif peint a la main, aucun texte ni logo
def tex_board():
    w, h = 512, 128
    X, Y = T.grid(w, h)
    rng = np.random.default_rng(97)
    c = T.canvas(w, h, "6E4A2E")
    n1 = T.value_noise(w, h, 6, 3, rng, 3)
    grain = np.sin(Y * 0.55 + n1 * 9.0 + np.sin(X * 0.02) * 2.0)
    c *= (0.90 + 0.10 * grain)[..., None]
    c *= (0.95 + 0.08 * T.value_noise(w, h, 40, 8, rng, 2))[..., None]
    # position (studs) de chaque pixel : u le long (talon -> spatule), v en travers
    yb = (X / w) * 2 * B_LT - B_LT
    xb = (Y / h - 0.5) * 2 * B_HT
    hw = np.vectorize(board_hw)(yb)
    edge = hw - np.abs(xb)
    T.blend(c, (np.abs(edge - 0.06) < 0.012).astype(np.float32), "C9A25E")          # filet de laiton
    T.blend(c, (np.abs(edge - 0.10) < 0.008).astype(np.float32), "1D1C1F")          # filet de fer
    # panneau central (entre les fixations) : montagne peinte, soleil de laiton, cadre de volutes
    cx, cy = 256.0, 64.0
    T.blend(c, ((np.abs(X - cx) < 46) & (np.abs(Y - cy) < 44)).astype(np.float32) * 0.85, "E8DFC9")
    mt = [(214, 22), (246, 40), (262, 30), (294, 64), (262, 98), (246, 88), (214, 106)]
    T.blend(c, T.poly_mask(X, Y, mt).astype(np.float32), "5C6B7E")
    snow = [(262, 30), (294, 64), (262, 98), (276, 80), (270, 64), (278, 48)]
    T.blend(c, T.poly_mask(X, Y, snow).astype(np.float32), "F6F3EA")
    T.stroke(c, X, Y, mt, 2.0, "1D1C1F")
    T.disc(c, X, Y, 286, 92, 7, "C9A25E")
    T.ring(c, X, Y, 286, 92, 10, 1.5, "C9A25E")
    for (ax, ay) in ((212, 22), (300, 22), (212, 106), (300, 106)):
        sx = 1 if ax < cx else -1
        sy = 1 if ay < cy else -1
        pts = []
        for k in range(26):
            t = k / 25
            ang = t * 2.4 * math.pi
            r = 14 * (1 - t) + 2
            pts.append((ax + sx * (16 - r * math.cos(ang)), ay + sy * (6 + r * math.sin(ang) * 0.8)))
        T.stroke(c, X, Y, pts, 2.2, "1D1C1F")
    T.stroke(c, X, Y, [(210, 20), (302, 20), (302, 108), (210, 108), (210, 20)], 1.6, "1D1C1F")
    # edelweiss peints vers la spatule et vers le talon (a l'abri des fixations)
    for ex in (60.0, 452.0):
        for k in range(9):
            th = 2 * math.pi * k / 9
            d = np.array([math.cos(th), math.sin(th)])
            pet = []
            for j in range(10):
                tt = j / 9
                along = 3 + 17 * tt
                wid = 5.0 * math.sin(math.pi * tt) + 0.6
                pet.append((ex + d[0] * along - d[1] * wid, 64 + d[1] * along + d[0] * wid))
            for j in range(9, -1, -1):
                tt = j / 9
                along = 3 + 17 * tt
                wid = 5.0 * math.sin(math.pi * tt) + 0.6
                pet.append((ex + d[0] * along + d[1] * wid, 64 + d[1] * along - d[0] * wid))
            T.blend(c, T.poly_mask(X, Y, pet).astype(np.float32), "F1ECE0")
            T.stroke(c, X, Y, pet + [pet[0]], 0.9, "8C7A5E", alpha=0.7)
        for k in range(7):
            th = 2 * math.pi * k / 7
            T.disc(c, X, Y, ex + 3.5 * math.cos(th), 64 + 3.5 * math.sin(th), 2.6, "D9B44A")
        # volutes de fer forge de part et d'autre de la fleur
        for sx in (-1, 1):
            pts = []
            for k in range(30):
                t = k / 29
                ang = t * 2.6 * math.pi
                r = 16 * (1 - t) + 2
                pts.append((ex + sx * (30 + r * math.cos(ang)), 64 + r * math.sin(ang) * 0.9))
            T.stroke(c, X, Y, pts, 2.2, "1D1C1F")
    # vernis : leger voile chaud
    c = c * 0.97 + T.hexf("8A5A34") * 0.03
    return c


def board_uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) == "BoardTop":
            me = ob.data
            uvl = me.uv_layers.active or me.uv_layers.new(name="UVMap")
            for loop in me.loops:
                co = me.vertices[loop.vertex_index].co
                u = (co.y / U + B_LT) / (2 * B_LT)
                v = co.x / U / (2 * B_HT) + 0.5
                uvl.data[loop.index].uv = (min(1, max(0, u)), min(1, max(0, v)))


T.add_uv_hook(board_uv_hook)
BOARD_PNG = os.path.join(TEXDIR, "MET_BoardTop_Artisan.png")
os.makedirs(TEXDIR, exist_ok=True)
T.save_png(tex_board(), BOARD_PNG)
print(f"TEX {os.path.relpath(BOARD_PNG, root)} 512x128", flush=True)
# Image deja envoyee le 2026-12-09 (import-glisse, Studio Director) : la finition la pose en TextureID sur `_BoardTop`
# (couleur blanche), au lieu de la pose a la main constatee a l'import.
V.TEXTURE_IDS["BoardTop"] = ("109238290921235", "MET_BoardTop_Artisan.png, envoyée le 2026-12-09")

GLOW = {"Light": ("FFB65C", 2.2), "Ember": ("E8343F", 3.0)}


def preview_after(built):
    m = T.image_mat("M_BoardTop_Artisan", BOARD_PNG, rough=0.4)
    for b in built:
        for o in b["objs"]:
            if T.key_of(o) == "BoardTop":
                o.data.materials[0] = m


if __name__ == "__main__":
    import glisse_dog as GD

    def render(sc, built, mdir):
        out = [f"assets/models/{CAT}/" + L.render_sheet(root, sc, built, mdir, "gl_tmp", "glisse_sheet.png",
                                                         "Luge (Rare), snowboard (Épique), traîneau (Mythique) · avatar de 5 studs",
                                                         cols_n=2, glow=GLOW, after_materials=preview_after)]
        # gros plan du dessus du snowboard
        board = next(b for b in built if b["spec"]["file"] == "snowboard_a")
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = bb is not board or o.name.endswith("_Anchor")
        p1 = C.shot(sc, (-0.7, -2.8, 0), (0.7, 2.8, 1.0), os.path.join(mdir, "gl_tmp_top.png"),
                    label="Dessus peint (MET_BoardTop_Artisan.png) et fixations", res=(900, 520), samples=48,
                    direction=(0.15, 0.0001, 1.0), lens=60, zoom=1.0)
        p2 = C.shot(sc, (-0.7, -1.4, 0), (0.7, 1.4, 1.0), os.path.join(mdir, "gl_tmp_bind.png"),
                    label="Fixations : bois sculpté, fer forgé, cuir, laiton ; filet ambre", res=(900, 520), samples=48,
                    direction=(1.0, 0.6, 0.55), lens=60, zoom=1.0)
        S.save_grid([p1, p2], 2, os.path.join(mdir, "glisse_board_top.png"))
        out.append(f"assets/models/{CAT}/glisse_board_top.png")
        for bb in built:
            for o in bb["objs"]:
                o.hide_render = o.name.endswith("_Anchor")
        return out

    models = V.run_pipeline(root, "model_glisse.py", "glisse", "Échelle de la glisse, lot A", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="échelle de la glisse", category=CAT, fiche_prefix="import", finish_prefix="finish")
    dog = GD.run(root, DO_RENDER, sled_fbx=f"assets/models/{CAT}/dogsled_a.fbx", luge_fbx=f"assets/models/{CAT}/luge_a.fbx",
                 board_fbx=f"assets/models/{CAT}/snowboard_a.fbx", board_png=BOARD_PNG,
                 dog_marks={f"Dog_{t}{s}": ((-DOG_X if s == "L" else DOG_X), (Y_WHEEL if t == "W" else Y_LEAD))
                            for t in "WL" for s in "LR"})
    GD.write_fiche(root, models, dog, ROLE)
    print(f"GLISSE_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)} dog_ok={dog['ok']}", flush=True)
