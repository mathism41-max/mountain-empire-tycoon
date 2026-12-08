# model_v1_altbar.py : bar d'altitude de la V1 en 2 etapes (docs/design/CONTENU_V1.md §3.3, lot V1-0, DEC-066).
# Proprietaire : art-blender-artist. Meme methode que l'auberge du village et l'ecole (village_kit, boite commune `_Anchor`,
# etapes qui s'empilent, tas du grand chalet DEJA importes poses aux reperes `Pile_*`). Aucun texte modelise : l'enseigne
# « Bar d'altitude » est posee par le jeu sur le panneau vierge `_Sign` (etape 2).
#   Etape 1 « Terrasse et comptoir » : terrasse en bois sur pilotis bas, garde-corps, comptoir exterieur, tonneaux,
#            2 tables a bancs avec parasols replies, piquets d'implantation du chalet (cordeau), tas de pierres et rondins.
#   Etape 2 « Chalet, poele, ouverture » : petit chalet a pignon (soubassement de pierre, madriers, toit enneige a 35°),
#            guichet de service eclaire sous auvent, conduit du poele (fumee), 2 braseros, marmite fumante et bols sur le
#            comptoir, guirlande, lanternes, skis plantes dans la neige ; reperes des 2 skieurs « avec un bol ».
# Usage : blender --background --factory-startup --python tools/blender/model_v1_altbar.py -- <racine> [--no-render]
# Repere COMMUN (studs, Blender) : origine = centre de l'emprise AltBar_A/B/C (32 x 24 studs), au sol ; facade vers +Y
#   Blender = -Z Roblox (cran 18 des emplacements : vers +X de la vallee, la gare amont du telesiege). La bande avant
#   (y de 4 a 12, x de -4 a 4) reste libre au sol : place de la plaque 8 x 8.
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

BOX = ((-16.0, -12.0, 0.0), (16.0, 12.0, 22.0))
DECK = 0.8
DX0, DX1, DY0, DY1 = -16.0, 16.0, -12.0, 4.0          # terrasse
CX0, CX1, CY0, CY1 = -14.3, 1.7, -11.0, -2.0          # chalet (etape 2) 16 x 9
BASE, EAVE, PITCH, OV = 2.0, 9.5, 35.0, 0.9
TANP = math.tan(R(PITCH))
CCX, CCY = (CX0 + CX1) / 2, (CY0 + CY1) / 2
COUNTER = (4.0, 13.0, -9.6, -8.0)                     # comptoir : x0, x1, y0, y1
TABLES = [(-8.5, 1.4), (7.5, -1.6)]
PILES = [((-11.0, -6.5), (0, 1, 0), "Piles_A"), ((-3.5, -7.0), (0, 1, 0), "Piles_B")]


def roof_z(x):
    return EAVE + TANP * ((CX1 - CX0) / 2 - abs(x - CCX))


def table(a, x, y, z, w=5.0):
    """Table de terrasse a deux bancs. Renvoie (pieds) pour les collisions."""
    a.bx("WoodLight", (x - w / 2, y - 1.1, z + 2.45), (x + w / 2, y + 1.1, z + 2.7), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.bx("Timber", (x + sx * (w / 2 - 0.6) - 0.15, y - 0.9, z), (x + sx * (w / 2 - 0.6) + 0.15, y + 0.9, z + 2.45))
        for sy in (-1, 1):
            a.bx("WoodLight", (x - w / 2, y + sy * 1.95 - 0.45, z + 1.45), (x + w / 2, y + sy * 1.95 + 0.45, z + 1.65),
                 grain=(1, 0, 0))
            a.bx("Timber", (x + sx * (w / 2 - 0.6) - 0.12, y + sy * 1.95 - 0.35, z), (x + sx * (w / 2 - 0.6) + 0.12,
                 y + sy * 1.95 + 0.35, z + 1.45))


def parasol_folded(a, x, y, z, h=7.0):
    """Parasol replie : mat de bois, toile rouge roulee en fuseau, sangle, lest de fer."""
    a.cyl("Iron", 0.55, 0.4, (x, y, z), seg=6)
    a.cyl("Timber", 0.12, h + 0.6, (x, y, z + 0.4), seg=6)
    a.cone("Fabric", 0.55, 3.4, (x, y, z + h - 2.6), seg=8, smooth=True)                 # fuseau (pointe en haut)
    a.cone("Fabric", 0.55, 0.9, (x, y, z + h - 2.6), rot=(R(180), 0, 0), seg=8, smooth=True)
    a.cyl("Iron", 0.36, 0.14, (x, y, z + h - 1.5), seg=8)
    a.cone("Snow", 0.3, 0.35, (x, y, z + h + 0.75), seg=6)


# ------------------------------------------------------------------------------------------------ etape 1
def build_bar1(a):
    cols, markers = V.Cols(), {}
    # terrasse : pilotis courts, ceinture, platelage, neige sur les bords
    for x in (-15.5, -8.0, 0.0, 8.0, 15.5):
        for y in (-11.5, -4.0, 3.5):
            a.bx("Timber", (x - 0.3, y - 0.3, 0), (x + 0.3, y + 0.3, 0.35))
    a.bx("Timber", (DX0, DY0, 0.0), (DX1, DY1, 0.35))
    a.bx("WoodLight", (DX0, DY0, 0.35), (DX1, DY1, DECK), grain=(1, 0, 0))
    for x0, x1, y0, y1 in ((DX0, DX1, DY1 - 0.1, DY1 + 0.15), (DX1 - 0.15, DX1 + 0.0, DY0, DY1)):
        a.bx("Timber", (x0, y0, 0.0), (x1, y1, DECK + 0.05))
    # marches (a droite de la plaque) et marche a gauche
    for x0, x1 in ((6.0, 13.0), (-14.0, -9.0)):
        a.bx("WoodLight", (x0, DY1, 0.0), (x1, DY1 + 1.0, DECK / 2), grain=(1, 0, 0))
    # garde-corps : cote droit, arriere, avant hors des marches et de la plaque
    rails = [((DX1 - 0.2, DY0 + 0.2), (DX1 - 0.2, DY1 - 0.2)), ((1.5, DY0 + 0.2), (DX1 - 0.2, DY0 + 0.2)),
             ((-4.8, DY1 - 0.2), (5.4, DY1 - 0.2)), ((13.6, DY1 - 0.2), (DX1 - 0.2, DY1 - 0.2))]
    for (x0, y0), (x1, y1) in rails:
        L = math.hypot(x1 - x0, y1 - y0)
        n = max(1, int(L / 3.2))
        for k in range(n + 1):
            t = k / n
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            a.bx("Timber", (px - 0.2, py - 0.2, DECK), (px + 0.2, py + 0.2, DECK + 3.2), grain=(0, 0, 1))
        a.beam("WoodLight", (x0, y0, DECK + 3.0), (x1, y1, DECK + 3.0), 0.3, 0.3)
        a.beam("WoodLight", (x0, y0, DECK + 1.5), (x1, y1, DECK + 1.5), 0.2, 0.2)
        a.beam("Snow", (x0, y0, DECK + 3.25), (x1, y1, DECK + 3.25), 0.34, 0.18)
    # comptoir exterieur (avant vers la terrasse), etagere, tonneaux, caisse
    x0, x1, y0, y1 = COUNTER
    a.bx("WoodDark", (x0, y0, DECK), (x1, y1, DECK + 3.3))
    a.bx("WoodLight", (x0 - 0.3, y0 - 0.2, DECK + 3.3), (x1 + 0.3, y1 + 0.45, DECK + 3.6), grain=(1, 0, 0))
    a.bx("Timber", (x0 - 0.1, y1, DECK), (x1 + 0.1, y1 + 0.2, DECK + 0.5), grain=(1, 0, 0))
    for xx in (x0 + 0.2, (x0 + x1) / 2, x1 - 0.2):
        a.bx("Timber", (xx - 0.18, y1, DECK), (xx + 0.18, y1 + 0.12, DECK + 3.3), grain=(0, 0, 1))
    for xx in (x0 + 0.3, x1 - 0.3):
        a.bx("Timber", (xx - 0.15, DY0 + 0.3, DECK), (xx + 0.15, DY0 + 0.6, DECK + 6.0), grain=(0, 0, 1))
    for z in (DECK + 3.6, DECK + 5.4):
        a.bx("WoodLight", (x0, DY0 + 0.25, z), (x1, DY0 + 1.3, z + 0.2), grain=(1, 0, 0))
    for k, xx in enumerate((x0 + 1.4, x0 + 3.0)):
        a.cyl("WoodLight", 0.75, 2.0, (xx, y0 - 1.6, DECK), seg=10)
        for z in (DECK + 0.35, DECK + 1.55):
            a.cyl("Iron", 0.79, 0.12, (xx, y0 - 1.6, z), seg=10)
    a.bx("WoodLight", (x1 - 2.4, y0 - 2.4, DECK), (x1 - 0.8, y0 - 0.8, DECK + 1.2), bevel=0.04)
    # 2 tables a bancs, parasols replies
    for (tx, ty) in TABLES:
        table(a, tx, ty, DECK)
        parasol_folded(a, tx, ty, DECK)
    # piquets d'implantation du chalet (cordeau), caches par les murs de l'etape 2
    stakes = [(CX0 + 0.6, CY0 + 0.6), (CX1 - 0.6, CY0 + 0.6), (CX1 - 0.6, CY1 - 0.6), (CX0 + 0.6, CY1 - 0.6)]
    for (sx, sy) in stakes:
        a.bx("WoodLight", (sx - 0.12, sy - 0.12, DECK), (sx + 0.12, sy + 0.12, DECK + 1.6))
        a.bx("Red", (sx - 0.14, sy - 0.14, DECK + 1.3), (sx + 0.14, sy + 0.14, DECK + 1.6))
    for i in range(4):
        p0, p1 = stakes[i], stakes[(i + 1) % 4]
        a.beam("White", (p0[0], p0[1], DECK + 1.1), (p1[0], p1[1], DECK + 1.1), 0.05, 0.05)
    # neige : congeres sur les bords de la terrasse et contre le comptoir
    for c, s in (((DX0 + 2.0, DY0 + 1.6, DECK), (1.8, 1.4, 0.5)), ((DX1 - 1.5, 0.0, DECK), (1.0, 2.5, 0.45)),
                 ((-14.0, 5.6, 0.0), (2.0, 1.4, 0.8)), ((14.4, 5.2, 0.0), (1.2, 1.1, 0.7))):
        V.drift(a, c, s, sub=1)
    # lanterne sur le comptoir
    markers["Lights_1"] = (V.lantern(a, (x1 - 0.8, y1 - 0.4, DECK + 3.6), s=0.8), None)
    for i, ((x, y), look, _) in enumerate(PILES, start=1):
        markers[f"Pile_{i}"] = ((x, y, DECK), look)
    markers["Counter"] = (((x0 + x1) / 2, y1 + 1.6, DECK), (0, -1, 0))
    V.anchor(a, *BOX)
    cols.add("Deck", (DX0, DY0, 0), (DX1, DY1, DECK))
    cols.add("StepR", (6.0, DY1, 0), (13.0, DY1 + 1.0, DECK / 2))
    cols.add("StepL", (-14.0, DY1, 0), (-9.0, DY1 + 1.0, DECK / 2))
    for i, ((x0r, y0r), (x1r, y1r)) in enumerate(rails, start=1):
        cols.add(f"Rail_{i}", (min(x0r, x1r) - 0.2, min(y0r, y1r) - 0.2, DECK), (max(x0r, x1r) + 0.2, max(y0r, y1r) + 0.2, DECK + 3.4))
    cols.add("Counter", (x0 - 0.3, y0 - 0.2, DECK), (x1 + 0.3, y1 + 0.45, DECK + 3.6))
    cols.add("Shelf", (x0, DY0 + 0.25, DECK), (x1, DY0 + 1.3, DECK + 6.0))
    for i, (tx, ty) in enumerate(TABLES, start=1):
        cols.add(f"Table_{i}", (tx - 2.5, ty - 1.1, DECK), (tx + 2.5, ty + 1.1, DECK + 2.7))
    return dict(cols=cols, markers=markers, expect=(32.0, 22.0, 24.0), attrs={"Stage": 1},
                groups_doc=["Terrasse en bois 32 × 16 studs sur pilotis bas (platelage à 0,8 stud), garde-corps enneigés "
                            "sur la droite, l'arrière et l'avant (sauf les deux marches et la place de la plaque, x de −4,8 "
                            "à 5,4 laissé à la rambarde basse derrière la plaque).",
                            "Comptoir extérieur en madriers (face à la terrasse), étagère, 2 tonneaux cerclés, caisse ; "
                            "lanterne `Lights_1` ; repère `Counter` (où se tient le serveur).",
                            "2 tables à bancs avec **parasols repliés** (toile rouge roulée).",
                            "**Chantier du chalet** : 4 piquets d'implantation à tête rouge et cordeau blanc sur la moitié "
                            "gauche de la terrasse (cachés par les murs de l'étape 2) ; `Pile_1` = `MET_SummitChalet_Piles_A` "
                            "(pierres), `Pile_2` = `MET_SummitChalet_Piles_B` (rondins), posés par le code **sur la terrasse** "
                            "(repère à 0,8 stud), retirés à l'étape 2 (le chalet prend leur place)."])


# ------------------------------------------------------------------------------------------------ etape 2
def build_bar2(a):
    cols, markers = V.Cols(), {}
    # chalet : soubassement de pierre, madriers, sabliere, toit a pignon vers la terrasse
    a.bx("Stone", (CX0 - 0.1, CY0 - 0.1, DECK), (CX1 + 0.1, CY1 + 0.1, BASE))
    a.bx("WoodDark", (CX0, CY0, BASE), (CX1, CY1, EAVE - 0.4))
    for x in (CX0, CX1):
        for y in (CY0, CY1):
            a.bx("Timber", (x - 0.35, y - 0.35, BASE), (x + 0.35, y + 0.35, EAVE - 0.4), grain=(0, 0, 1))
    for y0, y1 in ((CY0 - 0.15, CY0 + 0.1), (CY1 - 0.1, CY1 + 0.15)):
        a.bx("Timber", (CX0 - 0.15, y0, EAVE - 0.5), (CX1 + 0.15, y1, EAVE), grain=(1, 0, 0))
    for x0, x1 in ((CX0 - 0.15, CX0 + 0.1), (CX1 - 0.1, CX1 + 0.15)):
        a.bx("Timber", (x0, CY0 - 0.15, EAVE - 0.5), (x1, CY1 + 0.15, EAVE), grain=(0, 1, 0))
    a.gable_roof(CX1 - CX0, CY1 - CY0, EAVE, PITCH, overhang=OV, thick=0.5, snow=0.9, ridge_axis="Y", cx=CCX, cy=CCY,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - TANP * OV
    for yy in (CY1 + OV - 0.12, CY0 - OV + 0.12):
        for s in (-1, 1):
            a.beam("Timber", (CCX + s * ((CX1 - CX0) / 2 + OV), yy, eave_z + 0.25), (CCX, yy, roof_z(CCX) + 0.25), 0.25, 0.55)
    for s in (-1, 1):
        V.icicles_y(a, CY0 - OV + 0.4, CY1 + OV - 0.4, CCX + s * ((CX1 - CX0) / 2 + OV - 0.2), eave_z + 0.1, 7, hmax=1.1, seed=s)
    # guichet de service sur le pignon (vers la terrasse) : baie eclairee, tablette, auvent enneige, lanternes
    gx0, gx1, gz0, gz1 = CCX - 4.2, CCX + 4.2, BASE + 1.6, BASE + 5.0
    V.fbox(a, "Timber", "F", CY1, gx0 - 0.35, gx1 + 0.35, 0.0, 0.2, gz0 - 0.3, gz1 + 0.35)
    V.fbox(a, "Glass", "F", CY1, gx0, gx1, 0.2, 0.24, gz0, gz1)
    for xx in (gx0 + 2.8, gx0 + 5.6):
        V.fbox(a, "Timber", "F", CY1, xx - 0.1, xx + 0.1, 0.24, 0.32, gz0, gz1, grain="z")
    V.fbox(a, "WoodLight", "F", CY1, gx0 - 0.4, gx1 + 0.4, 0.0, 1.3, gz0 - 0.3, gz0)
    for xx in (gx0 + 0.3, gx1 - 0.3):
        a.beam("Timber", (xx, CY1 + 0.1, gz0 - 1.6), (xx, CY1 + 1.1, gz0 - 0.32), 0.22, 0.22)
    aw = (CY1 + 0.0, CY1 + 2.0, gz1 + 1.3, gz1 + 0.5)          # auvent : y mur, y avant, z mur, z avant
    ang = math.atan2(aw[2] - aw[3], aw[1] - aw[0])
    ln = (aw[1] - aw[0]) / math.cos(ang)
    ctr = Vector((CCX, (aw[0] + aw[1]) / 2, (aw[2] + aw[3]) / 2))
    nrm = Vector((0, math.sin(ang), math.cos(ang)))
    a.box("Roof", (gx1 - gx0 + 1.6, ln, 0.25), tuple(ctr + nrm * 0.12), rot=(-ang, 0, 0), bevel=0.02)
    a.box("Snow", (gx1 - gx0 + 1.5, ln - 0.05, 0.45), tuple(ctr + nrm * 0.45), rot=(-ang, 0, 0), bevel=0.1, smooth=True)
    V.icicles(a, gx0 - 0.6, gx1 + 0.6, aw[1] - 0.05, aw[3] - 0.1, 8, hmax=0.8, seed=4)
    for i, x in enumerate((gx0 - 1.4, gx1 + 1.4), start=2):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", CY1, x, gz0 + 1.2, s_=0.75), None)
    # pignon : enseigne vierge, fenetre ; porte cote comptoir (droite), fenetres gauche et arriere
    gy = CCY + (CY1 - CY0 - 0.02) / 2
    sc = V.sign_board(a, (CCX, gy + 0.22, EAVE + 1.55), 7.0, 1.6, t=0.22, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    V.window(a, "F", gy, CCX, EAVE + 2.9, 1.6, 1.6, frame="WoodLight", sill="WoodLight")
    V.door(a, "R", CX1, CCY - 0.5, 2.6, 6.4, z0=BASE, leaf="Timber", frame="Timber", step=True)
    V.window(a, "L", CX0, CCY, BASE + 2.0, 2.4, 3.0, frame="WoodLight", sill="Stone", shutters=(None, True))
    V.window(a, "B", CY0, CCX, BASE + 2.0, 2.4, 3.0, frame="WoodLight", sill="Stone", shutters=(None, True))
    # conduit du poele (fumee), sur le versant gauche
    fx, fy = CCX - 4.5, CCY - 1.5
    a.cyl("Iron", 0.35, 16.6 - roof_z(fx) + 1.0, (fx, fy, roof_z(fx) - 0.5), seg=8)
    a.cone("Iron", 0.7, 0.55, (fx, fy, 16.7), seg=8, smooth=False)
    a.cone("Snow", 0.55, 0.35, (fx, fy, 17.2), seg=8)
    markers["Smoke_1"] = ((fx, fy, 16.6), None)
    # marmite fumante et bols sur le comptoir de l'etape 1
    x0, x1, y0, y1 = COUNTER
    pc = (x0 + 1.6, (y0 + y1) / 2, DECK + 3.6)
    a.cyl("Iron", 0.85, 1.1, pc, seg=10, r2=0.95)
    a.cyl("Wine", 0.82, 0.05, (pc[0], pc[1], pc[2] + 0.95), seg=10)
    a.beam("Iron", (pc[0] - 0.9, pc[1], pc[2] + 1.1), (pc[0] + 0.9, pc[1], pc[2] + 1.1), 0.08, 0.08)
    markers["Steam_1"] = ((pc[0], pc[1], pc[2] + 1.2), None)
    for k in range(4):
        a.cyl("WoodLight", 0.42, 0.32, (x0 + 3.6 + k * 1.1, (y0 + y1) / 2 + 0.2, DECK + 3.6), seg=8, r2=0.3)
    # braseros sur la terrasse (feu = piece Fire_Light : le code y ajoute flammes et chaleur)
    fires = [(2.5, 1.8), (13.2, -3.6)]
    for i, (bx, by) in enumerate(fires, start=1):
        z = DECK
        for k in range(3):
            an = 2 * math.pi * k / 3
            a.beam("Iron", (bx + 0.95 * math.cos(an), by + 0.95 * math.sin(an), z), (bx + 0.6 * math.cos(an), by + 0.6 * math.sin(an), z + 2.2),
                   0.14, 0.14)
        a.cyl("Iron", 1.1, 0.7, (bx, by, z + 2.1), seg=10, r2=0.55, caps=True)
        for k in range(3):
            an = R(60 * k)
            a.beam("Bark", (bx - 0.7 * math.cos(an), by - 0.7 * math.sin(an), z + 2.85),
                   (bx + 0.7 * math.cos(an), by + 0.7 * math.sin(an), z + 2.85), 0.24, 0.24)
        g = a.group
        a.group = "Fire"
        a.cone("Light", 0.6, 1.3, (bx, by, z + 2.8), seg=6, star=0.35)
        a.group = g
        markers[f"Fire_{i}"] = ((bx, by, z + 3.2), None)
    # guirlande du coin du chalet au poteau d'angle avant droit (allumage d'un coup)
    a.bx("Timber", (DX1 - 0.6, DY1 - 0.6, DECK), (DX1 - 0.15, DY1 - 0.15, DECK + 8.2), grain=(0, 0, 1))
    V.garland(a, (CX1 + 0.2, CY1 + 0.2, EAVE - 0.6), (DX1 - 0.4, DY1 - 0.4, DECK + 7.8), 10, sag=1.2, wire=True)
    markers["Lights_4"] = (((CX1 + DX1) / 2, (CY1 + DY1) / 2, DECK + 7.0), None)
    # skis plantes dans la neige devant la terrasse (a droite de la plaque)
    for i, key in enumerate(("PisteBlue", "Yellow", "Red", "PisteBlue")):
        sx = 7.0 + i * 1.6
        for dx in (-0.18, 0.18):
            a.beam(key, (sx + dx, 6.6, -0.6), (sx + dx * 0.7, 6.9, 5.6), 0.3, 0.07)
        a.beam("Iron", (sx - 0.45, 7.3, -0.3), (sx - 0.6, 7.5, 4.2), 0.07, 0.07)
    a.bx("SnowShade", (6.0, 6.1, 0.0), (13.4, 7.6, 0.35), bevel=0.15, smooth=True)
    # reperes des 2 skieurs « avec un bol » (PNJ poses par le code), du serveur
    markers["Skier_1"] = ((4.6, 0.6, DECK), (-1, 0, 0))
    markers["Skier_2"] = ((11.0, -1.5, DECK), (0, -1, 0))
    V.anchor(a, *BOX)
    cols.add("Chalet", (CX0, CY0, DECK), (CX1, CY1, EAVE))
    cols.add("Roof", (CX0 - OV, CY0 - OV, EAVE), (CX1 + OV, CY1 + OV, roof_z(CCX) - 1.0))
    cols.add("ServiceShelf", (gx0 - 0.4, CY1, gz0 - 0.3), (gx1 + 0.4, CY1 + 1.3, gz0))
    cols.add("DoorStep", (CX1, CCY - 2.4, DECK), (CX1 + 1.4, CCY + 1.4, BASE))
    for i, (bx, by) in enumerate(fires, start=1):
        cols.add(f"Brazier_{i}", (bx - 1.1, by - 1.1, DECK), (bx + 1.1, by + 1.1, DECK + 2.8))
    cols.add("GarlandPost", (DX1 - 0.6, DY1 - 0.6, DECK), (DX1 - 0.15, DY1 - 0.15, DECK + 8.2))
    cols.add("Skis", (6.0, 6.1, 0), (13.4, 7.6, 5.6))
    return dict(cols=cols, markers=markers, expect=(32.0, 22.0, 24.0), attrs={"Stage": 2},
                groups_doc=["Petit chalet 16 × 9 studs sur la moitié gauche de la terrasse : soubassement de pierre, "
                            "madriers, toit à 35° enneigé à pignon vers la terrasse, rives, glaçons.",
                            "**Guichet de service** éclairé sur le pignon (baie à petits bois, tablette sur consoles, auvent "
                            "enneigé), lanternes `Lights_2`, `Lights_3` ; enseigne vierge `MET_AltBar_2_Sign_WoodLight` "
                            "(7 × 1,6 studs, repère `Sign`, SurfaceGui « Bar d'altitude ») sous la fenêtre du pignon ; porte "
                            "côté comptoir.",
                            "**Conduit du poêle** sur le versant gauche, repère `Smoke_1` (fumée posée par le code).",
                            "Sur le comptoir de l'étape 1 : marmite de vin chaud (`Steam_1`) et 4 bols. 2 **braseros** sur "
                            "la terrasse (bûches, flamme `MET_AltBar_2_Fire_Light`, repères `Fire_1`, `Fire_2` pour "
                            "flammes et chaleur).",
                            "Guirlande `MET_AltBar_2_Garland_Light` du coin du chalet au poteau avant droit, `Lights_4` ; "
                            "skis et bâtons plantés dans la neige devant la terrasse (signe distinctif vu de loin).",
                            "Repères `Skier_1`, `Skier_2` : les 2 skieurs « avec un bol » (PNJ posés par le code, budget D3)."])


# ------------------------------------------------------------------------------------------------ rendu
def import_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before]


def pose(objs, pos, look, z=0.0):
    rz = math.atan2(look[1], look[0]) - math.pi / 2
    for o in objs:
        o.matrix_world = (K.mat4((pos[0] * V.U, pos[1] * V.U, z * V.U), (0, 0, rz)) @ o.matrix_world)


def render(sc, built, mdir):
    s1, s2 = (b["objs"] for b in built)
    V.apply_preview_materials(root, s1 + s2)
    bdir = os.path.join(root, "assets", "models", "buildings")
    temp = []
    for (x, y), look, nm in PILES:
        objs = import_fbx(os.path.join(bdir, f"summit_chalet_{nm.lower()}.fbx"))
        pose(objs, (x, y), look, DECK)
        temp += objs
    V.apply_preview_materials(root, [o for o in temp if o.type == "MESH"])
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 0.0, 9.0)
    paths = []
    for tag, show2 in (("etape1", False), ("etape2", True)):
        for o in s2:
            o.hide_render = not show2
        for o in temp:
            o.hide_render = show2
        paths += V.render_views(root, sc, (-16, -12, 0), (16, 12, 17), [(tag, (0.5, 1.0, 0.55), 40)],
                                os.path.join(mdir, "altbar_tmp"), res=(820, 640), zoom=1.3)
    paths += V.render_views(root, sc, (-16, -12, 0), (16, 12, 17), [("vue55", (0.35, 0.6, 1.0), 40),
                                                                     ("arriere", (-0.8, -0.9, 0.5), 40)],
                            os.path.join(mdir, "altbar_tmp"), res=(820, 640), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "altbar_sheet.png"))
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)
    return ["assets/models/v1/altbar_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/CONTENU_V1.md` §3.3 (bar d'altitude, 2 plaques : « Terrasse et comptoir » : terrasse en "
           "bois, comptoir, parasols repliés ; « Chalet, poêle, ouverture » : chalet, fumée du poêle, braseros, 2 skieurs "
           "s'arrêtent avec un bol) et §4 (lot V1-0). Emplacements `AltBar_A` (−164 ; 345), `AltBar_B` (−164 ; 310), "
           "`AltBar_C` (−164 ; 275), cran 18, emprise **32 × 24 studs** (`Config/ValleyTemplate`), à 40-70 m de la gare "
           "amont du télésiège (terrasse à modeler). Aucun texte, aucune marque.", "",
           "Les deux étapes partagent la boîte `_Anchor` (32 × 22 × 24 studs) : même `FinishImport`, même pivot ; le chalet "
           "de l'étape 2 se pose sur la terrasse de l'étape 1 (platelage à 0,8 stud). La planche montre les deux états sous le "
           "même angle (étape 1 avec les tas du grand chalet aux repères), la vue de la caméra de construction et l'arrière ; "
           "silhouette rouge = avatar de 5 studs."],
    sections=[("Chantier entre les deux étapes : réutilisation, pas de nouveau modèle", [
        "- Tas `MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310), déjà importés, aux repères "
        "`Pile_1`, `Pile_2` de `MET_AltBar_1` (posés **sur la terrasse**, à 0,8 stud). Aucun échafaudage : le chalet est bas "
        "(sablière à 9,5 studs). **Aucun envoi Open Cloud de plus.**",
        "- Les piquets d'implantation font partie de l'étape 1 et disparaissent d'eux-mêmes dans les murs de l'étape 2."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Flammes, fumée et vapeur : repères seulement (`Fire_*`, `Smoke_1`, `Steam_1`), effets du code.",
            "Le sol des emplacements d'altitude est encore à modeler (CONTENU_V1 §3.3) : le modèle suppose un sol plat sous "
            "toute l'emprise (pilotis de 0,35 stud seulement)."])


V.run_pipeline(root, "model_v1_altbar.py", "altbar", "Bar d'altitude (`MET_AltBar_1`, `_2`)",
               [dict(name="MET_AltBar_1", builder=build_bar1, folder="AltBar", budget=3000, file="altbar_1"),
                dict(name="MET_AltBar_2", builder=build_bar2, folder="AltBar", budget=4500, file="altbar_2")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="bar d'altitude",
               category="v1", fiche_prefix="import-v1", finish_prefix="finish_v1")
