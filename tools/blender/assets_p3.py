# assets_p3.py : lot P3, sommets lointains, rideau de montagnes d'horizon, falaise modulaire (phase 3, DEC-018).
# Proprietaire : art-blender-artist. Maillages legers en champ de hauteur ; neige attribuee par face (altitude + pente).
# Horizon v2 (2026-12-07) : relief ferme en roche + neige en surcouche (closed_relief), voir docs/ART_BIBLE.md §27.5.
# Limite Roblox : 2 048 studs par axe et par MeshPart (= 573 m) ; tout reste en dessous, a agrandir dans Studio si besoin.
import math, random, bmesh
from mathutils import Vector, noise
from met_kit import asset, R, STUD

def split_faces(a, grid_pts, quads, classify, flip=False):
    """grid_pts : liste de sommets ; quads : indices ; classify(face_pts) -> cle de palette ou None (face omise)."""
    a.recalc = False  # surface ouverte : l'ordre des sommets fixe la face visible (Roblox n'affiche qu'une face)
    buckets = {}
    for q in quads:
        if flip:
            q = tuple(reversed(q))
        pts = [grid_pts[i] for i in q]
        key = classify(pts)
        if key is None:
            continue
        b = buckets.setdefault(key, ([], []))
        base = len(b[0])
        b[0].extend(pts)
        b[1].append(tuple(range(base, base + len(q))))
    for key, (vs, fs) in buckets.items():
        a.faces(key, vs, fs, smooth=True)

def closed_relief(a, pts, tris, is_snow, lift, eps=0.001):
    """Horizon v2 (2026-12-07, correctif du rendu lointain) : RELIEF FERME + NEIGE EN SURCOUCHE.
    - RockFar = volume ferme (dessus = tous les triangles non nuls du champ de hauteur, murs verticaux sur les bords
      non nuls, fond plat a z = 0), toutes les faces vers l'exterieur : silhouette complete vue de n'importe quel cote,
      meme si le moteur simplifie le maillage ou s'il est vu de dos.
    - SnowFar = copie des triangles enneiges relevee de `lift` : posee SUR la roche (la roche reste complete dessous ;
      avant, roche et neige se partageaient la surface en pieces imbriquees, ce qui laisse des fentes si l'une est
      simplifiee independamment de l'autre).
    pts : sommets (x, y, z) ; tris : triangles deja orientes vers +Z ; is_snow(face_pts) -> bool."""
    a.recalc = False
    used = [t for t in tris if not all(pts[i][2] <= eps for i in t)]
    rock = a.bm("RockFar")
    vmap = {}

    def V(i):
        if i not in vmap:
            vmap[i] = rock.verts.new(pts[i])
        return vmap[i]

    edge_count = {}
    for t in used:
        f = rock.faces.new([V(i) for i in t])
        f.smooth = True
        for k in range(3):
            e = (t[k], t[(k + 1) % 3])
            edge_count[frozenset(e)] = edge_count.get(frozenset(e), 0) + 1
    # murs : arete de bord parcourue dans le sens du triangle (interieur a gauche) -> face (a, a_bas, b_bas, b) vers l'exterieur
    bottom = {}

    def B(i):
        if pts[i][2] <= eps:
            return V(i)
        if i not in bottom:
            x, y, _ = pts[i]
            bottom[i] = rock.verts.new((x, y, 0.0))
        return bottom[i]

    for t in used:
        for k in range(3):
            i, j = t[k], t[(k + 1) % 3]
            if edge_count[frozenset((i, j))] != 1:
                continue
            ring = []
            for v in (V(i), B(i), B(j), V(j)):
                if not ring or ring[-1] is not v:
                    ring.append(v)
            if len(ring) > 1 and ring[0] is ring[-1]:
                ring.pop()
            if len(ring) >= 3:
                rock.faces.new(ring).smooth = False
    # fond : remplissage des boucles restantes (toutes a z = 0), normales vers le bas
    rock.edges.ensure_lookup_table()
    open_edges = [e for e in rock.edges if len(e.link_faces) == 1]
    res = bmesh.ops.triangle_fill(rock, use_beauty=True, use_dissolve=False, edges=open_edges)
    for f in [g for g in res["geom"] if isinstance(g, bmesh.types.BMFace)]:
        f.smooth = False
        f.normal_update()
        if f.normal.z > 0:
            f.normal_flip()
    # surcouche de neige
    snow_faces = [t for t in used if is_snow([pts[i] for i in t])]
    if snow_faces:
        snow = a.bm("SnowFar")
        smap = {}
        for t in snow_faces:
            vs = []
            for i in t:
                if i not in smap:
                    x, y, z = pts[i]
                    smap[i] = snow.verts.new((x, y, z + lift))
                vs.append(smap[i])
            snow.faces.new(vs).smooth = True
    a.meta["horizon_v2"] = (f"relief fermé (RockFar) + neige en surcouche relevée de {lift:.2f} m (SnowFar) ; "
                            f"{len(used)} triangles de dessus, {len(snow_faces)} triangles de neige")

def face_normal(p):
    a, b, c = Vector(p[0]), Vector(p[1]), Vector(p[2])
    n = (b - a).cross(c - a)
    return n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))

def tri_quads(nx, ny):
    """Grille (nx+1) x (ny+1) -> triangles (alternance de diagonale pour des aretes plus naturelles)."""
    out = []
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            b, c, d = a + 1, a + nx + 2, a + nx + 1
            if (i + j) % 2:
                out += [(a, b, c), (a, c, d)]
            else:
                out += [(a, b, d), (b, c, d)]
    return out

# =========================================================================================================
# SOMMETS LOINTAINS (champ de hauteur = max de cones anisotropes -> aretes franches)
SNOW_LIFT = 0.006  # epaisseur de la surcouche de neige, en fraction de la taille du module (3 m pour 500 m)

def peak(a, size, cones, seed, snowline, n=40, rough=0.07):
    a.sharp = 30
    rnd = random.Random(seed)
    off = Vector((rnd.uniform(0, 100), rnd.uniform(0, 100), 0))
    pts = []
    half = size / 2
    for j in range(n + 1):
        for i in range(n + 1):
            x = -half + size * i / n
            y = -half + size * j / n
            h = 0.0
            for (px, py, ph, sl, ang, an) in cones:
                dx, dy = x - px, y - py
                ca, sa = math.cos(ang), math.sin(ang)
                u, v = dx * ca + dy * sa, -dx * sa + dy * ca
                d = math.hypot(u, v * an)
                h = max(h, ph - sl * d)
            if h > 0:
                q = Vector((x / size * 5, y / size * 5, 0)) + off
                ridged = 1.0 - abs(noise.noise(q * 2.0))            # bruit en aretes (ravines et contreforts)
                h += rough * size * (noise.noise(q) + 0.6 * ridged - 0.3) * min(1.0, h / (0.12 * size))
            r = math.hypot(x, y) / half
            h *= max(0.0, min(1.0, (1.0 - r) * 3.0))   # retombe a zero sur le bord (pas de mur coupe)
            pts.append((x, y, max(0.0, h)))
    def is_snow(p):
        zc = sum(z for _, _, z in p) / 3
        nz = face_normal(p).z
        jitter = noise.noise(Vector((p[0][0] / size * 9, p[0][1] / size * 9, 3)) + off) * 0.08 * size
        return zc > snowline + jitter and nz > 0.3
    closed_relief(a, pts, tri_quads(n, n), is_snow, SNOW_LIFT * size)

HORIZON_NOTE = ("Décor lointain sans collision : à placer à 1 500 studs ou plus du joueur, derrière le massif, "
                "dans la brume de l'Atmosphere (perspective bleutée). Matières `RockFar`/`SnowFar` en SmoothPlastic, couleurs "
                "désaturées exprès : ne pas mettre Rock/Snow (bruit de texture inutile à cette distance).")

@asset("peak_a", "P3", "horizon", "MET_Horizon_Peak_A", "Sommet lointain A : corne pyramidale", budget=4000, collide_all=False,
       origin="au sol, au centre de la base", notes=[HORIZON_NOTE, "Silhouette de corne à trois arêtes, repère visuel principal de l'horizon."])
def peak_a(a):
    S = 500.0
    peak(a, S, [(0, 0, 360, 2.0, 0.0, 1.0), (0, 0, 330, 1.25, R(20), 3.2), (0, 0, 330, 1.25, R(110), 3.0),
                (60, -40, 230, 1.6, R(-30), 1.8)], 7, 70)

@asset("peak_b", "P3", "horizon", "MET_Horizon_Peak_B", "Sommet lointain B : dôme glaciaire", budget=4000, collide_all=False,
       origin="au sol, au centre de la base", notes=[HORIZON_NOTE, "Masse large et arrondie, très enneigée (glacier) : contraste avec la corne A."])
def peak_b(a):
    S = 540.0
    peak(a, S, [(0, 0, 250, 0.95, 0.0, 1.0), (-70, 20, 270, 1.05, R(10), 1.6), (90, -10, 235, 1.0, R(-15), 1.4)], 13, 45, n=38, rough=0.05)

@asset("peak_c", "P3", "horizon", "MET_Horizon_Peak_C", "Sommet lointain C : crête dentelée", budget=4000, collide_all=False,
       origin="au sol, au centre de la base", notes=[HORIZON_NOTE, "Crête à plusieurs aiguilles, à placer de biais pour fermer une vallée."])
def peak_c(a):
    S = 540.0
    rnd = random.Random(21)
    cones = [(0, 0, 220, 1.0, R(0), 4.0)]
    for k in range(6):
        x = -200 + k * 80 + rnd.uniform(-15, 15)
        cones.append((x, rnd.uniform(-20, 20), rnd.uniform(240, 320), 2.4, R(rnd.uniform(-20, 20)), 1.3))
    peak(a, S, cones, 21, 90, rough=0.06)

# =========================================================================================================
# RIDEAU DE MONTAGNES (modules qui se raccordent bout a bout)
CURTAIN_L, CURTAIN_D = 560.0, 140.0

def edge_profile(y):
    """Profil commun des extremites (raccord A-B-A-B)."""
    t = y / CURTAIN_D
    return 110.0 * t ** 1.5

def curtain(a, seed, nx=56, ny=10):
    a.sharp = 30
    rnd = random.Random(seed)
    off = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), 0))
    cones = []
    for k in range(15):
        cones.append((-CURTAIN_L / 2 + (k + rnd.uniform(0.1, 0.9)) * CURTAIN_L / 15, rnd.uniform(CURTAIN_D * 0.45, CURTAIN_D * 1.0),
                      rnd.uniform(120, 240), rnd.uniform(2.2, 3.4)))
    pts = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = -CURTAIN_L / 2 + CURTAIN_L * i / nx
            y = CURTAIN_D * j / ny
            h = 30.0 * y / CURTAIN_D
            for (px, py, ph, sl) in cones:
                h = max(h, ph - sl * math.hypot(x - px, (y - py) * 1.3))
            q = Vector((x / 50, y / 50, 0)) + off
            h += 16 * noise.noise(q) + 10 * (1 - abs(noise.noise(q * 2.3)))
            h *= min(1.0, (y / CURTAIN_D) * 2.5) ** 0.7
            w = min(1.0, (CURTAIN_L / 2 - abs(x)) / 60.0)       # 0 aux bouts -> profil commun
            w = w * w * (3 - 2 * w)
            h = edge_profile(y) * (1 - w) + h * w
            # avant (y = 0) vers +Y Blender : on retourne Y pour que la face visible regarde +Y
            pts.append((x, CURTAIN_D - y - CURTAIN_D / 2, max(0.0, h)))
    def is_snow(p):
        zc = sum(z for _, _, z in p) / 3
        nz = face_normal(p).z
        return zc > 60 + 18 * noise.noise(Vector((p[0][0] / 40, p[0][1] / 40, 7)) + off) and nz > 0.3
    closed_relief(a, pts, [tuple(reversed(t)) for t in tri_quads(nx, ny)], is_snow, SNOW_LIFT * CURTAIN_L)

CURTAIN_NOTE = ("Module de 560 m (2 000 studs) : la limite Roblox de 2 048 studs par MeshPart est respectée. Les deux bouts ont le même "
                "profil : A et B se raccordent dans n'importe quel ordre (A-B-A-B…), en rotation 0°. Face avant vers +Y Blender (−Z Roblox) ; volume fermé depuis la v2 (dos et bouts murés).")

@asset("mountain_curtain_a", "P3", "horizon", "MET_Horizon_Curtain_A", "Rideau de montagnes d'horizon, module A", budget=2000,
       collide_all=False, origin="au sol, au centre du module", notes=[HORIZON_NOTE, CURTAIN_NOTE])
def mountain_curtain_a(a):
    curtain(a, 31)

@asset("mountain_curtain_b", "P3", "horizon", "MET_Horizon_Curtain_B", "Rideau de montagnes d'horizon, module B", budget=2000,
       collide_all=False, origin="au sol, au centre du module", notes=[HORIZON_NOTE, CURTAIN_NOTE])
def mountain_curtain_b(a):
    curtain(a, 47)

# =========================================================================================================
# FALAISE MODULAIRE (paroi verticale periodique en X : modules raccordables)
CLIFF_W, CLIFF_H = 12.0, 10.0

def cliff(a, seed, nx=20, nz=22):
    a.sharp = 30
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 2 * math.pi) for _ in range(6)]
    def depth(x, z):
        u = 2 * math.pi * (x + CLIFF_W / 2) / CLIFF_W
        d = 0.0
        d += 1.9 * math.sin(2 * u + ph[0] + z * 0.35)
        d += 1.2 * math.sin(3 * u + ph[1] - z * 0.6)
        d += 0.8 * abs(math.sin(7 * u + ph[2] + z * 0.25))     # fissures verticales
        strata = ((z + ph[3]) / 2.2) % 1.0
        d += 1.5 * (1.0 - strata) ** 3                         # vires : la paroi recule vers le haut, la neige s'y pose
        w = (math.sin(u / 2)) ** 2                            # 0 aux deux bouts -> raccord
        return d * w + 0.25 * (1 - w) * math.sin(z * 0.9)
    pts = []
    for j in range(nz + 1):
        for i in range(nx + 1):
            x = -CLIFF_W / 2 + CLIFF_W * i / nx
            u = 2 * math.pi * (x + CLIFF_W / 2) / CLIFF_W
            w = math.sin(u / 2) ** 2
            top = 1.0 + w * (0.16 * math.sin(3 * u + ph[4]) + 0.1 * math.sin(7 * u + ph[5]))   # crete dentelee
            z = CLIFF_H * j / nz * top
            lean = 0.12 * z                                   # paroi legerement inclinee vers l'arriere
            pts.append((x, 1.2 - lean + depth(x, z), z))
    quads = []
    for j in range(nz):
        for i in range(nx):
            q = j * (nx + 1) + i
            quads.append((q, q + nx + 1, q + nx + 2, q + 1))
    # sommet : bande de neige plate vers l'arriere
    top0 = nz * (nx + 1)
    base = len(pts)
    for i in range(nx + 1):
        x, y, z = pts[top0 + i]
        pts.append((x, y - 2.2, z + 0.15))
    for i in range(nx):
        quads.append((base + i, base + i + 1, top0 + i + 1, top0 + i))
    def classify(p):
        n = face_normal(p)
        if n.z > 0.45:
            return "Snow"
        return "Rock"
    tris = []
    for q in quads:
        tris += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
    split_faces(a, pts, tris, classify)

CLIFF_NOTE = ("Module de 12 m (≈ 42,9 studs) de large sur 10 m de haut : paroi périodique, A et B se raccordent sur X. Face rocheuse "
              "vers +Y Blender (−Z Roblox), dos ouvert à enfoncer dans le Terrain. Vires horizontales où la neige se pose. "
              "Collision : CollisionFidelity = Default (décomposition) si un avatar peut l'approcher, sinon CanCollide = false.")

@asset("cliff_a", "P3", "cliffs", "MET_Nature_Cliff_A", "Falaise modulaire A", budget=2000, origin="au sol, au centre du module",
       notes=[CLIFF_NOTE])
def cliff_a(a):
    cliff(a, 5)

@asset("cliff_b", "P3", "cliffs", "MET_Nature_Cliff_B", "Falaise modulaire B", budget=2000, origin="au sol, au centre du module",
       notes=[CLIFF_NOTE])
def cliff_b(a):
    cliff(a, 9)

# =========================================================================================================
# PHASE 3 (2026-12-06) : deux sommets de plus (5 silhouettes au total) et chaines lointaines tres bas poly.
@asset("peak_d", "P3", "horizon", "MET_Horizon_Peak_D", "Sommet lointain D : dents jumelles", budget=4000, collide_all=False,
       origin="au sol, au centre de la base",
       notes=[HORIZON_NOTE, "Deux pointes presque égales séparées par un col : se lit de loin comme une « porte » entre deux sommets. "
              "Grille 30 × 30 (plus léger que A à C)."])
def peak_d(a):
    peak(a, 520.0, [(-95, 0, 335, 2.1, R(10), 1.4), (100, 12, 305, 2.0, R(-12), 1.5), (0, 0, 215, 0.95, 0.0, 2.6),
                    (-30, -90, 180, 1.2, R(40), 1.6)], 33, 85, n=30, rough=0.06)

@asset("peak_e", "P3", "horizon", "MET_Horizon_Peak_E", "Sommet lointain E : massif à épaule glaciaire", budget=4000, collide_all=False,
       origin="au sol, au centre de la base",
       notes=[HORIZON_NOTE, "Épaule large et enneigée (glacier suspendu) dominée par une pyramide décalée : silhouette asymétrique, "
              "à tourner pour varier (aucune face arrière visible). Grille 30 × 30."])
def peak_e(a):
    peak(a, 540.0, [(0, 0, 205, 0.75, 0.0, 1.7), (95, -30, 340, 1.9, R(25), 1.2), (-130, 40, 235, 1.3, R(-20), 2.0)],
         57, 60, n=30, rough=0.05)

FAR_L, FAR_D = 560.0, 130.0

def far_range(a, seed, peaks, nx=40, ny=6, snowline=110.0):
    """Silhouette de chaine lointaine : crete a 75 % de la profondeur, bouts ramenes a zero (modules superposables)."""
    a.sharp = 30
    rnd = random.Random(seed)
    off = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), 0))
    pts = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = -FAR_L / 2 + FAR_L * i / nx
            t = j / ny
            ridge = 60.0
            for (px, ph, sl) in peaks:
                ridge = max(ridge, ph - sl * abs(x - px))
            q = Vector((x / 45, 0.0, 0)) + off
            ridge += 14 * noise.noise(q) + 9 * (1 - abs(noise.noise(q * 2.7)))
            prof = math.sin(0.5 * math.pi * min(1.0, t / 0.75)) ** 1.3 if t <= 0.75 else 1.0 - 0.45 * (t - 0.75) / 0.25
            w = min(1.0, (FAR_L / 2 - abs(x)) / 110.0)
            w = w * w * (3 - 2 * w)
            h = max(0.0, ridge * prof * w)
            pts.append((x, FAR_D - FAR_D * t - FAR_D / 2, h))
    def is_snow(p):
        zc = sum(z for _, _, z in p) / 3
        nz = face_normal(p).z
        if zc > snowline + 20 * noise.noise(Vector((p[0][0] / 35, p[0][1] / 35, 5)) + off) and nz > 0.25:
            return True
        # couloirs enneiges sur la face avant (bandes verticales), cotes rocheuses entre eux
        xc = sum(q[0] for q in p) / 3
        return zc > 25 and nz > 0.2 and noise.noise(Vector((xc / 16, 0.0, 9)) + off) > 0.05
    closed_relief(a, pts, [tuple(reversed(t)) for t in tri_quads(nx, ny)], is_snow, SNOW_LIFT * FAR_L)

FAR_NOTE = ("Chaîne lointaine très bas poly, vue de face seulement (face avant vers +Y Blender = −Z Roblox ; volume fermé depuis la v2, dos muré). "
            "Module de 560 m (2 000 studs, sous la limite de 2 048) ; les deux bouts retombent à zéro : on peut superposer et "
            "chevaucher les modules librement, sur deux rangs (3 000 et 5 000 studs), en alternant A et B et en les tournant de ±15°.")

@asset("far_range_a", "P3", "horizon", "MET_Horizon_FarRange_A", "Chaîne lointaine A : cinq pics", budget=1000, collide_all=False,
       origin="au sol, au centre du module", notes=[HORIZON_NOTE, FAR_NOTE])
def far_range_a(a):
    far_range(a, 71, [(-200, 230, 1.6), (-95, 290, 2.2), (10, 215, 1.5), (120, 300, 2.0), (215, 205, 1.7)])

@asset("far_range_b", "P3", "horizon", "MET_Horizon_FarRange_B", "Chaîne lointaine B : trois pics larges", budget=1000, collide_all=False,
       origin="au sol, au centre du module", notes=[HORIZON_NOTE, FAR_NOTE])
def far_range_b(a):
    far_range(a, 89, [(-150, 250, 1.3), (40, 320, 1.6), (190, 220, 1.2)], snowline=120.0)
