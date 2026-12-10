# model_collection_lotM4.py : COLLECTION V7, LOT M4 : les Epiques qui sont des objets 3D sans modele, par ordre de
# visibilite en jeu (commande du Studio Director du 2026-12-10). Le coffre de bienvenue et le 1er cadeau du jour sont
# des coffres de glace a plancher Epique (Config/EarlyMoments, DEC-130 §2) : ce sont les Epiques que TOUT joueur voit
# en premier. Ordre retenu : objets tenus et vus par les autres (GearPogo, GadgetCowbell, GadgetCamera), objets poses
# dans la vallee (SpyglassBrass ; RadioVintage, donnee a tous au palier 2 ; PosterAdvert), habillages de glisse et de
# vehicule (RideBoardCarved, SnowmobFlames), compagnon (PalOwlLantern), habillages de remontees (TBarFresco,
# ChairWoodRetro, ChairRed). SkisAuroraPaint (peinture) n'est pas un maillage.
# (ids de src/shared/Config/Catalog.luau ; descriptions : docs/design/COFFRES_V7.md §1.3 et §20.2 ; statut de depart :
# docs/reports/art-collection-v6-audit-2026-12-09.md.)
# Signature Epique (Art Bible §55.2) : le fer forge et une lueur chaude : volutes noires + lanterne ou ampoules ambre
# #FFB65C ; aucun mouvement (M = 0), aucune PointLight.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure, rien copie d'un autre jeu, aucune marque ni texte (DEC-050).
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lotM4.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lotM4.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lotM4_sheet.png et collection_lotM4_porte.png,
#   cartes 512 x 512 a fond transparent assets/icons/collection/<Id>.png,
#   tools/blender/finish_collection_lotM4_studio.luau, docs/reports/import-collection-lotM4-<date>.md
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import collection_geo as G
import tex_tools as T
from collection_geo import tube, strut, ring, lathe, diamond, sun

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "collection"
SLUG = "collection_lotM4"
G.set_root(root)

KEYS = {
    "Forged": ("2A2D33", "Metal", 0.45, 1.0, False, "fer forge noir des volutes, cercles et pieds (signature Epique, "
                                                     "meme couleur que Iron, reprise du lot 3)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton (reprise des lots A a K)"),
    "LeatherDark": ("3E2C22", "Leather", 0.60, 0.0, False, "cuir sombre (reprise du lot 3)"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "flammes (reprise du lot M1) : grandes flammes de la motoneige"),
    "PosterSky": ("8FB7D9", "SmoothPlastic", 0.50, 0.0, False, "ciel d'hiver de l'affiche publicitaire"),
    "PaintRed": ("A8262C", "Wood", 0.60, 0.0, False, "bois peint rouge des sieges rouges (matiere Wood, sans texture)"),
    "FrescoFir": ("2F5A43", "SmoothPlastic", 0.70, 0.0, False, "vert sapin peint des fresques du teleski"),
}
S.register_keys(KEYS)
COLORS = {k: (v[0], v[1]) for k, v in K.PALETTE.items()}
COLORS.update({k: (v[0], v[1]) for k, v in KEYS.items()})
COLORS.update({"BlockDark": ("6B4528", "SmoothPlastic"), "BlockLight": ("8A5A34", "SmoothPlastic"),
               "BlockTimber": ("4A3020", "SmoothPlastic"), "BlockStone": ("8C8C88", "SmoothPlastic"),
               "BlockIron": ("2A2D33", "SmoothPlastic"), "Pane": ("CFE3F0", "Glass")})
COLORS.update({"BoardTop": ("7A5234", "SmoothPlastic"), "BoardBase": ("1E1B1A", "SmoothPlastic"),
               "Obsidian": ("1A1617", "SmoothPlastic"), "Skin": ("EEEAE2", "SmoothPlastic"), "Glass": ("2B3A4F", "Glass")})
EMIT = {"Fire": ("FF8A3A", 1.25), "Light": ("FFB65C", 1.3)}

BOARD_FBX = "assets/models/glisse/snowboard_a.fbx"       # MET_Glisse_Snowboard_A (RideBoardPine, importe v378)
SNOW_FBX = "assets/models/vehicles/snowmobile.fbx"       # MET_Vehicle_Snowmobile
OWL_FBX = "assets/models/companions/owl.fbx"             # MET_Companion_Owl (PalOwlSnowy, importe v378)
OWL_SKIN = "assets/textures/companions/MET_Companion_Owl_Color.png"   # peau peinte (rendu seulement)
K.reset_scene()
SB_BOX, SB_BVH, SB_KEYS = G.fbx_probe(root, BOARD_FBX)
SM_BOX, SM_BVH, SM_KEYS = G.fbx_probe(root, SNOW_FBX)
OW_BOX, OW_BVH, OW_KEYS = G.fbx_probe(root, OWL_FBX)
for tag, bx in (("board", SB_BOX), ("snowmobile", SM_BOX), ("owl", OW_BOX)):
    print(f"REF {tag} box={tuple(round(c, 3) for c in bx['_all'][0])}..{tuple(round(c, 3) for c in bx['_all'][1])}",
          flush=True)
INFO = {}
MXZ = Matrix.Rotation(R(90), 3, "X")          # plan XY local -> plan XZ (face a +Y)
MYZ = Matrix.Rotation(R(-90), 3, "Y")         # plan XY local -> plan ZY (face a +X)


def cols_of(spec, sh):
    c = V.Cols()
    for nm, mn, mx in spec:
        c.add(nm, tuple(Vector(mn) - sh), tuple(Vector(mx) - sh))
    return c


def volute(a, key, c, Mx, R0, a0=0.0, turns=1.2, r=0.03, tail=None, n=10, seg=3, sense=1):
    """Volute de fer forge : spirale qui s'enroule de R0 vers 0,25 R0 dans le plan XY de Mx (3x3), centre c ; `tail`
    (point local 2D) prolonge le depart par une tige droite."""
    c = Vector(c)
    pts = []
    if tail is not None:
        pts.append(c + Mx @ Vector((tail[0], tail[1], 0)))
    for i in range(n + 1):
        t = i / n
        ang = a0 + sense * t * turns * 2 * math.pi
        rr = R0 * (1 - 0.75 * t)
        pts.append(c + Mx @ Vector((rr * math.cos(ang), rr * math.sin(ang), 0)))
    tube(a, key, pts, r, seg=seg, caps=True)
    return pts


def lantern(a, c, s=1.0, metal="Forged", hook=True):
    """Petite lanterne-tempete : socle, 4 montants, coeur `Light` (Neon ambre), toit pyramidal, anneau. c = bas."""
    x, y, z = c
    a.cyl(metal, 0.16 * s, 0.05 * s, (x, y, z), seg=6)
    a.box("Light", (0.2 * s, 0.2 * s, 0.3 * s), (x, y, z + 0.2 * s))
    for dx in (-1, 1):
        for dy in (-1, 1):
            strut(a, metal, (x + dx * 0.12 * s, y + dy * 0.12 * s, z + 0.05 * s),
                  (x + dx * 0.12 * s, y + dy * 0.12 * s, z + 0.36 * s), 0.016 * s, seg=3)
    a.cone(metal, 0.2 * s, 0.17 * s, (x, y, z + 0.36 * s), seg=4, twist=R(45), smooth=False)
    if hook:
        ring(a, metal, (x, y, z + 0.58 * s), MXZ, 0.05 * s, 0.014 * s, n=6, seg=3)
    return Vector((x, y, z + 0.63 * s))


# =========================================================================================================
# 1. BATON SAUTEUR (GearPogo, Epique, Gear Hold) : baton de 3,8 studs : pied de caoutchouc, ressort et tige de fer,
#    repose-pieds de fer a patins de caoutchouc portes par des volutes, tube de fer a bagues de laiton, guidon en T a
#    poignees de bois sombre ; lanterne ambre dans une cage de fer au sommet. Le joueur se tient debout sur les
#    repose-pieds (repere `Feet`), mains sur le guidon (`Grip_L`, `Grip_R`).
def b_pogo(a):
    a.cyl("Rubber", 0.1, 0.2, (0, 0, 0), seg=8, r2=0.085)                                  # pied
    a.cyl("Forged", 0.045, 0.8, (0, 0, 0.18), seg=6)                                       # tige
    coil = [Vector((0.11 * math.cos(2 * math.pi * 5 * t), 0.11 * math.sin(2 * math.pi * 5 * t), 0.24 + 0.54 * t))
            for t in [i / 40 for i in range(41)]]
    tube(a, "Forged", coil, 0.022, seg=3, caps=True)                                       # ressort
    a.cyl("Brass", 0.13, 0.1, (0, 0, 0.78), seg=8)                                         # bague du ressort
    for sx in (-1, 1):                                                                     # repose-pieds
        a.box("Forged", (0.46, 0.24, 0.05), (sx * 0.36, 0, 0.86))
        a.box("Rubber", (0.4, 0.2, 0.03), (sx * 0.38, 0, 0.9))
        volute(a, "Forged", (sx * 0.4, 0, 0.66), MXZ, 0.13, a0=R(90 if sx > 0 else 90), turns=1.15, r=0.025,
               tail=(-sx * 0.3, -0.12), sense=-sx)
    a.cyl("Forged", 0.075, 2.5, (0, 0, 0.86), seg=8)                                       # tube
    for z in (0.92, 1.9, 3.18):
        a.cyl("Brass", 0.095, 0.09, (0, 0, z), seg=8, caps=False)
    a.cyl("Forged", 0.05, 1.24, (-0.62, 0, 3.36), rot=(0, R(90), 0), seg=6)                # guidon
    for sx in (-1, 1):
        lathe(a, "WoodDark", [(0, 0), (0.07, 0), (0.08, 0.06), (0.075, 0.3), (0.085, 0.36), (0, 0.38)], 8,
              Mx=Matrix.Translation((sx * 0.22, 0, 3.36)) @ Matrix.Rotation(R(90 * sx), 4, "Y"))
        a.uvsphere("Brass", 0.065, (sx * 0.64, 0, 3.36), seg=6, rings=4)
        volute(a, "Forged", (sx * 0.34, 0, 3.12), MXZ, 0.11, a0=R(-90), turns=1.1, r=0.022, tail=(-sx * 0.26, -0.2),
               sense=sx)
    # lanterne ambre dans une cage de fer au sommet
    a.cyl("Brass", 0.11, 0.07, (0, 0, 3.4), seg=8)
    a.uvsphere("Light", 0.11, (0, 0, 3.58), seg=8, rings=5)
    for k in range(4):
        t = 2 * math.pi * k / 4 + math.pi / 4
        u = Vector((math.cos(t), math.sin(t), 0))
        tube(a, "Forged", [Vector((0, 0, 3.46)) + u * 0.1, Vector((0, 0, 3.58)) + u * 0.135, Vector((0, 0, 3.7)) + u * 0.09],
             0.014, seg=3, caps=False)
    a.cone("Forged", 0.1, 0.1, (0, 0, 3.68), seg=6)
    a.uvsphere("Forged", 0.03, (0, 0, 3.8), seg=6, rings=4)
    markers = {"Grip": ((0, 0, 3.36), (0, 1, 0)), "Grip_L": ((-0.42, 0, 3.36), (0, 1, 0)),
               "Grip_R": ((0.42, 0, 3.36), (0, 1, 0)), "Feet": ((0, 0, 0.92), (0, 1, 0)), "Tip": ((0, 0, 0.0), None),
               "Lamp": ((0, 0, 3.58), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"', "HoldPose": '"Pogo"'}, groups_doc=[
        "Bâton sauteur de 3,8 studs : **pied de caoutchouc** (`Rubber`), **ressort et tige** de fer, tube de fer à "
        "**3 bagues de laiton** (`Brass`), **guidon en T** à poignées tournées de **bois sombre** (`WoodDark`, texture "
        "déjà envoyée) et pommeaux de laiton.",
        "Signature Épique : **4 volutes de fer forgé** (`Forged`) sous les repose-pieds et sous le guidon, **lanterne "
        "ambre** (`Light`, Neon #FFB65C) dans une cage de fer au sommet ; aucun mouvement du modèle (le rebond est celui "
        "du joueur).",
        "Repères : `Feet` (dessus des repose-pieds : le joueur s'y tient debout), `Grip_L` et `Grip_R` (mains), `Grip` "
        "(milieu du guidon) = main droite (`RightGripAttachment`) tant que la pose « Pogo » n'existe pas, `Tip` (pied : "
        "poussière de neige à chaque rebond), `Lamp`."])


# =========================================================================================================
# 2. CLARINE (GadgetCowbell, Epique, Instant) : clarine a poignee tenue en main : cloche de laiton, cercle et battant de
#    fer, medaillon ambre (soleil de fer forge a coeur Neon) sur la face, joug de fer a 2 volutes, poignee tournee de
#    bois sombre, dragonne de cuir.
def b_cowbell(a):
    rings_ = []
    for z, ax, by in ((0.0, 0.33, 0.23), (0.1, 0.345, 0.245), (0.45, 0.28, 0.2), (0.75, 0.2, 0.14)):
        for i in range(12):
            t = 2 * math.pi * i / 12
            c_, s_ = math.cos(t), math.sin(t)
            e = 0.25
            rings_.append((ax * math.copysign(abs(c_) ** e, c_), by * math.copysign(abs(s_) ** e, s_), z))
    a.hull("Brass", rings_)                                                                # cloche
    a.uvsphere("Brass", 1.0, (0, 0, 0.75), scale=(0.2, 0.14, 0.07), seg=10, rings=5)       # epaule
    a.box("Forged", (0.72, 0.52, 0.05), (0, 0, 0.13))                                      # cercle de fer
    a.uvsphere("Forged", 0.08, (0, 0, -0.05), seg=6, rings=4)                              # battant
    # medaillon : soleil de fer forge a coeur ambre sur la face avant (inclinee)
    tilt = math.atan2(0.045, 0.65)
    Mf = Matrix.Rotation(R(-90) + tilt, 3, "X")
    C = Vector((0, 0.232, 0.4))
    sun(a, "Forged", C, Mf, 0.1, n_rays=8, r_tube=0.018, ray=(0.08, 0.05), w=0.02, n=10)
    diamond(a, "Light", tuple(C + Vector((0, 0.01, 0))), 0.075, 0.03, 0.075)
    # joug de fer et 2 volutes, poignee de bois, virole de laiton
    tube(a, "Forged", [(-0.15, 0, 0.78), (-0.13, 0, 0.92), (0, 0, 1.0), (0.13, 0, 0.92), (0.15, 0, 0.78)], 0.03, seg=4)
    for sx in (-1, 1):
        volute(a, "Forged", (sx * 0.29, 0, 0.9), MXZ, 0.09, a0=R(180 if sx > 0 else 0), turns=1.1, r=0.022,
               tail=(-sx * 0.16, -0.1), sense=sx)
    a.cyl("Brass", 0.07, 0.1, (0, 0, 0.98), seg=8)
    lathe(a, "WoodDark", [(0, 1.06), (0.055, 1.06), (0.05, 1.18), (0.08, 1.45), (0.072, 1.66), (0.05, 1.72), (0, 1.74)], 8)
    ring(a, "LeatherDark", (0, 0, 1.12), Matrix.Identity(3), 0.07, 0.025, n=8, seg=3)      # dragonne
    tube(a, "LeatherDark", [(0.06, 0, 1.12), (0.18, 0, 1.0), (0.3, 0, 1.08), (0.34, 0, 1.3), (0.22, 0, 1.42),
                            (0.07, 0, 1.3)], 0.022, seg=3)
    markers = {"Grip": ((0, 0, 1.42), (0, 1, 0)), "Bell": ((0, 0, 0.2), None)}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"'}, groups_doc=[
        "Clarine à poignée de 1,9 stud (d'après les clarines du magasin `MET_KitShop_CowBells_8`, une seule, tenue en "
        "main) : **cloche de laiton** (`Brass`) au cercle et au battant de **fer**, **poignée tournée de bois sombre** "
        "(`WoodDark`, texture déjà envoyée) à virole de laiton, **dragonne de cuir** (`LeatherDark`).",
        "Signature Épique : **joug et 2 volutes de fer forgé** (`Forged`) entre la cloche et la poignée, **médaillon** "
        "de la face avant : soleil de fer forgé à **cœur ambre** (`Light`, Neon #FFB65C). Aucun mouvement du modèle (le "
        "code agite la clarine à l'appel).",
        "Repères : `Grip` (milieu de la poignée, regard vers l'avant) = main droite (`RightGripAttachment`) ; `Bell` "
        "(son de l'appel, capacité `Call` à 60 studs)."])


# =========================================================================================================
# 3. APPAREIL PHOTO (GadgetCamera, Epique, Instant) : chambre pliante d'epoque tenue devant la poitrine : caisse de bois
#    clair, soufflet de cuir a 4 plis, rails et objectif de laiton, lentille sombre ; flash a coupelle de laiton et
#    ampoule ambre sur un bras de fer forge, volutes de fer sur les flancs ; poignee de cuir.
def b_camera(a):
    a.box("WoodLight", (0.9, 0.42, 0.62), (0, 0, 0.36))                                     # caisse
    a.box("Brass", (0.94, 0.46, 0.04), (0, 0, 0.06))
    a.box("Brass", (0.94, 0.46, 0.04), (0, 0, 0.66))
    for i in range(4):                                                                     # soufflet
        y0 = 0.21 + i * 0.1
        w0, w1 = 0.58 - 0.045 * i, 0.58 - 0.045 * (i + 1)
        pts = []
        for y, w in ((y0, w0), (y0 + 0.05, w1 + 0.03), (y0 + 0.1, w1)):
            pts += [(sx * w / 2, y, 0.36 + sz * w / 2 * 0.85) for sx in (-1, 1) for sz in (-1, 1)]
        a.hull("LeatherDark", pts)
    for sx in (-1, 1):                                                                     # rails
        strut(a, "Brass", (sx * 0.2, 0.2, 0.08), (sx * 0.2, 0.68, 0.08), 0.025, seg=4)
    a.box("WoodLight", (0.46, 0.05, 0.46), (0, 0.635, 0.36))                               # porte-objectif
    a.cyl("Brass", 0.14, 0.2, (0, 0.66, 0.36), rot=(R(-90), 0, 0), seg=10, r2=0.125)       # objectif
    ring(a, "Brass", (0, 0.86, 0.36), MXZ, 0.12, 0.018, n=10, seg=3)
    a.cyl("Forged", 0.105, 0.01, (0, 0.855, 0.36), rot=(R(-90), 0, 0), seg=10)            # lentille sombre
    a.box("Brass", (0.18, 0.16, 0.1), (0.24, -0.05, 0.73))                                 # viseur
    tube(a, "LeatherDark", [(-0.3, -0.04, 0.68), (-0.25, -0.04, 0.84), (0, -0.04, 0.88), (0.08, -0.04, 0.84)], 0.03, seg=4)
    # volutes de fer forge sur les 2 flancs
    for sx in (-1, 1):
        volute(a, "Forged", (sx * 0.465, 0.02, 0.36), MYZ, 0.14, a0=R(0), turns=1.15, r=0.02, n=10, sense=1)
    # flash : bras de fer forge (volute), coupelle de laiton, ampoule ambre
    tube(a, "Forged", [(-0.46, 0.0, 0.5), (-0.58, 0.0, 0.62), (-0.6, 0.02, 0.95), (-0.55, 0.06, 1.1)], 0.025, seg=4)
    volute(a, "Forged", (-0.67, 0.01, 0.74), MXZ, 0.08, a0=R(0), turns=1.1, r=0.018, tail=(0.08, -0.14))
    Mfl = Matrix.Translation((-0.55, 0.06, 1.12)) @ Matrix.Rotation(R(-90), 4, "X")
    lathe(a, "Brass", [(0.03, -0.02), (0.08, 0.02), (0.17, 0.1), (0.19, 0.12)], 10, Mx=Mfl)
    a.uvsphere("Light", 0.07, (-0.55, 0.1, 1.12), seg=8, rings=5)
    markers = {"Grip": ((0.45, 0.0, 0.36), (0, 1, 0)), "Lens": ((0, 0.87, 0.36), (0, 1, 0)),
               "Flash": ((-0.55, 0.14, 1.12), (0, 1, 0))}
    sh = G.normalize(a)
    return dict(cols=V.Cols(), markers=G.shift_markers(markers, sh), avatar_at=None,
                attrs={"HoldAttach": '"RightGripAttachment"', "HoldPose": '"TwoHands"'}, groups_doc=[
        "Chambre pliante d'époque de 1,3 stud (le trépied photo de l'arbre `MET_Tree_PhotoTripod`, appareil seul, tenu) : "
        "**caisse de bois clair** (`WoodLight`, texture déjà envoyée) cerclée de laiton, **soufflet de cuir** à 4 plis "
        "(`LeatherDark`), rails, objectif, viseur de **laiton** (`Brass`), lentille sombre, poignée de cuir.",
        "Signature Épique : **volutes de fer forgé** (`Forged`) sur les 2 flancs, **bras de flash** en fer forgé à "
        "volute, coupelle de laiton et **ampoule ambre** (`Light`, Neon #FFB65C ; l'éclair blanc du mode photo est du "
        "code).",
        "Repères : `Grip` (flanc droit, regard vers l'avant) = main droite ; `Lens` (axe de l'objectif, vers l'avant) ; "
        "`Flash`."])


# =========================================================================================================
# 4. LONGUE-VUE EN LAITON (SpyglassBrass, Epique, Decor SmallDecor) : lunette de laiton a 3 tirages sur trepied de bois
#    sombre, tete et fourche de fer, 3 volutes de fer forge sous la tete, lanterne ambre pendue au centre du trepied.
#    L'oculaire est a hauteur d'yeux (4,3 studs) cote -Y ; la lunette vise +Y (devant) en montant de 12 degres.
def b_spyglass(a):
    H = 4.15
    legs = []
    for k in range(3):
        t = 2 * math.pi * k / 3 + math.pi / 2
        u = Vector((math.cos(t), math.sin(t), 0))
        foot = u * 1.15
        top = Vector((0, 0, H - 0.05)) + u * 0.14
        strut(a, "WoodDark", tuple(top), tuple(foot), 0.065, seg=5)
        a.cone("Forged", 0.07, 0.18, tuple(foot), rot=(R(180), 0, 0), seg=5)                # embout
        for f in (0.35,):
            p = top.lerp(foot, f)
            a.cyl("Forged", 0.082, 0.08, tuple(p - Vector((0, 0, 0.04))), seg=6, caps=False)
        legs.append((u, top, foot))
        # volute sous la tete, dans le plan vertical de la jambe
        Mk = Matrix((tuple(u), (0, 0, 1), tuple(u.cross(Vector((0, 0, 1)))))).transposed()
        volute(a, "Forged", Vector((0, 0, H - 0.62)) + u * 0.4, Mk, 0.15, a0=R(150), turns=1.15, r=0.025,
               tail=(-0.36, 0.42), sense=-1)
    ring(a, "Forged", (0, 0, 1.55), Matrix.Identity(3), 0.68, 0.025, n=12, seg=3)           # cercle des jambes
    a.cyl("Forged", 0.2, 0.14, (0, 0, H - 0.08), seg=8)                                    # tete
    a.cyl("Brass", 0.12, 0.12, (0, 0, H + 0.06), seg=8)
    for sx in (-1, 1):                                                                     # fourche
        strut(a, "Forged", (sx * 0.12, 0, H + 0.15), (sx * 0.2, 0, H + 0.5), 0.03, seg=4)
    Z0 = H + 0.5
    d = Vector((0, math.cos(R(12)), math.sin(R(12))))
    Mt = Matrix.Translation((0, 0, Z0)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    lathe(a, "Brass", [(0, -1.45), (0.07, -1.45), (0.075, -1.1), (0.1, -1.08), (0.1, -0.5), (0.13, -0.48), (0.13, 0.3),
                       (0.16, 0.32), (0.16, 1.15), (0.185, 1.2), (0.185, 1.4), (0.16, 1.4)], 10, Mx=Mt)
    for z in (0.32, 1.15, -0.48):
        ring(a, "Forged", tuple(Mt @ Vector((0, 0, z))), Mt.to_3x3(), 0.165 if z > 0 else 0.135, 0.022, n=10, seg=3)
    a.cyl("Forged", 0.155, 0.02, tuple(Mt @ Vector((0, 0, 1.36))), rot=d.to_track_quat("Z", "Y").to_euler(), seg=10)
    a.cyl("Forged", 0.035, 0.46, (-0.23, 0, Z0), rot=(0, R(90), 0), seg=6)                  # tourillon
    # lanterne ambre pendue sous la tete
    strut(a, "Forged", (0, 0, H - 0.08), (0, 0, 2.72), 0.02, seg=3)
    lantern(a, (0, 0, 1.98), s=1.2)
    eye = Mt @ Vector((0, 0, -1.45))
    lens = Mt @ Vector((0, 0, 1.4))
    markers = {"Eyepiece": (tuple(eye), (0, -1, 0)), "Lens": (tuple(lens), tuple(d)), "Lamp": ((0, 0, 2.2), None),
               "Star": ((0, 0, 5.8), None)}
    cols = [("Tripod", (-0.75, -0.75, 0.0), (0.75, 0.75, H + 0.2))]
    sh = G.normalize(a)
    INFO["spy_eye"] = tuple(round(c, 2) for c in eye - sh)
    return dict(cols=cols_of(cols, sh), markers=G.shift_markers(markers, sh), avatar_at=None, groups_doc=[
        "Longue-vue de 4,8 studs : **lunette de laiton à 3 tirages** (`Brass`) et pare-soleil, cerclages et "
        "lentille de **fer** sombre, posée sur une tête et une fourche de fer ; **trépied de bois sombre** (`WoodDark`, "
        "texture déjà envoyée) à embouts et bagues de fer, cercle de fer entre les jambes.",
        "Signature Épique : **3 volutes de fer forgé** (`Forged`) sous la tête, **lanterne-tempête ambre** (`Light`, "
        "Neon #FFB65C) pendue au centre du trépied. Aucun mouvement du modèle.",
        "Oculaire à hauteur d'yeux (repère `Eyepiece`, côté arrière), la lunette vise l'avant (+Y Blender = -Z Roblox) en "
        "montant de 12° (`Lens`). `Star` (au-dessus) : point de départ de l'étoile de la capacité « Vigie » (code). "
        "Collision `Tripod`."])


# =========================================================================================================
# 5. RADIO DE LA STATION (RadioVintage, Epique, Decor SmallDecor ; donnee a tous au palier 2) : poste « cathedrale » de
#    bois sombre (arche), toile creme, barreaux et cadre de laiton, cadran ambre, 2 boutons ; cimier de 2 volutes de fer ;
#    sur un gueridon de bois a 3 pieds de fer forge a volutes.
def b_radio(a):
    ZT = 2.2
    a.cyl("WoodDark", 0.72, 0.08, (0, 0, ZT), seg=12)                                      # plateau
    ring(a, "Brass", (0, 0, ZT + 0.04), Matrix.Identity(3), 0.72, 0.02, n=12, seg=3)
    for k in range(3):
        t = 2 * math.pi * k / 3 + math.pi / 2
        u = Vector((math.cos(t), math.sin(t), 0))
        pts = [u * 0.36 + Vector((0, 0, ZT)), u * 0.3 + Vector((0, 0, 1.6)), u * 0.28 + Vector((0, 0, 1.0)),
               u * 0.42 + Vector((0, 0, 0.45)), u * 0.62 + Vector((0, 0, 0.18))]
        tube(a, "Forged", pts, 0.04, seg=4, caps=True)
        Mk = Matrix((tuple(u), (0, 0, 1), tuple(u.cross(Vector((0, 0, 1)))))).transposed()
        volute(a, "Forged", u * 0.68 + Vector((0, 0, 0.1)), Mk, 0.1, a0=R(160), turns=1.1, r=0.03, tail=(-0.06, 0.08),
               sense=-1)
        volute(a, "Forged", u * 0.5 + Vector((0, 0, ZT - 0.22)), Mk, 0.13, a0=R(-110), turns=1.1, r=0.025,
               tail=(-0.2, 0.2), sense=1)
    ring(a, "Forged", (0, 0, 0.8), Matrix.Identity(3), 0.33, 0.025, n=10, seg=3)
    # poste « cathedrale »
    Z = ZT + 0.08
    a.box("WoodDark", (1.44, 0.8, 0.12), (0, 0, Z + 0.06))                                 # socle
    arch = [(0.65, 0.0), (0.65, 0.9), (0.6, 1.15), (0.46, 1.38), (0.25, 1.53), (0.0, 1.58)]
    a.hull("WoodDark", [(sx * x, sy * 0.35, Z + 0.12 + z) for x, z in arch for sx in (-1, 1) for sy in (-1, 1)])
    inner = [(0.42, 0.55), (0.42, 1.05), (0.36, 1.22), (0.22, 1.36), (0.0, 1.4)]
    a.hull("FabricCream", [(sx * x, y, Z + 0.12 + z) for x, z in inner for sx in (-1, 1) for y in (0.34, 0.37)])
    rim = [(-x, Z + 0.12 + z) for x, z in inner] + [(x, Z + 0.12 + z) for x, z in reversed(inner[:-1])]
    tube(a, "Brass", [(x, 0.38, z) for x, z in rim], 0.03, seg=4, caps=True, smooth=False)
    for x in (-0.28, -0.14, 0.0, 0.14, 0.28):                                              # barreaux
        top = G.lerp_tab([(-0.42, 1.05), (-0.36, 1.22), (-0.22, 1.36), (0.0, 1.4), (0.22, 1.36), (0.36, 1.22),
                          (0.42, 1.05)], x)
        a.box("Brass", (0.035, 0.03, top - 0.55), (x, 0.385, Z + 0.12 + (0.55 + top) / 2))
    Md = Matrix.Rotation(R(-90), 3, "X")
    a.cyl("Light", 0.17, 0.02, (0, 0.35, Z + 0.4), rot=(R(-90), 0, 0), seg=10)              # cadran
    ring(a, "Brass", (0, 0.37, Z + 0.4), Md, 0.17, 0.022, n=10, seg=3)
    a.box("Forged", (0.02, 0.012, 0.14), (0.03, 0.375, Z + 0.43), rot=(0, R(-30), 0))        # aiguille
    for sx in (-1, 1):
        a.cyl("Brass", 0.075, 0.08, (sx * 0.44, 0.35, Z + 0.32), rot=(R(-90), 0, 0), seg=8)
        a.cyl("Brass", 0.05, 0.06, (sx * 0.44, 0.43, Z + 0.32), rot=(R(-90), 0, 0), seg=8, r2=0.04)
    # cimier : 2 volutes de fer forge adossees et une boule de laiton
    zc = Z + 0.12 + 1.58
    for sx in (-1, 1):
        volute(a, "Forged", (sx * 0.2, 0, zc + 0.13), MXZ, 0.12, a0=R(-90 if sx > 0 else -90), turns=1.15, r=0.03,
               tail=(-sx * 0.2, -0.14), sense=sx)
    a.uvsphere("Brass", 0.06, (0, 0, zc + 0.05), seg=6, rings=4)
    markers = {"Sound": ((0, 0.4, Z + 0.9), (0, 1, 0)), "Dial": ((0, 0.37, Z + 0.4), (0, 1, 0))}
    cols = [("Table", (-0.72, -0.72, 0.0), (0.72, 0.72, ZT + 0.08)),
            ("Radio", (-0.72, -0.4, ZT + 0.08), (0.72, 0.4, zc))]
    sh = G.normalize(a)
    return dict(cols=cols_of(cols, sh), markers=G.shift_markers(markers, sh), avatar_at=None, groups_doc=[
        "Radio « cathédrale » de 1,9 stud sur un guéridon de 2,3 studs (4,4 au total, lisible dans la vallée) : "
        "**caisse en arche de bois sombre** (`WoodDark`, texture déjà envoyée), **toile crème** (`FabricCream`), "
        "**cadre et 5 barreaux de laiton** (`Brass`), 2 boutons de laiton ; plateau de bois cerclé de laiton.",
        "Signature Épique : **cadran ambre** (`Light`, Neon #FFB65C, aiguille de fer) ; **fer forgé** (`Forged`) : "
        "3 pieds galbés à **6 volutes** (pieds et consoles), cercle d'entretoise, **cimier de 2 volutes** sur l'arche. "
        "Aucun mouvement ; la musique et le son d'ambiance (proposés) partent du repère `Sound`.",
        "Face avant +Y (= -Z Roblox, vers le joueur à la pose). Collisions `Table` et `Radio`."])


# =========================================================================================================
# 6. AFFICHE PUBLICITAIRE (PosterAdvert, Epique, Potion consommable) : porte-affiche de bois sombre (2 montants, cadre),
#    affiche creme a montagne rouge enneigee et soleil ambre (aucun texte), cimier de fer forge a 2 volutes, 2 lampes
#    col-de-cygne en fer a ampoule ambre, pieds de fer a volutes. Proposition : pose devant la billetterie tant que l'effet
#    (+20 % de clients, 15 min) dure.
def b_poster(a):
    W, Hb, Z0 = 2.3, 2.9, 0.9
    for sx in (-1, 1):                                                                     # montants et pieds
        a.box("Forged", (0.14, 0.14, Z0 + Hb + 0.25), (sx * (W / 2 + 0.08), 0, (Z0 + Hb + 0.25) / 2))
        a.box("Forged", (0.12, 1.1, 0.08), (sx * (W / 2 + 0.08), 0, 0.04))
        for sy in (-1, 1):
            volute(a, "Forged", (sx * (W / 2 + 0.08), sy * 0.32, 0.22), MYZ, 0.12, a0=R(90), turns=1.1, r=0.025,
                   tail=None, sense=sy)
    a.box("Forged", (W + 0.1, 0.1, 0.1), (0, 0, Z0 - 0.06))                            # cadre
    a.box("Forged", (W + 0.1, 0.1, 0.1), (0, 0, Z0 + Hb + 0.06))
    a.box("FabricCream", (W, 0.05, Hb), (0, 0.0, Z0 + Hb / 2))                             # affiche (marge creme)
    a.box("PosterSky", (W - 0.24, 0.01, Hb - 0.24), (0, 0.027, Z0 + Hb / 2))              # ciel
    # image : montagne rouge a 2 sommets, neige creme, soleil ambre, collines (aucun texte)
    yb = 0.035
    mount = [(-1.1, Z0 + 0.25), (-0.35, Z0 + 1.9), (-0.05, Z0 + 1.55), (0.35, Z0 + 2.2), (1.1, Z0 + 0.25)]
    a.faces("Red", [(x, yb + 0.005, z) for x, z in mount] + [(x, yb + 0.025, z) for x, z in mount],
            [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)])
    for (px, pz), w, h in (((-0.35, Z0 + 1.9), 0.3, 0.36), ((0.35, Z0 + 2.2), 0.36, 0.42)):
        cap = [(px - w, pz - h), (px, pz), (px + w, pz - h), (px + 0.1, pz - h + 0.12), (px - 0.08, pz - h + 0.06)]
        a.faces("FabricCream", [(x, yb + 0.03, z) for x, z in cap] + [(x, yb + 0.06, z) for x, z in cap],
                [(0, 4, 3, 2, 1), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)])
    a.cyl("Light", 0.3, 0.03, (-0.55, yb, Z0 + 2.45), rot=(R(-90), 0, 0), seg=12)          # soleil ambre
    a.box("Red", (W - 0.3, 0.03, 0.2), (0, yb + 0.012, Z0 + 0.2))                          # bandeau sans texte
    # cimier de fer forge
    zc = Z0 + Hb + 0.12
    for sx in (-1, 1):
        volute(a, "Forged", (sx * 0.32, 0, zc + 0.22), MXZ, 0.2, a0=R(-90), turns=1.15, r=0.035,
               tail=(-sx * 0.3, -0.22), sense=sx)
        volute(a, "Forged", (sx * 0.85, 0, zc + 0.12), MXZ, 0.12, a0=R(-90), turns=1.1, r=0.03,
               tail=(sx * 0.25, -0.12), sense=-sx)
    a.cone("Forged", 0.09, 0.32, (0, 0, zc), seg=4, twist=R(45), smooth=False)
    # 2 lampes col-de-cygne en fer, ampoule ambre tournee vers l'affiche
    for sx in (-1, 1):
        x0 = sx * (W / 2 + 0.08)
        tube(a, "Forged", [(x0, 0.08, Z0 + Hb + 0.1), (x0, 0.35, Z0 + Hb + 0.45), (x0 * 0.8, 0.75, Z0 + Hb + 0.5),
                           (x0 * 0.62, 0.95, Z0 + Hb + 0.32)], 0.03, seg=4)
        Ml = Matrix.Translation((x0 * 0.62, 0.95, Z0 + Hb + 0.3)) @ Matrix.Rotation(R(200), 4, "X")
        lathe(a, "Forged", [(0.05, -0.02), (0.1, 0.05), (0.2, 0.18), (0.21, 0.2)], 8, Mx=Ml)
        a.uvsphere("Light", 0.08, tuple(Ml @ Vector((0, 0, 0.1))), seg=8, rings=5)
    markers = {"Front": ((0, 0.1, Z0 + Hb / 2), (0, 1, 0)), "Lamp_L": ((-0.73, 0.95, Z0 + Hb + 0.2), None),
               "Lamp_R": ((0.73, 0.95, Z0 + Hb + 0.2), None)}
    cols = [("Board", (-W / 2 - 0.16, -0.12, 0.0), (W / 2 + 0.16, 0.12, Z0 + Hb + 0.25))]
    sh = G.normalize(a)
    return dict(cols=cols_of(cols, sh), markers=G.shift_markers(markers, sh), avatar_at=None, groups_doc=[
        "Porte-affiche de 4,6 studs **tout en fer forgé** (`Forged`) : 2 montants et cadre ; **affiche** toilée à marge "
        "crème (`FabricCream`), **ciel d'hiver** (`PosterSky`), **montagne rouge** à 2 sommets enneigés (`Red`, neige "
        "crème), bandeau rouge **sans texte** (DEC-050), **soleil ambre** (`Light`).",
        "Signature Épique : **cimier de 4 volutes de fer forgé** (`Forged`) et pointe, **2 lampes col-de-cygne** en fer "
        "à ampoule ambre (`Light`, Neon #FFB65C) tournées vers l'affiche, pieds de fer à 4 volutes.",
        "Objet consommable : l'affiche s'utilise depuis le sac (+20 % de clients, 15 min). **Proposition** : le code la "
        "pose devant la billetterie (repère `Front` vers les clients) tant que l'effet dure, puis la retire. Collision "
        "`Board`."])


# =========================================================================================================
# 7. SNOWBOARD GRAVE (RideBoardCarved, Epique, Ride) : HABILLAGE de MET_Glisse_Snowboard_A (meme boite `_Anchor`, meme
#    pivot) : volutes de fer forge incrustees sur le dessus (rosace au centre, paires a la spatule et au talon, filets
#    le long des carres), pastilles ambre aux coeurs. Points poses par lancer de rayons sur le dessus de la planche
#    (cle `BoardTop` : rien sur les fixations).
def board_pt(x, y, lift=0.018):
    loc, nrm, idx = G.hit(SB_BVH, (x, y, 5.0), (0, 0, -1))
    if loc is None or SB_KEYS[idx] != "BoardTop":
        return None
    return loc + Vector((0, 0, lift))


def board_run(a, key, pts2d, r=0.02):
    """Projette une polyligne 2D sur le dessus de la planche ; coupe aux fixations. Renvoie le nombre de troncons."""
    run, n = [], 0
    for pt in list(pts2d) + [None]:
        p = board_pt(*pt) if pt is not None else None
        if p is not None:
            run.append(p)
            continue
        if len(run) >= 2:
            tube(a, key, run, r, seg=3, caps=True)
            n += 1
        run = []
    return n


def spiral2d(c, R0, a0, turns, sense=1, n=10, tail=None, sy=1.0):
    pts = [] if tail is None else [(c[0] + tail[0], c[1] + tail[1])]
    for i in range(n + 1):
        t = i / n
        ang = a0 + sense * t * turns * 2 * math.pi
        rr = R0 * (1 - 0.75 * t)
        pts.append((c[0] + rr * math.cos(ang), c[1] + sy * rr * math.sin(ang)))
    return pts


def b_board_carved(a):
    runs = 0
    # filets le long des carres (x = +-0,42), de la spatule au talon, coupes aux fixations
    for sx in (-1, 1):
        runs += board_run(a, "Forged", [(sx * 0.42, -2.25 + 4.5 * i / 30) for i in range(31)])
    # rosace centrale : 4 volutes autour d'une pastille ambre
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        c = (0.17 * math.cos(t), 0.26 * math.sin(t))
        runs += board_run(a, "Forged", spiral2d(c, 0.13, t + math.pi, 1.1, sense=1 if k % 2 else -1,
                                               tail=(-0.12 * math.cos(t), -0.2 * math.sin(t))))
    gems = [(0, 0)]
    # spatule et talon : paire de volutes adossees + pastille
    for sy in (-1, 1):
        yc = sy * 1.72
        for sx in (-1, 1):
            runs += board_run(a, "Forged", spiral2d((sx * 0.18, yc), 0.14, R(90 * sy), 1.15, sense=-sx * sy,
                                                   tail=(-sx * 0.16, -sy * 0.25)))
            gems.append((sx * 0.18, yc))
    n_g = 0
    for x, y in gems:
        p = board_pt(x, y, lift=0.0)
        if p is not None:
            diamond(a, "Light", tuple(p + Vector((0, 0, 0.012))), 0.07, 0.07, 0.025)
            n_g += 1
    hx, hy, hz = G.sym_anchor(a, SB_BOX["_all"])
    INFO["board"] = dict(anchor=(hx, hy, hz), runs=runs, gems=n_g)
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Glisse_Snowboard_A"'}, groups_doc=[
        "**Habillage** de `MET_Glisse_Snowboard_A` (attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la "
        f"planche (X ± {V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), donc "
        "`piece:PivotTo(planche:GetPivot())` puis soudure. Toutes les pièces sont posées par **lancer de rayons sur le "
        "dessus de la planche** (`BoardTop`) et coupées aux fixations : rien ne flotte ni ne passe sous une fixation.",
        f"**Gravure de fer forgé** (`Forged`, {runs} tronçons) : **rosace de 4 volutes** au centre, **paires de volutes "
        "adossées** à la spatule et au talon, **filets** le long des 2 carres. "
        f"**{n_g} pastilles ambre** (`Light`, Neon #FFB65C) au cœur de la rosace et au bout des paires.",
        "La planche garde sa texture de dessus (`MET_BoardTop_Artisan`) : aucune image nouvelle. Repères de la planche "
        "inchangés (ceux de `MET_Glisse_Snowboard_A`)."])


# =========================================================================================================
# 8. MOTONEIGE A FLAMMES (SnowmobFlames, Epique, SkinSnowmob) : HABILLAGE de MET_Vehicle_Snowmobile (meme boite
#    `_Anchor`) : grandes flammes Neon orange et flammes ambre interieures epousant les flancs du capot (lancer de rayons
#    sur les pieces `Red`), pare-buffle de fer forge a 2 volutes devant le nez. Le corps est recolore par le code
#    (Config/Snowmobile.Skins.SnowmobFlames : proposition « noir laque » plus bas).
def flank_ribbon(a, key, sx, center, widths, off=0.03, th=0.035):
    rows = []
    for (y, z), w in zip(center, widths):
        row = []
        for dz in (-w / 2, w / 2):
            loc, nrm, idx = G.hit(SM_BVH, (sx * 10.0, y, z + dz), (-sx, 0, 0))
            k_ = SM_KEYS[idx] if loc is not None else None
            if k_ not in ("Red", "Steel") and not (k_ == "Iron" and 1.3 < abs(loc.x) < 1.62):
                row = None
                break
            row.append(loc)
        if row is None:
            break
        rows.append(row)
    INFO.setdefault("flame_rows", []).append(len(rows))
    if len(rows) < 2:
        return 0
    verts, faces = [], []
    for lo, hi in rows:
        for p, d in ((lo, off), (hi, off), (hi, off + th), (lo, off + th)):
            verts.append(tuple(p + Vector((sx * d, 0, 0))))
    n = len(rows)
    for i in range(n - 1):
        for j in range(4):
            j2 = (j + 1) % 4
            f = (i * 4 + j, i * 4 + j2, (i + 1) * 4 + j2, (i + 1) * 4 + j)
            faces.append(f if sx > 0 else tuple(reversed(f)))
    faces.append((3, 2, 1, 0) if sx > 0 else (0, 1, 2, 3))
    e = (n - 1) * 4
    faces.append((e, e + 1, e + 2, e + 3) if sx > 0 else (e + 3, e + 2, e + 1, e))
    a.faces(key, verts, faces, smooth=False)
    return n


def flame_path(ctrl, n, phase):
    """Ligne mediane d'une flamme : points de controle (y, z) de l'avant vers l'arriere, petite ondulation."""
    y0, y1 = ctrl[0][0], ctrl[-1][0]
    pts = []
    for i in range(n):
        t = i / (n - 1)
        y = y0 + (y1 - y0) * t
        pts.append((y, G.lerp_tab([(c[0], c[1]) for c in ctrl], y) + 0.025 * math.sin(phase + 2 * math.pi * t)))
    return pts


def b_snowmob_flames(a):
    # flancs du capot : on cherche le point le plus en avant touche sur une piece `Red` a z = 1,7
    nose_y = None
    for y in [4.9 - 0.05 * i for i in range(40)]:
        loc, nrm, idx = G.hit(SM_BVH, (10.0, y, 1.7), (-1, 0, 0))
        if loc is not None and SM_KEYS[idx] == "Red":
            nose_y = y
            break
    nose_y = nose_y if nose_y is not None else 4.4
    y0 = min(4.55, nose_y - 0.12)
    # sondage par rayons (2026-12-10) : pieces `Red` de z = 1,2 a 2,2 a l'avant (y 4,6 a 3,8), puis une bande de
    # z = 1,45 a 1,72 jusqu'a y = 1,9 (pieces de fer au-dessus et au-dessous) : les flammes naissent larges a l'avant
    # et se resserrent dans la bande (forme classique d'une flamme qui file vers l'arriere).
    big = [([(4.22, 1.98), (3.85, 1.82), (3.4, 1.66), (2.6, 1.68), (1.95, 1.66)], 0.2),
           ([(4.5, 1.6), (3.4, 1.58), (2.4, 1.6), (1.9, 1.58)], 0.2),
           ([(4.45, 1.32), (3.9, 1.44), (3.4, 1.52), (2.7, 1.5)], 0.17)]
    small = [([(4.35, 1.8), (3.8, 1.66), (3.2, 1.6), (2.7, 1.61)], 0.09),
             ([(4.38, 1.45), (3.8, 1.52), (3.3, 1.56), (3.0, 1.55)], 0.08)]
    nb = 0
    for sx in (-1, 1):
        for i, (ctrl, w) in enumerate(big):
            nb += flank_ribbon(a, "Fire", sx, flame_path(ctrl, 9, 0.5 * i), [w * (1 - 0.9 * (k / 8) ** 1.3)
                                                                            for k in range(9)],
                               off=0.03 + 0.012 * i) > 0
        for i, (ctrl, w) in enumerate(small):
            nb += flank_ribbon(a, "Light", sx, flame_path(ctrl, 7, 1.0 + i),
                               [w * (1 - 0.9 * (k / 6) ** 1.3) for k in range(7)], off=0.07 + 0.01 * i, th=0.02) > 0
    # pare-buffle de fer forge devant le nez (entre les skis), 2 volutes dans l'arceau
    ny = None
    for z in (1.0, 1.2, 1.4):
        loc, nrm, idx = G.hit(SM_BVH, (0, 20.0, z), (0, -1, 0))
        if loc is not None:
            ny = max(ny or -99, loc.y)
    ny = (ny if ny is not None else 5.0) + 0.22
    tube(a, "Forged", [(-0.95, ny - 0.55, 0.75), (-0.95, ny - 0.1, 1.05), (-0.6, ny, 1.4), (0, ny + 0.05, 1.48),
                       (0.6, ny, 1.4), (0.95, ny - 0.1, 1.05), (0.95, ny - 0.55, 0.75)], 0.05, seg=5, caps=True)
    strut(a, "Forged", (-0.95, ny - 0.1, 1.05), (0.95, ny - 0.1, 1.05), 0.04, seg=4)
    for sx in (-1, 1):
        volute(a, "Forged", (sx * 0.38, ny - 0.03, 1.22), MXZ, 0.13, a0=R(-90), turns=1.15, r=0.028,
               tail=(-sx * 0.36, -0.15), sense=sx)
    hx, hy, hz = G.sym_anchor(a, SM_BOX["_all"])
    INFO["snowmob"] = dict(anchor=(hx, hy, hz), flames=nb, nose=round(nose_y, 2), bar=round(ny, 2))
    return dict(cols=V.Cols(), markers={"Spark_L": ((-1.7, y0, 1.9), None), "Spark_R": ((1.7, y0, 1.9), None)},
                attrs={"OverlayOf": '"MET_Vehicle_Snowmobile"'}, groups_doc=[
        "**Habillage** de `MET_Vehicle_Snowmobile` (attribut `OverlayOf`) : même boîte `_Anchor` que la motoneige (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), donc **même "
        "pivot** que l'habillage de l'aurore (lot M2) ; le code soude ses pièces sur la motoneige.",
        f"**Flammes** ({nb} langues sur les 2 flancs) posées par **lancer de rayons sur le capot** (pièces `Red` et "
        "`Steel` de la motoneige) : par flanc, 3 grandes flammes orange (`Fire`, Neon #FF8A3A) qui naissent larges "
        "derrière le phare et se resserrent en filant vers l'arrière, 2 flammes ambre (`Light`, Neon #FFB65C) "
        "par-dessus.",
        "Signature Épique : **pare-buffle de fer forgé** (`Forged`) devant le nez, entre les skis, arceau, traverse et "
        "**2 volutes**. Lueur chaude = les flammes Neon ; aucun mouvement (le « démarrage en trombe » est du code). "
        "Repères `Spark_L`, `Spark_R` (étincelles proposées au démarrage en trombe, 3 s)."])


# =========================================================================================================
# 9. CHOUETTE A LA LANTERNE (PalOwlLantern, Epique, Companion) : ACCESSOIRE de MET_Companion_Owl : lanterne de laiton
#    tenue au bec par son anse (repere `Bail` = point `Carry` de la chouette), cimier de 2 volutes de fer forge, coeur
#    ambre. Meme boite `_Anchor` que la chouette (pivot identique a la pose de repos).
OWL_CARRY = Vector((0.0, 0.12 * 0.72 / 0.28, 0.44 * 0.72 / 0.28))   # repere `Carry` du compagnon (model_companions)


def b_owl_lantern(a):
    beak = None
    for z in [OWL_CARRY.z + 0.2 - 0.02 * i for i in range(21)]:
        loc, nrm, idx = G.hit(OW_BVH, (0, 5.0, z), (0, -1, 0))
        if loc is not None and OW_KEYS[idx] == "Skin" and (beak is None or loc.y > beak.y):
            beak = loc
    bail = Vector((0, max(OWL_CARRY.y, beak.y - 0.02 if beak else 0), beak.z if beak else OWL_CARRY.z))
    s = 0.75
    top = Vector((0, 0.78, bail.z - 0.12))
    base = top - Vector((0, 0, 0.63 * s))
    # anse de laiton du bec a l'anneau de la lanterne
    tube(a, "Brass", [bail + Vector((-0.04, 0, 0)), bail + Vector((0, 0.05, 0.04)), bail + Vector((0.04, 0, 0)),
                      bail.lerp(top, 0.5) + Vector((0, 0.04, 0.05)), top], 0.018, seg=3)
    x, y, z = base
    a.cyl("Brass", 0.16 * s, 0.05 * s, (x, y, z), seg=8)
    a.cyl("Light", 0.1 * s, 0.3 * s, (x, y, z + 0.05 * s), seg=8)
    for k in range(4):
        t = 2 * math.pi * k / 4 + math.pi / 4
        strut(a, "Brass", (x + 0.12 * s * math.cos(t), y + 0.12 * s * math.sin(t), z + 0.05 * s),
              (x + 0.12 * s * math.cos(t), y + 0.12 * s * math.sin(t), z + 0.36 * s), 0.016 * s, seg=3)
    a.cone("Brass", 0.18 * s, 0.17 * s, (x, y, z + 0.36 * s), seg=8)
    for sx in (-1, 1):
        volute(a, "Forged", (x + sx * 0.06, y, z + 0.52 * s), MXZ, 0.055, a0=R(-90), turns=1.1, r=0.012,
               tail=(-sx * 0.06, -0.06), sense=sx, n=8)
    ring(a, "Brass", tuple(top), MXZ, 0.03, 0.01, n=6, seg=3)
    hx, hy, hz = G.sym_anchor(a, OW_BOX["_all"])
    INFO["owl"] = dict(anchor=(hx, hy, hz), bail=tuple(round(c, 3) for c in bail))
    return dict(cols=V.Cols(), markers={"Bail": (tuple(bail), (0, 1, 0)), "Lamp": (tuple(base + Vector((0, 0, 0.2 * s))), None)},
                attrs={"AccessoryOf": '"MET_Companion_Owl"', "AttachBone": '"Head"'}, groups_doc=[
        "**Accessoire** de `MET_Companion_Owl` (attribut `AccessoryOf`) : boîte `_Anchor` symétrique autour de l'origine "
        "de la chouette (X ± {0}, Y ± {1}, Z 0 à {2} studs Blender) : à la pose de repos, ".format(
            V.fr(round(hx, 2)), V.fr(round(hy, 2)), V.fr(round(hz, 2))) +
        "`PivotTo` sur le pivot de la chouette tombe juste. Le code soude ensuite l'accessoire à l'os `Head` "
        "(attribut `AttachBone` ; un `Bone` est un Attachment : `RigidConstraint` entre le repère `Bail` et le point "
        "`Carry` de la chouette, bout du bec).",
        "**Lanterne de laiton** (`Brass`) de 0,5 stud tenue au bec par son anse, **cœur ambre** (`Light`, Neon #FFB65C), "
        "**cimier de 2 volutes de fer forgé** (`Forged`). Repère `Lamp` (lueur de la capacité « éclaire la nuit »).",
        "La chouette de base porte déjà une lanterne de fer au cou (`_Iron`, `_Light`) : **proposition** : la masquer "
        "quand l'accessoire est porté (une seule lanterne)."])


# =========================================================================================================
# 10-11. SIEGES DU TELESIEGE (ChairWoodRetro, ChairRed, Epiques, SkinChair) : sieges 4 places COMPLETS qui remplacent
#    MET_KitChair_Seat_A* (meme boite `_Anchor` que le siege realiste, meme pivot = repose-pieds, memes reperes `Grip` et
#    `Seat_1..4`). Suspente, joug et accoudoirs de fer forge noir a 4 volutes, 2 lanternes ambre aux bouts du joug ;
#    assise et dossier a lattes (bois clair pour le retro ; bois peint rouge et 4 coussins creme pour le rouge).
SEAT_FBX = "assets/models/kit_chair/seat_a.fbx"          # MET_KitChair_Seat_A (siege realiste, palier 3)
SEAT_BOX, _sb, _sk = G.fbx_probe(root, SEAT_FBX)
SEAT_X = (-2.85, -0.95, 0.95, 2.85)                      # places Seat_1..4 (Config/ChairLift.SeatPlaces)


def chair_common(a, slat, plank, cushions=False):
    a.box("Forged", (0.9, 0.5, 0.7), (0, 0, 8.45))                                         # pince
    a.uvsphere("Brass", 0.07, (0, 0, 8.78), seg=6, rings=4)
    tube(a, "Forged", [(0, 0, 8.1), (0, -0.3, 7.2), (0, -0.85, 6.0), (0, -1.25, 5.0), (0, -1.25, 4.7)], 0.09, seg=6)
    a.cyl("Brass", 0.12, 0.14, (0, -0.3, 7.12), rot=(R(-18), 0, 0), seg=8, caps=False)
    yoke = [(-3.95, -1.1, 2.1), (-3.98, -1.2, 3.6), (-3.85, -1.25, 4.5), (-3.5, -1.25, 4.7), (3.5, -1.25, 4.7),
            (3.85, -1.25, 4.5), (3.98, -1.2, 3.6), (3.95, -1.1, 2.1)]
    tube(a, "Forged", yoke, 0.08, seg=5, caps=True)                                        # joug et montants
    for sx in (-1, 1):
        tube(a, "Forged", [(sx * 3.95, -1.1, 2.1), (sx * 4.0, -0.2, 1.72), (sx * 4.0, 0.95, 1.72)], 0.07, seg=5)
        tube(a, "Forged", [(sx * 3.98, -1.15, 3.0), (sx * 4.02, 0.45, 3.0), (sx * 4.02, 0.8, 2.75),
                           (sx * 4.0, 0.9, 1.75)], 0.055, seg=4)                            # accoudoir
        volute(a, "Forged", (sx * 0.5, -1.25, 5.17), MXZ, 0.2, a0=R(-90), turns=1.15, r=0.04, tail=(-sx * 0.42, -0.2),
               sense=sx)
        volute(a, "Forged", (sx * 4.01, 0.3, 2.42), MYZ, 0.2, a0=R(0), turns=1.1, r=0.035, tail=(0.5, 0.3), sense=1)
        lantern(a, (sx * 3.8, -1.25, 4.76), s=0.9)                                          # lanternes du joug
        for x in (1.1, 3.3):                                                               # repose-pieds
            strut(a, "Forged", (sx * x, 0.95, 1.7), (sx * x, 2.05, 0.22), 0.045, seg=4)
    for y in (-0.95, 0.95):
        strut(a, "Forged", (-3.98, y, 1.7), (3.98, y, 1.7), 0.05, seg=4)
    for x in (-1.9, 0.0, 1.9):
        strut(a, "Forged", (x, -0.95, 1.68), (x, 0.95, 1.68), 0.045, seg=4)
    tube(a, "Forged", [(-3.6, 2.1, 0.2), (3.6, 2.1, 0.2)], 0.06, seg=5, caps=True)
    a.box(plank, (7.0, 0.45, 0.08), (0, 1.85, 0.26))
    for y in (-0.78, -0.39, 0.0, 0.39, 0.78):                                               # assise a lattes
        a.box(slat, (7.8, 0.34, 0.1), (0, y, 1.8))
    for z in (2.25, 2.65, 3.05, 3.45, 3.85):                                                # dossier a lattes
        a.box(slat, (7.8, 0.1, 0.28), (0, -1.05 - (z - 2.0) * 0.1, z), rot=(R(-6), 0, 0))
    if cushions:
        for x in SEAT_X:
            a.box("FabricCream", (1.72, 1.55, 0.12), (x, 0.05, 1.91))
            a.box("FabricCream", (1.72, 0.12, 1.1), (x, -0.98, 2.75), rot=(R(-6), 0, 0))
    hx, hy, hz = G.sym_anchor(a, SEAT_BOX["_all"])
    markers = {"Grip": ((0, 0, 8.5), None)}
    markers.update({f"Seat_{i + 1}": ((x, 0.1, 1.9), (0, 1, 0)) for i, x in enumerate(SEAT_X)})
    markers.update({"Lamp_L": ((-3.8, -1.25, 5.0), None), "Lamp_R": ((3.8, -1.25, 5.0), None)})
    return (hx, hy, hz), markers


def chair_doc(anchor, what):
    hx, hy, hz = anchor
    return [
        "**Siège complet** qui remplace le siège du télésiège (attribut `ReplaceOf` = `MET_KitChair_Seat_A`) : même boîte "
        f"`_Anchor` que le siège réaliste (X ± {V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} "
        "studs Blender), même pivot (repose-pieds), **mêmes repères** `Grip` (pince, 8,5 studs) et `Seat_1` à `Seat_4` "
        "(Config/ChairLift.SeatPlaces) : `ChairRideService` peut le poser à la place du siège sans autre changement.",
        what,
        "Signature Épique : **suspente, joug, accoudoirs et repose-pieds de fer forgé** (`Forged`) à **4 volutes** "
        "(2 sous la pince, 2 sous les accoudoirs), **2 lanternes ambre** (`Light`, Neon #FFB65C) aux bouts du joug "
        "(repères `Lamp_L`, `Lamp_R`), pince et bagues de laiton (`Brass`). Pas de garde-corps mobile (siège rétro)."]


def b_chair_retro(a):
    anc, markers = chair_common(a, "WoodLight", "WoodLight")
    INFO["chair_retro"] = anc
    return dict(cols=V.Cols(), markers=markers, attrs={"ReplaceOf": '"MET_KitChair_Seat_A"'}, groups_doc=chair_doc(
        anc, "Assise de 5 lattes, **dossier de 5 lattes** et planche du repose-pieds en **bois clair** (`WoodLight`, "
             "texture déjà envoyée) : le télésiège d'autrefois, 4 places."))


def b_chair_red(a):
    anc, markers = chair_common(a, "PaintRed", "PaintRed", cushions=True)
    INFO["chair_red"] = anc
    return dict(cols=V.Cols(), markers=markers, attrs={"ReplaceOf": '"MET_KitChair_Seat_A"'}, groups_doc=chair_doc(
        anc, "Lattes et repose-pieds en **bois peint rouge** (`PaintRed`, matière Wood) et **4 coussins crème** "
             "(`FabricCream`) assise et dossier : la même structure que le siège rétro (kit commun, DEC-084)."))


# =========================================================================================================
# 12. CABINE DE TELESKI A FRESQUE (TBarFresco, Epique, SkinTBar) : HABILLAGE de MET_Lift_StationBottom_A_Look1 (gare
#    aval du teleski, cabine du perchman) : fresques peintes sur enduit (montagnes, sapins, soleil ambre ; aucun texte)
#    au-dessus de la porte et sous la fenetre, encadrement peint de la fenetre a fronton, cadres et consoles de fer forge,
#    2 lanternes ambre de part et d'autre de la porte. Faces mesurees par lancer de rayons (2026-12-10) : mur lateral
#    x = +5,60 (porte de y -4,3 a -2,6, z < 4,8), mur avant y = -5,60 (fenetre x 3,0 a 4,5, z 3,0 a 4,8).
STATION_FBX = "assets/models/kit_debut/tbar_station_bottom_look1.fbx"
ST_BOX, ST_BVH, ST_KEYS = G.fbx_probe(root, STATION_FBX)


def wall_side(u, z, d):
    return Vector((5.6 + d, u, z))


def wall_front(u, z, d):
    return Vector((u, -5.6 - d, z))


def slab(a, key, poly, wall, nrm, d0, d1):
    """Prisme plat : polygone (u, z) du mur, extrude de d0 a d1 le long de la normale du mur."""
    pts = [wall(u, z, 0.0) for u, z in poly]
    n = Vector()
    for i in range(len(pts)):                                                              # normale de Newell
        p, q = pts[i], pts[(i + 1) % len(pts)]
        n += Vector(((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y)))
    if n.dot(Vector(nrm)) < 0:
        poly = list(reversed(poly))
    m = len(poly)
    verts = [tuple(wall(u, z, d0)) for u, z in poly] + [tuple(wall(u, z, d1)) for u, z in poly]
    faces = [tuple(reversed(range(m))), tuple(range(m, 2 * m))]
    faces += [(i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m)]
    a.faces(key, verts, faces, smooth=False)


def rect(u0, u1, z0, z1):
    return [(u0, z0), (u1, z0), (u1, z1), (u0, z1)]


def fresco_scene(a, wall, nrm, u0, u1, z0, z1, sun=True, firs=5):
    """Paysage peint : enduit, chaine de montagnes enneigees, rang de sapins, soleil ambre."""
    W, H = u1 - u0, z1 - z0
    slab(a, "Plaster", rect(u0, u1, z0, z1), wall, nrm, 0.0, 0.03)
    if sun:
        slab(a, "Light", [(u0 + 0.28 * W + 0.17 * math.cos(2 * math.pi * k / 10), z0 + 0.74 * H + 0.17 * math.sin(
            2 * math.pi * k / 10)) for k in range(10)], wall, nrm, 0.03, 0.045)
    prof = [(0.0, 0.32), (0.14, 0.62), (0.26, 0.45), (0.43, 0.9), (0.57, 0.52), (0.74, 0.78), (0.88, 0.5), (1.0, 0.36)]
    mount = [(u0 + 0.04 * W + 0.92 * W * t, z0 + h * H) for t, h in prof]
    slab(a, "RockFar", [(u1 - 0.04 * W, z0 + 0.1 * H), (u0 + 0.04 * W, z0 + 0.1 * H)] + mount, wall, nrm, 0.045, 0.06)
    for i in (1, 3, 5):
        t, h = prof[i]
        tl, hl = prof[i - 1]
        tr, hr = prof[i + 1]
        pu, pz = u0 + 0.04 * W + 0.92 * W * t, z0 + h * H
        f = 0.32
        lu = (u0 + 0.04 * W + 0.92 * W * (t + (tl - t) * f), z0 + (h + (hl - h) * f) * H)
        ru = (u0 + 0.04 * W + 0.92 * W * (t + (tr - t) * f), z0 + (h + (hr - h) * f) * H)
        slab(a, "Plaster", [lu, (pu, pz), ru, ((pu + ru[0]) / 2, ru[1] + 0.05 * H), ((pu + lu[0]) / 2, lu[1] + 0.02 * H)],
             wall, nrm, 0.06, 0.075)
    for k in range(firs):
        cu = u0 + W * (0.12 + 0.76 * k / max(1, firs - 1))
        s_ = 0.16 * H * (1.0 if k % 2 == 0 else 0.8)
        for lvl in range(2):
            zb = z0 + 0.06 * H + lvl * s_ * 0.8
            slab(a, "FrescoFir", [(cu - s_ * (0.62 - 0.15 * lvl), zb), (cu + s_ * (0.62 - 0.15 * lvl), zb),
                                  (cu, zb + s_ * 1.2)], wall, nrm, 0.075, 0.09)


def iron_frame(a, wall, u0, u1, z0, z1, d=0.08, r=0.045, volutes=True):
    pts = [wall(u, z, d) for u, z in rect(u0, u1, z0, z1)]
    tube(a, "Forged", pts, r, seg=4, closed=True, smooth=False)
    if volutes:
        for u, sgn in ((u0, -1), (u1, 1)):
            c = wall(u + sgn * 0.2, z1 + 0.2, d)
            Mw = Matrix(((wall(1, 0, 0) - wall(0, 0, 0))[:], (wall(0, 1, 0) - wall(0, 0, 0))[:],
                         (wall(0, 0, 1) - wall(0, 0, 0))[:])).transposed()
            volute(a, "Forged", c, Mw, 0.17, a0=R(-90), turns=1.15, r=0.035, tail=(-sgn * 0.22, -0.2), sense=sgn)


def wall_lantern(a, wall, nrm, u, z):
    """Console de fer forge (volute) portant une lanterne ambre, a z au-dessus du sol."""
    n = Vector(nrm)
    base = wall(u, z, 0.0)
    tip = base + n * 0.75
    tube(a, "Forged", [base + Vector((0, 0, 0.35)), base + n * 0.4 + Vector((0, 0, 0.32)), tip + Vector((0, 0, 0.25))],
         0.035, seg=4)
    strut(a, "Forged", tuple(base - Vector((0, 0, 0.1))), tuple(base + n * 0.35 + Vector((0, 0, 0.3))), 0.03)
    a.box("Forged", (0.3, 0.3, 0.06) if abs(n.x) < 0.5 else (0.06, 0.3, 0.3), tuple(base + Vector((0, 0, 0.12))))
    lantern(a, tuple(tip + Vector((0, 0, -0.42))), s=1.0)
    return tip + Vector((0, 0, -0.22))


def b_tbar_fresco(a):
    # mur lateral (+X) : grande fresque au-dessus de la porte, 2 lanternes de part et d'autre de la porte
    nx = (1, 0, 0)
    fresco_scene(a, wall_side, nx, -5.15, -1.85, 4.95, 6.2, sun=True, firs=6)
    iron_frame(a, wall_side, -5.15, -1.85, 4.95, 6.2)
    lamps = {}
    for i, u in enumerate((-4.62, -2.2)):
        p = wall_lantern(a, wall_side, nx, u, 3.95)
        lamps[f"Lamp_{i + 1}"] = (tuple(p), None)
    # mur avant (-Y) : encadrement peint de la fenetre a fronton, fresque sous la fenetre, consoles de fer
    ny = (0, -1, 0)
    for poly in (rect(2.72, 4.78, 2.72, 3.0), rect(2.72, 4.78, 4.8, 5.08), rect(2.72, 3.0, 3.0, 4.8),
                 rect(4.5, 4.78, 3.0, 4.8)):
        slab(a, "Plaster", poly, wall_front, ny, 0.0, 0.03)
    slab(a, "Plaster", [(2.6, 5.08), (4.9, 5.08), (3.75, 5.85)], wall_front, ny, 0.0, 0.03)          # fronton
    slab(a, "RockFar", [(2.95, 5.16), (4.55, 5.16), (3.75, 5.66)], wall_front, ny, 0.03, 0.045)
    slab(a, "Light", [(3.75 + 0.11 * math.cos(2 * math.pi * k / 8), 5.33 + 0.11 * math.sin(2 * math.pi * k / 8))
                      for k in range(8)], wall_front, ny, 0.045, 0.06)
    fresco_scene(a, wall_front, ny, 2.35, 5.2, 1.25, 2.55, sun=False, firs=4)
    iron_frame(a, wall_front, 2.35, 5.2, 1.25, 2.55, volutes=False)
    for x in (2.95, 4.55):                                                                 # consoles sous l'appui
        volute(a, "Forged", (x, -5.85, 2.78), MYZ, 0.17, a0=R(90), turns=1.1, r=0.035,
               tail=(0.1, 0.24), sense=-1)
    tube(a, "Forged", [(2.7, -5.72, 3.0), (4.8, -5.72, 3.0)], 0.05, seg=4, caps=True)       # appui de fer
    hx, hy, hz = G.sym_anchor(a, ST_BOX["_all"])
    INFO["tbar"] = dict(anchor=(hx, hy, hz))
    return dict(cols=V.Cols(), markers=lamps, attrs={"OverlayOf": '"MET_Lift_StationBottom_A_Look1"'}, groups_doc=[
        "**Habillage** de `MET_Lift_StationBottom_A_Look1` (gare aval du téléski, `TrackModels.TBarStationAssets`, "
        "attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la gare (X ± "
        f"{V.fr(round(hx, 2))}, Y ± {V.fr(round(hy, 2))}, Z 0 à {V.fr(round(hz, 2))} studs Blender), donc "
        "`PivotTo(gare:GetPivot())` (pivot = centre de la poulie au sol). Faces des murs **mesurées par lancer de "
        "rayons** sur le FBX de la gare (mur latéral x = 5,60, mur avant y = -5,60).",
        "**Fresques peintes sur enduit** (`Plaster`), sans aucun texte : chaîne de **montagnes** (`RockFar`) aux "
        "sommets enneigés, **rang de sapins** (`FrescoFir`), **soleil ambre** (`Light`, Neon) ; grande fresque au-dessus "
        "de la porte (3,3 × 1,25 studs), petite fresque sous la fenêtre ; **encadrement peint** de la fenêtre à fronton "
        "(soleil ambre au fronton), à la manière des façades peintes des Alpes.",
        "Signature Épique : **cadres de fer forgé** (`Forged`) à volutes, appui et 2 consoles de fer sous la fenêtre, "
        "**2 lanternes ambre** sur consoles de fer de part et d'autre de la porte (repères `Lamp_1`, `Lamp_2`). Les "
        "murs gardent leur couleur choisie par le joueur (emplacements `_BlockDark`, `_BlockLight` inchangés)."])


# =========================================================================================================
SPECS, ROLE = [], {}


def add(cid, fn, budget, rarity, cat, slot, role, prestige):
    name = f"MET_Collection_{cid}"

    def wrapped(a, *args):
        info = fn(a, *args) or {}
        attrs = dict(info.get("attrs", {}))
        attrs.update({"CollectionId": f'"{cid}"', "Rarity": f'"{rarity}"', "SlotType": f'"{slot}"'})
        info["attrs"] = attrs
        return info
    SPECS.append(dict(name=name, builder=wrapped, folder="Collection", budget=budget, file=cid.lower(), short=name, cid=cid))
    ROLE[name] = dict(cid=cid, rarity=rarity, cat=cat, slot=slot, role=role, prestige=prestige)


add("GearPogo", b_pogo, 1500, "Epic", "Gear", "Hold", "bâton sauteur", "2/3/2/1/0/1 = 9")
add("GadgetCowbell", b_cowbell, 1000, "Epic", "Gadget", "Instant", "clarine", "2/3/2/0/0/1 = 8")
add("GadgetCamera", b_camera, 1200, "Epic", "Gadget", "Instant", "appareil photo", "2/3/2/0/0/1 = 8")
add("SpyglassBrass", b_spyglass, 1500, "Epic", "Decor", "SmallDecor", "longue-vue en laiton", "3/3/2/0/0/1 = 9")
add("RadioVintage", b_radio, 1500, "Epic", "Decor", "SmallDecor", "radio de la station", "2/3/2/0/0/2 = 9")
add("PosterAdvert", b_poster, 1200, "Epic", "Potion", "Consumable", "affiche publicitaire", "3/3/2/0/0/1 = 9")
add("RideBoardCarved", b_board_carved, 900, "Epic", "Ride", "Ride", "habillage du snowboard gravé", "1/3/2/1/0/1 = 8")
add("SnowmobFlames", b_snowmob_flames, 1000, "Epic", "RideSkin", "SkinSnowmob", "habillage de la motoneige à flammes",
    "2/3/3/0/0/1 = 9")
add("PalOwlLantern", b_owl_lantern, 500, "Epic", "Companion", "Companion", "lanterne de la chouette",
    "2/3/2/1/0/1 = 9")
add("TBarFresco", b_tbar_fresco, 1500, "Epic", "Skin", "SkinTBar", "habillage de la cabine du téléski à fresque",
    "2/3/2/0/0/1 = 8")
add("ChairWoodRetro", b_chair_retro, 2000, "Epic", "Skin", "SkinChair", "siège rétro du télésiège", "2/3/2/0/0/1 = 8")
add("ChairRed", b_chair_red, 2000, "Epic", "Skin", "SkinChair", "siège rouge du télésiège", "2/3/2/0/0/1 = 8")

# Recoloration du corps de la motoneige a flammes (PROPOSITION pour Config/Snowmobile.Skins.SnowmobFlames, fichier du
# Lead) : corps noir laque pour que les flammes Neon ressortent (orange sur orange ne se lit pas).
FLAMES_PAINT = {"Red": ("Obsidian", "1A1617", "SmoothPlastic"), "Steel": ("Iron", "2A2D33", "Metal")}


# =========================================================================================================
# Rendus
def composite(by, coll, cid, card=False):
    base = []
    if cid == "RideBoardCarved":
        base = [o for o in G.import_fbx(root, BOARD_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, None, card)
    elif cid == "SnowmobFlames":
        base = [o for o in G.import_fbx(root, SNOW_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, {k: v[0] for k, v in FLAMES_PAINT.items()}, card)
    elif cid == "TBarFresco":
        base = [o for o in G.import_fbx(root, STATION_FBX, coll) if G.key_of(o) != "Anchor"]
        G.paint(base, COLORS, EMIT, None, card)
    elif cid == "PalOwlLantern":
        base = [o for o in G.import_fbx(root, OWL_FBX, coll) if G.key_of(o) not in ("Anchor", "Iron", "Light")]
        G.paint(base, COLORS, EMIT, None, card)
        skin = T.image_mat("M_owl_skin", os.path.join(root, OWL_SKIN), rough=0.85)
        for o in base:
            if G.key_of(o) == "Skin":
                o.data.materials.clear()
                o.data.materials.append(skin)
    extra = [o.copy() for o in by[f"MET_Collection_{cid}"] if G.key_of(o) != "Anchor"]
    for o in extra:
        coll.objects.link(o)
    G.paint(extra, COLORS, EMIT, None, card)
    out = base + extra
    for o in out:
        o.hide_render = False
    return out


CARD_DIR = {"GearPogo": (1.0, 1.3, 0.45), "GadgetCowbell": (1.0, 1.3, 0.45), "GadgetCamera": (1.0, 1.3, 0.5),
            "SpyglassBrass": (1.3, 1.0, 0.45), "RadioVintage": (0.8, 1.3, 0.45), "PosterAdvert": (0.7, 1.3, 0.35),
            "RideBoardCarved": (1.1, 0.7, 1.3), "SnowmobFlames": (1.3, 0.9, 0.5), "PalOwlLantern": (0.9, 1.3, 0.35),
            "TBarFresco": (1.25, -1.0, 0.45), "ChairWoodRetro": (0.9, 1.3, 0.4), "ChairRed": (0.9, 1.3, 0.4)}


def render(sc, built, mdir):
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        G.paint(b["objs"], COLORS, EMIT)
        for o in b["objs"]:
            if G.key_of(o) == "Anchor":
                o.hide_render = True
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    tiles = S.render_tiles(sc, built, mdir, "colM4_tmp", ref, res=(620, 480), samples=32)
    W_, H_ = S.save_grid(tiles, 3, os.path.join(mdir, f"{SLUG}_sheet.png"))
    print(f"SHEET {SLUG}_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    info = {b["spec"]["cid"]: b["info"] for b in built}
    out_tiles = []
    # baton sauteur : avatar debout sur les repose-pieds
    coll = bpy.data.collections.new("P_Pogo")
    sc.collection.children.link(coll)
    objs = composite(by, coll, "GearPogo")
    feet = Vector(info["GearPogo"]["markers"]["Feet"][0])
    for o in objs:
        o.matrix_world = Matrix.Translation(Vector((0, 0.35, 0)) * U) @ o.matrix_world
    ppl = V.person(coll, 0.0, 0.0)
    for o in ppl:
        o.matrix_world = Matrix.Translation(Vector((0, 0, feet.z)) * U) @ o.matrix_world
    out_tiles.append(G.shot(sc, Vector((-1.5, -1.0, 0)), Vector((1.5, 1.5, 6.2)), os.path.join(mdir, "colM4_porte_pogo.png"),
                            "GearPogo : debout sur Feet, mains au guidon", (1.2, 1.0, 0.45)))
    for o in objs + ppl:
        o.hide_render = True
    hand = Vector((1.5, 0.6, 2.4))
    for cid, lab, direction in (("GadgetCowbell", "GadgetCowbell : Grip dans la main droite", (1.2, 1.0, 0.45)),
                                ("GadgetCamera", "GadgetCamera : Grip dans la main droite", (1.2, 1.0, 0.45))):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        grip = Vector(info[cid]["markers"]["Grip"][0])
        for o in objs:
            o.matrix_world = Matrix.Translation((hand - grip) * U) @ o.matrix_world
        ppl = V.person(coll, 0.0, 0.0)
        out_tiles.append(G.shot(sc, Vector((-1.5, -1.0, 0)), Vector((2.8, 2.0, 5.4)),
                                os.path.join(mdir, f"colM4_porte_{cid.lower()}.png"), lab, direction))
        for o in objs + ppl:
            o.hide_render = True
    for cid, mn, mx, pp, lab, direction in (
            ("SpyglassBrass", (-1.6, -3.0, 0), (1.6, 2.0, 6.0), (0.0, -2.45), "SpyglassBrass : oculaire à hauteur d'yeux",
             (1.3, 0.6, 0.35)),
            ("RadioVintage", (-1.0, -1.0, 0), (3.4, 1.0, 5.2), (2.3, 0.0), "RadioVintage (avatar 5 studs)", (0.9, 1.3, 0.4)),
            ("PosterAdvert", (-1.6, -1.2, 0), (3.6, 1.4, 5.0), (2.6, 0.6), "PosterAdvert (avatar 5 studs)", (0.7, 1.3, 0.3)),
            ("RideBoardCarved", (-1.0, -2.8, 0), (3.2, 2.8, 5.2), (2.2, 0.0), "RideBoardCarved : planche + gravure",
             (1.1, 0.8, 0.9)),
            ("SnowmobFlames", (-2.2, -6.2, 0), (4.6, 6.2, 5.2), (3.6, 0.0), "SnowmobFlames : corps noir + flammes",
             (1.3, 0.9, 0.45)),
            ("PalOwlLantern", (-0.8, -0.6, 0), (2.4, 1.2, 5.2), (1.6, -0.2), "PalOwlLantern : chouette + lanterne au bec",
             (0.9, 1.3, 0.35)),
            ("TBarFresco", (-6.5, -7.5, 0), (7.5, 6.5, 9.0), (6.0, -7.5), "TBarFresco : gare aval + fresques",
             (1.25, -1.0, 0.45)),
            ("ChairWoodRetro", (-4.5, -2.5, 0), (4.5, 2.5, 9.0), (0.0, 4.0), "ChairWoodRetro (avatar 5 studs)",
             (0.9, 1.3, 0.4)),
            ("ChairRed", (-4.5, -2.5, 0), (4.5, 2.5, 9.0), (0.0, 4.0), "ChairRed (avatar 5 studs)", (0.9, 1.3, 0.4))):
        coll = bpy.data.collections.new(f"P_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid)
        ppl = V.person(coll, *pp)
        out_tiles.append(G.shot(sc, Vector(mn), Vector(mx), os.path.join(mdir, f"colM4_porte_{cid.lower()}.png"), lab,
                                direction))
        for o in objs + ppl:
            o.hide_render = True
    S.save_grid(out_tiles, 3, os.path.join(mdir, f"{SLUG}_porte.png"))
    print(f"SHEET {SLUG}_porte.png", flush=True)
    G.card_mode(sc)
    out = []
    for b in built:
        cid = b["spec"]["cid"]
        coll = bpy.data.collections.new(f"C_{cid}")
        sc.collection.children.link(coll)
        objs = composite(by, coll, cid, card=True)
        p = os.path.join(root, "assets", "icons", "collection", f"{cid}.png")
        G.card_shot(sc, objs, p, CARD_DIR[cid])
        print(f"CARD {os.path.relpath(p, root)} parts={len(objs)}", flush=True)
        out.append(f"assets/icons/collection/{cid}.png")
        for o in objs:
            o.hide_render = True
    sc.render.film_transparent = False
    return [f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"] + out


# =========================================================================================================
# Fiche
INTRO = ["Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M4 = les **Épiques qui sont des "
         "objets 3D sans modèle** (vérifiés dans `Config/Catalog` et l'audit v6), par ordre de visibilité en jeu. Mêmes "
         "règles que M1 à M3 : **aucun envoi Open Cloud, aucune insertion Studio**.",
         "",
         "Visibilité : le **coffre de bienvenue** (Marcel, vers 10 min) et le **1er cadeau du jour** sont des coffres de "
         "glace à plancher Épique (`Config/EarlyMoments`, DEC-130 §2) : les Épiques sont les premiers objets que tout "
         "joueur reçoit. Ordre retenu : objets **tenus** et vus par les autres (`GearPogo`, `GadgetCowbell`, "
         "`GadgetCamera`), objets **posés** dans la vallée (`SpyglassBrass` ; `RadioVintage`, hors coffres mais donnée à "
         "tous au palier 2 ; `PosterAdvert`), **habillages** (`RideBoardCarved`, `SnowmobFlames`), **compagnon** "
         "(`PalOwlLantern`), puis les **habillages de remontées** (`TBarFresco` : le téléski est la 1re remontée de tout "
         "joueur ; `ChairWoodRetro`, `ChairRed`).",
         "",
         "Épiques du catalogue (27) : déjà modélisés (`PalOwlSnowy`, `RideBoardPine`, `HatFur`, `PackGuide`, "
         "`PackSnowshoe`, `PackIceAxe`, `LauncherPine`, `IglooLantern`, `IglooForged`, `BigFirLantern`) ; sans maillage "
         "(effets, émotes, auras, impact : `SprayIce`, `SprayStars`, `EmoteCocoa`, `EmoteSnowman`, `AuraFlurry`, "
         "`AuraHearth`, `ImpactSnowman`) ; skis `SkisAuroraPaint` : **pas fait** (peinture, voir les limites). "
         "**12 faits ici.**",
         "",
         "**12 FBX** : 6 objets complets, 3 habillages (`RideBoardCarved` sur la planche, `SnowmobFlames` sur la "
         "motoneige, `TBarFresco` sur la gare aval du téléski : `PivotTo(base:GetPivot())`), 2 **sièges complets** du "
         "télésiège qui remplacent le siège du kit (`ChairWoodRetro`, `ChairRed` : mêmes repères `Grip` et `Seat_1..4`) "
         "et 1 accessoire de compagnon (`PalOwlLantern`, soudé à l'os `Head`).",
         "",
         "Budgets : ≤ 2 000 triangles par objet, ≤ 5 MeshParts, une matière par MeshPart, collisions séparées. Signature "
         "**Épique** (Art Bible §55.2) : **le fer forgé et une lueur chaude** : volutes noires (`Forged`) + lanterne ou "
         "ampoules ambre #FFB65C (`Light`, Neon) ; **aucun mouvement** (M = 0), aucune PointLight, aucun texte ni logo, "
         "aucune image nouvelle (bois clair, bois sombre et dessus du snowboard reprennent les textures déjà envoyées).",
         "",
         "**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 12 objets "
         "(habillages rendus sur leur base, la motoneige recolorée)."]


def sections(models):
    rows = ["| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | "
            "Prestige proposé (S/D/L/P/M/Son) |", "|---|---|---|---|---|---|---|---|"]
    for m in models:
        r = ROLE[m["name"]]
        x, y, z = m["rr"]["size_studio"]
        n = len([p for p in m["rr"]["parts"] if not p.endswith("_Anchor")])
        tri = m["rr"]["triangles"]
        rows.append(f"| `{m['name']}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | "
                    f"{tri} / {m['budget']} | {n}{' (+ `_Anchor`)' if n < len(m['rr']['parts']) else ''} | {r['prestige']} |")
    tot = sum(m["rr"]["triangles"] for m in models)
    sm = next(m for m in models if m["name"].endswith("SnowmobFlames"))
    bd = next(m for m in models if m["name"].endswith("RideBoardCarved"))
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} FBX. Affichés : motoneige 1 276 + habillage "
             f"{sm['rr']['triangles'] - 8} = **{1276 + sm['rr']['triangles'] - 8}** ; snowboard + gravure "
             f"{bd['rr']['triangles'] - 8} (habillage seul).",
             "", "Palier Épique (§55.2) : 8 à 10, D ≥ 3, lumière ou particules ≥ 2, M = 0. Notes proposées par l'Art "
             "(le son suppose les sons proposés : rien n'est codé)."]
    keys = ["Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :", "",
            "| Clé | Couleur | Matière | Usage |", "|---|---|---|---|"]
    for k, (hx, mt, *_r, use) in KEYS.items():
        keys.append(f"| `{k}` | #{hx} | {mt} | {use} |")
    keys += ["", "Clés de la palette reprises : `Light` (#FFB65C Neon), `WoodDark`, `WoodLight` (textures déjà envoyées), "
             "`Rubber`, `FabricCream`, `Red`, `Plaster` et `RockFar` (fresques) ; `WoodDark` du poste de radio, des poignées et du trépied ; `WoodLight` du siège rétro et de l'appareil photo."]
    paint_ = ["Quand l'habillage est porté, `SnowmobileService` recolore déjà le corps (`Config/Snowmobile.Skins."
              "SnowmobFlames` : aujourd'hui orange braise sur noir). Avec les flammes Neon orange, un corps orange ne "
              "laisse plus voir les flammes. **Proposition** de l'Art (fichier du **Lead**) :", "",
              "| Pièce de `MET_Vehicle_Snowmobile` | Couleur | Matière |", "|---|---|---|"]
    for k, (_, hx, mt) in FLAMES_PAINT.items():
        paint_.append(f"| `_{k}` | #{hx} | {mt} |")
    paint_ += ["", "Pose de l'habillage : `MET_Collection_SnowmobFlames:Clone()`, `PivotTo(motoneige:GetPivot())`, "
               "soudé, sans collision (même chemin que `SnowmobileAurora`, lot M2)."]
    use = ["Usages proposés (rien n'est codé) :", "", "| Objet | Pose et repères | Effet ou son proposé |", "|---|---|---|",
           "| `GearPogo` | debout sur `Feet`, mains `Grip_L`/`Grip_R` (pose « Pogo ») | poussière de neige à `Tip` à chaque "
           "rebond, « boing » de ressort |",
           "| `GadgetCowbell` | `Grip` main droite | tintement de clarine à `Bell` (appel 60 studs) |",
           "| `GadgetCamera` | `Grip` main droite, 2 mains | déclic, éclair blanc bref à `Flash` |",
           "| `SpyglassBrass` | posée ; `Eyepiece` à hauteur d'yeux | étoile de « Vigie » partant de `Star` |",
           "| `RadioVintage` | posée sur son guéridon | musique douce à `Sound` (20 studs) |",
           "| `PosterAdvert` | posée par le code devant la billetterie (`Front`) pendant 15 min | froissement de papier |",
           "| `RideBoardCarved` | soudée sur la planche | traînée de neige de la planche teintée ambre (P = 1) |",
           "| `SnowmobFlames` | soudée sur la motoneige | étincelles à `Spark_L`/`Spark_R` au démarrage en trombe |",
           "| `PalOwlLantern` | `Bail` sur `Carry` (os `Head`) | lueur de la capacité « éclaire la nuit » à `Lamp`, teintée ambre (P = 1) |",
           "| `TBarFresco` | soudée sur la gare aval | lanternes `Lamp_1`, `Lamp_2` allumées la nuit (Neon, budget de la vallée) |",
           "| `ChairWoodRetro`, `ChairRed` | à la place du siège (`Grip`, `Seat_1..4`) | grincement de bois au départ |"]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Clés et matières", keys),
            ("Recoloration de la motoneige à flammes (proposition)", paint_), ("Usages", use)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). "
          "Aucun envoi Open Cloud.",
          "**Non fait** : `SkisAuroraPaint` (skis peints aurore) est une peinture : nouvelle image (à envoyer) ou "
          "recoloration du code ; à trancher. Le mot « aurore » est la signature Divine (§55.2) : pour un Épique, "
          "proposition d'une peinture sans pièce `_Aurora` animée.",
          "**Sièges du télésiège** : modèles complets à poser **à la place** du siège du kit (le code choisit : seulement "
          "le siège où monte le joueur, ou toute la ligne ; toute la ligne = jusqu'à ~1 100 triangles par siège, contre "
          "920 à 1 640 pour le kit). Pas de garde-corps mobile : `ChairLift.BarOpenDeg` ne s'applique pas à ces sièges.",
          "**Cabine à fresque** : habillage de la gare aval **palier 1** (`_Look1`, seule gare d'Art du téléski "
          "aujourd'hui) ; si une gare `_Look2`/`_Look3` arrive, il faudra un habillage par apparence.",
          "**Habillages** (`RideBoardCarved`, `SnowmobFlames`) : visibles seulement quand le Lead les pose (même contrat "
          "que `SnowmobileAurora`). **Motoneige** : recoloration noire proposée (sinon les flammes orange se perdent sur "
          "le corps orange).",
          "**Chouette à la lanterne** : l'accessoire suit l'os `Head` seulement si le code le soude (`RigidConstraint` "
          "sur le point `Carry`) ; la lanterne de fer du cou de la chouette de base est masquée sur la carte et la "
          "planche (proposition : la masquer aussi en jeu).",
          "**Bâton sauteur** : il faut une pose « Pogo » (Lead) ; en attendant, `Grip` est tenu dans la main droite.",
          "**Affiche** : objet consommable ; sa pose devant la billetterie pendant l'effet est une proposition.",
          "**Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est "
          "envoyée.",
          "Sons, effets et capacités : seulement des **repères** et des propositions ; rien n'est codé."]


models = V.run_pipeline(root, "model_collection_lotM4.py", SLUG, "Collection v7, lot M4 (Épiques)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v7, lot M4", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COLM4_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)} info={INFO}", flush=True)
d = dict(title="Collection v7, lot M4 : 12 Épiques (objets 3D sans modèle)",
         script="model_collection_lotM4.py", blend=f"assets/blender/{CAT}/{SLUG}.blend", models=models,
         renders=([f"assets/models/{CAT}/{SLUG}_sheet.png", f"assets/models/{CAT}/{SLUG}_porte.png"]
                  + [f"assets/icons/collection/{s['cid']}.png" for s in SPECS]) if DO_RENDER else [],
         finish=f"finish_{SLUG}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lotM4-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
