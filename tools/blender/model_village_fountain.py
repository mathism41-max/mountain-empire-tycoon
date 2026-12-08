# model_village_fountain.py : fontaine gelee de la place du village (docs/design/VILLAGE.md §3.1 plaque 7, §9). Proprietaire :
# art-blender-artist. Inspiration : fontaines de village alpines en pierre (bassin octogonal, fut central, vasque) ; rien de
# copie. « L'eau gele en stalactites » : les stalactites et les coulees de glace sont dans le groupe `Frozen` (le code peut les
# faire pousser a l'achat) ; la glace du bassin est a part.
# Usage : blender --background --factory-startup --python tools/blender/model_village_fountain.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre du bassin, au sol ; cran 0 (aucune facade : la fontaine est symetrique).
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

RB = 6.6            # rayon du bassin (au plat des faces)
OCT = R(22.5)       # octogone a plats alignes sur les axes
BOX = ((-8.0, -8.0, 0.0), (8.0, 8.0, 10.0))


def octo(a, key, r_flat, h, z, seg=8, **kw):
    """Prisme octogonal (plats alignes sur X et Y) ; r_flat = rayon au plat."""
    a.cyl(key, r_flat / math.cos(math.pi / seg), h, (0, 0, z), rot=(0, 0, OCT), seg=seg, smooth=False, **kw)


def octo_ring(a, key, r_out, width, h, z, **kw):
    """Margelle octogonale creuse : 8 blocs le long des cotes (r_out = rayon exterieur au plat)."""
    L = 2 * r_out * math.tan(math.pi / 8)
    for k in range(8):
        t = k * math.pi / 4
        rc = r_out - width / 2
        a.box(key, (width, L, h), (rc * math.cos(t), rc * math.sin(t), z + h / 2), rot=(0, 0, t), **kw)


def ring_icicles(a, r, z, n, hmin, hmax, seed, w=0.22):
    for i in range(n):
        t = 2 * math.pi * (i + 0.3 * math.sin(i * 3.7 + seed)) / n
        h = hmin + (hmax - hmin) * abs(math.sin(5.3 * i + seed))
        a.cone("Ice", w * (0.8 + 0.4 * abs(math.cos(i + seed))), h, (r * math.cos(t), r * math.sin(t), z), rot=(R(180), 0, 0),
               seg=5, smooth=True)


def build(a):
    cols, markers = V.Cols(), {}
    # bassin octogonal : marche de pierre, cuve, margelle de pierre de taille enneigee
    octo(a, "Concrete", RB + 0.9, 0.35, 0.0)
    octo(a, "Stone", RB, 1.9, 0.35)
    octo_ring(a, "Concrete", RB + 0.35, 1.05, 0.45, 2.25)
    octo_ring(a, "Snow", RB + 0.22, 0.8, 0.2, 2.7, bevel=0.06, smooth=True)
    octo(a, "Ice", RB - 0.6, 0.1, 2.2)                                                         # eau gelee (sous la margelle)
    # fut central, vasque intermediaire, colonne, vasque haute, pomme de pin
    octo(a, "Stone", 1.0, 2.8, 2.4)
    a.cyl("Concrete", 1.3, 0.5, (0, 0, 5.1), seg=8, r2=2.6)
    a.cyl("Concrete", 2.6, 0.35, (0, 0, 5.6), seg=12)
    a.cyl("Ice", 2.3, 0.1, (0, 0, 5.92), seg=12)
    a.cyl("Stone", 0.5, 2.0, (0, 0, 5.95), seg=8)
    a.cyl("Concrete", 0.6, 0.35, (0, 0, 7.95), seg=8, r2=1.2)
    a.cyl("Concrete", 1.2, 0.25, (0, 0, 8.3), seg=10)
    a.cone("Concrete", 0.45, 1.0, (0, 0, 8.55), seg=8)
    a.cyl("Snow", 1.05, 0.18, (0, 0, 8.52), seg=10)
    # quatre goulots de bronze (fer) sur le fut, sous la vasque
    for k in range(4):
        t = k * math.pi / 2
        a.beam("Iron", (1.0 * math.cos(t), 1.0 * math.sin(t), 4.2), (1.7 * math.cos(t), 1.7 * math.sin(t), 4.0), 0.22, 0.22)
    # glace : stalactites sous les vasques, coulees figees des goulots, monticules dans le bassin
    g = a.group
    a.group = "Frozen"
    ring_icicles(a, 2.45, 5.6, 14, 0.9, 2.6, 0.0)
    ring_icicles(a, 1.12, 8.3, 8, 0.5, 1.3, 1.0, w=0.16)
    for k in range(4):
        t = k * math.pi / 2
        x, y = 1.85 * math.cos(t), 1.85 * math.sin(t)
        a.cyl("Ice", 0.22, 1.9, (x, y, 2.35), seg=6, r2=0.12)                                  # filet d'eau fige
        a.ico("Ice", 1.0, (x * 1.1, y * 1.1, 2.35), scale=(0.9, 0.9, 0.45), sub=1)               # monticule
    ring_icicles(a, RB + 0.3, 2.25, 16, 0.3, 0.9, 2.0, w=0.14)                                  # glacons de la margelle
    a.group = g
    # quatre bornes-lanternes aux angles (diagonales), a 1 stud du bassin
    for i, k in enumerate(range(4), start=1):
        t = math.pi / 4 + k * math.pi / 2
        x, y = 8.9 * math.cos(t), 8.9 * math.sin(t)
        a.bx("Concrete", (x - 0.35, y - 0.35, 0), (x + 0.35, y + 0.35, 0.3))
        a.cyl("Iron", 0.12, 2.4, (x, y, 0.3), seg=6)
        markers[f"Lights_{i}"] = (V.lantern(a, (x, y, 2.7), s=0.7), None)
        cols.add_c(f"Lamp_{i}", (x, y, 1.6), (0.7, 0.7, 3.2))
    # neige poudree au pied
    for k in range(4):
        t = k * math.pi / 2 + 0.3
        V.drift(a, (7.4 * math.cos(t), 7.4 * math.sin(t), 0.0), (0.6, 0.6, 0.45), sub=1)
    markers["Top"] = ((0.0, 0.0, 9.6), None)
    markers["Steam"] = ((0.0, 0.0, 6.1), None)
    V.anchor(a, *BOX)
    # collisions : bassin octogonal = deux boites croisees a 45 deg (on ne marche pas dans le bassin), fut
    cols.add_c("BasinA", (0, 0, 1.45), (2 * RB + 0.7, 2 * RB + 0.7 - 5.6, 2.9))
    cols.add_c("BasinB", (0, 0, 1.45), (2 * RB + 0.7 - 5.6, 2 * RB + 0.7, 2.9))
    cols.add_c("BasinC", (0, 0, 1.45), (2 * RB + 0.7 - 2.0, 2 * RB + 0.7 - 2.0, 2.9), rotz=R(45))
    cols.add_c("Column", (0, 0, 5.0), (2.0, 2.0, 10.0))
    return dict(cols=cols, markers=markers, expect=(16.0, 10.0, 16.0),
                groups_doc=["`MET_Village_Fountain_Frozen_Ice` : stalactites, coulées figées des quatre goulots, monticules et "
                            "glaçons de la margelle (une pièce). **Effet d'achat** « l'eau gèle en stalactites » : faire passer "
                            "cette pièce de Transparency 1 à 0 (fondu 0,6 s), ou de `Size` × 0,2 à × 1 depuis le haut ; la glace "
                            "des vasques et du bassin (`MET_Village_Fountain_Ice`) reste visible.",
                            "Clé `Ice` (#B4D7EC, matière Ice) posée par le script de finition (table EXTRA).",
                            "`Lights_1` à `Lights_4` : bornes-lanternes aux angles ; `Top` : sommet (étincelle, flocons) ; "
                            "`Steam` : sur la vasque (brume froide facultative)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 4.5, 8.5)
    paths = V.render_views(root, sc, (-8, -8, 0), (8, 8, 10), [("front", (0.5, 1.0, 0.45), 38), ("close", (-0.7, 0.8, 0.2), 50)],
                           os.path.join(mdir, "fountain_tmp"), res=(900, 720), zoom=1.25)
    V.composite_row(paths, os.path.join(mdir, "fountain_sheet.png"))
    return ["assets/models/village/fountain_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Fountain`, fontaine gelée, 16 × 16 studs, 2 500 triangles) et "
           "§3.1 plaque 7 (« L'eau gèle en stalactites, la place prend vie »). Position `V_Fountain` (0 ; −218), cran 0.", "",
           "Contenu : bassin octogonal de pierre sur marche, margelle de pierre de taille enneigée, eau gelée, fût central à "
           "quatre goulots de fer, vasque intermédiaire et vasque haute en pierre de taille, pomme de pin, stalactites et "
           "coulées de glace (groupe `Frozen`), quatre bornes-lanternes aux angles, neige au pied."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Glace en matière Roblox Ice (couleur plate, reflets du moteur) ; à vérifier en qualité basse, où la glace peut "
            "paraître mate : si c'est le cas, passer `Ice` en Glass avec Transparency 0,2 dans le script de finition."])


V.run_pipeline(root, "model_village_fountain.py", "fountain", "Fontaine gelée du village (`MET_Village_Fountain`)",
               [dict(name="MET_Village_Fountain", builder=build, folder="Village", budget=2500, file="fountain")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="fontaine gelée du village")
