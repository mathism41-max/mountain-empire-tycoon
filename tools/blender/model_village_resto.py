# model_village_resto.py : restaurant du village, etape 1/2 « salle et cuisine » et 2/2 « terrasse et cheminee »
# (docs/design/VILLAGE.md §3.1 plaques 13 et 18, §9). Proprietaire : art-blender-artist. Inspiration : planche 77 (place du
# village : rez de pierre, etage en bois, terrasses, stores rayes) et 45 ; rien de copie. Aucun texte : l'enseigne
# « Restaurant » est posee par le jeu sur le panneau vierge `_Sign` (etape 1).
# Usage : blender --background --factory-startup --python tools/blender/model_village_resto.py -- <racine> [--no-render]
# Repere COMMUN aux 2 etapes (studs, Blender) : origine = centre de l'emprise 40 x 32, au sol ; facade (rue) vers +Y Blender
#   = -Z Roblox. Boite commune 40 x 27 x 32 portee par `_Anchor` (meme FinishImport, meme pivot). L'etape 2 s'ajoute devant
#   la salle (terrasse Y [2 ; 15]) et contre son pignon gauche (cheminee d'exterieur) sans rien remplacer.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

# DEC-087 : le toit de la salle est le groupe `Roof` (cache par le code sous le module d'etage) ; l'ardoise du toit de la
# cuisine et du chevalet prend la cle `Slate` (meme couleur et matiere que `Roof`) pour que son nom ne contienne pas « Roof ».
V.VILLAGE_KEYS["Slate"] = ("3B3F46", "Slate", 0.80, 0.0, True, "ardoise hors toit principal (nom sans « Roof », DEC-087)")
K.PALETTE.setdefault("Slate", V.VILLAGE_KEYS["Slate"])

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

BOX = ((-20.0, -16.0, 0.0), (20.0, 16.0, 27.0))
BX, YB, YF = 12.0, -14.0, 2.0            # salle 24 x 16
GF, EAVE, PITCH, OV = 9.0, 14.0, 38.0, 1.2
KIT = (12.0, 19.0, -14.0, -3.0)          # cuisine (appentis) : x0, x1, y0, y1
CHIM = (-6.0, -9.5)
DECK = (-18.6, 15.2, YF, 14.6, 0.6)      # terrasse (etape 2) : x0, x1, y0, y1, dessus
PATH = 2.6                               # demi-largeur du passage central (marches -> porte)
TABLES = ((-9.2, 6.0), (-9.2, 11.4), (8.8, 6.0), (8.8, 11.4))
FIRE = (-18.4, -15.6, 6.2, 10.8)         # cheminee d'exterieur : x0, x1, y0, y1


def roof_z(x):
    return EAVE + math.tan(R(PITCH)) * (BX - abs(x))


# ------------------------------------------------------------------------------------------------ etape 1
def build_resto1(a):
    cols, markers = V.Cols(), {}
    # salle : rez de pierre, etage (combles) en madriers, poteaux d'angle, ceinture
    a.bx("Concrete", (-BX - 0.15, YB - 0.15, 0), (BX + 0.15, YF + 0.15, 0.7))
    a.bx("Stone", (-BX, YB, 0.7), (BX, YF, GF))
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.4, y - 0.4, GF), (x + 0.4, y + 0.4, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, GF - 0.25), (BX + 0.2, y1, GF + 0.3))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, GF - 0.25), (x1, YF + 0.2, GF + 0.3), grain=(0, 1, 0))
    # chaines d'angle du rez (pierre taillee claire, une assise sur deux)
    for x in (-BX, BX):
        for y in (YB, YF):
            for k in range(5):
                z = 0.9 + k * 1.6
                lx, ly = (1.4, 0.9) if k % 2 == 0 else (0.9, 1.4)
                sx, sy = (1 if x > 0 else -1), (1 if y > 0 else -1)
                a.bx("Concrete", (x - sx * lx if sx > 0 else x - 0.12, y - sy * ly if sy > 0 else y - 0.12, z),
                     (x + 0.12 if sx > 0 else x + lx, y + 0.12 if sy > 0 else y + ly, z + 1.4))
    # toit pignon sur rue, neige, rives, glacons : groupe `Roof` (DEC-087), repere `StoreyBase` au haut des murs
    cy = (YF + YB) / 2
    markers["StoreyBase"] = ((0.0, cy, EAVE), (0, 1, 0))
    a.group = "Roof"
    a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.55, snow=0.9, ridge_axis="Y", cx=0.0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    yfr = YF + OV
    for s in (-1, 1):
        a.beam("Timber", (s * (BX + OV), yfr - 0.15, eave_z + 0.2), (0, yfr - 0.15, roof_z(0) + 0.2), 0.3, 0.65)
        V.icicles_y(a, YB - OV + 0.4, yfr - 0.4, s * (BX + OV - 0.25), eave_z + 0.15, 9, hmax=1.4, seed=s)
    for x in (-6.0, 0.0, 6.0):                                                   # pannes apparentes du pignon
        z = roof_z(x) - 0.05
        a.bx("Timber", (x - 0.35, YF - 0.2, z - 0.7), (x + 0.35, yfr - 0.25, z), grain=(0, 1, 0))
    V.window(a, "F", YF, 0.0, 15.4, 2.2, 2.6, frame="Timber")
    smoke = V.chimney(a, CHIM[0], CHIM[1], roof_z(CHIM[0]) - 1.0, 23.4, w=2.0)
    markers["Smoke_1"] = (smoke, None)
    a.group = None
    # facade : porte vitree au centre, deux grandes baies de la salle, fenetres a volets et fenetre de pignon
    V.door(a, "F", YF, 0.0, 3.4, 7.0, z0=0.6, leaf="Timber", frame="Timber")
    for x in (-6.6, 6.6):
        V.window(a, "F", YF, x, 1.8, 6.2, 4.6, frame="Timber", sill="Stone")
        V.window(a, "F", YF, x, 10.0, 2.4, 2.8, frame="WoodLight", shutters=(None, True))
    for face, plane in (("L", -BX),):
        for s in (-9.0, -2.5):
            V.window(a, face, plane, s, 2.2, 3.6, 4.0, frame="Timber", sill="Stone")
            V.window(a, face, plane, s, 10.0, 2.2, 2.8, frame="WoodLight", shutters=(None, True))
    V.window(a, "R", BX, -0.5, 2.2, 3.0, 4.0, frame="Timber", sill="Stone")
    V.window(a, "R", BX, -6.0, 10.0, 2.2, 2.8, frame="WoodLight", shutters=(None, True))
    for x in (-6.0, 4.0):
        V.window(a, "B", YB, x, 2.4, 2.6, 3.4, frame="Timber", sill="Stone")
    # enseigne vierge au-dessus de la porte, lanternes de part et d'autre
    sc = V.sign_board(a, (0.0, YF + 0.34, 8.9), 6.8, 1.35, t=0.25)
    markers["Sign"] = (sc, (0, 1, 0))
    for i, x in enumerate((-2.9, 2.9), start=1):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 4.3), None)
    # cuisine en appentis contre le pignon droit : pierre et enduit, toit monopente, grande vitre eclairee, hotte
    kx0, kx1, ky0, ky1 = KIT
    a.bx("Stone", (kx0 - 0.1, ky0 - 0.1, 0), (kx1 + 0.1, ky1 + 0.1, 1.1))
    a.bx("Plaster", (kx0, ky0, 1.1), (kx1, ky1, 6.6))
    a.prism_y("Plaster", [(kx0, 6.6), (kx1, 6.6), (kx1, 6.7), (kx0, 8.55)], ky0, ky1)
    a.bx("Timber", (kx1 - 0.35, ky1 - 0.35, 1.1), (kx1 + 0.35, ky1 + 0.35, 6.6), grain=(0, 0, 1))
    a.prism_y("Slate", [(kx0 - 0.1, 9.0), (kx1 + 0.9, 6.75), (kx1 + 0.9, 6.25), (kx0 - 0.1, 8.5)], ky0 - 0.7, ky1 + 0.7)
    a.prism_y("Snow", [(kx0 - 0.05, 8.98), (kx1 + 0.85, 6.73), (kx1 + 0.85, 7.3), (kx0 - 0.05, 9.6)], ky0 - 0.65, ky1 + 0.65)
    V.icicles_y(a, ky0 - 0.3, ky1 + 0.3, kx1 + 0.7, 6.35, 6, hmax=1.0, seed=3)
    V.window(a, "F", ky1, 15.3, 2.0, 4.4, 3.2, frame="Timber", sill="Stone", cross=False)     # cuisine eclairee
    V.door(a, "R", kx1, -10.0, 2.8, 6.4, z0=0.0, leaf="Timber", frame="WoodLight", step=False)
    hx, hy = 15.0, -9.5
    a.bx("Steel", (hx - 0.9, hy - 0.9, 7.2), (hx + 0.9, hy + 0.9, 9.8))
    a.cyl("Steel", 0.45, 0.8, (hx, hy, 9.8), seg=8)
    a.cone("Steel", 0.85, 0.5, (hx, hy, 10.75), seg=8, smooth=False)
    a.cyl("Steel", 0.08, 0.25, (hx, hy, 10.5), seg=4, caps=False)
    markers["Steam"] = ((hx, hy, 11.0), None)
    markers["Lights_3"] = ((15.3, ky1 + 1.0, 3.6), None)
    # cheminee de la salle, bois de chauffage, congeres, ardoise de menu vierge sur chevalet
    V.firewood(a, 15.5, ky0 - 0.75, 0.0, length=5.0, rows=2, axis="X")
    for c, s in (((-BX - 0.4, -12.0, 0), (1.3, 3.5, 0.9)), ((-3.0, YB - 0.4, 0), (6.0, 1.3, 1.0)),
                 ((18.4, -1.4, 0), (1.2, 1.6, 0.8))):
        V.drift(a, c, s, sub=1)
    ex, ey = 17.2, 3.4
    for dx in (-0.5, 0.5):
        a.beam("WoodLight", (ex + dx, ey, 0.0), (ex + dx * 0.6, ey - 0.25, 3.9), 0.14, 0.14)
    a.beam("WoodLight", (ex, ey - 0.9, 0.0), (ex, ey - 0.3, 3.5), 0.12, 0.12)
    a.box("Slate", (1.6, 0.1, 2.0), (ex, ey + 0.06, 2.6), rot=(R(-6), 0, 0))
    a.box("WoodLight", (1.8, 0.14, 0.14), (ex, ey + 0.1, 1.55))
    markers["Door"] = ((0.0, YF + 2.2, 0.0), (0, 1, 0))
    markers["Pile_1"] = ((9.0, 9.5, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Hall", (-BX, YB, 0), (BX, YF, EAVE))
    cols.add("Kitchen", (kx0, ky0, 0), (kx1, ky1, 7.5))
    cols.add("Step", (-2.2, YF, 0), (2.2, YF + 1.4, 0.6))
    cols.add("Firewood", (13.0, ky0 - 1.5, 0), (18.0, ky0, 1.6))
    cols.add("MenuBoard", (ex - 1.0, ey - 1.0, 0), (ex + 1.0, ey + 0.3, 3.9))
    return dict(cols=cols, markers=markers, expect=(40.0, 27.0, 32.0), attrs={"Stage": 1},
                groups_doc=["Salle 24 × 16 studs (rez de pierre, combles en madriers, toit à 38° pignon sur rue) et cuisine en "
                            "appentis à droite (7 × 11, enduit, toit monopente, hotte d'inox). Vitres `_Glass` allumées "
                            "(#FFB65C) : « cuisine éclairée » dès la sortie de neige.",
                            "`MET_Village_Resto_1_Sign_WoodLight` : panneau vierge (6,8 × 1,35 studs) au-dessus de la porte, face "
                            "vers −Z ; SurfaceGui « Restaurant » posé par le jeu.",
                            "`Smoke_1` cheminée de la salle ; `Steam` hotte de la cuisine (vapeur) ; `Lights_1`, `Lights_2` "
                            "lanternes de la porte, `Lights_3` devant la vitre de la cuisine ; `Door` devant la porte.",
                            "`Pile_1` : pose proposée du tas de rondins `MET_SummitChalet_Piles_B` (déjà importé) sur "
                            "l'emplacement de la future terrasse, entre les étapes 1 et 2 (chantier visible, DEC-060) ; à retirer "
                            "à l'étape 2. Ardoise de menu vierge sur chevalet à droite de la terrasse."])


# ------------------------------------------------------------------------------------------------ etape 2
def balustrade(a, cols, name, p0, p1, h=3.0, step=1.5):
    """Garde-corps de terrasse de p0 a p1 (au niveau du platelage) : poteaux, lisses, planches decoupees, neige."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    L = d.length
    u = d / L
    n = max(1, int(L / step))
    for i in range(n + 1):
        p = p0 + u * (L * i / n)
        if i % 3 == 0 or i == n:
            a.bx("Timber", (p.x - 0.22, p.y - 0.22, p.z), (p.x + 0.22, p.y + 0.22, p.z + h + 0.2), grain=(0, 0, 1))
        if i < n:
            q = p0 + u * (L * (i + 0.5) / n)
            a.box("WoodLight", (0.5, 0.12, h - 0.7), (q.x, q.y, p.z + 0.45 + (h - 0.7) / 2),
                  rot=(0, 0, math.atan2(u.y, u.x)), grain=(0, 0, 1))
    for z, w in ((p0.z + 0.4, 0.2), (p0.z + h, 0.3)):
        a.beam("WoodLight", (p0.x, p0.y, z), (p1.x, p1.y, z), 0.34, w)
    a.beam("Snow", (p0.x, p0.y, p0.z + h + 0.22), (p1.x, p1.y, p0.z + h + 0.22), 0.34, 0.16)
    mn = Vector((min(p0.x, p1.x) - 0.2, min(p0.y, p1.y) - 0.2, 0))
    mx = Vector((max(p0.x, p1.x) + 0.2, max(p0.y, p1.y) + 0.2, p0.z + h + 0.2))
    cols.add(name, tuple(mn), tuple(mx))


def awning(a, x0, x1, z, depth=3.2, drop=1.2, n=6):
    """Store banne raye rouge et creme contre la facade (y = YF), lambrequin festonne, bras de fer."""
    w = (x1 - x0) / n
    p = math.atan2(drop, depth)
    L = math.hypot(depth, drop)
    for i in range(n):
        key = "Fabric" if i % 2 == 0 else "FabricCream"
        cx = x0 + w * (i + 0.5)
        a.box(key, (w, L, 0.08), (cx, YF + depth / 2, z - drop / 2), rot=(-p, 0, 0))
        a.box(key, (w, 0.08, 0.6), (cx, YF + depth + 0.02, z - drop - 0.28))
    a.box("Snow", (x1 - x0 - 0.2, L - 0.4, 0.14), (0.5 * (x0 + x1), YF + depth / 2, z - drop / 2 + 0.11), rot=(-p, 0, 0),
          bevel=0.05, smooth=True)
    for x in (x0 + 0.3, x1 - 0.3):
        a.beam("Iron", (x, YF + 0.1, z - 2.2), (x, YF + depth - 0.1, z - drop - 0.1), 0.1, 0.1)
    a.bx("Iron", (x0, YF, z - 0.2), (x1, YF + 0.25, z + 0.1))


def long_table(a, x, y, zt, L=6.0, plates=2):
    """Table de bois a treteaux et deux bancs (le long de X) ; couverts. Renvoie les assises [(pos, regard)]."""
    a.bx("WoodLight", (x - L / 2, y - 1.1, zt + 2.45), (x + L / 2, y + 1.1, zt + 2.7), grain=(1, 0, 0))
    for sx in (-1, 1):
        lx = x + sx * (L / 2 - 0.7)
        a.bx("Timber", (lx - 0.18, y - 0.7, zt), (lx + 0.18, y + 0.7, zt + 2.45), grain=(0, 0, 1))
    seats = []
    for sy in (-1, 1):
        by = y + sy * 1.95
        a.bx("WoodLight", (x - L / 2 + 0.2, by - 0.5, zt + 1.45), (x + L / 2 - 0.2, by + 0.5, zt + 1.65), grain=(1, 0, 0))
        for sx in (-1, 1):
            lx = x + sx * (L / 2 - 0.8)
            a.bx("Timber", (lx - 0.15, by - 0.4, zt), (lx + 0.15, by + 0.4, zt + 1.45), grain=(0, 0, 1))
        for k in (-1, 1):
            seats.append(((x + k * L / 4, by, zt + 1.7), (0.0, -sy, 0.0)))
    for i in range(plates):
        px = x - L / 2 + L * (i + 0.5) / plates
        for sy in (-1, 1):
            a.bx("White", (px - 0.4, y + sy * 0.6 - 0.4, zt + 2.7), (px + 0.4, y + sy * 0.6 + 0.4, zt + 2.76))
    return seats


def brazier(a, x, y, z):
    """Brasero sur trepied : vasque de fer, braises et flammes (cle Light). Renvoie le centre du feu."""
    for k in range(3):
        t = R(90 + 120 * k)
        a.beam("Iron", (x + 0.95 * math.cos(t), y + 0.95 * math.sin(t), z), (x + 0.35 * math.cos(t), y + 0.35 * math.sin(t),
                                                                               z + 2.6), 0.14, 0.14)
    a.cyl("Iron", 0.55, 0.85, (x, y, z + 2.4), r2=1.05, seg=8)
    g = a.group
    a.group = "Fire"
    a.cone("Light", 0.8, 1.3, (x, y, z + 3.15), seg=6, star=0.35, smooth=False)
    a.group = g
    return (x, y, z + 3.6)


def build_resto2(a):
    cols, markers = V.Cols(), {}
    x0, x1, y0, y1, zt = DECK
    # terrasse de bois sur plots (passe sous la marche de l'etape 1), rive sombre, marches au centre
    a.bx("Concrete", (x0, y0, 0), (x1, y1, 0.2))
    a.bx("WoodLight", (x0, y0, 0.2), (x1, y1, zt), grain=(1, 0, 0))
    a.bx("Timber", (x0 - 0.1, y1 - 0.25, 0), (x1 + 0.1, y1 + 0.05, zt + 0.05), grain=(1, 0, 0))
    a.bx("Concrete", (-PATH, y1, 0), (PATH, y1 + 0.7, zt * 0.5))
    # garde-corps : devant (ouvert au centre) et sur le cote droit ; le cote gauche est ferme par la cheminee
    balustrade(a, cols, "RailFrontL", (x0 + 0.2, y1 - 0.2, zt), (-PATH, y1 - 0.2, zt))
    balustrade(a, cols, "RailFrontR", (PATH, y1 - 0.2, zt), (x1 - 0.2, y1 - 0.2, zt))
    balustrade(a, cols, "RailRight", (x1 - 0.2, y0 + 0.4, zt), (x1 - 0.2, y1 - 0.2, zt))
    balustrade(a, cols, "RailLeft", (x0 + 0.2, FIRE[3] + 0.3, zt), (x0 + 0.2, y1 - 0.2, zt))
    balustrade(a, cols, "RailLeft2", (x0 + 0.2, y0 + 0.4, zt), (x0 + 0.2, FIRE[2] - 0.3, zt))
    # 4 grandes tables a bancs (« plus de couverts »), assises Seat_1 a Seat_16
    n = 1
    for i, (tx, ty) in enumerate(TABLES):
        for c, look in long_table(a, tx, ty, zt, L=6.4):
            markers[f"Seat_{n}"] = (c, look)
            n += 1
        cols.add_c(f"Table_{i + 1}", (tx, ty, zt + 1.35), (6.4, 2.2, 2.7))
    # deux braseros de part et d'autre du passage central (terrasse chauffee)
    for i, x in enumerate((-4.6, 4.6), start=1):
        c = brazier(a, x, 8.7, zt)
        markers[f"Brazier_{i}"] = (c, None)
        cols.add_c(f"Brazier_{i}", (x, 8.7, zt + 1.6), (1.6, 1.6, 3.2))
    # stores bannes au-dessus des deux baies de la salle (l'enseigne reste degagee au centre)
    awning(a, -10.4, -2.9, 8.5)
    awning(a, 2.9, 10.4, 8.5)
    # cheminee d'exterieur en pierre au bout gauche de la terrasse, foyer tourne vers les tables
    fx0, fx1, fy0, fy1 = FIRE
    a.bx("Stone", (fx0, fy0, zt), (fx1 - 1.0, fy1, 5.6))                                  # dos du foyer
    for yy0, yy1 in ((fy0, fy0 + 0.9), (fy1 - 0.9, fy1)):
        a.bx("Stone", (fx1 - 1.0, yy0, zt), (fx1, yy1, 5.6))                               # jouees
    a.bx("Stone", (fx1 - 1.0, fy0 + 0.9, 3.9), (fx1, fy1 - 0.9, 5.6))                      # linteau
    a.bx("Concrete", (fx0 - 0.2, fy0 - 0.2, 5.6), (fx1 + 0.3, fy1 + 0.2, 6.0), bevel=0.05)  # tablette
    a.bx("Concrete", (fx1 - 1.0, fy0 + 0.9, zt), (fx1 + 0.4, fy1 - 0.9, zt + 0.5))          # atre
    g = a.group
    a.group = "Fire"
    a.bx("Light", (fx1 - 1.6, fy0 + 1.3, zt + 0.5), (fx1 - 1.0, fy1 - 1.3, 2.6))
    a.group = g
    for k in range(3):
        a.cyl("Bark", 0.22, 2.4, (fx1 - 0.6, fy0 + 1.25 + k * 0.05, zt + 0.72 + k * 0.32), rot=(R(-90), 0, R(8 - 8 * k)), seg=6)
    a.bx("Stone", (fx0 + 0.3, fy0 + 0.8, 6.0), (fx1 - 0.6, fy1 - 0.8, 15.2))                # souche
    a.bx("Concrete", (fx0 + 0.1, fy0 + 0.6, 15.2), (fx1 - 0.4, fy1 - 0.6, 15.55), bevel=0.05)
    a.bx("Snow", (fx0 + 0.2, fy0 + 0.75, 15.55), (fx1 - 0.5, fy1 - 0.75, 15.85), bevel=0.1, smooth=True)
    a.bx("Snow", (fx0 - 0.15, fy0 - 0.15, 6.0), (fx1 + 0.25, fy1 + 0.15, 6.2), bevel=0.06, smooth=True)
    markers["Smoke_2"] = (((fx0 + fx1 - 0.3) / 2, (fy0 + fy1) / 2, 15.6), None)
    markers["Lights_4"] = ((fx1 + 0.6, (fy0 + fy1) / 2, 1.8), None)
    cols.add("Fireplace", (fx0, fy0, 0), (fx1 + 0.4, fy1, 6.0))
    cols.add("Chimney", (fx0 + 0.3, fy0 + 0.8, 6.0), (fx1 - 0.6, fy1 - 0.8, 15.2))
    markers["Steps"] = ((0.0, y1 + 1.6, 0.0), (0, -1, 0))
    V.anchor(a, *BOX)
    cols.add("Deck", (x0, y0, 0), (x1, y1, zt))
    return dict(cols=cols, markers=markers, expect=(40.0, 27.0, 32.0), attrs={"Stage": 2},
                groups_doc=["Terrasse de bois 33,8 × 12,6 studs (dessus à 0,6 stud, au niveau du seuil de la porte), garde-corps "
                            "à planches découpées, marches au centre (`Steps`), passage libre de 5,2 studs jusqu'à la porte.",
                            "4 tables à bancs (`Seat_1` à `Seat_16`, assises tournées vers la table) et couverts : « plus de "
                            "couverts ». Deux stores bannes rayés rouge et crème au-dessus des baies.",
                            "Feu : `MET_Village_Resto_2_Fire_Light` (flammes des 2 braseros et foyer de la cheminée, une pièce) ; "
                            "`Brazier_1`, `Brazier_2` au-dessus des vasques (flamme, PointLight, particules), `Lights_4` devant "
                            "le foyer, `Smoke_2` en haut de la souche de la cheminée d'extérieur."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    s1, s2 = built[0]["objs"], built[1]["objs"]
    V.apply_preview_materials(root, s1 + s2)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 0.0, 16.5)
    V.person(extra, -9.2, 8.7)
    paths = []
    for tag, show2 in (("etape1", False), ("etape2", True)):
        for o in s2:
            o.hide_render = not show2
        paths += V.render_views(root, sc, (-20, -16, 0), (20, 16, 26), [(tag, (0.5, 1.0, 0.45), 40)],
                                os.path.join(mdir, "resto_tmp"), res=(900, 700), zoom=1.35)
    paths += V.render_views(root, sc, (-20, -16, 0), (20, 16, 26), [("arriere", (0.8, -0.8, 0.45), 40)],
                            os.path.join(mdir, "resto_tmp"), res=(900, 700), zoom=1.35)
    V.composite_row(paths, os.path.join(mdir, "resto_sheet.png"))
    return ["assets/models/village/resto_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Resto_1` salle et cuisine 5 000 triangles, `MET_Village_Resto_2` "
           "terrasse et cheminée 2 500 triangles, emprise 40 × 32) et §3.1 plaques 13 (« Sortie de neige, cuisine éclairée, "
           "fumée ») et 18 (« Terrasse chauffée, braseros, plus de couverts »). Positions `V_Resto_A` (−42 ; −215) cran 18 / "
           "`V_Resto_B` (42 ; −210) cran 6. Inspiration : planches 77 et 45 ; aucun texte, aucune marque.", "",
           "Les deux étapes partagent la boîte `_Anchor` (40 × 27 × 32 studs) : même `FinishImport`, même pivot ; l'étape 2 "
           "s'ajoute devant la salle sans rien remplacer. La planche montre les deux états sous le même angle, puis l'arrière "
           "(cuisine)."],
    sections=[("Chantier entre les étapes (DEC-060)", [
        "- Pas de nouvel échafaudage : le repère `Pile_1` (étape 1) donne la pose du tas de rondins **déjà importé** "
        "`MET_SummitChalet_Piles_B` (asset 117778312502310, 7,83 × 2,77 × 6,00 studs) sur la future terrasse ; le code le "
        "pose après l'étape 1 et le retire à l'étape 2. Aucun échafaudage ici, pour rester sous 4 modules d'échafaudage "
        "visibles dans le village (ceux de l'auberge)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (enduit de la cuisine : matière Roblox Plaster) ; "
            "occlusion ambiante non cuite.",
            "Pas d'intérieur : la salle et la cuisine éclairées sont rendues par les vitres chaudes et les PointLight des repères.",
            "Les flammes sont des pièces Neon fixes : le mouvement vient des particules posées par le code."])


V.run_pipeline(root, "model_village_resto.py", "resto", "Restaurant du village (`MET_Village_Resto_1`, `_2`)",
               [dict(name="MET_Village_Resto_1", builder=build_resto1, folder="Village", budget=5000, file="resto_1"),
                dict(name="MET_Village_Resto_2", builder=build_resto2, folder="Village", budget=2500, file="resto_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="restaurant du village")
