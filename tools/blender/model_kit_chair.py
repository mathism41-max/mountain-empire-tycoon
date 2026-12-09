# model_kit_chair.py : KIT DU TELESIEGE 4 PLACES (lot H de l'agent Art permanent, DEC-077, DEC-084, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_chair.py -- <racine> [--no-render]
# Produit : assets/blender/kit_chair/kit_chair.blend, assets/models/kit_chair/<piece>.fbx (+ _parts.json), planches
#   kit_chair_sheet.png (objets etiquetes, avatar de 5 studs) et kit_chair_ligne.png (gare aval, 2 pylones, sieges sur
#   les cables, gare amont), tools/blender/finish_kit_chair_studio.luau, docs/reports/import-kit-chair-<date>.md,
#   assets/models/kit_chair/kit_summary.json
#
# Commande : lot H de docs/reports/art-inventaire-planches-2026-12-09.md, etape U3 (telesieges animes) :
#  - planche 67 : telesiege des 3 paliers (gare, siege) ; palier 1 « blocs » en couleurs bois (DEC-077) ;
#  - planche 27 : gare de depart (poulie et cables, portillons, cabine du perchman, charpente et enseigne VIERGE) ;
#  - planche 05 : pylone tubulaire a balanciers de 4 galets, echelle, passerelle, protection rouge ;
#  - planche 06 : siege 4 places (cadre tubulaire, coussins rouges, garde-corps et repose-pieds, pince).
# Aucun texte, logo ni marque (DEC-050) : enseigne vierge, protection du pylone unie (emblème de la montagne en
# Decal possible, pose par le jeu).
#
# CONTRAT avec Utilities/TrackModels (CHAIR_LOOK) : l'axe -Z Roblox des gares et des pylones regarde le HAUT de la
# ligne (= +Y Blender). Cable montant cote +X, cable descendant cote -X, a ±CABLE_OFFSET. Les valeurs du greybox
# (cableOffset 3,5, cableHeight 20, stationCableHeight 12) sont a REVOIR par le Lead (fiche, section « Contrat ») :
# siege de 7,6 studs (4 avatars), donc ecart des cables 10 (offset 5) ; cable des gares a 9,7 (embarquement au sol).
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_chair"
PFX = "MET_KitChair_"

C_OFF = 5.0          # demi-ecart des cables (studs)
H_PYLON = 20.0       # cable sur les galets des pylones (= cableHeight du greybox)
H_STATION = 9.7      # cable sur la poulie des gares (embarquement au sol)
GRIP = 8.5           # pince du siege au-dessus du bas du siege (repose-pieds)
SEAT_W = 7.6         # largeur du siege 4 places
DECK = 1.0           # dessus du quai des gares

KEYS = {
    "Cushion": ("C8282E", "Fabric", 0.80, 0.0, False, "coussins rouges du siege 4 places (planche 06)"),
    "CushionDark": ("1E1F24", "Leather", 0.60, 0.0, False, "dossier et separations noirs du siege (planche 06)"),
    "Screen": ("4FA3D9", "Neon", 0.30, 0.0, False, "ecran des bornes des portillons (lueur bleue, comme le lot D)"),
    "Void": ("FF00FF", "SmoothPlastic", 1.0, 0.0, False, "piece de travail supprimee avant export (jamais exportee)"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


def open_roof(a, width, length, wall_top, pitch, ov_side=1.2, thick=0.5, snow=0.9, roof_key="WoodDark", cx=0.0, cy=0.0):
    top = a.gable_roof(width, length - 2 * ov_side, wall_top, pitch, overhang=ov_side, thick=thick, snow=snow,
                       ridge_axis="Y", cx=cx, cy=cy, roof_key=roof_key, snow_key="Snow", gable_key="Void")
    k = "Void" if not a.group else f"{a.group}_Void"
    a.bms.pop(k).free()
    return top


def tube(a, key, pts, r, seg=8):
    for p0, p1 in zip(pts, pts[1:]):
        S.rod(a, key, p0, p1, r, seg=seg)


def bend(p0, corner, p1, n=3):
    """Coude arrondi (courbe de Bezier quadratique) entre deux segments."""
    p0, c, p1 = Vector(p0), Vector(corner), Vector(p1)
    return [tuple((1 - t) ** 2 * p0 + 2 * (1 - t) * t * c + t ** 2 * p1) for t in (i / n for i in range(n + 1))]


# =========================================================================================================
# 1-3. SIEGE 4 PLACES (planches 06 et 67)
PLACES = (-2.85, -0.95, 0.95, 2.85)


def chair_markers(bar_hinge=None):
    m = {"Grip": ((0.0, 0.0, GRIP), (0, 1, 0))}
    for i, x in enumerate(PLACES):
        m[f"Seat_{i + 1}"] = ((x, 0.1, 1.9), (0, 1, 0))
    if bar_hinge:
        m["BarHinge"] = (bar_hinge, None)
    return m


def hanger(a, key, top_z=7.0, r=0.16):
    """Suspente : barre haute, bras lateraux coudes, tige centrale et pince sur le cable."""
    xs = SEAT_W / 2 + 0.2
    tube(a, key, [(-xs, -0.3, top_z), (xs, -0.3, top_z)], r)
    for sx in (-1, 1):
        x = sx * xs
        pts = bend((x, -0.3, top_z), (x, -1.3, top_z), (x, -1.3, top_z - 1.6))
        pts += [(x, -1.3, 3.0)]
        pts += bend((x, -1.3, 3.0), (x, -1.3, 1.3), (x, -0.2, 1.3))[1:]
        tube(a, key, pts, r)
    tube(a, key, bend((0, -0.3, top_z), (0, -0.3, top_z + 1.0), (0, 0.0, top_z + 1.1)), 0.2)
    a.bx("Iron", (-0.45, -0.35, GRIP - 0.45), (0.45, 0.35, GRIP + 0.25), bevel=0.05)
    a.bx("Iron", (-0.7, -0.12, GRIP - 0.2), (0.7, 0.12, GRIP + 0.35))
    for sx in (-1, 1):
        a.cyl("Steel", 0.12, 0.1, (sx * 0.3, 0.36, GRIP - 0.1), rot=(R(-90), 0, 0), seg=6)


def b_chair_3(a):
    hanger(a, "Steel")
    W = SEAT_W
    a.bx("Steel", (-W / 2, -1.0, 1.15), (W / 2, 1.0, 1.4))
    a.bx("CushionDark", (-W / 2, -1.35, 1.4), (W / 2, -1.05, 4.0), bevel=0.06)
    for x in PLACES:
        a.bx("Cushion", (x - 0.86, -0.95, 1.4), (x + 0.86, 0.95, 1.85), bevel=0.1, smooth=True)
        a.box("Cushion", (1.72, 0.3, 2.15), (x, -0.92, 2.95), rot=(R(-6), 0, 0), bevel=0.1, smooth=True)
    for x in (-1.9, 0.0, 1.9):
        a.bx("CushionDark", (x - 0.06, -1.05, 1.4), (x + 0.06, 0.9, 1.9))
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.05)
        a.bx("CushionDark", (x - 0.12, -1.0, 1.4), (x + 0.12, 0.8, 2.6))
        tube(a, "Steel", [(x, -0.9, 2.7), (x, 0.8, 2.7)], 0.1)
    # garde-corps et repose-pieds (groupe Bar, pivot BarHinge, abaisse)
    g = a.group
    a.group = "Bar"
    hz, hy = 5.4, -1.3
    xs = W / 2 + 0.38
    for sx in (-1, 1):
        a.cyl("Iron", 0.22, 0.2, (sx * (xs - 0.1), hy, hz), rot=(0, R(90), 0), seg=8)
        tube(a, "Steel", bend((sx * xs, hy, hz), (sx * xs, 1.7, hz - 0.4), (sx * xs, 1.7, 2.9)), 0.12)
    tube(a, "Steel", [(-xs, 1.7, 2.9), (xs, 1.7, 2.9)], 0.12)
    for x in PLACES:
        tube(a, "Steel", [(x, 1.7, 2.9), (x, 1.8, 0.4)], 0.08, seg=6)
        a.bx("CushionDark", (x - 0.75, 1.6, 0.0), (x + 0.75, 2.3, 0.28), bevel=0.04)
    a.group = g
    return dict(cols=None, markers=chair_markers((0.0, hy, hz)),
                attrs={"GripDrop": GRIP, "BarOpenDeg": 100},
                groups_doc=["Siège 4 places, palier 3 (planches 06, 67) : cadre tubulaire d'acier coudé, 4 coussins rouges "
                            "(`_Cushion`) à séparations et dossier noirs (`_CushionDark`), accoudoirs, pince sur le câble.",
                            "**Pivot** au bas du siège (repose-pieds), centré ; **repère `Grip`** = point d'accroche sur le "
                            f"câble, {V.fr(GRIP)} studs au-dessus (attribut `GripDrop`) : CFrame du siège = CFrame du point "
                            f"de câble × CFrame.new(0, −{V.fr(GRIP)}, 0). Avant du siège = sens de la marche (−Z Roblox).",
                            "**Garde-corps** : groupe `Bar` (barre, bras, 4 repose-pieds) modélisé **abaissé** ; pour le "
                            "relever, tourner les pièces `_Bar_` autour de l'axe X du repère `BarHinge`, de 0 à 100° (angle "
                            "positif : la barre monte et passe au-dessus des têtes). Repères `Seat_1` à `Seat_4` : places "
                            "des passagers (assis, regard vers l'avant)."])


def b_chair_2(a):
    hanger(a, "Steel", r=0.15)
    W = SEAT_W
    for sx in (-1, 1):
        tube(a, "Steel", [(sx * (W / 2 + 0.2), -0.2, 1.3), (sx * (W / 2 + 0.2), 0.9, 1.3)], 0.12)
    for i, y in enumerate((-0.75, -0.05, 0.65)):
        a.bx("WoodLight", (-W / 2, y - 0.3, 1.3), (W / 2, y + 0.3, 1.55), grain=(1, 0, 0), bevel=0.03)
    for z in (2.2, 3.1):
        a.box("WoodLight", (W, 0.18, 0.62), (0, -1.15, z), rot=(R(-8), 0, 0), grain=(1, 0, 0), bevel=0.03)
    for x in (-W / 2 + 0.4, 0.0, W / 2 - 0.4):
        a.bx("Steel", (x - 0.1, -1.3, 1.15), (x + 0.1, 0.9, 1.3))
    return dict(cols=None, markers=chair_markers(), attrs={"GripDrop": GRIP},
                groups_doc=["Siège palier 2 (planche 67) : banc de 3 lattes et 2 planches de dossier en bois clair "
                            "texturé sur cadre tubulaire, sans garde-corps. Même pince, même repère `Grip`."])


def b_chair_1(a):
    W = SEAT_W
    a.bx("BlockStone", (-0.35, -0.35, 6.8), (0.35, 0.35, GRIP + 0.3))
    a.bx("BlockStone", (-W / 2 - 0.5, -1.6, 6.5), (W / 2 + 0.5, -1.0, 7.1))
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.2)
        a.bx("BlockStone", (x - 0.3, -1.6, 1.0), (x + 0.3, -1.0, 6.5))
    a.bx("BlockLight", (-W / 2, -1.0, 1.0), (W / 2, 1.0, 1.7))
    a.bx("BlockLight", (-W / 2, -1.6, 1.7), (W / 2, -1.0, 3.8))
    return dict(cols=None, markers=chair_markers(), attrs={"GripDrop": GRIP},
                groups_doc=["Siège palier 1 « blocs » (DEC-077, planche 67) : suspente et montants gris, assise et dossier "
                            "brun clair. Même repère `Grip`."])


# =========================================================================================================
# 4-6. PYLONE (planches 05 et 67)
def sheave_train(a, x, z_c, n=4, r=0.55, span=1.4, seg=10):
    L = span * (n - 1) / 2 + 0.7
    a.bx("Steel", (x - 0.55, -L, z_c - 0.25), (x - 0.35, L, z_c + 0.25))
    a.bx("Steel", (x + 0.35, -L, z_c - 0.25), (x + 0.55, L, z_c + 0.25))
    a.bx("Iron", (x - 0.55, -0.5, z_c - 1.0), (x + 0.55, 0.5, z_c - 0.25))
    for i in range(n):
        y = -span * (n - 1) / 2 + span * i
        a.cyl("Iron", r, 0.3, (x - 0.15, y, z_c), rot=(0, R(90), 0), seg=seg)
        a.cyl("Rubber", r * 0.78, 0.34, (x - 0.17, y, z_c), rot=(0, R(90), 0), seg=seg, caps=False)
        a.cyl("Steel", 0.12, 0.9, (x - 0.45, y, z_c), rot=(0, R(90), 0), seg=6)


def pylon_markers(h):
    return {"Cable_L": ((-C_OFF, 0.0, h), (0, 1, 0)), "Cable_R": ((C_OFF, 0.0, h), (0, 1, 0))}


def b_pylon_3(a):
    H = H_PYLON
    r_s = 0.55
    zc = H - r_s
    arm_z = zc - 1.45
    a.bx("Concrete", (-1.7, -1.7, 0), (1.7, 1.7, 0.5), bevel=0.06)
    a.cyl("Steel", 1.15, 0.35, (0, 0, 0.5), seg=12)
    for k in range(8):
        t = 2 * math.pi * (k + 0.5) / 8
        a.cyl("Iron", 0.09, 0.2, (0.98 * math.cos(t), 0.98 * math.sin(t), 0.85), seg=6)
    a.cyl("Steel", 0.8, arm_z - 0.85, (0, 0, 0.85), r2=0.68, seg=12)
    g = a.group
    a.group = "Pad"
    a.cyl("Fabric", 1.02, 3.4, (0, 0, 1.0), seg=12)
    for z in (1.15, 4.25):
        a.cyl("Iron", 1.06, 0.12, (0, 0, z), seg=12, caps=False)
    a.group = g
    # echelle (cote -Y : face aval)
    y = -0.95
    for sx in (-1, 1):
        a.bx("Steel", (sx * 0.32 - 0.05, y - 0.05, 4.6), (sx * 0.32 + 0.05, y + 0.05, arm_z + 1.1))
    z = 5.0
    while z < arm_z:
        a.bx("Steel", (-0.32, y - 0.04, z), (0.32, y + 0.04, z + 0.08))
        z += 0.9
    # tete : traverse, jambes de force, balanciers
    a.bx("Steel", (-C_OFF - 0.8, -0.45, arm_z - 0.5), (C_OFF + 0.8, 0.45, arm_z + 0.35))
    for sx in (-1, 1):
        a.beam("Steel", (sx * 0.55, 0, arm_z - 3.2), (sx * 3.2, 0, arm_z - 0.45), 0.35, 0.35)
        a.bx("Steel", (sx * C_OFF - 0.35, -0.35, arm_z + 0.35), (sx * C_OFF + 0.35, 0.35, zc - 1.0))
        sheave_train(a, sx * C_OFF, zc)
    # passerelle et garde-corps
    a.bx("Steel", (-C_OFF + 0.8, -1.3, arm_z + 0.35), (C_OFF - 0.8, 1.3, arm_z + 0.45))
    for sy in (-1, 1):
        tube(a, "Steel", [(-C_OFF + 0.8, sy * 1.25, arm_z + 1.6), (C_OFF - 0.8, sy * 1.25, arm_z + 1.6)], 0.06, seg=6)
        for x in (-C_OFF + 0.8, 0.0, C_OFF - 0.8):
            tube(a, "Steel", [(x, sy * 1.25, arm_z + 0.45), (x, sy * 1.25, arm_z + 1.6)], 0.06, seg=6)
    a.bx("Snow", (-C_OFF + 0.85, -1.25, arm_z + 0.45), (C_OFF - 0.85, 1.25, arm_z + 0.6), bevel=0.04, smooth=True)
    V.drift(a, (0.0, 0.0, 0.0), (2.4, 2.4, 0.5), sub=1)
    return dict(cols=cols(((-1.7, -1.7, 0), (1.7, 1.7, 0.5)), ((-0.8, -0.8, 0.5), (0.8, 0.8, arm_z))), markers=pylon_markers(H),
                attrs={"CableHeight": H, "CableOffset": C_OFF},
                groups_doc=["Pylône palier 3 (planche 05) : socle de béton à platine boulonnée, fût tubulaire d'acier, "
                            "protection rouge (groupe `Pad`, unie : emblème en Decal posé par le jeu), échelle côté aval, "
                            "traverse à jambes de force, **2 balanciers de 4 galets** (caoutchouc dans la gorge), "
                            "passerelle à garde-corps enneigée.",
                            f"Câbles posés sur les galets à **{V.fr(H)} studs** (repères `Cable_L` = descente, côté −X ; "
                            f"`Cable_R` = montée, côté +X ; écart {V.fr(2 * C_OFF)}). −Z Roblox = haut de la ligne."])


def b_pylon_2(a):
    H = H_PYLON
    zc = H - 0.55
    arm_z = zc - 1.3
    a.bx("Concrete", (-1.4, -1.4, 0), (1.4, 1.4, 0.6), bevel=0.05)
    a.cyl("Steel", 0.62, arm_z - 0.6, (0, 0, 0.6), seg=8)
    a.bx("Steel", (-C_OFF - 0.6, -0.35, arm_z - 0.4), (C_OFF + 0.6, 0.35, arm_z + 0.3))
    for sx in (-1, 1):
        a.beam("Steel", (sx * 0.45, 0, arm_z - 2.6), (sx * 2.6, 0, arm_z - 0.4), 0.3, 0.3)
        a.bx("Steel", (sx * C_OFF - 0.3, -0.3, arm_z + 0.3), (sx * C_OFF + 0.3, 0.3, zc - 0.9))
        sheave_train(a, sx * C_OFF, zc, n=2, span=1.5, seg=8)
    return dict(cols=cols(((-1.4, -1.4, 0), (1.4, 1.4, 0.6)), ((-0.62, -0.62, 0.6), (0.62, 0.62, arm_z))), markers=pylon_markers(H),
                attrs={"CableHeight": H, "CableOffset": C_OFF},
                groups_doc=["Pylône palier 2 (planche 67) : fût d'acier simple, traverse en T, 2 galets par câble, sans "
                            "échelle ni passerelle. Mêmes repères `Cable_L`, `Cable_R`."])


def b_pylon_1(a):
    H = H_PYLON
    a.bx("BlockStone", (-1.3, -1.3, 0), (1.3, 1.3, 1.0))
    a.bx("BlockStone", (-0.8, -0.8, 1.0), (0.8, 0.8, H - 1.6))
    a.bx("BlockStone", (-C_OFF - 0.8, -0.6, H - 1.6), (C_OFF + 0.8, 0.6, H - 0.8))
    for sx in (-1, 1):
        a.bx("BlockLight", (sx * C_OFF - 0.5, -0.9, H - 0.8), (sx * C_OFF + 0.5, 0.9, H))
    return dict(cols=cols(((-1.3, -1.3, 0), (1.3, 1.3, H - 0.8))), markers=pylon_markers(H),
                attrs={"CableHeight": H, "CableOffset": C_OFF},
                groups_doc=["Pylône palier 1 « blocs » (DEC-077) : fût et traverse gris, sabots brun clair sous les câbles."])


# =========================================================================================================
# 7-12. GARES (planches 27 et 67). Le public arrive par -Y Blender (aval, +Z Roblox) ; la ligne part vers +Y.
def bullwheel(a, z, r=C_OFF, n=20, spokes=8, key="Iron", liner=True):
    pts = [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    for i in range(n):
        p0, p1 = pts[i], pts[(i + 1) % n]
        a.beam(key, (p0[0], p0[1], z), (p1[0], p1[1], z), 0.35, 0.5)
        if liner:
            q0 = (p0[0] * 0.93, p0[1] * 0.93)
            q1 = (p1[0] * 0.93, p1[1] * 0.93)
            a.beam("Rubber", (q0[0], q0[1], z), (q1[0], q1[1], z), 0.15, 0.3)
    for k in range(spokes):
        t = 2 * math.pi * (k + 0.5) / spokes
        a.beam(key, (0.6 * math.cos(t), 0.6 * math.sin(t), z + 0.05), (r * 0.9 * math.cos(t), r * 0.9 * math.sin(t), z + 0.05),
               0.22, 0.22)
    a.cyl(key, 0.8, 0.7, (0, 0, z - 0.35), seg=10)


def gate(a, x, y):
    """Portillon d'acces (planche 27) : 2 poteaux, vantail a barreaux (groupe Gates), borne a ecran."""
    a.bx("Iron", (x - 1.0, y - 0.1, DECK), (x - 0.8, y + 0.1, DECK + 2.6))
    a.bx("Iron", (x + 0.8, y - 0.1, DECK), (x + 1.0, y + 0.1, DECK + 2.6))
    g = a.group
    a.group = "Gates"
    a.bx("Iron", (x - 0.75, y - 0.04, DECK + 0.3), (x + 0.75, y + 0.04, DECK + 0.4))
    a.bx("Iron", (x - 0.75, y - 0.04, DECK + 1.9), (x + 0.75, y + 0.04, DECK + 2.0))
    for k in range(5):
        xx = x - 0.6 + 0.3 * k
        a.bx("Iron", (xx - 0.03, y - 0.03, DECK + 0.4), (xx + 0.03, y + 0.03, DECK + 1.9))
    a.group = g
    a.bx("Steel", (x + 1.05, y - 0.3, DECK), (x + 1.45, y + 0.3, DECK + 2.8), bevel=0.04)
    a.box("Screen", (0.3, 0.04, 0.4), (x + 1.25, y - 0.32, DECK + 2.3))


def deck(a, half, stone=True, look=3):
    if look == 1:
        a.bx("BlockStone", (-half, -half, 0), (half, half, DECK))
        return
    a.bx("Stone" if stone else "WoodDark", (-half, -half, 0), (half, half, DECK - 0.12), grain=(1, 0, 0))
    a.bx("Concrete", (-half + 0.1, -half + 0.1, DECK - 0.12), (half - 0.1, half - 0.1, DECK))
    for (x, y, sx, sy) in ((half, half * 0.4, 1.3, 1.2), (-half, -half * 0.5, 1.4, 1.0), (half * 0.3, -half, 1.2, 0.9)):
        V.drift(a, (x, y, 0), (sx, sy, 0.5), sub=1)


def frame3(a, half_x, half_y, top, key="Timber", piers=True, pier_h=2.2):
    posts = [(sx * half_x, sy * half_y) for sx in (-1, 1) for sy in (-1, 1)]
    for x, y in posts:
        z0 = DECK
        if piers:
            a.bx("Stone", (x - 0.85, y - 0.85, DECK), (x + 0.85, y + 0.85, DECK + pier_h))
            a.bx("Concrete", (x - 0.95, y - 0.95, DECK + pier_h), (x + 0.95, y + 0.95, DECK + pier_h + 0.25), bevel=0.04)
            a.bx("Snow", (x - 0.9, y - 0.9, DECK + pier_h + 0.25), (x + 0.9, y + 0.9, DECK + pier_h + 0.4), bevel=0.05, smooth=True)
            z0 = DECK + pier_h + 0.25
        a.bx(key, (x - 0.38, y - 0.38, z0), (x + 0.38, y + 0.38, top), grain=(0, 0, 1))
    for sx in (-1, 1):
        a.bx(key, (sx * half_x - 0.4, -half_y - 0.9, top - 0.8), (sx * half_x + 0.4, half_y + 0.9, top), grain=(0, 1, 0))
        for sy in (-1, 1):
            a.beam(key, (sx * half_x, sy * (half_y - 0.3), top - 2.8), (sx * half_x, sy * (half_y - 2.4), top - 0.8), 0.32, 0.32)
    for sy in (-1, 1):
        a.bx(key, (-half_x - 0.9, sy * half_y - 0.4, top - 0.75), (half_x + 0.9, sy * half_y + 0.4, top), grain=(1, 0, 0))


def truss(a, half_x, y, top, pitch, key="Timber"):
    rz = top + math.tan(R(pitch)) * (half_x + 1.4)
    a.bx(key, (-0.3, y - 0.3, top), (0.3, y + 0.3, rz - 0.4), grain=(0, 0, 1))
    for sx in (-1, 1):
        a.beam(key, (0, y, top + 1.0), (sx * half_x * 0.55, y, top + math.tan(R(pitch)) * (half_x + 1.4 - half_x * 0.55) - 0.2),
               0.3, 0.3)
    return rz


def cabin(a, x0, x1, y0, y1, look=3):
    """Cabine du perchman (planche 27) : soubassement de pierre, bardage, fenetres eclairees, toit, lanterne."""
    g = a.group
    a.group = "Cabin"
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    wt = DECK + 6.0
    if look == 1:
        a.bx("BlockStone", (x0, y0, 0), (x1, y1, DECK))
        a.bx("BlockLight", (x0 + 0.3, y0 + 0.3, DECK), (x1 - 0.3, y1 - 0.3, wt))
        a.bx("BlockDark", (x0 - 0.3, y0 - 0.3, wt), (x1 + 0.3, y1 + 0.3, wt + 1.2))
        a.group = g
        return None
    a.bx("Stone", (x0, y0, 0), (x1, y1, DECK + (1.6 if look == 3 else 0.6)))
    a.bx("WoodDark" if look == 3 else "WoodLight", (x0 + 0.2, y0 + 0.2, DECK + (1.6 if look == 3 else 0.6)), (x1 - 0.2, y1 - 0.2, wt),
         grain=(0, 0, 1))
    for (fx, fy) in ((x0 + 0.1, y0 + 0.1), (x1 - 0.1, y0 + 0.1), (x0 + 0.1, y1 - 0.1), (x1 - 0.1, y1 - 0.1)):
        a.bx("Timber", (fx - 0.25, fy - 0.25, DECK), (fx + 0.25, fy + 0.25, wt), grain=(0, 0, 1))
    V.window(a, "B", y0 + 0.2, cx, DECK + 2.6, 2.6, 2.0)
    V.window(a, "L", x0 + 0.2, cy + 0.6, DECK + 2.6, 2.0, 2.0)
    V.door(a, "R", x1 - 0.2, cy, 2.0, 4.0, z0=DECK)
    a.gable_roof(x1 - x0 + 0.4, y1 - y0 + 0.4, wt, 34, overhang=0.9, thick=0.4, snow=0.7 if look == 3 else 0.4, ridge_axis="Y",
                 cx=cx, cy=cy, roof_key="WoodDark" if look == 3 else "WoodLight", snow_key="Snow",
                 gable_key="WoodDark" if look == 3 else "WoodLight")
    light = None
    if look == 3:
        light = V.wall_lantern(a, "B", y0 + 0.2, x1 - 0.7, DECK + 3.6)
    a.group = g
    return light


def station(a, half, look, bottom):
    """Gare du telesiege. half : demi-cote du socle (8 en aval, 6 en amont). bottom : gare aval (cabine, portillons)."""
    hx, hy = half - 0.6, half - 1.0
    top = 13.6 if bottom else 12.6
    pitch = 34
    deck(a, half, look=look)
    m = {"Bullwheel": ((0, 0, H_STATION), None),
         "Cable_L": ((-C_OFF, half, H_STATION), (0, 1, 0)), "Cable_R": ((C_OFF, half, H_STATION), (0, 1, 0))}
    if bottom:
        m["Board"] = ((C_OFF, 0.5, DECK), (0, 1, 0))
        m["Queue"] = ((C_OFF - 0.5, -half - 4.0, 0.0), (0, 1, 0))
    else:
        m["Cable_L"] = ((-C_OFF, -half, H_STATION), (0, -1, 0))
        m["Cable_R"] = ((C_OFF, -half, H_STATION), (0, -1, 0))
        m["Unload"] = ((C_OFF, 1.0, DECK), (1, 0, 0))
    lights = []
    if look == 1:
        a.bx("BlockStone", (-0.9, -0.9, DECK), (0.9, 0.9, H_STATION - 0.6))
        a.cyl("BlockStone", C_OFF + 0.2, 0.6, (0, 0, H_STATION - 0.6), seg=16)
        for sx in (-1, 1):
            a.bx("BlockLight", (sx * hx - 0.6, -0.6, DECK), (sx * hx + 0.6, 0.6, top))
        a.bx("BlockDark", (-hx - 1.6, -hy - 1.6, top), (hx + 1.6, hy + 1.6, top + 1.4))
        a.bx("White", (-hx - 1.6, -hy - 1.6, top + 1.4), (hx + 1.6, hy + 1.6, top + 1.8))
        if bottom:
            cabin(a, half + 0.4, half + 5.6, -5.0, 0.6, look=1)
            a.bx("BlockLight", (1.0, -half - 0.3, DECK), (8.0, -half + 0.3, DECK + 2.2))
        m["Sign"] = ((0, -hy - 1.7, top + 0.7), (0, -1, 0))
        return m, lights, top + 1.8
    # machinerie : colonne, carter, poulie
    a.cyl("Steel", 0.65, H_STATION - 1.2 - DECK, (0, 0, DECK), seg=10)
    a.bx("Steel", (-1.1, -1.4, H_STATION - 2.3), (1.1, 1.4, H_STATION - 0.6), bevel=0.08)
    if look == 3:
        a.beam("Steel", (0.0, 2.6, DECK), (0.0, 0.9, H_STATION - 2.0), 0.7, 0.9)
        a.bx("Iron", (-0.6, 2.2, DECK), (0.6, 3.2, DECK + 0.4))
    bullwheel(a, H_STATION, n=20 if look == 3 else 16, spokes=8 if look == 3 else 6, liner=(look == 3))
    # charpente
    frame3(a, hx, hy, top, key="Timber" if look == 3 else "WoodLight", piers=(look == 3))
    for y in (-hy, hy):
        truss(a, hx, y, top, pitch, key="Timber" if look == 3 else "WoodLight")
    open_roof(a, 2 * hx + 2.8, 2 * hy + 4.6, top, pitch, ov_side=1.4, thick=0.55 if look == 3 else 0.45,
              snow=1.0 if look == 3 else 0.5, roof_key="WoodDark" if look == 3 else "WoodLight")
    rz = top + math.tan(R(pitch)) * (hx + 1.4)
    # enseigne VIERGE sous le pignon aval
    g = a.group
    a.group = "Sign"
    a.bx("WoodLight", (-2.8, -hy - 1.05, top + 0.6), (2.8, -hy - 0.75, top + 2.0), grain=(1, 0, 0), bevel=0.04)
    a.group = g
    m["Sign"] = ((0, -hy - 1.1, top + 1.3), (0, -1, 0))
    if look == 3:
        for sx in (-1, 1):
            lights.append(V.lantern(a, (sx * hx, -hy - 0.55, top - 2.6), s=0.9))
            a.beam("Iron", (sx * hx, -hy - 0.4, top - 1.0), (sx * hx, -hy - 0.55, top - 1.05), 0.1, 0.1)
        V.icicles(a, -hx - 2.0, hx + 2.0, -hy - 2.3, top - 0.2, 10, hmax=1.4)
    if bottom:
        light = cabin(a, half + 0.4, half + 5.6, -5.0, 0.6, look=look)
        if light:
            lights.append(light)
        for x in (2.0, 5.0, 8.0) if look == 3 else (3.5, 6.5):
            gate(a, x - 1.0, -half + 0.4)
        # rambarde du quai (cote aval, a gauche des portillons)
        for x in (-hx, -hx + 2.6, -hx + 5.2, -hx + 7.8):
            a.bx("Timber" if look == 3 else "WoodLight", (x - 0.15, -half + 0.25, DECK), (x + 0.15, -half + 0.55, DECK + 2.2))
        a.bx("Timber" if look == 3 else "WoodLight", (-hx - 0.15, -half + 0.3, DECK + 1.8), (-hx + 7.95, -half + 0.5, DECK + 2.1))
    for i, p in enumerate(lights):
        m[f"Light_{i + 1}"] = (p, None)
    return m, lights, rz


def station_doc(look, bottom, half):
    name = "aval (départ)" if bottom else "amont (arrivée)"
    base = [f"Gare {name} du télésiège, palier {look} : socle de {2 * half:g} × {2 * half:g} studs, quai à {V.fr(DECK)} stud. "
            f"**Poulie horizontale** de rayon {V.fr(C_OFF)} centrée sur le pivot, câble à **{V.fr(H_STATION)} studs** "
            "(repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).",
            "−Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; "
            "enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`)."]
    if bottom:
        base.append("Embarquement au repère `Board` (côté montée, juste après la poulie) ; file d'attente depuis `Queue` ; "
                    "portillons (groupe `Gates` : vantaux à ouvrir par le code) et bornes à écran ; cabine du perchman "
                    "(groupe `Cabin`) **hors du socle**, côté +X, sur son propre soubassement (voir « Contrat »).")
    else:
        base.append("Débarquement au repère `Unload` (côté montée, regard vers +X Roblox : sortie latérale vers la piste).")
    return base


def b_station_bottom_3(a):
    m, lights, rz = station(a, 8.0, 3, True)
    return dict(cols=cols(((-8, -8, 0), (8, 8, DECK)), ((8.4, -5.0, 0), (13.6, 0.6, DECK + 6.0)), ((-0.65, -0.65, DECK), (0.65, 0.65, H_STATION - 1.2))),
                markers=m, attrs={"CableHeight": H_STATION, "CableOffset": C_OFF}, groups_doc=station_doc(3, True, 8.0) + [
                    "Palier 3 (planches 27 et 67) : piliers de pierre à chapeaux enneigés, poteaux et fermes de bois sombre, toit "
                    "de planches très enneigé à glaçons, carter et bras d'entraînement d'acier, poulie à 8 rayons garnie de "
                    "caoutchouc, 2 lanternes et lanterne de la cabine (`Light_*`)."])


def b_station_bottom_2(a):
    m, lights, rz = station(a, 8.0, 2, True)
    return dict(cols=cols(((-8, -8, 0), (8, 8, DECK)), ((8.4, -5.0, 0), (13.6, 0.6, DECK + 6.0))), markers=m,
                attrs={"CableHeight": H_STATION, "CableOffset": C_OFF}, groups_doc=station_doc(2, True, 8.0) + [
                    "Palier 2 : charpente de bois clair sans piliers de pierre, toit peu enneigé, poulie à 6 rayons, "
                    "2 portillons, cabine en bois clair."])


def b_station_bottom_1(a):
    m, lights, rz = station(a, 8.0, 1, True)
    return dict(cols=cols(((-8, -8, 0), (8, 8, DECK)), ((8.4, -5.0, 0), (13.6, 0.6, DECK + 6.0))), markers=m,
                attrs={"CableHeight": H_STATION, "CableOffset": C_OFF}, groups_doc=station_doc(1, True, 8.0) + [
                    "Palier 1 « blocs » (DEC-077) : socle et pilier gris, disque de poulie, 2 poteaux brun clair, toit plat "
                    "brun foncé coiffé de blanc, cabine en cube, barrière en bloc."])


def b_station_top_3(a):
    m, lights, rz = station(a, 6.0, 3, False)
    return dict(cols=cols(((-6, -6, 0), (6, 6, DECK)), ((-0.65, -0.65, DECK), (0.65, 0.65, H_STATION - 1.2))), markers=m,
                attrs={"CableHeight": H_STATION, "CableOffset": C_OFF}, groups_doc=station_doc(3, False, 6.0))


def b_station_top_2(a):
    m, lights, rz = station(a, 6.0, 2, False)
    return dict(cols=cols(((-6, -6, 0), (6, 6, DECK))), markers=m, attrs={"CableHeight": H_STATION, "CableOffset": C_OFF},
                groups_doc=station_doc(2, False, 6.0))


def b_station_top_1(a):
    m, lights, rz = station(a, 6.0, 1, False)
    return dict(cols=cols(((-6, -6, 0), (6, 6, DECK))), markers=m, attrs={"CableHeight": H_STATION, "CableOffset": C_OFF},
                groups_doc=station_doc(1, False, 6.0))


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitChair", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Seat_A", b_chair_3, 2200, "siège 4 places, palier 3 (planches 06, 67)")
add("Seat_A_Look2", b_chair_2, 1200, "siège banc de bois, palier 2")
add("Seat_A_Look1", b_chair_1, 200, "siège en blocs, palier 1 (DEC-077)")
add("Pylon_A", b_pylon_3, 2200, "pylône tubulaire à balanciers, palier 3 (planche 05)")
add("Pylon_A_Look2", b_pylon_2, 900, "pylône simple, palier 2")
add("Pylon_A_Look1", b_pylon_1, 200, "pylône en blocs, palier 1")
add("StationBottom_A", b_station_bottom_3, 9000, "gare aval, palier 3 (planches 27, 67)")
add("StationBottom_A_Look2", b_station_bottom_2, 6000, "gare aval, palier 2")
add("StationBottom_A_Look1", b_station_bottom_1, 400, "gare aval, palier 1 blocs")
add("StationTop_A", b_station_top_3, 7000, "gare amont, palier 3")
add("StationTop_A_Look2", b_station_top_2, 5000, "gare amont, palier 2")
add("StationTop_A_Look1", b_station_top_1, 300, "gare amont, palier 1 blocs")


# =========================================================================================================
def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        copies.extend(S.place_copy(by[src], coll, (x, y, z), rz))

    # ligne droite selon +Y, terrain plat (rendu) : gare aval a y = 0, 2 pylones, gare amont a y = 120
    put("StationBottom_A", 0, 0)
    ys = (40.0, 80.0)
    for y in ys:
        put("Pylon_A", 0, y)
    put("StationTop_A", 0, 120.0)
    sup = [(0.0, H_STATION)] + [(y, H_PYLON) for y in ys] + [(120.0, H_STATION)]
    cable_mat = V.simple_mat("M_Cable", "2A2D33", 0.5)
    for sx in (-1, 1):
        for (y0, z0), (y1, z1) in zip(sup, sup[1:]):
            me = bpy.data.meshes.new("Cable")
            n = 16
            pts = []
            for i in range(n + 1):
                t = i / n
                pts.append((sx * C_OFF * U, (y0 + (y1 - y0) * t) * U, (z0 + (z1 - z0) * t - 1.2 * 4 * t * (1 - t)) * U))
            me.from_pydata(pts, [(i, i + 1) for i in range(n)], [])
            ob = bpy.data.objects.new("Cable", me)
            mod = ob.modifiers.new("Skin", "SKIN")
            for v in me.skin_vertices[0].data:
                v.radius = (0.12 * U, 0.12 * U)
            ob.data.materials.append(cable_mat)
            coll.objects.link(ob)
            copies.append(ob)
    # sieges : montee (+X) face +Y, descente (-X) face -Y
    for y in (14.0, 30.0, 54.0, 66.0, 96.0):
        for sx, rz in ((1, 0.0), (-1, 180.0)):
            z_cable = None
            for (y0, z0), (y1, z1) in zip(sup, sup[1:]):
                if y0 <= y <= y1:
                    t = (y - y0) / (y1 - y0)
                    z_cable = z0 + (z1 - z0) * t - 1.2 * 4 * t * (1 - t)
            put("Seat_A", sx * C_OFF, y, z_cable - GRIP, rz)
    put("Seat_A", C_OFF, 0.5, H_STATION - GRIP)
    for o in V.person(coll, 3.0, -10.0):
        copies.append(o)
    for o in V.person(coll, C_OFF, 0.6):
        o.location.z += DECK * U
        copies.append(o)
    S.render_view(sc, (-14, -14, 0), (14, 60, 24), out, res=(1800, 1000), samples=48, direction=(0.85, -0.75, 0.5), lens=35,
                  zoom=1.6)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if o.name.endswith("_Screen"):
                o.data.materials[0] = V.simple_mat("M_Screen_glow", "4FA3D9", 0.3, emit=1.5)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "kh_tmp", ref, res=(560, 430), samples=24, direction=(0.95, -1.25, 0.55))
    W_, H_ = S.save_grid(t, 3, os.path.join(mdir, "kit_chair_sheet.png"))
    print(f"SHEET kit_chair_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_chair_ligne.png"))
    print("SHEET kit_chair_ligne.png 1800x1000", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_chair_sheet.png", f"assets/models/{CAT}/kit_chair_ligne.png"]


models = V.run_pipeline(root, "model_kit_chair.py", CAT, "Kit du télésiège 4 places (lot H)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit du télésiège (lot H)",
                        category=CAT, fiche_prefix="import", finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot : la cabine des gares aval l'élargit)."]
    contract = [f"- **Écart des câbles** : siège de {V.fr(SEAT_W)} studs (4 avatars) → câbles à ±{V.fr(C_OFF)} studs (écart "
                f"{V.fr(2 * C_OFF)}, 2,4 studs entre deux sièges qui se croisent). Le greybox de `TrackModels` (CHAIR_LOOK) a "
                "`cableOffset = 3,5` : **à passer à 5** (Lead), sinon les sièges montants et descendants se touchent.",
                f"- **Hauteur du câble** : {V.fr(H_PYLON)} studs sur les pylônes (= `cableHeight` actuel, inchangé) ; "
                f"**{V.fr(H_STATION)} studs** dans les gares (greybox : `stationCableHeight = 12`, **à passer à {V.fr(H_STATION)}**) "
                f"pour que le siège (pince {V.fr(GRIP)} studs au-dessus du repose-pieds) frôle le quai ({V.fr(DECK)} stud) à "
                "l'embarquement. Attributs `CableHeight` et `CableOffset` posés sur chaque gare et chaque pylône.",
                "- **Socles** : gare aval 16 × 16, gare amont 12 × 12 (= `ChairStationSizes`, inchangés). La **cabine du "
                "perchman** déborde du socle côté +X (x de 8,4 à 13,6) sur son propre soubassement : soit le Lead mesure aussi "
                "le sol sous la cabine (proposition : échantillon supplémentaire), soit il cache le groupe `Cabin` quand le "
                "sol descend de plus de 1 stud.",
                "- **Sens** : −Z Roblox = haut de la ligne (gares et pylônes). Câble montant côté +X (`Cable_R`), descendant "
                "côté −X (`Cable_L`) ; siège posé avec LookVector = sens de la marche.",
                "- **Sièges** : pivot au bas du siège ; `Grip` = point du câble ; garde-corps `Bar` à relever (0 → 100°, axe X "
                "de `BarHinge`) en gare et à abaisser après l'embarquement (U3, télésièges animés).",
                "- **Paliers** (DEC-056, DEC-077) : `_Look2` et `_Look1` gardent la même emprise et les mêmes repères : "
                "remplacer au même CFrame."]
    combos = ["- **Ligne complète** (voir `kit_chair_ligne.png`) : `StationBottom_A` + `Pylon_A` tous les 40 studs "
              "(`PylonSpacing`) + `StationTop_A`, sièges tous les 40 studs sur chaque câble (`hangerSpacing`).",
              "- **File d'attente** : poteaux rouges et cordons du lot D (`MET_KitSlope_QueuePost_Red`, `QueueRope_*`, DEC-078) "
              "depuis le repère `Queue` jusqu'aux portillons.",
              "- **Vieux télésiège d'Émile** (histoire) : il garde ses objets P7 (`MET_Lift_ChairSeat_A`) ; ce kit sert au "
              "télésiège 4 places construit par le joueur (alpha, lot 2)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Contrat avec le code (à valider par le Lead)", contract),
            ("Combinaisons proposées", combos)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot H de `docs/reports/art-inventaire-planches-2026-12-09.md` ; étape U3 "
         "(télésièges animés).",
         "", "Planches suivies (`assets/references/objets/`) : **67** (télésiège des 3 paliers), **27** (gare de départ : poulie, "
         "portillons, cabine du perchman, charpente, enseigne), **05** (pylône à balanciers), **06** (siège 4 places). Aucun "
         "texte ni logo (DEC-050) : enseigne vierge, protection rouge unie. Palier 1 en bruns, gris et blanc (DEC-077).",
         "", "Planches de contrôle : `assets/models/kit_chair/kit_chair_sheet.png` (objets étiquetés, avatar de 5 studs) et "
         "`kit_chair_ligne.png` (ligne composée : gare aval, 2 pylônes, gare amont, câbles et sièges, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Contrat du greybox à ajuster par le Lead (écart des câbles 10, câble des gares à 9,7) : sans ce changement, les "
          "sièges se touchent et flottent en gare.",
          "Animation (sièges qui avancent, poulie qui tourne, garde-corps) : code du Lead (U3) ; aucune animation dans les FBX. "
          "La poulie est une pièce fixe : pour la faire tourner, le Lead peut la séparer (proposition : groupe `Wheel` dans "
          "une version suivante).",
          "Câbles : non modélisés (Beam ou Parts posés par le code entre les repères).",
          "Ressources gratuites (DEC-083) : aucun télésiège libre de droits qui suive les planches dans les packs déjà "
          "téléchargés ; tout est modélisé."]
d = dict(title="Kit du télésiège 4 places (lot H)", script="model_kit_chair.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_chair_sheet.png", f"assets/models/{CAT}/kit_chair_ligne.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-chair-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
