# model_kit_interior.py : KIT INTERIEURS du village (lot B de l'agent Art permanent, DEC-084, DEC-087, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_interior.py -- <racine> [--no-render]
# Produit : assets/blender/kit_interior/kit_interior.blend, assets/models/kit_interior/<piece>.fbx (+ _parts.json), planches
#   kit_interior_sheet.png (12 objets etiquetes, avatar de 5 studs) et kit_interior_salon.png (salon et salle a manger
#   composes), tools/blender/finish_kit_interior_studio.luau, docs/reports/import-kit-interior-<date>.md
#
# Commande : interieurs de docs/design/VILLAGE_NIVEAUX.md §5 (valide, DEC-087) : poele en fonte, banquettes, grande
# cheminee de pierre, table du chef ; planches 55 (salon du chalet : cheminee, canape a plaid, fauteuils club, tapis,
# lustre en bois de cerf) et 76 (salle de l'auberge : poele, longues tables, bancs, chaises, buffet, bibliotheque).
# Aucun texte, logo ni marque (DEC-050). Pas de neige (interieurs).
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant (cote assis / cote foyer) = +Y Blender = -Z Roblox.
# Le lustre se pend : pivot au bas, repere `Mount` au point d'accroche du plafond.
# Une MeshPart par matiere, pivot force par 2 micro-tetraedres `_Anchor`, collisions = Parts simples.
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
CAT = "kit_interior"
PFX = "MET_KitIn_"

KEYS = {
    "LeatherTan": ("8A4A2A", "Leather", 0.55, 0.0, False, "cuir fauve des fauteuils club et du canape"),
    "Plaid": ("A3322B", "Fabric", 0.95, 0.0, False, "plaid ecossais rouge (planche 55)"),
    "PlaidDark": ("3B4A3A", "Fabric", 0.95, 0.0, False, "bandes sombres du plaid"),
    "Cushion": ("E6DCC6", "Fabric", 0.95, 0.0, False, "coussins et bordure de tapis creme"),
    "RugRed": ("7E2E28", "Fabric", 0.95, 0.0, False, "tapis rouge sombre"),
    "BookRed": ("7B3328", "SmoothPlastic", 0.80, 0.0, False, "dos de livres sang-de-boeuf"),
    "BookGreen": ("3C6B4E", "SmoothPlastic", 0.80, 0.0, False, "dos de livres vert sapin"),
    "BookNavy": ("2E3B5C", "SmoothPlastic", 0.80, 0.0, False, "dos de livres bleu nuit"),
    "Bone": ("D8CBB0", "SmoothPlastic", 0.70, 0.0, False, "bois de cerf du lustre"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : poignees, bougeoirs"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "braises et flammes (Neon, aucune PointLight)"),
}
S.register_keys(KEYS)
SOFT = {"LeatherTan", "Cushion", "Plaid"}
_build = V.build_objects


def build_soft(a, coll):
    objs = _build(a, coll)
    for o in objs:
        if o.name.rsplit("_", 1)[-1] in SOFT:
            for p in o.data.polygons:
                p.use_smooth = True
    return objs


V.build_objects = build_soft


def legs4(a, key, x, y, h, w=0.22, taper=None):
    for sx in (-1, 1):
        for sy in (-1, 1):
            if taper:
                a.cyl(key, w, h, (sx * x, sy * y, 0), r2=taper, seg=6)
            else:
                a.bx(key, (sx * x - w / 2, sy * y - w / 2, 0), (sx * x + w / 2, sy * y + w / 2, h))


def cols_box(mn, mx, name="Body"):
    c = V.Cols()
    c.add(name, mn, mx)
    return c


def flames(a, c, n=3, h=1.1):
    x, y, z = c
    for i in range(n):
        dx = (i - (n - 1) / 2) * 0.45
        a.cone("Fire", 0.28 - 0.05 * abs(dx), h * (1.0 - 0.3 * abs(dx)), (x + dx, y, z), seg=6)


# =========================================================================================================
# 1. GRANDE CHEMINEE DE PIERRE (planche 55 ; VILLAGE_NIVEAUX §5 « grande cheminee de pierre »)
def b_fireplace(a):
    a.bx("Stone", (-5.0, -1.6, 0), (5.0, 2.2, 0.4))
    for s in (-1, 1):
        a.bx("Stone", (s * 2.5 if s > 0 else -4.6, -1.6, 0.4), (4.6 if s > 0 else -2.5, 1.2, 5.4))
    a.bx("Stone", (-2.5, -1.6, 0.4), (2.5, -0.95, 5.4))
    a.bx("Iron", (-2.45, -0.95, 0.4), (2.45, -0.9, 4.6))
    a.bx("Stone", (-2.5, 0.6, 4.6), (2.5, 1.2, 5.4))
    a.bx("WoodDark", (-5.3, -1.6, 5.4), (5.3, 1.6, 6.0), grain=(1, 0, 0))
    for s in (-1, 1):
        a.bx("WoodDark", (s * 4.9 - 0.25, 1.2, 4.6), (s * 4.9 + 0.25, 1.55, 5.4))
    hood = [(-4.4, 6.0), (4.4, 6.0), (3.4, 7.6), (3.4, 12.0), (-3.4, 12.0), (-3.4, 7.6)]
    a.prism_y("Stone", hood, -1.6, 0.7)
    a.bx("Timber", (-3.6, -1.6, 9.0), (3.6, 0.85, 9.4))
    # chenets, buches, braises, flammes
    for x in (-1.4, 1.4):
        a.bx("Iron", (x - 0.08, -0.6, 0.4), (x + 0.08, 0.7, 0.6))
        a.bx("Iron", (x - 0.08, 0.55, 0.4), (x + 0.08, 0.7, 1.3))
        a.uvsphere("Brass", 0.14, (x, 0.62, 1.4), seg=6, rings=4)
    a.bx("Fire", (-1.6, -0.6, 0.4), (1.6, 0.35, 0.52))
    for y, z in ((-0.35, 0.62), (0.15, 0.62)):
        S.rod(a, "Bark", (-1.9, y, z), (1.9, y, z), 0.24, seg=7)
    S.rod(a, "Bark", (-1.5, -0.1, 0.95), (1.4, -0.25, 1.05), 0.22, seg=7)
    flames(a, (0, -0.15, 1.0), n=3, h=1.4)
    # niches a bois sous les jouées (planche 55 : buches empilees)
    for s in (-1, 1):
        x0 = s * 3.55
        a.bx("Iron", (x0 - 0.75, 1.15, 0.4), (x0 + 0.75, 1.2, 2.2))
        for i, (dx, z) in enumerate(((-0.4, 0.62), (0.0, 0.62), (0.4, 0.62), (-0.2, 0.98), (0.2, 0.98), (0.0, 1.34))):
            S.rod(a, "Bark", (x0 + dx, 1.2, z), (x0 + dx, 2.1, z), 0.19, seg=6)
    # bougeoirs de laiton sur le manteau
    for x in (-3.8, 3.8):
        a.cyl("Brass", 0.2, 0.12, (x, 0.6, 6.0), seg=8)
        a.cyl("Brass", 0.06, 0.6, (x, 0.6, 6.12), seg=6)
        a.cyl("Cream", 0.1, 0.55, (x, 0.6, 6.72), seg=6)
        a.cone("Light", 0.07, 0.2, (x, 0.6, 7.27), seg=5)
    return dict(cols=cols_box((-5.0, -1.6, 0), (5.0, 1.2, 12.0)),
                markers={"Fire": ((0, -0.1, 1.2), (0, 1, 0)), "Hearth": ((0, 2.0, 0.4), (0, 1, 0))},
                groups_doc=["Cheminée de pierre texturée (`_Stone`, scan déjà envoyé) : foyer à plaque de fonte, chenets à "
                            "pommeaux de laiton, 3 bûches, braises et flammes `_Fire` (Neon), manteau de bois sombre à "
                            "consoles, hotte trapézoïdale jusqu'à 12 studs avec poutre, niches à bûches de chaque côté, "
                            "2 bougeoirs `_Light`. Repère `Fire` pour la lumière ou les particules posées par le code."])


# =========================================================================================================
# 2. POELE EN FONTE (planche 76 ; VILLAGE_NIVEAUX §5)
def b_stove(a):
    legs4(a, "Iron", 0.95, 0.7, 0.6, w=0.2)
    a.bx("Iron", (-1.25, -0.95, 0.6), (1.25, 0.95, 3.0), bevel=0.06)
    a.bx("Iron", (-1.4, -1.1, 3.0), (1.4, 1.1, 3.25), bevel=0.04)
    a.bx("Iron", (-1.35, -1.05, 0.55), (1.35, 1.05, 0.75))
    a.bx("Iron", (-0.85, 0.95, 1.0), (0.85, 1.08, 2.55))
    a.bx("Glass", (-0.6, 1.08, 1.25), (0.6, 1.1, 2.3))
    a.bx("Fire", (-0.75, 0.6, 1.0), (0.75, 0.94, 1.35))
    flames(a, (0, 0.75, 1.3), n=2, h=0.8)
    a.bx("Brass", (0.6, 1.08, 1.7), (0.9, 1.22, 1.85))
    for z in (1.2, 2.2):
        a.bx("Iron", (-0.95, 1.08, z), (-0.8, 1.14, z + 0.18))
    a.cyl("Iron", 0.4, 0.4, (0, -0.2, 3.25), seg=10)
    a.cyl("Iron", 0.34, 6.6, (0, -0.2, 3.65), seg=10)
    for z in (5.4, 8.0):
        a.cyl("Iron", 0.4, 0.12, (0, -0.2, z), seg=10)
    a.cyl("WoodDark", 0.5, 0.22, (1.95, 0.2, 0), seg=10)
    for i in range(4):
        S.rod(a, "Bark", (1.7 + 0.18 * (i % 2), -0.3 + 0.25 * i, 0.22), (2.25, -0.1 + 0.2 * i, 1.1), 0.12, seg=6)
    return dict(cols=cols_box((-1.4, -1.1, 0), (1.4, 1.1, 10.25)),
                markers={"Fire": ((0, 0.6, 1.6), (0, 1, 0))},
                groups_doc=["Poêle en fonte sur pieds : porte vitrée (`_Glass`) devant les braises `_Fire`, poignée de "
                            "laiton, conduit jusqu'à 10,25 studs (à couper par le plafond), seau de bûches à droite."])


# =========================================================================================================
# 3. FAUTEUIL CLUB EN CUIR (planche 55)
def b_armchair(a):
    legs4(a, "WoodDark", 1.15, 1.05, 0.35, taper=0.11)
    a.box("LeatherTan", (3.0, 2.8, 1.0), (0, 0, 0.85), bevel=0.25, smooth=True)
    a.box("LeatherTan", (2.2, 2.2, 0.5), (0, 0.25, 1.55), bevel=0.2, smooth=True)
    a.box("LeatherTan", (2.6, 0.75, 2.2), (0, -1.0, 2.25), rot=(R(-8), 0, 0), bevel=0.3, smooth=True)
    for s in (-1, 1):
        a.box("LeatherTan", (0.6, 2.7, 1.1), (s * 1.25, 0.05, 1.75), bevel=0.25, smooth=True)
        S.rod(a, "LeatherTan", (s * 1.3, -1.2, 2.35), (s * 1.3, 1.45, 2.35), 0.38, seg=10)
    return dict(cols=cols_box((-1.6, -1.45, 0), (1.6, 1.45, 3.3)),
                markers={"Seat": ((0, 0.3, 1.8), (0, 1, 0))},
                groups_doc=["Fauteuil club en cuir fauve (`_LeatherTan`, normales lissées), accoudoirs roulés, pieds "
                            "tournés. Repère `Seat` pour un Seat posé par le code."])


# =========================================================================================================
# 4. CANAPE A PLAID (planche 55)
def b_sofa(a):
    W = 3.6
    legs4(a, "WoodDark", W - 0.3, 1.1, 0.35, taper=0.11)
    a.box("LeatherTan", (2 * W, 2.8, 1.0), (0, 0, 0.85), bevel=0.25, smooth=True)
    a.box("LeatherTan", (2 * W - 0.4, 0.8, 2.1), (0, -1.0, 2.25), rot=(R(-8), 0, 0), bevel=0.3, smooth=True)
    for s in (-1, 1):
        a.box("LeatherTan", (0.6, 2.7, 1.1), (s * (W - 0.3), 0.05, 1.75), bevel=0.25, smooth=True)
        S.rod(a, "LeatherTan", (s * (W - 0.25), -1.2, 2.35), (s * (W - 0.25), 1.45, 2.35), 0.38, seg=10)
    for x in (-2.1, 0.0, 2.1):
        a.box("LeatherTan", (2.05, 2.1, 0.5), (x, 0.25, 1.55), bevel=0.2, smooth=True)
    # plaid jete sur le dossier et l'assise, cote gauche
    a.box("Plaid", (2.3, 0.12, 2.0), (-1.7, -0.5, 2.6), rot=(R(-8), 0, 0))
    a.box("Plaid", (2.3, 1.4, 0.1), (-1.7, 0.1, 1.83))
    for k in range(3):
        a.box("PlaidDark", (2.32, 0.13, 0.14), (-1.7, -0.52, 2.0 + 0.55 * k), rot=(R(-8), 0, 0))
        a.box("PlaidDark", (0.14, 1.42, 0.11), (-2.4 + 0.7 * k, 0.1, 1.84))
    for x, r in ((-2.4, 12), (2.5, -14)):
        a.box("Cushion", (1.1, 0.45, 1.1), (x, -0.25, 2.3), rot=(R(-20), R(r), 0), bevel=0.2, smooth=True)
    return dict(cols=cols_box((-W - 0.05, -1.45, 0), (W + 0.05, 1.45, 3.3)),
                markers={f"Seat_{i + 1}": ((x, 0.3, 1.8), (0, 1, 0)) for i, x in enumerate((-2.1, 0.0, 2.1))},
                groups_doc=["Canapé 3 places en cuir fauve, plaid écossais rouge à bandes sombres (`_Plaid`, `_PlaidDark`) "
                            "jeté à gauche, 2 coussins crème. Repères `Seat_1` à `Seat_3`."])


# =========================================================================================================
# 5-6. TABLE BASSE ET TAPIS (planche 55)
def b_coffee_table(a):
    legs4(a, "WoodDark", 1.75, 0.95, 1.35, w=0.28)
    a.bx("WoodDark", (-2.1, -1.3, 1.35), (2.1, 1.3, 1.6), bevel=0.05, grain=(1, 0, 0))
    a.bx("WoodLight", (-1.85, -1.05, 0.35), (1.85, 1.05, 0.5), grain=(1, 0, 0))
    for i, (key, h) in enumerate((("BookRed", 0.22), ("BookGreen", 0.18), ("BookNavy", 0.2))):
        z = 1.6 + sum(hh for _, hh in (("", 0.22), ("", 0.18), ("", 0.2))[:i])
        a.box(key, (1.2 - 0.1 * i, 0.85, h), (-1.0, 0.1, z + h / 2), rot=(0, 0, R(8 * i - 6)))
    a.cyl("Brass", 0.35, 0.08, (1.0, -0.2, 1.6), seg=10)
    return dict(cols=cols_box((-2.1, -1.3, 0), (2.1, 1.3, 1.6)),
                groups_doc=["Table basse de bois sombre à tablette basse, pile de 3 livres, plateau de laiton."])


def b_rug(a):
    a.bx("Cushion", (-4.0, -2.8, 0), (4.0, 2.8, 0.06))
    a.bx("RugRed", (-3.6, -2.4, 0.06), (3.6, 2.4, 0.08))
    a.bx("Cushion", (-3.0, -1.8, 0.08), (3.0, -1.6, 0.09))
    a.bx("Cushion", (-3.0, 1.6, 0.08), (3.0, 1.8, 0.09))
    a.bx("Cushion", (-3.0, -1.6, 0.08), (-2.8, 1.6, 0.09))
    a.bx("Cushion", (2.8, -1.6, 0.08), (3.0, 1.6, 0.09))
    a.bx("Cushion", (-0.9, -0.12, 0.08), (0.9, 0.12, 0.09))
    a.bx("Cushion", (-0.12, -0.9, 0.08), (0.12, 0.9, 0.09))
    for s in (-1, 1):
        for i in range(12):
            x = -3.6 + 0.3 + i * 0.6
            a.bx("Cushion", (x - 0.06, s * 2.8 - (0.35 if s < 0 else 0), 0), (x + 0.06, s * 2.8 + (0.35 if s > 0 else 0), 0.03))
    return dict(cols=None, groups_doc=["Tapis rouge sombre à bordure et croix crème, franges aux deux bouts. Sans collision "
                                       "(CanCollide coupé par la finition : rien à heurter)."])


# =========================================================================================================
# 7. BIBLIOTHEQUE (planche 55 ; planche 76 au fond)
def b_bookcase(a):
    W, D, H = 2.6, 0.75, 8.0
    for s in (-1, 1):
        a.bx("WoodDark", (s * W - 0.12 if s > 0 else -W, -D, 0), (W if s > 0 else -W + 0.12, D, H), grain=(0, 0, 1))
    a.bx("WoodDark", (-W, -D, 0), (W, -D + 0.12, H))
    a.bx("Timber", (-W - 0.15, -D, H), (W + 0.15, D + 0.15, H + 0.4))
    a.bx("Timber", (-W, -D, 0), (W, D + 0.05, 0.3))
    shelves = (3.0, 4.6, 6.2)
    for z in (2.85,) + shelves[1:]:
        a.bx("WoodLight", (-W + 0.12, -D + 0.12, z), (W - 0.12, D, z + 0.15))
    # portes basses a panneaux
    for s in (-1, 1):
        x0, x1 = (0.03, W - 0.12) if s > 0 else (-W + 0.12, -0.03)
        a.bx("WoodDark", (x0, D - 0.1, 0.3), (x1, D, 2.85))
        a.bx("WoodLight", (x0 + 0.3, D, 0.65), (x1 - 0.3, D + 0.05, 2.5))
        a.uvsphere("Brass", 0.08, (s * 0.25, D + 0.08, 1.6), seg=6, rings=4)
    keys = ("BookRed", "BookGreen", "BookNavy", "WoodLight", "BookRed", "BookNavy", "BookGreen")
    k = 0
    for z in (3.0, 4.75, 6.35):
        x = -W + 0.2
        while x < W - 0.6:
            w = 0.2 + 0.08 * ((k * 7) % 3)
            h = 1.05 + 0.12 * ((k * 5) % 4)
            if (k % 9) == 8 and x + w * 4 < W - 0.2:
                a.box(keys[k % 7], (w * 4, D * 1.3, 0.2), (x + w * 2, 0.05, z + 0.1))
                x += w * 4 + 0.1
            else:
                a.bx(keys[k % 7], (x, -D + 0.2, z), (x + w, D - 0.12, z + h))
                x += w + 0.02
            k += 1
    a.uvsphere("Brass", 0.22, (W - 0.45, 0.0, 6.35 + 0.22), seg=8, rings=5)
    return dict(cols=cols_box((-W, -D, 0), (W, D, H + 0.4)),
                groups_doc=["Bibliothèque de bois sombre : 3 rayons de livres aux dos vierges (rouge, vert, bleu nuit, "
                            "bois), une pile couchée par rayon, portes basses à panneaux et boutons de laiton, corniche."])


# =========================================================================================================
# 8-11. SALLE A MANGER (planche 76 ; VILLAGE_NIVEAUX §5 « banquettes », « table du chef »)
def b_table_long(a):
    L = 5.0
    a.bx("WoodDark", (-L, -1.75, 2.5), (L, 1.75, 2.85), bevel=0.05, grain=(1, 0, 0))
    for s in (-1, 1):
        x = s * (L - 1.0)
        a.bx("Timber", (x - 0.25, -1.4, 0), (x + 0.25, 1.4, 0.35))
        a.bx("Timber", (x - 0.25, -1.3, 2.2), (x + 0.25, 1.3, 2.5))
        a.prism_x("Timber", [(-0.45, 0.35), (0.45, 0.35), (0.3, 1.3), (0.45, 2.2), (-0.45, 2.2), (-0.3, 1.3)], x - 0.18, x + 0.18)
    a.bx("Timber", (-L + 1.0, -0.15, 0.9), (L - 1.0, 0.15, 1.2))
    for x in (-L + 0.85, L - 0.85):
        a.bx("Timber", (x - 0.1, -0.2, 0.75), (x + 0.1, 0.2, 1.35))
    a.bx("FabricCream", (-L + 0.6, -0.7, 2.85), (L - 0.6, 0.7, 2.87))
    for x in (-2.4, 0.0, 2.4):
        a.cyl("Brass", 0.18, 0.1, (x, 0, 2.87), seg=8)
        a.cyl("Cream", 0.09, 0.55, (x, 0, 2.97), seg=6)
        a.cone("Light", 0.07, 0.2, (x, 0, 3.52), seg=5)
    return dict(cols=cols_box((-L, -1.75, 0), (L, 1.75, 2.85)),
                markers={"Head": ((L + 1.5, 0, 0), (-1, 0, 0))},
                groups_doc=["Table du chef : plateau de 10 × 3,5 studs sur 2 tréteaux chantournés et entretoise chevillée, "
                            "chemin de table crème, 3 bougies `_Light`. Repère `Head` (place du chef en bout)."])


def b_bench_long(a):
    L = 4.6
    a.bx("WoodLight", (-L, -0.65, 1.55), (L, 0.65, 1.8), bevel=0.04, grain=(1, 0, 0))
    for s in (-1, 1):
        x = s * (L - 0.8)
        a.prism_x("Timber", [(-0.55, 0), (0.55, 0), (0.35, 0.5), (0.45, 1.55), (-0.45, 1.55), (-0.35, 0.5)], x - 0.14, x + 0.14)
    a.bx("Timber", (-L + 0.8, -0.1, 0.65), (L - 0.8, 0.1, 0.85))
    a.bx("Cushion", (-L + 0.4, -0.5, 1.8), (L - 0.4, 0.5, 1.95))
    return dict(cols=cols_box((-L, -0.65, 0), (L, 0.65, 1.8)),
                markers={f"Seat_{i + 1}": ((x, 0, 1.95), (0, 1, 0)) for i, x in enumerate((-3.0, -1.0, 1.0, 3.0))},
                groups_doc=["Banquette longue à pieds chantournés et galette crème, 4 places (repères `Seat_1` à `Seat_4`). "
                            "Longueur 9,2 studs : 2 banquettes par table du chef."])


def b_chair(a):
    legs4(a, "WoodDark", 0.6, 0.6, 1.6, w=0.2)
    a.bx("WoodLight", (-0.85, -0.85, 1.6), (0.85, 0.85, 1.82), bevel=0.04)
    for s in (-1, 1):
        a.bx("WoodDark", (s * 0.6 - 0.1, -0.7, 1.82), (s * 0.6 + 0.1, -0.5, 4.1))
    a.bx("WoodDark", (-0.75, -0.72, 3.65), (0.75, -0.48, 4.25), bevel=0.04)
    a.prism_y("WoodDark", [(-0.75, 4.25), (0.75, 4.25), (0.45, 4.5), (0.0, 4.58), (-0.45, 4.5)], -0.72, -0.48)
    for x in (-0.25, 0.0, 0.25):
        a.bx("WoodLight", (x - 0.05, -0.64, 1.82), (x + 0.05, -0.56, 3.65))
    for sy in (-1, 1):
        a.bx("WoodDark", (-0.6, sy * 0.6 - 0.05, 0.55), (0.6, sy * 0.6 + 0.05, 0.65))
    return dict(cols=cols_box((-0.85, -0.85, 0), (0.85, 0.85, 4.58)),
                markers={"Seat": ((0, 0.1, 1.82), (0, 1, 0))},
                groups_doc=["Chaise d'auberge à dossier à barreaux et cimier arrondi, entretoises."])


def b_buffet(a):
    W, D = 3.2, 1.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.cyl("WoodDark", 0.16, 0.35, (sx * (W - 0.3), sy * (D - 0.25), 0), r2=0.12, seg=6)
    a.bx("WoodDark", (-W + 0.1, -D + 0.1, 0.35), (W - 0.1, D - 0.05, 3.4))
    a.bx("WoodLight", (-W - 0.1, -D - 0.05, 3.4), (W + 0.1, D + 0.15, 3.65), bevel=0.04, grain=(1, 0, 0))
    for i in range(3):
        x0 = -W + 0.25 + i * (2 * W - 0.5) / 3
        x1 = x0 + (2 * W - 0.5) / 3 - 0.1
        a.bx("WoodLight", (x0, D - 0.05, 2.65), (x1, D + 0.03, 3.25))
        a.bx("Brass", ((x0 + x1) / 2 - 0.22, D + 0.03, 2.88), ((x0 + x1) / 2 + 0.22, D + 0.11, 2.98))
        a.bx("WoodLight", (x0, D - 0.05, 0.55), (x1, D + 0.03, 2.5))
        a.bx("WoodDark", (x0 + 0.25, D + 0.03, 0.8), (x1 - 0.25, D + 0.06, 2.25))
        a.uvsphere("Brass", 0.08, (x1 - 0.25, D + 0.1, 1.6), seg=6, rings=4)
    for i, (x, key) in enumerate(((-2.2, "Cushion"), (-1.6, "Cushion"))):
        a.cyl(key, 0.45, 0.06, (x + 1.2 * i, 0.0, 3.65), seg=10)
    a.cyl("BookGreen", 0.22, 0.9, (1.6, 0.0, 3.65), r2=0.12, seg=8)
    a.cyl("Brass", 0.2, 0.08, (2.4, 0.1, 3.65), seg=8)
    a.cyl("Cream", 0.09, 0.55, (2.4, 0.1, 3.73), seg=6)
    a.cone("Light", 0.07, 0.2, (2.4, 0.1, 4.28), seg=5)
    return dict(cols=cols_box((-W - 0.1, -D - 0.05, 0), (W + 0.1, D + 0.15, 3.65)),
                groups_doc=["Buffet bas à 3 tiroirs (poignées de laiton) et 3 portes à panneaux, plateau clair ; dessus : "
                            "2 assiettes crème, une carafe vert sapin, un bougeoir `_Light`."])


# =========================================================================================================
# 12. LUSTRE EN BOIS DE CERF (planche 55)
def antler(a, c, ang):
    d = Vector((math.cos(ang), math.sin(ang), 0))
    p0 = Vector(c)
    p1 = p0 + d * 1.2 + Vector((0, 0, 0.45))
    p2 = p1 + d * 1.0 + Vector((0, 0, 0.9))
    p3 = p2 + d * 0.3 + Vector((0, 0, 0.9))
    S.rod(a, "Bone", p0, p1, 0.13, seg=6)
    S.rod(a, "Bone", p1, p2, 0.11, seg=6)
    S.rod(a, "Bone", p2, p3, 0.08, seg=5)
    side = Vector((-d.y, d.x, 0))
    for p, ln in ((p1 + (p2 - p1) * 0.4, 0.7), (p2, 0.6)):
        S.rod(a, "Bone", p, p + side * 0.25 - d * 0.1 + Vector((0, 0, ln)), 0.06, seg=5)
    return p1 + (p2 - p1) * 0.15


def b_chandelier(a):
    zr = 1.0
    a.cyl("Iron", 0.35, 0.5, (0, 0, zr - 0.25), seg=10)
    a.uvsphere("Iron", 0.22, (0, 0, zr - 0.35), seg=8, rings=4)
    for i in range(5):
        ang = R(90 + 72 * i)
        cup = antler(a, (0, 0, zr), ang)
        a.cyl("Brass", 0.22, 0.1, (cup.x, cup.y, cup.z + 0.12), seg=8)
        a.cyl("Cream", 0.09, 0.55, (cup.x, cup.y, cup.z + 0.22), seg=6)
        a.cone("Light", 0.07, 0.2, (cup.x, cup.y, cup.z + 0.77), seg=5)
    a.cyl("Iron", 0.05, 3.0, (0, 0, zr + 0.25), seg=6)
    for k in range(5):
        z = zr + 0.4 + k * 0.55
        a.box("Iron", (0.06, 0.2, 0.32) if k % 2 else (0.2, 0.06, 0.32), (0, 0, z))
    a.cyl("Iron", 0.3, 0.12, (0, 0, zr + 3.25), seg=10)
    return dict(cols=None, markers={"Mount": ((0, 0, zr + 3.37), (0, 0, 1)), "Light": ((0, 0, zr + 1.2), None)},
                groups_doc=["Lustre de 5 bois de cerf (`_Bone`) autour d'un moyeu de fer, 5 bougies `_Light`, chaîne de "
                            "2,8 studs. Se pend : repère `Mount` au plafond (pivot au bas du moyeu). Sans collision."])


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
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitInterior", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("Fireplace_Stone", b_fireplace, 2000, "grande cheminée de pierre (planche 55)")
add("Stove_Iron", b_stove, 900, "poêle en fonte (planche 76)")
add("Armchair_Club", b_armchair, 700, "fauteuil club en cuir (planche 55)")
add("Sofa_Plaid", b_sofa, 1300, "canapé 3 places à plaid (planche 55)")
add("CoffeeTable", b_coffee_table, 300, "table basse (planche 55)")
add("Rug_8", b_rug, 400, "tapis 8 × 5,6 (planche 55)")
add("Bookcase", b_bookcase, 1000, "bibliothèque (planches 55, 76)")
add("TableLong", b_table_long, 500, "table du chef 10 × 3,5 (planche 76)")
add("BenchLong", b_bench_long, 200, "banquette longue 4 places (planche 76)")
add("Chair_Inn", b_chair, 300, "chaise d'auberge (planche 76)")
add("Buffet", b_buffet, 600, "buffet bas (planche 76)")
add("Chandelier_Antler", b_chandelier, 1500, "lustre en bois de cerf (planche 55)")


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

    # plancher et murs de demonstration (rendu seulement)
    for mn, mx in (((-26, -12, -0.2), (26, 10, 0.03)), ((-26, -12.6, 0), (26, -12, 14)), ((-26.6, -12.6, 0), (-26, 10, 14))):
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.active_object
        o.scale = (Vector(mx) - Vector(mn)) * U
        o.location = (Vector(mn) + Vector(mx)) * U / 2
        o.data.materials.append(V.simple_mat("M_Room_prev_" + str(len(copies)), "8C6A4A" if mn[2] < 0 else "D9CDB8", 0.8))
        copies.append(o)
    # salon (planche 55)
    put("Fireplace_Stone", -12, -10.4)
    put("Rug_8", -12, -2.5)
    put("CoffeeTable", -12, -2.5)
    put("Sofa_Plaid", -12, 2.5, rz=180)
    put("Armchair_Club", -18.0, -3.5, rz=-80)
    put("Armchair_Club", -6.0, -3.5, rz=80)
    put("Bookcase", -23.5, -11.1)
    put("Chandelier_Antler", -12, -2.5, 9.0)
    # salle de l'auberge (planche 76)
    put("TableLong", 10, -2)
    put("BenchLong", 10, -4.6)
    put("BenchLong", 10, 0.6, rz=180)
    put("Chair_Inn", 16.6, -2, rz=90)
    put("Chandelier_Antler", 10, -2, 9.0)
    put("Stove_Iron", 22, -9.5)
    put("Buffet", 6, -10.9)
    put("Chair_Inn", 0.5, -8.5, rz=30)
    copies += V.person(coll, -3.0, 2.0)
    copies += V.person(coll, 3.0, 1.5)
    S.render_view(sc, (-26, -12, 0), (26, 8, 13), out, res=(1800, 900), samples=48, direction=(0.0, 1.25, 0.6), lens=35,
                  zoom=1.7)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "ki_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "kit_interior_sheet.png"))
    print(f"SHEET kit_interior_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_interior_salon.png"))
    print("SHEET kit_interior_salon.png 1800x900", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_interior_sheet.png", f"assets/models/{CAT}/kit_interior_salon.png"]


models = V.run_pipeline(root, "model_kit_interior.py", CAT, "Kit intérieurs du village (lot B)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit intérieurs",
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
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet."]
    pose = ["- Pivot au centre, au sol ; l'avant (côté assis, côté foyer, façade des meubles) regarde −Z Roblox.",
            "- Meubles adossés (cheminée, bibliothèque, buffet, poêle) : le dos est à −Y Blender = +Z Roblox, à poser contre "
            "le mur intérieur (demi-profondeur du meuble devant la face intérieure).",
            "- Lustre : pivot au bas du moyeu ; repère `Mount` 4,37 studs plus haut = point d'accroche au plafond.",
            "- Sièges : repères `Seat`, `Seat_1`… (le code y pose des Seat s'il veut faire asseoir les PNJ).",
            "- Feux : braises et flammes en Neon (`_Fire`), bougies `_Light` ; aucune PointLight dans les modèles, une lumière "
            "éventuelle se pose par le code sur le repère `Fire`."]
    combos = ["- **Salon du chalet ou de l'hôtel** (planche 55) : cheminée + tapis + table basse + canapé + 2 fauteuils + "
              "bibliothèque + lustre.",
              "- **Auberge, restaurant d'altitude** (planche 76, VILLAGE_NIVEAUX §5 « table du chef ») : table longue + 2 "
              "banquettes + chaises en bout + poêle + buffet + lustre ; 2 ou 3 tables répétées pour une grande salle.",
              "- **Refuge ou cabane** : poêle + banquette + table longue raccourcie (même maillage, la table du kit village "
              "suffit pour une petite pièce).",
              "- Réemplois : fauteuils et canapé pour le hall de l'hôtel, la bibliothèque pour la maison d'Émile, le buffet pour "
              "la boulangerie ou la fromagerie (comptoir arrière), le lustre au-dessus d'un bar."]
    ps5 = ["- Une MeshPart par matière : 3 à 10 MeshParts par objet ; pierre et bois réutilisent les SurfaceAppearance déjà "
           "envoyées (`rustic_stone_wall_02`, `wood_plank_wall`, `rough_wood`) : aucune nouvelle image.",
           "- Intérieurs vus de près seulement : `RenderFidelity` Automatic suffit ; tapis et lustre sans collision."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot B de `docs/reports/art-inventaire-planches-2026-12-09.md` ; "
         "intérieurs de `docs/design/VILLAGE_NIVEAUX.md` §5 (validé, DEC-087) : poêle en fonte, banquettes, grande cheminée "
         "de pierre, table du chef.",
         "", "Planches suivies (`assets/references/objets/`) : **55** (salon : cheminée, canapé à plaid, fauteuils club, tapis, "
         "table basse, bibliothèque, lustre en bois de cerf) et **76** (salle d'auberge : poêle, table longue, banquettes, "
         "chaises, buffet). Aucun texte, logo ni marque (DEC-050). Planches de contrôle : "
         "`assets/models/kit_interior/kit_interior_sheet.png` (12 objets, avatar de 5 studs) et `kit_interior_salon.png` "
         "(salon et salle composés, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Ressources gratuites (DEC-083) : le Furniture Kit de Kenney n'est pas dans le dépôt et son style (low poly) est trop "
          "simple pour la planche 55 ; tout est modélisé.",
          "Plaid : carreaux suggérés par 6 bandes sombres (pas de texture écossaise) ; une vraie texture demanderait une image "
          "à envoyer.",
          "Intérieurs : aucun bâtiment du village n'a encore d'intérieur visitable ; la place de ces meubles dépend du code "
          "(pièces à ouvrir) et du Studio Director."]
d = dict(title="Kit intérieurs du village (lot B)", script="model_kit_interior.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_interior_sheet.png", f"assets/models/{CAT}/kit_interior_salon.png"]
                                 if DO_RENDER else []),
         finish="finish_kit_interior_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-interior-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
