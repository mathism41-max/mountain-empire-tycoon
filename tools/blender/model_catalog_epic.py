# model_catalog_epic.py : OBJETS « EPIQUE » DU CATALOGUE (catalogue propose par l'Art, DEC-087, DEC-091 ; §47.3 :
# Epique = fer forge, sculpture ; aucune PointLight).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge.
# Usage : blender --background --factory-startup --python tools/blender/model_catalog_epic.py -- <racine> [--no-render]
# Produit : assets/blender/catalog/catalog_epic.blend, assets/models/catalog/<piece>.fbx (+ _parts.json),
#   assets/textures/skis/MET_SkiTop_Carbon.png (512 x 128), assets/textures/fx/MET_FX_PaperLantern.png et
#   MET_FX_GoldDust.png (128), planches catalog_epic_sheet.png et catalog_epic_contexte.png,
#   tools/blender/finish_catalog_epic_studio.luau, docs/reports/import-catalog-epic-<date>.md
#
# Source : docs/reports/art-catalogue-cosmetiques-2026-12-09.md (9 Epique, ids non geles). Nouveaux ici :
#  - DeckchairPlaid : transat sculpte complet MET_Decor_Deckchair_Plaid (meme emprise que MET_Decor_Deckchair_A) ;
#  - CafeAlpine : habillages MET_Facade_CafeAlpine_L1 / _L2 (fermes apparentes des pignons, rives sculptees, epis),
#    au pivot de MET_Building_Cafe_L1 / _L2 ;
#  - GroomerHangar : habillage MET_Facade_GroomerHangar (portes de grange a chevrons rangees sur rail, ferrures,
#    lanternes de fer forge a l'arriere) + regle de palette « bois brule » ; au pivot du garage (versions 2 et 3) ;
#  - HatFur : chapka MET_Acc_HatFur (accessoire rigide, repere HatAttachment comme le bonnet) ;
#  - PisteSignIron : cadre de fer forge MET_Sign_PisteIron_Frame (le meme pour les 4 panneaux MET_Sign_Piste_*) ;
#  - SkisCarbon, PartyLanterns, TrailGoldDust : images.
# Hors Blender : CoatPisteur (vetement classique, gabarit officiel non fourni).
#
# Regle des habillages (« overlay ») : construits dans le repere du FBX de base ; boite `_Anchor` symetrique autour du
# centre de la base en plan et de meme hauteur que la base (0 -> sommet) : FinishImport donne donc le meme pivot que la
# base, que le pivot soit au sol ou au centre de la boite. Pose par le code : overlay:PivotTo(base:GetPivot()).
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
import tex_tools as T
import chalet_kit as C
import trim_kit as TK

MAIN = __name__ == "__main__"   # lance par Blender (--python) ; False si importe comme bibliotheque
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
M = 1 / U
CAT = "catalog"
SKIDIR = os.path.join(root, "assets", "textures", "skis")
FXDIR = os.path.join(root, "assets", "textures", "fx")

KEYS = {
    "PlaidRed": ("9E2B2B", "Fabric", 0.95, 0.0, False, "plaid ecossais : carreaux rouges (transat Epique)"),
    "PlaidGreen": ("2F4F3A", "Fabric", 0.95, 0.0, False, "plaid ecossais : bandes vert sapin"),
    "FurHat": ("8A6A4E", "Fabric", 0.95, 0.0, False, "fausse fourrure de la chapka"),
    "LeatherDark": ("3E2C22", "Leather", 0.70, 0.0, False, "cuir brun fonce : calotte et lacet de la chapka"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
}
S.register_keys(KEYS)
BURNT = "4A3B33"     # teinte « bois brule » proposee pour la regle de palette du garage (WoodDark de la base et de l'habillage)


# =========================================================================================================
# Boites des modeles de base (FBX du depot, studs Blender) : mesurees avant la construction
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


BASES = {"cafe_l1": "assets/models/buildings/cafe_l1.fbx", "cafe_l2": "assets/models/buildings/cafe_l2.fbx",
         "garage": "assets/models/buildings/groomer_garage.fbx", "garage2": "assets/models/buildings/groomer_garage_look2.fbx",
         "sign": "assets/models/signage/sign_piste_green.fbx", "deck": "assets/models/decor/deckchair.fbx",
         "skis": "assets/models/skis/skis_emile.fbx"}
BOX = {k: fbx_box(v) for k, v in BASES.items()}


def anchor_about(a, box):
    """Boite `_Anchor` : symetrique autour du centre de la base en plan, de 0 au sommet de la base en hauteur."""
    (mnx, mny, _mnz), (mxx, mxy, mxz) = box
    cx, cy = (mnx + mxx) / 2, (mny + mxy) / 2
    hx, hy, zg = (mxx - mnx) / 2, (mxy - mny) / 2, 0.0
    for b in a.bms.values():
        for v in b.verts:
            hx, hy, zg = max(hx, abs(v.co.x - cx)), max(hy, abs(v.co.y - cy)), max(zg, v.co.z)
    if zg > mxz + 1e-3:
        print(f"WARNING {a.name} depasse le sommet de la base : {zg:.2f} > {mxz:.2f}", flush=True)
    V.anchor(a, (cx - hx, cy - hy, 0.0), (cx + hx, cy + hy, mxz))


# =========================================================================================================
# Images
def save(arr, d, name):
    p = os.path.join(d, name)
    w, h = T.save_png(arr, p)
    print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return p


def tex_carbon():
    """SkisCarbon : serge de carbone 2/2 (meches alternees), reflet en biais, deux filets dores, bouts plus sombres."""
    w, h = 512, 128
    X, Y = T.grid(w, h)
    cell = 8.0
    i, j = np.floor(X / cell), np.floor(Y / cell)
    fx, fy = (X % cell) / cell, (Y % cell) / cell
    horiz = ((i + j) % 4) < 2                                    # serge : diagonales de meches
    fib = np.where(horiz, np.sin(fy * math.pi), np.sin(fx * math.pi))   # bombe de la meche
    stri = np.where(horiz, np.sin(Y * 2.6), np.sin(X * 2.6)) * 0.5 + 0.5  # fils
    base = np.array(T.hexf("121316"))
    hi = np.array(T.hexf("3A3E46"))
    sheen = np.clip(np.sin((X + Y * 1.6) / 90.0) * 0.5 + 0.5, 0, 1) ** 2  # reflet en biais
    v = np.clip(0.25 + 0.45 * fib + 0.12 * stri, 0, 1) * (0.55 + 0.45 * sheen)
    c = (base[None, None, :] * (1 - v[..., None]) + hi[None, None, :] * v[..., None]).astype(np.float32)
    for vy in (13, 115):
        T.stroke(c, X, Y, [(14, vy), (498, vy)], 2.0, "D8B25A", 0.95)
    T.stroke(c, X, Y, [(440, 64), (470, 40), (500, 64), (470, 88), (440, 64)], 1.6, "D8B25A", 0.9)   # losange de spatule
    u = X / w
    ends = np.clip(1 - np.minimum(u, 1 - u) / 0.035, 0, 1)
    T.blend(c, ends * 0.5, "08090A")
    return c


def fx_paper_lantern(w=128):
    """PartyLanterns : lanterne de papier allumee (ovale chaud, cotes, chapeau et anneau sombres, halo)."""
    X, Y = T.grid(w, w)
    cx, cy, rx, ry = w / 2, w * 0.47, w * 0.27, w * 0.33
    q = ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2
    body = np.clip((1 - q) * 6, 0, 1)
    col = np.zeros((w, w, 3), np.float32)
    inner, outer = np.array(T.hexf("FFE3A0")), np.array(T.hexf("E8632C"))
    t = np.clip(np.sqrt(q), 0, 1)[..., None]
    col[:] = inner * (1 - t) + outer * t
    for k in (-2, -1, 0, 1, 2):                                          # cotes de bambou
        xs = cx + rx * math.sin(k * 0.55) * 0.98
        m = np.exp(-((X - xs) / 1.3) ** 2) * (q < 1)
        col = col * (1 - m[..., None] * 0.35)
    for yy in (cy + ry * 0.62, cy - ry * 0.62):                          # anneaux
        m = np.exp(-((Y - yy) / 1.4) ** 2) * (q < 1)
        col = col * (1 - m[..., None] * 0.3)
    cap = ((np.abs(X - cx) < rx * 0.42) & (Y > cy + ry * 0.9) & (Y < cy + ry * 1.12)).astype(np.float32)
    ring = ((np.abs(X - cx) < rx * 0.5) & (Y < cy - ry * 0.9) & (Y > cy - ry * 1.08)).astype(np.float32)
    dark = np.array(T.hexf("4A2A1A"))
    for m in (cap, ring):
        col = col * (1 - m[..., None]) + dark * m[..., None]
    halo = np.exp(-(np.hypot(X - cx, Y - cy) / (w * 0.42)) ** 2) * 0.45
    a = np.clip(np.maximum(np.maximum(body, cap), ring) + halo * (1 - body), 0, 1)
    glow = np.array(T.hexf("FFB65C"))
    hm = (halo * (1 - body))[..., None]
    col = col * (1 - hm) + glow * hm
    return np.concatenate([col, a[..., None]], axis=2)


def fx_gold_dust(w=128):
    """TrailGoldDust : nuee de paillettes d'or (points chauds et une etincelle a 4 branches), fond transparent."""
    rng = np.random.default_rng(77)
    X, Y = T.grid(w, w)
    a = np.zeros((w, w), np.float32)
    col = np.zeros((w, w, 3), np.float32)
    golds = [np.array(T.hexf(h)) for h in ("FFE08A", "F2C14E", "E0A53A", "FFF3C4")]
    for k in range(16):
        r = math.hypot(*(rng.normal(0, w * 0.17, 2)))
        ang = rng.uniform(0, 2 * math.pi)
        px, py = w / 2 + r * math.cos(ang), w / 2 + r * math.sin(ang)
        rad = rng.uniform(1.6, 4.2)
        m = np.exp(-(np.hypot(X - px, Y - py) / rad) ** 2)
        g = golds[k % 4]
        col = col * (1 - m[..., None]) + g * m[..., None]
        a = np.maximum(a, m)
    c = w / 2
    rr = np.hypot(X - c, Y - c) / c
    ang = np.arctan2(Y - c, X - c)
    star = (np.abs(np.cos(2 * ang)) ** 60) * np.exp(-(rr / 0.55) ** 2) + np.exp(-(rr / 0.07) ** 2)
    col = col * (1 - star[..., None]) + golds[3] * star[..., None]
    a = np.clip(np.maximum(a, star) + np.exp(-(rr / 0.6) ** 2) * 0.12, 0, 1)
    return np.concatenate([np.clip(col + (1 - a[..., None]) * golds[1], 0, 1), a[..., None]], axis=2)


TEXS = {"SkisCarbon": (save(tex_carbon(), SKIDIR, "MET_SkiTop_Carbon.png"),
                       "dessus des skis (512 × 128) : serge de carbone, deux filets et un losange dorés ; bande `Stripe` cachée"),
        "PartyLanterns": (save(fx_paper_lantern(), FXDIR, "MET_FX_PaperLantern.png"),
                          "lanterne de papier allumée (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` de la Fête"),
        "TrailGoldDust": (save(fx_gold_dust(), FXDIR, "MET_FX_GoldDust.png"),
                          "paillettes d'or (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` de la trace")} if MAIN else {}


# =========================================================================================================
# 1. Transat au plaid (DeckchairPlaid) : modele complet, meme emprise que MET_Decor_Deckchair_A (dossier vers -Y)
SLOPE = math.atan((0.95 - 0.78) / 2.3)
BK0, BK1 = Vector((-0.35, 0.80)), Vector((-1.85, 2.45))          # (y, z) bas et haut des montants du dossier
BD = (BK1 - BK0).normalized()
BN = Vector((-BD.y, BD.x)) * -1                                     # normale avant du dossier (vers +y, +z)
if BN.x < 0:
    BN = -BN


def zr(y):
    """Axe du longeron d'assise (studs) a l'abscisse y."""
    return 0.78 + (y + 0.35) / 2.3 * 0.17


def plaid(a):
    """Plaid ecossais drape sur l'assise et le dossier : carreaux rouges, bandes vert sapin, bords tombants ; dalle mince
    a deux faces (avant et dessous)."""
    path = [Vector(p) for p in ((0.55, zr(0.55) + 0.30), (0.05, zr(0.05) + 0.29), (-0.28, zr(-0.28) + 0.33))]
    for t in (0.12, 0.38, 0.64, 0.88):
        q = BK0.lerp(BK1, t) + BN * 0.26
        path.append(q)
    nv = len(path)
    xs = [-1.16, -0.95, -0.63, -0.32, 0.0, 0.32, 0.63, 0.95, 1.16]
    nrm = []
    for k in range(nv):
        tg = (path[min(k + 1, nv - 1)] - path[max(k - 1, 0)]).normalized()
        n = Vector((-tg.y, tg.x))
        if n.y < -0.2 or n.y * BN.x + n.x * BN.y < -2:
            pass
        n = n if n.y > 0 or (k < 3 and n.y >= 0) else -n
        if k < 3:
            n = Vector((abs(n.x) * (1 if n.x >= 0 else -1), abs(n.y)))
        nrm.append(n)

    def P(i, k, back=False):
        x = xs[i]
        drop = max(0.0, abs(x) - 0.95) * 1.5
        q = path[k] - nrm[k] * drop
        p = Vector((x, q.x, q.y))
        if back:
            p -= Vector((0, nrm[k].x, nrm[k].y)) * 0.05
        return p
    a.keep_normals.update({"PlaidRed", "PlaidGreen"})
    for i in range(len(xs) - 1):
        for k in range(nv - 1):
            key = "PlaidGreen" if (i % 3 == 1 or k % 3 == 1) else "PlaidRed"
            b = a.bm(key)
            f = [b.verts.new(P(i, k)), b.verts.new(P(i + 1, k)), b.verts.new(P(i + 1, k + 1)), b.verts.new(P(i, k + 1))]
            bk = [b.verts.new(P(i, k, True)), b.verts.new(P(i, k + 1, True)), b.verts.new(P(i + 1, k + 1, True)),
                  b.verts.new(P(i + 1, k, True))]
            fa, fb = b.faces.new(f), b.faces.new(bk)
            # orientation : face avant vers la normale du plaid, dessous a l'oppose
            nn = Vector((0, nrm[k].x, nrm[k].y))
            for face, sg in ((fa, 1), (fb, -1)):
                face.smooth = True
                face.normal_update()
                if face.normal.dot(nn) * sg < 0:
                    face.normal_flip()


def b_deckchair(a):
    for s in (-1, 1):
        x = s * 0.98
        a.beam("WoodLight", (x, 1.98, zr(1.98)), (x, -0.40, zr(-0.40)), 0.15, 0.34)            # longerons
        a.beam("WoodLight", (x, -0.35, 0.80), (x, -1.85, 2.45), 0.15, 0.30)                     # montants du dossier
        a.beam("WoodLight", (x * 0.99, -2.02, 0.0), (x * 0.99, -1.30, 1.55), 0.13, 0.22)        # bequille arriere
        for y, h in ((1.72, zr(1.72) - 0.1), (-0.22, zr(-0.22) - 0.1)):                         # pieds tournes
            a.cyl("WoodLight", 0.10, h * 0.45, (x, y, 0.0), seg=8, r2=0.13)
            a.cyl("WoodLight", 0.13, h * 0.55, (x, y, h * 0.45), seg=8, r2=0.095)
            a.cyl("Timber", 0.145, 0.07, (x, y, h * 0.45 - 0.035), seg=8)                       # bague
        # accoudoir a volute sculptee
        za = 1.45
        y_back = -0.35 - (za - 0.8) / 1.65 * 1.5
        a.beam("WoodLight", (s * 1.05, y_back, za), (s * 1.05, 1.02, za), 0.20, 0.10)
        a.beam("WoodLight", (s * 1.02, 0.92, zr(0.92) + 0.12), (s * 1.02, 0.92, za - 0.05), 0.11, 0.11)
        S.spiral_yz(a, "WoodLight", (1.02 + 0.02, za - 0.19), 0.04, 0.17, R(90), 0.85, w=0.09, seg=7, x=s * 1.05)
    for y in (1.72, -0.22):
        a.beam("Timber", (-0.98, y, 0.30), (0.98, y, 0.30), 0.08, 0.08)                          # entretoises
    for k in range(7):                                                                            # lattes d'assise
        y = 1.86 - k * 0.34
        a.box("WoodLight", (2.18, 0.24, 0.07), (0, y, zr(y) + 0.205), rot=(SLOPE, 0, 0))
    for xk in (-0.66, -0.33, 0.0, 0.33, 0.66):                                                    # lattes du dossier
        p0 = BK0 + BN * 0.14 + BD * 0.18
        p1 = BK1 + BN * 0.14 - BD * 0.05
        a.beam("WoodLight", (xk, p0.x, p0.y), (xk, p1.x, p1.y), 0.24, 0.07)
    # fronton sculpte (arc festonne) en haut du dossier
    phi = math.atan2(BD.y, -BD.x) - R(90)
    prof = [(-1.05, 0.0), (1.05, 0.0), (1.05, 0.22), (0.78, 0.36), (0.62, 0.30), (0.42, 0.46), (0.20, 0.55), (0.0, 0.62),
            (-0.20, 0.55), (-0.42, 0.46), (-0.62, 0.30), (-0.78, 0.36), (-1.05, 0.22)]
    top = BK1 - BD * 0.10
    a.prism("WoodLight", prof, 0.14, (0, top.x, top.y), rot=(phi, 0, 0))
    plaid(a)
    # coussin creme
    c = BK0.lerp(BK1, 0.80) + BN * 0.36
    a.ico("FabricCream", 1.0, (0, c.x, c.y), scale=(0.66, 0.22, 0.30), rot=(phi, 0, 0), sub=2)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "Remplace le modèle de la base `Deckchair` (`MET_Decor_Deckchair_A`, 2,29 × 2,64 × 4,26) : même emprise (2,5 × 4,5), "
        "dossier vers +Z Roblox comme la base. Pieds tournés à bague sombre, accoudoirs à volute sculptée, fronton festonné, "
        "plaid écossais (`PlaidRed` + bandes `PlaidGreen`) drapé sur l'assise et le dossier, coussin crème.",
        "Aucune collision propre (même règle que la base : décor traversable, `Config/Buildings` teste l'emprise)."])


# =========================================================================================================
# 2. Cafe a ferme apparente (CafeAlpine) : habillages des deux pignons lateraux des cafes L1 et L2 (assets_p1.cafe_l*)
CAFE = {  # en metres dans assets_p1 : W, D, cy, haut des murs, pente, debord
    "L1": dict(W=5.2, D=2.8, cy=-0.6, wt=2.7, pitch=32.0, ov=0.24),
    "L2": dict(W=6.2, D=2.4, cy=-0.7, wt=2.9, pitch=33.0, ov=0.25),
}


def b_cafe_alpine(a, lvl):
    c = CAFE[lvl]
    gx = (c["W"] / 2 - 0.01) * M            # face du pignon
    rx = (c["W"] / 2 + c["ov"]) * M         # bout du toit
    cy, hd, wt, ov = c["cy"] * M, c["D"] / 2 * M, c["wt"] * M, c["ov"] * M
    tn = math.tan(R(c["pitch"]))
    ridge = wt + tn * hd

    def under(y):
        return wt + tn * (hd - abs(y - cy))
    for s in (-1, 1):
        # enduit clair du triangle de pignon (fond de la ferme)
        xp = s * (gx + 0.05)
        prof = [(cy - hd + 0.05, wt + 0.03), (cy + hd - 0.05, wt + 0.03), (cy, ridge - 0.08)]
        b = a.bm("Plaster")
        vs0 = [b.verts.new((xp - s * 0.03, y, z)) for y, z in prof]
        vs1 = [b.verts.new((xp + s * 0.03, y, z)) for y, z in prof]
        b.faces.new(vs0)
        b.faces.new(list(reversed(vs1)))
        for i in range(3):
            j = (i + 1) % 3
            b.faces.new((vs0[i], vs1[i], vs1[j], vs0[j]))
        x = s * (gx + 0.24)
        a.beam("Timber", (x, cy - hd - 0.35, wt + 0.1), (x, cy + hd + 0.35, wt + 0.1), 0.34, 0.48)           # entrait
        for sg in (-1, 1):                                                                                  # arbaletriers
            y0, y1 = cy + sg * (hd - 0.1), cy + sg * 0.3
            a.beam("Timber", (x, y0, under(y0) - 0.32), (x, y1, under(y1) - 0.32), 0.32, 0.40)
            ym = cy + sg * hd * 0.52                                                                         # contrefiches
            a.beam("Timber", (x, cy + sg * 0.12, wt + 0.75), (x, ym, under(ym) - 0.55), 0.28, 0.30)
        a.bx("Timber", (x - 0.17, cy - 0.19, wt + 0.3), (x + 0.17, cy + 0.19, ridge - 0.4), grain=(0, 0, 1))  # poincon
        a.cone("Timber", 0.24, 0.75, (x, cy, wt - 0.14), rot=(R(180), 0, 0), seg=8)                         # pendentif
        a.ico("Timber", 0.15, (x, cy, wt - 0.98), sub=1)
        # rives sculptees (lambrequins) et epi de faitage, au bout du toit
        xr = s * (rx + 0.16)
        for sg in (-1, 1):
            y0 = cy + sg * (hd + ov - 0.05)
            TK.lace(a, (xr, y0, under(y0) + 0.22), (xr, cy + sg * 0.05, under(cy) + 0.22), 7, depth=0.55, t=0.16, board=0.55)
        TK.finial(a, xr, cy, ridge + 0.55, h=1.0, tip=1.1)
        a.cone("WoodLight", 0.22, 0.85, (xr, cy, ridge - 0.12), rot=(R(180), 0, 0), seg=6)
    anchor_about(a, BOX["cafe_l" + lvl[1]])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": f'"MET_Building_Cafe_{lvl}"'}, groups_doc=[
        f"Habillage de `MET_Building_Cafe_{lvl}` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : sur chacun "
        "des deux pignons latéraux, enduit clair `Plaster` et **ferme apparente** sombre (entrait, arbalétriers, contrefiches, "
        "poinçon à pendentif sculpté), **rives découpées** (7 dents par rampant) et épi de faitage.",
        "Ne touche ni la façade, ni l'auvent, ni les fenêtres des pignons (ferme au-dessus du haut des murs)."
        + (" Si l'embellissement `MET_Building_Cafe_L2_Trim` est aussi posé, ces rives passent devant les siennes." if lvl == "L2" else "")])


# =========================================================================================================
# 3. Garage en bois brule (GroomerHangar) : habillage du garage (versions 2 et 3, assets_v1.garage)
GPX, GPY, GWT = 8.55, 13.35, 13.2


def door_leaf(a, s):
    """Porte de grange a chevrons rangee contre le cote (exterieur), sur un rail ; s = cote (-1 gauche, +1 droite)."""
    y0, y1, z0, z1 = 4.4, 12.0, 0.8, 10.9
    xi, xo = s * 9.30, s * 9.46
    a.bx("WoodDark", (min(xi, xo), y0, z0), (max(xi, xo), y1, z1), grain=(0, 0, 1))
    xf0, xf1 = sorted((s * 9.46, s * 9.60))
    fw = 0.42
    for ya, yb in ((y0, y0 + fw), (y1 - fw, y1)):
        a.bx("Timber", (xf0, ya, z0), (xf1, yb, z1), grain=(0, 0, 1))
    zm = (z0 + z1) / 2
    for za, zb in ((z0, z0 + fw), (zm - fw / 2, zm + fw / 2), (z1 - fw, z1)):
        a.bx("Timber", (xf0, y0 + fw, za), (xf1, y1 - fw, zb), grain=(0, 1, 0))
    yc, hw = (y0 + y1) / 2, (y1 - y0) / 2 - fw - 0.05
    rise = hw * 0.6
    xb = s * 9.58
    for pz0, pz1 in ((z0 + fw, zm - fw / 2), (zm + fw / 2, z1 - fw)):
        zk = pz0 + 0.12
        while zk + rise <= pz1 - 0.1:
            a.beam("WoodDark", (xb, yc - hw, zk), (xb, yc, zk + rise), 0.08, 0.36)
            a.beam("WoodDark", (xb, yc, zk + rise), (xb, yc + hw, zk), 0.08, 0.36)
            zk += 0.78
    # ferrures : pentures a volute (fer forge) cote avant, poignee
    xs = s * 9.66
    for z in (z0 + 1.0, zm, z1 - 1.0):
        a.beam("Iron", (xs, y1 - 0.15, z), (xs, y1 - 2.4, z), 0.06, 0.2)
        S.spiral_yz(a, "Iron", (y1 - 2.55, z + 0.02), 0.03, 0.2, R(-90), 0.85, w=0.06, seg=7, x=xs)
    for z in (zm - 0.9, zm + 0.9):
        a.beam("Iron", (s * 9.6, y0 + 0.75, z), (s * 9.82, y0 + 0.75, z), 0.07, 0.07)
    a.beam("Iron", (s * 9.82, y0 + 0.75, zm - 0.95), (s * 9.82, y0 + 0.75, zm + 0.95), 0.08, 0.08)
    # rail, chariots et consoles
    xr = s * 9.40
    a.beam("Iron", (xr, 3.8, 11.35), (xr, 12.9, 11.35), 0.16, 0.2)
    for y in (4.1, 8.4, 12.6):
        a.beam("Iron", (s * 8.95, y, 12.45), (xr, y, 11.42), 0.1, 0.1)
    for y in (5.4, 11.0):
        a.bx("Iron", (min(s * 9.34, s * 9.46), y - 0.12, z1 - 0.1), (max(s * 9.34, s * 9.46), y + 0.12, 11.3))
        a.cyl("Iron", 0.2, 0.1, (s * 9.27, y, 11.48), rot=(0, R(90 * s), 0), seg=8)


def b_groomer_hangar(a):
    for s in (-1, 1):
        door_leaf(a, s)
        # lanterne de fer forge au poteau arriere (symetrique des lanternes avant de la base ; Neon, aucune PointLight)
        a.box("Iron", (0.6, 0.08, 0.08), (s * (GPX + 0.8), -(GPY - 0.2), 9.0))
        a.box("Iron", (0.06, 0.06, 0.35), (s * (GPX + 1.05), -(GPY - 0.2), 8.82))
        V.lantern(a, (s * (GPX + 1.05), -(GPY - 0.2), 7.3), 0.85, light_group="Lanterns")
        S.spiral_yz(a, "Iron", (-(GPY - 0.2) + 0.3, 9.0 - 0.32), 0.03, 0.26, R(90), 0.8, w=0.05, seg=6, x=s * (GPX + 0.62))
    anchor_about(a, BOX["garage"])
    cols = V.Cols()
    for s in (-1, 1):
        cols.add(f"Door{'R' if s > 0 else 'L'}", (min(s * 9.3, s * 9.7), 4.4, 0.0), (max(s * 9.3, s * 9.7), 12.0, 10.9))
    return dict(cols=cols, markers={}, attrs={"OverlayOf": '"MET_Building_GroomerGarage_A"', "WoodTint": f'"{BURNT}"'},
                groups_doc=[
                    "Habillage du garage **versions 2 et 3** (`MET_Building_GroomerGarage_A_Look2` et `MET_Building_GroomerGarage_A` "
                    "ont la même boîte 20 × 20 × 28) : 2 portes de grange **à chevrons** rangées ouvertes contre les côtés, à "
                    "l'extérieur (rail, chariots, consoles), pentures à volute et poignées de fer forgé ; 2 lanternes de fer "
                    "forgé aux poteaux arrière (groupe `Lanterns`, Neon #FFB65C, aucune PointLight).",
                    f"**Bois brûlé** : règle de palette du style (comme les chalets, §51.4) : `tint` #{BURNT} sur toutes les "
                    "pièces `WoodDark` du garage **et** de l'habillage (attribut `WoodTint`) ; le bandeau rouge reste rouge.",
                    "Côtés et façade restent ouverts (règle du garage : aucun avatar coincé) : les portes sont à l'extérieur des "
                    "poteaux (x de 9,3 à 9,85 sur 10), entre y 4,4 et 12 ; Parts de collision `DoorL`, `DoorR`."])


# =========================================================================================================
# 4. Chapka (HatFur) : accessoire rigide, tete R15 de 1,2 stud, meme repere que MET_Acc_BeaniePompom
def revolve(a, key, prof, a0, a1, seg, closed_ring=True, noise=0.0, seed=0, smooth=True):
    """Profil (r, z) ferme tourne de a0 a a1 (degres) autour de Z ; noise : bosses radiales (fourrure)."""
    import random as _r
    rnd = _r.Random(seed)
    b = a.bm(key)
    full = abs(a1 - a0) >= 359.9
    n = seg if full else seg + 1
    rings = []
    for i in range(n):
        t = R(a0 + (a1 - a0) * i / seg)
        ring = []
        for j, (r, z) in enumerate(prof):
            rr = r + (rnd.uniform(-noise, noise) if noise and j not in (0, len(prof) - 1) else 0.0)
            ring.append(b.verts.new((rr * math.cos(t), rr * math.sin(t), z)))
        rings.append(ring)
    m = len(prof)
    for i in range(seg):
        A, B = rings[i], rings[(i + 1) % n]
        for j in range(m if closed_ring else m - 1):
            jn = (j + 1) % m
            f = b.faces.new((A[j], B[j], B[jn], A[jn]))
            f.smooth = smooth
    if not full:
        for ring in (rings[0], rings[-1]):
            f = b.faces.new(ring)
            f.smooth = smooth


def b_hat_fur(a):
    # calotte de cuir bombee (0,55 = sommet de la tete, repere HatAttachment)
    crown = [(0.0, 1.12), (0.30, 1.10), (0.52, 1.02), (0.64, 0.86), (0.69, 0.62), (0.69, 0.40), (0.62, 0.40), (0.0, 0.52)]
    revolve(a, "LeatherDark", crown, 0, 360, 18)
    # revers de fourrure tout autour (epais, bord bossele)
    cuff = [(0.66, 0.0), (0.78, -0.02), (0.84, 0.14), (0.82, 0.38), (0.68, 0.46)]
    revolve(a, "FurHat", cuff, 0, 360, 20, noise=0.025, seed=3)
    # rabat avant releve (+Y = avant) et 2 rabats lateraux releves, noues sur le dessus
    # 4 rabats jointifs (aucun jour) : avant et arriere releves, cotes (oreillettes) plus hauts, noues sur le dessus
    front = [(0.70, 0.36), (0.82, 0.38), (0.80, 0.80), (0.70, 0.78)]
    revolve(a, "FurHat", front, 50, 130, 6, noise=0.02, seed=5)
    back = [(0.70, 0.36), (0.82, 0.38), (0.79, 0.70), (0.69, 0.68)]
    revolve(a, "FurHat", back, 230, 310, 6, noise=0.02, seed=6)
    for c0 in (-50, 130):
        side = [(0.70, 0.36), (0.83, 0.38), (0.72, 0.92), (0.62, 0.90)]
        revolve(a, "FurHat", side, c0, c0 + 100, 7, noise=0.02, seed=7 + c0)
    # lacet de cuir noue sur le dessus et petit noeud
    for sx in (-1, 1):
        a.beam("LeatherDark", (sx * 0.66, 0.0, 0.92), (sx * 0.30, 0.0, 1.11), 0.05, 0.05)
        a.beam("LeatherDark", (sx * 0.30, 0.0, 1.11), (sx * 0.03, 0.0, 1.14), 0.05, 0.05)
        a.ico("LeatherDark", 1.0, (sx * 0.1, 0.0, 1.16), scale=(0.11, 0.04, 0.06), rot=(0, R(sx * 25), 0), sub=1)
    a.ico("LeatherDark", 0.05, (0, 0, 1.15), sub=1)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"HatAttachment": ((0, 0, 0.55), (0, 1, 0))},
                groups_doc=["Chapka à rabats relevés (catalogue `HatFur`) : revers et rabats en fausse fourrure `FurHat` (bord "
                            "bosselé), calotte de cuir `LeatherDark`, lacet noué sur le dessus. Accessoire rigide : `Handle` = "
                            "`MET_Acc_HatFur_FurHat`, autres pièces soudées ; Attachment `HatAttachment` au repère du même nom "
                            "(même tour de tête que `MET_Acc_BeaniePompom` : rayon intérieur 0,70 stud)."])


# =========================================================================================================
# 5. Panneaux de piste en fer forge (PisteSignIron) : cadre commun aux 4 MET_Sign_Piste_* (assets_p1.piste_sign)
PZ, PY, PH = 1.6 * M, 0.04 * M, 0.28 * M        # centre du panneau (hauteur, profondeur) et demi-cote (studs)


def spiral_xz(a, key, c, y, r0, r1, a0, turns, w=0.07, seg=8):
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + r * math.cos(ang), y, c[1] + r * math.sin(ang))))
    for p, q in zip(pts, pts[1:]):
        a.beam(key, tuple(p), tuple(q), w, w)


def b_sign_iron(a):
    e = PH + 0.08
    bw = 0.11
    for s in (-1, 1):
        a.beam("Iron", (s * e, PY, PZ - e - 0.05), (s * e, PY, PZ + e + 0.05), bw, bw)
    a.beam("Iron", (-e - 0.05, PY, PZ - e), (e + 0.05, PY, PZ - e), bw, bw)
    a.beam("Iron", (-e - 0.05, PY, PZ + e), (e + 0.05, PY, PZ + e), bw, bw)
    for s in (-1, 1):
        # volutes d'angle (bas) et volute laterale
        spiral_xz(a, "Iron", (s * (e + 0.22), PZ - e - 0.02), PY, 0.03, 0.2, R(180 if s > 0 else 0), -0.8 * s, seg=5)
        spiral_xz(a, "Iron", (s * (e + 0.20), PZ + 0.1), PY, 0.03, 0.18, R(180 if s > 0 else 0), 0.8 * s, seg=5)
        spiral_xz(a, "Iron", (s * (e + 0.20), PZ - 0.35), PY, 0.03, 0.16, R(180 if s > 0 else 0), -0.8 * s, seg=5)
        # console en C du poteau au bas du cadre
        spiral_xz(a, "Iron", (s * 0.42, PZ - e - 0.45), PY, 0.05, 0.36, R(90 + 90 * s) if s > 0 else R(0), 0.55 * s, w=0.08,
                  seg=6)
    # bagues du poteau et pied de fonte
    for z in (PZ - e - 0.9, PZ - e - 1.7):
        a.cyl("Iron", 0.19, 0.14, (0, 0, z), seg=8)
    a.cyl("Iron", 0.36, 0.22, (0, 0, 0.0), seg=8, r2=0.24)
    a.cyl("Iron", 0.2, 0.5, (0, 0, 0.22), seg=8, r2=0.15)
    anchor_about(a, BOX["sign"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Sign_Piste_*"'}, groups_doc=[
        "Cadre de fer forgé posé **par-dessus** chacun des 4 panneaux `MET_Sign_Piste_{Green,Blue,Red,Black}` (même panneau, "
        "même poteau ; même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : cadre carré, 6 volutes, 2 consoles "
        "en C sous le panneau, 2 bagues et un pied de fonte. Couleur et symbole de la piste inchangés (lisibilité daltonisme)."])


SPECS = []
ROLE = {}


def add(name, fn, budget, role, args=(), folder="Catalog"):
    SPECS.append(dict(name=name, builder=fn, folder=folder, budget=budget, file=name.replace("MET_", "").lower(), short=name,
                      args=args))
    ROLE[name] = role


add("MET_Decor_Deckchair_Plaid", b_deckchair, 1200, "`DeckchairPlaid` (Épique, Decor) : transat sculpté au plaid")
add("MET_Facade_CafeAlpine_L1", b_cafe_alpine, 1600, "`CafeAlpine` (Épique, Facade) : café niv. 2 (base `Cafe_L1`)", args=("L1",))
add("MET_Facade_CafeAlpine_L2", b_cafe_alpine, 1600, "`CafeAlpine` (Épique, Facade) : café niv. 3 (base `Cafe_L2`)", args=("L2",))
add("MET_Facade_GroomerHangar", b_groomer_hangar, 2000, "`GroomerHangar` (Épique, Facade) : garage en bois brûlé")
add("MET_Acc_HatFur", b_hat_fur, 800, "`HatFur` (Épique, Outfit) : chapka")
add("MET_Sign_PisteIron_Frame", b_sign_iron, 700, "`PisteSignIron` (Épique, Sign) : cadre de fer forgé des panneaux de piste")


# =========================================================================================================
def tint_wooddark(objs, hexc):
    for o in objs:
        if o.name.split(".")[0].rsplit("_", 1)[-1] == "WoodDark":
            o.data = o.data.copy()
            o.data.materials[0] = V.simple_mat("M_Burnt", hexc, 0.85)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "ce_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(t, 3, os.path.join(mdir, "catalog_epic_sheet.png"))
    print("SHEET catalog_epic_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles, junk = [], []

    def show(objs):
        for o in objs:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    # transat : base a gauche, Epique a droite
    base = S.import_fbx_piece(root, BASES["deck"], prev)
    for o in base:
        o.location.x -= 3.2 * U
    show(by["MET_Decor_Deckchair_Plaid"])
    tiles.append(C.shot(sc, (-4.6, -2.4, 0.0), (1.3, 2.4, 3.0), os.path.join(mdir, "ce_ctx_deck.png"), res=(700, 560),
                        samples=32, direction=(0.9, 1.0, 0.7), lens=45, zoom=1.05, label="Transat (base) · DeckchairPlaid"))
    junk += base
    for o in base + by["MET_Decor_Deckchair_Plaid"]:
        o.hide_render = True
    # cafes L1 et L2 + habillages
    for lvl in ("L1", "L2"):
        base = S.import_fbx_piece(root, BASES["cafe_" + lvl.lower()], prev)
        show(by[f"MET_Facade_CafeAlpine_{lvl}"])
        (mn, mx) = BOX["cafe_" + lvl.lower()]
        tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, f"ce_ctx_cafe_{lvl}.png"), res=(700, 560), samples=32,
                            direction=(1.0, 0.75, 0.45), lens=40, zoom=1.05, label=f"CafeAlpine sur Cafe_{lvl}"))
        junk += base
        for o in base + by[f"MET_Facade_CafeAlpine_{lvl}"]:
            o.hide_render = True
    # garage version 3 + habillage, bois brule
    base = S.import_fbx_piece(root, BASES["garage"], prev)
    tint_wooddark(base, BURNT)
    ov = [o for o in by["MET_Facade_GroomerHangar"]]
    tint_wooddark(ov, BURNT)
    show(ov)
    (mn, mx) = BOX["garage"]
    tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, "ce_ctx_garage.png"), res=(700, 560), samples=32,
                        direction=(1.0, 0.9, 0.5), lens=40, zoom=1.0, label="GroomerHangar sur le garage v3 (bois brûlé)"))
    junk += base
    for o in base + ov:
        o.hide_render = True
    # 4 panneaux de piste + cadre
    signs = []
    for i, col in enumerate(("green", "blue", "red", "black")):
        objs = S.import_fbx_piece(root, f"assets/models/signage/sign_piste_{col}.fbx", prev)
        for o in objs:
            o.location.x += (i * 4.0 - 6.0) * U
        signs += objs
        signs += S.place_copy(by["MET_Sign_PisteIron_Frame"], prev, (i * 4.0 - 6.0, 0, 0), 0.0)
    tiles.append(C.shot(sc, (-8.0, -0.6, 0.0), (8.0, 0.6, 7.0), os.path.join(mdir, "ce_ctx_signs.png"), res=(700, 560),
                        samples=32, direction=(0.25, 1.0, 0.15), lens=45, zoom=1.05, label="PisteSignIron sur les 4 panneaux"))
    junk += signs
    for o in signs:
        o.hide_render = True
    # chapka sur une tete d'avatar (cube de 1,2) + skis carbone
    # tete posee sur le sol (1,2 stud) ; la chapka au repere HatAttachment = sommet de la tete
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.6 * U, depth=1.2 * U, location=(0, 0, 0.6 * U))
    head = bpy.context.active_object
    head.name = "RefHead"
    for c in head.users_collection:
        c.objects.unlink(head)
    prev.objects.link(head)
    head.data.materials.append(V.simple_mat("M_RefHead", "E8C9A6", 0.6))
    hat = S.place_copy(by["MET_Acc_HatFur"], prev, (0.0, 0.0, 1.2 - 0.55), 0.0)
    tiles.append(C.shot(sc, (-1.1, -1.1, 0.0), (1.1, 1.1, 1.9), os.path.join(mdir, "ce_ctx_hat.png"), res=(700, 560),
                        samples=32, direction=(0.8, 1.0, 0.35), lens=50, zoom=1.0, label="HatFur (tête de 1,2 stud)"))
    head.hide_render = True
    junk.append(head)
    junk += hat
    for o in hat:
        o.hide_render = True
    skis = S.import_fbx_piece(root, BASES["skis"], prev)
    m = T.image_mat("M_top_carbon", TEXS["SkisCarbon"][0], rough=0.3)
    for o in skis:
        o.data = o.data.copy()
        o.hide_render = o.name.split(".")[0].endswith("_Anchor") or "_Stripe_" in o.name
        if T.key_of(o) == "SkiTop":
            o.data.materials[0] = m
    tiles.append(C.shot(sc, (-1.0, -2.7, 0.0), (1.0, 2.7, 0.7), os.path.join(mdir, "ce_ctx_skis.png"), res=(700, 560),
                        samples=32, direction=(0.55, -0.6, 0.9), lens=50, zoom=1.0, label="SkisCarbon"))
    junk += skis
    S.save_grid(tiles, 3, os.path.join(mdir, "catalog_epic_contexte.png"))
    print("SHEET catalog_epic_contexte.png", flush=True)
    # planche des 2 images de particules (sur fond nuit)
    pimg = []
    for fid in ("PartyLanterns", "TrailGoldDust"):
        px = S.load_rgba(TEXS[fid][0])
        bg = np.zeros_like(px)
        bg[..., :3] = T.hexf("1B2A4E")
        a_ = px[..., 3:4]
        out = bg.copy()
        out[..., :3] = px[..., :3] * a_ + bg[..., :3] * (1 - a_)
        out[..., 3] = 1.0
        big = np.kron(out, np.ones((3, 3, 1), np.float32))
        p = os.path.join(mdir, f"ce_fx_{fid}.png")
        img = bpy.data.images.new(fid, big.shape[1], big.shape[0], alpha=False)
        img.colorspace_settings.name = "Non-Color"
        img.pixels[:] = big.ravel()
        img.filepath_raw = p
        img.file_format = "PNG"
        img.save()
        bpy.data.images.remove(img)
        pimg.append(p)
    S.save_grid(pimg, 2, os.path.join(mdir, "catalog_epic_particules.png"))
    print("SHEET catalog_epic_particules.png", flush=True)
    for o in junk + ref:
        try:
            bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/catalog_epic_sheet.png", f"assets/models/{CAT}/catalog_epic_contexte.png",
            f"assets/models/{CAT}/catalog_epic_particules.png"]


def sections(models):
    rows = ["| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    boxes = ["Boîtes des bases relues dans les FBX du dépôt (studs Blender, X × Y × hauteur) ; chaque habillage a la même hauteur "
             "et le même centre en plan :", "", "| Base | Boîte |", "|---|---|"]
    for k in ("cafe_l1", "cafe_l2", "garage", "garage2", "sign"):
        (a_, b_) = BOX[k]
        boxes.append(f"| `{BASES[k]}` | {V.frv(a_)} → {V.frv(b_)} |")
    imgs = ["Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :", "",
            "| Objet | Image | Usage |", "|---|---|---|"]
    for fid, (p, d) in TEXS.items():
        imgs.append(f"| `{fid}` | `{os.path.relpath(p, root).replace(os.sep, '/')}` | {d} |")
    fx = ["Réglages proposés (Lead ; **mêmes taux et durées que l'effet gratuit**, budget PS5) :", "",
          "- `PartyLanterns` (base `PartyFire`) : `Texture` = lanterne de papier, `Color` blanc (couleurs dans l'image), "
          "`LightEmission` 0,6, `Size` 1,2 → 1,5, `Speed` 3 à 5 vers le haut, `Acceleration` (0 ; 1 ; 0), `Drag` 0,4, "
          "`Lifetime` 6 à 8 s, `Rotation` −10 à 10, `RotSpeed` −15 à 15 (léger balancement), `Transparency` 0 → 1 en fin de vie.",
          "- `TrailGoldDust` (base `SkiTrail`) : `Texture` = paillettes d'or, `Color` blanc, `LightEmission` 0,8, `Size` 0,4 → 0, "
          "`Lifetime` 0,6 à 1 s, `Speed` 0,5 à 1,5, `SpreadAngle` (25 ; 25), `Transparency` 0,1 → 1.",
          "- `SkisCarbon` : image du dessus sur `MET_Skis_Emile_SkiTop` (comme les autres skis), bande `Stripe` cachée."]
    cloth = ["`CoatPisteur` (veste orange à bandes réfléchissantes, sans croix) : **vêtement classique** (Shirt + Pants) sur le "
             "gabarit officiel de Roblox, toujours pas fourni (même demande que `JacketNight` et `SweaterNordic` au lot Rare). "
             "Le brassard prévu au catalogue n'a de sens qu'avec la veste : pas produit seul."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Bases des habillages", boxes), ("Images", imgs),
            ("Effets de particules", fx), ("Vêtement (non produit)", cloth)]


INTRO = ["Suite du catalogue (agent Art permanent, DEC-088) : les **9 objets Épiques** de la proposition "
         "`docs/reports/art-catalogue-cosmetiques-2026-12-09.md` (ids non gelés). Épique = **fer forgé et sculpture** "
         "(§47.3) : 6 nouveaux modèles (1 objet complet, 4 habillages posés sur leur base, 1 accessoire), 3 images, "
         "1 vêtement en attente du gabarit officiel.",
         "Planches : `catalog_epic_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs), `catalog_epic_contexte.png` "
         "(transat de base et Épique côte à côte, habillages posés sur les cafés L1 et L2, le garage v3 en bois brûlé, "
         "les 4 panneaux de piste, la chapka sur une tête R15, les skis carbone) et `catalog_epic_particules.png` (les 2 "
         "images de particules sur fond de nuit)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).",
          "Pose par le code (Lead) : chaque habillage au pivot de sa base (`PivotTo(base:GetPivot())`) ; le café a 2 habillages "
          "(un par version du café) ; le garage, un seul pour les versions 2 et 3, plus la règle « bois brûlé » ; le cadre des "
          "panneaux est le même pour les 4 couleurs.",
          f"Garage : la teinte « bois brûlé » #{BURNT} n'est qu'un rendu Blender (multiplication) : à vérifier dans Studio "
          "sur la `SurfaceAppearance` `wood_plank_wall`.",
          "Version 1 des bâtiments (blocs) : pas d'habillage (le style s'applique à partir de la version 2).",
          "`CoatPisteur` : non produit (voir « Vêtement »)."]

if MAIN:  # importable sans effet (model_catalog_prestige_v2.py, model_catalog_mythic.py)
    models = V.run_pipeline(root, "model_catalog_epic.py", "catalog_epic", "Catalogue : objets Épiques", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="catalogue, objets Épiques", category=CAT, fiche_prefix="import", finish_prefix="finish")
    print(f"EPIC_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
    d = dict(title="Catalogue : objets Épiques", script="model_catalog_epic.py", blend=f"assets/blender/{CAT}/catalog_epic.blend",
             models=models, renders=([f"assets/models/{CAT}/catalog_epic_sheet.png", f"assets/models/{CAT}/catalog_epic_contexte.png",
                                      f"assets/models/{CAT}/catalog_epic_particules.png"] if DO_RENDER else []),
             finish="finish_catalog_epic_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-catalog-epic-{V.TODAY}.md"), d)
    print("FICHE_DONE", flush=True)
