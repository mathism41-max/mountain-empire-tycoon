# make_sheet_p7.py : planche de controle du lot P7 (Emile, Marcel, vieux siege). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_sheet_p7.py -- <racine> [sortie.png]
# Sortie par defaut : assets/models/characters/p7_sheet.png. Rien n'est exporte.
# Ligne 1 : Emile (3/4 avant, dos, 3/4 dos) + bras leves a 165 deg comme Props.PoseArm (plan 1).
# Ligne 2 : Marcel (3/4 avant, dos, profil gauche) + bras gauche a 75 deg (carnet, K1) et bras droit a 80 deg (lettre).
# Ligne 3 : siege (3/4 avant, profil, 3/4 dos) + echelle : Emile, Marcel, siege et un bloc d'avatar R15 de 5 studs.
# La pose reproduit Props.PoseArm : rotation autour de l'axe X passant par le HAUT de la boite englobante de la manche ;
# les pieces tenues (gant, lanterne, carnet, cordon) suivent le bras.
import bpy, sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p7  # noqa: F401 (enregistrement)
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "assets", "models", "characters", "p7_sheet.png")
tmp = os.path.join(os.environ.get("TEMP", root), "met_sheet_p7")
os.makedirs(tmp, exist_ok=True)
U = K.STUD
PW, PH = 520, 620


def build(aid, offset=(0, 0, 0)):
    info = K.REGISTRY[aid]
    a = K.Asset(info["name"])
    info["fn"](a)
    objs = a.build_objects(offset=offset)
    for o in objs:
        o.data.polygons.foreach_set("use_smooth", [p.use_smooth for p in o.data.polygons])
    return objs


def pose(objs, side, degrees, held):
    """Props.PoseArm : manche <side>Arm_<cle coat> tourne autour du haut de sa boite ; 'held' (groupes) suivent."""
    sleeve = [o for o in objs if f"_{side}Arm_" in o.name and not o.name.endswith("_Leather")][0]
    mn, mx = K.world_bbox([sleeve])
    pivot = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z))
    # Roblox : CFrame.Angles(+deg) autour de X ; X Roblox = X Blender, la rotation +X Roblox (vers -Z Roblox = +Y Blender)
    # leve le bras vers l'avant : en Blender, rotation de +deg autour de X amene -Z vers +Y.
    rot = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(degrees), 4, "X") @ Matrix.Translation(-pivot)
    for o in objs:
        grp = o.name.split("_")[-2]
        if grp == f"{side}Arm" or grp in held:
            o.matrix_world = rot @ o.matrix_world


def shot(scene, objs, direction, path, lens=60, margin=1.08):
    for o in list(scene.objects):
        if o.type == "CAMERA":
            bpy.data.objects.remove(o)
    mn, mx = K.world_bbox(objs)
    K.frame_camera(scene, mn, mx, direction=direction, lens=lens, margin=margin, aspect=PW / PH)
    scene.render.resolution_x, scene.render.resolution_y = PW, PH
    K.render_to(scene, path)
    return path


def fresh():
    sc = K.reset_scene()
    K.setup_render(sc, res=(PW, PH), samples=24)
    K.add_ground(sc, 200)
    return sc


panels = []
FRONT34 = (0.75, 1.5, 0.45)
BACK = (0.0, -1.0, 0.22)
BACK34 = (-0.8, -1.4, 0.4)
LEFT = (-1.0, 0.05, 0.18)
# Ligne 1 : Emile
sc = fresh(); e = build("npc_emile")
for i, d in enumerate((FRONT34, BACK, BACK34)):
    panels.append(shot(sc, e, d, os.path.join(tmp, f"e{i}.png")))
pose(e, "Left", 165, ()); pose(e, "Right", 165, ())
panels.append(shot(sc, e, (-0.9, -1.2, 0.35), os.path.join(tmp, "e3.png")))
# Ligne 2 : Marcel
sc = fresh(); mc = build("npc_marcel")
for i, d in enumerate((FRONT34, BACK, LEFT)):
    panels.append(shot(sc, mc, d, os.path.join(tmp, f"m{i}.png")))
pose(mc, "Left", 75, ("Lantern", "Notebook", "Cord")); pose(mc, "Right", 80, ())
panels.append(shot(sc, mc, (0.9, 1.4, 0.35), os.path.join(tmp, "m3.png")))
# Ligne 3 : siege + echelle
sc = fresh(); s = build("chair_seat_emile")
for i, d in enumerate(((0.9, 1.3, 0.35), (1.0, 0.0, 0.1), (-0.7, -1.3, 0.45))):
    panels.append(shot(sc, s, d, os.path.join(tmp, f"s{i}.png")))
sc = fresh()
allo = build("npc_emile", offset=(-3.2 * U, 0, 0)) + build("npc_marcel", offset=(0, 0, 0))
allo += build("chair_seat_emile", offset=(4.6 * U, 0, 0))
av = K.Asset("Avatar")
av.box("Concrete", (2 * U, 1 * U, 2 * U), (-7.6 * U, 0, 3 * U))       # torse 2 x 2 x 1
av.box("Concrete", (1.1 * U, 1.1 * U, 1 * U), (-7.6 * U, 0, 4.5 * U))  # tete : sommet a 5 studs (avatar classique)
for sx in (-1, 1):
    av.box("Concrete", (1 * U, 1 * U, 2 * U), (-7.6 * U + sx * 0.5 * U, 0, 1 * U))
    av.box("Concrete", (1 * U, 1 * U, 2 * U), (-7.6 * U + sx * 1.5 * U, 0, 3 * U))
allo += av.build_objects()
panels.append(shot(sc, allo, (0.25, 1.0, 0.12), os.path.join(tmp, "scale.png"), lens=50, margin=1.9))

# Assemblage 4 x 3
cols, rows = 4, 3
sheet = np.ones((rows * PH, cols * PW, 4), dtype=np.float32)
for k, p in enumerate(panels):
    img = bpy.data.images.load(p)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * PH:(rows - r) * PH, c * PW:(c + 1) * PW] = px
out_img = bpy.data.images.new("p7_sheet", cols * PW, rows * PH)
out_img.pixels = sheet.ravel()
out_img.filepath_raw = out
out_img.file_format = "PNG"
out_img.save()
print("SHEET", out, flush=True)
