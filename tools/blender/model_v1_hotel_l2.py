# model_v1_hotel_l2.py : annexe de l'hotel niv. 2 (docs/design/CONTENU_V1.md §3.6, lot V1-6), 2 etapes empilees.
# Proprietaire : art-blender-artist. Meme methode que l'hotel (model_v1_hotel.py) : village_kit, boite commune `_Anchor`,
# etapes qui s'empilent sur le MEME pivot, collisions = Parts simples, reperes = Attachments (script de finition genere).
# Commande (src/shared/Config/V1Look.luau, HOTEL_L2) : pavillon independant a 6 studs de l'hotel fini (Hotel_A a droite,
# +62 studs ; Hotel_B a gauche, -62 studs), emprise 48 x 36 studs (19,2 x 14,4 m), facade vers -Z comme l'hotel, SYMETRIQUE
# (le meme modele sert des deux cotes, aucun miroir).
#   Etape 1 « Aile des suites » (MET_Hotel_Annex_1) : socle, rez de pierre (porte double, fenetres), piliers de pierre aux
#            angles, deux etages de madriers a balcons (balustres decoupes, jardinieres de sapin, petites lumieres), toit a
#            32° enneige a faitage parallele a la facade, pignon central vers l'avant, 2 cheminees, glacons.
#   Etape 2 « Spa et salon panoramique » (MET_Hotel_Annex_2) : verriere chaude adossee au rez (devant l'aile, cote -Z) :
#            muret de pierre, poteaux de bois, vitrage teinte (transparence posee par la finition), toit de verre en
#            appentis, interieur visible (bassin chaud, 4 transats, lampes suspendues, sapins en pot), enseigne vierge ;
#            2 bains nordiques en bois chauffes au poele, de part et d'autre (vapeur et fumee : reperes).
# Usage : blender --background --factory-startup --python tools/blender/model_v1_hotel_l2.py -- <racine> [--no-render]
# Repere COMMUN (studs, Blender) : origine = centre de l'emprise de l'annexe, au sol ; facade vers +Y Blender = -Z Roblox.
#   Rien ne sort de l'emprise 48 x 36 (x de -24 a 24, y de -18 a 18).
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

HX, HY, TOP = 24.0, 18.0, 42.0
BOX = ((-HX, -HY, 0.0), (HX, HY, TOP))
BX, YB, YF = 20.0, -15.8, 6.2                         # corps de l'aile 40 x 22
CY = (YB + YF) / 2
HD = (YF - YB) / 2                                    # demi-profondeur (faitage selon X)
SOCLE, F1, F2, EAVE = 1.0, 12.6, 22.4, 31.8
PITCH, OV = 32.0, 1.2
TANP = math.tan(R(PITCH))
PIER = 3.6
BAL_D = 3.0
BAL = (-16.6, 16.6)
XG = 7.0                                              # demi-largeur du pignon central
# verriere du spa (etape 2)
VX, VY0, VY1 = 12.6, YF, 15.0
KNEE, VFLOOR, VEAVE, VWALL = 2.0, 1.4, 9.2, 11.0
TUBS = (-19.4, 19.4)
TUB_Y, TUB_R, TUB_Z = 11.0, 2.0, 0.6

assert "Water" in K.PALETTE


def roof_z(y):
    """Dessous du toit de l'aile (faitage selon X) au droit de y."""
    return EAVE + TANP * (HD - abs(y - CY))


def vroof_z(y):
    """Dessus des chevrons de la verriere (appentis) au droit de y."""
    return VWALL - (y - VY0) / (VY1 - VY0) * (VWALL - VEAVE)


def piers(a, z0, z1, cap=False):
    """Piliers de pierre aux 4 angles (enveloppent l'angle, saillie 0,8), comme l'hotel."""
    for sx in (-1, 1):
        for front in (True, False):
            y0, y1 = (YF - PIER + 0.8, YF + 0.8) if front else (YB - 0.8, YB - 0.8 + PIER)
            x0, x1 = sorted((sx * (BX + 0.8), sx * (BX + 0.8 - PIER)))
            a.bx("Stone", (x0, y0, z0), (x1, y1, z1))
            if cap:
                a.bx("Concrete", (x0 - 0.15, y0 - 0.15, z1), (x1 + 0.15, y1 + 0.15, z1 + 0.45), bevel=0.05)


def balcony(a, cols, name, x0, x1, z, struts=True, rail_h=3.2):
    """Balcon devant la facade (y de YF a YF + BAL_D), plancher au niveau z (comme l'hotel) : abouts de solives, consoles
    obliques facultatives (pas au 1er : la verriere de l'etape 2 passe dessous), balustres decoupes, main courante enneigee."""
    y1 = YF + BAL_D
    a.bx("WoodLight", (x0, YF, z - 0.45), (x1, y1, z), grain=(1, 0, 0))
    a.bx("Timber", (x0 - 0.05, y1 - 0.3, z - 0.75), (x1 + 0.05, y1, z - 0.05), grain=(1, 0, 0))
    x = x0 + 0.6
    while x < x1:
        a.bx("Timber", (x - 0.28, YF, z - 1.0), (x + 0.28, y1 - 0.3, z - 0.45), grain=(0, 1, 0))
        if struts:
            a.beam("Timber", (x, YF, z - 3.0), (x, YF + 2.2, z - 0.95), 0.28, 0.28)
        x += 3.7
    rt = z + rail_h
    a.bx("WoodLight", (x0 - 0.1, y1 - 0.45, rt), (x1 + 0.1, y1 + 0.05, rt + 0.3), grain=(1, 0, 0))
    a.bx("Snow", (x0, y1 - 0.43, rt + 0.3), (x1, y1 + 0.03, rt + 0.5), bevel=0.08, smooth=True)
    a.bx("WoodLight", (x0, y1 - 0.35, z), (x1, y1 - 0.1, z + 0.3), grain=(1, 0, 0))
    n = max(2, int((x1 - x0) / 1.0))
    for i in range(n + 1):
        x = x0 + 0.3 + (x1 - x0 - 0.6) * i / n
        w = 0.6 if i % 2 == 0 else 0.34
        a.bx("WoodLight", (x - w / 2, y1 - 0.3, z + 0.3), (x + w / 2, y1 - 0.14, rt), grain=(0, 0, 1))
    for x in (x0, x1):
        a.bx("Timber", (x - 0.22, y1 - 0.45, z), (x + 0.22, y1, rt + 0.3), grain=(0, 0, 1))
        a.bx("WoodLight", (x - 0.15, YF, rt), (x + 0.15, y1, rt + 0.3), grain=(0, 1, 0))
    cols.add(name, (x0, YF, z - 0.45), (x1, y1, rt + 0.3))
    return y1


def flower_box(a, x0, x1, y, z):
    """Jardiniere de bois garnie de branches de sapin, posee sur la main courante (comme l'hotel)."""
    a.bx("WoodDark", (x0, y - 0.35, z), (x1, y + 0.35, z + 0.6), grain=(1, 0, 0))
    a.bx("Fir", (x0 + 0.05, y - 0.45, z + 0.5), (x1 - 0.05, y + 0.45, z + 1.15), bevel=0.2, smooth=True)
    a.bx("Snow", (x0 + 0.2, y - 0.3, z + 1.1), (x1 - 0.2, y + 0.3, z + 1.25), bevel=0.06, smooth=True)


# ------------------------------------------------------------------------------------------------ etape 1
def build_annex1(a):
    cols, markers = V.Cols(), {}
    # socle de beton, rez de pierre, bandeau du 1er, piliers d'angle jusqu'a la sabliere
    a.bx("Concrete", (-BX - 1.0, YB - 1.0, 0), (BX + 1.0, YF + 1.0, SOCLE), bevel=0.05)
    a.bx("Stone", (-BX, YB, SOCLE), (BX, YF, F1 - 1.0))
    a.bx("Timber", (-BX - 0.2, YB - 0.2, F1 - 1.0), (BX + 0.2, YF + 0.2, F1), grain=(1, 0, 0))
    piers(a, 0.0, EAVE, cap=True)
    # rez : porte double sous linteau, fenetres ; marche de beton (cachee sous le plancher de la verriere a l'etape 2)
    for dx in (-1.45, 1.45):
        V.door(a, "F", YF, dx, 2.8, 7.6, z0=SOCLE, leaf="Timber", frame="Timber", step=False)
    a.bx("Stone", (-3.4, YF, SOCLE + 7.9), (3.4, YF + 0.35, SOCLE + 8.9))
    a.bx("Concrete", (-3.6, YF + 1.0, 0.0), (3.6, YF + 2.1, SOCLE / 2), bevel=0.04)
    for x in (-6.8, 6.8):
        V.window(a, "F", YF, x, SOCLE + 3.0, 3.2, 5.2, frame="WoodLight", sill="Stone")
    for x in (-14.6, 14.6):
        V.window(a, "F", YF, x, SOCLE + 3.0, 2.4, 5.2, frame="WoodLight", sill="Stone")
    for x in (-13.0, -4.5, 4.5, 13.0):
        V.window(a, "B", YB, x, SOCLE + 3.6, 2.6, 4.4, frame="WoodLight", sill="Stone", shutters=(None, True))
    for face, plane in (("L", -BX), ("R", BX)):
        for s in (-9.4, -2.0):
            V.window(a, face, plane, s, SOCLE + 3.6, 2.6, 4.4, frame="WoodLight", sill="Stone", shutters=(None, True))
    for i, x in enumerate((-3.9, 3.9), start=1):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 5.4, s_=0.8), None)
    # deux etages de madriers, bandeau entre etages, sabliere
    a.bx("WoodDark", (-BX, YB, F1), (BX, YF, EAVE - 0.5))
    a.bx("Timber", (-BX - 0.25, YB - 0.25, F2 - 0.8), (BX + 0.25, YF + 0.25, F2), grain=(1, 0, 0))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, EAVE - 0.6), (BX + 0.2, y1, EAVE), grain=(1, 0, 0))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, EAVE - 0.6), (x1, YF + 0.2, EAVE), grain=(0, 1, 0))
    for z in (F1, F2):
        for x in (-13.2, -6.6, 0.0, 6.6, 13.2):
            V.window(a, "F", YF, x, z + 0.35, 2.6, 6.6, frame="WoodLight", sill="WoodLight")
        for x in (-13.0, -4.5, 4.5, 13.0):
            V.window(a, "B", YB, x, z + 2.4, 2.6, 4.4, frame="WoodLight", sill="WoodLight", shutters=(None, True))
        for face, plane in (("L", -BX), ("R", BX)):
            for s in (-9.4, -2.0):
                V.window(a, face, plane, s, z + 2.4, 2.6, 4.4, frame="WoodLight", sill="WoodLight", shutters=(None, True))
    # balcons des suites (1er sans consoles obliques : la verriere passe dessous), jardinieres, petites lumieres
    balcony(a, cols, "Balcony1", BAL[0], BAL[1], F1, struts=False)
    balcony(a, cols, "Balcony2", BAL[0], BAL[1], F2, struts=True)
    for z in (F1, F2):
        for k in range(5):
            xa = BAL[0] + 0.4 + k * (BAL[1] - BAL[0] - 0.8) / 5
            flower_box(a, xa + 0.4, xa + (BAL[1] - BAL[0] - 0.8) / 5 - 0.4, YF + BAL_D - 0.2, z + 3.7)
    g = a.group
    a.group = "Downlights"
    for z in (F1, F2):
        for i in range(8):
            x = BAL[0] + (BAL[1] - BAL[0]) * (i + 0.5) / 8
            a.cyl("Light", 0.22, 0.1, (x, YF + 1.6, z - 0.55), seg=6)
    a.group = g
    markers["Lights_3"] = ((0.0, YF - 2.0, F1 + 4.0), None)
    markers["Lights_4"] = ((0.0, YF - 2.0, F2 + 4.0), None)
    markers["Lights_5"] = ((0.0, YF + 1.6, F2 - 1.2), None)
    # toit a 32° (faitage parallele a la facade), neige epaisse, rives des pignons lateraux, glacons
    ridge = a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.7, snow=1.2, ridge_axis="X", cx=0.0, cy=CY,
                         roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - TANP * OV
    for xx in (BX + OV - 0.2, -(BX + OV - 0.2)):
        for s in (-1, 1):
            a.beam("Timber", (xx, CY + s * (HD + OV), eave_z + 0.35), (xx, CY, roof_z(CY) + 0.35), 0.4, 0.9)
    for s, y in ((1, YF + OV - 0.3), (-1, YB - OV + 0.3)):
        V.icicles(a, -BX - OV + 0.6, BX + OV - 0.6, y, eave_z + 0.1, 16, hmax=1.5, seed=s * 2.3)
    # pignons lateraux : fenetre des combles, abouts de pannes
    for face, plane in (("L", -BX), ("R", BX)):
        V.window(a, face, plane, CY, EAVE + 0.6, 2.8, 3.4, frame="WoodLight", sill="WoodLight")
        sgn = -1 if face == "L" else 1
        for y in (CY - 5.5, CY, CY + 5.5):
            z = roof_z(y) - 0.9
            a.bx("Timber", (sgn * BX - 0.02 if sgn > 0 else -BX - OV + 0.1, y - 0.35, z - 0.7),
                 (BX + OV - 0.1 if sgn > 0 else -BX + 0.02, y + 0.35, z), grain=(1, 0, 0))
    # pignon central vers l'avant (rappel du pignon de l'hotel) : fenetre, aisseliers, rives
    gd = 7.8
    gcy = YF - gd / 2
    gr = a.gable_roof(2 * XG, gd, EAVE, PITCH, overhang=1.0, thick=0.6, snow=1.0, ridge_axis="Y", cx=0.0, cy=gcy,
                      roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    gtop = EAVE + TANP * XG
    for s in (-1, 1):
        a.beam("Timber", (s * (XG + 1.0), YF + 0.85, EAVE - TANP * 1.0 + 0.3), (0.0, YF + 0.85, gtop + 0.3), 0.3, 0.7)
        a.beam("Timber", (s * 3.6, YF + 0.25, EAVE + 0.3), (s * 1.6, YF + 0.25, EAVE + 2.6), 0.3, 0.3)
    V.window(a, "F", YF, 0.0, EAVE + 0.35, 2.2, 2.4, frame="WoodLight", sill="WoodLight")
    V.icicles(a, -XG - 0.6, XG + 0.6, YF + 0.95, EAVE - TANP * 1.0 + 0.05, 8, hmax=1.0, seed=0.7)
    # 2 cheminees de pierre sur le versant arriere
    for i, x in enumerate((-11.0, 11.0), start=1):
        y = CY - 5.5
        markers[f"Smoke_{i}"] = (V.chimney(a, x, y, roof_z(y) - 0.8, roof_z(y) + 3.6, w=2.2), None)
    # neige au pied
    for c, s in (((-BX - 1.8, -11.0, 0), (1.2, 3.0, 0.8)), ((BX + 1.8, -6.0, 0), (1.2, 3.0, 0.8)),
                 ((0.0, YB - 1.0, 0), (5.0, 0.8, 0.7))):
        V.drift(a, c, s, sub=1)
    markers["Door"] = ((0.0, YF + 3.0, 0.0), (0, 1, 0))
    markers["Guest_1"] = ((-2.0, YF + 3.2, 0.0), (0, -1, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (-BX - 0.8, YB - 0.8, 0), (BX + 0.8, YF + 0.8, EAVE))
    cols.add("Socle", (-BX - 1.0, YB - 1.0, 0), (BX + 1.0, YF + 1.0, SOCLE))
    cols.add("Step", (-3.6, YF + 1.0, 0), (3.6, YF + 2.1, SOCLE / 2))
    cols.add("Roof", (-BX - OV, YB - OV, EAVE), (BX + OV, YF + OV, ridge - 1.5))
    cols.add("FrontGable", (-XG - 1.0, YF - gd, EAVE), (XG + 1.0, YF + 1.0, gr - 1.0))
    return dict(cols=cols, markers=markers, expect=(48.0, TOP, 36.0), attrs={"Stage": 1}, sleep_glass=True,
                groups_doc=["**Aile des suites** 40 × 22 studs (16 × 8,8 m) au fond de l'emprise : socle de béton, **rez de "
                            "pierre** (texture `rustic_stone_wall_02`) haut de 11,6 studs avec porte double de 7,6 studs sous "
                            "linteau, 4 fenêtres en façade, fenêtres à volets ouverts sur les côtés et l'arrière ; "
                            "**piliers de pierre** de 3,6 studs aux 4 angles jusqu'à la sablière, chapeautés (comme l'hôtel).",
                            "**Deux étages de madriers** (texture `wood_plank_wall`, 12,6 à 31,8 studs), bandeau entre "
                            "étages ; 5 porte-fenêtres par étage sur des **balcons** à balustres découpés (x de −16,6 à 16,6 ; "
                            "consoles obliques au 2e seulement : la verrière de l'étape 2 passe sous le 1er), **jardinières de "
                            "sapin**, petites lumières sous les balcons `MET_Hotel_Annex_1_Downlights_Light` (`Lights_5`).",
                            "**Toit à 32°** à faîtage parallèle à la façade (débord 1,4 stud), neige épaisse, glaçons, rives "
                            "et abouts de pannes sur les pignons latéraux (fenêtre des combles) ; **pignon central** vers "
                            "l'avant (14 studs, rappel du pignon de l'hôtel) ; 2 cheminées de pierre (`Smoke_1`, `Smoke_2`).",
                            "Lanternes de la porte `Lights_1`, `Lights_2` (elles éclairent l'intérieur de la verrière à "
                            "l'étape 2) ; `Lights_3`, `Lights_4` derrière les porte-fenêtres ; `Door`, `Guest_1`. Toutes les "
                            "vitres sont **éteintes** par défaut (attribut `GlowColor`, comme l'hôtel) : le code les allume "
                            "le soir.",
                            "Façade symétrique : le même modèle sert à droite (`Hotel_A`, +62 studs) et à gauche (`Hotel_B`, "
                            "−62 studs) de l'hôtel."])


# ------------------------------------------------------------------------------------------------ etape 2
def lounger(a, x, y):
    """Transat de spa (cadre de bois clair, coussin creme), tete vers l'aile (-Y), pieds vers la vitre."""
    z = VFLOOR
    a.bx("WoodLight", (x - 0.65, y - 1.6, z + 0.6), (x + 0.65, y + 1.6, z + 0.82), grain=(0, 1, 0))
    for yy in (y - 1.4, y + 1.4):
        a.bx("WoodLight", (x - 0.65, yy - 0.12, z), (x + 0.65, yy + 0.12, z + 0.6))
    a.bx("FabricCream", (x - 0.58, y - 0.6, z + 0.82), (x + 0.58, y + 1.55, z + 1.02), bevel=0.06)
    a.box("FabricCream", (1.16, 1.3, 0.2), (x, y - 1.05, z + 1.35), rot=(R(-40), 0, 0), bevel=0.06)
    a.box("WoodLight", (1.3, 1.4, 0.16), (x, y - 1.2, z + 1.2), rot=(R(-40), 0, 0))


def nordic_tub(a, cols, markers, i, x, y):
    """Bain nordique : bac de douelles cercle de fer, eau chaude, poele a bois et son tuyau, plancher et marche."""
    z = TUB_Z
    a.bx("WoodLight", (x - 3.1, y - 3.0, 0.0), (x + 3.1, y + 3.0, z), grain=(0, 1, 0))
    a.bx("Snow", (x - 3.0, y - 2.9, z), (x - 1.8, y - 1.6, z + 0.25), bevel=0.08, smooth=True)
    a.cyl("WoodDark", TUB_R, 3.0, (x, y, z), seg=14, smooth=True)
    for zz in (z + 0.5, z + 2.3):
        a.cyl("Iron", TUB_R + 0.05, 0.22, (x, y, zz), seg=14, caps=False)
    a.cyl("WoodLight", TUB_R + 0.08, 0.16, (x, y, z + 3.0), seg=14)                       # rebord
    a.cyl("Water", TUB_R - 0.25, 0.1, (x, y, z + 3.12), seg=14)
    a.bx("WoodLight", (x - 0.9, y + TUB_R - 0.1, z), (x + 0.9, y + TUB_R + 1.0, z + 1.5), grain=(1, 0, 0))   # marche
    sx = -1 if x < 0 else 1
    px, py = x + sx * 0.2, y - TUB_R - 0.75
    a.bx("Iron", (px - 0.55, py - 0.5, z), (px + 0.55, py + 0.5, z + 1.6), bevel=0.06)      # poele
    a.cyl("Iron", 0.2, 4.4, (px, py, z + 1.6), seg=6)
    a.cone("Iron", 0.45, 0.35, (px, py, z + 6.0), seg=6, rtop=0.12)
    markers[f"Smoke_{i}"] = ((px, py, z + 6.5), None)
    markers[f"Steam_{i}"] = ((x, y, z + 3.4), None)
    markers[f"Bather_{i}"] = ((x, y + 0.6, z + 1.4), (0, 1, 0))
    cols.add(f"Deck_{i}", (x - 3.1, y - 3.0, 0), (x + 3.1, y + 3.0, z))
    cols.add(f"Tub_{i}", (x - TUB_R, y - TUB_R, z), (x + TUB_R, y + TUB_R, z + 3.1))
    cols.add(f"Stove_{i}", (px - 0.55, py - 0.5, z), (px + 0.55, py + 0.5, z + 1.6))


def build_annex2(a):
    cols, markers = V.Cols(), {}
    # muret de pierre (porte au milieu de la facade), plancher de bois clair
    a.bx("Stone", (-VX, VY1 - 0.7, 0.0), (-1.7, VY1, KNEE))
    a.bx("Stone", (1.7, VY1 - 0.7, 0.0), (VX, VY1, KNEE))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * VX, sx * (VX - 0.7)))
        a.bx("Stone", (x0, VY0, 0.0), (x1, VY1 - 0.7, KNEE))
    for sx in (-1, 1):                                                                         # couvertine
        a.bx("Concrete", (min(sx * 1.6, sx * (VX + 0.1)), VY1 - 0.8, KNEE), (max(sx * 1.6, sx * (VX + 0.1)), VY1 + 0.1, KNEE + 0.15))
        x0, x1 = sorted((sx * (VX + 0.1), sx * (VX - 0.8)))
        a.bx("Concrete", (x0, VY0, KNEE), (x1, VY1 + 0.1, KNEE + 0.15))
    a.bx("WoodLight", (-VX + 0.7, VY0, 0.0), (VX - 0.7, VY1 - 0.7, VFLOOR), grain=(1, 0, 0))
    a.bx("WoodLight", (-1.7, VY1 - 0.7, 0.0), (1.7, VY1, VFLOOR), grain=(1, 0, 0))            # seuil
    a.bx("Concrete", (-2.4, VY1, 0.0), (2.4, VY1 + 1.2, VFLOOR / 2), bevel=0.04)             # marche
    a.bx("Snow", (-2.3, VY1 + 0.6, VFLOOR / 2), (-1.4, VY1 + 1.15, VFLOOR / 2 + 0.18), bevel=0.06, smooth=True)
    # poteaux de facade (travees de 2,8 studs), traverse haute, vitrage teinte (GlassDark : transparence de la finition)
    xs = [-VX + 2.8 * k for k in range(10)]
    for x in xs:
        z0 = 0.0 if abs(abs(x) - 1.4) < 0.01 else KNEE + 0.15
        a.bx("Timber", (x - 0.2, VY1 - 0.55, z0), (x + 0.2, VY1 - 0.15, VEAVE), grain=(0, 0, 1))
    a.bx("Timber", (-VX - 0.2, VY1 - 0.6, VEAVE - 0.4), (VX + 0.2, VY1 - 0.1, VEAVE), grain=(1, 0, 0))
    for k in range(9):
        x0, x1 = xs[k] + 0.2, xs[k + 1] - 0.2
        if abs((x0 + x1) / 2) < 0.1:                                                            # porte vitree double
            a.bx("GlassDark", (x0, VY1 - 0.4, VFLOOR), (x1, VY1 - 0.32, VFLOOR + 6.8))
            a.bx("Timber", (x0, VY1 - 0.45, VFLOOR + 6.8), (x1, VY1 - 0.25, VFLOOR + 7.1))
            a.bx("GlassDark", (x0, VY1 - 0.4, VFLOOR + 7.1), (x1, VY1 - 0.32, VEAVE - 0.4))
            a.bx("Timber", (-0.06, VY1 - 0.45, VFLOOR), (0.06, VY1 - 0.25, VFLOOR + 6.8))
            for dx in (-0.4, 0.4):
                a.bx("Iron", (dx - 0.05, VY1 - 0.25, VFLOOR + 2.6), (dx + 0.05, VY1 - 0.12, VFLOOR + 4.0))
            continue
        a.bx("GlassDark", (x0, VY1 - 0.4, KNEE + 0.15), (x1, VY1 - 0.32, VEAVE - 0.4))
        a.bx("Timber", (x0, VY1 - 0.45, 6.2), (x1, VY1 - 0.27, 6.4))                            # petit bois
    # cotes : poteaux, chevron de rive en pente, vitrage trapezoidal
    ys = [VY0 + 0.3, VY0 + 3.3, VY0 + 6.3, VY1 - 0.35]
    for sx in (-1, 1):
        x = sx * (VX - 0.35)
        for y in ys[:-1]:
            a.bx("Timber", (x - 0.2, y - 0.2, KNEE + 0.15), (x + 0.2, y + 0.2, vroof_z(y) - 0.1), grain=(0, 0, 1))
        a.beam("Timber", (x, VY0, VWALL - 0.2), (x, VY1 - 0.35, VEAVE - 0.2), 0.4, 0.4)
        for k in range(3):
            y0, y1 = ys[k] + 0.2, ys[k + 1] - 0.2
            prof = [(y0, KNEE + 0.15), (y1, KNEE + 0.15), (y1, vroof_z(y1) - 0.35), (y0, vroof_z(y0) - 0.35)]
            a.prism_x("GlassDark", prof, x - 0.04, x + 0.04)
    # toit de verre en appentis : solin, chevrons, vitrage, gouttiere, neige en pied de pente, glacons
    a.bx("Iron", (-VX - 0.3, VY0, VWALL - 0.05), (VX + 0.3, VY0 + 0.5, VWALL + 0.35))
    ang = math.atan2(VWALL - VEAVE, VY1 - VY0)
    yE = VY1 + 0.4
    zE = vroof_z(yE)
    for x in xs + [0.0]:
        if abs(x) < 0.1 and x != 0.0:
            continue
        a.beam("Timber", (x, VY0, VWALL), (x, yE, zE), 0.3, 0.4)
    L = math.hypot(yE - VY0, VWALL - zE)
    for k in range(9):
        x0, x1 = xs[k] + 0.15, xs[k + 1] - 0.15
        segs = [(x0, -0.15), (0.15, x1)] if x0 < 0 < x1 else [(x0, x1)]
        for u0, u1 in segs:
            c = Vector(((u0 + u1) / 2, (VY0 + yE) / 2, (VWALL + zE) / 2 + 0.12))
            a.box("GlassDark", (u1 - u0, L - 0.4, 0.08), tuple(c), rot=(-ang, 0, 0))
    a.bx("Iron", (-VX - 0.3, yE - 0.1, zE - 0.45), (VX + 0.3, yE + 0.35, zE - 0.05))
    nrm = Vector((0.0, math.sin(ang), math.cos(ang)))
    for sx in (-1, 1):
        c = Vector((sx * VX / 2, yE - 1.0, vroof_z(yE - 1.0))) + nrm * 0.35
        a.box("Snow", (VX - 0.4, 1.8, 0.45), tuple(c), rot=(-ang, 0, 0), bevel=0.15, smooth=True)
    V.icicles(a, -VX, VX, yE + 0.15, zE - 0.45, 14, hmax=1.0, seed=0.4)
    # enseigne vierge « Spa » sur la traverse haute, bandeau chaud dessous
    sc = V.sign_board(a, (0.0, VY1 - 0.2, VEAVE + 1.1), 6.0, 1.3, t=0.22, snow=True)
    markers["Sign"] = (sc, (0, 1, 0))
    for dx in (-2.6, 2.6):
        a.bx("Iron", (dx - 0.08, VY1 - 0.35, VEAVE), (dx + 0.08, VY1 - 0.15, VEAVE + 0.5))
    a.bx("Light", (-2.9, VY1 - 0.05, VEAVE - 0.35), (2.9, VY1 + 0.05, VEAVE - 0.2))
    # interieur : bassin chaud, 4 transats, sapins en pot, lampes suspendues
    a.bx("Stone", (-6.5, 7.6, VFLOOR), (6.5, 8.2, VFLOOR + 0.45))
    a.bx("Stone", (-6.5, 12.0, VFLOOR), (6.5, 12.6, VFLOOR + 0.45))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 6.5, sx * 5.9))
        a.bx("Stone", (x0, 8.2, VFLOOR), (x1, 12.0, VFLOOR + 0.45))
    a.bx("Water", (-5.9, 8.2, VFLOOR - 0.3), (5.9, 12.0, VFLOOR + 0.28))
    for x in (-10.8, -8.6, 8.6, 10.8):
        lounger(a, x, 10.4)
    for x, y in ((-11.2, 7.0), (11.2, 7.0), (-11.2, 13.6), (11.2, 13.6)):
        V.planter_fir(a, x, y, VFLOOR, s=0.65)
    for i, x in enumerate((-5.0, 0.0, 5.0), start=1):
        y = 10.1
        zt = vroof_z(y)
        a.beam("Iron", (x, y, zt), (x, y, 7.4), 0.05, 0.05)
        a.cone("Iron", 0.55, 0.45, (x, y, 6.95), seg=8, rtop=0.12)
        a.cyl("Light", 0.32, 0.12, (x, y, 6.85), seg=8)
        markers[f"Lights_{i}"] = ((x, y, 6.6), None)
    markers["Lights_4"] = ((0.0, VY1 - 0.2, VEAVE - 0.6), None)
    for i, (x, sx) in enumerate(((-10.8, 1), (-8.6, 1), (8.6, -1), (10.8, -1)), start=1):
        markers[f"Seat_{i}"] = ((x, 10.9, VFLOOR + 1.0), (0, 1, 0))
    # bains nordiques de part et d'autre de la verriere (devant les piliers de l'aile)
    for i, x in enumerate(TUBS, start=1):
        nordic_tub(a, cols, markers, i, x, TUB_Y)
    for c, s in (((-VX - 1.0, VY1 - 1.0, 0), (1.0, 1.6, 0.7)), ((VX + 1.0, VY1 - 1.0, 0), (1.0, 1.6, 0.7))):
        V.drift(a, c, s, sub=1)
    markers["Door"] = ((0.0, VY1 + 2.2, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Veranda", (-VX - 0.1, VY0, 0), (VX + 0.1, VY1 + 0.1, VEAVE))
    an = math.atan2(VWALL - VEAVE, VY1 - VY0)
    th = 0.6
    mid = Vector((0.0, (VY0 + yE) / 2, (VWALL + zE) / 2 + 0.3))
    nn = Vector((0.0, math.sin(an), math.cos(an)))
    cols.add_c("GlassRoof", tuple(mid - nn * th / 2), (2 * VX + 0.6, L, th), rotx=-an)
    cols.add("Step", (-2.4, VY1, 0), (2.4, VY1 + 1.2, VFLOOR / 2))
    cols.add("Sign", (-3.1, VY1 - 0.4, VEAVE), (3.1, VY1 + 0.1, VEAVE + 2.0))
    return dict(cols=cols, markers=markers, expect=(48.0, TOP, 36.0), attrs={"Stage": 2}, transp={"GlassDark": 0.45},
                groups_doc=["**Verrière du spa et salon panoramique** adossée au rez de l'aile, devant elle (côté −Z, comme "
                            "la boîte de repli) : 25,2 × 8,8 studs, muret de pierre chapeauté de béton, poteaux de bois en "
                            "travées de 2,8 studs, porte vitrée double au milieu (marche de béton), **toit de verre en "
                            "appentis** (de 11 à 9,2 studs) sur chevrons, solin et gouttière de fer, neige en pied de pente, "
                            "glaçons. Le 1er balcon de l'aile (sans consoles obliques) passe au-dessus.",
                            "Vitrage `MET_Hotel_Annex_2_GlassDark` (#2B3A4F) : le script de finition pose **Transparency = 0,45** "
                            "(table `transp`) : l'intérieur chaud se voit de jour comme de nuit, par la façade et par le toit "
                            "(caméra de construction à 55°). Ces vitres ne sont PAS des vitres « éteintes » (`sleepGlass` faux).",
                            "**Intérieur** : plancher de bois clair, **bassin chaud** (margelle de pierre, eau `Water` #3E8DAE, "
                            "nouvelle clé), 4 transats crème (`Seat_1..4`), 4 sapins en pot, 3 lampes suspendues chaudes "
                            "(`Lights_1..3`) ; les lanternes de la porte de l'aile (étape 1) éclairent aussi le fond.",
                            "**Enseigne vierge** `MET_Hotel_Annex_2_Sign_WoodLight` (6 × 1,3 studs, face vers −Z) sur la "
                            "traverse haute, bandeau chaud dessous (`Lights_4`) : repère `Sign`, SurfaceGui « Spa » posé par le "
                            "jeu.",
                            "**2 bains nordiques** en bois de part et d'autre (devant les piliers de l'aile, symétriques) : "
                            "bac cerclé de fer, eau chaude, rebord, marche, poêle à bois et tuyau ; repères `Smoke_1`, `Smoke_2` "
                            "(fumée du poêle), `Steam_1`, `Steam_2` (vapeur au-dessus de l'eau, pour le code s'il le veut), "
                            "`Bather_1`, `Bather_2` (baigneurs) ; `Door` devant la porte de la verrière."])


# ------------------------------------------------------------------------------------------------ rendu
def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before]


def render(sc, built, mdir):
    s1, s2 = (b["objs"] for b in built)
    V.apply_preview_materials(root, s1 + s2)
    tint = V.simple_mat("M_GlassDark_preview", "2B3A4F", 0.1, alpha=0.55)               # transparence 0,45 de la finition
    for o in s2:
        if o.name.endswith("_GlassDark"):
            o.data.materials[0] = tint
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    ref = V.person(extra, 3.0, 17.0)
    paths = []
    mn, mx = (-24, -18, 0), (24, 18, 40)
    for tag, show1, show2 in (("etape1", True, False), ("etape2_seule", False, True), ("empilees", True, True)):
        for o in s1:
            o.hide_render = not show1
        for o in s2:
            o.hide_render = not show2
        box = (mn, mx) if show1 else ((-24, 4, 0), (24, 18, 12))
        paths += V.render_views(root, sc, box[0], box[1], [(tag, (0.55, 1.0, 0.45), 40)], os.path.join(mdir, "hotel_l2_tmp"),
                                res=(760, 680), zoom=1.3)
    paths += V.render_views(root, sc, mn, mx, [("vue55", (0.35, 0.6, 1.0), 40), ("arriere", (-0.75, -0.9, 0.45), 40)],
                            os.path.join(mdir, "hotel_l2_tmp"), res=(760, 680), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "hotel_l2_sheet.png"))
    # contexte (Hotel_A) : l'hotel fini (etapes 1 a 3, sans grue ni echafaudage) a 62 studs a gauche de l'annexe
    bdir = os.path.join(root, "assets", "models", "v1")
    temp = []
    for f in ("hotel_1", "hotel_2", "hotel_3"):
        objs = import_fbx(os.path.join(bdir, f + ".fbx"))
        for o in objs:
            o.matrix_world = K.mat4((-62.0 * V.U, 0.0, 0.0)) @ o.matrix_world
            if "_Worksite_" in o.name:
                o.hide_render = True
        temp += objs
    V.apply_preview_materials(root, [o for o in temp if o.type == "MESH"])
    for o in ref:
        o.hide_render = True
    cpaths = V.render_views(root, sc, (-94, -22, 0), (24, 22, 50), [("contexte", (0.3, 1.0, 0.45), 40),
                                                                      ("contexte55", (0.2, 0.6, 1.0), 40)],
                            os.path.join(mdir, "hotel_l2_tmp"), res=(1000, 620), zoom=1.15)
    V.composite_row(cpaths, os.path.join(mdir, "hotel_l2_context.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/v1/hotel_l2_sheet.png", "assets/models/v1/hotel_l2_context.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.6 (hôtel niv. 2 : « Aile des suites », puis « Spa et salon "
           "panoramique ») et `src/shared/Config/V1Look.luau`, bloc `HOTEL_L2` (lot V1-6) : **annexe** à 6 studs de l'hôtel "
           "fini, centre à +62 studs (`Hotel_A`, à droite) ou −62 studs (`Hotel_B`, à gauche), emprise **48 × 36 studs** "
           "(19,2 × 14,4 m), façade vers −Z, **symétrique** (le même modèle sert des deux côtés). Noms attendus par le code : "
           "`Hotel/MET_Hotel_Annex_1` et `_2`. Même style que `MET_Hotel_1..3` (rez de pierre, étages de madriers, piliers "
           "de pierre, balcons à balustres découpés, jardinières de sapin, toit enneigé). Aucun texte, aucune marque.", "",
           "Les deux étapes partagent la boîte `_Anchor` (48 × 42 × 36 studs) : même `FinishImport`, **même pivot** (centre "
           "de l'emprise, au sol) ; elles s'empilent sans rien remplacer (la verrière se pose devant l'aile, dans la bande "
           "avant laissée libre). Planche `hotel_l2_sheet.png` : étape 1 seule, étape 2 seule, étapes empilées (même angle), "
           "vue de la caméra de construction (55°), arrière ; silhouette rouge = avatar de 5 studs. Le vitrage de la "
           "verrière y est rendu à 55 % d'opacité (comme la transparence 0,45 de la finition). Planche `hotel_l2_context.png` : "
           "l'annexe à côté de l'hôtel fini (`Hotel_A` : FBX de `MET_Hotel_1..3` posés à −62 studs, grue cachée)."],
    sections=[("Écarts avec les boîtes de repli (`V1Look.HOTEL_L2`)", [
        "- Aile : 40 × 22 studs + piliers (boîte 44 × 32) au fond de l'emprise (z Roblox de −6,2 à 15,8 : la boîte allait de "
        "−16 à 16), hauteur au faîtage ≈ 40 studs (boîte plate à 32,7) : le toit à deux pans est plus haut que la boîte.",
        "- Verrière : 25,2 × 8,8 studs, de z Roblox −15 à −6,2 (boîte 30 × 8 × 8 de −24 à −16, qui **sortait de l'emprise** "
        "de 6 studs) : tout tient dans les 48 × 36, ce qui garde l'emprise d'éjection (`V1Rules.AnnexSite`) et les "
        "fondations automatiques justes. Les bains nordiques occupent les coins avant (x = ±19,4)."]),
        ("Emplacement", [
            "- `Hotel_A` (+62) : l'annexe va de x = 38 à 86 studs dans le repère de l'hôtel ; la terrasse de `MET_Hotel_3` "
            "s'arrête à 31,6 : 6,4 studs libres. `Hotel_B` (−62) : symétrique (l'hôtel n'a rien à gauche au-delà de 22,8)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (textures PBR déjà envoyées) ; occlusion ambiante non cuite.",
            "Nouvelle clé `Water` (#3E8DAE, Glass) : absente de la copie Studio d'ApplyPalette, posée par le script de "
            "finition (table `EXTRA`).",
            "Transparence du vitrage (0,45) : à juger dans Studio en qualité basse (tri des surfaces transparentes) ; si "
            "elle gêne, mettre `transp = {}` pour `MET_Hotel_Annex_2` dans le script de finition (vitrage sombre opaque).",
            "Pas d'intérieur visitable : la verrière est pleine pour les collisions (Part `Veranda`) ; l'aile ne se visite "
            "pas (vitres éteintes le jour, allumées le soir par le code)."])


V.run_pipeline(root, "model_v1_hotel_l2.py", "hotel_l2", "Hôtel niv. 2, annexe (`MET_Hotel_Annex_1`, `_2`)",
               [dict(name="MET_Hotel_Annex_1", builder=build_annex1, folder="Hotel", budget=9000, file="hotel_l2_1"),
                dict(name="MET_Hotel_Annex_2", builder=build_annex2, folder="Hotel", budget=4500, file="hotel_l2_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="annexe de l'hôtel niv. 2",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
