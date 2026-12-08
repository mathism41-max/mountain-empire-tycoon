# model_village_tree.py : grand sapin illumine de la place du village (docs/design/VILLAGE.md §3.1 plaque 12, §9).
# Proprietaire : art-blender-artist. « Guirlandes qui s'allument de bas en haut, etoile au sommet » : les ampoules sont
# reparties en 5 groupes du bas vers le haut (`Garland1` a `Garland5`, une MeshPart chacun) + l'etoile (`Star`) ; reperes
# `Garland_1` a `Garland_5` au centre de chaque etage pour les PointLight. Rien de copie.
# Usage : blender --background --factory-startup --python tools/blender/model_village_tree.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = pied du tronc, au sol ; cran 0.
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

BOX = ((-6.0, -6.0, 0.0), (6.0, 6.0, 30.0))
TOP = 27.4                       # pointe du sapin (l'etoile monte a 30)
BASE_R, BASE_Z = 5.5, 2.2        # rayon et hauteur des branches basses
TIERS = 9


def cone_r(z):
    """Rayon de la silhouette a la hauteur z (enveloppe des etages)."""
    return max(BASE_R * (TOP - z) / (TOP - BASE_Z), 0.0)


def tier(k):
    t = k / (TIERS - 1)
    z = BASE_Z + (TOP - 3.2 - BASE_Z) * t
    return z, min(cone_r(z) * 1.1 + 0.4, 5.95), 4.2 - 1.6 * t


def surf_r(z):
    """Rayon reel des branches a la hauteur z (le plus grand des etages qui couvrent z)."""
    best = 0.9 * max(0.0, 1 - (z - (TOP - 3.4)) / 3.4) if z >= TOP - 3.4 else 0.0
    for k in range(TIERS):
        z0, r, h = tier(k)
        if z0 <= z <= z0 + h:
            best = max(best, r * (1 - (z - z0) / h))
    return best


def build(a):
    cols, markers = V.Cols(), {}
    # socle octogonal de pierre bas (banc circulaire), tronc
    a.cyl("Stone", 5.9, 0.9, (0, 0, 0), seg=8, smooth=False)
    a.cyl("Concrete", 6.0, 0.25, (0, 0, 0.9), seg=8, smooth=False)
    a.cyl("Snow", 5.85, 0.15, (0, 0, 1.15), seg=8)
    a.cyl("Bark", 0.75, 6.0, (0, 0, 1.0), seg=8, r2=0.55)
    # etages de branches (cones etoiles, legerement tournes), neige sur le dessus de chaque etage
    for k in range(TIERS):
        t = k / (TIERS - 1)
        z = BASE_Z + (TOP - 3.2 - BASE_Z) * t
        r = min(cone_r(z) * 1.1 + 0.4, 5.95)
        h = 4.2 - 1.6 * t
        a.cone("Fir", r, h, (0, 0, z), seg=12, star=0.28, twist=k * 0.37)
        if k < TIERS - 1:
            a.cone("Snow", r * 0.55, h * 0.32, (0, 0, z + h * 0.42), seg=12, star=0.3, twist=k * 0.37 + 0.26, rtop=r * 0.18)
    a.cone("Fir", 0.9, 3.4, (0, 0, TOP - 3.4), seg=8, star=0.2)
    # guirlandes en spirale : 5 groupes du bas vers le haut, ampoules posees a la surface des branches
    turns, n = 6.0, 90
    zs, ze = BASE_Z + 0.6, TOP - 2.0
    for i in range(n):
        t = i / (n - 1)
        z = zs + (ze - zs) * t
        ang = 2 * math.pi * turns * t
        rr = surf_r(z) * 0.97 + 0.2
        g = min(int(t * 5), 4) + 1
        a.group = f"Garland{g}"
        a.box("Light", (0.34, 0.34, 0.42), (rr * math.cos(ang), rr * math.sin(ang), z), rot=(0, 0, ang + R(45)))
    a.group = None
    for g in range(5):
        z = zs + (ze - zs) * (g + 0.5) / 5
        markers[f"Garland_{g + 1}"] = ((0.0, 0.0, z), None)
    # boules de verre rouges et or (fixes) entre les guirlandes
    for i in range(22):
        t = (i + 0.5) / 22
        z = zs + 0.8 + (ze - zs - 1.6) * t
        ang = 2.39996 * i
        rr = surf_r(z) * 0.8 + 0.1
        a.ico("Red" if i % 2 else "Yellow", 0.32, (rr * math.cos(ang), rr * math.sin(ang), z), sub=1)
    # etoile au sommet (prisme a 10 branches, groupe Star)
    a.group = "Star"
    pts = []
    for k in range(10):
        ang = math.pi / 2 + k * math.pi / 5
        rad = 1.35 if k % 2 == 0 else 0.55
        pts.append((rad * math.cos(ang), rad * math.sin(ang)))
    sz = TOP + 1.2
    verts = [(x, -0.18, sz + y) for x, y in pts] + [(x, 0.18, sz + y) for x, y in pts]
    faces = [tuple(range(10)), tuple(range(19, 9, -1))] + [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)]
    a.faces("Light", verts, faces)
    a.faces("Light", verts, [tuple(reversed(f)) for f in faces])          # double face
    a.group = None
    a.cyl("Iron", 0.08, 1.0, (0, 0, TOP - 0.4), seg=6)
    markers["Star"] = ((0.0, 0.0, sz), None)
    # paquets au pied, sur le socle
    for i, (ang, s, key, rib) in enumerate(((0.4, 1.1, "Red", "Yellow"), (1.3, 0.8, "FabricBlue", "White"),
                                            (2.6, 1.0, "Cream", "Red"), (4.0, 0.9, "PaintFir", "Yellow"),
                                            (5.2, 1.2, "Red", "White"))):
        x, y = 4.3 * math.cos(ang), 4.3 * math.sin(ang)
        z0 = 1.3
        a.box(key, (s, s, s * 0.8), (x, y, z0 + s * 0.4), rot=(0, 0, ang))
        a.box(rib, (s + 0.04, 0.16, s * 0.8 + 0.04), (x, y, z0 + s * 0.4), rot=(0, 0, ang))
        a.box(rib, (0.16, s + 0.04, s * 0.8 + 0.04), (x, y, z0 + s * 0.4), rot=(0, 0, ang))
    V.anchor(a, *BOX)
    cols.add_c("Base", (0, 0, 0.6), (11.0, 11.0, 1.2))
    cols.add_c("Base45", (0, 0, 0.6), (11.0, 11.0, 1.2), rotz=R(45))
    cols.add_c("Trunk", (0, 0, 6.0), (2.4, 2.4, 10.0))
    return dict(cols=cols, markers=markers, expect=(12.0, 30.0, 12.0), attrs={"Lit": "false"},
                groups_doc=["Ampoules en 5 MeshParts du bas vers le haut : `MET_Village_Tree_Garland1_Light` … `_Garland5_Light` "
                            "(18 ampoules chacune, Neon #FFB65C). **Effet d'achat** : les allumer l'une après l'autre (0,3 s "
                            "d'écart), puis `MET_Village_Tree_Star_Light` ; avant l'achat, le code peut les passer en "
                            "SmoothPlastic sombre (sapin « éteint »). Attribut `Lit` à tenir par le code.",
                            "Repères `Garland_1` à `Garland_5` (axe du sapin, au milieu de chaque groupe) et `Star` : PointLight "
                            "chaudes (2 ou 3 au plus, budget de lumières du village §10).",
                            "Boules rouges et or, paquets au pied : décor fixe. Le socle octogonal sert de banc (collision)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 4.0, 7.0)
    lights = [o for o in objs if "_Garland" in o.name or "_Star_" in o.name]
    dark = V.simple_mat("M_BulbOff", "6B6255", 0.5)
    on = {o.name: o.data.materials[0] for o in lights}
    paths = []
    for tag, lit in (("eteint", False), ("allume", True)):
        for o in lights:
            o.data.materials[0] = on[o.name] if lit else dark
        paths += V.render_views(root, sc, (-6, -6, 0), (6, 6, 30), [(tag, (0.5, 1.0, 0.25), 40)],
                                os.path.join(mdir, "tree_tmp"), res=(560, 860), zoom=1.15)
    V.composite_row(paths, os.path.join(mdir, "tree_sheet.png"))
    return ["assets/models/village/tree_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Tree`, grand sapin à guirlandes, 12 × 12 × 30 studs, 2 500 "
           "triangles) et §3.1 plaque 12 (« Guirlandes qui s'allument de bas en haut, étoile au sommet »). Position `V_Tree` "
           "(−12 ; −206), cran 0.", "",
           "Contenu : socle octogonal de pierre (banc), tronc, 9 étages de branches enneigées, 90 ampoules en spirale réparties "
           "en 5 groupes du bas vers le haut, 22 boules rouges et or, étoile à 5 branches, 5 paquets au pied. La planche montre "
           "le sapin éteint et allumé."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates (aiguilles en matière Grass de la palette `Fir`) ; occlusion ambiante non cuite.",
            "Silhouette en cônes étoilés (comme les sapins du kit) : pas de branches détaillées une à une."])


V.run_pipeline(root, "model_village_tree.py", "tree", "Grand sapin illuminé du village (`MET_Village_Tree`)",
               [dict(name="MET_Village_Tree", builder=build, folder="Village", budget=2500, file="tree")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="grand sapin du village")
