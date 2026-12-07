# make_sheet_p9.py : planche de controle du lot P9 (visiteurs par archetype et Lea). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_sheet_p9.py -- <racine> [sortie.png]
# Sortie par defaut : assets/models/characters/p9_sheet.png. Rien n'est exporte.
# Lignes 1 a 4 (skieur, enfant, touriste, expert), couleurs conseillees posees comme le ferait le code :
#   3/4 avant | 3/4 dos | a pied (skis et batons masques, modele abaisse de la semelle, jambes a +/-25 deg) |
#   assis sur le telesiege (les deux jambes a 70 deg autour de la hanche, les skis suivent le pied, spatules baissees de 15 deg).
# Ligne 5 : Lea (3/4 avant, face, dos, bras gauche leve a 70 deg comme Props.PoseArm : la main et le porte-bloc suivent).
# Ligne 6 : echelle (les 5 modeles, Marcel du lot P7 et un bloc d'avatar R15 de 5 studs), puis la camera de construction
#   (55 deg, Art Bible §24) sur un groupe de visiteurs, de pres et de loin.
import bpy, sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p7  # noqa: F401 (Marcel, pour l'echelle)
import assets_p9  # noqa: F401
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "assets", "models", "characters", "p9_sheet.png")
tmp = os.path.join(os.environ.get("TEMP", root), "met_sheet_p9")
os.makedirs(tmp, exist_ok=True)
U = K.STUD
PW, PH = 440, 520

# couleurs conseillees (fiches) : cle -> hex, par archetype
COLORS = {
    "npc_skier": {"Jacket": "C8282E", "Helmet": "F2F2EE", "SkiBase": "1B2A4E"},
    "npc_child": {"Jacket": "F2B134", "Helmet": "2F6FD6", "SkiBase": "C8282E"},
    "npc_tourist": {"Jacket": "EDE3CF", "Beanie": "2F6FD6", "SkiBase": "F2F2EE"},
    "npc_expert": {"Jacket": "E36F2C", "Helmet": "3B3F46", "SkiBase": "2A2D33"},
}


def recolor(objs, colors, tag):
    for o in objs:
        key = o.name.rsplit("_", 1)[-1]
        if key in colors:
            m = o.data.materials[0].copy()
            m.name = f"{m.name}_{tag}"
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Base Color"].default_value = (*K.hex_rgb(colors[key]), 1.0)
            o.data.materials[0] = m


def build(aid, offset=(0, 0, 0), tag=""):
    info = K.REGISTRY[aid]
    a = K.Asset(info["name"])
    info["fn"](a)
    objs = a.build_objects(offset=offset)
    if aid in COLORS:
        recolor(objs, COLORS[aid], tag or aid)
    return objs


def group(objs, grp):
    return [o for o in objs if o.name.split("_")[-2] == grp]


def rotate_about_top(objs, piece, degrees, followers=()):
    """Props.PoseArm / PoseLeg : rotation autour de X par le HAUT de la boite de la piece ; les suiveurs aussi."""
    part = group(objs, piece)
    mn, mx = K.world_bbox(part)
    pivot = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z))
    rot = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(degrees), 4, "X") @ Matrix.Translation(-pivot)
    for o in part + [o for f in followers for o in group(objs, f)]:
        o.matrix_world = rot @ o.matrix_world


def seat(objs, degrees=70, ski_tilt=-15):
    """Assis : les deux jambes tournent autour de la hanche ; les skis suivent la POSITION du pied gauche et restent
    presque horizontaux (spatules baissees de ski_tilt degres), comme les skis pendus sous un siege."""
    leg = group(objs, "LeftLeg")
    mn, mx = K.world_bbox(leg)
    foot0 = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    pivot = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z))
    rot = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(degrees), 4, "X") @ Matrix.Translation(-pivot)
    foot1 = rot @ foot0
    for o in group(objs, "LeftLeg") + group(objs, "RightLeg"):
        o.matrix_world = rot @ o.matrix_world
    tilt = (Matrix.Translation(foot1) @ Matrix.Rotation(math.radians(ski_tilt), 4, "X") @ Matrix.Translation(-foot1)
            @ Matrix.Translation(foot1 - foot0))
    for o in group(objs, "Skis"):
        o.matrix_world = tilt @ o.matrix_world


def shot(scene, objs, direction, path, lens=60, margin=1.08, bbox_objs=None):
    for o in list(scene.objects):
        if o.type == "CAMERA":
            bpy.data.objects.remove(o)
    bpy.context.view_layer.update()
    mn, mx = K.world_bbox(bbox_objs or objs)
    K.frame_camera(scene, mn, mx, direction=direction, lens=lens, margin=margin, aspect=PW / PH)
    scene.render.resolution_x, scene.render.resolution_y = PW, PH
    K.render_to(scene, path)
    return path


def fresh():
    sc = K.reset_scene()
    K.setup_render(sc, res=(PW, PH), samples=24)
    K.add_ground(sc, 400)
    return sc


panels = []
FRONT34 = (0.75, 1.5, 0.45)
BACK34 = (-0.8, -1.4, 0.4)
for aid in ("npc_skier", "npc_child", "npc_tourist", "npc_expert"):
    sc = fresh(); o = build(aid)
    panels.append(shot(sc, o, FRONT34, os.path.join(tmp, f"{aid}_0.png")))
    panels.append(shot(sc, o, BACK34, os.path.join(tmp, f"{aid}_1.png")))
    # a pied
    sc = fresh(); o = build(aid)
    vis = [x for x in o if x.name.split("_")[-2] not in ("Skis", "Poles")]
    for x in o:
        if x not in vis:
            bpy.data.objects.remove(x)
    sole = 0.13 * (0.68 if aid == "npc_child" else 1.0) * U
    for x in vis:
        x.location.z -= sole
    bpy.context.view_layer.update()
    rotate_about_top(vis, "LeftLeg", 25); rotate_about_top(vis, "RightLeg", -25)
    panels.append(shot(sc, vis, (1.0, 0.35, 0.25), os.path.join(tmp, f"{aid}_2.png")))
    # assis
    sc = fresh(); o = build(aid)
    seat(o)
    panels.append(shot(sc, o, (1.0, 0.6, 0.15), os.path.join(tmp, f"{aid}_3.png")))

# Lea
sc = fresh(); lea = build("npc_lea")
for i, d in enumerate((FRONT34, (0.0, 1.0, 0.15), BACK34)):
    panels.append(shot(sc, lea, d, os.path.join(tmp, f"lea{i}.png")))
rotate_about_top(lea, "LeftArm", 70, followers=("Clipboard",))
rotate_about_top(lea, "RightArm", 25)
panels.append(shot(sc, lea, (0.35, 1.0, 0.2), os.path.join(tmp, "lea3.png")))

# Echelle + camera de construction
sc = fresh()
allo = []
xs = {"npc_skier": -6.0, "npc_child": -3.4, "npc_tourist": -0.8, "npc_expert": 1.9, "npc_lea": 4.6, "npc_marcel": 7.2}
for aid, x in xs.items():
    allo += build(aid, offset=(x * U, 0, 0))
av = K.Asset("Avatar")
ax = 11.8
av.box("Concrete", (2 * U, 1 * U, 2 * U), (ax * U, 0, 3 * U))
av.box("Concrete", (1.1 * U, 1.1 * U, 1 * U), (ax * U, 0, 4.5 * U))
for sx in (-1, 1):
    av.box("Concrete", (1 * U, 1 * U, 2 * U), (ax * U + sx * 0.5 * U, 0, 1 * U))
    av.box("Concrete", (1 * U, 1 * U, 2 * U), (ax * U + sx * 1.5 * U, 0, 3 * U))
allo += av.build_objects()
p_scale = shot(sc, allo, (0.12, 1.0, 0.10), os.path.join(tmp, "scale.png"), lens=50, margin=1.0)

sc = fresh()
crowd = []
spots = [("npc_skier", (0, 0), 0), ("npc_child", (2.6, 1.0), 20), ("npc_tourist", (-3.0, 2.0), -15),
         ("npc_expert", (1.0, -4.5), 10), ("npc_skier", (-2.0, -3.5), 160), ("npc_tourist", (4.0, -2.5), 200)]
for k, (aid, (x, y), rz) in enumerate(spots):
    objs = build(aid, tag=f"{aid}{k}")
    M = Matrix.Translation((x * U, y * U, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    for o in objs:
        o.matrix_world = M @ o.matrix_world
    crowd += objs
bpy.context.view_layer.update()
p_near = shot(sc, crowd, (0.0, 0.7, 1.0), os.path.join(tmp, "build55_near.png"), lens=50, margin=1.15)
p_far = shot(sc, crowd, (0.0, 0.7, 1.0), os.path.join(tmp, "build55_far.png"), lens=50, margin=4.0)
panels += [p_scale, p_scale, p_near, p_far]

cols, rows = 4, 6
sheet = np.ones((rows * PH, cols * PW, 4), dtype=np.float32)
for k, p in enumerate(panels):
    img = bpy.data.images.load(p)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * PH:(rows - r) * PH, c * PW:(c + 1) * PW] = px
# l'echelle occupe 2 cases : on la rend une seconde fois en double largeur
sc = fresh()
for aid, x in xs.items():
    build(aid, offset=(x * U, 0, 0))
av.bms.clear()
av2 = K.Asset("Avatar")
av2.box("Concrete", (2 * U, 1 * U, 2 * U), (ax * U, 0, 3 * U))
av2.box("Concrete", (1.1 * U, 1.1 * U, 1 * U), (ax * U, 0, 4.5 * U))
for sx in (-1, 1):
    av2.box("Concrete", (1 * U, 1 * U, 2 * U), (ax * U + sx * 0.5 * U, 0, 1 * U))
    av2.box("Concrete", (1 * U, 1 * U, 2 * U), (ax * U + sx * 1.5 * U, 0, 3 * U))
av2.build_objects()
meshes = [o for o in sc.objects if o.type == "MESH" and o.name != "Ground"]
for o in list(sc.objects):
    if o.type == "CAMERA":
        bpy.data.objects.remove(o)
mn, mx = K.world_bbox(meshes)
K.frame_camera(sc, mn, mx, direction=(0.12, 1.0, 0.10), lens=50, margin=1.05, aspect=2 * PW / PH)
sc.render.resolution_x, sc.render.resolution_y = 2 * PW, PH
wide = os.path.join(tmp, "scale_wide.png")
K.render_to(sc, wide)
img = bpy.data.images.load(wide)
px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, 2 * PW, 4)
sheet[0:PH, 0:2 * PW] = px
out_img = bpy.data.images.new("p9_sheet", cols * PW, rows * PH)
out_img.pixels = sheet.ravel()
out_img.filepath_raw = out
out_img.file_format = "PNG"
out_img.save()
print("SHEET", out, flush=True)
