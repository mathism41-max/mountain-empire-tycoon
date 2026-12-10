# collection_geo.py : outils communs des lots de la collection (a partir du lot M3) : geometrie en studs Blender
# (+Y = avant = -Z Roblox, +Z = haut), boites `_Anchor` des habillages, lancer de rayons sur un FBX du depot,
# materiaux d'apercu et cartes 512 x 512 (meme cadrage et meme eclairage que les lots M1 et M2).
# Proprietaire : art-blender-artist (agent Art permanent, DEC-088). Aucune ressource exterieure.
import bpy, os, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

import met_kit as K
import village_kit as V

U = V.U
RAINBOW = ["F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A"]


# =========================================================================================================
# Reperes et boites
def normalize(a):
    """Recentre la boite en X et Y et pose le bas a z = 0 (pivot de FinishImport). Renvoie le decalage."""
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for b in a.bms.values():
        for v in b.verts:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], v.co[i]), max(hi[i], v.co[i])
    sh = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for b in a.bms.values():
        for v in b.verts:
            v.co -= sh
    return sh


def shift_markers(markers, sh):
    return {k: (tuple(Vector(p) - sh), look) for k, (p, look) in markers.items()}


def sym_anchor(a, box, shift=Vector()):
    """Habillage : decale tout de -shift puis pose `_Anchor`, boite symetrique autour de l'origine en X et Y (de 0 en Z),
    au moins aussi grande que `box` (boite du modele de base) : le pivot de FinishImport tombe sur celui de la base."""
    hx = max(abs(box[0].x), abs(box[1].x))
    hy = max(abs(box[0].y), abs(box[1].y))
    hz = box[1].z
    for b in a.bms.values():
        for v in b.verts:
            v.co -= shift
            hx, hy, hz = max(hx, abs(v.co.x)), max(hy, abs(v.co.y)), max(hz, v.co.z)
            assert v.co.z > -1e-4, "piece sous le pivot"
    a.group = None
    V.anchor(a, (-hx, -hy, 0.0), (hx, hy, hz))
    return hx, hy, hz


def import_fbx(root, rel, coll=None, hide=True):
    """Importe un FBX du depot (axes du kit). Renvoie les objets MESH. Les objets sont caches au rendu par defaut."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(root, rel), axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if coll is not None:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            coll.objects.link(o)
        o.hide_render = hide
    bpy.context.view_layer.update()
    return [o for o in new if o.type == "MESH"]


def key_of(o):
    return o.name.split(".")[0].rsplit("_", 1)[-1]


def fbx_probe(root, rel):
    """Boites par cle (studs) et arbre de lancer de rayons (BVH, studs) d'un FBX du depot, sans `_Anchor` dans le BVH.
    Les objets importes sont retires de la scene ; le BVH reste valable."""
    objs = import_fbx(root, rel)
    boxes, verts, polys, keys = {}, [], [], []
    for o in objs:
        pts = [o.matrix_world @ v.co / U for v in o.data.vertices]
        k = key_of(o)
        boxes[k] = (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))
        if k == "Anchor":
            continue
        base = len(verts)
        verts += pts
        for p in o.data.polygons:
            polys.append([base + i for i in p.vertices])
            keys.append(k)
    allp = verts
    boxes["_all"] = (Vector([min(p[i] for p in allp) for i in range(3)]), Vector([max(p[i] for p in allp) for i in range(3)]))
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    return boxes, BVHTree.FromPolygons(verts, polys), keys


def hit(bvh, origin, direction, dist=200.0):
    loc, nrm, idx, d = bvh.ray_cast(Vector(origin), Vector(direction).normalized(), dist)
    return (loc, nrm, idx) if loc is not None else (None, None, None)


def lerp_tab(tab, y):
    tab = sorted(tab)
    if y <= tab[0][0]:
        return tab[0][1]
    for (y0, v0), (y1, v1) in zip(tab, tab[1:]):
        if y <= y1:
            return v0 + (v1 - v0) * (y - y0) / (y1 - y0)
    return tab[-1][1]


# =========================================================================================================
# Geometrie
def _frames(pts, closed=False):
    n = len(pts)
    T = []
    for i in range(n):
        if closed:
            t = pts[(i + 1) % n] - pts[i - 1]
        elif i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = pts[i + 1] - pts[i - 1]
        T.append(t.normalized())
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = [T[0].cross(ref).normalized()]
    for i in range(1, n):
        m = N[-1] - T[i] * N[-1].dot(T[i])
        if m.length < 1e-6:
            m = T[i].orthogonal()
        N.append(m.normalized())
    B = [T[i].cross(N[i]) for i in range(n)]
    return T, N, B


def tube(a, key, pts, r, seg=6, caps=True, closed=False, smooth=True, twist=0.0):
    """Tube de section circulaire (seg cotes) le long d'une polyligne ; r = nombre ou fonction de t (0..1)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    T, N, B = _frames(pts, closed)
    verts, faces = [], []
    for i, p in enumerate(pts):
        rr = r(i / max(1, n - 1)) if callable(r) else r
        for j in range(seg):
            t = twist + 2 * math.pi * j / seg
            verts.append(tuple(p + (N[i] * math.cos(t) + B[i] * math.sin(t)) * rr))
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        for j in range(seg):
            j2 = (j + 1) % seg
            faces.append((i * seg + j, i * seg + j2, i2 * seg + j2, i2 * seg + j))
    if caps and not closed:
        faces.append(tuple(reversed(range(seg))))
        faces.append(tuple(range((n - 1) * seg, n * seg)))
    a.faces(key, verts, faces, smooth=smooth)


def strut(a, key, p0, p1, r, seg=4):
    tube(a, key, [p0, p1], r, seg=seg, caps=False, smooth=False, twist=math.pi / seg)


def ring(a, key, c, axis_m, R_, r, n=12, seg=4):
    """Tore (n points, section seg) de rayon R_ dans le plan XY local de axis_m (matrice 3x3), centre c."""
    c = Vector(c)
    pts = [c + axis_m @ Vector((R_ * math.cos(2 * math.pi * i / n), R_ * math.sin(2 * math.pi * i / n), 0)) for i in range(n)]
    tube(a, key, pts, r, seg=seg, closed=True)


def lathe(a, key, prof, seg, Mx=None, smooth=True, rot0=0.0):
    """Solide de revolution autour de Z local : prof = [(r, z)] ; r = 0 -> sommet unique. Mx : matrice 4x4."""
    Mx = Mx or Matrix.Identity(4)
    verts, rings = [], []
    for r_, z in prof:
        if r_ < 1e-6:
            rings.append([len(verts)])
            verts.append(tuple(Mx @ Vector((0, 0, z))))
        else:
            idx = []
            for j in range(seg):
                t = rot0 + 2 * math.pi * j / seg
                idx.append(len(verts))
                verts.append(tuple(Mx @ Vector((r_ * math.cos(t), r_ * math.sin(t), z))))
            rings.append(idx)
    faces = []
    for A, Bq in zip(rings, rings[1:]):
        if len(A) == 1 and len(Bq) == 1:
            continue
        for j in range(seg):
            j2 = (j + 1) % seg
            if len(A) == 1:
                faces.append((A[0], Bq[j2], Bq[j]))
            elif len(Bq) == 1:
                faces.append((A[j], A[j2], Bq[0]))
            else:
                faces.append((A[j], A[j2], Bq[j2], Bq[j]))
    if len(rings[0]) > 1:
        faces.append(tuple(reversed(rings[0])))
    if len(rings[-1]) > 1:
        faces.append(tuple(rings[-1]))
    a.faces(key, verts, faces, smooth=smooth)


def diamond(a, key, c, sx, sy, sz, Mx=None):
    """Octaedre allonge (8 triangles) : eclat de cristal, braise, lentille."""
    c = Vector(c)
    P = [(sx, 0, 0), (-sx, 0, 0), (0, sy, 0), (0, -sy, 0), (0, 0, sz), (0, 0, -sz)]
    if Mx is not None:
        P = [tuple(Mx.to_3x3() @ Vector(p)) for p in P]
    a.hull(key, [tuple(c + Vector(p)) for p in P])


def flame_tongue(a, key, base, height, r0, twist=0.6, lean=(0, 0), seg=4, n=5, phase=0.0):
    """Langue de flamme : tube effile qui monte en tournant legerement (flammes Neon des braseros et torches)."""
    base = Vector(base)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        ang = phase + twist * t
        off = 0.25 * r0 * math.sin(math.pi * t)
        pts.append(base + Vector((lean[0] * t * t + off * math.cos(ang), lean[1] * t * t + off * math.sin(ang), height * t)))
    tube(a, key, pts, lambda t: r0 * (1 - t) ** 0.8 + 0.006, seg=seg, caps=True)


def sun(a, key, c, Mx, R_, n_rays=8, r_tube=0.035, ray=(0.22, 0.14), w=0.05, n=12):
    """Soleil d'or (cadre a rayons, Art Bible §47.3) : anneau + rayons alternes, dans le plan XY de Mx (3x3)."""
    c = Vector(c)
    ring(a, key, c, Mx, R_, r_tube, n=n, seg=4)
    z = Mx @ Vector((0, 0, 1))
    for i in range(n_rays):
        t = 2 * math.pi * i / n_rays + math.pi / n_rays
        d = Mx @ Vector((math.cos(t), math.sin(t), 0))
        nrm = Mx @ Vector((-math.sin(t), math.cos(t), 0))
        L = ray[0] if i % 2 == 0 else ray[1]
        p = c + d * (R_ + r_tube)
        a.hull(key, [tuple(p + nrm * w), tuple(p - nrm * w), tuple(p + z * 0.025), tuple(p - z * 0.025), tuple(p + d * L)])


# =========================================================================================================
# Materiaux d'apercu et cartes
_MATS = {}


def preview_mat(k, colors, emit, card=False):
    """colors : cle -> (hex, matiere Roblox) ; emit : cle -> (hex, force). Neon en emission, Ice/Glass translucides,
    textures deja envoyees (V.TEX) ; sur une carte, `Aurora` montre l'arc-en-ciel dore."""
    tag = (k, card)
    if tag in _MATS:
        return _MATS[tag]
    hx, mt = colors.get(k, ("C8C8C8", "SmoothPlastic"))
    root = _MATS.get("_root")
    if k == "Aurora" and card:
        m = rainbow_mat()
    elif mt == "Neon":
        e = emit.get(k, (hx, 1.3))
        m = V.simple_mat(f"M_{k}_emit", e[0], 0.3, emit=e[1])
    elif mt in ("Ice", "Glass"):
        m = V.simple_mat(f"M_{k}_ice", hx, 0.05, alpha=0.7 if k == "Crystal" else 0.55)
    elif k in V.TEX and root:
        m = V.make_pbr(root, k)
    else:
        m = V.simple_mat(f"M_{k}", hx, 0.3 if mt in ("Metal", "SmoothPlastic", "Foil") else 0.75)
        if mt in ("Metal", "Foil"):
            next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 0.85
    _MATS[tag] = m
    return m


def set_root(root):
    _MATS["_root"] = root


def paint(objs, colors, emit, remap=None, card=False):
    for o in objs:
        k = key_of(o)
        k2 = (remap or {}).get(k, k)
        o.data.materials.clear()
        o.data.materials.append(preview_mat(k2, colors, emit, card))


def rainbow_mat():
    m = bpy.data.materials.new("M_Aurora_card")
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(nd)
    out = next(nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    add_ = nt.nodes.new("ShaderNodeMath")
    add_.operation = "ADD"
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.9
    frc = nt.nodes.new("ShaderNodeMath")
    frc.operation = "FRACT"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    els = ramp.color_ramp.elements
    for i, hx in enumerate(RAINBOW):
        e = els[i] if i < 2 else els.new(i / 6)
        e.position = i / 6
        e.color = (*K.hex_rgb(hx), 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.05
    L = nt.links.new
    L(tc.outputs["Generated"], sep.inputs[0])
    L(sep.outputs[1], add_.inputs[0])
    L(sep.outputs[0], add_.inputs[1])
    L(add_.outputs[0], mul.inputs[0])
    L(mul.outputs[0], frc.inputs[0])
    L(frc.outputs[0], ramp.inputs[0])
    L(ramp.outputs["Color"], em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def fit_camera(sc, objs, direction, lens=50, fill=0.86):
    """Camera perspective qui cadre exactement les sommets visibles dans un carre (cartes des lots M1 et M2)."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in objs:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        pts += [ev.matrix_world @ v.co for v in me.vertices]
        ev.to_mesh_clear()
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    d = Vector(direction).normalized()
    rot = (-d).to_track_quat("-Z", "Y")
    Rinv = rot.to_matrix().inverted()
    tanh = math.tan(math.atan(18 / lens)) * fill
    c = (mn + mx) / 2
    D = (mx - mn).length * 2
    for _ in range(4):
        cam = c + d * D
        q = [Rinv @ (p - cam) for p in pts]
        xs = [v.x / -v.z for v in q]
        ys = [v.y / -v.z for v in q]
        ox, oy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
        half = max(max(xs) - min(xs), max(ys) - min(ys)) / 2
        depth = -(Rinv @ (c - cam)).z
        c = c + rot.to_matrix() @ Vector((ox * depth, oy * depth, 0))
        D = D * half / tanh
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = lens
    cam_d.clip_start = 0.01
    cam_d.clip_end = D * 10 + 100
    cam = bpy.data.objects.new("Cam", cam_d)
    cam.location = c + d * D
    cam.rotation_euler = rot.to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam


def card_mode(sc):
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x = sc.render.resolution_y = 512
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    for o in sc.objects:
        if o.name == "Ground" or o.name.startswith("Label") or o.name.startswith("RefPerson"):
            o.hide_render = True


def card_shot(sc, objs, path, direction):
    for o in [o for o in sc.objects if o.type == "MESH"]:
        o.hide_render = True
    for o in objs:
        o.hide_render = False
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    bpy.context.view_layer.update()
    fit_camera(sc, objs, direction)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    K.render_to(sc, path)


def shot(sc, mn, mx, path, lab, direction, lens=45, res=(760, 600)):
    import kit_sheet as S
    for ob in [o for o in sc.objects if o.type == "CAMERA" or o.name.startswith("Label")]:
        bpy.data.objects.remove(ob)
    S._scene_ready(sc, res, 32)
    K.frame_camera(sc, Vector(mn) * U, Vector(mx) * U, direction=direction, lens=lens, margin=1.0, aspect=res[0] / res[1])
    S.label(sc, lab, res[0] / res[1])
    K.render_to(sc, path)
    return path
