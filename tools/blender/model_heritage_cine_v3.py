# model_heritage_cine_v3.py : lot v3 de la cinematique « L'heritage d'Emile » (2026-12-09, retour du createur :
# « la modelisation n'est pas la », decors cubiques, tete d'Emile « buggee »).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_heritage_cine_v3.py -- <racine> [--no-render]
#
# Produit (sans toucher aux FBX deja envoyes du lot d'origine) :
#   assets/models/heritage_cine/lever_cabin_new.fbx, booth_closed.fbx, bench_old.fbx (+ _parts.json)
#   assets/models/heritage_cine/emile_old_r15_v2.fbx, emile_young_r15_v2.fbx (+ _parts.json, rig_*_v2.json)
#   assets/blender/heritage_cine/heritage_cine_v3.blend
#   assets/models/heritage_cine/heritage_cine_v3_sheet.png (planche avec avatar de 5 studs, gros plans des tetes)
#   sections ajoutees (idempotent) a tools/blender/finish_heritage_cine_studio.luau,
#   tools/blender/finish_heritage_cine_rigs_studio.luau et docs/reports/import-heritage-cine-2026-12-09.md
#
# Choix :
#  - Cabane du levier : vraie cabane de commande (soubassement en pierre, bardage a planches et couvre-joints, poteaux
#    d'angle, toit a deux pans enneige dont le debord avant sur jambes de force sert d'auvent au levier, porte laterale,
#    fenetre encadree). Le coffret, le levier et la lampe sont REPRIS a l'identique de MET_Cine_Lever_New (memes
#    reperes, memes attributs, memes noms de groupes `_Lever_`, `_Lamp_`) : le code de la scene ne change pas.
#  - Tetes d'Emile v2 : la « bande noire » venait (jeune) des lunettes de soleil modelisees et (age) d'une fente de peau
#    en retrait, dans l'ombre, entre l'echarpe remontee sur le nez et le bonnet bas, avec des yeux enfonces sous la
#    surface du visage. Nouvelles tetes : yeux (blanc, iris, paupiere), sourcils, nez, bouche, moustache et barbe
#    blanches courtes (age), echarpe SOUS le menton. Meme boite englobante de la tete au 1/1000 de stud (controle
#    imprime) : memes tailles, memes centres, donc memes articulations (rig_*.json) que la v1.
#  - Meme atlas (rbxassetid://115343121218772) : seules des cases existantes sont utilisees (Skin, HairWhite, Eye, ...).
import bpy, bmesh, sys, os, math, json
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
sys.MET_IMPORT_ONLY = True
import model_heritage_cine as H
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
DATE = "2026-12-09"
CAT = "heritage_cine"
MDIR = os.path.join(ROOT, "assets", "models", CAT)
BDIR = os.path.join(ROOT, "assets", "blender", CAT)
SCRIPT = "model_heritage_cine_v3.py"
ATLAS_ID = "rbxassetid://115343121218772"
TANH = math.tan


# =========================================================================================================
# OUTILS
def rounded_profile(w, t, r, seg=3):
    """Rectangle arrondi (u, v) centre : w le long de u, t le long de v, rayon r."""
    pts = []
    for cx, cy, a0 in ((w / 2 - r, t / 2 - r, 0), (-w / 2 + r, t / 2 - r, 90), (-w / 2 + r, -t / 2 + r, 180),
                       (w / 2 - r, -t / 2 + r, 270)):
        for k in range(seg + 1):
            a = R(a0 + 90 * k / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def slat_x(a, key, x0, x1, y, z, w, t, ang, r=None):
    """Latte arrondie le long de X ; section w x t tournee de ang (radians) dans le plan YZ."""
    r = r if r is not None else min(w, t) * 0.42
    ca, sa = math.cos(ang), math.sin(ang)
    prof = [(y + u * ca - v * sa, z + u * sa + v * ca) for u, v in rounded_profile(w, t, r)]
    vs = a.prism_x(key, prof, x0, x1)
    b = a.bm(key)
    for f in {f for v in vs for f in v.link_faces}:
        f.smooth = True
    a.tag(key, vs, Vector((1, 0, 0)))
    return vs


def tagged(a, key, vs, g):
    a.tag(key, vs, Vector(g))
    return vs


def split_segments(x, segs, holes, w):
    for hx0, hx1, hz0, hz1 in holes:
        if hx0 - w / 2 < x < hx1 + w / 2:
            out = []
            for s0, s1 in segs:
                if s1 <= hz0 or s0 >= hz1:
                    out.append((s0, s1))
                else:
                    if s0 < hz0:
                        out.append((s0, hz0))
                    if s1 > hz1:
                        out.append((hz1, s1))
            segs = out
    return segs


def battens_y(a, key, face_y, sgn, xs, z0, ztop, holes=(), w=0.16, d=0.08):
    """Couvre-joints verticaux sur un mur face a +Y (sgn = 1) ou -Y (sgn = -1), plan y = face_y."""
    for x in xs:
        for s0, s1 in split_segments(x, [(z0, ztop(x))], holes, w):
            if s1 - s0 > 0.25:
                y0, y1 = (face_y, face_y + d) if sgn > 0 else (face_y - d, face_y)
                a.bx(key, (x - w / 2, y0, s0), (x + w / 2, y1, s1), grain=(0, 0, 1), bevel=0.02)


def battens_x(a, key, face_x, sgn, ys, z0, ztop, holes=(), w=0.16, d=0.08):
    for y in ys:
        for s0, s1 in split_segments(y, [(z0, ztop(y))], holes, w):
            if s1 - s0 > 0.25:
                x0, x1 = (face_x, face_x + d) if sgn > 0 else (face_x - d, face_x)
                a.bx(key, (x0, y - w / 2, s0), (x1, y + w / 2, s1), grain=(0, 0, 1), bevel=0.02)


def frange(a0, a1, step):
    out, x = [], a0
    while x <= a1 + 1e-6:
        out.append(round(x, 4))
        x += step
    return out


def pan_profiles(s, half, ov, zr, tanp, tv, snow):
    """Profils (u, z) d'un pan de toit (u = distance au faitage, signe s) et de sa couche de neige a levre arrondie."""
    xe = half + ov
    roof = [(0.0, zr), (s * xe, zr - xe * tanp), (s * xe, zr - xe * tanp + tv), (0.0, zr + tv)]
    top_e = zr + tv - xe * tanp
    sn = [(0.0, zr + tv - 0.02), (s * (xe + 0.10), top_e - 0.09), (s * (xe + 0.17), top_e + 0.08),
          (s * (xe - 0.06), top_e + 0.06 * tanp + snow), (0.0, zr + tv + snow)]
    return roof, sn


def gable_roof(a, axis, half, ov, eave, pitch, l0, l1, tv=0.22, snow=0.30, cap_r=0.26, roof_key="Roof"):
    """Toit a deux pans enneige. axis = axe du faitage ('Y' : pans vers +-X ; 'X' : pans vers +-Y).
    Renvoie (zr = sous-face au faitage, tanp, sommet)."""
    tanp = TANH(R(pitch))
    tvv = tv / math.cos(R(pitch))
    zr = eave + half * tanp
    rot = (0, 0, 0) if axis == "Y" else (0, 0, R(90))
    mid = (l0 + l1) / 2
    loc = (0, mid, 0) if axis == "Y" else (mid, 0, 0)
    for s in (-1, 1):
        rp, sp = pan_profiles(s, half, ov, zr, tanp, tvv, snow)
        a.prism(roof_key, rp, l1 - l0, loc, rot=rot, bevel=0.03)
        a.prism("Snow", sp, l1 - l0 - 0.1, loc, rot=rot, bevel=0.09, smooth=True)
    cz = zr + tvv + snow - 0.06
    if axis == "Y":
        a.cyl("Snow", cap_r, l1 - l0 - 0.1, (0, l0 + 0.05, cz), rot=(R(-90), 0, 0), seg=10)
    else:
        a.cyl("Snow", cap_r, l1 - l0 - 0.1, (l0 + 0.05, 0, cz), rot=(0, R(90), 0), seg=10)
    return zr, tanp, cz + cap_r


def quoins(a, corners, z0, z1, hs=0.42):
    """Pierres d'angle alternees sur un soubassement (relief sur la texture de pierre)."""
    k = 0
    z = z0
    while z + hs <= z1 + 1e-6:
        for (x, y, sx, sy) in corners:
            lx, ly = (0.78, 0.5) if k % 2 == 0 else (0.5, 0.78)
            a.bx("Stone", (x - (lx if sx > 0 else 0.06), y - (ly if sy > 0 else 0.06), z),
                 (x + (0.06 if sx > 0 else lx), y + (0.06 if sy > 0 else ly), z + hs - 0.03), bevel=0.07)
        z += hs
        k += 1


# =========================================================================================================
# 1. CABANE DU LEVIER (studs, +Y Blender = facade = -Z Roblox)
CAB_W = 2.9          # demi-largeur exterieure des murs
CAB_YF, CAB_YB = 0.0, -3.9
CAB_PL = 0.9         # dessus du soubassement de pierre
CAB_EAVE = 7.4
CAB_PITCH = 25.0


def lever_cabin(a, state="New"):
    W, YF, YB, PL, EAVE = CAB_W, CAB_YF, CAB_YB, CAB_PL, CAB_EAVE
    t = 0.3
    gz = (0, 0, 1)
    # --- soubassement de pierre, lisse basse, pierres d'angle
    a.bx("Stone", (-W - 0.1, YB - 0.1, 0.0), (W + 0.1, YF + 0.1, PL), bevel=0.06)
    quoins(a, [(-W - 0.1, YB - 0.1, -1, -1), (W + 0.1, YB - 0.1, 1, -1), (-W - 0.1, YF + 0.1, -1, 1),
               (W + 0.1, YF + 0.1, 1, 1)], 0.0, PL)
    a.bx("WoodLight", (-W - 0.16, YB - 0.16, PL), (W + 0.16, YF + 0.16, PL + 0.16), bevel=0.04, grain=(1, 0, 0))
    z0 = PL + 0.16
    # --- murs (planches verticales) : facade percee de la fenetre, cote +X perce de la porte
    WIN = (0.9, 2.5, 4.4, 6.2)
    for mn, mx in (((-W, YF - t, z0), (WIN[0], YF, EAVE)), ((WIN[1], YF - t, z0), (W, YF, EAVE)),
                   ((WIN[0], YF - t, z0), (WIN[1], YF, WIN[2])), ((WIN[0], YF - t, WIN[3]), (WIN[1], YF, EAVE))):
        a.bx("WoodDark", mn, mx, grain=gz)
    a.bx("WoodDark", (-W, YB, z0), (W, YB + t, EAVE), grain=gz)
    a.bx("WoodDark", (-W, YB, z0), (-W + t, YF, EAVE), grain=gz)
    DOOR = (-3.15, -0.75, z0, 6.75)     # y0, y1, z0, z1 (cote +X)
    for mn, mx in (((W - t, YB, z0), (W, DOOR[0], EAVE)), ((W - t, DOOR[1], z0), (W, YF, EAVE)),
                   ((W - t, DOOR[0], DOOR[3]), (W, DOOR[1], EAVE))):
        a.bx("WoodDark", mn, mx, grain=gz)
    # pignons avant et arriere (planches verticales)
    tanp = TANH(R(CAB_PITCH))
    zr = EAVE + W * tanp
    for y0 in (YF - t, YB):
        tagged(a, "WoodDark", a.prism_y("WoodDark", [(-W, EAVE), (W, EAVE), (0.0, zr)], y0, y0 + t), gz)
    # couvre-joints
    gtop = lambda x: EAVE + (W - abs(x)) * tanp - 0.12
    xs = frange(-2.4, 2.4, 0.8)
    battens_y(a, "WoodDark", YF, 1, xs, z0, gtop, holes=[(0.72, 2.68, 4.2, 6.55), (-1.4, 0.2, 2.5, 5.1)])
    battens_y(a, "WoodDark", YB, -1, xs, z0, gtop)
    battens_x(a, "WoodDark", -W, -1, frange(-3.2, -0.6, 0.86), z0, lambda y: EAVE - 0.1)
    # poteaux d'angle (cadres d'angle) en bois clair chanfreine
    for x in (-W, W):
        for y in (YB, YF):
            sx, sy = (1 if x > 0 else -1), (1 if y > YB + 0.1 else -1)
            a.bx("WoodLight", (x - (0.4 if sx > 0 else 0.1), y - (0.4 if sy > 0 else 0.1), z0),
                 (x + (0.1 if sx > 0 else 0.4), y + (0.1 if sy > 0 else 0.4), EAVE + 0.05), bevel=0.06, grain=gz)
    # --- fenetre de facade : chambranle, larmier, appui enneige, chassis a croisillon, vitre sombre
    x0, x1, wz0, wz1 = WIN
    for mn, mx in (((x0 - 0.18, YF, wz1), (x1 + 0.18, YF + 0.14, wz1 + 0.22)),
                   ((x0 - 0.18, YF, wz0), (x0, YF + 0.14, wz1)), ((x1, YF, wz0), (x1 + 0.18, YF + 0.14, wz1))):
        a.bx("WoodLight", mn, mx, bevel=0.035)
    a.bx("Timber", (x0 - 0.3, YF, wz1 + 0.22), (x1 + 0.3, YF + 0.26, wz1 + 0.32), bevel=0.03, grain=(1, 0, 0))
    a.bx("WoodLight", (x0 - 0.3, YF - 0.05, wz0 - 0.17), (x1 + 0.3, YF + 0.4, wz0), bevel=0.04, grain=(1, 0, 0))
    a.prism("Snow", [(x0 - 0.22, wz0 - 0.01), (x1 + 0.22, wz0 - 0.01), (x1 + 0.14, wz0 + 0.13),
                     (x0 - 0.12, wz0 + 0.12)], 0.36, (0, YF + 0.19, 0), bevel=0.05, smooth=True)
    for mn, mx in (((x0, YF - 0.25, wz0), (x1, YF - 0.12, wz0 + 0.12)), ((x0, YF - 0.25, wz1 - 0.12), (x1, YF - 0.12, wz1)),
                   ((x0, YF - 0.25, wz0), (x0 + 0.12, YF - 0.12, wz1)), ((x1 - 0.12, YF - 0.25, wz0), (x1, YF - 0.12, wz1)),
                   ((1.66, YF - 0.23, wz0), (1.74, YF - 0.13, wz1)), ((x0, YF - 0.23, 5.26), (x1, YF - 0.13, 5.34))):
        a.bx("WoodLight", mn, mx, bevel=0.02)
    a.bx("GlassDark", (x0, YF - 0.27, wz0), (x1, YF - 0.23, wz1))
    # --- porte laterale (+X) : chambranle, vantail a planches et echarpe en Z, pentures, poignee, marche de pierre
    y0, y1, dz0, dz1 = DOOR
    for mn, mx in (((W, y0 - 0.26, dz0), (W + 0.14, y0, dz1 + 0.24)), ((W, y1, dz0), (W + 0.14, y1 + 0.26, dz1 + 0.24)),
                   ((W, y0 - 0.26, dz1), (W + 0.14, y1 + 0.26, dz1 + 0.24))):
        a.bx("WoodLight", mn, mx, bevel=0.035)
    a.bx("Timber", (W, y0 - 0.36, dz1 + 0.24), (W + 0.26, y1 + 0.36, dz1 + 0.34), bevel=0.03, grain=(0, 1, 0))
    bw = (y1 - y0) / 3
    for i in range(3):
        a.bx("Timber", (W - 0.2, y0 + i * bw + 0.02, dz0), (W - 0.08 + 0.015 * (i % 2), y0 + (i + 1) * bw - 0.02, dz1),
             bevel=0.025, grain=gz)
    for zz in (dz0 + 0.7, dz1 - 0.9):
        a.bx("WoodLight", (W - 0.08, y0 + 0.1, zz - 0.17), (W - 0.0, y1 - 0.1, zz + 0.17), bevel=0.03, grain=(0, 1, 0))
    a.beam("WoodLight", (W - 0.04, y1 - 0.35, dz0 + 0.95), (W - 0.04, y0 + 0.35, dz1 - 1.1), 0.08, 0.32, bevel=0.02)
    a.group = "Box"
    for zz in (dz0 + 0.7, dz1 - 0.9):
        a.bx("Iron", (W + 0.0, y1 - 1.5, zz - 0.06), (W + 0.04, y1 - 0.05, zz + 0.06))
    a.cyl("Iron", 0.07, 0.2, (W, y0 + 0.35, 3.9), rot=(0, R(90), 0), seg=8)
    a.uvsphere("Iron", 0.09, (W + 0.22, y0 + 0.35, 3.9), seg=8, rings=5)
    a.group = None
    a.bx("Stone", (W + 0.1, y0 - 0.1, 0.0), (W + 0.68, y1 + 0.1, PL - 0.04), bevel=0.07)
    a.prism("Snow", [(y0 - 0.05, PL - 0.06), (y0 + 0.75, PL - 0.06), (y0 + 0.45, PL + 0.1), (y0, PL + 0.08)], 0.5,
            (W + 0.4, 0, 0), rot=(0, 0, R(90)), bevel=0.05, smooth=True)
    # --- toit a deux pans (faitage le long de Y) : debord avant 2,6 studs = auvent au-dessus du levier
    zr, tanp, top = gable_roof(a, "Y", W, 0.55, EAVE, CAB_PITCH, YB - 0.45, 2.6)
    # rives (planches de bord) avant et arriere, pannes debordantes, sablieres, jambes de force
    xe = W + 0.55
    for yy, s in ((2.6, 1), (YB - 0.45, -1)):
        for sx in (-1, 1):
            a.beam("WoodLight", (0.0, yy + s * 0.07, zr + 0.02), (sx * xe, yy + s * 0.07, zr - xe * tanp + 0.02), 0.14, 0.42,
                   bevel=0.03)
    for px in (0.0, -1.5, 1.5, -2.72, 2.72):
        zt = zr - abs(px) * tanp
        a.bx("Timber", (px - 0.15, YB - 0.4, zt - 0.34), (px + 0.15, 2.78, zt), bevel=0.04, grain=(0, 1, 0))
    for sx in (-1, 1):
        zp = zr - 2.72 * tanp - 0.34
        a.beam("Timber", (sx * 2.72, YF + 0.05, 5.9), (sx * 2.72, 1.75, zp + 0.05), 0.2, 0.2, bevel=0.03)
    # glacons sous les rives laterales, conduit de poele (repere de fumee)
    for sx in (-1, 1):
        V.icicles_y(a, YB - 0.2, 2.3, sx * (xe + 0.06), zr - xe * tanp + 0.02, 9, hmax=0.85, seed=3 + sx)
    cx, cy = -1.55, -2.5
    zroof = zr - abs(cx) * tanp + 0.24
    a.group = "Box"
    a.cyl("Iron", 0.2, 9.32 - (zroof - 0.3), (cx, cy, zroof - 0.3), seg=10)
    a.cone("Iron", 0.36, 0.26, (cx, cy, 9.32), seg=10, rtop=0.06)
    a.group = None
    a.cyl("Snow", 0.27, 0.12, (cx, cy, zroof + 0.22), seg=10, r2=0.21)
    # --- plancher (terrasse de planches) ou se tient Emile, congeres
    a.bx("Timber", (-2.6, 0.2, 0.0), (-2.3, 3.5, 0.07))
    a.bx("Timber", (2.3, 0.2, 0.0), (2.6, 3.5, 0.07))
    nb = 6
    for i in range(nb):
        ya = 0.14 + i * 3.42 / nb
        a.bx("WoodLight", (-W, ya + 0.03, 0.06), (W - (0.12 if i % 2 else 0.0), ya + 3.42 / nb - 0.03, 0.18), bevel=0.025,
             grain=(1, 0, 0))
    a.prism("Snow", [(3.0, 0.1), (3.56, 0.1), (3.56, 0.24), (3.25, 0.3)], 5.4, (-0.1, 0, 0), rot=(0, 0, R(90)),
            bevel=0.08, smooth=True)
    V.drift(a, (-3.0, -3.9, 0.0), (0.6, 0.62, 0.75), key="SnowShade")
    V.drift(a, (-3.05, -1.9, 0.0), (0.5, 1.5, 0.55), key="SnowShade")
    V.drift(a, (3.1, 3.1, 0.0), (0.48, 1.1, 0.45), key="SnowShade")
    V.drift(a, (-3.1, 3.4, 0.0), (0.48, 0.95, 0.4), key="SnowShade")
    V.drift(a, (2.4, -4.0, 0.0), (1.1, 0.48, 0.5), key="SnowShade")

    # --- coffret, lampe, levier : REPRIS de model_heritage_cine.lever (etat neuf), memes reperes au 1/1000
    box, arm = "Iron", "Steel"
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
    P = H.LEVER_PIVOT
    b = a.bm(box)
    vv = []
    for x in (0.06, 0.12):
        vv.append([b.verts.new((x, P.y + 0.55 * px, P.z + 0.55 * py)) for px, py in
                   [(math.cos(R(t_)), math.sin(R(t_))) for t_ in (20, 45, 70, 95, 120, 145, 165)] + [(0.0, -0.18)]])
    n = len(vv[0])
    b.faces.new(vv[0])
    b.faces.new(list(reversed(vv[1])))
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((vv[0][i], vv[1][i], vv[1][j], vv[0][j]))
    a.tag(box, vv[0] + vv[1], Vector((0, 1, 0)))
    a.group = "Lamp"
    a.uvsphere("Light", 0.09, (-1.0, 0.85, 4.95), seg=10, rings=6)
    a.uvsphere("Light", 0.2, (1.7, 0.75, 7.1), seg=12, rings=7)
    a.group = "Box"
    a.cyl(box, 0.22, 0.1, (1.7, 0.75, 7.38), seg=10)
    a.bx(box, (1.66, 0.0, 7.4), (1.74, 0.75, 7.48))
    for i in range(4):
        tt = R(45 + 90 * i)
        S.rod(a, box, (1.7 + 0.21 * math.cos(tt), 0.75 + 0.21 * math.sin(tt), 7.38),
              (1.7 + 0.21 * math.cos(tt), 0.75 + 0.21 * math.sin(tt), 6.92), 0.02, seg=4)
    a.group = "Lever"
    ang = R(12)
    d = Vector((0, -math.sin(ang), math.cos(ang)))
    a.cyl(arm, 0.16, 0.3, (0.02, P.y, P.z), rot=(0, R(90), 0), seg=12)
    p0 = P + Vector((0.12, 0, 0))
    p1 = p0 + d * H.LEVER_LEN
    S.rod(a, arm, tuple(p0), tuple(p1), 0.07, seg=8)
    a.uvsphere(arm, 0.17, tuple(p1 + d * 0.1), seg=12, rings=7)
    a.group = None
    S.center_box(a)   # boite symetrique : pivot de FinishImport = origine, reperes inchanges
    grip = p1 + d * 0.1
    return dict(markers={
        "LeverAxis": (tuple(p0), None),
        "LeverGrip": (tuple(grip), None),
        "Gauge": ((-0.85, 0.9, 4.45), (0, 1, 0)),
        "LampBulb": ((1.7, 0.75, 7.1), None),
        "PilotLamp": ((-1.0, 0.85, 4.95), None),
        "Stand": ((0.30 / U, 0.70 / U, 0.18), (0, -1, 0)),
        "CamLever": ((2.6, 3.2, 5.0), (-2.4, -2.6, -0.8)),
        "ChimneySmoke": ((cx, cy, 9.62), (0, 0, 1)),
    }, attrs={"MET_State": "\"New\"", "MET_LeverModeled": "\"On\"", "MET_LeverOnToOffDeg": "-70",
              "MET_LightGroups": "\"Lamp\""}, top=top)


# =========================================================================================================
# 2. GUICHET FERME (studs ; ouverture du comptoir vers +Y Blender = -Z Roblox)
BO_W, BO_D, BO_PL, BO_EAVE, BO_PITCH = 3.3, 1.7, 0.8, 5.9, 30.0


def booth(a, state="Closed"):
    W, D, PL, EAVE = BO_W, BO_D, BO_PL, BO_EAVE
    t = 0.3
    gz = (0, 0, 1)
    a.bx("Stone", (-W - 0.1, -D - 0.1, 0.0), (W + 0.1, D + 0.1, PL), bevel=0.06)
    quoins(a, [(-W - 0.1, -D - 0.1, -1, -1), (W + 0.1, -D - 0.1, 1, -1), (-W - 0.1, D + 0.1, -1, 1),
               (W + 0.1, D + 0.1, 1, 1)], 0.0, PL, hs=0.4)
    a.bx("WoodLight", (-W - 0.16, -D - 0.16, PL), (W + 0.16, D + 0.16, PL + 0.16), bevel=0.04, grain=(1, 0, 0))
    z0 = PL + 0.16
    OP = (-2.4, 2.4, 2.95, 4.5)        # ouverture du comptoir (x0, x1, z0, z1)
    for mn, mx in (((-W, D - t, z0), (OP[0], D, EAVE)), ((OP[1], D - t, z0), (W, D, EAVE)),
                   ((OP[0], D - t, z0), (OP[1], D, OP[2])), ((OP[0], D - t, OP[3]), (OP[1], D, EAVE))):
        a.bx("WoodDark", mn, mx, grain=gz)
    a.bx("WoodDark", (-W, -D, z0), (W, -D + t, EAVE), grain=gz)
    DOOR = (-1.0, 1.0, z0, 5.2)
    WIN = (-0.7, 0.7, 3.2, 4.6)
    for mn, mx in (((W - t, -D, z0), (W, DOOR[0], EAVE)), ((W - t, DOOR[1], z0), (W, D, EAVE)),
                   ((W - t, DOOR[0], DOOR[3]), (W, DOOR[1], EAVE))):
        a.bx("WoodDark", mn, mx, grain=gz)
    for mn, mx in (((-W, -D, z0), (-W + t, WIN[0], EAVE)), ((-W, WIN[1], z0), (-W + t, D, EAVE)),
                   ((-W, WIN[0], z0), (-W + t, WIN[1], WIN[2])), ((-W, WIN[0], WIN[3]), (-W + t, WIN[1], EAVE))):
        a.bx("WoodDark", mn, mx, grain=gz)
    a.bx("Timber", (-W + 0.3, -D + 0.3, z0), (W - 0.3, D - 0.3, z0 + 0.1))     # plancher interieur (ombre)
    tanp = TANH(R(BO_PITCH))
    zr = EAVE + D * tanp
    for x0 in (-W, W - t):
        tagged(a, "WoodDark", a.prism_x("WoodDark", [(-D, EAVE), (D, EAVE), (0.0, zr)], x0, x0 + t), gz)
    gtop = lambda y: EAVE + (D - abs(y)) * tanp - 0.12
    battens_y(a, "WoodDark", D, 1, frange(-2.95, 2.95, 0.84), z0, lambda x: EAVE - 0.1, holes=[(-2.65, 2.65, 2.6, 6.0)])
    battens_y(a, "WoodDark", -D, -1, frange(-2.95, 2.95, 0.84), z0, lambda x: EAVE - 0.1)
    battens_x(a, "WoodDark", -W, -1, frange(-1.25, 1.25, 0.83), z0, gtop, holes=[(-0.95, 0.95, 2.9, 4.95)])
    battens_x(a, "WoodDark", W, 1, (-1.32, 1.32), z0, gtop, holes=[(-1.25, 1.25, 0.0, 5.5)])
    for x in (-W, W):
        for y in (-D, D):
            sx, sy = (1 if x > 0 else -1), (1 if y > 0 else -1)
            a.bx("WoodLight", (x - (0.4 if sx > 0 else 0.1), y - (0.4 if sy > 0 else 0.1), z0),
                 (x + (0.1 if sx > 0 else 0.4), y + (0.1 if sy > 0 else 0.4), EAVE + 0.05), bevel=0.06, grain=gz)
    # --- comptoir : chambranle, tablette sur consoles, volet roulant metallique baisse, coffre et coulisses
    x0, x1, oz0, oz1 = OP
    for mn, mx in (((x0 - 0.2, D, oz0), (x0, D + 0.14, oz1)), ((x1, D, oz0), (x1 + 0.2, D + 0.14, oz1))):
        a.bx("WoodLight", mn, mx, bevel=0.035, grain=gz)
    a.bx("WoodLight", (x0 - 0.35, D - 0.15, oz0 - 0.18), (x1 + 0.35, D + 0.62, oz0), bevel=0.045, grain=(1, 0, 0))
    for bx_ in (-2.0, 0.0, 2.0):
        tagged(a, "Timber", a.prism_x("Timber", [(D, oz0 - 0.18), (D + 0.5, oz0 - 0.18), (D, oz0 - 0.85)],
                                      bx_ - 0.08, bx_ + 0.08), (0, 1, 0))
    a.prism("Snow", [(x0 - 0.25, oz0 - 0.01), (x1 + 0.2, oz0 - 0.01), (x1 + 0.1, oz0 + 0.12), (x0 - 0.12, oz0 + 0.1)],
            0.42, (0, D + 0.36, 0), bevel=0.05, smooth=True)
    nsl = 7
    hs = (oz1 - oz0) / nsl
    for i in range(nsl):
        za = oz0 + i * hs
        a.bx("Steel", (x0 + 0.02, D - 0.2, za + 0.015), (x1 - 0.02, D - 0.1, za + hs - 0.015), bevel=0.035)
    a.bx("Iron", (x0, D - 0.22, oz0), (x1, D - 0.08, oz0 + 0.1), bevel=0.02)
    for xx in (x0 - 0.02, x1 + 0.02):
        a.bx("Iron", (xx - 0.08, D - 0.24, oz0), (xx + 0.08, D - 0.06, oz1))
    a.bx("Iron", (x0 - 0.15, D - 0.05, oz1), (x1 + 0.15, D + 0.26, oz1 + 0.38), bevel=0.07)
    a.cyl("Iron", 0.05, 0.08, (0.0, D + 0.26, oz0 + 0.2), rot=(R(-90), 0, 0), seg=8)
    # enseigne VIERGE (DEC-050) : planche de bois clair sous le debord, larmier
    a.group = "Sign"
    a.bx("WoodLight", (-1.9, D + 0.02, 5.0), (1.9, D + 0.2, 5.55), bevel=0.05, grain=(1, 0, 0))
    a.group = None
    a.bx("Timber", (-2.0, D, 5.55), (2.0, D + 0.26, 5.65), bevel=0.025, grain=(1, 0, 0))
    a.group = "Box"
    for xx in (-1.6, 1.6):
        a.bx("Iron", (xx - 0.04, D + 0.2, 5.18), (xx + 0.04, D + 0.23, 5.38))
    a.group = None
    # --- porte (+X), fenetre a volets fermes (-X)
    y0, y1, dz0, dz1 = DOOR
    for mn, mx in (((W, y0 - 0.24, dz0), (W + 0.14, y0, dz1 + 0.22)), ((W, y1, dz0), (W + 0.14, y1 + 0.24, dz1 + 0.22)),
                   ((W, y0 - 0.24, dz1), (W + 0.14, y1 + 0.24, dz1 + 0.22))):
        a.bx("WoodLight", mn, mx, bevel=0.035)
    for i in range(3):
        bw = (y1 - y0) / 3
        a.bx("Timber", (W - 0.2, y0 + i * bw + 0.02, dz0), (W - 0.08 + 0.015 * (i % 2), y0 + (i + 1) * bw - 0.02, dz1),
             bevel=0.025, grain=gz)
    for zz in (dz0 + 0.6, dz1 - 0.7):
        a.bx("WoodLight", (W - 0.08, y0 + 0.08, zz - 0.15), (W, y1 - 0.08, zz + 0.15), bevel=0.03, grain=(0, 1, 0))
    a.beam("WoodLight", (W - 0.04, y1 - 0.3, dz0 + 0.8), (W - 0.04, y0 + 0.3, dz1 - 0.9), 0.08, 0.28, bevel=0.02)
    a.bx("Stone", (W + 0.1, y0 - 0.1, 0.0), (W + 0.6, y1 + 0.1, PL - 0.05), bevel=0.06)
    wy0, wy1, wz0, wz1 = WIN
    for mn, mx in (((-W - 0.14, wy0 - 0.2, wz0), (-W, wy0, wz1)), ((-W - 0.14, wy1, wz0), (-W, wy1 + 0.2, wz1)),
                   ((-W - 0.14, wy0 - 0.2, wz1), (-W, wy1 + 0.2, wz1 + 0.2))):
        a.bx("WoodLight", mn, mx, bevel=0.03)
    a.bx("WoodLight", (-W - 0.38, wy0 - 0.3, wz0 - 0.15), (-W + 0.02, wy1 + 0.3, wz0), bevel=0.035, grain=(0, 1, 0))
    a.prism("Snow", [(wy0 - 0.22, wz0 - 0.01), (wy1 + 0.22, wz0 - 0.01), (wy1 + 0.12, wz0 + 0.11), (wy0 - 0.12, wz0 + 0.1)],
            0.34, (-W - 0.19, 0, 0), rot=(0, 0, R(90)), bevel=0.04, smooth=True)
    for sy0, sy1 in ((wy0, -0.02), (0.02, wy1)):
        a.bx("WoodLight", (-W - 0.1, sy0, wz0 + 0.02), (-W + 0.02, sy1, wz1 - 0.02), bevel=0.025, grain=gz)
        for zz in (wz0 + 0.3, wz1 - 0.3):
            a.bx("Timber", (-W - 0.16, sy0 + 0.05, zz - 0.08), (-W - 0.1, sy1 - 0.05, zz + 0.08), bevel=0.015)
    # --- toit (faitage le long de X), chevrons apparents, rives, glacons, congeres
    zr, tanp, top = gable_roof(a, "X", D, 0.75, EAVE, BO_PITCH, -W - 0.5, W + 0.5)
    ye = D + 0.75
    for xx, s in ((W + 0.5, 1), (-W - 0.5, -1)):
        for sy in (-1, 1):
            a.beam("WoodLight", (xx + s * 0.07, 0.0, zr + 0.02), (xx + s * 0.07, sy * ye, zr - ye * tanp + 0.02), 0.14, 0.4,
                   bevel=0.03)
    for xx in (-2.9, -1.45, 0.0, 1.45, 2.9):
        for sy in (-1, 1):
            p0 = Vector((xx, sy * 0.4, zr - 0.4 * tanp - 0.13))
            p1 = Vector((xx, sy * (ye - 0.06), zr - (ye - 0.06) * tanp - 0.13))
            a.beam("Timber", tuple(p0), tuple(p1), 0.16, 0.24, bevel=0.03)
    V.icicles(a, -W - 0.3, W + 0.3, ye + 0.06, zr - ye * tanp + 0.02, 11, hmax=0.8, seed=1)
    V.drift(a, (-3.35, -2.0, 0.0), (0.6, 0.6, 0.6), key="SnowShade")
    V.drift(a, (3.35, -2.05, 0.0), (0.6, 0.55, 0.5), key="SnowShade")
    V.drift(a, (-3.4, 2.0, 0.0), (0.55, 0.6, 0.45), key="SnowShade")
    V.drift(a, (0.6, -2.1, 0.0), (1.8, 0.5, 0.42), key="SnowShade")
    S.center_box(a)
    return dict(markers={
        "Counter": ((0.0, D + 0.25, oz0), (0, 1, 0)),
        "Sign": ((0.0, D + 0.2, 5.275), (0, 1, 0)),
        "Shutter": ((0.0, D - 0.1, (oz0 + oz1) / 2), (0, 1, 0)),
    }, attrs={"MET_State": "\"Closed\""}, top=top)


# =========================================================================================================
# 3. BANC DE STATION (studs ; cote assis vers +Y Blender = -Z Roblox)
BENCH_SEAT_FRONT = 0.93
BENCH_SEAT_TOP = 1.62
BENCH_TILT = R(4.0)


def bench(a, state="Old"):
    def seat_top(y):
        return BENCH_SEAT_TOP - (BENCH_SEAT_FRONT - y) * math.tan(BENCH_TILT)
    # lattes d'assise
    for y in (0.70, 0.24, -0.22, -0.66):
        tz = seat_top(y)
        slat_x(a, "WoodLight", -2.45, 2.45, y, tz - 0.075, 0.42, 0.15, -BENCH_TILT)
    # lattes de dossier (le long de la ligne du dossier, inclinee de ~8 deg)
    bp0, bp1 = Vector((-0.80, 1.98)), Vector((-1.0, 3.40))
    dvec = (bp1 - bp0).normalized()
    ang = math.atan2(dvec.y, dvec.x)
    tops = []
    for tpos in (0.17, 0.5, 0.83):
        c = bp0.lerp(bp1, tpos)
        slat_x(a, "WoodLight", -2.45, 2.45, c.x, c.y, 0.40, 0.13, ang)
        tops.append(c)
    # pieds en fonte (deux flancs) : pied avant, pied arriere et montant du dossier courbe, traverse, accoudoir a volute
    for sx in (-1, 1):
        x = sx * 2.02
        def bm_(p0, p1, w=0.17, h=0.19):
            a.beam("Iron", (x, p0[0], p0[1]), (x, p1[0], p1[1]), w, h, bevel=0.035)
        bm_((0.86, 0.06), (0.80, 1.45))                         # pied avant
        bm_((-0.70, 0.06), (-0.86, 1.50))                       # pied arriere
        bm_((-0.86, 1.50), (-0.90, 2.40))                       # montant du dossier, courbe en 2 segments
        bm_((-0.90, 2.40), (-1.06, 3.36), 0.16, 0.17)
        bm_((0.86, 1.40), (-0.86, 1.36), 0.16, 0.16)            # traverse sous l'assise
        bm_((0.80, 0.42), (-0.72, 0.42), 0.12, 0.12)            # entretoise basse
        bm_((-0.93, 2.42), (0.25, 2.47), 0.16, 0.14)            # accoudoir
        bm_((0.25, 2.47), (0.88, 2.33), 0.16, 0.14)
        bm_((0.72, 1.45), (0.74, 2.38), 0.12, 0.12)             # montant d'accoudoir
        a.cyl("Iron", 0.13, 0.17, (x - 0.085, 0.92, 2.24), rot=(0, R(90), 0), seg=10)   # volute
        for yy in (0.86, -0.70):
            a.bx("Iron", (x - 0.13, yy - 0.18, 0.0), (x + 0.13, yy + 0.18, 0.09), bevel=0.03)   # patins
    # un peu de neige : sur la latte haute du dossier et sur un accoudoir (l'assise est balayee : Emile s'y assoit)
    ct = tops[-1]
    nrm = Vector((-dvec.y, dvec.x))   # normale vers l'avant-haut du dossier (dans le plan YZ)
    up_edge = ct + dvec * 0.2
    slat_x(a, "Snow", -2.2, 1.55, up_edge.x - 0.01, up_edge.y + 0.05, 0.2, 0.12, 0.0, r=0.05)
    slat_x(a, "Snow", 1.8, 2.35, up_edge.x - 0.01, up_edge.y + 0.04, 0.17, 0.09, 0.0, r=0.04)
    a.ico("Snow", 1.0, (-2.02, -0.25, 2.52), scale=(0.11, 0.55, 0.08), sub=2)
    S.center_box(a)
    sy = 0.03
    return dict(markers={"Seat_1": ((0.0, sy, seat_top(sy)), (0, 1, 0))},
                attrs={"MET_State": "\"Old\"", "MET_SeatHeight": f"{seat_top(sy):.3f}"})


# =========================================================================================================
# 4. TETES D'EMILE v2
def head_v2(outfit):
    hd = H.CPart("Head")
    skin = "Skin"
    old = outfit == "old"
    hd.zloft([(1.265, 0, 0.0, 0.048, 0.046), (1.35, 0, 0.008, 0.046, 0.045)], skin, n=10)
    hd.zloft([(1.33, 0, 0.03, 0.040, 0.045), (1.345, 0, 0.02, 0.060, 0.070), (1.37, 0, 0.01, 0.073, 0.088),
              (1.40, 0, 0.005, 0.080, 0.095), (1.43, 0, 0.0, 0.083, 0.098), (1.46, 0, -0.003, 0.082, 0.097),
              (1.49, 0, -0.006, 0.075, 0.090), (1.515, 0, -0.008, 0.058, 0.072), (1.532, 0, -0.008, 0.028, 0.035)],
             skin, n=14, p=2.1)
    if old:
        # barbe blanche courte (menton, machoire), cheveux gris : retag AVANT les oreilles (oreilles en peau)
        hd.retag(lambda c: (c.z < 1.366 and c.y > -0.01) or (c.z < 1.398 and abs(c.x) > 0.06 and -0.025 < c.y < 0.05),
                 "HairWhite", only={"Skin"})
        hd.retag(lambda c: 1.398 <= c.z < 1.47 and c.y < 0.035, "HairGrey", only={"Skin"})
    for s in (-1, 1):
        hd.ellipsoid((s * 0.083, -0.006, 1.418), (0.012, 0.022, 0.030), skin, n=8, lat=(-50, 0, 50))   # oreilles
    hd.bm.normal_update()
    bvh = BVHTree.FromBMesh(hd.bm)

    def surf(x, z):
        loc, nrm, _, _ = bvh.ray_cast(Vector((x, 0.4, z)), Vector((0, -1, 0)))
        if nrm.y < 0:
            nrm = -nrm
        return loc, nrm.normalized()

    def orient(nrm, roll=0.0):
        q = Vector((0, 1, 0)).rotation_difference(nrm).to_matrix()
        return q @ Matrix.Rotation(roll, 3, "Y")

    lid_up = 0.0055 if old else 0.0072
    brow_zone = "HairWhite" if old else "HairDark"
    for s in (-1, 1):
        p, nr = surf(s * 0.031, 1.433)
        M = orient(nr, s * R(4))
        hd.ellipsoid(p - nr * 0.0015, (0.0125, 0.0055, 0.0085), "HairWhite", n=8, lat=(-50, 0, 50), M=M)
        hd.ellipsoid(p + nr * 0.0028, (0.0062, 0.0036, 0.0066), "Eye", n=6, lat=(-40, 40), M=M)
        hd.ellipsoid(p + nr * 0.0010 + Vector((0, 0, lid_up)), (0.0138, 0.0062, 0.0043), skin, n=6, lat=(-40, 0, 40), M=M)
        p, nr = surf(s * 0.032, 1.453)
        br = (0.021, 0.0072, 0.0068) if old else (0.019, 0.006, 0.0052)
        hd.ellipsoid(p + nr * 0.0022, br, brow_zone, n=6, lat=(-40, 40), M=orient(nr, s * R(9 if old else 5)))
    hd.ellipsoid((0.0, 0.100, 1.402), (0.011, 0.017, 0.024), skin, n=8, lat=(-50, 0, 50), M=Matrix.Rotation(R(-12), 3, "X"))
    p, nr = surf(0.0, 1.372)
    hd.ellipsoid(p + nr * 0.0004, (0.0150, 0.0030, 0.0026), "Leather", n=6, lat=(-40, 40), M=orient(nr))
    if old:
        for s in (-1, 1):
            p, nr = surf(s * 0.0115, 1.3835)
            hd.ellipsoid(p + nr * 0.0032, (0.0175, 0.0074, 0.0072), "HairWhite", n=6, lat=(-40, 0, 40),
                         M=orient(nr, s * R(16)))
        # echarpe rouge en col, SOUS le menton (nouee devant : meme avancee que la v1, donc meme boite)
        hd.zloft([(1.280, 0, 0.008, 0.082, 0.088), (1.304, 0, 0.012, 0.093, 0.106), (1.322, 0, 0.016, 0.094, 0.110),
                  (1.346, 0, 0.008, 0.076, 0.088)], "Red", n=14, p=2.2)
        # bonnet bleu marine a revers, remonte au-dessus des sourcils (bord a 1,466 m au lieu de 1,452)
        hd.zloft([(1.466, 0, -0.002, 0.090, 0.106), (1.494, 0, -0.003, 0.092, 0.108), (1.496, 0, -0.004, 0.086, 0.101),
                  (1.518, 0, -0.006, 0.082, 0.096), (1.548, 0, -0.008, 0.062, 0.074),
                  (1.568, 0, -0.008, 0.016, 0.020)], "WoolNavy", n=14, p=2.1)
    else:
        hd.ellipsoid((0.0, -0.012, 1.470), (0.089, 0.104, 0.074), "HairDark", n=14, lat=(-60, -30, 0, 30, 60, 82))
        hd.ellipsoid((0.0, 0.050, 1.500), (0.062, 0.052, 0.026), "HairDark", n=10, lat=(-50, 0, 50),
                     M=Matrix.Rotation(R(-18), 3, "X"))
        for s in (-1, 1):
            hd.ellipsoid((s * 0.080, 0.018, 1.432), (0.008, 0.014, 0.026), "HairDark", n=6, lat=(-40, 0, 40))
    return hd


CHARS_V2 = [
    dict(name="MET_Char_EmileOld_R15_v2", file="emile_old_r15_v2", outfit="old", short="Émile âgé v2 (R15)", v1="emile_old_r15",
         title="Émile âgé v2 : visage lisible (yeux, sourcils, nez, moustache et barbe blanches), écharpe sous le menton"),
    dict(name="MET_Char_EmileYoung_R15_v2", file="emile_young_r15_v2", outfit="young", short="Émile jeune v2 (R15)",
         v1="emile_young_r15", title="Émile jeune v2 : sans lunettes de soleil, yeux, sourcils, bouche"),
]
PROPS_V3 = [
    dict(name="MET_Cine_LeverCabin_New", file="lever_cabin_new", builder=lever_cabin, args=("New",), short="Cabane du levier",
         title="Cabane de commande du téléski (années 90), levier neuf (plan 4) ; remplace MET_Cine_Lever_New", budget=6000),
    dict(name="MET_Cine_Booth_Closed", file="booth_closed", builder=booth, args=("Closed",), short="Guichet fermé",
         title="Guichet d'Émile fermé, volet roulant baissé (plan 3)", budget=5000),
    dict(name="MET_Cine_Bench_Old", file="bench_old", builder=bench, args=("Old",), short="Banc de station",
         title="Banc de station : lattes arrondies, fonte, neige sur le dossier (plan 3)", budget=2000),
]


# =========================================================================================================
def main():
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_heritage_cine_v3")
    sc.collection.children.link(top)
    os.makedirs(MDIR, exist_ok=True)
    built = []
    for c in CHARS_V2:
        coll = bpy.data.collections.new(c["name"])
        top.children.link(coll)
        P, J = H.build_body(c["outfit"])
        P["Head"].bm.free()
        P["Head"] = head_v2(c["outfit"])
        objs = H.char_objects(c["name"], c["outfit"], P, coll)
        b = dict(name=c["name"], objs=list(objs.values()), parts={o.name: K.tri_count(o) for o in objs.values()},
                 tris=sum(K.tri_count(o) for o in objs.values()), spec=c, kind="char", by_part=objs, joints=J, coll=coll)
        built.append(b)
        # controle : boite de la tete identique a la v1 (rig_*.json, studs Roblox)
        mn, mx = K.world_bbox([objs["Head"]])
        size = V.rb((mx - mn) / U)
        cen = V.rb(((mn + mx) / 2) / U)
        with open(os.path.join(MDIR, f"rig_{c['v1']}.json"), encoding="utf-8") as f:
            r1 = json.load(f)
        ds = max(abs(abs(a_) - abs(b_)) for a_, b_ in zip(size, r1["sizes"]["Head"]))
        dc = max(abs(a_ - b_) for a_, b_ in zip(cen, r1["centers"]["Head"]))
        b["head_check"] = (ds, dc)
        print(f"BUILT {c['name']} tris={b['tris']} head_tris={K.tri_count(objs['Head'])} head_size_delta={ds:.5f} "
              f"head_center_delta={dc:.5f} (studs)", flush=True)
    for p in PROPS_V3:
        b = V.make(p["name"], p["builder"], top, *p["args"])
        b.update(spec=p, kind="prop")
        mn, mx = V.bbox_studs(b["objs"])
        built.append(b)
        print(f"BUILT {p['name']} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, "
              f"{mx.z - mn.z:.2f}, {mx.y - mn.y:.2f}) min_z={mn.z:.3f} top_model={b['info'].get('top', 0):.2f}", flush=True)
    for b in built:
        b["fbx_rel"] = f"assets/models/{CAT}/{b['spec']['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(ROOT, b["fbx_rel"]))
    renders = render_all(sc, built) if DO_RENDER else []
    os.makedirs(BDIR, exist_ok=True)
    V.save_blend(os.path.join(BDIR, "heritage_cine_v3.blend"))

    rigdata = {}
    for b in built:
        if b["kind"] != "char":
            continue
        objs, J = b["by_part"], b["joints"]
        centers, sizes = {}, {}
        for pn, o in objs.items():
            mn, mx = K.world_bbox([o])
            centers[pn] = (mn + mx) / 2
            sizes[pn] = mx - mn
        root = J["Root"]
        hrp = Vector((2.0, 2.0, 1.0))
        joints = []
        for jn, p0, p1 in H.JOINTS:
            jp = J[jn]
            c0 = root if p0 == "HumanoidRootPart" else centers[p0]
            joints.append(dict(name=jn, part0=p0, part1=p1, off0=V.rb((jp - c0) / U), off1=V.rb((jp - centers[p1]) / U),
                               pos=V.rb(jp / U)))
        o = b["spec"]["outfit"]
        rigdata[b["name"]] = dict(
            joints=joints, hrp_size=(hrp.x, hrp.y, hrp.z),
            hrp_off=V.rb((root - centers["LowerTorso"]) / U), ground_off=V.rb((Vector((0, 0, 0)) - centers["LowerTorso"]) / U),
            hip_height=root.z / U - hrp.y / 2,
            sizes={pn: V.rb(sizes[pn] / U) for pn in H.R15}, centers={pn: V.rb(centers[pn] / U) for pn in H.R15},
            materials={pn: H.CHAR_MAT[H.CHAR_KEYS[o][H.short_part(pn)]] for pn in H.R15},
            keys={pn: H.CHAR_KEYS[o][H.short_part(pn)] for pn in H.R15})
        # comparaison complete avec la v1 : toutes les articulations
        with open(os.path.join(MDIR, f"rig_{b['spec']['v1']}.json"), encoding="utf-8") as f:
            r1 = json.load(f)
        dj = 0.0
        for j2, j1 in zip(rigdata[b["name"]]["joints"], r1["joints"]):
            for k in ("off0", "off1", "pos"):
                dj = max(dj, max(abs(x2 - x1) for x2, x1 in zip(j2[k], j1[k])))
        ds = max(abs(abs(x2) - abs(x1)) for pn in H.R15 for x2, x1 in zip(rigdata[b["name"]]["sizes"][pn], r1["sizes"][pn]))
        b["rig_check"] = (dj, ds)
        print(f"RIG_COMPARE {b['name']} vs v1 : max_joint_delta={dj:.5f} max_size_delta={ds:.5f} (studs)", flush=True)

    results = []
    for b in built:
        rr = V.reread(os.path.join(ROOT, b["fbx_rel"]))
        budget = H.CHAR_BUDGET if b["kind"] == "char" else b["spec"]["budget"]
        ok = rr["triangles"] == b["tris"] and rr["triangles"] <= budget and (not rr["below_ground"] or b["kind"] == "char")
        print(f"FBX_REREAD {b['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
              f"min_studs={rr['min_studs']} budget={budget} below_ground={rr['below_ground']} ok={ok}", flush=True)
        results.append(dict(b=b, rr=rr, ok=ok, budget=budget, kb=os.path.getsize(os.path.join(ROOT, b["fbx_rel"])) // 1024))
        info = b.get("info", {})
        with open(os.path.join(MDIR, f"{b['spec']['file']}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=b["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                           markers={k: [round(c, 3) for c in V.rb(p)] for k, (p, _) in info.get("markers", {}).items()},
                           date=DATE), f, indent=1, ensure_ascii=False)
        if b["name"] in rigdata:
            with open(os.path.join(MDIR, f"rig_{b['spec']['file']}.json"), "w", encoding="utf-8") as f:
                json.dump(rigdata[b["name"]], f, indent=1, ensure_ascii=False)
    splice_prop_finish(results)
    splice_rig_finish(results, rigdata)
    append_fiche(results, rigdata, renders)
    print(f"PIPELINE_DONE heritage_cine_v3 ok={all(r['ok'] for r in results)} renders={len(renders)}", flush=True)


# =========================================================================================================
# RENDUS
def render_all(sc, built):
    amat = H.atlas_material(os.path.join(ROOT, H.ATLAS_REL))
    for b in built:
        if b["kind"] == "char":
            for o in b["objs"]:
                o.data.materials[0] = amat
        else:
            S.preview_materials(ROOT, b["objs"], extra_alpha={"GlassDark": 0.75})
            for o in b["objs"]:
                if o.name.rsplit("_", 1)[-1] == "Light":
                    o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=4.0)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    order = [b for b in built if b["kind"] == "prop"] + [b for b in built if b["kind"] == "char"]
    tiles = S.render_tiles(sc, order, MDIR, "hc3", ref, res=(760, 560), samples=32)
    for o in ref:
        o.hide_render = True
    for bb in built:
        for o in bb["objs"]:
            o.hide_render = True
    byname = {b["name"]: b for b in built}

    def shot(tag, mn, mx, direction, lens=50, zoom=1.0, label=None, res=(760, 560)):
        for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
            bpy.data.objects.remove(ob)
        S._scene_ready(sc, res, 32)
        cam = K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=0.95,
                             aspect=res[0] / res[1])
        c = (Vector(mn) + Vector(mx)) * U / 2
        cam.location = c + (cam.location - c) / zoom
        if label:
            S.label(sc, label, res[0] / res[1])
        p = os.path.join(MDIR, f"_{tag}.png")
        K.render_to(sc, p)
        return p

    def clear(objs):
        for o in objs:
            bpy.data.objects.remove(o)

    extra = []
    # gros plans des tetes v2 (face, trois-quarts)
    for nm in ("MET_Char_EmileOld_R15_v2", "MET_Char_EmileYoung_R15_v2"):
        b = byname[nm]
        objs = S.place_copy(b["objs"], prev)
        z0, z1 = 1.25 / U, 1.60 / U
        for tag, dirv, lab in (("face", (0.0, 1.0, 0.05), "face"), ("tq", (0.75, 1.0, 0.12), "trois-quarts")):
            extra.append(shot(f"head_{tag}_{nm}", (-0.16 / U, -0.14 / U, z0), (0.16 / U, 0.16 / U, z1), dirv, lens=60,
                              label=f"{b['spec']['short']} : tête, {lab}"))
        clear(objs)
    # cabane : vue de la camera du plan 4 (CamLever) avec Emile age v2 au levier (pose de controle Blender)
    emo = byname["MET_Char_EmileOld_R15_v2"]
    pull = {"RightShoulder": (104, 0, 4), "RightElbow": (12, 0, 0), "Neck": (8, 0, 0), "Waist": (-4, 0, 0),
            "LeftShoulder": (8, 0, -4), "LeftElbow": (20, 0, 0)}
    root_l = Matrix.Translation((0.30, 0.70, 0.18 * U)) @ Matrix.Rotation(R(180), 4, "Z")
    objs = S.place_copy(byname["MET_Cine_LeverCabin_New"]["objs"], prev) + H.posed_copy(emo, prev, pull, root_l)
    extra.append(shot("cab_plan4", (-3.0, -1.0, 0.0), (3.4, 3.6, 8.6), (0.55, 1.0, 0.18), lens=35,
                      label="Plan 4 : cabane v3, Émile âgé v2 au levier (pose de contrôle)"))
    extra.append(shot("cab_back", (-3.6, -4.5, 0.0), (3.6, 4.5, 9.6), (-0.9, -1.0, 0.45), lens=40,
                      label="Cabane v3 : arrière et côté gauche"))
    clear(objs)
    # plan 3 : guichet ferme, banc devant, Emile age v2 assis (placement de HeritageScene : banc a (4, -4) Roblox)
    objs = S.place_copy(byname["MET_Cine_Booth_Closed"]["objs"], prev, loc=(0.0, -2.2, 0.0))
    objs += S.place_copy(byname["MET_Cine_Bench_Old"]["objs"], prev, loc=(4.0, 4.0, 0.0))
    sit = {"RightHip": (86, 0, 4), "LeftHip": (86, 0, -4), "RightKnee": (-80, 0, 0), "LeftKnee": (-80, 0, 0),
           "Waist": (-10, 0, 0), "Neck": (-14, 0, 0), "RightShoulder": (34, 0, 4), "LeftShoulder": (34, 0, -4),
           "RightElbow": (40, 0, 0), "LeftElbow": (40, 0, 0)}
    J = emo["joints"]
    seat_z = (BENCH_SEAT_TOP - (BENCH_SEAT_FRONT - 0.03) * math.tan(BENCH_TILT)) * U
    drop = J["RightHip"].z - (seat_z + 0.06)
    objs += H.posed_copy(emo, prev, sit, Matrix.Translation((4.0 * U, (4.0 - 0.32) * U, -drop)))
    extra.append(shot("plan3", (-4.2, -5.0, 0.0), (6.6, 5.2, 7.6), (0.35, 1.0, 0.22), lens=40,
                      label="Plan 3 : guichet fermé, banc, Émile âgé v2 assis (placement de la scène)"))
    clear(objs)
    out = tiles + extra
    S.save_grid(out, 3, os.path.join(MDIR, "heritage_cine_v3_sheet.png"))
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    for o in ref:
        bpy.data.objects.remove(o)
    return [f"assets/models/{CAT}/heritage_cine_v3_sheet.png"]


# =========================================================================================================
# FINITIONS (ajout idempotent dans les scripts existants) ET FICHE
def splice_block(lines, open_line, names, new_entries):
    """Retire les entrees existantes `\\t<nom> = {` ... `\\t},` de names dans la table ouverte par open_line, puis insere
    new_entries (lignes) avant la ligne `}` qui ferme la table."""
    i0 = lines.index(open_line)
    out, i, skip = lines[:i0 + 1], i0 + 1, False
    while i < len(lines):
        ln = lines[i]
        if ln == "}" and not skip:
            out += new_entries
            out += lines[i:]
            return out
        if any(ln == f"\t{n} = {{" for n in names):
            skip = True
        if not skip:
            out.append(ln)
        if skip and ln == "\t},":
            skip = False
        i += 1
    raise RuntimeError("table non fermee : " + open_line)


def splice_header(lines, fi_lines, names, marker="--   FinishImport"):
    keep = [ln for ln in lines if not (ln.startswith(marker) and any(f"\"{n}\"" in ln for n in names))]
    last = max(i for i, ln in enumerate(keep) if ln.startswith(marker))
    return keep[:last + 1] + fi_lines + keep[last + 1:]


def splice_prop_finish(results):
    models = []
    for r in results:
        b = r["b"]
        if b["kind"] != "prop":
            continue
        info = b["info"]
        models.append(dict(name=b["name"], folder="Cinematic", size=r["rr"]["size_studio"], parts=len(r["rr"]["parts"]),
                           cols=V.Cols(), markers=info.get("markers", {}), attrs=info.get("attrs", {}),
                           hidden_groups=[], sleep_glass=False, transp={}, sep_hosts={}))
    tmp = os.path.join(BDIR, "_tmp_finish_v3.luau")
    V.write_finish(tmp, "v3", models, SCRIPT)
    with open(tmp, encoding="utf-8") as f:
        gen = f.read().split("\n")
    os.remove(tmp)
    open_line = "local SPECS: { [string]: Spec } = {"
    g0 = gen.index(open_line)
    g1 = gen.index("}", g0)
    entries = gen[g0 + 1:g1]
    fis = [ln for ln in gen if ln.startswith("--   FinishImport")]
    names = [m["name"] for m in models]
    path = os.path.join(ROOT, "tools", "blender", "finish_heritage_cine_studio.luau")
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    lines = splice_header(lines, fis, names)
    lines = splice_block(lines, open_line, names, entries)
    note = "-- Lot v3 (2026-12-09) : entrées MET_Cine_LeverCabin_New, MET_Cine_Booth_Closed, MET_Cine_Bench_Old ajoutées par tools/blender/model_heritage_cine_v3.py."
    if note not in lines:
        i = lines.index("local Selection = game:GetService(\"Selection\")")
        lines.insert(i, note)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def n3(v):
    return ", ".join(f"{c:.4f}" for c in v)


def splice_rig_finish(results, rigdata):
    entries = []
    for name, d in rigdata.items():
        entries.append(f"\t{name} = {{")
        entries.append("\t\tparts = {")
        for pn in H.R15:
            entries.append(f"\t\t\t{pn} = Enum.Material.{d['materials'][pn]},")
        entries.append("\t\t},")
        entries.append("\t\tjoints = {")
        for j in d["joints"]:
            entries.append(f"\t\t\t{{ name = \"{j['name']}\", p0 = \"{j['part0']}\", p1 = \"{j['part1']}\", "
                           f"off0 = Vector3.new({n3(j['off0'])}), off1 = Vector3.new({n3(j['off1'])}) }},")
        entries.append("\t\t},")
        entries.append(f"\t\thrpSize = Vector3.new({n3(d['hrp_size'])}),")
        entries.append(f"\t\thrpOff = Vector3.new({n3(d['hrp_off'])}),")
        entries.append(f"\t\tgroundOff = Vector3.new({n3(d['ground_off'])}),")
        entries.append(f"\t\thipHeight = {d['hip_height']:.3f},")
        entries.append("\t},")
    fis = []
    for r in results:
        b = r["b"]
        if b["kind"] == "char":
            x, y, z = r["rr"]["size_studio"]
            fis.append(f"--   FinishImport {{ name = \"{b['name']}\", folder = \"Characters\", x = {x}, y = {y}, z = {z}, parts = 15 }}")
    path = os.path.join(ROOT, "tools", "blender", "finish_heritage_cine_rigs_studio.luau")
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    names = list(rigdata)
    lines = splice_header(lines, fis, names)
    lines = splice_block(lines, "local RIGS: { [string]: Rig } = {", names, entries)
    note = ("-- Lot v3 (2026-12-09) : Émile v2 (têtes refaites, même squelette) ajoutés par tools/blender/model_heritage_cine_v3.py ;"
            " même atlas (ATLAS ci-dessous), aucune nouvelle image.")
    if note not in lines:
        i = lines.index("local Selection = game:GetService(\"Selection\")")
        lines.insert(i, note)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def fmt(v, n=2):
    return f"{v:.{n}f}".replace(".", ",")


def append_fiche(results, rigdata, renders):
    tot = sum(r["rr"]["triangles"] for r in results)
    L = ["## Lot v3 (2026-12-09)", "",
         f"Statut : **généré, exporté, FBX relu** dans Blender 5.3 (exécuté localement, `tools/blender/{SCRIPT}`). "
         "**Rien n'est importé dans Studio.** Import par le Studio Director après le « oui » du créateur pour ce lot (DEC-025).",
         "", "Reproduire : `blender --background --factory-startup --python tools/blender/model_heritage_cine_v3.py -- .`", "",
         "Retour du créateur : décors cubiques (cabane du levier, guichet en 4 blocs, banc), tête d'Émile « buggée ». "
         "Les FBX déjà envoyés ne sont pas modifiés : nouveaux noms, l'ancien `MET_Cine_Lever_New` est gardé.",
         "", "- Planche (avatar de 5 studs, gros plans des têtes, plan 4 vu de `CamLever`, plan 3 composé comme dans la "
         "scène) : `assets/models/heritage_cine/heritage_cine_v3_sheet.png`.",
         "- Source : `assets/blender/heritage_cine/heritage_cine_v3.blend`.",
         "- **Aucune nouvelle image** : les têtes v2 utilisent les cases existantes de l'atlas `MET_Cine_Characters_Color.png` "
         f"(`{ATLAS_ID}`), les décors les SurfaceAppearance déjà envoyées (`_WoodDark`, `_WoodLight`, `_Stone`).",
         "", f"**Total du lot v3 : {len(results)} modèles, {tot} triangles.**", "",
         "| Modèle | Rôle | Triangles / budget | MeshParts | Size attendue (studs, X × Y × Z) | FBX |", "|---|---|---|---|---|---|"]
    for r in results:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        L.append(f"| `{b['name']}` | {b['spec']['title']} | {rr['triangles']} / {r['budget']} | {len(rr['parts'])} | "
                 f"{fmt(x)} × {fmt(y)} × {fmt(z)} | `{b['fbx_rel']}` ({r['kb']} Ko) |")
    L += ["", "### Lignes `FinishImport` (lot v3)", "", "```"]
    for r in results:
        b, rr = r["b"], r["rr"]
        x, y, z = rr["size_studio"]
        folder = "Characters" if b["kind"] == "char" else "Cinematic"
        L.append(f"FinishImport {{ name = \"{b['name']}\", folder = \"{folder}\", x = {x}, y = {y}, z = {z}, "
                 f"parts = {len(rr['parts'])} }}")
    L += ["```", "",
          "Finitions : décors → `tools/blender/finish_heritage_cine_studio.luau` (entrées ajoutées : pas de collision, "
          "`Markers`, attributs, SurfaceAppearance) ; Émile v2 → `tools/blender/finish_heritage_cine_rigs_studio.luau` "
          "(entrées `RIGS` ajoutées, `ATLAS` déjà rempli). `Props.ASSETS` pointe déjà `LeverCabinNew`, `BoothClosed`, "
          "`BenchOld` ; pour Émile, faire pointer `EmileOld` / `EmileYoung` vers les noms `_v2` (Lead).", ""]
    L += ["### Têtes d'Émile v2 : cause et correction", "",
          "- **Émile jeune** : la « bande noire » était la paire de **lunettes de soleil enveloppantes** modélisée en v1 (verre "
          "bleu nuit). Retirée ; yeux, sourcils foncés, bouche ajoutés.",
          "- **Émile âgé** : l'**écharpe remontait jusqu'au nez** (choix v1 « jamais de visage ») et le **bonnet descendait à "
          "1,452 m** : il restait une fente de peau de 3 cm, en retrait derrière ces deux bourrelets, donc dans l'ombre → "
          "« masque de ninja ». Les yeux de la v1 (sphères de 18 mm) étaient **sous la surface du visage** au centre "
          "de l'orbite (invisibles). v2 : écharpe en col **sous le menton** (haut à 1,346 m), bonnet remonté (bord à 1,466 m), "
          "yeux (blanc, iris, paupière) posés sur la surface par lancer de rayon, sourcils, nez, bouche, moustache et barbe "
          "blanches courtes.",
          "- **À valider par le Studio Director** : la v1 suivait la règle narrative « jamais de visage » pour Émile âgé ; "
          "la v2 montre son visage (demande du créateur relayée).",
          "- **Squelette identique** : mêmes 15 pièces R15, mêmes noms, mêmes articulations. Contrôle imprimé par le script "
          "(comparaison avec `rig_emile_*_r15.json`) :", ""]
    for r in results:
        b = r["b"]
        if b["kind"] == "char":
            dj, ds = b["rig_check"]
            L.append(f"  - `{b['name']}` : écart max d'articulation {dj:.4f} stud, écart max de taille des pièces "
                     f"{ds:.4f} stud (tête comprise).")
    L += ["", "### Décors v3", "",
          "- **Cabane du levier** (`MET_Cine_LeverCabin_New`) : soubassement de pierre (texture + pierres d'angle), "
          "planches verticales à couvre-joints, poteaux d'angle chanfreinés, toit à deux pans enneigé (25°, lèvre de neige, "
          "faîtière, glaçons), débord avant de 2,6 studs sur jambes de force = **auvent au-dessus du levier**, pannes "
          "apparentes, porte latérale (+X Blender = +X Roblox) à planches et écharpe en Z, fenêtre encadrée avec larmier et "
          "appui enneigé, terrasse de planches (Émile à 0,18 stud), conduit de poêle (`ChimneySmoke` pour une fumée légère, "
          "DEC-103). Coffret, levier et lampe **repris à l'identique** de `MET_Cine_Lever_New` : repères `LeverAxis`, "
          "`LeverGrip`, `Gauge`, `LampBulb`, `PilotLamp`, `Stand`, `CamLever` aux mêmes coordonnées, mêmes attributs, "
          "poignée `…_Lever_Steel`, lampes `…_Lamp_Light`. **Emprise plus grande** que la v1 (débords de toit) : la boîte "
          "reste centrée sur le même pivot, donc les repères ne bougent pas.",
          "- **Guichet fermé** (`MET_Cine_Booth_Closed`) : kiosque sur soubassement de pierre, toit à deux pans (faîtage le "
          "long de X) avec chevrons apparents et glaçons, tablette de comptoir sur consoles enneigée, **volet roulant métallique "
          "baissé** (7 lames, coulisses, coffre), enseigne vierge `…_Sign_WoodLight` (SurfaceGui éventuel, DEC-050), "
          "porte latérale, fenêtre à volets fermés. Repères `Counter`, `Sign`, `Shutter`. Pivot au sol au centre ; "
          "dans la scène : `counterFoot * CFrame.new(0, 0, 2.2)` (déjà codé).",
          "- **Banc de station** (`MET_Cine_Bench_Old`) : 4 lattes d'assise et 3 de dossier à section arrondie, flancs en fonte "
          "(pied avant, pied arrière et montant de dossier courbé, accoudoir à volute), neige sur la latte haute et un "
          "accoudoir. Repère `Seat_1` au centre de l'assise (attribut `MET_SeatHeight`).",
          "- Aucune collision (décors locaux de cinématique) : `Colliders` vide.", "",
          "### Non fait (lot v3)", "",
          "- Pas d'import, pas de capture Studio en qualité haute et basse : à faire à l'import.",
          "- Poses de la planche faites dans Blender (contrôle) ; dans le jeu, c'est `PoseRig` qui pose les rigs.", ""]
    path = os.path.join(ROOT, "docs", "reports", f"import-heritage-cine-{DATE}.md")
    with open(path, encoding="utf-8") as f:
        txt = f.read()
    cut = txt.find("\n## Lot v3 (2026-12-09)")
    if cut >= 0:
        txt = txt[:cut]
    txt = txt.rstrip("\n") + "\n\n" + "\n".join(L) + "\n"
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)
    print("FICHE", path, flush=True)


main()
