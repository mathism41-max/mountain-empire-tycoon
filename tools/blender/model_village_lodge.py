# model_village_lodge.py : chalet d'hotes du village (docs/design/VILLAGE.md §3.1 plaques 4, 9, 14 ; §9).
# Proprietaire : art-blender-artist. Inspiration : assets/references/objets/45_hotel-standard.jpg (rez de pierre, etage en
# bois, balcon filant, pignon sur rue) et 77 ; rien de copie, aucun texte.
# Usage : blender --background --factory-startup --python tools/blender/model_village_lodge.py -- <racine> [--no-render]
#
# Effet d'achat « volets qui s'ouvrent, fumee, lumiere » : les volets existent en DEUX groupes nommes,
#   MET_Village_Lodge_ShuttersClosed_WoodDark (fermes) et MET_Village_Lodge_ShuttersOpen_WoodDark (ouverts, rabattus) ;
#   la finition cache le groupe Open et eteint les vitres `_Glass` (etat « endormi ») ; le code bascule.
# Repere (studs, Blender) : origine = centre de l'emprise 24 x 24, au sol ; facade vers +Y Blender = -Z Roblox.
# Repere `_Anchor` aux coins de la boite 24 x 28 x 24 : le pivot de FinishImport tombe au centre de l'emprise.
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

BX, YB, YF = 10.0, -8.0, 7.0
GF, EAVE, PITCH, OV = 9.0, 17.0, 35.0, 1.2
GABLE_F = 9.1                       # le pignon avance au-dessus du balcon
BAL = (-8.8, 8.8, 10.0, 9.3)        # balcon : x0, x1, y avant, dessus des solives
BOX = ((-12.0, -12.0, 0.0), (12.0, 12.0, 28.0))
SH = ("ShuttersClosed", "ShuttersOpen")
CHIM = (5.0, -4.0)


def roof_z(x):
    return EAVE + math.tan(R(PITCH)) * (BX - abs(x))


def balcony(a, cols):
    x0, x1, yf, zt = BAL
    a.bx("WoodLight", (x0, YF, zt), (x1, yf, zt + 0.45), grain=(1, 0, 0))                       # platelage
    for x in (-7.0, -2.4, 2.4, 7.0):                                                              # consoles
        a.bx("Timber", (x - 0.3, YF, zt - 0.6), (x + 0.3, yf - 0.2, zt), grain=(0, 1, 0))
        a.beam("Timber", (x, YF, zt - 2.6), (x, yf - 1.0, zt - 0.3), 0.5, 0.5)
    top = zt + 3.2
    a.bx("WoodLight", (x0, yf - 0.3, zt + 0.45), (x1, yf, zt + 0.8), grain=(1, 0, 0))            # lisse basse
    a.bx("WoodLight", (x0 - 0.1, yf - 0.4, top), (x1 + 0.1, yf + 0.05, top + 0.35), grain=(1, 0, 0))  # main courante
    a.bx("Snow", (x0, yf - 0.38, top + 0.35), (x1, yf + 0.03, top + 0.55), bevel=0.08, smooth=True)
    for s, x in ((-1, x0), (1, x1)):
        a.bx("WoodLight", (x - 0.2, YF, top), (x + 0.2, yf, top + 0.35), grain=(0, 1, 0))
        a.bx("WoodLight", (x - 0.15, YF, zt + 0.45), (x + 0.15, yf, zt + 0.8), grain=(0, 1, 0))
        for y in (YF + 0.75, YF + 1.65, YF + 2.5):
            a.bx("WoodLight", (x - 0.08, y - 0.3, zt + 0.8), (x + 0.08, y + 0.3, top), grain=(0, 0, 1))
        a.bx("Timber", (x - 0.25, yf - 0.4, zt - 0.6), (x + 0.25, yf, top + 0.35), grain=(0, 0, 1))
    # balustres decoupees (alternance large / etroite, comme les balcons savoyards)
    n = 17
    for i in range(n):
        x = x0 + 0.6 + (x1 - x0 - 1.2) * i / (n - 1)
        w = 0.62 if i % 2 == 0 else 0.36
        a.bx("WoodLight", (x - w / 2, yf - 0.28, zt + 0.8), (x + w / 2, yf - 0.12, top), grain=(0, 0, 1))
    a.bx("Snow", (x0 + 0.1, yf - 0.6, zt + 0.45), (x1 - 0.1, yf - 0.32, zt + 0.62), bevel=0.06, smooth=True)
    cols.add("BalconyDeck", (x0, YF, zt), (x1, yf, zt + 0.45))
    cols.add("BalconyRail", (x0, yf - 0.4, zt + 0.45), (x1, yf, top + 0.35))


def build(a):
    cols, markers = V.Cols(), {}
    # rez de pierre, etage en madriers, poteaux d'angle, ceinture
    a.bx("Stone", (-BX, YB, 0), (BX, YF, GF))
    a.bx("Concrete", (-BX - 0.15, YB - 0.15, 0), (BX + 0.15, YF + 0.15, 0.6))
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.4, y - 0.4, GF), (x + 0.4, y + 0.4, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, GF - 0.25), (BX + 0.2, y1, GF + 0.3))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, GF - 0.25), (x1, YF + 0.2, GF + 0.3), grain=(0, 1, 0))
    # toit : faitage selon Y, pignon sur rue avancant au-dessus du balcon
    depth = GABLE_F - YB
    cy = (GABLE_F + YB) / 2
    a.gable_roof(2 * BX, depth + 0.02, EAVE, PITCH, overhang=OV, thick=0.55, snow=0.85, ridge_axis="Y", cx=0.0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    yfr = cy + depth / 2 + OV
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    for s in (-1, 1):
        a.beam("Timber", (s * (BX + OV), yfr - 0.15, eave_z + 0.2), (0, yfr - 0.15, roof_z(0) + 0.2), 0.3, 0.65)
        V.icicles_y(a, cy - depth / 2 - OV + 0.4, yfr - 0.4, s * (BX + OV - 0.25), eave_z + 0.15, 10, hmax=1.4, seed=s)
    # pannes apparentes sous le pignon avance (lisibles depuis la rue)
    for x in (-6.0, 0.0, 6.0):
        z = roof_z(x) - 0.05
        a.bx("Timber", (x - 0.35, YF, z - 0.7), (x + 0.35, yfr - 0.2, z), grain=(0, 1, 0))
    balcony(a, cols)
    # facade : porte, 2 fenetres a volets au rez ; porte-fenetre et 2 fenetres a volets a l'etage ; fenetre du pignon
    V.door(a, "F", YF, 0.0, 3.2, 7.0, z0=0.6, leaf="Timber", frame="WoodLight")
    for x in (-5.6, 5.6):
        V.window(a, "F", YF, x, 3.0, 2.6, 3.2, frame="WoodLight", shutters=SH)
        V.window(a, "F", YF, x, 11.2, 2.4, 3.0, frame="WoodLight", shutters=SH)
    V.window(a, "F", YF, 0.0, 9.95, 2.6, 5.0, frame="WoodLight", cross=True)
    V.window(a, "F", GABLE_F, 0.0, 18.8, 2.2, 2.4, frame="Timber")
    # cotes : fenetre du rez, deux fenetres a volets a l'etage
    for face, plane in (("R", BX), ("L", -BX)):
        V.window(a, face, plane, -2.5, 3.2, 2.4, 3.0, frame="WoodLight")
        for s in (-4.0, 2.2):
            V.window(a, face, plane, s, 11.2, 2.2, 3.0, frame="WoodLight", shutters=SH)
    # cheminee, lanterne (vitres pilotees comme les fenetres), skis contre le mur, bois de chauffage
    smoke = V.chimney(a, CHIM[0], CHIM[1], roof_z(CHIM[0]) - 1.0, 25.4, w=2.2)
    markers["Smoke_1"] = (smoke, None)
    bulb = V.wall_lantern(a, "F", YF, 2.3, 4.6, key="Glass")
    markers["Lights_1"] = (bulb, None)
    markers["Lights_2"] = ((0.0, YF + 0.6, 12.4), None)
    markers["Lights_3"] = ((0.0, GABLE_F + 0.6, 20.0), None)
    markers["Door"] = ((0.0, YF + 2.2, 0.0), (0, 1, 0))
    for i, (x, key) in enumerate(((-3.2, "PisteBlue"), (-3.9, "Red"))):
        for dx in (-0.17, 0.17):
            a.beam(key, (x + dx, YF + 1.1, 0.0), (x + dx * 0.7, YF + 0.35, 6.2), 0.3, 0.08)
    V.firewood(a, -BX - 0.75, -2.5, 0.0, length=6.0, rows=2, axis="Y")
    for c, s in (((BX + 0.4, -1.0, 0), (1.3, 5.0, 0.9)), ((-2.0, YB - 0.4, 0), (5.0, 1.3, 1.0)), ((-8.5, YF + 0.8, 0), (1.6, 1.0, 0.7)),
                 ((8.6, YF + 0.8, 0), (1.5, 1.0, 0.6))):
        V.drift(a, c, s)
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF, EAVE))
    cols.add("Step", (-2.1, YF, 0), (2.1, YF + 1.4, 0.6))
    cols.add("Firewood", (-BX - 1.5, -5.5, 0), (-BX, 0.5, 1.6))
    return dict(cols=cols, markers=markers, expect=(24.0, 28.0, 24.0), hidden_groups=["ShuttersOpen"], sleep_glass=True,
                attrs={"State": "\"Closed\""},
                groups_doc=["Volets : `MET_Village_Lodge_ShuttersClosed_WoodDark` (8 fenêtres, volets fermés) et "
                            "`MET_Village_Lodge_ShuttersOpen_WoodDark` (les mêmes, rabattus contre le mur). La finition cache "
                            "`ShuttersOpen` (Transparency 1) : état de départ « fermé ». **Effet d'achat** : passer "
                            "`ShuttersClosed` à Transparency 1 et `ShuttersOpen` à 0 (fondu de 0,4 s ou bascule nette), puis "
                            "allumer les vitres.",
                            "`_Glass` (vitres + lanterne) : éteintes par la finition (Glass #2B3A4F), lueur rangée dans l'attribut "
                            "`GlowColor` = #FFB65C : pour allumer, `Color = GlowColor`, `Material = Neon` (ou SmoothPlastic si "
                            "trop fort en qualité basse). Attribut du Model `State` = \"Closed\" à tenir à jour par le code.",
                            "`Smoke_1` : sortie de la cheminée (ParticleEmitter ≤ 10/s) ; `Lights_1` lanterne de la porte, "
                            "`Lights_2` devant la porte-fenêtre du balcon, `Lights_3` devant la fenêtre du pignon "
                            "(PointLight chaudes, à allumer avec les vitres).",
                            "`Door` : point au sol devant la porte, tourné vers la rue (la famille qui sort avec ses skis)."])


def render(sc, built, mdir):
    objs = built[0]["objs"]
    V.apply_preview_materials(root, objs)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, 4.0, 10.5)
    paths = []
    glass_on = [o.data.materials[0] for o in objs if o.name.endswith("_Glass")]
    dark = V.simple_mat("M_GlassSleep", "2B3A4F", 0.1)
    opened = [o for o in objs if "_ShuttersOpen_" in o.name]
    closed = [o for o in objs if "_ShuttersClosed_" in o.name]
    glass = [o for o in objs if o.name.endswith("_Glass")]
    for tag, state in (("closed", 0), ("open", 1)):
        for o in opened:
            o.hide_render = state == 0
        for o in closed:
            o.hide_render = state == 1
        for o, m in zip(glass, glass_on):
            o.data.materials[0] = m if state == 1 else dark
        paths += V.render_views(root, sc, (-12.5, -12, 0), (12.5, 12, 27.5), [(tag, (0.55, 1.0, 0.42), 38)],
                                os.path.join(mdir, "lodge_tmp"), res=(800, 760), zoom=1.3)
    V.composite_row(paths, os.path.join(mdir, "lodge_sheet.png"))
    for o in opened + closed:
        o.hide_render = False
    return ["assets/models/village/lodge_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Lodge`, chalet d'hôtes, 24 × 24 studs, 4 000 triangles, "
           "3 exemplaires) ; plaques 4, 9 et 14 (« Volets qui s'ouvrent, fumée, une famille sort avec ses skis »). "
           "Inspiration : planches 45 et 77 ; aucun texte.", "",
           "Contenu : rez en pierre, étage en madriers, poteaux d'angle et ceinture, toit à 35° enneigé dont le pignon avance "
           "au-dessus d'un balcon filant à balustres découpés, porte en planches, 8 fenêtres à volets (deux états), "
           "porte-fenêtre, fenêtre de pignon, cheminée, lanterne, skis contre le mur, bois de chauffage, congères. "
           "La planche montre les deux états (volets fermés et vitres éteintes / volets ouverts et vitres chaudes)."],
    sections=[("Écart à la commande", [
        "- §9 demande « 2 variantes de toit » pour les 3 chalets d'hôtes ; la commande du lot 1 ne les cite pas. Une seule "
        "toiture ici. Variante proposée pour plus tard (peu coûteuse) : faîtage parallèle à la rue (même corps, autre "
        "`gable_roof`), ou toit à croupe."])],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Pas d'intérieur (fenêtres opaques) : la lumière vient de la couleur des vitres et des PointLight des repères."])


V.run_pipeline(root, "model_village_lodge.py", "lodge", "Chalet d'hôtes du village (`MET_Village_Lodge`)",
               [dict(name="MET_Village_Lodge", builder=build, folder="Village", budget=4000, file="lodge")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="chalet d'hôtes du village")
