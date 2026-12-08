# model_village_station23.py : gare du village, etapes 2/3 « batiment voyageurs » et 3/3 « horloge, verriere »
# (docs/design/VILLAGE.md §3.1 plaques 8 et 14, §9). Proprietaire : art-blender-artist. Inspiration :
# assets/references/objets/48_gare-petit-train.jpg (rien de copie, aucun texte : enseigne « Gare » posee par le jeu).
# Usage : blender --background --factory-startup --python tools/blender/model_village_station23.py -- <racine> [--no-render]
# Repere COMMUN aux 3 etapes (voir model_village_station1.py) : origine = centre de l'emprise 64 x 28, au sol ; facade (rue)
#   vers +Y Blender = -Z Roblox ; quai et voie cote -Y. Boite commune 64 x 32 x 28 portee par `_Anchor` : FinishImport
#   x = 64, y = 32, z = 28 donne le meme pivot aux etapes 1, 2 et 3. Les etapes s'ajoutent sans rien remplacer.
# Volumes reserves par l'etape 1 : etape 2 X [-12 ; 12], Y [-2 ; 12] (plancher a 2) ; etape 3 X [-12 ; 12], Y [-13 ; -2],
#   Z [9 ; 15] + horloge sur le pignon de l'etape 2.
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

BOX = ((-32.0, -14.0, 0.0), (32.0, 14.0, 32.0))     # = etape 1
FLOOR = 2.0                                          # plancher = niveau du quai
BX, YB, YF = 11.2, -2.0, 11.0                        # corps du batiment voyageurs
GF, EAVE, PITCH, OV = 10.5, 17.0, 40.0, 1.0
BAY = 4.5                                            # demi-largeur de l'avant-corps (pignon de l'horloge)
BAY_Y = YF + 0.6
CLOCK = (0.0, BAY_Y, 18.35)                          # centre du cadran (face avant de l'avant-corps)
VER = dict(x=11.6, y_wall=YB, y_front=-12.4, z_wall=14.4, z_front=11.2, cols=(-11.0, -3.67, 3.67, 11.0), cy=-11.8)


def roof_z(y):
    return EAVE + math.tan(R(PITCH)) * ((YF - YB) / 2 - abs(y - (YF + YB) / 2))


# ------------------------------------------------------------------------------------------------ etape 2
def build_stage2(a):
    cols, markers = V.Cols(), {}
    a.bx("Stone", (-BX - 0.15, YB, 0), (BX + 0.15, YF + 0.15, 2.4))
    a.bx("Stone", (-BX, YB, 2.4), (BX, YF, GF))
    a.bx("WoodDark", (-BX, YB, GF), (BX, YF, EAVE))
    for x in (-BX, BX):
        for y in (YB, YF):
            a.bx("Timber", (x - 0.4, y - 0.4, GF), (x + 0.4, y + 0.4, EAVE), grain=(0, 0, 1))
    for y0, y1 in ((YB - 0.2, YB + 0.1), (YF - 0.1, YF + 0.2)):
        a.bx("Timber", (-BX - 0.2, y0, GF - 0.25), (BX + 0.2, y1, GF + 0.3))
    for x0, x1 in ((-BX - 0.2, -BX + 0.1), (BX - 0.1, BX + 0.2)):
        a.bx("Timber", (x0, YB - 0.2, GF - 0.25), (x1, YF + 0.2, GF + 0.3), grain=(0, 1, 0))
    # toit principal (faitage selon X), avant-corps a pignon sur rue (porte l'horloge de l'etape 3)
    a.gable_roof(2 * BX, YF - YB, EAVE, PITCH, overhang=OV, thick=0.55, snow=0.9, ridge_axis="X", cx=0.0, cy=(YF + YB) / 2,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    a.bx("WoodDark", (-BAY, YF, GF), (BAY, BAY_Y, EAVE))
    for x in (-BAY, BAY):
        a.bx("Timber", (x - 0.35, BAY_Y - 0.35, GF), (x + 0.35, BAY_Y + 0.35, EAVE), grain=(0, 0, 1))
    by0 = 4.0
    a.gable_roof(2 * BAY, BAY_Y - by0, EAVE, PITCH, overhang=0.7, thick=0.45, snow=0.75, ridge_axis="Y", cx=0.0,
                 cy=(BAY_Y + by0) / 2, roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    bz = EAVE - math.tan(R(PITCH)) * 0.7
    for s in (-1, 1):
        a.beam("Timber", (s * (BAY + 0.7), BAY_Y + 0.55, bz + 0.2), (0, BAY_Y + 0.55, EAVE + math.tan(R(PITCH)) * BAY + 0.2), 0.28, 0.55)
    eave_z = EAVE - math.tan(R(PITCH)) * OV
    for y, sd in ((YF + OV - 0.2, 1), (YB - OV + 0.2, -1)):
        for xa, xb in ((-BX - OV + 0.4, -BAY - 0.9), (BAY + 0.9, BX + OV - 0.4)):
            V.icicles(a, xa, xb, y, eave_z + 0.12, 5, hmax=1.4, seed=sd + xa)
    # facade rue : porte double vitree, 4 hautes fenetres de la salle, marquise, enseigne vierge, fenetres de l'etage
    V.door(a, "F", BAY_Y if False else YF, 0.0, 4.2, 7.4, z0=FLOOR, leaf="Timber", frame="WoodLight", step=False)
    V.fbox(a, "Timber", "F", YF, -0.06, 0.06, 0.26, 0.34, FLOOR, FLOOR + 7.4, grain="z")
    for x in (-8.6, -5.0, 5.0, 8.6):
        V.window(a, "F", YF, x, 3.5, 2.4, 5.2, frame="WoodLight", sill="Concrete")
    for x in (-8.6, 8.6):
        V.window(a, "F", YF, x, 12.0, 2.2, 3.0, frame="WoodLight", shutters=(None, True))
    V.window(a, "F", BAY_Y, 0.0, 12.4, 3.0, 2.8, frame="WoodLight")
    a.bx("Roof", (-3.4, YF, 9.95), (3.4, YF + 2.1, 10.25))                                         # marquise
    a.bx("Snow", (-3.35, YF + 0.05, 10.25), (3.35, YF + 2.05, 10.6), bevel=0.1, smooth=True)
    for s in (-1, 1):
        a.beam("Iron", (s * 3.1, YF, 8.3), (s * 3.1, YF + 1.95, 9.95), 0.12, 0.12)
    V.icicles(a, -3.2, 3.2, YF + 2.05, 9.95, 5, hmax=0.9, seed=4)
    sc = V.sign_board(a, (0.0, BAY_Y + 0.15, 11.35), 6.8, 1.0, t=0.22, snow=False)
    markers["Sign"] = (sc, (0, 1, 0))
    for i, x in enumerate((-3.1, 3.1), start=1):
        markers[f"Lights_{i}"] = (V.wall_lantern(a, "F", YF, x, 5.2), None)
    # perron : 4 marches de la rue (0) au plancher (2), joues de pierre
    for k in range(4):
        a.bx("Concrete", (-3.3, YF, 0), (3.3, YF + (4 - k) * 0.45, (k + 1) * 0.5), bevel=0.03)
        cols.add(f"Step_{k + 1}", (-3.3, YF, 0), (3.3, YF + (4 - k) * 0.45, (k + 1) * 0.5))
    for s in (-1, 1):
        a.bx("Stone", (s * 3.3 - 0.4, YF, 0), (s * 3.3 + 0.4, YF + 1.9, 2.3))
        a.bx("Snow", (s * 3.3 - 0.4, YF + 0.05, 2.3), (s * 3.3 + 0.4, YF + 1.85, 2.5), bevel=0.08, smooth=True)
    # cote quai : porte du quai, guichet vitre a tablette, deux fenetres (l'etage reste aveugle sous la verriere)
    V.door(a, "B", YB, -4.0, 3.2, 7.0, z0=FLOOR, leaf="Timber", frame="WoodLight", step=False)
    V.window(a, "B", YB, 3.5, 5.0, 4.0, 3.0, frame="WoodLight", sill="Concrete")
    V.fbox(a, "WoodLight", "B", YB, 1.3, 5.7, 0.0, 0.9, 4.6, 4.85)                                  # tablette du guichet
    for x in (-9.0, 9.0):
        V.window(a, "B", YB, x, 3.5, 2.4, 5.2, frame="WoodLight", sill="Concrete")
    markers["Lights_3"] = ((3.5, YB - 1.2, 8.0), None)
    markers["Ticket"] = ((3.5, YB - 1.6, FLOOR), (0, 1, 0))
    markers["Door_Platform"] = ((-4.0, YB - 1.8, FLOOR), (0, -1, 0))
    # pignons : une haute fenetre au rez, une fenetre a volets a l'etage, oculus
    for face, plane in (("R", BX), ("L", -BX)):
        V.window(a, face, plane, 4.5, 3.5, 2.4, 5.2, frame="WoodLight", sill="Concrete")
        V.window(a, face, plane, 4.5, 12.0, 2.2, 3.0, frame="WoodLight", shutters=(None, True))
        V.window(a, face, plane, 4.5, 18.4, 1.4, 1.4, frame="Timber", cross=False)
    smoke = V.chimney(a, -6.5, 1.0, roof_z(1.0) - 1.0, 25.0, w=2.0)
    markers["Smoke_1"] = (smoke, None)
    for c, s in (((-BX - 0.4, 5.0, 0), (1.2, 4.5, 0.9)), ((BX + 0.4, 2.0, 0), (1.2, 3.5, 0.8)), ((-8.0, YF + 0.7, 0), (2.4, 1.0, 0.8)),
                 ((8.0, YF + 0.7, 0), (2.4, 1.0, 0.8))):
        V.drift(a, c, s, sub=1)
    markers["Door_Street"] = ((0.0, YF + 2.6, 0.0), (0, 1, 0))
    V.anchor(a, *BOX)
    cols.add("Body", (-BX, YB, 0), (BX, YF, EAVE))
    cols.add("Bay", (-BAY, YF, GF), (BAY, BAY_Y, EAVE))
    return dict(cols=cols, markers=markers, expect=(64.0, 32.0, 28.0), attrs={"Stage": 2},
                groups_doc=["Bâtiment voyageurs posé derrière le quai de l'étape 1 (même pivot) : plancher au niveau du quai (2 "
                            "studs), perron de 4 marches côté rue, porte du quai et guichet côté voie.",
                            "`MET_Village_Station_2_Sign_WoodLight` : panneau vierge 6,8 × 1 studs sur l'avant-corps, face vers "
                            "−Z (enseigne « Gare » posée par le jeu ; celle de l'abri de l'étape 1 peut alors être retirée ou "
                            "gardée).",
                            "Vitres `_Glass` allumées (salle éclairée, §3.1 plaque 8).",
                            "`Ticket` : point devant le guichet côté quai ; `Door_Platform`, `Door_Street` : sorties des "
                            "voyageurs ; `Lights_1`, `Lights_2` lanternes du perron, `Lights_3` sous la verrière à venir ; "
                            "`Smoke_1` cheminée."])


# ------------------------------------------------------------------------------------------------ etape 3
def clock(a, c, normal_y, r=1.3, hands=True):
    """Cadran rond (axe selon +/-Y) ; aiguilles dans les groupes HourHand / MinuteHand (piece a part : le code les tourne
    autour du repere ClockAxis)."""
    x, y, z = c
    d = normal_y
    rot = (R(-90), 0, 0) if d > 0 else (R(90), 0, 0)
    a.cyl("Iron", r + 0.3, 0.3, (x, y, z), rot=rot, seg=16)
    a.cyl("White", r, 0.12, (x, y + d * 0.3, z), rot=rot, seg=16)
    for k in range(12):
        t = k * math.pi / 6
        L = 0.4 if k % 3 == 0 else 0.22
        a.box("Iron", (0.1, 0.04, L), (x + (r - 0.3) * math.sin(t), y + d * 0.44, z + (r - 0.3) * math.cos(t)), rot=(0, -t * d, 0))
    if hands:
        g = a.group
        a.group = "HourHand"
        a.box("Iron", (0.16, 0.05, 0.95), (x, y + d * 0.5, z + 0.32))                                 # 12 h
        a.group = "MinuteHand"
        a.box("Iron", (1.25, 0.05, 0.11), (x + 0.48, y + d * 0.56, z))                               # 3 (quart)
        a.group = g
    a.cyl("Iron", 0.12, 0.25, (x, y + d * 0.45, z), rot=rot, seg=6)
    return (x, y + d * 0.6, z)


def build_stage3(a):
    cols, markers = V.Cols(), {}
    v = VER
    x0, x1 = -v["x"], v["x"]
    yw, yf, zw, zf = v["y_wall"], v["y_front"], v["z_wall"], v["z_front"]
    slope = math.atan2(zw - zf, yw - yf)
    # colonnes de fonte, chapiteaux, poutre de rive ; lisse murale
    for x in v["cols"]:
        a.cyl("Iron", 0.5, 0.4, (x, v["cy"], FLOOR), seg=8)
        a.cyl("Iron", 0.26, zf - FLOOR - 0.6, (x, v["cy"], FLOOR + 0.4), seg=8, caps=False)
        a.cyl("Iron", 0.26, 0.5, (x, v["cy"], zf - 0.75), seg=8, r2=0.55)
        a.beam("Iron", (x, v["cy"], zf - 2.6), (x, v["cy"] + 2.2, zf - 0.2), 0.16, 0.16)              # console
        cols.add_c(f"Column_{x:+.0f}", (x, v["cy"], (FLOOR + zf) / 2), (0.7, 0.7, zf - FLOOR))
    a.bx("Iron", (x0, v["cy"] - 0.35, zf - 0.5), (x1, v["cy"] + 0.35, zf))
    a.bx("Iron", (x0, yw - 0.35, zw - 0.4), (x1, yw, zw + 0.1))
    # chevrons de fer, vitrage (cle GlassDark, transparence posee par la finition), lambrequin de bois decoupe
    n = 9
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1)
        a.beam("Iron", (x, yw, zw + 0.05), (x, yf, zf - 0.1), 0.18, 0.3)
    c = Vector((0, (yw + yf) / 2, (zw + zf) / 2 + 0.22))
    L = math.hypot(yw - yf, zw - zf)
    a.box("GlassDark", (x1 - x0, L, 0.08), tuple(c), rot=(-slope, 0, 0))
    a.bx("WoodLight", (x0, yf - 0.15, zf - 1.05), (x1, yf + 0.05, zf + 0.15), grain=(1, 0, 0))
    for i in range(24):
        x = x0 + 0.48 + (x1 - x0 - 0.96) * i / 23
        a.cone("WoodLight", 0.3, 0.45, (x, yf - 0.05, zf - 1.05), rot=(R(180), 0, 0), seg=4, twist=R(45), smooth=False)
    # neige : bande accumulee sur le bas du vitrage et sur la poutre de rive, glacons
    cs = Vector((0, yf + 1.6, zf + 0.15 + 1.6 * math.tan(slope) + 0.2))
    a.box("Snow", (x1 - x0 - 0.1, 3.2, 0.35), tuple(cs), rot=(-slope, 0, 0), bevel=0.1, smooth=True)
    a.bx("Snow", (x0 + 0.05, yf - 0.1, zf + 0.15), (x1 - 0.05, yf + 0.3, zf + 0.45), bevel=0.08, smooth=True)
    V.icicles(a, x0 + 0.3, x1 - 0.3, yf - 0.1, zf - 1.05, 12, hmax=0.9, seed=2)
    cols.add_c("Canopy", tuple(c), (x1 - x0, L, 0.3), rotx=-slope)
    # horloge de la gare : cadran du pignon (rue), aiguilles animables, petite cloche ; horloge double du quai
    markers["ClockAxis"] = (clock(a, CLOCK, 1, r=1.35), (0, 1, 0))
    a.bx("Timber", (-1.9, BAY_Y, CLOCK[2] - 1.9), (1.9, BAY_Y + 0.12, CLOCK[2] - 1.7))                 # appui de l'horloge
    bz = EAVE + math.tan(R(PITCH)) * BAY + 0.9
    a.bx("Timber", (-0.7, BAY_Y - 0.6, bz - 0.4), (0.7, BAY_Y + 0.2, bz - 0.2))
    a.cone("Iron", 0.55, 0.9, (0.0, BAY_Y - 0.2, bz + 0.6), rot=(R(180), 0, 0), seg=8, smooth=True)    # cloche
    for s in (-1, 1):
        a.bx("Timber", (s * 0.6 - 0.1, BAY_Y - 0.3, bz - 0.2), (s * 0.6 + 0.1, BAY_Y - 0.1, bz + 1.0))
    a.bx("Roof", (-0.9, BAY_Y - 0.6, bz + 1.0), (0.9, BAY_Y + 0.2, bz + 1.15))
    a.bx("Snow", (-0.85, BAY_Y - 0.55, bz + 1.15), (0.85, BAY_Y + 0.15, bz + 1.45), bevel=0.08, smooth=True)
    markers["Bell"] = ((0.0, BAY_Y - 0.2, bz + 0.4), None)
    pc = (0.0, v["cy"], zf - 1.9)
    a.bx("Iron", (-0.08, v["cy"] - 0.08, zf - 1.1), (0.08, v["cy"] + 0.08, zf - 0.5))
    a.bx("Iron", (-0.35, v["cy"] - 0.75, pc[2] - 0.75), (0.35, v["cy"] + 0.75, pc[2] + 0.75))
    for s in (-1, 1):
        a.cyl("White", 0.62, 0.05, (s * 0.35, v["cy"], pc[2]), rot=(0, R(90) * s, 0), seg=12)
        a.box("Iron", (0.04, 0.08, 0.5), (s * 0.41, v["cy"], pc[2] + 0.2))
        a.box("Iron", (0.04, 0.45, 0.08), (s * 0.41, v["cy"] + 0.18, pc[2]))
    markers["Lights_1"] = ((-6.0, -7.5, zf - 1.5), None)
    markers["Lights_2"] = ((6.0, -7.5, zf - 1.5), None)
    V.anchor(a, *BOX)
    return dict(cols=cols, markers=markers, expect=(64.0, 32.0, 28.0), attrs={"Stage": 3}, transp={"GlassDark": 0.45},
                groups_doc=["Verrière au-dessus du quai : 4 colonnes de fonte (sur le quai, hors du chemin des 3 points "
                            "`Alight_*` de l'étape 1), chevrons de fer, vitrage `_GlassDark` (Transparency 0,45 posée par la "
                            "finition), lambrequin de bois découpé, neige sur le bas du vitrage, glaçons.",
                            "Horloge du pignon (côté rue) : `MET_Village_Station_3_HourHand_Iron` et `_MinuteHand_Iron` sont des "
                            "pièces à part ; le code les fait tourner autour de `ClockAxis` (LookVector = normale du cadran, "
                            "vers −Z). Position de départ : 12 h 15. `Bell` : cloche au-dessus du pignon (« l'horloge sonne »).",
                            "Horloge double suspendue sous la verrière (aiguilles fixes, décor).",
                            "`Lights_1`, `Lights_2` : sous la verrière (PointLight chaudes)."])


# ------------------------------------------------------------------------------------------------ rendu
def render(sc, built, mdir):
    s2, s3 = built[0]["objs"], built[1]["objs"]
    V.apply_preview_materials(root, s2 + s3)
    glass = [o for o in s3 if o.name.endswith("_GlassDark")]
    gm = V.simple_mat("M_Verriere_preview", "2B3A4F", 0.05, alpha=0.45)
    for o in glass:
        o.data.materials[0] = gm
    # etape 1 relue depuis son FBX (meme pivot) pour montrer les trois etats
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, "assets", "models", "village", "station_1.fbx"))
    s1 = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    V.apply_preview_materials(root, s1)
    extra = bpy.data.collections.new("Preview")
    sc.collection.children.link(extra)
    V.person(extra, -1.5, 14.5)
    V.person(extra, -6.0, -8.0)
    paths = []
    for tag, show2, show3 in (("etape1", False, False), ("etape2", True, False), ("etape3", True, True)):
        for o in s2:
            o.hide_render = not show2
        for o in s3:
            o.hide_render = not show3
        paths += V.render_views(root, sc, (-33, -15, 0), (33, 15, 26), [(tag, (0.45, 1.0, 0.42), 45)],
                                os.path.join(mdir, "station_23_tmp"), res=(720, 560), zoom=1.55)
    paths += V.render_views(root, sc, (-33, -22, 0), (33, 4, 22), [("quai", (-0.5, -1.0, 0.32), 45)],
                            os.path.join(mdir, "station_23_tmp"), res=(720, 560), zoom=1.7)
    V.composite_row(paths, os.path.join(mdir, "station_23_sheet.png"))
    return ["assets/models/village/station_23_sheet.png"]


FICHE = dict(
    intro=["Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Station_2` bâtiment voyageurs 5 500 triangles, "
           "`MET_Village_Station_3` horloge et verrière 3 000 triangles, emprise 64 × 28 commune) et §3.1 plaques 8 (« Le "
           "bâtiment descend en place, salle éclairée ») et 14 (« L'horloge sonne, la verrière se pose, le train passe à 3 "
           "voitures » : la 3e voiture est le modèle `MET_Village_Train_Car` du lot 1, ajoutée par le code). Inspiration : "
           "planche 48 ; aucun texte.", "",
           "Les deux étapes partagent la boîte `_Anchor` de l'étape 1 (64 × 32 × 28 studs) : même `FinishImport`, même pivot, "
           "elles s'ajoutent sans rien remplacer. La planche montre les 3 états sous le même angle (étape 1 relue depuis son "
           "FBX), puis le quai."],
    limits=["Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).",
            "Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.",
            "Pas d'intérieur : la salle éclairée est rendue par les vitres chaudes (et les PointLight des repères).",
            "La verrière est un seul panneau vitré : à vérifier en qualité basse (la transparence peut disparaître ; dans ce cas "
            "passer `GlassDark` à Transparency 0,3 ou en SmoothPlastic)."])


V.run_pipeline(root, "model_village_station23.py", "station_2_3", "Gare du village, étapes 2 et 3 (`MET_Village_Station_2`, `_3`)",
               [dict(name="MET_Village_Station_2", builder=build_stage2, folder="Village", budget=5500, file="station_2"),
                dict(name="MET_Village_Station_3", builder=build_stage3, folder="Village", budget=3000, file="station_3")],
               render_fn=render, do_render=DO_RENDER, fiche=FICHE, finish_title="gare du village, étapes 2 et 3")
