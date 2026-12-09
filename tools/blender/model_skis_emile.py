# model_skis_emile.py : LES SKIS D'EMILE (skis du joueur, base de collection `PlayerSkis`) et son baton.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_skis_emile.py -- <racine> [--no-render]
# Produit : assets/blender/skis/skis_emile.blend, assets/models/skis/{skis_emile,pole_emile}.fbx (+ _parts.json),
#   assets/textures/skis/MET_SkiTop_<Variante>.png (dessus des skis, 512 x 128), planches skis_emile_sheet.png,
#   skis_emile_poses.png (portes, a l'epaule, plantes) et skis_emile_variantes.png (dessus des 4 variantes Commun + semelle
#   et plaque de la gravure), tools/blender/finish_skis_emile_studio.luau, docs/reports/import-skis-emile-<date>.md.
#
# Commande (Lead, via le Studio Director) : modele `MET_Assets.Skis.MET_Skis_Emile` lu par src/shared/Utilities/SkiModels
# (lecture seule ici) : Model a plat, pivot au centre de la paire, spatules vers -Z Roblox (= +Y Blender) ; toutes les pieces
# sans collision (le code les rend silencieuses). Allure : docs/narrative/SCENE_CH02_SKIS_D_EMILE.md §7 (bois verni miel,
# spatules bien relevees, fine bande rouge signal, fixations a cable anciennes, aucune marque ; batons en bois assortis,
# rondelles en cuir ; gravure sous la spatule, texte en SurfaceGui, jamais modelise : DEC-050 et regle « aucun texte »).
# Catalogue (docs/reports/art-catalogue-cosmetiques-2026-12-09.md §3.4) : les variantes de coffre changent l'image du dessus
# (piece `_SkiTop`, UV dediees 0..1 le long du ski) et la bande (groupe `Stripe`) ; meme modele, meme vitesse.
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

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "skis"
TEXDIR = os.path.join(root, "assets", "textures", "skis")

KEYS = {
    "SkiWood": ("C48A48", "Wood", 0.45, 0.0, False, "bois verni miel des skis et des batons d'Emile (chants, fut)"),
    "SkiTop": ("D29A55", "SmoothPlastic", 0.35, 0.0, False, "dessus des skis : recoit l'image du dessus (MET_SkiTop_*)"),
    "SkiSole": ("3B2A1E", "Wood", 0.60, 0.0, False, "semelle goudronnee des skis anciens"),
    "SkiEngrave": ("D8B07A", "Wood", 0.55, 0.0, False, "plaque de la gravure sous la spatule (SurfaceGui pose par le jeu)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : rivets, viroles"),
}
S.register_keys(KEYS)

# ---------------------------------------------------------------------------------------------------------
# Geometrie (studs). +Y Blender = -Z Roblox = spatules. Semelle a z = 0 (le pivot de la finition est 0,05 stud plus haut,
# comme la greybox de SkiModels : THICKNESS / 2).
GAP = 0.90          # entraxe des deux skis (pieds d'un avatar R6 / R15 a +-0,5 stud)
Y_TAIL = -2.35      # talon
Y_BEND = 1.75       # debut de la courbe de la spatule
RT = 0.90           # rayon de la courbe de la spatule
LIFT = 0.003        # le corps du ski est 3 mm au-dessus de la semelle rapportee
ENG = (1.00, 1.70)  # plaque de la gravure (dessous du ski droit, juste avant la courbe)
# sections plates : (y, demi-largeur, epaisseur)
FLAT = [(-2.35, 0.150, 0.050), (-2.25, 0.160, 0.060), (-1.20, 0.165, 0.075), (0.00, 0.160, 0.090),
        (1.00, 0.170, 0.075), (1.70, 0.180, 0.062)]
# sections de la spatule : (angle en degres, demi-largeur, epaisseur)
CURVE = [(0, 0.182, 0.060), (12, 0.186, 0.056), (24, 0.185, 0.052), (36, 0.175, 0.048), (48, 0.155, 0.044),
         (58, 0.125, 0.040), (66, 0.090, 0.036), (72, 0.050, 0.032)]


def sections():
    """Liste de (point bas B (y, z), normale N (y, z), demi-largeur, epaisseur, abscisse y pour les bornes)."""
    out = []
    for y, hw, th in FLAT:
        out.append(((y, LIFT), (0.0, 1.0), hw, th))
    for deg, hw, th in CURVE:
        t = R(deg)
        out.append(((Y_BEND + RT * math.sin(t), LIFT + RT * (1 - math.cos(t))), (-math.sin(t), math.cos(t)), hw, th))
    return out


SEC = sections()
SKI_LEN = SEC[-1][0][0] - Y_TAIL


def P(x, sec, lat, up):
    """Point du ski centre en x : ecart lateral `lat`, hauteur `up` le long de la normale de la section."""
    (by, bz), (ny, nz), _, _ = sec
    return (x + lat, by + ny * up, bz + nz * up)


def strip(a, key, x, secs, lat0, lat1, up_fn, facing, group=None):
    """Bande d'une seule face (decor rapporte) entre les ecarts lateraux lat0 et lat1 ; facing +1 = vers la normale."""
    g = a.group
    a.group = group
    b = a.bm(key)
    a.keep_normals.add(key if not a.group else f"{a.group}_{key}")
    rows = []
    for s in secs:
        hw = s[2]
        u = up_fn(s)
        rows.append([b.verts.new(P(x, s, l * hw, u)) for l in (lat0, lat1)])
    for r0, r1 in zip(rows, rows[1:]):
        f = (r0[0], r0[1], r1[1], r1[0]) if facing > 0 else (r0[0], r1[0], r1[1], r0[1])
        b.faces.new(f)
    a.group = g
    return rows


def ski_body(a, x):
    """Corps du ski : section a 6 sommets (chants chanfreines), bouts fermes."""
    b = a.bm("SkiWood")
    rings = []
    for s in SEC:
        hw, th = s[2], s[3]
        prof = [(-hw, 0.0), (hw, 0.0), (hw, th * 0.78), (hw * 0.84, th), (-hw * 0.84, th), (-hw, th * 0.78)]
        rings.append([b.verts.new(P(x, s, l, u)) for l, u in prof])
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(6):
            j = (i + 1) % 6
            b.faces.new((r0[i], r0[j], r1[j], r1[i]))
    b.faces.new(list(reversed(rings[0])))
    b.faces.new(rings[-1])
    a._piece(b, [v for r in rings for v in r], False, 0)


def top_up(s):
    return s[3] + 0.004


def top_at(y):
    """Hauteur du dessus (decor _SkiTop compris) a l'abscisse y de la partie plate."""
    for (ya, _, ta), (yb, _, tb) in zip(FLAT, FLAT[1:]):
        if ya <= y <= yb:
            return LIFT + ta + (tb - ta) * (y - ya) / (yb - ya) + 0.004
    return LIFT + FLAT[-1][2] + 0.004


def binding(a, x):
    """Fixation a cable ancienne : butee de fer a joues, courroie de cuir, cable autour du talon, levier avant."""
    g = a.group
    a.group = "Binding"
    top = top_at(0.46)
    a.bx("Steel", (x - 0.15, 0.30, top), (x + 0.15, 0.62, top + 0.022))                       # plaque de butee
    for s in (-1, 1):
        a.bx("Iron", (x + s * 0.165 - 0.012, 0.30, top), (x + s * 0.165 + 0.012, 0.62, top + 0.15))   # joues
        a.bx("Iron", (x + s * 0.185 - 0.015, -0.36, top), (x + s * 0.185 + 0.015, -0.24, top + 0.11))  # crochets
    a.bx("Leather", (x - 0.18, 0.44, top + 0.15), (x + 0.18, 0.54, top + 0.18))                # courroie de cuir
    h1, h2 = top + 0.10, top + 0.20
    path = [(x - 0.17, 0.32, h1), (x - 0.17, -0.30, h1), (x - 0.15, -0.52, h2), (x, -0.60, h2), (x + 0.15, -0.52, h2),
            (x + 0.17, -0.30, h1), (x + 0.17, 0.32, h1)]
    for p0, p1 in zip(path, path[1:]):
        a.beam("Steel", p0, p1, 0.03, 0.03)
    a.cyl("Iron", 0.035, 0.16, (x - 0.08, -0.60, h2), rot=(0, R(90), 0), seg=8)                 # ressort du talon
    for s in (-1, 1):
        a.beam("Steel", (x + s * 0.17, 0.32, h1), (x + s * 0.05, 0.86, top + 0.05), 0.026, 0.026)
    tl = top_at(0.89)
    a.bx("Iron", (x - 0.08, 0.80, tl), (x + 0.08, 0.98, tl + 0.025))                            # platine du levier
    a.beam("Iron", (x, 0.82, tl + 0.04), (x, 1.07, tl + 0.075), 0.06, 0.03)                      # levier
    th = top_at(-0.29)
    a.bx("Rubber", (x - 0.13, -0.50, th), (x + 0.13, -0.08, th + 0.018))                        # talonniere
    a.group = g


def b_skis(a):
    markers = {}
    for side, x in (("L", -GAP / 2), ("R", GAP / 2)):
        ski_body(a, x)
        strip(a, "SkiTop", x, SEC, -0.84, 0.84, top_up, +1)
        # bande rouge : du talon a mi-spatule (groupe Stripe, couleur et visibilite posees par le code)
        stripe_secs = SEC[1:len(FLAT) + 5]
        strip(a, "Red", x, stripe_secs, -0.22, 0.22, lambda s: s[3] + 0.008, +1, group="Stripe")
        # semelle goudronnee (decor rapporte sous le corps) ; plaque de la gravure sous le ski droit
        if side == "R":
            iy0 = next(i for i, s in enumerate(SEC) if abs(s[0][0] - ENG[0]) < 1e-6)
            iy1 = next(i for i, s in enumerate(SEC) if abs(s[0][0] - ENG[1]) < 1e-6)
            strip(a, "SkiSole", x, SEC[:iy0 + 1], -0.97, 0.97, lambda s: -LIFT, -1)
            strip(a, "SkiEngrave", x, SEC[iy0:iy1 + 1], -0.90, 0.90, lambda s: -LIFT, -1, group="Engraving")
            strip(a, "SkiSole", x, SEC[iy1:], -0.97, 0.97, lambda s: -LIFT, -1)
            markers["Engraving"] = ((x, (ENG[0] + ENG[1]) / 2, 0.0), (0, 0, -1))
        else:
            strip(a, "SkiSole", x, SEC, -0.97, 0.97, lambda s: -LIFT, -1)
        binding(a, x)
        markers[f"Boot_{side}"] = ((x, 0.0, top_at(0.0) + 0.02), (0, 1, 0))
        tip = SEC[-1]
        markers[f"Tip_{side}"] = (P(x, tip, 0.0, tip[3]), (0, 1, 0))
    S.center_box(a)
    return dict(cols=V.Cols(), markers=markers,
                attrs={"SkiLength": f"{SKI_LEN:.2f}", "SkiGap": f"{GAP:.2f}"},
                groups_doc=["`Stripe` : bande rouge signal (clé `Red`) du talon à mi-spatule ; couleur ou visibilité posées par "
                            "le code selon l'apparence (voir « Variantes »).",
                            "`Engraving` : plaque claire sous le ski droit, juste avant la spatule (clé `SkiEngrave`) ; la "
                            "gravure « La montagne se monte à pied et se descend en chantant. — É. » est une SurfaceGui "
                            "(face `Bottom`) posée par l'ui-ux, jamais modélisée.",
                            "`Binding` : fixations à câble (butée et joues de fer, courroie de cuir, câble, ressort, levier "
                            "avant, talonnière).",
                            "`MET_Skis_Emile_SkiTop` : dessus des deux skis, **UV dédiées** (u = longueur du talon à la "
                            "pointe, v = largeur) : reçoit l'image `MET_SkiTop_<Variante>.png` (512 × 128) en ColorMap."])


# ---------------------------------------------------------------------------------------------------------
# Baton (un seul baton ; le code en clone deux). A plat, pointe vers +Y Blender (= -Z Roblox), poignee vers -Y.
PL = 3.70
PZ = 0.30           # axe du baton au-dessus du sol (rondelle de 0,27 de rayon)


def b_pole(a):
    y0, y1 = -PL / 2, PL / 2
    c = lambda y: (0.0, y, PZ)
    d = Vector((0, 1, 0))
    q = d.to_track_quat("Z", "Y").to_euler()
    a.cyl("SkiWood", 0.055, (y1 - 0.24) - (y0 + 0.36), c(y0 + 0.36), rot=tuple(q), seg=8, r2=0.038)   # fut effile
    a.cyl("Leather", 0.085, 0.42, c(y0 + 0.02), rot=tuple(q), seg=8)                                    # poignee
    a.cyl("Leather", 0.07, 0.05, c(y0 - 0.02), rot=tuple(q), seg=8, r2=0.05)                            # pommeau
    a.cyl("Brass", 0.062, 0.05, c(y0 + 0.42), rot=tuple(q), seg=8)                                      # virole
    # dragonne de cuir, a plat sur le cote
    loop = [(0.08, y0 + 0.06), (0.16, y0 + 0.13), (0.21, y0 + 0.30), (0.19, y0 + 0.50), (0.13, y0 + 0.58), (0.085, y0 + 0.42)]
    for (xa, ya), (xb, yb) in zip(loop, loop[1:]):
        a.beam("Leather", (xa, ya, PZ), (xb, yb, PZ), 0.04, 0.014)
    # rondelle : anneau de cuir (12 segments), croisillon de lanieres, collier de fer
    yr = y1 - 0.36
    rr = 0.25
    n = 12
    pts = [(rr * math.cos(2 * math.pi * i / n), yr, PZ + rr * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]
    for p0, p1 in zip(pts, pts[1:]):
        a.beam("Leather", p0, p1, 0.05, 0.035)
    for k in range(2):
        t = math.pi / 4 + k * math.pi / 2
        a.beam("Leather", (rr * math.cos(t), yr, PZ + rr * math.sin(t)), (-rr * math.cos(t), yr, PZ - rr * math.sin(t)),
               0.012, 0.035)
    a.cyl("Iron", 0.06, 0.07, c(yr - 0.035), rot=tuple(q), seg=8)
    a.cyl("Steel", 0.038, 0.24, c(y1 - 0.24), rot=tuple(q), seg=8, r2=0.004)                            # pointe
    S.center_box(a)
    markers = {"Grip": ((0.0, y0 + 0.21, PZ), (0, 1, 0)), "Tip": ((0.0, y1, PZ), (0, 1, 0)),
               "Basket": ((0.0, yr, PZ), (0, 1, 0))}
    return dict(cols=V.Cols(), markers=markers, attrs={"PoleLength": f"{PL:.2f}"},
                groups_doc=["Un seul bâton (le code en clone deux) : fût de bois miel effilé, poignée et dragonne de cuir, "
                            "virole de laiton, rondelle de cuir à croisillon, collier de fer, pointe d'acier.",
                            "Repères : `Grip` (centre de la poignée, regard vers la pointe) pour la main, `Tip` (pointe), "
                            "`Basket` (rondelle)."])


SPECS = [dict(name="MET_Skis_Emile", builder=None, folder="Skis", budget=1200, file="skis_emile", short="Skis_Emile"),
         dict(name="MET_Skis_Emile_Pole", builder=None, folder="Skis", budget=500, file="pole_emile", short="Skis_Emile_Pole")]
SPECS[0]["builder"] = b_skis
SPECS[1]["builder"] = b_pole


# ---------------------------------------------------------------------------------------------------------
# UV dediees du dessus (u = abscisse le long du ski, v = largeur)
def ski_path_m():
    return [(0.0, (s[0][0] + s[1][0] * top_up(s)) * U, (s[0][1] + s[1][1] * top_up(s)) * U) for s in SEC]


def uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) == "SkiTop":
            half = 0.84 * max(s[2] for s in SEC) * U
            T.uv_along_path(ob, ski_path_m(), half, lambda c: (GAP / 2 * U) if c.x > 0 else (-GAP / 2 * U))


T.add_uv_hook(uv_hook)


# ---------------------------------------------------------------------------------------------------------
# Images du dessus (512 x 128 ; u = longueur, v = largeur ; 1 px en u = 4 px en v a l'ecran)
TW, TH = 512, 128


def tex_wood(base, dark, light, seed, rays=False):
    rng = np.random.default_rng(seed)
    X, Y = T.grid(TW, TH)
    c = T.canvas(TW, TH, base)
    warp = T.value_noise(TW, TH, 6, 3, rng, octaves=3)
    fine = T.value_noise(TW, TH, 64, 24, rng, octaves=2)
    v = Y / TH
    grain = np.sin((v * 9.0 + warp * 2.4) * 2 * math.pi)
    T.blend(c, np.clip(grain, 0, 1) ** 3 * 0.55, dark)
    T.blend(c, np.clip(-grain, 0, 1) ** 4 * 0.35, light)
    T.blend(c, (fine - 0.5) * 0.6 + 0.0, dark, 0.35)
    if rays:
        flecks = T.value_noise(TW, TH, 90, 6, rng) > 0.78
        T.blend(c, flecks.astype(np.float32) * 0.5, light)
    edge = np.clip(1 - np.minimum(v, 1 - v) / 0.08, 0, 1)
    T.blend(c, edge * 0.35, dark)
    u = X / TW
    ends = np.clip(1 - np.minimum(u, 1 - u) / 0.04, 0, 1)
    T.blend(c, ends * 0.4, dark)
    return c


def tex_fir(seed):
    c = tex_wood("2F5D43", "23463A", "3A6E50", seed)
    X, Y = T.grid(TW, TH)
    for i in range(9):
        cx = 40 + i * 52
        for cy in (30, 98):
            pts = [(cx - 7, cy - 18), (cx + 7, cy - 18), (cx + 2.5, cy - 4), (cx + 6, cy - 4), (cx + 1, cy + 9), (cx + 4, cy + 9),
                   (cx, cy + 22), (cx - 4, cy + 9), (cx - 1, cy + 9), (cx - 6, cy - 4), (cx - 2.5, cy - 4)]
            pts = [(cx + (py - cy) * 0.55, cy + (px - cx) * 2.2) for px, py in pts]   # sapin couche le long du ski
            T.blend(c, T.poly_mask(X, Y, pts), "EEF1EC", 0.92)
    for vy in (8, 120):
        T.stroke(c, X, Y, [(0, vy), (TW, vy)], 3, "E6DCC3")
    return c


def tex_white(seed):
    c = tex_wood("ECEAE4", "D9D6CE", "F7F6F2", seed)
    return c


TEXTURES = {
    "Emile": ("apparence de base : bois verni miel (planche des skis d'Émile)", lambda: tex_wood("D29A55", "8F5A2A", "E8B977", 11)),
    "Oak": ("SkisOak (Commun) : chêne clair à maillures", lambda: tex_wood("C9A273", "8E6A42", "E3C9A0", 23, rays=True)),
    "RedStripe": ("SkisRedStripe (Commun) : laque blanche (la bande rouge reste la pièce `Stripe`)", lambda: tex_white(5)),
    "Fir": ("SkisFir (Commun) : vert sapin, sapins blancs, filets crème", lambda: tex_fir(31)),
}
VARIANTS = {  # id du catalogue -> (image, bande : couleur hex ou None = cachee)
    "PlayerSkis (base)": ("Emile", "C8282E"),
    "SkisOak": ("Oak", None),
    "SkisRedStripe": ("RedStripe", "C8282E"),
    "SkisFir": ("Fir", None),
}


def make_textures():
    out = {}
    for k, (_, fn) in TEXTURES.items():
        p = os.path.join(TEXDIR, f"MET_SkiTop_{k}.png")
        w, h = T.save_png(fn(), p)
        out[k] = p
        print(f"TEX {os.path.relpath(p, root)} {w}x{h}", flush=True)
    return out


TEX_FILES = make_textures()


# ---------------------------------------------------------------------------------------------------------
# Rendus
def place_M(objs, coll, M, skip=(), mats=None):
    out = []
    for o in objs:
        if o.name.endswith("_Anchor") or any(s in o.name for s in skip):
            continue
        c = o.copy()
        k = T.key_of(o)
        if mats and k in mats:
            c.data = o.data.copy()
            c.data.materials[0] = mats[k]
        coll.objects.link(c)
        c.matrix_world = M @ o.matrix_world
        c.hide_render = False
        out.append(c)
    return out


def Ms(loc, rx=0.0, ry=0.0, rz=0.0):
    return (Matrix.Translation(Vector(loc) * U) @ Matrix.Rotation(R(rz), 4, "Z") @ Matrix.Rotation(R(ry), 4, "Y")
            @ Matrix.Rotation(R(rx), 4, "X"))


def top_mats():
    return {k: T.image_mat(f"M_SkiTop_{k}", p, rough=0.35) for k, p in TEX_FILES.items()}


def compose_poses(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    skis, pole = by["Skis_Emile"], by["Skis_Emile_Pole"]
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposePoses")
    sc.collection.children.link(coll)
    tm = top_mats()
    mats = {"SkiTop": tm["Emile"]}
    cp = []
    # 1. portes aux pieds, batons plantes de part et d'autre
    cp += place_M(skis, coll, Ms((0, 0, 0)), mats=mats)
    cp += V.person(coll, 0.0, 0.0)
    for sx in (-1, 1):
        cp += place_M(pole, coll, Ms((sx * 1.35, 0.45, PL / 2 - 0.05), rx=-90, ry=sx * 8), mats=mats)
    # 2. a l'epaule (mode Carry de SkiModels : debout dans le dos, spatules en haut, 20 degres)
    cp += V.person(coll, 6.0, 0.0)
    cp += place_M(skis, coll, Ms((6.0, -0.45, 3.0), rx=90, ry=20), mats=mats)
    # 3. plantes dans la neige (scene du chapitre 2 : objet local Ch02_Skis), batons croises a cote
    cp += place_M(skis, coll, Ms((11.5, 0.0, -Y_TAIL - 0.6), rx=90, rz=180), mats=mats)
    cp += place_M(pole, coll, Ms((13.0, 0.3, PL / 2 - 0.45), rx=-90, ry=12), mats=mats)
    cp += place_M(pole, coll, Ms((13.4, 0.3, PL / 2 - 0.45), rx=-90, ry=-14), mats=mats)
    S.render_view(sc, (-2.5, -2.0, 0), (14.5, 2.0, 5.6), out, res=(1800, 760), samples=48, direction=(0.35, 1.0, 0.32), lens=50,
                  zoom=1.25)
    for c in cp:
        bpy.data.objects.remove(c)


def compose_variants(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    skis = by["Skis_Emile"]
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposeVariants")
    sc.collection.children.link(coll)
    tm = top_mats()
    cp = []
    for i, (vid, (img, stripe)) in enumerate(VARIANTS.items()):
        mats = {"SkiTop": tm[img]}
        if stripe:
            mats["Red"] = V.simple_mat(f"M_Stripe_{stripe}", stripe, 0.45)
        cp += place_M(skis, coll, Ms((i * 2.6, 0, 0)), skip=(() if stripe else ("_Stripe_",)), mats=mats)
    # dessous de la paire de base : semelle goudronnee et plaque de la gravure (retournee)
    cp += place_M(skis, coll, Ms((4 * 2.6 + 0.4, 0, 0.62), ry=180), mats={"SkiTop": tm["Emile"]})
    S.render_view(sc, (-1.2, -2.6, 0), (4 * 2.6 + 1.6, 3.0, 0.7), out, res=(1800, 900), samples=48, direction=(0.0, -0.18, 1.0),
                  lens=50, zoom=1.15)
    for c in cp:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    tm = top_mats()
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if T.key_of(o) == "SkiTop":
                o.data.materials[0] = tm["Emile"]
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "sk_tmp", ref, res=(760, 460), samples=32, direction=(0.9, 1.1, 0.75), zoom=1.15)
    W_, H_ = S.save_grid(t, 2, os.path.join(mdir, "skis_emile_sheet.png"))
    print(f"SHEET skis_emile_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    compose_poses(sc, built, os.path.join(mdir, "skis_emile_poses.png"))
    print("SHEET skis_emile_poses.png 1800x760", flush=True)
    compose_variants(sc, built, os.path.join(mdir, "skis_emile_variantes.png"))
    print("SHEET skis_emile_variantes.png 1800x900", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/skis_emile_sheet.png", f"assets/models/{CAT}/skis_emile_poses.png",
            f"assets/models/{CAT}/skis_emile_variantes.png"]


# ---------------------------------------------------------------------------------------------------------
INTRO = ["Commande : Lead Luau (via le Studio Director), skis du joueur (DEC-089 point 3, DEC-090) ; contrat lu dans "
         "`src/shared/Utilities/SkiModels.luau` (lecture seule) et `docs/TechnicalArchitecture.md` « Skis du joueur » ; allure "
         "d'après `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md` §7. C'est aussi la base de collection `PlayerSkis` "
         "(`docs/reports/art-catalogue-cosmetiques-2026-12-09.md` §3.4) : les 3 skis Commun du catalogue sont livrés en images "
         "du dessus (voir « Variantes »).",
         "", "Aucune planche de référence pour ces skis : allure d'époque (skis de bois des années 1950-1960 à spatule haute et "
         "fixation à câble), sans marque ni logo (DEC-050). Images du dessus dessinées par le script (numpy), aucune ressource "
         "extérieure."]


def sections_doc(models):
    m0 = next(m for m in models if m["name"] == "MET_Skis_Emile")
    x, y, z = m0["rr"]["size_studio"]
    rows = ["| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |", "|---|---|---|---|"]
    for m in models:
        a, b_, c = m["rr"]["size_studio"]
        rows.append(f"| `{m['name']}` | {V.fr(a)} × {V.fr(b_)} × {V.fr(c)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} |")
    rows += ["", f"Longueur d'un ski {V.fr(SKI_LEN)} studs (greybox du Lead : 4,4) ; entraxe {V.fr(GAP)} stud (greybox : 0,55) ; "
             "largeur 0,30 à 0,37 stud ; spatule relevée de 0,6 stud (courbe de rayon 0,9 stud, 72°).",
             "Un joueur porte une paire et peut en avoir deux bâtons : ≈ " + str(m0["rr"]["triangles"]) + " + 2 × "
             + str(next(m for m in models if m['name'] == 'MET_Skis_Emile_Pole')["rr"]["triangles"]) + " triangles par joueur."]
    contract = [
        "- **Pivot** : `FinishImport` avec `groundOffset = -0.05` : le pivot est alors **0,05 stud au-dessus de la semelle**, au "
        "centre de la paire, exactement comme la greybox (`THICKNESS / 2`) : `SkiModels.WornOffset(\"Skis\")` pose la semelle au "
        "niveau des pieds sans changement de code.",
        "- **Spatules vers −Z** Roblox (façade +Y Blender) ; à plat ; les deux skis dans un seul Model ; pièces nommées "
        "`MET_Skis_Emile[_<Groupe>]_<Clé>` (une MeshPart par matière). `SkiModels.Create` rend toutes les pièces silencieuses.",
        "- Repères (Part `Markers`) : `Boot_L`, `Boot_R` (centre de la chaussure, sur la fixation), `Tip_L`, `Tip_R` (pointe "
        "des spatules), `Engraving` (centre de la plaque de la gravure, regard vers le bas).",
        "- Attributs : `SkiLength` (longueur d'un ski, studs), `SkiGap` (entraxe) ; bâton : `PoleLength`.",
        f"- **À signaler au Lead (proposition, pas une modification)** : le pivot est au centre de la chaussure, à "
        f"{V.fr(-Y_TAIL)} studs du talon et {V.fr(SEC[-1][0][0])} de la pointe ; `SkiModels.Planted` lève la paire de "
        f"`LENGTH / 2 - 0,6` = 1,6 (`LENGTH = 4,4`) : le talon s'enfonce donc de {V.fr(-Y_TAIL - 1.6)} stud (0,6 voulu), "
        "acceptable ; pour un réglage exact, lire l'attribut `SkiLength` au lieu de la constante. Les bâtons sont un **modèle à part** (`MET_Skis_Emile_Pole`, un bâton) pour ne pas finir à plat "
        "sous les pieds en mode `\"Skis\"` : à souder à la main (`Grip`), au dos avec les skis (`Carry`) ou plantés à côté "
        "des skis dans la scène du chapitre 2 (voir `skis_emile_poses.png`)."]
    var = ["Le dessus des deux skis est **une seule MeshPart** `MET_Skis_Emile_SkiTop` aux UV dédiées : une variante = une image "
           "512 × 128 en `SurfaceAppearance.ColorMap` (ou `MeshPart.TextureID`) + la couleur ou la visibilité du groupe `Stripe`. "
           "Images dans `assets/textures/skis/` (**à envoyer**, une fois chacune, type Image ; aucune n'est envoyée) :", "",
           "| Apparence (id proposé) | Image | Bande `Stripe` |", "|---|---|---|"]
    for vid, (img, stripe) in VARIANTS.items():
        var.append(f"| `{vid}` | `MET_SkiTop_{img}.png` — {TEXTURES[img][0]} | "
                   f"{'#' + stripe if stripe else 'cachée (Transparency 1)'} |")
    var += ["", "Sans image (avant l'envoi), la pièce `_SkiTop` garde la couleur #D29A55 (miel) : la paire reste juste.",
            "Les autres skis du catalogue (Rare et plus) réutilisent le même modèle ; `SkisRetro1960` (« spatule et fixations ») "
            "est déjà proche de cette paire : prévoir plutôt une autre courroie (groupe `Binding`)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Contrat avec SkiModels (Lead)", contract),
            ("Variantes du catalogue (dessus des skis)", var)]


LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Les images du dessus ne sont pas envoyées : 4 envois d'image à faire (un par fichier), puis poser l'ID par apparence "
          "(code ou finition) ; la finition générée ne pose pas d'image.",
          "Texte de la gravure : SurfaceGui (ui-ux), pas d'image ni de texte modélisé ; à vérifier en gros plan dans Studio "
          "(face `Bottom` de la plaque, sens de lecture).",
          "Aucune animation de glisse (publication manuelle, voir TechnicalArchitecture) ; les skis restent parallèles et à plat "
          "sous le personnage (soudés à la racine).",
          "Échelle : skis plus longs que la greybox (avatar de 5 studs ; un ski ancien arrive à la hauteur du visage) ; si les "
          "pointes traversent trop la neige en pente dans Studio, le script se régénère avec un `Y_TAIL` et un `Y_BEND` plus courts."]

models = V.run_pipeline(root, "model_skis_emile.py", "skis_emile", "Skis d'Émile", SPECS, render_fn=render, do_render=DO_RENDER,
                        fiche=dict(intro=[], sections=[], limits=[]), finish_title="skis d'Émile et bâton", category=CAT,
                        fiche_prefix="import", finish_prefix="finish")
print(f"SKIS_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)} ski_len={SKI_LEN:.3f}", flush=True)
d = dict(title="Skis d'Émile et bâton (skis du joueur, base `PlayerSkis`)", script="model_skis_emile.py",
         blend=f"assets/blender/{CAT}/skis_emile.blend", models=models,
         renders=([f"assets/models/{CAT}/skis_emile_sheet.png", f"assets/models/{CAT}/skis_emile_poses.png",
                   f"assets/models/{CAT}/skis_emile_variantes.png"] if DO_RENDER else []),
         finish="finish_skis_emile_studio.luau", intro=INTRO, sections=sections_doc(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-skis-emile-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
