# make_sheet_p8.py : planche de controle du lot P8 (les 4 petits endroits de la construction encadree B6).
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_sheet_p8.py -- <racine> [sortie.png]
# Sortie par defaut : assets/models/buildings/p8_sheet.png. Rien n'est exporte.
# Une ligne par objet : 3/4 avant, facade (vue de l'allee, -Z Roblox), camera de construction (55 deg, Art Bible §24),
# 3/4 arriere. Un bloc d'avatar R15 de 5 studs (gris) est pose a cote de chaque objet ; le contour de l'emprise
# (Config/Buildings) est trace au sol en fines bandes sombres.
import bpy, sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p8  # noqa: F401 (enregistrement)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "assets", "models", "buildings", "p8_sheet.png")
tmp = os.path.join(os.environ.get("TEMP", root), "met_sheet_p8")
os.makedirs(tmp, exist_ok=True)
U = K.STUD
PW, PH = 560, 440
ITEMS = ["photo_spot", "ski_lockers", "sled_run", "mulled_wine"]
VIEWS = [(0.75, 1.5, 0.55), (0.0, 1.0, 0.18), (0.0, 0.7, 1.0), (-0.8, -1.4, 0.5)]  # 55 deg : tan(55) ~ 1.43 = 1.0 / 0.7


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
    """Contour de l'emprise (studs) au sol : 4 bandes sombres de 0,15 stud."""
    hx, hy, t = fx * U / 2, fz * U / 2, 0.15 * U
    for sy in (-1, 1):
        av.box("Roof", (2 * hx, t, 0.01), (0, sy * hy, 0.005))
    for sx in (-1, 1):
        av.box("Roof", (t, 2 * hy, 0.01), (sx * hx, 0, 0.005))


panels = []
for aid in ITEMS:
    sc = K.reset_scene()
    K.setup_render(sc, res=(PW, PH), samples=24)
    K.add_ground(sc, 3000)
    objs, info = build(aid)
    mn, mx = K.world_bbox(objs)
    fx, fz = info["footprint_studs"]
    av = avatar(mx.x + 2.2 * U, mx.y - 2.0 * U)
    outline(av, fx, fz)
    extra = av.build_objects()
    allo = objs + extra
    amn, amx = K.world_bbox(allo)
    for i, d in enumerate(VIEWS):
        for o in list(sc.objects):
            if o.type == "CAMERA":
                bpy.data.objects.remove(o)
        K.frame_camera(sc, amn, amx, direction=d, lens=55, margin=1.02 if aid != "sled_run" else 0.95, aspect=PW / PH)
        sc.render.resolution_x, sc.render.resolution_y = PW, PH
        p = os.path.join(tmp, f"{aid}_{i}.png")
        K.render_to(sc, p)
        panels.append(p)

cols, rows = len(VIEWS), len(ITEMS)
sheet = np.ones((rows * PH, cols * PW, 4), dtype=np.float32)
for k, p in enumerate(panels):
    img = bpy.data.images.load(p)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * PH:(rows - r) * PH, c * PW:(c + 1) * PW] = px
out_img = bpy.data.images.new("p8_sheet", cols * PW, rows * PH)
out_img.pixels = sheet.ravel()
out_img.filepath_raw = out
out_img.file_format = "PNG"
out_img.save()
print("SHEET", out, flush=True)
