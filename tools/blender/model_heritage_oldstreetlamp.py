# model_heritage_oldstreetlamp.py : lanterne de la ligne du teleski de Steve (`MET_Prop_OldStreetLamp`, 2026-12-09).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_heritage_oldstreetlamp.py -- <racine> [--no-render]
#
# Commande (Studio Director, 2026-12-09) : le code cherche `ReplicatedStorage.MET_Assets.Props.MET_Prop_OldStreetLamp`
# (src/client/Cinematic/Props.luau ASSETS.StreetLamp, src/shared/Utilities/HeritageLiftRules.luau Assets.Lamp) ; un
# greybox le remplace (poteau 0,7 x 16, tete 2,4 x 2, total 17,8 studs). Meme hauteur que le greybox : 17,8 studs avant la
# mise a l'echelle 0,6 de TrackModels.heritageLamp (10,7 studs = 3,0 m sur la ligne), pleine taille dans la cinematique.
#
# Objet : vieux poteau de bois goudronne (1962) a sabot et frettes de fer, echelons de fer a l'arriere, boitier de
# raccordement et gaine sur le cote +X (repere asymetrique contre un miroir en X), lanterne carree vitree posee sur le
# chapeau du poteau (4 jambes de force), toit pyramidal et petite cheminee. Lanterne centree sur le poteau : le pivot
# (centre de l'emprise) reste sur l'axe du poteau, comme le greybox et le Collider du code (0,8 x hauteur).
#
# Pieces (une matiere par MeshPart, 4 MeshParts) :
#   _Timber    poteau (bois sombre, Wood)
#   _Iron      sabot, frettes, chapeau, echelons, boitier, gaine, armature et toit de la lanterne
#   _GlassDark vitres (Glass #2B3A4F, transparence 0,5 posee par la finition, sans ombre)
#   _Light     ampoule (Neon #FFB65C, sans ombre). ATTENTION : seule piece dont le nom contient « Light » (le code
#              TrackModels.heritageLamp prend la 1re piece Neon ou nommee « ...Light... » comme tete) : la cle WoodLight
#              est volontairement evitee pour le poteau.
# Repere : `LampBulb` (centre de l'ampoule), meme nom que celui de la cabane du levier.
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

NAME = "MET_Prop_OldStreetLamp"
H = 17.8                 # hauteur totale (studs) = greybox (poteau 16 + tete jusqu'a 17,8)
POST = 0.7               # section du poteau
TOP = 15.0               # haut du poteau
BULB_Z = 15.98           # centre de l'ampoule


def build(a):
    cols, markers = V.Cols(), {}
    I, W = "Iron", "Timber"
    # Poteau de bois chanfreine (fil vertical)
    a.box(W, (POST, POST, TOP - 0.02), (0, 0, (TOP - 0.02) / 2), bevel=0.07)
    # Sabot de fer au pied et deux frettes
    a.box(I, (0.9, 0.9, 1.1), (0, 0, 0.55))
    a.box(I, (0.98, 0.98, 0.1), (0, 0, 1.12))
    for z in (6.2, 11.4):
        a.box(I, (0.78, 0.78, 0.16), (0, 0, z))
    # Echelons de fer a l'arriere (cote -Y, oppose a la ligne) : barre + 2 pattes
    for z in (8.0, 9.6, 11.2, 12.8):
        a.box(I, (0.5, 0.07, 0.07), (0, -0.62, z))
        for sx in (-1, 1):
            a.box(I, (0.07, 0.28, 0.07), (sx * 0.22, -0.48, z))
    # Boitier de raccordement et gaine (cote +X : repere asymetrique)
    a.box(I, (0.26, 0.42, 0.62), (0.48, 0.0, 4.6), bevel=0.03)
    a.box(I, (0.09, 0.09, TOP - 4.9), (0.395, 0.0, 4.9 + (TOP - 4.9) / 2))
    # Chapeau du poteau et 4 jambes de force (une par face) vers le plateau de la lanterne
    a.box(I, (0.92, 0.92, 0.12), (0, 0, TOP + 0.06))
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        a.beam(I, (d[0] * 0.36, d[1] * 0.36, TOP - 1.0), (d[0] * 0.62, d[1] * 0.62, TOP + 0.13), 0.08, 0.08)
    # Lanterne : plateau, 4 montants, cadre haut, vitres, ampoule
    zb = TOP + 0.12
    a.box(I, (1.36, 1.36, 0.14), (0, 0, zb + 0.07))
    z0, z1 = zb + 0.14, zb + 1.62
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box(I, (0.11, 0.11, z1 - z0), (sx * 0.6, sy * 0.6, (z0 + z1) / 2))
    a.box(I, (1.3, 1.3, 0.1), (0, 0, z1 + 0.05))
    a.box("GlassDark", (1.12, 1.12, z1 - z0 - 0.02), (0, 0, (z0 + z1) / 2))
    a.uvsphere("Light", 0.27, (0, 0, BULB_Z), scale=(1, 1, 1.3), seg=8, rings=4, smooth=True)
    a.cyl(I, 0.1, 0.2, (0, 0, BULB_Z + 0.3), seg=6, smooth=False)            # douille
    a.box(I, (0.05, 0.05, z1 - (BULB_Z + 0.5)), (0, 0, (BULB_Z + 0.5 + z1) / 2))  # tige de la douille
    # Toit pyramidal (4 pans, carre de 1,77) et petite cheminee
    zr = z1 + 0.1
    a.cone(I, 1.25, 0.62, (0, 0, zr), seg=4, twist=R(45), smooth=False)
    a.cyl(I, 0.13, H - (zr + 0.5), (0, 0, zr + 0.5), seg=6, smooth=False)
    a.cyl(I, 0.2, 0.06, (0, 0, H - 0.08), seg=6, smooth=False)
    markers["LampBulb"] = ((0, 0, BULB_Z), None)
    cols.add("Post", (-0.45, -0.45, 0), (0.45, 0.45, TOP + 0.2))
    return dict(cols=cols, markers=markers, expect=(1.77, H, 1.77), transp={"GlassDark": 0.5},
                groups_doc=["Ampoule `MET_Prop_OldStreetLamp_Light` (Neon #FFB65C, sans ombre) : seule pièce dont le nom "
                            "contient « Light » ; `TrackModels.heritageLamp` la prend comme tête et y pose sa PointLight "
                            "(éteinte, allumée la nuit par LightingController). Aucune PointLight dans le modèle.",
                            "Vitres `MET_Prop_OldStreetLamp_GlassDark` : Glass #2B3A4F, transparence 0,5 posée par la finition "
                            "(l'ampoule se voit au travers).",
                            "Pivot = pied du poteau (centre de l'emprise 1,77 × 1,77) ; façade −Z = côté de la ligne (le code "
                            "tourne chaque copie vers la ligne) ; échelons à l'arrière (+Z Roblox), boîtier et gaine côté +X."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    glass = V.simple_mat("M_GlassPreview", "2B3A4F", 0.1, alpha=0.5)
    for o in objs:
        if o.name.endswith("_GlassDark"):
            o.data.materials[0] = glass
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 2.4, -1.0)
    prefix = os.path.join(mdir, "oldstreetlamp_tmp")
    paths = V.render_views(root, sc, (-1.2, -1.5, 0), (3.2, 1.5, H), [("front", (0.9, 1.0, 0.25), 50)], prefix,
                           res=(520, 900), zoom=1.1)
    paths += V.render_views(root, sc, (-1.2, -1.5, 0), (3.2, 1.5, H), [("back", (-0.8, -1.0, 0.25), 50)], prefix,
                            res=(520, 900), zoom=1.1)
    paths += V.render_views(root, sc, (-1.0, -1.0, 13.8), (1.0, 1.0, H + 0.1), [("head", (1.0, 0.8, 0.35), 50)], prefix,
                            res=(520, 900), zoom=1.0)
    V.composite_row(paths, os.path.join(mdir, "oldstreetlamp_sheet.png"))
    return ["assets/models/heritage_cine/oldstreetlamp_sheet.png"]


FICHE = dict(
    intro=["Commande : Studio Director, 2026-12-09. Le code cherche `MET_Assets.Props.MET_Prop_OldStreetLamp` "
           "(`src/client/Cinematic/Props.luau` ASSETS.StreetLamp, `src/shared/Utilities/HeritageLiftRules.luau` Assets.Lamp) ; "
           "un greybox le remplace aujourd'hui. Hauteur identique au greybox (17,8 studs) : 10,7 studs sur la ligne après "
           "la réduction 0,6 de `TrackModels.heritageLamp`, pleine taille dans la cinématique. Aucun texte, aucune marque.",
           "Objet : vieux poteau de bois goudronné (1962), sabot et frettes de fer, échelons à l'arrière, boîtier de "
           "raccordement et gaine sur le côté +X, lanterne carrée vitrée sur le chapeau du poteau, toit pyramidal."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Pas de PointLight dans le modèle : `TrackModels.heritageLamp` en pose une sur la pièce `_Light`. "
            "En revanche `Props.StreetLamp` / `Props.SetLight` (cinématique) cherchent une pièce nommée « Head » et n'ajoutent "
            "pas de lumière au modèle de l'Art : à adapter par le Lead (voir le rapport) avant de compter sur l'allumage "
            "des lanternes dans la cinématique.",
            "Le poteau est en `Timber` (bois sombre, matière Wood, sans texture) : la clé `WoodLight` (texture rough_wood) "
            "est évitée car son nom contient « Light » et tromperait la recherche de la tête dans TrackModels."])


V.run_pipeline(root, "model_heritage_oldstreetlamp.py", "oldstreetlamp",
               "Lanterne de la ligne du téléski de Steve (`MET_Prop_OldStreetLamp`)",
               [dict(name=NAME, builder=build, folder="Props", budget=600, file="oldstreetlamp")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="lanterne du teleski de Steve",
               category="heritage_cine", fiche_prefix="import-heritage", finish_prefix="finish_heritage")
