# model_kit_forest.py : KIT DE LA FORET ET DES ROCHERS (lot I de l'agent Art permanent, DEC-084, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main. Formes tirees au hasard avec une graine FIXE :
# le script redonne toujours les memes modeles.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_forest.py -- <racine> [--no-render]
# Produit : assets/blender/kit_forest/kit_forest.blend, assets/models/kit_forest/<piece>.fbx (+ _parts.json), planches
#   kit_forest_sheet.png et kit_forest_lisiere.png (lisiere de foret composee avec les sapins du depot),
#   tools/blender/finish_kit_forest_studio.luau, docs/reports/import-kit-forest-<date>.md, kit_summary.json
#
# Commande : lot I de docs/reports/art-inventaire-planches-2026-12-09.md (pistes plus belles, U3) :
#  - planche 135 : tronc couche enneige, buissons enneiges (3 tailles), souche fendue ;
#  - planche 54 : rochers « plats » a facettes (3 petits, 3 moyens, 3 gros), amas, 2 falaises droites qui se mettent
#    bout a bout (16 studs), 2 falaises d'angle, 1 eperon ; roche #8C8C88 et neige #F4F7FB de la planche.
# Facettes : ombrage plat (aucun lissage) sur la roche, comme la planche ; neige posee en calotte sur le dessus.
import bpy, sys, os, math, json, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_forest"
PFX = "MET_KitForest_"

KEYS = {
    "RockFlat": ("8C8C88", "Rock", 0.90, 0.0, True, "roche grise a facettes de la planche 54 (ombrage plat)"),
    "EndGrain": ("C99A62", "Wood", 0.85, 0.0, False, "bout de tronc scie (cernes clairs), comme le lot F"),
    "Shrub": ("2C4A33", "Grass", 0.90, 0.0, False, "feuillage persistant des buissons (vert sapin un peu plus clair que Fir)"),
}
S.register_keys(KEYS)


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


def blob_pts(rng, c, rx, ry, rz, n=18, jitter=0.18, base=0.3):
    """Points sur un ellipsoide bruite, assis au sol : la partie basse (base) est ecrasee a z = c.z (large assise)."""
    pts = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(max(0.0, 1 - y * y))
        th = golden * i + rng.uniform(0, 0.5)
        k = 1 + rng.uniform(-jitter, jitter)
        p = Vector((c[0] + r * math.cos(th) * rx * k, c[1] + r * math.sin(th) * ry * k,
                    c[2] + rz * base + y * rz * (1 - base) * k))
        if p.z < c[2]:
            p.z = c[2]
        pts.append(p)
    return pts


def snow_cap(a, pts, frac=0.68, thick=0.15, key="Snow"):
    """Calotte de neige : sommets du haut pousses vers l'exterieur (depuis le centre de la roche), plus des points
    a l'interieur de la roche ; le bord visible de la neige suit les facettes."""
    zs = [p.z for p in pts]
    z0, z1 = min(zs), max(zs)
    lim = z0 + (z1 - z0) * frac
    top = [p for p in pts if p.z >= lim]
    if len(top) < 3:
        return []
    c = sum(pts, Vector()) / len(pts)
    cap = []
    for p in top:
        d = (p - c)
        d.z = max(d.z, 0.0) + 0.3 * d.length
        cap.append(p + d.normalized() * thick)
        q = c + (p - c) * 0.8
        q.z = lim - 0.1
        cap.append(q)
    return a.hull(key, [tuple(q) for q in cap], smooth=False)


def rock(a, rng, c, rx, ry, rz, n=18, jitter=0.2, snow=0.68, key="RockFlat", thick=None):
    pts = blob_pts(rng, c, rx, ry, rz, n=n, jitter=jitter)
    a.hull(key, [tuple(p) for p in pts], smooth=False)
    if snow:
        snow_cap(a, pts, frac=snow, thick=thick if thick is not None else max(0.12, rz * 0.06))
    return pts


# =========================================================================================================
# Rochers isoles (planche 54) : 3 tailles x 3 variantes
ROCK_SIZES = {"S": (1.4, 1.2, 1.5, 30), "M": (2.6, 2.2, 2.6, 40), "L": (4.4, 3.8, 4.6, 52)}


def make_rock(size, var):
    rx, ry, rz, n = ROCK_SIZES[size]
    seed = {"S": 11, "M": 23, "L": 37}[size] * 10 + var

    def b(a):
        rng = random.Random(seed)
        k = [(1.0, 1.0, 1.0), (1.25, 0.85, 0.8), (0.9, 1.1, 1.15)][var]
        pts = rock(a, rng, (0, 0, 0), rx * k[0], ry * k[1], rz * k[2], n=n, jitter=0.16, snow=0.66 if var != 1 else 0.6)
        mn = Vector((min(p.x for p in pts), min(p.y for p in pts), 0))
        mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        sh = 0.8
        return dict(cols=cols(((mn.x * sh, mn.y * sh, 0), (mx.x * sh, mx.y * sh, mx.z * 0.92))),
                    groups_doc=[f"Rocher isolé {size} (variante {'ABC'[var]}, planche 54) : roche grise à facettes "
                                "`_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; "
                                "l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour."])
    return b


def b_cluster(a):
    rng = random.Random(501)
    rock(a, rng, (0, 0, 0), 2.4, 2.1, 4.2, n=40, jitter=0.15)
    for (x, y, rx, rz) in ((-2.8, 0.6, 1.5, 2.2), (2.6, -0.4, 1.6, 2.4), (-1.0, -2.2, 1.2, 1.6), (1.4, 2.2, 1.3, 1.7),
                           (-4.2, -1.2, 0.8, 1.0), (4.0, 1.6, 0.9, 1.1), (0.4, -3.4, 0.7, 0.9)):
        rock(a, rng, (x, y, 0), rx, rx * 0.9, rz, n=20, jitter=0.15, snow=0.62)
    return dict(cols=cols(((-2.2, -1.9, 0), (2.2, 1.9, 4.0)), ((-3.8, -1.2, 0), (3.8, 1.4, 2.0))),
                groups_doc=["Amas de rochers (planche 54) : un gros bloc et 7 éclats autour, tous à facettes et enneigés."])


# =========================================================================================================
# Falaises (planche 54) : morceaux de 16 studs qui se mettent bout a bout (bords plats a x = ±8)
CW, CD, CH = 16.0, 6.0, 12.0


def cliff_slab(a, rng, x0, x1, y0, y1, h, cols_n=3, front=-1):
    """Pan de falaise : facettes verticales irregulieres sur la face avant (signe de front sur Y), dos plat, crete inclinee."""
    pts = []
    tilt = rng.uniform(-0.12, 0.12) * h
    for i in range(cols_n + 1):
        t = i / cols_n
        inner = 0 < i < cols_n
        x = x0 + (x1 - x0) * t + (rng.uniform(-0.4, 0.4) if inner else 0.0)
        ztop = h * rng.uniform(0.9, 1.0) + tilt * (t - 0.5)
        for z, jy in ((0.0, 0.5), (ztop * rng.uniform(0.35, 0.6), 1.3), (ztop, 0.7)):
            pts.append(Vector((x, y1 + rng.uniform(-jy, jy * 0.6) - (0.6 if inner and z > 0 else 0.0), z)))
        pts.append(Vector((x, y0 + rng.uniform(-0.2, 0.2), 0.0)))
        pts.append(Vector((x, y0 + rng.uniform(0.2, 0.8), ztop * rng.uniform(0.95, 1.0))))
    if front < 0:
        pts = [Vector((p.x, -p.y, p.z)) for p in pts]
    vs = a.hull("RockFlat", [tuple(p) for p in pts], smooth=False)
    vs = vs + snow_cap(a, pts, frac=0.84, thick=0.35)
    return pts, vs


def cliff_wall(a, rng, x0, x1, depth=CD, h=CH, pieces=4, front=-1):
    w = (x1 - x0) / pieces
    allp, verts = [], []
    for i in range(pieces):
        xa = x0 + i * w - (0.5 if i else 0.0)
        xb = x0 + (i + 1) * w + (0.5 if i < pieces - 1 else 0.0)
        hh = h * rng.uniform(0.82, 1.0)
        fy = rng.uniform(-0.6, 0.5)
        p_, v_ = cliff_slab(a, rng, xa, xb, -depth / 2, depth / 2 + fy, hh, front=front)
        allp += p_
        verts += v_
    return allp, verts


def b_cliff_straight(seed):
    def b(a):
        rng = random.Random(seed)
        cliff_wall(a, rng, -CW / 2, CW / 2)
        return dict(cols=cols(((-CW / 2, -CD / 2, 0), (CW / 2, CD / 2, CH * 0.95))),
                    markers={"End_L": ((-CW / 2, 0, 0), (-1, 0, 0)), "End_R": ((CW / 2, 0, 0), (1, 0, 0))},
                    groups_doc=["Falaise droite de 16 studs (planche 54) : 4 pans de roche à facettes verticales, hauteur "
                                "10 à 12, profondeur 6, neige sur chaque crête. **Bords plats à ±8 studs** (repères `End_L`, "
                                "`End_R`) : les morceaux A et B se mettent bout à bout en alternance ; la face sculptée est "
                                "−Y Blender (+Z Roblox), le dos est plat (contre le talus, côté −Z Roblox)."])
    return b


def b_cliff_corner(seed):
    def b(a):
        rng = random.Random(seed)
        cliff_wall(a, rng, -CW / 2, CD / 2, pieces=3)
        # aile le long de Y : meme mur tourne de 90 degres autour du pivot
        _, verts = cliff_wall(a, rng, -CW / 2, CD / 2, pieces=3, front=1)
        S.xform(verts, Matrix.Rotation(R(-90), 4, "Z"))
        return dict(cols=cols(((-CW / 2, -CD / 2, 0), (CD / 2, CD / 2, CH * 0.95)), ((-CD / 2, -CD / 2, 0), (CD / 2, CW / 2, CH * 0.95))),
                    markers={"End_L": ((-CW / 2, 0, 0), (-1, 0, 0)), "End_R": ((0, CW / 2, 0), (0, 1, 0))},
                    groups_doc=["Falaise d'angle (planche 54) : 2 ailes de 11 studs à angle droit autour du pivot, mêmes "
                                "bords plats que les falaises droites (repères `End_L` côté −X, `End_R` côté −Z Roblox) ; faces "
                                "sculptées à l'extérieur de l'angle (+Z et +X Roblox), dos plats à l'intérieur (contre le talus)."])
    return b


def b_spur(a):
    rng = random.Random(907)
    pts = []
    for z, r in ((0.0, 3.0), (2.5, 2.6), (5.0, 2.0), (7.5, 1.4), (10.0, 0.9), (12.0, 0.5)):
        for k in range(6):
            t = 2 * math.pi * k / 6 + rng.uniform(-0.3, 0.3)
            rr = r * rng.uniform(0.75, 1.1)
            pts.append(Vector((rr * math.cos(t) + 0.08 * z, rr * math.sin(t) * 0.85, z + rng.uniform(-0.4, 0.4) if z else 0.0)))
    pts.append(Vector((0.9, -0.2, 14.0)))
    a.hull("RockFlat", [tuple(p) for p in pts], smooth=False)
    snow_cap(a, pts, frac=0.8, thick=0.2)
    p2 = blob_pts(rng, (-2.4, 0.4, 0), 2.0, 1.8, 6.0, n=24, jitter=0.15)
    a.hull("RockFlat", [tuple(p) for p in p2], smooth=False)
    snow_cap(a, p2, frac=0.72, thick=0.2)
    return dict(cols=cols(((-2.6, -2.0, 0), (2.6, 2.0, 9.0))), markers={"Peak": ((0.9, -0.2, 14.0), None)},
                groups_doc=["Éperon rocheux (planche 54) : aiguille à facettes de 14 studs et contrefort, pointes enneigées ; "
                            "repère de lisière, de crête ou de virage de piste (repère `Peak` : sommet)."])


# =========================================================================================================
# Planche 135 : tronc couche, buissons, souche fendue
def b_log(a):
    L, r = 8.0, 0.75
    a.cyl("Bark", r, L, (-L / 2, 0, r), rot=(0, R(90), 0), seg=10, caps=False)
    for sx in (-1, 1):
        a.cyl("EndGrain", r * 0.96, 0.05, (sx * (L / 2 - 0.02), 0, r), rot=(0, R(90 * sx), 0), seg=10)
    a.cyl("Bark", r * 1.05, 0.5, (L / 2 - 0.5, 0, r), rot=(0, R(90), 0), seg=10, caps=False)
    for (x, ang, l) in ((-1.6, 35, 1.1), (1.2, -40, 0.9), (2.6, 60, 0.7)):
        a.cone("Bark", 0.16, l, (x, 0, r + 0.4), rot=(R(ang), 0, 0), seg=5)
    snow = []
    for x in (-L / 2 + 0.15, -1.0, 1.5, L / 2 - 0.15):
        bump = 0.0 if abs(x) > L / 2 - 0.5 else 0.12
        for ang in (-62, -30, 0, 30, 62):
            t = R(ang)
            snow.append((x, r * 1.02 * math.sin(t), r + r * 1.02 * math.cos(t) + (0.26 + bump) * math.cos(t) ** 2))
        for ang in (-70, 70):
            snow.append((x, r * 0.7 * math.sin(R(ang)), r + r * 0.7 * math.cos(R(ang))))
    a.hull("Snow", snow, smooth=False)
    V.drift(a, (-L / 2 + 0.6, 0.6, 0), (1.2, 0.8, 0.45), sub=1)
    V.drift(a, (1.5, -0.8, 0), (1.6, 0.7, 0.4), sub=1)
    return dict(cols=cols(((-L / 2, -r, 0), (L / 2, r, 2 * r))),
                groups_doc=["Tronc couché (planche 135) : écorce `Bark`, bouts sciés à cernes `_EndGrain`, chicots de "
                            "branches, boudin de neige sur le dessus, congères au pied. Longueur 8 studs, diamètre 1,5 "
                            "(peut servir de banc rustique)."])


def bush(a, rng, r, lobes):
    pts = []
    for i in range(lobes):
        th = 2 * math.pi * i / max(1, lobes - 1) + rng.uniform(-0.3, 0.3)
        d = r * rng.uniform(0.5, 0.72) if i else 0.0
        rr = r * rng.uniform(0.4, 0.52) if i else r * 0.62
        c = (d * math.cos(th), d * math.sin(th), rr * 0.6 + (r * 0.12 if not i else 0.0))
        a.ico("Shrub", 1.0, c, scale=(rr, rr, rr * 0.85), rot=(rng.uniform(0, 1), rng.uniform(0, 1), rng.uniform(0, 3)), sub=2,
              smooth=False)
        a.ico("Snow", 1.0, (c[0] + rr * 0.05, c[1], c[2] + rr * 0.5), scale=(rr * 0.86, rr * 0.86, rr * 0.42),
              rot=(0, 0, rng.uniform(0, 3)), sub=1, smooth=False)
        pts.append(c)
    return pts


def b_bush(r, lobes, seed):
    def b(a):
        rng = random.Random(seed)
        bush(a, rng, r, lobes)
        return dict(cols=None,
                    groups_doc=[f"Buisson enneigé (planche 135) : {lobes} touffes de feuillage persistant `_Shrub` coiffées "
                                "de neige `_Snow`. Sans collision (on le traverse)."])
    return b


def b_stump_split(a):
    a.cyl("Bark", 1.1, 1.4, (0, 0, 0), r2=0.95, seg=10)
    for k in range(5):
        t = 2 * math.pi * k / 5 + 0.3
        c, s = math.cos(t), math.sin(t)
        n_ = (-s, c)
        pts = [(0.85 * c + 0.45 * n_[0] * sg, 0.85 * s + 0.45 * n_[1] * sg, z) for sg in (-1, 1) for z in (0.0, 0.9)]
        pts += [(1.25 * c + 0.28 * n_[0] * sg, 1.25 * s + 0.28 * n_[1] * sg, z) for sg in (-1, 1) for z in (0.0, 0.35)]
        pts += [(1.6 * c, 1.6 * s, 0.0), (1.55 * c, 1.55 * s, 0.1)]
        a.hull("Bark", pts, smooth=False)
    a.cyl("EndGrain", 0.9, 0.04, (0, 0, 1.4), seg=10)
    a.hull("Bark", [(0.55, -0.35, 1.4), (0.95, -0.3, 1.4), (0.6, 0.3, 1.4), (0.95, 0.25, 1.4), (0.8, -0.05, 2.3),
                    (0.7, 0.0, 2.1)], smooth=False)
    a.cyl("Snow", 0.8, 0.2, (-0.15, 0.05, 1.42), seg=10)
    return dict(cols=cols(((-1.0, -1.0, 0), (1.0, 1.0, 1.5))),
                groups_doc=["Souche (planche 135) : écorce, 5 racines apparentes, dessus scié à cernes, éclat de bois "
                            "dressé et chapeau de neige. Complète les souches du dépôt."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitForest", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


for size, budget in (("S", 200), ("M", 260), ("L", 320)):
    for var in range(3):
        add(f"Rock_{size}_{'ABC'[var]}", make_rock(size, var), budget, f"rocher isolé {size}, variante {'ABC'[var]} (planche 54)")
add("Rock_Cluster", b_cluster, 1400, "amas de rochers (planche 54)")
add("Cliff_Straight_A", b_cliff_straight(1201), 1200, "falaise droite de 16 studs, A (planche 54)")
add("Cliff_Straight_B", b_cliff_straight(1307), 1200, "falaise droite de 16 studs, B")
add("Cliff_Corner_A", b_cliff_corner(1409), 1600, "falaise d'angle, A (planche 54)")
add("Cliff_Corner_B", b_cliff_corner(1511), 1600, "falaise d'angle, B")
add("Spur_A", b_spur, 400, "éperon rocheux (planche 54)")
add("Log_Fallen", b_log, 500, "tronc couché enneigé (planche 135)")
add("Bush_S", b_bush(1.6, 5, 71), 600, "petit buisson enneigé (planche 135)")
add("Bush_M", b_bush(2.3, 7, 73), 800, "buisson enneigé moyen")
add("Bush_L", b_bush(3.0, 9, 79), 1000, "grand buisson enneigé")
add("Stump_Split", b_stump_split, 400, "souche à racines et éclat (planche 135)")


# =========================================================================================================
def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        copies.extend(S.place_copy(by[src], coll, (x, y, z), rz))

    put("Cliff_Straight_A", -16, -22, rz=180)
    put("Cliff_Straight_B", 0, -22, rz=180)
    put("Cliff_Straight_A", 16, -22, rz=180)
    put("Cliff_Corner_A", -32, -22, rz=180)
    put("Spur_A", 30, -19)
    for i, (s, x, y, rz) in enumerate((("Rock_L_A", -14, -10, 20), ("Rock_M_B", -9, -6, 70), ("Rock_S_C", -6, -9, 10),
                                       ("Rock_Cluster", 14, -9, 0), ("Rock_M_A", 22, -4, 40), ("Rock_S_A", 5, -3, 0),
                                       ("Rock_L_C", 28, -12, 120), ("Rock_S_B", -20, -2, 0))):
        put(s, x, y, rz=rz)
    put("Log_Fallen", 0, -8, rz=15)
    put("Stump_Split", 8, -1)
    for s, x, y in (("Bush_L", -2, 2), ("Bush_M", 11, 4), ("Bush_S", 17, 2), ("Bush_M", -18, 6), ("Bush_S", -11, 4)):
        put(s, x, y)
    for rel, x, y in (("assets/models/vegetation/fir_snow_a.fbx", -22, -10), ("assets/models/vegetation/fir_snow_b.fbx", 3, -14),
                      ("assets/models/vegetation/fir_snow_a.fbx", 24, 8), ("assets/models/vegetation/fir_snow_b.fbx", -8, 8)):
        if os.path.exists(os.path.join(root, rel)):
            new = S.import_fbx_piece(root, rel, coll)
            for o in new:
                o.location = (x * U, y * U, 0)
            copies += new
    copies += V.person(coll, 2.0, 6.0)
    S.render_view(sc, (-30, -26, 0), (36, 10, 14), out, res=(1800, 900), samples=48, direction=(0.2, 1.3, 0.55), lens=38,
                  zoom=1.35)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "ki_tmp", ref, res=(520, 400), samples=24)
    W_, H_ = S.save_grid(t, 5, os.path.join(mdir, "kit_forest_sheet.png"))
    print(f"SHEET kit_forest_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_forest_lisiere.png"))
    print("SHEET kit_forest_lisiere.png 1800x900", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_forest_sheet.png", f"assets/models/{CAT}/kit_forest_lisiere.png"]


models = V.run_pipeline(root, "model_kit_forest.py", CAT, "Kit de la forêt et des rochers (lot I)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="kit de la forêt et des rochers (lot I)", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet."]
    pose = ["- Pivot au centre, au sol ; tout se tourne librement (aucune face privilégiée sauf les falaises : face −Z Roblox "
            "un peu plus bombée).",
            "- **Rochers** : enfoncer de 0,2 à 0,5 stud dans la neige ; varier la rotation et l'échelle (0,8 à 1,3) pour "
            "multiplier les 9 rochers sans nouveau maillage.",
            "- **Falaises** : morceaux de 16 studs bout à bout (A, B, A…), angles aux coins ; à poser sur un talus de Terrain "
            "(la falaise ne remplace pas le relief, Art Bible §27).",
            "- **Buissons** : sans collision ; en lisière, au pied des sapins et des rochers, par groupes de 2 ou 3.",
            "- Matière Rock (texture Roblox) sur `_RockFlat` ; aucune SurfaceAppearance (économie PS5)."]
    combos = ["- **Lisière de piste** (voir `kit_forest_lisiere.png`) : falaises au fond, sapins du dépôt, rochers et amas "
              "au pied, tronc couché et souche, buissons en avant.",
              "- **Virage de piste** : éperon au coude + 2 rochers L + buissons.",
              "- **Sentier d'exploration** : tronc couché en travers (passage à enjamber), souches, buissons, rochers S."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose", pose), ("Combinaisons proposées", combos)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot I de `docs/reports/art-inventaire-planches-2026-12-09.md` ; pistes "
         "plus belles (U3).",
         "", "Planches suivies (`assets/references/objets/`) : **135** (forêt : tronc couché, buissons enneigés, souches) et "
         "**54** (kit de rochers et falaises enneigés au style « plat » à facettes : 3 tailles de rochers, amas, falaises "
         "droites et d'angle, éperon). Les sapins existent déjà (`MET_Tree_Fir_S/M/L`, `MET_Tree_FirSnow_A`).",
         "", "Formes tirées au hasard avec une graine fixe (le script redonne les mêmes modèles)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Les 5 rochers et 2 falaises plus anciens (P3) restent en place ; ce kit les complète au style de la planche 54.",
          "Ressources gratuites (DEC-083) : les rochers scannés Poly Haven sont trop lourds et trop réalistes pour le style "
          "« plat » de la planche ; buissons et tronc modélisés pour rester légers."]
d = dict(title="Kit de la forêt et des rochers (lot I)", script="model_kit_forest.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_forest_sheet.png", f"assets/models/{CAT}/kit_forest_lisiere.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-forest-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
