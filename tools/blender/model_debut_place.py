# model_debut_place.py : decor de la place du nouveau debut (DEC-137, DEC-139), planches du createur 215 et 216
# (`assets/references/canva/215_place-debut-vue-haut.jpg`, `216_place-debut-depuis-arche.jpg`). Proprietaire : art-blender-artist.
# 5 modeles (dossier MET_Assets.Place) :
#   `MET_Place_BigTree_A`        grand sapin decore du milieu de la place : guirlande doree en spirale, boules rouges,
#                                bleues et dorees, ampoules en 3 groupes (allumage du bas vers le haut), etoile, cadeaux
#   `MET_Place_Campfire_A`       feu de camp : cercle de pierres, buches en tipi, braises et flammes (Neon), 4 bancs en rondins
#   `MET_Place_LogBench_A`       banc en rondin seul (le meme que ceux du feu, pour les packs et la place)
#   `MET_Place_Buvette_A`        buvette ouverte (remplace, pour le nouveau debut, le stand de vin chaud `MET_Bld_MulledWine_A`
#                                qui ne ressemble pas a la planche) : comptoir, etageres, tonneaux, cabanon, enseigne vierge
#   `MET_Place_ShuttleShelter_A` abri de la navette : banc, horaires (panneau vierge), lanterne, poteau d'arret vierge
# Le cafe, le guichet, les barrieres et la gare du teleski existent deja (voir la fiche : inventaire).
# Usage : blender --background --factory-startup --python tools/blender/model_debut_place.py -- <racine> [--no-render]
# Repere (studs) : origine au sol au centre de l'emprise ; facade vers +Y Blender = -Z Roblox. Aucun texte, aucune marque.
import bpy, sys, os, math, random
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import debut_common as D

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv


def bxs(a, key, x0, y0, z0, x1, y1, z1, **kw):
    mn = (min(x0, x1), min(y0, y1), min(z0, z1))
    mx = (max(x0, x1), max(y0, y1), max(z0, z1))
    return a.bx(key, mn, mx, **kw)


# ================================================================================================ grand sapin
T_BASE, T_H, T_R0, T_TIERS = 2.2, 29.0, 6.0, 10   # plan precis : rayon 2,5 m = 6,25 studs


def tree_tiers():
    """(z bas, hauteur, rayon) de chaque etage (meme calcul que debut_common.fir_tiers)."""
    step = T_H / (T_TIERS + 0.7)
    out = []
    for i in range(T_TIERS):
        t = i / (T_TIERS - 1)
        r = T_R0 * (1 - 0.78 * t)
        th = step * 2.0 if i < T_TIERS - 1 else T_H - i * step
        out.append((T_BASE + i * step, th, r))
    return out


def env_r(z):
    """Rayon exterieur du feuillage a la hauteur z (enveloppe des etages)."""
    best = 0.0
    for zb, th, r in tree_tiers():
        if zb <= z <= zb + th:
            best = max(best, r * (1 - (z - zb) / th))
    return best


def on_tree(t, ang, k=1.0):
    z = T_BASE + 0.6 + (T_H - 2.4) * t
    rr = env_r(z) * k
    return (rr * math.cos(ang), rr * math.sin(ang), z)


def build_tree(a):
    cols, markers = V.Cols(), {}
    rnd = random.Random(1215)
    a.cyl("Bark", 1.0, T_BASE + 3.0, (0, 0, 0), seg=8, r2=0.75)
    D.fir_tiers(a, "Fir", (0, 0, T_BASE), T_H, T_R0, tiers=T_TIERS, seg=14, star_k=0.2, seed=0.3)
    V.drift(a, (0, 0, 0), (6.1, 6.1, 0.5), key="Snow", sub=1)
    # guirlande doree en spirale (ruban plat a la surface du feuillage)
    n = 36
    pts = [on_tree(i / (n - 1), 0.4 + 2 * math.pi * 3.3 * i / (n - 1), 1.04) for i in range(n)]
    for q0, q1 in zip(pts[:-1], pts[1:]):
        a.beam("Yellow", q0, q1, 0.14, 0.6)
    # ampoules en 3 groupes du bas vers le haut (effet d'achat / soir)
    nb = 66
    for i in range(nb):
        t = (i + 0.5) / nb
        g = "Garland1" if t < 0.36 else ("Garland2" if t < 0.68 else "Garland3")
        a.group = g
        D.bulb(a, on_tree(t, 2.1 + 2 * math.pi * 4.6 * t, 1.0), r=0.24)
    a.group = None
    for k, g in enumerate(("Garland1", "Garland2", "Garland3")):
        markers[f"Garland_{k + 1}"] = ((0.0, 0.0, T_BASE + T_H * (0.18 + 0.3 * k)), None)
    # boules (icosaedres) : rouges, bleues, dorees
    keys = ["Red"] * 10 + ["PisteBlue"] * 6 + ["Yellow"] * 8
    rnd.shuffle(keys)
    for i, key in enumerate(keys):
        t = 0.04 + 0.86 * (i + rnd.random() * 0.5) / len(keys)
        c = on_tree(t, rnd.uniform(0, 2 * math.pi), 0.97)
        a.ico(key, 0.5 if t < 0.5 else 0.4, c, sub=1)
    # etoile au sommet (groupe Star : peut s'allumer a part)
    a.group = "Star"
    top = T_BASE + T_H
    a.box("Light", (0.22, 0.22, 1.4), (0, 0, top + 0.2))
    D.star(a, "Light", (0, 0, top + 1.45), 1.15, 0.48, 0.35)
    a.group = None
    markers["Star"] = ((0.0, 0.0, top + 1.45), None)
    # cadeaux au pied
    gifts = [(-2.6, 5.4, 2.0, 1.6, 1.6, "Red", "Yellow"), (0.6, 6.1, 1.5, 1.5, 1.2, "PisteBlue", "Yellow"),
             (3.2, 5.0, 1.8, 1.4, 1.9, "PisteGreen", "Red"), (5.3, 2.4, 1.4, 1.4, 1.3, "Yellow", "Red"),
             (-5.4, 2.6, 1.7, 1.7, 1.4, "PisteBlue", "Yellow"), (-4.6, -3.6, 1.6, 1.4, 1.7, "Red", "Yellow"),
             (2.4, -5.4, 1.8, 1.8, 1.5, "PisteGreen", "Yellow"), (5.6, -2.0, 1.3, 1.5, 1.1, "Red", "Yellow")]
    gifts = [(x * 0.74, y * 0.74, w * 0.85, d * 0.85, h * 0.85, b, r) for (x, y, w, d, h, b, r) in gifts]
    for (x, y, w, d, h, body, rib) in gifts:
        ang = math.atan2(y, x)
        rot = (0, 0, ang)
        a.box(body, (w, d, h), (x, y, h / 2 + 0.25), rot=rot)
        a.box(rib, (w + 0.04, 0.24, h + 0.04), (x, y, h / 2 + 0.25), rot=rot)
        a.box(rib, (0.5, 0.5, 0.35), (x, y, h + 0.4), rot=(0, 0, ang + R(45)))
    markers["Gifts"] = ((0.0, 4.6, 0.0), (0, 1, 0))
    cols.add("Trunk", (-1.4, -1.4, 0), (1.4, 1.4, 12.0))
    cols.add("Gifts", (-5.2, -5.2, 0), (5.2, 5.2, 1.0))
    exp = D.center_anchor(a)
    return dict(cols=cols, markers=markers, expect=exp, hidden_groups=[],
                groups_doc=["Ampoules en 3 MeshParts du bas vers le haut : `…_Garland1_Light`, `_Garland2_Light`, "
                            "`_Garland3_Light` (22 ampoules chacune), puis l'étoile `…_Star_Light`. Allumage en cascade "
                            "possible (0,3 s d'écart) ; éteintes = SmoothPlastic sombre posé par le code.",
                            "Guirlande dorée en spirale (`_Yellow`, avec les boules dorées et les rubans des cadeaux), "
                            "boules rouges (`_Red`) et bleues (`_PisteBlue`), 8 cadeaux au pied.",
                            "Lumières : 1 PointLight chaude à `Star` (+ au plus 1 à `Garland_2` le soir)."])


# ================================================================================================ banc en rondin, feu
BENCH_L = 6.4


def log_bench(a, c, ang, cols=None, markers=None, tag="", look_to=None):
    """Banc en rondin : demi-tronc ecorce, assise rabotee, 2 pieds en souche, neige au bout."""
    cx, cy = c
    d = Vector((math.cos(ang), math.sin(ang), 0))
    side = Vector((-d.y, d.x, 0))
    base = Vector((cx, cy, 1.4)) - d * (BENCH_L / 2)
    a.cyl("Bark", 0.78, BENCH_L, tuple(base), rot=(0, R(90), ang), seg=10)
    a.box("WoodLight", (BENCH_L - 0.3, 1.2, 0.3), (cx, cy, 2.2), rot=(0, 0, ang), grain=tuple(d))
    for sgn in (-1, 1):
        p = Vector((cx, cy, 0)) + d * (sgn * (BENCH_L / 2 - 1.1))
        a.cyl("Bark", 0.6, 0.9, tuple(p), seg=8, r2=0.55)
    end = Vector((cx, cy, 2.45)) + d * (BENCH_L / 2 - 0.65)
    a.box("Snow", (0.9, 1.05, 0.28), tuple(end), rot=(0, 0, ang), bevel=0.1, smooth=True)
    if cols is not None:
        cols.add_c(f"Bench{tag}", (cx, cy, 1.18), (BENCH_L, 1.7, 2.36), rotz=ang)
    if markers is not None:
        for k, sgn in enumerate((-1, 1)):
            p = Vector((cx, cy, 2.35)) + d * (sgn * 1.7)
            look = (Vector(look_to) - p) if look_to else side
            look.z = 0
            markers[f"Seat{tag}_{k + 1}"] = (tuple(p), tuple(look.normalized()))


def build_bench(a):
    cols, markers = V.Cols(), {}
    log_bench(a, (0, 0), 0.0, cols, markers, look_to=(0, 6, 2.35))
    return dict(cols=cols, markers=markers, expect=D.center_anchor(a),
                groups_doc=["Banc en rondin de 6,4 studs (1,8 m), assise à 2,35 studs ; 2 places `Seat_1`, `Seat_2` "
                            "(regard vers l'avant, −Z Roblox)."])


def build_campfire(a):
    cols, markers = V.Cols(), {}
    rnd = random.Random(1216)
    a.cyl("Concrete", 2.4, 0.08, (0, 0, 0), seg=12)                                       # cendres, terre battue
    for i in range(14):                                                                   # cercle de pierres
        ang = 2 * math.pi * i / 14 + rnd.uniform(-0.08, 0.08)
        c = Vector((math.cos(ang), math.sin(ang), 0)) * 2.55
        tdir = Vector((-math.sin(ang), math.cos(ang), 0))
        rdir = Vector((math.cos(ang), math.sin(ang), 0))
        pts = []
        for _ in range(9):
            u, v, w = rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0, 1)
            p = c + tdir * (u * 0.55) + rdir * (v * 0.42) + Vector((0, 0, w * rnd.uniform(0.45, 0.75)))
            pts.append(tuple(p))
        pts.append(tuple(c + Vector((0, 0, -0.05))))
        a.hull("Rock", pts)
    for i in range(5):                                                                    # buches en tipi
        ang = 2 * math.pi * i / 5 + 0.3
        p0 = Vector((math.cos(ang), math.sin(ang), 0)) * 1.45 + Vector((0, 0, 0.15))
        a.beam("Bark", tuple(p0), (0.15 * math.cos(ang), 0.15 * math.sin(ang), 2.3), 0.42, 0.42)
    for ang in (0.9, 3.6):                                                                # buches couchees
        d = Vector((math.cos(ang), math.sin(ang), 0))
        a.beam("Bark", tuple(d * -1.1 + Vector((0, 0, 0.3))), tuple(d * 1.1 + Vector((0, 0, 0.3))), 0.5, 0.5)
    a.group = "Flame"                                                                      # braises et flammes (Neon)
    a.cone("Light", 1.05, 0.45, (0, 0, 0.08), seg=8, star=0.3)
    for (x, y, r, h, tw) in ((0, 0, 0.62, 2.6, 0.0), (0.35, 0.2, 0.4, 1.8, 0.7), (-0.3, -0.25, 0.42, 1.9, 1.3)):
        a.cone("Light", r, h, (x, y, 0.35), seg=6, star=0.35, twist=tw)
    a.group = None
    markers["Fire"] = ((0.0, 0.0, 1.2), None)
    markers["Smoke_1"] = ((0.0, 0.0, 3.2), None)
    for k, ang in enumerate((R(140), R(220))):                    # 2 bancs tangents cote -X (plan precis : feu et 2 bancs)
        c = Vector((math.cos(ang), math.sin(ang), 0)) * 5.3
        log_bench(a, (c.x, c.y), ang + R(90), cols, markers, tag=f"_{k + 1}", look_to=(0, 0, 2.35))
    cols.add("FireRing", (-3.1, -3.1, 0), (3.1, 3.1, 1.0))
    return dict(cols=cols, markers=markers, expect=D.center_anchor(a), hidden_groups=[],
                groups_doc=["Braises et flammes : `…_Flame_Light` (Neon chaud, 1 MeshPart) ; le vrai feu vient du code au "
                            "repère `Fire` (Fire ou ParticleEmitter, PointLight orangée Range 16, scintillement figé en "
                            "« réduire les mouvements ») ; fumée à `Smoke_1`.",
                            "2 bancs en rondins côté −X local (`Bench_1`, `Bench_2` en collision), 4 places "
                            "`Seat_<banc>_<1|2>` tournées vers le feu (PNJ assis, chocolat chaud). Côté +X local ouvert : "
                            "à tourner vers le sapin."])


# ================================================================================================ buvette
def build_buvette(a):
    cols, markers = V.Cols(), {}
    X0, X1 = -6.6, 6.6            # poteaux
    YF, YK = 3.5, -4.5            # facade (poteaux avant), fond
    YC, W0 = (YF + YK) / 2, (YF - YK) / 2
    ZE = 10.0                     # sous-face du toit au droit des poteaux
    # plancher et poteaux, sablieres, entraits
    bxs(a, "WoodLight", X0 - 0.6, YK - 0.5, 0, X1 + 0.6, YF + 0.3, 0.5, grain=(1, 0, 0))
    for x in (X0, X1):
        for y in (YF, YK):
            bxs(a, "Timber", x - 0.5, y - 0.5, 0.5, x + 0.5, y + 0.5, ZE, grain=(0, 0, 1))
        bxs(a, "Timber", x - 0.45, YK - 0.6, ZE - 0.8, x + 0.45, YF + 0.6, ZE)
    for y in (YF, YK):
        bxs(a, "Timber", X0 - 0.7, y - 0.45, ZE - 0.8, X1 + 0.7, y + 0.45, ZE)
    for x, s in ((X0, 1), (X1, -1)):                                                       # aisseliers de facade
        a.beam("Timber", (x, YF + 0.1, ZE - 3.0), (x + s * 2.2, YF + 0.1, ZE - 0.7), 0.45, 0.45)
    zu, top = D.roof_x(a, X0 - 1.1, X1 + 1.1, YC, 6.6, ZE, W0, 33.0, thick=0.4, snow=1.1, snow_ext=0.35, ridge_r=0.62)
    for x in (X0, X1):
        D.gable_x(a, "WoodDark", x - 0.2, x + 0.2, YC, W0 + 0.5, ZE, zu(0) - 0.05)
    # mur du fond, mur droit plein, muret gauche (comptoir lateral)
    bxs(a, "WoodDark", X0, YK - 0.25, 0.5, X1, YK + 0.2, ZE - 0.8)
    bxs(a, "WoodDark", X1 - 0.2, YK, 0.5, X1 + 0.25, YF, ZE - 0.8, grain=(0, 1, 0))
    bxs(a, "WoodDark", X0 - 0.25, YK, 0.5, X0 + 0.2, YF - 0.5, 3.7, grain=(0, 1, 0))
    bxs(a, "WoodLight", X0 - 0.9, YK + 0.2, 3.7, X0 + 0.4, YF - 0.3, 4.0)
    # comptoir de facade (bar 1,05 m), plateau, plinthe
    bxs(a, "WoodDark", X0 + 0.6, YF + 0.1, 0.5, X1 - 0.6, YF + 0.9, 3.6)
    bxs(a, "WoodLight", X0 + 0.3, YF - 0.2, 3.6, X1 - 0.3, YF + 1.5, 3.95)
    bxs(a, "Timber", X0 + 0.5, YF + 0.85, 0.5, X1 - 0.5, YF + 1.05, 0.9)
    # plan de travail du fond, etageres, bouteilles, tasses, fontaine a chocolat
    bxs(a, "WoodDark", X0 + 0.4, YK + 0.2, 0.5, X1 - 0.4, YK + 1.6, 3.2)
    bxs(a, "WoodLight", X0 + 0.3, YK + 0.2, 3.2, X1 - 0.3, YK + 1.8, 3.5)
    rnd = random.Random(1217)
    for k, z in enumerate((4.8, 6.6, 8.3)):
        bxs(a, "WoodLight", X0 + 0.8, YK + 0.2, z, X1 - 0.8, YK + 1.25, z + 0.2)
        for xx in (X0 + 1.3, X1 - 1.3):
            bxs(a, "Iron", xx - 0.08, YK + 0.2, z - 0.5, xx + 0.08, YK + 1.0, z)
        for i in range(7):
            x = X0 + 1.6 + i * (X1 - X0 - 3.2) / 6 + rnd.uniform(-0.2, 0.2)
            if k < 2:
                a.cyl("GlassDark", 0.22, 0.95, (x, YK + 0.75, z + 0.2), seg=6, r2=0.18)
            else:
                a.cyl("White", 0.3, 0.45, (x, YK + 0.75, z + 0.2), seg=6)
    a.cyl("Iron", 0.85, 1.7, (3.6, YK + 1.0, 3.5), seg=8, r2=0.75)
    a.cone("Iron", 0.8, 0.4, (3.6, YK + 1.0, 5.2), seg=8)
    markers["Steam"] = ((3.6, YK + 1.0, 5.9), None)
    for x in (-3.6, -2.7, 1.2, 2.2):
        a.cyl("White", 0.3, 0.45, (x, YF + 0.5, 3.95), seg=6)
    # enseigne vierge (SurfaceGui du jeu), lanternes, poele et conduit, guirlande d'avant-toit
    sc = V.sign_board(a, (0.0, YF + 0.75, ZE - 1.75), 6.0, 1.6, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    for x, s in ((X0, -1), (X1, 1)):
        a.beam("Iron", (x + s * 0.5, YF, ZE - 1.9), (x + s * 1.4, YF, ZE - 1.9), 0.12, 0.12)
        c = V.lantern(a, (x + s * 1.3, YF, ZE - 3.6), s=1.1, light_key="Glass")
        markers[f"Lights_{1 if s < 0 else 2}"] = (c, None)
    px, py = 4.6, YK + 0.9
    a.cyl("Iron", 0.32, zu(abs(py - YC)) + 1.4 - 3.5 + 2.2, (px, py, 3.5), seg=8)
    zt = 3.5 + zu(abs(py - YC)) + 1.4 - 3.5 + 2.2
    a.cone("Iron", 0.6, 0.45, (px, py, zt), seg=8)
    markers["Smoke_1"] = ((px, py, zt + 0.8), None)
    a.group = "Garland"
    D.bulbs_on(a, D.scallops((X0 - 0.9, YC + 6.3, zu(6.4) - 0.35), (X1 + 0.9, YC + 6.3, zu(6.4) - 0.35), 5, 4, 0.45), r=0.2)
    a.group = None
    # cabanon (reserve) a droite, toit en appentis enneige, porte
    S0, S1, SY0, SY1 = X1 + 0.3, X1 + 4.6, YK - 0.2, YK + 5.2
    bxs(a, "WoodDark", S0, SY0, 0, S1, SY1, 7.0, grain=(0, 0, 1))
    bxs(a, "Timber", S0 + 1.1, SY1, 0.1, S1 - 1.1, SY1 + 0.15, 5.4, grain=(0, 0, 1))
    bxs(a, "Iron", S1 - 1.6, SY1 + 0.1, 2.6, S1 - 1.3, SY1 + 0.3, 3.0)
    p = R(16)
    L = (S1 - S0 + 1.2) / math.cos(p)
    cx = (S0 + S1) / 2 + 0.3
    a.box("WoodDark", (L, SY1 - SY0 + 1.0, 0.35), (cx, (SY0 + SY1) / 2, 7.55), rot=(0, p, 0), grain=(1, 0, 0))
    a.box("Snow", (L + 0.2, SY1 - SY0 + 1.3, 0.8), (cx - 0.1, (SY0 + SY1) / 2, 8.05), rot=(0, p, 0), bevel=0.25, smooth=True)
    # planche 230 : 4 tabourets de bar devant le comptoir, 2 tonneaux a gauche
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        y = YF + 2.6
        a.cyl("WoodLight", 0.62, 0.22, (x, y, 2.55), seg=8)
        for (dx, dy) in ((-0.38, -0.38), (0.38, -0.38), (-0.38, 0.38), (0.38, 0.38)):
            a.beam("WoodDark", (x + dx * 1.25, y + dy * 1.25, 0.0), (x + dx * 0.8, y + dy * 0.8, 2.55), 0.16, 0.16)
        bxs(a, "WoodDark", x - 0.5, y - 0.05, 0.9, x + 0.5, y + 0.05, 1.05)
        cols.add(f"Stool_{k + 1}", (x - 0.65, y - 0.65, 0), (x + 0.65, y + 0.65, 2.8))
    for (x, y, r, h) in ((X0 - 2.0, YF + 0.6, 1.0, 3.1), (X0 - 2.2, YF - 2.0, 0.9, 2.7)):
        D.barrel(a, (x, y, 0), r=r, h=h)
        cols.add(f"Barrel_{len(cols)}", (x - r, y - r, 0), (x + r, y + r, h))
    for c, sz in (((X0 - 1.4, YK - 1.0, 0), (1.8, 1.0, 0.6)), ((S1 + 0.6, SY1 - 1.2, 0), (1.0, 1.6, 0.55))):
        V.drift(a, c, sz, key="Snow", sub=1)
    # collisions et reperes
    cols.add("Deck", (X0 - 0.6, YK - 0.5, 0), (X1 + 0.6, YF + 0.3, 0.5))
    cols.add("Back", (X0 - 0.5, YK - 0.6, 0), (X1 + 0.5, YK + 1.8, ZE))
    cols.add("SideR", (X1 - 0.5, YK, 0), (X1 + 0.5, YF + 0.5, ZE))
    cols.add("SideL", (X0 - 0.9, YK, 0), (X0 + 0.5, YF + 0.5, 4.0))
    cols.add("Counter", (X0 + 0.3, YF - 0.2, 0), (X1 - 0.3, YF + 1.5, 3.95))
    cols.add("Shed", (S0, SY0, 0), (S1, SY1, 8.0))
    markers["Vendor"] = ((0.0, YF - 1.6, 0.5), (0, 1, 0))
    for k, x in enumerate((-4.2, -1.4, 1.4, 4.2)):
        markers[f"Order_{k + 1}"] = ((x, YF + 2.6, 2.75), (0, -1, 0))
    markers["Garland"] = ((0.0, YC + 6.3, zu(6.4) - 0.6), None)
    return dict(cols=cols, markers=markers, expect=D.center_anchor(a), hidden_groups=[],
                groups_doc=["Enseigne **vierge** `…_Sign_WoodLight` (« Buvette » et pictogramme de tasse posés par le jeu "
                            "en SurfaceGui, repère `Sign`).",
                            "Guirlande d'avant-toit `…_Garland_Light` (20 ampoules Neon) : visible par défaut ; le code "
                            "peut la cacher le jour ou en faire une amélioration.",
                            "Lanternes des poteaux : vitres `_Glass` (repères `Lights_1`, `Lights_2`), poêle : fumée à "
                            "`Smoke_1`, vapeur de la fontaine à chocolat à `Steam`.",
                            "PNJ : `Vendor` derrière le comptoir (regard vers la place), clients assis sur les 4 tabourets `Order_1` à `_4`."])


# ================================================================================================ abri de navette
def build_shelter(a):
    cols, markers = V.Cols(), {}
    X0, X1, YF, YK, ZE = -6.0, 6.0, 2.0, -2.0, 8.4      # profondeur 5 studs : tient sur le trottoir du quai (5,5)
    bxs(a, "Stone", X0 - 0.8, YK - 0.5, 0, X1 + 0.8, YF + 0.5, 0.4, bevel=0.04)
    for x in (X0, X1):
        for y in (YF, YK):
            bxs(a, "WoodLight", x - 0.4, y - 0.4, 0.4, x + 0.4, y + 0.4, ZE, grain=(0, 0, 1))
        bxs(a, "WoodLight", x - 0.35, YK - 0.6, ZE - 0.7, x + 0.35, YF + 0.6, ZE)
    for y in (YF, YK):
        bxs(a, "WoodLight", X0 - 0.6, y - 0.35, ZE - 0.7, X1 + 0.6, y + 0.35, ZE)
    for x, s in ((X0, 1), (X1, -1)):
        a.beam("WoodLight", (x, YF + 0.05, ZE - 2.6), (x + s * 1.9, YF + 0.05, ZE - 0.6), 0.4, 0.4)
    zu, top = D.roof_x(a, X0 - 1.2, X1 + 1.2, 0.0, 2.9, ZE, YF, 30.0, thick=0.35, snow=1.15, snow_ext=0.35, ridge_r=0.6)
    for x in (X0, X1):
        D.gable_x(a, "WoodDark", x - 0.15, x + 0.15, 0.0, YF + 0.4, ZE, zu(0) - 0.05)
    bxs(a, "WoodDark", X0, YK - 0.2, 0.4, X1, YK + 0.2, ZE - 0.7)                         # fond
    bxs(a, "WoodDark", X1 - 0.2, YK, 0.4, X1 + 0.2, YF - 0.9, ZE - 0.7, grain=(0, 1, 0))  # cote gauche (+X)
    bxs(a, "WoodDark", X0 - 0.2, YK, 0.4, X0 + 0.2, YK + 1.6, ZE - 0.7, grain=(0, 1, 0))  # retour cote droit
    # banc (assise bois, consoles de fer)
    bxs(a, "WoodLight", X0 + 0.8, YK + 0.2, 1.95, X1 - 0.8, YK + 1.4, 2.25)
    bxs(a, "WoodLight", X0 + 0.8, YK + 0.2, 3.0, X1 - 0.8, YK + 0.4, 3.9)
    for x in (X0 + 1.4, 0.0, X1 - 1.4):
        bxs(a, "Iron", x - 0.1, YK + 0.2, 0.4, x + 0.1, YK + 1.2, 1.95)
    # horaires (panneau vierge), lanterne
    sc = V.sign_board(a, (X1 - 0.45, 0.2, 5.0), 2.4, 2.2, t=0.2, snow=False)
    markers["Timetable"] = (sc, (0, 1, 0))
    sc2 = V.sign_board(a, (-2.6, YK + 0.35, 5.6), 3.0, 1.6, t=0.2, snow=False)
    markers["Map"] = (sc2, (0, 1, 0))
    # couche `Decor` (niveau 7 de l'arche, « abri décoré ») : lanterne, guirlande d'avant-toit, 2 petits sapins en bac
    a.group = "Decor"
    c = V.lantern(a, (0.0, YF, ZE - 2.25), s=1.0, light_key="Glass")
    bxs(a, "Iron", -0.06, YF - 0.06, ZE - 0.75, 0.06, YF + 0.06, ZE - 0.7 + 0.0)
    markers["Lights_1"] = (c, None)
    D.bulbs_on(a, D.scallops((X0 - 0.9, YF + 0.55, ZE - 0.75), (X1 + 0.9, YF + 0.55, ZE - 0.75), 4, 4, 0.4), r=0.18)
    for x in (X0 + 1.2, X1 - 1.2):
        bxs(a, "WoodDark", x - 0.7, YF - 0.3, 0.4, x + 0.7, YF + 0.9, 1.5)
        D.fir_tiers(a, "Fir", (x, YF + 0.3, 1.5), 3.6, 0.85, tiers=4, seg=8, star_k=0.2, seed=0.3 * x)
    a.group = None
    # poteau d'arret (panneau vierge : pictogramme pose par le jeu)
    a.group = "StopSign"
    sx_, sy_ = X1 + 2.0, 0.6
    bxs(a, "WoodLight", sx_ - 0.18, sy_ - 0.18, 0, sx_ + 0.18, sy_ + 0.18, 7.2, grain=(0, 0, 1))
    bxs(a, "WoodLight", sx_ - 1.1, sy_ + 0.18, 5.2, sx_ + 1.1, sy_ + 0.38, 7.0)
    a.group = None
    a.box("Snow", (2.3, 0.5, 0.22), (sx_, sy_ + 0.28, 7.1), bevel=0.08, smooth=True)
    markers["StopSign"] = ((sx_, sy_ + 0.4, 6.1), (0, 1, 0))
    for cc, sz in (((X0 - 1.0, YK - 0.6, 0), (1.4, 0.9, 0.55)), ((X1 + 0.9, YK + 0.2, 0), (1.0, 1.4, 0.5))):
        V.drift(a, cc, sz, key="Snow", sub=1)
    cols.add("Floor", (X0 - 0.8, YK - 0.5, 0), (X1 + 0.8, YF + 0.5, 0.4))
    cols.add("Back", (X0 - 0.4, YK - 0.4, 0), (X1 + 0.4, YK + 0.25, ZE))
    cols.add("SideL", (X1 - 0.4, YK, 0), (X1 + 0.4, YF - 0.5, ZE))
    cols.add("Bench", (X0 + 0.8, YK + 0.2, 0), (X1 - 0.8, YK + 1.4, 2.25))
    for x in (X0, X1):
        cols.add(f"Post_{'R' if x < 0 else 'L'}", (x - 0.4, YF - 0.4, 0), (x + 0.4, YF + 0.4, ZE))
    cols.add("StopPost", (sx_ - 0.2, sy_ - 0.2, 0), (sx_ + 0.2, sy_ + 0.2, 7.2))
    for k, x in enumerate((-3.0, -0.5, 2.0)):
        markers[f"Wait_{k + 1}"] = ((x, YK + 0.9, 2.3), (0, 1, 0))
    markers["Stop"] = ((0.0, YF + 7.5, 0.0), (1, 0, 0))
    return dict(cols=cols, markers=markers, expect=D.center_anchor(a), hidden_groups=["Decor"],
                groups_doc=["Panneaux **vierges** : horaires `…_Sign_WoodLight` (repère `Timetable`, côté gauche) et plan "
                            "(`Map`, mur du fond) ; poteau d'arrêt `…_StopSign_WoodLight` (pictogramme du jeu, repère "
                            "`StopSign`).",
                            "Visiteurs qui attendent : `Wait_1` à `_3` (assis sur le banc) ; bord du trottoir où s'arrête "
                            "la navette : `Stop` (regard le long de la route, +X Roblox).",
                            "Couche **`Decor`** (cachée par la finition ; niveau 7 de l'arche, `StopShelter`) : lanterne "
                            "sous l'avant-toit (`Lights_1`, 1 PointLight), guirlande d'avant-toit, 2 petits sapins en bac. "
                            "Poubelle : `MET_KitStreet_Bin_Wood` existant."])


# ================================================================================================ rendus
def render(sc, built, mdir):
    allobjs = [o for b in built for o in b["objs"]]
    V.apply_preview_materials(root, allobjs)
    names = [b["name"] for b in built]
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)

    def only(name):
        for b in built:
            for o in b["objs"]:
                o.hide_render = b["name"] != name

    tmp = os.path.join(mdir, "place_tmp")
    persons = []

    def person(x, y):
        objs = V.person(extra, x, y)
        persons.append(objs)
        return objs

    def show_person(idx):
        for i, objs in enumerate(persons):
            for o in objs:
                o.hide_render = i not in idx

    # (nom, boite de cadrage, avatar, direction, objectif)
    views = [("MET_Place_BigTree_A", (-7, -7, 0), (7, 7, 34), (5.5, 6.5), (0.55, 1.0, 0.45), 40),
             ("MET_Place_Campfire_A", (-8, -7.5, 0), (4, 7.5, 4), (3.5, 3.0), (0.45, 1.0, 0.85), 40),
             ("MET_Place_LogBench_A", (-4, -1.5, 0), (4, 1.5, 3), (5.3, 0.0), (0.45, 1.0, 0.5), 40),
             ("MET_Place_Buvette_A", (-10, -6, 0), (12, 8, 16), (7.0, 7.5), (-0.45, 1.0, 0.55), 40),
             ("MET_Place_ShuttleShelter_A", (-7.5, -3.5, 0), (9, 5, 12), (3.0, 4.5), (-0.4, 1.0, 0.35), 40)]
    for i, v in enumerate(views):
        person(*v[3])
    shots = []
    for i, (nm, mn, mx, _, d, lens) in enumerate(views):
        only(nm)
        show_person([i])
        shots.append(V.render_views(root, sc, mn, mx, [(f"v{i}", d, lens)], tmp, res=(760, 760), zoom=1.05)[0])
    imgs = [D.load_np(p) for p in shots]
    D.grid([imgs[:3], imgs[3:]], os.path.join(mdir, "place_sheet.png"))
    rel = ["assets/models/debut_place/place_sheet.png"]
    # comparaison avec la planche 215 (vue haute) : recadrages et rendus sous un angle voisin
    ref = D.load_np(os.path.join(root, "assets", "references", "canva", "215_place-debut-vue-haut.jpg"))
    crops = [D.crop_frac(ref, 0.495, 0.17, 0.655, 0.65), D.crop_frac(ref, 0.29, 0.58, 0.475, 0.85),
             D.crop_frac(ref, 0.675, 0.25, 0.93, 0.62), D.crop_frac(ref, 0.735, 0.63, 0.885, 0.9)]
    cmp = []
    for i, (nm, mn, mx, d, lens) in enumerate([("MET_Place_BigTree_A", (-7, -7, 0), (7, 7, 34), (0.35, 1.0, 0.75), 40),
                                               ("MET_Place_Campfire_A", (-8, -7.5, 0), (4, 7.5, 4), (0.3, 1.0, 0.8), 40),
                                               ("MET_Place_Buvette_A", (-10, -6, 0), (12, 8, 16), (0.7, 1.0, 0.75), 40),
                                               ("MET_Place_ShuttleShelter_A", (-7.5, -3.5, 0), (9, 5, 12), (0.35, 1.0, 0.75), 40)]):
        only(nm)
        show_person([])
        cmp.append(V.render_views(root, sc, mn, mx, [(f"c{i}", d, lens)], tmp, res=(700, 700), zoom=1.05)[0])
    D.grid([crops, [D.load_np(p) for p in cmp]], os.path.join(mdir, "place_planche.png"), H=520)
    rel.append("assets/models/debut_place/place_planche.png")
    for p in shots + cmp:
        try:
            os.remove(p)
        except OSError:
            pass
    for b in built:
        for o in b["objs"]:
            o.hide_render = False
    return rel


# ================================================================================================ fiche
INVENTORY = [
    "| Élément de la planche | Existant (fichier, modèle) | État d'import | Ressemble à la planche ? | Décision |",
    "|---|---|---|---|---|",
    "| Café (planche 230 : chalet en rondins sur soubassement de pierre, balcon, terrasse à balustres et escaliers, "
    "tonneaux, bûches) | `MET_Heritage_Buvette_Ruin` → `MET_Building_Cafe_L1` / `_L2` "
    "(`assets/models/buildings/cafe_l1.fbx`, `cafe_l2.fbx`), `MET_Village_Cafe` (`village/cafe.fbx`) | Café L1/L2 : "
    "fiches 2026-12-07 (P2) ; vieille buvette : `Heritage` | Proche (chalet bois, terrasse) ; il manque le soubassement "
    "de pierre visible, le balcon à l'étage et les escaliers de la terrasse | **Gardé** (plan précis : le café est le "
    "vestige réparé) ; à reprendre plus tard si le créateur veut coller à 230 (lot à part) |",
    "| Guichet (planche 230 : cabane en planches sur socle de pierre, vitrine à 3 vitres, enseigne sur le toit, "
    "barrières de file) | `MET_Building_Counter_L1` (`kit_debut/counter_l1.fbx`), `MET_Building_TicketBooth_A`, file "
    "`MET_Lift_QueueBarrier_A` | Counter_L1 : fiche `import-debut-2026-12-10` (généré) ; TicketBooth : P1, importé | Oui "
    "(cabane à guichet, toit enneigé, vitrine) | **Gardé** |",
    "| Grand sapin décoré, cadeaux | `MET_Village_Tree` (`village/tree.fbx`, 2 466 tris, 19 MeshParts, ampoules cubiques) ; "
    "`MET_Tree_Fir_L` | Village_Tree : fiche du 2026-12-08, généré | **Non** (ampoules en cubes, pas de ruban, socle de pierre) | "
    "**Nouveau** `MET_Place_BigTree_A` |",
    "| Feu de camp + bancs en rondins | `MET_KitV_Brasero`, `MET_Decor_Bench_A`, `MET_KitV_Bench_Wood`, `MET_Prop_LogHorse_A`, "
    "`MET_Forest_Log_Fallen` | Kit village : 86 envoyés et approuvés (2026-12-09) | Non (brasero et bancs de rue) | **Nouveau** "
    "`MET_Place_Campfire_A` + `MET_Place_LogBench_A` |",
    "| Buvette (planche 230 : comptoir ouvert, étagères à bouteilles, 4 tabourets, tonneaux, lanterne, appentis) | `MET_Bld_MulledWine_A` (`buildings/mulled_wine.fbx`, importé P8, Asset "
    "96143200500462) et `_look2` | Importé dans Studio (v184) | **Non** (cabane fermée à bandeau rouge, toit d'ardoise) | "
    "**Nouveau** `MET_Place_Buvette_A` ; le stand de vin chaud reste pour la famille Shop |",
    "| Tonneaux | `MET_Prop_Barrel_A` (scan, 680 tris) | Kit village props | Oui | Gardé pour les packs ; la buvette a ses "
    "propres tonneaux légers (≈ 90 tris) |",
    "| Départ du téléski au fond | `MET_Lift_TBarStation_Bottom_Look1` (`kit_debut`), file `MET_Lift_QueueBarrier_A` | "
    "Kit début | Oui | Gardé (lot 1 : ligne fixe) |",
    "| Abri de navette (quai) | aucun (navettes : lot « navette » séparé, fiche `import-debut-navette-…`) | — | — | "
    "**Nouveau** `MET_Place_ShuttleShelter_A` |",
    "| Barrières en bois | `MET_KitV_Fence_Rail_8` (2 lisses, neige), `MET_KitV_Fence_Gate_4`, `MET_Decor_SnowFenceWood_A` | "
    "Kit village : envoyé et approuvé | Oui (lisses de bois enneigées) | **Gardé** : posées par la Config en ligne |",
    "| Sapins autour | `MET_Tree_Fir_S/M/L`, `MET_Tree_FirSnow_A/B`, `kit_vegetation` | Importés | Oui | Gardés |",
    "| Lampadaires, poubelle, rochers | `MET_KitStreet_Lamp_Alpine`, `MET_KitStreet_Bin_Wood`, `kit_forest` | Importés | Oui | "
    "Gardés |",
    "| Arche | `MET_Landmark_WelcomeArch_A` (31 × 22 studs, 828 tris) | Importé | Non (la planche 214 case 9) | **Nouveau** "
    "`MET_Landmark_WelcomeArch_B` (fiche `import-debut-arche-…`) |",
]

FICHE = dict(
    intro=["Commande : nouveau début validé (DEC-137, DEC-139), décor de la place (lot 1 Art du chiffrage) et buvette (lot 4). "
           "Références : planches **215** (place vue de haut) et **216** (depuis l'arche). L'arche dessinée sur 215 et 216 est "
           "l'ancienne : l'arche retenue est `MET_Landmark_WelcomeArch_B` (lot séparé). Planches de contrôle : "
           "`place_sheet.png` (les 5 modèles, avatar de 5 studs en rouge), `place_planche.png` (recadrages de la planche 215 "
           "au-dessus, rendus sous un angle voisin en dessous). Aucun texte, aucune marque : enseignes et panneaux vierges "
           "(SurfaceGui du jeu).",
           "",
           "Chaque modèle a son origine au sol, au centre de son emprise (repère `_Anchor` ajouté quand la forme n'est pas "
           "symétrique : la buvette, l'abri), façade vers −Z Roblox."],
    sections=[
        ("Inventaire de l'existant (assets/ et fiches d'import)", INVENTORY + [
            "",
            "Le contenu réel de `ReplicatedStorage.MET_Assets` dans le place n'a **pas** été relu (pas d'accès à Studio "
            "pour l'agent Art) : la colonne « État d'import » vient des fiches de `docs/reports`. À confirmer par le Studio "
            "Director avant l'intégration."]),
        ("Pose sur la place (plan précis du Lead, §2 ; mètres de jeu × 2,5 = studs ; +X à gauche en regardant la montagne)", [
            "- `MET_Place_BigTree_A` : (20 ; −60), au centre de la place, sur l'axe ; rayon réel 6,1 studs (≤ 6,25 = 2,5 m) "
            "avec les cadeaux ; hauteur ≈ 33 studs (9 m) avec l'étoile.",
            "- `MET_Place_Campfire_A` : (13 ; −63) ; rayon ≤ 7,5 studs (3 m) avec les **2 bancs** ; tourner le modèle pour "
            "que le côté ouvert (+X local) regarde le sapin (cran 0 : les bancs sont côté −X, vers la buvette).",
            "- `MET_Place_Buvette_A` : (−7 ; −60), **cran 18** (façade vers la place, +X) ; emprise mesurée ci-dessus, dans "
            "la réserve de 9 × 7 m (22,5 × 17,5 studs).",
            "- `MET_Place_ShuttleShelter_A` : au repère `Shelter` du quai `MET_Place_ShuttleQuay_A` (x = 8 m, sur le trottoir), "
            "façade vers la voie (cran 0 : façade vers −Z) ; emprise mesurée ci-dessus (profondeur ≤ 5,5 studs du trottoir).",
            "- `MET_Place_LogBench_A` : libre (packs « feu de camp », « arrêt décoré », bord de place).",
            "- Contrôle d'emprise réel à faire par le Lead avec son script de contrôle du plan précis."]),
        ("Monde vivant (DEC-103) : ce que le code peut brancher", [
            "- Feu : Fire ou ParticleEmitter à `Fire`, PointLight orangée (Range 16) ; fumée à `Smoke_1` ; crépitement "
            "(son) ; PNJ assis aux `Seat_*` avec une tasse.",
            "- Sapin : allumage en cascade des 3 groupes puis de l'étoile ; 1 PointLight à `Star`.",
            "- Buvette : fumée du poêle (`Smoke_1`), vapeur (`Steam`), vendeur `Vendor`, clients `Order_*`, son de tasses.",
            "- Abri : visiteurs qui attendent (`Wait_*`), lanterne `Lights_1` le soir.",
            "- Au plus 1 lumière par modèle le jour, 2 le soir (budget PS5/mobile, Art Bible §55.3) ; flammes et "
            "scintillements figés en « réduire les mouvements »."])],
    limits=["Rien n'est importé ni envoyé ; aucune capture Studio (qualités haute et basse, éclairage Realistic, à faire à "
            "l'import après le « oui » du créateur pour ce lot).",
            "Les flammes sont des cônes Neon fixes : le vrai feu animé vient du code (ParticleEmitter / Fire).",
            "La planche montre des tasses et bouteilles en détail : ici des cylindres simples (lisibles de loin seulement).",
            "Le café, le guichet, les barrières et la gare du téléski ne sont pas refaits (existants gardés).",
            "Occlusion ambiante non cuite ; neige en matière Snow (pas de texture)."])

SPECS = [dict(name="MET_Place_BigTree_A", builder=build_tree, folder="Place", budget=2500, file="bigtree"),
         dict(name="MET_Place_Campfire_A", builder=build_campfire, folder="Place", budget=2000, file="campfire"),
         dict(name="MET_Place_LogBench_A", builder=build_bench, folder="Place", budget=600, file="logbench"),
         dict(name="MET_Place_Buvette_A", builder=build_buvette, folder="Place", budget=5000, file="buvette"),
         dict(name="MET_Place_ShuttleShelter_A", builder=build_shelter, folder="Place", budget=2500, file="shuttle_shelter")]

models = V.run_pipeline(root, "model_debut_place.py", "debut_place", "Place du nouveau début (sapin, feu, bancs, buvette, abri)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="place du nouveau début",
                        category="debut_place", fiche_prefix="import", finish_prefix="finish")
for m in models:
    print(f"PLACE_CHECK {m['name']} tris={m['rr']['triangles']} meshparts={len(m['rr']['parts'])} size={m['rr']['size_studio']} "
          f"min={m['rr']['min_studs']} max={m['rr']['max_studs']}", flush=True)
