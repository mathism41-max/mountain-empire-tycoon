# render_horizon_check.py : rendus de controle de l'horizon "vu depuis la vallee", faces arriere ELIMINEES comme dans
# Roblox (un maillage Roblox n'affiche que le cote avant de chaque triangle). Proprietaire : art-blender-artist.
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/render_horizon_check.py -- <racine> <dossier_v1> <sortie>
#   <dossier_v1> : copie des anciens FBX (v1) ; les nouveaux sont lus dans assets/models/horizon/.
# Pour chaque modele, version et angle de vue : rendu Workbench AVEC elimination des faces arriere, puis SANS ; les
# pixels de ciel AVEC elimination mais couverts SANS elimination sont des trous dans Roblox (compte "trous" ci-dessous, en
# pixels sur 320 x 180). Planche : <sortie>/horizon_check.png (lignes = modeles ; colonnes = v1 puis v2, vues de face,
# de trois-quarts (45 deg), de cote (90 deg) et de dos (180 deg) ; pixels "trous" en rouge vif).
import bpy, sys, os, math, tempfile
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
root, old_dir, out_dir = (os.path.abspath(x) for x in argv[:3])
os.makedirs(out_dir, exist_ok=True)
TMP = tempfile.mkdtemp(prefix="met_horizon_")
NEW_DIR = os.path.join(root, "assets", "models", "horizon")
IDS = ["peak_a", "peak_b", "peak_c", "peak_d", "peak_e", "mountain_curtain_a", "mountain_curtain_b", "far_range_a", "far_range_b"]
ANGLES = [0, 45, 90, 180]
W, H = 320, 180
SKY = (0.55, 0.70, 0.90)
COLORS = {"RockFar": (0.31, 0.35, 0.42, 1), "SnowFar": (0.86, 0.90, 0.95, 1)}


def hexlin(c):
    return c


def scene_for(fbx):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    sc = bpy.context.scene
    objs = [o for o in sc.objects if o.type == "MESH"]
    for o in objs:
        o.color = COLORS[o.name.rsplit("_", 1)[1]]
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.image_settings.file_format = "PNG"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "OBJECT"
    sh.background_type = "VIEWPORT"
    sh.background_color = SKY
    sc.display.render_aa = "OFF"  # pixels exacts pour la comparaison
    try:
        sc.view_settings.view_transform = "Standard"
    except Exception:
        pass
    mn = Vector((min(v[i] for o in objs for v in o.bound_box) for i in range(3)))
    mx = Vector((max(v[i] for o in objs for v in o.bound_box) for i in range(3)))
    return sc, objs, mn, mx


def camera(sc, mn, mx, angle):
    """Camera "vallee" : face avant = +Y Blender ; a 1,6 fois la largeur du module, a 8 % de sa hauteur."""
    size = mx - mn
    c = (mn + mx) / 2
    dist = 1.6 * max(size.x, size.y)
    a = math.radians(angle)
    pos = Vector((c.x + dist * math.sin(a), c.y + dist * math.cos(a), mn.z + 0.08 * size.z))
    target = Vector((c.x, c.y, mn.z + 0.45 * size.z))
    cd = bpy.data.cameras.new("Cam")
    cd.lens = 50
    cd.clip_start = 1.0
    cd.clip_end = dist * 4
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = pos
    cam.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


def render(sc, cull, path):
    sc.display.shading.show_backface_culling = cull
    sc.render.filepath = path
    sc.render.use_file_extension = False
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
    bpy.data.images.remove(img)
    return px


tiles = []
report = []
for aid in IDS:
    row = []
    for label, folder in (("v1", old_dir), ("v2", NEW_DIR)):
        for ang in ANGLES:
            sc, objs, mn, mx = scene_for(os.path.join(folder, aid + ".fbx"))
            camera(sc, mn, mx, ang)
            tmp = os.path.join(TMP, f"{aid}_{label}_{ang}.png")
            on = render(sc, True, tmp)
            off = render(sc, False, tmp)
            # trou = ciel dans le rendu AVEC elimination, alors qu'une face (vue de dos) est la SANS elimination.
            # (Une face de dos cachee par une face avant ne compte pas : ex. dessous de la surcouche de neige.)
            sky = on[H - 1, 0, :3]
            on_sky = np.all(np.abs(on[..., :3] - sky) < 2e-3, axis=2)
            off_sky = np.all(np.abs(off[..., :3] - sky) < 2e-3, axis=2)
            holes = on_sky & ~off_sky
            n = int(holes.sum())
            # meme mesure sur la roche seule (la neige cachee) : en v2, la roche doit etre complete (0 trou)
            for o in objs:
                o.hide_render = o.name.endswith("_SnowFar")
            ron = render(sc, True, tmp)
            roff = render(sc, False, tmp)
            rock_holes = int((np.all(np.abs(ron[..., :3] - sky) < 2e-3, axis=2)
                              & ~np.all(np.abs(roff[..., :3] - sky) < 2e-3, axis=2)).sum())
            tile = on.copy()
            tile[holes] = (1.0, 0.0, 0.0, 1.0)
            row.append(tile)
            report.append((aid, label, ang, n))
            print(f"HORIZON_CHECK {aid} {label} angle={ang} trous_px={n} trous_roche_seule_px={rock_holes}", flush=True)
    tiles.append(row)
for f in os.listdir(TMP):
    os.remove(os.path.join(TMP, f))
os.rmdir(TMP)

# planche : 9 lignes x 8 colonnes, marge de 4 px (Blender stocke les lignes du bas vers le haut)
G = 4
rows, cols = len(tiles), len(tiles[0])
sheet = np.ones(((H + G) * rows + G, (W + G) * cols + G + G * 4, 4), dtype=np.float32)
sheet[..., :3] = 0.15
for r, row in enumerate(tiles):
    for c, t in enumerate(row):
        y0 = G + (rows - 1 - r) * (H + G)
        x0 = G + c * (W + G) + (G * 4 if c >= len(ANGLES) else 0)
        sheet[y0:y0 + H, x0:x0 + W] = t
img = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
img.pixels = sheet.ravel()
img.filepath_raw = os.path.join(out_dir, "horizon_check.png")
img.file_format = "PNG"
img.save()
tot = {lab: sum(n for _, l, _, n in report if l == lab) for lab in ("v1", "v2")}
front = {lab: sum(n for _, l, a, n in report if l == lab and a == 0) for lab in ("v1", "v2")}
print(f"HORIZON_CHECK_DONE trous_px_total v1={tot['v1']} v2={tot['v2']} ; vues de face seulement v1={front['v1']} v2={front['v2']}")
