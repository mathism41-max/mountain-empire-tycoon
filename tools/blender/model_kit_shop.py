# model_kit_shop.py : KIT ETALS ET VITRINES du village (lot A de l'agent Art permanent, DEC-084, DEC-087, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_shop.py -- <racine> [--no-render]
# Produit : assets/blender/kit_shop/kit_shop.blend, assets/models/kit_shop/<piece>.fbx (+ _parts.json), planches
#   kit_shop_sheet.png (12 objets etiquetes, avatar de 5 studs) et kit_shop_vitrines.png (vitrines composees avec le kit
#   village n° 1), tools/blender/finish_kit_shop_studio.luau, docs/reports/import-kit-shop-<date>.md
#
# Commande : pieces manquantes de docs/design/VILLAGE_NIVEAUX.md §5 (valide, DEC-087) pour les 3 boutiques niv. 2 :
# rarelier a skis (sport), etal de meules et de bocaux (fromages), presentoir de souvenirs ; garnitures de vitrine et
# enseigne ouvragee. Planches fideles : 104 (ratelier, 3 paliers), 107 et 46 (presentoir 3 paliers, tourniquet a cartes),
# 79 (meules en vitrine, cloches, etal, ardoise, enseigne a meule), 78 (pains en vitrine, enseigne potence).
# Aucun texte, aucun logo, aucune marque (DEC-050) : panneaux VIERGES (SurfaceGui pose par le jeu).
# Palier 1 « blocs » en couleurs bois (DEC-077) : variantes `_Look1` en cles Block*, jamais de couleur vive.
#
# GRILLE (Art Bible §35.1, reprise du kit n° 1) :
#  - objets poses au sol (ratelier, presentoir, tourniquet, etal) : pivot au centre, au sol ; avant = +Y Blender = -Z Roblox ;
#  - garnitures de vitrine (etageres) et pieces murales (cloches, enseigne) : pivot = celui du mur porteur (bas, milieu,
#    plan de la face exterieure) ; une etagere se pose AU MEME CFrame que `MET_KitV_Wall_*_Shop` / `MET_KitV_Window_Shop` ;
#  - pivot force par 2 micro-tetraedres `_Anchor` (boite symetrique), une MeshPart par matiere, collisions = Parts simples.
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
CAT = "kit_shop"
PFX = "MET_KitShop_"

# Cles du kit (couleur et matiere posees par la finition, table EXTRA)
KEYS = {
    "Cheese": ("E0A23E", "SmoothPlastic", 0.55, 0.0, False, "croute doree des meules (fromagerie)"),
    "Bread": ("DDA35C", "SmoothPlastic", 0.70, 0.0, False, "pain dore (boulangerie)"),
    "BreadDark": ("B8742F", "SmoothPlastic", 0.70, 0.0, False, "croute foncee des miches et baguettes"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : cloches de vache"),
    "KnitRed": ("C8282E", "Fabric", 0.95, 0.0, False, "bonnets tricotes rouges"),
    "KnitBlue": ("2F6FD6", "Fabric", 0.95, 0.0, False, "bonnets tricotes bleus"),
    "KnitYellow": ("E0B33A", "Fabric", 0.95, 0.0, False, "bonnets tricotes jaunes"),
    "KnitGreen": ("2F8A6A", "Fabric", 0.95, 0.0, False, "bonnets tricotes vert sapin clair"),
    "Plush": ("9A6A3E", "Fabric", 0.95, 0.0, False, "peluches brunes (oursons)"),
    "PlushCream": ("EDE3CF", "Fabric", 0.95, 0.0, False, "peluches creme (oursons)"),
    "CardSky": ("6E9BDA", "SmoothPlastic", 0.60, 0.0, False, "ciel des cartes postales"),
    "Jam": ("7E2430", "Glass", 0.10, 0.0, False, "bocaux de confiture"),
    "Honey": ("D9952B", "Glass", 0.10, 0.0, False, "bocaux de miel"),
    "Chalk": ("2E3833", "SmoothPlastic", 0.90, 0.0, False, "ardoise (texte pose par le jeu)"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)
# Cles « organiques » : toutes les aretes lissees apres construction (oursons, bonnets, pains : pas de facettes)
SOFT = {"Plush", "PlushCream", "KnitRed", "KnitBlue", "KnitYellow", "KnitGreen", "Bread", "BreadDark"}

_build = V.build_objects


def build_soft(a, coll):
    objs = _build(a, coll)
    for o in objs:
        if o.name.rsplit("_", 1)[-1] in SOFT:
            for e in o.data.edges:
                e.use_edge_sharp = False
            for p in o.data.polygons:
                p.use_smooth = True
    return objs


V.build_objects = build_soft


# =========================================================================================================
# Elements communs
def ski(a, key, x, y, z0, L=5.6, w=0.32, t=0.09, tilt=0.0, bind="Iron"):
    """Ski debout (spatule recourbee vers +Y), talon en (x, y, z0), incline vers l'arriere de `tilt` (radians)."""
    Lb = L - 0.5
    Rc = 0.62
    C = (y + Rc, z0 + Lb)
    prof = [(y, z0), (y + t, z0)]
    for ph in (0.0, 25.0, 50.0):
        p = R(ph)
        prof.append((C[0] - (Rc - t) * math.cos(p), C[1] + (Rc - t) * math.sin(p)))
    for ph in (50.0, 25.0, 0.0):
        p = R(ph)
        prof.append((C[0] - Rc * math.cos(p), C[1] + Rc * math.sin(p)))
    vs = a.prism_x(key, prof, x - w / 2, x + w / 2)
    M = S.about((x, y, z0), rx=tilt)
    S.xform(vs, M)
    if bind:
        bv = a.box(bind, (w + 0.06, 0.2, 0.62), (x, y + t + 0.08, z0 + 2.05))
        S.xform(bv, M)


def pole(a, x, y, z0, L=4.4, tilt=0.0, side=0.0):
    d = Vector((math.sin(side), -math.sin(tilt), math.cos(tilt))).normalized()
    p0 = Vector((x, y, z0))
    p1 = p0 + d * L
    S.rod(a, "Steel", p0, p1, 0.05, seg=6)
    S.rod(a, "Gear", p1 - d * 0.55, p1, 0.09, seg=6)
    b0 = p0 + d * 0.35
    S.rod(a, "Gear", b0, b0 + d * 0.05, 0.22, seg=8)


def beanie(a, key, c, s=1.0, pompom="PlushCream"):
    x, y, z = c
    a.cyl(key, 0.36 * s, 0.2 * s, (x, y, z), seg=8, caps=False)
    a.cyl(key, 0.34 * s, 0.2 * s, (x, y, z + 0.2 * s), r2=0.31 * s, seg=8, caps=False)
    a.cyl(key, 0.31 * s, 0.22 * s, (x, y, z + 0.4 * s), r2=0.12 * s, seg=8, caps=False)
    if pompom:
        a.uvsphere(pompom, 0.15 * s, (x, y, z + 0.66 * s), seg=5, rings=3)


def bear(a, key, c, s=1.0, muzzle="PlushCream"):
    """Ourson assis face a +Y, base en c."""
    x, y, z = c
    a.uvsphere(key, 0.36 * s, (x, y, z + 0.38 * s), scale=(1.0, 0.85, 1.05), seg=8, rings=4)
    a.uvsphere(key, 0.28 * s, (x, y + 0.03 * s, z + 0.95 * s), seg=8, rings=4)
    for sx in (-1, 1):
        a.uvsphere(key, 0.1 * s, (x + sx * 0.21 * s, y, z + 1.18 * s), scale=(1, 0.6, 1), seg=5, rings=3)
        a.uvsphere(key, 0.13 * s, (x + sx * 0.2 * s, y + 0.27 * s, z + 0.12 * s), scale=(1, 1.3, 0.9), seg=5, rings=3)
    a.uvsphere(muzzle, 0.12 * s, (x, y + 0.27 * s, z + 0.9 * s), scale=(1, 0.75, 0.8), seg=5, rings=3)


def wheel(a, c, r=0.6, h=0.42, key="Cheese", seg=12, rot=(0, 0, 0)):
    a.cyl(key, r, h, c, rot=rot, seg=seg)


def vitrine_shelf(a, levels=(1.85, 3.45, 5.05), top=6.4):
    """Etagere de vitrine derriere `MET_KitV_Window_Shop` (meme CFrame que le mur ; l'interieur est -Y).
    Le niveau 1,85 prolonge la tablette de la vitrine ; bandeaux lumineux `Light` sous les tablettes."""
    x0, x1, yb, yf = -2.95, 2.95, -2.6, -1.0
    a.bx("WoodDark", (x0, yb, 0), (x1, yb + 0.15, top))
    for s in (-1, 1):
        a.bx("WoodLight", (s * 2.95 - 0.12, yb, 0), (s * 2.95 + 0.12, yf, top), grain=(0, 0, 1))
    a.bx("Timber", (x0, yf - 0.12, 0), (x1, yf, levels[0] - 0.15))
    for z in levels:
        a.bx("WoodLight", (x0 + 0.12, yb + 0.15, z - 0.15), (x1 - 0.12, yf, z))
        a.bx("Timber", (x0 + 0.12, yf - 0.05, z - 0.2), (x1 - 0.12, yf + 0.02, z - 0.15))
    for z in levels[1:] + (top,):
        a.bx("Light", (x0 + 0.35, yf - 0.32, z - 0.27), (x1 - 0.35, yf - 0.16, z - 0.2))
    a.bx("Timber", (x0, yb, top), (x1, yf, top + 0.3))
    return dict(markers={f"Shelf_{i + 1}": ((0, -1.8, z), (0, 1, 0)) for i, z in enumerate(levels)})


# =========================================================================================================
# 1-3. RATELIER A SKIS (planche 104, zone details : 3 paliers)
def b_skirack_3(a):
    W = 3.0
    for s in (-1, 1):
        x = s * W
        a.bx("Timber", (x - 0.24, -1.35, 0), (x + 0.24, 1.35, 0.36), bevel=0.08)
        for sy in (-1, 1):
            a.beam("WoodLight", (x, sy * 1.0, 0.3), (x, sy * 0.08, 4.3), 0.3, 0.3)
        a.beam("WoodLight", (x, -0.72, 1.55), (x, 0.72, 1.55), 0.22, 0.22)
        prof = [(-0.55, 1.75), (0.55, 1.75), (0.45, 2.3), (0.62, 2.75), (0.38, 3.2), (0.15, 3.35), (0.0, 3.7),
                (-0.15, 3.35), (-0.38, 3.2), (-0.62, 2.75), (-0.45, 2.3)]
        a.prism_x("WoodDark", prof, x - 0.08, x + 0.08)
        a.uvsphere("Timber", 0.3, (x, 0, 4.42), scale=(1, 1, 0.8), seg=8, rings=5)
        a.cone("Timber", 0.16, 0.35, (x, 0, 4.6), seg=8)
        a.bx("Snow", (x - 0.2, -0.2, 4.62), (x + 0.2, 0.2, 4.72), bevel=0.04, smooth=True)
    a.bx("WoodLight", (-W, -0.65, 0.32), (W, 0.75, 0.48))
    a.bx("Timber", (-W, 0.48, 0.48), (W, 0.78, 0.78))
    a.bx("WoodLight", (-W, -0.68, 3.75), (W, -0.32, 4.05))
    a.bx("Snow", (-W + 0.1, -0.66, 4.05), (W - 0.1, -0.34, 4.15), bevel=0.04, smooth=True)
    for x in (-1.8, -0.6, 0.6, 1.8):
        a.bx("WoodLight", (x - 0.06, 0.45, 0.78), (x + 0.06, 0.8, 1.1))
        a.bx("Timber", (x - 0.06, -0.7, 4.05), (x + 0.06, -0.3, 4.32))
    for xc, key in ((-2.4, "Red"), (-1.2, "PisteBlue"), (1.2, "PisteGreen"), (2.4, "Orange")):
        for sx in (-1, 1):
            ski(a, key, xc + sx * 0.165, 0.28, 0.48, L=5.4, tilt=R(10.0) + sx * R(0.6))
    for x, sd in ((-0.21, -0.06), (-0.07, -0.02), (0.07, 0.02), (0.21, 0.06)):
        pole(a, x, 0.2, 0.48, L=4.3, tilt=R(9.0), side=sd)
    cols_ = V.Cols()
    cols_.add("Rack", (-W - 0.25, -1.35, 0), (W + 0.25, 1.35, 4.6))
    return dict(cols=cols_, markers={"Front": ((0, 1.4, 0), (0, 1, 0))},
                groups_doc=["Palier 3 : bois sculpté (montants en A, joues chantournées, pommeaux), 4 paires de skis "
                            "rouges, bleus, verts et orange avec fixations, 2 paires de bâtons au centre ; neige sur les pommeaux et la "
                            "barre haute. Skis fixes (non recolorés par le code)."])


def b_skirack_2(a):
    W = 2.2
    for s in (-1, 1):
        x = s * W
        for sy in (-1, 1):
            a.beam("WoodLight", (x, sy * 0.95, 0), (x, sy * 0.1, 3.6), 0.26, 0.26)
        a.beam("WoodLight", (x, -0.6, 1.2), (x, 0.6, 1.2), 0.2, 0.2)
    a.bx("WoodLight", (-W - 0.15, 0.35, 0.55), (W + 0.15, 0.75, 0.85))
    a.bx("WoodLight", (-W - 0.15, -0.55, 3.15), (W + 0.15, -0.2, 3.45))
    for x in (-2.0, -1.0, 0.0, 1.0, 2.0):
        a.bx("Timber", (x - 0.05, 0.3, 0.85), (x + 0.05, 0.8, 1.1))
    for x, key in ((-1.5, "WoodLight"), (-0.5, "Orange"), (0.5, "PisteBlue"), (1.5, "Red")):
        ski(a, key, x, 0.4, 0.0, L=5.0, tilt=R(11.0), bind="Iron")
    cols_ = V.Cols()
    cols_.add("Rack", (-W - 0.2, -1.0, 0), (W + 0.2, 1.0, 3.6))
    return dict(cols=cols_, markers={"Front": ((0, 1.1, 0), (0, 1, 0))},
                groups_doc=["Palier 2 : tréteau de bois simple à fentes régulières, 4 skis (un en bois, orange, bleu, rouge)."])


def b_skirack_1(a):
    a.bx("BlockDark", (-2.0, -0.7, 0), (2.0, 0.7, 0.5))
    for s in (-1, 1):
        a.bx("BlockDark", (s * 2.0 - 0.45, -0.7, 0.5), (s * 2.0, 0.7, 2.6))
    a.bx("BlockDark", (-1.55, -0.6, 2.2), (1.55, -0.2, 2.6))
    for x, key in ((-1.0, "BlockLight"), (-0.55, "White"), (0.55, "BlockStone"), (1.0, "BlockLight")):
        a.bx(key, (x - 0.17, -0.15, 0.5), (x + 0.17, -0.03, 4.4))
        a.bx(key, (x - 0.17, -0.03, 4.1), (x + 0.17, 0.12, 4.4))
        a.bx("BlockTimber", (x - 0.2, -0.03, 1.8), (x + 0.2, 0.12, 2.2))
    cols_ = V.Cols()
    cols_.add("Rack", (-2.0, -0.7, 0), (2.0, 0.7, 2.6))
    return dict(cols=cols_, groups_doc=["Palier 1 « blocs » (DEC-077) : cadre en U brun uni, 4 skis plats bruns, gris et "
                                        "blanc ; aucune couleur vive (la planche 104 montre du bleu et du jaune : formes "
                                        "seulement)."])


# =========================================================================================================
# 4-6. PRESENTOIR DE SOUVENIRS (planche 107, zone details : 3 paliers ; planche 46)
KNIT = ("KnitRed", "KnitBlue", "KnitYellow", "KnitGreen", "KnitBlue")


def b_souvenir_3(a):
    prof = [(-0.9, 0.0), (0.9, 0.0), (0.9, 0.25), (0.75, 0.4), (0.75, 1.5), (0.55, 1.7), (0.55, 3.6), (0.72, 3.9),
            (0.62, 4.2), (0.32, 4.35), (0.0, 4.45), (-0.38, 4.85), (-0.7, 5.0), (-0.9, 4.9)]
    for s in (-1, 1):
        a.prism_x("WoodLight", prof, s * 2.5 - 0.15, s * 2.5 + 0.15)
        a.uvsphere("Timber", 0.16, (s * 2.66, 0.55, 4.05), scale=(0.5, 1, 1), seg=8, rings=4)
    back = [(-2.35, 0.2), (2.35, 0.2), (2.35, 4.5), (1.6, 4.62), (1.0, 4.88), (0.5, 5.12), (0.0, 5.22), (-0.5, 5.12),
            (-1.0, 4.88), (-1.6, 4.62), (-2.35, 4.5)]
    a.prism_y("WoodDark", back, -0.85, -0.7)
    a.uvsphere("Timber", 0.34, (0, -0.66, 4.78), scale=(1, 0.3, 1), seg=10, rings=5)
    for sx in (-1, 1):
        a.uvsphere("Timber", 0.18, (sx * 0.55, -0.67, 4.75), scale=(1.4, 0.3, 0.7), seg=8, rings=4)
    a.bx("Snow", (-0.45, -0.86, 5.18), (0.45, -0.66, 5.3), bevel=0.04, smooth=True)
    a.bx("WoodDark", (-2.35, -0.7, 0.2), (2.35, 0.55, 1.45))
    a.bx("WoodLight", (-2.0, 0.55, 0.42), (2.0, 0.64, 1.25))
    a.prism_y("Timber", [(-0.55, 0.83), (0.0, 1.12), (0.55, 0.83), (0.0, 0.54)], 0.64, 0.72)
    for sx in (-1, 1):
        a.uvsphere("Timber", 0.15, (sx * 1.3, 0.68, 0.83), scale=(1, 0.4, 1), seg=8, rings=4)
    for z in (2.3, 3.7):
        a.bx("WoodLight", (-2.35, -0.7, z - 0.15), (2.35, 0.55, z))
        a.bx("Timber", (-2.35, 0.5, z), (2.35, 0.6, z + 0.18))
    for i, x in enumerate((-1.65, -0.55, 0.55, 1.65)):
        bear(a, "Plush" if i % 2 else "PlushCream", (x, -0.05, 2.3), s=0.85, muzzle="PlushCream" if i % 2 else "Plush")
    for i, x in enumerate((-1.8, -0.9, 0.0, 0.9, 1.8)):
        beanie(a, KNIT[i], (x, -0.05, 3.7), s=0.95)
    cols_ = V.Cols()
    cols_.add("Rack", (-2.65, -0.9, 0), (2.65, 0.9, 5.2))
    return dict(cols=cols_, groups_doc=["Palier 3 : bois sculpté (joues chantournées, fronton à rosace, tiroir à losange), "
                                        "5 bonnets tricotés à pompon, 4 oursons en peluche (brun et crème) ; fronton enneigé."])


def b_souvenir_2(a):
    W = 2.25
    for s in (-1, 1):
        x = s * W
        for sy in (-1, 1):
            a.beam("WoodLight", (x, sy * 0.9, 0), (x, sy * 0.35, 4.3), 0.22, 0.22)
        a.beam("WoodLight", (x, -0.55, 3.2), (x, 0.55, 3.2), 0.18, 0.18)
    a.bx("Timber", (-W - 0.1, -0.1, 4.05), (W + 0.1, 0.1, 4.3))
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        a.cyl("Timber", 0.05, 0.4, (x, 0.0, 4.1), rot=(R(-90), 0, 0), seg=6)
        beanie(a, KNIT[i], (x, 0.32, 3.3), s=0.85, pompom="PlushCream")
    for z, y0, y1 in ((1.6, -0.75, 0.6), (0.55, -0.85, 0.7)):
        a.bx("WoodLight", (-W, y0, z - 0.14), (W, y1, z))
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        bear(a, "PlushCream" if i % 2 else "Plush", (x, -0.05, 1.6), s=0.8, muzzle="Plush" if i % 2 else "PlushCream")
    cols_ = V.Cols()
    cols_.add("Rack", (-W - 0.2, -0.95, 0), (W + 0.2, 0.95, 4.3))
    return dict(cols=cols_, groups_doc=["Palier 2 : tréteau de bois simple, 4 bonnets sur patères, 4 oursons sur la tablette."])


def b_souvenir_1(a):
    a.bx("BlockLight", (-1.7, -0.8, 0), (1.7, 0.8, 1.0))
    a.bx("BlockLight", (-1.7, -0.8, 1.0), (1.7, 0.0, 2.0))
    for x, key in ((-1.1, "BlockDark"), (0.0, "White"), (1.1, "BlockTimber")):
        a.cyl(key, 0.34, 0.22, (x, -0.4, 2.0), seg=8, smooth=False)
        a.cyl(key, 0.32, 0.4, (x, -0.4, 2.22), r2=0.12, seg=8, smooth=False)
        a.bx("White" if key != "White" else "BlockStone", (x - 0.1, -0.5, 2.62), (x + 0.1, -0.3, 2.82))
    for x, key in ((-1.0, "BlockDark"), (0.0, "BlockStone"), (1.0, "White")):
        a.bx(key, (x - 0.27, 0.15, 1.0), (x + 0.27, 0.69, 1.54))
    cols_ = V.Cols()
    cols_.add("Rack", (-1.7, -0.8, 0), (1.7, 0.8, 2.0))
    return dict(cols=cols_, groups_doc=["Palier 1 « blocs » (DEC-077) : gradins bruns, 3 bonnets et 3 cubes en bruns, gris "
                                        "et blanc ; aucune couleur vive (la planche 107 en montre : formes seulement)."])


# =========================================================================================================
# 7. TOURNIQUET A CARTES POSTALES (planche 107 paliers 2-3)
def b_spinner(a):
    for i in range(4):
        ang = R(45 + 90 * i)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        a.beam("Iron", tuple(d * 0.1 + Vector((0, 0, 0.3))), tuple(d * 1.0 + Vector((0, 0, 0.18))), 0.12, 0.12)
        e = d * 1.0
        S.rod(a, "Rubber", (e.x - d.y * 0.06, e.y + d.x * 0.06, 0.12), (e.x + d.y * 0.06, e.y - d.x * 0.06, 0.12), 0.12, seg=8)
    a.cyl("Iron", 0.18, 0.3, (0, 0, 0.2), seg=8)
    a.cyl("Iron", 0.07, 5.3, (0, 0, 0.3), seg=8)
    g0 = a.group
    a.group = "Spin"
    tiers = (1.45, 2.35, 3.25, 4.15)
    for f in range(4):
        rz = R(90 * f)
        M = Matrix.Rotation(rz, 4, "Z")
        for z in tiers:
            vs = a.box("Iron", (0.98, 0.07, 0.12), (0, 0.52, z + 0.06))
            S.xform(vs, M)
            Mt = M @ S.about((0, 0.47, z + 0.06), rx=R(7))
            vs = a.box("Paper", (0.84, 0.05, 0.76), (0, 0.47, z + 0.44))
            S.xform(vs, Mt)
            yf = 0.47 + 0.03
            vs = S.quad(a, "CardSky", [(-0.34, yf, z + 0.3), (0.34, yf, z + 0.3), (0.34, yf, z + 0.74), (-0.34, yf, z + 0.74)],
                        (0, 1, 0))
            S.xform(vs, Mt)
            vs = S.quad(a, "White", [(-0.3, yf + 0.006, z + 0.31), (0.3, yf + 0.006, z + 0.31), (0.06, yf + 0.006, z + 0.62)],
                        (0, 1, 0))
            S.xform(vs, Mt)
    for sx in (-1, 1):
        for sy in (-1, 1):
            vs = a.box("Iron", (0.05, 0.05, 3.7), (sx * 0.44, sy * 0.44, 1.35 + 1.85))
    for z in (1.4, 5.05):
        for f in range(4):
            vs = a.box("Iron", (0.92, 0.05, 0.05), (0, 0.44, z))
            S.xform(vs, Matrix.Rotation(R(90 * f), 4, "Z"))
    a.group = "Sign"
    a.box("WoodLight", (0.9, 0.08, 0.5), (0, 0, 5.45), bevel=0.02, grain=(1, 0, 0))
    a.group = g0
    a.bx("Iron", (-0.5, -0.06, 5.15), (0.5, 0.06, 5.2))
    cols_ = V.Cols()
    cols_.add("Stand", (-0.55, -0.55, 0), (0.55, 0.55, 5.7))
    return dict(cols=cols_, markers={"Spin": ((0, 0, 0.3), (0, 0, 1)), "Sign": ((0, 0.04, 5.45), (0, 1, 0)),
                                     "Sign_B": ((0, -0.04, 5.45), (0, -1, 0))},
                groups_doc=["Tête tournante dans le groupe `Spin` (`_Spin_Iron`, `_Spin_Paper`, `_Spin_CardSky`, `_Spin_White`) : "
                            "16 cartes (4 faces × 4 rangs), à faire tourner par le code autour du repère `Spin` (axe vertical).",
                            "Cartouche VIERGE `_Sign_WoodLight` en haut (repères `Sign`, `Sign_B`) ; image des cartes = ciel et "
                            "sommet blanc modélisés, aucun texte."])


# =========================================================================================================
# 8-9. GARNITURES DE VITRINE (planches 79 et 78)
def b_cheese_shelf(a):
    info = vitrine_shelf(a)
    j = (0.0, 0.07, -0.05, 0.04, -0.06, 0.03, 0.05, -0.04, 0.0, 0.06, -0.03, 0.02)
    k = 0
    for z in (1.85, 3.45, 5.05):
        for x in (-2.1, -0.7, 0.7, 2.1):
            r = 0.6 + j[k] * 0.8
            wheel(a, (x + j[k], -1.78, z), r=r, h=0.4 + j[(k + 3) % 12])
            k += 1
    a.bx("Paper", (-2.6, -2.2, 1.85), (2.6, -1.1, 1.87))
    info.update(groups_doc=["Étagère de vitrine aux 12 meules (planche 79) : se pose au même CFrame que "
                            "`MET_KitV_Wall_*_Shop` + `MET_KitV_Window_Shop` ; le niveau bas prolonge la tablette de la "
                            "vitrine ; 3 bandeaux `Light` (Neon) éclairent les meules."])
    return info


def b_bread_shelf(a):
    info = vitrine_shelf(a)
    for i, x in enumerate((-2.25, -1.15, 0.0, 1.15, 2.25)):
        a.uvsphere("BreadDark" if i % 2 else "Bread", 0.48, (x, -1.75, 1.85 + 0.27), scale=(1.0, 0.95, 0.62), seg=8, rings=4)
        for k in (-1, 1):
            a.box("BreadDark" if i % 2 == 0 else "Bread", (0.5, 0.07, 0.05), (x + k * 0.14, -1.55, 1.85 + 0.52),
                  rot=(R(-35), 0, R(25)))
    for i in range(6):
        x = -2.3 + i * 0.92
        y = -1.65 - 0.3 * (i % 2)
        rz = R(15 if i % 2 else -15)
        c = Vector((x, y, 3.45 + 0.14))
        a.uvsphere("Bread", 0.26, tuple(c), scale=(1.0, 0.75, 0.62), rot=(0, 0, rz), seg=6, rings=4)
        for k in (-1, 1):
            d = Vector((math.cos(rz) * 0.3 * k, math.sin(rz) * 0.3 * k, 0)) + Vector((-math.sin(rz), math.cos(rz), 0)) * 0.12
            a.uvsphere("BreadDark", 0.15, tuple(c + d - Vector((0, 0, 0.04))), scale=(1.3, 0.8, 0.7),
                       rot=(0, 0, rz + k * R(35)), seg=5, rings=3)
    for i, y in enumerate((-2.25, -1.9, -1.55, -1.2)):
        for xb in (-1.35, 1.35):
            a.uvsphere("BreadDark" if (i + (xb > 0)) % 2 else "Bread", 0.2, (xb + (0.12 if i % 2 else -0.12), y, 5.05 + 0.19),
                       scale=(5.5, 1.0, 0.95), seg=6, rings=4)
    info.update(groups_doc=["Étagère de vitrine aux pains (planche 78) : miches en bas, croissants au milieu, baguettes en "
                            "haut ; même pose que l'étagère aux meules (CFrame du mur à vitrine)."])
    return info


# =========================================================================================================
# 10. RANGEE DE CLOCHES (planche 79)
def b_cowbells(a):
    a.bx("Timber", (-4.0 + 0.01, 0.0, 1.3), (4.0 - 0.01, 0.32, 1.62))
    for s in (-1, 1):
        a.bx("Iron", (s * 3.6 - 0.12, 0.0, 1.22), (s * 3.6 + 0.12, 0.36, 1.7))
    for i in range(9):
        x = -3.6 + i * 0.9
        sc = (1.0, 0.85, 1.1, 0.9, 1.0, 0.85, 1.1, 0.9, 1.0)[i]
        zt = 1.3
        a.bx("Leather", (x - 0.06, 0.3, zt - 0.38 * sc), (x + 0.06, 0.36, zt))
        zb = zt - 0.38 * sc - 0.5 * sc
        a.cyl("Brass", 0.29 * sc, 0.5 * sc, (x, 0.48, zb), r2=0.17 * sc, seg=8)
        a.cone("Brass", 0.17 * sc, 0.12 * sc, (x, 0.48, zb + 0.5 * sc), seg=8)
        a.bx("Iron", (x - 0.05, 0.43, zb - 0.12), (x + 0.05, 0.53, zb + 0.06))
    return dict(markers={"Snap_L": ((-4.0, 0, 0), None), "Snap_R": ((4.0, 0, 0), None), "Mount": ((0, 0, 1.46), (0, 1, 0))},
                groups_doc=["Lisse de bois et 9 cloches de laiton (`_Brass`) sur sangles de cuir, module de 8 (comme les murs) ; "
                            "pivot au bas des cloches dans le plan du mur : la lisse (`Mount`) est 1,46 stud plus haut. "
                            "Se pose sur le bandeau d'étage, au-dessus de la vitrine."])


# =========================================================================================================
# 11. ETAL DE MEULES ET DE BOCAUX (VILLAGE_NIVEAUX §5, plaque 4 ; planche 79)
def b_cheese_stall(a):
    for i in range(3):
        y0 = -1.05 + i * 0.7 + 0.01
        a.bx("WoodLight", (-2.5, y0, 2.55), (2.5, y0 + 0.68, 2.73), grain=(1, 0, 0))
    for s in (-1, 1):
        x = s * 2.0
        for sy in (-1, 1):
            a.beam("Timber", (x, sy * 0.95, 0), (x, sy * 0.3, 2.55), 0.24, 0.24)
        a.beam("Timber", (x, -0.75, 2.4), (x, 0.75, 2.4), 0.2, 0.2)
    a.beam("Timber", (-2.0, 0.0, 0.9), (2.0, 0.0, 0.9), 0.18, 0.18)
    a.bx("FabricCream", (-2.5, 1.06, 1.7), (2.5, 1.12, 2.55))
    for z0, z1 in ((1.7, 1.86), (2.36, 2.5)):
        a.bx("Fabric", (-2.5, 1.12, z0), (2.5, 1.15, z1))
    tilt = R(-14)
    Mb = S.about((-1.0, 0.3, 2.73), rx=tilt)
    vs = a.box("WoodDark", (2.7, 1.45, 0.12), (-1.0, 0.3, 2.95))
    S.xform(vs, Mb)
    a.bx("Timber", (-2.3, -0.45, 2.73), (0.3, -0.25, 3.12))
    for x in (-1.68, -0.35):
        vs = a.cyl("Cheese", 0.58, 0.38, (x, 0.35, 3.01), seg=12)
        S.xform(vs, Mb)
    wheel(a, (-1.0, -0.95, 3.35), r=0.62, h=0.38, rot=(R(-90), 0, 0))
    a.bx("WoodLight", (0.65, -0.6, 2.73), (2.35, 0.75, 2.83))
    for y0, y1 in ((-0.6, -0.5), (0.65, 0.75)):
        a.bx("WoodLight", (0.65, y0, 2.83), (2.35, y1, 3.3))
    for x0, x1 in ((0.65, 0.75), (2.25, 2.35)):
        a.bx("WoodLight", (x0, -0.5, 2.83), (x1, 0.65, 3.3))
    k = 0
    for y in (-0.22, 0.38):
        for x in (1.0, 1.5, 2.0):
            a.cyl("Jam" if k % 2 == 0 else "Honey", 0.19, 0.42, (x, y, 2.83), seg=8)
            a.cyl("Fabric", 0.22, 0.08, (x, y, 3.25), seg=8)
            k += 1
    # ardoise sur chevalet (planche 79, detail « Ardoise ») : texte pose par le jeu
    for sx in (-1, 1):
        a.beam("Timber", (-3.6 + sx * 0.65, 0.35, 0), (-3.6 + sx * 0.55, 0.05, 3.3), 0.16, 0.16)
        a.beam("Timber", (-3.6 + sx * 0.65, -0.35, 0), (-3.6 + sx * 0.55, -0.05, 3.2), 0.12, 0.12)
    g = a.group
    a.group = "Sign"
    a.box("Chalk", (1.1, 0.1, 1.5), (-3.6, 0.18, 2.25), rot=(R(-5), 0, 0))
    a.group = g
    a.box("Timber", (1.3, 0.14, 0.12), (-3.6, 0.2, 3.04), rot=(R(-5), 0, 0))
    a.box("Timber", (1.3, 0.14, 0.12), (-3.6, 0.12, 1.46), rot=(R(-5), 0, 0))
    a.box("Snow", (1.25, 0.28, 0.1), (-3.6, 0.2, 3.15), rot=(R(-5), 0, 0), bevel=0.03, smooth=True)
    cols_ = V.Cols()
    cols_.add("Table", (-2.5, -1.05, 0), (2.5, 1.12, 2.75))
    cols_.add("Slate", (-4.25, -0.4, 0), (-2.95, 0.4, 3.2))
    return dict(cols=cols_, markers={"Seller": ((0, -2.1, 0), (0, 1, 0)), "Customer": ((0, 2.4, 0), (0, -1, 0)),
                                     "Sign": ((-3.6, 0.25, 2.25), (0, 1, 0))},
                groups_doc=["Étal sur tréteaux : nappe crème à bandes rouges, plateau incliné à 2 meules, une meule debout, "
                            "caisse de 6 bocaux (confiture `_Jam`, miel `_Honey`, couvercles rouges) ; ardoise VIERGE sur "
                            "chevalet `_Sign_Chalk` (prix posés par le jeu, repère `Sign`). Repères `Seller` (derrière) et "
                            "`Customer` (devant). À côté : le tonneau scanné `MET_Prop_Barrel_A` (déjà exporté)."])


# =========================================================================================================
# 12. ENSEIGNE POTENCE OUVRAGEE (planches 78 et 79, details « Enseigne »)
def chant(y0, y1, z0, z1, rc=0.32, arch=0.3, bot=0.12):
    ym = (y0 + y1) / 2
    c = 0.7071
    pts = [(y0, z0 + rc), (y0 + c * rc, z0 + c * rc), (y0 + rc, z0)]
    pts += [(ym - 0.55, z0), (ym, z0 - bot), (ym + 0.55, z0)]
    pts += [(y1 - rc, z0), (y1 - c * rc, z0 + c * rc), (y1, z0 + rc)]
    pts += [(y1, z1 - rc), (y1 - c * rc, z1 - c * rc), (y1 - rc, z1)]
    pts += [(ym + 0.85, z1 + arch * 0.45), (ym + 0.42, z1 + arch * 0.85), (ym, z1 + arch), (ym - 0.42, z1 + arch * 0.85),
            (ym - 0.85, z1 + arch * 0.45)]
    pts += [(y0 + rc, z1), (y0 + c * rc, z1 - c * rc), (y0, z1 - rc)]
    return pts


def b_sign_ornate(a):
    y0, y1, z0, z1 = 0.45, 3.65, 0.15, 2.15
    ym = (y0 + y1) / 2
    a.prism_x("Timber", chant(y0, y1, z0, z1), -0.12, 0.12)
    inner = chant(y0 + 0.2, y1 - 0.2, z0 + 0.2, z1 - 0.18, rc=0.24, arch=0.22, bot=0.08)
    g = a.group
    a.group = "Sign"
    a.prism_x("WoodLight", inner, 0.12, 0.17)
    a.prism_x("WoodLight", inner, -0.17, -0.12)
    a.group = "CrestCheese"
    a.cyl("Cheese", 0.34, 0.3, (-0.15, ym, z1 + 0.3 + 0.3), rot=(0, R(90), 0), seg=12)
    a.group = "CrestBread"
    a.uvsphere("Bread", 0.5, (0, ym, z1 + 0.3 + 0.22), scale=(0.4, 1.0, 0.45), seg=8, rings=5)
    a.group = g
    a.bx("Iron", (-0.32, 0.0, 1.55), (0.32, 0.12, 4.05))
    for z in (1.8, 3.8):
        a.uvsphere("Iron", 0.08, (0, 0.13, z), seg=6, rings=4)
    za = 3.85
    a.beam("Iron", (0, 0.1, za), (0, 3.85, za), 0.15, 0.15)
    a.uvsphere("Iron", 0.14, (0, 3.92, za), seg=8, rings=4)
    a.cone("Iron", 0.1, 0.22, (0, 4.03, za), rot=(R(-90), 0, 0), seg=6)
    a.beam("Iron", (0, 0.1, 2.15), (0, 0.55, 2.6), 0.1, 0.1)
    S.spiral_yz(a, "Iron", (1.05, 2.95), 0.62, 0.1, R(215), -1.15, w=0.09, seg=12)
    S.spiral_yz(a, "Iron", (3.0, 3.48), 0.34, 0.06, R(90), 1.0, w=0.07, seg=8)
    a.beam("Iron", (0, 1.55, za - 0.05), (0, 2.75, za - 0.05), 0.08, 0.08)
    for y in (y0 + 0.35, y1 - 0.35):
        a.beam("Iron", (0, y, za - 0.06), (0, y, z1 - 0.05), 0.05, 0.05)
        for zz in (za - 0.5, (za + z1) / 2, z1 + 0.25):
            a.box("Iron", (0.1, 0.12, 0.14), (0, y, zz))
    a.bx("Snow", (-0.18, 0.15, za + 0.07), (0.18, 3.8, za + 0.18), bevel=0.04, smooth=True)
    zc = (z0 + z1) / 2
    return dict(markers={"Sign": ((0.17, ym, zc), (1, 0, 0)), "Sign_B": ((-0.17, ym, zc), (-1, 0, 0)),
                         "Mount": ((0, 0, 2.8), (0, 1, 0))},
                hidden_groups=["CrestBread"],
                groups_doc=["Enseigne potence en fer forgé à volutes, panneau chantourné VIERGE à cadre en relief, deux faces "
                            "(`_Sign_WoodLight`, repères `Sign` vers +X Roblox et `Sign_B` vers −X) ; le mot vient d'un "
                            "SurfaceGui posé par le jeu.",
                            "Emblème sculpté au sommet, en deux groupes : `CrestCheese` (meule, **affiché par défaut** : "
                            "consigne du créateur pour la fromagerie, planche 79) et `CrestBread` (pain, caché par la finition, "
                            "à montrer pour la boulangerie, planche 78). Le code cache l'un ou l'autre."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role, file=None):
    def builder(a, fn=fn):
        info = fn(a) or {}
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitShop", budget=budget,
                      file=file or short.lower(), short=short))
    ROLE[short] = role


add("SkiRack_A", b_skirack_3, 1800, "râtelier à skis, palier 3 (planche 104)", "skirack_a")
add("SkiRack_A_Look2", b_skirack_2, 900, "râtelier à skis, palier 2", "skirack_a_look2")
add("SkiRack_A_Look1", b_skirack_1, 400, "râtelier à skis, palier 1 blocs (DEC-077)", "skirack_a_look1")
add("SouvenirRack_A", b_souvenir_3, 2000, "présentoir de souvenirs, palier 3 (planche 107)", "souvenirrack_a")
add("SouvenirRack_A_Look2", b_souvenir_2, 1400, "présentoir de souvenirs, palier 2", "souvenirrack_a_look2")
add("SouvenirRack_A_Look1", b_souvenir_1, 500, "présentoir de souvenirs, palier 1 blocs", "souvenirrack_a_look1")
add("PostcardSpinner_A", b_spinner, 1000, "tourniquet à cartes postales (planche 107)", "postcardspinner_a")
add("CheeseShelf_A", b_cheese_shelf, 1000, "étagère de vitrine aux meules (planche 79)", "cheeseshelf_a")
add("BreadShelf_A", b_bread_shelf, 1400, "étagère de vitrine aux pains (planche 78)", "breadshelf_a")
add("CowBells_8", b_cowbells, 800, "rangée de 9 cloches de laiton, module 8 (planche 79)", "cowbells_8")
add("CheeseStall_A", b_cheese_stall, 1500, "étal de meules et de bocaux, ardoise (VILLAGE_NIVEAUX plaque 4)", "cheesestall_a")
add("SignOrnate_A", b_sign_ornate, 1000, "enseigne potence ouvragée, emblème meule ou pain (planches 78, 79)", "signornate_a")


# =========================================================================================================
# Rendus : planche des objets, vitrines composees avec le kit village n° 1
HIDDEN = {PFX + "SignOrnate_A": ["CrestBread"]}


def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    kit = {}
    for short in ("wall_stone_shop", "wall_wood_shop", "window_shop", "plinth_8", "band_8", "wall_wood_plain8",
                  "awning_8", "bench_wood", "lamp_wall"):
        rel = f"assets/models/kit_village/{short}.fbx"
        if os.path.exists(os.path.join(root, rel)):
            kit[short] = S.import_fbx_piece(root, rel, coll)
            for o in kit[short]:
                o.hide_render = True
    copies = []

    def put(src, x, y, z, rz=0.0, skip=()):
        objs = by.get(src) or kit.get(src) or []
        copies.extend(S.place_copy(objs, coll, (x, y, z), rz, skip))

    for x0, wall, shelf, crest_skip in ((-20, "wall_stone_shop", "CheeseShelf_A", ("_CrestBread_",)),
                                        (0, "wall_stone_shop", "BreadShelf_A", ("_CrestCheese_",)),
                                        (20, "wall_wood_shop", None, ("_CrestBread_",))):
        put("plinth_8", x0, 0, 0)
        put(wall, x0, 0, 1.5)
        put("window_shop", x0, 0, 1.5)
        put("band_8", x0, 0, 11.5)
        put("wall_wood_plain8", x0, 0, 11.5)
        if shelf:
            put(shelf, x0, 0, 1.5)
        put("SignOrnate_A", x0 - 4.0, 0, 6.0, skip=crest_skip)
        put("lamp_wall", x0 + 4.6, 0, 6.5)
    put("CowBells_8", -20, 0, 10.25)
    put("CheeseStall_A", -18.5, 7.0, 0)
    put("awning_8", 0, 0, 8.3)
    put("bench_wood", 2.5, 5.0, 0, 180)
    put("SkiRack_A", 15.0, 6.5, 0)
    put("SouvenirRack_A", 24.0, 5.5, 0, -15)
    put("PostcardSpinner_A", 28.5, 8.5, 0)
    for x, y in ((-23.5, 6.0), (-6.0, 6.0), (20.5, 10.5)):
        copies.extend(V.person(coll, x, y))
    for c in copies:
        if c.name.split(".")[0].endswith("_Glass") and "Window_Shop" in c.name:
            c.data = c.data.copy()
            c.data.materials[0] = V.simple_mat("M_ShopGlass_prev", "CFE3F0", 0.05, alpha=0.18)
    views = []
    for i, x0 in enumerate((-20, 0, 20)):
        p = out.replace(".png", f"_v{i}.png")
        S.render_view(sc, (x0 - 7, -3, 0), (x0 + 7, 10, 15), p, res=(760, 640), samples=48, direction=(0.42, 1.3, 0.38),
                      lens=40, zoom=1.12)
        views.append(p)
    V.composite_row(views, out)
    for c in copies:
        bpy.data.objects.remove(c)
    for objs in kit.values():
        for o in objs:
            bpy.data.objects.remove(o)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    out = []
    t = S.render_tiles(sc, built, mdir, "ks_tmp", ref, res=(560, 430), samples=24, hidden_groups=HIDDEN)
    W_, H_ = S.save_grid(t, 4, os.path.join(mdir, "kit_shop_sheet.png"))
    print(f"SHEET kit_shop_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    out.append(f"assets/models/{CAT}/kit_shop_sheet.png")
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_shop_vitrines.png"))
    print("SHEET kit_shop_vitrines.png 3 vues 760x640", flush=True)
    out.append(f"assets/models/{CAT}/kit_shop_vitrines.png")
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return out


models = V.run_pipeline(root, "model_kit_shop.py", CAT, "Kit étals et vitrines du village (lot A)", SPECS, render_fn=render,
                        do_render=DO_RENDER, fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit étals et vitrines",
                        category=CAT, fiche_prefix="import", finish_prefix="finish")

json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


# =========================================================================================================
# Fiche d'import reecrite avec la synthese mesuree, la pose, les combinaisons
def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot) : elle est plus grande que l'objet "
             "visible quand le pivot n'est pas au centre (étagères, cloches, enseigne)."]
    pose = [
        "- **Objets posés au sol** (râteliers, présentoirs, tourniquet, étal) : pivot au centre, au sol ; l'avant (le côté du "
        "client) regarde −Z Roblox (LookVector).",
        "- **Étagères de vitrine** (`CheeseShelf_A`, `BreadShelf_A`) : se posent **au même CFrame** que le mur à vitrine du kit "
        "n° 1 (`MET_KitV_Wall_Stone_Shop` / `_Wood_Shop` / `_Plaster_Shop`) et sa vitrine `MET_KitV_Window_Shop` : l'étagère est "
        "à l'intérieur (+Z Roblox), son niveau bas (1,85 stud) prolonge la tablette de la vitrine (repère `Display`). Repères "
        "`Shelf_1` à `Shelf_3` (dessus des tablettes).",
        "- **Cloches** (`CowBells_8`) : plan de la face extérieure du mur, module de 8 (repères `Snap_L`, `Snap_R`) ; pivot au "
        "bas des cloches, lisse 1,46 stud plus haut (`Mount`) : la poser sur le bandeau d'étage `MET_KitV_Band_8` (pivot du mur "
        "à vitrine + 8,75 studs, voir la planche de composition).",
        "- **Enseigne** (`SignOrnate_A`) : plan du mur, potence vers l'extérieur ; pivot au bas du panneau. Hauteur conseillée : "
        "pivot du mur + 4,5 studs (bas du panneau au-dessus d'une tête d'avatar).",
        "- **Le kit village n° 1 fournit le reste** : murs à vitrine, vitrine, auvent rayé `MET_KitV_Awning_8`, banc, lanterne "
        "murale, enseignes plates. Le tonneau scanné `MET_Prop_Barrel_A` complète l'étal."]
    combos = [
        "- **Boutique de sport niv. 2** (plaque 3) : auvent + `SkiRack_A` dehors (1 ou 2), `SkiRack_A_Look2` pour un stand "
        "plus simple ; palier 1 de la location (planche 104) : `SkiRack_A_Look1`.",
        "- **Boutique de fromages niv. 2** (plaque 4) : auvent + `CheeseStall_A` devant la porte + `MET_Prop_Barrel_A` ; "
        "`CheeseShelf_A` derrière la vitrine ; `CowBells_8` sur le bandeau ; `SignOrnate_A` (emblème meule).",
        "- **Boutique de souvenirs niv. 2** (plaque 2) : auvent + `SouvenirRack_A` + `PostcardSpinner_A` de part et d'autre "
        "de la porte ; paliers 1 et 2 de la planche 107 : `_Look1`, `_Look2`.",
        "- **Boulangerie** (planche 78, bâtiment futur du village) : mur de pierre à vitrine + `BreadShelf_A` + auvent rayé + "
        "banc + `SignOrnate_A` avec l'emblème pain (`CrestBread` affiché, `CrestCheese` caché).",
        "- Réemplois : les étagères servent à toute vitrine du kit (remplir avec d'autres objets : tablettes nues en gardant "
        "seulement `vitrine_shelf` du script) ; le tourniquet et les présentoirs vont aussi au point photo, à la gare, à "
        "l'office du tourisme ; les cloches au café d'altitude ou à la porte du village."]
    ps5 = ["- 12 objets, une MeshPart par matière : 4 à 13 MeshParts par objet (les plus colorés : râtelier palier 3 et "
           "présentoir palier 3). Petits objets sans collision propre (Parts simples), `CastShadow` à couper au loin par le "
           "code si la mesure PS5 le demande.",
           "- Les objets « organiques » (oursons, bonnets, pains) ont des normales lissées (aucune facette) : leurs clés "
           "`Plush*`, `Knit*`, `Bread*` sont lissées par le script après construction.",
           "- Aucune nouvelle image : les bois texturés réutilisent les SurfaceAppearance déjà envoyées (`wood_plank_wall`, "
           "`rough_wood`)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées (VILLAGE_NIVEAUX §2, DEC-087)", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot A de `docs/reports/art-inventaire-planches-2026-12-09.md` ; pièces "
         "manquantes de `docs/design/VILLAGE_NIVEAUX.md` §5 (validé, DEC-087) pour les boutiques niv. 2 : râtelier à skis "
         "(sport), étal de meules et de bocaux (fromages), présentoir de souvenirs ; garnitures de vitrine et enseigne ouvragée.",
         "", "Planches suivies (`assets/references/objets/`) : **104** (râtelier, zone détails, 3 paliers), **107** et 46 "
         "(présentoir extérieur 3 paliers, tourniquet à cartes postales), **79** (meules en vitrine, cloches, ardoise, enseigne "
         "potence ; **emblème meule** demandé par le créateur à la place du pain), **78** (pains en vitrine, enseigne). Aucun "
         "texte, logo ni marque (DEC-050) : panneaux vierges. Palier 1 en bruns, gris et blanc (DEC-077).",
         "", "Planches de contrôle : `assets/models/kit_shop/kit_shop_sheet.png` (12 objets étiquetés, "
         "avatar de 5 studs) et `kit_shop_vitrines.png` (fromagerie, boulangerie et boutique composées avec le kit village "
         "n° 1, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025, "
          "adaptations-roblox-realisme §5).",
          "Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés (Kenney Holiday et "
          "Furniture, scans Poly Haven) ; tout est modélisé. Le tonneau scanné existant est réemployé tel quel.",
          "Cartes postales : ciel et sommet modélisés (aucune image) ; une vraie illustration demanderait une image à envoyer.",
          "Étagères de vitrine : posées pour le mur à vitrine du kit n° 1 ; les vitrines des bâtiments plus anciens "
          "(`MET_Village_Shop`, `MET_Village_ShopVitrine_*`) ont leurs propres dimensions : vérifier la place avant de les y "
          "mettre.",
          "Bocaux : verre `Glass` opaque teinté (pas de transparence posée)."]

d = dict(title="Kit étals et vitrines du village (lot A)", script="model_kit_shop.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_shop_sheet.png", f"assets/models/{CAT}/kit_shop_vitrines.png"]
                                 if DO_RENDER else []),
         finish="finish_kit_shop_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-shop-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
