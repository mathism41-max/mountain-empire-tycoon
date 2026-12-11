# model_chalet_arbre.py : « chalet dans l'arbre » (demande du createur du 2026-12-11), remplace la cabane dans les arbres
# `MET_Treehouse_1/_2` (gardee, desactivee par le code). Proprietaire : art-blender-artist.
# References VALIDEES par le createur : assets/references/canva/217_chalet-dans-arbre.jpg (vue d'ambiance),
# 218_chalet-arbre-vues-techniques.jpg (face, cote, dessus : exemplaire A), 219_chalet-arbre-2-plateformes.jpg (exemplaire B).
#
# Exemplaire A (217/218) : grand sapin au tronc massif, plate-forme en L posee en diagonale (le tronc est dans l'angle
# rentrant), chalet en rondins en L a deux pignons, cheminee de pierre, balcon a balustrade sur tout le tour, consoles
# sous la plate-forme, escalier a balustrade en spirale autour du tronc depuis un palier carre au pied de l'arbre ; il
# debouche dans l'angle rentrant (encoche a ciel ouvert) ; banc, ratelier a skis, souche, lampadaire de bois.
#   MET_TreeChalet_A_Tree        etape 1 : arbre, escalier, palier, plate-forme, balustrades, consoles, objets du pied
#   MET_TreeChalet_A_Cabin_Light etape 2 : chalet en L, rondins clairs (`rough_wood`)
#   MET_TreeChalet_A_Cabin_Dark  etape 2 : chalet en L, rondins sombres (bois Roblox `Timber`)
# Exemplaire B (219) : memes pieces (arbre, spiral, balustrades) ; plate-forme basse + chalet principal, plate-forme haute
# + petit chalet, reliees par un escalier droit (voir build_tree_b / build_cabin_b).
#
# Regles : pivot = PIED DU TRONC (centre de la boite `_Anchor` commune a un exemplaire) ; racines, pied du tronc, poteaux
# jusqu'a -2 studs (pente) -> FinishImport groundOffset = -2 ; facade (vers la vallee) cote +Y Blender = -Z Roblox ;
# contremarches <= 1 stud et RAMPES de collision ; une matiere par MeshPart ; au plus 16 MeshParts et 10 000 triangles
# par exemplaire (arbre + un chalet). Aucun texte, aucune marque.
# Construction en repere « planche » puis miroir en X (mirrored) : vu de face dans le jeu (+X a gauche), la disposition
# suit les planches 218 / 219.
# Usage : blender --background --factory-startup --python tools/blender/model_chalet_arbre.py -- <racine> [--no-render]
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
SQ = 1 / math.sqrt(2)
AX = Vector((-SQ, SQ, 0.0))     # bras gauche de la plate-forme en L (vers l'avant gauche)
BX = Vector((SQ, SQ, 0.0))      # bras droit (vers l'avant droit)

# =========================================================================================================== cotes (studs)
SINK = -2.0
DZ = 22.0                       # dessus du plancher : 6,2 m
Z_LAND = 2.7                    # palier du pied (3 marches de 0,9)
R_IN, R_OUT = 3.8, 7.6          # escalier : 3,8 studs de large, colle au tronc
RC = (R_IN + R_OUT) / 2
N_HELIX = 21                    # contremarches de la spirale : (22 - 2,7) / 21 = 0,919 stud
RISE = (DZ - Z_LAND) / N_HELIX
TH_E = 540.0                    # arrivee : theta 180 (gauche du tronc), au 2e tour
SWEEP = 412.0
TH_S = TH_E - SWEEP             # 128 : depart sur le palier (avant gauche)
DTH = SWEEP / N_HELIX
K_NOTCH = 4.4                   # bords de l'encoche (angle rentrant) a 4,4 studs du tronc (en alpha / beta)
W_ARM = 16.4                    # bord exterieur de la plate-forme (alpha / beta = -16,4)
L_ARM = 7.0                     # bout des bras vers l'avant (alpha / beta = +7)
B_IN, B_OUT, B_END = 2.8, 2.2, 2.2   # balcons : cote encoche (arrivee), exterieur, bouts
D_WING = W_ARM - K_NOTCH - B_IN - B_OUT   # profondeur des ailes du chalet : 7,0
EAVE = DZ + 7.6
PITCH, OV = 38.0, 1.0
TANP = math.tan(R(PITCH))
CROWN_Z = 31.0                  # la couronne sort du toit, au-dessus de l'angle rentrant (planche 218)
TOP = 56.0
HALF = 23.5                     # boite commune 47 x 47 (le tronc au centre ; la plate-forme est en arriere)


def AB(al, be, z=0.0):
    return AX * al + BX * be + Vector((0.0, 0.0, z))


def H(th):
    """Ligne des nez de marche de la spirale (rampe) a l'angle th (deg, croissant en montant)."""
    return Z_LAND + RISE * ((th - TH_S) / DTH + 1.0)


def P(r, th, z):
    t = R(th)
    return Vector((r * math.cos(t), r * math.sin(t), z))


def tangent(th):
    t = R(th)
    return Vector((-math.sin(t), math.cos(t), 0.0))


# =========================================================================================================== outils
class Frame:
    """Repere local d'une aile ou d'un objet : x le long, y en travers, origine (cx, cy), lacet yaw (rad)."""
    def __init__(self, c, yaw):
        self.c = Vector((c[0], c[1], 0.0))
        self.yaw = yaw
        self.m = Matrix.Rotation(yaw, 3, "Z")

    def p(self, x, y, z):
        return self.c + self.m @ Vector((x, y, z))

    def v(self, x, y, z=0.0):
        return self.m @ Vector((x, y, z))


def lbox(a, key, F, mn, mx, bevel=0.0, smooth=False, grain=None):
    mn, mx = Vector(mn), Vector(mx)
    c = (mn + mx) / 2
    g = None if grain is None else tuple(F.v(*grain))
    return a.box(key, tuple(mx - mn), tuple(F.p(*c)), rot=(0, 0, F.yaw), bevel=bevel, smooth=smooth, grain=g)


def lcol(cols, F, name, mn, mx, rotx=0.0):
    mn, mx = Vector(mn), Vector(mx)
    c = (mn + mx) / 2
    cols.add_c(name, tuple(F.p(*c)), tuple(mx - mn), rotz=F.yaw, rotx=rotx)


LOG_PROF = [(-0.02, -0.45)] + [(0.37 * math.cos(R(t)), 0.45 * math.sin(R(t))) for t in (-50, -17, 17, 50)] + [(-0.02, 0.45)]


def log(a, key, p0, p1, out):
    """Rondin le long de p0 -> p1 (monde), face arriere plate contre le mur, galbe vers `out` (unitaire, horizontal).
    Sans bouchons (les bouts sont caches par les poteaux d'angle et les encadrements) : 10 triangles."""
    p0, p1 = Vector(p0), Vector(p1)
    b = a.bm(key)
    up = Vector((0, 0, 1))
    r0 = [b.verts.new(p0 + out * o + up * z) for o, z in LOG_PROF]
    r1 = [b.verts.new(p1 + out * o + up * z) for o, z in LOG_PROF]
    n = len(LOG_PROF)
    for i in range(n):
        j = (i + 1) % n
        f = b.faces.new((r0[i], r0[j], r1[j], r1[i]))
        f.smooth = i < n - 1
    a.tag(key, r0 + r1, (p1 - p0).normalized())


def logwall(a, key, F, along, fixed, s0, s1, z0, z1, out, holes, ext=(0.0, 0.0)):
    """Mur de rondins dans le repere F : along = 'x' (mur le long de x, a y = fixed) ou 'y' ; out = +1 / -1 (exterieur) ;
    holes = (sa, sb, za, zb) en coordonnee le long du mur ; ext = depassement des rondins aux 2 bouts (angles croises)."""
    z = z0 + 0.45
    k = 0
    while z < z1 - 0.2:
        cuts = sorted([h for h in holes if h[2] < z + 0.4 and h[3] > z - 0.4])
        spans, s = [], s0 - ext[0]
        for h in cuts:
            if h[0] > s:
                spans.append((s, h[0]))
            s = max(s, h[1])
        spans.append((s, s1 + ext[1]))
        for sa, sb in spans:
            if sb - sa < 0.2:
                continue
            if along == "x":
                p0, p1, o = F.p(sa, fixed, z), F.p(sb, fixed, z), F.v(0, out)
            else:
                p0, p1, o = F.p(fixed, sa, z), F.p(fixed, sb, z), F.v(out, 0)
            log(a, key, p0, p1, o)
        z += 0.9
        k += 1
    return k


def wedge(a, key, ra, rb, tha, thb, z0, z1, grain=None):
    pts = [tuple(P(r, th, z)) for r in (ra, rb) for th in (tha, thb) for z in (z0, z1)]
    vs = a.hull(key, pts)
    if grain is not None:
        a.tag(key, vs, Vector(grain))
    return vs


def slab(a, key, poly, z0, z1, grain=(1, 0, 0)):
    b = a.bm(key)
    lo = [b.verts.new(Vector((x, y, z0))) for x, y in poly]
    hi = [b.verts.new(Vector((x, y, z1))) for x, y in poly]
    n = len(poly)
    b.faces.new(list(reversed(lo)))
    b.faces.new(hi)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((lo[i], lo[j], hi[j], hi[i]))
    a.tag(key, lo + hi, Vector(grain))


def balustrade(a, p0, p1, z0, z1=None, h=3.3, every=1.8, post_every=4.2, snow=True, end_posts=(True, True)):
    """Balustrade de p0 a p1 (x, y) ; plancher de z0 a z1 (escalier) : poteaux Timber, balustres et main courante
    WoodLight, lisse basse, neige sur la main courante."""
    z1 = z0 if z1 is None else z1
    p0, p1 = Vector((p0[0], p0[1], z0)), Vector((p1[0], p1[1], z1))
    d = p1 - p0
    L = math.hypot(d.x, d.y)
    n = max(1, round(L / post_every))
    for k in range(n + 1):
        if (k == 0 and not end_posts[0]) or (k == n and not end_posts[1]):
            continue
        q = p0 + d * (k / n)
        a.bx("Timber", (q.x - 0.19, q.y - 0.19, q.z - 0.2), (q.x + 0.19, q.y + 0.19, q.z + h + 0.25), grain=(0, 0, 1))
    m = max(1, round(L / every))
    for k in range(1, m):
        q = p0 + d * (k / m)
        a.bx("WoodLight", (q.x - 0.08, q.y - 0.08, q.z + 0.35), (q.x + 0.08, q.y + 0.08, q.z + h - 0.1), grain=(0, 0, 1))
    up = Vector((0, 0, 1))
    a.beam("WoodLight", tuple(p0 + up * h), tuple(p1 + up * h), 0.3, 0.24)
    a.beam("WoodLight", tuple(p0 + up * 0.35), tuple(p1 + up * 0.35), 0.2, 0.16)
    if snow:
        a.beam("Snow", tuple(p0 + up * (h + 0.2)), tuple(p1 + up * (h + 0.2)), 0.34, 0.16)


def bal_col(cols, name, p0, p1, z0, z1=None, h=3.8):
    """Garde-corps de collision le long de p0 -> p1 (pente de z0 a z1)."""
    z1 = z0 if z1 is None else z1
    a0, a1 = Vector((p0[0], p0[1], z0)), Vector((p1[0], p1[1], z1))
    d = a1 - a0
    L = d.length
    d.normalize()
    phi = math.asin(max(-1.0, min(1.0, d.z)))
    psi = math.atan2(-d.x, d.y)
    n = Vector((math.sin(psi) * math.sin(phi), -math.cos(psi) * math.sin(phi), math.cos(phi)))
    c = (a0 + a1) / 2 + n * (h / 2 - 0.3)
    cols.add_c(name, tuple(c), (0.4, L, h), rotz=psi, rotx=phi)


def ramp_col(cols, name, pa, pb, width, thick=1.0, ext0=0.0, ext1=0.0):
    """Rampe de collision : dessus le long de pa -> pb (monde), largeur horizontale `width`."""
    pa, pb = Vector(pa), Vector(pb)
    d = pb - pa
    L = d.length
    d.normalize()
    phi = math.asin(max(-1.0, min(1.0, d.z)))
    psi = math.atan2(-d.x, d.y)
    n = Vector((math.sin(psi) * math.sin(phi), -math.cos(psi) * math.sin(phi), math.cos(phi)))
    c = (pa + pb) / 2 + d * ((ext1 - ext0) / 2) - n * (thick / 2)
    cols.add_c(name, tuple(c), (width, L + ext0 + ext1, thick), rotz=psi, rotx=phi)


def loft(a, key, rings, seg=12, furrow=0.07, seed=0.0):
    b = a.bm(key)
    prev = first = None
    for k, (z, r) in enumerate(rings):
        ring = []
        for i in range(seg):
            ang = 2 * math.pi * i / seg + seed + 0.13 * k
            rr = r * (1 - furrow if i % 2 else 1 + furrow * 0.3)
            ring.append(b.verts.new(Vector((rr * math.cos(ang), rr * math.sin(ang), z))))
        if prev:
            for i in range(seg):
                j = (i + 1) % seg
                b.faces.new((prev[i], prev[j], ring[j], ring[i])).smooth = True
        else:
            first = ring
        prev = ring
    b.faces.new(list(reversed(first)))
    b.faces.new(prev)


def lantern_post(a, cols, base, arm_dir, h=8.0, name="LampPost"):
    """Lampadaire de bois a potence, lanterne pendue (planche 217). Renvoie le centre de l'ampoule."""
    x, y = base
    a.bx("Timber", (x - 0.3, y - 0.3, SINK + 0.6), (x + 0.3, y + 0.3, h), grain=(0, 0, 1))
    a.bx("Snow", (x - 0.36, y - 0.36, h), (x + 0.36, y + 0.36, h + 0.24), bevel=0.06, smooth=True)
    d = Vector((arm_dir[0], arm_dir[1], 0)).normalized()
    tip = Vector((x, y, h - 0.6)) + d * 1.9
    a.beam("Timber", (x, y, h - 0.6), tuple(tip), 0.26, 0.3)
    a.beam("Timber", (x, y, h - 2.0), tuple(Vector((x, y, h - 0.75)) + d * 1.1), 0.18, 0.18)
    a.beam("Iron", tuple(tip - Vector((0, 0, 0.1))), tuple(tip - Vector((0, 0, 0.7))), 0.06, 0.06)
    cols.add(name, (x - 0.35, y - 0.35, 0.0), (x + 0.35, y + 0.35, h))
    return V.lantern(a, tuple(tip - Vector((0, 0, 1.95))), s=0.85)


# =========================================================================================================== arbre (commun)
def build_fir(a, rnd, crown_z, top, r0, tiers, trunk_rings, branches):
    """Grand sapin : tronc a sillons evase et enfonce, contreforts, couronne dentelee enneigee, branches basses."""
    loft(a, "Bark", trunk_rings, seg=12, furrow=0.08, seed=0.2)
    for k, ang in enumerate((10, 58, 102, 150, 196, 240, 286, 330)):          # 8 contreforts (sous les marches)
        d = Vector((math.cos(R(ang)), math.sin(R(ang)), 0))
        s = Vector((-d.y, d.x, 0))
        reach = 6.4 + 0.8 * rnd.random()
        pts = []
        for (r, ztop, w) in ((2.9, 3.1 + 0.6 * rnd.random(), 0.95), (4.2, 1.2, 0.7), (5.5, 0.35, 0.5), (reach, -0.4, 0.3)):
            for sgn in (-1, 1):
                c = d * r + s * (w * sgn)
                pts += [(c.x, c.y, ztop), (c.x, c.y, SINK)]
        a.hull("Bark", pts, smooth=True)
    span = top - crown_z
    step = span / (tiers + 0.6)
    for i in range(tiers):
        t = i / (tiers - 1)
        r = r0 * (1 - 0.76 * t) * rnd.uniform(0.95, 1.04)
        th = step * 1.9 if i < tiers - 1 else span - i * step
        zb = crown_z + i * step
        tw = rnd.uniform(0, math.pi)
        a.cone("Fir", r, th, (0, 0, zb), seg=14, star=0.26, twist=tw)
        if i < tiers - 1:                    # neige sur le haut de l'etage, lobes entre les pointes vertes
            z_a, z_b = th * 0.30, min(th * 0.9, step + 0.1)
            ra, rb = r * (1 - z_a / th), r * (1 - z_b / th)
            a.cone("Snow", ra * 1.05, z_b - z_a, (0, 0, zb + z_a + 0.05), seg=14, star=0.26, twist=tw, rtop=rb)
        else:
            a.cone("Snow", r * 0.42, th * 0.42 + 0.05, (0, 0, zb + th * 0.58 + 0.02), seg=14, star=0.26, twist=tw)
    a.cone("Fir", r0 * 0.95, 1.8, (0, 0, crown_z + 0.1), rot=(R(180), 0, 0), seg=14, star=0.26, twist=0.3)  # jupe
    for (ang, z0, rr, z1) in branches:                       # branches basses enneigees sous la plate-forme (217)
        d = Vector((math.cos(R(ang)), math.sin(R(ang)), 0))
        a.beam("Bark", tuple(d * 2.2 + Vector((0, 0, z0))), tuple(d * (rr - 2.0) + Vector((0, 0, z1 + 0.3))), 0.55, 0.5)
        for (f, sc, dz) in ((rr - 3.2, 1.0, 0.0), (rr - 1.0, 0.75, -0.35)):
            c = d * f + Vector((0, 0, z1 + dz))
            a.cone("Fir", 3.2 * sc, 1.4 * sc, tuple(c), seg=10, star=0.3, twist=ang * 0.1, scale=(1.4, 1.0, 1.0),
                   rot=(0, 0, R(ang)))
            a.cone("Snow", 2.6 * sc, 0.55 * sc, tuple(c + Vector((0, 0, 0.6 * sc))), seg=10, star=0.34,
                   twist=ang * 0.1 + 0.31, scale=(1.4, 1.0, 1.0), rot=(0, 0, R(ang)), rtop=1.1 * sc)


TRUNK_A = [(SINK, 5.2), (0.0, 4.8), (1.0, 4.0), (2.6, 3.35), (5.0, 3.05), (10.0, 2.85), (16.0, 2.7), (22.0, 2.55),
           (CROWN_Z, 2.3), (38.0, 1.6), (46.0, 0.9), (TOP - 2.0, 0.1)]


def build_spiral(a, cols, markers, land_th, steps_out=3):
    """Palier carre au pied (oriente vers land_th, deg), marches de descente, spirale de N_HELIX contremarches
    de TH_S a TH_E, balustrade exterieure, main courante interieure, limons ; collisions en rampes."""
    # --- palier du pied : secteur de la spirale (theta 100 -> TH_S) + tablier carre vers l'exterieur
    tc = land_th
    u_dir, v_dir = Vector((math.cos(R(tc)), math.sin(R(tc)), 0)), tangent(tc)
    u_out = R_OUT + 2.2
    corners = [P(R_IN, tc - 15, 0), P(R_IN, TH_S + 2, 0), P(R_OUT, TH_S + 2, 0), u_dir * u_out + v_dir * 2.7,
               u_dir * u_out - v_dir * 2.7, P(R_OUT, tc - 15, 0)]
    pts = [(c.x, c.y, z) for c in corners for z in (Z_LAND - 0.4, Z_LAND)]
    vs = a.hull("WoodLight", pts)
    a.tag("WoodLight", vs, u_dir)
    for c in (u_dir * (u_out - 0.4) + v_dir * 2.3, u_dir * (u_out - 0.4) - v_dir * 2.3, P(R_OUT - 0.4, tc - 13, 0)):
        a.bx("Timber", (c.x - 0.25, c.y - 0.25, SINK + 0.5), (c.x + 0.25, c.y + 0.25, Z_LAND - 0.4), grain=(0, 0, 1))
    # marches de descente (3 contremarches de 0,9) vers l'exterieur, joues pleines
    tread = 1.6
    for k in range(steps_out - 1):
        u0, u1 = u_out + k * tread, u_out + (k + 1) * tread
        zt = Z_LAND - (k + 1) * 0.9
        c0, c1 = u_dir * u0, u_dir * u1
        quad = [c0 + v_dir * 2.6, c1 + v_dir * 2.6, c1 - v_dir * 2.6, c0 - v_dir * 2.6]
        slab(a, "WoodLight", [(q.x, q.y) for q in quad], zt - 0.35, zt, grain=tuple(v_dir))
    u_end = u_out + (steps_out - 1) * tread
    for sgn in (-1, 1):                                       # joues (limons pleins) des marches
        c0, c1 = u_dir * (u_out - 0.2) + v_dir * 2.75 * sgn, u_dir * (u_end + 0.2) + v_dir * 2.75 * sgn
        a.beam("Timber", (c0.x, c0.y, Z_LAND - 0.5), (c1.x, c1.y, 0.2), 0.3, 1.0)
    # balustrades du palier et des marches (cote -v ; cote +v jusqu'au depart de la spirale), lanterne d'angle
    sideA0, sideA1 = u_dir * u_out - v_dir * 2.7, u_dir * (u_end + 0.3) - v_dir * 2.7
    sideB0, sideB1 = u_dir * u_out + v_dir * 2.7, u_dir * (u_end + 0.3) + v_dir * 2.7
    rim0 = P(R_OUT, tc - 15, 0)
    balustrade(a, rim0, sideA0, Z_LAND)
    balustrade(a, sideA0, sideA1, Z_LAND, 0.0, end_posts=(False, True))
    balustrade(a, sideB0, sideB1, Z_LAND, 0.0)
    balustrade(a, P(R_OUT, TH_S + 2, 0), sideB0, Z_LAND, end_posts=(True, False))
    bal_col(cols, "LandRail_1", rim0, sideA0, Z_LAND)
    bal_col(cols, "LandRail_2", sideA0, sideA1, Z_LAND, 0.0)
    bal_col(cols, "LandRail_3", sideB0, sideB1, Z_LAND, 0.0)
    bal_col(cols, "LandRail_4", P(R_OUT, TH_S + 2, 0), sideB0, Z_LAND)
    # collisions : palier (boite orientee) et rampe des marches (nez de 2,7 a 0,9, prolongee jusqu'au sol)
    mid = u_dir * ((R_IN + u_out) / 2)
    cols.add_c("Landing", (mid.x, mid.y, Z_LAND - 0.5), (2 * 2.9, u_out - R_IN + 0.6, 1.0), rotz=math.atan2(-u_dir.x, u_dir.y))
    pa = u_dir * u_out + Vector((0, 0, Z_LAND))
    slope = 0.9 / tread
    pb = u_dir * (u_out + Z_LAND / slope) + Vector((0, 0, 0.0))
    ramp_col(cols, "Steps", pb, pa, 5.4, ext1=0.0)
    markers["StairBottom"] = (tuple(u_dir * (u_end + 2.0)), tuple(-u_dir))
    # --- spirale : marches en secteur, limons, balustrade exterieure, main courante interieure, neige
    for i in range(N_HELIX - 1):
        tha, thb = TH_S + i * DTH - 0.6, TH_S + (i + 1) * DTH
        zt = Z_LAND + (i + 1) * RISE
        wedge(a, "WoodLight", R_IN, R_OUT, tha, thb, zt - 0.36, zt, grain=tuple(tangent((tha + thb) / 2)))
    nseg = 16
    dth = SWEEP / nseg
    seg = [TH_S - DTH + k * SWEEP / nseg for k in range(nseg + 1)]      # nez : Z_LAND -> DZ
    for k, (tha, thb) in enumerate(zip(seg[:-1], seg[1:])):
        for r in (R_OUT - 0.22,):                                       # limon exterieur (cote tronc : potelets)
            a.beam("Timber", tuple(P(r, tha, H(tha) - 0.85)), tuple(P(r, thb, H(thb) - 0.85)), 0.32, 0.8)
        balustrade(a, P(R_OUT + 0.1, tha, 0), P(R_OUT + 0.1, thb, 0), H(tha), H(thb), post_every=9.0,
                   end_posts=(True, k == nseg - 1), snow=False, every=1.6)
        a.beam("WoodLight", tuple(P(R_IN - 0.1, tha, H(tha) + 3.0)), tuple(P(R_IN - 0.1, thb, H(thb) + 3.0)), 0.24, 0.22)
        if k % 2 == 0:                                                  # potelets interieurs
            c = P(R_IN - 0.1, tha, 0)
            a.bx("Timber", (c.x - 0.16, c.y - 0.16, H(tha) - 0.9), (c.x + 0.16, c.y + 0.16, H(tha) + 3.15), grain=(0, 0, 1))
        e0, e1 = (0.0 if k == 0 else 0.5), (0.0 if k == nseg - 1 else 0.5)
        ramp_col(cols, f"Ramp_{k + 1}", P(RC, tha, H(tha)), P(RC, thb, H(thb)), R_OUT - R_IN + 0.5, ext0=e0, ext1=e1)
        bal_col(cols, f"RailOut_{k + 1}", P(R_OUT + 0.15, tha, 0), P(R_OUT + 0.15, thb, 0), H(tha), H(thb))
        if H(tha) > 4.0:
            bal_col(cols, f"RailIn_{k + 1}", P(R_IN - 0.15, tha, 0), P(R_IN - 0.15, thb, 0), H(tha), H(thb))
    # poteaux de soutien exterieurs (sol) pour le 1er tour, consoles vers le tronc ensuite
    for k in range(0, nseg, 2):
        th = seg[k] + 4
        h = H(th)
        c = P(R_OUT - 0.25, th, 0)
        if h < 11.0:
            a.cyl("Timber", 0.3, h - 0.9 - (SINK + 0.5), (c.x, c.y, SINK + 0.5), seg=6)
        else:
            a.beam("Timber", tuple(P(2.6, th, h - 4.2)), tuple(P(R_OUT - 0.3, th, h - 0.95)), 0.3, 0.3)
    markers["StairTop"] = (tuple(P(RC, TH_E - 4, DZ)), tuple(tangent(TH_E)))


def check_clearance(platform_has):
    """Controle : sous la plate-forme, la spirale laisse >= 6 studs (avatar 5 + structure 1) ; affiche le pire cas."""
    worst = 99.0
    th = TH_S
    while th <= TH_E - 1.5 * DTH:
        for r in (R_IN, (R_IN + R_OUT) / 2, R_OUT):
            p = P(r, th, 0)
            if platform_has(p.x, p.y):
                worst = min(worst, DZ - 1.0 - (H(th) + 5.0))
        th += 1.0
    print(f"CLEARANCE spirale sous la plate-forme : marge minimale {worst:.2f} studs (>= 0 attendu)", flush=True)
    return worst


def ab_of(x, y):
    return (-x + y) * SQ, (x + y) * SQ


def in_L(x, y):
    al, be = ab_of(x, y)
    arm1 = -W_ARM <= al <= L_ARM and -W_ARM <= be <= -K_NOTCH
    arm2 = -W_ARM <= al <= -K_NOTCH and -W_ARM <= be <= L_ARM
    return arm1 or arm2


def foot_props(a, cols, markers, crown_z):
    """Commun A / B : collisions du tronc, objets du pied (planche 217), congeres."""
    cols.add_c("Trunk_1", (0, 0, 7.0), (5.0, 5.0, 14.0))
    cols.add_c("Trunk_1b", (0, 0, 7.0), (5.0, 5.0, 14.0), rotz=R(45))
    cols.add_c("Trunk_2", (0, 0, (14.0 + crown_z) / 2), (4.4, 4.4, crown_z - 14.0))
    cols.add_c("Trunk_2b", (0, 0, (14.0 + crown_z) / 2), (4.4, 4.4, crown_z - 14.0), rotz=R(45))
    # --- objets du pied (217) : lampadaire de bois, banc, ratelier a skis (2 paires rouges), souche
    markers["Lights_1"] = (lantern_post(a, cols, (-8.9, 9.4), (0.75, -0.2)), None)
    Fb = Frame((6.6, 10.0), R(-20))                                                             # banc
    lbox(a, "WoodLight", Fb, (-2.1, -0.55, 1.5), (2.1, 0.55, 1.75), grain=(1, 0, 0))
    lbox(a, "WoodLight", Fb, (-2.1, -0.75, 2.5), (2.1, -0.6, 3.3), grain=(1, 0, 0))
    for sx in (-1.7, 1.7):
        lbox(a, "Timber", Fb, (sx - 0.18, -0.6, 0.0), (sx + 0.18, 0.55, 1.5))
        lbox(a, "Timber", Fb, (sx - 0.15, -0.75, 1.5), (sx + 0.15, -0.6, 3.35))
    lbox(a, "Snow", Fb, (-1.8, -0.45, 1.75), (0.6, 0.5, 1.95), bevel=0.06, smooth=True)
    lcol(cols, Fb, "Bench", (-2.1, -0.75, 0.0), (2.1, 0.6, 1.75))
    Fr = Frame((10.6, 5.2), R(-35))                                                             # ratelier
    for sx in (-1.8, 1.8):
        for sy in (-1, 1):
            a.beam("Timber", tuple(Fr.p(sx, sy * 0.9, -0.3)), tuple(Fr.p(sx, 0, 3.4)), 0.22, 0.22)
    a.beam("Timber", tuple(Fr.p(-1.9, 0, 3.3)), tuple(Fr.p(1.9, 0, 3.3)), 0.24, 0.24)
    a.beam("Timber", tuple(Fr.p(-1.9, 0.4, 1.0)), tuple(Fr.p(1.9, 0.4, 1.0)), 0.18, 0.18)
    for sx in (-0.7, -0.35, 0.45, 0.8):
        a.beam("Red", tuple(Fr.p(sx, 0.55, 0.0)), tuple(Fr.p(sx * 0.95, 0.2, 5.4)), 0.32, 0.06)
    lcol(cols, Fr, "SkiRack", (-2.0, -0.9, 0.0), (2.0, 0.9, 3.4))
    a.cyl("Bark", 1.1, 1.5, (9.8, -1.8, SINK + 0.6), seg=9, r2=1.0)                              # souche
    a.cyl("Snow", 1.0, 0.18, (9.8, -1.8, SINK + 0.6 + 1.5), seg=9)
    a.cyl("Timber", 0.95, 0.02, (9.8, -1.8, SINK + 0.6 + 1.49), seg=9)
    cols.add("Stump", (8.7, -2.9, 0.0), (10.9, -0.7, 1.4))
    # neige au sol et sur le balcon
    for c, s in (((3.2, -3.0, 0.0), (2.6, 2.0, 0.8)), ((-3.4, -2.6, 0.0), (2.4, 2.0, 0.7)), ((1.4, 4.2, 0.0), (2.0, 1.5, 0.6))):
        V.drift(a, c, s, key="Snow", sub=1)


# =========================================================================================================== A : etape 1
def build_tree_a(a):
    a.clip_z = SINK
    cols, markers = V.Cols(), {}
    rnd = random.Random(217)
    build_fir(a, rnd, CROWN_Z, TOP, 9.0, 7, TRUNK_A,
              branches=[(185, 16.0, 15.5, 17.0), (232, 16.5, 16.0, 17.2), (300, 18.8, 16.0, 18.4), (340, 19.2, 17.0, 19.0)])
    markers["CrownSnow"] = ((0.0, 0.0, CROWN_Z + 2.0), None)
    build_spiral(a, cols, markers, land_th=114.0)
    # --- plate-forme en L (deux bras a 45 deg), planches, poutres, solives, rives
    k, w, l = K_NOTCH, W_ARM, L_ARM
    arm1 = [AB(-w, -w), AB(l, -w), AB(l, -k), AB(-w, -k)]
    arm2 = [AB(-w, -k), AB(-k, -k), AB(-k, l), AB(-w, l)]
    for poly, g in ((arm1, AX), (arm2, BX)):
        slab(a, "WoodLight", [(p.x, p.y) for p in poly], DZ - 0.3, DZ, grain=tuple(g))
    for (pa, pb, g) in ((AB(-w + 0.3, -(w + k) / 2), AB(l - 0.3, -(w + k) / 2), AX),
                        (AB(-(w + k) / 2, -w + 0.3), AB(-(w + k) / 2, l - 0.3), BX)):           # poutres maitresses
        a.beam("Timber", tuple(pa + Vector((0, 0, DZ - 1.6))), tuple(pb + Vector((0, 0, DZ - 1.6))), 0.8, 1.2)
    t = -w + 1.2
    while t < l - 0.5:                                                                          # solives
        for (pa, pb) in ((AB(t, -w + 0.2), AB(t, -k - 0.2)), (AB(-w + 0.2, t), AB(-k - 0.2, t))):
            if t > -k - 0.5 or (pa - pb).length > 0:
                a.beam("Timber", tuple(pa + Vector((0, 0, DZ - 0.65))), tuple(pb + Vector((0, 0, DZ - 0.65))), 0.4, 0.7)
        t += 2.6
    rim = [AB(-w, -w), AB(l, -w), AB(l, -k), AB(-k, -k), AB(-k, l), AB(-w, l)]
    for i in range(len(rim)):
        pa, pb = rim[i], rim[(i + 1) % len(rim)]
        a.beam("Timber", tuple(pa + Vector((0, 0, DZ - 0.5))), tuple(pb + Vector((0, 0, DZ - 0.5))), 0.36, 1.0)
    # consoles : du tronc vers le dessous des bras (au-dessus des tetes sur la spirale, controle numerique)
    for (al, be) in ((3.0, -10.4), (-4.0, -10.4), (-10.4, -10.4), (-10.4, -4.0), (-10.4, 3.0), (-14.0, -14.0)):
        e = AB(al, be)
        th = math.degrees(math.atan2(e.y, e.x)) % 360
        r_end = e.length
        z1 = DZ - 1.7
        need = 0.0
        for turn in (0, 360):
            t2 = th + turn
            if TH_S <= t2 <= TH_E:
                need = max(need, H(t2) + 5.6)
        f = (R_IN - 2.6) / (r_end - 2.6)
        z0 = min(16.0 if need == 0 else max(14.0, (need - z1 * f) / (1 - f)), z1 - 0.8)
        a.beam("Timber", tuple(P(2.5, th, z0)), (e.x, e.y, z1), 0.5, 0.55)
        a.bx("Iron", tuple(P(2.55, th, z0 - 0.4) - Vector((0.35, 0.35, 0))), tuple(P(2.55, th, z0 + 0.4) + Vector((0.35, 0.35, 0))))
    # --- langue d'arrivee (angle rentrant) : prolonge la derniere marche jusqu'au plancher du bras gauche
    th_a = TH_E - DTH
    A_ = ab_of(*P(R_IN, th_a - 0.6, 0).xy)
    B_ = ab_of(*P(R_OUT, th_a - 0.6, 0).xy)
    C_ = ab_of(*P(R_IN, 205.0, 0).xy)
    tongue = [A_, B_, (l, B_[1]), (l, -k - 0.2), (C_[0], -k - 0.2), C_]
    slab(a, "WoodLight", [tuple(AB(*q).xy) for q in tongue], DZ - 0.3, DZ, grain=tuple(BX))
    for (q0, q1) in ((A_, B_), (C_, (C_[0], -k - 0.2))):
        a.beam("Timber", tuple(AB(*q0, DZ - 0.5)), tuple(AB(*q1, DZ - 0.5)), 0.36, 1.0)
    cols.add_c("Arrival", tuple(AB((C_[0] + l) / 2, (A_[1] - k - 0.2) / 2, DZ - 0.5)),
               (l - C_[0], A_[1] + k + 0.2, 1.0), rotz=R(135))
    ths = [th_a + t * (205.0 - th_a) / 3 for t in range(4)]
    for i in range(3):                                                    # main courante cote tronc, a plat
        p0, p1 = P(R_IN - 0.1, ths[i], 0), P(R_IN - 0.1, ths[i + 1], 0)
        balustrade(a, p0, p1, DZ, end_posts=(i == 0, True))
        bal_col(cols, f"ArrivalRail_{i + 1}", p0, p1, DZ)

    def in_tongue(x, y):
        al, be = ab_of(x, y)
        return C_[0] <= al <= l and -k - 0.2 <= be <= A_[1]
    check_clearance(lambda x, y: in_L(x, y) or in_tongue(x, y))
    # --- balustrade du balcon sur tout le tour, ouverte sur la langue d'arrivee
    inset = 0.25
    runs = [((-w + inset, -w + inset), (l - inset, -w + inset)), ((l - inset, -w + inset), (l - inset, B_[1])),
            ((C_[0] - inset, -k - inset), (-k - inset, -k - inset)), ((C_[0] - inset, C_[1]), (C_[0] - inset, -k - inset)),
            ((-k - inset, -k - inset), (-k - inset, l - inset)), ((-k - inset, l - inset), (-w + inset, l - inset)),
            ((-w + inset, l - inset), (-w + inset, -w + inset))]
    for i, (q0, q1) in enumerate(runs):
        p0, p1 = AB(*q0), AB(*q1)
        if (p1 - p0).length < 0.5:
            continue
        balustrade(a, p0, p1, DZ)
        bal_col(cols, f"Balcony_{i + 1}", p0, p1, DZ)
    # collisions du plancher (2 boites tournees de 45 deg)
    for nm, (a0, a1, b0, b1), yaw in (("Deck_1", (-w, l, -w, -k), R(135)), ("Deck_2", (-w, -k, -k, l), R(45))):
        c = AB((a0 + a1) / 2, (b0 + b1) / 2, DZ - 0.5)
        size = ((a1 - a0), (b1 - b0), 1.0) if nm == "Deck_1" else ((b1 - b0), (a1 - a0), 1.0)
        cols.add_c(nm, tuple(c), size, rotz=yaw)
    foot_props(a, cols, markers, CROWN_Z)
    markers["Lights_2"] = (V.lantern(a, tuple(AB(l - 0.25, -w + 0.25, DZ + 3.8)), s=0.8), None)
    markers["Platform"] = (tuple(AB(1.0, -5.6, DZ)), (0, 1, 0))
    V.anchor(a, (-HALF, -HALF, SINK), (HALF, HALF, TOP))
    return dict(cols=cols, markers=markers, expect=(2 * HALF, TOP - SINK, 2 * HALF), attrs={"Stage": 1},
                groups_doc=[
                    "**Grand sapin** : tronc massif à sillons (Ø 9,6 studs au pied, 5,4 studs à mi-hauteur), **8 "
                    "contreforts** et pied du tronc enfoncés jusqu'à **−2 studs**, couronne de 7 étages dentelés enneigés "
                    f"de {CROWN_Z:.0f} à {TOP:.0f} studs (Ø 18 studs à la base : elle sort du toit au-dessus de l'angle "
                    "rentrant, planche 218), 4 branches basses enneigées sous la plate-forme (planche 217).",
                    f"**Escalier en spirale** collé au tronc (rayon 3,8 à 7,6 studs) : palier carré au pied à {Z_LAND} "
                    f"studs + 3 marches, puis {N_HELIX} contremarches de **{RISE:.2f} stud** sur {SWEEP:.0f}° jusqu'au "
                    f"plancher à {DZ:.0f} studs ({DZ * U:.1f} m) ; balustrade à balustres côté extérieur, main courante "
                    "côté tronc, limons, poteaux puis consoles. Il **débouche dans l'angle rentrant** (encoche à ciel "
                    "ouvert), sur une langue de plancher au bout de l'aile longue (vue de face : à gauche).",
                    "**Plate-forme en L posée en diagonale** (planche 218) : deux bras de 12 studs de large (plancher de "
                    "≈ 27 × 27 studs sur les diagonales), poutres maîtresses, solives, rives, **6 consoles** du tronc vers "
                    "les bras ; **balcon à balustrade sur tout le tour**, ouvert à l'arrivée de l'escalier.",
                    "Au pied : **lampadaire de bois** à potence (`Lights_1`), **banc**, **râtelier** avec 2 paires de skis "
                    "rouges, **souche** enneigée ; lanterne à l'angle du balcon (`Lights_2`).",
                    "Collisions : 16 rampes `Ramp_*` (≈ 25°) + `Steps` + `Landing` + `Arrival`, garde-corps `RailOut_*`, "
                    "`RailIn_*`, `LandRail_*`, `Balcony_*` ; plancher `Deck_1/2` ; tronc en octogone ; objets du pied."])


# =========================================================================================================== A : etape 2
def window(a, F, along, fixed, out, s, w, h, z0, log_key):
    """Fenetre chaude dans un mur de rondins (repere F) : cadre, croisillon, appui enneige. Renvoie le trou."""
    def B(key, s0, s1, o0, o1, za, zb, **kw):
        if along == "x":
            lbox(a, key, F, (s0, fixed + o0 * out, za), (s1, fixed + o1 * out, zb), **kw)
        else:
            lbox(a, key, F, (fixed + o0 * out, s0, za), (fixed + o1 * out, s1, zb), **kw)
    B("Timber", s - w / 2 - 0.3, s - w / 2, -0.5, 0.55, z0 - 0.3, z0 + h + 0.3)
    B("Timber", s + w / 2, s + w / 2 + 0.3, -0.5, 0.55, z0 - 0.3, z0 + h + 0.3)
    B("Timber", s - w / 2 - 0.3, s + w / 2 + 0.3, -0.5, 0.6, z0 + h, z0 + h + 0.35)
    B("Timber", s - w / 2 - 0.45, s + w / 2 + 0.45, -0.5, 0.75, z0 - 0.45, z0 - 0.1)
    B("Glass", s - w / 2, s + w / 2, -0.2, -0.05, z0, z0 + h)
    B("Timber", s - 0.07, s + 0.07, -0.05, 0.12, z0, z0 + h)
    B("Snow", s - w / 2 - 0.35, s + w / 2 + 0.35, 0.0, 0.7, z0 - 0.12, z0 + 0.06)
    return (s - w / 2, s + w / 2, z0, z0 + h)


def wing(a, cols, F, length, depth, logk, walls, gables=(True, True), roof_ext=(0.0, 0.0), name="W", fz=DZ, wall_h=None):
    """Aile de chalet en rondins dans le repere F (x le long de l'aile, centre au milieu) : murs, poteaux d'angle,
    toit a deux pans (faitage selon x) enneige, rives, glacons, pignons a colombage. walls : dict cote -> liste
    d'ouvertures (('win', s, w, h, z0) | ('door', s, w, h)) ; cote absent = pas de mur (aile accolee)."""
    eave = fz + (EAVE - DZ if wall_h is None else wall_h)
    hx, hy = length / 2, depth / 2
    sides = {"S": ("x", -hy, -1, -hx, hx), "N": ("x", hy, 1, -hx, hx), "W": ("y", -hx, -1, -hy, hy), "E": ("y", hx, 1, -hy, hy)}
    door_at = None
    for side, opens in walls.items():
        along, fixed, out, s0, s1 = sides[side]
        holes = []
        for o in opens:
            if o[0] == "win":
                holes.append(window(a, F, along, fixed, out, o[1], o[2], o[3], fz + o[4], logk))
            elif o[0] == "open":                                    # passage vers l'aile accolee (sans cadre)
                _, s, w, h = o
                holes.append((s - w / 2, s + w / 2, fz, fz + h))
                for e in (s - w / 2, s + w / 2):
                    if along == "x":
                        lbox(a, "Timber", F, (e - 0.35, fixed - 0.5, fz), (e + 0.35, fixed + 0.5, fz + h + 0.4), grain=(0, 0, 1))
                    else:
                        lbox(a, "Timber", F, (fixed - 0.5, e - 0.35, fz), (fixed + 0.5, e + 0.35, fz + h + 0.4), grain=(0, 0, 1))
            else:
                _, s, w, h = o
                holes.append((s - w / 2, s + w / 2, fz, fz + h))
                def B(key, s0_, s1_, o0, o1, za, zb, **kw):
                    if along == "x":
                        lbox(a, key, F, (s0_, fixed + o0 * out, za), (s1_, fixed + o1 * out, zb), **kw)
                    else:
                        lbox(a, key, F, (fixed + o0 * out, s0_, za), (fixed + o1 * out, s1_, zb), **kw)
                B("Timber", s - w / 2 - 0.35, s - w / 2, -0.5, 0.6, fz, fz + h + 0.4)
                B("Timber", s + w / 2, s + w / 2 + 0.35, -0.5, 0.6, fz, fz + h + 0.4)
                B("Timber", s - w / 2 - 0.35, s + w / 2 + 0.35, -0.5, 0.65, fz + h, fz + h + 0.5)
                B("Timber", s - w / 2 - 0.2, s + w / 2 + 0.2, -0.6, 0.6, fz, fz + 0.14)
                # vantail ouvert (rabattu dedans, contre le mur)
                if along == "x":
                    lbox(a, "Timber", F, (s + w / 2 - 0.3, fixed - out * (w + 0.4), fz + 0.05), (s + w / 2 - 0.05, fixed - out * 0.4, fz + h - 0.1))
                    door_at = (F.p(s, fixed + out * 0.9, fz), F.v(0, out))
                else:
                    lbox(a, "Timber", F, (fixed - out * (w + 0.4), s + w / 2 - 0.3, fz + 0.05), (fixed - out * 0.4, s + w / 2 - 0.05, fz + h - 0.1))
                    door_at = (F.p(fixed + out * 0.9, s, fz), F.v(out, 0))
        ext = (0.55, 0.55) if along == "x" else (-0.45, -0.45)
        logwall(a, logk, F, along, fixed, s0, s1, fz, eave, out, holes, ext=ext)
        # collisions : un pan plein par troncon entre portes
        dz = [h for h in holes if h[2] <= fz + 0.01]
        cuts = sorted(dz)
        s, k = s0, 0
        for h in cuts + [(s1, s1, 0, 0)]:
            if h[0] - s > 0.3:
                k += 1
                if along == "x":
                    lcol(cols, F, f"{name}{side}_{k}", (s, fixed - 0.5, fz), (h[0], fixed + 0.5, eave))
                else:
                    lcol(cols, F, f"{name}{side}_{k}", (fixed - 0.5, s, fz), (fixed + 0.5, h[0], eave))
            s = max(s, h[1])
        for h in cuts:
            if along == "x":
                lcol(cols, F, f"{name}{side}_L{k}", (h[0], fixed - 0.5, h[3]), (h[1], fixed + 0.5, eave))
            else:
                lcol(cols, F, f"{name}{side}_L{k}", (fixed - 0.5, h[0], h[3]), (fixed + 0.5, h[1], eave))
    for (x, y) in ((-hx, -hy), (-hx, hy), (hx, -hy), (hx, hy)):              # poteaux d'angle (cachent les bouts)
        if (x < 0 and "W" not in walls and not gables[0]) or (x > 0 and "E" not in walls and not gables[1]):
            continue
        lbox(a, "Timber", F, (x - 0.4, y - 0.4, fz), (x + 0.4, y + 0.4, eave + 0.1), grain=(0, 0, 1))
    # toit
    x0, x1 = -hx - OV - roof_ext[0], hx + OV + roof_ext[1]
    span = hy + OV
    slope_len = span / math.cos(R(PITCH))
    ridge = eave + TANP * hy
    th, sn = 0.45, 1.1
    for s in (-1, 1):
        zc = ridge - TANP * span / 2
        nrm = F.v(0, s * math.sin(R(PITCH))) + Vector((0, 0, math.cos(R(PITCH))))
        base = F.p((x0 + x1) / 2, s * span / 2, zc)
        a.box("Timber", (x1 - x0, slope_len, th), tuple(base + nrm * (th / 2)), rot=(-s * R(PITCH), 0, F.yaw), bevel=0.02)
        a.box("Snow", (x1 - x0 - 0.06, slope_len - 0.04, sn), tuple(base + nrm * (th + sn / 2 - 0.01)),
              rot=(-s * R(PITCH), 0, F.yaw), bevel=0.05, smooth=True)
        cc = F.p((x0 + x1) / 2, s * span / 2, zc) + nrm * (-0.4)
        cols.add_c(f"{name}Roof_{'S' if s < 0 else 'N'}", tuple(base + nrm * 0.5), (x1 - x0, slope_len, 1.2), rotz=F.yaw,
                   rotx=-s * R(PITCH))
        # glacons sous l'egout
        ez = eave - TANP * OV
        n_ic = max(3, int((x1 - x0) / 4.2))
        for i in range(n_ic):
            t = (i + 0.5) / n_ic
            hh = 1.3 * (0.45 + 0.55 * abs(math.sin(5.3 * i + s)))
            a.cone("Snow", 0.14, hh, tuple(F.p(x0 + (x1 - x0) * t, s * (span - 0.15), ez + 0.05)), rot=(R(180), 0, 0), seg=5)
    cap_r = (th + sn) * 0.95
    a.cyl("Snow", cap_r, x1 - x0 - 0.06, tuple(F.p(x0 + 0.03, 0, ridge + th * 0.6)), rot=(0, R(90), F.yaw), seg=8)
    # pignons : triangle de rondins (cle des murs), rives epaisses, poincon et contrefiches (colombage de la planche 218)
    for gi, gx in enumerate((-hx, hx)):
        if not gables[gi]:
            continue
        sgn = -1 if gi == 0 else 1
        prof = [(-hy, eave), (hy, eave), (0, ridge)]
        a.prism(logk, prof, 0.5, tuple(F.p(gx - sgn * 0.25, 0, 0)), rot=(0, 0, F.yaw + R(90)))
        gxo = gx + sgn * (OV - 0.1)
        for s in (-1, 1):
            a.beam("Timber", tuple(F.p(gxo, s * span, eave - TANP * OV + 0.25)), tuple(F.p(gxo, 0, ridge + 0.35)), 0.32, 0.7)
        gxx = gx + sgn * 0.3
        lbox(a, "Timber", F, (gxx - 0.15, -hy, eave), (gxx + 0.15, hy, eave + 0.5), grain=(0, 1, 0))
        lbox(a, "Timber", F, (gxx - 0.15, -0.2, eave + 0.5), (gxx + 0.15, 0.2, ridge - 0.3), grain=(0, 0, 1))
        for s in (-1, 1):
            a.beam("Timber", tuple(F.p(gxx, s * 0.25, eave + 2.2)), tuple(F.p(gxx, s * (hy - 0.9), eave + 0.5)), 0.26, 0.24)
        # lucarne du pignon (eclairee)
        lbox(a, "Glass", F, (gxx - 0.05 * sgn - 0.06, -0.55, eave + 0.75), (gxx - 0.05 * sgn + 0.06, 0.55, eave + 1.9))
        for z in (eave + 0.7, eave + 1.95):
            lbox(a, "Timber", F, (gxx - 0.18, -0.7, z - 0.1), (gxx + 0.18, 0.7, z + 0.1))
    return dict(ridge=ridge, door=door_at, eave=eave)


def build_cabin_a(a, logk):
    a.clip_z = SINK
    cols, markers = V.Cols(), {}
    k, w, l = K_NOTCH, W_ARM, L_ARM
    a0, a1 = -w + B_OUT, l - B_END                         # aile 1 (bras gauche) : alpha de -14,2 a 3,8
    b0, b1 = -w + B_OUT, -k - B_IN                         #                      beta de -14,2 a -7,2
    c1 = AB((a0 + a1) / 2, (b0 + b1) / 2)
    F1 = Frame((c1.x, c1.y), R(135))                       # x local = +alpha ; y local = -beta (exterieur = +y)
    len1, dep = a1 - a0, b1 - b0
    # aile 2 (bras droit) : beta de -7,2 a 3,8, alpha de -14,2 a -7,2 ; accolee a l'aile 1 (pas de mur cote -x)
    c2 = AB((a0 + b1) / 2, (b1 + a1) / 2)
    F2 = Frame((c2.x, c2.y), R(45))                        # x local = +beta ; y local = +alpha (interieur = +y)
    len2 = a1 - b1
    hx1 = len1 / 2
    # aile 1 : mur interieur (cote encoche, y local -) seulement au-dela de l'aile 2 ; porte pres de l'arrivee
    inner_from = b1 - (a0 + a1) / 2                        # x local ou commence la partie libre du mur interieur
    door_s = 1.2 - (a0 + a1) / 2
    w1 = wing(a, cols, F1, len1, dep, logk, name="A1",
              walls={"N": [("win", -5.6, 2.2, 2.4, 2.4), ("win", 0.0, 2.2, 2.4, 2.4), ("win", 5.6, 2.2, 2.4, 2.4)],
                     "E": [("win", 0.0, 2.2, 2.4, 2.4)],
                     "W": [],
                     "S": [("door", door_s, 3.0, 6.6), ("win", 2.4, 2.2, 2.4, 2.4), ("win", inner_from + 1.6, 2.0, 2.4, 2.4),
                           ("open", (-hx1 + inner_from) / 2, inner_from + hx1 - 1.8, 6.6)]})
    # le mur S de l'aile 1 est cache par l'aile 2 de x = -hx1 a inner_from : rien a cacher (meme cle), les rondins se
    # prolongent dans l'aile 2 (interieur commun)
    w2 = wing(a, cols, F2, len2, dep, logk, name="A2", gables=(False, True), roof_ext=(dep / 2 + OV, 0.0),
              walls={"N": [("win", -1.8, 2.2, 2.4, 2.4), ("win", 2.6, 2.2, 2.4, 2.4)],
                     "S": [],
                     "E": [("win", 0.0, 2.2, 2.4, 2.4)]})
    # cheminee de pierre sur l'aile 2, pres de l'angle (planche 218), foyer de pierre dedans
    ch = F2.p(-len2 / 2 + 2.6, -1.4, 0)
    rz = EAVE + TANP * (dep / 2 - 1.4)
    a.bx("Stone", (ch.x - 1.0, ch.y - 1.0, rz - 1.5), (ch.x + 1.0, ch.y + 1.0, w2["ridge"] + 2.4))
    a.bx("Stone", (ch.x - 1.2, ch.y - 1.2, w2["ridge"] + 2.4), (ch.x + 1.2, ch.y + 1.2, w2["ridge"] + 2.75))
    a.bx("Snow", (ch.x - 1.05, ch.y - 1.05, w2["ridge"] + 2.75), (ch.x + 1.05, ch.y + 1.05, w2["ridge"] + 3.05), bevel=0.08, smooth=True)
    markers["Smoke_1"] = ((ch.x, ch.y, w2["ridge"] + 3.2), None)
    hf = F2.p(-len2 / 2 + 2.6, -dep / 2 + 1.1, 0)
    a.bx("Stone", (hf.x - 1.5, hf.y - 1.0, DZ), (hf.x + 1.5, hf.y + 1.0, DZ + 3.2))
    a.bx("Glass", (hf.x - 0.7, hf.y - 0.2, DZ + 0.3), (hf.x + 0.7, hf.y + 1.05, DZ + 1.4))
    cols.add("Hearth", (hf.x - 1.5, hf.y - 1.0, DZ), (hf.x + 1.5, hf.y + 1.0, DZ + 3.2))
    # coffre (aile 1, contre le mur exterieur), table du chocolat de Steve et banc (aile 1, pres de la porte)
    Fc = Frame(tuple(F1.p(-2.6, dep / 2 - 1.4, 0).xy), R(135) + math.pi)
    lbox(a, "Timber", Fc, (-1.5, -0.85, DZ), (1.5, 0.85, DZ + 1.6), bevel=0.05, grain=(1, 0, 0))
    for xb in (-1.1, 1.1):
        lbox(a, "Iron", Fc, (xb - 0.1, -0.9, DZ), (xb + 0.1, 0.9, DZ + 1.65))
    lbox(a, "Iron", Fc, (-0.25, 0.85, DZ + 1.0), (0.25, 0.95, DZ + 1.6))
    markers["Chest"] = (tuple(Fc.p(0, 1.9, DZ + 1.3)), tuple(Fc.v(0, 1)))
    lcol(cols, Fc, "Chest", (-1.5, -0.85, DZ), (1.5, 0.85, DZ + 2.0))
    Ft = Frame(tuple(F1.p(door_s + 0.5, 0.6, 0).xy), R(135))
    lbox(a, "Timber", Ft, (-1.4, -0.9, DZ + 2.4), (1.4, 0.9, DZ + 2.6), grain=(1, 0, 0))
    for ax in (-1, 1):
        for ay in (-1, 1):
            lbox(a, "Timber", Ft, (ax * 1.1 - 0.12, ay * 0.65 - 0.12, DZ), (ax * 1.1 + 0.12, ay * 0.65 + 0.12, DZ + 2.4))
    a.cyl("Iron", 0.48, 0.55, tuple(Ft.p(-0.4, 0, DZ + 2.6)), seg=8)
    for mx in (0.5, 0.95):
        a.cyl("Iron", 0.17, 0.36, tuple(Ft.p(mx, 0.3, DZ + 2.6)), seg=6)
    markers["Cocoa"] = (tuple(Ft.p(-0.4, 0, DZ + 3.2)), tuple(Ft.v(0, -1)))
    lcol(cols, Ft, "Table", (-1.4, -0.9, DZ), (1.4, 0.9, DZ + 2.6))
    # lanternes : a cote de la porte, aux angles des 2 pignons avant
    dp, dn = w1["door"]
    side = Vector((-dn.y, dn.x, 0))
    lc = dp - dn * 0.9 + side * 2.4
    a.bx("Iron", (lc.x - 0.15, lc.y - 0.15, DZ + 4.9), (lc.x + 0.15, lc.y + 0.15, DZ + 6.1))
    markers["Lights_3"] = (V.lantern(a, (lc.x + dn.x * 0.9, lc.y + dn.y * 0.9, DZ + 4.4), s=0.75, light_key="Glass"), None)
    a.beam("Iron", (lc.x, lc.y, DZ + 5.9), (lc.x + dn.x * 0.9, lc.y + dn.y * 0.9, DZ + 5.9), 0.08, 0.08)
    for F, L_, nm in ((F1, len1, "Lights_4"),):
        q = F.p(L_ / 2 + 0.55, -dep / 2 - 0.55, DZ + 5.0)
        markers[nm] = (V.lantern(a, (q.x, q.y, q.z), s=0.7, light_key="Glass"), None)
        a.beam("Iron", (q.x, q.y, q.z + 1.6), tuple(F.p(L_ / 2, -dep / 2, DZ + 6.6)), 0.08, 0.08)
    # bois de chauffage sur le balcon, contre le mur interieur de l'aile 2
    fw = F2.p(1.0, dep / 2 + 0.9, DZ)
    for i, (dx, dz) in enumerate(((-0.5, 0.35), (0.5, 0.35), (0.0, 1.0))):     # 3 buches (Timber : pas de cle Bark)
        q = F2.p(1.0 + dx, dep / 2 + 0.9, DZ + dz)
        a.cyl("Timber", 0.36, 1.8, tuple(q - F2.v(0, 0.9)), rot=(R(-90), 0, F2.yaw), seg=6)
    cols.add("Firewood", (fw.x - 1.2, fw.y - 1.2, DZ), (fw.x + 1.2, fw.y + 1.2, DZ + 2.0))
    # reperes
    markers["Spawn"] = (tuple(AB(1.6, -5.7, DZ)), (0, 1, 0))
    markers["Door"] = (tuple(dp), tuple(dn))
    markers["InsideZone"] = (tuple(F1.p(0, 0, DZ + (EAVE - DZ) / 2)), tuple(F1.v(1, 0)))
    isz = (len1 - 1.2, EAVE - DZ - 0.2, dep - 1.2)
    V.anchor(a, (-HALF, -HALF, SINK), (HALF, HALF, TOP))
    label = "rondins clairs (`rough_wood`)" if logk == "WoodLight" else "rondins sombres (bois Roblox `Timber`)"
    return dict(cols=cols, markers=markers, expect=(2 * HALF, TOP - SINK, 2 * HALF),
                attrs={"Stage": 2, "Variant": f"\"{'Light' if logk == 'WoodLight' else 'Dark'}\"",
                       "InsideSize": f"Vector3.new({isz[0]:.2f}, {isz[1]:.2f}, {isz[2]:.2f})"},
                groups_doc=[
                    f"**Chalet en L** en {label} (planche 218) : aile longue {len1:.0f} × {dep:.0f} studs (vue de face : à gauche) et aile courte "
                    f"{len2:.0f} × {dep:.0f} studs accolées, **deux pignons vers l'avant** à colombage (poinçon, "
                    "contrefiches, lucarne éclairée), rives épaisses ; **toit en L** à 38°, neige épaisse, glaçons ; "
                    "la couronne du sapin passe au-dessus de l'angle rentrant du toit.",
                    "Rondins horizontaux (Ø 0,9 stud), poteaux d'angle ; **cheminée de pierre** sur l'aile courte (à droite) près de "
                    "l'angle (`Smoke_1`), foyer de pierre à braises dedans ; 7 fenêtres chaudes et 3 lucarnes ; **porte ouverte** sur le "
                    "balcon intérieur, là où arrive l'escalier.",
                    "Intérieur creux et visitable : **coffre** cerclé de fer (`Chest`), table du **chocolat de Steve** "
                    "(`Cocoa`) ; lanternes à la porte (`Lights_3`) et à l'angle du pignon de l'aile longue (`Lights_4`) ; "
                    "bois de chauffage sur le balcon.",
                    "`Spawn` sur le balcon intérieur (regard vers la vallée), `Door`, `InsideZone` (Attachment **orienté** "
                    "le long de l'aile longue) + attribut `InsideSize`."])


# =========================================================================================================== B (planche 219)
# Exemplaire B : memes pieces (sapin, spirale, balustrades, objets du pied). Plate-forme basse a gauche (22 studs) avec le
# chalet principal ; plate-forme haute a droite (31 studs) avec un petit chalet ; escalier droit derriere le tronc.
DZ2 = 31.0
CROWN_B, TOP_B = 43.0, 64.0
LO = (-22.0, -3.4, -13.0, 0.6)            # plate-forme basse : x0, x1, y0, y1
UP = (3.6, 22.0, -13.0, 3.0)              # plate-forme haute (encoche x < SX1, y < -8,8 pour l'escalier droit)
SY0, SY1 = -12.8, -9.0                    # escalier droit : bande y, 10 contremarches de 0,9 (giron 1,5)
SX0, N_ST, GO = -3.4, 10, 1.5
SX1 = SX0 + (N_ST - 1) * GO               # 10,1 : arrivee sur la plate-forme haute
TRUNK_B = [(SINK, 5.2), (0.0, 4.8), (1.0, 4.0), (2.6, 3.35), (5.0, 3.05), (10.0, 2.85), (16.0, 2.7), (22.0, 2.55),
           (31.0, 2.35), (CROWN_B, 1.95), (50.0, 1.4), (57.0, 0.8), (TOP_B - 2.0, 0.1)]


def deck(a, rects, z, rim):
    """Plancher : dalles rectangulaires (x0, x1, y0, y1), solives tous les 2,6 studs, poutre maitresse, rives."""
    for (x0, x1, y0, y1) in rects:
        slab(a, "WoodLight", [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z - 0.3, z, grain=(1, 0, 0))
        x = x0 + 1.2
        while x < x1 - 0.5:
            a.beam("Timber", (x, y0 + 0.2, z - 0.65), (x, y1 - 0.2, z - 0.65), 0.4, 0.7)
            x += 2.6
        ym = (y0 + y1) / 2
        a.beam("Timber", (x0 + 0.3, ym, z - 1.6), (x1 - 0.3, ym, z - 1.6), 0.8, 1.2)
    for i in range(len(rim)):
        pa, pb = rim[i], rim[(i + 1) % len(rim)]
        a.beam("Timber", (pa[0], pa[1], z - 0.5), (pb[0], pb[1], z - 0.5), 0.36, 1.0)


def console(a, ex, ey, z1, zmin=14.0):
    """Console du tronc vers (ex, ey, z1), assez haute pour laisser passer un avatar sur la spirale."""
    e = Vector((ex, ey, 0))
    th = math.degrees(math.atan2(ey, ex)) % 360
    r_end = e.length
    need = 0.0
    for turn in (0, 360):
        t2 = th + turn
        if TH_S <= t2 <= TH_E:
            need = max(need, H(t2) + 5.6)
    f = (R_IN - 2.6) / (r_end - 2.6)
    z0 = min(max(zmin, (need - z1 * f) / (1 - f)) if need else zmin + 2.0, z1 - 0.8)
    a.beam("Timber", tuple(P(2.5, th, z0)), (ex, ey, z1), 0.5, 0.55)
    a.bx("Iron", tuple(P(2.55, th, z0 - 0.4) - Vector((0.35, 0.35, 0))), tuple(P(2.55, th, z0 + 0.4) + Vector((0.35, 0.35, 0))))


def rails(a, cols, prefix, pts, z, skip=()):
    """Balustrade le long d'une polyligne (ouvertures = indices de troncons dans skip)."""
    for i in range(len(pts) - 1):
        if i in skip:
            continue
        p0, p1 = Vector((pts[i][0], pts[i][1], 0)), Vector((pts[i + 1][0], pts[i + 1][1], 0))
        if (p1 - p0).length < 0.5:
            continue
        balustrade(a, p0, p1, z)
        bal_col(cols, f"{prefix}_{i + 1}", p0, p1, z)


def build_tree_b(a):
    a.clip_z = SINK
    cols, markers = V.Cols(), {}
    rnd = random.Random(219)
    build_fir(a, rnd, CROWN_B, TOP_B, 9.5, 7, TRUNK_B,
              branches=[(185, 16.0, 15.5, 17.0), (300, 18.8, 16.0, 18.4), (340, 19.2, 17.0, 19.0)])
    markers["CrownSnow"] = ((0.0, 0.0, CROWN_B + 2.0), None)
    build_spiral(a, cols, markers, land_th=114.0)
    x0, x1, y0, y1 = LO
    ux0, ux1, uy0, uy1 = UP
    # --- plate-forme basse + langue d'arrivee (la spirale arrive a gauche du tronc, theta 180)
    deck(a, [LO], DZ, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    th_a = TH_E - DTH
    A_, B_ = P(R_IN, th_a - 0.6, 0), P(R_OUT, th_a - 0.6, 0)
    tongue = [(A_.x, A_.y), (B_.x, B_.y), (B_.x, y1 - 0.2), (A_.x, y1 - 0.2)]
    slab(a, "WoodLight", tongue, DZ - 0.3, DZ, grain=(0, 1, 0))
    a.beam("Timber", (A_.x, A_.y, DZ - 0.5), (B_.x, B_.y, DZ - 0.5), 0.36, 1.0)
    cols.add("Arrival", (B_.x, y1 - 0.2, DZ - 1.0), (A_.x, max(A_.y, B_.y), DZ))
    cols.add("DeckLow", (x0, y0, DZ - 1.0), (x1, y1, DZ))
    for (q0, q1, nm) in ((A_, (A_.x, y1), "ArrivalRail_1"), (B_, (B_.x, y1), "ArrivalRail_2")):
        balustrade(a, q0, q1, DZ)
        bal_col(cols, nm, q0, q1, DZ)
    check_clearance(lambda x, y: (x0 <= x <= x1 and y0 <= y <= y1))
    ins = 0.25
    rails(a, cols, "BalconyLow",
          [(B_.x, y1 - ins), (x0 + ins, y1 - ins), (x0 + ins, y0 + ins), (x1 - ins, y0 + ins), (x1 - ins, SY0),
           (x1 - ins, SY1), (x1 - ins, y1 - ins), (A_.x, y1 - ins)], DZ, skip=(4,))
    for (ex, ey) in ((-6.5, -3.0), (-6.5, -10.0), (-12.0, -6.5)):
        console(a, ex, ey, DZ - 1.7)
    # --- escalier droit derriere le tronc : plate-forme basse (x = -3,4) -> plate-forme haute (x = 10,1, 31 studs)
    for i in range(N_ST - 1):
        zt = DZ + (i + 1) * (DZ2 - DZ) / N_ST
        a.bx("WoodLight", (SX0 + i * GO - 0.1, SY0 + 0.2, zt - 0.35), (SX0 + (i + 1) * GO, SY1 - 0.2, zt), grain=(0, 1, 0))
    za, zb = DZ + (DZ2 - DZ) / N_ST, DZ2
    for y in (SY0 + 0.15, SY1 - 0.15):
        a.beam("Timber", (SX0 - 0.6, y, za - 1.4), (SX1 + 0.4, y, zb - 0.8), 0.3, 1.0)
        balustrade(a, (SX0, y + (0.1 if y < -11 else -0.1)), (SX1, y + (0.1 if y < -11 else -0.1)), za - 0.25, zb)
        bal_col(cols, f"StairUpRail_{'O' if y < -11 else 'I'}", (SX0, y), (SX1, y), za - 0.25, zb)
    yc = (SY0 + SY1) / 2
    ramp_col(cols, "StairUp", (SX0 - GO, yc, DZ), (SX1, yc, DZ2), SY1 - SY0)
    for y in (SY0 + 0.15, SY1 - 0.15):                                  # 2 poteaux sous l'escalier droit
        zt = DZ + (3.6 - SX0 + GO) * (DZ2 - DZ) / (SX1 - SX0 + GO) - 1.6
        a.bx("Timber", (3.3, y - 0.3, SINK + 0.6), (3.9, y + 0.3, zt), grain=(0, 0, 1))
        cols.add(f"StairUpPost_{'O' if y < -11 else 'I'}", (3.2, y - 0.4, 0.0), (4.0, y + 0.4, zt))
    markers["StairUpBottom"] = ((SX0 - 1.5, yc, DZ), (1, 0, 0))
    markers["StairUpTop"] = ((SX1 + 1.0, yc, DZ2), (1, 0, 0))
    # --- plate-forme haute en L (encoche pour l'arrivee de l'escalier droit)
    rimu = [(ux0, -8.8), (SX1, -8.8), (SX1, uy0), (ux1, uy0), (ux1, uy1), (ux0, uy1)]
    deck(a, [(ux0, SX1, -8.8, uy1), (SX1, ux1, uy0, uy1)], DZ2, rimu)
    cols.add("DeckHigh_1", (ux0, -8.8, DZ2 - 1.0), (SX1, uy1, DZ2))
    cols.add("DeckHigh_2", (SX1, uy0, DZ2 - 1.0), (ux1, uy1, DZ2))
    rails(a, cols, "BalconyHigh",
          [(SX1 + ins, SY1), (SX1 + ins, -8.8 + ins), (ux0 + ins, -8.8 + ins), (ux0 + ins, uy1 - ins), (ux1 - ins, uy1 - ins),
           (ux1 - ins, uy0 + ins), (SX1 + ins, uy0 + ins), (SX1 + ins, SY0)], DZ2)
    for (ex, ey, zmin) in ((6.5, -4.0, 24.0), (6.5, 1.5, 24.0), (12.0, -3.0, 24.0)):
        console(a, ex, ey, DZ2 - 1.7, zmin=zmin)
    foot_props(a, cols, markers, CROWN_B)
    markers["Lights_2"] = (V.lantern(a, (x0 + 0.25, y1 - 0.25, DZ + 3.8), s=0.8), None)
    markers["Platform"] = (((x0 + x1) / 2 + 4.0, -1.4, DZ), (0, 1, 0))
    markers["PlatformHigh"] = ((8.0, 0.0, DZ2), (0, 1, 0))
    V.anchor(a, (-HALF, -HALF, SINK), (HALF, HALF, TOP_B))
    return dict(cols=cols, markers=markers, expect=(2 * HALF, TOP_B - SINK, 2 * HALF), attrs={"Stage": 1},
                groups_doc=[
                    f"**Même sapin** (couronne relevée de {CROWN_B:.0f} à {TOP_B:.0f} studs, au-dessus du 2e chalet), **même "
                    "spirale**, même palier, mêmes objets du pied (lampadaire `Lights_1`, banc, râtelier, souche).",
                    f"**Plate-forme basse** à gauche du tronc ({LO[1] - LO[0]:.1f} × {LO[3] - LO[2]:.1f} studs, {DZ:.0f} studs), "
                    "langue d'arrivée de la spirale, 3 consoles, balcon à balustrade ; lanterne d'angle `Lights_2`.",
                    f"**Escalier droit** derrière le tronc : {N_ST} contremarches de {(DZ2 - DZ) / N_ST:.1f} stud (giron 1,5), "
                    "balustrades des deux côtés, 2 poteaux ; rampe `StairUp` ; repères `StairUpBottom`, `StairUpTop`.",
                    f"**Plate-forme haute** à droite ({UP[1] - UP[0]:.1f} × {UP[3] - UP[2]:.0f} studs, {DZ2:.0f} studs, encoche "
                    "pour l'arrivée), 3 consoles, balcon à balustrade ; repère `PlatformHigh`."])


def build_cabin_b(a, logk):
    a.clip_z = SINK
    cols, markers = V.Cols(), {}
    # chalet principal (plate-forme basse) : faitage selon y, pignon vers l'avant ; porte cote tronc
    Fl = Frame((-14.5, -7.7), R(90))           # x local = +y monde ; y local = -x monde
    wl = wing(a, cols, Fl, 9.0, 10.0, logk, name="BL",
              walls={"E": [("win", -2.4, 2.2, 2.4, 2.4), ("win", 2.4, 2.2, 2.4, 2.4)],
                     "N": [("win", 0.0, 2.2, 2.4, 2.4)],
                     "S": [("door", 2.2, 3.0, 6.6), ("win", -2.0, 2.2, 2.4, 2.4)],
                     "W": []})
    ch = Fl.p(-2.4, 2.4, 0)                    # cheminee de pierre (arriere gauche)
    rz = wl["eave"] + TANP * (5.0 - 2.4)
    a.bx("Stone", (ch.x - 1.0, ch.y - 1.0, rz - 1.5), (ch.x + 1.0, ch.y + 1.0, wl["ridge"] + 2.4))
    a.bx("Stone", (ch.x - 1.2, ch.y - 1.2, wl["ridge"] + 2.4), (ch.x + 1.2, ch.y + 1.2, wl["ridge"] + 2.75))
    a.bx("Snow", (ch.x - 1.05, ch.y - 1.05, wl["ridge"] + 2.75), (ch.x + 1.05, ch.y + 1.05, wl["ridge"] + 3.05), bevel=0.08, smooth=True)
    markers["Smoke_1"] = ((ch.x, ch.y, wl["ridge"] + 3.2), None)
    hf = Fl.p(-2.4, 3.9, 0)
    a.bx("Stone", (hf.x - 1.0, hf.y - 1.5, DZ), (hf.x + 1.0, hf.y + 1.5, DZ + 3.2))
    a.bx("Glass", (hf.x + 0.2, hf.y - 0.7, DZ + 0.3), (hf.x + 1.05, hf.y + 0.7, DZ + 1.4))
    cols.add("Hearth", (hf.x - 1.0, hf.y - 1.5, DZ), (hf.x + 1.0, hf.y + 1.5, DZ + 3.2))
    Ft = Frame(tuple(Fl.p(1.6, -1.6, 0).xy), R(90))
    lbox(a, "Timber", Ft, (-1.4, -0.9, DZ + 2.4), (1.4, 0.9, DZ + 2.6), grain=(1, 0, 0))
    for ax in (-1, 1):
        for ay in (-1, 1):
            lbox(a, "Timber", Ft, (ax * 1.1 - 0.12, ay * 0.65 - 0.12, DZ), (ax * 1.1 + 0.12, ay * 0.65 + 0.12, DZ + 2.4))
    a.cyl("Iron", 0.48, 0.55, tuple(Ft.p(-0.4, 0, DZ + 2.6)), seg=8)
    a.cyl("Iron", 0.17, 0.36, tuple(Ft.p(0.7, 0.3, DZ + 2.6)), seg=6)
    markers["Cocoa"] = (tuple(Ft.p(-0.4, 0, DZ + 3.2)), (1, 0, 0))
    lcol(cols, Ft, "Table", (-1.4, -0.9, DZ), (1.4, 0.9, DZ + 2.6))
    dp, dn = wl["door"]
    side = Vector((-dn.y, dn.x, 0))
    lc = dp - dn * 0.9 + side * 2.4
    a.bx("Iron", (lc.x - 0.15, lc.y - 0.15, DZ + 4.9), (lc.x + 0.15, lc.y + 0.15, DZ + 6.1))
    markers["Lights_3"] = (V.lantern(a, (lc.x + dn.x * 0.9, lc.y + dn.y * 0.9, DZ + 4.4), s=0.75, light_key="Glass"), None)
    a.beam("Iron", (lc.x, lc.y, DZ + 5.9), (lc.x + dn.x * 0.9, lc.y + dn.y * 0.9, DZ + 5.9), 0.08, 0.08)
    # petit chalet (plate-forme haute) : pignon vers l'avant avec la porte, coffre dedans
    Fu = Frame((16.5, -8.25), R(90))
    wu = wing(a, cols, Fu, 7.5, 8.0, logk, name="BU", fz=DZ2, wall_h=6.6,
              walls={"E": [("door", 1.4, 2.8, 5.6), ("win", -2.0, 1.8, 2.2, 2.2)],
                     "N": [("win", 0.0, 2.0, 2.2, 2.2)],
                     "S": [],
                     "W": []})
    Fc = Frame(tuple(Fu.p(-2.2, 0.0, 0).xy), R(90) + math.pi / 2)
    lbox(a, "Timber", Fc, (-1.5, -0.85, DZ2), (1.5, 0.85, DZ2 + 1.6), bevel=0.05, grain=(1, 0, 0))
    for xb in (-1.1, 1.1):
        lbox(a, "Iron", Fc, (xb - 0.1, -0.9, DZ2), (xb + 0.1, 0.9, DZ2 + 1.65))
    markers["Chest"] = (tuple(Fu.p(-0.4, 0.0, DZ2 + 1.3)), tuple(Fu.v(-1, 0)))
    lcol(cols, Fc, "Chest", (-1.5, -0.85, DZ2), (1.5, 0.85, DZ2 + 2.0))
    dpu, dnu = wu["door"]
    sideu = Vector((-dnu.y, dnu.x, 0))
    q = dpu - dnu * 0.9 - sideu * 2.2
    markers["Lights_4"] = (V.lantern(a, (q.x + dnu.x * 0.9, q.y + dnu.y * 0.9, DZ2 + 3.9), s=0.7, light_key="Glass"), None)
    a.beam("Iron", (q.x, q.y, DZ2 + 5.3), (q.x + dnu.x * 0.9, q.y + dnu.y * 0.9, DZ2 + 5.3), 0.08, 0.08)
    markers["Spawn"] = ((-9.0, -1.2, DZ), (0, 1, 0))
    markers["Door"] = (tuple(dp), tuple(dn))
    markers["DoorHigh"] = (tuple(dpu), tuple(dnu))
    markers["InsideZone"] = (tuple(Fl.p(0, 0, DZ + 3.7)), tuple(Fl.v(1, 0)))
    isz = (9.0 - 1.2, 7.4, 10.0 - 1.2)
    V.anchor(a, (-HALF, -HALF, SINK), (HALF, HALF, TOP_B))
    label = "rondins clairs (`rough_wood`)" if logk == "WoodLight" else "rondins sombres (bois Roblox `Timber`)"
    return dict(cols=cols, markers=markers, expect=(2 * HALF, TOP_B - SINK, 2 * HALF),
                attrs={"Stage": 2, "Variant": f"\"{'Light' if logk == 'WoodLight' else 'Dark'}\"",
                       "InsideSize": f"Vector3.new({isz[0]:.2f}, {isz[1]:.2f}, {isz[2]:.2f})"},
                groups_doc=[
                    f"**Chalet principal** en {label} sur la plate-forme basse (10 × 9 studs, pignon vers l'avant à "
                    "colombage et lucarne, cheminée de pierre `Smoke_1`, foyer, table du **chocolat de Steve** `Cocoa`, "
                    "porte côté tronc avec lanterne `Lights_3`).",
                    "**Petit chalet** sur la plate-forme haute (8 × 7,5 studs, murs de 6,6 studs, porte au pignon avant, "
                    "lanterne `Lights_4`, **coffre** `Chest` : la récompense est en haut).",
                    "`Spawn` sur le balcon avant de la plate-forme basse, `Door`, `DoorHigh`, `InsideZone` (chalet principal, "
                    "orienté le long du faîtage) + `InsideSize`."])


# =========================================================================================================== rendus
def text(coll, body, loc, size, rot=(0, 0, 0), color="1B2A4E", align="CENTER"):
    cu = bpy.data.curves.new("Txt", type="FONT")
    cu.body = body
    cu.size = size * U
    try:
        cu.align_x = align
    except Exception:
        pass
    ob = bpy.data.objects.new("Txt", cu)
    ob.location = Vector(loc) * U
    ob.rotation_euler = rot
    cu.materials.append(V.simple_mat("M_Txt_" + color, color, 0.9, emit=1.0))
    coll.objects.link(ob)
    return ob


def flat_box(coll, name, mn, mx, hexc, alpha=1.0):
    return V.ghost_box(coll, name, mn, mx, V.simple_mat("M_" + name, hexc, 0.8, emit=0.4, alpha=alpha))


def person_at(coll, x, y, z):
    """Silhouette 5 studs ; x en repere de construction (le modele est ensuite retourne en X, voir mirrored)."""
    for o in V.person(coll, -x, y):
        o.location.z = z * U


def set_res(sc, res):
    sc.render.resolution_x, sc.render.resolution_y = res


def render(sc, built, mdir):
    tree, light, dark = (b["objs"] for b in built[:3])
    for b in built[3:]:
        for o in b["objs"]:
            o.hide_render = True
    V.apply_preview_materials(root, [o for b in built for o in b["objs"]])
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    person_at(extra, 1.5, 14.0, 0.0)
    mid = TH_S + 200
    pm = P(RC, mid, 0)
    person_at(extra, pm.x, pm.y, H(mid))
    sp = AB(1.6, -5.7)
    person_at(extra, sp.x, sp.y, DZ)
    rel = []

    def show(objs, on):
        for o in objs:
            o.hide_render = not on
    show(dark, False)
    res = (780, 900)
    set_res(sc, res)
    fmn, fmx = (-17, -24, 0), (17, 15, TOP)
    paths = V.render_views(root, sc, fmn, fmx, [("face", (0.0, 1.0, 0.22), 40), ("cote", (1.0, 0.25, 0.22), 40)],
                           os.path.join(mdir, "chalet_arbre_tmp"), res=res, zoom=1.08)
    paths += V.render_views(root, sc, fmn, fmx, [("camera55", (0.3, 0.6, 1.0), 40)], os.path.join(mdir, "chalet_arbre_tmp"),
                            res=res, zoom=1.08)
    show(light, False)
    show(dark, True)
    paths += V.render_views(root, sc, fmn, fmx, [("sombre", (-0.75, 0.9, 0.3), 40)], os.path.join(mdir, "chalet_arbre_tmp"),
                            res=res, zoom=1.08)
    V.composite_row(paths, os.path.join(mdir, "chalet_arbre_sheet.png"))
    rel.append("assets/models/tree_chalet/chalet_arbre_sheet.png")
    # gros plans : arrivee dans l'angle rentrant, palier du pied et objets, racines (sol abaisse de 2 studs)
    show(dark, False)
    show(light, True)
    res = (900, 700)
    set_res(sc, res)
    paths = V.render_views(root, sc, (-6, -10, 14), (9, 4, 32), [("arrivee", (0.35, 1.0, 0.55), 45)],
                           os.path.join(mdir, "chalet_arbre_tmp"), res=res)
    paths += V.render_views(root, sc, (-13, -4, 0), (11, 13, 9), [("pied", (0.2, 1.0, 0.45), 45)],
                            os.path.join(mdir, "chalet_arbre_tmp"), res=res)
    ground = next(o for o in sc.objects if o.name == "Ground")
    ground.location.z = SINK * U
    paths += V.render_views(root, sc, (-7, -7, SINK), (7, 7, 5), [("racines", (0.75, 0.9, 0.3), 45)],
                            os.path.join(mdir, "chalet_arbre_tmp"), res=res)
    ground.location.z = 0.0
    V.composite_row(paths, os.path.join(mdir, "chalet_arbre_details.png"))
    rel.append("assets/models/tree_chalet/chalet_arbre_details.png")
    # planche de reference : plan coupe sous l'egout + elevation de face cotee
    ref = bpy.data.collections.new("Reference")
    sc.collection.children.link(ref)
    pl = (-4.0, 4.0, HALF - 8.0, HALF)
    flat_box(ref, "Ref_Plaque", (pl[0], pl[2], 0.02), (pl[1], pl[3], 0.08), "6FD0FF", 0.55)
    for (mn, mx) in (((-HALF, -HALF, 0.02), (HALF, -HALF + 0.3, 0.1)), ((-HALF, HALF - 0.3, 0.02), (HALF, HALF, 0.1)),
                     ((-HALF, -HALF, 0.02), (-HALF + 0.3, HALF, 0.1)), ((HALF - 0.3, -HALF, 0.02), (HALF, HALF, 0.1))):
        flat_box(ref, "Ref_Box", mn, mx, "C8282E")
    for body, loc, sz in (("Plaque 8 x 8 (jeu)", (0, HALF - 9.2, 28), 1.0), ("Boîte 47 x 47 studs, pivot = pied du tronc", (0, -HALF + 1.2, 28), 1.0),
                          ("Palier 2,7", (-11.0, 7.0, 28), 0.9), ("Arrivée 22", (-9.5, -1.0, 28), 0.9),
                          ("Spirale r 3,8 à 7,6", (12.5, -1.5, 28), 0.9), ("21 x 0,92 stud", (12.5, -3.0, 28), 0.9),
                          ("Angle rentrant", (0, -3.8, 28), 0.8)):
        text(ref, body, (-loc[0], loc[1], loc[2]), sz)
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    cam_d = bpy.data.cameras.new("Plan")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 2 * HALF * U + 0.6
    cam_d.clip_start = 0.05
    cam_d.clip_end = 60.0
    cam = bpy.data.objects.new("Plan", cam_d)
    cam.location = Vector((0, 0, EAVE - 0.6)) * U
    sc.collection.objects.link(cam)
    sc.camera = cam
    set_res(sc, (900, 900))
    p_plan = os.path.join(mdir, "chalet_arbre_tmp_plan.png")
    K.render_to(sc, p_plan)
    for o in [o for o in sc.objects if o.name.startswith("Txt")]:
        bpy.data.objects.remove(o)
    front_rot = (R(90), 0, R(180))
    for body, loc, sz in ((f"{TOP:.0f} studs ({TOP * U:.1f} m)", (-27, 18, TOP - 1.0), 1.3),
                          (f"Plancher {DZ:.0f} studs ({DZ * U:.1f} m)", (-27, 18, DZ + 0.4), 1.3),
                          (f"Couronne dès {CROWN_Z:.0f}", (-27, 18, CROWN_Z + 1.5), 1.3),
                          ("Sol = origine", (-27, 18, 0.5), 1.3), ("Racines -2", (-27, 18, SINK - 1.8), 1.2),
                          ("Avatar 5 studs", (-9.5, 18, 6.5), 1.1)):
        text(ref, body, loc, sz, front_rot, align="CENTER")
    for z in (0.0, DZ, CROWN_Z, TOP, SINK):
        flat_box(ref, "Ref_Level", (-HALF - 14, 16.5, z - 0.08), (HALF, 16.6, z + 0.08), "1B2A4E")
    cam_d.ortho_scale = 72.0 * U
    cam.location = Vector((-7.0, 70.0, 26.0)) * U
    cam.rotation_euler = (R(90), 0, R(180))
    ground.location.z = SINK * U
    p_elev = os.path.join(mdir, "chalet_arbre_tmp_elev.png")
    K.render_to(sc, p_elev)
    ground.location.z = 0.0
    V.composite_row([p_plan, p_elev], os.path.join(mdir, "chalet_arbre_reference.png"))
    rel.append("assets/models/tree_chalet/chalet_arbre_reference.png")
    # exemplaire B (planche 219) : face, cote, camera de construction, variante sombre
    for o in list(ref.objects) + list(extra.objects):
        o.hide_render = True
    for b in built[:3]:
        show(b["objs"], False)
    tree_b, light_b, dark_b = (b["objs"] for b in built[3:6])
    show(tree_b, True)
    show(light_b, True)
    extra_b = bpy.data.collections.new("PreviewB")
    sc.collection.children.link(extra_b)
    person_at(extra_b, 1.5, 14.0, 0.0)
    person_at(extra_b, pm.x, pm.y, H(mid))
    person_at(extra_b, -9.0, -1.2, DZ)
    person_at(extra_b, 8.0, 0.0, DZ2)
    person_at(extra_b, 2.0, (SY0 + SY1) / 2, DZ + (2.0 - SX0 + GO) * (DZ2 - DZ) / (SX1 - SX0 + GO))
    res = (780, 900)
    set_res(sc, res)
    fmn, fmx = (-23, -14, 0), (23, 15, TOP_B)
    paths = V.render_views(root, sc, fmn, fmx, [("face", (0.0, 1.0, 0.22), 40), ("dos", (0.35, -1.0, 0.3), 40),
                                                ("camera55", (0.3, 0.6, 1.0), 40)],
                           os.path.join(mdir, "chalet_arbre_tmp_b"), res=res, zoom=1.08)
    show(light_b, False)
    show(dark_b, True)
    paths += V.render_views(root, sc, fmn, fmx, [("sombre", (-0.75, 0.9, 0.3), 40)], os.path.join(mdir, "chalet_arbre_tmp_b"),
                            res=res, zoom=1.08)
    V.composite_row(paths, os.path.join(mdir, "chalet_arbre_b_sheet.png"))
    rel.append("assets/models/tree_chalet/chalet_arbre_b_sheet.png")
    return rel


# =========================================================================================================== fiche
FICHE = dict(
    intro=["Commande du créateur (2026-12-11, 04:30) : la cabane dans les arbres actuelle est **enfoncée dans la roche** ; on "
           "la remplace par un nouveau modèle : un grand sapin, un escalier en bois en spirale autour du tronc, un palier, "
           "un chalet perché. Références **validées par le créateur** : `assets/references/canva/217_chalet-dans-arbre.jpg`, "
           "`218_chalet-arbre-vues-techniques.jpg` (**exemplaire A**) et `219_chalet-arbre-2-plateformes.jpg` (**exemplaire "
           "B**, de l'autre côté de la vallée, côté Lac). L'ancien modèle (`MET_Treehouse_1/_2`, "
           "`docs/reports/import-v1-treehouse-2026-12-08.md`) est **gardé** et désactivé par le code (rien n'est supprimé).",
           "",
           "**6 modèles** : pour chaque exemplaire, l'étape 1 (`…_Tree` : sapin, escaliers, plates-formes, balustrades, "
           "consoles, objets du pied) et l'étape 2 en **deux variantes au choix** (`…_Cabin_Light` rondins clairs, "
           "`…_Cabin_Dark` rondins sombres), sur le même pivot. Les modèles d'un exemplaire partagent la boîte `_Anchor` "
           "(A : **47 × 58 × 47 studs**, de −2 à +56 ; B : **47 × 66 × 47 studs**, de −2 à +64). **Pivot = pied du tronc** "
           "(centre X/Z de la boîte), au niveau du sol : `groundOffset = -2` remonte le pivot de 2 studs au-dessus du bas des "
           "racines. B réutilise les mêmes pièces que A (sapin, spirale, palier, balustrades, objets du pied, murs de "
           "rondins).",
           "",
           "Planches de contrôle (silhouettes rouges = avatar de 5 studs, au sol, sur la spirale, sur les balcons) : "
           "`chalet_arbre_reference.png` (A : plan coupé sous l'égout et élévation cotée), `chalet_arbre_sheet.png` (A : "
           "face, côté, caméra de construction 55°, variante sombre), `chalet_arbre_details.png` (A : arrivée dans l'angle "
           "rentrant, pied de l'arbre, racines sous le sol), `chalet_arbre_b_sheet.png` (B : face, dos, caméra 55°, "
           "variante sombre). Vue de face, la disposition suit les planches (A : palier, marches et lampadaire à gauche, "
           "banc et râtelier à droite ; B : chalet principal en bas à gauche, petit chalet en haut à droite). Aucun texte, "
           "aucune marque."],
    sections=[
        ("Pourquoi l'ancienne cabane rentrait dans la roche", [
            "- **Pivot** : `MET_Treehouse_1/_2` a son origine au sol au centre de l'emprise 24 × 24 studs, et **rien sous 0** "
            "(troncs, poteau et échelle partent de 0 ; la fiche du 2026-12-08 le disait : « le modèle suppose un sol plat »).",
            "- **Hauteur** : `VillageService.GroundY` lance **un seul rayon, au centre** de l'emprise, et pose le pivot à ce "
            "point.",
            "- **Terrain** : les 3 emplacements `Treehouse_A` (−182 ; 90), `_B` (−182 ; 150), `_C` (150 ; 120) sont en plein "
            "dans les **crêtes latérales**, sur des « terrasses à modeler » jamais modelées. Relief du code "
            "(`py -I tools/blender/check_chalet_arbre_sites.py`, bruit non compté) : sur 24 studs, le terrain monte de **25 "
            "à 28 studs** au-dessus du centre côté amont (12 à droite) et descend d'autant côté aval, plus ±22 studs de bruit "
            "possible. Tout le côté amont (plate-forme à 11 studs comprise) est **dans la roche**, le côté aval flotte.",
            "- **Pas de pied** : aucun élément ne descend sous 0 ; même un léger écart laisse voir un vide ou une pièce coupée."]),
        ("Pour le code (Lead) : étapes, emprise, collisions, repères", [
            "- **A** : étape 1 `TreeChalet/MET_TreeChalet_A_Tree`, étape 2 `TreeChalet/MET_TreeChalet_A_Cabin_Light` (défaut "
            "proposé, comme la planche 217) ou `_Cabin_Dark`. **B** : idem avec `MET_TreeChalet_B_*`. Le chalet arrive "
            "« Drop » ; le sapin (56 et 64 studs) ne devrait pas « sortir de la neige » : apparition directe ou fondu.",
            "- **Emprise réelle** (repère Roblox du pivot, façade vers −Z) : **A** X de −17 à +17, Z de −15 (marches, "
            "lampadaire, banc) à +23,5 (pointe arrière de la plate-forme) ; **B** X de −22,5 à +22,5, Z de −15 à +13,5. "
            "Pour le test de chevauchement, la boîte 47 × 47 centrée sur le pivot suffit. Plaque d'achat : devant, à 15,5–23,5 "
            "studs du tronc (rien n'y est posé).",
            "- **Escaliers sans script** : spirale = 16 rampes `Ramp_*` (≈ 25°) + `Steps` + `Landing` ; B : rampe `StairUp` "
            "(31°) de l'escalier droit ; garde-corps partout (`RailOut_*`, `RailIn_*`, `LandRail_*`, `Balcony*`, "
            "`ArrivalRail_*`, `StairUpRail_*`). L'avatar de 5 studs monte en marchant (plus de TrussPart). Marge contrôlée "
            "sous les plates-formes : sortie « CLEARANCE » du script (A : 1,09 stud au plus juste ; B : 6,99).",
            "- **Repères** : `StairBottom`, `StairTop`, `Platform`, `CrownSnow`, `Lights_1` (lampadaire), `Lights_2` "
            "(lanterne du balcon) à l'étape 1 ; `Lights_3` (porte), `Lights_4`, `Smoke_1`, `Cocoa`, `Chest`, `Spawn`, `Door`, "
            "`InsideZone` + `InsideSize` à l'étape 2. B ajoute `StairUpBottom`, `StairUpTop`, `PlatformHigh`, `DoorHigh` "
            "(coffre dans le petit chalet du haut).",
            "- **Chocolat de Steve** : plancher à **22 studs** (avant 11) : utiliser la boîte orientée `InsideZone` × "
            "`InsideSize` plutôt que `V1Look.Cabin` (rayon autour du pivot, faux ici : le chalet est à 5–20 studs du tronc). "
            "`spawnFallback` : CFrame du repère `Spawn`.",
            "- **Ancien modèle** : garder `Treehouse/MET_Treehouse_1/_2` dans `MET_Assets` et dans `V1Look`, seulement plus "
            "utilisé par défaut."]),
        ("Pose sur la pente", [
            "- Pivot **au sol, au pied du tronc** (un rayon au centre suffit, comme aujourd'hui). Tolérance **±2 studs** : "
            "contreforts, bas du tronc, poteaux du palier, des marches, de la spirale, de l'escalier droit et du lampadaire "
            "descendent à −1,5 / −2 studs ; congères au pied. Les plates-formes (22 et 31 studs) passent au-dessus d'un talus "
            "de 12 studs au plus ; banc, râtelier et souche partent de 0 (ils peuvent flotter de 2 à 3 studs côté aval : à "
            "contrôler au placement)."]),
        ("Décor du coin de forêt et emplacements conseillés (note pour le Lead)", [
            "Relief mesuré par `py -I tools/blender/check_chalet_arbre_sites.py` (relief naturel de `ValleyTemplate`, bruit "
            "affiché à part) :",
            "",
            "| Emplacement (m) | Cran | Dénivelé sur l'emprise | Bruit possible |",
            "|---|---|---|---|",
            "| **A** : `Treehouse_A` déplacé en (−160 ; 112) | 18 (façade +X) | +4,4 / −2,5 studs (carré 38) | ±5,4 |",
            "| A bis : `Treehouse_B` déplacé en (−160 ; 140) | 18 | +4,7 / −2,5 | ±5,4 |",
            "| **B** côté Lac : `Treehouse_C` déplacé en (152 ; −60) | 6 (façade −X) | +0,2 / 0 (carré 46) | ±0,7 |",
            "| B autre choix : (112 ; 120) | 6 | ±3,1 | ±9,2 |",
            "",
            "- **A** sur la bande plate entre la marge de la piste (x = −158 m) et la crête gauche (−165 m), à la lisière de "
            "la forêt ; marches et lampadaire dans la marge plate, jamais sur la piste.",
            "- **B** de l'autre côté, **côté Lac** : bord droit du front de neige (x = 152 m, entre la zone Building et la "
            "crête droite qui commence à 160 m), en remontant de la terrasse du lac gelé (125 ; −218). Ce secteur n'a pas de "
            "sapins aujourd'hui (aucun arbre à moins de 6 m d'une zone protégée) : le « petit bois » de la planche 219 est à "
            "**planter** (voir ci-dessous). Au sud de z = −120 m, le relief du village est sculpté et n'est pas recopié dans "
            "l'outil : rester au nord de −120 ou mesurer dans Studio.",
            "- Les identifiants `Treehouse_A/B/C` restent (ils sont sauvegardés) ; seules leurs coordonnées et la taille "
            "d'emprise (47 × 47) changent. Proposition : A sur `Treehouse_A`, B sur `Treehouse_C`, `Treehouse_B` en réserve.",
            "- **Clairière** : disque de 30 studs de rayon autour du pivot **sans sapin de carte** (exclusion dans le semis "
            "de `BuildMountain`, comme les zones protégées), neige lisse ; **couronne de 8 à 12 sapins** (kit `MET_Fir_*` "
            "existant) entre 32 et 48 studs, plus serrés derrière (côté crête), 2 ou 3 jeunes sapins et une souche côté "
            "chemin.",
            "- **Chemin d'accès** : bande de neige tassée de 8 studs, du bord de la piste ou de la Grand-Rue jusqu'au repère "
            "`StairBottom`, avec traces de pas (DEC-103) ; **2 lanternes sur poteau** (même modèle que le lampadaire du "
            "pied, ou `MET_LampPost` du village) au début et au milieu du chemin, allumées le soir.",
            "- **Vie** (DEC-103, coupée par « réduire les mouvements ») : fumée sur `Smoke_1`, petites chutes de neige des "
            "branches sur `CrownSnow` (`TreeSnowController`), lumière chaude sur `Lights_*`, vapeur du chocolat sur `Cocoa`. "
            "Budget : une lumière par étape, comme aujourd'hui."])],
    limits=["Rien n'est importé ni envoyé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Escaliers : rampes de collision et marges calculées dans Blender ; la montée réelle d'un avatar n'est **pas "
            "vérifiée en jeu**.",
            "Simplifications par rapport aux planches (budget PS5 ≤ 10 000 triangles par exemplaire) : plancher à 22 studs "
            "(≈ 4 avatars ; la planche en montre plus de 6, l'escalier serait trop long), couronne du sapin en 7 étages "
            "réguliers (silhouette plus « dessinée » que les branches peintes de la planche), 3 ou 4 branches basses au lieu "
            "d'une couronne complète sous la plate-forme, rondins à 5 facettes sans bouchons (bouts cachés par les poteaux "
            "d'angle), balustres tous les 1,6 à 1,8 stud, main courante seule côté tronc sur la spirale, 7 fenêtres sur A "
            "(5 sur B) au lieu de 10 à 12, skis du râtelier en rouge uni, lucarne du pignon peinte (pas de lucarne en relief "
            "sur le toit).",
            "Rondins clairs et marches texturés (SurfaceAppearance déjà envoyées `rough_wood`) ; tronc, toit, sapin, pierre "
            "en matières Roblox ; occlusion ambiante non cuite.",
            "Fumée, neige qui tombe et vapeur du chocolat : repères seulement (`Smoke_1`, `CrownSnow`, `Cocoa`).",
            "Emplacements : relief naturel seulement, bruit non recopié ; le côté Lac au sud de z = −120 m n'est pas mesuré."])


def mirrored(fn):
    """Retourne le modele en X (miroir) apres construction : vu de face, la disposition suit les planches 218 / 219
    (palier, escalier et lampadaire a gauche ; chalet principal a gauche pour B). Faces inversees, fil du bois, collisions
    (rotz, roty opposes) et reperes suivent."""
    def fx(p):
        return (-p[0], p[1], p[2])

    def w(a, *args):
        info = fn(a, *args)
        for b in a.bms.values():
            for v in b.verts:
                v.co.x = -v.co.x
            bmesh.ops.reverse_faces(b, faces=list(b.faces))
            lx = b.faces.layers.float.get("gx")
            if lx is not None:
                for f in b.faces:
                    f[lx] = -f[lx]
        for c in info["cols"]:
            c["c"] = Vector(fx(c["c"]))
            c["rotz"] = -c["rotz"]
            c["roty"] = -c.get("roty", 0.0)
        info["markers"] = {k: (fx(p), None if look is None else fx(look)) for k, (p, look) in info["markers"].items()}
        return info
    return w


def _check_budget(models):
    for t0 in (0, 3):
        tree = models[t0]
        for m in models[t0 + 1:t0 + 3]:
            tot = tree["rr"]["triangles"] + m["rr"]["triangles"]
            parts = len(tree["rr"]["parts"]) + len(m["rr"]["parts"])
            print(f"ASSEMBLY {tree['name']}+{m['name']} tris={tot} (<= 10000 : {tot <= 10000}) meshparts={parts} "
                  f"(12..16 : {12 <= parts <= 16})", flush=True)


SPECS = [dict(name="MET_TreeChalet_A_Tree", builder=mirrored(build_tree_a), folder="TreeChalet", budget=6200,
              file="tree_chalet_a_tree", clip_z=SINK, ground_offset=SINK),
         dict(name="MET_TreeChalet_A_Cabin_Light", builder=mirrored(build_cabin_a), args=("WoodLight",), folder="TreeChalet",
              budget=3800, file="tree_chalet_a_cabin_light", clip_z=SINK, ground_offset=SINK),
         dict(name="MET_TreeChalet_A_Cabin_Dark", builder=mirrored(build_cabin_a), args=("Timber",), folder="TreeChalet",
              budget=3800, file="tree_chalet_a_cabin_dark", clip_z=SINK, ground_offset=SINK),
         dict(name="MET_TreeChalet_B_Tree", builder=mirrored(build_tree_b), folder="TreeChalet", budget=6800,
              file="tree_chalet_b_tree", clip_z=SINK, ground_offset=SINK),
         dict(name="MET_TreeChalet_B_Cabin_Light", builder=mirrored(build_cabin_b), args=("WoodLight",), folder="TreeChalet",
              budget=3600, file="tree_chalet_b_cabin_light", clip_z=SINK, ground_offset=SINK),
         dict(name="MET_TreeChalet_B_Cabin_Dark", builder=mirrored(build_cabin_b), args=("Timber",), folder="TreeChalet",
              budget=3600, file="tree_chalet_b_cabin_dark", clip_z=SINK, ground_offset=SINK)]

models = V.run_pipeline(root, "model_chalet_arbre.py", "chalet_arbre", "Chalet dans l'arbre (`MET_TreeChalet_*`)", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="chalet dans l'arbre",
                        category="tree_chalet", fiche_prefix="import", finish_prefix="finish")
_check_budget(models)
