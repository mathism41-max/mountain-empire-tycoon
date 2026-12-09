# model_kit_street.py : KIT DE LA RUE DU VILLAGE (lot F de l'agent Art permanent, DEC-084, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_street.py -- <racine> [--no-render]
# Produit : assets/blender/kit_street/kit_street.blend, assets/models/kit_street/<piece>.fbx (+ _parts.json), planches
#   kit_street_sheet.png (objets etiquetes, avatar de 5 studs) et kit_street_rue.png (rue composee : dalles, lampadaires,
#   bacs, banc, muret, escalier, pont sur le torrent, maison du kit n° 1), tools/blender/finish_kit_street_studio.luau,
#   docs/reports/import-kit-street-<date>.md, assets/models/kit_street/kit_summary.json
#
# Commande : lot F de docs/reports/art-inventaire-planches-2026-12-09.md (agrandir le village, DEC-084) :
#  - planche 17 : 3 lampadaires (classique, double lanterne, alpin a potence) ;
#  - planche 18 : bac a fleurs (long et carre), banc a joues de fonte, poubelle en douelles ;
#  - planche 51 : dalles de chemin (droite, pavee, virage, croisement), bordure de neige, muret, escalier de pierre
#    de 5 marches, lampadaire bas ;
#  - planche 82 : pont de pierre a lanternes et torrent gele ;
#  - planche 81 : boite aux lettres, bucher ouvert (bois empile, billot).
# Aucun texte, logo ni marque (DEC-050) : bannieres, plaque du bac et numero de la boite aux lettres VIERGES
# (SurfaceGui pose par le jeu, reperes `Sign`). Planches : le nom de station et le logo sont remplaces par du vierge.
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant = +Y Blender = -Z Roblox. Dalles de chemin : 8 studs de
# large, module de 8 ; murets et bordures : pivot au milieu, points `Snap_L` / `Snap_R` comme les clotures du kit n° 1.
import bpy, sys, os, math, json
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
CAT = "kit_street"
PFX = "MET_KitStreet_"
EPS = 0.004

KEYS = {
    "EndGrain": ("C99A62", "Wood", 0.85, 0.0, False, "bois coupe : bouts des buches, dessus du billot (planche 81)"),
    "Berry": ("9E1F27", "SmoothPlastic", 0.40, 0.0, False, "baies rouges du houx des bacs a fleurs (planche 18)"),
}
S.register_keys(KEYS)
PI = math.pi


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


def smooth(a, key, verts):
    """Lisse les faces d'une piece deja creee (prismes : neige arrondie)."""
    k = key if not a.group else f"{a.group}_{key}"
    return a._piece(a.bms[k], verts, True, 0)


def spiral_xz(a, key, c, r0, r1, a0, turns, w=0.1, seg=10, y=0.0):
    """Volute de fer forge dans le plan XZ (y fixe) : spirale de r0 a r1 a partir de l'angle a0 (radians)."""
    pts = []
    for i in range(seg + 1):
        t = i / seg
        ang = a0 + t * turns * 2 * PI
        r = r0 + (r1 - r0) * t
        pts.append(Vector((c[0] + r * math.cos(ang), y, c[1] + r * math.sin(ang))))
    for i in range(seg):
        a.beam(key, tuple(pts[i]), tuple(pts[i + 1]), w, w)
    return pts


def lantern_hex(a, base, s=1.0, hang=False):
    """Lanterne hexagonale evasee (planches 17, 51, 82) : socle ou pointe pendante, vitres `Light` (Neon), 6 montants,
    chapeau de fer coiffe de neige, bouton. base = centre du dessous. Renvoie (centre de la lumiere, z du sommet)."""
    x, y, z = base
    if hang:
        a.cone("Iron", 0.2 * s, 0.3 * s, (x, y, z + 0.3 * s), rot=(R(180), 0, 0), seg=6)
        z0 = z + 0.3 * s
    else:
        a.cyl("Iron", 0.28 * s, 0.3 * s, (x, y, z), r2=0.4 * s, seg=6)
        z0 = z + 0.3 * s
    a.cyl("Iron", 0.46 * s, 0.12 * s, (x, y, z0), seg=6)
    zb = z0 + 0.12 * s
    hb = 1.0 * s
    a.cyl("Light", 0.36 * s, hb, (x, y, zb), r2=0.5 * s, seg=6)
    for i in range(6):
        t = 2 * PI * i / 6
        p0 = (x + 0.39 * s * math.cos(t), y + 0.39 * s * math.sin(t), zb)
        p1 = (x + 0.54 * s * math.cos(t), y + 0.54 * s * math.sin(t), zb + hb)
        a.beam("Iron", p0, p1, 0.07 * s, 0.07 * s)
    zt = zb + hb
    a.cyl("Iron", 0.62 * s, 0.1 * s, (x, y, zt), seg=6)
    a.cone("Iron", 0.76 * s, 0.6 * s, (x, y, zt + 0.1 * s), seg=6)
    a.cone("Snow", 0.6 * s, 0.32 * s, (x, y, zt + 0.28 * s), seg=6, rtop=0.12 * s)
    a.uvsphere("Iron", 0.11 * s, (x, y, zt + 0.72 * s), seg=6, rings=4)
    a.cone("Iron", 0.05 * s, 0.3 * s, (x, y, zt + 0.8 * s), seg=4)
    return (x, y, zb + hb / 2), zt + 1.1 * s


def stone_base(a, w, h, cap=True, snow=True):
    """Socle de pierre texturee (planche 17) : couvertine et neige facultatives. Renvoie le dessus."""
    a.bx("Stone", (-w / 2, -w / 2, 0), (w / 2, w / 2, h), bevel=0.06)
    z = h
    if cap:
        a.bx("Concrete", (-w / 2 - 0.12, -w / 2 - 0.12, h), (w / 2 + 0.12, w / 2 + 0.12, h + 0.25), bevel=0.04)
        z = h + 0.25
    if snow:
        a.bx("Snow", (-w / 2 - 0.05, -w / 2 - 0.05, z), (w / 2 + 0.05, w / 2 + 0.05, z + 0.18), bevel=0.07, smooth=True)
    return z


def banner(a, x0, x1, z0, z1, rod_z, post_x=0.3):
    """Banniere VIERGE sur bras de fer (groupe `Sign`, toile `Fabric`). Renvoie les reperes Sign / Sign_Back."""
    a.beam("Iron", (post_x, 0, rod_z), (x1 + 0.25, 0, rod_z), 0.1, 0.1)
    a.uvsphere("Iron", 0.12, (x1 + 0.3, 0, rod_z), seg=6, rings=4)
    a.beam("Iron", (post_x, 0, rod_z - 0.9), (post_x + 0.8, 0, rod_z - 0.05), 0.07, 0.07)
    for xx in (x0 + 0.15, x1 - 0.15):
        a.beam("Iron", (xx, 0, rod_z), (xx, 0, z1), 0.05, 0.05)
    g = a.group
    a.group = "Sign"
    a.bx("Fabric", (x0, -0.04, z0), (x1, 0.04, z1))
    a.group = g
    a.bx("Iron", (x0, -0.06, z0 - 0.12), (x1, 0.06, z0))
    c = ((x0 + x1) / 2, (z0 + z1) / 2)
    return {"Sign": ((c[0], 0.05, c[1]), (0, 1, 0)), "Sign_Back": ((c[0], -0.05, c[1]), (0, -1, 0))}


# =========================================================================================================
# 1-4. LAMPADAIRES (planche 17 : 3 modeles ; planche 51 : lampadaire bas)
def b_lamp_classic(a):
    zt = stone_base(a, 2.2, 1.5)
    a.bx("Iron", (-0.62, -0.62, zt), (0.62, 0.62, zt + 1.5), bevel=0.06)
    a.bx("Iron", (-0.72, -0.72, zt), (0.72, 0.72, zt + 0.25), bevel=0.04)
    a.cyl("Iron", 0.55, 0.9, (0, 0, zt + 1.5), r2=0.3, seg=8)
    a.cyl("Iron", 0.26, 5.4, (0, 0, zt + 2.4), r2=0.19, seg=8)
    for z, r in ((zt + 2.5, 0.34), (zt + 4.4, 0.3), (zt + 7.6, 0.28)):
        a.cyl("Iron", r, 0.22, (0, 0, z), seg=8)
    a.cyl("Iron", 0.22, 0.5, (0, 0, zt + 7.8), r2=0.4, seg=8)
    light, top = lantern_hex(a, (0, 0, zt + 8.3), s=1.12)
    m = banner(a, 0.6, 2.3, 4.4, 7.85, 8.2)
    m["Light"] = (light, None)
    return dict(cols=cols(((-1.1, -1.1, 0), (1.1, 1.1, zt)), ((-0.6, -0.6, zt), (0.6, 0.6, zt + 7.8))), markers=m,
                groups_doc=["Lampadaire classique (planche 17, modèle 1, 3,5 m) : socle de pierre texturée enneigé, pied de "
                            "fonte, fût mouluré, lanterne hexagonale évasée (`_Light` Neon, repère `Light`), bannière VIERGE "
                            "`_Sign_Fabric` sur bras (repères `Sign`, `Sign_Back` : emblème posé par le jeu, DEC-050)."])


def b_lamp_double(a):
    zt = stone_base(a, 2.6, 2.2)
    a.bx("Iron", (-0.7, -0.7, zt), (0.7, 0.7, zt + 1.3), bevel=0.06)
    a.cyl("Iron", 0.6, 1.4, (0, 0, zt + 1.3), r2=0.3, seg=8)
    a.cyl("Iron", 0.3, 0.3, (0, 0, zt + 2.7), seg=8)
    a.cyl("Iron", 0.24, 6.6, (0, 0, zt + 3.0), r2=0.18, seg=8)
    for z in (zt + 5.0, zt + 7.0):
        a.cyl("Iron", 0.3, 0.2, (0, 0, z), seg=8)
    ztop = zt + 9.6
    a.cone("Iron", 0.28, 1.0, (0, 0, ztop), seg=8)
    a.uvsphere("Iron", 0.16, (0, 0, ztop + 0.55), seg=6, rings=4)
    a.cone("Iron", 0.07, 0.5, (0, 0, ztop + 0.9), seg=4)
    za = zt + 7.2
    lights = {}
    for i, sx in enumerate((-1, 1)):
        # bras en S : montee douce, volute dessous, lanterne posee au bout
        p = [(0.15 * sx, za), (1.0 * sx, za + 0.35), (2.0 * sx, za + 0.55), (2.6 * sx, za + 0.75)]
        for k in range(len(p) - 1):
            a.beam("Iron", (p[k][0], 0, p[k][1]), (p[k + 1][0], 0, p[k + 1][1]), 0.12, 0.12)
        spiral_xz(a, "Iron", (1.15 * sx, za - 0.25), 0.08, 0.42, R(90 if sx > 0 else 90), 1.1 * (1 if sx > 0 else -1),
                  w=0.08, seg=10)
        spiral_xz(a, "Iron", (0.45 * sx, za - 0.85), 0.06, 0.3, R(-90), 0.9 * (-1 if sx > 0 else 1), w=0.07, seg=8)
        a.beam("Iron", (0.15 * sx, 0, za - 1.3), (1.0 * sx, 0, za + 0.3), 0.07, 0.07)
        light, _ = lantern_hex(a, (2.6 * sx, 0, za + 0.75), s=0.95)
        lights[f"Light_{i + 1}"] = (light, None)
    m = banner(a, 0.6, 2.2, 4.2, 7.55, 7.9)
    lights.update(m)
    return dict(cols=cols(((-1.3, -1.3, 0), (1.3, 1.3, zt)), ((-0.7, -0.7, zt), (0.7, 0.7, ztop))), markers=lights,
                groups_doc=["Lampadaire à double lanterne (planche 17, modèle 2, 3,8 m) : socle de pierre haut, pied de "
                            "fonte, fût fin à bagues, épi de faîtage, 2 bras en S à volutes portant 2 lanternes hexagonales "
                            "(`Light_1`, `Light_2`), bannière VIERGE `_Sign_Fabric`."])


def b_lamp_alpine(a):
    zt = stone_base(a, 2.4, 2.0)
    a.bx("Timber", (-0.45, -0.45, zt), (0.45, 0.45, 11.0), grain=(0, 0, 1))
    for z in (zt + 0.4, zt + 4.6, 10.2):
        a.bx("Iron", (-0.5, -0.5, z), (0.5, 0.5, z + 0.22))
    a.bx("Snow", (-0.52, -0.52, 11.0), (0.52, 0.52, 11.3), bevel=0.08, smooth=True)
    # potence : platine, bras, volute, neige sur le bras
    a.bx("Iron", (0.45, -0.3, 8.9), (0.55, 0.3, 10.7))
    a.beam("Iron", (0.5, 0, 10.35), (3.3, 0, 10.35), 0.18, 0.18)
    a.uvsphere("Iron", 0.16, (3.35, 0, 10.35), seg=6, rings=4)
    spiral_xz(a, "Iron", (1.35, 9.75), 0.1, 0.55, R(180), -1.15, w=0.1, seg=12)
    a.beam("Iron", (0.55, 0, 9.0), (1.9, 0, 10.3), 0.09, 0.09)
    a.bx("Snow", (0.6, -0.16, 10.44), (3.2, 0.16, 10.6), bevel=0.05, smooth=True)
    a.beam("Iron", (2.9, 0, 10.3), (2.9, 0, 9.85), 0.06, 0.06)
    light, _ = lantern_hex(a, (2.9, 0, 7.65), s=1.0, hang=True)
    m = banner(a, 0.6, 2.1, 3.9, 7.2, 7.55, post_x=0.45)
    m["Light"] = (light, None)
    return dict(cols=cols(((-1.2, -1.2, 0), (1.2, 1.2, zt)), ((-0.45, -0.45, zt), (0.45, 0.45, 11.0))), markers=m,
                groups_doc=["Lampadaire alpin (planche 17, modèle 3, 3,2 m) : socle de pierre, poteau de bois sombre cerclé "
                            "de fer, potence à volute enneigée, lanterne pendue (`Light`), bannière VIERGE `_Sign_Fabric`."])


def b_lamp_low(a):
    zt = stone_base(a, 1.1, 0.6, cap=False)
    a.bx("Iron", (-0.36, -0.36, zt), (0.36, 0.36, zt + 0.3))
    a.bx("Timber", (-0.27, -0.27, zt + 0.3), (0.27, 0.27, 3.9), grain=(0, 0, 1))
    a.bx("Iron", (-0.33, -0.33, 3.6), (0.33, 0.33, 3.9))
    light, _ = lantern_hex(a, (0, 0, 3.9), s=0.72)
    return dict(cols=cols(((-0.55, -0.55, 0), (0.55, 0.55, 3.9))), markers={"Light": (light, None)},
                groups_doc=["Lampadaire bas (planche 51, borne de chemin, #FFB65C) : petit socle de pierre, poteau de bois "
                            "sombre, lanterne hexagonale (`Light`). Se pose tous les 8 à 16 studs le long des dalles."])


# =========================================================================================================
# 5-8. MOBILIER DE RUE (planche 18)
def holly(a, x, y, z, s=1.0, seed=0.0):
    """Touffe de sapin et de houx enneigee, baies rouges (`Berry`)."""
    for k, (dx, dy, r, h) in enumerate(((0, 0, 0.75, 1.3), (0.55, 0.25, 0.5, 0.95), (-0.5, -0.2, 0.55, 1.0))):
        a.cone("Fir", r * s, h * s, (x + dx * s, y + dy * s, z), seg=8, star=0.3, twist=seed + k)
        a.cone("Snow", r * 0.42 * s, h * 0.3 * s, (x + dx * s, y + dy * s, z + h * 0.62 * s), seg=6)
    for k in range(5):
        t = seed * 3.1 + k * 2.4
        rr = 0.55 * s * (0.5 + 0.5 * abs(math.sin(t * 1.7)))
        a.ico("Berry", 0.12 * s, (x + rr * math.cos(t), y + rr * math.sin(t), z + (0.35 + 0.25 * abs(math.cos(t))) * s), sub=1)


def planter(a, W, D, H):
    """Bac de planches a cornieres de fer rivetees (planche 18) ; plaque centrale VIERGE en facade."""
    rows = 3
    hp = (H - 0.1) / rows
    for i in range(rows):
        a.bx("WoodLight", (-W / 2, -D / 2, 0.1 + i * hp), (W / 2, D / 2, 0.1 + (i + 1) * hp), bevel=0.05, grain=(1, 0, 0))
    a.bx("Timber", (-W / 2 + 0.2, -D / 2 + 0.2, 0), (W / 2 - 0.2, D / 2 - 0.2, 0.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * W / 2, sy * D / 2
            a.bx("Iron", (min(x, x - sx * 0.45), min(y, y + sy * 0.05), 0), (max(x, x - sx * 0.45), max(y, y + sy * 0.05), H + 0.05))
            a.bx("Iron", (min(x, x + sx * 0.05), min(y, y - sy * 0.45), 0), (max(x, x + sx * 0.05), max(y, y - sy * 0.45), H + 0.05))
            for z in (0.4, H - 0.35):
                yr = y + sy * 0.075
                a.bx("Iron", (x - sx * 0.25 - 0.07, yr - 0.03, z - 0.07), (x - sx * 0.25 + 0.07, yr + 0.03, z + 0.07))
    for sy in (-1, 1):
        a.bx("Iron", (-W / 2 + 0.4, sy * D / 2 - 0.04, H - 0.22), (W / 2 - 0.4, sy * D / 2 + 0.04, H - 0.02))
    a.bx("Snow", (-W / 2 - 0.06, -D / 2 - 0.06, H), (W / 2 + 0.06, D / 2 + 0.06, H + 0.28), bevel=0.11, smooth=True)
    return H + 0.28


def b_planter_long(a):
    W, D, H = 6.0, 2.6, 2.0
    zt = planter(a, W, D, H)
    g = a.group
    a.group = "Sign"
    a.bx("WoodDark", (-1.2, D / 2, 0.55), (1.2, D / 2 + 0.1, 1.55), bevel=0.03)
    a.group = g
    for x, s, sd in ((-1.8, 1.0, 0.3), (0.1, 1.15, 1.7), (1.9, 0.95, 3.2)):
        holly(a, x, 0.0, zt - 0.05, s=s, seed=sd)
    return dict(cols=cols(((-W / 2, -D / 2, 0), (W / 2, D / 2, H + 0.3))),
                markers={"Sign": ((0, D / 2 + 0.11, 1.05), (0, 1, 0))},
                groups_doc=["Bac à fleurs long (planche 18) : 3 rangs de planches, cornières de fer rivetées, bandeau haut, "
                            "neige débordante, 3 touffes de sapin et de houx à baies rouges (`_Berry`). Plaque VIERGE "
                            "`_Sign_WoodDark` en façade (repère `Sign` : emblème de la station posé par le jeu, DEC-050)."])


def b_planter_square(a):
    W = 2.8
    zt = planter(a, W, W, 2.2)
    holly(a, 0, 0, zt - 0.05, s=1.05, seed=0.9)
    return dict(cols=cols(((-W / 2, -W / 2, 0), (W / 2, W / 2, 2.5))),
                groups_doc=["Bac à fleurs carré (planche 18, petit modèle) : mêmes planches, cornières et neige, une touffe "
                            "de sapin et de houx. À poser par paire de part et d'autre d'une porte."])


def b_bench_cast(a):
    L = 7.0
    for sx in (-1, 1):
        x = sx * 3.0
        a.beam("Iron", (x, 0.75, 0.0), (x, 0.65, 1.5), 0.2, 0.2)
        a.beam("Iron", (x, -0.85, 0.0), (x, -0.6, 1.5), 0.2, 0.2)
        a.beam("Iron", (x, -0.6, 1.45), (x, -1.15, 3.7), 0.2, 0.2)
        a.beam("Iron", (x, 0.85, 1.45), (x, -0.7, 1.45), 0.18, 0.16)
        a.beam("Iron", (x, -0.95, 2.55), (x, 0.55, 2.5), 0.22, 0.2)
        S.spiral_yz(a, "Iron", (0.8, 2.15), 0.08, 0.4, R(90), -1.05, w=0.16, seg=10, x=x)
        S.spiral_yz(a, "Iron", (0.55, 0.3), 0.05, 0.28, R(-90), 0.95, w=0.13, seg=8, x=x)
        S.spiral_yz(a, "Iron", (-0.7, 0.3), 0.05, 0.28, R(-90), -0.95, w=0.13, seg=8, x=x)
        a.bx("Snow", (x - 0.15, -0.9, 2.62), (x + 0.15, 0.5, 2.74), bevel=0.05, smooth=True)
    for k in range(4):
        y0 = -0.55 + k * 0.38
        a.bx("WoodLight", (-L / 2, y0, 1.55), (L / 2, y0 + 0.32, 1.7), bevel=0.03, grain=(1, 0, 0))
    for k, z in enumerate((2.05, 2.6, 3.15)):
        y = -0.68 - (z - 1.55) * 0.24
        a.box("WoodLight", (L, 0.14, 0.42), (0, y, z), rot=(R(-13), 0, 0), bevel=0.03, grain=(1, 0, 0))
    a.bx("Snow", (-L / 2 + 0.1, -0.5, 1.7), (L / 2 - 0.1, 0.95, 1.83), bevel=0.06, smooth=True)
    a.box("Snow", (L - 0.2, 0.3, 0.14), (0, -0.68 - (3.36 - 1.55) * 0.24, 3.42), rot=(R(-13), 0, 0), bevel=0.05, smooth=True)
    return dict(cols=cols(((-L / 2, -0.9, 0), (L / 2, 0.95, 1.7)), ((-L / 2, -1.2, 1.7), (L / 2, -0.6, 3.6))),
                markers={"Seat_1": ((-1.7, 0.2, 1.75), (0, 1, 0)), "Seat_2": ((0, 0.2, 1.75), (0, 1, 0)),
                         "Seat_3": ((1.7, 0.2, 1.75), (0, 1, 0))},
                groups_doc=["Banc à joues de fonte (planche 18) : 4 lattes d'assise, 3 lattes de dossier incliné, joues de "
                            "fer à accoudoirs roulés et pieds à volutes, neige sur l'assise, le dossier et les accoudoirs. "
                            "3 places (repères `Seat_1` à `Seat_3`)."])


def b_bin_wood(a):
    n, r, h = 12, 0.85, 3.0
    for i in range(n):
        t = 2 * PI * i / n
        a.box("WoodLight", (0.13, 0.42, h), (r * math.cos(t), r * math.sin(t), h / 2), rot=(0, 0, t), grain=(0, 0, 1))
    a.cyl("Iron", 0.8, h - 0.1, (0, 0, 0.05), seg=10)
    for z in (0.25, h - 0.45):
        a.cyl("Iron", 0.96, 0.3, (0, 0, z), seg=12, caps=False)
        for k in range(6):
            t = 2 * PI * (k + 0.5) / 6
            a.bx("Iron", (0.98 * math.cos(t) - 0.06, 0.98 * math.sin(t) - 0.06, z + 0.09),
                 (0.98 * math.cos(t) + 0.06, 0.98 * math.sin(t) + 0.06, z + 0.21))
    a.cyl("Snow", 1.04, 0.32, (0, 0, h - 0.06), r2=0.84, seg=12, caps=False)
    a.cyl("Snow", 0.84, 0.08, (0, 0, h + 0.18), r2=0.8, seg=12, caps=False)
    return dict(cols=cols(((-1.0, -1.0, 0), (1.0, 1.0, h))),
                groups_doc=["Poubelle en douelles (planche 18) : 12 douelles de bois clair, 2 cerclages de fer rivetés, "
                            "cuve de fer sombre, bourrelet de neige sur le bord. Aucun logo (DEC-050)."])


# =========================================================================================================
# 9-14. DALLES DE CHEMIN, BORDURES, MURET, ESCALIER (planche 51)
def curb_run(a, axis, fixed, s0, s1, n, w0, w1, h=0.45, key="Stone"):
    """n pierres de bordure de s0 a s1 (le long de `axis`), largeur w0..w1 sur l'autre axe."""
    L = (s1 - s0) / n
    for i in range(n):
        a0, a1 = s0 + i * L + 0.04, s0 + (i + 1) * L - 0.04
        if axis == "Y":
            a.bx(key, (w0, a0, 0), (w1, a1, h), bevel=0.05)
        else:
            a.bx(key, (a0, w0, 0), (a1, w1, h), bevel=0.05)


def patches(a, pts, key="Stone", z=0.34):
    for (x, y, rz, sx, sy) in pts:
        a.box(key, (sx, sy, 0.12), (x, y, z - 0.06), rot=(0, 0, R(rz)))


def b_path_straight(a):
    a.bx("Snow", (-3.3, -4 + EPS, 0), (3.3, 4 - EPS, 0.3))
    for s in (-1, 1):
        curb_run(a, "Y", s * 3.65, -4, 4, 4, *sorted((s * 3.3, s * 4.0)))
    patches(a, [(-2.3, -2.9, 12, 0.9, 0.7), (-1.5, -2.4, -8, 0.7, 0.6), (2.4, 2.6, 20, 0.8, 0.7), (1.8, 3.2, 5, 0.6, 0.5),
                (-2.6, 1.0, 30, 0.6, 0.5), (2.6, -0.8, -15, 0.7, 0.6)])
    return dict(cols=cols(((-4, -4, 0), (4, 4, 0.3))),
                markers={"Snap_F": ((0, 4, 0), (0, 1, 0)), "Snap_B": ((0, -4, 0), (0, -1, 0))},
                groups_doc=["Dalle de chemin pavé enneigé, droite (planche 51) : 8 × 8 studs, neige tassée au centre (bord à "
                            "bord, raccordable), 4 pierres de bordure texturées de chaque côté, pavés qui affleurent. "
                            "Se raccorde par `Snap_F` / `Snap_B` (milieu des bords avant et arrière)."])


def b_path_paved(a):
    a.bx("Stone", (-3.3, -4 + EPS, 0), (3.3, 4 - EPS, 0.25))
    for s in (-1, 1):
        curb_run(a, "Y", s * 3.65, -4, 4, 4, *sorted((s * 3.3, s * 4.0)))
        a.box("SnowShade", (0.8, 8 - 2 * EPS - 0.4, 0.3), (s * 2.85, 0, 0.27), bevel=0.12, smooth=True)
    for (x, y, sx, sy) in ((-0.8, -2.2, 1.6, 1.1), (1.2, 1.7, 1.3, 0.9), (-1.6, 2.9, 0.9, 0.7)):
        V.drift(a, (x, y, 0.2), (sx, sy, 0.18), key="Snow", sub=1)
    return dict(cols=cols(((-4, -4, 0), (4, 4, 0.3))),
                markers={"Snap_F": ((0, 4, 0), (0, 1, 0)), "Snap_B": ((0, -4, 0), (0, -1, 0))},
                groups_doc=["Dalle pavée dégagée (planches 17, 77, 82 : pavés de la place) : pavés en pierre texturée, "
                            "mêmes bordures que la dalle droite, neige tassée le long des bordures et 3 plaques de neige. "
                            "Même gabarit que `Path_Straight_8` : on alterne les deux pour une rue vivante."])


def ring_sector(a, key, c, r0, r1, a0, a1, z0, z1, n):
    cx, cy = c
    verts, faces = [], []
    for i in range(n + 1):
        t = a0 + (a1 - a0) * i / n
        ct, st = math.cos(t), math.sin(t)
        verts += [(cx + r0 * ct, cy + r0 * st, z0), (cx + r1 * ct, cy + r1 * st, z0),
                  (cx + r1 * ct, cy + r1 * st, z1), (cx + r0 * ct, cy + r0 * st, z1)]
    for i in range(n):
        b0, b1 = 4 * i, 4 * (i + 1)
        faces += [(b0 + 3, b0 + 2, b1 + 2, b1 + 3), (b0, b1, b1 + 1, b0 + 1), (b0 + 1, b1 + 1, b1 + 2, b0 + 2),
                  (b0, b0 + 3, b1 + 3, b1)]
    faces += [(0, 1, 2, 3), (4 * n + 3, 4 * n + 2, 4 * n + 1, 4 * n)]
    return a.faces(key, verts, faces)


def b_path_curve(a):
    C = (-6.0, -6.0)
    ring_sector(a, "Snow", C, 4.7, 11.3, R(0.02), R(89.98), 0, 0.3, 10)
    for r0, r1, n in ((11.3, 12.0, 9), (4.0, 4.7, 4)):
        da = (PI / 2) / n
        for i in range(n):
            ring_sector(a, "Stone", C, r0, r1, i * da + 0.012 * (12 / r1), (i + 1) * da - 0.012 * (12 / r1), 0, 0.45, 2)
    for ang, rr in ((20, 6.0), (55, 10.0), (70, 6.5)):
        t = R(ang)
        patches(a, [(C[0] + rr * math.cos(t), C[1] + rr * math.sin(t), ang, 0.8, 0.6)])
    c = V.Cols()
    for k in range(4):
        t = R(11.25 + 22.5 * k)
        c.add_c(f"Body_{k + 1}", (C[0] + 8 * math.cos(t), C[1] + 8 * math.sin(t), 0.15), (4.8, 8.0, 0.3), rotz=t + PI / 2)
    return dict(cols=c, markers={"Snap_A": ((2, -6, 0), (0, -1, 0)), "Snap_B": ((-6, 2, 0), (-1, 0, 0))},
                groups_doc=["Dalle de virage à 90° (planche 51) : emprise 12 × 12, rayon intérieur 4, extérieur 12 (chemin de "
                            "8), bordures en voussoirs de pierre. Raccords : `Snap_A` (bord arrière, x = 2) et `Snap_B` "
                            "(bord gauche, z = −2 Roblox) ; une dalle droite s'y pose avec son `Snap_F` sur le raccord."])


def poly_prism_z(a, key, pts, z0, z1):
    n = len(pts)
    verts = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return a.faces(key, verts, faces)


def b_path_cross(a):
    h, e = 3.3, 8.0 - EPS
    pts = [(h, e), (-h, e), (-h, h), (-e, h), (-e, -h), (-h, -h), (-h, -e), (h, -e), (h, -h), (e, -h), (e, h), (h, h)]
    poly_prism_z(a, "Snow", pts, 0, 0.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            # bordure du bras X (le long de X) et du bras Y (le long de Y), coin commun
            curb_run(a, "X", None, *sorted((sx * 4.0, sx * 8.0)), 2, *sorted((sy * 3.3, sy * 4.0)))
            curb_run(a, "Y", None, *sorted((sy * 4.0, sy * 8.0)), 2, *sorted((sx * 3.3, sx * 4.0)))
            a.bx("Stone", (min(sx * 3.3, sx * 4.0) + 0.04, min(sy * 3.3, sy * 4.0) + 0.04, 0),
                 (max(sx * 3.3, sx * 4.0) - 0.04, max(sy * 3.3, sy * 4.0) - 0.04, 0.5), bevel=0.05)
    patches(a, [(0.6, 0.4, 15, 0.9, 0.7), (-1.2, -0.9, -10, 0.7, 0.6), (5.5, -2.4, 5, 0.7, 0.5), (-2.5, 6.0, 25, 0.6, 0.5)])
    c = V.Cols()
    c.add("Body_X", (-8, -4, 0), (8, 4, 0.3))
    c.add("Body_Y", (-4, -8, 0), (4, 8, 0.3))
    return dict(cols=c, markers={"Snap_F": ((0, 8, 0), (0, 1, 0)), "Snap_B": ((0, -8, 0), (0, -1, 0)),
                                 "Snap_R": ((8, 0, 0), (1, 0, 0)), "Snap_L": ((-8, 0, 0), (-1, 0, 0))},
                groups_doc=["Croisement (planche 51) : emprise 16 × 16, 4 bras de 8 de large, bordures en L aux 4 angles. "
                            "4 raccords `Snap_F`, `Snap_B`, `Snap_R`, `Snap_L` (milieu des bouts de bras)."])


def b_curb_snow(a):
    a.bx("Stone", (-4 + EPS, -0.45, 0), (4 - EPS, 0.45, 0.6), bevel=0.05)
    a.bx("Snow", (-4 + EPS, -0.55, 0.5), (4 - EPS, 0.5, 1.05), bevel=0.22, smooth=True)
    for x in (-2.6, 0.4, 2.9):
        a.cone("SnowShade", 0.12, 0.5 + 0.2 * abs(math.sin(x)), (x, 0.5, 0.62), rot=(R(180), 0, 0), seg=5)
    return dict(cols=cols(((-4, -0.5, 0), (4, 0.5, 1.0))),
                markers={"Snap_L": ((-4, 0, 0), (-1, 0, 0)), "Snap_R": ((4, 0, 0), (1, 0, 0))},
                groups_doc=["Bordure de neige (planche 51) : bordure de pierre basse (0,6) sous un bourrelet de neige "
                            "arrondi, module de 8 ; borde les dalles, les places et les terrasses."])


def b_wall_stone(a):
    a.bx("Stone", (-4 + EPS, -0.6, 0), (4 - EPS, 0.6, 2.0))
    a.bx("Concrete", (-4 + EPS, -0.75, 2.0), (4 - EPS, 0.75, 2.3), bevel=0.04)
    a.bx("Snow", (-4 + EPS, -0.7, 2.3), (4 - EPS, 0.7, 2.6), bevel=0.12, smooth=True)
    for s in (-1, 1):
        V.drift(a, (s * 1.5, 0.65, 0), (2.2, 0.6, 0.55), key="SnowShade", sub=1)
    for x in (-3.0, -0.6, 2.2):
        a.cone("SnowShade", 0.11, 0.55, (x, 0.75, 2.12), rot=(R(180), 0, 0), seg=5)
    return dict(cols=cols(((-4, -0.75, 0), (4, 0.75, 2.6))),
                markers={"Snap_L": ((-4, 0, 0), (-1, 0, 0)), "Snap_R": ((4, 0, 0), (1, 0, 0))},
                groups_doc=["Muret de pierre (planche 51) : 8 × 1,2 × 2 studs, pierre texturée, couvertine, neige et petits "
                            "glaçons ; se raccorde au pilier `MET_KitV_Fence_Pillar_Stone` du kit n° 1 (même pierre)."])


def b_steps_stone(a):
    n, rise, run, hw = 5, 1.0, 2.0, 3.2
    cols_ = V.Cols()
    for k in range(1, n + 1):
        y1 = run * (n + 1 - k)
        a.bx("Stone", (-hw, 0, k - 1), (hw, y1, k - 0.25))
        a.bx("Concrete", (-hw, 0, k - 0.25), (hw, y1 + 0.15, k), bevel=0.05)
        cols_.add(f"Step_{k}", (-hw, 0, 0), (hw, y1 + 0.15, k))
        for s in (-1, 1):
            V.drift(a, (s * (hw - 0.35), y1 - 0.7, k), (0.55, 0.8, 0.3), key="Snow", sub=1)
    top = n * rise
    prof = [(0, 0), (run * n + 0.6, 0), (run * n + 0.6, 1.3), (run + 0.4, top + 0.7), (0, top + 0.7)]
    for s in (-1, 1):
        x0, x1 = sorted((s * hw, s * (hw + 0.8)))
        a.prism_x("Stone", prof, x0, x1)
        xc = (x0 + x1) / 2
        a.beam("Concrete", (xc, run * n + 0.75, 1.42), (xc, run + 0.3, top + 0.84), 1.0, 0.28)
        a.bx("Concrete", (x0 - 0.1, -0.1, top + 0.7), (x1 + 0.1, run + 0.45, top + 0.98), bevel=0.04)
        a.beam("Snow", (xc, run * n + 0.7, 1.62), (xc, run + 0.3, top + 1.04), 0.9, 0.22, bevel=0.06, smooth=True)
        cols_.add(f"Cheek_{'R' if s > 0 else 'L'}", (x0, 0, 0), (x1, run * n + 0.6, top + 0.7))
    return dict(cols=cols_, markers={"Top": ((0, 1.0, top), (0, 1, 0)), "Bottom": ((0, run * n + 1.0, 0), (0, -1, 0))},
                groups_doc=["Escalier de pierre de 5 marches (planche 51) : 5 studs de haut (2 socles de terrasse ou un talus), "
                            "giron de 2, marches de pierre texturée à nez de pierre claire, 2 joues pleines à couvertine "
                            "enneigée, neige au pied des joues. Pivot au bord HAUT (comme `Steps_Stone` du kit n° 1) : "
                            "l'escalier descend vers l'avant (−Z Roblox). Repères `Top` et `Bottom`."])


# =========================================================================================================
# 15-16. PONT DE PIERRE ET TORRENT GELE (planche 82)
BANK = 5.0
BL = 22.0          # demi-longueur du pont (culees comprises)
BW = 5.0           # demi-largeur (parapets compris)
SPAN, RISE = 10.0, 7.0
RR = (SPAN ** 2 + RISE ** 2) / (2 * RISE)
ZC = RISE - RR
CROWN = 9.0


def zdeck(x):
    return BANK + (CROWN - BANK) * (1 - (x / BL) ** 2)


def zarch(x):
    return ZC + math.sqrt(max(RR * RR - x * x, 0.0))


def deck_strip(x0, x1, dz0, dz1, n):
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    return [(x, zdeck(x) + dz0) for x in xs] + [(x, zdeck(x) + dz1) for x in reversed(xs)]


def b_bridge(a):
    n = 16
    prof = [(-BL, 0), (-SPAN, 0)]
    prof += [(x, zarch(x)) for x in [-SPAN + 2 * SPAN * i / n for i in range(1, n)]]
    prof += [(SPAN, 0), (BL, 0)]
    prof += [(x, zdeck(x)) for x in [BL - 2 * BL * i / n for i in range(n + 1)]]
    a.prism_y("Stone", prof, -BW + 0.2, BW - 0.2)
    # voussoirs en saillie sur les 2 tetes de l'arche, clef plus haute
    th0 = math.atan2(-ZC, SPAN)
    nv = 17
    for s in (-1, 1):
        y0, y1 = sorted((s * (BW - 0.25), s * (BW - 0.02)))
        for i in range(nv):
            t0 = th0 + (PI - 2 * th0) * i / nv + 0.012
            t1 = th0 + (PI - 2 * th0) * (i + 1) / nv - 0.012
            r1 = RR + (1.9 if i == nv // 2 else 1.4 + 0.25 * (i % 2))
            q = [(RR * math.cos(t0), ZC + RR * math.sin(t0)), (r1 * math.cos(t0), ZC + r1 * math.sin(t0)),
                 (r1 * math.cos(t1), ZC + r1 * math.sin(t1)), (RR * math.cos(t1), ZC + RR * math.sin(t1))]
            q = [(x, max(z, 0.0)) for x, z in q]
            a.prism_y("Stone", q, y0, y1)
        # cordon sous le parapet
        a.prism_y("Concrete", deck_strip(-BL + 0.3, BL - 0.3, -0.75, -0.4, n), *sorted((s * (BW - 0.2), s * (BW + 0.08))))
    # parapets : principal entre les piliers, murs en aile plus bas, piliers a lanternes, piliers d'extremite
    PX, EX = 13.6, 21.2
    lights = {}
    for s in (-1, 1):
        yo, yi = s * (BW - 0.2), s * (BW - 1.1)
        y0, y1 = sorted((yo, yi))
        for (x0, x1, hh, nn) in ((-PX + 0.95, PX - 0.95, 2.6, 12), (PX + 0.95, EX - 0.7, 1.9, 4), (-EX + 0.7, -PX - 0.95, 1.9, 4)):
            a.prism_y("Stone", deck_strip(x0, x1, -0.3, hh, nn), y0, y1)
            a.prism_y("Concrete", deck_strip(x0 - 0.05, x1 + 0.05, hh, hh + 0.3, nn), y0 - 0.15, y1 + 0.15)
            v = a.prism_y("Snow", deck_strip(x0, x1, hh + 0.3, hh + 0.55, nn), y0 - 0.05, y1 + 0.05)
            smooth(a, "Snow", v)
            for k in range(1, nn):
                x = x0 + (x1 - x0) * k / nn + 0.3 * math.sin(k * 2.1)
                hgt = 0.6 + 0.8 * abs(math.sin(k * 1.7 + s))
                a.cone("SnowShade", 0.13, hgt, (x, s * (BW - 0.03), zdeck(x) + hh - 0.02), rot=(R(180), 0, 0), seg=5)
        v = a.prism_y("Snow", deck_strip(-BL + 1.0, BL - 1.0, 0.0, 0.22, 12), *sorted((s * (BW - 1.1), s * (BW - 1.75))))
        smooth(a, "Snow", v)
        for sx in (-1, 1):
            x = sx * PX
            zb = zdeck(x)
            a.bx("Stone", (x - 0.95, y0 - 0.2, zb - 0.6), (x + 0.95, y1 + 0.2, zb + 4.0), bevel=0.06)
            a.bx("Concrete", (x - 1.1, y0 - 0.35, zb + 4.0), (x + 1.1, y1 + 0.35, zb + 4.35), bevel=0.05)
            a.bx("Snow", (x - 1.0, y0 - 0.25, zb + 4.35), (x + 1.0, y1 + 0.25, zb + 4.55), bevel=0.08, smooth=True)
            light, _ = lantern_hex(a, (x, (y0 + y1) / 2, zb + 4.5), s=1.1)
            lights[f"Light_{len(lights) + 1}"] = (light, None)
            xe = sx * EX
            ze = zdeck(xe)
            a.bx("Stone", (xe - 0.7, y0 - 0.1, ze - 0.4), (xe + 0.7, y1 + 0.1, ze + 2.6), bevel=0.05)
            a.bx("Concrete", (xe - 0.82, y0 - 0.22, ze + 2.6), (xe + 0.82, y1 + 0.22, ze + 2.85), bevel=0.04)
            a.bx("Snow", (xe - 0.75, y0 - 0.15, ze + 2.85), (xe + 0.75, y1 + 0.15, ze + 3.05), bevel=0.07, smooth=True)
    # glacons sous la clef de l'arche
    for s in (-1, 1):
        for k, x in enumerate((-3.2, -1.4, 0.3, 1.9, 3.6)):
            a.cone("SnowShade", 0.15, 0.7 + 0.6 * abs(math.sin(k * 2.3 + s)), (x, s * (BW - 0.1), zarch(x) + 0.05),
                   rot=(R(180), 0, 0), seg=5)
    c = V.Cols()
    nseg = 8
    for i in range(nseg):
        x0, x1 = -BL + 2 * BL * i / nseg, -BL + 2 * BL * (i + 1) / nseg
        z0, z1 = zdeck(x0), zdeck(x1)
        phi = math.atan2(z1 - z0, x1 - x0)
        L = math.hypot(x1 - x0, z1 - z0)
        nrm = Vector((-math.sin(phi), 0, math.cos(phi)))
        mid = Vector(((x0 + x1) / 2, 0, (z0 + z1) / 2)) - nrm * 0.75
        c.add_c(f"Deck_{i + 1}", tuple(mid), (L + 0.05, 2 * (BW - 1.1), 1.5), roty=-phi)
    for s in (-1, 1):
        for i, (x0, x1) in enumerate(((-12.65, -6.3), (-6.3, 0.0), (0.0, 6.3), (6.3, 12.65))):
            z0, z1 = zdeck(x0) + 1.45, zdeck(x1) + 1.45
            phi = math.atan2(z1 - z0, x1 - x0)
            c.add_c(f"Parapet_{'N' if s > 0 else 'S'}{i + 1}", ((x0 + x1) / 2, s * (BW - 0.65), (z0 + z1) / 2),
                    (math.hypot(x1 - x0, z1 - z0), 0.9, 3.5), roty=-phi)
        for sx in (-1, 1):
            zb = zdeck(sx * PX)
            c.add(f"Pillar_{'N' if s > 0 else 'S'}{'E' if sx > 0 else 'W'}", (sx * PX - 0.95, s * (BW - 0.65) - 0.65, zb - 0.6),
                  (sx * PX + 0.95, s * (BW - 0.65) + 0.65, zb + 4.35))
            x0, x1 = sorted((sx * (PX + 0.95), sx * (EX + 0.7)))
            c.add(f"Wing_{'N' if s > 0 else 'S'}{'E' if sx > 0 else 'W'}", (x0, s * (BW - 0.65) - 0.45, BANK),
                  (x1, s * (BW - 0.65) + 0.45, zdeck(sx * PX) + 2.2))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * SPAN, sx * BL))
        c.add(f"Abutment_{'E' if sx > 0 else 'W'}", (x0, -BW, 0), (x1, BW, BANK - 0.5))
    m = dict(lights)
    m["Bank_W"] = ((-BL, 0, BANK), (-1, 0, 0))
    m["Bank_E"] = ((BL, 0, BANK), (1, 0, 0))
    m["Crown"] = ((0, 0, CROWN), (1, 0, 0))
    m["Water"] = ((0, 0, 0), (0, 1, 0))
    return dict(cols=c, markers=m,
                groups_doc=["Pont de pierre en dos d'âne (planche 82) : arche segmentaire de 20 studs de portée et 7 de "
                            "flèche, voussoirs en saillie et clef, cordon de pierre claire, parapets de 2,6 enneigés à glaçons, "
                            "4 piliers à lanternes (`Light_1` à `Light_4`), murs en aile et piliers d'extrémité. Tablier de 7,8 "
                            "de passage, en pierre texturée (pavés), neige le long des parapets.",
                            "**Pivot au fond du torrent** (milieu de l'arche, au niveau de l'eau) ; les rives sont 5 studs plus "
                            "haut : repères `Bank_W` et `Bank_E` (bouts du tablier, posés sur le terrain), `Crown` (sommet "
                            "du tablier, 9 studs). Le pont franchit selon X Roblox ; le torrent coule selon Z (`Torrent_16`).",
                            "Collisions : 8 tronçons de tablier inclinés, parapets, piliers, murs en aile, 2 culées ; "
                            "l'intrados de l'arche n'a pas de collision (passage libre sous le pont)."])


def jag(y0, y1, base, amp, n, seed):
    return [(base + amp * math.sin(seed + 2.3 * i) * math.cos(1.3 * i + seed), y0 + (y1 - y0) * i / n) for i in range(n + 1)]


def b_torrent(a):
    Y = 8.0 - EPS
    a.bx("Rock", (-9.6, -Y, 0), (9.6, Y, 0.3))
    a.bx("Water", (-7.0, -Y, 0.3), (7.0, Y, 0.48))
    for s in (-1, 1):
        edge = jag(-Y, Y, 5.4, 0.9, 8, 1.3 + s)
        pts = [(s * 9.7, -Y)] + [(s * x, y) for x, y in edge] + [(s * 9.7, Y)]
        poly_prism_z(a, "Ice", pts, 0.3, 0.85)
        for x, y in edge[1:-1]:
            xx = s * (x - 0.05)
            a.cone("Ice", 0.16, 0.35 + 0.15 * abs(math.sin(y)), (xx, y, 0.62), rot=(R(180), 0, 0), seg=5)
        bank = [(9.6, 0.0), (12.0, 0.0), (12.0, BANK), (11.2, BANK - 0.15), (10.2, 2.6), (9.6, 0.85)]
        if s < 0:
            bank = [(-x, z) for x, z in bank]
        v = a.prism_y("SnowShade", bank, -Y, Y)
        smooth(a, "SnowShade", v)
        for k, (yy, xx, sc) in enumerate(((-5.5, 8.4, 0.9), (1.2, 8.9, 1.2), (5.8, 8.1, 0.8))):
            V.drift(a, (s * xx, yy, 0.8), (1.6 * sc, 1.9 * sc, 0.7 * sc), key="Snow", sub=1)
    for k, (x, y, sc) in enumerate(((-3.6, -4.8, 1.1), (2.4, -1.5, 0.8), (-1.2, 2.6, 0.9), (4.1, 5.0, 1.2), (0.6, -6.6, 0.6),
                                    (-4.6, 6.2, 0.7))):
        a.ico("Rock", 1.0, (x, y, 0.25), scale=(sc, sc * 0.8, sc * 0.55), rot=(0, 0, k), sub=1, smooth=False)
        a.ico("SnowShade", 1.0, (x, y, 0.25 + sc * 0.4), scale=(sc * 0.75, sc * 0.6, sc * 0.25), sub=1)
    for k, (x, y, rz) in enumerate(((-1.8, -2.4, 20), (3.0, 3.4, -35), (-3.0, 0.6, 50))):
        a.box("Ice", (1.6, 1.0, 0.2), (x, y, 0.5), rot=(0, 0, R(rz)), bevel=0.05)
    c = V.Cols()
    c.add("Bed", (-9.6, -8, 0), (9.6, 8, 0.48))
    for s in (-1, 1):
        x0, x1 = sorted((s * 5.4, s * 9.7))
        c.add(f"Ice_{'E' if s > 0 else 'W'}", (x0, -8, 0.3), (x1, 8, 0.85))
        phi = math.atan2(BANK - 0.85, 2.4)
        c.add_c(f"Bank_{'E' if s > 0 else 'W'}", (s * 10.8, 0, 2.6), (math.hypot(2.4, BANK - 0.85), 16, 0.6),
                roty=-phi * s)
    return dict(cols=c, transp={"Water": 0.25},
                markers={"Flow": ((0, 0, 0.5), (0, -1, 0)), "Snap_F": ((0, 8, 0), (0, 1, 0)), "Snap_B": ((0, -8, 0), (0, -1, 0))},
                groups_doc=["Torrent gelé (planche 82) : module de 16 studs le long de Z Roblox, lit de roche, eau vive "
                            "`_Water` (verre bleu-vert, transparence 0,25 posée par la finition), plateaux de glace à bord "
                            "déchiqueté et petits glaçons, 3 plaques de glace, 6 rochers enneigés, berges de neige jusqu'à "
                            "5 studs (même hauteur que les rives du pont). Raccords `Snap_F` / `Snap_B` ; repère `Flow` "
                            "(sens du courant, pour les particules d'écume posées par le code)."])


# =========================================================================================================
# 17-18. BOITE AUX LETTRES ET BUCHER (planche 81)
def b_mailbox(a):
    a.bx("Timber", (-0.28, -0.28, 0), (0.28, 0.28, 3.5), grain=(0, 0, 1))
    a.beam("Timber", (0.0, -0.1, 2.0), (0.0, 0.6, 3.45), 0.24, 0.24)
    V.drift(a, (0, 0.1, 0), (0.9, 0.8, 0.35), key="Snow", sub=1)
    w, d, h, z0 = 1.6, 1.3, 1.15, 3.45
    a.bx("WoodLight", (-w / 2, -d / 2 + 0.3, z0), (w / 2, d / 2 + 0.3, z0 + h), bevel=0.04, grain=(1, 0, 0))
    yc = 0.3
    pitch = R(38)
    rz = z0 + h + math.tan(pitch) * w / 2
    a.prism_y("WoodLight", [(-w / 2, z0 + h), (w / 2, z0 + h), (0, rz)], yc - d / 2, yc + d / 2)
    for sx in (-1, 1):
        L = (w / 2 + 0.25) / math.cos(pitch)
        c = Vector((sx * w / 4, yc, (z0 + h + rz) / 2 + 0.12))
        a.box("WoodDark", (L, d + 0.5, 0.14), tuple(c), rot=(0, sx * pitch, 0), bevel=0.02)
        a.box("Snow", (L - 0.05, d + 0.45, 0.24), tuple(c + Vector((0, 0, 0.19))),
              rot=(0, sx * pitch, 0), bevel=0.07, smooth=True)
    a.cyl("Snow", 0.24, d + 0.42, (0, yc - (d + 0.42) / 2, rz + 0.22), rot=(R(-90), 0, 0), seg=8)
    a.bx("Iron", (-0.5, yc + d / 2, z0 + h - 0.38), (0.5, yc + d / 2 + 0.05, z0 + h - 0.24))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.bx("Iron", (sx * w / 2 - 0.06, yc + sy * d / 2 - 0.06, z0 - 0.02), (sx * w / 2 + 0.06, yc + sy * d / 2 + 0.06, z0 + h))
    a.bx("Iron", (w / 2, yc + 0.1, z0 + 0.35), (w / 2 + 0.08, yc + 0.3, z0 + 0.75))
    g = a.group
    a.group = "Sign"
    a.bx("WoodDark", (-0.42, yc + d / 2, z0 + 0.15), (0.42, yc + d / 2 + 0.06, z0 + 0.6))
    a.group = g
    for k, x in enumerate((-0.6, 0.15, 0.62)):
        a.cone("Snow", 0.07, 0.3 + 0.1 * k, (x, yc + d / 2 + 0.25, z0 + h - 0.05), rot=(R(180), 0, 0), seg=5)
    return dict(cols=cols(((-0.3, -0.3, 0), (0.3, 0.3, 3.5)), ((-w / 2, yc - d / 2, z0), (w / 2, yc + d / 2, z0 + h))),
                markers={"Sign": ((0, yc + d / 2 + 0.07, z0 + 0.38), (0, 1, 0)), "Mail": ((0, yc + d / 2 + 0.1, z0 + h - 0.3), (0, 1, 0))},
                groups_doc=["Boîte aux lettres (planche 81) : poteau de bois sombre à jambe de force, boîte de bois clair à "
                            "toit de planches enneigé, fente de fer, cornières, loquet. Plaque de numéro "
                            "VIERGE `_Sign_WoodDark` (repère `Sign` : numéro de la maison posé par le jeu, DEC-050)."])


def endcap(a, c, r, seg=6):
    """Bout de buche (face hexagonale orientee vers +Y)."""
    x, y, z = c
    pts = [(x + r * math.cos(2 * PI * i / seg), y, z + r * math.sin(2 * PI * i / seg)) for i in range(seg)]
    return S.quad(a, "EndGrain", pts, (0, 1, 0))


def b_woodshed(a):
    W, D = 8.0, 4.0
    zb, zf = 7.6, 6.4       # haut des poteaux arriere / avant (le toit descend vers l'avant)
    for sx in (-1, 1):
        a.bx("Timber", (sx * 3.8 - 0.3, -1.95, 0), (sx * 3.8 + 0.3, -1.35, zb), grain=(0, 0, 1))
        a.bx("Timber", (sx * 3.8 - 0.3, 1.35, 0), (sx * 3.8 + 0.3, 1.95, zf), grain=(0, 0, 1))
        a.beam("Timber", (sx * 3.8, -1.4, zb - 0.6), (sx * 3.8, 1.4, zf - 0.3), 0.4, 0.45)
        a.beam("Timber", (sx * 3.8, 1.5, zf - 1.8), (sx * 2.6, 1.5, zf - 0.35), 0.3, 0.3)
        a.beam("Timber", (sx * 3.8, 1.4, 2.8), (sx * 3.8, -1.4, 5.6), 0.28, 0.25)
    a.bx("Timber", (-4.4, 1.3, zf - 0.55), (4.4, 2.0, zf), grain=(1, 0, 0))
    a.bx("Timber", (-4.4, -2.0, zb - 0.55), (4.4, -1.3, zb), grain=(1, 0, 0))
    a.bx("WoodDark", (-3.5, -1.95, 0.0), (3.5, -1.75, zb - 0.55), grain=(0, 0, 1))
    p0, p1 = Vector((0, -2.7, zb + 0.15)), Vector((0, 3.0, zf - 0.05))
    a.beam("WoodDark", tuple(p0), tuple(p1), 9.2, 0.35)
    d = (p1 - p0).normalized()
    nrm = Vector((0, -d.z, d.y))
    if nrm.z < 0:
        nrm = -nrm
    a.beam("Snow", tuple(p0 + nrm * 0.4), tuple(p1 + nrm * 0.4 + d * 0.05), 9.0, 0.5, bevel=0.1, smooth=True)
    V.icicles(a, -4.3, 4.3, 2.9, zf - 0.35, 9, hmax=1.1, seed=2)
    for y in (-1.3, -0.4, 0.5, 1.4):
        a.bx("WoodLight", (-3.5, y - 0.3, 0.12), (3.5, y + 0.3, 0.3), grain=(1, 0, 0))
    for x in (-2.8, 2.8):
        a.bx("Timber", (x - 0.25, -1.7, 0), (x + 0.25, 1.7, 0.12))
    # pile de buches : 6 colonnes x 7 rangs, decalees ; tubes d'ecorce et bouts de bois coupe
    r = 0.34
    for row in range(7):
        n = 6 if row % 2 == 0 else 5
        z = 0.3 + r + row * 0.6
        for i in range(n):
            x = -2.9 + (0.5 if row % 2 else 0.0) + i * 1.16 + 0.08 * math.sin(row * 3 + i)
            a.cyl("Bark", r, 3.1, (x, 1.45, z), rot=(R(90), 0, 0), seg=6, caps=False)
            endcap(a, (x, 1.46, z), r * 0.96)
    a.bx("Bark", (-3.3, -1.6, 0.3), (3.3, 1.2, 4.4))
    # billot, hache, buches au sol
    a.cyl("Bark", 0.75, 1.4, (5.6, 2.2, 0), seg=8)
    a.cyl("EndGrain", 0.72, 0.04, (5.6, 2.2, 1.4), seg=8)
    a.beam("WoodLight", (5.45, 2.1, 1.45), (5.0, 2.7, 3.0), 0.14, 0.14)
    a.box("Iron", (0.7, 0.12, 0.45), (5.5, 2.05, 1.55), rot=(0, 0, R(-35)))
    for k, (x, y, rz) in enumerate(((4.6, 3.2, 70), (6.5, 3.4, 20), (5.2, 3.9, -40))):
        a.cyl("Bark", 0.3, 1.4, (x, y, 0.3), rot=(R(90), 0, R(rz)), seg=6)
    a.bx("SnowShade", (4.2, 0.6, 0), (7.0, 4.2, 0.12), bevel=0.05, smooth=True)
    c = V.Cols()
    c.add("Body", (-4.1, -2.0, 0), (4.1, 1.95, zb))
    c.add("Block", (4.85, 1.45, 0), (6.35, 2.95, 1.4))
    return dict(cols=c, markers={"Axe": ((5.5, 2.05, 1.6), None)},
                groups_doc=["Bûcher ouvert (planche 81, « bois empilé ») : abri en appentis 8 × 4 (poteaux, sablières, jambes "
                            "de force), toit de planches enneigé descendant vers l'avant avec glaçons, fond en planches, "
                            "plancher à lattes, pile de 39 bûches (bouts de bois coupé `_EndGrain`), billot à hache et 3 "
                            "bûches au sol à droite. Se pose seul ou contre un pignon (fond côté +Z Roblox)."])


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
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitStreet", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Lamp_Classic", b_lamp_classic, 1600, "lampadaire classique à bannière (planche 17, modèle 1)")
add("Lamp_Double", b_lamp_double, 2000, "lampadaire à double lanterne (planche 17, modèle 2)")
add("Lamp_Alpine", b_lamp_alpine, 1600, "lampadaire alpin à potence (planche 17, modèle 3)")
add("Lamp_Low", b_lamp_low, 700, "lampadaire bas de chemin (planche 51)")
add("Planter_Long", b_planter_long, 1600, "bac à fleurs long, plaque vierge (planche 18)")
add("Planter_Square", b_planter_square, 1000, "bac à fleurs carré (planche 18)")
add("Bench_Cast", b_bench_cast, 1400, "banc à joues de fonte (planche 18)")
add("Bin_Wood", b_bin_wood, 900, "poubelle en douelles (planche 18)")
add("Path_Straight_8", b_path_straight, 600, "dalle de chemin enneigée 8 × 8 (planche 51)")
add("Path_Paved_8", b_path_paved, 600, "dalle pavée dégagée 8 × 8 (planches 17, 77, 82)")
add("Path_Curve_8", b_path_curve, 900, "dalle de virage 12 × 12 (planche 51)")
add("Path_Cross_8", b_path_cross, 1200, "croisement 16 × 16 (planche 51)")
add("Curb_Snow_8", b_curb_snow, 300, "bordure de neige, module 8 (planche 51)")
add("Wall_Stone_8", b_wall_stone, 400, "muret de pierre, module 8 (planche 51)")
add("Steps_Stone_5", b_steps_stone, 1000, "escalier de pierre de 5 marches (planche 51)")
add("Bridge_Stone", b_bridge, 6000, "pont de pierre à lanternes (planche 82)")
add("Torrent_16", b_torrent, 2000, "torrent gelé, module 16 (planche 82)")
add("Mailbox_A", b_mailbox, 700, "boîte aux lettres, numéro vierge (planche 81)")
add("WoodShed_A", b_woodshed, 2500, "bûcher ouvert, bois empilé, billot (planche 81)")


# =========================================================================================================
def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    kit = {}
    for short in ("house_a", "house_b", "fence_rail_8", "fence_pillar_stone"):
        rel = f"assets/models/kit_village/{short}.fbx"
        if os.path.exists(os.path.join(root, rel)):
            kit[short] = S.import_fbx_piece(root, rel, coll)
            for o in kit[short]:
                o.hide_render = True
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        objs = by.get(src) or kit.get(src) or []
        copies.extend(S.place_copy(objs, coll, (x, y, z), rz))

    # rue nord-sud : dalles pavees et enneigees en alternance, croisement, virage vers le pont
    for i, y in enumerate((-36, -28, -20, -12)):
        put("Path_Paved_8" if i % 2 else "Path_Straight_8", 0, y)
    put("Path_Cross_8", 0, -2)
    for i, x in enumerate((12, 20)):
        put("Path_Straight_8", x, -2, rz=90)
    put("Path_Straight_8", 0, 10)
    put("Path_Curve_8", 6, 20, rz=180)
    put("house_a", -20, -22, rz=-90)
    put("house_b", -20, 4, rz=-90)
    put("Lamp_Classic", -5.5, -30)
    put("Lamp_Double", 5.6, -14)
    put("Lamp_Alpine", -5.6, 4, rz=180)
    put("Lamp_Low", 5.2, 8)
    put("Planter_Long", -6.5, -17, rz=-90)
    put("Planter_Square", 6.3, -34)
    put("Bench_Cast", -7.0, -26, rz=-90)
    put("Bin_Wood", -6.8, -31)
    put("Wall_Stone_8", 9.0, 12, rz=90)
    put("Wall_Stone_8", 9.0, 20, rz=90)
    put("Curb_Snow_8", 12, 3.0)
    put("Curb_Snow_8", 20, 3.0)
    put("Mailbox_A", -9.2, -11, rz=-90)
    put("WoodShed_A", 30, -9, rz=180)
    put("Steps_Stone_5", 14.0, -18, rz=-90)
    # pont sur le torrent (rendu : pivot au sol, les berges du torrent montent a 5 studs)
    put("Torrent_16", 36, 30)
    put("Torrent_16", 36, 46)
    put("Torrent_16", 36, 14)
    put("Bridge_Stone", 36, 30)
    for x, y in ((1.5, -26), (-1.5, -6), (24, 30), (8, -22)):
        copies.extend(V.person(coll, x, y))
    S.render_view(sc, (-30, -40, 0), (48, 50, 14), out, res=(2000, 1200), samples=48, direction=(0.9, 0.75, 0.85), lens=35,
                  zoom=1.2)
    for c in copies:
        bpy.data.objects.remove(c)
    for objs in kit.values():
        for o in objs:
            bpy.data.objects.remove(o)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"], extra_alpha={"Water": 0.55})
        for o in b["objs"]:
            if o.name.endswith("_Ice"):
                o.data.materials[0] = V.simple_mat("M_Ice_prev", "B4D7EC", 0.1, alpha=0.8)
            if o.name.endswith("_Light"):
                o.data.materials[0] = V.simple_mat("M_Light_glow", "FFB65C", 0.3, emit=2.0)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "kf_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 5, os.path.join(mdir, "kit_street_sheet.png"))
    print(f"SHEET kit_street_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_street_rue.png"))
    print("SHEET kit_street_rue.png 2000x1200", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_street_sheet.png", f"assets/models/{CAT}/kit_street_rue.png"]


models = V.run_pipeline(root, "model_kit_street.py", CAT, "Kit de la rue du village (lot F)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit de la rue (lot F)",
                        category=CAT, fiche_prefix="import", finish_prefix="finish")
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
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot)."]
    pose = ["- Pivot au centre, au sol ; l'avant (bannière, plaque, porte de la boîte, ouverture du bûcher) regarde −Z Roblox.",
            "- **Dalles de chemin** : module de 8 studs, 0,3 d'épaisseur (bordures 0,45). Droite et pavée : 8 × 8, raccords "
            "`Snap_F` / `Snap_B`. Virage : 12 × 12, raccords `Snap_A` / `Snap_B`. Croisement : 16 × 16, 4 raccords. Les "
            "dalles se posent sur le terrain aplani (aucune pièce sous le sol).",
            "- **Muret, bordure** : module de 8, `Snap_L` / `Snap_R` comme les clôtures du kit n° 1.",
            "- **Escalier de pierre** : pivot au bord haut (comme `MET_KitV_Steps_Stone`), 5 studs de dénivelé ; collisions = "
            "5 marches pleines + 2 joues.",
            "- **Pont** : pivot au fond du torrent, rives 5 studs plus haut (`Bank_W`, `Bank_E`) ; poser `Torrent_16` au même "
            "pivot (même hauteur de rives), en enfilade selon Z Roblox.",
            "- **Lumières** : lanternes en Neon (`_Light`) ; aucune PointLight dans les modèles, repères `Light*` pour le code "
            "(quota de lumières, DEC-082).",
            "- **Vierge** (DEC-050) : bannières `_Sign_Fabric`, plaque du bac `_Sign_WoodDark`, numéro de la boîte aux lettres "
            "`_Sign_WoodDark` : SurfaceGui posé par le jeu aux repères `Sign` / `Sign_Back`."]
    combos = ["- **Rue du village** (voir `kit_street_rue.png`) : dalles droites et pavées en alternance, croisement, virage, "
              "lampadaires des 3 modèles en quinconce tous les 12 à 16 studs, bacs devant les maisons, banc et poubelle "
              "ensemble, muret et bordure le long des jardins, boîte aux lettres et bûcher près des maisons du kit n° 1.",
              "- **Entrée de maison** : `Steps_Stone_5` vers une terrasse haute, deux `Planter_Square` de part et d'autre, "
              "`Lamp_Low` au pied, `Mailbox_A` sur la clôture.",
              "- **Pont et torrent** : `Bridge_Stone` + 3 `Torrent_16` (48 studs de rivière), dalles pavées dans l'axe du tablier, "
              "`Lamp_Alpine` aux têtes de pont.",
              "- **Paliers** : ces pièces sont de palier 2 et 3 (village) ; au palier 1 (DEC-077) les dalles enneigées et les "
              "bordures restent valables (bois et pierre uniquement), sans bannière."]
    ps5 = ["- Une MeshPart par matière ; bois et pierre texturés par les SurfaceAppearance déjà envoyées : aucune nouvelle image.",
           "- Les pièces les plus répétées sont les dalles (~430 triangles), bordures et murets (≤ 300) ; le pont et le bûcher "
           "sont des pièces uniques.",
           "- Banc et poubelle de la planche 18 remplacent avantageusement le banc P1 et la poubelle P2 (plus fidèles, budget "
           "comparable)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot F de `docs/reports/art-inventaire-planches-2026-12-09.md` ; priorité du "
         "créateur : agrandir et améliorer le village (DEC-084).",
         "", "Planches suivies (`assets/references/objets/`) : **17** (3 lampadaires), **18** (bac à fleurs, banc, poubelle), "
         "**51** (dalles, bordure, muret, escalier de pierre, lampadaire bas), **82** (pont de pierre, torrent gelé), **81** "
         "(boîte aux lettres, bûcher). Le nom et le logo de station des planches sont remplacés par des surfaces vierges (DEC-050).",
         "", "Planches de contrôle : `assets/models/kit_street/kit_street_sheet.png` (objets étiquetés, avatar de 5 studs) et "
         "`kit_street_rue.png` (rue composée avec deux maisons du kit n° 1, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Ressources gratuites (DEC-083) : les packs déjà téléchargés (Kenney Holiday et Furniture) n'ont ni pont, ni "
          "lampadaire alpin, ni dalle pavée ; tout est modélisé. Aucun téléchargement.",
          "Les clôtures, le portillon, le pilier de pierre et l'escalier de bois de la planche 51 existent déjà dans le kit n° 1 "
          "(`MET_KitV_Fence_*`, `Fence_Pillar_Stone`, `Stairs_Wood`) : non refaits.",
          "Pont : le relief des rives (terrain) n'est pas modélisé ; l'eau ne coule pas (texture fixe) : écume et courant = "
          "particules du code au repère `Flow`. L'intrados n'a pas de collision.",
          "Volutes de fer forgé en segments droits (10 à 12 par volute) ; houx et baies stylisés ; bûches hexagonales."]
d = dict(title="Kit de la rue du village (lot F)", script="model_kit_street.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_street_sheet.png", f"assets/models/{CAT}/kit_street_rue.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-street-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
