# check_v1.py : controles du lot V1 (paliers visuels DEC-056).
# Proprietaire : art-blender-artist.
# Usage : blender --background --factory-startup --python tools/blender/check_v1.py -- <racine>
# 1. Orientation des faces (comme check_normals_p8) : chaque ilot doit etre FERME et de volume signe positif.
# 2. Garage de la dameuse (v2 et v3) : la dameuse MET_Vehicle_Groomer_A est posee a GARAGE_PARK = (0 ; 0,6 ; -0,5) Roblox
#    = (0 ; +0,5 ; 0,6) studs Blender ; on cherche les triangles du garage qui coupent ceux de la dameuse (BVH, dalle
#    exclue : la dameuse y est posee) et le point le plus bas du garage au-dessus de l'emprise de la dameuse.
# 3. Meme emprise et meme pivot que la version 3 : boite englobante (X, Y Blender) de chaque version 2 comparee a celle
#    de sa version 3 (petits endroits P8 et garage).
import bpy, sys, os, json
from collections import defaultdict
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv else os.getcwd())
STUD = 0.28
with open(os.path.join(root, "assets", "models", "catalog.json"), encoding="utf-8") as f:
    catalog = json.load(f)
V1 = {k: v for k, v in catalog.items() if v["lot"] == "V1"}


def load(rel):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    return sorted((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name)


def bbox(objs):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for ob in objs:
        for v in ob.data.vertices:
            w = ob.matrix_world @ v.co
            for i in range(3):
                mn[i] = min(mn[i], w[i]); mx[i] = max(mx[i], w[i])
    return mn, mx


# 1. normales -----------------------------------------------------------------------------------------------
total_bad = 0
for aid, v in sorted(V1.items()):
    for ob in load(v["fbx"]):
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
            for q in vs[1:]:
                parent[find(q)] = find(vs[0])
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
        if inv or opened:
            print(f"ISLANDS {aid} {ob.name}: ilots_ok={ok} INVERSES={inv} OUVERTS={opened}", flush=True)
print(f"NORMALS_DONE fichiers={len(V1)} anomalies={total_bad}", flush=True)

# 2. garage et dameuse ---------------------------------------------------------------------------------------
groomer_fbx = os.path.join("assets", "models", "vehicles", "groomer.fbx")
for aid in ("groomer_garage", "groomer_garage_look2"):
    gar = load(V1[aid]["fbx"])
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, groomer_fbx), axis_forward="-Z", axis_up="Y")
    names = {o.name for o in gar}
    gro = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name not in names]
    gmn, gmx = bbox(gro)
    # recentrer la dameuse (origine au sol, centre XY) puis la poser en GARAGE_PARK
    off = Vector((-(gmn.x + gmx.x) / 2, -(gmn.y + gmx.y) / 2 + 0.5 * STUD, -gmn.z + 0.6 * STUD))
    for o in gro:
        o.matrix_world = Matrix.Translation(off) @ o.matrix_world
    bpy.context.view_layer.update()
    gmn, gmx = bbox(gro)

    def bvh(objs):
        verts, polys = [], []
        for o in objs:
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            polys += [[base + i for i in p.vertices] for p in o.data.polygons]
        return BVHTree.FromPolygons(verts, polys)
    tg = bvh(gro)
    hits = {}
    for o in gar:
        if o.name.endswith("_Concrete"):
            continue
        n = len(bvh([o]).overlap(tg))
        if n:
            hits[o.name] = n
    low = 1e9
    for o in gar:
        if o.name.endswith("_Concrete"):
            continue
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            if gmn.x <= w.x <= gmx.x and gmn.y <= w.y <= gmx.y and w.z > 0.61 * STUD:
                low = min(low, w.z)
    gs = [round(x / STUD, 2) for x in (gmx - gmn)]
    print(f"GARAGE {aid}: dameuse {gs} studs, y Blender {gmn.y / STUD:+.2f} a {gmx.y / STUD:+.2f}, haut {gmx.z / STUD:.2f} ; "
          f"intersections={sum(hits.values())} {hits} ; point du garage le plus bas au-dessus de la dameuse = "
          f"{low / STUD:.2f} studs (marge {(low - gmx.z) / STUD:+.2f})", flush=True)

# 3. meme emprise que la version 3 ---------------------------------------------------------------------------
PAIRS = [("photo_spot_look2", "photo_spot"), ("ski_lockers_look2", "ski_lockers"), ("sled_run_look2", "sled_run"),
         ("mulled_wine_look2", "mulled_wine"), ("groomer_garage_look2", "groomer_garage"),
         ("bunting_look1", "bunting"), ("bunting_look2", "bunting")]
worst = 0.0
for a2, a3 in PAIRS:
    b2 = bbox(load(catalog[a2]["fbx"]))
    b3 = bbox(load(catalog[a3]["fbx"]))
    d = max(abs(b2[k][i] - b3[k][i]) for k in (0, 1) for i in (0, 1)) / STUD
    c = max(abs((b2[0][i] + b2[1][i]) - (b3[0][i] + b3[1][i])) / 2 for i in (0, 1)) / STUD
    worst = max(worst, c)
    print(f"FOOTPRINT {a2} vs {a3}: ecart des bords X/Y = {d:.2f} studs, ecart des centres = {c:.3f} studs", flush=True)
print(f"CHECK_V1_DONE ecart_de_centre_max={worst:.3f} studs", flush=True)
