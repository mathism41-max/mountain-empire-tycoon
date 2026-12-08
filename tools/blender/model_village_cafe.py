# model_village_cafe.py : cafe du village, terrasse et parasols (docs/design/VILLAGE.md §3.1 plaque 5, §9). Proprietaire :
# art-blender-artist. Inspiration : planche 77 (place du village : facades chaudes, terrasses, guirlandes) ; rien de copie.
# Aucun texte : l'enseigne « Cafe » est posee par le jeu sur le panneau vierge `_Sign`.
# Usage : blender --background --factory-startup --python tools/blender/model_village_cafe.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre de l'emprise 28 x 22, au sol ; facade et terrasse vers +Y Blender = -Z Roblox.
import bpy, sys, os, math

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

BX, YB, YF = 10.0, -9.6, 1.6          # corps du cafe (20 x 11,2), terrasse devant
GF, EAVE, PITCH, OV = 7.6, 12.6, 38.0, 1.2
DECK = (-13.6, 13.6, YF, 10.6, 0.6)   # terrasse de bois : x0, x1, y0, y1, dessus
BOX = ((-14.0, -11.0, 0.0), (14.0, 11.0, 24.0))
CHIM = (-5.0, -5.5)
TABLES = ((-8.6, 6.4), (8.6, 6.4))


def roof_z(x):
    return EAVE + math.tan(R(PITCH)) * (BX - abs(x))


def build(a):
    cols, markers = V.Cols(), {}
    # rez enduit (blanc casse) sur soubassement de pierre, etage en madriers, poteaux d'angle, ceinture
    a.bx("Stone", (-BX - 0.1, YB - 0.1, 0), (BX + 0.1, YF + 0.1, 1.3))
    a.bx("Plaster", (-BX, YB, 1.3), (BX, YF, GF))
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.35, y - 0.35, GF), (x + 0.35, y + 0.35, EAVE), grain=(0, 0, 1))
    a.bx("Timber", (-BX - 0.2, YF - 0.1, GF - 0.25), (BX + 0.2, YF + 0.2, GF + 0.3))
    a.bx("Timber", (-BX - 0.2, YB - 0.2, GF - 0.25), (BX + 0.2, YB + 0.1, GF + 0.3))
    # toit pignon sur rue, neige, glacons sur les deux egouts, rives sombres
    cy = (YF + YB) / 2
    a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.5, snow=0.85, ridge_axis="Y", cx=0.0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    yfr = YF + OV
    for s in (-1, 1):
        a.beam("Timber", (s * (BX + OV), yfr - 0.15, eave_z + 0.2), (0, yfr - 0.15, roof_z(0) + 0.2), 0.3, 0.6)
        V.icicles_y(a, YB - OV + 0.4, yfr - 0.4, s * (BX + OV - 0.25), eave_z + 0.15, 7, hmax=1.3, seed=s)
    # facade du rez : deux grandes vitrines du cafe, porte vitree au centre ; etage : 2 fenetres a volets ouverts
    for x in (-5.6, 5.6):
        V.window(a, "F", YF, x, 1.9, 5.4, 4.2, frame="Timber", sill="Stone")
        V.window(a, "F", YF, x, 8.6, 2.4, 2.8, frame="WoodLight", shutters=(None, True))
    V.door(a, "F", YF, 0.0, 3.2, 6.6, z0=0.6, leaf="Timber", frame="Timber")
    V.window(a, "F", YF + OV - 0.05, 0.0, 14.6, 2.0, 2.2, frame="Timber", cross=False)
    # cotes : une fenetre par niveau
    for face, plane in (("R", BX), ("L", -BX)):
        V.window(a, face, plane, -3.0, 2.4, 2.6, 3.2, frame="Timber", sill="Stone")
        V.window(a, face, plane, -3.0, 8.6, 2.2, 2.8, frame="WoodLight", shutters=(None, True))
    # enseigne vierge au-dessus de la porte, sur la ceinture ; lanternes murales de part et d'autre
    sc = V.sign_board(a, (0.0, YF + 0.32, 8.9), 6.4, 1.3, t=0.25)
    markers["Sign"] = (sc, (0, 1, 0))
    for i, x in enumerate((-2.6, 2.6), start=1):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 4.3), None)
    # terrasse de bois sur plots, garde-corps bas a jardinieres, passage central vers la porte
    x0, x1, y0, y1, zt = DECK
    a.bx("Concrete", (x0, y0, 0), (x1, y1, 0.2))
    a.bx("WoodLight", (x0, y0, 0.2), (x1, y1, zt), grain=(1, 0, 0))
    a.bx("Timber", (x0 - 0.1, y1 - 0.25, 0), (x1 + 0.1, y1 + 0.05, zt + 0.05), grain=(1, 0, 0))   # rive
    for sx in (-1, 1):
        xa, xb = (2.2, x1) if sx > 0 else (x0, -2.2)
        xa, xb = (sx * 2.2, sx * x1) if sx > 0 else (x0, -2.2)
        a.bx("WoodDark", (xa, y1 - 0.9, zt), (xb, y1 - 0.1, zt + 1.4), bevel=0.04, grain=(1, 0, 0))     # jardiniere
        a.bx("Snow", (xa + 0.05, y1 - 0.85, zt + 1.4), (xb - 0.05, y1 - 0.15, zt + 1.6), bevel=0.06, smooth=True)
        a.bx("WoodDark", (sx * x1 - 0.4 if sx > 0 else x0, y0 + 0.4, zt), (sx * x1 if sx > 0 else x0 + 0.4, y1 - 0.9, zt + 1.4),
             grain=(0, 1, 0))                                                                             # bout de terrasse
        V.planter_fir(a, sx * 3.1, y1 - 0.5, zt, s=0.9)
        cols.add(f"Planter{'R' if sx > 0 else 'L'}", (min(xa, xb), y1 - 0.9, 0), (max(xa, xb), y1, zt + 1.6))
        cols.add(f"DeckEnd{'R' if sx > 0 else 'L'}", (x1 - 0.4 if sx > 0 else x0, y0 + 0.4, 0),
                 (x1 if sx > 0 else x0 + 0.4, y1 - 0.9, zt + 1.4))
    a.bx("Concrete", (-2.0, y1, 0), (2.0, y1 + 0.35, zt * 0.5))                                         # marche
    # deux tables a parasol, quatre chaises chacune (reperes Seat_* pour les clients qui s'attablent)
    n = 1
    for i, (tx, ty) in enumerate(TABLES):
        for c, look in V.bistro_table(a, tx, ty, zt, start=R(45)):
            markers[f"Seat_{n}"] = (c, look)
            n += 1
        V.parasol(a, tx, ty, zt, r=3.3, h=7.0, keys=("Fabric", "FabricCream"))
        cols.add_c(f"Table_{i + 1}", (tx, ty, zt + 1.3), (1.6, 1.6, 2.6))
    markers["Steam"] = ((TABLES[0][0], TABLES[0][1], zt + 2.8), None)
    # guirlande guinguette entre la ceinture et deux mats aux coins de la terrasse
    gl = []
    for sx in (-1, 1):
        px, py = sx * 12.8, y1 - 1.4
        a.cyl("Timber", 0.18, 8.6, (px, py, zt), seg=6)
        a.cone("Iron", 0.3, 0.4, (px, py, zt + 8.6), seg=6)
        gl += V.garland(a, (sx * 9.6, YF + 0.3, 7.4), (px, py, zt + 8.3), 7, sag=0.9)
        cols.add_c(f"Mast{'R' if sx > 0 else 'L'}", (px, py, (zt + 8.6) / 2), (0.4, 0.4, zt + 8.6))
    gl += V.garland(a, (-12.8, y1 - 1.4, zt + 8.3), (12.8, y1 - 1.4, zt + 8.3), 11, sag=1.4)
    markers["Lights_3"] = ((0.0, y1 - 1.4, zt + 6.5), None)
    # cheminee, bois de chauffage, congeres
    smoke = V.chimney(a, CHIM[0], CHIM[1], roof_z(CHIM[0]) - 1.0, 21.2, w=1.9)
    markers["Smoke_1"] = (smoke, None)
    V.firewood(a, BX + 0.75, -5.5, 0.0, length=5.0, rows=2, axis="Y")
    for c, s in (((-BX - 0.4, -4.0, 0), (1.3, 4.5, 0.9)), ((2.0, YB - 0.4, 0), (5.5, 1.2, 1.0))):
        V.drift(a, c, s, sub=1)
    markers["Door"] = ((0.0, YF + 2.0, zt), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF, EAVE))
    cols.add("Deck", (x0, y0, 0), (x1, y1, zt))
    cols.add("Firewood", (BX, -8.0, 0), (BX + 1.5, -3.0, 1.6))
    return dict(cols=cols, markers=markers, expect=(28.0, 24.0, 22.0), sleep_glass=False,
                groups_doc=["`MET_Village_Cafe_Sign_WoodLight` : panneau vierge (6,4 × 1,3 studs) au-dessus de la porte, face "
                            "vers −Z ; SurfaceGui « Café » posé par le jeu (`Face = Front`).",
                            "`MET_Village_Cafe_Garland_Light` : 25 ampoules de la guirlande (Neon #FFB65C), une seule pièce : "
                            "l'allumer ou l'éteindre d'un coup ; `Lights_3` au-dessus de la terrasse pour la PointLight.",
                            "`Seat_1` à `Seat_8` : assises des chaises (2 tables × 4), tournées vers la table : les deux clients "
                            "de l'effet d'achat s'y attablent. `Steam` : au-dessus de la table de gauche (vapeur des boissons).",
                            "Vitres `_Glass` allumées (#FFB65C) : le café sort de la neige déjà ouvert, pas d'état endormi.",
                            "`Smoke_1` cheminée ; `Lights_1` et `Lights_2` lanternes de part et d'autre de la porte ; `Door` "
                            "devant la porte, sur la terrasse."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 1.0, 12.5)
    paths = V.render_views(root, sc, (-14, -11, 0), (14, 11, 23), [("front", (0.55, 1.0, 0.4), 38), ("back", (-0.8, -0.7, 0.45), 38)],
                           os.path.join(mdir, "cafe_tmp"), res=(900, 720), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "cafe_sheet.png"))
    return ["assets/models/village/cafe_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Cafe`, café, terrasse, parasols, 28 × 22 studs, 4 500 "
           "triangles) et §3.1 plaque 5 (« Terrasse et parasols, enseigne « Café », deux clients s'attablent »). Position "
           "`V_Cafe` (20 ; −180), cran 6. Inspiration : planche 77 ; aucun texte, aucune marque.", "",
           "Contenu : rez enduit blanc cassé sur soubassement de pierre (pour le distinguer des boutiques en pierre), étage en "
           "madriers, toit à 38° pignon sur rue, deux grandes vitrines et porte vitrée, enseigne vierge, lanternes, terrasse de "
           "bois sur plots avec jardinières enneigées et petits sapins, deux tables rondes à parasol rouge et crème (8 chaises), "
           "guirlande guinguette sur deux mâts, cheminée, bois de chauffage."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (l'enduit utilise la matière Roblox Plaster) ; occlusion "
            "ambiante non cuite.",
            "Pas d'intérieur : les vitrines sont des vitres chaudes opaques.",
            "Parasols ouverts sans neige (terrasse au soleil) ; la neige ne tient que sur la jardinière et les toits."])


V.run_pipeline(root, "model_village_cafe.py", "cafe", "Café du village (`MET_Village_Cafe`)",
               [dict(name="MET_Village_Cafe", builder=build, folder="Village", budget=4500, file="cafe")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="café du village")
