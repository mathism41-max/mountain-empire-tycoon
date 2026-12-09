# model_kit_village.py : premier KIT REUTILISABLE du village (DEC-084, priorite du createur : agrandir et ameliorer le
# village). Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_village.py -- <racine> [--no-render]
# Produit : assets/blender/kit_village/kit_village.blend, assets/models/kit_village/<piece>.fbx (+ _parts.json),
#   assets/models/kit_village/recipes.json (assemblages des maisons, repere Roblox), planches kit_village_*.png,
#   tools/blender/finish_kit_village_studio.luau, docs/reports/import-kit-village-<date>.md
#
# GRILLE COMMUNE (Art Bible §35) : construction en STUDS, export en METRES (1 stud = 0,28 m).
#  - module horizontal 4 studs (murs de 8 et de 4), etage 10 studs, mur epais de 1 stud, socle de pierre de 1,5 stud ;
#  - pivot de chaque piece = son POINT D'ACCROCHE (origine du script, au sol de la piece), force par 2 micro-tetraedres
#    `_Anchor` (boite symetrique) : FinishImport (centre de la boite, bas de la boite) retombe exactement dessus ;
#  - murs, fenetres, volets, portes, jardinieres, socles, bandeaux, pignons : pivot = bas du mur, au milieu, sur la FACE
#    EXTERIEURE ; l'exterieur est +Y Blender = -Z Roblox (LookVector). Une fenetre se pose AU MEME CFrame que son mur ;
#  - toits : faitage le long de +Y local ; z = 0 a la pointe des glacons ; le haut des murs est a ROOF_BASE au-dessus ;
#  - aucune MeshPart ne collisionne (Parts simples posees par la finition), aucune lumiere : vitres et lanternes en Neon ;
#  - aucun texte, aucun chiffre, aucune marque (DEC-050) : enseignes VIERGES (piece <Modele>_Sign_WoodLight) ;
#  - palier 1 « blocs » (DEC-077) : pieces `Look1` en cles Block* (SmoothPlastic, bruns unis, gris pierre, blanc).
# Les maisons d'exemple sont assemblees UNIQUEMENT avec les pieces du kit (fonction place) puis fusionnees par matiere.
import bpy, bmesh, sys, os, math, json
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

# Cles ajoutees pour le kit (couleur et matiere posees par la finition, table EXTRA)
KIT_KEYS = {
    "Stripe": ("C8282E", "Fabric", 0.95, 0.0, False, "toile rayee des auvents et parasols (couleur posee par le code)"),
    "Pane": ("CFE3F0", "Glass", 0.05, 0.0, False, "vitrage clair de veranda (transparence 0,45 posee par la finition)"),
    "Oxblood": ("7B3328", "Wood", 0.80, 0.0, True, "bois peint sang-de-boeuf : volets"),
    "PaintFir": ("3C6B4E", "Wood", 0.75, 0.0, False, "bois peint vert sapin : volets"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises des braseros"),
    "BlockDark": ("6B4528", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : murs en blocs lisses brun fonce (DEC-077)"),
    "BlockLight": ("8A5A34", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : dalles de toit brun clair"),
    "BlockTimber": ("4A3020", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : poteaux et portes brun sombre"),
    "BlockStone": ("8C8C88", "SmoothPlastic", 0.60, 0.0, True, "palier 1 : socle gris pierre"),
}
for _k, _v in KIT_KEYS.items():
    V.VILLAGE_KEYS[_k] = _v
    K.PALETTE.setdefault(_k, _v)

# --- grille -----------------------------------------------------------------------------------------------------------
H = 10.0          # hauteur d'un etage (studs)
T = 1.0           # epaisseur des murs
PLINTH = 1.5      # socle de pierre ; le rez commence a 1,5 (seuil de porte = dessus du socle = dessus des terrasses)
EPS = 0.004       # retrait aux joints modulaires (evite les sommets confondus entre pieces voisines)
PITCH = 35.0
TP = math.tan(R(PITCH))
CP = math.cos(R(PITCH))
OV = 1.5          # debord d'egout
OVG = 1.5         # debord de pignon
Z0 = 1.0          # place des glacons sous l'egout
ROOF_BASE = Z0 + OV * TP   # hauteur du haut des murs dans le repere d'un toit (2,05)
TV = 0.5 / CP     # epaisseur verticale du voligeage
SV = 0.6 / CP     # epaisseur verticale de la neige
BAL_FLOOR = 2.0   # dessus du plancher du balcon dans son repere
STAIR_RISE = 11.5 # escalier exterieur : du sol au plancher de l'etage (socle + 1 etage)
WIN = (-1.5, 1.5, 3.5, 8.0)    # ouverture de fenetre (x0, x1, z0, z1) dans un mur de 8
DOOR = (-2.0, 2.0, 0.0, 7.5)   # ouverture de porte
SHOP = (-3.0, 3.0, 1.5, 8.0)   # ouverture de vitrine
LT_P, LT_D = 20.0, 6.8         # appentis : pente, avancee horizontale
AW_P, AW_D = 22.0, 4.0         # auvent : pente, avancee


def center_box(a):
    """Boite symetrique en X et Y autour de l'origine, posee au sol : pivot de FinishImport = origine du script."""
    hx = hy = zt = 0.0
    for b in a.bms.values():
        for v in b.verts:
            hx, hy, zt = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(zt, v.co.z)
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, zt))


def rod(a, key, p0, p1, r, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.normalized().to_track_quat("Z", "Y")
    a.cyl(key, r, d.length, tuple(p0), rot=tuple(q.to_euler()), seg=seg)


def opening(kind):
    return {"Window": WIN, "Door": DOOR, "Shop": SHOP}.get(kind)


def slab_with_hole(a, key, w, h, op, y0=-T, y1=0.0, grain=(1, 0, 0)):
    hw = w / 2 - EPS
    if not op:
        a.bx(key, (-hw, y0, 0), (hw, y1, h), grain=grain)
        return
    x0, x1, z0, z1 = op
    a.bx(key, (-hw, y0, 0), (x0, y1, h), grain=grain)
    a.bx(key, (x1, y0, 0), (hw, y1, h), grain=grain)
    if z0 > 0:
        a.bx(key, (x0, y0, 0), (x1, y1, z0), grain=grain)
    a.bx(key, (x0, y0, z1), (x1, y1, h), grain=grain)


def wall_snaps(w, h=H):
    return {"Snap_L": ((-w / 2, 0, 0), None), "Snap_R": ((w / 2, 0, 0), None), "Snap_Up": ((0, 0, h), None)}


# =========================================================================================================
# MURS (pivot : bas, milieu, face exterieure ; exterieur +Y)
WALL_KEY = {"Wood": "WoodDark", "Stone": "Stone", "Plaster": "Plaster"}


def p_wall(a, mat, kind, w=8.0):
    key = WALL_KEY[mat]
    op = opening(kind)
    slab_with_hole(a, key, w, H, op)
    hw = w / 2 - EPS
    cols = V.Cols()
    if kind == "Door":
        x0, x1, z0, z1 = op
        cols.add("Wall_L", (-w / 2, -T, 0), (x0, 0, H))
        cols.add("Wall_R", (x1, -T, 0), (w / 2, 0, H))
        cols.add("Wall_T", (x0, -T, z1), (x1, 0, H))
    else:
        cols.add("Wall", (-w / 2, -T, 0), (w / 2, 0, H))
    if mat == "Wood":
        a.bx("Timber", (-hw, 0, 0), (hw, 0.14, 0.45))
        a.bx("Timber", (-hw, 0, H - 0.45), (hw, 0.14, H))
    elif mat == "Stone":
        if op:
            x0, x1, z0, z1 = op
            a.bx("Timber", (x0 - 0.7, -0.3, z1), (x1 + 0.7, 0.18, z1 + 0.75), bevel=0.04)
    else:   # enduit a colombages
        a.bx("Timber", (-hw, 0, 0), (hw, 0.14, 0.5))
        a.bx("Timber", (-hw, 0, H - 0.5), (hw, 0.14, H))
        a.bx("Timber", (-hw, 0, 0.5), (-hw + 0.3, 0.14, H - 0.5))
        a.bx("Timber", (hw - 0.3, 0, 0.5), (hw, 0.14, H - 0.5))
        if not op:
            if w >= 8:
                a.beam("Timber", (-hw + 0.35, 0.07, 0.6), (hw - 0.35, 0.07, H - 0.6), 0.14, 0.45)
                a.beam("Timber", (hw - 0.35, 0.07, 0.6), (-hw + 0.35, 0.07, H - 0.6), 0.14, 0.45)
            else:
                a.beam("Timber", (-hw + 0.35, 0.07, 0.6), (hw - 0.35, 0.07, H - 0.6), 0.14, 0.45)
        else:
            x0, x1, z0, z1 = op
            for xa, xb in ((x0 - 0.45, x0), (x1, x1 + 0.45)):
                a.bx("Timber", (xa, 0, 0.5), (xb, 0.14, H - 0.5))
            a.bx("Timber", (x0, 0, z1), (x1, 0.14, z1 + 0.45))
            if z0 > 0.5:
                a.bx("Timber", (x0, 0, z0 - 0.45), (x1, 0.14, z0))
            zt = z0 - 0.45 if z0 > 2 else 4.0
            a.beam("Timber", (-hw + 0.35, 0.07, 0.6), (x0 - 0.5, 0.07, zt), 0.14, 0.4)
            a.beam("Timber", (hw - 0.35, 0.07, 0.6), (x1 + 0.5, 0.07, zt), 0.14, 0.4)
    return dict(cols=cols, markers=wall_snaps(w))


def p_wall_look1(a, kind, w=8.0):
    op = opening(kind)
    slab_with_hole(a, "BlockDark", w, H, op)
    if kind == "Window":
        x0, x1, z0, z1 = op
        a.bx("GlassDark", (x0, -0.6, z0), (x1, -0.5, z1))
    elif kind == "Door":
        x0, x1, z0, z1 = op
        a.bx("BlockTimber", (x0, -0.6, 0), (x1, -0.4, z1))
    cols = V.Cols()
    cols.add("Wall", (-w / 2, -T, 0), (w / 2, 0, H))
    return dict(cols=cols, markers=wall_snaps(w))


# --- angles (pivot : coin exterieur ; occupe x, y dans [-1,0 ; 0,4] : murs vers -X et -Y) -------------------------------
def p_corner(a, kind):
    if kind == "Timber":
        a.bx("Timber", (-1.0, -1.0, 0), (0.4, 0.4, H))
    elif kind == "Stone":
        a.bx("Stone", (-1.0, -1.0, 0), (0.3, 0.3, H))
        for i in range(5):
            z0 = i * 2.0
            lx = i % 2 == 0
            mn = (-2.2 if lx else -1.0, -1.0 if lx else -2.2, z0 + 0.04)
            a.bx("Concrete", mn, (0.4, 0.4, z0 + 2.0 - 0.04), bevel=0.08)
    else:
        a.bx("BlockTimber", (-1.0, -1.0, 0), (0.4, 0.4, H))
    return dict(markers={"Corner": ((0, 0, 0), None), "Snap_Up": ((0, 0, H), None)})


# --- socles et bandeaux -------------------------------------------------------------------------------------------------
def p_plinth(a, w, key="Stone", cap="Concrete"):
    hw = w / 2 - EPS
    a.bx(key, (-hw, -T, 0), (hw, 0.3, PLINTH))
    if cap:
        a.bx(cap, (-hw, -0.05, PLINTH - 0.18), (hw, 0.38, PLINTH + 0.02))
    a.bx("Snow", (-hw, 0.02, PLINTH + 0.02 if cap else PLINTH), (hw, 0.36, PLINTH + 0.16))
    cols = V.Cols()
    cols.add("Plinth", (-w / 2, -T, 0), (w / 2, 0.3, PLINTH))
    m = wall_snaps(w, PLINTH)
    return dict(cols=cols, markers=m)


def p_plinth_corner(a, key="Stone", cap="Concrete"):
    a.bx(key, (-1.0, -1.0, 0), (0.4, 0.4, PLINTH))
    if cap:
        a.bx(cap, (-1.0, -1.0, PLINTH - 0.18), (0.46, 0.46, PLINTH + 0.02))
    a.bx("Snow", (-1.0, -1.0, PLINTH + 0.02), (0.44, 0.44, PLINTH + 0.18))
    return dict(markers={"Corner": ((0, 0, 0), None)})


def p_band(a, w):
    hw = w / 2 - EPS
    a.bx("Timber", (-hw, -0.3, 0), (hw, 0.3, 0.6))
    a.bx("Snow", (-hw, 0.0, 0.6), (hw, 0.28, 0.72))
    return dict(markers=wall_snaps(w, 0.6))


# =========================================================================================================
# OUVERTURES (meme pivot que le mur de 8 qui les porte)
def window_trim(a, op, tr=0.32, key="WoodLight"):
    x0, x1, z0, z1 = op
    a.bx(key, (x0 - tr, 0, max(z0 - 0.05, 0)), (x0, 0.18, z1 + tr), grain=(0, 0, 1))
    a.bx(key, (x1, 0, max(z0 - 0.05, 0)), (x1 + tr, 0.18, z1 + tr), grain=(0, 0, 1))
    a.bx(key, (x0, 0, z1), (x1, 0.18, z1 + tr))


def sill(a, op):
    x0, x1, z0, z1 = op
    a.bx("Concrete", (x0 - 0.5, -0.5, z0 - 0.32), (x1 + 0.5, 0.55, z0))
    a.bx("Snow", (x0 - 0.4, -0.3, z0), (x1 + 0.4, 0.5, z0 + 0.18), bevel=0.06, smooth=True)


def drip_head(a, op, tr=0.32):
    x0, x1, z0, z1 = op
    a.bx("Timber", (x0 - 0.6, 0, z1 + tr), (x1 + 0.6, 0.4, z1 + tr + 0.25))
    a.bx("Snow", (x0 - 0.55, 0.02, z1 + tr + 0.25), (x1 + 0.55, 0.42, z1 + tr + 0.4))


def p_window(a):
    x0, x1, z0, z1 = WIN
    window_trim(a, WIN)
    a.bx("Glass", (x0, -0.55, z0), (x1, -0.45, z1))
    zm = z0 + (z1 - z0) * 0.6
    a.bx("WoodLight", (-0.08, -0.45, z0), (0.08, -0.32, z1), grain=(0, 0, 1))
    a.bx("WoodLight", (x0, -0.45, zm - 0.08), (x1, -0.32, zm + 0.08))
    sill(a, WIN)
    drip_head(a, WIN)
    return dict(markers={"Glow": ((0, -0.4, (z0 + z1) / 2), (0, 1, 0))})


def p_window_shop(a):
    x0, x1, z0, z1 = SHOP
    window_trim(a, SHOP, tr=0.4)
    a.bx("Glass", (x0, -0.6, z0), (x1, -0.5, z1))
    for x in (x0 + (x1 - x0) / 3, x0 + 2 * (x1 - x0) / 3):
        a.bx("WoodLight", (x - 0.1, -0.5, z0), (x + 0.1, -0.32, z1 - 1.6), grain=(0, 0, 1))
    a.bx("WoodLight", (x0, -0.5, z1 - 1.6), (x1, -0.32, z1 - 1.4))
    a.bx("WoodLight", (x0, -0.5, z1 - 1.4 + 0.5), (x1, -0.32, z1 - 1.4 + 0.65))
    a.bx("WoodLight", (x0, -0.95, z0), (x1, -0.62, z0 + 0.35))   # tablette de vitrine
    a.bx("Timber", (x0 - 0.4, 0, 0), (x1 + 0.4, 0.25, z0 - 0.3))   # allege en planches
    sill(a, SHOP)
    drip_head(a, SHOP, tr=0.4)
    return dict(markers={"Glow": ((0, -0.5, (z0 + z1) / 2), (0, 1, 0)), "Display": ((0, -0.8, z0 + 0.35), (0, 1, 0))})


def p_shutters(a):
    x0, x1, z0, z1 = WIN
    lw = (x1 - x0) / 2
    for s in (-1, 1):
        xa, xb = (x1 + 0.34, x1 + 0.34 + lw) if s > 0 else (x0 - 0.34 - lw, x0 - 0.34)
        a.bx("Timber", (xa, 0.2, z0 - 0.05), (xb, 0.34, z1 + 0.05))
        for zb in (z0 + 0.4, z1 - 0.7):
            a.bx("Timber", (xa + 0.1, 0.34, zb), (xb - 0.1, 0.44, zb + 0.3))
        a.beam("Timber", (xa + 0.2, 0.39, z0 + 0.75), (xb - 0.2, 0.39, z1 - 0.75), 0.1, 0.25)
    return dict(groups_doc=["Volets ouverts (cle `Timber`, recolorable : `PaintFir`, `Oxblood`)."])


def p_door_plank(a):
    x0, x1, z0, z1 = DOOR
    window_trim(a, DOOR, tr=0.35)
    n = 4
    bw = (x1 - x0) / n
    for i in range(n):
        a.bx("Timber", (x0 + i * bw + 0.02, -0.5, 0), (x0 + (i + 1) * bw - 0.02, -0.3, z1), grain=(0, 0, 1))
    for zb in (1.1, z1 - 1.6):
        a.bx("Iron", (x0 + 0.1, -0.3, zb), (x0 + 2.6, -0.2, zb + 0.18))
    a.bx("Iron", (x1 - 0.7, -0.3, 3.5), (x1 - 0.45, -0.1, 4.1))
    a.bx("Iron", (x1 - 0.72, -0.1, 3.55), (x1 - 0.43, 0.05, 3.75))
    a.bx("Glass", (-0.7, -0.31, z1 - 2.2), (0.7, -0.27, z1 - 1.2))
    a.bx("Iron", (-0.05, -0.29, z1 - 2.2), (0.05, -0.22, z1 - 1.2))
    drip_head(a, DOOR, tr=0.35)
    return dict(markers={"Door": ((0, 0.6, 0), (0, 1, 0))})


def p_door_glazed(a):
    x0, x1, z0, z1 = DOOR
    window_trim(a, DOOR, tr=0.35)
    a.bx("WoodLight", (x0, -0.5, 0), (x0 + 0.4, -0.3, z1), grain=(0, 0, 1))
    a.bx("WoodLight", (x1 - 0.4, -0.5, 0), (x1, -0.3, z1), grain=(0, 0, 1))
    a.bx("WoodLight", (-0.1, -0.5, 0), (0.1, -0.3, z1), grain=(0, 0, 1))
    for za, zb in ((0, 2.2), (z1 - 0.4, z1), (4.6, 4.75)):
        a.bx("WoodLight", (x0 + 0.4, -0.5, za), (x1 - 0.4, -0.3, zb))
    a.bx("Glass", (x0 + 0.4, -0.45, 2.2), (x1 - 0.4, -0.4, z1 - 0.4))
    for s in (-1, 1):
        a.bx("Iron", (s * 0.35 - 0.06, -0.3, 3.6), (s * 0.35 + 0.06, -0.12, 4.2))
    drip_head(a, DOOR, tr=0.35)
    return dict(markers={"Door": ((0, 0.6, 0), (0, 1, 0)), "Glow": ((0, -0.4, 4.6), (0, 1, 0))})


def p_flowerbox(a):
    x0, x1, z0, z1 = WIN
    a.bx("WoodLight", (x0 - 0.3, 0.55, z0 - 1.25), (x1 + 0.3, 1.35, z0 - 0.35))
    for x in (x0 + 0.1, x1 - 0.1):
        a.beam("Iron", (x, 0.0, z0 - 2.0), (x, 0.9, z0 - 1.25), 0.1, 0.1)
    a.bx("Snow", (x0 - 0.25, 0.6, z0 - 0.35), (x1 + 0.25, 1.3, z0 - 0.22), bevel=0.05, smooth=True)
    for x in (-1.0, 0.0, 1.0):
        a.cone("Fir", 0.42, 1.2, (x, 0.95, z0 - 0.3), seg=6, star=0.3, twist=x)
        a.cone("Snow", 0.18, 0.3, (x, 0.95, z0 + 0.65), seg=5)
    return {}


# =========================================================================================================
# PIGNONS (pivot : bas du triangle = haut du mur, milieu, face exterieure)
def p_gable(a, S, mat):
    hgt = S / 2 * TP
    hw = S / 2 - EPS
    key = WALL_KEY[mat]
    vs = a.prism_y(key, [(-hw, 0.0), (hw, 0.0), (0.0, hgt + 0.35)], -T, 0.0)
    a.tag(key, vs, Vector((0, 0, 1)))
    a.bx("Timber", (-hw, -0.3, 0), (hw, 0.25, 0.6))
    ww, wz0 = (2.0, 1.2) if S <= 16 else (2.4, 1.5)
    wz1 = wz0 + ww * 1.25
    a.bx("WoodLight", (-ww / 2 - 0.25, 0, wz0 - 0.05), (ww / 2 + 0.25, 0.14, wz1 + 0.25))
    a.bx("Glass", (-ww / 2, 0.14, wz0), (ww / 2, 0.2, wz1))
    a.bx("WoodLight", (-0.07, 0.2, wz0), (0.07, 0.28, wz1))
    a.bx("WoodLight", (-ww / 2, 0.2, (wz0 + wz1) / 2 - 0.07), (ww / 2, 0.28, (wz0 + wz1) / 2 + 0.07))
    a.bx("Concrete", (-ww / 2 - 0.35, -0.2, wz0 - 0.3), (ww / 2 + 0.35, 0.5, wz0))
    a.bx("Snow", (-ww / 2 - 0.3, 0.0, wz0), (ww / 2 + 0.3, 0.45, wz0 + 0.16), bevel=0.05, smooth=True)
    if mat == "Plaster":
        for s in (-1, 1):
            a.beam("Timber", (s * (hw - 1.2), 0.07, 0.6), (s * (ww / 2 + 0.7), 0.07, wz1 + 0.6 + (S - 16) * 0.12), 0.14, 0.42)
            a.bx("Timber", (s * (ww / 2 + 0.25) - 0.2, 0, 0.6), (s * (ww / 2 + 0.25) + 0.2, 0.14, wz0 - 0.3))
    else:
        for x in ([-4.5, 4.5] if S > 16 else []):
            top = (S / 2 - abs(x)) * TP
            a.bx("Timber", (x - 0.2, 0, 0.6), (x + 0.2, 0.12, top - 0.3))
    return dict(markers={"Snap_Base": ((0, 0, 0), None), "Glow": ((0, 0.2, (wz0 + wz1) / 2), (0, 1, 0))})


# =========================================================================================================
# TOITS (faitage le long de +Y local, portee S le long de X ; z = 0 a la pointe des glacons ; haut des murs a ROOF_BASE)
def roof_dims(S):
    E = S / 2 + OV
    return E, E * TP


def roof_markers(S, y=0.0):
    E, zr = roof_dims(S)
    return {"WallTop": ((0, y, ROOF_BASE), None), "Ridge": ((0, y, Z0 + zr + TV + SV), None)}


def roof_shell(a, S, y0, y1, snow_y1=None):
    E, zr = roof_dims(S)
    vs = a.prism_y("WoodDark", [(-E, Z0), (-E, Z0 + TV), (0, Z0 + zr + TV), (E, Z0 + TV), (E, Z0), (0, Z0 + zr)], y0, y1)
    a.tag("WoodDark", vs, Vector((0, 1, 0)))
    s1 = y1 if snow_y1 is None else snow_y1
    a.prism_y("Snow", [(-E - 0.25, Z0 + TV - 0.05), (0, Z0 + zr + TV - 0.05), (E + 0.25, Z0 + TV - 0.05),
                       (E + 0.25, Z0 + TV + SV * 0.8), (0, Z0 + zr + TV + SV), (-E - 0.25, Z0 + TV + SV * 0.8)], y0, s1)
    L = s1 - y0
    a.cyl("Snow", 0.55, L, (0, y0, Z0 + zr + TV + SV - 0.25), rot=(R(-90), 0, 0), seg=8)
    for s in (-1, 1):
        a.cyl("Snow", 0.3, L, (s * (E + 0.15), y0, Z0 + TV + SV * 0.4), rot=(R(-90), 0, 0), seg=8)


def zu(S, x):
    E, zr = roof_dims(S)
    return Z0 + (E - abs(x)) * TP


def p_roof_mid(a, S, L):
    y0, y1 = -L / 2 + EPS, L / 2 - EPS
    roof_shell(a, S, y0, y1)
    E, zr = roof_dims(S)
    for s in (-1, 1):
        for i in range(int(L // 2)):
            y = -L / 2 + 1 + 2 * i
            xi, xo = s * (S / 2 - 0.8), s * (E - 0.05)
            a.beam("Timber", (xi, y, zu(S, xi) - 0.25), (xo, y, zu(S, xo) - 0.25), 0.35, 0.45)
        V.icicles_y(a, y0 + 0.6, y1 - 0.6, s * (E + 0.05), Z0 + 0.05, max(1, int(L // 3)), hmax=0.9, seed=s + L)
    return dict(markers=roof_markers(S))


def p_roof_end(a, S):
    E, zr = roof_dims(S)
    roof_shell(a, S, 0.0, OVG, snow_y1=OVG + 0.25)
    for s in (-1, 1):
        a.beam("Timber", (s * (E + 0.02), OVG + 0.05, Z0 + TV * 0.4), (0, OVG + 0.05, Z0 + zr + TV * 0.4), 0.3, 1.0)
        x = s * S / 4
        a.bx("Timber", (x - 0.3, -0.6, zu(S, x) - 0.7), (x + 0.3, OVG + 0.2, zu(S, x) + 0.02))
        V.icicles_y(a, 0.3, OVG, s * (E + 0.05), Z0 + 0.05, 1, hmax=0.9, seed=s * 3)
    a.bx("Timber", (-0.35, -0.6, Z0 + zr - 0.8), (0.35, OVG + 0.25, Z0 + zr + 0.02))
    return dict(markers=roof_markers(S))


def p_roof_hip(a, S):
    """Croupe : pivot dans le plan du mur d'extremite ; la piece couvre S/2 vers l'interieur (-Y) + le debord."""
    E, zr = roof_dims(S)
    yI, yO = -S / 2, OV
    pts = [(-E, yI, Z0), (E, yI, Z0), (E, yO, Z0), (-E, yO, Z0), (-E, yI, Z0 + TV), (E, yI, Z0 + TV), (E, yO, Z0 + TV),
           (-E, yO, Z0 + TV), (0, yI, Z0 + zr + TV)]
    a.hull("WoodDark", pts)
    e = 0.25
    sp = [(-E - e, yI, Z0 + TV - 0.05), (E + e, yI, Z0 + TV - 0.05), (E + e, yO + e, Z0 + TV - 0.05), (-E - e, yO + e, Z0 + TV - 0.05),
          (-E - e, yI, Z0 + TV + SV * 0.8), (E + e, yI, Z0 + TV + SV * 0.8), (E + e, yO + e, Z0 + TV + SV * 0.8),
          (-E - e, yO + e, Z0 + TV + SV * 0.8), (0, yI, Z0 + zr + TV + SV)]
    a.hull("Snow", sp)
    for s in (-1, 1):
        rod(a, "Snow", (s * (E + 0.12), yO + 0.12, Z0 + TV + SV * 0.55), (0, yI, Z0 + zr + TV + SV - 0.2), 0.45)
        rod(a, "Snow", (s * (E + 0.15), yI, Z0 + TV + SV * 0.4), (s * (E + 0.15), yO + 0.15, Z0 + TV + SV * 0.4), 0.3)
        V.icicles_y(a, yI + 1.0, yO - 0.5, s * (E + 0.05), Z0 + 0.05, 3, hmax=0.9, seed=s * 2)
    rod(a, "Snow", (-E - 0.15, yO + 0.15, Z0 + TV + SV * 0.4), (E + 0.15, yO + 0.15, Z0 + TV + SV * 0.4), 0.3)
    V.icicles(a, -E + 1.0, E - 1.0, yO + 0.05, Z0 + 0.05, 5, hmax=0.9, seed=1.3)
    a.cyl("Snow", 0.55, 0.6, (0, yI - EPS, Z0 + zr + TV + SV - 0.25), rot=(R(-90), 0, 0), seg=8)
    return dict(markers=roof_markers(S))


def p_leanto(a):
    tp = math.tan(R(LT_P))
    hw = 4 - EPS
    tv = 0.4 / math.cos(R(LT_P))
    sv = 0.5 / math.cos(R(LT_P))
    zh = Z0 + LT_D * tp
    vs = a.prism_x("WoodDark", [(0, zh), (LT_D, Z0), (LT_D, Z0 + tv), (0, zh + tv)], -hw, hw)
    a.tag("WoodDark", vs, Vector((0, 1, 0)))
    a.prism_x("Snow", [(0, zh + tv - 0.05), (LT_D + 0.25, Z0 + tv - 0.05), (LT_D + 0.25, Z0 + tv + sv * 0.8), (0, zh + tv + sv)],
              -hw + 0.1, hw - 0.1)
    a.cyl("Snow", 0.28, 2 * hw - 0.2, (-hw + 0.1, LT_D + 0.15, Z0 + tv + sv * 0.35), rot=(0, R(90), 0), seg=8)
    zb = Z0 + (LT_D - 6.0) * tp - 0.8
    a.bx("Timber", (-hw, 5.65, zb), (hw, 6.35, Z0 + (LT_D - 6.35) * tp + 0.02))
    a.bx("Timber", (-hw, 0, zh - 0.9), (hw, 0.45, zh + 0.02))
    for s in (-1, 1):
        x = s * (hw - 0.15)
        a.beam("Timber", (x, 0.0, zh + 0.1), (x, LT_D + 0.05, Z0 + 0.1), 0.3, 0.9)
    V.icicles(a, -3.4, 3.4, LT_D + 0.05, Z0 + 0.05, 4, hmax=0.9, seed=0.7)
    return dict(markers={"WallTop": ((0, 0, zh), None), "PostTop_L": ((-3.6, 6.0, zb), None), "PostTop_R": ((3.6, 6.0, zb), None)},
                zb=zb)


LEANTO_POST_Z = Z0 + (LT_D - 6.0) * math.tan(R(LT_P)) - 0.8   # dessous de la sabliere dans le repere de l'appentis


def p_roof_look1_mid(a, S, L):
    E = S / 2 + OV
    y0, y1 = -L / 2 + EPS, L / 2 - EPS
    a.bx("BlockLight", (-E, y0, 0), (E, y1, 1.2))
    a.bx("BlockDark", (-E + 1.5, y0, 1.2), (E - 1.5, y1, 2.4))
    a.bx("Snow", (-E + 1.4, y0, 2.4), (E - 1.4, y1, 3.1))
    for s in (-1, 1):
        a.bx("Snow", (min(s * E, s * (E - 1.5)), y0, 1.2), (max(s * E, s * (E - 1.5)), y1, 1.45))
    return dict(markers={"WallTop": ((0, 0, 0), None)})


def p_roof_look1_end(a, S):
    E = S / 2 + OV
    a.bx("BlockLight", (-E, 0, 0), (E, OVG, 1.2))
    a.bx("Snow", (-E, 0, 1.2), (E, OVG, 1.45))
    return dict(markers={"WallTop": ((0, 0, 0), None)})


# =========================================================================================================
# CHEMINEES, ESCALIERS, BALCONS, TERRASSES
def p_chimney_stone(a):
    smoke = V.chimney(a, 0, 0, 0, 7.6, w=2.4)
    return dict(markers={"Smoke_1": (smoke, (0, 0, 1))})


def p_chimney_stove(a):
    a.cyl("Iron", 0.32, 5.0, (0, 0, 0), seg=10)
    a.cyl("Iron", 0.42, 0.25, (0, 0, 2.0), seg=10)
    for i in range(3):
        ang = 2 * math.pi * i / 3
        a.beam("Iron", (0.3 * math.cos(ang), 0.3 * math.sin(ang), 4.9), (0.55 * math.cos(ang), 0.55 * math.sin(ang), 5.35), 0.06, 0.06)
    a.cone("Iron", 0.8, 0.5, (0, 0, 5.3), seg=10)
    a.cone("Snow", 0.72, 0.36, (0, 0, 5.56), seg=10)
    return dict(markers={"Smoke_1": ((0, 0, 5.15), (0, 0, 1))})


def p_steps(a, w=4.0):
    hw = w / 2
    for d, za, zb in ((3.0, 0.0, 0.5), (2.0, 0.5, 1.0), (1.0, 1.0, 1.5)):
        a.bx("Concrete", (-hw, 0.0, za), (hw, d, zb), bevel=0.04)
    for s in (-1, 1):
        V.drift(a, (s * (hw + 0.15), 1.3, 0), (0.55, 1.5, 0.55), key="SnowShade", sub=1)
    cols = V.Cols()
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-hw, 0, 0), (hw, d, zb))
    return dict(cols=cols, markers={"Top": ((0, 0.5, 1.5), (0, 1, 0)), "Bottom": ((0, 3.4, 0), (0, -1, 0))})


def p_stairs(a):
    n, run = 15, 1.0
    rise = STAIR_RISE / n
    X0 = -n * run / 2
    for s in (-1, 1):
        a.beam("Timber", (X0, s * 1.9, 0.05), (X0 + n * run, s * 1.9, STAIR_RISE - 0.3), 0.3, 1.1)
    for i in range(n):
        x = X0 + i * run
        a.bx("WoodLight", (x, -1.75, (i + 1) * rise - 0.22), (x + run + 0.05, 1.75, (i + 1) * rise), grain=(0, 1, 0))
    posts = (X0 + 0.5, 0.0, X0 + n * run - 0.5)
    for px in posts:
        zt = (math.floor(px - X0) + 1) * rise
        a.bx("Timber", (px - 0.2, 1.75, zt - 0.6), (px + 0.2, 2.15, zt + 3.3))
    za = (math.floor(posts[0] - X0) + 1) * rise + 3.3
    zb = (math.floor(posts[-1] - X0) + 1) * rise + 3.3
    a.beam("WoodLight", (posts[0], 1.95, za), (posts[-1], 1.95, zb), 0.32, 0.3)
    a.bx("Concrete", (X0 - 1.2, -2.2, 0), (X0 + 0.2, 2.2, 0.25), bevel=0.04)
    V.drift(a, (X0 - 0.4, -2.3, 0), (1.1, 0.7, 0.6), key="SnowShade", sub=1)
    cols = V.Cols()
    ang = math.atan(STAIR_RISE / (n * run))
    cols.add_c("Ramp", (0, 0, STAIR_RISE / 2), (math.hypot(n * run, STAIR_RISE), 3.6, 0.4), roty=-ang)
    return dict(cols=cols, markers={"Bottom": ((X0 - 0.6, 0, 0.25), (-1, 0, 0)), "Top": ((-X0, 0, STAIR_RISE), (1, 0, 0))})


def p_balcony(a, w=8.0, d=4.0):
    hw = w / 2 - EPS
    for i in range(4):
        y0 = i * 1.0 + 0.02
        a.bx("WoodLight", (-hw, y0, 1.55), (hw, y0 + 0.96, BAL_FLOOR), grain=(1, 0, 0))
    a.bx("Timber", (-hw, d - 0.3, 1.2), (hw, d, 1.55))
    for x in (-w / 2 + 1.0, w / 2 - 1.0):
        a.bx("Timber", (x - 0.3, 0, 1.0), (x + 0.3, d - 0.35, 1.55))
        a.beam("Timber", (x, 0.1, 0.2), (x, d - 1.0, 1.1), 0.5, 0.5)
    a.bx("SnowShade", (-hw + 0.3, d - 0.95, BAL_FLOOR), (hw - 0.3, d - 0.5, BAL_FLOOR + 0.15), bevel=0.05, smooth=True)
    cols = V.Cols()
    cols.add("Deck", (-w / 2, 0, 1.2), (w / 2, d, BAL_FLOOR))
    return dict(cols=cols, markers={"Floor": ((0, d / 2, BAL_FLOOR), None), "Rail_Front": ((0, d - 0.25, BAL_FLOOR), None),
                                    "Rail_L": ((-w / 2 + 0.25, d / 2, BAL_FLOOR), None), "Rail_R": ((w / 2 - 0.25, d / 2, BAL_FLOOR), None)})


BALUSTER = [(-0.3, 0.0), (0.3, 0.0), (0.3, 0.95), (0.12, 1.3), (0.3, 1.65), (0.3, 2.6), (-0.3, 2.6), (-0.3, 1.65),
            (-0.12, 1.3), (-0.3, 0.95)]


def p_railing(a, w):
    hw = w / 2
    for s in (-1, 1):
        a.bx("Timber", (s * hw - 0.22, -0.22, 0), (s * hw + 0.22, 0.22, 3.5))
        a.bx("Snow", (s * hw - 0.24, -0.24, 3.5), (s * hw + 0.24, 0.24, 3.66))
    a.bx("Timber", (-hw + 0.22, -0.14, 0.15), (hw - 0.22, 0.14, 0.45))
    a.bx("WoodLight", (-hw + 0.22, -0.24, 3.05), (hw - 0.22, 0.24, 3.4), grain=(1, 0, 0))
    a.bx("Snow", (-hw + 0.22, -0.22, 3.4), (hw - 0.22, 0.22, 3.55))
    for i in range(int(w) - 1):
        a.prism("WoodLight", BALUSTER, 0.14, (-hw + 1.0 + i, 0, 0.45))
    cols = V.Cols()
    cols.add("Rail", (-hw, -0.25, 0), (hw, 0.25, 3.5))
    return dict(cols=cols, markers=wall_snaps(w, 3.5))


def p_deck(a, w=4.0):
    hw = w / 2 - EPS
    for i in range(5):
        y0 = -2 + i * 0.8 + 0.025
        a.bx("WoodLight", (-hw, y0, 1.2), (hw, y0 + 0.75, PLINTH), grain=(1, 0, 0))
    xs = (-1.3, 1.3) if w <= 4 else (-w / 2 + 0.7, 0.0, w / 2 - 0.7)
    for x in (-w / 2 + 0.7, w / 2 - 0.7):
        a.bx("Timber", (x - 0.25, -2 + EPS, 0.6), (x + 0.25, 2 - EPS, 1.2))
    for x in xs:
        for y in (-1.3, 1.3):
            a.bx("Stone", (x - 0.45, y - 0.45, 0), (x + 0.45, y + 0.45, 0.6))
    cols = V.Cols()
    cols.add("Deck", (-w / 2, -2, 0), (w / 2, 2, PLINTH))
    return dict(cols=cols, markers={"Floor": ((0, 0, PLINTH), None)})


def p_stilt(a, h=10.0):
    a.bx("Stone", (-0.65, -0.65, 0), (0.65, 0.65, 0.8))
    a.bx("Timber", (-0.35, -0.35, 0.8), (0.35, 0.35, h))
    a.bx("Iron", (-0.4, -0.4, h - 1.2), (0.4, 0.4, h - 0.95))
    cols = V.Cols()
    cols.add("Stilt", (-0.65, -0.65, 0), (0.65, 0.65, h))
    return dict(cols=cols, markers={"Top": ((0, 0, h), None)})


def p_post(a, h=8.0):
    a.bx("Stone", (-0.6, -0.6, 0), (0.6, 0.6, 0.6), bevel=0.05)
    a.bx("Timber", (-0.35, -0.35, 0.6), (0.35, 0.35, h), bevel=0.04)
    for s in (-1, 1):
        a.beam("Timber", (s * 0.3, 0, h - 1.9), (s * 1.7, 0, h - 0.05), 0.3, 0.3)
    cols = V.Cols()
    cols.add("Post", (-0.6, -0.6, 0), (0.6, 0.6, h))
    return dict(cols=cols, markers={"Top": ((0, 0, h), None)})


# =========================================================================================================
# CLOTURES
def p_fence_rail(a, w=8.0):
    hw = w / 2
    for s in (-1, 1):
        a.cyl("Bark", 0.3, 3.2, (s * hw, 0, 0), seg=8)
        a.cyl("Snow", 0.34, 0.2, (s * hw, 0, 3.2), r2=0.18, seg=8)
    for z in (1.2, 2.5):
        a.beam("WoodLight", (-hw + 0.25, 0, z), (hw - 0.25, 0, z), 0.32, 0.42)
    a.bx("Snow", (-hw + 0.3, -0.17, 2.71), (hw - 0.3, 0.17, 2.86), bevel=0.05, smooth=True)
    cols = V.Cols()
    cols.add("Fence", (-hw, -0.35, 0), (hw, 0.35, 3.2))
    return dict(cols=cols, markers=wall_snaps(w, 3.2))


PICKET = [(-0.25, 0.0), (0.25, 0.0), (0.25, 2.6), (0.0, 3.0), (-0.25, 2.6)]


def p_fence_picket(a, w=8.0):
    hw = w / 2
    for s in (-1, 1):
        a.bx("Timber", (s * hw - 0.22, -0.22, 0), (s * hw + 0.22, 0.22, 3.4), bevel=0.03)
        a.bx("Snow", (s * hw - 0.24, -0.24, 3.4), (s * hw + 0.24, 0.24, 3.56), bevel=0.05, smooth=True)
    for z in (0.7, 2.1):
        a.bx("Timber", (-hw + 0.22, -0.34, z), (hw - 0.22, -0.1, z + 0.3))
    for i in range(9):
        a.prism("WoodLight", PICKET, 0.12, (-3.2 + 0.8 * i, 0.0, 0.15))
    a.bx("Snow", (-hw + 0.25, -0.34, 1.0), (hw - 0.25, -0.1, 1.1))
    cols = V.Cols()
    cols.add("Fence", (-hw, -0.35, 0), (hw, 0.35, 3.4))
    return dict(cols=cols, markers=wall_snaps(w, 3.4))


def p_fence_gate(a):
    for s in (-1, 1):
        a.bx("Timber", (s * 2.0 - 0.25, -0.25, 0), (s * 2.0 + 0.25, 0.25, 3.8), bevel=0.03)
        a.cone("Timber", 0.3, 0.45, (s * 2.0, 0, 3.8), seg=6)
        a.cyl("Snow", 0.26, 0.18, (s * 2.0, 0, 4.1), r2=0.1, seg=6)
    for z in (0.7, 2.1):
        a.bx("Timber", (-1.7, -0.3, z), (1.7, -0.08, z + 0.3))
    a.beam("Timber", (-1.5, -0.19, 1.0), (1.5, -0.19, 2.1), 0.22, 0.25)
    for i in range(4):
        a.prism("WoodLight", PICKET, 0.12, (-1.2 + 0.8 * i, 0.0, 0.15))
    for z in (0.75, 2.15):
        a.bx("Iron", (-1.85, -0.34, z), (-1.3, -0.3, z + 0.2))
    a.bx("Iron", (1.35, -0.36, 1.5), (1.5, -0.2, 1.9))
    cols = V.Cols()
    cols.add("Gate", (-2.25, -0.35, 0), (2.25, 0.35, 3.8))
    return dict(cols=cols, markers=wall_snaps(4.0, 3.8))


def p_pillar_stone(a):
    a.bx("Stone", (-0.8, -0.8, 0), (0.8, 0.8, 3.6), bevel=0.05)
    a.bx("Concrete", (-0.95, -0.95, 3.6), (0.95, 0.95, 3.9), bevel=0.04)
    a.bx("Snow", (-0.9, -0.9, 3.9), (0.9, 0.9, 4.15), bevel=0.1, smooth=True)
    cols = V.Cols()
    cols.add("Pillar", (-0.8, -0.8, 0), (0.8, 0.8, 3.9))
    return dict(cols=cols, markers={"Rail_L": ((-0.8, 0, 0), None), "Rail_R": ((0.8, 0, 0), None)})


# =========================================================================================================
# ENSEIGNES VIERGES, LAMPADAIRES
def p_sign_board(a):
    c = V.sign_board(a, (0, 0.2, 1.1), 6.0, 1.6, t=0.25)
    for s in (-1, 1):
        a.bx("Iron", (s * 2.4 - 0.1, 0, 0.5), (s * 2.4 + 0.1, 0.1, 1.7))
    return dict(markers={"Sign": (c, (0, 1, 0))},
                groups_doc=["Panneau VIERGE `_Sign_WoodLight` (6 × 1,6 studs) : le mot vient d'un SurfaceGui posé par le jeu "
                            "sur la face avant (repère `Sign`, LookVector −Z). Se pose sur une façade, pivot dans le plan du mur."])


def p_sign_hanging(a):
    a.bx("Iron", (-0.35, 0, 1.9), (0.35, 0.15, 3.9))
    a.beam("Iron", (0, 0.1, 3.5), (0, 3.3, 3.5), 0.14, 0.14)
    a.beam("Iron", (0, 0.1, 2.2), (0, 2.2, 3.45), 0.1, 0.1)
    a.ico("Iron", 0.16, (0, 3.35, 3.5), sub=1)
    for y in (0.9, 2.7):
        a.beam("Iron", (0, y, 3.45), (0, y, 1.95), 0.06, 0.06)
    g = a.group
    a.group = "Sign"
    a.box("WoodLight", (0.2, 2.6, 1.8), (0, 1.8, 1.0), bevel=0.04, grain=(0, 1, 0))
    a.group = g
    for za, zb in ((0.0, 0.1), (1.9, 2.0)):
        a.bx("Timber", (-0.15, 0.4, za), (0.15, 3.2, zb))
    for y in (0.45, 3.15):
        a.bx("Timber", (-0.15, y - 0.05, 0.0), (0.15, y + 0.05, 2.0))
    a.bx("Snow", (-0.18, 0.45, 2.0), (0.18, 3.15, 2.14), bevel=0.04, smooth=True)
    return dict(markers={"Sign": ((0.11, 1.8, 1.0), (1, 0, 0)), "Sign_B": ((-0.11, 1.8, 1.0), (-1, 0, 0))},
                groups_doc=["Enseigne potence : panneau VIERGE `_Sign_WoodLight` perpendiculaire au mur, deux faces "
                            "(`Sign` vers +X Roblox, `Sign_B` vers −X) ; la potence se fixe dans le plan du mur."])


def p_sign_lit(a):
    c = V.sign_board(a, (0, 0.2, 1.0), 7.0, 1.6, t=0.25)
    marks = {"Sign": (c, (0, 1, 0))}
    for i, s in enumerate((-1, 1)):
        x = s * 2.2
        a.bx("Iron", (x - 0.15, 0, 1.95), (x + 0.15, 0.1, 2.35))
        a.beam("Iron", (x, 0.05, 2.15), (x, 0.9, 2.95), 0.1, 0.1)
        a.beam("Iron", (x, 0.9, 2.95), (x, 1.4, 2.75), 0.1, 0.1)
        a.cone("Iron", 0.42, 0.45, (x, 1.45, 2.3), seg=8)
        a.ico("Light", 0.2, (x, 1.45, 2.3), sub=1)
        marks[f"Light_{i + 1}"] = ((x, 1.45, 2.2), (0, -0.6, -1))
    return dict(markers=marks,
                groups_doc=["Enseigne éclairée : panneau VIERGE (7 × 1,6) et deux lampes col-de-cygne en `Neon` (`_Light`) ; "
                            "les lettres sont posées par le jeu (SurfaceGui, éventuellement `LightInfluence = 0` la nuit)."])


def p_lamp_street(a):
    a.cyl("Iron", 0.62, 0.5, (0, 0, 0), seg=8)
    a.cyl("Iron", 0.45, 0.9, (0, 0, 0.5), r2=0.3, seg=8)
    a.cyl("Iron", 0.2, 8.6, (0, 0, 1.4), r2=0.15, seg=8)
    for z in (3.0, 9.6):
        a.cyl("Iron", 0.28, 0.2, (0, 0, z), seg=8)
    a.bx("Iron", (-0.9, -0.07, 8.6), (0.9, 0.07, 8.75))
    for s in (-1, 1):
        a.ico("Iron", 0.12, (s * 0.9, 0, 8.68), sub=1)
    c = V.lantern(a, (0, 0, 9.8), s=1.4)
    a.cone("Snow", 0.66, 0.32, (0, 0, 11.1), seg=4, twist=R(45))
    cols = V.Cols()
    cols.add("Pole", (-0.6, -0.6, 0), (0.6, 0.6, 10.0))
    return dict(cols=cols, markers={"Light_1": (c, None)})


def p_lamp_wall(a):
    c = V.wall_lantern(a, "F", 0.0, 0.0, 0.35, s_=0.9)
    return dict(markers={"Light_1": (c, None), "Mount": ((0, 0, 1.0), (0, 1, 0))})


# =========================================================================================================
# TERRASSE (mobilier, braseros, plaids, guirlandes), AUVENT, VERANDA, BUCHER
def p_table(a):
    for i in range(3):
        y0 = -1.2 + i * 0.8 + 0.02
        a.bx("WoodLight", (-2.1, y0, 2.4), (2.1, y0 + 0.76, 2.65), grain=(1, 0, 0))
    for s in (-1, 1):
        x = s * 1.5
        a.bx("Timber", (x - 0.18, -0.95, 2.15), (x + 0.18, 0.95, 2.4))
        for sy in (-1, 1):
            a.beam("Timber", (x, sy * 0.85, 0), (x, sy * 0.15, 2.18), 0.3, 0.3)
    a.bx("Timber", (-1.5, -0.12, 0.9), (1.5, 0.12, 1.2))
    cols = V.Cols()
    cols.add("Table", (-2.1, -1.2, 0), (2.1, 1.2, 2.65))
    return dict(cols=cols, markers={"Top": ((0, 0, 2.65), None)})


def p_chair(a):
    a.bx("WoodLight", (-0.85, -0.8, 1.55), (0.85, 0.8, 1.75), grain=(1, 0, 0))
    for sx in (-1, 1):
        a.bx("Timber", (sx * 0.72 - 0.1, 0.52, 0), (sx * 0.72 + 0.1, 0.72, 1.55))
        a.bx("Timber", (sx * 0.72 - 0.1, -0.78, 0), (sx * 0.72 + 0.1, -0.58, 3.4))
    a.bx("Timber", (-0.85, -0.8, 3.0), (0.85, -0.58, 3.4))
    for x in (-0.42, 0.0, 0.42):
        a.bx("WoodLight", (x - 0.13, -0.76, 1.75), (x + 0.13, -0.66, 3.0), grain=(0, 0, 1))
    a.bx("Timber", (-0.72, -0.1, 0.5), (0.72, 0.1, 0.7))
    cols = V.Cols()
    cols.add("Seat", (-0.85, -0.8, 0), (0.85, 0.8, 1.75))
    return dict(cols=cols, markers={"Seat": ((0, 0, 1.75), (0, 1, 0)), "Plaid": ((0, -0.69, 3.4), (0, 1, 0))})


def p_bench(a):
    for i in range(3):
        y0 = -0.8 + i * 0.42
        a.bx("WoodLight", (-2.8, y0, 1.55), (2.8, y0 + 0.38, 1.75), grain=(1, 0, 0))
    for i, z in enumerate((2.2, 2.8)):
        a.box("WoodLight", (5.6, 0.14, 0.45), (0, -0.92 - 0.08 * i, z + 0.2), rot=(R(-10), 0, 0), grain=(1, 0, 0))
    for s in (-1, 1):
        x = s * 2.2
        a.beam("Iron", (x, 0.4, 0), (x, 0.3, 1.55), 0.16, 0.16)
        a.beam("Iron", (x, -0.75, 0), (x, -1.05, 3.3), 0.16, 0.16)
        a.bx("Iron", (x - 0.08, -0.85, 1.4), (x + 0.08, 0.45, 1.55))
    a.bx("Snow", (-2.7, -1.12, 3.32), (2.7, -0.92, 3.42), bevel=0.04, smooth=True)
    cols = V.Cols()
    cols.add("Seat", (-2.8, -0.85, 0), (2.8, 0.45, 1.75))
    return dict(cols=cols, markers={"Seat_1": ((-1.2, -0.2, 1.75), (0, 1, 0)), "Seat_2": ((1.2, -0.2, 1.75), (0, 1, 0))})


def p_parasol(a):
    V.parasol(a, 0, 0, 0, r=3.4, h=7.4, n=8, keys=("Stripe", "FabricCream"), snow=True)
    cols = V.Cols()
    cols.add("Mast", (-0.5, -0.5, 0), (0.5, 0.5, 7.4))
    return dict(cols=cols, groups_doc=["Toile en 2 clés : `_Stripe` (couleur posée par le code, comme l'auvent) et `_FabricCream`."])


def p_brasero(a):
    for i in range(3):
        ang = 2 * math.pi * i / 3 + 0.3
        a.beam("Iron", (1.1 * math.cos(ang), 1.1 * math.sin(ang), 0), (0.6 * math.cos(ang), 0.6 * math.sin(ang), 2.0), 0.14, 0.14)
    a.cyl("Iron", 0.65, 0.8, (0, 0, 1.9), r2=1.15, seg=12)
    a.cyl("Iron", 1.2, 0.12, (0, 0, 2.62), seg=12)
    for p0, p1 in (((-0.7, -0.2, 2.78), (0.7, 0.25, 2.92)), ((-0.25, 0.7, 2.95), (0.2, -0.7, 2.85))):
        rod(a, "Bark", p0, p1, 0.17, seg=6)
    a.ico("Fire", 0.78, (0, 0, 2.72), scale=(1, 1, 0.3), sub=1)
    cols = V.Cols()
    cols.add("Brasero", (-1.1, -1.1, 0), (1.1, 1.1, 2.8))
    return dict(cols=cols, markers={"Fire_1": ((0, 0, 3.1), (0, 0, 1))},
                groups_doc=["Braises `_Fire` en `Neon` (aucune lumière dans la pièce) ; flammes et chaleur : effets du jeu "
                            "sur `Fire_1` (ParticleEmitter, au plus une PointLight par terrasse, quota de lumières)."])


def p_plaid(a):
    a.bx("FabricCream", (-0.65, 0.1, 0.0), (0.65, 0.22, 1.45), bevel=0.04)
    a.bx("FabricCream", (-0.65, -0.32, 0.55), (0.65, -0.2, 1.45), bevel=0.04)
    a.bx("FabricCream", (-0.65, -0.32, 1.38), (0.65, 0.22, 1.6), bevel=0.08, smooth=True)
    for z in (0.3, 0.62):
        a.bx("Fabric", (-0.66, 0.2, z), (0.66, 0.25, z + 0.14))
    return dict(markers={"Hang": ((0, -0.05, 1.4), None)},
                groups_doc=["Plaid crème à bandes rouges plié sur un dossier : poser `Hang` sur le repère `Plaid` de la chaise "
                            "(pivot 1,4 stud sous le pli)."])


def p_garland(a):
    for s in (-1, 1):
        a.bx("Iron", (s * 4 - 0.08, -0.08, 1.3), (s * 4 + 0.08, 0.08, 1.75))
    V.garland(a, (-4, 0, 1.6), (4, 0, 1.6), 8, sag=0.9)
    return dict(markers={"Hook_L": ((-4, 0, 1.6), None), "Hook_R": ((4, 0, 1.6), None)},
                groups_doc=["Ampoules dans le groupe `Garland` (`_Garland_Light`, Neon) : le code les éteint le jour si besoin."])


def p_awning(a):
    tp = math.tan(R(AW_P))
    hw = 4 - EPS
    zb = 0.9
    zt = zb + AW_D * tp
    L = AW_D / math.cos(R(AW_P))
    for i in range(8):
        k = "Stripe" if i % 2 == 0 else "FabricCream"
        a.box(k, (1.0 - 2 * EPS, L, 0.06), (-3.5 + i, AW_D / 2, (zt + zb) / 2), rot=(R(-AW_P), 0, 0))
        prof = [(-0.5, 0.0), (0.5, 0.0), (0.5, -0.45), (0.0, -0.8), (-0.5, -0.45)]
        a.prism(k, [(px, pz) for px, pz in prof], 0.05, (-3.5 + i, AW_D + 0.02, zb))
    a.bx("Iron", (-hw, AW_D - 0.06, zb - 0.06), (hw, AW_D + 0.06, zb + 0.08))
    a.bx("Iron", (-hw, 0, zt - 0.1), (hw, 0.15, zt + 0.15))
    for s in (-1, 1):
        a.beam("Iron", (s * 3.95, 0.05, zt - 2.0), (s * 3.95, AW_D - 0.05, zb + 0.02), 0.1, 0.1)
    a.box("Snow", (7.6, L * 0.32, 0.14), (0, AW_D * 0.8, zb + AW_D * 0.2 * tp + 0.1), rot=(R(-AW_P), 0, 0), bevel=0.05, smooth=True)
    return dict(markers={"WallTop": ((0, 0, zt), None)},
                groups_doc=["Auvent rayé : bandes `_Stripe` (couleur posée par le code : rouge #C8282E, vert sapin #3C6B4E ou "
                            "bleu nuit #2B3A55, couleurs de la palette) et `_FabricCream`, lambrequin festonné, bras de fer. "
                            "Se fixe au mur au repère `WallTop` (haut de la toile)."])


def p_veranda_post(a):
    a.bx("Stone", (-0.6, -0.6, 0), (0.6, 0.6, 0.6), bevel=0.05)
    a.bx("Timber", (-0.4, -0.4, 0.6), (0.4, 0.4, H), bevel=0.04)
    cols = V.Cols()
    cols.add("Post", (-0.6, -0.6, 0), (0.6, 0.6, H))
    return dict(cols=cols, markers={"Top": ((0, 0, H), None)})


def p_veranda_panel(a, w=4.0):
    hw = w / 2 - 0.4
    for i in range(3):
        a.bx("WoodLight", (-hw + i * (2 * hw / 3) + 0.02, -0.15, 0), (-hw + (i + 1) * (2 * hw / 3) - 0.02, 0.15, 2.5),
             grain=(0, 0, 1))
    a.bx("Timber", (-hw, -0.25, 2.5), (hw, 0.3, 2.8))
    a.bx("Pane", (-hw, -0.04, 2.8), (hw, 0.04, 9.4))
    a.bx("Timber", (-0.08, -0.12, 2.8), (0.08, 0.12, 9.4))
    a.bx("Timber", (-hw, -0.12, 7.4), (hw, 0.12, 7.56))
    a.bx("Timber", (-hw, -0.2, 9.4), (hw, 0.2, H))
    cols = V.Cols()
    cols.add("Panel", (-w / 2, -0.25, 0), (w / 2, 0.25, H))
    return dict(cols=cols, markers=wall_snaps(w), transp={"Pane": 0.45})


def p_veranda_roof(a, w=4.0, d=8.6, pitch=12.0):
    tp = math.tan(R(pitch))
    hw = w / 2 - EPS
    zl = 0.9
    zh = zl + d * tp
    L = d / math.cos(R(pitch))
    a.box("Pane", (w - 2 * EPS, L, 0.08), (0, d / 2, (zh + zl) / 2 + 0.25), rot=(R(-pitch), 0, 0))
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        a.box("Timber", (0.4, L, 0.5), (x, d / 2, (zh + zl) / 2), rot=(R(-pitch), 0, 0))
        a.box("Snow", (0.5, L, 0.18), (x, d / 2, (zh + zl) / 2 + 0.33), rot=(R(-pitch), 0, 0), bevel=0.05, smooth=True)
    a.bx("Timber", (-hw, d - 0.7, zl - 0.35), (hw, d - 0.05, zl + 0.15))
    a.cyl("Snow", 0.28, 2 * hw, (-hw, d - 0.2, zl + 0.3), rot=(0, R(90), 0), seg=8)
    a.bx("Timber", (-hw, 0, zh - 0.4), (hw, 0.4, zh + 0.25))
    V.icicles(a, -hw + 0.4, hw - 0.4, d - 0.1, zl - 0.35, 2, hmax=0.5, seed=0.4)
    return dict(markers={"WallTop": ((0, 0, zh), None), "FrontBeam": ((0, d - 0.4, zl - 0.35), None)}, transp={"Pane": 0.45})


def p_woodpile(a):
    V.firewood(a, 0, 0, 0, length=4.0, rows=3, axis="X")
    for s in (-1, 1):
        a.bx("Timber", (s * 2.15 - 0.12, -0.12, 0), (s * 2.15 + 0.12, 0.12, 2.0))
    cols = V.Cols()
    cols.add("Pile", (-2.2, -1.0, 0), (2.2, 1.0, 1.8))
    return dict(cols=cols)


# =========================================================================================================
# CATALOGUE DES PIECES : nom court -> (fonction, arguments, largeur modulaire, famille, role)
PIECES = {}
WID = {}
ROLE = {}


def piece(short, fn, kw=None, w=None, role=""):
    PIECES[short] = (fn, kw or {})
    if w:
        WID[short] = w
    ROLE[short] = role


for mat, fr_ in (("Wood", "bois (bardage)"), ("Stone", "pierre"), ("Plaster", "crépi à colombages")):
    piece(f"Wall_{mat}_Plain8", p_wall, dict(mat=mat, kind=None, w=8.0), 8, f"mur plein {fr_}, 8 × 10")
    piece(f"Wall_{mat}_Plain4", p_wall, dict(mat=mat, kind=None, w=4.0), 4, f"mur plein {fr_}, 4 × 10")
    piece(f"Wall_{mat}_Window", p_wall, dict(mat=mat, kind="Window"), 8, f"mur {fr_} à ouverture de fenêtre 3 × 4,5")
    piece(f"Wall_{mat}_Door", p_wall, dict(mat=mat, kind="Door"), 8, f"mur {fr_} à ouverture de porte 4 × 7,5")
for mat, fr_ in (("Wood", "bois"), ("Plaster", "crépi")):
    piece(f"Wall_{mat}_Shop", p_wall, dict(mat=mat, kind="Shop"), 8, f"mur {fr_} à ouverture de vitrine 6 × 6,5")
piece("Corner_Timber", p_corner, dict(kind="Timber"), None, "poteau d'angle (bois et crépi)")
piece("Corner_Stone", p_corner, dict(kind="Stone"), None, "angle en pierres de taille alternées")
piece("Plinth_8", p_plinth, dict(w=8.0), 8, "socle de pierre 8 × 1,5 avec couvertine et neige")
piece("Plinth_4", p_plinth, dict(w=4.0), 4, "socle de pierre 4 × 1,5")
piece("Plinth_Corner", p_plinth_corner, {}, None, "angle du socle")
piece("Band_8", p_band, dict(w=8.0), 8, "bandeau d'étage (cache le joint entre étages)")
piece("Band_4", p_band, dict(w=4.0), 4, "bandeau d'étage 4")
piece("Window_A", p_window, {}, None, "fenêtre à croisillon, appui et linteau enneigés")
piece("Window_Shop", p_window_shop, {}, None, "vitrine agrandie (tablette, allège)")
piece("Shutters_A", p_shutters, {}, None, "volets ouverts à écharpe en Z (recolorables)")
piece("Door_Plank", p_door_plank, {}, None, "porte en planches, pentures, judas")
piece("Door_Glazed", p_door_glazed, {}, None, "porte vitrée : boutique ou porte-fenêtre de balcon")
piece("FlowerBox", p_flowerbox, {}, None, "jardinière enneigée à petits sapins")
for S in (16, 24):
    piece(f"Gable_S{S}_Wood", p_gable, dict(S=S, mat="Wood"), None, f"pignon bois, portée {S}")
    piece(f"Gable_S{S}_Plaster", p_gable, dict(S=S, mat="Plaster"), None, f"pignon crépi à colombages, portée {S}")
    piece(f"Roof_S{S}_Mid8", p_roof_mid, dict(S=S, L=8.0), None, f"toit à deux pans, portée {S}, tronçon 8")
    piece(f"Roof_S{S}_Mid4", p_roof_mid, dict(S=S, L=4.0), None, f"toit à deux pans, portée {S}, tronçon 4")
    piece(f"Roof_S{S}_End", p_roof_end, dict(S=S), None, f"bout de toit (débord de pignon, rives, pannes), portée {S}")
piece("Roof_S16_Hip", p_roof_hip, dict(S=16), None, "croupe (bout de toit à 4 pans), portée 16")
piece("Roof_LeanTo_8", p_leanto, {}, None, "appentis 8 × 6,8 (bûcher, porche, abri)")
piece("Chimney_Stone", p_chimney_stone, {}, None, "souche de cheminée en pierre")
piece("Chimney_Stove", p_chimney_stove, {}, None, "conduit de poêle en tôle")
piece("Steps_Stone", p_steps, {}, None, "3 marches de pierre (sol → seuil 1,5)")
piece("Stairs_Wood", p_stairs, {}, None, "escalier extérieur de bois (sol → étage, 11,5)")
piece("Balcony_8", p_balcony, {}, None, "balcon 8 × 4 sur consoles")
piece("Railing_8", p_railing, dict(w=8.0), 8, "garde-corps à balustres découpés, 8")
piece("Railing_4", p_railing, dict(w=4.0), 4, "garde-corps à balustres découpés, 4")
piece("Deck_4x4", p_deck, {}, None, "plancher de terrasse modulaire 4 × 4 (dessus à 1,5)")
piece("Deck_8x4", p_deck, dict(w=8.0), 8, "plancher de terrasse 8 × 4 (dessus à 1,5)")
piece("Stilt_10", p_stilt, {}, None, "pilotis de 10 (terrasse surélevée, palier)")
piece("Post_Timber", p_post, {}, None, "poteau de porche à jambes de force (8)")
piece("Fence_Rail_8", p_fence_rail, {}, 8, "clôture à lisses sur rondins")
piece("Fence_Picket_8", p_fence_picket, {}, 8, "palissade à piquets")
piece("Fence_Gate_4", p_fence_gate, {}, 4, "portillon à piquets")
piece("Fence_Pillar_Stone", p_pillar_stone, {}, None, "pilier de pierre")
piece("Sign_Board", p_sign_board, {}, None, "enseigne murale VIERGE")
piece("Sign_Hanging", p_sign_hanging, {}, None, "enseigne potence VIERGE (2 faces)")
piece("Sign_Lit", p_sign_lit, {}, None, "enseigne éclairée VIERGE (lampes Neon)")
piece("Lamp_Street", p_lamp_street, {}, None, "lampadaire de rue en fonte")
piece("Lamp_Wall", p_lamp_wall, {}, None, "lanterne murale (aussi lanterne d'enseigne)")
piece("Table_Terrace", p_table, {}, None, "table de terrasse en bois")
piece("Chair_Terrace", p_chair, {}, None, "chaise de terrasse")
piece("Bench_Wood", p_bench, {}, None, "banc à dossier, pieds de fer")
piece("Parasol", p_parasol, {}, None, "parasol rayé enneigé")
piece("Brasero", p_brasero, {}, None, "brasero (braises en Neon)")
piece("Plaid", p_plaid, {}, None, "plaid plié sur un dossier")
piece("Garland_8", p_garland, {}, None, "guirlande d'ampoules, 8")
piece("Awning_8", p_awning, {}, None, "auvent rayé de boutique, 8")
piece("Veranda_Post", p_veranda_post, {}, None, "poteau de véranda (10)")
piece("Veranda_Panel_4", p_veranda_panel, {}, 4, "panneau vitré de véranda 4 × 10")
piece("Veranda_Roof_4", p_veranda_roof, {}, None, "toit vitré enneigé de véranda, 4 × 8,6")
piece("Woodpile_4", p_woodpile, {}, None, "pile de bûches enneigée")
piece("Wall_Look1_Plain8", p_wall_look1, dict(kind=None, w=8.0), 8, "palier 1 : mur plein en bloc")
piece("Wall_Look1_Plain4", p_wall_look1, dict(kind=None, w=4.0), 4, "palier 1 : mur plein 4")
piece("Wall_Look1_Window", p_wall_look1, dict(kind="Window"), 8, "palier 1 : mur à fenêtre découpée au carré")
piece("Wall_Look1_Door", p_wall_look1, dict(kind="Door"), 8, "palier 1 : mur à porte")
piece("Corner_Look1", p_corner, dict(kind="Look1"), None, "palier 1 : angle")
piece("Plinth_Look1_8", p_plinth, dict(w=8.0, key="BlockStone", cap=None), 8, "palier 1 : socle gris")
piece("Plinth_Look1_Corner", p_plinth_corner, dict(key="BlockStone", cap=None), None, "palier 1 : angle du socle")
piece("Roof_Look1_S24_Mid8", p_roof_look1_mid, dict(S=24, L=8.0), None, "palier 1 : dalle de toit à gradin, portée 24")
piece("Roof_Look1_S24_End", p_roof_look1_end, dict(S=24), None, "palier 1 : bout de dalle")


# =========================================================================================================
# ASSEMBLAGE : copie d'une piece du kit dans un modele (meme geometrie, transformee), recoloration facultative
RECIPES = {}


def build_tmp(name):
    fn, kw = PIECES[name]
    t = V.VAsset("tmp")
    info = fn(t, **kw) or {}
    for k, b in t.bms.items():
        if k not in t.keep_normals:
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
    return t, info


def place(dst, name, loc=(0, 0, 0), rotz=0.0, rc=None):
    t, info = build_tmp(name)
    M = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(R(rotz), 4, "Z")
    R3 = M.to_3x3()
    rc = rc or {}
    g0 = dst.group
    dst.group = None
    for k, b in t.bms.items():
        base = k.rsplit("_", 1)[-1]
        key = rc.get(base, base)
        db = dst.bm(key)
        dst.keep_normals.add(key)
        sl = [b.faces.layers.float[n] for n in ("gx", "gy", "gz")]
        dl = [db.faces.layers.float[n] for n in ("gx", "gy", "gz")]
        vm = {v: db.verts.new(M @ v.co) for v in b.verts}
        for f in b.faces:
            nf = db.faces.new([vm[v] for v in f.verts])
            nf.smooth = f.smooth
            g = R3 @ Vector((f[sl[0]], f[sl[1]], f[sl[2]]))
            nf[dl[0]], nf[dl[1]], nf[dl[2]] = g.x, g.y, g.z
        b.free()
    dst.group = g0
    rec = getattr(dst, "_recipe", None)
    if rec is not None:
        rec.append(dict(piece=name, x=loc[0], y=loc[1], z=loc[2], rotz=rotz, recolor=rc))
    return info, M


class Rec:
    """Recette de maison : murs par cote (gauche -> droite vus de l'exterieur), angles, ouvertures posees au CFrame du mur."""

    def __init__(self, a, W, L):
        self.a, self.W, self.L = a, W, L
        a._recipe = []

    def p(self, name, x, y, z=0.0, r=0.0, rc=None):
        return place(self.a, name, (x, y, z), r, rc)

    def edge(self, side, z, names, over=None, rc=None):
        """names : pieces du cote ; over : {indice: [(piece, recolor), ...]} poses au meme CFrame. Renvoie [(x, y, rot)]."""
        W, L = self.W, self.L
        total = sum(WID[n] for n in names)
        assert abs(total - (W if side in "FB" else L)) < 1e-6, (side, names, total)
        off, out = 0.0, []
        for i, n in enumerate(names):
            w = WID[n]
            c = off + w / 2
            off += w
            if side == "F":
                x, y, r = -W / 2 + c, L / 2, 0.0
            elif side == "B":
                x, y, r = W / 2 - c, -L / 2, 180.0
            elif side == "R":
                x, y, r = W / 2, L / 2 - c, -90.0
            else:
                x, y, r = -W / 2, -L / 2 + c, 90.0
            self.p(n, x, y, z, r, rc)
            for on, orc in (over or {}).get(i, []):
                self.p(on, x, y, z, r, orc)
            out.append((x, y, r))
        return out

    def ring(self, z, piece8, piece4=None):
        """Socle ou bandeau tout autour."""
        for side, n in (("F", self.W), ("B", self.W), ("R", self.L), ("L", self.L)):
            k8 = int(n // 8)
            names = [piece8] * k8 + ([piece4] if n - 8 * k8 > 0.1 else [])
            self.edge(side, z, names)

    def corners(self, name, z):
        W, L = self.W, self.L
        for sx, sy, r in ((1, 1, 0.0), (-1, 1, 90.0), (-1, -1, 180.0), (1, -1, -90.0)):
            self.p(name, sx * W / 2, sy * L / 2, z, r)


def win_over(shutter_rc=None, box=False, shutters=True):
    o = [("Window_A", None)]
    if shutters:
        o.append(("Shutters_A", shutter_rc))
    if box:
        o.append(("FlowerBox", None))
    return o


def finish_house(a, cols, markers, attrs=None, docs=None):
    RECIPES[a.name] = a._recipe
    center_box(a)
    return dict(cols=cols, markers=markers, attrs=attrs or {}, groups_doc=docs or [])


# --- Maison A : bois, pignon sur rue, terrasse a garde-corps (planche 81, maison en rondins) -------------------------
def house_A(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Wood_Window", "Wall_Wood_Door", "Wall_Wood_Window"],
           over={0: win_over(box=True), 1: [("Door_Plank", None)], 2: win_over(box=True)})
    r.edge("B", z, ["Wall_Wood_Plain8", "Wall_Wood_Window", "Wall_Wood_Plain8"], over={1: win_over(shutters=False)})
    r.edge("R", z, ["Wall_Wood_Window", "Wall_Wood_Plain8"], over={0: win_over(shutters=False)})
    r.edge("L", z, ["Wall_Wood_Plain8", "Wall_Wood_Window"], over={1: win_over(shutters=False)})
    r.corners("Corner_Timber", z)
    top = z + H
    r.p("Gable_S24_Wood", 0, L / 2, top, 0)
    r.p("Gable_S24_Wood", 0, -L / 2, top, 180)
    for y in (-4.0, 4.0):
        r.p("Roof_S24_Mid8", 0, y, top - ROOF_BASE, 0)
    r.p("Roof_S24_End", 0, L / 2, top - ROOF_BASE, 0)
    r.p("Roof_S24_End", 0, -L / 2, top - ROOF_BASE, 180)
    r.p("Chimney_Stone", 5.0, -3.0, top, 0)
    yd = L / 2 + 2.4
    for x in (-8, 0, 8):
        r.p("Deck_8x4", x, yd, 0, 0)
    for x in (-8, 0, 8):
        r.p("Railing_8", x, yd + 1.75, PLINTH, 0)
    r.p("Railing_4", -W / 2 + 0.25, yd, PLINTH, 90)
    r.p("Steps_Stone", W / 2, yd, 0, -90)
    r.p("Lamp_Wall", 3.3, L / 2, z + 4.9, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    cols.add("Porch", (-W / 2, L / 2, 0), (W / 2, yd + 2, PLINTH))
    cols.add("PorchRail", (-W / 2, yd + 1.5, PLINTH), (W / 2, yd + 2, PLINTH + 3.5))
    cols.add("PorchRail_L", (-W / 2, L / 2, PLINTH), (-W / 2 + 0.5, yd + 2, PLINTH + 3.5))
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (W / 2, yd - 2, 0), (W / 2 + d, yd + 2, zb))
    marks = {"Door_1": ((0, L / 2 + 1.2, PLINTH), (0, 1, 0)), "Smoke_1": ((5.0, -3.0, top + 8.4), (0, 0, 1)),
             "Lights_1": ((3.3, L / 2 + 1.0, z + 4.9 + 0.35), None)}
    return finish_house(a, cols, marks, docs=[
        "Maison en bois (planche 81, maison en rondins) : socle de pierre, bardage `WoodDark`, pignon sur rue (portée 24), "
        "terrasse de 3 planchers `Deck_8x4` à garde-corps, 3 marches au bout, jardinières, volets naturels, cheminée de pierre.",
        "Assemblée uniquement avec les pièces du kit (recette `recipes.json`), fusionnée par matière (une MeshPart par clé)."])


# --- Maison B : pierre, faitage parallele a la rue, bucher en appentis (planche 81, maison en pierre) ----------------
def house_B(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    green = {"Timber": "PaintFir"}
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Stone_Window", "Wall_Stone_Door", "Wall_Stone_Window"],
           over={0: win_over(green), 1: [("Door_Plank", None)], 2: win_over(green)})
    r.edge("B", z, ["Wall_Stone_Window", "Wall_Stone_Plain8", "Wall_Stone_Window"], over={0: win_over(green), 2: win_over(green)})
    r.edge("R", z, ["Wall_Stone_Plain8", "Wall_Stone_Plain8"])
    r.edge("L", z, ["Wall_Stone_Window", "Wall_Stone_Plain8"], over={0: win_over(green)})
    r.corners("Corner_Stone", z)
    top = z + H
    r.p("Gable_S16_Wood", W / 2, 0, top, -90)
    r.p("Gable_S16_Wood", -W / 2, 0, top, 90)
    for x in (-8.0, 0.0, 8.0):
        r.p("Roof_S16_Mid8", x, 0, top - ROOF_BASE, 90)
    r.p("Roof_S16_End", W / 2, 0, top - ROOF_BASE, -90)
    r.p("Roof_S16_End", -W / 2, 0, top - ROOF_BASE, 90)
    r.p("Chimney_Stone", -6.0, -2.0, top, 0)
    r.p("Steps_Stone", 0, L / 2, 0, 0)
    zl = 8.0 - LEANTO_POST_Z
    r.p("Roof_LeanTo_8", W / 2, 0, zl, -90)
    for y in (3.6, -3.6):
        r.p("Post_Timber", W / 2 + 6.0, y, 0, 90)
    r.p("Woodpile_4", W / 2 + 3.0, 0, 0, 90)
    r.p("Lamp_Wall", 3.3, L / 2, z + 4.9, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-2, L / 2, 0), (2, L / 2 + d, zb))
    for y in (3.6, -3.6):
        cols.add(f"Post_{'N' if y > 0 else 'S'}", (W / 2 + 5.4, y - 0.6, 0), (W / 2 + 6.6, y + 0.6, 8.0))
    cols.add("Woodpile", (W / 2 + 2.0, -2.2, 0), (W / 2 + 4.0, 2.2, 1.8))
    marks = {"Door_1": ((0, L / 2 + 3.4, 0), (0, 1, 0)), "Smoke_1": ((-6.0, -2.0, top + 8.4), (0, 0, 1)),
             "Lights_1": ((3.3, L / 2 + 1.0, z + 4.9 + 0.35), None)}
    return finish_house(a, cols, marks, docs=[
        "Maison de pierre (planche 81, maison en pierre) : murs `Stone`, angles en pierres de taille, pignons de bois, faîtage "
        "parallèle à la rue (portée 16), volets peints vert sapin (`PaintFir`, recoloration de `Shutters_A`), bûcher en "
        "appentis sur 2 poteaux à droite (`Roof_LeanTo_8`, `Post_Timber`, `Woodpile_4`)."])


# --- Maison C : crepi a colombages, 2 etages, croupe, balcon, escalier exterieur (planche 81, colombages) ------------
def house_C(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    red = {"Timber": "Oxblood"}
    r.ring(0.0, "Plinth_8", "Plinth_4")
    r.corners("Plinth_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Plaster_Window", "Wall_Plaster_Door", "Wall_Plaster_Window"],
           over={0: win_over(red), 1: [("Door_Plank", None)], 2: win_over(red)})
    r.edge("B", z, ["Wall_Plaster_Plain8", "Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={1: win_over(red)})
    r.edge("R", z, ["Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={0: win_over(red)})
    r.edge("L", z, ["Wall_Plaster_Plain8", "Wall_Plaster_Window"], over={1: win_over(red, shutters=False)})
    r.corners("Corner_Timber", z)
    z2 = z + H
    r.ring(z2 - 0.3, "Band_8", "Band_4")
    r.edge("F", z2, ["Wall_Plaster_Window", "Wall_Plaster_Door", "Wall_Plaster_Window"],
           over={0: win_over(red, box=True), 1: [("Door_Glazed", None)], 2: win_over(red, box=True)})
    r.edge("B", z2, ["Wall_Plaster_Plain8", "Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={1: win_over(red)})
    r.edge("R", z2, ["Wall_Plaster_Window", "Wall_Plaster_Plain8"], over={0: win_over(red)})
    r.edge("L", z2, ["Wall_Plaster_Plain8", "Wall_Plaster_Door"], over={1: [("Door_Plank", None)]})
    r.corners("Corner_Timber", z2)
    top = z2 + H
    r.p("Roof_S16_Hip", W / 2, 0, top - ROOF_BASE, -90)
    r.p("Roof_S16_Hip", -W / 2, 0, top - ROOF_BASE, 90)
    r.p("Roof_S16_Mid8", 0, 0, top - ROOF_BASE, 90)
    r.p("Chimney_Stone", 2.0, -3.0, top, 0)
    # balcon de l'etage
    r.p("Balcony_8", 0, L / 2, z2 - BAL_FLOOR, 0)
    r.p("Railing_8", 0, L / 2 + 4 - 0.25, z2, 0)
    for s in (-1, 1):
        r.p("Railing_4", s * (4 - 0.25), L / 2 + 2, z2, 90)
    # palier sur pilotis et escalier exterieur (cote gauche, porte de l'etage)
    xs, yl = -W / 2 - 2.4, 4.0
    r.p("Deck_4x4", xs, yl, z2 - PLINTH, 0)
    for dx in (-1.3, 1.3):
        for dy in (-1.3, 1.3):
            r.p("Stilt_10", xs + dx, yl + dy, 0, 0)
    r.p("Railing_4", xs - 2 + 0.25, yl, z2, 90)
    r.p("Railing_4", xs, yl + 2 - 0.25, z2, 0)
    r.p("Stairs_Wood", xs, yl - 2 - 7.5, 0, 90)
    r.p("Steps_Stone", 0, L / 2, 0, 0)
    r.p("Lamp_Wall", 3.3, L / 2, z + 4.9, 0)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    cols.add("Balcony", (-4, L / 2, z2 - 0.8), (4, L / 2 + 4, z2))
    cols.add("BalconyRail", (-4, L / 2 + 3.5, z2), (4, L / 2 + 4, z2 + 3.5))
    cols.add("Landing", (xs - 2, yl - 2, z2 - 0.3), (xs + 2, yl + 2, z2))
    cols.add("LandingRail_W", (xs - 2, yl - 2, z2), (xs - 1.5, yl + 2, z2 + 3.5))
    cols.add("LandingRail_N", (xs - 2, yl + 1.5, z2), (xs + 2, yl + 2, z2 + 3.5))
    n = 15
    ang = math.atan(STAIR_RISE / n)
    cols.add_c("StairRamp", (xs, yl - 2 - 7.5, STAIR_RISE / 2), (math.hypot(n, STAIR_RISE), 3.6, 0.4), rotz=R(90), roty=-ang)
    for dx in (-1.3, 1.3):
        for dy in (-1.3, 1.3):
            cols.add(f"Stilt_{'W' if dx < 0 else 'E'}{'N' if dy > 0 else 'S'}", (xs + dx - 0.6, yl + dy - 0.6, 0),
                     (xs + dx + 0.6, yl + dy + 0.6, z2 - 0.3))
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-2, L / 2, 0), (2, L / 2 + d, zb))
    marks = {"Door_1": ((0, L / 2 + 3.4, 0), (0, 1, 0)), "Door_2": ((xs, yl, z2), (1, 0, 0)),
             "Stairs_Bottom": ((xs, yl - 2 - 15.6, 0), (0, -1, 0)), "Balcony": ((0, L / 2 + 2, z2), (0, 1, 0)),
             "Smoke_1": ((2.0, -3.0, top + 8.4), (0, 0, 1)), "Lights_1": ((3.3, L / 2 + 1.0, z + 4.9 + 0.35), None)}
    return finish_house(a, cols, marks, docs=[
        "Maison à colombages (planche 81) : 2 étages de crépi `Plaster` à colombages `Timber`, bandeau d'étage, toit à "
        "croupes (portée 16), balcon à balustres découpés et jardinières, volets sang-de-bœuf (`Oxblood`), porte-fenêtre "
        "vitrée, palier sur 4 pilotis et escalier extérieur à gauche vers la porte de l'étage (`Door_2`)."])


# --- Maison A en palier 1 « blocs » (DEC-077) -----------------------------------------------------------------------
def house_A_look1(a):
    W, L = 24.0, 16.0
    r = Rec(a, W, L)
    r.ring(0.0, "Plinth_Look1_8")
    r.corners("Plinth_Look1_Corner", 0.0)
    z = PLINTH
    r.edge("F", z, ["Wall_Look1_Window", "Wall_Look1_Door", "Wall_Look1_Window"])
    r.edge("B", z, ["Wall_Look1_Plain8", "Wall_Look1_Window", "Wall_Look1_Plain8"])
    r.edge("R", z, ["Wall_Look1_Window", "Wall_Look1_Plain8"])
    r.edge("L", z, ["Wall_Look1_Plain8", "Wall_Look1_Window"])
    r.corners("Corner_Look1", z)
    top = z + H
    for y in (-4.0, 4.0):
        r.p("Roof_Look1_S24_Mid8", 0, y, top, 0)
    r.p("Roof_Look1_S24_End", 0, L / 2, top, 0)
    r.p("Roof_Look1_S24_End", 0, -L / 2, top, 180)
    r.p("Steps_Stone", 0, L / 2, 0, 0, rc={"Concrete": "BlockStone"})
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, 0), (W / 2, L / 2, top))
    for d, zb in ((3.0, 0.5), (2.0, 1.0), (1.0, 1.5)):
        cols.add(f"Step_{int(zb * 2)}", (-2, L / 2, 0), (2, L / 2 + d, zb))
    marks = {"Door_1": ((0, L / 2 + 3.4, 0), (0, 1, 0))}
    return finish_house(a, cols, marks, docs=[
        "Palier 1 « blocs » de la maison A (DEC-077, planche 112) : mêmes emprise, pivot et ouvertures ; blocs lisses brun "
        "uni (`Block*`, SmoothPlastic), dalle de toit à gradin enneigée, vitres éteintes, aucun détail."])


# --- Modules d'etage (VILLAGE_NIVEAUX §5) : a poser sur un rez existant (largeur 20 et 24, profondeur 16) -----------
def storey(a, W):
    L = 16.0
    r = Rec(a, W, L)
    zs = BAL_FLOOR   # plancher 2 studs au-dessus du pivot : le balcon et ses consoles restent au-dessus du sol du modele
    r.ring(zs, "Band_8", "Band_4")
    if W >= 24:
        front = ["Wall_Wood_Window", "Wall_Wood_Door", "Wall_Wood_Window"]
        over = {0: win_over(box=True, shutters=False), 1: [("Door_Glazed", None)], 2: win_over(box=True, shutters=False)}
        back = ["Wall_Wood_Plain8", "Wall_Wood_Window", "Wall_Wood_Plain8"]
        bover = {1: win_over(shutters=False)}
        xd = 0.0
    else:
        front = ["Wall_Wood_Window", "Wall_Wood_Door", "Wall_Wood_Plain4"]
        over = {0: win_over(box=True, shutters=False), 1: [("Door_Glazed", None)]}
        back = ["Wall_Wood_Plain4", "Wall_Wood_Window", "Wall_Wood_Plain8"]
        bover = {1: win_over(shutters=False)}
        xd = 2.0
    r.edge("F", zs, front, over=over)
    r.edge("B", zs, back, over=bover)
    r.edge("R", zs, ["Wall_Wood_Window", "Wall_Wood_Plain8"], over={0: win_over(shutters=False)})
    r.edge("L", zs, ["Wall_Wood_Plain8", "Wall_Wood_Window"], over={1: win_over(shutters=False)})
    r.corners("Corner_Timber", zs)
    top = zs + H
    r.p("Gable_S16_Wood", W / 2, 0, top, -90)
    r.p("Gable_S16_Wood", -W / 2, 0, top, 90)
    segs = [8.0] * int(W // 8) + ([4.0] if W % 8 else [])
    if W % 8:
        segs = [8.0, 4.0, 8.0]
    x = -W / 2
    for sl in segs:
        r.p(f"Roof_S16_Mid{int(sl)}", x + sl / 2, 0, top - ROOF_BASE, 90)
        x += sl
    r.p("Roof_S16_End", W / 2, 0, top - ROOF_BASE, -90)
    r.p("Roof_S16_End", -W / 2, 0, top - ROOF_BASE, 90)
    r.p("Chimney_Stove", -W / 2 + 5.0, -3.0, top + 2.5, 0)
    r.p("Balcony_8", xd, L / 2, zs - BAL_FLOOR, 0)
    r.p("Railing_8", xd, L / 2 + 4 - 0.25, zs, 0)
    for s in (-1, 1):
        r.p("Railing_4", xd + s * (4 - 0.25), L / 2 + 2, zs, 90)
    cols = V.Cols()
    cols.add("Body", (-W / 2, -L / 2, zs), (W / 2, L / 2, top))
    cols.add("Balcony", (xd - 4, L / 2, zs - 0.8), (xd + 4, L / 2 + 4, zs))
    cols.add("BalconyRail", (xd - 4, L / 2 + 3.5, zs), (xd + 4, L / 2 + 4, zs + 3.5))
    marks = {"Base": ((0, 0, zs), (0, 1, 0)), "Balcony": ((xd, L / 2 + 2, zs), (0, 1, 0)),
             "Smoke_1": ((-W / 2 + 5.0, -3.0, top + 7.6), (0, 0, 1))}
    return finish_house(a, cols, marks, docs=[
        f"Module d'étage chalet {int(W)} × 16 (VILLAGE_NIVEAUX §5) : bandeau de plancher, murs de bois, 2 types de fenêtres "
        "(`Window_A` à jardinière, porte-fenêtre `Door_Glazed`), balcon, pignons de bois, toit enneigé (portée 16, faîtage "
        "parallèle à la façade), conduit de poêle.",
        "**Pivot au centre, 2 studs sous le plancher** (dessous des consoles du balcon) ; le dessous du plancher est au repère "
        "`Base` : poser `Base` sur le haut des murs du rez, c.-à-d. pivot 2 studs plus bas (le balcon déborde sur la façade du rez). Le toit du bâtiment existant doit être caché par le code (hors de ce kit)."])


# =========================================================================================================
SPECS = []
for short in PIECES:
    def mk(short=short):
        def builder(a):
            fn, kw = PIECES[short]
            info = fn(a, **kw) or {}
            center_box(a)
            info.pop("zb", None)
            return info
        return builder
    SPECS.append(dict(name=f"MET_KitV_{short}", builder=mk(), folder="KitVillage", budget=800, file=short.lower(), short=short))
HOUSES = [("House_A", house_A, 6000, "Maison A : bois, pignon sur rue, terrasse"),
          ("House_B", house_B, 6000, "Maison B : pierre, bûcher en appentis"),
          ("House_C", house_C, 10000, "Maison C : colombages, 2 étages, croupe, balcon, escalier"),
          ("House_A_Look1", house_A_look1, 4000, "Maison A au palier 1 « blocs » (DEC-077)"),
          ("Storey_W20", lambda a: storey(a, 20.0), 6000, "Module d'étage 20 × 16"),
          ("Storey_W24", lambda a: storey(a, 24.0), 6000, "Module d'étage 24 × 16")]
for short, fn, budget, role in HOUSES:
    SPECS.append(dict(name=f"MET_KitV_{short}", builder=fn, folder="KitVillage", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role
HOUSE_NAMES = {f"MET_KitV_{h[0]}" for h in HOUSES}



# =========================================================================================================
# Rendus : planche des pieces, planche des maisons, rue de village
def load_rgba(p):
    im = bpy.data.images.load(p)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(im)
    return px


def save_grid(tiles, cols_n, out, gap=6):
    imgs = [load_rgba(p) for p in tiles]
    h, w = imgs[0].shape[:2]
    rows_n = (len(imgs) + cols_n - 1) // cols_n
    Wc, Hc = cols_n * w + (cols_n - 1) * gap, rows_n * h + (rows_n - 1) * gap
    canvas = np.ones((Hc, Wc, 4), dtype=np.float32)
    for i, im in enumerate(imgs):
        r_, c_ = divmod(i, cols_n)
        y0 = Hc - (r_ + 1) * h - r_ * gap
        x0 = c_ * (w + gap)
        canvas[y0:y0 + h, x0:x0 + w] = im
    canvas[..., 3] = 1.0
    img = bpy.data.images.new(os.path.basename(out), Wc, Hc, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    for p in tiles:
        try:
            os.remove(p)
        except OSError:
            pass
    return Wc, Hc


_TXT_MAT = None


def label(sc, text, aspect):
    """Etiquette (nom de la piece) en bas a gauche de l'image, attachee a la camera."""
    global _TXT_MAT
    if _TXT_MAT is None:
        _TXT_MAT = V.simple_mat("M_Label", "1B2A4E", 1.0)
    cam = sc.camera
    cu = bpy.data.curves.new("Label", "FONT")
    cu.body = text
    ob = bpy.data.objects.new("Label", cu)
    ob.data.materials.append(_TXT_MAT)
    sc.collection.objects.link(ob)
    ob.parent = cam
    hw = 18.0 / cam.data.lens
    hh = hw / aspect
    d = 1.0
    cu.size = 0.085 * hh * d
    ob.location = (-hw * d * 0.95, -hh * d * 0.93, -d)
    return ob


def render_tiles(sc, built, out_dir, prefix, res, samples, direction=(0.95, 1.25, 0.55), zoom=1.1, ref=None):
    tiles = []
    for b in built:
        for bb in built_all:
            for o in bb["objs"]:
                o.hide_render = (bb is not b) or o.name.endswith("_Anchor")
        mn, mx = b["bbox"]
        px = mx.x + 2.5
        for o in ref:
            o.location = (px * V.U, (mn.y + mx.y) / 2 * V.U, 0)
        fmn = (mn.x, mn.y, 0.0)
        fmx = (px + 1.0, mx.y, max(mx.z, 5.0))
        for ob in [o for o in sc.objects if o.name.startswith("Label")]:
            bpy.data.objects.remove(ob)
        # camera puis etiquette : render_views cree la camera ; on la recree ici pour poser l'etiquette avant le rendu
        for ob in [o for o in sc.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(ob)
        if not any(o.name == "Ground" for o in sc.objects):
            K.add_ground(sc, 400 * V.U)
        if not any(o.type == "LIGHT" for o in sc.objects):
            K.setup_render(sc, res=res, samples=samples)
        sc.render.resolution_x, sc.render.resolution_y = res
        try:
            sc.eevee.taa_render_samples = samples
        except Exception:
            pass
        cam = K.frame_camera(sc, Vector(fmn) * V.U, Vector(fmx) * V.U, direction=direction, lens=50, margin=1.0,
                             aspect=res[0] / res[1])
        c = (Vector(fmn) + Vector(fmx)) * V.U / 2
        cam.location = c + (cam.location - c) / zoom
        label(sc, b["spec"]["short"], res[0] / res[1])
        p = os.path.join(out_dir, f"{prefix}_{b['spec']['file']}.png")
        K.render_to(sc, p)
        tiles.append(p)
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    return tiles


built_all = []


def street(sc, built, out):
    """Rue de village : copies liees des maisons et des pieces du kit (rendu seulement, supprimees ensuite)."""
    by = {b["spec"]["short"]: b for b in built}
    copies = []

    def put(short, x, y, rz=0.0):
        for o in by[short]["objs"]:
            if o.name.endswith("_Anchor"):
                continue
            c = o.copy()
            sc.collection.objects.link(c)
            c.matrix_world = Matrix.Translation(Vector((x, y, 0)) * V.U) @ Matrix.Rotation(R(rz), 4, "Z")
            c.hide_render = False
            copies.append(c)

    for b in built_all:
        for o in b["objs"]:
            o.hide_render = True
    put("House_A", -42, 0)
    put("House_B", 0, -2)
    put("House_C", 44, 0)
    for x in (-21, 21, 63):
        put("Lamp_Street", x, 22)
    for x in (-58, -50, -34, -26):
        put("Fence_Rail_8", x, 24)
    for x in (-16, -8, 8, 16):
        put("Fence_Picket_8", x, 22)
    put("Fence_Gate_4", -2, 22)
    put("Fence_Pillar_Stone", -20.6, 22)
    put("Fence_Pillar_Stone", 20.6, 22)
    put("Bench_Wood", 30, 25, 180)
    put("Table_Terrace", -46, 11.6)
    put("Chair_Terrace", -48.6, 11.6, -90)
    put("Chair_Terrace", -43.4, 11.6, 90)
    put("Brasero", -36, 11.0)
    put("Parasol", -46, 11.6)
    put("Woodpile_4", -58, -2, 90)
    mn, mx = Vector((-66, -12, 0)), Vector((70, 30, 30))
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    res = (1800, 820)
    sc.render.resolution_x, sc.render.resolution_y = res
    try:
        sc.eevee.taa_render_samples = 48
    except Exception:
        pass
    cam = K.frame_camera(sc, mn * V.U, mx * V.U, direction=(0.35, 1.3, 0.42), lens=40, margin=0.92, aspect=res[0] / res[1])
    c = (mn + mx) * V.U / 2
    cam.location = c + (cam.location - c) / 2.1
    g = sc.objects.get("Ground")
    if g:
        g.scale = (6, 6, 1)
    K.render_to(sc, out)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    built_all[:] = built
    for b in built:
        V.apply_preview_materials(root, b["objs"])
        for o in b["objs"]:
            k = o.name.rsplit("_", 1)[-1]
            if k == "Fire":
                o.data.materials[0] = V.simple_mat("M_Fire_glow", "FF8A3A", 0.3, emit=2.5)
            elif k == "Pane":
                o.data.materials[0] = V.simple_mat("M_Pane_prev", "CFE3F0", 0.05, alpha=0.45)
            elif k == "Anchor":
                o.hide_render = True
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    ref = V.person(extra, 0.0, 0.0)
    pieces = [b for b in built if b["spec"]["name"] not in HOUSE_NAMES]
    houses = [b for b in built if b["spec"]["name"] in HOUSE_NAMES]
    out = []
    t = render_tiles(sc, pieces, mdir, "kv_tmp", (420, 320), 16, ref=ref)
    W_, H_ = save_grid(t, 9, os.path.join(mdir, "kit_village_pieces.png"))
    print(f"SHEET kit_village_pieces.png {W_}x{H_} ({len(t)} pieces)", flush=True)
    out.append("assets/models/kit_village/kit_village_pieces.png")
    t = render_tiles(sc, houses, mdir, "kv_tmpH", (960, 680), 32, direction=(0.8, 1.3, 0.62), zoom=1.05, ref=ref)
    W_, H_ = save_grid(t, 3, os.path.join(mdir, "kit_village_houses.png"))
    print(f"SHEET kit_village_houses.png {W_}x{H_}", flush=True)
    out.append("assets/models/kit_village/kit_village_houses.png")
    for o in ref:
        o.hide_render = True
    street(sc, built, os.path.join(mdir, "kit_village_street.png"))
    print("SHEET kit_village_street.png 1800x820", flush=True)
    out.append("assets/models/kit_village/kit_village_street.png")
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    for ob in [o for o in sc.objects if o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    return out


# transparence : la finition generique lit info["transp"] (veranda)
FICHE = dict(intro=[], sections=[], limits=[])

models = V.run_pipeline(root, "model_kit_village.py", "kit_village", "Kit village n° 1 (pièces modulaires et maisons d'exemple)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="kit village 1",
                        category="kit_village", fiche_prefix="import", finish_prefix="finish")

# --- recettes (repere Roblox, pour un assemblage par clones dans Studio) -------------------------------------------
rb_rec = {}
for name, lst in RECIPES.items():
    rows = []
    for p in lst:
        q = V.rb((p["x"], p["y"], p["z"]))
        rows.append(dict(piece=f"MET_KitV_{p['piece']}", pos=[round(c, 3) for c in q], rotY=p["rotz"],
                         recolor=p["recolor"] or {}))
    rb_rec[name] = rows
with open(os.path.join(root, "assets", "models", "kit_village", "recipes.json"), "w", encoding="utf-8") as f:
    json.dump(dict(date=V.TODAY, note="pos = position du pivot de la piece dans le repere du pivot de la maison (studs, Roblox) ; "
                   "rotY = rotation autour de Y en degres (CFrame.Angles(0, math.rad(rotY), 0)) ; recolor = cle -> cle.",
                   houses=rb_rec), f, indent=1, ensure_ascii=False)
print("RECIPES " + ", ".join(f"{k}={len(v)}" for k, v in rb_rec.items()), flush=True)

json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace("MET_KitV_", "")]) for m in models},
          open(os.path.join(root, "assets", "models", "kit_village", "kit_summary.json"), "w", encoding="utf-8"),
          indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} pieces_tris={sum(m['rr']['triangles'] for m in models if m['name'] not in HOUSE_NAMES)}",
      flush=True)


# =========================================================================================================
# Fiche d'import reecrite avec la synthese mesuree, la grille, les combinaisons et les ressources proposees
def tri_of(models, short):
    return next(m["rr"]["triangles"] for m in models if m["name"] == f"MET_KitV_{short}")


def fiche_sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace("MET_KitV_", "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    pc = [m for m in models if m["name"] not in HOUSE_NAMES]
    tp = [m["rr"]["triangles"] for m in pc]
    rows += ["", f"**{len(pc)} pièces** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par pièce (moyenne {sum(tp) // len(tp)}). "
             f"**{len(models) - len(pc)} assemblages** (3 maisons, la maison A au palier 1, 2 modules d'étage). "
             "La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot) : elle est donc plus "
             "large que la pièce visible quand le pivot n'est pas au centre (toits, balcons, auvent, enseignes)."]
    grid = [
        "- **Échelle** : 1 stud = 0,28 m ; modèles construits en studs, exportés en mètres (import « Mètre »).",
        "- **Module horizontal 4 studs** : murs de 8 (porte, fenêtre, vitrine, plein) et de 4 (plein) ; façades de 16, 20, 24… "
        "**Étage = 10 studs** ; **socle de pierre = 1,5 stud** (seuil des portes = dessus du socle = dessus des terrasses "
        "`Deck_*` = haut des marches `Steps_Stone`) ; mur épais de 1 stud.",
        "- **Pivot = point d'accroche** (origine du script, forcée par `_Anchor`) :",
        "  - murs, ouvertures, volets, jardinières, socles, bandeaux, pignons, garde-corps, clôtures, enseignes, lanterne murale, "
        "auvent, toits d'appentis et de véranda : **bas de la pièce, au milieu, dans le plan de la face extérieure du mur** ; "
        "l'extérieur est le LookVector (−Z Roblox). **Une fenêtre, des volets, une porte ou une jardinière se posent au même "
        "CFrame que leur mur** ;",
        "  - angles (`Corner_*`, `Plinth_Corner`) : coin extérieur, au sol ; tourner de 0, 90, 180, −90° selon le coin ;",
        "  - toits (`Roof_*`) : faîtage le long de −Z Roblox du pivot ; **le haut des murs est 2,05 studs au-dessus du pivot** "
        "(repère `WallTop`) ; tronçons de 8 et 4 ; les bouts (`_End`, `_Hip`) ont leur pivot dans le plan du mur de pignon ;",
        "  - balcon : plan du mur, plancher 2 studs au-dessus du pivot (repère `Floor`) ; escalier : centre, monte vers +X ;",
        "  - mobilier, lampadaire, brasero, pilotis, poteaux, cheminées : centre de l'objet, au sol.",
        "- **Points d'accroche nommés** (Attachments sous la Part invisible `Markers`) : `Snap_L`, `Snap_R`, `Snap_Up` (murs, socles, "
        "bandeaux, garde-corps, clôtures), `WallTop`, `Ridge` (toits), `Floor`, `Rail_*` (balcon), `Top`, `Bottom` (marches, "
        "escalier, pilotis), `Seat`, `Plaid` (chaise), `Hang` (plaid), `Sign`, `Light_*`, `Fire_1`, `Smoke_1`, `Glow` (vitres).",
        "- Une MeshPart par matière (et par groupe nommé : `_Sign_`, `_Garland_`) ; **aucune MeshPart ne collisionne** ; "
        "collisions = Parts simples du dossier `Colliders` ; aucune lumière dans les pièces (vitres `Glass`, lanternes `Light`, "
        "braises `Fire` en Neon).",
        "- Palette de l'Art Bible (§20) ; textures PBR déjà envoyées sur `_WoodDark`, `_WoodLight`, `_Stone` (UV à l'échelle "
        "réelle) ; `Plaster`, `Timber`, `Concrete` en matières Roblox. **Palier 1** : pièces `Look1` en clés `Block*` "
        "(SmoothPlastic brun uni, gris pierre, neige blanche), vitres éteintes, aucun détail (DEC-077, planche 112)."]
    combos = [
        "- **Murs** : 3 matières (bois, pierre, crépi à colombages) × 4 formes (plein 8, plein 4, fenêtre, porte) + 2 vitrines "
        "= 14 murs ; une façade de 24 offre 4³ = 64 suites par matière, et l'étage peut changer de matière (pierre en bas, bois "
        "ou crépi en haut).",
        "- **Ouvertures** : fenêtre seule, avec volets (3 couleurs : naturel `Timber`, vert sapin `PaintFir`, sang-de-bœuf "
        "`Oxblood`), avec jardinière, ou les deux ; porte en planches, porte vitrée (boutique) ou porte-fenêtre de balcon ; vitrine.",
        "- **Toits** : deux pans (portées 16 et 24, faîtage sur rue ou parallèle), croupe (portée 16), dalle à gradin (palier 1), "
        "appentis (porche, bûcher, abri), toit vitré de véranda ; pignon bois ou crépi ; cheminée de pierre ou conduit de poêle.",
        "- **Volumes** : 1 ou 2 étages (bandeau), emprises 16 × 16, 20 × 16, 24 × 16, 24 × 24… (multiples de 4 pour les murs, "
        "de 4 pour les tronçons de toit ; portées 16 ou 24).",
        "- **Extérieurs** : terrasse de planchers `Deck_4x4` / `Deck_8x4` (au sol ou sur pilotis `Stilt_10`), garde-corps 4 et 8, "
        "marches, escalier, palier, balcon ; clôtures à lisses, palissade, portillon, piliers de pierre ; auvent rayé (3 couleurs), "
        "enseignes vierges (murale, potence, éclairée), lanterne, lampadaire, guirlande.",
        "- **Terrasse de café** : planchers + garde-corps + tables + chaises + plaids + braseros + parasols + guirlandes.",
        "- **Véranda** : poteaux tous les 4 studs, panneaux vitrés entre les poteaux (façade et retours), tronçons de toit vitré "
        "de 4 posés contre le mur (repère `WallTop`) et sur la poutre avant (`FrontBeam`).",
        "- **Recolorations** sans nouveau maillage : `Timber`, `Plaster`, `Concrete`, `Stripe`, `FabricCream`, `Block*` (couleur "
        "de la MeshPart). Les pièces texturées (`WoodDark`, `WoodLight`, `Stone`) gardent la couleur de leur image : les "
        "teinter passe par `SurfaceAppearance.Color` (à vérifier dans Studio).",
        "- Exemples assemblés : maison A (bois, pignon sur rue, terrasse), maison B (pierre, faîtage parallèle, bûcher), maison C "
        "(colombages, 2 étages, croupes, balcon, escalier sur palier), maison A au palier 1, modules d'étage 20 et 24."]
    cover = ["| Besoin de `docs/design/VILLAGE_NIVEAUX.md` §5 (proposition non validée) | Pièces du kit | Reste à faire |", "|---|---|---|",
             "| Kit Terrasse : plancher modulaire 4 × 4, garde-corps bois, pilotis, braseros, tables et chaises, plaids, guirlandes | "
             "`Deck_4x4`, `Deck_8x4`, `Railing_4/8`, `Stilt_10`, `Brasero` (braises Neon), `Table_Terrace`, `Chair_Terrace`, "
             "`Plaid`, `Garland_8`, `Parasol`, `Bench_Wood` | — |",
             "| Kit Véranda : poteaux et traverses, panneaux vitrés (buée en texture), toit vitré enneigé | `Veranda_Post`, "
             "`Veranda_Panel_4`, `Veranda_Roof_4` (vitrage `Pane`, transparence 0,45 posée par la finition) | la buée : une "
             "image à envoyer (non faite, aucun nouvel envoi dans ce lot) |",
             "| Module d'étage chalet (largeur 20 et 24, balcon, 2 types de fenêtres, toit enneigé) | `MET_KitV_Storey_W20`, "
             "`MET_KitV_Storey_W24` (assemblés avec les pièces) | le code doit cacher le toit du rez existant |",
             "| Kit Auvent et vitrine : auvent rayé 3 couleurs, vitrine agrandie, râtelier, étal, présentoir | `Awning_8` (`Stripe` "
             "recolorable), `Wall_*_Shop` + `Window_Shop` (tablette de vitrine, repère `Display`) | râtelier, étal (meules, "
             "bocaux), présentoir : kit suivant (ou ressource gratuite, DEC-083) |",
             "| Enseignes vierges : bois, lumineuse, lanterne d'enseigne | `Sign_Board`, `Sign_Hanging`, `Sign_Lit`, `Lamp_Wall` | — |",
             "| Intérieurs visibles | — | kit suivant (poêle, banquettes, établi, tonneaux, cheminée, table du chef) |"]
    res = ["Rien n'a été téléchargé. Liste à faire valider par le créateur (DEC-083). Tailles approximatives, **à vérifier sur la "
           "page** avant téléchargement ; licences à relire le jour du téléchargement et à noter dans `assets/THIRD_PARTY.md` "
           "(fichier à créer au premier téléchargement).", "",
           "| Ressource | Source | Licence | Taille approx. | Utilité pour ce kit |", "|---|---|---|---|---|",
           "| Texture d'enduit (« plaster », 1k : couleur, normale GL, rugosité) | Poly Haven (catégorie Plaster) | CC0 | "
           "≈ 3 à 6 Mo | grain des murs `Plaster` (aujourd'hui matière Roblox seule) ; 3 envois d'images |",
           "| Texture de bardeaux ou de planches de toit (1k) | Poly Haven (catégorie Wood / Roofing) | CC0 | ≈ 3 à 6 Mo | "
           "sous-face et rives des toits, pour les distinguer du bardage |",
           "| Holiday Kit (décorations de fête) | Kenney (kenney.nl) | CC0 | ≈ 5 à 15 Mo | décor d'événement (planche 127) : "
           "recolorer, alléger |",
           "| Furniture Kit (mobilier d'intérieur) | Kenney | CC0 | ≈ 5 à 15 Mo | base des intérieurs visibles (kit suivant) ; "
           "style très simple, à affiner |",
           "| Medieval Village MegaKit (accessoires de rue) | Quaternius (quaternius.com) | CC0 | ≈ 20 à 60 Mo | tonneaux, caisses, "
           "charrettes ; les murs restent ceux de ce kit (grille et style différents) |",
           "| Accessoires scannés (tonneaux, caisses, bûches) | Poly Haven (Models) | CC0 | ≈ 5 à 30 Mo chacun en 1k | étal de la "
           "fromagerie, intérieurs ; souvent plus de 800 triangles : à décimer dans Blender |", "",
           "Creator Store de Roblox : aucun modèle proposé ici (origine souvent impossible à vérifier, scripts cachés) ; à réserver "
           "aux cas où le créateur choisit lui-même un modèle précis."]
    ps5 = ["- **Deux façons d'utiliser le kit** :",
           "  1. **Bâtiments fusionnés** (recommandé pour le village) : une recette (classe `Rec` du script) assemble les pièces et "
           "exporte **un modèle par bâtiment, une MeshPart par matière** (12 à 14 MeshParts, comme les bâtiments du village) ; le "
           "même bâtiment posé plusieurs fois partage ses maillages ; nouvelle maison = une vingtaine de lignes + une exécution.",
           "  2. **Assemblage par clones dans Studio** (essais, futur mode construction) : `assets/models/kit_village/recipes.json` "
           "donne pour chaque maison la liste des pièces, position et rotation (repère du pivot, studs Roblox). Plus souple, mais "
           "30 à 90 pièces × 3 à 6 MeshParts = 100 à 500 instances par maison (limite de 2 000 instances par station).",
           "- **Envois conseillés pour le village** : les 3 maisons, les 2 modules d'étage et les petits objets posés seuls "
           "(lampadaire, banc, table, chaise, plaid, brasero, parasol, guirlande, clôtures, enseignes, auvent, véranda) : ≈ 25 "
           "envois. Murs, toits et ouvertures n'ont pas besoin d'être envoyés tant qu'on assemble dans Blender.",
           f"- Maisons : A {tri_of(models, 'House_A')}, B {tri_of(models, 'House_B')}, C {tri_of(models, 'House_C')} triangles ; "
           f"palier 1 de A : {tri_of(models, 'House_A_Look1')} ; modules d'étage : {tri_of(models, 'Storey_W20')} et "
           f"{tri_of(models, 'Storey_W24')}. La règle du village (`VILLAGE.md` §9 : 2 500 à 5 500 par bâtiment) est à peu près tenue "
           "par A et B ; **C la dépasse** (2 étages, balcon, escalier sur palier, 9 fenêtres) mais reste sous le plafond de l'Art "
           "Bible (10 000). Variante plus légère possible : C sans l'escalier ni le palier."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Grille commune et points d'accroche", grid),
            ("Combinaisons possibles", combos), ("Couverture des besoins des niveaux du village", cover),
            ("Utilisation en jeu et économie PS5", ps5), ("Ressources gratuites proposées (DEC-083)", res)]


INTRO = ["Commande : premier kit réutilisable du village (DEC-084, priorité du créateur : agrandir et améliorer le village), "
         "planches `assets/references/objets/43_kit-facade.jpg`, `81_maisons-habitants_v2.jpg` (rondins, pierre, colombages), "
         "`112_telecabine-3-paliers_MODELE-PALIER1.jpg` (palier 1) ; besoins des niveaux du village (`docs/design/VILLAGE_NIVEAUX.md` "
         "§5, proposition de l'économie non encore validée). Aucune image reprise, aucun texte ni marque (DEC-050) : enseignes vierges.",
         "", "Statut honnête : **généré, exporté, FBX relus dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, "
         "rien n'est vérifié en jeu. Planches : `assets/models/kit_village/kit_village_pieces.png` (toutes les pièces, étiquetées), "
         "`kit_village_houses.png` (assemblages), `kit_village_street.png` (rue de village composée avec le kit, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025, "
          "adaptations-roblox-realisme §5).",
          "Les maisons sont fusionnées par matière : leurs pièces ne sont plus séparables dans Studio. Volets, portes et vitres "
          "fixes (pas d'état ouvert ou fermé dans ce lot) ; vitres `Glass` chaudes par défaut (le code peut les éteindre).",
          "Raccord entre une croupe (volume plein, avant-toit coffré) et un tronçon courant (voligeage ouvert à chevrons) : petite "
          "différence visible seulement par-dessous.",
          "Les volets d'une fenêtre posée dans un mur d'angle touchent le poteau d'angle (écart assumé : volets ouverts appuyés "
          "sur l'angle).",
          "Murs en crépi sans texture PBR (matière Roblox `Plaster`) : une texture d'enduit CC0 est proposée ci-dessus.",
          "Teinter une pièce texturée (`WoodDark`, `WoodLight`, `Stone`) suppose `SurfaceAppearance.Color` : non vérifié dans Studio.",
          "Intérieurs, râtelier, étal et présentoir de VILLAGE_NIVEAUX §5 : non faits (kit suivant)."]

d = dict(title="Kit village n° 1 (pièces modulaires et maisons d'exemple)", script="model_kit_village.py",
         blend="assets/blender/kit_village/kit_village.blend", models=models,
         renders=(["assets/models/kit_village/kit_village_pieces.png", "assets/models/kit_village/kit_village_houses.png",
                   "assets/models/kit_village/kit_village_street.png"] if DO_RENDER else []),
         finish="finish_kit_village_studio.luau", intro=INTRO, sections=fiche_sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-village-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
