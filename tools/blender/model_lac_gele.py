# model_lac_gele.py : CHALET 3 « CHALET DU LAC GELE » (DEC-092), construit morceau par morceau comme le grand chalet.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_lac_gele.py -- <racine> [--no-render]
# Produit : assets/blender/chalet_lac/lac_gele.blend, assets/models/chalet_lac/<modele>.fbx (+ _parts.json),
#   lac_styles.json (contrat des styles), planches lac_etapes.png, lac_styles_ext.png, lac_styles_int.png, lac_sheet.png,
#   chalets_comparaison.png (les 3 chalets cote a cote) ; tools/blender/finish_lac_gele_studio.luau ;
#   docs/reports/import-lac-gele-<date>.md
#
# Liste validee (docs/design/sources/apres-chalet-achats-v3.html, DEC-092) : 6 morceaux
#   1 pilotis (chantier) · 2 murs de pierre et de bois · 3 toit et grande verriere · 4 ponton et patinoire (patineurs)
#   · 5 cabanes de peche sous la glace · 6 salon des 3 chalets (bonus d'ensemble, sentier rapide vers le lac)
# Styles exterieurs : « Pecheur » (1er, gratuit) · « Maison de verre » (grandes vitres, toit plat enneige, lumieres dans le
#   lac) · « Manoir du lac » (pierre claire, tourelles, ponton de bois sculpte). Styles interieurs : « Ponton » (1er) ·
#   « Salon panoramique » (canapes face au lac, cheminee suspendue) · « Grand salon des glaces » (lustre de cristal,
#   parquet clair, bleu glacier) : kits B et C + 3 pieces nouvelles (cheminee suspendue, lustre de cristal, filet et rames).
# Facade (+Y Blender = -Z Roblox, LookVector) = cote LAC (verriere, terrasse, ponton) ; arriere = rive (escalier, plaques).
import bpy, sys, os, math, json
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "chalet_lac"
SLUG = "lac_gele"
PFX = "MET_LakeChalet_"

KEYS = {
    "Pane": ("CFE3F0", "Glass", 0.05, 0.0, False, "vitrage clair (verriere, salon) : transparence 0,45 posee par la finition"),
    "Oxblood": ("7B3328", "Wood", 0.80, 0.0, True, "bois peint sang-de-boeuf : cabane de peche (reprise du kit n° 1)"),
    "PaintFir": ("3C6B4E", "Wood", 0.75, 0.0, False, "bois peint vert sapin : cabane de peche"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises (reprise du lot B)"),
    "Crystal": ("E4F1FA", "Glass", 0.05, 0.0, False, "pendeloques du lustre de cristal (transparence 0,3)"),
    "RugRed": ("7E2E28", "Fabric", 0.95, 0.0, False, "tapis rouge sombre (reprise du lot B)"),
    "Float": ("C8282E", "SmoothPlastic", 0.45, 0.0, False, "flotteurs rouges du filet de peche"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)

# =========================================================================================================
# PLAN (studs, repere Blender). Corps 56 x 34 sur pilotis : X [-28 ; 28], Y [-20 ; 14] ; terrasse Y [14 ; 20,5].
BOX_MIN, BOX_MAX = (-42.0, -32.0, 0.0), (42.0, 32.0, 60.0)
X0, X1, Y0, Y1 = -28.0, 28.0, -20.0, 14.0
YC = (Y0 + Y1) / 2
YD = 20.5               # bord de la terrasse cote lac
ZF = 6.4                # plancher (rez, terrasse)
Z1 = 16.4               # plancher de l'etage (bandeau 16,4 -> 17)
Z_ROOF = 27.0           # haut des murs
WT = 1.2
PITCH = 45.0
EXPECT = (BOX_MAX[0] - BOX_MIN[0], BOX_MAX[2] - BOX_MIN[2], BOX_MAX[1] - BOX_MIN[1])
BAY = (-10.0, 10.0)     # grande verriere (facade, sur les deux niveaux)
PLANE = {"F": Y1, "B": Y0, "L": X0, "R": X1}
SALON = (35.0, -8.0, 6.2)   # pavillon octogonal du salon des 3 chalets (centre x, y, rayon)
CHIM_Y = YC


def common(a, piece, title):
    V.anchor(a, BOX_MIN, BOX_MAX)
    return dict(expect=EXPECT, attrs={"ChaletId": "\"Lake\"", "Piece": piece}, title=title)


# Ouvertures (s0, s1, z0, z1) par cote et par niveau
W_GF = dict(B=[(s - 1.6, s + 1.6, 9.0, 13.6) for s in (-20, -8, 8, 20)], L=[(s - 1.6, s + 1.6, 9.0, 13.6) for s in (-12, 5)],
            R=[(s - 1.6, s + 1.6, 9.0, 13.6) for s in (-12, 5)])
DOORS_F = [(s - 1.8, s + 1.8, ZF, 14.0) for s in (-21.5, -15.0, 15.0, 21.5)]
DOOR_B = (-2.0, 2.0, ZF, 13.8)
W_UP = dict(F=[(s - 1.6, s + 1.6, 19.4, 23.6) for s in (-22, -15, 15, 22)],
            B=[(s - 1.6, s + 1.6, 19.4, 23.6) for s in (-20, -8, 8, 20)],
            L=[(s - 1.6, s + 1.6, 19.4, 23.6) for s in (-12, 5)], R=[(s - 1.6, s + 1.6, 19.4, 23.6) for s in (-12, 5)])


# =========================================================================================================
# 1. PILOTIS : semelles de pierre, poteaux en rondins, moises, poutres, plancher et terrasse, mur de rive, escalier
def b_stilts(a):
    info = common(a, 1, "pilotis")
    xs = [-26.0 + i * 52.0 / 7 for i in range(8)]
    ys = (-18.5, -9.5, -0.5, 8.5, 19.5)
    for y in ys:
        for x in xs:
            a.bx("Stone", (x - 0.9, y - 0.9, 0.0), (x + 0.9, y + 0.9, 0.7), bevel=0.06)
            C.log_seg(a, "WoodLight", (x, y, 0.7), (x, y, 5.2), 0.55, cap0=False)
        a.bx("Timber", (X0 - 0.6, y - 0.45, 4.4), (X1 + 0.6, y + 0.45, 5.2), grain=(1, 0, 0))
    for i, x in enumerate(xs):
        if i % 2 == 0:
            for y0_, y1_ in zip(ys[:-1], ys[1:]):
                a.beam("Timber", (x, y0_, 1.0), (x, y1_, 4.3), 0.3, 0.3)
    for x in xs:
        a.bx("Timber", (x - 0.4, Y0, 5.2), (x + 0.4, YD, 6.0), grain=(0, 1, 0))
    g = a.group
    a.group = "Floor"
    a.bx("WoodDark", (X0 + 0.2, Y0 + 0.2, 6.0), (X1 - 0.2, Y1 - 0.2, ZF), grain=(1, 0, 0))
    a.group = g
    for i in range(int((YD - Y1 + 0.2) / 0.8)):
        y0_ = Y1 - 0.2 + i * 0.8
        a.bx("WoodLight", (X0 - 0.6, y0_ + 0.03, 6.0), (X1 + 0.6, y0_ + 0.77, ZF), grain=(1, 0, 0))
    a.bx("Timber", (X0 - 0.8, YD - 0.1, 5.2), (X1 + 0.8, YD + 0.25, ZF + 0.05), grain=(1, 0, 0))
    # mur de rive en pierre sous l'arriere, escalier de bois vers la rive
    a.bx("Stone", (X0 - 0.4, Y0 - 1.2, 0.0), (X1 + 0.4, Y0 + 0.2, 5.2))
    a.bx("Concrete", (X0 - 0.5, Y0 - 1.3, 5.2), (X1 + 0.5, Y0 + 0.3, 5.45))
    n = 7
    for k in range(n):
        y1_ = Y0 - 1.2 - k * 0.92
        zt = ZF - (k + 1) * ZF / (n + 1)
        a.bx("WoodLight", (-4.0, y1_ - 0.92, zt - 0.3), (4.0, y1_, zt), grain=(1, 0, 0))
        a.bx("Snow", (-4.0, y1_ - 0.92, zt), (-2.8, y1_ - 0.3, zt + 0.15))
    for sx in (-1, 1):
        a.beam("Timber", (sx * 4.2, Y0 - 1.2, ZF - 0.2), (sx * 4.2, Y0 - 1.2 - n * 0.92, 0.2), 0.4, 0.9)
    for c, sz in (((X0 - 2.0, Y0 - 3.0, 0.0), (3.0, 4.0, 1.2)), ((X1 + 2.0, Y0 - 3.0, 0.0), (3.0, 4.0, 1.3)),
                  ((-14.0, Y0 - 2.6, 0.0), (5.0, 1.8, 1.0)), ((14.0, Y0 - 2.6, 0.0), (5.0, 1.8, 1.0))):
        V.drift(a, c, sz)
    cols = V.Cols()
    cols.add("Platform", (X0 - 0.6, Y0, 4.4), (X1 + 0.6, YD + 0.25, ZF))
    cols.add("ShoreWall", (X0 - 0.4, Y0 - 1.2, 0.0), (X1 + 0.4, Y0 + 0.2, 5.45))
    for k in range(n):
        y1_ = Y0 - 1.2 - k * 0.92
        cols.add(f"Step_{k + 1}", (-4.0, y1_ - 0.92, 0.0), (4.0, y1_, ZF - (k + 1) * ZF / (n + 1)))
    marks = {
        "Scaffold_1": ((-14.0, Y0 - 3.6, 0.0), (0, 1, 0)), "Scaffold_2": ((14.0, Y0 - 3.6, 0.0), (0, 1, 0)),
        "Scaffold_3": ((X0 - 2.4, -6.0, 0.0), (1, 0, 0)), "Scaffold_4": ((X1 + 2.4, 6.0, 0.0), (-1, 0, 0)),
        "Piles_1": ((-22.0, -27.5, 0.0), (0, 1, 0)), "Piles_2": ((22.0, -27.5, 0.0), (0, 1, 0)),
        "Plate_1": ((-9.0, -29.0, 0.0), (0, -1, 0)), "Plate_2": ((9.0, -29.0, 0.0), (0, -1, 0)),
        "TrailPost": ((-36.0, -24.0, 0.0), (0, -1, 0)), "Arrive": ((0.0, Y0 - 9.0, 0.0), (0, 1, 0)),
    }
    info.update(cols=cols, markers=marks, groups_doc=[
        "Plancher du rez à 6,4 studs sur 40 pilotis en rondins (semelles de pierre posées sur la glace), terrasse côté lac "
        "jusqu'à Y = 20,5 (repère Blender), mur de rive en pierre et escalier de 7 marches vers la rive (arrière).",
        "`Floor` : plancher du rez (bois sombre texturé), éclairci par le style intérieur « Grand salon des glaces ».",
        "Chantier : `Scaffold_1` à `_4` = `MET_SummitChalet_Scaffold_A`, `Piles_1` = `MET_Refuge_LogPile`, `Piles_2` = "
        "`MET_SummitChalet_Piles_A` (réemplois), retirés à l'achat du morceau 3. `Plate_1`, `Plate_2` : plaques côté rive."])
    return info


# =========================================================================================================
# 2. MURS DE PIERRE ET DE BOIS : rez en pierre (arriere et cotes), facade lac en bois a portes-fenetres, etage en
# planches, poteaux d'angle, ossature de la verriere, cheminee exterieure en pierre, garde-corps de la terrasse
def b_walls(a):
    info = common(a, 2, "murs de pierre et de bois")
    for side in ("B", "L", "R"):
        s0, s1 = (X0, X1) if side == "B" else (Y0 + WT, Y1 - WT)
        holes = [(h0, h1, z0, z1) for h0, h1, z0, z1 in W_GF.get(side, [])]
        if side == "B":
            holes.append(DOOR_B)
        C.holed_wall(a, "Stone", side, PLANE[side], s0, s1, ZF, Z1, WT, holes)
        for h in W_GF.get(side, []):
            C.open_frame(a, side, PLANE[side], WT, *h, kind="window", trim="Timber")
    C.open_frame(a, "B", Y0, WT, *DOOR_B, kind="door", trim="Timber")
    # facade lac, rez : planches horizontales, 4 portes-fenetres ; travee de la verriere laissee ouverte (morceau 3)
    holes = [d for d in DOORS_F] + [(BAY[0], BAY[1], ZF, Z1)]
    C.holed_wall(a, "WoodDark", "F", Y1, X0 + 0.7, X1 - 0.7, ZF, Z1, WT, holes)
    for d in DOORS_F:
        C.open_frame(a, "F", Y1, WT, *d, kind="window", trim="WoodLight")
    # bandeau d'etage et plancher de l'etage
    for side in "FBLR":
        s0, s1 = (X0 - 0.3, X1 + 0.3) if side in "FB" else (Y0, Y1)
        V.fbox(a, "Timber", side, PLANE[side], s0, s1, 0.3, -WT, Z1, Z1 + 0.6)
    a.bx("WoodDark", (X0 + WT, Y0 + WT, Z1 - 0.2), (-16.0, Y1 - WT, Z1 + 0.6), grain=(1, 0, 0))
    a.bx("WoodDark", (-16.0, -14.4, Z1 - 0.2), (X1 - WT, Y1 - WT, Z1 + 0.6), grain=(1, 0, 0))
    # etage : planches horizontales partout
    for side in "FBLR":
        s0, s1 = (X0 + 0.7, X1 - 0.7) if side in "FB" else (Y0 + WT, Y1 - WT)
        holes = list(W_UP.get(side, []))
        if side == "F":
            holes.append((BAY[0], BAY[1], Z1 + 0.6, Z_ROOF))
        C.holed_wall(a, "WoodDark", side, PLANE[side], s0, s1, Z1 + 0.6, Z_ROOF, WT, holes)
        for h in W_UP.get(side, []):
            C.open_frame(a, side, PLANE[side], WT, *h, kind="window")
            if side == "F":
                g = a.group
                a.group = "Shutters"
                s0_, s1_, z0_, z1_ = h
                w = s1_ - s0_
                for q0, q1 in ((s0_ - 0.4 - w / 2, s0_ - 0.4), (s1_ + 0.4, s1_ + 0.4 + w / 2)):
                    V.fbox(a, "Timber", "F", Y1, q0, q1, 0.02, 0.24, z0_ - 0.05, z1_ + 0.05, grain="z")
                a.group = g
    # poteaux d'angle et ossature de la verriere
    for x, y in ((X0, Y0), (X1, Y0), (X0, Y1), (X1, Y1)):
        a.bx("Timber", (x - 0.7, y - 0.7, ZF), (x + 0.7, y + 0.7, Z_ROOF + 0.4))
    for x in (BAY[0], -5.0, 0.0, 5.0, BAY[1]):
        a.bx("Timber", (x - 0.4, Y1 - 0.8, ZF), (x + 0.4, Y1 + 0.2, Z_ROOF + 0.4))
    a.bx("Timber", (BAY[0] - 0.4, Y1 - 0.8, Z_ROOF - 0.4), (BAY[1] + 0.4, Y1 + 0.2, Z_ROOF + 0.4), grain=(1, 0, 0))
    # sablieres hautes
    for y0_, y1_ in ((Y1 - WT, Y1), (Y0, Y0 + WT)):
        a.bx("Timber", (X0 - 0.6, y0_, Z_ROOF - 0.4), (X1 + 0.6, y1_, Z_ROOF + 0.4), grain=(1, 0, 0))
    # cheminee exterieure en pierre (pignon gauche), du sol de la rive au-dessus du faitage
    cx = X0 - 1.7
    a.bx("Stone", (cx - 1.9, CHIM_Y - 2.6, 0.0), (cx + 1.6, CHIM_Y + 2.6, 16.0))
    a.bx("Concrete", (cx - 2.0, CHIM_Y - 2.7, 16.0), (cx + 1.6, CHIM_Y + 2.7, 16.4))
    smoke = V.chimney(a, cx, CHIM_Y, 16.4, 47.6, w=2.8)
    # escalier interieur vers l'etage (le long du mur du fond, a gauche)
    n = 12
    rise = (Z1 + 0.6 - ZF) / n
    for i in range(n):
        x = X0 + WT + 1.0 + i * 0.95
        a.bx("WoodLight", (x, Y0 + WT + 0.1, ZF + i * rise), (x + 1.0, -14.6, ZF + (i + 1) * rise), grain=(0, 1, 0))
    # garde-corps de la terrasse (planches decoupees), ouvert devant les deux escaliers du morceau 4
    for xa, xb in ((X0 - 0.4, -27.0 + 0.0), (-23.0, 7.6), (14.4, X1 + 0.4)):
        if xb - xa > 1.5:
            C.carved_rail(a, (xa, YD - 0.3, ZF), (xb, YD - 0.3, ZF), ZF, h=1.05)
    for sx in (-1, 1):
        C.carved_rail(a, (sx * (X1 + 0.3), Y1 + 0.4, ZF), (sx * (X1 + 0.3), YD - 0.6, ZF), ZF, h=1.05)
    lights = {}
    for i, s in enumerate((-18.2, 18.2)):
        lights[f"Lights_{i + 1}"] = (V.wall_lantern(a, "F", Y1, s, 10.6), None)
    lights["Lights_3"] = (V.wall_lantern(a, "B", Y0, 3.4, 10.2), None)
    cols = V.Cols()
    cols.add("Wall_B_L", (X0, Y0, ZF), (DOOR_B[0] - 0.4, Y0 + WT, Z_ROOF))
    cols.add("Wall_B_R", (DOOR_B[1] + 0.4, Y0, ZF), (X1, Y0 + WT, Z_ROOF))
    cols.add("Wall_B_Top", (DOOR_B[0] - 0.4, Y0, DOOR_B[3]), (DOOR_B[1] + 0.4, Y0 + WT, Z_ROOF))
    cols.add("Wall_L", (X0, Y0, ZF), (X0 + WT, Y1, Z_ROOF))
    cols.add("Wall_R", (X1 - WT, Y0, ZF), (X1, Y1, Z_ROOF))
    cols.add("Wall_F_L", (X0, Y1 - WT, ZF), (-23.5, Y1, Z_ROOF))
    cols.add("Wall_F_ML", (-19.5, Y1 - WT, ZF), (-17.0, Y1, Z_ROOF))
    cols.add("Wall_F_MR", (17.0, Y1 - WT, ZF), (19.5, Y1, Z_ROOF))
    cols.add("Wall_F_R", (23.5, Y1 - WT, ZF), (X1, Y1, Z_ROOF))
    # trumeaux pleins entre les portes-fenetres centrales et la travee de la verriere (corrige le 2026-12-09 : l'ancienne
    # Part « Wall_F_C » de 26 x 0,01 stud ne bloquait rien ; la travee reste ouverte jusqu'au morceau 3, Part `Verriere`)
    cols.add("Wall_F_CL", (-13.0, Y1 - WT, ZF), (BAY[0], Y1, Z1))
    cols.add("Wall_F_CR", (BAY[1], Y1 - WT, ZF), (13.0, Y1, Z1))
    cols.add("Wall_F_Up", (X0, Y1 - WT, Z1), (X1, Y1, Z_ROOF))
    cols.add("Floor_Up_A", (X0 + WT, Y0 + WT, Z1 - 0.2), (-16.0, Y1 - WT, Z1 + 0.6))
    cols.add("Floor_Up_B", (-16.0, -14.4, Z1 - 0.2), (X1 - WT, Y1 - WT, Z1 + 0.6))
    cols.add("Chimney", (cx - 1.9, CHIM_Y - 2.6, 0.0), (cx + 1.6, CHIM_Y + 2.6, 47.6))
    L = math.hypot(12 * 0.95, Z1 + 0.6 - ZF)
    ang = math.atan2(Z1 + 0.6 - ZF, 12 * 0.95)
    cols.add_c("Stairs", (X0 + WT + 1.0 + 6 * 0.95, (Y0 + WT - 14.6) / 2, (ZF + Z1) / 2), (L, 4.0, 1.0), roty=-ang)
    cols.add("Rail_F", (X0 - 0.4, YD - 0.6, ZF), (X1 + 0.4, YD, ZF + 3.4))
    marks = dict(lights)
    marks.update({"Smoke_1": (smoke, (0, 0, 1)), "Door_Shore": ((0.0, Y0 - 1.0, ZF), (0, -1, 0)),
                  "Door_Lake": ((0.0, Y1 + 2.0, ZF), (0, 1, 0)), "Inside": ((0.0, 0.0, ZF), (0, 1, 0))})
    info.update(cols=cols, markers=marks, groups_doc=[
        "Rez : pierre (rustic_stone_wall_02) à l'arrière et sur les côtés, bois côté lac (4 portes-fenêtres vitrées) ; étage en "
        "planches de bois sombre ; travée centrale (20 × 19,6) laissée en ossature : la grande verrière du morceau 3 la ferme.",
        "La cheminée de pierre du pignon gauche est dans ce morceau (elle reste avec le style « Maison de verre », qui "
        "cache le morceau 3). `Shutters` : volets de l'étage côté lac (clé `Timber`).",
        "Note : le garde-corps de la terrasse laisse 2 passages (X ≈ −25 et X ≈ 11 en Roblox) pour les escaliers du morceau 4 ; "
        "la collision `Rail_F` est continue tant que le morceau 4 n'est pas acheté (le code peut la remplacer ensuite)."])
    return info


# =========================================================================================================
# 3. TOIT ET GRANDE VERRIERE
def b_roof(a):
    info = common(a, 3, "toit et grande verrière")
    half = (Y1 - Y0) / 2
    rf = C.gable_roof(a, "X", X0, X1, YC, half, Z_ROOF + 0.4, PITCH, ov_e=2.4, ov_g=2.6, th=0.7, snow=0.9, seed=11)
    for side, plane in (("L", X0), ("R", X1)):
        C.plank_gable(a, side, plane, YC, half, Z_ROOF + 0.4, PITCH, t=0.5)
        for s_ in (-7.5, 1.5):
            V.window(a, side, plane, s_, 29.6, 2.4, 3.4, frame="WoodLight", sill="Timber")
    C.log_seg(a, "WoodLight", (X0 - 2.9, YC, rf["ridge"] - 0.55), (X1 + 2.9, YC, rf["ridge"] - 0.55), 0.55)
    for s in (-1, 1):
        y = YC + s * 8.5
        C.log_seg(a, "WoodLight", (X0 - 2.7, y, rf["z_under"](y) - 0.5), (X1 + 2.7, y, rf["z_under"](y) - 0.5), 0.45)
    # verriere : pignon vitre sur la travee centrale, toit en croupe avancee, meneaux de bois
    hb = (BAY[1] - BAY[0]) / 2 + 0.6
    zw = Z_ROOF + 0.4
    vr = C.gable_roof(a, "Y", 3.4, Y1 + 0.2, 0.0, hb, zw, PITCH, ov_e=1.5, ov_g=1.8, th=0.6, snow=0.8, seed=12)
    a.group = "Verriere"
    a.bx("Pane", (BAY[0], Y1 - 0.5, ZF), (BAY[1], Y1 - 0.4, zw), grain=(1, 0, 0))
    b = a.bm("Pane")
    tp = math.tan(R(PITCH))
    prof = [(BAY[0], zw), (BAY[1], zw), (0.0, zw + (BAY[1] - BAY[0]) / 2 * tp - 0.2)]
    v0 = [b.verts.new((x, Y1 - 0.5, z)) for x, z in prof]
    v1 = [b.verts.new((x, Y1 - 0.4, z)) for x, z in prof]
    b.faces.new(v0)
    b.faces.new(list(reversed(v1)))
    for i in range(3):
        j = (i + 1) % 3
        b.faces.new((v0[i], v0[j], v1[j], v1[i]))
    a.group = None
    for z in (11.4, 21.4):
        a.bx("Timber", (BAY[0], Y1 - 0.65, z - 0.15), (BAY[1], Y1 - 0.25, z + 0.15), grain=(1, 0, 0))
    for x in (-7.5, -2.5, 2.5, 7.5):
        a.bx("Timber", (x - 0.1, Y1 - 0.6, ZF), (x + 0.1, Y1 - 0.3, zw), grain=(0, 0, 1))
    for x in (-5.0, 0.0, 5.0):
        zt = zw + (hb - 0.6 - abs(x)) * tp - 0.3
        a.bx("Timber", (x - 0.4, Y1 - 0.8, zw), (x + 0.4, Y1 + 0.2, zt), grain=(0, 0, 1))
    for sx in (-1, 1):
        p0 = Vector((sx * (BAY[1] + 0.2), Y1 - 0.3, zw))
        p1 = Vector((0.0, Y1 - 0.3, zw + hb * tp - 0.4))
        a.beam("Timber", tuple(p0), tuple(p1), 0.7, 0.8)
    cols = V.Cols()
    sl = (half + 2.4) / math.cos(R(PITCH))
    for s in (-1, 1):
        cy = YC + s * (half + 2.4) / 2
        cz = (rf["ridge"] + rf["eave"]) / 2 + 0.6
        cols.add_c("Roof_" + ("F" if s > 0 else "B"), (0.0, cy, cz), (X1 - X0 + 5.2, sl, 1.2), rotx=-s * R(PITCH))
    cols.add("Verriere", (BAY[0], Y1 - 0.6, ZF), (BAY[1], Y1 - 0.3, zw))
    marks = {"RoofTop": ((0.0, YC, rf["top"]), (0, 1, 0)), "Verriere": ((0.0, Y1 - 0.4, 16.0), (0, 1, 0))}
    info.update(cols=cols, markers=marks, transp={"Pane": 0.45}, groups_doc=[
        "`Verriere_Pane` : grande verrière (20 studs de large, du plancher du rez au sommet du pignon, vitrage clair, transparence 0,45 posée par la finition) : on voit "
        "le salon de l'intérieur choisi depuis le lac, et le lac depuis le salon.",
        "Ce morceau est **caché en entier** par le style « Maison de verre » (attribut `HidePieces` de son habillage), qui "
        "pose son propre toit plat."])
    return info


# =========================================================================================================
# 4. PONTON ET PATINOIRE : 2 escaliers vers la glace, jetee sur pieux, kiosque a chocolat et location de patins,
# patinoire ovale deneigee a bandes de bois, lampadaires, bancs
def ellipse(cx, cy, ax, by, n):
    return [(cx + ax * math.cos(2 * math.pi * i / n), cy + by * math.sin(2 * math.pi * i / n)) for i in range(n)]


def stairs_down(a, x0, x1, y0, n=7, zt=ZF, zb=0.6):
    rise = (zt - zb) / (n + 1)
    for k in range(n):
        ya = y0 + k * 0.95
        z = zt - (k + 1) * rise
        a.bx("WoodLight", (x0, ya, z - 0.3), (x1, ya + 0.95, z), grain=(1, 0, 0))
    for x in (x0 - 0.2, x1 + 0.2):
        a.beam("Timber", (x, y0, zt - 0.2), (x, y0 + n * 0.95, zb), 0.4, 0.9)
    return y0 + n * 0.95


def b_pontoon(a):
    info = common(a, 4, "ponton et patinoire")
    # jetee centrale vers le lac (x 8 -> 14)
    ye = stairs_down(a, 8.0, 14.0, YD, zb=1.2)
    for i in range(int((31.6 - ye) / 0.8)):
        y = ye + i * 0.8
        a.bx("WoodLight", (6.0 if y > 26.0 else 8.0, y + 0.03, 0.9), (20.0 if y > 26.0 else 14.0, y + 0.77, 1.2),
             grain=(1, 0, 0))
    for x, y in ((8.3, 26.0), (13.7, 26.0), (6.3, 31.2), (19.7, 31.2), (13.0, 31.2), (19.7, 26.3)):
        C.log_seg(a, "WoodLight", (x, y, 0.0), (x, y, 1.6), 0.4)
        a.cone("Snow", 0.45, 0.3, (x, y, 1.6), seg=8)
    # kiosque : chocolat chaud et location de patins (comptoir, auvent, etageres de patins)
    kx0, kx1, ky0, ky1 = 14.6, 19.6, 26.6, 30.6
    for x, y in ((kx0, ky0), (kx1, ky0), (kx0, ky1), (kx1, ky1)):
        a.bx("Timber", (x - 0.25, y - 0.25, 1.2), (x + 0.25, y + 0.25, 7.6))
    a.bx("WoodDark", (kx0, ky1 - 0.3, 1.2), (kx1, ky1, 7.6), grain=(1, 0, 0))
    a.bx("WoodDark", (kx1 - 0.3, ky0, 1.2), (kx1, ky1, 7.6), grain=(0, 1, 0))
    a.bx("WoodDark", (kx0, ky0, 1.2), (kx0 + 0.3, ky1, 4.4), grain=(0, 1, 0))
    a.bx("WoodLight", (kx0 - 0.4, ky0, 4.4), (kx0 + 0.6, ky1, 4.75), grain=(0, 1, 0))
    for i in range(3):
        a.cyl("Cream", 0.22, 0.4, (kx0 + 0.1, ky0 + 1.0 + i * 0.9, 4.75), seg=8)
    a.bx("WoodLight", (kx1 - 1.3, ky0 + 0.4, 3.6), (kx1 - 0.3, ky1 - 0.4, 3.85), grain=(0, 1, 0))
    for i in range(4):
        y = ky0 + 0.9 + i * 0.75
        a.bx("Iron", (kx1 - 1.1, y - 0.12, 3.85), (kx1 - 0.4, y + 0.12, 4.35))
    C.quad_slab(a, "Fabric", [(kx0 - 1.4, ky0 - 0.4, 7.0), (kx0 - 1.4, ky1 + 0.4, 7.0), (kx1 + 0.4, ky1 + 0.4, 8.2),
                              (kx1 + 0.4, ky0 - 0.4, 8.2)], 0.2)
    C.quad_slab(a, "Snow", [(kx0 - 1.3, ky0 - 0.3, 7.3), (kx0 - 1.3, ky1 + 0.3, 7.3), (kx1 + 0.3, ky1 + 0.3, 8.5),
                            (kx1 + 0.3, ky0 - 0.3, 8.5)], 0.35, bevel=0.1, smooth=True)
    sign = V.sign_board(a, (kx0 + 2.5, ky0 - 0.2, 6.2), 3.6, 1.0, t=0.2, snow=False, face="-Y")
    # bancs du ponton
    for y in (27.5, 30.0):
        a.bx("WoodLight", (6.6, y - 0.5, 2.6), (12.4, y + 0.5, 2.9), grain=(1, 0, 0))
        for x in (7.2, 11.8):
            a.bx("Timber", (x - 0.2, y - 0.4, 1.2), (x + 0.2, y + 0.4, 2.6))
    # escalier gauche vers la patinoire
    ye2 = stairs_down(a, -27.0, -23.0, YD, zb=0.4)
    # patinoire ovale : glace deneigee, bandes de bois a couvertine, 2 lampadaires
    cxr, cyr, ax, by = -23.0, 26.4, 15.5, 5.0
    pts = ellipse(cxr, cyr, ax, by, 32)
    b = a.bm("Ice")
    vs = [b.verts.new((x, y, 0.06)) for x, y in pts]
    b.faces.new(vs)
    vb = [b.verts.new((x, y, 0.0)) for x, y in pts]
    b.faces.new(list(reversed(vb)))
    for i in range(32):
        j = (i + 1) % 32
        b.faces.new((vb[i], vb[j], vs[j], vs[i]))
    pe = ellipse(cxr, cyr, ax + 0.35, by + 0.35, 32)
    for i in range(32):
        p, q = Vector((*pe[i], 0)), Vector((*pe[(i + 1) % 32], 0))
        mid = (p + q) / 2
        if abs(mid.x - (-25.0)) < 2.6 and mid.y < cyr:
            continue                                   # entree au pied de l'escalier
        d = q - p
        ang = math.atan2(d.y, d.x)
        a.box("WoodLight", (d.length + 0.05, 0.3, 1.3), (mid.x, mid.y, 0.65), rot=(0, 0, ang), grain=(math.cos(ang), math.sin(ang), 0))
        a.box("Snow", (d.length + 0.05, 0.42, 0.14), (mid.x, mid.y, 1.37), rot=(0, 0, ang))
    for sx in (-1, 1):
        x = cxr + sx * (ax + 1.8)
        a.cyl("Iron", 0.35, 0.5, (x, cyr, 0.0), seg=8)
        a.cyl("Iron", 0.14, 8.0, (x, cyr, 0.5), seg=6)
        V.lantern(a, (x, cyr, 8.4), s=1.0)
    for x in (-33.0, -15.0):
        a.bx("WoodLight", (x - 2.5, 20.9, 1.3), (x + 2.5, 21.6, 1.6), grain=(1, 0, 0))
        for xx in (x - 2.0, x + 2.0):
            a.bx("Timber", (xx - 0.2, 20.95, 0.0), (xx + 0.2, 21.55, 1.3))
    cols = V.Cols()
    for k in range(7):
        ya = YD + k * 0.95
        z = ZF - (k + 1) * (ZF - 1.2) / 8
        cols.add(f"StairJ_{k + 1}", (8.0, ya, 0.0), (14.0, ya + 0.95, z))
        z2 = ZF - (k + 1) * (ZF - 0.4) / 8
        cols.add(f"StairR_{k + 1}", (-27.0, ya, 0.0), (-23.0, ya + 0.95, z2))
    cols.add("Jetty", (8.0, ye, 0.0), (14.0, 26.0, 1.2))
    cols.add("JettyEnd", (6.0, 26.0, 0.0), (20.0, 31.6, 1.2))
    cols.add("Kiosk_Back", (kx0, ky1 - 0.3, 1.2), (kx1, ky1, 7.6))
    cols.add("Kiosk_Side", (kx1 - 0.3, ky0, 1.2), (kx1, ky1, 7.6))
    cols.add("Kiosk_Counter", (kx0 - 0.4, ky0, 1.2), (kx0 + 0.6, ky1, 4.75))
    marks = {"Barista": ((kx0 + 2.4, ky0 + 2.0, 1.2), (-1, 0, 0)), "Counter": ((kx0 - 1.6, ky0 + 2.0, 1.2), (1, 0, 0)),
             "SkateRental": ((kx1 - 2.0, ky0 + 2.0, 1.2), (0, -1, 0)), "Rink": ((cxr, cyr, 0.06), (0, 1, 0)),
             "RinkEntry": ((-25.0, cyr - by + 1.0, 0.06), (0, 1, 0)), "Sign": ((kx0 + 2.5, ky0 - 0.4, 6.2), (0, -1, 0)),
             "Skater_1": ((cxr - 7.0, cyr, 0.06), (0, 1, 0)), "Skater_2": ((cxr + 6.0, cyr + 1.0, 0.06), (0, -1, 0)),
             "Skater_3": ((cxr, cyr - 3.0, 0.06), (1, 0, 0)), "Seat_1": ((-33.0, 21.25, 1.6), (0, 1, 0)),
             "Seat_2": ((-15.0, 21.25, 1.6), (0, 1, 0))}
    info.update(cols=cols, markers=marks, groups_doc=[
        "Jetée sur pieux (dessus à 1,2) au bout d'un escalier de 7 marches ; kiosque à chocolat chaud et location de patins "
        "(auvent `Fabric` rouge ; enseigne VIERGE `Sign_WoodLight`, face au ponton).",
        "Patinoire ovale de 31 × 10 : glace déneigée `Ice` (plus lisse que la glace du lac, Terrain), bandes de bois à "
        "couvertine de neige, 2 lampadaires, 2 bancs. Repères `Skater_1` à `_3` (patineurs), `RinkEntry`, `Seat_1`, `Seat_2`."])
    return info


# =========================================================================================================
# 5. CABANES DE PECHE SOUS LA GLACE
def fishing_hut(a, x, y, key, rot=0.0, seed=0):
    """Cabane de peche peinte (4 x 5), patins, porte vers -Y local tournee de rot, trou dans la glace, tabouret, canne."""
    ca, sa = math.cos(rot), math.sin(rot)

    def P(u, v, z=0.0):
        return (x + u * ca - v * sa, y + u * sa + v * ca, z)
    for u in (-1.6, 1.6):
        a.box("Timber", (0.35, 5.6, 0.35), P(u, 0, 0.17), rot=(0, 0, rot))
    a.box(key, (4.0, 5.0, 4.2), P(0, 0, 0.35 + 2.1), rot=(0, 0, rot))
    for u in (-2.0, 2.0):
        for v in (-2.5, 2.5):
            a.box("WoodLight", (0.3, 0.3, 4.3), P(u, v, 2.5), rot=(0, 0, rot))
    tp = math.tan(R(30))
    # toit : deux pans simples (faitage le long de v)
    for s in (-1, 1):
        q = [Vector(P(0, -2.9, 5.85)), Vector(P(0, 2.9, 5.85)), Vector(P(s * 2.45, 2.9, 5.85 - 2.45 * tp)),
             Vector(P(s * 2.45, -2.9, 5.85 - 2.45 * tp))]
        C.quad_slab(a, "Timber", q, 0.2)
        C.quad_slab(a, "Snow", [p + Vector((0, 0, 0.22)) for p in q], 0.4, bevel=0.1, smooth=True)
    for s in (-1, 1):
        b = a.bm(key)
        v = s * 2.5
        tri = [b.verts.new(P(-2.0, v, 4.55)), b.verts.new(P(2.0, v, 4.55)), b.verts.new(P(0, v, 4.55 + 2.0 * tp + 0.05))]
        b.faces.new(tri)
    a.box("Timber", (1.6, 0.12, 3.2), P(0, -2.56, 1.95), rot=(0, 0, rot))
    a.box("Iron", (0.15, 0.1, 0.4), P(0.55, -2.65, 2.0), rot=(0, 0, rot))
    a.box("Glass", (1.0, 0.1, 0.8), P(2.03, 0.8, 3.3), rot=(0, 0, rot + R(90)))
    a.cyl("Iron", 0.22, 2.0, P(1.2, 1.6, 4.9), seg=6)
    a.cone("Iron", 0.4, 0.3, P(1.2, 1.6, 6.9), seg=6)
    hole = P(0.6, -4.6, 0.0)
    a.cyl("Rubber", 0.75, 0.04, hole, seg=10)
    a.cone("SnowShade", 1.25, 0.3, hole, seg=10, rtop=0.8)
    a.cyl("WoodLight", 0.35, 0.12, P(-0.9, -4.3, 1.2), seg=8)
    for k in range(3):
        ang = k * 2 * math.pi / 3
        a.beam("Timber", P(-0.9 + 0.3 * math.cos(ang), -4.3 + 0.3 * math.sin(ang), 1.2),
               P(-0.9 + 0.45 * math.cos(ang), -4.3 + 0.45 * math.sin(ang), 0.0), 0.08, 0.08)
    a.beam("Timber", P(-0.5, -4.0, 0.3), P(0.6, -4.6, 2.2), 0.07, 0.07)
    a.beam("Iron", P(0.6, -4.6, 2.2), P(0.6, -4.6, 0.05), 0.03, 0.03)
    return dict(smoke=P(1.2, 1.6, 7.3), seat=P(-0.9, -4.3, 1.3), hole=hole, door=P(0, -3.4, 0.35))


def b_huts(a):
    info = common(a, 5, "cabanes de pêche")
    huts = (((25.0, 24.0), "Oxblood", R(-10)), ((33.5, 27.0), "PaintFir", R(8)), ((38.0, 18.5), "PaintBlue", R(-25)))
    marks = {}
    cols = V.Cols()
    for i, ((x, y), key, rot) in enumerate(huts):
        r = fishing_hut(a, x, y, key, rot, seed=i)
        marks[f"Smoke_{i + 1}"] = (r["smoke"], (0, 0, 1))
        marks[f"Fisher_{i + 1}"] = (r["seat"], (0, -1, 0))
        marks[f"Hole_{i + 1}"] = (r["hole"], None)
        marks[f"HutDoor_{i + 1}"] = (r["door"], (0, -1, 0))
        cols.add_c(f"Hut_{i + 1}", (x, y, 2.4), (4.0, 5.0, 4.8), rotz=rot)
    a.bx("WoodLight", (28.0, 20.0, 0.0), (32.0, 21.2, 1.4), grain=(1, 0, 0))            # caisse de materiel
    a.bx("Snow", (28.05, 20.05, 1.4), (31.95, 21.15, 1.55))
    V.sign_board(a, (30.0, 21.4, 3.2), 3.0, 1.0, t=0.2, snow=True)
    for sx in (-1, 1):
        a.cyl("Timber", 0.16, 3.9, (30.0 + sx * 1.6, 21.4, 0.0), seg=6)
    cols.add("Crate", (28.0, 20.0, 0.0), (32.0, 21.2, 1.4))
    marks["Sign"] = ((30.0, 21.55, 3.2), (0, 1, 0))
    info.update(cols=cols, markers=marks, groups_doc=[
        "3 cabanes peintes (sang-de-bœuf, vert sapin, bleu des moniteurs) sur patins, poêle à tuyau (`Smoke_1` à `_3`), trou "
        "dans la glace (`Hole_*`), tabouret et canne (`Fisher_*`), caisse de matériel et panneau VIERGE de l'activité."])
    return info


# =========================================================================================================
# 6. SALON DES 3 CHALETS : pavillon octogonal vitre sur pilotis, passerelle couverte, 3 bannieres VIERGES
def b_salon(a):
    info = common(a, 6, "salon des 3 chalets")
    cx, cy, r = SALON
    n = 8
    pts = [(cx + r * math.cos(2 * math.pi * (i + 0.5) / n), cy + r * math.sin(2 * math.pi * (i + 0.5) / n)) for i in range(n)]
    for x, y in pts:
        a.bx("Stone", (x - 0.8, y - 0.8, 0.0), (x + 0.8, y + 0.8, 0.7))
        C.log_seg(a, "WoodLight", (x, y, 0.7), (x, y, 5.4), 0.5, cap0=False)
    b = a.bm("WoodDark")
    top = [b.verts.new((x, y, ZF)) for x, y in pts]
    bot = [b.verts.new((x, y, 5.4)) for x, y in pts]
    b.faces.new(top)
    b.faces.new(list(reversed(bot)))
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((bot[i], bot[j], top[j], top[i]))
    a.tag("WoodDark", top + bot, Vector((1, 0, 0)))
    zt = 16.4
    for i in range(n):
        p, q = Vector((*pts[i], 0)), Vector((*pts[(i + 1) % n], 0))
        a.bx("Timber", (p.x - 0.35, p.y - 0.35, ZF), (p.x + 0.35, p.y + 0.35, zt + 0.4))
        d = q - p
        ang = math.atan2(d.y, d.x)
        mid = (p + q) / 2
        if i == 3:                                        # face vers la passerelle (cote chalet, -X)
            continue
        a.box("WoodDark", (d.length - 0.6, 0.4, 1.4), (mid.x, mid.y, ZF + 0.7), rot=(0, 0, ang), grain=(math.cos(ang), math.sin(ang), 0))
        a.group = "Salon"
        a.box("Pane", (d.length - 0.6, 0.1, zt - ZF - 1.4), (mid.x, mid.y, (ZF + 1.4 + zt) / 2), rot=(0, 0, ang))
        a.group = None
        a.box("Timber", (d.length - 0.6, 0.3, 0.25), (mid.x, mid.y, ZF + 9.0), rot=(0, 0, ang))
    a.cyl("Timber", r + 0.55, 0.7, (cx, cy, zt), seg=n, base=True, smooth=False, rot=(0, 0, math.pi / n))
    a.cone("Roof", r + 1.2, 6.8, (cx, cy, zt + 0.7), seg=n, smooth=False, twist=math.pi / n)
    a.cone("Snow", r + 1.0, 6.2, (cx, cy, zt + 1.15), seg=n, smooth=False, twist=math.pi / n)
    a.cyl("Timber", 1.4, 0.4, (cx, cy, zt + 6.9), seg=8)
    a.group = "Lantern"
    a.cyl("Light", 1.0, 1.6, (cx, cy, zt + 7.3), seg=8)
    a.group = None
    a.cone("Roof", 1.5, 1.4, (cx, cy, zt + 8.9), seg=8)
    a.cyl("Brass", 0.12, 1.6, (cx, cy, zt + 10.2), seg=6)
    a.uvsphere("Brass", 0.35, (cx, cy, zt + 11.9), seg=8, rings=5)
    # passerelle couverte vers le pignon droit du chalet
    bx0, bx1 = X1, cx - r * math.cos(math.pi / n) + 0.2
    for y in (cy - 2.6, cy + 2.6):
        a.bx("Timber", (bx0, y - 0.3, 5.4), (bx1, y + 0.3, 6.0), grain=(1, 0, 0))
        a.bx("Timber", (bx1 - 0.6, y - 0.3, ZF), (bx1, y + 0.3, 13.4))
    a.bx("WoodLight", (bx0, cy - 2.8, 6.0), (bx1, cy + 2.8, ZF), grain=(0, 1, 0))
    C.quad_slab(a, "WoodLight", [(bx0, cy - 3.6, 13.8), (bx1 + 0.4, cy - 3.6, 13.8), (bx1 + 0.4, cy + 3.6, 13.8),
                                 (bx0, cy + 3.6, 13.8)], 0.4, grain=(1, 0, 0))
    C.quad_slab(a, "Snow", [(bx0, cy - 3.5, 14.2), (bx1 + 0.3, cy - 3.5, 14.2), (bx1 + 0.3, cy + 3.5, 14.2),
                            (bx0, cy + 3.5, 14.2)], 0.6, bevel=0.15, smooth=True)
    # interieur : table ronde, 3 bannieres VIERGES (une par chalet) sur les faces du fond
    a.cyl("WoodDark", 2.4, 0.3, (cx, cy, ZF + 2.8), seg=12)
    a.cyl("Timber", 0.4, 2.8, (cx, cy, ZF), seg=8)
    a.cyl("RugRed", 3.6, 0.06, (cx, cy, ZF), seg=16)
    a.group = "Sign"
    marks = {}
    for k, i in enumerate((7, 0, 1)):
        p, q = Vector((*pts[i], 0)), Vector((*pts[(i + 1) % n], 0))
        mid = (p + q) / 2
        d = q - p
        ang = math.atan2(d.y, d.x)
        inward = Vector((cx, cy, 0)) - mid
        inward.normalize()
        c = mid + inward * 0.6
        a.box("WoodLight", (2.2, 0.15, 3.6), (c.x, c.y, ZF + 6.4), rot=(0, 0, ang))
        marks[f"Banner_{k + 1}"] = ((c.x + inward.x * 0.1, c.y + inward.y * 0.1, ZF + 6.4), (inward.x, inward.y, 0))
    a.group = None
    cols = V.Cols()
    cols.add_c("SalonFloor", (cx, cy, (5.4 + ZF) / 2), (2 * r, 2 * r, ZF - 5.4))
    cols.add("Bridge", (bx0, cy - 2.8, 5.4), (bx1, cy + 2.8, ZF))
    cols.add("Table", (cx - 2.4, cy - 2.4, ZF), (cx + 2.4, cy + 2.4, ZF + 3.1))
    for i in range(n):
        if i == 3:
            continue
        p, q = Vector((*pts[i], 0)), Vector((*pts[(i + 1) % n], 0))
        mid = (p + q) / 2
        d = q - p
        cols.add_c(f"Glass_{i + 1}", (mid.x, mid.y, (ZF + zt) / 2), (d.length, 0.5, zt - ZF), rotz=math.atan2(d.y, d.x))
    marks.update({"SalonCenter": ((cx, cy, ZF), (0, 1, 0)), "Lantern": ((cx, cy, zt + 8.1), None),
                  "TrailPost_Lake": ((38.0, -22.0, 0.0), (0, -1, 0))})
    info.update(cols=cols, markers=marks, transp={"Pane": 0.45}, groups_doc=[
        "Pavillon octogonal vitré (rayon 6,2) relié au pignon droit par une passerelle couverte ; toit en pointe d'ardoise "
        "enneigé, lanterne `Lantern_Light` (s'allume quand les 3 chalets sont finis), épi de laiton.",
        "`Sign_WoodLight` : 3 bannières VIERGES (repères `Banner_1` à `_3`, une par chalet : emblème posé par le jeu).",
        "`TrailPost_Lake` : 3e copie de `MET_Chalet_TrailPost` (le sentier rapide relie aussi le lac)."])
    return info


# =========================================================================================================
# HABILLAGES DE STYLE
def b_style_glass(a):
    info = common(a, 0, "style maison de verre")
    info["attrs"] = {"ChaletId": "\"Lake\"", "Style": "\"GlassHouse\"", "HidePieces": f"\"{PFX}03_Roof\""}
    zr = Z_ROOF + 0.4
    # toit plat : dalle, sous-face de bois clair, rive d'acier, neige epaisse arrondie, glacons
    a.bx("WoodLight", (X0 - 2.6, Y0 - 2.4, zr), (X1 + 2.6, Y1 + 3.6, zr + 0.8), grain=(1, 0, 0))
    for p, q in (((X0 - 2.8, Y1 + 3.4), (X1 + 2.8, Y1 + 3.8)), ((X0 - 2.8, Y0 - 2.6), (X1 + 2.8, Y0 - 2.2)),
                 ((X0 - 2.8, Y0 - 2.6), (X0 - 2.4, Y1 + 3.8)), ((X1 + 2.4, Y0 - 2.6), (X1 + 2.8, Y1 + 3.8))):
        a.bx("Steel", (p[0], p[1], zr - 0.2), (q[0], q[1], zr + 1.3))
    a.bx("Snow", (X0 - 2.4, Y0 - 2.2, zr + 0.8), (X1 + 2.4, Y1 + 3.4, zr + 2.0), bevel=0.4, smooth=True)
    V.icicles(a, X0 - 2.0, X1 + 2.0, Y1 + 3.75, zr - 0.2, 22, hmax=1.4, seed=3)
    # grandes vitres : verriere sur 2 niveaux (meneaux d'acier fins) + mur-rideau de l'etage cote lac et sur les cotes
    a.group = "Verriere"
    a.bx("Pane", (BAY[0], Y1 - 0.5, ZF), (BAY[1], Y1 - 0.4, zr), grain=(1, 0, 0))
    a.group = None
    for x in (BAY[0], -6.0, -2.0, 2.0, 6.0, BAY[1]):
        a.bx("Steel", (x - 0.12, Y1 - 0.6, ZF), (x + 0.12, Y1 - 0.2, zr))
    a.bx("Steel", (BAY[0], Y1 - 0.6, Z1 + 0.1), (BAY[1], Y1 - 0.2, Z1 + 0.5))
    a.group = "Curtain"
    for s0, s1 in ((X0 + 0.8, BAY[0] - 0.5), (BAY[1] + 0.5, X1 - 0.8)):
        a.bx("Pane", (s0, Y1, Z1 + 0.8), (s1, Y1 + 0.12, zr - 0.2))
        k = int((s1 - s0) / 3.0)
        for i in range(k + 1):
            x = s0 + i * (s1 - s0) / k
            a.bx("Steel", (x - 0.1, Y1 + 0.1, Z1 + 0.8), (x + 0.1, Y1 + 0.28, zr - 0.2))
        a.group = "Curtain"
    a.group = None
    for sx in (-1, 1):
        xp = sx * X1
        a.group = "Curtain"
        a.bx("Pane", (xp - (0.0 if sx > 0 else 0.12), Y0 + 1.0, Z1 + 0.8) if sx < 0 else (xp, Y0 + 1.0, Z1 + 0.8),
             (xp + (0.12 if sx > 0 else 0.0), Y1 - 1.0, zr - 0.2))
        a.group = None
        for i in range(9):
            y = Y0 + 1.0 + i * (Y1 - Y0 - 2.0) / 8
            a.bx("Steel", (xp + sx * 0.1 - 0.1, y - 0.1, Z1 + 0.8), (xp + sx * 0.1 + 0.1, y + 0.1, zr - 0.2))
    # lumieres dans le lac : bande lumineuse sous la terrasse et galets lumineux poses sur la glace
    a.group = "LakeLights"
    a.bx("Light", (X0 - 0.6, YD + 0.2, 5.0), (X1 + 0.6, YD + 0.35, 5.25))
    lights = {}
    k = 0
    for row, (y, xs) in enumerate(((23.5, (-6.0, 0.0, 6.0, 20.0, 26.0)), (27.5, (-4.0, 3.0, 22.0, 28.0)),
                                   (31.0, (-1.0, 4.0, 24.5)))):
        for x in xs:
            a.cyl("Light", 0.55, 0.08, (x, y, 0.0), seg=10)
            k += 1
            lights[f"LakeLight_{k}"] = ((x, y, 0.1), None)
    a.group = None
    cols = V.Cols()
    cols.add("FlatRoof", (X0 - 2.6, Y0 - 2.4, zr), (X1 + 2.6, Y1 + 3.6, zr + 2.0))
    cols.add("Verriere", (BAY[0], Y1 - 0.6, ZF), (BAY[1], Y1 - 0.2, zr))
    info.update(cols=cols, markers=lights, transp={"Pane": 0.45}, groups_doc=[
        f"Habillage du style « Maison de verre » : **cache le morceau 3** (attribut `HidePieces` = `{PFX}03_Roof`) et pose un "
        "toit plat enneigé (rive d'acier, glaçons), la verrière sur 2 niveaux à meneaux d'acier fins, un mur-rideau vitré "
        "(`Curtain_Pane`, transparence 0,45) à l'étage côté lac et sur les côtés.",
        "`LakeLights_Light` : bande lumineuse sous la terrasse et 12 galets lumineux posés sur la glace (repères "
        "`LakeLight_*` pour une lueur du code) : les « lumières dans le lac »."])
    return info


def turret(a, x, y, r=3.4, z0=0.0, z1=33.0):
    a.cyl("Stone", r, z1 - z0, (x, y, z0), seg=14)
    a.cyl("Concrete", r + 0.35, 0.6, (x, y, z1), seg=14)
    a.cone("Roof", r + 0.9, 11.0, (x, y, z1 + 0.6), seg=14, smooth=False)
    a.cone("Snow", r + 0.3, 6.0, (x, y, z1 + 1.0), seg=14, rtop=1.2, smooth=True)
    a.cyl("Brass", 0.12, 2.4, (x, y, z1 + 11.4), seg=6)
    a.uvsphere("Brass", 0.35, (x, y, z1 + 13.0), seg=8, rings=5)
    for z in (11.0, 21.0):
        for ang in (R(60), R(120)):
            dx, dy = math.cos(ang), math.sin(ang)
            c = (x + dx * (r + 0.02), y + dy * (r + 0.02), z)
            a.box("Glass", (1.5, 0.14, 2.8), c, rot=(0, 0, ang + math.pi / 2))
            a.box("Concrete", (2.2, 0.5, 0.35), (c[0] + dx * 0.1, c[1] + dy * 0.1, z - 1.55), rot=(0, 0, ang + math.pi / 2))
            a.box("Concrete", (2.0, 0.4, 0.35), (c[0] + dx * 0.05, c[1] + dy * 0.05, z + 1.6), rot=(0, 0, ang + math.pi / 2))


def b_style_manor(a):
    info = common(a, 0, "style manoir du lac")
    info["attrs"] = {"ChaletId": "\"Lake\"", "Style": "\"Manor\""}
    for sx in (-1, 1):
        turret(a, sx * (X1 + 1.2), Y1 + 1.6)
    # ponton de bois sculpte : garde-corps decoupes le long de la jetee et du bout du ponton, lanternes sur poteaux
    ye = YD + 7 * 0.95
    C.carved_rail(a, (8.2, ye, 1.2), (8.2, 26.0, 1.2), 1.2, h=0.95)
    C.carved_rail(a, (13.8, ye, 1.2), (13.8, 26.0, 1.2), 1.2, h=0.95)
    C.carved_rail(a, (6.2, 26.2, 1.2), (6.2, 31.4, 1.2), 1.2, h=0.95)
    C.carved_rail(a, (6.2, 31.4, 1.2), (14.2, 31.4, 1.2), 1.2, h=0.95)
    lights = {}
    for i, (x, y) in enumerate(((6.2, 31.4), (8.2, ye), (13.8, ye))):
        a.bx("Timber", (x - 0.3, y - 0.3, 1.2), (x + 0.3, y + 0.3, 6.4))
        lights[f"Lights_{i + 1}"] = (V.lantern(a, (x, y, 6.4), s=0.9), None)
    for sx in (-1, 1):                                   # volutes sculptees sous les debords (consoles)
        for x in (-20.0, -12.0, 12.0, 20.0):
            a.prism("WoodLight", [(-0.4, 0.0), (0.4, 0.0), (0.4, 1.6), (1.6, 2.6), (1.6, 3.1), (-0.4, 3.1)], 0.5,
                    (x, Y1 + 0.25, Z_ROOF - 3.0), rot=(0, 0, R(90)))
    cols = V.Cols()
    for sx in (-1, 1):
        cols.add_c("Turret_" + ("L" if sx < 0 else "R"), (sx * (X1 + 1.2), Y1 + 1.6, 16.5), (6.8, 6.8, 33.0))
    cols.add("Rail_JL", (7.9, ye, 1.2), (8.5, 26.0, 4.4))
    cols.add("Rail_JR", (13.5, ye, 1.2), (14.1, 26.0, 4.4))
    cols.add("Rail_End", (5.9, 31.1, 1.2), (14.5, 31.7, 4.4))
    info.update(cols=cols, markers=lights, groups_doc=[
        "Habillage du style « Manoir du lac » : 2 tourelles rondes de pierre (Ø 6,8, toits en poivrière d'ardoise à épi de "
        "laiton) aux angles côté lac, ponton à garde-corps de planches découpées et 3 lanternes, consoles sculptées sous le "
        "débord de toit ; avec la palette « Manor » (pierre claire, bois miel)."])
    return info


# =========================================================================================================
# PIECES INTERIEURES NOUVELLES (kit interieur, memes conventions que les lots B et C : pivot au centre au sol)
def b_fireplace_hanging(a):
    """Cheminee suspendue (style « Salon panoramique ») : foyer en coupelle de fonte, hotte conique, conduit au plafond,
    sole ronde de pierre. Pivot au sol ; repere Mount a 10 (plafond du rez)."""
    a.cyl("Stone", 2.6, 0.35, (0, 0, 0), seg=16)
    a.cyl("Iron", 0.12, 1.2, (0, 0, 0.35), seg=6)
    a.uvsphere("Iron", 1.5, (0, 0, 2.6), scale=(1, 1, 0.75), seg=14, rings=7)
    a.group = "Fire"
    a.cyl("Fire", 1.05, 0.3, (0, 0, 2.55), seg=12)
    for k in range(3):
        ang = k * 2 * math.pi / 3
        a.cone("Fire", 0.35, 1.2, (0.4 * math.cos(ang), 0.4 * math.sin(ang), 2.8), seg=6)
    a.group = None
    a.cyl("Iron", 1.9, 0.1, (0, 0, 3.4), seg=14, r2=1.9)
    a.cone("Iron", 2.0, 2.8, (0, 0, 3.9), seg=14, rtop=0.45, smooth=True)
    a.cyl("Iron", 0.45, 3.3, (0, 0, 6.7), seg=10)
    for k in range(3):
        ang = k * 2 * math.pi / 3 + 0.5
        a.beam("Iron", (1.75 * math.cos(ang), 1.75 * math.sin(ang), 3.45), (1.3 * math.cos(ang), 1.3 * math.sin(ang), 2.8), 0.08, 0.08)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Hearth", (-1.6, -1.6, 0.0), (1.6, 1.6, 3.4))
    return dict(cols=cols, markers={"Fire": ((0, 0, 2.9), None), "Mount": ((0, 0, 10.0), (0, 1, 0))}, groups_doc=[
        "Pièce du kit intérieur (`MET_KitIn_*`) : se pose au sol, conduit jusqu'à 10 studs (plafond du rez du lac)."])


def b_chandelier_crystal(a):
    """Lustre de cristal (style « Grand salon des glaces ») : 2 couronnes de laiton, 12 bougies, 30 pendeloques.
    Pivot au BAS (comme le lustre du lot B) ; repere Mount au plafond (4,6 au-dessus)."""
    for rr, z, n in ((2.3, 0.9, 16), (1.4, 2.0, 12)):
        pts = [Vector((rr * math.cos(2 * math.pi * i / n), rr * math.sin(2 * math.pi * i / n), z)) for i in range(n)]
        for i in range(n):
            a.beam("Brass", tuple(pts[i]), tuple(pts[(i + 1) % n]), 0.14, 0.14)
    a.cyl("Brass", 0.25, 3.6, (0, 0, 0.3), seg=8)
    a.uvsphere("Crystal", 0.5, (0, 0, 0.25), seg=10, rings=6)
    for k in range(6):
        ang = k * math.pi / 3
        a.beam("Brass", (0, 0, 1.4), (2.3 * math.cos(ang), 2.3 * math.sin(ang), 0.9), 0.1, 0.1)
        a.beam("Brass", (0, 0, 3.4), (1.4 * math.cos(ang), 1.4 * math.sin(ang), 2.0), 0.08, 0.08)
    for i in range(12):
        ang = 2 * math.pi * i / 12
        x, y = 2.3 * math.cos(ang), 2.3 * math.sin(ang)
        a.cyl("Cream", 0.1, 0.55, (x, y, 1.0), seg=6)
        a.box("Light", (0.14, 0.14, 0.24), (x, y, 1.7), rot=(0, 0, R(45)))
    for rr, z, n, h in ((2.3, 0.75, 16, 0.75), (1.4, 1.85, 10, 0.6), (0.8, 0.2, 6, 0.5)):
        for i in range(n):
            ang = 2 * math.pi * (i + 0.5) / n
            c = (rr * math.cos(ang), rr * math.sin(ang), z - h / 2)
            a.cone("Crystal", 0.16, h / 2, (c[0], c[1], c[2]), seg=4, smooth=False)
            a.cone("Crystal", 0.16, h / 2, (c[0], c[1], c[2]), rot=(R(180), 0, 0), seg=4, smooth=False)
    a.cyl("Iron", 0.05, 1.0, (0, 0, 3.9), seg=4)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Mount": ((0, 0, 4.9), (0, 1, 0)), "Light": ((0, 0, 1.4), None)},
                transp={"Crystal": 0.3}, groups_doc=[
        "Pièce du kit intérieur : pivot au bas, accroche au repère `Mount` (plafond) ; pendeloques `Crystal` (Glass, "
        "transparence 0,3), bougies `Light` (Neon), aucune PointLight."])


def b_oars_net(a):
    """Filet de peche et rames croisees (style « Ponton ») : decor mural, dos a -Y Blender (+Z Roblox)."""
    for i in range(7):
        x = -3.0 + i
        a.beam("Rope", (x, 0.1, 0.6), (x + 0.6 * math.sin(i), 0.1, 4.4), 0.06, 0.06)
    for k in range(5):
        z = 0.8 + k * 0.85
        a.beam("Rope", (-3.1, 0.12, z), (3.1, 0.12, z + 0.15 * math.sin(k)), 0.06, 0.06)
    for x, z in ((-2.4, 1.2), (0.3, 2.9), (2.2, 1.6), (-0.9, 3.8)):
        a.uvsphere("Float", 0.32, (x, 0.25, z), seg=8, rings=5)
    for s in (-1, 1):
        p0 = Vector((-s * 2.8, 0.35, 0.3))
        p1 = Vector((s * 2.2, 0.35, 4.6))
        a.beam("WoodLight", tuple(p0), tuple(p1), 0.22, 0.22)
        d = (p1 - p0).normalized()
        c = p1 + d * 0.9
        ang = math.atan2(d.z, d.x)
        a.box("WoodLight", (1.9, 0.12, 0.75), tuple(c), rot=(0, -ang, 0))
        a.box("Timber", (0.3, 0.3, 0.6), tuple(p0 + d * 0.3), rot=(0, -ang + R(90), 0))
    a.bx("Iron", (-0.2, -0.05, 2.3), (0.2, 0.2, 2.7))
    S.center_box(a)
    return dict(cols=V.Cols(), markers={}, groups_doc=["Pièce du kit intérieur : décor mural (filet, flotteurs, 2 rames)."])


# =========================================================================================================
EXT_STYLES = [
    dict(id="Fisher", name="Pêcheur", free=True, overlay=None, hidePieces=[], palette=[]),
    dict(id="GlassHouse", name="Maison de verre", free=False, overlay=PFX + "Style_GlassHouse", hidePieces=[PFX + "03_Roof"],
         palette=[dict(match="_Shutters_", hide=True), dict(match="_WoodDark_", tint="9C9690")]),
    dict(id="Manor", name="Manoir du lac", free=False, overlay=PFX + "Style_Manor", hidePieces=[], palette=[
        dict(match="_Stone_", tint="F2ECE0"), dict(match="_Shutters_Timber", color="2B3A55"),
        dict(match="_WoodDark_", maps="WoodLight", tint="E0B27C")]),
]

KIT = {n: ("kit_interior", n.replace("MET_KitIn_", "").lower()) for n in (
    "MET_KitIn_TableLong", "MET_KitIn_BenchLong", "MET_KitIn_Lantern_Storm", "MET_KitIn_Stove_Iron", "MET_KitIn_Sheepskin",
    "MET_KitIn_Armchair_Club", "MET_KitIn_Rug_8", "MET_KitIn_CoffeeTable", "MET_KitIn_Sofa_Plaid", "MET_KitIn_FloorLamp",
    "MET_KitIn_Plant_Pot", "MET_KitIn_Bookcase", "MET_KitIn_Frame_L", "MET_KitIn_Skis_Wall", "MET_KitIn_Buffet")}
KIT.update({"MET_KitIn_Fireplace_Hanging": (CAT, "kitin_fireplace_hanging"),
            "MET_KitIn_Chandelier_Crystal": (CAT, "kitin_chandelier_crystal"), "MET_KitIn_Oars_Net": (CAT, "kitin_oars_net")})
KIT["MET_KitV_Woodpile_4"] = ("kit_village", "woodpile_4")


def it(asset, pos, rotz=0.0, recolor=None):
    folder, file = KIT[asset]
    return dict(asset=asset, fbx=f"assets/models/{folder}/{file}.fbx", pos=pos, rotz=rotz, recolor=recolor or {})


F0 = ZF
IW = (X0 + WT, X1 - WT, Y0 + WT, Y1 - WT)
GLACIER, ICE_W, PALE = "8EB8D6", "EAF2F8", "EFE3CF"
CHA = Z1 - 0.2 - 4.37 - 0.6      # lustre de cerf (non utilise) ; cristal : pivot au bas
CRY = Z1 - 0.2 - 4.9


def benches(x, y):
    return [it("MET_KitIn_TableLong", (x, y, F0)), it("MET_KitIn_BenchLong", (x, y - 2.7, F0), 0),
            it("MET_KitIn_BenchLong", (x, y + 2.7, F0), 180)]


INT_STYLES = [
    dict(id="Pontoon", name="Ponton", free=True, palette=[], items=(
        benches(-12.0, 2.0) + benches(12.0, 2.0) + benches(-12.0, -9.0)
        + [it("MET_KitIn_Stove_Iron", (IW[0] + 1.4, -3.0, F0), -90),
           it("MET_KitIn_Oars_Net", (-4.0, IW[2] + 0.4, F0 + 4.0), 0), it("MET_KitIn_Oars_Net", (8.0, IW[2] + 0.4, F0 + 4.0), 0),
           it("MET_KitIn_Lantern_Storm", (-12.0, 2.0, F0 + 3.72)), it("MET_KitIn_Lantern_Storm", (12.0, 2.0, F0 + 3.72)),
           it("MET_KitIn_Lantern_Storm", (-12.0, -9.0, F0 + 3.72)),
           it("MET_KitIn_Buffet", (18.0, IW[2] + 1.2, F0), 0), it("MET_KitIn_Skis_Wall", (IW[1] - 0.9, -10.0, F0), 90),
           it("MET_KitV_Woodpile_4", (IW[0] + 1.1, 4.0, F0), -90, {"Snow": "4A3222"})])),
    dict(id="Panorama", name="Salon panoramique", free=False, palette=[], items=(
        [it("MET_KitIn_Fireplace_Hanging", (0.0, 6.0, F0)),
         it("MET_KitIn_Rug_8", (0.0, 0.5, F0), 0, {"RugRed": "D9CDB8", "Cushion": "8A7A62"}),
         it("MET_KitIn_Sofa_Plaid", (-5.0, -2.0, F0), 0), it("MET_KitIn_Sofa_Plaid", (5.0, -2.0, F0), 0),
         it("MET_KitIn_CoffeeTable", (0.0, 1.0, F0)),
         it("MET_KitIn_Armchair_Club", (-10.0, 3.5, F0), -60), it("MET_KitIn_Armchair_Club", (10.0, 3.5, F0), 60),
         it("MET_KitIn_Sheepskin", (-10.0, 6.5, F0 + 0.05), 0), it("MET_KitIn_Sheepskin", (10.0, 6.5, F0 + 0.05), 0),
         it("MET_KitIn_FloorLamp", (-11.5, -2.5, F0)), it("MET_KitIn_FloorLamp", (11.5, -2.5, F0)),
         it("MET_KitIn_Plant_Pot", (-24.0, 10.5, F0)), it("MET_KitIn_Plant_Pot", (24.0, 10.5, F0)),
         it("MET_KitIn_Bookcase", (-6.0, IW[2] + 0.95, F0), 0), it("MET_KitIn_Bookcase", (6.0, IW[2] + 0.95, F0), 0)]
        + benches(17.0, -9.0) + [it("MET_KitIn_Lantern_Storm", (17.0, -9.0, F0 + 3.72))])),
    dict(id="IceHall", name="Grand salon des glaces", free=False,
         palette=[dict(match="_Floor_WoodDark", maps="WoodLight", tint=PALE)], items=(
        [it("MET_KitIn_Chandelier_Crystal", (-8.0, 0.0, CRY)), it("MET_KitIn_Chandelier_Crystal", (8.0, 0.0, CRY)),
         it("MET_KitIn_Rug_8", (0.0, 0.0, F0), 0, {"RugRed": GLACIER, "Cushion": ICE_W}),
         it("MET_KitIn_Sofa_Plaid", (0.0, -4.4, F0), 0, {"LeatherTan": GLACIER, "Plaid": ICE_W, "PlaidDark": "C9DCEB",
                                                         "WoodDark": PALE}),
         it("MET_KitIn_Sofa_Plaid", (0.0, 4.4, F0), 180, {"LeatherTan": GLACIER, "Plaid": ICE_W, "PlaidDark": "C9DCEB",
                                                          "WoodDark": PALE}),
         it("MET_KitIn_Armchair_Club", (-6.0, 0.0, F0), -90, {"LeatherTan": ICE_W, "WoodDark": PALE}),
         it("MET_KitIn_Armchair_Club", (6.0, 0.0, F0), 90, {"LeatherTan": ICE_W, "WoodDark": PALE}),
         it("MET_KitIn_CoffeeTable", (0.0, 0.0, F0), 0, {"WoodDark": PALE, "WoodLight": PALE}),
         it("MET_KitIn_Sheepskin", (-14.0, 6.0, F0 + 0.05), 30), it("MET_KitIn_Sheepskin", (14.0, 6.0, F0 + 0.05), -30),
         it("MET_KitIn_Plant_Pot", (-24.0, 10.5, F0)), it("MET_KitIn_Plant_Pot", (24.0, 10.5, F0)),
         it("MET_KitIn_FloorLamp", (-11.0, 9.5, F0)), it("MET_KitIn_FloorLamp", (11.0, 9.5, F0)),
         it("MET_KitIn_Frame_L", (-5.0, IW[2] + 0.25, F0 + 5.0), 0), it("MET_KitIn_Frame_L", (5.0, IW[2] + 0.25, F0 + 5.0), 0),
         it("MET_KitIn_Bookcase", (IW[1] - 0.95, -9.0, F0), 90, {"WoodDark": PALE, "WoodLight": PALE, "Timber": "C9B79A"})]
        + [it("MET_KitIn_TableLong", (17.0, -9.0, F0), 0, {"WoodDark": PALE, "Timber": "C9B79A"}),
           it("MET_KitIn_Lantern_Storm", (17.0, -9.0, F0 + 3.72))])),
]

SPECS = [
    dict(name=PFX + "01_Stilts", builder=b_stilts, budget=8000, file="lake_01_stilts", short="1. Pilotis"),
    dict(name=PFX + "02_Walls", builder=b_walls, budget=10000, file="lake_02_walls", short="2. Murs de pierre et de bois"),
    dict(name=PFX + "03_Roof", builder=b_roof, budget=10000, file="lake_03_roof", short="3. Toit et grande verrière"),
    dict(name=PFX + "04_Pontoon", builder=b_pontoon, budget=8000, file="lake_04_pontoon", short="4. Ponton et patinoire"),
    dict(name=PFX + "05_FishingHuts", builder=b_huts, budget=6000, file="lake_05_fishinghuts", short="5. Cabanes de pêche"),
    dict(name=PFX + "06_Salon", builder=b_salon, budget=6000, file="lake_06_salon", short="6. Salon des 3 chalets"),
    dict(name=PFX + "Style_GlassHouse", builder=b_style_glass, budget=6000, file="lake_style_glasshouse",
         short="Habillage « Maison de verre »"),
    dict(name=PFX + "Style_Manor", builder=b_style_manor, budget=8000, file="lake_style_manor", short="Habillage « Manoir du lac »"),
    dict(name="MET_KitIn_Fireplace_Hanging", builder=b_fireplace_hanging, budget=1200, file="kitin_fireplace_hanging",
         short="Cheminée suspendue", folder="KitInterior"),
    dict(name="MET_KitIn_Chandelier_Crystal", builder=b_chandelier_crystal, budget=1500, file="kitin_chandelier_crystal",
         short="Lustre de cristal", folder="KitInterior"),
    dict(name="MET_KitIn_Oars_Net", builder=b_oars_net, budget=800, file="kitin_oars_net", short="Filet et rames",
         folder="KitInterior"),
]
for s_ in SPECS:
    s_.setdefault("folder", "Buildings")
PIECES = [s_["name"] for s_ in SPECS[:6]]


# =========================================================================================================
def render(sc, built, mdir):
    by = {b["spec"]["name"]: b for b in built}
    allobjs = [o for b in built for o in b["objs"]]
    for b in built:
        C.base_materials(root, b["objs"])
    coll = bpy.data.collections.new("Preview")
    sc.collection.children.link(coll)
    gnd = K.add_ground(sc, 4000 * U, z=-0.01 * U)
    # glace du lac devant la rive (apercu seulement : dans le jeu, Terrain `Ice`)
    ice = V.ghost_box(coll, "LakeIce", (-300.0, -12.0, -0.02), (300.0, 300.0, 0.0), V.simple_mat("M_LakeIce", "B4D7EC", 0.15))
    ref = V.person(coll, 0.0, 0.0)
    ref_ice = []
    ice.hide_render = True
    tiles = S.render_tiles(sc, built, mdir, "lk_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(tiles, 4, os.path.join(mdir, "lac_sheet.png"))
    print("SHEET lac_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    cache = {}
    site = []
    sc_rel = "assets/models/buildings/summit_chalet_scaffold_a.fbx"
    pa_rel = "assets/models/buildings/summit_chalet_piles_a.fbx"
    lp_rel = "assets/models/chalet_refuge/refuge_logpile.fbx"
    tp_rel = "assets/models/chalet_refuge/chalet_trailpost.fbx"
    for rel in (sc_rel, pa_rel, lp_rel, tp_rel):
        if os.path.exists(os.path.join(root, rel)):
            cache[rel] = C.import_piece(root, rel, coll)
    m1 = by[PIECES[0]]["info"]["markers"]
    for k in ("Scaffold_1", "Scaffold_2", "Scaffold_3", "Scaffold_4"):
        p, look = m1[k]
        site += S.place_copy(cache.get(sc_rel, []), coll, p, math.degrees(math.atan2(-look[0], look[1])))
    site += S.place_copy(cache.get(lp_rel, []), coll, m1["Piles_1"][0], 0.0)
    site += S.place_copy(cache.get(pa_rel, []), coll, m1["Piles_2"][0], 0.0)
    post = S.place_copy(cache.get(tp_rel, []), coll, m1["TrailPost"][0], 180.0)
    post += S.place_copy(cache.get(tp_rel, []), coll, by[PIECES[5]]["info"]["markers"]["TrailPost_Lake"][0], 180.0)
    people = V.person(coll, -2.0, Y0 - 10.0) + V.person(coll, -24.0, 26.0) + V.person(coll, -18.0, 25.0) + V.person(coll, 11.0, 29.0)
    allp = allobjs + site + post + people + [ice]
    mn, mx = (-44.0, -34.0, 0.0), (44.0, 34.0, 44.0)
    tiles = []
    for n in range(1, 7):
        vis = [o for nm in PIECES[:n] for o in by[nm]["objs"]] + [ice] + people
        if n <= 2:
            vis += site
        if n >= 6:
            vis += post
        C.show_only(allp, vis)
        tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, f"lk_state_{n}.png"), label=SPECS[n - 1]["short"],
                            res=(800, 560), samples=24, direction=(0.7, 1.3, 0.8), lens=40, zoom=1.32))
    S.save_grid(tiles, 3, os.path.join(mdir, "lac_etapes.png"))
    print("SHEET lac_etapes.png", flush=True)
    # styles exterieurs
    tiles = []
    full = [o for nm in PIECES for o in by[nm]["objs"]] + post + people + [ice]
    for st in EXT_STYLES:
        for b in built:
            C.base_materials(root, b["objs"])
        ov = by[st["overlay"]]["objs"] if st["overlay"] else []
        for o in full + ov:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
        for nm in st["hidePieces"]:
            for o in by[nm]["objs"]:
                o.hide_render = True
        C.apply_palette(root, full + ov, st["palette"])
        keep = [o for o in full + ov if not o.hide_render]
        C.show_only(allp, keep)
        tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, f"lk_ext_{st['id']}.png"),
                            label=f"Extérieur : {st['name']}" + (" (gratuit)" if st["free"] else ""), res=(900, 640),
                            samples=32, direction=(0.75, 1.3, 0.6), lens=40, zoom=1.3))
    S.save_grid(tiles, 3, os.path.join(mdir, "lac_styles_ext.png"))
    print("SHEET lac_styles_ext.png", flush=True)
    for b in built:
        C.base_materials(root, b["objs"])
    # styles interieurs : vue plongeante (murs coupes a 13,5, toit et etage caches)
    tiles = []
    kitc = bpy.data.collections.new("KitInterior")
    sc.collection.children.link(kitc)
    for nm in ("MET_KitIn_Fireplace_Hanging", "MET_KitIn_Chandelier_Crystal", "MET_KitIn_Oars_Net"):
        cache[f"assets/models/{CAT}/{SPECS[[s['name'] for s in SPECS].index(nm)]['file']}.fbx"] = [
            o for o in by[nm]["objs"] if not o.name.endswith("_Anchor")]
    for b in built:
        C.base_materials(root, b["objs"])
    shell = list(by[PIECES[0]]["objs"]) + cut_copy(by[PIECES[1]]["objs"], 13.5)
    extra = []
    for st in INT_STYLES:
        items = C.place_items(root, kitc, st["items"], cache)
        for b in built:
            C.base_materials(root, b["objs"])
        C.base_materials(root, shell)
        C.apply_palette(root, shell, st["palette"])
        ppl = V.person(kitc, -3.0, 8.5) + V.person(kitc, 14.0, -3.0)
        extra += ppl
        C.show_only(allp + shell + items + extra, shell + items + ppl + [ice])
        tiles.append(C.shot(sc, (X0, Y0, 0.0), (X1, Y1 + 6.0, 12.0), os.path.join(mdir, f"lk_int_{st['id']}.png"),
                            label=f"Intérieur : {st['name']}" + (" (gratuit)" if st["free"] else ""), res=(900, 640),
                            samples=32, direction=(0.1, 0.8, 1.0), lens=35, zoom=1.3))
        for o in items:
            bpy.data.objects.remove(o)
    S.save_grid(tiles, 3, os.path.join(mdir, "lac_styles_int.png"))
    print("SHEET lac_styles_int.png", flush=True)
    # comparaison des 3 chalets (grand chalet : blocs 1 a 3 modelises + emprise 64 x 48 ; refuge et lac complets)
    comp = []
    red = V.simple_mat("M_GhostSlot", "C8282E", 0.6, alpha=0.22)
    for i, rel in enumerate(("assets/models/buildings/summit_chalet_01_foundation.fbx",
                             "assets/models/buildings/summit_chalet_02_frame.fbx",
                             "assets/models/buildings/summit_chalet_03_ground.fbx")):
        if os.path.exists(os.path.join(root, rel)):
            comp += S.place_copy(C.import_piece(root, rel, coll), coll, (185.0, 0.0, 0.0), 0.0)
    comp.append(V.ghost_box(coll, "Slot_Summit", (153.0, -24.0, 0.0), (217.0, 24.0, 0.3), red))
    for nm in ("refuge_01_foundation", "refuge_02_logwalls", "refuge_03_roof", "refuge_04_commonroom",
               "refuge_05_snowshoerelay", "refuge_06_kennel"):
        rel = f"assets/models/chalet_refuge/{nm}.fbx"
        if os.path.exists(os.path.join(root, rel)):
            comp += S.place_copy(C.import_piece(root, rel, coll), coll, (88.0, 0.0, 0.0), 0.0)
    comp.append(V.ghost_box(coll, "Slot_Refuge", (52.0, -28.0, 0.0), (124.0, 28.0, 0.3), red))
    comp += [o for nm in PIECES for o in by[nm]["objs"] if not o.name.endswith("_Anchor")]
    comp.append(V.ghost_box(coll, "Slot_Lake", (-42.0, -32.0, 0.0), (42.0, 32.0, 0.3), red))
    for o in comp:
        k = o.name.split(".")[0].rsplit("_", 1)[-1]
        if k in V.TEX and o.data.materials and "PBR" not in o.data.materials[0].name and "tint" not in o.data.materials[0].name:
            o.data.materials[0] = V.make_pbr(root, k)
    ppl = V.person(coll, 185.0, 30.0) + V.person(coll, 88.0, 32.0) + V.person(coll, 0.0, 36.0)
    C.show_only(allp + comp + ppl + list(coll.objects), comp + ppl)
    C.shot(sc, (-45.0, -34.0, 0.0), (220.0, 34.0, 50.0), os.path.join(mdir, "chalets_comparaison.png"),
           label="Grand chalet (blocs 1 à 3, emprise 64 × 48) · Refuge (72 × 56) · Lac gelé (84 × 64)", res=(1800, 760),
           samples=32, direction=(0.12, 1.0, 0.32), lens=35, zoom=1.5)
    print("SHEET chalets_comparaison.png", flush=True)
    keep = {o.as_pointer() for o in allobjs}
    trash = list(coll.objects) + list(kitc.objects) + shell[len(by[PIECES[0]]["objs"]):] + extra + [gnd]
    trash += [o for objs in cache.values() for o in objs]
    for o in trash:
        try:
            if o.as_pointer() not in keep and o.name in bpy.data.objects:
                bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    for b in built:
        C.base_materials(root, b["objs"])
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/lac_etapes.png", f"assets/models/{CAT}/lac_styles_ext.png",
            f"assets/models/{CAT}/lac_styles_int.png", f"assets/models/{CAT}/lac_sheet.png",
            f"assets/models/{CAT}/chalets_comparaison.png"]


def cut_copy(objs, zcut, skip=()):
    import bmesh
    out = []
    for o in objs:
        if any(k in o.name for k in skip) or o.name.endswith("_Anchor"):
            continue
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        bm = bmesh.new()
        bm.from_mesh(c.data)
        geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, zcut * U), plane_no=(0, 0, 1), clear_outer=True)
        bm.to_mesh(c.data)
        bm.free()
        if len(c.data.polygons):
            out.append(c)
        else:
            bpy.data.objects.remove(c)
    return out


def styles_json():
    d = dict(chalet="Lake", pieces=PIECES, trailPost="MET_Chalet_TrailPost",
             box_studs=dict(min=V.rb(BOX_MIN), max=V.rb(BOX_MAX)),
             site=dict(scaffold="MET_SummitChalet_Scaffold_A", piles=["MET_Refuge_LogPile", "MET_SummitChalet_Piles_A"],
                       removeAtPiece=3),
             exterior=[dict(id=s["id"], name=s["name"], free=s["free"], overlay=s["overlay"], roofLift=0,
                            hidePieces=s["hidePieces"], palette=s["palette"]) for s in EXT_STYLES],
             interior=[dict(id=s["id"], name=s["name"], free=s["free"], palette=s["palette"], items=C.items_json(s["items"]))
                       for s in INT_STYLES])
    with open(os.path.join(root, "assets", "models", CAT, "lac_styles.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
    print("STYLES_JSON " + ", ".join(f"{s['id']}={len(s['items'])}" for s in INT_STYLES), flush=True)


FICHE = dict(
    intro=["Chalet 3 de la liste validée (DEC-092) : **6 morceaux** (pilotis, murs de pierre et de bois, toit et grande "
           "verrière, ponton et patinoire, cabanes de pêche, salon des 3 chalets), **3 styles extérieurs** (Pêcheur gratuit, "
           "Maison de verre, Manoir du lac) et **3 styles intérieurs** (Ponton gratuit, Salon panoramique, Grand salon des "
           "glaces) ; 3 pièces nouvelles pour le kit intérieur (cheminée suspendue, lustre de cristal, filet et rames).",
           "Taille : boîte commune 84 × 60 × 64 studs (refuge 72 × 58 × 56, grand chalet 64 × 48 × 48) ; corps 56 × 34 sur "
           "pilotis ; faîte du toit 47,5 et cheminée 49,2 studs (refuge 46, grand chalet 48) : **le plus grand des trois** "
           "(planche `chalets_comparaison.png`).",
           "Façade (−Z Roblox) = **côté lac** : verrière, terrasse, ponton, patinoire et cabanes sont sur la glace (posée par "
           "le Terrain `Ice`, non fournie) ; arrière = rive (escalier, plaques, sentier)."],
    sections=C.style_sections("chalet du lac", f"assets/models/{CAT}/lac_styles.json", PIECES, EXT_STYLES, INT_STYLES,
                              BOX_MIN, BOX_MAX, extra=[
        "Le pivot est au niveau de la glace : le chalet se pose avec ses pilotis sur la surface gelée, la rive commence "
        "derrière le mur de pierre (repère `Arrive`).",
        "Chantier (morceau 1) : 4 `MET_SummitChalet_Scaffold_A`, `MET_Refuge_LogPile` et `MET_SummitChalet_Piles_A` "
        "(réemplois) ; retirés à l'achat du morceau 3.",
        "« Maison de verre » : poser `MET_LakeChalet_Style_GlassHouse` et **cacher `MET_LakeChalet_03_Roof`** (attribut "
        "`HidePieces` de l'habillage) ; la cheminée (morceau 2) reste. Les galets `LakeLights_Light` sont les lumières "
        "dans le lac.",
        "Morceau 6 : 3e `MET_Chalet_TrailPost` au repère `TrailPost_Lake` ; 3 bannières VIERGES (`Banner_1` à `_3`).",
        "Nouvelles pièces du kit intérieur (`MET_KitIn_Fireplace_Hanging`, `_Chandelier_Crystal`, `_Oars_Net`) : même "
        "convention que les lots B et C (pivot au sol au centre, sauf le lustre : pivot au bas, repère `Mount`)."]) + [
        ("Économie PS5", [
            "Base complète (6 morceaux) : 16 606 triangles, 62 MeshParts ; habillages : maison de verre 1 236, manoir 1 826 ; "
            "kit intérieur : 2 264. Aucune nouvelle texture (3 scans CC0 déjà envoyés)."])],
    limits=["Rien n'est importé dans Studio ni vérifié en jeu ; aucun code de pose des styles n'existe encore (Lead Luau).",
            "Glace du lac (Terrain `Ice`) non fournie : à peindre par le Studio Director devant la rive.",
            "Patineurs, pêcheurs et barista : repères seulement (PNJ existants du jeu à poser par le code).",
            "Transparence des vitrages (`Pane` 0,45, `Crystal` 0,3) et teintes des styles : non vérifiées dans Studio ; à "
            "contrôler en qualité haute et basse.",
            "Le grand chalet de la comparaison n'a que ses blocs 1 à 3 dans le dépôt (les autres blocs ne sont pas exportés "
            "ici) : son emprise est montrée en rouge."])


def measure_then_render(sc, built, mdir):
    """Hauteur reelle de chaque morceau (sans le repere _Anchor), puis les planches si demandees."""
    for b in built:
        mn, mx = V.bbox_studs(b["objs"], skip_anchor=True)
        print(f"TOP {b['spec']['name']} z_max={mx.z:.2f} x=[{mn.x:.2f} ; {mx.x:.2f}] y=[{mn.y:.2f} ; {mx.y:.2f}]", flush=True)
    return render(sc, built, mdir) if DO_RENDER else []


models = V.run_pipeline(root, "model_lac_gele.py", SLUG, "Chalet 3 « Chalet du lac gelé » (DEC-092)", SPECS,
                        render_fn=measure_then_render, do_render=True, fiche=FICHE,
                        finish_title="chalet du lac gelé (chalet 3)", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
styles_json()
print(f"LAKE_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
