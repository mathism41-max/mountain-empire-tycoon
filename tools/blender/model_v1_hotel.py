# model_v1_hotel.py : hotel de la V1 en 3 etapes de chantier (docs/design/CONTENU_V1.md §3.5, lot V1-0, DEC-066).
# Proprietaire : art-blender-artist. Meme methode que l'ecole (village_kit, boite commune `_Anchor`, etapes qui
# s'empilent, echafaudages et tas du grand chalet DEJA importes poses aux reperes `Scaffold_*` / `Pile_*`).
# Batiment fini = palier 3 « realiste » de la planche 71 (rez de pierre, deux etages de bois a balcons fleuris, grands
# piliers de pierre aux angles, toit a deux pans enneige a pignon vers l'avant, porche a pignon, enseigne pendue,
# cheminees), complete par la planche 11 (lodge : terrasse a parasols). Les etapes sont un CHANTIER (comme l'ecole), pas
# les « paliers blocs » de la planche. Aucun texte modelise : l'enseigne « Hotel » est posee par le jeu sur le panneau
# vierge `_Sign` (etape 3).
#   Etape 1 « Fondations et rez » : socle, rez de pierre (porte double, fenetres), perron, piliers d'angle, plancher du
#            1er etage avec abouts de solives, grue a tour (groupe `Worksite`), lanternes de chantier ; echafaudages et tas
#            aux reperes.
#   Etape 2 « Etages et balcons » : deux etages de madriers, piliers de pierre jusqu'a la sabliere, balcons a balustres
#            decoupes, porte-fenetres, charpente apparente sur le plancher des combles enneige.
#   Etape 3 « Toit, enseigne, 1re nuit » : grand toit a 32° (debord 2 studs), pignon habille (balcon des combles,
#            fenetres, aisseliers, abouts de pannes), 2 cheminees, porche a pignon, lanternes, enseigne pendue a une
#            potence, jardinieres de sapin sur les balcons, sapins en bac, valises devant la porte, terrasse a parasols.
# Usage : blender --background --factory-startup --python tools/blender/model_v1_hotel.py -- <racine> [--no-render]
# Repere COMMUN (studs, Blender) : origine = centre de l'emprise Hotel_A/B (64 x 44 studs), au sol ; facade vers +Y
#   Blender = -Z Roblox. La bande avant (y de 14 a 22, x de -4 a 4) reste libre : place de la plaque 8 x 8. Rien ne
#   depasse l'arriere de l'emprise (y = -22) : Hotel_A garde 5,2 m de marge avec le terrain des debutants.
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

BOX = ((-32.0, -22.0, 0.0), (32.0, 22.0, 66.0))
BX, YB, YF = 22.0, -18.0, 8.0                          # corps 44 x 26
CY = (YB + YF) / 2
SOCLE, F1, F2, EAVE = 1.0, 14.0, 25.0, 35.4            # dessus du socle, planchers, sabliere
PITCH, OV = 32.0, 2.0
TANP = math.tan(R(PITCH))
PIER = 4.4                                             # piliers d'angle 4,4 x 4,4, saillie 0,8
BAL_D = 3.0                                            # profondeur des balcons
BAL1 = [(-17.4, -7.4), (7.4, 17.4)]                     # balcon du 1er : coupe par le porche
BAL2 = [(-17.4, 17.4)]
PORCH = (-6.5, 6.5, YF, 12.8)                          # perron : x0, x1, y0, y1
SCAFFOLDS = [((-BX - 0.8 - 0.3 - 1.82, -11.0), (1, 0, 0)), ((-BX - 0.8 - 0.3 - 1.82, -3.0), (1, 0, 0)),
             ((-8.0, YB - 0.2 - 0.1 - 1.82), (0, 1, 0)), ((4.0, YB - 0.2 - 0.1 - 1.82), (0, 1, 0))]
PILES = [((-24.0, 15.5), (0, 1, 0), "Piles_A"), ((24.0, 15.5), (0, 1, 0), "Piles_B")]
CRANE = (27.0, -16.5)
JIB_Z = 58.0


def roof_z(x):
    return EAVE + TANP * (BX - abs(x))


def piers(a, z0, z1, cap=False):
    """Piliers de pierre aux 4 angles (enveloppent l'angle, saillie 0,8)."""
    for sx in (-1, 1):
        for front in (True, False):
            y0, y1 = (YF - PIER + 0.8, YF + 0.8) if front else (YB - 0.8, YB - 0.8 + PIER)
            x0, x1 = sorted((sx * (BX + 0.8), sx * (BX + 0.8 - PIER)))
            a.bx("Stone", (x0, y0, z0), (x1, y1, z1))
            if cap:
                a.bx("Concrete", (x0 - 0.15, y0 - 0.15, z1), (x1 + 0.15, y1 + 0.15, z1 + 0.45), bevel=0.05)


def lattice(a, key, p0, p1, w, n, diag=True):
    """Mat en treillis de section carree w (4 membrures) de p0 a p1 (vertical), n travees."""
    x, y = p0[0], p0[1]
    z0, z1 = p0[2], p1[2]
    h = w / 2
    cs = [(-h, -h), (h, -h), (h, h), (-h, h)]
    for cx, cy in cs:
        a.bx(key, (x + cx - 0.15, y + cy - 0.15, z0), (x + cx + 0.15, y + cy + 0.15, z1), grain=(0, 0, 1))
    for k in range(n + 1):
        z = z0 + (z1 - z0) * k / n
        for i in range(4):
            (ax, ay), (bx, by) = cs[i], cs[(i + 1) % 4]
            a.beam(key, (x + ax, y + ay, z), (x + bx, y + by, z), 0.12, 0.12)
            if diag and k < n:
                zn = z0 + (z1 - z0) * (k + 1) / n
                if (i + k) % 2:
                    a.beam(key, (x + ax, y + ay, z), (x + bx, y + by, zn), 0.1, 0.1)
                else:
                    a.beam(key, (x + bx, y + by, z), (x + ax, y + ay, zn), 0.1, 0.1)


def balcony(a, cols, name, x0, x1, z, consoles=True, rail_h=3.2):
    """Balcon devant la facade (y de YF a YF + BAL_D), plancher au niveau z : consoles, balustres decoupes, main courante
    enneigee, retours lateraux. Une Part de collision (plancher + garde-corps)."""
    y1 = YF + BAL_D
    a.bx("WoodLight", (x0, YF, z - 0.45), (x1, y1, z), grain=(1, 0, 0))
    a.bx("Timber", (x0 - 0.05, y1 - 0.3, z - 0.75), (x1 + 0.05, y1, z - 0.05), grain=(1, 0, 0))
    if consoles:
        x = x0 + 0.6
        while x < x1:
            a.bx("Timber", (x - 0.28, YF, z - 1.0), (x + 0.28, y1 - 0.3, z - 0.45), grain=(0, 1, 0))
            a.beam("Timber", (x, YF, z - 3.0), (x, YF + 2.2, z - 0.95), 0.28, 0.28)
            x += 3.4
    rt = z + rail_h
    a.bx("WoodLight", (x0 - 0.1, y1 - 0.45, rt), (x1 + 0.1, y1 + 0.05, rt + 0.3), grain=(1, 0, 0))
    a.bx("Snow", (x0, y1 - 0.43, rt + 0.3), (x1, y1 + 0.03, rt + 0.5), bevel=0.08, smooth=True)
    a.bx("WoodLight", (x0, y1 - 0.35, z), (x1, y1 - 0.1, z + 0.3), grain=(1, 0, 0))
    n = max(2, int((x1 - x0) / 0.85))
    for i in range(n + 1):
        x = x0 + 0.3 + (x1 - x0 - 0.6) * i / n
        w = 0.6 if i % 2 == 0 else 0.34
        a.bx("WoodLight", (x - w / 2, y1 - 0.3, z + 0.3), (x + w / 2, y1 - 0.14, rt), grain=(0, 0, 1))
    for x in (x0, x1):
        a.bx("Timber", (x - 0.22, y1 - 0.45, z), (x + 0.22, y1, rt + 0.3), grain=(0, 0, 1))
        a.bx("WoodLight", (x - 0.15, YF, rt), (x + 0.15, y1, rt + 0.3), grain=(0, 1, 0))
        a.bx("WoodLight", (x - 0.08, YF + 0.5, z + 0.3), (x + 0.08, y1 - 0.45, z + 1.0), grain=(0, 1, 0))
    cols.add(name, (x0, YF, z - 0.45), (x1, y1, rt + 0.3))
    return y1


# ------------------------------------------------------------------------------------------------ etape 1
def build_hotel1(a):
    cols, markers = V.Cols(), {}
    # socle de beton, rez de pierre plein, bandeau du plancher du 1er
    a.bx("Concrete", (-BX - 1.0, YB - 0.2, 0), (BX + 1.0, YF + 1.0, SOCLE), bevel=0.05)
    a.bx("Stone", (-BX, YB, SOCLE), (BX, YF, F1 - 1.0))
    piers(a, 0.0, F1 - 1.0)
    a.bx("Timber", (-BX - 0.2, YB - 0.2, F1 - 1.0), (BX + 0.2, YF + 0.2, F1), grain=(1, 0, 0))
    a.bx("WoodLight", (-BX + 0.3, YB + 0.3, F1), (BX - 0.3, YF - 0.3, F1 + 0.12), grain=(1, 0, 0))
    a.bx("Snow", (-15.0, YB + 1.5, F1 + 0.12), (12.0, -3.0, F1 + 0.42), bevel=0.12, smooth=True)
    # abouts de solives du balcon du 1er (portent le plancher de l'etape 2)
    for x0, x1 in BAL1:
        x = x0 + 0.6
        while x < x1:
            a.bx("Timber", (x - 0.28, YF, F1 - 1.0), (x + 0.28, YF + BAL_D - 0.3, F1 - 0.45), grain=(0, 1, 0))
            a.beam("Timber", (x, YF, F1 - 3.0), (x, YF + 2.2, F1 - 0.95), 0.28, 0.28)
            x += 3.4
    # facade : porte double, 4 fenetres ; cotes et arriere : fenetres a volets ouverts
    for dx in (-1.45, 1.45):
        V.door(a, "F", YF, dx, 2.8, 8.0, z0=SOCLE, leaf="Timber", frame="Timber", step=False)
    a.bx("Stone", (-3.4, YF, SOCLE + 8.3), (3.4, YF + 0.35, SOCLE + 9.3))                         # linteau
    for x in (-15.0, -8.8, 8.8, 15.0):
        V.window(a, "F", YF, x, SOCLE + 3.2, 3.6, 5.4, frame="WoodLight", sill="Stone")
    for x in (-14.0, -5.0, 5.0, 14.0):
        V.window(a, "B", YB, x, SOCLE + 3.6, 2.8, 4.4, frame="WoodLight", sill="Stone", shutters=(None, True))
    for face, plane in (("L", -BX), ("R", BX)):
        for s in (-11.5, -4.0):
            V.window(a, face, plane, s, SOCLE + 3.6, 2.8, 4.4, frame="WoodLight", sill="Stone", shutters=(None, True))
    # perron de pierre et marches (dans le porche de l'etape 3)
    px0, px1, py0, py1 = PORCH
    a.bx("Stone", (px0, py0, 0.0), (px1, py1, SOCLE), bevel=0.05)
    a.bx("Concrete", (-4.5, py1, 0.0), (4.5, py1 + 1.1, SOCLE / 2), bevel=0.04)
    a.bx("Snow", (px0 + 0.1, py1 - 1.2, SOCLE), (px0 + 1.6, py1 - 0.1, SOCLE + 0.2), bevel=0.06, smooth=True)
    # lanternes de chantier sur les piliers avant
    for i, sx in enumerate((-1, 1), start=1):
        x = sx * (BX - PIER / 2 + 0.8)
        a.beam("Iron", (x, YF + 0.8, 8.6), (x, YF + 1.9, 8.6), 0.12, 0.12)
        markers[f"Lights_{i}"] = (V.lantern(a, (x, YF + 1.9, 7.25), s=0.85), None)
    # grue a tour (retiree par le code a l'etape 3)
    a.group = "Worksite"
    cx, cy = CRANE
    a.bx("Concrete", (cx - 2.5, cy - 2.5, 0.0), (cx + 2.5, cy + 2.5, 1.4), bevel=0.05)
    for i, (ox, oy) in enumerate(((-1.4, -1.4), (1.4, -1.4), (-1.4, 1.4), (1.4, 1.4))):
        a.bx("Concrete", (cx + ox - 1.0, cy + oy - 1.0, 1.4), (cx + ox + 1.0, cy + oy + 1.0, 2.6), bevel=0.04)
    lattice(a, "Yellow", (cx, cy, 2.6), (cx, cy, JIB_Z - 0.4), 2.4, 13)
    a.bx("Yellow", (cx - 1.6, cy - 1.6, JIB_Z - 0.4), (cx + 1.6, cy + 1.6, JIB_Z + 0.4))                   # couronne d'orientation
    a.bx("Yellow", (cx - 1.0, cy + 1.2, JIB_Z - 3.4), (cx + 1.4, cy + 3.4, JIB_Z - 0.4))                  # cabine
    a.bx("GlassDark", (cx - 1.05, cy + 1.6, JIB_Z - 2.6), (cx + 1.45, cy + 3.45, JIB_Z - 1.0))
    # fleche (section triangulaire) vers -X, contre-fleche vers +X, pointe en A, tirants
    jx0, jx1 = -20.0, cx - 1.2
    for oy, oz in ((-0.8, 0.0), (0.8, 0.0), (0.0, 1.6)):
        a.beam("Yellow", (jx0, cy + oy, JIB_Z + 0.4 + oz), (jx1, cy + oy, JIB_Z + 0.4 + oz), 0.16, 0.16)
    n = 12
    for k in range(n):
        xa = jx1 + (jx0 - jx1) * k / n
        xb = jx1 + (jx0 - jx1) * (k + 1) / n
        for oy in (-0.8, 0.8):
            a.beam("Yellow", (xa, cy + oy, JIB_Z + 0.4), (xb, cy, JIB_Z + 2.0), 0.1, 0.1)
        a.beam("Yellow", (xb, cy - 0.8, JIB_Z + 0.4), (xb, cy + 0.8, JIB_Z + 0.4), 0.1, 0.1)
    cjx = BOX[1][0] - 0.6
    for oy in (-0.8, 0.8):
        a.beam("Yellow", (cx + 1.2, cy + oy, JIB_Z + 0.4), (cjx, cy + oy, JIB_Z + 0.4), 0.16, 0.16)
    a.bx("Yellow", (cx + 1.2, cy - 0.9, JIB_Z + 0.3), (cjx, cy + 0.9, JIB_Z + 0.5))
    for k in range(3):
        a.bx("Concrete", (cjx - 0.9 - k * 0.95, cy - 0.85, JIB_Z - 1.6), (cjx - 0.05 - k * 0.95, cy + 0.85, JIB_Z + 0.3))
    apex = (cx, cy, JIB_Z + 7.6)
    for ox, oy in ((-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)):
        a.beam("Yellow", (cx + ox, cy + oy, JIB_Z + 0.4), apex, 0.16, 0.16)
    for tx in (jx0 + 14.0, jx0 + 30.0):
        a.beam("Steel", apex, (tx, cy, JIB_Z + 2.0), 0.06, 0.06)
    a.beam("Steel", apex, (cjx - 0.5, cy, JIB_Z + 0.5), 0.06, 0.06)
    # chariot, cable, crochet, charge de poutres suspendue au-dessus du rez
    tr = -4.0
    a.bx("Iron", (tr - 0.7, cy - 1.0, JIB_Z - 0.3), (tr + 0.7, cy + 1.0, JIB_Z + 0.35))
    for ox in (-0.3, 0.3):
        a.beam("Steel", (tr + ox, cy, JIB_Z - 0.3), (tr + ox, cy, 27.8), 0.05, 0.05)
    a.bx("Yellow", (tr - 0.55, cy - 0.35, 26.6), (tr + 0.55, cy + 0.35, 27.8))
    a.beam("Iron", (tr, cy, 26.6), (tr, cy, 25.6), 0.15, 0.15)
    for ox in (-2.0, 2.0):
        a.beam("Steel", (tr, cy, 25.6), (tr + ox, cy, 23.6), 0.05, 0.05)
    for j in range(3):
        a.bx("WoodLight", (tr - 4.0, cy - 1.0 + j * 0.68, 22.8), (tr + 4.0, cy - 0.4 + j * 0.68, 23.4), grain=(1, 0, 0))
        a.bx("WoodLight", (tr - 4.0, cy - 0.8 + j * 0.6, 23.4), (tr + 4.0, cy - 0.3 + j * 0.6, 24.0), grain=(1, 0, 0))
    a.group = None
    cols.add("CraneBase", (cx - 2.5, cy - 2.5, 0.0), (cx + 2.5, cy + 2.5, 2.6))
    cols.add("CraneMast", (cx - 1.3, cy - 1.3, 2.6), (cx + 1.3, cy + 1.3, JIB_Z))
    # neige
    for c, s in (((BX + 1.8, -8.0, 0), (1.2, 4.0, 0.9)), ((-BX - 1.6, 4.0, 0), (1.0, 2.0, 0.7)),
                 ((0.0, YB - 1.0, 0), (5.0, 1.0, 0.8)), ((-12.0, YF + 2.0, 0), (2.2, 1.0, 0.6))):
        V.drift(a, c, s, sub=1)
    for i, ((x, y), look) in enumerate(SCAFFOLDS, start=1):
        markers[f"Scaffold_{i}"] = ((x, y, 0.0), look)
    for i, ((x, y), look, _) in enumerate(PILES, start=1):
        markers[f"Pile_{i}"] = ((x, y, 0.0), look)
    markers["Door"] = ((0.0, PORCH[3] + 2.0, 0.0), (0, 1, 0))
    markers["CraneHook"] = ((tr, cy, 25.6), None)
    V.anchor(a, *BOX)
    cols.add("Ground", (-BX - 0.8, YB - 0.8, 0), (BX + 0.8, YF + 0.8, F1))
    cols.add("Porch", (px0, py0, 0), (px1, py1, SOCLE))
    cols.add("Step", (-4.5, py1, 0), (4.5, py1 + 1.1, SOCLE / 2))
    return dict(cols=cols, markers=markers, expect=(64.0, 66.0, 44.0), attrs={"Stage": 1}, sleep_glass=True,
                groups_doc=["Socle de béton, **rez de pierre** 44 × 26 studs (texture `rustic_stone_wall_02`) haut de 13 "
                            "studs, **piliers de pierre** aux 4 angles (4,4 studs, saillie 0,8), porte double de 8 studs "
                            "sous linteau de pierre, 4 grandes fenêtres en façade, fenêtres à volets ouverts sur les côtés "
                            "et l'arrière ; perron de pierre et marche (x ± 6,5, jusqu'à y = 13,9 : la plaque reste libre).",
                            "Bandeau du plancher du 1er à 13-14 studs, plancher enneigé, **abouts de solives et consoles** "
                            "des balcons du 1er déjà posés (le chantier se lit depuis la caméra de construction).",
                            "**Grue à tour** jaune (pièces `MET_Hotel_1_Worksite_*`) à l'arrière droit : lest de béton, mât "
                            "en treillis de 2,4 studs, cabine, flèche de 47 studs vers −X à 58 studs, contre-flèche et "
                            "contrepoids, pointe et tirants, chariot, crochet (`CraneHook`) et charge de poutres. Reste à "
                            "l'étape 2, **cachée par le code à l'étape 3** avec les échafaudages et les tas.",
                            "Lanternes de chantier `Lights_1`, `Lights_2` sur les piliers avant ; `Door` devant les marches.",
                            "**Échafaudages et tas (aucun nouveau modèle)** : `Scaffold_1`, `_2` contre le côté gauche, "
                            "`Scaffold_3`, `_4` contre l'arrière (= `MET_SummitChalet_Scaffold_A`, LookVector vers le mur ; "
                            "l'arrière s'arrête à −21,94 studs, dans l'emprise) ; `Pile_1` = `MET_SummitChalet_Piles_A`, "
                            "`Pile_2` = `_Piles_B` aux coins avant, hors de la plaque. Gardés à l'étape 2, retirés à l'étape 3."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_hotel2(a):
    cols, markers = V.Cols(), {}
    # deux etages de madriers, bandeau entre etages, piliers de pierre jusqu'a la sabliere
    a.bx("WoodDark", (-BX, YB, F1), (BX, YF, EAVE - 0.5))
    a.bx("Timber", (-BX - 0.25, YB - 0.25, F2 - 0.8), (BX + 0.25, YF + 0.25, F2), grain=(1, 0, 0))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, EAVE - 0.6), (BX + 0.2, y1, EAVE), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, EAVE - 0.6), (x1, YF + 0.2, EAVE), grain=(0, 1, 0))
    piers(a, F1, EAVE, cap=True)
    # facade : porte-fenetres sur les balcons (1er : fenetre au-dessus du porche), cotes et arriere : fenetres a volets
    for z in (F1, F2):
        for x in (-14.0, -7.0, 0.0, 7.0, 14.0):
            if z == F1 and x == 0.0:
                V.window(a, "F", YF, x, F1 + 3.4, 2.8, 4.0, frame="WoodLight", sill="WoodLight")
            else:
                V.window(a, "F", YF, x, z + 0.35, 2.6, 6.8, frame="WoodLight", sill="WoodLight")
        for x in (-14.0, -5.0, 5.0, 14.0):
            V.window(a, "B", YB, x, z + 2.4, 2.6, 4.4, frame="WoodLight", sill="WoodLight", shutters=(None, True))
        for face, plane in (("L", -BX), ("R", BX)):
            for s in (-11.5, -4.0, 2.5):
                V.window(a, face, plane, s, z + 2.4, 2.6, 4.4, frame="WoodLight", sill="WoodLight", shutters=(None, True))
    # balcons (le 1er est coupe par le porche de l'etape 3)
    for i, (x0, x1) in enumerate(BAL1, start=1):
        balcony(a, cols, f"Balcony1_{i}", x0, x1, F1, consoles=False)
    for i, (x0, x1) in enumerate(BAL2, start=1):
        balcony(a, cols, f"Balcony2_{i}", x0, x1, F2)
    # plancher des combles enneige et charpente apparente (cachee par le toit de l'etape 3)
    a.bx("WoodLight", (-BX + 0.2, YB + 0.2, EAVE), (BX - 0.2, YF - 0.2, EAVE + 0.15), grain=(1, 0, 0))
    a.bx("Snow", (-BX + 0.8, YB + 0.8, EAVE + 0.15), (BX - 0.8, YF - 1.0, EAVE + 0.5), bevel=0.12, smooth=True)
    top = roof_z(0.0) - 0.6
    for y in (YB + 0.8, CY - 6.5, CY, CY + 6.5, YF - 0.8):
        for sx in (-1, 1):
            a.beam("Timber", (sx * (BX - 0.5), y, EAVE + 0.1), (0.0, y, top), 0.5, 0.7)
        zt = EAVE + 6.0
        xt = BX - 0.5 - (zt - EAVE) / TANP
        a.beam("Timber", (-xt, y, zt), (xt, y, zt), 0.4, 0.55)
        a.beam("Timber", (0.0, y, EAVE + 0.4), (0.0, y, top - 0.2), 0.45, 0.45)
    a.beam("Timber", (0.0, YB + 0.5, top - 0.1), (0.0, YF - 0.5, top - 0.1), 0.55, 0.6)
    for sx in (-1, 1):
        x = sx * 11.0
        a.beam("Timber", (x, YB + 0.5, roof_z(x) - 1.0), (x, YF - 0.5, roof_z(x) - 1.0), 0.5, 0.55)
    markers["Lights_3"] = ((0.0, YF - 2.0, F1 + 4.0), None)
    markers["Lights_4"] = ((0.0, YF - 2.0, F2 + 4.0), None)
    V.anchor(a, *BOX)
    cols.add("Floors", (-BX - 0.8, YB - 0.8, F1), (BX + 0.8, YF + 0.8, EAVE))
    return dict(cols=cols, markers=markers, expect=(64.0, 66.0, 44.0), attrs={"Stage": 2}, sleep_glass=True,
                groups_doc=["**Deux étages de madriers** (texture `wood_plank_wall`) de 11 et 10,4 studs sur le rez de "
                            "l'étape 1, bandeau entre étages, sablière à 35,4 ; **piliers de pierre** prolongés jusqu'à la "
                            "sablière, chapeautés.",
                            "**Balcons** à balustres découpés (planche 71) : 1er étage en deux parties (x de −17,4 à −7,4 et "
                            "de 7,4 à 17,4, sur les solives de l'étape 1 : le porche de l'étape 3 prend le milieu), 2e étage "
                            "sur toute la largeur entre les piliers, sur consoles ; porte-fenêtres derrière, fenêtres à volets "
                            "sur les côtés et l'arrière.",
                            "Plancher des combles enneigé et **charpente apparente** (5 fermes, faîtage, pannes), cachée "
                            "sous le toit de l'étape 3. `Lights_3`, `Lights_4` : lumière derrière les porte-fenêtres."])


# ------------------------------------------------------------------------------------------------ etape 3
def flower_box(a, x0, x1, y, z):
    """Jardiniere de bois garnie de branches de sapin, posee sur la main courante (le long de X)."""
    a.bx("WoodDark", (x0, y - 0.35, z), (x1, y + 0.35, z + 0.6), grain=(1, 0, 0))
    a.bx("Fir", (x0 + 0.05, y - 0.45, z + 0.5), (x1 - 0.05, y + 0.45, z + 1.15), bevel=0.2, smooth=True)
    a.bx("Snow", (x0 + 0.2, y - 0.3, z + 1.1), (x1 - 0.2, y + 0.3, z + 1.25), bevel=0.06, smooth=True)


def suitcase(a, x, y, z, w, d, h, key, rot=0.0):
    a.box(key, (w, d, h), (x, y, z + h / 2), rot=(0, 0, rot), bevel=0.06)
    a.box("Iron", (w * 0.4, 0.12, 0.12), (x, y, z + h + 0.12), rot=(0, 0, rot))
    a.box("Leather", (w + 0.04, d + 0.04, 0.12), (x, y, z + h * 0.55), rot=(0, 0, rot))


def build_hotel3(a):
    cols, markers = V.Cols(), {}
    # grand toit a 32° (pignon vers la facade), neige epaisse, rives, glacons
    ridge = a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.7, snow=1.2, ridge_axis="Y", cx=0.0, cy=CY,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - TANP * OV
    for yy in (YF + OV - 0.2, YB - OV + 0.2):
        for s in (-1, 1):
            a.beam("Timber", (s * (BX + OV), yy, eave_z + 0.35), (0.0, yy, roof_z(0.0) + 0.35), 0.4, 0.9)
    for s in (-1, 1):
        V.icicles_y(a, YB - OV + 0.6, YF + OV - 0.6, s * (BX + OV - 0.3), eave_z + 0.1, 14, hmax=1.6, seed=s * 2.3)
    # pignon : abouts de pannes, aisseliers, fenetres, balcon des combles
    gy = CY + (YF - YB - 0.02) / 2
    for x in (-15.0, -7.5, 0.0, 7.5, 15.0):
        z = roof_z(x) - 0.9 if x else roof_z(0.0) - 1.0
        a.bx("Timber", (x - 0.35, gy, z - 0.7), (x + 0.35, YF + OV - 0.1, z), grain=(0, 1, 0))
    for s in (-1, 1):
        a.beam("Timber", (s * 9.0, gy + 0.3, EAVE + 5.4), (s * 7.5, YF + OV - 0.6, roof_z(7.5) - 1.6), 0.35, 0.35)
        a.beam("Timber", (s * 4.5, gy + 0.3, EAVE + 8.6), (s * 1.0, gy + 0.3, roof_z(1.0) - 1.1), 0.35, 0.45)
    for x in (-5.4, 0.0, 5.4):
        h = 4.6 if x == 0.0 else 3.6
        V.window(a, "F", gy, x, EAVE + 0.6 if x == 0.0 else EAVE + 1.0, 2.4 if x else 3.0, h, frame="WoodLight", sill="WoodLight")
    # balcon des combles (petit, sous le debord)
    bz = EAVE + 0.4
    a.bx("WoodLight", (-8.6, gy, bz - 0.4), (8.6, gy + 2.2, bz), grain=(1, 0, 0))
    for x in (-8.0, -4.0, 0.0, 4.0, 8.0):
        a.bx("Timber", (x - 0.25, gy, bz - 0.9), (x + 0.25, gy + 2.0, bz - 0.4), grain=(0, 1, 0))
    rt = bz + 3.0
    a.bx("WoodLight", (-8.7, gy + 1.8, rt), (8.7, gy + 2.25, rt + 0.3), grain=(1, 0, 0))
    a.bx("Snow", (-8.6, gy + 1.82, rt + 0.3), (8.6, gy + 2.23, rt + 0.48), bevel=0.06, smooth=True)
    for i in range(21):
        x = -8.3 + 16.6 * i / 20
        w = 0.6 if i % 2 == 0 else 0.34
        a.bx("WoodLight", (x - w / 2, gy + 1.9, bz), (x + w / 2, gy + 2.05, rt), grain=(0, 0, 1))
    for x in (-8.6, 8.6):
        a.bx("WoodLight", (x - 0.15, gy, rt), (x + 0.15, gy + 2.2, rt + 0.3), grain=(0, 1, 0))
    cols.add("AtticBalcony", (-8.6, gy, bz - 0.4), (8.6, gy + 2.25, rt + 0.3))
    # cheminees de pierre
    markers["Smoke_1"] = (V.chimney(a, -11.0, -6.0, roof_z(-11.0) - 0.8, roof_z(-11.0) + 4.8, w=2.6), None)
    markers["Smoke_2"] = (V.chimney(a, 12.0, -13.0, roof_z(12.0) - 0.8, roof_z(12.0) + 4.4, w=2.4), None)
    # jardinieres de sapin sur les balcons
    for x0, x1 in BAL1:
        for k in range(3):
            xa = x0 + 0.5 + k * (x1 - x0 - 1.0) / 3
            flower_box(a, xa + 0.2, xa + (x1 - x0 - 1.0) / 3 - 0.2, YF + BAL_D - 0.2, F1 + 3.7)
    for k in range(8):
        xa = -17.0 + k * 34.0 / 8
        flower_box(a, xa + 0.25, xa + 34.0 / 8 - 0.25, YF + BAL_D - 0.2, F2 + 3.7)
    # petites lumieres sous les balcons (allumage d'un coup)
    g = a.group
    a.group = "Downlights"
    for z, spans in ((F1 - 0.8, BAL1), (F2 - 0.8, BAL2)):
        for x0, x1 in spans:
            n = max(2, int((x1 - x0) / 4.0))
            for i in range(n):
                x = x0 + (x1 - x0) * (i + 0.5) / n
                a.cyl("Light", 0.22, 0.1, (x, YF + 1.6, z - 0.1), seg=6)
    a.group = g
    markers["Lights_5"] = ((0.0, YF + 1.6, F2 - 1.2), None)
    # porche a pignon : piliers de pierre, poteaux, linteau, toit enneige, aisseliers
    px0, px1, py0, py1 = PORCH
    pz = 10.6
    for sx in (-1, 1):
        x = sx * 5.6
        a.bx("Stone", (x - 0.8, py1 - 1.9, SOCLE), (x + 0.8, py1 - 0.3, SOCLE + 3.0), bevel=0.05)
        a.bx("Timber", (x - 0.4, py1 - 1.5, SOCLE + 3.0), (x + 0.4, py1 - 0.7, pz), grain=(0, 0, 1))
        a.beam("Timber", (x, py1 - 1.1, pz - 2.4), (x - sx * 2.2, py1 - 1.1, pz - 0.2), 0.32, 0.32)
        a.bx("Timber", (x - 0.35, YF, pz - 0.6), (x + 0.35, py1 - 0.7, pz), grain=(0, 1, 0))
        cols.add(f"PorchPost{'R' if sx > 0 else 'L'}", (x - 0.8, py1 - 1.9, SOCLE), (x + 0.8, py1 - 0.3, pz))
    a.bx("Timber", (-6.1, py1 - 1.55, pz - 0.6), (6.1, py1 - 0.65, pz), grain=(1, 0, 0))
    pr = a.gable_roof(12.4, py1 - 0.6 - YF, pz, 38.0, overhang=0.9, thick=0.45, snow=1.0, ridge_axis="Y", cx=0.0,
                      cy=(YF + py1 - 0.6) / 2, roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    pgy = (YF + py1 - 0.6) / 2 + (py1 - 0.6 - YF - 0.02) / 2
    for s in (-1, 1):
        a.beam("Timber", (s * 7.1, py1 + 0.2, pz - 0.9 * math.tan(R(38)) + 0.3), (0.0, py1 + 0.2, pz + 6.2 * math.tan(R(38)) + 0.35), 0.3, 0.6)
        a.beam("Timber", (s * 3.2, pgy + 0.2, pz + 0.1), (s * 0.4, pgy + 0.2, pz + 3.6), 0.28, 0.32)
    a.bx("Timber", (-0.25, pgy, pz), (0.25, pgy + 0.3, pz + 4.3), grain=(0, 0, 1))
    V.icicles(a, -6.8, 6.8, py1 + 0.1, pz - 0.6, 9, hmax=0.9, seed=1.1)
    cols.add("PorchRoof", (-7.0, YF, pz), (7.0, py1 + 0.3, pr - 1.0))
    # lanternes : de chaque cote de la porte, sur les piliers du porche
    for i, x in enumerate((-3.9, 3.9), start=6):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 5.6, s_=0.85), None)
    for i, sx in enumerate((-1, 1), start=8):
        markers[f"Lights_{i}"] = (V.lantern(a, (sx * 5.6, py1 - 1.1, SOCLE + 3.0), s=0.7), None)
    # enseigne pendue a une potence de fer devant le pilier avant droit (panneau vierge, SurfaceGui « Hotel »)
    sx_, sy_ = BX + 0.8 - PIER / 2, YF + 0.8
    a.bx("Iron", (sx_ - 0.3, sy_, 20.6), (sx_ + 0.3, sy_ + 0.15, 22.6))
    a.beam("Iron", (sx_, sy_ + 0.1, 22.2), (sx_, sy_ + 2.6, 22.2), 0.14, 0.14)
    a.beam("Iron", (sx_, sy_ + 0.1, 20.8), (sx_, sy_ + 1.8, 22.15), 0.1, 0.1)
    for dx in (-1.3, 1.3):
        a.beam("Iron", (sx_ + dx * 0.3, sy_ + 2.4, 22.15), (sx_ + dx, sy_ + 2.4, 21.2), 0.05, 0.05)
    a.bx("Iron", (sx_ - 1.6, sy_ + 2.2, 22.1), (sx_ + 1.6, sy_ + 2.6, 22.25))
    sc = V.sign_board(a, (sx_, sy_ + 2.4, 19.1), 3.6, 4.0, t=0.22, snow=True)
    markers["Sign"] = (sc, (0, 1, 0))
    markers["Lights_10"] = (V.wall_lantern(a, "F", sy_, sx_ - 2.6, 18.0, s_=0.7), None)
    # valises devant la porte (sur le perron), sapins en bac
    suitcase(a, -3.6, YF + 2.6, SOCLE, 1.7, 0.75, 2.3, "Leather", rot=R(8))
    suitcase(a, -4.9, YF + 3.4, SOCLE, 1.4, 0.65, 1.8, "WoolNavy", rot=R(-12))
    a.box("Leather", (2.0, 1.2, 0.9), (3.9, YF + 2.8, SOCLE + 0.45), rot=(0, 0, R(-6)), bevel=0.08)        # sac de voyage
    a.box("Iron", (0.9, 0.12, 0.3), (3.9, YF + 2.8, SOCLE + 1.0), rot=(0, 0, R(-6)))
    cols.add("Luggage", (-5.7, YF + 2.0, SOCLE), (-2.7, YF + 3.8, SOCLE + 2.3))
    for x, y in ((-8.0, py1 - 0.5), (8.0, py1 - 0.5), (-18.5, YF + 4.6), (18.5, YF + 4.6)):
        V.planter_fir(a, x, y, 0.0, s=1.0)
        cols.add(f"Planter_{len(cols)}", (x - 0.8, y - 0.8, 0), (x + 0.8, y + 0.8, 1.3))
    # terrasse a parasols sur le cote droit (planche 11) : platelage, garde-corps, 2 tables
    tx0, tx1, ty0, ty1, tz = BX + 1.2, 31.6, -8.0, 10.0, 0.6
    a.bx("WoodLight", (tx0, ty0, 0.0), (tx1, ty1, tz), grain=(0, 1, 0))
    for (p0, p1) in (((tx1 - 0.2, ty0 + 0.2), (tx1 - 0.2, ty1 - 0.2)), ((tx0 + 0.2, ty0 + 0.2), (tx1 - 0.2, ty0 + 0.2)),
                     ((tx0 + 3.0, ty1 - 0.2), (tx1 - 0.2, ty1 - 0.2))):
        L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        n = max(1, int(L / 3.0))
        for k in range(n + 1):
            t = k / n
            px, py = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            a.bx("Timber", (px - 0.2, py - 0.2, tz), (px + 0.2, py + 0.2, tz + 3.2), grain=(0, 0, 1))
        a.beam("WoodLight", (p0[0], p0[1], tz + 3.0), (p1[0], p1[1], tz + 3.0), 0.3, 0.3)
        a.beam("WoodLight", (p0[0], p0[1], tz + 1.5), (p1[0], p1[1], tz + 1.5), 0.2, 0.2)
        a.beam("Snow", (p0[0], p0[1], tz + 3.25), (p1[0], p1[1], tz + 3.25), 0.34, 0.18)
        cols.add(f"TerraceRail_{len(cols)}", (min(p0[0], p1[0]) - 0.25, min(p0[1], p1[1]) - 0.25, tz),
                 (max(p0[0], p1[0]) + 0.25, max(p0[1], p1[1]) + 0.25, tz + 3.4))
    cols.add("Terrace", (tx0, ty0, 0), (tx1, ty1, tz))
    seats = []
    for i, (x, y) in enumerate(((27.6, 4.8), (27.6, -3.2)), start=1):
        seats += V.bistro_table(a, x, y, tz, chairs=3, cr=1.95, start=R(30 + 60 * i))
        V.parasol(a, x, y, tz, r=3.2, h=7.4, keys=("Fabric", "FabricCream"), snow=True)
        cols.add(f"Table_{i}", (x - 1.2, y - 1.2, tz), (x + 1.2, y + 1.2, tz + 2.7))
    for i, (p, look) in enumerate(seats[:2], start=1):
        markers[f"Seat_{i}"] = (p, look)
    # neige au pied, congeres
    for c, s in (((-BX - 2.0, -12.0, 0), (1.6, 3.2, 0.9)), ((14.0, YF + 1.6, 0), (2.0, 0.9, 0.6)),
                 ((-14.0, YB - 1.2, 0), (3.0, 1.0, 0.7))):
        V.drift(a, c, s, sub=1)
    markers["Guest_1"] = ((-2.2, PORCH[3] + 2.5, 0.0), (0, -1, 0))
    markers["Guest_2"] = ((2.4, PORCH[3] + 3.0, 0.0), (0, -1, 0))
    V.anchor(a, *BOX)
    cols.add("Roof", (-BX - OV, YB - OV, EAVE), (BX + OV, YF + OV, ridge - 1.5))
    return dict(cols=cols, markers=markers, expect=(64.0, 66.0, 44.0), attrs={"Stage": 3}, sleep_glass=True,
                groups_doc=["**Grand toit à 32°** (pignon vers la façade, débord de 2 studs), neige épaisse, rives "
                            "moulurées, glaçons ; **2 cheminées** de pierre (`Smoke_1`, `Smoke_2`).",
                            "Pignon habillé : abouts de pannes, aisseliers, 3 fenêtres, **balcon des combles** à balustres ; "
                            "**jardinières de sapin** sur tous les balcons ; petites lumières sous les balcons "
                            "`MET_Hotel_3_Downlights_Light` (une pièce : allumage d'un coup, `Lights_5`).",
                            "**Porche à pignon** sur piliers de pierre et poteaux de bois (aisseliers, poinçon, glaçons), "
                            "lanternes `Lights_6`, `Lights_7` de chaque côté de la porte et `Lights_8`, `Lights_9` sur les "
                            "piliers.",
                            "**Enseigne vierge** `MET_Hotel_3_Sign_WoodLight` (3,6 × 4 studs, face vers −Z) pendue à une "
                            "potence de fer devant le pilier avant droit, à hauteur du 1er étage (planche 71) : repère "
                            "`Sign`, SurfaceGui « Hôtel » posé par le jeu ; lanterne `Lights_10`.",
                            "**Valises devant la porte** (2 valises, un sac de voyage, sur le perron) ; 4 sapins en bac ; "
                            "**terrasse à parasols** sur le côté droit (planche 11) : platelage, garde-corps enneigé, 2 tables "
                            "de bistrot à 3 chaises, parasols rouge et crème (`Seat_1`, `Seat_2`).",
                            "Repères `Guest_1`, `Guest_2` : clients qui arrivent (PNJ posés par le code, budget D3). Toutes "
                            "les vitres des 3 étapes sont **éteintes** par défaut (attribut `GlowColor`) : le code les "
                            "allume le soir une fois l'hôtel ouvert.",
                            "À cette étape le code retire les 4 échafaudages et les 2 tas, et cache la grue "
                            "(`MET_Hotel_1_Worksite_*`)."])


# ------------------------------------------------------------------------------------------------ rendu
def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before]


def pose(objs, pos, look):
    rz = math.atan2(look[1], look[0]) - math.pi / 2
    for o in objs:
        o.matrix_world = (K.mat4((pos[0] * V.U, pos[1] * V.U, 0.0), (0, 0, rz)) @ o.matrix_world)


def render(sc, built, mdir):
    s1, s2, s3 = (b["objs"] for b in built)
    V.apply_preview_materials(root, s1 + s2 + s3)
    bdir = os.path.join(root, "assets", "models", "buildings")
    temp = []
    for (x, y), look in SCAFFOLDS:
        objs = import_fbx(os.path.join(bdir, "summit_chalet_scaffold_a.fbx"))
        pose(objs, (x, y), look)
        temp += objs
    for (x, y), look, nm in PILES:
        objs = import_fbx(os.path.join(bdir, f"summit_chalet_{nm.lower()}.fbx"))
        pose(objs, (x, y), look)
        temp += objs
    V.apply_preview_materials(root, [o for o in temp if o.type == "MESH"])
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 0.0, 16.5)
    paths = []
    for tag, show2, show3 in (("etape1", False, False), ("etape2", True, False), ("etape3", True, True)):
        for o in s2:
            o.hide_render = not show2
        for o in s3:
            o.hide_render = not show3
        for o in temp + [o for o in s1 if "_Worksite_" in o.name]:
            o.hide_render = show3
        paths += V.render_views(root, sc, (-32, -22, 0), (32, 22, 60), [(tag, (0.55, 1.0, 0.45), 40)],
                                os.path.join(mdir, "hotel_tmp"), res=(760, 680), zoom=1.3)
    paths += V.render_views(root, sc, (-32, -22, 0), (32, 22, 56), [("vue55", (0.35, 0.6, 1.0), 40),
                                                                    ("arriere", (-0.75, -0.9, 0.45), 40)],
                            os.path.join(mdir, "hotel_tmp"), res=(760, 680), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "hotel_sheet.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/v1/hotel_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.5 (hôtel, 3 plaques : « Fondations et rez » : rez en pierre, "
           "échafaudage, grue ; « Étages et balcons » : deux étages en bois, balcons ; « Toit, enseigne, 1re nuit » : toit "
           "enneigé, enseigne « Hôtel », fenêtres allumées le soir, valises devant la porte) et §4 (lot V1-0). Emplacements "
           "`Hotel_A` (−100 ; −100) et `Hotel_B` (125 ; −98), cran 0, emprise **64 × 44 studs** (`Config/ValleyTemplate`). "
           "Bâtiment fini = palier 3 de la planche 71 (avec la terrasse à parasols de la planche 11) ; les étapes sont un "
           "chantier, comme l'école, pas les paliers « blocs » de la planche. Aucun texte, aucune marque (ni « ALPIKA », ni "
           "étoiles : les flocons du Guide sont sur la plaque d'entrée de la station).", "",
           "Les trois étapes partagent la boîte `_Anchor` (64 × 66 × 44 studs ; 66 = pointe de la grue) : même `FinishImport`, "
           "même pivot ; elles s'empilent sans rien remplacer (étages sur le bandeau à 13-14, toit sur la sablière à 35,4). "
           "Planche : les trois états sous le même angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux "
           "repères, étape 3 sans), la vue de la caméra de construction (55°) et l'arrière ; silhouette rouge = avatar de "
           "5 studs devant la plaque."],
    sections=[("Emplacement `Hotel_A` et terrain des débutants", [
        "- `Hotel_A` est au cran 0 (façade vers −Z) : l'arrière du modèle est du côté du terrain des débutants (rectangle "
        "x −150 à −110, z −86 à −26 m). **Rien ne dépasse l'arrière de l'emprise** (y = −22 studs Blender = +22 studs Roblox "
        "= 8,8 m du centre) : bord arrière à z = −91,2 m, soit **5,2 m de marge** avec le terrain (consigne : 5 m). Les "
        "échafaudages arrière s'arrêtent à 21,94 studs ; la grue et la terrasse sont dans l'emprise (x ≤ 31,6)."]),
              ("Échafaudage de l'hôtel : réutilisation, pas de nouveau modèle", [
        "- Mêmes modules que l'école : `MET_SummitChalet_Scaffold_A` (asset 80619292838672), `MET_SummitChalet_Piles_A` "
        "(117276744028781) et `_Piles_B` (117778312502310). **Aucun envoi Open Cloud de plus.** Pour chaque copie : "
        "`module:PivotTo(markers.<nom>.WorldCFrame)`.",
        "- La grue fait partie de `MET_Hotel_1` (pièces `Worksite`, cachées par le code à l'étape 3) : un seul envoi."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Pas d'intérieur : l'hôtel ne se visite pas ; la vie vient des vitres (éteintes le jour, allumées le soir par le "
            "code), des lanternes et des PNJ aux repères.",
            "La grue est statique (pas de rotation) ; le code peut faire tourner la flèche autour du mât s'il le veut "
            "(pièces à séparer dans ce cas : demander à l'Art)."])


V.run_pipeline(root, "model_v1_hotel.py", "hotel", "Hôtel (`MET_Hotel_1`, `_2`, `_3`)",
               [dict(name="MET_Hotel_1", builder=build_hotel1, folder="Hotel", budget=6500, file="hotel_1"),
                dict(name="MET_Hotel_2", builder=build_hotel2, folder="Hotel", budget=8000, file="hotel_2"),
                dict(name="MET_Hotel_3", builder=build_hotel3, folder="Hotel", budget=9000, file="hotel_3")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="hôtel",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
