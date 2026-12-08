# model_village_bandstand.py : kiosque a musique de la place du village (docs/design/VILLAGE.md §3.1 plaque 17, §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/77_place-du-village.jpg (kiosque octogonal de
# bois sur socle de pierre, toit enneige, lanternes) ; rien de copie, aucun texte.
# Usage : blender --background --factory-startup --python tools/blender/model_village_bandstand.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre de l'emprise 20 x 20, au sol ; marches (cote place) vers +Y Blender = -Z Roblox.
import bpy, sys, os, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

RB = 8.6                   # rayon (sommets) du socle octogonal
AP = RB * math.cos(R(22.5))  # apotheme
FZ = 2.0                   # dessus du plancher
RP = 7.3                   # rayon des poteaux
TOP = 10.6                 # haut des poteaux (sabliere)
RR = 9.9                   # rayon du toit (debord)
BOX = ((-10.0, -10.0, 0.0), (10.0, 10.0, 18.5))


def vert(r, k, z=0.0):
    t = R(22.5 + 45 * k)
    return Vector((r * math.cos(t), r * math.sin(t), z))


def build(a):
    cols, markers = V.Cols(), {}
    rot8 = (0, 0, R(22.5))
    # socle de pierre octogonal, couvertine, plancher de bois, marches cote place (+Y)
    a.cyl("Stone", RB, FZ - 0.3, (0, 0, 0), rot=rot8, seg=8, smooth=False)
    a.cyl("Concrete", RB + 0.25, 0.3, (0, 0, FZ - 0.3), rot=rot8, seg=8, smooth=False)
    a.cyl("WoodLight", RB - 0.2, 0.06, (0, 0, FZ), rot=rot8, seg=8, smooth=False)
    for k, (y1, z1) in enumerate(((AP + 1.95, 0.67), (AP + 1.3, 1.34))):
        a.bx("Concrete", (-2.6, AP - 0.3, z1 - 0.67), (2.6, y1, z1), bevel=0.04)
        a.bx("Snow", (-2.55, y1 - 0.5, z1), (-1.3, y1 - 0.05, z1 + 0.14), bevel=0.05, smooth=True)
    for k in (1, 3, 5, 7):                                                   # congeres contre le socle
        p = vert(RB + 0.3, k - 0.5)
        V.drift(a, (p.x, p.y, 0), (1.8, 1.8, 0.9), sub=1)
    # poteaux sur des de pierre, consoles courbes (2 segments), sabliere octogonale
    for k in range(8):
        p = vert(RP, k)
        a.box("Concrete", (0.95, 0.95, 0.6), (p.x, p.y, FZ + 0.3), rot=(0, 0, R(22.5 + 45 * k)))
        a.box("Timber", (0.6, 0.6, TOP - FZ - 0.6), (p.x, p.y, (TOP + FZ + 0.6) / 2), rot=(0, 0, R(22.5 + 45 * k)))
        for d in (-1, 1):
            q = vert(RP, k + d * 0.5)
            m = p.lerp(q, 0.42)
            a.beam("Timber", (p.x, p.y, TOP - 2.2), tuple(p.lerp(m, 0.55) + Vector((0, 0, TOP - 0.9))), 0.3, 0.3)
            a.beam("Timber", tuple(p.lerp(m, 0.55) + Vector((0, 0, TOP - 0.9))), (m.x, m.y, TOP - 0.4), 0.3, 0.3)
        q = vert(RP, k + 1)
        a.beam("Timber", (p.x, p.y, TOP - 0.2), (q.x, q.y, TOP - 0.2), 0.55, 0.6)
        cols.add_c(f"Post_{k + 1}", (p.x, p.y, (TOP + FZ) / 2), (0.6, 0.6, TOP - FZ), rotz=R(22.5 + 45 * k))
    # garde-corps entre les poteaux (ouvert cote marches : segment centre sur +Y, entre les sommets 1 et 2)
    for k in range(8):
        if k == 1:
            continue
        p, q = vert(RP, k, FZ), vert(RP, k + 1, FZ)
        for z, h in ((0.5, 0.25), (3.0, 0.3)):
            a.beam("WoodLight", (p.x, p.y, FZ + z), (q.x, q.y, FZ + z), 0.3, h)
        a.beam("Snow", (p.x, p.y, FZ + 3.22), (q.x, q.y, FZ + 3.22), 0.32, 0.14)
        d = q - p
        for i in range(1, 6):
            c = p + d * (i / 6)
            w = 0.5 if i % 2 else 0.3
            a.box("WoodLight", (w, 0.12, 2.4), (c.x, c.y, FZ + 1.85), rot=(0, 0, math.atan2(d.y, d.x)), grain=(0, 0, 1))
        m = (p + q) / 2
        cols.add_c(f"Rail_{k + 1}", (m.x, m.y, FZ + 1.7), (d.length, 0.4, 3.4), rotz=math.atan2(d.y, d.x))
    # toit octogonal : sous-face de bois, couverture, neige epaisse et bourrelet, chevrons, epi de faitage
    a.cone("WoodLight", RR - 0.2, 5.4, (0, 0, TOP + 0.1), seg=8, twist=R(22.5), smooth=False)
    a.cone("Roof", RR, 5.6, (0, 0, TOP + 0.35), seg=8, twist=R(22.5), smooth=False)
    a.cone("Snow", RR + 0.05, 5.7, (0, 0, TOP + 0.7), seg=8, twist=R(22.5), smooth=False)
    a.cyl("Snow", RR + 0.1, 0.5, (0, 0, TOP + 0.35), r2=RR - 0.5, rot=rot8, seg=8, smooth=True)
    for k in range(8):
        p = vert(RP, k, TOP + 0.1)
        a.beam("Timber", tuple(p), (0, 0, TOP + 4.0), 0.3, 0.35)
    V.icicles(a, -3.2, 3.2, RR * math.cos(R(22.5)) - 0.25, TOP + 0.3, 6, hmax=1.2, seed=1)
    V.icicles(a, -3.2, 3.2, -RR * math.cos(R(22.5)) + 0.25, TOP + 0.3, 6, hmax=1.2, seed=4)
    a.cyl("Iron", 0.12, 1.2, (0, 0, TOP + 5.6), seg=6)
    a.uvsphere("Iron", 0.42, (0, 0, TOP + 6.95), seg=8, rings=5)
    a.cone("Iron", 0.14, 0.7, (0, 0, TOP + 7.2), seg=6)
    # lanternes pendues sous la sabliere, aux 4 poteaux de la face avant et de l'arriere
    for i, k in enumerate((0, 2, 4, 6), start=1):
        p = vert(RP - 1.2, k + 0.5)
        a.cyl("Iron", 0.05, 1.0, (p.x, p.y, TOP - 1.0), seg=4, caps=False, smooth=False)
        markers[f"Lights_{i}"] = (V.lantern(a, (p.x, p.y, TOP - 2.55), s=0.9), None)
    # pupitres des musiciens (decor) et reperes des musiciens, source du son
    for i, ang in enumerate((-40.0, 0.0, 40.0), start=1):
        t = R(-90 + ang)
        c = Vector((3.6 * math.cos(t), 3.6 * math.sin(t), FZ))
        s = Vector((2.0 * math.cos(t), 2.0 * math.sin(t), FZ))
        a.cyl("Iron", 0.06, 3.0, tuple(s), seg=4, caps=False, smooth=False)
        a.box("Iron", (1.1, 0.06, 0.8), tuple(s + Vector((0, 0, 3.2))), rot=(R(-25), 0, t + R(-90)))
        markers[f"Musician_{i}"] = (tuple(c), tuple((s - c).normalized()))
    markers["Music"] = ((0.0, 0.0, FZ + 4.0), None)
    markers["Steps"] = ((0.0, AP + 3.0, 0.0), (0, -1, 0))
    V.anchor(a, *BOX)
    for i, ang in enumerate((0.0, 45.0, 90.0, 135.0), start=1):
        cols.add_c(f"Base_{i}", (0, 0, FZ / 2), (2 * AP, 2 * RB * math.sin(R(22.5)), FZ), rotz=R(ang))
    cols.add("Step_1", (-2.6, AP - 0.3, 0), (2.6, AP + 1.95, 0.67))
    cols.add("Step_2", (-2.6, AP - 0.3, 0), (2.6, AP + 1.3, 1.34))
    return dict(cols=cols, markers=markers, expect=(20.0, 18.5, 20.0),
                groups_doc=["Kiosque octogonal : socle de pierre (rayon 8,6 studs, plancher à 2 studs), 2 marches côté place, "
                            "8 poteaux sur dés de pierre avec consoles, garde-corps à planches découpées ouvert côté marches, toit "
                            "octogonal enneigé (débord à 9,9 studs), épi de faîtage en fer.",
                            "`Lights_1` à `Lights_4` : lanternes pendues sous la sablière (allumées, Neon #FFB65C) ; `Music` : "
                            "source du son au centre (« une musique douce démarre », portée ≤ 150 studs, §10) ; `Musician_1` à "
                            "`Musician_3` : places des musiciens devant les pupitres (PNJ posés facultatifs) ; `Steps` : pied des "
                            "marches.",
                            "Collisions : socle octogonal exact en 4 bandes (`Base_1` à `Base_4`), marches, poteaux, garde-corps ; "
                            "le toit n'a pas de collision (hors d'atteinte)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 2.5, 12.0)
    paths = V.render_views(root, sc, (-10, -10, 0), (10, 10, 18.5), [("front", (0.45, 1.0, 0.4), 38), ("high", (-0.6, 0.8, 1.1), 38)],
                           os.path.join(mdir, "bandstand_tmp"), res=(800, 720), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "bandstand_sheet.png"))
    return ["assets/models/village/bandstand_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Bandstand`, kiosque, 20 × 20 studs, 3 000 triangles) et §3.1 "
           "plaque 17 (« Le kiosque se pose, une musique douce démarre sur la place »). Position `V_Bandstand` (12 ; −230), "
           "cran 0 (marches vers −Z). Inspiration : planche 77 ; aucun texte, aucune marque."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Toit octogonal en facettes nettes (couverture) et neige lissée : à vérifier en qualité basse."])


V.run_pipeline(root, "model_village_bandstand.py", "bandstand", "Kiosque à musique du village (`MET_Village_Bandstand`)",
               [dict(name="MET_Village_Bandstand", builder=build, folder="Village", budget=3000, file="bandstand")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="kiosque du village")
