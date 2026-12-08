# model_v1_school.py : ecole de ski de la V1 en 3 etapes de chantier (docs/design/CONTENU_V1.md §3.2, lot V1-0, DEC-066).
# Proprietaire : art-blender-artist. Meme methode et meme convention que l'auberge du village (model_village_inn.py) :
# boite commune `_Anchor`, etapes qui s'empilent, echafaudages et tas = modules DEJA importes du grand chalet poses aux
# reperes `Scaffold_*` / `Pile_*` de l'etape 1, retires par le code a l'etape 3. Aucun texte modelise : l'enseigne
# « Ecole de ski » est posee par le jeu sur le panneau vierge `_Sign` (etape 3), le pictogramme sur la pastille `Picto`.
#   Etape 1 (plaque « Terrain des debutants et tapis ») : fondations, soubassement de pierre, plancher, poteaux d'angle,
#            lanternes de chantier, echafaudages et tas (le terrain et le tapis sont des modeles a part :
#            tools/blender/model_v1_beginner.py).
#   Etape 2 (« Chalet de l'ecole ») : murs de madriers, fenetres eclairees, charpente apparente sur un plancher enneige,
#            appentis des casiers a skis (bleus), trois drapeaux aux couleurs des pistes.
#   Etape 3 (« Enseigne, moniteurs, 1er cours ») : toit enneige a 38°, pignon habille, balcon, enseigne vierge sur le
#            garde-corps, pastille du pictogramme, cheminee, guirlande, lanternes, ratelier de skis d'enfants, mat du
#            point de rassemblement ; reperes des 2 moniteurs et de la file d'enfants.
# Usage : blender --background --factory-startup --python tools/blender/model_v1_school.py -- <racine> [--no-render]
# Repere COMMUN aux 3 etapes (studs, Blender) : origine = centre de l'emprise School_A/B (48 x 40 studs), au sol ; facade
#   vers +Y Blender = -Z Roblox. La bande avant (y de 12 a 20) reste libre : c'est la place de la plaque 8 x 8.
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

BOX = ((-24.0, -20.0, 0.0), (24.0, 20.0, 30.0))
BX, YB, YF = 14.0, -15.5, 6.5            # corps 28 x 22
CY = (YF + YB) / 2
SLAB, BASE, FLOOR, EAVE = 0.5, 2.4, 2.8, 13.0
PITCH, OV = 38.0, 1.5
LEAN = (14.0, 22.4, -6.0, 4.6)          # appentis des casiers : x0, x1, y arriere, y avant
SCAFFOLDS = [((-7.0, YB - 0.3 - 1.82), (0, 1, 0)), ((7.0, YB - 0.3 - 1.82), (0, 1, 0)),
             ((-BX - 0.3 - 1.82, -10.0), (1, 0, 0)), ((-BX - 0.3 - 1.82, -2.0), (1, 0, 0))]
PILES = [((-18.5, 14.5), (0, 1, 0), "Piles_A"), ((18.5, 14.5), (0, 1, 0), "Piles_B")]
FLAGS = [((-21.0, 7.0), "FabricGreen"), ((-21.0, 4.0), "FabricBlue"), ((-21.0, 1.0), "Fabric")]
TANP = math.tan(R(PITCH))


def roof_z(x):
    """Dessous du toit principal (faitage selon Y) au droit de x."""
    return EAVE + TANP * (BX - abs(x))


# ------------------------------------------------------------------------------------------------ etape 1
def build_school1(a):
    cols, markers = V.Cols(), {}
    # dalle, soubassement de pierre (porte ouverte en facade), lisse basse
    a.bx("Concrete", (-BX - 0.4, YB - 0.4, 0), (BX + 0.4, YF + 0.4, SLAB), bevel=0.05)
    a.bx("Concrete", (LEAN[0], LEAN[2] - 0.4, 0), (LEAN[1] + 0.2, LEAN[3] + 0.2, 0.35), bevel=0.04)
    t, o = 0.9, 0.15
    walls = [((-BX - o, YB - o), (BX + o, YB - o + t)),                       # arriere
             ((-BX - o, YB - o), (-BX - o + t, YF + o)),                      # gauche
             ((BX + o - t, YB - o), (BX + o, YF + o)),                        # droite
             ((-BX - o, YF + o - t), (-3.0, YF + o)), ((3.0, YF + o - t), (BX + o, YF + o))]   # avant, porte au milieu
    for (x0, y0), (x1, y1) in walls:
        a.bx("Stone", (x0, y0, SLAB), (x1, y1, BASE))
    for y0, y1 in ((YB - 0.2, YB + 0.5), (YF - 0.5, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, BASE), (BX + 0.2, y1, FLOOR), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.2, -BX + 0.5), (BX - 0.5, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, BASE), (x1, YF + 0.2, FLOOR), grain=(0, 1, 0))
    # solives et plancher (la moitie arriere est deja planchee, l'avant montre les solives)
    y = YB + 1.4
    while y < YF - 0.6:
        a.bx("Timber", (-BX + 0.5, y - 0.25, BASE), (BX - 0.5, y + 0.25, FLOOR), grain=(1, 0, 0))
        y += 2.2
    a.bx("WoodLight", (-BX + 0.5, YB + 0.5, FLOOR), (BX - 0.5, -3.0, FLOOR + 0.15), grain=(1, 0, 0))
    a.bx("Snow", (-9.0, YB + 1.2, FLOOR + 0.15), (5.0, -6.0, FLOOR + 0.4), bevel=0.1, smooth=True)
    a.bx("WoodLight", (-BX + 0.5, -0.6, FLOOR), (-BX + 4.5, 2.6, FLOOR + 0.15), grain=(0, 1, 0))   # passerelle de planches
    # poteaux d'angle (la structure commence), seuil, marches de l'entree
    for x in (-BX, BX):
        for yy in (YB, YF):
            a.bx("Timber", (x - 0.45, yy - 0.45, FLOOR), (x + 0.45, yy + 0.45, EAVE - 0.6), grain=(0, 0, 1))
    for k in range(3):
        z0 = k * (FLOOR / 3)
        a.bx("Concrete", (-3.0, YF + 0.4 + (2 - k) * 1.0 - 0.0, z0), (3.0, YF + 0.4 + (3 - k) * 1.0, z0 + FLOOR / 3), bevel=0.04)
    a.bx("Snow", (-2.9, YF + 2.5, FLOOR / 3), (-1.9, YF + 3.35, FLOOR / 3 + 0.18), bevel=0.06, smooth=True)
    # pile de planches, chevalet, echelle contre le poteau avant gauche
    for k in range(5):
        a.bx("WoodLight", (5.0, -12.0 + (k % 2) * 0.1, FLOOR + 0.15 + k * 0.3), (12.0, -9.6 + (k % 2) * 0.1, FLOOR + 0.43 + k * 0.3),
             grain=(1, 0, 0))
    a.bx("Snow", (5.1, -11.9, FLOOR + 1.65), (11.9, -9.6, FLOOR + 1.85), bevel=0.06, smooth=True)
    for sx in (-1, 1):
        a.beam("Timber", (-8.0 + sx * 1.2, -1.5, FLOOR + 0.15), (-8.0 + sx * 0.6, -1.5, FLOOR + 2.4), 0.2, 0.2)
        a.beam("Timber", (-8.0 + sx * 1.2, 0.5, FLOOR + 0.15), (-8.0 + sx * 0.6, 0.5, FLOOR + 2.4), 0.2, 0.2)
    a.bx("WoodLight", (-8.8, -1.8, FLOOR + 2.4), (-7.2, 0.8, FLOOR + 2.7), grain=(0, 1, 0))
    lx0, lx1 = (-BX - 0.5, YF + 2.6, 0.0), (-BX - 0.5, YF + 0.5, 9.5)
    a.group = "Worksite"                                # echelle : retiree par le code a l'etape 3 (avec l'echafaudage)
    for dx in (-0.55, 0.55):
        a.beam("Timber", (lx0[0] + dx, lx0[1], lx0[2]), (lx1[0] + dx, lx1[1], lx1[2]), 0.16, 0.16)
    for k in range(1, 9):
        tt = k / 9
        p = Vector(lx0).lerp(Vector(lx1), tt)
        a.beam("WoodLight", (p.x - 0.6, p.y, p.z), (p.x + 0.6, p.y, p.z), 0.12, 0.12)
    a.group = None
    # lanternes de chantier sur les poteaux avant (potence)
    for i, sx in enumerate((-1, 1), start=1):
        x = sx * BX
        a.beam("Iron", (x, YF + 0.45, 7.4), (x, YF + 1.4, 7.4), 0.12, 0.12)
        markers[f"Lights_{i}"] = (V.lantern(a, (x, YF + 1.4, 6.05), s=0.85), None)
    for c, s in (((BX + 0.8, -12.0, 0), (1.2, 2.6, 0.8)), ((-BX - 0.6, 5.0, 0), (1.0, 1.8, 0.7)),
                 ((0.0, YB - 0.8, 0), (4.0, 1.1, 0.8))):
        V.drift(a, c, s, sub=1)
    for i, ((x, yy), look) in enumerate(SCAFFOLDS, start=1):
        markers[f"Scaffold_{i}"] = ((x, yy, 0.0), look)
    for i, ((x, yy), look, _) in enumerate(PILES, start=1):
        markers[f"Pile_{i}"] = ((x, yy, 0.0), look)
    markers["Door"] = ((0.0, YF + 4.0, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Base", (-BX - 0.4, YB - 0.4, 0), (BX + 0.4, YF + 0.4, FLOOR))
    for k in range(3):
        cols.add(f"Step_{k + 1}", (-3.0, YF + 0.4 + (2 - k) * 1.0, 0), (3.0, YF + 0.4 + (3 - k) * 1.0, (k + 1) * FLOOR / 3))
    for i, (x, yy) in enumerate(((-BX, YB), (BX, YB), (-BX, YF), (BX, YF)), start=1):
        cols.add(f"Post_{i}", (x - 0.45, yy - 0.45, FLOOR), (x + 0.45, yy + 0.45, EAVE - 0.6))
    cols.add("Planks", (5.0, -12.0, FLOOR), (12.0, -9.5, FLOOR + 1.9))
    return dict(cols=cols, markers=markers, expect=(48.0, 30.0, 40.0), attrs={"Stage": 1},
                groups_doc=["Dalle de béton, soubassement de pierre (porte ouverte au milieu de la façade), lisse basse, "
                            "solives et plancher à moitié posé (neige dessus), 4 poteaux d'angle de 10 studs : le chantier "
                            "démarre. 3 marches de béton devant l'entrée (plancher à 2,8 studs).",
                            "Pile de planches et chevalet sur le plancher (cachés par les murs de l'étape 2) ; **échelle** "
                            "contre le poteau avant gauche, pièces `MET_School_Building_1_Worksite_Timber` et `_WoodLight` : "
                            "le code les cache à l'étape 3 avec les échafaudages ; congères.",
                            "`Lights_1`, `Lights_2` : lanternes de chantier sur potence aux poteaux avant ; `Door` devant les marches.",
                            "**Échafaudage et tas (aucun nouveau modèle)** : `Scaffold_1`, `Scaffold_2` contre le mur arrière, "
                            "`Scaffold_3`, `Scaffold_4` contre le pignon gauche = poses de `MET_SummitChalet_Scaffold_A` (pivot "
                            "du module sur le repère, LookVector du repère = vers le mur) ; `Pile_1` = `MET_SummitChalet_Piles_A` "
                            "(pierres), `Pile_2` = `MET_SummitChalet_Piles_B` (rondins). Posés par le code avec l'étape 1, "
                            "**gardés à l'étape 2** (rien ne les traverse : la charpente de l'étape 2 reste dans l'emprise des "
                            "murs), retirés à l'étape 3."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_school2(a):
    cols, markers = V.Cols(), {}
    # murs de madriers sur la lisse, sabliere
    a.bx("WoodDark", (-BX, YB, FLOOR), (BX, YF, EAVE - 0.5))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, EAVE - 0.6), (BX + 0.2, y1, EAVE), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, EAVE - 0.6), (x1, YF + 0.2, EAVE), grain=(0, 1, 0))
    a.bx("Timber", (-BX + 0.1, YB + 0.1, EAVE - 0.5), (BX - 0.1, YF - 0.1, EAVE))
    # facade : double porte, deux grandes baies de l'accueil ; cotes et arriere : fenetres a volets
    for dx in (-1.2, 1.2):
        V.door(a, "F", YF, dx, 2.3, 7.2, z0=FLOOR, leaf="Timber", frame="Timber", step=False)
    for x in (-8.5, 8.5):
        V.window(a, "F", YF, x, 4.6, 5.6, 5.0, frame="WoodLight", sill="Stone")
    for s in (-10.5, -3.0, 3.5):
        V.window(a, "L", -BX, s, 5.2, 2.6, 3.8, frame="WoodLight", sill="Stone", shutters=(None, True))
    V.window(a, "R", BX, -11.0, 5.2, 2.6, 3.8, frame="WoodLight", sill="Stone", shutters=(None, True))
    for x in (-7.5, 0.0, 7.5):
        V.window(a, "B", YB, x, 5.2, 2.6, 3.8, frame="WoodLight", sill="Stone", shutters=(None, True))
    # plancher des combles enneige et charpente apparente (cachee par le toit de l'etape 3)
    a.bx("WoodLight", (-BX + 0.2, YB + 0.2, EAVE), (BX - 0.2, YF - 0.2, EAVE + 0.12), grain=(1, 0, 0))
    a.bx("Snow", (-BX + 0.6, YB + 0.6, EAVE + 0.12), (BX - 0.6, YF - 0.8, EAVE + 0.42), bevel=0.1, smooth=True)
    top = roof_z(0.0) - 0.45
    for y in (YB + 0.8, CY - 5.0, CY, CY + 5.0, YF - 0.8):
        for sx in (-1, 1):
            a.beam("Timber", (sx * (BX - 0.4), y, EAVE + 0.1), (0.0, y, top), 0.45, 0.6)
        xt = BX - (18.0 + 0.45 - EAVE) / TANP
        a.beam("Timber", (-xt, y, 18.0), (xt, y, 18.0), 0.35, 0.5)
        a.beam("Timber", (0.0, y, EAVE + 0.4), (0.0, y, top - 0.2), 0.4, 0.4)
    a.beam("Timber", (0.0, YB + 0.5, top - 0.1), (0.0, YF - 0.5, top - 0.1), 0.5, 0.55)
    for sx in (-1, 1):
        x = sx * 7.0
        a.beam("Timber", (x, YB + 0.5, roof_z(x) - 0.85), (x, YF - 0.5, roof_z(x) - 0.85), 0.45, 0.5)
    # appentis des casiers a skis (cote droit) : poteaux, mur du fond, toit en pente enneige, casiers bleus, banc
    x0, x1, yb, yf = LEAN
    zw, ze = 10.4, 7.6                                  # toit : contre le mur, a l'egout (x = 23)
    ang = math.atan2(zw - ze, 23.0 - x0)
    for yy in (yf - 0.4, yb + 0.4):
        zt = zw - (21.9 - x0) * math.tan(ang) - 0.35
        a.bx("Timber", (21.6, yy - 0.3, 0.35), (22.2, yy + 0.3, zt), grain=(0, 0, 1))
    a.bx("Timber", (21.6, yb + 0.1, 6.8), (22.2, yf - 0.1, 7.3), grain=(0, 1, 0))
    a.bx("WoodDark", (x0, yb - 0.4, 0.35), (21.6, yb, zw - (21.6 - x0) * math.tan(ang) - 0.2))
    ln = (23.0 - x0) / math.cos(ang)
    ctr = Vector(((x0 + 23.0) / 2, (yb + yf) / 2 - 0.2, (zw + ze) / 2))
    nrm = Vector((math.sin(ang), 0, math.cos(ang)))
    a.box("Roof", (ln, yf - yb + 1.4, 0.35), tuple(ctr + nrm * 0.17), rot=(0, ang, 0), bevel=0.02)
    a.box("Snow", (ln - 0.1, yf - yb + 1.3, 0.7), tuple(ctr + nrm * 0.68), rot=(0, ang, 0), bevel=0.12, smooth=True)
    V.icicles_y(a, yb - 0.4, yf + 0.6, 22.9, ze - 0.1, 7, hmax=0.9, seed=1.3)
    a.bx("WoodLight", (x0 + 0.5, yb, 0.35), (21.3, yb + 1.5, 6.6), grain=(0, 0, 1))
    for k in range(5):
        xa = x0 + 0.75 + k * 1.33
        a.bx("PisteBlue", (xa, yb + 1.5, 0.9), (xa + 1.18, yb + 1.6, 6.2))
        a.bx("Iron", (xa + 0.9, yb + 1.6, 3.4), (xa + 1.05, yb + 1.75, 4.0))
        a.bx("WoodLight", (xa + 0.2, yb + 1.6, 5.4), (xa + 0.98, yb + 1.66, 5.7))          # fente d'aeration
    a.bx("WoodLight", (x0 + 0.5, yb + 0.2, 6.6), (21.3, yb + 1.6, 6.9))
    a.bx("WoodLight", (x0 + 1.0, 1.4, 1.5), (21.0, 2.6, 1.75), grain=(1, 0, 0))                # banc pour chausser
    for xx in (x0 + 1.5, 20.5):
        a.bx("Timber", (xx - 0.2, 1.6, 0.35), (xx + 0.2, 2.4, 1.5))
    # drapeaux aux couleurs des pistes (debutants)
    for (fx, fy), key in FLAGS:
        a.cyl("Concrete", 0.5, 0.5, (fx, fy, 0.0), seg=8)
        a.cyl("Steel", 0.14, 15.0, (fx, fy, 0.5), seg=6, caps=False)
        a.ico("Steel", 0.22, (fx, fy, 15.6), sub=1)
        a.box(key, (0.08, 2.6, 1.7), (fx, fy - 1.35, 14.2), rot=(R(-6), 0, R(8)))
    markers["Lights_3"] = ((0.0, YF - 2.0, 7.0), None)
    markers["Lights_4"] = ((18.0, -1.0, 6.0), None)
    for c, s in (((-BX - 0.5, -6.0, 0), (1.0, 3.0, 0.8)), ((8.0, YB - 0.7, 0), (3.0, 1.0, 0.7))):
        V.drift(a, c, s, sub=1)
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, FLOOR), (BX, YF, EAVE))
    cols.add("Lockers", (x0 + 0.5, yb - 0.4, 0.35), (21.3, yb + 1.75, 6.9))
    cols.add("LeanToRoof", (x0, yb - 0.6, 7.6), (23.0, yf + 0.8, 10.4))
    cols.add("LeanToPostF", (21.6, yf - 0.7, 0.35), (22.2, yf - 0.1, 7.6))
    cols.add("LeanToPostB", (21.6, yb + 0.1, 0.35), (22.2, yb + 0.7, 7.6))
    cols.add("Bench", (x0 + 1.0, 1.4, 0.35), (21.0, 2.6, 1.75))
    for i, ((fx, fy), _) in enumerate(FLAGS, start=1):
        cols.add(f"Flag_{i}", (fx - 0.5, fy - 0.5, 0), (fx + 0.5, fy + 0.5, 15.0))
    return dict(cols=cols, markers=markers, expect=(48.0, 30.0, 40.0), attrs={"Stage": 2},
                groups_doc=["Murs de madriers 28 × 22 studs posés sur la lisse de l'étape 1, sablière à 13 ; double porte "
                            "(7,2 studs, avatar de 5), deux grandes baies chaudes de l'accueil, fenêtres à volets ouverts sur "
                            "les côtés et l'arrière : « le chalet sort de la neige ».",
                            "Plancher des combles enneigé et **charpente apparente** (5 fermes, faîtage, pannes) : la "
                            "structure se lit de loin et depuis la caméra de construction ; tout est caché sous le toit de "
                            "l'étape 3.",
                            "Appentis des **casiers à skis** à droite (5 portes `PisteBlue`, toit enneigé, glaçons, banc pour "
                            "chausser) ; **3 drapeaux** vert, bleu, rouge (couleurs des pistes) à gauche de la façade.",
                            "`Lights_3` : lumière de l'accueil (derrière la porte) ; `Lights_4` : sous l'appentis."])


# ------------------------------------------------------------------------------------------------ etape 3
def build_school3(a):
    cols, markers = V.Cols(), {}
    # grand toit a deux pans (pignon vers la facade), neige epaisse, rives, glacons
    ridge = a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.6, snow=1.0, ridge_axis="Y", cx=0.0, cy=CY,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - TANP * OV
    for yy in (YF + OV - 0.15, YB - OV + 0.15):
        for s in (-1, 1):
            a.beam("Timber", (s * (BX + OV), yy, eave_z + 0.3), (0.0, yy, roof_z(0.0) + 0.3), 0.3, 0.7)
    for s in (-1, 1):
        V.icicles_y(a, YB - OV + 0.5, YF + OV - 0.5, s * (BX + OV - 0.25), eave_z + 0.1, 12, hmax=1.3, seed=s * 2.1)
    # pignon : porte-fenetre sur le balcon, deux fenetres, pastille du pictogramme, aisseliers
    gy = CY + (YF - YB - 0.02) / 2
    V.window(a, "F", gy, 0.0, EAVE + 0.15, 3.0, 4.8, frame="WoodLight", sill="WoodLight")
    for x in (-5.6, 5.6):
        V.window(a, "F", gy, x, EAVE + 0.7, 2.2, 3.2, frame="WoodLight", sill="WoodLight", shutters=(None, True))
    g = a.group
    a.group = "Picto"
    a.cyl("White", 1.2, 0.12, (0.0, gy + 0.36, 20.3), rot=(R(-90), 0, 0), seg=16)
    a.group = g
    a.cyl("PisteBlue", 1.5, 0.22, (0.0, gy + 0.16, 20.3), rot=(R(-90), 0, 0), seg=16)
    for s in (-1, 1):
        a.beam("Timber", (s * 4.0, gy + 0.3, EAVE + 5.4), (s * 1.0, gy + 0.3, roof_z(1.0) - 0.9), 0.3, 0.45)
    # balcon sur poteaux, garde-corps a balustres, enseigne vierge sur le garde-corps
    bx, by, bz = 10.0, YF + 2.9, EAVE
    a.bx("WoodLight", (-bx, YF, bz - 0.4), (bx, by, bz), grain=(1, 0, 0))
    for x in (-9.0, -4.5, 0.0, 4.5, 9.0):
        a.bx("Timber", (x - 0.3, YF, bz - 1.0), (x + 0.3, by - 0.2, bz - 0.4), grain=(0, 1, 0))
    for sx in (-1, 1):
        px = sx * 9.6
        a.bx("Stone", (px - 0.55, by - 0.9 - 0.55, 0), (px + 0.55, by - 0.9 + 0.55, 0.8))
        a.bx("Timber", (px - 0.3, by - 1.2, 0.8), (px + 0.3, by - 0.6, bz - 0.4), grain=(0, 0, 1))
        a.beam("Timber", (px, by - 0.9, bz - 2.6), (px - sx * 2.0, by - 0.9, bz - 0.5), 0.3, 0.3)
    rt = bz + 3.2
    a.bx("WoodLight", (-bx, by - 0.3, bz), (bx, by, bz + 0.3), grain=(1, 0, 0))
    a.bx("WoodLight", (-bx - 0.1, by - 0.4, rt), (bx + 0.1, by + 0.05, rt + 0.3), grain=(1, 0, 0))
    a.bx("Snow", (-bx, by - 0.38, rt + 0.3), (bx, by + 0.03, rt + 0.5), bevel=0.08, smooth=True)
    for x in (-bx, bx):
        a.bx("WoodLight", (x - 0.2, YF, rt), (x + 0.2, by, rt + 0.3), grain=(0, 1, 0))
        a.bx("Timber", (x - 0.22, by - 0.4, bz - 1.0), (x + 0.22, by, rt + 0.3), grain=(0, 0, 1))
        a.bx("WoodLight", (x - 0.08, YF + 0.6, bz + 0.3), (x + 0.08, YF + 1.6, rt), grain=(0, 0, 1))
    for i in range(23):
        x = -bx + 0.7 + (2 * bx - 1.4) * i / 22
        if abs(x) < 5.6:
            continue
        w = 0.6 if i % 2 == 0 else 0.34
        a.bx("WoodLight", (x - w / 2, by - 0.28, bz + 0.3), (x + w / 2, by - 0.12, rt), grain=(0, 0, 1))
    sc = V.sign_board(a, (0.0, by + 0.12, bz + 1.75), 10.6, 2.1, t=0.24, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    V.icicles(a, -bx, bx, by - 0.1, bz - 0.4, 10, hmax=0.8, seed=3)
    # guirlande sous le balcon (allumage d'un coup), lanternes de la porte
    for k in range(2):
        xa = -bx + k * bx
        V.garland(a, (xa, by + 0.1, bz - 0.6), (xa + bx, by + 0.1, bz - 0.6), 6, sag=0.5, wire=False)
    markers["Lights_5"] = ((0.0, by, bz - 1.2), None)
    for i, x in enumerate((-3.9, 3.9), start=6):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 6.6, s_=0.8), None)
    markers["Lights_8"] = ((0.0, gy + 0.6, EAVE + 2.6), None)
    # cheminee sur le versant gauche
    markers["Smoke_1"] = (V.chimney(a, -6.0, -10.0, roof_z(-6.0) - 0.8, 25.6, w=1.8), None)
    # ratelier de skis d'enfants (a droite de l'entree), banc (a gauche)
    rx0, rx1, ry = 4.6, 8.6, YF + 1.2
    for xx in (rx0, rx1):
        a.bx("WoodLight", (xx - 0.15, ry - 0.5, 0), (xx + 0.15, ry + 0.5, 3.4), grain=(0, 0, 1))
    a.bx("WoodLight", (rx0 - 0.2, ry - 0.15, 3.1), (rx1 + 0.2, ry + 0.15, 3.4), grain=(1, 0, 0))
    a.bx("WoodLight", (rx0 - 0.2, ry + 0.05, 1.0), (rx1 + 0.2, ry + 0.3, 1.2), grain=(1, 0, 0))
    for i, key in enumerate(("Yellow", "PisteGreen", "PisteBlue", "Red")):
        x = rx0 + 0.5 + i * 0.95
        for dx in (-0.13, 0.13):
            a.beam(key, (x + dx, ry + 0.5, 0.0), (x + dx * 0.6, ry - 0.05, 3.9), 0.22, 0.06)
    a.bx("WoodLight", (-11.4, YF + 0.5, 1.5), (-5.6, YF + 1.6, 1.75), grain=(1, 0, 0))
    for xx in (-10.9, -6.1):
        a.bx("Timber", (xx - 0.2, YF + 0.7, 0), (xx + 0.2, YF + 1.4, 1.5))
    # mat du point de rassemblement des cours (panneau vierge `Meet`, fanion bleu)
    mx, my = 16.0, 13.0
    a.cyl("Concrete", 0.6, 0.6, (mx, my, 0.0), seg=8)
    a.cyl("Steel", 0.16, 13.0, (mx, my, 0.6), seg=6, caps=False)
    a.group = "Meet"
    a.bx("White", (mx - 1.5, my + 0.18, 8.0), (mx + 1.5, my + 0.3, 11.0))
    a.group = g
    a.bx("PisteBlue", (mx - 1.7, my + 0.08, 7.8), (mx + 1.7, my + 0.18, 11.2))
    a.box("FabricBlue", (0.08, 2.2, 1.4), (mx, my - 1.15, 12.6), rot=(R(-6), 0, R(10)))
    a.ico("Steel", 0.2, (mx, my, 13.7), sub=1)
    markers["MeetPanel"] = ((mx, my + 0.3, 9.5), (0, 1, 0))
    markers["MeetingPoint"] = ((mx - 1.5, my + 1.5, 0.0), (0, 1, 0))
    # moniteurs et file d'enfants (PNJ poses par le code, budget D3)
    markers["Instructor_1"] = ((mx - 2.5, my + 2.0, 0.0), (1, 0, 0))
    markers["Instructor_2"] = ((-10.0, 13.5, 0.0), (0, 1, 0))
    for i in range(4):
        markers[f"Kids_{i + 1}"] = ((mx + 2.5 + i * 1.6, my + 2.5 + i * 0.6, 0.0), (-1, 0, 0))
    for c, s in (((-BX - 1.0, 2.0, 0), (1.4, 3.0, 0.9)), ((12.0, YF + 1.4, 0), (1.6, 1.0, 0.7))):
        V.drift(a, c, s, sub=1)
    V.anchor(a, *BOX)
    cols.add("Roof", (-BX - OV, YB - OV, EAVE), (BX + OV, YF + OV, ridge - 1.0))
    cols.add("BalconyDeck", (-bx, YF, bz - 0.4), (bx, by, bz))
    cols.add("BalconyRail", (-bx, by - 0.4, bz), (bx, by, rt + 0.3))
    for sx in (-1, 1):
        cols.add(f"BalconyPost{'R' if sx > 0 else 'L'}", (sx * 9.6 - 0.55, by - 1.45, 0), (sx * 9.6 + 0.55, by - 0.35, bz - 0.4))
    cols.add("SkiRack", (rx0 - 0.2, ry - 0.5, 0), (rx1 + 0.2, ry + 0.5, 3.9))
    cols.add("Bench", (-11.4, YF + 0.5, 0), (-5.6, YF + 1.6, 1.75))
    cols.add("Mast", (mx - 0.6, my - 0.6, 0), (mx + 0.6, my + 0.6, 13.0))
    return dict(cols=cols, markers=markers, expect=(48.0, 30.0, 40.0), attrs={"Stage": 3},
                groups_doc=["Grand toit à 38° (pignon vers la façade, débord de 1,5 stud), neige épaisse, rives, glaçons, "
                            "cheminée sur le versant gauche (`Smoke_1`).",
                            "Pignon habillé : porte-fenêtre sur un **balcon** de 20 studs (poteaux sur socles de pierre, "
                            "consoles, balustres découpés), deux fenêtres à volets, aisseliers ; **pastille** "
                            "`MET_School_Building_3_Picto_White` (disque de 2,4 studs cerclé de bleu, repère `Picto` à poser "
                            "par le code) : le pictogramme du skieur vient d'un SurfaceGui.",
                            "Enseigne vierge `MET_School_Building_3_Sign_WoodLight` (10,6 × 2,1 studs, face vers −Z) sur le "
                            "garde-corps du balcon : repère `Sign`, SurfaceGui « École de ski » posé par le jeu.",
                            "Guirlande `MET_School_Building_3_Garland_Light` (12 ampoules sous le balcon, une pièce : allumage "
                            "d'un coup), `Lights_5` au milieu ; lanternes de la porte `Lights_6`, `Lights_7` ; `Lights_8` "
                            "derrière la porte-fenêtre.",
                            "Râtelier de 4 paires de skis d'enfants (jaune, vert, bleu, rouge), banc ; **mât du point de "
                            "rassemblement** à droite de la plaque (panneau vierge `MET_School_Building_3_Meet_White`, repère "
                            "`MeetPanel`, fanion bleu).",
                            "Repères des PNJ (CONTENU_V1 §3.2 : au plus 4 élèves et 1 moniteur visibles) : `Instructor_1` au "
                            "pied du mât, `Instructor_2` à gauche de la plaque, `Kids_1` à `Kids_4` en file vers le mât.",
                            "À cette étape le code retire les 4 échafaudages et les 2 tas posés aux repères de l'étape 1, et "
                            "cache les pièces `Worksite` de l'étape 1 (échelle)."])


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
    V.person(extra, -1.5, 16.0)
    paths = []
    for tag, show2, show3 in (("etape1", False, False), ("etape2", True, False), ("etape3", True, True)):
        for o in s2:
            o.hide_render = not show2
        for o in s3:
            o.hide_render = not show3
        for o in temp + [o for o in s1 if "_Worksite_" in o.name]:
            o.hide_render = show3
        paths += V.render_views(root, sc, (-24, -20, 0), (24, 20, 26), [(tag, (0.55, 1.0, 0.5), 40)],
                                os.path.join(mdir, "school_tmp"), res=(820, 640), zoom=1.35)
    paths += V.render_views(root, sc, (-24, -20, 0), (24, 20, 26), [("arriere", (-0.75, -0.9, 0.5), 40)],
                            os.path.join(mdir, "school_tmp"), res=(820, 640), zoom=1.35)
    V.composite_row(paths, os.path.join(mdir, "school_sheet.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/v1/school_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.2 (école de ski, 3 plaques : « Terrain des débutants et tapis », "
           "« Chalet de l'école » : le chalet sort de la neige, casiers à skis, drapeaux ; « Enseigne, moniteurs, 1er cours » : "
           "enseigne « École de ski », 2 moniteurs, file d'enfants) et §4 (lot V1-0). Emplacements `School_A` (−75 ; −75) "
           "cran 18 et `School_B` (100 ; −85) cran 6, emprise **48 × 40 studs** (`Config/ValleyTemplate`). Règle DEC-060 : "
           "chantier visible entre deux étapes (échafaudages, tas), comme l'auberge du village. Aucun texte, aucune marque.", "",
           "Les trois étapes partagent la boîte `_Anchor` (48 × 30 × 40 studs) : même `FinishImport`, même pivot ; elles "
           "s'empilent sans rien remplacer (murs posés sur la lisse à 2,8, toit sur la sablière à 13). Le terrain des débutants "
           "et le tapis sont des modèles à part (`docs/reports/import-v1-beginner-<date>.md`). La planche montre les trois "
           "états sous le même angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux repères, étape 3 "
           "sans), puis l'arrière ; silhouette rouge = avatar de 5 studs."],
    sections=[("Échafaudage de l'école : réutilisation, pas de nouveau modèle", [
        "- Mêmes modules que l'auberge : `MET_SummitChalet_Scaffold_A` (déjà importé, asset 80619292838672), "
        "`MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310). **Aucun envoi Open Cloud de plus.**",
        "- Poses (repères de `MET_School_Building_1`) : `Scaffold_1`, `Scaffold_2` contre le mur arrière, `Scaffold_3`, "
        "`Scaffold_4` contre le pignon gauche ; `Pile_1` (pierres) et `Pile_2` (rondins) aux deux coins avant, hors de la "
        "bande de la plaque. Pour chaque copie : `module:PivotTo(markers.<nom>.WorldCFrame)`.",
        "- Différence avec l'auberge : l'échafaudage reste **pendant l'étape 2** (le toit n'arrive qu'à l'étape 3 ; la "
        "charpente de l'étape 2 ne déborde pas des murs, donc rien ne le traverse)."]),
        ("Écart signalé (non tranché)", [
            "- `CONTENU_V1.md` §3.2 : « 2 moniteurs **en rouge** » ; `docs/ART_BIBLE.md` §29 : moniteur en **`PisteBlue`**. "
            "Le modèle suit l'Art Bible (bleu sur les casiers, la pastille, le mât) ; la tenue des PNJ moniteurs est à "
            "trancher (le rouge est réservé au secours et aux pisteurs, Art Bible §20)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Pas d'intérieur : l'accueil éclairé est rendu par les vitres chaudes et les PointLight des repères.",
            "Les moniteurs et les enfants ne sont pas modélisés ici : ce sont des PNJ (Art Bible §31.2, moniteur `PisteBlue` "
            "« reste à faire »), posés par le code aux repères."])


V.run_pipeline(root, "model_v1_school.py", "school", "École de ski (`MET_School_Building_1`, `_2`, `_3`)",
               [dict(name="MET_School_Building_1", builder=build_school1, folder="School", budget=3500, file="school_1"),
                dict(name="MET_School_Building_2", builder=build_school2, folder="School", budget=4000, file="school_2"),
                dict(name="MET_School_Building_3", builder=build_school3, folder="School", budget=4000, file="school_3")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="école de ski",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
