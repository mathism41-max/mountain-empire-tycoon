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

# --- Plaque d'emplacement (lot P6, MET_Pad_Spot_A) et plaque de chantier (reference) : controle par ilot ----------
# Un ilot ferme (chaque arete partagee par 2 faces) est bien oriente si son volume signe est positif (faces vers
# l'exterieur). Les traits de crayon (_Pencil) sont des surfaces ouvertes : chaque face doit regarder du cote de la
# normale du plateau du pupitre (0 ; sin 55 ; cos 55) en Blender.
import math
from collections import defaultdict
BOARD_N = Vector((0.0, math.sin(math.radians(55)), math.cos(math.radians(55))))
for rel in ("pads/pad_spot.fbx", "pads/pad_work.fbx"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, "assets", "models", rel), axis_forward="-Z", axis_up="Y")
    for ob in sorted((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name):
        me = ob.data
        mw = ob.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        parent = list(range(len(me.vertices)))
        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for p in me.polygons:
            vs = list(p.vertices)
            for v in vs[1:]:
                parent[find(v)] = find(vs[0])
        isl = defaultdict(list)
        for p in me.polygons:
            isl[find(p.vertices[0])].append(p)
        closed_ok = closed_bad = open_ok = open_bad = 0
        for faces in isl.values():
            edges = defaultdict(int)
            for p in faces:
                for k in p.edge_keys:
                    edges[k] += 1
            closed = all(c == 2 for c in edges.values())
            if closed:
                vol = 0.0
                for p in faces:
                    vs = [mw @ me.vertices[i].co for i in p.vertices]
                    for j in range(1, len(vs) - 1):
                        vol += vs[0].dot(vs[j].cross(vs[j + 1])) / 6.0
                if vol > 0:
                    closed_ok += 1
                else:
                    closed_bad += 1
            else:
                for p in faces:
                    n = (nm @ p.normal).normalized()
                    if ob.name.endswith("_Pencil"):
                        good = n.dot(BOARD_N) > 0.9
                    else:
                        cen = sum((mw @ me.vertices[i].co for p2 in faces for i in p2.vertices), Vector()) / sum(len(p2.vertices) for p2 in faces)
                        good = n.dot((mw @ p.center) - cen) >= -1e-6
                    open_ok += good
                    open_bad += not good
        print(f"ISLANDS {rel} {ob.name}: tris={len(me.polygons)} fermes_ok={closed_ok} fermes_INVERSES={closed_bad} "
              f"faces_ouvertes_ok={open_ok} faces_ouvertes_INVERSEES={open_bad}", flush=True)
