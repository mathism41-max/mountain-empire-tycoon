# model_village_inn.py : auberge du village, etape 1/3 « rez et premieres chambres », 2/3 « etage et balcons »,
# 3/3 « toit, enseigne et lumieres » (docs/design/VILLAGE.md §3.1 plaques 16, 20 et 25, §9). Proprietaire :
# art-blender-artist. Inspiration : assets/references/objets/45_hotel-standard.jpg (rez de pierre, etage de bois a balcon
# filant, grand toit enneige a lucarnes, auvent d'entree a enseigne, porte-skis) ; rien de copie, aucun texte : l'enseigne
# « Auberge » est posee par le jeu sur le panneau vierge `_Sign` (etape 3).
# Usage : blender --background --factory-startup --python tools/blender/model_village_inn.py -- <racine> [--no-render]
# Repere COMMUN aux 3 etapes (studs, Blender) : origine = centre de l'emprise 56 x 40, au sol ; facade (rue) vers +Y Blender
#   = -Z Roblox. Boite commune 56 x 32 x 40 portee par `_Anchor` (meme FinishImport, meme pivot). Les etapes s'empilent :
#   etape 2 posee sur la ceinture de l'etape 1 (z = 10,35), etape 3 sur la sabliere de l'etape 2 (z = 20,2).
# Echafaudage et tas : PAS de nouveau modele. Reperes `Scaffold_1..4`, `Pile_1..2` (etape 1) = poses des modules DEJA
#   importes du grand chalet (MET_SummitChalet_Scaffold_A, _Piles_A, _Piles_B), retires par le code a l'etape 3.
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

BOX = ((-28.0, -20.0, 0.0), (28.0, 20.0, 32.0))
BX, YB, YF = 22.0, -12.0, 6.0           # corps 44 x 18
GF, F2, EAVE = 10.0, 10.35, 20.2        # haut du rez, pied de l'etage (dessus de la ceinture), sabliere
PITCH, OV = 38.0, 1.6
CY = (YF + YB) / 2
BAL_Y, BAL_Z = 9.0, 10.8                # balcon filant : avant, dessus du platelage
CONSOLES = (-21.0, -15.0, -8.0, 8.0, 15.0, 21.0)
PORCH = (4.4, 9.5, 13.0, 7.6)           # auvent : demi-largeur, y arriere, y avant, egout
DORMERS = (-11.0, 11.0)
SCAFFOLDS = [((-8.0, YB - 0.3 - 1.82), (0, 1, 0)), ((8.0, YB - 0.3 - 1.82), (0, 1, 0)),
             ((-BX - 0.3 - 1.82, -5.0), (1, 0, 0)), ((BX + 0.3 + 1.82, -5.0), (-1, 0, 0))]
PILES = [((-17.5, 14.5), (0, 1, 0), "Piles_A"), ((17.5, 14.5), (0, 1, 0), "Piles_B")]


def roof_y(y):
    """Dessous du toit principal (faitage selon X) au droit de y."""
    return EAVE + math.tan(R(PITCH)) * ((YF - YB) / 2 - abs(y - CY))


def corner_posts(a, z0, z1, s=0.45):
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - s, y - s, z0), (x + s, y + s, z1), grain=(0, 0, 1))


# ------------------------------------------------------------------------------------------------ etape 1
def build_inn1(a):
    cols, markers = V.Cols(), {}
    # soubassement, rez de pierre, chaines d'angle, ceinture de bois qui porte l'etage
    a.bx("Concrete", (-BX - 0.2, YB - 0.2, 0), (BX + 0.2, YF + 0.2, 0.7))
    a.bx("Stone", (-BX, YB, 0.7), (BX, YF, GF))
    for x in (-BX, BX):
        for y in (YB, YF):
            sx, sy = (1 if x > 0 else -1), (1 if y > 0 else -1)
            for k in range(6):
                z = 0.9 + k * 1.5
                lx, ly = (1.5, 0.9) if k % 2 == 0 else (0.9, 1.5)
                a.bx("Concrete", (x - lx if sx > 0 else x - 0.12, y - ly if sy > 0 else y - 0.12, z),
                     (x + 0.12 if sx > 0 else x + lx, y + 0.12 if sy > 0 else y + ly, z + 1.3))
    for y0, y1 in ((YB - 0.25, YB + 0.1), (YF - 0.1, YF + 0.25)):
        a.bx("Timber", (-BX - 0.25, y0, GF - 0.25), (BX + 0.25, y1, F2), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.25, -BX + 0.1), (BX - 0.1, BX + 0.25)):
        a.bx("Timber", (x0, YB - 0.25, GF - 0.25), (x1, YF + 0.25, F2), grain=(0, 1, 0))
    # plancher de l'etage a venir : platelage enneige (cache par l'etape 2), abouts de solives en facade
    a.bx("WoodLight", (-BX + 0.3, YB + 0.3, GF), (BX - 0.3, YF - 0.3, F2 + 0.05), grain=(1, 0, 0))
    a.bx("Snow", (-BX + 0.6, YB + 0.6, F2 + 0.05), (BX - 0.6, YF - 0.6, F2 + 0.4), bevel=0.1, smooth=True)
    for x in CONSOLES:
        a.bx("Timber", (x - 0.25, YF + 0.25, GF - 0.2), (x + 0.25, YF + 0.9, GF + 0.25), grain=(0, 1, 0))
    # facade : porte a deux vantaux, 6 fenetres a volets (premieres chambres eclairees)
    for dx in (-1.0, 1.0):
        V.door(a, "F", YF, dx * 1.05, 2.1, 7.2, z0=0.7, leaf="Timber", frame="Timber", step=False)
    V.fbox(a, "Concrete", "F", YF, -3.0, 3.0, 0.0, 1.6, 0.0, 0.7, bevel=0.04)
    V.fbox(a, "Snow", "F", YF, -3.0, -1.6, 0.05, 1.55, 0.7, 0.9, bevel=0.06, smooth=True)
    for x in (-17.8, -12.1, -6.4, 6.4, 12.1, 17.8):
        V.window(a, "F", YF, x, 2.6, 2.4, 3.6, frame="WoodLight", sill="Stone", shutters=(None, True))
    for face, plane in (("L", -BX), ("R", BX)):
        for s in (-7.0, 1.0):
            V.window(a, face, plane, s, 2.6, 2.6, 3.6, frame="WoodLight", sill="Stone", shutters=(None, True))
    for x in (-14.0, -4.0, 6.0, 15.0):
        V.window(a, "B", YB, x, 2.8, 2.4, 3.4, frame="WoodLight", sill="Stone")
    # lanternes de la porte (« lanternes » de la plaque 16)
    for i, x in enumerate((-3.0, 3.0), start=1):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 4.4), None)
    # porte-skis a droite de l'entree, bois de chauffage, congeres
    rx, ry = 10.0, YF + 1.6
    for sx in (-1, 1):
        a.beam("WoodLight", (rx + sx * 1.9, ry + 0.7, 0), (rx + sx * 1.9, ry - 0.2, 4.2), 0.25, 0.25)
        a.beam("WoodLight", (rx + sx * 1.9, ry - 0.9, 0), (rx + sx * 1.9, ry - 0.2, 4.2), 0.25, 0.25)
    a.beam("WoodLight", (rx - 2.1, ry - 0.2, 4.0), (rx + 2.1, ry - 0.2, 4.0), 0.3, 0.25)
    a.beam("WoodLight", (rx - 2.1, ry + 0.1, 1.2), (rx + 2.1, ry + 0.1, 1.2), 0.2, 0.2)
    for i, key in enumerate(("PisteBlue", "Red", "Yellow", "PisteBlue")):
        x = rx - 1.3 + i * 0.85
        for dx in (-0.14, 0.14):
            a.beam(key, (x + dx, ry + 0.55, 0.0), (x + dx * 0.6, ry - 0.1, 5.4), 0.26, 0.07)
    V.firewood(a, 17.0, YB - 0.75, 0.0, length=5.0, rows=2, axis="X")
    for c, s in (((BX + 0.4, 4.0, 0), (1.3, 3.0, 0.9)), ((-3.0, YB - 0.4, 0), (5.0, 1.2, 0.9)),
                 ((-9.0, YF + 0.7, 0), (2.4, 1.0, 0.7))):
        V.drift(a, c, s, sub=1)
    # reperes : poses de l'echafaudage et des tas du grand chalet (deja importes), porte
    for i, ((x, y), look) in enumerate(SCAFFOLDS, start=1):
        markers[f"Scaffold_{i}"] = ((x, y, 0.0), look)
    for i, ((x, y), look, _) in enumerate(PILES, start=1):
        markers[f"Pile_{i}"] = ((x, y, 0.0), look)
    markers["Door"] = ((0.0, YF + 2.4, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF, F2))
    cols.add("Step", (-3.0, YF, 0), (3.0, YF + 1.6, 0.7))
    cols.add("SkiRack", (rx - 2.1, ry - 1.0, 0), (rx + 2.1, ry + 0.8, 4.3))
    cols.add("Firewood", (14.5, YB - 1.5, 0), (19.5, YB, 1.6))
    return dict(cols=cols, markers=markers, expect=(56.0, 32.0, 40.0), attrs={"Stage": 1},
                groups_doc=["Rez de pierre 44 × 18 studs (10 de haut), chaînes d'angle, ceinture de bois, porte à deux vantaux, "
                            "6 fenêtres à volets en façade, vitres `_Glass` allumées : « l'auberge ouvre pendant les travaux ». "
                            "Le dessus (plancher enneigé, abouts de solives) est le chantier visible jusqu'à l'étape 2.",
                            "`Lights_1`, `Lights_2` : lanternes de la porte ; `Door` devant la porte ; porte-skis à droite de "
                            "l'entrée.",
                            "**Échafaudage et tas (aucun nouveau modèle)** : `Scaffold_1` à `Scaffold_4` = poses de "
                            "`MET_SummitChalet_Scaffold_A` (pivot du module sur le repère, LookVector du repère = vers le mur, "
                            "c'est-à-dire le côté mur du module) ; `Pile_1` = `MET_SummitChalet_Piles_A` (pierres), `Pile_2` = "
                            "`MET_SummitChalet_Piles_B` (rondins). Posés par le code avec l'étape 1, retirés à l'étape 3."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_inn2(a):
    cols, markers = V.Cols(), {}
    # etage en madriers sur la ceinture, poteaux d'angle, sabliere
    a.bx("WoodDark", (-BX, YB, F2), (BX, YF, EAVE - 0.4))
    corner_posts(a, F2, EAVE - 0.4)
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, EAVE - 0.6), (BX + 0.2, y1, EAVE), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, EAVE - 0.6), (x1, YF + 0.2, EAVE), grain=(0, 1, 0))
    a.bx("Timber", (-BX + 0.2, YB + 0.2, EAVE - 0.4), (BX - 0.2, YF - 0.2, EAVE))           # solivage (cache par le toit)
    a.bx("Snow", (-BX + 0.6, YB + 0.6, EAVE), (BX - 0.6, YF - 0.6, EAVE + 0.3), bevel=0.1, smooth=True)
    # facade : 6 portes-fenetres sur le balcon (volets ouverts), cotes et arriere : fenetres a volets
    for x in (-17.8, -12.1, -6.4, 0.0, 6.4, 12.1, 17.8):
        if x == 0.0:
            V.window(a, "F", YF, x, 11.4, 3.0, 5.6, frame="WoodLight", sill="WoodLight")
        else:
            V.window(a, "F", YF, x, 11.4, 2.4, 5.6, frame="WoodLight", sill="WoodLight", shutters=(None, True))
    for face, plane in (("L", -BX), ("R", BX)):
        for s in (-7.0, 1.0):
            V.window(a, face, plane, s, 13.0, 2.4, 3.4, frame="WoodLight", shutters=(None, True))
    for x in (-14.0, -4.0, 6.0, 15.0):
        V.window(a, "B", YB, x, 13.0, 2.4, 3.4, frame="WoodLight", shutters=(None, True))
    # balcon filant : consoles, platelage, lisse, balustres decoupes, main courante enneigee
    x0, x1 = -BX + 0.4, BX - 0.4
    a.bx("WoodLight", (x0, YF, BAL_Z - 0.45), (x1, BAL_Y, BAL_Z), grain=(1, 0, 0))
    for x in CONSOLES:
        a.bx("Timber", (x - 0.32, YF, BAL_Z - 1.05), (x + 0.32, BAL_Y - 0.2, BAL_Z - 0.45), grain=(0, 1, 0))
        a.beam("Timber", (x, YF + 0.1, BAL_Z - 3.4), (x, BAL_Y - 1.0, BAL_Z - 0.75), 0.5, 0.5)
    top = BAL_Z + 3.2
    a.bx("WoodLight", (x0, BAL_Y - 0.3, BAL_Z), (x1, BAL_Y, BAL_Z + 0.35), grain=(1, 0, 0))
    a.bx("WoodLight", (x0 - 0.1, BAL_Y - 0.4, top), (x1 + 0.1, BAL_Y + 0.05, top + 0.35), grain=(1, 0, 0))
    a.bx("Snow", (x0, BAL_Y - 0.38, top + 0.35), (x1, BAL_Y + 0.03, top + 0.55), bevel=0.08, smooth=True)
    for x in (x0, x1):
        a.bx("WoodLight", (x - 0.2, YF, top), (x + 0.2, BAL_Y, top + 0.35), grain=(0, 1, 0))
        for y in (YF + 0.8, YF + 1.8):
            a.bx("WoodLight", (x - 0.08, y - 0.3, BAL_Z + 0.35), (x + 0.08, y + 0.3, top), grain=(0, 0, 1))
        a.bx("Timber", (x - 0.25, BAL_Y - 0.4, BAL_Z - 1.05), (x + 0.25, BAL_Y, top + 0.35), grain=(0, 0, 1))
    n = 41
    for i in range(n):
        x = x0 + 0.7 + (x1 - x0 - 1.4) * i / (n - 1)
        w = 0.62 if i % 2 == 0 else 0.36
        a.bx("WoodLight", (x - w / 2, BAL_Y - 0.28, BAL_Z + 0.35), (x + w / 2, BAL_Y - 0.12, top), grain=(0, 0, 1))
    a.bx("Snow", (x0 + 0.1, BAL_Y - 0.6, BAL_Z), (x1 - 0.1, BAL_Y - 0.32, BAL_Z + 0.17), bevel=0.06, smooth=True)
    V.icicles(a, x0, x1, BAL_Y - 0.1, BAL_Z - 0.45, 16, hmax=1.0, seed=2)
    cols.add("Body", (-BX, YB, F2), (BX, YF, EAVE))
    cols.add("BalconyDeck", (x0, YF, BAL_Z - 0.45), (x1, BAL_Y, BAL_Z))
    cols.add("BalconyRail", (x0, BAL_Y - 0.4, BAL_Z), (x1, BAL_Y, top + 0.35))
    markers["Balcony"] = ((0.0, YF + 1.5, BAL_Z), (0, 1, 0))
    for i, x in enumerate((-12.1, 12.1), start=3):
        markers[f"Lights_{i}"] = ((x, YF + 0.6, 14.0), None)
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(56.0, 32.0, 40.0), attrs={"Stage": 2},
                groups_doc=["Étage en madriers 44 × 18 × 9,85 studs posé sur la ceinture de l'étape 1, sablière à 20,2 ; dessus "
                            "enneigé (caché par le toit de l'étape 3). 7 portes-fenêtres sur un balcon filant de 43 studs "
                            "(41 balustres découpés, consoles, main courante enneigée, glaçons).",
                            "`Balcony` : point sur le balcon devant la porte-fenêtre centrale (un client qui sort) ; `Lights_3`, "
                            "`Lights_4` devant deux portes-fenêtres (PointLight chaudes)."])


# ------------------------------------------------------------------------------------------------ etape 3
def dormer(a, cx, i):
    """Lucarne a deux pans sur le versant avant : jouees de bois, fenetre eclairee. Renvoie le centre de la vitre."""
    yf, yb, ztop, w = 4.0, 1.2, 25.6, 2.2
    a.bx("WoodDark", (cx - w, yb, 21.0), (cx + w, yf, ztop))
    for x in (cx - w, cx + w):
        a.bx("Timber", (x - 0.25, yf - 0.25, 23.0), (x + 0.25, yf + 0.25, ztop), grain=(0, 0, 1))
    a.gable_roof(2 * w, yf - yb, ztop, 35.0, overhang=0.55, thick=0.35, snow=0.6, ridge_axis="Y", cx=cx, cy=(yf + yb) / 2,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    V.window(a, "F", yf, cx, 23.9, 1.8, 1.4, frame="WoodLight", sill="WoodLight")
    return (cx, yf + 0.5, 24.6)


def build_inn3(a):
    cols, markers = V.Cols(), {}
    # grand toit a deux pans (faitage parallele a la rue), neige epaisse, rives et chevrons, glacons
    ridge = a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.6, snow=1.0, ridge_axis="X", cx=0.0, cy=CY,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    for s in (-1, 1):
        x = s * (BX + OV - 0.15)
        a.beam("Timber", (x, YF + OV, eave_z + 0.25), (x, CY, roof_y(CY) + 0.25), 0.3, 0.7)
        a.beam("Timber", (x, YB - OV, eave_z + 0.25), (x, CY, roof_y(CY) + 0.25), 0.3, 0.7)
        for y in (YB + 3.0, CY, YF - 3.0):                                                       # pannes en pignon
            z = roof_y(y) - 0.05
            a.bx("Timber", (s * BX - 0.1 if s > 0 else s * (BX + OV) + 0.3, y - 0.35, z - 0.7),
                 (s * (BX + OV) - 0.3 if s > 0 else s * BX + 0.1, y + 0.35, z), grain=(1, 0, 0))
        V.window(a, "R" if s > 0 else "L", s * BX, CY, 21.4, 2.0, 2.4, frame="Timber")
    for y in (YF + OV - 0.25, YB - OV + 0.25):
        V.icicles(a, -BX - OV + 0.5, BX + OV - 0.5, y, eave_z + 0.1, 15, hmax=1.4, seed=y)
    # lucarnes eclairees
    for i, cx in enumerate(DORMERS, start=5):
        markers[f"Lights_{i}"] = (dormer(a, cx, i), None)
    # cheminees sur le versant arriere
    for i, x in enumerate((-14.0, 14.0), start=1):
        y = -7.0
        markers[f"Smoke_{i}"] = (V.chimney(a, x, y, roof_y(y) - 0.8, 29.0, w=2.0), None)
    # auvent d'entree a deux pans devant le balcon, poteaux sur socles, consoles, enseigne vierge, lanternes
    hw, yb, yf, ez = PORCH
    for sx in (-1, 1):
        px = sx * (hw - 0.4)
        a.bx("Stone", (px - 0.55, yf - 1.05, 0), (px + 0.55, yf + 0.05, 0.9))
        a.bx("Timber", (px - 0.3, yf - 0.8, 0.9), (px + 0.3, yf - 0.2, ez), grain=(0, 0, 1))
        a.beam("Timber", (px, yf - 0.5, ez - 2.0), (px - sx * 1.6, yf - 0.5, ez - 0.2), 0.3, 0.3)
        a.beam("Timber", (px, yb + 0.3, ez - 0.3), (px, yf - 0.5, ez - 0.3), 0.4, 0.5)
        cols.add_c(f"PorchPost{'R' if sx > 0 else 'L'}", (px, yf - 0.5, ez / 2), (0.7, 0.7, ez))
    a.bx("Timber", (-hw, yf - 0.8, ez - 0.55), (hw, yf - 0.2, ez), grain=(1, 0, 0))
    a.gable_roof(2 * hw, yf - yb, ez, 40.0, overhang=0.45, thick=0.4, snow=0.75, ridge_axis="Y", cx=0.0, cy=(yf + yb) / 2,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    a.beam("Timber", (-hw - 0.4, yf + 0.3, ez - 0.25), (0, yf + 0.3, ez + math.tan(R(40)) * hw + 0.1), 0.25, 0.5)
    a.beam("Timber", (hw + 0.4, yf + 0.3, ez - 0.25), (0, yf + 0.3, ez + math.tan(R(40)) * hw + 0.1), 0.25, 0.5)
    sc = V.sign_board(a, (0.0, yf + 0.35, ez + 1.05), 4.4, 1.15, t=0.22, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    for i, sx in enumerate((-1, 1), start=7):
        px = sx * (hw - 0.4)
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", yf - 0.2, px - sx * 0.0, 5.0, s_=0.85), None)
    # guirlande d'ampoules sous l'egout avant (« lumieres »)
    ys = YF + OV - 0.6
    for k in range(4):
        xa = -BX - 0.6 + k * (2 * BX + 1.2) / 4
        xb = xa + (2 * BX + 1.2) / 4
        V.garland(a, (xa, ys, eave_z - 0.3), (xb, ys, eave_z - 0.3), 7, sag=0.7, wire=False)
    markers["Lights_9"] = ((0.0, ys, eave_z - 1.2), None)
    V.anchor(a, *BOX)
    cols.add("Roof", (-BX - OV, YB - OV, EAVE), (BX + OV, YF + OV, ridge - 1.0))
    cols.add("Porch", (-hw - 0.45, yb, ez), (hw + 0.45, yf + 0.45, ez + 3.4))
    return dict(cols=cols, markers=markers, expect=(56.0, 32.0, 40.0), attrs={"Stage": 3},
                groups_doc=["Grand toit à 38° (faîtage parallèle à la rue, débord de 1,6 stud), neige épaisse, glaçons, "
                            "2 lucarnes éclairées (`Lights_5`, `Lights_6`), 2 cheminées sur le versant arrière (`Smoke_1`, "
                            "`Smoke_2`).",
                            "Auvent d'entrée à deux pans devant le balcon (poteaux sur socles de pierre, consoles) ; enseigne "
                            "vierge `MET_Village_Inn_3_Sign_WoodLight` (4,4 × 1,15 studs, face vers −Z) sous le pignon de "
                            "l'auvent : repère `Sign`, SurfaceGui « Auberge » posé par le jeu. Lanternes des poteaux `Lights_7`, "
                            "`Lights_8`.",
                            "Guirlande `MET_Village_Inn_3_Garland_Light` (28 ampoules sous l'égout avant, une pièce : allumage "
                            "d'un coup) ; `Lights_9` au milieu pour une PointLight.",
                            "À cette étape le code retire les 4 échafaudages et les 2 tas posés aux repères de l'étape 1."])


# ------------------------------------------------------------------------------------------------ rendu
def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before]


def pose(objs, pos, look):
    """Place un module importe (repere Blender en metres, cote mur = +Y du module) : +Y du module vers `look`."""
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
    V.person(extra, -6.0, 15.5)
    paths = []
    for tag, show2, show3 in (("etape1", False, False), ("etape2", True, False), ("etape3", True, True)):
        for o in s2:
            o.hide_render = not show2
        for o in s3:
            o.hide_render = not show3
        for o in temp:
            o.hide_render = show3
        paths += V.render_views(root, sc, (-28, -20, 0), (28, 20, 30), [(tag, (0.5, 1.0, 0.42), 40)],
                                os.path.join(mdir, "inn_tmp"), res=(820, 640), zoom=1.4)
    paths += V.render_views(root, sc, (-28, -20, 0), (28, 20, 30), [("arriere", (-0.7, -0.9, 0.45), 40)],
                            os.path.join(mdir, "inn_tmp"), res=(820, 640), zoom=1.4)
    V.composite_row(paths, os.path.join(mdir, "inn_sheet.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/village/inn_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Inn_1` rez 4 500, `_2` étage et balcons 4 000, `_3` toit, "
           "enseigne, lumières 3 500 triangles, emprise 56 × 40, même origine, étages qui s'ajoutent, repère `Sign` à "
           "l'étape 3) et §3.1 plaques 16 (« Fondations et rez sortent de la neige, échafaudage, lanternes ; l'auberge ouvre "
           "pendant les travaux »), 20 (« L'étage descend en place, balcons ») et 25 (« Toit enneigé, enseigne « Auberge », "
           "échafaudage retiré »). Positions `V_Inn_A` (−70 ; −285) cran 18 / `V_Inn_B` (70 ; −280) cran 6. Inspiration : "
           "planche 45 ; aucun texte, aucune marque.", "",
           "Les trois étapes partagent la boîte `_Anchor` (56 × 32 × 40 studs) : même `FinishImport`, même pivot ; elles "
           "s'empilent sans rien remplacer (étage posé à 10,35, toit à 20,2). La planche montre les trois états sous le même "
           "angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux repères, étape 3 sans), puis l'arrière."],
    sections=[("Échafaudage du village (`MET_Village_Scaffold`) : réutilisation, pas de nouveau modèle", [
        "- La commande §9 dit « réutiliser ceux du grand chalet si possible » : c'est possible. Le module "
        "`MET_SummitChalet_Scaffold_A` (480 triangles, 8 × 20 × 3,64 studs, **déjà importé**, asset 80619292838672) a "
        "exactement la taille demandée (8 × 4 × 20, 500 triangles) ; les tas `MET_SummitChalet_Piles_A` (117276744028781) "
        "et `_Piles_B` (117778312502310) servent de « tas ». **Aucun envoi Open Cloud de plus.**",
        "- Poses (repères de `MET_Village_Inn_1`) : `Scaffold_1`, `Scaffold_2` contre le mur arrière, `Scaffold_3`, "
        "`Scaffold_4` contre les pignons ; `Pile_1` (pierres) et `Pile_2` (rondins) aux deux coins avant. Pour chaque copie : "
        "`module:PivotTo(markers.<nom>.WorldCFrame)` (LookVector du repère = vers le mur = côté mur du module, −Z de son "
        "repère). Hauteur 20 : l'échafaudage monte jusqu'à la sablière de l'étape 2 (20,2).",
        "- 4 modules × 480 + 2 tas (≈ 500) ≈ 2 400 triangles pendant le chantier, retirés à l'étape 3 ; le restaurant "
        "n'utilise qu'un tas (`Pile_1` de `MET_Village_Resto_1`)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Pas d'intérieur : les chambres éclairées sont rendues par les vitres chaudes et les PointLight des repères.",
            "Le dessus provisoire des étapes 1 et 2 (plancher, solivage enneigés) n'est vu que d'en haut (caméra de "
            "construction) ; il est caché dès l'étape suivante."])


V.run_pipeline(root, "model_village_inn.py", "inn", "Auberge du village (`MET_Village_Inn_1`, `_2`, `_3`)",
               [dict(name="MET_Village_Inn_1", builder=build_inn1, folder="Village", budget=4500, file="inn_1"),
                dict(name="MET_Village_Inn_2", builder=build_inn2, folder="Village", budget=4000, file="inn_2"),
                dict(name="MET_Village_Inn_3", builder=build_inn3, folder="Village", budget=3500, file="inn_3")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="auberge du village")
