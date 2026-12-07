# make_sheet_v1.py : planche de comparaison des versions du lot V1 (paliers visuels DEC-056).
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_sheet_v1.py -- <racine> [sortie.png]
# Sortie par defaut : assets/models/buildings/v1_sheet.png. Rien n'est exporte.
# Une ligne par objet ; chaque case = une version vue sous le MEME angle et le MEME cadrage (boite commune), pour lire
# l'ecart entre les versions. Avatar de 5 studs (gris) a cote ; contour de l'emprise au sol.
#  - petits endroits et garage : v2 3/4 avant | v3 3/4 avant | v2 camera de construction (55 deg) | v3 55 deg
#    (garage : la dameuse MET_Vehicle_Groomer_A est posee en GARAGE_PARK sur les 4 cases) ;
#  - fanions : v1 | v2 | v3 | v3 55 deg ; panneau d'accueil : v2 3/4 avant | face | 55 deg | 3/4 arriere.
import bpy, sys, os
import numpy as np
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p8  # noqa: F401
import assets_v1  # noqa: F401

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "assets", "models", "buildings", "v1_sheet.png")
tmp = os.path.join(os.environ.get("TEMP", root), "met_sheet_v1")
os.makedirs(tmp, exist_ok=True)
U = K.STUD
PW, PH = 480, 380
F34, FRONT, TOP, BACK = (0.75, 1.5, 0.55), (0.0, 1.0, 0.18), (0.0, 0.7, 1.0), (-0.8, -1.4, 0.5)
ROWS = [
    ("photo_spot", [("photo_spot_look2", F34), ("photo_spot", F34), ("photo_spot_look2", TOP), ("photo_spot", TOP)]),
    ("ski_lockers", [("ski_lockers_look2", F34), ("ski_lockers", F34), ("ski_lockers_look2", TOP), ("ski_lockers", TOP)]),
    ("sled_run", [("sled_run_look2", F34), ("sled_run", F34), ("sled_run_look2", TOP), ("sled_run", TOP)]),
    ("mulled_wine", [("mulled_wine_look2", F34), ("mulled_wine", F34), ("mulled_wine_look2", TOP), ("mulled_wine", TOP)]),
    ("groomer_garage", [("groomer_garage_look2", F34), ("groomer_garage", F34), ("groomer_garage_look2", TOP), ("groomer_garage", TOP)]),
    ("bunting", [("bunting_look1", F34), ("bunting_look2", F34), ("bunting", F34), ("bunting", TOP)]),
    ("welcome_sign_look2", [("welcome_sign_look2", F34), ("welcome_sign_look2", FRONT), ("welcome_sign_look2", TOP), ("welcome_sign_look2", BACK)]),
]


def build(aid):
    info = K.REGISTRY[aid]
    a = K.Asset(info["name"])
    info["fn"](a)
    return a.build_objects(), info


def avatar(x, y):
    av = K.Asset("Avatar")
    av.box("Concrete", (2 * U, 1 * U, 2 * U), (x, y, 3 * U))
    av.box("Concrete", (1.1 * U, 1.1 * U, 1 * U), (x, y, 4.5 * U))
    for sx in (-1, 1):
        av.box("Concrete", (1 * U, 1 * U, 2 * U), (x + sx * 0.5 * U, y, 1 * U))
        av.box("Concrete", (1 * U, 1 * U, 2 * U), (x + sx * 1.5 * U, y, 3 * U))
    return av


def outline(av, fx, fz):
    hx, hy, t = fx * U / 2, fz * U / 2, 0.15 * U
    for sy in (-1, 1):
        av.box("Roof", (2 * hx, t, 0.01), (0, sy * hy, 0.005))
    for sx in (-1, 1):
        av.box("Roof", (t, 2 * hy, 0.01), (sx * hx, 0, 0.005))


def groomer(sc):
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, "assets", "models", "vehicles", "groomer.fbx"),
                             axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    mn, mx = K.world_bbox(objs)
    off = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2 + 0.5 * U, -mn.z + 0.6 * U))
    for o in objs:
        o.matrix_world = Matrix.Translation(off) @ o.matrix_world
    return objs


# boite commune par ligne (toutes les versions de la ligne), pour un cadrage identique
panels = []
for row, cells in ROWS:
    sc = K.reset_scene()
    boxes = []
    for aid in dict.fromkeys(a for a, _ in cells):
        objs, _ = build(aid)
        boxes.append(K.world_bbox(objs))
    mn = Vector([min(b[0][i] for b in boxes) for i in range(3)])
    mx = Vector([max(b[1][i] for b in boxes) for i in range(3)])
    for aid, view in cells:
        sc = K.reset_scene()
        K.setup_render(sc, res=(PW, PH), samples=24)
        K.add_ground(sc, 3000)
        objs, info = build(aid)
        if row == "groomer_garage":
            groomer(sc)
        fx, fz = info["footprint_studs"]
        av = avatar(mx.x + 2.2 * U, mx.y - 2.0 * U)
        outline(av, fx, fz)
        extra = av.build_objects()
        amn, amx = K.world_bbox(objs + extra)
        amn = Vector([min(amn[i], mn[i]) for i in range(3)])
        amx = Vector([max(amx[i], mx[i]) for i in range(3)])
        K.frame_camera(sc, amn, amx, direction=view, lens=55, margin=1.02 if row != "sled_run" else 0.95, aspect=PW / PH)
        sc.render.resolution_x, sc.render.resolution_y = PW, PH
        p = os.path.join(tmp, f"{row}_{len(panels)}.png")
        K.render_to(sc, p)
        panels.append(p)

cols, rows = 4, len(ROWS)
sheet = np.ones((rows * PH, cols * PW, 4), dtype=np.float32)
for k, p in enumerate(panels):
    img = bpy.data.images.load(p)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * PH:(rows - r) * PH, c * PW:(c + 1) * PW] = px
out_img = bpy.data.images.new("v1_sheet", cols * PW, rows * PH)
out_img.pixels = sheet.ravel()
out_img.filepath_raw = out
out_img.file_format = "PNG"
out_img.save()
print("SHEET", out, flush=True)
