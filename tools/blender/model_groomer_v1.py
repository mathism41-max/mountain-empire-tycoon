# model_groomer_v1.py : dameuse realiste (MET_Vehicle_Groomer_A), objet heros de la station.
# Proprietaire : art-blender-artist. Procedure "Remodelisation realiste" (DEC-034), d'apres la planche du createur
# assets/references/objets/01_dameuse.png (reference visuelle seulement : aucune marque ni logo modelise).
# Remplace a terme le greybox construit en code (src/shared/Utilities/BuildingModels.luau, buildGroomer) : rien n'est
# modifie dans src/ ; ce que le Lead doit brancher est decrit dans la fiche.
#
# Usage (headless, Blender 5.3) :
#   blender --background --factory-startup --python tools/blender/model_groomer_v1.py -- <racine_projet> [--no-render]
#
# Produit :
#   assets/blender/vehicles/groomer.blend          (materiaux de previsualisation, texture en chemins relatifs)
#   assets/models/vehicles/groomer.fbx             (une MeshPart par matiere, materiaux plats comme le kit)
#   assets/models/vehicles/groomer_preview.png
#   assets/models/vehicles/groomer_FICHE.md        (ecrite a partir de la RELECTURE du FBX)
#   tools/blender/finish_groomer_studio.luau       (finition dans Studio : couleurs, collisions, Attachment DriverSeat)
#   docs/reports/dameuse-test/blender-vs-planche01.png  (planche 01 a gauche, rendu sous un angle proche a droite)
#   docs/reports/dameuse-test/blender-avant-apres.png   (greybox actuel reconstruit depuis le code a gauche, v1 a droite)
#   assets/textures/polyhaven/blue_metal_plate/blue_metal_plate_<carte>_1k_met.png (copies 8 bits RVB pour Roblox)
#
# Repere : metres, 1 stud = 0,28 m, origine au sol au centre de la boite englobante ; AVANT (lame) cote +Y Blender
# = -Z Roblox apres FinishImport (convention du kit, Art Bible §21). X = largeur, Z = hauteur.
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

NAME = "MET_Vehicle_Groomer_A"
BUDGET = 8000                       # propose (Art Bible lot B : 3 000) ; justification dans la fiche
STUD = K.STUD
R = math.radians
GREY = dict(width=13.0, length=23.5, height=11.6)   # greybox actuel (studs) : chenilles +-6,5, lame -11 a fraise +12,5, gyrophare 11,6

P_BLEND = os.path.join(ROOT, "assets", "blender", "vehicles", "groomer.blend")
P_FBX = os.path.join(ROOT, "assets", "models", "vehicles", "groomer.fbx")
P_PNG = os.path.join(ROOT, "assets", "models", "vehicles", "groomer_preview.png")
P_FICHE = os.path.join(ROOT, "assets", "models", "vehicles", "groomer_FICHE.md")
P_LUAU = os.path.join(ROOT, "tools", "blender", "finish_groomer_studio.luau")
P_CMP = os.path.join(ROOT, "docs", "reports", "dameuse-test", "blender-avant-apres.png")
P_REFCMP = os.path.join(ROOT, "docs", "reports", "dameuse-test", "blender-vs-planche01.png")
P_REF01 = os.path.join(ROOT, "assets", "references", "objets", "01_dameuse.png")
TEXDIR = os.path.join(ROOT, "assets", "textures", "polyhaven")

# ---------------------------------------------------------------------------------------------------------
# Cles de matiere. Les trois zones recolorables portent les suffixes lus par CustomizeRules.SlotOfName.
K.PALETTE["Primary"] = ("C8282E", "SmoothPlastic", 0.35, 0.0, True, "carrosserie rouge (emplacement 1)")
K.PALETTE["Secondary"] = ("C8282E", "SmoothPlastic", 0.35, 0.0, True, "toit de cabine (emplacement 2)")
K.PALETTE["Accent"] = ("3A3E44", "Metal", 0.55, 0.0, True, "lame (emplacement 3)")
SLOTS = {"Primary": 1, "Secondary": 2, "Accent": 3}
COLLIDE = {"Primary": "Default", "Secondary": "Box", "Accent": "Default", "Iron": "Default", "Rubber": "Default",
           "GlassDark": "Box", "Steel": None, "Light": None, "Snow": None}

TEX = {"Iron": dict(id="blue_metal_plate", tile=2.50, tint="34373B",
                    use="châssis, garde-boue et plateau arrière, cadres de chenille, montants de cabine, rampe, carter et tambour de fraise, vérins, barre de phares, rétroviseurs, crampons")}

def tex_src(kind):
    t = TEX["Iron"]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k.png")

def tex_path(kind):
    t = TEX["Iron"]
    return os.path.join(TEXDIR, t["id"], f"{t['id']}_{kind}_1k_met.png")

def make_maps():
    """Copies pretes pour Roblox (8 bits, RVB sans alpha). Couleur : desaturee (luminance) puis calee sur la teinte
    visee (graphite #34373B, la planche montre un acier peint presque noir) ; normale (OpenGL) et rugosite inchangees."""
    info = {}
    for kind in ("diff", "nor_gl", "rough"):
        src = tex_src(kind)
        if not os.path.exists(src):
            raise SystemExit("texture manquante : " + src)
        im = bpy.data.images.load(src)
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
        if kind == "diff":
            mean = px[..., :3].reshape(-1, 3).mean(0)
            lum = px[..., 0] * 0.2126 + px[..., 1] * 0.7152 + px[..., 2] * 0.0722
            target = np.array([int(TEX["Iron"]["tint"][i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)
            gain = target / max(float(lum.mean()), 1e-4)
            px[..., :3] = np.clip(lum[..., None] * gain[None, None, :], 0.0, 1.0)
            info = dict(src_mean="%02X%02X%02X" % tuple((mean * 255).round().astype(int)),
                        gain=[round(float(g), 3) for g in gain])
        if kind == "rough":
            px[..., 1] = px[..., 0]; px[..., 2] = px[..., 0]
        px[..., 3] = 1.0
        dst = tex_path(kind)
        new = bpy.data.images.new(os.path.basename(dst), w, h, alpha=False)
        new.colorspace_settings.name = "Non-Color"
        new.pixels[:] = px.ravel()
        new.filepath_raw = dst
        new.file_format = "PNG"
        new.save()
        bpy.data.images.remove(im)
        bpy.data.images.remove(new)
    return info

# ---------------------------------------------------------------------------------------------------------
# Dimensions (metres). Chenilles : 2 x 0,96 m de large, axes a +-1,22 m ; 5 galets porteurs, barbotin arriere,
# roue tendeuse avant surelevee. Les hauteurs du train roulant sont decalees de G (hauteur des crampons) pour que
# les crampons du brin inferieur touchent le sol en z = 0.
G = 0.065              # hauteur des crampons
BELT = 0.07            # epaisseur de la bande
TW = 0.85              # largeur d'une chenille
XT = 1.075             # axe d'une chenille (voie hors tout 3,00 m)
WR, WZ = 0.30, 0.30 + G          # galets porteurs : rayon, hauteur de l'axe (bas de bande en z = G)
ROAD_Y = (-1.30, -0.65, 0.0, 0.65, 1.30)
IDL = (1.95, 0.38 + G, 0.33)     # roue tendeuse avant (y, z, r)
SPR = (-1.98, 0.40 + G, 0.36)    # barbotin arriere (y, z, r)
ZD0, ZD1 = 1.04, 1.11            # garde-boue / plancher (dessous, dessus)
# cabine (avant), compartiment moteur (milieu), plateau (arriere)
CX = 1.00                        # demi-largeur de la cabine
CY0, CY1 = 0.55, 2.02            # arriere / avant de la cabine (pied du pare-brise)
ZG = 1.50                        # bas des vitres (dessus de la coque basse = plancher visible)
ZR = 2.78                        # dessous du toit (haut des vitres)
SEAT_Y = 1.10                    # axe du siege du conducteur
SEAT_TOP = 1.62                  # dessus de l'assise
HRP_ABOVE = 1.5 * STUD           # le HumanoidRootPart assis est ~1,5 stud au-dessus de l'assise
YB = 2.90                        # bord d'attaque de la lame (au centre)
BLADE_H = 1.05
WING_X, WING_A = 1.25, 28.0      # debut des ailes de la lame, angle vers l'avant
BX = 1.88                        # demi-largeur de la lame (ailes comprises) = 3,76 m = 13,4 studs (greybox : 13)
TILL_C = (-3.25, 0.30)           # axe du tambour de fraise (y, z)

class Groomer(K.Asset):
    pass

def beam(a, key, p0, p1, w, h, side=(1, 0, 0), bevel=0.0, smooth=False):
    """Piece de section w (selon side) x h entre deux points."""
    p0, p1 = Vector(p0), Vector(p1)
    ax = p1 - p0
    L = ax.length
    x = ax.normalized()
    y = Vector(side) - x * Vector(side).dot(x)
    if y.length < 1e-6:
        y = Vector((0, 0, 1)) - x * x.z
    y.normalize()
    z = x.cross(y)
    rot = Matrix((x, y, z)).transposed().to_euler("XYZ")
    return a.box(key, (L, w, h), (p0 + p1) / 2, rot=tuple(rot), bevel=bevel, smooth=smooth)

def tube(a, key, p0, p1, r, seg=6):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    rot = d.normalized().to_track_quat("Z", "Y").to_euler()
    return a.cyl(key, r, d.length, tuple(p0), rot=tuple(rot), seg=seg)

def wheel_rot(sx):
    return (0, R(90) if sx > 0 else R(-90), 0)

def side_prism(a, key, prof, x0, x1, bevel=0.0, smooth=False):
    """Profil (y, z) du plan lateral, extrude en X de x0 a x1."""
    return a.prism(key, prof, abs(x1 - x0), ((x0 + x1) / 2, 0, 0), rot=(0, 0, R(90)), bevel=bevel, smooth=smooth)

# ---------------------------------------------------------------------------------------------------------
def hull2d(pts):
    pts = sorted(set(pts))
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]     # sens trigonometrique (y a droite, z en haut)

def resample(poly, n):
    """n points equidistants sur le polygone ferme ; renvoie [(P, tangente, normale exterieure)] et le perimetre."""
    P = [Vector(p) for p in poly]
    seg = [(P[i], P[(i + 1) % len(P)]) for i in range(len(P))]
    lens = [(b - a).length for a, b in seg]
    per = sum(lens)
    out = []
    for k in range(n):
        s = per * k / n
        i = 0
        while s > lens[i]:
            s -= lens[i]; i += 1
        a, b = seg[i]
        t = (b - a).normalized()
        out.append((a + (b - a) * (s / max(lens[i], 1e-9)), t, Vector((t.y, -t.x))))
    # tangente lissee (moyenne des voisins) pour orienter les crampons dans les virages
    sm = []
    for k in range(n):
        p, _, _ = out[k]
        t = (out[(k + 1) % n][0] - out[k - 1][0]).normalized()
        sm.append((p, t, Vector((t.y, -t.x))))
    return sm, per

def track_contour():
    circles = [(y, WZ, WR) for y in ROAD_Y] + [IDL, SPR]
    pts = []
    for cy, cz, r in circles:
        rr = r + BELT
        for i in range(96):
            t = 2 * math.pi * i / 96
            pts.append((round(cy + rr * math.cos(t), 6), round(cz + rr * math.sin(t), 6)))
    return hull2d(pts)

def build_track(a, sx, rng):
    poly = track_contour()
    x0, x1 = sx * XT - TW / 2, sx * XT + TW / 2
    ring, per = resample(poly, 56)
    bm = a.bm("Rubber")
    rows = []
    for p, t, n in ring:
        q = p - n * BELT
        rows.append([bm.verts.new((x0, p.x, p.y)), bm.verts.new((x1, p.x, p.y)),
                     bm.verts.new((x1, q.x, q.y)), bm.verts.new((x0, q.x, q.y))])
    m = len(rows)
    for i in range(m):
        A, B = rows[i], rows[(i + 1) % m]
        bm.faces.new((A[0], B[0], B[1], A[1]))
        bm.faces.new((A[3], A[2], B[2], B[3]))
        bm.faces.new((A[0], A[3], B[3], B[0]))
        bm.faces.new((A[1], B[1], B[2], A[2]))
    a._piece(bm, [v for r in rows for v in r], True, 0)
    # crampons (barres transversales) tous les ~27 cm
    ng = int(round(per / 0.27))
    cr, _ = resample(poly, ng)
    for p, t, n in cr:
        c = p + n * (G / 2)
        ang = math.atan2(t.y, t.x)
        a.box("Iron", (TW + 0.08, 0.065, G), (sx * XT, c.x, c.y), rot=(ang, 0, 0))
    # neige tassee sur le brin superieur
    tops = [(p, t) for p, t, n in cr if p.y > 0.80 and -1.6 < p.x < 1.5]
    for p, t in rng.sample(tops, min(3, len(tops))):
        a.box("Snow", (TW * rng.uniform(0.35, 0.7), rng.uniform(0.18, 0.34), 0.05),
              (sx * XT + rng.uniform(-0.2, 0.2), p.x, p.y + G + 0.01), rot=(math.atan2(t.y, t.x), 0, 0), bevel=0.02, smooth=True)
    # cadre de chenille (masque l'interieur de la boucle), galets, roue tendeuse, barbotin
    a.box("Iron", (0.30, 3.70, 0.40), (sx * XT, -0.02, 0.48))
    xo = sx * (XT + TW / 2 - 0.26)
    xf = sx * (XT + TW / 2 - 0.10)
    for y in ROAD_Y:
        a.cyl("Rubber", WR, 0.16, (xo, y, WZ), rot=wheel_rot(sx), seg=12)
        a.cyl("Steel", 0.11, 0.035, (xf, y, WZ), rot=wheel_rot(sx), seg=8)
    cy, cz, r = IDL
    a.cyl("Rubber", r, 0.16, (xo, cy, cz), rot=wheel_rot(sx), seg=14)
    a.cyl("Steel", 0.12, 0.035, (xf, cy, cz), rot=wheel_rot(sx), seg=8)
    cy, cz, r = SPR
    teeth = 12
    prof = []
    for i in range(teeth * 2):
        ang = 2 * math.pi * i / (teeth * 2)
        rr = r if i % 2 == 0 else r - 0.05
        prof.append((cy + rr * math.cos(ang), cz + rr * math.sin(ang)))
    side_prism(a, "Iron", prof, sx * (XT + TW / 2 - 0.26), sx * (XT + TW / 2 - 0.12))
    a.cyl("Steel", 0.14, 0.04, (sx * (XT + TW / 2 - 0.12), cy, cz), rot=wheel_rot(sx), seg=10)

def blade_profile():
    """Moule de lame concave vu de profil : (y, z) de bas en haut, face avant."""
    out = []
    for i in range(9):
        s = i / 8
        z = 0.03 + BLADE_H * s
        y = YB - 0.24 * math.sin(math.pi * s * 0.92) + 0.07 * s * s
        out.append((y, z))
    return out

def blade_dy(x):
    ax = abs(x)
    return (ax - WING_X) * math.tan(R(WING_A)) if ax > WING_X else 0.0

def build_blade(a):
    prof = blade_profile()
    cols = [-BX, -WING_X, -0.6, 0.0, 0.6, WING_X, BX]
    T = 0.06
    bm = a.bm("Accent")
    F, B = [], []
    for x in cols:
        dy = blade_dy(x)
        F.append([bm.verts.new((x, y + dy, z)) for y, z in prof])
        B.append([bm.verts.new((x, y + dy - T, z)) for y, z in prof])
    nc, nk = len(cols), len(prof)
    for c in range(nc - 1):
        for k in range(nk - 1):
            bm.faces.new((F[c][k], F[c + 1][k], F[c + 1][k + 1], F[c][k + 1]))
            bm.faces.new((B[c][k], B[c][k + 1], B[c + 1][k + 1], B[c + 1][k]))
        bm.faces.new((F[c][0], B[c][0], B[c + 1][0], F[c + 1][0]))
        bm.faces.new((F[c][-1], F[c + 1][-1], B[c + 1][-1], B[c][-1]))
    bm.faces.new(F[0] + list(reversed(B[0])))
    bm.faces.new(F[-1] + list(reversed(B[-1])))
    a._piece(bm, [v for col in F + B for v in col], True, 0)
    # couteau d'usure (acier nu) au pied de la lame
    for i in range(len(cols) - 1):
        xa, xb = cols[i], cols[i + 1]
        beam(a, "Steel", (xa, YB + blade_dy(xa) - 0.03, 0.075), (xb, YB + blade_dy(xb) - 0.03, 0.075), 0.10, 0.09, side=(0, 1, 0))
    # nervures arriere, poutre de poussee, rambarde superieure, flasques d'extremite
    for x in (-1.0, -0.35, 0.35, 1.0):
        back = [(y - T + 0.005, z) for y, z in prof[1:-1]]
        prof_r = back + [(YB - 0.44, prof[-2][1]), (YB - 0.44, prof[1][1])]
        side_prism(a, "Accent", prof_r, x - 0.03, x + 0.03)
    a.box("Accent", (1.45, 0.14, 0.16), (0, YB - 0.47, 0.52), bevel=0.01)
    for sx in (-1, 1):
        tube(a, "Accent", (sx * 0.02, YB + 0.04, BLADE_H + 0.03 + 0.18), (sx * WING_X, YB + 0.04, BLADE_H + 0.03 + 0.18), 0.03)
        tube(a, "Accent", (sx * WING_X, YB + 0.04, BLADE_H + 0.21), (sx * (BX - 0.05), YB + 0.04 + blade_dy(BX - 0.05), BLADE_H + 0.21), 0.03)
        for x in (0.45, WING_X, BX - 0.05):
            tube(a, "Accent", (sx * x, YB + 0.04 + blade_dy(x), BLADE_H + 0.0), (sx * x, YB + 0.04 + blade_dy(x), BLADE_H + 0.23), 0.022)
        # flasque d'extremite (plaque verticale au bout de l'aile)
        prof_e = [(y + blade_dy(BX) - 0.06, z) for y, z in prof] + [(YB + blade_dy(BX) - 0.40, prof[-1][1]), (YB + blade_dy(BX) - 0.40, 0.03)]
        side_prism(a, "Accent", prof_e, sx * (BX - 0.02), sx * BX)
    # bras de poussee et verins (cotes chassis)
    for sx in (-1, 1):
        beam(a, "Iron", (sx * 0.55, 2.15, 0.42), (sx * 0.62, YB - 0.52, 0.50), 0.14, 0.14, side=(1, 0, 0), bevel=0.012)
        beam(a, "Iron", (sx * 0.42, 2.20, 1.18), (sx * 0.50, 2.55, 0.84), 0.11, 0.11, side=(1, 0, 0))
        tube(a, "Steel", (sx * 0.50, 2.48, 0.90), (sx * 0.56, YB - 0.42, 0.62), 0.03, seg=8)
    a.box("Iron", (0.34, 0.40, 0.26), (0, 2.42, 0.62), bevel=0.02)
    beam(a, "Iron", (0, 2.25, 1.02), (0, YB - 0.45, 0.70), 0.12, 0.12, side=(1, 0, 0))
    # neige sur la levre et au pied des ailes
    pz = prof[-1]
    a.box("Snow", (2.0, 0.09, 0.05), (0.1, pz[0] - 0.03, pz[1] + 0.02), bevel=0.02, smooth=True)

def build_chassis(a):
    a.box("Iron", (1.28, 4.55, 0.70), (0, -0.05, 0.65), bevel=0.02)
    a.box("Iron", (2 * (XT + TW / 2) + 0.04, 4.70, ZD1 - ZD0), (0, -0.05, (ZD0 + ZD1) / 2), bevel=0.012)
    for sx in (-1, 1):        # rebord vertical des garde-boue
        a.box("Iron", (0.03, 4.70, 0.12), (sx * (XT + TW / 2 + 0.035), -0.05, ZD0 + 0.0), bevel=0.005)
    # plateau arriere : coffre bas et rambarde tubulaire
    a.box("Iron", (2.70, 1.40, 0.24), (0, -1.68, ZD1 + 0.12), bevel=0.02)
    zr = ZD1 + 0.55
    posts = [(-1.38, -2.34), (1.38, -2.34), (-1.38, -1.00), (1.38, -1.00), (-0.45, -2.34), (0.45, -2.34), (-1.38, -1.67), (1.38, -1.67)]
    for x, y in posts:
        tube(a, "Iron", (x, y, ZD1), (x, y, zr), 0.022)
    for p0, p1 in (((-1.38, -2.34), (1.38, -2.34)), ((-1.38, -2.34), (-1.38, -1.00)), ((1.38, -2.34), (1.38, -1.00))):
        tube(a, "Iron", (p0[0], p0[1], zr), (p1[0], p1[1], zr), 0.025)
        tube(a, "Iron", (p0[0], p0[1], zr - 0.25), (p1[0], p1[1], zr - 0.25), 0.018)
    a.box("Snow", (1.6, 0.6, 0.06), (-0.35, -1.80, ZD1 + 0.27), bevel=0.025, smooth=True)
    a.box("Snow", (0.42, 0.9, 0.05), (1.24, -0.2, ZD1 + 0.02), bevel=0.02, smooth=True)
    a.box("Snow", (0.40, 0.7, 0.05), (-1.25, 1.30, ZD1 + 0.02), bevel=0.02, smooth=True)

def rrect(xh, y0, y1, z, r, n=3):
    """Contour d'un rectangle a coins arrondis (demi-largeur xh, de y0 a y1) a la hauteur z."""
    pts = []
    for cx, cy, a0 in ((xh - r, y1 - r, 0), (-xh + r, y1 - r, 90), (-xh + r, y0 + r, 180), (xh - r, y0 + r, 270)):
        for i in range(n + 1):
            t = R(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t), z))
    return pts

def slab(a, key, corners, t):
    """Plaque mince a 4 coins (dans l'ordre), epaisseur t centree sur le plan des coins."""
    c = [Vector(p) for p in corners]
    n = (c[1] - c[0]).cross(c[3] - c[0]).normalized() * (t / 2)
    verts = [tuple(p - n) for p in c] + [tuple(p + n) for p in c]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    a.faces(key, verts, faces)

def build_engine(a):
    """Compartiment moteur derriere la cabine : coque en coin (enveloppe convexe arrondie, flancs rentrants),
    grille laterale, echappement."""
    y0, y1 = -0.95, CY0 + 0.02
    pts = rrect(1.06, y0, y1, ZD1, 0.06) + rrect(1.05, y0 + 0.02, y1, 1.48, 0.08)
    for sx in (-1, 1):
        pts += [(sx * 0.96, y, z) for y, z in ((y1, 1.84), (-0.25, 1.84), (-0.72, 1.70), (y0 + 0.02, 1.56))]
        pts += [(sx * 0.88, y, z) for y, z in ((y1 - 0.04, 1.89), (-0.22, 1.89))]
    a.hull("Primary", pts, smooth=True)
    for sx in (-1, 1):
        rot = (0, -sx * R(14.0), 0)
        a.box("Iron", (0.04, 0.46, 0.26), (sx * 1.02, -0.45, 1.62), rot=rot)
        for k in range(4):
            a.box("Iron", (0.05, 0.44, 0.022), (sx * (1.04 - k * 0.015), -0.45, 1.53 + k * 0.06), rot=rot)
        a.box("Primary", (0.04, 1.10, 0.05), (sx * 1.065, -0.15, 1.24), bevel=0.012)   # moulure basse
    tube(a, "Iron", (-0.70, 0.28, 1.80), (-0.70, 0.28, 2.62), 0.07, seg=10)
    a.cyl("Iron", 0.075, 0.08, (-0.70, 0.28, 2.62), rot=(R(-35), 0, 0), seg=10)
    a.box("Snow", (1.2, 0.42, 0.05), (0.15, -0.02, 1.89), bevel=0.02, smooth=True)

def build_cab(a):
    zf = ZD1
    TI = 0.10                       # rentree du vitrage en haut (flancs inclines vers l'interieur)
    xt = CX - TI                    # demi-largeur sous le toit
    # bas de caisse rouge : coque arrondie, nez bombe portant les phares ; son dessus sert de plancher visible
    pts = rrect(CX, CY0, CY1 + 0.20, zf, 0.08) + rrect(CX, CY0, CY1 + 0.27, 1.30, 0.12) + rrect(CX - 0.01, CY0, CY1 + 0.10, ZG, 0.10)
    a.hull("Primary", pts, smooth=True)
    for sx in (-1, 1):
        a.box("Primary", (0.08, 0.24, 0.30), (sx * (CX - 0.02), CY1 + 0.10, 1.26), bevel=0.03, smooth=True)   # ailes des phares
        for x in (0.52, 0.76):
            a.box("Light", (0.17, 0.03, 0.07), (sx * x, CY1 + 0.275, 1.30))
        a.box("Light", (0.08, 0.03, 0.05), (sx * 0.84, CY1 + 0.105, ZG - 0.07))
        a.box("Iron", (0.025, 0.22, 0.03), (sx * (CX + 0.005), 1.18, 1.40))       # poignee de porte
    # paroi arriere (acier peint sombre, trapeze), tapis de sol, vitre arriere
    a.box("Rubber", (2 * CX - 0.16, CY1 - CY0 - 0.10, 0.012), (0, (CY0 + CY1) / 2 + 0.02, ZG + 0.006))
    a.prism("Iron", [(-CX, ZG - 0.02), (CX, ZG - 0.02), (xt, ZR), (-xt, ZR)], 0.06, (0, CY0 + 0.03, 0))
    slab(a, "GlassDark", [(-0.75, CY0 - 0.01, 1.98), (0.75, CY0 - 0.01, 1.98), (0.70, CY0 - 0.01, 2.68), (-0.70, CY0 - 0.01, 2.68)], 0.02)
    # montants noirs inclines, appuis, traverse haute
    for sx in (-1, 1):
        for yb, yt in ((CY1, CY1 + 0.10), (1.30, 1.30), (CY0 + 0.06, CY0 + 0.06)):
            beam(a, "Iron", (sx * (CX - 0.035), yb, ZG), (sx * (xt - 0.035), yt, ZR), 0.07, 0.07, side=(0, 1, 0))
        a.box("Iron", (0.08, CY1 - CY0 + 0.04, 0.05), (sx * (CX - 0.03), (CY0 + CY1) / 2, ZG))
        # vitres laterales (deux panneaux inclines)
        for ya, yb in ((CY0 + 0.10, 1.26), (1.34, CY1 - 0.02)):
            xa, xb = sx * (CX - 0.035), sx * (xt - 0.035)
            yb2 = yb + (0.10 if yb > CY1 - 0.05 else 0.0)
            slab(a, "GlassDark", [(xa, ya, ZG + 0.03), (xa, yb, ZG + 0.03), (xb, yb2, ZR - 0.02), (xb, ya, ZR - 0.02)], 0.02)
        # poignee de maintien le long du montant avant, retroviseur sur bras
        tube(a, "Steel", (sx * (CX + 0.05), CY1 + 0.03, 1.60), (sx * (xt + 0.05), CY1 + 0.10, 2.52), 0.018)
        for f in (0.05, 0.95):
            p = Vector((sx * (CX + 0.05), CY1 + 0.03, 1.60)).lerp(Vector((sx * (xt + 0.05), CY1 + 0.10, 2.52)), f)
            tube(a, "Steel", (p.x - sx * 0.07, p.y, p.z), tuple(p), 0.015)
        beam(a, "Iron", (sx * (CX - 0.07), CY1 + 0.06, 2.42), (sx * (CX + 0.22), CY1 + 0.16, 2.47), 0.03, 0.03, side=(0, 0, 1))
        a.box("Iron", (0.06, 0.13, 0.30), (sx * (CX + 0.25), CY1 + 0.16, 2.34), bevel=0.015)
        a.box("GlassDark", (0.065, 0.11, 0.26), (sx * (CX + 0.25), CY1 + 0.15, 2.34))
    a.box("Iron", (2 * CX - 0.04, 0.06, 0.06), (0, CY1 + 0.03, ZG))
    a.box("Iron", (2 * xt, 0.07, 0.07), (0, CY1 + 0.10, ZR))
    slab(a, "GlassDark", [(-CX + 0.06, CY1 + 0.01, ZG + 0.03), (CX - 0.06, CY1 + 0.01, ZG + 0.03),
                          (xt - 0.06, CY1 + 0.10, ZR - 0.03), (-xt + 0.06, CY1 + 0.10, ZR - 0.03)], 0.02)
    beam(a, "Iron", (0.05, CY1 + 0.045, ZG + 0.06), (-0.45, CY1 + 0.085, 2.40), 0.02, 0.02, side=(0, 1, 0))   # essuie-glace
    # toit (emplacement 2) : coque arrondie a visiere ; barre de phares de travail ; gyrophares
    a.hull("Secondary", rrect(xt + 0.07, CY0 - 0.05, CY1 + 0.24, ZR, 0.08) + rrect(xt - 0.02, CY0 + 0.03, CY1 + 0.10, ZR + 0.14, 0.14), smooth=True)
    a.box("Iron", (1.50, 0.12, 0.09), (0, CY1 + 0.17, ZR + 0.15), bevel=0.01)
    for sx in (-1, 1):
        for x in (0.22, 0.42, 0.62):
            a.box("Light", (0.13, 0.03, 0.065), (sx * x, CY1 + 0.235, ZR + 0.15))
        a.cyl("Iron", 0.075, 0.04, (sx * 0.70, CY1 - 0.15, ZR + 0.13), seg=10)
        a.cyl("Light", 0.06, 0.12, (sx * 0.70, CY1 - 0.15, ZR + 0.17), seg=10)
        a.cone("Light", 0.06, 0.04, (sx * 0.70, CY1 - 0.15, ZR + 0.29), seg=10, rtop=0.03)
    # interieur : siege du conducteur au centre (pose sur le dessus de la coque), pupitre, accoudoirs a manettes
    zc = SEAT_TOP
    a.box("Rubber", (0.56, 0.50, zc - ZG + 0.02), (0, SEAT_Y, (ZG - 0.02 + zc) / 2), bevel=0.03)
    a.box("Rubber", (0.56, 0.10, 0.62), (0, SEAT_Y - 0.30, zc + 0.31), rot=(R(-8), 0, 0), bevel=0.03)
    a.box("Rubber", (0.30, 0.08, 0.16), (0, SEAT_Y - 0.34, zc + 0.72), bevel=0.02)
    a.box("Rubber", (2 * CX - 0.25, 0.22, 0.12), (0, CY1 - 0.04, ZG + 0.06))
    for sx in (-1, 1):
        a.box("Rubber", (0.12, 0.42, 0.10), (sx * 0.62, SEAT_Y + 0.05, zc + 0.12), bevel=0.015)
        a.cyl("Iron", 0.018, 0.12, (sx * 0.62, SEAT_Y + 0.20, zc + 0.17), seg=6)

def build_tiller(a):
    cy, cz = TILL_C
    yh = -2.38                      # arriere du plateau
    # attelage (rouge) : bras superieurs releves en col de cygne, bras inferieurs, contrefiches, traverses ; verin central
    for sx in (-1, 1):
        beam(a, "Primary", (sx * 0.85, yh + 0.05, 1.12), (sx * 0.85, yh - 0.42, 1.34), 0.10, 0.10, side=(1, 0, 0), bevel=0.01)
        beam(a, "Primary", (sx * 0.85, yh - 0.42, 1.34), (sx * 0.85, cy + 0.22, 0.76), 0.10, 0.10, side=(1, 0, 0), bevel=0.01)
        beam(a, "Primary", (sx * 0.55, yh + 0.02, 0.45), (sx * 0.55, cy + 0.36, 0.45), 0.10, 0.10, side=(1, 0, 0), bevel=0.01)
        beam(a, "Primary", (sx * 0.85, yh - 0.42, 1.30), (sx * 0.55, yh - 0.12, 0.47), 0.07, 0.07, side=(0, 1, 0))
    beam(a, "Primary", (-0.95, yh - 0.42, 1.34), (0.95, yh - 0.42, 1.34), 0.10, 0.10, side=(0, 1, 0), bevel=0.01)
    beam(a, "Primary", (-1.25, cy + 0.22, 0.78), (1.25, cy + 0.22, 0.78), 0.10, 0.10, side=(0, 1, 0), bevel=0.01)
    beam(a, "Iron", (0, yh + 0.05, 1.45), (0, yh - 0.55, 1.22), 0.12, 0.12, side=(1, 0, 0))
    tube(a, "Steel", (0, yh - 0.50, 1.24), (0, cy + 0.24, 0.84), 0.03, seg=8)
    # carter en arc (rouge) au-dessus du tambour
    HW = 1.55
    ro, ri = 0.40, 0.36
    outer = [(cy + ro * math.cos(R(t)), cz + ro * math.sin(R(t))) for t in range(20, 171, 15)]
    inner = [(cy + ri * math.cos(R(t)), cz + ri * math.sin(R(t))) for t in range(170, 19, -15)]
    side_prism(a, "Primary", outer + inner, -HW, HW)
    # flasques laterales en croissant (rouges : une seule couleur vive par objet, Art Bible §20)
    rr = 0.43
    ri2 = 0.31
    prof = ([(cy + rr * math.cos(R(t)), cz + rr * math.sin(R(t))) for t in range(-10, 191, 20)] +
            [(cy + ri2 * math.cos(R(t)), cz + ri2 * math.sin(R(t))) for t in range(190, -11, -20)])     # croissant : le tambour reste visible
    for sx in (-1, 1):
        side_prism(a, "Primary", prof, sx * HW, sx * (HW + 0.04))
    # tambour (acier peint) et couronnes de dents (acier nu)
    a.cyl("Iron", 0.19, 2 * HW - 0.02, (-HW + 0.01, cy, cz), rot=(0, R(90), 0), seg=12)
    for i in range(5):
        x = -1.30 + i * (2.6 / 4)
        star_prof = []
        for k in range(16):
            ang = 2 * math.pi * k / 16
            r2 = 0.26 if k % 2 == 0 else 0.20
            star_prof.append((cy + r2 * math.cos(ang), cz + r2 * math.sin(ang)))
        side_prism(a, "Steel", star_prof, x - 0.012, x + 0.012)
    # peigne de finition (bande caoutchouc a dents) traine derriere
    top = Vector((0, cy - 0.40, cz + 0.06))
    bot = Vector((0, cy - 0.62, 0.015))
    d = top - bot
    L = d.length
    th = math.atan2(-d.y, d.z)
    teeth = 22
    W = 2 * HW - 0.04
    prof = [(-W / 2, L), (W / 2, L)]
    for i in range(teeth, -1, -1):
        x = -W / 2 + W * i / teeth
        prof.append((x, 0.0))
        if i > 0:
            prof.append((x - W / teeth / 2, 0.07))
    a.prism("Rubber", prof, 0.025, (0, bot.y, bot.z), rot=(th, 0, 0))
    a.box("Iron", (W + 0.04, 0.08, 0.06), (0, top.y, top.z), bevel=0.01)

def build(a):
    rng = random.Random(1952)
    for sx in (-1, 1):
        build_track(a, sx, rng)
    build_chassis(a)
    build_engine(a)
    build_cab(a)
    build_blade(a)
    build_tiller(a)

# ---------------------------------------------------------------------------------------------------------
def uv_basis(n):
    Z = Vector((0, 0, 1))
    if abs(n.z) < 0.7:
        u = Z.cross(n).normalized()
        v = n.cross(u)
    else:
        u = Vector((1, 0, 0))
        u = (u - n * u.dot(n)).normalized()
        v = n.cross(u)
    return u, v

def build_objects(a, coll, name_prefix=None):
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
        tile = TEX[key]["tile"] if key in TEX else 2.0
        for f in bm.faces:
            u_dir, v_dir = uv_basis(f.normal)
            for loop in f.loops:
                c = loop.vert.co
                loop[uv].uv = (c.dot(u_dir) / tile, c.dot(v_dir) / tile)
        oname = f"{name_prefix or a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        bm.to_mesh(me)
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs, shift

_PBR = {}
def pbr_material():
    if "Iron" in _PBR and _PBR["Iron"].name in bpy.data.materials:
        return _PBR["Iron"]
    m = bpy.data.materials.new("M_Iron_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    def img(kind, cs, x):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(tex_path(kind), check_existing=True)
        node.image.colorspace_settings.name = cs
        node.location = (x, 0)
        return node
    c = img("diff", "sRGB", -700)
    nt.links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
    r = img("rough", "Non-Color", -700)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nn = img("nor_gl", "Non-Color", -900)       # convention OpenGL (Y+), celle de Blender et de Roblox
    nt.links.new(nn.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = 0.0  # acier PEINT : dielectrique (pas de MetalnessMap)
    _PBR["Iron"] = m
    return m

def glass_preview():
    m = bpy.data.materials.new("M_GlassDark_Preview")
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*K.hex_rgb("2B3A4F"), 1)
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Alpha"].default_value = 0.45
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    return m

def preview_material(key):
    if key == "Iron":
        return pbr_material()
    if key == "GlassDark":
        return glass_preview()
    m = K.material(key)
    if key == "Accent":
        m.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value = 0.5
    return m

def measure(objs):
    mn, mx = K.world_bbox(objs)
    d = mx - mn
    return dict(triangles=sum(K.tri_count(o) for o in objs), parts={o.name: K.tri_count(o) for o in objs},
                dims_m=[round(d.x, 3), round(d.y, 3), round(d.z, 3)], min=[round(v, 3) for v in mn], max=[round(v, 3) for v in mx])

# ---------------------------------------------------------------------------------------------------------
# Greybox actuel, reconstruit a l'identique depuis BuildingModels.luau (buildGroomer) pour le comparatif.
# Roblox (x, y, z) studs, avant -Z  ->  Blender (x, -z, y) * 0,28 m, avant +Y.
GREYBOX = [  # (cle, taille (x, y, z) studs, centre (x, y, z) studs)
    ("PisteBlack", (3, 3, 18), (-5, 1.5, 0)), ("PisteBlack", (3, 3, 18), (5, 1.5, 0)),
    ("Red", (9, 3, 14), (0, 4.5, 2)), ("FabricCream", (8, 5, 7), (0, 8.5, -3)),
    ("GlassDark", (7, 3, 0.2), (0, 9, -6.55)), ("GlassDark", (0.2, 3, 5), (-4.05, 9, -3)), ("GlassDark", (0.2, 3, 5), (4.05, 9, -3)),
    ("Light", (4, 0.6, 1), (0, 11.3, -3)), ("Steel", (13, 3, 1), (0, 2.2, -10.5)),
    ("PisteBlack", (0.6, 0.6, 2.5), (-3, 2.6, -9.2)), ("PisteBlack", (0.6, 0.6, 2.5), (3, 2.6, -9.2)),
    ("PisteBlack", (11, 2, 3), (0, 1.6, 11)),
]
GREYBOX_SEAT = (0, 7.5, -2.5)   # Attachment DriverSeat (Cabin * (0, -1, 0.5)) en studs

def build_greybox(coll):
    a = K.Asset("Greybox")
    for key, s, c in GREYBOX:
        a.box(key, (s[0] * STUD, s[2] * STUD, s[1] * STUD), (c[0] * STUD, -c[2] * STUD, c[1] * STUD))
    objs = a.build_objects(coll)
    return objs

def mannequin(coll, hrp, seated=True, name="Avatar"):
    """Avatar Roblox R15 schematique (5 studs debout), pour l'echelle. Rendu seulement, jamais exporte."""
    a = K.Asset(name)
    s = STUD
    x, y, z = hrp
    if seated:
        a.box("Concrete", (2 * s, 1 * s, 2 * s), (x, y, z))
        a.box("Plaster", (1.2 * s, 1.2 * s, 1.2 * s), (x, y, z + 1.6 * s), bevel=0.03)
        for sx in (-1, 1):
            a.box("Concrete", (1 * s, 1 * s, 2 * s), (x + sx * 1.5 * s, y + 0.15 * s, z), bevel=0.01)
            a.box("Roof", (1 * s, 1.2 * s, 1 * s), (x + sx * 0.5 * s, y + 0.6 * s, z - 1.0 * s))
            a.box("Roof", (1 * s, 1 * s, 1.2 * s), (x + sx * 0.5 * s, y + 1.0 * s, z - 2.1 * s))
    else:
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
    cu.size = hw * 0.060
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

def render(bbox, path, text, res=(900, 600), direction=(-1.0, 1.25, 0.45), lens=35, margin=1.0, ortho=False):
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
    cam = K.frame_camera(sc, mn, mx, direction=direction, lens=lens, margin=margin, aspect=res[0] / res[1], ortho=ortho)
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

def composite_grid(rows, out, gap=8):
    """rows : liste de lignes, chaque ligne = liste de tableaux de pixels de meme hauteur."""
    lines = []
    for row in rows:
        h = row[0].shape[0]
        parts = []
        for i, px in enumerate(row):
            if i:
                parts.append(np.ones((h, gap, 4), dtype=np.float32))
            parts.append(px)
        lines.append(np.concatenate(parts, axis=1))
    W = max(l.shape[1] for l in lines)
    padded = []
    for l in lines:
        if l.shape[1] < W:
            l = np.concatenate([l, np.ones((l.shape[0], W - l.shape[1], 4), dtype=np.float32)], axis=1)
        padded.append(l)
    stack = []
    for i, l in enumerate(reversed(padded)):          # les pixels Blender partent du BAS
        if i:
            stack.append(np.ones((gap, W, 4), dtype=np.float32))
        stack.append(l)
    canvas = np.concatenate(stack, axis=0)
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("cmp", canvas.shape[1], canvas.shape[0], alpha=False)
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
    "Primary": "**emplacement 1** (suffixe `_Primary`) : capot avant et panneaux de cabine, paroi arrière, compartiment moteur, moulures, attelage, carter et flasques de la fraise",
    "Secondary": "**emplacement 2** (suffixe `_Secondary`) : toit de cabine et sa visière (se lit depuis la caméra de construction)",
    "Accent": "**emplacement 3** (suffixe `_Accent`) : lame (moule concave, ailes, nervures, poutre de poussée, rambarde, flasques)",
    "Iron": TEX["Iron"]["use"],
    "Rubber": "bandes des chenilles, galets et roue tendeuse, peigne de finition, siège, pupitre, accoudoirs, plancher",
    "Steel": "acier nu : couteau d'usure de la lame, moyeux, tiges de vérin, couronnes de dents de la fraise, poignées",
    "GlassDark": "pare-brise, vitres latérales et arrière, miroirs",
    "Light": "phares avant, feux de gabarit, 6 phares de travail sur le toit, 2 gyrophares",
    "Snow": "neige tassée (chenilles, plateau, capot, lèvre de lame)",
}

def write_luau(seat_studs):
    L = ["--!strict",
         "-- finish_groomer_studio.luau : GÉNÉRÉ par tools/blender/model_groomer_v1.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à",
         "-- ReplicatedStorage.MET_Assets.Vehicles.MET_Vehicle_Groomer_A, pivot au sol, avant vers -Z) : sélectionner ce Model,",
         "-- coller ce fichier dans la barre de commande. Pose matière + couleur d'origine des 3 zones recolorables (ApplyPalette",
         "-- ne les connaît pas, et peindrait `_Accent` en bleu de piste), les collisions, la transparence des vitres, et crée",
         "-- l'Attachment \"DriverSeat\" attendue par BuildingModels.CreateGroomer / GroomerService. Annulable (Ctrl+Z).",
         "-- Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "type Finish = { material: Enum.Material?, color: string?, collide: boolean, fidelity: Enum.CollisionFidelity? }",
         "local FINISH: { [string]: Finish } = {"]
    for key in ("Primary", "Secondary", "Accent", "Iron", "Rubber", "Steel", "GlassDark", "Light", "Snow"):
        hx, rbx = K.PALETTE[key][0], K.PALETTE[key][1]
        fid = COLLIDE[key]
        mat = f"Enum.Material.{rbx}" if key in SLOTS else "nil"
        col = f"\"{hx}\"" if key in SLOTS else "nil"
        L.append(f"\t{key} = {{ material = {mat}, color = {col}, collide = {'true' if fid else 'false'}, "
                 f"fidelity = {('Enum.CollisionFidelity.' + fid) if fid else 'nil'} }},")
    L.append("}")
    L += ["-- Place du conducteur (studs, repère du pivot du Model : sol, centre ; avant = -Z). HumanoidRootPart assis.",
          f"local SEAT = CFrame.new({seat_studs[0]:.2f}, {seat_studs[1]:.2f}, {seat_studs[2]:.2f})",
          "",
          "local selected = Selection:Get()[1]",
          "assert(selected and selected:IsA(\"Model\"), \"Sélectionner le Model MET_Vehicle_Groomer_A\")",
          "local model = selected :: Model",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition de la dameuse\")",
          "local done = 0",
          "for _, part in model:GetDescendants() do",
          "\tif part:IsA(\"MeshPart\") then",
          "\t\tlocal key = string.match(part.Name, \"_(%a+)$\")",
          "\t\tlocal f = if key then FINISH[key] else nil",
          "\t\tif f then",
          "\t\t\tif f.material then",
          "\t\t\t\tpart.Material = f.material",
          "\t\t\tend",
          "\t\t\tif f.color then",
          "\t\t\t\tpart.Color = Color3.fromHex(f.color)",
          "\t\t\tend",
          "\t\t\tpart.Anchored = true",
          "\t\t\tpart.CanTouch = false",
          "\t\t\tpart.CanCollide = f.collide",
          "\t\t\tpart.CanQuery = f.collide",
          "\t\t\tif f.fidelity then",
          "\t\t\t\tpart.CollisionFidelity = f.fidelity",
          "\t\t\tend",
          "\t\t\tif key == \"GlassDark\" then",
          "\t\t\t\tpart.Transparency = 0.45",
          "\t\t\telseif key == \"Light\" then",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\tend",
          "\t\t\tdone += 1",
          "\t\telse",
          "\t\t\twarn(`[MET] Pièce non reconnue : {part:GetFullName()}`)",
          "\t\tend",
          "\tend",
          "end",
          f"local body = model:FindFirstChild(\"{NAME}_Primary\", true)",
          "assert(body and body:IsA(\"BasePart\"), \"MeshPart _Primary introuvable\")",
          "local found = body:FindFirstChild(\"DriverSeat\")",
          "local seat: Attachment",
          "if found and found:IsA(\"Attachment\") then",
          "\tseat = found",
          "else",
          "\tseat = Instance.new(\"Attachment\")",
          "\tseat.Name = \"DriverSeat\"",
          "\tseat.Parent = body",
          "end",
          "seat.WorldCFrame = model:GetPivot() * SEAT",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Dameuse : {done} MeshPart(s) finies ; DriverSeat à {seat.Position} (local à _Primary)`)",
          ""]
    with open(P_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(L))

def write_fiche(res, src, tint, rel, seat_m, seat_studs):
    d = res["dims_m"]
    st = lambda v: v / STUD
    w_s, l_s, h_s = st(d[0]), st(d[1]), st(d[2])
    dev = lambda v, g: ("+" if v >= g else "−") + fr(abs(v - g) / g * 100, 1)
    L = []
    L.append(f"# Fiche d'import — Dameuse réaliste (`{NAME}`)\n")
    L.append(f"Lot **B** (Art Bible §26 bis, idée 3) · famille `vehicles` · généré le {datetime.date.today().isoformat()} par "
             f"`tools/blender/model_groomer_v1.py` (procédure « Remodélisation réaliste », DEC-034), d'après la planche du créateur "
             f"`assets/references/objets/01_dameuse.png`. Remplacera le greybox construit en code (`BuildingModels.luau`, `buildGroomer`) "
             f"**après accord du créateur** ; le greybox reste le repli tant que le modèle n'est pas rangé dans `MET_Assets`.\n")
    L.append("Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide "
             "(triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**\n")
    L.append("| Élément | Valeur |\n|---|---|")
    L.append(f"| Source | `{rel(P_BLEND)}` (matériaux de prévisualisation, texture en chemins relatifs) |")
    L.append(f"| Export | `{rel(P_FBX)}` ({res['fbx_bytes'] // 1024} Ko) — aperçu `{os.path.basename(P_PNG)}` — comparatifs `{rel(P_REFCMP)}`, `{rel(P_CMP)}` |")
    L.append("| Reproduire | `blender --background --factory-startup --python tools/blender/model_groomer_v1.py -- .` |")
    L.append(f"| Triangles (FBX relu) | **{res['triangles']}** (budget proposé {BUDGET}, voir « Budget ») — {'OK' if res['triangles'] <= BUDGET else 'DÉPASSÉ'} ; greybox : 13 Parts |")
    L.append(f"| Dimensions (m) | {fr(d[0])} × {fr(d[1])} × {fr(d[2])} (largeur X × longueur Y × hauteur Z Blender) |")
    L.append(f"| Dimensions (studs, 1 stud = 0,28 m) | {fr(w_s)} × {fr(l_s)} × {fr(h_s)} |")
    L.append(f"| **Size attendue dans Studio** (X, Y hauteur, Z longueur) | **{fr(w_s)} × {fr(h_s)} × {fr(l_s)} studs** (tolérance ± 2 %) |")
    L.append(f"| Emprise comparée au greybox | largeur {fr(w_s)} / {fr(GREY['width'], 1)} studs ({dev(w_s, GREY['width'])} %), "
             f"longueur {fr(l_s)} / {fr(GREY['length'], 1)} ({dev(l_s, GREY['length'])} %), hauteur {fr(h_s)} / {fr(GREY['height'], 1)} "
             f"({dev(h_s, GREY['height'])} %) — tolérance demandée ± 10 % |")
    L.append(f"| Garage (`Config/Buildings`, 20 × 28 studs, dameuse garée en (0 ; 0,6 ; −0,5)) | passage latéral {fr((20 - w_s) / 2)} studs de chaque côté "
             f"(greybox : 3,5 ; la lame basse dépasse, chenilles et garde-boue laissent {fr((20 - 2 * (XT + TW / 2 + 0.04) / STUD) / 2)}) ; longueur {fr(l_s)} dans 28 (fraise à {fr(28 / 2 - 0.5 - l_s / 2)} stud du mur du fond) |")
    L.append(f"| Origine | au sol, au centre de la boîte englobante (X et Y recentrés) ; min Z = {fr(res['min'][2], 3)} m |")
    L.append("| Orientation | **avant (lame) côté +Y Blender = −Z Roblox** après `FinishImport` (demi-tour du kit) ; fraise vers +Z Roblox |")
    L.append(f"| Maillages | {len(res['parts'])} objets (un par matière), triangulés, pas d'os, pas d'animation, pas de pièce mobile ; "
             "UV **à l'échelle réelle** (projection face par face, 1 répétition = 2,5 m sur `_Iron`) |")
    L.append("")
    L.append("## Pièces (une MeshPart par matière)\n")
    L.append("| MeshPart | Triangles | Material Roblox | Color | SurfaceAppearance | CanCollide (garée) | Usage |\n|---|---|---|---|---|---|---|")
    for pname, t in sorted(res["parts"].items()):
        key = pname.rsplit("_", 1)[1]
        hx, rbx = K.PALETTE[key][0], K.PALETTE[key][1]
        sa = f"oui (`{TEX[key]['id']}`)" if key in TEX else "non (matière Roblox)"
        fid = COLLIDE[key]
        L.append(f"| `{pname}` | {t} | {rbx} | #{hx} | {sa} | {('oui, ' + fid) if fid else 'non'} | {USAGE.get(key, '')} |")
    L.append("")
    L.append("## Couleurs personnalisables (contrat avec `BuildingModels.ApplyColors`)\n")
    L.append("- Les trois zones recolorables sont **trois MeshParts séparées** dont le nom finit par `_Primary`, `_Secondary`, `_Accent` : "
             "`CustomizeRules.SlotOfName` les reconnaît sans attribut. Aucune n'a de SurfaceAppearance (une ColorMap masquerait `Color`).")
    L.append("- Couleur d'origine (indice 0) : principal et secondaire rouge #C8282E (comme la planche 01 : carrosserie et toit rouges), "
             "accent graphite #3A3E44 (lame acier peint sombre de la planche). `ApplyColors` mémorise ces couleurs au premier passage.")
    L.append("- Le rouge reste la **seule couleur vive** (Art Bible §20) : les flasques orange de la fraise de la planche sont rouges ici ; "
             "les gyrophares sont des lumières (#FFB65C, Neon).")
    L.append("")
    L.append("## SurfaceAppearance (à poser par le Studio Director après l'envoi des images)\n")
    L.append("Une seule SurfaceAppearance, enfant de `" + NAME + "_Iron`. Images PNG 1024 × 1024, 8 bits RVB sans alpha "
             "(copies `_met` des cartes Poly Haven CC0 ; originaux 16 bits à côté). Pas de réglage de tuilage dans Roblox : la répétition "
             "est dans les UV du FBX. **Pas de MetalnessMap** : acier **peint** (diélectrique, métal = 0) ; pas de carte d'occlusion (Roblox n'en a pas, rien de cuit dans la couleur).\n")
    L.append("| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | MetalnessMap | 1 répétition | Densité |\n|---|---|---|---|---|---|---|")
    t = TEX["Iron"]
    L.append(f"| `{NAME}_Iron` | `{rel(tex_path('diff'))}` | `{rel(tex_path('nor_gl'))}` | `{rel(tex_path('rough'))}` | — (aucune) | "
             f"{fr(t['tile'])} m = {fr(t['tile'] / STUD)} studs | {round(1024 / t['tile'])} px/m |")
    L.append("")
    if tint:
        L.append(f"Carte couleur : scan d'acier peint bleu **désaturé** (luminance) puis calé sur le graphite #{t['tint']} de la planche "
                 f"(moyenne d'origine #{tint['src_mean']}, gains R, V, B = {tint['gain']}) : les rayures et éclats clairs restent, la teinte bleue disparaît. "
                 "Rugosité : canal unique recopié en gris. Normale : inchangée (convention OpenGL).\n")
    L.append("Nombre d'images à envoyer : **3**. Réglages : `AlphaMode = Overlay` (défaut), `ColorMap` en sRGB (défaut).\n")
    L.append("## Collisions\n")
    L.append("- Dameuse **garée** (sous-Model du garage) : `_Primary`, `_Accent`, `_Iron`, `_Rubber` en **Default** (décomposition convexe : "
             "chaque MeshPart regroupe des éléments éloignés) ; `_Secondary` (toit) et `_GlassDark` (vitres) en **Box** : la boîte des vitres "
             "ferme le volume de la cabine, un avatar ne peut pas y entrer ni s'y coincer. `_Steel`, `_Light`, `_Snow` : CanCollide = false.")
    L.append("- Dameuse **en route** : `CreateGroomer(true)` coupe déjà CanCollide et CanQuery sur toutes les pièces (rien à faire).")
    L.append("- Tout est posé par `tools/blender/finish_groomer_studio.luau` (généré par le même script).")
    L.append("")
    L.append("## Place du conducteur (Attachment `DriverSeat`)\n")
    L.append(f"- Assise du siège (centre de la cabine, x = 0) : dessus à z = {fr(SEAT_TOP)} m ; HumanoidRootPart assis ≈ 1,5 stud au-dessus "
             f"→ point **({fr(seat_m[0])} ; {fr(seat_m[1])} ; {fr(seat_m[2])}) m** dans le repère Blender recentré.")
    L.append(f"- Dans Studio (repère du pivot du Model, avant = −Z) : **CFrame.new({fr(seat_studs[0])}, {fr(seat_studs[1])}, {fr(seat_studs[2])})** studs, "
             f"orientation identité (regard vers −Z). Greybox actuel : (0 ; 7,5 ; −2,5).")
    L.append(f"- Garde au toit : tête d'un avatar R15 de 5 studs ≈ {fr((seat_m[2] + 2.2 * STUD))} m pour un dessous de toit à {fr(ZR)} m ; "
             f"largeur intérieure {fr(2 * CX - 0.14)} m (avatar bras compris ≈ 1,12 m). Vérifié en rendu avec un mannequin R15 schématique (comparatif avant/après), **pas en jeu**.")
    L.append("- L'Attachment ne peut pas venir du FBX : `finish_groomer_studio.luau` la crée sous `_Primary` et place son WorldCFrame.")
    L.append("")
    L.append("## Ce que le Lead devra brancher (aucun fichier de `src/` modifié par l'Art)\n")
    L.append("1. **Rien pour la dameuse en route** : `BuildingModels.CreateGroomer` utilise déjà `MET_Assets.Vehicles.MET_Vehicle_Groomer_A` "
             "s'il contient une Attachment `DriverSeat` (`buildFromAsset`, pivot remis à l'origine), et `GroomerService` lit `seat.WorldCFrame`.")
    L.append("2. **Dameuse garée** : `buildGarage` appelle encore `buildGroomer(groomer, CFrame.new(0, 0.6, -0.5), false)` en dur. Remplacer par "
             "`local groomer = BuildingModels.CreateGroomer(false)` puis `groomer:PivotTo(CFrame.new(0, 0.6, -0.5))` (même place, collisions gardées).")
    L.append("3. **Recoloration** : rien à changer. `ApplyColors` trouve `_Primary` (1), `_Secondary` (2), `_Accent` (3) par leur nom. "
             "Changement visible pour le joueur : l'emplacement 2 colore le **toit** (greybox : toute la cabine crème), l'emplacement 3 la **lame** (inchangé).")
    L.append("4. **Repli `seatCharacter`** sans DriverSeat : `pivot * CFrame.new(0, 7.5, -2.5)` ; avec ce modèle la valeur ci-dessus s'applique (à confirmer en jeu : "
             "si l'avatar flotte ou s'enfonce, corriger seulement `SEAT` dans le script de finition, pas le modèle).")
    L.append("5. Option : phares la nuit (SpotLight sur `_Light`) et gyrophares clignotants côté client pendant le passage (le modèle ne contient aucune lumière).")
    L.append("6. `Config/Buildings` (commentaire « dameuse greybox 13 x 24 studs ») : l'emprise du garage reste valable (voir tableau).")
    L.append("")
    L.append("## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)\n")
    L.append("1. Envoyer le `.fbx` (un seul envoi), puis `insert_asset` ; pas de rig, « Fusionner » décoché (une MeshPart par matière).")
    L.append(f"2. `FinishImport` avec `{{ name = \"{NAME}\", folder = \"Vehicles\", x = {w_s:.2f}, y = {h_s:.2f}, z = {l_s:.2f}, parts = {len(res['parts'])} }}` "
             "(créer `MET_Assets.Vehicles` s'il manque). Contrôler `orientation = ok` et que la **lame est côté −Z**.")
    L.append("3. Sélectionner le Model rangé, coller `tools/blender/finish_groomer_studio.luau` (couleurs des 3 zones, collisions, vitres 0,45, DriverSeat).")
    L.append("4. Envoyer les 3 images de `blue_metal_plate` (un envoi par image) et créer la SurfaceAppearance de `_Iron`.")
    L.append("5. Captures `Lighting.LightingStyle = Realistic` en qualité haute **et** basse, à côté du greybox, même angle 3/4 avant ; "
             "une capture avec un avatar assis (bouton « Damer » dans MET_Sandbox) pour la garde au toit.")
    L.append("6. Contrôler : chenilles posées au sol (pas de flottement), sens des normales de `_Iron` (rayures en relief éclairées du côté du soleil), "
             "couleurs personnalisées sur carrosserie / toit / lame (`PaletteScreen`), passage d'un avatar à côté de la dameuse garée.")
    L.append("7. Ne remplacer le greybox dans le jeu qu'après accord du créateur (le greybox reste le repli du code : rien à supprimer).")
    L.append("\n## Budget\n")
    L.append(f"- Art Bible lot B : dameuse ≤ 3 000 triangles. **Proposé : ≤ {BUDGET}** (mesuré : {res['triangles']}). Raison : c'est l'objet héros "
             "vu de près pendant la conduite, et le réalisme de la planche tient au **train roulant** (bandes, crampons, 5 galets, roue tendeuse, "
             f"barbotin denté) qui représente à lui seul ~{res.get('running_gear', 0)} triangles. Une version à 3 000 obligerait à des chenilles en boîte "
             "pleine sans galets ni crampons visibles (le défaut « trop carré » du greybox).")
    L.append("- Coût en jeu : une dameuse garée par garage (`MaxPerValley`) et une en route pendant un passage (la garée est retirée) ; "
             "`RenderFidelity = Automatic` réduit le maillage au loin. 9 MeshParts (Art Bible §23 : un accessoire 2 à 5, un bâtiment 12 à 16).")
    L.append("\n## Notes\n")
    L.append("- Référence : planche du créateur `01_dameuse.png` (face, côté, 3/4, détail), image générée, **référence seulement** : rien n'en est copié. "
             "La marque « ALPIKA » et le logo montagne de la planche **ne sont pas modélisés** (aucune marque sur le modèle ; un SurfaceGui pourra porter le nom de la station).")
    L.append("- Forme : chenilles larges à crampons transversaux et 5 galets visibles, roue tendeuse avant surélevée, barbotin arrière denté ; "
             "cabine avancée à grand pare-brise légèrement incliné vers l'avant, montants noirs, toit à visière avec 6 phares de travail et 2 gyrophares, "
             "rétroviseurs sur bras, poignées ; compartiment moteur en coin avec grille latérale et échappement ; plateau arrière à rambarde tubulaire ; "
             "lame en U (moule concave, ailes repliées à 28°, couteau d'usure, rambarde) sur bras et vérins ; fraise arrière (attelage, carter en arc, "
             "tambour à 5 couronnes de dents, peigne de finition en caoutchouc à 22 dents).")
    L.append("- Proportions : calées sur l'emprise du greybox (13 × 23,5 studs), donc plus compactes qu'une vraie dameuse (≈ 5,5 × 9 m) ; "
             "la cabine est dimensionnée pour un avatar Roblox assis (Art Bible §1 : échelle de l'avatar, pas l'échelle humaine).")
    L.append("- La couleur de repli (Color) est ignorée par Roblox quand une SurfaceAppearance avec ColorMap est présente (seulement `_Iron`).")
    with open(P_FICHE, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")

# ---------------------------------------------------------------------------------------------------------
RUNNING_GEAR = ("Rubber", "Iron", "Steel")

def main():
    for p in (P_BLEND, P_FBX, P_CMP):
        os.makedirs(os.path.dirname(p), exist_ok=True)
    rel = lambda p: os.path.relpath(p, ROOT).replace("\\", "/")
    bpy.context.preferences.filepaths.save_version = 0

    K.reset_scene()
    _PBR.clear()
    tint = make_maps()
    # train roulant seul (pour la fiche : part du budget)
    rg = Groomer("RG")
    rng = random.Random(1952)
    for sx in (-1, 1):
        build_track(rg, sx, rng)
    rg_tris = 0
    for key, bm in rg.bms.items():
        if key != "Snow":
            rg_tris += sum(len(f.verts) - 2 for f in bm.faces)
    for bm in rg.bms.values():
        bm.free()

    a = Groomer(NAME)
    build(a)
    objs, shift = build_objects(a, bpy.context.scene.collection)
    for ob in objs:
        ob.data.materials.append(preview_material(ob.name.rsplit("_", 1)[1]))
    src = measure(objs)
    seat_m = (0.0 + shift.x, SEAT_Y + shift.y, SEAT_TOP + HRP_ABOVE)
    seat_studs = (seat_m[0] / STUD, seat_m[2] / STUD, -seat_m[1] / STUD)
    print("SOURCE " + json.dumps({k: src[k] for k in ("triangles", "dims_m", "min", "max")}), flush=True)
    print("SEAT_M", [round(v, 3) for v in seat_m], "SEAT_STUDS", [round(v, 2) for v in seat_studs], flush=True)
    for im in bpy.data.images:
        if im.filepath:
            im.filepath = bpy.path.relpath(bpy.path.abspath(im.filepath), start=os.path.dirname(P_BLEND))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=P_BLEND)

    # export FBX avec materiaux plats (comme le kit) ; la texture est posee dans Studio (SurfaceAppearance)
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
        D = os.path.dirname(P_CMP)
        tmp = lambda n: os.path.join(D, f"_tmp_{n}.png")
        # 1) planche 01 vs rendu : vue 3/4 (quart bas gauche, 740 x 458) et vue de cote (quart haut droit, 927 x 466)
        K.reset_scene(); _PBR.clear()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_r = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        bb = K.world_bbox(objs_r)
        render(bb, tmp("r34"), None, res=(740, 458), direction=(-1.0, 1.05, 0.30), lens=30, margin=0.78)
        render(bb, tmp("rside"), None, res=(927, 466), direction=(-1.0, 0.0, 0.10), lens=50, margin=0.56)
        render(bb, tmp("rface"), None, res=(740, 466), direction=(0.0, 1.0, 0.12), lens=50, margin=0.72)
        composite_grid([[load_px(P_REF01, (0, 0, 740, 458)), load_px(tmp("r34"))],
                        [load_px(P_REF01, (745, 466, 927, 466)), load_px(tmp("rside"))],
                        [load_px(P_REF01, (0, 466, 740, 466)), load_px(tmp("rface"))]], P_REFCMP)
        # 2) avant / apres avec mannequin R15 assis et debout (echelle) ; meme camera pour les deux
        mannequin(bpy.context.scene.collection, seat_m, True, "AvatarSeat")
        mannequin(bpy.context.scene.collection, (2.40, 4.10, 3 * STUD), False, "AvatarStand")
        allm = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        bbn = K.world_bbox(allm)
        render(bbn, tmp("n34"), f"APRÈS : modèle réaliste, {src['triangles']} triangles, avatar R15 assis et debout", direction=(-1.0, 1.15, 0.55), lens=40, margin=0.72)
        render(bbn, tmp("nside"), "APRÈS : profil", direction=(-1.0, 0.0, 0.08), lens=50, margin=0.62)
        K.reset_scene()
        gb = build_greybox(bpy.context.scene.collection)
        gseat = (GREYBOX_SEAT[0] * STUD, -GREYBOX_SEAT[2] * STUD, GREYBOX_SEAT[1] * STUD)
        mannequin(bpy.context.scene.collection, gseat, True, "AvatarSeat")
        mannequin(bpy.context.scene.collection, (2.40, 4.10, 3 * STUD), False, "AvatarStand")
        render(bbn, tmp("g34"), "AVANT : greybox actuel (BuildingModels.buildGroomer), 13 Parts", direction=(-1.0, 1.15, 0.55), lens=40, margin=0.72)
        render(bbn, tmp("gside"), "AVANT : profil", direction=(-1.0, 0.0, 0.08), lens=50, margin=0.62)
        composite_grid([[load_px(tmp("g34")), load_px(tmp("n34"))], [load_px(tmp("gside")), load_px(tmp("nside"))]], P_CMP)
        # apercu seul
        K.reset_scene()
        bpy.ops.wm.open_mainfile(filepath=P_BLEND)
        objs_p = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        render(K.world_bbox(objs_p), P_PNG, f"{NAME} : {src['triangles']} triangles", res=(1000, 700), direction=(1.0, 1.2, 0.6), lens=40, margin=0.70)
        for n in ("r34", "rside", "rface", "n34", "nside", "g34", "gside"):
            os.remove(tmp(n))

    # relecture du FBX dans une scene vide
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=P_FBX, axis_forward="-Z", axis_up="Y")
    back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    res = measure(back)
    res["fbx_bytes"] = os.path.getsize(P_FBX)
    res["running_gear"] = rg_tris
    uv_ok = all(len(o.data.uv_layers) >= 1 for o in back)
    dims_ok = all(abs(x - y) <= max(0.01, 0.01 * abs(y)) for x, y in zip(res["dims_m"], src["dims_m"]))
    tris_ok = res["triangles"] == src["triangles"]
    ground_ok = abs(res["min"][2]) < 0.005
    budget_ok = res["triangles"] <= BUDGET and max(res["parts"].values()) <= 20000
    w_s, l_s, h_s = (v / STUD for v in res["dims_m"])
    foot_ok = abs(w_s - GREY["width"]) <= 0.10 * GREY["width"] and abs(l_s - GREY["length"]) <= 0.10 * GREY["length"]
    center_ok = abs(res["min"][0] + res["max"][0]) < 0.01 and abs(res["min"][1] + res["max"][1]) < 0.01
    names_ok = {o.name.rsplit("_", 1)[1] for o in back} >= {"Primary", "Secondary", "Accent"}
    ok = dims_ok and tris_ok and ground_ok and budget_ok and foot_ok and uv_ok and center_ok and names_ok
    write_fiche(res, src, tint, rel, seat_m, seat_studs)
    write_luau(seat_studs)
    print("ASSET_REPORT " + json.dumps({
        "name": NAME, "ok": ok, "tris": res["triangles"], "budget": BUDGET, "running_gear_tris": rg_tris, "parts": len(res["parts"]),
        "parts_tris": res["parts"], "dims_m": res["dims_m"], "dims_studs": [round(x / STUD, 2) for x in res["dims_m"]],
        "min": res["min"], "max": res["max"], "seat_studs": [round(v, 2) for v in seat_studs],
        "checks": {"dims": dims_ok, "tris": tris_ok, "ground": ground_ok, "budget": budget_ok, "footprint_10pct": foot_ok,
                   "uv": uv_ok, "centered": center_ok, "slot_names": names_ok},
        "fbx_kb": res["fbx_bytes"] // 1024, "tint": tint,
    }, ensure_ascii=False), flush=True)
    print(f"BUILD_DONE ok={ok}", flush=True)

main()
