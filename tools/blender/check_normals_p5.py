# check_normals_p5.py : relit les FBX du lot P5 et verifie l'orientation des faces (Roblox n'affiche qu'une face).
# Proprietaire : art-blender-artist. Usage : blender --background --factory-startup --python tools/blender/check_normals_p5.py -- <racine>
# Regle : la normale de chaque face pointe a l'oppose d'un point interieur de reference (centre de la tete pour les
# couvre-chefs, centre de l'empreinte au sol pour le guidage). Exceptions attendues : rebords tournes vers le bas.
import bpy, sys, os
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
U = 0.28
CASES = {
    "pads/pad_footprint.fbx": Vector((0, 0, -1.0 * U)),
    "pads/pad_guide_arrow.fbx": Vector((0, 0, -1.0 * U)),
    "characters/char_helmet.fbx": Vector((0, 0, 1.0 * U)),
    "characters/char_goggles.fbx": Vector((0, 0, 1.0 * U)),
    "characters/char_beanie.fbx": Vector((0, 0, 1.0 * U)),
}
for rel, ref in CASES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, "assets", "models", rel), axis_forward="-Z", axis_up="Y")
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        mw = ob.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        ok = bad = down = 0
        for p in ob.data.polygons:
            c = mw @ p.center
            n = (nm @ p.normal).normalized()
            d = n.dot((c - ref).normalized())
            if d > 0:
                ok += 1
            elif n.z < -0.7:
                down += 1  # rebord tourne vers le bas (bord du bonnet, levre du casque) : attendu
            else:
                bad += 1
        print(f"NORMALS {rel} {ob.name}: dehors={ok} bas={down} INVERSEES={bad}", flush=True)
