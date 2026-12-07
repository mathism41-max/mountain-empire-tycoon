# assets_p9.py : lot P9 (PNJ modelises, retour du 2e test PS5 du createur : « PNJ non modelises »).
# Proprietaire : art-blender-artist.
#  - 4 archetypes de visiteurs (figurants de VisitorController, SANS Humanoid, comme aujourd'hui) :
#      MET_NPC_Skier_A   : skieur adulte, veste de ski doublee a bande de poitrine sombre, casque + masque, skis, batons ;
#      MET_NPC_Child_A   : enfant (3,7 studs), grosse tete casquee, masque, petits skis, pas de batons ;
#      MET_NPC_Tourist_A : touriste / parent de famille, doudoune matelassee mi-cuisse, bonnet a pompon et echarpe
#                          tricotes assortis, lunettes de soleil, cheveux, skis et batons ;
#      MET_NPC_Expert_A  : expert, veste coque ajustee, casque a visiere + masque, sac a dos, skis longs, batons.
#    Decoupe commune (9 MeshParts au plus, une par piece et par matiere) : Body_Jacket, Body_Helmet|Body_Beanie,
#    Body_Skin, Body_Gear, Body_Lens, LeftLeg_Gear, RightLeg_Gear, Skis_SkiBase, Poles_Iron. Les jambes sont des pieces
#    a part dont le HAUT de la boite englobante est l'articulation de la hanche (meme convention que les bras de P7,
#    Props.PoseArm) : le code peut les balancer en marchant ou les relever sur le siege du telesiege.
#    Jacket, Helmet, Beanie et SkiBase sont recolores par le code (variete des visiteurs sans nouveau modele).
#  - MET_Char_Lea_A : Lea, accueil (DEC-046, Art Bible §29) : doudoune Nuit matelassee, bonnet rouge a revers et pompon,
#    crayon glisse dans le revers, badge vierge sur un cordon rouge, porte-bloc dans la main gauche. Finition P7 :
#    bras separes pour Props.PoseArm (LeftArm / RightArm, mains tenues), pivot entre les pieds.
# Cotes en STUDS (1 stud = 0,28 m), converties en metres a la creation des sommets. Avant : +Y Blender = -Z Roblox.
# Gauche du personnage = -X (Roblox : RightVector = +X quand LookVector = -Z).
import math
from mathutils import Vector, Matrix
from met_kit import asset, R, STUD
from assets_p5 import triangulate
from assets_p7 import V, loft, sweep, ell, box, interp, surf_y, bbox_studs, rb

U = STUD
_LAYER = "met_p9_done"
SOLE = 0.13          # dessus des skis / semelle des chaussures (studs)
LEGX = 0.36          # ecart des jambes et des skis (axe de chaque jambe)


# --- outils ------------------------------------------------------------------------------------------------
class Xform:
    """Tout ce qui est construit dans le bloc recoit la matrice M (metres). Pas d'imbrication."""
    def __init__(self, a, M):
        self.a, self.M = a, M

    def _mark(self):
        for bm in self.a.bms.values():
            lay = bm.verts.layers.int.get(_LAYER) or bm.verts.layers.int.new(_LAYER)
            for v in bm.verts:
                v[lay] = 1

    def __enter__(self):
        self._mark()
        return self

    def __exit__(self, *exc):
        for bm in self.a.bms.values():
            lay = bm.verts.layers.int.get(_LAYER)
            for v in bm.verts:
                if lay is None or v[lay] == 0:
                    v.co = self.M @ v.co
        self._mark()
        return False


def scale_about(c, k):
    p = Vector(c) * U
    return Matrix.Translation(p) @ Matrix.Diagonal((k, k, k, 1.0)) @ Matrix.Translation(-p)


def band(a, key, cx, cy, cz, rx, ry, h, t, a0=0.0, a1=360.0, seg=16, smooth=True):
    """Bande elliptique horizontale (anneau epais) de a0 a a1 degres (90 = avant, +Y). Toujours fermee."""
    bm = a.bm(key)
    full = (a1 - a0) >= 359.9
    n = seg if full else seg + 1
    rings = []
    for i in range(n):
        th = R(a0 + (a1 - a0) * i / seg)
        c, s = math.cos(th), math.sin(th)
        quad = []
        for (dr, dz) in ((0.0, -h / 2), (0.0, h / 2), (-t, h / 2), (-t, -h / 2)):
            quad.append(bm.verts.new(V(cx + (rx + dr) * c, cy + (ry + dr) * s, cz + dz)))
        rings.append(quad)
    faces = []
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if full else [])
    for A, B in pairs:
        for k in range(4):
            j = (k + 1) % 4
            faces.append(bm.faces.new((A[k], A[j], B[j], B[k])))
    if not full:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    for f in faces:
        f.smooth = smooth


def ski(a, key, x, yc, L):
    """Ski le long de Y : spatule relevee a l'avant (+Y), talon un peu releve, ligne de cote (studs)."""
    bm = a.bm(key)
    n = 10
    y0 = yc - 0.45 * L
    ss = [i / (n - 1) for i in range(n)]
    ss = sorted(set(ss + [0.92, 0.96]))

    def zf(s):
        if s > 0.84:
            return 0.30 * ((s - 0.84) / 0.16) ** 2
        if s < 0.06:
            return 0.07 * ((0.06 - s) / 0.06) ** 2
        return 0.0

    def wf(s):
        pts = [(0.0, 0.22), (0.03, 0.29), (0.45, 0.25), (0.82, 0.32), (0.93, 0.29), (1.0, 0.16)]
        for (s0, w0), (s1, w1) in zip(pts, pts[1:]):
            if s0 <= s <= s1:
                return w0 + (w1 - w0) * (s - s0) / (s1 - s0)
        return 0.2

    th = 0.06
    P = [Vector((x, y0 + s * L, zf(s))) for s in ss]
    loops = []
    for i, s in enumerate(ss):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        nrm = Vector((0.0, -t.z, t.y)).normalized()
        w = wf(s) / 2
        c = P[i]
        q = [c + Vector((-w, 0, 0)), c + Vector((w, 0, 0)), c + nrm * th + Vector((w, 0, 0)), c + nrm * th + Vector((-w, 0, 0))]
        loops.append([bm.verts.new(p * U) for p in q])
    for A, B in zip(loops, loops[1:]):
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((A[k], A[j], B[j], B[k]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])


def quilt(profile, z0, z1, step, bulge):
    """Anneaux d'une doudoune matelassee : coutures (rentrees) et boudins (gonfles) alternes.
    profile : [(z, rx, ry)] ; renvoie [(z, 0, cy, rx, ry)]."""
    def at(z):
        for (za, xa, ya), (zb, xb, yb) in zip(profile, profile[1:]):
            if za <= z <= zb:
                k = (z - za) / max(zb - za, 1e-6)
                return xa + (xb - xa) * k, ya + (yb - ya) * k
        p = profile[0] if z < profile[0][0] else profile[-1]
        return p[1], p[2]
    out = []
    z, k = z0, 0
    while z <= z1 + 1e-6:
        rx, ry = at(z)
        d = bulge if k % 2 else -bulge * 0.4
        out.append((z, 0.0, 0.0, rx + d, ry + d))
        z += step / 2
        k += 1
    return out


# =========================================================================================================
# VISITEURS
def boot(a, x):
    """Chaussure de ski rigide (le bas de pantalon la recouvre au-dessus de 0,55 stud) + boucles."""
    loft(a, "Gear", [(SOLE, x, 0.08, 0.235, 0.49), (SOLE + 0.10, x, 0.08, 0.25, 0.50),
                     (SOLE + 0.26, x, 0.03, 0.255, 0.43), (0.62, x, -0.03, 0.26, 0.33)], seg=10, smooth=True)
    for z in (0.42,):
        box(a, "Gear", (0.20, 0.05, 0.05), (x, 0.36 if z < 0.4 else 0.30, z), rot=(R(-35), 0, 0))


def leg(a, x, wide=0.0):
    loft(a, "Gear", [(0.50, x, -0.01, 0.31 + wide, 0.36), (0.72, x, -0.02, 0.29 + wide, 0.33),
                     (1.10, x, 0.02, 0.28 + wide, 0.30), (1.50, x, 0.06, 0.29 + wide, 0.31),
                     (1.95, x, 0.03, 0.32 + wide, 0.33), (2.30, x * 0.97, 0.0, 0.34 + wide, 0.35),
                     (2.48, x * 0.94, 0.0, 0.31 + wide, 0.32)], seg=8)


JACKETS = {
    # veste de ski doublee (skieur, enfant)
    "ski": [(2.10, 0, 0.00, 0.85, 0.59), (2.20, 0, 0.00, 0.86, 0.60), (2.55, 0, 0.00, 0.81, 0.56),
            (3.10, 0, 0.01, 0.80, 0.55), (3.55, 0, 0.02, 0.84, 0.57), (3.90, 0, 0.00, 0.86, 0.55),
            (4.08, 0, -0.01, 0.78, 0.48), (4.20, 0, -0.02, 0.55, 0.40), (4.30, 0, -0.02, 0.36, 0.33)],
    # veste coque ajustee (expert)
    "shell": [(2.15, 0, 0.00, 0.79, 0.53), (2.30, 0, 0.00, 0.79, 0.53), (2.70, 0, 0.00, 0.74, 0.50),
              (3.20, 0, 0.01, 0.76, 0.52), (3.60, 0, 0.02, 0.81, 0.54), (3.92, 0, 0.00, 0.83, 0.52),
              (4.08, 0, -0.01, 0.75, 0.46), (4.20, 0, -0.02, 0.53, 0.38), (4.30, 0, -0.02, 0.35, 0.32)],
}
DOWN_PROFILE = [(1.90, 0.86, 0.60), (2.40, 0.83, 0.57), (2.90, 0.80, 0.55), (3.50, 0.85, 0.57), (3.92, 0.87, 0.55)]
JACKETS["down"] = quilt(DOWN_PROFILE, 1.90, 3.92, 0.44, 0.035) + [
    (4.08, 0, -0.01, 0.80, 0.49), (4.20, 0, -0.02, 0.56, 0.41), (4.30, 0, -0.02, 0.36, 0.33)]
COAT_P = 2.3


def arms(a, cfg, J):
    """Manches (dans le corps : les visiteurs n'animent pas les bras), gants, epaules."""
    coat = "Jacket"
    for sx in (-1, 1):
        jx, jy, jz = sx * J[0], J[1], J[2]
        ell(a, coat, (jx, jy, jz), (0.30, 0.30, 0.27), seg=8, rings=4)
        pts = [(jx, jy, jz + 0.04), (sx * (J[0] + 0.06), -0.01, 3.45), (sx * (J[0] + 0.12), 0.06, 3.02),
               (sx * (J[0] + 0.10), 0.34, 2.74), (sx * (J[0] + 0.07), 0.56, 2.64), (sx * (J[0] + 0.07), 0.62, 2.62)]
        rad = [0.28, 0.27, 0.25, 0.24, 0.25, 0.22]
        if cfg["coat"] == "down":
            rad = [0.29, 0.30, 0.26, 0.28, 0.27, 0.23]
        sweep(a, coat, pts, rad, seg=6, side=(1, 0, 0))
        hx = sx * (J[0] + 0.07)
        ell(a, "Gear", (hx, 0.74, 2.60), (0.16, 0.19, 0.17), seg=6, rings=4)       # moufle autour de la poignee
        ell(a, "Gear", (hx - sx * 0.10, 0.76, 2.70), (0.06, 0.07, 0.09), seg=4, rings=3)   # pouce


def head_visitor(a, cfg):
    hc = (0.0, 0.04, 4.80)
    ell(a, "Skin", hc, (0.37, 0.40, 0.45), seg=12, rings=7)
    ell(a, "Skin", (0.0, 0.44, 4.68), (0.07, 0.08, 0.10), seg=6, rings=4, rot=(R(10), 0, 0))   # nez
    box(a, "Gear", (0.14, 0.03, 0.03), (0.0, 0.355, 4.50))                                       # bouche
    if cfg["head"] == "helmet":
        loft(a, "Helmet", [(4.60, 0, -0.03, 0.44, 0.48, {"tilt": 0.28}), (4.78, 0, -0.03, 0.465, 0.505, {"tilt": 0.22}),
                           (5.00, 0, -0.03, 0.46, 0.50, {"tilt": 0.12}), (5.18, 0, -0.03, 0.41, 0.45, {"tilt": 0.05}),
                           (5.32, 0, -0.03, 0.30, 0.33), (5.41, 0, -0.03, 0.12, 0.13)], seg=14)
        # nervures d'aeration sur le dessus (meme matiere)
        for x in (-0.16, 0.0, 0.16):
            box(a, "Helmet", (0.07, 0.42, 0.05), (x, -0.06, 5.36 - abs(x) * 0.35), rot=(R(-6), 0, 0))
        if cfg.get("visor"):
            # visiere (expert) : avancee du casque au-dessus du masque
            box(a, "Helmet", (0.62, 0.20, 0.05), (0.0, 0.50, 5.02), rot=(R(12), 0, 0), bevel=0.02)
        # masque : ecran bombe, monture et sangle (cote arriere du casque)
        band(a, "Lens", 0.0, 0.03, 4.84, 0.47, 0.485, 0.24, 0.05, 32, 148, seg=8)
        band(a, "Gear", 0.0, 0.03, 4.84, 0.455, 0.47, 0.30, 0.07, 26, 154, seg=8)
        band(a, "Gear", 0.0, -0.03, 4.86, 0.485, 0.52, 0.13, 0.03, 150, 390, seg=8)
    else:
        # cheveux sombres sous le bonnet (nuque, pattes)
        ell(a, "Gear", (0.0, -0.10, 4.74), (0.39, 0.37, 0.32), seg=8, rings=5)
        for sx in (-1, 1):
            ell(a, "Gear", (sx * 0.33, 0.10, 4.70), (0.07, 0.13, 0.16), seg=6, rings=4)
        # bonnet a revers et pompon
        loft(a, "Beanie", [(4.84, 0, 0.03, 0.42, 0.455, {"tiltb": 0.10}), (5.06, 0, 0.03, 0.435, 0.47, {"tiltb": 0.08}),
                           (5.07, 0, 0.03, 0.40, 0.435, {"tiltb": 0.06}), (5.24, 0, 0.02, 0.37, 0.40),
                           (5.37, 0, 0.02, 0.27, 0.30), (5.45, 0, 0.02, 0.10, 0.11)], seg=12)
        ell(a, "Beanie", (0.0, 0.02, 5.55), (0.15, 0.15, 0.14), seg=6, rings=5)
        # lunettes de soleil (verres sombres, branches)
        for sx in (-1, 1):
            ell(a, "Gear", (sx * 0.15, 0.435, 4.85), (0.13, 0.035, 0.085), seg=6, rings=4)
        box(a, "Gear", (0.10, 0.03, 0.03), (0.0, 0.45, 4.88))
        band(a, "Gear", 0.0, 0.03, 4.88, 0.38, 0.41, 0.035, 0.03, 12, 72, seg=3)
        band(a, "Gear", 0.0, 0.03, 4.88, 0.38, 0.41, 0.035, 0.03, 108, 168, seg=3)


def visitor(a, cfg):
    a.sharp = 60
    # jambes (pieces a part, haut de la boite = hanche) et chaussures
    for side, sx in (("Left", -1), ("Right", 1)):
        a.group = side + "Leg"
        boot(a, sx * LEGX)
        leg(a, sx * LEGX)
    a.group = "Body"
    for sx in (-1, 1):   # spheres de hanche : cachent la coupe des jambes quand elles tournent
        ell(a, "Gear", (sx * 0.33, 0.0, 2.40), (0.33, 0.34, 0.24), seg=6, rings=4)
    rings = JACKETS[cfg["coat"]]
    loft(a, "Jacket", rings, seg=14, p=COAT_P)
    J = (0.95, -0.02, 3.92) if cfg["coat"] == "shell" else (0.98, -0.02, 3.92)
    arms(a, cfg, J)
    # fermeture eclair, rabats de poches
    hem = rings[0][0]
    yz = surf_y(rings, 0.0, (hem + 4.05) / 2, COAT_P)
    box(a, "Gear", (0.05, 0.03, 4.05 - hem - 0.08), (0.0, yz + 0.01, (hem + 4.05) / 2 + 0.02))
    for sx in (-1, 1):
        z = hem + 0.45
        x = sx * 0.50
        y = surf_y(rings, x, z, COAT_P)
        box(a, "Jacket", (0.42, 0.06, 0.12), (x, y + 0.005, z), rot=(R(-8), 0, -math.atan2(sx * 0.4, 1.0)))
    if cfg.get("yoke"):
        # bande de poitrine sombre (veste bicolore), un peu au-dessus de la surface
        yk = [(z, cx, cy, rx + 0.018, ry + 0.018) for (z, cx, cy, rx, ry) in
              [(z,) + interp(rings, z) for z in (3.50, 3.62, 3.74, 3.86)]]
        loft(a, "Gear", yk, seg=14, p=COAT_P)
    if cfg.get("hem_band"):
        hb = [(z, cx, cy, rx + 0.015, ry + 0.015) for (z, cx, cy, rx, ry) in
              [(z,) + interp(rings, z) for z in (hem + 0.02, hem + 0.16, hem + 0.30)]]
        loft(a, "Gear", hb, seg=14, p=COAT_P)
    # col montant (ou echarpe tricotee du touriste) et capuche roulee dans le dos
    if cfg.get("scarf"):
        loft(a, "Beanie", [(4.16, 0, -0.01, 0.48, 0.45), (4.36, 0, 0.0, 0.48, 0.46, {"wob": 0.03, "freq": 5, "ph": 0.5}),
                           (4.52, 0, 0.01, 0.43, 0.42)], seg=12)
        sweep(a, "Beanie", [(0.20, 0.40, 4.36), (0.24, 0.55, 4.05), (0.27, 0.60, 3.70), (0.28, 0.60, 3.45)],
              [(0.15, 0.045)] * 4, seg=4, side=(1, 0, 0))
        for k in range(4):
            box(a, "Beanie", (0.04, 0.03, 0.10), (0.20 + k * 0.055, 0.60, 3.40))
    else:
        loft(a, "Jacket", [(4.18, 0, -0.02, 0.45, 0.42), (4.60, 0, -0.01, 0.42, 0.40),
                           (4.60, 0, -0.01, 0.36, 0.34), (4.24, 0, -0.02, 0.35, 0.33)], seg=10, loop=True)
    if cfg["coat"] != "shell":
        ell(a, "Jacket", (0.0, -0.44, 4.30), (0.38, 0.17, 0.23), seg=8, rings=4)
    if cfg.get("pack"):
        box(a, "Gear", (0.92, 0.42, 1.30), (0.0, -0.74, 3.20), bevel=0.12)
        ell(a, "Gear", (0.0, -0.74, 3.86), (0.42, 0.20, 0.10), seg=8, rings=4)
        box(a, "Gear", (0.70, 0.12, 0.50), (0.0, -0.98, 2.95), bevel=0.05)          # poche avant du sac
        for sx in (-1, 1):
            sweep(a, "Gear", [(sx * 0.40, -0.58, 3.85), (sx * 0.42, -0.25, 4.12), (sx * 0.44, 0.30, 4.00),
                              (sx * 0.46, 0.57, 3.55), (sx * 0.45, 0.58, 3.05)],
                  [(0.10, 0.03)] * 5, seg=4, side=(1, 0, 0))
        box(a, "Gear", (0.80, 0.04, 0.08), (0.0, 0.60, 3.45))   # sangle de poitrine
    head_scale = cfg.get("head_scale", 1.0)
    if head_scale != 1.0:
        with Xform(a, scale_about((0.0, 0.0, 4.30), head_scale)):
            head_visitor(a, cfg)
    else:
        head_visitor(a, cfg)
    # skis et fixations
    a.group = "Skis"
    for sx in (-1, 1):
        x = sx * LEGX
        ski(a, "SkiBase", x, 0.05, cfg["ski_len"])
        box(a, "SkiBase", (0.24, 1.10, 0.05), (x, 0.05, 0.085))                      # plaque
        box(a, "SkiBase", (0.26, 0.26, 0.12), (x, 0.66, 0.14))          # butee
        box(a, "SkiBase", (0.26, 0.30, 0.16), (x, -0.55, 0.16))         # talonniere
    if cfg.get("poles", True):
        a.group = "Poles"
        for sx in (-1, 1):
            hx = sx * (J[0] + 0.07)
            G = Vector((hx, 0.74, 2.88))
            T = Vector((sx * (J[0] + 0.40), 0.05, 0.05))
            d = (T - G).normalized()
            sweep(a, "Iron", [tuple(G), tuple(G + d * 0.50)], [0.07, 0.065], seg=6)   # poignee
            sweep(a, "Iron", [tuple(G + d * 0.45), tuple(T)], [0.035, 0.03], seg=4)   # tube
            bc = T - d * 0.30
            a.cyl("Iron", 0.17 * U, 0.03 * U, V(bc.x, bc.y, bc.z), seg=8, smooth=False)  # rondelle
    a.group = None
    s = cfg.get("scale", 1.0)
    if s != 1.0:
        M = Matrix.Diagonal((s, s, s, 1.0))
        for bm in a.bms.values():
            for v in bm.verts:
                v.co = M @ v.co
    triangulate(a)
    visitor_meta(a, cfg)


def visitor_meta(a, cfg):
    mn, mx = bbox_studs(a)
    c = (mn + mx) / 2
    off = (-c.x, 0.0, c.y)   # axes Roblox, du pivot FinishImport (sol, centre de l'emprise) vers l'origine (entre les pieds)
    hips = {}
    for side in ("Left", "Right"):
        bm = a.bms[f"{side}Leg_Gear"]
        xs = [v.co.x / U for v in bm.verts]
        ys = [v.co.y / U for v in bm.verts]
        zs = [v.co.z / U for v in bm.verts]
        hips[side] = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, max(zs))
    s = cfg.get("scale", 1.0)
    a.p9 = {"pivot_offset": off, "hips": hips, "sole": SOLE * s, "height": mx.z}
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    a.meta["pivot"] = (f"origine Blender = au sol (dessous des skis) **entre les pieds**. Depuis le pivot posé par FinishImport "
                       f"(sol, centre de l'emprise), décaler de ({f(off[0])} ; 0 ; {f(off[2])}) studs, axes Roblox "
                       f"(fait par `finish_p9_studio.luau`)")
    a.meta["semelle (studs)"] = (f"{SOLE * s:.2f} au-dessus du pivot (épaisseur des skis et des fixations) : à pied, skis masqués, "
                                 f"abaisser le modèle de {SOLE * s:.2f} stud").replace(".", ",")
    for side, h in hips.items():
        a.meta[f"hanche {side} (studs, axes Roblox, depuis le pivot)"] = rb(h) + " = haut de la boîte de la jambe"
    a.meta["hauteur"] = f"{mx.z:.2f} studs".replace(".", ",")


VIS_NOTES = [
    "**Figurant de visiteur** (VisitorController) : **sans Humanoid, sans os, sans animation** (décision du lot P9, voir Art "
    "Bible §31) : le code clone le modèle (pool), ancre une pièce racine et soude les autres, comme les Parts d'aujourd'hui.",
    "**Pièces** (après `finish_p9_studio.luau`) : `Jacket` (veste, **recolorée par le code**), `Helmet` ou `Beanie` "
    "(**recoloré**), `Skin`, `Gear` (pantalon des hanches, gants, monture, sac : sombre), `Lens` (écran du masque), "
    "`LeftLeg` / `RightLeg` (pantalon + chaussure ; **haut de la boîte = hanche**, même convention que `Props.PoseArm`), "
    "`Skis` (**recolorables**, attribut `HeldBy = LeftLeg` : assis, les skis suivent la **position** du pied gauche mais restent presque horizontaux, spatules baissées de 15°), "
    "`Poles` (bâtons). À pied : masquer `Skis` et `Poles` (comme `figure.skis` aujourd'hui) et abaisser de la semelle.",
    "Collisions : aucune (CanCollide, CanQuery, CanTouch = false ; CastShadow = false conseillé, comme les figurants actuels).",
    "Matières : `Jacket` et `Beanie` en Fabric, `Gear` Fabric, `Helmet`, `Lens`, `SkiBase` SmoothPlastic, bâtons `Iron` "
    "(Metal) ; pas de texture (Art Bible §21). Aucun logo, aucun texte, aucune marque.",
    "Même maillage pour tous les visiteurs d'un archétype (clones) : Roblox regroupe les maillages identiques au rendu.",
    "**Budget : 2 500 triangles et 9 MeshParts au plus par visiteur** (Art Bible §31 : ≈ un avatar R15 simple). "
    "15 visiteurs visibles (D3) ≈ 36 000 triangles ; plafond de 40 ≈ 100 000. `RenderFidelity = Automatic` : le moteur "
    "simplifie les visiteurs lointains. Coût à mesurer en jeu par le QA (non vérifié).",
]


@asset("npc_skier", "P9", "characters", "MET_NPC_Skier_A", "Visiteur : skieur adulte (casque, masque, skis, bâtons)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=VIS_NOTES + [
           "**Skieur adulte** (Art Bible §9) : veste de ski doublée à **bande de poitrine sombre** (bicolore), col montant et "
           "capuche roulée, pantalon de ski sur les chaussures, casque à nervures + masque à écran bleu nuit, moufles, "
           "skis de 5,6 studs (1,57 m) à spatule relevée, bâtons à rondelle tenus dans les mains, pointes plantées en arrière.",
           "Couleurs conseillées : veste = une des 6 couleurs de `JACKETS` (VisitorController) ; casque blanc #F2F2EE ou "
           "anthracite #3B3F46 ; skis #1B2A4E, #C8282E ou #F2F2EE.",
       ])
def npc_skier(a):
    visitor(a, {"coat": "ski", "head": "helmet", "yoke": True, "ski_len": 5.6})


@asset("npc_child", "P9", "characters", "MET_NPC_Child_A", "Visiteur : enfant (casque, masque, petits skis)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=VIS_NOTES + [
           "**Enfant** (familles, Art Bible §9) : même construction que le skieur, **réduite à 0,68** avec une **tête 1,22 fois "
           "plus grosse** (proportions d'enfant lisibles de loin), casque + masque, **pas de bâtons** (pièce `Poles` absente : "
           "le code doit l'accepter), skis courts.",
           "Couleurs conseillées : veste vive (jaune #F2B134, vert #3E9B5A, violet #7A4FB5), casque d'une autre couleur vive.",
       ])
def npc_child(a):
    visitor(a, {"coat": "ski", "head": "helmet", "yoke": False, "hem_band": True, "ski_len": 4.6, "poles": False,
                "scale": 0.68, "head_scale": 1.22})


@asset("npc_tourist", "P9", "characters", "MET_NPC_Tourist_A", "Visiteur : touriste / parent (doudoune, bonnet, écharpe)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=VIS_NOTES + [
           "**Touriste / parent de famille** (Art Bible §9) : **doudoune matelassée mi-cuisse** (boudins horizontaux), "
           "**bonnet à pompon et écharpe tricotés assortis** (pièce `Beanie`, recolorée : une seule couleur pour les deux), "
           "lunettes de soleil, cheveux sombres, capuche roulée, skis de 5,3 studs, bâtons. Pas de casque : silhouette "
           "« vacancier » distincte du skieur. Pas de pièce `Lens` (lunettes dans `Gear`).",
           "Couleurs conseillées : doudoune plus douce (crème #EDE3CF, rouge #C8282E, bleu nuit #2B3A55), bonnet contrasté.",
       ])
def npc_tourist(a):
    visitor(a, {"coat": "down", "head": "beanie", "scarf": True, "ski_len": 5.3})


@asset("npc_expert", "P9", "characters", "MET_NPC_Expert_A", "Visiteur : expert (veste coque, sac à dos, skis longs)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=VIS_NOTES + [
           "**Expert** (Art Bible §9) : veste coque ajustée à bas sombre, casque à **visière** + masque, **sac à dos** à "
           "bretelles et sangle de poitrine, skis longs de 6,0 studs (1,68 m), bâtons. Silhouette plus fine et chargée "
           "dans le dos : lisible de dos sur la piste.",
           "Couleurs conseillées : veste orange #E36F2C ou rouge #C8282E (expert = couleurs franches), casque anthracite.",
       ])
def npc_expert(a):
    visitor(a, {"coat": "shell", "head": "helmet", "visor": True, "pack": True, "hem_band": True, "ski_len": 6.0})


# =========================================================================================================
# LEA (accueil, guichet des forfaits)
LEA_PROFILE = [(2.05, 0.80, 0.53), (2.40, 0.74, 0.49), (2.75, 0.70, 0.47), (3.30, 0.77, 0.55), (3.62, 0.80, 0.55),
               (3.85, 0.81, 0.51)]
LEA_COAT = quilt(LEA_PROFILE, 2.05, 3.85, 0.30, 0.03) + [
    (4.00, 0, -0.01, 0.74, 0.46), (4.12, 0, -0.02, 0.52, 0.37), (4.22, 0, -0.02, 0.32, 0.29)]
L_J = {"gauche": (-0.95, -0.02, 3.90), "droite": (0.95, -0.02, 3.90)}
CLIP_C = (-0.97, 0.10, 1.32)        # centre du porte-bloc (studs)


def lea_arm(a, side, J):
    """Manche matelassee verticale (haut de la boite = epaule) + main nue (piece a part, tenue par le bras)."""
    jx, jy, jz = J
    a.group = side + "Arm"
    r0 = 0.28
    rings = []
    for k, dz in enumerate((1.72, 1.62, 1.45, 1.25, 1.05, 0.85, 0.65, 0.45, 0.25, 0.10, 0.0)):
        d = 0.025 if k % 2 else -0.01
        rr = r0 - 0.08 if dz == 0.0 else (r0 + 0.01 if dz >= 1.62 else r0 + d)
        rings.append((jz - dz, jx, jy, rr - 0.01, rr))
    loft(a, "DownNight", rings, seg=12)
    hz = jz - 1.92
    sx = 1 if jx > 0 else -1
    ell(a, "Skin", (jx, jy + 0.02, hz), (0.11, 0.15, 0.20), seg=10, rings=6)                 # main
    ell(a, "Skin", (jx - sx * 0.07, jy + 0.15, hz + 0.04), (0.05, 0.06, 0.10), seg=6, rings=4, rot=(R(-20), 0, 0))
    a.group = "Body"


@asset("npc_lea", "P9", "characters", "MET_Char_Lea_A", "Léa, l'accueil (doudoune Nuit, bonnet rouge, crayon)",
       budget=4000, collide_all=False, origin="au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=[
           "**Léa** (DEC-046, Art Bible §29 : accueil = doudoune `Night`, bonnet rouge et crayon), même finition qu'Émile et "
           "Marcel (lot P7) : statique (pas d'os), **découpée pour `Props.PoseArm`** : chaque bras est une pièce à part, manche "
           "verticale dont le **haut de la boîte englobante est l'épaule** ; les mains (`LeftHand`, `RightHand`) et le "
           "porte-bloc (`Clipboard`, `ClipboardSheet`) portent `HeldBy` et suivent le bras.",
           "Tenue : **doudoune matelassée Nuit** #1B2A4E (clé `DownNight`, Fabric) à col montant et fermeture éclair, "
           "pantalon de laine anthracite, après-ski en cuir à revers de fourrure crème, **bonnet rouge** à revers et pompon "
           "(clé `Fabric` #C8282E, comme `MET_Char_Beanie_A`), **crayon jaune** glissé dans le revers au-dessus de l'oreille "
           "droite (pointe taillée couleur bois), cheveux châtains (`HairBrown`) : mèches autour du visage et natte basse "
           "attachée d'un lien rouge. **Badge vierge** (`Paper`) sur un cordon rouge : le prénom viendra d'un SurfaceGui "
           "(aucun texte en géométrie). **Porte-bloc** dans la main gauche (feuille crème, pince en bois).",
           "Visage tourné vers le joueur (elle encaisse au guichet) : yeux, sourcils, nez, sourire ; lisible à 10 studs.",
           "Une seule couleur vive : le rouge du bonnet, du cordon et du lien (même rouge) ; le jaune du crayon est un détail.",
           "**Noms des MeshParts** : `<Modèle>_<Pièce>_<Clé>` ; après la palette, `tools/blender/finish_p9_studio.luau` renomme "
           "les pièces (`LeftArm`, `RightArm`, `LeftHand`, `RightHand`, `Clipboard`, `ClipboardSheet`), pose le pivot entre "
           "les pieds et coupe les collisions.",
           "Collisions : aucune (PNJ derrière le comptoir ; le comptoir porte sa propre collision).",
       ])
def npc_lea(a):
    a.sharp = 60
    a.group = "Body"
    # apres-ski et jambes
    for sx in (-1, 1):
        x = sx * 0.33
        loft(a, "Leather", [(0.00, x, 0.10, 0.24, 0.48), (0.12, x, 0.10, 0.26, 0.50), (0.30, x, 0.03, 0.26, 0.41),
                            (0.55, x, -0.02, 0.25, 0.31), (0.80, x, -0.02, 0.26, 0.29)], seg=12)
        loft(a, "FabricCream", [(0.70, x, -0.02, 0.29, 0.32), (0.80, x, -0.02, 0.31, 0.34, {"wob": 0.04, "freq": 9}),
                                (0.95, x, -0.02, 0.30, 0.33, {"wob": 0.04, "freq": 9, "ph": 1.0}),
                                (0.98, x, -0.02, 0.25, 0.28)], seg=14)
        loft(a, "WoolCharcoal", [(0.90, x, -0.02, 0.22, 0.24), (1.30, x, 0.0, 0.23, 0.25), (1.65, x, 0.02, 0.25, 0.26),
                                 (2.05, x, 0.0, 0.29, 0.30), (2.40, x * 0.94, 0.0, 0.32, 0.32)], seg=10)
    # doudoune matelassee
    loft(a, "DownNight", LEA_COAT, seg=18, p=COAT_P)
    for J in L_J.values():
        ell(a, "DownNight", J, (0.29, 0.29, 0.26), seg=12, rings=6)
    loft(a, "DownNight", [(4.06, 0, -0.02, 0.44, 0.40), (4.42, 0, -0.02, 0.41, 0.38),
                          (4.42, 0, -0.02, 0.35, 0.32), (4.10, 0, -0.02, 0.34, 0.31)], seg=16, loop=True)
    yz = surf_y(LEA_COAT, 0.0, 3.0, COAT_P)
    box(a, "WoolCharcoal", (0.05, 0.03, 2.25), (0.0, yz + 0.012, 3.22))                   # fermeture eclair
    box(a, "WoolCharcoal", (0.05, 0.03, 0.30), (0.0, 0.42, 4.27))                         # dans le col
    for sx in (-1, 1):
        x, z = sx * 0.46, 2.45
        y = surf_y(LEA_COAT, x, z, COAT_P)
        box(a, "DownNight", (0.05, 0.05, 0.40), (x, y + 0.01, z), rot=(0, R(sx * 12), -math.atan2(sx * 0.5, 1.0)))
    # cordon rouge et badge vierge
    by = surf_y(LEA_COAT, 0.0, 3.25, COAT_P)
    for sx in (-1, 1):
        sweep(a, "Fabric", [(sx * 0.30, 0.10, 4.30), (sx * 0.30, 0.36, 4.10), (sx * 0.22, by - 0.01, 3.75),
                            (sx * 0.06, by + 0.02, 3.52)], [(0.04, 0.012)] * 4, seg=4, side=(1, 0, 0), smooth=False)
    box(a, "Paper", (0.40, 0.03, 0.50), (0.0, by + 0.04, 3.25), bevel=0.012)
    box(a, "Fabric", (0.12, 0.03, 0.07), (0.0, by + 0.04, 3.52))
    # cou, tete, visage
    ell(a, "Skin", (0.0, 0.0, 4.20), (0.17, 0.17, 0.22), seg=8, rings=4)
    hz = 4.66
    ell(a, "Skin", (0.0, 0.06, hz), (0.36, 0.39, 0.44), seg=14, rings=8)
    ell(a, "Skin", (0.0, 0.46, hz - 0.08), (0.06, 0.07, 0.09), seg=8, rings=5, rot=(R(12), 0, 0))
    for sx in (-1, 1):
        ell(a, "Skin", (sx * 0.355, 0.04, hz - 0.03), (0.05, 0.10, 0.13), seg=8, rings=5)                     # oreilles
        ell(a, "Leather", (sx * 0.145, 0.405, hz + 0.05), (0.045, 0.03, 0.055), seg=6, rings=4)               # yeux
        box(a, "HairBrown", (0.13, 0.03, 0.03), (sx * 0.15, 0.405, hz + 0.15), rot=(0, R(sx * -10), 0))      # sourcils
    sweep(a, "Leather", [(-0.10, 0.385, hz - 0.22), (-0.04, 0.405, hz - 0.255), (0.04, 0.405, hz - 0.255),
                         (0.10, 0.385, hz - 0.22)], [0.016] * 4, seg=4)                                          # sourire
    # cheveux : calotte, meches autour du visage, frange, natte basse et lien rouge
    ell(a, "HairBrown", (0.0, -0.06, hz + 0.06), (0.385, 0.40, 0.40), seg=12, rings=7)
    for sx in (-1, 1):
        sweep(a, "HairBrown", [(sx * 0.30, 0.22, hz + 0.18), (sx * 0.36, 0.24, hz - 0.05), (sx * 0.33, 0.24, hz - 0.32)],
              [(0.06, 0.09), (0.07, 0.10), (0.03, 0.05)], seg=6, side=(1, 0, 0))
    ell(a, "HairBrown", (0.0, 0.31, hz + 0.25), (0.30, 0.11, 0.07), seg=10, rings=5)
    sweep(a, "HairBrown", [(0.0, -0.38, hz - 0.05), (0.02, -0.47, hz - 0.35), (0.04, -0.50, hz - 0.62), (0.05, -0.48, hz - 0.84)],
          [0.13, 0.11, 0.09, 0.05], seg=8)
    for k, t in enumerate((0.25, 0.5)):
        ell(a, "HairBrown", (0.02 + 0.01 * k, -0.48 - 0.01 * k, hz - 0.30 - 0.27 * k), (0.12, 0.11, 0.09), seg=8, rings=4)
    loft(a, "Fabric", [(hz - 0.18, 0.012, -0.445, 0.115, 0.105), (hz - 0.10, 0.008, -0.43, 0.12, 0.11)], seg=10)
    # bonnet rouge a revers et pompon
    loft(a, "Fabric", [(hz + 0.12, 0, 0.05, 0.415, 0.445, {"tiltb": 0.12}), (hz + 0.34, 0, 0.05, 0.43, 0.46, {"tiltb": 0.10}),
                       (hz + 0.35, 0, 0.05, 0.395, 0.425, {"tiltb": 0.08}), (hz + 0.52, 0, 0.04, 0.37, 0.40),
                       (hz + 0.64, 0, 0.04, 0.27, 0.29), (hz + 0.71, 0, 0.04, 0.10, 0.11)], seg=16)
    ell(a, "Fabric", (0.0, 0.04, hz + 0.81), (0.14, 0.14, 0.13), seg=8, rings=6)
    # crayon glisse dans le revers, au-dessus de l'oreille droite (pointe taillee couleur bois)
    pc = Vector((0.43, 0.10, hz + 0.24))
    a.cyl("Yellow", 0.04 * U, 0.44 * U, V(pc.x, pc.y - 0.22, pc.z), rot=(R(-90), 0, 0), seg=6, smooth=False)
    a.cone("Skin", 0.04 * U, 0.10 * U, V(pc.x, pc.y + 0.22, pc.z), rot=(R(-90), 0, 0), seg=6, smooth=False)
    # bras et porte-bloc
    for name, J in L_J.items():
        lea_arm(a, "Left" if name == "gauche" else "Right", J)
    a.group = "Clipboard"
    cx, cy, cz = CLIP_C
    box(a, "WoodLight", (0.06, 0.95, 1.25), (cx, cy, cz), bevel=0.015)
    box(a, "WoodLight", (0.10, 0.30, 0.10), (cx, cy, cz + 0.60), bevel=0.02)            # pince
    box(a, "Paper", (0.02, 0.82, 1.05), (cx - 0.04, cy, cz - 0.05))                     # feuille, cote exterieur
    a.group = None
    triangulate(a)
    mn, mx = bbox_studs(a)
    c = (mn + mx) / 2
    off = (-c.x, 0.0, c.y)
    a.p9 = {"pivot_offset": off, "joints": dict(L_J), "height": mx.z}
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    a.meta["pivot"] = (f"origine Blender = au sol **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de "
                       f"l'emprise), décaler de ({f(off[0])} ; 0 ; {f(off[2])}) studs, axes Roblox (fait par `finish_p9_studio.luau`)")
    for k, v in L_J.items():
        a.meta[f"épaule {k} (studs, axes Roblox, depuis le pivot entre les pieds)"] = rb(v)
    a.meta["badge (studs, axes Roblox)"] = f"centre {rb((0.0, by + 0.055, 3.25))}, 0,40 × 0,50 studs, face vers −Z : SurfaceGui « Léa »"
    a.meta["hauteur"] = f"{mx.z:.2f} studs (sommet du pompon)".replace(".", ",")
