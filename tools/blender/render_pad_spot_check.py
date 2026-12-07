# render_pad_spot_check.py : planche de controle de MET_Pad_Spot_A (lot P6). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/render_pad_spot_check.py -- <racine> [sortie.png]
# Sortie par defaut : assets/models/pads/pad_spot_check.png (2 vues EEVEE cote a cote, rien n'est exporte) :
#   gauche : plaque d'achat MET_Pad_Work et plaque d'emplacement MET_Pad_Spot_A cote a cote, camera de construction a 55 deg,
#            avec un repere d'avatar de 5 studs (gris) devant la plaque d'emplacement ;
#   droite : le pupitre a hauteur d'yeux d'avatar (4,5 studs), a 7 studs devant la plaque.
import bpy, sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p5  # noqa: F401
import assets_p6  # noqa: F401
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
out = argv[1] if len(argv) > 1 else os.path.join(root, "assets", "models", "pads", "pad_spot_check.png")
tmp = os.path.join(os.environ.get("TEMP", root), "met_pad_spot_check")
os.makedirs(tmp, exist_ok=True)
U = K.STUD
W, H = 800, 640


def build(aid, dx):
    a = K.Asset(K.REGISTRY[aid]["name"])
    K.REGISTRY[aid]["fn"](a)
    return a.build_objects(offset=(dx * U, 0, 0))


def scene_base():
    sc = K.reset_scene()
    build("pad_work", -6.5)
    build("pad_spot", 6.5)
    # repere d'avatar : 5 studs de haut, 2 de large, devant la plaque d'emplacement, sur la neige (z = 0,25)
    me = bpy.data.meshes.new("Avatar")
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=K.mat4((6.5 * U, 1.2 * U, (0.25 + 2.5) * U), (0, 0, 0), (2 * U, 1 * U, 5 * U)))
    bm.to_mesh(me)
    mt = bpy.data.materials.new("M_Avatar")
    mt.diffuse_color = (0.35, 0.35, 0.38, 1)
    try:
        mt.use_nodes = True
        mt.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (0.35, 0.35, 0.38, 1)
    except Exception:
        pass
    me.materials.append(mt)
    sc.collection.objects.link(bpy.data.objects.new("Avatar", me))
    K.setup_render(sc, res=(W, H), samples=32)
    K.add_ground(sc, 400 * U, z=0.25 * U)  # neige : 0,25 stud au-dessus du bas des plaques
    return sc


def cam(sc, loc, target, lens):
    cd = bpy.data.cameras.new("Cam")
    cd.lens = lens
    cd.clip_start = 0.01
    ob = bpy.data.objects.new("Cam", cd)
    ob.location = Vector(loc)
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(ob)
    sc.camera = ob


views = []
# vue 1 : camera de construction, 55 deg de plongee, depuis l'avant (+Y Blender = -Z Roblox)
sc = scene_base()
tgt = Vector((0, -1.0 * U, 1.0 * U))
d = 30 * U
el = math.radians(55)
cam(sc, tgt + Vector((0, math.cos(el), math.sin(el))) * d, tgt, 32)
p1 = os.path.join(tmp, "v1.png"); K.render_to(sc, p1); views.append(p1)
# vue 2 : a hauteur d'yeux, face au pupitre
sc = scene_base()
bpy.data.objects["Avatar"].hide_render = True
cam(sc, (6.5 * U, 7.0 * U, 4.5 * U), (6.5 * U, -2.4 * U, 2.9 * U), 45)
p2 = os.path.join(tmp, "v2.png"); K.render_to(sc, p2); views.append(p2)

imgs = []
for p in views:
    im = bpy.data.images.load(p)
    px = np.array(im.pixels[:], dtype=np.float32).reshape(H, W, 4)
    imgs.append(px)
gap = np.ones((H, 8, 4), dtype=np.float32)
sheet = np.concatenate([imgs[0], gap, imgs[1]], axis=1)
o = bpy.data.images.new("sheet", sheet.shape[1], H, alpha=True)
o.pixels = sheet.ravel()
o.filepath_raw = out
o.file_format = "PNG"
o.save()
print("CHECK_SHEET " + out, flush=True)
