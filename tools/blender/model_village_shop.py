# model_village_shop.py : maison-boutique du village (docs/design/VILLAGE.md §3.1 plaques 3, 10, 18 ; §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/46_boutique-souvenirs.jpg (pignon sur rue,
# pierre et planches, vitrine eclairee, guirlande) et 77 (auvents a rayures) ; rien de copie, aucun texte modelise :
# l'enseigne « Boutique » (et son pictogramme) est posee par le jeu en SurfaceGui sur le panneau vierge `_Sign`.
# Usage : blender --background --factory-startup --python tools/blender/model_village_shop.py -- <racine> [--no-render]
#
# 4 modeles, MEME boite et MEME pivot (repere `_Anchor` aux coins de la boite 24 x 23 x 20 studs) :
#   MET_Village_Shop                      la maison (commune aux 3 boutiques)
#   MET_Village_ShopVitrine_Souvenirs     etageres et souvenirs, auvent rouge, presentoir de cartes, banc
#   MET_Village_ShopVitrine_Ski           skis et casques en vitrine, auvent bleu, ratelier de skis
#   MET_Village_ShopVitrine_Cheese        fromages et bocaux, auvent vert, etal de marche
# Le code pose la maison et UNE vitrine au meme CFrame. Repere (studs, Blender) : origine = centre de l'emprise 24 x 20,
# au sol ; facade (vitrine, porte) vers +Y Blender = -Z Roblox.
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

BX, YB, YF = 9.5, -8.5, 6.5        # corps : X [-9,5 ; 9,5], Y [-8,5 ; 6,5] (face avant)
YS = 5.0                           # face avant du bloc de pierre (fond de la vitrine)
GF, EAVE, PITCH, OV = 8.0, 11.0, 38.0, 1.4
VIT = (-7.6, 2.2, 2.0, 7.0)        # vitrine x0, x1, z0, z1
DOOR = (5.0, 3.2, 7.0, 0.6)        # centre, largeur, hauteur, seuil
BOX = ((-12.0, -10.0, 0.0), (12.0, 10.0, 23.0))
CHIM = (-5.0, -4.5)


def roof_z(x):
    return EAVE + math.tan(R(PITCH)) * (BX - abs(x))


def build_shop(a):
    cols, markers = V.Cols(), {}
    vx0, vx1, vz0, vz1 = VIT
    dc, dw, dh, dz = DOOR
    # rez en pierre (cotes, arriere), piles d'angle en facade, soubassement
    a.bx("Stone", (-BX, YB, 0), (BX, YS, GF))
    for x0, x1 in ((-BX, -8.0), (8.0, BX)):
        a.bx("Stone", (x0, YS, 0), (x1, YF + 0.1, GF))
    for x0, x1 in ((-8.0, dc - dw / 2 - 0.3), (dc + dw / 2 + 0.3, 8.0)):
        a.bx("Stone", (x0, YS + 0.9, 0), (x1, YF + 0.1, 1.2))
    # facade en planches entre les piles, percee de la vitrine et de la porte
    fw = lambda x0, x1, z0, z1: a.bx("WoodDark", (x0, YS + 0.9, z0), (x1, YF, z1), grain=(1, 0, 0))
    fw(-8.0, vx0, 1.2, GF)
    fw(vx0, vx1, 1.2, vz0)
    fw(vx0, vx1, vz1, GF)
    fw(vx1, dc - dw / 2 - 0.3, 1.2, GF)
    fw(dc - dw / 2 - 0.3, dc + dw / 2 + 0.3, dz + dh + 0.32, GF)
    fw(dc + dw / 2 + 0.3, 8.0, 1.2, GF)
    # vitrine : fond lumineux, tableaux en bois, appui, petits bois
    a.bx("Glass", (vx0, YS, vz0), (vx1, YS + 0.08, vz1))
    for x0, x1 in ((vx0, vx0 + 0.3), (vx1 - 0.3, vx1)):
        a.bx("Timber", (x0, YS, vz0), (x1, YF + 0.12, vz1), grain=(0, 0, 1))
    a.bx("Timber", (vx0, YS, vz1 - 0.3), (vx1, YF + 0.12, vz1), grain=(1, 0, 0))
    a.bx("WoodLight", (vx0 - 0.2, YS, vz0 - 0.25), (vx1 + 0.2, YF + 0.4, vz0), grain=(1, 0, 0))
    for x in (vx0 + (vx1 - vx0) / 3, vx0 + 2 * (vx1 - vx0) / 3):
        a.bx("Timber", (x - 0.1, YF - 0.05, vz0), (x + 0.1, YF + 0.12, vz1), grain=(0, 0, 1))
    a.bx("Timber", (vx0, YF - 0.05, vz1 - 0.95), (vx1, YF + 0.12, vz1 - 0.8), grain=(1, 0, 0))
    markers["Lights_2"] = (((vx0 + vx1) / 2, YS + 0.6, (vz0 + vz1) / 2), None)
    # porte vitree (le vantail est pose sur le plan de la facade)
    V.door(a, "F", YF, dc, dw, dh, z0=dz, leaf="Timber", frame="WoodLight")
    markers["Door"] = ((dc, YF + 2.0, 0.0), (0, 1, 0))
    # etage et pignon en planches, poteaux d'angle, ceinture
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.35, y - 0.35, GF), (x + 0.35, y + 0.35, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((YB - 0.18, YB + 0.1), (YF - 0.1, YF + 0.18)):
        a.bx("Timber", (-BX - 0.18, y0, GF - 0.22), (BX + 0.18, y1, GF + 0.25))
    for x0, x1 in ((-BX - 0.18, -BX + 0.1), (BX - 0.1, BX + 0.18)):
        a.bx("Timber", (x0, YB - 0.18, GF - 0.22), (x1, YF + 0.18, GF + 0.25), grain=(0, 1, 0))
    # enseigne (panneau vierge) sous l'egout du pignon
    sc = V.sign_board(a, (-0.5, YF + 0.14, 9.55), 9.0, 1.5)
    markers["Sign"] = (sc, (0, 1, 0))
    # toit a forte pente, pignon sur rue (faitage selon Y), rives sombres, glacons sur les egouts.
    # DEC-087 : tout ce qui est au-dessus du haut des murs (EAVE) est dans le groupe `Roof` (guirlande : `RoofGarland`),
    # cache par le code quand le module d'etage du kit village est pose sur le repere `StoreyBase`.
    cy = (YB + YF) / 2
    markers["StoreyBase"] = ((0.0, cy, EAVE), (0, 1, 0))
    a.group = "Roof"
    a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.5, snow=0.8, ridge_axis="Y", cx=0.0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    yfr = cy + (YF - YB) / 2 + OV
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    for s in (-1, 1):
        a.beam("Timber", (s * (BX + OV), yfr - 0.15, eave_z + 0.2), (0, yfr - 0.15, roof_z(0) + 0.2), 0.3, 0.6)
    for s in (-1, 1):
        V.icicles_y(a, cy - (YF - YB) / 2 - OV + 0.4, yfr - 0.4, s * (BX + OV - 0.25), eave_z + 0.15, 9, hmax=1.3, seed=s)
    # guirlande d'ampoules sous les rives (groupe Garland : le code l'allume a l'achat)
    a.group = "RoofGarland"
    for s in (-1, 1):
        for i in range(9):
            t = (i + 0.5) / 9
            x = s * (BX + OV - 0.6) * (1 - t)
            a.uvsphere("Light", 0.17, (x, yfr - 0.55, roof_z(x) - 0.35 - 0.25 * math.sin(math.pi * ((i * 3) % 9) / 9)),
                       seg=4, rings=3, smooth=False)
    # fenetre du pignon (chaude) et cheminee : dans le toit
    a.group = "Roof"
    V.window(a, "F", YF, 0.0, 13.0, 1.8, 2.2, frame="Timber")
    smoke = V.chimney(a, CHIM[0], CHIM[1], roof_z(CHIM[0]) - 1.0, 20.6)
    markers["Smoke_1"] = (smoke, None)
    a.group = None
    # fenetres laterales du rez
    for face, plane in (("R", BX), ("L", -BX)):
        V.window(a, face, plane, -1.5, 3.2, 2.4, 2.8, frame="WoodLight")
    # lanterne murale a droite de la porte
    bulb = V.wall_lantern(a, "F", YF, 7.55, 5.4)
    markers["Lights_1"] = (bulb, None)
    # neige au pied des murs
    for c, s in (((-BX - 0.3, -3.0, 0), (1.3, 4.0, 0.8)), ((BX + 0.3, 2.0, 0), (1.2, 3.5, 0.7)), ((3.0, YB - 0.3, 0), (4.5, 1.2, 0.9)),
                 ((-8.7, YF + 0.6, 0), (1.0, 0.9, 0.6))):
        V.drift(a, c, s)
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF + 0.1, EAVE))
    cols.add("Step", (dc - dw / 2 - 0.5, YF, 0), (dc + dw / 2 + 0.5, YF + 1.4, dz))
    return dict(cols=cols, markers=markers, expect=(24.0, 23.0, 20.0),
                groups_doc=["`MET_Village_Shop_Sign_WoodLight` : panneau vierge (9 × 1,5 studs) sous l'égout du pignon, face "
                            "vers −Z : enseigne « Boutique » et pictogramme (souvenirs, skis, fromage) en SurfaceGui `Face = Front`.",
                            "`MET_Village_Shop_RoofGarland_Light` : 18 ampoules sous les rives du pignon (le code l'allume à "
                            "l'achat ; pas de PointLight dessus ; le nom contient toujours `Garland`).",
                            "**Toit = groupe `Roof`** (DEC-087, niveaux du village) : pans, neige, pignon, rives, glaçons, fenêtre "
                            "du pignon, cheminée et guirlande (`RoofGarland`) ont « Roof » dans leur nom ; le code les cache quand "
                            "il pose le module d'étage `MET_KitV_Storey_W20` sur le repère `StoreyBase` (haut des murs, 11 "
                            "studs, milieu du corps 19 × 15 ; pivot du module 2 studs plus bas, `Village.LevelStoreyDrop`). Rien "
                            "d'autre ne contient « Roof ».",
                            "`_Glass` : fond de vitrine et vitres chaudes #FFB65C ; `Lights_2` (dans la vitrine) pour une "
                            "PointLight douce, `Lights_1` pour la lanterne de la porte.",
                            "`Door` : point au sol devant la porte, tourné vers la rue (PNJ qui entrent et sortent)."])


# --- vitrines (meme boite, meme pivot) ---------------------------------------------------------------------------
def awning(a, color):
    """Auvent a rayures au-dessus de la vitrine (bras de fer, lambrequin), neige dessus."""
    vx0, vx1, vz0, vz1 = VIT
    x0, x1 = vx0 - 0.4, vx1 + 0.4
    z0, z1, y1 = vz1 + 0.75, vz1 - 0.35, YF + 2.5
    n = 8
    w = (x1 - x0) / n
    for i in range(n):
        x = x0 + w * (i + 0.5)
        key = color if i % 2 == 0 else "FabricCream"
        a.beam(key, (x, YF + 0.05, z0), (x, y1, z1), w, 0.08)
        a.bx(key, (x - w / 2, y1 - 0.06, z1 - 0.6), (x + w / 2, y1 + 0.02, z1))
    for x in (x0 + 0.1, x1 - 0.1):
        a.beam("Iron", (x, YF, z1 - 0.9), (x, y1, z1 - 0.05), 0.1, 0.1)
        a.beam("Iron", (x, YF, z0 + 0.1), (x, y1 - 0.1, z1 + 0.05), 0.08, 0.08)
    a.beam("Snow", ((x0 + x1) / 2, YF + 0.2, z0 + 0.14), ((x0 + x1) / 2, y1 - 0.15, z1 + 0.12), x1 - x0 - 0.3, 0.16)


def shelves(a, x0, x1):
    for z in (3.75, 5.45):
        a.bx("WoodLight", (x0, YS + 0.08, z - 0.15), (x1, YS + 1.0, z), grain=(1, 0, 0))
    return (VIT[2], 3.75, 5.45)


def build_souvenirs(a):
    cols = V.Cols()
    vx0, vx1 = VIT[0] + 0.35, VIT[1] - 0.35
    levels = shelves(a, vx0, vx1)
    # niveau bas : boules a neige et ourson ; milieu : tasses et cartes ; haut : bonnets tricotes
    for i, x in enumerate((-6.4, -4.6, -0.2, 1.3)):
        a.cyl("WoodLight", 0.34, 0.25, (x, YS + 0.5, levels[0]), seg=8)
        a.ico("GlassDark", 0.36, (x, YS + 0.5, levels[0] + 0.55), sub=1)
    for x in (-2.8, -2.0):
        a.ico("Leather", 0.45, (x, YS + 0.5, levels[0] + 0.45), scale=(1, 0.8, 1.1), sub=1)
        a.ico("Leather", 0.3, (x, YS + 0.5, levels[0] + 1.15), sub=1)
    for i, x in enumerate((-6.8, -6.0, -5.2, -4.4)):
        a.cyl("White" if i % 2 else "Red", 0.25, 0.45, (x, YS + 0.5, levels[1]), seg=8)
    for i, x in enumerate((-3.0, -2.1, -1.2, -0.3, 0.6, 1.4)):
        key = ("White", "FabricCream", "PaintFir")[i % 3]
        a.bx(key, (x - 0.35, YS + 0.3, levels[1]), (x + 0.35, YS + 0.38, levels[1] + 1.0), rot=(R(-8), 0, 0))
    for i, x in enumerate((-6.2, -4.4, -2.6, -0.8, 1.0)):
        a.ico("Red" if i % 2 == 0 else "White", 0.5, (x, YS + 0.55, levels[2]), scale=(1, 1, 0.9), sub=1)
        a.ico("White", 0.18, (x, YS + 0.55, levels[2] + 0.5), sub=1)
    # presentoir de cartes postales et banc devant la vitrine
    px, py = -9.2, YF + 2.2
    for i in range(3):
        a.beam("Iron", (px, py, 0.1), (px + (0.7 if i == 0 else -0.35), py + (0 if i == 0 else (0.6 if i == 1 else -0.6)), 0.0), 0.08, 0.08)
    a.cyl("Iron", 0.08, 4.6, (px, py, 0.0), seg=6)
    for k, z in enumerate((1.6, 2.6, 3.6)):
        for j, (dx, dy) in enumerate(((0.32, 0), (-0.32, 0), (0, 0.32), (0, -0.32))):
            key = ("White", "FabricCream", "PisteBlue", "PaintFir")[(j + k) % 4]
            a.bx(key, (px + dx - 0.3, py + dy - 0.3, z), (px + dx + 0.3, py + dy + 0.3, z + 0.8))
    a.cone("Snow", 0.55, 0.3, (px, py, 4.6), seg=8)
    bx0, bx1, by = -6.4, -0.6, YF + 1.6
    a.bx("WoodLight", (bx0, by - 0.6, 1.8), (bx1, by + 0.6, 2.05), grain=(1, 0, 0))
    for x in (bx0 + 0.4, bx1 - 0.4):
        a.bx("WoodLight", (x - 0.2, by - 0.5, 0), (x + 0.2, by + 0.5, 1.8))
    a.bx("Snow", (bx0 + 0.2, by - 0.5, 2.05), (bx0 + 3.2, by + 0.5, 2.25), bevel=0.08, smooth=True)
    awning(a, "Fabric")
    V.anchor(a, *BOX)
    cols.add("Bench", (bx0, by - 0.6, 0), (bx1, by + 0.6, 2.05))
    cols.add("CardStand", (px - 0.65, py - 0.65, 0), (px + 0.65, py + 0.65, 4.6))
    return dict(cols=cols, markers={}, expect=(24.0, 23.0, 20.0),
                groups_doc=["Auvent rouge (`_Fabric`) à rayures crème, souvenirs en vitrine, présentoir de cartes et banc devant."])


def build_ski(a):
    cols = V.Cols()
    vx0, vx1 = VIT[0] + 0.35, VIT[1] - 0.35
    levels = shelves(a, -1.6, vx1)
    colors = ("Red", "PisteBlue", "White", "PisteGreen", "Red")
    for i, x in enumerate((-6.8, -5.7, -4.6, -3.5, -2.4)):
        for dx in (-0.2, 0.2):
            a.beam(colors[i], (x + dx, YS + 1.1, levels[0] + 0.05), (x + dx * 0.6, YS + 0.35, levels[0] + 4.6), 0.32, 0.08)
        a.bx("Iron", (x - 0.35, YS + 0.55, levels[0] + 1.6), (x + 0.35, YS + 0.95, levels[0] + 1.9))
    for x in (-1.0, 0.2, 1.3):
        a.bx("Rubber", (x - 0.35, YS + 0.3, levels[1]), (x + 0.35, YS + 1.0, levels[1] + 0.9), bevel=0.08)
    for i, x in enumerate((-1.0, 0.2, 1.3)):
        a.ico("White" if i != 1 else "Red", 0.48, (x, YS + 0.6, levels[2] + 0.05), scale=(1, 1.15, 0.85), sub=1)
    # ratelier devant la vitrine, 3 paires de skis et 2 paires de batons
    rx0, rx1, ry = -7.0, -1.6, YF + 2.6
    for x in (rx0, rx1):
        a.bx("WoodLight", (x - 0.18, ry - 0.18, 0), (x + 0.18, ry + 0.18, 2.8), grain=(0, 0, 1))
    a.bx("WoodLight", (rx0, ry - 0.15, 2.5), (rx1, ry + 0.15, 2.8), grain=(1, 0, 0))
    a.bx("WoodLight", (rx0, ry - 0.15, 0.6), (rx1, ry + 0.15, 0.85), grain=(1, 0, 0))
    a.bx("Snow", (rx0 - 0.1, ry - 0.2, 2.8), (rx1 + 0.1, ry + 0.2, 2.98), bevel=0.06, smooth=True)
    for i, x in enumerate((-6.3, -4.9, -3.5)):
        for dx in (-0.18, 0.18):
            a.beam(colors[(i + 1) % 5], (x + dx, ry - 1.0, 0.0), (x + dx, ry + 0.3, 4.8), 0.3, 0.08)
    for x in (-2.5, -2.2):
        a.beam("Iron", (x, ry - 0.7, 0.0), (x, ry + 0.25, 4.2), 0.07, 0.07)
    awning(a, "FabricBlue")
    V.anchor(a, *BOX)
    cols.add("SkiRack", (rx0 - 0.2, ry - 1.0, 0), (rx1 + 0.2, ry + 0.4, 2.98))
    return dict(cols=cols, markers={}, expect=(24.0, 23.0, 20.0),
                groups_doc=["Auvent bleu (`_FabricBlue`) à rayures crème, skis et casques en vitrine, râtelier garni devant."])


def build_cheese(a):
    cols = V.Cols()
    vx0, vx1 = VIT[0] + 0.35, VIT[1] - 0.35
    levels = shelves(a, vx0, vx1)
    for z in levels:
        for i, x in enumerate((-6.3, -4.9, -3.5, -2.1, -0.7, 0.8)):
            if (i + int(z)) % 3 == 2:
                a.cyl("FabricCream", 0.3, 0.7, (x, YS + 0.5, z), seg=8)          # bocaux
                a.cyl("Red", 0.32, 0.12, (x, YS + 0.5, z + 0.7), seg=8)
            else:
                a.cyl("Cream", 0.58, 0.42, (x, YS + 0.55, z), seg=10)            # meules
                if z == levels[0]:
                    a.cyl("Cream", 0.5, 0.38, (x, YS + 0.55, z + 0.42), seg=10)
    for x in (-6.0, -3.4, -0.8, 1.4):                                           # saucissons pendus
        a.cyl("Leather", 0.14, 0.9, (x, YS + 0.6, VIT[3] - 1.4), seg=6)
    # etal de marche devant la vitrine : tables, cagettes, meules
    tx0, tx1, ty = -7.2, -0.8, YF + 2.3
    a.bx("WoodLight", (tx0, ty - 0.9, 2.5), (tx1, ty + 0.9, 2.75), grain=(1, 0, 0))
    for x in (tx0 + 0.3, tx1 - 0.3):
        for y in (ty - 0.6, ty + 0.6):
            a.bx("Timber", (x - 0.15, y - 0.15, 0), (x + 0.15, y + 0.15, 2.5))
    for x in (tx0 + 1.0, tx0 + 3.2):
        a.bx("WoodLight", (x - 0.9, ty - 0.6, 2.75), (x + 0.9, ty + 0.6, 3.55), grain=(1, 0, 0))
        for dx in (-0.4, 0.4):
            a.cyl("Cream", 0.38, 0.3, (x + dx, ty, 3.55), seg=10)
    a.cyl("Cream", 0.7, 0.5, (tx1 - 1.2, ty, 2.75), seg=10)
    a.cyl("Cream", 0.6, 0.45, (tx1 - 1.2, ty, 3.25), seg=10)
    a.bx("Snow", (tx0 + 0.1, ty - 0.85, 2.75), (tx0 + 1.6, ty + 0.85, 2.86), bevel=0.04, smooth=True)
    awning(a, "FabricGreen")
    V.anchor(a, *BOX)
    cols.add("Stall", (tx0, ty - 0.9, 0), (tx1, ty + 0.9, 2.75))
    return dict(cols=cols, markers={}, expect=(24.0, 23.0, 20.0),
                groups_doc=["Auvent vert (`_FabricGreen`) à rayures crème, meules, bocaux et saucissons en vitrine, étal "
                            "de marché devant."])


def render(sc, built, mdir):
    for b in built:
        V.apply_preview_materials(root, b["objs"])
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    base = built[0]["objs"]
    # trois boutiques cote a cote (maison + une vitrine chacune), comme dans la rue
    dx = 27.0
    for k, b in enumerate(built[1:]):
        off = (k - 1) * dx
        for o in b["objs"]:
            o.location.x = off * V.U
        if k == 1:
            continue
        for o in base:
            c = o.copy()
            c.location.x = off * V.U
            extra.objects.link(c)
    V.person(extra, 13.0, 10.0)
    paths = V.render_views(root, sc, (-40, -10, 0), (40, 10, 23), [("street", (0.25, 1.0, 0.3), 45)],
                           os.path.join(mdir, "shop_tmp"), res=(1000, 700), zoom=1.75)
    paths += V.render_views(root, sc, (-13, -10, 0), (13, 10, 23), [("close", (0.65, 1.0, 0.35), 45)],
                            os.path.join(mdir, "shop_tmp"), res=(1000, 700), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "shop_sheet.png"))
    for b in built[1:]:
        for o in b["objs"]:
            o.location.x = 0.0
    return ["assets/models/village/shop_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Shop`, maison-boutique, vitrine, auvent, 3 variantes de "
           "vitrine, 24 × 20 studs, 4 000 triangles, 3 exemplaires) ; plaques 3 (souvenirs), 10 (sport) et 18 (fromages et "
           "douceurs). Inspiration : planches 46 et 77 ; aucun texte, aucune marque.", "",
           "**Variantes : faites, et peu coûteuses** — la maison est un seul modèle commun aux 3 boutiques, et chaque vitrine est "
           "un petit modèle à part posé au même CFrame (auvent de couleur, contenu de la vitrine, objet devant la porte). "
           "Les 3 boutiques partagent donc le maillage de la maison (mémoire) ; une boutique = maison + 1 vitrine."],
    sections=[("Pose par le code", [
        "- Les 4 modèles ont la **même boîte 24 × 23 × 20 studs** (repère `_Anchor` aux coins (−12 ; 0 ; 10) et (12 ; 23 ; −10)) "
        "et donc le **même pivot** après `FinishImport` : poser `MET_Village_Shop` et la vitrine voulue au même CFrame.",
        "- Plaque 3 → `ShopVitrine_Souvenirs` ; plaque 10 → `ShopVitrine_Ski` ; plaque 18 → `ShopVitrine_Cheese`.",
        "- Effet d'achat (≤ 10 s) : la maison sort de la neige, puis la vitrine apparaît, la guirlande `Garland` et "
        "`Lights_1`/`Lights_2` s'allument, l'enseigne `Sign` reçoit son texte.",
        "- Façade vers −Z ; `V_Shop_1` et `V_Shop_3` (cran 18) regardent +X, `V_Shop_2` (cran 6) regarde −X : la vitrine fait "
        "face à la Grand-Rue."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Vitrine ouverte (pas de vitre transparente devant les objets) : le fond lumineux suffit à lire « vitrine éclairée » "
            "et évite une pièce transparente.",
            "Pas d'intérieur : la porte est fermée (les PNJ « entrent » en disparaissant au repère `Door`)."])


SPECS = [dict(name="MET_Village_Shop", builder=build_shop, folder="Village", budget=2300, file="shop"),
         dict(name="MET_Village_ShopVitrine_Souvenirs", builder=build_souvenirs, folder="Village", budget=1700,
              file="shop_vitrine_souvenirs"),
         dict(name="MET_Village_ShopVitrine_Ski", builder=build_ski, folder="Village", budget=1700, file="shop_vitrine_ski"),
         dict(name="MET_Village_ShopVitrine_Cheese", builder=build_cheese, folder="Village", budget=1700,
              file="shop_vitrine_cheese")]

V.run_pipeline(root, "model_village_shop.py", "shop", "Maison-boutique du village et ses 3 vitrines (`MET_Village_Shop`, "
               "`MET_Village_ShopVitrine_*`)", SPECS, render_fn=render, do_render=DO_RENDER, fiche=FICHE,
               finish_title="boutiques du village")
