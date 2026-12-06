# Banc alpin de test (pipeline Blender -> FBX -> 3D Importer Roblox).
# Usage : blender --background --factory-startup --python tools/blender/make_bench.py -- <dossier_projet>
# Unites : metres. Origine au sol, au centre du banc. Axe long = X.
import bpy, bmesh, sys, os, json

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(args[0] if args else os.getcwd())
blend_path = os.path.join(root, "assets", "blender", "test", "bench.blend")
fbx_path = os.path.join(root, "assets", "models", "test", "bench.fbx")
for p in (blend_path, fbx_path):
    os.makedirs(os.path.dirname(p), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1.0

def material(name, color, rough, metal):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m

wood = material("MET_Wood_Larch", (0.42, 0.26, 0.14), 0.75, 0.0)
metal = material("MET_Metal_Iron", (0.08, 0.08, 0.09), 0.45, 1.0)

parts = []
def box(name, size, loc, mat, bevel=0.0, rot_x=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(rot_x, 0, 0))
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0:
        mod = o.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.materials.append(mat)
    parts.append(o)
    return o

L = 1.80          # longueur
SEAT_H = 0.45     # hauteur d'assise
DEPTH = 0.45      # profondeur d'assise
# Assise : 4 lattes de meleze
slat_d, gap = 0.095, 0.02
for i in range(4):
    y = -DEPTH / 2 + slat_d / 2 + i * (slat_d + gap)
    box(f"SeatSlat{i}", (L, slat_d, 0.035), (0, y, SEAT_H - 0.0175), wood, 0.006)
# Dossier : 2 lattes inclinees
import math
for i, z in enumerate((0.62, 0.78)):
    box(f"BackSlat{i}", (L, 0.11, 0.03), (0, DEPTH / 2 + 0.02 + (z - 0.6) * 0.18, z), wood, 0.006, math.radians(-75))
# Pieds en fer forge (2 cadres)
for side, x in (("L", -L / 2 + 0.15), ("R", L / 2 - 0.15)):
    box(f"LegFront{side}", (0.04, 0.04, SEAT_H - 0.035), (x, -DEPTH / 2 + 0.05, (SEAT_H - 0.035) / 2), metal)
    box(f"LegBack{side}", (0.04, 0.04, 0.84), (x, DEPTH / 2 - 0.02, 0.42), metal)
    box(f"Rail{side}", (0.035, DEPTH, 0.035), (x, 0, SEAT_H - 0.055), metal)
    box(f"Foot{side}", (0.05, DEPTH + 0.06, 0.02), (x, 0, 0.01), metal)

# Fusion en un seul objet, origine au sol au centre
bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
bench = bpy.context.active_object
bench.name = "MET_Bench_Test"
scene.cursor.location = (0, 0, 0)
bpy.ops.object.origin_set(type="ORIGIN_CURSOR")

# UV simple (projection cubique) pour les textures futures
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.cube_project(cube_size=1.0)
bpy.ops.object.mode_set(mode="OBJECT")

dg = bpy.context.evaluated_depsgraph_get()
me = bench.evaluated_get(dg).to_mesh()
tris = sum(len(p.vertices) - 2 for p in me.polygons)
xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
dims = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
minz = min(zs)
bench.evaluated_get(dg).to_mesh_clear()

bpy.ops.wm.save_as_mainfile(filepath=blend_path)
bpy.ops.export_scene.fbx(
    filepath=fbx_path, use_selection=False, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
    axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False,
    bake_anim=False, path_mode="AUTO",
)
STUD = 0.28  # 1 stud Roblox ~ 0,28 m (convention Roblox)
print("BENCH_REPORT " + json.dumps({
    "triangles": tris, "materials": [m.name for m in bench.data.materials],
    "dims_m": [round(d, 3) for d in dims], "dims_studs": [round(d / STUD, 2) for d in dims],
    "min_z": round(minz, 4), "blend": blend_path, "fbx": fbx_path,
    "fbx_bytes": os.path.getsize(fbx_path),
}))
