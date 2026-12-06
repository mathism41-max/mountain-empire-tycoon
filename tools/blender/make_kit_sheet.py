# make_kit_sheet.py : planche de presentation du kit (tous les objets d'un lot cote a cote, etiquetes, avec un
# mannequin a l'echelle de l'avatar Roblox de 5 studs). Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/make_kit_sheet.py -- <racine> <P1|P2|P3|P4|HORIZON> [dossier]
# Sortie : assets/references/<dossier>/kit_<lot>.png (dossier par defaut : kit-2026-12-06 ; rendu EEVEE, rien n'est exporte).
# HORIZON : vue depuis la vallee avec les 3 plans de profondeur (sommets A a E, rideau, chaines lointaines).
import bpy, sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import met_kit as K
import assets_p1, assets_p2, assets_p3, assets_p4  # noqa: F401 (enregistrement)
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
lot = argv[1] if len(argv) > 1 else "P1"
out_dir = os.path.join(root, "assets", "references", argv[2] if len(argv) > 2 else "kit-2026-12-06")
os.makedirs(out_dir, exist_ok=True)

sc = K.reset_scene()
items = [v for v in K.REGISTRY.values() if v["lot"] == lot]

def label(text, x, y, size):
    cu = bpy.data.curves.new("T_" + text[:20], "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("Label", cu)
    ob.location = (x, y, 0.01)
    ob.rotation_euler = (0, 0, math.pi)  # lisible depuis la camera placee cote +Y (face avant des objets)
    m = bpy.data.materials.new("M_Label")
    m.diffuse_color = (0.05, 0.07, 0.12, 1)
    try:
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.03, 0.05, 0.1, 1)
    except Exception:
        pass
    cu.materials.append(m)
    sc.collection.objects.link(ob)

def mannequin(x, y):
    """Silhouette grise d'un avatar Roblox (5 studs = 1,40 m), pour juger l'echelle. Non exportee."""
    a = K.Asset("Scale")
    s = K.STUD
    a.box("Concrete", (2 * s, 1 * s, 2 * s), (0, 0, 1 * s))          # jambes (2 studs)
    a.box("Concrete", (2 * s, 1 * s, 2 * s), (0, 0, 3 * s))          # torse
    a.box("Concrete", (1 * s, 1 * s, 2 * s), (-1.5 * s, 0, 3 * s))
    a.box("Concrete", (1 * s, 1 * s, 2 * s), (1.5 * s, 0, 3 * s))
    a.box("Concrete", (1.1 * s, 1.1 * s, 1.0 * s), (0, 0, 4.5 * s))  # tete
    a.build_objects(offset=(x, y, 0))

if lot in ("P1", "P2", "P4"):
    built = []
    for info in items:
        a = K.Asset(info["name"])
        info["fn"](a)
        objs = a.build_objects()
        mn, mx = K.world_bbox(objs)
        built.append((info, objs, mn, mx))
    built.sort(key=lambda t: ((t[3] - t[2]).z, (t[3] - t[2]).x))  # petits devant, grands au fond
    max_w = {"P1": 34.0, "P2": 30.0}.get(lot, 22.0)
    gap = 1.4
    x = 0.0; y = 0.0; row_d = 0.0
    lab = 0.32
    placed = []
    for info, objs, mn, mx in built:
        w, d = (mx - mn).x, (mx - mn).y
        if x > 0 and x + w > max_w:
            y -= row_d + gap + 0.9
            x = 0.0; row_d = 0.0
        off = Vector((x - mn.x, y - mx.y, 0))
        for o in objs:
            o.location = off
        txt = info["title"].split(" (")[0]
        label(txt, x + w / 2, y + 0.3, min(lab, max(0.12, (w + gap * 0.8) / max(1, len(txt)) * 1.7)))
        placed.append((x, y - d, x + w, y))
        x += w + gap
        row_d = max(row_d, d)
    mannequin(-1.2, -0.5)
    label("avatar 5 studs", -1.2, 0.25, lab)
    K.setup_render(sc, res=(2400, 1500), samples=32)
    K.add_ground(sc, 400)
    cam_d = bpy.data.cameras.new("Cam"); cam_d.type = "ORTHO"; cam_d.clip_end = 1000
    cam = bpy.data.objects.new("Cam", cam_d)
    dvec = Vector((-0.25, 1.0, 0.62)).normalized()
    cam.rotation_euler = (-dvec).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam); sc.camera = cam
    bpy.context.view_layer.update()  # matrix_world a jour apres les deplacements
    # cadrage serre : projection de tous les sommets dans le repere camera
    rot = cam.rotation_euler.to_matrix()
    rx, ry = rot.col[0], rot.col[1]
    xs, ys, pts = [], [], []
    for o in sc.objects:
        if o.type in ("MESH", "FONT") and o.name != "Ground":
            for corner in o.bound_box:
                w = o.matrix_world @ Vector(corner)
                xs.append(w.dot(rx)); ys.append(w.dot(ry)); pts.append(w)
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    asp = 2400 / 1500
    cam_d.ortho_scale = max(max(xs) - min(xs), (max(ys) - min(ys)) * asp) * 1.06
    ctr = sum(pts, Vector()) / len(pts)
    base = ctr - rx * ctr.dot(rx) - ry * ctr.dot(ry)
    cam.location = base + rx * cx + ry * cy + dvec * 150
elif lot == "HORIZON":
    # Trois plans de profondeur : chaines lointaines (4 200 m), rideau (2 700 m), sommets A a E (1 400 a 1 900 m),
    # massif proche simule par les falaises et sapins. Vue basse depuis la vallee, objectif 24 mm.
    def put(aid, loc, rotz=0.0, scale=1.0):
        info = K.REGISTRY[aid]
        a = K.Asset(info["name"]); info["fn"](a)
        for o in a.build_objects():
            o.location = loc; o.rotation_euler = (0, 0, rotz); o.scale = (scale,) * 3
    for i, x in enumerate((-2600, -1950, -1300, -650, 0, 650, 1300, 1950, 2600)):
        put("far_range_a" if i % 2 else "far_range_b", (x, -4300 - 120 * (i % 3), 0), rotz=math.radians((i % 3 - 1) * 8), scale=1.0)
    for i, x in enumerate((-1680, -1120, -560, 0, 560, 1120, 1680)):
        put("mountain_curtain_a" if i % 2 else "mountain_curtain_b", (x, -2700, 0))
    put("peak_e", (-1250, -1900, 0), rotz=math.radians(20)); put("peak_b", (-620, -1700, 0)); put("peak_a", (80, -1450, 0))
    put("peak_d", (720, -1750, 0), rotz=math.radians(-15)); put("peak_c", (1350, -1650, 0), rotz=math.radians(-12))
    put("cliff_a", (-27, -110, 0), scale=2.0); put("cliff_b", (-3, -110, 0), scale=2.0)
    put("fir_l", (-40, -60, 0), scale=1.4); put("fir_m", (-33, -52, 0), scale=1.4); put("fir_l", (22, -70, 0), scale=1.4)
    put("fir_m", (30, -58, 0), scale=1.4); put("rock_c", (12, -50, 0), scale=1.5)
    put("chapel", (-12, -40, 0), rotz=math.radians(25), scale=1.4); put("cairn", (6, -22, 0), scale=1.4)
    K.setup_render(sc, res=(2400, 1100), samples=32)
    K.add_ground(sc, 12000)
    bg = sc.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*K.hex_rgb("B9D0EE"), 1.0)
    cam_d = bpy.data.cameras.new("Cam"); cam_d.lens = 24; cam_d.clip_end = 12000
    cam = bpy.data.objects.new("Cam", cam_d)
    cam.location = (0, 60, 12)
    cam.rotation_euler = (math.radians(93), 0, math.pi)
    sc.collection.objects.link(cam); sc.camera = cam
else:
    # Horizon : rideau au fond, sommets devant, falaises au premier plan ; vue basse comme depuis la vallee
    def put(aid, loc, rotz=0.0, scale=1.0):
        info = K.REGISTRY[aid]
        a = K.Asset(info["name"]); info["fn"](a)
        for o in a.build_objects():
            o.location = loc; o.rotation_euler = (0, 0, rotz); o.scale = (scale,) * 3
    for i, x in enumerate((-1680, -1120, -560, 0, 560, 1120, 1680)):
        put("mountain_curtain_a" if i % 2 else "mountain_curtain_b", (x, -2700, 0))
    put("peak_b", (-700, -1700, 0)); put("peak_a", (80, -1450, 0)); put("peak_c", (800, -1600, 0), rotz=math.radians(-12))
    put("cliff_a", (-27, -110, 0), scale=2.0); put("cliff_b", (-3, -110, 0), scale=2.0)
    put("fir_l", (-40, -60, 0), scale=1.4); put("fir_m", (-33, -52, 0), scale=1.4); put("fir_l", (22, -70, 0), scale=1.4)
    put("fir_m", (30, -58, 0), scale=1.4); put("rock_c", (12, -50, 0), scale=1.5)
    K.setup_render(sc, res=(2400, 1100), samples=32)
    K.add_ground(sc, 6000)
    world = sc.world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*K.hex_rgb("B9D0EE"), 1.0)
    cam_d = bpy.data.cameras.new("Cam"); cam_d.lens = 24; cam_d.clip_end = 8000
    cam = bpy.data.objects.new("Cam", cam_d)
    cam.location = (0, 60, 12)
    cam.rotation_euler = (math.radians(93), 0, math.pi)  # regarde vers -Y (faces avant des modules)
    sc.collection.objects.link(cam); sc.camera = cam
    try:
        sc.world.mist_settings.start = 200; sc.world.mist_settings.depth = 1500
    except Exception:
        pass

path = os.path.join(out_dir, f"kit_{lot}.png")
K.render_to(sc, path)
print("KIT_SHEET " + path, flush=True)
