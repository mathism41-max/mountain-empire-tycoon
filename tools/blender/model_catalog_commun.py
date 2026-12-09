# model_catalog_commun.py : PREMIERS OBJETS DE COLLECTION « COMMUN » (catalogue propose par l'Art, DEC-087, DEC-091).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_catalog_commun.py -- <racine> [--no-render]
# Produit : assets/blender/catalog/catalog_commun.blend, assets/models/catalog/<piece>.fbx (+ _parts.json),
#   assets/textures/catalog/*.png (3 drapeaux) et assets/textures/fx/*.png (4 particules : bases SkiTrail et PartyFire,
#   TrailSnowPuff, TrailSparkle), planches catalog_commun_sheet.png et catalog_commun_drapeaux.png,
#   tools/blender/finish_catalog_commun_studio.luau, docs/reports/import-catalog-commun-<date>.md
#
# Source : docs/reports/art-catalogue-cosmetiques-2026-12-09.md (proposition, ids non geles). Objets Commun qui demandent
# un modele ou une image (les autres Commun sont des reemplois ou des recolorations, voir la fiche) :
#  - Decor : FirRibbon (petit sapin a noeuds rouges, meme sapin que MET_Tree_Fir_S), SnowmanScarf (bonhomme tricote :
#    bonnet, echarpe rayee, balai ; meme corps que MET_Decor_Snowman_A) ;
#  - Outfit : BeaniePompom, ScarfStripe (accessoires rigides, reperes HatAttachment / NeckAttachment) ;
#  - Sign : FlagFir, FlagSnowflake, FlagMountain (toile a UV dediees posee sur le mat MET_Decor_FlagPole_A + 3 images) ;
#  - Effect : TrailSnowPuff, TrailSparkle (images de particules) + images des bases SkiTrail et PartyFire.
# Commun = autre couleur ou petit accessoire, aucune lumiere en plus (Art Bible §47.3). Aucun logo ni nom (DEC-050).
import bpy, sys, os, math, json, random
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import tex_tools as T
import assets_p1 as P1

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "catalog"
TEXDIR = os.path.join(root, "assets", "textures", "catalog")
FXDIR = os.path.join(root, "assets", "textures", "fx")

KEYS = {
    "FlagCloth": ("C8282E", "Fabric", 0.95, 0.0, False, "toile de drapeau : recoit l'image MET_Flag_<Variante>.png (UV dediees)"),
    "FabricFir": ("2F5D43", "Fabric", 0.95, 0.0, False, "laine vert sapin (echarpe rayee)"),
    "Straw": ("C9A45E", "Fabric", 0.95, 0.0, False, "paille du balai"),
}
S.register_keys(KEYS)


def m2s(*v):
    return tuple(x / U for x in v)


# =========================================================================================================
# Images
def save(arr, d, name):
    p = os.path.join(d, name)
    w, h = T.save_png(arr, p)
    print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return p


def flag_base(hexc, seed):
    w, h = 600, 400
    rng = np.random.default_rng(seed)
    X, Y = T.grid(w, h)
    c = T.canvas(w, h, hexc)
    n = T.value_noise(w, h, 30, 20, rng, octaves=2)
    T.blend(c, (n - 0.5) * 0.4, "000000", 0.25)                     # grain de toile
    return c, X, Y


def flag_fir():
    c, X, Y = flag_base("2F5D43", 1)
    for k, (wd, y0, hh) in enumerate(((150, 110, 110), (120, 175, 95), (86, 235, 85))):
        T.blend(c, T.poly_mask(X, Y, [(300 - wd, y0), (300 + wd, y0), (300, y0 + hh)]), "F4F7FB")
    T.blend(c, T.poly_mask(X, Y, [(286, 70), (314, 70), (314, 112), (286, 112)]), "F4F7FB")
    for m in (18, 30):
        T.stroke(c, X, Y, [(m, m), (600 - m, m), (600 - m, 400 - m), (m, 400 - m), (m, m)], 5 if m == 18 else 2.5, "E6DCC3")
    return c


def flag_snowflake():
    c, X, Y = flag_base("6FA8D6", 2)
    T.snowflake(c, X, Y, 300, 200, 130, 16, "F4F7FB", rot=math.pi / 2)
    T.disc(c, X, Y, 300, 200, 20, "F4F7FB")
    T.stroke(c, X, Y, [(0, 22), (600, 22)], 10, "F4F7FB")
    T.stroke(c, X, Y, [(0, 378), (600, 378)], 10, "F4F7FB")
    return c


def flag_mountain():
    c, X, Y = flag_base("1E3A78", 3)
    T.blend(c, T.poly_mask(X, Y, [(120, 110), (250, 300), (330, 190), (400, 270), (480, 110)]), "F4F7FB")
    T.blend(c, T.poly_mask(X, Y, [(205, 236), (250, 300), (292, 244), (270, 250), (250, 232), (228, 250)]), "1E3A78", 0.0)
    T.blend(c, T.poly_mask(X, Y, [(120, 110), (480, 110), (480, 100), (120, 100)]), "F4F7FB")
    T.blend(c, T.poly_mask(X, Y, [(165, 175), (250, 300), (330, 190), (360, 225), (400, 270), (440, 180), (380, 200),
                                  (330, 160), (280, 215), (250, 170)]), "C9D6EA", 0.55)   # ombre des versants
    return c


def fx_blob(w, seed, soft, clumps, tint="FFFFFF"):
    rng = np.random.default_rng(seed)
    X, Y = T.grid(w, w)
    a = np.zeros((w, w), np.float32)
    for _ in range(clumps):
        cx, cy = rng.normal(w / 2, w * 0.12, 2)
        r = rng.uniform(w * 0.12, w * 0.26)
        a = np.maximum(a, np.exp(-(np.hypot(X - cx, Y - cy) / r) ** 2 * soft))
    n = T.value_noise(w, w, 8, 8, rng, octaves=3)
    a *= np.clip(0.6 + n * 0.6, 0, 1)
    edge = np.clip(1 - np.hypot(X - w / 2, Y - w / 2) / (w * 0.5), 0, 1)
    a *= edge ** 0.5
    col = np.zeros((w, w, 3), np.float32)
    col[:] = T.hexf(tint)
    shade = np.clip(1 - (Y / w) * 0.25, 0.75, 1)[..., None]       # dessous un peu plus sombre (volume)
    return np.concatenate([col * shade, np.clip(a, 0, 1)[..., None]], axis=2)


def fx_sparkle(w=128):
    X, Y = T.grid(w, w)
    c = w / 2
    r = np.hypot(X - c, Y - c) / c
    ang = np.arctan2(Y - c, X - c)
    star = (np.abs(np.cos(2 * ang)) ** 40) * np.exp(-(r / 0.9) ** 2)
    star2 = (np.abs(np.cos(2 * ang + math.pi / 4 * 2 / 2)) ** 80) * np.exp(-(r / 0.45) ** 2) * 0.6
    core = np.exp(-(r / 0.10) ** 2)
    a = np.clip(star + star2 + core, 0, 1)
    col = np.ones((w, w, 3), np.float32)
    return np.concatenate([col, a[..., None]], axis=2)


def fx_spark(w=128):
    X, Y = T.grid(w, w)
    c = w / 2
    r = np.hypot(X - c, Y - c) / c
    a = np.clip(np.exp(-(r / 0.12) ** 2) + np.exp(-(r / 0.40) ** 2) * 0.45, 0, 1)
    col = np.zeros((w, w, 3), np.float32)
    col[:] = T.hexf("FFF4DC")
    return np.concatenate([col, a[..., None]], axis=2)


FLAGS = {"FlagFir": save(flag_fir(), TEXDIR, "MET_Flag_Fir.png"),
         "FlagSnowflake": save(flag_snowflake(), TEXDIR, "MET_Flag_Snowflake.png"),
         "FlagMountain": save(flag_mountain(), TEXDIR, "MET_Flag_Mountain.png")}
FX = {"SkiTrail (base)": (save(fx_blob(128, 5, 1.6, 7), FXDIR, "MET_FX_SnowSpray.png"), "gerbe de neige irrégulière (base)"),
      "TrailSnowPuff": (save(fx_blob(128, 8, 0.9, 4), FXDIR, "MET_FX_SnowPuff.png"), "poudreuse plus ronde et plus douce"),
      "TrailSparkle": (save(fx_sparkle(), FXDIR, "MET_FX_FrostSparkle.png"), "paillette de givre à 4 branches"),
      "PartyFire (base)": (save(fx_spark(), FXDIR, "MET_FX_FireworkSpark.png"), "étincelle de feu d'artifice (cœur chaud)")}


# =========================================================================================================
# Decor : FirRibbon
FIR = (3.0, 4, 11, 0.29)    # memes parametres que MET_Tree_Fir_S (assets_p1.fir_s)


def fir_tiers(h, tiers, seed, rmul):
    rnd = random.Random(seed)
    trunk_h = h * 0.16
    span = h - trunk_h
    step = span / (tiers + 0.6)
    out = []
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        r = h * rmul * (1 - 0.72 * t) * rnd.uniform(0.93, 1.05)
        th = step * 1.9 if i < tiers - 1 else span - i * step
        out.append((r, th, trunk_h + i * step))
        rnd.uniform(0, math.pi)
    return out, step


def bow(a, c, yaw, s=1.0):
    """Noeud de ruban rouge (centre c, studs) tourne vers l'exterieur (yaw)."""
    n = Vector((math.cos(yaw), math.sin(yaw), 0))
    t = Vector((-math.sin(yaw), math.cos(yaw), 0))
    c = Vector(c)
    a.ico("Fabric", 0.10 * s, tuple(c + n * 0.04), sub=1)
    for k in (-1, 1):
        a.ico("Fabric", 1.0, tuple(c + t * k * 0.19 * s + Vector((0, 0, 0.03))), scale=(0.07 * s, 0.19 * s, 0.13 * s),
              rot=(0, R(-k * 18), yaw), sub=1)
        a.beam("Fabric", tuple(c + t * k * 0.05 * s), tuple(c + t * k * 0.16 * s + Vector((0, 0, -0.38 * s)) + n * 0.03),
               0.09 * s, 0.025 * s)


def b_fir_ribbon(a):
    h, tiers, seed, rmul = FIR
    P1.fir(a, h, tiers, seed, rmul=rmul)
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co / U
    tl, step = fir_tiers(h, tiers, seed, rmul)
    k = 0
    for i, (r, th, zb) in enumerate(tl[:3]):
        for j in range(2):
            yaw = 0.6 + i * 1.3 + j * math.pi + (0.5 if i == 1 else 0.0)
            zz = 0.22 * step
            rad = r * (1 - zz / th) + 0.02
            c = Vector((rad * math.cos(yaw), rad * math.sin(yaw), zb + zz)) / U
            bow(a, tuple(c), yaw, s=1.0 - 0.12 * i)
            k += 1
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=[f"Même sapin que `MET_Tree_Fir_S` (mêmes paramètres) + {k} nœuds de "
                                                       "ruban rouge (clé `Fabric`) sur les 3 étages du bas. Même emprise que "
                                                       "la base `FirSmall`."])


# Decor : SnowmanScarf (meme corps que MET_Decor_Snowman_A, assets_p2.snowman, converti en studs)
def torus(a, keyfn, c, Rr, r, nu=14, nv=6, z_tilt=0.0):
    """Tore d'axe Z ; keyfn(i) -> cle du segment i (rayures)."""
    for i in range(nu):
        key = keyfn(i)
        b = a.bm(key)
        rings = []
        for ii in (i, i + 1):
            u = 2 * math.pi * ii / nu
            ring_ = []
            for j in range(nv):
                v = 2 * math.pi * j / nv
                x = (Rr + r * math.cos(v)) * math.cos(u)
                y = (Rr + r * math.cos(v)) * math.sin(u)
                z = r * math.sin(v) + z_tilt * math.sin(u)
                ring_.append(b.verts.new((c[0] + x, c[1] + y, c[2] + z)))
            rings.append(ring_)
        A, B = rings
        for j in range(nv):
            jn = (j + 1) % nv
            b.faces.new((A[j], A[jn], B[jn], B[j]))
        b.faces.new(list(reversed(A)))
        b.faces.new(B)
        a._piece(b, A + B, True, 0)


def striped_tail(a, p0, p1, w, keys, n=4):
    p0, p1 = Vector(p0), Vector(p1)
    for i in range(n):
        q0 = p0 + (p1 - p0) * (i / n)
        q1 = p0 + (p1 - p0) * ((i + 1) / n)
        a.beam(keys[i % 2], tuple(q0), tuple(q1), w, 0.10)
    for k in range(3):                                                       # franges
        x = (k - 1) * w * 0.33
        d = (p1 - p0).normalized()
        side = d.cross(Vector((0, 0, 1))).normalized() if abs(d.z) < 0.95 else Vector((1, 0, 0))
        a.beam(keys[0], tuple(p1 + side * x), tuple(p1 + side * x + d * 0.22), 0.05, 0.05)


def b_snowman_knit(a):
    a.uvsphere("Snow", 0.42 / U, m2s(0, 0, 0.36), seg=14, rings=8)
    a.uvsphere("Snow", 0.31 / U, m2s(0, 0, 0.98), seg=14, rings=8)
    hc = 1.43 / U
    hr = 0.22 / U
    a.uvsphere("Snow", hr, (0, 0, hc), seg=12, rings=7)
    a.cone("Orange", 0.04 / U, 0.22 / U, m2s(0, 0.2, 1.45), rot=(R(-90), 0, 0), seg=8)
    for s in (-1, 1):
        a.uvsphere("Iron", 0.025 / U, m2s(s * 0.08, 0.19, 1.52), seg=6, rings=4)
        a.box("Bark", m2s(0.5, 0.03, 0.03), m2s(s * 0.5, 0, 1.08), rot=(0, R(-s * 25), 0))
    for z in (0.85, 1.0, 1.15):
        a.uvsphere("Iron", 0.025 / U, m2s(0, 0.3 - (abs(z - 1.0)) * 0.3, z), seg=6, rings=4)
    # bonnet tricote rouge a revers creme et pompon
    P = lambda r_, z_: (r_, hc + z_)
    prof = [(0, hc + 0.18), (hr * 1.04, hc + 0.18), (hr * 1.02, hc + 0.45), (hr * 0.86, hc + 0.68), (hr * 0.55, hc + 0.86),
            (0, hc + 0.92)]
    b = a.bm("Fabric")
    seg = 14
    rings = []
    for r_, z_ in prof:
        rings.append([b.verts.new((r_ * math.cos(2 * math.pi * j / seg), r_ * math.sin(2 * math.pi * j / seg), z_)) for j in range(seg)]
                     if r_ > 1e-5 else [b.verts.new((0, 0, z_))])
    for A, B in zip(rings, rings[1:]):
        for j in range(seg):
            jn = (j + 1) % seg
            if len(A) == 1:
                b.faces.new((A[0], B[jn], B[j]))
            elif len(B) == 1:
                b.faces.new((A[j], A[jn], B[0]))
            else:
                b.faces.new((A[j], A[jn], B[jn], B[j]))
    a._piece(b, [v for r_ in rings for v in r_], True, 0)
    a.cyl("FabricCream", hr * 1.10, 0.26, (0, 0, hc + 0.10), seg=14)
    a.ico("FabricCream", 0.24, (0, 0, hc + 1.02), sub=2)
    # echarpe rayee rouge et creme, deux pans
    neck = 0.98 / U + 0.31 / U - 0.05
    torus(a, lambda i: "Fabric" if (i // 2) % 2 == 0 else "FabricCream", (0, 0, neck), 0.95, 0.20, nu=14, nv=6)
    striped_tail(a, (0.35, 0.85, neck - 0.05), (0.55, 1.05, neck - 1.15), 0.34, ("Fabric", "FabricCream"))
    striped_tail(a, (0.05, 0.92, neck - 0.08), (-0.20, 1.20, neck - 0.85), 0.32, ("FabricCream", "Fabric"))
    # balai pose contre le bras droit
    bx, by = 2.15, 0.35
    S.rod(a, "Bark", (bx, by, 0.6), (bx - 0.25, by - 0.1, 4.6), 0.07, seg=6)
    a.cone("Straw", 0.42, 0.95, (bx + 0.03, by + 0.01, 0.0), seg=10, rtop=0.12)
    a.cyl("Rope", 0.15, 0.14, (bx, by, 0.78), seg=8)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=["Même corps que `MET_Decor_Snowman_A` (sphères, carotte, yeux, boutons, "
                                                       "bras) ; bonnet tricoté rouge à revers et pompon crème, écharpe rayée "
                                                       "rouge et crème à deux pans frangés, balai de paille contre le bras droit. "
                                                       "Même emprise que la base `Snowman` (le balai déborde de 0,9 stud)."])


# =========================================================================================================
# Outfit : accessoires rigides (tete R15 de 1,2 stud ; repere d'attache pour un Accessory)
def b_beanie(a):
    r0 = 0.70
    prof = [(0, 0.20), (r0, 0.20), (r0 * 0.99, 0.48), (r0 * 0.85, 0.72), (r0 * 0.52, 0.88), (0, 0.93)]
    b = a.bm("Fabric")
    seg = 16
    rings = [[b.verts.new((r_ * math.cos(2 * math.pi * j / seg), r_ * math.sin(2 * math.pi * j / seg), z_)) for j in range(seg)]
             if r_ > 1e-5 else [b.verts.new((0, 0, z_))] for r_, z_ in prof]
    for A, B in zip(rings, rings[1:]):
        for j in range(seg):
            jn = (j + 1) % seg
            if len(A) == 1:
                b.faces.new((A[0], B[jn], B[j]))
            elif len(B) == 1:
                b.faces.new((A[j], A[jn], B[0]))
            else:
                b.faces.new((A[j], A[jn], B[jn], B[j]))
    a._piece(b, [v for r_ in rings for v in r_], True, 0)
    a.cyl("Fabric", r0 * 1.06, 0.24, (0, 0, 0.0), seg=16, caps=True)                  # revers
    for k in range(16):                                                                  # cotes du revers
        t = 2 * math.pi * (k + 0.5) / 16
        a.box("Fabric", (0.05, 0.05, 0.22), (r0 * 1.07 * math.cos(t), r0 * 1.07 * math.sin(t), 0.12), rot=(0, 0, t))
    a.cyl("FabricCream", r0 * 1.0, 0.07, (0, 0, 0.38), seg=16)                         # rayure creme
    a.ico("FabricCream", 0.21, (0, 0, 1.08), sub=2)                                       # pompon
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"HatAttachment": ((0, 0, 0.55), (0, 1, 0))},
                groups_doc=["Bonnet rouge à revers côtelé, rayure et pompon crème (catalogue `BeaniePompom`). Accessoire "
                            "rigide : `Handle` = `MET_Acc_BeaniePompom_Fabric`, autres pièces soudées ; Attachment "
                            "`HatAttachment` au repère du même nom (haut d'une tête R15 de 1,2 stud)."])


def b_scarf(a):
    z = 0.30
    torus(a, lambda i: "FabricCream" if (i // 2) % 2 == 0 else "FabricFir", (0, 0, z), 0.66, 0.17, nu=16, nv=6)
    striped_tail(a, (0.25, 0.58, z - 0.05), (0.38, 0.74, z - 1.05), 0.30, ("FabricFir", "FabricCream"))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"NeckAttachment": ((0, 0, z + 0.05), (0, 1, 0))},
                groups_doc=["Écharpe rayée crème et vert sapin, un pan frangé devant (catalogue `ScarfStripe`). Accessoire "
                            "rigide : Attachment `NeckAttachment` au repère du même nom (base du cou, R15)."])


# =========================================================================================================
# Sign : toile de drapeau a UV dediees, posee sur MET_Decor_FlagPole_A (assets_p2.flag_pole, en metres)
FX0, FX1, FZ0, FZ1, FT = 0.05, 1.55, 5.1, 6.1, 0.01
POLE_BOX = (m2s(-0.25, -0.25, 0.0), m2s(1.55, 0.25, 6.32))   # boite du mat entier : meme pivot apres FinishImport


def b_flag_cloth(a):
    n = 10
    b = a.bm("FlagCloth")
    front, back = [], []
    for i in range(n + 1):
        u = i / n
        x = FX0 + u * (FX1 - FX0)
        yv = 0.09 * math.sin(u * math.pi * 1.6) * u
        z0, z1 = FZ0, FZ1 - 0.05 * u
        front.append((b.verts.new(m2s(x, yv, z0)), b.verts.new(m2s(x, yv, z1))))
        back.append((b.verts.new(m2s(x, yv + FT, z0)), b.verts.new(m2s(x, yv + FT, z1))))
    for i in range(n):
        f0, f1 = front[i], front[i + 1]
        k0, k1 = back[i], back[i + 1]
        b.faces.new((f0[0], f1[0], f1[1], f0[1]))
        b.faces.new((k0[0], k0[1], k1[1], k1[0]))
        b.faces.new((f0[0], k0[0], k1[0], f1[0]))
        b.faces.new((f0[1], f1[1], k1[1], k0[1]))
    b.faces.new((front[0][0], front[0][1], back[0][1], back[0][0]))
    b.faces.new((front[-1][0], back[-1][0], back[-1][1], front[-1][1]))
    a._piece(b, [v for p in front + back for v in p], True, 0)
    V.anchor(a, POLE_BOX[0], POLE_BOX[1])
    return dict(cols=V.Cols(), markers={},
                groups_doc=["Toile seule, à la place exacte de la toile du mât `MET_Decor_FlagPole_A` ; boîte `_Anchor` = "
                            "boîte du mât entier : après `FinishImport`, `toile:PivotTo(mat:GetPivot())` la pose juste. Cacher "
                            "alors les pièces `_Fabric` et `_White` du mât. Une variante = une image en `ColorMap` sur "
                            "`_FlagCloth` (UV dédiées : u le long de la toile, v en hauteur)."])


def uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) == "FlagCloth":
            me = ob.data
            uvl = me.uv_layers.active
            for loop in me.loops:
                c = me.vertices[loop.vertex_index].co
                u = (c.x - FX0) / (FX1 - FX0)
                z0, z1 = FZ0, FZ1 - 0.05 * u
                uvl.data[loop.index].uv = (u, (c.z - z0) / (z1 - z0))


T.add_uv_hook(uv_hook)

SPECS = []
ROLE = {}


def add(name, fn, budget, role, folder):
    SPECS.append(dict(name=name, builder=fn, folder=folder, budget=budget, file=name.replace("MET_", "").lower(), short=name))
    ROLE[name] = role


add("MET_Decor_FirSmall_Ribbon", b_fir_ribbon, 1100, "`FirRibbon` (Commun, Decor) : petit sapin enrubanné", "Catalog")
add("MET_Decor_Snowman_Knit", b_snowman_knit, 1800, "`SnowmanScarf` (Commun, Decor) : bonhomme tricoté", "Catalog")
add("MET_Acc_BeaniePompom", b_beanie, 700, "`BeaniePompom` (Commun, Outfit) : bonnet à pompon", "Catalog")
add("MET_Acc_ScarfStripe", b_scarf, 600, "`ScarfStripe` (Commun, Outfit) : écharpe rayée", "Catalog")
add("MET_Decor_FlagCloth_A", b_flag_cloth, 200, "toile des drapeaux `FlagFir`, `FlagSnowflake`, `FlagMountain` (Commun, Sign)",
    "Catalog")


# =========================================================================================================
# Rendus
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    flag_m = T.image_mat("M_Flag_prev", FLAGS["FlagFir"], rough=0.9)
    for b in built:
        for o in b["objs"]:
            if T.key_of(o) == "FlagCloth":
                o.data.materials[0] = flag_m
    t = S.render_tiles(sc, built, mdir, "cc_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 3, os.path.join(mdir, "catalog_commun_sheet.png"))
    print(f"SHEET catalog_commun_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    # drapeaux : mat d'origine (FBX du depot) + 3 toiles
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Flags")
    sc.collection.children.link(coll)
    cp = []
    pole = os.path.join("assets", "models", "decor", "flag_pole.fbx")
    for i, (fid, png) in enumerate(FLAGS.items()):
        x = i * 9.0
        if os.path.exists(os.path.join(root, pole)):
            new = S.import_fbx_piece(root, pole, coll)
            for o in new:
                if o.name.split(".")[0].endswith(("_Fabric", "_White")):
                    o.hide_render = True
                o.location.x += x * U
            cp += new
        mat = T.image_mat(f"M_{fid}", png, rough=0.9)
        for o in by["MET_Decor_FlagCloth_A"]:
            if o.name.endswith("_Anchor"):
                continue
            c = o.copy()
            c.data = o.data.copy()
            c.data.materials[0] = mat
            coll.objects.link(c)
            c.matrix_world = Matrix.Translation((x * U, 0, 0)) @ o.matrix_world
            c.hide_render = False
            cp.append(c)
    S.render_view(sc, (-1.5, -1, 15.5), (24.0, 1, 22.6), os.path.join(mdir, "catalog_commun_drapeaux.png"), res=(1600, 560),
                  samples=32, direction=(0.0, -1.0, 0.12), lens=50, zoom=1.15)
    print("SHEET catalog_commun_drapeaux.png 1600x560", flush=True)
    for c in cp:
        bpy.data.objects.remove(c)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/catalog_commun_sheet.png", f"assets/models/{CAT}/catalog_commun_drapeaux.png"]


INTRO = ["Commande : Studio Director (agent Art permanent, DEC-088) : objets de base du catalogue s'ils sont des modèles, puis "
         "premiers objets cosmétiques, **Commun d'abord**. Source : `docs/reports/art-catalogue-cosmetiques-2026-12-09.md` "
         "(proposition ; identifiants non gelés, à valider par le game-economy-designer et le Lead).",
         "", "**Bases du catalogue** (§5 de la proposition) : `PlayerSkis` = `MET_Skis_Emile` (fiche "
         "`import-skis-emile-2026-12-09.md`) ; `PisteSign` = `MET_Sign_Piste_*` et `StartGate` = `MET_KitSlope_StartGate_A` "
         "(déjà modélisés) ; `PlayerOutfit` n'est pas un modèle (tenue du joueur) ; `SkiTrail` et `PartyFire` sont des effets : "
         "leurs images de particules sont livrées ici."]


def sections(models):
    rows = ["| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    imgs = ["Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :", "",
            "| Objet | Image | Contenu |", "|---|---|---|"]
    for fid, p in FLAGS.items():
        imgs.append(f"| `{fid}` | `{os.path.relpath(p, root).replace(os.sep, '/')}` (600 × 400) | toile, `ColorMap` de "
                    "`MET_Decor_FlagCloth_A_FlagCloth` |")
    for fid, (p, d) in FX.items():
        imgs.append(f"| `{fid}` | `{os.path.relpath(p, root).replace(os.sep, '/')}` (128 × 128, transparente, blanche) | {d} ; "
                    "`ParticleEmitter.Texture`, couleur par `Color` |")
    imgs += ["| `SkisOak`, `SkisRedStripe`, `SkisFir` | `assets/textures/skis/MET_SkiTop_*.png` (512 × 128) | dessus des skis "
             "(fiche des skis d'Émile) |"]
    reuse = ["Les autres Commun ne demandent **aucun nouveau modèle** (finition ou code) :", "",
             "| Objet | Réalisation |", "|---|---|",
             "| `BenchBirch` | `MET_Decor_Bench_A` : `_WoodLight` en #E7DCC7 (bouleau), matière Wood ; pieds `_Iron` inchangés |",
             "| `LampLantern` | `MET_KitStreet_Lamp_Low` (lot F), tel quel |",
             "| `RentalShutRed` | volets du kit village n° 1 recolorés #C8282E sur la location |",
             "| `CafeAwnStripe` | auvent rayé de la boulangerie (lot A) sur le café |",
             "| `ShopShutBlue` | volets et porte de la boutique en #6FA8D6 (bleu glacier) |",
             "| `PisteSignWood` | `MET_Sign_Piste_*` : panneau en `WoodLight` (texture du kit), pastille de couleur gardée |",
             "| `LightsWarm` | `village_kit.garland` (ampoules #FFB65C), tel quel |",
             "| `SkisOak`, `SkisRedStripe`, `SkisFir` | image du dessus + bande `Stripe` (fiche des skis d'Émile) |"]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Images", imgs), ("Commun sans nouveau modèle", reuse)]


LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).",
          "Accessoires de tenue : rigides, taillés pour une tête R15 de 1,2 stud ; avatars très différents (Rthro, têtes "
          "dynamiques) : à vérifier en Studio, mise à l'échelle par le code si besoin. Création de l'`Accessory` (Handle + "
          "soudures + Attachment) : Lead.",
          "Drapeaux : la toile d'origine du mât (`_Fabric` + chevron `_White`) doit être cachée par le code quand une variante "
          "est posée ; le mât P2 a été importé à part : vérifier que les deux pivots coïncident (boîte du mât, voir le modèle).",
          "Particules : réglages (taux, taille, durée) à reprendre de l'effet gratuit, jamais plus de particules (§3.5 de la "
          "proposition, budget PS5)."]

models = V.run_pipeline(root, "model_catalog_commun.py", "catalog_commun", "Catalogue : premiers objets Commun", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="catalogue, objets Commun", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"CAT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Catalogue : bases et premiers objets Commun", script="model_catalog_commun.py",
         blend=f"assets/blender/{CAT}/catalog_commun.blend", models=models,
         renders=([f"assets/models/{CAT}/catalog_commun_sheet.png", f"assets/models/{CAT}/catalog_commun_drapeaux.png"]
                  if DO_RENDER else []),
         finish="finish_catalog_commun_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-catalog-commun-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
