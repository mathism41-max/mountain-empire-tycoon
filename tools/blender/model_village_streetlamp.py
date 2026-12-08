# model_village_streetlamp.py : lampadaire de la Grand-Rue (docs/design/VILLAGE.md §3.1 plaque 22, §9 : 16 exemplaires).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/77_place-du-village.jpg (lampadaire de fer forge a
# potence et lanterne pendue) ; rien de copie. Budget tres serre (200 triangles, 16 copies) : volumes simples, pas de volute.
# Usage : blender --background --factory-startup --python tools/blender/model_village_streetlamp.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = pied du mat, au sol ; potence et lanterne vers +Y Blender = -Z Roblox (vers la rue).
#   Boite 2 x 10 x 2 centree sur le mat, portee par `_Anchor`.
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

BOX = ((-1.0, -1.0, 0.0), (1.0, 1.0, 10.0))
LY, LZ = 0.66, 7.55        # centre de la vitre de la lanterne


def build(a):
    cols, markers = V.Cols(), {}
    I = "Iron"
    a.cyl(I, 0.55, 1.0, (0, 0, 0), r2=0.3, seg=6, smooth=False)                       # socle tronconique
    a.cyl(I, 0.15, 8.2, (0, 0, 1.0), r2=0.11, seg=6, caps=False)                       # mat
    a.cone(I, 0.22, 0.75, (0, 0, 9.2), seg=6, smooth=False)                            # pointe
    a.beam(I, (0, -0.05, 8.75), (0, LY + 0.1, 8.75), 0.12, 0.14)                       # potence
    a.beam(I, (0, 0.08, 7.7), (0, 0.42, 8.25), 0.09, 0.09)                             # console
    a.beam(I, (0, 0.42, 8.25), (0, LY - 0.05, 8.68), 0.09, 0.09)
    a.box(I, (0.08, 0.08, 0.4), (0, LY, 8.48))                                         # tige de suspension
    a.cone(I, 0.46, 0.36, (0, LY, 7.95), seg=4, twist=R(45), smooth=False)               # chapeau
    a.box(I, (0.62, 0.62, 0.12), (0, LY, 7.12))                                         # fond
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box(I, (0.07, 0.07, 0.82), (sx * 0.29, LY + sy * 0.29, 7.55))
    a.box("Glass", (0.52, 0.52, 0.76), (0, LY, LZ))                                     # vitre (lumiere)
    markers["Lights_1"] = ((0, LY, LZ), None)
    V.anchor(a, *BOX)
    cols.add("Base", (-0.5, -0.5, 0), (0.5, 0.5, 1.0))
    cols.add("Pole", (-0.2, -0.2, 1.0), (0.2, 0.2, 9.2))
    return dict(cols=cols, markers=markers, expect=(2.0, 10.0, 2.0), sleep_glass=True, attrs={"Lit": "false"},
                groups_doc=["Vitre de la lanterne `MET_Village_StreetLamp_Glass` : éteinte par la finition (Glass #2B3A4F), "
                            "lueur rangée dans l'attribut `GlowColor` = #FFB65C. Plaque 22 « 16 lampadaires qui s'allument l'un "
                            "après l'autre en descendant la rue » : pour chaque copie, `Color = GlowColor`, `Material = Neon` "
                            "et une PointLight au repère `Lights_1` (centre de la vitre) ; attribut `Lit` à tenir à jour.",
                            "Pivot = pied du mât (centre de la boîte 2 × 2) ; potence vers −Z (LookVector) : tourner chaque copie "
                            "pour que la lanterne penche au-dessus de la rue."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    glass = [o for o in objs if o.name.endswith("_Glass")]
    lit = [o.data.materials[0] for o in glass]
    dark = V.simple_mat("M_GlassSleep", "2B3A4F", 0.1)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 2.0, -1.8)
    paths = []
    for tag, on in (("off", False), ("on", True)):
        for o, m in zip(glass, lit):
            o.data.materials[0] = m if on else dark
        paths += V.render_views(root, sc, (-1.5, -2.5, 0), (2.5, 2.0, 10), [(tag, (1.0, 0.9, 0.3), 50)],
                                os.path.join(mdir, "streetlamp_tmp"), res=(520, 820), zoom=1.15)
    paths += V.render_views(root, sc, (-0.8, -0.3, 6.8), (0.8, 1.3, 9.9), [("detail", (1.0, 0.7, 0.2), 50)],
                            os.path.join(mdir, "streetlamp_tmp"), res=(520, 820), zoom=1.0)
    V.composite_row(paths, os.path.join(mdir, "streetlamp_sheet.png"))
    return ["assets/models/village/streetlamp_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_StreetLamp`, lampadaire en fer forgé, 2 × 2 × 10 studs, 200 "
           "triangles, 16 exemplaires `V_Lights` le long de la Grand-Rue) et §3.1 plaque 22. Inspiration : planche 77 ; aucun "
           "texte. Ampoule = repère `Lights_1`."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Pas de volutes (budget de 200 triangles × 16 copies) : la potence a une simple console oblique.",
            "16 PointLight pour la rue sur ≤ 24 par village (§10) : le Lead peut n'en allumer qu'une sur deux et garder la vitre "
            "Neon sur toutes."])


V.run_pipeline(root, "model_village_streetlamp.py", "streetlamp", "Lampadaire de la Grand-Rue (`MET_Village_StreetLamp`)",
               [dict(name="MET_Village_StreetLamp", builder=build, folder="Village", budget=200, file="streetlamp")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="lampadaire du village")
