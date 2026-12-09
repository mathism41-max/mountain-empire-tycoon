# model_refuge_foret.py : CHALET 2 « REFUGE DE LA FORET » (DEC-092), construit morceau par morceau comme le grand chalet.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_refuge_foret.py -- <racine> [--no-render]
# Produit : assets/blender/chalet_refuge/refuge_foret.blend, assets/models/chalet_refuge/<modele>.fbx (+ _parts.json),
#   refuge_styles.json (contrat des styles exterieurs et interieurs), planches refuge_etapes.png, refuge_styles_ext.png,
#   refuge_styles_int.png, refuge_sheet.png ; tools/blender/finish_refuge_foret_studio.luau ;
#   docs/reports/import-refuge-foret-<date>.md
#
# Liste validee (docs/design/sources/apres-chalet-achats-v3.html, DEC-092) : 7 morceaux
#   1 fondations (chantier : echafaudages, tas de bois) · 2 murs en rondins · 3 toit et cheminee · 4 salle commune
#   (grand poele, longues tables) · 5 relais des raquettes · 6 chenil (chiens de traineau) · 7 sentier rapide (poteau)
# Styles exterieurs : « Rondins bruts » (1er, gratuit) · « Cabane de trappeur » (peaux, bois brut, lanternes a petrole)
#   · « Grand lodge » (deux etages, grande baie, balcon tout autour). Styles interieurs : « Salle commune » (1er) ·
#   « Coin du poele » · « Scandinave clair » : composes UNIQUEMENT avec les kits interieurs (lots B et C) + palettes.
# Methode : meme repere `_Anchor` pour tous les morceaux et habillages (boite 72 x 56 x 58 studs, plus grande que celle
# du grand chalet, 64 x 48 x 48) ; un style = une palette (regles par nom de MeshPart) + un habillage facultatif pose au
# meme CFrame ; « Grand lodge » ajoute un etage de rondins et le code souleve le toit (morceau 3) de RoofLift = 9,6.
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
CAT = "chalet_refuge"
SLUG = "refuge_foret"
PFX = "MET_Refuge_"

KEYS = {
    "Hide": ("B48A5E", "Leather", 0.70, 0.0, False, "peau tannee tendue sur cadre (style Cabane de trappeur)"),
    "Fur": ("6E5A46", "Fabric", 0.95, 0.0, False, "fourrure brune : peaux suspendues, jetee sur le banc (trappeur)"),
    "Bone": ("D8CBB0", "SmoothPlastic", 0.70, 0.0, False, "bois de cerf (reprise du lot B)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
    "Straw": ("C9A45E", "Fabric", 0.95, 0.0, False, "paille des niches (reprise du catalogue Commun)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises du grand poele (reprise du lot B)"),
    "Cream": ("E6DCC3", "SmoothPlastic", 0.45, 0.0, True, "faience creme du grand poele"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)

# =========================================================================================================
# PLAN (studs, repere Blender ; facade +Y = -Z Roblox). Corps en rondins 52 x 34 : X [-26 ; 26], Y [-21 ; 13].
BOX_MIN, BOX_MAX = (-36.0, -28.0, 0.0), (36.0, 28.0, 58.0)
X0, X1, Y0, Y1 = -26.0, 26.0, -21.0, 13.0
YC = (Y0 + Y1) / 2
PL = 3.0                 # dessus du soubassement de pierre
ZB = 3.6                 # dessus de la sabliere = plancher du rez = seuil de la porte
SP, RL = 1.2, 0.68       # pas des rangs de rondins, rayon des rondins
NC = 16                  # rangs : rez 8 + etage 8
Z_LOFT = ZB + 8 * SP     # 13,2 : plancher de l'etage
H_EAVE = ZB + NC * SP    # 22,8 : haut des rangs de facade (sabliere hautes 22,6 -> 23,4)
Z_ROOF = 23.4            # dessous du voligeage a l'aplomb des facades
PITCH = 42.0
LIFT = 8 * SP            # 9,6 : etage du « Grand lodge » (8 rangs) = RoofLift
WT = 2 * RL              # epaisseur des murs
EXPECT = (BOX_MAX[0] - BOX_MIN[0], BOX_MAX[2] - BOX_MIN[2], BOX_MAX[1] - BOX_MIN[1])
CHIM = (5.0, -4.0)       # cheminee centrale (poele de la salle commune)
STAIR = (11.0, 22.6, -19.6, -16.2)   # escalier interieur (x0, x1, y0, y1)
DOOR = (-2.4, 2.4, ZB, 10.8)

OPEN = {
    "F": [DOOR] + [(s - 1.8, s + 1.8, 6.0, 10.8) for s in (-19, -11, 11, 19)]
         + [(s - 1.8, s + 1.8, 15.6, 20.4) for s in (-21, -15, 15, 21)],
    "B": [(s - 1.8, s + 1.8, 6.0, 10.8) for s in (-18, -6, 6, 18)]
         + [(s - 1.8, s + 1.8, 15.6, 20.4) for s in (-18, -6, 6, 18)],
    "L": [(s - 1.8, s + 1.8, 5.4, 10.2) for s in (-13, 5)] + [(s - 1.8, s + 1.8, 15.0, 19.8) for s in (-13, 5)],
    "R": [(s - 1.8, s + 1.8, 5.4, 10.2) for s in (-13, 5)] + [(s - 1.8, s + 1.8, 15.0, 19.8) for s in (-13, 5)],
}
PLANE = {"F": Y1, "B": Y0, "L": X0, "R": X1}


def common(a, piece, title):
    V.anchor(a, BOX_MIN, BOX_MAX)
    return dict(expect=EXPECT, attrs={"ChaletId": "\"Refuge\"", "Piece": piece}, title=title)


def frames(a, snapped, shutters_front=True):
    """Encadrements, vitres, porte et volets (groupe `Shutters`, cle Timber, recolores par les styles)."""
    for side, lst in snapped.items():
        plane = PLANE[side]
        for s0, s1, z0, z1 in lst:
            kind = "door" if (side == "F" and abs(s0 - DOOR[0]) < 0.01 and z0 < ZB + 0.1) else "window"
            C.open_frame(a, side, plane, WT, s0, s1, z0, z1, kind=kind)
            if kind == "window" and side == "F" and shutters_front:
                g = a.group
                a.group = "Shutters"
                w = s1 - s0
                for q0, q1 in ((s0 - 0.4 - w / 2, s0 - 0.4), (s1 + 0.4, s1 + 0.4 + w / 2)):
                    V.fbox(a, "Timber", side, plane, q0, q1, 0.02, 0.24, z0 - 0.05, z1 + 0.05, grain="z")
                    V.fbox(a, "Timber", side, plane, q0 + 0.12, q1 - 0.12, 0.24, 0.36, z0 + 0.5, z0 + 0.8)
                    V.fbox(a, "Timber", side, plane, q0 + 0.12, q1 - 0.12, 0.24, 0.36, z1 - 0.8, z1 - 0.5)
                a.group = g


# =========================================================================================================
# 1. FONDATIONS : soubassement de pierre, plancher du rez, terrasse couverte sur piliers, perron, congeres
def b_foundation(a):
    info = common(a, 1, "fondations")
    o = 0.4
    C.stone_ring(a, X0 - o, X1 + o, Y0 - o, Y1 + o, 0.0, PL, 2.2)
    a.bx("Concrete", (X0 - o - 0.1, Y1 + o - 0.5, PL - 0.02), (X1 + o + 0.1, Y1 + o + 0.1, PL + 0.18))
    for x in (X0 - o - 0.1, X1 + o - 0.5):
        a.bx("Concrete", (x, Y0 - o - 0.1, PL - 0.02), (x + 0.6, Y1 + o + 0.1, PL + 0.18))
    a.bx("Concrete", (X0 - o - 0.1, Y0 - o - 0.1, PL - 0.02), (X1 + o + 0.1, Y0 - o + 0.5, PL + 0.18))
    # soupiraux (bouches d'aeration sombres)
    for x in (-18.0, -6.0, 6.0, 18.0):
        for side, y in (("F", Y1 + o), ("B", Y0 - o)):
            V.fbox(a, "Iron", side, y, x - 0.9, x + 0.9, 0.01, -0.3, 1.0, 1.9)
    # solives et plancher du rez (groupe Floor : teinte du style interieur « Scandinave clair »)
    for i in range(14):
        x = X0 + 2.2 + i * 3.6
        a.bx("Timber", (x - 0.35, Y0 + 1.0, PL - 0.6), (x + 0.35, Y1 - 1.0, PL))
    g = a.group
    a.group = "Floor"
    a.bx("WoodDark", (X0 + 0.9, Y0 + 0.9, PL), (X1 - 0.9, Y1 - 0.9, ZB - 0.02), grain=(1, 0, 0))
    a.group = g
    # terrasse couverte : piliers de pierre, poutres, plancher ; perron de pierre (3 marches)
    for x in (-10.4, 0.0, 10.4):
        a.bx("Stone", (x - 0.8, 17.6, 0.0), (x + 0.8, 19.2, PL - 0.8))
    for y in (14.2, 18.4):
        a.bx("Timber", (-11.0, y - 0.35, PL - 0.8), (11.0, y + 0.35, PL))
    for i in range(7):
        y0 = 13.4 + i * 0.8
        a.bx("WoodLight", (-11.0, y0 + 0.03, PL), (11.0, y0 + 0.77, ZB), grain=(1, 0, 0))
    a.bx("Timber", (-11.2, 19.0, PL - 0.2), (11.2, 19.3, ZB + 0.05))
    for k, (y0, y1, zt) in enumerate(((19.3, 20.4, 2.7), (20.4, 21.5, 1.8), (21.5, 22.6, 0.9))):
        a.bx("Stone", (-4.0, y0, 0.0), (4.0, y1, zt), bevel=0.05)
        a.bx("Snow", (-4.0, y1 - 0.45, zt), (-2.6, y1 - 0.02, zt + 0.16), bevel=0.06, smooth=True)
        a.bx("Snow", (2.8, y1 - 0.45, zt), (4.0, y1 - 0.02, zt + 0.16), bevel=0.06, smooth=True)
    for sx in (-1, 1):
        a.bx("Stone", (sx * 4.0 - 0.6, 19.3, 0.0), (sx * 4.0 + 0.6, 22.6, 3.2), bevel=0.06)
        a.bx("Snow", (sx * 4.0 - 0.55, 19.35, 3.2), (sx * 4.0 + 0.55, 22.55, 3.45), bevel=0.08, smooth=True)
    # congeres au pied du soubassement
    for c, sz in (((X0 - 1.0, Y0 + 3.0, 0.0), (1.8, 4.5, 1.3)), ((X1 + 1.0, Y0 + 6.0, 0.0), (1.8, 5.0, 1.2)),
                  ((X0 - 0.9, Y1 - 4.0, 0.0), (1.6, 3.5, 1.0)), ((X1 + 0.9, Y1 - 3.0, 0.0), (1.6, 3.0, 1.0)),
                  ((-16.0, Y0 - 1.0, 0.0), (5.0, 1.6, 1.1))):
        V.drift(a, c, sz)
    cols = V.Cols()
    cols.add("Base", (X0 - o, Y0 - o, 0.0), (X1 + o, Y1 + o, ZB))
    cols.add("Porch", (-11.0, Y1 + o, 0.0), (11.0, 19.3, ZB))
    for k, (y0, y1, zt) in enumerate(((19.3, 20.4, 2.7), (20.4, 21.5, 1.8), (21.5, 22.6, 0.9))):
        cols.add(f"Step_{k + 1}", (-4.0, y0, 0.0), (4.0, y1, zt))
    for sx in (-1, 1):
        cols.add("Cheek_" + ("L" if sx < 0 else "R"), (sx * 4.0 - 0.6, 19.3, 0.0), (sx * 4.0 + 0.6, 22.6, 3.2))
    marks = {
        "Scaffold_1": ((-14.0, Y0 - 2.4, 0.0), (0, 1, 0)), "Scaffold_2": ((12.0, Y0 - 2.4, 0.0), (0, 1, 0)),
        "Scaffold_3": ((X0 - 2.4, -8.0, 0.0), (1, 0, 0)), "Scaffold_4": ((19.0, Y1 + 2.4, 0.0), (0, -1, 0)),
        "Piles_1": ((-20.0, 21.0, 0.0), (0, 1, 0)), "Piles_2": ((20.5, 21.5, 0.0), (0, 1, 0)),
        "Plate_1": ((-8.0, 25.0, 0.0), (0, 1, 0)), "Plate_2": ((8.0, 25.0, 0.0), (0, 1, 0)),
        "TrailPost": ((-30.0, 20.0, 0.0), (0, 1, 0)), "Door": ((0.0, 21.0, 0.0), (0, 1, 0)),
    }
    info.update(cols=cols, markers=marks, groups_doc=[
        "`Floor` : plancher du rez (bois sombre texturé), teinté par le style intérieur « Scandinave clair ».",
        "Repères du chantier (le code y pose les copies, puis les retire à l'achat du morceau 3) : `Scaffold_1` à "
        "`Scaffold_4` = `MET_SummitChalet_Scaffold_A` (réemploi, LookVector = côté mur du module), `Piles_1` = "
        "`MET_Refuge_LogPile`, `Piles_2` = `MET_SummitChalet_Piles_B` (réemploi).",
        "`Plate_1` (gros œuvre) et `Plate_2` (aménagements) : places proposées des plaques d'achat ; `TrailPost` : "
        "poteau du sentier rapide (morceau 7, `MET_Chalet_TrailPost`)."])
    return info


# =========================================================================================================
# 2. MURS EN RONDINS : rez et etage en rondins croises, plancher de l'etage, porche couvert a pignon, lanternes
def b_walls(a):
    info = common(a, 2, "murs en rondins")
    # sablieres basses sur le soubassement
    a.bx("Timber", (X0, Y1 - WT, PL), (X1, Y1, ZB), grain=(1, 0, 0))
    a.bx("Timber", (X0, Y0, PL), (X1, Y0 + WT, ZB), grain=(1, 0, 0))
    a.group = "Logs"
    snapped = C.log_walls(a, X0, X1, Y0, Y1, ZB, SP, RL, 0, NC, OPEN, seed=2)
    a.group = None
    # sablieres hautes des facades (le toit s'y pose a 23,4)
    for y0_, y1_ in ((Y1 - WT, Y1), (Y0, Y0 + WT)):
        a.bx("Timber", (X0 - 0.6, y0_, H_EAVE - 0.2), (X1 + 0.6, y1_, Z_ROOF), grain=(1, 0, 0))
    frames(a, snapped)
    # plancher de l'etage : solives apparentes (bouts en facade) et planches, tremie de l'escalier
    for i in range(16):
        x = X0 + 2.0 + i * 3.2
        a.bx("Timber", (x - 0.3, Y0 - 0.8, Z_LOFT - 0.8), (x + 0.3, Y1 + 0.8, Z_LOFT), grain=(0, 1, 0))
    ix0, ix1, iy0, iy1 = X0 + WT, X1 - WT, Y0 + WT, Y1 - WT
    a.bx("WoodDark", (ix0, iy0, Z_LOFT), (14.0, iy1, Z_LOFT + 0.4), grain=(1, 0, 0))
    a.bx("WoodDark", (14.0, -15.4, Z_LOFT), (ix1, iy1, Z_LOFT + 0.4), grain=(1, 0, 0))
    # porche couvert : poteaux en rondins, poutres, jambes de force, toit a pignon enneige, pignon en planches
    for sx in (-1, 1):
        x = sx * 10.4
        C.log_seg(a, "WoodLight", (x, 18.4, ZB), (x, 18.4, 11.6), 0.45)
        a.bx("Timber", (x - 0.4, Y1 - 0.2, 11.6), (x + 0.4, 18.85, 12.4), grain=(0, 1, 0))
        a.beam("Timber", (x, 18.4, 9.6), (x - sx * 1.8, 18.4, 11.6), 0.36, 0.36)
        a.beam("Timber", (x, 18.4, 9.6), (x, 16.6, 11.6), 0.36, 0.36)
        a.bx("Stone", (x - 0.6, 17.8, ZB), (x + 0.6, 19.0, ZB + 0.5))
    a.bx("Timber", (-11.2, 17.95, 11.6), (11.2, 18.85, 12.4), grain=(1, 0, 0))
    pr = C.gable_roof(a, "Y", Y1 - 0.3 + 1.4, 18.85, 0.0, 10.8, 12.4, 35.0, ov_e=1.4, ov_g=1.4, th=0.55, snow=0.7,
                      seed=3)
    C.plank_gable(a, "F", 18.85, 0.0, 10.8, 12.4, 35.0, t=0.4)
    a.beam("Timber", (0.0, 19.0, 12.5), (0.0, 19.0, pr["ridge"] - 0.3), 0.36, 0.36)
    for sx in (-1, 1):
        a.beam("Timber", (0.0, 19.0, 14.2), (sx * 4.6, 19.0, 12.6), 0.3, 0.3)
    sign = V.sign_board(a, (0.0, 19.15, 16.0), 5.4, 1.4, t=0.25, snow=True)
    # lanternes de la porte, petits sapins en bac (groupe Planter : caches par le style trappeur)
    lights = {}
    for i, sx in enumerate((-1, 1)):
        c = V.wall_lantern(a, "F", Y1, sx * 3.9, 6.6)
        lights[f"Lights_{i + 1}"] = (c, None)
    for sx in (-1, 1):
        V.planter_fir(a, sx * 8.6, 17.4, ZB, s=0.85)
    cols = V.Cols()
    cols.add("Wall_F_L", (X0, Y1 - WT, ZB), (DOOR[0] - 0.35, Y1, Z_ROOF))
    cols.add("Wall_F_R", (DOOR[1] + 0.35, Y1 - WT, ZB), (X1, Y1, Z_ROOF))
    cols.add("Wall_F_Top", (DOOR[0] - 0.35, Y1 - WT, DOOR[3]), (DOOR[1] + 0.35, Y1, Z_ROOF))
    cols.add("Wall_B", (X0, Y0, ZB), (X1, Y0 + WT, Z_ROOF))
    cols.add("Wall_L", (X0, Y0, ZB), (X0 + WT, Y1, Z_ROOF))
    cols.add("Wall_R", (X1 - WT, Y0, ZB), (X1, Y1, Z_ROOF))
    cols.add("Loft_A", (ix0, iy0, Z_LOFT - 0.8), (14.0, iy1, Z_LOFT + 0.4))
    cols.add("Loft_B", (14.0, -15.4, Z_LOFT - 0.8), (ix1, iy1, Z_LOFT + 0.4))
    for sx in (-1, 1):
        cols.add("PorchPost_" + ("L" if sx < 0 else "R"), (sx * 10.4 - 0.45, 17.95, ZB), (sx * 10.4 + 0.45, 18.85, 11.6))
    hl = (10.8 + 1.4) / math.cos(R(35))
    for s in (-1, 1):
        cx = s * (10.8 + 1.4) / 2
        cz = (pr["ridge"] + pr["eave"]) / 2 + 0.4
        cols.add_c("PorchRoof_" + ("L" if s < 0 else "R"), (cx, 16.2, cz), (hl, 8.0, 0.8), roty=s * R(35))
    marks = dict(lights)
    marks.update({"Door_1": ((0.0, Y1 + 1.2, ZB), (0, 1, 0)), "Sign": ((0.0, 19.3, 16.0), (0, 1, 0)),
                  "Inside": ((0.0, Y1 - 4.0, ZB), (0, -1, 0))})
    info.update(cols=cols, markers=marks, groups_doc=[
        "`Logs` : rondins des murs (bois clair texturé, fil le long du rondin), teintés par les styles extérieurs.",
        "`Shutters` : volets de la façade (clé `Timber`), recolorés par les styles.",
        "`Sign` : enseigne VIERGE du porche (SurfaceGui posé par le jeu, DEC-050)."])
    return info


# =========================================================================================================
# 3. TOIT ET CHEMINEE : pans a 42 deg, pannes en rondins, pignons en planches a ferme apparente, lucarne, cheminee
def b_roof(a):
    info = common(a, 3, "toit et cheminée")
    half = (Y1 - Y0) / 2
    rf = C.gable_roof(a, "X", X0, X1, YC, half, Z_ROOF, PITCH, ov_e=2.6, ov_g=3.0, th=0.7, snow=0.9, seed=5)
    tp = rf["tp"]
    # pannes et faitage en rondins (bouts apparents sous les debords de pignon)
    C.log_seg(a, "WoodLight", (X0 - 3.3, YC, rf["ridge"] - 0.55), (X1 + 3.3, YC, rf["ridge"] - 0.55), 0.55)
    for s in (-1, 1):
        y = YC + s * 8.5
        C.log_seg(a, "WoodLight", (X0 - 3.0, y, rf["z_under"](y) - 0.55), (X1 + 3.0, y, rf["z_under"](y) - 0.55), 0.5)
    # pignons en planches verticales, ferme decorative, deux fenetres
    for side, plane in (("L", X0), ("R", X1)):
        C.plank_gable(a, side, plane, YC, half, Z_ROOF, PITCH, t=0.5)
        zc = 31.0
        hw = (rf["ridge"] - zc) / tp
        V.fbox(a, "Timber", side, plane, YC - hw, YC + hw, 0.0, 0.35, zc - 0.35, zc + 0.35)
        V.fbox(a, "Timber", side, plane, YC - 0.3, YC + 0.3, 0.0, 0.35, zc, rf["ridge"] - 0.4, grain="z")
        for s in (-1, 1):
            p0 = V.wp(side, plane, YC + s * 0.3, 0.18, zc + 0.3)
            p1 = V.wp(side, plane, YC + s * 4.2, 0.18, zc + (hw - 4.2) * tp - 0.2)
            a.beam("Timber", tuple(p0), tuple(p1), 0.3, 0.3)
        for s_ in (-8.0, 0.0):
            V.window(a, side, plane, s_, 25.2, 2.6, 3.4, frame="WoodLight", sill="Timber")
    # lucarne de facade (combles eclaires) : pignon en planches, joues, deux fenetres, petit toit enneige
    dx, dz = 7.0, 29.6
    V.fbox(a, "WoodDark", "F", Y1, -dx, dx, 0.0, -0.5, Z_ROOF, dz, grain="z")
    for sx in (-1, 1):
        a.bx("WoodDark", (sx * dx - (0.5 if sx > 0 else 0.0), 6.0, Z_ROOF), (sx * dx + (0.0 if sx > 0 else 0.5), Y1, dz),
             grain=(0, 0, 1))
        V.window(a, "F", Y1, sx * 3.1, 25.9, 2.6, 3.0, frame="WoodLight", sill="Timber")
    C.plank_gable(a, "F", Y1, 0.0, dx, dz, PITCH, t=0.5)
    dr = C.gable_roof(a, "Y", 3.2, Y1, 0.0, dx, dz, PITCH, ov_e=1.2, ov_g=1.2, th=0.5, snow=0.7, icicles=False)
    V.fbox(a, "Timber", "F", Y1, -0.25, 0.25, 0.0, 0.3, dz, dr["ridge"] - 0.3, grain="z")
    # cheminee centrale en pierre (le conduit du grand poele monte du morceau 4)
    smoke = V.chimney(a, CHIM[0], CHIM[1], 26.0, 44.4, w=3.4)
    cols = V.Cols()
    sl = (half + 2.6) / math.cos(R(PITCH))
    for s in (-1, 1):
        cy = YC + s * (half + 2.6) / 2
        cz = (rf["ridge"] + rf["eave"]) / 2 + 0.6
        cols.add_c("Roof_" + ("F" if s > 0 else "B"), (0.0, cy, cz), (X1 - X0 + 6.0, sl, 1.2), rotx=-s * R(PITCH))
    cols.add("Chimney", (CHIM[0] - 1.7, CHIM[1] - 1.7, 26.0), (CHIM[0] + 1.7, CHIM[1] + 1.7, 44.4))
    marks = {"Smoke_1": (smoke, (0, 0, 1)), "RoofTop": ((0.0, YC, rf["top"]), (0, 1, 0))}
    info.update(cols=cols, markers=marks, groups_doc=[
        "Tout le morceau est soulevé de `RoofLift` (9,6 studs) par le code quand le style « Grand lodge » est choisi "
        "(l'habillage du lodge pose l'étage de rondins en dessous) ; la fumée (`Smoke_1`) suit."])
    info["roof"] = rf
    return info


# =========================================================================================================
# 4. SALLE COMMUNE (amenagement fixe) : grand poele de faience, conduit, comptoir, escalier, lanternes
def b_common_room(a):
    info = common(a, 4, "salle commune")
    cx, cy = CHIM
    a.bx("Stone", (cx - 3.0, cy - 2.6, ZB), (cx + 3.0, cy + 2.6, ZB + 0.9), bevel=0.05)
    a.bx("Cream", (cx - 2.4, cy - 2.0, ZB + 0.9), (cx + 2.4, cy + 2.0, ZB + 6.0), bevel=0.08)
    for k in range(5):                                   # joints de faience (relief)
        z = ZB + 1.8 + k * 0.9
        a.bx("WoodDark", (cx - 2.45, cy - 2.05, z), (cx + 2.45, cy + 2.05, z + 0.12))
    a.bx("Stone", (cx - 2.6, cy - 2.2, ZB + 6.0), (cx + 2.6, cy + 2.2, ZB + 6.5), bevel=0.05)
    a.bx("Iron", (cx - 1.0, cy + 2.0, ZB + 1.4), (cx + 1.0, cy + 2.15, ZB + 3.2))
    a.group = "Hearth"
    a.bx("Fire", (cx - 0.75, cy + 2.15, ZB + 1.6), (cx + 0.75, cy + 2.2, ZB + 2.6))
    a.group = None
    for s in (-1, 1):                                    # bancs chauffants sur les cotes du poele
        xa, xb = (cx + 3.0, cx + 4.2) if s > 0 else (cx - 4.2, cx - 3.0)
        a.bx("WoodDark", (xa + 0.1, cy - 2.4, ZB), (xb - 0.1, cy + 2.4, ZB + 1.6), grain=(0, 1, 0))
        a.bx("WoodLight", (xa, cy - 2.6, ZB + 1.6), (xb, cy + 2.6, ZB + 1.95), grain=(0, 1, 0))
    a.bx("Stone", (cx - 1.3, cy - 1.3, ZB + 6.5), (cx + 1.3, cy + 1.3, 26.4))
    # comptoir de l'accueil (fond gauche) et etageres
    x0c, x1c, yc0, yc1 = -22.0, -10.0, -17.4, -15.4
    for i in range(12):
        a.bx("WoodDark", (x0c + i + 0.02, yc1 - 0.25, ZB), (x0c + i + 0.98, yc1, ZB + 3.3), grain=(0, 0, 1))
    a.bx("Timber", (x0c, yc0, ZB), (x1c, yc1 - 0.25, ZB + 3.3))
    a.bx("WoodLight", (x0c - 0.3, yc0 - 0.1, ZB + 3.3), (x1c + 0.3, yc1 + 0.35, ZB + 3.65), grain=(1, 0, 0))
    for z in (ZB + 5.2, ZB + 7.4):
        a.bx("WoodLight", (x0c, Y0 + WT, z), (x1c, Y0 + WT + 1.0, z + 0.25), grain=(1, 0, 0))
        for i in range(9):
            x = x0c + 0.8 + i * 1.3
            k = ("Cream", "Brass", "GlassDark")[i % 3]
            a.cyl(k, 0.32, 0.9 + 0.2 * (i % 2), (x, Y0 + WT + 0.5, z + 0.25), seg=8)
    # escalier droit vers l'etage (le long du mur du fond, a droite)
    sx0, sx1, sy0, sy1 = STAIR
    n = 12
    rise = (Z_LOFT + 0.4 - ZB) / n
    run = (sx1 - sx0) / n
    for i in range(n):
        x = sx0 + i * run
        a.bx("WoodLight", (x, sy0 + 0.1, ZB + i * rise), (x + run + 0.05, sy1, ZB + (i + 1) * rise), grain=(0, 1, 0))
    L = math.hypot(sx1 - sx0, Z_LOFT - ZB)
    ang = math.atan2(Z_LOFT - ZB, sx1 - sx0)
    a.beam("Timber", (sx0, sy1 + 0.15, ZB + 0.4), (sx1, sy1 + 0.15, Z_LOFT + 0.6), 0.3, 0.8)
    for i in range(4):
        x = sx0 + 0.6 + i * 3.4
        z = ZB + (x - sx0) * math.tan(ang)
        a.bx("Timber", (x - 0.15, sy1 + 0.05, z), (x + 0.15, sy1 + 0.35, z + 3.4))
    a.beam("WoodLight", (sx0 + 0.6, sy1 + 0.2, ZB + 3.4 + 0.6 * math.tan(ang)),
           (sx1 - 0.2, sy1 + 0.2, Z_LOFT + 3.4 - 0.2 * math.tan(ang)), 0.25, 0.3)
    # lanternes suspendues aux solives
    lights = {}
    for i, (x, y) in enumerate(((-14.0, 2.0), (-14.0, -8.0), (16.0, 3.0))):
        a.beam("Iron", (x, y, Z_LOFT - 0.8), (x, y, 10.0), 0.08, 0.08)
        c = V.lantern(a, (x, y, 8.4), s=0.9)
        lights[f"Lights_{i + 1}"] = (c, None)
    cols = V.Cols()
    cols.add("Stove", (cx - 3.0, cy - 2.6, ZB), (cx + 3.0, cy + 2.6, ZB + 6.5))
    cols.add("StoveBench_L", (cx - 4.2, cy - 2.6, ZB), (cx - 3.0, cy + 2.6, ZB + 1.95))
    cols.add("StoveBench_R", (cx + 3.0, cy - 2.6, ZB), (cx + 4.2, cy + 2.6, ZB + 1.95))
    cols.add("Flue", (cx - 1.3, cy - 1.3, ZB + 6.5), (cx + 1.3, cy + 1.3, 26.4))
    cols.add("Counter", (x0c - 0.3, yc0 - 0.1, ZB), (x1c + 0.3, yc1 + 0.35, ZB + 3.65))
    cols.add_c("Stairs", ((sx0 + sx1) / 2, (sy0 + sy1) / 2, (ZB + Z_LOFT) / 2 - 0.5), (L, sy1 - sy0, 1.0), roty=-ang)
    marks = dict(lights)
    marks.update({"Hearth": ((cx, cy + 2.6, ZB + 2.1), (0, 1, 0)), "Host": ((-16.0, yc0 - 1.0, ZB), (0, 1, 0)),
                  "Counter": ((-16.0, yc1 + 1.5, ZB), (0, -1, 0)), "StairTop": ((sx1 - 1.0, (sy0 + sy1) / 2, Z_LOFT + 0.4), (1, 0, 0)),
                  "Spawn_Inside": ((0.0, 6.0, ZB), (0, -1, 0))})
    info.update(cols=cols, markers=marks, groups_doc=[
        "Aménagement fixe, commun aux 3 styles intérieurs : grand poêle de faïence crème (braises `Hearth_Fire` en Neon, "
        "repère `Hearth` pour la lueur et le son), conduit jusqu'aux combles, comptoir et étagères de l'accueil, escalier, "
        "3 lanternes.", "Le mobilier (tables, bancs, fauteuils…) vient des kits intérieurs B et C selon le style : "
        "`refuge_styles.json` → `interior`."])
    return info


# =========================================================================================================
# 5. RELAIS DES RAQUETTES : appentis contre le pignon gauche, comptoir de location, raquettes, batons, panneaux
def b_relay(a):
    info = common(a, 5, "relais des raquettes")
    xo, xw, xwr = -34.4, X0 - 0.4, X0 + 0.3
    ya, yb = -14.0, 6.0
    zf = 0.8
    for x in (xo, -30.6, xw - 0.4):
        a.bx("Timber", (x - 0.3, ya, 0.0), (x + 0.3, yb, zf - 0.2), grain=(0, 1, 0))
    for i in range(int((xw - xo + 0.6) / 0.8)):
        x = xo - 0.6 + i * 0.8
        a.bx("WoodLight", (x + 0.03, ya, zf - 0.2), (x + 0.77, yb, zf), grain=(0, 1, 0))
    posts = (-13.4, -4.0, 5.4)
    for y in posts:
        C.log_seg(a, "WoodLight", (xo, y, zf), (xo, y, 9.4), 0.45)
    C.log_seg(a, "WoodLight", (xo, ya - 0.8, 9.85), (xo, yb + 0.8, 9.85), 0.5)
    # toit en appentis : du mur (13,4) aux poteaux (10,35), debord 1,2
    zw, zo = 13.4, 10.35
    tp = (zw - zo) / (xwr - xo)
    xe = xo - 1.2
    ze = zo - 1.2 * tp
    pts = [(xwr, ya - 0.9, zw), (xwr, yb + 0.9, zw), (xe, yb + 0.9, ze), (xe, ya - 0.9, ze)]
    C.quad_slab(a, "WoodLight", pts, 0.5, grain=(0, 1, 0))
    th = 0.5 / math.cos(math.atan(tp))
    C.quad_slab(a, "Snow", [(x, y, z + th) for x, y, z in pts[:2]] + [(xe - 0.15, yb + 0.85, ze + th - 0.1),
                                                                      (xe - 0.15, ya - 0.85, ze + th - 0.1)],
                0.75, bevel=0.2, smooth=True)
    a.bx("Timber", (xe - 0.12, ya - 0.95, ze - 0.45), (xe + 0.25, yb + 0.95, ze + 0.15), grain=(0, 1, 0))
    for y in posts:
        a.beam("Timber", (xo, y, 10.3), (xwr, y, zw - 0.1), 0.45, 0.6)
    V.icicles_y(a, ya - 0.5, yb + 0.5, xe + 0.05, ze - 0.05, 9, hmax=1.1, seed=2)
    # comptoir de location
    a.bx("WoodDark", (-33.4, -11.0, zf), (-32.6, -4.5, zf + 3.3), grain=(0, 0, 1))
    a.bx("Timber", (-32.6, -11.0, zf), (-31.6, -4.5, zf + 3.3))
    a.bx("WoodLight", (-33.7, -11.3, zf + 3.3), (-31.4, -4.2, zf + 3.6), grain=(0, 1, 0))
    for i, y in enumerate((-10.0, -7.8, -5.6)):
        C.snowshoe(a, (-32.5, y, zf + 3.72), ang=R(90 + 6 * i), s=0.85)
    # ratelier mural de raquettes (contre les rondins du pignon)
    xr = X0 - 0.15
    for z in (4.2, 5.8):
        a.bx("Timber", (xr - 0.3, -3.0, z - 0.15), (xr, 5.6, z + 0.15), grain=(0, 1, 0))
    for i in range(7):
        y = -2.2 + i * 1.2
        C.snowshoe(a, (xr - 0.45, y, 5.0), ang=R(90), tilt=R(90), s=0.8)
    for i in range(6):                                    # batons appuyes contre le mur
        y = -10.5 + i * 0.5
        a.beam("Timber", (xr - 1.2 - 0.05 * i, y, zf), (xr - 0.2, y + 0.1, zf + 6.0), 0.12, 0.12)
        a.cyl("Iron", 0.32, 0.06, (xr - 1.1 - 0.05 * i, y, zf + 0.6), rot=(0, R(10), 0), seg=6)
    # banc en rondin
    C.log_seg(a, "WoodLight", (-28.2, -13.0, zf + 1.6), (-28.2, -12.0 + 6.0, zf + 1.6), 0.45)
    for y in (-12.4, -6.6):
        a.cyl("Bark", 0.45, 1.3, (-28.2, y, zf), seg=8)
    # enseigne suspendue VIERGE (face vers -X), lanterne sur le poteau avant
    g = a.group
    a.group = "Sign"
    a.bx("WoodLight", (xo - 0.75, -6.6, 6.0), (xo - 0.5, -1.4, 7.6), grain=(0, 1, 0))
    a.group = g
    a.bx("Snow", (xo - 0.8, -6.65, 7.6), (xo - 0.45, -1.35, 7.78), bevel=0.05, smooth=True)
    for y in (-6.0, -2.0):
        a.beam("Iron", (xo - 0.62, y, 7.6), (xo - 0.62, y, 9.4), 0.06, 0.06)
    lc = V.lantern(a, (xo - 0.9, 5.4, 7.2), s=0.8)
    a.beam("Iron", (xo - 0.3, 5.4, 8.5), (xo - 0.9, 5.4, 8.5), 0.08, 0.08)
    # poteau directionnel du depart (planches flechees VIERGES)
    C.log_seg(a, "WoodLight", (-32.5, 10.5, 0.0), (-32.5, 10.5, 7.2), 0.3)
    a.cone("Snow", 0.4, 0.4, (-32.5, 10.5, 7.2), seg=8)
    a.group = "Arrow"
    for k, (z, ang) in enumerate(((5.8, 120.0), (4.6, 235.0))):
        a.prism("WoodLight", [(-0.2, -0.4), (2.6, -0.4), (3.1, 0.0), (2.6, 0.4), (-0.2, 0.4)], 0.18,
                (-32.5, 10.5, z), rot=(0, 0, R(ang)))
    a.group = None
    cols = V.Cols()
    cols.add("Deck", (xo - 0.6, ya, 0.0), (xw, yb, zf))
    for i, y in enumerate(posts):
        cols.add(f"Post_{i + 1}", (xo - 0.45, y - 0.45, zf), (xo + 0.45, y + 0.45, 9.4))
    cols.add("Counter", (-33.7, -11.3, zf), (-31.4, -4.2, zf + 3.6))
    cols.add("Bench", (-28.7, -13.0, zf), (-27.7, -6.0, zf + 2.05))
    hl = math.hypot(xwr - xe, zw - ze)
    cols.add_c("Roof", ((xwr + xe) / 2, (ya + yb) / 2, (zw + ze) / 2 + 0.5), (hl, yb - ya + 1.8, 0.8),
               roty=-math.atan(tp))
    marks = {"Clerk": ((-30.0, -7.8, zf), (-1, 0, 0)), "Queue": ((-36.0 + 0.8, -7.8, 0.0), (1, 0, 0)),
             "Trailhead": ((-34.0, 13.0, 0.0), (-0.7, 0.7, 0)), "Sign": ((xo - 0.8, -4.0, 6.8), (-1, 0, 0)),
             "Lights_1": (lc, None), "Rack": ((xr - 0.5, 1.4, 5.0), (-1, 0, 0))}
    info.update(cols=cols, markers=marks, groups_doc=[
        "`Sign` (enseigne suspendue) et `Arrow` (2 planches fléchées) : VIERGES, textes posés par le jeu.",
        "Raquettes de bois tressé (cadre `Timber`, tressage `Rope`) : 7 au râtelier mural, 3 sur le comptoir. Repères "
        "`Clerk` (loueur), `Queue` (file des randonneurs), `Trailhead` (départ du sentier en raquettes)."])
    return info


# =========================================================================================================
# 6. CHENIL : 4 niches, ligne d'attache, gamelles, traineau a siege rouge, panneau VIERGE (planche 41)
def niche(a, x, y):
    """Niche de 3,6 x 3,2, porte ronde vers -X, toit a pignon enneige (faitage le long de X)."""
    hx, hy = 1.8, 1.6
    for xx in (x - hx + 0.3, x + hx - 0.3):
        a.bx("Timber", (xx - 0.2, y - hy, 0.0), (xx + 0.2, y + hy, 0.35), grain=(0, 1, 0))
    a.bx("WoodLight", (x - hx, y - hy, 0.35), (x + hx, y + hy, 2.9), grain=(0, 1, 0))
    for side in ("L", "R"):
        C.plank_gable(a, side, x - hx if side == "L" else x + hx, y, hy, 2.9, 38.0, t=0.2, key="WoodLight")
    C.gable_roof(a, "X", x - hx, x + hx, y, hy, 2.9, 38.0, ov_e=0.45, ov_g=0.45, th=0.22, snow=0.4, deck="Timber",
                 ice_n=3, seed=int(y))
    a.cyl("Timber", 0.95, 0.12, (x - hx - 0.06, y, 1.45), rot=(0, R(90), 0), seg=10, base=False)
    a.cyl("Rubber", 0.78, 0.16, (x - hx - 0.05, y, 1.45), rot=(0, R(90), 0), seg=10, base=False)
    a.bx("Straw", (x - hx - 0.7, y - 0.7, 0.0), (x - hx + 0.1, y + 0.7, 0.2), bevel=0.06)
    a.cyl("Steel", 0.42, 0.28, (x - hx - 1.6, y + 1.1, 0.0), r2=0.5, seg=8)


def sled(a, x, y):
    """Traineau de balade (planche 41) : patins releves, ridelles, siege de toile rouge, arceau de conduite ; vers +Y."""
    for sx in (-1, 1):
        xx = x + sx * 1.0
        a.beam("WoodLight", (xx, y - 3.0, 0.12), (xx, y + 2.6, 0.12), 0.18, 0.2)
        a.beam("WoodLight", (xx, y + 2.6, 0.12), (xx, y + 3.4, 0.9), 0.18, 0.2)
        a.beam("WoodLight", (xx, y + 3.4, 0.9), (xx, y + 3.2, 1.5), 0.16, 0.18)
        for yy in (-2.2, -0.4, 1.4):
            a.bx("WoodLight", (xx - 0.08, y + yy - 0.08, 0.2), (xx + 0.08, y + yy + 0.08, 1.2))
        a.beam("WoodLight", (xx, y - 2.6, 1.25), (xx, y + 2.0, 1.25), 0.14, 0.14)
        a.beam("WoodLight", (xx, y - 2.7, 1.2), (xx, y - 2.7, 3.6), 0.16, 0.16)
    for i in range(6):
        yy = y - 2.4 + i * 0.8
        a.bx("WoodLight", (x - 1.05, yy, 0.75), (x + 1.05, yy + 0.6, 0.88), grain=(1, 0, 0))
    a.beam("WoodLight", (x - 1.0, y - 2.7, 3.6), (x + 1.0, y - 2.7, 3.6), 0.16, 0.16)
    C.quad_slab(a, "Fabric", [(x - 0.95, y - 2.55, 0.9), (x + 0.95, y - 2.55, 0.9), (x + 0.95, y - 2.55, 3.1),
                              (x - 0.95, y - 2.55, 3.1)], 0.12, up=(0, 1, 0))
    C.quad_slab(a, "Fabric", [(x - 0.95, y - 2.5, 0.9), (x + 0.95, y - 2.5, 0.9), (x + 0.95, y + 1.0, 0.9),
                              (x - 0.95, y + 1.0, 0.9)], 0.15)
    a.bx("Snow", (x - 0.9, y + 1.1, 0.88), (x + 0.9, y + 2.2, 1.05), bevel=0.06, smooth=True)


def b_kennel(a):
    info = common(a, 6, "chenil")
    ys = (-23.0, -16.5, -10.0, -3.5)
    for y in ys:
        niche(a, 33.4, y)
    xl = 29.6
    pys = (-25.5, -17.0, -8.5, 0.0, 6.0)
    for y in pys:
        C.log_seg(a, "WoodLight", (xl, y, 0.0), (xl, y, 3.2), 0.24, seg=10)
        a.cone("Snow", 0.3, 0.25, (xl, y, 3.2), seg=8)
    for y0_, y1_ in zip(pys[:-1], pys[1:]):
        pts = [Vector((xl, y0_ + (y1_ - y0_) * t, 2.7 - 0.5 * 4 * t * (1 - t))) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        for p, q in zip(pts[:-1], pts[1:]):
            a.beam("Rope", tuple(p), tuple(q), 0.08, 0.08)
    sled(a, 31.2, 6.4)
    sign = V.sign_board(a, (33.6, 9.6, 3.6), 3.6, 1.7, t=0.25, snow=True)
    for sx in (-1, 1):
        C.log_seg(a, "WoodLight", (33.6 + sx * 1.95, 9.6, 0.0), (33.6 + sx * 1.95, 9.6, 4.8), 0.22)
        a.cone("Snow", 0.28, 0.22, (33.6 + sx * 1.95, 9.6, 4.8), seg=8)
    a.cyl("WoodDark", 0.8, 2.0, (35.0, -26.8, 0.0), seg=10)                 # tonneau de croquettes
    for z in (0.35, 1.6):
        a.cyl("Iron", 0.83, 0.12, (35.0, -26.8, z), seg=10)
    a.cyl("Snow", 0.72, 0.18, (35.0, -26.8, 2.0), r2=0.5, seg=10)
    a.bx("Straw", (27.8, -27.2, 0.0), (30.6, -25.6, 1.3), bevel=0.12)       # botte de paille
    a.bx("Snow", (27.9, -27.1, 1.3), (30.5, -25.7, 1.45), bevel=0.06, smooth=True)
    cols = V.Cols()
    for i, y in enumerate(ys):
        cols.add(f"Niche_{i + 1}", (33.4 - 1.8, y - 1.6, 0.0), (33.4 + 1.8, y + 1.6, 4.3))
    cols.add("Sled", (30.0, 3.4, 0.0), (32.4, 9.8, 1.4))
    cols.add("Sign", (31.6, 9.35, 0.0), (35.6, 9.85, 4.8))
    cols.add("Barrel", (34.2, -27.6, 0.0), (35.8, -26.0, 2.0))
    cols.add("Straw", (27.8, -27.2, 0.0), (30.6, -25.6, 1.3))
    for i, y in enumerate(pys):
        cols.add(f"Stake_{i + 1}", (xl - 0.25, y - 0.25, 0.0), (xl + 0.25, y + 0.25, 3.2))
    # Reperes des chiens (lot des chiens de traineau, model_sled_dogs.py, 2026-12-09) : pivot du chien au sol au centre de
    # son emprise. Dog_1 a Dog_4 devant les portes (vers -X ; assis a 30,5 : oreilles derriere la corde ; couches a 29,95 :
    # sous la corde) ; Dog_5 a Dog_8 entre la ligne d'attache et les niches, dans les intervalles, tournes vers le traineau.
    dogs = [((30.5, -23.3), (-1, 0, 0)), ((29.95, -15.6), (-1, 0, 0)), ((30.5, -10.3), (-1, 0, 0)), ((29.95, -3.8), (-1, 0, 0)),
            ((30.4, -19.5), (0, 1, 0)), ((30.4, -13.0), (0, 1, 0)), ((30.4, -6.75), (0, 1, 0)), ((30.4, 0.75), (0, 1, 0))]
    marks = {f"Dog_{i + 1}": ((x, y, 0.0), look) for i, ((x, y), look) in enumerate(dogs)}
    marks.update({"Sled": ((31.2, 6.4, 0.0), (0, 1, 0)), "RideStart": ((31.2, 14.0, 0.0), (0, 1, 0)),
                  "Musher": ((33.6, 3.0, 0.0), (0, 1, 0)), "Sign": ((33.6, 9.85, 3.6), (0, 1, 0))})
    info.update(cols=cols, markers=marks, groups_doc=[
        "Chiens : modèles `MET_Animal_SledDog_{Lying,Sitting,Standing}` (fiche `import-sled-dogs-2026-12-09.md`), posés par "
        "le code aux repères `Dog_1` à `Dog_8` (`PivotTo` du repère) : 4 devant les portes (assis, couché, assis, couché), "
        "4 entre la ligne d'attache et les niches, tournés vers le traîneau (debout, assis, debout, couché).",
        "`Sign` : panneau VIERGE des balades (planche 41 : « Balades en traîneau » et prix posés par SurfaceGui).",
        "Repères `Sled` (traîneau de balade), `RideStart` (départ vers le village), `Musher` (meneur)."])
    return info


# =========================================================================================================
# 7. SENTIER RAPIDE : poteau sculpte a lanterne et planche flechee, anneau de Lueur au pied (modele autonome)
def b_trailpost(a):
    a.cyl("Stone", 1.5, 0.7, (0, 0, 0), seg=10, r2=1.3)
    a.cyl("Snow", 1.32, 0.16, (0, 0, 0.7), r2=1.0, seg=10)
    a.group = "Glow"
    a.cyl("Glow", 2.5, 0.08, (0, 0, 0.0), seg=20, r2=2.4)
    a.group = None
    a.cyl("Stone", 2.35, 0.1, (0, 0, 0.0), seg=20)
    C.log_seg(a, "WoodLight", (0, 0, 0.7), (0, 0, 9.0), 0.42, seg=10)
    for z in (2.2, 5.6, 8.4):
        a.cyl("Timber", 0.5, 0.35, (0, 0, z), seg=10)
    a.cone("Timber", 0.62, 0.9, (0, 0, 9.0), seg=8)
    a.cone("Snow", 0.5, 0.5, (0, 0, 9.35), seg=8)
    a.group = "Sign"
    a.prism("WoodLight", [(-0.3, -0.55), (3.2, -0.55), (3.9, 0.0), (3.2, 0.55), (-0.3, 0.55)], 0.2, (0.3, 0, 6.9))
    a.group = None
    a.bx("Snow", (0.2, -0.12, 7.45), (3.3, 0.12, 7.58), bevel=0.04, smooth=True)
    a.beam("Iron", (-0.35, 0, 7.6), (-1.6, 0, 7.6), 0.1, 0.1)
    lc = V.lantern(a, (-1.6, 0, 5.75), s=0.9)
    a.beam("Iron", (-1.6, 0, 7.15), (-1.6, 0, 7.6), 0.06, 0.06)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Post", (-0.5, -0.5, 0.0), (0.5, 0.5, 9.0))
    cols.add("Base", (-1.5, -1.5, 0.0), (1.5, 1.5, 0.7))
    return dict(cols=cols, markers={"Teleport": ((0, 3.2, 0.0), (0, 1, 0)), "Light": (lc, None),
                                    "Sign": ((2.0, 0.12, 6.9), (0, 1, 0))},
                attrs={"ChaletId": "\"Refuge\"", "Piece": 7}, groups_doc=[
        "Morceau 7 = **deux copies** de ce modèle : une au repère `TrailPost` du refuge (morceau 1), une près du grand "
        "chalet (place à choisir par le Lead) ; le chalet du lac gelé en ajoute une 3e (son morceau 6).",
        "`Glow_Glow` : anneau de Lueur au sol (Neon #6FD0FF, la couleur de guidage) ; repère `Teleport` = où l'avatar "
        "arrive ; `Sign` : planche fléchée VIERGE (nom de la destination posé par le jeu)."])


def b_logpile(a):
    """Tas de rondins du chantier (repere Piles_1 du morceau 1) : 9 grumes ecorcees, cales, neige."""
    rows = ((-1.2, 0.0, 0.62), (0.0, 0.0, 0.62), (1.2, 0.0, 0.62), (-0.6, 0.0, 1.66), (0.6, 0.0, 1.66), (0.0, 0.0, 2.7))
    k = 0
    for xo in (-0.0,):
        for x, _, z in rows:
            L = 13.0 + 0.6 * ((k * 37) % 5) / 5
            C.log_seg(a, "WoodLight", (-L / 2 + 0.2 * (k % 3), x * 1.0, z), (L / 2 + 0.2 * (k % 3), x * 1.0, z), 0.6)
            k += 1
    for x in (-4.5, 4.5):
        a.bx("Timber", (x - 0.3, -2.0, 0.0), (x + 0.3, 2.0, 0.3))
    a.bx("Snow", (-6.0, -0.5, 3.05), (6.0, 0.5, 3.35), bevel=0.12, smooth=True)
    S.center_box(a)
    cols = V.Cols()
    cols.add("Pile", (-6.8, -1.9, 0.0), (6.8, 1.9, 3.3))
    return dict(cols=cols, markers={}, attrs={"ChaletId": "\"Refuge\""}, groups_doc=[
        "Pose au repère `Piles_1` du morceau 1, retiré avec les échafaudages à l'achat du morceau 3."])


# =========================================================================================================
# HABILLAGES DE STYLE (memes repere et CFrame que les morceaux)
def hide_pelt(a, c, w, h, face="F", plane=Y1, key="Hide"):
    """Peau tendue sur un cadre de perches (face avant vers l'exterieur du mur)."""
    s, z = c
    pts = []
    for i in range(14):
        t = 2 * math.pi * i / 14
        rr = 1.0 + 0.22 * math.cos(4 * t)          # 4 pattes
        pts.append((s + w / 2 * rr * math.cos(t), z + h / 2 * rr * math.sin(t)))
    b = a.bm(key)
    vs = [b.verts.new(V.wp(face, plane, ps, 0.42, pz)) for ps, pz in pts]
    vb = [b.verts.new(V.wp(face, plane, ps, 0.36, pz)) for ps, pz in pts]
    b.faces.new(vs)
    b.faces.new(list(reversed(vb)))
    for i in range(14):
        j = (i + 1) % 14
        b.faces.new((vs[i], vs[j], vb[j], vb[i]))
    for s0, z0, s1, z1 in ((s - w * 0.65, z - h * 0.65, s + w * 0.65, z - h * 0.65), (s - w * 0.65, z + h * 0.65, s + w * 0.65, z + h * 0.65),
                           (s - w * 0.65, z - h * 0.75, s - w * 0.65, z + h * 0.75), (s + w * 0.65, z - h * 0.75, s + w * 0.65, z + h * 0.75)):
        a.beam("Bark", tuple(V.wp(face, plane, s0, 0.5, z0)), tuple(V.wp(face, plane, s1, 0.5, z1)), 0.16, 0.16)


def oil_lamp(a, p, hook=True):
    """Lanterne a petrole (tempete) : reservoir, verre (Light), chapeau, anse ; p = point d'accroche."""
    x, y, z = p
    zb = z - 2.1
    a.cyl("Iron", 0.42, 0.35, (x, y, zb), seg=8)
    a.group = "Lamp"
    a.cyl("Light", 0.3, 0.85, (x, y, zb + 0.35), r2=0.24, seg=8)
    a.group = None
    for k in range(4):
        ang = k * math.pi / 2 + math.pi / 4
        a.beam("Iron", (x + 0.36 * math.cos(ang), y + 0.36 * math.sin(ang), zb + 0.3),
               (x + 0.3 * math.cos(ang), y + 0.3 * math.sin(ang), zb + 1.25), 0.05, 0.05)
    a.cone("Iron", 0.42, 0.4, (x, y, zb + 1.2), seg=8)
    a.beam("Iron", (x - 0.4, y, zb + 1.45), (x, y, z), 0.05, 0.05)
    a.beam("Iron", (x + 0.4, y, zb + 1.45), (x, y, z), 0.05, 0.05)
    return (x, y, zb + 0.8)


def antlers(a, c, face="F", plane=19.0, s=1.0):
    sc, zc = c
    a.prism("Bone", [(-0.5, -0.4), (0.5, -0.4), (0.35, 0.5), (-0.35, 0.5)], 0.35, tuple(V.wp(face, plane, sc, 0.2, zc)))
    for sx in (-1, 1):
        p0 = V.wp(face, plane, sc + sx * 0.35, 0.3, zc + 0.3)
        p1 = V.wp(face, plane, sc + sx * 1.6 * s, 0.4, zc + 1.4 * s)
        p2 = V.wp(face, plane, sc + sx * 2.3 * s, 0.4, zc + 3.0 * s)
        p3 = V.wp(face, plane, sc + sx * 1.9 * s, 0.4, zc + 4.2 * s)
        for q0, q1 in ((p0, p1), (p1, p2), (p2, p3)):
            a.beam("Bone", tuple(q0), tuple(q1), 0.2, 0.2)
        for q, d in ((p1, (0.5, 1.2)), (p2, (-0.6, 1.0)), (p2, (0.7, 0.9))):
            e = V.wp(face, plane, q.x if face in "FB" else q.y, 0.4, q.z)
            tip = V.wp(face, plane, (q.x if face in "FB" else q.y) + sx * d[0] * s, 0.4, q.z + d[1] * s)
            a.beam("Bone", tuple(e), tuple(tip), 0.14, 0.14)


def b_style_trapper(a):
    info = common(a, 0, "style trappeur")
    info["attrs"] = {"ChaletId": "\"Refuge\"", "Style": "\"Trapper\""}
    hide_pelt(a, (-6.6, 8.2), 3.4, 4.2)
    hide_pelt(a, (6.6, 8.2), 3.4, 4.2)
    hide_pelt(a, (-8.0, 18.4), 2.8, 3.4)
    # peaux suspendues a la poutre du porche
    for x in (-7.0, -5.6, 5.8, 7.2):
        C.quad_slab(a, "Fur", [(x - 0.6, 18.4, 11.5), (x + 0.6, 18.4, 11.5), (x + 0.5, 18.4, 8.6), (x - 0.5, 18.4, 8.6)],
                    0.12, up=(0, 1, 0))
        a.beam("Iron", (x, 18.45, 11.55), (x, 18.45, 11.65), 0.05, 0.3)
    # bois de cerf sur le pignon du porche
    antlers(a, (0.0, 17.6), plane=18.85 + 0.25, s=0.9)
    # lanternes a petrole : poteaux du porche et angles de la facade
    lamps = {}
    for i, (x, y) in enumerate(((-10.4, 19.2), (10.4, 19.2))):
        a.beam("Iron", (x, 18.85, 11.2), (x, y, 11.2), 0.08, 0.08)
        lamps[f"Lamp_{i + 1}"] = (oil_lamp(a, (x, y, 11.2)), None)
    for i, sx in enumerate((-1, 1)):
        x = sx * (X1 - 0.8)
        a.beam("Iron", (x, Y1, 10.6), (x, Y1 + 1.0, 10.6), 0.08, 0.08)
        lamps[f"Lamp_{i + 3}"] = (oil_lamp(a, (x, Y1 + 1.0, 10.6)), None)
    # raquettes anciennes croisees, banc a fourrure, tonneau, bois empile contre la facade
    for sx, ang in ((1, 25.0), (1, -25.0)):
        C.snowshoe(a, (sx * 8.0, Y1 + 0.5, 18.2), ang=R(ang), tilt=R(90), s=0.95)
    C.log_seg(a, "WoodLight", (-7.0, 14.4, ZB + 1.5), (-4.6, 14.4, ZB + 1.5), 0.42)
    for x in (-6.6, -5.0):
        a.cyl("Bark", 0.42, 1.1, (x, 14.4, ZB), seg=8)
    C.quad_slab(a, "Fur", [(-6.8, 13.8, ZB + 1.95), (-4.8, 13.8, ZB + 1.95), (-4.8, 15.1, ZB + 1.95), (-6.8, 15.1, ZB + 1.95)],
                0.14, bevel=0.06, smooth=True)
    a.cyl("WoodDark", 0.75, 2.0, (5.4, 14.6, ZB), seg=10)
    for z in (0.3, 1.6):
        a.cyl("Iron", 0.78, 0.12, (5.4, 14.6, ZB + z), seg=10)
    C.quad_slab(a, "Fur", [(4.7, 13.9, ZB + 2.0), (6.1, 13.9, ZB + 2.0), (6.1, 15.3, ZB + 2.0), (4.7, 15.3, ZB + 2.0)],
                0.12, bevel=0.05, smooth=True)
    V.firewood(a, -19.0, Y1 + 1.3, 0.0, length=6.0, rows=4, axis="X")
    V.firewood(a, 19.0, Y1 + 1.3, 0.0, length=6.0, rows=4, axis="X")
    cols = V.Cols()
    cols.add("Bench", (-7.0, 13.9, ZB), (-4.6, 14.9, ZB + 1.95))
    cols.add("Barrel", (4.6, 13.8, ZB), (6.2, 15.4, ZB + 2.0))
    for sx in (-1, 1):
        cols.add("Wood_" + ("L" if sx < 0 else "R"), (sx * 19.0 - 3.0, Y1 + 0.5, 0.0), (sx * 19.0 + 3.0, Y1 + 2.1, 2.6))
    info.update(cols=cols, markers=lamps, groups_doc=[
        "Habillage du style « Cabane de trappeur » : 3 peaux tendues sur cadres de perches (`Hide`), 4 peaux suspendues "
        "au porche et 2 jetées (`Fur`), bois de cerf sur le pignon du porche (`Bone`), 4 lanternes à pétrole (verre `Lamp_Light`, "
        "repères `Lamp_1` à `Lamp_4`), raquettes anciennes croisées, banc en rondin, tonneau, 2 piles de bois.",
        "Se combine avec la palette « Trapper » (rondins grisés, bois brut sombre, volets presque noirs)."])
    return info


def carved_board(a, x, y, z, along_x, key="WoodLight"):
    prof = [(-0.45, 0.0), (0.45, 0.0), (0.45, 1.0), (0.2, 1.45), (0.45, 1.9), (0.45, 2.8), (-0.45, 2.8), (-0.45, 1.9),
            (-0.2, 1.45), (-0.45, 1.0)]
    a.prism(key, prof, 0.18, (x, y, z), rot=(0, 0, 0 if along_x else R(90)))


def b_style_lodge(a):
    info = common(a, 0, "style grand lodge")
    info["attrs"] = {"ChaletId": "\"Refuge\"", "Style": "\"GrandLodge\"", "RoofLift": LIFT}
    zt = Z_ROOF
    bay = (-8.4, 8.4, zt + 0.6, zt + LIFT)
    op = {"F": [bay] + [(s - 1.8, s + 1.8, 25.2, 30.0) for s in (-21, -15, 15, 21)],
          "B": [(s - 1.8, s + 1.8, 25.2, 30.0) for s in (-18, -6, 6, 18)],
          "L": [(s - 1.8, s + 1.8, 24.6, 29.4) for s in (-13, 5)],
          "R": [(s - 1.8, s + 1.8, 24.6, 29.4) for s in (-13, 5)]}
    a.group = "Logs"
    snapped = C.log_walls(a, X0, X1, Y0, Y1, ZB, SP, RL, NC, NC + 8, op, seed=9)
    a.group = None
    for y0_, y1_ in ((Y1 - WT, Y1), (Y0, Y0 + WT)):
        a.bx("Timber", (X0 - 0.6, y0_, H_EAVE + LIFT - 0.2), (X1 + 0.6, y1_, Z_ROOF + LIFT), grain=(1, 0, 0))
    bay_s = None
    for side, lst in snapped.items():
        for s0, s1, z0, z1 in lst:
            if side == "F" and s1 - s0 > 10.0:
                bay_s = (s0, s1, z0, z1)
                continue
            C.open_frame(a, side, PLANE[side], WT, s0, s1, z0, z1, kind="window")
    # grande baie : meneaux, traverse, vitrage sur toute la hauteur de l'etage
    s0, s1, z0, z1 = bay_s
    C.open_frame(a, "F", Y1, WT, s0, s1, z0, z1, kind="window", cross=False)
    for k in range(1, 5):
        s = s0 + (s1 - s0) * k / 5
        V.fbox(a, "Timber", "F", Y1, s - 0.15, s + 0.15, -0.45, -0.75, z0, z1, grain="z")
    V.fbox(a, "Timber", "F", Y1, s0, s1, -0.45, -0.75, z0 + 5.6, z0 + 5.9)
    # conduit de la cheminee dans l'etage ajoute (relie le poele au toit souleve)
    a.bx("Stone", (CHIM[0] - 1.3, CHIM[1] - 1.3, 26.0), (CHIM[0] + 1.3, CHIM[1] + 1.3, 26.0 + LIFT + 0.4))
    # balcon tout autour, a 24 (plancher), consoles, garde-corps a planches decoupees (facade et cotes), lisses au fond
    zf = zt + 0.6
    dpt = 3.2
    bx0, bx1, by0, by1 = X0 - dpt, X1 + dpt, Y0 - dpt, Y1 + dpt
    for (p, q) in (((bx0, Y1), (bx1, by1)), ((bx0, by0), (bx1, Y0)), ((bx0, Y0), (X0, Y1)), ((X1, Y0), (bx1, Y1))):
        along_x = (q[0] - p[0]) > (q[1] - p[1])
        a.bx("WoodLight", (p[0], p[1], zf - 0.4), (q[0], q[1], zf), grain=(1, 0, 0) if along_x else (0, 1, 0))
    for p, q in (((bx0, by1 - 0.3), (bx1, by1)), ((bx0, by0), (bx1, by0 + 0.3)), ((bx0, by0), (bx0 + 0.3, by1)),
                 ((bx1 - 0.3, by0), (bx1, by1))):
        a.bx("Timber", (p[0], p[1], zf - 0.9), (q[0], q[1], zf - 0.4))
    for i in range(13):
        x = X0 + 2.0 + i * 4.0
        for y_in, y_out in ((Y1, by1 - 0.3), (Y0, by0 + 0.3)):
            a.beam("Timber", (x, y_in, zf - 0.9), (x, y_out, zf - 0.9), 0.5, 0.6)
            a.beam("Timber", (x, y_in, zf - 3.2), (x, (y_in + y_out) / 2, zf - 1.1), 0.35, 0.35)
    for j in range(8):
        y = Y0 + 2.0 + j * 4.3
        for x_in, x_out in ((X0, bx0 + 0.3), (X1, bx1 - 0.3)):
            a.beam("Timber", (x_in, y, zf - 0.9), (x_out, y, zf - 0.9), 0.5, 0.6)
    step = 1.25
    nfx = int((bx1 - bx0 - 0.8) / step)
    for i in range(nfx):
        carved_board(a, bx0 + 0.6 + (i + 0.5) * (bx1 - bx0 - 1.2) / nfx, by1 - 0.5, zf, True)
    nfy = int((by1 - by0 - 1.2) / step)
    for sx_, xx in ((-1, bx0 + 0.5), (1, bx1 - 0.5)):
        for i in range(nfy):
            carved_board(a, xx, by0 + 0.6 + (i + 0.5) * (by1 - by0 - 1.2) / nfy, zf, False)
    for z in (zf + 1.1, zf + 2.0):
        a.bx("Timber", (bx0 + 0.3, by0 + 0.35, z), (bx1 - 0.3, by0 + 0.65, z + 0.25), grain=(1, 0, 0))
    rails = (((bx0 + 0.2, by1 - 0.8), (bx1 - 0.2, by1 - 0.2)), ((bx0 + 0.2, by0 + 0.2), (bx1 - 0.2, by0 + 0.8)),
             ((bx0 + 0.2, by0 + 0.2), (bx0 + 0.8, by1 - 0.2)), ((bx1 - 0.8, by0 + 0.2), (bx1 - 0.2, by1 - 0.2)))
    for p, q in rails:
        along_x = (q[0] - p[0]) > (q[1] - p[1])
        a.bx("WoodLight", (p[0], p[1], zf + 2.8), (q[0], q[1], zf + 3.15), grain=(1, 0, 0) if along_x else (0, 1, 0))
        a.bx("Snow", (p[0] + 0.05, p[1] + 0.05, zf + 3.15), (q[0] - 0.05, q[1] - 0.05, zf + 3.35), bevel=0.06, smooth=True)
    for x, y in ((bx0 + 0.5, by0 + 0.5), (bx1 - 0.5, by0 + 0.5), (bx0 + 0.5, by1 - 0.5), (bx1 - 0.5, by1 - 0.5)):
        a.bx("Timber", (x - 0.35, y - 0.35, zf - 0.9), (x + 0.35, y + 0.35, zf + 3.5))
    cols = V.Cols()
    cols.add("Wall_F", (X0, Y1 - WT, zt), (X1, Y1, zt + LIFT))
    cols.add("Wall_B", (X0, Y0, zt), (X1, Y0 + WT, zt + LIFT))
    cols.add("Wall_L", (X0, Y0, zt), (X0 + WT, Y1, zt + LIFT))
    cols.add("Wall_R", (X1 - WT, Y0, zt), (X1, Y1, zt + LIFT))
    cols.add("Floor_Up", (X0 + WT, Y0 + WT, zt - 0.2), (X1 - WT, Y1 - WT, zt + 0.2))
    cols.add("Bal_F", (bx0, Y1, zf - 0.9), (bx1, by1, zf))
    cols.add("Bal_B", (bx0, by0, zf - 0.9), (bx1, Y0, zf))
    cols.add("Bal_L", (bx0, Y0, zf - 0.9), (X0, Y1, zf))
    cols.add("Bal_R", (X1, Y0, zf - 0.9), (bx1, Y1, zf))
    for nm, (p, q) in zip(("Rail_F", "Rail_B", "Rail_L", "Rail_R"), rails):
        cols.add(nm, (p[0], p[1], zf), (q[0], q[1], zf + 3.35))
    marks = {"BayGlow": ((0.0, Y1 - 0.6, zt + 5.0), (0, 1, 0)), "Balcony_F": ((0.0, Y1 + 1.6, zf), (0, 1, 0)),
             "Balcony_L": ((X0 - 1.6, YC, zf), (-1, 0, 0)), "Balcony_R": ((X1 + 1.6, YC, zf), (1, 0, 0))}
    info.update(cols=cols, markers=marks, groups_doc=[
        "Habillage du style « Grand lodge » : 8 rangs de rondins de plus (2e étage, même entailles que le morceau 2), "
        "**grande baie** de 16,8 × 8,4 en façade, balcon de 3,2 tout autour à 24 studs (planches découpées en façade et "
        "sur les côtés, lisses à l'arrière), consoles, conduit de cheminée de l'étage ajouté.",
        f"Attribut `RoofLift` = {LIFT} : le code soulève le morceau 3 (toit, lucarne, cheminée, `Smoke_1`) d'autant ; "
        "il revient à 0 avec les deux autres styles."])
    return info


# =========================================================================================================
# PALETTES DES STYLES (regles par nom de MeshPart ; la 1re regle qui correspond s'applique) et interieurs
EXT_STYLES = [
    dict(id="RusticLogs", name="Rondins bruts", free=True, overlay=None, roofLift=0, palette=[]),
    dict(id="Trapper", name="Cabane de trappeur", free=False, overlay=PFX + "Style_Trapper", roofLift=0, palette=[
        dict(match="_Logs_WoodLight", tint="7C6A58"),
        dict(match="_Shutters_Timber", color="2E241C"),
        dict(match="_Stone_", tint="8C8780"),
        dict(match="_WoodLight_", tint="9A8A78"),
        dict(match="_WoodDark_", tint="8A7A6A")]),
    dict(id="GrandLodge", name="Grand lodge", free=False, overlay=PFX + "Style_GrandLodge", roofLift=LIFT, palette=[
        dict(match="_Logs_WoodLight", tint="F4CB94"),
        dict(match="_Shutters_Timber", color="3C6B4E"),
        dict(match="_Stone_", tint="E8E2D6"),
        dict(match="_Timber_", color="5A3A24")]),
]


def it(asset, pos, rotz=0.0, recolor=None):
    folder, file = KIT_FBX[asset]
    return dict(asset=asset, fbx=f"assets/models/{folder}/{file}.fbx", pos=pos, rotz=rotz, recolor=recolor or {})


KIT_FBX = {n: ("kit_interior", n.replace("MET_KitIn_", "").lower()) for n in (
    "MET_KitIn_TableLong", "MET_KitIn_BenchLong", "MET_KitIn_Chandelier_Antler", "MET_KitIn_Lantern_Storm",
    "MET_KitIn_BootRack", "MET_KitIn_Skis_Wall", "MET_KitIn_Bookcase", "MET_KitIn_Buffet", "MET_KitIn_Sheepskin",
    "MET_KitIn_Armchair_Club", "MET_KitIn_Rug_8", "MET_KitIn_CoffeeTable", "MET_KitIn_Sofa_Plaid", "MET_KitIn_Chair_Inn",
    "MET_KitIn_FloorLamp", "MET_KitIn_Plant_Pot", "MET_KitIn_Frame_L")}
KIT_FBX["MET_KitV_Woodpile_4"] = ("kit_village", "woodpile_4")
KIT_FBX["MET_KitV_Plaid"] = ("kit_village", "plaid")
F0 = ZB
TH = F0 + 3.72          # dessus des tables longues
CH = Z_LOFT - 4.37      # pivot (bas) des lustres accroches aux solives


def tables_with_benches(x, y, recolor=None, chairs=False):
    out = [it("MET_KitIn_TableLong", (x, y, F0), 0, recolor)]
    if chairs:
        for xx in (x - 3.0, x, x + 3.0):
            out += [it("MET_KitIn_Chair_Inn", (xx, y - 2.7, F0), 0, recolor),
                    it("MET_KitIn_Chair_Inn", (xx, y + 2.7, F0), 180, recolor)]
    else:
        out += [it("MET_KitIn_BenchLong", (x, y - 2.7, F0), 0, recolor),
                it("MET_KitIn_BenchLong", (x, y + 2.7, F0), 180, recolor)]
    return out


BLOND = "F2DEC0"
INT_STYLES = [
    dict(id="CommonRoom", name="Salle commune", free=True, palette=[], items=(
        tables_with_benches(-14.0, 4.5) + tables_with_benches(-14.0, -6.5) + tables_with_benches(16.5, 4.0)
        + [it("MET_KitIn_Chandelier_Antler", (-14.0, 4.5, CH)), it("MET_KitIn_Chandelier_Antler", (-14.0, -6.5, CH)),
           it("MET_KitIn_Lantern_Storm", (16.5, 4.0, TH)),
           it("MET_KitIn_BootRack", (-8.0, Y1 - WT - 1.1, F0), 180), it("MET_KitIn_BootRack", (8.0, Y1 - WT - 1.1, F0), 180),
           it("MET_KitIn_Skis_Wall", (X0 + WT + 0.9, -8.0, F0), -90), it("MET_KitIn_Skis_Wall", (X0 + WT + 0.9, 2.0, F0), -90),
           it("MET_KitIn_Bookcase", (X1 - WT - 0.95, -8.0, F0), 90),
           it("MET_KitIn_Buffet", (-4.0, Y0 + WT + 1.2, F0), 0)])),
    dict(id="StoveCorner", name="Coin du poêle", free=False, palette=[], items=(
        [it("MET_KitIn_BenchLong", (CHIM[0], CHIM[1] + 5.4, F0), 180), it("MET_KitIn_BenchLong", (CHIM[0], CHIM[1] - 5.4, F0), 0),
         it("MET_KitIn_Sheepskin", (CHIM[0] - 2.0, CHIM[1] + 5.4, F0 + 1.85), 0),
         it("MET_KitIn_Sheepskin", (CHIM[0] + 2.2, CHIM[1] - 5.4, F0 + 1.85), 180),
         it("MET_KitIn_Armchair_Club", (CHIM[0] - 6.2, CHIM[1], F0), -90, {"LeatherTan": "6E4A30"}),
         it("MET_KitIn_Armchair_Club", (CHIM[0] + 6.6, CHIM[1] + 1.0, F0), 90, {"LeatherTan": "6E4A30"}),
         it("MET_KitV_Plaid", (CHIM[0] - 6.0, CHIM[1] + 0.9, F0 + 2.9), -90),
         it("MET_KitIn_Rug_8", (-13.0, 1.5, F0), 0), it("MET_KitIn_CoffeeTable", (-13.0, 1.5, F0), 0),
         it("MET_KitIn_Sofa_Plaid", (-13.0, 6.3, F0), 180), it("MET_KitIn_Armchair_Club", (-19.2, 1.5, F0), -90),
         it("MET_KitIn_Sheepskin", (-6.6, 1.5, F0 + 0.05), 90),
         it("MET_KitV_Woodpile_4", (X0 + WT + 1.1, -2.0, F0), -90, {"Snow": "4A3222"}),
         it("MET_KitV_Woodpile_4", (X0 + WT + 1.1, 3.0, F0), -90, {"Snow": "4A3222"}),
         it("MET_KitV_Woodpile_4", (CHIM[0] + 4.2, CHIM[1] - 2.6, F0), 0, {"Snow": "4A3222"}),
         it("MET_KitIn_Lantern_Storm", (-13.0, 1.5, F0 + 2.2)), it("MET_KitIn_Lantern_Storm", (CHIM[0] - 2.6, CHIM[1] + 3.2, F0)),
         it("MET_KitIn_Skis_Wall", (X0 + WT + 0.9, -9.0, F0), -90)]
        + tables_with_benches(16.5, 4.0, chairs=True) + [it("MET_KitIn_Lantern_Storm", (16.5, 4.0, TH)),
                                                        it("MET_KitIn_Buffet", (-4.0, Y0 + WT + 1.2, F0), 0)])),
    dict(id="Scandi", name="Scandinave clair", free=False,
         palette=[dict(match="_Floor_WoodDark", maps="WoodLight", tint=BLOND)], items=(
        [it("MET_KitIn_Rug_8", (-13.0, 1.0, F0), 0, {"RugRed": "E9E2D4", "Cushion": "C9BFAE"}),
         it("MET_KitIn_Sofa_Plaid", (-13.0, 5.6, F0), 180, {"LeatherTan": "ECE6DC", "Plaid": "D8D0C2", "PlaidDark": "B9AE9C",
                                                           "WoodDark": BLOND}),
         it("MET_KitIn_Sofa_Plaid", (-13.0, -3.6, F0), 0, {"LeatherTan": "ECE6DC", "Plaid": "D8D0C2", "PlaidDark": "B9AE9C",
                                                          "WoodDark": BLOND}),
         it("MET_KitIn_CoffeeTable", (-13.0, 1.0, F0), 0, {"WoodDark": BLOND, "WoodLight": BLOND}),
         it("MET_KitIn_Armchair_Club", (-19.4, 1.0, F0), -90, {"LeatherTan": "ECE6DC", "WoodDark": BLOND}),
         it("MET_KitIn_Sheepskin", (-6.8, 1.0, F0 + 0.05), 90), it("MET_KitIn_Sheepskin", (CHIM[0], CHIM[1] + 4.4, F0 + 0.05), 0),
         it("MET_KitIn_FloorLamp", (-19.2, 6.4, F0)), it("MET_KitIn_FloorLamp", (-6.8, -4.8, F0)),
         it("MET_KitIn_Plant_Pot", (X0 + WT + 2.2, Y1 - WT - 2.2, F0)), it("MET_KitIn_Plant_Pot", (X1 - WT - 2.2, Y1 - WT - 2.2, F0)),
         it("MET_KitIn_Plant_Pot", (-6.0, Y1 - WT - 2.2, F0)),
         it("MET_KitIn_Bookcase", (X1 - WT - 0.95, -8.0, F0), 90, {"WoodDark": BLOND, "WoodLight": BLOND, "Timber": "C8A882"}),
         it("MET_KitIn_Frame_L", (X0 + WT + 0.25, -9.0, F0 + 5.0), -90), it("MET_KitIn_Frame_L", (X0 + WT + 0.25, -5.6, F0 + 5.0), -90)]
        + tables_with_benches(16.5, 4.0, {"WoodDark": BLOND, "WoodLight": BLOND, "Timber": "C8A882"}, chairs=True)
        + [it("MET_KitIn_Lantern_Storm", (16.5, 4.0, TH))])),
]


# =========================================================================================================
SPECS = [
    dict(name=PFX + "01_Foundation", builder=b_foundation, budget=6000, file="refuge_01_foundation", short="1. Fondations"),
    dict(name=PFX + "02_LogWalls", builder=b_walls, budget=10000, file="refuge_02_logwalls", short="2. Murs en rondins"),
    dict(name=PFX + "03_Roof", builder=b_roof, budget=10000, file="refuge_03_roof", short="3. Toit et cheminée"),
    dict(name=PFX + "04_CommonRoom", builder=b_common_room, budget=6000, file="refuge_04_commonroom", short="4. Salle commune"),
    dict(name=PFX + "05_SnowshoeRelay", builder=b_relay, budget=5000, file="refuge_05_snowshoerelay",
         short="5. Relais des raquettes"),
    dict(name=PFX + "06_Kennel", builder=b_kennel, budget=6000, file="refuge_06_kennel", short="6. Chenil"),
    dict(name="MET_Chalet_TrailPost", builder=b_trailpost, budget=1500, file="chalet_trailpost", short="7. Poteau du sentier rapide"),
    dict(name=PFX + "LogPile", builder=b_logpile, budget=1500, file="refuge_logpile", short="Tas de rondins (chantier)"),
    dict(name=PFX + "Style_Trapper", builder=b_style_trapper, budget=6000, file="refuge_style_trapper",
         short="Habillage « Cabane de trappeur »"),
    dict(name=PFX + "Style_GrandLodge", builder=b_style_lodge, budget=10000, file="refuge_style_grandlodge",
         short="Habillage « Grand lodge »"),
]
for s_ in SPECS:
    s_["folder"] = "Buildings"
PIECES = [s_["name"] for s_ in SPECS[:6]]


# =========================================================================================================
# RENDUS
def render(sc, built, mdir):
    for b in built:
        mn, mx = V.bbox_studs(b["objs"], skip_anchor=True)
        print(f"TOP {b['spec']['name']} z_max={mx.z:.2f} x=[{mn.x:.2f} ; {mx.x:.2f}] y=[{mn.y:.2f} ; {mx.y:.2f}]", flush=True)
    by = {b["spec"]["name"]: b for b in built}
    allobjs = [o for b in built for o in b["objs"]]
    for b in built:
        C.base_materials(root, b["objs"])
    coll = bpy.data.collections.new("Preview")
    sc.collection.children.link(coll)
    gnd = K.add_ground(sc, 4000 * U, z=-0.01 * U)
    ref = V.person(coll, 0.0, 0.0)
    # 1) planche des modeles (chacun seul, avatar de 5 studs)
    tiles = S.render_tiles(sc, built, mdir, "rf_tmp", ref, res=(560, 430), samples=24)
    S.save_grid(tiles, 4, os.path.join(mdir, "refuge_sheet.png"))
    print("SHEET refuge_sheet.png", flush=True)
    for o in ref:
        o.hide_render = True
    # chantier : echafaudages et tas (reemploi du grand chalet + tas de rondins)
    cache = {}
    site = []
    sc_rel = "assets/models/buildings/summit_chalet_scaffold_a.fbx"
    pb_rel = "assets/models/buildings/summit_chalet_piles_b.fbx"
    for rel in (sc_rel, pb_rel):
        if os.path.exists(os.path.join(root, rel)):
            cache[rel] = C.import_piece(root, rel, coll)
    m1 = by[PIECES[0]]["info"]["markers"]
    for k in ("Scaffold_1", "Scaffold_2", "Scaffold_3", "Scaffold_4"):
        p, look = m1[k]
        rz = math.degrees(math.atan2(-look[0], look[1]))
        site += S.place_copy(cache.get(sc_rel, []), coll, p, rz)
    p, _ = m1["Piles_1"]
    site += S.place_copy(by[PFX + "LogPile"]["objs"], coll, p, 0.0)
    p, _ = m1["Piles_2"]
    site += S.place_copy(cache.get(pb_rel, []), coll, p, 0.0)
    post = S.place_copy(by["MET_Chalet_TrailPost"]["objs"], coll, m1["TrailPost"][0], 0.0)
    people = V.person(coll, -1.5, 24.0) + V.person(coll, -31.0, -8.0)
    allp = allobjs + site + post + people
    mn, mx = (-38.0, -30.0, 0.0), (38.0, 30.0, 46.0)
    # 2) etats de chantier cumules (meme angle)
    tiles = []
    for n in range(1, 8):
        vis = [o for nm in PIECES[:min(n, 6)] for o in by[nm]["objs"]]
        if n <= 2:
            vis += site
        if n >= 7:
            vis += post
        vis += people
        C.show_only(allp, vis)
        p = os.path.join(mdir, f"rf_state_{n}.png")
        tiles.append(C.shot(sc, mn, mx, p, label=SPECS[n - 1]["short"] if n < 7 else "7. Sentier rapide", res=(800, 560),
                            samples=24, direction=(0.75, 1.3, 0.8), lens=40, zoom=1.55))
    # 8e case : maquette « Plan » vue de dessus avec l'emprise du grand chalet (64 x 48) pour comparer
    ghost = V.simple_mat("M_GhostSummit", "C8282E", 0.6, alpha=0.25)
    g1 = V.ghost_box(coll, "Ghost_Summit", (-32.0, -24.0, 0.0), (32.0, 24.0, 0.25), ghost)
    vis = [o for nm in PIECES for o in by[nm]["objs"]] + post + people + [g1]
    C.show_only(allp + [g1], vis)
    tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, "rf_state_8.png"), label="Emprise : refuge 72 × 56, grand chalet 64 × 48 (rouge)",
                        res=(800, 560), samples=24, direction=(0.05, 0.25, 1.0), lens=40, zoom=1.0))
    S.save_grid(tiles, 4, os.path.join(mdir, "refuge_etapes.png"))
    print("SHEET refuge_etapes.png", flush=True)
    g1.hide_render = True
    # 3) styles exterieurs (toutes les pieces + habillage + palette ; le lodge souleve le toit)
    tiles = []
    full = [o for nm in PIECES for o in by[nm]["objs"]] + post + people
    roof_objs = by[PFX + "03_Roof"]["objs"]
    for st in EXT_STYLES:
        for b in built:
            C.base_materials(root, b["objs"])
        ov = by[st["overlay"]]["objs"] if st["overlay"] else []
        for o in full + ov:
            o.hide_render = o.name.split(".")[0].endswith("_Anchor")
        C.apply_palette(root, full + ov, st["palette"])
        keep = [o for o in full + ov if not o.hide_render]
        for o in roof_objs:
            o.location.z = st["roofLift"] * U
        C.show_only(allp, keep)
        tiles.append(C.shot(sc, mn, (38.0, 30.0, 56.0), os.path.join(mdir, f"rf_ext_{st['id']}.png"),
                            label=f"Extérieur : {st['name']}" + (" (gratuit)" if st["free"] else ""), res=(900, 640),
                            samples=32, direction=(0.8, 1.3, 0.65), lens=40, zoom=1.45))
        for o in roof_objs:
            o.location.z = 0.0
    S.save_grid(tiles, 3, os.path.join(mdir, "refuge_styles_ext.png"))
    print("SHEET refuge_styles_ext.png", flush=True)
    # 4) styles interieurs : vue plongeante, murs coupes a 9,5 studs (rendu seulement), plancher de l'etage cache
    tiles = []
    kitc = bpy.data.collections.new("KitInterior")
    sc.collection.children.link(kitc)
    for b in built:
        C.base_materials(root, b["objs"])
    shell = (list(by[PIECES[0]]["objs"]) + cut_copy(by[PIECES[1]]["objs"], 9.5, skip=("_Loft_",))
             + cut_copy(by[PIECES[3]]["objs"], 14.0))
    extra = []
    for st in INT_STYLES:
        items = C.place_items(root, kitc, st["items"], cache)
        for b in built:
            C.base_materials(root, b["objs"])
        C.base_materials(root, shell)
        C.apply_palette(root, shell, st["palette"])
        ppl = V.person(kitc, -2.0, 6.5) + V.person(kitc, 12.0, -1.0)
        extra += ppl
        C.show_only(allp + shell + items + extra, shell + items + ppl)
        tiles.append(C.shot(sc, (-26.0, -21.0, 0.0), (26.0, 13.0, 10.0), os.path.join(mdir, f"rf_int_{st['id']}.png"),
                            label=f"Intérieur : {st['name']}" + (" (gratuit)" if st["free"] else ""), res=(900, 640),
                            samples=32, direction=(0.15, 0.75, 1.0), lens=35, zoom=1.25))
        for o in items:
            bpy.data.objects.remove(o)
    S.save_grid(tiles, 3, os.path.join(mdir, "refuge_styles_int.png"))
    print("SHEET refuge_styles_int.png", flush=True)
    # menage : rien des apercus ne reste dans le .blend (seuls les modeles exportes)
    for o in shell[len(by[PIECES[0]]["objs"]):] + extra + site + post + people + ref + [g1, gnd]:
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o)
    for objs in cache.values():
        for o in objs:
            if o.name in bpy.data.objects:
                bpy.data.objects.remove(o)
    for b in built:
        C.base_materials(root, b["objs"])
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/refuge_etapes.png", f"assets/models/{CAT}/refuge_styles_ext.png",
            f"assets/models/{CAT}/refuge_styles_int.png", f"assets/models/{CAT}/refuge_sheet.png"]


def cut_copy(objs, zcut, skip=()):
    """Copies coupees a zcut studs (vue plongeante des interieurs, rendu seulement)."""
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


# =========================================================================================================
def styles_json(models):
    d = dict(chalet="Refuge", pieces=PIECES + ["MET_Chalet_TrailPost"], box_studs=dict(min=V.rb(BOX_MIN), max=V.rb(BOX_MAX)),
             site=dict(scaffold="MET_SummitChalet_Scaffold_A", piles=[PFX + "LogPile", "MET_SummitChalet_Piles_B"],
                       removeAtPiece=3),
             exterior=[dict(id=s["id"], name=s["name"], free=s["free"], overlay=s["overlay"], roofLift=s["roofLift"],
                            liftModel=PFX + "03_Roof", palette=s["palette"]) for s in EXT_STYLES],
             interior=[dict(id=s["id"], name=s["name"], free=s["free"], palette=s["palette"], items=C.items_json(s["items"]))
                       for s in INT_STYLES])
    with open(os.path.join(root, "assets", "models", CAT, "refuge_styles.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
    print("STYLES_JSON " + ", ".join(f"{s['id']}={len(s['items'])}" for s in INT_STYLES), flush=True)
    return d


FICHE = dict(
    intro=["Chalet 2 de la liste validée (DEC-092, `docs/design/sources/apres-chalet-achats-v3.html`) : **7 morceaux** "
           "(fondations, murs en rondins, toit et cheminée, salle commune, relais des raquettes, chenil, poteau du sentier "
           "rapide), **3 styles extérieurs** (Rondins bruts gratuit, Cabane de trappeur, Grand lodge) et **3 styles intérieurs** "
           "(Salle commune gratuit, Coin du poêle, Scandinave clair) composés avec les kits intérieurs existants.",
           "Taille : boîte commune 72 × 58 × 56 studs (grand chalet : 64 × 48 × 48) ; corps 52 × 34 (grand chalet 44 × 30) ; "
           "faîte de la cheminée à 46 studs en style de base (grand chalet : 48 aux cheminées), **56 en Grand lodge**. "
           "Le refuge est plus grand en emprise et en volume ; en hauteur, il n'égale le grand chalet qu'en Grand lodge.",
           "Planches : `refuge_etapes.png` (7 états cumulés + emprise comparée), `refuge_styles_ext.png`, "
           "`refuge_styles_int.png`, `refuge_sheet.png` (chaque modèle seul, silhouette d'avatar de 5 studs)."],
    sections=C.style_sections("refuge", f"assets/models/{CAT}/refuge_styles.json", PIECES + ["MET_Chalet_TrailPost"],
                              EXT_STYLES, INT_STYLES, BOX_MIN, BOX_MAX, extra=[
        "Chantier (morceau 1) : 4 `MET_SummitChalet_Scaffold_A` aux repères `Scaffold_1` à `_4`, `MET_Refuge_LogPile` et "
        "`MET_SummitChalet_Piles_B` aux repères `Piles_1`, `Piles_2` ; **retirés à l'achat du morceau 3**.",
        "« Grand lodge » : poser l'habillage `MET_Refuge_Style_GrandLodge` (étage de rondins, baie, balcon) et **soulever "
        "`MET_Refuge_03_Roof` de 9,6 studs** (attribut `RoofLift` sur l'habillage) ; sa collision suit (même Model).",
        "Morceau 7 : `MET_Chalet_TrailPost` est un modèle autonome (pivot au pied, repère `Teleport`), posé au repère "
        "`TrailPost` du morceau 1 ; il resservira pour le chalet du lac (repère `TrailPost` et `TrailPost_Lake`).",
        "Chiens de traîneau : modèles à part `MET_Animal_SledDog_{Lying,Sitting,Standing}` (fiche "
        "`import-sled-dogs-2026-12-09.md`), posés aux repères `Dog_1` à `_8` ; repères `Sled`, `RideStart`, `Musher` du chenil."]) + [
        ("Économie PS5", [
            "Base complète (6 morceaux + poteau) : 18 922 triangles, 77 MeshParts ; habillages : trappeur 2 120, lodge 8 816. "
            "Textures : uniquement les 3 scans CC0 déjà envoyés (wood_plank_wall, rough_wood, rustic_stone_wall_02) ; "
            "aucune nouvelle image. Les styles intérieurs réemploient les MeshParts du kit (mêmes MeshId : instances "
            "partagées)."])],
    limits=["Rien n'est importé dans Studio ni vérifié en jeu ; aucun code de pose des styles n'existe encore (Lead Luau).",
            "`SurfaceAppearance.Color` (teintes des styles) : rendu Blender par multiplication, **non vérifié dans Studio**.",
            "Chiens : modélisés par l'Art dans un lot à part (fiche `import-sled-dogs-2026-12-09.md`), statiques ; "
            "repères `Dog_*` déplacés le 2026-12-09 pour ces modèles.",
            "Hauteur du style de base (46) un peu sous les cheminées du grand chalet (48) : si le créateur veut un refuge "
            "plus haut dès la base, monter la pente du toit (42° → 48°) ou une rangée de rondins de plus."])


models = V.run_pipeline(root, "model_refuge_foret.py", SLUG, "Chalet 2 « Refuge de la forêt » (DEC-092)", SPECS,
                        render_fn=render, do_render=DO_RENDER, fiche=FICHE,
                        finish_title="refuge de la forêt (chalet 2)", category=CAT, fiche_prefix="import",
                        finish_prefix="finish")
SD = styles_json(models)
print(f"REFUGE_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
