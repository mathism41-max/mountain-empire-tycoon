# model_groomer_kit.py : dameuse ameliorable, 8 pieces ajoutees sur MET_Vehicle_Groomer_A (DEC-084, DEC-085) et texture
# de stries `groom_tracks` en 4 largeurs. Proprietaire : art-blender-artist. Spec : docs/design/DAMEUSE_AMELIORABLE.md §2 et §10.
#
# Principe du kit : chaque piece est modelisee DANS LE REPERE DE LA DAMEUSE (memes cotes que tools/blender/model_groomer_v1.py,
# meme recentrage). Deux micro-tetraedres `_Anchor` symetriques forcent la boite englobante a etre centree sur l'origine de la
# dameuse : apres FinishImport, `piece:PivotTo(dameuse:GetPivot())` pose la piece exactement a sa place. Aucun maillage de la
# dameuse n'est modifie ni re-envoye (aucun nouveau vehicule).
# Compatibilite avec l'arbre (deja livres) : treuil PIS-11 (`MET_Tree_GroomerWinch`, plateau arriere), chauffe-moteur et fumee
# PIS-07 (reperes Smoke_* de l'echappement), gyrophare PIS-03 (`MET_Tree_Beacon`, toit) : zones reservees, controle
# d'intersection des boites a chaque execution (ligne COMPAT de la sortie).
#
# Usage : blender --background --factory-startup --python tools/blender/model_groomer_kit.py -- <racine> [--no-render]
import bpy, bmesh, sys, os, math, json
from contextlib import contextmanager
import numpy as np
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
SCRIPT = "model_groomer_kit.py"
GROOMER_FBX = os.path.join(root, "assets", "models", "vehicles", "groomer.fbx")
WINCH_FBX = os.path.join(root, "assets", "models", "tree", "groomer_winch.fbx")
BEACON_FBX = os.path.join(root, "assets", "models", "tree", "beacon.fbx")
TEXDIR = os.path.join(root, "assets", "textures", "met", "groom_tracks")
TRACK_TILE = 2.24          # 1 image de stries = 2,24 m = 8 studs (une bande de 16 studs = 2 images exactement)

KEYS = {
    # cles de la dameuse (memes valeurs que model_groomer_v1.py / finish_groomer_studio.luau)
    "Primary": ("C8282E", "SmoothPlastic", 0.35, 0.0, True, "carrosserie rouge (emplacement 1, recolorable)"),
    "Accent": ("3A3E44", "Metal", 0.55, 0.0, True, "lame (emplacement 3, recolorable)"),
    # nouvelles cles du kit de la dameuse
    "Chrome": ("D5D9DE", "Metal", 0.12, 1.0, False, "acier chrome : double echappement"),
    "LedWhite": ("EEF4FF", "Neon", 0.30, 0.0, False, "barre de LED blanches (cabine panoramique)"),
    "Fog": ("E8EEF3", "SmoothPlastic", 0.60, 0.0, False, "buee des vitres (cabine chauffee), transparence posee par le code"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "filaments des vitres chauffantes (cuivre)"),
    "Groom": ("F4F7FB", "Snow", 0.85, 0.0, False, "neige damee a stries (SurfaceAppearance groom_tracks)"),
}
for _k, _v in KEYS.items():
    V.VILLAGE_KEYS[_k] = _v
    if _k in ("Primary", "Accent"):
        K.PALETTE[_k] = _v          # comme model_groomer_v1.py (Accent = lame graphite, pas la couleur de piste)
    else:
        K.PALETTE.setdefault(_k, _v)
V.TEX["Groom"] = ("groom_tracks", TRACK_TILE, ("", "", ""))   # IDs a remplir apres l'envoi des 3 images

# ---------------------------------------------------------------------------------------------------------
# Cotes de la dameuse (metres, repere BRUT de model_groomer_v1.py, avant recentrage). Recopiees a l'identique.
G, BELT, TW, XT = 0.065, 0.07, 0.85, 1.075
WR, WZ = 0.30, 0.30 + G
ROAD_Y = (-1.30, -0.65, 0.0, 0.65, 1.30)
IDL = (1.95, 0.38 + G, 0.33)
SPR = (-1.98, 0.40 + G, 0.36)
ZD0, ZD1 = 1.04, 1.11
CX, CY0, CY1, ZG, ZR = 1.00, 0.55, 2.02, 1.50, 2.78
XTOP = CX - 0.10
YB, BLADE_H, WING_X, WING_A, BX = 2.90, 1.05, 1.25, 28.0, 1.88
TILL_C = (-3.25, 0.30)
HW = 1.55                      # demi-largeur de la fraise (flasques de 1,55 a 1,59)
WING_IN, WING_OUT = 1.60, 3.04 # ailes de fraise (|x|) ; flasque d'extremite jusqu'a 3,08 m -> 6,16 m = 22 studs depliees
HINGE_Z = 0.74


def groomer_frame():
    """Lit le FBX de la dameuse : decalage du recentrage (Y) et demi-dimensions (metres)."""
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=GROOMER_FBX, axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    mn, mx = K.world_bbox(objs)
    light = [o for o in objs if o.name.endswith("_Light")]
    lmx = K.world_bbox(light)[1]
    shift = lmx.y - (CY1 + 0.275 + 0.015)     # face avant des phares : CY1 + 0,275 + 0,015 dans le repere brut
    tris = sum(K.tri_count(o) for o in objs)
    K.reset_scene()
    return shift, (mx.x - mn.x) / 2, (mx.y - mn.y) / 2, mx.z, tris, (mn, mx)


SHIFT, GX, GY, GZ, GROOMER_TRIS, GBOX = groomer_frame()
print(f"GROOMER shift_y={SHIFT:.4f} m half=({GX:.3f}, {GY:.3f}) top={GZ:.3f} tris={GROOMER_TRIS} "
      f"centre_x={(GBOX[0].x + GBOX[1].x) / 2:.4f} centre_y={(GBOX[0].y + GBOX[1].y) / 2:.4f}", flush=True)


def P(x, y, z):
    """Point du repere brut (metres) -> studs Blender du repere recentre (reperes, collisions)."""
    return (x / U, (y + SHIFT) / U, z / U)


def D(x, y, z):
    return (x, y, z)


@contextmanager
def grp(a, name):
    g = a.group
    a.group = name
    try:
        yield
    finally:
        a.group = g


def finalize(a):
    """Repere brut (m) -> studs recentres ; ancres symetriques (au moins la boite de la dameuse) : pivot = pivot de la dameuse."""
    a.group = None
    hx, hy, zt = GX / U, GY / U, 0.0
    for b in a.bms.values():
        for v in b.verts:
            v.co = Vector((v.co.x / U, (v.co.y + SHIFT) / U, v.co.z / U))
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, zt))
    return hx, hy, zt


def tube(a, key, p0, p1, r, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    rot = d.normalized().to_track_quat("Z", "Y").to_euler()
    return a.cyl(key, r, d.length, tuple(p0), rot=tuple(rot), seg=seg)


def side_prism(a, key, prof, x0, x1):
    """Profil (y, z) extrude en X de x0 a x1 (comme model_groomer_v1.py)."""
    return a.prism(key, prof, abs(x1 - x0), ((x0 + x1) / 2, 0, 0), rot=(0, 0, R(90)))


def slab(a, key, corners, t):
    c = [Vector(p) for p in corners]
    n = (c[1] - c[0]).cross(c[3] - c[0]).normalized() * (t / 2)
    verts = [tuple(p - n) for p in c] + [tuple(p + n) for p in c]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    a.faces(key, verts, faces)


# --- train roulant (identique a la dameuse) ---------------------------------------------------------------
def hull2d(pts):
    pts = sorted(set(pts))
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def resample(poly, n):
    P_ = [Vector(p) for p in poly]
    seg = [(P_[i], P_[(i + 1) % len(P_)]) for i in range(len(P_))]
    lens = [(b - a).length for a, b in seg]
    per = sum(lens)
    out = []
    for k in range(n):
        s = per * k / n
        i = 0
        while s > lens[i]:
            s -= lens[i]; i += 1
        a, b = seg[i]
        t = (b - a).normalized()
        out.append((a + (b - a) * (s / max(lens[i], 1e-9)), t, Vector((t.y, -t.x))))
    sm = []
    for k in range(n):
        p, _, _ = out[k]
        t = (out[(k + 1) % n][0] - out[k - 1][0]).normalized()
        sm.append((p, t, Vector((t.y, -t.x))))
    return sm, per


def track_contour():
    circles = [(y, WZ, WR) for y in ROAD_Y] + [IDL, SPR]
    pts = []
    for cy, cz, r in circles:
        rr = r + BELT
        for i in range(96):
            t = 2 * math.pi * i / 96
            pts.append((round(cy + rr * math.cos(t), 6), round(cz + rr * math.sin(t), 6)))
    return hull2d(pts)


def blade_profile():
    out = []
    for i in range(9):
        s = i / 8
        out.append((YB - 0.24 * math.sin(math.pi * s * 0.92) + 0.07 * s * s, 0.03 + BLADE_H * s))
    return out


def blade_dy(x):
    ax = abs(x)
    return (ax - WING_X) * math.tan(R(WING_A)) if ax > WING_X else 0.0


def star(cy, cz, n, r1, r2):
    return [(cy + (r1 if k % 2 == 0 else r2) * math.cos(2 * math.pi * k / n),
             cz + (r1 if k % 2 == 0 else r2) * math.sin(2 * math.pi * k / n)) for k in range(n)]


def comb(a, key, xc, W, teeth, top, bot, bar=True):
    """Peigne de finition (bande a dents) de top (y, z) a bot (y, z), largeur W centree en xc ; barre de fer en haut."""
    top, bot = Vector((0, top[0], top[1])), Vector((0, bot[0], bot[1]))
    d = top - bot
    L = d.length
    th = math.atan2(-d.y, d.z)
    prof = [(-W / 2, L), (W / 2, L)]
    for i in range(teeth, -1, -1):
        x = -W / 2 + W * i / teeth
        prof.append((x, 0.0))
        if i > 0:
            prof.append((x - W / teeth / 2, 0.07))
    a.prism(key, prof, 0.025, (xc, bot.y, bot.z), rot=(th, 0, 0))
    if bar:
        a.box("Iron", (W + 0.04, 0.08, 0.06), (xc, top.y, top.z), bevel=0.01)


def info(cols, markers, doc, **kw):
    d = dict(cols=cols, markers=markers, groups_doc=doc)
    d.update(kw)
    return d


def mk(x, y, z, look=None):
    """Repere : position (repere brut, m) et direction de regard (Blender) -> format village_kit."""
    return (P(x, y, z), look)


# =========================================================================================================
# 1. Vitesse V1 : crampons d'acier sur les chenilles
def open_box(a, key, size, loc, ang):
    """Boite sans sa face -Z locale (posee sur la bande) : 10 triangles. Rotation ang autour de X."""
    sx_, sy_, sz_ = (v / 2 for v in size)
    m = Matrix.Translation(loc) @ Matrix.Rotation(ang, 4, "X")
    vs = [tuple(m @ Vector((x, y, z))) for z in (-sz_, sz_) for y in (-sy_, sy_) for x in (-sx_, sx_)]
    a.faces(key, vs, [(4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)])


def b_cleats(a):
    poly = track_contour()
    _, per = resample(poly, 56)
    ng = int(round(per / 0.27))
    cr, _ = resample(poly, ng)
    for sx in (-1, 1):
        for k, (p, t, n) in enumerate(cr):
            h = G + 0.012
            c = p + n * (h / 2)
            ang = math.atan2(t.y, t.x)
            open_box(a, "Steel", (TW + 0.12, 0.085, h), (sx * XT, c.x, c.y), ang)
    finalize(a)
    return info(V.Cols(), {}, [
        f"Crampons d'acier posés sur les {ng} crampons de chaque chenille (mêmes positions que le modèle de base, un peu plus "
        "larges et plus hauts : ils les recouvrent ; boîtes sans face intérieure, posées sur la bande). Les crampons du brin "
        "inférieur sont coupés au sol (z = 0) comme ceux de la dameuse."], ng=ng)


# 2. Vitesse V2 : fraise haute vitesse (dents) et gerbe de neige
def b_tiller_fast(a):
    cy, cz = TILL_C
    for x in (-0.975, -0.325, 0.325, 0.975):
        side_prism(a, "Steel", star(cy, cz, 16, 0.30, 0.215), x - 0.015, x + 0.015)
    a.box("Iron", (0.44, 0.26, 0.06), (0.55, cy, cz + 0.42))
    a.cyl("Iron", 0.13, 0.36, (0.37, cy, cz + 0.55), rot=(0, R(90), 0), seg=10)
    a.cyl("Steel", 0.06, 0.05, (0.73, cy, cz + 0.55), rot=(0, R(90), 0), seg=8)
    for x in (0.45, 0.62):
        tube(a, "Rubber", (x, cy + 0.12, cz + 0.62), (x, -2.36, 1.16), 0.028, seg=6)
    with grp(a, "Spray"):
        import random
        rng = random.Random(85)
        for i in range(8):
            f = i / 7
            x = (rng.uniform(-1.0, 1.0)) * (0.9 + 0.5 * f)
            y = cy - 0.55 - 0.85 * f
            z = 0.45 + 1.05 * math.sin(math.pi * (0.25 + 0.55 * f))
            r = 0.22 - 0.09 * f
            a.ico("Snow", 1.0, (x, y, z), scale=(r * 1.3, r, r * 0.8), sub=1)
    finalize(a)
    mk_ = {f"Spray_{i + 1}": mk(x, cy - 0.55, 0.55, (0, -0.6, 0.8)) for i, x in enumerate((-1.0, 0.0, 1.0))}
    return info(V.Cols(), mk_, [
        "Fraise haute vitesse : 4 couronnes de dents d'acier plus longues entre les 5 de la dameuse, moteur hydraulique sur le "
        "carter et ses 2 flexibles.",
        "Gerbe de neige : groupe `Spray` (8 mottes, **caché par défaut**) ; le code le montre pendant le damage. Mieux : des "
        "ParticleEmitter du code sur les repères `Spray_1` à `Spray_3` (regard vers l'arrière et le haut) ; le groupe `Spray` "
        "sert alors de repli pour la qualité basse."], hidden_groups=["Spray"])


# 3. Vitesse V3 : moteur V8, double echappement chrome (fumee PIS-07)
def b_v8(a):
    mk_ = {}
    for i, sx in enumerate((-1, 1)):
        x, y = sx * 0.70, 0.28
        a.cyl("Chrome", 0.115, 0.98, (x, y, 1.82), seg=12)
        a.cyl("Chrome", 0.115, 0.08, (x, y, 2.80), seg=12, r2=0.13)
        a.cyl("Iron", 0.13, 0.015, (x, y - 0.02, 2.90), rot=(R(-25), 0, 0), seg=10)
        a.cyl("Steel", 0.135, 0.40, (x, y, 2.00), seg=10)
        for z in (1.95, 2.42):
            a.cyl("Iron", 0.145, 0.035, (x, y, z), seg=10)
        a.box("Iron", (0.05, CY0 + 0.02 - (y + 0.13), 0.06), (x, (y + 0.13 + CY0 + 0.02) / 2, 2.55))
        mk_[f"Smoke_{i + 1}"] = mk(x, y, 2.93, (0, 0, 1))
    finalize(a)
    return info(V.Cols(), mk_, [
        "Double échappement chromé (une pile de chaque côté du compartiment moteur) : la pile gauche **gaine** l'échappement de "
        "la dameuse, la droite est nouvelle ; pare-chaleur d'acier, colliers, clapet de pluie, attache sur la paroi de cabine.",
        "Fumée (PIS-07, « dameuse chauffée ») : repères `Smoke_1` (gauche, au-dessus de l'échappement d'origine) et `Smoke_2` ; "
        "sans cette pièce, la fumée PIS-07 garde la position de `Smoke_1` (sortie du tuyau d'origine, 7 cm plus bas)."])


# 4. Largeur L1 (et L4) : lame elargie, verins de la lame 12 voies
def blade_panel(a, xs, key="Accent"):
    prof = blade_profile()
    T = 0.06
    bm = a.bm(key)
    F, B = [], []
    for x in xs:
        dy = blade_dy(x)
        F.append([bm.verts.new((x, y + dy, z)) for y, z in prof])
        B.append([bm.verts.new((x, y + dy - T, z)) for y, z in prof])
    for c in range(len(xs) - 1):
        for k in range(len(prof) - 1):
            bm.faces.new((F[c][k], F[c + 1][k], F[c + 1][k + 1], F[c][k + 1]))
            bm.faces.new((B[c][k], B[c][k + 1], B[c + 1][k + 1], B[c + 1][k]))
        bm.faces.new((F[c][0], B[c][0], B[c + 1][0], F[c + 1][0]))
        bm.faces.new((F[c][-1], F[c + 1][-1], B[c + 1][-1], B[c][-1]))
    bm.faces.new(F[0] + list(reversed(B[0])))
    bm.faces.new(F[-1] + list(reversed(B[-1])))


EXT = 0.36   # elargissement de chaque cote (lame 3,76 -> 4,48 m = 16 studs)


def b_blade_wide(a):
    prof = blade_profile()
    T = 0.06
    xe = BX + EXT
    for s in (-1, 1):
        xs = [BX - 0.03, BX + EXT / 2, xe]
        blade_panel(a, [s * x for x in (xs if s > 0 else reversed(xs))])
        xa, xb = s * (BX - 0.03), s * xe
        a.beam("Steel", (xa, YB + blade_dy(xa) - 0.03, 0.075), (xb, YB + blade_dy(xb) - 0.03, 0.075), 0.10, 0.09)
        tube(a, "Accent", (s * (BX - 0.08), YB + 0.04 + blade_dy(BX - 0.08), BLADE_H + 0.21),
             (s * (xe - 0.05), YB + 0.04 + blade_dy(xe - 0.05), BLADE_H + 0.21), 0.03, seg=6)
        tube(a, "Accent", (s * (xe - 0.05), YB + 0.04 + blade_dy(xe - 0.05), BLADE_H), (s * (xe - 0.05), YB + 0.04 + blade_dy(xe - 0.05), BLADE_H + 0.23), 0.022, seg=6)
        prof_e = [(y + blade_dy(xe) - 0.06, z) for y, z in prof] + [(YB + blade_dy(xe) - 0.40, prof[-1][1]), (YB + blade_dy(xe) - 0.40, 0.03)]
        side_prism(a, "Accent", prof_e, s * (xe - 0.02), s * xe)
        xm = BX + EXT / 2
        back = [(y - T + 0.005 + blade_dy(xm), z) for y, z in prof[1:-1]]
        prof_r = back + [(YB - 0.40 + blade_dy(xm), prof[-2][1]), (YB - 0.40 + blade_dy(xm), prof[1][1])]
        side_prism(a, "Accent", prof_r, s * xm - 0.03, s * xm + 0.03)
        with grp(a, "Rams"):         # lame 12 voies (L4) : verins d'inclinaison des ailes
            for z0, z1 in ((0.50, 0.40), (0.80, 0.75)):
                p0 = Vector((s * 0.62, 2.45, z0))
                p1 = Vector((s * (BX + 0.05), YB - 0.36 + blade_dy(BX + 0.05), z1))
                mid = p0.lerp(p1, 0.55)
                tube(a, "Iron", p0, mid, 0.05, seg=6)
                tube(a, "Steel", mid, p1, 0.025, seg=6)
    with grp(a, "Rams"):
        tube(a, "Iron", (0, 2.30, 0.98), (0, 2.62, 0.90), 0.055, seg=6)
        tube(a, "Steel", (0, 2.62, 0.90), (0, YB - 0.46, 0.80), 0.028, seg=6)
    finalize(a)
    return info(V.Cols(), {}, [
        f"Rallonges de lame boulonnées au bout des ailes (+{EXT:.2f} m de chaque côté, même angle de 28°) : lame de "
        f"{2 * (BX + EXT):.2f} m = {2 * (BX + EXT) / U:.1f} studs (base {2 * BX / U:.1f}). Moule et rambarde en `_Accent` : "
        "**recolorés avec la lame** (emplacement 3) si la pièce est rangée dans le Model de la dameuse.",
        "Groupe `Rams` (vérins de la « lame 12 voies », palier L4) : visible par défaut ; le code le cache aux paliers L1 à L3."])


# 5. Largeur L2 / L3 : ailes de fraise repliables (2 positions)
def wing(a, s):
    cy, cz = TILL_C
    xa, xb = WING_IN, WING_OUT
    ro, ri = 0.40, 0.36
    outer = [(cy + ro * math.cos(R(t)), cz + ro * math.sin(R(t))) for t in range(20, 171, 25)]
    inner = [(cy + ri * math.cos(R(t)), cz + ri * math.sin(R(t))) for t in range(170, 19, -25)]
    side_prism(a, "Primary", outer + inner, s * xa, s * xb)
    rr, ri2 = 0.43, 0.31
    prof = ([(cy + rr * math.cos(R(t)), cz + rr * math.sin(R(t))) for t in range(-10, 191, 20)] +
            [(cy + ri2 * math.cos(R(t)), cz + ri2 * math.sin(R(t))) for t in range(190, -11, -20)])
    side_prism(a, "Primary", prof, s * xb, s * (xb + 0.04))
    a.cyl("Iron", 0.19, xb - xa, (xa if s > 0 else -xb, cy, cz), rot=(0, R(90), 0), seg=10)
    side_prism(a, "Steel", star(cy, cz, 16, 0.26, 0.20), s * 2.32 - 0.012, s * 2.32 + 0.012)
    comb(a, "Rubber", s * (xa + xb) / 2, xb - xa - 0.02, 6, (cy - 0.40, cz + 0.06), (cy - 0.62, 0.015))
    a.cyl("Iron", 0.05, 0.50, (s * WING_IN, cy - 0.25, HINGE_Z), rot=(R(-90), 0, 0), seg=8)
    for dy in (-0.2, 0.2):
        a.box("Iron", (0.12, 0.06, 0.12), (s * (WING_IN + 0.04), cy + dy, HINGE_Z - 0.06))
    tube(a, "Iron", (s * 1.20, cy + 0.08, 0.82), (s * 1.62, cy + 0.08, 0.80), 0.045, seg=8)
    tube(a, "Steel", (s * 1.62, cy + 0.08, 0.80), (s * 2.00, cy + 0.08, 0.76), 0.022, seg=6)


def hinge_markers():
    cy, _ = TILL_C
    return {"Hinge_L": mk(-WING_IN, cy, HINGE_Z, (0, 1, 0)), "Hinge_R": mk(WING_IN, cy, HINGE_Z, (0, 1, 0))}


def b_tiller_wings(a):
    for s, g in ((-1, "WingL"), (1, "WingR")):
        with grp(a, g):
            wing(a, s)
    finalize(a)
    return info(V.Cols(), hinge_markers(), [
        f"Ailes de fraise (carter rouge `_Primary` recoloré avec la carrosserie, tambour, couronne de dents, peigne, "
        f"charnière, vérin de repli) : **modélisées dépliées** ; fraise de {2 * (WING_OUT + 0.04):.2f} m = "
        f"{2 * (WING_OUT + 0.04) / U:.1f} studs (base {2 * (HW + 0.04) / U:.1f}).",
        "Repliées (garage, palier L2) : tourner chaque pièce du groupe `WingL` de −90° et du groupe `WingR` de +90° autour de "
        "l'axe Z du repère `Hinge_L` / `Hinge_R` (formule dans la section « Pose sur la dameuse ») ; largeur repliée "
        f"≈ {2 * (WING_IN + HINGE_Z) / U:.1f} studs, l'aile monte à ≈ {(HINGE_Z + WING_OUT + 0.04 - WING_IN) / U:.1f} studs."],
        attrs={"FoldDegrees": "90"})


# 6. Largeur L3 / L4 : peigne de finition large, rouleau finisseur
def b_finisher(a):
    cy, cz = TILL_C
    top, bot = (cy - 0.45, cz + 0.06), (cy - 0.665, 0.02)
    with grp(a, "CombC"):
        comb(a, "Rubber", 0.0, 2 * HW + 0.02, 14, top, bot)
        for x in (-1.1, -0.37, 0.37, 1.1):
            tube(a, "Steel", (x, cy - 0.30, cz + 0.33), (x, top[0], top[1] + 0.03), 0.018, seg=6)
    for s, g in ((-1, "CombWingL"), (1, "CombWingR")):
        with grp(a, g):
            comb(a, "Rubber", s * (WING_IN + WING_OUT) / 2, WING_OUT - WING_IN, 6, top, bot)
    ry, rz, rr = cy - 0.72, 0.075, 0.075
    with grp(a, "RollerC"):
        a.cyl("Iron", rr, 2 * HW - 0.04, (-HW + 0.02, ry, rz), rot=(0, R(90), 0), seg=12)
        for x in (-HW + 0.06, HW - 0.06):
            a.beam("Iron", (x, top[0], top[1]), (x, ry, rz), 0.05, 0.05)
    for s, g in ((-1, "RollerWingL"), (1, "RollerWingR")):
        with grp(a, g):
            a.cyl("Iron", rr, WING_OUT - WING_IN - 0.04, ((WING_IN + 0.02) if s > 0 else -(WING_OUT - 0.02), ry, rz), rot=(0, R(90), 0), seg=12)
            for x in (WING_IN + 0.06, WING_OUT - 0.06):
                a.beam("Iron", (s * x, top[0], top[1]), (s * x, ry, rz), 0.05, 0.05)
    finalize(a)
    return info(V.Cols(), hinge_markers(), [
        "Peigne de finition large (palier L3) posé 4 cm derrière le peigne de la dameuse : partie centrale `CombC` (couvre le "
        "peigne d'origine) et parties latérales `CombWingL` / `CombWingR` qui suivent les ailes de fraise (même charnière "
        "`Hinge_L` / `Hinge_R`) ; ressorts d'acier vers le carter.",
        "Rouleau finisseur (palier L4) : `RollerC`, `RollerWingL`, `RollerWingR` ; visible par défaut, le code cache les "
        "groupes `Roller*` au palier L3. Le rouleau dépasse l'arrière de la dameuse de "
        f"{(-(cy - 0.72 - rr) - (GY - SHIFT)):.2f} m (garage : il reste ≈ {0.73 - (-(cy - 0.72 - rr) - (GY - SHIFT)) / U:.2f} stud jusqu'au mur)."],
        attrs={"FoldDegrees": "90"})


# 7. Confort C3 : cabine chauffee et radio
FOG_PANELS = []


def cab_glass_panels():
    out = [[(-CX + 0.06, CY1 + 0.01, ZG + 0.03), (CX - 0.06, CY1 + 0.01, ZG + 0.03), (XTOP - 0.06, CY1 + 0.10, ZR - 0.03),
            (-XTOP + 0.06, CY1 + 0.10, ZR - 0.03)],
           [(-0.75, CY0 - 0.01, 1.98), (0.75, CY0 - 0.01, 1.98), (0.70, CY0 - 0.01, 2.68), (-0.70, CY0 - 0.01, 2.68)]]
    for sx in (-1, 1):
        for ya, yb in ((CY0 + 0.10, 1.26), (1.34, CY1 - 0.02)):
            xa, xb = sx * (CX - 0.035), sx * (XTOP - 0.035)
            yb2 = yb + (0.10 if yb > CY1 - 0.05 else 0.0)
            out.append([(xa, ya, ZG + 0.03), (xa, yb, ZG + 0.03), (xb, yb2, ZR - 0.02), (xb, ya, ZR - 0.02)])
    return out


def b_cab_heated(a):
    centre = Vector((0, (CY0 + CY1) / 2, 2.1))
    with grp(a, "Fog"):
        for c in cab_glass_panels():
            cv = [Vector(p) for p in c]
            n = (cv[1] - cv[0]).cross(cv[3] - cv[0]).normalized()
            mid = sum(cv, Vector()) / 4
            if n.dot(centre - mid) < 0:
                n = -n
            ins = [cv[0].lerp(mid, 0.03), cv[1].lerp(mid, 0.03), cv[2].lerp(mid, 0.03), cv[3].lerp(mid, 0.03)]
            slab(a, "Fog", [tuple(p + n * 0.025) for p in ins], 0.004)
    with grp(a, "Radio"):
        a.box("Rubber", (0.50, 0.22, 0.12), (0, CY1 - 0.20, ZR - 0.08), bevel=0.01)
        a.box("Light", (0.22, 0.006, 0.045), (-0.06, CY1 - 0.313, ZR - 0.08))
        for x in (0.12, 0.19):
            a.cyl("Steel", 0.018, 0.02, (x, CY1 - 0.31, ZR - 0.08), rot=(R(90), 0, 0), seg=6)
        a.cyl("Iron", 0.035, 0.04, (0.75, CY0 + 0.15, ZR + 0.125), seg=8)
        a.cone("Steel", 0.010, 0.95, (0.75, CY0 + 0.15, ZR + 0.16), rot=(R(15), 0, 0), seg=5)
    with grp(a, "Voyant"):
        a.box("Light", (0.05, 0.04, 0.02), (0.40, CY1 - 0.08, ZG + 0.13))
    with grp(a, "Defrost"):
        y = CY0 - 0.026
        for k in range(6):
            z = 2.05 + k * 0.11
            hw = 0.68 - 0.07 * (z - 1.98) / 0.70
            a.box("Brass", (2 * hw, 0.008, 0.010), (0, y, z))
        for sx in (-1, 1):
            a.box("Brass", (0.03, 0.008, 0.62), (sx * 0.70, y, 2.33))
    a.box("Iron", (0.42, 0.08, 0.16), (0, CY0 + 0.10, 1.64), bevel=0.01)
    for k in range(4):
        a.box("Light", (0.34, 0.004, 0.012), (0, CY0 + 0.142, 1.59 + k * 0.03))
    finalize(a)
    mk_ = {"Radio": mk(0, CY1 - 0.31, ZR - 0.08, (0, -1, 0)), "Voyant": mk(0.40, CY1 - 0.08, ZG + 0.14, None),
           "Antenna": mk(0.75, CY0 + 0.15 - 0.25, ZR + 1.08, None)}
    return info(V.Cols(), mk_, [
        "Poste de radio au plafond (écran ambré `_Light`, 2 boutons) et antenne fouet sur le toit (arrière droit) : groupe `Radio`.",
        "Voyant de chauffage sur le pupitre : groupe `Voyant` (`_Light`, Neon ambre) ; aérotherme à grille lumineuse contre la "
        "paroi arrière.",
        "Vitres chauffantes : filaments de cuivre (`_Brass`) sur la vitre arrière, groupe `Defrost`.",
        "Buée : groupe `Fog` (6 voiles à l'intérieur des vitres, transparence 0,55), **caché par défaut** ; à la montée en "
        "cabine le code le montre puis l'efface en 3 à 5 s (« buée puis vitres claires », §2.4)."],
        hidden_groups=["Fog"], transp={"Fog": 0.55})


# 8. Confort C4 : cabine panoramique (toit vitre, barre de LED blanches)
def b_cab_panorama(a):
    zt = ZR + 0.14
    a.box("GlassDark", (1.10, 0.76, 0.02), (0, 1.37, zt + 0.012))
    for x in (-0.57, 0.0, 0.57):
        a.box("Iron", (0.04, 0.80, 0.03), (x, 1.37, zt + 0.015))
    for y in (0.97, 1.77):
        a.box("Iron", (1.18, 0.04, 0.03), (0, y, zt + 0.015))
    with grp(a, "Leds"):
        a.box("Iron", (1.10, 0.09, 0.08), (0, CY1 + 0.12, ZR + 0.33), bevel=0.01)
        a.box("LedWhite", (1.04, 0.012, 0.045), (0, CY1 + 0.171, ZR + 0.33))
        for x in (-0.45, 0.45):
            a.box("Iron", (0.04, 0.04, 0.20), (x, CY1 + 0.12, ZR + 0.20))
        for x in (-0.55, 0.55):
            a.box("Iron", (0.16, 0.07, 0.09), (x, CY0 - 0.06, ZR + 0.08))
            a.box("LedWhite", (0.13, 0.010, 0.06), (x, CY0 - 0.098, ZR + 0.08))
    finalize(a)
    mk_ = {"LedBar": mk(0, CY1 + 0.18, ZR + 0.33, (0, 1, 0)), "RearLeds": mk(0, CY0 - 0.11, ZR + 0.08, (0, -1, 0))}
    return info(V.Cols(), mk_, [
        "Toit vitré (vitrage fumé `_GlassDark` dans un cadre de fer à 3 montants) posé sur le toit rouge, entre les 2 gyrophares "
        "de la dameuse et devant la place réservée au gyrophare PIS-03.",
        "Barre de LED blanches (`_LedWhite`, Neon) au-dessus des phares de travail, 2 feux de travail arrière : groupe `Leds`. "
        "Aucune lumière dans le modèle (décision QA M2) : SpotLight éventuelle du client sur `LedBar` / `RearLeds`.",
        "C'est le **palier visuel** de la dameuse (§2.4)."])


# 9. Texture de stries `groom_tracks` en 4 largeurs (bandes de 16 studs a mettre bout a bout)
def b_tracks(W):
    def f(a):
        L = 16.0
        a.box("Groom", (W - 1.1, L, 0.06), (0, 0, 0.03))
        for s in (-1, 1):
            a.cyl("SnowShade", 0.55, L, (s * (W / 2 - 0.55), -L / 2, 0.0), rot=(R(-90), 0, 0), seg=10, scale=(1.0, 0.42, 1.0))
        return info(V.Cols(), {}, [
            f"Bande damée de {W:g} studs de large (stries {W - 1.1:.1f} + 2 bourrelets de neige) sur 16 studs de long, à poser "
            "bout à bout derrière la dameuse ; 2 images de stries exactement sur la longueur (raccord invisible). "
            "Collision : aucune (effet au sol).",
            "Palier → bande : L1 16, L2 19, L3 22, L4 25 studs (§2.2). Sur la pente, le code aligne la bande sur la normale du relief."])
    return f


# =========================================================================================================
# Texture procedurale des stries (aucune IA, aucune image externe) : velours de neige damee, raccordable dans les 2 sens
def make_groom_texture():
    n = 1024
    rng = np.random.default_rng(1985)
    u = np.arange(n) / n
    ridges = 32                                     # 32 stries par image = une strie tous les 7 cm
    amp = 1.0 + 0.18 * np.sin(2 * np.pi * (u * 3 + 0.2)) + 0.10 * np.sin(2 * np.pi * u * 7)
    phase = (u * ridges) % 1.0
    prof = np.abs(np.sin(np.pi * phase)) ** 0.7 * amp   # crete arrondie, creux plus marques
    h = np.tile(prof[None, :], (n, 1))

    def periodic_noise(scale_px, strength):
        noise = rng.standard_normal((n, n))
        F = np.fft.fft2(noise)
        fy = np.fft.fftfreq(n)[:, None]
        fx = np.fft.fftfreq(n)[None, :]
        g = np.exp(-((fx ** 2 + fy ** 2) * (scale_px ** 2) * 2.0))
        out = np.real(np.fft.ifft2(F * g))
        return out / max(np.abs(out).max(), 1e-6) * strength

    h = h + periodic_noise(40.0, 0.25) + periodic_noise(4.0, 0.06)
    # petits arrachements le long des cretes (grain de la neige)
    h = h + periodic_noise(1.5, 0.03)
    h = (h - h.min()) / (h.max() - h.min())
    k = 3.5                                          # intensite du relief dans la normale
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * k
    nrm = np.stack([-dx, -dy, np.ones_like(h)], axis=-1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    nor = nrm * 0.5 + 0.5                             # convention OpenGL (vert = +V vers le haut)
    lo, hi = np.array([0xC9, 0xD6, 0xEA]) / 255.0, np.array([0xF4, 0xF7, 0xFB]) / 255.0
    t = np.clip(h * 1.15 - 0.05, 0, 1)[..., None]
    col = lo * (1 - t) + hi * t
    col = col + periodic_noise(1.0, 0.025)[..., None]
    rough = 0.82 - 0.14 * np.clip(h - 0.55, 0, 1) + periodic_noise(3.0, 0.04)
    files = {}
    for name, arr in (("diff", col), ("nor_gl", nor), ("rough", np.repeat(rough[..., None], 3, axis=2))):
        px = np.ones((n, n, 4), np.float32)
        px[..., :3] = np.clip(arr, 0, 1)
        p = os.path.join(TEXDIR, f"groom_tracks_{name}_1k_met.png")
        os.makedirs(TEXDIR, exist_ok=True)
        im = bpy.data.images.new(os.path.basename(p), n, n, alpha=False)
        im.colorspace_settings.name = "Non-Color"
        im.pixels[:] = px.ravel()
        im.filepath_raw = p
        im.file_format = "PNG"
        im.save()
        bpy.data.images.remove(im)
        files[name] = os.path.relpath(p, root).replace("\\", "/")
    print("GROOM_TEX " + json.dumps(files), flush=True)
    return files


# =========================================================================================================
SPECS = [
    dict(name="MET_GroomerKit_TrackCleats", builder=b_cleats, folder="Vehicles", budget=1500, file="track_cleats"),
    dict(name="MET_GroomerKit_TillerFast", builder=b_tiller_fast, folder="Vehicles", budget=1500, file="tiller_fast"),
    dict(name="MET_GroomerKit_V8Exhaust", builder=b_v8, folder="Vehicles", budget=1500, file="v8_exhaust"),
    dict(name="MET_GroomerKit_BladeWide", builder=b_blade_wide, folder="Vehicles", budget=1500, file="blade_wide"),
    dict(name="MET_GroomerKit_TillerWings", builder=b_tiller_wings, folder="Vehicles", budget=1500, file="tiller_wings"),
    dict(name="MET_GroomerKit_FinisherWide", builder=b_finisher, folder="Vehicles", budget=1500, file="finisher_wide"),
    dict(name="MET_GroomerKit_CabHeated", builder=b_cab_heated, folder="Vehicles", budget=1500, file="cab_heated"),
    dict(name="MET_GroomerKit_CabPanorama", builder=b_cab_panorama, folder="Vehicles", budget=1500, file="cab_panorama"),
] + [dict(name=f"MET_GroomerKit_Tracks_W{w}", builder=b_tracks(w), folder="Vehicles", budget=300, file=f"tracks_w{w}")
     for w in (16, 19, 22, 25)]

# Zones reservees aux objets de l'arbre (repere recentre, metres) : position du pivot et lacet (Blender)
MOUNTS = {
    "MET_Tree_GroomerWinch": dict(fbx=WINCH_FBX, loc=(0.0, -1.70, ZD1 + 0.24), rz=0.0,
                                  doc="PIS-11 : treuil soudé sur le plateau arrière, potence vers l'avant (au-dessus du moteur)"),
    "MET_Tree_Beacon": dict(fbx=BEACON_FBX, loc=(0.0, CY0 + 0.20, ZR + 0.14), rz=0.0,
                            doc="PIS-03 : gyrophare au milieu de l'arrière du toit (entre l'antenne et le toit vitré)"),
}
for _m in MOUNTS.values():
    _m["loc"] = (_m["loc"][0], _m["loc"][1] + SHIFT, _m["loc"][2])


def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def preview_mat(o):
    k = o.name.rsplit("_", 1)[-1].split(".")[0]
    if k == "Groom":
        return groom_material()
    if k == "Fog":
        return V.simple_mat("M_Fog_preview", "E8EEF3", 0.6, alpha=0.45)
    if k == "GlassDark":
        return V.simple_mat("M_GlassDark_preview", "2B3A4F", 0.05, alpha=0.6)
    if k in ("LedWhite", "Light"):
        return V.simple_mat(f"M_{k}_glow", K.PALETTE[k][0], 0.3, emit=3.0)
    if k == "Chrome":
        m = V.simple_mat("M_Chrome_preview", "D5D9DE", 0.12)
        next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 1.0
        return m
    if k in K.PALETTE:
        return K.material(k)
    return None


_GM = {}


def groom_material():
    if "m" in _GM:
        return _GM["m"]
    m = bpy.data.materials.new("M_Groom_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def img(kind, color):
        im = bpy.data.images.load(os.path.join(TEXDIR, f"groom_tracks_{kind}_1k_met.png"), check_existing=True)
        if not color:
            im.colorspace_settings.name = "Non-Color"
        nd = nt.nodes.new("ShaderNodeTexImage")
        nd.image = im
        return nd
    nt.links.new(img("diff", True).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(img("rough", False).outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(img("nor_gl", False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    _GM["m"] = m
    return m


def set_mats(objs):
    for o in objs:
        m = preview_mat(o)
        if m and o.data.materials:
            o.data.materials[0] = m
        elif m:
            o.data.materials.append(m)


def bbox_of(objs):
    mn, mx = K.world_bbox(objs)
    return mn, mx


def islands(o):
    """Boites des ilots connexes d'un objet (metres, monde)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, mn, mx = [v], Vector((1e9,) * 3), Vector((-1e9,) * 3)
        seen.add(v.index)
        while stack:
            w = stack.pop()
            co = o.matrix_world @ w.co
            for i in range(3):
                mn[i] = min(mn[i], co[i]); mx[i] = max(mx[i], co[i])
            for e in w.link_edges:
                u = e.other_vert(w)
                if u.index not in seen:
                    seen.add(u.index)
                    stack.append(u)
        out.append((mn, mx))
    bm.free()
    return out


def overlap(a, b, tol=0.005):
    (amn, amx), (bmn, bmx) = a, b
    return all(amn[i] < bmx[i] - tol and bmn[i] < amx[i] - tol for i in range(3))


def fold(objs, folded=True):
    """Rotation des groupes d'aile autour des charnieres (Blender : axe Y). Applique a la geometrie (copie de rendu)."""
    cy = TILL_C[0] + SHIFT
    for o in objs:
        for side, ang in (("WingL", R(90)), ("WingR", R(-90))):
            if side in o.name:
                hx = -WING_IN if side == "WingL" else WING_IN
                m = (Matrix.Translation((hx, cy, HINGE_Z)) @ Matrix.Rotation(ang if folded else -ang, 4, "Y")
                     @ Matrix.Translation((-hx, -cy, -HINGE_Z)))
                o.data.transform(m)


COMPAT = {}


def render(sc, built, mdir):
    groomer = import_fbx(GROOMER_FBX)
    set_mats(groomer)
    kit = {b["spec"]["name"]: b["objs"] for b in built}
    for objs in kit.values():
        set_mats(objs)
    mounts = {}
    for nm, m in MOUNTS.items():
        objs = import_fbx(m["fbx"])
        for o in objs:
            o.data.transform(Matrix.Translation(m["loc"]) @ Matrix.Rotation(m["rz"], 4, "Z"))
        set_mats(objs)
        mounts[nm] = objs
    # --- controle d'intersection : objets de l'arbre contre chaque piece du kit (hors ancres)
    for nm, mo in mounts.items():
        mb = bbox_of(mo)
        hits = []
        for kn, objs in kit.items():
            if "Tracks" in kn:
                continue
            for o in objs:
                if o.name.endswith("_Anchor"):
                    continue
                if any(overlap(mb, ib) for ib in islands(o)):
                    hits.append(o.name)
        COMPAT[nm] = hits
        print(f"COMPAT {nm} bbox_m=({mb[0].x:.2f},{mb[0].y:.2f},{mb[0].z:.2f})..({mb[1].x:.2f},{mb[1].y:.2f},{mb[1].z:.2f}) "
              f"intersections={hits}", flush=True)
    for o in groomer + [o for v in kit.values() for o in v] + [o for v in mounts.values() for o in v]:
        if o.name.endswith("_Anchor"):
            o.hide_render = True
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    allkit = [o for v in kit.values() for o in v]
    allmount = [o for v in mounts.values() for o in v]
    gmn, gmx = bbox_of(groomer)
    gmn, gmx = gmn / U, gmx / U
    FRONT, REAR, SIDE, TOP = (0.95, 1.25, 0.6), (0.85, -1.3, 0.7), (1.2, -0.5, 0.35), (0.6, 1.0, 1.25)
    tiles = []

    def show(vis):
        for o in groomer + allkit + allmount:
            o.hide_render = (o not in vis) or o.name.endswith("_Anchor")

    def shoot(tag, vis, view, fmn=None, fmx=None, person_at=None):
        show(vis)
        fmn = fmn or (gmn.x - 2.5, gmn.y - 1.5, 0.0)
        fmx = fmx or (gmx.x + 2.5, gmx.y + 1.5, gmx.z + 1.0)
        px = person_at or (gmx.x + 2.5, (gmn.y + gmx.y) / 2)
        for o in ref:
            o.location = (px[0] * U, px[1] * U, 0)
        p = V.render_views(root, sc, fmn, fmx, [("v", view, 50)], os.path.join(mdir, f"kit_tmp_{tag}"), res=(560, 400),
                           samples=24, zoom=1.15)
        tiles.append(p[0])

    shoot("base", groomer, FRONT)
    views = {"TrackCleats": SIDE, "TillerFast": REAR, "V8Exhaust": (1.0, -0.9, 1.0), "BladeWide": FRONT,
             "TillerWings": REAR, "FinisherWide": REAR, "CabHeated": TOP, "CabPanorama": TOP}
    for name, objs in kit.items():
        if "Tracks" in name:
            continue
        short = name.split("_")[-1]
        shoot(short, groomer + objs, views.get(short, FRONT))
    hidden_default = [o for o in allkit if "_Spray_" in o.name or "_Fog_" in o.name]
    full = groomer + [o for o in allkit if "Tracks" not in o.name and o not in hidden_default] + allmount
    shoot("assembly", full, (0.9, -1.1, 0.9))
    folded = [o for o in full if "Wing" in o.name]
    fold(folded, True)
    shoot("folded", full, (0.9, -1.4, 0.55))
    fold(folded, False)
    # bandes damees cote a cote
    strips = [o for o in allkit if "Tracks" in o.name]
    xoff = 0.0
    for w in (16, 19, 22, 25):
        objs = kit[f"MET_GroomerKit_Tracks_W{w}"]
        for o in objs:
            o.location = ((xoff + w / 2) * U, 0, 0)
        xoff += w + 2
    for o in groomer:
        o.location = (-(gmx.x + 3.0) * U, 0, 0)
    shoot("tracks", groomer + strips, (0.15, -0.75, 1.2), fmn=(-(2 * gmx.x + 4.0), -10.0, 0.0), fmx=(xoff - 2.0, 10.0, 4.0),
          person_at=(-2.0, -10.0))
    for o in groomer:
        o.location = (0, 0, 0)
    for o in strips:
        o.location = (0, 0, 0)
    imgs = [_load(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    cols_n, gap = 4, 6
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    canvas[..., 3] = 1.0
    out = os.path.join(mdir, "groomer_kit_sheet.png")
    img = bpy.data.images.new("groomer_kit_sheet", Wc, Hc, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    for p in tiles:
        try:
            os.remove(p)
        except OSError:
            pass
    for o in groomer + allmount + ref:
        bpy.data.objects.remove(o, do_unlink=True)
    for o in allkit:
        o.hide_render = o.name.endswith("_Anchor")
    print(f"SHEET {out} {Wc}x{Hc} ordre : base, " + ", ".join(n.split('_')[-1] for n in kit if 'Tracks' not in n)
          + ", assemblage + treuil + gyrophare, ailes repliees, bandes 16/19/22/25", flush=True)
    return ["assets/models/groomer_kit/groomer_kit_sheet.png"]


def _load(p):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def patch_finish(path):
    with open(path, encoding="utf-8") as f:
        s = f.read()
    old = next(l for l in s.split("\n") if l.startswith("\tGroom = { \"rbxassetid://"))
    s = s.replace(old, "\tGroom = { \"\", \"\", \"\" }, -- groom_tracks (couleur, normale OpenGL, rugosité), 1 image = "
                       f"{TRACK_TILE} m : coller ici les 3 IDs après l'envoi des images")
    s = s.replace("\t\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
                  "\t\t\tif ids and ids[1] == \"\" then\n"
                  "\t\t\t\twarn(`[MET] {part.Name} : images de la clé {key} pas encore envoyées (IDs vides dans MAPS)`)\n"
                  "\t\t\telseif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)


# =========================================================================================================
tex_files = make_groom_texture()
FICHE = dict(intro=[], sections=[], limits=[])
models = V.run_pipeline(root, SCRIPT, "groomer_kit", "Dameuse améliorable : pièces du kit et bandes damées", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="kit de la dameuse",
                        category="groomer_kit", fiche_prefix="import", finish_prefix="finish")
finish_path = os.path.join(root, "tools", "blender", "finish_groomer_kit_studio.luau")
patch_finish(finish_path)

by = {m["name"]: m for m in models}
kit_tris = {m["name"]: m["rr"]["triangles"] for m in models if "Tracks" not in m["name"]}
anchor_tris = 16
full = GROOMER_TRIS + sum(kit_tris.values()) - anchor_tris * len(kit_tris)
print(f"BUDGET groomer={GROOMER_TRIS} kit={sum(kit_tris.values())} (dont ancres {anchor_tris * len(kit_tris)}) "
      f"dameuse_complete={full} plafond=12000 ok={full <= 12000}", flush=True)
with open(os.path.join(root, "assets", "models", "groomer_kit", "groomer_kit_summary.json"), "w", encoding="utf-8") as f:
    json.dump(dict(date=V.TODAY, shift_y_m=round(SHIFT, 4), groomer_tris=GROOMER_TRIS, kit_tris=kit_tris, full=full,
                   compat=COMPAT, texture=tex_files, models={m["name"]: dict(size_studio=m["rr"]["size_studio"],
                   tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), fbx=m["fbx"]) for m in models}),
              f, indent=1, ensure_ascii=False)

# --- fiche reecrite avec le contrat de pose, les paliers, la compatibilite et le budget ---------------------------
def fv(v, n=2):
    return V.frv(v, n)


secs = []
L = ["Chaque pièce est un Model séparé **dans le repère de la dameuse** : son pivot (centre de la boîte, au sol, forcé par les "
     "2 tétraèdres `_Anchor`) coïncide avec celui de `MET_Vehicle_Groomer_A`.",
     "",
     "```lua",
     "local piece = MET_Assets.Vehicles.MET_GroomerKit_BladeWide:Clone()",
     "piece:PivotTo(groomer:GetPivot())     -- aucune autre valeur à régler",
     "piece.Parent = groomer                  -- recoloration : ApplyColors trouve _Primary / _Accent dans les descendants",
     "-- souder (WeldConstraint vers la racine de la dameuse) si la dameuse roule avec des pièces non ancrées",
     "```",
     "",
     "- Pièces : aucune collision (MeshParts `CanCollide = false`, aucune Part dans `Colliders`). La dameuse garée garde ses "
     "propres collisions.",
     "- **Ailes repliables** (`TillerWings`, et les groupes `CombWing*` / `RollerWing*` de `FinisherWide`) : modélisées "
     "dépliées. Pour les replier, chaque MeshPart dont le nom contient `WingL` tourne de −90° (`WingR` : +90°) autour de "
     "l'axe Z du repère `Hinge_L` (`Hinge_R`), orienté comme le pivot :",
     "",
     "```lua",
     "local h = markers.Hinge_R.WorldCFrame          -- Hinge_L pour WingL, avec math.rad(-90)",
     "part.CFrame = h * CFrame.Angles(0, 0, math.rad(90)) * h:Inverse() * part.CFrame",
     "```",
     "",
     f"- Repères des charnières (repère du pivot, studs) : `Hinge_L` {fv(V.rb(P(-WING_IN, TILL_C[0], HINGE_Z)))}, `Hinge_R` "
     f"{fv(V.rb(P(WING_IN, TILL_C[0], HINGE_Z)))}.",
     "- Groupes cachés par défaut par la finition : `Spray` (gerbe), `Fog` (buée). Groupes visibles par défaut que le code "
     "cache selon le palier : `Rams` (lame 12 voies, L4), `RollerC` / `RollerWing*` (rouleau, L4).",
     f"- Recentrage de la dameuse mesuré sur son FBX : décalage Y = {SHIFT:.3f} m (contrôle : boîte de la dameuse centrée à "
     f"{(GBOX[0].y + GBOX[1].y) / 2:.4f} m)."]
secs.append(("Pose sur la dameuse (contrat pour le Lead)", L))
L = ["| Axe | Palier | Pièce(s) visibles | Groupes à cacher |", "|---|---|---|---|",
     "| Vitesse | V1 | `TrackCleats` | — |",
     "| Vitesse | V2 | + `TillerFast` | `Spray` hors damage |",
     "| Vitesse | V3 | + `V8Exhaust` | — |",
     "| Largeur | L1 (16 studs) | `BladeWide` | `Rams` |",
     "| Largeur | L2 (19) | + `TillerWings` **repliées** | `Rams` |",
     "| Largeur | L3 (22) | + ailes dépliées en damage, `FinisherWide` | `Rams`, `RollerC`, `RollerWing*` |",
     "| Largeur | L4 (25) | tout | — |",
     "| Confort | C3 | `CabHeated` | `Fog` (montré puis effacé à la montée en cabine) |",
     "| Confort | C4 | + `CabPanorama` | — |",
     "",
     "Bandes de stries derrière la dameuse : L0 garde l'effet actuel ; `Tracks_W16` (L1), `W19` (L2), `W22` (L3), `W25` (L4). "
     "Largeur hors tout de la machine : lame 16,0 studs, "
     f"fraise dépliée {2 * (WING_OUT + 0.04) / U:.1f}, repliée ≈ {2 * (WING_IN + HINGE_Z) / U:.1f} studs : la bande de L4 "
     "(25) est plus large que la machine (choix de la spec, à signaler)."]
secs.append(("Paliers → pièces (DAMEUSE_AMELIORABLE §2)", L))
L = ["Zones réservées aux objets déjà livrés (repère du pivot de la dameuse, Roblox, studs) ; intersection des boîtes contrôlée "
     "par le script (sortie `COMPAT`) :", "",
     "| Objet de l'arbre | Pivot à poser (x ; y ; z) | Orientation | Intersections avec le kit |", "|---|---|---|---|"]
for nm, m in MOUNTS.items():
    pos = V.rb((m["loc"][0] / U, m["loc"][1] / U, m["loc"][2] / U))
    hits = COMPAT.get(nm)
    L.append(f"| `{nm}` ({m['doc']}) | {fv(pos)} | identité (avant −Z) | "
             f"{'aucune' if hits == [] else ('non contrôlé (--no-render)' if hits is None else ', '.join(hits))} |")
L += ["| fumée PIS-07 (`MET_Tree_EngineHeater` reste au garage) | repères `Smoke_1` / `Smoke_2` de `V8Exhaust` | regard vers le "
      "haut | — |", "",
      "Le treuil occupe le plateau arrière (aucune pièce du kit n'y va) ; le gyrophare PIS-03 se pose au milieu de l'arrière du "
      "toit, entre l'antenne de `CabHeated` (arrière droit) et le toit vitré de `CabPanorama` (qui commence 0,08 m devant)."]
secs.append(("Compatibilité avec l'arbre (PIS-03, PIS-07, PIS-11)", L))
L = [f"Texture procédurale créée par le script (aucune image externe, aucune IA) : `{tex_files['diff']}`, `{tex_files['nor_gl']}`, "
     f"`{tex_files['rough']}` (1024 px, RVB 8 bits, normale OpenGL, raccordable dans les 2 sens). 1 image = {TRACK_TILE} m = "
     f"{TRACK_TILE / U:.0f} studs, 32 stries par image (une tous les 7 cm).",
     "SurfaceAppearance sur les pièces `_Groom` des 4 bandes : **3 envois d'images** puis coller les IDs dans `MAPS.Groom` du "
     "script de finition (laissé vide : la finition avertit au lieu de poser une image absente).",
     "Si le code préfère une `Texture` sur une Part (sans normale) : `ColorMap` seule, `StudsPerTileU = StudsPerTileV = 8`."]
secs.append(("Texture `groom_tracks`", L))
L = ["| Pièce | Triangles (FBX relu, ancres comprises) | Budget |", "|---|---|---|"]
for n_, t in kit_tris.items():
    L.append(f"| `{n_}` | {t} | 1500 |")
L += ["", f"Dameuse complète (base {GROOMER_TRIS} + 8 pièces, sans les ancres) : **{full} triangles** pour un plafond de 12 000 "
      f"({'OK' if full <= 12000 else 'DÉPASSÉ'}). Bandes damées : "
      + ", ".join(str(by[f'MET_GroomerKit_Tracks_W{w}']['rr']['triangles']) for w in (16, 19, 22, 25)) + " triangles."]
secs.append(("Budget", L))
d = dict(title="Dameuse améliorable : pièces du kit et bandes damées", script=SCRIPT,
         blend="assets/blender/groomer_kit/groomer_kit.blend", models=models,
         renders=["assets/models/groomer_kit/groomer_kit_sheet.png"] if DO_RENDER else [],
         finish="finish_groomer_kit_studio.luau",
         intro=["Commande du Studio Director (2026-12-09, DEC-085) : `docs/design/DAMEUSE_AMELIORABLE.md` §10, couloir C : 8 pièces "
                "ajoutées sur la dameuse existante `MET_Vehicle_Groomer_A` (kit DEC-084, aucun nouveau véhicule, rouge #C8282E seule "
                "couleur vive) et la texture de stries `groom_tracks` en 4 largeurs (16, 19, 22, 25 studs).", "",
                "Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien n'est "
                "vérifié en jeu. La dameuse elle-même n'est ni modifiée ni ré-envoyée."],
         sections=secs,
         limits=["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
                 "Les ailes et la gerbe sont des pièces rigides : le repli est une rotation faite par le code (formule ci-dessus) ; "
                 "la gerbe en maillage est un repli, des particules du code sur `Spray_*` rendront mieux.",
                 "La bande L4 (25 studs) est plus large que la machine (22 studs ailes dépliées) : garder, ou plafonner la bande à 22 "
                 "(décision game design).",
                 "Pièces sans collision : si le créateur veut que la lame élargie bloque l'avatar au garage, ajouter une Part (le garage "
                 "de 20 studs laisse 2 studs de chaque côté de la lame de 16).",
                 "Les `_Primary` / `_Accent` du kit ne suivent la couleur choisie que s'ils sont rangés dans le Model de la dameuse "
                 "(ApplyColors parcourt ses descendants : à confirmer par le Lead)."])
V.write_fiche(os.path.join(root, "docs", "reports", f"import-groomer-kit-{V.TODAY}.md"), d)
print("GROOMER_KIT_DONE", flush=True)
