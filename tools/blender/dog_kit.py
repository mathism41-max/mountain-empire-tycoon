# dog_kit.py : chien nordique stylise (chiens de traineau du Refuge de la foret), Blender 5.3 headless.
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Utilise par tools/blender/model_sled_dogs.py.
#
# Methode (rien a la main, rien de telecharge) :
#  1. le corps est decrit par des ellipsoides et des « tubes » (chapelets de boules) en STUDS, chien tourne vers +Y ;
#  2. ces elements deviennent un metaball (surfaces fondues, forme organique sans couture) ;
#  3. le maillage du metaball est reduit par un Decimate symetrique (axe X) jusqu'au budget de triangles ;
#  4. chaque face prend la cle de l'element qui domine a son centre (regle de robe : dos sombre, ventre, pattes et
#     masque clairs, facon husky) -> une MeshPart par cle (DogCoat / DogLight), recolorables par le code ;
#  5. collier et harnais = « coques » : faces du corps prises dans une tranche, dupliquees et poussees de quelques
#     centiemes de stud le long des normales (epousent exactement le corps) ;
#  6. yeux et truffe poses sur la surface par BVH (plus proche point / rayon), oreilles = petites pyramides.
import bpy, bmesh, math
from mathutils import Vector, Quaternion, Euler, Matrix
from mathutils.bvhtree import BVHTree

K0 = 0.574          # rayon de surface / rayon d'un element isole (raideur 2, seuil 0,6 : mesure dans Blender 5.3)
COAT, LIGHT = "DogCoat", "DogLight"


def q_of(rot):
    return Euler(rot, "XYZ").to_quaternion()


class Dog:
    """Description d'un chien : elements de metaball + regles de couleur + reperes de tete."""

    def __init__(self, name):
        self.name = name
        self.els = []          # dict(co, rad, size(3), quat, rule)
        self.head = None       # dict(c, pitch) : centre du crane et inclinaison (radians, + = museau vers le bas)
        self.neck_plane = None  # (point, normale) du collier
        self.harness = None    # dict(chest=(point, normale), back_z) ou None

    def ell(self, c, rx, ry, rz, rule, rot=(0, 0, 0)):
        m = max(rx, ry, rz)
        self.els.append(dict(co=Vector(c), rad=m / K0, size=(rx / m, ry / m, rz / m), quat=q_of(rot), rule=rule))

    def tube(self, pts, radii, rule, step=0.5, rules=None):
        """Chapelet de boules le long d'une polyligne ; rayon (surface) interpole. rules : regle par troncon."""
        pts = [Vector(p) for p in pts]
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            r0, r1 = radii[i], radii[i + 1]
            L = (q - p).length
            n = max(1, int(math.ceil(L / (step * min(r0, r1)))))
            rl = rules[i] if rules else rule
            for k in range(n + (1 if i == len(pts) - 2 else 0)):
                t = k / n
                r = r0 + (r1 - r0) * t
                self.els.append(dict(co=p.lerp(q, t), rad=r / K0, size=(1, 1, 1), quat=Quaternion(), rule=rl))

    # -------------------------------------------------------------------------------------------------
    def field(self, e, p):
        loc = e["quat"].inverted() @ (p - e["co"])
        q2 = sum((loc[i] / (e["rad"] * e["size"][i])) ** 2 for i in range(3))
        return 2.0 * (1 - q2) ** 3 if q2 < 1 else 0.0

    def dominant(self, p):
        best, bv = None, -1.0
        for e in self.els:
            v = self.field(e, p)
            if v > bv:
                best, bv = e, v
        return best

    def body_mesh(self, res, tris):
        """Metaball -> maillage -> Decimate symetrique ; renvoie un bmesh (studs) aux normales sortantes."""
        mb = bpy.data.metaballs.new(self.name + "_MB")
        mb.resolution = res
        mb.render_resolution = res
        mb.threshold = 0.6
        for e in self.els:
            el = mb.elements.new(type="ELLIPSOID")
            el.co = e["co"]
            el.radius = e["rad"]
            el.stiffness = 2.0
            el.size_x, el.size_y, el.size_z = e["size"]
            el.rotation = e["quat"]
        ob = bpy.data.objects.new(self.name + "_MB", mb)
        bpy.context.scene.collection.objects.link(ob)
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        bpy.data.objects.remove(ob)
        bpy.data.metaballs.remove(mb)
        tmp = bpy.data.objects.new(self.name + "_Dense", me)
        bpy.context.scene.collection.objects.link(tmp)
        b0 = bmesh.new()
        b0.from_mesh(me)
        bmesh.ops.triangulate(b0, faces=b0.faces[:])
        dense = len(b0.faces)
        b0.free()
        mod = tmp.modifiers.new("Dec", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = min(1.0, tris / max(dense, 1))
        mod.use_symmetry = True
        mod.symmetry_axis = "X"
        mod.use_collapse_triangulate = True
        dg = bpy.context.evaluated_depsgraph_get()
        me2 = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
        bpy.data.objects.remove(tmp)
        bpy.data.meshes.remove(me)
        b = bmesh.new()
        b.from_mesh(me2)
        bpy.data.meshes.remove(me2)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.normal_update()
        print(f"DOG_BODY {self.name} dense_tris={dense} tris={len(b.faces)}", flush=True)
        return b


# =========================================================================================================
def copy_faces(src_faces, dst, offset=0.0, smooth=True):
    """Copie des faces (bmesh source) dans dst ; offset > 0 : poussees le long des normales de sommet (coques)."""
    vmap = {}
    out = []
    for f in src_faces:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = dst.verts.new(v.co + v.normal * offset)
            vs.append(vmap[v])
        try:
            nf = dst.faces.new(vs)
            nf.smooth = smooth
            out.append(nf)
        except ValueError:
            pass
    return out


def clip_copy(b, planes, dst, offset=0.0, center=None, radius=None):
    """Copie de la partie du corps du cote negatif de chaque plan (co, normale), coupee net (bisect) ; center/radius :
    ne garder que les faces proches (une tranche infinie ne doit pas attraper une patte ou la queue)."""
    c = b.copy()
    for co, no in planes:
        geom = c.verts[:] + c.edges[:] + c.faces[:]
        bmesh.ops.bisect_plane(c, geom=geom, dist=1e-5, plane_co=Vector(co), plane_no=Vector(no).normalized(), clear_outer=True)
    if center is not None:
        far = [f for f in c.faces if (f.calc_center_median() - Vector(center)).length > radius]
        if far:
            bmesh.ops.delete(c, geom=far, context="FACES")
    c.normal_update()
    out = copy_faces(c.faces, dst, offset)
    c.free()
    return out


def slab(point, normal, half):
    p, n = Vector(point), Vector(normal).normalized()
    return [(p + n * half, n), (p - n * half, -n)]


def surface_point(bvh, guess, outward=None, sink=0.3):
    """Point de surface le plus proche de guess (ou rayon depuis guess le long de outward) ; renvoie (point, normale)."""
    if outward is not None:
        d = Vector(outward).normalized()
        hit = bvh.ray_cast(Vector(guess) - d * 0.6, d, 3.0)
        if hit[0] is not None:
            return hit[0], hit[1]
    loc, nrm, _i, _d = bvh.find_nearest(Vector(guess))
    return loc, nrm


def ear(a, base_c, tip, inward, w=0.22, d=0.12):
    """Oreille dressee : pyramide (robe) + triangle interieur clair."""
    base_c, tip = Vector(base_c), Vector(tip)
    inward = Vector(inward).normalized()
    up = (tip - base_c).normalized()
    side = up.cross(inward).normalized()
    p1 = base_c + side * w / 2
    p2 = base_c - side * w / 2
    p3 = base_c - inward * d          # arriere de l'oreille (epaisseur)
    a.hull(COAT, [tuple(p1), tuple(p2), tuple(p3), tuple(tip)])
    # face interieure : triangle clair un peu en avant de la face avant de la pyramide
    fwd = inward * 0.012
    k = 0.72
    q1 = base_c + side * w * 0.33 + up * 0.04 + fwd
    q2 = base_c - side * w * 0.33 + up * 0.04 + fwd
    q3 = base_c.lerp(tip, k) + fwd
    bb = a.bm(LIGHT)
    vs = [bb.verts.new(tuple(q)) for q in (q1, q2, q3)]
    f = bb.faces.new(vs)
    f.normal_update()
    if f.normal.dot(inward) < 0:
        f.normal_flip()


# Normales du corps entier (studs), par modele : la robe est coupee en 2 MeshParts, mais l'ombrage doit rester continu
# a la frontiere des couleurs et lisse partout -> normales personnalisees posees apres build_objects (crochet).
BODY_N = {}
SMOOTH_KEYS = (COAT, LIGHT, "Fabric")


def normals_hook(U):
    """Crochet tex_tools.add_uv_hook : normales de sommet du corps (plus proche sommet) sur DogCoat, DogLight et les
    coques (collier, harnais) ; toutes les faces lisses, aucune arete vive."""
    from mathutils.kdtree import KDTree

    def hook(objs):
        for ob in objs:
            base = ob.name.split(".")[0]
            key = base.rsplit("_", 1)[-1]
            model = next((m for m in BODY_N if base.startswith(m + "_")), None)
            if model is None or key not in SMOOTH_KEYS:
                continue
            pts = BODY_N[model]
            kd = KDTree(len(pts))
            for i, (co, _n) in enumerate(pts):
                kd.insert(co * U, i)
            kd.balance()
            me = ob.data
            nrm = [tuple(pts[kd.find(v.co)[1]][1]) for v in me.vertices]
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            if "sharp_edge" in me.attributes:
                me.attributes.remove(me.attributes["sharp_edge"])
            me.normals_split_custom_set_from_vertices(nrm)
    return hook


def build(a, dog, res=0.05, tris=520, harness=False, eye_key="DogNose"):
    """Construit le chien dans l'asset a (VAsset, studs) ; renvoie des infos (tris du corps, reperes)."""
    b = dog.body_mesh(res, tris)
    a.keep_normals.update({COAT, LIGHT, "DogNose", "Fabric", "Harness_Fabric", "Harness_Brass"})
    groups = {COAT: [], LIGHT: []}
    for f in b.faces:
        c = f.calc_center_median()
        e = dog.dominant(c)
        key = e["rule"](c, f.normal) if e else COAT
        groups[key].append(f)
    for key, fs in groups.items():
        copy_faces(fs, a.bm(key))
    BODY_N[a.name] = [(v.co.copy(), v.normal.copy()) for v in b.verts]
    bvh = BVHTree.FromBMesh(b)
    h = dog.head
    hc, pitch = Vector(h["c"]), h.get("pitch", 0.0)
    Rh = Matrix.Rotation(pitch, 3, "X")

    def H(v):
        return hc + Rh @ Vector(v)
    # yeux (sur la surface, un peu enfonces) et truffe (au bout du museau)
    for s in (-1, 1):
        p, n = surface_point(bvh, H((s * 0.15, 0.22, 0.05)))
        a.uvsphere(eye_key, 0.055, tuple(p - n * 0.015), scale=(1, 0.8, 0.8), seg=6, rings=4)
    p, n = surface_point(bvh, H((0, 0.30, -0.10)), outward=Rh @ Vector((0, 1, 0.15)))
    a.uvsphere("DogNose", 0.075, tuple(p - n * 0.02), scale=(1.0, 0.8, 0.75), seg=8, rings=4)
    # oreilles
    for s in (-1, 1):
        base = H((s * 0.16, -0.08, 0.2))
        bp, bn = surface_point(bvh, base)
        tip = H((s * 0.23, -0.16, 0.52))
        ear(a, bp - bn * 0.03, tip, Rh @ Vector((-s * 0.25, 1.0, 0.0)))
    # collier (coque) et harnais facultatif (coques + anneau de laiton)
    pt, nm = dog.neck_plane
    clip_copy(b, slab(pt, nm, 0.065), a.bm("Fabric"), offset=0.03, center=pt, radius=0.6)
    if harness and dog.harness:
        a.group = "Harness"
        for pt, nm, half in dog.harness["bands"]:
            clip_copy(b, slab(pt, nm, half), a.bm("Fabric"), offset=0.045, center=pt, radius=0.7)
        # sangle du dos : bande |x| < 0,07 sur le dessus, entre les deux sangles
        y0, y1, zmin = dog.harness["back"]
        clip_copy(b, [((0.07, 0, 0), (1, 0, 0)), ((-0.07, 0, 0), (-1, 0, 0)), ((0, y1, 0), (0, 1, 0)),
                      ((0, y0, 0), (0, -1, 0)), ((0, 0, zmin), (0, 0, -1))], a.bm("Fabric"), offset=0.05)
        rp = dog.harness["ring"]
        p, n = surface_point(bvh, rp)
        a.cyl("Brass", 0.09, 0.03, tuple(p + n * 0.06), rot=tuple(n.to_track_quat("Z", "Y").to_euler()), seg=8, caps=True)
        a.group = None
    b.free()
    return dict(body_tris=sum(len(v) for v in groups.values()))
