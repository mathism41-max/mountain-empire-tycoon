# model_village_igloo.py : village d'igloos, igloo (x5) et bar de glace (docs/design/VILLAGE.md §3.1 plaques 23 et 24, §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/40_village-igloos.jpg (blocs de neige appareilles,
# entree voutee eclairee, peaux, fenetre de glace) ; rien de copie, aucun texte.
# Usage : blender --background --factory-startup --python tools/blender/model_village_igloo.py -- <racine> [--no-render]
# Reperes (studs, Blender) : origine au sol au centre de l'emprise de chaque modele ; entree (igloo) et cote clients (bar)
#   vers +Y Blender = -Z Roblox. Igloo 10 x 6 x 10, bar 16 x 7 x 12 (boites portees par `_Anchor`).
# Disposition dans l'emprise V_Igloo (48 x 40) : table LAYOUT ci-dessous (etape 1 = igloos 1-3, etape 2 = bar + igloos 4-5).
import bpy, sys, os, math
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv

RD, HD, DCY = 4.2, 5.6, -0.7          # rayon et hauteur du dome, centre (y)
KZ = HD / RD
COURSES = (12, 11, 10, 8, 6)          # blocs par assise
IG_BOX = ((-5.0, -5.0, 0.0), (5.0, 5.0, 6.0))
BAR_BOX = ((-8.0, -6.0, 0.0), (8.0, 6.0, 7.0))
# disposition proposee (studs, repere de l'emprise V_Igloo, Blender : +Y = cote rue) : nom, etape, x, y, cap (deg)
LAYOUT = [("Igloo_1", 1, -15.0, -8.0, -28.0), ("Igloo_2", 1, 0.0, -12.0, 0.0), ("Igloo_3", 1, 15.0, -8.0, 28.0),
          ("IceBar", 2, 0.0, 7.0, 0.0), ("Igloo_4", 2, -17.0, 10.0, -15.0), ("Igloo_5", 2, 17.0, 10.0, 15.0)]


def dome_pt(theta, phi, r):
    return Vector((r * math.cos(phi) * math.cos(theta), DCY + r * math.cos(phi) * math.sin(theta), KZ * r * math.sin(phi)))


# ------------------------------------------------------------------------------------------------ igloo
def build_igloo(a):
    cols, markers = V.Cols(), {}
    a.keep_normals.add("Ice")                      # blocs = quads isoles, orientes a la main vers l'exterieur
    # dome de joints (neige a l'ombre) et blocs de glace appareilles en assises decalees
    a.uvsphere("SnowShade", RD, (0, DCY, 0), scale=(1, 1, KZ), seg=16, rings=10)
    phis = [R(x) for x in (0.0, 15.0, 29.0, 43.0, 57.0, 71.0)]
    g = R(1.1)
    verts, faces = [], []
    for c, n in enumerate(COURSES):
        p0, p1 = phis[c] + (0 if c == 0 else g), phis[c + 1] - g
        off = (0.5 if c % 2 else 0.0) * 2 * math.pi / n
        for i in range(n):
            t0 = off + 2 * math.pi * i / n + g / max(math.cos(p1), 0.3)
            t1 = off + 2 * math.pi * (i + 1) / n - g / max(math.cos(p1), 0.3)
            tc = ((t0 + t1) / 2) % (2 * math.pi)
            if c <= 2 and abs(tc - math.pi / 2) < R(32):                     # place de l'entree
                continue
            k = len(verts)
            verts += [tuple(dome_pt(t0, p0, RD + 0.07)), tuple(dome_pt(t1, p0, RD + 0.07)),
                      tuple(dome_pt(t1, p1, RD + 0.07)), tuple(dome_pt(t0, p1, RD + 0.07))]
            faces.append((k, k + 1, k + 2, k + 3))
    top = phis[-1] + g
    k = len(verts)
    verts += [tuple(dome_pt(2 * math.pi * i / 7, top, RD + 0.07)) for i in range(7)]
    faces.append(tuple(range(k, k + 7)))
    a.faces("Ice", verts, faces)
    # entree voutee en neige tassee, interieur eclaire, peau au sol
    prof = []
    for i in range(7):
        t = math.pi * i / 6
        prof.append((-1.95 * math.cos(t), 2.0 + 1.95 * math.sin(t)))
    prof = [(-1.95, 0.0)] + prof + [(1.95, 0.0), (1.25, 0.0)]
    for i in range(7):
        t = math.pi * (6 - i) / 6
        prof.append((-1.25 * math.cos(t), 2.0 + 1.25 * math.sin(t)))
    prof.append((-1.25, 0.0))
    a.prism_y("Snow", prof, 1.9, 4.9)
    a.bx("Glass", (-1.3, 2.25, 0.0), (1.3, 2.45, 3.3))
    a.bx("FabricCream", (-1.0, 2.5, 0.0), (1.0, 4.7, 0.08))
    # fenetre de glace sur le cote droit (lueur chaude)
    wp = dome_pt(0.0, R(24), RD - 0.1)
    a.box("Glass", (0.5, 1.1, 0.95), tuple(wp), rot=(0, R(-24), 0))
    a.box("Ice", (0.45, 1.35, 1.2), tuple(wp - Vector((0.08, 0, 0))), rot=(0, R(-24), 0))
    # congeres contre le dome
    for c, s in (((-3.3, -3.0, 0), (1.6, 1.4, 0.8)), ((2.8, -3.6, 0), (1.5, 1.2, 0.7))):
        V.drift(a, c, s, sub=1)
    markers["Lights_1"] = ((0.0, 3.4, 1.6), None)
    markers["Entry"] = ((0.0, 5.6, 0.0), (0, 1, 0))
    V.anchor(a, *IG_BOX)
    cols.add("Dome", (-3.4, DCY - 3.4, 0), (3.4, DCY + 3.4, 4.6))
    cols.add("DomeTop", (-2.4, DCY - 2.4, 4.6), (2.4, DCY + 2.4, 5.5))
    cols.add("TunnelL", (-1.95, 1.9, 0), (-1.25, 4.9, 3.6))
    cols.add("TunnelR", (1.25, 1.9, 0), (1.95, 4.9, 3.6))
    cols.add("TunnelTop", (-1.95, 1.9, 3.2), (1.95, 4.9, 3.95))
    return dict(cols=cols, markers=markers, expect=(10.0, 6.0, 10.0),
                groups_doc=["Dôme de 8,4 studs de diamètre et 5,6 de haut : 47 blocs de glace (clé `Ice`, posée par la finition) en "
                            "5 assises décalées sur un dôme de joints `SnowShade` ; entrée voûtée en neige tassée (3,9 × 3,9), "
                            "intérieur chaud (`_Glass` #FFB65C, allumé), peau claire au sol, fenêtre de glace éclairée côté +X.",
                            "`Lights_1` : dans l'entrée (PointLight chaude) ; `Entry` : devant l'entrée, tourné vers l'extérieur. "
                            "L'entrée se traverse (collisions séparées : murs et linteau du tunnel), l'intérieur est fermé.",
                            "« Trois igloos se montent bloc par bloc » : les blocs forment une seule pièce `_Ice` ; l'effet "
                            "peut faire monter la pièce (ou la passer de Transparency 1 à 0) après le dôme de joints."])


# ------------------------------------------------------------------------------------------------ bar de glace
def ice_course(a, x0, x1, y0, y1, z0, h, n, offset):
    """Assise de blocs de glace de x0 a x1 (joints de 0,08), decalee d'un demi-bloc si offset."""
    w = (x1 - x0) / n
    xs = [x0] + [x0 + w * (i + (0.5 if offset else 0.0)) for i in range(1, n + (1 if offset else 0))] + [x1]
    xs = sorted(set(round(x, 4) for x in xs if x0 <= x <= x1))
    for xa, xb in zip(xs[:-1], xs[1:]):
        a.bx("Ice", (xa + 0.04, y0, z0 + 0.04), (xb - 0.04, y1, z0 + h - 0.04))


def build_icebar(a):
    cols, markers = V.Cols(), {}
    Z0 = 0.3
    a.bx("SnowPack", (-7.8, -5.8, 0), (7.8, 5.8, Z0), bevel=0.12, smooth=True)
    # mur du fond en blocs de glace (4 assises), joints de neige, chapeau de neige
    a.bx("SnowShade", (-6.95, -5.3, Z0), (6.95, -4.7, Z0 + 6.0))
    for c in range(4):
        ice_course(a, -7.0, 7.0, -5.6, -4.4, Z0 + c * 1.5, 1.5, 5, c % 2 == 1)
    a.bx("Snow", (-7.1, -5.7, Z0 + 6.0), (7.1, -4.3, Z0 + 6.35), bevel=0.12, smooth=True)
    # etageres de glace eclairees par dessous (lueur bleutee) et bouteilles
    g = a.group
    for z in (Z0 + 3.1, Z0 + 4.5):
        a.bx("Ice", (-5.0, -4.4, z), (5.0, -3.6, z + 0.25))
        a.group = "BarGlow"
        a.bx("Glow", (-4.8, -4.3, z - 0.1), (4.8, -3.7, z))
        a.group = g
        for i in range(3):
            x = -3.6 + i * 3.6 + (0.6 if z > 4 else 0.0)
            a.cyl("GlassDark", 0.2, 0.75, (x, -4.0, z + 0.25), seg=6)
    # comptoir en blocs de glace, plateau, lueur bleutee en pied et sous le plateau
    a.bx("SnowShade", (-5.45, -0.95, Z0), (5.45, 0.55, Z0 + 3.2))
    for c in range(2):
        ice_course(a, -5.5, 5.5, -1.0, 0.6, Z0 + c * 1.6, 1.6, 4, c == 1)
    a.bx("Ice", (-5.8, -1.2, Z0 + 3.2), (5.8, 0.95, Z0 + 3.55))
    a.group = "BarGlow"
    a.bx("Glow", (-5.6, 0.6, Z0 + 3.0), (5.6, 0.7, Z0 + 3.18))
    a.bx("Glow", (-5.4, 0.6, Z0), (5.4, 0.68, Z0 + 0.16))
    a.group = g
    for x in (-2.8, 0.4, 3.1):
        a.cyl("Ice", 0.2, 0.5, (x, 0.2, Z0 + 3.55), r2=0.24, seg=6)
    # tabourets de glace a peau (Seat_1 a Seat_4), bancs lateraux couverts de peaux (Seat_5 a Seat_8)
    n = 1
    for x in (-3.9, -1.3, 1.3, 3.9):
        a.cyl("Ice", 0.7, 2.0, (x, 2.3, Z0), r2=0.6, seg=8)
        a.cyl("FabricCream", 0.75, 0.22, (x, 2.3, Z0 + 2.0), seg=8)
        markers[f"Seat_{n}"] = ((x, 2.3, Z0 + 2.25), (0, -1, 0))
        cols.add_c(f"Stool_{n}", (x, 2.3, Z0 + 1.1), (1.4, 1.4, 2.2))
        n += 1
    for sx in (-1, 1):
        xi, xo = sx * 6.0, sx * 7.4
        a.bx("Ice", (min(xi, xo), -2.6, Z0), (max(xi, xo), 3.4, Z0 + 1.6))
        a.bx("WoolBrown", (min(xi, xo) - 0.08, -2.3, Z0 + 1.6), (max(xi, xo) + 0.08, 3.1, Z0 + 1.75))
        a.bx("WoolBrown", (xi - 0.12 if sx > 0 else xi + 0.02, -2.0, Z0 + 0.9), (xi - 0.02 if sx > 0 else xi + 0.12, 2.8, Z0 + 1.7))
        for y in (-1.0, 1.8):
            markers[f"Seat_{n}"] = ((sx * 6.7, y, Z0 + 1.8), (-sx, 0, 0))
            n += 1
        cols.add(f"Bench{'R' if sx > 0 else 'L'}", (min(xi, xo), -2.6, 0), (max(xi, xo), 3.4, Z0 + 1.75))
    # deux lanternes sur poteaux aux coins avant (lumiere chaude), lumiere bleue du bar
    for i, sx in enumerate((-1, 1), start=2):
        x, y = sx * 7.1, 5.0
        a.bx("Timber", (x - 0.2, y - 0.2, Z0), (x + 0.2, y + 0.2, Z0 + 4.9), grain=(0, 0, 1))
        a.cone("Snow", 0.3, 0.3, (x, y, Z0 + 4.9 + 1.4), seg=6)
        markers[f"Lights_{i}"] = (V.lantern(a, (x, y, Z0 + 4.9), s=0.9), None)
        cols.add_c(f"Lantern_{i}", (x, y, (Z0 + 4.9) / 2), (0.4, 0.4, Z0 + 4.9))
    markers["Lights_1"] = ((0.0, 1.4, Z0 + 2.0), None)
    markers["Server"] = ((0.0, -2.4, Z0), (0, 1, 0))
    V.anchor(a, *BAR_BOX)
    cols.add("Floor", (-7.8, -5.8, 0), (7.8, 5.8, Z0))
    cols.add("Wall", (-7.0, -5.6, Z0), (7.0, -4.4, Z0 + 6.35))
    cols.add("Counter", (-5.8, -1.2, Z0), (5.8, 0.95, Z0 + 3.55))
    return dict(cols=cols, markers=markers, expect=(16.0, 7.0, 12.0),
                groups_doc=["Bar de glace : plancher de neige damée, mur du fond en 4 assises de blocs de glace (joints de neige), "
                            "étagères de glace et bouteilles, comptoir en blocs avec plateau de glace, 4 tabourets de glace à "
                            "peau claire, 2 bancs de glace couverts de peaux brunes, 2 lanternes sur poteaux.",
                            "« Bar de glace bleuté qui s'allume » : `MET_Village_IceBar_BarGlow_Glow` (Neon #6FD0FF, clé de la "
                            "charte déjà dans la palette) sous les étagères, sous le plateau et au pied du comptoir, une pièce : "
                            "l'allumer d'un coup ; `Lights_1` : PointLight bleutée devant le comptoir ; `Lights_2`, `Lights_3` "
                            "lanternes chaudes des poteaux.",
                            "`Seat_1` à `Seat_4` : tabourets (face au comptoir) ; `Seat_5` à `Seat_8` : bancs à peaux (« clients "
                            "assis sur les peaux ») ; `Server` : derrière le comptoir, tourné vers les clients."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    ig, bar = built[0]["objs"], built[1]["objs"]
    V.apply_preview_materials(root, ig + bar)
    ice = V.simple_mat("M_Ice_preview", "B4D7EC", 0.12)
    for o in ig + bar:
        if o.name.endswith("_Ice"):
            o.data.materials[0] = ice
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    paths = []
    # 1) igloo seul et bar seul, cote entree ; 2) disposition des deux etapes dans l'emprise 48 x 40
    for o in bar:
        o.hide_render = True
    pp = V.person(extra, 2.6, 6.2)
    paths += V.render_views(root, sc, (-5, -5, 0), (5, 6, 6), [("igloo", (0.55, 1.0, 0.45), 40)],
                            os.path.join(mdir, "igloo_tmp"), res=(760, 620), zoom=1.2)
    for o in bar:
        o.hide_render = False
    for o in ig + pp:
        o.hide_render = True
    paths += V.render_views(root, sc, (-8, -6, 0), (8, 6, 7), [("bar", (0.45, 1.0, 0.55), 40)],
                            os.path.join(mdir, "igloo_tmp"), res=(760, 620), zoom=1.2)
    copies = []
    for nm, st, x, y, cap in LAYOUT:
        src = bar if nm == "IceBar" else ig
        for o in src:
            c = o.copy()
            c.matrix_world = K.mat4((x * V.U, y * V.U, 0.0), (0, 0, R(cap))) @ o.matrix_world
            extra.objects.link(c)
            c.hide_render = False
            copies.append((st, c))
    for o in ig + bar:
        o.hide_render = True
    for tag, smax in (("etape1", 1), ("etape2", 2)):
        for st, c in copies:
            c.hide_render = st > smax
        paths += V.render_views(root, sc, (-24, -20, 0), (24, 20, 6), [(tag, (0.3, 1.0, 0.95), 40)],
                                os.path.join(mdir, "igloo_tmp"), res=(760, 620), zoom=1.25)
    V.composite_row(paths, os.path.join(mdir, "igloo_sheet.png"))
    for _, c in copies:
        bpy.data.objects.remove(c, do_unlink=True)
    for o in ig + bar:
        o.hide_render = False
    return ["assets/models/village/igloo_sheet.png"]


def layout_lines():
    L = ["Repère de l'emprise `V_Igloo_A` / `_B` (48 × 40 studs, centre au sol, côté rue = −Z Roblox, comme les autres "
         "bâtiments) ; `CFrame` relatif au pivot de l'emprise, prêt pour `PivotTo(empriseCFrame * cf)`.", "",
         "| Copie | Étape (plaque) | Modèle | Position Roblox (x ; z, studs) | Cap | CFrame relatif |", "|---|---|---|---|---|---|"]
    for nm, st, x, y, cap in LAYOUT:
        model = "MET_Village_IceBar" if nm == "IceBar" else "MET_Village_Igloo"
        cf = V.rb_cf((x, y, 0.0), Matrix.Rotation(R(cap), 3, "Z"))
        L.append(f"| {nm} | {st} ({23 if st == 1 else 24}) | `{model}` | ({V.fr(x, 1)} ; {V.fr(-y, 1)}) | {V.fr(cap, 0)}° | "
                 f"`CFrame.new({cf})` |")
    L += ["", "Les 3 igloos de l'étape 1 forment un arc au fond de l'emprise, entrées tournées vers le centre ; l'étape 2 "
          "ajoute le bar au centre (comptoir côté rue) et 2 igloos de part et d'autre. Rien ne se chevauche (planche, vues 3 et 4)."]
    return L


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Igloo` 10 × 10 studs, 600 triangles, 5 exemplaires ; "
           "`MET_Village_IceBar` 16 × 12, 1 500 triangles) et §3.1 plaques 23 (« Trois igloos se montent bloc par bloc, entrées "
           "éclairées ») et 24 (« Bar de glace bleuté qui s'allume, deux igloos de plus, clients assis sur les peaux »). "
           "Emprise `V_Igloo_A` (−140 ; −255) cran 18 / `V_Igloo_B` (140 ; −255) cran 6, 48 × 40. Inspiration : planche 40 ; "
           "aucun texte (pas de panneau « Village d'igloos »).", "",
           "Planche : l'igloo, le bar, puis la disposition proposée des étapes 1 et 2 dans l'emprise (vue haute)."],
    sections=[("Disposition proposée dans l'emprise (pour le Lead)", layout_lines())],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Glace en couleur plate (matière Roblox Ice, clé `Ice` posée par la finition), sans texture ; les joints des blocs "
            "sont de la géométrie (dôme `SnowShade` visible entre les blocs). À vérifier en qualité basse.",
            "Les blocs de l'igloo sont des faces simples orientées vers l'extérieur : l'intérieur du dôme n'est pas modélisé "
            "(on ne voit que l'entrée éclairée).",
            "Le bar n'a pas de toit (bar de plein air, comme la planche 40)."])


V.run_pipeline(root, "model_village_igloo.py", "igloo", "Village d'igloos (`MET_Village_Igloo`, `MET_Village_IceBar`)",
               [dict(name="MET_Village_Igloo", builder=build_igloo, folder="Village", budget=600, file="igloo"),
                dict(name="MET_Village_IceBar", builder=build_icebar, folder="Village", budget=1500, file="icebar")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="village d'igloos")
