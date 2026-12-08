# model_v1_treehouse.py : cabane dans les arbres de la V1 en 2 etapes (docs/design/CONTENU_V1.md §3.4, D9, lot V1-0, DEC-066).
# Proprietaire : art-blender-artist. Meme methode que l'ecole et le bar d'altitude (village_kit, boite commune `_Anchor`,
# etapes qui s'empilent). References : planche 14b (usure, forme, echelle : vieille cabane de planches, avatar pour
# l'echelle) avec le rendu et la lumiere chaude de la planche 14 (consigne du createur, assets/references/objets/README.md).
#   Etape 1 « Plateforme et echelle » : 3 sapins dont les troncs portent la plateforme (poutres boulonnees, jambes de
#            force), poteau d'angle avant droit, platelage, garde-corps enneige, echelle de corde (TrussPart pour grimper),
#            chantier de la cabane : 4 poteaux d'angle, pile de planches, palan et seau (groupe `Worksite`, cache par le
#            code a l'etape 2), lanterne de chantier.
#   Etape 2 « Cabane, toit et lanterne » : cabane de vieilles planches sombres VISITABLE (porte ouverte, interieur creux),
#            toit a 40° tres enneige et glacons, fenetre chaude, lanterne allumee pres de la porte, conduit du poele (fumee),
#            interieur : poele, coffre de rangement, table du « chocolat d'Emile » (casserole et 2 tasses), tabouret,
#            tapis, lanterne pendue ; buches et tonneau sur la terrasse. Reperes : apparition, coffre, chocolat, zone
#            « dans la cabane ».
# Usage : blender --background --factory-startup --python tools/blender/model_v1_treehouse.py -- <racine> [--no-render]
# Repere COMMUN (studs, Blender) : origine = centre de l'emprise Treehouse_A/B/C (24 x 24 studs), au sol ; facade vers +Y
#   Blender = -Z Roblox. La bande avant au sol (y de 4 a 12, x de -4 a 4) reste libre : place de la plaque 8 x 8.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

BOX = ((-12.0, -12.0, 0.0), (12.0, 12.0, 46.0))
DZ = 11.0                                              # dessus du platelage (3,1 m)
PX0, PX1, PY0, PY1 = -10.0, 10.0, -10.0, 4.6           # plateforme 20 x 14,6
TRUNKS = [(-8.4, -8.4), (8.4, -8.0), (-8.4, 3.4)]      # 3 sapins porteurs
STILT = (8.6, 3.6)                                     # poteau d'angle avant droit
CROWN_Z = 25.0                                         # bas des couronnes (au-dessus du faitage)
LAD_X0, LAD_X1 = 5.8, 7.4                              # echelle de corde (ouverture du garde-corps 5,2 a 8,0)
GAP0, GAP1 = 5.2, 8.0
CX0, CX1, CY0, CY1 = -6.0, 4.0, -7.5, 0.5              # cabane 10 x 8 (etape 2)
WT = 0.45                                              # epaisseur des murs
EAVE, PITCH, OV = DZ + 7.5, 40.0, 0.9
TANP = math.tan(R(PITCH))
CCX, CCY = (CX0 + CX1) / 2, (CY0 + CY1) / 2
DOOR = (0.4, 3.0, 6.9)                                 # centre x, largeur, hauteur
WIN = (-3.6, 2.2, 2.4, DZ + 3.0)                       # centre x, largeur, hauteur, bas


def roof_z(x):
    return EAVE + TANP * ((CX1 - CX0) / 2 - abs(x - CCX))


def fir(a, x, y, h_top=44.0, r0=3.4, tiers=5, seed=0.0):
    """Sapin porteur : tronc nu jusqu'a CROWN_Z (branches basses coupees), couronne dentelee a etages enneiges."""
    a.cyl("Bark", 0.72, h_top - 2.0, (x, y, 0.0), seg=8, r2=0.18)
    for k, (zz, ang) in enumerate(((6.5, 0.6), (17.5, 2.4), (21.5, 4.3))):      # moignons de branches coupees
        d = Vector((math.cos(ang + seed), math.sin(ang + seed), 0.18))
        p0 = Vector((x, y, zz))
        a.beam("Bark", tuple(p0), tuple(p0 + d * 1.4), 0.22, 0.22)
    span = h_top - CROWN_Z
    for k in range(tiers):
        t = k / tiers
        r = r0 * (1.0 - 0.72 * t)
        z0 = CROWN_Z + span * t * 0.92
        h = span * 0.34
        tw = seed + k * 0.37
        a.cone("Fir", r, h, (x, y, z0), seg=12, star=0.24, twist=tw)
        a.cone("Snow", r * 0.82, h * 0.5, (x, y, z0 + h * 0.36), seg=12, star=0.24, twist=tw)
    a.cone("Snow", 0.5, 1.2, (x, y, h_top - 1.2), seg=6)


def rail_run(a, cols, name, p0, p1, z, post_every=3.0):
    (x0, y0), (x1, y1) = p0, p1
    L = math.hypot(x1 - x0, y1 - y0)
    n = max(1, round(L / post_every))
    for k in range(n + 1):
        t = k / n
        px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        a.bx("Timber", (px - 0.2, py - 0.2, z), (px + 0.2, py + 0.2, z + 3.4), grain=(0, 0, 1))
    a.beam("WoodLight", (x0, y0, z + 3.2), (x1, y1, z + 3.2), 0.3, 0.26)
    a.beam("WoodLight", (x0, y0, z + 1.7), (x1, y1, z + 1.7), 0.18, 0.18)
    a.beam("Snow", (x0, y0, z + 3.43), (x1, y1, z + 3.43), 0.36, 0.2)
    cols.add(name, (min(x0, x1) - 0.25, min(y0, y1) - 0.25, z), (max(x0, x1) + 0.25, max(y0, y1) + 0.25, z + 3.6))


# ------------------------------------------------------------------------------------------------ etape 1
def build_tree1(a):
    cols, markers = V.Cols(), {}
    for i, (x, y) in enumerate(TRUNKS):
        fir(a, x, y, h_top=44.0 - i * 1.5, seed=i * 1.3)
        V.drift(a, (x + 0.3, y - 0.2, 0.0), (2.0, 1.8, 0.7), sub=1)
        cols.add(f"Trunk_{i + 1}", (x - 0.6, y - 0.6, 0.0), (x + 0.6, y + 0.6, CROWN_Z))
    # poteau d'angle avant droit sur socle de pierre, jambes de force
    sx, sy = STILT
    a.bx("Stone", (sx - 0.7, sy - 0.7, 0.0), (sx + 0.7, sy + 0.7, 0.6), bevel=0.06)
    a.bx("Timber", (sx - 0.4, sy - 0.4, 0.6), (sx + 0.4, sy + 0.4, DZ - 0.45), grain=(0, 0, 1))
    cols.add("Stilt", (sx - 0.45, sy - 0.45, 0.0), (sx + 0.45, sy + 0.45, DZ - 0.45))
    # poutres maitresses (boulonnees aux troncs, plaques de fer), solives, platelage de planches
    zb0, zb1 = DZ - 1.45, DZ - 0.45
    for (xa, xb, y) in ((PX0 + 0.2, PX1 - 0.2, TRUNKS[0][1]), (PX0 + 0.2, PX1 - 0.2, 3.5)):
        a.bx("Timber", (xa, y - 0.35, zb0), (xb, y + 0.35, zb1), grain=(1, 0, 0))
    for (x, y) in TRUNKS + [STILT]:
        yb = TRUNKS[0][1] if y < 0 else 3.5
        side = 1 if y < yb + 0.01 else -1
        a.bx("Iron", (x - 0.55, yb - 0.5, zb0 - 0.1), (x + 0.55, yb + 0.5, zb1 + 0.05))
        a.cyl("Iron", 0.13, 1.3, (x - 0.3, yb - 0.65, zb0 + 0.5), rot=(R(-90), 0, 0), seg=6)
    # jambes de force : tronc -> poutre (2 par tronc) et poteau -> poutre
    for (x, y) in TRUNKS + [STILT]:
        yb = TRUNKS[0][1] if y < 0 else 3.5
        for dx in (-1, 1):
            if abs(x + dx * 3.2) > PX1 - 0.3:
                continue
            a.beam("Timber", (x + dx * 0.4, yb, DZ - 4.6), (x + dx * 3.2, yb, zb0 + 0.1), 0.34, 0.34)
    # solives le long de Y, platelage (planches le long de X)
    x = PX0 + 0.5
    while x <= PX1 - 0.4:
        a.bx("Timber", (x - 0.22, PY0 + 0.1, zb1), (x + 0.22, PY1 - 0.1, DZ - 0.25), grain=(0, 1, 0))
        x += 2.4
    a.bx("WoodDark", (PX0, PY0, DZ - 0.25), (PX1, PY1, DZ), grain=(1, 0, 0))
    a.bx("Timber", (PX0 - 0.1, PY1 - 0.05, DZ - 0.65), (PX1 + 0.1, PY1 + 0.15, DZ + 0.08), grain=(1, 0, 0))   # rive avant
    a.bx("Timber", (PX0 - 0.1, PY0 - 0.15, DZ - 0.65), (PX1 + 0.1, PY0 + 0.05, DZ + 0.08), grain=(1, 0, 0))
    for xx in (PX0, PX1):
        a.bx("Timber", (xx - 0.15, PY0, DZ - 0.65), (xx + 0.15, PY1, DZ + 0.08), grain=(0, 1, 0))
    cols.add("Deck", (PX0, PY0, DZ - 0.7), (PX1, PY1, DZ))
    # garde-corps : arriere, gauche, droite, avant (ouverture de l'echelle)
    rail_run(a, cols, "Rail_B", (PX0 + 0.2, PY0 + 0.2), (PX1 - 0.2, PY0 + 0.2), DZ)
    rail_run(a, cols, "Rail_L", (PX0 + 0.2, PY0 + 0.2), (PX0 + 0.2, PY1 - 0.2), DZ)
    rail_run(a, cols, "Rail_R", (PX1 - 0.2, PY0 + 0.2), (PX1 - 0.2, PY1 - 0.2), DZ)
    rail_run(a, cols, "Rail_F1", (PX0 + 0.2, PY1 - 0.2), (GAP0, PY1 - 0.2), DZ)
    rail_run(a, cols, "Rail_F2", (GAP1, PY1 - 0.2), (PX1 - 0.2, PY1 - 0.2), DZ, post_every=2.0)
    # echelle de corde : 2 cordes nouees a la rive, barreaux de bois, piquet d'amarrage au sol
    yl = PY1 + 0.35
    for xr in (LAD_X0, LAD_X1):
        a.beam("Rope", (xr, yl - 0.1, DZ + 0.2), (xr, yl + 0.05, 0.35), 0.14, 0.14)
        a.cyl("Rope", 0.24, 0.5, (xr, yl - 0.25, DZ - 0.5), seg=6)                     # noeud sur la rive
    k = 0
    z = DZ - 1.25
    while z > 0.6:
        t = (DZ + 0.2 - z) / (DZ - 0.15)
        a.bx("WoodLight", (LAD_X0 - 0.12, yl - 0.1 + 0.15 * t, z - 0.11), (LAD_X1 + 0.12, yl + 0.12 + 0.15 * t, z + 0.11),
             grain=(1, 0, 0))
        z -= 1.15
        k += 1
    a.bx("WoodLight", (LAD_X0 - 0.15, yl + 0.1, 0.0), (LAD_X1 + 0.15, yl + 0.45, 0.45))                       # piquet
    cols.add("LadderTruss", ((LAD_X0 + LAD_X1) / 2 - 1.0, PY1, 0.0), ((LAD_X0 + LAD_X1) / 2 + 1.0, PY1 + 2.0, 12.0), truss=True)
    # chantier de la cabane : 4 poteaux d'angle (gardes dans les murs de l'etape 2)
    for x in (CX0 + 0.3, CX1 - 0.3):
        for y in (CY0 + 0.3, CY1 - 0.3):
            a.bx("Timber", (x - 0.3, y - 0.3, DZ), (x + 0.3, y + 0.3, EAVE - 0.3), grain=(0, 0, 1))
    a.group = "Worksite"                               # retire par le code a l'etape 2
    for j in range(5):                                 # pile de planches sur la plateforme
        a.bx("WoodLight", (-4.8, -6.2 + (j % 2) * 0.12, DZ + j * 0.28), (2.2, -4.6 + (j % 2) * 0.12, DZ + 0.26 + j * 0.28),
             grain=(1, 0, 0))
    a.bx("Snow", (-4.7, -6.1, DZ + 1.4), (2.1, -4.6, DZ + 1.6), bevel=0.06, smooth=True)
    for sgn in (-1, 1):                                # chevalet
        a.beam("Timber", (-2.0 + sgn * 0.9, -2.0, DZ), (-2.0 + sgn * 0.4, -2.0, DZ + 2.0), 0.18, 0.18)
        a.beam("Timber", (-2.0 + sgn * 0.9, -0.6, DZ), (-2.0 + sgn * 0.4, -0.6, DZ + 2.0), 0.18, 0.18)
    a.bx("WoodLight", (-2.7, -2.3, DZ + 2.0), (-1.3, -0.3, DZ + 2.25), grain=(0, 1, 0))
    tx, ty = TRUNKS[1]                                 # palan : bras de bois sur le sapin droit, corde, seau
    arm0, arm1 = Vector((tx - 0.5, ty + 0.4, 20.5)), Vector((tx - 0.5, ty + 5.2, 21.2))
    a.beam("Timber", tuple(arm0), tuple(arm1), 0.3, 0.3)
    a.beam("Timber", (tx - 0.5, ty + 0.4, 18.0), tuple(arm0.lerp(arm1, 0.45)), 0.22, 0.22)
    a.cyl("Iron", 0.35, 0.3, (arm1.x - 0.15, arm1.y, arm1.z - 0.5), rot=(0, R(90), 0), seg=8)
    a.beam("Rope", (arm1.x, arm1.y, arm1.z - 0.8), (arm1.x, arm1.y, 4.2), 0.08, 0.08)
    a.cyl("Iron", 0.6, 1.1, (arm1.x, arm1.y, 3.0), seg=8, r2=0.72)
    a.beam("Iron", (arm1.x - 0.68, arm1.y, 4.1), (arm1.x + 0.68, arm1.y, 4.1), 0.06, 0.06)
    a.beam("Rope", (arm1.x + 0.3, arm1.y, 4.1), (tx + 0.6, ty + 0.9, 1.2), 0.08, 0.08)    # corde de rappel
    for j in range(3):                                 # planches au sol sous la plateforme
        a.bx("WoodLight", (-1.0 + j * 0.15, -7.5, j * 0.3), (6.0 + j * 0.15, -6.2, 0.28 + j * 0.3), grain=(1, 0, 0))
    a.group = None
    # lanterne de chantier pendue au sapin avant gauche
    lx, ly = TRUNKS[2]
    a.beam("Iron", (lx + 0.5, ly, DZ + 6.6), (lx + 1.6, ly, DZ + 6.6), 0.1, 0.1)
    markers["Lights_1"] = (V.lantern(a, (lx + 1.6, ly, DZ + 4.95), s=0.8), None)
    # neige : congeres au sol, neige sur la plateforme (bords)
    for c, s in (((2.0, -11.0, 0.0), (3.2, 1.0, 0.6)), ((-11.0, -1.0, 0.0), (1.0, 3.0, 0.6)),
                 ((PX1 - 1.4, PY0 + 1.6, DZ), (1.2, 1.4, 0.35)), ((PX0 + 1.5, PY1 - 1.3, DZ), (1.3, 1.0, 0.3))):
        V.drift(a, c, s, sub=1)
    markers["LadderBottom"] = (((LAD_X0 + LAD_X1) / 2, PY1 + 1.6, 0.0), (0, -1, 0))
    markers["LadderTop"] = (((LAD_X0 + LAD_X1) / 2, PY1 - 1.0, DZ), (0, 1, 0))
    markers["Platform"] = ((CCX, 2.4, DZ), (0, 1, 0))
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(24.0, 46.0, 24.0), attrs={"Stage": 1},
                groups_doc=["**3 sapins porteurs** (troncs nus jusqu'à 25 studs, moignons de branches coupées, couronnes "
                            "dentelées à 5 étages enneigés, sommets à 44, 42,5 et 41 studs) et un poteau d'angle avant droit "
                            "sur socle de pierre ; la plateforme (20 × 14,6 studs, platelage à **11 studs**, 3,1 m) repose "
                            "sur deux poutres maîtresses boulonnées aux troncs (plaques de fer) avec jambes de force.",
                            "Garde-corps enneigé sur les 4 côtés, ouvert à l'avant droit (x de 5,2 à 8) pour l'**échelle de "
                            "corde** (cordes `Rope`, barreaux de bois, piquet d'amarrage) ; collision `LadderTruss` = "
                            "**TrussPart** invisible 2 × 12 × 2 (l'avatar grimpe) ; repères `LadderBottom`, `LadderTop`.",
                            "Chantier : 4 poteaux d'angle de la cabane (repris dans les murs de l'étape 2) ; pièces "
                            "`MET_Treehouse_1_Worksite_*` (pile de planches et chevalet sur la plateforme, palan et seau sur le "
                            "sapin droit, planches au sol) : **le code les cache à l'étape 2** ; lanterne de chantier `Lights_1` "
                            "pendue au sapin avant gauche.",
                            "`Platform` : milieu de la terrasse avant (où le joueur arrive en haut de l'échelle)."])


# ------------------------------------------------------------------------------------------------ etape 2
def wall_y(a, key, y0, y1, x0, x1, z0, z1, holes, cols, name):
    """Mur plein le long de X (epaisseur y0..y1) avec ouvertures (xa, xb, za, zb) : bandes verticales et linteaux.
    Ajoute une Part de collision par bande pleine."""
    xs = sorted({x0, x1} | {h[0] for h in holes} | {h[1] for h in holes})
    k = 0
    for xa, xb in zip(xs[:-1], xs[1:]):
        cut = [h for h in holes if h[0] <= xa + 1e-6 and h[1] >= xb - 1e-6]
        spans = [(z0, z1)] if not cut else [(z0, cut[0][2]), (cut[0][3], z1)]
        for za, zb in spans:
            if zb - za < 1e-3:
                continue
            a.bx(key, (xa, y0, za), (xb, y1, zb), grain=(1, 0, 0))
            k += 1
            cols.add(f"{name}_{k}", (xa, y0, za), (xb, y1, zb))


def ring_y(a, key, x0, x1, z0, z1, y0, y1, t=0.25):
    """Encadrement (4 boites) autour d'une ouverture d'un mur le long de X."""
    a.bx(key, (x0 - t, y0, z0 - t), (x0, y1, z1 + t))
    a.bx(key, (x1, y0, z0 - t), (x1 + t, y1, z1 + t))
    a.bx(key, (x0, y0, z0 - t), (x1, y1, z0), grain=(1, 0, 0))
    a.bx(key, (x0, y0, z1), (x1, y1, z1 + t), grain=(1, 0, 0))


def build_tree2(a):
    cols, markers = V.Cols(), {}
    dx, dw, dh = DOOR
    wx, ww, wh, wz = WIN
    # murs de vieilles planches (facade et arriere le long de X, cotes le long de Y), cabane creuse
    wall_y(a, "WoodDark", CY1 - WT, CY1, CX0, CX1, DZ, EAVE, [(dx - dw / 2, dx + dw / 2, DZ, DZ + dh),
                                                          (wx - ww / 2, wx + ww / 2, wz, wz + wh)], cols, "WallF")
    wall_y(a, "WoodDark", CY0, CY0 + WT, CX0, CX1, DZ, EAVE, [], cols, "WallB")
    for i, (xa, xb) in enumerate(((CX0, CX0 + WT), (CX1 - WT, CX1))):
        holes = [(-5.0, -2.6, DZ + 3.2, DZ + 5.2)] if i == 1 else []
        ys = sorted({CY0 + WT, CY1 - WT} | {h[0] for h in holes} | {h[1] for h in holes})
        for ya, yb in zip(ys[:-1], ys[1:]):
            cut = [h for h in holes if h[0] <= ya + 1e-6 and h[1] >= yb - 1e-6]
            spans = [(DZ, EAVE)] if not cut else [(DZ, cut[0][2]), (cut[0][3], EAVE)]
            for za, zb in spans:
                a.bx("WoodDark", (xa, ya, za), (xb, yb, zb), grain=(0, 1, 0))
                cols.add(f"Wall{'LR'[i]}_{len(cols)}", (xa, ya, za), (xb, yb, zb))
    # poteaux d'angle, lisse basse, sabliere, couvre-joints verticaux (planches usees, inegales)
    for x in (CX0, CX1):
        for y in (CY0, CY1):
            a.bx("Timber", (x - 0.32, y - 0.32, DZ), (x + 0.32, y + 0.32, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((CY0 - 0.12, CY0 + 0.05), (CY1 - 0.05, CY1 + 0.12)):
        a.bx("Timber", (CX0 - 0.1, y0, EAVE - 0.4), (CX1 + 0.1, y1, EAVE), grain=(1, 0, 0))
        a.bx("Timber", (CX0 - 0.1, y0, DZ), (CX1 + 0.1, y1, DZ + 0.45), grain=(1, 0, 0))
    for x in (CX0 - 0.12, CX1 + 0.12):
        a.bx("Timber", (x - 0.06, CY0, EAVE - 0.4), (x + 0.06, CY1, EAVE), grain=(0, 1, 0))
    # pignons (toit a deux pans, faitage selon Y : pignon vers la terrasse comme la planche 14b), rives, glacons
    ridge = a.gable_roof(CX1 - CX0, CY1 - CY0, EAVE, PITCH, overhang=OV, thick=0.4, snow=1.1, ridge_axis="Y", cx=CCX, cy=CCY,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - TANP * OV
    for yy in (CY1 + OV - 0.1, CY0 - OV + 0.1):
        for s in (-1, 1):
            a.beam("Timber", (CCX + s * ((CX1 - CX0) / 2 + OV), yy, eave_z + 0.2), (CCX, yy, roof_z(CCX) + 0.25), 0.22, 0.5)
    for s in (-1, 1):
        V.icicles_y(a, CY0 - OV + 0.3, CY1 + OV - 0.3, CCX + s * ((CX1 - CX0) / 2 + OV - 0.15), eave_z + 0.05, 8, hmax=1.3,
                    seed=s * 1.9)
    # facade : chambranle et porte ouverte (vantail rabattu a l'interieur), pentures rouillees, fenetre chaude
    a.bx("Timber", (dx - dw / 2 - 0.3, CY1 - 0.05, DZ), (dx - dw / 2, CY1 + 0.15, DZ + dh + 0.3), grain=(0, 0, 1))
    a.bx("Timber", (dx + dw / 2, CY1 - 0.05, DZ), (dx + dw / 2 + 0.3, CY1 + 0.15, DZ + dh + 0.3), grain=(0, 0, 1))
    a.bx("Timber", (dx - dw / 2 - 0.3, CY1 - 0.05, DZ + dh), (dx + dw / 2 + 0.3, CY1 + 0.15, DZ + dh + 0.35), grain=(1, 0, 0))
    a.bx("WoodLight", (dx - dw / 2 - 0.2, CY1 - WT, DZ), (dx + dw / 2 + 0.2, CY1 + 0.35, DZ + 0.15), grain=(1, 0, 0))  # seuil
    lx = dx + dw / 2 - 0.1                                                       # gond cote droit, vantail ouvert a 100°
    a.box("Timber", (dw - 0.1, 0.22, dh - 0.15), (lx - 0.2, CY1 - WT - (dw - 0.1) / 2 - 0.05, DZ + dh / 2), rot=(0, 0, R(90)),
          grain=(0, 0, 1))
    for zz in (DZ + 1.0, DZ + dh - 1.2):
        a.bx("Rust", (lx - 0.36, CY1 - WT - 1.8, zz), (lx - 0.28, CY1 - WT - 0.1, zz + 0.2))
    ring_y(a, "Timber", wx - ww / 2, wx + ww / 2, wz, wz + wh, CY1 - 0.02, CY1 + 0.18)
    a.bx("Glass", (wx - ww / 2, CY1 - 0.3, wz), (wx + ww / 2, CY1 - 0.15, wz + wh))
    a.bx("WoodLight", (wx - 0.07, CY1 - 0.15, wz), (wx + 0.07, CY1 + 0.02, wz + wh))
    a.bx("WoodLight", (wx - ww / 2, CY1 - 0.15, wz + wh / 2 - 0.07), (wx + ww / 2, CY1 + 0.02, wz + wh / 2 + 0.07))
    a.bx("WoodLight", (wx - ww / 2 - 0.4, CY1, wz - 0.4), (wx + ww / 2 + 0.4, CY1 + 0.5, wz - 0.15))
    a.bx("Snow", (wx - ww / 2 - 0.3, CY1 + 0.02, wz - 0.15), (wx + ww / 2 + 0.3, CY1 + 0.48, wz + 0.02), bevel=0.05, smooth=True)
    # fenetre du cote droit (vue depuis l'echelle), sans volet
    sx0, sx1, sz0, sz1 = -5.0, -2.6, DZ + 3.2, DZ + 5.2
    for (y0, y1, z0, z1) in ((sx0 - 0.25, sx0, sz0 - 0.25, sz1 + 0.25), (sx1, sx1 + 0.25, sz0 - 0.25, sz1 + 0.25),
                             (sx0, sx1, sz0 - 0.25, sz0), (sx0, sx1, sz1, sz1 + 0.25)):
        a.bx("Timber", (CX1 - 0.02, y0, z0), (CX1 + 0.18, y1, z1))
    a.bx("Glass", (CX1 - 0.3, sx0, sz0), (CX1 - 0.15, sx1, sz1))
    a.bx("WoodLight", (CX1 - 0.15, (sx0 + sx1) / 2 - 0.07, sz0), (CX1 + 0.02, (sx0 + sx1) / 2 + 0.07, sz1))
    a.bx("Snow", (CX1 + 0.02, sx0 - 0.2, sz0 - 0.3), (CX1 + 0.45, sx1 + 0.2, sz0 - 0.1), bevel=0.05, smooth=True)
    # usure : planches de rapiecage clouees en biais, planche pendante, fenetre de grenier sur le pignon
    for (p0, p1) in (((CX0 + 0.4, CY1 + 0.08, DZ + 1.0), (CX0 + 2.0, CY1 + 0.08, DZ + 2.6)),
                     ((CX1 + 0.08, CY0 + 1.0, DZ + 5.4), (CX1 + 0.08, CY0 + 3.2, DZ + 6.2))):
        a.beam("WoodLight", p0, p1, 0.9, 0.1)
    a.bx("WoodLight", (CX0 - 0.12, CY0 + 2.0, DZ + 0.8), (CX0 - 0.02, CY0 + 2.8, DZ + 4.6), rot=(R(6), 0, 0))
    gy = CY1 + 0.02
    a.bx("Timber", (CCX - 0.9, gy, EAVE + 0.9), (CCX + 0.9, gy + 0.16, EAVE + 2.6))
    a.bx("GlassDark", (CCX - 0.65, gy + 0.1, EAVE + 1.1), (CCX + 0.65, gy + 0.2, EAVE + 2.4))
    # lanterne allumee a droite de la porte (planche 14b), lanterne pendue dedans
    markers["Lights_2"] = (V.wall_lantern(a, "F", CY1, dx + dw / 2 + 1.0, DZ + 4.6, s_=0.75), None)
    a.beam("Iron", (CCX - 0.8, CCY - 0.6, EAVE - 0.4), (CCX - 0.8, CCY - 0.6, EAVE - 1.3), 0.05, 0.05)
    markers["Lights_3"] = (V.lantern(a, (CCX - 0.8, CCY - 0.6, EAVE - 2.6), s=0.7), None)
    # conduit du poele (fumee) a travers le versant gauche
    sx, sy = CX0 + 1.3, CY0 + 1.3
    a.bx("Iron", (sx - 0.9, sy - 0.8, DZ), (sx + 0.9, sy + 0.8, DZ + 2.4), bevel=0.06)                   # poele
    a.bx("Iron", (sx - 1.0, sy - 0.9, DZ + 2.4), (sx + 1.0, sy + 0.9, DZ + 2.6))
    a.bx("Light", (sx - 0.45, sy + 0.8, DZ + 0.6), (sx + 0.45, sy + 0.86, DZ + 1.3))                  # braises
    a.cyl("Iron", 0.28, 25.0 - DZ - 2.6, (sx, sy, DZ + 2.6), seg=8)
    a.cone("Iron", 0.6, 0.45, (sx, sy, 25.1), seg=8, smooth=False)
    a.cone("Snow", 0.45, 0.3, (sx, sy, 25.55), seg=8)
    a.cyl("Iron", 0.5, 0.25, (sx, sy, roof_z(sx) + 0.3), seg=8)                                     # collerette
    markers["Smoke_1"] = ((sx, sy, 25.3), None)
    cols.add("Stove", (sx - 0.9, sy - 0.8, DZ), (sx + 0.9, sy + 0.8, DZ + 2.6))
    # coffre de rangement (coffre de bois cercle de fer, serrure rouillee) contre le mur du fond
    kx, ky = 1.4, CY0 + WT + 1.0
    a.bx("Timber", (kx - 1.6, ky - 0.9, DZ), (kx + 1.6, ky + 0.9, DZ + 1.7), bevel=0.05, grain=(1, 0, 0))
    a.cyl("Timber", 0.9, 3.2, (kx - 1.6, ky, DZ + 1.7), rot=(0, R(90), 0), seg=8, caps=True, scale=(0.45, 1, 1))
    for xb in (kx - 1.2, kx + 1.2):
        a.bx("Iron", (xb - 0.1, ky - 0.95, DZ), (xb + 0.1, ky + 0.95, DZ + 1.72))
    a.bx("Rust", (kx - 0.25, ky + 0.9, DZ + 1.1), (kx + 0.25, ky + 1.0, DZ + 1.75))
    markers["Chest"] = ((kx, ky + 1.0, DZ + 1.3), (0, 1, 0))
    cols.add("Chest", (kx - 1.6, ky - 0.9, DZ), (kx + 1.6, ky + 0.9, DZ + 2.1))
    # table du chocolat d'Emile : casserole sur un rechaud, 2 tasses, tabouret ; tapis rouge
    tx, ty = -3.3, -3.2
    a.bx("WoodLight", (tx - 1.3, ty - 0.9, DZ + 2.4), (tx + 1.3, ty + 0.9, DZ + 2.6), grain=(1, 0, 0))
    for ax in (-1, 1):
        for ay in (-1, 1):
            a.bx("Timber", (tx + ax * 1.05 - 0.12, ty + ay * 0.65 - 0.12, DZ), (tx + ax * 1.05 + 0.12, ty + ay * 0.65 + 0.12, DZ + 2.4))
    a.cyl("Iron", 0.5, 0.55, (tx - 0.4, ty, DZ + 2.6), seg=10)
    a.cyl("Leather", 0.46, 0.04, (tx - 0.4, ty, DZ + 3.1), seg=10)                                  # chocolat
    a.beam("Timber", (tx - 0.4 + 0.5, ty, DZ + 2.95), (tx + 0.6, ty - 0.2, DZ + 3.0), 0.12, 0.08)
    for mx in (tx + 0.6, tx + 1.0):
        a.cyl("White", 0.17, 0.36, (mx, ty + 0.45, DZ + 2.6), seg=8)
    markers["Cocoa"] = ((tx - 0.4, ty, DZ + 3.2), (0, 1, 0))
    a.cyl("WoodLight", 0.5, 0.16, (tx + 0.4, ty + 1.8, DZ + 1.6), seg=8)
    for k in range(3):
        an = 2 * math.pi * k / 3
        a.beam("Timber", (tx + 0.4 + 0.45 * math.cos(an), ty + 1.8 + 0.45 * math.sin(an), DZ), (tx + 0.4 + 0.25 * math.cos(an), ty + 1.8 + 0.25 * math.sin(an), DZ + 1.6), 0.1, 0.1)
    a.bx("Fabric", (-3.0, -4.6, DZ), (2.6, -1.0, DZ + 0.05))
    cols.add("Table", (tx - 1.3, ty - 0.9, DZ), (tx + 1.3, ty + 0.9, DZ + 2.6))
    # terrasse : buches contre le mur gauche, tonneau, congere sur le toit de la terrasse, neige au pied des murs
    V.firewood(a, CX0 - 1.3, CCY - 0.5, DZ, length=4.5, rows=3, axis="Y")
    cols.add("Firewood", (CX0 - 2.55, CCY - 2.75, DZ), (CX0 - 0.05, CCY + 1.75, DZ + 2.0))
    bx_, by_ = -7.8, 2.6
    a.cyl("WoodLight", 0.8, 2.2, (bx_, by_, DZ), seg=10, r2=0.8)
    for z in (DZ + 0.4, DZ + 1.7):
        a.cyl("Iron", 0.84, 0.12, (bx_, by_, z), seg=10)
    a.cyl("Snow", 0.7, 0.2, (bx_, by_, DZ + 2.2), seg=10)
    cols.add("Barrel", (bx_ - 0.8, by_ - 0.8, DZ), (bx_ + 0.8, by_ + 0.8, DZ + 2.2))
    for c, s in (((CX1 + 0.6, CY0 + 1.0, DZ), (0.8, 1.6, 0.4)), ((CX0 + 1.0, CY1 + 0.7, DZ), (1.4, 0.6, 0.3))):
        V.drift(a, c, s, sub=1)
    cols.add("Roof", (CX0 - OV, CY0 - OV, EAVE), (CX1 + OV, CY1 + OV, roof_z(CCX) - 0.8))
    # reperes pour le code : apparition sur la terrasse face a la porte, porte, zone « dans la cabane »
    markers["Spawn"] = ((dx, 2.6, DZ), (0, 1, 0))
    markers["Door"] = ((dx, CY1 + 0.6, DZ), (0, 1, 0))
    inside = Vector((CCX, CCY - 0.2, DZ + (EAVE - DZ) / 2))
    markers["InsideZone"] = (tuple(inside), None)
    isz = (CX1 - CX0 - 2 * WT - 0.2, EAVE - DZ - 0.2, CY1 - CY0 - 2 * WT - 0.2)
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(24.0, 46.0, 24.0),
                attrs={"Stage": 2, "InsideSize": f"Vector3.new({isz[0]:.2f}, {isz[1]:.2f}, {isz[2]:.2f})"},
                groups_doc=["Cabane de vieilles planches sombres 10 × 8 studs (2,8 × 2,2 m) sur la moitié arrière de la "
                            "plateforme, **creuse et visitable** : porte ouverte de 3 × 6,9 studs (vantail rabattu dedans, "
                            "pentures rouillées), plafond à 7,5 studs ; poteaux d'angle, lisses, planches de rapiéçage "
                            "clouées en biais, une planche qui pend (usure de la planche 14b).",
                            "Toit à 40° (pignon vers la terrasse, faîtage à ≈ 23,8 studs), neige épaisse, glaçons ; "
                            "fenêtre chaude à croisillon à gauche de la porte et sur le côté droit (vue depuis l'échelle), "
                            "fenêtre de grenier éteinte ; **lanterne allumée** à droite de la porte (`Lights_2`), lanterne "
                            "pendue au plafond (`Lights_3`).",
                            "Intérieur : poêle à braises chaudes et conduit à travers le versant gauche (`Smoke_1`) ; "
                            "**coffre de rangement** cerclé de fer contre le mur du fond (repère `Chest`, face à la porte) ; "
                            "table du **chocolat d'Émile** (casserole, 2 tasses, repère `Cocoa`), tabouret, tapis rouge.",
                            "Terrasse : bûches contre le mur gauche, tonneau, congères. **`Spawn`** : point d'apparition "
                            "« Cabane » sur la terrasse face à la porte (LookVector vers −Z, l'avatar regarde la vallée) ; "
                            "`Door` ; **`InsideZone`** + attribut `InsideSize` (Vector3, studs) : boîte de détection "
                            "« entrer dans la cabane » (boost du chocolat, une fois par jour, CONTENU_V1 §3.4)."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    s1, s2 = (b["objs"] for b in built)
    V.apply_preview_materials(root, s1 + s2)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, -3.0, 8.0)
    for o in V.person(extra, -2.2, 2.6):              # 2e silhouette sur la terrasse (z = DZ)
        o.location.z = DZ * V.U
    paths = []
    for tag, show2 in (("etape1", False), ("etape2", True)):
        for o in s2:
            o.hide_render = not show2
        for o in [o for o in s1 if "_Worksite_" in o.name]:
            o.hide_render = show2
        paths += V.render_views(root, sc, (-12, -12, 0), (12, 12, 44), [(tag, (0.55, 1.0, 0.42), 40)],
                                os.path.join(mdir, "treehouse_tmp"), res=(700, 820), zoom=1.15)
    paths += V.render_views(root, sc, (-12, -12, 0), (12, 12, 44), [("vue55", (0.35, 0.6, 1.0), 40),
                                                                    ("arriere", (-0.8, -0.9, 0.45), 40)],
                            os.path.join(mdir, "treehouse_tmp"), res=(700, 820), zoom=1.15)
    # gros plan de la porte (interieur visible)
    paths += V.render_views(root, sc, (-6, -8, 11), (4, 4, 20), [("porte", (0.15, 1.0, 0.18), 45)],
                            os.path.join(mdir, "treehouse_tmp"), res=(700, 820), zoom=1.0)
    V.composite_row(paths, os.path.join(mdir, "treehouse_sheet.png"))
    return ["assets/models/v1/treehouse_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.4 (cabane dans les arbres, D9, 2 plaques : « Plateforme et échelle » : "
           "plateforme accrochée aux sapins, échelle de corde ; « Cabane, toit et lanterne » : cabane, toit enneigé, lanterne "
           "allumée) et §4 (lot V1-0). Avantages à repérer pour le code : point d'apparition « Cabane », coffre de rangement, "
           "chocolat d'Émile en entrant. Emplacements `Treehouse_A` (−182 ; 90) et `_B` (−182 ; 150) cran 18, `_C` (150 ; 120) "
           "cran 6, emprise **24 × 24 studs** (`Config/ValleyTemplate`). Références : planche 14b (usure, forme, échelle) avec "
           "la lumière chaude de la planche 14 (consigne du créateur). Aucun texte, aucune marque.", "",
           "Les deux étapes partagent la boîte `_Anchor` (24 × 46 × 24 studs) : même `FinishImport`, même pivot ; la cabane "
           "de l'étape 2 se pose sur la plateforme de l'étape 1 (platelage à 11 studs). Les sapins porteurs font partie du "
           "modèle (étape 1) : l'emplacement n'a pas besoin d'arbres existants. Planche : étape 1, étape 2 sous le même angle, "
           "vue de la caméra de construction (55°), arrière, gros plan de la porte ouverte ; silhouettes rouges = avatar de "
           "5 studs (au sol et sur la terrasse)."],
    sections=[("Pour le code (Lead) : grimper, apparaître, ranger", [
        "- **Échelle** : la collision `LadderTruss` est une **TrussPart** invisible (2 × 12 × 2 studs, posée par le script de "
        "finition) : l'avatar grimpe sans script. Les cordes et barreaux ne collisionnent pas.",
        "- **Apparition « Cabane »** : repère `Spawn` de `MET_Treehouse_2` (sur la terrasse, 2 studs devant la porte, "
        "regard vers la vallée).",
        "- **Coffre** : repère `Chest` (devant le coffre, à hauteur de main) pour le ProximityPrompt « Ranger / Reposer ».",
        "- **Chocolat d'Émile** : boîte `InsideZone` (centre) × attribut `InsideSize` du Model ; repère `Cocoa` sur la "
        "casserole (vapeur posée par le code si voulu).",
        "- Étape 2 : cacher les pièces `MET_Treehouse_1_Worksite_*` (planches, chevalet, palan, seau)."]),
              ("Sol en pente", [
        "- Les emplacements de crête sont **provisoires** (terrasses à modeler, `Config/ValleyTemplate`). Le modèle suppose un "
        "sol plat sous l'emprise : troncs, poteau et échelle partent de 0. Sur une pente, enfoncer le modèle d'au plus "
        "1 stud ou modeler une petite terrasse (les troncs ne descendent pas sous 0)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite ; pas de mousse "
            "(la planche 14b en montre : à faire en texture si le créateur la veut).",
            "Fumée du poêle et vapeur du chocolat : repères seulement (`Smoke_1`, `Cocoa`).",
            "Décoration de l'intérieur (30 objets) : après la V1 (CONTENU_V1 §3.4) ; la cabane reste sobre."])


V.run_pipeline(root, "model_v1_treehouse.py", "treehouse", "Cabane dans les arbres (`MET_Treehouse_1`, `_2`)",
               [dict(name="MET_Treehouse_1", builder=build_tree1, folder="Treehouse", budget=3500, file="treehouse_1"),
                dict(name="MET_Treehouse_2", builder=build_tree2, folder="Treehouse", budget=3500, file="treehouse_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="cabane dans les arbres",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
