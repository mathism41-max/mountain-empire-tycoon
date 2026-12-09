# model_collection_lot1.py : COLLECTION V6, LOT 1 : 12 objets Commun et Rare de categorie Decor et Facade
# (ECONOMIE_BOUTIQUE_V2 §17.4.1 et §17.4.2 ; ids de src/shared/Config/Catalog.luau ; emplacements MODELES_STATION annexe A).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Blender 5.3 headless, rien a la main, rien telecharge,
# aucune IA generative, aucune ressource exterieure.
# Usage : blender --background --factory-startup --python tools/blender/model_collection_lot1.py -- <racine> [--no-render]
# Produit : assets/blender/collection/collection_lot1.blend, assets/models/collection/<id>.fbx (+ _parts.json),
#   planches assets/models/collection/collection_lot1_sheet.png et collection_lot1_contexte.png,
#   tools/blender/finish_collection_lot1_studio.luau, docs/reports/import-collection-lot1-<date>.md
#
# Regles du lot (brief du Studio Director, 2026-12-09) :
#  - modele `MET_Collection_<Id>`, range dans ReplicatedStorage.MET_Assets.Collection ; une matiere par MeshPart, cle de la
#    palette met_kit (+ Brass, Fresco deja utilisees par les lots du catalogue) ; 2 a 5 MeshParts ; < 600 triangles vises,
#    2 000 au plus ;
#  - objet COMPLET qui remplace la base sans coffre de son emplacement (meme emprise au plus, pivot au sol au centre de
#    l'emprise, facade cote +Y Blender = -Z Roblox) ; sauf les 2 facades : habillages poses au pivot du batiment (boite
#    `_Anchor` du batiment, attribut OverlayOf) ;
#  - aspect de rarete (Art Bible §55) : Commun = matieres simples, rien qui brille ni ne bouge (L <= 1 : lumiere de la base
#    gardee) ; Rare = laine, cuir, toile et neige, sans lumiere, sans mouvement, sans particule.
#
# Les 12 objets :
#  Commun Decor  : PathLightLantern (PathLight), ParasolStripe (Parasol), SkiRackPainted (SmallDecor), LampCrown (Lamp),
#                  LightsGolden (Garland), FlagGold (Flag), ArchLantern (Arch)
#  Commun Facade : InnGoldSign (habillage de MET_Village_Inn_1), RestoChalet (habillage de MET_Village_Resto_1)
#  Rare Decor    : SnowmanSkier (Snowman), SnowmanFamily (Snowman), BigFirWool (BigFir)
import bpy, sys, os, math, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S
import tex_tools as T
import chalet_kit as C

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
M = 1 / U
CAT = "collection"
FRESCO_PNG = os.path.join(root, "assets", "textures", "catalog", "MET_Facade_RestoFresco.png")

KEYS = {
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton terne (reprise des lots A a K) : couronne du lampadaire, etoiles"),
    "Fresco": ("FFFFFF", "Plaster", 0.90, 0.0, False, "fresque peinte : ColorMap = MET_Facade_RestoFresco.png (UV dediees)"),
}
S.register_keys(KEYS)

# Emplacements (MODELES_STATION annexe A) : emprise L x P (studs, l'objet peut tourner de 90 degres), hauteur maximale
SLOTS = {"PathLight": (2, 2, 4), "Parasol": (4, 4, 10), "SmallDecor": (9, 5, 6), "Lamp": (3, 3, 13), "Flag": (7, 3, 23),
         "Arch": (32, 8, 22), "Snowman": (6, 6, 8), "BigFir": (14, 14, 30), "Garland": (20, None, 12), "Facade": None}


# =========================================================================================================
# Boites des batiments de base (FBX du depot, studs Blender) pour les habillages de facade
def fbx_box(rel):
    K.reset_scene()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    mn, mx = K.world_bbox(objs)
    mn, mx = mn / U, mx / U
    box = ((round(mn.x, 3), round(mn.y, 3), round(mn.z, 3)), (round(mx.x, 3), round(mx.y, 3), round(mx.z, 3)))
    print(f"BASE_BOX {rel} {box}", flush=True)
    return box


BASES = {"resto": "assets/models/village/resto_1.fbx", "inn": "assets/models/village/inn_1.fbx",
         "arch": "assets/models/landmarks/welcome_arch.fbx", "fir": "assets/models/vegetation/fir_l.fbx",
         "lamp": "assets/models/decor/lamp.fbx", "parasol": "assets/models/decor/parasol.fbx",
         "snowman": "assets/models/decor/snowman.fbx", "flag": "assets/models/decor/flag_pole.fbx",
         "rack": "assets/models/decor/ski_rack.fbx", "bollard": "assets/models/decor/bollard_light.fbx"}
BOX = {k: fbx_box(v) for k, v in BASES.items()}


def anchor_about(a, box):
    """Boite `_Anchor` symetrique autour du centre de la base en plan, de 0 au sommet de la base : meme pivot que la base."""
    (mnx, mny, _), (mxx, mxy, mxz) = box
    cx, cy = (mnx + mxx) / 2, (mny + mxy) / 2
    hx, hy = (mxx - mnx) / 2, (mxy - mny) / 2
    for b in a.bms.values():
        for v in b.verts:
            hx, hy = max(hx, abs(v.co.x - cx)), max(hy, abs(v.co.y - cy))
    V.anchor(a, (cx - hx, cy - hy, 0.0), (cx + hx, cy + hy, mxz))


def center_xy(a):
    """Objet complet sans `_Anchor` : decale tout pour que la boite soit centree en X et Y sur l'origine (pivot de
    FinishImport = centre de l'emprise au sol)."""
    lo = Vector((1e9, 1e9))
    hi = Vector((-1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            lo.x, lo.y = min(lo.x, v.co.x), min(lo.y, v.co.y)
            hi.x, hi.y = max(hi.x, v.co.x), max(hi.y, v.co.y)
    c = (lo + hi) / 2
    for b in a.bms.values():
        for v in b.verts:
            v.co.x -= c.x
            v.co.y -= c.y
    return Vector((c.x, c.y, 0.0))


def star_profile(r, inner=0.45, n=5):
    return [((r if i % 2 == 0 else r * inner) * math.cos(math.pi / 2 + i * math.pi / n),
             (r if i % 2 == 0 else r * inner) * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(2 * n)]


# =========================================================================================================
# 1. Borne-lanterne (PathLightLantern, Commun, PathLight 2 x 2 x 4) : petite lanterne de fer sur un piquet de bois
def b_pathlight_lantern(a):
    a.box("WoodLight", (0.42, 0.42, 2.52), (0, 0, 1.26), bevel=0.04, grain=(0, 0, 1))         # piquet
    a.box("WoodLight", (0.5, 0.5, 0.08), (0, 0, 2.52), bevel=0.02)                            # chapeau du piquet
    a.cone("WoodLight", 0.3, 0.35, (0, 0, -0.3), seg=4, twist=R(45), rot=(R(180), 0, 0), smooth=False)  # pointe (coupee au sol)
    s = 0.9
    z = 2.56
    V.lantern(a, (0, 0, z), s=s)                                                              # fer forge + vitre `Light`
    a.cone("Snow", 0.4 * s, 0.2, (0, 0, z + 0.92 * s + 0.12), seg=4, twist=R(45), smooth=False)  # neige sur le toit
    for sx in (-1, 1):                                                                        # 2 equerres de fer
        a.beam("Iron", (sx * 0.21, 0, 2.1), (sx * 0.21, 0, 2.52), 0.06, 0.06)
    V.drift(a, (0, 0, 0), (0.62, 0.55, 0.26), key="Snow", sub=1)                              # neige tassee au pied
    center_xy(a)
    cols = V.Cols()
    cols.add("Post", (-0.25, -0.25, 0.0), (0.25, 0.25, 2.56))
    return dict(cols=cols, markers={"Light": ((0, 0, z + 0.5 * s), None)}, groups_doc=[
        "Piquet de mélèze équarri (`WoodLight`), 2 équerres et **petite lanterne de fer forgé** (`Iron`, vitre `Light` = "
        "lumière de la borne de base gardée, aucune PointLight), neige sur le toit de la lanterne et au pied (`Snow`).",
        "Repère `Light` : centre de la vitre (le code peut y poser la lueur de nuit de la borne de base)."])


# =========================================================================================================
# 2. Parasol a rayures (ParasolStripe, Commun, Parasol 4 x 4 x 10) : toile rouge et creme a pans alternes
def b_parasol_stripe(a):
    r, h, n = 4.2, 7.3, 8     # toile de 7,8 studs : moins que la base (9,7) ; le pied tient dans 4 x 4
    V.parasol(a, 0, 0, 0, r=r, h=h, n=n, keys=("Fabric", "FabricCream"), snow=True)
    # baleines de bois sous la toile et coulisse du mat (lisibles de dessous)
    for i in range(n):
        ang = 2 * math.pi * (i + 0.5) / n
        p1 = (r * 0.95 * math.cos(ang), r * 0.95 * math.sin(ang), h - 0.48)
        a.beam("Timber", (0, 0, h + 0.55), p1, 0.07, 0.07)
        a.beam("Timber", (0, 0, h - 1.5), (r * 0.5 * math.cos(ang), r * 0.5 * math.sin(ang), h - 0.2), 0.05, 0.05)
    a.cyl("Timber", 0.2, 0.3, (0, 0, h - 1.6), seg=6)
    a.ico("Timber", 0.16, (0, 0, h + 1.02), sub=1)                                             # pomme du mat
    center_xy(a)
    cols = V.Cols()
    cols.add("Pole", (-0.5, -0.5, 0.0), (0.5, 0.5, 2.6))
    return dict(cols=cols, markers={}, groups_doc=[
        "Mât de bois (`Timber`, 8 baleines et coulisse lisibles de dessous), pied lesté de fer (`Iron`), **toile à 8 pans "
        "alternés rouge et crème** (`Fabric` #C8282E, `FabricCream` #EDE3CF, lambrequin), neige au sommet. Aucune lumière.",
        "Emprise au sol : le pied (1 × 1 stud) ; la toile (7,8 studs) déborde comme celle du parasol de base "
        "`MET_Decor_Parasol_A` (9,7 studs), qui dépasse lui-même les 4 × 4 de l'annexe A.",
        "Collision : le pied et le bas du mât seulement (on passe sous la toile)."])


# =========================================================================================================
# 3. Ratelier aux skis peints (SkiRackPainted, Commun, SmallDecor 9 x 5 x 6) : ratelier de bois et vieux skis peints
def b_skirack_painted(a):
    rail_z, rail_y = 4.4, -0.02
    for sx in (-1, 1):
        x = sx * 3.45
        a.box("WoodLight", (0.32, 0.32, 4.75), (x, rail_y, 2.375), bevel=0.03, grain=(0, 0, 1))  # montants
        a.box("WoodLight", (0.3, 2.9, 0.3), (x, 0.2, 0.15), bevel=0.03, grain=(0, 1, 0))         # pieds
        a.beam("WoodLight", (x, -1.1, 0.25), (x, rail_y - 0.1, 1.6), 0.2, 0.2)                    # jambes de force
        a.box("Snow", (0.42, 0.42, 0.14), (x, rail_y, 4.8), bevel=0.05, smooth=True)
    a.box("WoodLight", (7.3, 0.3, 0.3), (0, rail_y, rail_z), bevel=0.03, grain=(1, 0, 0))     # lisse haute
    a.box("Snow", (7.1, 0.34, 0.12), (0, rail_y, rail_z + 0.2), bevel=0.04, smooth=True)
    a.box("WoodLight", (7.3, 0.16, 0.42), (0, 1.58, 0.36), bevel=0.02, grain=(1, 0, 0))       # planche de pied (talons)
    # 4 paires de vieux skis peints adosses a la lisse, spatules recourbees vers l'avant (+Y)
    keys = ("Red", "PaintFir", "WoodLight", "Red")
    p0z, p1z, y0 = 0.0, 5.25, 1.3
    d = Vector((0, rail_y + 0.19 - y0, rail_z)).normalized()       # direction qui touche la lisse a sa hauteur
    L = p1z / d.z
    n = Vector((0, d.z, -d.y)).normalized()                       # normale du dessus des skis (vers +Y et le haut)
    for i, cx in enumerate((-2.45, -0.82, 0.82, 2.45)):
        for dx in (-0.21, 0.21):
            x = cx + dx
            p0 = Vector((x, y0, p0z))
            p1 = p0 + d * L
            a.beam(keys[i], tuple(p0), tuple(p1), 0.3, 0.08)
            tip = p1 + Vector((0, 0.32, 0.26))
            a.beam(keys[i], tuple(p1), tuple(tip), 0.28, 0.07)                                   # spatule
            q0, q1 = p0 + d * (0.4 * L) + n * 0.06, p0 + d * (0.48 * L) + n * 0.06
            a.beam("Iron", tuple(q0), tuple(q1), 0.34, 0.12)                                     # fixation a cable
            a.beam("Iron", tuple(p0 + d * (0.33 * L) + n * 0.05), tuple(p0 + d * (0.36 * L) + n * 0.05), 0.33, 0.06)
    center_xy(a)
    cols = V.Cols()
    cols.add("Rack", (-3.65, -1.3, 0.0), (3.65, 1.7, 4.9))
    return dict(cols=cols, markers={}, groups_doc=[
        "Râtelier de mélèze (`WoodLight` : 2 montants, pieds, jambes de force, lisse haute, planche de pied) et **4 paires de "
        "vieux skis de bois** adossées, spatules recourbées vers l'avant : peints en rouge (`Red`), en vert sapin "
        "(`PaintFir`, la peinture des objets d'Émile) et bois verni ; fixations à câble en fer (`Iron`). Neige sur la lisse.",
        "Une seule couleur vive (le rouge) en plus du bois et de la neige (Art Bible §20). Collision : une boîte."])


# =========================================================================================================
# 4. Lampadaire a couronne (LampCrown, Commun, Lamp 3 x 3 x 13) : lampadaire de fer, couronne de laiton terne
def b_lamp_crown(a):
    # lampadaire de base (assets_p1.lamp, metres -> studs), lanterne un peu plus grande
    a.cyl("Iron", 0.22 * M, 0.12 * M, (0, 0, 0), seg=12, r2=0.18 * M)
    a.cyl("Iron", 0.12 * M, 0.3 * M, (0, 0, 0.12 * M), seg=10, r2=0.07 * M)
    a.cyl("Iron", 0.055 * M, 2.5 * M, (0, 0, 0.42 * M), seg=10, r2=0.045 * M)
    a.cyl("Iron", 0.07 * M, 0.06 * M, (0, 0, 2.86 * M), seg=10)
    zl = 2.94 * M
    k = 1.15
    a.box("Iron", (0.22 * M * k, 0.22 * M * k, 0.04 * M), (0, 0, zl))
    a.box("Light", (0.2 * M * k, 0.2 * M * k, 0.3 * M * k), (0, 0, zl + 0.17 * M * k))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Iron", (0.03 * M, 0.03 * M, 0.3 * M * k), (sx * 0.1 * M * k, sy * 0.1 * M * k, zl + 0.17 * M * k))
    zr = zl + 0.32 * M * k
    a.cone("Iron", 0.21 * M * k, 0.16 * M, (0, 0, zr), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 0.15 * M * k, 0.1 * M, (0, 0, zr + 0.06 * M), seg=8)
    # couronne de laiton terne autour du toit de la lanterne : bandeau et 8 fleurons (sans etoile, sans or, sans eclat)
    a.cyl("Brass", 0.5, 0.14, (0, 0, zr - 0.06), seg=12)
    for i in range(8):
        ang = i * math.pi / 4
        a.cone("Brass", 0.07, 0.34, (0.47 * math.cos(ang), 0.47 * math.sin(ang), zr + 0.06), seg=4)
    a.cyl("Brass", 0.05, 0.4, (0, 0, zr + 0.16 * M - 0.05), seg=6)                            # epi
    a.ico("Brass", 0.15, (0, 0, zr + 0.16 * M + 0.4), sub=1)
    for z, r in ((0.13 * M, 0.66), (1.2 * M, 0.31)):                                          # bagues de laiton
        a.cyl("Brass", r, 0.14, (0, 0, z - 0.02), seg=12)
    center_xy(a)
    cols = V.Cols()
    cols.add("Post", (-0.45, -0.45, 0.0), (0.45, 0.45, 9.0))
    return dict(cols=cols, markers={"Light": ((0, 0, zl + 0.17 * M * k), None)}, groups_doc=[
        "Lampadaire de fer (`Iron`, même dessin que le lampadaire de base, lanterne agrandie de 15 %), **couronne de laiton "
        "terne** (`Brass` #B08D57, Metal) à 8 fleurons autour du toit, épi et pomme de laiton, 2 bagues au pied et au milieu. "
        "Vitre `Light` = lumière de la base gardée ; **aucun or, aucune étoile, aucun scintillement** (aspect Commun, "
        "ECONOMIE_BOUTIQUE_V2 §17.4.1). Repère `Light` : centre de la vitre."])


# =========================================================================================================
# 5. Guirlandes d'etoiles (LightsGolden, Commun, Garland) : module de 8 studs, memes accroches que LightsWarm
SPAN, HOOK_Z, SAG = 8.0, 2.6, 0.7


def b_lights_golden(a):
    n = 8
    pts = [Vector((-SPAN / 2 + SPAN * i / n, 0.0, HOOK_Z - SAG * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]
    for p, q in zip(pts, pts[1:]):
        a.beam("Iron", tuple(p), tuple(q), 0.05, 0.05)
    for i in range(1, n):
        p = pts[i]
        drop = 0.55 if i % 2 else 0.38
        a.beam("Iron", tuple(p), tuple(p - Vector((0, 0, drop - 0.3))), 0.025, 0.025)
        c = (p.x, p.y, p.z - drop)
        a.prism("Brass", star_profile(0.32 if i % 2 else 0.25), 0.06, c)                       # etoile de laiton terne
    for i in range(n):                                                                         # ampoules chaudes
        q = pts[i].lerp(pts[i + 1], 0.5)
        a.box("Light", (0.2, 0.2, 0.26), (q.x, q.y, q.z - 0.2), rot=(0, 0, R(45)))
    for s in (-1, 1):
        a.cyl("Iron", 0.12, 0.08, (s * SPAN / 2, 0.0, HOOK_Z - 0.04), seg=8)
    S.center_box(a)
    return dict(cols=V.Cols(), markers={"Hook_L": ((-SPAN / 2, 0, HOOK_Z), None), "Hook_R": ((SPAN / 2, 0, HOOK_Z), None)},
                groups_doc=[f"Module de {V.fr(SPAN)} studs entre `Hook_L` et `Hook_R`, **mêmes accroches et même boîte "
                            "`_Anchor`** que `LightsWarm` et `MET_Decor_Garland_Star` (posé bout à bout, autant de modules que "
                            "la portée l'exige, 20 studs au plus) : fil de fer, 7 **étoiles de laiton terne** (`Brass`), 8 "
                            "ampoules chaudes (`Light` #FFB65C). Aucune grande étoile, aucun or, aucun scintillement."])


# =========================================================================================================
# 6. Drapeau brode (FlagGold, Commun, Flag 7 x 3 x 23) : drapeau de toile rouge brode de creme, mat de bois
FX0, FX1, FZ0, FZ1 = 0.25, 5.85, 15.6, 20.4


def wave(x):
    t = max(0.0, (x - FX0) / (FX1 - FX0))
    return 0.32 * math.sin(2 * math.pi * (x - FX0) / 3.6) * t ** 0.7


def wavy_slab(a, key, x0, x1, z0, z1, nx, nz, t):
    """Toile ondulee fermee (epaisseur 2t) : y = wave(x) ; chute de 0,25 au bord libre."""
    b = a.bm(key)
    def zz(x, z):
        return z - 0.25 * ((x - FX0) / (FX1 - FX0)) ** 2 * (z - FZ0) / (FZ1 - FZ0) - 0.2 * ((x - FX0) / (FX1 - FX0)) ** 2
    grid = {}
    for side, sy in (("f", 1), ("b", -1)):
        for i in range(nx + 1):
            x = x0 + (x1 - x0) * i / nx
            for j in range(nz + 1):
                z = z0 + (z1 - z0) * j / nz
                grid[(side, i, j)] = b.verts.new((x, wave(x) + sy * t, zz(x, z)))
    for i in range(nx):
        for j in range(nz):
            b.faces.new((grid[("f", i, j)], grid[("f", i + 1, j)], grid[("f", i + 1, j + 1)], grid[("f", i, j + 1)]))
            b.faces.new((grid[("b", i, j)], grid[("b", i, j + 1)], grid[("b", i + 1, j + 1)], grid[("b", i + 1, j)]))
    for i in range(nx):
        for j in (0, nz):
            b.faces.new((grid[("f", i, j)], grid[("b", i, j)], grid[("b", i + 1, j)], grid[("f", i + 1, j)]))
    for j in range(nz):
        for i in (0, nx):
            b.faces.new((grid[("f", i, j)], grid[("f", i, j + 1)], grid[("b", i, j + 1)], grid[("b", i, j)]))
    return zz


def b_flag_gold(a):
    top = 21.0
    a.cyl("WoodLight", 0.2, top, (0, 0, 0), seg=8, r2=0.13)                                    # mat de melèze
    a.cyl("Iron", 0.32, 0.5, (0, 0, 0), seg=8)                                                 # sabot de fer
    a.cyl("Iron", 0.18, 0.12, (0, 0, top - 0.02), seg=8)
    a.ico("Iron", 0.28, (0, 0, top + 0.32), sub=1)                                             # pomme de fer
    for z in (FZ0 + 0.1, FZ1 - 0.1):                                                           # anneaux de la drisse
        a.cyl("Iron", 0.2, 0.08, (0, 0, z), seg=8)
    a.box("Iron", (0.1, 0.16, 0.5), (0, 0.18, 3.4))                                            # taquet
    zz = wavy_slab(a, "Fabric", FX0, FX1, FZ0, FZ1, 12, 4, 0.04)
    # broderie creme (les deux faces) : bordure du haut, du bas et du bord libre, edelweiss au centre
    for (x0, x1, z0, z1, nx) in ((FX0 + 0.05, FX1 - 0.05, FZ1 - 0.42, FZ1 - 0.2, 12), (FX0 + 0.05, FX1 - 0.05, FZ0 + 0.2, FZ0 + 0.42, 12),
                                 (FX1 - 0.42, FX1 - 0.2, FZ0 + 0.2, FZ1 - 0.2, 1)):
        wavy_slab(a, "FabricCream", x0, x1, z0, z1, nx, 1, 0.065)
    cx, cz0 = (FX0 + FX1) / 2, (FZ0 + FZ1) / 2
    cz = zz(cx, cz0)
    slope = math.atan2(wave(cx + 0.05) - wave(cx - 0.05), 0.1)
    a.prism("FabricCream", star_profile(0.95, inner=0.38, n=6), 0.34, (cx, wave(cx), cz), rot=(0, 0, slope))
    a.cyl("Fabric", 0.22, 0.2, (cx, wave(cx), cz), rot=(R(-90), 0, slope), seg=8, base=False)  # coeur rouge
    V.drift(a, (0, 0.1, 0), (1.15, 0.95, 0.42), key="Snow", sub=1)
    sh = center_xy(a)
    cols = V.Cols()
    cols.add("Mast", (-sh.x - 0.32, -sh.y - 0.32, 0.0), (-sh.x + 0.32, -sh.y + 0.32, top))
    return dict(cols=cols, markers={}, groups_doc=[
        "Mât de mélèze (`WoodLight`, 21 studs), sabot, anneaux, taquet et pomme de fer (`Iron`), **toile de laine rouge "
        "ondulée** (`Fabric`, fermée, lisible des deux côtés) **brodée de crème** (`FabricCream` : bordure haute, basse et du "
        "bord libre, edelweiss à 6 pétales et cœur rouge au centre), neige au pied. Aucun texte, aucun or.",
        "Objet complet : remplace le mât de base `MET_Decor_FlagPole_A` sur l'emplacement `Flag` (pas d'image à envoyer). "
        "Collision : le mât (Part simple)."])


# =========================================================================================================
# 7. Arche aux lanternes (ArchLantern, Commun, Arch 32 x 8 x 22) : arche de bois, lanternes eteintes le jour
APX = 12.6           # axe des poteaux
BZ0, BZ1 = 13.8, 15.2


def b_arch_lantern(a):
    for s in (-1, 1):
        x = s * APX
        a.box("Timber", (2.3, 2.3, 0.9), (x, 0, 0.45), bevel=0.08)                            # semelle
        a.box("Timber", (1.4, 1.4, BZ1 - 0.9), (x, 0, 0.9 + (BZ1 - 0.9) / 2), bevel=0.06, grain=(0, 0, 1))  # poteau
        a.beam("Timber", (x - s * 0.6, 0, 10.6), (x - s * 3.6, 0, BZ0 + 0.05), 0.5, 0.5)    # jambe de force
        a.box("Snow", (2.4, 2.4, 0.2), (x, 0, 0.98), bevel=0.06, smooth=True)
        # lanterne murale sur potence, face avant du poteau (vitre dans le groupe `Lanterns`)
        a.box("Iron", (0.6, 0.12, 1.6), (x, 0.76, 8.6))
        a.beam("Iron", (x, 0.7, 9.2), (x, 2.0, 9.2), 0.12, 0.12)
        V.lantern(a, (x, 2.0, 7.0), s=1.25, light_group="Lanterns")
        a.cone("Snow", 0.4 * 1.25, 0.2, (x, 2.0, 7.0 + 0.92 * 1.25 + 0.16), seg=4, twist=R(45), smooth=False)
    a.box("Timber", (28.6, 1.3, BZ1 - BZ0), (0, 0, (BZ0 + BZ1) / 2), bevel=0.06, grain=(1, 0, 0))  # poutre
    # 2 lanternes suspendues sous la poutre, pres des poteaux
    for s in (-1, 1):
        x = s * 9.8
        a.beam("Iron", (x, 0, BZ0), (x, 0, BZ0 - 0.6), 0.07, 0.07)
        V.lantern(a, (x, 0, BZ0 - 0.6 - 1.55 * 1.15), s=1.15, light_group="Lanterns")
    # panneau vierge (deux faces) pose sur la poutre, sous un petit toit a deux pans enneige
    a.group = "Sign"
    a.box("WoodLight", (12.0, 0.24, 2.4), (0, 0, BZ1 + 1.25), bevel=0.03, grain=(1, 0, 0))
    a.group = None
    for sx in (-1, 1):
        a.box("Timber", (0.3, 0.5, 2.9), (sx * 6.2, 0, BZ1 + 1.45))
    a.box("Timber", (12.7, 0.5, 0.25), (0, 0, BZ1 + 0.13))
    ridge, eave = BZ1 + 4.2, BZ1 + 2.85
    for sy in (-1, 1):
        a.beam("Timber", (0, 0, ridge), (0, sy * 1.7, eave), 30.6, 0.18)                    # pans du toit
        a.beam("Snow", (0, sy * 0.05, ridge + 0.17), (0, sy * 1.6, eave + 0.17), 30.0, 0.16)
    a.box("Timber", (0.4, 0.4, 1.2), (-14.4, 0, eave - 0.45))
    a.box("Timber", (0.4, 0.4, 1.2), (14.4, 0, eave - 0.45))
    for sx in (-1, 1):                                                                         # liens poteaux-toit
        a.box("Timber", (0.6, 0.6, eave - BZ1 + 0.1), (sx * APX, 0, BZ1 + (eave - BZ1) / 2))
    for s in (-1, 1):
        V.drift(a, (s * (APX + 0.9), 1.4, 0), (1.5, 1.0, 0.75), key="Snow", sub=1)
        V.drift(a, (s * (APX - 0.7), -1.5, 0), (1.3, 0.9, 0.6), key="Snow", sub=1)
    center_xy(a)
    cols = V.Cols()
    for s, nm in ((-1, "PostL"), (1, "PostR")):
        cols.add(nm, (s * APX - 1.15, -1.15, 0.0), (s * APX + 1.15, 1.15, BZ1))
    cols.add("Beam", (-14.3, -0.65, BZ0), (14.3, 0.65, BZ1))
    markers = {"Sign": ((0, 0.13, BZ1 + 1.25), (0, 1, 0)), "SignBack": ((0, -0.13, BZ1 + 1.25), (0, -1, 0))}
    return dict(cols=cols, markers=markers, groups_doc=[
        "**Remplace** l'arche de base `MET_Landmark_WelcomeArch_A` sur l'emplacement `Arch` (et le portique des pistes du "
        "haut) : 2 poteaux équarris sur semelles (`Timber`), jambes de force, poutre, **petit toit à deux pans enneigé** au "
        "faîte, panneau vierge à deux faces posé sur la poutre (`Sign_WoodLight`, texte du jeu en SurfaceGui, DEC-050 ; "
        "repères `Sign`, `SignBack`).",
        "**4 lanternes de fer** (2 sur potence contre les poteaux, 2 suspendues sous la poutre) ; vitres dans le groupe "
        "`Lanterns` (`Lanterns_Light`) : **éteintes le jour**, allumées la nuit par le code (comme les autres `Light`). "
        "Aucun or, aucune étoile, aucun scintillement.",
        "Passage libre : 22,9 studs de large au sol, 11,4 de haut sous les 2 lanternes suspendues (13,8 sous la poutre). Collisions : 2 poteaux et la poutre."])


# =========================================================================================================
# 8. Auberge a l'enseigne (InnGoldSign, Commun, Facade) : habillage de MET_Village_Inn_1, enseigne de fer FIXE
IYF = 6.0


def b_inn_sign(a):
    x, yw, z_arm, L = -20.8, IYF + 0.12, 9.2, 3.8
    a.box("Iron", (0.5, 0.12, 2.6), (x, yw + 0.06, z_arm - 1.0))                               # platine murale
    a.beam("Iron", (x, yw, z_arm), (x, yw + L, z_arm), 0.14, 0.14)                            # potence
    a.beam("Iron", (x, yw, z_arm - 2.1), (x, yw + L * 0.62, z_arm - 0.07), 0.1, 0.1)          # contre-fiche (rigide)
    S.spiral_yz(a, "Iron", (yw + L * 0.25, z_arm - 0.62), 0.05, 0.34, R(200), 0.85, w=0.07, seg=7, x=x)
    a.ico("Iron", 0.15, (x, yw + L + 0.1, z_arm), sub=1)
    a.beam("Snow", (x, yw + 0.1, z_arm + 0.12), (x, yw + L - 0.05, z_arm + 0.12), 0.2, 0.1)
    bc = Vector((x, yw + L * 0.62, z_arm - 1.45))
    bw, bh = 2.2, 1.6
    for yy in (bc.y - bw * 0.4, bc.y + bw * 0.4):                                              # 2 tiges rigides (pas de chaine)
        a.beam("Iron", (x, yy, z_arm - 0.07), (x, yy, bc.z + bh / 2), 0.07, 0.07)
    a.group = "Sign"
    a.box("WoodLight", (0.14, bw, bh), tuple(bc), bevel=0.02, grain=(0, 1, 0))                 # panneau vierge
    a.group = None
    for sy in (-1, 1):                                                                          # cadre de fer plat
        a.box("Iron", (0.2, 0.08, bh + 0.12), (x, bc.y + sy * (bw / 2 + 0.04), bc.z))
    a.box("Iron", (0.2, bw + 0.16, 0.08), (x, bc.y, bc.z - bh / 2 - 0.04))
    a.box("Snow", (0.26, bw + 0.1, 0.12), (x, bc.y, bc.z + bh / 2 + 0.06), bevel=0.04, smooth=True)
    anchor_about(a, BOX["inn"])
    markers = {"Sign": (tuple(bc + Vector((0.08, 0, 0))), (1, 0, 0)), "SignBack": (tuple(bc - Vector((0.08, 0, 0))), (-1, 0, 0))}
    return dict(cols=V.Cols(), markers=markers, attrs={"OverlayOf": '"MET_Village_Inn_1"'}, groups_doc=[
        "Habillage de `MET_Village_Inn_1` (même pivot : boîte `_Anchor` centrée sur l'auberge, même hauteur) : **enseigne de "
        "fer fixe** au coin avant gauche, à l'étage : platine, potence, contre-fiche, une volute, panneau vierge "
        "`Sign_WoodLight` tenu par 2 tiges rigides (il ne se balance pas : aspect Commun), cadre de fer plat, neige sur la "
        "potence et le panneau.",
        "Le panneau est lu le long de la rue (repères `Sign` vers +X et `SignBack` vers −X Roblox, texte en SurfaceGui). "
        "Aucune collision (au-dessus de 6,9 studs), aucun or, aucune lumière ajoutée."])


# =========================================================================================================
# 9. Restaurant a la fresque (RestoChalet, Commun, Facade) : habillage de MET_Village_Resto_1, fresque alpine sans or
RBX, RYF, REAVE, RPITCH = 12.0, 2.0, 14.0, 38.0
WIN = (-1.6, 1.6, 14.95, 18.45)
FR_X, FR_Z0, FR_Z1 = 10.6, 14.1, 22.53


def r_roof(x):
    return REAVE + math.tan(R(RPITCH)) * (RBX - abs(x))


def fresco_top(x):
    return r_roof(x) - 0.85


def b_resto_fresco(a):
    y = RYF + 0.05
    a.group = "Roof"
    pieces = [[(-FR_X, FR_Z0), (WIN[0], FR_Z0), (WIN[0], fresco_top(WIN[0])), (-FR_X, fresco_top(-FR_X))],
              [(WIN[1], FR_Z0), (FR_X, FR_Z0), (FR_X, fresco_top(FR_X)), (WIN[1], fresco_top(WIN[1]))],
              [(WIN[0], FR_Z0), (WIN[1], FR_Z0), (WIN[1], WIN[2]), (WIN[0], WIN[2])],
              [(WIN[0], WIN[3]), (WIN[1], WIN[3]), (WIN[1], fresco_top(WIN[1])), (0.0, fresco_top(0.0)),
               (WIN[0], fresco_top(WIN[0]))]]
    for poly in pieces:
        S.quad(a, "Fresco", [(px, y, pz) for px, pz in poly], (0, 1, 0))
    a.box("WoodLight", (2 * FR_X + 0.4, 0.2, 0.24), (0, RYF + 0.1, FR_Z0 - 0.03), grain=(1, 0, 0))  # moulure de bois
    yr = RYF + 1.2 - 0.15
    zr = r_roof(0) + 0.5
    a.cyl("WoodLight", 0.14, 1.2, (0, yr, zr), seg=6)                                             # epi de bois tourne
    a.ico("WoodLight", 0.24, (0, yr, zr + 1.3), sub=1)
    a.group = None
    # cadre de bois sculpte et fronton autour de l'enseigne existante (6,8 x 1,35, centre (0 ; 2,34 ; 8,9))
    sy, sz = RYF + 0.36, 8.9
    for zz in (sz - 0.96, sz + 0.96):
        a.box("Timber", (7.6, 0.34, 0.24), (0, sy, zz), bevel=0.03)
    for xx in (-3.69, 3.69):
        a.box("Timber", (0.24, 0.34, 2.16), (xx, sy, sz), bevel=0.03)
    crest = [(-2.3, 0.0), (2.3, 0.0), (1.9, 0.35), (1.1, 0.62), (0.0, 0.8), (-1.1, 0.62), (-1.9, 0.35)]
    a.prism("Timber", crest, 0.2, (0, sy + 0.04, sz + 1.08))
    anchor_about(a, BOX["resto"])
    return dict(cols=V.Cols(), markers={}, attrs={"OverlayOf": '"MET_Village_Resto_1"'}, groups_doc=[
        "Habillage de `MET_Village_Resto_1` (même pivot : boîte `_Anchor` centrée sur le restaurant, même hauteur). Groupe "
        "`Roof` (caché avec le toit de la base quand le module d'étage est posé, DEC-087) : **fresque alpine peinte** du "
        "pignon (`Roof_Fresco`, 4 panneaux autour de la fenêtre, UV dédiées sur 21,2 × 8,43 studs, image "
        "`MET_Facade_RestoFresco.png` : soleil, sommets, sapins, guirlande de fleurs, **peinte, sans or**), moulure et épi de "
        "bois tourné (`Roof_WoodLight`).",
        "Rez : **cadre de bois sculpté et fronton** autour de l'enseigne existante (`Timber` ; texte toujours en SurfaceGui). "
        "Aucune lumière ajoutée, aucun or, aucune collision."])


# =========================================================================================================
# Bonshommes de neige (Rare : laine, neige ; aucune lumiere)
def snowman(a, x, y, rb, rm, rh, yaw=0.0, seg=10, rings=7, scarf="Fabric", hat=None, coal_mouth=True, buttons=3, z0=0.0):
    """Bonhomme de 3 boules (rayons rb, rm, rh), regard vers yaw (0 = +Y), pose a la hauteur z0 (la boule du bas est
    aplatie et coupee au sol). Renvoie dict des points (studs)."""
    f = Vector((-math.sin(yaw), math.cos(yaw), 0))      # avant
    sd = Vector((math.cos(yaw), math.sin(yaw), 0))      # cote droit
    zb = z0 + rb * 0.86
    zm = zb + rb * 0.78 + rm * 0.82
    zh = zm + rm * 0.78 + rh * 0.9
    base = Vector((x, y, 0))
    a.uvsphere("Snow", rb, tuple(base + Vector((0, 0, zb))), scale=(1, 1, 0.9), seg=seg, rings=rings)
    a.uvsphere("Snow", rm, tuple(base + Vector((0, 0, zm))), seg=seg, rings=rings)
    a.uvsphere("Snow", rh, tuple(base + Vector((0, 0, zh))), seg=max(8, seg - 2), rings=max(5, rings - 1))
    hc = base + Vector((0, 0, zh))
    # yeux et nez
    for s in (-1, 1):
        p = hc + f * (rh * 0.86) + sd * (s * rh * 0.36) + Vector((0, 0, rh * 0.25))
        a.box("Iron", (rh * 0.16, rh * 0.16, rh * 0.16), tuple(p), rot=(0, 0, yaw))
    a.cone("Orange", rh * 0.16, rh * 0.95, tuple(hc + f * (rh * 0.88)), rot=(R(-90), 0, yaw), seg=5)
    if coal_mouth:
        for k in ((-2, -1, 0, 1, 2) if coal_mouth == "full" else (-1, 0, 1)):
            p = hc + f * (rh * 0.88) + sd * (k * rh * 0.17) + Vector((0, 0, -rh * 0.34 + abs(k) * rh * 0.06))
            a.box("Iron", (rh * 0.1, rh * 0.1, rh * 0.1), tuple(p), rot=(0, 0, yaw))
    mc = base + Vector((0, 0, zm))
    for k in range(buttons):
        z = rm * (0.45 - 0.42 * k)
        rr = math.sqrt(max(rm * rm - z * z, 0.0)) * 0.99
        a.box("Iron", (rm * 0.15, rm * 0.15, rm * 0.15), tuple(mc + f * rr + Vector((0, 0, z))), rot=(0, 0, yaw))
    # echarpe de laine au cou + pan qui pend
    nz = zm + rm * 0.76
    a.cyl(scarf, rh * 0.86, rh * 0.36, (x, y, nz - rh * 0.1), seg=seg, rot=(0, 0, yaw), caps=False)
    p0 = Vector((x, y, nz)) + f * (rh * 0.62) + sd * (rh * 0.35)
    a.beam(scarf, tuple(p0), tuple(p0 + f * (rh * 0.25) + Vector((0, 0, -rm * 0.95))), rh * 0.38, rh * 0.1)
    if hat == "beanie":
        a.cyl(scarf, rh * 0.82, rh * 0.62, tuple(hc + Vector((0, 0, rh * 0.42))), r2=rh * 0.38, seg=seg)
        a.cyl(scarf, rh * 0.88, rh * 0.24, tuple(hc + Vector((0, 0, rh * 0.36))), seg=seg, caps=False)  # revers
        a.uvsphere(scarf, rh * 0.3, tuple(hc + Vector((0, 0, rh * 1.15))), seg=7, rings=5)       # pompon
    return dict(head=hc, mid=mc, zm=zm, zh=zh, f=f, sd=sd)


# 10. Bonhomme skieur (SnowmanSkier, Rare, Snowman 6 x 6 x 8)
def b_snowman_skier(a):
    ski_t = 0.12
    for s in (-1, 1):
        x = s * 0.62
        a.box("WoodLight", (0.4, 4.6, ski_t), (x, -0.35, ski_t / 2), grain=(0, 1, 0))           # skis de frene
        a.beam("WoodLight", (x, 1.95, ski_t / 2), (x, 2.55, 0.48), 0.38, ski_t)                 # spatule
        a.box("Iron", (0.46, 0.5, 0.14), (x, -0.25, ski_t + 0.07))                              # fixation a cable
    rb, rm, rh = 1.45, 1.06, 0.76
    d = snowman(a, 0, -0.3, rb, rm, rh, seg=10, rings=7, scarf="Fabric", hat="beanie", z0=ski_t + 0.04, coal_mouth="full")
    # bras en branches et batons de bois a rondelle de fer
    for s in (-1, 1):
        sh = Vector((s * rm * 0.85, -0.3, d["zm"] + rm * 0.3))
        hand = Vector((s * 2.05, 0.15, d["zm"] - 0.15))
        S.rod(a, "WoodLight", tuple(sh), tuple(hand), 0.07, seg=5)
        S.rod(a, "WoodLight", tuple(hand + Vector((0, -0.05, 0.25))), (s * 2.35, 0.75, 0.0), 0.06, seg=5)
        a.cyl("Iron", 0.24, 0.04, (s * 2.32, 0.7, 0.32), seg=8)
        S.rod(a, "WoodLight", tuple(sh + (hand - sh) * 0.55), tuple(sh + (hand - sh) * 0.55 + Vector((0, 0.1, 0.42))), 0.04, seg=4)
    sh = center_xy(a)
    cols = V.Cols()
    cols.add("Body", (-1.3 - sh.x, -1.6 - sh.y, 0.0), (1.3 - sh.x, 1.0 - sh.y, 4.6))
    return dict(cols=cols, markers={}, groups_doc=[
        "Bonhomme de 3 boules de neige (`Snow`) **sur une paire de skis de frêne** à spatules recourbées et fixations à câble "
        "(`WoodLight`, `Iron`), bras en branches qui tiennent 2 bâtons de bois à rondelle de fer ; **bonnet à pompon et "
        "écharpe de laine rouge** (`Fabric`), nez-carotte (`Orange`), yeux, bouche et boutons de charbon (`Iron`).",
        "Aspect Rare (Art Bible §55) : accessoire de laine et skis (S 2, D 2), aucune lumière, aucun mouvement. Regard vers −Z "
        "Roblox. Collision : une boîte (le corps)."])


# 11. Famille de bonshommes (SnowmanFamily, Rare, Snowman 6 x 6 x 8)
def b_snowman_family(a):
    fam = [(-1.6, -0.95, 1.24, 0.93, 0.69, R(12), 10, 6, "Fabric", "beanie", True, 3),        # pere
           (1.62, -0.85, 1.1, 0.83, 0.62, R(-12), 10, 6, "FabricCream", None, True, 3),      # mere
           (0.05, 1.68, 0.78, 0.58, 0.45, 0.0, 8, 6, "Fabric", "beanie", False, 2)]          # enfant
    ds = []
    for (x, y, rb, rm, rh, yaw, seg, rings, sc, hat, mouth, bt) in fam:
        ds.append(snowman(a, x, y, rb, rm, rh, yaw=yaw, seg=seg, rings=rings, scarf=sc, hat=hat, coal_mouth=mouth, buttons=bt))
    # bandeau de laine creme et petit noeud rouge sur la tete de la mere
    mh, rh = ds[1]["head"], fam[1][4]
    a.cyl("FabricCream", rh * 0.9, 0.18, tuple(mh + Vector((0, 0, rh * 0.58))), seg=10)
    a.prism("Fabric", [(-0.32, -0.12), (-0.32, 0.12), (0, 0.03), (0.32, 0.12), (0.32, -0.12), (0, -0.03)], 0.1,
            tuple(mh + ds[1]["f"] * (rh * 0.55) + Vector((0.15, 0, rh * 0.72))), rot=(0, 0, R(-12)))
    sh = center_xy(a)
    cols = V.Cols()
    for nm, (x, y, rb, *_r) in zip(("Father", "Mother", "Child"), fam):
        h = ds[["Father", "Mother", "Child"].index(nm)]["zm"]
        cols.add(nm, (x - rb * 0.85 - sh.x, y - rb * 0.85 - sh.y, 0.0), (x + rb * 0.85 - sh.x, y + rb * 0.85 - sh.y, h))
    return dict(cols=cols, markers={}, groups_doc=[
        "Trois bonshommes de neige (`Snow`) tournés vers −Z Roblox : **le père** au bonnet à pompon et à l'écharpe de laine "
        "rouge (`Fabric`), **la mère** à l'écharpe et au bandeau de laine crème (`FabricCream`) et au petit nœud rouge, "
        "**l'enfant** devant, bonnet et écharpe rouges ; nez-carottes (`Orange`), charbon (`Iron`).",
        "Aspect Rare (Art Bible §55) : laine et neige, aucune lumière, aucun mouvement. Collisions : 3 boîtes."])


# 12. Grand sapin aux noeuds de laine (BigFirWool, Rare, BigFir 14 x 14 x 30)
def fir_studs(a, h, tiers, seed, rmul):
    rnd = random.Random(seed)
    trunk_h = h * 0.16
    a.cyl("Bark", h * 0.035, trunk_h + h * 0.2, (0, 0, 0), seg=8, r2=h * 0.02)
    span = h - trunk_h
    step = span / (tiers + 0.6)
    env = []
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        r = h * rmul * (1 - 0.72 * t) * rnd.uniform(0.93, 1.05)
        th = step * 1.9 if i < tiers - 1 else span - i * step
        zb = trunk_h + i * step
        tw = rnd.uniform(0, math.pi)
        a.cone("Fir", r, th, (0, 0, zb), seg=12, star=0.22, twist=tw)
        if i < tiers - 1:
            z_a, z_b = th * 0.18, min(th * 0.9, step + 0.08)
            ra, rb = r * (1 - z_a / th), r * (1 - z_b / th)
            a.cone("Snow", ra, z_b - z_a, (0, 0, zb + z_a + 0.16), seg=12, star=0.22, twist=tw, rtop=rb)
        else:
            a.cone("Snow", r * 0.42, th * 0.42 + 0.18, (0, 0, zb + th * 0.58 + 0.06), seg=12, star=0.22, twist=tw)
        env.append((r, th, zb))
    return env


def bow(a, c, yaw, tilt, s=1.0):
    """Noeud de laine : deux boucles (trapezes convexes qui se rejoignent au noeud) et 2 pans, face vers l'exterieur."""
    rot = (tilt, 0, yaw)
    for sx in (-1, 1):
        loop = [(0.0, -0.1), (sx * 0.62, -0.34), (sx * 0.62, 0.34), (0.0, 0.1)]
        a.prism("Fabric", [(x * s, z * s) for x, z in (loop if sx > 0 else list(reversed(loop)))], 0.16 * s, c, rot=rot)
    tails = [(-0.12, 0.0), (0.12, 0.0), (0.4, -0.88), (-0.4, -0.88)]
    a.prism("Fabric", [(x * s, z * s) for x, z in tails], 0.09 * s, c, rot=rot)


def b_bigfir_wool(a):
    h = 27.4
    env = fir_studs(a, h, 7, 41, 0.262)

    def r_at(z):
        r = 0.0
        for rr, th, zb in env:
            if zb <= z <= zb + th:
                r = max(r, rr * (1 - (z - zb) / th))
        return r
    n = 0
    for i, (rr, th, zb) in enumerate(env[:6]):
        k = 3 if i < 3 else 2
        for j in range(k):
            yaw = 0.5 + i * 0.95 + j * 2 * math.pi / k
            z = zb + 0.16 * th
            r = r_at(z) * 0.93 + 0.12
            slope = math.atan2(rr, th)
            c = (r * math.cos(yaw), r * math.sin(yaw), z)
            bow(a, c, yaw - math.pi / 2, -slope * 0.5, s=1.0 - 0.07 * i)
            n += 1
    # grand noeud de laine au sommet (a la place d'une etoile : Rare = aucune lumiere)
    bow(a, (0, 0.12, h + 0.25), 0.0, 0.0, s=1.25)
    n += 1
    cols = V.Cols()
    cols.add("Trunk", (-1.0, -1.0, 0.0), (1.0, 1.0, 6.0))
    return dict(cols=cols, markers={}, groups_doc=[
        f"Grand sapin enneigé à 7 couronnes dentelées (`Fir`, `Snow`, tronc `Bark`), décoré de **{n} nœuds de laine rouge** "
        "(`Fabric` : deux boucles, nœud et deux pans) au bord des étages et d'un grand nœud au sommet, à la place d'une "
        "étoile.",
        "Aspect Rare (Art Bible §55) : accessoire textile, aucune lumière, aucun mouvement (les ampoules et l'étoile restent "
        "aux sapins Épique et Légendaire). Collision : le tronc."])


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
    SPECS.append(dict(name=name, builder=wrapped, folder="Collection", budget=budget, file=cid.lower(), short=name))
    ROLE[name] = dict(cid=cid, rarity=rarity, cat=cat, slot=slot, role=role, prestige=prestige)


add("PathLightLantern", b_pathlight_lantern, 600, "Common", "Decor", "PathLight", "borne-lanterne (à modéliser)", "1/1/1/0/0/0 = 3")
add("ParasolStripe", b_parasol_stripe, 600, "Common", "Decor", "Parasol", "parasol à rayures (à modéliser)", "1/1/0/0/0/0 = 2")
add("SkiRackPainted", b_skirack_painted, 900, "Common", "Decor", "SmallDecor", "râtelier aux skis peints (à modéliser)", "1/2/0/0/0/0 = 3")
add("LampCrown", b_lamp_crown, 600, "Common", "Decor", "Lamp", "lampadaire à couronne (à adapter du Légendaire v5)", "1/1/1/0/0/0 = 3")
add("LightsGolden", b_lights_golden, 600, "Common", "Decor", "Garland", "guirlandes d'étoiles (à adapter du Légendaire v5)", "1/1/1/0/0/0 = 3")
add("FlagGold", b_flag_gold, 900, "Common", "Decor", "Flag", "drapeau brodé (à adapter du Légendaire v5)", "0/2/0/0/0/0 = 2")
add("ArchLantern", b_arch_lantern, 2000, "Common", "Decor", "Arch", "arche aux lanternes (à adapter du Légendaire v5)", "1/1/1/0/0/0 = 3")
add("InnGoldSign", b_inn_sign, 600, "Common", "Facade", "Facade", "auberge à l'enseigne (à adapter du Légendaire v5)", "1/1/0/0/0/0 = 2")
add("RestoChalet", b_resto_fresco, 600, "Common", "Facade", "Facade", "restaurant à la fresque (à adapter du Légendaire v5)", "1/2/0/0/0/0 = 3")
add("SnowmanSkier", b_snowman_skier, 1200, "Rare", "Decor", "Snowman", "bonhomme skieur (à modéliser)", "2/2/0/0/0/0 = 4")
add("SnowmanFamily", b_snowman_family, 1500, "Rare", "Decor", "Snowman", "famille de bonshommes (à modéliser)", "2/2/0/0/0/0 = 4")
add("BigFirWool", b_bigfir_wool, 1600, "Rare", "Decor", "BigFir", "grand sapin aux nœuds de laine (à modéliser)", "2/2/0/0/0/0 = 4")


def uv_hook(objs):
    for ob in objs:
        if T.key_of(ob) == "Fresco":
            T.uv_planar(ob, ax=(0, 2), bounds=([-FR_X * U, 0, FR_Z0 * U], [FR_X * U, 0, FR_Z1 * U]))


T.add_uv_hook(uv_hook)


def fit(size, slot):
    """Contrôle de l'emprise : (texte, ok)."""
    lim = SLOTS.get(slot)
    x, y, z = size
    if lim is None:
        return "habillage (emprise du bâtiment)", True
    if slot == "Parasol":   # emprise AU SOL = le pied ; la toile deborde comme celle de la base (9,71)
        ok = x <= 9.72 and z <= 9.72 and y <= 10 + 1e-6
        return ("pied ≤ 4 × 4, toile ≤ celle de la base (9,71), hauteur ≤ 10", ok)
    L, P, H = lim
    if P is None:
        ok = x <= L + 1e-6 and y <= H + 1e-6
        return (f"module ≤ {L} de long, ≤ {H} de haut", ok)
    ok = ((x <= L + 1e-6 and z <= P + 1e-6) or (x <= P + 1e-6 and z <= L + 1e-6)) and y <= H + 1e-6
    return (f"{L} × {P} × {H}", ok)


# =========================================================================================================
def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if T.key_of(o) == "Fresco":
                o.data.materials[0] = T.image_mat("M_fresco", FRESCO_PNG, rough=0.9)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "col1_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "collection_lot1_sheet.png"))
    print(f"SHEET collection_lot1_sheet.png {W_}x{H_}", flush=True)
    for o in ref:
        o.hide_render = True
    by = {b["spec"]["name"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    tiles = []

    def show(objs, on=True):
        for o in objs:
            o.hide_render = (not on) or o.name.split(".")[0].endswith("_Anchor")

    def ctx(base_key, name, mn, mx, label, direction, person_at, hide_base=False, offset=None):
        base = [] if hide_base else S.import_fbx_piece(root, BASES[base_key], prev)
        if offset:
            for o in base:
                o.location.x += offset * U
        show(by[name])
        ppl = V.person(prev, *person_at)
        tiles.append(C.shot(sc, mn, mx, os.path.join(mdir, f"col1_ctx_{base_key}.png"), label=label, res=(700, 560),
                            samples=32, direction=direction, lens=40))
        for o in base + ppl:
            o.hide_render = True
        show(by[name], False)

    ctx("inn", "MET_Collection_InnGoldSign", (-28, -12, 0), (-6, 14, 16), "InnGoldSign (Commun) sur l'auberge Inn_1",
        (0.55, 1.0, 0.3), (-16, 9))
    ctx("resto", "MET_Collection_RestoChalet", (-20, -16, 0), (20, 16, 27), "RestoChalet (Commun) sur le restaurant Resto_1",
        (0.5, 1.0, 0.35), (4, 6))
    ctx("arch", "MET_Collection_ArchLantern", (-52, -4, 0), (17, 4, 23),
        "ArchLantern (Commun, à gauche) · arche de base (à droite)", (0.3, 1.0, 0.22), (2.0, 4.0), offset=-36)
    # rangee des petits objets a cote de leur base sans coffre (meme echelle), avatar de 5 studs
    pairs = [("bollard", "MET_Collection_PathLightLantern"), ("lamp", "MET_Collection_LampCrown"),
             ("parasol", "MET_Collection_ParasolStripe"), ("snowman", "MET_Collection_SnowmanSkier"),
             ("rack", "MET_Collection_SkiRackPainted"), ("flag", "MET_Collection_FlagGold")]
    x = 0.0
    junk = []
    for bk, name in pairs:
        base = S.import_fbx_piece(root, BASES[bk], prev)
        bmn, bmx = V.bbox_studs([o for o in base if not o.name.split(".")[0].endswith("_Anchor")])
        w_base = bmx.x - bmn.x
        for o in base:
            o.location.x += (x - bmn.x) * U
            o.location.y -= 3.5 * U
        omn, omx = V.bbox_studs([o for o in by[name] if not o.name.endswith("_Anchor")])
        cp = S.place_copy(by[name], prev, (x - omn.x, 3.5, 0), 0.0)
        x += max(w_base, omx.x - omn.x) + 4.0
        junk += base + cp
    ppl = V.person(prev, x + 0.5, 0.0)
    tiles.append(C.shot(sc, (-1, -6, 0), (x + 2, 6, 22), os.path.join(mdir, "col1_ctx_row.png"), res=(700, 560), samples=32,
                        direction=(0.15, 1.0, 0.28), lens=40,
                        label="Base sans coffre (derrière) · objet de collection (devant)"))
    for o in junk + ppl:
        o.hide_render = True
    S.save_grid(tiles, 2, os.path.join(mdir, "collection_lot1_contexte.png"))
    print("SHEET collection_lot1_contexte.png", flush=True)
    return [f"assets/models/{CAT}/collection_lot1_sheet.png", f"assets/models/{CAT}/collection_lot1_contexte.png"]


INTRO = ["Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : modèles de la collection v6 "
         "(`docs/design/ECONOMIE_BOUTIQUE_V2.md` §17.4, ids de `src/shared/Config/Catalog.luau`, noms de "
         "`src/client/UI/Strings.luau`). Audit complet des 113 objets : `docs/reports/art-collection-v6-audit-2026-12-09.md`.",
         "",
         "**Lot 1** : les 12 objets Commun et Rare de catégorie Décor et Façade qui demandaient un modèle (7 à adapter des "
         "Légendaires v5 ramenés à l'aspect Commun, 5 à modéliser). **Contrat de pose proposé** (Lead) : un objet posé "
         "**remplace** la base sans coffre de son emplacement, même pivot (au sol, au centre de l'emprise), façade vers −Z "
         "Roblox ; les 2 façades sont des **habillages** posés au pivot du bâtiment (attribut `OverlayOf`). Chaque Model "
         "porte les attributs `CollectionId`, `Rarity` et `SlotType` (posés par la finition).",
         "",
         "**Nom et rangement** : `MET_Collection_<Id>` dans `ReplicatedStorage.MET_Assets.Collection` ; `FinishImport` "
         "range un modèle sous son nom, donc le chemin réel est `MET_Assets.Collection.MET_Collection_<Id>` (le code le "
         "trouve par `Collection[\"MET_Collection_\" .. id]` ou par l'attribut `CollectionId`)."]


def sections(models):
    rows = ["| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite de l'emplacement (L × P × H) | "
            "Tient | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |",
            "|---|---|---|---|---|---|---|---|---|---|"]
    for m in models:
        r = ROLE[m["name"]]
        x, y, z = m["rr"]["size_studio"]
        txt, ok = fit((x, y, z), r["slot"])
        print(f"FIT {m['name']} slot={r['slot']} size=({x}, {y}, {z}) ok={ok}", flush=True)
        rows.append(f"| `{m['name']}` | `{r['cid']}` | {r['rarity']} | `{r['slot']}` | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | "
                    f"{txt} | {'oui' if ok else '**NON**'} | {m['rr']['triangles']} / {m['budget']} | {len(m['rr']['parts'])} | "
                    f"{r['prestige']} |")
    tot = sum(m["rr"]["triangles"] for m in models)
    rows += ["", f"Total : **{tot} triangles** pour {len(models)} modèles, "
             f"{sum(len(m['rr']['parts']) for m in models)} MeshParts. Paliers (§55.2) : Commun 1 à 3, Rare 4 à 6 ; ordre tenu "
             "dans la catégorie Décor (Commun ≤ 3 < Rare ≥ 4). Notes proposées par l'Art, à revoir avec la planche."]
    img = ["- **`MET_Facade_RestoFresco.png`** (`assets/textures/catalog/`, 1024 × 416, déjà générée par "
           "`model_catalog_legendary.py`, **jamais envoyée**) : à envoyer **une fois** (type Image) avec ce lot, puis poser "
           "son ID en `TextureID` (couleur blanche) sur `MET_Collection_RestoChalet_Roof_Fresco`. La fresque est peinte "
           "(soleil ocre, sommets, sapins, fleurs), sans dorure : elle convient à l'aspect Commun. Sans elle, la pièce reste "
           "en enduit blanc (`Plaster`).",
           "- Aucune autre image : le bois `WoodLight` reprend la texture `rough_wood` déjà envoyée (SurfaceAppearance de la "
           "finition)."]
    base = ["| Objet | Base sans coffre remplacée (même emplacement) | Base relue (studs, X × Y × hauteur) |", "|---|---|---|"]
    for k, nm, cid in (("bollard", "MET_Decor_BollardLight_A", "PathLightLantern"), ("parasol", "MET_Decor_Parasol_A", "ParasolStripe"),
                       ("rack", "MET_Decor_SkiRack_A", "SkiRackPainted"), ("lamp", "MET_Decor_Lamp_A", "LampCrown"),
                       ("flag", "MET_Decor_FlagPole_A", "FlagGold"), ("arch", "MET_Landmark_WelcomeArch_A", "ArchLantern"),
                       ("snowman", "MET_Decor_Snowman_A", "SnowmanSkier, SnowmanFamily"), ("fir", "MET_Tree_Fir_L", "BigFirWool"),
                       ("inn", "MET_Village_Inn_1 (habillé)", "InnGoldSign"), ("resto", "MET_Village_Resto_1 (habillé)", "RestoChalet")):
        (a0, a1) = BOX[k]
        base.append(f"| `{cid}` | `{nm}` | {V.fr(a1[0] - a0[0])} × {V.fr(a1[1] - a0[1])} × {V.fr(a1[2] - a0[2])} |")
    base += ["", "`LightsGolden` : même module et mêmes accroches que `LightsWarm` (`village_kit.garland`) et "
             "`MET_Decor_Garland_Star` (8 studs entre `Hook_L` et `Hook_R`, même boîte `_Anchor` de 8,24 × 2,64)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Bases remplacées ou habillées", base), ("Image à envoyer", img)]


LIMITS = ["Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, "
          "DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus).",
          "Le contrat de pose (objet complet qui remplace la base, habillage pour les façades, attributs `CollectionId`, "
          "`Rarity`, `SlotType`) est une **proposition de l'Art** : aucun code ne pose encore ces modèles (Lead).",
          "Vitres `Light` (borne, lampadaire, arche, guirlande) : Neon en permanence après la finition ; « éteintes le jour » "
          "suppose que le code les passe en verre éteint de jour, comme pour les autres lumières (à confirmer par le Lead).",
          "`BigFirWool`, `SnowmanFamily` et `ArchLantern` dépassent les 600 triangles visés (sous les 2 000) : formes "
          "rondes et objet de 30 studs ; à alléger si la mesure PS5 le demande (moins de segments sur les boules).",
          "Les 7 objets « à adapter » reprennent l'idée des Légendaires v5 du même nom (`MET_Decor_LampCrown`, "
          "`MET_Decor_Garland_Star`, `MET_Decor_FlagPole_GoldTop`, `MET_Landmark_WelcomeArch_Lantern`, "
          "`MET_Facade_InnGoldSign`, `MET_Facade_RestoChalet`) : ceux-ci, jamais importés, ne correspondent plus à la v6 "
          "(ils sont Communs) ; ne pas les envoyer."]

models = V.run_pipeline(root, "model_collection_lot1.py", "collection_lot1", "Collection v6, lot 1 (Commun et Rare, Décor et Façade)",
                        SPECS, render_fn=render, do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]),
                        finish_title="collection v6, lot 1", category=CAT, fiche_prefix="import", finish_prefix="finish")
print(f"COL1_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)
d = dict(title="Collection v6, lot 1 : 12 objets Commun et Rare (Décor et Façade)",
         script="model_collection_lot1.py", blend=f"assets/blender/{CAT}/collection_lot1.blend", models=models,
         renders=[f"assets/models/{CAT}/collection_lot1_sheet.png", f"assets/models/{CAT}/collection_lot1_contexte.png"]
         if DO_RENDER else [], finish="finish_collection_lot1_studio.luau", intro=INTRO, sections=sections(models),
         limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-collection-lot1-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
