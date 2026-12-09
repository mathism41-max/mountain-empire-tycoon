# model_catalog_rare.py : OBJETS « RARE » DU CATALOGUE (catalogue propose par l'Art, DEC-087, DEC-091 ; §47.3 : Rare = un
# accessoire en plus, aucune lumiere en plus sauf l'objet « guirlande » lui-meme).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_catalog_rare.py -- <racine> [--no-render]
# Produit : assets/blender/catalog/catalog_rare.blend, assets/models/catalog/<piece>.fbx (+ _parts.json),
#   assets/textures/skis/MET_SkiTop_{Glacier,Retro1960}.png (512 x 128), assets/textures/fx/MET_FX_Snowflake6.png (128),
#   planches catalog_rare_sheet.png et catalog_rare_contexte.png, tools/blender/finish_catalog_rare_studio.luau,
#   docs/reports/import-catalog-rare-<date>.md
#
# Source : docs/reports/art-catalogue-cosmetiques-2026-12-09.md (12 Rare, ids non geles). Nouveaux ici :
#  - InnFlowerBox : rideaux d'auberge MET_Facade_Curtains_A (les jardinieres de houx = MET_KitStreet_Planter_Long, lot F) ;
#  - LightsIcicle : module de guirlande a glacons lumineux MET_Decor_Garland_Icicle (8 studs, bout a bout) ;
#  - ArchGarland : guirlande de sapin et rubans MET_Decor_ArchGarland, au pivot de MET_Landmark_WelcomeArch_A ;
#  - SkisRetro1960 : lanieres de cuir et butees MET_Skis_Retro_Kit (au pivot de MET_Skis_Emile) + image du dessus ;
#  - SkisGlacier : image du dessus ; TrailFlakes : image de particule (flocon a 6 branches).
# Reemplois (aucun modele) : BenchCastIron, LampDouble, RentalCarved, GateBanners. Hors Blender : JacketNight,
# SweaterNordic (vetements classiques Shirt / Pants, gabarit officiel Roblox, voir la fiche).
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
CAT = "catalog"
SKIDIR = os.path.join(root, "assets", "textures", "skis")
FXDIR = os.path.join(root, "assets", "textures", "fx")

KEYS = {
    "Curtain": ("8E2A2A", "Fabric", 0.95, 0.0, False, "velours des rideaux (rouge auberge ; couleur posee par le code)"),
    "IceLight": ("BFE6FF", "Neon", 0.30, 0.0, False, "glacons lumineux bleu pale (guirlande LightsIcicle)"),
    "Leather": ("6B4226", "Leather", 0.70, 0.0, False, "cuir des lanieres (reprise des skis d'Emile)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
    "Rope": ("9C8560", "Fabric", 0.95, 0.0, False, "embrasses des rideaux (reprise V1-0)"),
}
S.register_keys(KEYS)
# `Leather` existe deja dans met_kit.PALETTE (#3B2A20, cuir sombre des tenues P7) : register_keys ne l'ecrase pas, donc la
# fiche affichait #3B2A20 alors que la finition (EXTRA) pose #6B4226. Choix de l'Art (2026-12-09) : cuir fauve #6B4226 pour
# les lanieres des skis de 1960 (couleur deja dans Studio) ; on aligne la palette de CE script sur la finition.
K.PALETTE["Leather"] = KEYS["Leather"]


# =========================================================================================================
# Images
def save(arr, d, name):
    p = os.path.join(d, name)
    w, h = T.save_png(arr, p)
    print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return p


TW, TH = 512, 128


def tex_wood(base, dark, light, seed):
    """Meme recette que model_skis_emile.tex_wood (fil le long du ski, chants et bouts plus sombres)."""
    rng = np.random.default_rng(seed)
    X, Y = T.grid(TW, TH)
    c = T.canvas(TW, TH, base)
    warp = T.value_noise(TW, TH, 6, 3, rng, octaves=3)
    fine = T.value_noise(TW, TH, 64, 24, rng, octaves=2)
    v = Y / TH
    grain = np.sin((v * 9.0 + warp * 2.4) * 2 * math.pi)
    T.blend(c, np.clip(grain, 0, 1) ** 3 * 0.55, dark)
    T.blend(c, np.clip(-grain, 0, 1) ** 4 * 0.35, light)
    T.blend(c, (fine - 0.5) * 0.6, dark, 0.35)
    edge = np.clip(1 - np.minimum(v, 1 - v) / 0.08, 0, 1)
    T.blend(c, edge * 0.35, dark)
    u = X / TW
    ends = np.clip(1 - np.minimum(u, 1 - u) / 0.04, 0, 1)
    T.blend(c, ends * 0.4, dark)
    return c, X, Y


def tex_glacier():
    """SkisGlacier : degrade bleu profond (talon) -> blanc glace (spatule), givre et fines facettes de glace."""
    rng = np.random.default_rng(41)
    X, Y = T.grid(TW, TH)
    u, v = X / TW, Y / TH
    deep, ice = np.array(T.hexf("1F4F86")), np.array(T.hexf("DCEFFA"))
    t = np.clip((u - 0.05) / 0.9, 0, 1) ** 1.3
    c = deep[None, None, :] * (1 - t[..., None]) + ice[None, None, :] * t[..., None]
    c = c.astype(np.float32)
    n = T.value_noise(TW, TH, 40, 10, rng, octaves=3)
    T.blend(c, np.clip(n - 0.55, 0, 1) * 1.6, "FFFFFF", 0.55)                       # givre
    for k in range(14):                                                               # facettes (traits fins obliques)
        x0 = rng.uniform(0, TW)
        T.stroke(c, X, Y, [(x0, 0), (x0 + rng.uniform(40, 90), TH)], 1.2, "EAF6FF", 0.35)
    for vy in (10, 118):
        T.stroke(c, X, Y, [(0, vy), (TW, vy)], 2.5, "F4F7FB", 0.9)
    edge = np.clip(1 - np.minimum(v, 1 - v) / 0.06, 0, 1)
    T.blend(c, edge * 0.25, "12304F")
    return c


def tex_retro():
    """SkisRetro1960 : noyer verni, 2 filets creme, pastille rouge pres de la spatule (sans texte ni marque)."""
    c, X, Y = tex_wood("7A4A2A", "4A2A16", "9C6B42", 60)
    for vy in (30, 98):
        T.stroke(c, X, Y, [(20, vy), (492, vy)], 2.2, "E6DCC3", 0.95)
    T.disc(c, X, Y, 430, 64, 14, "B8322C")
    T.ring(c, X, Y, 430, 64, 18, 2.0, "E6DCC3")
    return c


def fx_snowflake6(w=128):
    X, Y = T.grid(w, w)
    c = T.canvas(w, w, "000000")
    T.snowflake(c, X, Y, w / 2, w / 2, w * 0.42, w * 0.045, "FFFFFF", rot=math.pi / 2)
    T.disc(c, X, Y, w / 2, w / 2, w * 0.07, "FFFFFF")
    a = np.clip(c[..., 0] * 1.0, 0, 1)
    r = np.hypot(X - w / 2, Y - w / 2) / (w / 2)
    a = np.clip(a + np.exp(-(r / 0.35) ** 2) * 0.25, 0, 1)                           # leger halo
    col = np.ones((w, w, 3), np.float32)
    return np.concatenate([col, a[..., None]], axis=2)


TEXS = {"SkisGlacier": (save(tex_glacier(), SKIDIR, "MET_SkiTop_Glacier.png"), "dessus des skis (512 × 128), bande `Stripe` cachée"),
        "SkisRetro1960": (save(tex_retro(), SKIDIR, "MET_SkiTop_Retro1960.png"),
                          "dessus des skis (512 × 128), bande cachée, + `MET_Skis_Retro_Kit`"),
        "TrailFlakes": (save(fx_snowflake6(), FXDIR, "MET_FX_Snowflake6.png"),
                        "flocon à 6 branches (128 × 128, blanc transparent) : `ParticleEmitter.Texture`")} if MAIN else {}


# =========================================================================================================
# 1. Rideaux d'auberge (InnFlowerBox)
WIN_W, WIN_H = 3.2, 4.4     # ouverture visee (fenetre du kit village) ; le code met a l'echelle pour une autre fenetre


def curtain_panel(a, s, rows=6, cols=5):
    """Rideau plisse (dalle fermee de 0,06) : haut sur toute la demi-largeur, serre par l'embrasse a z = 1,7, evase en bas.
    s = -1 (gauche) ou +1 (droite) ; derriere la vitre (y < 0)."""
    b = a.bm("Curtain")
    xo = s * (WIN_W / 2 + 0.35)
    zs = [0.15 + i * (WIN_H + 0.25 - 0.15) / (rows - 1) for i in range(rows)]

    def inner(z):
        if z >= 1.7:
            t = (z - 1.7) / (WIN_H + 0.25 - 1.7)
            return s * (0.05 + (1 - t) * 0.95 + 0.0)    # en haut : presque au milieu ; vers l'embrasse : vers le cote
        return s * (0.85 - (1.7 - z) * 0.18)
    grid_f, grid_b = [], []
    for z in zs:
        xi = inner(z)
        rf, rb = [], []
        for j in range(cols):
            t = j / (cols - 1)
            x = xi + (xo - xi) * t
            amp = 0.16 if z > 1.7 else 0.09
            y = -0.32 + amp * math.sin(t * math.pi * (cols - 1) / 1.0)
            rf.append(b.verts.new((x, y, z)))
            rb.append(b.verts.new((x, y - 0.06, z)))
        grid_f.append(rf)
        grid_b.append(rb)
    for i in range(rows - 1):
        for j in range(cols - 1):
            f = (grid_f[i][j], grid_f[i][j + 1], grid_f[i + 1][j + 1], grid_f[i + 1][j])
            bk = (grid_b[i][j], grid_b[i + 1][j], grid_b[i + 1][j + 1], grid_b[i][j + 1])
            b.faces.new(f if s > 0 else tuple(reversed(f)))
            b.faces.new(bk if s > 0 else tuple(reversed(bk)))
    for i in range(rows - 1):              # chants interieur et exterieur
        for j in (0, cols - 1):
            q = (grid_f[i][j], grid_f[i + 1][j], grid_b[i + 1][j], grid_b[i][j])
            b.faces.new(q if (j == 0) == (s > 0) else tuple(reversed(q)))
    for i, rev in ((0, True), (rows - 1, False)):
        for j in range(cols - 1):
            q = (grid_f[i][j], grid_b[i][j], grid_b[i][j + 1], grid_f[i][j + 1])
            b.faces.new(q if rev == (s > 0) else tuple(reversed(q)))
    b.normal_update()
    bmesh_recalc(b)
    # embrasse de corde et patere de laiton
    x = s * (WIN_W / 2 + 0.05)
    a.box("Rope", (0.12, 0.42, 0.12), (x, -0.3, 1.7), rot=(0, 0, 0))
    a.uvsphere("Brass", 0.13, (s * (WIN_W / 2 + 0.45), -0.12, 1.7), seg=6, rings=4)


def bmesh_recalc(b):
    import bmesh
    bmesh.ops.recalc_face_normals(b, faces=list(b.faces))


def b_curtains(a):
    for s in (-1, 1):
        curtain_panel(a, s)
    zt = WIN_H + 0.45
    a.cyl("Brass", 0.06, WIN_W + 1.3, (-(WIN_W + 1.3) / 2, -0.3, zt), rot=(0, R(90), 0), seg=8)
    for s in (-1, 1):
        a.uvsphere("Brass", 0.12, (s * (WIN_W / 2 + 0.67), -0.3, zt), seg=6, rings=4)
    # cantonniere plissee (lambrequin) : bande festonnee
    n = 6
    for i in range(n):
        x0 = -WIN_W / 2 - 0.3 + i * (WIN_W + 0.6) / n
        a.prism("Curtain", [(0, 0), (0.25, -0.38), ((WIN_W + 0.6) / n - 0.25, -0.38), ((WIN_W + 0.6) / n, 0),
                            ((WIN_W + 0.6) / n, 0.5), (0, 0.5)], 0.08, (x0, -0.12, zt - 0.1), rot=(R(90), 0, 0))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"WindowBottom": ((0, 0, 0), (0, 1, 0))}, groups_doc=[
        f"Pour une ouverture de {V.fr(WIN_W)} × {V.fr(WIN_H)} studs (fenêtre du kit village) : pivot au milieu du bas de la "
        "fenêtre, dans le plan de la vitre ; les rideaux sont **derrière** la vitre (vers +Z Roblox, côté intérieur). Pour une "
        "autre fenêtre, `Model:ScaleTo` par le code.",
        "`Curtain` : velours rouge auberge #8E2A2A (couleur posée par le code) ; embrasses `Rope`, tringle et pommeaux `Brass`."])


# =========================================================================================================
# 2. Guirlande a glacons lumineux (LightsIcicle) : module de 8 studs, crochets aux deux bouts
SPAN, HOOK_Z, SAG = 8.0, 2.6, 0.7


def b_garland_icicle(a):
    n = 8
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((-SPAN / 2 + SPAN * t, 0.0, HOOK_Z - SAG * 4 * t * (1 - t))))
    for p, q in zip(pts, pts[1:]):
        a.beam("Iron", tuple(p), tuple(q), 0.06, 0.06)
    a.group = "Lights"
    k = 0
    for i in range(1, n):
        for f in (0.0, 0.5) if i < n - 1 else (0.0,):
            p = pts[i].lerp(pts[i + 1], f)
            L = (0.55, 1.05, 0.8)[k % 3]
            a.cone("IceLight", 0.13, L, (p.x, p.y, p.z - 0.12), rot=(R(180), 0, 0), seg=6, smooth=True)
            k += 1
    a.group = None
    for i in range(1, n):
        p = pts[i]
        a.cyl("Iron", 0.07, 0.14, (p.x, p.y, p.z - 0.14), seg=6)
    for s in (-1, 1):
        a.cyl("Iron", 0.12, 0.08, (s * SPAN / 2, 0.0, HOOK_Z - 0.04), seg=8)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Hook_L": ((-SPAN / 2, 0, HOOK_Z), None), "Hook_R": ((SPAN / 2, 0, HOOK_Z), None)},
                groups_doc=[f"Module de {V.fr(SPAN)} studs entre `Hook_L` et `Hook_R` : le code les pose bout à bout sous les "
                            "débords (mêmes points d'accroche que `LightsWarm`). `Lights_IceLight` : 12 glaçons bleu pâle "
                            "(Neon), **aucune PointLight** (§47.3, budget PS5)."])


# =========================================================================================================
# 3. Arche enguirlandee (ArchGarland) : au pivot de MET_Landmark_WelcomeArch_A (au sol, au centre du passage)
M = 1 / 0.28
BEAM_Z0 = 3.89 * M          # dessous de la poutre
POST_X = 3.45 * M           # axe des poteaux
FACE_Y = 0.21 * M           # face avant de la poutre


def fir_rope(a, pts, r=0.42):
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        rr = r * (1.0 if i % 2 == 0 else 0.82)
        d = Vector(q) - Vector(p)
        rot = d.normalized().to_track_quat("Z", "Y").to_euler()
        a.cyl("Fir", rr, d.length * 1.08, tuple(Vector(p) - d * 0.04), rot=tuple(rot), seg=6, r2=rr * 0.85, caps=False,
              smooth=False)


def swag(x0, x1, y, z, sag, n=6):
    return [(x0 + (x1 - x0) * i / n, y, z - sag * 4 * (i / n) * (1 - i / n)) for i in range(n + 1)]


def ribbon_bow(a, c, face):
    c = Vector(c)
    n = Vector((0, face, 0))
    for k in (-1, 1):
        a.ico("Red", 1.0, tuple(c + Vector((k * 0.42, 0, 0.12)) + n * 0.05), scale=(0.42, 0.14, 0.3), rot=(0, R(-k * 18), 0), sub=1)
        a.beam("Red", tuple(c + Vector((k * 0.1, 0, 0))), tuple(c + Vector((k * 0.34, 0, -1.1)) + n * 0.06), 0.2, 0.05)
    a.ico("Red", 0.18, tuple(c + n * 0.1), sub=1)


def b_arch_garland(a):
    zt = BEAM_Z0 - 0.1
    xs = (-POST_X, -POST_X / 3, POST_X / 3, POST_X)
    for face in (-1, 1):
        y = face * (FACE_Y + 0.45)
        for x0, x1 in zip(xs, xs[1:]):
            fir_rope(a, swag(x0, x1, y, zt, 1.3))
        for x in xs:
            ribbon_bow(a, (x, y + face * 0.35, zt + 0.1), face)
    # spirale autour des poteaux (de la poutre aux piliers de pierre)
    for s in (-1, 1):
        pts = []
        for i in range(11):
            t = i / 10
            ang = t * 2.2 * 2 * math.pi
            pts.append((s * POST_X + 1.0 * math.cos(ang), 1.0 * math.sin(ang), BEAM_Z0 - 0.4 - t * (BEAM_Z0 - 8.6)))
        fir_rope(a, pts, r=0.36)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "Se pose **au même CFrame** que `MET_Landmark_WelcomeArch_A` (pivot au sol au centre du passage) : 3 festons de sapin "
        "par face sous la poutre, 8 nœuds de ruban rouge, une spirale de sapin sur chaque poteau ; passage libre gardé "
        "(festons au-dessus des lanternes, 11,8 studs sous les lanternes inchangés).",
        "Aucune collision, aucune lumière en plus (§47.3)."])


# =========================================================================================================
# 4. Kit des skis de 1960 (SkisRetro1960) : au pivot de MET_Skis_Emile
GAP = 0.90
SKI_BOX = ((-0.65, -2.61, 0.0), (0.65, 2.61, 0.64))   # boite de MET_Skis_Emile (FBX relu : 1,30 x 0,64 x 5,22)


def b_retro_kit(a):
    for x in (-GAP / 2, GAP / 2):
        top = 0.14
        # longues lanieres de cuir : anneau de cheville et deux brins croises vers la butee et le talon
        ring = [Vector((x + 0.17 * math.cos(2 * math.pi * k / 8), 0.17 * math.sin(2 * math.pi * k / 8) - 0.02, 0.44))
                for k in range(8)]
        for k in range(8):
            a.beam("Leather", tuple(ring[k]), tuple(ring[(k + 1) % 8]), 0.04, 0.08)
        for s in (-1, 1):
            a.beam("Leather", (x + s * 0.17, 0.46, top + 0.15), tuple(ring[2 if s > 0 else 6] + Vector((0, 0, 0))), 0.06, 0.03)
            a.beam("Leather", (x + s * 0.17, -0.4, top + 0.1), tuple(ring[0 if s > 0 else 4]), 0.06, 0.03)
        a.bx("Brass", (x - 0.06, 0.15, 0.41), (x + 0.06, 0.19, 0.48))                        # boucle
        a.bx("Brass", (x - 0.17, 0.62, top), (x + 0.17, 0.68, top + 0.12))                    # butee avant laiton
    V.anchor(a, *SKI_BOX)
    return dict(cols=V.Cols(), markers={}, groups_doc=[
        "Se pose **au même CFrame** que `MET_Skis_Emile` (même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05` "
        "comme les skis) : longues lanières de cuir croisées, boucles et butées de laiton. Avec l'image "
        "`MET_SkiTop_Retro1960.png` et la bande `Stripe` cachée.",
        "La spatule plus haute de la proposition n'est pas modélisée (elle changerait le modèle commun des skis) : l'allure "
        "« 1960 » tient au noyer verni, aux filets crème et aux lanières."])


SPECS = []
ROLE = {}


def add(name, fn, budget, role):
    SPECS.append(dict(name=name, builder=fn, folder="Catalog", budget=budget, file=name.replace("MET_", "").lower(), short=name))
    ROLE[name] = role


add("MET_Facade_Curtains_A", b_curtains, 700, "`InnFlowerBox` (Rare, Facade) : rideaux d'auberge")
add("MET_Decor_Garland_Icicle", b_garland_icicle, 600, "`LightsIcicle` (Rare, Lights) : module de guirlande à glaçons")
add("MET_Decor_ArchGarland", b_arch_garland, 1400, "`ArchGarland` (Rare, Landmark) : guirlande de l'arche")
add("MET_Skis_Retro_Kit", b_retro_kit, 500, "`SkisRetro1960` (Rare, Skis) : lanières et butées")


# =========================================================================================================
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if T.key_of(o) == "IceLight":
                o.data.materials[0] = V.simple_mat("M_IceLight_glow", "BFE6FF", 0.3, emit=2.5)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "cr_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(t, 4, os.path.join(mdir, "catalog_rare_sheet.png"))
    print("SHEET catalog_rare_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles = []
    # arche + guirlande
    arch = S.import_fbx_piece(root, "assets/models/landmarks/welcome_arch.fbx", prev)
    for o in arch:
        o.hide_render = o.name.split(".")[0].endswith("_Anchor")
    for o in by["MET_Decor_ArchGarland"]:
        o.hide_render = o.name.endswith("_Anchor")
    ppl = V.person(prev, 3.0, 3.0)
    tiles.append(C.shot(sc, (-16.0, -3.0, 0.0), (16.0, 3.0, 22.5), os.path.join(mdir, "cr_ctx_arch.png"), res=(700, 560),
                               samples=32, direction=(0.35, -1.0, 0.25), lens=40, zoom=1.05, label="ArchGarland (arche d'accueil)"))
    for o in arch + ppl + by["MET_Decor_ArchGarland"]:
        o.hide_render = True
    # skis + kit, image Retro1960 ; skis Glacier a cote
    skis = S.import_fbx_piece(root, "assets/models/skis/skis_emile.fbx", prev)
    skis2 = S.place_copy(skis, prev, (2.2, 0, 0), 0.0)
    for grp, img in ((skis, TEXS["SkisRetro1960"][0]), (skis2, TEXS["SkisGlacier"][0])):
        m = T.image_mat(f"M_top_{os.path.basename(img)}", img, rough=0.35)
        for o in grp:
            o.data = o.data.copy()
            k = T.key_of(o)
            o.hide_render = o.name.split(".")[0].endswith("_Anchor") or "_Stripe_" in o.name
            if k == "SkiTop":
                o.data.materials[0] = m
    for o in by["MET_Skis_Retro_Kit"]:
        o.hide_render = o.name.endswith("_Anchor")
    tiles.append(C.shot(sc, (-1.0, -2.7, 0.0), (3.2, 2.7, 0.7), os.path.join(mdir, "cr_ctx_skis.png"), res=(700, 560),
                               samples=32, direction=(0.55, -0.6, 0.9), lens=50, zoom=1.0,
                               label="SkisRetro1960 (kit + image) · SkisGlacier"))
    for o in skis + skis2 + by["MET_Skis_Retro_Kit"]:
        o.hide_render = True
    # rideaux derriere une fenetre du kit village (cadre simple pour l'apercu)
    wall = V.ghost_box(prev, "WallPrev", (-4.0, 0.0, -1.5), (4.0, 0.6, 6.4), V.simple_mat("M_WallPrev", "6B4528", 0.9))
    hole_l = V.ghost_box(prev, "Glass", (-1.6, 0.25, 0.0), (1.6, 0.3, 4.4), V.simple_mat("M_GlassPrev", "FFB65C", 0.2, emit=1.2))
    wall.hide_render = True
    frame = []
    for mn, mx in (((-4.0, 0.0, -1.5), (-1.6, 0.6, 6.4)), ((1.6, 0.0, -1.5), (4.0, 0.6, 6.4)),
                   ((-1.6, 0.0, -1.5), (1.6, 0.6, 0.0)), ((-1.6, 0.0, 4.4), (1.6, 0.6, 6.4))):
        frame.append(V.ghost_box(prev, "WallPrev", mn, mx, V.simple_mat("M_WallPrev2", "6B4528", 0.9)))
    for o in by["MET_Facade_Curtains_A"]:
        o.hide_render = o.name.endswith("_Anchor")
    # vue de l'interieur (les rideaux sont derriere la vitre) et module de guirlande au-dessus de la fenetre
    gar = S.place_copy([o for o in by["MET_Decor_Garland_Icicle"] if not o.name.endswith("_Anchor")], prev, (0, 0.8, 4.4), 0.0)
    for o in gar:
        o.hide_render = False
    tiles.append(C.shot(sc, (-4.5, -1.0, -1.5), (4.5, 1.5, 8.0), os.path.join(mdir, "cr_ctx_inn.png"), res=(700, 560),
                               samples=32, direction=(0.25, -1.0, 0.15), lens=45, zoom=1.0,
                               label="InnFlowerBox (rideaux, vus de l'intérieur) · LightsIcicle"))
    S.save_grid(tiles, 3, os.path.join(mdir, "catalog_rare_contexte.png"))
    print("SHEET catalog_rare_contexte.png", flush=True)
    for o in arch + skis + skis2 + ppl + frame + gar + [wall, hole_l] + ref:
        try:
            bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/catalog_rare_sheet.png", f"assets/models/{CAT}/catalog_rare_contexte.png"]


def sections(models):
    rows = ["| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {ROLE[m['name']]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / "
                    f"{m['budget']} | {len(m['rr']['parts'])} |")
    imgs = ["Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :", "",
            "| Objet | Image | Usage |", "|---|---|---|"]
    for fid, (p, d) in TEXS.items():
        imgs.append(f"| `{fid}` | `{os.path.relpath(p, root).replace(os.sep, '/')}` | {d} |")
    reuse = ["Rare sans nouveau modèle (finition ou code) :", "", "| Objet | Réalisation |", "|---|---|",
             "| `BenchCastIron` | `MET_KitStreet_Bench_Cast` (lot F), tel quel |",
             "| `LampDouble` | `MET_KitStreet_Lamp_Double` (lot F), tel quel |",
             "| `RentalCarved` | `MET_KitIn_Railing_Carved_8` (lot C) aux balcons de la location, bout à bout |",
             "| `InnFlowerBox` | `MET_KitStreet_Planter_Long` (lot F, houx et baies déjà modélisés) sous les fenêtres de l'auberge "
             "+ `MET_Facade_Curtains_A` derrière chaque fenêtre éclairée |",
             "| `GateBanners` | 2 × `MET_KitSlope_BannerPole_A` (lot D) de part et d'autre du portique de départ |",
             "| `SkisGlacier` | image `MET_SkiTop_Glacier.png`, bande `Stripe` cachée |",
             "| `TrailFlakes` | réglages de l'effet `SkiTrail` gratuit, image `MET_FX_Snowflake6.png`, couleur blanc bleuté #EAF6FF |"]
    cloth = ["`JacketNight` (doudoune bleu nuit) et `SweaterNordic` (pull à flocons) sont des **vêtements classiques** (Shirt et "
             "Pants) : ils se dessinent sur le **gabarit officiel de Roblox** (585 × 559). Je ne l'ai pas téléchargé (règle : aucune "
             "ressource extérieure sans accord) et je ne veux pas en deviner les zones. Proposition : le Studio Director récupère "
             "le gabarit sur la documentation Roblox (Creator Hub, « Classic clothing », libre d'usage pour créer des vêtements), "
             "je dessine ensuite les deux images par script (palette : bleu nuit #1E2A44 et surpiqûres #3A4A6A ; pull crème "
             "#E6DCC3, flocons et bandes rouge #B8322C et vert sapin #2F5D43)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Images", imgs), ("Rare sans nouveau modèle", reuse),
            ("Vêtements (non produits)", cloth)]


INTRO = ["Suite du catalogue (agent Art permanent, DEC-088) : les **12 objets Rare** de la proposition "
         "`docs/reports/art-catalogue-cosmetiques-2026-12-09.md` (ids non gelés). Rare = **un accessoire en plus** (§47.3) : "
         "4 nouvelles pièces, 3 images, 5 réemplois, 2 vêtements en attente du gabarit officiel.",
         "Planches : `catalog_rare_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs) et `catalog_rare_contexte.png` "
         "(guirlande sur l'arche d'accueil, skis 1960 et glacier, rideaux et glaçons à une fenêtre)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).",
          "Pose par le code (Lead) : rideaux derrière les fenêtres de l'auberge (mise à l'échelle si la fenêtre diffère), "
          "modules de glaçons entre les points d'accroche de `LightsWarm`, guirlande et kit des skis au CFrame de leur base.",
          "`JacketNight`, `SweaterNordic` : non produits (gabarit officiel à fournir, voir « Vêtements »).",
          "SkisRetro1960 : spatule haute non modélisée (voir la pièce)."]

if MAIN:  # importable sans effet (model_catalog_prestige_v2.py, model_catalog_mythic.py)
    models = V.run_pipeline(root, "model_catalog_rare.py", "catalog_rare", "Catalogue : objets Rare", SPECS,
                            render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                            finish_title="catalogue, objets Rare", category=CAT, fiche_prefix="import", finish_prefix="finish")
    print(f"RARE_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
    d = dict(title="Catalogue : objets Rare", script="model_catalog_rare.py", blend=f"assets/blender/{CAT}/catalog_rare.blend",
             models=models, renders=([f"assets/models/{CAT}/catalog_rare_sheet.png", f"assets/models/{CAT}/catalog_rare_contexte.png"]
                                     if DO_RENDER else []),
             finish="finish_catalog_rare_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
    V.write_fiche(os.path.join(root, "docs", "reports", f"import-catalog-rare-{V.TODAY}.md"), d)
    print("FICHE_DONE", flush=True)
