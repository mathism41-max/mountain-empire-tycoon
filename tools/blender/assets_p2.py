# assets_p2.py : lot P2, ambiance de station (nature, mobilier, equipements, signaletique).
# Proprietaire : art-blender-artist. Aucun de ces objets n'est encore dans Config/Buildings : emprises proposees
# dans les fiches, a valider par Game & Economy (prix, plafonds) et Lead Luau (catalogue).
import math, random
from met_kit import asset, R, STUD
from assets_p1 import fir, snow_drift

# =========================================================================================================
# ROCHERS
def rock(a, sx, sy, sz, n, seed, snow=0.62, flat_top=1.0):
    rnd = random.Random(seed)
    a.sharp = 28
    pts = []
    for i in range(n):
        u = rnd.uniform(-1, 1)
        th = rnd.uniform(0, 2 * math.pi)
        rr = math.sqrt(1 - u * u)
        k = rnd.uniform(0.78, 1.0)
        x, y, z = rr * math.cos(th) * k, rr * math.sin(th) * k, u * k
        z = (z + 0.35) / 1.35
        if z > 0.75:
            z = 0.75 + (z - 0.75) * flat_top
        pts.append((x * sx / 2, y * sy / 2, max(0.0, z) * sz))
    for i in range(6):  # appui au sol
        th = 2 * math.pi * i / 6 + rnd.uniform(0, 0.5)
        pts.append((math.cos(th) * sx * 0.42, math.sin(th) * sy * 0.42, 0.0))
    verts = a.hull("Rock", pts, smooth=True)
    # une subdivision + bosselage : silhouette organique, aretes franches gardees par l'angle (pas de low poly plat)
    import bmesh
    from mathutils import Vector
    bm = a.bm("Rock")
    edges = list({e for v in verts for e in v.link_edges})
    res = bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
    c = Vector((0, 0, sz * 0.4))
    for v in res["geom_inner"]:
        if isinstance(v, bmesh.types.BMVert):
            d = (v.co - c)
            d.z *= 0.5
            if d.length > 1e-6:
                v.co += d.normalized() * rnd.uniform(-0.04, 0.09) * min(sx, sy, sz)
    for f in {f for v in verts if v.is_valid for f in v.link_faces}:
        f.smooth = True
    verts = list({v for f in bm.faces for v in f.verts})
    if snow:
        zmax = max(v.co.z for v in verts)
        zc = zmax * snow
        top = [v.co.copy() for v in verts if v.co.z > zc]
        if len(top) >= 3:
            cx = sum(p.x for p in top) / len(top); cy = sum(p.y for p in top) / len(top)
            cap = [(cx + (p.x - cx) * 1.04, cy + (p.y - cy) * 1.04, p.z + 0.05 * sz / 1.5) for p in top]
            cap += [(cx + (p.x - cx) * 0.8, cy + (p.y - cy) * 0.8, zc) for p in top]
            a.hull("Snow", cap, smooth=True)

ROCK_NOTE = "Rocher à facettes franches (style réaliste stylisé), chapeau de neige séparé. Variante par rotation libre (pivot 15°) et échelle 0,8 à 1,3."
for rid, title, args in (
    ("rock_a", "Rocher moyen", (1.6, 1.3, 1.0, 30, 101)),
    ("rock_b", "Petit rocher", (0.7, 0.6, 0.45, 20, 202)),
    ("rock_c", "Gros bloc", (3.2, 2.6, 2.0, 44, 303)),
    ("rock_d", "Dalle rocheuse plate", (2.4, 1.7, 0.6, 34, 404)),
    ("rock_e", "Aiguille rocheuse", (1.1, 1.0, 2.6, 30, 505)),
):
    def _mk(ar):
        return lambda a: rock(a, *ar)
    asset(rid, "P2", "nature", f"MET_Nature_Rock_{rid[-1].upper()}", title, budget=600,
          origin="au sol, au centre", notes=[ROCK_NOTE])(_mk(args))

@asset("stump_a", "P2", "nature", "MET_Nature_Stump_A", "Souche coupée enneigée", budget=500, origin="au sol, au centre")
def stump_a(a):
    a.cyl("Bark", 0.32, 0.5, (0, 0, 0), seg=10, r2=0.27)
    for i in range(5):
        th = 2 * math.pi * i / 5 + 0.3
        a.box("Bark", (0.42, 0.14, 0.18), (math.cos(th) * 0.3, math.sin(th) * 0.3, 0.06), rot=(0, R(-14), th))
    a.cyl("WoodLight", 0.255, 0.02, (0, 0, 0.5), seg=10)
    a.cyl("Snow", 0.24, 0.07, (0.03, 0.02, 0.51), seg=10, r2=0.17)

@asset("stump_b", "P2", "nature", "MET_Nature_Stump_B", "Chandelle brisée et bûche", budget=600, origin="au sol, au centre")
def stump_b(a):
    a.cyl("Bark", 0.26, 0.6, (0, 0, 0), seg=9, r2=0.22)
    a.cone("Bark", 0.22, 0.5, (0, 0, 0.6), seg=9, star=0.45, twist=0.2)
    a.cyl("Bark", 0.17, 1.4, (0.25, 0.2, 0.17), rot=(R(90), 0, R(-35)), seg=8)
    a.cyl("WoodLight", 0.15, 0.02, (0.25, 0.2, 0.17), rot=(R(90), 0, R(-35 + 180)), seg=8)
    a.box("Snow", (1.2, 0.26, 0.08), (-0.15, 0.75, 0.33), rot=(0, 0, R(-35)), bevel=0.03, smooth=True)
    a.ico("SnowShade", 0.5, (-0.05, -0.05, 0.0), scale=(1.0, 0.9, 0.35), sub=1)

# =========================================================================================================
# VEGETATION ENNEIGEE
@asset("fir_snow_a", "P2", "vegetation", "MET_Tree_FirSnow_A", "Sapin lourdement enneigé (4,5 m)", budget=1200,
       origin="au sol, au pied du tronc", notes=["Neige épaisse sur chaque étage : forêt de crête, ambiance « après la tempête »."])
def fir_snow_a(a):
    fir(a, 4.5, 5, 61, rmul=0.3)
    a.ico("SnowShade", 0.9, (0, 0, 0), scale=(1.3, 1.3, 0.35), sub=1)

@asset("fir_snow_b", "P2", "vegetation", "MET_Tree_FirSnow_B", "Jeune sapin à demi enfoui (1,6 m)", budget=800,
       origin="au sol, au centre du monticule")
def fir_snow_b(a):
    fir(a, 1.6, 3, 71, rmul=0.36)
    a.ico("Snow", 0.7, (0, 0, 0), scale=(1.15, 1.1, 0.5), sub=2)

@asset("fir_treeline", "P2", "vegetation", "MET_Tree_FirTreeline_A", "Sapin de limite des arbres, couché par le vent (6 m)",
       budget=1000, origin="au sol, au pied du tronc",
       notes=["Silhouette étroite et penchée pour l'étage « limite des arbres » (skill alpine-environment-design)."])
def fir_treeline(a):
    fir(a, 6.0, 6, 81, rmul=0.17, lean=0.05)

# =========================================================================================================
# CLOTURES, FILETS, PIQUETS
@asset("snow_fence_wood", "P2", "decor", "MET_Decor_SnowFenceWood_A", "Ganivelle (clôture à neige en bois), module 4 m",
       budget=1200, origin="au sol, au centre du module",
       notes=["Module de 4 m (≈ 14,3 studs) le long de X ; poteaux aux deux bouts : se met bout à bout sans trou."])
def snow_fence_wood(a):
    L = 4.0
    for x in (-L / 2 + 0.05, 0, L / 2 - 0.05):
        a.cyl("Timber", 0.05, 1.45, (x, 0, 0), seg=7)
    n = 32
    for i in range(n):
        x = -L / 2 + 0.1 + i * (L - 0.2) / (n - 1)
        h = 1.15 + 0.06 * ((i * 7) % 3)
        a.box("WoodLight", (0.045, 0.018, h), (x, 0.06, h / 2 + 0.05), rot=(0, R(((i * 13) % 5 - 2) * 0.8), 0))
    for z in (0.35, 1.05):
        a.box("Iron", (L, 0.012, 0.012), (0, 0.075, z))
    a.box("SnowShade", (L, 0.7, 0.35), (0, -0.25, 0.175), bevel=0.12, smooth=True)

@asset("snow_fence_mesh", "P2", "decor", "MET_Decor_SnowFenceMesh_A", "Filet à neige orange, module 4 m", budget=600,
       origin="au sol, au centre du module")
def snow_fence_mesh(a):
    L = 4.0
    for x in (-L / 2 + 0.03, L / 2 - 0.03):
        a.cyl("Steel", 0.025, 1.35, (x, 0, 0), seg=6)
    for k in range(6):
        a.box("Orange", (L - 0.06, 0.012, 0.1), (0, 0.03, 0.25 + k * 0.18))
    for k in range(9):
        a.box("Orange", (0.03, 0.013, 1.0), (-L / 2 + 0.25 + k * 0.44, 0.03, 0.7))
    a.box("SnowShade", (L, 0.5, 0.25), (0, -0.15, 0.125), bevel=0.1, smooth=True)

@asset("safety_net", "P2", "decor", "MET_Decor_SafetyNet_A", "Filet de sécurité rouge, module 5 m", budget=1200,
       origin="au sol, au centre du module",
       notes=["Filet rouge (accent signalétique) maillé par barreaux fins, lisible de loin ; poteaux aux bouts.",
              "Module de 5 m (≈ 17,9 studs). CanCollide recommandé sur le filet (il retient les skieurs)."])
def safety_net(a):
    L, H = 5.0, 2.0
    for x in (-L / 2, 0, L / 2):
        a.cyl("Steel", 0.04, H + 0.1, (x, 0, 0), seg=8)
        a.cone("Snow", 0.05, 0.05, (x, 0, H + 0.1), seg=8)
    for k in range(7):
        a.box("Red", (L, 0.02, 0.025), (0, 0.05, 0.2 + k * (H - 0.25) / 6))
    for i in range(21):
        a.box("Red", (0.02, 0.02, H - 0.2), (-L / 2 + i * L / 20, 0.05, 0.1 + (H - 0.2) / 2))
    a.box("Red", (L, 0.04, 0.06), (0, 0.05, H - 0.02))

@asset("slalom_gate", "P2", "signage", "MET_Sign_SlalomGate_A", "Porte de slalom (piquets et banderole)", budget=500,
       collide_all=False, origin="au sol, au centre de la porte",
       notes=["`_Accent` coloré par le code (rouge ou bleu en alternance). Largeur 1,4 m (5 studs) entre piquets."])
def slalom_gate(a):
    for x in (-0.7, 0.7):
        a.cyl("Accent", 0.02, 1.8, (x, 0, 0), seg=8)
        a.cyl("White", 0.021, 0.12, (x, 0, 1.2), seg=8)
    a.box("Accent", (1.34, 0.01, 0.7), (0, 0, 1.45))
    a.box("White", (1.34, 0.012, 0.08), (0, 0, 1.2))

@asset("stake_set", "P2", "signage", "MET_Sign_Stakes_A", "Piquets de balisage (zone fermée), lot de 3 avec cordelette",
       budget=500, collide_all=False, origin="au sol, au centre du lot",
       notes=["Piquets orange et noirs reliés par une cordelette : zone hors piste, chantier, file d'attente."])
def stake_set(a):
    xs = (-1.2, 0.0, 1.2)
    for x in xs:
        a.cyl("Orange", 0.025, 1.2, (x, 0, 0), seg=8)
        for z in (0.55, 0.85):
            a.cyl("PisteBlack", 0.026, 0.12, (x, 0, z), seg=8)
        a.cone("Snow", 0.035, 0.04, (x, 0, 1.2), seg=8)
    for i in range(2):
        x0, x1 = xs[i], xs[i + 1]
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4
            z0 = 1.05 - 0.12 * math.sin(math.pi * t0); z1 = 1.05 - 0.12 * math.sin(math.pi * t1)
            xa, xb = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1
            ln = math.hypot(xb - xa, z1 - z0)
            a.box("Orange", (ln, 0.012, 0.012), ((xa + xb) / 2, 0, (z0 + z1) / 2), rot=(0, -math.atan2(z1 - z0, xb - xa), 0))

# =========================================================================================================
# SIGNALETIQUE ET MOBILIER
def arrow_board(a, z, ang, dot_key, length=0.9):
    prof = [(0, -0.09), (length - 0.15, -0.09), (length - 0.15, -0.13), (length, 0), (length - 0.15, 0.13),
            (length - 0.15, 0.09), (0, 0.09)]
    a.prism("WoodLight", prof, 0.04, (0, 0, z), rot=(R(90), 0, ang))
    cx, cy = math.cos(ang) * (length - 0.3), math.sin(ang) * (length - 0.3)
    for s in (-1, 1):
        nx, ny = -math.sin(ang) * s * 0.023, math.cos(ang) * s * 0.023
        a.cyl(dot_key, 0.055, 0.01, (cx + nx, cy + ny, z), rot=(R(-90), 0, ang + (0 if s > 0 else math.pi)), seg=10)

@asset("signpost", "P2", "signage", "MET_Sign_Directions_A", "Poteau directionnel (3 flèches à pastille de couleur)",
       budget=800, origin="au sol, au pied du poteau",
       notes=["Flèches en bois sans texte : la pastille (cercle de couleur) renvoie à la piste ; le texte éventuel sera posé "
              "par SurfaceGui côté code, en français."])
def signpost(a):
    a.box("Timber", (0.12, 0.12, 2.5), (0, 0, 1.25), bevel=0.015)
    a.cone("Timber", 0.1, 0.12, (0, 0, 2.5), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 0.09, 0.08, (0, 0, 2.53), seg=8)
    arrow_board(a, 2.15, R(10), "PisteBlue")
    arrow_board(a, 1.85, R(150), "PisteRed")
    arrow_board(a, 1.55, R(-60), "PisteGreen")
    a.ico("SnowShade", 0.3, (0, 0, 0), scale=(1, 1, 0.4), sub=1)

@asset("trash_bin", "P2", "decor", "MET_Decor_TrashBin_A", "Poubelle habillée de bois", budget=600, origin="au sol, au centre")
def trash_bin(a):
    a.cyl("WoodDark", 0.26, 0.85, (0, 0, 0), seg=12)
    for z in (0.12, 0.7):
        a.cyl("Iron", 0.27, 0.05, (0, 0, z), seg=12)
    a.cyl("Iron", 0.29, 0.06, (0, 0, 0.85), seg=12)
    a.uvsphere("Iron", 0.28, (0, 0, 0.9), scale=(1, 1, 0.35), seg=12, rings=6)
    a.box("PisteBlack", (0.22, 0.04, 0.06), (0, 0.24, 0.85))
    a.uvsphere("Snow", 0.24, (0.02, 0.01, 0.97), scale=(1, 1, 0.3), seg=10, rings=5)

@asset("ski_rack", "P2", "decor", "MET_Decor_SkiRack_A", "Râtelier à skis garni", budget=1500, origin="au sol, au centre",
       notes=["Six paires de skis et une planche de couleurs franches (repère de la location et du café)."])
def ski_rack(a):
    L = 2.4
    for x in (-L / 2, L / 2):
        a.box("WoodDark", (0.1, 0.4, 1.0), (x, 0, 0.5), bevel=0.01)
    a.box("WoodDark", (L + 0.1, 0.1, 0.1), (0, 0.12, 0.95), bevel=0.01)
    a.box("WoodDark", (L + 0.1, 0.1, 0.1), (0, 0.12, 0.3), bevel=0.01)
    a.box("Snow", (L + 0.1, 0.12, 0.05), (0, 0.12, 1.02), bevel=0.02, smooth=True)
    keys = ("Red", "PisteBlue", "Yellow", "White", "PisteGreen", "Orange")
    for i, k in enumerate(keys):
        x = -L / 2 + 0.25 + i * 0.3
        for dx in (-0.045, 0.045):
            a.box(k, (0.07, 0.022, 1.65), (x + dx, 0.24, 0.82), rot=(R(-9), 0, 0))
            a.box(k, (0.07, 0.04, 0.08), (x + dx, 0.31, 1.62), rot=(R(-40), 0, 0))
    a.box("PisteBlack", (0.27, 0.025, 1.45), (L / 2 - 0.25, 0.25, 0.72), rot=(R(-9), 0, 0), bevel=0.06)

@asset("deckchair", "P2", "decor", "MET_Decor_Deckchair_A", "Transat de terrasse", budget=600, origin="au sol, au centre",
       notes=["Toile crème à bande rouge, cadre en bois ; pour la terrasse du café (niv. 2) et les futurs hôtels."])
def deckchair(a):
    for x in (-0.3, 0.3):
        a.box("WoodLight", (0.04, 1.3, 0.04), (x, 0.0, 0.42), rot=(R(-26), 0, 0))
        a.box("WoodLight", (0.04, 0.9, 0.04), (x, -0.1, 0.28), rot=(R(38), 0, 0))
        a.box("WoodLight", (0.04, 0.05, 0.4), (x, 0.45, 0.2))
    a.box("WoodLight", (0.64, 0.04, 0.04), (0, 0.55, 0.12))
    a.box("WoodLight", (0.64, 0.04, 0.04), (0, -0.58, 0.72))
    a.box("FabricCream", (0.56, 1.2, 0.015), (0, 0.0, 0.43), rot=(R(-26), 0, 0))
    a.box("Fabric", (0.14, 1.21, 0.017), (0, 0.0, 0.431), rot=(R(-26), 0, 0))

@asset("parasol", "P2", "decor", "MET_Decor_Parasol_A", "Parasol de terrasse", budget=600, collide_all=None,
       origin="au sol, au centre du pied")
def parasol(a):
    a.cyl("Iron", 0.3, 0.08, (0, 0, 0), seg=12, r2=0.26)
    a.cyl("WoodLight", 0.028, 2.45, (0, 0, 0.08), seg=8)
    a.cone("Fabric", 1.35, 0.45, (0, 0, 2.05), seg=8, smooth=False)
    a.cone("FabricCream", 1.36, 0.16, (0, 0, 1.92), seg=8, smooth=False, rtop=1.355)
    a.cyl("WoodLight", 0.04, 0.12, (0, 0, 2.5), seg=8)
    a.cone("Snow", 0.6, 0.22, (0, 0, 2.31), seg=8, smooth=True)

@asset("bollard_light", "P2", "decor", "MET_Decor_BollardLight_A", "Borne lumineuse de cheminement", budget=400,
       origin="au sol, au centre", notes=["Bandeau `_Light` (Neon chaud) ; ajouter une PointLight faible (Range ≈ 8 studs) si besoin."])
def bollard_light(a):
    a.cyl("Iron", 0.11, 0.62, (0, 0, 0), seg=12)
    a.cyl("Light", 0.1, 0.14, (0, 0, 0.62), seg=12)
    a.cyl("Iron", 0.13, 0.06, (0, 0, 0.76), seg=12, r2=0.11)
    a.uvsphere("Snow", 0.11, (0, 0, 0.82), scale=(1, 1, 0.35), seg=10, rings=4)

@asset("snowman", "P2", "decor", "MET_Decor_Snowman_A", "Bonhomme de neige", budget=1500, origin="au sol, au centre")
def snowman(a):
    a.uvsphere("Snow", 0.42, (0, 0, 0.36), seg=14, rings=8)
    a.uvsphere("Snow", 0.31, (0, 0, 0.98), seg=14, rings=8)
    a.uvsphere("Snow", 0.22, (0, 0, 1.43), seg=12, rings=7)
    a.cone("Orange", 0.04, 0.22, (0, 0.2, 1.45), rot=(R(-90), 0, 0), seg=8)
    for s in (-1, 1):
        a.uvsphere("Iron", 0.025, (s * 0.08, 0.19, 1.52), seg=6, rings=4)
        a.box("Bark", (0.5, 0.03, 0.03), (s * 0.5, 0, 1.08), rot=(0, R(-s * 25), 0))
    for z in (0.85, 1.0, 1.15):
        a.uvsphere("Iron", 0.025, (0, 0.3 - (abs(z - 1.0)) * 0.3, z), seg=6, rings=4)
    a.cyl("Red", 0.23, 0.08, (0, 0, 1.22), seg=12)
    a.box("Red", (0.1, 0.03, 0.32), (0.12, 0.22, 1.06), rot=(R(-10), 0, R(10)))
    a.cyl("Iron", 0.22, 0.03, (0, 0, 1.6), seg=12)
    a.cyl("Iron", 0.15, 0.24, (0, 0, 1.62), seg=12)

@asset("woodpile", "P2", "decor", "MET_Decor_Woodpile_A", "Tas de bois sous abri", budget=1500, origin="au sol, au centre",
       notes=["Bûches empilées sous un petit toit de planches enneigé ; à poser contre un chalet ou une cabane."])
def woodpile(a):
    L = 1.8
    a.box("Timber", (L + 0.1, 0.6, 0.06), (0, 0, 0.03))
    rnd = random.Random(9)
    rows = (6, 5, 5, 4)
    rr = 0.11
    for j, n in enumerate(rows):
        for i in range(n):
            x = -L / 2 + rr + 0.03 + i * (2 * rr + 0.04) + (j % 2) * rr
            if x > L / 2 - rr:
                continue
            r = rr * rnd.uniform(0.85, 1.05)
            a.cyl("Bark", r, 0.55, (x, -0.275, 0.06 + rr + j * 2 * rr * 0.93), rot=(R(-90), 0, 0), seg=8)
            a.cyl("WoodLight", r * 0.85, 0.01, (x, 0.276, 0.06 + rr + j * 2 * rr * 0.93), rot=(R(-90), 0, 0), seg=8)
    for x in (-L / 2 - 0.05, L / 2 + 0.05):
        a.box("Timber", (0.08, 0.08, 1.35), (x, -0.25, 0.675))
        a.box("Timber", (0.08, 0.08, 1.15), (x, 0.25, 0.575))
    a.box("WoodDark", (L + 0.4, 0.9, 0.05), (0, 0, 1.27), rot=(R(-12), 0, 0))
    a.box("Snow", (L + 0.36, 0.86, 0.1), (0, -0.01, 1.34), rot=(R(-12), 0, 0), bevel=0.04, smooth=True)

@asset("sled_wood", "P2", "decor", "MET_Decor_SledWood_A", "Luge en bois", budget=600, origin="au sol, au centre",
       notes=["Objet de décor (luge du joueur hors prototype). Corde rouge."])
def sled_wood(a):
    for x in (-0.18, 0.18):
        a.box("WoodLight", (0.03, 0.85, 0.04), (x, -0.05, 0.02))
        a.box("WoodLight", (0.03, 0.22, 0.04), (x, 0.44, 0.1), rot=(R(45), 0, 0))
        a.box("WoodLight", (0.03, 0.12, 0.04), (x, 0.5, 0.2), rot=(R(100), 0, 0))
        for y in (-0.35, 0.0, 0.3):
            a.box("WoodDark", (0.035, 0.035, 0.2), (x, y, 0.12))
    for i in range(5):
        a.box("WoodLight", (0.46, 0.1, 0.025), (0, -0.33 + i * 0.13, 0.235), bevel=0.005)
    a.box("Fabric", (0.36, 0.015, 0.015), (0, 0.53, 0.22))
    a.box("Fabric", (0.015, 0.4, 0.015), (0.0, 0.72, 0.05), rot=(R(-12), 0, 0))

@asset("sled_plastic", "P2", "decor", "MET_Decor_SledPlastic_A", "Luge pelle en plastique rouge", budget=400,
       origin="au sol, au centre")
def sled_plastic(a):
    a.box("Red", (0.42, 0.62, 0.04), (0, 0, 0.03), bevel=0.015)
    a.box("Red", (0.42, 0.16, 0.04), (0, 0.36, 0.08), rot=(R(40), 0, 0), bevel=0.015)
    for x in (-0.2, 0.2):
        a.box("Red", (0.03, 0.62, 0.08), (x, 0, 0.07), bevel=0.01)
    a.box("PisteBlack", (0.14, 0.03, 0.02), (0, -0.2, 0.06))

@asset("flag_pole", "P2", "decor", "MET_Decor_FlagPole_A", "Mât et drapeau de la station", budget=800, origin="au sol, au pied du mât",
       notes=["Drapeau rouge à chevron blanc (motif original, évoque un sommet) ; peut porter le logo blanc de la station plus tard (DEC-006)."])
def flag_pole(a):
    a.cyl("Concrete", 0.25, 0.2, (0, 0, 0), seg=10)
    a.cyl("Steel", 0.05, 6.0, (0, 0, 0.2), seg=10, r2=0.035)
    a.uvsphere("Yellow", 0.07, (0, 0, 6.25), seg=8, rings=5)
    n, t = 6, 0.01
    verts, faces = [], []
    for i in range(n + 1):
        u = i / n
        x = 0.05 + u * 1.5
        yv = 0.09 * math.sin(u * math.pi * 1.6) * u
        z0, z1 = 5.1, 6.1 - 0.05 * u
        verts += [(x, yv, z0), (x, yv, z1), (x, yv + t, z1), (x, yv + t, z0)]
    for i in range(n):
        for k in range(4):
            b0, b1 = 4 * i, 4 * i + 4
            faces.append((b0 + k, b1 + k, b1 + (k + 1) % 4, b0 + (k + 1) % 4))
    faces.append((0, 1, 2, 3)); faces.append((4 * n + 3, 4 * n + 2, 4 * n + 1, 4 * n))
    a.faces("Fabric", verts, faces, smooth=True)
    # chevron blanc en forme de sommet (deux branches qui se rejoignent), sur chaque face
    def wave(x):
        u = (x - 0.05) / 1.5
        return 0.09 * math.sin(u * math.pi * 1.6) * u
    for s_ in (-1, 1):
        for sign in (-1, 1):
            cx = 0.75 + sign * 0.205
            y = wave(cx) + 0.004 + s_ * 0.012
            a.box("White", (0.5, 0.008, 0.09), (cx, y, 5.607), rot=(0, R(35) * sign, 0))

@asset("finish_arch", "P2", "signage", "MET_Sign_FinishArch_A", "Portique d'arrivée", budget=2500, origin="au sol, au centre du passage",
       notes=["Passage libre de 5 m (≈ 17,9 studs) × 3,3 m de haut ; bandeau à damier noir et blanc, piliers rouges.",
              "Repère visuel du bas de piste (lisible depuis la caméra de construction)."])
def finish_arch(a):
    W = 5.0
    for s in (-1, 1):
        x = s * (W / 2 + 0.25)
        a.box("Concrete", (0.8, 0.8, 0.3), (x, 0, 0.15), bevel=0.03)
        a.box("Red", (0.5, 0.5, 3.6), (x, 0, 0.3 + 1.8), bevel=0.04)
        a.box("White", (0.52, 0.52, 0.12), (x, 0, 1.4))
    a.box("White", (W + 1.0, 0.36, 0.8), (0, 0, 3.7), bevel=0.03)
    a.box("Snow", (W + 1.0, 0.34, 0.08), (0, 0, 4.13), bevel=0.03, smooth=True)
    nx = 14
    cw = (W + 0.9) / nx
    for side in (-1, 1):
        for i in range(nx):
            for j in range(2):
                if (i + j) % 2 == 0:
                    a.box("PisteBlack", (cw, 0.01, 0.2), (-(W + 0.9) / 2 + cw * (i + 0.5), side * 0.185, 3.42 + j * 0.2))
        a.box("Red", (W + 0.9, 0.01, 0.22), (0, side * 0.185, 3.9))

# =========================================================================================================
# BATIMENTS ET EQUIPEMENTS
@asset("patrol_hut", "P2", "buildings", "MET_Building_PatrolHut_A", "Cabane des pisteurs-secouristes", budget=6000,
       origin="au sol, au centre de l'emprise",
       notes=["Bardage rouge, croix blanche (code couleur du secours, Art Bible §9), barquette de secours rouge, antenne radio.",
              "Emprise proposée : 14 × 12 studs. Croix blanche simple, pas l'emblème protégé de la Croix-Rouge (croix rouge sur fond blanc)."])
def patrol_hut(a):
    W, D = 3.4, 2.8
    y1 = D / 2
    a.box("Stone", (W + 0.15, D + 0.15, 0.3), (0, 0, 0.15), bevel=0.03)
    a.box("Red", (W, D, 2.3), (0, 0, 0.3 + 1.15))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("White", (0.14, 0.14, 2.3), (sx * W / 2, sy * D / 2, 1.45))
    ridge = a.gable_roof(W, D, 2.6, 34, overhang=0.28)
    a.box("Timber", (0.95, 0.08, 1.95), (-0.9, y1 + 0.04, 0.3 + 0.975))
    a.window(0.8, y1, 1.0, 1.0, 0.9, "+Y", frame="White")
    # pastille ronde rouge a croix blanche posee sur le pan avant du toit (lisible depuis la camera de construction ;
    # forme ronde : ni drapeau, ni embleme de la Croix-Rouge)
    p = R(34)
    nrm = (0, math.sin(p), math.cos(p))
    ctr = (0.0, 0.75, 2.6 + math.tan(p) * (D / 2 - 0.75) + 0.34)
    a.cyl("Red", 0.55, 0.04, ctr, rot=(-p, 0, 0), seg=20)
    o = [ctr[i] + nrm[i] * 0.04 for i in range(3)]
    a.box("White", (0.66, 0.2, 0.02), o, rot=(-p, 0, 0))
    a.box("White", (0.2, 0.66, 0.02), o, rot=(-p, 0, 0))
    # croix sur le pignon +X
    a.box("White", (0.04, 0.8, 0.25), (W / 2 + 0.02, 0, 2.95))
    a.box("White", (0.04, 0.25, 0.8), (W / 2 + 0.02, 0, 2.95))
    a.cyl("Iron", 0.025, 2.2, (-1.2, -0.6, ridge - 0.6), seg=6)
    a.uvsphere("Red", 0.05, (-1.2, -0.6, ridge + 1.62), seg=8, rings=5)
    # barquette de secours appuyee
    a.box("Red", (0.6, 0.12, 1.9), (1.3, y1 + 0.2, 0.95), rot=(R(10), 0, 0), bevel=0.05)
    a.box("Iron", (0.62, 0.02, 0.04), (1.3, y1 + 0.27, 1.6), rot=(R(10), 0, 0))
    snow_drift(a, 0, -D / 2 - 0.12, W + 0.2, 0.35)

@asset("snow_cannon", "P2", "equipment", "MET_Equip_SnowCannon_A", "Canon à neige (ventilateur sur châssis)", budget=2500,
       origin="au sol, au centre du châssis",
       notes=["Corps jaune lisible sur la neige, buse tournée vers +Y (avant). Particules de neige à ajouter côté code (ParticleEmitter "
              "dans la pièce `_White` de la couronne de buses)."])
def snow_cannon(a):
    a.box("Iron", (1.4, 0.7, 0.12), (0, 0, 0.42))
    for s in (-1, 1):
        a.cyl("Rubber", 0.3, 0.16, (s * 0.72 - (0.16 if s > 0 else 0), 0, 0.3), rot=(0, R(90), 0), seg=14)
        a.cyl("Steel", 0.12, 0.17, (s * 0.72 - (0.17 if s > 0 else 0) + 0.0, 0, 0.3), rot=(0, R(90), 0), seg=8)
    a.box("Iron", (0.06, 0.9, 0.06), (0, 0.75, 0.25), rot=(R(-15), 0, 0))
    a.box("Steel", (0.18, 0.18, 0.9), (0, 0, 0.9))
    for s in (-1, 1):
        a.box("Steel", (0.08, 0.1, 0.55), (s * 0.62, 0, 1.4))
    a.box("Steel", (1.32, 0.16, 0.1), (0, 0, 1.15))
    el = R(25)  # elevation de la buse
    rot = (R(-90) + el, 0, 0)
    d = (0.0, math.cos(el), math.sin(el))
    n = (0.0, -math.sin(el), math.cos(el))
    b = (0.0, -0.55, 1.45)
    P = lambda t, o=0.0: (b[0], b[1] + d[1] * t + n[1] * o, b[2] + d[2] * t + n[2] * o)
    a.cyl("Yellow", 0.58, 1.3, P(0), rot=rot, seg=18)
    a.cyl("Iron", 0.56, 0.04, P(-0.04), rot=rot, seg=18)          # grille arriere
    a.cyl("Iron", 0.61, 0.1, P(1.25), rot=rot, seg=18)            # couronne avant (grille)
    a.cyl("White", 0.62, 0.07, P(1.33), rot=rot, seg=18, caps=False, smooth=True)  # rampe de buses (anneau)
    a.box("Snow", (0.7, 0.8, 0.06), P(0.6, 0.6), rot=(el, 0, 0), bevel=0.02, smooth=True)
    a.cyl("Iron", 0.06, 1.8, (0.4, -0.3, 0.06), rot=(R(-90), 0, R(30)), seg=6)
