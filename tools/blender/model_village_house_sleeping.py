# model_village_house_sleeping.py : maison endormie du village (decor fixe, 12 exemplaires ; docs/design/VILLAGE.md §2.3,
# §9). Proprietaire : art-blender-artist. Inspiration : planche 77 (maisons de bois et de pierre) ; rien de copie.
# Usage : blender --background --factory-startup --python tools/blender/model_village_house_sleeping.py -- <racine> [--no-render]
#
# Deux etats dans le meme modele : volets fermes (groupe ShuttersClosed) ET ouverts (groupe ShuttersOpen), congere devant
# la porte (groupe Drift, a cacher au reveil), vitres `_Glass` pretes pour la lueur chaude #FFB65C (eteintes par la finition),
# cheminee avec repere `Smoke_1`.
# Repere (studs, Blender) : origine = centre de l'emprise 24 x 24, au sol ; facade (porte) vers +Y Blender = -Z Roblox.
# Faitage parallele a la rue (variante de silhouette par rapport aux boutiques et aux chalets d'hotes, pignon sur rue).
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

BX, YB, YF = 9.0, -6.5, 6.5
GF, EAVE, PITCH, OV = 7.5, 13.0, 38.0, 1.0
BOX = ((-12.0, -12.0, 0.0), (12.0, 12.0, 21.0))
SH = ("ShuttersClosed", "ShuttersOpen")
CHIM = (4.5, 1.2)


def roof_z(y):
    return EAVE + math.tan(R(PITCH)) * (YF - abs(y))


def build(a):
    cols, markers = V.Cols(), {}
    a.bx("Stone", (-BX, YB, 0), (BX, YF, GF))
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.35, y - 0.35, GF), (x + 0.35, y + 0.35, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((YB - 0.18, YB + 0.1), (YF - 0.1, YF + 0.18)):
        a.bx("Timber", (-BX - 0.18, y0, GF - 0.22), (BX + 0.18, y1, GF + 0.25))
    # toit : faitage selon X (egouts sur la rue), neige epaisse, glacons des deux cotes, rives sombres sur les pignons
    a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.5, snow=0.95, ridge_axis="X", cx=0.0, cy=0.0,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    for s in (-1, 1):
        V.icicles(a, -BX - OV + 0.4, BX + OV - 0.4, s * (YF + OV - 0.25), eave_z + 0.15, 8, hmax=1.6, seed=s)
        x = s * (BX + OV - 0.15)
        for sy in (-1, 1):
            a.beam("Timber", (x, sy * (YF + OV), eave_z + 0.2), (x, 0.0, roof_z(0) + 0.2), 0.3, 0.6)
    # facade : porte (a gauche), fenetre du rez, 2 fenetres a l'etage ; volets en deux etats
    V.door(a, "F", YF, -5.0, 3.0, 6.6, z0=0.5, leaf="Timber", frame="WoodLight")
    V.window(a, "F", YF, 2.6, 2.6, 2.4, 2.8, frame="WoodLight", shutters=SH)
    for x in (-4.4, 4.4):
        V.window(a, "F", YF, x, 8.6, 2.2, 2.7, frame="WoodLight", shutters=SH)
    # pignons : petite fenetre chacun ; arriere : une fenetre a volets fermes pour toujours (maison du fond)
    for face, plane in (("R", BX), ("L", -BX)):
        V.window(a, face, plane, 0.0, 14.0, 1.6, 1.8, frame="Timber", cross=False)
    V.window(a, "B", YB, -2.0, 8.6, 2.2, 2.7, frame="WoodLight", shutters=("Back", None))
    # cheminee, lanterne de porte (vitres pilotees comme les fenetres)
    smoke = V.chimney(a, CHIM[0], CHIM[1], roof_z(CHIM[1]) - 1.0, 19.4, w=1.9)
    markers["Smoke_1"] = (smoke, None)
    bulb = V.wall_lantern(a, "F", YF, -2.85, 4.2, key="Glass")
    markers["Lights_1"] = (bulb, None)
    markers["Lights_2"] = ((2.6, YF + 0.6, 4.0), None)
    markers["Door"] = ((-5.0, YF + 2.2, 0.0), (0, 1, 0))
    # congere devant la porte (groupe Drift : cachee au reveil de la maison)
    g = a.group
    a.group = "Drift"
    V.drift(a, (-5.0, YF + 1.3, 0.0), (2.6, 1.7, 1.5), key="SnowShade")
    V.drift(a, (-6.6, YF + 0.6, 0.0), (1.4, 1.0, 1.9), key="Snow")
    a.group = g
    # bois sous la neige contre le pignon droit, congeres
    V.firewood(a, BX + 0.75, -1.5, 0.0, length=5.0, rows=2, axis="Y")
    for c, s in (((-BX - 0.4, 0.0, 0), (1.4, 5.0, 1.1)), ((1.0, YB - 0.4, 0), (6.0, 1.4, 1.2)), ((7.6, YF + 0.7, 0), (1.6, 1.0, 0.8))):
        V.drift(a, c, s, sub=1)
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF, EAVE))
    cols.add("Firewood", (BX, -4.0, 0), (BX + 1.5, 1.0, 1.6))
    return dict(cols=cols, markers=markers, expect=(24.0, 21.0, 24.0), hidden_groups=["ShuttersOpen"], sleep_glass=True,
                attrs={"State": "\"Sleeping\""},
                groups_doc=["Volets : `MET_Village_HouseSleeping_ShuttersClosed_WoodDark` (3 fenêtres de façade, fermés) et "
                            "`..._ShuttersOpen_WoodDark` (rabattus). La finition cache `ShuttersOpen`. Réveil : cacher "
                            "`ShuttersClosed`, montrer `ShuttersOpen`, cacher `MET_Village_HouseSleeping_Drift_*` (congère "
                            "devant la porte), allumer les vitres, démarrer la fumée.",
                            "`_Back_WoodDark` : volets toujours fermés de la fenêtre arrière (non pilotés).",
                            "`_Glass` (fenêtres, imposte, lanterne) : éteintes par la finition ; attribut `GlowColor` = #FFB65C "
                            "(allumer : `Color = GlowColor`, `Material = Neon`). Attribut du Model `State` = \"Sleeping\".",
                            "`Smoke_1` sortie de la cheminée ; `Lights_1` lanterne, `Lights_2` devant la fenêtre du rez "
                            "(PointLight au réveil seulement, budget de 24 lumières par village : pas une par maison endormie)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 1.0, 9.5)
    glass_on = {o.name: o.data.materials[0] for o in objs if o.name.endswith("_Glass")}
    dark = V.simple_mat("M_GlassSleep", "2B3A4F", 0.1)
    paths = []
    for tag, awake in (("sleeping", False), ("awake", True)):
        for o in objs:
            if "_ShuttersOpen_" in o.name:
                o.hide_render = not awake
            elif "_ShuttersClosed_" in o.name or "_Drift_" in o.name:
                o.hide_render = awake
            elif o.name in glass_on:
                o.data.materials[0] = glass_on[o.name] if awake else dark
        paths += V.render_views(root, sc, (-12, -9, 0), (12, 11, 20.5), [(tag, (0.5, 1.0, 0.38), 38)],
                                os.path.join(mdir, "house_sleeping_tmp"), res=(800, 760), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "house_sleeping_sheet.png"))
    for o in objs:
        o.hide_render = False
    return ["assets/models/village/house_sleeping_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_HouseSleeping`, maison endormie, volets fermés **et** ouverts, "
           "cheminée, 24 × 24 studs, 1 800 triangles (v1.1 ; 2 000 en v1.0), 12 exemplaires) et §2.3 (`V_House_1` à `V_House_12`, décor fixe tourné "
           "vers la rue).", "",
           "Contenu : rez en pierre, étage en madriers, toit à 38° chargé de neige (faîtage parallèle à la rue : silhouette "
           "différente des boutiques et des chalets d'hôtes), glaçons, porte en planches, 3 fenêtres de façade à volets en deux "
           "états, petites fenêtres de pignon, fenêtre arrière close, cheminée, lanterne, congère devant la porte, bois sous la "
           "neige. La planche montre les deux états (endormie / réveillée)."],
    sections=[("Performance (12 exemplaires)", [
        "- 12 maisons = 12 × le nombre de triangles ci-dessus, mais un seul maillage par MeshPart (mémoire partagée).",
        "- Pas de PointLight sur les maisons endormies ; au réveil, 1 lumière au plus par maison (budget de 24 par village, §10).",
        "- Si la mesure PS5 est défavorable (§10) : fusionner en une seule MeshPart par état est possible (perte des textures "
        "PBR sur la pierre et le bois)."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Une seule silhouette pour 12 maisons : la variété viendra de l'orientation, de la position et de l'état ; une 2e "
            "variante (toit à croupe ou pignon sur rue) est peu coûteuse si le créateur la veut."])


V.run_pipeline(root, "model_village_house_sleeping.py", "house_sleeping", "Maison endormie du village (`MET_Village_HouseSleeping`)",
               [dict(name="MET_Village_HouseSleeping", builder=build, folder="Village", budget=1800, file="house_sleeping")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="maison endormie du village")
