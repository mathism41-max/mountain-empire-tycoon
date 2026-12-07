# check_normals_p9.py : relit les FBX du lot P9 (visiteurs, Lea) et verifie l'orientation des faces (Roblox n'affiche qu'une face).
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/check_normals_p9.py -- <racine>
# Regle : tous les maillages du lot sont faits d'ilots FERMES (chaque arete partagee par 2 faces) ; un ilot est bien
# oriente si son volume signe est positif (faces vers l'exterieur). Un ilot ouvert est signale comme anomalie.
import bpy, sys, os
from collections import defaultdict
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
FILES = ("characters/npc_skier.fbx", "characters/npc_child.fbx", "characters/npc_tourist.fbx", "characters/npc_expert.fbx",
         "characters/npc_lea.fbx")
total_bad = 0
for rel in FILES:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, "assets", "models", rel), axis_forward="-Z", axis_up="Y")
    for ob in sorted((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name):
        me = ob.data
        mw = ob.matrix_world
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
        ok = inv = opened = 0
        for faces in isl.values():
            edges = defaultdict(int)
            for p in faces:
                for k in p.edge_keys:
                    edges[k] += 1
            if not all(c == 2 for c in edges.values()):
                opened += 1
                continue
            vol = 0.0
            for p in faces:
                vs = [mw @ me.vertices[i].co for i in p.vertices]
                for j in range(1, len(vs) - 1):
                    vol += vs[0].dot(vs[j].cross(vs[j + 1])) / 6.0
            if vol > 0:
                ok += 1
            else:
                inv += 1
        total_bad += inv + opened
        print(f"ISLANDS {rel} {ob.name}: tris={len(me.polygons)} ilots_ok={ok} INVERSES={inv} OUVERTS={opened}", flush=True)
print(f"NORMALS_DONE anomalies={total_bad}", flush=True)
