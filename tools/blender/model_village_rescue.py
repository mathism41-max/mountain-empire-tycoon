# model_village_rescue.py : poste de secours du village (docs/design/VILLAGE.md v1.1, §3.1 plaque 6, §5.4, §9 ; DEC-063).
# Proprietaire : art-blender-artist. Batiment simple a un niveau, facade ROUGE (cle Red #C8282E, rouge signaletique des
# secours, Art Bible), pastille rouge a croix blanche sur le pan de toit cote rue (lisible du dessus), abri lateral avec
# traineau de secours (barquette) et brancard, porte a deux battants. Aucun texte : l'enseigne « Secours » est posee par le
# jeu sur le panneau vierge `_Sign`. Aucun logo reel (la croix est une croix grecque blanche generique, sans embleme officiel).
# Usage : blender --background --factory-startup --python tools/blender/model_village_rescue.py -- <racine> [--no-render]
# Repere (studs, Blender) : origine = centre de l'emprise 24 x 20, au sol ; facade vers +Y Blender = -Z Roblox.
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

X0, X1, YB, YF = -10.4, 4.4, -7.0, 3.4      # corps du poste (15,4 x 10,4)
EAVE, PITCH, OV, TH, SN = 10.0, 26.0, 1.1, 0.45, 0.7
SHED = (4.4, 10.8, -7.0, 3.4)              # abri : x0, x1, y0, y1
BOX = ((-12.0, -10.0, 0.0), (12.0, 10.0, 16.0))
CX, CY = (X0 + X1) / 2, (YB + YF) / 2


def roof_top(y):
    """Dessus de la neige du pan avant (y >= CY)."""
    p = R(PITCH)
    return EAVE + math.tan(p) * ((YF - YB) / 2 - (y - CY)) + (TH + SN) / math.cos(p)


def build(a):
    cols, markers = V.Cols(), {}
    # soubassement de pierre, murs peints en rouge, poteaux d'angle et bandeau blancs (lisibilite)
    a.bx("Stone", (X0 - 0.1, YB - 0.1, 0), (X1 + 0.1, YF + 0.1, 1.2))
    a.bx("Red", (X0, YB, 1.2), (X1, YF, EAVE))
    for x in (X0, X1):
        for y in (YB, YF):
            a.bx("White", (x - 0.3, y - 0.3, 1.2), (x + 0.3, y + 0.3, EAVE), bevel=0.03)
    a.bx("White", (X0 - 0.15, YF - 0.05, EAVE - 0.7), (X1 + 0.15, YF + 0.15, EAVE))
    # bardage vertical suggere : couvre-joints rouges sombres (Timber) espaces, cote rue seulement
    for i in range(9):
        x = X0 + 0.9 + i * (X1 - X0 - 1.8) / 8
        if abs(x - (-3.4)) < 3.2 or abs(x - (-8.6)) < 1.8 or abs(x - 1.6) < 1.6:
            continue
        V.fbox(a, "Timber", "F", YF, x - 0.09, x + 0.09, 0.0, 0.08, 1.2, EAVE - 0.7, grain="z")
    # toit a deux pans faitage selon X (egout cote rue : le pan avant porte la pastille), neige, glacons
    a.gable_roof(X1 - X0, YF - YB, EAVE, PITCH, overhang=OV, thick=TH, snow=SN, ridge_axis="X", cx=CX, cy=CY,
                 roof_key="Roof", snow_key="Snow", gable_key="Red")
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    V.icicles(a, X0 - OV + 0.4, X1 + OV - 0.4, YF + OV - 0.2, eave_z + 0.12, 9, hmax=1.2, seed=1)
    # pastille rouge a croix blanche, dans le plan du pan avant (groupe Cross : la croix « s'allume » au Neon)
    p = R(PITCH)
    y0 = CY + (YF - CY) * 0.55
    nrm = Vector((0, math.sin(p), math.cos(p)))
    c = Vector((CX, y0, roof_top(y0))) - nrm * 0.12
    a.cyl("Red", 3.3, 0.3, tuple(c), rot=(-p, 0, 0), seg=16)
    a.cyl("White", 3.55, 0.2, tuple(c - nrm * 0.05), rot=(-p, 0, 0), seg=16)                       # liseré blanc
    g = a.group
    a.group = "Cross"
    cc = c + nrm * 0.36
    a.box("White", (4.2, 1.3, 0.14), tuple(cc), rot=(-p, 0, 0))
    a.box("White", (1.3, 4.2, 0.14), tuple(cc), rot=(-p, 0, 0))
    a.group = g
    markers["Lights_Cross"] = (tuple(cc + nrm * 1.5), None)
    # porte a deux battants vitres, encadrement blanc, auvent ; fenetres a encadrement blanc
    dx = -3.4
    V.fbox(a, "White", "F", YF, dx - 2.6, dx + 2.6, 0.0, 0.18, 0.5, 7.8)
    for s0, s1 in ((dx - 2.3, dx - 0.04), (dx + 0.04, dx + 2.3)):
        V.fbox(a, "Timber", "F", YF, s0, s1, 0.18, 0.3, 0.5, 7.3, grain="z")
        V.fbox(a, "Glass", "F", YF, s0 + 0.4, s1 - 0.4, 0.3, 0.33, 4.2, 6.8)
        V.fbox(a, "Iron", "F", YF, (s0 + s1) / 2 + (0.7 if s0 > dx else -0.7) - 0.1, (s0 + s1) / 2 + (0.7 if s0 > dx else -0.7) + 0.1,
               0.3, 0.5, 3.0, 4.0)
    V.fbox(a, "Concrete", "F", YF, dx - 3.0, dx + 3.0, 0.0, 1.8, 0.0, 0.5, bevel=0.04)
    a.bx("Roof", (dx - 3.4, YF, 8.3), (dx + 3.4, YF + 2.0, 8.6))                                     # auvent
    a.bx("Snow", (dx - 3.35, YF + 0.05, 8.6), (dx + 3.35, YF + 1.95, 9.0), bevel=0.1, smooth=True)
    for s in (-1, 1):
        a.beam("Iron", (dx + s * 3.1, YF, 6.8), (dx + s * 3.1, YF + 1.9, 8.3), 0.12, 0.12)
    sc = V.sign_board(a, (dx, YF + 2.05, 9.55), 5.6, 1.0, t=0.2, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    for x in (-8.6, 1.6):
        V.window(a, "F", YF, x, 3.2, 2.4, 3.2, frame="White", sill="Stone")
    V.window(a, "L", X0, -1.8, 3.2, 2.4, 3.2, frame="White", sill="Stone")
    markers["Lights_1"] = (V.wall_lantern(a, "F", YF, dx + 3.4, 5.0), None)
    # abri lateral : appentis sur poteaux, traineau de secours (barquette) et brancard rangés dessous
    x0, x1, sy0, sy1 = SHED
    zh, zl = 8.6, 7.0
    for y in (sy0 + 0.3, sy1 - 0.4):
        a.bx("Timber", (x1 - 0.6, y - 0.3, 0), (x1, y + 0.3, zl), grain=(0, 0, 1))
    a.bx("Timber", (x0, sy0 - 0.2, zl - 0.5), (x1 + 0.2, sy0 + 0.3, zl), grain=(1, 0, 0))
    a.bx("WoodDark", (x0, sy0, 0), (x1, sy0 + 0.35, zl - 0.5), grain=(1, 0, 0))                       # fond de l'abri
    prof = [(x0, zh), (x1 + 0.7, zl - 0.3), (x1 + 0.7, zl), (x0, zh + 0.3)]
    a.prism_y("Roof", prof, sy0 - 0.5, sy1 + 0.8)
    profs = [(x0, zh + 0.3), (x1 + 0.65, zl), (x1 + 0.65, zl + 0.5), (x0, zh + 0.8)]
    a.prism_y("Snow", profs, sy0 - 0.45, sy1 + 0.75)
    V.icicles_y(a, sy0, sy1 + 0.4, x1 + 0.6, zl - 0.2, 5, hmax=1.0, seed=3)
    # barquette de secours rouge sur patins, couverture pliee, brancards
    bx, by = (x0 + x1) / 2 + 0.3, -1.2
    a.hull("Red", [(bx + sx * w, by + sy * l, z) for sx in (-1, 1) for sy in (-1, 1)
                   for (w, l, z) in ((0.75, 3.0, 0.25), (1.15, 3.5, 1.2))])
    a.bx("FabricCream", (bx - 0.8, by - 1.6, 1.0), (bx + 0.8, by + 0.6, 1.35), bevel=0.08)
    for sx in (-1, 1):
        a.beam("Iron", (bx + sx * 0.9, by + 3.4, 1.2), (bx + sx * 0.9, by + 5.6, 1.9), 0.1, 0.1)
        a.bx("Iron", (bx + sx * 0.7 - 0.06, by - 3.1, 0), (bx + sx * 0.7 + 0.06, by + 3.1, 0.25))
    # brancard pose contre le fond de l'abri (cadre d'acier, toile orange)
    for sx in (-1, 1):
        a.beam("Steel", (x0 + 1.2 + sx * 0.0 + (sx + 1) * 1.6, sy0 + 0.5, 0.0), (x0 + 1.2 + (sx + 1) * 1.6, sy0 + 1.2, 6.6), 0.14, 0.14)
    a.hull("Orange", [(x0 + 1.4 + dxx, sy0 + 0.55 + t * 0.7 + d, 0.6 + t * 5.6) for dxx in (0.0, 2.8) for t in (0.0, 1.0)
                      for d in (0.0, 0.08)])
    # paire de skis et batons du pisteur contre le mur, congeres
    for dxx, key in ((-0.17, "PisteRed"), (0.17, "PisteRed")):
        a.beam(key, (1.2 + dxx, YF + 1.0, 0.0), (1.2 + dxx * 0.7, YF + 0.3, 6.2), 0.3, 0.08)
    for c, s in (((X0 - 0.3, -3.0, 0), (1.0, 4.0, 0.9)), ((-4.0, YB - 0.4, 0), (6.0, 1.2, 1.0)), ((x1 - 0.3, 2.4, 0), (0.9, 1.4, 0.7))):
        V.drift(a, c, s, sub=1)
    markers["Door"] = ((dx, YF + 2.8, 0.0), (0, 1, 0))
    markers["Sled"] = ((bx, by, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (X0, YB, 0), (X1, YF, EAVE))
    cols.add("Step", (dx - 3.0, YF, 0), (dx + 3.0, YF + 1.8, 0.5))
    cols.add("ShedBack", (x0, sy0, 0), (x1, sy0 + 0.35, zl))
    cols.add("ShedPostF", (x1 - 0.6, sy1 - 0.7, 0), (x1, sy1 - 0.1, zl))
    cols.add("ShedPostB", (x1 - 0.6, sy0, 0), (x1, sy0 + 0.6, zl))
    cols.add("Sled", (bx - 1.15, by - 3.5, 0), (bx + 1.15, by + 3.5, 1.3))
    return dict(cols=cols, markers=markers, expect=(24.0, 16.0, 20.0), sleep_glass=False,
                attrs={"CrossLit": "false"},
                groups_doc=["Pastille : disque `MET_Village_Rescue_Red` (Ø 6,6 studs, liseré blanc) dans le plan du pan de toit "
                            "côté rue ; croix `MET_Village_Rescue_Cross_White` (4,2 × 4,2 studs, matière SmoothPlastic). "
                            "**« La croix s'allume »** : passer `_Cross_White` en `Material = Neon` (même couleur #F2F2EE) et "
                            "allumer une PointLight blanche sur `Lights_Cross` ; attribut `CrossLit` à tenir par le code.",
                            "Façade : murs `_Red` (#C8282E, SmoothPlastic, couleur plate : aucune texture PBR sur la peinture), "
                            "poteaux d'angle, bandeau et encadrements `_White`, couvre-joints `_Timber`.",
                            "`MET_Village_Rescue_Sign_WoodLight` : panneau vierge (5,6 × 1 studs) sur l'auvent, face vers −Z "
                            "(enseigne « Secours » posée par le jeu).",
                            "`Door` : point au sol devant la porte à deux battants (le pisteur sort et salue) ; `Sled` : "
                            "barquette sous l'abri ; `Lights_1` lanterne de la porte."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 2.5, 6.5)
    paths = V.render_views(root, sc, (-12, -10, 0), (12, 10, 15), [("front", (0.45, 1.0, 0.55), 38), ("top", (0.2, 0.6, 1.4), 38)],
                           os.path.join(mdir, "rescue_tmp"), res=(900, 720), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "rescue_sheet.png"))
    return ["assets/models/village/rescue_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` v1.1 §9 (`MET_Village_Rescue`, poste de secours, 24 × 20 studs, 3 000 "
           "triangles), §3.1 plaque 6 (« Pastille à croix blanche qui s'allume sur le toit rouge, un pisteur sort et salue ») et "
           "§5.4 ; DEC-063. Position `V_Rescue` (22 ; −290), cran 6. Aucun texte, aucun emblème officiel.", "",
           "Contenu : bâtiment à un niveau sur soubassement de pierre, murs peints en rouge signalétique, angles et encadrements "
           "blancs, toit à 26° enneigé (égout côté rue), pastille rouge à croix blanche dans le pan avant (lisible de la rue et "
           "du dessus), porte vitrée à deux battants sous un auvent, enseigne vierge, lanterne, appentis latéral avec barquette "
           "de secours rouge et brancard orange, skis du pisteur, congères. Hauteur 16 studs (bâtiment bas, comme demandé)."],
    sections=[("Lecture de la commande", [
        "- « Toit rouge » (§3.1) et « pastille à croix blanche sur le toit » (§9) : le toit reste enneigé comme tout le village ; "
        "le rouge lisible du dessus est la **pastille** (disque rouge de 6,6 studs cerclé de blanc) posée sur la neige du pan "
        "avant. Si le créateur veut un toit rouge déneigé, c'est un changement de clé (`roof_key`) et de neige dans le script."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Rouge et blanc en couleurs plates (SmoothPlastic) ; occlusion ambiante non cuite.",
            "Pas d'intérieur : vitres chaudes opaques."])


V.run_pipeline(root, "model_village_rescue.py", "rescue", "Poste de secours du village (`MET_Village_Rescue`)",
               [dict(name="MET_Village_Rescue", builder=build, folder="Village", budget=3000, file="rescue")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="poste de secours du village")
