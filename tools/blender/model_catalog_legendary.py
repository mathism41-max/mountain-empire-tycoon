# model_catalog_legendary.py : OBJETS « LEGENDAIRE » DU CATALOGUE (DEC-091, DEC-096 : 12 Legendaires, 2 par categorie ;
# DEC-097 : echelle de prestige, Art Bible §55 ; Legendaire = or, lanterne, silhouette nouvelle, scintillement `Glint`).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_catalog_legendary.py -- <racine> [--no-render]
# Produit : assets/blender/catalog/catalog_legendary.blend, assets/models/catalog/<piece>.fbx (+ _parts.json),
#   6 images (skis x2, fresque, drapeau, particule de saule dore), planches catalog_legendary_*.png,
#   tools/blender/finish_catalog_legendary_studio.luau, docs/reports/import-catalog-legendary-<date>.md
#
# Les 12 Legendaires (ids proposes, non geles) et leur realisation :
#  Decor   FirGoldStar  : habillage du grand sapin MET_Tree_Fir_L (etoile d'or lumineuse, boules d'or, guirlande, ruban d'or)
#          LampCrown    : habillage du lampadaire MET_Decor_Lamp_A (couronne doree, 2 lanternes laterales sur bras d'or)
#  Facade  RestoChalet  : habillage de MET_Village_Resto_1 (fresque peinte du pignon, soleil d'or, epi dore, enseigne en
#                         potence doree, cadre dore de l'enseigne, 2 lanternes dorees)
#          InnGoldSign  : habillage de MET_Village_Inn_1 (enseigne en potence doree, fronton dore de la porte, couronnes des
#                         lanternes, 2 lanternes dorees d'angle)
#  Outfit  CoatLoden    : MET_Acc_GuideStaff (baton de guide porte au dos : corne, laiton, ecussons d'or, petite lanterne)
#          HatTyrol     : MET_Acc_HatTyrol (feutre loden, cordon rouge, edelweiss d'or, plume)
#  Skis    SkisGoldLeaf / SkisIvoryGold : MET_Skis_Gold_Kit (spatules, talons et fixations dores) + 2 images de dessus
#  Effect  FireGolden   : image MET_FX_GoldWillow.png (saule d'or) + etincelle de base teintee or
#          LightsGolden : module MET_Decor_Garland_Star (etoiles d'or et ampoules dorees, memes accroches que LightsWarm)
#  Sign    ArchLantern  : arche complete MET_Landmark_WelcomeArch_Lantern (planche 53 : piliers de pierre, poutre, linteau dore,
#                         lanternes sur les piliers)
#          FlagGold     : image MET_Flag_GoldEmbroidered.png (toile du lot Commun) + MET_Decor_FlagPole_GoldTop (etoile d'or)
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
import chalet_kit as C

MAIN = __name__ == "__main__"   # lance par Blender (--python) ; False si importe comme bibliotheque
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
M = 1 / U
CAT = "catalog"
SKIDIR = os.path.join(root, "assets", "textures", "skis")
FXDIR = os.path.join(root, "assets", "textures", "fx")
CATDIR = os.path.join(root, "assets", "textures", "catalog")

KEYS = {
    "Gold": ("E2B03C", "Metal", 0.30, 1.0, False, "or : dorures (reprise du lot K)"),
    "GoldLight": ("FFD27A", "Neon", 0.30, 0.0, False, "lumiere doree : coeur des etoiles, ampoules dorees (aucune PointLight)"),
    "Fresco": ("FFFFFF", "Plaster", 0.90, 0.0, False, "fresque peinte : ColorMap = MET_Facade_RestoFresco.png (UV dediees)"),
    "Loden": ("3F4A3A", "Fabric", 0.95, 0.0, False, "feutre loden vert (chapeau tyrolien)"),
    "Feather": ("8C6A44", "Fabric", 0.90, 0.0, False, "plume de faisan brune"),
    "Horn": ("D8CBB0", "SmoothPlastic", 0.60, 0.0, False, "corne claire (poignee du baton)"),
    "LeatherDark": ("3E2C22", "Leather", 0.70, 0.0, False, "cuir brun fonce (reprise du lot Epique)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
}
S.register_keys(KEYS)


# =========================================================================================================
# Boites des modeles de base (FBX du depot, studs Blender)
def fbx_box(rel):
    K.reset_scene()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    mn, mx = K.world_bbox(objs)
    mn, mx = mn / U, mx / U
    box = ((round(mn.x, 3), round(mn.y, 3), round(mn.z, 3)), (round(mx.x, 3), round(mx.y, 3), round(mx.z, 3)))
    print(f"BASE_BOX {rel} {box}", flush=True)
    return box


BASES = {"fir": "assets/models/vegetation/fir_l.fbx", "lamp": "assets/models/decor/lamp.fbx",
         "resto": "assets/models/village/resto_1.fbx", "inn": "assets/models/village/inn_1.fbx",
         "arch": "assets/models/landmarks/welcome_arch.fbx", "flag": "assets/models/decor/flag_pole.fbx",
         "cloth": "assets/models/catalog/decor_flagcloth_a.fbx", "skis": "assets/models/skis/skis_emile.fbx"}
BOX = {k: fbx_box(v) for k, v in BASES.items()}


def anchor_about(a, box):
    """Boite `_Anchor` symetrique autour du centre de la base en plan, de 0 au sommet de la base : meme pivot que la base."""
    (mnx, mny, _), (mxx, mxy, mxz) = box
    cx, cy = (mnx + mxx) / 2, (mny + mxy) / 2
    hx, hy = (mxx - mnx) / 2, (mxy - mny) / 2
    for b in a.bms.values():
        for v in b.verts:
            hx, hy = max(hx, abs(v.co.x - cx)), max(hy, abs(v.co.y - cy))
    V.anchor(a, (cx - hx, cy - hy, 0.0), (cx + hx, cy + hy, mxz))


# =========================================================================================================
# Images (numpy, aucune ressource exterieure)
def save(arr, d, name):
    p = os.path.join(d, name)
    w, h = T.save_png(arr, p)
    print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return p


def scroll_vine(c, X, Y, x0, x1, yc, amp, period, width, hexc, leaves=True):
    """Rinceau : sinusoide + petites volutes aux crêtes (filigrane)."""
    n = int((x1 - x0) / 3)
    pts = [(x0 + (x1 - x0) * i / n, yc + amp * math.sin(2 * math.pi * (x0 + (x1 - x0) * i / n) / period)) for i in range(n + 1)]
    T.stroke(c, X, Y, pts, width, hexc)
    if leaves:
        k = 0
        x = x0 + period / 4
        while x < x1:
            s = 1 if k % 2 == 0 else -1
            cy = yc + s * amp
            curl = [(x + 6 * math.cos(t) * (1 - t / 7), cy + s * 6 * math.sin(t) * (1 - t / 7)) for t in np.linspace(0, 6.0, 14)]
            T.stroke(c, X, Y, curl, width * 0.8, hexc)
            k += 1
            x += period / 2
    return c


def edelweiss(c, X, Y, cx, cy, r, hexc, core):
    for k in range(8):
        a = k * math.pi / 4
        T.stroke(c, X, Y, [(cx, cy), (cx + r * math.cos(a), cy + r * math.sin(a))], r * 0.45, hexc)
    T.disc(c, X, Y, cx, cy, r * 0.35, core)


def tex_goldleaf():
    """SkisGoldLeaf : laque noire, rinceaux et filets a la feuille d'or, paillettes d'or aux bouts, edelweiss a la spatule."""
    w, h = 512, 128
    X, Y = T.grid(w, h)
    rng = np.random.default_rng(11)
    c = T.canvas(w, h, "15120F")
    n = T.value_noise(w, h, 40, 10, rng, octaves=3)
    T.blend(c, n * 0.25, "2A2420")
    for yy in (12, 116):
        T.stroke(c, X, Y, [(10, yy), (502, yy)], 2.4, "E2B03C")
    for yy in (19, 109):
        T.stroke(c, X, Y, [(16, yy), (496, yy)], 0.9, "C9962E")
    scroll_vine(c, X, Y, 40, 430, 64, 22, 72, 2.2, "E8BC4A")
    edelweiss(c, X, Y, 466, 64, 18, "F2D27A", "B8862A")
    T.ring(c, X, Y, 466, 64, 30, 2.0, "E2B03C")
    u = X / w
    flakes = (T.value_noise(w, h, 90, 22, rng, octaves=2) > 0.62).astype(np.float32)
    ends = np.clip(1 - np.minimum(u, 1 - u) / 0.12, 0, 1)
    T.blend(c, flakes * ends, "D9A93C", 0.85)
    return c


def tex_ivorygold():
    """SkisIvoryGold : laque ivoire, double filet d'or, chaine d'etoiles d'or, bouts dores."""
    w, h = 512, 128
    X, Y = T.grid(w, h)
    rng = np.random.default_rng(12)
    c = T.canvas(w, h, "EEE4CF")
    T.blend(c, T.value_noise(w, h, 30, 8, rng, octaves=2) * 0.18, "D8CCB0")
    for yy in (10, 118):
        T.stroke(c, X, Y, [(8, yy), (504, yy)], 3.0, "C9962E")
    for yy in (18, 110):
        T.stroke(c, X, Y, [(14, yy), (498, yy)], 1.0, "B08538")
    for k in range(9):
        x = 60 + k * 46
        pts = []
        for i in range(11):
            ang = math.pi / 2 + i * math.pi / 5
            rr = 14 if i % 2 == 0 else 6
            pts.append((x + rr * math.cos(ang), 64 + rr * math.sin(ang)))
        m = T.poly_mask(X, Y, pts)
        T.blend(c, m, "D6A43A")
        if k < 8:
            T.stroke(c, X, Y, [(x + 14, 64), (x + 32, 64)], 1.4, "C9962E")
    u = X / w
    T.blend(c, np.clip(1 - np.minimum(u, 1 - u) / 0.03, 0, 1), "D6A43A")
    return c


def fx_gold_willow(w=128):
    """FireGolden : traine de saule d'or (tete brillante en haut, queue qui s'effile vers le bas), fond transparent."""
    X, Y = T.grid(w, w)
    cx = w / 2
    t = np.clip((Y - 8) / (w - 16), 0, 1)                   # 0 en bas, 1 en haut
    width = 1.2 + 4.5 * t ** 2
    d = np.abs(X - cx - 3 * np.sin(t * 2.2))
    core = np.clip((width - d) / 1.5, 0, 1) * (0.25 + 0.75 * t)
    head = np.exp(-(np.hypot(X - cx, Y - (w - 14)) / 7.5) ** 2)
    glow = np.exp(-(d / (width * 2.6)) ** 2) * 0.35 * t
    a = np.clip(np.maximum(core, head) + glow, 0, 1)
    col = np.zeros((w, w, 3), np.float32)
    deep, mid, hot = T.hexf("B86A1C"), T.hexf("F2B640"), T.hexf("FFF4D0")
    k = np.clip(t * 1.3, 0, 1)[..., None]
    col[:] = deep * (1 - k) + mid * k
    hm = np.clip(head * 1.2, 0, 1)[..., None]
    col = col * (1 - hm) + hot * hm
    return np.concatenate([col, a[..., None]], axis=2)


def flag_gold():
    """FlagGold : velours bordeaux, bordure brodee d'or (double filet, coins a volutes), embleme d'or (sommets et soleil),
    frange d'or au bord libre (u = 1)."""
    w, h = 600, 400
    X, Y = T.grid(w, h)
    rng = np.random.default_rng(31)
    c = T.canvas(w, h, "6E1A22")
    T.blend(c, T.value_noise(w, h, 24, 16, rng, octaves=3) * 0.35, "8E2A30")
    gold, gold2 = "E2B03C", "B8862A"
    for m, wd in ((26, 5), (40, 2)):
        T.stroke(c, X, Y, [(m, m), (w - m - 24, m), (w - m - 24, h - m), (m, h - m), (m, m)], wd, gold)
    for (x, y, sx, sy) in ((60, 60, 1, 1), (w - 84, 60, -1, 1), (60, h - 60, 1, -1), (w - 84, h - 60, -1, -1)):
        curl = [(x + sx * 22 * math.cos(t) * (1 - t / 8), y + sy * 22 * math.sin(t) * (1 - t / 8)) for t in np.linspace(0, 7, 18)]
        T.stroke(c, X, Y, curl, 3.0, gold)
    cx, cy = 290, 200
    T.ring(c, X, Y, cx, cy, 120, 4, gold)
    T.ring(c, X, Y, cx, cy, 110, 1.5, gold2)
    m1 = T.poly_mask(X, Y, [(cx - 95, cy - 55), (cx - 25, cy + 60), (cx + 25, cy - 5), (cx + 50, cy + 30), (cx + 95, cy - 55)])
    T.blend(c, m1, gold)
    m2 = T.poly_mask(X, Y, [(cx - 45, cy + 32), (cx - 25, cy + 60), (cx - 8, cy + 36), (cx - 20, cy + 40)])
    T.blend(c, m2, "F4EAD0")
    T.disc(c, X, Y, cx + 55, cy + 62, 16, "F2C85A")
    for k in range(12):
        a = k * math.pi / 6
        T.stroke(c, X, Y, [(cx + 55 + 22 * math.cos(a), cy + 62 + 22 * math.sin(a)),
                           (cx + 55 + 30 * math.cos(a), cy + 62 + 30 * math.sin(a))], 2.5, "F2C85A")
    scroll_vine(c, X, Y, 70, 510, 345, 10, 60, 2.0, gold, leaves=False)
    scroll_vine(c, X, Y, 70, 510, 55, 10, 60, 2.0, gold, leaves=False)
    fr = np.clip((X - (w - 22)) / 2, 0, 1)
    strands = (0.55 + 0.45 * np.sin(Y * 1.1)) * fr
    T.blend(c, strands, gold)
    return c


# Fresque du pignon du restaurant : rectangle UV = x [-10.6 ; 10.6], z [14.1 ; 22.53] (studs)
FR_X, FR_Z0, FR_Z1 = 10.6, 14.1, 22.53
FW, FH = 1024, 416


def fr_px(x, z):
    return ((x + FR_X) / (2 * FR_X) * FW, (z - FR_Z0) / (FR_Z1 - FR_Z0) * FH)


def tex_fresco():
    """Fresque alpine originale (facon peinture murale des chalets) : ciel, sommets, sapins, soleil d'or, encadrement peint
    de la fenetre (volutes ocre), bordure rouge a points blancs qui suit les rampants, guirlande de fleurs a la base."""
    X, Y = T.grid(FW, FH)
    rng = np.random.default_rng(53)
    c = T.canvas(FW, FH, "EAE2D2")
    T.blend(c, T.value_noise(FW, FH, 60, 26, rng, octaves=3) * 0.18, "D6CBB4")
    apex = fr_px(0, FR_Z1)
    bl, br = fr_px(-FR_X, FR_Z0), fr_px(FR_X, FR_Z0)
    tri = T.poly_mask(X, Y, [bl, br, apex])
    # ciel degrade dans le triangle
    sky = np.clip(Y / FH, 0, 1)
    skyc = np.zeros_like(c)
    skyc[:] = T.hexf("CFE0EC")
    skyc = skyc * (1 - sky[..., None]) + T.hexf("9DC0DC") * sky[..., None]
    c = c * (1 - tri[..., None] * 0.85) + skyc * tri[..., None] * 0.85
    # sommets enneiges
    peaks = [(-10.6, 14.1), (-8.5, 17.0), (-6.8, 15.6), (-4.5, 18.6), (-2.6, 16.2), (0, 17.6), (2.4, 16.0), (4.6, 18.9),
             (6.9, 15.7), (8.8, 17.4), (10.6, 14.1)]
    m = T.poly_mask(X, Y, [fr_px(x, z) for x, z in peaks]) * tri
    T.blend(c, m, "8A9CB4")
    for x, z in peaks[1:-1]:
        cap = T.poly_mask(X, Y, [fr_px(x - 0.9, z - 0.9), fr_px(x, z), fr_px(x + 0.9, z - 0.9)])
        T.blend(c, cap * tri, "F4F7FB")
    # sapins
    for x in (-9.3, -7.6, -5.4, 5.6, 7.7, 9.2):
        z0 = 14.1
        hgt = 2.6 if abs(x) < 7 else 2.0
        for k in range(3):
            zz = z0 + 0.35 + k * hgt * 0.27
            wv = (hgt * 0.5) * (1 - k * 0.27)
            T.blend(c, T.poly_mask(X, Y, [fr_px(x - wv, zz), fr_px(x + wv, zz), fr_px(x, zz + hgt * 0.45)]) * tri, "2F5D43")
        T.stroke(c, X, Y, [fr_px(x, z0), fr_px(x, z0 + 0.4)], 5, "5A3A22")
    # encadrement peint de la fenetre (trou x [-1,6 ; 1,6], z [14,95 ; 18,45]) : volutes ocre, coquille au-dessus
    x0, y0 = fr_px(-1.6, 14.95)
    x1, y1 = fr_px(1.6, 18.45)
    T.stroke(c, X, Y, [(x0 - 10, y0 - 8), (x1 + 10, y0 - 8), (x1 + 10, y1 + 10), (x0 - 10, y1 + 10), (x0 - 10, y0 - 8)], 9, "C98E3A")
    for sx in (-1, 1):
        xe = x0 - 16 if sx < 0 else x1 + 16
        curl = [(xe + sx * 16 * math.cos(t) * (1 - t / 8) * -1, y0 + 30 + 16 * math.sin(t) * (1 - t / 8)) for t in np.linspace(0, 7, 18)]
        T.stroke(c, X, Y, curl, 5, "B8762E")
    # soleil d'or (le relief dore du modele est pose dessus)
    sx_, sy_ = fr_px(0, 20.0)
    T.disc(c, X, Y, sx_, sy_, 56, "F2C85A", alpha=0.9)
    for k in range(16):
        a = k * math.pi / 8
        T.stroke(c, X, Y, [(sx_ + 62 * math.cos(a), sy_ + 62 * math.sin(a)), (sx_ + 86 * math.cos(a), sy_ + 86 * math.sin(a))],
                 6 if k % 2 == 0 else 3, "E2B03C")
    # bordure rouge a points blancs le long des rampants et de la base
    inset = 14
    ap = (apex[0], apex[1] - inset * 1.2)
    border = [(bl[0] + inset * 2.2, bl[1] + inset), (br[0] - inset * 2.2, br[1] + inset), ap, (bl[0] + inset * 2.2, bl[1] + inset)]
    T.stroke(c, X, Y, border, 12, "9E2B2B")
    for (p, q) in zip(border, border[1:]):
        L = math.hypot(q[0] - p[0], q[1] - p[1])
        for i in range(int(L / 26)):
            t = (i + 0.5) / int(L / 26)
            T.disc(c, X, Y, p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, 3.0, "F4EAD0")
    # guirlande de fleurs a la base (rouge, blanc, bleu sur feuillage)
    scroll_vine(c, X, Y, 60, FW - 60, 44, 8, 80, 4, "3F6B3A", leaves=False)
    cols = ("C8322C", "F4EAD0", "3F6FB4", "E2B03C")
    for k in range(26):
        x = 80 + k * (FW - 160) / 25
        y = 44 + 8 * math.sin(2 * math.pi * x / 80)
        T.disc(c, X, Y, x, y, 7, cols[k % 4])
        T.disc(c, X, Y, x, y, 2.5, "E2B03C")
    out = c * tri[..., None] + T.hexf("EAE2D2") * (1 - tri[..., None])
    return out


TEXS = {"SkisGoldLeaf": (save(tex_goldleaf(), SKIDIR, "MET_SkiTop_GoldLeaf.png"),
                         "dessus des skis (512 × 128) : laque noire, rinceaux et filets à la feuille d'or, edelweiss"),
        "SkisIvoryGold": (save(tex_ivorygold(), SKIDIR, "MET_SkiTop_IvoryGold.png"),
                          "dessus des skis (512 × 128) : laque ivoire, filets et chaîne d'étoiles d'or"),
        "FireGolden": (save(fx_gold_willow(), FXDIR, "MET_FX_GoldWillow.png"),
                       "traîne de saule d'or (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` du feu de la Fête"),
        "FlagGold": (save(flag_gold(), CATDIR, "MET_Flag_GoldEmbroidered.png"),
                     "toile (600 × 400) : velours bordeaux brodé d'or, frange au bord libre ; `ColorMap` de `MET_Decor_FlagCloth_A_FlagCloth`"),
        "RestoChalet": (save(tex_fresco(), CATDIR, "MET_Facade_RestoFresco.png"),
                        f"fresque du pignon ({FW} × {FH}) : `ColorMap` de `MET_Facade_RestoChalet_Roof_Fresco` (UV dédiées)")} if MAIN else {}


# =========================================================================================================
# Outils de forme
def star_profile(r, inner=0.45, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.cos(math.pi / 2 + i * math.pi / n),
             (r if i % 2 == 0 else r * inner) * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(2 * n)]


def star(a, key, c, r, depth, inner=0.45, yaw=0.0):
    """Etoile a 5 branches dans le plan XZ local (extrudee sur Y local), tournee de yaw autour de Z."""
    a.prism(key, star_profile(r, inner), depth, c, rot=(0, 0, yaw))


def spiral_xz(a, key, c, y, r0, r1, a0, turns, w=0.07, seg=8):
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + r * math.cos(ang), y, c[1] + r * math.sin(ang))))
    for p, q in zip(pts, pts[1:]):
        a.beam(key, tuple(p), tuple(q), w, w)


def gold_cap(a, c, r=0.18, spike=0.3):
    x, y, z = c
    a.ico("Gold", r, (x, y, z + r), sub=1)
    a.cone("Gold", r * 0.35, spike, (x, y, z + 1.8 * r), seg=6)


def hang_sign(a, x, yw, z_arm, L=4.0):
    """Enseigne en potence (fer forge et or) fixee au mur y = yw, bras vers +Y ; panneau vierge (groupe `HangSign`) dans
    le plan YZ (lu le long de la rue). Renvoie (centre du panneau, centre du soleil d'or)."""
    a.box("Iron", (0.5, 0.12, 2.6), (x, yw + 0.06, z_arm - 1.0))
    a.beam("Iron", (x, yw, z_arm), (x, yw + L, z_arm), 0.14, 0.14)
    a.beam("Iron", (x, yw, z_arm - 2.1), (x, yw + L * 0.55, z_arm - 0.07), 0.1, 0.1)
    S.spiral_yz(a, "Gold", (yw + L * 0.26, z_arm - 0.62), 0.05, 0.36, R(200), 0.85, w=0.07, seg=7, x=x)
    S.spiral_yz(a, "Gold", (yw + L * 0.62, z_arm + 0.42), 0.04, 0.34, R(-90), 0.85, w=0.07, seg=7, x=x)
    S.spiral_yz(a, "Gold", (yw + L * 0.86, z_arm + 0.36), 0.04, 0.26, R(-90), -0.85, w=0.06, seg=6, x=x)
    a.ico("Gold", 0.17, (x, yw + L + 0.12, z_arm), sub=1)
    bc = Vector((x, yw + L * 0.67, z_arm - 1.55))
    bw, bh = 2.2, 1.7
    g = a.group
    a.group = "HangSign"
    for yy in (bc.y - bw * 0.42, bc.y + bw * 0.42):
        a.beam("Iron", (x, yy, z_arm - 0.07), (x, yy, bc.z + bh / 2 + 0.12), 0.05, 0.05)
    a.box("WoodLight", (0.14, bw, bh), tuple(bc), grain=(0, 1, 0))
    for sy in (-1, 1):
        a.box("Gold", (0.22, 0.14, bh + 0.28), (x, bc.y + sy * (bw / 2 + 0.07), bc.z))
    for sz in (-1, 1):
        a.box("Gold", (0.22, bw + 0.28, 0.14), (x, bc.y, bc.z + sz * (bh / 2 + 0.07)))
    sun = Vector((x, bc.y, bc.z + bh / 2 + 0.5))
    a.cyl("Gold", 0.32, 0.2, (x - 0.1, sun.y, sun.z), rot=(0, R(90), 0), seg=12)
    for k in range(8):
        ang = k * math.pi / 4
        p0 = sun + Vector((0, 0.38 * math.cos(ang), 0.38 * math.sin(ang)))
        p1 = sun + Vector((0, 0.58 * math.cos(ang), 0.58 * math.sin(ang)))
        if p1.z > sun.z - 0.25:
            a.beam("Gold", tuple(p0), tuple(p1), 0.08, 0.08)
    for sy in (-1, 1):
        S.spiral_yz(a, "Gold", (bc.y + sy * 0.75, bc.z + bh / 2 + 0.3), 0.03, 0.2, R(-90 if sy > 0 else 270), 0.8 * sy, w=0.06,
                    seg=6, x=x)
    a.cone("Gold", 0.16, 0.45, (x, bc.y, bc.z - bh / 2 - 0.14), rot=(R(180), 0, 0), seg=6)
    a.group = g
    return bc, sun


def gilded_wall_lantern(a, face, plane, s, z, s_=1.0):
    """Lanterne murale de fer a couronne d'or et volute doree sous la potence. Renvoie le centre de l'ampoule."""
    c = V.wall_lantern(a, face, plane, s, z, s_=s_)
    top = c[2] + 1.54 * s_
    gold_cap(a, (c[0], c[1], top - 0.02), r=0.16 * s_, spike=0.25 * s_)
    a.cyl("Gold", 0.42 * s_, 0.08 * s_, (c[0], c[1], c[2] + 0.12 * s_), seg=8)
    n = 1 if face == "F" else -1
    S.spiral_yz(a, "Gold", (plane + n * 0.45, z + 1.05), 0.03, 0.28, R(180 if n > 0 else 0), -0.8 * n, w=0.06, seg=6, x=s)
    return (c[0], c[1], c[2] + 0.5 * s_)


# =========================================================================================================
# 1. Sapin a l'etoile d'or (FirGoldStar) : habillage de MET_Tree_Fir_L (assets_p1.fir_l : 8 m, 7 etages, graine 37)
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
        out.append((r * M, th * M, (trunk_h + i * step) * M))
        rnd.uniform(0, math.pi)
    return out


FIRT = fir_tiers(8.0, 7, 37, 0.26)
FIR_TOP = 8.0 * M


def fir_env(z):
    r = 0.0
    for rr, th, zb in FIRT:
        if zb <= z <= zb + th:
            r = max(r, rr * (1 - (z - zb) / th))
    return r


def b_fir_gold(a):
    zs = FIR_TOP + 1.25
    a.group = "Star"
    star(a, "Gold", (0, 0, zs), 1.35, 0.26)
    star(a, "GoldLight", (0, 0, zs), 0.72, 0.42, inner=0.5)
    a.group = None
    a.cyl("Gold", 0.09, 1.0, (0, 0, FIR_TOP - 0.25), seg=6)
    # ruban d'or et guirlande d'ampoules chaudes en spirale (2,6 tours), du 2e etage au sommet
    z0, z1 = FIRT[1][2] + 0.6, FIR_TOP - 3.2
    n = 26
    rib, bulbs = [], []
    for i in range(n + 1):
        t = i / n
        z = z0 + (z1 - z0) * t
        ang = t * 2.6 * 2 * math.pi
        r = fir_env(z) * 0.9 + 0.08
        rib.append(Vector((r * math.cos(ang), r * math.sin(ang), z)))
        ang2 = ang + math.pi
        r2 = fir_env(z - 0.4) * 0.9 + 0.08
        bulbs.append(Vector((r2 * math.cos(ang2), r2 * math.sin(ang2), z - 0.4)))
    for p, q in zip(rib, rib[1:]):
        a.beam("Gold", tuple(p), tuple(q), 0.1, 0.22)
    a.group = "Garland"
    for p in bulbs[1:-1]:
        a.box("Light", (0.24, 0.24, 0.3), tuple(p), rot=(0, 0, R(45)))
    a.group = None
    # boules d'or au bord des etages
    k = 0
    for i, (r, th, zb) in enumerate(FIRT[:6]):
        for j in range(3 if i < 4 else 2):
            yaw = 0.4 + i * 1.1 + j * 2 * math.pi / (3 if i < 4 else 2)
            z = zb + 0.12 * th
            rr = fir_env(z) * 0.92
            a.ico("Gold", 0.36 - 0.03 * i, (rr * math.cos(yaw), rr * math.sin(yaw), z - 0.3), sub=1)
            k += 1
    anchor_about(a, BOX["fir"])
    return dict(cols=V.Cols(), markers={"Glint": ((0, 0, zs), None)}, attrs={"OverlayOf": '"MET_Tree_Fir_L"'}, groups_doc=[
        f"Habillage de `MET_Tree_Fir_L` (même pivot : boîte `_Anchor` centrée sur le sapin) : **étoile d'or** à 5 branches au "
        f"sommet (cœur lumineux `Star_GoldLight`, Neon #FFD27A), ruban d'or en spirale, guirlande d'ampoules chaudes "
        f"(`Garland_Light`), {k} boules d'or au bord des étages. L'étoile dépasse le sapin de 2,6 studs (nouvelle silhouette).",
        "Repère `Glint` : centre de l'étoile (scintillement d'or validé, DEC-097 point 8, §55.3). Aucune PointLight, aucune collision."])


# =========================================================================================================
# 2. Lampadaire couronne (LampCrown) : habillage de MET_Decor_Lamp_A (assets_p1.lamp, en metres)
def b_lamp_crown(a):
    zl = 3.26 * M                                   # haut de la lanterne
    a.cyl("Gold", 0.5, 0.14, (0, 0, zl - 0.06), seg=12)
    for k in range(8):
        ang = k * math.pi / 4
        a.cone("Gold", 0.07, 0.38, (0.47 * math.cos(ang), 0.47 * math.sin(ang), zl + 0.06), seg=5)
    a.cyl("Gold", 0.06, 0.32, (0, 0, 3.4 * M), seg=6)
    a.ico("Gold", 0.17, (0, 0, 3.4 * M + 0.42), sub=1)
    a.cyl("Gold", 0.04, 0.3, (0, 0, 3.4 * M + 0.55), seg=6)
    # 2026-12-09 (prestige sans Glint) : etoile d'or a coeur lumineux qui tourne au sommet (groupe `Star`, M2)
    zst = 3.4 * M + 1.3
    a.group = "Star"
    star(a, "Gold", (0, 0, zst), 0.5, 0.12)
    star(a, "GoldLight", (0, 0, zst), 0.26, 0.2, inner=0.5)
    a.group = None
    for z, r in ((0.13 * M, 0.66), (1.2 * M, 0.31), (2.86 * M, 0.32)):
        a.cyl("Gold", r, 0.14, (0, 0, z - 0.02), seg=12)
    # bras d'or et 2 lanternes laterales
    za = 9.0
    for s in (-1, 1):
        a.beam("Iron", (s * 0.12, 0, za), (s * 1.55, 0, za), 0.1, 0.1)
        spiral_xz(a, "Gold", (s * 0.62, za - 0.42), 0.0, 0.04, 0.38, R(90 if s > 0 else 90), 0.8 * s, w=0.07, seg=7)
        a.box("Iron", (0.07, 0.07, 0.22), (s * 1.5, 0, za - 0.1))
        V.lantern(a, (s * 1.5, 0, za - 1.18), s=0.62, light_group="Lights")
        gold_cap(a, (s * 1.5, 0, za - 1.18 + 1.54 * 0.62 - 0.02), r=0.09, spike=0.12)
    anchor_about(a, BOX["lamp"])
    return dict(cols=V.Cols(), markers={"Glint": ((0, 0, 3.11 * M), None)}, attrs={"OverlayOf": '"MET_Decor_Lamp_A"'}, groups_doc=[
        "Habillage de `MET_Decor_Lamp_A` (même pivot) : **couronne d'or** à 8 fleurons autour de la lanterne, épi doré, bagues "
        "d'or au pied, au milieu et sous la lanterne ; **2 bras d'or à volute** et 2 lanternes latérales (`Lights_Light`, Neon, "
        "aucune PointLight) : la silhouette passe de 1 à 3 lanternes. **Étoile d'or** à cœur lumineux au sommet (groupe `Star`, "
        "tourne lentement sur l'axe vertical, 1 tour en 8 s).", "Repère `Glint` : lanterne centrale."])


# =========================================================================================================
# 3. Restaurant du grand chalet (RestoChalet) : habillage de MET_Village_Resto_1 (model_village_resto.py, studs)
RBX, RYF, REAVE, RPITCH, ROV = 12.0, 2.0, 14.0, 38.0, 1.2
WIN = (-1.6, 1.6, 14.95, 18.45)


def r_roof(x):
    return REAVE + math.tan(R(RPITCH)) * (RBX - abs(x))


def fresco_top(x):
    return r_roof(x) - 0.85


def b_resto_chalet(a):
    y = RYF + 0.05
    a.group = "Roof"
    pieces = [[(-FR_X, FR_Z0), (WIN[0], FR_Z0), (WIN[0], fresco_top(WIN[0])), (-FR_X, fresco_top(-FR_X))],
              [(WIN[1], FR_Z0), (FR_X, FR_Z0), (FR_X, fresco_top(FR_X)), (WIN[1], fresco_top(WIN[1]))],
              [(WIN[0], FR_Z0), (WIN[1], FR_Z0), (WIN[1], WIN[2]), (WIN[0], WIN[2])],
              [(WIN[0], WIN[3]), (WIN[1], WIN[3]), (WIN[1], fresco_top(WIN[1])), (0.0, fresco_top(0.0)),
               (WIN[0], fresco_top(WIN[0]))]]
    for poly in pieces:
        S.quad(a, "Fresco", [(px, y, pz) for px, pz in poly], (0, 1, 0))
    a.box("Gold", (2 * FR_X + 0.4, 0.16, 0.2), (0, RYF + 0.1, FR_Z0 - 0.02))                    # moulure doree
    sun = Vector((0, RYF + 0.1, 20.0))
    a.cyl("Gold", 0.82, 0.14, tuple(sun), rot=(R(-90), 0, 0), seg=14)
    for k in range(12):
        ang = k * math.pi / 6
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        a.beam("Gold", tuple(sun + d * 0.95 + Vector((0, 0.07, 0))), tuple(sun + d * (1.35 if k % 2 == 0 else 1.15)
                                                                          + Vector((0, 0.07, 0))), 0.12, 0.08)
    yr = RYF + ROV - 0.15
    zr = r_roof(0) + 0.5
    a.cyl("Gold", 0.13, 1.3, (0, yr, zr), seg=8)
    gold_cap(a, (0, yr, zr + 1.25), r=0.3, spike=0.55)
    a.group = None
    # cadre dore et cimier de l'enseigne existante (6,8 x 1,35, centre (0 ; 2,34 ; 8,9))
    sy, sz = RYF + 0.36, 8.9
    for zz in (sz - 0.96, sz + 0.96):
        a.box("Gold", (7.6, 0.36, 0.22), (0, sy, zz))
    for xx in (-3.69, 3.69):
        a.box("Gold", (0.22, 0.36, 2.14), (xx, sy, sz))
    crest = [(-2.3, 0.0), (2.3, 0.0), (1.9, 0.35), (1.1, 0.62), (0.0, 0.8), (-1.1, 0.62), (-1.9, 0.35)]
    a.prism("Gold", crest, 0.18, (0, sy + 0.05, sz + 1.07))
    for s in (-1, 1):
        spiral_xz(a, "Gold", (s * 2.6, sz + 1.25), sy + 0.12, 0.03, 0.3, R(0 if s > 0 else 180), 0.8 * s, w=0.07, seg=7)
    # enseigne en potence doree (coin avant gauche, etage) et 2 lanternes dorees d'angle (rez)
    bc, hsun = hang_sign(a, -10.6, RYF, 12.6)
    lights = {}
    for i, x in enumerate((-10.35, 10.35), start=1):
        lights[f"Lights_G{i}"] = (gilded_wall_lantern(a, "F", RYF, x, 5.0), None)
    anchor_about(a, BOX["resto"])
    markers = {"Glint": (tuple(sun + Vector((0, 0.2, 0))), None), "HangSign": (tuple(bc), (1, 0, 0))}
    markers.update(lights)
    return dict(cols=V.Cols(), markers=markers, attrs={"OverlayOf": '"MET_Village_Resto_1"'}, groups_doc=[
        "Habillage de `MET_Village_Resto_1` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur). Groupe `Roof` "
        "(caché avec le toit de la base quand le module d'étage est posé, DEC-087) : **fresque peinte** du pignon "
        "(`Roof_Fresco`, 4 panneaux autour de la fenêtre, UV dédiées sur 21,2 × 8,43 studs), moulure dorée, soleil d'or en "
        "relief (12 rayons), épi de faîtage doré.",
        "Rez et étage : **cadre doré et cimier à volutes** autour de l'enseigne existante (texte toujours en SurfaceGui), "
        "**enseigne en potence** (fer forgé, volutes et soleil d'or, panneau vierge `HangSign_WoodLight` lu le long de la rue, "
        "repère `HangSign`), 2 lanternes dorées d'angle (`Lights_G1`, `Lights_G2`).",
        "Aucune collision : potence au-dessus de 9 studs, lanternes contre le mur. La terrasse de l'étape 2 (stores à 8,5) ne "
        "touche ni les lanternes d'angle (x ± 10,35, z ≤ 6,4) ni la potence (z ≥ 10,4)."])


# =========================================================================================================
# 4. Auberge a l'enseigne d'or (InnGoldSign) : habillage de MET_Village_Inn_1 (model_village_inn.py, studs)
IBX, IYF = 22.0, 6.0


def b_inn_gold(a):
    bc, hsun = hang_sign(a, -20.8, IYF + 0.12, 9.2)
    # fronton dore au-dessus de la double porte (cadre de porte jusqu'a z 8,22)
    ped = [(-2.75, 0.0), (2.75, 0.0), (2.75, 0.22), (2.1, 0.5), (1.0, 0.8), (0.0, 0.9), (-1.0, 0.8), (-2.1, 0.5), (-2.75, 0.22)]
    a.prism("Gold", ped, 0.22, (0, IYF + 0.2, 8.32))
    star(a, "Gold", (0, IYF + 0.36, 8.82), 0.32, 0.14)
    for s in (-1, 1):
        spiral_xz(a, "Gold", (s * 2.95, 8.5), IYF + 0.25, 0.03, 0.28, R(0 if s > 0 else 180), 0.8 * s, w=0.07, seg=7)
    # couronnes d'or sur les 2 lanternes de la porte (lanterne de la base : centre (±3 ; 7,05 ; 4,15), echelle 0,9)
    for s in (-1, 1):
        a.cyl("Gold", 0.4, 0.1, (s * 3.0, 7.05, 4.15 + 0.94), seg=10)
        gold_cap(a, (s * 3.0, 7.05, 4.15 + 1.38), r=0.14, spike=0.22)
    lights = {}
    for i, x in enumerate((-21.1, 21.1), start=1):
        lights[f"Lights_G{i}"] = (gilded_wall_lantern(a, "F", IYF + 0.12, x, 4.4, s_=0.95), None)
    anchor_about(a, BOX["inn"])
    markers = {"Glint": (tuple(hsun), None), "HangSign": (tuple(bc), (1, 0, 0))}
    markers.update(lights)
    return dict(cols=V.Cols(), markers=markers, attrs={"OverlayOf": '"MET_Village_Inn_1"'}, groups_doc=[
        "Habillage de `MET_Village_Inn_1` (même pivot) : **enseigne en potence dorée** au coin avant gauche (panneau vierge "
        "`HangSign_WoodLight`, repère `HangSign`), **fronton doré** à étoile au-dessus de la double porte, couronnes d'or sur "
        "les 2 lanternes de la porte, 2 lanternes dorées aux angles (`Lights_G1`, `Lights_G2`).",
        "Posé sur l'étape 1 ; les étapes 2 et 3 s'ajoutent au-dessus du rez sans toucher ces pièces (rez seulement, z ≤ 10,4). "
        "Aucune collision (potence au-dessus de 6,4 studs)."])


# =========================================================================================================
# 5. Baton de guide (CoatLoden) : accessoire porte au dos (repere BodyBackAttachment)
STAFF_Z = 3.4    # le baton est remonte de 3,4 studs (rien sous le sol) ; le repere suit


def b_guide_staff(a):
    a.cyl("WoodLight", 0.09, 4.9, (0, 0, -2.55), seg=8, r2=0.08)
    a.cyl("Iron", 0.1, 0.35, (0, 0, -2.9), seg=8)
    a.cone("Iron", 0.08, 0.4, (0, 0, -2.9), rot=(R(180), 0, 0), seg=6)
    a.cyl("Brass", 0.11, 0.12, (0, 0, -2.6), seg=8)
    # poignee de corne recourbee, bague et calotte d'or
    a.cyl("Gold", 0.11, 0.14, (0, 0, 2.3), seg=8)
    pts = [Vector((0, 0, 2.42)), Vector((0.05, 0, 2.75)), Vector((0.25, 0, 2.95)), Vector((0.5, 0, 2.92)), Vector((0.62, 0, 2.75))]
    for p, q in zip(pts, pts[1:]):
        a.beam("Horn", tuple(p), tuple(q), 0.16, 0.16)
    a.ico("Gold", 0.1, (0.63, 0, 2.7), sub=1)
    # dragonne de cuir
    loop = [Vector((0.09, 0, 2.05)), Vector((0.3, -0.04, 1.75)), Vector((0.33, -0.04, 1.4)), Vector((0.12, 0, 1.25))]
    for p, q in zip(loop, loop[1:]):
        a.beam("LeatherDark", tuple(p), tuple(q), 0.05, 0.08)
    # ecussons d'or cloues (tournes vers le dos du personnage : -Y Blender = +Z Roblox)
    shield = [(-0.11, 0.08), (0.11, 0.08), (0.11, -0.05), (0.0, -0.15), (-0.11, -0.05)]
    for z in (1.6, 1.2, 0.8, 0.4):
        a.prism("Gold", shield, 0.03, (0, -0.1, z))
    # petite lanterne de laiton pendue au crochet de la poignee
    a.beam("Brass", (0.6, 0, 2.7), (0.6, 0, 2.35), 0.04, 0.04)
    a.group = "Lantern"     # 2026-12-09 : lanterne entiere (fer, lumiere, calotte) : se balance sous le crochet (M2)
    V.lantern(a, (0.6, 0, 1.8), s=0.34, light_group="Lantern", light_key="Light")
    gold_cap(a, (0.6, 0, 1.8 + 1.54 * 0.34 - 0.02), r=0.05, spike=0.06)
    a.group = None
    # porte au dos : penche de 25 degres, 0,35 stud derriere le repere
    Mx = Matrix.Translation((0, -0.35, STAFF_Z)) @ S.about((0, 0, 0), ry=R(-25))
    for b in a.bms.values():
        S.xform(b.verts, Mx)
    S.center_box(a)
    lc = Mx @ Vector((0.6, 0, 1.8 + 0.5 * 0.34))
    hook = Mx @ Vector((0.6, 0, 2.35))
    return dict(cols=V.Cols(), markers={"BodyBackAttachment": ((0, 0, STAFF_Z), (0, 1, 0)), "LanternHook": (tuple(hook), None),
                                        "Glint": (tuple(lc), None)}, groups_doc=[
        "Bâton de guide (pièce rigide de `CoatLoden`, vêtements classiques en attente du gabarit) : frêne, pointe de fer, "
        "virole de laiton, poignée de corne recourbée à bague d'or, dragonne de cuir, **4 écussons d'or cloués** "
        "(tradition des bâtons de randonnée) et **petite lanterne** pendue à la poignée (`Lantern_Light`, Neon).",
        "Accessoire au dos : Attachment `BodyBackAttachment` au repère du même nom (orientation neutre) ; bâton "
        "penché de 25°, 0,35 stud derrière le repère. `Handle` = `MET_Acc_GuideStaff_WoodLight`, autres pièces soudées.",
        "Groupe `Lantern` (fer, lumière, calotte d'or) : **se balance** autour du repère `LanternHook` (± 8°, 1,6 s, plus fort "
        "quand le joueur court) ; pièces soudées au `Handle` par une `Motor6D` ou animées par le script des objets."])


# =========================================================================================================
# 6. Chapeau tyrolien (HatTyrol) : accessoire rigide, repere HatAttachment (meme tour de tete que le bonnet)
def revolve(a, key, prof, seg):
    b = a.bm(key)
    rings = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        rings.append([b.verts.new((r * math.cos(t), r * math.sin(t), z)) for r, z in prof])
    m = len(prof)
    for i in range(seg):
        A, B = rings[i], rings[(i + 1) % seg]
        for j in range(m):
            jn = (j + 1) % m
            f = b.faces.new((A[j], B[j], B[jn], A[jn]))
            f.smooth = True


def b_hat_tyrol(a):
    revolve(a, "Loden", [(0.0, 0.98), (0.3, 1.04), (0.55, 0.98), (0.66, 0.78), (0.72, 0.5), (0.74, 0.3), (0.68, 0.3),
                         (0.0, 0.5)], 16)
    revolve(a, "Loden", [(0.7, 0.26), (1.02, 0.27), (1.14, 0.37), (1.12, 0.41), (1.0, 0.33), (0.72, 0.33)], 18)
    a.cyl("Red", 0.755, 0.1, (0, 0, 0.33), seg=16, caps=False)
    a.cyl("FabricCream", 0.765, 0.035, (0, 0, 0.375), seg=16, caps=False)
    # edelweiss d'or et broche (cote gauche), plume de faisan dressee vers l'arriere
    side = Vector((-0.74, 0.18, 0.42))
    for k in range(6):
        ang = k * math.pi / 3
        a.ico("Gold", 0.06, tuple(side + Vector((0, 0.11 * math.cos(ang), 0.11 * math.sin(ang)))), sub=0)
    a.ico("GoldLight", 0.05, tuple(side + Vector((-0.03, 0, 0))), sub=0)
    pl = [(0.0, 0.0), (0.09, 0.25), (0.08, 0.8), (0.03, 1.25), (0.0, 1.35), (-0.04, 1.1), (-0.07, 0.6), (-0.05, 0.2)]
    a.group = "Feather"     # 2026-12-09 : la plume ondule autour de sa broche (repere `FeatherPivot`, M2)
    a.prism("Feather", pl, 0.03, (-0.76, -0.22, 0.36), rot=(R(-28), 0, R(90)))
    a.prism("FabricCream", [(-0.01, 0.3), (0.05, 0.4), (0.04, 1.1), (-0.02, 1.0)], 0.035, (-0.76, -0.22, 0.36),
            rot=(R(-28), 0, R(90)))
    a.ico("Gold", 0.07, (-0.76, -0.2, 0.36), sub=1)
    a.group = None
    # filet d'or lumineux au bord du rebord : la lumiere dessine la silhouette du chapeau (L3)
    a.cyl("GoldLight", 1.15, 0.035, (0, 0, 0.36), seg=18, caps=False)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"HatAttachment": ((0, 0, 0.55), (0, 1, 0)), "FeatherPivot": ((-0.76, -0.2, 0.36), None),
                                        "Glint": (tuple(side), None)},
                groups_doc=["Chapeau tyrolien (`HatTyrol`) : feutre loden vert à calotte creusée, bord relevé, cordon rouge "
                            "et filet crème, **edelweiss d'or** à cœur lumineux (`GoldLight`) et broche d'or, **plume de faisan** "
                            "dressée vers l'arrière (silhouette). Accessoire rigide : `Handle` = `MET_Acc_HatTyrol_Loden` ; "
                            "Attachment `HatAttachment` (rayon intérieur 0,70 stud, comme le bonnet et la chapka).",
                            "**Filet d'or lumineux** (`GoldLight`) tout autour du rebord ; groupe `Feather` (plume, filet "
                            "crème, broche) qui **ondule** autour du repère `FeatherPivot` (± 6°, 2 s ; plus fort au saut)."])


# =========================================================================================================
# 7. Kit dore des skis (SkisGoldLeaf, SkisIvoryGold) : au pivot de MET_Skis_Emile (model_skis_emile.py)
GAP, Y_BEND, RT, LIFT = 0.90, 1.75, 0.90, 0.003
FLAT = [(-2.35, 0.150, 0.050), (-2.25, 0.160, 0.060), (-1.20, 0.165, 0.075), (0.00, 0.160, 0.090),
        (1.00, 0.170, 0.075), (1.70, 0.180, 0.062)]
CURVE = [(48, 0.155, 0.044), (58, 0.125, 0.040), (66, 0.090, 0.036), (72, 0.050, 0.032)]
SKI_BOX = ((-0.65, -2.61, 0.0), (0.65, 2.61, 0.64))


def top_at(y):
    for (ya, _, ta), (yb, _, tb) in zip(FLAT, FLAT[1:]):
        if ya <= y <= yb:
            return LIFT + ta + (tb - ta) * (y - ya) / (yb - ya) + 0.004
    return LIFT + FLAT[-1][2] + 0.004


def shell(a, key, x, secs, grow=1.12, add=0.014):
    """Coque d'or autour du ski sur les sections donnees : ((y, z) bas, (ny, nz) normale, demi-largeur, epaisseur)."""
    b = a.bm(key)
    rings = []
    for (by, bz), (ny, nz), hw, th in secs:
        hw2, th2 = hw * grow, th + add
        prof = [(-hw2, -0.004), (hw2, -0.004), (hw2, th2 * 0.8), (hw2 * 0.85, th2), (-hw2 * 0.85, th2), (-hw2, th2 * 0.8)]
        rings.append([b.verts.new((x + l, by + ny * u, bz + nz * u)) for l, u in prof])
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(6):
            j = (i + 1) % 6
            b.faces.new((r0[i], r0[j], r1[j], r1[i]))
    b.faces.new(list(reversed(rings[0])))
    b.faces.new(rings[-1])


def b_skis_gold(a):
    tip = [((Y_BEND + RT * math.sin(R(d)), LIFT + RT * (1 - math.cos(R(d)))), (-math.sin(R(d)), math.cos(R(d))), hw, th)
           for d, hw, th in CURVE]
    tail = [((y, LIFT), (0.0, 1.0), hw, th) for y, hw, th in FLAT[:2]]
    for x in (-GAP / 2, GAP / 2):
        shell(a, "Gold", x, tip)
        shell(a, "Gold", x, tail)
        top = top_at(0.46)
        for s in (-1, 1):                                                                # joues dorees de la butee
            a.bx("Gold", (x + s * 0.165 - 0.02, 0.29, top), (x + s * 0.165 + 0.02, 0.63, top + 0.17))
        a.bx("Gold", (x - 0.16, 0.62, top), (x + 0.16, 0.7, top + 0.06))                  # nez de butee
        th_ = top_at(-0.29)
        a.bx("Gold", (x - 0.14, -0.52, th_), (x + 0.14, -0.06, th_ + 0.03))                 # talonniere doree
        tl = top_at(1.25)
        a.cyl("Gold", 0.1, 0.02, (x, 1.25, tl), seg=10)                                    # medaillon et coeur lumineux
        a.cyl("GoldLight", 0.055, 0.03, (x, 1.25, tl), seg=8)
        a.group = "StarL" if x < 0 else "StarR"                                          # etoile d'or au bout de la spatule
        star(a, "Gold", (x, 2.585, 0.74), 0.13, 0.04)                                  # (tourne autour de l'axe du ski, M2)
        a.group = None
        # filets d'or lumineux le long des deux carres (la lumiere dessine la silhouette du ski, L3)
        for s_ in (-1, 1):
            for (ya, hwa, ta), (yb, hwb, tb) in zip(FLAT[1:], FLAT[2:]):
                a.beam("GoldLight", (x + s_ * (hwa + 0.012), ya, LIFT + ta * 0.5), (x + s_ * (hwb + 0.012), yb, LIFT + tb * 0.5),
                       0.016, 0.022)
    V.anchor(a, *SKI_BOX)
    return dict(cols=V.Cols(), markers={"Glint_L": ((-GAP / 2, 1.25, 0.2), None), "Glint_R": ((GAP / 2, 1.25, 0.2), None),
                                        "StarL": ((-GAP / 2, 2.585, 0.74), (0, 1, 0)), "StarR": ((GAP / 2, 2.585, 0.74), (0, 1, 0))},
                groups_doc=[
        "Se pose **au même CFrame** que `MET_Skis_Emile` (même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05` "
        "comme les skis) : **spatules et talons gainés d'or**, joues et nez de butée dorés, talonnières dorées, médaillon d'or à "
        "cœur lumineux (`GoldLight`) devant la fixation, **petite étoile d'or au bout de chaque spatule** (silhouette). Même kit pour `SkisGoldLeaf` (image laque noire et feuille d'or) et "
        "`SkisIvoryGold` (image laque ivoire et étoiles d'or) ; bande `Stripe` cachée.",
        "**Filets d'or lumineux** (`GoldLight`) le long des deux carres de chaque ski ; groupes `StarL`, `StarR` : étoiles de "
        "spatule qui **tournent** autour de l'axe du ski (repères du même nom, LookVector = axe ; 1 tour en 3 s, plus vite "
        "en descente).",
        "Même vitesse que les skis offerts (apparence seulement, DEC-087)."])


# =========================================================================================================
# 8. Guirlande d'etoiles d'or (LightsGolden) : module de 8 studs, memes accroches que LightsIcicle et LightsWarm
SPAN, HOOK_Z, SAG = 8.0, 2.6, 0.7


def b_garland_star(a):
    n = 8
    pts = [Vector((-SPAN / 2 + SPAN * i / n, 0.0, HOOK_Z - SAG * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]
    for p, q in zip(pts, pts[1:]):
        a.beam("Gold", tuple(p), tuple(q), 0.06, 0.06)
    for i in range(1, n):
        p = pts[i]
        if i == n // 2:     # 2026-12-09 : grande etoile pendante du milieu, qui depasse sous le module (S3) et tourne
            a.beam("Gold", tuple(p), tuple(p - Vector((0, 0, 0.62))), 0.03, 0.03)
            c = (p.x, p.y, p.z - 1.2)
            a.group = "Star"
            star(a, "Gold", c, 0.6, 0.1)
            a.ico("GoldLight", 0.2, c, sub=1)
            a.group = None
            continue
        drop = 0.55 if i % 2 else 0.35
        a.beam("Gold", tuple(p), tuple(p - Vector((0, 0, drop - 0.3))), 0.03, 0.03)
        c = (p.x, p.y, p.z - drop)
        star(a, "Gold", c, 0.34 if i % 2 else 0.26, 0.08)
        a.group = "Lights"
        a.ico("GoldLight", 0.13 if i % 2 else 0.1, c, sub=0)
        a.group = None
    a.group = "Lights"
    for i in range(0, n, 2):
        q = pts[i].lerp(pts[i + 1], 0.5)
        a.ico("GoldLight", 0.09, (q.x, q.y, q.z - 0.12), sub=0)
    a.group = None
    for s in (-1, 1):
        a.cyl("Gold", 0.12, 0.08, (s * SPAN / 2, 0.0, HOOK_Z - 0.04), seg=8)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Hook_L": ((-SPAN / 2, 0, HOOK_Z), None), "Hook_R": ((SPAN / 2, 0, HOOK_Z), None),
                                        "Glint": ((0, 0, HOOK_Z - SAG - 1.2), None)},
                groups_doc=[f"Module de {V.fr(SPAN)} studs entre `Hook_L` et `Hook_R` (posé bout à bout comme `LightsWarm` et "
                            "`LightsIcicle`) : fil d'or, 6 **étoiles d'or** à cœur lumineux et 4 ampoules dorées (`Lights_GoldLight`, "
                            "Neon #FFD27A), aucune PointLight ; au milieu, **grande étoile pendante** (groupe `Star`, 1,2 stud, "
                            "cœur `GoldLight`) qui dépasse sous le module et tourne lentement."])


# =========================================================================================================
# 9. Arche aux lanternes (ArchLantern) : remplace MET_Landmark_WelcomeArch_A (planche 53), meme emprise 31 x 6
PX, PZ = 13.0, 16.6               # axe des piliers, haut des piliers
BZ0, BZ1, BY = 12.8, 16.4, 1.7    # poutre : dessous, dessus, demi-profondeur


def pillar(a, x):
    b0, b1 = (2.0, 1.85), (1.6, 1.5)          # demi-cotes (x, y) en bas et en haut
    pts = [(x + sx * b0[0], sy * b0[1], 1.0) for sx in (-1, 1) for sy in (-1, 1)]
    pts += [(x + sx * b1[0], sy * b1[1], PZ) for sx in (-1, 1) for sy in (-1, 1)]
    a.hull("Stone", pts)
    a.bx("Concrete", (x - 2.2, -2.05, 0.0), (x + 2.2, 2.05, 1.0), bevel=0.06)
    a.bx("Concrete", (x - 1.85, -1.75, PZ), (x + 1.85, 1.75, PZ + 0.5), bevel=0.05)
    a.bx("Concrete", (x - 2.05, -1.95, PZ + 0.5), (x + 2.05, 1.95, PZ + 0.95), bevel=0.06)
    a.bx("Snow", (x - 1.95, -1.85, PZ + 0.95), (x + 1.95, 1.85, PZ + 1.25), bevel=0.1, smooth=True)
    a.bx("Gold", (x - 1.88, -1.78, PZ + 0.44), (x + 1.88, 1.78, PZ + 0.52))                      # filet d'or du chapiteau
    top = PZ + 1.25
    V.lantern(a, (x, 0, top), s=2.0, light_group="Lanterns")
    gold_cap(a, (x, 0, top + 1.54 * 2.0 - 0.02), r=0.28, spike=0.5)
    a.cyl("Gold", 0.82, 0.14, (x, 0, top + 0.24), seg=10)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.ico("Gold", 0.12, (x + sx * 0.56, sy * 0.56, top + 1.78), sub=0)
    return (x, 0, top + 1.0)


def emblem(a, x, face):
    y = face * (BY + 0.06)
    rot = (0, 0, 0) if face > 0 else (0, 0, R(180))
    a.prism("Gold", [(-0.95, 0), (-0.3, 0.85), (0.3, 0)], 0.1, (x - 0.3 * face, y, 13.7), rot=rot)
    a.prism("Gold", [(-0.15, 0), (0.45, 1.1), (1.05, 0)], 0.1, (x - 0.3 * face, y, 13.7), rot=rot)
    a.cyl("Gold", 0.26, 0.1, (x + 0.75 * face, y - face * 0.05, 15.4), rot=(R(-90) * face, 0, 0), seg=12)


def b_arch_lantern(a):
    glints = []
    for s in (-1, 1):
        glints.append(pillar(a, s * PX))
    # poutre en 2 madriers decales, bouts irreguliers
    a.bx("WoodDark", (-15.4, -BY, BZ0), (15.1, BY, 14.6), bevel=0.06, grain=(1, 0, 0))
    a.bx("WoodDark", (-15.1, -BY + 0.08, 14.6), (15.4, BY - 0.08, BZ1), bevel=0.06, grain=(1, 0, 0))
    for face in (-1, 1):
        y = face * (BY + 0.02)
        for z in (BZ0 + 0.14, BZ1 - 0.14):                                                         # filets d'or
            a.box("Gold", (29.6, 0.1, 0.14), (0, y, z))
        g = a.group
        a.group = "Sign"
        a.box("WoodLight", (12.0, 0.1, 2.3), (0, face * (BY + 0.04), 14.6), grain=(1, 0, 0))     # panneau vierge
        a.group = g
        for z in (13.38, 15.82):
            a.box("Gold", (12.5, 0.14, 0.16), (0, face * (BY + 0.07), z))
        for x in (-6.18, 6.18):
            a.box("Gold", (0.16, 0.14, 2.6), (x, face * (BY + 0.07), 14.6))
        for x in (-9.6, 9.6):
            emblem(a, x, face)
        for x in (-11.4, -7.2, 7.2, 11.4):                                                         # rosaces cloutees
            for z in (13.3, 15.9):
                a.cyl("Gold", 0.17, 0.1, (x, y, z), rot=(R(-90) * face, 0, 0), seg=8)
    a.bx("Snow", (-11.4, -BY + 0.05, BZ1), (11.4, BY - 0.05, BZ1 + 0.3), bevel=0.1, smooth=True)
    # 2026-12-09 (prestige sans Glint) : etoile d'or a coeur lumineux sur le linteau, qui tourne (groupe `Star`, M2)
    a.cyl("Gold", 0.5, 0.25, (0, 0, BZ1 + 0.25), seg=10)
    a.cyl("Gold", 0.1, 1.3, (0, 0, BZ1 + 0.5), seg=8)
    a.group = "Star"
    star(a, "Gold", (0, 0, BZ1 + 2.75), 1.15, 0.22)
    star(a, "GoldLight", (0, 0, BZ1 + 2.75), 0.58, 0.36, inner=0.5)
    a.group = None
    # lanternes murales des piliers (avant et arriere) et guirlande d'ampoules sous la poutre (passage libre >= 12 studs)
    for s in (-1, 1):
        V.wall_lantern(a, "F", 1.62, s * PX, 7.6, s_=0.8)
        V.wall_lantern(a, "B", -1.62, s * PX, 7.6, s_=0.8)
    V.garland(a, (-10.9, BY + 0.1, BZ0 - 0.05), (10.9, BY + 0.1, BZ0 - 0.05), 17, sag=0.65, group="Garland", bulb=0.24)
    # plaque d'altitude vierge (pilier droit, face avant)
    g = a.group
    a.group = "Plaque"
    a.box("WoodDark", (2.6, 0.14, 1.0), (PX, 1.75, 10.7), grain=(1, 0, 0))
    a.group = g
    for sx in (-1, 1):
        a.cyl("Gold", 0.08, 0.05, (PX + sx * 1.1, 1.82, 10.7), rot=(R(-90), 0, 0), seg=6)
    for s in (-1, 1):
        V.drift(a, (s * (PX + 0.6), 1.7, 0), (1.6, 1.1, 0.9), sub=1)
        V.drift(a, (s * (PX - 0.8), -1.9, 0), (1.6, 0.9, 0.7), sub=1)
    S.center_box(a)
    cols = V.Cols()
    for s, nm in ((-1, "PillarL"), (1, "PillarR")):
        cols.add(nm, (s * PX - 2.2, -2.05, 0.0), (s * PX + 2.2, 2.05, PZ + 1.25))
    cols.add("Beam", (-15.4, -BY, BZ0), (15.4, BY, BZ1))
    markers = {"Glint_1": (glints[0], None), "Glint_2": (glints[1], None),
               "Sign": ((0, BY + 0.09, 14.6), (0, 1, 0)), "SignBack": ((0, -BY - 0.09, 14.6), (0, -1, 0)),
               "AltitudeSign": ((PX, 1.82, 10.7), (0, 1, 0))}
    return dict(cols=cols, markers=markers, groups_doc=[
        "**Remplace** `MET_Landmark_WelcomeArch_A` (base `WelcomeArch`, même emprise ≤ 31 × 6, pivot au sol au centre du "
        "passage) d'après la planche 53 : 2 piliers de pierre fruités (`Stone`, socle et chapiteau de pierre claire, filet "
        "d'or), poutre de 2 madriers (`WoodDark`), **linteau doré** (filets, cadre, 4 emblèmes sommets-et-soleil, rosaces), "
        "**grandes lanternes dorées sur les piliers** (`Lanterns_Light`), 4 lanternes murales, guirlande d'ampoules "
        "(`Garland_Light`), plaque d'altitude vierge (`Plaque_WoodDark`, repère `AltitudeSign`).",
        "Textes du jeu (DEC-050) : panneaux vierges `Sign_WoodLight` des deux faces (repères `Sign`, `SignBack`).",
        "Passage libre : 21,6 × 12 studs (base : 21,4 × 11,8). Collisions : 2 piliers et la poutre (Parts simples).",
        "Repères `Glint_1`, `Glint_2` : lanternes des piliers (scintillement d'or validé, DEC-097 point 8, §55.3).",
        "**Étoile d'or** à cœur lumineux au milieu du linteau (groupe `Star`, 2,3 studs) : tourne lentement sur l'axe vertical."])


# =========================================================================================================
# 10. Drapeau brode d'or (FlagGold) : sommet d'or du mat (la toile est celle du lot Commun + image)
def m2s(*v):
    return tuple(c * M for c in v)


POLE_BOX = (m2s(-0.25, -0.25, 0.0), m2s(1.55, 0.25, 6.32))


def b_flag_goldtop(a):
    zt = 6.25 * M
    a.group = "Star"        # 2026-12-09 : etoile agrandie (0,7 -> 0,85), couronne de 10 rayons et fleche (S3)
    zc = zt + 1.05
    star(a, "Gold", (0, 0, zc), 0.85, 0.14)
    star(a, "GoldLight", (0, 0, zc), 0.44, 0.24, inner=0.5)
    for k in range(10):
        ang = math.pi / 2 + (k + 0.5) * math.pi / 5
        a.beam("Gold", (0.5 * math.cos(ang), 0, zc + 0.5 * math.sin(ang)), (0.84 * math.cos(ang), 0, zc + 0.84 * math.sin(ang)),
               0.05, 0.05)
    a.cone("Gold", 0.07, 0.9, (0, 0, zc + 0.8), seg=6)
    a.group = None
    a.cyl("Gold", 0.07, 0.55, (0, 0, zt - 0.1), seg=6)
    a.ico("Gold", 0.26, (0, 0, zt), sub=1)
    for z in (5.1 * M - 0.1, 6.1 * M + 0.05, 0.2 * M):
        a.cyl("Gold", 0.24 if z > 1 else 0.95, 0.12, (0, 0, z), seg=10)
    # 2 glands d'or au coin libre du haut de la toile, cordelette
    fx, fz = 1.55 * M, 6.05 * M
    a.beam("Gold", (0.2, 0.02, fz + 0.1), (fx, 0.12, fz - 0.05), 0.04, 0.04)
    for dx in (-0.25, 0.1):
        a.beam("Gold", (fx + dx, 0.12, fz - 0.05), (fx + dx, 0.12, fz - 0.85), 0.03, 0.03)
        a.cone("Gold", 0.13, 0.42, (fx + dx, 0.12, fz - 1.25), seg=6)
        a.ico("Gold", 0.09, (fx + dx, 0.12, fz - 0.82), sub=0)
    V.anchor(a, POLE_BOX[0], POLE_BOX[1])
    return dict(cols=V.Cols(), markers={"Glint": ((0, 0, zt + 1.05), None)}, attrs={"OverlayOf": '"MET_Decor_FlagPole_A"'}, groups_doc=[
        "Se pose au pivot du mât `MET_Decor_FlagPole_A` (même boîte `_Anchor` que la toile `MET_Decor_FlagCloth_A`) : "
        "**étoile d'or** à cœur lumineux (`Star_GoldLight`) au-dessus de la pomme du mât (cacher la pièce `_Yellow` du mât), "
        "pomme et bagues d'or, cordelette et **2 glands d'or** au coin libre. Avec la toile du lot Commun et l'image "
        "`MET_Flag_GoldEmbroidered.png` (cacher `_Fabric` et `_White` du mât, comme les drapeaux Commun).",
        "Groupe `Star` (étoile de 1,7 stud, couronne de 10 rayons, flèche) : tourne lentement ; il reste dans l'emprise du mât "
        "(rayon ≤ 0,88 stud) pour ne pas déplacer le pivot.", "Repère `Glint` : étoile du sommet."])


# =========================================================================================================
SPECS, ROLE, PRESTIGE = [], {}, {}


def add(name, fn, budget, role, prestige):
    def wrapped(a, *args):
        info = fn(a, *args)
        # 2026-12-09 : scintillement Glint VALIDE par le createur (DEC-097 point 8) ; ses reperes restent sous une Part
        # separee `Glint` (coupee en qualite basse et au-dela de 80 studs) et le palier est tenu meme sans lui.
        info.setdefault("sep_hosts", {"Glint": "Glint"})
        return info
    SPECS.append(dict(name=name, builder=wrapped, folder="Catalog", budget=budget, file=name.replace("MET_", "").lower(),
                      short=name))
    ROLE[name] = role
    PRESTIGE[name] = prestige


add("MET_Decor_FirGoldStar", b_fir_gold, 1400, "`FirGoldStar` (Légendaire, Decor) : étoile d'or du grand sapin", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Decor_LampCrown", b_lamp_crown, 1000, "`LampCrown` (Légendaire, Decor) : lampadaire couronné à 3 lanternes", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Facade_RestoChalet", b_resto_chalet, 2600, "`RestoChalet` (Légendaire, Facade) : restaurant à la fresque et à l'enseigne d'or", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Facade_InnGoldSign", b_inn_gold, 1800, "`InnGoldSign` (Légendaire, Facade) : auberge à l'enseigne d'or", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Acc_GuideStaff", b_guide_staff, 900, "`CoatLoden` (Légendaire, Outfit) : bâton de guide (pièce rigide)", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Acc_HatTyrol", b_hat_tyrol, 900, "`HatTyrol` (Légendaire, Outfit) : chapeau tyrolien", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Skis_Gold_Kit", b_skis_gold, 900, "`SkisGoldLeaf`, `SkisIvoryGold` (Légendaire, Skis) : kit doré", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Decor_Garland_Star", b_garland_star, 900, "`LightsGolden` (Légendaire, Effect) : module de guirlande d'étoiles d'or", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Landmark_WelcomeArch_Lantern", b_arch_lantern, 4500, "`ArchLantern` (Légendaire, Sign) : arche aux lanternes (planche 53)", "3/4/3/0/2/0 = 12 (14 avec Glint)")
add("MET_Decor_FlagPole_GoldTop", b_flag_goldtop, 900, "`FlagGold` (Légendaire, Sign) : étoile et glands d'or du mât", "3/4/3/0/2/0 = 12 (14 avec Glint)")


# UV dediees de la fresque (coordonnees en metres apres build_objects)
def uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) == "Fresco":
            T.uv_planar(ob, ax=(0, 2), bounds=([-FR_X * U, 0, FR_Z0 * U], [FR_X * U, 0, FR_Z1 * U]))


T.add_uv_hook(uv_hook)


# =========================================================================================================
# Rendus
def glow_mats(objs):
    gl = V.simple_mat("M_GoldLight_glow", "FFD27A", 0.3, emit=3.0)
    for o in objs:
        if T.key_of(o) == "GoldLight":
            o.data.materials[0] = gl


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        glow_mats(b["objs"])
        for o in b["objs"]:
            if T.key_of(o) == "Fresco":
                o.data.materials[0] = T.image_mat("M_fresco", TEXS["RestoChalet"][0], rough=0.9)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "cl_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(t, 4, os.path.join(mdir, "catalog_legendary_sheet.png"))
    print("SHEET catalog_legendary_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles, junk = [], []

    def show(objs, on=True):
        for o in objs:
            o.hide_render = (not on) or o.name.split(".")[0].endswith("_Anchor")

    def ctx(base_key, name, mn, mx, label, direction=(0.9, 1.0, 0.55), lens=40, zoom=1.0, hide=(), extra=None, person_at=None):
        base = S.import_fbx_piece(root, BASES[base_key], prev)
        for o in base:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor") or any(h in o.name for h in hide)
        if extra:
            extra(base)
        show(by[name])
        ppl = V.person(prev, *person_at) if person_at else []
        out = C.shot(sc, mn, mx, os.path.join(mdir, f"cl_ctx_{name}.png"), label=label, res=(700, 560), samples=32,
                     direction=direction, lens=lens, zoom=zoom)
        for o in base + ppl:
            o.hide_render = True
        show(by[name], False)
        junk.extend(base + ppl)
        tiles.append(out)

    (fm, fx) = BOX["fir"]
    ctx("fir", "MET_Decor_FirGoldStar", (fm[0], fm[1], 0), (fx[0], fx[1], fx[2] + 3), "FirGoldStar sur le grand sapin",
        person_at=(fx[0] + 2.0, 0))
    ctx("lamp", "MET_Decor_LampCrown", (-3, -2, 0), (4, 2, 13.5), "LampCrown sur le lampadaire", person_at=(2.6, 0.5))
    ctx("resto", "MET_Facade_RestoChalet", (-20, -16, 0), (20, 16, 27), "RestoChalet sur Resto_1", direction=(0.5, 1.0, 0.35),
        person_at=(4, 6))
    ctx("inn", "MET_Facade_InnGoldSign", (-28, -12, 0), (28, 12, 24), "InnGoldSign sur Inn_1", direction=(0.45, 1.0, 0.3),
        person_at=(5, 9))

    # arche de base a gauche, arche legendaire a droite
    base = S.import_fbx_piece(root, BASES["arch"], prev)
    for o in base:
        o.location.x -= 36 * U
    show(by["MET_Landmark_WelcomeArch_Lantern"])
    ppl = V.person(prev, 2.0, 4.0) + V.person(prev, -34.0, 4.0)
    tiles.append(C.shot(sc, (-52, -4, 0), (17, 4, 23), os.path.join(mdir, "cl_ctx_arch.png"), label="ArchLantern (à gauche) · arche de base (à droite)",
                        res=(700, 560), samples=32, direction=(0.3, 1.0, 0.22), lens=40, zoom=1.0))
    for o in base + ppl:
        o.hide_render = True
    show(by["MET_Landmark_WelcomeArch_Lantern"], False)
    junk += base + ppl

    def flag_extra(base):
        cloth = S.import_fbx_piece(root, BASES["cloth"], prev)
        m = T.image_mat("M_flag_gold", TEXS["FlagGold"][0], rough=0.8)
        for o in cloth:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
            if T.key_of(o) == "FlagCloth":
                o.data.materials[0] = m
        junk.extend(cloth)
        tiles_cloth.extend(cloth)
    tiles_cloth = []
    ctx("flag", "MET_Decor_FlagPole_GoldTop", (-1.5, -1.5, 0), (7, 1.5, 25), "FlagGold (toile + étoile d'or)",
        direction=(0.25, 1.0, 0.2), hide=("_Fabric", "_White", "_Yellow"), extra=flag_extra, person_at=(2.5, 1.5))
    for o in tiles_cloth:
        o.hide_render = True

    skis = S.import_fbx_piece(root, BASES["skis"], prev)
    skis2 = S.place_copy(skis, prev, (2.2, 0, 0), 0.0)
    kit2 = S.place_copy(by["MET_Skis_Gold_Kit"], prev, (2.2, 0, 0), 0.0)
    for grp, img in ((skis, TEXS["SkisGoldLeaf"][0]), (skis2, TEXS["SkisIvoryGold"][0])):
        m = T.image_mat(f"M_top_{os.path.basename(img)}", img, rough=0.3)
        for o in grp:
            o.data = o.data.copy()
            o.hide_render = o.name.split(".")[0].endswith("_Anchor") or "_Stripe_" in o.name
            if T.key_of(o) == "SkiTop":
                o.data.materials[0] = m
    show(by["MET_Skis_Gold_Kit"])
    tiles.append(C.shot(sc, (-1.0, -2.7, 0.0), (3.2, 2.7, 0.7), os.path.join(mdir, "cl_ctx_skis.png"), res=(700, 560),
                        samples=32, direction=(0.55, -0.6, 0.9), lens=50, zoom=1.0, label="SkisGoldLeaf · SkisIvoryGold (kit doré)"))
    for o in skis + skis2 + kit2:
        o.hide_render = True
    show(by["MET_Skis_Gold_Kit"], False)
    junk += skis + skis2 + kit2

    # avatar de reference (5 studs) avec le chapeau et le baton au dos
    fig = V.person(prev, 0.0, 0.0, mat=V.simple_mat("M_fig", "C9B8A0", 0.7))
    hat = S.place_copy(by["MET_Acc_HatTyrol"], prev, (0.0, 0.0, 5.0 - 0.55), 0.0)
    staff = S.place_copy(by["MET_Acc_GuideStaff"], prev, (0.0, -0.25, 3.0 - STAFF_Z), 0.0)
    tiles.append(C.shot(sc, (-2.2, -2.0, 0.0), (2.2, 1.6, 6.8), os.path.join(mdir, "cl_ctx_avatar.png"), res=(700, 560),
                        samples=32, direction=(-0.7, -1.0, 0.25), lens=45, zoom=1.0, label="HatTyrol + bâton de guide (dos)"))
    for o in fig + hat + staff:
        o.hide_render = True
    junk += fig + hat + staff

    mods = []
    for i in range(3):
        mods += S.place_copy(by["MET_Decor_Garland_Star"], prev, (i * 8.0 - 8.0, 0, 3.0), 0.0)
    tiles.append(C.shot(sc, (-12.5, -1, 4.0), (12.5, 1, 6.0), os.path.join(mdir, "cl_ctx_garland.png"), res=(700, 560),
                        samples=32, direction=(0.0, 1.0, 0.1), lens=50, zoom=1.0, label="LightsGolden : 3 modules bout à bout"))
    for o in mods:
        o.hide_render = True
    junk += mods
    S.save_grid(tiles, 3, os.path.join(mdir, "catalog_legendary_contexte.png"))
    print("SHEET catalog_legendary_contexte.png", flush=True)

    # images : particule (sur fond de nuit), fresque, drapeau, dessus des skis
    pimg = []
    for fid in ("FireGolden",):
        px = S.load_rgba(TEXS[fid][0])
        bg = np.zeros_like(px)
        bg[..., :3] = T.hexf("1B2A4E")
        a_ = px[..., 3:4]
        out = bg.copy()
        out[..., :3] = px[..., :3] * a_ + bg[..., :3] * (1 - a_)
        out[..., 3] = 1.0
        big = np.kron(out, np.ones((3, 3, 1), np.float32))
        p = os.path.join(mdir, f"cl_fx_{fid}.png")
        T.save_png(big, p)
        pimg.append(p)
    S.save_grid(pimg, 1, os.path.join(mdir, "catalog_legendary_particules.png"))
    print("SHEET catalog_legendary_particules.png", flush=True)
    for o in junk + ref:
        try:
            bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/catalog_legendary_sheet.png", f"assets/models/{CAT}/catalog_legendary_contexte.png",
            f"assets/models/{CAT}/catalog_legendary_particules.png"]


def sections(models):
    rows = ["| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Prestige S/D/L/P/M/Son (§55) |",
            "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} | {PRESTIGE[m['name']]} |")
    rows += ["", "Sans modèle : `FireGolden` (image + réglages, prestige 3/2/3/3/2/0 = 13). Les 2 skis partagent le kit doré "
             "(une image chacun)."]
    boxes = ["Boîtes des bases relues dans les FBX du dépôt (studs Blender) ; chaque habillage a le même centre en plan et la "
             "même hauteur d'`_Anchor` :", "", "| Base | Boîte |", "|---|---|"]
    for k in ("fir", "lamp", "resto", "inn", "arch", "flag", "skis"):
        (a_, b_) = BOX[k]
        boxes.append(f"| `{BASES[k]}` | {V.frv(a_)} → {V.frv(b_)} |")
    imgs = ["Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :", "",
            "| Objet | Image | Usage |", "|---|---|---|"]
    for fid, (p, d) in TEXS.items():
        imgs.append(f"| `{fid}` | `{os.path.relpath(p, root).replace(os.sep, '/')}` | {d} |")
    imgs += ["", "**Fresque** : après l'envoi de `MET_Facade_RestoFresco.png`, ajouter à la main une `SurfaceAppearance` "
             "(ColorMap = ID reçu) sur `MET_Facade_RestoChalet_Roof_Fresco` (la finition générée ne connaît pas encore l'ID)."]
    fx = ["Réglages proposés (Lead ; **mêmes taux et nombre maximal que l'effet gratuit**, budget PS5) :", "",
          "- `FireGolden` (base `PartyFire`) : émetteur 1 = `MET_FX_GoldWillow.png`, `Orientation` VelocityParallel, `Color` "
          "blanc, `LightEmission` 1, `Size` 0,9 → 0,3, `Lifetime` 2,5 à 3,5 s, `Speed` 18 à 24, `Acceleration` (0 ; −9 ; 0), "
          "`Drag` 1,4 (retombée en saule) ; émetteur 2 = étincelle de base `MET_FX_FireworkSpark.png` teintée #FFD27A, "
          "`Rate` divisé par 2 pour garder le même total.",
          "- **Scintillement `Glint`** (**validé par le créateur, DEC-097 point 8** ; Art Bible §55.3) : les repères `Glint*` "
          "sont sous une Part invisible **séparée** `Glint` (pas dans `Markers`), que le client coupe en qualité basse et au-delà "
          "de 80 studs ; le palier tient même sans lui (12 sans, 14 avec). 1 `ParticleEmitter` sur l'Attachment, "
          "`Texture` = `MET_FX_FrostSparkle.png` (lot Commun, aucune nouvelle image), `Color` #FFD27A, `LightEmission` 1, "
          "`Size` 0 → 0,7 → 0, `Lifetime` 0,6 à 1 s, `Rate` 1,5, `Speed` 0, `Rotation` aléatoire ; activé par le client "
          "seulement à moins de 80 studs de la caméra et en qualité graphique ≥ 4 ; 6 émetteurs actifs au plus (§55.3).",
          "- **Mouvement** (DEC-097 point 5 : à partir de Légendaire ; un seul script client pour tous les objets posés, "
          "10 mises à jour par seconde au plus, arrêt au-delà de 120 studs) : groupe `Star` (sapin, mât) qui **tourne** "
          "lentement sur son axe vertical (1 tour en 8 s ; sapin, lampadaire, guirlande, arche, mât) ; groupes `StarL`, `StarR` "
          "(skis) qui tournent autour de l'axe du ski ; groupe `Lantern` (bâton, repère `LanternHook`) et groupe `Feather` "
          "(chapeau, repère `FeatherPivot`) qui **se balancent** ; groupe `HangSign` (restaurant, auberge) qui **se balance** "
          "autour du bras (± 4°, 3 s) ; pièces `Light` et `GoldLight` des lanternes qui **vacillent** (Transparency 0 → 0,15, "
          "aléatoire) ; cœurs `GoldLight` de la guirlande, du chapeau et des skis qui **respirent** (0 → 0,35, 3 s).",
          "- `SkisGoldLeaf`, `SkisIvoryGold` : image du dessus sur `MET_Skis_Emile_SkiTop`, bande `Stripe` cachée, kit "
          "`MET_Skis_Gold_Kit` au CFrame des skis.",
          "- `FlagGold` : toile `MET_Decor_FlagCloth_A` + image ; cacher `_Fabric`, `_White` et `_Yellow` du mât ; sommet "
          "`MET_Decor_FlagPole_GoldTop` au pivot du mât."]
    cloth = ["`CoatLoden` : le **manteau de loden** reste un vêtement classique (Shirt + Pants) à dessiner sur le gabarit officiel "
             "(toujours pas fourni) ; la pièce rigide (bâton de guide) est produite. L'objet complet n'atteint son palier qu'avec "
             "le manteau."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Bases des habillages", boxes), ("Images", imgs),
            ("Effets et scintillement", fx), ("Vêtement (non produit)", cloth)]


INTRO = ["Suite du catalogue (agent Art permanent, DEC-088), **12 Légendaires** (DEC-096 : 2 par catégorie), au-dessus du "
         "palier Légendaire de la grille de prestige (Art Bible §55, DEC-097 : total 12 à 14, silhouette ≥ 2, or (D = 4), lumière "
         "ou particules ≥ 2, mouvement ≥ 1). Légendaire = **or, lanterne, silhouette nouvelle, mouvement doux**. Révision du "
         "2026-12-09 : le scintillement `Glint` est **validé par le créateur (DEC-097 point 8)** ; il reste dans un groupe séparé "
         "(coupé en qualité basse) et **chaque Légendaire tient son palier même sans lui** (12 sans Glint, 14 avec) : étoiles qui tournent (lampadaire, "
         "guirlande, arche, skis), lanterne du bâton et plume du chapeau qui se balancent, filets d'or lumineux (chapeau, skis), "
         "grande étoile pendante (guirlande), étoile du mât agrandie.",
         "10 modèles (6 habillages posés sur leur base, 1 arche complète, 2 accessoires, 1 module de guirlande), 5 images, "
         "1 vêtement en attente du gabarit.",
         "Planches : `catalog_legendary_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs), "
         "`catalog_legendary_contexte.png` (chaque habillage sur sa base, arche de base et arche Légendaire côte à côte, "
         "drapeau brodé, skis, chapeau et bâton sur un avatar, guirlande) et `catalog_legendary_particules.png`."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).",
          "Pose par le code (Lead) : chaque habillage au pivot de sa base (`PivotTo(base:GetPivot())`) ; `ArchLantern` remplace "
          "le modèle de l'arche (même emprise) ; la fresque est dans le groupe `Roof` (cachée avec le toit de la base sous un "
          "module d'étage, DEC-087).",
          "Scintillement `Glint` : **validé** par le créateur (DEC-097 point 8, Art Bible §55.3 ; §47.3 y renvoie à partir de "
          "Légendaire) ; budget PS5 : 1 émetteur par objet, 80 studs, qualité ≥ 4, 6 actifs au plus ; groupe séparé `Glint`.",
          "Correspondance des noms (ECONOMIE_BOUTIQUE_V2 §16.3, tranchée plus tard par l'économie ; l'Art garde ses noms) : "
          "`LampCrown` ↔ `SleighBench`, `InnGoldSign` ↔ `RentalMaster`, `HatTyrol` ↔ `LanternStaff` (le bâton à lanterne de "
          "`CoatLoden` en est très proche), `SkisIvoryGold` ↔ `SkisSilverWolf`, `LightsGolden` ↔ `LightsGoldLamp`, "
          "`FlagGold` ↔ `FlagGoldBanner`. Les 6 autres Légendaires viennent du catalogue v2 (mêmes noms).",
          "`CoatLoden` : manteau non produit (gabarit). Teintes et lumière Neon à vérifier en qualité basse dans Studio."]

if MAIN:  # importable sans effet (model_catalog_prestige_v2.py, model_catalog_mythic.py)
    models = V.run_pipeline(root, "model_catalog_legendary.py", "catalog_legendary", "Catalogue : objets Légendaires", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="catalogue, objets Légendaires", category=CAT, fiche_prefix="import", finish_prefix="finish")
    print(f"LEGENDARY_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
    d = dict(title="Catalogue : objets Légendaires", script="model_catalog_legendary.py",
             blend=f"assets/blender/{CAT}/catalog_legendary.blend", models=models,
             renders=([f"assets/models/{CAT}/catalog_legendary_sheet.png", f"assets/models/{CAT}/catalog_legendary_contexte.png",
                       f"assets/models/{CAT}/catalog_legendary_particules.png"] if DO_RENDER else []),
             finish="finish_catalog_legendary_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-catalog-legendary-{V.TODAY}.md"), d)
    print("FICHE_DONE", flush=True)
